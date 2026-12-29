class_name GearLoot
extends RefCounted
## Where camping gear and army gear lies out of sight: in the tents and campers of campgrounds, in totes in garages, attics and basements, in
## lockers and crates of the armed forces, in bunkers, with the police, in the stock of shops, and now and then in the trunk of a car. The
## same things in every game, fewer where others have been before (Ransack). What hangs on racks for all to see is not from here, but
## from GearMaker (cg_rack, cg_surplus, cg_heap, mb_rucks).

const FILLED := {
	"tackle_box": [["fishing_line", 0.8, 2], ["braided_line", 0.12, 1], ["fish_hooks", 1.0, 8], ["sinkers", 0.6, 1], ["bobber", 0.7, 2], ["spinner", 0.45, 2], ["fishing_spoon", 0.40, 2], ["crankbait", 0.45, 2], ["jig", 0.5, 3], ["rubber_worm", 0.45, 3],
		["topwater_frog", 0.18, 1], ["trout_fly", 0.12, 2], ["fillet_knife", 0.35, 1], ["pocket_knife", 0.25, 1]],
	"tackle_tray": [["fish_hooks", 0.8, 5], ["bobber", 0.5, 1], ["jig", 0.4, 2], ["rubber_worm", 0.4, 2], ["spinner", 0.35, 1], ["trout_fly", 0.2, 3], ["crankbait", 0.25, 1]],
	"tackle_bag": [["fishing_line", 0.8, 2], ["braided_line", 0.12, 1], ["fish_hooks", 1.0, 8], ["sinkers", 0.6, 1], ["bobber", 0.7, 2], ["spinner", 0.45, 2], ["fishing_spoon", 0.40, 2], ["crankbait", 0.45, 2], ["jig", 0.5, 3], ["rubber_worm", 0.45, 3],
		["topwater_frog", 0.18, 1], ["trout_fly", 0.12, 2], ["fillet_knife", 0.35, 1], ["pocket_knife", 0.25, 1]],
	"big_tackle_box": [["fishing_line", 0.8, 2], ["braided_line", 0.12, 1], ["fish_hooks", 1.0, 8], ["sinkers", 0.6, 1], ["bobber", 0.7, 2], ["spinner", 0.45, 2], ["fishing_spoon", 0.40, 2], ["crankbait", 0.45, 2], ["jig", 0.5, 3], ["rubber_worm", 0.45, 3],
		["topwater_frog", 0.18, 1], ["trout_fly", 0.12, 2], ["fillet_knife", 0.35, 1], ["pocket_knife", 0.25, 1]],
	"day_pack": [["trail_bottle", 0.25, 1], ["energy_bar", 0.3, 3], ["trail_mix", 0.2, 1], ["trail_map", 0.12, 1]],
	"hiking_pack": [["sleeping_bag", 0.18, 1], ["fd_chili_mac", 0.25, 3], ["headlamp", 0.2, 1], ["trail_bottle", 0.25, 1]],
	"trekking_pack": [["mummy_bag", 0.35, 1], ["solo_tent", 0.2, 1], ["fd_chili_mac", 0.4, 5], ["jet_stove", 0.3, 1], ["butane_can", 0.4, 1], ["water_filter", 0.3, 1]],
	"alice_pack": [["mre", 0.35, 3], ["poncho_liner", 0.3, 1], ["army_canteen", 0.3, 1], ["field_manual", 0.15, 1]],
	"molle_ruck": [["mre", 0.4, 4], ["sleep_system", 0.25, 1], ["army_mat", 0.25, 1], ["angle_light", 0.2, 1]],
	"assault_pack": [["mre", 0.3, 2], ["glow_stick", 0.25, 3], ["army_first_aid", 0.2, 1]],
	"web_gear": [["army_canteen", 0.0, 1], ["kn_combat", 0.2, 1], ["energy_bar", 0.2, 1]],
}

## id: how often it is there (over 1: several).
const TENT := {"sleeping_bag": 1.0, "mummy_bag": 0.4, "kids_bag": 0.2, "foam_pad": 0.8, "air_mattress": 0.3, "camp_pillow": 0.7, "headlamp": 0.35, "led_lantern": 0.35, "glow_stick": 0.25, "trail_bottle": 0.45,
	"day_pack": 0.35, "hiking_pack": 0.22, "trekking_pack": 0.08, "first_aid_kit": 0.15, "matches": 0.2, "energy_bar": 0.6, "trail_mix": 0.3, "trail_map": 0.15, "bug_spray": 0.35, "camp_chair": 0.2, "blanket": 0.3,
	"fanny_pack": 0.1, "whistle": 0.08, "compass": 0.12, "bear_spray": 0.07, "kn_camping": 0.22, "multitool": 0.08, "fishing_rod": 0.12, "kids_rod": 0.05, "tackle_tray": 0.08, "nightcrawlers": 0.10}
const CAMPER := {"sleeping_bag": 0.35, "camp_chair": 0.3, "propane_lantern": 0.12, "led_lantern": 0.12, "canteen": 0.06, "coalman_stove": 0.07, "first_aid_kit": 0.08, "matches": 0.12, "thermos": 0.10, "fishing_rod": 0.10,
	"tackle_box": 0.08, "trail_map": 0.12, "storm_lantern": 0.05, "hydration_pack": 0.03, "walkie_talkie": 0.06, "kn_camping": 0.08, "kn_kitchen": 0.08, "kids_rod": 0.05, "casting_rod": 0.03, "tackle_bag": 0.04, "landing_net": 0.06, "nightcrawlers": 0.08}
const COOKING := {"kn_kitchen": 0.4, "kn_camping": 0.2, "mess_kit": 0.9, "thermos": 0.4, "fd_chili_mac": 0.6, "fd_stew": 0.6, "water_filter": 0.3, "tin_cup": 0.8, "canteen": 0.2}
const TOTE := {"sleeping_bag": 0.9, "kids_bag": 0.35, "foam_pad": 0.5, "air_mattress": 0.4, "dome_tent": 0.35, "big_dome": 0.10, "tunnel_tent": 0.08, "frame_tent": 0.08, "propane_lantern": 0.45, "led_lantern": 0.35,
	"storm_lantern": 0.15, "candle_lantern": 0.10, "coalman_stove": 0.30, "mess_kit": 0.5, "canteen": 0.4, "tarp": 0.45, "matches": 0.5, "headlamp": 0.4, "paracord": 0.3, "compass": 0.2, "camp_pillow": 0.4, "bug_spray": 0.5,
	"thermos": 0.25, "first_aid_kit": 0.2, "camp_stool": 0.2, "folding_saw": 0.1, "glow_stick": 0.4, "kn_camping": 0.4}
## In any garage, attic or storage room: somebody there went camping once.
const HOME := {"sleeping_bag": 0.05, "dome_tent": 0.03, "frame_tent": 0.015, "cabin_tent": 0.012, "tipi_tent": 0.003, "canopy": 0.02, "hunting_blind": 0.012, "tarp": 0.07, "ice_chest": 0.02, "camp_chair": 0.06, "camp_table": 0.02,
	"camp_cot": 0.015, "propane_lantern": 0.03, "storm_lantern": 0.02, "canteen": 0.02, "thermos": 0.03, "frame_pack": 0.015, "hiking_pack": 0.015, "canoe_pack": 0.006, "day_pack": 0.03, "dry_bag": 0.008,
	"fishing_rod": 0.05, "casting_rod": 0.02, "kids_rod": 0.02, "fly_rod": 0.012, "lake_rod": 0.012, "cane_pole": 0.02, "tackle_box": 0.035, "tackle_tray": 0.02, "tackle_bag": 0.012, "big_tackle_box": 0.01, "landing_net": 0.02, "fishing_line": 0.03, "fishing_vest": 0.01, "hunting_vest": 0.03, "hunting_pack": 0.012, "headlamp": 0.03, "compass": 0.015, "folding_saw": 0.02, "machete": 0.012, "pickaxe": 0.025, "paracord": 0.02, "kn_camping": 0.05,
	# From somebody's service, or their grandfather's.
	"army_duffel": 0.020, "wool_blanket": 0.015, "alice_pack": 0.010, "army_canteen": 0.012, "haversack": 0.006, "web_gear": 0.006, "gas_mask_bag": 0.005, "pup_tent": 0.005, "folding_shovel": 0.015, "kn_combat": 0.010, "field_manual": 0.006}
const CLOSET := {"backpack": 0.05, "day_pack": 0.05, "fanny_pack": 0.03, "sling_bag": 0.02, "gear_bag": 0.03, "sleeping_bag": 0.04, "hiking_pack": 0.01, "headlamp": 0.01, "hydration_pack": 0.01, "army_duffel": 0.008, "first_aid_kit": 0.02}

const FOOTLOCKER := {"wool_blanket": 0.35, "poncho_liner": 0.35, "army_canteen": 0.35, "big_canteen": 0.12, "mess_kit": 0.2, "angle_light": 0.3, "kn_combat": 0.30, "folding_shovel": 0.2, "army_compass": 0.12,
	"field_manual": 0.2, "army_first_aid": 0.2, "mre": 0.5, "web_gear": 0.18, "pistol_belt": 0.18, "butt_pack": 0.12, "army_duffel": 0.3, "glow_stick": 0.25, "multitool": 0.12, "paracord": 0.25, "headlamp": 0.12, "energy_bar": 0.3}
const LOCKER := {"assault_pack": 0.16, "alice_pack": 0.14, "molle_ruck": 0.10, "army_duffel": 0.3, "chest_rig": 0.08, "plate_carrier": 0.05, "web_gear": 0.12, "pistol_belt": 0.12, "sleep_system": 0.14, "army_mat": 0.18, "bivy": 0.10,
	"poncho_liner": 0.2, "gas_mask_bag": 0.15, "army_canteen": 0.2, "angle_light": 0.15, "mre": 0.4, "thermos": 0.08, "kn_combat": 0.10}
const SUPPLY := {"kn_combat": 0.15, "mre": 2.2, "wool_blanket": 0.35, "sleep_system": 0.3, "army_mat": 0.4, "army_cot": 0.18, "pup_tent": 0.25, "crew_tent": 0.10, "arctic_tent": 0.08, "camo_net": 0.18, "water_can": 0.35, "folding_shovel": 0.35, "glow_stick": 0.8,
	"field_radio": 0.08, "alice_pack": 0.18, "molle_ruck": 0.15, "medic_bag": 0.06, "chest_rig": 0.15, "plate_carrier": 0.10, "web_gear": 0.25, "army_canteen": 0.5, "big_canteen": 0.2, "water_tablets": 0.4, "army_first_aid": 0.4,
	"paracord": 0.4, "angle_light": 0.35, "gas_mask_bag": 0.2, "tarp": 0.2, "hardtack": 0.2, "matches": 0.3}
const RUCKS := {"mre": 1.0, "poncho_liner": 0.5, "army_mat": 0.5, "sleep_system": 0.25, "army_canteen": 0.6, "web_gear": 0.3, "chest_rig": 0.15, "folding_shovel": 0.3, "butt_pack": 0.2}
const MEDIC := {"medic_bag": 0.35, "army_first_aid": 0.8}
const BUNKER := {"mre": 0.6, "hardtack": 0.3, "wool_blanket": 0.5, "gas_mask_bag": 0.35, "storm_lantern": 0.2, "candle_lantern": 0.3, "army_cot": 0.12, "water_tablets": 0.5, "water_can": 0.2, "matches": 0.5, "glow_stick": 0.5, "folding_shovel": 0.2,
	"army_canteen": 0.3, "field_manual": 0.35, "field_radio": 0.06, "first_aid_kit": 0.35, "machete": 0.12, "tomahawk": 0.06, "sleeping_bag": 0.25, "alice_pack": 0.10, "plate_carrier": 0.04, "fd_chili_mac": 0.1, "fd_stew": 0.1, "headlamp": 0.2, "water_filter": 0.25,
	"camo_net": 0.05, "kn_combat": 0.16, "kn_camping": 0.2, "pistol_belt": 0.1}
## What miners have left a hundred years ago, or who came after them; and what somebody hid in a cave.
const MINE := {"pickaxe": 0.30, "storm_lantern": 0.35, "candle_lantern": 0.40, "tin_cup": 0.35, "canteen": 0.30, "matches": 0.35, "rope": 0.30, "wool_blanket": 0.12, "folding_shovel": 0.10, "mess_kit": 0.15, "headlamp": 0.08}
const STASH := {"mre": 0.5, "fd_stew": 0.4, "fd_chili_mac": 0.4, "wool_blanket": 0.4, "matches": 0.5, "storm_lantern": 0.25, "candle_lantern": 0.35, "headlamp": 0.3, "water_filter": 0.3, "first_aid_kit": 0.35, "paracord": 0.4,
	"machete": 0.15, "survival_knife": 0.15, "combat_knife": 0.12, "compass": 0.2, "tarp": 0.3, "canteen": 0.35, "sleeping_bag": 0.25, "alice_pack": 0.10, "multitool": 0.12, "bear_spray": 0.12}
const POLICE := {"kn_combat": 0.03, "folding_knife": 0.05, "tactical_vest": 0.12, "gear_bag": 0.08, "first_aid_kit": 0.08, "multitool": 0.05, "headlamp": 0.04, "thermos": 0.08, "glow_stick": 0.08, "assault_pack": 0.03}
const FIRE := {"folding_knife": 0.06, "headlamp": 0.08, "first_aid_kit": 0.12, "gear_bag": 0.08, "thermos": 0.06, "glow_stick": 0.1, "rope": 0.1, "tarp": 0.1, "folding_saw": 0.04}
const OUTFITTER := {"kn_camping": 0.9, "sleeping_bag": 0.8, "mummy_bag": 0.5, "winter_bag": 0.25, "foam_pad": 0.7, "solo_tent": 0.35, "dome_tent": 0.6, "big_dome": 0.25, "tunnel_tent": 0.2, "tipi_tent": 0.12, "bell_tent": 0.06, "wall_tent": 0.06, "cabin_tent": 0.25,
	"hunting_blind": 0.25, "canopy": 0.12, "tarp": 0.5, "camp_cot": 0.2, "camp_chair": 0.4, "camp_table": 0.2, "hiking_pack": 0.35, "trekking_pack": 0.2, "hunting_pack": 0.35, "dry_bag": 0.25, "jet_stove": 0.5, "butane_can": 1, "coalman_stove": 0.2, "camp_stove_gas": 0.6, "fd_chili_mac": 1, "fd_stew": 1,
	"headlamp": 0.6, "propane_lantern": 0.4, "candle_lantern": 0.3, "water_filter": 0.5, "trail_bottle": 0.6, "machete": 0.3, "tomahawk": 0.15, "hunting_vest": 0.4, "fishing_vest": 0.2, "chest_rig": 0.1, "fishing_rod": 0.5, "casting_rod": 0.35, "fly_rod": 0.25, "lake_rod": 0.2, "tackle_box": 0.4, "tackle_bag": 0.2, "big_tackle_box": 0.12, "landing_net": 0.3, "fishing_line": 0.6, "braided_line": 0.4, "fish_hooks": 1.5, "spinner": 0.5, "fishing_spoon": 0.5, "crankbait": 0.5, "trout_fly": 0.5, "signal_mirror": 0.2,
	"whistle": 0.3, "carabiner": 0.5, "field_manual": 0.15}
const TRUNK := {"kn_camping": 0.02, "tarp": 0.04, "camp_chair": 0.06, "sleeping_bag": 0.025, "dome_tent": 0.012, "day_pack": 0.04, "ice_chest": 0.03, "first_aid_kit": 0.05, "headlamp": 0.02, "thermos": 0.03, "canopy": 0.006, "fishing_rod": 0.02, "casting_rod": 0.006, "fly_rod": 0.004, "tackle_box": 0.018, "landing_net": 0.006,
	"hunting_vest": 0.01, "folding_shovel": 0.015, "gear_bag": 0.03, "glow_stick": 0.02, "canteen": 0.01, "walkie_talkie": 0.008}


## Gas stations sell worms, and what else one forgot on the way to the lake.
const STATION := {"nightcrawlers": 0.35, "bait_minnows": 0.08, "crickets": 0.12, "fish_hooks": 0.25, "bobber": 0.2, "fishing_line": 0.12, "jig": 0.12, "spinner": 0.10, "kids_rod": 0.02}
const COLD := {"nightcrawlers": 0.5, "bait_minnows": 0.25}
## A tackle box that stands about as furniture has in it what others have.
const TACKLE := {"fish_hooks": 4.0, "fishing_line": 0.8, "bobber": 0.7, "sinkers": 0.6, "spinner": 0.6, "fishing_spoon": 0.5, "crankbait": 0.6, "jig": 0.9, "rubber_worm": 0.8, "topwater_frog": 0.25, "trout_fly": 0.2, "braided_line": 0.12, "nightcrawlers": 0.3, "fillet_knife": 0.3}


static func put_in(c: Dictionary, list: Array) -> void:
	if c.has("owner"):
		return                               # somebody set it up or moved it: it has what they left in it
	var from := table(c)
	if from.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.key) + "/gear")
	_fill(from, list, float(c.lb), lerpf(0.30, 1.0, FoodLoot.left_in(c)), rng)


## What could be in a container, or {}.
static func table(c: Dictionary) -> Dictionary:
	var n := String(c.name).to_lower()
	var room: String = c.get("room", "")
	var design: String = c.get("design", "")
	if design == "tackle_box":
		return TACKLE
	if room.begins_with("sb_"):
		return STATION if _any(n, ["shelf", "display", "shelves"]) else COLD if _any(n, ["cooler", "fridge", "refrig"]) else {}
	if n.contains("camp stove"):
		return COOKING
	if n.contains("tent on show") or n.contains("camping display") or design in ["cg_rack", "gp_shelf_hunt", "gp_island_hunt"]:
		return OUTFITTER
	if design == "cg_surplus":
		return SUPPLY
	if n.contains("camping tote"):
		return TOTE
	if room == "tent" or n.ends_with(" tent"):
		return TENT if not _any(n, ["cooler", "groc"]) else {}
	if design == "suitcase" and n in ["backpack", "duffel bag"]:
		return TENT
	if room == "camper":
		return CAMPER if not _any(n, ["fridge", "refrig", "freezer", "sink", "stove", "medicine"]) else {}
	if room.begins_with("mb_") or design.begins_with("mb_"):
		if _any(n, ["fridge", "refrig", "freezer", "file", "sink", "washer", "vending", "desk", "ammunition"]):
			return {}
		if n.contains("footlocker"):
			return FOOTLOCKER
		if n.contains("locker"):
			return LOCKER
		if design == "mb_rucks" or design == "mb_helmets":
			return RUCKS
		if room == "mb_medic":
			return MEDIC
		return SUPPLY if design == "mb_crates" or room in ["mb_supply", "mb_storage", "mb_warehouse", "mb_gear", "mb_motor"] else {}
	if room == "mine":
		return MINE
	if room in ["cave", "cave_stash"]:
		return STASH if not _any(n, ["ammo", "gun"]) else {}
	if design.begins_with("bk_"):
		return BUNKER if not _any(n, ["gun", "ammunition", "drum"]) else {}
	if room.begins_with("pd_") and n.contains("locker"):
		return POLICE
	if room.begins_with("fs_") and n.contains("locker"):
		return FIRE
	if room in ["garage", "attic", "shed", "cl_storage", "cl_utility", "cl_main", "cl_workshop", "barn"] and not _any(n, ["fridge", "refrig", "freezer", "washer", "dryer", "sink", "toolbox", "tool c", "trash", "christmas", "halloween", "file", "bin"]):
		return HOME
	if n.contains("closet") or n.contains("wardrobe") or n.contains("armoire") or (room in ["mudroom", "entry", "closet"] and _any(n, ["locker", "cabinet", "bench"])):
		return CLOSET
	return {}


## Now and then something in the trunk of a parked car.
static func in_trunk(c: CarState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(c.id) + "/gear")
	_fill(TRUNK, c.trunk, float(c.info().trunk) - 60.0, 1.0, rng)


static func _fill(from: Dictionary, list: Array, most: float, much: float, rng: RandomNumberGenerator) -> void:
	for id: String in from:
		var odds: float = from[id] * much
		var some := int(odds) + int(rng.randf() < fmod(odds, 1.0))
		if some > 0 and id in ["glow_stick", "energy_bar", "mre", "fd_chili_mac", "matches", "fish_hooks"]:
			some = rng.randi_range(some, some + 3)
		var look := rng.randi()
		for _k in some:
			var it := filled(ItemKinds.one_of(id, rng) if ItemKinds.GOODS.has(id) else id, look % 8, rng)
			if Items.weight_of(list) + Items.weight(it) <= most * 0.95:
				if it.id in Tackle.BAITS:
					it["n"] = 12 if it.id == "nightcrawlers" else 8          # a tub
				Items.add(list, it)


## A bag may have something in it already: a med kit always has (MedLoot).
static func filled(id: String, v: int, rng: RandomNumberGenerator) -> Dictionary:
	var it := Items.make(id, {"v": v})
	if id in Medicine.KITS:
		MedLoot.fill_kit(it, rng)
	for e: Array in FILLED.get(id, []):
		if not (Items.known(e[0]) or ItemKinds.GOODS.has(e[0])) or rng.randf() >= float(e[1]):
			continue
		for _k in rng.randi_range(1, int(e[2])):
			var one := Items.make(ItemKinds.one_of(e[0], rng) if ItemKinds.GOODS.has(e[0]) else e[0], {"v": rng.randi() % 8})
			if Items.no_room(it, one) == "":
				Items.add(Items.inside(it), one)
	return it


static func _any(text: String, words: Array) -> bool:
	return words.any(func(w): return text.contains(w))
