class_name FoodLoot
extends RefCounted
## What there is to eat behind the doors of kitchens: refrigerators, freezers, pantries, cupboards and cellar bins, and in the drawers
## what opens a can. The same things in every game, and fewer where others have been before (Ransack). What stands on open
## shelves is not from here: see Stash._stock().

## How much is left where nobody was, where some took what they needed, and where everybody did.
const LEFT := {Ransack.SPARED: 1.0, Ransack.PICKED: 0.45, Ransack.LOOTED: 0.16}
const FRIDGE := {"milk_jug": 0.6, "juice": 0.5, "eggs": 0.6, "butter": 0.6, "cheese": 0.7, "yogurt": 0.6, "lunch_meat": 0.5, "hot_dogs": 0.4, "bacon": 0.35, "chicken": 0.3, "ground_beef": 0.35,
	"lettuce": 0.4, "carrot": 0.8, "celery": 0.3, "apple": 0.5, "bell_pepper": 0.4, "tomato": 0.5, "cucumber": 0.35, "broccoli": 0.3, "strawberries": 0.25, "grapes": 0.25, "blueberries": 0.15, "lemon": 0.25,
	"mushrooms": 0.15, "green_onions": 0.15, "jam": 0.35, "pickles": 0.35, "soda_can": 0.9, "beer_bottle": 0.6, "water_small": 0.5, "cream": 0.2, "potato_salad": 0.15, "whipped_cream": 0.12, "jar_sauce": 0.15}
const MINI := {"soda_can": 1.5, "beer_bottle": 0.8, "water_small": 1.0, "yogurt": 0.5, "cheese": 0.3, "lunch_meat": 0.2, "energy_drink": 0.5, "juice": 0.2, "apple": 0.3}
const FREEZER := {"frozen_pizza": 0.9, "frozen_vegetables": 0.8, "frozen_dinner": 1.0, "ice_cream": 0.5, "fish_sticks": 0.4, "ground_beef": 0.5, "chicken": 0.5, "pork_chops": 0.2, "ice_cream_bar": 0.6, "steak": 0.2}
## Also in pantries and cupboards, next to what the row "pantry" of ItemKinds.GOODS says.
const DRY := {"chips": 0.4, "cookies": 0.4, "peanut_butter": 0.5, "jam": 0.2, "bread": 0.5, "sugar": 0.3, "mac_cheese": 0.6, "oatmeal": 0.3, "candy_bar": 0.3, "tea": 0.2, "coffee": 0.3, "potato": 0.9, "onion": 0.6,
	"garlic": 0.2, "sweet_potato": 0.3, "spaghetti": 0.5, "macaroni": 0.3, "penne": 0.3, "egg_noodles": 0.2, "ramen": 0.9, "cup_noodles": 0.3, "rice_jasmine": 0.2, "rice_brown": 0.2, "rice_instant": 0.2, "rice_mix": 0.3,
	"rice_pouch": 0.2, "lentils": 0.1, "dry_beans": 0.2, "honey": 0.2, "bagels": 0.2, "popcorn_bag": 0.2, "pretzels": 0.2, "can_condensed_milk": 0.15}
## Seven homes in a hundred had somebody who was ready for this: in their basements, garages and closets.
const READY := 7
const PREPPER := ["shelving", "shelves", "tote", "box", "closet", "locker", "trunk", "chest", "cabinet", "pantry"]
## In the cabinets with the dishes and under the stove.
const POTS := {"pot": 0.45, "saucepan": 0.45, "frying_pan": 0.40, "cast_skillet": 0.22, "stock_pot": 0.15, "dutch_oven": 0.12, "wok": 0.10, "griddle": 0.06, "pressure_cooker": 0.07, "kettle": 0.10, "baking_dish": 0.25}
const OVEN := {"baking_sheet": 0.60, "roasting_pan": 0.30, "baking_dish": 0.20, "cast_skillet": 0.25, "frying_pan": 0.25, "griddle": 0.10}
const KEEP_OUT := ["morgue", "blood", "lab", "medicine", "vaccine", "specimen"]


static func put_in(c: Dictionary, list: Array) -> void:
	var n := String(c.name).to_lower()
	var room: String = c.get("room", "")
	var kitchen := room in ["kitchen", "dining", "break"] or room == ""
	if KEEP_OUT.any(func(w): return n.contains(w)):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/food")
	var much := left_in(c)
	_ready(rng.seed, c, n, room, much, list)
	if room in ["kitchen", ""] and (n.ends_with("stove") or n == "slide-in range") and not n.contains("cabinet"):
		_some(rng, c, list, OVEN, lerpf(0.6, 1.0, much))
		return
	var cans := 0
	var from := {}
	var times := 0.0
	if n.contains("mini fridge"):
		from = MINI
		times = 0.7
	elif n.contains("freezer") or String(c.get("part", "")) == "freezer":
		from = FREEZER
		times = 1.6 if n.contains("chest") or n.contains("upright") else 0.7
	elif n.contains("refrigerator"):
		from = FRIDGE
		times = 1.0
	elif n.contains("potato bin"):
		from = {"potato": 14.0, "onion": 4.0, "sweet_potato": 2.0, "carrot": 3.0}
		times = 1.0
	elif n.contains("apple crate"):
		from = {"apple": 16.0, "pear": 3.0}
		times = 1.0
	elif n.contains("pickling crock"):
		from = {"jar_kraut": 3.0}
		times = 1.0
	elif n.contains("pantry") or n.contains("hoosier") or n.contains("jelly cupboard"):
		from = DRY
		times = 1.1
		cans = rng.randi_range(6, 16)
	elif kitchen and room != "dining" and n.contains("drawers") and not n.contains("file"):
		_drawer(rng, c, list)
		return
	elif room == "kitchen" and n.contains("cabinet") and not _no_food(n):
		# Dishes are in the others.
		if rng.randf() < 0.45:
			from = DRY
			times = 0.25
			cans = rng.randi_range(1, 7)
		else:
			_some(rng, c, list, POTS, lerpf(0.6, 1.0, much))
			return
	else:
		return
	for id: String in from:
		var most: float = from[id] * times * much
		var some := int(most) + int(rng.randf() < fmod(most, 1.0))
		if most < 1.0 and some > 0 and id in ["carrot", "soda_can", "beer_bottle", "potato", "apple", "yogurt", "onion", "ramen"]:
			some = rng.randi_range(1, 5)
		for _k in some:
			_put(c, list, id, rng)
	for _k in roundi(cans * much * rng.randf_range(0.8, 1.2)):
		_put(c, list, ItemKinds.one_of("pantry", rng), rng)


static func _some(rng: RandomNumberGenerator, c: Dictionary, list: Array, from: Dictionary, much: float) -> void:
	for id: String in from:
		if rng.randf() < float(from[id]) * much:
			_put(c, list, id, rng)


## Supplies for bad times: in bunkers, and in the homes of a few.
static func _ready(seed_: int, c: Dictionary, n: String, room: String, much: float, list: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 1
	var some := 0
	if room == "cave_stash":
		some = rng.randi_range(2, 7) if not n.contains("ammo") and not n.contains("gun") else 0
	elif room.begins_with("bk_"):
		some = rng.randi_range(4, 10) if n.contains("rations") else rng.randi_range(0, 5) if PREPPER.any(func(w): return n.contains(w)) else 0
	elif (room.begins_with("cl_") or room in ["garage", "closet", "storage", "kitchen", "shed"]) and posmod(hash(String(c.key).get_slice("/", 0) + "/ready"), 100) < READY and PREPPER.any(func(w): return n.contains(w)):
		some = roundi(rng.randi_range(2, 9) * lerpf(0.4, 1.0, much))
	for _k in some:
		_put(c, list, ItemKinds.one_of("preps", rng), rng)
	if some > 2 and rng.randf() < 0.5:
		_put(c, list, ItemKinds.one_of("camping", rng), rng)
	_for_cooking(rng, c, n, room, much, list)


## What somebody camps with, in garages, sheds and basements; matches in the kitchen; the wood in the rack.
const CAMP_BOX := {"coalman_stove": 0.07, "camp_stove_gas": 0.12, "jet_stove": 0.03, "butane_can": 0.05, "firewood": 0.05, "matches": 0.06, "lighter": 0.05, "lighter_fluid": 0.03}

static func _for_cooking(rng: RandomNumberGenerator, c: Dictionary, n: String, room: String, much: float, list: Array) -> void:
	if n.contains("camp stove"):
		for id: String in ["coalman_stove", "camp_stove_gas", "camp_pot", "matches"]:
			_put(c, list, id, rng)
	elif n.contains("camping tote") or n.contains("tent"):
		for _k in rng.randi_range(0, 2):
			_put(c, list, ItemKinds.one_of("camping", rng), rng)
	elif n.contains("firewood rack"):
		for _k in roundi(rng.randi_range(2, 6) * lerpf(0.4, 1.0, much)):
			_put(c, list, "firewood", rng)
	elif room in ["garage", "shed", "cl_storage", "cl_workshop", "cl_main", "bk_stores", "bk_main"] and PREPPER.any(func(w): return n.contains(w)):
		_some(rng, c, list, CAMP_BOX, lerpf(0.5, 1.0, much) * (2.0 if room.begins_with("bk_") else 1.0))
	elif room == "kitchen" and n.contains("drawers"):
		_some(rng, c, list, {"matches": 0.30, "lighter": 0.25, "zappo_lighter": 0.03, "torch_lighter": 0.03, "lighter_fluid": 0.05}, lerpf(0.5, 1.0, much))

## A can opener or a knife is what everybody needs now: not all of them are gone.
static func _drawer(rng: RandomNumberGenerator, c: Dictionary, list: Array) -> void:
	var much := lerpf(0.45, 1.0, left_in(c))
	if rng.randf() < 0.50 * much:
		_put(c, list, "can_opener", rng)
	if rng.randf() < 0.60 * much:
		for _k in rng.randi_range(1, 3):
			_put(c, list, ItemKinds.one_of("kn_kitchen", rng), rng)


static func _no_food(n: String) -> bool:
	return ["sink", "stove", "medicine", "file", "filing", "bath", "toilet", "linen", "first aid", "key"].any(func(w): return n.contains(w))


## 0 to 1. A box or a cupboard with no known fate had some visitors, too.
static func left_in(c: Dictionary) -> float:
	var props: Props = (c.props as WeakRef).get_ref() if c.has("props") else null
	if props == null or not c.has("piece") or int(c.piece) >= props.made.size():
		return LEFT[Ransack.PICKED]
	return LEFT.get(props.made[c.piece].get("fate", Ransack.SPARED), LEFT[Ransack.PICKED])


static func _put(c: Dictionary, list: Array, id: String, rng: RandomNumberGenerator) -> void:
	var it := Items.make(id, {"v": rng.randi() % 8})
	if Lighters.has(id):
		Lighters.used(it, rng)               # (in a home, not in a shop)
	if Items.weight_of(list) + Items.weight(it) <= float(c.lb) * 0.95:
		Items.add(list, it)
