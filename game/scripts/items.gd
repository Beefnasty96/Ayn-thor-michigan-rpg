class_name Items
extends RefCounted
## Things to carry. An item is a dictionary:
##   {"id": ..., "class": which cars it fits (CarCatalog.STANDARD ...), "q": how well it is made (CarState.CHEAP ...), "cond": 0 to 100, "fuel": gallons in it, "n": how many, "car": what a key opens,
##    "title": a name of its own, "of": the furniture it was made with, "v": which of several looks (ItemLooks)}
## What they are: here for cars, tools and weapons, ItemKinds for all the small things that lie about in the world, and furniture light enough
## to carry (FurnitureCatalog, designs with "item": its pounds) is an item by the name of its design.

const FUEL_LB := 6.1                 ## a gallon of gasoline
const GALLONS := 5.0                 ## in a gas can

## lb: [for a standard, a heavy-duty, a sports car] or one number. tool: it is kept, not used up. stack: several lie as one.
const ALL := {
	"car_key": {"n": "Car key", "lb": 0.1, "tool": true, "look": ["key"]},
	# Tools.
	"screwdriver": {"n": "Screwdriver", "lb": 0.4, "tool": true, "look": ["tool", 0.24, 0, 0.013, "red"]},
	"wrench": {"n": "Wrench", "lb": 1.5, "tool": true, "look": ["wrench", 0.24]},
	"lug_wrench": {"n": "Lug wrench", "lb": 3.0, "tool": true, "look": ["cross", 0.42]},
	"jack": {"n": "Car jack", "lb": 7.0, "tool": true, "look": ["jack"]},
	"gas_can": {"n": "Gas can", "lb": 2.0, "tool": true, "look": ["gascan"]},
	"duct_tape": {"n": "Duct tape", "lb": 0.5, "stack": true, "look": ["ring", 0.06, 0.05, 0, "steel"]},
	"engine_parts": {"n": "Spare engine parts", "lb": 0.8, "stack": true, "look": ["parts"]},
	"bulb": {"n": "Car light bulb", "lb": 0.2, "look": ["bulb"]},
	# What the player starts with, see Carry.BELT.
	"pistol": {"n": "Pistol, .45", "lb": 2.4, "tool": true}, "fire_axe": {"n": "Fire axe", "lb": 5.9, "tool": true}, "shovel": {"n": "Shovel", "lb": 4.4, "tool": true},
	"pry_bar": {"n": "Pry bar", "lb": 4.1, "tool": true}, "flashlight": {"n": "Flashlight", "lb": 0.8, "tool": true, "look": ["flashlight"]},
	# Parts, which fit one class of cars.
	"battery": {"n": "car battery", "lb": [33.0, 44.0, 37.0], "look": ["battery"]},
	"tire": {"n": "tire", "lb": [21.0, 34.0, 24.0], "look": ["tire"]},
	"brake": {"n": "brakes", "lb": [7.0, 11.0, 8.0], "look": ["brake"]},
	"suspension": {"n": "suspension", "lb": [13.0, 20.0, 14.0], "look": ["spring"]},
	"muffler": {"n": "muffler", "lb": [13.0, 19.0, 14.0], "look": ["muffler"]},
	"gas_tank": {"n": "gas tank", "lb": [19.0, 28.0, 21.0], "look": ["box", 0.75, 0.20, 0.45, "steel"]},
	"hood": {"n": "hood", "lb": [34.0, 46.0, 32.0], "look": ["panel", 1.30, 0.05, 1.0, "bright"]},
	"trunk_lid": {"n": "trunk lid", "lb": [30.0, 44.0, 26.0], "look": ["panel", 1.25, 0.05, 0.75, "bright"]},
	"door": {"n": "car door", "lb": [44.0, 58.0, 42.0], "look": ["panel", 1.05, 0.10, 0.95, "bright"]},
	"window": {"n": "car window", "lb": [7.0, 9.0, 7.0], "look": ["panel", 0.80, 0.006, 0.42, "glass"]},
	"windshield": {"n": "windshield", "lb": [25.0, 34.0, 23.0], "look": ["panel", 1.30, 0.008, 0.70, "glass"]},
	"rear_window": {"n": "rear window", "lb": [18.0, 24.0, 17.0], "look": ["panel", 1.20, 0.008, 0.50, "glass"]},
}


## {"n": name, "lb": pounds, ...} of what is called `id`.
static func info(id: String) -> Dictionary:
	if ALL.has(id):
		return ALL[id]
	if ItemKinds.ALL.has(id):
		return ItemKinds.ALL[id]
	if FurnitureCatalog.has(id):
		var d := FurnitureCatalog.design(id)
		if d.has("item"):
			return {"n": String(d.n)[0].to_upper() + String(d.n).substr(1), "lb": float(d.item), "piece": true, "wall": d.has("hang")}
	return {"n": id.capitalize(), "lb": 1.0}


static func known(id: String) -> bool:
	return ALL.has(id) or ItemKinds.ALL.has(id) or (FurnitureCatalog.has(id) and FurnitureCatalog.design(id).has("item"))


static func make(id: String, more := {}) -> Dictionary:
	var it := {"id": id}
	it.merge(more)
	if info(id).get("stack", false) and not it.has("n"):
		it["n"] = 1
	return it


static func fits_a_class(id: String) -> bool:
	return info(id).lb is Array


static func weight(it: Dictionary) -> float:
	var w: Variant = info(it.id).lb
	var one: float = w[it.get("class", 0)] if w is Array else w
	return one * int(it.get("n", 1)) + float(it.get("fuel", 0.0)) * FUEL_LB


static func weight_of(list: Array) -> float:
	var sum := 0.0
	for it: Dictionary in list:
		sum += weight(it)
	return sum


static func title(it: Dictionary) -> String:
	var what := info(it.id)
	var n: String = what.n
	if what.get("piece", false) and it.has("of"):
		return FurnitureCatalog.title(FurnitureCatalog.design(it.id), it.of.l)
	if fits_a_class(it.id):
		n = "%s %s %s" % [String(CarState.QUALITY[CarState.made_of(it)]).capitalize(), CarCatalog.CLASSES[it.get("class", 0)], n]
	elif it.id == "bulb":
		n = "%s %s" % [String(CarState.QUALITY[CarState.made_of(it)]).capitalize(), n.to_lower()]
	elif it.id == "car_key" and it.has("title"):
		n = "Key: %s" % it.title
	elif it.has("title"):
		n = it.title
	return n


## What there is to know about it: how good it is, how full, how many.
static func note(it: Dictionary) -> String:
	if it.id == "pistol":
		return "%d + %d rounds" % [int(it.get("rounds", 0)), int(it.get("chamber", 0))]
	if it.id == "gas_can":
		var g: float = it.get("fuel", 0.0)
		return "empty" if g < 0.05 else "%.1f gal" % g
	if it.has("cond"):
		return "%d%%" % roundi(it.cond)
	if int(it.get("n", 1)) > 1:
		return "x %d" % int(it.n)
	return ""


## Adds one to a list. Things that stack lie together.
static func add(list: Array, it: Dictionary) -> void:
	if info(it.id).get("stack", false):
		for have: Dictionary in list:
			if have.id == it.id:
				have.n = int(have.n) + int(it.n)
				return
	list.append(it)


static func has(list: Array, id: String) -> bool:
	return list.any(func(it): return it.id == id)


static func count(list: Array, id: String) -> int:
	var sum := 0
	for it: Dictionary in list:
		if it.id == id:
			sum += int(it.get("n", 1))
	return sum


## Takes `n` of a thing that stacks out of a list.
static func use(list: Array, id: String, n := 1) -> bool:
	for it: Dictionary in list:
		if it.id == id and int(it.get("n", 1)) >= n:
			it.n = int(it.get("n", 1)) - n
			if it.n <= 0:
				list.erase(it)
			return true
	return false
