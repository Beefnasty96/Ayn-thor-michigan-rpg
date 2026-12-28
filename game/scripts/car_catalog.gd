class_name CarCatalog
extends RefCounted
## The kinds of cars: their shapes (for CarMaker), what they weigh, how they drive and where they are found. The makes are
## made up. Safe on worker threads.

enum { STANDARD, HEAVY, SPORT }              ## parts only fit cars of the same class
const CLASSES := ["standard", "heavy-duty", "sport"]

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
	"step_van": {"form": "van", "long": 6.20, "wide": 2.14, "high": 2.78, "low": 0.42, "axle": 0.94, "base": 3.70, "r": 0.41, "nose": 1.12, "cowl": 1.32, "deck": 1.40, "tail": 1.30,
		"s_cowl": 0.52, "s_roof": 0.86, "s_back": 6.10, "s_glass": 6.16, "s_door": [0.98, 1.92], "seat": [1.70, 1.02], "square": true},
}

## All kinds. mass kg with the driver, hp, top mph, tank gallons, mpg, trunk / glove pounds, cyl cylinders, rough = how well
## it does off the road, driven "f" "r" "4". `wild` the colors it comes in (names in COLORS), `look` see CarMaker, `lot` how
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
	"roadmonster": {"n": "Puick Roadmonster", "shape": "wagon", "class": STANDARD, "mass": 2010, "hp": 180, "top": 108, "tank": 22.0, "mpg": 17, "trunk": 420, "glove": 10, "seats": 8, "cyl": 8, "rough": 0.52, "driven": "r",
		"wild": ["maroon", "beige", "navy", "green", "white"], "look": {"chrome": true, "wood": true, "rack": true}, "lot": [3, 7, 5, 4]},
	"rustang": {"n": "Fjord Rustang", "shape": "coupe", "class": SPORT, "mass": 1480, "hp": 225, "top": 138, "tank": 15.4, "mpg": 19, "trunk": 120, "glove": 7, "seats": 4, "cyl": 8, "rough": 0.45, "driven": "r",
		"wild": ["red", "black", "yellow", "blue", "white"], "look": {"spoiler": true, "stripes": true}, "lot": [4, 4, 3, 4]},
	"corrodette": {"n": "Chevrolame Corrodette", "shape": "sports", "class": SPORT, "mass": 1510, "hp": 300, "top": 160, "tank": 20.0, "mpg": 18, "trunk": 90, "glove": 6, "seats": 2, "cyl": 8, "rough": 0.36, "driven": "r",
		"wild": ["red", "yellow", "black", "white"], "look": {"pop_up": true}, "lot": [1, 2, 1, 1]},
	"exploder": {"n": "Fjord Exploder", "shape": "suv", "class": HEAVY, "mass": 1960, "hp": 160, "top": 102, "tank": 19.3, "mpg": 17, "trunk": 420, "glove": 10, "seats": 5, "cyl": 6, "rough": 0.86, "driven": "4",
		"wild": ["green", "maroon", "white", "navy", "black", "beige"], "look": {"two": "beige", "rack": true, "flares": true}, "lot": [7, 14, 10, 9]},
	"scarokee": {"n": "Creep Scarokee", "shape": "box", "class": HEAVY, "mass": 1560, "hp": 190, "top": 108, "tank": 20.2, "mpg": 18, "trunk": 380, "glove": 8, "seats": 5, "cyl": 6, "rough": 0.95, "driven": "4",
		"wild": ["red", "green", "white", "navy", "black"], "look": {"grille": "slots", "flares": true, "cladding": true, "rack": true}, "lot": [6, 9, 11, 8]},
	"deranger": {"n": "Fjord Deranger", "shape": "small_pickup", "class": STANDARD, "mass": 1390, "hp": 112, "top": 98, "tank": 16.3, "mpg": 23, "trunk": 620, "glove": 7, "seats": 2, "cyl": 4, "rough": 0.76, "driven": "r",
		"wild": ["red", "white", "teal", "blue", "black"], "look": {}, "lot": [5, 5, 9, 7]},
	"f_minus": {"n": "Fjord F-Minus 150", "shape": "pickup", "class": HEAVY, "mass": 1990, "hp": 205, "top": 104, "tank": 34.5, "mpg": 15, "trunk": 1000, "glove": 12, "seats": 3, "cyl": 8, "rough": 0.86, "driven": "r",
		"wild": ["white", "red", "blue", "green", "black", "beige"], "look": {"chrome": true, "two": "silver"}, "lot": [7, 8, 20, 12]},
	"ramshackle": {"n": "Dodgy Ramshackle 2500", "shape": "big_pickup", "class": HEAVY, "mass": 2650, "hp": 230, "top": 100, "tank": 34.0, "mpg": 13, "trunk": 1300, "glove": 12, "seats": 5, "cyl": 8, "rough": 1.0, "driven": "4",
		"wild": ["red", "black", "white", "green", "navy"], "look": {"grille": "cross", "chrome": true, "flares": true}, "lot": [2, 4, 12, 6]},
	"scaravan": {"n": "Dodgy Scaravan", "shape": "minivan", "class": STANDARD, "mass": 1720, "hp": 150, "top": 104, "tank": 20.0, "mpg": 20, "trunk": 360, "glove": 9, "seats": 7, "cyl": 6, "rough": 0.52, "driven": "f",
		"wild": ["teal", "maroon", "white", "navy", "beige", "green"], "look": {"rack": true}, "lot": [8, 14, 7, 8]},
	"econo_lie": {"n": "Fjord Econo-Lie", "shape": "van", "class": HEAVY, "mass": 2310, "hp": 200, "top": 96, "tank": 35.0, "mpg": 14, "trunk": 1500, "glove": 10, "seats": 2, "cyl": 8, "rough": 0.6, "driven": "r",
		"wild": ["white", "white", "white", "navy", "beige"], "look": {}, "lot": [3, 2, 3, 5]},
	# --- not at houses
	"police": {"n": "Fjord Crown Defeatoria", "shape": "big", "class": HEAVY, "mass": 1830, "hp": 210, "top": 130, "tank": 20.0, "mpg": 17, "trunk": 240, "glove": 10, "seats": 5, "cyl": 8, "rough": 0.56, "driven": "r",
		"wild": ["white"], "look": {"bar": true, "stripe": "navy", "push": true, "words": "POLICE"}, "lot": [0, 0, 0, 1]},
	"trooper": {"n": "Fjord Crown Defeatoria", "shape": "big", "class": HEAVY, "mass": 1830, "hp": 210, "top": 130, "tank": 20.0, "mpg": 17, "trunk": 240, "glove": 10, "seats": 5, "cyl": 8, "rough": 0.56, "driven": "r",
		"wild": ["trooper"], "look": {"bubble": true, "push": true, "words": "STATE TROOPER"}, "lot": [0, 0, 0, 1]},
	"taxi": {"n": "Fjord Crown Defeatoria", "shape": "big", "class": STANDARD, "mass": 1790, "hp": 190, "top": 112, "tank": 20.0, "mpg": 18, "trunk": 240, "glove": 10, "seats": 5, "cyl": 8, "rough": 0.52, "driven": "r",
		"wild": ["taxi"], "look": {"sign": true, "stripe": "black", "words": "TAXI"}, "lot": [0, 0, 0, 1]},
	"ambulance": {"n": "Fjord Ambulame", "shape": "van", "class": HEAVY, "mass": 2650, "hp": 210, "top": 96, "tank": 35.0, "mpg": 13, "trunk": 900, "glove": 10, "seats": 2, "cyl": 8, "rough": 0.6, "driven": "r",
		"wild": ["white"], "look": {"bar": true, "stripe": "orange", "words": "AMBULANCE"}, "lot": [0, 0, 0, 1]},
	"upset": {"n": "Grumbling Step Van", "shape": "step_van", "class": HEAVY, "mass": 3400, "hp": 155, "top": 74, "tank": 30.0, "mpg": 10, "trunk": 2400, "glove": 10, "seats": 1, "cyl": 6, "rough": 0.55, "driven": "r",
		"wild": ["brown"], "look": {"words": "UPSet"}, "lot": [0, 0, 0, 2]},
	"fedup": {"n": "Grumbling Step Van", "shape": "step_van", "class": HEAVY, "mass": 3400, "hp": 155, "top": 74, "tank": 30.0, "mpg": 10, "trunk": 2400, "glove": 10, "seats": 1, "cyl": 6, "rough": 0.55, "driven": "r",
		"wild": ["white"], "look": {"stripe": "plum", "words": "FedUp"}, "lot": [0, 0, 0, 2]},
}

## Flat, a little faded paint (sRGB).
const COLORS := {
	"white": Color(0.80, 0.80, 0.77), "black": Color(0.13, 0.13, 0.14), "silver": Color(0.58, 0.59, 0.60), "beige": Color(0.68, 0.61, 0.49),
	"gold": Color(0.60, 0.51, 0.33), "red": Color(0.62, 0.13, 0.11), "maroon": Color(0.36, 0.11, 0.13), "yellow": Color(0.80, 0.64, 0.16),
	"green": Color(0.15, 0.29, 0.21), "teal": Color(0.14, 0.42, 0.42), "sky": Color(0.42, 0.57, 0.68), "blue": Color(0.17, 0.29, 0.52),
	"navy": Color(0.13, 0.17, 0.30), "plum": Color(0.35, 0.18, 0.42), "orange": Color(0.78, 0.34, 0.10), "brown": Color(0.29, 0.19, 0.12),
	"trooper": Color(0.12, 0.27, 0.58), "taxi": Color(0.84, 0.60, 0.08),
}
const SAID := {"trooper": "blue", "taxi": "yellow", "sky": "light blue", "navy": "dark blue"}


static func shape(kind: String) -> Dictionary:
	return SHAPES[ALL[kind].shape]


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
	return "%s %s" % [String(SAID.get(c, c)).capitalize().replace("Light Blue", "Light blue").replace("Dark Blue", "Dark blue"), ALL[kind].n]


## A kind for a place: 0 a house in town, 1 the suburbs, 2 the country, 3 the open road. r from 0 to 1.
static func pick(place: int, r: float) -> String:
	var sum := 0.0
	for k: String in ALL:
		sum += float(ALL[k].lot[place])
	r *= sum
	for k: String in ALL:
		r -= float(ALL[k].lot[place])
		if r < 0.0:
			return k
	return "crapalier"
