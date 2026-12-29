class_name Player
extends CharacterBody3D
## First-person player. Works with the AYN Thor's built-in gamepad, any controller,
## or keyboard + mouse.
##   Left stick / WASD  move           Right stick / mouse  look
##   A / Space          jump           L3 / Shift           sprint
##   Y / F              toggle fly     RT / E, LT / Q       fly up / down
##   R1 (in fly mode)   fly faster
##   Select / T         fast travel to the next town (handled in main.gd)
##   X / E              get on or off a vehicle, search furniture, doors and windows (searcher.gd, entry_menu.gd)
##   R3 / V             first or third person       D-pad left / C      man or woman
##   D-pad right / 1    pistol, axe, shovel, pry bar, pickaxe, fishing rod or empty hands
##   L1 / Q             shove a zombie away, or stomp on one that lies there (player_hands.gd)
##   RT, LT, B          use it: player_gun.gd, player_axe.gd, player_shovel.gd, player_pry_bar.gd, player_rod.gd
##   R1 / L             flashlight
##   A / Space at the side of a hole you dug climbs out of it
##   X / E or A / Space at a ladder takes hold of it; then left stick / W S climb, A / Space lets go (ladders.gd)
## Riding:
##   RT / W  gas        LT / S  brake, then reverse    Left stick / A D   steer
##   A / Space          handbrake                      Left stick / Up Down  lean (in the air)
##   D-pad up / G       bring the ATV here, at the water a canoe or kayak
## In a boat (boat.gd) the left stick paddles as well, and L3 / Shift paddles harder. X at one that lies on land takes its
## rope, B at one that floats.

const WALK_SPEED := 4.5
const SPRINT_SPEED := 8.0
const SNEAK_SPEED := 1.7
const SNEAK_LOW := 0.55              ## how much lower the head is then
const VIEW_HOLD := 0.35              ## seconds on R3 until it changes the view instead
const FLY_SPEED := 40.0
const FLY_FAST := 400.0
const JUMP := 5.0
const GRAVITY := 18.0
const STICK_LOOK := 2.6        # radians per second at full deflection
const MOUSE_LOOK := 0.0025

var flying := false
## Scripted movement for automated tests (stick-style vector, zero = use input).
var auto_move := Vector2.ZERO
var camera: Camera3D
var sight := 6000.0                 ## the camera sees this far, meters
var streamer: WorldStreamer
var vehicle: Vehicle                 ## what we are riding, or null
var hauling: Boat                    ## the boat whose rope we hold, or null
signal said(what: String)            ## something to tell the player
var skills := Skills.new()           ## how well they do things, player.skills.level("axe")
var health := BodyHealth.new()       ## each limb and its wounds
var stamina := Stamina.new(skills, health)       ## breath, and what they carry
var food: Nourishment:               ## what they ate, and how heavy they are
	get: return stamina.food
var mood: Mood:                      ## how bored and how sad they are
	get: return stamina.mood
var able := Abilities.new(skills, health, stamina)       ## what all that lets them do now
var sprinting := false
var hands_off := false               ## a menu is open while riding: nobody steers
var third_person := false
var outfits := {}                    ## kind of body -> what it wears
var _pitch := 0.0
var _shape: CollisionShape3D
var _ride_yaw := 0.0                 ## looking around while riding, relative to the vehicle
var _look_idle := 0.0
var _ride_tilt := Quaternion.IDENTITY
var _chase_yaw := 0.0
var _water_timer := 0.0
var _water_level := -INF
var _current := Vector3.ZERO
var gun: PlayerGun
var carry: Carry                     ## what they have on them
var axe: PlayerAxe
var shovel: PlayerShovel
var pry_bar: PlayerPryBar
var pickaxe: PlayerPickaxe
var rod: PlayerRod
var hands: PlayerHands               ## shoves and stomps
var lamp: SpotLight3D                ## the flashlight
var armor := func(_part: String) -> float: return 0.0      ## what a vest over the clothes stops: see Carry.armor()
var _belt := {"gun": true, "fire_axe": true, "shovel": true, "pry_bar": true, "pickaxe": true, "flashlight": true}      ## what of these they have, see keep_only()
var care := ClothesCare.new()        ## dirt, holes and patches of all they ever wore
var placing := false                 ## putting something down (Placer): no jumping, nothing else in the hands
var _hold_left := 0.0                ## seconds in which the player can still take hold of an edge to climb it
var sneaking := false                ## crouched: harder to see and to be heard
var _weapon_held := -1.0             ## ... and D-pad right
var _view_held := -1.0               ## seconds R3 has been down, or -1
var stoop := 0.0                     ## how much lower the head is than when standing up
var _low_for := 0                     ## physics steps under something low
var _low_shape: CapsuleShape3D        ## the player when ducking, see _way_ducked()
var _heading := Vector3.ZERO        ## where the stick wants to go, m/s
var daylight := 1.0                  ## how much of it there is around the player
var _dim := 1.0                      ## what it is becoming
var _dim_timer := 0.0
var view_kick := 0.0                 ## radians the camera is thrown up by a shot, for a moment
var body: Character                  ## what others see; drawn only in third person
var _climb := {}                     ## going through a window, see climb()
var crowd: ZombieCrowd               ## zombies that stand in the way
var ladder: Ladders                  ## ways up to the roofs, and being on one
var fences: FenceGates                ## knows the way over a fence
var _lift := 0.0                     ## what we stand on is drawn this much above what we collide with
var _lift_to := 0.0
var _lift_in := 0
var _solid_in := 0                   ## physics steps until we collide again after getting off
var _softly := false                 ## out of the fly mode: the first landing doesn't hurt
var _paces := 0.0                    ## walked, for the limp
var footing: Footing                 ## what they walk on and how loud that is
var _limp := 0.0                     ## how much lower the head is on the bad leg

const EYE := Vector3(0, 1.65, 0)
const TALL := 1.8
const STOOP := 0.60                  ## how far down the player ducks in a low tunnel
const SWIM_DEPTH := 1.25             ## deeper than this you float
const BEHIND := Vector3(0.45, 0.15, 2.7)   ## the camera in third person, from the eyes
const HARD_LANDING := 6.5            ## m/s: from this on it is worth telling
## Went through a window.
signal climbed
## Came down on the ground, so many m/s fast.
signal landed(fast: float)



func _ready() -> void:
	_setup_input()
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = TALL
	_shape.shape = cap
	_shape.position.y = 0.9
	add_child(_shape)
	camera = Camera3D.new()
	camera.position = EYE
	camera.fov = 75.0
	camera.near = 0.1
	camera.far = sight
	add_child(camera)
	lamp = SpotLight3D.new()
	lamp.position = Vector3(0.18, -0.16, 0.0)
	lamp.light_color = Color(1.0, 0.95, 0.84)
	lamp.light_energy = 3.2
	lamp.light_specular = 0.3
	lamp.spot_range = 26.0
	lamp.spot_attenuation = 0.9
	lamp.spot_angle = 38.0
	lamp.spot_angle_attenuation = 1.7
	lamp.visible = false
	camera.add_child(lamp)
	set_body(Character.PEOPLE[0])
	footing = Footing.new(self)
	floor_snap_length = 0.6
	collision_mask = 1 | FenceKit.OPEN_LAYER
	floor_max_angle = deg_to_rad(50)


static func _bind(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for e in events:
		InputMap.action_add_event(action, e)


static func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


static func _btn(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


static func _mouse(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e


static func _axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e


func _setup_input() -> void:
	if InputMap.has_action("move_forward"):
		return
	_bind("move_forward", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1)])
	_bind("move_back", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1)])
	_bind("move_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1)])
	_bind("move_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1)])
	_bind("look_left", [_axis(JOY_AXIS_RIGHT_X, -1)])
	_bind("look_right", [_axis(JOY_AXIS_RIGHT_X, 1)])
	_bind("look_up", [_axis(JOY_AXIS_RIGHT_Y, -1)])
	_bind("look_down", [_axis(JOY_AXIS_RIGHT_Y, 1)])
	_bind("jump", [_key(KEY_SPACE), _btn(JOY_BUTTON_A)])
	_bind("sprint", [_key(KEY_SHIFT), _btn(JOY_BUTTON_LEFT_STICK)])
	_bind("toggle_fly", [_key(KEY_F)])           # (on a gamepad: hold Y, see main.gd)
	_bind("fly_up", [_key(KEY_E), _axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
	_bind("fly_down", [_key(KEY_Q), _axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	_bind("fly_fast", [_key(KEY_CTRL), _btn(JOY_BUTTON_RIGHT_SHOULDER)])
	_bind("interact", [_key(KEY_E), _btn(JOY_BUTTON_X)])
	_bind("gas", [_key(KEY_W), _axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
	_bind("brake", [_key(KEY_S), _axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	_bind("lean_forward", [_key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1)])
	_bind("lean_back", [_key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1)])
	_bind("handbrake", [_key(KEY_SPACE), _btn(JOY_BUTTON_A)])
	_bind("toggle_view", [_key(KEY_V), _btn(JOY_BUTTON_RIGHT_STICK)])
	_bind("bring_vehicle", [_key(KEY_G), _btn(JOY_BUTTON_DPAD_UP)])
	_bind("sneak", [_key(KEY_CTRL)])     # (and a tap on R3)
	_bind("switch_body", [_key(KEY_C), _btn(JOY_BUTTON_DPAD_LEFT)])
	_bind("fire", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
	_bind("aim", [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	_bind("reload", [_key(KEY_R), _btn(JOY_BUTTON_B)])
	_bind("next_weapon", [_key(KEY_1), _btn(JOY_BUTTON_DPAD_RIGHT)])
	_bind("fire_mode", [_key(KEY_B)])          # (on a gamepad: hold D-pad right)
	_bind("shove", [_key(KEY_Q), _btn(JOY_BUTTON_LEFT_SHOULDER)])
	_bind("flashlight", [_key(KEY_L), _btn(JOY_BUTTON_RIGHT_SHOULDER)])
	_bind("toggle_mouse", [_key(KEY_ESCAPE)])
	# In menus. (Godot's own ui_ actions don't have the gamepad's buttons.)
	_bind("menu_yes", [_key(KEY_ENTER), _key(KEY_E), _btn(JOY_BUTTON_A), _btn(JOY_BUTTON_X)])
	_bind("menu_no", [_key(KEY_ESCAPE), _btn(JOY_BUTTON_B)])
	_bind("menu_up", [_key(KEY_UP), _key(KEY_W), _btn(JOY_BUTTON_DPAD_UP)])
	_bind("menu_down", [_key(KEY_DOWN), _key(KEY_S), _btn(JOY_BUTTON_DPAD_DOWN)])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(Vector2(event.relative.x, event.relative.y) * MOUSE_LOOK * (gun.look_rate() if gun != null and gun.zoom > 1.0 else 1.0))
	elif climbing() and not (ladder != null and ladder.on and (event.is_action_pressed("toggle_view") or event.is_action_pressed("flashlight"))):
		return
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("toggle_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("toggle_fly"):
		if vehicle == null:
			set_flying(not flying)
	elif event.is_action_pressed("interact"):
		if vehicle != null:
			get_off()
		elif not flying:
			if hauling != null:
				if hauling.can_board():
					get_on(hauling)
				else:
					let_go()
				return
			var v := vehicle_in_reach()
			if v != null:
				v.approach(self)
	elif event.is_action_pressed("sneak"):
		sneak(not sneaking)
	elif event is InputEventJoypadButton and event.is_action_pressed("toggle_view") and vehicle == null and not flying and not climbing():
		_view_held = 0.0
	elif event.is_action_pressed("toggle_view"):
		set_third_person(not third_person)
	elif event.is_action_pressed("reload") and rod != null and rod.out and rod.usable():
		rod.press()
	elif event.is_action_pressed("reload") and hauling != null:
		let_go()
	elif event.is_action_pressed("reload") and rope_in_reach() != null:
		haul(rope_in_reach())
	elif event.is_action_pressed("reload") and gun != null:
		gun.reload()
	elif event.is_action_pressed("next_weapon") and vehicle is Boat and rod != null:
		if rod.out:
			rod.put(false)
		elif _belt.has("rod") and rod.in_boat():
			take(rod)
		elif _belt.has("rod"):
			said.emit("Stop the boat first to fish.")
	elif event.is_action_pressed("next_weapon") and gun != null and gun.usable():
		_weapon_held = 0.0                   # a tap takes the next one, see _tap_or_hold
	elif event.is_action_pressed("fire_mode") and gun != null:
		gun.next_mode()
	elif event.is_action_pressed("flashlight") and not flying and not _belt.has("flashlight") and (gun == null or gun.light().is_empty()):
		said.emit("You have no flashlight on you.")
	elif event.is_action_pressed("flashlight") and not flying:
		lamp.visible = not lamp.visible
		shine()
		if gun != null:
			gun.bullets.noise("lamp", camera.global_position, -12.0)


## As bright as what they have for it: the light on the gun, or the best of their flashlights.
func shine(seconds := 0.0) -> void:
	var on_gun := gun.light() if gun != null else {}
	var bright := float(on_gun.get("light", 1.0))
	if on_gun.is_empty():
		var it := tool(Gear.TORCHES)
		if lamp.visible and seconds > 0.0:
			Stars.use(it, seconds / 3600.0)
		bright = Stars.good(it)
	lamp.light_energy = 3.2 * bright
	lamp.spot_range = 26.0 * lerpf(1.0, bright, 0.6)


## The best of these things that they have where the hands get to it, {} for none.
func tool(ids: Array) -> Dictionary:
	return Stars.best(carry.list, ids) if carry != null else {}


## Crouches, or stands up again.
func sneak(on: bool) -> void:
	sneaking = on and vehicle == null and not flying and not climbing() and not swimming() and hauling == null


## R3: a tap crouches, holding it changes the view. D-pad right: a tap takes the next weapon, holding it changes from single shots to bursts.
func _tap_or_hold(delta: float) -> void:
	if _weapon_held >= 0.0:
		_weapon_held += delta
		if _weapon_held >= VIEW_HOLD and gun.out:
			_weapon_held = -1.0
			gun.next_mode()
		elif not Input.is_action_pressed("next_weapon"):
			_weapon_held = -1.0
			next_weapon()
	if _view_held < 0.0:
		return
	_view_held += delta
	if _view_held >= VIEW_HOLD:
		_view_held = -1.0
		set_third_person(not third_person)
	elif not Input.is_action_pressed("toggle_view"):
		_view_held = -1.0
		sneak(not sneaking)


## Every gun, axe, shovel, pry bar, pickaxe, empty hands: what of these they have on them.
func next_weapon() -> void:
	var all := []
	for g: Dictionary in carry.guns() if carry != null else ([gun.item] if gun != null and not gun.item.is_empty() else []):
		all.append([gun, g])
	for a: Array in _arms().slice(1 if gun != null else 0):
		if _belt.has(a[0]):
			all.append([a[1], {}])
	var now := all.size()
	for q in all.size():
		if all[q][0].out and (all[q][0] != gun or is_same(all[q][1], gun.item)):
			now = q
	var to := (now + 1) % (all.size() + 1)
	for a: Array in _arms():
		a[1].put(false)
	if to < all.size():
		if all[to][0] == gun:
			gun.wield(all[to][1])
		all[to][0].put(true)


## This tool into the hands, and what was in them away.
func take(tool: Node) -> void:
	for a: Array in _arms():
		a[1].put(a[1] == tool)


func _jumps() -> bool:
	return not placing and Input.is_action_just_pressed("jump")


func _arms() -> Array:
	return [["gun", gun], ["fire_axe", axe], ["shovel", shovel], ["pry_bar", pry_bar], ["pickaxe", pickaxe], ["rod", rod]].filter(func(a): return a[1] != null)


## What they no longer have can't be in their hands.
func keep_only(what: Carry) -> void:
	_belt = {}
	for id: String in Carry.TOOLS:
		if what.has(id) and id != "pistol":
			_belt[id] = true
	armor = what.armor
	# Others do as well: a folding shovel digs, a headlamp shines.
	for id: String in Gear.DIGS:
		if Items.has(what.list, id):
			_belt["shovel"] = true
	for id: String in Tackle.RODS:
		if Items.has(what.list, id):
			_belt["rod"] = true
	for id: String in Gear.TORCHES:
		if Items.has(what.list, id):
			_belt["flashlight"] = true
	var guns := what.guns()
	if not guns.is_empty():
		_belt["gun"] = true
	if gun != null:
		if guns.any(func(g): return is_same(g, gun.item)):
			gun.refresh()
		else:                            # the one in the hands is gone: another one, but it stays where it is
			var was := gun.out and gun.item.is_empty() == false
			gun.wield(guns[0] if not guns.is_empty() else {})
			if was:
				gun.put(false)
	for a: Array in _arms():
		if a[1].out and not _belt.has(a[0]):
			a[1].put(false)
	if lamp != null and lamp.visible and not _belt.has("flashlight") and (gun == null or gun.light().is_empty()):
		lamp.visible = false


## In a sewer or a bunker?
func underground() -> bool:
	return streamer != null and streamer.under.inside


func swimming() -> bool:
	return _water_level - global_position.y > 0.8


func set_body(kind: String) -> void:
	if body != null:
		body.queue_free()
	body = Character.create(kind, outfits.get(kind))
	body.visible = false
	add_child(body)
	if gun != null:
		gun.dress()
	if axe != null:
		axe.dress()
	if shovel != null:
		shovel.dress()
	if pry_bar != null:
		pry_bar.dress()
	if pickaxe != null:
		pickaxe.dress()
	if rod != null:
		rod.dress()
	if hands != null:
		hands.dress()


## Puts on these clothes (see Wardrobe). Call dress_arms() afterward for first person.
func wear(outfit: Dictionary) -> void:
	outfits[body.kind] = outfit
	body.wear(outfit)


func dress_arms() -> void:
	for tool in [gun, axe, shovel, pry_bar, pickaxe, rod, hands]:
		if tool != null:
			tool.arms.sleeves_of(body)
	if hands != null:
		hands.dress_leg()


func set_flying(on: bool) -> void:
	_end_climb()
	flying = on
	_softly = true
	velocity = Vector3.ZERO
	# No collision while flying so you can cross the map freely.
	collision_mask = 0 if on else 1 | FenceKit.OPEN_LAYER


func set_look(yaw: float, pitch: float) -> void:
	rotation.y = yaw
	_pitch = clampf(pitch, -1.5, 1.5)
	camera.rotation.x = _pitch


func look_pitch() -> float:
	return _pitch


## Recoil: turns the view a little for good.
func nudge(d: Vector2) -> void:
	rotation.y += d.x
	_pitch = clampf(_pitch + d.y, -1.5, 1.5)


func _look(d: Vector2) -> void:
	if vehicle != null:
		_ride_yaw = clampf(_ride_yaw - d.x, -PI, PI)
		_pitch = clampf(_pitch - d.y, -1.2, 1.0)
		_look_idle = 0.0
		return
	rotation.y -= d.x
	_pitch = clampf(_pitch - d.y, -1.5, 1.5)
	camera.rotation.x = _pitch


## The nearest vehicle close enough to get on, or null.
func vehicle_in_reach() -> Vehicle:
	var best: Vehicle = null
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		var d := v.gap(global_position)
		if d < v.reach and (best == null or d < best.gap(global_position)):
			best = v
	return best


## A floating boat we look at and could pull instead of getting in.
func rope_in_reach() -> Boat:
	if vehicle != null or hauling != null or flying or climbing():
		return null
	var b := vehicle_in_reach() as Boat
	if b == null or not b.can_board():
		return null
	var to := (b.global_transform * b.to_local(eyes()).clamp(Vector3(0, 0, -b.half), Vector3(0, 0, b.half)) - eyes()).normalized()
	return b if to.dot(-camera.global_basis.z) > 0.5 else null


## Take the rope of a boat: it follows wherever we go.
func haul(b: Boat) -> void:
	hauling = b
	b.take_rope(self)


func let_go(why := "") -> void:
	if hauling == null:
		return
	if is_instance_valid(hauling):
		hauling.drop_rope()
	hauling = null
	if why != "":
		said.emit(why)


func get_on(v: Vehicle) -> void:
	let_go()
	vehicle = v
	velocity = Vector3.ZERO
	_solid_in = 0
	_shape.disabled = true
	_ride_yaw = 0.0
	_pitch = 0.0
	_ride_tilt = Quaternion.IDENTITY
	_chase_yaw = v.heading()
	v.mount_rider(self)
	if not v.crashed.is_connected(_on_crash):
		v.crashed.connect(_on_crash)
	set_third_person(third_person)


func _on_crash(change: float) -> void:
	if vehicle != null:
		health.crash(change, vehicle.belted, "a crash with the %s" % vehicle.title.get_slice(" (", 0))


## Physical work: costs so much breath (of 100) and trains the body, unless there is none left.
func exert(breath: float, strength := 0.0, fitness := 0.0) -> void:
	if stamina.step() < 4:
		skills.gain("strength", strength)
		skills.gain("fitness", fitness)
	stamina.spend(breath)


## What a fight does to the muscles that do the work: `parts` of the body, each with its share. Those who are strong and
## fit, or know the weapon well (`skill`), feel little of it.
func strain(much: float, parts: Dictionary, skill := "") -> void:
	much *= able.strain(skill)
	for part: String in parts:
		health.tire(part, much * float(parts[part]))


## Step off beside the vehicle, on whichever side has room, or to a place in it.
func get_off(to := Vector3.INF) -> void:
	var v := vehicle
	if v == null:
		return
	var yaw := v.heading()
	var side := Basis(Vector3.UP, yaw)
	var spot := v.global_position + Vector3.UP * 1.2
	var up := v.way_out() if to == Vector3.INF else Vector3.INF
	if up != Vector3.INF:
		spot = up
	for off: Vector3 in (v.step_offs() if to == Vector3.INF and up == Vector3.INF else []):
		var p := v.global_position + side * off
		var s := v.streamer.surface_at(v.streamer.to_world(p), v.global_position.y + 0.6)
		var floor_y: float = maxf(s[0], v.global_position.y - 0.4) if not s.is_empty() else v.global_position.y
		p.y = floor_y + 0.1
		if fits(p) and _clear_path(v.global_position + Vector3.UP * 0.9, p + Vector3.UP * 0.9, v):
			spot = p
			break
	if to != Vector3.INF:
		spot = to
	vehicle = null
	v.release_rider()
	_solid_in = 3
	global_position = spot
	velocity = Vector3(v.linear_velocity.x, 0, v.linear_velocity.z) * 0.3
	body.transform = Transform3D.IDENTITY
	camera.fov = 75.0
	camera.position = EYE
	set_look(yaw + _ride_yaw if to == Vector3.INF else yaw + PI, _pitch if to == Vector3.INF else 0.0)


## Is there room to stand?
func fits(feet: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.95)
	q.collision_mask = 1 | FenceKit.OPEN_LAYER
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _clear_path(a: Vector3, b: Vector3, v: Vehicle) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | FenceKit.OPEN_LAYER, [get_rid(), v.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func set_third_person(on: bool) -> void:
	third_person = on
	if vehicle != null and vehicle.has_method("set_first_person"):
		vehicle.call("set_first_person", not on)
	elif vehicle == null and not on:
		camera.position = EYE


## Where the eyes are, also in third person: higher on a curb, lower in a tunnel.
func eyes() -> Vector3:
	return global_transform * (EYE + Vector3.UP * (_lift - stoop))


## Move the body to match, and in third person hold the camera behind it.
func _show_body() -> void:
	if vehicle != null and vehicle.shows_player:
		body.visible = true
		vehicle.pose_player(self)
		return
	body.visible = third_person and vehicle == null and not flying
	var on_ground := is_on_floor() and not climbing() and not flying
	# Roads and sidewalks are drawn a little above the ground we collide with.
	_lift_in -= 1
	if _lift_in <= 0:                    # (every fourth step: that is a few centimeters of walking)
		_lift_in = 4
		_lift_to = 0.0
		if on_ground and vehicle == null and streamer != null and not underground():
			var s := streamer.surface_at(streamer.to_world(global_position), global_position.y + 0.5)
			if not s.is_empty():
				_lift_to = clampf(float(s[0]) - global_position.y, 0.0, 0.3)
	var lift := _lift_to if on_ground and vehicle == null else 0.0
	_lift = lerpf(_lift, lift, 0.3)
	if not body.visible:
		if vehicle == null:
			camera.position = EYE + Vector3.UP * (_lift - stoop - _limp)
		return
	var local := global_transform.basis.inverse() * Vector3(velocity.x, 0, velocity.z)
	var speed := local.length()
	if ladder != null and ladder.on:
		ladder.pose(body)
	elif climbing():
		body.play("vault", 0.12, able.climb())
	elif hands != null and hands.body_move() != "":
		pass                                 # (PlayerHands began it)
	elif swimming():
		if speed > 0.5:
			body.pace("swim", speed)
		else:
			body.play("tread", 0.3)
	elif on_ground or _water_level > global_position.y:
		var bad := "l" if health.leg("l") < health.leg("r") else "r"
		if stoop > 0.3:
			if speed < 0.15:
				body.play("sneak", 0.25)
			else:
				body.pace("creep", speed)
		elif speed < 0.15 and stamina.winded:
			body.play("winded", 0.35)
		elif speed >= 0.15 and speed < 3.2 and health.leg(bad) < 0.7 and local.z < 0.3 * speed:
			body.pace("limp_" + bad, speed)
		else:
			body.go(speed, local.z > 0.3 * speed)
	elif velocity.y > 1.0 or velocity.y < -3.0:
		body.play("fall", 0.25)
	if hauling != null:
		hauling.pose_hauler(self)
	if not _climb.is_empty():
		# The head is as low as the window; the feet go over the sill.
		lift = maxf(float(_climb.low) - 0.25 - global_position.y, 0.0) * sin(clampf(float(_climb.at) / 1.3, 0.0, 1.0) * PI)
	body.position.y = lerpf(body.position.y, lift - (0.0 if body.moves.assigned_animation in ["sneak", "creep"] else stoop * 0.6), 0.4)
	# With empty hands the body turns to where it goes when it goes sideways.
	var turned := 0.0
	if on_ground and speed > 0.4 and hands != null and hands._in_hands() == null and not hands.busy():
		var ahead := local if local.z < 0.3 * speed else -local
		turned = clampf(atan2(-ahead.x, -ahead.z), -1.1, 1.1)
	if hauling == null and not (ladder != null and ladder.on):
		body.rotation.y = lerp_angle(body.rotation.y, turned, 0.2)
	var from := eyes()
	var to := from + camera.global_transform.basis * BEHIND
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()])
	q.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		to = from.lerp(hit.position, 0.88)
	camera.global_position = to


func _ride(delta: float) -> void:
	var v := vehicle
	v.gas = Input.get_action_strength("gas")
	v.brake = Input.get_action_strength("brake")
	v.steer_input = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	v.lean = Input.get_action_strength("lean_forward") - Input.get_action_strength("lean_back")
	v.handbrake = Input.is_action_pressed("handbrake")
	if v is Boat:
		(v as Boat).hard = Input.is_action_pressed("sprint") and not stamina.winded
	if auto_move != Vector2.ZERO:
		v.gas = maxf(-auto_move.y, 0.0)
		v.brake = maxf(auto_move.y, 0.0)
		v.steer_input = -auto_move.x
	if v is Boat and rod != null and rod.out:
		# The hands are on the rod.
		v.gas = 0.0
		v.brake = 0.0
		v.steer_input = 0.0
		v.lean = 0.0
		v.handbrake = false
		(v as Boat).hard = false
	if hands_off:
		v.gas = 0.0
		v.brake = 0.0
		v.steer_input = 0.0
		v.lean = 0.0
		v.handbrake = true
	# Look straight ahead again a moment after the player stops looking around.
	_look_idle += delta
	if _look_idle > v.look_back and v.speed > 2.0:
		_ride_yaw = lerpf(_ride_yaw, 0.0, 1.0 - exp(-delta * 3.0 * v.hold_view))
		_pitch = lerpf(_pitch, 0.0, 1.0 - exp(-delta * 3.0 * v.hold_view))
	follow_vehicle(delta)


## Keep the player on the seat and place the camera.
func follow_vehicle(delta: float) -> void:
	var v := vehicle
	var yaw := v.heading()
	var xf := v.global_transform
	global_position = xf * v.seat
	rotation.y = yaw
	var fast := clampf(v.speed / v.top_speed, 0.0, 1.0)
	camera.fov = lerpf(camera.fov, 75.0 + 12.0 * fast * fast, 1.0 - exp(-delta * 4.0))
	if not third_person:
		# The head follows only part of the vehicle's pitch and roll, and smooths the bumps.
		var level := Basis(Vector3.UP, yaw)
		var tilt := (level.inverse() * xf.basis.orthonormalized()).get_rotation_quaternion()
		_ride_tilt = _ride_tilt.slerp(Quaternion.IDENTITY.slerp(tilt, 0.55), 1.0 - exp(-delta * 9.0))
		var head := level * Basis(_ride_tilt)
		camera.global_transform = Transform3D(head * Basis.from_euler(Vector3(_pitch - 0.12, _ride_yaw, 0)), xf * v.eye)
		return
	# Chase camera: swings round behind the way we are going, and stays out of walls and hills.
	_chase_yaw = lerp_angle(_chase_yaw, yaw, 1.0 - exp(-delta * 4.5))
	var dir := Basis.from_euler(Vector3(_pitch - 0.16, _chase_yaw + _ride_yaw, 0))
	var from := xf.origin + Vector3.UP * (v.chase.y + 0.2)
	var skip: Array[RID] = [get_rid(), v.get_rid()]
	var far := v.chase.z + 1.2 * fast
	if v.tow != null:
		skip.append(v.tow.get_rid())
		from.y += 0.9
		far += 3.6                       # over what it pulls
	var to := from + dir * Vector3(0, 0, far)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, skip)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		to = from.lerp(hit.position, 0.9)
	var s := v.streamer.surface_at(v.streamer.to_world(to), to.y)
	if not s.is_empty():
		to.y = maxf(to.y, float(s[0]) + 0.35)
	if v.water_depth > 0.0:
		to.y = maxf(to.y, v._water_level + 0.35)
	camera.global_transform = Transform3D(dir, to)


func climbing() -> bool:
	return not _climb.is_empty() or (ladder != null and ladder.on)


## Are the hands on a ladder, a paddle or a rope?
func ladder_hands() -> bool:
	return (ladder != null and ladder.on) or hauling != null or (vehicle != null and vehicle.shows_player)


## Go through a window (or over a fence, FenceGates.way_over()): up to it, over the sill and down on the other side. `way`: Openings.way_through().
func climb(way: Dictionary) -> void:
	var dir: Vector3 = way.way
	var hole: Vector3 = way.hole
	var feet: Vector3 = way.feet
	# From high up, let go below the sill and fall the rest.
	feet.y = maxf(feet.y, float(way.low) - 1.4)
	_climb = {"at": 0.0, "low": way.low, "yaw": atan2(-dir.x, -dir.z), "from_yaw": rotation.y, "from_pitch": _pitch,
		"path": [global_position + EYE, hole - dir * 0.30, hole + dir * 0.25, feet + EYE + Vector3.UP * 0.02]}
	velocity = Vector3.ZERO
	_shape.disabled = true
	exert(4.0, 12.0, 8.0)
	skills.gain("nimble", 2.0)
	if streamer != null and not streamer.origin_shifted.is_connected(_shift_climb):
		streamer.origin_shifted.connect(_shift_climb)


const CLIMB_TIMES := [0.0, 0.45, 0.85, 1.3]     ## when the head is at each place of the path

## Pull yourself up at the side of a hole. False if there is nothing to climb here.
func climb_out(way: Vector3) -> bool:
	if streamer == null or not streamer.digs.is_open(global_position):
		return false
	way = Vector3(way.x, 0, way.z).normalized()
	var feet := global_position
	var over := feet.y + LEDGE + 0.2
	for q in 10:
		var off := 0.4 + 0.14 * q
		var s := streamer.surface_at(streamer.to_world(feet + way * off), over)
		if s.is_empty() or float(s[0]) > feet.y + LEDGE:
			return false
		if float(s[0]) < feet.y + 0.6 or (s[1] as Vector3).y < 0.55:
			continue                         # the bottom, or the wall
		var top := feet + way * (off + 0.1)
		top.y = float(s[0]) + 0.06
		var over_head := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.9, feet + Vector3.UP * (top.y - feet.y + 1.0), 1, [get_rid()])
		var hole := feet + way * (off - 0.25) + Vector3.UP * (top.y - feet.y + 0.7)
		# (Not through the wall or the floor of a house: a basement is a hole in the ground too.)
		var free := _clear(feet + Vector3.UP * 0.9, hole - way * 0.3) and _clear(hole - way * 0.3, hole + way * 0.25) and _clear(hole + way * 0.25, top + EYE) \
			and _clear(feet + Vector3.UP * 0.9, Vector3(feet.x, hole.y, feet.z)) and _clear(Vector3(feet.x, hole.y, feet.z), top + Vector3.UP * 0.75)
		if free and _room_at(top) and get_world_3d().direct_space_state.intersect_ray(over_head).is_empty():
			climb({"way": way, "hole": hole, "feet": top, "low": top.y + 0.25})
			return true
	return false


const STEP := 0.38
const LEDGE := 2.1                   ## how high up the player gets a hold

func _room_at(feet: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = TALL
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.98)
	q.collision_mask = 1 | FenceKit.OPEN_LAYER
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Is there room to come up by so many meters? Only what is over the head counts: leaning on the side of a
## hole is no reason to stay down.
func room_above(up: float) -> bool:
	var space := get_world_3d().direct_space_state
	for off: Vector2 in [Vector2.ZERO, Vector2(0.12, 0), Vector2(-0.12, 0), Vector2(0, 0.12), Vector2(0, -0.12)]:
		var from := global_position + Vector3(off.x, 0.9, off.y)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * (TALL - stoop - 0.9 + up), 1, [get_rid()])).is_empty():
			return false
	return true


## Dirt was put down where the player stands: come up with it.
func lift_out() -> void:
	if vehicle != null or flying or streamer == null:
		return
	var highest := global_position.y
	for off: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
		var s := streamer.surface_at(streamer.to_world(global_position + Vector3(off.x, 0, off.y)), global_position.y + 0.7)
		if not s.is_empty() and float(s[0]) < global_position.y + 0.8:
			highest = maxf(highest, float(s[0]) + 0.03)
	global_position.y = highest


## In tunnels and basements there is less light on what the player holds, and on everybody down there.
func _see_daylight(delta: float) -> void:
	_dim_timer -= delta
	if _dim_timer <= 0.0:
		_dim_timer = 0.2
		_dim = clampf(streamer.daylight_at(eyes()), 0.05, 1.0) if streamer != null and not flying else 1.0
	if absf(_dim - daylight) > 0.004:
		daylight = move_toward(daylight, _dim, delta * 2.5)
		RenderingServer.global_shader_parameter_set("daylight", daylight)


func _climb_on(delta: float) -> void:
	_climb.at += delta
	var t: float = _climb.at
	var path: Array = _climb.path
	var leg := 0
	while leg < 2 and t > CLIMB_TIMES[leg + 1]:
		leg += 1
	var f := clampf((t - CLIMB_TIMES[leg]) / (CLIMB_TIMES[leg + 1] - CLIMB_TIMES[leg]), 0.0, 1.0)
	var p: Vector3 = (path[leg] as Vector3).lerp(path[leg + 1], f if leg == 1 else (f * (2.0 - f) if leg == 0 else f * f * (3.0 - 2.0 * f)))
	global_position = p - EYE
	velocity = Vector3.ZERO
	var turn := smoothstep(0.0, 0.4, t)
	if turn < 1.0:
		rotation.y = lerp_angle(_climb.from_yaw, _climb.yaw, turn)
		_pitch = lerpf(_climb.from_pitch, -0.12, turn)
	camera.rotation.z = sin(clampf(t / 1.3, 0.0, 1.0) * PI) * 0.10
	if t >= CLIMB_TIMES[3]:
		_end_climb()
		climbed.emit()


func _end_climb() -> void:
	if ladder != null:
		ladder.leave()
	if not _climb.is_empty():
		_climb = {}
		_shape.disabled = vehicle != null
		camera.rotation.z = 0.0


func _shift_climb(shift: Vector3) -> void:
	if not _climb.is_empty():
		_climb.path = (_climb.path as Array).map(func(p): return p - shift)
		_climb.low -= shift.y


func _physics_process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO:
		# Finer when looking down the sights.
		_look(stick * STICK_LOOK * delta * (gun.look_rate() if gun != null else 1.0))
	if hauling != null and (not is_instance_valid(hauling) or flying or climbing()):
		let_go()
	_tap_or_hold(delta)
	if sneaking and (vehicle != null or flying or climbing() or swimming() or hauling != null):
		sneaking = false
	_duck(delta)
	if ladder != null and ladder.on:
		ladder.move(delta)
	elif climbing():
		_climb_on(delta * able.climb())
	else:
		_move(delta)
	footing.tread(delta)
	if vehicle == null:
		camera.rotation.x = _pitch + view_kick
		_hobble(delta)
	_see_daylight(delta)
	_show_body()


## The head sinks with every step on a leg that hurts.
func _hobble(delta: float) -> void:
	var bad := 1.0 - minf(health.leg("l"), health.leg("r"))
	var fast := Vector2(velocity.x, velocity.z).length()
	var sink := 0.0
	if bad > 0.12 and fast > 0.4 and is_on_floor() and not climbing():
		_paces += fast * delta / 1.25
		sink = maxf(sin(_paces * TAU), 0.0) * minf(bad, 0.7) * 0.11
	_limp = lerpf(_limp, sink, 1.0 - exp(-delta * 12.0))
	if _climb.is_empty():
		camera.rotation.z = _limp * (0.35 if health.leg("l") < health.leg("r") else -0.35)


func _move(delta: float) -> void:
	sprinting = false
	if vehicle != null:
		_ride(delta)
		return
	if _solid_in > 0:
		# The jump from the seat to the ground would count as a very fast move and send the
		# vehicle flying, so let it pass before becoming solid again.
		_solid_in -= 1
		_shape.disabled = _solid_in > 0
		return
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if auto_move != Vector2.ZERO:
		move = auto_move
	if flying:
		var speed := FLY_FAST if Input.is_action_pressed("fly_fast") else FLY_SPEED
		var dir := camera.global_transform.basis * Vector3(move.x, 0, move.y)
		dir.y += Input.get_action_strength("fly_up") - Input.get_action_strength("fly_down")
		velocity = dir.limit_length(1.0) * speed
		global_position += velocity * delta
		return
	var aiming := gun != null and gun.aim > 0.5
	if sneaking and move.length() > 0.3 and Input.is_action_just_pressed("sprint"):
		sneaking = false
	sprinting = Input.is_action_pressed("sprint") and not sneaking and move.length() > 0.3 and not aiming and hauling == null and able.can_sprint()
	var speed := SPRINT_SPEED * able.sprint() if sprinting else (SNEAK_SPEED if sneaking else WALK_SPEED) * able.walk() * (able.aim_walk() if aiming else 1.0)
	if hands != null:
		speed *= hands.slows()
	_hold_left = 0.2 if is_on_floor() or is_on_wall() else _hold_left - delta
	var depth := _water_depth(delta)
	speed *= lerpf(1.0, 0.5, clampf(depth / SWIM_DEPTH, 0.0, 1.0))
	if hauling != null:
		speed = minf(speed, lerpf(3.2, WALK_SPEED, hauling.afloat) * able.pull())
	var wish := (transform.basis * Vector3(move.x, 0, move.y)) * speed + _current * clampf(depth - 0.3, 0.0, 1.0)
	if hauling != null:
		# Not farther than the rope lets us, if the boat is stuck.
		var away := global_position - hauling.global_transform * hauling._cleat()
		away.y = 0.0
		if away.length() > Boat.ROPE + 0.8 and wish.dot(away) > 0.0:
			wish -= away.normalized() * wish.dot(away.normalized()) * clampf((away.length() - Boat.ROPE - 0.8) / 2.0, 0.0, 0.85)
	if crowd != null:
		wish = crowd.press(wish)
	_heading = Vector3(wish.x, 0, wish.z)
	velocity.x = wish.x
	velocity.z = wish.z
	if depth > SWIM_DEPTH:
		# Float with the head above water.
		velocity.y = move_toward(velocity.y, clampf((depth - SWIM_DEPTH) * 4.0, 0.0, 2.5), GRAVITY * delta)
		if _jumps():
			velocity.y = JUMP * 0.8
	elif _hold_left > 0.0 and _jumps() and climb_out(wish if move != Vector2.ZERO else -transform.basis.z):
		return
	elif is_on_floor():
		if _jumps():
			var way := fences.way_over() if fences != null else {}
			if not way.is_empty():
				climb(way)
				return
			if sneaking:
				sneaking = false         # up first
				return
			velocity.y = JUMP * able.jump()
			exert(1.5, 1.0, 2.0)
	else:
		velocity.y -= GRAVITY * delta * (0.25 if depth > SWIM_DEPTH - 0.25 else 1.0)
	var before := global_position
	var free := _whole(before)
	var fall := velocity if not is_on_floor() else Vector3.ZERO
	move_and_slide()
	if is_on_floor():
		# What counts is how fast they go into the ground: sliding down a dune into its foot is no fall.
		var fell := -fall.dot(get_floor_normal())
		if fell > HARD_LANDING and not _softly and _water_level - global_position.y < 0.9:
			landed.emit(fell)
		_softly = false
	if is_on_wall() and velocity.y < 1.0 and move != Vector2.ZERO and streamer != null and (streamer.digs.is_open(global_position) or underground()):
		_step_up(Vector3(wish.x, 0, wish.z).normalized() * 0.10)
	if free:
		_not_through(before)


## Walls and floors are thin sheets: squeezed between two of them (jumping on a stairway, say) the
## physics may push somebody out on the wrong side. Back to where they were, then.
func _not_through(before: Vector3) -> void:
	var now := global_position
	if now.is_equal_approx(before) or _went(before, now):
		return
	velocity.y = minf(velocity.y, 0.0)
	for to: Vector3 in [Vector3(before.x, now.y, before.z), Vector3(now.x, before.y, now.z)]:
		if _went(before, to):
			global_position = to
			return
	global_position = before


## Can somebody get from a to b with nothing between, neither on the way nor in them then?
func _went(a: Vector3, b: Vector3) -> bool:
	var middle := Vector3.UP * (TALL - stoop) * 0.5
	return _clear(a + middle, b + middle) and _whole(b)


## Is there no wall and no floor in the middle of somebody who stands at p?
func _whole(p: Vector3) -> bool:
	return _clear(p + Vector3.UP * 0.25, p + Vector3.UP * (TALL - stoop - 0.08))


func _clear(a: Vector3, b: Vector3) -> bool:
	if a.is_equal_approx(b):
		return true
	var q := PhysicsRayQueryParameters3D.create(a, b, collision_mask, [get_rid()])
	q.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The bottom of a hole or tunnel is never even: get over lumps no higher than a step.
func _step_up(way: Vector3) -> void:
	for step: float in [STEP, STEP * 0.5]:
		var high := global_transform.translated(Vector3.UP * step)
		if test_move(global_transform, Vector3.UP * step) or test_move(high, way):
			continue
		var down := KinematicCollision3D.new()
		if test_move(high.translated(way), Vector3.DOWN * step, down) and down.get_normal().y > 0.55:
			var rise := step - down.get_travel().length()
			if rise > 0.01:
				global_position += way + Vector3.UP * (rise + 0.005)
		return


## Duck where a tunnel is too low to stand, a step ahead already.
func _duck(delta: float) -> void:
	var want := 0.0
	if streamer != null and vehicle == null and not flying and not climbing() and streamer.digs.is_open(global_position):
		var ahead := _way_ducked(_heading.limit_length(0.5))      # (not the velocity: a low ceiling has stopped that)
		var side := ahead.cross(Vector3.UP).normalized() * 0.2
		var space := get_world_3d().direct_space_state
		for off: Vector3 in ([Vector3.ZERO, ahead * 0.5, ahead, ahead + side, ahead - side] if ahead.length_squared() > 0.0004 else [Vector3.ZERO]):
			var from := global_position + off + Vector3.UP * 0.9
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP, 1, [get_rid()]))
			if not hit.is_empty() and (hit.normal as Vector3).y < 0.0 and not (hit.collider as Node).is_in_group("furniture"):
				want = maxf(want, TALL + 0.06 - 0.9 - from.distance_to(hit.position))
		# The edge of a hole in a wall is thinner than that: they feel it.
		for q in get_slide_collision_count():
			var c := get_slide_collision(q)
			var up := c.get_position().y - global_position.y
			if _heading.length_squared() > 0.01 and up > 1.0 and c.get_normal().y < -0.3 and not (c.get_collider() as Node).is_in_group("furniture"):
				want = maxf(want, maxf(TALL + 0.10 - up, stoop + 0.05))
	if sneaking:
		want = maxf(want, SNEAK_LOW)
	want = clampf(want, 0.0, STOOP)
	# (Not for what is there only for a moment, when brushing past the end of something.)
	_low_for = _low_for + 1 if want > stoop else 0
	if want == stoop or (want > stoop and _low_for < 4):
		return
	if want < stoop and test_move(global_transform, Vector3.UP * minf(stoop - want, 0.05)):
		return
	stoop = move_toward(stoop, want, delta * (3.5 if want > stoop else 1.5))
	var cap: CapsuleShape3D = _shape.shape
	cap.height = TALL - stoop
	_shape.position.y = cap.height * 0.5


## How far on somebody who ducks gets: not into walls and furniture, whose insides look like low ceilings.
func _way_ducked(way: Vector3) -> Vector3:
	if way.length_squared() < 0.0004:
		return Vector3.ZERO
	if _low_shape == null:
		_low_shape = CapsuleShape3D.new()
		_low_shape.radius = 0.22
		_low_shape.height = TALL - STOOP - 0.25
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _low_shape
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var gone := Vector3.ZERO
	# (Twice: along a wall if there is one in the way.)
	for n in 2:
		# (Its feet are 0.2 m up: the ground in tunnels is uneven.)
		q.transform = Transform3D(Basis.IDENTITY, global_position + gone + Vector3.UP * (0.2 + _low_shape.height * 0.5))
		q.motion = way
		var part := space.cast_motion(q)
		if part.is_empty():
			return gone
		gone += way * part[0]
		if part[0] >= 1.0 or n == 1:
			break
		q.transform.origin += way * part[1]
		q.motion = Vector3.ZERO
		var rest := space.get_rest_info(q)
		if rest.is_empty():
			break
		var nrm := Vector3(rest.normal.x, 0.0, rest.normal.z)
		if nrm.length_squared() < 0.01:
			break
		way = (way * (1.0 - part[0])).slide(nrm.normalized())
	return gone


## How deep the feet are under water. Also keeps the current, which carries swimmers along.
func _water_depth(delta: float) -> float:
	if streamer == null:
		return 0.0
	_water_timer -= delta
	if _water_timer <= 0.0:
		_water_timer = 0.15
		var wt := streamer.water_at(streamer.to_world(global_position))
		if underground():
			wt = PackedFloat32Array()            # (that is a river over their head)
		_water_level = -INF if wt.is_empty() else wt[0]
		_current = Vector3.ZERO if wt.is_empty() else Vector3(wt[1], 0.0, wt[2])
	return maxf(_water_level - global_position.y, 0.0)
