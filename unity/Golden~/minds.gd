extends SceneTree
## What zombies see, which ways they find, and what 24 of them do for 70 seconds while somebody walks about, for ZombieMindTests.cs: with
## the Godot game's own scripts, in a small yard of boxes. See golden.ps1.

const YARD := [                      ## middle, size, turned by, 0 a wall / 1 a fence one sees through / 2 a fence of boards
	[Vector3(0, -0.5, 0), Vector3(160, 1, 160), 0.0, 0], [Vector3(10, 2, -10), Vector3(12, 4, 8), 0.0, 0], [Vector3(-12, 2, -6), Vector3(0.3, 4, 14), 0.0, 0],
	[Vector3(-17, 2, 1), Vector3(10, 4, 0.3), 0.0, 0], [Vector3(6, 2, 14), Vector3(9, 4, 5), 0.5, 0], [Vector3(-8, 0.55, 16), Vector3(16, 1.1, 0.08), 0.0, 1],
	[Vector3(0, 0.55, 22), Vector3(0.08, 1.1, 12), 0.0, 1], [Vector3(-25, 1.0, 12), Vector3(0.1, 2.0, 20), 0.0, 2], [Vector3(22.07, 0.15, 6.05), Vector3(6, 0.3, 6), 0.0, 0],
	[Vector3(20, 0.5, -24), Vector3(5, 1.0, 5), 0.0, 0], [Vector3(-6, 1, -22), Vector3(1, 2, 1), 0.0, 0]]
const POND := Rect2(-34, -30, 14, 12)     ## x, z: too deep there
const STEP := 1.0 / 60.0

class FakeWorld extends WorldStreamer:
	func _process(_d: float) -> void:
		pass
	func surface_at(_w: Vector2, _from := INF) -> Array:
		return []
	func water_at(w: Vector2) -> PackedFloat32Array:
		return PackedFloat32Array([1.5, 0, 0, 0]) if POND.has_point(Vector2(w.x, -w.y)) else PackedFloat32Array()
	func daylight_at(_p: Vector3) -> float:
		return 1.0
	func to_world(p: Vector3) -> Vector2:
		return Vector2(p.x, -p.z)

class FakePlayer extends Player:
	func _ready() -> void:
		pass
	func _physics_process(_d: float) -> void:
		pass
	func _unhandled_input(_e: InputEvent) -> void:
		pass
	func eyes() -> Vector3:
		return global_position + Vector3.UP * (1.1 if sneaking else 1.65)

class FakeFooting extends Footing:
	var far := 0.0
	func _init() -> void:
		pass
	func heard() -> float:
		return far

class FakeBullets extends Bullets:
	func _physics_process(_d: float) -> void:
		pass
	func noise(_what: String, _at: Vector3, _loud := 0.0, _pitch := 1.0) -> void:
		pass

class Crowd extends ZombieCrowd:
	func _physics_process(_d: float) -> void:
		pass
	func _look_at_player(_d: float) -> void:
		pass
	func clear_sight(a: Vector3, b: Vector3) -> bool:
		return paths.ray(a, b, 1).is_empty()
	func tick(delta: float) -> void:
		time += delta
		_cells_timer -= delta
		if _cells_timer <= 0.0:
			_cells_timer = 0.15
			_sort()
		paths.work(delta, -40)
		_groans -= delta
		_bangs -= delta
		if _groans <= 0.0:
			_moan()
		for _i in _close.size():
			_next_close = (_next_close + 1) % _close.size()
			_turn_of(_close[_next_close])
		for _i in minds.size():
			_next = (_next + 1) % minds.size()
			_turn_of(minds[_next])

var out := PackedByteArray()
var tools: GDScript
var player: FakePlayer
var crowd: Crowd


func _init() -> void:
	tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	process_frame.connect(_work, CONNECT_ONE_SHOT)


## Where the player is after so many seconds, and how: [feet, sneaks, is there]
static func prey(t: float) -> Array:
	var way := [[0.0, Vector3(0, 0, 0)], [12.0, Vector3(0, 0, -3)], [20.0, Vector3(-2, 0, -25)], [26.0, Vector3(12, 0, -26)], [34.0, Vector3(20, 0, 0)], [42.0, Vector3(10, 0, 24)], [50.0, Vector3(-6, 0, 26)], [70.0, Vector3(-6, 0, 27)]]
	for k in way.size() - 1:
		if t < way[k + 1][0]:
			return [(way[k][1] as Vector3).lerp(way[k + 1][1], (t - way[k][0]) / (way[k + 1][0] - way[k][0])), t > 42.0 and t < 50.0, t < 60.0]
	return [way[-1][1], false, false]


func _look(t: float) -> void:
	var p := prey(t)
	var was: Vector3 = prey(maxf(t - STEP, 0.0))[0]
	player.global_position = p[0]
	player.sneaking = p[1]
	crowd.present = p[2]
	crowd.prey = p[0]
	crowd.eyes = player.eyes()
	crowd.prey_goes = ((p[0] as Vector3) - was) / STEP
	crowd._pace = crowd.prey_goes.length()
	(player.footing as FakeFooting).far = crowd._pace * 1.6 * (0.3 if p[1] else 1.0)


func _work() -> void:
	for b: Array in YARD:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b[1]
		shape.shape = box
		body.add_child(shape)
		root.add_child(body)
		body.global_transform = Transform3D(Basis(Vector3.UP, b[2]), b[0])
		if b[3] > 0:
			body.add_to_group("fences")
			body.collision_layer = FenceKit.OPEN_LAYER if b[3] == 1 else 1
	var world := FakeWorld.new()
	player = FakePlayer.new()
	player.footing = FakeFooting.new()
	root.add_child(player)
	crowd = Crowd.new()
	world.openings = Openings.new(world)
	crowd.player = player
	crowd.world = world
	crowd.bullets = FakeBullets.new()
	crowd.openings = world.openings
	crowd.paths = ZombiePaths.new(world, false)
	crowd.paths.skip = [player.get_rid()] as Array[RID]
	crowd.rng.seed = 77
	root.add_child(crowd)
	for _k in 4:
		await physics_frame
	crowd.paths.space = player.get_world_3d().direct_space_state
	_ways()
	_senses(world)
	await _life(world)
	tools.save(out, "minds.bytes")
	print("GOLDEN minds ok: %d bytes" % out.size())
	quit()


## From many places to a few: was one found, where to go next, what has to be got over, how many cells were looked at.
func _ways() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var list := PackedFloat32Array()
	var found := 0
	var paths := crowd.paths
	for g in 6:
		var goal := Vector3(rng.randf_range(-35, 35), 0, rng.randf_range(-35, 35))
		for k in 12:
			var from := Vector3(rng.randf_range(-35, 35), 0, rng.randf_range(-35, 35))
			var way := {}
			for _q in 60:
				paths.work(STEP, -400)
				way = paths.way(from, goal)
				if way.has("to") or not way.has("wait"):
					break
			var to: Vector3 = way.get("to", Vector3.ZERO)
			var gate: Dictionary = way.get("gate", {})
			list.append_array([from.x, from.z, goal.x, goal.z, 1.0 if way.has("to") else 0.0, to.x, to.y, to.z, gate.get("top", 0.0), (way.get("trail", []) as Array).size() if not way.has("trail") else way.trail.size(), 1.0 if paths.is_clear(from, goal) else 0.0, 1.0 if paths.is_free(from) else 0.0, _cost(from, goal)])
			found += 1 if way.has("to") else 0
	# ... and the ground in every column: height, is there room, how far aside; and what has to be got over from there to each side.
	var grid := PackedFloat32Array()
	for x in range(-88, 88):
		for z in range(-88, 88):
			var s := paths._spot(x, z, 0.0)
			grid.append_array([s.x, s.y, s.z, s.w])
			for d: Vector2i in ZombiePaths.DIRS:
				var g: Dictionary = paths._gate(Vector3i(x, roundi(s.x / ZombiePaths.BAND), z), d, Vector3((x + 0.5) * ZombiePaths.CELL + s.z, s.x, (z + 0.5) * ZombiePaths.CELL + s.w)) if s.y > 0.0 else {}
				grid.append(float(g.cost) if not g.is_empty() else 0.0)
	tools.put(out, list)
	print("ways: %d of %d found" % [found, list.size() / 13])
	tools.put(out, grid)
	paths.forget()


## What the way from there costs, in fifths of a cell.
func _cost(from: Vector3, goal: Vector3) -> float:
	for f in crowd.paths.floods:
		if f.goal.distance_to(goal) < 0.01:
			var n: Variant = crowd.paths._nearest(f, from)
			return float(f.cost[n]) if n != null else -1.0
	return -1.0


func _zombie(world: WorldStreamer, kind: int, at: Vector3, yaw: float) -> ZombieShow:
	var z := ZombieShow.new()
	root.add_child(z)
	z.setup(world, Character.ZOMBIES[kind])
	z.set_process(false)
	z.by_script = true
	z.global_position = at
	z.rotation.y = yaw
	crowd.adopt(z)
	return z


## How plainly one sees somebody, in many places and turns.
func _senses(world: WorldStreamer) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var z := _zombie(world, 0, Vector3.ZERO, 0.0)
	var list := PackedFloat32Array()
	var seen := 0
	for k in 400:
		var at := Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20))
		var to := Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20))
		var yaw := rng.randf_range(-PI, PI)
		var pace: float = [0.0, 1.7, 4.5, 8.0][k % 4]
		z.global_position = at
		z.rotation.y = yaw
		z.mind.state = ZombieMind.HUNT if k % 5 == 0 else ZombieMind.IDLE
		player.global_position = to
		player.sneaking = k % 4 == 1
		crowd.present = true
		crowd.eyes = player.eyes()
		crowd._pace = pace
		var s := crowd.sees(z.mind)
		list.append_array([at.x, at.z, to.x, to.z, yaw, pace, s])
		seen += 1 if s > 0.0 else 0
	tools.put(out, list)
	print("senses: seen in %d of 400" % seen)
	crowd.minds.clear()
	z.free()


func _life(world: WorldStreamer) -> void:
	crowd.rng.seed = 21
	crowd.time = 0.0
	crowd._cells_timer = 0.0
	_look(0.0)
	var put := PackedFloat32Array()
	var all: Array[ZombieShow] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	while all.size() < 24:
		var at := Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-30, 30))
		if not crowd.paths.is_free(at) or at.length() < 6.0 or POND.grow(1.0).has_point(Vector2(at.x, at.z)):
			continue
		var yaw := rng.randf_range(-PI, PI)
		var kind := all.size() % 5 / 2
		put.append_array([at.x, at.z, yaw, kind])
		all.append(_zombie(world, kind, at, yaw))
	tools.put(out, put)
	var list := PackedFloat32Array()
	var said := {}
	for tick in 4200:
		var t := tick * STEP
		_look(t)
		if tick == 600:
			crowd.hear(Vector3(-20, 0, 20), 0.5)
		crowd.tick(STEP)
		for z in all:
			z._process(STEP)
		if tick % 15 == 14:
			for z in all:
				list.append_array([z.mind._at.x, z.mind._at.y, z.mind._at.z, z.rotation.y, z.mind.state, z.mind._speed, z.mind.wary])
			if tick % 600 == 599:
				said[int(t)] = all.map(func(z): return z.mind.state)
	tools.put(out, list)
	print("life: ", said, " over: ", crowd.broke)
