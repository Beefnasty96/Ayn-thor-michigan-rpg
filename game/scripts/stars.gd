class_name Stars
extends RefCounted
## How well a thing was made: every item of every kind has one to three stars. Cheap, mid grade, quality. Better ones work better and last
## longer, and there are fewer of them.
##
## An item has it in "q": 0, 1 or 2, the same field and the same numbers that the parts of cars always had (CarState.CHEAP ...). A thing without
## it is mid grade: what everybody starts with, what they make themselves, and what was carried before there were stars. Clothes and furniture
## that nobody moved have theirs by what they are and where they stand (of_clothes(), at()).
##
## What wears out (LASTS) also has "cond", 100 for as new to 0. How well a thing works is good(): its quality, and less once it is worn.
##
## A new kind of item needs nothing here to get its stars: give() goes over whatever is in a container when it is filled, at() over what
## lies about. For what they do: ask good(), and call use() for every time it was used if it should wear out (a line in LASTS).

const CHEAP := 0
const MID := 1
const QUALITY := 2
const NAMES := ["Cheap", "Mid grade", "Quality"]
const SIGNS := ["★☆☆", "★★☆", "★★★"]
const TINTS := [Color(0.80, 0.66, 0.52), Color(0.78, 0.84, 0.90), Color(1.0, 0.80, 0.30)]

## Of a hundred things so many are cheap, mid grade, quality. Luck (-1 to 1) moves it: where people had the best there is more of it.
const ODDS := [55.0, 33.0, 12.0]
const LUCKY := {"ml_": 0.7, "pd_": 0.4, "fs_": 0.4, "gp_": 0.3, "bk_": 0.6}      ## by how the name of a room begins
const BARE := {"am_": -0.25, "sb_": -0.35}                                     ## All-Mart and gas stations

const LOT := 8
const GOOD := [0.82, 1.0, 1.22]      ## how well it works
const WEARS := [1.7, 1.0, 0.55]      ## how fast it wears out, as the parts of cars
const HOLDS := [0.88, 1.0, 1.15]     ## what goes into a bag
const KEEPS := [0.7, 1.0, 1.4]       ## how long food keeps
const TIRED := 40.0                  ## percent: under this a thing begins to work less well ...
const SPENT := 0.5                   ## ... down to this share of what it did
const WORN_OUT := 0.05               ## percent: less than this is nothing

## How often a mid grade thing can be used before it is worn out. What that means is different: blows of an axe, scoops of a shovel, doors,
## shots, cans, hours (HOURS), nights.
const LASTS := {                     ## (not the jump pack: its cond is its charge)
	"fire_axe": 500.0, "pickaxe": 600.0, "shovel": 500.0, "folding_shovel": 300.0, "pry_bar": 60.0,
	"can_opener": 60.0, "scissors": 80.0, "needle": 50.0, "tweezers": 60.0,
	"kitchen_knife": 60.0, "pocket_knife": 60.0, "hunting_knife": 110.0, "multitool": 110.0, "survival_knife": 130.0, "combat_knife": 130.0, "bayonet": 120.0, "machete": 130.0,
	"screwdriver": 90.0, "wrench": 90.0, "lug_wrench": 90.0, "jack": 70.0,
	"adjustable_wrench": 80.0, "wrench_set": 140.0, "screwdriver_set": 140.0, "socket_set": 140.0, "impact_gun": 160.0, "power_drill": 160.0, "hand_tools": 90.0, "pliers": 90.0,
	"breaker_bar": 140.0, "torque_wrench": 120.0, "rubber_mallet": 100.0, "hacksaw": 45.0, "pipe_cutter": 60.0, "bottle_jack": 90.0, "floor_jack": 200.0, "jack_stand": 200.0,
	"caliper_tool": 90.0, "spring_compressor": 70.0, "glass_cups": 50.0, "trim_tool": 50.0, "multimeter": 150.0, "scan_tool": 150.0, "jumper_cables": 50.0, "slim_jim": 40.0, "tire_pump": 60.0,
	"cane_pole": 90.0, "kids_rod": 90.0, "fishing_rod": 150.0, "casting_rod": 160.0, "fly_rod": 120.0, "lake_rod": 180.0, "landing_net": 120.0,
	"plate_carrier": 60.0, "bulletproof_vest": 60.0, "tactical_vest": 50.0, "chest_rig": 40.0, "web_gear": 40.0, "hunting_vest": 30.0, "fishing_vest": 25.0,
}
const KNIFE := 90.0                  ## any other that opens cans
const HOURS := {"flashlight": 40.0, "angle_light": 50.0, "headlamp": 40.0, "led_lantern": 40.0, "propane_lantern": 60.0, "storm_lantern": 60.0, "candle_lantern": 25.0, "lantern": 40.0}
const SHOTS := 900.0                 ## a gun
const NIGHTS := 40.0                 ## what one sleeps in and on, tents
const PACK_HOURS := 90.0             ## a pack on the back of somebody who walks
const POT_HOURS := 12.0              ## a pot on the fire (kitchens are five times as fast, see Cooking.PACE)
const STOVE_HOURS := 25.0
## These break when they are worn out. All others go on, badly.
const BREAKS := ["can_opener", "scissors", "needle", "tweezers", "kitchen_knife", "pocket_knife", "hunting_knife", "multitool", "survival_knife", "combat_knife", "bayonet", "machete",
	"screwdriver", "wrench", "lug_wrench", "jack", "adjustable_wrench", "hacksaw", "pipe_cutter", "bottle_jack", "glass_cups", "trim_tool", "slim_jim", "tire_pump", "pliers"]

## The signs aren't in Godot's own font: every text that has none of its own gets them from ours (tools/star_font.py).
static func into_font() -> void:
	var ours: Font = preload("res://fonts/stars.ttf")
	var base := ThemeDB.fallback_font
	if not ours in base.fallbacks:
		base.fallbacks = base.fallbacks + [ours]


## In automated tests of other things nothing wears out and nothing jams.
static var still := true


# ------------------------------------------------------------------ what it is

## 0, 1 or 2.
static func of(it: Dictionary) -> int:
	return clampi(int(it.get("q", MID)), CHEAP, QUALITY)


## "★★☆"
static func sign(it: Dictionary) -> String:
	return SIGNS[of(it)]


static func tint(it: Dictionary) -> Color:
	return TINTS[of(it)]


## Does it wear out by being used?
static func wears(id: String) -> bool:
	return lasts(id) > 0.0


static func lasts(id: String) -> float:
	if LASTS.has(id):
		return LASTS[id]
	if HOURS.has(id):
		return HOURS[id]
	if id in Foods.KNIVES:
		return KNIFE
	if Guns.is_gun(id):
		return SHOTS
	if Gear.SLEEP.has(id) or id in Gear.TENTS or id == "tarp":
		return NIGHTS
	if ItemKinds.PACKS.has(id) or Gear.WAIST.has(id):
		return PACK_HOURS
	if ItemKinds.COOKWARE.has(id):
		return POT_HOURS
	return STOVE_HOURS if id in ["coalman_stove", "jet_stove"] or Cooking.GENERATORS.has(id) else 0.0


## 100 for as new. What doesn't wear out always is.
static func cond(it: Dictionary) -> float:
	return clampf(float(it.get("cond", 100.0)), 0.0, 100.0) if wears(it.id) else 100.0


static func worn_out(it: Dictionary) -> bool:
	return cond(it) <= WORN_OUT


## What being worn takes away: 1 down to SPENT.
static func fit(it: Dictionary) -> float:
	return remap(minf(cond(it), TIRED), 0.0, TIRED, SPENT, 1.0)


## How well it works, 1 for a mid grade thing in good shape.
static func good(it: Dictionary) -> float:
	return float(GOOD[of(it)]) * fit(it) if not it.is_empty() else 1.0


## One of three numbers, for its quality.
static func by(it: Dictionary, three: Array) -> float:
	return three[of(it)]


## It was used so many times (or hours, or nights: see LASTS). True if that was the end of something that breaks.
static func use(it: Dictionary, times := 1.0) -> bool:
	if still or it.is_empty() or not wears(it.id):
		return false
	var before := cond(it)
	it["cond"] = maxf(before - 100.0 / lasts(it.id) * float(WEARS[of(it)]) * times, 0.0)
	return worn_out(it) and (it.id in BREAKS or it.id in Foods.KNIVES)


## The best of these things in a list, by what it is (the first of the ids) and then by how well it works. {} if there is none.
static func best(list: Array, ids: Array) -> Dictionary:
	for id: String in ids:
		var top := {}
		for it: Dictionary in list:
			if it.id == id and (top.is_empty() or good(it) > good(top)):
				top = it
		if not top.is_empty():
			return top
	return {}


## The one that lets a thing be used most, before others of its kind: for lists.
static func first(a: Dictionary, b: Dictionary) -> bool:
	return good(a) > good(b)


## A line for the lists: "★★★ Quality, like new: works better and lasts longest".
static func about(it: Dictionary) -> String:
	var q := of(it)
	if Fish.is_a(it):
		return "%s %s%s" % [SIGNS[q], Fish.CALLED[q], ": " + Fish.DOES[q] if Fish.whole(it) else ""]
	var out := "%s %s" % [SIGNS[q], NAMES[q]]
	if wears(it.id):
		out += ", %s" % ("worn out" if worn_out(it) else "nearly worn out" if cond(it) < 15.0 else "worn" if cond(it) < TIRED else "used" if cond(it) < 85.0 else "like new")
		out += " (%d %%)" % ceili(cond(it)) if not worn_out(it) else ""
	var does := does_what(it)
	return out + ("" if does == "" else ": " + does)


## What the stars of this thing change, in a few words, or "" for what is only nice to look at.
static func does_what(it: Dictionary) -> String:
	var id: String = it.id
	var q := of(it)
	var words := ""
	if Guns.is_gun(id):
		words = ["shoots wider, jams more and wears out sooner", "shoots straight and seldom jams", "shoots tighter, hardly ever jams and lasts longest"][q]
	elif Guns.is_ammo(id):
		words = ["more duds, and it scatters", "few duds", "hardly a dud, and it flies truer"][q]
	elif Guns.PARTS.has(id):
		words = ["does less for a gun", "does what it should", "does more for a gun"][q]
	elif Guns.MAGS.has(id):
		words = ["feeds badly", "feeds well", "feeds best"][q]
	elif Gear.LIGHTS.has(id) or id == "flashlight":
		words = ["dimmer, and doesn't last", "good light", "brighter, and lasts longest"][q]
	elif Gear.STOPS.has(id):
		words = ["stops less and tears sooner", "stops what it should", "stops more and lasts longest"][q]
	elif id in Gear.TENTS or Gear.SLEEP.has(id):
		words = ["poorer sleep, wears out sooner", "sleeps well", "better sleep, lasts longest"][q]
	elif ItemKinds.COOKWARE.has(id) or id in ["coalman_stove", "jet_stove"]:
		words = ["heats slower and burns food sooner", "heats well", "heats faster and burns food less"][q]
	elif Cooking.GENERATORS.has(id):
		words = ["louder and thirstier", "runs well", "quieter, and uses less gas"][q]
	elif Tackle.is_rod(id):
		words = ["casts shorter, and its line snaps sooner", "casts well", "casts farther, and its line holds more"][q]
	elif Tackle.bait_of(it) != "" and not Foods.has(id):
		words = ["fish like it less", "fish like it", "fish like it best"][q]
	elif id == "firewood":
		words = ["burns out sooner", "burns well", "burns longest"][q]
	elif Foods.has(id) or Foods.PACKS.has(id):
		words = ["goes bad sooner, a little less in it", "keeps as it should", "keeps longer, a little more in it"][q]
	elif Medicine.is_supply(id):
		words = ["helps less, and there is less in it", "helps as it should", "helps more, and there is more in it"][q]
	elif id in [Sewing.THREAD, Sewing.NEEDLE, Sewing.SUTURES, "scissors", "rag", "denim_strip", "leather_strip", "wool_cloth"]:
		words = ["makes weaker seams", "makes good seams", "makes the strongest seams"][q]
	elif Items.cap(id) > 0.0:
		words = ["holds less", "holds what it should", "holds more"][q]
		if Items.less(id) > 0.0:
			words = ["holds less, carries worse and wears out sooner", "carries well", "holds more, carries better and lasts longest"][q]
	elif wears(id):
		words = ["works slower and wears out sooner", "works well", "works better and lasts longest"][q]
	elif it.has("cond") or id in Items.GRADED:
		words = ["wears out sooner", "wears as it should", "works better and lasts longest"][q]
	return words


# ------------------------------------------------------------------ giving them out

static func roll(rng: RandomNumberGenerator, luck := 0.0) -> int:
	return _pick(rng.randf(), luck)


static func _pick(r: float, luck: float) -> int:
	var top := float(ODDS[2]) * 0.01 * (1.0 + 1.4 * maxf(luck, 0.0) + 0.7 * minf(luck, 0.0))
	var low := float(ODDS[0]) * 0.01 * (1.0 - 0.55 * maxf(luck, 0.0) - 0.35 * minf(luck, 0.0))
	return QUALITY if r < top else CHEAP if r > 1.0 - low else MID


## The stars of something that has a place or a name and always gets the same ones.
static func at(key: String, luck := 0.0) -> int:
	return _pick(_dice(key), luck)


## 0 to 1. (hash() alone runs in steps for names that only differ at the end.)
static func _dice(key: String) -> float:
	var x := hash(key + "/stars")
	x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0xffffffff
	x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0xffffffff
	return float((x ^ (x >> 16)) & 0xffffff) / 16777216.0


## Of a piece of clothing (Wardrobe), as long as nobody found another one of it.
static func of_clothes(id: String) -> int:
	return at("clothes " + id, 0.2)


## How good what people had in a room is.
static func luck_in(room: String) -> float:
	for begin: String in LUCKY:
		if room.begins_with(begin):
			return LUCKY[begin]
	for begin: String in BARE:
		if room.begins_with(begin):
			return BARE[begin]
	return 0.0


## Every thing in the list that has no stars yet gets some, and how worn it is; also what is in bags, guns and stoves. The same key gives the
## same stars. What came in one box is of one make (LOT things of a kind); guns, tools and bags are each their own.
static func give(list: Array, key: String, luck := 0.0) -> void:
	var nth := {}
	for it: Dictionary in list:
		var n := int(nth.get(it.id, 0))
		nth[it.id] = n + 1
		grade(it, "%s/%s" % [key, it.id] + (" %d" % (n if wears(it.id) else n / LOT)), luck)


static func grade(it: Dictionary, key: String, luck := 0.0) -> Dictionary:
	if not it.has("q"):
		it["q"] = at(key, luck)
		if wears(it.id) and not it.has("cond"):
			# Somebody used it before. (Not a new thing in a shop: but a shelf shows no difference, and few are bad.)
			it["cond"] = snappedf(lerpf(55.0, 100.0, sqrt(_dice(key + "/worn"))), 0.1)
	if it.has("holds"):
		give(it.holds, key + "/in", luck)
	if it.has("heat"):
		give([it.heat.get("tank", {})].filter(func(o): return not o.is_empty()), key + "/tank", luck)
	return it
