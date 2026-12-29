class_name FurnitureStreamer
extends RefCounted
## Furnishes the homes near the player (see HomeFurnish) in the background and takes the furniture
## away again behind them. Small buildings are furnished whole; in a block of flats only the
## rooms round the player are. An All-Mart comes in blocks (AllMartFloor), each on its own; the others
## are flat pictures of their shelves. A mall comes store by store (MallFurnish), only on the player's floor; what
## is farther away is made as a plain picture of itself first. The State Capitol (CapitolFurnish) comes like a mall, with
## pictures ("afar") only of the big rooms. At a self storage place each unit comes by itself, and only once its door is open.

const SHOW := 30.0               ## furnish homes this close (meters)
const KEEP := 45.0               ## and clear them out past this
const MAX_HOMES := 8
const MAX_JOBS := 2
const WHOLE := 34                ## buildings with up to this many rooms are done whole
const GROW := 6                  ## a room full of plants counts as this many
const AROUND := 20.0             ## in bigger ones, rooms this close
const CELL := 7.0                ## walking this far in a big building brings in the next rooms
static var blocks_at := [22.0, 30.0]     ## the blocks of an All-Mart come this close and go past this
const FAR := [55.0, 70.0]        ## the same for the pictures of a mall's stores
const FLOOR := 3.4               ## stores this much higher or lower than the player are on another floor
const FINE := 15.0               ## handles, legs and other small parts are drawn this close

var world: WorldStreamer
var _tasks := {}                 ## task id -> key of the interior
var _done: Array = []
var _waiting: Array = []             ## finished, waiting for their frame to come into the world
var _mutex := Mutex.new()
var gone := {}                   ## what somebody took from where: see Stash, which these two belong to
var less := {}


func _init(streamer: WorldStreamer) -> void:
	world = streamer


func pending() -> int:
	return _tasks.size() + _done.size() + _waiting.size()


## Start on homes that came near, clear those left behind. interiors: WorldStreamer._interiors.
func update(interiors: Dictionary, target: Vector3) -> void:
	var near := []
	for key: String in interiors:
		var it: Dictionary = interiors[key]
		if it.node == null or it.get("homes", []).is_empty() or not world.is_loaded(it.k):
			continue
		var p := world.to_tile(it.k, target)
		var dist := WorldStreamer._rect_dist(_box(it), Vector2(p.x, p.z))
		if dist < (KEEP if it.has("furniture") else SHOW):
			if it.has("mart"):
				_blocks(key, it, p, dist < SHOW)
			else:
				near.append([dist, key, p])
		elif it.has("furniture"):
			_clear(it)
	near.sort_custom(func(a, b): return a[0] < b[0])
	for n in near.size():
		var it: Dictionary = interiors[near[n][1]]
		if n >= MAX_HOMES:
			_clear(it)
			continue
		var part := _part(it.homes, near[n][2])
		if it.get("asked", "") == part or _tasks.size() >= MAX_JOBS or near[n][1] in _tasks.values():
			continue
		it["asked"] = part
		_start(near[n][1], part, _rooms(it.homes, part))


func _box(it: Dictionary) -> Rect2:
	return it.bb if it.has("bb") else world.door_of(it.k, it.bi).bb        # (a bunker has no doors)


## Which part of a building to furnish, for somebody standing at p: "all", or storey and place.
static func _part(homes: Array, p: Vector3) -> String:
	var many := homes.size()
	for e: Dictionary in homes:
		if e.room.role == "wd_grow":
			many += GROW - 1
	if many <= WHOLE:
		return "all"
	var level := 0
	for e: Dictionary in homes:
		if float(e.z) < p.y + 0.5 and int(e.k) > level:
			level = e.k
		elif int(e.k) < 0 and p.y < float(e.z) + 2.0:
			level = -1
	return "%d %d %d" % [level, floori(p.x / CELL), floori(p.z / CELL)]


static func _rooms(homes: Array, part: String) -> Array:
	if part == "all":
		return homes
	var a := part.split(" ")
	var c := (Vector2(int(a[1]), int(a[2])) + Vector2(0.5, 0.5)) * CELL
	return homes.filter(func(e): return absi(int(e.k) - int(a[0])) <= 1 and c.distance_to(e.c) < AROUND)


## Make the picture of a store from afar, as part "far <number>".
func _start_far(key: String, n: int, e: Dictionary) -> void:
	var id := WorkerThreadPool.add_task(func():
		var maker := StorageMaker.new()
		maker.far = true
		maker.sack = Ransack.of(e)
		for p: Dictionary in HomeFurnish.furnisher(e).furnish(e):
			maker.make(p.d, p.s, p.l, HomeFurnish.place(e.room.frame, p, float(e.z)), int(p.seed))
		_mutex.lock()
		_done.append([key, "far %d" % n, {"mesh": maker.main.mesh()}])
		_mutex.unlock())
	_tasks[id] = key


func _start(key: String, part: String, rooms: Array) -> void:
	var taken: Dictionary = gone.get(key, {}).duplicate()
	var left: Dictionary = less.get(key, {}).duplicate(true)
	var id := WorkerThreadPool.add_task(func():
		var r := HomeFurnish.build(rooms.filter(func(e): return int(e.k) >= 0), taken, left, true)
		var below := rooms.filter(func(e): return int(e.k) < 0)
		if not below.is_empty():
			r["below"] = HomeFurnish.build(below, taken, left, true)        # it has its own light
		_mutex.lock()
		_done.append([key, part, r])
		_mutex.unlock())
	_tasks[id] = key


## Put finished furniture into the world.
func collect(interiors: Dictionary, more := {}) -> void:
	for id in _tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	if _done.is_empty() and _waiting.is_empty():
		return
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	_waiting.append_array(batch)
	# (One building's furniture a frame, more only if there is little of it: see WorldStreamer._collect_interiors().)
	batch = []
	var until := Time.get_ticks_usec() + 2500
	while not _waiting.is_empty() and (batch.is_empty() or Time.get_ticks_usec() < until):
		var first: Array = _waiting[0]
		if first.size() < 4:
			# What is solid of it gets a frame of its own before: the physics engine sorts a shape's faces when it first comes into
			# the world, which was most of the work of putting furniture in, and remembers that for the real body.
			if not batch.is_empty():
				break
			first.append(_solid_ahead(first[2], interiors.get(first[0], more.get(first[0], {}))))
			if first[3] != null:
				break
		batch.append(_waiting.pop_front())
	for e: Array in batch:
		if e[3] != null and is_instance_valid(e[3]):
			e[3].queue_free()
		var it: Dictionary = interiors.get(e[0], more.get(e[0], {}))
		if it.has("mart"):
			if String(e[1]).begins_with("far"):
				_put_far(it, int(String(e[1]).substr(4)), e[2].mesh)
			else:
				_put_block(e[0], it, int(e[1]), e[2])
			continue
		if it.get("asked", "") != e[1] or it.node == null or not is_instance_valid(it.node):
			continue       # left behind meanwhile
		_clear(it)
		it["asked"] = e[1]
		it["furniture"] = _node(e[2])
		it["containers"] = e[2].get("containers", [])
		it["props"] = [e[2].props] if e[2].has("props") else []
		if e[2].has("below"):
			var below := _node(e[2].below, it.dark if it.has("dark") else null)
			below.name = "Below"
			below.visible = not it.has("below") or it.below.visible
			it.furniture.add_child(below)
			it.containers.append_array(e[2].below.get("containers", []))
			if e[2].below.has("props"):
				it.props.append(e[2].below.props)
		for c: Dictionary in it.containers:
			c["key"] = "%s/%s" % [e[0], c.key]      # the same in every game: tile, building, room, piece
		it.node.add_child(it.furniture)
		_catch_up(e[0], it.props)


## A body that touches nothing, with the shapes of furniture that comes in in the next frame. Null if there is nothing to do.
static func _solid_ahead(r: Dictionary, it: Dictionary) -> StaticBody3D:
	if it.get("node") == null or not is_instance_valid(it.node):
		return null
	var once: StaticBody3D = null
	for part: Dictionary in [r, r.get("below", {})]:
		var shape: Shape3D = part.get("shape")
		if shape == null:
			continue
		if once == null:
			once = StaticBody3D.new()
			once.collision_layer = 0
			once.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = shape
		once.add_child(cs)
	if once != null:
		it.node.add_child(once)
	return once


# ------------------------------------------------------------------ All-Mart

## An All-Mart's, a mall's or the Capitol's inside is there: its signs and lamps, and the shelves as they look from afar.
func open_mart(it: Dictionary, over: ArrayMesh) -> void:
	var node := Node3D.new()
	node.name = "Mart"
	it.node.add_child(node)
	it["mart"] = {}           # number of a home -> {"node", "containers"}, "asked" while it is made
	it["far"] = {}            # ... -> its picture from afar, or null while it is made
	it["far_node"] = node
	it["containers"] = []
	if over != null:
		_picture(it, over)
	for n in it.homes.size():
		if it.homes[n].get("far") != null:
			it.far[n] = _picture(it, it.homes[n].far)
			it.homes[n].erase("far")


func _picture(it: Dictionary, mesh: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = WorldAssets.furniture_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.far_node.add_child(mi)
	return mi


func _blocks(key: String, it: Dictionary, p: Vector3, inside: bool) -> void:
	var here := Vector2(p.x, p.z)
	var want := []
	for n in it.homes.size():
		var e: Dictionary = it.homes[n]
		var dist: float = here.distance_to(e.c)
		if e.has("half"):
			var d := here - (e.c as Vector2)
			var o := Vector2(absf(d.dot(e.ex)), absf(d.dot(Vector2(-e.ex.y, e.ex.x)))) - (e.half as Vector2)
			dist = o.max(Vector2.ZERO).length()
		var mall: bool = e.of in ["mall", "capitol"]
		if mall and int(e.k) >= 0 and e.get("afar", true):
			if it.far.has(n):
				if dist > FAR[1] and it.far[n] != null:
					it.far[n].queue_free()
					it.far.erase(n)
			elif dist < FAR[0] and inside:
				want.append([dist + 20.0, n, true])        # (what is close comes first)
		if e.has("unit") and dist > 0.4 and not _stands_open(key, it, e):
			dist = INF
		if e.of in ["mall", "stadium"] and absf(float(e.z) - p.y) > FLOOR:
			dist = INF
		if it.mart.has(n):
			if dist > blocks_at[1] and it.mart[n] is Dictionary:
				_drop_block(it, n)
		elif inside and dist < blocks_at[0]:
			want.append([dist, n, false])
	want.sort()
	for w: Array in want:
		if _tasks.size() >= MAX_JOBS:
			return
		if w[2]:
			it.far[w[1]] = null
			_start_far(key, w[1], it.homes[w[1]])
			continue
		it.mart[w[1]] = "asked"
		_start(key, str(w[1]), [it.homes[w[1]]])


## Can one look into this storage unit?
func _stands_open(key: String, it: Dictionary, e: Dictionary) -> bool:
	if not it.has("unit_doors"):
		it["unit_doors"] = {}
		var doors := InteriorBuilder.leaves(world.door_of(it.k, it.bi))
		for n in doors.size():
			if doors[n].has("unit"):
				it.unit_doors[doors[n].unit] = it.unit_doors.get(doors[n].unit, []) + [n]
	if it.unit_doors.get(e.unit, []).any(func(n): return world.openings.is_open(key, n)):
		e["open_at"] = Time.get_ticks_msec()
		return true
	return Time.get_ticks_msec() - int(e.get("open_at", -9999)) < 2500          # (until the door is all the way down)


func _put_far(it: Dictionary, n: int, mesh: ArrayMesh) -> void:
	if it.node == null or not is_instance_valid(it.node) or it.far.get(n) != null:
		return
	it.far[n] = _picture(it, mesh)
	it.far[n].visible = not it.mart.get(n) is Dictionary


func _put_block(key: String, it: Dictionary, n: int, r: Dictionary) -> void:
	if it.node == null or not is_instance_valid(it.node) or it.mart.get(n) is Dictionary:
		return
	var below := r.has("below")
	var node := _node(r.below if below else r, it.get("dark") if below else null)
	it.node.add_child(node)
	it.mart[n] = {"node": node, "containers": (r.below if below else r).get("containers", []), "props": (r.below if below else r).get("props")}
	for c: Dictionary in it.mart[n].containers:
		c["key"] = "%s/%s" % [key, c.key]
	if it.far.get(n) != null:
		it.far[n].visible = false
	_gather(it)
	if it.mart[n].props != null:
		_catch_up(key, [it.mart[n].props])


func _drop_block(it: Dictionary, n: int) -> void:
	it.mart[n].node.queue_free()
	it.mart.erase(n)
	if it.far.get(n) != null:
		it.far[n].visible = true
	_gather(it)


static func _gather(it: Dictionary) -> void:
	var all := []
	var props := []
	for n: int in it.mart:
		if it.mart[n] is Dictionary:
			all.append_array(it.mart[n].containers)
			if it.mart[n].props != null:
				props.append(it.mart[n].props)
	it["containers"] = all
	it["props"] = props


## What was taken while the furniture was still being made again.
func _catch_up(key: String, props: Array) -> void:
	if not gone.has(key):
		return
	for p: Props in props:
		for t: Dictionary in p.things.duplicate():
			if gone[key].has(t.key):
				p.take(t)


static func _node(r: Dictionary, material: Material = null) -> Node3D:
	var node := Node3D.new()
	node.name = "Furniture"
	if not r.has("main"):
		return node
	for part: String in ["main", "fine", "shadow"]:
		var mesh: ArrayMesh = r[part]
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part.capitalize()
		mi.mesh = mesh
		mi.material_override = WorldAssets.furniture_shadow_material() if part == "shadow" else (material if material != null else WorldAssets.furniture_material())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # no sun in here
		if part != "main":
			mi.visibility_range_end = FINE + mesh.get_aabb().size.length() * 0.5
		node.add_child(mi)
	if r.shape != null:
		var body := StaticBody3D.new()
		body.add_to_group("furniture")
		body.set_meta("props", true)         # Props.surface() knows it better
		var cs := CollisionShape3D.new()
		cs.shape = r.shape
		body.add_child(cs)
		node.add_child(body)
	return node


static func _clear(it: Dictionary) -> void:
	if it.has("mart"):
		return
	if it.has("furniture") and is_instance_valid(it.furniture):
		it.furniture.queue_free()
	it.erase("furniture")
	it.erase("containers")
	it.erase("props")
	it.erase("asked")


## What can be searched within reach of a point in the scene: [[container, Transform3D], ...]. The
## transform is where its box is in the scene.
func containers_near(interiors: Dictionary, at: Vector3, within: float) -> Array:
	var out := []
	for key: String in interiors:
		var it: Dictionary = interiors[key]
		if not it.has("containers") or not is_instance_valid(it.node) or not world.is_loaded(it.k):
			continue
		var p := world.to_tile(it.k, at)
		if WorldStreamer._rect_dist(_box(it), Vector2(p.x, p.z)) > within:
			continue
		for c: Dictionary in it.containers:
			var box: AABB = c.box
			var there: Transform3D = c.at
			if there.origin.distance_squared_to(p) > pow(within + 3.0, 2.0):
				continue
			var local := there.affine_inverse() * p
			if local.distance_to(local.clamp(box.position, box.end)) < within:
				out.append([c, it.node.global_transform * there])
	return out


## The loose things within reach of a point in the scene: [[thing, Transform3D of it in the scene, key of the building], ...].
func things_near(interiors: Dictionary, at: Vector3, within: float) -> Array:
	var out := []
	for key: String in interiors:
		var it: Dictionary = interiors[key]
		if not it.has("props") or it.node == null or not is_instance_valid(it.node) or not world.is_loaded(it.k):
			continue
		var p := world.to_tile(it.k, at)
		for props: Props in it.props:
			for e: Array in props.near(p, within):
				out.append([e[0], it.node.global_transform * (e[0].at as Transform3D), key])
	return out


## Where a line in the scene meets furniture as it is drawn: {"position", "normal", "props", "piece": which of its pieces, "house": key of the
## building, "home": what WorldStreamer knows of it} or {}.
func surface(interiors: Dictionary, from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	for key: String in interiors:
		var it: Dictionary = interiors[key]
		if not it.has("props") or it.node == null or not is_instance_valid(it.node) or not world.is_loaded(it.k):
			continue
		var here: Transform3D = it.node.global_transform
		var back := here.affine_inverse()
		for props: Props in it.props:
			var hit := props.surface(back * from, back * to)
			if not hit.is_empty() and (best.is_empty() or from.distance_squared_to(here * (hit.position as Vector3)) < from.distance_squared_to(best.position)):
				best = {"position": here * (hit.position as Vector3), "normal": here.basis * (hit.normal as Vector3), "piece": hit.piece, "props": props, "house": key, "home": it}
	return best


## The pieces of furniture whose box a point is in: [[Transform3D of the left back corner in the scene, size], ...]
func pieces_at(interiors: Dictionary, p: Vector3) -> Array:
	var out := []
	for key: String in interiors:
		var it: Dictionary = interiors[key]
		if not it.has("props") or it.node == null or not is_instance_valid(it.node) or not world.is_loaded(it.k):
			continue
		var here: Transform3D = it.node.global_transform
		var q := here.affine_inverse() * p
		for props: Props in it.props:
			for m: Dictionary in props.made:
				if not m.has("gone") and AABB(Vector3.ZERO, m.s).has_point((m.at as Transform3D).affine_inverse() * q):
					out.append([here * (m.at as Transform3D), m.s])
	return out


## Wait for everything still running (before the game ends).
func finish() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
