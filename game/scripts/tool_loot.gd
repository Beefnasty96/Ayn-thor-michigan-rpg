class_name ToolLoot
extends RefCounted
## Where tools lie out of sight: in the toolboxes, carts and benches of mechanics, in toolboxes, workbenches and garages at home, in barns and
## sheds, in what the maintenance of schools, hospitals and hotels has, at gas stations and in the trunks of cars. The same in every game, and
## fewer where others have been before (Ransack). What lies about for everybody to see is drawn by the makers of the furniture.

## id: how often it is there, in a box of the usual size.
const MECHANIC := {"screwdriver": 0.85, "wrench": 0.85, "pliers": 0.7, "socket_set": 0.6, "wrench_set": 0.45, "adjustable_wrench": 0.4, "hammer": 0.4, "screwdriver_set": 0.35, "rubber_mallet": 0.35, "breaker_bar": 0.35, "torque_wrench": 0.3,
	"spray_lube": 0.35, "trim_tool": 0.3, "caliper_tool": 0.28, "hacksaw": 0.25, "impact_gun": 0.22, "multimeter": 0.25, "lug_wrench": 0.2, "spring_compressor": 0.16, "scan_tool": 0.14, "pipe_cutter": 0.12, "tire_plugs": 0.2, "glass_cups": 0.06, "slim_jim": 0.05,
	"power_drill": 0.12, "work_gloves": 0.25, "rag": 0.4, "tape_measure": 0.1}
const SHELVES := {"jack_stand": 0.2, "bottle_jack": 0.16, "jack": 0.10, "floor_jack": 0.05, "jumper_cables": 0.2, "spray_lube": 0.35, "tire_plugs": 0.3, "tire_pump": 0.08, "caliper_tool": 0.08, "spring_compressor": 0.08, "glass_cups": 0.08, "pipe_cutter": 0.07,
	"jump_pack": 0.08, "scan_tool": 0.05, "multimeter": 0.05, "slim_jim": 0.06, "torque_wrench": 0.05, "impact_gun": 0.05, "work_gloves": 0.15, "wrench": 0.12, "screwdriver": 0.10, "lug_wrench": 0.10}
const COMPUTER := {"scan_tool": 0.8, "multimeter": 0.5}
const TOOLBOX := {"screwdriver": 0.7, "wrench": 0.6, "pliers": 0.6, "hammer": 0.55, "adjustable_wrench": 0.4, "tape_measure": 0.4, "socket_set": 0.25, "screwdriver_set": 0.2, "wrench_set": 0.18, "hacksaw": 0.2, "handsaw": 0.12, "nails": 0.3, "rubber_mallet": 0.14,
	"spray_lube": 0.2, "power_drill": 0.12, "work_gloves": 0.2, "multimeter": 0.09, "breaker_bar": 0.07, "torque_wrench": 0.06, "jumper_cables": 0.08, "tire_plugs": 0.07, "impact_gun": 0.04, "trim_tool": 0.04, "caliper_tool": 0.03, "padlock": 0.06, "lug_wrench": 0.08}
const GARAGE := {"jack": 0.12, "lug_wrench": 0.12, "jumper_cables": 0.14, "tire_pump": 0.12, "screwdriver": 0.12, "wrench": 0.10, "hammer": 0.12, "pliers": 0.08, "bottle_jack": 0.06, "jack_stand": 0.08, "tire_plugs": 0.06, "hacksaw": 0.06, "floor_jack": 0.045,
	"rubber_mallet": 0.05, "socket_set": 0.06, "power_drill": 0.06, "hand_tools": 0.05, "adjustable_wrench": 0.06, "jump_pack": 0.035, "spray_lube": 0.12, "handsaw": 0.06, "work_gloves": 0.10, "extension_cord": 0.10, "tape_measure": 0.06, "nails": 0.08}
const CLOSET := {"screwdriver": 0.10, "pliers": 0.07, "hammer": 0.08, "adjustable_wrench": 0.07, "wrench": 0.05, "tape_measure": 0.05, "hacksaw": 0.03, "work_gloves": 0.10, "spray_lube": 0.06, "multimeter": 0.02, "jack": 0.03, "lug_wrench": 0.03, "jumper_cables": 0.03}
const STATION := {"jumper_cables": 0.12, "tire_plugs": 0.12, "tire_pump": 0.07, "screwdriver": 0.05, "lug_wrench": 0.04, "jump_pack": 0.03, "wrench": 0.04, "work_gloves": 0.06, "spray_lube": 0.08}
const DRAWER := {"screwdriver": 0.05, "pliers": 0.03, "hammer": 0.03, "tape_measure": 0.04, "adjustable_wrench": 0.015}
const POLICE := {"slim_jim": 0.10, "jumper_cables": 0.06, "work_gloves": 0.05}

## In trunks: of any car, of those who work with their hands, of those who open cars for a living.
const TRUNK := {"jumper_cables": 0.18, "tire_pump": 0.05, "tire_plugs": 0.04, "screwdriver": 0.05, "wrench": 0.04, "jump_pack": 0.025, "breaker_bar": 0.015, "socket_set": 0.02, "work_gloves": 0.05, "adjustable_wrench": 0.02}
const WORK := {"hammer": 0.16, "pliers": 0.14, "tape_measure": 0.14, "adjustable_wrench": 0.12, "screwdriver": 0.12, "wrench": 0.10, "socket_set": 0.08, "wrench_set": 0.06, "hand_tools": 0.07, "power_drill": 0.08, "work_gloves": 0.16, "breaker_bar": 0.05,
	"bottle_jack": 0.05, "hacksaw": 0.05, "nails": 0.10, "rubber_mallet": 0.04, "floor_jack": 0.012}
const PATROL := {"slim_jim": 0.45, "jumper_cables": 0.5, "jump_pack": 0.12}

const PATROLS := ["police", "trooper", "sheriff"]

## What is in a tool case that somebody left standing about.
const CASE := {"screwdriver": 0.9, "wrench": 0.8, "pliers": 0.8, "socket_set": 0.4, "adjustable_wrench": 0.4, "hammer": 0.4, "hacksaw": 0.2, "tape_measure": 0.4, "multimeter": 0.15, "trim_tool": 0.2}

## Rooms of people who work on machines: their toolboxes are full of better tools.
const SHOPS := ["vv_", "dl_", "ap_", "mb_", "fs_", "sc_", "pd_", "hp_", "st_"]
const BOXES := ["toolbox", "tool cart", "tool chest", "tool cabinet", "mechanic's bench", "engine bench", "parts bench", "bench with", "workbench"]
const USUAL := 350.0                 ## pounds a toolbox of the usual size holds


static func put_in(c: Dictionary, list: Array) -> void:
	if c.has("owner"):
		return                               # somebody set it up or moved it: it has what they left in it
	var from := table(c)
	if from.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/tools")
	var much := lerpf(0.30, 1.0, FoodLoot.left_in(c))
	if from == MECHANIC or from == TOOLBOX:
		much *= clampf(sqrt(float(c.lb) / USUAL), 0.6, 1.6)
	_fill(from, list, float(c.lb), much, rng)


static func _any(text: String, words: Array) -> bool:
	return words.any(func(w): return text.contains(w))


## What could be in a container, or {}.
static func table(c: Dictionary) -> Dictionary:
	var n := String(c.name).to_lower()
	var room: String = c.get("room", "")
	var shop := room.left(3) in SHOPS
	if _any(n, BOXES):
		return MECHANIC if shop or n.contains("mechanic") else TOOLBOX
	if n.contains("diagnostic computer"):
		return COMPUTER
	if _any(n, ["fridge", "refrig", "freezer", "washer", "dryer", "sink", "trash", "file", "bed", "ammunition", "medicine", "vending"]):
		return {}
	if (room.begins_with("vv_") or room in ["dl_service", "dl_parts", "dl_store", "mb_motor"]) and _any(n, ["shel", "bench", "cabinet", "bin"]):
		return SHELVES if not _any(n, ["oil", "paint"]) else {}
	if room.begins_with("pd_") and n.contains("locker"):
		return POLICE
	if room.begins_with("sb_"):
		return STATION if _any(n, ["shelf", "display", "shelves"]) else {}
	if _any(n, ["garage", "heavy-duty shelving", "homemade shelves", "utility shel", "pegboard", "potting bench"]) or room in ["garage", "cl_workshop", "shed", "barn", "maintenance"]:
		return GARAGE
	if room in ["cl_utility", "cl_storage", "cl_main", "storage", "supply", "janitor", "utility"]:
		return CLOSET
	return DRAWER if n.contains("drawers") and room == "kitchen" else {}


static func in_trunk(c: CarState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.id) + "/tools")
	var most := float(c.info().trunk) - 60.0
	_fill(TRUNK, c.trunk, most, 1.0, rng)
	if String(CarCatalog.shape(c.kind).form) == "pickup" or String(CarCatalog.ALL[c.kind].shape) == "van":
		_fill(WORK, c.trunk, most, 1.0, rng)
	if String(c.kind) in PATROLS:
		_fill(PATROL, c.trunk, most, 1.0, rng)


## A tool case with what is in it: goes into the item (FurnitureKit.thing()).
static func in_case(seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, "case"])
	var list := []
	_fill(CASE, list, Items.cap("tool_case"), 0.8, rng)
	return {"holds": list}


static func _fill(from: Dictionary, list: Array, most: float, much: float, rng: RandomNumberGenerator) -> void:
	for id: String in from:
		var luck := rng.randf()
		var v := rng.randi() % 8
		var n := rng.randi_range(1, 3)
		if luck >= minf(float(from[id]) * much, 0.95):
			continue
		var it := Items.make(id, {"v": v})
		match id:
			"tire_plugs":
				it.n = n
			"jump_pack":
				it["cond"] = [100, 66, 33][n - 1]
		for _k in (2 if id == "jack_stand" else 1):       # they come in pairs
			if Items.weight_of(list) + Items.weight(it) <= most * 0.95:
				Items.add(list, it.duplicate(true))
