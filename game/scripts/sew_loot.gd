class_name SewLoot
extends RefCounted
## Where sewing things lie: kits and old cookie tins in bedrooms, closets and laundries, all of it in sewing cabinets, small kits in hotels and
## footlockers, suture packs wherever there are doctors. What is in a kit is a matter of luck: thread, a needle, scissors, or none of them.
## The same things in every game, fewer where others have been before (Ransack).

const KITS := ["sewing_kit", "cookie_tin"]
## id: how often it is in a kit, and how many at most.
const IN_KIT := {"needle": [0.70, 1], "thread": [0.80, 3], "scissors": [0.45, 1], "rag": [0.35, 2], "denim_strip": [0.12, 1], "wool_cloth": [0.12, 1], "leather_strip": [0.06, 1]}

## And in a sewing cabinet.
const IN_CABINET := {"cookie_tin": 0.6, "sewing_kit": 0.4, "needle": 0.6, "thread": 0.8, "scissors": 0.6, "rag": 0.6, "denim_strip": 0.35, "wool_cloth": 0.35, "leather_strip": 0.15}

## Odds of a kit, by words in the name of the container ...
const PLACES := {"dresser": 0.06, "nightstand": 0.05, "bedside": 0.05, "bachelor": 0.05, "wardrobe": 0.06, "armoire": 0.06, "closet": 0.06, "linen": 0.08, "laundry": 0.05, "utility cabinet": 0.08, "drawer tower": 0.05,
	"footlocker": 0.10, "hope chest": 0.12, "blanket chest": 0.12, "steamer": 0.08, "sideboard": 0.04, "secretary": 0.05, "end table": 0.02}
## ... and in the rooms where old things end up.
const ROOMS := {"attic": 0.035, "cl_storage": 0.025, "laundry": 0.05, "cl_utility": 0.03, "camper": 0.05, "tent": 0.02}
const NOT := ["fridge", "refrig", "freezer", "sink", "dishwasher", "stove", "trash", "file", "medicine", "vending", "tool"]


static func put_in(c: Dictionary, list: Array) -> void:
	if c.has("owner"):
		return                               # somebody moved it: it has what they left in it
	var n := String(c.name).to_lower()
	var room: String = c.get("room", "")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/sew")
	var much := lerpf(0.35, 1.0, FoodLoot.left_in(c))
	if n.contains("sewing"):
		for id: String in IN_CABINET:
			for _k in (rng.randi_range(1, 4) if id == "thread" else 1):
				if rng.randf() < float(IN_CABINET[id]) * much:
					_put(c, list, one(id, rng))
		return
	if _doctors(n, room):
		if rng.randf() < 0.22 * much:
			for _k in rng.randi_range(1, 3):
				_put(c, list, Items.make("suture_kit"))
		return
	if NOT.any(func(w): return n.contains(w)):
		return
	var odds := float(ROOMS.get(room, 0.0))
	for word: String in PLACES:
		if n.contains(word):
			odds = maxf(odds, PLACES[word])
	if rng.randf() < odds * much:
		_put(c, list, one("sewing_kit" if rng.randf() < 0.6 or room in ["camper", "tent"] or n.contains("footlocker") else "cookie_tin", rng))
	# Scissors lie in many a drawer.
	if (n.contains("drawers") and room == "kitchen" or n.contains("desk")) and rng.randf() < 0.16 * much:
		_put(c, list, Items.make("scissors", {"v": rng.randi() % 8}))


static func _doctors(n: String, room: String) -> bool:
	if NOT.any(func(w): return n.contains(w)) or n.contains("desk"):
		return false
	return room == "mb_medic" or room.begins_with("hp_") and ["suppl", "cart", "cabinet", "drawer", "shel", "trauma"].any(func(w): return n.contains(w)) or n.contains("first aid")


## Now and then in the trunk of a parked car.
static func in_trunk(c: CarState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.id) + "/sew")
	if rng.randf() < 0.02:
		c.trunk.append(one("sewing_kit", rng))


static func _put(c: Dictionary, list: Array, it: Dictionary) -> void:
	if Items.weight_of(list) + Items.weight(it) <= float(c.lb) * 0.98:
		Items.add(list, it)


## A sewing thing as it is found: a spool that somebody used, a kit with whatever is in it.
static func one(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var it := Items.make(id, {"v": rng.randi() % 8})
	if id == Sewing.THREAD:
		it["cond"] = float(rng.randi_range(4, 20) * 5)
	fill(it, rng)
	return it


## Puts something into a kit that is still empty.
static func fill(it: Dictionary, rng: RandomNumberGenerator) -> void:
	if not it.id in KITS or it.has("holds"):
		return
	it["holds"] = []
	for id: String in IN_KIT:
		if rng.randf() < float(IN_KIT[id][0]):
			for _k in rng.randi_range(1, int(IN_KIT[id][1])):
				var thing := one(id, rng)
				if Items.no_room(it, thing) == "":
					Items.add(it.holds, thing)
