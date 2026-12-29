class_name FishTest
extends Node
## Automated checks of fishing (Fish, FishList, Tackle, PlayerRod):
##   godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0 --fish=rules    every fish has a model, a size, stars and a water; who bites where; food, tackle, loot
##   ... --radius=1 --fish=1 --at=-85.5935,44.7755      in the game: cast, wait, hook, fight, keep, let go, cut up, snap, from a boat
##   ... --fish=sheet --shot=out.png       pictures of all fish and all tackle (without --headless)
##   ... --fixed-fps 60 ... --radius=1 --fish=views --shot=out.png --at=...      the rod in the hands, a bite, a fight, the card

var main: Node
var player: Player
var carry: Carry
var rod: PlayerRod
var good := 0
var bad := 0


func _check(what: String, ok: bool, more := "") -> void:
	print("FISH %s: %s%s" % ["ok  " if ok else "FAIL", what, "   (%s)" % more if more != "" else ""])
	if ok:
		good += 1
	else:
		bad += 1


func run(main_: Node, args: Dictionary) -> void:
	main = main_
	player = main.player
	carry = main.carry
	rod = player.rod
	rod.rng.seed = 5
	var path: String = args.get("path", "fish.png")
	match String(args.fish):
		"rules":
			_kinds()
			_sizes()
			_places()
			_odds()
			_food()
			_tackle()
			_loot()
		"sheet":
			await _sheet(path)
		"views":
			await _views(path)
		_:
			await _game()
	print("FISH %d ok, %d failed" % [good, bad])
	get_tree().quit(1 if bad > 0 else 0)


# ------------------------------------------------------------------ rules

func _all() -> Array:
	return FishList.ALL.keys() + FishList.LEGENDS.keys()


func _kinds() -> void:
	var trouble := []
	var names := {}
	var most := 0
	for sp: String in _all():
		var r := Fish.row(sp)
		if r.size() != 14 or names.has(r[0]) or not (r[1] < r[2] and r[2] < r[3]) or not (r[6] < r[7]) or r[12] < 0.0 or r[12] > 1.0:
			trouble.append(sp + " row")
			continue
		names[r[0]] = 1
		if not FishModel.SHAPES.has(FishModel.LIKE.get(r[9], r[9])):
			trouble.append("%s shape %s" % [sp, r[9]])
			continue
		for b in String(r[8]):
			if not "wmidkSPCJRTF".contains(b):
				trouble.append("%s bait %s" % [sp, b])
		var colors := String(r[10]).split(" ")
		if colors.size() != 4 or Array(colors).any(func(c): return c.length() != 6 or not Color.html_is_valid(c)):
			trouble.append("%s colors" % sp)
		if FishList.ALL.has(sp):
			if not r[13] in ["", "north", "south", "up"]:
				trouble.append("%s region" % sp)
			for part: String in String(r[5]).split(" "):
				if not Fish.WATERS.has(part[0]) or float(part.substr(1)) <= 0.0:
					trouble.append("%s water %s" % [sp, part])
		var it := {"id": Fish.ID, "sp": sp, "in": r[2], "lb": Fish.pounds(sp, r[2]), "q": 2, "born": 0.0}
		var look := ItemLooks.of(it)
		var box: AABB = look.box
		var long := float(r[2]) * FishModel.INCH
		most = maxi(most, (look.buf.idx as PackedInt32Array).size() / 3)
		if absf(box.get_longest_axis_size() - long) > long * 0.14 or box.position.y < -0.002:
			trouble.append("%s looks %s, not %.2f" % [sp, box.size, long])
	_check("every fish is whole", trouble.is_empty(), "%d real kinds, %d made up, at most %d triangles %s" % [FishList.ALL.size(), FishList.LEGENDS.size(), most, trouble])


func _sizes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var trouble := []
	var count := [0, 0, 0]
	var best := [0, 0, 0]
	for sp: String in _all():
		var seen := {}
		var by := [0.0, 0.0, 0.0]
		var n := [0, 0, 0]
		for k in 400:
			var it := Fish.one(sp, rng)
			seen["%s %s" % [it["in"], it.lb]] = 1
			count[it.q] += 1
			n[it.q] += 1
			by[it.q] += it.lb
			best[Fish.one(sp, rng, 1.0).q] += 1
			if it["in"] > float(Fish.row(sp)[3]) * 1.02 or it.lb <= 0.0 or (Fish.record(sp) > 0.0 and it.lb > Fish.record(sp) * 1.2):
				trouble.append("%s %s" % [sp, it])
		if n.has(0) or float(Fish.row(sp)[2]) > 2.0 and (by[0] / n[0] >= by[1] / n[1] or by[1] / n[1] >= by[2] / n[2]):
			trouble.append("%s stars %s" % [sp, n])
		if seen.size() < 10:
			trouble.append("%s only %d sizes" % [sp, seen.size()])
	var all := float(count[0] + count[1] + count[2])
	_check("one to three stars by size", trouble.is_empty(), str(trouble.slice(0, 5)))
	_check("three stars are few", count[2] / all > 0.05 and count[2] / all < 0.16 and count[0] > count[1], "%d, %d, %d %%; with all luck %d, %d, %d %%" % ([0, 1, 2].map(func(q): return roundi(count[q] / all * 100.0)) + [0, 1, 2].map(func(q): return roundi(best[q] / all * 100.0))))
	var w := Fish.pounds("walleye", 20.0)
	_check("a walleye of 20 inches weighs about 3 pounds", w > 2.4 and w < 3.6, "%.2f" % w)
	for e: Array in [["bluegill", 8.0, 0.35, 0.6], ["northern_pike", 30.0, 5.5, 9.0], ["largemouth_bass", 15.0, 1.4, 2.4], ["yellow_perch", 9.0, 0.2, 0.45], ["creek_chub", 6.0, 0.05, 0.13], ["american_eel", 26.0, 0.8, 2.0], ["grass_pickerel", 9.0, 0.12, 0.3], ["channel_catfish", 20.0, 2.6, 5.0]]:
		var lb := Fish.pounds(e[0], e[1])
		_check("%s of %d inches" % [e[0], e[1]], lb > e[2] and lb < e[3], "%.2f lb" % lb)


func _water(w: String, ft: float, lon := -84.5, lat := 43.0) -> Dictionary:
	return {"w": w, "ft": ft, "lon": lon, "lat": lat, "north": lat > 43.8, "up": Fish.upper(lon, lat)}


func _top(p: Dictionary, bait: String, n := 5) -> Array:
	var all := Fish.around(p, bait)
	var ids := all.keys()
	ids.sort_custom(func(a, b): return all[a] > all[b])
	return ids.slice(0, n)


func _places() -> void:
	for e: Array in [[-87.4, 46.6, "S"], [-86.3, 43.1, "M"], [-85.6, 45.0, "M"], [-83.3, 45.1, "H"], [-83.3, 41.8, "E"], [-82.7, 42.5, "C"], [-83.1, 42.3, "C"], [-82.45, 43.1, "H"], [-87.0, 45.7, "M"], [-84.6, 45.9, "H"]]:
		_check("%.1f, %.1f" % [e[0], e[1]], Fish.great_lake(e[0], e[1]) == e[2], Fish.WATERS[Fish.great_lake(e[0], e[1])])
	var trouble := []
	for sp: String in FishList.ALL:
		var ok := false
		for w: String in Fish.WATERS:
			for spot: Array in [[-84.5, 42.5], [-84.5, 44.8], [-87.5, 46.6]]:
				for b in String(Fish.row(sp)[8]):
					for ft: float in [3.0, 20.0, 90.0, 300.0]:
						ok = ok or Fish.around(_water(w, ft, spot[0], spot[1]), b).has(sp)
		if not ok:
			trouble.append(sp)
	_check("every real one can be caught somewhere", trouble.is_empty(), str(trouble))
	trouble = []
	for sp: String in FishList.LEGENDS:
		for e: Array in Fish.row(sp)[5]:
			var p := {"w": String(e[0])[0], "lon": (e[1] + e[2]) * 0.5, "lat": (e[3] + e[4]) * 0.5, "ft": 20.0}
			if not sp in Fish.legends(p, String(Fish.row(sp)[8])[0]):
				trouble.append(sp)
	_check("and every made up one", trouble.is_empty(), str(trouble))
	for e: Array in [["Lake Superior, 100 ft, a spoon", _water("S", 100.0, -87.4, 46.6), "P", "lake_trout"], ["a pond, worms", _water("p", 6.0), "w", "bluegill"], ["Lake Erie, minnows", _water("E", 25.0, -83.3, 41.8), "m", "walleye"],
			["a stream in the north, flies", _water("s", 2.0, -84.7, 44.7), "F", "brook_trout"], ["a lake, a rubber worm", _water("l", 8.0), "R", "largemouth_bass"], ["a river, hot dogs", _water("r", 10.0), "k", "channel_catfish"], ["Lake Michigan, a spoon", _water("M", 60.0, -86.4, 43.2), "P", "chinook_salmon"]]:
		var top := _top(e[1], e[2])
		_check(e[0], e[3] in top.slice(0, 3), "%s; a bite every %.0f s" % [", ".join(top), Fish.patience(e[1], e[2])])


func _odds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var p := _water("l", 12.0, -85.5, 44.9)
	var strange := 0
	var kinds := {}
	var big := 0
	for k in 20000:
		var sp := Fish.who(p, "w", rng)
		strange += int(Fish.legend(sp))
		kinds[sp] = 1
		big += int(Fish.record(sp) > 0.0)
	_check("made up ones are super rare", strange > 30 and strange < 120, "1 in %d" % (20000 / maxi(strange, 1)))
	_check("many kinds in one lake", kinds.size() > 25, "%d kinds, %d %% of them worth keeping" % [kinds.size(), big / 200])
	_check("nobody bites on land", Fish.patience({"w": "x", "ft": 3.0, "lon": 0.0, "lat": 0.0, "north": false, "up": false}, "w") == INF)


func _food() -> void:
	var it := {"id": Fish.ID, "sp": "walleye", "in": 22.0, "lb": 4.2, "q": 1, "born": Foods.clock}
	_check("weighs what it weighs", is_equal_approx(Items.weight(it), 4.2) and Items.title(it) == "Walleye" and Items.note(it).begins_with("22 in, 4.2 lb"), "%s, %s" % [Items.title(it), Items.note(it)])
	_check("it says what it is", Stars.about(it).contains("★★☆ Good size") and Foods.about(it).contains("17.2 lb"), Stars.about(it) + "; " + Foods.about(it))
	_check("raw and fresh", Foods.raw(it) and Foods.stage(it) == 0 and Foods.edible(it) and Foods.verb(it) == "Cut into fillets")
	var cuts := Fish.fillets(it)
	_check("fillets", cuts.size() == 3 and Items.weight_of(cuts) > 1.6 and Items.weight_of(cuts) < 1.9 and Items.title(cuts[0]) == "Walleye fillet", "%d of %.2f lb, %d calories" % [cuts.size(), cuts[0].lb, Foods.calories(cuts[0])])
	_check("as much to eat as before", absf(Foods.calories(it) - cuts.reduce(func(sum, f): return sum + Foods.calories(f), 0.0)) < 40.0)
	var pan := Items.make("frying_pan")
	_check("too long for a pan", Cooking.why_not(it, pan).contains("fillets") and Cooking.why_not(cuts[0], pan) == "", Cooking.why_not(it, pan))
	for f: Dictionary in cuts.slice(0, 2):
		Cooking.add(pan, f)
	_check("two pieces stay two", Cooking.food_in(pan).size() == 2)
	var said := []
	for k in 200:
		if not cuts[0].has("cooked"):
			Cooking._cook(cuts[0], "f", 180.0, false, 0.2, 1.0, pan, said)
	_check("fried walleye", Items.title(cuts[0]) == "Fried walleye" and not Foods.raw(cuts[0]) and Items.weight(cuts[0]) < 0.6 and Items.weight(cuts[0]) > 0.4, "%s, %.2f lb, %s" % [Items.title(cuts[0]), Items.weight(cuts[0]), Items.note(cuts[0])])
	var before := Foods.clock
	Foods.clock += Foods.DAY * 0.5
	_check("a fish left out rots", Foods.stage(it) == 2)
	Foods.clock = before
	var small := {"id": Fish.ID, "sp": "emerald_shiner", "in": 3.1, "lb": 0.008, "q": 1, "born": 0.0}
	_check("a small one is bait", Tackle.bait_of(small) == "m" and not Fish.cuts(small) and Tackle.bait_of(it) == "", Items.note(small))
	var again: Dictionary = JSON.parse_string(JSON.stringify(it))
	_check("it can be written down", Items.title(again) == "Walleye" and is_equal_approx(Items.weight(again), 4.2))


func _tackle() -> void:
	var trouble := []
	for id: String in Tackle.ALL:
		if id in ["fish", "fish_cut"]:
			continue
		var it := Items.make(id, {"v": 1})
		var box: AABB = ItemLooks.of(it).box
		if not Items.known(id) or Tackle.about(it) == "" or box.size.length() < 0.015 or box.size.length() > 2.2 or box.position.y < -0.003:
			trouble.append("%s %s" % [id, box])
	for id: String in Tackle.ROD.keys() + Tackle.SPOOLS + Tackle.BAITS.keys() + Tackle.LURES.keys() + Tackle.BOXES + Tackle.FROM_KITCHEN.keys() + Tackle.ABOUT.keys():
		if not Items.known(id):
			trouble.append(id + " is not known")
	for id: String in Tackle.BOXES:
		var box := Items.make(id)
		for what: String in ["fish_hooks", "crankbait", "nightcrawlers", "fishing_line"]:
			if Items.no_room(box, Items.make(what)) != "":
				trouble.append("%s not into %s" % [what, id])
		if Items.no_room(box, Items.make("fishing_rod")) == "":
			trouble.append("a rod into " + id)
	_check("tackle", trouble.is_empty(), "%d rods, %d lures, %d boxes %s" % [Tackle.ROD.size(), Tackle.LURES.size(), Tackle.BOXES.size(), trouble])
	var have := [Items.make("bread"), Items.make("crankbait", {"q": 0}), Items.make("crankbait", {"q": 2}), Items.make("nightcrawlers", {"n": 3}), Items.make("hammer"), Items.make("canned_corn")]
	var some := Tackle.choices(have)
	_check("what goes on a hook", some.size() == 3 and some[0].id == "nightcrawlers" and some[2].id == "crankbait" and some[2].q == 2, str(some.map(func(o): return o.id)))
	var r := Items.make("fishing_rod", {"line": 0})
	_check("line runs out", Items.note(r).begins_with("no line"), Items.note(r))
	Tackle.wind(r, Items.make("braided_line"))
	_check("and a spool brings it back", Tackle.line(r) == Tackle.LINE and is_equal_approx(Tackle.holds(r), 16.0), Items.note(r))


func _loot() -> void:
	var found := {}
	for k in 400:
		for e: Array in [["garage shelves", "garage", "garage"], ["shelf", "sb_store", "x"], ["cooler", "sb_store", "x"], ["tackle box", "shed", "tackle_box"], ["wall shelves", "gp_floor", "gp_shelf_hunt"], ["dome tent", "tent", "x"]]:
			var c := {"key": "fishtest/%s/%d" % [e[0], k], "name": e[0], "room": e[1], "design": e[2], "lb": 80.0}
			var list := []
			GearLoot.put_in(c, list)
			for it: Dictionary in Items.all_in(list):
				if not Items.known(it.id):
					_check("known " + it.id, false)
				found[it.id] = int(found.get(it.id, 0)) + 1
		for o: Dictionary in BoatState.afloat("fish %d" % k, "jon", 0, "dock").trunk:
			for it: Dictionary in Items.all_in([o]):
				found[it.id] = int(found.get(it.id, 0)) + 1
	var missing := Tackle.ALL.keys().filter(func(id): return not found.has(id) and not id in ["fish", "fish_cut"])
	_check("everything can be found", missing.is_empty(), "missing %s; %d rods, %d boxes in 2,800 places" % [missing, Tackle.RODS.reduce(func(s, id): return s + int(found.get(id, 0)), 0), Tackle.BOXES.reduce(func(s, id): return s + int(found.get(id, 0)), 0)])
	var ids := carry.every().map(func(it): return it.id)
	_check("everybody starts with a pole, hooks and worms", ["cane_pole", "fish_hooks", "nightcrawlers"].all(func(id): return id in ids), str(ids))


# ------------------------------------------------------------------ in the game

func _until(ok: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if ok.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return ok.call()


func _wait(s: float) -> void:
	await _until(func(): return false, s)


func _press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.1)


## Puts the player at the edge of water at least so deep a cast away. Returns whether there is any.
func _shore(feet := 3.0, throw := 7.0) -> bool:
	var world: WorldStreamer = main.streamer
	var from := world.to_world(player.global_position)
	var why := [0, 0, 0, 0]
	var deepest := 0.0
	for ring in 80:
		for k in 24:
			var w := from + Vector2.from_angle(TAU * k / 24.0) * (ring * 8.0 + 4.0)
			if not Fish.wet(world, w).is_empty() or not world.has_surface(w):
				continue
			for q in 12:
				var d := Vector2.from_angle(TAU * q / 12.0)
				if Fish.wet(world, w + d * 3.0).is_empty():
					continue
				var p := Fish.place(world, w + d * throw)
				deepest = maxf(deepest, p.get("ft", 0.0))
				if p.is_empty() or p.ft < feet:
					why[0] += 1
					continue
				var ground := world.surface_at(w, INF)
				var wet := Fish.wet(world, w + d * 3.0)
				if ground.is_empty() or ground[1].y < 0.85 or float(ground[0]) - wet[0] > 2.5 or float(ground[0]) < wet[0]:
					why[1] += 1
					continue
				var at := world.to_scene(w, float(ground[0]) + 0.1)
				if not player.fits(at):
					why[2] += 1
					continue
				player.set_flying(false)
				player.velocity = Vector3.ZERO
				player.global_position = at
				player.set_look(atan2(-d.x, d.y), -0.12)
				return true
	print("no shore: ", why, " deepest ", deepest)
	return false


func _cast(power := 0.9) -> bool:
	await _until(func(): return rod._raise >= 0.95 and rod.state == PlayerRod.IDLE, 5.0)
	Input.action_press("fire")
	await _until(func(): return rod.state == PlayerRod.CHARGE and rod._t >= PlayerRod.CHARGES * power, 3.0)
	Input.action_release("fire")
	return await _until(func(): return rod.state in [PlayerRod.WAIT, PlayerRod.BACK], 4.0) and rod.state == PlayerRod.WAIT


## Plays the fish as somebody would who looks at the bar. True if it is landed.
func _play(seconds := 150.0) -> bool:
	var t := 0.0
	while t < seconds and rod.state == PlayerRod.FIGHT:
		var reel := rod.tension < (0.62 if rod.running else 0.80)
		var give := rod.tension > 0.88
		if reel and not give:
			Input.action_press("fire")
		else:
			Input.action_release("fire")
		if give:
			Input.action_press("aim")
		else:
			Input.action_release("aim")
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.action_release("fire")
	Input.action_release("aim")
	return rod.state == PlayerRod.SHOW


func _strike() -> void:
	Input.action_press("fire")
	await _until(func(): return rod.state != PlayerRod.BITE, 1.0)
	Input.action_release("fire")
	await get_tree().process_frame


func _put_on(sp: String, inches: float) -> void:
	rod.fish = {"id": Fish.ID, "sp": sp, "in": inches, "lb": snappedf(Fish.pounds(sp, inches), 0.01), "q": Fish.stars(sp, inches), "born": Foods.clock}


func _game() -> void:
	player.skills.still = false
	main.survivor.live = false
	await _wait(1.5)
	if not _shore():
		_check("there is a shore", false)
		return
	await _wait(1.0)
	carry.begin()
	var p := Fish.place(main.streamer, main.streamer.to_world(player.global_position - player.global_basis.z * 7.0))
	_check("at the water", not p.is_empty(), "%s, %.0f ft deep" % [Fish.WATERS.get(p.get("w", ""), "?"), p.get("ft", 0.0)])
	# The rod is the last thing before the empty hands.
	for k in 8:
		if not rod.out:
			await _press(JOY_BUTTON_DPAD_RIGHT)
	_check("D-pad right takes out the pole", rod.out and rod.item.id == "cane_pole" and not player.axe.out)
	_check("worms are on the hook", rod.bait.get("id", "") == "nightcrawlers", rod.bait_says())
	var on_water := await _cast()
	_check("a cast lands on the water", on_water, "%.1f m out" % PlayerRod._flat(rod.end - rod._tip()).length())
	var bit := await _until(func(): return rod.state == PlayerRod.BITE, 180.0)
	_check("something bites", bit, "%s after %.0f s, usually %.0f" % [Fish.title(rod.fish) if bit else "nothing", rod._t if not bit else 0.0, rod._mean])
	if not bit:
		return
	_put_on("bluegill", 8.8)
	await _strike()
	_check("the hook is set", rod.state == PlayerRod.FIGHT)
	var worms := carry.count("nightcrawlers")
	var got := await _play(60.0)
	_check("a bluegill comes to the shore", got and rod.fish.q == 2, "%s" % rod.fish)
	_check("it took the worm", carry.count("nightcrawlers") == worms - 1)
	_check("the card is there", main.fishing_hud._card.visible and main.fishing_hud._title.text == "Bluegill", "%s / %s / %s" % [main.fishing_hud._stars.text, main.fishing_hud._size.text, main.fishing_hud._more.text.replace("\n", " ")])
	_check("fishing is learned", player.skills.points.fishing > 10.0, "%.0f points" % player.skills.points.fishing)
	await _wait(0.6)
	Input.action_press("fire")
	await _wait(0.1)
	Input.action_release("fire")
	await _wait(0.1)
	var mine := carry.list.filter(func(it): return Fish.whole(it))
	_check("RT keeps it", mine.size() == 1 and mine[0].sp == "bluegill" and rod.state == PlayerRod.IDLE)
	# A better one, let go.
	await _cast()
	rod.sure = true
	await _until(func(): return rod.state == PlayerRod.BITE, 10.0)
	_put_on("largemouth_bass", 15.0)
	await _strike()
	rod.sure = false
	got = await _play(90.0)
	_check("a bass of 15 inches on a cane pole", got, "%.0f s" % rod.lasts() if got else str(rod.state))
	await _wait(0.3)
	await _press(JOY_BUTTON_B)
	_check("B lets it go", rod.state == PlayerRod.IDLE and carry.list.filter(func(it): return Fish.whole(it)).size() == 1 and rod.log.has("largemouth_bass"))
	# Nobody reacts.
	await _cast()
	rod.sure = true
	await _until(func(): return rod.state == PlayerRod.BITE, 10.0)
	rod.sure = false
	await _until(func(): return rod.state != PlayerRod.BITE, 5.0)
	_check("who sleeps loses it", rod.state in [PlayerRod.BACK, PlayerRod.WAIT, PlayerRod.IDLE] and rod.fish.is_empty())
	Input.action_press("aim")
	await _until(func(): return rod.state == PlayerRod.IDLE, 20.0)
	Input.action_release("aim")
	_check("LT brings the line in", rod.state == PlayerRod.IDLE)
	# A lure and a spinning rod, and the line snaps when one only pulls.
	carry.list.append_array([Items.make("fishing_rod"), Items.make("crankbait"), Items.make("jig")])
	carry.tell()
	await _wait(0.1)
	_check("the better rod is taken", rod.item.id == "fishing_rod")
	for k in 6:
		if rod.bait.id != "crankbait":
			await _press(JOY_BUTTON_B)
	_check("B changes the lure", rod.bait.id == "crankbait", rod.bait_says())
	if await _cast(0.45):
		Input.action_press("fire")
		await _wait(0.8)
		Input.action_release("fire")
		_check("RT reels a lure in", rod.state in [PlayerRod.WAIT, PlayerRod.BITE])
		rod._to(PlayerRod.BITE)
		_put_on("muskellunge", 48.0)
		rod._was_down = false
		await _strike()
		_check("a muskie is on", rod.state == PlayerRod.FIGHT, "pulls %.2f, tired in %.0f s" % [rod.strength(), rod.lasts()])
		Input.action_press("fire")
		await _until(func(): return rod.state != PlayerRod.FIGHT, 20.0)
		Input.action_release("fire")
		_check("who only pulls loses the lure", not carry.has("crankbait") and Tackle.line(rod.item) == Tackle.LINE - 1, "line %d" % Tackle.line(rod.item))
	else:
		_check("the cast with a lure", false)
	# How often a good player lands what is on the line.
	var tally := []
	for e: Array in [["fishing_rod", "walleye", 21.0], ["fishing_rod", "northern_pike", 30.0], ["fishing_rod", "chinook_salmon", 34.0], ["lake_rod", "lake_sturgeon", 60.0], ["cane_pole", "yellow_perch", 8.0], ["fly_rod", "brook_trout", 11.0]]:
		carry.list = carry.list.filter(func(it): return not Tackle.is_rod(it.id)) + [Items.make(e[0])]
		if not carry.has("jig"):
			carry.list.append(Items.make("jig"))
		carry.tell()
		await _wait(0.1)
		if not rod.out:
			player.take(rod)
		await _until(func(): return rod._raise >= 0.95, 3.0)
		if not await _cast(0.5):
			_check("cast for " + e[1], false)
			continue
		rod._to(PlayerRod.BITE)
		_put_on(e[1], e[2])
		rod._was_down = false
		await _strike()
		var frames := Engine.get_process_frames()
		var ok := await _play(200.0)
		tally.append("%s %s in %.0f s" % [e[1], "landed" if ok else "lost", (Engine.get_process_frames() - frames) / 60.0])
		if ok:
			await _wait(0.6)
			if e[1] == "lake_sturgeon":
				Input.action_press("fire")
				await _wait(0.1)
				Input.action_release("fire")
				await _wait(0.1)
				var near: Array = main.searcher.stash.laid.near(player.global_position, 4.0)
				_check("a big one lies at the feet", near.any(func(n): return Fish.whole(n[0].it)), "%.0f lb" % Fish.pounds("lake_sturgeon", 60.0))
			else:
				rod.release()
		else:
			rod._stop()
	_check("with patience most are landed", tally.filter(func(x): return x.contains("landed")).size() >= 5, "; ".join(tally))
	# Cut one up.
	main.survivor.live = false
	var fish := mine[0] as Dictionary
	_check("a fish is in the bag", carry.has("fish"))
	carry.list.append(Items.make("fillet_knife"))
	var from := ItemPlace.hands(main.searcher.stash)
	from.give(fish)
	for f: Dictionary in Fish.fillets(fish):
		from.add(f)
	_check("fillets in the bag", carry.count("fish_cut") == 2)
	# On the disk.
	var was: Dictionary = JSON.parse_string(JSON.stringify(rod.save()))
	var n: int = rod.log.size()
	rod.restore(was)
	_check("the best ones are remembered", rod.log.size() == n and n >= 5 and rod.log.bluegill.lb > 0.2, "%d kinds" % n)
	rod.put(false)
	await _wait(0.2)
	_check("nothing is left in the water", not rod._line.visible and not rod._float.visible and not rod._shown.visible)
	await _boat()


func _boat() -> void:
	var b: Vehicle = null
	await _press(JOY_BUTTON_DPAD_UP)
	await _wait(1.0)
	for v: Vehicle in get_tree().get_nodes_in_group("vehicles"):
		if v is Boat and (b == null or v.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position)):
			b = v
	if b == null:
		_check("there is a boat", false)
		return
	# Out on the water.
	var world: WorldStreamer = main.streamer
	var ahead := -player.global_basis.z
	var at := Vector3.INF
	for k in range(6, 60):
		var s := player.global_position + ahead * k
		if [Vector3.ZERO, ahead * 5.0, player.global_basis.x * 4.0, -player.global_basis.x * 4.0].all(func(o): return Fish.place(world, world.to_world(s + o)).get("ft", 0.0) > 2.0):
			at = s
			break
	if at == Vector3.INF:
		_check("open water for a boat", false)
		return
	at.y = Fish.wet(world, world.to_world(at))[0] + 0.1
	b.global_position = at
	b.linear_velocity = Vector3.ZERO
	player.global_position = at + Vector3.UP
	player.get_on(b)
	await _wait(2.5)
	carry.list = carry.list.filter(func(it): return not Tackle.is_rod(it.id)) + [Items.make("fishing_rod"), Items.make("jig")]
	carry.tell()
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_check("a rod in a boat", player.vehicle == b and rod.out and rod.usable(), "%s, %.1f m/s" % [b.name, b.speed])
	var there := b.global_position
	var ok := await _cast(0.5)
	_check("a cast from a boat", ok)
	if ok:
		rod._to(PlayerRod.BITE)
		_put_on("smallmouth_bass", 14.0)
		rod._was_down = false
		await _strike()
		_check("a bass beside the boat", await _play(120.0))
		await _wait(0.6)
		rod.keep()
		_check("into the bag", carry.has("fish"))
	_check("the boat stays", b.global_position.distance_to(there) < 8.0, "%.1f m" % b.global_position.distance_to(there))
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_check("and away again", not rod.out)


# ------------------------------------------------------------------ pictures

func _stage() -> Array:
	main.hud.visible = false
	for n: Node in main.get_children():
		if n is CanvasLayer:
			n.visible = false
	var root := Node3D.new()
	main.add_child(root)
	root.global_position = player.global_position + Vector3(0, 60, 0)
	var cam := Camera3D.new()
	cam.fov = 34.0
	root.add_child(cam)
	cam.make_current()
	var p := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(60, 60)
	p.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.40, 0.45, 0.48)
	mat.roughness = 1.0
	p.material_override = mat
	root.add_child(p)
	return [root, cam]


func _show(root: Node3D, mesh: Mesh, at: Transform3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Laid.material({"mat": null, "buf": 1}, "out")
	m.transform = at
	root.add_child(m)


func _save(path: String, name_: String) -> void:
	get_viewport().scaling_3d_scale = 1.0
	for _i in 3:
		await get_tree().process_frame
		if not RenderingServer.render_loop_enabled:
			RenderingServer.force_draw()
	var to := path.get_basename() + "_" + name_ + "." + path.get_extension()
	get_viewport().get_texture().get_image().save_png(to)
	print("Saved ", to)
	get_viewport().scaling_3d_scale = 0.25 if RenderingServer.render_loop_enabled else 1.0


## All fish at the same length, side by side, then some as large as they are, then the tackle.
func _sheet(path: String) -> void:
	RenderingServer.render_loop_enabled = false
	var st := _stage()
	var root: Node3D = st[0]
	var cam: Camera3D = st[1]
	var pages := [_all().slice(0, 60), _all().slice(60, 120), _all().slice(120)]
	for q in pages.size():
		var holder := Node3D.new()
		root.add_child(holder)
		for k in pages[q].size():
			var kit := FurnitureKit.new()
			FishModel.draw(kit, pages[q][k], float(Fish.row(pages[q][k])[2]))
			var size := 0.40 / (float(Fish.row(pages[q][k])[2]) * FishModel.INCH)
			var at := Vector3(-1.75 + 0.5 * (k % 8), 0.15, -0.98 + 0.28 * (k / 8))
			_show(holder, kit.main.mesh(), Transform3D(Basis(Vector3.RIGHT, -PI * 0.42).scaled(Vector3.ONE * size), at))
			var l := Label3D.new()
			l.text = Fish.name_of(pages[q][k])
			l.font_size = 22
			l.pixel_size = 0.0014
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position = at + Vector3(0, -0.02, 0.115)
			holder.add_child(l)
		cam.look_at_from_position(root.global_position + Vector3(0, 4.3, 0.9), root.global_position + Vector3(0, 0, 0.05))
		await _save(path, "fish%d" % (q + 1))
		holder.free()
	var holder := Node3D.new()
	root.add_child(holder)
	var x := -2.2
	var z := -1.35
	var row := 0.0
	for sp: String in ["emerald_shiner", "bluegill", "yellow_perch", "largemouth_bass", "walleye", "channel_catfish", "northern_pike", "longnose_gar", "chinook_salmon", "common_carp", "muskellunge", "lake_sturgeon"]:
		var look := ItemLooks.of(Fish.one(sp, rod.rng).merged({"in": Fish.row(sp)[2]}, true))
		var box: AABB = look.box
		if x + box.size.x > 2.2:
			x = -2.2
			z += row + 0.12
			row = 0.0
		_show(holder, look.mesh, Transform3D(Basis.IDENTITY, Vector3(x + box.size.x * 0.5, 0, z + box.size.z * 0.5)))
		x += box.size.x + 0.12
		row = maxf(row, box.size.z)
	cam.look_at_from_position(root.global_position + Vector3(0, 3.6, 2.0), root.global_position + Vector3(0, 0, -0.35))
	await _save(path, "sizes")
	holder.free()
	holder = Node3D.new()
	root.add_child(holder)
	x = -1.2
	z = -0.75
	row = 0.0
	for id: String in Tackle.RODS + ["landing_net"] + Tackle.BOXES + ["fishing_line", "braided_line"] + Tackle.BAITS.keys() + ["fish_hooks", "sinkers", "bobber"] + Tackle.LURES.keys():
		var look := ItemLooks.of(Items.make(id, {"v": 1}))
		var box: AABB = look.box
		var big := 1.0 if box.size.length() > 0.2 else 1.8
		if x + box.size.x * big > 1.25:
			x = -1.2
			z += row + 0.06
			row = 0.0
		_show(holder, look.mesh, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * big), Vector3(x + box.size.x * big * 0.5, 0, z + box.size.z * big * 0.5)))
		x += box.size.x * big + 0.08
		row = maxf(row, box.size.z * big)
	cam.look_at_from_position(root.global_position + Vector3(0, 2.9, 1.5), root.global_position + Vector3(0, 0, 0.12))
	await _save(path, "tackle")


## (Drawn small between the pictures, that takes long without a graphics chip.)
func _views(path: String) -> void:
	get_viewport().scaling_3d_scale = 0.25
	main.hud.visible = false
	main.survivor.live = false
	await _wait(1.5)
	if not _shore(3.0, 9.0):
		_check("there is a shore", false)
		return
	await _wait(0.8)
	carry.begin()
	carry.list = carry.list.filter(func(it): return it.id != "cane_pole") + [Items.make("fishing_rod", {"v": 1}), Items.make("crankbait", {"v": 0})]
	carry.tell()
	player.take(rod)
	await _until(func(): return rod._raise >= 1.0, 3.0)
	await _wait(0.4)
	await _save(path, "hold")
	Input.action_press("fire")
	await _wait(0.8)
	await _save(path, "charge")
	Input.action_release("fire")
	await _until(func(): return rod.state == PlayerRod.WAIT, 4.0)
	await _wait(0.6)
	await _save(path, "wait")
	rod.sure = true
	await _until(func(): return rod.state == PlayerRod.BITE, 6.0)
	rod.sure = false
	_put_on("smallmouth_bass", 17.5)
	await _save(path, "bite")
	await _strike()
	rod.running = true
	rod._turn = 2.0
	Input.action_press("fire")
	await _wait(0.2)
	Input.action_release("fire")
	rod.end = rod._tip() + (rod.end - rod._tip()) * 0.45
	rod.end.y = rod._level
	rod._jump = 0.25
	await _save(path, "fight")
	for e: Array in [["smallmouth_bass", 17.5], ["bluegill", 7.0], ["northern_pike", 33.0], ["petoskey_bass", 16.0]]:
		_put_on(e[0], e[1])
		rod._dress_fish()
		rod._landed_it()
		await _wait(0.8)
		await _save(path, "card_" + e[0])
	player.set_third_person(true)
	rod.release()
	await _cast(0.6)
	await _wait(0.6)
	await _save(path, "third")
