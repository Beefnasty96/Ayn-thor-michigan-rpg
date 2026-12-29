class_name ATV
extends Vehicle
## Sport quad: a slim nose sloping down to a number plate, long-travel front A-arms,
## silver tube frame, exposed engine, orange / white / charcoal bodywork. Everything is built from code (see MeshKit).

const ORANGE := Color(0.84, 0.36, 0.03)
const WHITE := Color(0.78, 0.78, 0.77)
const SUIT := Color(0.62, 0.62, 0.62)
const CHARCOAL := Color(0.17, 0.17, 0.18)
const SEAT := Color(0.25, 0.25, 0.26)
const BLACK := Color(0.07, 0.07, 0.075)
const FRAME := Color(0.66, 0.67, 0.69)
const SPRING := Color(0.86, 0.66, 0.04)
const ALLOY := Color(0.74, 0.75, 0.77)
const STEEL := Color(0.52, 0.53, 0.55)
const TYRE := Color(0.085, 0.085, 0.09)

const FRONT_Z := -0.66
const REAR_Z := 0.62
const FRONT_X := 0.49
const REAR_X := 0.45
const FRONT_R := 0.27
const REAR_R := 0.265
const BAR_PIVOT := Vector3(0, 1.0, -0.26)
const GRIP_X := 0.36

static var _meshes := {}         ## shared between every ATV

var _hubs: Array[Node3D] = []
var _tyres: Array[Node3D] = []
var _bars: Node3D
var _links := []                 ## [node, wheel index, chassis point, offset from wheel centre]
var _axle: Node3D
var _swingarm: Node3D
var _rider_body: Node3D
var _limbs := {}
var _first_person := true
var _engine: AudioStreamPlayer3D
var _revs := 0.0
var _crouch := 0.0
var _bar_angle := 0.0


func _init() -> void:
	super()
	title = "ATV"
	mass = 270.0                 # machine and rider
	center_of_mass = Vector3(0, 0.42, 0.06)
	seat = Vector3(0, 0.0, 0.25)
	for front in [true, false]:
		for side in [-1.0, 1.0]:
			var w := Wheel.new()
			w.radius = FRONT_R if front else REAR_R
			w.mount = Vector3(side * (FRONT_X if front else REAR_X), w.radius + travel - 0.09, FRONT_Z if front else REAR_Z)
			w.drop = travel - 0.09
			w.steers = front
			w.driven = not front
			wheels.append(w)
	drive = "r"
	bias = 9.0                   # both rear wheels sit on one axle


func _look_under(wh: Wheel, _s: Array, top: Vector3, body: Object) -> void:
	_feel_ground(wh, top, body)


## Knobby tires, always good ones.
func _grip(wh: Wheel) -> float:
	return Traction.grip(wh.under, Traction.KNOBBY, 1, 100.0)


func ball() -> Vector3:
	return Vector3(0, 0.44, 1.02)


func _ready() -> void:
	super()
	_add_box(Vector3(0, 0.62, 0.0), Vector3(0.42, 0.42, 1.5))
	_add_box(Vector3(0, 0.62, FRONT_Z), Vector3(1.0, 0.16, 0.34))
	_add_box(Vector3(0, 0.62, REAR_Z), Vector3(1.0, 0.16, 0.34))
	if _meshes.is_empty():
		_meshes = {"body": _body_mesh(), "bars": _bars_mesh(), "front": _wheel_mesh(FRONT_R, 0.19, 0.125),
			"rear": _wheel_mesh(REAR_R, 0.26, 0.115), "arm": _a_arm_mesh(), "shock": _shock_mesh(),
			"swingarm": _swingarm_mesh(), "axle": _axle_mesh(), "torso": _torso_mesh(),
			"upper_arm": _limb_mesh(0.062, 0.05, SUIT, ORANGE), "forearm": _limb_mesh(0.052, 0.04, SUIT, SUIT),
			"glove": _glove_mesh(), "thigh": _limb_mesh(0.095, 0.07, SUIT, ORANGE),
			"shin": _limb_mesh(0.07, 0.06, SUIT, CHARCOAL), "boot": _boot_mesh()}
	_part("body", self)
	_bars = _part("bars", self)
	for i in wheels.size():
		var hub := Node3D.new()
		add_child(hub)
		_hubs.append(hub)
		_tyres.append(_part("front" if wheels[i].steers else "rear", hub))
		var s := signf(wheels[i].mount.x)
		if wheels[i].steers:
			_links.append([_part("arm", self), i, Vector3(s * 0.13, 0.36, FRONT_Z + 0.04), Vector3(-s * 0.09, -0.07, 0)])
			_links.append([_part("arm", self), i, Vector3(s * 0.15, 0.50, FRONT_Z + 0.06), Vector3(-s * 0.09, 0.08, 0)])
			_links.append([_part("shock", self), i, Vector3(s * 0.145, 0.70, FRONT_Z + 0.12), Vector3(-s * 0.17, -0.02, 0.02)])
	_swingarm = _part("swingarm", self)
	_axle = _part("axle", self)
	_rider_body = _part("torso", self)
	for side in ["l", "r"]:
		for limb in ["upper_arm", "forearm", "glove", "thigh", "shin", "boot"]:
			_limbs[limb + side] = _part(limb, self)
	_show_rider()

	_engine = AudioStreamPlayer3D.new()
	_engine.stream = EngineSound.single_cylinder()
	_engine.unit_size = 6.0
	_engine.max_distance = 160.0
	_engine.position = Vector3(0, 0.5, 0.1)
	add_child(_engine)


func _add_box(at: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	add_child(cs)


func _part(mesh: String, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[mesh]
	mi.visibility_range_end = 500.0
	painted.append(mi)
	parent.add_child(mi)
	return mi


func mount_rider(who: Node3D) -> void:
	super(who)
	_revs = 0.0
	_show_rider()
	_engine.play()


func release_rider() -> void:
	super()
	_show_rider()
	_engine.stop()


## In first person only the rider's arms are drawn.
func set_first_person(on: bool) -> void:
	_first_person = on
	_show_rider()


func _show_rider() -> void:
	_rider_body.visible = rider != null and not _first_person
	for k: String in _limbs:
		var arm := k.begins_with("upper_arm") or k.begins_with("forearm") or k.begins_with("glove")
		_limbs[k].visible = rider != null and (arm or not _first_person)


func _pose(delta: float) -> void:
	for i in wheels.size():
		_hubs[i].position = wheels[i].center
		_hubs[i].rotation.y = wheels[i].steer
		_tyres[i].rotation.x = fposmod(wheels[i].spin, TAU)
	for l in _links:
		var c: Vector3 = wheels[l[1]].center
		MeshKit.span(l[0], l[2], c + l[3], Vector3.BACK)
	MeshKit.span(_axle, wheels[2].center, wheels[3].center)
	MeshKit.span(_swingarm, Vector3(0, 0.40, 0.18), (wheels[2].center + wheels[3].center) * 0.5)
	# The bars turn a little further than the wheels do at speed, so steering is visible.
	var bar := steer_input * 0.24
	if absf(_steer) > absf(bar):
		bar = _steer * 0.9
	_bar_angle = lerpf(_bar_angle, bar, 1.0 - exp(-delta * 14.0))
	var turn := Basis(Vector3(0, 0.88, 0.47).normalized(), _bar_angle)
	_bars.transform = Transform3D(turn, BAR_PIVOT)
	if rider != null:
		_pose_rider(turn, delta)
		_run_engine(delta)


func _pose_rider(turn: Basis, delta: float) -> void:
	# Stand on the pegs in the air, sit back down on landing; lean into turns.
	_crouch = move_toward(_crouch, 1.0 if air_time > 0.12 else 0.0, delta * 4.0)
	var side := clampf(-_steer * 0.35 * minf(absf(speed) / 6.0, 1.0), -0.16, 0.16)
	var hips := Vector3(side * 0.6, 0.92 + 0.16 * _crouch, 0.28 + lean * -0.08)
	var chest := Vector3(side * 1.4, 1.38 + 0.12 * _crouch, 0.08 - lean * 0.08)
	if not _first_person:
		MeshKit.span(_rider_body, hips, chest, Vector3.RIGHT)
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0 else "r"
		var hand := BAR_PIVOT + turn * Vector3(s * GRIP_X, 0.085, 0.10)
		var shoulder := chest + Vector3(s * 0.19, 0.0, 0.0)
		if _first_person:
			shoulder = Vector3(s * 0.24, 1.16, 0.42)
		_bend(_limbs["upper_arm" + k], _limbs["forearm" + k], shoulder, hand, 0.31, 0.29, Vector3(s * 0.9, -0.25, 0.2))
		_limbs["glove" + k].transform = Transform3D(turn, hand)
		if _first_person:
			continue
		var foot := Vector3(s * 0.33, 0.47, 0.06)
		_bend(_limbs["thigh" + k], _limbs["shin" + k], hips + Vector3(s * 0.10, 0, -0.02), foot, 0.43, 0.42, Vector3(s * 0.45, 0.4, -1.0))
		_limbs["boot" + k].position = foot


## Two-segment limb from a to b, bending towards `out`.
func _bend(upper: Node3D, lower: Node3D, a: Vector3, b: Vector3, l0: float, l1: float, out: Vector3) -> void:
	var ab := b - a
	var d := clampf(ab.length(), 0.05, l0 + l1 - 0.005)
	var dir := ab.normalized()
	var x := (l0 * l0 - l1 * l1 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l0 * l0 - x * x, 0.0))
	var bend := (out - dir * out.dot(dir)).normalized()
	var joint := a + dir * x + bend * h
	MeshKit.span(upper, a, joint)
	MeshKit.span(lower, joint, b)


func _run_engine(delta: float) -> void:
	# Revs climb through each of five gears and drop at the shift.
	var v := absf(speed)
	var gear := clampi(int(v / 6.0), 0, 4)
	var want := 0.25 + 0.75 * clampf((v - gear * 6.0) / 6.0, 0.0, 1.0) if gear > 0 else v / 6.0
	want = clampf(want * 0.75 + maxf(gas, brake if speed < 0.5 else 0.0) * 0.3, 0.0, 1.0)
	if on_ground == 0:
		want = maxf(want, gas)
	_revs = lerpf(_revs, want, 1.0 - exp(-delta * 7.0))
	_engine.pitch_scale = 0.7 + 1.9 * _revs
	_engine.volume_db = lerpf(-14.0, -5.0, clampf(_revs * 0.6 + gas * 0.4, 0.0, 1.0))


# ---------------------------------------------------------------- the machine

static func _mirror(p: Vector3, s: float) -> Vector3:
	return Vector3(p.x * s, p.y, p.z)


static func _both(m: MeshKit, mat: String, col: Color, pts: Array, r: float, closed := false, sides := 6) -> void:
	for s: float in [-1.0, 1.0]:
		m.path(mat, col, pts.map(func(p: Vector3) -> Vector3: return _mirror(p, s)), r, -1.0, sides, closed)


static func _body_mesh() -> ArrayMesh:
	var m := MeshKit.new()
	_frame(m)
	_engine_block(m)
	_bodywork(m)
	return m.commit()


static func _frame(m: MeshKit) -> void:
	# Lower and upper rails, meeting at the front and at the tail.
	_both(m, MeshKit.METAL, FRAME, [Vector3(0.10, 0.36, -0.80), Vector3(0.14, 0.31, -0.45), Vector3(0.15, 0.30, 0.20),
		Vector3(0.13, 0.46, 0.36), Vector3(0.12, 0.76, 0.42)], 0.017)
	_both(m, MeshKit.METAL, FRAME, [Vector3(0.09, 0.50, -0.80), Vector3(0.13, 0.65, -0.52), Vector3(0.11, 0.80, -0.20),
		Vector3(0.11, 0.74, 0.20), Vector3(0.12, 0.80, 0.78)], 0.017)
	_both(m, MeshKit.METAL, FRAME, [Vector3(0.14, 0.31, -0.48), Vector3(0.13, 0.65, -0.52), Vector3(0.145, 0.70, -0.54)], 0.015)
	m.tube(MeshKit.METAL, FRAME, Vector3(-0.15, 0.70, -0.54), Vector3(0.15, 0.70, -0.54), 0.015, -1.0, 6)
	_both(m, MeshKit.METAL, FRAME, [Vector3(0.13, 0.46, 0.36), Vector3(0.12, 0.80, 0.78)], 0.013)
	for z: float in [-0.80, -0.45, 0.20]:
		m.tube(MeshKit.METAL, FRAME, Vector3(-0.14, 0.33, z), Vector3(0.14, 0.33, z), 0.014, -1.0, 6)
	# Skid plate.
	m.box(MeshKit.METAL, STEEL, Vector3(0, 0.29, -0.14), Vector3(0.27, 0.012, 0.74))
	m.box(MeshKit.METAL, STEEL, Vector3(0, 0.345, -0.72), Vector3(0.24, 0.012, 0.26), Basis(Vector3.RIGHT, 0.35))
	# Front bumper: a small low loop with two uprights, tucked in behind the tyres' leading edge.
	m.path(MeshKit.METAL, ALLOY, [Vector3(-0.10, 0.35, -0.88), Vector3(-0.16, 0.39, -0.90), Vector3(-0.17, 0.49, -0.915),
		Vector3(-0.12, 0.54, -0.92), Vector3(0.12, 0.54, -0.92), Vector3(0.17, 0.49, -0.915), Vector3(0.16, 0.39, -0.90),
		Vector3(0.10, 0.35, -0.88)], 0.014, -1.0, 7, true)
	_both(m, MeshKit.METAL, ALLOY, [Vector3(0.055, 0.35, -0.88), Vector3(0.055, 0.54, -0.92)], 0.010)
	_both(m, MeshKit.METAL, ALLOY, [Vector3(0.10, 0.35, -0.88), Vector3(0.10, 0.36, -0.79)], 0.013)
	_both(m, MeshKit.METAL, ALLOY, [Vector3(0.12, 0.54, -0.92), Vector3(0.09, 0.50, -0.80)], 0.013)
	# Foot rails: an oval tube each side with a heel guard net and a peg.
	_both(m, MeshKit.METAL, ALLOY, [Vector3(0.16, 0.34, -0.32), Vector3(0.36, 0.36, -0.27), Vector3(0.45, 0.37, -0.16),
		Vector3(0.46, 0.38, 0.12), Vector3(0.42, 0.40, 0.25), Vector3(0.33, 0.42, 0.29), Vector3(0.15, 0.42, 0.30)], 0.014, false, 7)
	for k in 6:
		var z := -0.20 + k * 0.08
		_both(m, MeshKit.RUBBER, BLACK, [Vector3(0.16, 0.345, z), Vector3(0.45, 0.365, z)], 0.005, false, 4)
	for s: float in [-1.0, 1.0]:
		m.box(MeshKit.METAL, STEEL, Vector3(s * 0.31, 0.385, 0.04), Vector3(0.15, 0.022, 0.06))
	# Rear grab bar.
	m.path(MeshKit.METAL, ALLOY, [Vector3(-0.12, 0.79, 0.74), Vector3(-0.13, 0.74, 0.93), Vector3(-0.08, 0.72, 0.97),
		Vector3(0.08, 0.72, 0.97), Vector3(0.13, 0.74, 0.93), Vector3(0.12, 0.79, 0.74)], 0.013)
	# Rear shock.
	_coil(m, Vector3(0, 0.78, 0.26), Vector3(0, 0.40, 0.42), 0.042, 7)


static func _engine_block(m: MeshKit) -> void:
	m.box(MeshKit.METAL, Color(0.30, 0.31, 0.33), Vector3(0, 0.44, 0.02), Vector3(0.24, 0.20, 0.36))
	# Finned cylinder, leaning forward, with its head.
	var lean_b := Basis(Vector3.RIGHT, -0.18)
	for k in 7:
		var c := Vector3(0, 0.555, -0.07) + lean_b * Vector3(0, k * 0.024, 0)
		m.box(MeshKit.METAL, STEEL if k % 2 == 0 else CHARCOAL, c, Vector3(0.21, 0.014, 0.20) if k % 2 == 0 else Vector3(0.16, 0.014, 0.15), lean_b)
	m.box(MeshKit.METAL, Color(0.38, 0.39, 0.41), Vector3(0, 0.755, -0.105), Vector3(0.18, 0.06, 0.18), lean_b)
	# Round clutch and flywheel covers.
	for s: float in [-1.0, 1.0]:
		m.tube(MeshKit.METAL, Color(0.27, 0.32, 0.31), Vector3(s * 0.12, 0.45, 0.07), Vector3(s * 0.165, 0.45, 0.07), 0.112, 0.100, 16)
		m.tube(MeshKit.METAL, STEEL, Vector3(s * 0.165, 0.45, 0.07), Vector3(s * 0.173, 0.45, 0.07), 0.05, 0.045, 12)
		m.tube(MeshKit.METAL, CHARCOAL, Vector3(s * 0.12, 0.42, -0.10), Vector3(s * 0.155, 0.42, -0.10), 0.062, 0.055, 12)
	# Radiator behind the front shocks.
	m.box(MeshKit.METAL, CHARCOAL, Vector3(0, 0.60, -0.42), Vector3(0.26, 0.24, 0.035), Basis(Vector3.RIGHT, -0.12))
	for k in 5:
		m.box(MeshKit.METAL, STEEL, Vector3(0, 0.51 + k * 0.045, -0.442 + k * 0.004), Vector3(0.24, 0.006, 0.012))
	# Exhaust: out of the head, down the right side, silencer beside the tail.
	m.path(MeshKit.METAL, ALLOY, [Vector3(0.03, 0.74, -0.20), Vector3(0.10, 0.70, -0.29), Vector3(0.18, 0.60, -0.24),
		Vector3(0.195, 0.56, -0.05), Vector3(0.19, 0.60, 0.22), Vector3(0.18, 0.67, 0.42)], 0.021, 0.024, 8)
	m.path(MeshKit.METAL, ALLOY, [Vector3(0.18, 0.67, 0.42), Vector3(0.18, 0.69, 0.48), Vector3(0.175, 0.74, 0.88)], 0.045, 0.052, 12)
	m.tube(MeshKit.METAL, BLACK, Vector3(0.175, 0.74, 0.88), Vector3(0.175, 0.743, 0.905), 0.053, 0.03, 12)


static func _bodywork(m: MeshKit) -> void:
	# Nose: a slim wedge falling from the tank to a low tip over the front axle.
	var hood := func(i: int, k: int) -> Color:
		if k == 3:
			return CHARCOAL
		if k == 2 or k == 4:
			return ORANGE if i > 0 else CHARCOAL
		return CHARCOAL
	m.loft(MeshKit.PLASTIC, hood, [
		MeshKit.hull_ring(-0.83, 0.045, 0.050, 0.600, 0.635),
		MeshKit.hull_ring(-0.72, 0.070, 0.080, 0.615, 0.705),
		MeshKit.hull_ring(-0.56, 0.085, 0.100, 0.665, 0.800),
		MeshKit.hull_ring(-0.40, 0.095, 0.115, 0.725, 0.890),
		MeshKit.hull_ring(-0.28, 0.105, 0.125, 0.765, 0.950),
		MeshKit.hull_ring(-0.20, 0.110, 0.130, 0.780, 0.980)])
	_number_plate(m, Vector3(0, 0.712, -0.725), Basis(Vector3.RIGHT, -0.56), 0.135)
	# Tank cover: orange over the top, charcoal sides.
	var tank := func(_i: int, k: int) -> Color:
		return ORANGE if k in [2, 3, 4] else CHARCOAL
	m.loft(MeshKit.PLASTIC, tank, [
		MeshKit.hull_ring(-0.24, 0.12, 0.13, 0.78, 0.990),
		MeshKit.hull_ring(-0.10, 0.14, 0.14, 0.76, 0.985),
		MeshKit.hull_ring(0.03, 0.13, 0.12, 0.76, 0.935)])
	m.tube(MeshKit.PLASTIC, BLACK, Vector3(0, 0.98, -0.10), Vector3(0, 1.005, -0.10), 0.035, 0.03, 10)
	# Seat: rises over the tank, dips for the rider, kicks up at the tail.
	m.loft(MeshKit.CLOTH, SEAT, [
		MeshKit.hull_ring(-0.02, 0.10, 0.07, 0.90, 0.965),
		MeshKit.hull_ring(0.08, 0.13, 0.10, 0.80, 0.935),
		MeshKit.hull_ring(0.26, 0.14, 0.13, 0.77, 0.895),
		MeshKit.hull_ring(0.48, 0.15, 0.14, 0.78, 0.900),
		MeshKit.hull_ring(0.68, 0.13, 0.12, 0.82, 0.930)])
	# Tail.
	m.loft(MeshKit.PLASTIC, [ORANGE, WHITE, ORANGE], [
		MeshKit.hull_ring(0.62, 0.14, 0.13, 0.78, 0.900),
		MeshKit.hull_ring(0.78, 0.12, 0.11, 0.82, 0.925),
		MeshKit.hull_ring(0.88, 0.09, 0.08, 0.86, 0.940),
		MeshKit.hull_ring(0.97, 0.05, 0.05, 0.90, 0.945)])
	m.box(MeshKit.PLASTIC, Color(0.65, 0.05, 0.04), Vector3(0, 0.89, 0.955), Vector3(0.09, 0.03, 0.03))

	for s: float in [-1.0, 1.0]:
		# Side shrouds: slim blades from beside the nose back to the seat, widest at the knees.
		var stripes := func(_i: int, k: int) -> Color:
			return [ORANGE, ORANGE, WHITE, CHARCOAL][k]
		var shroud := []
		for st in [[-0.66, 0.085, 0.735, 0.090, 0.690], [-0.50, 0.105, 0.825, 0.140, 0.715], [-0.34, 0.120, 0.910, 0.190, 0.745],
				[-0.18, 0.130, 0.960, 0.200, 0.770], [-0.02, 0.135, 0.940, 0.180, 0.785], [0.12, 0.130, 0.885, 0.150, 0.800]]:
			var row := []
			for k in 5:
				var f := k / 4.0
				var bulge := sin(f * PI) * 0.014
				row.append(Vector3(s * (lerpf(st[1], st[3], f) + bulge), lerpf(st[2], st[4], f), st[0]))
			shroud.append(row)
		m.panel(MeshKit.PLASTIC, stripes, shroud, Vector3(s, 0.35, 0), 0.010)
		# Rear fenders: slim wings over the inside of the wheels, rising to the tail.
		var rear_col := func(i: int, k: int) -> Color:
			return WHITE if k == 1 and i > 1 else ORANGE
		var fender := []
		for st in [[0.25, 0.15, 0.700, 0.23, 0.640], [0.30, 0.15, 0.775, 0.31, 0.725], [0.39, 0.15, 0.845, 0.38, 0.805],
				[0.56, 0.14, 0.885, 0.42, 0.855], [0.76, 0.13, 0.905, 0.41, 0.885], [0.94, 0.08, 0.930, 0.34, 0.920]]:
			var row := []
			for k in 4:
				var f := k / 3.0
				row.append(Vector3(s * lerpf(st[1], st[3], f), lerpf(st[2], st[4], f) + sin(f * PI) * 0.022, st[0]))
			fender.append(row)
		m.panel(MeshKit.PLASTIC, rear_col, fender, Vector3(0, 1, -0.35))


## A white plate with a racing number that reads from the front, lying in the xz plane of `b`, `w` wide.
static func _number_plate(m: MeshKit, at: Vector3, b: Basis, w: float) -> void:
	m.box(MeshKit.PLASTIC, WHITE, at, Vector3(w, 0.008, w * 1.25), b)
	var u := w * 0.1
	for bar in [[-0.10, 0.0, 0.16, 0.90], [0.02, -0.12, 0.62, 0.15], [0.25, 0.14, 0.15, 0.52]]:
		m.box(MeshKit.PLASTIC, BLACK, at + b * Vector3(bar[0] * 10.0 * u, 0.005, bar[1] * 10.0 * u),
			Vector3(bar[2] * 10.0 * u, 0.004, bar[3] * 10.0 * u), b)


static func _bars_mesh() -> ArrayMesh:
	# Built around the steering pivot.
	var m := MeshKit.new()
	m.tube(MeshKit.METAL, STEEL, Vector3(0, -0.12, -0.06), Vector3(0, 0.02, 0.01), 0.022)
	m.box(MeshKit.METAL, STEEL, Vector3(0, 0.02, 0.01), Vector3(0.09, 0.035, 0.05))
	m.path(MeshKit.METAL, BLACK, [Vector3(-0.42, 0.08, 0.115), Vector3(-0.25, 0.09, 0.075), Vector3(-0.12, 0.03, 0.015),
		Vector3(0.12, 0.03, 0.015), Vector3(0.25, 0.09, 0.075), Vector3(0.42, 0.08, 0.115)], 0.012, -1.0, 7)
	m.tube(MeshKit.METAL, BLACK, Vector3(-0.21, 0.075, 0.058), Vector3(0.21, 0.075, 0.058), 0.009, -1.0, 6)
	m.tube(MeshKit.CLOTH, ORANGE, Vector3(-0.09, 0.075, 0.058), Vector3(0.09, 0.075, 0.058), 0.026, -1.0, 8)
	# Small instrument in front of the pad.
	m.box(MeshKit.PLASTIC, BLACK, Vector3(0, 0.065, -0.035), Vector3(0.085, 0.02, 0.06), Basis(Vector3.RIGHT, 0.45))
	for s: float in [-1.0, 1.0]:
		m.tube(MeshKit.RUBBER, BLACK, Vector3(s * 0.29, 0.088, 0.085), Vector3(s * 0.43, 0.079, 0.118), 0.018, 0.019, 8)
		m.tube(MeshKit.METAL, BLACK, Vector3(s * 0.235, 0.090, 0.068), Vector3(s * 0.275, 0.090, 0.078), 0.022, -1.0, 8)
		m.path(MeshKit.METAL, ALLOY, [Vector3(s * 0.25, 0.085, 0.045), Vector3(s * 0.29, 0.080, 0.015), Vector3(s * 0.42, 0.072, 0.045)], 0.006, 0.005, 5)
		# Cables down to the frame.
		m.path(MeshKit.RUBBER, BLACK, [Vector3(s * 0.25, 0.085, 0.05), Vector3(s * 0.20, 0.10, -0.05), Vector3(s * 0.08, 0.0, -0.09), Vector3(s * 0.05, -0.08, -0.06)], 0.005, -1.0, 4)
	return m.commit()


static func _wheel_mesh(r: float, width: float, rim_r: float) -> ArrayMesh:
	var m := MeshKit.new()
	var h := width * 0.5
	var body := r - 0.018
	m.lathe(MeshKit.RUBBER, TYRE, [Vector2(-h * 0.70, rim_r), Vector2(-h * 0.96, rim_r + 0.03), Vector2(-h, body * 0.80),
		Vector2(-h * 0.80, body * 0.96), Vector2(-h * 0.40, body), Vector2(h * 0.40, body), Vector2(h * 0.80, body * 0.96),
		Vector2(h, body * 0.80), Vector2(h * 0.96, rim_r + 0.03), Vector2(h * 0.70, rim_r)], 24)
	# Knobs: staggered blocks across the tread and lugs over the shoulders.
	var n := 18
	for k in n:
		for row in 4:
			var a := TAU * (k + (0.5 if row % 2 else 0.0)) / n
			var x: float = [-0.72, -0.25, 0.25, 0.72][row] * h
			var outer := absf(x) > h * 0.5
			var rot := Basis(Vector3.RIGHT, a)
			var tilt := Basis(Vector3.BACK, (-0.35 if x > 0 else 0.35) if outer else 0.0)
			m.box(MeshKit.RUBBER, TYRE.lightened(0.05), rot * Vector3(x, body - (0.004 if outer else -0.004), 0),
				Vector3(h * (0.46 if outer else 0.40), 0.030, TAU * r / n * 0.52), rot * tilt)
	# Alloy rim: lips, a dished face with holes suggested by dark inserts, a hub.
	for s: float in [-1.0, 1.0]:
		m.lathe(MeshKit.METAL, ALLOY, _flip([Vector2(h * 0.62, rim_r - 0.022), Vector2(h * 0.78, rim_r - 0.012), Vector2(h * 0.80, rim_r + 0.006),
			Vector2(h * 0.66, rim_r + 0.008)], s), 20)
		m.lathe(MeshKit.METAL, [ALLOY, ALLOY.darkened(0.1), STEEL], _flip([Vector2(h * 0.42, 0.028), Vector2(h * 0.30, 0.05), Vector2(h * 0.34, rim_r * 0.72),
			Vector2(h * 0.62, rim_r - 0.022)], s), 20)
		m.tube(MeshKit.METAL, STEEL, Vector3(s * h * 0.25, 0, 0), Vector3(s * h * 0.55, 0, 0), 0.030, 0.024, 10)
		for k in 8:
			var a := TAU * k / 8.0
			var c := Vector3(s * h * 0.335, cos(a) * rim_r * 0.62, sin(a) * rim_r * 0.62)
			m.tube(MeshKit.METAL, BLACK, c - Vector3(s * 0.01, 0, 0), c + Vector3(s * 0.004, 0, 0), 0.017, -1.0, 8)
	return m.commit()


static func _flip(profile: Array, s: float) -> Array:
	if s > 0:
		return profile
	var out := profile.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y))
	out.reverse()
	return out


## Links below run from z = 0 (chassis) to z = 1 (wheel) and are stretched into place.
static func _a_arm_mesh() -> ArrayMesh:
	var m := MeshKit.new()
	for y: float in [-0.13, 0.13]:
		m.tube(MeshKit.METAL, FRAME, Vector3(0, y, 0), Vector3(0, y * 0.12, 1), 0.011, -1.0, 6)
	m.tube(MeshKit.METAL, FRAME, Vector3(0, -0.07, 0.48), Vector3(0, 0.07, 0.48), 0.009, -1.0, 5)
	return m.commit()


static func _shock_mesh() -> ArrayMesh:
	var m := MeshKit.new()
	_coil(m, Vector3.ZERO, Vector3(0, 0, 1), 0.034, 8)
	return m.commit()


## Damper body and rod with a spring wound around it.
static func _coil(m: MeshKit, a: Vector3, b: Vector3, r: float, turns: int) -> void:
	m.tube(MeshKit.METAL, CHARCOAL, a, a.lerp(b, 0.55), r * 0.55, -1.0, 8)
	m.tube(MeshKit.METAL, ALLOY, a.lerp(b, 0.5), b, r * 0.28, -1.0, 6)
	var dir := (b - a).normalized()
	var ax := dir.cross(Vector3.RIGHT).normalized()
	var ay := dir.cross(ax)
	var pts := []
	for k in turns * 8 + 1:
		var f := float(k) / (turns * 8)
		var ang := f * turns * TAU
		pts.append(a.lerp(b, 0.10 + 0.72 * f) + (ax * cos(ang) + ay * sin(ang)) * r)
	m.path(MeshKit.PLASTIC, SPRING, pts, 0.0075, -1.0, 4)


static func _swingarm_mesh() -> ArrayMesh:
	var m := MeshKit.new()
	for x: float in [-0.07, 0.07]:
		m.tube(MeshKit.METAL, ALLOY, Vector3(x, 0, 0), Vector3(x * 0.9, 0, 1), 0.024, 0.020, 6)
	# Chain and sprocket guard.
	m.tube(MeshKit.METAL, BLACK, Vector3(-0.11, 0.035, 0), Vector3(-0.11, 0.045, 1), 0.007, -1.0, 4)
	m.tube(MeshKit.METAL, BLACK, Vector3(-0.11, -0.035, 0), Vector3(-0.11, -0.045, 1), 0.007, -1.0, 4)
	return m.commit()


static func _axle_mesh() -> ArrayMesh:
	var m := MeshKit.new()
	m.tube(MeshKit.METAL, STEEL, Vector3.ZERO, Vector3(0, 0, 1), 0.019, -1.0, 8)
	m.tube(MeshKit.METAL, CHARCOAL, Vector3(0, 0, 0.40), Vector3(0, 0, 0.60), 0.045, -1.0, 10)
	m.tube(MeshKit.METAL, STEEL, Vector3(0, 0, 0.365), Vector3(0, 0, 0.373), 0.085, -1.0, 16)
	m.tube(MeshKit.METAL, ALLOY, Vector3(0, 0, 0.64), Vector3(0, 0, 0.646), 0.085, -1.0, 16)
	return m.commit()


# ---------------------------------------------------------------- the rider

## Torso and helmet, from the hips (z = 0) to the chest (z = 1); +X of the mesh is forward.
static func _torso_mesh() -> ArrayMesh:
	var m := MeshKit.new()
	# The span from hips to chest is about half a meter; undo that stretch for round parts.
	var k := 1.0 / 0.50
	var suit := func(i: int, side: int) -> Color:
		if i == 0:
			return CHARCOAL
		return ORANGE if side in [0, 1, 4, 5] and i > 1 else SUIT
	var rings := []
	for r in [[-0.10, 0.10, 0.15], [0.02, 0.115, 0.165], [0.25, 0.10, 0.15], [0.45, 0.115, 0.185], [0.52, 0.09, 0.17], [0.575, 0.05, 0.07]]:
		rings.append(MeshKit.ring(Vector3(0, 0, r[0] * k), Vector3(r[1], 0, 0), Vector3(0, r[2], 0), 10))
	m.loft(MeshKit.CLOTH, suit, rings)
	# Helmet with a peak, a dark visor and a chin bar.
	var c := Vector3(0.035, 0, 0.71)
	var shell := []
	for e in 7:
		var a := lerpf(-1.35, 1.45, e / 6.0)
		shell.append(MeshKit.ring(Vector3(c.x, 0, (c.z + sin(a) * 0.145) * k), Vector3(cos(a) * 0.145, 0, 0), Vector3(0, cos(a) * 0.125, 0), 12))
	var paint := func(i: int, side: int) -> Color:
		if i in [2, 3] and side in [0, 1, 10, 11]:
			return BLACK
		return WHITE if side in [2, 9] else ORANGE
	m.loft(MeshKit.PLASTIC, paint, shell)
	m.box(MeshKit.PLASTIC, ORANGE, Vector3(c.x + 0.16, 0, (c.z + 0.095) * k), Vector3(0.13, 0.16, 0.012 * k))
	m.box(MeshKit.PLASTIC, WHITE, Vector3(c.x + 0.135, 0, (c.z - 0.085) * k), Vector3(0.09, 0.11, 0.06 * k))
	return m.commit()


## A tapered limb with a joint pad, z = 0..1.
static func _limb_mesh(r0: float, r1: float, col: Color, pad: Color) -> ArrayMesh:
	var m := MeshKit.new()
	var rings := []
	for r in [[-0.10, 0.55], [0.0, 1.0], [0.3, 1.08], [0.72, 1.0], [1.0, 1.0], [1.08, 0.6]]:
		var rad: float = lerpf(r0, r1, clampf(r[0], 0.0, 1.0)) * r[1]
		rings.append(MeshKit.ring(Vector3(0, 0, r[0]), Vector3(rad, 0, 0), Vector3(0, rad, 0), 8))
	m.loft(MeshKit.CLOTH, [col, col, col, pad, pad], rings)
	return m.commit()


static func _glove_mesh() -> ArrayMesh:
	# Around the grip: a fist with the thumb inside.
	var m := MeshKit.new()
	m.box(MeshKit.CLOTH, CHARCOAL, Vector3(0, 0.012, -0.004), Vector3(0.092, 0.052, 0.062))
	for k in 4:
		m.tube(MeshKit.CLOTH, BLACK, Vector3(-0.034 + k * 0.023, 0.030, -0.030), Vector3(-0.034 + k * 0.023, -0.018, -0.036), 0.0125, 0.011, 6)
	m.box(MeshKit.CLOTH, ORANGE, Vector3(0, 0.040, 0.008), Vector3(0.074, 0.010, 0.036))
	return m.commit()


static func _boot_mesh() -> ArrayMesh:
	var m := MeshKit.new()
	m.tube(MeshKit.PLASTIC, WHITE, Vector3(0, 0.17, 0.02), Vector3(0, 0.0, 0.0), 0.068, 0.058, 8)
	m.box(MeshKit.PLASTIC, CHARCOAL, Vector3(0, -0.025, -0.055), Vector3(0.098, 0.075, 0.25))
	m.box(MeshKit.RUBBER, BLACK, Vector3(0, -0.068, -0.055), Vector3(0.106, 0.022, 0.27))
	return m.commit()
