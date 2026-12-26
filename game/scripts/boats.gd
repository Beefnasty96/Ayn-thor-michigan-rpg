class_name Boats
extends Node3D
## All canoes and kayaks around the player: puts those of the loaded tiles (BoatSpots) into the world, remembers the ones
## that were used, and keeps the water out of them. call_one() brings one to the player, for trying them out.

const NEAR := 240.0                  ## boats are there from this distance on, meters
const GONE := 300.0
const HOLES := 6                     ## as many as water.gdshader knows
const RACK := 0.62                   ## height of the sawhorses

var world: WorldStreamer
var bullets: Bullets
var target: Node3D
var ripples: Ripples
var live := {}                       ## id -> Boat
var used := {}                       ## id -> {"kind", "look", "number", "wear", "w": world place, "yaw", "how"} of those far away
var _racks := {}                     ## id -> the sawhorses, which stay
var _done := []
var _mutex := Mutex.new()
var _tasks := {}                     ## task id -> key of the mesh
var _timer := 0.0
var _called: Array[String] = []
var _count := 0
static var _rack: ArrayMesh


func setup(world_: WorldStreamer, bullets_: Bullets, target_: Node3D) -> void:
	world = world_
	bullets = bullets_
	target = target_
	ripples = Ripples.new()
	ripples.name = "Ripples"
	add_child(ripples)
	ripples.setup(world.assets.water_material.get_shader_parameter("detail_noise"))
	world.origin_shifted.connect(func(by: Vector3):
		ripples.shift(by)
		for id: String in live:
			live[id].shift(by)
		for id: String in _racks:
			_racks[id].position -= by)


func _process(delta: float) -> void:
	if world == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.4
		_gather()
	_keep_dry()


## World place of something in tile k.
static func _w(k: Vector2i, at: Vector2) -> Vector2:
	return Vector2(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.y)


func _gather() -> void:
	_collect()
	var here := world.to_world(target.global_position)
	for id: String in live.keys():
		var b: Boat = live[id]
		if b.rider != null or b.hauler != null:
			continue
		var w := world.to_world(b.global_position)
		var far := w.distance_to(here)
		if far > GONE or not world.has_surface(w):
			if b.touched:
				used[id] = {"kind": b.id, "look": b.look, "number": b.number, "wear": b.wear, "w": w, "yaw": b.heading(), "how": b.lying}
			live.erase(id)
			b.queue_free()
		elif b.afloat > 0.3 and b.touched:
			b.freeze = far > 60.0            # floats on, but only where somebody can see it
	for id: String in _racks.keys():
		if world.to_world(_racks[id].position).distance_to(here) > GONE:
			_racks[id].queue_free()
			_racks.erase(id)
	var home := world.tile_of(here)
	var more := 3                            # at a time
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := home + Vector2i(di, dj)
			if not world._loaded.has(k):
				continue
			for item: Dictionary in world._loaded[k].get("boats", []):
				var w := _w(k, item.at)
				if w.distance_to(here) > NEAR:
					continue
				if int(item.how) == Boat.RACK and not _racks.has(item.id):
					_put_rack(item, w)
				if live.has(item.id) or used.has(item.id) or more <= 0:
					continue
				if _spawn(item.id, item, w):
					more -= 1
	for id: String in used.keys():
		if more > 0 and (used[id].w as Vector2).distance_to(here) < NEAR and world.has_surface(used[id].w):
			if _spawn(id, used[id], used[id].w):
				live[id].touched = true
				live[id].freeze = live[id].afloat < 0.3
				used.erase(id)
				more -= 1


## Makes the boat if its model is ready, or has that built and returns false.
func _spawn(id: String, item: Dictionary, w: Vector2) -> bool:
	var key := Boat.key_of(item.kind, item.look, item.number)
	if not Boat.is_built(key):
		if not _tasks.values().has(key):
			var task := WorkerThreadPool.add_task(func():
				var made := Boat.build(item.kind, item.look, item.number)
				_mutex.lock()
				_done.append([key, made])
				_mutex.unlock(), true)       # (short, so ahead of the map)
			_tasks[task] = key
		return false
	_add(id, item).lay(w, item.yaw, item.how, RACK if int(item.how) == Boat.RACK else 0.0)
	return true


func _add(id: String, item: Dictionary) -> Boat:
	var b := Boat.new()
	b.make(item.kind, item.look, item.number, item.wear)
	b.name = "Boat_" + id
	b.assets = world.assets
	b.bullets = bullets
	b.ripples = ripples
	b.add_to_group("vehicles")
	b.setup(world)
	b.freeze = true
	add_child(b)
	live[id] = b
	return b


func _collect() -> void:
	for task: int in _tasks.keys():
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			_tasks.erase(task)
	_mutex.lock()
	var batch := _done
	_done = []
	_mutex.unlock()
	for e: Array in batch:
		Boat.keep(e[0], e[1])


func _exit_tree() -> void:
	for task: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)


## Two sawhorses under a boat.
func _put_rack(item: Dictionary, w: Vector2) -> void:
	if _rack == null:
		var m := BoatMaker.new()
		var wood := BoatMaker.ink(Color(0.50, 0.40, 0.28), BoatMaker.WOOD)
		m.box(Vector3(0, RACK - 0.05, 0), Vector3(1.15, 0.09, 0.045), wood)
		for x: float in [-0.45, 0.45]:
			for z: float in [-1.0, 1.0]:
				var a := Vector3(x, RACK - 0.06, z * 0.02)
				var b := Vector3(x * 1.12, -0.25, z * 0.27)
				m.tube([a, b], 0.03, wood, 4)
			m.box(Vector3(x * 1.05, RACK * 0.45, 0), Vector3(0.03, 0.07, 0.24), wood)
		_rack = m.mesh()
	var pair := Node3D.new()
	add_child(pair)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/boat.gdshader")
	mat.set_shader_parameter("detail_noise", world.assets.water_material.get_shader_parameter("detail_noise"))
	mat.set_shader_parameter("wear", 0.8)
	mat.set_shader_parameter("draft", -1.0)
	var f := Vector2(-sin(item.yaw), cos(item.yaw))
	pair.position = world.to_scene(w, 0.0)
	for end: float in [-1.0, 1.0]:
		var g := MeshInstance3D.new()
		g.mesh = _rack
		g.material_override = mat
		g.visibility_range_end = 120.0
		var at := w + f * end * float(BoatCatalog.ALL[item.kind].long) * 0.27
		pair.add_child(g)
		# Where the straight line from end to end of the boat is.
		var y := world.height_at(at)
		g.position = Vector3(f.x, 0, -f.y) * end * float(BoatCatalog.ALL[item.kind].long) * 0.27 + Vector3.UP * y
		g.rotation.y = item.yaw
	_racks[item.id] = pair


## Tells the water where the boats are, so that it is not drawn inside of them.
func _keep_dry() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var near := []
	for id: String in live:
		var b: Boat = live[id]
		if b.lying == Boat.UPRIGHT and b.afloat > 0.02 or b.rider != null:
			var d := cam.global_position.distance_to(b.global_position)
			if d < 45.0:
				near.append([d, b])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var at := PackedVector4Array()
	var form := PackedVector4Array()
	for e: Array in near.slice(0, HOLES):
		var b: Boat = e[1]
		var h := b.hole()
		var p := b.global_position
		var f := -b.global_basis.z
		var way := Vector2(f.x, f.z).normalized() / float(h[0])
		at.append(Vector4(p.x, p.z, way.x, way.y))
		form.append(Vector4(float(h[0]) / float(h[1]), h[2], h[3], 0.0))
	var count := at.size()
	at.resize(HOLES)
	form.resize(HOLES)
	var m := world.assets.water_material
	m.set_shader_parameter("boats", count)
	if count > 0:
		m.set_shader_parameter("boat_at", at)
		m.set_shader_parameter("boat_form", form)
	ripples.keep_dry(count, at, form)


# ------------------------------------------------------------------ bringing one

## A free place on the water in front of somebody: [world place, yaw], or [].
func water_ahead(p: Player) -> Array:
	var yaw := p.rotation.y
	for far: float in [3.5, 5.0, 7.0, 9.5, 12.0]:
		for turn: float in [0.0, 0.35, -0.35, 0.8, -0.8]:
			var a := yaw + turn
			var w := world.to_world(p.global_position + Vector3(-sin(a), 0, -cos(a)) * far)
			var f := Vector2(cos(yaw), sin(yaw))          # side on
			var good := true
			for along: float in [-2.3, 0.0, 2.3]:
				var at := w + f * along
				var wt := world.water_at(at)
				var g := world.height_at(at)
				if wt.is_empty() or wt[0] - g < 0.25 or absf(wt[0] - p.global_position.y) > 4.0:
					good = false
					break
			if good and _clear(w, yaw):
				return [w, yaw + PI * 0.5]
	return []


func _clear(w: Vector2, yaw: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.2, 0.6, 1.0)
	q.shape = box
	q.collision_mask = 1 | FenceKit.OPEN_LAYER
	q.transform = Transform3D(Basis(Vector3.UP, yaw), world.to_scene(w, world.water_at(w)[0] + 0.45))
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 4):
		if not (hit.collider is Boat and not hit.collider.touched) and not hit.collider is Player:
			return false
	return true


## Puts a boat on the water in front of the player, another kind each time. One nobody got into goes again.
func call_one(p: Player) -> Boat:
	var spot := water_ahead(p)
	if spot.is_empty():
		return null
	for id: String in _called.duplicate():
		if not live.has(id):
			if not used.has(id):
				_called.erase(id)
		elif not live[id].touched or (_called.size() >= 6 and live[id].rider == null and live[id].hauler == null):
			live[id].queue_free()
			live.erase(id)
			_called.erase(id)
	var kinds := BoatCatalog.ALL.keys()
	# A canoe, a kayak, a canoe ...
	var canoes := kinds.filter(func(k): return BoatCatalog.ALL[k].type == BoatCatalog.CANOE)
	var kayaks := kinds.filter(func(k): return BoatCatalog.ALL[k].type == BoatCatalog.KAYAK)
	var kind: String = canoes[_count / 2 % canoes.size()] if _count % 2 == 0 else kayaks[_count / 2 % kayaks.size()]
	return bring(kind, BoatCatalog.pick_look(kind, randf()), spot[0], spot[1])


func bring(kind: String, look: int, w: Vector2, yaw: float) -> Boat:
	var id := "called_%d" % _count
	_count += 1
	var b := _add(id, {"kind": kind, "look": look, "number": randi() % 100000, "wear": randf() * 0.4})
	b.place(w, yaw)
	_called.append(id)
	return b
