class_name Cars
extends Node3D
## All cars around the player. Where they are parked comes with the tiles of the map (CarSpots). Far cars are only drawn,
## many at once; those near by can also be bumped into; and the ones next to the player are real (Car). What was done to a
## car is remembered until the game closes.

const VIEW := 340.0                  ## cars are drawn up to here, meters
const NEAR := 40.0                   ## and with everything on them up to here
const SHADOWS := 90.0                ## they cast a shadow up to here
const SOLID := 65.0                  ## something to bump into up to here
const LIVE := 8.5                    ## a real car up to here, farther ahead of somebody who drives
const AJAR := 45.0                   ## and one with an open back up to here: one sees into it
const CELL := 100.0
const TIRES := 32                    ## collision layer (bit) of the wheels of cars: only bullets ask for it
const POSE_TIME := 1500              ## microseconds a frame for finding out how they stand

var world: WorldStreamer
var bullets: Bullets
var player: Player
var menu: CarMenu                    ## if there is one
var carry: Carry
var solid := ShaderMaterial.new()    ## for many cars at once
var glass := ShaderMaterial.new()
var plain := ShaderMaterial.new()    ## for single pieces: wheels, steering wheels
var records := {}                    ## id -> see _add()
var live := {}                       ## id -> Car
var _open := {}                      ## ids of those whose back is open
var _cells := {}                     ## Vector2i -> {id: true}
var _tiles := {}                     ## the tiles whose cars are here
var _to_pose: Array = []             ## ids
var _waiting := {}                   ## tile -> ids of those whose ground is not there yet
var _drawn := {}                     ## kind -> {"near", "shade", "far", "away": MultiMeshInstance3D}
var _bodies := {}                    ## id -> StaticBody3D
var _anchor := Vector2.INF           ## world place the drawn ones are measured from
var _seen_from := Vector2.INF
var _stale := true
var _timer := 0.0
var _again := 0
var _tasks := {}                     ## task id -> kind being built
var _thrown := []                    ## zombies in the air: [zombie, velocity]
var _gave := false                   ## the first car was made a good one
var no_gift := false
var _noise: Texture2D


func setup(world_: WorldStreamer, bullets_: Bullets, player_: Player) -> void:
	world = world_
	bullets = bullets_
	player = player_
	_noise = world.assets.get("detail_noise")
	if _noise == null:
		_noise = world.assets.water_material.get_shader_parameter("detail_noise")
	solid.shader = preload("res://shaders/car.gdshader")
	glass.shader = preload("res://shaders/car_glass.gdshader")
	plain.shader = solid.shader
	for m: ShaderMaterial in [solid, glass, plain]:
		m.set_shader_parameter("detail_noise", _noise)
	plain.set_shader_parameter("alone", true)
	world.origin_shifted.connect(_shift)


func _shift(by: Vector3) -> void:
	for id: String in _bodies:
		(_bodies[id] as Node3D).position -= by
	for kind: String in _drawn:
		for n: MultiMeshInstance3D in _drawn[kind].values():
			n.position -= by


static func world_of(k: Vector2i, at: Vector2) -> Vector2:
	return Vector2(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.y)


# ------------------------------------------------------------------ which cars there are

func _process(delta: float) -> void:
	if world == null:
		return
	var t4 := Time.get_ticks_usec()
	_collect()
	_pose_some()
	PerformanceReadout.step("cars put on the ground", t4)
	_fly(delta)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.15
	var t0 := Time.get_ticks_usec()
	_tiles_come_and_go()
	PerformanceReadout.step("cars of new tiles", t0)
	var here := world.to_world(player.global_position)
	var t1 := Time.get_ticks_usec()
	_wake(here)
	PerformanceReadout.step("cars built", t1)
	var t2 := Time.get_ticks_usec()
	_make_solid(here)
	PerformanceReadout.step("cars made solid", t2)
	# (All of them anew is 3 ms and more: at a walk every ten meters, in a car at speed less often, or it is every fifth frame.)
	if _stale or here.distance_to(_seen_from) > (10.0 if world.target_speed() < 8.0 else 22.0):
		var t3 := Time.get_ticks_usec()
		_draw_all(here)
		PerformanceReadout.step("parked cars drawn", t3)


func _tiles_come_and_go() -> void:
	for k: Vector2i in _tiles.keys():
		if not world._loaded.has(k) or (world._loaded[k].get("cars", []) as Array).is_empty():
			for id: String in _tiles[k]:
				var r: Dictionary = records.get(id, {})
				if not r.is_empty() and not live.has(id) and not (r.state != null and r.state.touched):
					_remove(id)
			_tiles.erase(k)
			_stale = true
	for k: Vector2i in world._loaded:
		if _tiles.has(k) or (world._loaded[k].get("cars", []) as Array).is_empty():
			continue
		var ids := []
		for item: Dictionary in world._loaded[k].cars:
			ids.append(item.id)
			if not records.has(item.id):
				_add(item.id, item.kind, item.look, item.how, item.get("home", ""), world_of(k, item.at), item.yaw)
				if item.has("floor"):
					records[item.id]["floor"] = item.floor           # it stands in a building
		_tiles[k] = ids
	# Those whose ground wasn't there yet: again from time to time.
	_again -= 1
	if _to_pose.is_empty() and _again < 0:
		_again = 12
		for k: Vector2i in _waiting.keys():
			if world.is_loaded(k) and not world._loaded[k].ride.is_empty():
				_to_pose.append_array(_waiting[k])
				_waiting.erase(k)


## w: place in the world, y: height, basis: how it stands (null until the ground there is known), home: the building its
## key may be in, shown: CarState.shows(), kept until something about it changes.
func _add(id: String, kind: String, look: int, how: String, home: String, w: Vector2, yaw: float) -> Dictionary:
	var r := {"id": id, "kind": kind, "look": look, "how": how, "home": home, "w": w, "yaw": yaw, "y": 0.0, "basis": null, "state": null, "asked": false}
	records[id] = r
	_put_in_cell(r)
	if world.has_surface(w):
		_to_pose.append(id)
	else:
		_wait_for_ground(r)
	return r


## Thousands stand in tiles without detail: they are only looked at again when their tile gets its ground.
func _wait_for_ground(r: Dictionary) -> void:
	var k := world.tile_of(r.w)
	if not _waiting.has(k):
		_waiting[k] = []
	_waiting[k].append(r.id)


## A car somebody did something to in an earlier game (ThingsKept).
func bring_back(it: Dictionary, s: CarState) -> void:
	if records.has(it.id):
		return
	var r := _add(it.id, it.kind, it.look, it.how, it.home, it.w, it.yaw)
	r.state = s
	r.y = it.y
	r.basis = it.basis
	if s.open:
		_open[it.id] = true


func _cell(w: Vector2) -> Vector2i:
	return Vector2i((w / CELL).floor())


func _put_in_cell(r: Dictionary) -> void:
	var c := _cell(r.w)
	r["cell"] = c
	if not _cells.has(c):
		_cells[c] = {}
	_cells[c][r.id] = true


func _remove(id: String) -> void:
	var r: Dictionary = records[id]
	(_cells[r.cell] as Dictionary).erase(id)
	if (_cells[r.cell] as Dictionary).is_empty():
		_cells.erase(r.cell)
	records.erase(id)
	if _bodies.has(id):
		_bodies[id].queue_free()
		_bodies.erase(id)
	_stale = true


## Everything within `far` meters of a place in the world.
func around(w: Vector2, far: float) -> Array:
	var out := []
	var lo := _cell(w - Vector2(far, far))
	var up := _cell(w + Vector2(far, far))
	for y in range(lo.y, up.y + 1):
		for x in range(lo.x, up.x + 1):
			for id: String in _cells.get(Vector2i(x, y), {}):
				var r: Dictionary = records[id]
				if w.distance_squared_to(r.w) < far * far:
					out.append(r)
	return out


func state_of(r: Dictionary) -> CarState:
	if r.state == null:
		r.state = CarState.found(r.id, r.kind, r.look, r.how)
	return r.state


## The nearest first, a few each frame: on what ground they stand, and in what shape they are.
func _pose_some() -> void:
	if _to_pose.is_empty():
		return
	var here := world.to_world(player.global_position)
	if Engine.get_process_frames() % 30 == 0 or _to_pose.size() < 4:
		_to_pose = _to_pose.filter(func(id): return records.has(id))
		var order := PackedInt64Array()      # the nearest last
		for n in _to_pose.size():
			order.append(-int(minf(here.distance_to(records[_to_pose[n]].w), 1e6) * 10.0) << 32 | n)
		order.sort()
		var was := _to_pose
		_to_pose = _to_pose.duplicate()
		for n in order.size():
			_to_pose[n] = was[order[n] & 0xffffffff]
	var from := Time.get_ticks_usec()
	while not _to_pose.is_empty() and Time.get_ticks_usec() - from < POSE_TIME:
		var id: String = _to_pose.pop_back()
		if not records.has(id) or records[id].basis != null:
			continue
		var r: Dictionary = records[id]
		if _stand(r):
			# (What shape it is in takes the longest. Those far off are asked when they come into view, see _draw_all().)
			if here.distance_to(r.w) < VIEW + 60.0:
				state_of(r)
				_stale = true
		elif records.has(id):
			_wait_for_ground(r)


## False if the ground isn't there (yet), or the place is no good.
func _stand(r: Dictionary) -> bool:
	if r.has("floor") and not (r.state != null and r.state.touched):
		r.basis = Basis(Vector3.UP, r.yaw)
		r.y = float(r.floor)
		return true
	var s := CarCatalog.shape(r.kind)
	var f := Vector2(-sin(r.yaw), cos(r.yaw))
	var side := Vector2(f.y, -f.x)
	var half := float(s.wide) * 0.5 - 0.15
	var front := float(s.long) * 0.5 - float(s.axle)
	var rear := front - float(s.base)
	var h := PackedFloat32Array()
	for q: Vector2 in [Vector2(-half, front), Vector2(half, front), Vector2(-half, rear), Vector2(half, rear)]:
		if r.has("floor"):
			h.append(r.floor)
			continue
		var g := world.surface_at(r.w + side * q.x + f * q.y, INF)
		if g.is_empty():
			return false
		if not is_nan(r.get("floor", NAN)):
			g = [r.floor]                        # in the showroom of a dealer
		h.append(float(g[0]))
	var wet := world.water_at(r.w)
	if not wet.is_empty() and not r.has("floor") and float(wet[0]) > minf(minf(h[0], h[1]), minf(h[2], h[3])) + 0.15 and not (r.state != null and r.state.touched):
		_remove(r.id)
		return false
	var fwd := Vector3(f.x, 0, -f.y) * float(s.base) + Vector3.UP * ((h[0] + h[1] - h[2] - h[3]) * 0.5)
	var right := Vector3(side.x, 0, -side.y) * half * 2.0 + Vector3.UP * ((h[1] + h[3] - h[0] - h[2]) * 0.5)
	var up := right.cross(fwd).normalized()
	fwd = fwd.normalized()
	r.basis = Basis(fwd.cross(up), up, -fwd)
	var mid := -(front + rear) * 0.5         # from the middle between the axles to the middle of the car
	r.y = (h[0] + h[1] + h[2] + h[3]) * 0.25 + fwd.y * mid
	return true


# ------------------------------------------------------------------ drawing them

func _collect() -> void:
	for t: int in _tasks.keys():
		if WorkerThreadPool.is_task_completed(t):
			WorkerThreadPool.wait_for_task_completion(t)
			_tasks.erase(t)
			_stale = true


func _exit_tree() -> void:
	for t: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)


## Is the model of a kind there? If not, somebody starts making it.
func _model(kind: String) -> bool:
	if CarMaker.is_built(kind):
		return true
	if not _tasks.values().has(kind):
		_tasks[WorkerThreadPool.add_task(func(): CarMaker.of(kind), true)] = kind
	return false


## Gives the meshes of a kind their materials.
func dress(kind: String) -> Dictionary:
	var m := CarMaker.of(kind)
	for part: String in ["near", "shade", "far"]:
		var mesh: ArrayMesh = m[part]
		if mesh.surface_get_material(0) == null:
			mesh.surface_set_material(0, solid)
			if mesh.get_surface_count() > 1:
				mesh.surface_set_material(1, glass)
	return m


func _nodes(kind: String) -> Dictionary:
	if not _drawn.has(kind):
		var m := dress(kind)
		var set_ := {}
		for part: String in ["near", "shade", "far", "away"]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = m["far" if part == "away" else part]
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.cast_shadow = {"near": GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "shade": GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
				"far": GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "away": GeometryInstance3D.SHADOW_CASTING_SETTING_OFF}[part]
			add_child(n)
			set_[part] = n
		_drawn[kind] = set_
	return _drawn[kind]


func _draw_all(here: Vector2) -> void:
	_stale = false
	_seen_from = here
	_anchor = here
	var until := Time.get_ticks_usec() + POSE_TIME
	var lists := {}                          # kind -> [near, far, away]: buffers
	for r: Dictionary in around(here, VIEW):
		if r.basis == null or live.has(r.id):
			continue
		if not _model(r.kind):
			continue
		if not lists.has(r.kind):
			lists[r.kind] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
		var d: Vector2 = r.w - here
		var far := d.length()
		var b: Basis = r.basis
		if not r.has("shown"):
			if r.state == null and Time.get_ticks_usec() > until:
				_stale = true                # the others next time
				continue
			r["shown"] = state_of(r).shows()
		var look: Array = r.shown
		var c: Color = look[0]
		var u: Color = look[1]
		# (No `as PackedFloat32Array` here: a cast makes a copy, and what is added to it is lost.)
		lists[r.kind][0 if far < NEAR else 1 if far < SHADOWS else 2].append_array(PackedFloat32Array([
			b.x.x, b.y.x, b.z.x, d.x, b.x.y, b.y.y, b.z.y, r.y, b.x.z, b.y.z, b.z.z, -d.y, c.r, c.g, c.b, c.a, u.r, u.g, u.b, u.a]))
	var at := world.to_scene(here, 0.0)
	for kind: String in _drawn:
		if not lists.has(kind):
			for n: MultiMeshInstance3D in _drawn[kind].values():
				n.multimesh.instance_count = 0
				n.visible = false
	for kind: String in lists:
		var set_ := _nodes(kind)
		for part: String in set_:
			var buffer: PackedFloat32Array = lists[kind][{"far": 1, "away": 2}.get(part, 0)]
			var n: MultiMeshInstance3D = set_[part]
			n.visible = not buffer.is_empty()
			n.position = at
			if n.multimesh.instance_count != buffer.size() / 20:
				n.multimesh.instance_count = buffer.size() / 20
			if not buffer.is_empty():
				n.multimesh.buffer = buffer


# ------------------------------------------------------------------ near by

func _wake(here: Vector2) -> void:
	var fast := 0.0
	var ahead := here
	var driven := player.vehicle as Car
	if player.vehicle != null:
		var v := player.vehicle.linear_velocity
		fast = v.length()
		ahead += Vector2(v.x, -v.z) * 0.35
	var reach := LIVE + minf(fast * 0.45, 22.0)
	for id: String in live.keys():
		var c: Car = live[id]
		var w := world.to_world(c.global_position)
		var far := w.distance_to(ahead)
		if c.rider != null or c.running or c.honking or not c.freeze and world.has_surface(w):
			if c.running and c.rider == null and w.distance_to(here) > 220.0:
				c.stop_engine()
			continue
		if menu != null and menu.car == c:
			continue
		if far > (AJAR if c.roomy and c.state.open else reach) + 5.0 + _longer(c.state.kind):
			_sleep(c)
	for r: Dictionary in around(ahead, reach + 4.0):
		if live.has(r.id) or r.basis == null or ahead.distance_to(r.w) > reach + 1.0 + _longer(r.kind) or not _model(r.kind):
			continue
		make_live(r)
	for id: String in _open:
		if not live.has(id) and records.has(id) and records[id].basis != null and here.distance_to(records[id].w) < AJAR and _model(records[id].kind):
			make_live(records[id])
	# Whatever something fast is about to hit has to be free to move.
	if fast > 2.5:
		var mine := player.vehicle.global_position
		for id: String in live:
			var c: Car = live[id]
			if c != driven and c.freeze and not c._waiting and c.global_position.distance_to(mine) < 5.5 + fast * 0.30:
				c.freeze = false
				c._still = -0.6
				c.state.touched = true


## How much farther than with a car its ends are from its middle.
static func _longer(kind: String) -> float:
	return maxf(float(CarCatalog.shape(kind).long) * 0.5 - 2.8, 0.0)


## Somebody opened or shut the back of one.
func opened(c: Car) -> void:
	if c.state.open:
		_open[c.state.id] = true
	else:
		_open.erase(c.state.id)


func make_live(r: Dictionary) -> Car:
	if live.has(r.id):
		return live[r.id]
	dress(r.kind)
	var c := Car.new()
	c.name = "Car_" + String(r.id).replace(":", "_").replace(".", "_")
	c.make(state_of(r), self)
	c.bullets = bullets
	c.setup(world)
	c.freeze = true
	add_child(c)
	c.global_transform = Transform3D(r.basis, world.to_scene(r.w, r.y))
	live[r.id] = c
	c.said.connect(func(what: String):
		if player.vehicle == c or menu != null and menu.car == c:
			player.said.emit(what))
	if _bodies.has(r.id):
		_bodies[r.id].queue_free()
		_bodies.erase(r.id)
	_stale = true
	return c


## Back to a car that is only drawn.
func _sleep(c: Car) -> void:
	var id := c.state.id
	var r: Dictionary = records[id]
	(_cells[r.cell] as Dictionary).erase(id)
	r.w = world.to_world(c.global_position)
	r.y = c.global_position.y
	r.yaw = c.heading()
	r.basis = c.global_basis.orthonormalized()
	r.erase("shown")
	_put_in_cell(r)
	live.erase(id)
	c.queue_free()
	_stale = true


func _make_solid(here: Vector2) -> void:
	for id: String in _bodies.keys():
		if not records.has(id) or here.distance_to(records[id].w) > SOLID + 15.0:
			_bodies[id].queue_free()
			_bodies.erase(id)
	var more := 6
	for r: Dictionary in around(here, SOLID):
		if more <= 0:
			break
		if _bodies.has(r.id) or live.has(r.id) or r.basis == null:
			continue
		more -= 1
		var body := StaticBody3D.new()
		for s: Shape3D in Car.shapes_of(r.kind):
			var cs := CollisionShape3D.new()
			cs.shape = s
			body.add_child(cs)
		if CarCatalog.walk_in(r.kind) and state_of(r).has("trunk"):
			var gate := CollisionShape3D.new()
			gate.shape = Car.gate_of(r.kind)
			body.add_child(gate)
		body.set_meta("car", r.id)
		body.add_child(Car.tires_of(r.kind, r.id))
		body.transform = Transform3D(r.basis, world.to_scene(r.w, r.y))
		add_child(body)
		_bodies[r.id] = body


# ------------------------------------------------------------------ what happens to them

## The car something ran into or a bullet hit, or "".
static func id_of(collider: Object) -> String:
	if collider is Car:
		return (collider as Car).state.id
	return collider.get_meta("car", "") if collider != null else ""


## A bullet (or an axe) hit a car at `at`, flying along `way`. hard: 1 for a pistol.
func shot(collider: Object, at: Vector3, way: Vector3, hard := 1.0) -> void:
	var r: Dictionary = records.get(id_of(collider), {})
	if r.is_empty():
		return
	var s := state_of(r)
	var node: Node3D = live.get(r.id, collider)
	var p := node.to_local(at)
	var sh := CarCatalog.shape(r.kind)
	var from_front := p.z + float(sh.long) * 0.5
	var side := "l" if p.x < 0.0 else "r"
	var out := []
	s.touched = true
	r.erase("shown")
	var room: Dictionary = sh.get("cargo", sh.get("rig", {}))
	if sh.has("camper") and (p.y > float(sh.camper.sole) or from_front > float(sh.camper.from)) and p.y > float(sh.camper.foot):
		var g: Rect2 = sh.camper.gate
		if p.x > float(sh.wide) * 0.5 - 0.2 and g.has_point(Vector2(from_front, p.y)):
			s.hurt("trunk", 3.0 * hard)
		_struck(r, out, at, way)
		return
	if not room.is_empty() and from_front > float(sh.get("cab", room.from)):
		# The walls of the back take it, or what is under and behind them.
		if from_front > float(sh.long) - 0.15:
			if p.y < float(room.floor) + (0.55 if sh.has("cargo") else 1.7) and absf(p.x) > float(sh.wide) * 0.5 - 0.36:
				out = s.hurt("tail_" + side, 100.0)
			else:
				s.hurt("trunk", 3.0 * hard)
		elif p.y < float(room.floor) - 0.1:
			if Vector2(from_front - float(sh.axle) - float(sh.base), p.y - float(sh.r)).length() < float(sh.r):
				out = s.hurt("tire_r" + side, 100.0 * hard)
			else:
				s.hurt("gas_tank", 12.0 * hard)
		_struck(r, out, at, way)
		return
	var tall := float(sh.get("head", sh.high))
	var belt := lerpf(sh.cowl, sh.deck, clampf((from_front - float(sh.s_cowl)) / (float(sh.s_glass) - float(sh.s_cowl)), 0.0, 1.0))
	if p.y > belt + 0.03 and from_front > float(sh.s_cowl) - 0.05:
		var which := ""
		if absf(p.x) < float(sh.wide) * 0.5 - 0.26 and from_front < float(sh.s_roof):
			which = "windshield"
		elif absf(p.x) < float(sh.wide) * 0.5 - 0.26 and from_front > float(sh.s_back):
			which = "back_glass"
		elif from_front < float(sh.s_door[1]):
			which = "win_f" + side
		else:
			which = "win_r" + side
		if s.has(which) and p.y < tall - 0.12:
			out = s.hurt(which, 60.0 * hard)
	else:
		for k in 2:
			var axle := float(sh.axle) + (float(sh.base) if k == 1 else 0.0)
			if Vector2(from_front - axle, p.y - float(sh.r)).length() < float(sh.r) and absf(p.x) > float(sh.wide) * 0.5 - 0.35:
				out = s.hurt("tire_%s%s" % ["f" if k == 0 else "r", side], 100.0 * hard)
		if out.is_empty():
			if from_front < 0.35:
				if absf(p.x) > float(sh.wide) * 0.22 and p.y > float(sh.nose) - 0.35:
					out = s.hurt("head_" + side, 100.0)
				else:
					s.hurt("engine", 5.0 * hard)
			elif from_front < float(sh.s_cowl):
				s.hurt("hood", 5.0 * hard)
				s.hurt("engine", 3.0 * hard)
			elif from_front > float(sh.long) - 0.25:
				if absf(p.x) > float(sh.wide) * 0.28:
					out = s.hurt("tail_" + side, 100.0)
				else:
					s.hurt("trunk", 6.0 * hard)
			elif from_front < float(sh.s_door[-1]):
				s.hurt("door_%s%s" % ["f" if from_front < float(sh.s_door[1]) else "r", side], 7.0 * hard)
			else:
				s.hurt("gas_tank", 12.0 * hard)
	_struck(r, out, at, way)


func _struck(r: Dictionary, out: Array, at: Vector3, way: Vector3) -> void:
	if "glass" in out:
		bullets.noise("glass", at, 0.0)
		bullets.puff(at, -way.normalized(), Color(0.75, 0.82, 0.85), 18, 2.5)
	elif "lamp" in out:
		bullets.noise("bits", at, 0.0)
	elif "flat" in out:
		bullets.noise("shot", at, -18.0)
	if live.has(r.id):
		(live[r.id] as Car).refresh()
	_stale = true


## Something about a parked car changed.
func changed(id: String) -> void:
	if live.has(id):
		(live[id] as Car).refresh()
	if records.has(id):
		(records[id] as Dictionary).erase("shown")
	_stale = true


## Hit by a car: they fly a little way.
func throw(z: ZombieShow, v: Vector3) -> void:
	_thrown.append([z, Vector3(v.x, 0, v.z).limit_length(16.0)])


func _fly(delta: float) -> void:
	for i in range(_thrown.size() - 1, -1, -1):
		var z: Variant = _thrown[i][0]
		var v: Vector3 = _thrown[i][1]
		if not is_instance_valid(z) or v.length() < 0.4:
			_thrown.remove_at(i)
			continue
		var from: Vector3 = z.global_position + Vector3.UP * 0.6
		var skip := []
		if player.vehicle != null:
			skip.append(player.vehicle.get_rid())
		if not bullets.ray(from, from + v * delta + v.normalized() * 0.3, skip).is_empty():
			_thrown.remove_at(i)
			continue
		z.global_position += v * delta
		var g := world.surface_at(world.to_world(z.global_position), z.global_position.y + 0.8)
		if not g.is_empty() and absf(float(g[0]) - z.global_position.y) < 1.2:
			z.global_position.y = lerpf(z.global_position.y, g[0], 0.5)
		_thrown[i][1] = v * exp(-delta * 3.2)


## Keys that are in the pockets of the dead (Pockets): id of the car -> true. They aren't in the house then.
var on_bodies := {}


## The cars whose keys are in a building ("i_j_n" as in WorldStreamer._interiors).
func keys_in(building: String) -> Array:
	var out := []
	for r: Dictionary in around(world.to_world(player.global_position), 160.0):
		if r.home == building and building != "" and state_of(r).key_at == "house" and not on_bodies.has(r.id):
			out.append(r)
	return out


# ------------------------------------------------------------------ the first car, and more

## Whoever starts the game finds one car near by that runs, with the key in it and the tools to look after it.
func gift(here: Vector2) -> Car:
	if _gave:
		return null
	var best := {}
	for r: Dictionary in around(here, 180.0):
		if r.state != null and r.state.touched:
			if (r.state.key_in or r.state.wired) and r.state.fuel > 1.0:
				_gave = true                 # the one from last time is still good
				return null
			continue
		if r.basis != null and r.how in ["house", "lot", "street", "road"] and not live.has(r.id) and (best.is_empty() or here.distance_to(r.w) < here.distance_to(best.w)):
			best = r
	if best.is_empty():
		return null
	_gave = true
	var s := state_of(best)
	make_good(s)
	_stale = true
	return make_live(best)


static func make_good(s: CarState) -> void:
	for p: String in s.parts:
		s.parts[p] = maxf(s.parts[p], 72.0)
	s.fuel = s.tank() * 0.6
	s.charge = 0.9
	s.locked = false
	s.key_at = "ignition"
	s.key_in = true
	s.dents = [0.0, 0.0, 0.0, 0.0]
	s.rust = minf(s.rust, 0.15)
	s.blood = 0.0
	s.glove = s.glove.filter(func(it): return it.id != "car_key")
	s.trunk = [Items.make("screwdriver"), Items.make("wrench"), Items.make("lug_wrench"), Items.make("jack"), Items.make("gas_can", {"fuel": 2.5}),
		Items.make("tire", {"class": s.info()["class"], "cond": 80, "q": CarState.FACTORY}), Items.make("duct_tape", {"n": 2})]
	s.touched = true


## Puts a car somewhere, for tests and for the start in places without any.
func put(kind: String, look: int, w: Vector2, yaw: float, how := "house") -> Car:
	var id := "put:%d" % records.size()
	while records.has(id):
		id += "+"
	var r := _add(id, kind, look, how, "", w, yaw)
	CarMaker.of(kind)
	if not _stand(r):
		if records.has(id):
			_remove(id)
		return null
	return make_live(r)
