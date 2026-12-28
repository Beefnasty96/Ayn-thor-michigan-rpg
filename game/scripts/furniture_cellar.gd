class_name FurnitureCellar
extends RefCounted
## What only stands in basements (see HomeFurnish and Cellar): furnaces and what goes with them, jars
## of preserves, games, weights, old boxes. Fields as in FurnitureCatalog. The rest down there comes
## from the lists for garages, sheds and living rooms.

const DESIGNS := [
	# ---------------------------------------------------------------- what keeps the house running
	{"id": "cl_furnace", "n": "furnace", "k": "furnace", "g": ["cl_furnace"], "w": [0.46, 0.58], "h": [1.05, 1.40], "d": [0.70, 0.80], "tall": 2.32, "fin": ["beige_steel", "grey_steel", "white_steel", "blue_steel"], "plain": true},
	{"id": "cl_octopus", "n": "old gravity furnace", "k": "octopus", "g": ["cl_furnace"], "w": [1.05, 1.25], "h": [1.30, 1.45], "d": [1.05, 1.25], "tall": 2.32, "fin": ["white_steel", "galvanized", "rusty_steel"], "plain": true, "rare": 0.2},
	{"id": "cl_boiler", "n": "boiler", "k": "big_boiler", "g": ["cl_boiler"], "w": [1.60, 2.10], "h": [1.45, 1.70], "d": [1.05, 1.20], "tall": 2.45, "fin": ["blue_steel", "red_steel", "grey_steel", "green_steel"], "plain": true},
	{"id": "cl_softener", "n": "water softener", "k": "softener", "g": ["cl_softener"], "w": [0.72, 0.84], "h": [1.15, 1.35], "d": [0.36, 0.42], "fin": ["beige_plastic", "white_plastic", "blue_plastic", "grey_plastic"], "plain": true},
	{"id": "cl_pressure", "n": "well pump and tank", "k": "pressure", "g": ["cl_softener"], "w": [0.80, 0.95], "h": [0.95, 1.30], "d": [0.42, 0.48], "fin": ["blue_steel", "blue_steel", "grey_steel"], "plain": true, "rare": 0.5},
	{"id": "cl_sink", "n": "laundry sink", "k": "tub_sink", "g": ["cl_sink"], "w": [0.56, 0.64], "h": [0.84, 0.90], "d": [0.52, 0.58], "fin": ["white_plastic", "white_plastic", "grey_plastic"], "plain": true},
	{"id": "cl_sink_double", "n": "concrete laundry sink", "k": "tub_sink", "double": true, "g": ["cl_sink"], "w": [1.10, 1.25], "h": [0.86, 0.90], "d": [0.56, 0.62], "fin": ["dove"], "plain": true, "rare": 0.4},
	{"id": "cl_breakers", "n": "breaker box", "k": "breakers", "g": ["cl_breakers"], "w": [0.36, 0.40], "h": [0.68, 0.90], "d": [0.10, 0.11], "hang": 1.10, "fin": ["grey_steel"], "plain": true},
	{"id": "cl_sump", "n": "sump pump", "k": "sump", "g": ["cl_sump"], "w": [0.52, 0.58], "h": [0.05, 0.05], "d": [0.52, 0.58], "bump": false, "shade": false, "fin": ["black_plastic", "grey_plastic"], "plain": true},
	{"id": "cl_dehumidifier", "n": "dehumidifier", "k": "dehumidifier", "g": ["cl_damp"], "w": [0.36, 0.42], "h": [0.54, 0.62], "d": [0.26, 0.30], "fin": ["white_plastic", "grey_plastic", "beige_plastic"], "plain": true, "item": 35},

	# ---------------------------------------------------------------- the pantry
	{"id": "cl_canning", "n": "canning shelves", "k": "canning", "g": ["cl_canning"], "w": [1.05, 1.70], "h": [1.65, 1.98], "d": [0.28, 0.36], "levels": 6, "fin": ["old_pine", "raw_pine", "barnwood", "old_oak", "stained_pine"], "lb": 420, "plain": true},
	{"id": "cl_canning_narrow", "n": "narrow canning shelf", "k": "canning", "g": ["cl_canning"], "w": [0.62, 0.90], "h": [1.50, 1.90], "d": [0.26, 0.32], "levels": 6, "fin": ["old_pine", "raw_pine", "barnwood"], "lb": 220, "plain": true},
	{"id": "cl_potatoes", "n": "potato bin", "k": "crate", "g": ["cl_roots"], "w": [0.70, 1.00], "h": [0.48, 0.62], "d": [0.46, 0.56], "fin": ["old_pine", "barnwood", "raw_pine"], "plain": true, "lb": 180},
	{"id": "cl_apples", "n": "apple crate", "k": "crate", "g": ["cl_roots"], "w": [0.46, 0.56], "h": [0.28, 0.32], "d": [0.32, 0.38], "fin": ["old_pine", "barnwood", "raw_pine"], "plain": true, "lb": 45},
	{"id": "cl_crock", "n": "pickling crock", "k": "bin", "g": ["cl_roots"], "w": [0.32, 0.42], "h": [0.38, 0.50], "d": [0.32, 0.42], "lid_kind": "flat", "profile": [[0.90, 0.0], [0.97, 0.08], [1.0, 0.5], [0.97, 0.94], [1.0, 1.0]], "fin": ["gloss_white", "gloss_grey"], "plain": true, "lb": 60},
	{"id": "cl_wine", "n": "wine rack", "k": "wine", "g": ["cl_wine"], "w": [0.60, 1.05], "h": [0.90, 1.75], "d": [0.29, 0.33], "fin": ["dark_oak", "raw_pine", "cherry", "black"], "lb": 170, "plain": true},
	{"id": "cl_keg", "n": "beer keg", "k": "keg", "g": ["cl_keg"], "w": [0.41, 0.43], "h": [0.59, 0.60], "d": [0.41, 0.43], "fin": ["steel"], "plain": true, "item": 30},
	{"id": "cl_keg_2", "n": "stacked beer kegs", "k": "keg", "stack": 2, "g": ["cl_keg"], "w": [0.41, 0.43], "h": [1.18, 1.20], "d": [0.41, 0.43], "fin": ["steel"], "plain": true},

	# ---------------------------------------------------------------- after work
	{"id": "cl_pool", "n": "pool table", "k": "pool", "g": ["cl_big_game"], "w": [2.30, 2.58], "h": [0.79, 0.81], "d": [1.30, 1.46], "fin": ["mahogany", "dark_oak", "honey_oak", "black", "walnut"], "plain": true},
	{"id": "cl_pingpong", "n": "ping-pong table", "k": "pingpong", "g": ["cl_big_game"], "w": [2.74, 2.74], "h": [0.76, 0.76], "d": [1.52, 1.52], "fin": ["black_steel"], "plain": true, "rare": 0.7},
	{"id": "cl_foosball", "n": "foosball table", "k": "foosball", "g": ["cl_game"], "w": [1.36, 1.46], "h": [0.86, 0.90], "d": [0.72, 0.78], "fin": ["black", "dark_oak", "honey_oak", "walnut"], "plain": true},
	{"id": "cl_darts", "n": "dartboard", "k": "darts", "g": ["cl_wall"], "w": [0.60, 0.66], "h": [0.62, 0.68], "d": [0.05, 0.05], "hang": 1.40, "fin": ["dark_oak", "mahogany", "black"], "plain": true, "item": 8},
	{"id": "cl_weights", "n": "weight bench", "k": "weights", "g": ["cl_gym"], "w": [1.50, 1.70], "h": [1.05, 1.20], "d": [1.35, 1.50], "fin": ["black_steel", "grey_steel", "red_steel"], "plain": true, "solid_h": 1.05},
	{"id": "cl_treadmill", "n": "treadmill", "k": "treadmill", "g": ["cl_gym"], "w": [0.74, 0.84], "h": [1.25, 1.35], "d": [1.60, 1.75], "fin": ["black_plastic", "grey_plastic"], "plain": true, "solid_h": 0.30},
	{"id": "cl_bag", "n": "punching bag", "k": "bag", "g": ["cl_gym"], "w": [0.52, 0.56], "h": [1.68, 1.76], "d": [0.52, 0.56], "fin": ["black_plastic", "gloss_red", "blue_plastic"], "plain": true},

	# ---------------------------------------------------------------- what nobody throws away
	{"id": "cl_christmas", "n": "box of Christmas decorations", "k": "carton", "g": ["cl_box"], "w": [0.46, 0.60], "h": [0.38, 0.50], "d": [0.40, 0.48], "plain": true, "lb": 30},
	{"id": "cl_christmas_tote", "n": "Christmas tote", "k": "tote", "g": ["cl_box"], "w": [0.70, 0.84], "h": [0.38, 0.46], "d": [0.46, 0.52], "fin": ["red_plastic", "green_plastic"], "caps": ["green_plastic", "red_plastic"], "plain": true, "lb": 60},
	{"id": "cl_halloween", "n": "Halloween tote", "k": "tote", "g": ["cl_box"], "w": [0.60, 0.74], "h": [0.34, 0.42], "d": [0.42, 0.48], "fin": ["black_plastic", "orange_plastic"], "caps": ["orange_plastic", "black_plastic"], "plain": true, "lb": 45},
	{"id": "cl_photos", "n": "box of photo albums", "k": "carton", "g": ["cl_box"], "w": [0.34, 0.44], "h": [0.28, 0.34], "d": [0.32, 0.38], "plain": true, "lb": 45},
	{"id": "cl_magazines", "n": "box of old magazines", "k": "carton", "g": ["cl_box"], "w": [0.32, 0.40], "h": [0.28, 0.34], "d": [0.30, 0.36], "plain": true, "lb": 60},
	{"id": "cl_records", "n": "crate of records", "k": "crate", "milk": true, "g": ["cl_box"], "w": [0.34, 0.36], "h": [0.32, 0.34], "d": [0.34, 0.36], "fin": ["black_plastic", "blue_plastic", "red_plastic"], "plain": true, "lb": 50},
	{"id": "cl_camping", "n": "camping tote", "k": "tote", "g": ["cl_box"], "w": [0.74, 0.88], "h": [0.42, 0.50], "d": [0.48, 0.54], "fin": ["green_plastic", "grey_plastic"], "caps": ["black_plastic", "green_plastic"], "plain": true, "lb": 90},
	{"id": "cl_army_trunk", "n": "army trunk", "k": "chest", "g": ["cl_box"], "w": [0.78, 0.86], "h": [0.34, 0.42], "d": [0.40, 0.46], "fin": ["green_steel", "olive"], "plain": true, "lb": 120},
	{"id": "cl_books", "n": "stack of book boxes", "k": "carton", "stack": 3, "g": ["cl_box"], "w": [0.38, 0.46], "h": [0.86, 1.05], "d": [0.34, 0.40], "plain": true, "lb": 170},
]
