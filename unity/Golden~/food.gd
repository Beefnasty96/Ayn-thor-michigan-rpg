extends SceneTree
## What food is worth, how old it is, what the lists say about it, and how it cooks in 400 pots and ovens: food.bytes (JSON, gzip). See golden.ps1.
var rng := RandomNumberGenerator.new()
func _one(it: Dictionary) -> Array:
	var b := Foods.bite(it) if Foods.edible(it) and not Foods.pack(it) else {"kcal": 0.0, "lb": 0.0, "bad": 0.0, "secs": 0.0}
	return [Foods.calories(it), Foods.keeps(it), Foods.age(it), Foods.stage(it), Items.weight(it), Cooking.thirst(it), b.kcal, b.lb, b.bad, b.secs, Foods.note(it), Foods.about(it, "pocket_knife"), Foods.verb(it), Foods.why_not(it)]
func _init() -> void:
	rng.seed = 20270101
	var all := Foods.FOOD.keys() + Foods.MORE.keys()
	var out := {"things": [], "pots": []}
	for id: String in all:
		for k in 6:
			Foods.clock = [0.0, 20000.0, 60000.0, 250000.0, 900000.0, 4000000.0][k]
			var it := Items.make(id, {"v": k, "q": k % 3})
			if k % 2 == 1 and Foods.of(id)[2] > 1:
				it["left"] = rng.randi_range(1, Foods.of(id)[2])
			if k >= 3 and (Foods.is_a(id, "c") or Foods.is_a(id, "j")):
				it["open"] = Foods.clock - rng.randf() * 90000.0
			if k == 4:
				it["born"] = Foods.clock - 30000.0
			out.things.append([Foods.clock, it.duplicate(true), _one(it)])
	for kind: String in Foods.DRINKS:
		Foods.clock = 5000.0
		var it := Items.make("mug", {"liq": kind, "oz": 9.5, "q": 1, "v": 2})
		out.things.append([Foods.clock, it.duplicate(true), _one(it)])
	var cook := Cooking.dishes().keys()
	var pots := ItemKinds.COOKWARE.keys()
	for n in 400:
		Foods.clock = rng.randf() * 90000.0
		var oven := n % 4 == 3
		var pot := Items.make(pots[n % pots.size()], {"q": 1})
		if rng.randf() < 0.75 and ItemKinds.VESSELS.has(pot.id):
			Items.pour_in(pot, "water", rng.randf_range(2.0, 60.0))
		for q in rng.randi_range(0, 3):
			var f := Items.make(cook[rng.randi() % cook.size()], {"q": rng.randi() % 3, "v": q})
			if Foods.is_a(f.id, "c"):
				f["open"] = Foods.clock
			if Cooking.why_not(f, pot) == "":
				Cooking.add(pot, f)
		var row := {"clock": Foods.clock, "pot": pot.duplicate(true), "oven": oven, "watts": [1050.0, 1750.0, 1450.0, 0.0][rng.randi() % 4] if not oven else 195.0, "slack": rng.randf_range(0.9, 1.5), "steps": []}
		for q in 30:
			var secs := rng.randf_range(0.5, 40.0)
			var said: Array = Cooking.bake([pot], row.watts, secs, row.slack) if oven else Cooking.heat(pot, row.watts, secs, row.slack)
			row.steps.append([secs, Cooking.temp(pot), Items.liquid(pot).oz, Cooking.water_missing(pot), Cooking.water_room(pot), Items.weight(pot), Cooking.food_in(pot).map(func(f): return [float(f.get("done", 0.0)), f.get("dish", ""), 1 if f.has("burnt") else 0, Foods.calories(f)]), said.map(func(s): return s[0])])
			Foods.clock += secs
		out.pots.append(row)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("food.bytes"), FileAccess.WRITE)
	f.store_buffer(JSON.stringify(out, "", false, true).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print(out.things.size(), " things, ", out.pots.size(), " pots")
	quit()
