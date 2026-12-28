class_name CarLoot
extends RefCounted
## Where things for cars are found: in cars, garages, basements, workshops and gas stations. And where the keys are.

const TOOLS := ["screwdriver", "wrench", "lug_wrench", "jack", "gas_can", "duct_tape", "engine_parts", "bulb"]
const LOOSE := ["battery", "tire", "brake", "suspension", "muffler", "window"]
## What a workshop has whole racks of: [name of the furniture, what, from how many, to how many].
## (The tires, batteries and exhausts on their racks are things one sees and takes: see `thing()` in VulvaleanMaker.)
const STOCK := [["rack of car doors", "door", 1, 3], ["brake lathe", "brake", 1, 2], ["parts shelves", "engine_parts", 0, 2],
	["parts bench", "engine_parts", 0, 2], ["bolt bins", "engine_parts", 0, 1]]


## Trunk and glove box.
static func fill(c: CarState, how: String, rng: RandomNumberGenerator) -> void:
	if c.key_at == "glove":
		c.glove.append(key(c))
	if rng.randf() < 0.10:
		c.glove.append(Items.make("screwdriver"))
	if rng.randf() < 0.08:
		c.glove.append(_part("bulb", rng))
	if how in ["new", "wreck"]:
		return
	# Most drive around with a spare tire and what it takes to change it.
	if rng.randf() < 0.42:
		c.trunk.append(Items.make("tire", {"class": c.info()["class"], "cond": rng.randi_range(35, 95), "q": _quality(rng)}))
	if rng.randf() < 0.45:
		c.trunk.append(Items.make("jack"))
		c.trunk.append(Items.make("lug_wrench"))
	if rng.randf() < 0.10:
		c.trunk.append(Items.make("gas_can", {"fuel": snappedf(rng.randf() * 3.0, 0.1) if rng.randf() < 0.5 else 0.0}))
	if rng.randf() < 0.08:
		c.trunk.append(Items.make("wrench"))
	if rng.randf() < 0.07:
		c.trunk.append(Items.make("duct_tape", {"n": rng.randi_range(1, 3)}))


static func key(c: CarState) -> Dictionary:
	return Items.make("car_key", {"car": c.id, "title": c.title()})


static func _any(text: String, words: Array) -> bool:
	return words.any(func(w): return text.contains(w))


## What lies in a piece of furniture, the same every time. c: the container (Searcher).
static func in_container(c: Dictionary) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/loot")
	var n: String = String(c.name).to_lower()
	var room: String = c.get("room", "")
	var lb: float = c.lb
	# How likely each tool and each part is here.
	var odds := 0.0
	var parts := 0.0
	for e: Array in STOCK:
		if n.contains(e[0]):
			for _k in rng.randi_range(e[2], e[3]):
				_put(out, _part(e[1], rng), lb)
			break
	if _any(n, ["toolbox", "tool cart", "tool chest", "mechanic's bench", "engine bench", "workbench"]):
		odds = 0.40
	elif _any(n, ["garage", "heavy-duty shelving", "homemade shelves", "utility shel", "pegboard"]) or room in ["cl_workshop", "garage"]:
		odds = 0.16
		parts = 0.10
	elif room.begins_with("vv_") and _any(n, ["shel", "bench", "cabinet", "bin"]):
		odds = 0.14
		parts = 0.16
	elif room in ["cl_utility", "cl_storage", "cl_main", "storage", "supply", "janitor"]:
		odds = 0.06
		parts = 0.015
	elif room.begins_with("sb_") and _any(n, ["shelf", "display"]):
		odds = 0.05
	elif n.contains("drawers") and room == "kitchen":
		odds = 0.015
	if n.contains("flammables"):
		_put(out, Items.make("gas_can", {"fuel": snappedf(rng.randf_range(1.0, Items.GALLONS), 0.1) if rng.randf() < 0.7 else 0.0}), lb)
	if odds == 0.0:
		return out
	for t: String in TOOLS:
		if rng.randf() >= odds * (0.6 if t in ["jack", "gas_can"] else 1.0):
			continue
		var it := Items.make(t)
		match t:
			"gas_can":
				Items.pour_in(it, "gas", (snappedf(rng.randf_range(0.5, Items.GALLONS), 0.1) if rng.randf() < 0.45 else 0.0) * Items.OZ)
			"engine_parts":
				it.n = rng.randi_range(2, 7)
			"duct_tape":
				it.n = rng.randi_range(1, 4)
			"bulb":
				for _k in rng.randi_range(0, 3):
					_put(out, _part(t, rng), lb)
				it = _part(t, rng)
		_put(out, it, lb)
	for t: String in LOOSE:
		if rng.randf() < parts:
			_put(out, _part(t, rng), lb)
	return out


static func _part(id: String, rng: RandomNumberGenerator) -> Dictionary:
	if id == "bulb":
		return Items.make(id, {"q": _quality(rng), "cond": 100})
	if not Items.fits_a_class(id):
		return Items.make(id, {"n": rng.randi_range(3, 9)} if id == "engine_parts" else {})
	var it := Items.make(id, {"class": [0, 0, 0, 1, 1, 2][rng.randi() % 6], "cond": rng.randi_range(25, 100), "q": _quality(rng)})
	if id == "battery":
		it["charge"] = snappedf(rng.randf(), 0.01)
	return it


## How well a loose part was made.
static func _quality(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	return CarState.CHEAP if r < 0.30 else CarState.PREMIUM if r > 0.84 else CarState.FACTORY


static func _put(list: Array, it: Dictionary, most: float) -> void:
	if Items.weight(it) + Items.weight_of(list) <= most:
		Items.add(list, it)


## Of the containers in a building, the one the key of car `id` is in, "" if there is none.
static func place_of_key(id: String, containers: Array) -> String:
	var best := ""
	var most := -1.0
	for c: Dictionary in containers:
		var score := key_place(c)
		if score > 0:
			var luck := pow(float(hash(id + String(c.key)) & 0xFFFFF) / 1048576.0, 1.0 / score)
			if luck > most:
				most = luck
				best = c.key
	return best


## Is this a place where somebody would put a car key? More is better, 0 is no.
static func key_place(c: Dictionary) -> int:
	var n: String = String(c.name).to_lower()
	var room: String = c.get("room", "")
	var score := 0
	if _any(n, ["key board", "key cabinet"]):
		return 40
	if room.begins_with("cl_"):
		return 0                             # nobody goes down to the basement for them
	if _any(n, ["nightstand", "bedside", "dresser", "drawer", "desk", "end table", "console", "entry cabinet", "hall tree", "front counter"]):
		score = 3
	elif _any(n, ["cabinet", "closet", "wardrobe", "counter", "file"]):
		score = 1
	if score > 0 and (_any(room, ["bed", "foyer", "kitchen", "office", "living"]) or room == "vv_office"):
		score += 1
	return score
