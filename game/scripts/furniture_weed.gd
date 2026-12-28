class_name FurnitureWeed
extends RefCounted
## What stands in a 420 Blaze It or a Pothead Express: the designs of FurnitureCatalog (which explains
## the keys) for the sales floor, the lounge, the packing room, the vault and the grow rooms. Built by
## WeedMaker in the colours of the shop. Restrooms have McFatface's furniture, the crew's room and the
## office that of FurnitureOffice.

const DESIGNS := [
	# ---- the counter
	{"id": "wd_till", "n": "checkout counter", "k": "wd_counter", "g": ["wd_till"], "w": [1.05, 1.25], "h": [1.02, 1.02], "d": [0.62, 0.62], "till": true, "tall": 1.38, "lb": 90, "plain": true},
	{"id": "wd_case_jars", "n": "flower case", "k": "wd_counter", "goods": "jars", "g": ["wd_case"], "w": [1.05, 1.25], "h": [1.02, 1.02], "d": [0.62, 0.62], "tall": 1.16, "parts": ["display", "cupboard"], "lb": 100, "plain": true},
	{"id": "wd_case_edibles", "n": "edibles case", "k": "wd_counter", "goods": "edibles", "g": ["wd_case"], "w": [1.05, 1.25], "h": [1.02, 1.02], "d": [0.62, 0.62], "tall": 1.16, "parts": ["display", "cupboard"], "lb": 100, "plain": true, "rare": 0.7},
	{"id": "wd_case_wax", "n": "dab case", "k": "wd_counter", "goods": "wax", "g": ["wd_case"], "w": [1.05, 1.25], "h": [1.02, 1.02], "d": [0.62, 0.62], "tall": 1.16, "parts": ["display", "cupboard"], "lb": 90, "plain": true, "rare": 0.5},
	{"id": "wd_case_pipes", "n": "pipe case", "k": "wd_counter", "goods": "pipes", "g": ["wd_case"], "w": [1.05, 1.25], "h": [1.02, 1.02], "d": [0.62, 0.62], "tall": 1.16, "parts": ["display", "cupboard"], "lb": 90, "plain": true, "rare": 0.7},
	{"id": "wd_case_vapes", "n": "vape case", "k": "wd_counter", "goods": "vapes", "g": ["wd_case"], "w": [1.05, 1.25], "h": [1.02, 1.02], "d": [0.62, 0.62], "tall": 1.16, "parts": ["display", "cupboard"], "lb": 90, "plain": true, "rare": 0.5},
	{"id": "wd_packing", "n": "bagging counter", "k": "wd_counter", "g": ["wd_case"], "w": [1.05, 1.25], "h": [1.02, 1.02], "d": [0.62, 0.62], "tall": 1.30, "lb": 100, "plain": true, "rare": 0.5},
	{"id": "wd_menu", "n": "menu screen", "k": "wd_menu", "g": ["wd_menu"], "w": [1.10, 1.10], "h": [0.92, 0.92], "d": [0.06, 0.06], "hang": 2.20, "plain": true},
	{"id": "wd_backbar_jars", "n": "jar wall", "k": "wd_backbar", "g": ["wd_backbar"], "w": [1.10, 1.70], "h": [1.95, 2.10], "d": [0.42, 0.46], "parts": ["jars", "cupboard"], "lb": 150, "plain": true},
	{"id": "wd_backbar_mixed", "n": "display shelves", "k": "wd_backbar", "jars": false, "g": ["wd_backbar"], "w": [1.10, 1.60], "h": [1.95, 2.10], "d": [0.42, 0.46], "parts": ["shelves", "cupboard"], "lb": 150, "plain": true, "rare": 0.6},
	# ---- the sales floor
	{"id": "wd_checkin", "n": "check-in desk", "k": "wd_checkin", "g": ["wd_checkin"], "w": [1.50, 1.90], "h": [1.06, 1.06], "d": [0.66, 0.72], "tall": 1.42, "lb": 80, "plain": true},
	{"id": "wd_rope", "n": "rope line", "k": "wd_rope", "g": ["wd_rope"], "w": [1.90, 2.80], "h": [0.97, 0.97], "d": [0.30, 0.30], "plain": true},
	{"id": "wd_shelf_edibles", "n": "edibles shelves", "k": "wd_shelf", "goods": "edibles", "g": ["wd_shelf"], "w": [1.10, 1.60], "h": [2.05, 2.20], "d": [0.40, 0.46], "lb": 130, "plain": true},
	{"id": "wd_shelf_flower", "n": "flower shelves", "k": "wd_shelf", "goods": "flower", "g": ["wd_shelf"], "w": [1.10, 1.60], "h": [2.05, 2.20], "d": [0.40, 0.46], "lb": 100, "plain": true},
	{"id": "wd_shelf_prerolls", "n": "pre-roll shelves", "k": "wd_shelf", "goods": "prerolls", "g": ["wd_shelf"], "w": [1.10, 1.50], "h": [2.05, 2.20], "d": [0.38, 0.44], "lb": 80, "plain": true},
	{"id": "wd_shelf_vapes", "n": "vape shelves", "k": "wd_shelf", "goods": "vapes", "g": ["wd_shelf"], "w": [1.10, 1.50], "h": [2.05, 2.20], "d": [0.38, 0.44], "lb": 80, "plain": true},
	{"id": "wd_shelf_gear", "n": "gear shelves", "k": "wd_shelf", "goods": "gear", "g": ["wd_shelf"], "w": [1.10, 1.60], "h": [2.05, 2.20], "d": [0.38, 0.44], "lb": 120, "plain": true},
	{"id": "wd_shelf_pipes", "n": "pipe shelves", "k": "wd_shelf", "goods": "pipes", "g": ["wd_shelf"], "w": [1.10, 1.50], "h": [2.05, 2.20], "d": [0.38, 0.44], "lb": 90, "plain": true},
	{"id": "wd_shelf_shirts", "n": "shirt shelves", "k": "wd_shelf", "goods": "shirts", "g": ["wd_shelf"], "w": [1.10, 1.50], "h": [2.05, 2.20], "d": [0.44, 0.50], "lb": 110, "plain": true, "rare": 0.7},
	{"id": "wd_island_jars", "n": "display table", "k": "wd_island", "top": "jars", "g": ["wd_island"], "w": [1.10, 1.50], "h": [0.86, 0.92], "d": [0.80, 1.00], "tall": 1.18, "lb": 140, "plain": true},
	{"id": "wd_island_pipes", "n": "pipe tower", "k": "wd_island", "top": "tower", "g": ["wd_island"], "w": [0.95, 1.10], "h": [0.80, 0.86], "d": [0.90, 1.00], "tall": 1.60, "lb": 120, "plain": true},
	{"id": "wd_island_plant", "n": "display table", "k": "wd_island", "top": "plant", "g": ["wd_island"], "w": [0.95, 1.10], "h": [0.70, 0.78], "d": [0.90, 1.00], "tall": 1.55, "lb": 110, "plain": true, "rare": 0.7},
	{"id": "wd_kiosk", "n": "order kiosk", "k": "wd_kiosk", "g": ["wd_kiosk"], "w": [0.56, 0.62], "h": [1.70, 1.85], "d": [0.38, 0.42], "plain": true},
	{"id": "wd_atm", "n": "cash machine", "k": "wd_atm", "g": ["wd_atm"], "w": [0.50, 0.58], "h": [1.75, 1.85], "d": [0.56, 0.62], "lb": 25, "plain": true},
	{"id": "wd_lockers", "n": "pickup lockers", "k": "wd_lockers", "g": ["wd_lockers"], "w": [1.10, 1.50], "h": [2.00, 2.10], "d": [0.44, 0.50], "lb": 110, "plain": true},
	{"id": "wd_cooler", "n": "drink cooler", "k": "wd_cooler", "g": ["wd_cooler"], "w": [0.72, 0.90], "h": [1.95, 2.05], "d": [0.66, 0.72], "lb": 220, "plain": true},
	{"id": "wd_mascot", "n": "mascot statue", "k": "wd_mascot", "g": ["wd_mascot"], "w": [1.35, 1.50], "h": [1.65, 1.85], "d": [1.10, 1.20], "plain": true},
	{"id": "wd_pot", "n": "potted weed", "k": "wd_pot", "g": ["wd_pot"], "w": [0.70, 0.90], "h": [1.35, 1.90], "d": [0.70, 0.90], "plain": true},
	# on the walls
	{"id": "wd_poster", "n": "poster", "k": "wd_poster", "g": ["wd_poster"], "w": [0.75, 0.95], "h": [0.75, 0.95], "d": [0.03, 0.03], "hang": 1.25, "plain": true, "item": 3},
	{"id": "wd_poster_small", "n": "poster", "k": "wd_poster", "g": ["wd_poster"], "w": [0.50, 0.60], "h": [0.50, 0.60], "d": [0.03, 0.03], "hang": 1.45, "plain": true, "rare": 0.5, "item": 2},
	{"id": "wd_mural", "n": "mural", "k": "wd_mural", "g": ["wd_mural"], "w": [2.40, 2.80], "h": [1.20, 1.35], "d": [0.03, 0.03], "hang": 1.30, "plain": true},
	{"id": "wd_name", "n": "sign", "k": "wd_name", "g": ["wd_name"], "w": [1.80, 2.40], "h": [0.38, 0.46], "d": [0.05, 0.05], "hang": 2.32, "plain": true},
	{"id": "wd_face", "n": "sign", "k": "wd_name", "type": "face", "g": ["wd_face"], "w": [0.75, 0.95], "h": [0.75, 0.95], "d": [0.05, 0.05], "hang": 1.75, "plain": true},
	{"id": "wd_stack", "n": "sign", "k": "wd_name", "type": "stack", "g": ["wd_face"], "w": [0.75, 0.95], "h": [0.75, 0.95], "d": [0.05, 0.05], "hang": 1.75, "plain": true},
	{"id": "wd_neon", "n": "neon sign", "k": "wd_name", "type": "neon", "g": ["wd_neon", "wd_face"], "w": [0.80, 1.05], "h": [0.80, 1.05], "d": [0.07, 0.07], "hang": 1.65, "plain": true, "item": 12},
	{"id": "wd_license", "n": "license", "k": "wd_sign", "sign": "license", "g": ["wd_license"], "w": [0.42, 0.46], "h": [0.42, 0.46], "d": [0.02, 0.02], "hang": 1.50, "plain": true, "item": 1},
	{"id": "wd_hours", "n": "sign", "k": "wd_sign", "sign": "hours", "g": ["wd_hours"], "w": [0.55, 0.60], "h": [0.55, 0.60], "d": [0.02, 0.02], "hang": 1.40, "plain": true, "item": 1},
	{"id": "wd_keepout", "n": "sign", "k": "wd_sign", "sign": "keepout", "g": ["wd_keepout"], "w": [0.50, 0.55], "h": [0.50, 0.55], "d": [0.02, 0.02], "hang": 1.40, "plain": true, "item": 1},
	{"id": "wd_loungesign", "n": "sign", "k": "wd_sign", "sign": "lounge", "g": ["wd_loungesign"], "w": [1.20, 1.40], "h": [0.30, 0.34], "d": [0.03, 0.03], "hang": 2.20, "plain": true, "item": 4},
	# ---- the lounge
	{"id": "wd_couch", "n": "couch", "k": "wd_couch", "g": ["wd_couch"], "w": [1.80, 2.30], "h": [0.80, 0.88], "d": [0.88, 0.96], "lb": 6, "plain": true},
	{"id": "wd_loveseat", "n": "love seat", "k": "wd_couch", "g": ["wd_couch", "wd_seat"], "w": [1.30, 1.50], "h": [0.80, 0.88], "d": [0.86, 0.92], "lb": 4, "plain": true},
	{"id": "wd_beanbag", "n": "beanbag", "k": "wd_beanbag", "g": ["wd_seat", "wd_bean"], "w": [0.80, 0.95], "h": [0.70, 0.82], "d": [0.85, 0.98], "plain": true, "item": 10},
	{"id": "wd_lowtable", "n": "coffee table", "k": "wd_lowtable", "g": ["wd_lowtable"], "w": [0.95, 1.20], "h": [0.42, 0.46], "d": [0.55, 0.65], "tall": 0.76, "plain": true, "item": 35},
	{"id": "wd_spool", "n": "cable drum table", "k": "wd_lowtable", "spool": true, "g": ["wd_lowtable"], "w": [0.78, 0.92], "h": [0.44, 0.50], "d": [0.78, 0.92], "tall": 0.80, "plain": true},
	{"id": "wd_munchies", "n": "snack machine", "k": "wd_munchies", "g": ["wd_munchies"], "w": [0.90, 1.05], "h": [1.80, 1.90], "d": [0.74, 0.82], "lb": 180, "plain": true},
	# ---- the packing room
	{"id": "wd_trim", "n": "trimming table", "k": "wd_bench", "work": "trim", "g": ["wd_work"], "w": [1.50, 1.90], "h": [0.90, 0.90], "d": [0.70, 0.78], "lb": 110, "plain": true},
	{"id": "wd_scales", "n": "weighing table", "k": "wd_bench", "work": "scale", "g": ["wd_work"], "w": [1.40, 1.80], "h": [0.90, 0.90], "d": [0.68, 0.76], "tall": 1.10, "lb": 110, "plain": true},
	{"id": "wd_bagging", "n": "packing table", "k": "wd_bench", "work": "bags", "g": ["wd_work"], "w": [1.40, 1.80], "h": [0.90, 0.90], "d": [0.68, 0.76], "tall": 1.14, "lb": 120, "plain": true},
	{"id": "wd_rack_curing", "n": "curing shelves", "k": "wd_rack", "goods": "curing", "g": ["wd_rack", "wd_vaultrack"], "w": [1.00, 1.40], "h": [1.85, 2.00], "d": [0.44, 0.52], "lb": 160, "plain": true},
	{"id": "wd_rack_tubs", "n": "rack of tubs", "k": "wd_rack", "goods": "tubs", "g": ["wd_rack", "wd_vaultrack"], "w": [1.00, 1.50], "h": [1.85, 2.00], "d": [0.50, 0.58], "lb": 260, "plain": true},
	{"id": "wd_rack_boxes", "n": "stock shelves", "k": "wd_rack", "goods": "boxes", "g": ["wd_rack", "wd_stockrack"], "w": [1.10, 1.50], "h": [1.85, 2.00], "d": [0.48, 0.58], "lb": 380, "plain": true},
	{"id": "wd_rack_feed", "n": "plant food shelves", "k": "wd_rack", "goods": "feed", "g": ["wd_feed"], "w": [0.95, 1.30], "h": [1.80, 1.95], "d": [0.42, 0.50], "lb": 320, "plain": true},
	{"id": "wd_boxes", "n": "stack of boxes", "k": "wd_boxes", "g": ["wd_boxes"], "w": [0.48, 1.05], "h": [0.62, 1.30], "d": [0.44, 0.52], "lb": 130, "plain": true},
	# ---- the vault
	{"id": "wd_safe", "n": "safe", "k": "wd_safe", "g": ["wd_safe"], "w": [0.85, 1.05], "h": [1.55, 1.85], "d": [0.72, 0.82], "lb": 400, "plain": true},
	{"id": "wd_rack_cash", "n": "cash shelves", "k": "wd_rack", "goods": "cash", "g": ["wd_cash"], "w": [0.90, 1.20], "h": [1.75, 1.90], "d": [0.40, 0.46], "lb": 180, "plain": true},
	{"id": "wd_count", "n": "counting table", "k": "wd_count", "g": ["wd_count"], "w": [1.20, 1.50], "h": [0.76, 0.76], "d": [0.66, 0.74], "tall": 1.00, "lb": 40, "plain": true},
	# ---- growing
	{"id": "wd_growbed", "n": "grow table", "k": "wd_growbed", "g": ["wd_growbed"], "w": [1.90, 2.60], "h": [2.15, 2.25], "d": [1.05, 1.20], "lb": 60, "plain": true},
	{"id": "wd_growbed_young", "n": "table of young plants", "k": "wd_growbed", "flower": 0.0, "g": ["wd_growbed"], "w": [1.90, 2.40], "h": [1.95, 2.05], "d": [1.00, 1.15], "lb": 50, "plain": true, "rare": 0.35},
	{"id": "wd_clones", "n": "shelves of cuttings", "k": "wd_clones", "g": ["wd_clones"], "w": [1.10, 1.50], "h": [1.80, 1.95], "d": [0.46, 0.54], "lb": 70, "plain": true},
	{"id": "wd_tent", "n": "grow tent", "k": "wd_tent", "g": ["wd_tent"], "w": [1.15, 1.40], "h": [1.95, 2.10], "d": [0.95, 1.15], "lb": 45, "plain": true},
	{"id": "wd_mother", "n": "mother plant", "k": "wd_pot", "g": ["wd_mother"], "w": [0.95, 1.15], "h": [1.80, 2.10], "d": [0.95, 1.15], "plain": true},
	{"id": "wd_tank", "n": "water tank", "k": "wd_tank", "g": ["wd_tank"], "w": [0.75, 0.95], "h": [1.20, 1.55], "d": [0.75, 0.95], "lb": 500, "plain": true},
	{"id": "wd_fan", "n": "fan", "k": "wd_fan", "g": ["wd_fan"], "w": [0.50, 0.60], "h": [1.30, 1.50], "d": [0.42, 0.46], "plain": true, "item": 16},
	{"id": "wd_dehumidifier", "n": "dehumidifier", "k": "wd_machine", "g": ["wd_machine"], "w": [0.52, 0.64], "h": [0.85, 1.00], "d": [0.42, 0.50], "lb": 12, "plain": true},
	{"id": "wd_soil", "n": "sacks of soil", "k": "wd_soil", "g": ["wd_soil"], "w": [0.70, 0.85], "h": [0.38, 0.88], "d": [0.46, 0.54], "lb": 240, "plain": true},
	{"id": "wd_drying", "n": "drying rack", "k": "wd_drying", "g": ["wd_drying"], "w": [1.40, 2.00], "h": [2.00, 2.15], "d": [0.50, 0.75], "lb": 50, "plain": true},
]
