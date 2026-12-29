class_name PlayerHands
extends Node3D
## Shoving zombies away, with whatever is in the hands, and stomping on those that lie there, as in Project Zomboid.
## A shove does no harm, but it makes them stagger or fall: the stronger and the less tired the player, the more often.
## A boot does, most of all on the head, and keeps them down.
##   L1 / Q             shove; at one that lies in front with none standing there: stomp
##   RT / left mouse    the same with empty hands

const REACH := 1.45                  ## meters, from the middle of one to the middle of the other
const WIDE := 0.55                   ## cosine of how far beside the way one looks they may be
const MOST := 3                      ## so many are pushed at once, those after the first less hard
const LANDS := 0.34                  ## how far through the shove the hands arrive, as in moves.py
const SHOVE := 0.62                  ## seconds
const STOMP := 0.85
const STOMPS := 0.46
const BOOT := 1.15                   ## how far away the head may be to step on it
const FALLS := 0.12                  ## chance that it falls, and more with every level of strength
const FALLS_STRONG := 0.05
const FALLS_BEHIND := 0.28           ## more if it is pushed in the back, ...
const FALLS_REELING := 0.20          ## ... or still staggers
const HEAVY := {"zombie_big": 0.5}
const BREATH := {"shove": 1.6, "stomp": 2.4}
const KICK := 27.0                   ## joules of a stomp by somebody of average strength with bare feet and all their weight
const HURTS_FOOT := 0.12             ## chance that stomping without shoes hurts

## Like PlayerAxe.landed.
signal landed(report: Dictionary)
## The hands arrived: how many they pushed, and how many of those fell.
signal shoved(count: int, fell: int)

var player: Player
var bullets: Bullets
var placer: Placer                   ## while it puts something down, the trigger is its own
var arms: Character                  ## first person, for empty hands
var leg: Character                   ## and the leg that stomps
var move := ""                       ## "shove", "stomp" or "struck", while it goes on
var _near_hold: HoldLayer
var _far_hold: HoldLayer
var _eyes := Vector3.ZERO
var _time := 0.0                     ## 0 to 1 through the move
var _rate := 1.0
var _landed := true
var _tool: Node3D                    ## what is in the hands during it
var _target: ZombieShow
var _pressed := false
var _kick := 0.0
var _sound: AudioStreamPlayer
static var _legs := {}               ## look -> its legs alone


func setup(p: Player, b: Bullets) -> void:
	player = p
	bullets = b
	p.hands = self
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = -9.0
	add_child(_sound)
	dress()


## Again after the player changed bodies.
func dress() -> void:
	for old: Character in [arms, leg]:
		if old != null:
			old.queue_free()
	arms = Character.create(player.body.kind, player.body.outfit)
	arms.only_arms()
	add_child(arms)
	arms.top_level = true
	arms.visible = false
	_near_hold = HoldLayer.on(arms)
	_near_hold.weight = 1.0
	_near_hold.hold("shove")
	var in_arms := arms.global_transform.affine_inverse() * arms.skeleton.global_transform
	_eyes = in_arms * _near_hold.place_in("idle", "upperarm_l").origin.lerp(_near_hold.place_in("idle", "upperarm_r").origin, 0.5) + PlayerAxe.EYES * arms.tall()
	leg = Character.create(player.body.kind, player.body.outfit)
	add_child(leg)
	leg.top_level = true
	leg.visible = false
	leg.body_mesh().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dress_leg()
	_far_hold = HoldLayer.on(player.body)
	_far_hold.hold("shove")
	_far_hold.weight = 0.0
	move = ""


func dress_leg() -> void:
	if not _legs.has(player.body.look):
		if _legs.size() > 12:
			_legs.clear()
		_legs[player.body.look] = player.body.only(player.body.body_mesh(), ["leg", "foot"], "_r")
	leg.body_mesh().mesh = _legs[player.body.look]


func usable() -> bool:
	return player.vehicle == null and player.hauling == null and not player.flying and not player.climbing() and not player.swimming()


func busy() -> bool:
	return move != "" and move != "struck"


## Factor for how fast the player walks meanwhile.
func slows() -> float:
	return 0.15 if move == "stomp" else 0.55 if move == "shove" else 1.0


## What the body does in third person, or "".
func body_move() -> String:
	return "stomp" if move == "stomp" else ""


func _in_hands() -> Node3D:
	for t: Node3D in [player.gun, player.axe, player.shovel, player.pry_bar, player.pickaxe, player.rod]:
		if t.out:
			return t
	return null


## For the line at the bottom of the screen.
func prompt(pad: bool) -> String:
	return "%s   Stomp" % ("L1" if pad else "Q") if usable() and not busy() and _standing().is_empty() and _lying() != null else ""


## Shove whoever stands there, or step on who lies there. False if it can't be done now.
func act() -> bool:
	if not usable() or busy() or player.health.dead:
		return false
	var tool := _in_hands()
	if tool is PlayerAxe and tool.swinging() or tool is PlayerGun and tool.reloading:
		return false
	_tool = tool
	_target = _lying() if _standing().is_empty() else null
	_time = 0.0
	_landed = false
	_rate = player.able.push_rate()
	if _target != null:
		move = "stomp"
		leg.act("stomp", 0.0)
		leg.moves.speed_scale = _rate
		player.body.act("stomp")
		player.body.moves.speed_scale = _rate
		player.exert(BREATH.stomp, 8.0, 7.0)
		player.strain(0.9, {"thigh_r": 1.0, "lower_leg_r": 0.6, "foot_r": 0.3, "groin": 0.2})
		return true
	move = "shove"
	if tool != null:
		tool.push(_rate)
	else:
		_near_hold.hold("shove", 0.05, true)
		_near_hold.rate = _rate
		_far_hold.hold("shove", 0.06, true)
		_far_hold.rate = _rate
	player.exert(BREATH.shove, 7.0, 5.0)
	player.strain(0.6, {"upper_arm_l": 1.0, "upper_arm_r": 1.0, "forearm_l": 0.6, "forearm_r": 0.6, "chest": 0.3})
	return true


## Something got hold of the player: the arms fly up.
func struck() -> void:
	if busy() or not usable() or _in_hands() != null:
		return
	move = "struck"
	_time = 0.0
	_rate = 1.0
	_landed = true
	for h: HoldLayer in [_near_hold, _far_hold]:
		h.hold("struck", 0.05, true)
		h.rate = 1.0


## Flat and forward: the way the player looks.
func _ahead() -> Vector3:
	return -player.global_basis.z


## Those who stand within reach, the nearest to where the player looks first.
func _standing() -> Array:
	var out := []
	var ahead := _ahead()
	for z: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		if z.low() or z.is_queued_for_deletion():
			continue
		var to := z.global_position - player.global_position
		if absf(to.y) > 1.2:
			continue
		to.y = 0.0
		var far := to.length()
		if far < REACH and (far < 0.3 or to.dot(ahead) / far > WIDE) and _free(z.global_position + Vector3.UP * 1.1):
			out.append([far - 0.6 * to.normalized().dot(ahead), z])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(o): return o[1])


## The one that lies in front of the boots, or null.
func _lying() -> ZombieShow:
	var best: ZombieShow = null
	var best_far := INF
	for z: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		if z.dead or not z.low() or z.is_queued_for_deletion() or z.global_position.distance_squared_to(player.global_position) > 9.0:
			continue
		var spot := _spot_on(z)
		if spot == Vector3.INF:
			continue
		var far := spot.distance_to(player.global_position)
		if far < best_far:
			best_far = far
			best = z
	return best


## Where to put the boot: on the head if it is in reach, or on what is. INF if nothing is.
func _spot_on(z: ZombieShow) -> Vector3:
	var best := Vector3.INF
	var best_far := INF
	for bone: String in ["head", "spine_03", "pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "lowerarm_l", "lowerarm_r"]:
		if not z.actor.has_bone(z.actor.skeleton.find_bone(bone)):
			continue
		var at := z.middle_of(bone)
		var to := at - player.global_position
		if absf(to.y) > 0.9:
			continue
		to.y = 0.0
		var far := to.length()
		if far > BOOT or (far > 0.35 and to.dot(_ahead()) / far < WIDE):
			continue
		if bone == "head":
			return at if _free(at + Vector3.UP * 0.3) else Vector3.INF
		if far < best_far:
			best_far = far
			best = at
	return best if best == Vector3.INF or _free(best + Vector3.UP * 0.3) else Vector3.INF


## No wall and no fence in between?
func _free(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.0, at, 1 | FenceKit.OPEN_LAYER, [player.get_rid()])
	q.hit_back_faces = true
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shove") and usable():
		act()
		get_viewport().set_input_as_handled()


## A menu closed: the trigger that was pulled in it doesn't count.
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENABLED:
		_pressed = true


func _process(delta: float) -> void:
	# The trigger does it too while nothing is in the hands.
	var fire := Input.is_action_pressed("fire")
	if fire and not _pressed and _in_hands() == null and (placer == null or not placer.is_open()):
		act()
	_pressed = fire
	if move != "":
		_time += delta * _rate / (STOMP if move == "stomp" else SHOVE if move == "shove" else 0.5)
		if move == "shove" and not _landed and _time >= LANDS - 0.12 and not _sound.playing:
			_say("swish", 0.8)
		if not _landed and _time >= (STOMPS if move == "stomp" else LANDS):
			_landed = true
			if move == "stomp":
				_stomp()
			else:
				_shove()
		if _time >= 1.0 or not usable():
			move = ""
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-delta * 9.0))
	if move != "" and not (_tool is PlayerGun and _tool.out):
		player.view_kick = _kick
	_show(delta)


func _say(what: String, pitch := 1.0) -> void:
	_sound.stream = GunSound.get_sound(what)
	_sound.pitch_scale = pitch * randf_range(0.93, 1.07)
	_sound.play()


func _show(delta: float) -> void:
	var empty := _in_hands() == null
	arms.visible = move in ["shove", "struck"] and empty and not player.third_person and usable()
	if arms.visible:
		var up := smoothstep(0.0, 0.14, _time) * smoothstep(1.0, 0.80, _time)
		arms.global_transform = player.camera.global_transform * Transform3D(Basis.from_euler(Vector3(0.10, 0, 0)), Vector3(0, -0.45 * (1.0 - up) - 0.02, 0.10)) * Transform3D(Basis.IDENTITY, -_eyes)
	leg.visible = move == "stomp" and not player.third_person
	if leg.visible:
		leg.global_transform = player.global_transform.translated_local(Vector3(0.0, player._lift, -0.10))
	_far_hold.weight = move_toward(_far_hold.weight, 1.0 if move in ["shove", "struck"] and empty else 0.0, delta * 9.0)


func _shove() -> void:
	var those := _standing()
	var fell := 0
	var ahead := _ahead()
	for k in mini(those.size(), MOST):
		var z: ZombieShow = those[k]
		var to := z.global_position - player.global_position
		to.y = 0.0
		var way := (to.normalized() + ahead).normalized() if to.length() > 0.2 else ahead
		var force := player.able.push() * (1.0 if k == 0 else 0.6)
		var heavy: float = HEAVY.get(z.actor.kind, 1.0)
		var falls := (FALLS + FALLS_STRONG * player.skills.level("strength")) * force
		if way.dot(-z.global_basis.z) > 0.25:
			falls += FALLS_BEHIND * force
		if z._reel > 0.0:
			falls += FALLS_REELING * force
		var down := randf() < falls * heavy
		fell += 1 if down else 0
		z.shoved(way, 4.6 * force * (0.6 + 0.4 * heavy), down)
	if not those.is_empty():
		_say("shove")
		_kick = -0.03
		get_tree().call_group("ears", "hear", player.global_position, 0.06)
	shoved.emit(mini(those.size(), MOST), fell)


## How hard the player steps with what is on their feet: 1 in sneakers.
func _boots() -> float:
	var on: Variant = player.body.outfit.get("feet")
	if on == null or not Wardrobe.items.has(on):
		return 0.6
	return clampf(0.75 + 0.14 * float(Wardrobe.items[on].lb), 0.85, 1.3)


func _stomp() -> void:
	_kick = -0.05
	_say("stomp")
	get_tree().call_group("ears", "hear", player.global_position, 0.08)
	if not is_instance_valid(_target) or _target.dead:
		return
	var spot := _spot_on(_target)
	if spot == Vector3.INF:
		return                           # it got away
	var boots := _boots()
	var report := _target.stomped(spot, KICK * player.able.push() * (0.75 + 0.05 * player.skills.level("strength")) * boots * randf_range(0.9, 1.1) * (2.0 if randf() < 0.12 else 1.0))
	if report.is_empty():
		return
	bullets.puff(report.at, Vector3.UP, Color(0.30, 0.02, 0.02), 16 if report.bone == "head" else 6, 1.6)
	bullets.noise("flesh", report.at, 1.0)
	if boots < 0.7 and randf() < HURTS_FOOT:
		player.health.hurt("foot_r", 0.0, "scratch" if randf() < 0.6 else "bruise", "stomping without shoes")
	report["skill"] = ""
	landed.emit(report)
