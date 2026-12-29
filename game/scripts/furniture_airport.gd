class_name FurnitureAirport
extends RefCounted
## What stands only at airports: check-in counters, belts, rows of seats, scanners, the board with flights that never left; in the hangars
## engines on stands, jacks and a rack of propellers; radar desks, a flight simulator, containers of freight. The keys are explained
## in FurnitureCatalog, "which" are pictures of tools/airport_prints.py. Built by AirportMaker, set out by AirportFurnish.

const DESIGNS := [
	# ---- before the flight
	{"id": "ap_checkin", "n": "check-in counter", "k": "ap_checkin", "g": ["ap_checkin"], "w": [2.10, 2.10], "h": [1.16, 1.16], "d": [0.80, 0.80], "lb": 40, "plain": true},
	{"id": "ap_airline", "n": "airline's name", "k": "ap_airline", "g": ["ap_airline"], "w": [2.80, 3.20], "h": [0.62, 0.62], "d": [0.06, 0.06], "hang": 1.95, "plain": true},
	{"id": "ap_kiosk", "n": "check-in machine", "k": "ap_kiosk", "g": ["ap_kiosk"], "w": [0.56, 0.60], "h": [1.48, 1.48], "d": [0.46, 0.50], "lb": 12, "plain": true},
	{"id": "ap_queue", "n": "belt on posts", "k": "ap_queue", "g": ["ap_queue"], "w": [1.90, 2.10], "h": [1.00, 1.00], "d": [0.34, 0.34], "round": true, "plain": true},
	{"id": "ap_sizer", "n": "bag sizer", "k": "ap_sizer", "g": ["ap_sizer"], "w": [0.64, 0.66], "h": [1.30, 1.30], "d": [0.42, 0.44], "plain": true},
	{"id": "ap_trolleys", "n": "luggage carts", "k": "ap_trolleys", "g": ["ap_trolleys"], "w": [0.66, 0.70], "h": [1.05, 1.05], "d": [1.70, 2.00], "plain": true},
	{"id": "ap_wheelchair", "n": "wheelchair", "k": "ap_wheelchair", "g": ["ap_wheelchair"], "w": [0.66, 0.68], "h": [0.94, 0.94], "d": [1.00, 1.05], "round": true, "plain": true},
	{"id": "ap_board", "n": "departures board", "k": "ap_board", "which": ["AP_DEPART"], "g": ["ap_board"], "w": [1.90, 2.40], "h": [1.15, 1.35], "d": [0.10, 0.10], "hang": 1.55, "plain": true},
	{"id": "ap_boardstand", "n": "departures board", "k": "ap_boardstand", "which": ["AP_DEPART"], "g": ["ap_boardstand"], "w": [2.00, 2.20], "h": [2.45, 2.45], "d": [0.44, 0.44], "round": true, "plain": true},
	# ---- security
	{"id": "ap_xray", "n": "bag scanner", "k": "ap_xray", "g": ["ap_xray"], "w": [4.60, 5.20], "h": [1.55, 1.55], "d": [1.00, 1.05], "round": true, "lb": 60, "plain": true},
	{"id": "ap_arch", "n": "metal detector", "k": "ap_arch", "g": ["ap_arch"], "w": [0.98, 0.98], "h": [2.22, 2.22], "d": [0.52, 0.56], "round": true, "plain": true, "bump": false},
	{"id": "ap_scanner", "n": "body scanner", "k": "ap_scanner", "g": ["ap_scanner"], "w": [1.50, 1.50], "h": [2.45, 2.45], "d": [1.30, 1.30], "round": true, "plain": true, "bump": false},
	{"id": "ap_bins", "n": "table with bins", "k": "ap_bins", "g": ["ap_bins"], "w": [1.70, 1.90], "h": [1.25, 1.25], "d": [0.74, 0.76], "lb": 50, "plain": true},
	# ---- at the gate
	{"id": "ap_seats4", "n": "row of airport seats", "k": "ap_seats", "g": ["ap_seats"], "w": [2.42, 2.42], "h": [0.86, 0.86], "d": [0.70, 0.70], "plain": true},
	{"id": "ap_seats6", "n": "long row of airport seats", "k": "ap_seats", "g": ["ap_seatslong"], "w": [3.62, 3.62], "h": [0.86, 0.86], "d": [0.70, 0.70], "plain": true},
	{"id": "ap_podium", "n": "gate counter", "k": "ap_podium", "g": ["ap_podium"], "w": [1.50, 1.90], "h": [1.15, 1.15], "d": [0.72, 0.72], "round": true, "lb": 25, "plain": true},
	{"id": "ap_gate", "n": "gate sign", "k": "ap_gate", "g": ["ap_gate"], "w": [1.50, 1.50], "h": [2.75, 2.75], "d": [0.26, 0.26], "plain": true},
	{"id": "ap_walkway", "n": "moving walkway", "k": "ap_walkway", "g": ["ap_walkway"], "w": [1.50, 1.50], "h": [1.02, 1.02], "d": [9.00, 14.00], "round": true, "plain": true, "bump": false},
	# ---- bags
	{"id": "ap_carousel", "n": "baggage carousel", "k": "ap_carousel", "g": ["ap_carousel"], "w": [6.00, 8.40], "h": [1.10, 1.10], "d": [3.00, 3.20], "round": true, "lb": 420, "plain": true, "bump": false},
	{"id": "ap_belt", "n": "baggage belt", "k": "ap_belt", "g": ["ap_belt"], "w": [3.00, 4.40], "h": [1.05, 1.05], "d": [0.95, 1.00], "lb": 140, "plain": true},
	{"id": "ap_sorter", "n": "sorting belt", "k": "ap_sorter", "g": ["ap_sorter"], "w": [6.00, 9.00], "h": [1.45, 1.45], "d": [1.05, 1.10], "round": true, "lb": 260, "plain": true},
	{"id": "ap_dolly", "n": "baggage cart", "k": "ap_dolly", "g": ["ap_dolly"], "w": [1.50, 1.55], "h": [1.95, 1.95], "d": [2.60, 2.80], "round": true, "lb": 420, "plain": true},
	{"id": "ap_tug", "n": "baggage tug", "k": "ap_tug", "g": ["ap_tug"], "w": [1.36, 1.40], "h": [1.62, 1.62], "d": [2.50, 2.60], "round": true, "lb": 20, "plain": true},
	# ---- freight
	{"id": "ap_uld", "n": "freight container", "k": "ap_uld", "g": ["ap_uld"], "w": [2.00, 2.00], "h": [1.63, 1.63], "d": [1.53, 1.53], "round": true, "lb": 1400, "plain": true},
	{"id": "ap_pallet", "n": "netted pallet", "k": "ap_pallet", "g": ["ap_pallet"], "w": [2.10, 2.40], "h": [1.50, 1.80], "d": [1.50, 1.60], "round": true, "lb": 900, "plain": true},
	# ---- shops and rental cars
	{"id": "ap_rental", "n": "rental car counter", "k": "ap_rental", "g": ["ap_rental"], "w": [2.20, 2.60], "h": [2.45, 2.45], "d": [0.80, 0.80], "lb": 40, "plain": true},
	{"id": "ap_foodbar", "n": "food counter", "k": "ap_foodbar", "g": ["ap_foodbar"], "w": [2.60, 3.60], "h": [2.55, 2.55], "d": [0.90, 0.90], "lb": 120, "plain": true},
	{"id": "ap_news", "n": "wall of magazines", "k": "ap_news", "g": ["ap_news"], "w": [1.60, 2.40], "h": [1.95, 1.95], "d": [0.42, 0.44], "lb": 110, "plain": true},
	{"id": "ap_neck", "n": "rack of neck pillows", "k": "ap_neck", "g": ["ap_neck"], "w": [0.80, 0.90], "h": [1.65, 1.65], "d": [0.52, 0.56], "round": true, "lb": 25, "plain": true},
	# ---- the hangar
	{"id": "ap_engine", "n": "engine on a stand", "k": "ap_engine", "g": ["ap_engine"], "w": [1.10, 1.20], "h": [1.35, 1.35], "d": [1.20, 1.30], "round": true, "lb": 10, "plain": true},
	{"id": "ap_turbofan", "n": "jet engine on a stand", "k": "ap_turbofan", "g": ["ap_turbofan"], "w": [1.90, 2.00], "h": [2.05, 2.05], "d": [2.90, 3.00], "round": true, "plain": true},
	{"id": "ap_prop", "n": "propeller on the wall", "k": "ap_prop", "g": ["ap_prop"], "w": [1.80, 2.00], "h": [0.34, 0.34], "d": [0.16, 0.16], "hang": 1.95, "plain": true, "item": 38},
	{"id": "ap_propstand", "n": "rack of propellers", "k": "ap_propstand", "g": ["ap_propstand"], "w": [1.30, 1.50], "h": [1.95, 1.95], "d": [0.60, 0.64], "plain": true},
	{"id": "ap_jacks", "n": "airplane jacks", "k": "ap_jacks", "g": ["ap_jacks"], "w": [1.40, 1.50], "h": [1.05, 1.05], "d": [0.70, 0.74], "plain": true},
	{"id": "ap_dragger", "n": "airplane tug", "k": "ap_dragger", "g": ["ap_dragger"], "w": [0.62, 0.66], "h": [1.05, 1.05], "d": [1.35, 1.45], "plain": true},
	{"id": "ap_steps", "n": "maintenance stairs", "k": "ap_steps", "g": ["ap_steps"], "w": [0.90, 1.00], "h": [2.30, 2.30], "d": [1.70, 1.85], "plain": true},
	{"id": "ap_oil", "n": "shelf of airplane oil", "k": "ap_oil", "g": ["ap_oil"], "w": [1.00, 1.30], "h": [1.70, 1.70], "d": [0.42, 0.44], "lb": 90, "plain": true},
	{"id": "ap_gpu", "n": "ground power cart", "k": "ap_gpu", "g": ["ap_gpu"], "w": [0.90, 0.96], "h": [1.10, 1.10], "d": [1.30, 1.40], "lb": 15, "plain": true},
	{"id": "ap_cylinder", "n": "wheeled fire extinguisher", "k": "ap_cylinder", "g": ["ap_cylinder"], "w": [0.62, 0.66], "h": [1.38, 1.38], "d": [0.62, 0.66], "plain": true},
	{"id": "ap_wingstand", "n": "wing in a cradle", "k": "ap_wingstand", "g": ["ap_wingstand"], "w": [4.20, 4.80], "h": [1.72, 1.72], "d": [0.62, 0.66], "plain": true},
	# ---- pilots
	{"id": "ap_fbo", "n": "front desk", "k": "ap_fbo", "g": ["ap_fbo"], "w": [2.20, 2.90], "h": [1.12, 1.12], "d": [0.78, 0.80], "lb": 60, "plain": true},
	{"id": "ap_fbosmall", "n": "small front desk", "k": "ap_fbo", "g": ["ap_fbosmall"], "w": [1.40, 1.70], "h": [1.12, 1.12], "d": [0.72, 0.74], "lb": 40, "plain": true},
	{"id": "ap_headsets", "n": "rack of headsets", "k": "ap_headsets", "g": ["ap_headsets"], "w": [0.90, 1.20], "h": [0.36, 0.36], "d": [0.20, 0.20], "hang": 1.45, "plain": true},
	{"id": "ap_keys", "n": "airplane keys", "k": "ap_keys", "g": ["ap_keys"], "w": [0.60, 0.70], "h": [0.62, 0.66], "d": [0.05, 0.05], "hang": 1.30, "plain": true, "item": 5},
	{"id": "ap_sim", "n": "flight simulator", "k": "ap_sim", "g": ["ap_sim"], "w": [1.70, 1.80], "h": [1.62, 1.62], "d": [1.95, 2.05], "round": true, "plain": true},
	{"id": "ap_plantable", "n": "chart table", "k": "ap_plantable", "g": ["ap_plantable"], "w": [1.50, 1.90], "h": [0.94, 0.94], "d": [0.90, 0.95], "lb": 40, "plain": true},
	{"id": "ap_console", "n": "radar console", "k": "ap_console", "g": ["ap_console"], "w": [1.70, 1.90], "h": [1.42, 1.42], "d": [0.92, 0.96], "lb": 25, "plain": true},
	{"id": "ap_model", "n": "model airplane", "k": "ap_model", "g": ["ap_model"], "w": [0.70, 0.80], "h": [1.32, 1.32], "d": [0.70, 0.76], "round": true, "plain": true},
	# ---- the museum
	{"id": "ap_case", "n": "glass case", "k": "ap_case", "g": ["ap_case"], "w": [1.40, 1.80], "h": [1.55, 1.55], "d": [0.66, 0.70], "round": true, "lb": 30, "plain": true},
	{"id": "ap_touch", "n": "museum sign", "k": "ap_touch", "g": ["ap_touch"], "w": [0.50, 0.56], "h": [1.18, 1.18], "d": [0.38, 0.40], "round": true, "plain": true},
	# ---- pictures
	{"id": "ap_weather", "n": "weather screen", "k": "ap_screen", "which": ["AP_WEATHER"], "g": ["ap_weather"], "w": [0.95, 1.20], "h": [0.90, 1.05], "d": [0.06, 0.06], "hang": 1.35, "plain": true},
	{"id": "ap_radar", "n": "radar screen", "k": "ap_screen", "which": ["AP_RADAR"], "g": ["ap_radar"], "w": [0.90, 1.05], "h": [0.90, 1.05], "d": [0.06, 0.06], "hang": 1.35, "plain": true},
	{"id": "ap_chart", "n": "sectional chart", "k": "hp_print", "which": ["AP_CHART"], "g": ["ap_chart"], "w": [1.30, 1.70], "h": [1.20, 1.45], "d": [0.03, 0.03], "hang": 0.85, "plain": true, "item": 3},
	{"id": "ap_diagram", "n": "airport diagram", "k": "hp_print", "which": ["AP_DIAGRAM"], "g": ["ap_diagram"], "w": [0.75, 0.95], "h": [0.90, 1.05], "d": [0.03, 0.03], "hang": 1.10, "plain": true, "item": 2},
	{"id": "ap_rules", "n": "security rules", "k": "hp_print", "which": ["AP_RULES"], "g": ["ap_rules"], "w": [0.80, 1.05], "h": [0.90, 1.10], "d": [0.03, 0.03], "hang": 1.10, "plain": true, "item": 3},
	{"id": "ap_safety", "n": "propeller safety poster", "k": "hp_print", "which": ["AP_SAFETY"], "frame": "none", "g": ["ap_safety"], "w": [0.75, 0.90], "h": [0.75, 0.90], "d": [0.01, 0.01], "hang": 1.20, "plain": true, "item": 0.3},
	{"id": "ap_photos", "n": "photographs of airplanes", "k": "hp_print", "which": ["AP_PHOTOS"], "g": ["ap_photos"], "w": [1.00, 1.25], "h": [0.90, 1.05], "d": [0.03, 0.03], "hang": 1.10, "plain": true, "item": 5},
	{"id": "ap_poster1", "n": "travel poster", "k": "ap_poster", "part": 0, "g": ["ap_poster"], "w": [0.75, 0.95], "h": [1.00, 1.25], "d": [0.03, 0.03], "hang": 1.00, "plain": true, "item": 3},
	{"id": "ap_poster2", "n": "travel poster", "k": "ap_poster", "part": 1, "g": ["ap_poster"], "w": [0.75, 0.95], "h": [1.00, 1.25], "d": [0.03, 0.03], "hang": 1.00, "plain": true, "item": 3},
	{"id": "ap_poster3", "n": "travel poster", "k": "ap_poster", "part": 2, "g": ["ap_poster"], "w": [0.75, 0.95], "h": [1.00, 1.25], "d": [0.03, 0.03], "hang": 1.00, "plain": true, "item": 3},
	{"id": "ap_poster4", "n": "travel poster", "k": "ap_poster", "part": 3, "g": ["ap_poster"], "w": [0.75, 0.95], "h": [1.00, 1.25], "d": [0.03, 0.03], "hang": 1.00, "plain": true, "item": 3},
	{"id": "ap_way", "n": "direction sign", "k": "ap_way", "g": ["ap_way"], "w": [1.60, 2.00], "h": [0.40, 0.40], "d": [0.05, 0.05], "hang": 2.05, "plain": true},
	{"id": "ap_name", "n": "airport's name", "k": "ap_name", "g": ["ap_name"], "w": [2.60, 3.60], "h": [0.72, 0.80], "d": [0.05, 0.05], "hang": 1.70, "plain": true},
]
