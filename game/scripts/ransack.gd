class_name Ransack
extends RefCounted
## Everybody was here before you. How much is left in a building, what they took and what they left lying about.
##
## Every home, shop and office has a fate, the same in every game. Whoever came first took what they needed: guns, medicine,
## water and food are nearly gone, clothes and tools less so, books and toys hardly. FurnitureMaker asks here while it draws a
## shelf (left(), spans()), so what is gone is neither drawn nor to be found, and Litter drops some of it on the floors.
## Some gun stores were locked up in time: nobody got in, see Openings.is_sealed(). Secret bunkers were never found.
## Safe on worker threads.

enum { SEALED, SPARED, PICKED, LOOTED }

## How likely each fate is for somebody's home, a shop, and everything else, of 1: SPARED, PICKED (the rest is LOOTED).
const CHANCES := {"home": [0.27, 0.47], "shop": [0.07, 0.55], "other": [0.24, 0.50]}
## How much mess people made, 0 to 1.
const MESS := {SEALED: 0.0, SPARED: 0.12, PICKED: 0.6, LOOTED: 1.0}
## The part of the gun stores with a building of their own that nobody got into.
const LOCKED_UP := 0.28
const CELL := 0.42                   ## goods on a shelf are taken in steps this wide, meters
const SHOP_ROOMS := ["am_", "gp_", "wd_", "mf_", "ml_", "sb_", "vv_", "wj_", "dl_", "su_"]

## How much is left of what everybody was after in a place that was picked through. By rows of goods and by things.
const WANTED := {
	"guns": 0.10, "ammo": 0.12, "optics": 0.28, "meds": 0.17, "water": 0.20, "food": 0.27, "drinks": 0.24, "smokes": 0.14, "weed": 0.24, "fuel": 0.30,
	"tools": 0.33, "gadgets": 0.36, "valuables": 0.34, "clothes": 0.42, "house": 0.50, "leisure": 0.66, "office": 0.72}
const KINDS := {
	"guns": ["hunting_rifle", "tactical_rifle", "shotgun", "black_rifle", "lever_rifle", "musket", "handgun", "riot_shield", "bulletproof_vest", "baton", "plate_carrier", "tactical_vest"],
	"ammo": ["gp_ammo", "ammo_can", "ammo_crate", "ammo_shells"],
	"optics": ["gp_optics", "gp_hunt", "gp_knives", "riot_helmet", "police_radio", "handcuffs", "shortwave_radio", "army_compass", "compass", "walkie_talkie", "field_radio", "combat_knife", "bayonet", "survival_knife", "folding_knife", "bushcraft_knife", "skinning_knife", "fillet_knife", "boot_knife", "tanto_knife", "trench_knife", "karambit", "hunting_knife", "pocket_knife", "machete", "tomahawk", "multitool", "bear_spray",
		"chest_rig", "web_gear"],
	"meds": ["g_meds", "hp_supplies", "hp_drugs", "hp_blood", "pill_bottle", "medical_supplies", "medicine_vial", "iv_bag", "blood_bag", "first_aid_kit", "army_first_aid", "medic_bag", "trauma_bag", "med_kit", "wall_med_kit", "car_med_kit",
		"bandage", "trauma_dressing", "antiseptic_wipe", "splint", "tweezers", "sleeping_pills", "suture_kit"],
	"water": ["g_water", "water_bottle", "water_jug", "ice", "canteen", "army_canteen", "big_canteen", "water_can", "water_filter", "water_tablets", "trail_bottle", "thermos", "hydration_pack"],
	"food": ["pantry", "bucket_oats", "bucket_pasta", "bucket_wheat", "bucket_beans", "bucket_rice", "food_bucket", "preps", "su_prep", "snacks", "g_cereal", "g_cans", "g_chips", "g_candy", "g_bread", "g_jars", "g_pasta", "g_coffee", "g_baby", "g_milk", "g_dairy", "g_meat", "g_deli", "g_frozen",
		"p_apples", "p_oranges", "p_lemons", "p_potatoes", "p_greens", "p_bananas", "p_tomatoes", "p_carrots", "p_peppers", "p_cucumbers", "p_corn", "p_squash", "p_roots", "p_pears", "p_peaches",
		"p_berries", "p_grapes", "p_melons", "g_jerky", "popcorn", "big_cans", "ice_cream_bars", "big_can", "ration_carton", "canned_jar", "jar_peaches", "jar_tomatoes", "jar_beans",
		"jar_beets", "jar_cherries", "jar_kraut", "jar_carrots", "fruit", "apple", "orange", "pear", "lemon", "peach", "tomato",
		"bun_bag", "food_carton", "food_pan", "food_tub", "food_pail", "milk_crate", "bread_crate", "burger", "fries", "pie", "taco", "meal_box", "lunch_tray", "cream_pie", "cake", "muffin",
		"corn_cob", "pumpkin", "cheese_wheel", "fresh_fish", "fish_fillet", "egg_jar", "hot_dog", "donut", "onion_rings", "frozen_dessert", "meal_tray", "milk_carton", "ring_box", "shell_carton", "taco_shell", "mre", "trail_mix", "energy_bar", "hardtack"],
	"drinks": ["soda", "g_soda", "g_wine", "g_beer", "g_energy", "wine", "soda_cup", "drink_cooler"],
	"smokes": ["smokes", "zappo_lighter", "torch_lighter", "lighter_fluid"],
	"weed": ["w_flower", "w_edibles", "w_prerolls", "w_vapes", "w_wax", "w_drinks", "bud_jar", "bud_tub", "drying_branch", "weed_plant"],
	"fuel": ["propane_tank", "gas_can", "firewood", "g_oil", "lantern", "gas_cylinder", "propane_lantern", "led_lantern", "storm_lantern", "candle_lantern", "headlamp", "angle_light", "glow_stick", "matches", "fire_steel", "coalman_stove", "jet_stove"],
	"tools": ["adjustable_wrench", "wrench_set", "screwdriver_set", "breaker_bar", "torque_wrench", "rubber_mallet", "hacksaw", "pipe_cutter", "bottle_jack", "floor_jack", "caliper_tool", "spring_compressor", "glass_cups", "trim_tool", "multimeter", "scan_tool",
		"jumper_cables", "jump_pack", "slim_jim", "tire_pump", "tire_plugs", "g_tools", "su_tools", "g_garden", "hammer", "hatchet", "handsaw", "impact_gun", "socket_set", "tool_case", "power_drill", "jack_stand", "tire", "battery", "muffler", "extension_cord", "rope", "bicycle", "folding_shovel", "folding_saw", "paracord", "tarp"],
	"gadgets": ["g_gadgets", "g_games", "gp_used", "gp_phones", "laptop", "new_tv", "car_radio", "stereo", "leaf_blower"],
	"valuables": ["su_money", "gp_rings", "gp_watches", "gp_coins", "cash_bundle"],
	"clothes": ["hung_clothes", "su_clothes", "folded", "g_shoes", "g_sports", "pd_uniforms", "hung_shirt", "folded_clothes", "coat", "shirt", "fire_coat", "fire_boots", "fire_helmet", "dress_shoes", "sports_shoes", "handbag",
		"comforter", "gear_bag", "backpack", "day_pack", "hiking_pack", "trekking_pack", "frame_pack", "sling_bag", "dry_bag", "hunting_pack", "canoe_pack", "assault_pack", "molle_ruck", "alice_pack",
		"army_duffel", "haversack", "fanny_pack", "butt_pack", "pistol_belt", "fishing_vest", "hunting_vest", "gas_mask_bag"],
	"house": ["g_pets", "kettle", "dutch_oven", "frying_pan", "cast_skillet", "saucepan", "camping", "su_home", "g_clean", "g_paper", "g_shampoo", "g_kitchen", "g_paint", "w_gear", "w_feed", "wares", "carton", "towels", "pot", "paper_cups", "soil_bag", "sewing_kit", "cookie_tin", "needle", "thread", "denim_strip", "leather_strip", "wool_cloth"],
	"leisure": ["g_toys", "su_weird", "g_makeup", "cards", "books", "paperbacks", "cases", "magazines", "picture_books", "comic", "newspaper", "manual", "road_map", "book", "paperback", "magazine", "picture_book", "plush_toy", "guitar", "jersey", "sleeping_bag", "mummy_bag", "kids_bag", "winter_bag", "sleep_system", "bivy", "foam_pad", "army_mat", "air_mattress", "camp_cot", "army_cot",
		"wool_blanket", "poncho_liner", "camp_pillow", "solo_tent", "dome_tent", "big_dome", "tunnel_tent", "frame_tent", "tipi_tent", "bell_tent", "wall_tent", "cabin_tent", "hunting_blind", "canopy", "pup_tent",
		"crew_tent", "arctic_tent", "camo_net", "camp_chair", "camp_stool", "camp_table", "ice_chest", "mess_kit", "fishing_rod", "tackle_box", "cane_pole", "kids_rod", "casting_rod", "fly_rod", "lake_rod", "fishing_line", "braided_line", "fish_hooks", "sinkers", "bobber", "spinner", "fishing_spoon", "crankbait", "jig", "rubber_worm", "topwater_frog", "trout_fly",
		"landing_net", "tackle_tray", "tackle_bag", "big_tackle_box", "nightcrawlers", "bait_minnows", "crickets", "trail_map", "field_manual", "whistle", "carabiner", "signal_mirror"],
}

static var all_sealed := false       ## for tests: every gun store was locked up
static var _want := {}               ## what -> how much is left, from the two above

var fate := PICKED
var mess := 0.6                      ## how much lies on the floors, 0 to 1
var _more := 1.0                     ## the piece of furniture being made: did they stop at it, or walk past?
var _seed := 0


static func _roll(what: Variant) -> float:
	return float(hash(what) & 0xFFFFF) / 1048576.0


## What happened to a room and the home or shop it belongs to (an entry of "homes", see HomeFurnish.assign()), or null if
## nobody has been there.
static func of(e: Dictionary) -> Ransack:
	var role: String = (e.room as RoomSurvey).role
	if role.begins_with("bk_") or not e.has("home"):
		return null
	var f := fate_of(e)
	if f == SEALED:
		return null
	return with(f)


static func with(fate_: int) -> Ransack:
	var r := Ransack.new()
	r.fate = fate_
	r.mess = MESS[fate_]
	return r


## For a piece of furniture that is made again somewhere else: what was left on it when it was found. made: see FurnitureMaker.made.
static func again(made: Dictionary) -> Ransack:
	return with(int(made.fate)) if made.has("fate") else null


static func fate_of(e: Dictionary) -> int:
	if e.has("fate"):                     # (a storage unit knows it by its padlock)
		return int(e.fate)
	if (e.get("mcf", {}) as Dictionary).get("sealed", false):
		return SEALED
	var use: String = e.get("use", "")
	var kind := "other"
	if use.left(3) in SHOP_ROOMS:
		kind = "shop"
	elif use == "":
		kind = "home"
	# (A mall is one building, but its stores were not all robbed alike.)
	return _fate(e.seed if e.get("of", "") == "mall" else e.home, kind)


static func _fate(id: int, kind: String) -> int:
	var x := _roll([id, "fate"])
	var c: Array = CHANCES[kind]
	return SPARED if x < c[0] else (PICKED if x < c[0] + c[1] else LOOTED)


## The fate of a whole building, as its doors and windows show it. homes: the rooms in it, key: its name in the world.
static func of_building(homes: Array, key: String) -> int:
	for e: Dictionary in homes:
		if int(e.k) == 0 and e.has("home") and e.get("of", "") != "mall":
			return fate_of(e)
	return _fate(hash(key), "other")


## Was this gun store locked up before anybody could rob it? seed_: of the shop.
static func locked_up(seed_: int) -> bool:
	return all_sealed or _roll([seed_, "locked up"]) < LOCKED_UP


# ------------------------------------------------------------------ what is left

## The next piece of furniture. seed_: of the piece.
func piece(seed_: int) -> void:
	_seed = seed_
	var x := _roll([seed_, "piece"])
	_more = 0.12 if x < 0.28 else (0.75 if x < 0.58 else (1.3 if x < 0.85 else 2.1))


static func wanted(what: String) -> float:
	if _want.is_empty():
		var all := {}
		for k: String in KINDS:
			for id: String in KINDS[k]:
				all[id] = WANTED[k]
		_want = all
	return _want.get(what, WANTED.office)


## How much is left of a kind of things on this piece of furniture, 0 to 1.
func share(what: String) -> float:
	var k := wanted(what)
	match fate:
		SPARED: return 1.0 - (1.0 - k) * 0.35 * (2.0 - minf(_more, 1.6))
		LOOTED: k *= 0.5
	return clampf(k * _more, 0.0, 0.96)


## Is this one still here? n: tells it from the others of its kind.
func left(what: String, n: Variant) -> bool:
	return _roll([_seed, what, n]) < share(what)


## The parts of a row of goods from x0 to x1 that are still there: [[from, to], ...]. row: which row it is. Two rows in the
## same place have the same gaps, however long they are: the picture of a shelf from afar fits the shelf.
func spans(what: String, row: Variant, x0: float, x1: float) -> Array:
	var p := share(what) * 1.12
	var out := []
	var c0 := floori(x0 / CELL)
	var c1 := ceili(x1 / CELL)
	for c in range(c0, c1):
		if _roll([_seed, row, c]) >= p:
			continue
		var a := c * CELL
		var b := a + CELL
		if _roll([_seed, row, c - 1]) >= p:
			a += _roll([_seed, row, c, "a"]) * CELL * 0.45
		if _roll([_seed, row, c + 1]) >= p:
			b -= _roll([_seed, row, c, "b"]) * CELL * 0.45
		a = maxf(a, x0)
		b = minf(b, x1)
		if not out.is_empty() and a - float(out[-1][1]) < 0.002:
			out[-1][1] = b
		elif b - a > minf(0.05, (x1 - x0) * 0.5):
			out.append([a, b])
	return out
