class_name FurnitureTaco
extends RefCounted
## What stands in a Taco Shell and nowhere else: the designs of FurnitureCatalog (which explains the
## keys), built by TacoMaker, set out by TacoFurnish. Everything else in there is McFatface's, in
## Taco Shell's colors.

const DESIGNS := [
	# ---- the counter
	{"id": "ts_counter", "n": "front counter", "k": "ts_counter", "g": ["ts_counter"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "till": true, "tall": 1.42, "lb": 85, "plain": true},
	{"id": "ts_counter_pick", "n": "taped pickup counter", "k": "ts_counter", "g": ["ts_pickup"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "tall": 1.20, "lb": 90, "plain": true},
	{"id": "ts_counter_tacos", "n": "taco display counter", "k": "ts_counter", "g": ["ts_pickup"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "top": "tacos", "tall": 1.45, "parts": ["cupboard", "taco display"], "share": 0.8, "lb": 95, "plain": true},
	{"id": "ts_counter_packets", "n": "sauce packet counter", "k": "ts_counter", "g": ["ts_pickup"], "w": [1.05, 1.20], "h": [1.04, 1.04], "d": [0.62, 0.62], "top": "packets", "tall": 1.22, "parts": ["cupboard", "sauce packets"], "share": 0.8, "lb": 100, "plain": true, "rare": 0.7},
	{"id": "ts_meatgun", "n": "meat gun", "k": "ts_meatgun", "g": ["ts_backbar", "ts_hot"], "w": [0.76, 0.90], "h": [1.55, 1.68], "d": [0.50, 0.50], "lb": 90, "plain": true},
	{"id": "ts_beanvat", "n": "bean vat", "k": "ts_beanvat", "g": ["ts_backbar", "ts_hot"], "w": [0.95, 1.25], "h": [0.92, 0.92], "d": [0.50, 0.50], "tall": 1.30, "lb": 85, "plain": true},
	{"id": "ts_shellwarmer", "n": "shell warmer", "k": "ts_warmer", "g": ["ts_backbar", "ts_hot"], "w": [0.78, 0.92], "h": [1.62, 1.74], "d": [0.50, 0.50], "parts": ["warmer", "cupboard"], "share": 0.6, "lb": 70, "plain": true},
	{"id": "ts_tacowarmer", "n": "taco warmer", "k": "ts_warmer", "g": ["ts_backbar", "ts_hot"], "w": [0.78, 0.92], "h": [1.62, 1.74], "d": [0.50, 0.50], "parts": ["warmer", "cupboard"], "share": 0.6, "lb": 80, "plain": true},
	{"id": "ts_cheese", "n": "cheez pumps", "k": "ts_cheese", "g": ["ts_backbar"], "w": [0.76, 0.90], "h": [0.90, 0.90], "d": [0.50, 0.50], "tall": 1.42, "lb": 70, "plain": true},
	# ---- for customers
	{"id": "ts_saucebar", "n": "sauce bar", "k": "ts_saucebar", "g": ["ts_saucebar"], "w": [1.30, 1.65], "h": [0.90, 0.90], "d": [0.48, 0.54], "tall": 1.40, "lb": 120, "plain": true},
	{"id": "ts_bin", "n": "overflowing trash can", "k": "ts_bin", "g": ["ts_bin"], "w": [0.60, 0.66], "h": [1.40, 1.48], "d": [0.56, 0.60], "tall": 1.62, "lb": 55, "plain": true},
	{"id": "ts_bin_double", "n": "double overflowing trash can", "k": "ts_bin", "doors": 2, "g": ["ts_bin"], "w": [1.16, 1.26], "h": [1.40, 1.48], "d": [0.56, 0.60], "tall": 1.62, "parts": ["left trash can", "right trash can"], "type": "side", "lb": 105, "plain": true, "rare": 0.6},
	{"id": "ts_booth_vinyl", "n": "duct-taped booth", "k": "ts_booth", "type": "vinyl", "g": ["ts_booth"], "w": [1.80, 1.90], "h": [1.04, 1.14], "d": [1.10, 1.22], "solid_h": 0.9, "plain": true},
	{"id": "ts_booth_pallet", "n": "pallet booth", "k": "ts_booth", "type": "pallet", "g": ["ts_booth"], "w": [1.80, 1.90], "h": [0.96, 1.06], "d": [1.10, 1.20], "solid_h": 0.9, "plain": true},
	{"id": "ts_booth_tile", "n": "tiled booth", "k": "ts_booth", "type": "tile", "g": ["ts_booth"], "w": [1.80, 1.90], "h": [1.00, 1.10], "d": [1.10, 1.22], "solid_h": 0.9, "plain": true},
	{"id": "ts_table_wobbly", "n": "wobbly table", "k": "ts_table", "type": "square", "g": ["ts_table"], "w": [0.76, 1.10], "h": [0.74, 0.74], "d": [0.70, 0.80], "plain": true},
	{"id": "ts_table_spool", "n": "cable spool table", "k": "ts_table", "type": "spool", "g": ["ts_table"], "w": [0.80, 0.92], "h": [0.72, 0.74], "d": [0.80, 0.92], "plain": true},
	{"id": "ts_table_drum", "n": "sauce drum table", "k": "ts_table", "type": "drum", "g": ["ts_table"], "w": [0.76, 0.88], "h": [0.74, 0.74], "d": [0.76, 0.88], "plain": true},
	{"id": "ts_table_door", "n": "restroom door table", "k": "ts_table", "type": "door", "g": ["ts_table"], "w": [1.50, 1.70], "h": [0.74, 0.74], "d": [0.72, 0.78], "plain": true, "rare": 0.6},
	{"id": "ts_chair_fold", "n": "folding chair", "k": "ts_chair", "type": "fold", "g": ["ts_chair"], "w": [0.42, 0.45], "h": [0.80, 0.86], "d": [0.44, 0.48], "bump": false, "plain": true, "item": 8},
	{"id": "ts_chair_patio", "n": "patio chair", "k": "ts_chair", "type": "patio", "g": ["ts_chair"], "w": [0.48, 0.52], "h": [0.80, 0.86], "d": [0.48, 0.52], "bump": false, "plain": true, "item": 6},
	{"id": "ts_chair_crate", "n": "crate to sit on", "k": "ts_chair", "type": "crate", "g": ["ts_chair"], "w": [0.36, 0.40], "h": [0.44, 0.47], "d": [0.36, 0.40], "bump": false, "plain": true, "item": 4},
	{"id": "ts_leak", "n": "leak bucket", "k": "ts_leak", "g": ["ts_leak"], "w": [0.62, 0.80], "h": [0.36, 0.36], "d": [0.56, 0.70], "plain": true},
	{"id": "ts_statue", "n": "mascot statue", "k": "ts_statue", "g": ["ts_look"], "w": [1.44, 1.52], "h": [1.95, 2.08], "d": [0.90, 0.96], "plain": true},
	{"id": "ts_ride", "n": "broken taco ride", "k": "ts_ride", "g": ["ts_look", "ts_fun"], "w": [1.25, 1.40], "h": [1.42, 1.50], "d": [0.70, 0.78], "lb": 15, "plain": true},
	{"id": "ts_vending", "n": "taco vending machine", "k": "ts_vending", "g": ["ts_fun"], "w": [0.84, 0.94], "h": [1.78, 1.86], "d": [0.66, 0.74], "lb": 95, "plain": true},
	{"id": "ts_packetpile", "n": "heap of sauce packets", "k": "ts_packetpile", "g": ["ts_heap"], "w": [0.80, 1.10], "h": [0.38, 0.52], "d": [0.66, 0.86], "lb": 60, "plain": true},
	{"id": "ts_fan", "n": "floor fan", "k": "ts_fan", "g": ["ts_fan"], "w": [0.52, 0.60], "h": [1.25, 1.42], "d": [0.42, 0.46], "plain": true, "item": 16},
	{"id": "ts_grade", "n": "health inspection", "k": "ts_grade", "g": ["ts_grade"], "w": [0.56, 0.64], "h": [0.56, 0.64], "d": [0.03, 0.03], "hang": 1.35, "plain": true, "item": 1},
	{"id": "ts_note_broken", "n": "out of order note", "k": "ts_note", "which": 0, "g": ["ts_note"], "w": [0.34, 0.40], "h": [0.34, 0.40], "d": [0.01, 0.01], "hang": 1.40, "plain": true, "item": 0.1},
	{"id": "ts_note_cash", "n": "cash only note", "k": "ts_note", "which": 1, "g": ["ts_note"], "w": [0.34, 0.40], "h": [0.34, 0.40], "d": [0.01, 0.01], "hang": 1.45, "plain": true, "item": 0.1},
	{"id": "ts_note_lick", "n": "don't lick the counter note", "k": "ts_note", "which": 3, "g": ["ts_note"], "w": [0.34, 0.40], "h": [0.34, 0.40], "d": [0.01, 0.01], "hang": 1.38, "plain": true, "item": 0.1},
	{"id": "ts_incident", "n": "incident board", "k": "ts_note", "which": 2, "g": ["ts_incident"], "w": [0.62, 0.74], "h": [0.62, 0.74], "d": [0.02, 0.02], "hang": 1.30, "plain": true, "item": 4},
	{"id": "ts_neon", "n": "half a neon taco", "k": "ts_neon", "g": ["ts_wall"], "w": [0.95, 1.15], "h": [0.66, 0.76], "d": [0.08, 0.08], "hang": 2.50, "plain": true, "item": 10},
	{"id": "ts_trophy", "n": "mounted taco", "k": "ts_trophy", "g": ["ts_wall"], "w": [0.80, 0.95], "h": [0.70, 0.80], "d": [0.30, 0.30], "hang": 2.50, "plain": true, "item": 6},
	# ---- the kitchen
	{"id": "ts_griddle", "n": "meat griddle", "k": "ts_griddle", "g": ["ts_grill"], "w": [1.10, 1.45], "h": [0.92, 0.92], "d": [0.78, 0.84], "tall": 1.15, "parts": ["warming drawers"], "share": 1.0, "lb": 45, "plain": true},
	{"id": "ts_line", "n": "taco line", "k": "ts_line", "g": ["ts_prep"], "w": [1.30, 1.75], "h": [0.90, 0.90], "d": [0.72, 0.78], "tall": 1.40, "parts": ["refrigerated drawers", "topping pans"], "share": 0.75, "lb": 150, "plain": true},
	{"id": "ts_press", "n": "tortilla press table", "k": "ts_press", "g": ["ts_prep"], "w": [1.20, 1.50], "h": [0.90, 0.90], "d": [0.68, 0.76], "tall": 1.32, "lb": 160, "plain": true},
	{"id": "ts_pails", "n": "pails of meat and beans", "k": "ts_pails", "g": ["ts_pails", "ts_cold"], "w": [0.70, 0.84], "h": [1.02, 1.14], "d": [0.36, 0.42], "lb": 190, "plain": true},
	{"id": "ts_kettle", "n": "bean kettle", "k": "ts_kettle", "g": ["ts_kettle"], "w": [0.82, 0.96], "h": [1.05, 1.15], "d": [0.74, 0.84], "tall": 1.40, "lb": 100, "plain": true},
	{"id": "ts_shellrack", "n": "shell rack", "k": "ts_shellrack", "g": ["ts_shellrack"], "w": [0.62, 0.74], "h": [1.70, 1.85], "d": [0.46, 0.54], "lb": 60, "plain": true},
	{"id": "ts_microwaves", "n": "stack of microwaves", "k": "ts_microwaves", "g": ["ts_microwaves"], "w": [0.56, 0.62], "h": [1.40, 1.52], "d": [0.42, 0.46], "lb": 40, "plain": true},
	{"id": "ts_zapper", "n": "bug zapper", "k": "ts_zapper", "g": ["ts_zapper"], "w": [0.56, 0.70], "h": [0.32, 0.38], "d": [0.14, 0.16], "hang": 1.95, "plain": true, "item": 7},
	# ---- the crew
	{"id": "ts_cot", "n": "night shift cot", "k": "ts_cot", "g": ["ts_cot"], "w": [1.80, 1.95], "h": [0.50, 0.56], "d": [0.70, 0.80], "lb": 25, "plain": true},
	{"id": "ts_lockers", "n": "dented lockers", "k": "ts_lockers", "doors": 3, "g": ["ts_lockers"], "w": [0.92, 1.05], "h": [1.80, 1.90], "d": [0.42, 0.48], "lb": 180, "plain": true},
	# ---- the stock room and the cooler
	{"id": "ts_shelf_cans", "n": "shelves of cans", "k": "ts_shelf", "goods": "cans", "g": ["ts_shelf"], "w": [1.05, 1.45], "h": [1.75, 1.90], "d": [0.46, 0.60], "lb": 420, "plain": true},
	{"id": "ts_shelf_shells", "n": "shelves of taco shells", "k": "ts_shelf", "goods": "shells", "g": ["ts_shelf"], "w": [1.05, 1.45], "h": [1.75, 1.90], "d": [0.46, 0.60], "lb": 260, "plain": true},
	{"id": "ts_shelf_packets", "n": "shelves of sauce packets", "k": "ts_shelf", "goods": "packets", "g": ["ts_shelf"], "w": [1.05, 1.45], "h": [1.75, 1.90], "d": [0.46, 0.60], "lb": 360, "plain": true},
	{"id": "ts_shelf_meat", "n": "meat shelves", "k": "ts_shelf", "goods": "meat", "g": ["ts_cold"], "w": [1.00, 1.40], "h": [1.75, 1.90], "d": [0.46, 0.60], "lb": 400, "plain": true},
	{"id": "ts_drum", "n": "sauce drum", "k": "ts_drum", "g": ["ts_drum"], "w": [0.56, 0.60], "h": [0.86, 0.90], "d": [0.56, 0.60], "lb": 380, "plain": true},
	{"id": "ts_pallet", "n": "pallet of meat", "k": "ts_pallet", "g": ["ts_pallet"], "w": [1.00, 1.20], "h": [0.95, 1.15], "d": [0.80, 1.00], "lb": 500, "plain": true},
]
