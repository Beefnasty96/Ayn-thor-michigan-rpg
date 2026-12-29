class_name StarsTest
extends Node
## Automated checks of the stars that every item has (Stars):
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --stars=rules    every item has them, better ones are rarer, work better, last longer
##   ... --stars=1                     in the game: containers and loose things of a house, stacks, saving, tools that wear out and break
##   ... --stars=views --shot=out.png  pictures: the lists, what is looked at, guns, clothes; --only=lists, guns, things, prompt or clothes

var main: Node
var player: Player
var carry: Carry
var stash: Stash
var items: ItemTest
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("STARS %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	carry = main.carry
	stash = main.searcher.stash
	items = ItemTest.new()
	add_child(items)
	items.main = main
	items.world = main.streamer
	items.player = player
	items.carry = carry
	items.stash = stash
	items.searcher = main.searcher
	items.placer = main.placer
	if args.stars == "rules":
		_all_have()
		_rare()
		_work()
		_last()
		_guns()
		_other_things()
	else:
		await items._until(func(): return main.streamer.pending_count() == 0, 60.0)
		await get_tree().create_timer(1.0).timeout
		var it := await items._go_in(args.get("in", "house"))
		if it.is_empty():
			_check("a house to go into", false)
		elif args.stars == "views":
			await _views(it, args.get("path", "stars.png"), args.get("only", ""))
		else:
			await _in_the_game(it)
	RenderingServer.render_loop_enabled = true
	print("STARS %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


static func _every_id() -> Array:
	return Items.ALL.keys() + ItemKinds.ALL.keys() + Gear.ALL.keys() + Medicine.ALL.keys() + Foods.MORE.keys() + Guns.ALL.keys() + Guns.PARTS.keys() + Guns.MAGS.keys() + Guns.LOADS.keys()


func _one(id: String, q: int, more := {}) -> Dictionary:
	return Items.make(id, more.merged({"q": q}))


# ------------------------------------------------------------------ rules

func _all_have() -> void:
	var ids := _every_id()
	var list := []
	for id: String in ids:
		list.append(Items.make(id))
	Stars.give(list, "test")
	_check("every kind of item gets stars", list.all(func(it): return it.has("q") and int(it.q) in [0, 1, 2]), "%d kinds" % list.size())
	var again := []
	for id: String in ids:
		again.append(Items.make(id))
	Stars.give(again, "test")
	_check("the same place gives the same stars", range(list.size()).all(func(k): return list[k].q == again[k].q))
	var dumb := []
	for it: Dictionary in list:
		if not Stars.about(it).begins_with(Stars.SIGNS[it.q]) or Stars.wears(it.id) and Stars.does_what(it) == "":
			dumb.append(it.id)
	_check("each says what it is", dumb.is_empty(), str(dumb))
	_check("what has none is mid grade", Stars.of({"id": "mug"}) == Stars.MID and Stars.sign({"id": "mug"}) == "★★☆")
	var kit := Items.make("med_kit")
	kit["holds"] = [Items.make("bandage"), Items.make("splint")]
	Stars.give([kit], "kit")
	_check("what is in a bag has some, too", kit.holds.all(func(it): return it.has("q")))
	var font: Font = ThemeDB.fallback_font
	_check("the letters for them are there", font.has_char(0x2605) and font.has_char(0x2606), "%.1f wide" % font.get_string_size("★☆", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x)


func _count(luck: float) -> Array:
	var n := [0, 0, 0]
	for k in 20000:
		n[Stars.at("%d_%d_%d/%d/mug" % [k % 37, k % 91, k, k % 5], luck)] += 1
	return n.map(func(x): return x / 200.0)


func _rare() -> void:
	var n := _count(0.0)
	_check("quality is rare, cheap is common", n[2] > 10.0 and n[2] < 14.0 and n[1] > 30.0 and n[1] < 36.0 and n[0] > n[1], "%.1f %% cheap, %.1f %% mid grade, %.1f %% quality" % n)
	var army := _count(0.7)
	var gas := _count(-0.35)
	_check("the army has more of it, a gas station less", army[2] > n[2] * 1.6 and gas[2] < n[2] and army[2] < army[1] + army[0], "%.1f %%, %.1f %%" % [army[2], gas[2]])


## Better ones do more: the same measure of a cheap, a mid grade and a quality one, which has to go up (or down).
func _steps(what: String, values: Array, up := true) -> void:
	_check(what, (values[0] < values[1] and values[1] < values[2]) if up else (values[0] > values[1] and values[1] > values[2]), "%s, %s, %s" % values.map(func(v): return String.num(v, 3)))


func _of_each(id: String, f: Callable, more := {}) -> Array:
	return [0, 1, 2].map(func(q): return f.call(_one(id, q, more.duplicate(true))))


func _work() -> void:
	_steps("tools", _of_each("fire_axe", Stars.good))
	_steps("a backpack holds more", _of_each("backpack", Items.cap_of))
	_steps("... and carries better", _of_each("backpack", Items.less_of))
	_steps("food keeps longer", _of_each("apple", Foods.keeps))
	_steps("... and has more in it", _of_each("apple", Foods.calories))
	_steps("an open can, too", _of_each("canned_soup", Foods.keeps, {"open": 0.0}))
	_steps("a box of bandages", _of_each("bandage_box", func(it): return float(Medicine.uses(it))))
	_steps("a bandage stays clean longer", _of_each("bandage", func(it): return Medicine.supplies("bandage", [it]).cloth))
	_steps("tweezers", _of_each("tweezers", func(it): return Medicine.supplies("pull", [it]).slow), false)
	_steps("a lamp is brighter", _of_each("led_lantern", func(it): return Gear.light(it)[1], {"shines": 0.0}))
	_steps("one sleeps better", _of_each("winter_bag", func(it): return Gear.comfort(FurnitureCatalog.design("cg_foam_pad"), ["winter_bag"], {"winter_bag": it})))
	_steps("a bed", _of_each("mug", func(it): return Gear.comfort(FurnitureCatalog.design("mattress"), [], {"bed": it})))
	_steps("a generator takes less gas", [0, 1, 2].map(func(q): return Hearths.thirst({"id": "gen_small", "q": q, "load": 1000.0})), false)
	_steps("seams", _of_each("thread", func(it): return Sewing.seams([it])))
	_steps("a fire burns longer", _of_each("firewood", func(it): return Hearths.campfire(it).heat.wood))
	var heats := [0, 1, 2].map(func(q):
		var pot := _one("saucepan", q)
		Items.pour_in(pot, "water", 24.0)
		Hearths._heat(pot, 1500.0, 20.0, 1.0)
		return Cooking.temp(pot))
	_steps("water gets hot sooner in a better pot", heats)
	# Clothes: the same shirt would be no other, so all of them together.
	Wardrobe.catalog()
	var n := [0, 0, 0]
	for id: String in Wardrobe.items:
		n[ClothesCare.q(id)] += 1
	_check("clothes have stars, too", n[2] > 0 and n[2] < n[1] and n[1] < n[0], str(n))
	var vests := [0, 1, 2].map(func(q):
		carry.list = [_one("tactical_vest", q)]
		carry.put_on(carry.list[0])
		return carry.armor("chest"))
	_steps("a vest stops more", vests)
	carry.begin()


func _last() -> void:
	Stars.still = false
	var ids := _every_id().filter(Stars.wears)
	var wrong := []
	for id: String in ids:
		var left := [0, 1, 2].map(func(q):
			var it := _one(id, q)
			Stars.use(it, Stars.lasts(id) * 0.5)
			return Stars.cond(it))
		if not (left[0] < left[1] and left[1] < left[2]):
			wrong.append(id)
	_check("better things last longer", wrong.is_empty() and ids.size() > 80, "%d kinds wear out%s" % [ids.size(), "" if wrong.is_empty() else ", not " + str(wrong)])
	var axe := _one("fire_axe", 1)
	var new := Stars.good(axe)
	axe["cond"] = 60.0
	var used := Stars.good(axe)
	axe["cond"] = 0.0
	_check("a worn tool works worse, but it works", used == new and Stars.good(axe) == Stars.SPENT, "%.2f, %.2f, %.2f" % [new, used, Stars.good(axe)])
	var uses := [0, 1, 2].map(func(q):
		carry.list = [_one("can_opener", q)]
		var n := 0
		while carry.has("can_opener") and n < 1000:
			carry.wear_tool(carry.list[0])
			n += 1
		return float(n))
	_steps("a can opener breaks some day", uses)
	Stars.still = true
	var it := _one("can_opener", 1)
	Stars.use(it, 1000.0)
	_check("in tests of other things nothing wears", not it.has("cond"))
	carry.begin()


func _guns() -> void:
	var gun := func(q: int) -> Dictionary: return Guns.fresh("m4a1").merged({"q": q})
	_steps("a gun shoots tighter", [0, 1, 2].map(func(q): return Guns.moa(gun.call(q), "ammo_rifle")), false)
	_steps("... kicks less", [0, 1, 2].map(func(q): return Guns.kick(gun.call(q), "ammo_rifle")), false)
	_steps("... jams less", [0, 1, 2].map(func(q): return Guns.jam_chance(gun.call(q)) * 1000.0), false)
	_steps("rounds that don't go off", [0, 1, 2].map(func(q): return Guns.dud_chance({"cq": q}) * 1000.0), false)
	var worn: Dictionary = gun.call(1)
	var fine := Guns.jam_chance(worn)
	worn["cond"] = 0.0
	_check("a worn out gun jams often", Guns.jam_chance(worn) > fine * 6.0, "%.1f %%, %.1f %%" % [fine * 100.0, Guns.jam_chance(worn) * 100.0])
	var mag := {"id": "mag_1911", "in": []}
	Guns.push(mag, "ammo_45", 2)
	Guns.push(mag, "ammo_45", 1, Stars.QUALITY)
	Guns.push(mag, "ammo_45", 1, Stars.QUALITY)
	var pistol := {"id": "pistol", "mag": mag, "chamber": ""}
	Guns.feed(pistol)
	var first := int(pistol.get("cq", 1))
	Guns.feed(pistol)
	Guns.feed(pistol)
	_check("a magazine knows which rounds are good", first == 2 and not pistol.has("cq") and Guns.left(mag) == 1, str(mag))
	var m4: Dictionary = gun.call(0)
	var sights: Array = Guns.PARTS.keys().filter(func(id): return Guns.PARTS[id].slot == "sights" and Guns.fits(id, m4) and Guns.why_not(m4, id) == "" and id != Guns.part(m4, "sights"))
	var before := Guns.moa(m4, "ammo_rifle") / Guns.factor(m4, "spread")
	Guns.put_part(m4, sights[0], Stars.QUALITY)
	var after := Guns.moa(m4, "ammo_rifle") / Guns.factor(m4, "spread")
	var off := Guns.take_part(m4, "sights")
	_check("a part keeps its stars, on the gun and off it", after < before and Guns.came_off[off[0]] == Stars.QUALITY, "%.2f, %.2f" % [before, after])


func _other_things() -> void:
	# Stacks.
	var list := []
	for q: int in [0, 2, 0, 1, 2]:
		Items.add(list, _one("duct_tape", q, {"n": 2}))
	_check("only equals lie together", list.size() == 3 and Items.count(list, "duct_tape") == 10, str(list))
	Items.use(list, "duct_tape", 5)
	_check("the best goes first", Items.count(list, "duct_tape") == 5 and not list.any(func(it): return it.q == 2) and list.any(func(it): return it.q == 1 and it.n == 1), str(list))
	_check("not more than there is", not Items.use(list, "duct_tape", 6) and Items.count(list, "duct_tape") == 5)
	carry.list = [_one("rag", 0, {"n": 1}), _one("backpack", 1, {"holds": [_one("rag", 2, {"n": 1})]})]
	_check("also out of a bag", carry.use_best("rag") == 2 and carry.count("rag") == 1 and carry.use_best("rag") == 0 and carry.use_best("rag") == -1)
	# A tent set up and packed again.
	var tent := _one("dome_tent", 2, {"cond": 61.0})
	var back := Gear.packed(Gear.set_up(tent, "x"))
	_check("a tent stays what it is", back.q == 2 and back.cond == 61.0, str(back))
	# A splint on a leg and off again, and saving.
	var b := BodyHealth.new()
	b.begin()
	b.hurt("lower_leg_r", 0.0, "fracture")
	b.treat("lower_leg_r", "splint", Medicine.WORKS[2])
	var kept := BodyHealth.new()
	kept.restore(JSON.parse_string(JSON.stringify(b.save())))
	kept.treat("lower_leg_r", "unsplint")
	_check("a splint comes back as it was", kept.came_off == Stars.QUALITY)
	var care := ClothesCare.new()
	var shirt: String = Wardrobe.items.keys()[0]
	care.sew_on(shirt, "chest", "rag", 10, false, 1.15, 2)
	var again := ClothesCare.new()
	again.restore(JSON.parse_string(JSON.stringify(care.save())))
	_check("a patch, too", again.peek(shirt).patch.get("chest", []) == ["rag", 1.15, 2], str(again.peek(shirt).patch))
	carry.begin()


# ------------------------------------------------------------------ in the game

func _in_the_game(it: Dictionary) -> void:
	var boxes: Array = it.containers
	var n := 0
	var without := 0
	var all := [0, 0, 0]
	var makes := [0, 0, 0]                # how many kinds in each place
	for c: Dictionary in boxes:
		for one: Dictionary in Items.all_in(stash.of(c)):
			n += 1
			without += int(not one.has("q") and one.id != "car_key")
			all[Stars.of(one)] += 1
		var kinds := {}
		for one: Dictionary in stash.of(c):
			if not kinds.has(one.id):
				kinds[one.id] = true
				makes[Stars.of(one)] += 1
	_check("all that is in the furniture has stars", n > 0 and without == 0, "%d things, %s; of one make: %s" % [n, all, makes])
	var loose := items._things(it)
	var bare := 0
	var differs := 0
	for t: Dictionary in loose:
		var seen := stash.seen(t, it.key)
		bare += int(not seen.has("q"))
		differs += int(seen.get("q") != stash.seen(t, it.key).get("q"))
	_check("... and all that stands about", loose.size() > 3 and bare == 0 and differs == 0, "%d things" % loose.size())
	var t: Dictionary = loose[0]
	var q: int = stash.seen(t, it.key).q
	_check("taken, it is what it looked like", stash.take_thing(t, it.key).q == q)
	# The lists show them.
	carry.list.append_array([_one("mug", 0), _one("mug", 0), _one("mug", 2)])
	carry.tell()
	main.survivor.screen.open(CharacterScreen.THINGS)
	await get_tree().create_timer(0.3).timeout
	var lists: LootLists = main.survivor.screen.things_page.lists
	var rows: Array = lists._groups[1].filter(func(g): return g.title == Items.title({"id": "mug"}))
	_check("equal ones are one line, others another", rows.size() == 2, str(lists._groups[1].map(func(g): return [g.title, g.get("q"), g.note])))
	if rows.is_empty():
		return
	lists.side = 1
	lists.at[1] = lists._groups[1].find(rows[-1])
	lists.paint()
	_check("they say how good it is", lists.about().begins_with("★"), lists.about())
	main.survivor.screen.close()
	await get_tree().create_timer(0.3).timeout
	# Shooting until it jams, and clearing that.
	player.set_flying(false)
	var g: Dictionary = carry.guns()[0]
	g["q"] = 0
	g["cond"] = 3.0
	player.take(player.gun)
	await get_tree().create_timer(1.2).timeout
	var shots := 0
	var stuck := false
	for _k in 400:
		if player.gun.rounds < 2:
			g.mag["in"] = [["ammo_45", 7]]
		if player.gun.shoot():
			shots += 1
		stuck = not player.gun.chamber and player.gun.rounds > 0
		if stuck:
			break
		await get_tree().create_timer(0.3).timeout
	_check("a cheap, worn gun jams", stuck, "after %d shots, %.1f %% left of it" % [shots, float(g.cond)])
	player.gun.reload()
	await get_tree().create_timer(3.5).timeout
	_check("reloading clears it", player.gun.chamber)
	Stars.still = true


func _press(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1).timeout


# ------------------------------------------------------------------ pictures

func _save(path: String, name_: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var to := path.get_basename() + "_" + name_ + ".png"
	get_viewport().get_texture().get_image().save_png(to)
	print("STARS saved ", to)


func _views(it: Dictionary, path: String, only: String) -> void:
	main.hud.visible = true
	carry.list.append_array([_one("backpack", 2, {"cond": 91.0}), _one("canned_soup", 0), _one("canned_soup", 0), _one("canned_soup", 2), _one("hunting_knife", 2, {"cond": 77.0}), _one("can_opener", 0, {"cond": 12.0}),
		_one("bandage", 1, {"n": 3}), _one("duct_tape", 0, {"n": 2}), _one("led_lantern", 1, {"cond": 66.0})])
	for one: Dictionary in carry.list:
		if one.id == "fire_axe":
			one.merge({"q": 2, "cond": 83.0}, true)
		elif one.id == "backpack":
			carry.put_on(one)
	carry.tell()
	if only in ["", "lists"]:
		var best: Dictionary = {}
		for c: Dictionary in it.containers:
			if best.is_empty() or stash.of(c).size() > stash.of(best).size():
				best = c
		main.searcher.open(best)
		var lists: LootLists = main.searcher.lists
		lists.side = 1
		lists.at[1] = maxi(lists._groups[1].find_custom(func(g): return g.title == "Hunting knife"), 0)
		lists.paint()
		main.searcher._tell()
		await get_tree().create_timer(0.4).timeout
		await _save(path, "lists")
		lists.at[1] = maxi(lists._groups[1].find_custom(func(g): return g.title == "Canned soup" and g.q == 2), 0)
		lists.paint()
		main.searcher._tell()
		await get_tree().create_timer(0.2).timeout
		await _save(path, "food")
		main.searcher.close()
	if only in ["", "guns"]:
		carry.list.push_front(Guns.found("m4a1", 5).merged({"q": 2, "cond": 88.0}, true))
		carry.tell()
		main.survivor.screen.open(CharacterScreen.GUNS)
		await get_tree().create_timer(0.4).timeout
		await _save(path, "guns")
		main.survivor.screen.close()
		await get_tree().create_timer(0.3).timeout
	if only in ["", "things"]:
		main.survivor.screen.open(CharacterScreen.THINGS)
		var page: LootLists = main.survivor.screen.things_page.lists
		page.side = 1
		page.at[1] = maxi(page._groups[1].find_custom(func(g): return g.title == "Can opener"), 0)
		page.paint()
		await get_tree().create_timer(0.4).timeout
		await _save(path, "things")
		main.survivor.screen.close()
		await get_tree().create_timer(0.3).timeout
	if only in ["", "prompt"]:
		var spots := HomeTest._walk(it, player, 0.25, items.world.door_of(it.k, it.bi), InteriorBuilder._ring(items.world._loaded[it.k].data.vec.buildings[it.bi]))
		for t: Dictionary in items._things(it):
			var at: Transform3D = it.node.global_transform * t.at
			var e := items._place_for(it, at, t.box, spots, func(r): return r.has("thing") and is_same(r.thing, t))
			if e.is_empty():
				continue
			await items._stand(e[0])
			await items._look(e[1])
			main.searcher._timer = 0.0
			await get_tree().create_timer(0.4).timeout
			main.prompt.modulate.a = 1.0
			await _save(path, "prompt")
			break
	if only in ["", "clothes"]:
		player.set_flying(false)
		await get_tree().create_timer(0.5).timeout
		main.wardrobe.open()
		await get_tree().create_timer(0.6).timeout
		await _save(path, "clothes")
