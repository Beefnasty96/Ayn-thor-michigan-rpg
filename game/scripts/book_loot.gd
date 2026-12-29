class_name BookLoot
extends RefCounted
## Where there is something to read: in nightstands, children's rooms, desks, school lockers and boxes in the basement. What stands
## on open shelves comes from Stash._stock(). Every home has two kinds of stories it likes best, and every place its own: cookbooks
## in the kitchen, law books at the lawyer's. Old newspapers lie about everywhere, of the town they are in or near; books that teach a
## skill are rare, and rather where somebody practiced it. Maps are in glove boxes, at gas stations and in desks, and so is what one
## needs to write on them. The same in every game.

const COLLECTIONS := ["box", "tote", "trunk", "chest", "footlocker", "closet", "crate", "attic"]
const STORES := ["cl_storage", "cl_main", "cl_workshop", "closet", "garage", "storage", "attic", "bedroom", "shed"]
const TASTES := ["romance", "thriller", "comedy", "scifi", "classic", "horror", "fantasy", "sad", "history", "memoir", "western", "nature", "poetry", "hero", "funny", "crime", "space", "war", "puzzle"]
const OFFICE := {"business": 6.0, "law": 2.5, "reference": 4.0, "selfhelp": 4.0, "": 0.35}
const LAW := {"law": 12.0, "business": 2.0, "history": 1.5, "": 0.15}
const WAITING := {"gossip": 3.0, "nature": 2.0, "selfhelp": 3.0, "kids": 2.0, "horror": 0.3, "": 1.0}
const LESSONS := {"classic": 3.0, "reference": 3.0, "history": 3.0, "nature": 2.0, "poetry": 2.0, "horror": 0.4, "law": 0.1, "business": 0.2, "gossip": 0.3, "": 1.0}
const GARAGE := {"reference": 6.0, "sports": 3.0, "nature": 2.0, "": 1.0}


## Where a book that teaches a skill may be: [words in the name of the container, beginnings of rooms, how likely, for which skills]. The
## first that fits counts.
const LESSONS_AT := [
	[["toolbox", "tool cart", "tool chest", "workbench", "mechanic", "parts"], [], 0.012, {"mechanics": 8.0, "axe": 1.0, "": 0.1}],
	[[], ["vv_", "garage", "shed", "cl_workshop", "dl_service", "dl_parts"], 0.008, {"mechanics": 5.0, "axe": 2.0, "long_blunt": 1.0, "": 0.2}],
	[["gun", "ammo"], ["gp_", "gs_"], 0.020, {"aiming": 5.0, "reloading": 5.0, "fishing": 2.0, "": 0.0}],
	[[], ["pd_", "mb_", "bk_"], 0.022, {"aiming": 2.0, "reloading": 2.0, "first_aid": 2.0, "fitness": 1.0, "strength": 1.0, "long_blunt": 1.0, "": 0.5}],
	[[], ["hp_"], 0.010, {"first_aid": 9.0, "": 0.1}],
	[[], ["fs_"], 0.025, {"axe": 4.0, "first_aid": 4.0, "fitness": 2.0, "": 0.3}],
	[[], ["kitchen", "mf_", "cb_", "ts_", "bq_"], 0.005, {"cooking": 9.0, "": 0.0}],
	[[], ["sc_"], 0.004, {}],
	[[], ["lb_"], 0.045, {}],
	[["bookcase", "bookshelf", "nightstand", "bedside", "desk", "trunk", "footlocker"], [], 0.007, {}],
]


static func kids(c: Dictionary) -> bool:
	return String(c.get("whose", "")) in ["kid", "play"] or String(c.name).to_lower().contains("kid") or String(c.name).to_lower().contains("toy")


## What they like where this container is, for Books.pick().
static func likes(c: Dictionary) -> Dictionary:
	var out := _likes(c).duplicate()
	var at := Books.place(String(c.key))
	if at != Vector2.INF:
		out["at"] = at
	return out


static func _likes(c: Dictionary) -> Dictionary:
	var room: String = c.get("room", "")
	if room == "kitchen":
		return {"cookbook": 40.0, "": 0.5}
	if room in ["law", "pd_lawbooks", "cp_court"] or String(c.name).contains("law "):
		return LAW
	if room.begins_with("sc_"):
		return LESSONS
	if room.begins_with("hp_") or room in ["waiting", "reception"]:
		return WAITING
	if room in ["garage", "shed", "cl_workshop"]:
		return GARAGE
	if room.begins_with("ml_") or room.begins_with("lb_") or room.begins_with("cp_") or room.begins_with("pd_"):
		return {}
	if room != "" and not room in HomeFurnish.ROLES and not room.begins_with("cl_") and not room.begins_with("bk_") and not room.begins_with("ho_"):
		return OFFICE
	var h := hash(String(c.key).get_slice("/", 0) + "/taste")
	return {TASTES[posmod(h, TASTES.size())]: 7.0, TASTES[posmod(h >> 9, TASTES.size())]: 4.0}


## In a child's room some of the books are comics and picture books, in a library many are paperbacks. k: how manieth thing of this container.
static func instead(c: Dictionary, id: String, k: int) -> String:
	var x := posmod(hash("%s/%d kids" % [c.key, k]), 100)
	if id == "magazine":
		return "newspaper" if x < 22 else id
	if not id in ["book", "paperback"]:
		return id
	if String(c.get("room", "")).begins_with("lb_"):
		return "paperback" if x < 38 else "comic" if x < 42 else id
	if not kids(c):
		return id
	return "picture_book" if x < 40 else "comic" if x < 82 else id


static func put_in(c: Dictionary, list: Array) -> void:
	var n := String(c.name).to_lower()
	var room: String = c.get("room", "")
	if FoodLoot.KEEP_OUT.any(func(w): return n.contains(w)) or ["fridge", "freezer", "refrigerator", "sink", "stove", "oven", "washer", "dryer", "trash"].any(func(w): return n.contains(w)):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/read")
	var much := lerpf(0.6, 1.0, FoodLoot.left_in(c))
	var x := rng.randf() / much
	if kids(c):
		if x < 0.55:
			_some(rng, c, list, {"comic": 5.0, "picture_book": 2.0, "paperback": 0.5}, rng.randi_range(1, 5))
	elif n.contains("nightstand") or n.contains("bedside"):
		if x < 0.45:
			_some(rng, c, list, {"paperback": 5.0, "book": 2.0, "magazine": 2.0, "comic": 1.0}, rng.randi_range(1, 2))
	elif room.begins_with("sc_"):
		if n.contains("locker") and x < 0.25 or n.contains("desk") and x < 0.15:
			_some(rng, c, list, {"comic": 4.0, "paperback": 3.0, "magazine": 1.0}, rng.randi_range(1, 2))
	elif room.begins_with("bk_"):
		if x < 0.22:
			_some(rng, c, list, {"paperback": 6.0, "comic": 3.0, "magazine": 1.0, "book": 1.0}, rng.randi_range(1, 5))
	elif room == "kitchen":
		if x < 0.05:
			_some(rng, c, list, {"book": 1.0}, 1)
	elif room == "bathroom":
		if x < 0.18:
			_some(rng, c, list, {"magazine": 3.0, "comic": 1.0}, rng.randi_range(1, 3))
	elif (room in STORES or room.begins_with("cl_")) and COLLECTIONS.any(func(w): return n.contains(w)):
		if x < 0.05:
			_collection(rng, c, list)
		elif x < 0.13:
			_some(rng, c, list, {["magazine", "paperback", "book"][rng.randi() % 3]: 1.0}, rng.randi_range(3, 9))
	elif n.contains("desk") or n.contains("coffee table") or n.contains("end table") or n.contains("side table"):
		if x < 0.14:
			_some(rng, c, list, {"magazine": 3.0, "paperback": 2.0, "book": 1.0, "comic": 0.7}, rng.randi_range(1, 2))


## Old newspapers, books that teach something, maps, and what one can write with.
static func papers(c: Dictionary, list: Array) -> void:
	var n := String(c.name).to_lower()
	var room: String = c.get("room", "")
	if ["fridge", "freezer", "refrigerator", "sink", "stove", "oven", "washer", "dryer"].any(func(w): return n.contains(w)):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/papers")
	var has := func(words: Array) -> bool: return words.any(func(w): return n.contains(w))
	var home: bool = room in HomeFurnish.ROLES or room.begins_with("cl_") or room.begins_with("ho_")
	# Newspapers.
	var odds := 0.0
	var most := 2
	if has.call(["recycl"]):
		odds = 0.55
		most = 6
	elif has.call(["coffee table", "end table", "side table", "magazine", "literature"]) or room in ["waiting", "reception"] and has.call(["table", "counter", "desk", "rack"]):
		odds = 0.22
	elif room in STORES or room.begins_with("cl_"):
		# Somebody kept them, or packed the china in them.
		if COLLECTIONS.any(func(w): return n.contains(w)):
			odds = 0.10
			most = 7
	elif room == "bathroom":
		odds = 0.05
	elif has.call(["trash", "garbage"]):
		odds = 0.12
	elif has.call(["counter", "drawers", "desk", "bench", "bookcase"]):
		odds = 0.05
	if rng.randf() < odds:
		_some(rng, c, list, {"newspaper": 1.0}, rng.randi_range(1, most))
	if has.call(["trash", "garbage", "recycl"]):
		return
	# Something to learn from.
	for e: Array in LESSONS_AT:
		if (e[0] as Array).any(func(w): return n.contains(w)) or (e[1] as Array).any(func(w): return room.begins_with(w)):
			if rng.randf() < float(e[2]):
				_put(c, list, Items.make("manual", {"book": Books.pick("manual", rng, e[3])}))
			break
	# Maps.
	odds = 0.0
	if room.begins_with("sb_") or room.begins_with("gas") or room == "convenience":
		odds = 0.16 if has.call(["counter", "display", "rack", "shelf"]) else 0.0
	elif room.begins_with("ho_") and has.call(["nightstand", "desk", "counter", "bedside"]):
		odds = 0.07
	elif room.begins_with("pd_") or room.begins_with("mb_") or room.begins_with("fs_") or room.begins_with("bk_"):
		odds = 0.05 if has.call(["desk", "cabinet", "locker", "shel"]) else 0.0
	elif room.begins_with("lb_"):
		odds = 0.05
	elif has.call(["desk", "junk", "console", "entry", "hall tree"]):
		odds = 0.07
	elif room == "kitchen" and has.call(["drawers"]):
		odds = 0.05
	elif room == "garage":
		odds = 0.025
	if rng.randf() < odds:
		_put(c, list, a_map(rng, Books.place(String(c.key))))
	# And something to write with.
	if kids(c):
		if rng.randf() < 0.30:
			_put(c, list, Items.make("crayons"))
		for _k in rng.randi_range(1, 4) if rng.randf() < 0.45 else 0:
			_put(c, list, Items.make("crayon", {"v": rng.randi() % 8}))
	odds = 0.55 if has.call(["desk"]) else 0.30 if has.call(["drawers", "nightstand", "console", "front counter", "junk"]) and (room == "kitchen" or home or room == "reception") else 0.0
	for e: Array in [["pen", 1.0, 3], ["pencil", 0.7, 2], ["highlighter", 0.25, 1], ["marker", 0.35, 2]]:
		if rng.randf() < odds * float(e[1]):
			for _k in rng.randi_range(1, e[2]):
				_put(c, list, Items.make(e[0], {"v": rng.randi() % 6}))
	if has.call(["toolbox", "workbench", "tool chest"]):
		for id: String in ["marker", "pencil"]:
			if rng.randf() < 0.25:
				_put(c, list, Items.make(id, {"v": 0}))


static func a_map(rng: RandomNumberGenerator, at: Vector2) -> Dictionary:
	return Items.make("road_map", {"map": PaperMaps.pick(rng, at)})


## Somebody kept their comics: all there is of a few series.
static func _collection(rng: RandomNumberGenerator, c: Dictionary, list: Array) -> void:
	for _k in rng.randi_range(1, 3):
		var one := Books.get_book(Books.pick("comic", rng))
		for id: String in Books.series(one.s):
			if rng.randf() < 0.8:
				_put(c, list, Items.make("comic", {"book": id}))


static func _some(rng: RandomNumberGenerator, c: Dictionary, list: Array, from: Dictionary, n: int) -> void:
	for _k in n:
		var id: String = from.keys()[rng.rand_weighted(PackedFloat32Array(from.values()))]
		_put(c, list, Items.make(id, {"v": rng.randi() % 8}))


static func _put(c: Dictionary, list: Array, it: Dictionary) -> void:
	if Items.weight_of(list) + Items.weight(it) <= float(c.lb) * 0.95:
		Items.add(list, it)


## Now and then something to read in a car, and a map and a pen in the glove box.
static func in_car(id: String, trunk: Array, glove := []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + "/read")
	if rng.randf() < 0.07:
		trunk.append(Items.make(["magazine", "paperback", "comic"][rng.randi() % 3], {"v": rng.randi() % 8}))
	if rng.randf() < 0.05:
		trunk.append(Items.make("newspaper", {"v": rng.randi() % 8}))
	if rng.randf() < 0.004:
		trunk.append(Items.make("manual", {"book": Books.pick("manual", rng, {"mechanics": 6.0})}))
	var at := Books.place(id)
	if rng.randf() < 0.24:
		glove.append(a_map(rng, at))
	if rng.randf() < 0.16:
		glove.append(Items.make(["pen", "pen", "pencil", "marker"][rng.randi() % 4], {"v": rng.randi() % 6}))
	Books.name_all(trunk, rng.seed + 1, {"at": at} if at != Vector2.INF else {})
