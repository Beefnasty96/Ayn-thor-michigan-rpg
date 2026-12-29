class_name FurnitureGear
extends RefCounted
## Camping gear that stands or lies somewhere set up: what people unpack (Gear.SETS), and the racks and heaps it is found on. "pack" is
## the thing it is packed up into. The other keys are explained in FurnitureCatalog. Built by GearMaker.

const DESIGNS := [
	# ---- to sleep in and on
	{"id": "cg_sleeping_bag", "n": "sleeping bag", "k": "cg_bag", "pack": "sleeping_bag", "g": ["cg_bag"], "w": [0.78, 0.78], "h": [0.11, 0.11], "d": [1.95, 1.95], "plain": true, "bump": false},
	{"id": "cg_mummy_bag", "n": "mummy sleeping bag", "k": "cg_bag", "pack": "mummy_bag", "g": ["cg_bag"], "w": [0.76, 0.76], "h": [0.15, 0.15], "d": [2.05, 2.05], "plain": true, "bump": false},
	{"id": "cg_kids_bag", "n": "kids' sleeping bag", "k": "cg_bag", "pack": "kids_bag", "g": ["cg_bag"], "w": [0.66, 0.66], "h": [0.10, 0.10], "d": [1.55, 1.55], "plain": true, "bump": false},
	{"id": "cg_winter_bag", "n": "winter sleeping bag", "k": "cg_bag", "pack": "winter_bag", "g": ["cg_bag"], "w": [0.82, 0.82], "h": [0.21, 0.21], "d": [2.10, 2.10], "plain": true, "bump": false},
	{"id": "cg_sleep_system", "n": "army sleep system", "k": "cg_bag", "pack": "sleep_system", "g": ["cg_bag"], "w": [0.84, 0.84], "h": [0.22, 0.22], "d": [2.12, 2.12], "plain": true, "bump": false},
	{"id": "cg_bivy", "n": "bivy sack", "k": "cg_bag", "pack": "bivy", "g": ["cg_bag"], "w": [0.80, 0.80], "h": [0.12, 0.12], "d": [2.12, 2.12], "plain": true, "bump": false},
	{"id": "cg_foam_pad", "n": "foam pad", "k": "cg_pad", "pack": "foam_pad", "g": ["cg_pad"], "w": [0.51, 0.51], "h": [0.025, 0.025], "d": [1.83, 1.83], "plain": true, "bump": false},
	{"id": "cg_army_mat", "n": "army sleeping mat", "k": "cg_pad", "pack": "army_mat", "g": ["cg_pad"], "w": [0.60, 0.60], "h": [0.020, 0.020], "d": [1.85, 1.85], "plain": true, "bump": false},
	{"id": "cg_air_mattress", "n": "air mattress", "k": "cg_pad", "pack": "air_mattress", "g": ["cg_pad"], "w": [0.95, 0.95], "h": [0.20, 0.20], "d": [1.90, 1.90], "plain": true},
	{"id": "cg_wool_blanket", "n": "wool blanket", "k": "cg_pad", "pack": "wool_blanket", "g": ["cg_pad"], "w": [1.40, 1.40], "h": [0.018, 0.018], "d": [2.00, 2.00], "plain": true, "bump": false},
	{"id": "cg_poncho_liner", "n": "poncho liner", "k": "cg_pad", "pack": "poncho_liner", "g": ["cg_pad"], "w": [1.45, 1.45], "h": [0.020, 0.020], "d": [2.05, 2.05], "plain": true, "bump": false},
	{"id": "cg_camp_cot", "n": "camp cot", "k": "cg_cot", "pack": "camp_cot", "g": ["cg_cot"], "w": [0.72, 0.72], "h": [0.42, 0.42], "d": [1.95, 1.95], "plain": true},
	# ---- shelter
	{"id": "cg_solo_tent", "n": "backpacking tent", "k": "cg_solo", "pack": "solo_tent", "g": ["cg_tent"], "w": [1.15, 1.15], "h": [1.05, 1.05], "d": [2.45, 2.45], "lb": 40, "plain": true},
	{"id": "cg_dome_tent", "n": "two-person tent", "k": "cg_dome", "pack": "dome_tent", "g": ["cg_tent"], "w": [2.10, 2.10], "h": [1.25, 1.25], "d": [2.30, 2.30], "lb": 80, "plain": true},
	{"id": "cg_pup_tent", "n": "army pup tent", "k": "cg_pup", "pack": "pup_tent", "g": ["cg_tent"], "w": [1.80, 1.80], "h": [1.12, 1.12], "d": [2.60, 2.60], "lb": 60, "plain": true},
	{"id": "cg_frame_tent", "n": "A-frame tent", "k": "cg_pup", "pack": "frame_tent", "g": ["cg_tent"], "w": [1.90, 1.90], "h": [1.25, 1.25], "d": [2.60, 2.60], "lb": 60, "plain": true},
	{"id": "cg_big_dome", "n": "six-person dome tent", "k": "cg_dome", "pack": "big_dome", "g": ["cg_tent"], "w": [3.10, 3.10], "h": [1.85, 1.85], "d": [3.10, 3.10], "lb": 150, "plain": true},
	{"id": "cg_tunnel_tent", "n": "tunnel tent", "k": "cg_tunnel", "pack": "tunnel_tent", "g": ["cg_tent"], "w": [2.20, 2.20], "h": [1.40, 1.40], "d": [3.60, 3.60], "lb": 110, "plain": true},
	{"id": "cg_tipi_tent", "n": "tipi tent", "k": "cg_round", "pack": "tipi_tent", "g": ["cg_tent"], "w": [3.90, 3.90], "h": [2.95, 2.95], "d": [3.90, 3.90], "plain": true, "bump": false, "round": true},
	{"id": "cg_bell_tent", "n": "bell tent", "k": "cg_round", "pack": "bell_tent", "g": ["cg_tent"], "w": [4.20, 4.20], "h": [2.80, 2.80], "d": [4.20, 4.20], "plain": true, "bump": false, "round": true},
	{"id": "cg_arctic_tent", "n": "army arctic tent", "k": "cg_round", "pack": "arctic_tent", "g": ["cg_tent"], "w": [4.00, 4.00], "h": [2.60, 2.60], "d": [4.00, 4.00], "plain": true, "bump": false, "round": true},
	{"id": "cg_hunting_blind", "n": "hunting blind", "k": "cg_blind", "pack": "hunting_blind", "g": ["cg_tent"], "w": [1.90, 1.90], "h": [2.10, 2.10], "d": [1.90, 1.90], "plain": true, "bump": false, "round": true},
	{"id": "cg_canopy", "n": "pop-up canopy", "k": "cg_canopy", "pack": "canopy", "g": ["cg_tent"], "w": [3.05, 3.05], "h": [2.75, 2.75], "d": [3.05, 3.05], "plain": true, "bump": false, "round": true},
	{"id": "cg_wall_tent", "n": "canvas wall tent", "k": "cg_house", "pack": "wall_tent", "g": ["cg_tent"], "w": [3.40, 3.40], "h": [2.55, 2.55], "d": [3.80, 3.80], "plain": true, "bump": false, "round": true},
	{"id": "cg_cabin_tent", "n": "family tent", "k": "cg_house", "pack": "cabin_tent", "g": ["cg_tent"], "w": [3.00, 3.00], "h": [2.30, 2.30], "d": [3.00, 3.00], "plain": true, "bump": false, "round": true},
	{"id": "cg_crew_tent", "n": "army crew tent", "k": "cg_house", "pack": "crew_tent", "g": ["cg_tent"], "w": [3.40, 3.40], "h": [2.45, 2.45], "d": [3.40, 3.40], "plain": true, "bump": false, "round": true},
	{"id": "cg_tarp", "n": "tarp shelter", "k": "cg_tarp", "pack": "tarp", "g": ["cg_tent"], "w": [2.60, 2.60], "h": [1.55, 1.55], "d": [2.20, 2.20], "plain": true, "bump": false, "round": true},
	{"id": "cg_camo_net", "n": "camouflage net", "k": "cg_net", "pack": "camo_net", "g": ["cg_tent"], "w": [3.40, 3.40], "h": [2.40, 2.40], "d": [3.40, 3.40], "plain": true, "bump": false, "round": true},
	# ---- round the fire
	{"id": "cg_camp_chair", "n": "camp chair", "k": "cg_chair", "pack": "camp_chair", "g": ["cg_seat"], "w": [0.80, 0.80], "h": [0.90, 0.90], "d": [0.58, 0.58], "plain": true},
	{"id": "cg_camp_stool", "n": "folding stool", "k": "cg_stool", "pack": "camp_stool", "g": ["cg_seat"], "w": [0.40, 0.40], "h": [0.44, 0.44], "d": [0.40, 0.40], "plain": true, "round": true},
	{"id": "cg_camp_table", "n": "camp table", "k": "cg_table", "pack": "camp_table", "g": ["cg_table"], "w": [1.20, 1.20], "h": [0.70, 0.70], "d": [0.60, 0.60], "plain": true, "bump": false},
	# ---- where it is found
	{"id": "cg_rack", "n": "rack of camping gear", "k": "cg_rack", "g": ["gp_tent", "wj_dept"], "w": [2.20, 2.60], "h": [2.05, 2.05], "d": [0.70, 0.74], "lb": 220, "plain": true},
	{"id": "cg_surplus", "n": "army surplus rack", "k": "cg_surplus", "g": ["gp_tent", "cg_surplus"], "w": [2.00, 2.50], "h": [2.05, 2.05], "d": [0.62, 0.66], "lb": 220, "plain": true},
	{"id": "cg_heap", "n": "camping gear", "k": "cg_heap", "g": ["garagefloor", "attic", "cl_box"], "w": [1.75, 1.95], "h": [0.72, 0.72], "d": [0.70, 0.75], "plain": true, "rare": 0.35, "round": true, "shade": true},
	# ---- med kits (Medicine, MedLoot.KITS_IN): one stands, lies or hangs there, a thing to take or to look into
	{"id": "mk_floor", "n": "med kit", "k": "mk_kit", "kits": ["med_kit", "med_kit", "trauma_bag"], "g": ["medkit_floor"], "w": [0.42, 0.42], "h": [0.32, 0.32], "d": [0.26, 0.26], "plain": true, "bump": false},
	{"id": "mk_floor_soft", "n": "first aid kit", "k": "mk_kit", "kits": ["first_aid_kit"], "g": ["medkit_floor"], "w": [0.28, 0.28], "h": [0.20, 0.20], "d": [0.14, 0.14], "plain": true, "bump": false},
	{"id": "mk_top", "n": "first aid kit", "k": "mk_kit", "kits": ["first_aid_kit", "first_aid_kit", "car_med_kit"], "g": ["medkit_top"], "w": [0.26, 0.26], "h": [0.20, 0.20], "d": [0.12, 0.12], "plain": true, "on": true, "bump": false},
	{"id": "mk_top_big", "n": "med kit", "k": "mk_kit", "kits": ["med_kit"], "g": ["medkit_top"], "w": [0.38, 0.38], "h": [0.27, 0.27], "d": [0.22, 0.22], "plain": true, "on": true, "bump": false, "rare": 0.6},
	{"id": "mk_wall", "n": "med kit on the wall", "k": "mk_kit", "kits": ["wall_med_kit"], "g": ["medkit_wall"], "w": [0.32, 0.32], "h": [0.28, 0.28], "d": [0.12, 0.12], "hang": 1.35, "plain": true, "bump": false},
]
