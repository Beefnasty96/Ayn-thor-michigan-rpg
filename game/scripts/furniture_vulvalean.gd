class_name FurnitureVulvalean
extends RefCounted
## What only a mechanic has, for Vulvalean and The Family Steal Mechanic alike: hoists with cars on
## them, toolboxes, tire machines, the paint booth. The keys are explained in FurnitureCatalog, and:
##   own: the builder says itself what you bump into
##   on, goods, base, banks, chest, hutch, locker, rows, rims, till ...: see VulvaleanMaker
## Built by VulvaleanMaker, set out by VulvaleanFurnish.

const TRUNK := ["trunk"]

const DESIGNS := [
	# ---- hoists
	{"id": "v_twopost", "n": "two-post hoist", "k": "vv_twopost", "g": ["vv_lift"], "w": [3.60, 3.70], "h": [2.80, 2.86], "d": [5.40, 5.40], "own": true, "shade": false, "plain": true},
	{"id": "v_twopost_tall", "n": "two-post hoist", "k": "vv_twopost", "g": ["vv_lift"], "w": [3.60, 3.75], "h": [3.60, 3.75], "d": [5.40, 5.40], "own": true, "shade": false, "plain": true, "rare": 1.6},
	{"id": "v_fourpost", "n": "four-post hoist", "k": "vv_fourpost", "g": ["vv_lift"], "w": [3.30, 3.40], "h": [2.20, 2.30], "d": [5.60, 5.60], "own": true, "shade": false, "plain": true, "rare": 0.7},
	{"id": "v_inground", "n": "in-ground hoist", "k": "vv_inground", "g": ["vv_lift"], "w": [2.60, 2.70], "h": [1.80, 1.90], "d": [5.40, 5.40], "own": true, "shade": false, "plain": true, "rare": 0.6},
	{"id": "v_scissor", "n": "scissor hoist", "k": "vv_scissor", "g": ["vv_lift", "vv_lowlift"], "w": [3.00, 3.10], "h": [1.05, 1.05], "d": [5.40, 5.40], "own": true, "shade": false, "plain": true, "rare": 0.5},
	{"id": "v_align", "n": "wheel alignment rack", "k": "vv_fourpost", "low": true, "g": ["vv_align"], "w": [3.30, 3.40], "h": [1.55, 1.65], "d": [5.60, 5.60], "own": true, "shade": false, "plain": true},
	# ---- cars that stay on the ground
	{"id": "v_car", "n": "customer's car", "k": "vv_car", "g": ["vv_car"], "w": [2.10, 2.10], "h": [1.45, 1.45], "d": [5.30, 5.30], "lb": 400, "parts": TRUNK, "plain": true},
	{"id": "v_jacked", "n": "car on jack stands", "k": "vv_jacked", "g": ["vv_car"], "w": [2.10, 2.10], "h": [1.55, 1.55], "d": [5.30, 5.30], "lb": 400, "parts": TRUNK, "plain": true},
	{"id": "v_blocks", "n": "car on blocks", "k": "vv_blocks", "g": ["vv_oldcar"], "w": [2.10, 2.10], "h": [1.50, 1.50], "d": [5.30, 5.30], "lb": 400, "parts": TRUNK, "plain": true},
	{"id": "v_wreck", "n": "wrecked car", "k": "vv_wreck", "g": ["vv_wreck"], "w": [2.10, 2.10], "h": [1.45, 1.45], "d": [5.30, 5.30], "lb": 400, "parts": TRUNK, "plain": true},
	{"id": "v_masked", "n": "car ready for paint", "k": "vv_masked", "g": ["vv_masked"], "w": [2.10, 2.10], "h": [1.45, 1.45], "d": [5.30, 5.30], "plain": true},
	{"id": "v_frame", "n": "frame straightening rack", "k": "vv_frame", "g": ["vv_frame"], "w": [2.60, 2.70], "h": [2.35, 2.35], "d": [6.10, 6.10], "own": true, "plain": true},
	# ---- toolboxes
	{"id": "v_box_small", "n": "rolling toolbox", "k": "vv_toolbox", "g": ["vv_toolbox"], "w": [0.66, 0.78], "h": [0.94, 1.02], "d": [0.46, 0.52], "lb": 350, "plain": true},
	{"id": "v_box_chest", "n": "toolbox with top chest", "k": "vv_toolbox", "base": 0.92, "chest": true, "g": ["vv_toolbox"], "w": [0.66, 0.80], "h": [1.45, 1.56], "d": [0.46, 0.52], "lb": 550, "parts": ["bottom drawers", "top chest"], "share": 0.6, "plain": true, "rare": 1.5},
	{"id": "v_box_wide", "n": "two-bank toolbox", "k": "vv_toolbox", "banks": 2, "g": ["vv_toolbox"], "w": [1.05, 1.40], "h": [0.98, 1.08], "d": [0.58, 0.66], "lb": 900, "plain": true},
	{"id": "v_box_wide_chest", "n": "two-bank toolbox with top chest", "k": "vv_toolbox", "banks": 2, "base": 0.98, "chest": true, "g": ["vv_toolbox"], "w": [1.05, 1.35], "h": [1.52, 1.62], "d": [0.58, 0.64], "lb": 1200, "parts": ["bottom drawers", "top chest"], "share": 0.65, "plain": true},
	{"id": "v_box_triple", "n": "three-bank toolbox", "k": "vv_toolbox", "banks": 3, "g": ["vv_toolbox"], "w": [1.75, 2.10], "h": [1.04, 1.12], "d": [0.68, 0.74], "lb": 1800, "plain": true, "rare": 0.7},
	{"id": "v_box_hutch", "n": "toolbox with hutch", "k": "vv_toolbox", "banks": 2, "base": 1.02, "hutch": true, "g": ["vv_toolbox"], "w": [1.35, 1.60], "h": [1.95, 2.05], "d": [0.66, 0.74], "lb": 1500, "parts": ["drawers", "hutch"], "share": 0.75, "plain": true, "rare": 0.9},
	{"id": "v_box_king", "n": "master mechanic's toolbox", "k": "vv_toolbox", "banks": 3, "base": 1.05, "hutch": true, "locker": 0.55, "g": ["vv_toolbox"], "w": [2.50, 2.80], "h": [2.02, 2.12], "d": [0.70, 0.76], "lb": 2600, "parts": ["drawers", "hutch", "side locker"], "share": 0.6, "plain": true, "rare": 0.4},
	{"id": "v_box_locker", "n": "toolbox with side locker", "k": "vv_toolbox", "banks": 1, "locker": 0.42, "g": ["vv_toolbox"], "w": [1.10, 1.25], "h": [1.00, 1.10], "d": [0.52, 0.58], "lb": 700, "parts": ["drawers", "side locker"], "share": 0.7, "plain": true, "rare": 0.7},
	{"id": "v_box_old", "n": "old toolbox", "k": "vv_toolbox", "worn": true, "base": 0.88, "chest": true, "g": ["vv_toolbox"], "w": [0.62, 0.72], "h": [1.30, 1.42], "d": [0.42, 0.48], "lb": 450, "parts": ["bottom drawers", "top chest"], "share": 0.6, "plain": true, "rare": 0.8},
	{"id": "v_cart", "n": "tool cart", "k": "vv_cart", "g": ["vv_cart"], "w": [0.72, 0.88], "h": [0.88, 0.96], "d": [0.42, 0.50], "lb": 200, "plain": true},
	# ---- benches and what is on them
	{"id": "v_bench", "n": "mechanic's bench", "k": "vv_bench", "g": ["vv_bench"], "w": [1.60, 2.20], "h": [0.90, 0.95], "d": [0.64, 0.74], "tall": 1.85, "lb": 600, "plain": true},
	{"id": "v_bench_grinder", "n": "bench with grinder", "k": "vv_bench", "on": "grinder", "g": ["vv_bench"], "w": [1.50, 2.00], "h": [0.90, 0.95], "d": [0.62, 0.72], "tall": 1.85, "lb": 500, "plain": true},
	{"id": "v_bench_engine", "n": "engine bench", "k": "vv_bench", "on": "engine", "g": ["vv_bench"], "w": [1.80, 2.40], "h": [0.88, 0.92], "d": [0.72, 0.78], "tall": 1.75, "lb": 700, "plain": true, "rare": 0.8},
	{"id": "v_bench_alternators", "n": "parts bench", "k": "vv_bench", "on": "alternators", "g": ["vv_bench"], "w": [1.60, 2.20], "h": [0.90, 0.95], "d": [0.62, 0.72], "tall": 1.85, "lb": 500, "plain": true, "rare": 0.8},
	{"id": "v_bench_radio", "n": "bench with radio", "k": "vv_bench", "on": "radio", "g": ["vv_bench"], "w": [1.60, 2.10], "h": [0.90, 0.95], "d": [0.62, 0.72], "tall": 1.85, "lb": 500, "plain": true, "rare": 0.8},
	# ---- tires
	{"id": "v_tirestack", "n": "stack of tires", "k": "vv_tirestack", "g": ["vv_tires", "vv_floor"], "w": [0.62, 0.72], "h": [0.66, 1.38], "d": [0.62, 0.72], "lb": 20, "round": true, "plain": true},
	{"id": "v_wheelstack", "n": "stack of wheels", "k": "vv_tirestack", "rims": true, "g": ["vv_tires"], "w": [0.62, 0.70], "h": [0.66, 0.92], "d": [0.62, 0.70], "lb": 15, "round": true, "plain": true, "rare": 0.7},
	{"id": "v_tirerack", "n": "tire rack", "k": "vv_tirerack", "rows": 2, "g": ["vv_tirerack"], "w": [1.80, 2.40], "h": [1.55, 1.65], "d": [0.56, 0.62], "lb": 500, "plain": true},
	{"id": "v_tirerack_tall", "n": "tall tire rack", "k": "vv_tirerack", "rows": 3, "g": ["vv_tirerack"], "w": [2.00, 2.60], "h": [2.25, 2.35], "d": [0.58, 0.64], "lb": 750, "plain": true},
	{"id": "v_wheelrack", "n": "rack of wheels", "k": "vv_tirerack", "rows": 2, "rims": true, "g": ["vv_tirerack"], "w": [1.60, 2.20], "h": [1.55, 1.65], "d": [0.56, 0.62], "lb": 400, "plain": true, "rare": 0.5},
	{"id": "v_tireshow", "n": "new tires on show", "k": "vv_tireshow", "g": ["vv_tireshow"], "w": [1.50, 2.30], "h": [1.58, 1.62], "d": [0.34, 0.36], "lb": 200, "plain": true},
	{"id": "v_changer", "n": "tire changer", "k": "vv_changer", "g": ["vv_changer"], "w": [0.78, 0.86], "h": [1.70, 1.80], "d": [1.00, 1.10], "plain": true},
	{"id": "v_balancer", "n": "wheel balancer", "k": "vv_balancer", "g": ["vv_balancer"], "w": [1.10, 1.20], "h": [1.48, 1.48], "d": [0.80, 0.88], "lb": 40, "plain": true},
	{"id": "v_tirecage", "n": "tire inflation cage", "k": "vv_tirecage", "g": ["vv_tirestuff"], "w": [0.62, 0.68], "h": [1.05, 1.12], "d": [0.95, 1.05], "plain": true, "rare": 0.6},
	{"id": "v_tiretank", "n": "tire test tank", "k": "vv_tiretank", "g": ["vv_tirestuff"], "w": [0.90, 1.00], "h": [0.78, 0.84], "d": [0.84, 0.92], "lb": 100, "round": true, "plain": true},
	# ---- on the shop floor
	{"id": "v_stands", "n": "jack stands", "k": "vv_stands", "g": ["vv_floor"], "w": [0.62, 0.70], "h": [0.42, 0.50], "d": [0.60, 0.66], "plain": true, "item": 24},
	{"id": "v_jack", "n": "floor jack", "k": "vv_jack", "g": ["vv_floor"], "w": [0.36, 0.40], "h": [0.95, 1.05], "d": [0.90, 1.05], "solid_h": 0.4, "plain": true, "rare": 1.6},
	{"id": "v_drain", "n": "oil drain", "k": "vv_drain", "g": ["vv_floor", "vv_oil"], "w": [0.52, 0.56], "h": [1.25, 1.40], "d": [0.52, 0.56], "lb": 80, "round": true, "plain": true},
	{"id": "v_creeper", "n": "creeper", "k": "vv_creeper", "g": ["vv_floor"], "w": [0.44, 0.50], "h": [0.16, 0.16], "d": [1.00, 1.12], "bump": false, "plain": true, "item": 14},
	{"id": "v_cones", "n": "traffic cones", "k": "vv_cones", "g": ["vv_floor"], "w": [0.36, 0.38], "h": [0.92, 0.92], "d": [0.36, 0.38], "plain": true, "rare": 0.5, "item": 9},
	{"id": "v_trash", "n": "trash drum", "k": "vv_trash", "g": ["vv_floor", "vv_bin"], "w": [0.56, 0.60], "h": [0.86, 0.88], "d": [0.56, 0.60], "lb": 90, "round": true, "plain": true},
	{"id": "v_ragcan", "n": "oily rag can", "k": "vv_ragcan", "g": ["vv_floor"], "w": [0.36, 0.42], "h": [0.46, 0.56], "d": [0.36, 0.42], "lb": 20, "round": true, "plain": true, "rare": 0.8},
	{"id": "v_absorbent", "n": "bags of absorbent", "k": "vv_absorbent", "g": ["vv_floor", "vv_store"], "w": [0.60, 0.70], "h": [0.39, 0.65], "d": [0.42, 0.48], "lb": 150, "plain": true, "rare": 0.6},
	# ---- machines
	{"id": "v_crane", "n": "engine hoist", "k": "vv_crane", "g": ["vv_machine", "vv_engine"], "w": [0.95, 1.05], "h": [1.95, 2.10], "d": [1.50, 1.60], "plain": true},
	{"id": "v_enginestand", "n": "engine on a stand", "k": "vv_enginestand", "g": ["vv_machine", "vv_engine"], "w": [0.76, 0.84], "h": [1.05, 1.08], "d": [0.90, 1.00], "plain": true},
	{"id": "v_compressor", "n": "air compressor", "k": "vv_compressor", "g": ["vv_compressor"], "w": [0.72, 0.82], "h": [1.85, 2.00], "d": [0.66, 0.76], "plain": true},
	{"id": "v_compressor_low", "n": "air compressor", "k": "vv_compressor", "g": ["vv_compressor"], "w": [1.35, 1.55], "h": [1.05, 1.15], "d": [0.52, 0.58], "plain": true, "rare": 0.6},
	{"id": "v_welder", "n": "welder", "k": "vv_welder", "g": ["vv_machine", "vv_bodytool"], "w": [0.42, 0.46], "h": [1.15, 1.25], "d": [0.82, 0.90], "plain": true},
	{"id": "v_washer", "n": "parts washer", "k": "vv_partswasher", "g": ["vv_machine"], "w": [0.80, 0.95], "h": [0.90, 0.90], "d": [0.55, 0.62], "tall": 1.45, "lb": 60, "plain": true},
	{"id": "v_diagnosis", "n": "diagnostic computer", "k": "vv_diagnosis", "g": ["vv_machine", "vv_computer"], "w": [0.66, 0.74], "h": [1.62, 1.70], "d": [0.52, 0.58], "lb": 60, "plain": true, "rare": 1.4},
	{"id": "v_press", "n": "hydraulic press", "k": "vv_press", "g": ["vv_machine"], "w": [0.82, 0.92], "h": [1.75, 1.85], "d": [0.58, 0.64], "plain": true, "rare": 0.7},
	{"id": "v_lathe", "n": "brake lathe", "k": "vv_lathe", "g": ["vv_machine"], "w": [1.10, 1.25], "h": [1.25, 1.30], "d": [0.60, 0.66], "lb": 80, "plain": true, "rare": 0.7},
	{"id": "v_acbox", "n": "A/C machine", "k": "vv_acbox", "g": ["vv_machine"], "w": [0.64, 0.70], "h": [1.20, 1.28], "d": [0.64, 0.70], "plain": true, "rare": 0.8},
	{"id": "v_batteries", "n": "battery rack", "k": "vv_batteries", "g": ["vv_machine", "vv_store"], "w": [0.95, 1.20], "h": [0.98, 1.05], "d": [0.42, 0.46], "lb": 300, "plain": true},
	{"id": "v_fan", "n": "shop fan", "k": "vv_fan", "g": ["vv_machine", "vv_bodytool"], "w": [0.95, 1.10], "h": [1.15, 1.30], "d": [0.36, 0.42], "plain": true, "rare": 0.6, "item": 40},
	# ---- oil, parts, stolen goods
	{"id": "v_drums", "n": "oil drums", "k": "vv_drums", "g": ["vv_oil"], "w": [1.20, 1.85], "h": [0.90, 0.90], "d": [0.62, 0.62], "tall": 1.3, "lb": 800, "plain": true},
	{"id": "v_drum", "n": "oil drum", "k": "vv_drums", "g": ["vv_oil", "vv_store"], "w": [0.60, 0.62], "h": [0.90, 0.90], "d": [0.60, 0.62], "tall": 1.3, "lb": 400, "plain": true},
	{"id": "v_oiltank", "n": "waste oil tank", "k": "vv_oiltank", "g": ["vv_oil"], "w": [1.35, 1.60], "h": [1.15, 1.25], "d": [0.66, 0.72], "lb": 1500, "plain": true, "rare": 0.7},
	{"id": "v_shelf", "n": "parts shelves", "k": "vv_shelf", "g": ["vv_shelf"], "w": [1.20, 1.85], "h": [1.95, 2.15], "d": [0.46, 0.60], "lb": 700, "plain": true, "rare": 1.4},
	{"id": "v_shelf_oil", "n": "shelves of oil", "k": "vv_shelf", "goods": "oil", "g": ["vv_shelf", "vv_oilshelf"], "w": [1.20, 1.60], "h": [1.75, 1.95], "d": [0.42, 0.48], "lb": 600, "plain": true, "rare": 0.7},
	{"id": "v_shelf_paint", "n": "shelves of paint", "k": "vv_shelf", "goods": "paint", "g": ["vv_paint"], "w": [1.20, 1.60], "h": [1.85, 2.00], "d": [0.42, 0.48], "lb": 500, "plain": true},
	{"id": "v_bins", "n": "bolt bins", "k": "vv_bins", "g": ["vv_shelf", "vv_bins"], "w": [0.90, 1.25], "h": [1.55, 1.80], "d": [0.34, 0.40], "lb": 350, "plain": true, "rare": 0.7},
	{"id": "v_exhausts", "n": "rack of exhaust pipes", "k": "vv_exhausts", "g": ["vv_shelf"], "w": [1.80, 2.20], "h": [1.95, 2.05], "d": [0.52, 0.60], "lb": 300, "plain": true, "rare": 0.5},
	{"id": "v_converters", "n": "crate of catalytic converters", "k": "vv_converters", "g": ["vv_loot"], "w": [1.00, 1.20], "h": [0.60, 0.62], "d": [0.80, 0.90], "lb": 300, "round": true, "plain": true},
	{"id": "v_radios", "n": "box of car radios", "k": "vv_radios", "g": ["vv_loot"], "w": [0.52, 0.62], "h": [0.42, 0.46], "d": [0.42, 0.48], "lb": 60, "round": true, "plain": true},
	# ---- body work
	{"id": "v_panels", "n": "rack of car doors", "k": "vv_panels", "g": ["vv_panels"], "w": [1.50, 2.10], "h": [1.45, 1.50], "d": [1.10, 1.20], "lb": 400, "plain": true},
	{"id": "v_bumpers", "n": "bumper rack", "k": "vv_bumpers", "g": ["vv_panels"], "w": [1.75, 1.90], "h": [1.65, 2.05], "d": [0.62, 0.70], "lb": 200, "plain": true},
	{"id": "v_mixing", "n": "paint mixing bench", "k": "vv_mixing", "g": ["vv_mixing"], "w": [1.50, 1.90], "h": [1.86, 1.90], "d": [0.64, 0.70], "solid_h": 1.0, "lb": 400, "plain": true},
	{"id": "v_masking", "n": "masking paper stand", "k": "vv_masking", "g": ["vv_bodytool"], "w": [0.95, 1.15], "h": [1.15, 1.30], "d": [0.52, 0.58], "lb": 40, "plain": true},
	{"id": "v_boothlight", "n": "booth lights", "k": "vv_boothlight", "g": ["vv_boothlight"], "w": [0.90, 1.00], "h": [1.65, 1.70], "d": [0.08, 0.08], "hang": 0.55, "plain": true},
	{"id": "v_boothfilter", "n": "paint filters", "k": "vv_boothfilter", "g": ["vv_boothfilter"], "w": [1.60, 1.70], "h": [2.10, 2.20], "d": [0.14, 0.14], "hang": 0.05, "plain": true},
	# ---- on the walls
	{"id": "v_board", "n": "tool board", "k": "vv_board", "g": ["vv_wall"], "w": [1.10, 2.20], "h": [1.08, 1.12], "d": [0.03, 0.03], "hang": 1.10, "plain": true, "rare": 1.5},
	{"id": "v_belts", "n": "belts on hooks", "k": "vv_belts", "g": ["vv_wall"], "w": [1.10, 1.70], "h": [1.00, 1.10], "d": [0.08, 0.08], "hang": 1.15, "plain": true},
	{"id": "v_hubcaps", "n": "wall of hubcaps", "k": "vv_hubcaps", "g": ["vv_trophies"], "w": [1.35, 2.70], "h": [0.90, 1.35], "d": [0.06, 0.06], "hang": 1.20, "plain": true},
	{"id": "v_plates", "n": "license plates", "k": "vv_plates", "g": ["vv_trophies", "vv_decor"], "w": [1.00, 2.00], "h": [0.55, 0.92], "d": [0.02, 0.02], "hang": 1.35, "plain": true, "item": 6},
	{"id": "v_wallcab", "n": "wall cabinet", "k": "vv_wallcab", "g": ["vv_wallcab"], "w": [0.85, 1.20], "h": [0.62, 0.72], "d": [0.32, 0.36], "hang": 1.40, "lb": 120, "plain": true},
	{"id": "v_reel", "n": "hose reel", "k": "vv_reel", "g": ["vv_reel"], "w": [0.42, 0.50], "h": [0.44, 0.48], "d": [0.42, 0.42], "hang": 2.10, "plain": true, "item": 20},
	{"id": "v_heater", "n": "unit heater", "k": "vv_heater", "g": ["vv_heater"], "w": [0.75, 0.90], "h": [0.62, 0.72], "d": [0.55, 0.60], "hang": 2.55, "plain": true},
	{"id": "v_emblem", "n": "shop sign", "k": "vv_emblem", "g": ["vv_emblem"], "w": [0.90, 1.20], "h": [0.90, 1.20], "d": [0.03, 0.03], "hang": 1.45, "plain": true},
	{"id": "v_name", "n": "shop name", "k": "vv_name", "g": ["vv_name"], "w": [2.00, 2.60], "h": [0.40, 0.52], "d": [0.04, 0.04], "hang": 2.02, "plain": true},
	{"id": "v_poster", "n": "poster", "k": "vv_poster", "g": ["vv_poster", "vv_decor"], "w": [0.55, 0.75], "h": [0.55, 0.75], "d": [0.01, 0.01], "hang": 1.30, "plain": true, "rare": 1.5, "item": 0.5},
	{"id": "v_prices", "n": "price board", "k": "vv_prices", "g": ["vv_prices"], "w": [1.00, 1.15], "h": [1.00, 1.15], "d": [0.05, 0.05], "hang": 1.40, "plain": true},
	{"id": "v_sign", "n": "sign", "k": "vv_sign", "g": ["vv_sign"], "w": [0.80, 0.80], "h": [0.20, 0.20], "d": [0.013, 0.013], "hang": 1.72, "plain": true, "item": 1},
	# ---- for customers
	{"id": "v_counter_till", "n": "front counter", "k": "vv_counter", "till": true, "g": ["vv_counter"], "w": [1.80, 2.20], "h": [1.05, 1.08], "d": [0.66, 0.72], "tall": 1.52, "lb": 200, "parts": ["drawers", "register"], "plain": true},
	{"id": "v_counter_oil", "n": "front counter", "k": "vv_counter", "g": ["vv_counter2"], "w": [1.10, 1.40], "h": [1.05, 1.08], "d": [0.66, 0.72], "tall": 1.45, "lb": 160, "parts": ["drawers", "oil display"], "plain": true},
	{"id": "v_keys", "n": "key board", "k": "vv_keys", "g": ["vv_keys"], "w": [0.60, 0.95], "h": [0.42, 0.68], "d": [0.05, 0.05], "hang": 1.30, "lb": 5, "plain": true},
	{"id": "v_coffee", "n": "coffee stand", "k": "vv_coffee", "g": ["vv_coffee"], "w": [0.95, 1.15], "h": [0.90, 0.92], "d": [0.48, 0.52], "tall": 1.28, "lb": 60, "plain": true},
	{"id": "v_gumballs", "n": "gumball machines", "k": "vv_gumballs", "g": ["vv_lobby"], "w": [0.56, 0.62], "h": [1.22, 1.28], "d": [0.38, 0.42], "lb": 20, "plain": true},
	{"id": "v_tiretable", "n": "tire table", "k": "vv_tiretable", "g": ["vv_tiretable"], "w": [0.66, 0.74], "h": [0.42, 0.44], "d": [0.66, 0.74], "plain": true},
]
