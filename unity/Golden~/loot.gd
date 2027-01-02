extends SceneTree
## What is in 6000 pieces of furniture of all names in all sorts of rooms (loot.bytes: gzip'd lines, one the container, one what is in it). See golden.ps1.
const ROOMS := ["", "kitchen", "kitchen", "dining", "living", "foyer", "bedroom", "bedroom", "bathroom", "closet", "office", "garage", "garage", "shed", "stair", "apartment", "cl_main", "cl_storage", "cl_utility", "cl_workshop", "laundry", "attic",
	"storage", "supply", "janitor", "waiting", "reception", "break", "law", "barn", "tent", "camper", "sb_shop", "sc_class", "hp_ward", "ho_room", "ml_shop", "pd_lockers", "fs_bay", "mb_supply", "mb_medic", "bk_main", "bk_stores", "vv_bay", "dl_parts", "lb_main", "am_floor", "gas", "mudroom", "maintenance"]
const WORDS := ["nightstand", "dresser", "refrigerator", "mini fridge", "chest freezer", "kitchen drawers", "kitchen cabinet", "pantry cabinet", "toolbox", "tool chest", "workbench", "medicine cabinet", "first aid cabinet", "desk", "coffee table", "storage tote",
	"cardboard box", "sewing cabinet", "stove", "metal shelves", "heavy-duty shelving", "flammables cabinet", "linen cabinet", "toy chest", "recycling bin", "trash can", "footlocker", "camping tote", "gun safe", "locker", "bookcase", "display shelf", "wardrobe"]
func _flat(x: Variant) -> String:
	if x is Dictionary:
		var keys: Array = x.keys().map(func(k): return str(k))          # (names made with a dot sort after the others)
		keys.sort()
		return "{" + ",".join(keys.map(func(k): return "%s:%s" % [k, _flat(x[k])])) + "}"
	if x is Array:
		return "[" + ",".join(x.map(_flat)) + "]"
	if x is bool:
		return "t" if x else "f"
	if x is int or x is float:
		return str(roundi(float(x) * 1000.0))
	return str(x)
func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var all: Array = FurnitureCatalog.all()
	var rows: Array = ItemKinds.GOODS.keys()
	var stash := Stash.new()
	var out := PackedStringArray()
	for n in 6000:
		var d: Dictionary = all[rng.randi() % all.size()]
		var c := {"key": "%d_%d_%d/%d" % [500 + rng.randi() % 60, 440 + rng.randi() % 60, rng.randi() % 900, rng.randi() % 40], "name": d.n, "room": ROOMS[rng.randi() % ROOMS.size()], "design": d.id, "lb": float(rng.randi_range(4, 400)), "piece": 0}
		if n % 2 == 0:
			c.name = WORDS[rng.randi() % WORDS.size()]
		if n % 9 == 0:
			c["whose"] = "kid"
		if n % 13 == 0:
			c["part"] = "freezer"
		var props := Props.new()
		var fate := rng.randi() % 4 - 1
		props.made.append({"fate": fate} if fate >= 0 else {})
		c["props"] = weakref(props)
		if n % 3 == 0:
			var goods: Array[Dictionary] = []
			for _k in rng.randi_range(1, 3):
				goods.append({"k": rows[rng.randi() % rows.size()], "n": rng.randi_range(1, 9)})
			c["goods"] = goods
		var list := CarLoot.in_container(c)
		FoodLoot.put_in(c, list)
		BookLoot.put_in(c, list)
		BookLoot.papers(c, list)
		GearLoot.put_in(c, list)
		MedLoot.put_in(c, list)
		SewLoot.put_in(c, list)
		ToolLoot.put_in(c, list)
		GunLoot.add(c, list)
		stash._stock(c, list)
		Books.name_all(list, hash(String(c.key) + "/titles"), BookLoot.likes(c))
		Stars.give(list, c.key, Stash.luck_of(c))
		out.append("%s|%s|%s|%s|%s|%s|%s|%s|%s" % [c.key, c.name, c.room, c.design, c.get("whose", ""), c.get("part", ""), c.lb, FoodLoot.left_in(c), ",".join((c.get("goods", []) as Array).map(func(g): return "%s*%d" % [g.k, g.n]))])
		out.append("%s|%d" % [_flat(list), roundi(Items.weight_of(list) * 1000.0)])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("loot.bytes"), FileAccess.WRITE)
	f.store_buffer("\n".join(out).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	stash.free()
	print(out.size() / 2, " containers, ", out.slice(0, 12))
	quit()
