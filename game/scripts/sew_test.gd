class_name SewTest
extends Node
## Automated checks of dirty and torn clothes, washing, sewing and sewing kits (ClothesCare, Sewing, Mender, SewLoot):
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --sew=rules      dirt, holes, patches, stitches, where kits lie
##   ... --sew=1                      in the game: tear, wash (by hand, in a lake, in a machine on a generator), sew and stitch by the menus
##   ... --sew=views --shot=out.png   pictures: clothes that got dirty, torn and mended, the menus, the sewing things  [--only=body|arms|menu|sheet]

const SHEET := {"kits": ["cookie_tin", "sewing_kit", "sewing_kit", "scissors"], "cloth": ["rag", "denim_strip", "leather_strip", "wool_cloth"], "small": ["thread", "thread", "thread", "needle", "suture_kit"]}

var main: Node
var player: Player
var carry: Carry
var stash: Stash
var life: Survivor
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("SEW %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	carry = main.carry
	stash = main.searcher.stash
	life = main.survivor
	life.grabs.wait = 1e9
	match args.sew:
		"rules":
			_rules()
			_wounds()
			_loot()
		"views":
			await _views(args.get("path", "sew.png"), args.get("only", ""))
		_:
			await _game()
	RenderingServer.render_loop_enabled = true
	print("SEW %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _press(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.06)


# ------------------------------------------------------------------ rules

func _rules() -> void:
	var c := ClothesCare.new()
	var o: Dictionary = Wardrobe.START.man
	var shirt: String = o.top
	for id: String in ClothesCare.worn(o):
		ClothesCare._made[id] = Stars.MID             # as the catalog says: what their stars do is checked in StarsTest
	var jeans: String = o.bottom
	c.pass_time(o, 3600.0, 1.0)
	var hour := float(c.peek(shirt).dirt)
	c.pass_time(o, 3600.0 * 5.0, 1.0)
	_check("an hour of walking makes clothes a bit dirty, six hours filthy", hour > 0.12 and hour < 0.35 and c.say(shirt).contains("filthy"), "%.2f, then %s" % [hour, c.say(shirt)])
	c.wash(shirt, false)
	var water := c.say(shirt)
	c.wash(shirt, true)
	_check("water alone doesn't get everything out, soap does", water.contains("a bit dirty") and c.say(shirt) == "wet", "%s | %s" % [water, c.say(shirt)])
	var warm := c.warmth(shirt, "chest")
	c.pass_time(o, ClothesCare.DRIES_IN * 60.0, 0.25)
	_check("wet clothes are cold and dry on the body", c.warmth(shirt, "chest") > warm * 1.8 and float(c.peek(shirt).wet) == 0.0)
	c.begin()

	# How often what gets through leaves a hole.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var told := []
	var some := true
	for kind: String in ClothesCare.RIPS:
		var n := 0
		for _k in 500:
			c.begin()
			n += int(c.rip(o, "thigh_l", kind, false, rng).has(jeans))
		told.append("%s %d %%" % [kind, n / 5])
		some = some and n > 25
	_check("jeans get holes", some, ", ".join(told))

	c.begin()
	var whole := ClothesGuard.stops(o, "thigh_l", true, c)
	_check("whole clothes are as good as the catalog says", is_equal_approx(whole, ClothesGuard.stops(o, "thigh_l", true)) and is_equal_approx(ClothesGuard.insulation(o, "", c), ClothesGuard.insulation(o)))
	var steps := [whole]
	var cold := [ClothesGuard.insulation(o, "thigh_l", c)]
	for _k in 3:
		c.hole(jeans, "thigh_l")
		steps.append(ClothesGuard.stops(o, "thigh_l", true, c))
		cold.append(ClothesGuard.insulation(o, "thigh_l", c))
	_check("each hole lets more through, and more cold", steps[0] > steps[1] and steps[1] > steps[2] and steps[2] > steps[3] and cold[0] > cold[1] and cold[2] > cold[3] and is_equal_approx(ClothesGuard.stops(o, "thigh_r", true, c), ClothesGuard.stops(o, "thigh_r", true)), "bites %s, R %s" % [steps, cold])
	c.shut(jeans, "thigh_l", 0)
	var shut0 := ClothesGuard.stops(o, "thigh_l", true, c)
	c.shut(jeans, "thigh_l", 10)
	var shut10 := ClothesGuard.stops(o, "thigh_l", true, c)
	_check("a hole sewn shut is nearly as good, by a master as good as new", shut0 > steps[1] and shut0 < whole and is_equal_approx(shut10, whole), "%.3f, %.3f of %.3f" % [shut0, shut10, whole])
	var worths := []
	for cloth: String in Sewing.CLOTH:
		for lv: int in [0, 10]:
			var one := ClothesCare.new()
			one.sew_on(jeans, "thigh_l", cloth, lv)
			one.sew_on(jeans, "thigh_l", cloth, lv, true)
			worths.append([ClothesGuard.stops(o, "thigh_l", true, one), ClothesGuard.stops(o, "thigh_l", false, one), ClothesGuard.insulation(o, "thigh_l", one)])
	var better := worths.all(func(w): return w[0] > whole and w[1] > ClothesGuard.stops(o, "thigh_l", false) and w[2] > cold[0])
	for k in 4:
		better = better and worths[k * 2 + 1][0] > worths[k * 2][0] and worths[k * 2 + 1][2] > worths[k * 2][2]
	_check("patch and lining make whole clothes better, skill more so", better and worths[1][0] > worths[5][0] and worths[5][2] > worths[1][2], str(worths.map(func(w): return "%d/%d/%.1f" % [roundi(w[0] * 100), roundi(w[1] * 100), w[2]])))
	c.hole(jeans, "thigh_l")
	c.sew_on(jeans, "thigh_l", "leather_strip", 5)
	_check("a patch closes the hole", c.holes(jeans) == 0 and c.pounds(o) > 0.1, c.say_part(jeans, "thigh_l"))
	c.hole(jeans, "thigh_l")
	_check("the next blow takes the patch, not the jeans", c.holes(jeans) == 0 and not c.peek(jeans).patch.has("thigh_l"))
	c.hole(jeans, "groin")
	c.sew_on(jeans, "thigh_r", "wool_cloth", 3, true)
	c.soil(o, 0.4)
	c.splash(o, 0.3)
	var again := ClothesCare.new()
	again.restore(JSON.parse_string(JSON.stringify(c.save())))
	_check("it is all kept", str(again.save()) == str(c.save()) or again.say(jeans) == c.say(jeans) and again.say_part(jeans, "thigh_r") == c.say_part(jeans, "thigh_r") and again.holes(jeans) == 1, "%s | %s" % [again.say(jeans), again.say_part(jeans, "thigh_r")])
	again.restore(JSON.parse_string('{"no_such_shirt": {"dirt": 1}, "%s": {"holes": {"nose": 3, "chest": 9}, "patch": {"chest": ["gold", 1]}, "dirt": 7}}' % shirt))
	_check("nonsense in the file does nothing", again.pieces.size() == 1 and again.peek(shirt).holes.chest == 3 and again.peek(shirt).patch.is_empty() and again.peek(shirt).dirt == 1.0)
	var how := c.look("man", o)
	_check("it can be drawn", how[0].size() == 12 and how[1].size() == how[2].size() and how[1].size() >= 1, str(how[1].size()))
	# Every material is something that tears or something hard.
	var lost := []
	for m: String in Sewing.TOUGH + Sewing.HARD:
		if not Wardrobe.catalog().materials.has(m):
			lost.append(m)
	for id: String in Sewing.CUTS:
		if not Items.known(id) or Items.slot(id) != "" or Gear.sets_up(id):
			lost.append(id)
	for id: String in [Sewing.NEEDLE, Sewing.THREAD, Sewing.SUTURES, Sewing.TAPE] + Sewing.CLOTH.keys() + Sewing.BLADES + Mender.SOAPS.keys():
		if not Items.known(id):
			lost.append(id)
	_check("all these things and materials exist", lost.is_empty(), "%s; not in the list: %s" % [lost, Wardrobe.catalog().materials.keys().filter(func(m): return not m in Sewing.TOUGH)])


func _wounds() -> void:
	var times := {}
	for how: Array in [["bandage"], ["stitch", "bandage"]]:
		var h := BodyHealth.new()
		h.use_seed(3)
		h.hurt("forearm_l", 0.0, "cut", "test")
		h.treat("forearm_l", "clean")
		if how.size() == 1:
			_check("a laceration can be stitched, but needn't be", h.treatments("forearm_l").any(func(t): return t[1] == "Stitch the laceration") and h.needle)
		for t: String in how:
			h.treat("forearm_l", t)
		var bleeds := h.bleeding()
		var s := 0.0
		while h.has("cut") and s < 7200.0:
			h.pass_time(2.0)
			s += 2.0
		times[how.size()] = [s / 60.0, bleeds]
	_check("stitched it bleeds less and heals sooner", times[2][0] < times[1][0] * 0.75 and times[2][1] < times[1][1], "%s" % times)
	var g := BodyHealth.new()
	g.needle = false
	g.hurt("thigh_l", 0.0, "deep", "test")
	g.treat("thigh_l", "clean")
	g.treat("thigh_l", "bandage")
	_check("without a needle a deep wound can still be cleaned and bandaged", g.todo("thigh_l").is_empty(), str(g.todo("thigh_l")))
	g.needle = true
	_check("with one it asks for stitches", g.todo("thigh_l").any(func(t): return t[0] == "unwrap"), str(g.todo("thigh_l")))
	g.treat("thigh_l", "unwrap")
	g.parts.thigh_l.wounds[0].safe = 0.0
	g.treat("thigh_l", "stitch", 0.0)
	_check("a needle from a sewing kit brings dirt into a wound that wasn't disinfected", g.parts.thigh_l.wounds[0].stitched and g.parts.thigh_l.wounds[0].dirt >= 0.6)


func _loot() -> void:
	var odd := []
	for id: String in ["needle", "thread", "sewing_kit", "cookie_tin", "scissors", "denim_strip", "leather_strip", "wool_cloth", "suture_kit", "rag"]:
		var look := ItemLooks.of(Items.make(id, {"v": 2}))
		var size: AABB = look.box
		if look.buf.v.size() < 12 or look.buf.v.size() > 1500 or size.get_longest_axis_size() > 0.24 or size.position.y < -0.003:
			odd.append("%s: %d points, %s" % [id, look.buf.v.size(), size])
	_check("they all have models", odd.is_empty(), str(odd))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var has := {}
	var empty := 0
	for k in 1000:
		var kit := SewLoot.one(SewLoot.KITS[k % 2], rng)
		empty += int(kit.holds.is_empty())
		for id: String in SewLoot.IN_KIT:
			if Items.has(kit.holds, id):
				has[id] = int(has.get(id, 0)) + 1
	_check("a kit might have thread, a needle or scissors in it", has.thread > 700 and has.needle > 600 and has.scissors > 350 and has.scissors < 550, "of 1000 kits: %s, empty %d" % [has, empty])
	var told := []
	var ok := true
	for p: Array in [["sewing cabinet", "bedroom", "sewing_cabinet", 1.0], ["dresser", "bedroom", "dresser_6", 0.02], ["laundry hamper", "laundry", "hamper_wicker", 0.02], ["supply cabinet", "hp_trauma", "hp_cabinet", 0.0], ["refrigerator", "kitchen", "fridge", 0.0]]:
		var kits := 0
		var needles := 0
		var packs := 0
		for q in 400:
			var list := []
			SewLoot.put_in({"key": "test/%d" % q, "name": p[0], "room": p[1], "design": p[2], "lb": 60.0}, list)
			kits += int(list.any(func(it): return it.id in SewLoot.KITS))
			needles += int(Items.has(Items.all_in(list), "needle"))
			packs += int(Items.has(list, "suture_kit"))
		told.append("%s: kits %.1f %%, needles %.1f %%, sutures %.1f %%" % [p[0], kits / 4.0, needles / 4.0, packs / 4.0])
		ok = ok and (kits > 0) == (p[3] > 0.0) and (packs > 0) == (p[1] == "hp_trauma")
	_check("where they lie", ok, "; ".join(told))


# ------------------------------------------------------------------ in the game

func _give(id: String, more := {}) -> Dictionary:
	var it := Items.make(id, more)
	carry.list.append(it)
	carry.tell()
	return it


func _page() -> CarePage:
	return main.wardrobe._care


## Picks a line of the page by what it says and does it.
func _do(text: String) -> String:
	var page := _page()
	for k in page._rows.size():
		if String(page._rows[k].text).begins_with(text):
			page.picked = k
			await _press(JOY_BUTTON_A)
			var t := 0
			while not life.mender.doing.is_empty() and t < 6000:
				await get_tree().process_frame
				t += 1
			await _wait(0.05)
			return String(page._rows[k].note) if k < page._rows.size() else ""
	return "NO SUCH LINE: %s" % [page._rows.map(func(r): return r.text)]


func _open(row: String) -> void:
	if not life.screen.is_open():
		life.screen.open(CharacterScreen.CLOTHES)
		await _wait(0.2)
	while _page().visible:
		await _press(JOY_BUTTON_B)
	main.wardrobe.picked = ClothesMenu.ROWS.find_custom(func(r): return r[0] == row)
	main.wardrobe._paint()
	await _press(JOY_BUTTON_A)


func _game() -> void:
	await _until(func(): return main.streamer.pending_count() == 0, 30.0)
	carry.list.clear()
	carry.tell()
	var care := player.care
	var o: Dictionary = player.body.outfit
	var shirt: String = o.top
	var jeans: String = o.bottom
	# They tear when the body is hurt.
	for _k in 12:
		player.health.hurt("thigh_l", 3.0, "cut", "test")
	_check("cuts leave holes in what is worn there", care.holes(jeans) >= 2, care.say(jeans))
	await _wait(0.6)
	_check("the cut bleeds into the jeans", float(care.peek(jeans).blood) > 0.0, "%.3f" % float(care.peek(jeans).blood))
	_check("the holes are drawn", player.body._own != null and int(player.body._own.get_shader_parameter("rip_count")) >= 1 and int(player.axe.arms._own.get_shader_parameter("rip_count")) >= 1)
	_check("no needle: the wound can't be stitched", not player.health.needle)
	player.health.begin()
	await _open("bottom")
	var page := _page()
	_check("A on the Clothes page opens the piece", page.visible and page.id == jeans and main.wardrobe.is_open(), page._state.text)
	page.picked = page._rows.find_custom(func(r): return r.text == "Left thigh")
	await _press(JOY_BUTTON_A)
	_check("a part shows what can be sewn", page.part == "thigh_l" and page._rows[0].note == "needs a needle", str(page._rows.map(func(r): return "%s: %s" % [r.text, r.note])))
	_give("needle")
	var spool := _give("thread")
	page.paint()
	var much := care.holes(jeans)
	await _do("Sew the hole")
	_check("sewing it shut", care.holes(jeans) == 0 and Sewing.left(spool) < 100.0 and player.skills.points.sewing > 0.0, "%d holes, thread %.1f %%, %.0f points" % [much, Sewing.left(spool), player.skills.points.sewing])
	_check("no leather, no patch", String(await _do("Sew leather")).contains("none") and not care.peek(jeans).patch.has("thigh_l"))
	_give("leather_strip")
	_give("wool_cloth")
	page.paint()
	var before := [ClothesGuard.stops(o, "thigh_l", true, care), ClothesGuard.insulation(o, "thigh_l", care)]
	await _do("Sew leather")
	await _do("Line it with wool")
	var after := [ClothesGuard.stops(o, "thigh_l", true, care), ClothesGuard.insulation(o, "thigh_l", care)]
	_check("leather outside keeps out more, wool inside keeps warm", after[0] > before[0] + 0.05 and after[1] > before[1] + 0.2 and carry.count("leather_strip") == 0 and carry.count("wool_cloth") == 0, "%s -> %s" % [before, after])
	await _do("Take off the leather")
	_check("the patch comes off again and is in the hands", carry.count("leather_strip") == 1 and not care.peek(jeans).patch.has("thigh_l"))
	await _press(JOY_BUTTON_B)
	_check("B goes back to the piece", page.visible and page.part == "")

	# Washing.
	care.of(jeans).dirt = 0.9
	care.of(jeans).blood = 0.8
	page.paint()
	var dry := String(await _do("Wash it by hand"))
	_check("no water, no washing", dry.contains("needs") and float(care.peek(jeans).dirt) > 0.89, dry)
	var jug := _give("water_gallon")
	page.paint()
	await _do("Wash it by hand")
	_check("by hand without soap", absf(float(care.peek(jeans).dirt) - ClothesCare.NO_SOAP_DIRT) < 0.01 and float(Items.liquid(jug).oz) < 100.0, "%s, %.0f oz left" % [care.say(jeans), Items.liquid(jug).oz])
	jug.oz = 128.0
	var bar := _give("soap_bar")
	page.paint()
	await _do("Wash it by hand")
	_check("and with soap", float(care.peek(jeans).dirt) < 0.01 and float(care.peek(jeans).blood) == 0.0 and Sewing.left(bar) < 100.0, "%s, soap %.0f %%" % [care.say(jeans), Sewing.left(bar)])

	# In a machine, with power from a generator.
	var foot := player.global_position
	var at := func(x: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, foot + Vector3(x, 0.0, z))
	for r: Array in [["washer_front", 0.6, -1.5], ["dryer", -0.6, -1.5]]:
		stash.laid.put(_piece(r[0]), at.call(r[1], r[2]))
	var gen: Dictionary = stash.laid.put(_piece("gen_small"), at.call(4.0, 0.0))
	await _wait(0.5)
	care.of(shirt).dirt = 0.9
	care.of(jeans).dirt = 0.9
	page.paint()
	var none := String(await _do("Wash all you wear in the machine"))
	_check("the machine needs power", none.contains("no power"), none)
	var g := stash.hearths.of({"piece": {"laid": gen}})
	g.s.gas = 1.0
	stash.hearths.start(g)
	page.paint()
	none = String(await _do("Wash all you wear in the machine"))
	_check("and water", none.contains("needs 2 gal"), none)
	_give("water_gallon")
	jug.oz = 128.0
	page.paint()
	await _do("Wash all you wear in the machine")
	_check("everything at once", float(care.peek(shirt).dirt) < 0.01 and float(care.peek(jeans).dirt) < 0.01 and life.mender.water() < 1.0, "%s | %s" % [care.say(shirt), care.say(jeans)])
	await _do("Dry all you wear")
	_check("the dryer dries", care.say(shirt) == "" and float(care.peek(jeans).wet) == 0.0, care.say(shirt))
	care.of(jeans).dirt = 0.9
	page.paint()
	page.picked = page._rows.find_custom(func(r): return String(r.text).begins_with("Wash it by hand"))
	jug.oz = 128.0
	page.paint()
	await _press(JOY_BUTTON_A)
	await _wait(0.5)
	var busy := not life.mender.doing.is_empty()
	await _press(JOY_BUTTON_B)
	_check("B stops the work and nothing more", busy and life.mender.doing.is_empty() and page.visible)
	await _press(JOY_BUTTON_START)
	await _wait(0.2)
	_check("START closes it all", not life.screen.is_open() and not page.visible and player.process_mode == Node.PROCESS_MODE_INHERIT)

	# Cutting up a shirt out of a closet.
	var old := _give("hung_shirt")
	life.screen.open(CharacterScreen.THINGS)
	await _wait(0.2)
	var lists: LootLists = life.screen.things_page.lists
	lists._pick(old)
	_check("the lists say what the button does", lists.hint(true).contains("Cut it up") and lists.about().contains("cotton"), lists.about())
	var said := []
	lists.refused.connect(func(why: String): said.append(why))
	lists.wear()
	_check("without a blade it stays whole", said.size() == 1 and carry.count("hung_shirt") == 1, str(said))
	_give("scissors")
	lists.paint()
	lists._pick(old)
	lists.wear()
	await _until(func(): return life.mender.doing.is_empty(), 20.0)
	_check("scissors make cloth of it", carry.count("hung_shirt") == 0 and carry.count("rag") == 2)
	life.screen.close()
	await _wait(0.2)

	# Stitches.
	player.health.hurt("forearm_r", 0.0, "cut", "test")
	life.screen.open(CharacterScreen.HEALTH)
	await _wait(0.3)
	var hp: HealthPage = life.screen.health_page
	hp.choose()
	hp.choice = hp._choices.find_custom(func(t): return t[0] == "stitch")
	var thread := Sewing.left(spool)
	hp.choose()
	await _until(func(): return hp.doing.is_empty(), 20.0)
	_check("a laceration stitched with needle and thread", player.health.parts.forearm_r.wounds[0].stitched and Sewing.left(spool) < thread, "%.1f -> %.1f %%" % [thread, Sewing.left(spool)])
	player.health.parts.forearm_r.wounds[0].stitched = false
	_give("suture_kit")
	hp.choosing = "forearm_r"
	hp.paint()
	hp.choice = hp._choices.find_custom(func(t): return t[0] == "stitch")
	hp.choose()
	await _until(func(): return hp.doing.is_empty(), 20.0)
	_check("a suture pack is used first", carry.count("suture_kit") == 0 and player.health.parts.forearm_r.wounds[0].stitched)
	life.screen.close()
	await _wait(0.2)

	# Kept with the rest, also what they wear.
	care.hole(shirt, "chest")
	var torn := care.holes(shirt)
	var was := life.file
	life.file = "user://sew_test.json"
	life.save()
	care.begin()
	var other: Dictionary = o.duplicate()
	other.erase("top")
	player.wear(other)
	life.restore()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(life.file))
	life.file = was
	_check("clothes and their holes are on the disk", player.body.outfit.get("top", "") == shirt and care.holes(shirt) == torn, care.say(shirt))
	player.health.begin()

	# A lake.
	var world: WorldStreamer = main.streamer
	var found := Vector2.INF
	var here := world.to_world(player.global_position)
	for r in range(1, 160):
		for k in 24:
			var p := here + Vector2.from_angle(TAU * k / 24.0) * r * 8.0
			if found == Vector2.INF and not world.water_at(p).is_empty():
				found = p
	if found == Vector2.INF:
		print("SEW      no lake near here: run it with --at")
		return
	player.global_position = world.to_scene(found, float(world.water_at(found)[0]) - 0.3)
	_check("a lake to wash in", life.mender.water_here(), str(found))
	var there: Array = life.mender.washes(shirt)
	_check("no jug needed there", String(there[0].text).contains("in the water here"), str(there.map(func(w): return "%s %s %s" % [w.text, w.note, w.why])))
	care.of(jeans).dirt = 1.0
	care.pass_time(o, 90.0, 1.0, true)
	_check("swimming rinses them", absf(float(care.peek(jeans).dirt) - ClothesCare.RINSED_DIRT) < 0.01 and float(care.peek(jeans).wet) == 1.0)


func _piece(id: String) -> Dictionary:
	var d := FurnitureCatalog.design(id)
	var rng := RandomNumberGenerator.new()
	return {"id": id, "f": stash._name(), "inside": 0.0, "made": {"d": id, "s": Vector3(d.w[0], d.h[0], d.d[0]), "l": FurnitureTest._look(rng, d, "farmhouse"), "r": 3}}


func _until(so: Callable, seconds: float) -> void:
	var t := 0.0
	while not so.call() and t < seconds:
		await _wait(0.05)
		t += 0.05


# ------------------------------------------------------------------ pictures

func _save(path: String, name_: String) -> void:
	RenderingServer.render_loop_enabled = false
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	for _k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	path = path.replace(".png", "_%s.png" % name_)
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", path)
	RenderingServer.render_loop_enabled = false


func _views(path: String, only: String) -> void:
	main.hud.visible = false
	life.hud.visible = false
	main.prompt.modulate.a = 0.0
	if main.atv != null:
		main.atv.visible = false
	# (Quitting while the land still loads can hang.)
	await _until(func(): return main.streamer.pending_count() == 0, 30.0)
	if only in ["", "sheet"]:
		var food := FoodTest.new()
		add_child(food)
		food.main = main
		food.player = player
		for name_: String in SHEET:
			var row: Array = SHEET[name_]
			var cam := food._table([range(row.size()).map(func(k): return Items.make(row[k], {"v": k + 2}))], 0.03)
			for g: MeshInstance3D in cam.get_parent().find_children("*", "MeshInstance3D", false, false):
				if g.mesh is ArrayMesh and g.mesh.get_aabb().size.y < 0.06 and row[0] != "thread" or g.mesh is ArrayMesh and g.mesh.get_aabb().size.y < 0.02:
					g.basis = Basis(Vector3.RIGHT, 0.9)
					g.position += Vector3(0, g.mesh.get_aabb().size.z * 0.40, 0)
			await _save(path, name_)
			cam.get_parent().queue_free()
	var care := player.care
	var o: Dictionary = player.body.outfit
	if only in ["", "body"]:
		player.set_third_person(true)
		player.rotation.y += PI
		main.wardrobe.open()
		main.wardrobe._menu.modulate.a = 0.0
		await _wait(0.5)
		await _save(path, "clean")
		for id: String in ClothesCare.worn(o):
			care.of(id).dirt = 0.45
		await _wait(0.4)
		await _save(path, "dirty")
		for id: String in ClothesCare.worn(o):
			care.of(id).dirt = 1.0
			care.of(id).blood = 0.6
		await _wait(0.4)
		await _save(path, "filthy")
		care.begin()
		for p: Array in [[o.top, "chest", 1], [o.top, "belly", 2], [o.top, "upper_arm_l", 1], [o.top, "forearm_r", 3], [o.bottom, "thigh_l", 2], [o.bottom, "lower_leg_r", 3], [o.bottom, "thigh_r", 1]]:
			for _k in p[2]:
				care.hole(p[0], p[1])
		await _wait(0.4)
		await _save(path, "holes")
		care.sew_on(o.top, "chest", "rag", 2)
		care.sew_on(o.top, "belly", "denim_strip", 2)
		care.sew_on(o.top, "forearm_r", "leather_strip", 2)
		care.sew_on(o.top, "upper_arm_l", "wool_cloth", 2)
		care.sew_on(o.bottom, "thigh_l", "leather_strip", 2)
		care.sew_on(o.bottom, "lower_leg_r", "wool_cloth", 2)
		await _wait(0.4)
		await _save(path, "patched")
		main.wardrobe._menu.modulate.a = 1.0
		main.wardrobe.close()
		care.begin()
		player.set_third_person(false)
	if only in ["", "arms"]:
		for id: String in ClothesCare.worn(o):
			care.of(id).dirt = 0.6
			care.of(id).blood = 0.35
		care.hole(o.top, "forearm_l")
		care.hole(o.top, "forearm_r")
		care.sew_on(o.top, "forearm_r", "leather_strip", 2)
		await _wait(1.0)
		await _save(path, "arms")
		care.begin()
	if only in ["", "menu"]:
		for id: String in ["needle", "scissors", "leather_strip", "rag", "rag", "water_gallon", "soap_bar"]:
			_give(id)
		_give("thread", {"cond": 65.0})
		var kit := _give("sewing_kit", {"v": 3})
		kit["holds"] = [Items.make("needle"), Items.make("thread", {"cond": 40.0, "v": 1}), Items.make("scissors")]
		care.of(o.top).dirt = 0.5
		care.of(o.top).blood = 0.3
		care.hole(o.top, "belly")
		care.hole(o.top, "forearm_r")
		care.hole(o.top, "forearm_r")
		care.sew_on(o.top, "chest", "denim_strip", 3)
		care.sew_on(o.top, "chest", "wool_cloth", 3, true)
		care.of(o.feet).dirt = 0.8
		care.hole(o.bottom, "thigh_l")
		player.skills.gain("sewing", 260.0)
		player.health.hurt("forearm_l", 0.0, "cut", "a zombie")
		life.screen.open(CharacterScreen.CLOTHES)
		await _wait(0.5)
		await _save(path, "clothes_page")
		await _open("top")
		await _save(path, "care_page")
		_page()._look_into("forearm_r")
		_page().paint()
		await _save(path, "care_part")
		life.screen.turn_to(CharacterScreen.SKILLS)
		life.screen.skills_page.picked = Skills.LIST.keys().find("sewing")
		life.screen.skills_page.paint()
		await _save(path, "skills")
		life.screen.turn_to(CharacterScreen.HEALTH)
		life.screen.health_page.choosing = "forearm_l"
		life.screen.health_page.paint()
		await _save(path, "stitch")
		life.screen.turn_to(CharacterScreen.THINGS)
		life.screen.things_page.lists._pick(kit)
		await _save(path, "kit")
