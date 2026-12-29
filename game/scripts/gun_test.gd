class_name GunTest
extends Node
## Automated check of the pistol.
##   godot --headless -- --gun=1                 prints AUTOTEST gun lines
##   godot -- --gun=views --shot=out.png         saves pictures
##   godot -- --gun=injuries --shot=out.png      pictures of destroyed joints and the bones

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
		if args.gun == "injuries":
			await _injury_views(args.path)
		else:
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


## The flight of every kind of round against what its maker publishes: ft/s at so many yards. (SIG Sauer 230 and 115 grain FMJ; CCI Mini-Mag 40
## grain; Magtech 5.56 M193; Remington 150 grain Core-Lokt; Federal 168 grain Gold Medal.)
func _table() -> void:
	const PUBLISHED := {
		"ammo_45": [830.0, 6.0, {25: 816.0, 50: 803.0, 100: 777.0}], "ammo_9mm": [1185.0, 15.0, {25: 1125.0, 50: 1076.0, 100: 999.0}], "ammo_22": [1235.0, 22.0, {50: 1092.0, 100: 998.0}],
		"ammo_rifle": [3265.0, 20.0, {100: 2900.0, 200: 2563.0, 300: 2250.0}], "ammo_308": [2820.0, 20.0, {100: 2532.0, 200: 2262.0, 300: 2009.0}], "ammo_308_match": [2650.0, 20.0, {100: 2460.0, 200: 2277.0, 300: 2103.0}]}
	for l: String in PUBLISHED:
		var row: Array = PUBLISHED[l]
		var said := []
		var ok := true
		for yards: int in row[2]:
			var fps: float = Ballistics.level_shot(yards * Ballistics.YARD, float(row[0]) * Ballistics.FPS, l)[2] / Ballistics.FPS
			said.append("%d yd %.0f (published %.0f)" % [yards, fps, row[2][yards]])
			ok = ok and absf(fps - float(row[2][yards])) < float(row[1])
		_say("%s: %s ft/s" % [Guns.LOADS[l].say, ", ".join(said)], ok)
	# The .45 sighted in at 50 yards, with sights 0.9 inch above the barrel.
	var v := 830.0 * Ballistics.FPS
	var up := Ballistics.elevation(0.9 * 0.0254, 50.0 * Ballistics.YARD, v, "ammo_45")
	var low: float = (up * 100.0 * Ballistics.YARD - Ballistics.level_shot(100.0 * Ballistics.YARD, v, "ammo_45")[1]) / 0.0254 - 0.9
	_say("100 yd with a 50 yd zero: %.1f in (published -12.9)" % low, absf(low + 12.9) < 1.5)
	for l: String in Guns.LOADS:
		var deep := 0.0
		while Ballistics.through_flesh(float(Guns.LOADS[l].fps) * Ballistics.FPS, deep, l) > 0.0:
			deep += 0.001
		_say("%s: %.1f in into gelatin (tested %.1f)" % [Guns.LOADS[l].say, deep / 0.0254, Guns.LOADS[l].gel], absf(deep / 0.0254 - float(Guns.LOADS[l].gel)) < maxf(float(Guns.LOADS[l].gel) * 0.06, 0.4))


## The same flight in the game, frame by frame, high above everything.
func _range() -> void:
	var from := player.global_position + Vector3.UP * 150.0
	var b := {"p": from, "v": Vector3(830.0 * Ballistics.FPS, 0, 0)}
	var t := 0.0
	while (b.p as Vector3).x - from.x < 91.44:
		var s := Ballistics.step(b.p, b.v, 1.0 / 60.0, "ammo_45")
		b.p = s[0]
		b.v = s[1]
		t += 1.0 / 60.0
	var exact := Ballistics.level_shot(b.p.x - from.x, 830.0 * Ballistics.FPS, "ammo_45")
	_say("game steps of 1/60 s: drop at %.0f m off by %.1f mm" % [b.p.x - from.x, 1000.0 * absf(from.y - b.p.y - exact[1])], absf(from.y - b.p.y - exact[1]) < 0.005)


func _aim_at(p: Vector3) -> void:
	var d := p - player.eyes()
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


func _bone(z: ZombieShow, bone: String, up := 0.0) -> Vector3:
	return z.actor.bone_place(bone).origin + Vector3.UP * up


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


## Fires at a bone, `side` meters to the right of it, or at a point given in that bone's own space.
func _fire_at(z: ZombieShow, bone: String, up := 0.0, sights := true, side := 0.0, local := Vector3.INF) -> Dictionary:
	var there := func() -> Vector3:
		return (z.actor.bone_place(bone) * local if local != Vector3.INF else _bone(z, bone, up)) + player.global_basis.x * side
	_hits.clear()
	if sights:
		Input.action_press("aim")
	_aim_at(there.call())
	await _wait(0.45)
	gun._sway = Vector2.ZERO
	_aim_at(there.call())
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ok := gun.shoot()
	await _wait(0.35)
	Input.action_release("aim")
	return _hits[0] if ok and not _hits.is_empty() else {}


## Bullets all over the head, from in front, from the sides, from above and from behind: every one that goes into it kills, whoever it is and
## however they stand.
func _faces() -> void:
	for kind: String in Character.ZOMBIES:
		for move: String in ["idle", "walk", "crawl", "attack"]:
			var z := _target(kind, 5.0)
			if not z.actor.moves.has_animation(move):
				continue
			z.actor.moves.play(move, 0.0)        # at once: time stands still for this one
			z.actor.moves.seek(0.4, true)
			for _f in 3:
				await get_tree().process_frame
			var fresh := z.injuries
			var middle := z.actor.bone_place("head") * z.actor.brain
			var shots := 0
			var kills := 0
			var before := 0
			var grazes := 0
			var other := {}
			var hits := []
			for turn: float in [0.0, 0.6, -0.6, 1.5, -1.5, PI]:
				var way := (-_way).rotated(Vector3.UP, turn)          # to where the shot comes from
				var right := way.cross(Vector3.UP).normalized()
				var up := right.cross(way)
				for iy in range(-8, 6):
					for ix in range(-5, 6):
						var p := middle + right * ix * 0.02 + up * iy * 0.02
						var parts := z.passes(p + way * 1.5, p - way * 1.5)
						if parts.is_empty():
							continue
						var part: Dictionary = parts[0]
						if BodyHits.part_of(part.bone) != "head":
							if iy > -5 and turn == 0.0:
								other[part.bone] = other.get(part.bone, 0) + 1
							continue
						hits.append(part)
						var alone := Injuries.new(fresh.toughness)
						alone.strike(z.actor, part.bone, part.enter, part.exit, 200.0)
						before += int(alone.dead())
			# (Only now: whoever is killed falls down.)
			for part: Dictionary in hits:
				shots += 1
				z.injuries = Injuries.new(fresh.toughness)
				z.dead = false
				z.down = false
				var speed := 250.0
				var left := Ballistics.through_flesh(speed, (part.enter as Vector3).distance_to(part.exit), "ammo_45")
				if z.shot(part, speed, left).killed:
					kills += 1
				elif (part.enter as Vector3).distance_to(part.exit) <= Injuries.THROUGH_HEAD:
					grazes += 1
			_say("%s, %s: %d shots into the head, %d kill (%d by the brain alone), %d only graze it; from in front, others at that height hit %s" % [kind, move, shots, kills, before, grazes, other],
				shots > 60 and kills + grazes == shots and grazes < shots * 0.12)


func _targets() -> void:
	# The way with the longest clear view.
	var best := 0.0
	for i in 24:
		var d := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		var eye := player.eyes()
		var hit: Dictionary = main.bullets.ray(eye, eye + d * 60.0, [player.get_rid()])
		var l := 60.0 if hit.is_empty() else eye.distance_to(hit.position)
		if l > best:
			best = l
			_way = d
	print("AUTOTEST gun: %.0f m of clear view" % best)

	var z := _target("zombie_man", 8.0)
	var r := await _fire_at(z, "head", 0.09)
	_say("head at 8 m: %s" % [r], r.get("part") == "brain" and z.dead and z.actor.moves.current_animation == "die")

	# The chest doesn't kill, however often.
	z = _target("zombie_man", 8.0)
	gun.rounds = 7
	for i in 7:
		_hits.clear()
		await _fire_at(z, "spine_03", 0.0, true, 0.07 if i % 2 else -0.07)
		if _hits.is_empty() or _hits[0].flesh != "torso" or _hits[0].speed_out < 100.0:
			_say("chest shot %d: %s" % [i, _hits], false)
	_say("7 in the chest: dead %s, down %s, broken %s" % [z.dead, z.down, z.injuries.broken.keys()], not z.dead and not z.down)
	gun.rounds = 7
	r = await _fire_at(z, "head", 0.0, true, 0.0, z.actor.brain + Vector3(0, -0.10, 0))
	_say("through the jaw: %s" % [r], z.dead and r.get("killed", false))
	await _faces()

	# A kneecap: one round, and that leg carries nothing any more.
	z = _target("zombie_man", minf(best - 2.0, 8.0))
	z.set_process(true)
	r = await _fire_at(z, "calf_l")
	_say("knee: %s" % [r], r.get("part") == "knee_l" and r.destroyed and z.down and not z.dead)
	await _wait(2.0)
	var foot := _bone(z, "foot_l").y - z.global_position.y
	_say("then it plays %s, left foot %.2f m up, limp %s" % [z.actor.moves.current_animation, foot, z.injuries.limp()], z.actor.moves.current_animation == "crawl" and foot < 0.2 and z.injuries.limp() == {"leg_l": "knee"})
	gun.rounds = 7
	for arm: String in ["l", "r"]:
		for i in 4:
			if z.injuries.arm_works(arm):
				await _fire_at(z, "lowerarm_" + arm)
	_say("elbows shot while it crawls: broken %s" % [z.injuries.broken.keys()], not z.injuries.arm_works("l") and not z.injuries.arm_works("r"))
	await _wait(1.0)
	_say("left with %s" % z.actor.moves.current_animation, z.actor.moves.current_animation == "lie" and not z.dead)
	gun.rounds = 7
	for i in 4:
		if not z.dead:
			await _fire_at(z, "head", 0.0, true, 0.0, z.actor.brain)
	_say("brain on the ground: plays %s" % z.actor.moves.current_animation, z.dead and z.actor.moves.current_animation == "die_down")

	# Every joint and every long bone can be destroyed, and only what hangs below goes loose.
	for part: Array in [["shoulder", "upperarm", "arm"], ["elbow", "lowerarm", "arm"], ["wrist", "hand", "arm"], ["hip", "thigh", "leg"], ["knee", "calf", "leg"], ["ankle", "foot", "leg"],
			["upper arm", "upperarm", "arm", "lowerarm"], ["forearm", "lowerarm", "arm", "hand"], ["thigh", "thigh", "leg", "calf"], ["shin", "calf", "leg", "foot"]]:
		z = _target("zombie_man", 5.0)
		z.actor.play("idle", 0.0)
		var n := 0
		var bone: String = part[1] + "_r"
		var seen := []
		while not z.injuries.broken.has(part[0] + "_r") and n < 7:
			gun.rounds = 7
			var to := _bone(z, bone)
			if part.size() > 3:
				to = to.lerp(_bone(z, part[3] + "_r"), 0.5)
			r = await _fire_at(z, bone, 0.0, true, 0.0, z.actor.bone_place(bone).affine_inverse() * to)
			seen.append(r.get("part", "miss"))
			n += 1
		_say("%s: destroyed by %d %s, loose %s" % [part[0], n, seen, z.injuries.limp()], z.injuries.broken.has(part[0] + "_r") and n <= 4 and z.injuries.limp().keys() == [part[2] + "_r"] and z.down == (part[2] == "leg" and part[0] != "ankle") and not z.dead)
	z = _target("zombie_man", 5.0)
	z.set_process(true)
	z.injuries.hurt("ankle_l", 999.0)
	z.react(true)
	await _wait(0.8)
	_say("bad ankle: plays %s" % z.actor.moves.current_animation, z.actor.moves.current_animation == "limp_l" and not z.down)
	z.injuries.hurt("spine", 999.0)
	z.react(true)
	await _wait(2.0)
	_say("spine: down %s, loose %s, plays %s" % [z.down, z.injuries.limp(), z.actor.moves.current_animation], z.down and z.actor.moves.current_animation == "crawl")
	z.injuries.hurt("neck", 999.0)
	z.react(true)
	await _wait(0.5)
	_say("neck: loose %d limbs, plays %s, dead %s" % [z.injuries.limp().size(), z.actor.moves.current_animation, z.dead], z.injuries.limp().size() == 4 and z.actor.moves.current_animation == "lie" and not z.dead)
	# Limp bones keep their length.
	var worst := 0.0
	for limb: Dictionary in z.actor.limp._limbs.values():
		for i in range(1, limb.at.size()):
			worst = maxf(worst, absf(limb.at[i].distance_to(limb.at[i - 1]) - z.actor.limp._length(z.actor.skeleton, limb, i)))
	_say("loose bones stretch by %.3f m at most" % worst, worst < 0.03)

	_cuts()
	z = _target("zombie_man", 6.0)
	var behind := _another("zombie_big", 7.2)
	r = await _fire_at(z, "spine_01", 0.05)
	_say("two in a row: %s" % [_hits.map(func(h): return "%s %s %.0f m/s" % [h.kind, h.flesh, h.speed])], _hits.size() == 2 and _hits[0].kind == "zombie_man" and _hits[1].kind == "zombie_big")
	behind.queue_free()
	var start := Time.get_ticks_usec()
	for i in 50:
		z.passes(z.global_position + Vector3(0.05, 1.2, 4), z.global_position + Vector3(0.05, 1.2, -4))
	print("AUTOTEST gun: finding a hit takes %.2f ms" % ((Time.get_ticks_usec() - start) / 50000.0))


## A swing from the zombie's own side through a point on one of its bones.
func _swing(z: ZombieShow, bone: String, next: String, along: float, joules: float, sharp: bool) -> Dictionary:
	var p := z.actor.bone_place(bone).origin.lerp(z.actor.bone_place(next).origin, along)
	var way := z.global_basis.x * (-0.5 if bone.ends_with("_l") else 0.5)
	return z.blow(p + way, p - way, joules, sharp)


## An axe takes limbs off, a club doesn't.
func _cuts() -> void:
	for kind: String in Character.ZOMBIES:
		_cuts_of(kind)


func _cuts_of(kind: String) -> void:
	# The thigh is struck under the hand that hangs beside it.
	for cut: Array in [["upperarm_l", "lowerarm_l", 0.5], ["lowerarm_r", "hand_r", 0.5], ["hand_l", "middle_01_l", 0.6], ["thigh_l", "calf_l", 0.75], ["calf_r", "foot_r", 0.5], ["foot_l", "ball_l", 0.2], ["neck_01", "head", 0.5]]:
		var z := _target(kind, 5.0)
		z.actor.play("idle", 0.0)
		z.actor.moves.advance(0.0)
		for i in 6:
			_swing(z, cut[0], cut[1], cut[2], 100.0, false)
		var blunt: bool = z.injuries.severed.is_empty() and z.actor.cuts.is_empty()
		z = _target(kind, 5.0)
		z.actor.play("idle", 0.0)
		z.actor.moves.advance(0.0)
		var tris := _triangles(z.actor.body_mesh().mesh)
		var before := get_tree().root.find_children("*", "SeveredLimb", true, false).size()
		var n := 0
		var r := {}
		while n < 5 and r.get("severed", "") == "":
			var start := Time.get_ticks_usec()
			r = _swing(z, cut[0], cut[1], cut[2], 100.0, true)
			r["ms"] = (Time.get_ticks_usec() - start) / 1000.0
			n += 1
		var pieces := get_tree().root.find_children("*", "SeveredLimb", true, false)
		var left := _triangles(z.actor.body_mesh().mesh)
		var piece := _triangles(pieces[-1].mesh) if pieces.size() > before else 0
		var gone := z.actor.bone_place(cut[1]).origin
		var again := z.passes(gone + z.global_basis.z, gone - z.global_basis.z).filter(func(h): return not z.actor.has_bone(z.actor.skeleton.find_bone(h.bone)))
		_say("%s of %s: blunt keeps it %s, axe takes it off in %d at %s, %d triangles became %d + %d, %.0f ms, ghosts %d, down %s, dead %s" % [cut[0], kind, blunt, n, r.severed, tris, left, piece, r.ms, again.size(), z.down, z.dead],
			blunt and r.severed != "" and n <= 3 and pieces.size() == before + 1 and left < tris and piece > 50 and left + piece > tris and again.is_empty()
			and z.dead == (cut[0] == "neck_01") and z.down == (BodyHits.part_of(cut[0]) in ["leg", "foot"]))


func _triangles(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += m.surface_get_array_index_len(s) / 3
	return n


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
	var hold := func(b: JoyButton):
		for down in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.pressed = down
			Input.parse_input_event(e)
			await _wait(0.7)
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
	_say("10 pulls fire %d, %d left, slide back %.3f m" % [shots[0], gun.loaded(), gun.near.pistol._slide.position.z - gun.near.pistol._slide_at.z], shots[0] == 8 and gun.loaded() == 0 and gun.near.pistol._slide.position.z - gun.near.pistol._slide_at.z > 0.04)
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
	for _q in 4:                         # axe, shovel, pry bar, empty hands, and back to the pistol
		await press.call(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.4)
	player.set_body("woman")
	await _wait(0.3)
	_say("the woman has it too", gun.out and gun.arms.visible and gun.arms.kind == "woman" and gun.shoot())
	for i in 7:
		await press.call(JOY_BUTTON_DPAD_DOWN)
	_say("%d zombies after 7 presses" % main.zombies.size(), main.zombies.size() == 6)
	await hold.call(JOY_BUTTON_DPAD_LEFT)
	var views: Array = main.zombie.find_children("*", "BoneView", true, false)
	_say("D-pad left held shows bones", BoneView.shown and views.size() == 1 and views[0].visible)
	await hold.call(JOY_BUTTON_DPAD_LEFT)
	player.set_flying(true)
	await _wait(0.4)
	_say("no gun while flying", not gun.arms.visible and not gun.shoot())
	player.set_flying(false)


## Pictures of zombies with destroyed joints, and of their bones.
func _injury_views(path: String) -> void:
	main.hud.visible = false
	main.crosshair.modulate.a = 0.0
	gun.out = false
	player.set_look(deg_to_rad(-23.0), -0.12)
	_way = -player.global_basis.z
	var right := player.global_basis.x
	var shoot := func(name: String):
		for _f in 2:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
		print("Saved ", name)
	# Knee, ankle, shoulder and elbow.
	var cast := [_target("zombie_man", 3.4), _another("zombie_woman", 3.4), _another("zombie_big", 3.4), _another("zombie_man", 3.4)]
	for i in 4:
		cast[i].stand(player.global_position + _way * 3.4 + right * (i - 1.5) * 1.1, player.rotation.y + PI + (0.9 if i == 0 else 0.0))
		cast[i].set_process(true)
	for hurt: Array in [[0, "knee_l"], [1, "ankle_r"], [2, "shoulder_r"], [2, "elbow_l"]]:
		cast[hurt[0]].injuries.hurt(hurt[1], 999.0)
	cast[3].injuries.hurt("knee_r", 40.0)
	cast[3].injuries.hurt("spine", 60.0)
	cast[3].injuries.hurt("brain", 20.0)
	cast[3].injuries.hurt("shoulder_l", 30.0)
	for i in 3:
		cast[i].react(true)
	await _wait(0.7)
	await shoot.call("falling")
	await _wait(2.2)
	await shoot.call("broken")
	BoneView.shown = true
	await shoot.call("bones")
	BoneView.shown = false
	for i in range(1, 4):
		cast[i].visible = false
	cast[0].injuries.hurt("elbow_r", 999.0)
	cast[0].react(true)
	cast[0].stand(player.global_position + _way * 2.2, player.rotation.y + PI + 1.2)
	player.set_look(player.rotation.y, -0.5)
	await _wait(1.5)
	await shoot.call("crawl")
	BoneView.shown = true
	await shoot.call("crawl_bones")
	BoneView.shown = false
	# An axe.
	cast = [_target("zombie_man", 2.6), _another("zombie_woman", 2.6), _another("zombie_big", 2.6)]
	player.set_look(player.rotation.y, -0.32)
	for i in 3:
		cast[i].stand(player.global_position + _way * 2.6 + right * (i - 1) * 1.1, player.rotation.y + PI + 0.3)
		cast[i].set_process(true)
		cast[i]._process(0.01)
	await _wait(0.3)
	for hit: Array in [[0, "lowerarm_r", "hand_r", 0.4], [0, "upperarm_l", "lowerarm_l", 0.6], [1, "neck_01", "head", 0.5], [2, "calf_r", "foot_r", 0.3]]:
		for i in 2:
			if not cast[hit[0]].injuries.severed.has(("head" if hit[1] == "neck_01" else ("arm" if "arm" in hit[1] else "leg") + hit[1].right(2))):
				_swing(cast[hit[0]], hit[1], hit[2], hit[3], 130.0, true)
	await _wait(0.15)
	await shoot.call("cut")
	await _wait(3.5)
	await shoot.call("cut_later")
	player.camera.fov = 30.0
	gun.set_process(false)
	for i in 3:
		_aim_at(_bone(cast[i], "spine_01") - Vector3(0, 0.25, 0))
		await shoot.call("cut_close%d" % i)
	gun.set_process(true)
	BoneView.shown = true
	await shoot.call("cut_bones")
	BoneView.shown = false


## Pictures of the pistol.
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
