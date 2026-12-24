class_name FurnitureWeijer
extends RefCounted
## What only a Weijer has (the rest comes from FurnitureAllMart, in Weijer's colors): the pony by the
## doors, the bottle machines, the fresh market with its cheese and wine, the fish tanks. The keys are
## explained in FurnitureCatalog. Built by WeijerMaker, set out by WeijerFloor.

const DESIGNS := [
	# ---- the front
	{"id": "w_pony", "n": "pony ride", "k": "wj_pony", "g": ["wj_front"], "w": [1.55, 1.65], "h": [1.55, 1.55], "d": [0.80, 0.80], "lb": 5, "plain": true},
	{"id": "w_bottles", "n": "bottle return machine", "k": "wj_bottles", "g": ["wj_front"], "w": [0.95, 1.05], "h": [1.85, 1.90], "d": [0.80, 0.80], "lb": 90, "plain": true},
	{"id": "w_bottlebin", "n": "bin of sticky bottles", "k": "wj_bottlebin", "g": ["wj_front"], "w": [0.70, 0.80], "h": [0.95, 1.00], "d": [0.70, 0.80], "lb": 60, "round": true, "plain": true},
	{"id": "w_coffeebar", "n": "coffee counter", "k": "wj_coffeebar", "g": ["wj_front"], "w": [2.80, 3.20], "h": [1.05, 1.05], "d": [0.80, 0.80], "lb": 90, "tall": 1.55, "plain": true},
	{"id": "w_beans", "n": "coffee bean bins", "k": "wj_beans", "g": ["wj_front"], "w": [1.20, 1.50], "h": [1.55, 1.65], "d": [0.55, 0.55], "lb": 80, "plain": true},
	{"id": "w_kidcart", "n": "race car cart", "k": "wj_kidcart", "g": ["wj_front"], "w": [1.75, 1.85], "h": [1.10, 1.10], "d": [0.70, 0.70], "lb": 60, "plain": true},
	{"id": "w_cards", "n": "greeting card rack", "k": "wj_cards", "g": ["wj_front"], "w": [1.80, 2.20], "h": [1.65, 1.75], "d": [0.55, 0.55], "lb": 25, "plain": true},
	{"id": "w_magazines", "n": "magazine rack", "k": "wj_magazines", "g": ["wj_front"], "w": [1.00, 1.30], "h": [1.50, 1.60], "d": [0.42, 0.42], "lb": 45, "plain": true},
	{"id": "w_balloons", "n": "balloon stand", "k": "wj_balloons", "g": ["wj_front"], "w": [0.80, 0.95], "h": [1.05, 1.05], "d": [0.60, 0.60], "lb": 8, "tall": 1.2, "plain": true},
	# ---- the fresh market
	{"id": "w_crates", "n": "stacked fruit crates", "k": "wj_crates", "g": ["wj_fresh"], "w": [1.50, 1.90], "h": [1.05, 1.15], "d": [1.15, 1.25], "lb": 200, "round": true, "plain": true},
	{"id": "w_pumpkins", "n": "bin of pumpkins", "k": "wj_pumpkins", "g": ["wj_fresh"], "w": [1.10, 1.20], "h": [0.90, 0.95], "d": [1.10, 1.20], "lb": 300, "round": true, "plain": true},
	{"id": "w_cheese", "n": "cheese island", "k": "wj_cheese", "g": ["wj_fresh"], "w": [2.20, 2.50], "h": [0.95, 0.95], "d": [1.40, 1.50], "lb": 140, "round": true, "plain": true},
	{"id": "w_saladbar", "n": "salad bar", "k": "wj_saladbar", "g": ["wj_fresh"], "w": [2.40, 2.80], "h": [0.92, 0.92], "d": [1.15, 1.25], "lb": 80, "round": true, "plain": true},
	{"id": "w_samples", "n": "free sample stand", "k": "wj_samples", "g": ["wj_fresh"], "w": [0.85, 0.95], "h": [1.00, 1.00], "d": [0.55, 0.60], "lb": 15, "tall": 1.2, "plain": true},
	{"id": "w_bulk", "n": "bulk candy bins", "k": "wj_bulk", "g": ["wj_fresh"], "w": [2.40, 2.40], "h": [1.65, 1.75], "d": [0.60, 0.60], "lb": 160, "plain": true},
	{"id": "w_popcorn", "n": "popcorn cart", "k": "wj_popcorn", "g": ["wj_fresh"], "w": [1.00, 1.15], "h": [1.75, 1.80], "d": [0.65, 0.65], "lb": 20, "plain": true},
	{"id": "w_wine", "n": "wine rack", "k": "wj_wine", "g": ["wj_fresh"], "w": [2.40, 2.40], "h": [1.55, 1.65], "d": [0.52, 0.52], "lb": 260, "plain": true},
	{"id": "w_barrel", "n": "wine barrel display", "k": "wj_barrel", "g": ["wj_fresh"], "w": [1.00, 1.10], "h": [1.10, 1.15], "d": [1.00, 1.10], "lb": 90, "round": true, "plain": true},
	{"id": "w_beerstack", "n": "stack of beer", "k": "am_stack", "g": ["wj_fresh"], "w": [1.10, 1.25], "h": [1.15, 1.55], "d": [1.00, 1.15], "lb": 320, "round": true, "plain": true},
	{"id": "w_beercooler", "n": "beer cooler", "k": "am_glasscase", "g": ["wj_fresh"], "w": [2.40, 2.40], "h": [2.10, 2.10], "d": [0.90, 0.90], "lb": 380, "plain": true},
	{"id": "w_oven", "n": "bread oven", "k": "wj_oven", "g": ["wj_fresh"], "w": [2.40, 2.40], "h": [2.10, 2.20], "d": [1.00, 1.00], "lb": 120, "plain": true},
	{"id": "w_fishcase", "n": "fish on ice", "k": "wj_fishcase", "g": ["wj_fresh"], "w": [2.40, 2.40], "h": [1.30, 1.30], "d": [1.05, 1.05], "lb": 140, "plain": true},
	{"id": "w_lobsters", "n": "lobster tank", "k": "wj_lobsters", "g": ["wj_fresh"], "w": [2.40, 2.40], "h": [1.50, 1.50], "d": [0.80, 0.80], "lb": 40, "plain": true},
	# ---- the rest of the store
	{"id": "w_fishtanks", "n": "wall of fish tanks", "k": "wj_fishtanks", "g": ["wj_dept"], "w": [2.40, 2.40], "h": [2.05, 2.05], "d": [0.60, 0.60], "lb": 60, "plain": true},
	{"id": "w_sleds", "n": "sled rack", "k": "wj_sleds", "g": ["wj_dept"], "w": [1.50, 1.70], "h": [1.55, 1.65], "d": [0.85, 0.85], "lb": 60, "plain": true},
	{"id": "w_tent", "n": "camping display", "k": "wj_tent", "g": ["wj_dept"], "w": [2.30, 2.50], "h": [1.35, 1.40], "d": [1.70, 1.80], "lb": 40, "plain": true},
	{"id": "w_party", "n": "party supplies", "k": "am_peg", "g": ["wj_dept"], "w": [2.40, 2.40], "h": [1.75, 1.85], "d": [0.46, 0.46], "lb": 60, "plain": true},
]
