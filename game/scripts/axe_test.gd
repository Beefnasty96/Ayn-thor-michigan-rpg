class_name AxeTest
extends GunTest
## Automated check of the fire axe, swung with the buttons of the Thor.
##   godot --headless -- --axe=1                 prints AUTOTEST axe lines
##   godot -- --axe=views --shot=out.png         saves pictures

var axe: PlayerAxe
var _blows := []


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	gun = main.gun
	axe = main.axe
	player.set_flying(false)
	axe.landed.connect(func(r): _blows.append(r))
	await _wait(2.0)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	if args.has("path"):
		await _views(args.path)
	else:
		await _check()
	print("AUTOTEST axe: %s" % ("FAILED" if _failed else "all ok"))
	get_tree().quit(1 if _failed else 0)


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST axe %s: %s" % ["ok" if ok else "FAILED", what])


func _trigger(axis: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.08)


func _face_open_ground() -> void:
	var best := 0.0
	for i in 24:
		var d := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		var eye := player.eyes()
		var hit: Dictionary = main.bullets.ray(eye, eye + d * 60.0, [player.get_rid()])
		var l := 60.0 if hit.is_empty() else eye.distance_to(hit.position)
		if l > best:
			best = l
			_way = d


## One pull of a trigger, aimed at a point that may move, until the swing is over.
func _swing_at(at: Callable, axis := JOY_AXIS_TRIGGER_RIGHT) -> Dictionary:
	_blows.clear()
	_aim_at(at.call())
	await _wait(0.1)
	_trigger(axis, 1.0)
	await _wait(0.1)
	_trigger(axis, 0.0)
	var t := 0.0
	while axe.swinging() and t < 3.0:
		if not axe._landed:
			_aim_at(at.call())
		await get_tree().process_frame
		t += get_process_delta_time()
	return _blows[0] if not _blows.is_empty() else {}


func _check() -> void:
	_face_open_ground()
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.4)
	_say("D-pad right takes the axe: pistol %s, axe %s" % [gun.out, axe.out], axe.out and not gun.out and axe.arms.visible and not gun.arms.visible)
	_way = _way.normalized()
	_aim_at(player.eyes() + _way * 5.0)
	var r := await _swing_at(func(): return player.eyes() + _way * 5.0)
	_say("swinging at nothing: %s" % r, r.is_empty())
	# Each limb where the crosshair is on it.
	for cut: Array in [["upperarm_l", "lowerarm_l", 0.6, "upperarm_l"], ["lowerarm_r", "hand_r", 0.5, "lowerarm_r"], ["thigh_l", "calf_l", 0.6, "thigh_l"], ["calf_r", "foot_r", 0.4, "calf_r"], ["neck_01", "head", 0.5, "neck_01"]]:
		for chop in [false, true]:
			var z := _target("zombie_man", 1.25)
			z.actor.play("idle", 0.0)
			z.actor.moves.advance(0.0)
			await _wait(0.05)
			var spot := func(): return _bone(z, cut[0]).lerp(_bone(z, cut[1]), cut[2]) if z.actor.has_bone(z.actor.skeleton.find_bone(cut[1])) else _bone(z, "spine_03")
			if cut[0] == "thigh_l":      # its hand hangs in front of the outer half
				spot = func(): return _bone(z, "thigh_l").lerp(_bone(z, "calf_l"), 0.6) - z.global_basis.x * 0.05 * signf((_bone(z, "thigh_l") - _bone(z, "thigh_r")).dot(z.global_basis.x))
			var n := 0
			r = {}
			var seen := []
			while n < 4 and r.get("severed", "") == "" and not z.dead:
				r = await _swing_at(spot, JOY_AXIS_TRIGGER_LEFT if chop else JOY_AXIS_TRIGGER_RIGHT)
				seen.append(r.get("part", "miss"))
				n += 1
			_say("%s with %s: off in %d at %s, hit %s, dead %s, down %s" % [cut[0], "a chop" if chop else "swings", n, r.get("severed", "") if r.get("severed", "") != "" else "nothing", seen, z.dead, z.down], r.get("severed", "") == cut[3] and n <= (2 if chop else 3))
	for chop in [false, true]:
		var z := _target("zombie_man", 1.2)
		await _wait(0.05)
		r = await _swing_at(func(): return z.actor.bone_place("head") * (z.actor.brain + Vector3(0, 0.03, 0)), JOY_AXIS_TRIGGER_LEFT if chop else JOY_AXIS_TRIGGER_RIGHT)
		_say("%s to the skull: %s" % ["chop" if chop else "swing", r], z.dead and r.get("killed", false))
	var z := _target("zombie_man", 1.2)
	for i in 3:
		r = await _swing_at(func(): return _bone(z, "spine_02"))
	_say("3 to the belly don't kill: %s, %d gashes" % [r, z._wounds.size()], not r.is_empty() and not z.dead)
	# Lying on the ground.
	z = _target("zombie_man", 1.3)
	z.hold(false)
	z.injuries.hurt("knee_l", 999.0)
	z.react(true)
	await _wait(3.0)
	for i in 3:
		if not z.dead:
			r = await _swing_at(func(): return _bone(z, "head", 0.05), JOY_AXIS_TRIGGER_LEFT)
	_say("chop at one on the ground: %s" % r, z.dead)
	z = _target("zombie_man", 2.9)
	await _wait(0.05)
	r = await _swing_at(func(): return _bone(z, "spine_03"))
	_say("out of reach at 2.9 m: %s" % r, r.is_empty())
	r = await _swing_at(func(): return player.global_position + _way * 0.6 - Vector3.UP * 0.2, JOY_AXIS_TRIGGER_LEFT)
	_say("chop at the ground: %s" % r, r.has("wall"))

	# Holding RT goes back and forth.
	z.stand(player.global_position + _way * 8.0, 0.0)
	_aim_at(player.eyes() + _way * 5.0)
	var moves := []
	_trigger(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	var t := 0.0
	var jump := 0.0
	var was := Vector3.INF
	while t < 3.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if moves.is_empty() or moves[-1] != axe._near_hold.move:
			moves.append(axe._near_hold.move)
		var head: Vector3 = axe.arms.global_transform.affine_inverse() * (axe._near.global_transform * PlayerAxe.HEAD)
		if was != Vector3.INF:
			jump = maxf(jump, head.distance_to(was) / maxf(get_process_delta_time(), 0.004))
		was = head
	_trigger(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_say("holding RT for 3 s: %s, the head reaches %.0f m/s" % [moves, jump], moves.size() >= 4 and moves.has("axe_back") and jump < 40.0)
	await _wait(1.2)
	_say("then rests: %s" % axe._near_hold.move, not axe.swinging())
	player.set_third_person(true)
	await _wait(0.4)
	z = _target("zombie_man", 1.25)
	await _wait(0.1)
	r = await _swing_at(func(): return _bone(z, "spine_03"))
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_r"
	player.body.skeleton.add_child(hand)
	await _wait(0.1)
	var hold: float = axe._far.global_position.distance_to(hand.global_position)
	_say("third person hits: %s, axe shown %s, %.2f m from the hand" % [r, axe._far.is_visible_in_tree(), hold], not r.is_empty() and axe._far.is_visible_in_tree() and not axe.arms.visible and hold < 0.2)
	player.set_third_person(false)
	player.set_body("woman")
	await _wait(0.3)
	r = await _swing_at(func(): return _bone(z, "spine_03"))
	_say("the woman has it too: %s" % [r], axe.arms.kind == "woman" and axe.arms.visible and not r.is_empty())
	player.set_flying(true)
	await _wait(0.4)
	_say("no axe while flying", not axe.arms.visible and not axe.swing("axe_swing"))
	player.set_flying(false)
	await _wait(0.4)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("next: the shovel", main.shovel.out and not axe.out and not gun.out)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("next: the pry bar", main.pry_bar.out and not main.shovel.out and not axe.out)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("next: the pickaxe", main.pickaxe.out and not main.pry_bar.out and not axe.out)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("next: the cane pole", player.rod.out and not main.pickaxe.out and not axe.out)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("next: empty hands", not player.rod.out and not main.pry_bar.out and not main.shovel.out and not axe.out and not gun.out)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.4)
	_say("next: the pistol", not axe.out and gun.out and gun.shoot())


func _views(path: String) -> void:
	main.hud.visible = false
	player.set_look(deg_to_rad(-23.0), -0.05)
	_way = -player.global_basis.z
	gun.put(false)
	axe.put(true)
	var shoot := func(name: String):
		for _f in 2:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
		print("Saved ", name)
	var z := _target("zombie_big", 1.35)
	_another("zombie_woman", 3.5).global_position += player.global_basis.x * 1.6
	await _wait(0.8)
	axe._raise = 1.0
	await shoot.call("ready")
	# The same moments of each swing, held still.
	for third in [false, true]:
		player.set_third_person(third)
		if third:
			axe._far_hold.weight = 1.0
		for m: Array in [["axe_swing", 0.28], ["axe_swing", 0.40], ["axe_swing", 0.47], ["axe_swing", 0.60], ["axe_back", 0.24], ["axe_back", 0.42], ["axe_chop", 0.36], ["axe_chop", 0.46], ["axe_chop", 0.53], ["axe_chop", 0.62]]:
			for h: HoldLayer in [axe._near_hold, axe._far_hold]:
				h.hold(m[0], 0.0, true)
				h._fade = 1.0
				h.time = h.length() * m[1]
				h.pause = 100.0
			axe._landed = true
			await shoot.call("%s%s_%d" % ["third_" if third else "", m[0], int(m[1] * 100)])
	player.set_third_person(false)
	for h: HoldLayer in [axe._near_hold, axe._far_hold]:
		h.pause = 0.0
	axe._rest(0.1)
	_aim_at(_bone(z, "upperarm_l").lerp(_bone(z, "lowerarm_l"), 0.6))
	for i in 2:
		axe._strike("axe_swing")
	await _wait(0.12)
	await shoot.call("hit")
	z.hold(false)
	await _wait(2.0)
	player.set_look(player.rotation.y, -0.35)
	await shoot.call("after")
