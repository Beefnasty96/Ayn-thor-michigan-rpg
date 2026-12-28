class_name FarmStreamer
extends RefCounted
## Builds the insides of the barns near the player on worker threads and takes them away again (see BarnInside).

const NEAR := 70.0               ## meters from a barn's walls
const KEEP := 95.0
const FINE := 40.0
const MOST := 14

var world: WorldStreamer
var _barns := {}                 ## id -> {"k", "bb", "node" (null while it is built), "containers", "ways", "barn"}
var _tasks := {}
var _done := []
var _lock := Mutex.new()


func _init(w: WorldStreamer) -> void:
	world = w


func update(p: Vector3) -> void:
	var c := world.tile_of(world.to_world(p))
	for id: String in _barns.keys():
		var it: Dictionary = _barns[id]
		# (Not "node == null": that is also true once the node went away with its tile.)
		if _tasks.has(id):
			continue
		var at := world.to_tile(it.k, p)
		if not is_instance_valid(it.node) or not world.is_loaded(it.k) or it.tile != world._loaded[it.k].node or WorldStreamer._rect_dist(it.bb, Vector2(at.x, at.z)) > KEEP:
			if is_instance_valid(it.node):
				it.node.queue_free()
			_barns.erase(id)
	# The nearest ones first; if there are too many, not the ones far away.
	var list := []
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not world._loaded.has(k) or world._loaded[k].lod != MapTileBuilder.LOD_NEAR:
				continue
			var at := world.to_tile(k, p)
			var here := Vector2(at.x, at.z)
			for f: Dictionary in world._loaded[k].data.get("farms", []):
				if here.distance_to(f.p) > float(f.reach) + NEAR:
					continue
				for b: Dictionary in f.barns:
					var far := WorldStreamer._rect_dist(box_of(b), here)
					if not _barns.has(b.id) and b.has("shapes") and far < NEAR:
						list.append([far, k, b])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for e: Array in list:
		if _barns.size() >= MOST:
			var last := ""
			var most: float = e[0] + 5.0
			for id: String in _barns:
				if _tasks.has(id):
					continue
				var there := world.to_tile(_barns[id].k, p)
				var far := WorldStreamer._rect_dist(_barns[id].bb, Vector2(there.x, there.z))
				if far > most:
					most = far
					last = id
			if last == "":
				return
			_barns[last].node.queue_free()
			_barns.erase(last)
		_begin(e[1], e[2])


static func box_of(b: Dictionary) -> Rect2:
	if not b.has("bb"):
		var r := Rect2(b.parts[0].c, Vector2.ZERO)
		for e: Dictionary in b.parts:
			for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				r = r.expand((e.c as Vector2) + (e.u as Vector2) * float(e.hl) * s.x + (e.u as Vector2).orthogonal() * float(e.hw) * s.y)
		b["bb"] = r
	return b.bb


func _begin(k: Vector2i, b: Dictionary) -> void:
	var t: Dictionary = world._loaded[k].data
	_barns[b.id] = {"k": k, "bb": box_of(b), "node": null, "barn": b, "tile": world._loaded[k].node}
	var id: String = b.id
	var task := WorkerThreadPool.add_task(func():
		var res := BarnInside.build(b, t)
		_lock.lock()
		_done.append([id, res])
		_lock.unlock(), true)
	_tasks[id] = task


func collect() -> void:
	_lock.lock()
	var list := _done
	_done = []
	_lock.unlock()
	for e: Array in list:
		WorkerThreadPool.wait_for_task_completion(_tasks[e[0]])
		_tasks.erase(e[0])
		if not _barns.has(e[0]):
			continue
		var it: Dictionary = _barns[e[0]]
		if not world.is_loaded(it.k) or it.tile != world._loaded[it.k].node:
			_barns.erase(e[0])
			continue
		it["node"] = show(e[1], (it.bb as Rect2).size.length() * 0.5)
		it["containers"] = e[1].containers
		it["ways"] = e[1].ways
		world._loaded[it.k].node.add_child(it.node)


static func show(parts: Dictionary, reach: float) -> Node3D:
	var hold := Node3D.new()
	hold.name = "Barn"
	hold.add_to_group("barns")
	for part: String in ["main", "fine", "shadow"]:
		if parts[part] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part.capitalize()
		mi.mesh = parts[part]
		mi.material_override = WorldAssets.furniture_shadow_material() if part == "shadow" else WorldAssets.roofed_material()
		if part != "main":
			mi.visibility_range_end = FINE + reach
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(mi)
	for part: String in ["hard", "boards"]:
		if parts.has(part):
			hold.add_child(body_of(parts[part], part == "boards"))
	for s: Dictionary in parts.signs:
		hold.add_child(letters(s))
	return hold


static func body_of(shape: Shape3D, boards: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = FenceKit.SOLID_LAYER
	body.collision_mask = 0
	if boards:
		body.add_to_group("boards")
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	return body


static func letters(s: Dictionary) -> Label3D:
	var label := Label3D.new()
	label.text = s.text
	label.font_size = s.size
	label.pixel_size = 0.00635 * 0.5
	label.outline_size = 0
	label.modulate = s.color
	label.shaded = true
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.visibility_range_end = 40.0
	label.transform = s.at
	return label


static var _wheel: ArrayMesh


## Main thread.
static func wind_wheel() -> ArrayMesh:
	if _wheel == null:
		_wheel = FarmMachines.wind_wheel()
	return _wheel


## The windmills turn in the wind.
func turn(delta: float) -> void:
	for w: Node3D in world.get_tree().get_nodes_in_group("wind_wheels"):
		w.rotate_object_local(Vector3.RIGHT, delta * (1.1 + 0.5 * sin(Time.get_ticks_msec() * 0.0003 + w.position.x)))


## The barns that are open for searching, as FurnitureStreamer has buildings.
func near() -> Dictionary:
	var out := {}
	for id: String in _barns:
		if _barns[id].node != null and is_instance_valid(_barns[id].node):
			out[id] = _barns[id]
	return out


func ladders_near(k: Vector2i, here: Vector2, reach: float) -> Array:
	var out := []
	for id: String in _barns:
		var it: Dictionary = _barns[id]
		if it.k != k or it.node == null or not is_instance_valid(it.node):
			continue
		for n in it.ways.size():
			if here.distance_to(it.ways[n].body) < reach:
				out.append({"id": "%s_%d" % [id, n], "l": it.ways[n], "node": it.node})
	return out


func pending() -> int:
	return _tasks.size()


func finish() -> void:
	for id: String in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[id])
	_tasks.clear()
