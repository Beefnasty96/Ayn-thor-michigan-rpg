class_name FurnitureClown
extends RefCounted
## What stands in a Clown Bitch and nowhere else: the designs of FurnitureCatalog (which explains the
## keys), built by ClownMaker, set out by ClownFurnish. Everything else in there is McFatface's, in
## Clown Bitch's colors.

const DESIGNS := [
	# ---- the counter
	{"id": "c_counter", "n": "front counter", "k": "cb_counter", "g": ["cb_counter"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "till": true, "tall": 1.40, "lb": 90, "plain": true},
	{"id": "c_counter_pick", "n": "pickup counter", "k": "cb_counter", "g": ["cb_pickup"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "tall": 1.20, "lb": 100, "plain": true},
	{"id": "c_counter_horns", "n": "horn display counter", "k": "cb_counter", "g": ["cb_pickup"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "top": "horns", "tall": 1.45, "parts": ["cupboard", "horn display"], "share": 0.8, "lb": 95, "plain": true, "rare": 0.6},
	{"id": "c_counter_pies", "n": "throwing pie counter", "k": "cb_counter", "g": ["cb_pickup"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "top": "pies", "tall": 1.45, "parts": ["cupboard", "pie case"], "share": 0.8, "lb": 100, "plain": true, "rare": 0.7},
	{"id": "c_frost", "n": "Frostbitch machine", "k": "cb_frost", "g": ["cb_backbar"], "w": [0.66, 0.76], "h": [1.62, 1.74], "d": [0.50, 0.50], "lb": 45, "plain": true},
	{"id": "c_chili", "n": "chili station", "k": "cb_chili", "g": ["cb_backbar", "cb_hot"], "w": [0.95, 1.20], "h": [0.92, 0.92], "d": [0.50, 0.50], "tall": 1.30, "lb": 85, "plain": true},
	{"id": "c_spud_oven", "n": "potato oven", "k": "cb_spudoven", "g": ["cb_backbar", "cb_hot"], "w": [0.72, 0.86], "h": [1.55, 1.70], "d": [0.50, 0.50], "parts": ["oven", "cupboard"], "share": 0.6, "lb": 110, "plain": true},
	# ---- for customers
	{"id": "c_saladbar", "n": "salad bar", "k": "cb_saladbar", "g": ["cb_saladbar"], "w": [1.90, 2.50], "h": [0.90, 0.90], "d": [0.90, 1.00], "tall": 1.45, "parts": ["cupboards", "salad pans"], "share": 0.7, "lb": 160, "plain": true},
	{"id": "c_bin", "n": "clown-mouth trash can", "k": "cb_bin", "g": ["cb_bin"], "w": [0.60, 0.66], "h": [1.30, 1.38], "d": [0.56, 0.60], "tall": 1.60, "lb": 50, "plain": true},
	{"id": "c_bin_double", "n": "double clown-mouth trash can", "k": "cb_bin", "doors": 2, "g": ["cb_bin"], "w": [1.16, 1.26], "h": [1.30, 1.38], "d": [0.56, 0.60], "tall": 1.60, "parts": ["left mouth", "right mouth"], "type": "side", "lb": 95, "plain": true, "rare": 0.6},
	{"id": "c_booth_wagon", "n": "circus wagon booth", "k": "cb_booth", "type": "wagon", "g": ["cb_booth"], "w": [1.80, 1.90], "h": [1.12, 1.22], "d": [1.12, 1.22], "solid_h": 0.9, "plain": true},
	{"id": "c_booth_tufted", "n": "tufted booth", "k": "cb_booth", "type": "tufted", "g": ["cb_booth"], "w": [1.80, 1.90], "h": [1.06, 1.18], "d": [1.10, 1.22], "solid_h": 0.9, "plain": true},
	{"id": "c_booth_box", "n": "popcorn box booth", "k": "cb_booth", "type": "box", "g": ["cb_booth"], "w": [1.76, 1.86], "h": [1.00, 1.10], "d": [1.10, 1.20], "solid_h": 0.9, "plain": true},
	{"id": "c_table_drum", "n": "drum table", "k": "cb_table", "type": "drum", "g": ["cb_table"], "w": [0.72, 0.86], "h": [0.74, 0.74], "d": [0.72, 0.86], "plain": true},
	{"id": "c_table_ball", "n": "seal's ball table", "k": "cb_table", "type": "ball", "g": ["cb_table"], "w": [0.78, 0.90], "h": [0.74, 0.74], "d": [0.78, 0.90], "plain": true},
	{"id": "c_table_square", "n": "square table", "k": "cb_table", "type": "square", "g": ["cb_table"], "w": [0.80, 1.20], "h": [0.74, 0.74], "d": [0.70, 0.80], "plain": true},
	{"id": "c_chair_star", "n": "star chair", "k": "cb_chair", "type": "star", "g": ["cb_chair"], "w": [0.42, 0.45], "h": [0.88, 0.94], "d": [0.46, 0.50], "bump": false, "plain": true, "item": 12},
	{"id": "c_chair_hoop", "n": "hoop chair", "k": "cb_chair", "type": "hoop", "g": ["cb_chair"], "w": [0.42, 0.45], "h": [0.86, 0.92], "d": [0.46, 0.50], "bump": false, "plain": true, "item": 12},
	{"id": "c_chair_drum", "n": "drum stool", "k": "cb_chair", "type": "drum", "g": ["cb_chair"], "w": [0.38, 0.42], "h": [0.46, 0.48], "d": [0.38, 0.42], "bump": false, "plain": true, "item": 14},
	{"id": "c_stage", "n": "circus ring with a props trunk", "k": "cb_stage", "g": ["cb_stage"], "w": [2.50, 3.10], "h": [2.35, 2.50], "d": [1.80, 2.10], "lb": 140, "plain": true},
	{"id": "c_popcorn", "n": "popcorn wagon", "k": "cb_popcorn", "g": ["cb_fun"], "w": [0.90, 1.05], "h": [1.75, 1.88], "d": [0.52, 0.60], "lb": 60, "plain": true},
	{"id": "c_gumball", "n": "gumball machines", "k": "cb_gumball", "g": ["cb_fun"], "w": [0.62, 0.84], "h": [1.20, 1.30], "d": [0.30, 0.34], "lb": 25, "plain": true},
	{"id": "c_cutout", "n": "photo board", "k": "cb_cutout", "g": ["cb_look"], "w": [1.00, 1.15], "h": [1.75, 1.90], "d": [0.36, 0.40], "plain": true},
	{"id": "c_statue", "n": "mascot statue", "k": "cb_statue", "g": ["cb_look"], "w": [0.86, 0.94], "h": [2.05, 2.15], "d": [0.78, 0.84], "plain": true},
	{"id": "c_car", "n": "tiny clown car", "k": "cb_car", "g": ["cb_fun"], "w": [1.30, 1.45], "h": [1.08, 1.18], "d": [0.72, 0.80], "lb": 70, "plain": true, "rare": 0.7},
	{"id": "c_balloons", "n": "helium and balloons", "k": "cb_balloons", "g": ["cb_fun"], "w": [0.62, 0.72], "h": [1.95, 2.15], "d": [0.58, 0.64], "lb": 20, "plain": true},
	{"id": "c_wheel", "n": "wheel of misfortune", "k": "cb_wheel", "g": ["cb_fun"], "w": [0.95, 1.05], "h": [1.75, 1.85], "d": [0.46, 0.52], "lb": 30, "plain": true, "rare": 0.7},
	{"id": "c_rope", "n": "rope posts", "k": "cb_rope", "g": ["cb_rope"], "w": [1.30, 1.70], "h": [0.98, 1.02], "d": [0.30, 0.32], "plain": true},
	{"id": "c_mirror", "n": "funhouse mirror", "k": "cb_mirror", "g": ["cb_mirror"], "w": [0.62, 0.80], "h": [1.45, 1.60], "d": [0.05, 0.05], "hang": 0.45, "plain": true, "item": 30},
	{"id": "c_mask", "n": "wall clown", "k": "cb_mask", "g": ["cb_mask"], "w": [0.90, 1.10], "h": [0.80, 0.95], "d": [0.26, 0.26], "hang": 1.60, "plain": true, "item": 12},
	# ---- the kitchen
	{"id": "c_griddle", "n": "square patty griddle", "k": "cb_griddle", "g": ["cb_grill"], "w": [1.10, 1.45], "h": [0.92, 0.92], "d": [0.78, 0.84], "tall": 1.15, "parts": ["warming drawers"], "share": 1.0, "lb": 45, "plain": true},
	{"id": "c_press", "n": "patty squaring press", "k": "cb_press", "g": ["cb_prep"], "w": [1.20, 1.50], "h": [0.90, 0.90], "d": [0.70, 0.76], "tall": 1.50, "lb": 150, "plain": true},
	{"id": "c_saladtable", "n": "salad table", "k": "cb_saladtable", "g": ["cb_prep"], "w": [1.30, 1.70], "h": [0.90, 0.90], "d": [0.72, 0.78], "tall": 1.15, "parts": ["refrigerated drawers", "salad pans"], "share": 0.75, "lb": 150, "plain": true},
	{"id": "c_kettle", "n": "chili kettle", "k": "cb_kettle", "g": ["cb_kettle"], "w": [0.76, 0.88], "h": [1.05, 1.15], "d": [0.70, 0.78], "tall": 1.40, "lb": 90, "plain": true},
	{"id": "c_spuds", "n": "potato bin", "k": "cb_spuds", "g": ["cb_spuds"], "w": [0.80, 1.05], "h": [0.80, 0.90], "d": [0.52, 0.60], "lb": 220, "plain": true},
	# ---- the dressing room
	{"id": "c_vanity", "n": "makeup table", "k": "cb_vanity", "g": ["cb_vanity"], "w": [1.05, 1.35], "h": [0.76, 0.76], "d": [0.48, 0.54], "tall": 1.72, "lb": 45, "plain": true},
	{"id": "c_costumes", "n": "costume rail", "k": "cb_costumes", "g": ["cb_costumes"], "w": [1.10, 1.50], "h": [1.62, 1.72], "d": [0.50, 0.56], "lb": 90, "plain": true},
	{"id": "c_wigs", "n": "wig shelves", "k": "cb_wigs", "g": ["cb_wigs"], "w": [0.90, 1.20], "h": [1.65, 1.80], "d": [0.34, 0.40], "lb": 60, "plain": true},
	{"id": "c_shoes", "n": "big shoe rack", "k": "cb_shoes", "g": ["cb_shoes"], "w": [0.90, 1.10], "h": [1.05, 1.25], "d": [0.46, 0.50], "lb": 60, "plain": true},
	{"id": "c_lockers", "n": "striped lockers", "k": "cb_lockers", "doors": 3, "g": ["cb_lockers"], "w": [0.92, 1.05], "h": [1.80, 1.90], "d": [0.42, 0.48], "lb": 180, "plain": true},
	{"id": "c_trunk", "n": "props trunk", "k": "cb_trunk", "g": ["cb_props"], "w": [0.95, 1.15], "h": [0.62, 0.72], "d": [0.54, 0.62], "lb": 140, "plain": true},
	{"id": "c_cannon", "n": "confetti cannon", "k": "cb_cannon", "g": ["cb_props"], "w": [1.30, 1.50], "h": [1.10, 1.22], "d": [0.72, 0.80], "lb": 40, "plain": true, "rare": 0.7},
	{"id": "c_unicycles", "n": "unicycles", "k": "cb_unicycles", "g": ["cb_props"], "w": [0.90, 1.10], "h": [1.00, 1.10], "d": [0.46, 0.52], "plain": true, "rare": 0.6},
	# ---- the stock room and the cooler
	{"id": "c_shelf_cream", "n": "whipped cream shelves", "k": "cb_shelf", "goods": "cream", "g": ["cb_coolshelf"], "w": [1.00, 1.40], "h": [1.75, 1.90], "d": [0.46, 0.60], "lb": 380, "plain": true},
	{"id": "c_shelf_pies", "n": "pie shelves", "k": "cb_shelf", "goods": "pies", "g": ["cb_coolshelf"], "w": [1.00, 1.40], "h": [1.75, 1.90], "d": [0.46, 0.60], "lb": 340, "plain": true},
	{"id": "c_shelf_party", "n": "party supply shelves", "k": "cb_shelf", "goods": "party", "g": ["cb_shelf"], "w": [1.10, 1.50], "h": [1.80, 1.95], "d": [0.46, 0.60], "lb": 360, "plain": true},
	{"id": "c_noses", "n": "barrel of noses", "k": "cb_noses", "g": ["cb_noses"], "w": [0.56, 0.62], "h": [0.86, 0.92], "d": [0.56, 0.62], "lb": 40, "plain": true},
]
