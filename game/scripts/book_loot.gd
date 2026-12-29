class_name BookLoot
extends RefCounted
## Where there is something to read: in nightstands, children's rooms, desks, school lockers and boxes in the basement. What stands
## on open shelves comes from Stash._stock(). Every home has two kinds of stories it likes best, and every place its own: cookbooks
## in the kitchen, law books at the lawyer's. The same in every game.

const COLLECTIONS := ["box", "tote", "trunk", "chest", "footlocker", "closet", "crate", "attic"]
const STORES := ["cl_storage", "cl_main", "cl_workshop", "closet", "garage", "storage", "attic", "bedroom", "shed"]
const TASTES := ["romance", "thriller", "comedy", "scifi", "classic", "horror", "fantasy", "sad", "history", "memoir", "western", "nature", "poetry", "hero", "funny", "crime", "space", "war", "puzzle"]
const OFFICE := {"business": 6.0, "law": 2.5, "reference": 4.0, "selfhelp": 4.0, "": 0.35}
const LAW := {"law": 12.0, "business": 2.0, "history": 1.5, "": 0.15}
const WAITING := {"gossip": 3.0, "nature": 2.0, "selfhelp": 3.0, "kids": 2.0, "horror": 0.3, "": 1.0}
const LESSONS := {"classic": 3.0, "reference": 3.0, "history": 3.0, "nature": 2.0, "poetry": 2.0, "horror": 0.4, "law": 0.1, "business": 0.2, "gossip": 0.3, "": 1.0}
const GARAGE := {"reference": 6.0, "sports": 3.0, "nature": 2.0, "": 1.0}


static func kids(c: Dictionary) -> bool:
	return String(c.get("whose", "")) in ["kid", "play"] or String(c.name).to_lower().contains("kid") or String(c.name).to_lower().contains("toy")


## What they like where this container is, for Books.pick().
static func likes(c: Dictionary) -> Dictionary:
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
	if not id in ["book", "paperback"]:
		return id
	var x := posmod(hash("%s/%d kids" % [c.key, k]), 100)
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


## Now and then something to read in a car.
static func in_car(id: String, trunk: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + "/read")
	if rng.randf() < 0.07:
		trunk.append(Items.make(["magazine", "paperback", "comic"][rng.randi() % 3], {"v": rng.randi() % 8}))
	Books.name_all(trunk, rng.seed + 1)
