class_name MoodTest
extends FoodTest
## Automated checks of boredom, sadness and everything to read:
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --mood=rules     how moods change, all titles, what is where
##   ... --mood=1 [--in=house]         in the game: books in a house, reading with the buttons, saving
##   ... --mood=library [--at=LON,LAT] a public library has books to take
##   ... --mood=sheet --shot=out.png   pictures of books and comics as they lie in the world
##   ... --mood=views --shot=out.png   pictures of reading, the list and the health page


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
				await _mood_views(path)
			else:
				_to_find(it)
				await _taking(items, it)
				await _reading()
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
		if im == null or im.get_width() != 320 or im.get_height() != 480 or String(b.x).length() < 10 or not Books.GENRES.has(b.g) or Books.secs(b.id) < 30.0 or Books.secs(b.id) > 1300.0:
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
				if Books.is_a(it):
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
	_check("now and then one in a car", cars > 40 and cars < 110, "%d of 1000" % cars)


# ------------------------------------------------------------------ in the game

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
	var z := -0.62
	for row: Array in [["comic", 9], ["book", 9], ["magazine", 8], ["paperback", 11], ["picture_book", 7]]:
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
	cam.position = Vector3(0, 2.05, 0.62)
	cam.look_at(root.global_position + Vector3(0, 0, 0.02))
	cam.current = true
	await _save(path, "sheet")


func _mood_views(path: String) -> void:
	var carry: Carry = main.carry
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
	main.survivor.screen.close()
	main.survivor.screen.open(CharacterScreen.HEALTH)
	await _save(path, "health")
	main.survivor.screen.close()
