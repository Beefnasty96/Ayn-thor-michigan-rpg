class_name Breach
extends RefCounted
## Holes that a pickaxe breaks into what is built under the ground: sewers, bunkers and basements. The earth behind
## the wall is up to Digs; this cuts the wall itself, in the mesh and in what is solid, and gives the hole its rim.
##
## A bite: {"p": its middle in the tile, "planes": what it is cut out with, a stone with flat sides, "box"}. The bites
## of a tile stay until the game ends, so a wall that is thrown away and built again gets its holes back (again()).
## Everything static is safe on worker threads.

const WIDE := 0.60               ## half a hole
const DOOR := 1.72               ## in a wall it goes from the floor up to here, if somebody hits near enough to the floor: one can duck through
const THICK := 0.22              ## of a wall
const SKIN := 1.3                ## so far around a hole the wall also gets a back
const EARTH := 0.84              ## what comes out behind it
const SAME := 0.65               ## blows this close hit the same spot
const BLOWS := {"brick": 3, "concrete": 5}
const SHOWN := 16.0              ## what is behind a hole is drawn this near to it
const S_ := preload("res://scripts/surfaces.gd")

## A wall gave way at a place in the scene.
signal broken(at: Vector3)

var world: WorldStreamer
var bites := {}                  ## tile -> [bite, ...]
var _hits := []                  ## [tile, place in it, blows]
var _built := {}                 ## key -> {"k", "node", "mesh": MeshInstance3D, "solid": CollisionShape3D, "arr", "flags", "faces", "box", "task"}
var _done := []
var _mutex := Mutex.new()


func _init(streamer: WorldStreamer) -> void:
	world = streamer


# ------------------------------------------------------------------ what is hollow

## What is at tile-local p of a tile ("sewers" and "bunkers" as in WorldStreamer._loaded): "" if it is earth, or what its walls are made of.
## More exact than Sewers.holds() and Bunkers.holds(): up to the walls and no farther.
static func hollow(here: Dictionary, p: Vector3) -> String:
	var at := Vector2(p.x, p.z)
	for b: Dictionary in here.get("bunkers", []):
		if p.y < float(b.z) or p.y > float(b.top) + 0.1:
			continue
		if at.distance_squared_to(b.p) < Sewers.SHAFT * Sewers.SHAFT:
			return "concrete"
		if p.y < float(b.z) + float(b.high) and Geometry2D.is_point_in_polygon(at, b.ring):
			return "concrete"
	var s: Dictionary = here.get("sewers", {})
	if s.is_empty() or s.cells.is_empty():
		return ""
	var c := Vector2i((at / Sewers.CELL).floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			for w: Array in s.cells.get(c + Vector2i(x, y), []):
				if w[0] == "n":
					var n: Dictionary = s.nodes[w[1]]
					var far := at.distance_to(n.p)
					if far < float(n.rc) and p.y > float(n.z) - (SewerKit.DEEP if far < SewerKit.GUTTER and not n.has("small") else 0.0) and p.y < float(n.z) + float(n.high) and _in_chamber(n, at):
						return "concrete" if n.has("small") else "brick"
					if n.has("ladder") and at.distance_to(n.ladder.body) < Sewers.SHAFT and p.y > float(n.z) and p.y < float(n.top) + 0.2:
						return "brick"
				elif w[0] == "e":
					var e: Dictionary = s.edges[w[1]]
					for q in e.pts.size() - 1:
						var near := Geometry2D.get_closest_point_to_segment(at, e.pts[q], e.pts[q + 1])
						var d := near.distance_to(at)
						if d < Sewers.HALF:
							var z := lerpf(e.z[q], e.z[q + 1], near.distance_to(e.pts[q]) / maxf(e.pts[q].distance_to(e.pts[q + 1]), 0.01))
							var up := SewerKit.SPRING + (SewerKit.CROWN - SewerKit.SPRING) * sqrt(maxf(1.0 - d * d / (Sewers.HALF * Sewers.HALF), 0.0))
							if p.y > z - (SewerKit.DEEP if d < SewerKit.GUTTER else 0.0) and p.y < z + up:
								return "brick"
				else:
					var l: Dictionary = s.links[w[1]]
					var n: Dictionary = s.nodes[l.node]
					if p.y > float(n.z) and p.y < float(n.z) + Sewers.PASS_HIGH and Geometry2D.get_closest_point_to_segment(at, n.p, l.p).distance_to(at) < Sewers.NARROW:
						return "concrete"
	return ""


static func _in_chamber(n: Dictionary, at: Vector2) -> bool:
	# (Only where a tunnel goes on is its wall not round.)
	var d := at - (n.p as Vector2)
	for w: Dictionary in n.ways:
		if d.dot(w.dir) > float(w.far) and absf(d.dot((w.dir as Vector2).orthogonal())) < float(w.half):
			return false
	return true


## Is there something hollow within reach of a box of the tile at all?
static func any_near(here: Dictionary, area: Rect2) -> bool:
	for b: Dictionary in here.get("bunkers", []):
		var box := Rect2(b.p, Vector2.ZERO).grow(1.0)
		for p: Vector2 in b.ring:
			box = box.expand(p)
		if box.intersects(area):
			return true
	var s: Dictionary = here.get("sewers", {})
	if s.is_empty() or s.cells.is_empty():
		return false
	var mid := area.get_center()
	var r := area.size.length() * 0.5
	var c := Vector2i((mid / Sewers.CELL).floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			for w: Array in s.cells.get(c + Vector2i(x, y), []):
				if Underground._distance(s, w, mid) < r + Sewers.HALF + 0.5:
					return true
	return false


## The basement at tile-local p: its key in WorldStreamer._interiors, or "".
func _cellar_at(k: Vector2i, p: Vector3) -> String:
	for key: String in world._interiors:
		var it: Dictionary = world._interiors[key]
		if it.k == k and it.has("cellar") and not it.cellar.has("cut") and p.y > float(it.cellar.z) and p.y < float(it.cellar.floor) - 0.3 \
				and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), InteriorBuilder._ring(world._loaded[k].data.vec.buildings[it.bi])):
			return key
	return ""


func _here(k: Vector2i) -> Dictionary:
	var tile: Dictionary = world._loaded[k]
	return {"sewers": tile.get("sewers", {}), "bunkers": tile.get("bunkers", [])}


## What the walls at a scene point are made of, "" where nothing is hollow.
func hollow_at(at: Vector3) -> String:
	var k := world.tile_of(world.to_world(at))
	if not world.is_loaded(k):
		return ""
	var p := world.to_tile(k, at)
	var what := hollow(_here(k), p)
	return what if what != "" else ("concrete" if _cellar_at(k, p) != "" else "")


## The wall that a blow lands on. hit: Bullets.ray()'s answer, its normal toward the player. {} if it isn't one of these, else
## {"what": "brick" or "concrete", "at": where in the scene, "out": the way from inside to the earth, "why": "" or what is against it}
func wall_of(hit: Dictionary, look: Vector3) -> Dictionary:
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	var body: Node = hit.collider
	if body.is_in_group("ground"):
		# From outside: is there one right behind the earth?
		# (Where digging stops because of it, look farther: above a vault the earth that stays is thicker.)
		var k := world.tile_of(world.to_world(at))
		var kept := world.is_loaded(k) and Digs._in_shell(_here(k), world.to_tile(k, at + look * 0.12), Digs.SHELL + 0.3)
		for q in 28 if kept else 6:
			for way: Vector3 in ([look, -n, (look + Vector3.DOWN).normalized()] if kept else [look, -n]):
				var p := at + way * 0.05 * q
				var what := hollow_at(p)
				if what != "":
					return {"what": what, "at": p, "out": -way, "why": _against(p)}
		return {}
	var of := body.get_parent()
	if of == null or not (of.name.begins_with("Sewer_") or of.name.begins_with("Bunker") or of.name.begins_with("Cellar")):
		return {}
	var what := hollow_at(at + n * 0.06)
	if what == "" or hollow_at(at - n * 0.30) != "":
		return {}                        # a wall between two rooms, a pipe
	return {"what": what, "at": at, "out": -n, "why": _against(at)}


func _against(at: Vector3) -> String:
	var k := world.tile_of(world.to_world(at))
	var p := world.to_tile(k, at)
	if p.x < 1.6 or p.z < 1.6 or p.x > WorldStreamer.TILE - 1.6 or p.z > WorldStreamer.TILE - 1.6:
		return "Not here"
	return world.digs.refusal(at, true)


## A blow with the pickaxe, `much`: 1 for somebody of average strength. {"broke": whether it is open now, "left": blows}
func strike(wall: Dictionary, much: float) -> Dictionary:
	var k := world.tile_of(world.to_world(wall.at))
	var p := world.to_tile(k, wall.at)
	var entry := []
	for e: Array in _hits:
		if e[0] == k and (e[1] as Vector3).distance_to(p) < SAME:
			entry = e
	if entry.is_empty():
		entry = [k, p, 0.0]
		_hits.append(entry)
		if _hits.size() > 40:
			_hits.pop_front()
	entry[2] += much
	var need: float = BLOWS[wall.what]
	if entry[2] < need - 0.01:
		return {"broke": false, "left": ceili(need - float(entry[2]))}
	_hits.erase(entry)
	open(wall.at, wall.out)
	return {"broke": true, "left": 0}


## Make a hole at a place in the scene. out: the way the earth is.
func open(at: Vector3, out: Vector3) -> void:
	var k := world.tile_of(world.to_world(at))
	var p := world.to_tile(k, at)
	var b := {}
	var balls := []                      # the earth behind it
	if absf(out.y) > 0.8:
		b = bite(p)
		balls.append(at + out * 0.42)
	else:
		# How far is it down to the floor in there?
		var down := 0.0
		while down < DOOR - 0.3 and hollow_at(at - out * 0.12 + Vector3.DOWN * down) != "":
			down += 0.02
		b = bite(p, p.y - down + 0.02 if down < DOOR - 0.3 else -INF)
		var mid: float = (b.box as AABB).get_center().y - p.y
		for up: float in [-0.35, 0.30]:
			balls.append(at + out * 0.42 + Vector3.UP * (mid + up))
	if not bites.has(k):
		bites[k] = []
	bites[k].append(b)
	for ball: Vector3 in balls:
		world.digs.dig(ball, EARTH, false, Digs.THROUGH)
	for key: String in _built.keys():
		var u: Dictionary = _built[key]
		if not is_instance_valid(u.node):
			_built.erase(key)
		elif u.k == k and (u.box as AABB).intersects(b.box):
			_carve(key)
	broken.emit(at)


## The shape of a hole around tile-local p: a rough ball, or one as high as a low door that stands on the floor at height `floor_`.
static func bite(p: Vector3, floor_ := INF) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p.snapped(Vector3.ONE * 0.01))
	var planes := []
	var add := func(n: Vector3, far: float) -> void: planes.append(Plane(n.normalized(), far + n.normalized().dot(p)))
	if floor_ == INF:
		const MANY := 16
		for q in MANY:
			# (Even over a ball, each a little off.)
			var y := 1.0 - (q + 0.5) * 2.0 / MANY
			var a := q * 2.39996 + rng.randf_range(-0.25, 0.25)
			add.call(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)), WIDE * rng.randf_range(0.82, 1.0))
		return {"p": p, "planes": planes, "box": AABB(p - Vector3.ONE * WIDE * 1.4, Vector3.ONE * WIDE * 2.8)}
	var low := floor_ if floor_ > -INF else p.y - DOOR * 0.5
	var high := low + DOOR
	p.y = (low + high) * 0.5
	var half := DOOR * 0.5
	for q in 8:
		add.call(Vector3(cos(TAU * q / 8.0 + rng.randf_range(-0.2, 0.2)), rng.randf_range(-0.10, 0.10), sin(TAU * q / 8.0 + rng.randf_range(-0.2, 0.2))), WIDE * rng.randf_range(0.88, 1.0))
	for q in 6:
		var a := TAU * (q + rng.randf_range(-0.2, 0.2)) / 6.0
		add.call(Vector3(cos(a), rng.randf_range(0.8, 1.3), sin(a)), half * rng.randf_range(0.86, 0.98))
	for q in 5:
		var a := TAU * (q + rng.randf_range(-0.2, 0.2)) / 5.0
		add.call(Vector3(cos(a), rng.randf_range(-1.4, -0.9), sin(a)), half * rng.randf_range(0.98, 1.08))
	add.call(Vector3(rng.randf_range(-0.1, 0.1), 1.0, rng.randf_range(-0.1, 0.1)), half * 0.98)
	planes.append(Plane(Vector3.DOWN, -low - (0.004 if floor_ > -INF else 0.0)))
	return {"p": p, "planes": planes, "box": AABB(p - Vector3(WIDE * 1.4, half + 0.05, WIDE * 1.4), Vector3(WIDE * 2.8, DOOR + 0.1, WIDE * 2.8))}


## The bites of a tile around a box of it.
func near(k: Vector2i, box: AABB) -> Array:
	return bites.get(k, []).filter(func(b): return (b.box as AABB).intersects(box))


## Is there a hole within `reach` of a scene point?
func close(at: Vector3, reach := SHOWN) -> bool:
	if bites.is_empty():
		return false
	var k := world.tile_of(world.to_world(at))
	if not world.is_loaded(k):
		return false
	var p := world.to_tile(k, at)
	return bites.get(k, []).any(func(b): return (b.p as Vector3).distance_to(p) < reach)


# ------------------------------------------------------------------ keeping up

## Something was built below the ground (main thread): it gets the holes it had. node: "Sewer_...", "Bunker" or "Cellar", with a mesh and a body.
func again(key: String, k: Vector2i, node: Node3D, mi: MeshInstance3D) -> void:
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() != 1:
		return
	var solid: CollisionShape3D = null
	for c in node.get_children():
		if c is StaticBody3D and solid == null and c.get_child_count() > 0:
			solid = c.get_child(0) as CollisionShape3D
	_built[key] = {"k": k, "node": node, "mesh": mi, "solid": solid, "box": mi.mesh.get_aabb().grow(0.3)}
	if not near(k, _built[key].box).is_empty():
		_carve(key)


func _carve(key: String) -> void:
	var u: Dictionary = _built[key]
	if not u.has("arr"):
		u["arr"] = (u.mesh.mesh as ArrayMesh).surface_get_arrays(0)
		u["flags"] = (u.mesh.mesh as ArrayMesh).surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		u["faces"] = (u.solid.shape as ConcavePolygonShape3D).get_faces() if u.solid != null and u.solid.shape is ConcavePolygonShape3D else PackedVector3Array()
	var job := {"key": key, "node": u.node, "arr": u.arr, "flags": u.flags, "faces": u.faces, "bites": near(u.k, u.box), "here": _here(u.k),
		"bare": not key.begins_with("Sewer_")}
	if key.begins_with("Cellar_"):
		var it: Dictionary = world._interiors.get(key.trim_prefix("Cellar_"), {})
		if it.is_empty() or not world.is_loaded(u.k):
			return
		job["ring"] = InteriorBuilder._ring(world._loaded[u.k].data.vec.buildings[it.bi])
	u["task"] = int(u.get("task", 0)) + 1
	job["task"] = u.task
	WorkerThreadPool.add_task(func():
		_cut(job)
		_mutex.lock()
		_done.append(job)
		_mutex.unlock(), true)
	_waiting += 1


var _waiting := 0

func pending() -> int:
	return _waiting


func update() -> void:
	if _waiting == 0:
		return
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for job: Dictionary in batch:
		_waiting -= 1
		var u: Dictionary = _built.get(job.key, {})
		if u.is_empty() or not is_instance_valid(u.node) or u.node != job.node or int(u.task) != int(job.task):
			continue
		(u.mesh as MeshInstance3D).mesh = job.mesh
		if u.solid != null:
			(u.solid as CollisionShape3D).shape = job.shape


# ------------------------------------------------------------------ cutting, on a worker thread

## Splits a polygon at a plane: [what is before it, what is behind it]. A polygon is a list of [place, weights of the
## corners of its triangle, whether the side to the next one was cut].
static func _split(poly: Array, plane: Plane) -> Array:
	var over := []
	var under := []
	var d := PackedFloat32Array()
	var any_over := false
	var any_under := false
	for v: Array in poly:
		var x := plane.distance_to(v[0])
		if absf(x) < 0.0004:
			x = 0.0
		d.append(x)
		any_over = any_over or x > 0.0
		any_under = any_under or x < 0.0
	if not any_under:
		return [poly, []]
	if not any_over:
		return [[], poly]
	var n := poly.size()
	for q in n:
		var a: Array = poly[q]
		var b: Array = poly[(q + 1) % n]
		var da := d[q]
		var db := d[(q + 1) % n]
		if da >= 0.0:
			over.append([a[0], a[1], a[2]])
			if da == 0.0 and db < 0.0:
				over[-1][2] = false
		if da <= 0.0:
			under.append([a[0], a[1], a[2]])
			if da == 0.0 and db > 0.0:
				under[-1][2] = true          # along the plane to where it comes back
		if da * db < 0.0:
			var f := da / (da - db)
			var p: Vector3 = (a[0] as Vector3).lerp(b[0], f)
			var w: Vector3 = (a[1] as Vector3).lerp(b[1], f)
			if da > 0.0:
				over.append([p, w, false])
				under.append([p, w, a[2]])
			else:
				under.append([p, w, true])
				over.append([p, w, a[2]])
	return [over if over.size() > 2 else [], under if under.size() > 2 else []]


## Takes the bites out of a polygon: [what is left: polygons, sides of the holes: [from, to] each, which bite they are of].
static func carve(poly: Array, all: Array, skip := -1) -> Array:
	var left := [poly]
	var rims := []
	for q in all.size():
		if q == skip:
			continue
		var kept := []
		for part: Array in left:
			var rest := part
			for v: Array in rest:
				v[2] = false
			var out := []
			for plane: Plane in all[q].planes:
				var two := _split(rest, plane)
				if not two[0].is_empty():
					out.append(two[0])
				rest = two[1]
				if rest.is_empty():
					break
			if rest.is_empty():
				kept.append(part)            # not in it: as it was
				continue
			kept.append_array(out)
			for e in rest.size():
				if rest[e][2] and (rest[e][0] as Vector3).distance_squared_to(rest[(e + 1) % rest.size()][0]) > 1e-6:
					rims.append([rest[e], rest[(e + 1) % rest.size()], q])
		left = kept
	return [left, rims]


static func _poly(a: Vector3, b: Vector3, c: Vector3) -> Array:
	return [[a, Vector3(1, 0, 0), false], [b, Vector3(0, 1, 0), false], [c, Vector3(0, 0, 1), false]]


## A triangle as [corners] without the bites: triangles in a row, for what is only solid.
static func without(a: Vector3, b: Vector3, c: Vector3, all: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for part: Array in carve(_poly(a, b, c), all)[0]:
		for q in range(1, part.size() - 1):
			out.append_array([part[0][0], part[q][0], part[q + 1][0]])
	return out


static func _touches(box: AABB, all: Array, more: float) -> bool:
	for b: Dictionary in all:
		if (b.box as AABB).grow(more).intersects(box):
			return true
	return false


## The arrays of a mesh with new corners between the old ones.
class Corners:
	var arr: Array
	var sizes := {}                      ## array -> numbers for each corner, for those of floats

	func _init(from: Array) -> void:
		arr = from.duplicate()
		var n: int = arr[Mesh.ARRAY_VERTEX].size()
		for q in arr.size():
			if arr[q] != null and q != Mesh.ARRAY_INDEX:
				arr[q] = arr[q].duplicate()
				if arr[q] is PackedFloat32Array:
					sizes[q] = arr[q].size() / n

	## One between corners i0, i1, i2.
	func add(i: Array, w: Vector3) -> int:
		var at: int = arr[Mesh.ARRAY_VERTEX].size()
		for q in arr.size():
			if arr[q] == null or q == Mesh.ARRAY_INDEX:
				continue
			if sizes.has(q):
				var s: int = sizes[q]
				for k in s:
					# (Packed numbers: none between them.)
					arr[q].append(arr[q][int(i[0]) * s + k])
			else:
				var x: Variant = arr[q][i[0]] * w.x + arr[q][i[1]] * w.y + arr[q][i[2]] * w.z
				if q == Mesh.ARRAY_COLOR:
					x.a = arr[q][i[0]].a          # (the number of a texture)
				arr[q].append(x)
		return at

	func put(which: int, at: int, value: Variant) -> void:
		if arr[which] != null:
			arr[which][at] = value


static func _cut(job: Dictionary) -> void:
	var all: Array = job.bites
	var c := Corners.new(job.arr)
	var v: PackedVector3Array = job.arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = job.arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = job.arr[Mesh.ARRAY_TEX_UV]
	var color: PackedColorArray = job.arr[Mesh.ARRAY_COLOR]
	var uv2: Variant = job.arr[Mesh.ARRAY_TEX_UV2]
	var idx: PackedInt32Array = job.arr[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	var rim_faces := PackedVector3Array()
	for t in range(0, idx.size(), 3):
		var i := [idx[t], idx[t + 1], idx[t + 2]]
		var p := [v[i[0]], v[i[1]], v[i[2]]]
		var box := AABB(p[0], Vector3.ZERO).expand(p[1]).expand(p[2])
		if not _touches(box, all, SKIN):
			out.append_array(i)
			continue
		var n: Vector3 = (nrm[i[0]] + nrm[i[1]] + nrm[i[2]]).normalized()
		var flat: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		if flat.dot(n) < 0.0:
			flat = -flat
		var layer := roundi(color[i[0]].a * 255.0)
		# A wall with earth behind it is thick, anything else (pipes, water, lamps, walls between rooms) is a sheet.
		var mid: Vector3 = (p[0] + p[1] + p[2]) / 3.0
		var wall: bool = layer != S_.F_METAL and (job.bare or absf((uv2[i[0]] as Vector2).x) < 0.5) and _behind(job, mid, flat)
		var cut := [[_poly(p[0], p[1], p[2])], []]
		if _touches(box, all, 0.0):
			cut = carve(cut[0][0], all)
		if cut[1].is_empty() and cut[0].size() == 1:
			out.append_array(i)
		else:
			for part: Array in cut[0]:
				var ids := part.map(func(e): return c.add(i, e[1]))
				for q in range(1, ids.size() - 1):
					out.append_array([ids[0], ids[q], ids[q + 1]])
		if not wall:
			continue
		# Its back, for somebody who digs along behind it: at the wall itself, so that no corner is open, and where it ends.
		for part: Array in cut[0]:
			for deep: float in [0.004, THICK]:
				var ids := part.map(func(e):
					var o := c.add(i, e[1])
					c.put(Mesh.ARRAY_VERTEX, o, e[0] - flat * deep)
					c.put(Mesh.ARRAY_NORMAL, o, -flat)
					c.put(Mesh.ARRAY_COLOR, o, _dull(c.arr[Mesh.ARRAY_COLOR][o]))
					return o)
				for q in range(1, ids.size() - 1):
					out.append_array([ids[0], ids[q + 1], ids[q]])
		# The rim of the hole.
		for r: Array in cut[1]:
			var a: Vector3 = r[0][0]
			var b: Vector3 = r[1][0]
			var far := -flat * THICK
			var inward: Vector3 = (all[r[2]].p as Vector3) - (a + b) * 0.5
			var u0 := _mix(uv, i, r[0][1])
			var u1 := _mix(uv, i, r[1][1])
			var across := (u1 - u0).orthogonal().normalized() * THICK if u0.distance_to(u1) > 0.001 and u0 != InteriorBuilder.NO_UV else Vector2.ZERO
			for tri: Array in [[[a, r[0][1], u0], [b, r[1][1], u1], [b + far, r[1][1], u1 + across]], [[a, r[0][1], u0], [b + far, r[1][1], u1 + across], [a + far, r[0][1], u0 + across]]]:
				var face: Vector3 = (tri[2][0] - tri[0][0]).cross(tri[1][0] - tri[0][0])
				if face.length_squared() < 1e-10:
					continue
				var to := face.normalized() * (1.0 if face.dot(inward) > 0.0 else -1.0)
				var parts: Array = carve(_poly(tri[0][0], tri[1][0], tri[2][0]), all, r[2])[0] if all.size() > 1 else [_poly(tri[0][0], tri[1][0], tri[2][0])]
				for part: Array in parts:
					var ids := []
					for e: Array in part:
						var w: Vector3 = e[1]
						var o := c.add(i, tri[0][1] * w.x + tri[1][1] * w.y + tri[2][1] * w.z)
						c.put(Mesh.ARRAY_VERTEX, o, e[0])
						c.put(Mesh.ARRAY_NORMAL, o, to)
						c.put(Mesh.ARRAY_TEX_UV, o, tri[0][2] * w.x + tri[1][2] * w.y + tri[2][2] * w.z)
						c.put(Mesh.ARRAY_COLOR, o, _dull(c.arr[Mesh.ARRAY_COLOR][o]))
						ids.append(o)
					for q in range(1, ids.size() - 1):
						var three := [ids[0], ids[q], ids[q + 1]] if face.dot(to) > 0.0 else [ids[0], ids[q + 1], ids[q]]
						out.append_array(three)
						rim_faces.append_array([part[0][0], part[q][0], part[q + 1][0]])
	c.arr[Mesh.ARRAY_INDEX] = out
	var mesh := ArrayMesh.new()
	if not out.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c.arr, [], {}, job.flags)
	job["mesh"] = mesh
	var faces: PackedVector3Array = job.faces
	var solid := rim_faces
	for t in range(0, faces.size(), 3):
		if _touches(AABB(faces[t], Vector3.ZERO).expand(faces[t + 1]).expand(faces[t + 2]), all, 0.0):
			solid.append_array(without(faces[t], faces[t + 1], faces[t + 2], all))
		else:
			solid.append_array([faces[t], faces[t + 1], faces[t + 2]])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(solid)
	job["shape"] = shape


## Is there earth behind this piece of a wall?
static func _behind(job: Dictionary, mid: Vector3, n: Vector3) -> bool:
	if job.has("ring"):
		return not Geometry2D.is_point_in_polygon(Vector2(mid.x - n.x * 0.15, mid.z - n.z * 0.15), job.ring) or n.y > 0.7
	return hollow(job.here, mid - n * 0.12) == ""


static func _dull(c: Color) -> Color:
	return Color(c.r * 0.82, c.g * 0.78, c.b * 0.74, c.a)


static func _mix(a: PackedVector2Array, i: Array, w: Vector3) -> Vector2:
	return a[i[0]] * w.x + a[i[1]] * w.y + a[i[2]] * w.z
