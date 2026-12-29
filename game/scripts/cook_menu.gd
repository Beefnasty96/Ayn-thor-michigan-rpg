class_name CookMenu
extends CanvasLayer
## What can be done with a stove, a fire or a generator (Hearths): B (R on a keyboard) before one opens it. Time goes on meanwhile, so one
## sees the food get ready. Pots, food, water, gas and wood come from what the player carries and what lies within reach.
##   Stick or D-pad   pick      A   do it      B   back

const ROWS := 9                      ## lines to see at once
const FRESH := 0.25                  ## seconds until it is drawn anew
const PORTIONS := 2                  ## of a food at one press
const CUP := 16.0                    ## fluid ounces of water at one press
const DIM := Color(0.58, 0.56, 0.52)


## What Eater tells when a bite is done.
class Ear extends Control:
	var done: Callable
	func _after() -> void:
		done.call()


var player: Player
var stash: Stash
var hearths: Hearths
var bullets: Bullets
var searcher: Searcher
var main: Node
var key := ""                        ## of the one the menu is about, or ""
var h := {}                          ## that, see Hearths._all()
var pages := []                      ## [["main"], ["burner", 0], ...], the last is shown
var lines := []                      ## [{"t": text, "n": note, "do": Callable, "id"}, ...]
var picked := 0
var busy := {}                       ## {"left", "whole", "each", "done"}, or {}
var ear: Ear
var _around: ItemPlace
var _menu: PanelContainer
var _title: Label
var _note: Label
var _list: VBoxContainer
var _more: Label
var _hint: Label
var _bar: ProgressBar
var _tool: AudioStreamPlayer
var _why := ""
var _why_left := 0.0
var _timer := 0.0
var _stick := false
var _asleep := 0


func setup(main_: Node) -> void:
	main = main_
	player = main.player
	searcher = main.searcher
	stash = searcher.stash
	hearths = stash.hearths
	bullets = main.bullets
	searcher.cook_menu = self
	layer = 5
	_build()


func is_open() -> bool:
	return _menu.visible


## Somebody presses the button before one of them. meant: from Hearths.meant().
func use(meant: Dictionary) -> void:
	if meant.has("wood"):
		if not _has_light():
			player.said.emit("You need a lighter, matches or a fire steel for that.")
			return
		h = hearths.build(meant.wood)
	else:
		h = hearths.of(meant)
	if h.is_empty():
		return
	key = h.key
	pages = [["main"]]
	picked = 0
	_why_left = 0.0
	_look_around()
	refresh()
	_menu.visible = true
	_asleep = 0
	player.process_mode = Node.PROCESS_MODE_DISABLED


func close() -> void:
	_menu.visible = false
	key = ""
	h = {}
	busy = {}
	_tool.stop()
	_asleep = 3


func _has_light() -> bool:
	return Cooking.LIGHTS.any(func(id): return stash.carry.has(id))


func _physics_process(_delta: float) -> void:
	if _asleep > 0:
		_asleep -= 1
		if _asleep == 0 and not searcher.is_open() and not is_open():
			player.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	if not is_open():
		return
	if player.health.dead:
		close()
		return
	if not busy.is_empty():
		busy.left -= delta
		_bar.value = 1.0 - float(busy.left) / float(busy.whole)
		var goes: bool = not (busy.each as Callable).is_valid() or busy.each.call(delta)
		if busy.left <= 0.0 or not goes:
			var done: Callable = busy.done
			busy = {}
			_tool.stop()
			done.call()
			refresh()
	_bar.visible = not busy.is_empty()
	_why_left -= delta
	_timer -= delta
	if _timer <= 0.0:
		refresh()


# ------------------------------------------------------------------ what there is

func _look_around() -> void:
	_around = ItemPlace.around(stash)
	_around.look()


## Everything one can lay hands on: [[item, place], ...]. What is carried first. Not what stands on burners.
func _all() -> Array:
	var out := []
	_put_in(out, ItemPlace.hands(stash), 0)
	_put_in(out, _around, 0)
	return out


func _put_in(out: Array, place: ItemPlace, deep: int) -> void:
	for it: Dictionary in place.items():
		if it.has("heats") or it.has("made"):
			continue
		out.append([it, place])
		if deep < 2 and it.has("holds") and not Cooking.is_pot(it.id) and not (it.holds as Array).is_empty():
			_put_in(out, ItemPlace.in_bag(stash, it), deep + 1)


## Takes it from where it is. Returns what one has then.
func _fetch(e: Array) -> Dictionary:
	stash.carry.sync()
	var it: Dictionary = (e[1] as ItemPlace).give(e[0])
	return it


## A thing that is part of the furniture yet becomes one of its own, beside the player. Returns it.
func _own(e: Array) -> Dictionary:
	var place: ItemPlace = e[1]
	if place.kind != ItemPlace.AROUND or not place._found.any(func(f): return is_same(f[0], e[0]) and f[2] != ""):
		return e[0]
	var it := _fetch(e)
	_keep(it)
	return it


## Into the hands, or beside the feet if it is too heavy.
func _keep(it: Dictionary) -> void:
	if not stash.carry.take(it):
		stash.put_down(it, player.global_position)
	_look_around()


func _where(place: ItemPlace) -> String:
	return "" if place.carried() else "lies here"


# ------------------------------------------------------------------ the pages

func refresh() -> void:
	_timer = FRESH
	h = hearths.by_key(key)
	if h.is_empty() or (h.at as Transform3D).origin.distance_to(player.global_position) > 5.0:
		close()
		return
	var was: String = lines[picked].id if picked < lines.size() else ""
	lines = []
	var page: Array = pages[-1]
	_title.text = h.n
	_note.text = _state()
	match page[0]:
		"main":
			if h.s.kind == "gen":
				_generator()
			else:
				_stove()
		"burner":
			_burner(page[1])
		"oven":
			_oven()
		"pan":
			if not _in_oven().any(func(o): return is_same(o, page[1])):
				back()
				return
			_title.text = Items.title(page[1])
			_pot(page[1])
		"food":
			_food(page[1])
		"dish":
			if not Cooking.food_in(page[1]).any(func(o): return is_same(o, page[2])):
				back()
				return
			_dish(page[1], page[2])
		"tank":
			_tanks()
		"bake":
			_bake()
	for q in lines.size():
		if lines[q].id == was and was != "":
			picked = q
	picked = clampi(picked, 0, maxi(lines.size() - 1, 0))
	_paint()


func _line(id: String, text: String, note: String, do: Callable) -> void:
	lines.append({"id": id, "t": text, "n": note, "do": do})


func go(page: Array) -> void:
	pages.append(page)
	picked = 0
	_look_around()
	refresh()


func back() -> void:
	if pages.size() < 2:
		close()
		return
	pages.pop_back()
	picked = 0
	_look_around()
	refresh()


## Under the name: gas, power, wood.
func _state() -> String:
	var s: Dictionary = h.s
	if s.kind == "gen":
		var g: Array = Cooking.GENERATORS[s.id]
		var hours := float(s.gas) / maxf(Hearths.thirst(s), 0.001)
		return "%s   %.1f of %.1f gallons%s\n%s of %s watts in use" % ["Running" if s.run else "Off", s.gas, g[1], "" if s.gas <= 0.0 else ", lasts %s" % _long(hours * 60.0), Hearths.comma(s.load), Hearths.comma(g[0])]
	if s.kind == "fire":
		return "Burns another %s" % _long(float(s.wood) / 60.0) if s.lit else "Out, with wood in it" if s.wood > 0.0 else "Out. It needs firewood"
	if s.has("tank"):
		var lit: int = s.on.count(true)
		return "No gas on it" if (s.tank as Dictionary).is_empty() else "%s: %d %% full, %s with %s on" % [Items.title(s.tank), roundi(Cooking.full(s.tank) * 100.0),
			_long(Cooking.minutes_left(s.tank, s.kind) / maxf(lit, 1.0)), "one burner" if lit < 2 else "both burners"]
	if Hearths.draws(s) > 0.0:
		return "Uses %s watts" % Hearths.comma(Hearths.draws(s))
	return "Generator power is here" if not Hearths._running(hearths._all(), (h.at as Transform3D).origin).is_empty() else "No power. It needs a running generator within 80 feet"


static func _long(minutes: float) -> String:
	return "%d min" % maxi(roundi(minutes), 1) if minutes < 90.0 else "%.1f hours" % (minutes / 60.0) if minutes < 600.0 else "%d hours" % roundi(minutes / 60.0)


func _stove() -> void:
	var s: Dictionary = h.s
	var k: Dictionary = Cooking.KINDS[s.kind]
	if s.kind == "fire":
		if s.lit:
			_line("out", "Put the fire out", "", func(): hearths.put_out(h))
		else:
			_line("light", "Light the fire", "" if _has_light() else "needs a lighter, matches or a fire steel", func(): _no(hearths.light(h)))
		var wood := _all().filter(func(e): return e[0].id == "firewood")
		_line("wood", "Put firewood on", "%d within reach" % wood.size(), func():
			if wood.is_empty():
				_no("You have no firewood.")
			elif float(s.wood) > Cooking.WOOD_LASTS * (Cooking.WOOD_MOST - 1.0):
				_no("There is enough on it.")
			else:
				_fetch(wood[0])
				_look_around()
				hearths.add_wood(h, Stars.of(wood[0][0])))
	if s.pots.size() == 1:
		_burner(0)
	else:
		for q in s.pots.size():
			_line("b%d" % q, k.names[q], _about(q), func(): go(["burner", q]))
	if s.has("oven"):
		var n := _in_oven().size()
		_line("oven", "Oven", "%s%s" % ["off" if not s.oven else "%d °F" % (roundi((float(s.oven_t) * 1.8 + 32.0) / 5.0) * 5), "" if n == 0 else "   %d thing%s in it" % [n, "" if n == 1 else "s"]], func(): go(["oven"]))
	if s.has("tank"):
		_line("tank", "Put gas on it" if (s.tank as Dictionary).is_empty() else "Change the gas", "" if (s.tank as Dictionary).is_empty() else "%d %%" % roundi(Cooking.full(s.tank) * 100.0), func(): go(["tank"]))
	if s.kind == "fire" and not s.lit and not h.r.is_empty() and s.pots.all(func(p): return p.is_empty()):
		_line("apart", "Take it apart", "", func():
			var bundles := floori(float(s.wood) / Cooking.WOOD_LASTS + 0.2)
			var r: Dictionary = h.r
			close()
			stash.laid.take(r)
			for _k in bundles:
				stash.put_down(Items.make("firewood"), player.global_position))


## What is on a burner, short.
func _about(n: int) -> String:
	var s: Dictionary = h.s
	var pot: Dictionary = s.pots[n]
	var out := "on" if s.on[n] else ""
	if not pot.is_empty():
		var foods := Cooking.food_in(pot)
		out += ("   " if out != "" else "") + Items.title(pot)
		if not foods.is_empty():
			out += ": %s, %s" % [Cooking.inside(foods[0]).to_lower(), Cooking.how_far(foods[0])]
		elif Cooking.water_in(pot) > 0.05:
			out += ": water, %d °F" % _f(Cooking.temp(pot))
	return out if out != "" else "off"


static func _f(celsius: float) -> int:
	return roundi(celsius * 1.8 + 32.0)


func _burner(n: int) -> void:
	var s: Dictionary = h.s
	var pot: Dictionary = s.pots[n]
	if s.pots.size() > 1:
		_title.text = "%s, %s" % [h.n, String(Cooking.KINDS[s.kind].names[n]).to_lower()]
	if s.kind != "fire":
		if s.on[n]:
			_line("off", "Turn it off", "", func(): hearths.turn_off(h, n))
		else:
			_line("on", "Turn it on", "", func(): _no(hearths.turn_on(h, n)))
	if not pot.is_empty():
		_pot(pot)
		_line("lift", "Take the %s off" % Items.low(Items.title(pot)), "%.1f lb" % Items.weight(pot), func():
			_keep(hearths.take_pot(h, n)))
		return
	for e: Array in _all():
		var it: Dictionary = e[0]
		if Cooking.is_pot(it.id) and Cooking.fits(s.kind, it):
			_line("p%d" % lines.size(), "Put the %s on it" % Items.low(Items.title(it)), Cooking.says(it) if not Cooking.empty(it) else _where(e[1]), func():
				hearths.put_pot(h, n, _fetch(e))
				_look_around())
	if lines.size() < 2 or (s.pots.size() == 1 and not lines.any(func(l): return String(l.id).begins_with("p"))):
		_line("none", "No pot or pan for it within reach", "", Callable())


## A pot with what is in it.
func _pot(pot: Dictionary) -> void:
	var foods := Cooking.food_in(pot)
	for f: Dictionary in foods:
		_line("f%d" % lines.size(), Cooking.inside(f), Cooking.how_far(f) if not f.has("cooked") else "%s   %d cal" % ["burnt" if f.has("burnt") else "ready", roundi(Foods.calories(f))], func(): go(["dish", pot, f]))
	var missing := Cooking.water_missing(pot)
	if "boiling" in Cooking.uses(pot):
		var room := Cooking.water_room(pot)
		if room > 0.5:
			_line("water", "Add water", "%d oz in it, %d °F%s" % [roundi(Cooking.water_in(pot)), _f(Cooking.temp(pot)), "   needs %d more" % ceili(missing) if missing > 0.5 else ""], func(): _water(pot))
	_line("food", "Add food", "" if not foods.is_empty() else "empty", func(): go(["food", pot]))
	if Cooking.water_in(pot) > 0.05:
		_line("pour", "Pour the water out", "", func():
			Items.pour_out(pot, 1.0e6)
			hearths.look())


func _water(pot: Dictionary) -> void:
	var missing := Cooking.water_missing(pot)
	var want := minf(maxf(CUP, missing), Cooking.water_room(pot))
	var got := 0.0
	for e: Array in _all():
		if got >= want - 0.05:
			break
		if Items.liquid(e[0]).k != "water" or Cooking.is_pot(e[0].id) and not Cooking.food_in(e[0]).is_empty():
			continue
		var it := _own(e)
		var g := Items.pour_out(it, want - got)
		_pour_into(pot, g)
		got += g
	if got < 0.05:
		_no("You have no water. Bottles and jugs with water work.")
		return
	bullets.noise("gulp", player.eyes(), -14.0)
	stash.carry.tell()
	hearths.look()


## Cold water makes it colder.
static func _pour_into(pot: Dictionary, oz: float) -> void:
	var t := Cooking.temp(pot)
	var was := Cooking._mass(pot)
	Items.pour_in(pot, "water", oz)
	Cooking._set_temp(pot, (t * was + Cooking.ROOM * (Cooking._mass(pot) - was)) / maxf(Cooking._mass(pot), 1.0))


## Which food to put into a pot.
func _food(pot: Dictionary) -> void:
	_title.text = "Into the %s" % Items.low(Items.title(pot))
	var seen := {}
	for e: Array in _all():
		var it: Dictionary = e[0]
		if not Foods.edible(it) or Foods.drink(it) or Foods.pack(it):
			continue
		var how := Cooking.way(it, pot, pages[-2][0] == "pan")
		if not Foods.shut(it) and (how == "" or not Cooking.cookable(it)):
			continue
		if Foods.shut(it) and not Cooking.dishes().has(it.id):
			continue
		var t: String = Items.title(it) + "|" + Foods.note(it)
		if seen.has(t):
			continue
		seen[t] = true
		var note := "still shut: open it" if Foods.shut(it) else _how(it, how)
		_line("a" + t, Items.title(it), note, func(): _add(pot, e))
	if lines.is_empty():
		_line("none", "Nothing within reach that cooks in that", "", Callable())


## "fry it 2 min", "boil it 3 min with 9 oz of water".
static func _how(it: Dictionary, how: String) -> String:
	var t: int = maxi(roundi(float(Cooking.dishes()[it.id][0][how][0]) / Cooking.PACE), 1)
	var a_bit := it.duplicate()
	a_bit["left"] = mini(Foods.portions(it), PORTIONS)
	return "%s %d min%s" % [{"b": "boils", "s": "warms", "f": "fries"}.get(how, "bakes"), t, ", %d oz water" % ceili(Cooking.thirst(a_bit) * 1.1) if how == "b" and Cooking.thirst(a_bit) > 1.0 else ""]


func _add(pot: Dictionary, e: Array) -> void:
	var it: Dictionary = e[0]
	if Foods.shut(it):
		it = _own(e)
		var place: ItemPlace = _place_of(it)
		if place != null and main.survivor.eater != null:
			_no(main.survivor.eater.use(it, place, ear))
		return
	var portions := PORTIONS
	var part: Dictionary
	if Foods.portions(it) > portions:
		var own := _own(e)
		part = Cooking.measure(own, portions)
	else:
		part = it.duplicate(true)
	var why := Cooking.why_not(part, pot)
	if why != "":
		if Foods.portions(it) > portions:
			it["left"] = Foods.portions(it) + portions
		_no(why)
		return
	if Foods.portions(part) == Foods.portions(it) and not it.has("left") or part.get("left", -1) == it.get("left", -2):
		part = _fetch(e)
	part.erase("on")
	Cooking.add(pot, part)
	bullets.noise("rustle", player.eyes(), -16.0)
	stash.carry.tell()
	_look_around()
	hearths.look()


## Where a thing is now.
func _place_of(it: Dictionary) -> ItemPlace:
	for e: Array in _all():
		if is_same(e[0], it):
			return e[1]
	return null


func _dish(pot: Dictionary, f: Dictionary) -> void:
	_title.text = Cooking.inside(f)
	_note.text = main.survivor.eater.about(f) if main.survivor.eater != null else ""
	_line("eat", Foods.verb(f), "%d cal a bite" % roundi(Foods.bite(f).kcal), func():
		_no(main.survivor.eater.use(f, ItemPlace.in_bag(stash, pot), ear)))
	_line("take", "Take it out", "%.1f lb" % Items.weight(f), func():
		ItemPlace.in_bag(stash, pot).give(f)
		_keep(f)
		hearths.look()
		back())


# ------------------------------------------------------------------ the oven

func _in_oven() -> Array:
	return stash.contents.get(h.s.get("oven_key", ""), [])


func _oven() -> void:
	var s: Dictionary = h.s
	_title.text = "%s, oven" % h.n
	if s.oven:
		_line("off", "Turn it off", "%d °F" % (roundi(_f(s.oven_t) / 5.0) * 5), func(): hearths.turn_off(h, -1))
	else:
		_line("on", "Turn it on", "bakes at %d °F" % (roundi(_f(Cooking.OVEN_HOT) / 5.0) * 5), func(): _no(hearths.turn_on(h, -1)))
	for it: Dictionary in _in_oven():
		if Cooking.is_pot(it.id):
			_line("o%d" % lines.size(), Items.title(it), _best(it), func(): go(["pan", it]))
		else:
			_line("o%d" % lines.size(), Items.title(it), Cooking.how_far(it) if Cooking.dishes().has(it.id) else "", func():
				_strike(it)
				_keep(it))
	_line("in", "Put something in", "", func(): go(["bake"]))


func _best(pan: Dictionary) -> String:
	var foods := Cooking.food_in(pan)
	return "empty" if foods.is_empty() else "%s, %s" % [Cooking.inside(foods[0]).to_lower(), Cooking.how_far(foods[0])]


func _strike(it: Dictionary) -> void:
	ItemPlace._strike(_in_oven(), it)
	stash.touched[h.s.oven_key] = true


func _bake() -> void:
	_title.text = "Into the oven"
	var pounds := Items.weight_of(_in_oven())
	for e: Array in _all():
		var it: Dictionary = e[0]
		var pan: bool = Cooking.is_pot(it.id) and ItemKinds.COOKWARE[it.id][2]
		if not pan and not (Cooking.cookable(it) and not Foods.shut(it) and Cooking.way(it, {}, true) == "O"):
			continue
		_line("i%d" % lines.size(), Items.title(it), Cooking.says(it) if pan else "bakes %d min" % maxi(roundi(float(Cooking.dishes()[it.id][0].O[0]) / Cooking.PACE), 1), func():
			if pounds + Items.weight(it) > 60.0:
				_no("The oven is full.")
				return
			var got := _fetch(e)
			got.erase("on")
			if not stash.contents.has(h.s.oven_key):
				stash.contents[h.s.oven_key] = []
			stash.contents[h.s.oven_key].append(got)
			stash.touched[h.s.oven_key] = true
			_look_around()
			back())
	if lines.is_empty():
		_line("none", "Nothing within reach that bakes", "Meat and dough need a pan", Callable())


# ------------------------------------------------------------------ gas

func _tanks() -> void:
	var s: Dictionary = h.s
	_title.text = "%s, gas" % h.n
	for e: Array in _all():
		var it: Dictionary = e[0]
		if it.id in Cooking.KINDS[s.kind].fuel:
			_line("t%d" % lines.size(), Items.title(it), "%d %%" % roundi(Cooking.full(it) * 100.0), func():
				var got := _fetch(e)
				got.erase("on")
				if not got.has("full"):
					got["full"] = 1.0
				var was: Dictionary = s.tank
				s.tank = got
				if not was.is_empty():
					_keep(was)
				_new_gas()
				back())
	if not (s.tank as Dictionary).is_empty():
		_line("off", "Take the %s off" % Items.low(Items.title(s.tank)), "%d %%" % roundi(Cooking.full(s.tank) * 100.0), func():
			var was: Dictionary = s.tank
			s.tank = {}
			Hearths.off(s)
			_keep(was)
			_new_gas()
			back())
	elif lines.is_empty():
		_line("none", "No %s within reach" % ("propane" if s.kind == "coalman" else "butane"), "", Callable())


func _new_gas() -> void:
	bullets.noise("latch", player.eyes(), -10.0)
	_look_around()
	if not h.r.is_empty():
		stash.laid.again(h.r)
	hearths.look()


# ------------------------------------------------------------------ generators

func _generator() -> void:
	var s: Dictionary = h.s
	if s.run:
		_line("stop", "Turn it off", "", func(): hearths.stop(h))
	else:
		_line("start", "Pull the cord" if s.id != "bk_generator" else "Start it", "", func():
			if s.gas <= 0.0:
				_no("There is no gas in it.")
				return
			_work(1.5, Callable(), func(): _no(hearths.start(h)))
			bullets.noise("cord", player.eyes(), -4.0))
	var room := float(Cooking.GENERATORS[s.id][1]) - float(s.gas)
	var can := stash.carry.can(true)
	if room > 0.02:
		_line("gas", "Pour gas in", "you carry none" if can.is_empty() else "%s: %.1f gal" % [Items.title(can), Items.gas(can)], func():
			if can.is_empty():
				_no("You carry no gasoline.")
				return
			if s.run:
				_no("Turn it off first: the engine is hot.")
				return
			var much := minf(Items.gas(can), room)
			_tool.stream = CarSound.get_sound("pour")
			_tool.play()
			_work(much / 0.45, func(dt: float) -> bool:
				var g := Items.pour_out(can, minf(dt * 0.45, float(Cooking.GENERATORS[s.id][1]) - float(s.gas)) * Items.OZ) / Items.OZ
				s.gas = float(s.gas) + g
				return g > 0.0001, func(): stash.carry.tell()))
	var empty := stash.carry.can(false)
	if s.gas > 0.05 and not s.run and not empty.is_empty():
		_line("drain", "Drain the gas", "into the %s" % Items.low(Items.title(empty)), func():
			_tool.stream = CarSound.get_sound("pour")
			_tool.play()
			_work(minf(float(s.gas), Items.room(empty, "gas") / Items.OZ) / 0.45, func(dt: float) -> bool:
				var g := Items.pour_in(empty, "gas", minf(dt * 0.45, s.gas) * Items.OZ) / Items.OZ
				s.gas = maxf(float(s.gas) - g, 0.0)
				return g > 0.0001, func(): stash.carry.tell()))
	var names := hearths.powers(h)
	_line("powers", "Powers " + (", ".join(names).to_lower() if not names.is_empty() else "nothing yet"), "reaches 80 feet", Callable())


func _work(seconds: float, each: Callable, done: Callable) -> void:
	busy = {"left": seconds, "whole": maxf(seconds, 0.01), "each": each, "done": done}


func _no(why: String) -> void:
	if why != "":
		_why = why
		_why_left = 3.0
		_paint()


# ------------------------------------------------------------------ buttons

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if main.survivor != null and main.survivor.eater != null and not main.survivor.eater.doing.is_empty():
		return                               # (Eater hears of the buttons)
	get_viewport().set_input_as_handled()
	if not busy.is_empty():
		if event.is_action_pressed("menu_no") and (busy.each as Callable).is_valid():
			busy.left = 0.0                  # enough gas
		return
	if event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_LEFT_Y:
			if absf(event.axis_value) < 0.35:
				_stick = false
			elif absf(event.axis_value) > 0.6 and not _stick:
				_stick = true
				step(1 if event.axis_value > 0.0 else -1)
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed:
			_tap(event.position)
	elif event.is_action_pressed("menu_no"):
		back()
	elif event.is_action_pressed("menu_yes"):
		pick()
	elif event.is_action_pressed("menu_down", true):
		step(1)
	elif event.is_action_pressed("menu_up", true):
		step(-1)


func step(by: int) -> void:
	if not lines.is_empty():
		picked = posmod(picked + by, lines.size())
		_paint()


## Does what the picked line says.
func pick(id := "") -> void:
	if id != "":
		picked = maxi(lines.find_custom(func(l): return l.id == id), 0)
	if picked >= lines.size() or not (lines[picked].do as Callable).is_valid():
		return
	_why_left = 0.0
	(lines[picked].do as Callable).call()
	if is_open():
		refresh()


func _tap(at: Vector2) -> void:
	for row in _list.get_children():
		if (row as Control).get_global_rect().grow(3).has_point(at):
			picked = int(row.get_meta("line"))
			pick()
			return
	if not _menu.get_global_rect().has_point(at):
		back()


# ------------------------------------------------------------------ how it looks

func _paint() -> void:
	if _why_left > 0.0:
		_note.text = _why
	_note.add_theme_color_override("font_color", SurvivorHud.BAD if _why_left > 0.0 else CarMenu.NOTE)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var from := clampi(picked - ROWS / 2, 0, maxi(lines.size() - ROWS, 0))
	for q in range(from, mini(from + ROWS, lines.size())):
		var l: Dictionary = lines[q]
		var able: bool = (l.do as Callable).is_valid()
		var row := PanelContainer.new()
		row.set_meta("line", q)
		row.add_theme_stylebox_override("panel", CarMenu.line_box(q == picked, 14, 6))
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 20)
		row.add_child(box)
		for k in 2:
			var t: Label = CarMenu.label(box, 28 if k == 0 else 23, (CarMenu.PICKED if q == picked else CarMenu.PLAIN if able else DIM) if k == 0 else (CarMenu.PICKED if q == picked else CarMenu.NOTE))
			t.text = l.t if k == 0 else l.n
			if k == 0:
				t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else:
				t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_list.add_child(row)
	_more.visible = lines.size() > ROWS
	_more.text = "%d of %d" % [picked + 1, lines.size()]
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = "%s   Select      %s   %s" % ["A" if pad else "E", "B" if pad else "Esc", "Back" if pages.size() > 1 else "Close"]
	_menu.reset_size()


func _build() -> void:
	_menu = PanelContainer.new()
	_menu.visible = false
	_menu.add_theme_stylebox_override("panel", CarMenu.panel())
	_menu.custom_minimum_size = Vector2(720, 0)
	_menu.anchor_left = 0.97
	_menu.anchor_right = 0.97
	_menu.anchor_top = 0.5
	_menu.anchor_bottom = 0.5
	_menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_menu)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	_menu.add_child(col)
	_title = CarMenu.label(col, 32, Color(0.97, 0.95, 0.90))
	_note = CarMenu.label(col, 23, CarMenu.NOTE)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD
	_note.custom_minimum_size.x = 680
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.custom_minimum_size.y = 12
	_bar.visible = false
	col.add_child(_bar)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 5)
	col.add_child(_list)
	_more = CarMenu.label(col, 19, DIM)
	_hint = CarMenu.label(col, 20, Color(0.75, 0.73, 0.68))
	ear = Ear.new()
	ear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ear.done = func():
		_look_around()
		hearths.look()
		if is_open():
			refresh()
	_menu.add_child(ear)
	_tool = AudioStreamPlayer.new()
	_tool.volume_db = -12.0
	add_child(_tool)
