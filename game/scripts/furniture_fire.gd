class_name FurnitureFire
extends RefCounted
## What stands only in fire stations: racks of turnout gear and air bottles, hoses folded, rolled and hung to dry, the washer for
## the gear, the long table everybody eats at, the pole. The keys are explained in FurnitureCatalog, "which" are pictures of
## tools/fire_prints.py. Built by FireMaker, set out by FireFurnish.

const DESIGNS := [
	# ---- the hall
	{"id": "fs_gear", "n": "turnout gear rack", "k": "fs_gear", "g": ["fs_gear"], "w": [1.80, 2.60], "h": [2.00, 2.00], "d": [0.56, 0.56], "lb": 150, "plain": true},
	{"id": "fs_gearshort", "n": "small turnout gear rack", "k": "fs_gear", "g": ["fs_gearshort"], "w": [1.24, 1.24], "h": [2.00, 2.00], "d": [0.56, 0.56], "lb": 80, "plain": true},
	{"id": "fs_packs", "n": "rack of air packs", "k": "fs_packs", "g": ["fs_packs"], "w": [1.50, 2.10], "h": [1.75, 1.75], "d": [0.40, 0.40], "lb": 60, "plain": true},
	{"id": "fs_bottles", "n": "rack of air bottles", "k": "fs_bottles", "g": ["fs_bottles"], "w": [1.10, 1.50], "h": [1.25, 1.25], "d": [0.62, 0.62], "lb": 40, "plain": true},
	{"id": "fs_fill", "n": "air bottle filling station", "k": "fs_fill", "g": ["fs_fill"], "w": [1.50, 1.60], "h": [1.90, 1.90], "d": [0.90, 0.90], "lb": 30, "plain": true},
	{"id": "fs_hoses", "n": "hose rack", "k": "fs_hoses", "g": ["fs_hoses"], "w": [1.50, 2.20], "h": [1.95, 1.95], "d": [0.70, 0.70], "lb": 220, "plain": true},
	{"id": "fs_rolls", "n": "rack of rolled hoses", "k": "fs_rolls", "g": ["fs_rolls"], "w": [1.70, 2.30], "h": [1.95, 1.95], "d": [0.46, 0.46], "lb": 120, "plain": true},
	{"id": "fs_drying", "n": "hoses hung to dry", "k": "fs_drying", "g": ["fs_drying"], "w": [1.60, 2.20], "h": [2.35, 2.35], "d": [0.50, 0.50], "plain": true, "bump": false},
	{"id": "fs_extractor", "n": "gear washer", "k": "fs_extractor", "g": ["fs_extractor"], "w": [0.96, 1.05], "h": [1.55, 1.55], "d": [1.00, 1.00], "lb": 60, "plain": true},
	{"id": "fs_dryer", "n": "gear dryer", "k": "fs_dryer", "g": ["fs_dryer"], "w": [1.30, 1.50], "h": [1.95, 1.95], "d": [0.70, 0.70], "lb": 40, "plain": true},
	{"id": "fs_irons", "n": "rack of axes and bars", "k": "fs_irons", "g": ["fs_irons"], "w": [1.30, 1.70], "h": [1.15, 1.15], "d": [0.14, 0.14], "hang": 0.75, "lb": 40, "plain": true},
	{"id": "fs_ladders", "n": "ladders on the wall", "k": "fs_ladders", "g": ["fs_ladders"], "w": [3.40, 4.40], "h": [0.95, 0.95], "d": [0.20, 0.20], "hang": 1.25, "plain": true},
	{"id": "fs_medbags", "n": "shelf of medical bags", "k": "fs_medbags", "g": ["fs_medbags"], "w": [1.10, 1.40], "h": [1.90, 1.90], "d": [0.48, 0.48], "lb": 120, "plain": true},
	{"id": "fs_foam", "n": "buckets of foam", "k": "fs_foam", "g": ["fs_foam"], "w": [1.05, 1.20], "h": [1.05, 1.05], "d": [0.80, 0.80], "round": true, "plain": true},
	{"id": "fs_cones", "n": "cones and road signs", "k": "fs_cones", "g": ["fs_cones"], "w": [1.00, 1.20], "h": [1.10, 1.10], "d": [0.50, 0.50], "plain": true},
	{"id": "fs_extinguishers", "n": "row of fire extinguishers", "k": "fs_extinguishers", "g": ["fs_extinguishers"], "w": [1.10, 1.60], "h": [0.62, 0.62], "d": [0.34, 0.34], "plain": true},
	{"id": "fs_pole", "n": "fire pole", "k": "fs_pole", "g": ["fs_pole"], "w": [1.30, 1.30], "h": [2.50, 2.50], "d": [1.30, 1.30], "round": true, "plain": true, "bump": false},
	{"id": "fs_board", "n": "gear tags", "k": "fs_board", "g": ["fs_board"], "w": [0.90, 1.20], "h": [0.70, 0.80], "d": [0.03, 0.03], "hang": 1.20, "plain": true, "item": 5},
	# ---- where the crew lives
	{"id": "fs_table", "n": "crew's table", "k": "fs_table", "g": ["fs_table"], "w": [2.40, 3.40], "h": [0.76, 0.76], "d": [1.06, 1.12], "round": true, "plain": true, "bump": false},
	{"id": "fs_tableshort", "n": "crew's small table", "k": "fs_table", "g": ["fs_tableshort"], "w": [1.40, 1.70], "h": [0.76, 0.76], "d": [0.90, 0.95], "round": true, "plain": true, "bump": false},
	{"id": "fs_recliner", "n": "crew's recliner", "k": "fs_recliner", "reclines": true, "g": ["fs_recliner"], "w": [0.92, 0.98], "h": [1.06, 1.06], "d": [0.96, 1.00], "lb": 15, "plain": true},
	{"id": "fs_bunk", "n": "firefighter's bunk", "k": "fs_bunk", "g": ["fs_bunk"], "w": [1.00, 1.05], "h": [0.62, 0.62], "d": [2.06, 2.06], "lb": 70, "plain": true},
	{"id": "fs_lockers", "n": "crew's lockers", "k": "fs_lockers", "g": ["fs_lockers"], "w": [1.20, 1.80], "h": [1.95, 1.95], "d": [0.55, 0.55], "lb": 190, "plain": true},
	{"id": "fs_dogbed", "n": "dog's bed", "k": "fs_dogbed", "g": ["fs_dogbed"], "w": [1.00, 1.10], "h": [0.24, 0.24], "d": [0.74, 0.74], "round": true, "plain": true, "bump": false},
	{"id": "fs_chili", "n": "chili trophy", "k": "fs_chili", "g": ["fs_chili"], "w": [0.50, 0.60], "h": [1.45, 1.45], "d": [0.46, 0.50], "plain": true},
	# ---- for visitors
	{"id": "fs_bell", "n": "brass bell", "k": "fs_bell", "g": ["fs_bell"], "w": [0.72, 0.80], "h": [1.35, 1.35], "d": [0.60, 0.60], "round": true, "plain": true},
	{"id": "fs_handcart", "n": "antique hose cart", "k": "fs_handcart", "g": ["fs_handcart"], "w": [2.10, 2.30], "h": [1.38, 1.38], "d": [1.10, 1.20], "round": true, "plain": true},
	{"id": "fs_hydrant", "n": "painted hydrant", "k": "fs_hydrant", "g": ["fs_hydrant"], "w": [0.44, 0.48], "h": [0.86, 0.86], "d": [0.44, 0.48], "round": true, "plain": true},
	{"id": "fs_hats", "n": "old helmets", "k": "fs_hats", "g": ["fs_hats"], "w": [1.10, 1.50], "h": [0.72, 0.72], "d": [0.34, 0.34], "hang": 1.40, "plain": true},
	{"id": "fs_callbox", "n": "fire alarm box", "k": "fs_callbox", "g": ["fs_callbox"], "w": [0.34, 0.38], "h": [0.52, 0.56], "d": [0.20, 0.20], "hang": 1.10, "plain": true, "item": 22},
	{"id": "fs_name", "n": "station's name", "k": "fs_name", "g": ["fs_name"], "w": [1.80, 2.60], "h": [0.62, 0.70], "d": [0.05, 0.05], "hang": 1.62, "plain": true},
	# ---- pictures
	{"id": "fs_callscreen", "n": "call screen", "k": "fs_callscreen", "g": ["fs_callscreen"], "w": [0.95, 1.20], "h": [0.95, 1.05], "d": [0.07, 0.07], "hang": 1.42, "plain": true},
	{"id": "fs_emblem", "n": "fire department's emblem", "k": "fs_emblem", "which": ["FD_BADGE"], "g": ["fs_emblem"], "w": [0.90, 1.15], "h": [0.90, 1.15], "d": [0.05, 0.05], "hang": 1.22, "plain": true, "item": 14},
	{"id": "fs_brass", "n": "memorial plaque", "k": "fs_emblem", "which": ["FD_BRASS"], "g": ["fs_emblem", "fs_brass"], "rare": 0.4, "w": [0.70, 0.80], "h": [0.70, 0.80], "d": [0.05, 0.05], "hang": 1.30, "plain": true, "item": 24},
	{"id": "fs_runs", "n": "run board", "k": "hp_print", "which": ["FD_RUNS"], "g": ["fs_runs"], "w": [1.05, 1.25], "h": [0.95, 1.05], "d": [0.03, 0.03], "hang": 1.02, "plain": true, "item": 8},
	{"id": "fs_chores", "n": "duty board", "k": "hp_print", "which": ["FD_CHORES"], "g": ["fs_chores"], "w": [0.90, 1.10], "h": [0.85, 0.95], "d": [0.03, 0.03], "hang": 1.08, "plain": true, "item": 6},
	{"id": "fs_district", "n": "map of the district", "k": "hp_print", "which": ["FD_DISTRICT"], "g": ["fs_district"], "w": [1.20, 1.60], "h": [1.10, 1.30], "d": [0.03, 0.03], "hang": 0.92, "plain": true, "item": 4},
	{"id": "fs_patches", "n": "board of patches", "k": "hp_print", "which": ["FD_PATCHES"], "g": ["fs_patches"], "w": [0.95, 1.20], "h": [0.95, 1.15], "d": [0.03, 0.03], "hang": 1.02, "plain": true, "item": 6},
	{"id": "fs_photos", "n": "photographs of the crew", "k": "hp_print", "which": ["FD_PHOTOS"], "g": ["fs_photos"], "w": [0.95, 1.15], "h": [0.90, 1.05], "d": [0.03, 0.03], "hang": 1.12, "plain": true, "item": 5},
	{"id": "fs_knots", "n": "knot board", "k": "hp_print", "which": ["FD_KNOTS"], "g": ["fs_knots"], "w": [0.90, 1.10], "h": [0.85, 0.95], "d": [0.03, 0.03], "hang": 1.10, "plain": true, "item": 6},
	{"id": "fs_placards", "n": "placard chart", "k": "hp_print", "which": ["FD_PLACARDS"], "frame": "none", "g": ["fs_poster", "fs_lesson"], "w": [0.80, 1.00], "h": [0.80, 1.00], "d": [0.01, 0.01], "hang": 1.10, "plain": true, "item": 0.3},
	{"id": "fs_days", "n": "safety sign", "k": "hp_print", "which": ["FD_DAYS"], "g": ["fs_days"], "w": [0.75, 0.95], "h": [0.75, 0.95], "d": [0.02, 0.02], "hang": 1.25, "plain": true, "item": 4},
	{"id": "fs_stopdrop", "n": "safety poster", "k": "hp_print", "which": ["FD_STOPDROP"], "frame": "none", "g": ["fs_poster", "fs_lesson"], "w": [0.70, 0.85], "h": [0.70, 0.85], "d": [0.01, 0.01], "hang": 1.18, "plain": true, "item": 0.3},
	{"id": "fs_bear", "n": "forest fire poster", "k": "hp_print", "which": ["FD_BEAR"], "frame": "none", "g": ["fs_poster", "fs_public"], "w": [0.70, 0.85], "h": [0.70, 0.85], "d": [0.01, 0.01], "hang": 1.18, "plain": true, "item": 0.3},
	{"id": "fs_pancakes", "n": "pancake breakfast poster", "k": "hp_print", "which": ["FD_PANCAKES"], "frame": "none", "g": ["fs_poster", "fs_public"], "w": [0.65, 0.80], "h": [0.65, 0.80], "d": [0.01, 0.01], "hang": 1.20, "plain": true, "item": 0.3},
	{"id": "fs_alarm", "n": "smoke alarm poster", "k": "hp_print", "which": ["FD_ALARM"], "frame": "none", "g": ["fs_poster", "fs_public", "fs_lesson"], "w": [0.65, 0.80], "h": [0.65, 0.80], "d": [0.01, 0.01], "hang": 1.20, "plain": true, "item": 0.3},
	{"id": "fs_join", "n": "recruiting poster", "k": "hp_print", "which": ["FD_JOIN"], "frame": "none", "g": ["fs_poster", "fs_public"], "w": [0.70, 0.90], "h": [0.70, 0.90], "d": [0.01, 0.01], "hang": 1.15, "plain": true, "item": 0.3},
	{"id": "fs_boot", "n": "fund drive poster", "k": "hp_print", "which": ["FD_BOOT"], "frame": "none", "g": ["fs_poster", "fs_public"], "w": [0.65, 0.80], "h": [0.65, 0.80], "d": [0.01, 0.01], "hang": 1.20, "plain": true, "item": 0.3},
	{"id": "fs_spot", "n": "portrait of the station's dog", "k": "hp_print", "which": ["FD_SPOT"], "g": ["fs_spot"], "w": [0.60, 0.80], "h": [0.60, 0.80], "d": [0.03, 0.03], "hang": 1.28, "plain": true, "item": 4},
	{"id": "fs_notes", "n": "notice board", "k": "hp_print", "which": ["FD_NOTES"], "g": ["fs_notes"], "w": [0.95, 1.20], "h": [0.85, 1.00], "d": [0.03, 0.03], "hang": 1.08, "plain": true, "item": 6},
	{"id": "fs_toolboard", "n": "tool board", "k": "hp_print", "which": ["FD_TOOLS"], "g": ["fs_toolboard"], "w": [1.10, 1.35], "h": [1.05, 1.20], "d": [0.04, 0.04], "hang": 0.98, "lb": 25, "plain": true},
	{"id": "fs_scope", "n": "heat camera's screen", "k": "fs_callscreen", "which": ["FD_SCOPE"], "g": ["fs_scope"], "w": [0.90, 1.10], "h": [0.85, 0.95], "d": [0.07, 0.07], "hang": 1.30, "plain": true},
]
