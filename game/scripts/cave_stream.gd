class_name CaveStream
extends RefCounted
## Puts the insides of caves (Caves, CaveKit) into the world near the player and takes them away again. Part of Underground. While a cave
## isn't there its mouth is a black opening with the ground still whole behind it.

const NEAR := 110.0                  ## a cave this close to the player is built
const KEEP := 50.0                   ## and thrown away this much farther off

const SEEN := 60.0                   ## what is in there is drawn for somebody this close to the mouth

var world: WorldStreamer
var inside := {}                     ## the cave the player is in
var from_mouth := 0.0                ## ... and how far from its mouth
var _made := {}                      ## id -> {"k", "spec", "node" once it is built, "cells", "bats"}
var _tasks := {}
var _done: Array = []
var _mutex := Mutex.new()


func _init(streamer: WorldStreamer) -> void:
	world = streamer


# ------------------------------------------------------------------ asking

## The cave a point of the scene is in, or so close to; or {}.
func at(place: Vector3, more := 0.0) -> Dictionary:
	var k := world.tile_of(world.to_world(place))
	if not world.is_loaded(k):
		return {}
	var c: Dictionary = world._loaded[k].cave
	return c if not c.is_empty() and Caves.holds(c, world.to_tile(k, place), more) else {}


## Is there a cave, or the rock over one, right beside tile-local p?
func near_rock(k: Vector2i, p: Vector3) -> bool:
	if not world.is_loaded(k):
		return false
	var c: Dictionary = world._loaded[k].cave
	if c.is_empty():
		return false
	var here := Vector2(p.x, p.z)
	if Geometry2D.get_closest_point_to_segment(here, c.foot[0], c.foot[1]).distance_to(here) < float(c.foot[2]):
		return true
	return (c.bb as AABB).grow(2.0).has_point(p) and Caves.hollow(c, p, false) < 1.6


## What one walks on in there, a key of Footing.LOUD.
func tread(k: Vector2i, p: Vector3) -> String:
	var c := inside
	if c.pool != null and Vector2(p.x, p.z).distance_to(c.pool[0]) < float(c.pool[1]) and p.y < float(c.pool[2]) - 0.05:
		return "water"
	return "gravel" if Caves._floors.get_noise_2d(p.x * 0.7 + k.x, p.z * 0.7) > 0.12 else "rock"


## What can be searched in the caves of a tile, as WorldStreamer._outdoors_near has it.
func near(into: Dictionary, k: Vector2i, place: Vector3) -> void:
	for id: String in _made:
		var it: Dictionary = _made[id]
		if it.k == k and it.get("node") != null and is_instance_valid(it.node):
			var p := world.to_tile(k, place)
			Campgrounds.near(into, it, k, it.node, Vector2(p.x, p.z))


func is_built(id: String) -> bool:
	return _made.has(id) and _made[id].get("node") != null


# ------------------------------------------------------------------ building and showing

func pending() -> int:
	return _tasks.size() + _done.size()


## A tile was put into the world: what belonged to the old one went with it.
func attach(k: Vector2i) -> void:
	for id: String in _made.keys():
		if _made[id].k == k:
			world.digs.close_cellar(id)
			_made.erase(id)


## Now and then: which caves have to be there?
func look(place: Vector3) -> void:
	_collect()
	var c := world.tile_of(world.to_world(place))
	var keep := {}
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := c + Vector2i(di, dj)
			if not world.is_loaded(k) or world._loaded[k].cave.is_empty() or not world.digs._ready_tile(k):
				continue
			var spec: Dictionary = world._loaded[k].cave
			var p := world.to_tile(k, place)
			var bb: AABB = spec.bb
			var far := Vector2(maxf(maxf(bb.position.x - p.x, p.x - bb.end.x), 0.0), maxf(maxf(bb.position.z - p.z, p.z - bb.end.z), 0.0)).length()
			if far > NEAR + (KEEP if _made.has(spec.id) else 0.0):
				continue
			keep[spec.id] = true
			if not _made.has(spec.id):
				_made[spec.id] = {"k": k, "spec": spec}
				var t: Dictionary = world._loaded[k].data
				_tasks[WorkerThreadPool.add_task(func() -> void:
					var r := CaveKit.inside(t, spec)
					_mutex.lock()
					_done.append([spec, r])
					_mutex.unlock())] = true
	for id: String in _made.keys():
		if not keep.has(id) and _made[id].has("node"):
			var it: Dictionary = _made[id]
			if is_instance_valid(it.node):
				it.node.queue_free()
			world.digs.close_cellar(id)
			_plug(it.k, true)
			_made.erase(id)
		elif _made[id].has("node") and is_instance_valid(_made[id].node):
			# Far from its mouth nobody sees any of it.
			var spec: Dictionary = _made[id].spec
			var p := world.to_tile(_made[id].k, place)
			_made[id].node.visible = Vector2(p.x, p.z).distance_to(spec.p) < SEEN or (spec.bb as AABB).has_point(p)
	inside = at(place + Vector3.UP * 0.3, 0.5)
	if not inside.is_empty():
		from_mouth = Caves.from_mouth(inside, world.to_tile(c, place + Vector3.UP))


func update(player: Node3D, delta: float) -> void:
	if not inside.is_empty() and not is_built(inside.id) and player is Player:
		(player as Player).velocity = Vector3.ZERO           # (put down in there before there is a floor)
	for id: String in _made:
		var it: Dictionary = _made[id]
		if it.has("bats") and is_instance_valid(it.bats):
			(it.bats as CaveBats).update(player, delta)


func _plug(k: Vector2i, on: bool) -> void:
	if world.is_loaded(k):
		var plug: Node3D = world._loaded[k].node.get_node_or_null("Cave_plug")
		if plug != null:
			plug.visible = on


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
		var spec: Dictionary = e[0]
		if _made.has(spec.id) and not _made[spec.id].has("node") and is_same(_made[spec.id].spec, spec) and world.is_loaded(_made[spec.id].k):
			_put(_made[spec.id], e[1])


func _put(it: Dictionary, r: Dictionary) -> void:
	var spec: Dictionary = it.spec
	var node := Node3D.new()
	node.name = "Cave"
	var paint := WorldAssets.cave_materials(spec)
	for part: Array in [[r.walls, 0], [r.things, 1], [[r.water] if r.water != null else [], 2]]:
		for mesh: ArrayMesh in part[0]:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = paint[part[1]]
			mi.layers = Underground.LAYER
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Cave_solid"
	var faces := CollisionShape3D.new()
	faces.shape = r.shape
	body.add_child(faces)
	node.add_child(body)
	it["cells"] = r.cells
	if int(spec.bats) >= 0:
		var bats := CaveBats.new()
		bats.start(spec)
		node.add_child(bats)
		it["bats"] = bats
	world._loaded[it.k].node.add_child(node)
	it["node"] = node
	world.digs.open_cellar(spec.id, it.k, spec.ring, float(spec.z) - 1.0)
	_plug(it.k, false)


func finish() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
