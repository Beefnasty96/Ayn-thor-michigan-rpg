class_name Tackle
extends RefCounted
## Fishing rods, line, hooks, bait, lures and what one keeps them in. What catches which fish is in Fish, how a rod is used in PlayerRod.
##
## A rod knows what is on its reel: "line": how often it can still snap before a new spool is needed (without it: as found, LINE), "braid": it
## is the strong kind. What is tied on is only a choice ("bait", an id): the hooks, baits and lures stay where they are carried, also in a tackle
## box, and are gone when a fish takes them.

const ALL := {
	"fish": {"n": "Fish", "lb": 1.0, "lay": true, "look": ["fish"]},
	"fish_cut": {"n": "Fish fillet", "lb": 0.5, "look": ["fillet"]},
	"cane_pole": {"n": "Cane pole", "lb": 0.9, "tool": true, "lay": true, "look": ["tackle"]},
	"kids_rod": {"n": "Kids' fishing rod", "lb": 0.7, "tool": true, "lay": true, "look": ["tackle"]},
	"casting_rod": {"n": "Baitcasting rod", "lb": 1.2, "tool": true, "lay": true, "look": ["tackle"]},
	"fly_rod": {"n": "Fly rod", "lb": 0.6, "tool": true, "lay": true, "look": ["tackle"]},
	"lake_rod": {"n": "Big lake trolling rod", "lb": 2.4, "tool": true, "lay": true, "look": ["tackle"]},
	"braided_line": {"n": "Spool of braided line", "lb": 0.3, "tool": true, "look": ["ring", 0.05, 0.035, 0, "green"]},
	"fish_hooks": {"n": "Fish hooks", "lb": 0.01, "stack": true, "look": ["tackle"]},
	"sinkers": {"n": "Lead sinkers", "lb": 0.5, "look": ["tackle"]},
	"bobber": {"n": "Bobber", "lb": 0.03, "look": ["tackle"]},
	"nightcrawlers": {"n": "Nightcrawlers", "lb": 0.02, "stack": true, "look": ["tackle"]},
	"bait_minnows": {"n": "Bait minnows", "lb": 0.02, "stack": true, "look": ["tackle"]},
	"crickets": {"n": "Crickets", "lb": 0.01, "stack": true, "look": ["tackle"]},
	"spinner": {"n": "Spinner", "lb": 0.04, "look": ["tackle"]},
	"fishing_spoon": {"n": "Fishing spoon", "lb": 0.06, "look": ["tackle"]},
	"crankbait": {"n": "Crankbait", "lb": 0.05, "look": ["tackle"]},
	"jig": {"n": "Jig", "lb": 0.03, "look": ["tackle"]},
	"rubber_worm": {"n": "Rubber worm", "lb": 0.03, "look": ["tackle"]},
	"topwater_frog": {"n": "Topwater frog", "lb": 0.05, "look": ["tackle"]},
	"trout_fly": {"n": "Trout fly", "lb": 0.01, "look": ["tackle"]},
	"landing_net": {"n": "Landing net", "lb": 1.4, "look": ["tackle"], "lay": true},
	"tackle_tray": {"n": "Small tackle tray", "lb": 0.6, "look": ["tackle"]},
	"tackle_bag": {"n": "Tackle bag", "lb": 1.8, "look": ["tackle"]},
	"big_tackle_box": {"n": "Big tackle box", "lb": 6.0, "look": ["tackle"]},
}
const BOXES := ["tackle_box", "tackle_tray", "tackle_bag", "big_tackle_box"]

## From the one that is taken into the hands first.
const RODS := ["lake_rod", "casting_rod", "fishing_rod", "fly_rod", "kids_rod", "cane_pole"]
## [how far it casts (meters), what the line on it holds (pounds), how fast it reels (meters a second), how long it is (meters), how much it bends]
const ROD := {
	"cane_pole": [9.0, 12.0, 1.7, 3.0, 0.9], "kids_rod": [13.0, 6.0, 1.7, 1.3, 1.1], "fishing_rod": [27.0, 10.0, 2.5, 1.9, 1.0], "casting_rod": [30.0, 20.0, 2.8, 2.0, 0.75],
	"fly_rod": [20.0, 8.0, 2.0, 2.6, 1.5], "lake_rod": [36.0, 40.0, 3.0, 2.5, 0.6],
}
const SPOOLS := ["fishing_line", "braided_line"]
const LINE := 4                      ## so often a new spool of line can snap
const BRAID := 1.6                   ## times as much holds the braided one

## Which letter of FishList each bait is. The first are used up, one for every fish that bites.
const BAITS := {"nightcrawlers": "w", "bait_minnows": "m", "crickets": "i"}
const LURES := {"spinner": "S", "fishing_spoon": "P", "crankbait": "C", "jig": "J", "rubber_worm": "R", "topwater_frog": "T", "trout_fly": "F"}
## What somebody eats can go on a hook, too: a portion of it.
const FROM_KITCHEN := {"bread": "d", "canned_corn": "d", "corn_cob": "d", "bagels": "d", "hot_dogs": "k", "hot_dog": "k", "cheese": "k", "lunch_meat": "k", "bacon": "k", "chicken": "k", "ground_beef": "k", "fish_fillet": "k"}

const ABOUT := {
	"cane_pole": "No reel: it only reaches a little way out. Good for sunfish and perch.",
	"kids_rod": "Short, light and pink or blue. Thin line, but fish don't know that.",
	"fishing_rod": "A spinning rod for nearly everything up to about 10 pounds.",
	"casting_rod": "Strong line for bass, pike and big catfish.",
	"fly_rod": "Flies catch twice as well on it. For trout.",
	"lake_rod": "Heavy line for salmon, lake trout, muskies and sturgeon. Small fish hardly bite on it.",
	"fishing_line": "Your rod takes it by itself when its line is used up.",
	"braided_line": "Holds much more than the usual kind. R3 winds it onto the rod in your hands.",
	"fish_hooks": "Every bait needs one. You lose it when the line snaps.",
	"sinkers": "With them on you, you cast farther and bait gets down to where the big ones are.",
	"bobber": "With one on you, you see better when something bites and have longer to pull.",
	"nightcrawlers": "Nearly every fish eats worms. You also find them when you dig.",
	"bait_minnows": "For walleye, pike, perch and everything else that eats fish.",
	"crickets": "For sunfish and trout.",
	"spinner": "Keep reeling. For trout, bass and pike.",
	"fishing_spoon": "Keep reeling. For pike, salmon and lake trout.",
	"crankbait": "Keep reeling. For bass, walleye and salmon.",
	"jig": "Reel slowly: pull, wait, pull. For walleye, perch and crappie.",
	"rubber_worm": "Reel slowly: pull, wait, pull. For bass.",
	"topwater_frog": "Keep reeling. For bass, pike and bowfin.",
	"trout_fly": "For trout and sunfish, best on a fly rod.",
	"landing_net": "With it on you, fewer fish get away at the shore.",
	"tackle_tray": "Hooks, lures and bait can stay in it while you fish.",
	"tackle_bag": "Hooks, lures and bait can stay in it while you fish.",
	"tackle_box": "Hooks, lures and bait can stay in it while you fish.",
	"big_tackle_box": "Room for everything somebody ever bought for fishing.",
}


static func about(it: Dictionary) -> String:
	return ABOUT.get(it.id, "")


## The rod among these that would be in the hands, {} for none.
static func rod_in(list: Array) -> Dictionary:
	return Stars.best(list, RODS)


static func is_rod(id: String) -> bool:
	return ROD.has(id)


## The letter of FishList for something that could go on a hook, or "".
static func bait_of(it: Dictionary) -> String:
	if LURES.has(it.id):
		return LURES[it.id]
	if BAITS.has(it.id):
		return BAITS[it.id]
	if Fish.is_a(it):
		return "m" if Fish.is_bait(it) else "k" if it.id == Fish.CUT and not it.has("cooked") else ""
	if FROM_KITCHEN.has(it.id) and not Foods.shut(it) and not it.has("cooked"):
		return FROM_KITCHEN[it.id]
	return ""


static func is_lure(id: String) -> bool:
	return LURES.has(id)


## Everything among these that could go on the hook: [the best of each kind, ...], bait first. Kinds: see kind_of().
static func choices(have: Array) -> Array:
	var by := {}
	for it: Dictionary in have:
		if bait_of(it) == "":
			continue
		var k := kind_of(it)
		if not by.has(k) or Stars.of(it) > Stars.of(by[k]):
			by[k] = it
	var order := BAITS.keys() + ["small fish", "cut fish"] + FROM_KITCHEN.keys() + LURES.keys()
	var out := by.keys()
	out.sort_custom(func(a, b): return order.find(a) < order.find(b))
	return out.map(func(k): return by[k])


static func kind_of(it: Dictionary) -> String:
	return ("small fish" if it.id == Fish.ID else "cut fish") if Fish.is_a(it) else String(it.id)


# ------------------------------------------------------------------ the line

## How often the line on it can still snap.
static func line(rod: Dictionary) -> int:
	return int(rod.get("line", LINE))


## Pounds it holds.
static func holds(rod: Dictionary) -> float:
	return float(ROD[rod.id][1]) * (BRAID if rod.get("braid", false) else 1.0) * Stars.by(rod, [0.85, 1.0, 1.2])


## New line on the reel. spool: an item that is used up by it.
static func wind(rod: Dictionary, spool: Dictionary) -> void:
	rod["line"] = LINE
	if spool.id == "braided_line":
		rod["braid"] = true
	else:
		rod.erase("braid")


## What a rod's note says in the lists.
static func note(it: Dictionary) -> String:
	var out := "%d lb line" % roundi(holds(it)) if line(it) > 0 else "no line"
	return out + ("" if not it.has("cond") else ", worn out" if Stars.worn_out(it) else ", %d%%" % ceili(it.cond))
