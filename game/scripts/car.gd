class_name Car
extends Vehicle
## A car one can walk around, work on and drive. Cars (the manager) makes one of these out of a parked car when somebody
## comes near, and turns it back when they leave. What is true of it is in `state` (CarState); this is how it moves,
## sounds and shows.

const THIRST := 5.0                  ## cars use so many times the gas they really would, or one tank would do for good
const IDLE_GPH := 1.6                ## gallons an hour standing still
const LAMPS := 1.0 / 1500.0          ## of the battery, a second, with the engine off
const CHARGING := 1.0 / 240.0
const CRANK := 1.05                  ## seconds one try to start takes
const KILLS := 9.0                   ## m/s: a zombie hit faster than this dies, 20 mph
const BREAKS := 3.6                  ## and this breaks its legs
const STEEP := 0.34                  ## how steep a ramp is on level ground, radians
const STAIRS := 0.66                 ## steps to a door at the side
const CATCHES := 4.0                 ## how well a skid is caught, see _assist()
const RAMP := 0.90                   ## and how wide

signal said(what: String)
signal banged(dv: float)            ## speed it lost in one blow, m/s
signal broke(what: String)

var state: CarState
var cars: Cars
var bullets: Bullets
var running := false
var cranking := 0.0                  ## seconds until this try is over
var lights := false
var honking := false
var half := 0.9                      ## half as wide as it is
var long := 4.5
var high := 1.4
var rpm := 0.0
var gear := 1

var _show: MultiMesh
var _wheel_nodes: Array[MeshInstance3D] = []
var _steering: Node3D
var _steer_at := Transform3D.IDENTITY
var _pose_: DrivePose
var _first := true
var _lamp: SpotLight3D
var _motor: AudioStreamPlayer3D
var _tires: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _was := Vector3.ZERO             ## velocity after the last step
var _crash_wait := 0.0
var _shown := []
var _hit := {}                       ## zombie -> seconds until it can be hit again
var _turned := 0.0
var _r := 0.3
var _limp := 0.0
var _dirt_wait := 0.0
var _stuck_for := 0.0                ## seconds with spinning wheels and going nowhere
var _told := 0.0
var _tuned := 0.0                    ## seconds since its numbers were made to fit the wear
var _doors := {}                     ## what stands open: name -> {"nodes": [[node, how far it turns], ...], "at", "to", "axis", "roll"}
var roomy := false                   ## one can walk into its back
var hold := AABB()                   ## the room there and the shelf over the cab, see CarCatalog.hold()
var loft := AABB()
var _gate: CollisionShape3D          ## its door, while it is shut
var _ramp: StaticBody3D
var _slid := 0.0                     ## how far the ramp is out, 0 to 1
var _dome: OmniLight3D


func make(s: CarState, manager: Cars) -> void:
	state = s
	cars = manager
	var i := s.info()
	var sh := CarCatalog.shape(s.kind)
	title = s.title()
	long = sh.long
	half = float(sh.wide) * 0.5
	high = sh.high
	roomy = CarCatalog.walk_in(s.kind)
	hold = CarCatalog.hold(s.kind)
	loft = CarCatalog.loft(s.kind)
	_r = sh.r
	wheelbase = sh.base
	travel = 0.20 if float(sh.low) < 0.3 else 0.26
	rear_handbrake = true
	shows_player = true
	look_back = 1.6
	belted = true
	shelters = true
	hold_view = 0.8
	step_off = half + 0.55
	reach = 1.25
	max_steer = deg_to_rad(33 if long < 7.0 else 42)       # or a long truck would never get around a corner
	top_speed = float(i.top) * CarCatalog.MPH
	power = float(i.hp) * CarCatalog.HP * 0.82
	chase = Vector3(0, high * 0.80 + 0.25, long * 0.95 + 2.3)
	var hips := CarMaker.seat_of(s.kind, 0)
	seat = Vector3(hips.x, 0.0, hips.z)
	eye = Vector3(hips.x, minf(hips.y + 0.66, float(sh.get("head", high)) - 0.17), hips.z - 0.06)
	drive = s.drive()
	main_axle = 1 if "r" in CarCatalog.drives(s.kind) else 0
	bias = Traction.LIMITED if i["class"] == CarCatalog.SPORT and drive != "f" or sh.form in ["pickup", "truck"] or s.kind in CarCatalog.FLEET else Traction.OPEN
	for k in 4:
		var w := Wheel.new()
		w.radius = _r
		w.steers = k < 2
		w.driven = drive in ["a", "4"] or (drive == "f") == (k < 2)
		wheels.append(w)
	refresh()


## Everything that follows from the state of its parts: how it is sprung, holds the road, pulls and stops, and how it shows.
func refresh() -> void:
	_tune()
	if is_inside_tree():
		_look_right(true)


func _tune() -> void:
	_tuned = 0.0
	var i := state.info()
	var sh := CarCatalog.shape(state.kind)
	mass = float(i.mass) + state.weight_in() * CarCatalog.KG
	drive_force = mass * clampf(2.6 + float(i.hp) / float(i.mass) * 17.0, 3.4, 6.2) * state.power()
	power = float(i.hp) * CarCatalog.HP * 0.82 * state.power()
	brake_force = mass * 9.0
	corner_g = 0.0
	var g := 9.8 * gravity_scale
	var front := float(sh.axle) - long * 0.5
	var rear := front + float(sh.base)
	# Where its weight is: what stands in the bed or lies in the trunk presses on the rear wheels.
	var far := lerpf(rear, front, CarCatalog.front(state.kind)) * float(i.mass)
	var back := rear if hold.size.x <= 0.0 else hold.get_center().z
	far += back * (mass - float(i.mass))
	var share := clampf((rear - far / mass) / float(sh.base), 0.26, 0.70)
	center_of_mass = Vector3(0, lerpf(_r, float(sh.cowl), 0.36), lerpf(rear, front, share))
	for k in 4:
		var wh := wheels[k]
		var name_: String = CarState.WHEELS[k]
		var load := mass * g * (share if k < 2 else 1.0 - share) * 0.5
		var sag := travel * 0.5
		var good := state.ride(name_)
		wh.spring = load / sag
		wh.damping = 2.0 * lerpf(0.10, 0.42, good) * sqrt(wh.spring * load / g)
		wh.grip = state.grip(name_)
		corner_g += 7.6 * maxf(wh.grip, 1.0) * (0.80 + 0.20 * good) * 0.25
		wh.brake = state.brakes(name_)
		var tire: float = state.parts.get("tire_" + name_, -1.0)
		wh.radius = _r if tire > 0.0 else _r * (0.86 if tire == 0.0 else 0.62)
		wh.mount = Vector3((-1.0 if k % 2 == 0 else 1.0) * CarMaker.track_of(state.kind, k > 1), _r + travel - sag, front if k < 2 else rear)
		if wh.drop == 0.0:
			wh.drop = travel - sag
		if wh.under != "":
			_set_ground(wh)                      # another tire, or less of it


func _ready() -> void:
	super()
	add_to_group("vehicles")
	add_to_group("cars")
	collision_mask = 1 | FenceKit.OPEN_LAYER
	for shape: ConvexPolygonShape3D in shapes_of(state.kind):
		var cs := CollisionShape3D.new()
		cs.shape = shape
		add_child(cs)
	if roomy:
		_gate = CollisionShape3D.new()
		_gate.shape = gate_of(state.kind)
		add_child(_gate)
	add_child(tires_of(state.kind, state.id))
	var m := CarMaker.of(state.kind)
	_show = _one(m.near)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _show
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# Its shadow comes from the plain model: nothing on the body itself can flicker then.
	var shade := MultiMeshInstance3D.new()
	shade.multimesh = _one(m.shade)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shade)
	for k in 4:
		var w := MeshInstance3D.new()
		w.mesh = m.wheel
		w.material_override = cars.plain
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)
		_wheel_nodes.append(w)
		if k > 1 and CarCatalog.shape(state.kind).form == "truck":
			var twin := w.duplicate() as MeshInstance3D
			twin.position.x = -CarMaker.TWIN
			w.add_child(twin)
	_steer_at = CarMaker.wheel_of(state.kind)
	_steering = Node3D.new()
	add_child(_steering)
	var ring := MeshInstance3D.new()
	ring.mesh = CarMaker.piece(state.kind, [CarMaker.STEERING], _steer_at.origin)
	ring.material_override = cars.plain
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steering.add_child(ring)
	_steering.position = _steer_at.origin
	_look_right(true)
	_animate(0.0)
	if roomy and state.open:
		_open_back.call_deferred(true)       # once it stands where it belongs


## A mesh as one of many: only those have custom data.
static func _one(mesh: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_color(0, Color.WHITE)
	mm.set_instance_custom_data(0, Color(0, 0, 0, 0))
	return mm


## Hull of the body and of the cabin, for one kind; those with a room in the back are hollow there. Shared.
static var _shapes := {}
static func shapes_of(kind: String) -> Array:
	if not _shapes.has(kind) and CarCatalog.walk_in(kind):
		_shapes[kind] = _hollow(kind)
	if not _shapes.has(kind):
		var s := CarCatalog.shape(kind)
		var l: float = float(s.long) * 0.5
		var w: float = float(s.wide) * 0.5 - 0.03
		var low := float(s.low) + 0.07
		var body := ConvexPolygonShape3D.new()
		var p := PackedVector3Array()
		var top_front: float = s.nose
		var top_back := maxf(s.tail, 0.0)
		for side: float in [-1.0, 1.0]:
			p.append_array([Vector3(side * (w - 0.05), low, -l + float(s.axle) - 0.1), Vector3(side * (w - 0.05), low, l - 0.75), Vector3(side * (w - 0.08), low + 0.18, -l), Vector3(side * (w - 0.08), low + 0.18, l),
				Vector3(side * w, low + 0.25, -l + 0.4), Vector3(side * w, low + 0.25, l - 0.4), Vector3(side * (w - 0.10), top_front, -l + 0.05), Vector3(side * (w - 0.06), s.cowl, float(s.s_cowl) - l),
				Vector3(side * (w - 0.06), s.deck, float(s.s_glass) - l), Vector3(side * (w - 0.10), top_back, l - 0.03)])
		body.points = p
		var cabin := ConvexPolygonShape3D.new()
		p = PackedVector3Array()
		for side: float in [-1.0, 1.0]:
			p.append_array([Vector3(side * (w - 0.06), float(s.cowl) - 0.1, float(s.s_cowl) - l), Vector3(side * (w - 0.06), float(s.deck) - 0.1, float(s.s_glass) - l),
				Vector3(side * (w - 0.22), float(s.get("head", s.high)) - 0.02, float(s.s_roof) - l), Vector3(side * (w - 0.22), float(s.get("head", s.high)) - 0.02, float(s.s_back) - l)])
		cabin.points = p
		_shapes[kind] = [body, cabin]
		if s.form == "pickup":
			_shapes[kind] = [_front(s, w, low), cabin] + _bed_shapes(kind)
		if s.has("rig"):
			_shapes[kind] = [_front(s, w - 0.04, low), cabin, _slab(-w - 0.02, w + 0.02, float(s.rig.foot), s.high if kind != "fire_ladder" else float(s.rig.top) + 0.2, float(s.rig.from) - l, l - 0.02)]
	return _shapes[kind]


## The body of a pickup from the bumper to the end of the cab.
static func _front(s: Dictionary, w: float, low: float) -> ConvexPolygonShape3D:
	var l: float = float(s.long) * 0.5
	var p := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		p.append_array([Vector3(side * (w - 0.05), low, -l + float(s.axle) - 0.1), Vector3(side * (w - 0.05), low, float(s.s_glass) - l), Vector3(side * (w - 0.08), low + 0.18, -l),
			Vector3(side * w, low + 0.25, -l + 0.4), Vector3(side * w, low + 0.25, float(s.s_glass) - l), Vector3(side * (w - 0.10), s.nose, -l + 0.05),
			Vector3(side * (w - 0.06), s.cowl, float(s.s_cowl) - l), Vector3(side * (w - 0.06), s.deck, float(s.s_glass) - l)])
	var out := ConvexPolygonShape3D.new()
	out.points = p
	return out


## The bed of a pickup: a floor, walls, a tailgate and the boxes over the wheels, so that there is room in it.
static func _bed_shapes(kind: String) -> Array:
	var s := CarCatalog.shape(kind)
	var l: float = float(s.long) * 0.5
	var w: float = float(s.wide) * 0.5 - 0.03
	var room := CarCatalog.hold(kind)
	var f := room.position.y
	var from := float(s.s_glass) - l
	var low := float(s.low) + 0.07
	var rail := minf(s.deck, s.tail)
	var axle := float(s.axle) + float(s.base) - l
	var boxes := [AABB(Vector3(-w, low + 0.18, from), Vector3(w * 2.0, f - low - 0.18, l - from)), AABB(Vector3(-w + 0.05, low, from), Vector3(w * 2.0 - 0.1, 0.18, l - 0.75 - from)),
		AABB(Vector3(-w, f, room.end.z), Vector3(w * 2.0, rail - f, l - room.end.z))]
	for side: float in [-1.0, 1.0]:
		var inner := room.end.x
		boxes.append(AABB(Vector3(minf(side * inner, side * w), f, from), Vector3(w - inner, rail - f, l - from)))
		boxes.append(AABB(Vector3(minf(side * inner, side * (inner - 0.20)), f, axle - 0.42), Vector3(0.20, 0.20, 0.84)))
	return boxes.map(func(b: AABB) -> ConvexPolygonShape3D:
		var out := ConvexPolygonShape3D.new()
		var p := PackedVector3Array()
		for q in 8:
			p.append(b.get_endpoint(q))
		out.points = p
		return out)




static func _hull(points: Array) -> ConvexPolygonShape3D:
	var h := ConvexPolygonShape3D.new()
	h.points = PackedVector3Array(points)
	return h


static func _slab(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> ConvexPolygonShape3D:
	return _hull([Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1)])


## The door of the back.
static func gate_of(kind: String) -> Shape3D:
	var s := CarCatalog.shape(kind)
	var c: Dictionary = s.cargo
	var l := float(s.long) * 0.5
	if c.door == "side":
		var g: Rect2 = s.camper.gate
		return _slab(float(s.wide) * 0.5 - 0.06, float(s.wide) * 0.5, g.position.y, g.end.y, g.position.x - l, g.end.x - l)
	return _slab(-float(c.half), c.half, c.floor, c.lintel, float(c.to) - 0.04 - l, float(s.long) - 0.07 - l)


## Where one goes in and out of the back: the middle of its sill, its z axis points outside. At the end, or at the right side.
static func back_way(kind: String) -> Transform3D:
	var s := CarCatalog.shape(kind)
	if s.cargo.door == "side":
		var g: Rect2 = s.camper.gate
		return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(float(s.wide) * 0.5, g.position.y, g.get_center().x - float(s.long) * 0.5))
	return Transform3D(Basis.IDENTITY, Vector3(0, s.cargo.floor, float(s.long) * 0.5))


## A place of the world as seen from that door: x along the wall, z how far outside.
func from_door(p: Vector3) -> Vector3:
	return back_way(state.kind).affine_inverse() * to_local(p)


## Half as wide as the door is.
func door_half() -> float:
	var s := CarCatalog.shape(state.kind)
	return (s.camper.gate as Rect2).size.x * 0.5 if s.cargo.door == "side" else half


static func _hollow(kind: String) -> Array:
	var s := CarCatalog.shape(kind)
	var c: Dictionary = s.cargo
	var l := float(s.long) * 0.5
	var truck: bool = s.form == "truck"
	var w: float = float(s.get("cab_wide", s.wide)) * 0.5 - 0.03
	var low := float(s.low) + 0.07
	var head: float = s.head
	var end: float = float(s.cab) if truck else float(c.from) - 0.05
	var out := []
	# The front of it: body and cabin.
	var body := []
	var cabin := []
	for side: float in [-1.0, 1.0]:
		body.append_array([Vector3(side * (w - 0.05), low, -l + float(s.axle) - 0.1), Vector3(side * (w - 0.05), low, end - l), Vector3(side * (w - 0.08), low + 0.18, -l), Vector3(side * w, low + 0.25, -l + 0.4),
			Vector3(side * (w - 0.10), s.nose, -l + 0.05), Vector3(side * (w - 0.06), s.cowl, float(s.s_cowl) - l), Vector3(side * (w - 0.04), s.cowl, end - l)])
		cabin.append_array([Vector3(side * (w - 0.06), float(s.cowl) - 0.1, float(s.s_cowl) - l), Vector3(side * (w - 0.06), float(s.cowl) - 0.1, end - l),
			Vector3(side * (w - 0.12), head - 0.02, float(s.s_roof) - l), Vector3(side * (w - 0.12), head - 0.02, end - l)])
	out.append_array([_hull(body), _hull(cabin)])
	if s.has("camper"):
		return out + CarBumVee.walls(s)
	var x: float = c.half
	var wide := float(s.wide) * 0.5 - (0.0 if truck else 0.03)
	var z0 := float(c.from) - l
	var z1 := l - 0.03
	var f: float = c.floor
	var t: float = c.top
	var top: float = s.high
	var up: float = s.loft.floor if s.has("loft") else top
	out.append_array([_slab(-wide, wide, f - 0.13, f, z0 - 0.05, z1), _slab(-wide, -x, f - 0.13, top, z0 - 0.05, z1), _slab(x, wide, f - 0.13, top, z0 - 0.05, z1),
		_slab(-wide, wide, t, top, z0 - 0.05, z1), _slab(-x, x, c.lintel, t + 0.02, float(c.to) - l, z1), _slab(-wide, wide, f - 0.13, up, z0 - 0.06, z0)])
	if truck:
		out.append(_slab(-0.5, 0.5, f - 0.34, f - 0.12, end - l - 0.2, z1))
	else:
		out.append(_slab(-wide + 0.05, wide - 0.05, low, f - 0.10, z0 - 0.1, z1))
		# What is over the cabin of a van.
		var above := []
		for side: float in [-1.0, 1.0]:
			above.append_array([Vector3(side * (wide - 0.05), head - 0.05, float(s.s_roof) - l), Vector3(side * (wide - 0.05), head - 0.05, z0), Vector3(side * (wide - 0.08), top - 0.03, float(s.s_roof) + float(s.brow) - l), Vector3(side * (wide - 0.08), top - 0.03, z0)])
		out.append(_hull(above))
		if f < float(s.r) * 2.0 + 0.10:
			var well := CarMaker.well(kind)
			var at := float(s.axle) + float(s.base) - l
			for side: float in [-1.0, 1.0]:
				out.append(_slab(well.x if side > 0.0 else -x, x if side > 0.0 else -well.x, f, well.y, at - well.z, at + well.z))
	if s.has("loft"):
		var a := float(s.loft.from) - l
		var sole: float = s.loft.floor
		out.append_array([_slab(-wide, wide, sole - 0.06, sole, a - 0.06, z0), _slab(-wide, wide, sole - 0.06, top, a - 0.06, a), _slab(-wide, -x, sole, top, a, z0), _slab(x, wide, sole, top, a, z0), _slab(-wide, wide, t, top, a - 0.06, z0)])
	for e: Array in c.get("shelves", []):
		for h: float in e[4]:
			var x0 := float(e[0]) * (x - float(e[3]))
			out.append(_slab(minf(x0, float(e[0]) * x), maxf(x0, float(e[0]) * x), f + h - 0.03, f + h, float(e[1]) - l, float(e[2]) - l))
	return out


## The wheels, for bullets only: the body stands clear of the ground without them.
static func tires_of(kind: String, id: String) -> StaticBody3D:
	var s := CarCatalog.shape(kind)
	var body := StaticBody3D.new()
	body.name = "Tires"
	body.collision_layer = Cars.TIRES
	body.collision_mask = 0
	body.set_meta("car", id)
	var disc := CylinderShape3D.new()
	disc.radius = float(s.r) - 0.02
	disc.height = 0.24
	for k in 4:
		var cs := CollisionShape3D.new()
		cs.shape = disc
		cs.rotation.z = PI * 0.5
		cs.position = Vector3((CarMaker.track_of(kind, k > 1) + 0.005) * (-1.0 if k % 2 == 0 else 1.0), s.r, float(s.axle) - float(s.long) * 0.5 + (float(s.base) if k > 1 else 0.0))
		body.add_child(cs)
	return body


func ball() -> Vector3:
	return Vector3(0, 0.46, long * 0.5 + 0.10)


## From the side of the body, not from its middle.
func gap(p: Vector3) -> float:
	var q := to_local(p)
	if q.y < -1.6 or q.y > high + 0.6:
		return INF
	return Vector2(maxf(absf(q.x) - half, 0.0), maxf(absf(q.z) - long * 0.5, 0.0)).length()


func offer() -> String:
	return title


func approach(who: Player) -> void:
	if cars.menu != null:
		cars.menu.open(self)
	else:
		who.get_on(self)


func step_offs() -> Array:
	var z := seat.z
	return [Vector3(-step_off, 0, z), Vector3(step_off, 0, z), Vector3(-step_off, 0, z + 1.2), Vector3(step_off, 0, z + 1.2), Vector3(0, 0, long * 0.5 + 0.7), Vector3(0, 0, -long * 0.5 - 0.7)]


func mount_rider(who: Node3D) -> void:
	super(who)
	state.touched = true
	_was = linear_velocity
	if who is Player:
		add_collision_exception_with(who as Player)
	noise("door", -8.0)
	if state.open:
		open_back(false)
	shut_all()


func release_rider() -> void:
	if rider is Player:
		remove_collision_exception_with(rider as Player)
	super()
	honking = false
	cranking = 0.0
	# The key goes along, unless the engine is left running.
	if state.key_in and not running and cars.carry != null and cars.carry.take(CarLoot.key(state)):
		state.key_in = false
		state.key_at = "found"
	if is_instance_valid(_pose_):
		_pose_.queue_free()
	_pose_ = null
	noise("door", -8.0)


# ------------------------------------------------------------------ engine

## Can it be started? "" for yes.
func why_not() -> String:
	if not state.key_in and not state.wired:
		return "no key"
	if not state.has("battery") or state.charge < 0.04:
		return "battery"
	return ""


## The key is turned, or the wires are held together.
func start() -> void:
	if running or cranking > 0.0:
		return
	match why_not():
		"no key":
			said.emit("You have no key for this car. Hotwire it, or look for the key.")
			return
		"battery":
			bullets.noise("dry", to_global(_steer_at.origin), -6.0)
			said.emit("There is no battery in it." if not state.has("battery") else "Click. The battery is dead.")
			return
	state.touched = true
	state.charge = maxf(state.charge - CarState.START * float(CarState.DRAINS[state.made("battery")]), 0.0)
	cranking = CRANK
	_sound_on()
	_motor.stream = CarSound.get_sound("starter")
	_motor.pitch_scale = lerpf(0.72, 1.0, clampf(state.charge * 2.5, 0.0, 1.0))
	_motor.volume_db = -7.0
	_motor.play()


func _cranked() -> void:
	_motor.stop()
	if state.fuel <= 0.0:
		said.emit("It turns over but doesn't start. The tank is empty.")
	elif randf() < state.start_chance():
		_run(true)
	else:
		said.emit("It doesn't start. Try again." if state.start_chance() > 0.12 else "The engine is worn out. It hardly turns.")


func _run(on: bool) -> void:
	running = on
	rpm = 900.0 if on else 0.0
	if on:
		_sound_on()
		_motor.stream = CarSound.get_sound("engine%d" % int(state.info().cyl))
		_motor.play()
	elif _motor != null:
		_motor.stop()
	_look_right(true)


func stop_engine() -> void:
	if running:
		_run(false)
		noise("dry", -14.0)


func toggle_engine() -> void:
	if running:
		stop_engine()
	else:
		start()


## As toggle_engine(), with the key if somebody carries it.
func toggle_engine_with(carry: Carry) -> void:
	if not running and not state.key_in and carry.key_for(state.id):
		for it: Dictionary in carry.every():
			if it.id == "car_key" and it.car == state.id:
				carry.take_out(it)
				break
		state.key_in = true
	toggle_engine()


func toggle_lights() -> void:
	lights = not lights
	bullets.noise("lamp", global_position + Vector3.UP, -10.0)
	if lights and (not state.has("battery") or state.charge <= 0.0) and not running:
		said.emit("The lights stay dark. The battery is dead.")
	state.touched = true
	_look_right(true)


## Do the lights really burn?
func shining() -> bool:
	return lights and state.has("battery") and (state.charge > 0.0 or running)


func _sound_on() -> void:
	if _motor != null:
		return
	_motor = _speaker(-long * 0.32, 7.0)
	_tires = _speaker(0.0, 6.0)
	_tires.stream = CarSound.get_sound("screech")
	_horn = _speaker(-long * 0.4, 16.0)
	_horn.stream = CarSound.get_sound("horn")


func _speaker(z: float, size: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.unit_size = size
	a.max_distance = 260.0
	a.position = Vector3(0, 0.6, z)
	add_child(a)
	return a


func noise(which: String, db: float, at := Vector3(0, 0.8, 0)) -> void:
	if not is_inside_tree():
		return
	if which in ["door", "crash"]:
		var s := AudioStreamPlayer3D.new()
		s.stream = CarSound.get_sound(which)
		s.volume_db = db
		s.unit_size = 10.0
		s.finished.connect(s.queue_free)
		s.position = at
		add_child(s)
		s.play()
	else:
		bullets.noise(which, to_global(at), db)


# ------------------------------------------------------------------ every step

func _physics_process(delta: float) -> void:
	if streamer == null:
		return
	if cranking > 0.0:
		cranking -= delta
		if cranking <= 0.0:
			_cranked()
	if freeze and rider == null and not _waiting:
		if running or lights:
			_burn(delta)
			_hum(delta)
			_look_right()
		_swing(delta)
		return
	_feel_crash(delta)
	super(delta)
	_was = linear_velocity
	if freeze:
		_was = Vector3.ZERO
	_burn(delta)
	_hum(delta)
	_run_over(delta)
	_swing(delta)


func _drive(delta: float) -> void:
	if not running:
		gas = 0.0
	reverse_speed = 0.0 if not running else 7.0 if tow == null else 3.6
	# An engine in a bad way misses now and then.
	if running and state.good("engine") < 30.0:
		_limp -= delta
		if _limp < 0.0:
			_limp = randf_range(0.3, 2.6)
		if _limp < 0.22:
			gas = 0.0
	if tow != null and rider != null and (speed < -0.15 or brake > 0.05 and speed < 0.3):
		_back_up()
	super(delta)
	if on_ground > 0:
		var v := linear_velocity.slide(global_basis.y)
		var drag := 0.0
		for k in 4:
			if wheels[k].radius < _r - 0.001:
				drag += 0.55                         # on the rim
		apply_central_force(-v.normalized() * drag * mass)
	_kick_up(delta)


func _look_under(wh: Wheel, _s: Array, top: Vector3, body: Object) -> void:
	_feel_ground(wh, top, body)


func _grip(wh: Wheel) -> float:
	var out := state.grip(CarState.WHEELS[wheels.find(wh)], wh.under)
	return out * 0.8 if water_depth > 0.05 and wh.firm else out       # (a wet boat ramp)


func _rough() -> float:
	return state.info().rough


## Backing up with a trailer: the stick says where its tail goes, and the car steers so that it does.
func _back_up() -> void:
	var want := clampf(steer_input, -1.0, 1.0) * 0.55
	var off := angle_difference(want, (tow as Trailer).bent() * -1.0)
	var rate := angular_velocity.y - tow.angular_velocity.y         # (turns `off` the same way)
	steer_input = clampf(off * 2.6 + rate * 0.9 + want * 0.25, -1.0, 1.0)


func _assist(delta: float) -> void:
	var b := global_transform.basis
	# Keeps a tall van on its wheels in a sharp turn, and the nose level over a crest.
	apply_torque(-b.z * angular_velocity.dot(b.z) * mass * 0.7)
	if on_ground == 0:
		apply_torque(-angular_velocity * mass * 0.5)
	elif rider != null and absf(speed) > 2.0:
		# Whoever drives feels the tail step out and catches some of it: it doesn't turn much faster than it is steered.
		var turn := angular_velocity.dot(b.y)
		var asked := speed * tan(_steer) / wheelbase
		var free := 0.02 + 0.12 * absf(steer_input)
		var wild := turn - clampf(turn, minf(asked, 0.0) - free, maxf(asked, 0.0) + free)
		apply_torque(-b.y * wild * mass * wheelbase * CATCHES)
	_get_up(delta)


## Cars don't float: they drive along the bottom as long as the engine gets air.
func _update_water(w: Vector2, ground: float, delta: float) -> void:
	_water_timer -= delta
	if _water_timer <= 0.0:
		_water_timer = 0.2
		var wt := streamer.water_at(w)
		_water_level = -INF if wt.is_empty() else wt[0]
	water_depth = maxf(_water_level - maxf(global_position.y, ground), 0.0)
	if water_depth <= 0.12:
		return
	var wet := minf(water_depth, 1.2)
	apply_central_force(-linear_velocity * mass * wet * 1.5)
	apply_torque(-angular_velocity * mass * wet)
	apply_central_force(Vector3.UP * mass * 9.8 * clampf(water_depth / high, 0.0, 1.0) * 0.55)
	if running and water_depth > float(CarCatalog.shape(state.kind).nose) * 0.82:
		_run(false)
		state.hurt("engine", randf_range(8.0, 20.0))
		said.emit("Water got into the engine.")
	if rider is Player and water_depth > high * 0.95:
		(rider as Player).get_off()


## Gas and battery.
func _burn(delta: float) -> void:
	if running:
		var miles := absf(speed) * delta / 1609.34
		var hard := (0.6 + 0.9 * absf(gas)) * (1.0 + 0.7 * tow.mass / mass if tow != null else 1.0)
		state.fuel -= (miles / float(state.info().mpg) * hard + IDLE_GPH / 3600.0 * delta / THIRST) * THIRST * lerpf(1.35, 1.0, clampf(state.good("engine") / 70.0, 0.0, 1.0))
		if state.has("battery"):
			state.charge = minf(state.charge + CHARGING * delta * clampf(state.good("battery") / 40.0, 0.1, 1.0), 1.0)
		_wear(delta)
		if not (state.has("battery") and state.has("gas_tank")):
			state.fuel = minf(state.fuel, 0.0) if not state.has("gas_tank") else state.fuel
		if state.fuel <= 0.0:
			state.fuel = 0.0
			_run(false)
			said.emit("Out of gas.")
	elif lights and state.charge > 0.0:
		state.charge = maxf(state.charge - LAMPS * float(CarState.DRAINS[state.made("battery")]) * delta, 0.0)
	# A holed tank drips.
	if state.fuel > 0.0 and state.good("gas_tank") < 15.0:
		state.fuel = maxf(state.fuel - delta * 0.004, 0.0)
		state.touched = true


## Use wears a car: the tires on the road, the brakes when it stops, the rest slowly.
func _wear(delta: float) -> void:
	var meters := absf(speed) * delta
	for k in 4:
		var w: String = CarState.WHEELS[k]
		var slid := absf(wheels[k].over) * delta if wheels[k].over != 0.0 else meters * wheels[k].slip
		if state.wear("tire_" + w, meters * float(CarState.WEAR_ROLL.tire) + CarState.WEAR_SLIDE * slid * (1.0 if wheels[k].firm else 0.12)):
			_flat()
		if brake > 0.05 and speed > 0.8:
			state.wear("brake_" + w, meters * CarState.WEAR_BRAKE * brake)
		state.wear("susp_" + w, meters * float(CarState.WEAR_ROLL.susp) * (1.0 if on_road else 3.0))
	for p: String in CarState.WEAR_RUN:
		state.wear(p, delta * float(CarState.WEAR_RUN[p]) * (0.5 + gas if p == "engine" else 1.0))
	_tuned += delta
	if _tuned > 4.0:
		_tune()


func _flat() -> void:
	noise("shot", -16.0, Vector3(0, 0.3, 0))
	said.emit("A tire burst.")
	broke.emit("flat")
	refresh()


## Revs and tire noise.
func _hum(delta: float) -> void:
	if _motor == null:
		return
	if running:
		var v := absf(speed) + spinning * 0.6
		var spin := v / (TAU * _r) * 60.0
		var ratios := [12.5, 7.4, 4.9, 3.5, 2.8] if top_speed > 40.0 else [15.0, 9.0, 6.0, 4.4, 3.6]
		if spin * float(ratios[gear - 1]) > 2500.0 + 2300.0 * gas and gear < 5:
			gear += 1
		elif gear > 1 and spin * float(ratios[gear - 1]) < 1150.0 + 900.0 * gas:
			gear -= 1
		var want := maxf(spin * float(ratios[gear - 1]), 820.0 + 900.0 * gas * clampf(1.0 - v / 4.0, 0.0, 1.0))
		if on_ground == 0:
			want += 1800.0 * gas
		rpm = lerpf(rpm, want, 1.0 - exp(-delta * 7.0))
		_motor.pitch_scale = clampf(rpm / CarSound.IDLE, 0.45, 4.0)
		var loud := state.loud()
		var inside := -5.0 if rider != null and _first else 0.0
		_motor.volume_db = lerpf(-17.0, -7.0, clampf(gas * 0.7 + rpm / 9000.0, 0.0, 1.0)) + loud * 9.0 + inside
		if not _motor.playing:
			_motor.play()
	var slip := 0.0
	var firm := true
	for wh in wheels:
		if wh.grounded and wh.slip > slip and (absf(speed) > 3.0 or absf(wh.over) > 1.0):
			slip = wh.slip
			firm = wh.firm
	_tires.volume_db = lerpf(_tires.volume_db, (-12.0 if firm else -15.0) if slip > 0.12 else -60.0, 1.0 - exp(-delta * 12.0))
	var sound := CarSound.get_sound("screech" if firm else "scrabble")
	if slip > 0.12 and _tires.stream != sound:
		_tires.stream = sound
	if slip > 0.12 and not _tires.playing:
		_tires.play(randf())
	elif _tires.volume_db < -50.0 and _tires.playing:
		_tires.stop()
	if honking and (state.charge > 0.0 or running) and state.has("battery"):
		if not _horn.playing:
			_horn.play()
	elif _horn.playing:
		_horn.stop()


# ------------------------------------------------------------------ hitting things

## Speed lost in one step that neither brakes nor springs can take.
func _feel_crash(delta: float) -> void:
	_crash_wait -= delta
	var dv := linear_velocity - _was
	var flat := Vector3(dv.x, 0, dv.z)
	if dv.y > 6.5 and _was.y < -6.0:
		for w: String in CarState.WHEELS:
			state.bang("susp_" + w, (dv.y - 5.0) * randf_range(3.0, 7.0))
		noise("crash", -8.0, Vector3(0, 0.2, 0))
		banged.emit(dv.y)
		refresh()
	if flat.length() < 1.8 or _crash_wait > 0.0:
		return
	_crash_wait = 0.12
	take_blow(flat)


## dv: how its speed changed, m/s, in the world.
func take_blow(dv: Vector3) -> void:
	var d := global_basis.inverse() * dv
	var side := (0 if d.z > 0.0 else 1) if absf(d.z) * half >= absf(d.x) * long * 0.35 else (2 if d.x > 0.0 else 3)
	var hard := dv.length()
	var out := state.crash(side, hard)
	var at: Vector3 = [Vector3(0, 0.7, -long * 0.5), Vector3(0, 0.7, long * 0.5), Vector3(-half, 0.7, 0), Vector3(half, 0.7, 0)][side]
	noise("crash", clampf(-16.0 + hard * 1.4, -16.0, 3.0), at)
	if "glass" in out or "lamp" in out:
		bullets.noise("glass" if "glass" in out else "bits", to_global(at), -2.0)
		bullets.puff(to_global(at) + Vector3.UP * 0.3, -dv.normalized() + Vector3.UP, Color(0.75, 0.82, 0.85), 18, 3.5)
	if "flat" in out:
		_flat()
	if running and (state.good("engine") <= 0.0 or hard > 11.0 and randf() < 0.6):
		_run(false)
		said.emit("The engine died." if state.good("engine") > 0.0 else "The engine is wrecked.")
	for w in out:
		broke.emit(w)
	refresh()
	banged.emit(hard)


## Wheels that spin throw up what they stand on, and whoever sits there and gets nowhere is told why.
func _kick_up(delta: float) -> void:
	_dirt_wait -= delta
	var worst: Wheel = null
	for wh in wheels:
		if wh.grounded and wh.driven and absf(wh.over) > 2.0 and (worst == null or absf(wh.over) > absf(worst.over)):
			worst = wh
	if worst != null and _dirt_wait <= 0.0 and bullets != null:
		_dirt_wait = 0.11
		var back := global_basis.z * signf(worst.over)
		bullets.puff(worst.at + Vector3.UP * 0.06, (back + Vector3.UP * (0.5 if worst.firm else 0.8)).normalized(), Traction.COLORS[Traction.kind(worst.under)] if worst.under != "sand" else Traction.SAND,
			5 if worst.firm else 9, 1.5 + absf(worst.over) * (0.10 if worst.firm else 0.45))
	_stuck_for = _stuck_for + delta if worst != null and rider != null and absf(speed) < 0.8 and gas + brake > 0.4 else 0.0
	_told -= delta
	if _stuck_for > 1.6 and _told < 0.0:
		_told = 15.0
		said.emit(stuck_says(worst))


## Why it doesn't move.
func stuck_says(wh: Wheel) -> String:
	var name_: String = "tire_" + String(CarState.WHEELS[wheels.find(wh)])
	var out := "The %s spin%s." % [{"f": "front wheels", "r": "rear wheels"}.get(drive, "wheels"), "" if wh.firm else " in the " + String(Traction.CALLED.get(wh.under, wh.under))]
	if not state.has(name_):
		return out + " There is no tire on one of them."
	if state.good(name_) <= 0.0:
		return out + " One tire is flat."
	if state.good(name_) < 25.0:
		return out + " The tires are nearly bald."
	return out + (" Try less gas." if drive in ["a", "4"] else " Try less gas, or back out.")


func _run_over(delta: float) -> void:
	for z: Variant in _hit.keys():
		_hit[z] -= delta
		if _hit[z] <= 0.0 or not is_instance_valid(z):
			_hit.erase(z)
	var v := linear_velocity.length()
	if v < 1.2:
		return
	for z: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		if absf(z.global_position.x - global_position.x) > 6.0 or absf(z.global_position.z - global_position.z) > 6.0 or _hit.has(z):
			continue
		var p := to_local(z.global_position)
		if absf(p.x) > half + 0.22 or absf(p.z) > long * 0.5 + 0.28 or p.y < -1.2 or p.y > high:
			continue
		_hit[z] = 0.7
		_strike(z, p, v)


func _strike(z: ZombieShow, p: Vector3, v: float) -> void:
	state.touched = true
	var at := z.global_position + Vector3.UP * (0.25 if z.low() else 0.8)
	if z.low():
		# Over it: a bump, and that was that.
		apply_impulse(Vector3.UP * mass * 0.5, to_global(Vector3(p.x, 0, p.z)) - global_position)
		linear_velocity *= 0.97
		if not z.dead and v > 2.0:
			z.injuries.hurt("brain", 500.0)
			z.react(true)
		bullets.noise("flesh", at, 0.0)
		return
	var amount := clampf(v / KILLS, 0.0, 3.0)
	if v >= KILLS:
		z.injuries.hurt("brain", 500.0)
		z.react(true)
	elif v >= BREAKS:
		for side: String in ["l", "r"]:
			z.injuries.hurt("knee_" + side, 400.0)
			z.injuries.hurt("hip_" + side, 160.0 * amount)
		z.injuries.hurt("brain", 40.0 * amount)
		z.react(true)
	else:
		z.react(false)
		if z.mind != null and v > 2.0:
			z.fall(linear_velocity, linear_velocity.dot(-z.global_basis.z) > 0.0)
	bullets.puff(at, -global_basis.z + Vector3.UP * 0.4, Color(0.30, 0.02, 0.02), 10 + int(12 * amount), 1.5 + v * 0.3)
	bullets.noise("flesh", at, 2.0)
	noise("crash", clampf(-24.0 + v, -24.0, -8.0), Vector3(p.x, 0.7, p.z))
	cars.throw(z, linear_velocity * 0.85 + global_basis.x * signf(p.x) * v * 0.25)
	# It costs speed, and the car.
	linear_velocity *= 1.0 - clampf(85.0 / mass * 1.6, 0.02, 0.25)
	_was = linear_velocity
	state.blood = minf(state.blood + 0.05 + 0.03 * amount, 1.0)
	var ahead := p.z < 0.0
	if v > 3.0:
		state.bang("hood" if ahead else "trunk", v * randf_range(0.12, 0.42))
		if randf() < 0.05 * v * 0.3:
			state.bang(["head_l", "head_r"][randi() % 2] if ahead else ["tail_l", "tail_r"][randi() % 2], v * 4.0)
		if ahead and state.good("hood") <= 0.0:
			state.bang("engine", v * randf_range(0.1, 0.35))
		if randf() < v * 0.006:
			for w in state.bang("windshield", v * 3.0):
				bullets.noise("glass", at, -2.0)
		state.dents[0 if ahead else 1] = minf(state.dents[0 if ahead else 1] + v * 0.008, 3.0)
	_look_right(true)


# ------------------------------------------------------------------ how it shows

func _look_right(all := false) -> void:
	if _show == null:
		return
	var s := state.shows(shining(), running and brake > 0.05 and speed > 0.3 and rider != null, true)
	if all or s != _shown:
		_shown = s
		var gone := s[1] as Color
		for d: String in _doors:                 # drawn apart
			var n := CarState.MODEL.find(d)
			if n < 10:
				gone.r = float(int(gone.r) | 1 << n)
				if d.begins_with("door_"):
					var g := CarState.MODEL.find("win_" + d.right(2))
					if g < 10:
						gone.r = float(int(gone.r) | 1 << g)
					else:
						gone.g = float(int(gone.g) | 1 << (g - 10))
				elif d == "trunk" and CarCatalog.shape(state.kind).form != "sedan":
					gone.r = float(int(gone.r) | 1 << 7)
		_show.set_instance_color(0, s[0])
		_show.set_instance_custom_data(0, gone)
	var burn := shining() and (state.has("head_l") or state.has("head_r"))
	if burn and _lamp == null:
		_lamp = SpotLight3D.new()
		_lamp.light_color = Color(1.0, 0.94, 0.80)
		_lamp.light_specular = 0.0
		_lamp.spot_range = 48.0
		_lamp.spot_angle = 36.0
		_lamp.spot_attenuation = 0.8
		_lamp.position = Vector3(0, float(CarCatalog.shape(state.kind).nose) - 0.05, -long * 0.5 - 0.10)
		_lamp.rotation.x = deg_to_rad(-5.0)
		add_child(_lamp)
	if _lamp != null:
		_lamp.visible = burn
		_lamp.light_energy = 6.0 * state.shine()
		_lamp.spot_range = 48.0 * sqrt(clampf(state.shine() * (1.0 if state.has("head_l") and state.has("head_r") else 2.0), 0.3, 2.0))
		_lamp.position.x = 0.0 if state.has("head_l") and state.has("head_r") else (-half * 0.7 if state.has("head_l") else half * 0.7)
	if roomy and shining() != (_dome != null and _dome.visible):
		if _dome == null:
			_dome = OmniLight3D.new()
			_dome.light_color = Color(1.0, 0.95, 0.84)
			_dome.light_specular = 0.0
			_dome.omni_range = hold.size.z * 0.5 + 1.6
			_dome.omni_attenuation = 0.9
			_dome.light_energy = 1.5
			_dome.position = hold.get_center() + Vector3.UP * (hold.size.y * 0.5 - 0.12)
			add_child(_dome)
		_dome.visible = shining()


func _pose(delta: float) -> void:
	for k in _wheel_nodes.size():
		var wh := wheels[k]
		var left := k % 2 == 0
		var there := state.has("tire_" + String(CarState.WHEELS[k]))
		_wheel_nodes[k].visible = there
		if there:
			# The model of the wheel looks to the right.
			var b := Basis(Vector3.UP, wh.steer + (PI if left else 0.0)) * Basis(Vector3.RIGHT, -wh.spin if left else wh.spin)
			var squash := Vector3(1.12, 0.86, 1.0) if wh.radius < _r - 0.001 else Vector3.ONE
			_wheel_nodes[k].transform = Transform3D(Basis.from_scale(squash) * b, wh.center)
	_turned = lerpf(_turned, _steer * 9.0, 1.0 - exp(-delta * 14.0) if delta > 0.0 else 1.0)
	_steering.basis = Basis(_steer_at.basis.z, _turned)
	_look_right()


func set_first_person(on: bool) -> void:
	_first = on


func pose_player(who: Player) -> void:
	if not is_instance_valid(_pose_) or _pose_.get_skeleton() != who.body.skeleton:
		if is_instance_valid(_pose_):
			_pose_.queue_free()
		_pose_ = DrivePose.new()
		who.body.skeleton.add_child(_pose_)
	_pose_.on = true
	_pose_.node = self
	_pose_.weight = 1.0
	_pose_.mode = RowPose.SIT
	_pose_.headless = _first
	var tall := who.body.tall()
	var hips := CarMaker.seat_of(state.kind, 0)
	who.body.play("idle", 0.2)
	who.body.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(hips.x, hips.y + 0.08 - 0.942 * tall, hips.z + 0.02))
	_pose_.lean = -0.16
	_pose_.twist = 0.0
	_pose_.knees = 0.12
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var press := (gas if k == 1 else brake) * 0.05
		_pose_.feet[k] = Vector3(hips.x + side * 0.11, float(CarCatalog.shape(state.kind).low) + 0.13, hips.z - minf(0.80 * tall * 0.62, 0.86) - press)
	# Ten and two; hand over hand looks better than wrists turned all the way.
	var turn := clampf(_turned, -1.1, 1.1)
	for k in 2:
		var a := (PI - 0.35 if k == 0 else 0.35) + turn
		_pose_.rim[k] = _steer_at * Vector3(cos(a) * 0.185, sin(a) * 0.185, 0.0)
	_pose_.wheel = _steer_at


# ------------------------------------------------------------------ doors, hood and trunk that stand open

## Opens or shuts the hood, the trunk or a door, to see and to work.
func swing(part: String, open: bool) -> void:
	if not state.has(part):
		_drop_leaf(part)
		return
	if not open:
		if _doors.has(part):
			_doors[part].to = 0.0
		return
	if _doors.has(part):
		_doors[part].to = 1.0
		return
	var s := CarCatalog.shape(state.kind)
	var l := long * 0.5
	var hinge := Vector3.ZERO
	var axis := Vector3.RIGHT
	var wide := 1.0
	var which := [CarState.MODEL.find(part) + 1]
	match part:
		"hood":
			hinge = Vector3(0, float(s.cowl), float(s.s_cowl) - 0.1 - l)
			wide = 1.0
		"trunk":
			if roomy:
				hinge = Vector3(0, s.cargo.lintel, l - 0.08)
			elif s.has("rig"):
				hinge = Vector3(0, minf(float(s.rig.top) - 0.15, float(s.rig.foot) + 1.30), l - 0.08)
			elif s.form == "sedan":
				hinge = Vector3(0, float(s.deck), float(s.s_glass) + 0.05 - l)
				wide = -1.15
			elif s.form == "pickup":
				hinge = Vector3(0, float(s.low) + 0.22, l - 0.03)
				wide = 1.55
			else:
				hinge = Vector3(0, float(s.high) - 0.05, float(s.s_back) - l)
				wide = -1.25
				which.append(CarMaker.BACK_GLASS)
		_:
			var k := 0 if part[-2] == "f" else 1
			var side := -1.0 if part[-1] == "l" else 1.0
			hinge = Vector3(side * half, 0.6, float(s.s_door[k]) - l)
			axis = Vector3.UP
			wide = 1.05 * side
			which.append(CarState.MODEL.find("win_" + part.right(2)) + 1)
	for w: int in which.duplicate():
		if not state.has(CarState.MODEL[w - 1]):
			which.erase(w)
	if which.is_empty():
		return
	var nodes := []
	if roomy and part == "trunk" and s.cargo.door == "side":
		var g: Rect2 = s.camper.gate
		nodes.append([_leaf(which, Vector3(half, g.position.y, g.position.x - l)), 1.75])
		axis = Vector3.UP
	elif roomy and part == "trunk" and s.cargo.door == "barn":
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * (float(s.cargo.half) - 0.05), 0.6, l - 0.05)
			nodes.append([_leaf(which, at, side), 1.9 * side])
		axis = Vector3.UP
	else:
		nodes.append([_leaf(which, hinge), wide])
	_doors[part] = {"nodes": nodes, "at": 0.0, "to": 1.0, "axis": axis, "roll": part == "trunk" and (s.has("rig") or roomy and s.cargo.door == "roll")}
	_look_right(true)


## A part of the model on its own, that turns about a place on the car.
func _leaf(which: Array, hinge: Vector3, side := 0.0) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = CarMaker.piece(state.kind, which, hinge, side)
	mm.mesh.surface_set_material(0, cars.solid)
	if mm.mesh.get_surface_count() > 1:
		mm.mesh.surface_set_material(1, cars.glass)
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var look := state.shows()
	mm.set_instance_color(0, look[0])
	mm.set_instance_custom_data(0, Color(0, 0, (look[1] as Color).b, 0))
	node.multimesh = mm
	node.position = hinge
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _swing(delta: float) -> void:
	for part: String in _doors.keys():
		var d: Dictionary = _doors[part]
		if d.at != d.to:
			d.at = move_toward(d.at, d.to, delta * (1.6 if d.roll else 2.6))
			var f := smoothstep(0.0, 1.0, float(d.at))
			for e: Array in d.nodes:
				# (A door that rolls up becomes ever shorter.)
				(e[0] as Node3D).basis = Basis.from_scale(Vector3(1.0, lerpf(1.0, 0.03, f), 1.0)) if d.roll else Basis(d.axis, f * float(e[1]))
		if d.at == 0.0 and d.to == 0.0:
			_drop_leaf(part)
			noise("door", -10.0)
	if _ramp != null:
		_slide(delta)


func _drop_leaf(part: String) -> void:
	if _doors.has(part):
		for e: Array in _doors[part].nodes:
			(e[0] as Node).queue_free()
		_doors.erase(part)
	_look_right(true)


func shut_all() -> void:
	for part: String in _doors:
		if part != "trunk" or not (roomy and state.open):
			_doors[part].to = 0.0


# ------------------------------------------------------------------ the room in the back

## Is this place (of the world) in there?
func aboard(p: Vector3) -> bool:
	return roomy and (hold.grow(0.04).has_point(to_local(p)) or loft.size.x > 0.0 and loft.grow(0.04).has_point(to_local(p)))


## How far a place is from its outside, in meters.
func beside(p: Vector3) -> float:
	var at := to_local(p)
	return Vector2(maxf(absf(at.x) - half, 0.0), maxf(absf(at.z) - long * 0.5, 0.0)).length()


## Is there a door from the seats to the back? Not in trucks, where that is a box of its own.
func has_hatch() -> bool:
	return roomy and CarCatalog.shape(state.kind).form != "truck"


## A place in there where somebody can stand, in the world: the first with room behind the seats.
func standing_room() -> Vector3:
	var p := Vector3(0.3, hold.position.y + 0.06, hold.position.z + 0.55)
	for z: float in [0.55, 0.95, 1.4, 1.9, 2.5, 3.2]:
		for x: float in [0.32, 0.0, -0.3]:
			var at := Vector3(x, hold.position.y + 0.06, hold.position.z + z)
			if z < hold.size.z - 0.4 and cars.player.fits(to_global(at)):
				return to_global(at)
	return to_global(p)


## Stand still at once: somebody gets up from the wheel to walk about in it.
func settle() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true


## Is there nothing between it and the street?
func gapes() -> bool:
	return roomy and (state.open or not state.has("trunk"))


## The closed truck in whose back somebody stands, or null.
static func shut_in(who: Node3D) -> Car:
	for c: Car in who.get_tree().get_nodes_in_group("cars"):
		if c.roomy and not c.gapes() and c.aboard(who.global_position + Vector3.UP * 0.3):
			return c
	return null


## Why its door can't be shut, "" if it can.
func why_open() -> String:
	if state.has("trunk") and state.good("trunk") <= 0.0:
		return "The door is broken. Mend it first."
	if cars == null or cars.player == null or cars.player.vehicle == self:
		return ""
	var p := from_door(cars.player.global_position)
	if absf(p.x) < door_half() and absf(p.z) < 0.42 and p.y > -1.7:
		return "You stand in the way."
	return ""


## The door in the back goes up and the ramp comes out, or the other way round.
func open_back(on: bool) -> void:
	if not roomy or state.open == on:
		return
	state.open = on
	state.touched = true
	_open_back(on)
	noise("door", -4.0, back_way(state.kind) * Vector3(0, 0.4, 0))
	if streamer != null:
		streamer.openings.turns += 1             # there is a way in now, or none
	if cars != null:
		cars.opened(self)


func _open_back(on: bool) -> void:
	swing("trunk", on)
	if on and _ramp == null and is_inside_tree():
		_lay_ramp()
	_mind_gate()
	_look_right(true)


func _mind_gate() -> void:
	if _gate != null:
		_gate.set_deferred("disabled", gapes())


## It reaches from the edge of the floor to the ground behind, wherever that is.
func _lay_ramp() -> void:
	var door := back_way(state.kind)
	var side: bool = CarCatalog.shape(state.kind).cargo.door == "side"
	var from := door * (Vector3(0, 0.0, -0.028) if not side else Vector3(0, 0.0, 0.004))      # (on a steep one an edge stops whoever comes up)
	var out := door.basis.z
	var far := hold.position.y / tan(STAIRS if side else STEEP)
	var y := 0.0
	# The ground where it will end.
	var q := PhysicsRayQueryParameters3D.create(to_global(from + out * far + Vector3(0, 0.6, 0)), to_global(from + out * far + Vector3(0, -hold.position.y - 1.6, 0)), 1, [get_rid()])
	if cars != null and cars.player != null:
		q.exclude = [get_rid(), cars.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		y = to_local(hit.position).y
	var w := streamer.surface_at(streamer.to_world(to_global(from + out * far)), global_position.y + 1.0) if streamer != null else []
	if not w.is_empty():
		y = maxf(y, to_local(Vector3(global_position.x, w[0], global_position.z)).y) if not hit.is_empty() else to_local(Vector3(global_position.x, w[0], global_position.z)).y
	var way := Vector3(0, y - from.y, far)
	var size := way.length() + 0.12
	_ramp = StaticBody3D.new()
	_ramp.name = "Ramp"
	_ramp.set_meta("car", state.id)
	_ramp.add_collision_exception_with(self)
	var plate := CollisionShape3D.new()
	var wide := RAMP if not side else door_half() * 2.0 - 0.02
	plate.shape = _slab(-wide * 0.5, wide * 0.5, -0.05, 0.0, 0.0, size)
	_ramp.add_child(plate)
	var show := MeshInstance3D.new()
	show.mesh = CarMaker.ramp(RAMP, size) if not side else CarBumVee.steps(wide, size, -atan2(way.y, way.z))
	show.material_override = cars.plain
	show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ramp.add_child(show)
	_ramp.position = from
	_ramp.basis = door.basis * Basis(Vector3.RIGHT, -atan2(way.y, way.z))
	add_child(_ramp)
	_slid = 0.0
	_slide(0.0)


func _slide(delta: float) -> void:
	var to := 1.0 if state.open else 0.0
	if _slid == to and delta > 0.0:
		if to == 0.0:
			_ramp.queue_free()
			_ramp = null
		return
	_slid = move_toward(_slid, to, delta * 1.8)
	(_ramp.get_child(1) as Node3D).scale.z = maxf(_slid, 0.02)
	(_ramp.get_child(0) as CollisionShape3D).disabled = _slid < 1.0
	if _slid == 1.0 and streamer != null:
		streamer.openings.turns += 1


## What keeps those out who stand there (a place of the world): a part of it, "wall", or "" for nothing.
func barrier(p: Vector3) -> String:
	var at := to_local(p)
	if rider == null:
		var d := from_door(p)
		return "wall" if d.z < -0.3 or absf(d.x) > door_half() + 0.45 else "" if gapes() else "trunk"
	var sh := CarCatalog.shape(state.kind)
	if at.z < -long * 0.5 + 0.3:
		return "windshield" if state.has("windshield") else ""
	if at.z > float(sh.s_door[1]) - long * 0.5 + 0.4:
		return "wall"
	var win := "win_fl" if at.x < 0.0 else "win_fr"
	return win if state.has(win) else ""


## The door in the back was beaten in.
func give_in() -> void:
	state.parts["trunk"] = 0.0
	open_back(true)
	said.emit("They broke the back open.")
