class_name FurnitureStreamer
extends RefCounted
## Furnishes the homes near the player (see HomeFurnish) in the background and takes the furniture
## away again behind them. Small buildings are furnished whole; in a block of flats only the
## rooms round the player are. An All-Mart comes in blocks (AllMartFloor), each on its own; the others
## are flat pictures of their shelves.

const SHOW := 30.0               ## furnish homes this close (meters)
const KEEP := 45.0               ## and clear them out past this
const MAX_HOMES := 8
const MAX_JOBS := 2
const WHOLE := 34                ## buildings with up to this many rooms are done whole
const GROW := 6                  ## a room full of plants counts as this many
const AROUND := 20.0             ## in bigger ones, rooms this close
const CELL := 7.0                ## walking this far in a big building brings in the next rooms
static var blocks_at := [22.0, 30.0]     ## the blocks of an All-Mart come this close and go past this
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


func _start(key: String, part: String, rooms: Array) -> void:
	var id := WorkerThreadPool.add_task(func():
		var r := HomeFurnish.build(rooms.filter(func(e): return int(e.k) >= 0))
		var below := rooms.filter(func(e): return int(e.k) < 0)
		if not below.is_empty():
			r["below"] = HomeFurnish.build(below)        # it has its own light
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
	if _done.is_empty():
		return
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for e: Array in batch:
		var it: Dictionary = interiors.get(e[0], more.get(e[0], {}))
		if it.has("mart"):
			_put_block(e[0], it, int(e[1]), e[2])
			continue
		if it.get("asked", "") != e[1] or it.node == null or not is_instance_valid(it.node):
			continue       # left behind meanwhile
		_clear(it)
		it["asked"] = e[1]
		it["furniture"] = _node(e[2])
		it["containers"] = e[2].get("containers", [])
		if e[2].has("below"):
			var below := _node(e[2].below, it.dark if it.has("dark") else null)
			below.name = "Below"
			below.visible = not it.has("below") or it.below.visible
			it.furniture.add_child(below)
			it.containers.append_array(e[2].below.get("containers", []))
		for c: Dictionary in it.containers:
			c["key"] = "%s/%s" % [e[0], c.key]      # the same in every game: tile, building, room, piece
		it.node.add_child(it.furniture)


# ------------------------------------------------------------------ All-Mart

## An All-Mart's inside is there: its signs and lamps, and the shelves as they look from afar.
func open_mart(it: Dictionary, over: ArrayMesh) -> void:
	var node := Node3D.new()
	node.name = "Mart"
	it.node.add_child(node)
	var add := func(mesh: ArrayMesh) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = WorldAssets.furniture_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		return mi
	if over != null:
		add.call(over)
	it["mart"] = {}           # number of a home -> {"node", "containers"}, "asked" while it is made
	it["far"] = {}
	it["containers"] = []
	for n in it.homes.size():
		if it.homes[n].get("far") != null:
			it.far[n] = add.call(it.homes[n].far)
			it.homes[n].erase("far")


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
		if it.mart.has(n):
			if dist > blocks_at[1] and it.mart[n] is Dictionary:
				_drop_block(it, n)
		elif inside and dist < blocks_at[0]:
			want.append([dist, n])
	want.sort()
	for w: Array in want:
		if _tasks.size() >= MAX_JOBS:
			return
		it.mart[w[1]] = "asked"
		_start(key, str(w[1]), [it.homes[w[1]]])


func _put_block(key: String, it: Dictionary, n: int, r: Dictionary) -> void:
	if it.node == null or not is_instance_valid(it.node) or it.mart.get(n) is Dictionary:
		return
	var node := _node(r)
	it.node.add_child(node)
	it.mart[n] = {"node": node, "containers": r.get("containers", [])}
	for c: Dictionary in it.mart[n].containers:
		c["key"] = "%s/%s" % [key, c.key]
	if it.far.has(n):
		it.far[n].visible = false
	_gather(it)


func _drop_block(it: Dictionary, n: int) -> void:
	it.mart[n].node.queue_free()
	it.mart.erase(n)
	if it.far.has(n):
		it.far[n].visible = true
	_gather(it)


static func _gather(it: Dictionary) -> void:
	var all := []
	for n: int in it.mart:
		if it.mart[n] is Dictionary:
			all.append_array(it.mart[n].containers)
	it["containers"] = all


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


## Wait for everything still running (before the game ends).
func finish() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
