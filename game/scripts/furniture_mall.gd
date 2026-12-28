class_name FurnitureMall
extends RefCounted
## What stands only in malls: the carousel and the fountains, kiosks and the food court in the concourses, and the
## fixtures of stores the other shops don't have. The keys are explained in FurnitureCatalog. Built by MallMaker,
## set out by MallFurnish.

const DESIGNS := [
	# ---- the concourses
	{"id": "ml_carousel", "n": "carousel", "k": "ml_carousel", "g": ["mall"], "w": [8.8, 8.8], "h": [3.9, 3.9], "d": [8.8, 8.8], "plain": true, "bump": false},
	{"id": "ml_fountain", "n": "fountain full of pennies", "k": "ml_fountain", "g": ["mall"], "w": [6.0, 6.0], "h": [2.2, 2.2], "d": [6.0, 6.0], "lb": 40, "tall": 0.6, "round": true, "plain": true, "bump": false},
	{"id": "ml_fountain_s", "n": "small fountain", "k": "ml_fountain", "g": ["mall"], "w": [3.2, 3.2], "h": [1.7, 1.7], "d": [3.2, 3.2], "lb": 20, "tall": 0.6, "round": true, "plain": true, "bump": false},
	{"id": "ml_santa", "n": "Santa's workshop", "k": "ml_santa", "g": ["mall"], "w": [5.6, 5.6], "h": [3.4, 3.4], "d": [4.6, 4.6], "lb": 60, "plain": true, "bump": false},
	{"id": "ml_tree", "n": "Christmas tree", "k": "ml_tree", "g": ["mall"], "w": [1.5, 1.8], "h": [2.4, 2.9], "d": [1.5, 1.8], "plain": true},
	{"id": "ml_planter", "n": "planter", "k": "ml_planter", "g": ["mall"], "w": [1.80, 1.80], "h": [0.55, 0.55], "d": [0.80, 0.80], "plain": true},
	{"id": "ml_planter_big", "n": "big planter with seats", "k": "ml_planter_big", "g": ["mall"], "w": [3.0, 3.0], "h": [0.50, 0.50], "d": [3.0, 3.0], "plain": true},
	{"id": "ml_bench", "n": "mall bench", "k": "ml_bench", "g": ["mall"], "w": [1.80, 1.80], "h": [0.48, 0.48], "d": [1.20, 1.20], "plain": true},
	{"id": "ml_directory", "n": "mall directory", "k": "ml_directory", "g": ["mall"], "w": [1.20, 1.20], "h": [2.10, 2.10], "d": [0.45, 0.45], "plain": true},
	{"id": "ml_kiosk", "n": "kiosk", "k": "ml_kiosk", "g": ["mall"], "w": [3.40, 3.40], "h": [2.60, 2.60], "d": [2.20, 2.20], "lb": 160, "round": true, "plain": true},
	{"id": "ml_ride", "n": "coin ride", "k": "ml_ride", "g": ["mall"], "w": [1.50, 1.60], "h": [1.35, 1.45], "d": [0.90, 0.95], "lb": 5, "plain": true},
	{"id": "ml_massage", "n": "massage chair", "k": "ml_massage", "g": ["mall"], "w": [0.95, 0.95], "h": [1.20, 1.20], "d": [1.30, 1.30], "lb": 4, "plain": true},
	{"id": "ml_trash", "n": "mall trash can", "k": "ml_trash", "g": ["mall"], "w": [0.62, 0.68], "h": [1.10, 1.15], "d": [0.48, 0.50], "lb": 45, "plain": true},
	{"id": "ml_payphone", "n": "pay phone", "k": "ml_payphone", "g": ["mall"], "w": [0.75, 0.75], "h": [1.70, 1.70], "d": [0.42, 0.42], "lb": 3, "plain": true},
	{"id": "ml_table", "n": "food court table", "k": "ml_table", "g": ["mall"], "w": [0.85, 0.85], "h": [0.74, 0.74], "d": [0.85, 0.85], "plain": true},
	{"id": "ml_chair", "n": "food court chair", "k": "ml_chair", "g": ["mall"], "w": [0.45, 0.45], "h": [0.84, 0.84], "d": [0.48, 0.48], "plain": true, "item": 10},
	# ---- food
	{"id": "ml_foodcounter", "n": "food counter", "k": "ml_foodcounter", "g": ["mall"], "w": [2.40, 2.40], "h": [1.05, 1.05], "d": [0.80, 0.80], "lb": 90, "tall": 1.45, "plain": true},
	{"id": "ml_menu", "n": "menu board", "k": "ml_menu", "g": ["mall"], "w": [2.40, 2.40], "h": [0.80, 0.80], "d": [0.10, 0.10], "hang": 2.15, "plain": true},
	{"id": "ml_concession", "n": "popcorn counter", "k": "ml_concession", "g": ["mall"], "w": [2.80, 3.20], "h": [1.08, 1.08], "d": [0.85, 0.85], "lb": 120, "tall": 1.7, "plain": true},
	# ---- stores
	{"id": "ml_cashwrap", "n": "checkout counter", "k": "ml_cashwrap", "g": ["mall"], "w": [2.00, 2.60], "h": [1.02, 1.02], "d": [0.75, 0.75], "lb": 60, "tall": 1.40, "plain": true},
	{"id": "ml_wallrack", "n": "wall of clothes", "k": "ml_wallrack", "g": ["mall"], "w": [2.40, 2.40], "h": [2.40, 2.40], "d": [0.42, 0.42], "lb": 110, "plain": true},
	{"id": "ml_shoewall", "n": "wall of shoes", "k": "ml_shoewall", "g": ["mall"], "w": [2.40, 2.40], "h": [2.30, 2.30], "d": [0.34, 0.34], "lb": 60, "plain": true},
	{"id": "ml_hatwall", "n": "wall of hats", "k": "ml_hatwall", "g": ["mall"], "w": [2.40, 2.40], "h": [2.30, 2.30], "d": [0.30, 0.30], "lb": 25, "plain": true},
	{"id": "ml_shelfwall", "n": "store shelves", "k": "ml_shelfwall", "g": ["mall"], "w": [2.40, 2.40], "h": [2.20, 2.20], "d": [0.40, 0.40], "lb": 140, "plain": true},
	{"id": "ml_gondola", "n": "store shelf", "k": "ml_gondola", "g": ["mall"], "w": [2.40, 2.40], "h": [1.40, 1.40], "d": [0.90, 0.90], "lb": 160, "round": true, "plain": true},
	{"id": "ml_tiers", "n": "display table", "k": "ml_tiers", "g": ["mall"], "w": [1.40, 1.60], "h": [1.15, 1.25], "d": [1.40, 1.60], "lb": 70, "round": true, "plain": true},
	{"id": "ml_case", "n": "jewelry case", "k": "ml_case", "g": ["mall"], "w": [1.80, 1.80], "h": [1.00, 1.00], "d": [0.60, 0.60], "lb": 25, "plain": true},
	{"id": "ml_plinth", "n": "display stand", "k": "ml_plinth", "g": ["mall"], "w": [0.45, 0.55], "h": [1.10, 1.30], "d": [0.45, 0.55], "lb": 8, "round": true, "plain": true},
	{"id": "ml_demo", "n": "demo table", "k": "ml_demo", "g": ["mall"], "w": [2.40, 2.60], "h": [0.92, 0.92], "d": [1.10, 1.20], "lb": 25, "tall": 1.20, "round": true, "plain": true},
	{"id": "ml_optical", "n": "wall of glasses", "k": "ml_optical", "g": ["mall"], "w": [2.00, 2.40], "h": [2.10, 2.10], "d": [0.16, 0.16], "lb": 15, "plain": true},
	{"id": "ml_salonchair", "n": "styling station", "k": "ml_salonchair", "g": ["mall", "ml_salonchair"], "w": [1.20, 1.30], "h": [2.00, 2.00], "d": [1.55, 1.55], "lb": 30, "plain": true, "bump": false},
	{"id": "ml_nailtable", "n": "nail table", "k": "ml_nailtable", "g": ["mall"], "w": [1.10, 1.10], "h": [0.76, 0.76], "d": [1.50, 1.50], "lb": 12, "tall": 1.10, "round": true, "plain": true, "bump": false},
	{"id": "ml_guitars", "n": "wall of guitars", "k": "ml_guitars", "g": ["mall"], "w": [2.40, 2.40], "h": [2.35, 2.35], "d": [0.22, 0.22], "lb": 60, "plain": true},
	{"id": "ml_drums", "n": "drum kit", "k": "ml_drums", "g": ["mall"], "w": [1.70, 1.70], "h": [1.25, 1.25], "d": [1.40, 1.40], "lb": 20, "round": true, "plain": true},
	{"id": "ml_bears", "n": "bin of bears", "k": "ml_bears", "g": ["mall"], "w": [1.60, 1.80], "h": [1.50, 1.50], "d": [0.60, 0.60], "lb": 25, "plain": true},
	{"id": "ml_perfume", "n": "perfume counter", "k": "ml_perfume", "g": ["mall"], "w": [2.00, 2.00], "h": [1.02, 1.02], "d": [0.70, 0.70], "lb": 35, "tall": 1.45, "round": true, "plain": true},
	{"id": "ml_seats", "n": "row of cinema seats", "k": "ml_seats", "g": ["mall"], "w": [2.40, 2.40], "h": [1.05, 1.05], "d": [0.75, 0.75], "lb": 12, "plain": true},
	{"id": "ml_screen", "n": "cinema screen", "k": "ml_screen", "g": ["mall"], "w": [4.0, 12.0], "h": [3.2, 3.2], "d": [0.30, 0.30], "plain": true},
	{"id": "ml_wall", "n": "wall", "k": "ml_wall", "g": ["mall"], "w": [0.5, 24.0], "h": [3.0, 5.0], "d": [0.14, 0.14], "plain": true, "shade": false, "solid_h": 4.0},
	{"id": "ml_lanes", "n": "bowling lanes", "k": "ml_lanes", "g": ["mall"], "w": [3.40, 3.40], "h": [0.12, 0.12], "d": [16.0, 16.0], "plain": true, "shade": false},
	{"id": "ml_crane", "n": "claw machine", "k": "mf_claw", "g": ["mall"], "w": [0.80, 0.90], "h": [1.85, 1.95], "d": [0.80, 0.85], "lb": 15, "plain": true},
	# ---- the basement
	{"id": "ml_decor", "n": "holiday decorations", "k": "ml_decor", "g": ["mall"], "w": [2.00, 2.40], "h": [1.90, 1.90], "d": [0.70, 0.80], "lb": 60, "plain": true},
	{"id": "ml_dummies", "n": "bare mannequins", "k": "ml_dummies", "g": ["mall"], "w": [1.60, 1.90], "h": [1.80, 1.85], "d": [0.70, 0.75], "lb": 10, "plain": true},
	{"id": "ml_cage", "n": "tenant storage cage", "k": "ml_cage", "g": ["mall"], "w": [2.20, 2.40], "h": [2.20, 2.20], "d": [1.40, 1.50], "lb": 200, "plain": true},
	{"id": "ml_compactor", "n": "trash compactor", "k": "ml_compactor", "g": ["mall"], "w": [3.00, 3.20], "h": [1.90, 2.00], "d": [1.60, 1.70], "lb": 200, "plain": true},
	{"id": "ml_switchgear", "n": "switchgear", "k": "ml_switchgear", "g": ["mall"], "w": [2.40, 2.40], "h": [2.10, 2.10], "d": [0.60, 0.60], "lb": 5, "plain": true},
	{"id": "ml_monitors", "n": "security monitors", "k": "ml_monitors", "g": ["mall"], "w": [2.40, 2.40], "h": [2.00, 2.00], "d": [0.90, 0.90], "lb": 40, "plain": true},
]
