class_name FurnitureSpeedball
extends RefCounted
## What a Speedball gas station has in its shop and at its pumps (some of the rest comes from
## FurnitureAllMart, in Speedball's colors). The keys are explained in FurnitureCatalog. Built by
## SpeedballMaker, set out by SpeedballFloor and SpeedballExterior.

const DESIGNS := [
	# ---- the counter
	{"id": "s_till", "n": "checkout counter", "k": "sb_counter", "g": ["sb_counter"], "w": [1.60, 1.60], "h": [1.04, 1.04], "d": [0.68, 0.68], "lb": 60, "top": "till", "tall": 1.45, "round": true, "plain": true},
	{"id": "s_scratch", "n": "scratch ticket counter", "k": "sb_counter", "g": ["sb_counter"], "w": [1.60, 1.60], "h": [1.04, 1.04], "d": [0.68, 0.68], "lb": 45, "top": "scratch", "tall": 1.45, "round": true, "plain": true},
	{"id": "s_impulse", "n": "counter full of small things", "k": "sb_counter", "g": ["sb_counter"], "w": [1.60, 1.60], "h": [1.04, 1.04], "d": [0.68, 0.68], "lb": 60, "top": "small", "tall": 1.35, "round": true, "plain": true},
	{"id": "s_smokes", "n": "cigarette cabinet", "k": "sb_smokes", "g": ["sb_counter"], "w": [1.60, 1.60], "h": [2.10, 2.10], "d": [0.42, 0.42], "lb": 70, "plain": true},
	{"id": "s_safe", "n": "drop safe", "k": "sb_safe", "g": ["sb_counter"], "w": [0.50, 0.55], "h": [0.90, 1.00], "d": [0.50, 0.50], "lb": 40, "plain": true},
	# ---- drinks and hot-ish food
	{"id": "s_coffeebar", "n": "hot bean water bar", "k": "sb_coffeebar", "g": ["sb_hot"], "w": [2.30, 2.50], "h": [0.92, 0.92], "d": [0.72, 0.72], "lb": 80, "tall": 1.50, "plain": true},
	{"id": "s_slush", "n": "brain freeze machine", "k": "sb_slush", "g": ["sb_hot"], "w": [1.15, 1.25], "h": [0.92, 0.92], "d": [0.72, 0.72], "lb": 60, "tall": 1.70, "plain": true},
	{"id": "s_roller", "n": "hot dog roller", "k": "sb_roller", "g": ["sb_hot"], "w": [1.15, 1.25], "h": [0.92, 0.92], "d": [0.72, 0.72], "lb": 45, "tall": 1.40, "plain": true},
	{"id": "s_hotcase", "n": "warm food case", "k": "sb_hotcase", "g": ["sb_hot"], "w": [0.90, 1.00], "h": [0.92, 0.92], "d": [0.72, 0.72], "lb": 40, "tall": 1.65, "plain": true},
	{"id": "s_donuts", "n": "donut case", "k": "sb_donuts", "g": ["sb_hot"], "w": [0.85, 1.00], "h": [1.50, 1.55], "d": [0.62, 0.62], "lb": 25, "plain": true},
	{"id": "s_nachos", "n": "nacho and condiment stand", "k": "sb_nachos", "g": ["sb_hot"], "w": [1.15, 1.25], "h": [0.92, 0.92], "d": [0.72, 0.72], "lb": 50, "tall": 1.40, "plain": true},
	{"id": "s_fountain", "n": "soda fountain", "k": "sb_fountain", "g": ["sb_hot"], "w": [1.50, 1.70], "h": [0.92, 0.92], "d": [0.72, 0.72], "lb": 80, "tall": 1.70, "plain": true},
	{"id": "s_microwave", "n": "microwave stand", "k": "sb_microwave", "g": ["sb_hot"], "w": [0.75, 0.85], "h": [0.92, 0.92], "d": [0.65, 0.65], "lb": 35, "tall": 1.25, "plain": true},
	# ---- cold
	{"id": "s_cooler", "n": "cold drinks", "k": "am_glasscase", "g": ["sb_cold"], "w": [1.50, 2.40], "h": [2.10, 2.10], "d": [0.85, 0.85], "lb": 380, "plain": true},
	{"id": "s_beer", "n": "beer cooler", "k": "am_glasscase", "g": ["sb_cold"], "w": [1.50, 2.40], "h": [2.10, 2.10], "d": [0.85, 0.85], "lb": 380, "plain": true},
	{"id": "s_cooler1", "n": "small drinks cooler", "k": "am_glasscase", "g": ["sb_cold"], "w": [0.75, 0.80], "h": [1.95, 2.05], "d": [0.72, 0.72], "lb": 120, "narrow": true, "plain": true},
	{"id": "s_icecream", "n": "ice cream chest", "k": "sb_icecream", "g": ["sb_cold"], "w": [1.10, 1.30], "h": [0.92, 0.96], "d": [0.66, 0.66], "lb": 90, "plain": true},
	{"id": "s_barrel", "n": "barrel of iced drinks", "k": "sb_barrel", "g": ["sb_cold"], "w": [0.66, 0.70], "h": [0.90, 0.95], "d": [0.66, 0.70], "lb": 70, "round": true, "plain": true},
	# ---- shelves and racks
	{"id": "s_gondola", "n": "snack shelf", "k": "am_shelf", "g": ["sb_shelf"], "w": [2.40, 2.40], "h": [1.36, 1.44], "d": [0.42, 0.42], "lb": 160, "plain": true},
	{"id": "s_shelf1", "n": "small store shelf", "k": "am_shelf", "g": ["sb_shelf"], "w": [1.15, 1.25], "h": [1.36, 1.44], "d": [0.42, 0.42], "lb": 80, "plain": true},
	{"id": "s_lowshelf", "n": "low shelf", "k": "am_shelf", "g": ["sb_shelf"], "w": [1.15, 1.25], "h": [0.95, 1.00], "d": [0.40, 0.40], "lb": 60, "plain": true},
	{"id": "s_cap", "n": "end display", "k": "am_endcap", "g": ["sb_shelf"], "w": [0.84, 0.84], "h": [1.36, 1.44], "d": [0.42, 0.42], "lb": 60, "plain": true},
	{"id": "s_gadgets", "n": "phone charger rack", "k": "am_peg", "g": ["sb_shelf"], "w": [0.90, 1.10], "h": [1.65, 1.75], "d": [0.40, 0.40], "lb": 25, "plain": true},
	{"id": "s_jerky", "n": "jerky rack", "k": "sb_jerky", "g": ["sb_shelf"], "w": [0.60, 0.75], "h": [1.55, 1.70], "d": [0.42, 0.42], "lb": 30, "plain": true},
	{"id": "s_shades", "n": "sunglasses rack", "k": "sb_shades", "g": ["sb_shelf"], "w": [0.46, 0.52], "h": [1.65, 1.75], "d": [0.46, 0.52], "lb": 8, "round": true, "plain": true},
	{"id": "s_trees", "n": "air freshener rack", "k": "sb_trees", "g": ["sb_shelf"], "w": [0.44, 0.50], "h": [1.55, 1.70], "d": [0.44, 0.50], "lb": 6, "round": true, "plain": true},
	{"id": "s_maps", "n": "road map rack", "k": "wj_magazines", "g": ["sb_shelf"], "w": [0.80, 1.00], "h": [1.40, 1.50], "d": [0.42, 0.42], "lb": 35, "plain": true},
	{"id": "s_papers", "n": "newspaper rack", "k": "sb_papers", "g": ["sb_shelf"], "w": [0.75, 0.95], "h": [0.95, 1.05], "d": [0.42, 0.42], "lb": 40, "plain": true},
	{"id": "s_beerstack", "n": "stack of beer", "k": "am_stack", "g": ["sb_shelf"], "w": [0.95, 1.10], "h": [0.95, 1.30], "d": [0.80, 0.95], "lb": 250, "round": true, "plain": true},
	{"id": "s_caps", "n": "hat rack", "k": "sb_caps", "g": ["sb_shelf"], "w": [0.60, 0.70], "h": [1.60, 1.70], "d": [0.42, 0.42], "lb": 10, "plain": true},
	# ---- machines
	{"id": "s_lottery", "n": "lottery machine", "k": "sb_lottery", "g": ["sb_front"], "w": [0.80, 0.90], "h": [1.80, 1.90], "d": [0.60, 0.65], "lb": 15, "plain": true},
	{"id": "s_atm", "n": "cash machine", "k": "sb_atm", "g": ["sb_front"], "w": [0.50, 0.58], "h": [1.45, 1.55], "d": [0.52, 0.58], "lb": 12, "plain": true},
	{"id": "s_slots", "n": "definitely not a slot machine", "k": "sb_slots", "g": ["sb_front"], "w": [0.62, 0.68], "h": [1.65, 1.75], "d": [0.62, 0.66], "lb": 10, "plain": true},
	# ---- outside
	{"id": "s_firewood", "n": "firewood rack", "k": "sb_firewood", "g": ["sb_out"], "w": [1.60, 2.00], "h": [1.40, 1.50], "d": [0.60, 0.60], "lb": 300, "plain": true},
	{"id": "s_propane", "n": "propane cage", "k": "sb_propane", "g": ["sb_out"], "w": [1.50, 1.90], "h": [1.65, 1.75], "d": [0.70, 0.75], "lb": 340, "plain": true},
	{"id": "s_icebox", "n": "ice chest", "k": "sb_icebox", "g": ["sb_out"], "w": [1.60, 1.90], "h": [1.85, 1.95], "d": [0.85, 0.85], "lb": 260, "plain": true},
	{"id": "s_washer", "n": "stack of washer fluid", "k": "am_stack", "g": ["sb_out"], "w": [1.10, 1.20], "h": [1.10, 1.30], "d": [0.95, 1.05], "lb": 400, "round": true, "plain": true},
	{"id": "s_air", "n": "air machine", "k": "sb_air", "g": ["sb_out"], "w": [0.55, 0.60], "h": [1.45, 1.50], "d": [0.42, 0.45], "lb": 8, "plain": true},
	{"id": "s_trash", "n": "trash can and squeegee", "k": "sb_trash", "g": ["sb_out"], "w": [0.52, 0.52], "h": [1.15, 1.15], "d": [0.52, 0.52], "lb": 25, "round": true, "plain": true},
	{"id": "s_pump", "n": "gas pump", "k": "sb_pump", "g": ["sb_out"], "w": [0.90, 0.90], "h": [2.15, 2.15], "d": [0.56, 0.56], "round": true, "plain": true},
]
