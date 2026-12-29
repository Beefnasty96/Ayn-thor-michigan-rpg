class_name FurnitureOddities
extends RefCounted
## Things in the whackier storage units: designs of FurnitureCatalog (which explains the keys), built by StorageOddMaker, set out by
## StorageFurnish as StorageOddities says.

const DESIGNS := [
	# ---- birds and beasts
	{"id": "su_goose", "n": "porch goose", "k": "so_goose", "g": ["su_goose"], "w": [0.32, 0.38], "h": [0.58, 0.68], "d": [0.38, 0.44], "plain": true, "item": 14},
	{"id": "su_flamingo", "n": "plastic flamingo", "k": "so_flamingo", "g": ["su_flamingo"], "w": [0.26, 0.28], "h": [0.86, 1.02], "d": [0.52, 0.56], "bump": false, "plain": true, "item": 1},
	{"id": "su_cat", "n": "waving cat", "k": "so_cat", "g": ["su_cat"], "w": [0.24, 0.40], "h": [0.38, 0.64], "d": [0.24, 0.38], "plain": true, "item": 6},
	{"id": "su_teddy", "n": "giant teddy bear", "k": "so_teddy", "g": ["su_teddy"], "w": [0.90, 1.30], "h": [1.05, 1.55], "d": [0.90, 1.20], "plain": true, "item": 16},
	{"id": "su_skeleton", "n": "skeleton in a lawn chair", "k": "so_skeleton", "g": ["su_skeleton"], "w": [0.58, 0.64], "h": [1.28, 1.34], "d": [0.80, 0.86], "plain": true},
	{"id": "su_dino", "n": "dinosaur, some assembly", "k": "so_dino", "g": ["su_dino"], "w": [1.00, 1.20], "h": [1.90, 2.15], "d": [2.30, 2.70], "plain": true},
	{"id": "su_spider", "n": "big plastic spider", "k": "so_spider", "g": ["su_spider"], "w": [1.10, 1.90], "h": [0.62, 0.95], "d": [1.10, 1.90], "plain": true},
	{"id": "su_pinata", "n": "pinata", "k": "so_pinata", "g": ["su_pinata"], "w": [0.34, 0.40], "h": [0.60, 0.74], "d": [0.62, 0.74], "lb": 4, "plain": true},
	# ---- somebody built that
	{"id": "su_robot", "n": "homemade robot", "k": "so_robot", "g": ["su_robot"], "w": [0.74, 0.90], "h": [1.40, 1.95], "d": [0.50, 0.60], "plain": true},
	{"id": "su_rocket", "n": "homemade rocket", "k": "so_rocket", "g": ["su_rocket"], "w": [1.30, 1.50], "h": [2.10, 2.30], "d": [1.30, 1.50], "plain": true},
	{"id": "su_submarine", "n": "homemade submarine", "k": "so_sub", "g": ["su_submarine"], "w": [1.15, 1.40], "h": [1.65, 1.90], "d": [2.70, 3.30], "plain": true},
	{"id": "su_ufo", "n": "something that is not a UFO", "k": "so_ufo", "g": ["su_ufo"], "w": [1.90, 2.30], "h": [1.10, 1.30], "d": [1.90, 2.30], "plain": true, "round": true},
	{"id": "su_organ", "n": "organ made of plumbing", "k": "so_organ", "g": ["su_organ"], "w": [1.50, 2.00], "h": [2.00, 2.30], "d": [0.90, 1.00], "plain": true},
	{"id": "su_bomb", "n": "large cartoon bomb", "k": "so_bomb", "g": ["su_bomb"], "w": [0.90, 1.20], "h": [1.30, 1.60], "d": [0.90, 1.20], "plain": true, "round": true},
	{"id": "su_button", "n": "button", "k": "so_button", "g": ["su_button"], "w": [0.48, 0.54], "h": [0.98, 1.06], "d": [0.48, 0.54], "plain": true},
	# ---- places
	{"id": "su_throne", "n": "golden toilet on a throne", "k": "so_throne", "g": ["su_throne"], "w": [1.30, 1.50], "h": [2.00, 2.15], "d": [1.30, 1.40], "plain": true},
	{"id": "su_sarcophagus", "n": "sarcophagus", "k": "so_sarcophagus", "g": ["su_sarcophagus"], "w": [0.74, 0.86], "h": [1.95, 2.15], "d": [0.50, 0.58], "plain": true},
	{"id": "su_freezer", "n": "freezer with a note on it", "k": "so_freezer", "g": ["su_freezer"], "w": [0.95, 1.50], "h": [0.84, 0.92], "d": [0.62, 0.72], "lb": 160, "plain": true},
	{"id": "su_hole", "n": "hole in the floor", "k": "so_hole", "g": ["su_hole"], "w": [1.60, 2.10], "h": [1.40, 1.70], "d": [1.70, 2.20], "solid_h": 0.3, "shade": false, "plain": true},
	{"id": "su_trains", "n": "model railroad", "k": "so_trains", "g": ["su_trains"], "w": [1.70, 2.30], "h": [1.15, 1.30], "d": [1.10, 1.40], "plain": true},
	{"id": "su_tiny", "n": "tiny storage place", "k": "so_tiny", "g": ["su_tiny"], "w": [1.20, 1.60], "h": [1.35, 1.45], "d": [0.80, 0.95], "plain": true},
	{"id": "su_moonset", "n": "the moon", "k": "so_moon", "g": ["su_moonset"], "w": [2.00, 2.60], "h": [2.00, 2.20], "d": [1.30, 1.60], "plain": true},
	{"id": "su_astronaut", "n": "space suit", "k": "so_astronaut", "g": ["su_astronaut"], "w": [0.78, 0.84], "h": [1.78, 1.92], "d": [0.56, 0.62], "plain": true},
	{"id": "su_spot", "n": "film light", "k": "so_spot", "g": ["su_spot"], "w": [0.60, 0.70], "h": [1.60, 1.95], "d": [0.60, 0.70], "plain": true, "item": 18},
	{"id": "su_cake", "n": "wedding cake, untouched", "k": "so_cake", "g": ["su_cake"], "w": [0.86, 0.96], "h": [1.75, 1.95], "d": [0.86, 0.96], "plain": true, "round": true},
	{"id": "su_bride", "n": "wedding dress", "k": "so_bride", "g": ["su_bride"], "w": [0.90, 1.10], "h": [1.74, 1.84], "d": [0.90, 1.10], "plain": true, "round": true},
	{"id": "su_wrestling", "n": "wrestling ring for gnomes", "k": "so_ring", "g": ["su_wrestling"], "w": [1.50, 1.90], "h": [1.05, 1.20], "d": [1.40, 1.80], "own": true, "plain": true},
	{"id": "su_teaset", "n": "table set for tea", "k": "so_teaset", "g": ["su_teaset"], "w": [0.76, 0.90], "h": [0.62, 0.70], "d": [0.76, 0.90], "plain": true, "round": true},
	{"id": "su_fort", "n": "blanket fort", "k": "so_fort", "g": ["su_fort"], "w": [1.60, 2.10], "h": [1.30, 1.50], "d": [1.40, 1.80], "lb": 12, "plain": true},
	{"id": "su_beans", "n": "bathtub of beans", "k": "so_beans", "g": ["su_beans"], "w": [1.60, 1.75], "h": [0.56, 0.62], "d": [0.74, 0.82], "plain": true},
	# ---- shelves of one thing
	{"id": "su_lavarack", "n": "shelf of lava lamps", "k": "su_rack", "stock": "lava", "g": ["su_lava"], "w": [1.10, 1.60], "h": [1.75, 1.95], "d": [0.30, 0.36], "plain": true},
	{"id": "su_mayorack", "n": "shelf of mayonnaise", "k": "su_rack", "stock": "mayo", "g": ["su_mayo"], "w": [1.10, 1.70], "h": [1.75, 1.95], "d": [0.36, 0.42], "plain": true},
	{"id": "su_cheeserack", "n": "shelf of cheese", "k": "su_rack", "stock": "cheese", "g": ["su_cheese"], "w": [1.10, 1.70], "h": [1.75, 1.95], "d": [0.40, 0.46], "plain": true},
	{"id": "su_shoerack", "n": "shelf of left shoes", "k": "su_rack", "stock": "shoes", "g": ["su_leftshoes"], "w": [1.10, 1.70], "h": [1.60, 1.90], "d": [0.36, 0.42], "plain": true},
	{"id": "su_headrack", "n": "shelf of heads", "k": "su_rack", "stock": "heads", "g": ["su_heads"], "w": [1.10, 1.60], "h": [1.80, 1.95], "d": [0.34, 0.40], "plain": true},
	{"id": "su_clockrack", "n": "shelf of clocks", "k": "su_rack", "stock": "clocks", "g": ["su_clocks"], "w": [1.10, 1.60], "h": [1.75, 1.95], "d": [0.28, 0.34], "plain": true},
	# ---- borrowed from the state
	{"id": "su_cones", "n": "road cones", "k": "so_cones", "g": ["su_cones"], "w": [0.38, 1.30], "h": [0.80, 1.20], "d": [0.38, 0.42], "plain": true},
	{"id": "su_roadsigns", "n": "road signs", "k": "so_roadsigns", "g": ["su_roadsigns"], "w": [1.30, 2.00], "h": [1.40, 1.80], "d": [0.46, 0.54], "plain": true},
	{"id": "su_trafficlight", "n": "traffic light", "k": "so_light", "g": ["su_trafficlight"], "w": [0.44, 0.50], "h": [1.70, 2.00], "d": [0.50, 0.56], "plain": true},
	{"id": "su_shopcart", "n": "shopping cart", "k": "so_shopcart", "g": ["su_shopcart"], "w": [0.56, 0.60], "h": [0.98, 1.04], "d": [0.90, 0.98], "plain": true},
	# ---- fun, once
	{"id": "su_windmill", "n": "mini golf windmill", "k": "so_windmill", "g": ["su_windmill"], "w": [1.00, 1.30], "h": [1.70, 2.00], "d": [1.70, 2.10], "plain": true},
	{"id": "su_dancefloor", "n": "dance floor", "k": "so_floor", "g": ["su_dancefloor"], "w": [1.60, 2.40], "h": [0.056, 0.058], "d": [1.60, 2.40], "bump": false, "shade": false, "plain": true},
	{"id": "su_discoball", "n": "disco ball on a stand", "k": "so_disco", "g": ["su_discoball"], "w": [0.44, 0.60], "h": [1.70, 2.10], "d": [0.44, 0.60], "plain": true},
	{"id": "su_balloons", "n": "balloons", "k": "so_balloons", "g": ["su_balloons"], "w": [1.00, 1.70], "h": [1.90, 2.20], "d": [0.90, 1.40], "bump": false, "shade": false, "plain": true},
	{"id": "su_foil", "n": "armchair for thinking", "k": "so_foil", "g": ["su_foil"], "w": [0.84, 0.92], "h": [1.66, 1.80], "d": [0.80, 0.88], "plain": true},
	{"id": "su_pod", "n": "pod", "k": "so_pod", "g": ["su_pod"], "w": [0.60, 0.90], "h": [0.80, 1.30], "d": [0.60, 0.90], "plain": true, "round": true},
	{"id": "su_twine", "n": "ball of twine", "k": "so_twine", "g": ["su_twine"], "w": [1.50, 1.80], "h": [1.45, 1.75], "d": [1.60, 1.90], "plain": true, "round": true},
	{"id": "su_scarecrow", "n": "scarecrow", "k": "so_scarecrow", "g": ["su_scarecrow"], "w": [1.10, 1.30], "h": [1.66, 1.90], "d": [0.46, 0.52], "plain": true},
	{"id": "su_plinth", "n": "pedestal", "k": "so_plinth", "g": ["su_plinth"], "w": [0.60, 0.70], "h": [0.96, 1.10], "d": [0.60, 0.70], "plain": true},
	{"id": "su_screen", "n": "movie screen", "k": "ml_screen", "g": ["su_screen"], "w": [2.30, 2.60], "h": [1.90, 2.10], "d": [0.30, 0.30], "plain": true},
	# ---- large things off roofs
	{"id": "su_bighotdog", "n": "fiberglass hot dog", "k": "so_hotdog", "g": ["su_bigthing"], "w": [2.10, 2.70], "h": [1.00, 1.20], "d": [0.90, 1.05], "plain": true},
	{"id": "su_bigpotato", "n": "statue of a potato", "k": "so_potato", "g": ["su_bigthing", "su_bigpotato"], "w": [1.10, 1.30], "h": [1.70, 2.00], "d": [0.90, 1.05], "plain": true},
	{"id": "su_bigcheese", "n": "fiberglass cheese", "k": "so_wedge", "g": ["su_bigthing", "su_bigcheese"], "w": [1.50, 1.90], "h": [0.90, 1.15], "d": [1.10, 1.40], "plain": true},
	# ---- words
	{"id": "su_rule", "n": "sign somebody wrote", "k": "so_rule", "g": ["su_rule"], "w": [0.60, 1.05], "h": [0.42, 0.62], "d": [0.01, 0.01], "hang": 1.40, "bump": false, "plain": true, "item": 1},
]
