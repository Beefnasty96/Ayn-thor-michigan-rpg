class_name Trailer
extends Vehicle
## A boat trailer. Hitched to a car it rolls behind it on a ball, unhitched it stands on its jack wheel and stays. The boat on it is a
## MotorBoat that rides along (its shapes become the trailer's); in the water it slides off, and is winched on again.
## Trailers (the manager) decides where they stand. The origin is on the ground under the axle, -Z is the tongue.

## track: half as wide as its wheels stand, r: radius of the wheels, bed: height the keel lies at, winch: where the bow comes to, tail: its
## end, mass in kg, takes: the boats it carries (see "trailer" in BoatCatalog).
const KINDS := {
	"small": {"n": "Small boat trailer", "track": 0.92, "r": 0.28, "bed": 0.43, "winch": -2.75, "tail": 1.75, "mass": 130.0, "axles": 1, "takes": ["small"]},
	"medium": {"n": "Boat trailer", "track": 1.10, "r": 0.34, "bed": 0.46, "winch": -3.30, "tail": 2.05, "mass": 380.0, "axles": 1, "takes": ["medium", "small"]},
	"pontoon": {"n": "Pontoon trailer", "track": 0.56, "r": 0.25, "bed": 0.60, "winch": -4.20, "tail": 2.80, "mass": 480.0, "axles": 2, "takes": ["pontoon"]},
}
const TONGUE := 1.05                 ## from the winch to the ball, m
const BALL := 0.46                   ## height of the ball
const HITCH := 2.4                   ## as close the ball has to be, the rest is pushed by hand
const WINCH := 7.5                   ## and the boat to the tail
const FOLD := 1.15                   ## radians between car and trailer: farther they don't go
const LIGHT := 260.0                 ## kg: a boat that heavy is pulled on from the shore, too

signal said(what: String)

var id := ""
var kind := "small"
var k: Dictionary
var trailers: Node3D                 ## the manager
var tug: Vehicle                     ## what pulls it now, or null
var tug_id := ""                     ## and who that is, also while that car is only drawn
var boat: MotorBoat
var touched := false
var long := 5.0
var half := 1.2

var _joint: PinJoint3D
var _wheels: Array[MeshInstance3D] = []
var _jack: MeshInstance3D
var _copies: Array[CollisionShape3D] = []
var _slide := {}                     ## the boat on its way: {"t", "whole", "from", "to", "on": onto the trailer}
var _quiet := 0.0
var _apart := 0.0
static var _looks := {}


func make(id_: String, kind_: String) -> void:
	id = id_
	kind = kind_
	k = KINDS[kind]
	title = k.n
	half = float(k.track) + 0.12
	long = float(k.tail) - float(k.winch) + TONGUE
	reach = 1.2
	travel = 0.16
	max_steer = 0.0
	wheelbase = 4.0
	for a in int(k.axles):
		for side: float in [-1.0, 1.0]:
			var w := Wheel.new()
			w.radius = k.r
			w.mount = Vector3(side * float(k.track), float(k.r) + travel * 0.5, 0.0 if int(k.axles) == 1 else (a - 0.5) * 0.62)
			w.drop = travel * 0.5
			wheels.append(w)
	_weigh()


func _ready() -> void:
	super()
	add_to_group("vehicles")
	add_to_group("trailers")
	freeze = true
	if not _looks.has(kind):
		_looks[kind] = [_frame(kind), _wheel(k.r), _jack_wheel()]
	var paint := _paint()
	var body := MeshInstance3D.new()
	body.mesh = _looks[kind][0]
	body.material_override = paint
	body.visibility_range_end = 260.0
	add_child(body)
	for w in wheels:
		var g := MeshInstance3D.new()
		g.mesh = _looks[kind][1]
		g.material_override = paint
		g.visibility_range_end = 160.0
		add_child(g)
		_wheels.append(g)
	_jack = MeshInstance3D.new()
	_jack.mesh = _looks[kind][2]
	_jack.material_override = paint
	_jack.visibility_range_end = 60.0
	_jack.position = Vector3(0.16, 0, float(k.winch) - TONGUE + 0.42)
	add_child(_jack)
	_box(Vector3(0, 0.36, (coupler().z + float(k.tail)) * 0.5), Vector3(0.44, 0.12, float(k.tail) - coupler().z))
	_box(Vector3(0, 0.36, 0.1), Vector3(float(k.track) * 2.0, 0.12, 1.6))
	_box(Vector3(0, 0.72, float(k.winch) - 0.10), Vector3(0.16, 0.70, 0.16))
	_animate(0.0)


func _box(at: Vector3, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position = at
	add_child(c)


## Where it is hitched, in its own space.
func coupler() -> Vector3:
	return Vector3(0, BALL, float(k.winch) - TONGUE)


func _weigh() -> void:
	mass = float(k.mass) + (boat.mass if boat != null else 0.0)
	var com := Vector3(0, 0.40, -0.30)
	if boat != null:
		com = com.lerp(boat.position + Vector3(0, float(boat.s.floor) * 0.8, 0.15), boat.mass / mass)
	com.z = minf(com.z, -0.10)
	center_of_mass = com
	var g := 9.8 * gravity_scale
	spring = mass * g / wheels.size() / (travel * 0.5)
	damping = 2.0 * 0.38 * sqrt(spring * mass / wheels.size())
	brake_force = mass * 6.0 if tug == null else 0.0


# ------------------------------------------------------------------ where it stands

## As it stands on its jack: the axle and the tongue on the ground, wherever that is.
func rest(w: Vector2, yaw: float) -> Transform3D:
	var f := Vector2(-sin(yaw), cos(yaw))
	var r := Vector2(f.y, -f.x)
	var reach_ := -coupler().z
	var at := _ground(w)
	var ahead := _ground(w + f * reach_)
	var t: float = k.track
	var roll := clampf((_ground(w + r * t) - _ground(w - r * t)) / (2.0 * t), -0.3, 0.3)
	var fwd := Vector3(f.x * reach_, clampf(ahead - at, -reach_ * 0.35, reach_ * 0.35), -f.y * reach_).normalized()
	var right := Vector3(r.x, roll, -r.y).normalized()
	var up := right.cross(fwd).normalized()
	return Transform3D(Basis(fwd.cross(up).normalized(), up, -fwd), streamer.to_scene(w, at + 0.01))


func _ground(w: Vector2) -> float:
	var g := streamer.surface_at(w, INF)
	return g[0] if not g.is_empty() else streamer.height_at(w)


func stand(w: Vector2, yaw: float) -> void:
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = rest(w, yaw)


func place(w: Vector2, yaw: float) -> void:
	stand(w, yaw)


func gap(p: Vector3) -> float:
	var q := to_local(p)
	if q.y < -1.6 or q.y > 2.2:
		return INF
	var wide := half
	var back: float = k.tail
	var front := coupler().z
	if boat != null:
		wide = maxf(wide, float(boat.s.wide) * 0.5)
		back = maxf(back, boat.position.z + boat.half)
	if q.z < float(k.winch):
		wide = 0.3
	return Vector2(maxf(absf(q.x) - wide, 0.0), maxf(maxf(front - q.z, q.z - back), 0.0)).length()


func offer() -> String:
	return title if boat == null else "%s on a trailer" % boat.title


func approach(who: Player) -> void:
	if trailers.menu != null:
		trailers.menu.open(self)
	elif who != null:
		pass


# ------------------------------------------------------------------ the hitch

## The ball of a vehicle near its coupler: [vehicle, how far], or [].
func ball_near() -> Array:
	var best := []
	var at := to_global(coupler())
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		if v.ball() == Vector3.INF or v.tow != null:
			continue
		var d := v.to_global(v.ball()).distance_to(at)
		if d < HITCH and (best.is_empty() or d < best[1]):
			best = [v, d]
	return best


## Why this one can't pull it, "" if it can.
func too_heavy(v: Vehicle) -> String:
	if v is ATV:
		return "" if kind == "small" else "The ATV only pulls small trailers."
	var c := v as Car
	if c == null:
		return "It has no ball to hitch it to."
	if c.roomy and c.state.open:
		return "Shut the back first."
	return "" if mass <= pulls(c) else "Too heavy for this one. It takes a pickup or something as big."


## Kilograms a car can pull.
static func pulls(c: Car) -> float:
	var form: String = CarCatalog.shape(c.state.kind).form
	return float(c.state.info().mass) * ([1.0, 1.9, 0.8][c.state.info()["class"]] * (1.35 if form == "pickup" else 1.0))


func hitch(v: Vehicle) -> void:
	touched = true
	_couple(v, true)
	tug_id = _name_of(v)
	if tug_id == "":
		return
	if v is Car:
		(v as Car).state.touched = true
	_noise("latch", coupler(), 0.0)


static func _name_of(v: Vehicle) -> String:
	return (v as Car).state.id if v is Car else "atv"


func _couple(v: Vehicle, move: bool) -> void:
	tug = v
	v.tow = self
	v.tree_exiting.connect(_uncouple)    # (cars farther away are only drawn; tug_id remembers it)
	if move:
		_align(v.to_global(v.ball()))
	_joint = PinJoint3D.new()
	_joint.top_level = true
	add_child(_joint)
	_joint.global_position = v.to_global(v.ball())
	_joint.exclude_nodes_from_collision = true
	_joint.node_a = _joint.get_path_to(v)
	_joint.node_b = _joint.get_path_to(self)
	add_collision_exception_with(v)
	if boat != null:
		boat.add_collision_exception_with(v)
	_jack.visible = false
	_weigh()
	linear_velocity = v.linear_velocity
	angular_velocity = Vector3.ZERO
	_quiet = 0.0
	_apart = 0.0
	freeze = v.freeze


## Puts the coupler on the ball and the wheels on the ground, turned as it is.
func _align(ball_: Vector3) -> void:
	var f := -global_basis.z
	f.y = 0.0
	f = f.normalized()
	var arm := -coupler().z
	var axle := ball_ - f * arm
	var w := streamer.to_world(axle)
	var here := rest(w, atan2(-f.x, -f.z))
	var up := here.basis.y
	# Its nose goes as high as the ball is.
	var fwd := (ball_ - up * BALL - here.origin).normalized()
	var right := fwd.cross(up).normalized()
	var b := Basis(right, right.cross(fwd).normalized(), -fwd)
	global_transform = Transform3D(b, ball_ - b * coupler())


func unhitch(why := "") -> void:
	var v := tug
	_uncouple()
	tug_id = ""
	touched = true
	_noise("latch", coupler(), 0.0)
	if why != "":
		said.emit(why)
	if v != null or why == "":
		stand(streamer.to_world(global_position), heading())
	_weigh()


func _uncouple() -> void:
	if is_instance_valid(_joint):
		_joint.queue_free()
	_joint = null
	if is_instance_valid(tug):
		tug.tow = null
		if tug.tree_exiting.is_connected(_uncouple):
			tug.tree_exiting.disconnect(_uncouple)
		remove_collision_exception_with(tug)
	tug = null
	freeze = true
	_jack.visible = true


## Finds the car again that pulled it, when that is more than a picture.
func _look_for_tug() -> void:
	var v: Vehicle = null
	if tug_id == "atv":
		for a: Node in get_tree().get_nodes_in_group("vehicles"):
			if a is ATV:
				v = a
	else:
		v = trailers.cars.live.get(tug_id) if trailers.cars != null else null
	if v == null or not v.is_inside_tree() or v.tow != null:
		return
	if v.to_global(v.ball()).distance_to(to_global(coupler())) > 1.0:
		tug_id = ""
		_jack.visible = true
		return
	_couple(v, true)


## Radians it stands turned against what pulls it, more than 0 with its tail to the right.
func bent() -> float:
	return angle_difference(tug.heading(), heading()) if tug != null else 0.0


# ------------------------------------------------------------------ every step

func _physics_process(delta: float) -> void:
	if streamer == null:
		return
	if not _slide.is_empty():
		_pull_along(delta)
	if tug_id != "" and tug == null:
		_quiet += delta
		if _quiet > 0.2:
			_quiet = 0.0
			_look_for_tug()
	if tug == null:
		_animate(delta)
		return
	# It sleeps and wakes with what pulls it.
	if tug.freeze and not tug._waiting:
		_quiet += delta
		if not freeze and linear_velocity.length() < 0.25 and _quiet > 0.5 or _quiet > 2.5:
			freeze = true
	elif freeze and not _waiting:
		freeze = false
		_quiet = 0.0
	else:
		_quiet = 0.0
	super(delta)
	if freeze:
		return
	var off := tug.to_global(tug.ball()).distance_to(to_global(coupler()))
	_apart = _apart + delta if off > 0.55 else 0.0
	if _apart > 0.25:
		unhitch("The trailer came off the hitch.")
		return
	# Like the bumper would, it stops before it folds up.
	var a := bent()
	if absf(a) > FOLD:
		var turn := (angular_velocity.y - tug.angular_velocity.y) * signf(a)
		if turn > -0.4:
			angular_velocity.y -= (turn + 0.4 * minf((absf(a) - FOLD) * 8.0, 1.0)) * signf(a)
			tug.apply_central_force(-tug.linear_velocity * tug.mass * 2.5)
	# Its tires keep it from swaying.
	angular_velocity -= global_basis.z * angular_velocity.dot(global_basis.z) * minf(delta * 1.5, 1.0)


func _assist(delta: float) -> void:
	if global_basis.y.y < 0.4 and linear_velocity.length() < 1.5:
		_stuck += delta
		if _stuck > 1.5:
			_stuck = 0.0
			unhitch("The trailer turned over and came off.")
	else:
		_stuck = 0.0


func _park(_delta: float) -> void:
	pass


## Water only holds it back.
func _update_water(w: Vector2, ground: float, delta: float) -> void:
	_water_timer -= delta
	if _water_timer <= 0.0:
		_water_timer = 0.2
		var wt := streamer.water_at(w)
		_water_level = -INF if wt.is_empty() else wt[0]
	water_depth = maxf(_water_level - maxf(global_position.y, ground), 0.0)
	if water_depth > 0.1:
		apply_central_force(-linear_velocity * mass * minf(water_depth, 1.0) * 0.7)


func _recenter(by: Vector3) -> void:
	super(by)
	if _joint != null:
		_joint.global_position -= by
	for e: String in ["from", "to"]:
		if _slide.has(e) and not _slide.on:
			_slide[e].origin -= by


func _pose(_delta: float) -> void:
	for n in _wheels.size():
		var wh := wheels[n]
		_wheels[n].transform = Transform3D(Basis(Vector3.UP, PI if n % 2 == 0 else 0.0) * Basis(Vector3.RIGHT, -wh.spin if n % 2 == 0 else wh.spin), wh.center)


func _noise(which: String, at: Vector3, db: float) -> void:
	if trailers.bullets != null:
		trailers.bullets.noise(which, to_global(at), db)


# ------------------------------------------------------------------ the boat on it

func takes(b: MotorBoat) -> bool:
	return b.s.trailer in k.takes


## Where a boat lies on it.
func bunk(b: MotorBoat) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, k.bed, float(k.winch) + 0.12 + b.half))


## Puts a boat on it that is already in the world, or was just made.
func carry(b: MotorBoat, there := true) -> void:
	boat = b
	b.trailer = self
	b.freeze = true
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.remove_from_group("vehicles")
	b.collision_layer = 0
	if b.get_parent() != self:
		if b.get_parent() == null:
			add_child(b)
		else:
			b.reparent(self)
	for c in b.get_children():
		if c is CollisionShape3D:
			c.disabled = true
	if there:
		b.transform = bunk(b)
		_settled()


## Its shapes are the trailer's as long as it lies there.
func _settled() -> void:
	boat.tilt_up()
	for c in boat.get_children():
		if c is CollisionShape3D:
			var copy := CollisionShape3D.new()
			copy.shape = c.shape
			copy.transform = bunk(boat) * c.transform
			add_child(copy)
			_copies.append(copy)
	_weigh()


func _let_go() -> MotorBoat:
	var b := boat
	boat = null
	for c in _copies:
		c.queue_free()
	_copies.clear()
	b.trailer = null
	_weigh()
	return b


func busy() -> bool:
	return not _slide.is_empty()


func _level(at: Vector3) -> float:
	var w := streamer.water_at(streamer.to_world(at))
	return -INF if w.is_empty() else streamer.to_scene(streamer.to_world(at), w[0]).y


func _bottom(at: Vector3) -> float:
	var w := streamer.to_world(at)
	return streamer.to_scene(w, streamer.height_at(w)).y


## Where the boat would float once it is off, or null.
func _afloat_at() -> Variant:
	var back := global_basis.z
	back.y = 0.0
	back = back.normalized()
	var tail := to_global(Vector3(0, 0, k.tail))
	if _level(tail) < _bottom(tail) + 0.30:
		return null
	var from := boat.global_position
	for f: float in [1.0, 0.8, 0.6, 0.45]:
		var at := from + back * boat.long * f
		var y := _level(at)
		if y == -INF or [0.0, 0.45, -0.3].any(func(e): return y - _bottom(at + back * boat.long * e) < float(boat.s.draft) + 0.10 or _level(at + back * boat.long * e) == -INF):
			continue
		at.y = y - float(boat.s.draft)
		return Transform3D(Basis(Vector3.UP, atan2(back.x, back.z)), at)
	return null


## Why the boat can't go into the water here, "" if it can.
func why_not_launch() -> String:
	if absf(linear_velocity.length()) > 1.0:
		return "Stop first."
	return "" if _afloat_at() != null else "Back it into the water first, until the trailer's end is well under."


func launch() -> void:
	var to: Variant = _afloat_at()
	if to == null:
		return
	touched = true
	var b := _let_go()
	var from := b.global_transform
	b.touched = true
	b.state.touched = true
	trailers.boats.adopt(b)
	b.global_transform = from
	b.trailer = self                 # (until it floats, nobody gets in)
	_slide = {"t": 0.0, "whole": 3.0, "from": from, "to": to, "on": false, "boat": b}
	_noise("rope", Vector3(0, 0.6, 0), -6.0)


## The boat that could be winched on now, or null.
func boat_near() -> MotorBoat:
	if boat != null or busy():
		return null
	var tail := to_global(Vector3(0, float(k.bed), k.tail))
	tail.y = maxf(tail.y, _level(tail))      # (it may be well under)
	var best: MotorBoat = null
	for b: MotorBoat in get_tree().get_nodes_in_group("motor_boats"):
		if b.trailer != null or not takes(b) or b.is_queued_for_deletion():
			continue
		var d := b.gap(tail)
		if d < WINCH and (best == null or d < best.gap(tail)):
			best = b
	return best


func why_not_load(b: MotorBoat) -> String:
	var tail := to_global(Vector3(0, 0, k.tail))
	if float(b.s.mass) > LIGHT and b.afloat > 0.3 and _level(tail) < _bottom(tail) + 0.12:
		return "It is too heavy to pull out of the water. Back the trailer in first."
	if absf(linear_velocity.length()) > 1.0 or absf(b.speed) > 1.5:
		return "Stop first."
	return ""


func winch(b: MotorBoat) -> void:
	touched = true
	b.stop_engine()
	if b.hauler != null:
		b.hauler.let_go()
	if b.rider is Player:
		(b.rider as Player).get_off()
	b.settle()
	b.state.touched = true
	trailers.boats.give(b)
	carry(b, false)
	_slide = {"t": 0.0, "whole": clampf(b.position.distance_to(bunk(b).origin) * 0.8, 2.0, 6.0), "from": b.transform, "to": bunk(b), "on": true, "boat": b}
	_noise("rope", Vector3(0, 0.6, 0), -6.0)


func _pull_along(delta: float) -> void:
	var b: MotorBoat = _slide.boat
	if not is_instance_valid(b):
		_slide = {}
		return
	_slide.t += delta / float(_slide.whole)
	var f := smoothstep(0.0, 1.0, float(_slide.t))
	var from: Transform3D = _slide.from
	var to: Transform3D = _slide.to
	var t := Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), minf(f * 1.6, 1.0))), from.origin.lerp(to.origin, f))
	if _slide.on:
		b.transform = t
	else:
		b.global_transform = t
	if float(_slide.t) < 1.0:
		return
	var on: bool = _slide.on
	_slide = {}
	if on:
		_settled()
		_noise("latch", Vector3(0, 0.8, k.winch), 0.0)
		said.emit("The boat is on the trailer.")
	else:
		b.trailer = null
		trailers.boats.set_afloat(b)
		said.emit("The boat is in the water.")


# ------------------------------------------------------------------ how it looks

static var _coat: ShaderMaterial
func _paint() -> ShaderMaterial:
	if _coat == null:
		_coat = ShaderMaterial.new()
		_coat.shader = preload("res://shaders/boat.gdshader")
		_coat.set_shader_parameter("detail_noise", streamer.assets.detail_noise)
		_coat.set_shader_parameter("draft", -1.0)
		_coat.set_shader_parameter("wear", 0.45)
	return _coat


static func _frame(kind_: String) -> ArrayMesh:
	var d: Dictionary = KINDS[kind_]
	var m := MotorBoatMaker.new()
	var steel := BoatMaker.ink(Color(0.46, 0.48, 0.49), BoatMaker.METAL) if kind_ != "medium" else BoatMaker.ink(Color(0.10, 0.10, 0.11), BoatMaker.PLAIN)
	var black := BoatMaker.ink(Color(0.08, 0.08, 0.085), BoatMaker.PLAIN)
	var felt := BoatMaker.ink(Color(0.20, 0.21, 0.23), BoatMaker.CLOTH)
	var red := BoatMaker.ink(Color(0.60, 0.05, 0.04), BoatMaker.PLAIN)
	var front: float = float(d.winch) - TONGUE
	var y := 0.37
	var x: float = float(d.track) - 0.20
	var tail: float = d.tail
	# The tongue, two rails and what goes across.
	m.box(Vector3(0, y, (front + 0.10 + float(d.winch) + 1.4) * 0.5), Vector3(0.09, 0.10, float(d.winch) + 1.4 - front - 0.10), steel)
	for e: float in [-1.0, 1.0]:
		m.tube([Vector3(e * 0.05, y, float(d.winch) + 0.1), Vector3(e * x, y, float(d.winch) + 1.5), Vector3(e * x, y, tail)], 0.045, steel, 4)
	for z: float in [float(d.winch) + 1.5, -0.9, 0.9, tail - 0.05]:
		m.box(Vector3(0, y, z), Vector3(x * 2.0, 0.07, 0.07), steel)
	# The coupler, its chain and the plug for the lights.
	m.box(Vector3(0, BALL, front), Vector3(0.10, 0.07, 0.20), black)
	m.box(Vector3(0, BALL - 0.05, front + 0.16), Vector3(0.08, 0.08, 0.20), steel)
	m.box(Vector3(0, BALL + 0.05, front + 0.03), Vector3(0.03, 0.05, 0.14), steel)
	# The post the bow comes to, with the winch.
	m.box(Vector3(0, 0.70, float(d.winch) - 0.10), Vector3(0.08, 0.66, 0.08), steel)
	m.tube([Vector3(-0.10, 0.92, float(d.winch) - 0.16), Vector3(0.10, 0.92, float(d.winch) - 0.16)], 0.07, black, 8)
	m.tube([Vector3(0.10, 0.92, float(d.winch) - 0.16), Vector3(0.17, 0.92, float(d.winch) - 0.16), Vector3(0.17, 1.08, float(d.winch) - 0.20)], 0.012, steel, 5)
	m.tube([Vector3(-0.07, 1.02, float(d.winch) + 0.02), Vector3(0.07, 1.02, float(d.winch) + 0.02)], 0.05, black, 8)
	# What the hull lies on.
	var apart := 0.93 if kind_ == "pontoon" else x * 0.62
	var up: float = float(d.bed) + (0.0 if kind_ == "pontoon" else 0.07)
	for e: float in [-1.0, 1.0]:
		if kind_ == "pontoon":
			for z: float in [-1.5, 0.0, 1.5]:
				m.box(Vector3(e * 0.66, 0.43, z), Vector3(0.72, 0.06, 0.07), steel)
		m.box(Vector3(e * apart, up - 0.03, (-1.7 + tail) * 0.5), Vector3(0.12, 0.06, tail + 1.7), felt)
		for z: float in [-1.3, tail - 0.25]:
			m.box(Vector3(e * apart, (y + up) * 0.5 - 0.02, z), Vector3(0.05, maxf(up - y, 0.05), 0.05), steel)
	# The axles, fenders and lights.
	for a in int(d.axles):
		var z := 0.0 if int(d.axles) == 1 else (a - 0.5) * 0.62
		m.tube([Vector3(-float(d.track), d.r, z), Vector3(d.track, d.r, z)], 0.035, black, 5)
	var r: float = d.r
	var span := 0.0 if int(d.axles) == 1 else 0.31
	if kind_ != "pontoon":
		for e: float in [-1.0, 1.0]:
			var arc := [Vector2(-r - 0.08 - span, r - 0.02), Vector2(-r * 0.70 - span, r * 1.75), Vector2(0.0, r * 2.12), Vector2(r * 0.70 + span, r * 1.75), Vector2(r + 0.08 + span, r - 0.02)]
			for q in arc.size() - 1:
				var a: Vector2 = arc[q]
				var b: Vector2 = arc[q + 1]
				m.face([Vector3(e * (float(d.track) - 0.11), a.y + 0.04, a.x), Vector3(e * (float(d.track) + 0.12), a.y + 0.04, a.x), Vector3(e * (float(d.track) + 0.12), b.y + 0.04, b.x), Vector3(e * (float(d.track) - 0.11), b.y + 0.04, b.x)],
					Vector3(0, 1, (a.x + b.x) * 0.5), black)
	for e: float in [-1.0, 1.0]:
		m.box(Vector3(e * (x if kind_ != "pontoon" else 0.95), y + 0.02, tail + 0.03), Vector3(0.18, 0.09, 0.05), red)
	m.box(Vector3(-x * 0.45, y, tail + 0.03), Vector3(0.30, 0.15, 0.012), BoatMaker.ink(Color(0.20, 0.33, 0.55), BoatMaker.PLAIN))
	return m.mesh()


## Its outside looks to the right.
static func _wheel(r: float) -> ArrayMesh:
	var m := MotorBoatMaker.new()
	var tire := BoatMaker.ink(Color(0.07, 0.07, 0.075), BoatMaker.PLAIN)
	var rim := BoatMaker.ink(Color(0.62, 0.62, 0.60), BoatMaker.PLAIN)
	var wide := r * 0.28
	var rows := []
	for e: Array in [[-wide, 0.62], [-wide, 0.94], [-wide * 0.7, 1.0], [wide * 0.7, 1.0], [wide, 0.94], [wide, 0.62]]:
		var row := []
		for q in 12:
			var a := q * TAU / 12.0
			row.append(Vector3(e[0], sin(a) * r * float(e[1]), cos(a) * r * float(e[1])))
		rows.append(row)
	for i in rows.size() - 1:
		for q in 12:
			var p := [rows[i][q], rows[i][(q + 1) % 12], rows[i + 1][(q + 1) % 12], rows[i + 1][q]]
			var mid: Vector3 = (p[0] + p[2]) * 0.5
			m.face(p, Vector3((float(i) - 2.0) * r * 0.6, mid.y, mid.z), tire)
	m.face(range(12).map(func(q): return Vector3(wide * 0.55, sin(q * TAU / 12.0) * r * 0.62, cos(q * TAU / 12.0) * r * 0.62)), Vector3.RIGHT, rim)
	m.face(range(12).map(func(q): return Vector3(-wide * 0.55, sin(q * TAU / 12.0) * r * 0.62, cos(q * TAU / 12.0) * r * 0.62)), Vector3.LEFT, tire)
	m.box(Vector3(wide * 0.6, 0, 0), Vector3(0.05, r * 0.36, r * 0.36), rim.darkened(0.3))
	for q in 5:
		var a := q * TAU / 5.0
		m.box(Vector3(wide * 0.56, sin(a) * r * 0.42, cos(a) * r * 0.42), Vector3(0.02, r * 0.14, r * 0.14), tire)
	return m.mesh()


static func _jack_wheel() -> ArrayMesh:
	var m := MotorBoatMaker.new()
	var steel := BoatMaker.ink(Color(0.46, 0.48, 0.49), BoatMaker.METAL)
	m.tube([Vector3(0, 0.10, 0), Vector3(0, 0.66, 0)], 0.028, steel, 6)
	m.tube([Vector3(-0.03, 0.08, 0), Vector3(0.03, 0.08, 0)], 0.08, BoatMaker.ink(Color(0.08, 0.08, 0.085), BoatMaker.PLAIN), 8)
	m.tube([Vector3(0, 0.66, 0), Vector3(0.10, 0.67, 0), Vector3(0.10, 0.76, 0)], 0.010, steel, 4)
	return m.mesh()
