class_name PlayerGun
extends Node3D
## The 1911 in the player's hands: aiming, the trigger, recoil, reloading, and how it all looks in first and third
## person. The bullets themselves fly in bullets.gd.
##   RT / left mouse   fire                 LT / right mouse   aim down the sights
##   B / R             reload

const MAGAZINE := 7
const ZERO := 25.0 * Ballistics.YARD ## the sights are set for this far, as the Army's were
const SIGHT_HEIGHT := PistolModel.SIGHTS - PistolModel.MUZZLE.y
const HIP := Vector3(0.095, -0.125, -0.33)     ## where the gun is on screen, from the eyes, meters
const SIGHTED := Vector3(0.0, -PistolModel.SIGHTS, -0.34)
const DOWN := Vector3(0.10, -0.42, -0.30)      ## put away
const FOV := 75.0
const FOV_AIM := 55.0
const PULL := 0.075                  ## seconds before the trigger can be pulled again: the slide must be home
const RELOAD_IN := 0.72              ## how far through the reload the new magazine is in

signal fired

var player: Player
var bullets: Bullets
var chamber := true
var rounds := MAGAZINE               ## in the magazine
var out := true                      ## in the hands, not put away
var aim := 0.0                       ## 0 at the hip, 1 with the sights before the eye
var reloading := false
var pushing := false                 ## the free hand shoves a zombie away, see PlayerHands
var arms: Character                  ## first person
var near: PistolModel
var far: PistolModel                 ## in third person
var _near_hold: HoldLayer
var _far_hold: HoldLayer
var _in_hand: Transform3D            ## the gun in the arms' skeleton when aiming
var _zero_sights := 0.0
var _zero_hip := 0.0
var _raise := 1.0
var _since := 10.0
var _kick := Vector2.ZERO            ## recoil: how far it turned up (radians) and slid back (meters)
var _kick_speed := Vector2.ZERO
var _view_kick := 0.0
var _sway := Vector2.ZERO
var _time := 0.0
var _step := 0.0
var _hold_fire := false
var _dry := false
var _new_mag := false
var _alert := 0.0                    ## third person: how long the gun stays up after a shot
var _shot_sound: AudioStreamPlayer
var _click: AudioStreamPlayer
var _light: OmniLight3D


func setup(p: Player, b: Bullets) -> void:
	player = p
	bullets = b
	p.gun = self
	_zero_sights = Ballistics.elevation(SIGHT_HEIGHT, ZERO)
	_zero_hip = Ballistics.elevation(0.0, ZERO)
	_shot_sound = _speaker("shot", -3.0)
	_shot_sound.max_polyphony = 4
	_click = _speaker("dry", -10.0)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.72, 0.38)
	_light.omni_range = 9.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	dress()


func _speaker(sound: String, db: float) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = GunSound.get_sound(sound)
	s.volume_db = db
	add_child(s)
	return s


func _say(sound: String) -> void:
	_click.stream = GunSound.get_sound(sound)
	_click.play()


## Get the arms and the body to hold the gun, again after the player changed bodies.
func dress() -> void:
	if arms != null:
		arms.queue_free()
	arms = Character.create(player.body.kind, player.body.outfit)
	arms.only_arms()
	add_child(arms)
	arms.top_level = true
	_near_hold = HoldLayer.on(arms)
	_near_hold.weight = 1.0
	_near_hold.hold("pistol_aim")
	near = PistolModel.create(true)
	_in_right_hand(arms, near)
	_in_hand = arms.transform.affine_inverse() * _skeleton_in(arms) * _near_hold.place_in("pistol_aim", "weapon_r")
	_far_hold = HoldLayer.on(player.body)
	_far_hold.hold("pistol_ready")
	far = PistolModel.create(false)
	_in_right_hand(player.body, far)
	if reloading:
		_start_reload()


func _in_right_hand(c: Character, model: Node3D) -> void:
	var a := BoneAttachment3D.new()
	a.bone_name = "weapon_r"
	c.skeleton.add_child(a)
	a.add_child(model)


func _skeleton_in(c: Character) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node3D = c.skeleton
	while n != c:
		t = n.transform * t
		n = n.get_parent()
	return c.transform * t


func usable() -> bool:
	return player.vehicle == null and player.hauling == null and not player.flying and not player.climbing() and not player.placing


func loaded() -> int:
	return rounds + (1 if chamber else 0)


## Take it out or put it away.
func put(in_hands: bool) -> void:
	out = in_hands
	reloading = false
	_near_hold.rate = 1.0
	_far_hold.rate = 1.0


## The left hand lets go of the gun and pushes.
func push(rate: float) -> void:
	pushing = true
	for h: HoldLayer in [_near_hold, _far_hold]:
		h.hold("pistol_shove", 0.06, true)
		h.rate = rate


func reload() -> void:
	if not out or reloading or pushing or rounds == MAGAZINE or not usable():
		return
	reloading = true
	_start_reload()


func _start_reload() -> void:
	_new_mag = false
	_near_hold.hold("pistol_reload", 0.05)
	_far_hold.hold("pistol_reload", 0.15)
	_near_hold.rate = player.able.reload_rate()
	_far_hold.rate = _near_hold.rate
	_say("mag_out")


func _end_reload() -> void:
	reloading = false
	_near_hold.hold("pistol_aim", 0.05)
	_near_hold.rate = 1.0
	_far_hold.rate = 1.0
	player.skills.gain("reloading", 5.0)


## Pull the trigger once. False if nothing left the barrel.
func shoot() -> bool:
	if not out or not usable() or reloading or pushing or _raise < 0.9 or _since < PULL:
		return false
	if not chamber:
		_say("dry")
		return false
	chamber = false
	if rounds > 0:
		rounds -= 1
		chamber = true
	_since = 0.0
	_alert = 2.5
	var from := muzzle()
	var way := _barrel(from.origin)
	# No two rounds or squeezes are the same.
	var loose := Ballistics.GROUPING + ((1.0 - aim) * 0.007 + (0.0025 if player.third_person else 0.0)) * player.able.shaking()
	var side := way.cross(Vector3.UP).normalized()
	way = way.rotated(side, randfn(0.0, loose)).rotated(side.cross(way), randfn(0.0, loose))
	var speed := randfn(Ballistics.MUZZLE, Ballistics.MUZZLE_SPREAD)
	bullets.fire(from.origin, way * speed + player.velocity, player)
	bullets.eject(from * Transform3D(Basis.IDENTITY, PistolModel.PORT - PistolModel.MUZZLE), player.velocity)
	_shot_sound.pitch_scale = randf_range(0.97, 1.03)
	_shot_sound.play()
	# About 4 newton seconds against a gun of 1.1 kg held well below the barrel: the muzzle climbs, then settles.
	_kick_speed += Vector2(randf_range(6.2, 7.4) * lerpf(1.15, 1.0, aim), 1.7)
	_view_kick += 0.9
	player.nudge(Vector2(randf_range(-0.003, 0.003), 0.011))
	fired.emit()
	# Holding on to it isn't nothing either.
	player.exert(0.35, 0.5)
	player.strain(0.22, {"hand_r": 1.0, "forearm_r": 1.0, "upper_arm_r": 0.6, "hand_l": 0.7, "forearm_l": 0.7}, "aiming")
	return true


## The end of the barrel in the world.
func muzzle() -> Transform3D:
	if player.third_person:
		var t := far.global_transform * Transform3D(Basis.IDENTITY, PistolModel.MUZZLE)
		# While the arms are still coming up, shoot from where the gun is going to be.
		if _far_hold.weight < 0.95 or _far_hold.move != "pistol_aim" or _far_hold._fade < 1.0:
			var c := player.camera.global_basis
			t = Transform3D(c, player.eyes() + c * Vector3(0.05, -0.12, -0.7))
		return t
	return player.camera.global_transform * _on_screen() * Transform3D(Basis.IDENTITY, PistolModel.MUZZLE)


## Which way a bullet leaves: along the sights when aiming with them, or else toward the crosshair.
func _barrel(from: Vector3) -> Vector3:
	var cam := player.camera.global_transform
	if aim > 0.95 and not player.third_person:
		var g := (cam * _on_screen()).basis.orthonormalized()
		return -g.z.rotated(g.x, _zero_sights)
	var way := (aim_point() - from).normalized()
	return way.rotated(way.cross(Vector3.UP).normalized(), _zero_hip)


## What is under the crosshair.
func aim_point() -> Vector3:
	var cam := player.camera.global_transform
	var a := cam.origin
	if player.third_person:              # nothing between the camera and the player
		a -= cam.basis.z * a.distance_to(player.eyes())
	var b := a - cam.basis.z * 150.0
	var hit := bullets.ray(a, b, [player.get_rid()])
	if not hit.is_empty():
		b = hit.position
	for z: ZombieShow in get_tree().get_nodes_in_group("zombies"):
		for part in z.passes(a, b):
			if a.distance_to(part.enter) < a.distance_to(b):
				b = part.enter
	return b if a.distance_to(b) > 1.5 else a - cam.basis.z * 1.5


## The gun from the eyes, with everything that moves it.
func _on_screen() -> Transform3D:
	var up := smoothstep(0.0, 1.0, _raise)
	var ads := smoothstep(0.0, 1.0, aim)
	var at := DOWN.lerp(HIP.lerp(SIGHTED, ads), up)
	var turn := Vector3(_sway.y, _sway.x, 0.0)
	turn += Vector3(-0.9 * (1.0 - up), 0, 0) + Vector3(0.012, 0.035, 0.03) * (1.0 - ads) * up
	# Steps.
	var moving := Vector2(player.velocity.x, player.velocity.z).length() if player.is_on_floor() else 0.0
	var bob := clampf(moving / Player.SPRINT_SPEED, 0.0, 1.0) * lerpf(1.0, 0.18, ads)
	at += Vector3(sin(_step) * 0.012, -absf(cos(_step)) * 0.014, 0) * bob
	if player.sprinting and _since > 0.4:
		at += Vector3(-0.02, -0.03, 0.03) * bob
		turn += Vector3(-0.25, 0.2, 0.05) * bob
	if pushing:                          # up to where one sees it: both hands are low in that move
		var t := _near_hold.time / _near_hold.length()
		at += Vector3(-0.05, 0.14, -0.10) * smoothstep(0.0, 0.16, t) * smoothstep(1.0, 0.75, t)
	turn.x += _kick.x
	at += Vector3(0, _kick.x * 0.05, _kick.y)
	return Transform3D(Basis.from_euler(turn), at)


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	_alert -= delta
	var can := usable()
	if pushing and (not out or not can or _near_hold.time / _near_hold.length() >= 0.999):
		pushing = false
		_near_hold.hold("pistol_aim", 0.12)
		_near_hold.rate = 1.0
		_far_hold.rate = 1.0
	var fps := can and not player.third_person
	_raise = move_toward(_raise, 1.0 if out and can else 0.0, delta * 4.5)
	var want := out and can and not reloading and not pushing and Input.is_action_pressed("aim")
	aim = move_toward(aim, 1.0 if want else 0.0, delta * 6.0 * player.able.aim_rate())
	if can:
		player.camera.fov = lerpf(FOV, FOV_AIM, smoothstep(0.0, 1.0, aim))
		var trigger := Input.is_action_pressed("fire")
		if trigger and not _hold_fire:
			shoot()
		_hold_fire = trigger
	_spring(delta)
	_reload_steps()

	# The hands are never quite still.
	var calm := lerpf(0.010, 0.0016, aim) * (1.0 + 1.5 * minf(player.velocity.length() / 5.0, 1.0)) * player.able.shaking()
	_sway = Vector2(sin(_time * 0.9) + 0.6 * sin(_time * 2.3 + 1.0), sin(_time * 1.3 + 2.0) + 0.5 * sin(_time * 2.9)) * calm * 0.6
	_step += Vector2(player.velocity.x, player.velocity.z).length() * delta * 1.9

	# The slide: back in 18 ms, home in 40 more. It stays back on an empty magazine.
	var slide := 0.0
	if _since < 0.018:
		slide = _since / 0.018
	elif _since < 0.058:
		slide = 1.0 - (_since - 0.018) / 0.04
	if not chamber and _since > 0.018:
		slide = 0.95
	var hammer := 1.0 - clampf(_since / 0.012, 0.0, 1.0)
	var pull := 1.0 if _since < 0.06 or (_hold_fire and can) else 0.0
	var flash := _since < 0.035
	near.pose(slide, hammer, pull, _near_hold.magazine_out())
	far.pose(slide, hammer, pull, _far_hold.magazine_out())
	near.flash.visible = flash and fps
	far.flash.visible = flash and not fps
	if flash:
		near.flash.rotation.z = randf() * TAU
		far.flash.rotation.z = near.flash.rotation.z
	_light.visible = flash
	_light.light_energy = 2.0
	arms.visible = fps and _raise > 0.02
	far.visible = out and not player.ladder_hands()
	if arms.visible:
		arms.global_transform = player.camera.global_transform * _on_screen() * _in_hand.affine_inverse()
	if flash:
		_light.global_position = muzzle() * Vector3(0, 0.1, -0.7)   # not so near that it burns out the hands

	# Third person.
	var up := out and can
	_far_hold.weight = move_toward(_far_hold.weight, 1.0 if up else 0.0, delta * 6.0)
	if not reloading and not pushing:
		_far_hold.hold("pistol_aim" if aim > 0.1 or _alert > 0.0 else "pistol_ready", 0.12)
	_far_hold.pitch = lerpf(_far_hold.pitch, (player.look_pitch() + _kick.x * 0.6) if _far_hold.move == "pistol_aim" else 0.0, 1.0 - exp(-delta * 25.0))


func _reload_steps() -> void:
	if not reloading:
		return
	var t := _near_hold.time / _near_hold.length()
	if t >= RELOAD_IN and not _new_mag:
		_new_mag = true
		rounds = MAGAZINE
		_say("mag_in")
	elif t >= 0.86 and not chamber:
		rounds -= 1
		chamber = true
		_say("slide")
	if t >= 0.999:
		_end_reload()


func _spring(delta: float) -> void:
	const STIFF := 23.0
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, 0.004)
		_kick_speed += (-_kick * STIFF * STIFF - _kick_speed * 2.0 * STIFF * 0.85) * dt
		_kick += _kick_speed * dt
		left -= dt
	_view_kick = lerpf(_view_kick, 0.0, 1.0 - exp(-delta * 14.0))
	if out:
		player.view_kick = _view_kick * 0.012
