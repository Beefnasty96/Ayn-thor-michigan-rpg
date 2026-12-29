class_name Cooking
extends RefCounted
## The rules of cooking: how a pot gets hot, what food becomes in it and when it burns, and what stoves burn. Where stoves stand, who turns
## them on and what is seen of it is in Hearths, the menu in CookMenu.
##
## Food cooks in a pot or a pan (ItemKinds.COOKWARE): it lies in the "holds" of the pot, water is its liquid ("liq", "oz"). In the oven some
## things need no pan. A food knows how far it is: "done" (1: ready), then "cooked" (Foods.clock when it was), "dish" (its name now), "burnt".
## The heat is worked out as it is: so many watts into so much water, food and iron.

const PACE := 5.0                    ## in a kitchen everything goes so much faster than in reality: a pot of spaghetti takes three minutes
const ROOM := 20.0                   ## degrees Celsius
const BOILS := 100.0
const PAN := 190.0                   ## as hot as anybody lets a pan get ...
const DRY := 240.0                   ## ... and as a pot gets with nothing in it to boil
const GRAMS_OZ := 29.6               ## a fluid ounce of water
const BURNS := 2.4                   ## times as long as it needs, then it is burnt
const SCORCH := 4.0                  ## minutes in a dry hot pot until what should have boiled is burnt
const KEEPS := 4.0                   ## days cooked food keeps
const STEAM := 0.35                  ## how much of the steam gets away: the rest runs back down from the lid
const COOLS := 900.0                 ## seconds (in reality) after which a pot has lost two thirds of its heat
const LEAST_WATER := 6.0             ## fluid ounces to boil anything in

const PASTA := Color(0.93, 0.80, 0.48)
const RICE := Color(0.94, 0.92, 0.84)
const MEAT := Color(0.45, 0.25, 0.14)
const BREAD := Color(0.78, 0.56, 0.30)
const GREEN := Color(0.32, 0.50, 0.20)
const GOLD := Color(0.88, 0.68, 0.30)
const STEW := Color(0.60, 0.32, 0.15)
const BURNT := Color(0.09, 0.075, 0.065)

## What becomes of a food: [{way: [minutes, what it is called then]}, how many times its weight it has then (the water it drinks), color].
## Ways: "b" boiled in water, "s" heated in its own juice, "f" fried in a pan, "o" in the oven in a pan or dish, "O" right on its rack, too.
const DISHES := {
	"eggs": [{"f": [4, "Fried eggs"], "b": [9, "Boiled eggs"]}, 1.0, Color(0.96, 0.84, 0.44)],
	"ground_beef": [{"f": [8, "Fried ground beef"], "b": [15, "Boiled ground beef"], "o": [25, "Meat loaf"]}, 0.75, MEAT],
	"chicken": [{"f": [14, "Fried chicken"], "b": [25, "Boiled chicken"], "o": [35, "Roast chicken"]}, 0.75, Color(0.74, 0.50, 0.26)],
	"steak": [{"f": [8, "Fried steak"], "o": [15, "Roast beef"]}, 0.78, MEAT],
	"pork_chops": [{"f": [10, "Fried pork chops"], "o": [25, "Baked pork chops"]}, 0.78, Color(0.66, 0.44, 0.28)],
	"bacon": [{"f": [7, "Fried bacon"], "o": [18, "Baked bacon"]}, 0.45, Color(0.58, 0.22, 0.14)],
	"fresh_fish": [{"f": [9, "Fried fish"], "o": [18, "Baked fish"]}, 0.82, GOLD],
	"fish": [{"f": [10, "Fried fish"], "o": [20, "Baked fish"]}, 0.82, GOLD],
	"fish_cut": [{"f": [7, "Fried fish"], "o": [14, "Baked fish"]}, 0.82, GOLD],
	"fish_fillet": [{"f": [7, "Fried fish"], "o": [14, "Baked fish"]}, 0.82, GOLD],
	"food_pail": [{"f": [16, "Fried chicken"], "o": [35, "Roast chicken"]}, 0.75, Color(0.74, 0.50, 0.26)],
	"lunch_meat": [{"f": [4, "Fried lunch meat"]}, 0.9, Color(0.74, 0.40, 0.32)],
	"hot_dogs": [{"b": [6, "Hot dogs"], "f": [6, "Fried hot dogs"]}, 1.0, Color(0.68, 0.30, 0.18)],
	"frozen_pizza": [{"O": [14, "Baked pizza"]}, 0.95, Color(0.84, 0.44, 0.18)],
	"frozen_dinner": [{"O": [30, "Hot frozen dinner"]}, 0.95, STEW],
	"fish_sticks": [{"O": [14, "Baked fish sticks"], "f": [8, "Fried fish sticks"]}, 0.92, GOLD],
	"frozen_vegetables": [{"b": [6, "Boiled vegetables"], "f": [8, "Fried vegetables"]}, 1.0, GREEN],
	"bread": [{"f": [3, "Toast"], "O": [5, "Toast"]}, 0.9, BREAD], "bagels": [{"f": [4, "Toasted bagels"], "O": [6, "Toasted bagels"]}, 0.9, BREAD],
	"cheese": [{"f": [4, "Fried cheese"]}, 0.9, Color(0.94, 0.64, 0.18)],
	# Dry goods.
	"flour": [{"f": [8, "Flatbread"], "o": [30, "Fresh bread"]}, 1.45, BREAD],
	"oatmeal": [{"b": [5, "Hot oatmeal"]}, 5.0, Color(0.84, 0.74, 0.56)], "bucket_oats": [{"b": [5, "Hot oatmeal"]}, 5.0, Color(0.84, 0.74, 0.56)],
	"bigcan_oats": [{"b": [5, "Hot oatmeal"]}, 5.0, Color(0.84, 0.74, 0.56)],
	"mac_cheese": [{"b": [8, "Macaroni and cheese"]}, 2.6, Color(0.96, 0.68, 0.18)], "cocoa": [{"b": [2, "Hot cocoa"]}, 7.0, Color(0.36, 0.21, 0.13)],
	"ramen": [{"b": [3, "Noodle soup"]}, 4.5, PASTA], "cup_noodles": [{"b": [3, "Noodle soup"]}, 4.5, PASTA],
	"rice_instant": [{"b": [5, "Cooked rice"]}, 2.4, RICE], "rice_mix": [{"b": [18, "Chicken flavored rice"]}, 2.7, GOLD], "rice_pouch": [{"b": [3, "Hot rice"], "f": [4, "Fried rice"]}, 1.0, RICE],
	"rice_brown": [{"b": [35, "Cooked brown rice"]}, 2.6, Color(0.70, 0.54, 0.36)], "rice_wild": [{"b": [40, "Cooked wild rice"]}, 2.8, Color(0.30, 0.20, 0.14)],
	"lentils": [{"b": [22, "Cooked lentils"]}, 2.5, Color(0.56, 0.42, 0.24)], "dry_beans": [{"b": [60, "Cooked beans"]}, 2.5, STEW], "bucket_beans": [{"b": [60, "Cooked beans"]}, 2.5, STEW],
	"bigcan_beans": [{"b": [60, "Cooked beans"]}, 2.5, STEW], "bigcan_wheat": [{"b": [40, "Cooked wheat"]}, 2.4, BREAD], "bucket_wheat": [{"b": [40, "Cooked wheat"]}, 2.4, BREAD],
	"bigcan_potatoes": [{"b": [3, "Mashed potatoes"]}, 5.0, Color(0.93, 0.87, 0.66)], "bigcan_eggs": [{"f": [5, "Scrambled eggs"], "b": [6, "Scrambled eggs"]}, 3.6, Color(0.96, 0.84, 0.44)],
	"bigcan_beef": [{"b": [6, "Hot beef"], "f": [6, "Fried beef"]}, 2.6, MEAT], "bigcan_corn": [{"b": [6, "Hot corn"]}, 3.6, Color(0.95, 0.80, 0.28)],
	# Vegetables and fruit.
	"potato": [{"b": [18, "Boiled potato"], "f": [14, "Fried potatoes"], "O": [45, "Baked potato"]}, 0.95, GOLD],
	"sweet_potato": [{"b": [18, "Boiled sweet potato"], "f": [14, "Fried sweet potato"], "O": [45, "Baked sweet potato"]}, 0.95, Color(0.88, 0.46, 0.16)],
	"corn_cob": [{"b": [6, "Boiled corn on the cob"], "f": [9, "Grilled corn on the cob"], "O": [25, "Roasted corn on the cob"]}, 1.0, Color(0.95, 0.78, 0.24)],
	"apple": [{"O": [35, "Baked apple"], "f": [8, "Fried apple"]}, 0.9, GOLD],
	"butternut_squash": [{"O": [45, "Baked squash"], "b": [18, "Boiled squash"]}, 0.92, Color(0.90, 0.58, 0.20)], "acorn_squash": [{"O": [45, "Baked squash"], "b": [18, "Boiled squash"]}, 0.92, Color(0.90, 0.62, 0.22)],
	"pumpkin": [{"O": [50, "Baked pumpkin"], "b": [18, "Boiled pumpkin"]}, 0.92, Color(0.90, 0.50, 0.14)],
	"tomato": [{"f": [6, "Fried tomato"], "b": [10, "Stewed tomato"]}, 0.92, Color(0.78, 0.22, 0.12)],
	"mushrooms": [{"f": [7, "Fried mushrooms"]}, 0.7, Color(0.58, 0.42, 0.28)],
	"garlic": [{"f": [4, "Fried garlic"], "O": [30, "Roasted garlic"]}, 0.9, GOLD],
	"canned_jar": [{"s": [6, "Hot home canned food"]}, 1.0, STEW], "jar_sauce": [{"s": [6, "Hot pasta sauce"]}, 1.0, Color(0.74, 0.20, 0.10)], "big_can": [{"s": [12, "Hot canned food"]}, 1.0, STEW],
	"baby_food": [{"s": [3, "Warm baby food"]}, 1.0, GOLD],
}
const PASTAS := {"pasta": ["pasta", 10], "spaghetti": ["spaghetti", 10], "penne": ["penne", 11], "macaroni": ["macaroni", 8], "rotini": ["rotini", 9], "bow_ties": ["bow tie pasta", 11], "fettuccine": ["fettuccine", 12],
	"lasagna_noodles": ["lasagna noodles", 10], "egg_noodles": ["egg noodles", 8], "bucket_pasta": ["macaroni", 8]}
const RICES := ["rice", "rice_jasmine", "rice_basmati", "rice_sack", "bucket_rice", "bigcan_rice"]
const VEGETABLES := ["carrot", "parsnip", "zucchini", "eggplant", "bell_pepper", "hot_pepper", "green_beans", "pea_pods", "beet", "turnip", "cauliflower", "celery", "spinach", "kale", "asparagus", "leek",
	"green_onions", "brussels_sprouts", "onion", "cabbage", "broccoli"]

## What stoves burn: [pounds of gas in a full one, joules in a pound, what the full one is called in a line].
const FUELS := {
	"camp_stove_gas": [1.0, 21.0e6, "propane"], "propane_tank": [20.0, 21.0e6, "propane"], "butane_can": [0.5, 20.7e6, "butane"],
}
const LIGHTS := ["lighter", "torch_lighter", "zappo_lighter", "matches", "fire_steel"]      ## in the order they are used up, see Lighters
const WOOD_LASTS := 600.0            ## seconds a bundle of firewood burns (nearly an hour in reality)
const WOOD_MOST := 4.0               ## bundles

## Everything that heats, by kind. "n": what it is called, "spots": where pots stand (from the middle of its foot, x to the right, z to the front),
## "watts": what gets into a pot, "burns": what the gas gives for that, "fuel": what fits, "draws": electricity in watts for a burner that is on.
const KINDS := {
	"coalman": {"n": "Coalman camp stove", "watts": 1050.0, "burns": 2930.0, "fuel": ["camp_stove_gas", "propane_tank"], "names": ["Left burner", "Right burner"],
		"spots": [Vector3(-0.135, 0.108, 0.02), Vector3(0.135, 0.108, 0.02)], "flame": "gas"},
	"jet": {"n": "JetBroil stove", "watts": 1750.0, "burns": 2500.0, "fuel": ["butane_can"], "names": ["Burner"], "spots": [Vector3(0, 0.155, 0)], "flame": "jet",
		"fits": ["jet_cup", "camp_pot", "mess_kit", "coffee_pot", "saucepan", "kettle"]},
	"electric": {"n": "Electric stove", "watts": 1450.0, "draws": 1800.0, "oven": 2800.0, "names": ["Back left burner", "Back right burner", "Front left burner", "Front right burner"], "flame": "coil"},
	"gas": {"n": "Gas stove", "watts": 1300.0, "draws": 60.0, "oven": 400.0, "names": ["Back left burner", "Back right burner", "Front left burner", "Front right burner"], "flame": "gas"},
	"fire": {"n": "Campfire", "watts": 1250.0, "names": ["Left side", "Right side"], "spots": [Vector3(-0.15, 0.315, 0.0), Vector3(0.15, 0.315, 0.0)], "flame": "wood"},
}
const OVEN_WATTS := 380.0            ## what gets into one thing in an oven
const OVEN_HOT := 195.0

## Generators, by the id of their design: [watts, gallons in the tank, gallons an hour with nothing on, and with all of it on, how loud (zombies: 1 is a shot)].
const GENERATORS := {
	"gen_small": [2200.0, 1.1, 0.10, 0.28, 0.16], "gen_mid": [5000.0, 4.0, 0.25, 0.60, 0.42], "gen_big": [8000.0, 6.6, 0.40, 1.00, 0.52], "bk_generator": [12000.0, 20.0, 0.50, 1.50, 0.30],
}
const REACH := 25.0                  ## meters a generator's cords go (80 feet)

static var _dishes := {}


## All of DISHES, and the many that are alike.
static func dishes() -> Dictionary:
	if _dishes.is_empty():
		_dishes = _all_dishes()
	return _dishes


static func _all_dishes() -> Dictionary:
	var out := DISHES.duplicate()
	for id: String in PASTAS:
		out[id] = [{"b": [PASTAS[id][1], "Cooked %s" % PASTAS[id][0]]}, 2.3, PASTA]
	for id: String in RICES:
		out[id] = [{"b": [18, "Cooked rice"]}, 2.8, RICE]
	for id: String in VEGETABLES:
		var n := _bare(String(Items.info(id).n)).to_lower()
		out[id] = [{"b": [10, "Boiled " + n], "f": [8, "Fried " + n], "o": [25, "Roasted " + n]}, 0.92, _look_color(id, GREEN)]
	for id: String in Foods.MORE:
		if out.has(id) or Foods.PACKS.has(id):
			continue
		var n := _bare(String(Items.info(id).n)).to_lower()
		if id.begins_with("fd_") and not id in ["fd_ice_cream", "fd_granola"] or id == "bigcan_stew":
			out[id] = [{"b": [4, "Hot " + n]}, 3.6, _look_color(id, STEW)]
		elif id.begins_with("mre_") and Foods.of(id)[0] >= 200:
			out[id] = [{"b": [4, "Hot " + n]}, 1.0, _look_color(id, STEW)]
		elif id.begins_with("can_") and not id in ["can_olives", "can_opener"]:
			out[id] = [{"s": [5, "Hot " + n]}, 1.0, _look_color(id, STEW)]
	for id: String in ["canned_soup", "canned_beans", "canned_corn"]:
		out[id] = [{"s": [5, "Hot " + {"canned_soup": "soup", "canned_beans": "beans", "canned_corn": "corn"}[id]]}, 1.0, STEW]
	return out


static func _look_color(id: String, other: Color) -> Color:
	var look: Array = Items.info(id).get("look", [])
	if look.is_empty():
		return other
	if look[0] == "veg":
		return (look[4] as Color).lerp(Color(0.5, 0.4, 0.2), 0.2)
	return look[5] if look.size() > 5 and look[5] is Color else other


## "Box of spaghetti": "spaghetti".
static func _bare(n: String) -> String:
	for word: String in ["Can of ", "Big can of ", "Box of ", "Bag of ", "Jar of ", "Pouch of ", "Pack of ", "Bunch of ", "Handful of ", "Head of ", "Freeze dried ", "freeze dried "]:
		n = n.trim_prefix(word)
	return n


# ------------------------------------------------------------------ pots and what is in them

static func is_pot(id: String) -> bool:
	return ItemKinds.COOKWARE.has(id)


static func uses(pot: Dictionary) -> Array:
	return ItemKinds.COOKWARE[pot.id][0]


static func food_in(pot: Dictionary) -> Array:
	return pot.get("holds", [])


static func water_in(pot: Dictionary) -> float:
	var l := Items.liquid(pot)
	return float(l.oz) if l.k == "water" else 0.0


static func empty(pot: Dictionary) -> bool:
	return food_in(pot).is_empty() and Items.liquid(pot).oz < 0.05


## Can it be cooked at all?
static func cookable(it: Dictionary) -> bool:
	return dishes().has(it.id) and not it.has("cooked")


## Fluid ounces of water a food drinks while it boils.
static func thirst(it: Dictionary) -> float:
	if not cookable(it):
		return 0.0
	return maxf(float(dishes()[it.id][1]) - 1.0, 0.0) * grams(it) / GRAMS_OZ


static func grams(it: Dictionary) -> float:
	var f := Foods.facts(it)
	return float(f[0]) * Foods.portions(it) / float(f[2])


static func gain(it: Dictionary) -> float:
	return float(dishes()[it.id][1]) if it.has("cooked") and dishes().has(it.id) else 1.0


static func color(it: Dictionary) -> Color:
	return BURNT if it.has("burnt") else dishes()[it.id][2] if dishes().has(it.id) else STEW


## How far it looks cooked, 0 to 1.
static func shade(it: Dictionary) -> float:
	return 1.0 if it.has("cooked") else clampf(float(it.get("done", 0.0)), 0.0, 1.0)


## Its color in a pot: from raw to ready to burnt.
static func shown(it: Dictionary) -> Color:
	var c := color(it)
	if it.has("burnt") or it.has("cooked"):
		return c
	var raw := _look_color(it.id, c.lightened(0.25))
	if it.id in ["ground_beef", "steak", "pork_chops", "bacon", "lunch_meat", "hot_dogs"]:
		raw = Color(0.66, 0.24, 0.20)
	elif it.id in ["chicken", "food_pail", "fresh_fish", "fish_fillet", "fish", "fish_cut"]:
		raw = Color(0.88, 0.68, 0.60)
	return raw.lerp(c, float(int(shade(it) * 4.0)) / 4.0)


## How a food cooks in this pot, or in the oven: "" for not at all. pot: {} for the bare rack.
static func way(it: Dictionary, pot: Dictionary, oven := false) -> String:
	if not dishes().has(it.id):
		return ""
	var ways: Dictionary = dishes()[it.id][0]
	if oven:
		if ways.has("O"):
			return "O"
		return "" if pot.is_empty() or not "baking" in uses(pot) else "o" if ways.has("o") else "s" if ways.has("s") else ""
	if pot.is_empty():
		return ""
	if "boiling" in uses(pot) and ways.has("b") and (not "frying" in uses(pot) or water_in(pot) > 0.5 or not ways.has("f")):
		return "b"
	if "frying" in uses(pot) and ways.has("f"):
		return "f"
	return "s" if ways.has("s") else ""


## Why a food can't go into a pot, or "".
static func why_not(it: Dictionary, pot: Dictionary) -> String:
	if not Foods.has(it.id):
		return "Only food goes into the %s." % Items.low(Items.title(pot))
	if Fish.too_long(it):
		return "It is too long. Cut it into fillets first."
	if Foods.pack(it):
		return "Open it first."
	if Foods.shut(it):
		return "Open the can first."
	if not it.has("cooked"):
		if not dishes().has(it.id):
			return "There is nothing to cook about that."
		if way(it, pot) == "" and way(it, pot, true) == "":
			var how: Array = dishes()[it.id][0].keys()
			return "That needs %s." % ("a pan" if "f" in how else "a pot to boil in" if "b" in how else "an oven" if "O" in how else "a pot")
	if ItemKinds.HOLDS.has(pot.id) and Items.weight_of(food_in(pot)) + Items.weight(it) + _water_lb(pot) > Items.cap(pot.id) + 0.02:
		return "There is no room for it in the %s." % Items.low(Items.title(pot))
	return ""


static func _water_lb(pot: Dictionary) -> float:
	var l := Items.liquid(pot)
	return float(l.oz) * Items.per_oz(l.k)


## Fluid ounces of water that still go in, beside the food.
static func water_room(pot: Dictionary) -> float:
	if not ItemKinds.VESSELS.has(pot.id):
		return 0.0
	var by_lb := (Items.cap(pot.id) - Items.weight_of(food_in(pot)) - _water_lb(pot)) / Items.per_oz("water")
	return clampf(minf(Items.room(pot, "water"), by_lb), 0.0, 1.0e6)


## Water the food in a pot still needs beyond what is in there.
static func water_missing(pot: Dictionary) -> float:
	if not "boiling" in uses(pot):
		return 0.0
	var needs := 0.0
	var boils := false
	for it: Dictionary in food_in(pot):
		if cookable(it) and way(it, pot) == "b":
			boils = true
			needs += thirst(it)
	return maxf(maxf(needs * 1.1, LEAST_WATER) - water_in(pot), 0.0) if boils else 0.0


## Takes some portions off a food that has more than that.
static func measure(it: Dictionary, portions: int) -> Dictionary:
	var have := Foods.portions(it)
	var out := it.duplicate(true)
	out.erase("on")
	it["left"] = have - portions
	out["left"] = portions
	if Foods.is_a(it.id, "j") and not it.has("open"):
		it["open"] = Foods.clock
		out["open"] = Foods.clock
	return out


## Into the pot, to more of the same if that hasn't begun to cook.
static func add(pot: Dictionary, it: Dictionary) -> void:
	for o: Dictionary in Items.inside(pot):
		if o.id == it.id and not Fish.is_a(it) and not o.has("cooked") and not it.has("cooked") and float(o.get("done", 0.0)) < 0.05 and Foods.stage(o) == Foods.stage(it):
			o["left"] = Foods.portions(o) + Foods.portions(it)
			return
	Items.inside(pot).append(it)


# ------------------------------------------------------------------ heat

static func temp(pot: Dictionary) -> float:
	if not pot.has("hot"):
		return ROOM
	return ROOM + (float(pot.hot[0]) - ROOM) * exp(-maxf(Foods.clock - float(pot.hot[1]), 0.0) * PACE / COOLS)


static func _set_temp(pot: Dictionary, t: float) -> void:
	pot["hot"] = [t, Foods.clock]


## Joules for one degree more.
static func _mass(pot: Dictionary) -> float:
	var sum: float = Items.dry(pot.id) if ItemKinds.VESSELS.has(pot.id) else float(Items.info(pot.id).lb)
	sum *= Foods.GRAMS * 0.5
	for it: Dictionary in food_in(pot):
		sum += grams(it) * gain(it) * 3.0
	return sum + float(Items.liquid(pot).oz) * GRAMS_OZ * 4.18


## A pot on a burner for some seconds (PACE is not in them yet). Returns what happened: [["cooked" or "burnt" or "boils" or "dry", the food or {}], ...].
## slack: how much longer than others a good cook can leave it (Skills).
static func heat(pot: Dictionary, watts: float, seconds: float, slack := 1.0) -> Array:
	var said := []
	var left := seconds * PACE
	while left > 0.001:
		var dt := minf(left, 3.0)
		left -= dt
		_step(pot, watts, dt, slack, said)
	return said


static func _step(pot: Dictionary, watts: float, dt: float, slack: float, said: Array) -> void:
	# (What a pot on the fire loses to the air is in the joules below: it doesn't cool down by the clock as well.)
	var t: float = pot.hot[0] if pot.has("hot") and Foods.clock - float(pot.hot[1]) < 2.0 else temp(pot)
	var wet := float(Items.liquid(pot).oz) > 0.05
	var juicy := not wet and food_in(pot).any(func(f): return way(f, pot) == "s" and not f.has("burnt"))
	var top := BOILS if wet or juicy else PAN if "frying" in uses(pot) else DRY
	var joules := maxf(watts - (t - ROOM) * 1.6, 0.0) * dt
	var warmer := joules / maxf(_mass(pot), 150.0)
	if t + warmer >= top:
		if wet:
			if not pot.has("boils"):
				pot["boils"] = true
				said.append(["boils", {}])
			Items.pour_out(pot, (joules - (top - t) * _mass(pot)) / 2257.0 / GRAMS_OZ * STEAM)
			if float(Items.liquid(pot).oz) <= 0.05 and not food_in(pot).is_empty():
				said.append(["dry", {}])
		t = top
	else:
		t += warmer
		if t < BOILS - 10.0:
			pot.erase("boils")
	_set_temp(pot, t)
	for it: Dictionary in food_in(pot):
		_cook(it, way(it, pot), t, wet, dt / 60.0, slack, pot, said)


## One food for some minutes at `t` degrees.
static func _cook(it: Dictionary, how: String, t: float, wet: bool, minutes: float, slack: float, pot: Dictionary, said: Array) -> void:
	if it.has("burnt") or not dishes().has(it.id):
		return
	var ways: Dictionary = dishes()[it.id][0]
	if how == "":
		how = ways.keys()[0] if it.has("cooked") else ""
		if how == "":
			return
	var needs: float = ways[how][0]
	var rate := 0.0
	match how:
		"b":
			if wet:
				if "pressure_cooker" == pot.get("id", ""):
					needs *= 0.35
				rate = clampf((t - 72.0) / 24.0, 0.0, 1.0)
			elif t > 140.0:
				# Nothing to boil in any more.
				it["dry"] = float(it.get("dry", 0.0)) + minutes / slack
				if float(it.dry) > SCORCH:
					_burn(it, said)
				return
		"s":
			rate = clampf((t - 45.0) / 40.0, 0.0, 1.0)
		_:
			rate = clampf((t - 105.0) / 55.0, 0.0, 1.0) if not wet else clampf((t - 80.0) / 40.0, 0.0, 0.5)
	if wet and it.has("cooked"):
		return                               # (it is only kept warm)
	it["done"] = float(it.get("done", 0.0)) + minutes * rate / needs
	if float(it.done) >= 1.0 and not it.has("cooked"):
		if how == "b":
			var drinks := thirst(it)
			if water_in(pot) < drinks * 0.75:
				it["done"] = 0.98                # it goes on when there is more water
				if not it.has("asked"):
					it["asked"] = true
					said.append(["thirsty", it])
				return
			Items.pour_out(pot, drinks)
		_ready(it, ways[how][1] if not Fish.is_a(it) else Fish.dish(it, ways[how][1]), said)
	elif it.has("cooked") and float(it.done) >= 1.0 + (BURNS - 1.0) * slack * (1.6 if how == "s" else 1.0):
		_burn(it, said)


static func _ready(it: Dictionary, name_: String, said: Array) -> void:
	if Foods.stage(it) == 2:
		it["spoiled"] = true                 # nobody cooks that away
	it["cooked"] = Foods.clock
	it["dish"] = name_
	for key: String in ["of", "v", "asked", "dry", "open", "born"]:
		it.erase(key)
	said.append(["cooked", it])


static func _burn(it: Dictionary, said: Array) -> void:
	if not it.has("cooked"):
		_ready(it, "Burnt " + (_bare(String(Items.info(it.id).n)) if not Fish.is_a(it) else Fish.name_of(it.sp)).to_lower(), [])
	it["burnt"] = true
	said.append(["burnt", it])


## What is in an oven for some seconds: pans with food, and food that needs none. heat_: how hot the oven is.
static func bake(list: Array, heat_: float, seconds: float, slack := 1.0) -> Array:
	var said := []
	var minutes := seconds * PACE / 60.0
	for it: Dictionary in list:
		if is_pot(it.id):
			if not ItemKinds.COOKWARE[it.id][2]:
				continue
			_set_temp(it, move_toward(temp(it), minf(heat_, BOILS if float(Items.liquid(it).oz) > 0.05 else heat_), seconds * PACE * 0.35))
			for f: Dictionary in food_in(it):
				_cook(f, way(f, it, true), heat_, false, minutes, slack, it, said)
		elif way(it, {}, true) == "O":
			_cook(it, "O", heat_, false, minutes, slack, {}, said)
	return said


# ------------------------------------------------------------------ fuel

static func is_fuel(id: String) -> bool:
	return FUELS.has(id)


## How full a bottle of gas is, 0 to 1.
static func full(it: Dictionary) -> float:
	return clampf(float(it.get("full", 1.0)), 0.0, 1.0)


## Pounds of gas that are gone from it.
static func used(it: Dictionary) -> float:
	return float(FUELS[it.id][0]) * (1.0 - full(it))


## Burns so many joules; returns what share of them there was.
static func burn(it: Dictionary, joules: float) -> float:
	if it.is_empty() or joules <= 0.0:
		return 0.0
	var all := float(FUELS[it.id][0]) * float(FUELS[it.id][1])
	var have := full(it) * all
	it["full"] = maxf(have - joules, 0.0) / all
	return clampf(have / joules, 0.0, 1.0)


## Minutes of play one burner of this kind still burns with it.
static func minutes_left(it: Dictionary, kind: String) -> float:
	return full(it) * float(FUELS[it.id][0]) * float(FUELS[it.id][1]) / float(KINDS[kind].burns) / PACE / 60.0


static func fits(kind: String, pot: Dictionary) -> bool:
	var k: Dictionary = KINDS[kind]
	if k.has("fits"):
		return pot.id in k.fits
	if pot.id == "jet_cup" and kind == "electric":
		return false
	return bool(ItemKinds.COOKWARE[pot.id][3 if kind == "fire" else 1])


# ------------------------------------------------------------------ in words

## What it is called once it is out of its box and in a pot.
static func inside(it: Dictionary) -> String:
	return _first_up(_bare(Items.title(it)))


## "raw", "40 %", "cooked", "burnt".
static func how_far(it: Dictionary) -> String:
	if it.has("burnt"):
		return "burnt"
	if it.has("cooked"):
		return "ready"
	var d := float(it.get("done", 0.0))
	return "%d %%" % int(d * 100.0) if d > 0.005 else "not cooked yet"


## What is in a pot, short: "Cooked spaghetti", "2 things", "water".
static func says(pot: Dictionary) -> String:
	var list := food_in(pot)
	var l := Items.liquid(pot)
	var names := list.map(func(f): return inside(f))
	if float(l.oz) > 0.05:
		names.append("%s %s" % [Items.amount(l.oz, l.oz), ItemKinds.LIQUIDS[l.k].n])
	if names.is_empty():
		return "empty"
	return ", ".join(names) if names.size() < 4 else "%s and %d more" % [names[0], names.size() - 1]


## For the line about a food in the lists: how it can be cooked.
static func tip(it: Dictionary) -> String:
	if not cookable(it):
		return ""
	var ways: Dictionary = dishes()[it.id][0]
	var out := []
	for w: String in ways:
		var t := "%d min" % maxi(roundi(float(ways[w][0]) / PACE), 1)
		match w:
			"b": out.append("boil it %s%s" % [t, " with %d oz of water" % ceili(thirst(it) * 1.1) if thirst(it) > 1.0 and thirst(it) < 200.0 else ""])
			"s": out.append("heat it %s in a pot" % t)
			"f": out.append("fry it %s" % t)
			_: out.append("bake it %s" % t)
	return _first_up("%s, or %s" % [", ".join(out.slice(0, -1)), out[-1]] if out.size() > 1 else String(out[0]))


static func _first_up(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)
