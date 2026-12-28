class_name FurnitureStadium
extends RefCounted
## What stands only in stadiums and arenas: locker stalls, the ice machine, mascot costumes, trophies, everything for the
## fans and for those who play. The keys are explained in FurnitureCatalog. Built by StadiumMaker, set out by StadiumFurnish.

const DESIGNS := [
	# ---- those who play
	{"id": "st_stalls", "n": "locker stalls", "k": "st_stalls", "g": ["stadium"], "w": [2.40, 2.40], "h": [2.10, 2.10], "d": [0.70, 0.70], "lb": 160, "plain": true},
	{"id": "st_bench", "n": "locker room bench", "k": "st_bench", "g": ["stadium"], "w": [1.80, 2.20], "h": [0.45, 0.45], "d": [0.40, 0.40], "plain": true},
	{"id": "st_playboard", "n": "playbook board", "k": "st_playboard", "g": ["stadium"], "w": [1.80, 1.80], "h": [1.10, 1.10], "d": [0.05, 0.05], "hang": 0.95, "plain": true, "item": 18},
	{"id": "st_cooler", "n": "barrel of Gator Tears", "k": "st_cooler", "g": ["stadium"], "w": [0.62, 0.62], "h": [1.25, 1.25], "d": [0.55, 0.55], "lb": 30, "plain": true},
	{"id": "st_table", "n": "taping table", "k": "st_table", "g": ["stadium"], "w": [1.95, 1.95], "h": [0.82, 0.82], "d": [0.75, 0.75], "lb": 30, "plain": true},
	{"id": "st_icebath", "n": "ice bath", "k": "st_icebath", "g": ["stadium"], "w": [1.60, 1.60], "h": [0.80, 0.80], "d": [0.85, 0.85], "plain": true},
	{"id": "st_ballrack", "n": "ball rack", "k": "st_ballrack", "g": ["stadium"], "w": [1.50, 1.50], "h": [1.50, 1.50], "d": [0.45, 0.45], "lb": 30, "plain": true},
	{"id": "st_sticks", "n": "stick rack", "k": "st_sticks", "g": ["stadium"], "w": [1.50, 1.50], "h": [1.70, 1.70], "d": [0.45, 0.45], "lb": 60, "plain": true},
	{"id": "st_skates", "n": "skate sharpener", "k": "st_skates", "g": ["stadium"], "w": [1.30, 1.30], "h": [1.25, 1.25], "d": [0.62, 0.62], "lb": 25, "plain": true},
	{"id": "st_gear", "n": "shelf of helmets and pads", "k": "st_gear", "g": ["stadium"], "w": [1.80, 1.80], "h": [2.05, 2.05], "d": [0.52, 0.52], "lb": 140, "plain": true},
	{"id": "st_zamboni", "n": "Zamphoney ice machine", "k": "st_zamboni", "g": ["stadium"], "w": [2.10, 2.10], "h": [2.15, 2.15], "d": [4.10, 4.10], "lb": 20, "plain": true, "bump": false},
	# ---- the mascot
	{"id": "st_costume", "n": "mascot costume", "k": "st_costume", "g": ["stadium"], "w": [0.95, 0.95], "h": [2.00, 2.00], "d": [0.90, 0.90], "lb": 10, "plain": true},
	{"id": "st_heads", "n": "shelf of spare mascot heads", "k": "st_heads", "g": ["stadium"], "w": [1.90, 1.90], "h": [1.95, 1.95], "d": [0.58, 0.58], "lb": 40, "plain": true},
	# ---- glory
	{"id": "st_trophies", "n": "trophy case", "k": "st_trophies", "g": ["stadium"], "w": [1.80, 2.00], "h": [2.05, 2.05], "d": [0.42, 0.42], "lb": 30, "plain": true},
	{"id": "st_mug", "n": "Stanley Mug", "k": "st_mug", "g": ["stadium"], "w": [0.95, 0.95], "h": [1.95, 1.95], "d": [0.95, 0.95], "lb": 15, "plain": true},
	# ---- those who watch
	{"id": "st_jerseys", "n": "wall of jerseys", "k": "st_jerseys", "g": ["stadium"], "w": [2.40, 2.40], "h": [2.25, 2.25], "d": [0.26, 0.26], "lb": 80, "plain": true},
	{"id": "st_fingers", "n": "bin of foam fingers", "k": "st_fingers", "g": ["stadium"], "w": [1.05, 1.05], "h": [1.45, 1.45], "d": [0.75, 0.75], "lb": 12, "round": true, "plain": true},
	{"id": "st_popcorn", "n": "popcorn machine", "k": "st_popcorn", "g": ["stadium"], "w": [0.95, 0.95], "h": [1.90, 1.90], "d": [0.70, 0.70], "lb": 15, "plain": true},
	{"id": "st_counter", "n": "snack counter", "k": "st_counter", "g": ["stadium"], "w": [1.80, 1.80], "h": [1.05, 1.05], "d": [0.72, 0.72], "lb": 80, "tall": 1.45, "plain": true},
	{"id": "st_menu", "n": "menu board", "k": "st_menu", "g": ["stadium"], "w": [1.80, 1.80], "h": [0.62, 0.62], "d": [0.08, 0.08], "hang": 1.72, "plain": true},
	{"id": "st_taps", "n": "beer taps", "k": "st_taps", "g": ["stadium"], "w": [2.20, 2.20], "h": [1.10, 1.10], "d": [0.72, 0.72], "lb": 90, "tall": 1.60, "plain": true},
	{"id": "st_tickets", "n": "ticket window", "k": "st_tickets", "g": ["stadium"], "w": [1.50, 1.50], "h": [2.10, 2.10], "d": [0.62, 0.62], "lb": 20, "plain": true},
	{"id": "st_detector", "n": "metal detector", "k": "st_detector", "g": ["stadium"], "w": [1.10, 1.10], "h": [2.20, 2.20], "d": [0.45, 0.45], "plain": true, "bump": false, "shade": false},
	{"id": "st_bagcheck", "n": "bag check table", "k": "st_bagcheck", "g": ["stadium"], "w": [1.60, 1.60], "h": [0.90, 0.90], "d": [0.70, 0.70], "lb": 40, "tall": 1.10, "plain": true},
	{"id": "st_barrier", "n": "crowd barrier", "k": "st_barrier", "g": ["stadium"], "w": [1.50, 1.80], "h": [1.05, 1.05], "d": [0.40, 0.40], "plain": true},
	# ---- those who talk about it
	{"id": "st_podium", "n": "press conference table", "k": "st_podium", "g": ["stadium"], "w": [2.40, 2.40], "h": [0.76, 0.76], "d": [0.70, 0.70], "tall": 1.05, "lb": 5, "plain": true},
	{"id": "st_backdrop", "n": "sponsor wall", "k": "st_backdrop", "g": ["stadium"], "w": [2.80, 2.80], "h": [2.20, 2.20], "d": [0.10, 0.10], "plain": true},
	{"id": "st_camera", "n": "TV camera", "k": "st_camera", "g": ["stadium"], "w": [0.85, 0.85], "h": [1.62, 1.62], "d": [0.90, 0.90], "lb": 5, "plain": true},
	{"id": "st_desk", "n": "press desk", "k": "st_desk", "g": ["stadium"], "w": [2.30, 2.30], "h": [0.76, 0.76], "d": [0.68, 0.68], "lb": 40, "tall": 1.15, "plain": true},
	{"id": "st_mixer", "n": "sound desk", "k": "st_mixer", "g": ["stadium"], "w": [1.90, 1.90], "h": [0.95, 0.95], "d": [0.80, 0.80], "lb": 30, "tall": 1.35, "plain": true},
]
