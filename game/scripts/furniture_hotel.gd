class_name FurnitureHotel
extends RefCounted
## What stands in a hotel and nowhere else: the designs of FurnitureCatalog (which explains the keys), built by HotelMaker, set
## out by HotelFurnish. Offices, kitchens, restrooms and the gym in there use everybody else's too.
##   text: what a sign says, one of these; plate: black on white, not in the hotel's colors

const DESIGNS := [
	# ---- guest rooms
	{"id": "ho_bed_king", "n": "king bed", "k": "ho_bed", "g": ["ho_king", "ho_bed"], "w": [1.90, 1.98], "h": [1.10, 1.28], "d": [2.04, 2.08], "solid_h": 0.62, "plain": true},
	{"id": "ho_bed_queen", "n": "queen bed", "k": "ho_bed", "g": ["ho_queen", "ho_bed"], "w": [1.46, 1.52], "h": [1.10, 1.28], "d": [2.02, 2.06], "solid_h": 0.62, "plain": true},
	{"id": "ho_bed_double", "n": "double bed", "k": "ho_bed", "g": ["ho_double", "ho_bed"], "w": [1.32, 1.38], "h": [1.05, 1.15], "d": [1.92, 1.96], "solid_h": 0.62, "plain": true},
	{"id": "ho_bed_twin", "n": "single bed", "k": "ho_bed", "g": ["ho_twin", "ho_bed"], "w": [0.92, 0.99], "h": [1.0, 1.1], "d": [1.88, 1.92], "solid_h": 0.62, "plain": true},
	{"id": "ho_stand", "n": "nightstand", "k": "ho_stand", "g": ["ho_stand"], "w": [0.46, 0.54], "h": [0.58, 0.64], "d": [0.40, 0.44], "tall": 1.15, "lb": 25, "plain": true},
	{"id": "ho_dresser", "n": "TV dresser", "k": "ho_dresser", "g": ["ho_dresser"], "w": [1.62, 1.86], "h": [0.74, 0.80], "d": [0.48, 0.52], "tall": 1.45, "parts": ["drawers"], "share": 0.6, "lb": 140, "plain": true},
	{"id": "ho_desk", "n": "writing desk", "k": "ho_desk", "g": ["ho_desk"], "w": [1.10, 1.32], "h": [0.74, 0.77], "d": [0.54, 0.60], "tall": 1.22, "lb": 45, "plain": true},
	{"id": "ho_luggage", "n": "luggage rack", "k": "ho_luggage", "g": ["ho_luggage"], "w": [0.60, 0.68], "h": [0.52, 0.52], "d": [0.42, 0.48], "plain": true},
	{"id": "ho_suitcase", "n": "suitcase", "k": "ho_luggage", "g": ["ho_luggage"], "w": [0.66, 0.74], "h": [0.76, 0.76], "d": [0.44, 0.50], "lb": 40, "plain": true},
	{"id": "ho_rail", "n": "closet shelf", "k": "ho_rail", "g": ["ho_rail"], "w": [0.90, 1.20], "h": [0.42, 0.42], "d": [0.38, 0.42], "hang": 1.40, "lb": 20, "bump": false, "plain": true},
	{"id": "ho_ptac", "n": "air conditioner", "k": "ho_ptac", "g": ["ho_ptac"], "w": [1.02, 1.08], "h": [0.42, 0.45], "d": [0.26, 0.30], "plain": true},
	{"id": "ho_towels", "n": "towel shelf", "k": "ho_towels", "g": ["ho_towels"], "w": [0.56, 0.64], "h": [0.22, 0.24], "d": [0.20, 0.22], "hang": 1.50, "bump": false, "plain": true},
	# ---- the lobby
	{"id": "ho_counter", "n": "front desk", "k": "ho_counter", "g": ["ho_counter", "ho_anycounter"], "w": [2.30, 3.20], "h": [1.08, 1.12], "d": [0.78, 0.86], "lb": 90, "plain": true},
	{"id": "ho_counter_small", "n": "front desk", "k": "ho_counter", "g": ["ho_countersmall", "ho_anycounter"], "w": [1.50, 1.90], "h": [1.06, 1.10], "d": [0.70, 0.76], "lb": 60, "plain": true},
	{"id": "ho_keys", "n": "key board", "k": "ho_keys", "g": ["ho_keys"], "w": [0.80, 1.20], "h": [0.66, 0.80], "d": [0.05, 0.05], "hang": 1.20, "bump": false, "plain": true},
	{"id": "ho_name", "n": "name of the hotel", "k": "ho_name", "g": ["ho_name"], "w": [2.20, 3.00], "h": [0.20, 0.26], "d": [0.05, 0.05], "hang": 2.12, "plain": true},
	{"id": "ho_leaflets", "n": "brochure rack", "k": "ho_leaflets", "g": ["ho_leaflets"], "w": [0.66, 0.90], "h": [1.50, 1.62], "d": [0.34, 0.38], "plain": true},
	{"id": "ho_fire", "n": "stone fireplace", "k": "ho_fire", "g": ["ho_fire"], "w": [2.20, 2.60], "h": [2.30, 2.40], "d": [1.00, 1.05], "own": true, "plain": true},
	# ---- breakfast, dining, the bar
	{"id": "ho_buffet", "n": "breakfast counter", "k": "ho_buffet", "g": ["ho_buffet"], "w": [2.10, 3.10], "h": [0.92, 0.94], "d": [0.62, 0.66], "tall": 1.40, "lb": 90, "plain": true},
	{"id": "ho_table", "n": "breakfast table", "k": "ho_table", "g": ["ho_table"], "w": [0.80, 0.95], "h": [0.74, 0.76], "d": [0.80, 0.95], "plain": true},
	{"id": "ho_table_cloth", "n": "dining table", "k": "ho_table", "g": ["ho_tablecloth"], "w": [0.92, 1.05], "h": [0.75, 0.77], "d": [0.92, 1.05], "cloth": true, "plain": true},
	{"id": "ho_bar", "n": "hotel bar", "k": "ho_bar", "g": ["ho_bar"], "w": [2.40, 4.20], "h": [2.06, 2.12], "d": [2.00, 2.20], "own": true, "tall": 1.1, "lb": 120, "plain": true},
	# ---- behind the scenes
	{"id": "ho_ice", "n": "ice machine", "k": "ho_ice", "g": ["ho_ice"], "w": [0.72, 0.80], "h": [1.62, 1.72], "d": [0.72, 0.78], "lb": 60, "plain": true},
	{"id": "ho_cart", "n": "housekeeping cart", "k": "ho_cart", "g": ["ho_cart"], "w": [1.10, 1.26], "h": [0.98, 1.06], "d": [0.50, 0.54], "lb": 60, "plain": true},
	# ---- the pools
	{"id": "ho_lounger", "n": "pool lounger", "k": "ho_lounger", "g": ["ho_lounger"], "w": [0.62, 0.68], "h": [0.72, 0.80], "d": [1.86, 1.94], "solid_h": 0.36, "plain": true},
	{"id": "ho_pool", "n": "swimming pool", "k": "ho_pool", "g": ["ho_pool"], "w": [4.40, 9.00], "h": [0.34, 0.36], "d": [2.80, 5.00], "own": true, "plain": true},
	{"id": "ho_tub", "n": "hot tub", "k": "ho_tub", "g": ["ho_tub"], "w": [2.10, 2.40], "h": [0.50, 0.55], "d": [2.10, 2.40], "own": true, "plain": true},
	{"id": "ho_slide", "n": "water slide", "k": "ho_slide", "g": ["ho_slide"], "w": [5.20, 6.40], "h": [4.20, 5.00], "d": [7.00, 8.60], "own": true, "plain": true},
	# ---- the casino
	{"id": "ho_slots", "n": "slot machines", "k": "ho_slots", "g": ["ho_slots"], "w": [2.96, 4.44], "h": [1.78, 1.84], "d": [1.32, 1.36], "own": true, "lb": 20, "plain": true},
	{"id": "ho_cards", "n": "blackjack table", "k": "ho_cards", "g": ["ho_cards"], "w": [1.90, 2.05], "h": [0.96, 0.98], "d": [1.60, 1.66], "own": true, "plain": true},
	{"id": "ho_roulette", "n": "roulette table", "k": "ho_roulette", "g": ["ho_roulette"], "w": [2.60, 2.90], "h": [0.88, 0.92], "d": [1.30, 1.40], "plain": true},
	{"id": "ho_cage", "n": "cashier's cage", "k": "ho_cage", "g": ["ho_cage"], "w": [2.60, 3.80], "h": [2.30, 2.36], "d": [1.30, 1.50], "own": true, "lb": 120, "plain": true},
	# ---- the ballroom
	{"id": "ho_round", "n": "banquet table", "k": "ho_round", "g": ["ho_round"], "w": [2.70, 2.86], "h": [0.75, 0.76], "d": [2.70, 2.86], "own": true, "plain": true},
	{"id": "ho_dance", "n": "dance floor", "k": "ho_dance", "g": ["ho_dance"], "w": [4.60, 6.40], "h": [0.017, 0.017], "d": [3.70, 5.50], "bump": false, "shade": false, "plain": true},
	# ---- signs
	{"id": "ho_sign_rules", "n": "notice", "k": "ho_sign", "g": ["ho_signroom"], "w": [0.24, 0.28], "h": [0.32, 0.36], "d": [0.008, 0.008], "hang": 1.45, "plate": true, "text": [["CHECKOUT", "11 AM", "NO", "EXCUSES"], ["PLEASE", "DO NOT", "FRY FISH", "IN ROOM"], ["QUIET", "AFTER 10", "OR ELSE"], ["DO NOT", "FEED", "THE", "ZOMBIES"], ["TOWELS", "ARE NOT", "GIFTS"]], "plain": true, "item": 0.3},
	{"id": "ho_sign_breakfast", "n": "breakfast sign", "k": "ho_sign", "g": ["ho_signbreakfast"], "w": [1.10, 1.30], "h": [0.34, 0.40], "d": [0.02, 0.02], "hang": 1.75, "text": [["BREAKFAST", "6 TO 9:30"], ["FREE WAFFLES", "ONE PER GUEST"], ["BREAKFAST", "NO REFILLS"]], "plain": true, "item": 3},
	{"id": "ho_sign_pool", "n": "pool rules", "k": "ho_sign", "g": ["ho_signpool"], "w": [0.62, 0.72], "h": [0.72, 0.82], "d": [0.012, 0.012], "hang": 1.20, "plate": true, "text": [["POOL RULES", "NO RUNNING", "NO DIVING", "NO GLASS", "NO BITING"], ["NO", "LIFEGUARD", "ON DUTY", "GOOD LUCK"]], "plain": true, "item": 3},
	{"id": "ho_sign_ice", "n": "sign", "k": "ho_sign", "g": ["ho_signice"], "w": [0.44, 0.52], "h": [0.20, 0.24], "d": [0.012, 0.012], "hang": 1.80, "text": [["ICE", "VENDING"], ["ICE", "AND STUFF"]], "plain": true, "item": 1},
	{"id": "ho_sign_way", "n": "direction sign", "k": "ho_sign", "g": ["ho_signway"], "w": [0.56, 0.66], "h": [0.30, 0.36], "d": [0.012, 0.012], "hang": 1.45, "text": [["ROOMS", "THIS WAY"], ["ELEVATOR", "OUT OF", "ORDER"], ["POOL", "GYM", "REGRET"], ["VENDING", "ICE", "EXIT"]], "plain": true, "item": 1},
	{"id": "ho_sign_casino", "n": "casino sign", "k": "ho_sign", "g": ["ho_signcasino"], "w": [2.00, 2.60], "h": [0.50, 0.60], "d": [0.04, 0.04], "hang": 1.80, "text": [["JACKPOT", "ALMOST"], ["LOOSEST SLOTS", "IN THE COUNTY"], ["THE HOUSE", "ALWAYS WINS"], ["WINNERS", "CIRCLE"]], "plain": true},
]
