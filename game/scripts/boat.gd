class_name Boat
extends Vehicle
## A canoe or kayak: floats, is paddled stroke by stroke, and is pulled over land by its rope. BoatCatalog has the numbers
## of each kind, BoatMaker the model, Boats decides where they lie. Nothing here needs wheels, everything else (getting in
## and out, cameras, waiting for the map) is Vehicle's and Player's.
##   stick / RT, LT   paddle forward, back, turn       A   hold the paddle in the water to stop      L3   harder
## An empty boat stays where it was left, also in a current.

const OAR_HOLD := 0.36               ## how far each hand is from the middle of a kayak paddle
const ROPE := 1.7                    ## it follows once the rope is this long, m
const ROPE_SNAPS := 6.5              ## and the player lets go when something holds the boat back
const LAUNCH := 0.12                 ## so much of it has to float before one can get in
const POINTS := [Vector2(0, -0.72), Vector2(0, 0.72), Vector2(-0.80, 0), Vector2(0.80, 0)]      ## what carries it, in half widths and lengths

## How it lies when it was not used yet.
enum { UPRIGHT, OVER, RACK }

var id := "rec"
var name_id := ""                     ## which one of all the boats, see Boats.live
var look := 0
var number := 0                      ## makes it different from others of its kind
var wear := 0.3
var s: Dictionary
var half := 1.5                      ## half its length
var hauler: Player                   ## who has its rope in the hand, or null
var hard := false                    ## the paddler gives all they have
var lying := UPRIGHT
var afloat := 0.0                    ## how much of it is carried by water, 0 to 1
var touched := false                 ## somebody used it: it is remembered where it is
var ripples: Ripples
var bullets: Bullets                 ## makes the noises and the drops
var assets: WorldAssets
var on_board: Array = []              ## what stands on it, see BoatLoad and Laid

var _levels := PackedFloat32Array([-INF, -INF, -INF])     ## of the water at the bow, the middle and the stern
var _kind_of_water := 1
var _time := 0.0
var _phase := 0.0                    ## of the stroke: 0 to PI the right blade (or the only one) is in the water
var _work := 0.0                     ## 0 the paddle rests on the lap, 1 it is in use
var _side := 1.0                     ## a canoe is paddled on this side, 1 right
var _want_side := 1.0
var _strokes := 0
var _dip := Vector2.ONE              ## how deep the blades go in, left and right
var _wet := false
var _moor := Vector2.INF             ## where an empty boat stays
var _flip := {}
var _paddle: MeshInstance3D          ## null in a boat with a motor
var _paint: ShaderMaterial
var _rope: Array[MeshInstance3D] = []
var _rope_end := -1.0                ## which end is pulled: -1 the bow
var _pose_: RowPose
var _hands := [Vector3.ZERO, Vector3.ZERO]
var _twist := 0.0
var _bend := 0.0
var _first := true
var _slide: AudioStreamPlayer3D
var _apart: Player                   ## walks through it: who pulls it steps over it, and until they are out of it again
static var _meshes := {}
static var _holes := {}
static var _twine: ArrayMesh


static func key_of(id_: String, look_: int, number_: int) -> String:
	var spec: Dictionary = BoatCatalog.ALL[id_]
	return "%s %d %d" % [id_, look_, number_ if spec.has("number") or spec.has("camo") else 0]


## Builds what it looks like, near and far. Safe on a worker thread; hand it to keep().
static func build(id_: String, look_: int, number_: int) -> Array:
	if BoatCatalog.has_motor(id_):
		return MotorBoatMaker.all(id_, look_, number_)
	return [BoatMaker.boat(id_, look_, number_), BoatMaker.boat(id_, look_, number_, false)]


static func keep(key: String, made: Array) -> void:
	if _meshes.size() > 60:
		_meshes.clear()              # those in use live on in their boats
	_meshes[key] = made


static func is_built(key: String) -> bool:
	return _meshes.has(key)


func make(id_: String, look_: int, number_: int, wear_: float) -> void:
	id = id_
	look = look_
	number = number_
	wear = wear_
	s = BoatCatalog.ALL[id]
	half = float(s.long) * 0.5
	title = s.name
	mass = s.mass
	center_of_mass = Vector3(0, 0.10, 0)
	seat = Vector3(0, 0, s.seat[0])
	eye = Vector3(0, float(s.seat[1]) + 0.71, float(s.seat[0]) - 0.13)
	chase = Vector3(0, 0.95, 2.9 + half * 0.7)
	top_speed = 40.0                 # (only for how much the view widens)
	reach = 1.5
	shows_player = true
	look_back = 3.5
	hold_view = 0.35


func _ready() -> void:
	super()
	gravity_scale = 1.0
	continuous_cd = false
	angular_damp = 0.4
	physics_material_override = PhysicsMaterial.new()
	for shape: Shape3D in _solid():
		var cs := CollisionShape3D.new()
		cs.shape = shape
		add_child(cs)
	var key := key_of(id, look, number)
	if not _meshes.has(key):
		keep(key, build(id, look, number))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/boat.gdshader")
	m.set_shader_parameter("detail_noise", assets.detail_noise)
	m.set_shader_parameter("draft", s.draft)
	m.set_shader_parameter("wear", wear)
	m.set_shader_parameter("salt", float(number) * 0.137)
	for k in 2:
		var g := MeshInstance3D.new()
		g.mesh = _meshes[key][k]
		g.material_override = m
		g.visibility_range_begin = 0.0 if k == 0 else 42.0
		g.visibility_range_end = 42.0 if k == 0 else 380.0
		add_child(g)
	_paint = m
	_fit_out(_meshes[key])


func _solid() -> Array:
	var hull := ConvexPolygonShape3D.new()
	hull.points = BoatMaker.corners(id)
	return [hull]


## What is in it, once its hull is there. made: from build().
func _fit_out(_made: Array) -> void:
	_paddle = MeshInstance3D.new()
	_paddle.mesh = _paddle_mesh()
	_paddle.material_override = _paint
	_paddle.visibility_range_end = 80.0
	add_child(_paddle)
	_stow()


## See BoatMaker.hole().
func hole() -> Array:
	var deep := float(s.draft) * clampf(mass / (float(s.mass) + 80.0), 0.4, 2.0) + 0.03       # (it rocks)
	var key := "%s %d" % [id, roundi(deep * 100.0)]
	if not _holes.has(key):
		_holes[key] = BoatMaker.hole(id, deep)
	return _holes[key]


func _paddle_mesh() -> ArrayMesh:
	var color: Color = BoatCatalog.ASH
	if s.paddle == "double":
		color = [BoatCatalog.YELLOW, BoatCatalog.WHITE, BoatCatalog.ORANGE, BoatCatalog.BLACK, BoatCatalog.RED, BoatCatalog.LIME][number % 6]
	elif s.paddle == "single" and s.stuff == "plastic" and number % 3 != 0:
		color = [BoatCatalog.BLACK, BoatCatalog.YELLOW, BoatCatalog.RED][number % 4 % 3]
	var key := "paddle %s %s" % [s.paddle, color.to_html()]
	if not _meshes.has(key):
		_meshes[key] = [BoatMaker.paddle(s.paddle, color)]
	return _meshes[key][0]


## The paddle of an empty boat lies in it, or on the deck.
func _stow() -> void:
	var z := float(s.seat[0])
	if s.type == BoatCatalog.CANOE and s.paddle == "single":
		_paddle.transform = Transform3D(Basis.from_euler(Vector3(-0.06, PI + 0.12, 1.3)), Vector3(0.20, float(s.draft) + 0.10, z - 0.15))
	elif s.type == BoatCatalog.CANOE:
		_paddle.transform = Transform3D(Basis.from_euler(Vector3(0.0, 0.10, 0.0)), Vector3(0.0, float(s.deep) + 0.03, z - 0.5))
	else:
		var top := float(s.deep) + float(s.get("crown", 0.05)) + 0.05
		var small := 0.86 if half > 1.2 else 0.6
		_paddle.transform = Transform3D(Basis.from_euler(Vector3(0.03, 0.16, 0.2)).scaled(Vector3.ONE * (1.0 if small > 0.8 else 0.75)), Vector3(0.0, top, minf(z - 0.40, half - 1.1)))


# ------------------------------------------------------------------ lying around

## The height a boat rests at over a point: on the ground or on the water.
func _bed(at: Vector2) -> float:
	var g := streamer.surface_at(at, INF)
	var y: float = g[0] if not g.is_empty() else streamer.height_at(at)
	var w := streamer.water_at(at)
	return y if w.is_empty() else maxf(y, w[0] - float(s.draft) * 0.45)


## Lays it down at a world point as it would come to rest there. `lift`: height of the rack.
func rest(world_xy: Vector2, yaw: float, how := UPRIGHT, lift := 0.0) -> Transform3D:
	var f := Vector2(-sin(yaw), cos(yaw))        # north is up on the map, -z in the scene
	var r := Vector2(f.y, -f.x)
	var far := half * 0.78
	var bow := _bed(world_xy + f * far)
	var stern := _bed(world_xy - f * far)
	var w := float(s.wide) * 0.36
	var roll := clampf((_bed(world_xy + r * w) - _bed(world_xy - r * w)) / (2.0 * w), -0.35, 0.35)
	var fwd := Vector3(f.x * 2.0 * far, bow - stern, -f.y * 2.0 * far).normalized()
	var right := (Vector3(r.x, roll, -r.y)).normalized()
	var up := right.cross(fwd).normalized()
	right = fwd.cross(up).normalized()
	var y := (bow + stern) * 0.5
	y += maxf(_bed(world_xy) - y, 0.0) + 0.015 + lift
	var b := Basis(right, up, -fwd)
	if how != UPRIGHT and not (how == RACK and s.type == BoatCatalog.KAYAK):
		b = b * Basis(Vector3.BACK, PI)
		y += maxf(float(s.bow), float(s.deep) + float(s.get("crown", 0.0)) + 0.04) if how == OVER else float(s.deep)
	return Transform3D(b, streamer.to_scene(world_xy, y))


func lay(world_xy: Vector2, yaw: float, how := UPRIGHT, lift := 0.0) -> void:
	lying = how
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true
	global_transform = rest(world_xy, yaw, how, lift)
	if _paddle != null:
		_paddle.visible = how == UPRIGHT
	_sample(true)


func place(world_xy: Vector2, yaw: float) -> void:
	lay(world_xy, yaw)
	_moor = Vector2.INF
	freeze = false


## Turn it over, or take it down from its rack.
func set_right(near: Vector3) -> void:
	var at := streamer.to_world(global_position)
	var yaw := heading()
	if lying == RACK:
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		if side.dot(near - global_position) > 0.0:
			side = -side
		if not _free(global_position + side * 1.25):
			side = -side
		at = streamer.to_world(global_position + side * 1.25)
	_flip = {"t": 0.0, "from": global_transform, "to": rest(at, yaw).translated(Vector3.UP * 0.02)}
	touched = true
	_noise("rung", global_position, -10.0)


func _free(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, at + Vector3.UP * 0.2, 1 | FenceKit.OPEN_LAYER, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _turn_over(delta: float) -> void:
	_flip.t += delta / 1.1
	var f := smoothstep(0.0, 1.0, float(_flip.t))
	var a: Transform3D = _flip.from
	var b: Transform3D = _flip.to
	var up := Vector3.UP * sin(f * PI) * (0.35 + 0.4 * float(s.wide))
	global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), f)), a.origin.lerp(b.origin, f) + up)
	if _flip.t >= 1.0:
		_flip = {}
		lying = UPRIGHT
		_paddle.visible = true
		_still = 0.0
		freeze = false
		_noise("wall", global_position, -8.0)


func shift(by: Vector3) -> void:
	for k: String in ["from", "to"]:
		if _flip.has(k):
			_flip[k].origin -= by


# ------------------------------------------------------------------ what can be done with it

## How far somebody with their feet at p is from it.
func gap(p: Vector3) -> float:
	var l := global_transform.affine_inverse() * p
	var on_it := global_transform * Vector3(0, 0, clampf(l.z, -half * 0.9, half * 0.9))
	return Vector3(p.x - on_it.x, on_it.y - clampf(on_it.y, p.y - 0.3, p.y + 1.4), p.z - on_it.z).length() - float(s.wide) * 0.25


func can_board() -> bool:
	if freeze or _levels[1] == -INF:
		_sample(true)
	return lying == UPRIGHT and _flip.is_empty() and afloat >= LAUNCH


func offer() -> String:
	if not _flip.is_empty():
		return ""
	if lying != UPRIGHT:
		return "Take down the %s" % title.to_lower() if lying == RACK else "Turn over the %s" % title.to_lower()
	if can_board():
		return "Get in the %s" % title.to_lower()
	return "Pull the %s by its rope" % title.to_lower()


func approach(who: Player) -> void:
	if not _flip.is_empty():
		return
	if lying != UPRIGHT:
		set_right(who.global_position)
	elif can_board():
		who.get_on(self)
	else:
		who.haul(self)


## What somebody put on it: {"it", "at": where, in the space of the boat, ...}, see Laid.
func cargo() -> Array:
	return on_board


## Something was put on it or taken off.
func reload() -> void:
	touched = true
	_weigh()


func _weigh() -> void:
	mass = float(s.mass) + BoatLoad.weight(cargo()) * CarCatalog.KG * 0.6 + (80.0 if rider != null else 0.0)


## 1 for a boat with nothing on it, less for a heavy one: how much of a stroke or of the motor is left.
func _light() -> float:
	return minf((float(s.mass) + 80.0) / mass, 1.0)


func mount_rider(who: Node3D) -> void:
	super(who)
	touched = true
	_weigh()
	_moor = Vector2.INF
	_work = 0.0
	_phase = 0.0
	if who is Player:
		_body(who)
	_drops(global_transform * Vector3(0.4, 0.1, seat.z), 0.5)


func release_rider() -> void:
	super()
	hard = false
	_weigh()
	_moor = streamer.to_world(global_position)
	_stow()
	if is_instance_valid(_pose_):
		_pose_.queue_free()
	_pose_ = null


## Where somebody can step out: dry land if there is some, or else into the water.
func step_offs() -> Array:
	var w := float(s.wide) * 0.5 + 0.55
	var out := []
	for z: float in [seat.z, 0.0, -half * 0.7, half * 0.7]:
		for side: float in [-1.0, 1.0]:
			out.append(Vector3(side * w, 0, z))
	out.append(Vector3(0, 0, -half - 0.6))
	out.append(Vector3(0, 0, half + 0.6))
	var b := Basis(Vector3.UP, heading())
	var deep := {}
	for k in out.size():
		var at := streamer.to_world(global_position + b * (out[k] as Vector3))
		var wt := streamer.water_at(at)
		var g := streamer.surface_at(at, global_position.y + 0.6)
		var d := 0.0 if wt.is_empty() or g.is_empty() else maxf(float(wt[0]) - float(g[0]), 0.0)
		deep[out[k]] = clampf(d, 0.25, 1.4) + k * 0.02
	out.sort_custom(func(a, c): return deep[a] < deep[c])
	return out


# ------------------------------------------------------------------ the rope

func take_rope(who: Player) -> void:
	hauler = who
	touched = true
	_apart = who
	add_collision_exception_with(who)
	who.add_collision_exception_with(self)
	_moor = Vector2.INF
	_rope_end = -1.0 if (global_transform.affine_inverse() * who.global_position).z < 0.0 else 1.0
	_still = 0.0
	freeze = false
	if _twine == null:
		var m := BoatMaker.new()
		m.tube([Vector3.ZERO, Vector3(0, 0, 1)], 0.007, BoatMaker.ink(Color(0.62, 0.55, 0.40), BoatMaker.CLOTH), 5)
		_twine = m.mesh()
	for k in 9:
		var g := MeshInstance3D.new()
		g.mesh = _twine
		g.material_override = _paint
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.top_level = true
		add_child(g)
		_rope.append(g)
	_slide = AudioStreamPlayer3D.new()
	_slide.stream = GunSound.get_sound("drag")
	_slide.unit_size = 5.0
	_slide.volume_db = -60.0
	add_child(_slide)
	_slide.play()
	if who.third_person:
		_body(who)


func drop_rope() -> void:
	hauler = null
	for g in _rope:
		g.queue_free()
	_rope.clear()
	if is_instance_valid(_slide):
		_slide.queue_free()
	if is_instance_valid(_pose_):
		_pose_.queue_free()
	_pose_ = null
	if afloat > 0.4:
		_moor = streamer.to_world(global_position)


func _cleat() -> Vector3:
	return Vector3(0, float(s.bow) * 0.75, _rope_end * half * 0.97)


func _hand() -> Vector3:
	if hauler.third_person:
		return hauler.global_transform * Vector3(0.24, 0.92, -0.12)
	var c := hauler.camera.global_transform
	return hauler.global_transform * Vector3(0.22, 1.05, -0.10) if -c.basis.z.y > -0.9 else c * Vector3(0.2, -0.4, -0.3)


func _haul(delta: float) -> void:
	var at := global_transform * _cleat()
	var to := hauler.global_position + Vector3.UP * 0.8
	var way := to - at
	var long := way.length()
	if long > ROPE_SNAPS:
		hauler.let_go("The rope slipped out of your hand")
		return
	var fast := 0.0
	if long > ROPE:
		var here := linear_velocity + angular_velocity.cross(at - global_transform * center_of_mass)
		var dir := way / long
		var want := dir * minf((long - ROPE) * 5.0, 6.5)
		var pull := (want - here) * mass * 6.0
		pull -= dir.cross(pull).cross(dir) * 0.4
		pull.y = clampf(pull.y, 0.0, mass * 6.0)
		apply_force(pull.limit_length(mass * 26.0), at - global_position)
		fast = Vector2(linear_velocity.x, linear_velocity.z).length()
	# It is steadied so that it slides on its bottom.
	var up := global_transform.basis.y
	var g := streamer.surface_at(streamer.to_world(global_position), global_position.y + 0.5)
	var flat: Vector3 = g[1] if not g.is_empty() and afloat < 0.5 else Vector3.UP
	angular_velocity += (up.cross(flat) * 14.0 - (angular_velocity - up * angular_velocity.dot(up)) * 3.0) * delta
	angular_velocity -= up * angular_velocity.dot(up) * minf(delta * 2.0, 1.0)
	if is_instance_valid(_slide):
		var loud := clampf(fast / 2.5, 0.0, 1.0) * (1.0 - afloat)
		_slide.volume_db = lerpf(_slide.volume_db, linear_to_db(maxf(loud * 0.5, 0.0005)), 0.2)
		_slide.pitch_scale = 0.8 + 0.25 * loud


func _show_rope() -> void:
	var a := global_transform * _cleat()
	var b := _hand()
	var long := a.distance_to(b)
	var sag := sqrt(maxf((ROPE + 0.25) * (ROPE + 0.25) - long * long, 0.0)) * 0.45 + 0.03
	var last := a
	var low := minf(a.y, b.y) - 0.7
	for k in _rope.size():
		var f := float(k + 1) / _rope.size()
		var p := a.lerp(b, f) - Vector3.UP * sag * 4.0 * f * (1.0 - f)
		p.y = maxf(p.y, low)
		MeshKit.span(_rope[k], last, p)
		last = p


# ------------------------------------------------------------------ in the water

func _sample(all := false) -> void:
	var f := -global_transform.basis.z
	var mid := streamer.to_world(global_position)
	for k in 3:
		var w := streamer.water_at(streamer.to_world(global_position + f * half * 0.72 * (1.0 - k)))
		_levels[k] = -INF if w.is_empty() else float(w[0])
		if k == 1 or (w.size() > 0 and _levels[1] == -INF):
			_current = Vector3.ZERO if w.is_empty() else Vector3(w[1], 0.0, w[2])
			_kind_of_water = 1 if w.is_empty() else int(w[3])
	_water_level = maxf(_levels[0], maxf(_levels[1], _levels[2]))
	if all:
		var g := streamer.surface_at(mid, INF)
		afloat = 0.0
		for p: Vector2 in POINTS:
			var at := global_transform * Vector3(p.x * float(s.wide) * 0.5, 0, p.y * half)
			afloat += _carried(_level_at(p.y) + _wave(streamer.to_world(at)) - at.y)
		if g.is_empty():
			afloat = 0.0


## How much of the boat's weight a point that is so deep in the water takes, of the quarter it has to.
func _carried(deep: float) -> float:
	return 0.25 * clampf(1.6 * deep / float(s.draft) * (float(s.mass) + 80.0) / mass, 0.0, 1.0)


## The water at a place along the boat, -0.72 the bow.
func _level_at(along: float) -> float:
	var end := _levels[0] if along < 0.0 else _levels[2]
	return lerpf(_levels[1], end, absf(along) / 0.72) if end != -INF and _levels[1] != -INF else end if absf(along) > 0.36 else _levels[1]


func _wave(at: Vector2) -> float:
	var high: float = [0.045, 0.020, 0.006, 0.010][_kind_of_water]
	return high * (0.6 * sin(at.x * 0.55 + _time * 1.35) + 0.4 * sin(at.y * 0.83 - _time * 1.9 + 1.0))


func _physics_process(delta: float) -> void:
	if streamer == null:
		return
	if not _flip.is_empty():
		_turn_over(delta)
		return
	if freeze and rider == null and hauler == null and not _waiting:
		return
	if not _there():
		return
	_time += delta
	_water_timer -= delta
	if _water_timer <= 0.0:
		_water_timer = 0.1
		_sample()
	physics_material_override.friction = 0.22 if rider != null or hauler != null else 0.9      # nobody there: it does not slide off a bank
	_float()
	speed = linear_velocity.dot(-global_transform.basis.z)
	if rider != null:
		_row(delta)
	if hauler != null:
		_haul(delta)
	_glide(delta)
	_steady(delta)
	_settle(delta)
	if ripples != null:
		_trail()


func _float() -> void:
	var full := float(s.mass) + 80.0
	var g := 9.8
	afloat = 0.0
	water_depth = 0.0
	var com := global_transform * center_of_mass
	for p: Vector2 in POINTS:
		var at := global_transform * Vector3(p.x * float(s.wide) * 0.5, 0, p.y * half)
		var level := _level_at(p.y)
		if level == -INF:
			continue
		var deep := level + _wave(streamer.to_world(at)) - at.y + _rise(p)
		if deep <= 0.0:
			continue
		water_depth = maxf(water_depth, deep)
		afloat += _carried(deep)
		var up := full * g * 0.25 * minf(deep / float(s.draft), 3.5)
		var v := linear_velocity + angular_velocity.cross(at - com)
		up -= v.y * mass * 1.6
		apply_force(Vector3.UP * up, at - global_position)


## How much higher than at rest it wants to lie at one of the POINTS: boats with a motor get on top of the water.
func _rise(_p: Vector2) -> float:
	return 0.0


## Water along the hull and across it.
func _glide(delta: float) -> void:
	if afloat <= 0.0:
		return
	var b := global_transform.basis
	var fwd := Vector3(-b.z.x, 0, -b.z.z).normalized()
	var right := Vector3(-fwd.z, 0, fwd.x)
	var stream := _current if rider != null or hauler != null else Vector3.ZERO
	var v := linear_velocity - stream
	var along := v.dot(fwd)
	var across := v.dot(right)
	var top: float = s.speed
	var a := along * 0.10 + along * absf(along) * (_thrust() - 0.10 * top) / (top * top)
	if handbrake and rider != null:
		a += along * 1.3
	linear_velocity -= (fwd * a + right * across * float(s.grip)) * afloat * delta
	angular_velocity.y -= angular_velocity.y * minf((2.4 if rider != null else 1.2) * afloat * delta, 1.0)
	if rider == null and hauler == null:
		# Nobody in it: it stays here.
		if _moor == Vector2.INF:
			_moor = streamer.to_world(global_position)
		var home := streamer.to_scene(_moor, global_position.y) - global_position
		home.y = 0.0
		var pull := (home * 0.8 - Vector3(linear_velocity.x, 0, linear_velocity.z) * 1.6).limit_length(3.0)
		linear_velocity += pull * delta
		if home.length() > 3.0:
			_moor = streamer.to_world(global_position)


## m/s² of a steady stroke.
func _thrust() -> float:
	return 1.15 + 0.10 * float(s.speed)


func _row(delta: float) -> void:
	var want := clampf(gas + maxf(lean, 0.0) - brake - maxf(-lean, 0.0), -1.0, 1.0)
	var turn := clampf(steer_input, -1.0, 1.0)
	if absf(want) < 0.12:
		want = 0.0
	if absf(turn) < 0.12:
		turn = 0.0
	var busy := want != 0.0 or turn != 0.0
	var stop := handbrake and not busy
	_work = move_toward(_work, 1.0 if busy or stop else 0.0, delta * (4.0 if busy or stop else 2.0))
	var way := 1.0 if want >= 0.0 else -1.0
	var double: bool = s.paddle != "single"
	# Turning left takes strokes on the right, or backward ones on the left.
	var lopsided := turn * way
	if double:
		_dip = _dip.move_toward(Vector2(1.0 - clampf(lopsided * 1.4, 0.0, 1.0), 1.0 - clampf(-lopsided * 1.4, 0.0, 1.0)), delta * 5.0)
	elif absf(lopsided) > 0.25:
		_want_side = signf(lopsided)
		_strokes = 0
	elif _strokes >= 5:
		_strokes = 0
		_want_side = -_want_side
	var pulse := maxf(sin(_phase), 0.0)
	if double:
		pulse = maxf(sin(_phase), 0.0) * _dip.y + maxf(-sin(_phase), 0.0) * _dip.x
	else:
		# Change sides while the blade is out of the water.
		if sin(_phase) < 0.1 or _work < 0.5:
			_side = move_toward(_side, _want_side, delta * 4.5)
		pulse *= absf(_side)
	if busy:
		var effort := maxf(absf(want), absf(turn) * 0.8)
		var quick := (TAU / 1.55 if double else TAU / 1.25) * lerpf(0.65, 1.0, effort) * (1.35 if hard else 1.0)
		if not double and absf(_side - _want_side) > 0.05 and sin(_phase) < 0.0 and fposmod(_phase, TAU) > 5.6:
			quick *= 0.3                     # until the paddle is over on the other side
		var before := _phase
		_phase = fposmod(_phase + quick * way * delta, TAU)
		if sin(before) < 0.0 and sin(_phase) >= 0.0:
			_strokes += 1
		var beat := pulse / (0.637 if double else 0.318) * smoothstep(0.3, 0.9, _work)
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var push := want * _thrust() * (1.75 if hard else 1.0) + (0.25 if want == 0.0 else 0.0)
		if want < 0.0:
			push *= 0.7
		if rider is Player:
			push *= (rider as Player).able.pull()
		linear_velocity += fwd * push * lerpf(0.35, 1.0, _light()) * beat * minf(afloat * 1.6, 1.0) * delta
		if afloat < 0.75 and afloat > 0.01 and want != 0.0 and absf(speed) < 0.9:
			linear_velocity += fwd * signf(want) * 5.5 * delta          # push off the bottom
		var rate := turn * float(s.turn) * 2.4 * (1.2 if hard else 1.0) * lerpf(0.5, 1.0, _light())
		angular_velocity.y += rate * (0.55 + 0.45 * beat) * smoothstep(0.0, 0.6, _work) * minf(0.3 + afloat, 1.0) * delta
		# Each stroke rocks the boat a little.
		var on := signf(sin(_phase)) if double else _side
		angular_velocity -= global_transform.basis.z * on * pulse * 0.35 * delta
	elif stop:
		_phase = lerp_angle(_phase, PI * 0.5, 1.0 - exp(-delta * 8.0))
	_blades(delta)


## Stays the right way up.
func _steady(delta: float) -> void:
	var up := global_transform.basis.y
	if rider != null or afloat > 0.3:
		angular_velocity += up.cross(Vector3.UP) * 6.0 * delta
	if up.y < 0.4 and linear_velocity.length() < 1.5:
		_stuck += delta
		if _stuck > 1.0:
			righten()
	else:
		_stuck = 0.0


## Empty, and nothing moves it anymore: no need to work it out.
func _settle(delta: float) -> void:
	if rider != null or hauler != null or afloat > 0.3 or linear_velocity.length() > 0.12 or angular_velocity.length() > 0.12:
		_still = 0.0
		return
	_still += delta
	if _still > 0.6:
		freeze = true


# ------------------------------------------------------------------ paddle and paddler

## Works out where the paddle is and what goes with it: hands, back, splashes.
func _blades(_delta: float) -> void:
	var z := float(s.seat[0])
	var y := float(s.seat[1])
	var water := float(s.draft)
	var c := cos(_phase)
	var sn := sin(_phase)
	var w := smoothstep(0.0, 1.0, _work)
	var tips := []
	if s.paddle != "single":
		var mid := Vector3(0.09 * sn * w, lerpf(maxf(y + 0.17, float(s.deep) + 0.10), y + 0.40, w), z - lerpf(0.36, 0.42, w))
		if _first and rider != null:
			mid += Vector3(0, -0.07, -0.09) * w
		var deep := asin(clampf((mid.y - water + 0.17) / (BoatMaker.LONG * 0.5), 0.1, 0.9))
		var roll := deep * sn * (lerpf(0.25, 1.0, _dip.y) if sn > 0.0 else lerpf(0.25, 1.0, _dip.x)) * w
		var yaw := 0.72 * c * w
		var d := Vector3(cos(roll) * cos(yaw), -sin(roll), -cos(roll) * sin(yaw))
		_paddle.transform = _along(d, mid)
		_hands = [mid - d * OAR_HOLD, mid + d * OAR_HOLD]
		_twist = yaw * 0.45
		_bend = 0.10 + 0.05 * w
		tips = [mid - d * BoatMaker.LONG * 0.45, mid + d * BoatMaker.LONG * 0.45]
	else:
		var over := 1.0 - _side * _side
		var out := maxf(-sn, 0.0)
		var side := _side if absf(_side) > 0.02 else 0.02
		var grip := Vector3(side * 0.20, y + 0.61 - 0.08 * maxf(sn, 0.0) + 0.10 * over, z - 0.40 - 0.13 * c)
		var tip := Vector3(side * (float(s.wide) * 0.5 + 0.12 + 0.22 * out), water - 0.40 * pow(maxf(sn, 0.0), 0.6) + 0.30 * out + 0.95 * over, z - 0.50 - 0.52 * c - 0.4 * over)
		if _first and rider != null:
			grip += Vector3(side * 0.09, -0.15, -0.16)      # out of the way of the eyes
		var d := (tip - grip).normalized()
		# At rest it lies across the edges of the boat.
		var lap := Vector3(-side * 0.42, maxf(y + 0.14, float(s.deep) + 0.06), z - 0.40)
		var flat := Vector3(signf(side), 0.02, -0.18).normalized()
		d = flat.slerp(d, w) if flat.angle_to(d) < 3.0 else d
		grip = lap.lerp(grip, w)
		_paddle.transform = _along(d, grip)
		var f := smoothstep(-1.0, 1.0, _side)
		var top := lerpf(0.20, 0.0, w)
		var low := lerpf(0.66, 0.74, w)
		_hands = [grip + d * lerpf(low, top, f), grip + d * lerpf(top, low, f)]
		_twist = -0.30 * c * side * w
		_bend = 0.08 + (0.12 + 0.10 * c) * w
		tips = [grip + d * 1.25]
	# Blades going in and coming out.
	var now := -1
	if _work > 0.6 and afloat > 0.05:
		for k in tips.size():
			var t: Vector3 = tips[k]
			if t.y < water - 0.02:
				now = k
	if (now >= 0) != _wet:
		_wet = now >= 0
		var t: Vector3 = tips[maxi(now, 0)] if tips.size() == 1 or now >= 0 else tips[1 if sn > 0.0 else 0]
		var at := global_transform * Vector3(t.x, water, t.z)
		if _wet:
			if rider is Player:
				(rider as Player).exert(0.45 if hard else 0.12, 2.5, 3.5)
			_drops(at, 1.0 if hard else 0.65)
			_noise("paddle", at, -9.0 if hard else -13.0)
		elif ripples != null:
			ripples.add(at, 0.12, 0.45, 2.2, 0.5, _current)


## A paddle along `d`, its blade square to the boat.
static func _along(d: Vector3, at: Vector3) -> Transform3D:
	var face := (Vector3.BACK - d * d.z).normalized()
	return Transform3D(Basis(face.cross(d), face, d), at)


func _drops(at: Vector3, much: float) -> void:
	if bullets != null and at.distance_to(get_viewport().get_camera_3d().global_position) < 40.0:
		bullets.puff(at, Vector3.UP - global_transform.basis.z * 0.3, Color(0.75, 0.82, 0.85), int(6 + 8 * much), 1.3 + much)
	if ripples != null:
		ripples.add(at, 0.10, 0.7, 1.6, 0.7 * much, _current)


func _trail() -> void:
	var v := linear_velocity - _current
	var fast := Vector2(v.x, v.z).length()
	if rider == null or afloat < 0.5 or fast < 0.7:
		return
	var y := _water_level - global_position.y + 0.012
	var right := Vector3(cos(heading()), 0, -sin(heading()))
	var way := signf(speed)              # backwards, the stern is the bow
	var bow := global_transform * Vector3(0, 0, -half * 0.86 * way)
	var stern := global_transform * Vector3(0, 0, half * 0.88 * way)
	bow.y = global_position.y + y
	stern.y = bow.y
	ripples.wake.trace(bow, stern, right, minf(fast, 7.0), float(s.wide) * 0.5, _current)


func _noise(which: String, at: Vector3, db: float) -> void:
	if bullets != null:
		bullets.noise(which, at, db)


func set_first_person(on: bool) -> void:
	_first = on


func _body(who: Player) -> void:
	if not is_instance_valid(_pose_) or _pose_.get_skeleton() != who.body.skeleton:
		if is_instance_valid(_pose_):
			_pose_.queue_free()
		_pose_ = RowPose.new()
		who.body.skeleton.add_child(_pose_)
	_pose_.on = true
	_pose_.node = self


## Every step while the player sits in it: the body goes along with the boat.
func pose_player(who: Player) -> void:
	_body(who)
	var tall := who.body.tall()
	who.body.play("idle", 0.2)
	who.body.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0, float(s.seat[1]) + 0.07 - 0.942 * tall, s.seat[0]))
	_pose_.mode = RowPose.SIT
	_pose_.headless = _first
	_pose_.weight = 1.0
	_pose_.left = _hands[0]
	_pose_.right = _hands[1]
	_pose_.twist = _twist
	_pose_.lean = _bend
	# A canoe is paddled from a bench, a kayak with the legs out in front.
	var bench: bool = float(s.seat[1]) > 0.24 and not s.has("tubes")
	var far := (0.52 if bench else 0.80) * tall
	if s.get("open_top", false) and not s.has("angler"):
		far = 0.76 * tall
	if id == "kid":
		far = 0.60
	var wide := minf(float(s.wide) * 0.20, 0.17)
	var floor_y := float(s.draft) + 0.12
	for k in 2:
		_pose_.feet[k] = Vector3((-1.0 if k == 0 else 1.0) * wide, floor_y, float(s.seat[0]) - far)
	_pose_.hidden_feet = s.type == BoatCatalog.KAYAK and not s.get("open_top", false) and id != "blow"
	_pose_.knees = 0.25 if bench else 0.45


## And while the player pulls it.
func pose_hauler(who: Player) -> void:
	_body(who)
	_pose_.mode = RowPose.ROPE
	_pose_.right = global_transform.affine_inverse() * _hand()


func _process(_delta: float) -> void:
	if hauler != null and is_instance_valid(hauler):
		_show_rope()
	elif _apart != null and is_instance_valid(_apart) and rider == null and gap(_apart.global_position) > float(s.wide) * 0.25 + 0.45:
		remove_collision_exception_with(_apart)
		_apart.remove_collision_exception_with(self)
		_apart = null
