class_name MoodTest
extends FoodTest
## Automated checks of boredom, sadness and everything to read:
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --mood=rules     how moods change, all titles, what is where
##   ... --mood=1 [--in=house]         in the game: books in a house, reading with the buttons, saving
##   ... --mood=library [--at=LON,LAT] a public library has books to take
##   ... --mood=maps                   writing on a map with the pad, the mouse, fingers and keys
##   ... --mood=sheet --shot=out.png   pictures of books and comics as they lie in the world
##   ... --mood=views --shot=out.png   pictures of reading, the list, a map and the health page (--only=map)


func _check(what: String, ok: bool, more := "") -> void:
	print("MOOD %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	var path: String = args.get("path", "mood.png")
	match args.mood:
		"rules":
			_time_passes()
			_titles()
			_reading_rules()
			_cheering()
			_places()
			_newspapers()
			_lessons()
			_maps_about()
			_marks()
		"maps":
			await _mapping()
		"sheet":
			await _book_sheet(path)
		_:
			var items := ItemTest.new()
			add_child(items)
			items.main = main
			items.world = main.streamer
			items.player = player
			await items._until(func(): return main.streamer.pending_count() == 0, 60.0)
			var it: Dictionary = await items._go_in(args.get("in", "library" if args.mood == "library" else "house"))
			if it.is_empty():
				_check("somewhere to go in", false)
			elif args.mood == "library":
				_shelves(it)
				if args.has("path"):
					await _library_views(it, path)
			elif args.mood == "views":
				await _mood_views(path, args.get("only", ""))
			else:
				_to_find(it)
				await _taking(items, it)
				await _reading()
				await _learning()
				await _mapping()
				await _feeling()
	print("MOOD %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


# ------------------------------------------------------------------ rules

static func _hours(m: Mood, hours: float, how: float, until := Callable()) -> float:
	for k in int(hours * 60.0):
		if until.is_valid() and until.call():
			return k / 60.0
		m.pass_time(60.0, how)
	return hours


func _time_passes() -> void:
	var m := Mood.new()
	_check("a new survivor is fine", m.bored() == 0 and m.sad() == 0 and m.keen() == 1.0 and m.spry() == 1.0 and m.might() == 1.0 and m.breath() == 1.0)
	var times := [_hours(m, 10.0, Mood.IDLE, func(): return m.bored() >= 1)]
	times.append(times[0] + _hours(m, 10.0, Mood.IDLE, func(): return m.bored() >= 4))
	var s := Mood.new()
	times.append(_hours(s, 10.0, Mood.IDLE, func(): return s.sad() >= 1))
	times.append(times[2] + _hours(s, 20.0, Mood.IDLE, func(): return s.sad() >= 4))
	_check("boredom comes within the hour, sadness later", times[0] > 0.2 and times[0] < 0.6 and times[1] < 2.0 and times[2] > times[0] and times[2] < 1.5 and times[3] > 2.0 and times[3] < 5.0,
		"idle: a little bored after %d min, to tears %d; a little sad %d, miserable %d" % times.map(func(t): return roundi(t * 60.0)))
	_check("what it does", m.keen() < 0.85 and s.spry() < 0.85 and s.might() < 1.0 and s.breath() < 0.9, "learning x%.2f, hands x%.2f, strength x%.2f, breath x%.2f" % [m.keen(), s.spry(), s.might(), s.breath()])
	var a := Mood.new()
	var b := Mood.new()
	_hours(a, 1.0, Mood.ACTIVE)
	_hours(b, 1.0, Mood.IDLE)
	_check("being on the move is less boring", a.boredom < b.boredom * 0.6 and a.sadness <= b.sadness, "%.0f and %.0f after an hour" % [a.boredom, b.boredom])
	var c := Mood.new()
	c.worse = 2.0
	_hours(c, 1.0, Mood.ACTIVE)
	_check("hunger and wounds make sad", c.sadness > a.sadness + 10.0, "%.0f and %.0f" % [c.sadness, a.sadness])
	a.endless = true
	_hours(a, 9.0, Mood.IDLE)
	_check("other tests are never bored", a.boredom < 30.0)
	var skills := Skills.new()
	var other := Skills.new()
	skills.keen = m.keen()
	skills.gain("cooking", 10.0)
	other.gain("cooking", 10.0)
	_check("the bored learn less", skills.points.cooking < other.points.cooking and skills.points.cooking > 5.0)


func _titles() -> void:
	Books.load_all()
	var ids := {}
	var names := {}
	var wrong := []
	var count := {}
	var fun := []
	var joy := []
	for b: Dictionary in Books.all:
		ids[b.id] = true
		names[Books.full_title(b)] = true
		count[b.f] = int(count.get(b.f, 0)) + 1
		var e := Books.effect(b.id)
		fun.append(e[0])
		joy.append(e[1])
		var im := Books.cover(b.id).get_image()
		if im == null or im.get_size() != (Vector2i(480, 720) if b.f == "newspaper" else Vector2i(320, 480)) or String(b.x).length() < 10 or not Books.GENRES.has(b.g) or Books.secs(b.id) < 30.0 or Books.secs(b.id) > 1300.0:
			wrong.append(b.id)
		var small := Books.small(b.id)
		if int(small[0]) < WeedSkins.BOOKS_0 or int(small[0]) >= WeedSkins.COUNT or not Rect2(0, 0, 1, 1).encloses(small[1]):
			wrong.append("small " + b.id)
	_check("hundreds of things to read", Books.all.size() >= 400 and ids.size() == Books.all.size() and names.size() == Books.all.size(), str(count))
	_check("each has a cover, a text and a length", wrong.is_empty(), str(wrong.slice(0, 5)))
	var both := {}
	for k in fun.size():
		both[[roundi(fun[k]), roundi(joy[k])]] = true
	_check("they do different things", both.size() > 200 and fun.max() > 35.0 and joy.max() > 20.0 and fun.min() < 0.0 and joy.min() < -8.0,
		"%d different, boredom %+d to %+d, sadness %+d to %+d" % [both.size(), roundi(-fun.max()), roundi(-fun.min()), roundi(-joy.max()), roundi(-joy.min())])


func _reading_rules() -> void:
	var id := "the_lighthouse_keepers_third_wife"
	var m := Mood.new()
	m.boredom = 90.0
	m.sadness = 90.0
	var e := m.effect(id)
	var over := false
	for k in 99:
		over = over or m.reads(id, 0.01)
	var there: float = m.at.get(id, 0.0)
	var again := Mood.new()
	again.restore(JSON.parse_string(JSON.stringify(m.save())))
	_check("a page is kept", not over and absf(there - 0.99) < 0.001 and absf(float(again.at.get(id, 0.0)) - 0.99) < 0.001 and absf(again.boredom - m.boredom) < 0.01)
	over = m.reads(id, 0.5)
	_check("a whole novel", over and absf(90.0 - m.boredom - e[0]) < 0.1 and absf(90.0 - m.sadness - e[1]) < 0.1 and not m.at.has(id), Books.say_effect(e))
	var second := m.effect(id)
	m.reads(id, 1.0)
	var third := m.effect(id)
	_check("the second time it is not the same", second[0] < e[0] * 0.5 and third[0] < second[0] and third[0] > 0.0, "%.0f, %.0f, %.0f" % [e[0], second[0], third[0]])
	var sad: Dictionary = Books.all.filter(func(b): return b.joy < -8)[0]
	var before := m.sadness
	m.reads(sad.id, 1.0)
	_check("a sad book makes sad", m.sadness > before + 5.0, sad.n)
	var secs := [Books.secs("captain_mitten_7"), Books.secs(id)]
	_check("a comic is short, a novel takes minutes", secs[0] < 120.0 and secs[1] > 240.0 and secs[1] < 600.0, "%d s and %d s" % secs)
	var it := Items.make("comic", {"book": "captain_mitten_7"})
	_check("what the list says", Items.title(it).begins_with("Captain Mitten #7") and Books.about(it).contains("Boredom -") and Items.note(it) == "comic", "%s: %s" % [Items.title(it), Books.about(it)])


func _cheering() -> void:
	var m := Mood.new()
	m.boredom = 80.0
	m.sadness = 80.0
	var steps := []
	for k in 4:
		var was := m.boredom
		m.cooked("spaghetti")
		steps.append(was - m.boredom)
	var was_ := m.boredom
	m.cooked("steak")
	_check("cooking cheers up, another dish more than the same again", steps[0] >= 8.0 and steps[3] < steps[0] * 0.5 and was_ - m.boredom > steps[3] * 1.8 and m.sadness < 75.0, str(steps))
	_hours(m, 4.5, Mood.BUSY)
	_check("hours later it does again", m._had.is_empty())
	var sad := m.sadness
	m.ate({"id": "steak", "cooked": 1.0}, 500.0, 0.0)
	var meal := sad - m.sadness
	sad = m.sadness
	m.ate({"id": "candy_bar"}, 230.0, 0.0)
	var sweet := sad - m.sadness
	sad = m.sadness
	m.ate({"id": "canned_beans"}, 200.0, 0.0)
	var cold := sad - m.sadness
	m.ate({"id": "tomato"}, 20.0, 1.0)
	_check("a hot meal and something sweet help, cold beans don't", meal > 4.0 and sweet > 2.0 and cold == 0.0 and m.sadness > sad, "%.1f, %.1f" % [meal, sweet])
	m.boredom = 60.0
	m.sadness = 60.0
	m.sleep(8.0 * 3600.0)
	_check("so does sleep", m.boredom < 45.0 and m.sadness < 55.0 and m.sadness > 30.0, "%.0f, %.0f" % [m.boredom, m.sadness])


## What stands in made up places.
func _places() -> void:
	var stash: Stash = main.searcher.stash
	var n := {}
	for what: Array in [["kitchen", "", "books", "low bookcase"], ["bedroom", "kid", "books", "kids' bookcase"], ["law", "", "books", "law bookcase"], ["living", "", "paperbacks", "tall bookcase"], ["waiting", "", "magazines", "waiting room table"]]:
		n[what[0]] = {}
		for k in 40:
			var c := {"key": "test%d/%s" % [k, what[0]], "name": what[3], "room": what[0], "whose": what[1], "lb": 200.0, "goods": [{"k": what[2], "n": 20}]}
			for it: Dictionary in stash.of(c):
				if Books.is_a(it) and not it.id in ["newspaper", "manual"]:
					var b := Books.of(it)
					for key: String in [b.g, b.f]:
						n[what[0]][key] = int(n[what[0]].get(key, 0)) + 1
	_check("cookbooks in kitchens, law at the lawyer's", int(n.kitchen.get("cookbook", 0)) > 200 and int(n.law.get("law", 0)) > 200 and int(n.living.get("law", 0)) < 40)
	_check("children have comics and picture books", int(n.bedroom.get("comic", 0)) > 200 and int(n.bedroom.get("picture_book", 0)) > 200)
	_check("magazines and comics where one waits", int(n.waiting.get("magazine", 0)) > 200 and int(n.waiting.get("comic", 0)) > 100, str(n.waiting))
	var c1 := {"key": "test1/living", "name": "tall bookcase", "room": "living", "lb": 200.0, "goods": [{"k": "paperbacks", "n": 20}]}
	var one := stash.of(c1).map(func(it): return Items.title(it))
	stash.contents.erase(c1.key)
	_check("the same in every game", one == stash.of(c1).map(func(it): return Items.title(it)) and one.size() >= 15, ", ".join(one.slice(0, 4)))
	stash.contents.clear()
	stash.full.clear()
	var pile := Books.open_pile(Items.make("few_books", {"v": 3}))
	_check("a few books are a few", pile.size() >= 4 and pile.size() <= 9 and Items.weight_of(pile) <= 6.4, ", ".join(pile.map(func(it): return Items.title(it))))
	var cars := 0
	for k in 1000:
		var trunk := []
		BookLoot.in_car("car%d" % k, trunk)
		cars += trunk.size()
	_check("now and then one in a car", cars > 80 and cars < 180, "%d of 1000" % cars)


## People read the paper of their own town.
func _newspapers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var near := []
	for at: Vector2 in [Books.place("%d_%d_b" % [int(main._lonlat_to_world(Vector2(-83.05, 42.33)).x / 1000.0), int(main._lonlat_to_world(Vector2(-83.05, 42.33)).y / 1000.0)]),
			Books.place("%d_%d_b" % [int(main._lonlat_to_world(Vector2(-87.4, 46.54)).x / 1000.0), int(main._lonlat_to_world(Vector2(-87.4, 46.54)).y / 1000.0)])]:
		var n := {}
		for k in 300:
			var b := Books.get_book(Books.pick("newspaper", rng, {"at": at}))
			n[b.town] = int(n.get(b.town, 0)) + 1
		near.append(n)
	_check("newspapers of the town they lie in", int(near[0].get("Detroit", 0)) > 150 and int(near[1].get("Marquette", 0)) > 150, str(near))
	var b_ := Books.all.filter(func(b): return b.f == "newspaper")
	_check("many issues, each with stories and an ad", b_.size() >= 60 and b_.all(func(b): return b.more.size() >= 2 and String(b.ad).length() > 5 and String(b.day) != ""), "%d" % b_.size())


func _lessons() -> void:
	var s := Skills.new()
	var m := Mood.new()
	var was := Books.mind
	Books.mind = m
	var of := {}
	for b: Dictionary in Books.all:
		if b.f == "manual":
			of[b.skill] = int(of.get(b.skill, 0)) + 1
	_check("books for every skill", Skills.LIST.keys().all(func(id): return int(of.get(id, 0)) >= 2), str(of))
	var ids := Books.all.filter(func(b): return b.f == "manual" and b.skill == "cooking")
	ids.sort_custom(func(a, b): return a.vol < b.vol)
	_check("the third volume is too hard at first", Books.too_hard(ids[2].id, s) != "" and Books.teaches(ids[0].id, s) and not Books.teaches(ids[2].id, s), Books.too_hard(ids[2].id, s))
	s.gain("cooking", 30.0)
	s.learn("cooking")
	_check("a level more, and as far into it as before", s.level("cooking") == 1 and absf(float(s._stand("cooking")[1]) / float(s._stand("cooking")[2]) - 30.0 / float(s.steps("cooking")[0])) < 0.05, str(s._stand("cooking")))
	m.read[ids[0].id] = 1
	_check("only once", not Books.teaches(ids[0].id, s))
	s.learn("cooking", 99.0)
	_check("ten is the most", s.level("cooking") == Skills.HIGHEST)
	Books.mind = was
	var rng := RandomNumberGenerator.new()
	var wrong := 0
	for k in 300:
		wrong += int(not Skills.LIST.has(Books.get_book(Books.pick("manual", rng)).skill))
	_check("none for a skill there is not", wrong == 0)
	# In a thousand made up homes.
	var n := {}
	for k in 1000:
		for w: Array in [["kitchen", "kitchen drawers"], ["kitchen", "base cabinet"], ["living", "coffee table"], ["living", "tall bookcase"], ["bedroom", "nightstand"], ["bedroom", "dresser"], ["office", "desk"], ["garage", "workbench"], ["cl_storage", "cardboard box"], ["bathroom", "vanity"]]:
			var list := []
			BookLoot.papers({"key": "740_%d_b%d/%s" % [220 + k % 9, k, w[1]], "name": w[1], "room": w[0], "whose": "", "lb": 100.0}, list)
			for it: Dictionary in list:
				n[it.id] = int(n.get(it.id, 0)) + 1
	_check("skill books are rare, maps and pens are not", n.manual > 15 and n.manual < 90 and n.road_map > 60 and n.pen > 300 and n.newspaper > 300, "in 1000 homes: %s" % n)


func _maps_about() -> void:
	var wrong := []
	for key: String in PaperMaps.all():
		var i: Dictionary = PaperMaps.all()[key]
		var im := PaperMaps.image(key)
		if im.get_width() != int(i.w) or im.get_height() != int(i.h):
			wrong.append(key)
		if PaperMaps.from_world(key, PaperMaps.to_world(key, Vector2(300, 200))).distance_to(Vector2(300, 200)) > 0.1:
			wrong.append(key + " place")
	_check("every map can be opened", wrong.is_empty() and PaperMaps.all().size() == 11, str(wrong))
	var tc: Vector2 = main._lonlat_to_world(Vector2(-85.62, 44.76)) / 1000.0
	var rng := RandomNumberGenerator.new()
	var n := {}
	for k in 400:
		var key := PaperMaps.pick(rng, tc)
		n[key] = int(n.get(key, 0)) + 1
	_check("maps of where one is", n.state > 130 and n.northwest > 140, str(n))
	var gloves := {}
	for k in 1000:
		var glove := []
		BookLoot.in_car("740_225_c%d" % k, [], glove)
		for it: Dictionary in glove:
			gloves[it.id] = int(gloves.get(it.id, 0)) + 1
	_check("in glove boxes", int(gloves.get("road_map", 0)) > 180 and int(gloves.get("road_map", 0)) < 300, str(gloves))


func _marks() -> void:
	_check("nothing to write with", PaperMaps.inks([Items.make("notepad")]).is_empty())
	var inks := PaperMaps.inks([Items.make("crayons"), Items.make("pen", {"v": 2}), Items.make("pen", {"v": 2}), Items.make("pencil")])
	_check("a box has all its crayons", inks.size() == 10 and inks[0] == ["pen", 2] and PaperMaps.say_ink(inks[0]) == "Red pen" and inks[1][0] == "pencil", "%d" % inks.size())
	_check("a pen has its color", Items.title(Items.make("pen", {"v": 2})) == "Red pen" and Items.title(Items.make("crayon", {"v": 5})) == "Purple crayon")
	var it := Items.make("road_map", {"map": "northwest"})
	it["marks"] = [["crayon", 0, PackedVector2Array([Vector2(3, 4), Vector2(60, 70)])], ["pen", 2, Vector2(100, 100), "x"], ["marker", 1, Vector2(9, 9), "=HOME"]]
	var f := FileAccess.open("user://marks_test.dat", FileAccess.WRITE)
	f.store_var([it])
	f.close()
	f = FileAccess.open("user://marks_test.dat", FileAccess.READ)
	var back: Dictionary = f.get_var()[0]
	f.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://marks_test.dat"))
	_check("marks are saved with the map", back == it and Items.note(back) == "3 marks" and Items.title(back).begins_with("Map: "), Items.title(back))
	_check("signs are near where they were put", PaperMaps.away(it.marks[1], Vector2(100, 100)) < 4.0 and PaperMaps.away(it.marks[1], Vector2(200, 100)) > 60.0 and PaperMaps.away(it.marks[2], Vector2(40, 9)) < 1.0)


# ------------------------------------------------------------------ in the game

func _learning() -> void:
	var carry: Carry = main.carry
	var reader: BookReader = main.survivor.reader
	player.skills.still = false
	var ids := Books.all.filter(func(b): return b.f == "manual" and b.skill == "cooking")
	ids.sort_custom(func(a, b): return a.vol < b.vol)
	var easy := Items.make("manual", {"book": ids[0].id})
	var hard := Items.make("manual", {"book": ids[2].id})
	var paper := Items.make("newspaper", {"v": 2})
	carry.list.append_array([easy, hard, paper])
	carry.tell()
	main.survivor.screen.open(CharacterScreen.THINGS)
	await get_tree().process_frame
	var lists: LootLists = main.survivor.screen.things_page.lists
	_pick(lists, hard)
	lists.wear()
	_check("too hard to read", not reader.is_open())
	var level := player.skills.level("cooking")
	_pick(lists, easy)
	lists.wear()
	reader.faster = 200.0
	await get_tree().create_timer(4.0).timeout
	_check("a skill book teaches", reader.over and player.skills.level("cooking") == level + 1 and reader._says.text.contains("now level"), reader._says.text)
	reader.stop()
	_pick(lists, easy)
	lists.wear()
	await get_tree().create_timer(4.0).timeout
	_check("but only once", player.skills.level("cooking") == level + 1)
	reader.stop()
	_pick(lists, paper)
	lists.wear()
	await get_tree().process_frame
	_check("a newspaper is read", reader.is_open() and reader._about.text.contains("\n"), reader._title.text)
	reader.stop()
	reader.faster = 1.0
	main.survivor.screen.close()
	await get_tree().create_timer(0.3).timeout


func _mouse(b: MouseButton, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.position = at
	e.pressed = down
	main.survivor.maps._input(e)


func _mouse_to(from: Vector2, to: Vector2) -> void:
	for k in 12:
		var e := InputEventMouseMotion.new()
		e.position = from.lerp(to, (k + 1) / 12.0)
		e.relative = (to - from) / 12.0
		main.survivor.maps._input(e)


func _touch(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	main.survivor.maps._input(e)


func _touch_to(index: int, from: Vector2, to: Vector2) -> void:
	for k in 10:
		var e := InputEventScreenDrag.new()
		e.index = index
		e.position = from.lerp(to, (k + 1) / 10.0)
		e.relative = (to - from) / 10.0
		main.survivor.maps._input(e)


func _mapping() -> void:
	var carry: Carry = main.carry
	var maps: MapReader = main.survivor.maps
	player.velocity = Vector3.ZERO
	carry.list = carry.list.filter(func(o): return not PaperMaps.writes(o.id))
	var map := Items.make("road_map", {"map": "northwest"})
	var other := Items.make("road_map", {"map": "northwest"})
	carry.list.append_array([map, other])
	carry.tell()
	main.survivor.screen.open(CharacterScreen.THINGS)
	await get_tree().process_frame
	var page: ThingsPage = main.survivor.screen.things_page
	var lists := page.lists
	_check("the map is in the list", _pick(lists, map) and page._hint.text.contains("Unfold it") and page._why.text.contains("With a pen"), page._why.text)
	await _press(JOY_BUTTON_RIGHT_STICK)
	map = maps.item                      # (two alike: the list took one of them)
	_check("R3 unfolds it", maps.is_open() and maps._root.visible and maps.inks.is_empty() and maps._pen.text.contains("nothing to write with"))
	maps.press(Vector2(500, 300))
	maps.lift()
	_check("no pen, no mark", not map.has("marks"))
	await _press(JOY_BUTTON_B)
	_check("B folds it up, the menu stays", not maps.is_open() and main.survivor.screen.is_open())
	carry.list.append_array([Items.make("crayons"), Items.make("pen", {"v": 2}), Items.make("marker", {"v": 0}), Items.make("pencil")])
	carry.tell()
	_pick(lists, map)
	await _press(JOY_BUTTON_RIGHT_STICK)
	map = maps.item
	_check("something to write with", maps.inks.size() == 11)
	# With the pad: a sign, then a line.
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_check("the D-pad takes a tool", maps.tool == "line")
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_A)
	_check("A puts a cross on it", map.get("marks", []).size() == 1 and map.marks[0][3] == "x" and map.marks[0][0] == "pen" and map.marks[0][2].distance_to(maps.on_map(maps.hand)) < 1.0)
	await _press(JOY_BUTTON_DPAD_LEFT)
	for k in 3:
		await _press(JOY_BUTTON_DPAD_DOWN)
	_check("up and down another pen", maps.inks[maps.ink][0] == "crayon", PaperMaps.say_ink(maps.inks[maps.ink]))
	maps.press(maps.hand)
	for k in 30:
		maps.steer(Vector2(0.9, 0.4 * sin(k * 0.4)), Vector2.ZERO, 0.0, 1.0 / 60.0)
	maps.lift()
	_check("a line with the stick", map.marks.size() == 2 and map.marks[1][0] == "crayon" and map.marks[1][2].size() > 5, "%d points" % map.marks[-1][2].size())
	# Larger, and at the edge the map moves.
	var under := maps.on_map(maps.hand)
	maps.steer(Vector2.ZERO, Vector2.ZERO, 1.0, 0.8)
	_check("RT makes it larger around the hand", maps.zoom > 0.5 and maps.on_map(maps.hand).distance_to(under) < 40.0, "%.2f" % maps.zoom)
	var at := maps._sheet.position
	for k in 90:
		maps.steer(Vector2(1, 0), Vector2.ZERO, 0.0, 1.0 / 60.0)
	_check("at the edge the map moves on", maps._sheet.position.x < at.x - 50.0 and maps.hand.x < maps._room().x)
	# Mouse.
	var n: int = map.marks.size()
	_mouse(MOUSE_BUTTON_LEFT, Vector2(500, 300), true)
	_mouse_to(Vector2(500, 300), Vector2(800, 420))
	_mouse(MOUSE_BUTTON_LEFT, Vector2(800, 420), false)
	_check("a line with the mouse", map.marks.size() == n + 1 and map.marks[-1][2][-1].distance_to(maps.on_map(Vector2(800, 420))) < 3.0)
	at = maps._sheet.position
	_mouse(MOUSE_BUTTON_RIGHT, Vector2(500, 300), true)
	_mouse_to(Vector2(500, 300), Vector2(450, 280))
	_mouse(MOUSE_BUTTON_RIGHT, Vector2(450, 280), false)
	_check("the right button moves it", maps._sheet.position.distance_to(at + Vector2(-50, -20)) < 1.0 and map.marks.size() == n + 1)
	var was := maps.zoom
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, Vector2(500, 300), true)
	_check("the wheel zooms", maps.zoom < was)
	# Fingers: one draws, two move and zoom, and what the first began then is no line.
	n = map.marks.size()
	_touch(0, Vector2(600, 300), true)
	_touch_to(0, Vector2(600, 300), Vector2(700, 500))
	_touch(0, Vector2(700, 500), false)
	_check("a line with a finger", map.marks.size() == n + 1)
	maps.zoom_by(0.5, Vector2(600, 300))
	was = maps.zoom
	_touch(0, Vector2(600, 300), true)
	_touch(1, Vector2(800, 300), true)
	_touch_to(1, Vector2(800, 300), Vector2(1000, 300))
	_touch(1, Vector2(1000, 300), false)
	_touch_to(0, Vector2(600, 300), Vector2(620, 340))
	_touch(0, Vector2(620, 340), false)
	_check("two fingers zoom", maps.zoom > was * 1.3 and map.marks.size() == n + 1, "%.2f, %.2f" % [was, maps.zoom])
	await get_tree().process_frame
	var button := maps._bar.get_children().filter(func(c): return c.get_meta("tool") == "word")[0] as Control
	_touch(0, button.get_global_rect().get_center(), true)
	_touch(0, button.get_global_rect().get_center(), false)
	_check("tools can be tapped", maps.tool == "word" and map.marks.size() == n + 1)
	# Words.
	await get_tree().process_frame
	await _press(JOY_BUTTON_A)
	_check("the letters come up", maps._typing and maps._board.visible)
	for k in 7:
		await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_A)
	_type_key("i", KEY_I)
	await _press(JOY_BUTTON_START)
	_check("a word on it", not maps._typing and PaperMaps.words(map.marks[-1]) == "Hi", PaperMaps.words(map.marks[-1]))
	n = map.marks.size()
	await _press(JOY_BUTTON_X)
	_check("X takes the last one back", map.marks.size() == n - 1 and maps._ink.get_child_count() == n - 1)
	# Only pencil comes off.
	maps.ink = maps.inks.find(["pencil", 0])
	maps.tool = "x"
	maps.press(Vector2(900, 500))
	maps.lift()
	maps.ink = 0
	maps.press(Vector2(700, 600))
	maps.lift()
	n = map.marks.size()
	maps.tool = "rub"
	maps.press(Vector2(900, 500))
	maps.lift()
	maps.press(Vector2(700, 600))
	maps.lift()
	_check("only pencil can be rubbed out", map.marks.size() == n - 1 and map.marks[-1][0] == "pen")
	n = map.marks.size()
	await _press(JOY_BUTTON_B)
	_check("it is in the list with its marks", _pick(lists, map) and Items.note(map) == "%d marks" % n and carry.every().any(func(o): return is_same(o, map)))
	# From the floor: it is taken into the hands first.
	lists.wear()
	_check("the marks are still there", maps.is_open() and maps._ink.get_child_count() == n)
	player.health.hurt("hand_l", 0.0, "scratch", "test")
	_check("who is hurt drops it", not maps.is_open())
	player.health.begin()
	main.survivor.screen.close()
	await get_tree().create_timer(0.3).timeout


func _type_key(letter: String, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.unicode = letter.unicode_at(0)
	e.pressed = true
	main.survivor.maps._input(e)


func _to_find(it: Dictionary) -> void:
	var stash: Stash = main.searcher.stash
	var n := {}
	var titles := {}
	for c: Dictionary in it.containers:
		for thing: Dictionary in stash.of(c):
			if Books.is_a(thing):
				n[thing.id] = int(n.get(thing.id, 0)) + 1
				titles[Items.title(thing)] = true
	_check("something to read in the building", titles.size() >= 3, "%s: %s" % [n, ", ".join(titles.keys().slice(0, 12))])


## Books off a shelf: the row gets shorter, and what was a book is one.
func _taking(_items: ItemTest, it: Dictionary) -> void:
	var stash: Stash = main.searcher.stash
	for c: Dictionary in it.containers:
		if not c.has("goods") or not (c.goods as Array).any(func(g): return g.k in Books.ROWS) or not stash.of(c).any(func(o): return Books.is_a(o)):
			continue
		var place := ItemPlace.inside(stash, c)
		var book: Dictionary = stash.of(c).filter(func(o): return Books.is_a(o))[0]
		var n := stash.of(c).size()
		var row := func(): return (stash.less.get(String(c.key).get_slice("/", 0), {}).get(String(c.key).get_slice("/", 1), {}) as Dictionary).values().reduce(func(a, b): return a + b, 0)
		place.give(book)
		var after: int = row.call()
		place.add(book)
		_check("taken off a shelf and put back", stash.of(c).size() == n and row.call() > after, "%s: %d, %d" % [c.name, after, row.call()])
		return
	print("MOOD no open shelf with books here")


func _reading() -> void:
	var carry: Carry = main.carry
	var reader: BookReader = main.survivor.reader
	var mood := player.mood
	player.velocity = Vector3.ZERO
	mood.begin()
	mood.boredom = 70.0
	mood.sadness = 50.0
	var comic := Items.make("comic", {"book": "captain_mitten_7"})
	var novel := Items.make("book", {"book": "the_lighthouse_keepers_third_wife"})
	var pile := Items.make("few_books")
	carry.list.append_array([comic, novel, pile])
	carry.tell()
	main.survivor.screen.open(CharacterScreen.THINGS)
	await get_tree().process_frame
	var page: ThingsPage = main.survivor.screen.things_page
	var lists := page.lists
	_check("the comic is in the list", _pick(lists, comic) and page._why.text.contains("Boredom") and (page._hint.text.contains("R3   Read") or page._hint.text.contains("F   Read")), page._why.text)
	await _press(JOY_BUTTON_RIGHT_STICK)
	_check("R3 opens it", reader.is_open() and reader._root.visible and reader._title.text.begins_with("Captain Mitten"))
	var from := mood.boredom
	await get_tree().create_timer(9.0).timeout
	var part := from - mood.boredom
	var all: float = Books.effect("captain_mitten_7")[0]
	_check("a tenth of it does a tenth", absf(part - all * 0.1) < all * 0.03 and reader._page.text.begins_with("Page 4") or reader._page.text.begins_with("Page 3"), "%.1f of %.1f, %s" % [part, all, reader._page.text])
	await _press(JOY_BUTTON_B)
	_check("B puts it away, the menu stays", not reader.is_open() and main.survivor.screen.is_open() and Items.note(comic).begins_with("page"), Items.note(comic))
	var ends := []
	reader.finished.connect(func(id): ends.append(id))
	reader.faster = 40.0
	_pick(lists, comic)
	await _press(JOY_BUTTON_RIGHT_STICK)
	await get_tree().create_timer(3.0).timeout
	_check("read to the end", ends == ["captain_mitten_7"] and reader.over and absf(from - mood.boredom - all) < 1.0 and mood.read.captain_mitten_7 == 1, "boredom %.0f, now %.0f" % [from, mood.boredom])
	await _press(JOY_BUTTON_B)
	_check("and the list knows", Items.note(comic) == "read")
	reader.faster = 1.0
	_pick(lists, novel)
	lists.wear()
	await get_tree().create_timer(0.5).timeout
	player.health.hurt("hand_l", 0.0, "scratch", "test")
	await get_tree().process_frame
	_check("who is hurt drops the book", not reader.is_open() and mood.at.has("the_lighthouse_keepers_third_wife"))
	player.health.begin()
	var n := carry.list.size()
	_pick(lists, pile)
	lists.wear()
	_check("a few books are gone through", carry.list.size() >= n + 3 and not carry.has("few_books"), "%d more" % (carry.list.size() - n))
	main.survivor.screen.close()
	await get_tree().create_timer(0.3).timeout


func _feeling() -> void:
	var s: Survivor = main.survivor
	var mood := player.mood
	mood.begin()
	var was := [mood.boredom, mood.sadness]
	await get_tree().create_timer(5.0).timeout
	_check("time passes", mood.boredom > was[0] + 0.03 and mood.boredom < was[0] + 0.12 and mood.sadness > was[1], "%.3f, %.3f in 5 s" % [mood.boredom - was[0], mood.sadness - was[1]])
	mood.boredom = 70.0
	mood.sadness = 50.0
	await get_tree().create_timer(0.8).timeout
	_check("signs in the corner", s.hud._signs.bored.level == 3 and s.hud._signs.sad.level == 2 and s.hud._signs.sad.line.visible and player.skills.keen < 1.0)
	s._on_blow({"killed": true, "severed": "", "skill": "axe"})
	_check("a fight is not boring", mood.boredom < 68.0)
	was = [mood.boredom, mood.sadness]
	player.health.hurt("thigh_l", 20.0, "cut", "test")
	_check("wounds make sad", mood.sadness > was[1])
	player.health.begin()
	s.file = "user://mood_test.json"
	s.save()
	mood.begin()
	mood.read["x"] = 1
	s.restore()
	_check("saved with the survivor", absf(mood.boredom - was[0]) < 1.0 and mood.read.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.file))
	s.start_over()
	_check("somebody new starts fresh", mood.boredom == Mood.START and mood.sadness == Mood.START)


func _shelves(it: Dictionary) -> void:
	var stash: Stash = main.searcher.stash
	var shelves := 0
	var n := 0
	var titles := {}
	for c: Dictionary in it.containers:
		if String(c.get("room", "")) != "lb_hall":
			continue
		var books: Array = stash.of(c).filter(func(o): return Books.is_a(o))
		shelves += int(not books.is_empty())
		n += books.size()
		for b: Dictionary in books:
			titles[Items.title(b)] = true
	_check("a library full of books", shelves >= 8 and n >= 100 and titles.size() >= 60, "%d shelves, %d books, %d titles" % [shelves, n, titles.size()])


# ------------------------------------------------------------------ pictures

func _library_views(it: Dictionary, path: String) -> void:
	main.hud.visible = false
	main.survivor.hud.visible = false
	for a: Array in player._arms():
		a[1].put(false)
	var hall: Array = it.containers.filter(func(c): return String(c.get("room", "")) == "lb_hall")
	if hall.is_empty():
		return
	var mid := Vector3.ZERO
	var spots := []
	for c: Dictionary in hall:
		var p: Vector3 = it.node.global_transform * ((c.at as Transform3D) * (c.box as AABB).get_center())
		mid += p / hall.size()
		spots.append(p)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 78.0
	cam.current = true
	var floor_: float = spots.map(func(p): return p.y).min() - 0.3
	spots.sort_custom(func(a, b): return a.distance_to(mid) > b.distance_to(mid))
	for q in 2:
		var from: Vector3 = spots[q * mini(3, spots.size() - 1)].lerp(mid, 0.18)
		from.y = floor_ + 1.9
		cam.global_position = from
		cam.look_at(Vector3(mid.x, floor_ + 0.9, mid.z))
		await _save(path, "library%d" % (q + 1))


func _book_sheet(path: String) -> void:
	main.hud.visible = false
	main.survivor.hud.visible = false
	for a: Array in player._arms():
		a[1].put(false)
	var root := Node3D.new()
	add_child(root)
	root.global_position = player.global_position + Vector3(0, 60, 0)
	var table := MeshInstance3D.new()
	var plank := BoxMesh.new()
	plank.size = Vector3(4.0, 0.02, 2.4)
	table.mesh = plank
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.25, 0.16)
	table.material_override = wood
	table.position.y = -0.011
	root.add_child(table)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var z := -0.90
	for row: Array in [["comic", 9], ["book", 9], ["magazine", 8], ["paperback", 11], ["picture_book", 7], ["newspaper", 6], ["manual", 8]]:
		var x := -0.98
		for k in row[1]:
			var it := Items.make(row[0], {"book": Books.pick(row[0], rng)})
			var look := ItemLooks.of(it)
			var m := MeshInstance3D.new()
			m.mesh = look.mesh
			m.material_override = WorldAssets.loose_material()
			root.add_child(m)
			var w: float = Books.KINDS[row[0]][2]
			m.position = Vector3(x + w * 0.5, 0.0, z)
			m.rotation.y = rng.randf_range(-0.10, 0.10)
			x += w + 0.045
		z += 0.31
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 45.0
	cam.position = Vector3(0, 2.75, 0.62)
	cam.look_at(root.global_position + Vector3(0, 0, 0.02))
	cam.current = true
	await _save(path, "sheet")
	cam.position = Vector3(0.0, 0.42, 1.52)
	cam.look_at(root.global_position + Vector3(0.0, 0, 1.22))
	var x_ := -0.17
	for e: Array in [["road_map", 1], ["pen", 0], ["pen", 2], ["pencil", 0], ["crayon", 0], ["crayon", 3], ["crayon", 5], ["marker", 1], ["marker", 3], ["highlighter", 0]]:
		var m := MeshInstance3D.new()
		m.mesh = ItemLooks.of(Items.make(e[0], {"v": e[1]})).mesh
		m.material_override = WorldAssets.loose_material()
		root.add_child(m)
		m.position = Vector3(x_, 0.0, 1.22)
		m.rotation.y = PI * 0.5 + rng.randf_range(-0.2, 0.2) if e[0] != "road_map" else 0.0
		x_ += 0.10 if e[0] == "road_map" else 0.032
	await _save(path, "pens")


func _mood_views(path: String, only := "") -> void:
	var carry: Carry = main.carry
	if only == "map":
		main.survivor.screen.open(CharacterScreen.THINGS)
		await get_tree().process_frame
		await _map_views(path, main.survivor.screen.things_page.lists)
		return
	var mood := player.mood
	mood.boredom = 72.0
	mood.sadness = 51.0
	for id: String in ["captain_mitten_7", "zorblax_needs_a_job_1", "the_lighthouse_keepers_third_wife"]:
		carry.list.append(Items.make(Books.get_book(id).f, {"book": id}))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for f: String in ["book", "paperback", "magazine", "picture_book", "comic", "paperback"]:
		carry.list.append(Items.make(f, {"book": Books.pick(f, rng)}))
	carry.tell()
	await _save(path, "hud")
	main.survivor.screen.open(CharacterScreen.THINGS)
	var lists: LootLists = main.survivor.screen.things_page.lists
	var comic: Dictionary = carry.list.filter(func(o): return o.get("book", "") == "zorblax_needs_a_job_1")[0]
	_pick(lists, comic)
	await _save(path, "list")
	var reader: BookReader = main.survivor.reader
	for id: String in ["zorblax_needs_a_job_1", "the_lighthouse_keepers_third_wife"]:
		_pick(lists, carry.list.filter(func(o): return o.get("book", "") == id)[0])
		mood.boredom = 72.0
		mood.sadness = 51.0
		lists.wear()
		reader.faster = 0.0
		mood.reads(id, 0.6)
		await _save(path, "read_" + id.left(8))
		reader.stop()
	for b: Dictionary in [Books.all.filter(func(b): return b.f == "newspaper" and b.town == "Traverse City")[-1], Books.all.filter(func(b): return b.f == "manual" and b.skill == "mechanics")[0]]:
		var it := Items.make(b.f, {"book": b.id})
		carry.list.append(it)
		carry.tell()
		_pick(lists, it)
		lists.wear()
		await _save(path, "read_" + b.f)
		reader.stop()
	await _map_views(path, lists)
	main.survivor.screen.close()
	main.survivor.screen.open(CharacterScreen.HEALTH)
	await _save(path, "health")
	main.survivor.screen.close()


func _map_views(path: String, lists: LootLists) -> void:
	var carry: Carry = main.carry
	var maps: MapReader = main.survivor.maps
	var map := Items.make("road_map", {"map": "northwest"})
	carry.list.append_array([map, Items.make("crayons"), Items.make("marker_set"), Items.make("pen", {"v": 2}), Items.make("pencil"), Items.make("highlighter")])
	carry.tell()
	_pick(lists, map)
	lists.wear()
	var on := func(lon: float, lat: float) -> Vector2: return PaperMaps.from_world("northwest", main._lonlat_to_world(Vector2(lon, lat)))
	var way := PackedVector2Array()
	for p: Array in [[-85.62, 44.75], [-85.66, 44.67], [-85.76, 44.65], [-85.90, 44.655], [-86.02, 44.665], [-86.10, 44.62], [-86.20, 44.62]]:
		way.append(on.call(p[0], p[1]) + Vector2(sin(p[0] * 90.0), cos(p[1] * 80.0)) * 7.0)
	maps.add(["crayon", 0, way])
	maps.add(["crayon", 0, on.call(-86.23, 44.625), "circle"])
	maps.add(["marker", 0, on.call(-85.62, 44.76), "skull"])
	maps.add(["marker", 2, on.call(-85.42, 44.62), "=SAFE HOUSE"])
	maps.add(["marker", 2, on.call(-85.46, 44.62), "house"])
	maps.add(["pen", 2, on.call(-85.24, 45.0), "x"])
	maps.add(["pen", 2, on.call(-85.18, 45.0), "=no food left"])
	maps.add(["pencil", 0, on.call(-85.75, 45.02), "question"])
	maps.add(["highlighter", 0, PackedVector2Array([on.call(-85.40, 44.25), on.call(-85.40, 44.45), on.call(-85.38, 44.55)])])
	maps.add(["crayon", 3, on.call(-86.05, 44.90), "star"])
	maps.tool = "line"
	maps.ink = maps.inks.find(["crayon", 0])
	maps._paint()
	maps.zoom_by(0.01, Vector2.ZERO)
	await _save(path, "map")
	maps.zoom_by(1.9, maps.to_screen(on.call(-85.75, 44.65)))
	maps._shift(Vector2(960, 480) - maps.to_screen(on.call(-85.75, 44.65)))
	maps.hand = maps.to_screen(way[3])
	await _save(path, "map_near")
	maps.tool = "word"
	maps._paint()
	maps.press(maps.hand)
	maps._text = "BRIDGE OUT"
	maps._letters()
	await _save(path, "map_word")
	maps._type_off(false)
	maps.close()
