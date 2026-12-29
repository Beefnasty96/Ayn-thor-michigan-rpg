class_name Underground
extends RefCounted
## Everything below the streets that nobody dug: the sewers (planned by Sewers, built by SewerKit) and the hidden
## bunkers (Bunkers), put into the world near the player, and the covers over the ways down: manhole covers, drain
## grates in basements, hatches under rugs and in the woods. Hatches is what the player does with them.
##
## A cover: {"id", "kind": "manhole", "grate", "trap" (under a rug in a house) or "hatch" (outdoors), "k": tile, "p", "z": its
## middle in the tile, "n": normal of the ground, "side": the way it is put aside, "node": what holds it, "ladder"}.
## What was opened stays open until the game ends (`open`).

const NEAR := 48.0               ## chambers and tunnels this close are built while the player is on the street
const BELOW := 78.0              ## ... and in the tunnels
const KEEP := 24.0               ## and thrown away this much farther off
const JOBS := 2
const BATCH := 6
const SEEN := 16.0               ## an open cover this close shows what is below
const FAR := 95.0                ## how far the camera sees down there
const VIEW := 130.0              ## covers are drawn this far
const LAYER := 2                 ## the sun doesn't shine on this one
const TIME := 0.9                ## to put a cover aside
const AMBIENT := 0.75
const SHADE := Color(0.56, 0.57, 0.60)   ## the light in the shade above ground, where it isn't the sky's (main.gd)
const SKY_SHARE := 0.22                  ## and how much of it is the sky's

var world: WorldStreamer
var caves: CaveStream
var env: Environment
var open := {}                   ## ids of covers that were opened (and of rugs: id + " rug")
var inside := false              ## the player is down there
var rooms := {}                  ## bunkers near the player, as WorldStreamer._interiors: FurnitureStreamer fills them
var _units := {}                 ## "x_y_n12" -> {"k", "what", "n", "node" once it is built, "ladder"}
var _tasks := {}
var _done: Array = []
var _mutex := Mutex.new()
var _timer := 0.0
var _covers := {}                ## tile -> covers in it
var _loose := {}                 ## id -> cover in a basement
var _moving := {}                ## id -> {"cover", "t", "way"}
var _drip := 3.0
var _shown := false
var _dark: MeshInstance3D
var _glow := 0.0
static var _meshes := {}
static var _iron: ShaderMaterial
static var _walls: ShaderMaterial


func _init(streamer: WorldStreamer) -> void:
	world = streamer
	caves = CaveStream.new(streamer)
	make_ready()


## On the main thread, before anything is built.
func make_ready() -> void:
	if not _meshes.is_empty():
		return
	_iron = ShaderMaterial.new()
	_iron.shader = preload("res://shaders/cover.gdshader")
	_walls = ShaderMaterial.new()
	_walls.shader = preload("res://shaders/sewer.gdshader")
	_walls.set_shader_parameter("surface_color", world.assets.interior_material.get_shader_parameter("surface_color"))
	_meshes = {"rim": _rim(), "frame": _rim(7.0), "manhole": _disc(0.405, 0.034, -0.030, 0.0), "grate": _disc(0.47, 0.030, 0.0, 1.0), "trap": _plate(1.0, 2.0), "hatch": _plate(0.98, 3.0), "pipe": _vent()}


# ------------------------------------------------------------------ asking

func plan_of(k: Vector2i) -> Dictionary:
	return world._loaded[k].get("sewers", {}) if world.is_loaded(k) else {}


## Is a point of the scene in a sewer, a bunker or a cave?
func holds(at: Vector3, more := 0.0) -> bool:
	var w := world.to_world(at)
	var z := world.height_at(w)
	if is_nan(z):
		return false
	if not caves.at(at, more).is_empty():
		return true
	if at.y > z - 0.15:
		return false
	var k := world.tile_of(w)
	var p := world.to_tile(k, at)
	for b: Dictionary in world._loaded[k].get("bunkers", []):
		if Bunkers.holds(b, p, more):
			return true
	var s := plan_of(k)
	return not s.is_empty() and not s.cells.is_empty() and Sewers.holds(s, p, more)


## How light it is down there at a point of the scene, 0 to 1: what the player holds is painted accordingly.
func light_at(at: Vector3) -> float:
	var k := world.tile_of(world.to_world(at))
	if not world.is_loaded(k):
		return 0.06
	var p := world.to_tile(k, at)
	var cave := caves.at(at, 0.6)
	if not cave.is_empty():
		return Caves.light_at(cave, p)
	for b: Dictionary in world._loaded[k].get("bunkers", []):
		if Bunkers.holds(b, p, 0.3):
			var it: Dictionary = rooms.get(b.id, {})
			return Cellar.light_at(it.light, p) if it.has("light") else 0.06
	var sum := 0.05
	for key: String in _units:
		var u: Dictionary = _units[key]
		if u.what != "n" or u.k != k or not u.has("node"):
			continue
		var n: Dictionary = plan_of(k).nodes[u.n]
		var far := Vector2(p.x, p.z).distance_to(n.p)
		if far > 14.0:
			continue
		sum += absf(float(n.get("lamp", 0.0))) * 0.55 / (1.0 + far * far * 0.10)
		if n.has("ladder") and _is_open(u):
			var down := maxf(float(n.top) - p.y, 0.0)
			sum += exp(-down * 0.45) if Vector2(p.x, p.z).distance_to(n.ladder.body) < 0.7 and p.y > float(n.z) + float(n.high) else 0.35 / (1.0 + far * far * 0.25)
	return clampf(sum, 0.05, 1.0)


## May somebody dig at tile-local p? Not into a shaft.
func in_the_way(k: Vector2i, p: Vector3) -> bool:
	for c: Dictionary in _covers.get(k, []):
		if Vector2(p.x, p.z).distance_to(c.p) < 1.75:
			return true
	if not world.is_loaded(k):
		return false
	# Under a basement there may be one, too.
	for b: Dictionary in world._loaded[k].get("bunkers", []):
		if Vector2(p.x, p.z).distance_to(b.p) < 1.4:
			return true
	for l: Dictionary in plan_of(k).get("links", []):
		if Vector2(p.x, p.z).distance_to(l.p) < 1.4:
			return true
	return false


## Ladders within reach of a scene point, as WorldStreamer.ladders_near() has them.
func ladders_near(at: Vector3, reach: float) -> Array:
	var out := []
	for key: String in _units:
		var u: Dictionary = _units[key]
		if not u.has("ladder") or not is_instance_valid(u.node) or not world.is_loaded(u.k):
			continue
		var p := world.to_tile(u.k, at)
		if Vector2(p.x, p.z).distance_to(u.ladder.body) < reach:
			u.ladder["shut"] = is_shut(u.cover)
			out.append({"id": key, "l": u.ladder, "node": u.node, "cover": u.cover})
	for id: String in rooms:
		var it: Dictionary = rooms[id]
		if it.has("ladder") and is_instance_valid(it.node) and world.is_loaded(it.k):
			var p := world.to_tile(it.k, at)
			if Vector2(p.x, p.z).distance_to(it.ladder.body) < reach:
				it.ladder["shut"] = is_shut(id)
				out.append({"id": id, "l": it.ladder, "node": it.node, "cover": id})
	return out


## The covers within reach of a scene point.
func covers_near(at: Vector3, reach: float) -> Array:
	var out := []
	var c := world.tile_of(world.to_world(at))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for o: Dictionary in _covers.get(c + Vector2i(di, dj), []):
				if is_instance_valid(o.node) and place(o).distance_to(at) < reach:
					out.append(o)
	for id: String in _loose.keys():
		if not is_instance_valid(_loose[id].node):
			_loose.erase(id)
		elif place(_loose[id]).distance_to(at) < reach:
			out.append(_loose[id])
	return out


func cover(id: String) -> Dictionary:
	if _loose.has(id):
		return _loose[id] if is_instance_valid(_loose[id].node) else {}
	var a := id.split("_")
	for o: Dictionary in _covers.get(Vector2i(int(a[1]), int(a[2])), []):
		if o.id == id:
			return o
	return {}


## The middle of a cover in the scene: over the hole, or where it lies now.
func place(o: Dictionary) -> Vector3:
	var hold: Node3D = o.node
	return hold.to_global((_aside(o) if open.has(o.id) else _shut(o)).origin)


## Is a cover on, or not all the way off yet?
func is_shut(id: String) -> bool:
	return not open.has(id) or _moving.has(id)


func is_moving(id: String) -> bool:
	return _moving.has(id)


func _is_open(u: Dictionary) -> bool:
	return u.has("cover") and open.has(u.cover)


# ------------------------------------------------------------------ covers

## A tile was put into the world: its manhole covers and hatches.
func attach(k: Vector2i) -> void:
	for key: String in _units.keys():
		if _units[key].k == k:
			_units.erase(key)                # (its nodes went with the old tile)
	for id: String in rooms.keys():
		if rooms[id].k == k:
			rooms.erase(id)
	_covers.erase(k)
	caves.attach(k)
	var tile: Dictionary = world._loaded[k]
	var s: Dictionary = tile.get("sewers", {})
	var list := []
	for c: Dictionary in s.get("covers", []):
		var n: Dictionary = s.nodes[c.node]
		var side: Vector2 = (n.ladder["in"] as Vector2).orthogonal()
		list.append({"id": "m_%d_%d_%d" % [k.x, k.y, c.node], "kind": "manhole", "k": k, "p": c.p, "z": c.z, "n": c.n, "side": side, "node": tile.node})
	if not list.is_empty():
		var rims := _many(tile.node, "rim", list.size())
		var lids := _many(tile.node, "manhole", list.size())
		for q in list.size():
			rims.set_instance_transform(q, _shut(list[q]))
			list[q]["lids"] = lids
			list[q]["at"] = q
	for b: Dictionary in tile.get("bunkers", []):
		if b.has("cellar"):
			continue
		var o := {"id": b.id, "kind": "hatch", "k": k, "p": b.p, "z": float(b.top) + 0.036, "n": b.n, "side": b.side, "node": tile.node}
		_ring_at(tile.node, o, -0.036)
		_pipe(tile, b.pipe)
		list.append(o)
	for o: Dictionary in list:
		_show_lid(o)
	if not list.is_empty():
		_covers[k] = list


## A basement with a way down was built. drain: {"id", "kind", "p", "z", "side", "rug": mesh or null, "dark": material}
func add_loose(node: Node3D, k: Vector2i, drain: Dictionary) -> void:
	var o := {"id": drain.id, "kind": drain.kind, "k": k, "p": drain.p, "z": drain.z, "n": Vector3.UP, "side": drain.side, "node": node, "dim": drain.get("dim", 1.0)}
	if drain.kind == "grate":
		_ring_at(node, o)
	_loose[o.id] = o
	if drain.get("rug") != null:
		var rug := MeshInstance3D.new()
		rug.mesh = drain.rug
		rug.material_override = drain.dark
		rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(rug)
		o["rug"] = rug
		rug.position = _rug_place(o, 1.0 if open.has(o.id + " rug") else 0.0)
	_show_lid(o)


## The iron ring around one.
func _ring_at(node: Node3D, o: Dictionary, lower := 0.0) -> void:
	var rim := MeshInstance3D.new()
	rim.mesh = _meshes.frame if o.kind == "grate" else _meshes.rim
	rim.material_override = _iron
	rim.visibility_range_end = 60.0
	rim.set_instance_shader_parameter("dim", o.get("dim", 1.0))
	rim.transform = _shut(o).translated_local(Vector3.UP * lower)
	node.add_child(rim)


## Where a bunker in the woods breathes: a rusty pipe with its mouth turned down.
func _pipe(tile: Dictionary, p: Vector2) -> void:
	var pipe := MeshInstance3D.new()
	pipe.mesh = _meshes.pipe
	pipe.material_override = _iron
	pipe.visibility_range_end = 220.0
	pipe.position = Vector3(p.x, MapTileBuilder.height_at(tile.data, p.x, p.y), p.y)
	(tile.node as Node3D).add_child(pipe)
	var shape := CylinderShape3D.new()
	shape.radius = 0.08
	shape.height = 1.2
	_body(pipe, shape)


static func _many(node: Node3D, mesh: String, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _meshes[mesh]
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.name = "Manholes"
	mi.multimesh = mm
	mi.material_override = _iron
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (By the distance to the middle of the tile.)
	mi.visibility_range_end = 720.0
	node.add_child(mi)
	return mm


static func _level(n: Vector3, side: Vector2) -> Basis:
	var x := Vector3(side.x, 0, side.y)
	x = (x - n * x.dot(n)).normalized()
	return Basis(x, n, x.cross(n))


## Where a cover lies when it is shut, in its node.
static func _shut(o: Dictionary) -> Transform3D:
	return Transform3D(_level(o.n, o.side), Vector3(o.p.x, o.z, o.p.y))


func _aside(o: Dictionary) -> Transform3D:
	if o.kind == "trap" or o.kind == "hatch":
		return _swung(o, 1.0)
	var p: Vector2 = o.p + (o.side as Vector2) * 0.96
	var z: float = o.z
	var n: Vector3 = o.n
	if o.kind == "manhole" and world.is_loaded(o.k):
		var t: Dictionary = world._loaded[o.k].data
		z = MapTileBuilder.height_at(t, p.x, p.y) + 0.035
		n = Sewers._normal(t, p)
	return Transform3D(_level(n, o.side), Vector3(p.x, z, p.y))


## A hatch on its hinge, on the side it opens to.
static func _swung(o: Dictionary, f: float) -> Transform3D:
	var shut := _shut(o)
	var hinge := Vector3(0.50, 0.02, 0)
	return shut * Transform3D(Basis(Vector3.BACK, -1.95 * f), hinge) * Transform3D(Basis.IDENTITY, -hinge)


## Draws a cover where it belongs.
func _show_lid(o: Dictionary) -> void:
	var away: bool = open.has(o.id)
	if o.has("lids"):
		(o.lids as MultiMesh).set_instance_transform(o.at, _shut(o) if not away and not _moving.has(o.id) else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(o.p.x, o.z - 1.0, o.p.y)))
		if not away and not _moving.has(o.id):
			if is_instance_valid(o.get("lid")):
				o.lid.queue_free()
			o.erase("lid")
			return
	if not is_instance_valid(o.get("lid")):
		var lid := MeshInstance3D.new()
		lid.mesh = _meshes[o.kind]
		lid.material_override = _iron
		lid.set_instance_shader_parameter("dim", o.get("dim", 1.0))
		if _loose.has(o.id):
			lid.layers = LAYER
			# It carries whoever walks over it.
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3(1.04, 0.04, 1.04)
			shape.position.y = -0.012
			body.add_child(shape)
			body.transform = _shut(o)
			(o.node as Node3D).add_child(body)
			o["stop"] = shape
		(o.node as Node3D).add_child(lid)
		o["lid"] = lid
	(o.lid as Node3D).transform = _aside(o) if away else _shut(o)
	if o.has("stop") and is_instance_valid(o.stop):
		(o.stop as CollisionShape3D).set_deferred("disabled", away)


## Open or shut a cover. (Whether somebody may is up to Hatches.)
func turn(o: Dictionary, to_open: bool) -> void:
	if open.has(o.id) == to_open or _moving.has(o.id):
		return
	_moving[o.id] = {"cover": o, "t": 0.0, "to_open": to_open}
	if to_open:
		open[o.id] = true
		_show_lid(o)
		if not _loose.has(o.id):
			world.digs.open_cellar(o.id, o.k, Sewers.circle(o.p, Sewers.HOLE if o.kind == "manhole" else 0.46), float(o.z) - 1.0)
	_timer = 0.0
	_relight()


## Pull the rug off a hatch.
func pull_rug(o: Dictionary) -> void:
	open[o.id + " rug"] = true
	_moving[o.id + " rug"] = {"cover": o, "t": 0.0, "to_open": true, "rug": true}


static func _rug_place(o: Dictionary, f: float) -> Vector3:
	return Vector3(o.side.x, 0, o.side.y) * -1.05 * f + Vector3.UP * (0.02 * sin(f * PI))


func _move(delta: float) -> void:
	for id: String in _moving.keys():
		var m: Dictionary = _moving[id]
		var o: Dictionary = m.cover
		if not is_instance_valid(o.node):
			_moving.erase(id)
			continue
		m.t += delta / TIME
		var f := smoothstep(0.0, 1.0, minf(m.t, 1.0))
		if m.has("rug"):
			if is_instance_valid(o.get("rug")):
				o.rug.position = _rug_place(o, f)
		elif is_instance_valid(o.get("lid")):
			if not m.to_open:
				f = 1.0 - f
			if o.kind == "trap" or o.kind == "hatch":
				o.lid.transform = _swung(o, f)
			else:
				var a := _shut(o)
				var b := _aside(o)
				var t := a.interpolate_with(b, f)
				t.origin.y += 0.07 * sin(f * PI) + 0.03 * smoothstep(0.0, 0.2, f) * (1.0 - f)
				o.lid.transform = t
		if m.t >= 1.0:
			_moving.erase(id)
			if not m.to_open:
				open.erase(id)
				if not _loose.has(id):
					world.digs.close_cellar(id)
			if not m.has("rug"):
				_show_lid(o)
				_relight()


# ------------------------------------------------------------------ building and showing

func pending() -> int:
	return _tasks.size() + _done.size() + _moving.size() + caves.pending()


func update(delta: float) -> void:
	_move(delta)
	_collect()
	var player: Node3D = world.target
	if player == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.2
		caves.look(player.global_position)
		inside = holds(player.global_position + Vector3.UP * 0.3, 0.5)
		_stream(player.global_position)
		_show(player.global_position)
	caves.update(player, delta)
	_mood(player, delta)


## The tiles and what is in them within `reach` of a scene point.
func _stream(at: Vector3) -> void:
	var reach := BELOW if inside else NEAR
	var c := world.tile_of(world.to_world(at))
	var want := []
	var keep := {}
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not world.is_loaded(k):
				continue
			var p := world.to_tile(k, at)
			var here := Vector2(p.x, p.z)
			for b: Dictionary in world._loaded[k].get("bunkers", []):
				var d := here.distance_to(b.p)
				if d < NEAR + (KEEP if rooms.has(b.id) else 0.0):
					keep[b.id] = true
					if not rooms.has(b.id):
						want.append([d, k, "bunker", b])
			var s := plan_of(k)
			if s.is_empty() or s.cells.is_empty():
				continue
			var lo := Vector2i(((here - Vector2.ONE * (reach + KEEP)) / Sewers.CELL).floor())
			var up := Vector2i(((here + Vector2.ONE * (reach + KEEP)) / Sewers.CELL).floor())
			var seen := {}
			for y in range(lo.y, up.y + 1):
				for x in range(lo.x, up.x + 1):
					for w: Array in s.cells.get(Vector2i(x, y), []):
						var key := "%d_%d_%s%d" % [k.x, k.y, w[0], w[1]]
						if seen.has(key):
							continue
						seen[key] = true
						var d := _distance(s, w, here)
						if d < reach + (KEEP if _units.has(key) else 0.0):
							keep[key] = true
							if not _units.has(key):
								want.append([d, k, w[0], w[1], key])
							for l in s.links.size() if w[0] == "p" else 0:
								if l == int(w[1]):
									var end := "%d_%d_n%d" % [k.x, k.y, s.links[l].end]
									keep[end] = true
									if not _units.has(end) and not seen.has(end):
										seen[end] = true
										want.append([d, k, "n", s.links[l].end, end])
			for q in s.ends.size():
				var end: Dictionary = s.ends[q]
				if here.distance_to(end.p) < reach and _ends_here(k, end):
					var key := "%d_%d_b%d" % [k.x, k.y, q]
					keep[key] = true
					if not _units.has(key):
						want.append([here.distance_to(end.p), k, "b", q, key])
	for key: String in _units.keys():
		if not keep.has(key) and _units[key].has("node"):
			if is_instance_valid(_units[key].node):
				_units[key].node.queue_free()
			_units.erase(key)
	for id: String in rooms.keys():
		if not keep.has(id) and rooms[id].node != null:
			if is_instance_valid(rooms[id].node):
				rooms[id].node.queue_free()
			rooms.erase(id)
	want.sort_custom(func(a, b): return a[0] < b[0])
	while not want.is_empty() and _tasks.size() < JOBS:
		var batch := []
		while not want.is_empty() and batch.size() < BATCH:
			var w: Array = want.pop_front()
			var k: Vector2i = w[1]
			if w[2] == "bunker":
				rooms[w[3].id] = {"k": k, "bi": -1, "bb": w[3].bb, "node": null, "spec": w[3]}
				batch.append([w[3].id, "bunker", w[3], 0])
			else:
				_units[w[4]] = {"k": k, "what": w[2], "n": w[3]}
				batch.append([w[4], w[2], plan_of(k), w[3]])
		_tasks[WorkerThreadPool.add_task(_work.bind(batch))] = true


func _work(batch: Array) -> void:
	for b: Array in batch:
		var r: Dictionary
		if b[1] == "bunker":
			r = Bunkers.build(b[2])
		elif b[1] == "b":
			r = SewerKit.bulkhead(b[2], b[2].ends[b[3]])
		else:
			r = SewerKit.build(b[2], b[1], b[3])
		_mutex.lock()
		_done.append([b[0], r, b[2]])
		_mutex.unlock()


static func _distance(s: Dictionary, w: Array, here: Vector2) -> float:
	if w[0] == "n":
		return maxf(here.distance_to(s.nodes[w[1]].p) - float(s.nodes[w[1]].rc), 0.0)
	if w[0] == "p":
		return Geometry2D.get_closest_point_to_segment(here, s.nodes[s.links[w[1]].node].p, s.links[w[1]].p).distance_to(here)
	var best := INF
	var pts: PackedVector2Array = s.edges[w[1]].pts
	for q in range(0, pts.size() - 1, 3):
		best = minf(best, Geometry2D.get_closest_point_to_segment(here, pts[q], pts[mini(q + 3, pts.size() - 1)]).distance_to(here))
	return best


## Does a tunnel stop at the border, because the next tile has none there or isn't here (yet)?
func _ends_here(k: Vector2i, end: Dictionary) -> bool:
	var p: Vector2 = end.p
	var o := Vector2i.ZERO
	if int(end.axis) == 0:
		o.x = 1 if p.x > 500.0 else -1
	else:
		o.y = -1 if p.y > 500.0 else 1
	var s := plan_of(k + o)
	if s.is_empty():
		return true
	var there := p - Vector2(o.x, -o.y) * Sewers.TILE
	return not s.ends.any(func(e): return (e.p as Vector2).distance_to(there) < 0.06)


func _collect() -> void:
	for id in _tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	if _done.is_empty():
		return
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for e: Array in batch:
		if rooms.has(e[0]):
			if rooms[e[0]].node != null or not is_same(e[2], rooms[e[0]].spec):
				continue
			_put_bunker(e[0], e[1])
		elif _units.has(e[0]) and not _units[e[0]].has("node") and world.is_loaded(_units[e[0]].k) and is_same(e[2], plan_of(_units[e[0]].k)):
			_put(e[0], e[1])
	_timer = 0.0


func _body(node: Node3D, shape: Shape3D) -> void:
	if shape == null:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	node.add_child(body)


func _put(key: String, r: Dictionary) -> void:
	var u: Dictionary = _units[key]
	var node := Node3D.new()
	node.name = "Sewer_" + key
	node.visible = _shown
	if r.mesh != null:
		var mi := MeshInstance3D.new()
		mi.mesh = r.mesh
		mi.material_override = _walls
		mi.layers = LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		u["mesh"] = mi
	_body(node, r.shape)
	if r.has("ladder"):
		u["ladder"] = (r.ladder as Dictionary).duplicate()
		u["cover"] = "m_%d_%d_%d" % [u.k.x, u.k.y, u.n] if not u.ladder.has("cellar") else "c_%d_%d_%d" % [u.k.x, u.k.y, u.ladder.cellar]
		_ladder(node, u.ladder)
	if r.mesh != null and r.shape != null:
		world.breach.again("Sewer_" + key, u.k, node, u.mesh)
	var s := plan_of(u.k)
	if u.what == "n" and not s.nodes[u.n].has("small"):
		_names(node, s, s.nodes[u.n])
	world._loaded[u.k].node.add_child(node)
	u["node"] = node
	_light(u)


func _ladder(node: Node3D, l: Dictionary) -> void:
	for part: MultiMesh in RoofKit.build([l]).parts:
		RoofKit.show_part(node, part)
		(node.get_child(-1) as MultiMeshInstance3D).layers = LAYER


## The street over each tunnel, painted above its mouth.
func _names(node: Node3D, s: Dictionary, n: Dictionary) -> void:
	for w: Dictionary in n.ways:
		if not w.has("edge") or String(s.edges[w.edge].name) == "":
			continue
		var l := Label3D.new()
		l.text = String(s.edges[w.edge].name).to_upper()
		l.font_size = 40
		l.pixel_size = minf(0.0046, 2.9 / (l.text.length() * 26.0))
		l.outline_size = 0
		l.modulate = Color(0.80, 0.78, 0.68)
		l.shaded = true
		l.double_sided = false
		l.layers = LAYER
		l.visibility_range_end = 25.0
		var d: Vector2 = w.dir
		var p: Vector2 = n.p + d * (float(w.far) - 0.012)
		var back := Vector3(-d.x, 0, -d.y)
		l.transform = Transform3D(Basis(Vector3.UP.cross(back), Vector3.UP, back), Vector3(p.x, float(n.z) + 2.80, p.y))
		node.add_child(l)


func _relight() -> void:
	for key: String in _units:
		if _units[key].has("mesh") and is_instance_valid(_units[key].mesh):
			_light(_units[key])
	for id: String in rooms:
		var it: Dictionary = rooms[id]
		if it.has("paint") and not it.spec.has("cellar"):
			# What comes down through an open hatch in the woods.
			it.light.cl_power[0] = 0.55 if open.has(id) else 0.0
			for m: ShaderMaterial in it.paint:
				m.set_shader_parameter("cl_power", it.light.cl_power)


## Which lamps and open shafts a piece of the sewers gets light from.
func _light(u: Dictionary) -> void:
	if not u.has("mesh"):
		return
	var s := plan_of(u.k)
	var from := []
	match String(u.what):
		"n": from = [u.n]
		"e": from = [s.edges[u.n].a, s.edges[u.n].b]
		"p": from = [s.links[u.n].node]
		"b": from = [s.edges[s.ends[u.n].edge].a, s.edges[s.ends[u.n].edge].b]
	for q in from.size():
		var n: Dictionary = s.nodes[from[q]]
		if n.has("border"):
			continue
		var name := "a" if q == 0 else "b"
		(u.mesh as MeshInstance3D).set_instance_shader_parameter("lamp_" + name, Vector4(n.p.x, float(n.z) + float(n.high) - 0.20, n.p.y, n.get("lamp", 0.0)))
		var day := 0.0
		if n.has("ladder") and not n.has("small") and open.has("m_%d_%d_%d" % [u.k.x, u.k.y, from[q]]):
			day = 1.0
		(u.mesh as MeshInstance3D).set_instance_shader_parameter("day_" + name, Vector4(n.ladder.body.x if day > 0.0 else 0.0, float(n.z) + float(n.high), n.ladder.body.y if day > 0.0 else 0.0, day))


## The sewers are only drawn for somebody in them or at an open hole.
func _show(at: Vector3) -> void:
	_shown = inside or world.breach.close(at)
	if not _shown:
		for o: Dictionary in covers_near(at, SEEN):
			_shown = _shown or open.has(o.id) or _moving.has(o.id)
	for key: String in _units:
		if _units[key].has("node") and is_instance_valid(_units[key].node):
			_units[key].node.visible = _shown
	for id: String in rooms:
		if rooms[id].node != null and is_instance_valid(rooms[id].node):
			rooms[id].node.visible = _shown


## Tunnels go on farther than they are built: without this one would see the sky at the end. High enough for those
## that climb, but up a shaft one looks over it.
func _darkness(player: Player, on: bool) -> void:
	if _dark == null:
		var tube := CylinderMesh.new()
		tube.top_radius = FAR - 8.0
		tube.bottom_radius = FAR - 8.0
		tube.height = 100.0
		tube.radial_segments = 24
		tube.rings = 0
		tube.cap_top = false
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color.BLACK
		black.cull_mode = BaseMaterial3D.CULL_FRONT
		tube.material = black
		_dark = MeshInstance3D.new()
		_dark.name = "Darkness"
		_dark.mesh = tube
		_dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.add_child(_dark)
		_dark.position.y = -10.0             # from 60 m below to 40 m above
	_dark.visible = on


## No sky down there; the camera needn't see far; water drips.
func _mood(player: Node3D, delta: float) -> void:
	var deep := 0.0
	if inside:
		var z := world.height_at(world.to_world(player.global_position))
		deep = clampf((z - player.global_position.y - 1.6) / 3.0, 0.0, 1.0) if not is_nan(z) else 0.0
	var cave := inside and not caves.inside.is_empty()
	if cave:
		deep = smoothstep(4.0, 14.0, caves.from_mouth)
	if env != null:
		# Ladders, tools and the names on the walls get what light there is; the rest is up to the shaders.
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if deep >= 1.0 else Environment.AMBIENT_SOURCE_SKY
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if deep >= 1.0 else Environment.REFLECTION_SOURCE_BG
		env.ambient_light_color = Color(1.0, 0.86, 0.66) if deep >= 1.0 else SHADE
		if deep >= 1.0:
			_glow = move_toward(_glow, light_at(player.global_position + Vector3.UP * 1.5) * 0.45, delta)
		env.ambient_light_energy = _glow if deep >= 1.0 else lerpf(AMBIENT, 0.05, deep)
	if player is Player and (player as Player).camera != null:
		(player as Player).camera.far = FAR if deep >= 1.0 and not cave else (player as Player).sight
		_darkness(player as Player, deep >= 1.0 and not cave)
	if deep >= 1.0:
		_drip -= delta
		if _drip <= 0.0 and (player as Player).gun != null:
			_drip = randf_range(1.2, 7.0)
			var a := randf() * TAU
			(player as Player).gun.bullets.noise("drip", player.global_position + Vector3(cos(a), 0.6, sin(a)) * randf_range(3.0, 14.0), -15.0)


# ------------------------------------------------------------------ bunkers

func _put_bunker(id: String, r: Dictionary) -> void:
	var it: Dictionary = rooms[id]
	if not world.is_loaded(it.k):
		rooms.erase(id)
		return
	var node := Node3D.new()
	node.name = "Bunker"
	node.visible = _shown
	var materials := world.assets.cellar_materials(r.light)
	var mi := MeshInstance3D.new()
	mi.mesh = r.mesh
	mi.material_override = materials[0]
	mi.layers = LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	_body(node, r.shape)
	it["dark"] = materials[1]
	it["light"] = r.light
	it["paint"] = materials
	it["homes"] = r.homes
	it["ladder"] = (r.ladder as Dictionary).duplicate()
	_ladder(node, it.ladder)
	world._loaded[it.k].node.add_child(node)
	it.node = node
	world.breach.again("Bunker_" + id, it.k, node, mi)
	_relight()


func finish() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
	caves.finish()


# ------------------------------------------------------------------ what covers look like

static func _add(st: SurfaceTool, p: Array, n: Vector3, what: float) -> void:
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		if ((p[tri[1]] - p[tri[0]]) as Vector3).cross(p[tri[2]] - p[tri[0]]).dot(n) > 0.0:
			tri = [tri[0], tri[2], tri[1]]
		for k: int in tri:
			st.set_normal(n)
			st.set_uv(Vector2(p[k].x, p[k].z) if absf(n.y) > 0.5 else Vector2(p[k].x + p[k].z, p[k].y))
			st.set_uv2(Vector2(what, 0.0))
			st.add_vertex(p[k])


static func _ring(q: float, r: float, y: float, n := 24.0) -> Vector3:
	return Vector3(cos(TAU * q / n) * r, y, sin(TAU * q / n) * r)


## The iron ring in the street.
static func _rim(iron := 4.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in 24:
		var side := _ring(q + 0.5, 1.0, 0.0)
		_add(st, [_ring(q, 0.415, 0.036), _ring(q + 1, 0.415, 0.036), _ring(q + 1, 0.525, 0.036), _ring(q, 0.525, 0.036)], Vector3.UP, iron)
		_add(st, [_ring(q, 0.525, 0.036), _ring(q + 1, 0.525, 0.036), _ring(q + 1, 0.565, 0.0), _ring(q, 0.565, 0.0)], (side + Vector3.UP).normalized(), iron)
		_add(st, [_ring(q, 0.415, 0.036), _ring(q + 1, 0.415, 0.036), _ring(q + 1, 0.415, -0.16), _ring(q, 0.415, -0.16)], -side, iron)
		_add(st, [_ring(q, 0.415, -0.16), _ring(q + 1, 0.415, -0.16), _ring(q + 1, 0.53, -0.16), _ring(q, 0.53, -0.16)], Vector3.DOWN, iron)
	return st.commit()


static func _disc(r: float, top: float, low: float, what: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := 7.0 if what == 1.0 else 4.0
	for q in 24:
		_add(st, [Vector3(0, top, 0), _ring(q, r, top), _ring(q + 1, r, top), Vector3(0, top, 0)], Vector3.UP, what)
		_add(st, [_ring(q, r, top), _ring(q + 1, r, top), _ring(q + 1, r, low), _ring(q, r, low)], _ring(q + 0.5, 1.0, 0.0), iron)
		_add(st, [Vector3(0, low, 0), _ring(q, r, low), _ring(q + 1, r, low), Vector3(0, low, 0)], Vector3.DOWN, what if what == 1.0 else iron)
	return st.commit()


## A square steel hatch with a wheel on it.
static func _plate(size: float, what: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size * 0.5
	var c := [Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h)]
	var up := Vector3.UP * 0.045
	_add(st, c.map(func(p): return p + up), Vector3.UP, what)
	_add(st, c.map(func(p): return p + Vector3.UP * 0.002), Vector3.DOWN, what)
	for q in 4:
		var n: Vector3 = ((c[q] + c[(q + 1) % 4]) * 0.5).normalized()
		_add(st, [c[q], c[(q + 1) % 4], c[(q + 1) % 4] + up, c[q] + up], n, what)
	# The handle: a flat bar on two feet, or a wheel outdoors.
	if what == 2.0:
		for e: Array in [[Vector3(-0.36, 0.05, -0.09), Vector3(-0.33, 0.075, 0.09)], [Vector3(-0.36, 0.045, -0.09), Vector3(-0.33, 0.06, -0.06)], [Vector3(-0.36, 0.045, 0.06), Vector3(-0.33, 0.06, 0.09)]]:
			_box(st, e[0], e[1], 4.0)
	else:
		_box(st, Vector3(-0.03, 0.045, -0.03), Vector3(0.03, 0.11, 0.03), 4.0)
		for q in 12:
			var side := _ring(q + 0.5, 1.0, 0.0, 12.0)
			_add(st, [_ring(q, 0.135, 0.125, 12.0), _ring(q + 1, 0.135, 0.125, 12.0), _ring(q + 1, 0.17, 0.125, 12.0), _ring(q, 0.17, 0.125, 12.0)], Vector3.UP, 5.0)
			_add(st, [_ring(q, 0.17, 0.125, 12.0), _ring(q + 1, 0.17, 0.125, 12.0), _ring(q + 1, 0.17, 0.10, 12.0), _ring(q, 0.17, 0.10, 12.0)], side, 5.0)
			_add(st, [_ring(q, 0.135, 0.125, 12.0), _ring(q + 1, 0.135, 0.125, 12.0), _ring(q + 1, 0.135, 0.10, 12.0), _ring(q, 0.135, 0.10, 12.0)], -side, 5.0)
		_box(st, Vector3(-0.15, 0.105, -0.013), Vector3(0.15, 0.121, 0.013), 5.0)
		_box(st, Vector3(-0.013, 0.105, -0.15), Vector3(0.013, 0.121, 0.15), 5.0)
	return st.commit()


static func _vent() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := [Vector3(0, -0.3, 0), Vector3(0, 0.72, 0)]
	for q in range(1, 7):
		var a := PI * q / 6.0
		line.append(Vector3(0.13 - cos(a) * 0.13, 0.72 + sin(a) * 0.13, 0))
	line.append(Vector3(0.26, 0.60, 0))
	for q in line.size() - 1:
		var ways := []
		for m: int in [q, q + 1]:
			ways.append(((line[mini(m + 1, line.size() - 1)] - line[maxi(m - 1, 0)]) as Vector3).normalized())
		for k in 8:
			var p := []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var d: Vector3 = ways[o.x]
				var out := d.cross(Vector3.BACK)
				p.append(line[q + o.x] + (out * cos(TAU * (k + o.y) / 8.0) + Vector3.BACK * sin(TAU * (k + o.y) / 8.0)) * 0.055)
			_add(st, p, ((p[0] + p[2]) * 0.5 - (line[q] + line[q + 1]) * 0.5).normalized(), 6.0)
	return st.commit()


static func _box(st: SurfaceTool, a: Vector3, b: Vector3, what: float) -> void:
	for axis in 3:
		for far: float in [0.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = far * 2.0 - 1.0
			var p := []
			for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var f := Vector3.ZERO
				f[axis] = far
				f[(axis + 1) % 3] = o.x
				f[(axis + 2) % 3] = o.y
				p.append(a + (b - a) * f)
			_add(st, p, n, what)
