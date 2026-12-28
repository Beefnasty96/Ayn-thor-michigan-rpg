class_name FurnitureJustice
extends RefCounted
## What stands only in police stations, jails and prisons: bunks and steel toilets, booking counters, gun racks, shelves of
## evidence, the desks of dispatchers and of whoever opens the doors. The keys are explained in FurnitureCatalog, "which" are
## pictures of tools/justice_prints.py. Built by JusticeMaker, set out by JusticeFurnish.

const DESIGNS := [
	# ---- a cell
	{"id": "pd_bunk", "n": "steel bunk", "k": "pd_bunk", "g": ["pd_bunk"], "w": [1.98, 1.98], "h": [1.52, 1.52], "d": [0.76, 0.76], "lb": 40, "plain": true, "bump": false},
	{"id": "pd_cot", "n": "steel bed", "k": "pd_bunk", "one": true, "g": ["pd_cot"], "w": [1.98, 1.98], "h": [0.46, 0.46], "d": [0.76, 0.76], "lb": 40, "plain": true},
	{"id": "pd_combi", "n": "steel toilet and sink", "k": "pd_combi", "g": ["pd_combi"], "w": [0.44, 0.44], "h": [0.96, 0.96], "d": [0.66, 0.66], "plain": true},
	{"id": "pd_celldesk", "n": "cell desk", "k": "pd_celldesk", "g": ["pd_celldesk"], "w": [0.80, 0.80], "h": [0.76, 0.76], "d": [0.82, 0.82], "lb": 12, "plain": true},
	{"id": "pd_cellshelf", "n": "cell shelf", "k": "pd_cellshelf", "g": ["pd_cellshelf"], "w": [0.60, 0.70], "h": [0.42, 0.42], "d": [0.26, 0.26], "hang": 1.52, "lb": 15, "plain": true},
	{"id": "pd_tote", "n": "prisoner's tote", "k": "pd_tote", "g": ["pd_tote"], "w": [0.58, 0.62], "h": [0.32, 0.36], "d": [0.40, 0.42], "lb": 45, "plain": true},
	{"id": "pd_mirror", "n": "steel mirror", "k": "pd_mirror", "g": ["pd_mirror"], "w": [0.30, 0.34], "h": [0.42, 0.42], "d": [0.02, 0.02], "hang": 1.30, "plain": true, "item": 6},
	{"id": "pd_photos", "n": "pictures from home", "k": "hp_print", "which": ["PD_PHOTOS"], "frame": "none", "g": ["pd_photos"], "w": [0.76, 0.90], "h": [0.76, 0.90], "d": [0.012, 0.012], "hang": 0.95, "plain": true, "item": 0.3},
	{"id": "pd_tally", "n": "scratched wall", "k": "hp_print", "which": ["PD_TALLY"], "frame": "none", "g": ["pd_tally"], "w": [0.90, 1.00], "h": [0.90, 1.00], "d": [0.008, 0.008], "hang": 0.85, "plain": true},
	# ---- where prisoners are together
	{"id": "pd_daytable", "n": "steel table with stools", "k": "pd_daytable", "g": ["pd_daytable"], "w": [1.62, 1.62], "h": [0.76, 0.76], "d": [1.62, 1.62], "round": true, "plain": true, "bump": false},
	{"id": "pd_chowtable", "n": "chow hall table", "k": "pd_chowtable", "g": ["pd_chowtable"], "w": [2.40, 3.60], "h": [0.76, 0.76], "d": [1.66, 1.66], "round": true, "plain": true, "bump": false},
	{"id": "pd_phones", "n": "prisoners' phones", "k": "pd_phones", "g": ["pd_phones"], "w": [1.40, 2.10], "h": [0.90, 0.90], "d": [0.30, 0.30], "hang": 0.95, "plain": true},
	{"id": "pd_booth", "n": "officer's desk", "k": "pd_booth", "g": ["pd_booth"], "w": [2.10, 2.40], "h": [1.12, 1.12], "d": [1.70, 1.70], "lb": 60, "tall": 1.40, "round": true, "plain": true, "bump": false},
	{"id": "pd_tvbox", "n": "caged TV", "k": "pd_tvbox", "g": ["pd_tvbox"], "w": [0.96, 0.96], "h": [0.62, 0.62], "d": [0.24, 0.24], "hang": 1.95, "plain": true},
	{"id": "pd_jugs", "n": "drink cart", "k": "pd_jugs", "g": ["pd_jugs"], "w": [0.95, 0.95], "h": [1.30, 1.30], "d": [0.52, 0.52], "lb": 25, "plain": true},
	{"id": "pd_rules", "n": "rules", "k": "hp_print", "which": ["PD_RULES"], "g": ["pd_rules"], "w": [0.62, 0.72], "h": [0.72, 0.84], "d": [0.02, 0.02], "hang": 1.15, "plain": true, "item": 0.5},
	{"id": "pd_shower", "n": "shower", "k": "pd_shower", "g": ["pd_shower"], "w": [0.96, 0.96], "h": [2.10, 2.10], "d": [0.96, 0.96], "plain": true},
	# ---- booking
	{"id": "pd_bookdesk", "n": "booking counter", "k": "pd_bookdesk", "g": ["pd_bookdesk"], "w": [2.20, 2.90], "h": [1.10, 1.10], "d": [0.80, 0.80], "lb": 60, "tall": 1.40, "plain": true},
	{"id": "pd_height", "n": "height chart", "k": "hp_print", "which": ["PD_HEIGHT"], "frame": "none", "g": ["pd_height"], "w": [0.90, 0.90], "h": [1.219, 1.219], "d": [0.01, 0.01], "hang": 0.914, "plain": true},
	{"id": "pd_livescan", "n": "fingerprint machine", "k": "pd_livescan", "g": ["pd_livescan"], "w": [0.66, 0.66], "h": [1.62, 1.62], "d": [0.62, 0.62], "lb": 5, "plain": true},
	{"id": "pd_mugcam", "n": "mugshot camera", "k": "pd_mugcam", "g": ["pd_mugcam"], "w": [0.52, 0.52], "h": [1.62, 1.62], "d": [0.52, 0.52], "plain": true},
	{"id": "pd_cuffbench", "n": "bench with handcuffs", "k": "pd_cuffbench", "g": ["pd_cuffbench"], "w": [1.40, 2.20], "h": [0.46, 0.46], "d": [0.42, 0.42], "tall": 0.90, "plain": true},
	{"id": "pd_breath", "n": "breath test machine", "k": "pd_breath", "g": ["pd_breath"], "w": [0.62, 0.62], "h": [1.18, 1.18], "d": [0.50, 0.50], "lb": 10, "plain": true},
	{"id": "pd_restraint", "n": "restraint chair", "k": "pd_restraint", "g": ["pd_restraint"], "w": [0.78, 0.78], "h": [1.32, 1.32], "d": [1.00, 1.00], "plain": true},
	{"id": "pd_boxes16", "n": "property lockers", "k": "pd_lockers", "grid": [4, 5], "g": ["pd_proplockers"], "w": [1.20, 1.30], "h": [1.85, 1.85], "d": [0.45, 0.45], "lb": 90, "plain": true},
	{"id": "pd_bagrail", "n": "prisoners' property bags", "k": "pd_bagrail", "g": ["pd_bagrail"], "w": [1.50, 1.80], "h": [1.90, 1.90], "d": [0.56, 0.56], "lb": 90, "plain": true},
	{"id": "pd_suits", "n": "shelf of jail uniforms", "k": "pd_printshelf", "which": ["PD_SUITS"], "g": ["pd_suits"], "w": [1.10, 1.30], "h": [1.90, 1.90], "d": [0.48, 0.48], "lb": 90, "plain": true},
	# ---- questions
	{"id": "pd_inttable", "n": "interview table", "k": "pd_inttable", "g": ["pd_inttable"], "w": [1.20, 1.40], "h": [0.74, 0.74], "d": [0.74, 0.76], "plain": true, "bump": false},
	{"id": "pd_chair", "n": "steel chair", "k": "pd_chair", "g": ["pd_chair"], "w": [0.46, 0.46], "h": [0.82, 0.82], "d": [0.50, 0.50], "plain": true, "bump": false, "item": 16},
	{"id": "pd_oneway", "n": "one-way mirror", "k": "pd_oneway", "g": ["pd_oneway"], "w": [1.30, 1.80], "h": [0.90, 0.95], "d": [0.05, 0.05], "hang": 1.02, "plain": true},
	{"id": "pd_camera", "n": "camera", "k": "pd_camera", "g": ["pd_camera"], "w": [0.18, 0.18], "h": [0.20, 0.20], "d": [0.24, 0.24], "hang": 2.18, "plain": true, "item": 3},
	{"id": "pd_rights", "n": "your rights", "k": "hp_print", "which": ["PD_RIGHTS"], "g": ["pd_rights"], "w": [0.60, 0.70], "h": [0.68, 0.78], "d": [0.02, 0.02], "hang": 1.18, "plain": true, "item": 0.5},
	# ---- weapons and gear
	{"id": "pd_rifles", "n": "weapon rack", "k": "pd_rifles", "g": ["pd_rifles"], "w": [1.10, 1.50], "h": [1.95, 1.95], "d": [0.44, 0.44], "lb": 160, "plain": true},
	{"id": "pd_ammo", "n": "ammunition shelves", "k": "pd_ammoshelf", "g": ["pd_ammo"], "w": [0.95, 1.10], "h": [1.90, 1.90], "d": [0.44, 0.44], "lb": 260, "plain": true},
	{"id": "pd_riot", "n": "riot gear", "k": "pd_riot", "g": ["pd_riot"], "w": [1.50, 1.70], "h": [1.95, 1.95], "d": [0.52, 0.52], "lb": 90, "plain": true},
	{"id": "pd_vests", "n": "rack of vests", "k": "pd_vests", "g": ["pd_vests"], "w": [1.20, 1.50], "h": [1.70, 1.70], "d": [0.52, 0.52], "lb": 110, "plain": true},
	{"id": "pd_radios", "n": "radio chargers", "k": "pd_radios", "g": ["pd_radios"], "w": [0.80, 1.00], "h": [0.56, 0.56], "d": [0.26, 0.26], "hang": 1.12, "lb": 20, "plain": true},
	{"id": "pd_gunbox", "n": "gun lockers", "k": "pd_lockers", "grid": [4, 3], "g": ["pd_gunbox"], "w": [0.84, 0.96], "h": [0.62, 0.62], "d": [0.26, 0.26], "hang": 1.05, "lb": 25, "plain": true},
	{"id": "pd_gearlocker", "n": "firefighters' lockers", "k": "pd_gearlocker", "g": ["pd_gearlocker"], "w": [1.80, 2.40], "h": [2.00, 2.00], "d": [0.55, 0.55], "lb": 150, "plain": true},
	# ---- evidence
	{"id": "pd_evidence", "n": "evidence shelves", "k": "pd_evshelf", "g": ["pd_evidence"], "w": [1.20, 1.60], "h": [2.05, 2.05], "d": [0.52, 0.56], "lb": 240, "plain": true},
	{"id": "pd_bags", "n": "evidence bags", "k": "pd_printshelf", "which": ["PD_BAGS"], "g": ["pd_bags"], "w": [0.95, 1.20], "h": [1.90, 1.90], "d": [0.38, 0.38], "lb": 70, "plain": true},
	{"id": "pd_evlockers", "n": "evidence lockers", "k": "pd_lockers", "grid": [3, 4], "g": ["pd_evlockers"], "w": [1.20, 1.40], "h": [1.90, 1.90], "d": [0.60, 0.60], "lb": 120, "plain": true},
	{"id": "pd_watertank", "n": "bullet recovery tank", "k": "pd_watertank", "g": ["pd_watertank"], "w": [2.60, 3.00], "h": [1.15, 1.15], "d": [0.95, 0.95], "lb": 10, "plain": true},
	# ---- desks
	{"id": "pd_front", "n": "front desk", "k": "pd_front", "g": ["pd_front"], "w": [2.00, 3.00], "h": [1.08, 1.08], "d": [0.72, 0.72], "lb": 50, "tall": 2.05, "plain": true},
	{"id": "pd_console", "n": "dispatch console", "k": "pd_console", "g": ["pd_console"], "w": [2.10, 2.40], "h": [0.76, 0.76], "d": [1.00, 1.00], "lb": 35, "tall": 1.42, "plain": true},
	{"id": "pd_control", "n": "door control desk", "k": "pd_control", "g": ["pd_control"], "w": [2.10, 2.60], "h": [0.80, 0.80], "d": [0.95, 0.95], "lb": 25, "tall": 1.75, "plain": true},
	{"id": "pd_wallscreens", "n": "wall of screens", "k": "pd_wallscreens", "g": ["pd_wallscreens"], "w": [2.40, 3.20], "h": [0.95, 1.05], "d": [0.08, 0.08], "hang": 1.42, "plain": true},
	{"id": "pd_dais", "n": "council bench", "k": "pd_dais", "g": ["pd_dais"], "w": [3.20, 5.40], "h": [1.05, 1.05], "d": [0.80, 0.80], "lb": 20, "plain": true},
	{"id": "pd_keyboard", "n": "key board", "k": "hp_print", "which": ["PD_KEYS"], "g": ["pd_keyboard"], "w": [0.95, 1.10], "h": [0.90, 0.95], "d": [0.06, 0.06], "hang": 1.02, "lb": 8, "plain": true},
	# ---- on the walls
	{"id": "pd_emblem", "n": "emblem", "k": "pd_emblem", "g": ["pd_emblem"], "w": [0.80, 1.00], "h": [0.80, 1.00], "d": [0.05, 0.05], "hang": 1.32, "plain": true, "item": 12},
	{"id": "pd_wanted", "n": "wanted posters", "k": "hp_print", "which": ["PD_WANTED"], "frame": "wood", "g": ["pd_wanted"], "w": [1.10, 1.30], "h": [0.90, 1.05], "d": [0.03, 0.03], "hang": 1.02, "plain": true, "item": 1},
	{"id": "pd_case", "n": "case board", "k": "hp_print", "which": ["PD_CASE"], "g": ["pd_case"], "w": [1.40, 1.70], "h": [1.05, 1.15], "d": [0.03, 0.03], "hang": 0.95, "plain": true},
	{"id": "pd_roster", "n": "shift roster", "k": "hp_print", "which": ["PD_ROSTER"], "g": ["pd_roster"], "w": [1.10, 1.30], "h": [0.95, 1.05], "d": [0.03, 0.03], "hang": 1.00, "plain": true, "item": 6},
	{"id": "pd_signs", "n": "signs", "k": "hp_print", "which": ["PD_SIGNS"], "frame": "none", "g": ["pd_signs"], "w": [0.72, 0.80], "h": [0.72, 0.80], "d": [0.01, 0.01], "hang": 1.22, "plain": true, "item": 1},
	{"id": "pd_visithours", "n": "visiting hours", "k": "hp_print", "which": ["PD_VISIT"], "g": ["pd_visithours"], "w": [0.66, 0.76], "h": [0.72, 0.82], "d": [0.02, 0.02], "hang": 1.15, "plain": true, "item": 1},
	{"id": "pd_target", "n": "target", "k": "hp_print", "which": ["PD_TARGET"], "frame": "none", "g": ["pd_target"], "w": [0.60, 0.60], "h": [0.90, 0.90], "d": [0.01, 0.01], "hang": 0.85, "plain": true, "item": 0.3},
	{"id": "pd_shadowboard", "n": "tool board", "k": "hp_print", "which": ["PD_SHADOWS"], "g": ["pd_shadowboard"], "w": [1.20, 1.40], "h": [1.00, 1.10], "d": [0.04, 0.04], "hang": 1.02, "lb": 25, "plain": true},
	{"id": "pd_flag", "n": "flag", "k": "pd_flag", "which": ["PD_FLAG"], "g": ["pd_flag"], "w": [0.72, 0.72], "h": [2.20, 2.20], "d": [0.40, 0.40], "plain": true, "item": 14},
	{"id": "pd_flagmi", "n": "flag of Michigan", "k": "pd_flag", "which": ["PD_MICHIGAN"], "g": ["pd_flagmi"], "w": [0.72, 0.72], "h": [2.20, 2.20], "d": [0.40, 0.40], "plain": true, "item": 14},
	{"id": "pd_history", "n": "display case", "k": "pd_history", "g": ["pd_history"], "w": [1.30, 1.60], "h": [1.90, 1.90], "d": [0.42, 0.42], "lb": 40, "plain": true},
	# ---- learning and lifting
	{"id": "pd_sim", "n": "training simulator", "k": "pd_simscreen", "g": ["pd_sim"], "w": [2.60, 3.40], "h": [1.95, 1.95], "d": [0.06, 0.06], "hang": 0.40, "plain": true},
	{"id": "pd_mats", "n": "wrestling mats", "k": "pd_mats", "g": ["pd_mats"], "w": [2.40, 3.60], "h": [0.05, 0.05], "d": [2.40, 3.60], "plain": true, "bump": false, "shade": false},
	{"id": "pd_dummy", "n": "training dummy", "k": "pd_dummy", "g": ["pd_dummy"], "w": [0.60, 0.60], "h": [1.76, 1.76], "d": [0.60, 0.60], "round": true, "plain": true},
	{"id": "pd_powerrack", "n": "squat rack", "k": "pd_powerrack", "g": ["pd_powerrack"], "w": [2.10, 2.10], "h": [2.10, 2.10], "d": [1.30, 1.30], "plain": true},
	{"id": "pd_dumbbells", "n": "rack of dumbbells", "k": "pd_dumbbells", "g": ["pd_dumbbells"], "w": [1.60, 2.20], "h": [0.95, 0.95], "d": [0.52, 0.52], "plain": true},
	{"id": "pd_hoop", "n": "basketball hoop", "k": "pd_hoop", "g": ["pd_hoop"], "w": [1.83, 1.83], "h": [1.22, 1.22], "d": [1.10, 1.10], "hang": 2.76, "plain": true},
	{"id": "pd_bleachers", "n": "bleachers", "k": "pd_bleachers", "g": ["pd_bleachers"], "w": [3.60, 5.40], "h": [1.30, 1.30], "d": [1.90, 1.90], "plain": true, "bump": false},
	# ---- visitors
	{"id": "pd_visitbooth", "n": "visiting booth", "k": "pd_visitbooth", "g": ["pd_visitbooth"], "w": [0.96, 0.96], "h": [2.00, 2.00], "d": [1.00, 1.00], "plain": true, "bump": false},
	{"id": "pd_detector", "n": "metal detector", "k": "pd_detector", "g": ["pd_detector"], "w": [0.98, 0.98], "h": [2.22, 2.22], "d": [0.50, 0.50], "plain": true, "bump": false, "shade": false},
	{"id": "pd_belt", "n": "bag scanner", "k": "pd_belt", "g": ["pd_belt"], "w": [2.40, 2.70], "h": [1.32, 1.32], "d": [0.86, 0.86], "lb": 40, "plain": true},
	# ---- work
	{"id": "pd_press", "n": "license plate press", "k": "pd_press", "g": ["pd_press"], "w": [1.50, 1.60], "h": [2.05, 2.05], "d": [1.25, 1.25], "lb": 15, "plain": true},
	{"id": "pd_plates", "n": "stacks of license plates", "k": "pd_plates", "g": ["pd_plates"], "w": [1.10, 1.20], "h": [0.80, 1.00], "d": [0.80, 0.80], "lb": 60, "plain": true},
	{"id": "pd_sewing", "n": "sewing station", "k": "pd_sewing", "g": ["pd_sewing"], "w": [1.20, 1.20], "h": [0.76, 0.76], "d": [0.62, 0.62], "lb": 10, "tall": 1.20, "plain": true},
	{"id": "pd_foldtable", "n": "folding table with laundry", "k": "pd_foldtable", "g": ["pd_foldtable"], "w": [1.80, 2.40], "h": [0.90, 0.90], "d": [0.80, 0.90], "lb": 50, "tall": 1.20, "round": true, "plain": true},
	{"id": "pd_dentchair", "n": "dentist's chair", "k": "pd_dentchair", "g": ["pd_dentchair"], "w": [1.10, 1.10], "h": [1.40, 1.40], "d": [1.80, 1.80], "lb": 6, "round": true, "plain": true},
	{"id": "pd_barricades", "n": "road barricades", "k": "pd_barricades", "g": ["pd_barricades"], "w": [1.30, 1.40], "h": [1.05, 1.05], "d": [0.60, 0.70], "plain": true},
	{"id": "pd_kennel", "n": "police dog's kennel", "k": "pd_kennel", "g": ["pd_kennel"], "w": [1.20, 1.30], "h": [1.30, 1.30], "d": [1.50, 1.60], "lb": 25, "plain": true},
]
