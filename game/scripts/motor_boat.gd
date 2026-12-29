class_name MotorBoat
extends Boat
## A boat with an outboard motor: rises out of the water when it gets fast, leans into turns, burns gas, wears, overheats and leaks.
## What is true of it is in `state` (BoatState); numbers are in BoatCatalog, models in MotorBoatMaker.
##   RT / LT   gas, and back or slow down      left stick   steer      Y engine   R1 light   L1 horn   B menu   X get up
## Without the engine one can still paddle it, slowly.

const CRANK := 0.95                  ## seconds one try to start takes
const FULL := 5400.0                 ## revolutions a minute at full throttle
const GUST := 7.0                    ## m/s2 one can be pushed sideways in a turn
const LANYARD := 3.0                 ## m/s: whoever leaves it faster than this goes over board, and the motor stops

signal said(what: String)

var state: BoatState
var menu: CarMenu
var running := false
var cranking := 0.0
var lights := false
var honking := false
var rpm := 0.0
var long := 5.0
var trailer: Node3D                  ## the Trailer it lies on, or null
var planing := 0.0                   ## how far it has come up, 0 to 1
var depth := 0.0                     ## water under its keel, m

var _motor_node: Node3D
var _prop: MeshInstance3D
var _wheel_node: MeshInstance3D
var _drive_pose: DrivePose
var _lamp: SpotLight3D
var _motor: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _throttle := 0.0
var _rudder := 0.0
var _was := Vector3.ZERO
var _crash_wait := 0.0
var _strike_wait := 0.0
var _limp := 0.0
var _stroke := 0.0
var _hot := false
var _looked := 0.0
var _wades := false                  ## the propeller is close to the bottom


func make(id_: String, look_: int, number_: int, wear_: float) -> void:
	super(id_, look_, number_, wear_)
	long = s.long
	center_of_mass = Vector3(0, float(s.floor) * 0.7, 0)
	seat = Vector3(s.seat[2], 0, s.seat[0])
	eye = Vector3(s.seat[2], float(s.seat[1]) + 0.72, float(s.seat[0]) - 0.10)
	chase = Vector3(0, 1.25 + float(s.floor), 3.4 + long * 0.75)
	top_speed = float(s.speed) * 1.25
	reach = 1.3
	look_back = 1.8
	hold_view = 0.7
	if state != null:
		title = state.title()
		_weigh()


func _solid() -> Array:
	return MotorBoatMaker.shapes_of(id)


func _fit_out(made: Array) -> void:
	add_to_group("motor_boats")
	if made[2] != null:
		var glass := MeshInstance3D.new()
		glass.mesh = made[2]
		glass.material_override = _glass()
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.visibility_range_end = 90.0
		add_child(glass)
	_motor_node = Node3D.new()
	add_child(_motor_node)
	_motor_node.position = Vector3(0, MotorBoatMaker.mount_of(id).x, half + 0.02)
	var g := _piece(made[3], _motor_node, 220.0)
	_prop = _piece(made[4], _motor_node, 50.0)
	_prop.position = MotorBoatMaker.screw_of(id)
	g.name = "Outboard"
	if made[5] != null:
		_wheel_node = _piece(made[5], self, 50.0)
		_wheel_node.transform = MotorBoatMaker.wheel_of(id)
	refresh()


func _piece(mesh: Mesh, to: Node3D, far: float) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	g.mesh = mesh
	g.material_override = _paint
	g.visibility_range_end = far
	to.add_child(g)
	return g


static var _pane: StandardMaterial3D
static func _glass() -> StandardMaterial3D:
	if _pane == null:
		_pane = StandardMaterial3D.new()
		_pane.albedo_color = Color(0.62, 0.74, 0.78, 0.26)
		_pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pane.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pane.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_pane.roughness = 1.0
	return _pane


## After something was done to it.
func refresh() -> void:
	_weigh()
	if _motor_node != null:
		_prop.visible = state.has("prop")
	_shine()


func _weigh() -> void:
	mass = float(s.mass) + state.weight_in() * CarCatalog.KG * 0.6 + state.bilge * float(s.mass) * 1.1 + (80.0 if rider != null else 0.0)


func cargo() -> Array:
	return state.load


func reload() -> void:
	state.touched = true
	super()
	if trailer != null:
		trailer.touched = true
		trailer._weigh()


## Pontoons have no inside the water could show in.
func hole() -> Array:
	if s.build == "pontoon":
		return []
	# (As deep as all that is in it presses it down. What leaked in may show.)
	var lower := clampf((mass - state.bilge * float(s.mass) * 1.1) / (float(s.mass) + 80.0), 0.5, 2.0)
	var deep := float(s.draft) * lower * lerpf(1.0, 0.55, planing) + (0.03 if planing < 0.3 else 0.0)
	var key := "%s %d" % [id, roundi(deep * 40.0)]
	if not _holes.has(key):
		_holes[key] = BoatMaker.hole(id, deep)
	return _holes[key]


# ------------------------------------------------------------------ getting in and out

## From the side of it, not from its middle. On board it is no way at all.
func gap(p: Vector3) -> float:
	if trailer != null:
		return INF                       # one asks the trailer
	var l := to_local(p)
	if l.y < -1.9 or l.y > float(s.floor) + 1.2:
		return INF
	return Vector2(maxf(absf(l.x) - float(s.wide) * 0.5, 0.0), maxf(absf(l.z) - half, 0.0)).length()


## Is somebody with their feet at p in it?
func aboard(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < float(s.wide) * 0.5 and absf(l.z) < half and l.y > float(s.floor) - 0.35 and l.y < float(s.floor) + 1.4


func lay(world_xy: Vector2, yaw: float, how := UPRIGHT, lift := 0.0) -> void:
	super(world_xy, yaw, how, lift)
	if afloat < 0.2:
		tilt_up()


## It lies as deep as it floats.
func _bed(at: Vector2) -> float:
	var g := streamer.surface_at(at, INF)
	var y: float = g[0] if not g.is_empty() else streamer.height_at(at)
	var w := streamer.water_at(at)
	return y if w.is_empty() else maxf(y, w[0] - float(s.draft))


func _recenter(by: Vector3) -> void:
	if trailer == null or get_parent() != trailer:
		super(by)


func can_board() -> bool:
	return trailer == null and super()


func offer() -> String:
	return title


func approach(who: Player) -> void:
	if menu != null:
		menu.open(self)
	else:
		who.get_on(self)


func mount_rider(who: Node3D) -> void:
	super(who)
	state.touched = true
	_was = linear_velocity
	_weigh()


func release_rider() -> void:
	var fast := absf(speed) > LANYARD
	super()
	honking = false
	cranking = 0.0
	_throttle = 0.0
	if is_instance_valid(_drive_pose):
		_drive_pose.queue_free()
	_drive_pose = null
	if fast and running:
		_run(false)
	if state.key_in and not state.info().get("pull", false) and not running and menu != null and menu.carry.take(CarLoot.key(state)):
		state.key_in = false
		state.key_at = "found"
	_weigh()


func _stow() -> void:
	pass


## Where whoever steers it gets to when they get up: a dock or dry land beside it, or else they stand in the boat.
func way_out() -> Vector3:
	if absf(speed) > LANYARD or global_basis.y.y < 0.7:
		return Vector3.INF
	settle()
	var space := get_world_3d().direct_space_state
	var who: Array[RID] = [get_rid()]
	if rider is CollisionObject3D:
		who.append((rider as CollisionObject3D).get_rid())
	for z: float in [seat.z, 0.0, half * 0.5, -half * 0.5]:
		for side: float in [signf(seat.x + 0.01), -signf(seat.x + 0.01)]:
			var at := to_global(Vector3(side * (float(s.wide) * 0.5 + 0.55), 0, z))
			var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * (float(s.floor) + 1.3), at + Vector3.DOWN * 0.3, 1, who)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or hit.normal.y < 0.7:
				continue
			var level := _level_at(0.0)
			if level != -INF and hit.position.y < level - 0.15:
				continue
			if (rider as Player).fits(hit.position + Vector3.UP * 0.06):
				return hit.position + Vector3.UP * 0.06
	return standing(rider as Player)


## Where somebody can stand in it: not where furniture is. (That isn't in anybody's way as long as somebody steers, so one has to ask.)
func standing(who: Player) -> Vector3:
	var first := Vector3(s.stand[0], float(s.floor) + 0.06, s.stand[1])
	if BoatLoad.top_over(self, first.x, first.z) == 0.0:
		return to_global(first)
	var spots := []
	for i in range(-4, 5):
		for k in range(-12, 13):
			var p := Vector3(i * 0.25, first.y, first.z + k * 0.25)
			if absf(p.z) < half - 0.4 and absf(p.x) < BoatLoad.wide_at(self, p.z) - 0.35 and BoatLoad.top_over(self, p.x, p.z) == 0.0:
				spots.append(p)
	spots.sort_custom(func(a, b): return a.distance_squared_to(first) < b.distance_squared_to(first))
	var not_us: Array[RID] = [who.get_rid()]
	for p: Vector3 in spots:
		var q := PhysicsRayQueryParameters3D.create(to_global(p + Vector3.UP * 0.5), to_global(p - Vector3.UP * 0.2), 1, not_us)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.normal.y > 0.7 and who.fits(hit.position + Vector3.UP * 0.06):
			return hit.position + Vector3.UP * 0.06
	first.y = maxf(first.y, BoatLoad.top_over(self, first.x, first.z) + 0.05)        # full to the edge: on top of it all
	return to_global(first)


## Stops at once: somebody gets up to walk about in it.
func settle() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	planing = 0.0


# ------------------------------------------------------------------ the engine

func why_not() -> String:
	if not state.key_in and not state.wired:
		return "You have no key for this boat. Hotwire it, or look for the key."
	if state.parts.has("battery") and (not state.has("battery") or state.charge < 0.04):
		return "There is no battery in it." if not state.has("battery") else "Click. The battery is dead."
	return ""


func start() -> void:
	if running or cranking > 0.0:
		return
	var why := why_not()
	if why != "":
		_noise("dry", global_position, -6.0)
		said.emit(why)
		return
	state.touched = true
	cranking = CRANK
	_sound_on()
	_motor.stream = CarSound.get_sound("starter")
	_motor.volume_db = -9.0
	if state.info().get("pull", false):
		_motor.pitch_scale = 0.62
		if rider is Player:
			(rider as Player).exert(1.6, 3.0, 2.0)
	else:
		state.charge = maxf(state.charge - CarState.START * float(CarState.DRAINS[state.made("battery")]), 0.0)
		_motor.pitch_scale = lerpf(0.72, 1.0, clampf(state.charge * 2.5, 0.0, 1.0))
	_motor.play()


func _cranked() -> void:
	_motor.stop()
	var why := state.ails()
	if state.fuel <= 0.0:
		said.emit("It turns over but doesn't start. The tank is empty.")
	elif why != "":
		said.emit(why)
	elif randf() < state.start_chance() * (0.75 if state.info().get("pull", false) and state.heat < 0.15 else 1.0):
		_run(true)
	else:
		said.emit("It doesn't start. Try again.")


func _run(on: bool) -> void:
	running = on
	rpm = 900.0 if on else 0.0
	if on:
		_sound_on()
		_motor.stream = CarSound.get_sound("engine4" if float(s.hp) < 100.0 else "engine6")
		_motor.play()
	else:
		_throttle = 0.0
		if _motor != null:
			_motor.stop()
	_shine()


func stop_engine() -> void:
	if running:
		_run(false)
		_noise("dry", global_position, -14.0)


func toggle_engine_with(carry: Carry) -> void:
	if running:
		stop_engine()
		return
	if not state.key_in and carry.key_for(state.id):
		for it: Dictionary in carry.every():
			if it.id == "car_key" and it.car == state.id:
				carry.take_out(it)
				break
		state.key_in = true
	start()


func toggle_lights() -> void:
	if not state.parts.has("light"):
		said.emit("This boat has no light.")
		return
	lights = not lights
	_noise("lamp", global_position + Vector3.UP, -10.0)
	if lights and not shining():
		said.emit("It stays dark. " + ("The bulb is broken." if not state.has("light") else "The battery is dead."))
	state.touched = true
	_shine()


func shining() -> bool:
	return lights and state.has("light") and state.has("battery") and (state.charge > 0.0 or running)


func _shine() -> void:
	if shining() and _lamp == null and is_inside_tree():
		_lamp = SpotLight3D.new()
		_lamp.light_color = Color(1.0, 0.95, 0.84)
		_lamp.light_specular = 0.0
		_lamp.spot_range = 55.0
		_lamp.spot_angle = 30.0
		_lamp.spot_attenuation = 0.8
		_lamp.position = Vector3(0, float(s.bow) + 0.25, -half * 0.96)
		_lamp.rotation.x = deg_to_rad(-3.0)
		add_child(_lamp)
	if _lamp != null:
		_lamp.visible = shining()
		_lamp.light_energy = 6.0 * state.shine()


func _sound_on() -> void:
	if _motor != null:
		return
	_motor = _speaker(half + 0.2, 7.0)
	_horn = _speaker(-half * 0.3, 16.0)
	_horn.stream = CarSound.get_sound("horn")
	_horn.pitch_scale = 1.25


func _speaker(z: float, size: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.unit_size = size
	a.max_distance = 320.0
	a.position = Vector3(0, 0.7, z)
	add_child(a)
	return a


# ------------------------------------------------------------------ every step

func _physics_process(delta: float) -> void:
	if streamer == null or trailer != null:
		return
	if cranking > 0.0:
		cranking -= delta
		if cranking <= 0.0:
			_cranked()
	_leak(delta)
	if rider == null and hauler == null and not _waiting:
		_hold_still(delta)
	if not freeze or rider != null:
		_bump(delta)
		_feel()
	super(delta)
	_was = linear_velocity if not freeze else Vector3.ZERO
	_burn(delta)
	_hum(delta)
	_pose(delta)


## Whoever walks about in it would push it away: it lies still as long as they are near.
func _hold_still(delta: float) -> void:
	_looked -= delta
	if _looked > 0.0:
		return
	_looked = 0.25
	if menu == null or menu.player == null or afloat < 0.3:
		return
	var near := gap(menu.player.global_position) < (1.6 if not freeze else 2.6)
	if near and not freeze and linear_velocity.length() < 0.35 and global_basis.y.y > 0.99:
		freeze = true
	elif not near and freeze and touched and global_position.distance_to(menu.player.global_position) < 55.0:
		freeze = false


func _rise(p: Vector2) -> float:
	var up := float(s.plane) * float(s.draft) * 0.62 * planing
	# On the way there the bow comes up, more the harder it pulls.
	var bow := (0.55 * _throttle * (1.0 - planing) + 0.30 * planing) * float(s.plane) * 0.16
	up += bow * -p.y / 0.72 if p.x == 0.0 else 0.0
	return up + _rudder * float(s.bank) * planing * p.x * float(s.wide) * 0.5


func _row(delta: float) -> void:
	_rudder = move_toward(_rudder, clampf(steer_input, -1.0, 1.0), delta * 2.8)
	var want := clampf(gas + maxf(lean, 0.0) - brake - maxf(-lean, 0.0), -1.0, 1.0)
	if handbrake:
		want = -clampf(speed, 0.0, 1.0)
	if running:
		# Gears take a moment, and it only goes backwards slowly.
		_throttle = move_toward(_throttle, maxf(want, -0.4), delta * (1.6 if signf(want) == signf(_throttle) or absf(_throttle) < 0.05 else 3.0))
		return
	_throttle = 0.0
	if absf(want) < 0.12 and absf(steer_input) < 0.12:
		return
	# With the paddle everybody has under a seat, or the hands.
	_stroke += delta
	if _stroke > 1.4:
		_stroke = 0.0
		if rider is Player:
			(rider as Player).exert(0.5, 2.5, 3.0)
		var at := to_global(Vector3((float(s.wide) * 0.5 + 0.15) * (1.0 if steer_input >= 0.0 else -1.0), float(s.draft), seat.z - 0.4))
		_drops(at, 0.6)
		_noise("paddle", at, -12.0)
	var fwd := -global_basis.z
	fwd.y = 0.0
	var top := 1.1 if float(s.mass) < 300.0 else 0.7
	linear_velocity += fwd.normalized() * signf(want) * absf(want) * 0.5 * clampf(1.0 - speed * signf(want) / top, 0.0, 1.0) * delta * minf(0.4 + afloat, 1.0)
	angular_velocity.y += steer_input * 0.35 * delta * clampf(1.0 - absf(angular_velocity.y) / 0.35, 0.0, 1.0) * 3.0


## What the motor does and what the water does against it.
func _glide(delta: float) -> void:
	if rider == null or hauler != null or not running:
		planing = move_toward(planing, 0.0, delta * 0.8)
	if rider == null:
		super(delta)
		return
	if afloat <= 0.0:
		return
	var b := global_basis
	var fwd := Vector3(-b.z.x, 0, -b.z.z).normalized()
	var right := Vector3(-fwd.z, 0, fwd.x)
	var v := linear_velocity - _current
	var along := v.dot(fwd)
	var across := v.dot(right)
	var top: float = s.speed
	var pull: float = s.push
	var x := absf(along) / top
	_sound_out()
	var push := 0.0
	if running and _throttle != 0.0:
		var g := _throttle
		# A clogged filter or a worn engine misses at full throttle.
		if state.good("filter") < 25.0 and g > 0.55 or state.good("engine") < 30.0:
			_limp -= delta
			if _limp < 0.0:
				_limp = randf_range(0.4, 2.4)
			if _limp < 0.3:
				g *= 0.2
		if state.heat > 1.0:
			g = clampf(g, -0.3, 0.35)        # it protects itself
		push = pull * g * state.power() * state.bite() * (1.0 - 0.35 * x) * smoothstep(0.1, 0.5, afloat)
	var drag := pull * 0.65 * (0.15 * x + 0.85 * pow(x, 1.5)) * (1.0 + 0.5 * state.bilge)
	if along < 0.0:
		drag *= 7.0                          # the flat end first
	var heavy := float(s.mass + 80.0) / mass
	linear_velocity += fwd * (push * heavy - signf(along) * drag) * delta
	linear_velocity -= right * across * minf(float(s.grip) * delta, 1.0) * minf(afloat * 1.5, 1.0)
	planing = move_toward(planing, smoothstep(0.30, 0.62, x) if along > 0.0 else 0.0, delta * 0.7)
	# It turns by pushing its stern around, and a little by the motor standing in the way of the water.
	var turn := _rudder * float(s.turn) * (0.55 * absf(_throttle) + 0.75 * minf(absf(along) / 5.0, 1.0)) * (-1.0 if (along if absf(along) > 0.6 else _throttle) < 0.0 else 1.0)
	if not running:
		turn *= 0.5
	turn = clampf(turn, -GUST / maxf(absf(along), 1.0), GUST / maxf(absf(along), 1.0))
	if running or absf(along) > 0.8:
		angular_velocity.y = lerpf(angular_velocity.y, turn, 1.0 - exp(-delta * 3.2))
	else:
		angular_velocity.y -= angular_velocity.y * minf(delta * 1.5, 1.0)
	if running and afloat < 0.75 and absf(_throttle) > 0.2 and absf(along) < 0.9:
		linear_velocity += fwd * signf(_throttle) * 4.0 * delta          # off the sand
	_touch_bottom(delta, along)


## The water under the keel.
func _sound_out() -> void:
	var at := streamer.to_world(to_global(Vector3(0, 0, half * 0.8)))
	depth = maxf(_level_at(0.72) - streamer.height_at(at), 0.0) if _levels[1] != -INF else 0.0


## The propeller hangs below the hull: too close to the shore it hits the bottom.
func _touch_bottom(delta: float, along: float) -> void:
	_strike_wait -= delta
	var low: float = MotorBoatMaker.mount_of(id).y
	var r := 0.12 if int(s["class"]) == 0 else 0.17
	var w := streamer.to_world(to_global(Vector3(0, 0, half + 0.25)))
	var clear := to_global(Vector3(0, low - r, half + 0.25)).y - streamer.to_scene(w, streamer.height_at(w)).y
	_wades = clear < 0.25
	# At a crawl it is tilted up.
	if not running or clear > 0.0 or absf(along) < 2.2 or _strike_wait > 0.0:
		return
	_strike_wait = 0.8
	strike(absf(along))


func strike(fast: float) -> void:
	state.touched = true
	state.bang("prop", fast * randf_range(2.5, 6.0))
	state.bang("lower", fast * randf_range(0.4, 1.6))
	linear_velocity *= 0.72
	_noise("bits", to_global(Vector3(0, 0, half)), 0.0)
	_noise("rung", to_global(Vector3(0, 0, half)), -2.0)
	if state.good("prop") <= 0.0 or state.good("lower") <= 0.0:
		said.emit("The propeller is gone. It hit the bottom." if state.good("prop") <= 0.0 else "The gears under the motor broke.")
	else:
		said.emit("The propeller hit the bottom. It is too shallow here.")
	refresh()


## Ran into something: the hull takes it.
func _bump(delta: float) -> void:
	_crash_wait -= delta
	var dv := linear_velocity - _was
	dv.y = 0.0
	if dv.length() < 2.2 or _crash_wait > 0.0 or _was == Vector3.ZERO:
		return
	_crash_wait = 0.15
	var hard := dv.length()
	var out := state.crash(0, hard)
	_noise("wall", global_position, clampf(-14.0 + hard * 1.4, -14.0, 3.0))
	if "lamp" in out:
		_noise("glass", to_global(Vector3(0, 0.6, -half)), -4.0)
	if state.good("hull") < BoatState.LEAKS and hard > 3.0:
		said.emit("The hull is cracked. It takes on water.")
	refresh()


func _leak(delta: float) -> void:
	var g := state.good("hull")
	var was := state.bilge
	if g < BoatState.LEAKS and afloat > 0.3 and (rider != null or state.touched):
		state.bilge += (BoatState.LEAKS - g) / BoatState.LEAKS * (0.0022 if s.build == "pontoon" else 0.0060) * delta
	if state.bilge > 0.0 and state.good("bilge_pump") > 0.0 and state.has("battery") and state.charge > 0.02:
		state.bilge -= 0.0045 * delta
		state.charge -= 0.0004 * delta if not running else 0.0
	elif afloat < 0.1:
		state.bilge -= 0.02 * delta              # it runs out again on land
	state.bilge = clampf(state.bilge, 0.0, 1.0)
	if (state.bilge > 0.35) != (was > 0.35) and state.bilge > was and rider != null:
		said.emit("There is a lot of water in the boat. Bail it out, and patch the hull.")
	if absf(state.bilge - was) > 0.0:
		_weigh()
	if state.bilge >= 0.95 and running:
		_run(false)
		state.hurt("engine", randf_range(5.0, 15.0))
		said.emit("The boat is full of water. The motor drowned.")


func _burn(delta: float) -> void:
	var goal := 0.0
	if running:
		var t := absf(_throttle)
		state.fuel -= float(s.gph) * Car.THIRST * lerpf(0.09, 1.0, pow(t, 1.4)) / 3600.0 * delta * lerpf(1.3, 1.0, clampf(state.good("engine") / 70.0, 0.0, 1.0))
		if state.has("battery"):
			state.charge = minf(state.charge + Car.CHARGING * delta, 1.0)
		goal = state.warms_to(t)
		if afloat < 0.2:
			goal += 1.0                          # no water to cool it with
		var gone := state.run(delta, t, _wades and t > 0.05)
		if state.heat > 1.0 and not _hot:
			_hot = true
			said.emit("The motor is overheating. Slow down, or turn it off.")
		var why := ""
		if state.fuel <= 0.0:
			state.fuel = 0.0
			why = "Out of gas."
		elif state.heat > 1.22:
			why = "The motor got too hot and died. The water pump is worn out."
			state.hurt("engine", randf_range(4.0, 10.0))
		elif gone in ["engine", "oil", "plugs"]:
			why = state.ails()
		if why != "":
			_run(false)
			said.emit(why)
	elif lights and state.charge > 0.0:
		state.charge = maxf(state.charge - Car.LAMPS * delta, 0.0)
		if state.charge == 0.0:
			_shine()
	state.heat = lerpf(state.heat, goal, 1.0 - exp(-delta * (0.045 if goal > state.heat else 0.020)))
	_hot = _hot and state.heat > 0.8


func _hum(delta: float) -> void:
	if _motor == null:
		return
	if running:
		var want := 800.0 + (FULL - 800.0) * absf(_throttle) * lerpf(0.72, 1.0, clampf(absf(speed) / float(s.speed), 0.0, 1.0)) * (1.25 if state.bite() == 0.0 or afloat < 0.3 else 1.0)
		rpm = lerpf(rpm, want, 1.0 - exp(-delta * 5.0))
		_motor.pitch_scale = clampf(rpm / CarSound.IDLE * (1.15 if float(s.hp) < 30.0 else 0.95), 0.45, 4.0)
		_motor.volume_db = lerpf(-16.0, -5.0, clampf(rpm / FULL, 0.0, 1.0)) + (3.0 if float(s.hp) > 60.0 else 0.0)
		if not _motor.playing:
			_motor.play()
	if honking and state.has("battery") and state.charge > 0.0:
		if not _horn.playing:
			_horn.play()
	elif _horn.playing:
		_horn.stop()


func _pose(delta: float) -> void:
	if _motor_node == null:
		return
	# The motor turns, and comes up in the shallows and on land.
	var tilt := 0.0 if not _wades or absf(speed) > 2.2 else 0.35
	if afloat < 0.25 and not running:
		tilt = 0.9
	_motor_node.rotation = Vector3(lerpf(_motor_node.rotation.x, -tilt, minf(delta * 3.0, 1.0)), -_rudder * 0.5, 0)
	if running and absf(_throttle) > 0.03:
		_prop.rotation.z += delta * 30.0 * signf(_throttle)
	if _wheel_node != null:
		var at := MotorBoatMaker.wheel_of(id)
		_wheel_node.transform = Transform3D(at.basis * Basis(Vector3.BACK, _rudder * 2.6), at.origin)


## Stands on its own weight on a trailer, or lies on the ground: the motor is up.
func tilt_up() -> void:
	_wades = true
	afloat = 0.0
	_motor_node.rotation = Vector3(-0.9, 0, 0)


func _blades(_delta: float) -> void:
	pass


# ------------------------------------------------------------------ whoever steers

func pose_player(who: Player) -> void:
	var tall := who.body.tall()
	var at := Vector3(s.seat[2], s.seat[1], s.seat[0])
	who.body.play("idle", 0.2)
	who.body.global_transform = global_transform * Transform3D(Basis.IDENTITY, at + Vector3(0, 0.07 - 0.942 * tall, 0.02))
	var floor_y: float = float(s.floor) + 0.10
	if _wheel_node == null:
		_body(who)
		_pose_.mode = RowPose.SIT
		_pose_.headless = _first
		_pose_.weight = 1.0
		_pose_.knees = 0.35
		_pose_.lean = 0.05
		_pose_.twist = 0.35 + _rudder * 0.2
		for k in 2:
			_pose_.feet[k] = Vector3(at.x + (-0.15 if k == 0 else 0.15), floor_y, at.z - 0.42 * tall)
		# One hand on the tiller behind, the other on the knee.
		var grip := _motor_node.transform * MotorBoatMaker.grip_of(id)
		_pose_.left = grip + Vector3(-0.02, 0.05, -0.04)
		_pose_.right = at + Vector3(0.17, 0.17, -0.38)
		return
	if not is_instance_valid(_drive_pose) or _drive_pose.get_skeleton() != who.body.skeleton:
		if is_instance_valid(_drive_pose):
			_drive_pose.queue_free()
		_drive_pose = DrivePose.new()
		who.body.skeleton.add_child(_drive_pose)
	var p := _drive_pose
	p.on = true
	p.node = self
	p.weight = 1.0
	p.mode = RowPose.SIT
	p.headless = _first
	p.lean = 0.02
	p.knees = 0.14
	for k in 2:
		p.feet[k] = Vector3(at.x + (-0.12 if k == 0 else 0.12), floor_y, at.z - 0.45 * tall)
	var wheel := MotorBoatMaker.wheel_of(id)
	var turn := clampf(_rudder * 1.0, -1.0, 1.0)
	for k in 2:
		var a := (PI - 0.3 if k == 0 else 0.3) + turn
		p.rim[k] = wheel * Vector3(cos(a) * 0.175, sin(a) * 0.175, 0.0)
	p.wheel = wheel
