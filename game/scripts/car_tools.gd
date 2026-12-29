class_name CarTools
extends RefCounted
## Tools for working on cars and boats: what they are, which jobs each of them does, and how much better than the plainest one. The parts of
## a car (CarState.PARTS) say what a job needs: "screwdriver", "wrench", "lug_wrench", "jack". Any tool under that name in NEEDS does it, the
## best one at hand is used. Those in HELPS are not needed, but make a job faster or likelier to work out. Where they lie: ToolLoot.
## A new tool is a line in ALL (or any other item), one in NEEDS or HELPS, one in ABOUT, a model in ToolModels and a place in ToolLoot.

## The items themselves, see Items. (Some tools were there before: see there and in ItemKinds.)
const ALL := {
	"adjustable_wrench": {"n": "Adjustable wrench", "lb": 0.9, "shelf": "g_tools", "look": ["car_tool"]},
	"wrench_set": {"n": "Set of wrenches", "lb": 4.5, "shelf": "g_tools", "look": ["car_tool"]},
	"screwdriver_set": {"n": "Set of screwdrivers", "lb": 1.8, "shelf": "g_tools", "look": ["car_tool"]},
	"breaker_bar": {"n": "Breaker bar", "lb": 3.8, "look": ["car_tool"]},
	"torque_wrench": {"n": "Torque wrench", "lb": 3.4, "look": ["car_tool"]},
	"rubber_mallet": {"n": "Rubber mallet", "lb": 1.6, "shelf": "g_tools", "look": ["car_tool"]},
	"hacksaw": {"n": "Hacksaw", "lb": 1.3, "shelf": "g_tools", "look": ["car_tool"]},
	"pipe_cutter": {"n": "Exhaust pipe cutter", "lb": 4.0, "look": ["car_tool"]},
	"bottle_jack": {"n": "Bottle jack", "lb": 8.5, "look": ["car_tool"]},
	"floor_jack": {"n": "Floor jack", "lb": 33.0, "look": ["car_tool"]},
	"caliper_tool": {"n": "Brake caliper tool", "lb": 2.6, "look": ["car_tool"]},
	"spring_compressor": {"n": "Spring compressor", "lb": 6.5, "look": ["car_tool"]},
	"glass_cups": {"n": "Glass suction cups", "lb": 1.8, "look": ["car_tool"]},
	"trim_tool": {"n": "Trim tools", "lb": 0.3, "look": ["car_tool"]},
	"multimeter": {"n": "Multimeter", "lb": 0.8, "shelf": "g_tools", "look": ["car_tool"]},
	"scan_tool": {"n": "Engine code reader", "lb": 1.1, "look": ["car_tool"]},
	"jumper_cables": {"n": "Jumper cables", "lb": 4.8, "shelf": "g_oil", "look": ["car_tool"]},
	"jump_pack": {"n": "Jump pack", "lb": 3.2, "look": ["car_tool"]},
	"slim_jim": {"n": "Slim jim", "lb": 0.5, "look": ["car_tool"]},
	"tire_pump": {"n": "Tire pump", "lb": 3.5, "shelf": "g_oil", "look": ["car_tool"]},
	"tire_plugs": {"n": "Tire plug kit", "lb": 0.4, "stack": true, "shelf": "g_oil", "look": ["car_tool"]},
}

## What does a job: [how long it takes with it, against the plainest tool; how much likelier it works out].
const NEEDS := {
	"screwdriver": {"screwdriver": [1.0, 0.0], "screwdriver_set": [0.82, 0.05], "power_drill": [0.60, 0.04], "hand_tools": [1.05, 0.0], "multitool": [1.45, -0.08], "pocket_knife": [1.9, -0.20]},
	"wrench": {"wrench": [1.0, 0.0], "wrench_set": [0.82, 0.06], "socket_set": [0.70, 0.06], "impact_gun": [0.50, 0.04], "adjustable_wrench": [1.12, -0.05], "hand_tools": [1.10, -0.02], "pliers": [1.7, -0.22], "multitool": [2.0, -0.26]},
	"lug_wrench": {"lug_wrench": [1.0, 0.0], "breaker_bar": [0.85, 0.05], "impact_gun": [0.40, 0.10], "socket_set": [1.35, -0.08]},
	"jack": {"jack": [1.0, 0.0], "bottle_jack": [0.92, 0.03], "floor_jack": [0.68, 0.08]},
}

## What else is good for a job: [tool, for which parts (how their names begin), only to take it "off" or put it "on" ("": both), time, chance].
## Hotwiring is the part "wires".
const HELPS := [
	["jack_stand", ["brake_", "susp_", "muffler", "gas_tank"], "", 0.95, 0.06],
	["v_creeper", ["muffler", "gas_tank", "susp_"], "", 0.80, 0.03],
	["torque_wrench", ["tire_", "brake_", "susp_", "engine", "prop", "lower"], "on", 1.0, 0.08],
	["breaker_bar", ["susp_", "brake_", "muffler", "lower"], "off", 0.90, 0.05],
	["spray_lube", ["tire_", "brake_", "susp_", "muffler", "gas_tank", "hood", "trunk", "door_", "prop", "lower"], "off", 0.95, 0.07],
	["rubber_mallet", ["tire_", "brake_", "door_", "hood", "trunk", "muffler", "lower"], "", 0.95, 0.04],
	["caliper_tool", ["brake_"], "", 0.75, 0.10],
	["spring_compressor", ["susp_"], "", 0.75, 0.14],
	["pipe_cutter", ["muffler"], "off", 0.65, 0.12],
	["hacksaw", ["muffler"], "off", 0.80, 0.06],
	["glass_cups", ["windshield", "back_glass", "win_"], "", 0.80, 0.14],
	["trim_tool", ["windshield", "back_glass", "win_", "door_", "head_", "tail_"], "", 0.85, 0.06],
	["scan_tool", ["engine"], "on", 0.80, 0.12],
	["multimeter", ["engine", "battery", "head_", "tail_", "wires", "bilge_pump", "light", "plugs"], "", 0.95, 0.08],
	["pliers", ["wires"], "", 0.90, 0.06],
]
## Of two that do the same, only the better one counts.
const EITHER := {"hacksaw": "pipe_cutter"}
const MOST_ODDS := 0.30              ## all tools together make a job at most so much likelier ...
const SURER := 0.25                  ## what a tool that works so much better (Stars.good) adds to the chance
const LEAST_TIME := 0.30             ## ... and take at least this part of the time

const JUMP := 0.30                   ## charge that jumper cables or a jump pack give a battery
const JUMP_COSTS := 34.0             ## percent of a jump pack
const JUMPS_FROM := 0.30             ## a battery with less than this can use it
const CABLE := 7.5                   ## meters from one car to the other, middle to middle

const ABOUT := {
	"screwdriver": "For batteries, lights and glass of cars, and to hotwire them.",
	"screwdriver_set": "Does what a screwdriver does on cars, faster and surer.",
	"power_drill": "Does what a screwdriver does on cars, much faster.",
	"wrench": "For engines, hoods, doors, brakes, suspensions and mufflers of cars.",
	"wrench_set": "Always the right size: does what a wrench does on cars, faster and surer.",
	"adjustable_wrench": "Does what a wrench does on cars, a little worse.",
	"socket_set": "Does what a wrench does on cars, much faster. Takes wheels off if it must.",
	"impact_gun": "The fastest there is for nuts and bolts: a wrench and a lug wrench in one.",
	"hand_tools": "Does for a wrench and a screwdriver on cars.",
	"multitool": "Opens cans, and does for a screwdriver and, badly, for a wrench on cars.",
	"pliers": "In place of a wrench, badly. Good for the wires when hotwiring.",
	"pocket_knife": "Opens cans, and does for a screwdriver on cars, badly.",
	"lug_wrench": "Takes the wheels off cars, together with a jack.",
	"breaker_bar": "Takes wheels off faster than a lug wrench, and helps with what is stuck under a car.",
	"jack": "Lifts a car, for work on wheels, brakes, suspension, muffler and gas tank.",
	"bottle_jack": "Lifts a car, a little better than the jack that came with it.",
	"floor_jack": "Lifts a car fast and safely. Heavy: it works from the trunk or the ground beside the car, too.",
	"jack_stand": "Keeps a lifted car up. Helps with brakes, suspensions, mufflers and gas tanks.",
	"v_creeper": "To roll under a car on: work under it goes faster.",
	"torque_wrench": "Tightens bolts just right: wheels, brakes, suspensions and engine parts go in surer.",
	"spray_lube": "Loosens rusty bolts: wheels, brakes, mufflers, doors and more come off surer.",
	"rubber_mallet": "Persuades wheels, brakes, doors, hoods and mufflers of cars.",
	"hacksaw": "Helps to get a muffler off a car.",
	"pipe_cutter": "Gets a muffler off a car faster and surer.",
	"caliper_tool": "Pushes brake pistons back: brakes are done faster and surer.",
	"spring_compressor": "Makes work on a car's suspension faster and much surer.",
	"glass_cups": "To lift car windows and windshields without breaking them.",
	"trim_tool": "Pries off trim: helps with doors, windows and lights of cars.",
	"multimeter": "Finds what is dead: helps with engines, batteries, lights and hotwiring.",
	"scan_tool": "Tells what is wrong with an engine: spare parts mend it faster and surer.",
	"jumper_cables": "Start a car with a dead battery from another one parked close to it. Stand at the dead one.",
	"jump_pack": "Wakes up a dead car battery, good for about three times.",
	"slim_jim": "Opens locked cars without a sound and without breaking the window.",
	"tire_pump": "With a tire plug kit it mends flat tires, from the mechanics window.",
	"tire_plugs": "One mends a flat tire, together with a tire pump, from the mechanics window.",
}


static func has(id: String) -> bool:
	return ALL.has(id)


## The plain name of a tool or a need in the middle of a sentence.
static func called(id: String) -> String:
	return String(Items.info(id).n).to_lower()


## "a wrench", "an impact wrench", "jack stands".
static func a(id: String) -> String:
	var n := called(id)
	return n if n in ["trim tools", "glass suction cups", "jumper cables"] else ("an " if n[0] in ["a", "e", "i", "o", "u"] else "a ") + n


## Of the tools in a list of items, the best one that does what `need` does, or "". `need` may also be a tool with no others like it.
static func best(need: String, have: Array) -> String:
	return pick(need, have).get("id", "")


## The same, the item itself, or {}. Stars count: a worn cheap wrench may be worse than a good adjustable one.
static func pick(need: String, have: Array) -> Dictionary:
	var out := {}
	var least := INF
	var does: Dictionary = NEEDS.get(need, {need: [1.0, 0.0]})
	for it: Dictionary in have:
		if does.has(it.id):
			var e: Array = does[it.id]
			var bad: float = float(e[0]) / Stars.good(it) - (float(e[1]) + _surer(it)) * 3.0
			if bad < least:
				least = bad
				out = it
	return out


## The first of the needs that nothing in the list does, or "".
static func lacks(needs: Array, have: Array) -> String:
	for n: String in needs:
		if best(n, have) == "":
			return n
	return ""


static func why_not(needs: Array, have: Array) -> String:
	var n := lacks(needs, have)
	return "" if n == "" else "You need %s." % a(n)


## How much likelier a job works out because the tool for it is a good one (or less, with a bad or worn one).
static func _surer(it: Dictionary) -> float:
	return (Stars.good(it) - 1.0) * SURER


## With which tools a job is done and what that does: {"time": factor, "odds": more chance, "with": [tools], "items": [the same, themselves],
## "wants": [what else would help]}. The stars of the tools and how worn they are count here, and nowhere else.
## way: "off", "on" or "both".
static func plan(part: String, needs: Array, way: String, have: Array) -> Dictionary:
	var time := 1.0
	var odds := 0.0
	var with := []
	var items := []
	var wants := []
	# The slowest step counts most: the times of the needed tools are averaged.
	if not needs.is_empty():
		var sum := 0.0
		for n: String in needs:
			var it := pick(n, have)
			var t: String = it.get("id", "")
			var e: Array = NEEDS.get(n, {}).get(t, [1.0, 0.0])
			sum += float(e[0]) / Stars.good(it)
			odds += float(e[1])
			if t != "" and not t in with:
				odds += _surer(it)
				with.append(t)
				items.append(it)
		time = sum / needs.size()
	var ids := {}
	for it: Dictionary in have:
		if not ids.has(it.id) or Stars.good(it) > Stars.good(ids[it.id]):
			ids[it.id] = it
	for h: Array in HELPS:
		if h[0] in with or not (h[1] as Array).any(func(p): return part.begins_with(p)) or h[2] != "" and way != "both" and h[2] != way:
			continue
		if not ids.has(h[0]):
			wants.append(h[0])
			continue
		if EITHER.has(h[0]) and ids.has(EITHER[h[0]]):
			continue
		var good := Stars.good(ids[h[0]])
		time *= 1.0 - (1.0 - float(h[3])) * good
		odds += float(h[4]) * good
		with.append(h[0])
		items.append(ids[h[0]])
	wants = wants.filter(func(t): return not (EITHER.has(t) and ids.has(EITHER[t])))
	return {"time": maxf(time, LEAST_TIME), "odds": clampf(odds, -0.5, MOST_ODDS), "with": with, "items": items, "wants": wants}


## How likely a job works out with these tools. See CarState.chance().
static func chance(level: int, needed: int, odds: float) -> float:
	return clampf(CarState.chance(level, needed) + odds, 0.10, 0.98)


## "30% faster, 14% surer" or "".
static func says(p: Dictionary) -> String:
	var out := []
	var t := roundi((1.0 - float(p.time)) * 100.0)
	var o := roundi(float(p.odds) * 100.0)
	if t != 0:
		out.append("%d%% %s" % [absi(t), "less time" if t > 0 else "more time"])
	if o != 0:
		out.append("%+d%% chance" % o)
	return ", ".join(out)


## A line about a tool for the lists, or "".
static func about(it: Dictionary) -> String:
	return ABOUT.get(it.id, "")
