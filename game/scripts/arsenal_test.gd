class_name ArsenalTest
extends Node
## Automated check of all guns, their parts and the page to put them together.
##   godot --headless -- --gun=all [--which=m4a1]            every gun is aimed, fired, worked and loaded
##   godot --headless -- --gun=parts                         every part on every gun, rounds, saving, the page
##   godot -- --gun=looks --shot=out.png [--which=m4a1,...] [--only=hip,aim,...]      pictures in the hands
##   godot -- --gun=page --shot=out.png                      ... and of the page

const DRESSED := {
	"glock_17": ["g17_slide_cut", "g17_barrel_threaded", "suppressor_9", "g17_reflex", "pistol_light", "g17_well", "g17_sleeve"], "glock_21": ["g21_barrel_threaded", "comp_45", "g17_sights_tall", "pistol_laser", "g17_sleeve"],
	"m4a1": ["ar_guard_quad", "ar_stock_wide", "ar_grip_moe", "optic_holo", "fore_vertical", "rail_laser", "suppressor_556", "ar_charge_wide"], "m16a2": ["optic_acog", "ar_barrel_18", "ar_stock_precise", "ar_guard_moe", "bipod"],
	"ruger_1022": ["r22_stock_target", "r22_barrel_threaded", "suppressor_22", "optic_micro"], "rem_700": ["r700_stock_tactical", "r700_barrel_fluted", "optic_hunting", "r700_bolt_knob", "r700_box", "bipod"],
	"rem_870": ["r870_stock_folding", "r870_barrel_18", "r870_pump_rail", "r870_tube_6", "r870_ghost", "r870_saddle", "rail_light", "fore_stubby", "r870_shield"], "pistol": []}

var main: Node3D
var player: Player
var gun: PlayerGun
var carry: Carry
var args := {}
var _failed := 0
var _hits := []
var _way := Vector3.FORWARD


func run(game: Node3D, args_: Dictionary) -> void:
	main = game
	args = args_
	RenderingServer.render_loop_enabled = false
	player = main.player
	gun = main.gun
	carry = main.carry
	player.set_flying(false)
	main.bullets.body_hit.connect(func(r): _hits.append(r))
	await _wait(1.0)
	if main.atv != null:
		main.atv.queue_free()
		main.atv = null
	match String(args.gun):
		"all":
			_find_way()
			for id: String in _which():
				await _shoots(id, false)
				await _shoots(id, true)
		"parts":
			_parts()
			_rounds()
			await _page()
		"looks":
			await _looks()
		"page":
			await _page_looks()
	print("ARSENAL %s" % ("%d FAILED" % _failed if _failed > 0 else "all ok"))
	get_tree().quit(1 if _failed > 0 else 0)


func _which() -> Array:
	return String(args.which).split(",") if args.has("which") else Guns.ALL.keys()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String, ok: bool) -> void:
	_failed += int(not ok)
	print("ARSENAL %s: %s" % ["ok" if ok else "FAILED", what])


## One of these guns, full, into the hands, with two more magazines and a box of rounds.
func _give(id: String, dressed: bool) -> Dictionary:
	for it: Dictionary in carry.list.duplicate():
		if Guns.known(it.id):
			carry.list.erase(it)
	var g := Guns.fresh(id)
	if dressed:
		for p: String in DRESSED[id]:
			var why := Guns.why_not(g, p)
			if why != "":
				_say("%s on %s: %s" % [p, id, why], false)
			Guns.put_part(g, p)
	var l := Guns.plain_load(Guns.ALL[id].cal)
	if Guns.tube(g):
		g.mag = {"id": "tube", "in": []}
		Guns.push(g.mag, l, Guns.holds(g, g.mag))
	else:
		var m: String = Guns.ALL[id].mag if Guns.ALL[id].mag != "tube" else "mag_r700_5"
		g.mag = Guns.full_mag(m, l)
		for _k in 2:
			carry.list.append(Guns.full_mag(m, l))
	g.chamber = l
	carry.list.append(Items.make(l))
	carry.list.append(g)
	carry.tell()
	gun.wield(g)
	player.take(gun)
	return g


## The way with the longest clear view.
func _find_way() -> void:
	var best := 0.0
	for i in 24:
		var d := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		var eye := player.eyes()
		var hit: Dictionary = main.bullets.ray(eye, eye + d * 60.0, [player.get_rid()])
		var l := 60.0 if hit.is_empty() else eye.distance_to(hit.position)
		if l > best:
			best = l
			_way = d


func _target(away: float, kind := "zombie_man") -> ZombieShow:
	for z in main.zombies:
		if is_instance_valid(z):
			z.free()
	main.zombies.clear()
	var z := ZombieShow.new()
	main.add_child(z)
	main.zombies.append(z)
	z.setup(main.streamer, kind)
	z.set_process(false)
	z.actor.moves.speed_scale = 0.0
	z.stand(player.global_position + _way * away, atan2(-_way.x, -_way.z) + PI)
	return z


func _aim_at(p: Vector3) -> void:
	var d := p - player.eyes()
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


## Every round there is: in the gun, in magazines and loose.
func _all_rounds() -> int:
	var n := 0
	for it: Dictionary in carry.every():
		if Guns.is_ammo(it.id):
			n += int(it.get("rounds", Guns.LOADS[it.id].box))
		elif Guns.is_mag(it.id):
			n += Guns.left(it)
		elif Guns.is_gun(it.id):
			n += Guns.loaded(it)
	return n


func _until(so: Callable, seconds: float) -> float:
	var t := 0.0
	while not so.call() and t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
	return t


# ------------------------------------------------------------------ firing

func _shoots(id: String, dressed: bool) -> void:
	if dressed and DRESSED[id].is_empty():
		return
	var g := _give(id, dressed)
	var name_ := "%s%s" % [Guns.ALL[id].n, " with other parts" if dressed else ""]
	var z := _target(8.0)
	await _until(func(): return gun._raise >= 1.0, 3.0)
	Input.action_press("aim")
	_aim_at(z.actor.bone_place("head") * z.actor.brain)
	await _until(func(): return gun.aim >= 1.0, 3.0)
	await _wait(0.1)
	# Where the sights are: before the eye, level.
	# (Behind a scope the arms are not drawn and stay where they were.)
	var s := gun.near.sight
	var on := gun._on_screen() if gun.scoped() else player.camera.global_transform.affine_inverse() * gun.near.global_transform
	gun._sway = Vector2.ZERO
	var line := on * Vector3(0, s.x, -0.1)
	var center := Vector2(line.x, line.y).length() * 1000.0
	var had := _all_rounds()
	var full := gun.loaded()
	_hits.clear()
	_aim_at(z.actor.bone_place("head") * z.actor.brain)
	await get_tree().physics_frame
	gun._sway = Vector2.ZERO
	var fired := gun.shoot()
	await _wait(0.3)
	_say("%s: aims (sights %.1f mm off), fires %s, hits %s, the brain is gone %s, %d of %d left" % [name_, center, fired, _hits.size(), z.dead, gun.loaded(), full],
		center < 6.0 and fired and not _hits.is_empty() and z.dead and gun.loaded() == full - 1)
	Input.action_release("aim")
	z.queue_free()
	main.zombies.clear()
	player.set_look(player.rotation.y, 0.5)
	# Until it is empty.
	var shots := 1
	var t := 0.0
	while gun.loaded() > 0 and t < 25.0:
		if Guns.by_hand(g):
			await _until(func(): return gun.chamber and gun._act == "", 3.0)
		if gun.shoot():
			shots += 1
		await get_tree().process_frame
		t += get_process_delta_time()
	_say("%s: %d shots until it is empty, in %.1f s, %d rounds less" % [name_, shots, t, had - _all_rounds()], shots == full and had - _all_rounds() == full)
	# Full again.
	await _wait(0.3)
	var before := _all_rounds()
	gun.reload()
	t = await _until(func(): return not gun.reloading and gun._act == "", 12.0)
	_say("%s: loads in %.1f s, %d in it, chamber %s, no round lost: %s" % [name_, t, gun.loaded(), gun.chamber, _all_rounds() == before], gun.loaded() >= mini(full - 1, 5) and gun.chamber and _all_rounds() == before and t < 11.0)
	# Bursts and full auto.
	var modes: Array = Guns.ALL[id].modes
	if modes.size() > 1:
		gun.next_mode()
		var n := [0]
		var count := func(): n[0] += 1
		gun.fired.connect(count)
		Input.action_press("fire")
		await _wait(1.0)
		Input.action_release("fire")
		await _wait(0.2)
		gun.fired.disconnect(count)
		_say("%s: %s fires %d in a second" % [name_, Guns.mode(g), n[0]], n[0] == 3 if Guns.mode(g) == Guns.BURST else n[0] >= 9 and n[0] <= 15)
	# Empty magazines are filled from the box.
	if not Guns.tube(g):
		for it: Dictionary in carry.every():
			if Guns.is_mag(it.id):
				it["in"] = []
		g.mag["in"] = []
		g.chamber = ""
		gun.reload()
		await _wait(2.6)
		var some := Guns.left(gun._to_fill())
		gun.reload()
		await _until(func(): return not gun.reloading and gun._act == "" and gun.chamber, 5.0)
		_say("%s: fills an empty magazine, %d in 2.6 s, then goes on with %d" % [name_, some, gun.loaded()], some >= 3 and gun.loaded() >= some and gun.chamber)
	player.set_third_person(true)
	await _wait(0.7)
	Input.action_press("aim")
	await _wait(0.9)
	var off := rad_to_deg((-gun.far.global_basis.z).angle_to(-player.camera.global_basis.z))
	_say("%s: seen from behind it points %.1f degrees off the view" % [name_, off], off < 6.0 and gun.far.is_visible_in_tree())
	Input.action_release("aim")
	player.set_third_person(false)


# ------------------------------------------------------------------ parts, rounds, saving

func _parts() -> void:
	var tried := 0
	for id: String in Guns.ALL:
		for p: String in Guns.PARTS.keys() + Guns.MAGS.keys():
			var g := Guns.fresh(id)
			if not Guns.fits(p, g):
				continue
			if Guns.is_mag(p):
				g.mag = {"id": p, "in": []}
				if id == "rem_700":
					Guns.put_part(g, "r700_box")
			else:
				# What it needs first.
				for other: String in ["ar_guard_quad", "r870_pump_rail", "r870_barrel_18", "g17_barrel_threaded", "g21_barrel_threaded", "r22_barrel_threaded", "r700_barrel_threaded"]:
					if Guns.why_not(g, p) != "" and Guns.fits(other, g):
						Guns.put_part(g, other)
				if Guns.why_not(g, p) != "":
					_say("%s on %s: %s" % [p, id, Guns.why_not(g, p)], false)
					continue
				Guns.put_part(g, p)
			tried += 1
			var mesh := GunModel.whole(g) if id != "pistol" else PistolModel.piece("magazine")
			var size := mesh.get_aabb().size
			var m := GunModel.create(g, true)
			m.pose({"slide": 0.5, "bolt": 0.5, "pump": 0.5})
			if size.length() < 0.15 and id != "pistol" or size.length() > 1.6 or m.muzzle.z > -0.05 or m.sight.x < 0.005 or m.sight.x > 0.17:        # a scope on the M16's handle is 157 mm over the hand
				_say("%s with %s: %s, muzzle %s, sights %s" % [id, p, size, m.muzzle, m.sight], false)
			m.free()
	for p: String in Guns.PARTS:
		if not Guns.ALL.keys().any(func(id): return Guns.fits(p, {"id": id})):
			_say("%s fits nothing" % p, false)
	_say("%d parts and magazines on their guns" % tried, tried > 120)
	# Any gun people could have had, and what is in it.
	var kinds := {}
	for n in 400:
		var from: String = Guns.FOUND.keys()[n % Guns.FOUND.size()]
		var it := Items.make(from, {"v": n})
		kinds[it.id] = int(kinds.get(it.id, 0)) + 1
		if Guns.FOUND.has(it.id) or Guns.is_gun(it.id) and (Guns.left(it.mag) > Guns.holds(it, it.mag) or Guns.weight(it) < 1.0 or Guns.weight(it) > 18.0):
			_say("found %s" % it, false)
	_say("found: %s" % kinds, kinds.size() >= 12)
	var old := {"id": "pistol", "rounds": 5, "chamber": 1, "on": "belt1"}
	Items.mend(old)
	_say("a pistol of an older game: %s" % Items.note(old), Guns.left(old.mag) == 5 and old.chamber == "ammo_45")
	for id: String in Guns.ALL:
		var n := Guns.numbers(Guns.fresh(id))
		print("ARSENAL %-12s %5.1f lb  kick %.1f  %.1f moa  handling %.2f  loud %.2f  %4.0f ft/s %5.0f ft lb" % [id, n.lb, n.kick, n.moa, n.handling, n.loud, n.fps, n.joules * 0.7376])


func _rounds() -> void:
	var m := Guns.full_mag("mag_ar_30", "ammo_rifle", 3)
	Guns.push(m, "ammo_556_ap", 2)
	var out := []
	while Guns.left(m) > 0:
		out.append(Guns.pop(m))
	_say("the last ones go out first: %s" % [out], out == ["ammo_556_ap", "ammo_556_ap", "ammo_rifle", "ammo_rifle", "ammo_rifle"])
	var list := [{"id": "ammo_9mm", "rounds": 30}]
	Items.add(list, {"id": "ammo_9mm", "rounds": 35})
	_say("two boxes become %s" % [list], list.size() == 2 and int(list[0].rounds) == 50 and int(list[1].rounds) == 15)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.09)


func _page() -> void:
	var g := _give("m4a1", false)
	carry.list.append_array(["optic_dot", "ar_guard_quad", "fore_vertical", "suppressor_556"].map(func(id): return Items.make(id)))
	var had := Items.weight_of(carry.list)
	var screen: CharacterScreen = main.survivor.screen
	screen.open(CharacterScreen.GUNS)
	var page := screen.guns_page
	await _wait(0.2)
	_say("the page shows %s, %d lines" % [page.gun.get("id", ""), page.rows.size()], is_same(page.gun, g) and page.rows.size() == 15)
	page.picked = page.rows.find_custom(func(r): return r[0] == "under")
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("no grip without rails: %s" % page._note.text, Guns.part(g, "under") == "" and page._note.text != "")
	for slot: String in ["guard", "under", "sights", "muzzle"]:
		page.picked = page.rows.find_custom(func(r): return r[0] == slot)
		await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("four parts on: %s" % [g.parts], g.parts.guard == "ar_guard_quad" and g.parts.get("under") == "fore_vertical" and g.parts.sights == "optic_dot")
	_say("the old ones are on the player, nothing got lost (%.2f lb, %.2f before)" % [Items.weight_of(carry.list), had], carry.has("ar_guard_plain") and carry.has("ar_handle") and absf(Items.weight_of(carry.list) - had) < 0.01)
	_say("the gun in the hands has them, too", gun._look == gun._looks() and gun.near.optic.get("mark", "") == "dot")
	page.picked = page.rows.find_custom(func(r): return r[0] == "guard")
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_say("without rails the grip comes off: %s" % page._note.text, Guns.part(g, "under") == "" and carry.has("fore_vertical"))
	var n := _all_rounds()
	page.picked = page.rows.find_custom(func(r): return r[0] == "load")
	await _press(JOY_BUTTON_A)
	_say("A empties the magazine", Guns.left(g.mag) == 0 and _all_rounds() == n)
	var laid: int = main.searcher.stash.laid.count()
	page.picked = page.rows.size() - 1
	await _press(JOY_BUTTON_A)
	_say("the crate stands there", main.searcher.stash.laid.count() == laid + 1)
	# Another bolt gun feed, there and back.
	var r := _give("rem_700", false)
	carry.list.append_array([Items.make("r700_box"), Guns.full_mag("mag_r700_10", "ammo_308")])
	page.gun = r
	page.paint()
	n = _all_rounds()
	page.fit("feed", "r700_box")
	page.picked = page.rows.find_custom(func(o): return o[0] == "load")
	page._read()
	page._other_magazine(1)
	var ten := Guns.holds(r, r.mag)
	page.fit("feed", "r700_floor")
	_say("a box magazine in the 700 and out again: %d, then %d, no round lost %s" % [ten, Guns.holds(r, r.mag), _all_rounds() == n], ten == 10 and Guns.holds(r, r.mag) == 4 and _all_rounds() == n)
	await _press(JOY_BUTTON_B)
	await _wait(0.2)
	_say("B closes it", not screen.is_open())
	# On the disk and back.
	var kept: ThingsKept = main.kept
	kept.file = "user://guns_test.dat"
	r["paint"] = 3
	kept.save()
	carry.begin()
	kept.restore()
	var again := carry.guns()
	_say("saved: %s" % Items.note(again[0]) if not again.is_empty() else "saved: nothing", again.size() == 1 and again[0].id == "rem_700" and again[0].paint == 3 and is_same(gun.item, again[0]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.file))


# ------------------------------------------------------------------ pictures

func _save(name_: String) -> void:
	RenderingServer.render_loop_enabled = true           # (nobody sees the frames between: needs --fixed-fps 60, or the waits take no time)
	for _f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(String(args.path).replace(".png", "_%s.png" % name_))
	RenderingServer.render_loop_enabled = false
	print("ARSENAL picture %s after %.0f s" % [name_, Time.get_ticks_msec() / 1000.0])


## Goes on until the hands are so far through what they do, then stands still.
func _hold_at(act: String, at: float) -> void:
	await _until(func(): return gun._act == act and gun._at >= at, 6.0)


func _looks() -> void:
	main.hud.visible = false
	player.set_look(deg_to_rad(-23.0), -0.03)
	_way = -player.global_basis.z
	var only: Array = String(args.get("only", "hip,aim,side,front,load")).split(",")
	var side := Camera3D.new()
	side.fov = 32.0
	main.add_child(side)
	for one: String in _which():
		var dressed := one.ends_with("+")
		var id := one.trim_suffix("+")
		_target(5.0)
		var g := _give(id, dressed)
		var n := id + ("_x" if dressed else "")
		await _until(func(): return gun._raise >= 1.0, 3.0)
		await _wait(0.2)
		if "hip" in only:
			await _save(n + "_hip")
		if "aim" in only:
			Input.action_press("aim")
			await _until(func(): return gun.aim >= 1.0, 3.0)
			await _wait(0.2)
			await _save(n + "_aim")
		if "shot" in only:
			gun.shoot()
			gun._process(0.012)
			gun.set_process(false)
			await _save(n + "_shot")
			gun.set_process(true)
		Input.action_release("aim")
		if "load" in only:
			await _wait(0.5)
			if Guns.by_hand(g):
				gun.shoot()
				await _hold_at("cycle", 0.45)
				await _save(n + "_cycle")
				await _until(func(): return gun._act == "", 3.0)
			if Guns.tube(g):
				Guns.pop(g.mag)
			else:
				g.mag["in"] = []
				g.chamber = ""
			gun.reload()
			if Guns.long(g):
				for at: float in ([0.09, 0.22, 0.52, 0.76] if not Guns.tube(g) else [0.3, 0.62]):
					await _hold_at("mag" if not Guns.tube(g) else "shell", at)
					await _save(n + "_load%d" % roundi(at * 100.0))
			await _until(func(): return not gun.reloading and gun._act == "", 8.0)
		if "side" in only or "front" in only:
			player.set_third_person(true)
			await _wait(0.6)
			for up: bool in [false, true]:
				if up:
					Input.action_press("aim")
					await _wait(0.8)
				var mid := player.global_position + Vector3.UP * 1.25
				for view: Array in [["side", -player.global_basis.x * 2.6 - player.global_basis.z * 1.0], ["front", -player.global_basis.z * 2.4 + player.global_basis.x * 1.3], ["right", player.global_basis.x * 2.6 - player.global_basis.z * 0.5]]:
					if view[0] in only:
						side.current = true
						side.global_position = mid + view[1]
						side.look_at(mid)
						await _save("%s_%s%s" % [n, view[0], "_up" if up else ""])
						player.camera.current = true
			Input.action_release("aim")
			player.set_third_person(false)
		print("ARSENAL pictures of ", one)


func _page_looks() -> void:
	main.hud.visible = false
	var screen: CharacterScreen = main.survivor.screen
	for one: Array in [["m4a1", "sights"], ["glock_17", "muzzle"], ["rem_870", "stock"], ["rem_700", "want"]]:
		var g := _give(one[0], one[0] != "glock_17")
		carry.list.append_array(Guns.PARTS.keys().filter(func(p): return Guns.fits(p, g) and hash(p) % 2 == 0).map(func(p): return Items.make(p)))
		screen.guns_page.gun = g
		screen.open(CharacterScreen.GUNS)
		var page := screen.guns_page
		page.picked = page.rows.find_custom(func(r): return r[0] == one[1])
		page.paint()
		await _wait(0.6)
		await _save("page_" + one[0])
		screen.close()
		await _wait(0.3)
