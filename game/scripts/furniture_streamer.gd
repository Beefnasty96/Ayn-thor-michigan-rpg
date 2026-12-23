class_name FurnitureStreamer
extends RefCounted
## Furnishes the homes near the player (see HomeFurnish) in the background and takes the furniture
## away again behind them. Small buildings are furnished whole; in a block of flats only the
## rooms round the player are.

const SHOW := 30.0               ## furnish homes this close (meters)
const KEEP := 45.0               ## and clear them out past this
const MAX_HOMES := 8
const MAX_JOBS := 2
const WHOLE := 34                ## buildings with up to this many rooms are done whole
const AROUND := 20.0             ## in bigger ones, rooms this close
const CELL := 7.0                ## walking this far in a big building brings in the next rooms
const FINE := 15.0               ## handles, legs and other small parts are drawn this close

var world: WorldStreamer
var _tasks := {}                 ## task id -> key of the interior
var _done: Array = []
var _mutex := Mutex.new()


func _init(streamer: WorldStreamer) -> void:
	world = streamer


func pending() -> int:
	return _tasks.size() + _done.size()


## Start on homes that came near, clear those left behind. interiors: WorldStreamer._interiors.
func update(interiors: Dictionary, target: Vector3) -> void:
	var near := []
	for key: String in interiors:
		var it: Dictionary = interiors[key]
		if it.node == null or it.get("homes", []).is_empty() or not world.is_loaded(it.k):
			continue
		var p := world.to_tile(it.k, target)
		var dist := WorldStreamer._rect_dist(world.door_of(it.k, it.bi).bb, Vector2(p.x, p.z))
		if dist < (KEEP if it.has("furniture") else SHOW):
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


## Which part of a building to furnish, for somebody standing at p: "all", or storey and place.
static func _part(homes: Array, p: Vector3) -> String:
	if homes.size() <= WHOLE:
		return "all"
	var level := 0
	for e: Dictionary in homes:
		if float(e.z) < p.y + 0.5 and int(e.k) > level:
			level = e.k
	return "%d %d %d" % [level, floori(p.x / CELL), floori(p.z / CELL)]


static func _rooms(homes: Array, part: String) -> Array:
	if part == "all":
		return homes
	var a := part.split(" ")
	var c := (Vector2(int(a[1]), int(a[2])) + Vector2(0.5, 0.5)) * CELL
	return homes.filter(func(e): return absi(int(e.k) - int(a[0])) <= 1 and c.distance_to(e.c) < AROUND)


func _start(key: String, part: String, rooms: Array) -> void:
	var id := WorkerThreadPool.add_task(func():
		var r := HomeFurnish.build(rooms)
		_mutex.lock()
		_done.append([key, part, r])
		_mutex.unlock())
	_tasks[id] = key


## Put finished furniture into the world.
func collect(interiors: Dictionary) -> void:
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
		var it: Dictionary = interiors.get(e[0], {})
		if it.get("asked", "") != e[1] or it.node == null or not is_instance_valid(it.node):
			continue       # left behind meanwhile
		_clear(it)
		it["asked"] = e[1]
		it["furniture"] = _node(e[2])
		it["containers"] = e[2].get("containers", [])
		for c: Dictionary in it.containers:
			c["key"] = "%s/%s" % [e[0], c.key]      # the same in every game: tile, building, room, piece
		it.node.add_child(it.furniture)


static func _node(r: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.name = "Furniture"
	if r.is_empty():
		return node
	for part: String in ["main", "fine", "shadow"]:
		var mesh: ArrayMesh = r[part]
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part.capitalize()
		mi.mesh = mesh
		mi.material_override = WorldAssets.furniture_shadow_material() if part == "shadow" else WorldAssets.furniture_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # no sun in here
		if part != "main":
			mi.visibility_range_end = FINE + mesh.get_aabb().size.length() * 0.5
		node.add_child(mi)
	if r.shape != null:
		var body := StaticBody3D.new()
		body.add_to_group("furniture")
		var cs := CollisionShape3D.new()
		cs.shape = r.shape
		body.add_child(cs)
		node.add_child(body)
	return node


static func _clear(it: Dictionary) -> void:
	if it.has("furniture") and is_instance_valid(it.furniture):
		it.furniture.queue_free()
	it.erase("furniture")
	it.erase("containers")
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
		if WorldStreamer._rect_dist(world.door_of(it.k, it.bi).bb, Vector2(p.x, p.z)) > within:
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


## Wait for everything still running (before the game ends).
func finish() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
