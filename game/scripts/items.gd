class_name Items
extends RefCounted
## Things to carry: so far only what cars need. An item is a dictionary:
##   {"id": ..., "class": which cars it fits (CarCatalog.STANDARD ...), "cond": 0 to 100, "fuel": gallons in it, "n": how many, "car": what a key opens}

const FUEL_LB := 6.1                 ## a gallon of gasoline
const GALLONS := 5.0                 ## in a gas can

## lb: [for a standard, a heavy-duty, a sports car] or one number. tool: it is kept, not used up. stack: several lie as one.
const ALL := {
	"car_key": {"n": "Car key", "lb": 0.1, "tool": true},
	# Tools.
	"screwdriver": {"n": "Screwdriver", "lb": 0.4, "tool": true},
	"wrench": {"n": "Wrench", "lb": 1.5, "tool": true},
	"lug_wrench": {"n": "Lug wrench", "lb": 3.0, "tool": true},
	"jack": {"n": "Car jack", "lb": 7.0, "tool": true},
	"gas_can": {"n": "Gas can", "lb": 2.0, "tool": true},
	"duct_tape": {"n": "Duct tape", "lb": 0.5, "stack": true},
	"engine_parts": {"n": "Spare engine parts", "lb": 0.8, "stack": true},
	"bulb": {"n": "Car light bulb", "lb": 0.2, "stack": true},
	# Parts, which fit one class of cars.
	"battery": {"n": "car battery", "lb": [33.0, 44.0, 37.0]},
	"tire": {"n": "tire", "lb": [21.0, 34.0, 24.0]},
	"brake": {"n": "brakes", "lb": [7.0, 11.0, 8.0]},
	"suspension": {"n": "suspension", "lb": [13.0, 20.0, 14.0]},
	"muffler": {"n": "muffler", "lb": [13.0, 19.0, 14.0]},
	"gas_tank": {"n": "gas tank", "lb": [19.0, 28.0, 21.0]},
	"hood": {"n": "hood", "lb": [34.0, 46.0, 32.0]},
	"trunk_lid": {"n": "trunk lid", "lb": [30.0, 44.0, 26.0]},
	"door": {"n": "car door", "lb": [44.0, 58.0, 42.0]},
	"window": {"n": "car window", "lb": [7.0, 9.0, 7.0]},
	"windshield": {"n": "windshield", "lb": [25.0, 34.0, 23.0]},
	"rear_window": {"n": "rear window", "lb": [18.0, 24.0, 17.0]},
}


static func make(id: String, more := {}) -> Dictionary:
	var it := {"id": id}
	it.merge(more)
	if ALL[id].get("stack", false) and not it.has("n"):
		it["n"] = 1
	return it


static func fits_a_class(id: String) -> bool:
	return ALL[id].lb is Array


static func weight(it: Dictionary) -> float:
	var w: Variant = ALL[it.id].lb
	var one: float = w[it.get("class", 0)] if w is Array else w
	return one * int(it.get("n", 1)) + float(it.get("fuel", 0.0)) * FUEL_LB


static func weight_of(list: Array) -> float:
	var sum := 0.0
	for it: Dictionary in list:
		sum += weight(it)
	return sum


static func title(it: Dictionary) -> String:
	var n: String = ALL[it.id].n
	if fits_a_class(it.id):
		n = "%s %s" % [String(CarCatalog.CLASSES[it.get("class", 0)]).capitalize().replace("Heavy Duty", "Heavy-duty"), n]
	elif it.id == "car_key" and it.has("title"):
		n = "Key: %s" % it.title
	return n


## What there is to know about it: how good it is, how full, how many.
static func note(it: Dictionary) -> String:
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
	if ALL[it.id].get("stack", false):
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
