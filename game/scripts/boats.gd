class_name Boats
extends Node3D
## All canoes, kayaks and boats with a motor around the player: puts those of the loaded tiles (BoatSpots) into the world, remembers the ones
## that were used, and keeps the water out of them. call_one() brings one to the player, for trying them out.

const NEAR := 240.0                  ## boats are there from this distance on, meters
const GONE := 300.0
const HOLES := 6                     ## as many as water.gdshader knows
const RACK := 0.62                   ## height of the sawhorses

var world: WorldStreamer
var bullets: Bullets
var target: Node3D
var ripples: Ripples
var menu: CarMenu
var live := {}                       ## id -> Boat
var used := {}                       ## id -> {"kind", "look", "number", "wear", "w": world place, "yaw", "how", "state" of those with a motor} of those far away
var _racks := {}                     ## id -> the sawhorses or the dock, which stay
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
	ripples.setup(world.assets.detail_noise)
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
			if b.touched or b is MotorBoat and (b as MotorBoat).state.touched:
				used[id] = record(b, id)
			live.erase(id)
			b.queue_free()
		elif b.afloat > 0.3 and b.touched and (far > 60.0 or not b is MotorBoat):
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
				elif item.has("dock") and not _racks.has(item.id):
					_put_dock(item, k)
				if live.has(item.id) or used.has(item.id) or more <= 0:
					continue
				if _spawn(item.id, item, w):
					more -= 1
	for id: String in used.keys():
		if more > 0 and (used[id].w as Vector2).distance_to(here) < NEAR and world.has_surface(used[id].w):
			if _spawn(id, used[id], used[id].w):
				live[id].touched = true
				live[id].freeze = live[id].afloat < 0.3 or live[id] is MotorBoat
				used.erase(id)
				more -= 1


## Makes the boat if its model is ready, or has that built and returns false.
func _spawn(id: String, item: Dictionary, w: Vector2) -> bool:
	if not has_model(item):
		return false
	_add(id, item).lay(w, item.yaw, item.how, RACK if int(item.how) == Boat.RACK else 0.0)
	return true


## Is what it looks like there already? If not, that is being built now.
func has_model(item: Dictionary) -> bool:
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
	return true


func _add(id: String, item: Dictionary) -> Boat:
	var b := build(id, item)
	add_child(b)
	live[id] = b
	return b


## Makes one that is nowhere yet.
func build(id: String, item: Dictionary) -> Boat:
	var b: Boat = MotorBoat.new() if BoatCatalog.has_motor(item.kind) else Boat.new()
	if b is MotorBoat:
		var m := b as MotorBoat
		m.state = item.state if item.get("state") is BoatState else BoatState.afloat(id, item.kind, item.look, item.get("from", "shore"))
		if m.state.home == "":
			m.state.home = item.get("home", "")
		m.menu = menu
		m.said.connect(func(what: String):
			if menu != null and (menu.player.vehicle == m or menu.car == m or m.aboard(menu.player.global_position)):
				menu.say(what))
	else:
		b.on_board = item.get("load", [])
	b.make(item.kind, item.look, item.number, item.wear)
	b.name_id = id
	b.name = "Boat_" + id.replace(":", "_").replace(".", "_").replace("/", "_")
	b.assets = world.assets
	b.bullets = bullets
	b.ripples = ripples
	b.add_to_group("vehicles")
	b.setup(world)
	b.freeze = true
	return b


## All it takes to put it back later.
func record(b: Boat, id: String) -> Dictionary:
	var out := {"id": id, "kind": b.id, "look": b.look, "number": b.number, "wear": b.wear, "w": world.to_world(b.global_position), "yaw": b.heading(), "how": b.lying}
	if b is MotorBoat:
		out["state"] = (b as MotorBoat).state
	elif not b.on_board.is_empty():
		out["load"] = b.on_board
	return out


## A boat comes off its trailer: it is ours again.
func adopt(b: MotorBoat) -> void:
	b.reparent(self)
	live[b.name_id] = b


## And one that goes on a trailer isn't any more.
func give(b: MotorBoat) -> void:
	live.erase(b.name_id)
	_called.erase(b.name_id)


## It floats now, and can be boarded.
func set_afloat(b: MotorBoat) -> void:
	b.collision_layer = 1
	b.add_to_group("vehicles")
	for c in b.get_children():
		if c is CollisionShape3D:
			c.disabled = false
	b.touched = true
	b.lying = Boat.UPRIGHT
	b._moor = world.to_world(b.global_position)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.freeze = false
	b._sample(true)


## For the disk: the state as plain values.
static func packed(r: Dictionary) -> Dictionary:
	var out := r.duplicate()
	if r.get("state") is BoatState:
		var s: BoatState = r.state
		out["state"] = {"id": s.id}
		for name_: String in ThingsKept.CAR + BoatState.KEPT:
			out.state[name_] = s.get(name_)
		out.state["load"] = BoatLoad.packed(s.load)
	if r.has("load"):
		out["load"] = BoatLoad.packed(r.load)
	return out


static func unpacked(r: Dictionary) -> Dictionary:
	var out := r.duplicate()
	if r.has("state"):
		var s := BoatState.new()
		s.id = r.state.id
		s.kind = r.kind
		s.look = r.look
		for name_: String in r.state:
			if name_ != "id":
				s.set(name_, r.state[name_])
		s.trunk = s.trunk.filter(func(it): return Items.known(it.id))
		s.load = BoatLoad.unpacked(s.load)
		s.touched = true
		out["state"] = s
	if r.has("load"):
		out["load"] = BoatLoad.unpacked(r.load)
	return out


## Everything somebody used, for the disk.
func kept() -> Array:
	var out := []
	for id: String in live:
		var b: Boat = live[id]
		if b.touched or b is MotorBoat and (b as MotorBoat).state.touched:
			out.append(packed(record(b, id)))
	for id: String in used:
		var r: Dictionary = used[id].duplicate()
		r["id"] = id
		out.append(packed(r))
	return out


func restore(list: Array) -> void:
	for r: Dictionary in list:
		if BoatCatalog.ALL.has(r.kind):
			used[r.id] = unpacked(r)
			if String(r.id).begins_with("called_"):
				_count = maxi(_count, int(String(r.id).get_slice("_", 1)) + 1)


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
	mat.set_shader_parameter("detail_noise", world.assets.detail_noise)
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


## The dock a boat is tied up at. item.dock: where it begins on the shore and ends, places in tile k, and how wide it is.
func _put_dock(item: Dictionary, k: Vector2i) -> void:
	var a := _w(k, item.dock.from)
	var b := _w(k, item.dock.to)
	var wt := world.water_at(b)
	if wt.is_empty():
		return
	var top: float = maxf(wt[0] + 0.42, world.height_at(a) + 0.03 if world.height_at(a) - wt[0] < 0.9 else 0.0)
	var dock := StaticBody3D.new()
	dock.name = "Dock_" + String(item.id).replace(":", "_").replace(".", "_")
	add_child(dock)
	var from := world.to_scene(a, top)
	var to := world.to_scene(b, top)
	dock.look_at_from_position(from, to)
	var long := from.distance_to(to)
	var wide: float = item.dock.wide
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, 0.12, long)
	cs.shape = box
	cs.position = Vector3(0, -0.06, -long * 0.5)
	dock.add_child(cs)
	var deep := func(z: float) -> float:
		var w := a.lerp(b, z / long)
		return top - world.height_at(w)
	var g := MeshInstance3D.new()
	g.mesh = _dock_mesh(long, wide, deep, hash(item.id))
	g.material_override = _wood()
	g.visibility_range_end = 380.0
	dock.add_child(g)
	_racks[item.id] = dock


static func _dock_mesh(long: float, wide: float, deep: Callable, seed_: int) -> ArrayMesh:
	var m := MotorBoatMaker.new()
	var metal := seed_ % 3 == 0
	var wood := Color(0.47, 0.42, 0.35) if seed_ % 2 == 0 else Color(0.52, 0.42, 0.30)
	var steel := BoatMaker.ink(Color(0.60, 0.61, 0.62), BoatMaker.METAL)
	var post := steel if metal else BoatMaker.ink(wood.darkened(0.25), BoatMaker.WOOD)
	# Boards across, a few of them loose, on two beams.
	var z := 0.0
	var n := 0
	while z < long - 0.05:
		var tone := wood.darkened(fmod(float(n * 7 + seed_ % 13) * 0.137, 0.22))
		m.box(Vector3(0, -0.02, -z - 0.125), Vector3(wide, 0.04, 0.235), BoatMaker.ink(tone, BoatMaker.WOOD))
		z += 0.25
		n += 1
	for e: float in [-1.0, 1.0]:
		m.box(Vector3(e * (wide * 0.5 - 0.08), -0.11, -long * 0.5), Vector3(0.05, 0.14, long), post)
	# Posts down to the ground, two at a time.
	var at := 0.8
	while at < long + 0.01:
		for e: float in [-1.0, 1.0]:
			var down: float = maxf(deep.call(at), 0.1) + 0.3
			var up := 0.55 if at > long - 2.0 and not metal else 0.10
			m.box(Vector3(e * (wide * 0.5 + 0.05), (up - down) * 0.5, -at), Vector3(0.10, up + down, 0.10) if not metal else Vector3(0.05, up + down, 0.05), post)
		at += 2.4 if at + 2.4 < long or at > long - 0.1 else maxf(long - at, 0.05)
	return m.mesh()


static var _boards: ShaderMaterial
func _wood() -> ShaderMaterial:
	if _boards == null:
		_boards = ShaderMaterial.new()
		_boards.shader = preload("res://shaders/boat.gdshader")
		_boards.set_shader_parameter("detail_noise", world.assets.detail_noise)
		_boards.set_shader_parameter("wear", 0.7)
		_boards.set_shader_parameter("draft", -9.0)
	return _boards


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
		if h.is_empty():
			continue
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
func water_ahead(p: Player, long := 4.6, deep := 0.25) -> Array:
	var yaw := p.rotation.y
	for far: float in [3.5, 5.0, 7.0, 9.5, 12.0] + ([15.0, 19.0, 24.0, 30.0] if deep > 0.3 else []):
		for turn: float in [0.0, 0.35, -0.35, 0.8, -0.8]:
			var a := yaw + turn
			var w := world.to_world(p.global_position + Vector3(-sin(a), 0, -cos(a)) * far)
			var f := Vector2(cos(yaw), sin(yaw))          # side on
			var good := true
			for along: float in [-long * 0.5, 0.0, long * 0.5]:
				var at := w + f * along
				var wt := world.water_at(at)
				var g := world.height_at(at)
				if wt.is_empty() or wt[0] - g < deep or absf(wt[0] - p.global_position.y) > 4.0:
					good = false
					break
			if good and _clear(w, yaw, long):
				return [w, yaw + PI * 0.5]
	return []


func _clear(w: Vector2, yaw: float, long: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(long + 0.6, 0.6, 1.0 if long < 4.7 else 2.6)
	q.shape = box
	q.collision_mask = 1 | FenceKit.OPEN_LAYER
	q.transform = Transform3D(Basis(Vector3.UP, yaw), world.to_scene(w, world.water_at(w)[0] + 0.45))
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 4):
		if not (hit.collider is Boat and not hit.collider.touched) and not hit.collider is Player:
			return false
	return true


## Puts a boat on the water in front of the player, another kind each time. One nobody got into goes again.
func call_one(p: Player) -> Boat:
	var motors := BoatCatalog.motors()
	var spot := water_ahead(p)
	if spot.is_empty():
		return null
	# A canoe, one with a motor, a kayak, one with a motor ...
	var motor: String = motors[_count / 2 * 3 % motors.size()] if _count % 2 == 1 else ""
	if motor != "":
		var m: Dictionary = BoatCatalog.ALL[motor]
		var wide := water_ahead(p, float(m.long) + 1.0, float(m.draft) + 0.30)
		if wide.is_empty():
			motor = ""                           # too shallow for it
		else:
			spot = wide
	for id: String in _called.duplicate():
		if not live.has(id):
			if not used.has(id):
				_called.erase(id)
		elif not live[id].touched or (_called.size() >= 6 and live[id].rider == null and live[id].hauler == null and live[id].cargo().is_empty()):
			live[id].queue_free()
			live.erase(id)
			_called.erase(id)
	var kinds := BoatCatalog.ALL.keys()
	var canoes := kinds.filter(func(k): return BoatCatalog.ALL[k].type == BoatCatalog.CANOE)
	var kayaks := kinds.filter(func(k): return BoatCatalog.ALL[k].type == BoatCatalog.KAYAK)
	var turn := _count / 2
	var kind: String = motor if motor != "" else canoes[turn / 2 % canoes.size()] if turn % 2 == 0 else kayaks[turn / 2 % kayaks.size()]
	return bring(kind, BoatCatalog.pick_look(kind, randf()), spot[0], spot[1])


func bring(kind: String, look: int, w: Vector2, yaw: float) -> Boat:
	var id := "called_%d" % _count
	_count += 1
	var b := _add(id, {"kind": kind, "look": look, "number": randi() % 100000, "wear": randf() * 0.4, "from": "new"})
	b.place(w, yaw)
	b.lying = Boat.UPRIGHT
	_called.append(id)
	return b
