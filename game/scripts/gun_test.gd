class_name GunTest
extends Node
## Automated check of the pistol.
##   godot --headless -- --gun=1                 prints AUTOTEST gun lines
##   godot -- --gun=views --shot=out.png         saves pictures

var main: Node3D
var player: Player
var gun: PlayerGun
var _failed := false
var _hits := []


func run(game: Node3D, args: Dictionary) -> void:
	main = game
	player = main.player
	gun = main.gun
	player.set_flying(false)
	main.bullets.body_hit.connect(func(r): _hits.append(r))
	await _wait(2.0)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	if args.has("path"):
		await _views(args.path)
	else:
		_table()
		await _range()
		await _targets()
		await _pad()
	print("AUTOTEST gun: %s" % ("FAILED" if _failed else "all ok"))
	get_tree().quit(1 if _failed else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed = _failed or not ok
	print("AUTOTEST gun %s: %s" % ["ok" if ok else "FAILED", what])


## The flight against SIG Sauer's published table for their 230 grain FMJ.
func _table() -> void:
	const PUBLISHED := {25: 816.0, 50: 803.0, 100: 777.0}
	for yards: int in PUBLISHED:
		var s := Ballistics.level_shot(yards * Ballistics.YARD)
		var fps: float = s[2] / Ballistics.FPS
		_say("%d yd: %.0f ft/s (published %.0f), %.3f s, %.1f in of drop" % [yards, fps, PUBLISHED[yards], s[0], s[1] / 0.0254], absf(fps - PUBLISHED[yards]) < 6.0)
	# Sighted in at 50 yards, with sights 0.9 inch above the barrel.
	var up := Ballistics.elevation(0.9 * 0.0254, 50.0 * Ballistics.YARD)
	var low: float = (up * 100.0 * Ballistics.YARD - Ballistics.level_shot(100.0 * Ballistics.YARD)[1]) / 0.0254 - 0.9
	_say("100 yd with a 50 yd zero: %.1f in (published -12.9)" % low, absf(low + 12.9) < 1.5)
	var deep := 0.0
	while Ballistics.through_flesh(Ballistics.MUZZLE, deep) > 0.0:
		deep += 0.001
	_say("%.1f in into gelatin (tested 31)" % (deep / 0.0254), absf(deep / 0.0254 - 31.0) < 1.5)


## The same flight in the game, frame by frame, high above everything.
func _range() -> void:
	var from := player.global_position + Vector3.UP * 150.0
	var b := {"p": from, "v": Vector3(Ballistics.MUZZLE, 0, 0)}
	var t := 0.0
	while (b.p as Vector3).x - from.x < 91.44:
		var s := Ballistics.step(b.p, b.v, 1.0 / 60.0)
		b.p = s[0]
		b.v = s[1]
		t += 1.0 / 60.0
	var exact := Ballistics.level_shot(b.p.x - from.x)
	_say("game steps of 1/60 s: drop at %.0f m off by %.1f mm" % [b.p.x - from.x, 1000.0 * absf(from.y - b.p.y - exact[1])], absf(from.y - b.p.y - exact[1]) < 0.005)


func _aim_at(p: Vector3) -> void:
	var d := p - player.global_transform * Player.EYE
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


func _bone(z: ZombieShow, bone: String, up := 0.0) -> Vector3:
	return z.actor.skeleton.global_transform * (z.actor.skeleton.get_bone_global_pose(z.actor.skeleton.find_bone(bone)).origin) + Vector3.UP * up


func _target(kind: String, away: float) -> ZombieShow:
	for z in main.zombies:
		if is_instance_valid(z):
			z.free()
	main.zombies.clear()
	return _another(kind, away)


func _another(kind: String, away: float) -> ZombieShow:
	var z := ZombieShow.new()
	main.add_child(z)
	main.zombies.append(z)
	z.setup(main.streamer, kind)
	z.set_process(false)
	z.actor.moves.speed_scale = 0.0
	z.stand(player.global_position + _way * away, atan2(-_way.x, -_way.z) + PI)
	return z


var _way := Vector3.FORWARD


func _fire_at(z: ZombieShow, bone: String, up := 0.0, sights := true) -> Dictionary:
	_hits.clear()
	if sights:
		Input.action_press("aim")
	_aim_at(_bone(z, bone, up))
	await _wait(0.45)
	gun._sway = Vector2.ZERO
	_aim_at(_bone(z, bone, up))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ok := gun.shoot()
	await _wait(0.35)
	Input.action_release("aim")
	return _hits[0] if ok and not _hits.is_empty() else {}


func _targets() -> void:
	# The way with the longest clear view.
	var best := 0.0
	for i in 24:
		var d := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		var eye := player.global_transform * Player.EYE
		var hit: Dictionary = main.bullets.ray(eye, eye + d * 60.0, [player.get_rid()])
		var l := 60.0 if hit.is_empty() else eye.distance_to(hit.position)
		if l > best:
			best = l
			_way = d
	print("AUTOTEST gun: %.0f m of clear view" % best)

	var z := _target("zombie_man", 8.0)
	var r := await _fire_at(z, "head", 0.09)
	_say("head at 8 m: %s" % [r], r.get("part") == "head" and z.dead and z.actor.moves.current_animation == "die")
	z = _target("zombie_man", 8.0)
	r = await _fire_at(z, "spine_03", 0.0)
	_say("chest at 8 m: %s" % [r], r.get("part") in ["torso", "spine"] and r.speed_out > 100.0 and z.health < 100.0)
	r = await _fire_at(z, "calf_l", 0.1)
	_say("leg: %s" % [r], r.get("part") == "leg")
	z = _target("zombie_woman", minf(best - 2.0, 23.0))
	r = await _fire_at(z, "spine_02", 0.0)
	_say("body at %.0f m: %s" % [minf(best - 2.0, 23.0), r], r.get("part") in ["torso", "spine"])
	z = _target("zombie_man", 6.0)
	var behind := _another("zombie_big", 7.2)
	r = await _fire_at(z, "spine_01", 0.05)
	_say("two in a row: %s" % [_hits.map(func(h): return "%s %s %.0f m/s" % [h.kind, h.part, h.speed])], _hits.size() == 2 and _hits[0].kind == "zombie_man" and _hits[1].kind == "zombie_big")
	z = _target("zombie_big", 6.0)
	gun.rounds = 7
	var n := 0
	while not z.dead and n < 12 and gun.loaded() > 0:
		await _fire_at(z, "spine_02", -0.02, false)
		n += 1
	_say("from the hip at the big one's body: dead after %d" % n, z.dead and n >= 2)
	var start := Time.get_ticks_usec()
	for i in 50:
		z.passes(z.global_position + Vector3(0.05, 1.2, 4), z.global_position + Vector3(0.05, 1.2, -4))
	print("AUTOTEST gun: finding a hit takes %.2f ms" % ((Time.get_ticks_usec() - start) / 50000.0))


func _pad() -> void:
	var trigger := func(axis: JoyAxis, v: float):
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = v
		Input.parse_input_event(e)
	var press := func(b: JoyButton):
		for down in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.pressed = down
			Input.parse_input_event(e)
			await _wait(0.08)
	gun.rounds = 7
	gun.chamber = true
	player.set_look(player.rotation.y, 0.5)
	var shots := [0]
	gun.fired.connect(func(): shots[0] += 1)
	trigger.call(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _wait(0.4)
	_say("holding RT fires %d" % shots[0], shots[0] == 1)
	for i in 9:
		trigger.call(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await _wait(0.08)
		trigger.call(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _wait(0.12)
	trigger.call(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_say("10 pulls fire %d, %d left, slide back %.3f m" % [shots[0], gun.loaded(), gun.near._slide.position.z - gun.near._slide_at.z], shots[0] == 8 and gun.loaded() == 0 and gun.near._slide.position.z - gun.near._slide_at.z > 0.04)
	await press.call(JOY_BUTTON_B)
	var out := 0.0
	var t := 0.0
	while gun.reloading and t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		out = maxf(out, gun._near_hold.magazine_out().length())
	_say("B reloads in %.1f s, magazine moved %.2f m, %d rounds, back in place %.4f m" % [t, out, gun.loaded(), gun._near_hold.magazine_out().length()], gun.loaded() == 7 and out > 0.3 and t < 3.0)
	await press.call(JOY_BUTTON_B)
	await _wait(2.6)
	_say("topping up gives %d" % gun.loaded(), gun.loaded() == 8)
	trigger.call(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _wait(0.5)
	var sight: Vector3 = player.camera.global_transform.affine_inverse() * (gun.near.global_transform * Vector3(0, PistolModel.SIGHTS, -0.17))
	_say("LT aims: front sight %.1f mm off center, view %.0f degrees" % [Vector2(sight.x, sight.y).length() * 1000.0, player.camera.fov], gun.aim == 1.0 and Vector2(sight.x, sight.y).length() < 0.004)
	trigger.call(JOY_AXIS_TRIGGER_LEFT, 0.0)
	player.set_third_person(true)
	await _wait(0.5)
	_say("third person: gun shown %s, arms alone hidden %s, holding %s" % [gun.far.is_visible_in_tree(), not gun.arms.visible, gun._far_hold.move], gun.far.is_visible_in_tree() and not gun.arms.visible)
	trigger.call(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _wait(0.8)
	var off := (-gun.far.global_basis.z).angle_to(-player.camera.global_basis.z)
	_say("third person gun points %.1f degrees off the view" % rad_to_deg(off), rad_to_deg(off) < 4.0)
	var z := _target("zombie_man", 7.0)
	var r := await _fire_at(z, "spine_03", 0.0)
	_say("third person hits: %s" % r.get("part", "nothing"), not r.is_empty())
	trigger.call(JOY_AXIS_TRIGGER_LEFT, 0.0)
	player.set_third_person(false)
	await press.call(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.4)
	_say("D-pad right puts it away", not gun.out and not gun.arms.visible and not gun.shoot())
	await press.call(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.4)
	player.set_body("woman")
	await _wait(0.3)
	_say("the woman has it too", gun.out and gun.arms.visible and gun.arms.kind == "woman" and gun.shoot())
	for i in 7:
		await press.call(JOY_BUTTON_DPAD_DOWN)
	_say("%d zombies after 7 presses" % main.zombies.size(), main.zombies.size() == 6)
	player.set_flying(true)
	await _wait(0.4)
	_say("no gun while flying", not gun.arms.visible and not gun.shoot())
	player.set_flying(false)


func _views(path: String) -> void:
	main.hud.visible = false
	player.set_look(deg_to_rad(-23.0), -0.03)
	_way = -player.global_basis.z
	var shoot := func(name: String):
		for _f in 2:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
		print("Saved ", name)
	var z := _target("zombie_big", 4.0)
	_another("zombie_woman", 5.5).global_position += player.global_basis.x * 1.2
	_another("zombie_man", 6.0).global_position -= player.global_basis.x * 1.4
	await _wait(0.6)
	await shoot.call("hip")
	Input.action_press("aim")
	_aim_at(_bone(z, "head", 0.08))
	await _wait(0.8)
	await shoot.call("sights")
	for spot: Array in [["spine_03", 0.09], ["upperarm_l", -0.08], ["spine_01", 0.0]]:
		_aim_at(_bone(z, spot[0]) + player.global_basis.x * spot[1])
		await _wait(0.3)
		gun.shoot()
		if spot[0] == "spine_03":            # hold still at the brightest moment
			gun._process(0.012)
			gun.set_process(false)
			await shoot.call("shot")
			gun.set_process(true)
		await _wait(0.5)
	Input.action_release("aim")
	z.stand(player.global_position + _way * 1.7, player.rotation.y + PI)
	player.set_look(player.rotation.y, -0.15)
	await _wait(0.7)
	await shoot.call("wounds")
	player.set_look(player.rotation.y, -0.03)
	z.stand(player.global_position + _way * 4.0, player.rotation.y + PI)
	gun.reload()
	for i in 4:
		while gun._near_hold.time < [0.45, 1.25, 1.5, 1.9][i]:
			await get_tree().process_frame
		await shoot.call("reload%d" % i)
	await _wait(0.6)
	player.set_third_person(true)
	await _wait(0.8)
	await shoot.call("third_ready")
	Input.action_press("aim")
	await _wait(0.8)
	await shoot.call("third_aim")
	Input.action_release("aim")
