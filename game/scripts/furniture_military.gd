class_name FurnitureMilitary
extends RefCounted
## What stands only in buildings of the armed forces: steel bunks with wool blankets, footlockers, rucksacks, crates and field gear, the map
## table, radios, bombs, and in the hangars whole aircraft. The keys are explained in FurnitureCatalog. Built by MilitaryMaker, set out by
## MilitaryFurnish.

const DESIGNS := [
	# ---- where they sleep
	{"id": "mb_bunk", "n": "army bunk bed", "k": "mb_bunk", "g": ["mb_bunk"], "w": [0.96, 0.98], "h": [1.62, 1.62], "d": [2.05, 2.05], "plain": true},
	{"id": "mb_rack", "n": "army bed", "k": "mb_rack", "g": ["mb_rack"], "w": [0.96, 0.98], "h": [0.86, 0.86], "d": [2.05, 2.05], "plain": true},
	{"id": "mb_cot", "n": "folding cot", "k": "mb_cot", "pack": "army_cot", "g": ["mb_cot"], "w": [0.72, 0.76], "h": [0.44, 0.44], "d": [1.95, 1.95], "plain": true},
	{"id": "mb_footlocker", "n": "footlocker", "k": "mb_footlocker", "g": ["mb_footlocker"], "w": [0.80, 0.84], "h": [0.42, 0.42], "d": [0.42, 0.44], "lb": 70, "plain": true},
	{"id": "mb_wallocker", "n": "wall locker", "k": "mb_wallocker", "g": ["mb_wallocker"], "w": [0.90, 0.94], "h": [1.92, 1.92], "d": [0.56, 0.56], "lb": 180, "plain": true},
	# ---- gear and supplies
	{"id": "mb_rucks", "n": "rack of rucksacks", "k": "mb_rucks", "g": ["mb_rucks"], "w": [1.50, 2.10], "h": [1.90, 1.90], "d": [0.56, 0.56], "lb": 160, "plain": true},
	{"id": "mb_helmets", "n": "rack of helmets and vests", "k": "mb_helmets", "g": ["mb_helmets"], "w": [1.40, 2.00], "h": [1.80, 1.80], "d": [0.50, 0.50], "lb": 90, "plain": true},
	{"id": "mb_rifles", "n": "army rifle rack", "k": "mb_rifles", "g": ["mb_rifles"], "w": [1.20, 1.60], "h": [1.36, 1.36], "d": [0.46, 0.46], "lb": 40, "plain": true},
	{"id": "mb_crates", "n": "stack of army crates", "k": "mb_crates", "g": ["mb_crates"], "w": [1.20, 1.50], "h": [1.20, 1.55], "d": [0.80, 0.90], "lb": 200, "plain": true},
	{"id": "mb_pallet", "n": "pallet of rations", "k": "mb_pallet", "g": ["mb_pallet"], "w": [1.22, 1.22], "h": [1.30, 1.55], "d": [1.02, 1.02], "round": true, "plain": true},
	{"id": "mb_cans", "n": "rack of jerry cans", "k": "mb_cans", "g": ["mb_cans"], "w": [1.30, 1.70], "h": [1.25, 1.25], "d": [0.44, 0.44], "plain": true},
	{"id": "mb_tents", "n": "bundled tents and nets", "k": "mb_tents", "g": ["mb_tents"], "w": [1.60, 2.00], "h": [1.45, 1.45], "d": [0.80, 0.85], "plain": true},
	{"id": "mb_ammobox", "n": "ammunition shelves", "k": "mb_ammobox", "g": ["mb_ammobox"], "w": [1.60, 2.20], "h": [1.95, 1.95], "d": [0.55, 0.55], "lb": 120, "plain": true},
	{"id": "mb_bombs", "n": "rack of practice bombs", "k": "mb_bombs", "g": ["mb_bombs"], "w": [2.30, 2.50], "h": [1.30, 1.30], "d": [1.10, 1.20], "round": true, "plain": true},
	{"id": "mb_jackets", "n": "rack of life jackets", "k": "mb_jackets", "g": ["mb_jackets"], "w": [1.50, 2.10], "h": [1.85, 1.85], "d": [0.52, 0.52], "lb": 60, "plain": true},
	{"id": "mb_buoy", "n": "channel buoy", "k": "mb_buoy", "g": ["mb_buoy"], "w": [0.95, 1.10], "h": [2.60, 2.60], "d": [0.95, 1.10], "round": true, "plain": true},
	# ---- where they work
	{"id": "mb_maptable", "n": "map table", "k": "mb_maptable", "g": ["mb_maptable"], "w": [2.20, 2.60], "h": [0.92, 0.92], "d": [1.30, 1.40], "round": true, "plain": true, "bump": false},
	{"id": "mb_radioset", "n": "field radio station", "k": "mb_radioset", "g": ["mb_radioset"], "w": [1.50, 1.80], "h": [1.55, 1.55], "d": [0.70, 0.75], "lb": 40, "plain": true},
	{"id": "mb_sandtable", "n": "terrain model", "k": "mb_sandtable", "g": ["mb_sandtable"], "w": [1.90, 2.30], "h": [0.86, 0.90], "d": [1.25, 1.40], "round": true, "plain": true, "bump": false},
	{"id": "mb_uniform", "n": "uniform on show", "k": "mb_uniform", "g": ["mb_uniform"], "w": [0.62, 0.66], "h": [1.90, 1.90], "d": [0.50, 0.54], "plain": true},
	{"id": "mb_colors", "n": "row of flags", "k": "mb_colors", "g": ["mb_colors"], "w": [1.70, 2.10], "h": [2.35, 2.35], "d": [0.42, 0.42], "plain": true},
	{"id": "mb_stand", "n": "maintenance stand", "k": "mb_stand", "g": ["mb_stand"], "w": [1.50, 1.70], "h": [2.60, 2.60], "d": [2.40, 2.60], "round": true, "plain": true},
	{"id": "mb_jet", "n": "jet engine on a dolly", "k": "mb_jet", "g": ["mb_jet"], "w": [1.50, 1.60], "h": [1.65, 1.65], "d": [3.10, 3.40], "round": true, "plain": true},
	# ---- on the walls
	{"id": "mb_emblem", "n": "emblem", "k": "mb_emblem", "g": ["mb_emblem"], "w": [0.90, 1.20], "h": [0.90, 1.20], "d": [0.05, 0.05], "hang": 1.25, "plain": true, "item": 14},
	{"id": "mb_name", "n": "name of the unit", "k": "mb_name", "g": ["mb_name"], "w": [2.20, 3.00], "h": [0.62, 0.70], "d": [0.05, 0.05], "hang": 1.75, "plain": true},
	{"id": "mb_slogan", "n": "sign", "k": "mb_slogan", "g": ["mb_slogan"], "w": [1.30, 1.70], "h": [0.40, 0.46], "d": [0.03, 0.03], "hang": 1.55, "plain": true, "item": 5},
	{"id": "mb_warning", "n": "warning sign", "k": "mb_warning", "g": ["mb_warning"], "w": [0.62, 0.72], "h": [0.44, 0.50], "d": [0.02, 0.02], "hang": 1.38, "plain": true, "item": 2},
	{"id": "mb_command", "n": "chain of command", "k": "mb_command", "g": ["mb_command"], "w": [1.60, 2.00], "h": [0.95, 1.00], "d": [0.03, 0.03], "hang": 1.05, "plain": true, "item": 9},
	# ---- whole aircraft, a boat: see MilitaryThings
	{"id": "mb_warthog", "n": "attack jet", "k": "mb_big", "thing": "warthog", "g": ["mb_warthog"], "w": [17.6, 17.6], "h": [4.5, 4.5], "d": [17.0, 17.0], "round": true, "plain": true},
	{"id": "mb_hawk", "n": "army helicopter", "k": "mb_big", "thing": "hawk_folded", "g": ["mb_hawk"], "w": [3.4, 3.4], "h": [5.5, 5.5], "d": [17.7, 17.7], "round": true, "plain": true},
	{"id": "mb_rescue", "n": "Coast Guard helicopter", "k": "mb_big", "thing": "rescue_folded", "g": ["mb_rescue"], "w": [3.4, 3.4], "h": [5.5, 5.5], "d": [17.7, 17.7], "round": true, "plain": true},
	{"id": "mb_boat", "n": "response boat", "k": "mb_big", "thing": "boat", "g": ["mb_boat"], "w": [2.7, 2.7], "h": [3.1, 3.1], "d": [8.9, 8.9], "round": true, "plain": true},
]
