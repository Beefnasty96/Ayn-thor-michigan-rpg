class_name CarCatalog
extends RefCounted
## The kinds of cars: their shapes (for CarMaker), what they weigh, how they drive and where they are found. The makes are
## made up. Safe on worker threads.

enum { STANDARD, HEAVY, SPORT }              ## parts only fit cars of the same class
const CLASSES := ["standard", "heavy-duty", "sport"]

const FLEET := ["police", "trooper", "sheriff", "ambulance", "fire_pumper", "fire_ladder", "fire_tanker", "fire_rescue", "fire_brush"] + ARMY                 ## looked after at somebody else's cost
const ARMY := ["bumvee", "bumvee_gun", "bumvee_cargo", "oshgosh", "blast_buggy"]      ## the army's own, see Military and CarArmy
const BASIC := ["fiasco", "crapalier", "peon", "taxi", "upset", "silveradont_wt", "u_howl", "u_howl_big", "penskunk"]      ## nobody ever spent much on these

const RARE := [0.00004, 0.00008, 0.0004, 0.0004]      ## one car in so many is a Bum Vee Camper: in town, the suburbs, the country, on the open road

## Weight on the front wheels: front-wheel drive carries its engine and gearbox there.
const FRONT := {"f": 0.61, "pickup": 0.57, "other": 0.53}

const MPH := 0.44704
const HP := 745.7
const KG := 0.45359                          ## to a pound

## The shapes. Lengths in meters, `s...` from the front bumper back:
##   long, wide, high   all of it              low    the bottom of the body above the street
##   axle, base, r      front axle, wheelbase, radius of the wheels
##   nose, cowl, deck, tail   heights: hood in front, foot of the windshield, foot of the rear window, end of the tail
##   s_cowl, s_roof, s_back, s_glass   foot and top of the windshield, end of the roof, foot of the rear window
##   s_door             the gaps between the doors: 2 numbers for a two-door, 3 for a four-door
##   seat               the driver's hips [s, height]
## Those with a back one can walk into have more:
##   cargo              the room in the back: from, to (along the car), floor, top, half (its width), lintel (top of the door), door
##                      ("roll" goes up, "barn" are two leaves), shelves [side, from, to, how deep, heights above the floor]
##   head, brow, lean   the cab is only so high, what is above it starts so much farther back; how much the sides lean in
##   form "truck"       a cab like that of a van or a pickup (`like`), `cab` long and `cab_wide` wide, and behind it a box; `long`, `wide`
##                      and `high` are all of it. box: from, and with a part over the cab where that begins (attic) and its lower edge
##                      (sole). loft: what one can put things on up there
const SHAPES := {
	"hatch": {"form": "hatch", "long": 3.76, "wide": 1.63, "high": 1.42, "low": 0.21, "axle": 0.70, "base": 2.33, "r": 0.285, "nose": 0.70, "cowl": 0.93, "deck": 0.94, "tail": 0.88,
		"s_cowl": 1.10, "s_roof": 1.72, "s_back": 3.18, "s_glass": 3.60, "s_door": [1.16, 2.34], "seat": [2.02, 0.48]},
	"compact": {"form": "sedan", "long": 4.52, "wide": 1.68, "high": 1.36, "low": 0.20, "axle": 0.86, "base": 2.57, "r": 0.29, "nose": 0.68, "cowl": 0.92, "deck": 0.95, "tail": 0.90,
		"s_cowl": 1.32, "s_roof": 1.98, "s_back": 3.10, "s_glass": 3.62, "s_door": [1.40, 2.36, 3.20], "seat": [2.14, 0.45]},
	"sedan": {"form": "sedan", "long": 4.75, "wide": 1.73, "high": 1.37, "low": 0.20, "axle": 0.92, "base": 2.63, "r": 0.30, "nose": 0.66, "cowl": 0.92, "deck": 0.97, "tail": 0.94,
		"s_cowl": 1.40, "s_roof": 2.10, "s_back": 3.22, "s_glass": 3.82, "s_door": [1.48, 2.46, 3.32], "seat": [2.26, 0.45]},
	"big": {"form": "sedan", "long": 5.38, "wide": 1.96, "high": 1.44, "low": 0.23, "axle": 0.96, "base": 2.91, "r": 0.325, "nose": 0.76, "cowl": 0.98, "deck": 1.00, "tail": 0.95,
		"s_cowl": 1.64, "s_roof": 2.30, "s_back": 3.60, "s_glass": 4.16, "s_door": [1.72, 2.74, 3.72], "seat": [2.48, 0.50]},
	"wagon": {"form": "wagon", "long": 5.52, "wide": 2.00, "high": 1.50, "low": 0.23, "axle": 0.98, "base": 2.94, "r": 0.33, "nose": 0.77, "cowl": 0.99, "deck": 1.02, "tail": 0.96,
		"s_cowl": 1.66, "s_roof": 2.32, "s_back": 5.02, "s_glass": 5.40, "s_door": [1.74, 2.76, 3.74], "seat": [2.50, 0.51]},
	"coupe": {"form": "sedan", "long": 4.60, "wide": 1.76, "high": 1.31, "low": 0.19, "axle": 0.93, "base": 2.56, "r": 0.315, "nose": 0.70, "cowl": 0.91, "deck": 0.95, "tail": 0.93,
		"s_cowl": 1.62, "s_roof": 2.24, "s_back": 3.08, "s_glass": 3.86, "s_door": [1.72, 2.94], "seat": [2.50, 0.42]},
	"sports": {"form": "sedan", "long": 4.50, "wide": 1.84, "high": 1.18, "low": 0.15, "axle": 0.94, "base": 2.45, "r": 0.325, "nose": 0.54, "cowl": 0.82, "deck": 0.90, "tail": 0.90,
		"s_cowl": 1.68, "s_roof": 2.42, "s_back": 2.92, "s_glass": 3.80, "s_door": [1.80, 2.98], "seat": [2.72, 0.33]},
	"suv": {"form": "wagon", "long": 4.68, "wide": 1.80, "high": 1.73, "low": 0.34, "axle": 0.80, "base": 2.84, "r": 0.365, "nose": 0.90, "cowl": 1.14, "deck": 1.15, "tail": 1.02,
		"s_cowl": 1.40, "s_roof": 1.98, "s_back": 4.36, "s_glass": 4.58, "s_door": [1.46, 2.40, 3.34], "seat": [2.18, 0.76]},
	"box": {"form": "wagon", "long": 4.26, "wide": 1.74, "high": 1.64, "low": 0.36, "axle": 0.68, "base": 2.58, "r": 0.37, "nose": 0.96, "cowl": 1.10, "deck": 1.11, "tail": 1.00,
		"s_cowl": 1.30, "s_roof": 1.70, "s_back": 4.04, "s_glass": 4.18, "s_door": [1.36, 2.26, 3.06], "seat": [2.04, 0.74], "square": true},
	"small_pickup": {"form": "pickup", "long": 4.74, "wide": 1.70, "high": 1.62, "low": 0.33, "axle": 0.80, "base": 2.86, "r": 0.345, "nose": 0.88, "cowl": 1.06, "deck": 1.07, "tail": 1.02,
		"s_cowl": 1.34, "s_roof": 1.82, "s_back": 2.62, "s_glass": 2.74, "s_door": [1.42, 2.52], "seat": [2.16, 0.68]},
	"pickup": {"form": "pickup", "long": 5.42, "wide": 2.00, "high": 1.80, "low": 0.37, "axle": 0.86, "base": 3.20, "r": 0.385, "nose": 1.00, "cowl": 1.19, "deck": 1.20, "tail": 1.14,
		"s_cowl": 1.44, "s_roof": 1.94, "s_back": 2.88, "s_glass": 3.00, "s_door": [1.52, 2.74], "seat": [2.34, 0.80], "square": true},
	"big_pickup": {"form": "pickup", "long": 5.90, "wide": 2.03, "high": 1.98, "low": 0.50, "axle": 0.92, "base": 3.55, "r": 0.445, "nose": 1.18, "cowl": 1.34, "deck": 1.35, "tail": 1.30,
		"s_cowl": 1.54, "s_roof": 2.04, "s_back": 3.42, "s_glass": 3.54, "s_door": [1.62, 2.72], "seat": [2.42, 0.94], "rear_side": [2.78, 3.36]},
	"minivan": {"form": "wagon", "long": 4.54, "wide": 1.84, "high": 1.68, "low": 0.22, "axle": 0.86, "base": 2.86, "r": 0.31, "nose": 0.80, "cowl": 1.05, "deck": 1.06, "tail": 0.98,
		"s_cowl": 1.02, "s_roof": 1.86, "s_back": 4.18, "s_glass": 4.44, "s_door": [1.30, 2.28, 3.30], "seat": [2.06, 0.66]},
	"van": {"form": "van", "long": 5.38, "wide": 2.02, "high": 2.08, "low": 0.34, "axle": 0.86, "base": 3.50, "r": 0.37, "nose": 1.02, "cowl": 1.28, "deck": 1.30, "tail": 1.20,
		"s_cowl": 0.86, "s_roof": 1.52, "s_back": 5.22, "s_glass": 5.32, "s_door": [1.06, 2.10], "seat": [1.86, 0.92]},
	# --- with a back one can walk into: see `cargo` above
	"step_van": {"form": "van", "long": 6.20, "wide": 2.14, "high": 2.92, "low": 0.42, "axle": 0.94, "base": 3.70, "r": 0.41, "nose": 1.12, "cowl": 1.32, "deck": 1.40, "tail": 1.38,
		"s_cowl": 0.52, "s_roof": 0.86, "s_back": 6.17, "s_glass": 6.17, "s_door": [0.98, 1.92], "seat": [1.70, 1.02], "square": true, "head": 2.24, "lean": 0.04, "brow": 0.05,
		"cargo": {"from": 2.24, "to": 6.14, "floor": 0.76, "top": 2.85, "half": 0.97, "lintel": 2.74, "door": "roll", "shelves": [[-1, 2.30, 4.05, 0.42, [0.62, 1.24]]]}},
	"long_step_van": {"form": "van", "long": 7.50, "wide": 2.24, "high": 3.00, "low": 0.44, "axle": 0.94, "base": 4.70, "r": 0.42, "nose": 1.12, "cowl": 1.32, "deck": 1.40, "tail": 1.38,
		"s_cowl": 0.52, "s_roof": 0.86, "s_back": 7.47, "s_glass": 7.47, "s_door": [0.98, 1.92], "seat": [1.70, 1.02], "square": true, "head": 2.26, "lean": 0.04, "brow": 0.05,
		"cargo": {"from": 2.24, "to": 7.44, "floor": 0.80, "top": 2.93, "half": 1.02, "lintel": 2.80, "door": "roll"}},
	"tall_van": {"form": "van", "long": 5.99, "wide": 2.05, "high": 2.66, "low": 0.24, "axle": 0.95, "base": 4.04, "r": 0.345, "nose": 1.00, "cowl": 1.22, "deck": 1.24, "tail": 1.22,
		"s_cowl": 0.90, "s_roof": 1.62, "s_back": 5.96, "s_glass": 5.96, "s_door": [1.10, 2.16], "seat": [1.92, 0.86], "square": true, "head": 1.98, "lean": 0.08, "brow": 0.62,
		"cargo": {"from": 2.30, "to": 5.93, "floor": 0.53, "top": 2.59, "half": 0.92, "lintel": 2.51, "door": "barn"}},
	"moving_truck": {"form": "truck", "like": "van", "long": 7.42, "wide": 2.44, "high": 3.12, "low": 0.36, "axle": 0.86, "base": 4.01, "r": 0.38, "nose": 1.02, "cowl": 1.28, "deck": 1.30, "tail": 1.26,
		"s_cowl": 0.86, "s_roof": 1.52, "s_back": 2.48, "s_glass": 2.50, "s_door": [1.06, 2.10], "seat": [1.86, 0.92], "head": 2.06, "cab": 2.54, "cab_wide": 2.02,
		"box": {"from": 2.62, "attic": 1.52, "sole": 2.15}, "loft": {"from": 1.58, "floor": 2.21},
		"cargo": {"from": 2.68, "to": 7.36, "floor": 0.84, "top": 3.05, "half": 1.17, "lintel": 2.84, "door": "roll"}},
	"big_moving_truck": {"form": "truck", "like": "pickup", "long": 10.60, "wide": 2.56, "high": 3.52, "low": 0.52, "axle": 1.02, "base": 6.30, "r": 0.43, "nose": 1.36, "cowl": 1.54, "deck": 1.55, "tail": 1.52,
		"s_cowl": 1.62, "s_roof": 2.16, "s_back": 3.00, "s_glass": 3.06, "s_door": [1.72, 2.84], "seat": [2.52, 1.12], "square": true, "head": 2.36, "cab": 3.10, "cab_wide": 2.20,
		"box": {"from": 3.18, "attic": 2.14, "sole": 2.45}, "loft": {"from": 2.20, "floor": 2.51},
		"cargo": {"from": 3.24, "to": 10.54, "floor": 0.92, "top": 3.45, "half": 1.23, "lintel": 3.02, "door": "roll"}},
	"box_truck": {"form": "truck", "like": "pickup", "long": 8.60, "wide": 2.52, "high": 3.32, "low": 0.52, "axle": 1.02, "base": 4.95, "r": 0.43, "nose": 1.36, "cowl": 1.54, "deck": 1.55, "tail": 1.52,
		"s_cowl": 1.62, "s_roof": 2.16, "s_back": 3.00, "s_glass": 3.06, "s_door": [1.72, 2.84], "seat": [2.52, 1.12], "square": true, "head": 2.36, "cab": 3.10, "cab_wide": 2.20,
		"box": {"from": 3.18}, "cargo": {"from": 3.24, "to": 8.54, "floor": 0.92, "top": 3.25, "half": 1.21, "lintel": 3.00, "door": "roll"}},
	# --- Chevrolame and Dodgy, after the real ones: lengths, widths, heights and wheelbases to the inch
	"crew_pickup": {"form": "pickup", "long": 5.84, "wide": 1.99, "high": 1.87, "low": 0.42, "axle": 0.94, "base": 3.645, "r": 0.395, "nose": 1.06, "cowl": 1.22, "deck": 1.23, "tail": 1.20,
		"s_cowl": 1.50, "s_roof": 2.06, "s_back": 3.92, "s_glass": 4.04, "s_door": [1.56, 2.66, 3.70], "seat": [2.42, 0.86], "square": true},
	"work_pickup": {"form": "pickup", "long": 5.64, "wide": 1.99, "high": 1.80, "low": 0.38, "axle": 0.94, "base": 3.378, "r": 0.38, "nose": 1.03, "cowl": 1.19, "deck": 1.20, "tail": 1.16,
		"s_cowl": 1.50, "s_roof": 2.04, "s_back": 2.96, "s_glass": 3.08, "s_door": [1.56, 2.80], "seat": [2.40, 0.82], "square": true},
	"long_pickup": {"form": "pickup", "long": 5.16, "wide": 1.73, "high": 1.61, "low": 0.30, "axle": 0.83, "base": 3.12, "r": 0.335, "nose": 0.86, "cowl": 1.04, "deck": 1.05, "tail": 1.00,
		"s_cowl": 1.40, "s_roof": 1.92, "s_back": 3.10, "s_glass": 3.22, "s_door": [1.48, 2.60], "seat": [2.24, 0.66], "rear_side": [2.66, 3.04]},
	"mid_pickup": {"form": "pickup", "long": 5.46, "wide": 1.82, "high": 1.71, "low": 0.36, "axle": 0.90, "base": 3.327, "r": 0.365, "nose": 0.98, "cowl": 1.14, "deck": 1.15, "tail": 1.10,
		"s_cowl": 1.46, "s_roof": 2.00, "s_back": 3.64, "s_glass": 3.76, "s_door": [1.52, 2.54, 3.44], "seat": [2.34, 0.76]},
	"big_suv": {"form": "wagon", "long": 5.05, "wide": 2.00, "high": 1.88, "low": 0.38, "axle": 0.93, "base": 2.946, "r": 0.39, "nose": 1.06, "cowl": 1.21, "deck": 1.22, "tail": 1.08,
		"s_cowl": 1.48, "s_roof": 2.04, "s_back": 4.78, "s_glass": 4.96, "s_door": [1.54, 2.60, 3.56], "seat": [2.38, 0.86], "square": true},
	"huge_suv": {"form": "wagon", "long": 5.57, "wide": 2.00, "high": 1.91, "low": 0.38, "axle": 0.93, "base": 3.302, "r": 0.39, "nose": 1.06, "cowl": 1.21, "deck": 1.22, "tail": 1.08,
		"s_cowl": 1.48, "s_roof": 2.04, "s_back": 5.30, "s_glass": 5.48, "s_door": [1.54, 2.60, 3.70], "seat": [2.38, 0.86], "square": true},
	"round_suv": {"form": "wagon", "long": 4.87, "wide": 1.895, "high": 1.78, "low": 0.34, "axle": 0.90, "base": 2.87, "r": 0.375, "nose": 0.96, "cowl": 1.14, "deck": 1.16, "tail": 1.02,
		"s_cowl": 1.42, "s_roof": 2.08, "s_back": 4.42, "s_glass": 4.76, "s_door": [1.52, 2.54, 3.48], "seat": [2.32, 0.78]},
	"tall_suv": {"form": "wagon", "long": 4.91, "wide": 1.82, "high": 1.82, "low": 0.37, "axle": 0.90, "base": 2.95, "r": 0.375, "nose": 0.98, "cowl": 1.14, "deck": 1.16, "tail": 1.03,
		"s_cowl": 1.46, "s_roof": 1.98, "s_back": 4.64, "s_glass": 4.80, "s_door": [1.52, 2.54, 3.50], "seat": [2.34, 0.78]},
	"wedge": {"form": "sedan", "long": 4.915, "wide": 1.88, "high": 1.30, "low": 0.17, "axle": 1.06, "base": 2.568, "r": 0.325, "nose": 0.58, "cowl": 0.87, "deck": 0.95, "tail": 0.94,
		"s_cowl": 1.62, "s_roof": 2.56, "s_back": 3.20, "s_glass": 4.30, "s_door": [1.84, 3.16], "seat": [2.80, 0.38]},
	"muscle": {"form": "sedan", "long": 5.02, "wide": 1.92, "high": 1.45, "low": 0.20, "axle": 0.94, "base": 2.946, "r": 0.36, "nose": 0.82, "cowl": 1.01, "deck": 1.07, "tail": 1.05,
		"s_cowl": 1.74, "s_roof": 2.42, "s_back": 3.34, "s_glass": 4.10, "s_door": [1.86, 3.18], "seat": [2.68, 0.50], "square": true},
	"brawler": {"form": "sedan", "long": 5.08, "wide": 1.89, "high": 1.48, "low": 0.20, "axle": 0.94, "base": 3.048, "r": 0.36, "nose": 0.83, "cowl": 1.02, "deck": 1.08, "tail": 1.07,
		"s_cowl": 1.62, "s_roof": 2.34, "s_back": 3.46, "s_glass": 4.28, "s_door": [1.70, 2.78, 3.78], "seat": [2.52, 0.52], "square": true},
	"low_wagon": {"form": "wagon", "long": 5.02, "wide": 1.88, "high": 1.48, "low": 0.20, "axle": 0.94, "base": 3.048, "r": 0.36, "nose": 0.83, "cowl": 1.02, "deck": 1.09, "tail": 0.98,
		"s_cowl": 1.62, "s_roof": 2.34, "s_back": 4.52, "s_glass": 4.88, "s_door": [1.70, 2.78, 3.78], "seat": [2.52, 0.52]},
	"family": {"form": "sedan", "long": 5.08, "wide": 1.855, "high": 1.455, "low": 0.20, "axle": 0.99, "base": 2.807, "r": 0.325, "nose": 0.72, "cowl": 0.97, "deck": 1.01, "tail": 0.99,
		"s_cowl": 1.50, "s_roof": 2.22, "s_back": 3.46, "s_glass": 4.10, "s_door": [1.58, 2.64, 3.60], "seat": [2.42, 0.49]},
	"rental": {"form": "sedan", "long": 4.84, "wide": 1.76, "high": 1.43, "low": 0.20, "axle": 0.93, "base": 2.718, "r": 0.31, "nose": 0.70, "cowl": 0.95, "deck": 0.99, "tail": 0.97,
		"s_cowl": 1.42, "s_roof": 2.12, "s_back": 3.28, "s_glass": 3.90, "s_door": [1.50, 2.50, 3.42], "seat": [2.30, 0.47]},
	"cab_forward": {"form": "sedan", "long": 5.17, "wide": 1.90, "high": 1.42, "low": 0.19, "axle": 0.98, "base": 2.87, "r": 0.325, "nose": 0.64, "cowl": 0.95, "deck": 1.02, "tail": 1.01,
		"s_cowl": 1.26, "s_roof": 2.24, "s_back": 3.44, "s_glass": 4.42, "s_door": [1.52, 2.62, 3.66], "seat": [2.40, 0.46]},
	"bubble": {"form": "sedan", "long": 4.365, "wide": 1.71, "high": 1.39, "low": 0.19, "axle": 0.84, "base": 2.642, "r": 0.29, "nose": 0.64, "cowl": 0.91, "deck": 0.97, "tail": 0.95,
		"s_cowl": 1.14, "s_roof": 2.00, "s_back": 3.08, "s_glass": 3.74, "s_door": [1.36, 2.36, 3.26], "seat": [2.14, 0.45]},
	"long_nose": {"form": "sedan", "long": 4.49, "wide": 1.92, "high": 1.19, "low": 0.14, "axle": 0.95, "base": 2.443, "r": 0.335, "nose": 0.58, "cowl": 0.86, "deck": 0.92, "tail": 0.88,
		"s_cowl": 1.90, "s_roof": 2.48, "s_back": 2.96, "s_glass": 3.86, "s_door": [2.00, 3.00], "seat": [2.82, 0.33]},
	# --- fire engines: `rig` is what they have behind the cab, see CarRigs
	"fire_engine": {"form": "truck", "like": "pickup", "long": 8.90, "wide": 2.50, "high": 2.96, "low": 0.50, "axle": 2.30, "base": 4.62, "r": 0.50, "nose": 1.42, "cowl": 1.52, "deck": 1.52, "tail": 1.50,
		"s_cowl": 0.34, "s_roof": 0.60, "s_back": 3.46, "s_glass": 3.52, "s_door": [0.72, 1.80, 3.10], "seat": [1.42, 1.12], "square": true, "head": 2.66, "cab": 3.55, "cab_wide": 2.40,
		"rig": {"from": 3.63, "foot": 0.62, "top": 2.22, "floor": 0.80}},
	"fire_ladder": {"form": "truck", "like": "pickup", "long": 11.30, "wide": 2.50, "high": 3.26, "low": 0.50, "axle": 2.30, "base": 5.70, "r": 0.50, "nose": 1.42, "cowl": 1.52, "deck": 1.52, "tail": 1.50,
		"s_cowl": 0.34, "s_roof": 0.60, "s_back": 3.46, "s_glass": 3.52, "s_door": [0.72, 1.80, 3.10], "seat": [1.42, 1.12], "square": true, "head": 2.60, "cab": 3.55, "cab_wide": 2.40,
		"rig": {"from": 3.63, "foot": 0.62, "top": 1.98, "floor": 0.80, "tandem": 1.30}},
	"fire_tank": {"form": "truck", "like": "pickup", "long": 8.70, "wide": 2.46, "high": 2.84, "low": 0.56, "axle": 1.06, "base": 4.90, "r": 0.48, "nose": 1.40, "cowl": 1.58, "deck": 1.59, "tail": 1.56,
		"s_cowl": 1.66, "s_roof": 2.20, "s_back": 3.04, "s_glass": 3.10, "s_door": [1.76, 2.88], "seat": [2.56, 1.16], "square": true, "head": 2.44, "cab": 3.14, "cab_wide": 2.22,
		"rig": {"from": 3.24, "foot": 0.86, "top": 2.70, "floor": 0.90, "tandem": 1.24}},
	"fire_box": {"form": "truck", "like": "pickup", "long": 7.10, "wide": 2.40, "high": 2.90, "low": 0.52, "axle": 1.02, "base": 4.10, "r": 0.43, "nose": 1.36, "cowl": 1.54, "deck": 1.55, "tail": 1.52,
		"s_cowl": 1.62, "s_roof": 2.16, "s_back": 3.00, "s_glass": 3.06, "s_door": [1.72, 2.84], "seat": [2.52, 1.12], "square": true, "head": 2.36, "cab": 3.10, "cab_wide": 2.20,
		"rig": {"from": 3.18, "foot": 0.60, "top": 2.60, "floor": 0.80}},
	# --- Bum Vees and the army's (CarBumVee, CarArmy). "tire": half as wide as a wheel is. "sill": how far up the doors begin. "frame": of the windshield
	"hummer": {"form": "wagon", "hull": "wagon", "long": 4.72, "wide": 2.18, "high": 1.86, "low": 0.42, "axle": 0.70, "base": 3.30, "r": 0.47, "nose": 1.04, "cowl": 1.19, "deck": 1.21, "tail": 1.14,
		"s_cowl": 1.46, "s_roof": 1.56, "s_back": 4.20, "s_glass": 4.62, "s_door": [1.54, 2.46, 3.36], "seat": [2.20, 0.80], "square": true, "lean": 0.13, "tire": 0.165, "sill": 0.17, "frame": 0.075},
	"bumvee": {"form": "wagon", "like": "pickup", "hull": "slant", "long": 4.72, "wide": 2.18, "high": 1.86, "low": 0.42, "axle": 0.70, "base": 3.30, "r": 0.47, "nose": 1.04, "cowl": 1.19, "deck": 1.21, "tail": 1.18,
		"s_cowl": 1.46, "s_roof": 1.56, "s_back": 3.40, "s_glass": 3.46, "s_door": [1.54, 2.46, 3.36], "seat": [2.20, 0.80], "square": true, "lean": 0.13, "tire": 0.165, "sill": 0.17, "frame": 0.075},
	"bumvee_bed": {"form": "pickup", "hull": "bed", "long": 4.72, "wide": 2.18, "high": 1.86, "low": 0.42, "axle": 0.70, "base": 3.30, "r": 0.47, "nose": 1.04, "cowl": 1.19, "deck": 1.21, "tail": 1.20,
		"s_cowl": 1.46, "s_roof": 1.56, "s_back": 2.54, "s_glass": 2.60, "s_door": [1.54, 2.48], "seat": [2.20, 0.80], "square": true, "lean": 0.13, "tire": 0.165, "sill": 0.17, "frame": 0.075},
	# With a room on its back: `camper` has where the box begins, its front over the cab (nose), the height of its lower edges (foot, and sole over
	# the cab), the door at the right side and the windows left and right, as rectangles in (s, height).
	"bumvee_camper": {"form": "wagon", "like": "pickup", "hull": "camper", "long": 5.24, "wide": 2.22, "cab_wide": 2.18, "high": 2.98, "head": 1.86, "low": 0.42, "axle": 0.70, "base": 3.30, "r": 0.47, "nose": 1.04, "cowl": 1.19, "deck": 1.21, "tail": 1.18,
		"s_cowl": 1.46, "s_roof": 1.56, "s_back": 2.52, "s_glass": 2.56, "s_door": [1.54, 2.46], "seat": [2.16, 0.80], "square": true, "lean": 0.13, "tire": 0.165, "sill": 0.17, "frame": 0.075,
		"camper": {"from": 2.60, "nose": 0.92, "foot": 0.80, "sole": 1.93, "gate": Rect2(2.70, 0.86, 0.80, 1.94),
			"windows": [[Rect2(1.72, 2.20, 0.46, 0.36), Rect2(3.20, 1.72, 0.80, 0.52)], [Rect2(1.72, 2.20, 0.46, 0.36), Rect2(3.96, 1.72, 0.70, 0.52)]]},
		"loft": {"from": 1.36, "floor": 1.99}, "cargo": {"from": 2.66, "to": 5.14, "floor": 0.86, "top": 2.90, "half": 1.05, "lintel": 2.80, "door": "side"}},
	"blast": {"form": "pickup", "long": 6.05, "wide": 2.44, "high": 2.48, "low": 0.66, "axle": 1.00, "base": 3.94, "r": 0.56, "nose": 1.44, "cowl": 1.66, "deck": 1.70, "tail": 1.62,
		"s_cowl": 1.72, "s_roof": 2.02, "s_back": 4.02, "s_glass": 4.16, "s_door": [1.80, 2.86, 3.92], "seat": [2.60, 1.24], "square": true, "lean": 0.22, "tire": 0.18},
	"army_truck": {"form": "truck", "like": "van", "long": 7.60, "wide": 2.44, "high": 3.52, "low": 0.62, "axle": 1.16, "base": 4.10, "r": 0.56, "nose": 1.50, "cowl": 1.70, "deck": 1.72, "tail": 1.70,
		"s_cowl": 0.34, "s_roof": 0.62, "s_back": 2.10, "s_glass": 2.14, "s_door": [0.62, 1.66], "seat": [1.46, 1.36], "square": true, "head": 2.66, "lean": 0.12, "cab": 2.18, "cab_wide": 2.36, "tire": 0.17, "tandem": 1.36,
		"box": {"from": 2.44}, "cargo": {"from": 2.50, "to": 7.54, "floor": 1.32, "top": 3.44, "half": 1.16, "lintel": 3.32, "door": "roll"}},
	"small_van": {"form": "wagon", "long": 4.82, "wide": 1.97, "high": 1.90, "low": 0.30, "axle": 0.80, "base": 2.824, "r": 0.35, "nose": 0.92, "cowl": 1.16, "deck": 1.17, "tail": 1.06,
		"s_cowl": 1.08, "s_roof": 1.70, "s_back": 4.64, "s_glass": 4.76, "s_door": [1.24, 2.26, 3.34], "seat": [2.04, 0.84], "square": true},
}

const ENGINES := ["engine_red", "lime", "engine_white", "engine_dark"]      ## in this order, see Firehouse.paint()

## All kinds. mass kg with the driver, hp, top mph, tank gallons, mpg, trunk / glove pounds, cyl cylinders, rough = how well
## it does off the road (how far off the ground, and how soft it goes over things). driven: which wheels, "f" front, "r" rear, "a" all-wheel
## drive, "4" four-wheel drive (Traction.DRIVES); where the real one was sold with either, how many of a hundred in Michigan have which, by guess:
## each car then has its own, see CarState.drive(). front: the part of its weight on the front wheels, if it isn't the usual (FRONT). `wild` the colors it comes in (names in COLORS), `look` see CarMaker, `lot` how
## common it is: [at a house in town, in the suburbs, in the country, on the road].
const ALL := {
	"fiasco": {"n": "Fjord Fiasco", "shape": "hatch", "class": STANDARD, "mass": 920, "hp": 63, "top": 90, "tank": 10.0, "mpg": 33, "trunk": 110, "glove": 6, "seats": 4, "cyl": 4, "rough": 0.55, "driven": "f",
		"wild": ["red", "teal", "white", "sky", "yellow"], "look": {}, "lot": [10, 5, 3, 6]},
	"crapalier": {"n": "Chevrolame Crapalier", "shape": "compact", "class": STANDARD, "mass": 1170, "hp": 110, "top": 105, "tank": 15.2, "mpg": 26, "trunk": 160, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.55, "driven": "f",
		"wild": ["white", "red", "blue", "teal", "silver", "plum"], "look": {}, "lot": [14, 9, 7, 10]},
	"grand_scam": {"n": "Phonytiac Grand Scam", "shape": "sedan", "class": STANDARD, "mass": 1290, "hp": 150, "top": 115, "tank": 15.2, "mpg": 24, "trunk": 170, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.52, "driven": "f",
		"wild": ["maroon", "black", "green", "red", "silver", "white"], "look": {"cladding": true}, "lot": [12, 10, 8, 10]},
	"lesobber": {"n": "Puick LeSobber", "shape": "big", "class": STANDARD, "mass": 1610, "hp": 170, "top": 112, "tank": 18.0, "mpg": 21, "trunk": 240, "glove": 10, "seats": 6, "cyl": 6, "rough": 0.52, "driven": "f",
		"wild": ["beige", "maroon", "navy", "silver", "white", "gold"], "look": {"chrome": true}, "lot": [9, 11, 7, 7]},
	"devile": {"n": "Cadaverlac DeVile", "shape": "big", "class": SPORT, "mass": 1750, "hp": 200, "top": 120, "tank": 18.0, "mpg": 18, "trunk": 250, "glove": 10, "seats": 6, "cyl": 8, "rough": 0.48, "driven": "f",
		"wild": ["white", "black", "gold", "maroon", "navy"], "look": {"chrome": true, "vinyl": true, "grille": "tall"}, "lot": [3, 5, 2, 3]},
	"roadmonster": {"n": "Puick Roadmonster", "shape": "wagon", "class": STANDARD, "mass": 2010, "hp": 180, "top": 108, "tank": 22.0, "mpg": 17, "trunk": 420, "glove": 10, "seats": 8, "cyl": 8, "rough": 0.52, "driven": "r", "front": 0.54,
		"wild": ["maroon", "beige", "navy", "green", "white"], "look": {"chrome": true, "wood": true, "rack": true}, "lot": [3, 7, 5, 4]},
	"rustang": {"n": "Fjord Rustang", "shape": "coupe", "class": SPORT, "mass": 1480, "hp": 225, "top": 138, "tank": 15.4, "mpg": 19, "trunk": 120, "glove": 7, "seats": 4, "cyl": 8, "rough": 0.45, "driven": "r",
		"wild": ["red", "black", "yellow", "blue", "white"], "look": {"spoiler": true, "stripes": true}, "lot": [4, 4, 3, 4]},
	"corrodette": {"n": "Chevrolame Corrodette", "shape": "sports", "class": SPORT, "mass": 1510, "hp": 300, "top": 160, "tank": 20.0, "mpg": 18, "trunk": 90, "glove": 6, "seats": 2, "cyl": 8, "rough": 0.36, "driven": "r", "front": 0.51,
		"wild": ["red", "yellow", "black", "white"], "look": {"pop_up": true}, "lot": [1, 2, 1, 1]},
	"exploder": {"n": "Fjord Exploder", "shape": "suv", "class": HEAVY, "mass": 1960, "hp": 160, "top": 102, "tank": 19.3, "mpg": 17, "trunk": 420, "glove": 10, "seats": 5, "cyl": 6, "rough": 0.86, "driven": {"4": 75, "r": 25},
		"wild": ["green", "maroon", "white", "navy", "black", "beige"], "look": {"two": "beige", "rack": true, "flares": true}, "lot": [7, 14, 10, 9]},
	"scarokee": {"n": "Creep Scarokee", "shape": "box", "class": HEAVY, "mass": 1560, "hp": 190, "top": 108, "tank": 20.2, "mpg": 18, "trunk": 380, "glove": 8, "seats": 5, "cyl": 6, "rough": 0.95, "driven": {"4": 85, "r": 15},
		"wild": ["red", "green", "white", "navy", "black"], "look": {"grille": "slots", "flares": true, "cladding": true, "rack": true}, "lot": [6, 9, 11, 8]},
	"deranger": {"n": "Fjord Deranger", "shape": "small_pickup", "class": STANDARD, "mass": 1390, "hp": 112, "top": 98, "tank": 16.3, "mpg": 23, "trunk": 620, "glove": 7, "seats": 2, "cyl": 4, "rough": 0.76, "driven": {"r": 65, "4": 35},
		"wild": ["red", "white", "teal", "blue", "black"], "look": {}, "lot": [5, 5, 9, 7]},
	"f_minus": {"n": "Fjord F-Minus 150", "shape": "pickup", "class": HEAVY, "mass": 1990, "hp": 205, "top": 104, "tank": 34.5, "mpg": 15, "trunk": 1000, "glove": 12, "seats": 3, "cyl": 8, "rough": 0.86, "driven": {"4": 60, "r": 40},
		"wild": ["white", "red", "blue", "green", "black", "beige"], "look": {"chrome": true, "two": "silver"}, "lot": [7, 8, 20, 12]},
	"ramshackle": {"n": "Dodgy Ramshackle 2500", "shape": "big_pickup", "class": HEAVY, "mass": 2650, "hp": 230, "top": 100, "tank": 34.0, "mpg": 13, "trunk": 1300, "glove": 12, "seats": 5, "cyl": 8, "rough": 1.0, "driven": {"4": 85, "r": 15},
		"wild": ["red", "black", "white", "green", "navy"], "look": {"grille": "cross", "chrome": true, "flares": true}, "lot": [2, 4, 12, 6]},
	"scaravan": {"n": "Dodgy Scaravan", "shape": "minivan", "class": STANDARD, "mass": 1720, "hp": 150, "top": 104, "tank": 20.0, "mpg": 20, "trunk": 360, "glove": 9, "seats": 7, "cyl": 6, "rough": 0.52, "driven": {"f": 95, "a": 5},
		"wild": ["teal", "maroon", "white", "navy", "beige", "green"], "look": {"rack": true}, "lot": [8, 14, 7, 8]},
	"econo_lie": {"n": "Fjord Econo-Lie", "shape": "van", "class": HEAVY, "mass": 2310, "hp": 200, "top": 96, "tank": 35.0, "mpg": 14, "trunk": 1500, "glove": 10, "seats": 2, "cyl": 8, "rough": 0.6, "driven": "r",
		"wild": ["white", "white", "white", "navy", "beige"], "look": {}, "lot": [3, 2, 3, 5]},
	# --- Chevrolame
	"silveradont": {"n": "Chevrolame Silveradon't 1500", "shape": "crew_pickup", "class": HEAVY, "mass": 2330, "hp": 285, "top": 104, "tank": 26.0, "mpg": 15, "trunk": 1000, "glove": 12, "seats": 5, "cyl": 8, "rough": 0.92, "driven": {"4": 80, "r": 20},
		"wild": ["silver", "black", "red", "white", "navy", "gold", "maroon"], "look": {"grille": "split", "eyes": "stacked", "chrome": true, "steps": true}, "lot": [7, 10, 18, 12]},
	"silveradont_wt": {"n": "Chevrolame Silveradon't Work Truck", "shape": "work_pickup", "class": HEAVY, "mass": 2010, "hp": 200, "top": 98, "tank": 34.0, "mpg": 17, "trunk": 1300, "glove": 12, "seats": 3, "cyl": 6, "rough": 0.84, "driven": {"r": 60, "4": 40},
		"wild": ["white", "white", "white", "silver", "blue"], "look": {"grille": "split", "eyes": "stacked", "toolbox": true}, "lot": [4, 3, 9, 7]},
	"tahoax": {"n": "Chevrolame Tahoax", "shape": "big_suv", "class": HEAVY, "mass": 2420, "hp": 285, "top": 108, "tank": 26.0, "mpg": 15, "trunk": 540, "glove": 12, "seats": 5, "cyl": 8, "rough": 0.88, "driven": {"4": 80, "r": 20},
		"wild": ["black", "white", "silver", "gold", "maroon", "green"], "look": {"grille": "split", "eyes": "stacked", "chrome": true, "rack": true, "steps": true}, "lot": [5, 11, 7, 7]},
	"slumburban": {"n": "Chevrolame Slumburban", "shape": "huge_suv", "class": HEAVY, "mass": 2590, "hp": 285, "top": 104, "tank": 31.0, "mpg": 14, "trunk": 720, "glove": 12, "seats": 8, "cyl": 8, "rough": 0.84, "driven": {"4": 75, "r": 25},
		"wild": ["navy", "beige", "black", "white", "maroon"], "look": {"grille": "split", "eyes": "stacked", "chrome": true, "rack": true, "steps": true, "two": "silver"}, "lot": [2, 9, 6, 5]},
	"trailblunder": {"n": "Chevrolame Trailblunder", "shape": "round_suv", "class": HEAVY, "mass": 2110, "hp": 270, "top": 110, "tank": 18.7, "mpg": 17, "trunk": 430, "glove": 10, "seats": 5, "cyl": 6, "rough": 0.84, "driven": {"4": 70, "r": 30},
		"wild": ["silver", "red", "blue", "black", "beige", "green"], "look": {"grille": "split", "cladding": true, "rack": true}, "lot": [7, 11, 8, 8]},
	"less_10": {"n": "Chevrolame Less-10", "shape": "long_pickup", "class": STANDARD, "mass": 1590, "hp": 180, "top": 104, "tank": 18.5, "mpg": 20, "trunk": 650, "glove": 7, "seats": 2, "cyl": 6, "rough": 0.76, "driven": {"r": 65, "4": 35},
		"wild": ["black", "red", "green", "white", "teal", "silver"], "look": {"grille": "split", "bumper": "paint"}, "lot": [6, 6, 10, 7]},
	"scamaro": {"n": "Chevrolame Scamaro Z-Two-Late", "shape": "wedge", "class": SPORT, "mass": 1590, "hp": 305, "top": 155, "tank": 16.8, "mpg": 19, "trunk": 110, "glove": 6, "seats": 4, "cyl": 8, "rough": 0.40, "driven": "r",
		"wild": ["red", "black", "navy", "white", "silver", "yellow"], "look": {"grille": "none", "bumper": "paint", "slit": true, "scoop": true, "spoiler": true}, "lot": [4, 4, 4, 4]},
	"impaler": {"n": "Chevrolame Impaler", "shape": "family", "class": STANDARD, "mass": 1650, "hp": 200, "top": 118, "tank": 17.0, "mpg": 22, "trunk": 210, "glove": 9, "seats": 6, "cyl": 6, "rough": 0.52, "driven": "f",
		"wild": ["silver", "white", "maroon", "black", "blue", "gold"], "look": {"grille": "band", "bumper": "paint", "tail": "round"}, "lot": [9, 10, 6, 9]},
	"malibooze": {"n": "Chevrolame Malibooze", "shape": "rental", "class": STANDARD, "mass": 1450, "hp": 155, "top": 112, "tank": 15.0, "mpg": 24, "trunk": 180, "glove": 8, "seats": 5, "cyl": 6, "rough": 0.52, "driven": "f",
		"wild": ["beige", "white", "green", "silver", "maroon", "navy"], "look": {"grille": "band", "bumper": "paint"}, "lot": [9, 8, 5, 7]},
	"disastro": {"n": "Chevrolame Disastro", "shape": "small_van", "class": HEAVY, "mass": 2060, "hp": 190, "top": 98, "tank": 25.0, "mpg": 16, "trunk": 560, "glove": 9, "seats": 8, "cyl": 6, "rough": 0.66, "driven": {"r": 70, "a": 30},
		"wild": ["teal", "white", "maroon", "beige", "blue", "white"], "look": {"grille": "split", "two": "silver", "barn_doors": true}, "lot": [5, 5, 5, 5]},
	# --- Dodgy
	"discharger": {"n": "Dodgy Discharger R/T", "shape": "brawler", "class": SPORT, "mass": 1920, "hp": 340, "top": 145, "tank": 19.0, "mpg": 18, "trunk": 200, "glove": 8, "seats": 5, "cyl": 8, "rough": 0.44, "driven": {"r": 85, "a": 15},
		"wild": ["black", "silver", "red", "orange", "white", "navy"], "look": {"grille": "cross", "eyes": "angry", "bumper": "paint", "slit": true}, "lot": [5, 6, 4, 6]},
	"unchallenged": {"n": "Dodgy Unchallenged", "shape": "muscle", "class": SPORT, "mass": 1960, "hp": 425, "top": 165, "tank": 19.0, "mpg": 15, "trunk": 200, "glove": 7, "seats": 4, "cyl": 8, "rough": 0.42, "driven": "r",
		"wild": ["orange", "plum", "black", "yellow", "green", "red"], "look": {"grille": "none", "eyes": "twin", "bumper": "paint", "scoop": true, "slit": true, "tail": "wide", "stripes": "black"}, "lot": [2, 3, 2, 3]},
	"magnumb": {"n": "Dodgy Magnumb", "shape": "low_wagon", "class": SPORT, "mass": 1980, "hp": 250, "top": 128, "tank": 18.0, "mpg": 19, "trunk": 380, "glove": 8, "seats": 5, "cyl": 6, "rough": 0.46, "driven": {"r": 75, "a": 25},
		"wild": ["silver", "black", "maroon", "blue", "white"], "look": {"grille": "cross", "bumper": "paint", "slit": true}, "lot": [2, 4, 2, 3]},
	"wiper": {"n": "Dodgy Wiper GTS", "shape": "long_nose", "class": SPORT, "mass": 1620, "hp": 450, "top": 180, "tank": 19.0, "mpg": 14, "trunk": 80, "glove": 5, "seats": 2, "cyl": 10, "rough": 0.34, "driven": "r", "front": 0.49,
		"wild": ["blue", "red", "black"], "look": {"grille": "none", "eyes": "angry", "bumper": "paint", "slit": true, "vents": true, "stripes": "white", "scoop": true}, "lot": [0.4, 1, 0.4, 0.5]},
	"durangone": {"n": "Dodgy Durangone", "shape": "tall_suv", "class": HEAVY, "mass": 2190, "hp": 245, "top": 108, "tank": 25.0, "mpg": 14, "trunk": 480, "glove": 10, "seats": 7, "cyl": 8, "rough": 0.90, "driven": {"4": 85, "r": 15},
		"wild": ["green", "black", "maroon", "silver", "white", "red"], "look": {"grille": "cross", "chrome": true, "flares": true, "rack": true, "steps": true}, "lot": [5, 9, 8, 7]},
	"dakoma": {"n": "Dodgy Dakoma", "shape": "mid_pickup", "class": HEAVY, "mass": 2050, "hp": 235, "top": 104, "tank": 24.0, "mpg": 16, "trunk": 820, "glove": 9, "seats": 5, "cyl": 8, "rough": 0.88, "driven": {"4": 65, "r": 35},
		"wild": ["red", "black", "navy", "white", "beige", "green"], "look": {"grille": "cross", "bumper": "paint", "flares": true}, "lot": [4, 5, 10, 7]},
	"peon": {"n": "Dodgy Peon", "shape": "bubble", "class": STANDARD, "mass": 1190, "hp": 132, "top": 116, "tank": 12.5, "mpg": 30, "trunk": 140, "glove": 6, "seats": 5, "cyl": 4, "rough": 0.50, "driven": "f",
		"wild": ["plum", "yellow", "green", "red", "white", "sky", "black"], "look": {"grille": "none", "eyes": "round", "bumper": "paint", "slit": true}, "lot": [10, 6, 5, 8]},
	"tepid": {"n": "Dodgy Tepid", "shape": "cab_forward", "class": STANDARD, "mass": 1620, "hp": 200, "top": 118, "tank": 17.0, "mpg": 22, "trunk": 230, "glove": 9, "seats": 5, "cyl": 6, "rough": 0.50, "driven": "f",
		"wild": ["maroon", "silver", "white", "gold", "black", "navy"], "look": {"grille": "cross", "bumper": "paint"}, "lot": [7, 7, 5, 6]},
	# --- what the other car dealers sell (Dealer)
	"nevermore": {"n": "GMSick Sierra Nevermore", "shape": "crew_pickup", "class": HEAVY, "mass": 2520, "hp": 355, "top": 112, "tank": 26.0, "mpg": 16, "trunk": 1400, "glove": 11, "seats": 6, "cyl": 8, "rough": 0.94, "driven": {"4": 85, "r": 15},
		"wild": ["black", "white", "maroon", "silver", "navy"], "look": {"grille": "cross", "chrome": true, "steps": true}, "lot": [0, 0, 0, 0]},
	"yuckon": {"n": "GMSick Yuck-On", "shape": "big_suv", "class": HEAVY, "mass": 2560, "hp": 355, "top": 112, "tank": 26.0, "mpg": 16, "trunk": 560, "glove": 12, "seats": 8, "cyl": 8, "rough": 0.90, "driven": {"4": 80, "r": 20},
		"wild": ["black", "white", "green", "silver"], "look": {"grille": "cross", "chrome": true, "rack": true, "steps": true}, "lot": [0, 0, 0, 0]},
	"escalate": {"n": "Cadaverlac Escalate", "shape": "huge_suv", "class": HEAVY, "mass": 2780, "hp": 403, "top": 112, "tank": 31.0, "mpg": 13, "trunk": 620, "glove": 13, "seats": 7, "cyl": 8, "rough": 0.82, "driven": {"a": 90, "r": 10},
		"wild": ["black", "black", "white", "gold"], "look": {"grille": "tall", "eyes": "stacked", "chrome": true, "rack": true, "steps": true}, "lot": [0, 0, 0, 0]},
	"scamry": {"n": "Toyoyo Scamry", "shape": "sedan", "class": STANDARD, "mass": 1540, "hp": 178, "top": 118, "tank": 17.0, "mpg": 28, "trunk": 220, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.50, "driven": "f",
		"wild": ["silver", "beige", "white", "gold", "navy", "red"], "look": {"grille": "band", "bumper": "paint"}, "lot": [0, 0, 0, 0]},
	"corolled": {"n": "Toyoyo Corolled Over", "shape": "compact", "class": STANDARD, "mass": 1270, "hp": 132, "top": 112, "tank": 13.2, "mpg": 32, "trunk": 170, "glove": 7, "seats": 5, "cyl": 4, "rough": 0.48, "driven": "f",
		"wild": ["silver", "white", "red", "blue", "black"], "look": {"bumper": "paint", "slit": true}, "lot": [0, 0, 0, 0]},
	"tacoma_tose": {"n": "Toyoyo Tacoma-Tose", "shape": "mid_pickup", "class": HEAVY, "mass": 1960, "hp": 236, "top": 106, "tank": 21.0, "mpg": 18, "trunk": 900, "glove": 9, "seats": 5, "cyl": 6, "rough": 0.96, "driven": {"4": 85, "r": 15},
		"wild": ["silver", "red", "white", "sky", "beige"], "look": {"grille": "band", "flares": true, "steps": true}, "lot": [0, 0, 0, 0]},
	"civic_doody": {"n": "Hondon't Civic Doody", "shape": "bubble", "class": STANDARD, "mass": 1240, "hp": 140, "top": 118, "tank": 13.2, "mpg": 34, "trunk": 160, "glove": 6, "seats": 5, "cyl": 4, "rough": 0.46, "driven": "f",
		"wild": ["brown", "blue", "silver", "red", "black", "brown"], "look": {"grille": "none", "bumper": "paint", "slit": true}, "lot": [0, 0, 0, 0]},
	"discord": {"n": "Hondon't Discord", "shape": "rental", "class": STANDARD, "mass": 1520, "hp": 190, "top": 124, "tank": 18.5, "mpg": 27, "trunk": 200, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.48, "driven": "f",
		"wild": ["silver", "maroon", "black", "white", "beige"], "look": {"grille": "band", "bumper": "paint"}, "lot": [0, 0, 0, 0]},
	"cr_vomit": {"n": "Hondon't CR-Vomit", "shape": "suv", "class": STANDARD, "mass": 1560, "hp": 166, "top": 108, "tank": 15.3, "mpg": 25, "trunk": 420, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.72, "driven": {"a": 70, "f": 30},
		"wild": ["green", "silver", "black", "blue", "beige"], "look": {"grille": "band", "cladding": true, "rack": true}, "lot": [0, 0, 0, 0]},
	"altercation": {"n": "Missan Altercation", "shape": "sedan", "class": STANDARD, "mass": 1450, "hp": 175, "top": 128, "tank": 20.0, "mpg": 27, "trunk": 220, "glove": 7, "seats": 5, "cyl": 4, "rough": 0.46, "driven": "f",
		"wild": ["black", "silver", "maroon", "white", "gold"], "look": {"grille": "band", "eyes": "angry", "bumper": "paint", "slit": true}, "lot": [0, 0, 0, 0]},
	"rogue_state": {"n": "Missan Rogue State", "shape": "round_suv", "class": STANDARD, "mass": 1580, "hp": 170, "top": 114, "tank": 15.9, "mpg": 25, "trunk": 400, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.70, "driven": {"a": 65, "f": 35},
		"wild": ["red", "black", "silver", "white", "navy"], "look": {"grille": "band", "eyes": "angry", "bumper": "paint", "cladding": true}, "lot": [0, 0, 0, 0]},
	"elantrash": {"n": "Hyundie Elantrash", "shape": "compact", "class": STANDARD, "mass": 1290, "hp": 138, "top": 114, "tank": 14.0, "mpg": 30, "trunk": 170, "glove": 7, "seats": 5, "cyl": 4, "rough": 0.44, "driven": "f",
		"wild": ["silver", "green", "red", "white", "sky"], "look": {"grille": "cross", "bumper": "paint"}, "lot": [0, 0, 0, 0]},
	"sonotta": {"n": "Hyundie So-Notta", "shape": "rental", "class": STANDARD, "mass": 1500, "hp": 162, "top": 118, "tank": 17.7, "mpg": 26, "trunk": 210, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.46, "driven": "f",
		"wild": ["beige", "silver", "navy", "white", "black"], "look": {"grille": "band", "chrome": true}, "lot": [0, 0, 0, 0]},
	"soulless": {"n": "Killa Soulless", "shape": "box", "class": STANDARD, "mass": 1300, "hp": 142, "top": 110, "tank": 12.7, "mpg": 29, "trunk": 300, "glove": 7, "seats": 5, "cyl": 4, "rough": 0.52, "driven": "f",
		"wild": ["green", "red", "black", "white", "orange", "yellow"], "look": {"grille": "none", "eyes": "round", "slit": true, "bumper": "paint", "cladding": true}, "lot": [0, 0, 0, 0]},
	"sorrynto": {"n": "Killa Sorrynto", "shape": "round_suv", "class": STANDARD, "mass": 1870, "hp": 192, "top": 112, "tank": 21.0, "mpg": 20, "trunk": 460, "glove": 9, "seats": 7, "cyl": 6, "rough": 0.76, "driven": {"4": 65, "r": 35},
		"wild": ["silver", "white", "maroon", "black"], "look": {"grille": "cross", "rack": true, "cladding": true}, "lot": [0, 0, 0, 0]},
	"jettison": {"n": "Volkswreck Jettison", "shape": "sedan", "class": STANDARD, "mass": 1480, "hp": 150, "top": 122, "tank": 14.5, "mpg": 28, "trunk": 230, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.44, "driven": "f",
		"wild": ["black", "silver", "red", "navy", "white"], "look": {"grille": "band", "eyes": "round", "bumper": "paint"}, "lot": [0, 0, 0, 0]},
	"rabid": {"n": "Volkswreck Rabid", "shape": "hatch", "class": STANDARD, "mass": 1180, "hp": 115, "top": 108, "tank": 14.5, "mpg": 29, "trunk": 260, "glove": 7, "seats": 5, "cyl": 4, "rough": 0.46, "driven": "f",
		"wild": ["white", "red", "yellow", "green", "blue"], "look": {"grille": "band", "eyes": "round"}, "lot": [0, 0, 0, 0]},
	"outburst": {"n": "Subarude Outburst", "shape": "low_wagon", "class": STANDARD, "mass": 1600, "hp": 175, "top": 116, "tank": 18.5, "mpg": 25, "trunk": 440, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.80, "driven": "a", "front": 0.57,
		"wild": ["green", "blue", "white", "silver", "maroon"], "look": {"grille": "cross", "two": "beige", "cladding": true, "rack": true}, "lot": [0, 0, 0, 0]},
	"forlorner": {"n": "Subarude Forlorner", "shape": "suv", "class": STANDARD, "mass": 1510, "hp": 170, "top": 112, "tank": 15.9, "mpg": 25, "trunk": 420, "glove": 8, "seats": 5, "cyl": 4, "rough": 0.84, "driven": "a", "front": 0.56,
		"wild": ["green", "sky", "silver", "beige", "red"], "look": {"grille": "cross", "cladding": true, "rack": true}, "lot": [0, 0, 0, 0]},
	"mazdumb3": {"n": "Mazdumb 3 Brain Cells", "shape": "hatch", "class": STANDARD, "mass": 1290, "hp": 148, "top": 122, "tank": 14.5, "mpg": 29, "trunk": 250, "glove": 7, "seats": 5, "cyl": 4, "rough": 0.44, "driven": "f",
		"wild": ["red", "blue", "silver", "black"], "look": {"grille": "none", "eyes": "angry", "bumper": "paint", "slit": true}, "lot": [0, 0, 0, 0]},
	"me_ouch_a": {"n": "Mazdumb Me-Ouch-a", "shape": "sports", "class": SPORT, "mass": 1110, "hp": 142, "top": 128, "tank": 12.7, "mpg": 26, "trunk": 70, "glove": 5, "seats": 2, "cyl": 4, "rough": 0.34, "driven": "r", "front": 0.51,
		"wild": ["red", "green", "white", "yellow", "blue"], "look": {"pop_up": true, "bumper": "paint", "slit": true}, "lot": [0, 0, 0, 0]},
	"bmwhy": {"n": "BMWhy 3-Serious", "shape": "coupe", "class": SPORT, "mass": 1500, "hp": 230, "top": 148, "tank": 16.1, "mpg": 23, "trunk": 190, "glove": 7, "seats": 5, "cyl": 6, "rough": 0.40, "driven": {"r": 55, "a": 45}, "front": 0.51,
		"wild": ["black", "silver", "navy", "white"], "look": {"grille": "split", "eyes": "twin", "bumper": "paint"}, "lot": [0, 0, 0, 0]},
	"mercedeath": {"n": "Mercedeath-Bends S-Cuse", "shape": "big", "class": SPORT, "mass": 1900, "hp": 302, "top": 142, "tank": 23.2, "mpg": 18, "trunk": 260, "glove": 9, "seats": 5, "cyl": 8, "rough": 0.42, "driven": {"r": 55, "a": 45},
		"wild": ["black", "silver", "maroon", "white"], "look": {"grille": "tall", "chrome": true}, "lot": [0, 0, 0, 0]},
	"porschlub": {"n": "Porschlub 9-Oh-No", "shape": "sports", "class": SPORT, "mass": 1450, "hp": 345, "top": 172, "tank": 16.9, "mpg": 19, "trunk": 60, "glove": 5, "seats": 2, "cyl": 6, "rough": 0.30, "driven": {"r": 70, "a": 30}, "front": 0.39,
		"wild": ["silver", "red", "yellow", "black"], "look": {"grille": "none", "eyes": "round", "bumper": "paint", "spoiler": true}, "lot": [0, 0, 0, 0]},
	"land_roller": {"n": "Land Roller Discomfort", "shape": "tall_suv", "class": HEAVY, "mass": 2300, "hp": 188, "top": 106, "tank": 24.6, "mpg": 13, "trunk": 480, "glove": 9, "seats": 7, "cyl": 8, "rough": 0.96, "driven": "4",
		"wild": ["green", "white", "beige", "black"], "look": {"grille": "cross", "eyes": "round", "rack": true, "flares": true, "steps": true}, "lot": [0, 0, 0, 0]},
	# --- not at houses
	"sheriff": {"n": "Chevrolame Tahoax", "shape": "big_suv", "class": HEAVY, "mass": 2480, "hp": 320, "top": 122, "tank": 26.0, "mpg": 14, "trunk": 480, "glove": 12, "seats": 5, "cyl": 8, "rough": 0.88, "driven": {"4": 70, "r": 30},
		"wild": ["white", "black"], "look": {"grille": "split", "eyes": "stacked", "bar": true, "stripe": "gold", "push": true, "words": "SHERIFF"}, "lot": [0, 0, 0, 1]},
	"police": {"n": "Fjord Crown Defeatoria", "shape": "big", "class": HEAVY, "mass": 1830, "hp": 210, "top": 130, "tank": 20.0, "mpg": 17, "trunk": 240, "glove": 10, "seats": 5, "cyl": 8, "rough": 0.56, "driven": "r",
		"wild": ["white"], "look": {"bar": true, "stripe": "navy", "push": true, "words": "POLICE"}, "lot": [0, 0, 0, 1]},
	"trooper": {"n": "Fjord Crown Defeatoria", "shape": "big", "class": HEAVY, "mass": 1830, "hp": 210, "top": 130, "tank": 20.0, "mpg": 17, "trunk": 240, "glove": 10, "seats": 5, "cyl": 8, "rough": 0.56, "driven": "r",
		"wild": ["trooper"], "look": {"bubble": true, "push": true, "words": "STATE TROOPER"}, "lot": [0, 0, 0, 1]},
	"taxi": {"n": "Fjord Crown Defeatoria", "shape": "big", "class": STANDARD, "mass": 1790, "hp": 190, "top": 112, "tank": 20.0, "mpg": 18, "trunk": 240, "glove": 10, "seats": 5, "cyl": 8, "rough": 0.52, "driven": "r",
		"wild": ["taxi"], "look": {"sign": true, "stripe": "black", "words": "TAXI"}, "lot": [0, 0, 0, 1]},
	"ambulance": {"n": "Fjord Ambulame", "shape": "van", "class": HEAVY, "mass": 2650, "hp": 210, "top": 96, "tank": 35.0, "mpg": 13, "trunk": 900, "glove": 10, "seats": 2, "cyl": 8, "rough": 0.6, "driven": "r", "front": 0.42,
		"wild": ["white"], "look": {"bar": true, "stripe": "orange", "words": "AMBULANCE"}, "lot": [0, 0, 0, 1]},
	"upset": {"n": "Grumbling Step Van", "shape": "step_van", "class": HEAVY, "mass": 3400, "hp": 155, "top": 74, "tank": 30.0, "mpg": 10, "trunk": 5000, "glove": 10, "seats": 1, "cyl": 6, "rough": 0.55, "driven": "r", "front": 0.44,
		"wild": ["brown"], "look": {"words": "UPSet"}, "lot": [0, 0, 0, 2]},
	"fedup": {"n": "Grumbling Step Van", "shape": "step_van", "class": HEAVY, "mass": 3400, "hp": 155, "top": 74, "tank": 30.0, "mpg": 10, "trunk": 5000, "glove": 10, "seats": 1, "cyl": 6, "rough": 0.55, "driven": "r", "front": 0.44,
		"wild": ["white"], "look": {"stripe": "plum", "words": "FedUp"}, "lot": [0, 0, 0, 2]},
	# --- in fire stations (Firehouse) and before them. Loads and weights of real ones, with the water in their tanks
	"fire_pumper": {"n": "Fierce Enforcer Pumper", "shape": "fire_engine", "class": HEAVY, "mass": 14500, "hp": 450, "top": 68, "tank": 65.0, "mpg": 5, "trunk": 2400, "glove": 14, "seats": 6, "cyl": 6, "rough": 0.50, "driven": "r", "front": 0.43,
		"wild": ENGINES, "look": {"chrome": true, "stripe": "white", "steps": true, "eyes": "stacked"}, "lot": [0, 0, 0, 0.25]},
	"fire_ladder": {"n": "Flee-One Ladder Truck", "shape": "fire_ladder", "class": HEAVY, "mass": 24000, "hp": 500, "top": 64, "tank": 65.0, "mpg": 4, "trunk": 2600, "glove": 14, "seats": 6, "cyl": 6, "rough": 0.44, "driven": "r", "front": 0.43,
		"wild": ENGINES, "look": {"chrome": true, "stripe": "white", "steps": true, "eyes": "stacked"}, "lot": [0, 0, 0, 0]},
	"fire_tanker": {"n": "Freightloser Water Tanker", "shape": "fire_tank", "class": HEAVY, "mass": 19000, "hp": 390, "top": 65, "tank": 60.0, "mpg": 5, "trunk": 1100, "glove": 14, "seats": 2, "cyl": 6, "rough": 0.52, "driven": "r", "front": 0.40,
		"wild": ENGINES, "look": {"chrome": true, "stripe": "white"}, "lot": [0, 0, 0, 0]},
	"fire_rescue": {"n": "Fjord F-Minus 550 Rescue", "shape": "fire_box", "class": HEAVY, "mass": 7300, "hp": 325, "top": 76, "tank": 40.0, "mpg": 8, "trunk": 3800, "glove": 14, "seats": 2, "cyl": 8, "rough": 0.58, "driven": {"r": 50, "4": 50}, "front": 0.43,
		"wild": ENGINES, "look": {"chrome": true, "stripe": "white"}, "lot": [0, 0, 0, 0]},
	"fire_brush": {"n": "Fjord F-Minus Brush Truck", "shape": "big_pickup", "class": HEAVY, "mass": 3900, "hp": 325, "top": 92, "tank": 34.0, "mpg": 11, "trunk": 900, "glove": 12, "seats": 3, "cyl": 8, "rough": 0.95, "driven": "4",
		"wild": ENGINES, "look": {"bar": true, "stripe": "white", "push": true, "flares": true, "skid": true, "words": "FIRE"}, "lot": [0, 0, 0, 0]},
	# --- to move a household in, or into: sizes, weights and loads of the real ones
	"u_howl": {"n": "U-Howl 15 Foot Moving Truck", "shape": "moving_truck", "class": HEAVY, "mass": 3760, "hp": 305, "top": 80, "tank": 40.0, "mpg": 10, "trunk": 6385, "glove": 12, "seats": 2, "cyl": 8, "rough": 0.52, "driven": "r", "front": 0.44,
		"wild": ["white"], "look": {"two": "orange"}, "lot": [0.7, 0.8, 0.4, 2]},
	"u_howl_big": {"n": "U-Howl 26 Foot Super Howler", "shape": "big_moving_truck", "class": HEAVY, "mass": 6040, "hp": 320, "top": 72, "tank": 60.0, "mpg": 9, "trunk": 12859, "glove": 14, "seats": 2, "cyl": 10, "rough": 0.50, "driven": "r", "front": 0.43,
		"wild": ["white"], "look": {"two": "orange"}, "lot": [0.2, 0.4, 0.2, 1.2]},
	"penskunk": {"n": "Penskunk Rental Truck", "shape": "box_truck", "class": HEAVY, "mass": 5000, "hp": 240, "top": 74, "tank": 50.0, "mpg": 10, "trunk": 9600, "glove": 14, "seats": 2, "cyl": 6, "rough": 0.52, "driven": "r", "front": 0.43,
		"wild": ["skunk"], "look": {"fairing": true}, "lot": [0.4, 0.5, 0.2, 1.5]},
	"allmart_truck": {"n": "All-Mart Delivery Truck", "shape": "box_truck", "class": HEAVY, "mass": 5000, "hp": 240, "top": 74, "tank": 50.0, "mpg": 10, "trunk": 9600, "glove": 14, "seats": 2, "cyl": 6, "rough": 0.52, "driven": "r", "front": 0.43,
		"wild": ["white"], "look": {"fairing": true, "two": "blue"}, "lot": [0, 0, 0, 1]},
	"weijer_truck": {"n": "Weijer Delivery Truck", "shape": "box_truck", "class": HEAVY, "mass": 5000, "hp": 240, "top": 74, "tank": 50.0, "mpg": 10, "trunk": 9600, "glove": 14, "seats": 2, "cyl": 6, "rough": 0.52, "driven": "r", "front": 0.43,
		"wild": ["white"], "look": {"fairing": true, "two": "red"}, "lot": [0, 0, 0, 1]},
	"blunder": {"n": "Blunder Bread Truck", "shape": "long_step_van", "class": HEAVY, "mass": 4200, "hp": 200, "top": 74, "tank": 40.0, "mpg": 10, "trunk": 7000, "glove": 10, "seats": 1, "cyl": 6, "rough": 0.52, "driven": "r", "front": 0.43,
		"wild": ["white"], "look": {}, "lot": [0, 0, 0, 1]},
	"postal": {"n": "Postal Disservice Truck", "shape": "long_step_van", "class": HEAVY, "mass": 4200, "hp": 200, "top": 74, "tank": 40.0, "mpg": 10, "trunk": 7000, "glove": 10, "seats": 1, "cyl": 6, "rough": 0.52, "driven": "r", "front": 0.43,
		"wild": ["white"], "look": {}, "lot": [0, 0, 0, 1]},
	"scamazon": {"n": "Dodgy PooMaster", "shape": "tall_van", "class": HEAVY, "mass": 2290, "hp": 280, "top": 98, "tank": 24.0, "mpg": 15, "trunk": 3880, "glove": 10, "seats": 2, "cyl": 6, "rough": 0.55, "driven": "f", "front": 0.56,
		"wild": ["slate"], "look": {"grille": "cross"}, "lot": [0.8, 1.2, 0.3, 3]},
	"poomaster": {"n": "Dodgy PooMaster", "shape": "tall_van", "class": HEAVY, "mass": 2290, "hp": 280, "top": 98, "tank": 24.0, "mpg": 15, "trunk": 3880, "glove": 10, "seats": 2, "cyl": 6, "rough": 0.55, "driven": "f", "front": 0.56,
		"wild": ["white", "white", "silver", "navy", "white", "red"], "look": {"grille": "cross"}, "lot": [1.6, 1.6, 1.6, 3]},
	# --- the army's
	"bumvee": {"n": "AM Generous Bum Vee", "shape": "bumvee", "class": HEAVY, "mass": 2900, "hp": 190, "top": 72, "tank": 25.0, "mpg": 11, "trunk": 1500, "glove": 10, "seats": 4, "cyl": 8, "rough": 1.0, "driven": "4", "front": 0.50,
		"wild": ["olive", "olive", "desert"], "look": {"grille": "slots", "eyes": "round", "bumper": true, "army": "top"}, "lot": [0, 0, 0, 0]},
	"bumvee_gun": {"n": "AM Generous Bum Vee Gun Truck", "shape": "bumvee", "class": HEAVY, "mass": 3500, "hp": 190, "top": 68, "tank": 25.0, "mpg": 10, "trunk": 1200, "glove": 10, "seats": 4, "cyl": 8, "rough": 1.0, "driven": "4", "front": 0.48,
		"wild": ["olive", "desert", "olive"], "look": {"grille": "slots", "eyes": "round", "bumper": true, "army": "gun", "guard": true}, "lot": [0, 0, 0, 0]},
	"bumvee_cargo": {"n": "AM Generous Bum Vee Cargo", "shape": "bumvee_bed", "class": HEAVY, "mass": 2600, "hp": 190, "top": 74, "tank": 25.0, "mpg": 12, "trunk": 2500, "glove": 10, "seats": 2, "cyl": 8, "rough": 1.0, "driven": "4", "front": 0.52,
		"wild": ["olive"], "look": {"grille": "slots", "eyes": "round", "bumper": true, "army": "canvas"}, "lot": [0, 0, 0, 0]},
	"oshgosh": {"n": "Oshgosh B'Tough Army Truck", "shape": "army_truck", "class": HEAVY, "mass": 9900, "hp": 330, "top": 62, "tank": 54.0, "mpg": 6, "trunk": 10000, "glove": 14, "seats": 3, "cyl": 6, "rough": 0.90, "driven": "4", "front": 0.44,
		"wild": ["olive"], "look": {"grille": "slots", "eyes": "round", "bumper": true, "army": "canvas"}, "lot": [0, 0, 0, 0]},
	"blast_buggy": {"n": "Oshgosh Blast Buggy", "shape": "blast", "class": HEAVY, "mass": 6400, "hp": 340, "top": 72, "tank": 42.0, "mpg": 8, "trunk": 3500, "glove": 12, "seats": 4, "cyl": 8, "rough": 1.0, "driven": "4", "front": 0.48,
		"wild": ["desert"], "look": {"grille": "slots", "eyes": "", "bumper": true, "army": "gun", "tan": true}, "lot": [0, 0, 0, 0]},
	# Somebody bought one from the army and moved into it. There are very few: see RARE.
	"bumvee_camper": {"n": "Bum Vee Camper", "shape": "bumvee_camper", "class": HEAVY, "mass": 3900, "hp": 190, "top": 65, "tank": 42.0, "mpg": 9, "trunk": 2600, "glove": 10, "seats": 2, "cyl": 8, "rough": 1.0, "driven": "4", "front": 0.42,
		"wild": ["sage", "sage", "desert"], "look": {"grille": "slots", "eyes": "round", "bumper": true}, "lot": [0, 0, 0, 0]},
	# The same for those who only go to the mall in it.
	"bummer": {"n": "Bummer H-None", "shape": "hummer", "class": HEAVY, "mass": 3270, "hp": 195, "top": 83, "tank": 42.0, "mpg": 9, "trunk": 1400, "glove": 12, "seats": 4, "cyl": 8, "rough": 1.0, "driven": "4", "front": 0.50,
		"wild": ["yellow", "black", "red", "silver", "green", "white"], "look": {"grille": "slots", "eyes": "round", "chrome": true, "rack": true, "steps": true}, "lot": [0.25, 0.5, 0.25, 0.4]},
}

## Flat, a little faded paint (sRGB).
const COLORS := {
	"white": Color(0.80, 0.80, 0.77), "black": Color(0.13, 0.13, 0.14), "silver": Color(0.58, 0.59, 0.60), "beige": Color(0.68, 0.61, 0.49),
	"gold": Color(0.60, 0.51, 0.33), "red": Color(0.62, 0.13, 0.11), "maroon": Color(0.36, 0.11, 0.13), "yellow": Color(0.80, 0.64, 0.16),
	"green": Color(0.15, 0.29, 0.21), "teal": Color(0.14, 0.42, 0.42), "sky": Color(0.42, 0.57, 0.68), "blue": Color(0.17, 0.29, 0.52),
	"navy": Color(0.13, 0.17, 0.30), "plum": Color(0.35, 0.18, 0.42), "orange": Color(0.78, 0.34, 0.10), "brown": Color(0.29, 0.19, 0.12),
	"trooper": Color(0.12, 0.27, 0.58), "taxi": Color(0.84, 0.60, 0.08),
	"engine_red": Color(0.60, 0.09, 0.08), "lime": Color(0.66, 0.70, 0.12), "engine_white": Color(0.80, 0.79, 0.75), "engine_dark": Color(0.40, 0.07, 0.09),
	"skunk": Color(0.86, 0.70, 0.10), "slate": Color(0.15, 0.20, 0.25),
	"olive": Color(0.29, 0.33, 0.22), "sage": Color(0.27, 0.32, 0.27), "desert": Color(0.59, 0.50, 0.36),
}
const SAID := {"engine_red": "red", "lime": "lime green", "engine_white": "white", "engine_dark": "dark red", "trooper": "blue", "taxi": "yellow", "sky": "light blue", "navy": "dark blue", "skunk": "yellow", "slate": "dark gray", "olive": "olive green", "sage": "sage green", "desert": "desert tan"}


static func shape(kind: String) -> Dictionary:
	return SHAPES[ALL[kind].shape]


## Height of the floor of a pickup's bed.
static func bed_floor(s: Dictionary) -> float:
	return maxf(float(s.low) + 0.22, float(s.r) * 1.75)


## The room in the back of a kind, in the frame of the car (forward is -Z, y from the street), its floor at the bottom: the back of a
## truck, or the open bed of a pickup. Nothing for those without.
static func hold(kind: String) -> AABB:
	var s := shape(kind)
	if s.form == "pickup":
		var half := float(s.wide) * 0.5 - 0.13                   # as CarMaker._bed()
		var from := float(s.s_glass) + 0.04
		return AABB(Vector3(-half, bed_floor(s), from - float(s.long) * 0.5), Vector3(half * 2.0, 2.4, float(s.long) - 0.06 - from))
	if not s.has("cargo"):
		return AABB()
	var c: Dictionary = s.cargo
	return AABB(Vector3(-float(c.half), c.floor, float(c.from) - float(s.long) * 0.5), Vector3(float(c.half) * 2.0, float(c.top) - float(c.floor), float(c.to) - float(c.from)))


## And the shelf over the cab that some trucks have. It is open to the room behind it.
static func loft(kind: String) -> AABB:
	var s := shape(kind)
	if not s.has("loft"):
		return AABB()
	var c: Dictionary = s.cargo
	return AABB(Vector3(-float(c.half), s.loft.floor, float(s.loft.from) - float(s.long) * 0.5), Vector3(float(c.half) * 2.0, float(c.top) - float(s.loft.floor), float(c.from) - float(s.loft.from)))


## The part of its weight that stands on the front wheels when it is empty.
static func front(kind: String) -> float:
	var i: Dictionary = ALL[kind]
	return i.get("front", FRONT.f if drives(kind)[0] in ["f", "a"] and not "r" in drives(kind) else FRONT.pickup if shape(kind).form == "pickup" else FRONT.other)


## Which wheels may be driven: keys of Traction.DRIVES, the most common first.
static func drives(kind: String) -> Array:
	var d: Variant = ALL[kind].driven
	return [d] if d is String else (d as Dictionary).keys()


## Can one walk into its back?
static func walk_in(kind: String) -> bool:
	return shape(kind).has("cargo")


## Two, or four?
static func doors(kind: String) -> int:
	return 2 if (shape(kind).s_door as Array).size() == 2 else 4


static func paint(kind: String, look: int) -> Color:
	var list: Array = ALL[kind].wild
	return COLORS[list[posmod(look, list.size())]]


## "White Phonytiac Grand Scam"
static func title(kind: String, look: int) -> String:
	var list: Array = ALL[kind].wild
	var c: String = list[posmod(look, list.size())]
	return "%s %s" % [String(SAID.get(c, c)).capitalize().replace("Light Blue", "Light blue").replace("Dark Blue", "Dark blue").replace("Dark Gray", "Dark gray").replace("Dark Red", "Dark red").replace("Lime Green", "Lime green").replace("Olive Green", "Olive green").replace("Sage Green", "Sage green").replace("Desert Tan", "Desert tan"), ALL[kind].n]


## A kind for a place: 0 a house in town, 1 the suburbs, 2 the country, 3 the open road. r from 0 to 1.
static func pick(place: int, r: float) -> String:
	if fposmod(r * 9173.0, 1.0) < RARE[place]:
		return "bumvee_camper"
	var sum := 0.0
	for k: String in ALL:
		sum += float(ALL[k].lot[place])
	r *= sum
	for k: String in ALL:
		r -= float(ALL[k].lot[place])
		if r < 0.0:
			return k
	return "crapalier"
