class_name CookTest
extends Node
## Automated checks of cooking, stoves, fires and generators:
##   godot --headless --fixed-fps 60 -- --radius=0 --far=0 --cook=rules    heat, water, what becomes of the foods, gas, power
##   ... --cook=1                      in the game: camp stoves, a campfire, a generator and the stove of a kitchen, by their menus
##   ... --cook=sheet --shot=out.png   pictures of stoves, gas, generators and cooked food
##   ... --cook=views --shot=out.png   pictures of all of it in use

var main: Node
var player: Player
var world: WorldStreamer
var stash: Stash
var hearths: Hearths
var menu: CookMenu
var help: ItemTest
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("COOK %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	world = main.streamer
	stash = main.searcher.stash
	hearths = stash.hearths
	menu = main.cook_menu
	var path: String = args.get("path", "cook.png")
	help = ItemTest.new()
	add_child(help)
	help.main = main
	help.world = world
	help.player = player
	# (Nothing is drawn but the pictures: _save() turns it on. Needs --fixed-fps 60.)
	RenderingServer.render_loop_enabled = false
	match args.cook:
		"rules":
			_foods()
			_heat()
			_gas()
		"sheet":
			await _sheet(path)
		_:
			player.food.endless = true
			player.health.safe = true
			await help._until(func(): return world.pending_count() == 0, 30.0)
			var here := player.global_position
			var it: Dictionary = await help._go_in("house")
			if it.is_empty():
				_check("somewhere to go in", false)
			elif args.cook == "views":
				await _views(it, here, path)
			else:
				await _kitchen(it)
				await _outdoors(here)
				_keeping()
	print("COOK %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


# ------------------------------------------------------------------ rules

static func _pot(id: String, water := 0.0, foods := []) -> Dictionary:
	var p := Items.make(id)
	if water > 0.0:
		Items.pour_in(p, "water", water)
	for f: Dictionary in foods:
		Cooking.add(p, f)
	return p


static func _some(id: String, portions := 2) -> Dictionary:
	var it := Items.make(id, {"born": Foods.clock})
	if Foods.is_a(id, "c") or Foods.is_a(id, "j"):
		it["open"] = Foods.clock
	return it if Foods.portions(it) <= portions else Cooking.measure(it, portions)


## Heats a pot until something happens. Returns [seconds, what, all that happened before].
static func _until(pot: Dictionary, watts: float, what: String, most := 900.0) -> Array:
	var before := []
	var t := 0.0
	while t < most:
		Foods.clock += 0.5
		t += 0.5
		for e: Array in Cooking.heat(pot, watts, 0.5):
			if e[0] == what:
				return [t, what, before]
			before.append(e[0])
	return [INF, "", before]


func _foods() -> void:
	Foods.clock = 1000.0
	var wrong := []
	var ways := {}
	for id: String in Cooking.dishes():
		var d: Array = Cooking.dishes()[id]
		if not Foods.has(id) or not Items.known(id) or (d[0] as Dictionary).is_empty() or float(d[1]) <= 0.0:
			wrong.append(id)
			continue
		for w: String in d[0]:
			ways[w] = int(ways.get(w, 0)) + 1
		var it := _some(id, 1)
		if Cooking.tip(it) == "" and not Foods.pack(it):
			wrong.append(id + " has no tip")
		# It ends up in some pot: cooked it has the same calories, and nobody gets sick of it.
		var done := false
		for p: String in ItemKinds.COOKWARE:
			var one := it.duplicate(true)
			var how := Cooking.way(one, _pot(p, 8.0 if ItemKinds.VESSELS.has(p) else 0.0))
			if how == "" and Cooking.way(one, Items.make(p), true) == "":
				continue
			var kcal := Foods.calories(one)
			Cooking._ready(one, "Dish", [])
			if absf(Foods.calories(one) - kcal) > kcal * 0.02 + 1.0 or Foods.bite(one).bad > 0.0 or Items.weight(one) <= 0.0 or Items.title(one) != "Dish":
				wrong.append("%s: %d to %d cal, %.1f" % [id, kcal, Foods.calories(one), Foods.bite(one).bad])
			done = true
			break
		if not done:
			wrong.append(id + " fits no pot")
	_check("what becomes of foods", wrong.is_empty() and Cooking.dishes().size() > 150, "%d foods, ways %s %s" % [Cooking.dishes().size(), ways, wrong.slice(0, 8)])
	var stuck := (Foods.FOOD.keys() + Foods.MORE.keys()).filter(func(id): return Foods.uncooked(Items.make(id)) and not Cooking.dishes().has(id))
	_check("all that must be cooked can be", stuck.is_empty(), str(stuck))
	var raw := (Foods.FOOD.keys() + Foods.MORE.keys()).filter(func(id): return Foods.raw(Items.make(id)) and not Cooking.dishes().has(id))
	_check("raw meat, too", raw.is_empty(), str(raw))
	var old := Items.make("chicken", {"born": -1.0e7})
	Cooking._ready(old, "Fried chicken", [])
	_check("rotten stays rotten", Foods.bite(old).bad >= 1.0 and Foods.bite(_cooked("chicken")).bad == 0.0)


static func _cooked(id: String) -> Dictionary:
	var it := _some(id)
	Cooking._ready(it, "Dish", [])
	return it


func _heat() -> void:
	Foods.clock = 0.0
	var noodles := _some("spaghetti", 4)
	var dry := Items.weight(noodles)
	var pot := _pot("pot", 64.0, [noodles])
	var boils := _until(pot, 1450.0, "boils")
	var ready := _until(pot, 1450.0, "cooked")
	_check("a pot of spaghetti", boils[0] > 40.0 and boils[0] < 240.0 and ready[0] < 150.0 and Items.title(noodles) == "Cooked spaghetti" and Items.weight(noodles) > dry * 2.0,
		"boils after %d s, ready after %d, %.1f to %.1f lb, %d oz of water left" % [boils[0], boils[0] + ready[0], dry, Items.weight(noodles), Cooking.water_in(pot)])
	var gone := _until(pot, 1450.0, "dry", 1800.0)
	var burnt := _until(pot, 1450.0, "burnt", 1800.0)
	_check("forgotten on the stove", gone[0] > 300.0 and gone[0] < 1800.0 and burnt[0] < 600.0 and noodles.has("burnt") and Foods.calories(noodles) < 0.75 * Foods.calories(_cooked("spaghetti")) / 2.0 * 4.0 + 900.0, "dry %s s later, burnt after another %s" % [gone[0], burnt[0]])
	var little := _pot("pot", 8.0, [_some("rice", 6)])
	var asks := _until(little, 1450.0, "thirsty")
	Items.pour_in(little, "water", 40.0)
	var then := _until(little, 1450.0, "cooked")
	_check("rice needs enough water", asks[0] < 900.0 and then[0] < 300.0, "asks after %d s, says it needs %d oz" % [asks[0], Cooking.water_missing(_pot("pot", 8.0, [_some("rice", 6)]))])
	var steak := _some("steak")
	var pan := _pot("cast_skillet", 0.0, [steak])
	var fried := _until(pan, 1050.0, "cooked")
	var after := _until(pan, 1050.0, "burnt")
	_check("a steak in the skillet", fried[0] > 60.0 and fried[0] < 240.0 and after[0] > 60.0 and Items.title(steak).contains("steak"), "fried after %d s, burnt %d s later" % [fried[0], after[0]])
	var soup := Items.make("can_chicken_soup")
	var shut := Cooking.why_not(soup, Items.make("saucepan"))
	soup["open"] = 0.0
	var pan2 := _pot("saucepan", 0.0, [soup])
	var hot := _until(pan2, 1050.0, "cooked")
	_check("a can of soup", shut != "" and Cooking.why_not(Items.make("can_chicken_soup", {"open": 0.0}), Items.make("saucepan")) == "" and hot[0] < 200.0, "%s; hot after %d s: %s" % [shut, hot[0], Items.title(soup)])
	_check("what goes where", Cooking.why_not(Items.make("hammer"), pot) != "" and Cooking.why_not(_some("steak"), Items.make("pot")) != "" and Cooking.why_not(_some("rice"), Items.make("frying_pan")) != ""
		and Cooking.why_not(Items.make("mre"), pot) != "" and Cooking.why_not(_some("rice"), Items.make("camp_pot")) == "", "%s / %s" % [Cooking.why_not(_some("steak"), Items.make("pot")), Cooking.why_not(_some("rice"), Items.make("frying_pan"))])
	# The oven.
	var pizza := Items.make("frozen_pizza", {"born": Foods.clock})
	var bird := _some("chicken", 4)
	var roast := _pot("roasting_pan", 0.0, [bird])
	var loose := _some("steak")
	var t := 0.0
	var times := {}
	while t < 700.0 and times.size() < 2:
		t += 0.5
		for e: Array in Cooking.bake([pizza, roast, loose], Cooking.OVEN_HOT, 0.5):
			if e[0] == "cooked":
				times[Items.title(e[1])] = t
	_check("the oven", times.size() == 2 and not loose.has("cooked"), str(times))
	# The small fast stove against the big one and a kitchen, with a pint of water.
	var pints := {}
	for e: Array in [["jet", "jet_cup"], ["coalman", "camp_pot"], ["electric", "saucepan"], ["fire", "camp_pot"]]:
		pints[e[0]] = _until(_pot(e[1], 16.0), Cooking.KINDS[e[0]].watts, "boils")[0]
	_check("the small stove boils water fastest", pints.jet < pints.electric and pints.jet < pints.coalman and pints.jet > 5.0, "seconds for a pint: %s" % pints)
	var warm := _pot("pot", 64.0)
	_until(warm, 1450.0, "boils")
	Foods.clock += 60.0
	var later := Cooking.temp(warm)
	Foods.clock += 1200.0
	_check("pots cool down", later > 70.0 and later < 100.0 and Cooking.temp(warm) < 25.0, "%d degrees after a minute" % later)
	_check("what stands on which stove", Cooking.fits("jet", Items.make("jet_cup")) and not Cooking.fits("jet", Items.make("stock_pot")) and Cooking.fits("coalman", Items.make("cast_skillet")) and not Cooking.fits("electric", Items.make("jet_cup"))
		and not Cooking.fits("coalman", Items.make("baking_sheet")) and Cooking.fits("fire", Items.make("dutch_oven")) and not Cooking.fits("fire", Items.make("frying_pan")))


func _gas() -> void:
	var small := Items.make("camp_stove_gas")
	var tank := Items.make("propane_tank")
	var can := Items.make("butane_can")
	var mins := [Cooking.minutes_left(small, "coalman"), Cooking.minutes_left(tank, "coalman"), Cooking.minutes_left(can, "jet")]
	var lb := Items.weight(small)
	var t := 0
	while Cooking.full(small) > 0.0 and t < 100000:
		Cooking.burn(small, 2930.0 * Cooking.PACE)
		t += 1
	_check("gas runs out", mins[0] > 15.0 and mins[1] > 300.0 and mins[2] > 8.0 and absf(t / 60.0 - mins[0]) < 0.1 and absf(lb - Items.weight(small) - 1.0) < 0.05 and Cooking.burn(small, 100.0) == 0.0,
		"minutes of one burner: cylinder %d, big tank %d, butane %d; %.1f to %.1f lb" % [mins[0], mins[1], mins[2], lb, Items.weight(small)])
	var out := []
	for id: String in Cooking.GENERATORS:
		var g: Array = Cooking.GENERATORS[id]
		var d := FurnitureCatalog.design(id)
		out.append("%s %d W, %.1f to %.1f h, %d lb" % [Hearths.NAMES[id], g[0], g[1] / g[3], g[1] / g[2], FurnitureCatalog.heft(d, Vector3(d.w[0], d.h[0], d.d[0]))])
	_check("generators", Cooking.GENERATORS.size() == 4, ", ".join(out))


# ------------------------------------------------------------------ in the game

func _frames(n: int) -> void:
	for _k in n:
		await get_tree().physics_frame


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(4)


func _text() -> String:
	return " | ".join([menu._title.text, menu._note.text.replace("\n", ", ")] + menu.lines.map(func(l): return "%s [%s]" % [l.t, l.n]))


## The id of the line that begins like this, "" if there is none.
func _line(begins: String) -> String:
	for l: Dictionary in menu.lines:
		if String(l.t).begins_with(begins):
			return l.id
	return ""


func _do(begins: String) -> bool:
	var id := _line(begins)
	if id == "":
		print("COOK      no line '%s' in: %s" % [begins, _text()])
		return false
	menu.pick(id)
	return true


## Time goes by for all stoves.
func _let(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		Foods.clock += 0.5
		hearths.pass_time(0.5)
		t += 0.5
	if menu.is_open():
		menu.refresh()


func _give(id: String, more := {}) -> Dictionary:
	var it := Items.make(id, more)
	stash.carry.list.append(it)
	stash.carry.tell()
	return it


func _generator(id: String) -> Dictionary:
	var d := FurnitureCatalog.design(id)
	var rng := RandomNumberGenerator.new()
	return {"id": id, "f": stash._name(), "inside": 0.0, "made": {"d": id, "s": Vector3(d.w[0], d.h[0], d.d[0]), "l": FurnitureTest._look(rng, d, "farmhouse"), "r": 3}}


## Stands before a piece of furniture in a house and looks at it. Returns whether the button would use it.
func _face(it: Dictionary, k: String) -> Dictionary:
	for props: Props in it.props:
		for n in props.made.size():
			var m: Dictionary = props.made[n]
			if m.has("gone") or String(FurnitureCatalog.design(m.d).k) != k:
				continue
			var there: Transform3D = (it.node as Node3D).global_transform * (m.at as Transform3D)
			for away: float in [0.55, 0.75, 0.95]:
				var feet: Vector3 = there * Vector3(m.s.x * 0.5, 0.0, m.s.z + away)
				await help._stand(feet)
				for high: float in [0.95, 0.7, 0.45]:
					await help._look(there * Vector3(m.s.x * 0.5, m.s.y * high, m.s.z * 0.7))
					main.searcher._timer = 0.0
					await _frames(8)
					if not main.searcher.cook.is_empty():
						return {"at": there, "made": m, "n": n, "props": props}
	return {}


func _kitchen(it: Dictionary) -> void:
	var stove := await _face(it, "stove")
	_check("a stove in the kitchen", not stove.is_empty() and main.searcher.prompt(true).contains("B   Cook"), main.searcher.prompt(true))
	if stove.is_empty():
		return
	await _press(JOY_BUTTON_B)
	_check("B opens its menu", menu.is_open() and menu.lines.size() == 5, _text())
	var s: Dictionary = menu.h.s
	var stood := (stove.props as Props).things.filter(func(t): return Cooking.is_pot(t.id) and int(t.get("of", -1)) == int(stove.n)).size()
	var found: int = s.pots.filter(func(p): return not p.is_empty()).size()
	_check("the pots on it are to cook with", stood == 0 and found > 0, "%s" % [s.pots.map(func(p): return Items.title(p) if not p.is_empty() else "-")])
	_do("Front left")
	_do("Turn it on")
	_check("no power, no cooking", not s.on[2] and menu._note.text.contains("no power"), menu._note.text)
	# A generator in the next room.
	var gen := _generator("gen_mid")
	var spot := (stove.at as Transform3D) * Vector3(stove.made.s.x * 0.5, 0.0, stove.made.s.z + 1.6)
	var r := stash.laid.put(gen, Transform3D(Basis.IDENTITY, spot))
	var g := hearths.of({"piece": {"laid": r}})
	g.s.gas = 0.0
	var dry := hearths.start(g)
	menu.close()
	menu.use({"piece": {"laid": r}})
	_give("gas_can", {"liq": "gas", "oz": 256.0})
	menu.refresh()
	_do("Pour gas in")
	var t := 0
	while not menu.busy.is_empty() and t < 2000:
		await _frames(1)
		t += 1
	var poured: float = g.s.gas
	_do("Pull the cord")
	while not menu.busy.is_empty() and t < 3000:
		await _frames(1)
		t += 1
	_check("gas in, cord pulled: it runs", dry != "" and absf(poured - 2.0) < 0.05 and g.s.run, _text())
	menu.close()
	menu.use({"key": hearths._of_piece({"props": stove.props, "piece": stove.n, "house": it.key, "home": it})})
	_do("Front left")
	if s.pots[2].is_empty():
		_give("saucepan")
		menu.refresh()
		_do("Put the saucepan")
	else:
		menu._keep(hearths.take_pot(menu.h, 2))
		_give("pot")
		menu.refresh()
		_do("Put the cooking pot")
	_do("Turn it on")
	_check("now there is power", s.on[2] and g.s.load >= 60.0, _text())
	_give("macaroni")
	_give("water_gallon")
	menu.refresh()
	_do("Add food")
	var foods := _text()
	_do("Box of mac") if _line("Box of mac") != "" else _do(String(Items.info("macaroni").n))
	menu.back()
	_do("Add water")
	_do("Add water")
	var before := _text()
	_let(150.0)
	var pot: Dictionary = s.pots[2]
	_check("macaroni on the kitchen stove", Cooking.food_in(pot).size() == 1 and Cooking.food_in(pot)[0].has("cooked"), "%s >>> %s" % [before, _text()])
	print("COOK      foods offered: ", foods)
	_do("Cooked mac")
	player.food.endless = false
	player.food.begin()
	player.food.fuel = 300.0
	_do("Eat")
	while not main.survivor.eater.doing.is_empty() and t < 5000:
		await _frames(1)
		t += 1
	_check("eaten right out of the pot", player.food.fuel > 380.0 and menu.is_open(), "%d calories" % player.food.fuel)
	player.food.endless = true
	menu.close()
	# Its oven.
	menu.use({"key": hearths._of_piece({"props": stove.props, "piece": stove.n, "house": it.key, "home": it})})
	_give("frozen_pizza", {"born": Foods.clock})
	_do("Oven")
	_do("Put something in")
	_do(String(Items.info("frozen_pizza").n))
	_do("Turn it on")
	_let(330.0)
	_check("a pizza in the oven", (stash.contents[s.oven_key] as Array).any(func(o): return Items.title(o) == "Baked pizza"), _text())
	_let(1.0)
	# Exhaust, and noise.
	var ear := Heard.new()
	add_child(ear)
	ear.add_to_group("ears")
	player.health.safe = false
	hearths.fumes = 0.0
	hearths._noise = 0.0
	var lost: float = player.health.lost
	_let(60.0)
	var sick := hearths.fumes
	_let(60.0)
	_check("exhaust in the house, and its noise", sick > 0.4 and player.health.lost > lost and ear.loud > 0.1, "fumes %.2f after a minute, %.0f %% after two, heard at %.2f" % [sick, player.health.lost, ear.loud])
	player.health.safe = true
	player.health.lost = 0.0
	hearths.fumes = 0.0
	# Too much at once.
	hearths.turn_on(menu.h, 0)
	hearths.turn_on(menu.h, 1)
	var why := hearths.turn_on(menu.h, 3)
	_check("a generator gives only so much", s.kind == "gas" or why.contains("too much"), "%s stove, %d W, %s" % [s.kind, g.s.load, why])
	hearths.stop(g)
	_let(1.0)
	_check("no generator: the stove is off", not s.on.has(true) and not s.oven)
	menu.close()
	await _frames(6)
	# The stove goes somewhere else, its pots stay.
	var was: String = hearths._of_piece({"props": stove.props, "piece": stove.n, "house": it.key, "home": it})
	var moved := stash.take_piece({"props": stove.props, "piece": stove.n, "house": it.key, "home": it})
	_check("a stove that is moved is the same one", not hearths.states.has(was) and hearths.states.has(moved.f) and s.pots.all(func(p): return p.is_empty()) and stash.contents.has(s.oven_key), str(s.pots.map(func(p): return p.get("id", ""))))
	stash.laid.take(r)


class Heard extends Node:
	var loud := 0.0
	func hear(_at: Vector3, much: float) -> void:
		loud = maxf(loud, much)


func _outdoors(here: Vector3) -> void:
	player.global_position = here + Vector3.UP * 0.5
	player.set_flying(false)
	await help._until(func(): return player.is_on_floor(), 5.0)
	await _frames(20)
	stash.carry.list = stash.carry.list.filter(func(o): return o.id in Carry.TOOLS)
	var feet := player.global_position
	var front := feet - player.global_basis.z * 1.1
	var place := func(id: String, x: float) -> Dictionary:
		var p := stash.laid.on_ground(front + player.global_basis.x * x)
		return stash.laid.put(Items.make(id, {"v": 0}), Transform3D(Basis(Vector3.UP, player.rotation.y), p))
	# The camp stove.
	var camp: Dictionary = place.call("coalman_stove", -0.6)
	menu.use({"r": camp})
	_do("Left burner")
	_do("Turn it on")
	var none := menu._note.text
	menu.back()
	_give("propane_tank")
	_give("camp_stove_gas")
	menu.refresh()
	_do("Put gas on it")
	_do("Propane cylinder")
	_do("Left burner")
	_give("cast_skillet")
	_give("steak", {"born": Foods.clock})
	menu.refresh()
	_do("Put the cast iron skillet")
	_do("Add food")
	_do(String(Items.info("steak").n))
	menu.back()
	_do("Turn it on")
	_let(200.0)
	var s: Dictionary = camp.it.heat
	_check("a steak on the camp stove", none.contains("propane") and s.on[0] and Cooking.food_in(s.pots[0])[0].has("cooked") and Cooking.full(s.tank) < 0.95, _text())
	menu.close()
	await _frames(6)
	# It is taken up with X: the pan stays, the cylinder comes along.
	var pots := stash.laid.near(front, 3.0).filter(func(e): return e[0].has("burner"))
	_check("the pan on it can be taken", pots.size() == 1 and Items.opens(pots[0][0].it))
	var up := stash.laid.take(camp)
	_check("folded up", not up.has("up") and not up.heat.on.has(true) and up.heat.pots[0].is_empty() and not up.heat.tank.is_empty() and stash.laid.near(front, 3.0).any(func(e): return e[0].it.id == "cast_skillet"), "%.1f lb" % Items.weight(up))
	# With the big tank, and a pot put on it with the placer's rule.
	camp = stash.laid.put(up, Transform3D(Basis(Vector3.UP, player.rotation.y), stash.laid.on_ground(front)))
	menu.use({"r": camp})
	_do("Change the gas")
	_do("Propane tank")
	var h := menu.h
	var pan := Items.make("camp_pot")
	var spot: Vector3 = (h.at as Transform3D) * (Hearths.spots(h.s)[1] as Vector3)
	var free := hearths.burner_at(spot + Vector3(0.05, 0.02, 0.0), pan)
	if not free.is_empty():
		hearths.put_pot(free[0], free[1], pan)
	_check("a big tank, and a pot put down on a burner", up.heat.tank.id == "propane_tank" and free.size() == 2 and free[1] == 1 and hearths.burner_at(spot, pan).is_empty(), _text())
	menu.close()
	# The small fast one.
	var jet: Dictionary = place.call("jet_stove", 0.6)
	menu.use({"r": jet})
	_give("butane_can")
	_give("water_small")
	_give("ramen")
	menu.refresh()
	_do("Put gas on it")
	_do("Butane")
	_do("Add water")
	_do("Add food")
	_do(String(Items.info("ramen").n))
	menu.back()
	_do("Turn it on")
	_let(95.0)
	_check("noodle soup on the small stove", Cooking.food_in(jet.it.heat.pots[0]).any(func(f): return Items.title(f) == "Noodle soup"), _text())
	menu.close()
	stash.laid.take(jet)
	# A campfire.
	var wood: Dictionary = place.call("firewood", 1.2)
	menu.use({"wood": wood})
	var cold := menu.is_open()
	_give("matches")
	_give("firewood")
	menu.use({"wood": wood})
	_do("Light the fire")
	_do("Put firewood on")
	_give("dutch_oven")
	menu.refresh()
	_do("Left side")
	_do("Put the dutch oven")
	_do("Add food")
	_give("can_stew", {"open": Foods.clock})
	menu.refresh()
	_do(String(Items.info("can_stew").n))
	menu.back()
	_let(200.0)
	var fire: Dictionary = menu.h.s
	_check("stew over a campfire", not cold and fire.lit and Cooking.food_in(fire.pots[0])[0].has("cooked"), _text())
	menu.close()
	_let(1100.0)
	_check("the fire burns down", not fire.lit and fire.wood <= 0.0)
	await _frames(6)
	_check("the player is free again", player.process_mode == Node.PROCESS_MODE_INHERIT)
	# With the buttons, looking at it.
	await help._look(stash.laid.place_of(camp).origin + Vector3.UP * 0.1)
	main.searcher._timer = 0.0
	await _frames(12)
	var says: String = main.searcher.prompt(true)
	await _press(JOY_BUTTON_B)
	var opened := menu.is_open()
	await _press(JOY_BUTTON_B)
	await _frames(6)
	_check("by the buttons", says.contains("Cook") and opened and not menu.is_open(), says)


func _keeping() -> void:
	var kept: ThingsKept = main.kept
	var file := kept.file
	kept.file = "user://cook_test.dat"
	var n := hearths.states.size()
	var laid: int = stash.laid.count()
	kept.save()
	hearths.states.clear()
	stash.laid.list.clear()
	kept.restore()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept.file))
	kept.file = file
	hearths.look()
	_check("kept on the disk", n > 0 and hearths.states.size() == n and stash.laid.count() == laid and hearths.shown.any(func(h): return h.s.kind == "coalman"), "%d states, %d things" % [n, laid])


# ------------------------------------------------------------------ pictures

func _save(path: String, name_: String) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = true
	for _k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	path = path.replace(".png", "_%s.png" % name_)
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", path)
	RenderingServer.render_loop_enabled = false


func _sheet(path: String) -> void:
	main.hud.visible = false
	main.survivor.hud.visible = false
	for a: Array in player._arms():
		a[1].put(false)
	var stove := Items.make("coalman_stove", {"up": true, "v": 1})
	var jet := Items.make("jet_stove", {"up": true, "v": 1})
	var fire := Items.make("campfire")
	for e: Array in [["stoves", [[Items.make("propane_tank"), Items.make("firewood"), fire], [Items.make("coalman_stove"), stove, jet, Items.make("jet_stove"), Items.make("jet_cup"), Items.make("butane_can"), Items.make("camp_stove_gas"), Items.make("matches")]]],
			["generators", [[_generator("gen_small"), _generator("gen_mid"), _generator("gen_big")]]],
			["pots", [[_pot("pot", 60.0, [_some("spaghetti", 4)]), _pot("saucepan", 0.0, [_cooked("can_chili")]), _pot("cast_skillet", 0.0, [_cooked("steak")]), _pot("frying_pan", 0.0, [_some("eggs"), _cooked("bacon")]), _pot("dutch_oven", 40.0)],
				[_pot("jet_cup", 16.0, [_cooked("ramen")]), _pot("baking_dish", 0.0, [_cooked("chicken"), _some("potato")]), _pot("camp_pot", 10.0, [_cooked("rice")]), _pot("griddle", 0.0, [_cooked("flour"), _cooked("ground_beef"), _cooked("bacon")]), _pot("wok", 0.0, [_cooked("broccoli")])],
				[_cooked("spaghetti"), _cooked("steak"), _cooked("corn_cob"), _cooked("can_chili"), _cooked("frozen_pizza"), _cooked("chicken").merged({"burnt": true})]]]]:
		var cam := _bench(e[1])
		await _save(path, e[0])
		cam.get_parent().queue_free()


func _views(it: Dictionary, here: Vector3, path: String) -> void:
	for a: Array in player._arms():
		a[1].put(false)
	RenderingServer.render_loop_enabled = false
	var only: String = main._shot.get("only", "")
	var stove := {} if only == "camp" else await _face(it, "stove")
	if not stove.is_empty():
		var gen := _generator("gen_mid")
		var r := stash.laid.put(gen, Transform3D(Basis(Vector3.UP, PI), (stove.at as Transform3D) * Vector3(stove.made.s.x * 0.5 + 1.0, 0.0, stove.made.s.z + 2.2)))
		var g := hearths.of({"piece": {"laid": r}})
		g.s.gas = 2.4
		hearths.start(g)
		menu.use(main.searcher.cook)
		var h := menu.h
		for q in 4:
			if not h.s.pots[q].is_empty():
				hearths.take_pot(h, q)
		for id: String in ["water_gallon", "spaghetti", "ground_beef", "jar_sauce", "bacon"]:
			_give(id, {"born": Foods.clock})
		hearths.put_pot(h, 0, _pot("saucepan", 0.0, [_some("can_chili")]))
		hearths.put_pot(h, 2, _pot("pot", 60.0, [_some("spaghetti", 4)]))
		hearths.put_pot(h, 3, _pot("cast_skillet", 0.0, [_some("bacon"), _some("eggs")]))
		for q: int in [0, 2]:
			hearths.turn_on(h, q)
		hearths.turn_on(h, 3)
		_let(66.0)
		await _save(path, "kitchen_menu")
		menu.go(["burner", 2])
		await _save(path, "burner_menu")
		menu.close()
		await _frames(6)
		await help._look((stove.at as Transform3D) * Vector3(stove.made.s.x * 0.5, stove.made.s.y, stove.made.s.z * 0.5))
		main.searcher._timer = 0.0
		await _save(path, "kitchen")
		await help._look((r.node as Node3D).global_transform * ((gen.made.s as Vector3) * 0.5))
		main.searcher._timer = 0.0
		await _frames(8)
		await _save(path, "generator")
		menu.use({"piece": {"laid": r}})
		await _save(path, "generator_menu")
		menu.close()
	if only == "kitchen":
		return
	player.global_position = here + Vector3.UP * 0.5
	player.set_flying(false)
	await help._until(func(): return player.is_on_floor(), 5.0)
	await _frames(20)
	var face := player.global_basis
	var spot := func(x: float, z: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, player.rotation.y), stash.laid.on_ground(player.global_position + face * Vector3(x, 0, -z)))
	var camp := stash.laid.put(Items.make("coalman_stove", {"v": 1}), spot.call(-0.75, 1.5))
	var c := hearths.of({"r": camp})
	hearths.put_pot(c, 0, _pot("cast_skillet", 0.0, [_some("steak"), _some("potato", 1)]))
	hearths.put_pot(c, 1, _pot("camp_pot", 30.0, [_some("rice")]))
	hearths.turn_on(c, 0)
	hearths.turn_on(c, 1)
	var jet := stash.laid.put(Items.make("jet_stove", {"v": 1}), spot.call(0.0, 1.25))
	var j := hearths.of({"r": jet})
	hearths.put_pot(j, 0, _pot("jet_cup", 20.0))
	hearths.turn_on(j, 0)
	var fire := stash.laid.put(Items.make("campfire"), spot.call(1.0, 2.0))
	_give("matches")
	var f := hearths.of({"r": fire})
	hearths.put_pot(f, 0, _pot("dutch_oven", 0.0, [_some("can_stew")]))
	hearths.put_pot(f, 1, _pot("coffee_pot", 30.0))
	print(hearths.light(f))
	_let(60.0)
	await help._look(player.global_position + face * Vector3(0.1, 0.15, -1.6))
	await _save(path, "camp")
	await help._look(spot.call(-0.75, 1.5).origin + Vector3.UP * 0.1)
	await _save(path, "coalman")
	stash.carry.list = stash.carry.list.filter(func(o): return o.id != "propane_tank")
	c.s.tank = Items.make("propane_tank")
	stash.laid.again(camp)
	menu.use({"r": camp})
	await _save(path, "camp_menu")


## Things in rows behind each other on one table, seen from above at a slant (to look into the pots).
func _bench(rows: Array, gap := 0.06) -> Camera3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = player.global_position + Vector3(0, 60, 0)
	var wide := 0.0
	var z := 0.0
	for row: Array in rows:
		var looks := row.map(func(it): return ItemLooks.of(it))
		var width := -gap
		var deep := 0.0
		for look: Dictionary in looks:
			width += (look.box as AABB).size.x + gap
			deep = maxf(deep, (look.box as AABB).size.z)
		var x := -width * 0.5
		for look: Dictionary in looks:
			var box: AABB = look.box
			var g := MeshInstance3D.new()
			g.mesh = look.mesh
			g.material_override = Laid.material(look, "out")
			root.add_child(g)
			g.transform = Transform3D(Basis.IDENTITY, Vector3(x - box.position.x, -box.position.y, z + deep * 0.5 - box.get_center().z)) * (look.turn as Transform3D)
			x += box.size.x + gap
		wide = maxf(wide, width)
		z += deep + gap
	var top := MeshInstance3D.new()
	var plank := BoxMesh.new()
	plank.size = Vector3(wide + 0.3, 0.02, z + 0.2)
	top.mesh = plank
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.50, 0.36)
	top.material_override = m
	root.add_child(top)
	top.position = Vector3(0, -0.011, z * 0.5 - gap * 0.5)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 30.0
	var need := maxf((wide + 0.2) / 1.7, z * 0.8 + 0.2) * 2.0
	cam.position = Vector3(0, need * 0.62, z * 0.5 + need * 0.88)
	cam.look_at(cam.get_parent().global_position + Vector3(0, 0.05, z * 0.5))
	cam.make_current()
	return cam
