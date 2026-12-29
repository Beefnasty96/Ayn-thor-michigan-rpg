class_name FurnitureDealer
extends RefCounted
## What stands in a car dealership and nowhere else: designs of FurnitureCatalog (which explains the keys), built by DealerMaker,
## set out by DealerFurnish. Hoists, tires and the coffee are Vulvalean's, desks and chairs any office's.

const DESIGNS := [
	{"id": "dl_counter", "n": "reception desk", "k": "dl_counter", "g": ["dl_counter"], "w": [2.10, 3.00], "h": [1.08, 1.12], "d": [0.72, 0.80], "lb": 80, "plain": true},
	{"id": "dl_counter_small", "n": "sales counter", "k": "dl_counter", "g": ["dl_countersmall"], "w": [1.40, 1.70], "h": [1.04, 1.08], "d": [0.62, 0.68], "lb": 60, "plain": true},
	{"id": "dl_partscounter", "n": "parts counter", "k": "dl_partscounter", "g": ["dl_partscounter"], "w": [1.70, 2.60], "h": [1.02, 1.06], "d": [0.62, 0.70], "lb": 120, "plain": true},
	{"id": "dl_emblem", "n": "emblem", "k": "dl_emblem", "g": ["dl_emblem"], "w": [0.90, 1.20], "h": [0.90, 1.20], "d": [0.09, 0.10], "hang": 1.50, "plain": true},
	{"id": "dl_name", "n": "name of the dealership", "k": "dl_name", "g": ["dl_name"], "w": [2.20, 3.00], "h": [0.26, 0.32], "d": [0.05, 0.05], "hang": 2.15, "plain": true},
	{"id": "dl_poster", "n": "poster", "k": "dl_poster", "g": ["dl_poster"], "w": [0.80, 0.96], "h": [1.10, 1.30], "d": [0.03, 0.03], "hang": 1.00, "bump": false, "plain": true, "item": 4},
	{"id": "dl_price", "n": "price sign", "k": "dl_price", "g": ["dl_price"], "w": [0.72, 0.82], "h": [1.42, 1.56], "d": [0.50, 0.56], "plain": true, "item": 9},
	{"id": "dl_rims", "n": "wall of rims", "k": "dl_rims", "g": ["dl_rims"], "w": [1.90, 2.60], "h": [1.46, 1.50], "d": [0.15, 0.15], "hang": 0.72, "plain": true},
	{"id": "dl_paints", "n": "paint samples", "k": "dl_paints", "g": ["dl_paints"], "w": [1.10, 1.30], "h": [0.84, 0.94], "d": [0.04, 0.04], "hang": 1.10, "bump": false, "plain": true, "item": 12},
	{"id": "dl_balloons", "n": "balloons", "k": "dl_balloons", "g": ["dl_balloons"], "w": [0.62, 0.72], "h": [1.80, 2.05], "d": [0.62, 0.72], "bump": false, "plain": true, "item": 1},
	{"id": "dl_rope", "n": "velvet rope", "k": "dl_rope", "g": ["dl_rope"], "w": [1.60, 2.10], "h": [0.96, 1.00], "d": [0.30, 0.30], "plain": true, "item": 30},
	{"id": "dl_wheel", "n": "prize wheel", "k": "dl_wheel", "g": ["dl_fun"], "w": [1.10, 1.24], "h": [1.95, 2.05], "d": [0.42, 0.48], "plain": true},
	{"id": "dl_gong", "n": "sales gong", "k": "dl_gong", "g": ["dl_fun"], "w": [1.10, 1.30], "h": [1.62, 1.72], "d": [0.44, 0.50], "plain": true},
	{"id": "dl_popcorn", "n": "popcorn cart", "k": "dl_popcorn", "g": ["dl_fun"], "w": [0.66, 0.74], "h": [1.66, 1.74], "d": [0.52, 0.58], "plain": true, "lb": 20},
	{"id": "dl_ride", "n": "kiddie ride", "k": "dl_ride", "g": ["dl_fun"], "w": [1.30, 1.45], "h": [0.96, 1.00], "d": [0.70, 0.76], "plain": true},
	{"id": "dl_tube", "n": "tube man", "k": "dl_tube", "g": ["dl_fun"], "w": [1.30, 1.40], "h": [2.45, 2.60], "d": [0.66, 0.72], "plain": true},
	{"id": "dl_awards", "n": "trophy shelf", "k": "dl_awards", "g": ["dl_awards"], "w": [0.90, 1.30], "h": [1.80, 1.95], "d": [0.28, 0.32], "plain": true},
	{"id": "dl_print", "n": "fine print", "k": "dl_print", "g": ["dl_print"], "w": [0.42, 0.46], "h": [0.40, 1.20], "d": [0.34, 0.38], "plain": true},
	{"id": "dl_organs", "n": "cooler", "k": "dl_organs", "g": ["dl_organs"], "w": [0.62, 0.70], "h": [0.38, 0.42], "d": [0.36, 0.40], "plain": true, "lb": 40},
	{"id": "dl_keys", "n": "key board", "k": "dl_keys", "g": ["dl_keys"], "w": [0.80, 1.20], "h": [0.62, 0.72], "d": [0.09, 0.09], "hang": 1.20, "bump": false, "plain": true, "lb": 8},
	{"id": "dl_board", "n": "sales board", "k": "dl_board", "g": ["dl_board"], "w": [1.10, 1.50], "h": [0.86, 0.96], "d": [0.03, 0.03], "hang": 1.10, "bump": false, "plain": true, "item": 18},
	{"id": "dl_sign", "n": "sign", "k": "dl_sign", "g": ["dl_sign"], "w": [0.60, 0.72], "h": [0.34, 0.42], "d": [0.015, 0.015], "hang": 1.50, "bump": false, "plain": true, "item": 2},
	{"id": "dl_mascot", "n": "mascot", "k": "dl_mascot", "g": ["dl_mascot"], "w": [1.25, 1.35], "h": [1.95, 2.10], "d": [1.05, 1.15], "plain": true},
	{"id": "dl_mascot_small", "n": "mascot", "k": "dl_mascot", "g": ["dl_mascotsmall"], "w": [0.62, 0.70], "h": [1.25, 1.40], "d": [0.58, 0.64], "plain": true},
]
