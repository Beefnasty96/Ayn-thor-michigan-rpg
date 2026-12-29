class_name CarLoot
extends RefCounted
## Where things for cars are found: in cars, garages, basements, workshops and gas stations. And where the keys are.

const SUPPLIES := ["gas_can", "duct_tape", "engine_parts", "bulb"]      ## (tools: see ToolLoot)
const BOATING := ["spark_plugs", "fuel_filter", "impeller", "propeller", "hull_patch", "bilge_pump", "lower_unit", "motor_oil"]      ## for boats with a motor
const LOOSE := ["battery", "tire", "brake", "suspension", "muffler", "window"]
## What a workshop has whole racks of: [name of the furniture, what, from how many, to how many].
## (The tires, batteries and exhausts on their racks are things one sees and takes: see `thing()` in VulvaleanMaker.)
const STOCK := [["rack of car doors", "door", 1, 3], ["brake lathe", "brake", 1, 2], ["parts shelves", "engine_parts", 0, 2],
	["parts bench", "engine_parts", 0, 2], ["bolt bins", "engine_parts", 0, 1]]

## What trucks and vans carry: [how many have anything, share of what they can carry (at most), what: rows of goods (see ItemKinds.GOODS)
## and things, each as often as it is here].
const PARCELS := ["carton", "carton", "packaged_goods", "packaged_goods", "shoe_box", "g_gadgets", "g_toys", "g_games", "g_makeup", "book", "g_meds", "g_school", "folded_clothes", "g_kitchen", "power_drill", "laptop"]
const MOVING := ["carton", "carton", "archive_box", "comforter", "table_lamp", "rolled_rug", "new_tv", "microwave", "toaster", "stereo", "g_kitchen", "g_kitchen", "book", "board_game", "folded_clothes", "coat",
	"bicycle", "guitar", "old_lamp", "small_radio", "rope", "duct_tape", "vase", "g_clean", "backpack", "hand_tools", "small_plant"]
const GROCERIES := ["carton", "g_cans", "g_cans", "g_cereal", "g_pasta", "g_jars", "g_water", "water_case", "g_soda", "g_chips", "g_pets", "g_clean", "g_paper", "g_paper", "g_baby", "g_shampoo", "g_meds", "g_tools", "g_oil",
	"g_garden", "g_coffee", "flat_pack", "new_tv"]
const CARGO := {
	"upset": [0.85, 0.10, PARCELS], "fedup": [0.85, 0.10, PARCELS], "scamazon": [0.90, 0.14, PARCELS],
	"postal": [0.80, 0.06, ["carton", "packaged_goods", "packaged_goods", "greeting_card", "magazine", "flyer", "book", "seed_packets", "g_meds", "g_games"]],
	"blunder": [0.90, 0.05, ["g_bread", "g_bread", "g_bread", "bread_crate", "donut", "muffin"]],
	"allmart_truck": [0.90, 0.12, GROCERIES], "weijer_truck": [0.90, 0.12, GROCERIES],
	"u_howl": [0.45, 0.10, MOVING], "u_howl_big": [0.55, 0.08, MOVING], "penskunk": [0.60, 0.09, MOVING + ["flat_pack", "flat_pack", "carton", "carton"]],
	"poomaster": [0.55, 0.10, ["hand_tools", "tool_case", "power_drill", "g_tools", "g_tools", "g_paint", "rope", "work_gloves", "trash_bags", "propane_tank", "drink_cooler", "socket_set", "g_oil",
		"wrench_set", "adjustable_wrench", "hacksaw", "pliers", "multimeter", "breaker_bar"]],
}
## What is in the lockers of fire engines: [thing, how often, at most how many].
const ENGINE := [["fire_axe", 0.8, 2], ["pry_bar", 0.8, 2], ["fire_hose", 0.9, 5], ["air_pack", 0.7, 3], ["air_bottle", 0.7, 4], ["trauma_bag", 0.7, 2], ["fire_coat", 0.6, 3], ["fire_helmet", 0.6, 3], ["fire_boots", 0.4, 2],
	["flashlight", 0.7, 2], ["rope", 0.8, 3], ["work_gloves", 0.6, 3], ["bandage_box", 0.6, 4], ["gas_can", 0.5, 1], ["bucket", 0.2, 1],
	["bottle_jack", 0.4, 1], ["hacksaw", 0.4, 1], ["wrench_set", 0.3, 1], ["glass_cups", 0.3, 1], ["slim_jim", 0.3, 1], ["jumper_cables", 0.3, 1]]
## The same in army trucks. "Issued to: nobody, for once."
const ARMY := [["ration_carton", 0.45, 2], ["ammo_can", 0.4, 2], ["ammo_rifle", 0.35, 3], ["bulletproof_vest", 0.3, 2], ["army_helmet", 0.45, 2], ["backpack", 0.35, 2], ["gas_can", 0.35, 1], ["rope", 0.4, 1], ["trauma_bag", 0.2, 1],
	["blanket", 0.35, 2], ["binoculars", 0.2, 1], ["flashlight", 0.4, 1], ["shovel", 0.45, 1], ["pickaxe", 0.25, 1], ["hatchet", 0.3, 1], ["bandage_box", 0.3, 2],
	["mre", 0.6, 8], ["water_can", 0.45, 2], ["army_canteen", 0.35, 2], ["alice_pack", 0.2, 1], ["molle_ruck", 0.18, 1], ["sleep_system", 0.25, 2], ["wool_blanket", 0.25, 2], ["camo_net", 0.3, 1], ["army_cot", 0.15, 2],
	["folding_shovel", 0.3, 2], ["pup_tent", 0.2, 1], ["crew_tent", 0.1, 1], ["web_gear", 0.2, 1], ["plate_carrier", 0.12, 1], ["angle_light", 0.3, 2], ["field_radio", 0.12, 1], ["glow_stick", 0.3, 5], ["army_first_aid", 0.35, 2],
	["jumper_cables", 0.35, 1], ["bottle_jack", 0.35, 1], ["wrench_set", 0.25, 1], ["breaker_bar", 0.2, 1], ["lug_wrench", 0.35, 1]]
const MOST := 60                             ## things


## Trunk and glove box.
static func fill(c: CarState, how: String, rng: RandomNumberGenerator) -> void:
	_fill(c, how, rng)
	if how != "new":
		BookLoot.in_car(c.id, c.trunk, c.glove)


static func _fill(c: CarState, how: String, rng: RandomNumberGenerator) -> void:
	if c.key_at == "glove":
		c.glove.append(key(c))
	if rng.randf() < 0.10:
		c.glove.append(Items.make("screwdriver"))
	if rng.randf() < 0.08:
		c.glove.append(_part("bulb", rng))
	if how in ["new", "used"]:
		return
	if rng.randf() < 0.04:
		c.glove.append(Items.make(["pocket_knife", "folding_knife", "multitool"][rng.randi() % 3]))
	if String(c.kind).begins_with("fire_") or CarCatalog.ARMY.has(c.kind):
		for e: Array in ENGINE if String(c.kind).begins_with("fire_") else ARMY:
			for _k in rng.randi_range(1, e[2]) if rng.randf() < float(e[1]) * (0.4 if how == "wreck" else 1.0) else 0:
				_put(c.trunk, MedLoot.found(e[0], rng) if e[0] in Medicine.KITS else Items.make(e[0]), c.info().trunk)
		return
	if CARGO.has(c.kind):
		_cargo(c, 0.4 if how == "wreck" else 1.0, rng)
	if how == "wreck":
		return
	# Most drive around with a spare tire and what it takes to change it.
	if rng.randf() < 0.42:
		c.trunk.append(Items.make("tire", {"class": c.info()["class"], "cond": rng.randi_range(35, 95), "q": _quality(rng)}))
	if rng.randf() < 0.45:
		c.trunk.append(Items.make("jack"))
		c.trunk.append(Items.make("lug_wrench"))
	if rng.randf() < 0.10:
		c.trunk.append(Items.make("gas_can", {"fuel": snappedf(rng.randf() * 3.0, 0.1) if rng.randf() < 0.5 else 0.0}))
	if rng.randf() < 0.07:
		c.trunk.append(Items.make("duct_tape", {"n": rng.randi_range(1, 3)}))
	GearLoot.in_trunk(c)
	MedLoot.in_car(c)
	SewLoot.in_trunk(c)
	ToolLoot.in_trunk(c)


## The load of a truck or van. Somebody may have been at it before.
static func _cargo(c: CarState, left: float, rng: RandomNumberGenerator) -> void:
	var how: Array = CARGO[c.kind]
	if rng.randf() > how[0]:
		return
	var most: float = c.info().trunk * how[1] * rng.randf_range(0.25, 1.0) * left
	var lb := 0.0
	var things := []
	while lb < most and things.size() < MOST:
		var what: String = how[2][rng.randi() % how[2].size()]
		var row := ItemKinds.GOODS.has(what)
		for _k in rng.randi_range(2, 7) if row or what in ["carton", "packaged_goods", "shoe_box"] else 1:
			var it := Items.make(ItemKinds.one_of(what, rng) if row else what, ToolLoot.in_case(rng.randi()) if what == "tool_case" else {})
			if it.id in Medicine.KITS:
				MedLoot.fill_kit(it, rng)
			SewLoot.fill(it, rng)
			lb += Items.weight(it)
			things.append(it)
	for it: Dictionary in things:
		Items.add(c.trunk, it)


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
	# How likely each of the supplies and each part is here.
	var odds := 0.0
	var parts := 0.0
	for e: Array in STOCK:
		if n.contains(e[0]):
			for _k in rng.randi_range(e[2], e[3]):
				_put(out, _part(e[1], rng), lb)
			break
	if _any(n, ["toolbox", "tool cart", "tool chest", "tool cabinet", "mechanic's bench", "engine bench", "workbench"]):
		odds = 0.40
	elif _any(n, ["garage", "heavy-duty shelving", "homemade shelves", "utility shel", "pegboard"]) or room in ["cl_workshop", "garage"]:
		odds = 0.16
		parts = 0.10
	elif (room.begins_with("vv_") or room in ["dl_service", "dl_parts", "dl_store"]) and _any(n, ["shel", "bench", "cabinet", "bin"]):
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
	if odds == 0.0 or room == "mine":
		return out
	var in_box := ToolLoot._any(n, ["toolbox", "tool c"])
	for t: String in SUPPLIES:
		if rng.randf() >= odds * (0.6 if t == "gas_can" else 1.0) or t == "gas_can" and in_box:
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
	for t: String in BOATING:
		if rng.randf() < odds * (0.10 if t in ["propeller", "bilge_pump", "lower_unit"] else 0.45 if t == "motor_oil" else 0.24):
			_put(out, boat_part(t, rng), lb)
	return out


static func boat_part(id: String, rng: RandomNumberGenerator) -> Dictionary:
	if id in Items.OUTBOARD:
		return Items.make(id, {"class": int(rng.randf() < 0.55), "cond": rng.randi_range(30, 100), "q": _quality(rng)})
	return Items.make(id, {"cond": rng.randi_range(55, 100), "q": _quality(rng)} if id in Items.GRADED else {})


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
	elif _any(n, ["turnout gear"]):
		score = 2                            # in somebody's coat
	elif _any(n, ["cabinet", "closet", "wardrobe", "counter", "file"]):
		score = 1
	if score > 0 and (_any(room, ["bed", "foyer", "kitchen", "office", "living"]) or room == "vv_office"):
		score += 1
	return score
