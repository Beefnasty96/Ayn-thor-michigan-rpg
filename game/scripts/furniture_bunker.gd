class_name FurnitureBunker
extends RefCounted
## What only stands in hidden bunkers (see Bunkers and BunkerFurnish): bunks, rations, water, rifles, a radio, the
## generator and the air filter. Fields as in FurnitureCatalog. The rest comes from the lists for homes and basements.

const DESIGNS := [
	{"id": "bk_bunk", "n": "bunk bed", "k": "bunk_bed", "g": ["bk_bunk"], "w": [1.96, 2.02], "h": [1.66, 1.76], "d": [0.82, 0.90], "fin": ["green_steel", "grey_steel", "black_steel"], "plain": true},
	{"id": "bk_footlocker", "n": "footlocker", "k": "chest", "g": ["bk_locker"], "w": [0.78, 0.86], "h": [0.34, 0.42], "d": [0.40, 0.46], "face": "straps", "handles": true, "fin": ["green_steel", "olive", "black_steel"], "plain": true, "lb": 120},
	{"id": "bk_wall_locker", "n": "steel locker", "k": "case", "g": ["bk_locker", "bk_tall"], "w": [0.60, 0.90], "h": [1.78, 1.88], "d": [0.44, 0.50], "lay": "C", "style": ["office"], "lb": 210},
	{"id": "bk_rations", "n": "rack of rations", "k": "rations", "g": ["bk_rations"], "w": [1.10, 1.70], "h": [1.80, 1.98], "d": [0.42, 0.50], "levels": 5, "fin": ["grey_steel", "green_steel", "galvanized"], "plain": true, "lb": 520},
	{"id": "bk_buckets", "n": "buckets of food", "k": "food_buckets", "g": ["bk_buckets"], "w": [0.66, 1.30], "h": [0.74, 0.75], "d": [0.32, 0.34], "fin": ["white_plastic"], "plain": true},
	{"id": "bk_water", "n": "water drums", "k": "drums", "g": ["bk_water"], "w": [1.18, 1.22], "h": [0.90, 0.94], "d": [0.58, 0.60], "count": 2, "fin": ["blue_plastic"], "plain": true, "lb": 60},
	{"id": "bk_water_one", "n": "water drum", "k": "drums", "g": ["bk_water"], "w": [0.58, 0.60], "h": [0.90, 0.94], "d": [0.58, 0.60], "count": 1, "fin": ["blue_plastic"], "plain": true, "lb": 30},
	{"id": "bk_fuel", "n": "fuel drums", "k": "drums", "g": ["bk_fuel"], "w": [1.18, 1.22], "h": [0.88, 0.90], "d": [0.58, 0.60], "count": 2, "steel": true, "fin": ["red_steel", "green_steel", "rusty_steel"], "plain": true},
	{"id": "bk_guns", "n": "gun rack", "k": "gun_rack", "g": ["bk_guns"], "w": [1.00, 1.50], "h": [1.42, 1.55], "d": [0.34, 0.38], "fin": ["green_steel", "old_oak", "raw_pine", "black_steel"], "plain": true, "lb": 160},
	{"id": "bk_ammo", "n": "ammunition cans", "k": "ammo_cans", "g": ["bk_ammo"], "w": [0.72, 1.05], "h": [0.42, 0.62], "d": [0.30, 0.34], "fin": ["green_steel", "olive"], "plain": true, "lb": 180},
	{"id": "bk_ammo_crate", "n": "ammunition crate", "k": "crate", "g": ["bk_ammo"], "w": [0.62, 0.80], "h": [0.30, 0.38], "d": [0.36, 0.44], "fin": ["raw_pine", "olive", "old_pine"], "plain": true, "lb": 110},
	{"id": "bk_radio", "n": "radio desk", "k": "radio_desk", "g": ["bk_radio"], "w": [1.35, 1.65], "h": [0.75, 0.76], "d": [0.66, 0.74], "tall": 1.36, "fin": ["green_steel", "grey_steel"], "plain": true, "lb": 80},
	{"id": "bk_generator", "n": "generator", "k": "generator", "g": ["bk_generator"], "w": [1.50, 1.80], "h": [1.05, 1.20], "d": [0.72, 0.82], "fin": ["green_steel", "yellow_steel", "grey_steel"], "plain": true},
	{"id": "bk_filter", "n": "air filter with a crank", "k": "air_filter", "g": ["bk_filter"], "w": [0.62, 0.72], "h": [1.50, 1.62], "d": [0.52, 0.60], "fin": ["grey_steel", "green_steel", "beige_steel"], "plain": true},
	{"id": "bk_batteries", "n": "battery bank", "k": "batteries", "g": ["bk_batteries"], "w": [1.10, 1.50], "h": [1.05, 1.15], "d": [0.38, 0.44], "fin": ["black_steel", "grey_steel"], "plain": true},
	{"id": "bk_map", "n": "wall map", "k": "wall_map", "g": ["bk_wall"], "w": [0.95, 1.20], "h": [0.95, 1.20], "d": [0.02, 0.02], "hang": 1.00, "fin": ["raw_pine"], "plain": true, "item": 3},
	{"id": "bk_table", "n": "folding table", "k": "camp_table", "g": ["bk_table"], "w": [1.20, 1.55], "h": [0.72, 0.75], "d": [0.62, 0.74], "fin": ["green_steel", "grey_steel", "beige_steel"], "plain": true, "item": 30},
	{"id": "bk_bench", "n": "bench", "k": "camp_bench", "g": ["bk_bench"], "w": [1.00, 1.30], "h": [0.44, 0.46], "d": [0.30, 0.34], "fin": ["raw_pine", "old_pine", "green_steel"], "plain": true, "item": 18},
]
