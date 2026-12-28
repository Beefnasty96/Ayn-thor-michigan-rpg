class_name FurnitureCapitol
extends RefCounted
## What stands only in the State Capitol: the desks and chairs of its two chambers, the committees' tables, the judges'
## chairs, display cases, reading tables. The keys are explained in FurnitureCatalog. Built by CapitolMaker, set out by
## CapitolFurnish.

const DESIGNS := [
	# ---- the chambers
	{"id": "cp_desk2", "n": "legislators' desk", "k": "cp_desk", "g": ["capitol"], "seats": 2, "w": [1.86, 1.86], "h": [0.78, 0.78], "d": [0.66, 0.66], "lb": 60, "tall": 1.05, "plain": true},
	{"id": "cp_desk1", "n": "senator's desk", "k": "cp_desk", "g": ["capitol"], "seats": 1, "w": [1.10, 1.10], "h": [0.78, 0.78], "d": [0.66, 0.66], "lb": 45, "tall": 1.05, "plain": true},
	{"id": "cp_chair", "n": "legislator's chair", "k": "cp_chair", "g": ["capitol"], "w": [0.62, 0.62], "h": [1.08, 1.08], "d": [0.62, 0.62], "plain": true, "solid_h": 0.5},
	{"id": "cp_seat", "n": "padded chair for the audience", "k": "guest_chair", "type": "stack", "pad": true, "shells": ["black_plastic"], "g": ["capitol"], "w": [0.50, 0.50], "h": [0.84, 0.84], "d": [0.54, 0.54], "solid_h": 0.46, "item": 16},
	{"id": "cp_highchair", "n": "judge's chair", "k": "cp_highchair", "g": ["capitol"], "w": [0.70, 0.70], "h": [1.50, 1.50], "d": [0.68, 0.68], "plain": true, "solid_h": 1.0},
	{"id": "cp_speaker", "n": "things on the high desk", "k": "cp_speaker", "g": ["capitol"], "w": [1.20, 1.20], "h": [0.10, 0.10], "d": [0.45, 0.45], "plain": true, "on": true, "bump": false, "shade": false},
	{"id": "cp_page", "n": "pages' bench", "k": "cp_bench", "g": ["capitol"], "w": [1.50, 1.50], "h": [0.98, 0.98], "d": [0.52, 0.52], "plain": true, "solid_h": 0.5},
	# ---- committees and the court
	{"id": "cp_dais", "n": "committee table", "k": "cp_dais", "g": ["capitol"], "w": [1.60, 1.60], "h": [0.78, 0.78], "d": [0.74, 0.74], "lb": 25, "tall": 1.05, "plain": true},
	{"id": "cp_witness", "n": "witness table", "k": "cp_table", "g": ["capitol"], "mics": 2, "w": [1.80, 1.80], "h": [0.76, 0.76], "d": [0.80, 0.80], "lb": 15, "tall": 1.0, "plain": true},
	{"id": "cp_counsel", "n": "counsel table", "k": "cp_table", "g": ["capitol"], "mics": 1, "w": [2.10, 2.10], "h": [0.76, 0.76], "d": [1.00, 1.00], "lb": 20, "tall": 1.0, "plain": true},
	{"id": "cp_pew", "n": "courtroom bench", "k": "cp_pew", "g": ["capitol"], "w": [2.40, 3.40], "h": [1.00, 1.00], "d": [0.60, 0.60], "plain": true, "solid_h": 0.6},
	# ---- halls
	{"id": "cp_bench", "n": "walnut hall bench", "k": "cp_bench", "g": ["capitol"], "w": [1.90, 1.90], "h": [1.05, 1.05], "d": [0.58, 0.58], "plain": true, "solid_h": 0.5},
	{"id": "cp_bust", "n": "bronze bust", "k": "cp_bust", "g": ["capitol"], "w": [0.52, 0.52], "h": [1.78, 1.78], "d": [0.52, 0.52], "plain": true},
	{"id": "cp_rope", "n": "rope barrier", "k": "cp_rope", "g": ["capitol"], "w": [1.60, 1.60], "h": [0.98, 0.98], "d": [0.32, 0.32], "plain": true, "bump": false},
	{"id": "cp_scanner", "n": "metal detector", "k": "cp_scanner", "g": ["capitol"], "w": [1.24, 1.24], "h": [2.20, 2.20], "d": [0.62, 0.62], "plain": true, "bump": false},
	{"id": "cp_guard", "n": "guards' table", "k": "cp_guard", "g": ["capitol"], "w": [1.80, 1.80], "h": [0.84, 0.84], "d": [0.70, 0.70], "lb": 45, "tall": 1.10, "plain": true},
	{"id": "cp_info", "n": "information desk", "k": "cp_info", "g": ["capitol"], "w": [3.20, 3.20], "h": [1.08, 1.08], "d": [0.90, 0.90], "lb": 90, "tall": 1.35, "plain": true},
	# ---- exhibits
	{"id": "cp_case", "n": "display case", "k": "cp_case", "g": ["capitol"], "w": [1.50, 1.70], "h": [1.12, 1.12], "d": [0.80, 0.80], "lb": 35, "round": true, "plain": true},
	{"id": "cp_tallcase", "n": "tall display case", "k": "cp_tallcase", "g": ["capitol"], "w": [1.20, 1.20], "h": [2.15, 2.15], "d": [0.70, 0.70], "lb": 50, "plain": true},
	{"id": "cp_model", "n": "model of the Capitol", "k": "cp_model", "g": ["capitol"], "w": [2.20, 2.20], "h": [2.05, 2.05], "d": [1.50, 1.50], "lb": 20, "round": true, "plain": true},
	{"id": "cp_drum", "n": "army drum and rifles", "k": "cp_drum", "g": ["capitol"], "w": [1.20, 1.20], "h": [1.45, 1.45], "d": [1.20, 1.20], "lb": 8, "round": true, "plain": true},
	# ---- the library, the governor, the press
	{"id": "cp_reading", "n": "reading table", "k": "cp_reading", "g": ["capitol"], "w": [2.60, 2.60], "h": [0.77, 0.77], "d": [1.15, 1.15], "lb": 20, "tall": 1.15, "round": true, "plain": true},
	{"id": "cp_stack", "n": "library stack", "k": "cp_stack", "g": ["capitol"], "w": [2.40, 2.40], "h": [2.15, 2.15], "d": [0.62, 0.62], "lb": 480, "round": true, "plain": true},
	{"id": "cp_books", "n": "law books", "k": "cp_books", "g": ["capitol"], "w": [1.80, 1.80], "h": [2.30, 2.30], "d": [0.36, 0.36], "lb": 380, "plain": true},
	{"id": "cp_globe", "n": "globe", "k": "cp_globe", "g": ["capitol"], "w": [0.86, 0.86], "h": [1.18, 1.18], "d": [0.86, 0.86], "plain": true, "round": true, "item": 30},
	{"id": "cp_camera", "n": "television camera", "k": "cp_camera", "g": ["capitol"], "w": [0.80, 0.80], "h": [1.62, 1.62], "d": [0.80, 0.80], "lb": 6, "plain": true, "solid_h": 1.3},
	{"id": "cp_pressdesk", "n": "press desk", "k": "cp_pressdesk", "g": ["capitol"], "w": [1.30, 1.30], "h": [0.76, 0.76], "d": [0.66, 0.66], "lb": 40, "tall": 1.10, "plain": true},
	{"id": "cp_phones", "n": "row of telephone booths", "k": "cp_phones", "g": ["capitol"], "w": [2.10, 2.10], "h": [2.25, 2.25], "d": [0.80, 0.80], "lb": 4, "plain": true},
]
