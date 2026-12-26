class_name BoatCatalog
extends RefCounted
## Every canoe and kayak of the game: its shape, what it is made of, how it handles and in which colors it comes.
## BoatMaker builds them from these numbers, Boat makes them float. A new one is one more entry here.
##
##   long, wide      meters
##   deep, bow       height of the side in the middle and at the ends
##   rocker          how much the bottom rises toward the ends
##   full, blunt     outline from above: 1 - |u|^full, to the power of blunt (0.5 round ends, 1 pointed)
##   boxy            cross section: 1 a V, 2 round, 4 flat with hard corners
##   draft           how deep it lies in the water with somebody in it
##   mass            kg, empty
##   speed           m/s of a steady stroke (people here also walk about three times as fast as real ones)
##   turn            how fast it comes around, radians per second
##   grip            how well it holds its line instead of slipping sideways
##   seat            [z, height] of the paddler's hips; -z is the bow
##   often           how common it is; "where" changes that on some waters: (g)reat lake, (l)ake, (p)ond, (r)iver
##   looks           [[color, second color, trim, share], ...]

const CANOE := "canoe"
const KAYAK := "kayak"

const RED := Color(0.62, 0.08, 0.06)
const GREEN := Color(0.08, 0.25, 0.14)
const BLUE := Color(0.07, 0.20, 0.45)
const ORANGE := Color(0.86, 0.33, 0.05)
const YELLOW := Color(0.90, 0.68, 0.07)
const LIME := Color(0.52, 0.74, 0.10)
const TEAL := Color(0.05, 0.47, 0.50)
const SKY := Color(0.20, 0.55, 0.80)
const PINK := Color(0.86, 0.25, 0.47)
const PURPLE := Color(0.33, 0.14, 0.45)
const OLIVE := Color(0.27, 0.29, 0.16)
const SAND := Color(0.62, 0.54, 0.38)
const WHITE := Color(0.86, 0.86, 0.83)
const GREY := Color(0.45, 0.47, 0.48)
const BLACK := Color(0.06, 0.06, 0.065)
const ASH := Color(0.66, 0.50, 0.31)
const CHERRY := Color(0.40, 0.19, 0.10)
const CEDAR := Color(0.55, 0.31, 0.16)
const ALLOY := Color(0.66, 0.68, 0.70)

const ALL := {
	# ---------------------------------------------------------------- canoes
	"lake": {"name": "Plastic canoe", "type": CANOE, "stuff": "plastic", "long": 4.90, "wide": 0.92, "deep": 0.35, "bow": 0.56, "rocker": 0.03,
		"full": 2.3, "blunt": 0.80, "boxy": 3.0, "draft": 0.10, "mass": 32.0, "speed": 4.3, "turn": 0.75, "grip": 2.6,
		"seat": [0.95, 0.27], "benches": [0.95, -1.15], "thwarts": [0.0], "paddle": "single", "often": 16, "where": {"r": 1.6},
		"looks": [[GREEN, Color(0.42, 0.40, 0.34), BLACK, 5], [RED, Color(0.42, 0.40, 0.34), BLACK, 5], [BLUE, Color(0.42, 0.40, 0.34), BLACK, 3],
			[SAND, Color(0.42, 0.40, 0.34), BLACK, 2], [OLIVE, OLIVE, BLACK, 2]]},
	"rental": {"name": "Rental canoe", "type": CANOE, "stuff": "plastic", "long": 4.75, "wide": 0.94, "deep": 0.36, "bow": 0.54, "rocker": 0.03,
		"full": 2.4, "blunt": 0.78, "boxy": 3.2, "draft": 0.10, "mass": 36.0, "speed": 4.0, "turn": 0.75, "grip": 2.5, "number": true,
		"seat": [0.92, 0.27], "benches": [0.92, -1.1, 0.0], "thwarts": [], "paddle": "single", "often": 3, "where": {"r": 5.0, "g": 0.0},
		"looks": [[RED, Color(0.45, 0.43, 0.38), BLACK, 2], [YELLOW, Color(0.45, 0.43, 0.38), BLACK, 2], [GREEN, Color(0.45, 0.43, 0.38), BLACK, 2]]},
	"aluminum": {"name": "Aluminum canoe", "type": CANOE, "stuff": "metal", "long": 5.18, "wide": 0.91, "deep": 0.33, "bow": 0.53, "rocker": 0.02,
		"full": 2.6, "blunt": 0.72, "boxy": 3.4, "draft": 0.10, "mass": 34.0, "speed": 4.4, "turn": 0.62, "grip": 2.9, "keel": true,
		"seat": [1.05, 0.26], "benches": [1.05, -1.3], "thwarts": [-0.5, 0.45], "paddle": "single", "often": 13, "where": {"r": 1.3},
		"looks": [[ALLOY, ALLOY, ALLOY, 7], [Color(0.19, 0.28, 0.20), ALLOY, ALLOY, 2], [Color(0.42, 0.10, 0.08), ALLOY, ALLOY, 1]]},
	"strip": {"name": "Cedar-strip canoe", "type": CANOE, "stuff": "strips", "long": 4.95, "wide": 0.88, "deep": 0.32, "bow": 0.60, "rocker": 0.04,
		"full": 2.2, "blunt": 0.86, "boxy": 2.6, "draft": 0.10, "mass": 25.0, "speed": 4.8, "turn": 0.72, "grip": 2.7, "cane": true,
		"seat": [0.95, 0.26], "benches": [0.95, -1.15], "thwarts": [0.0], "paddle": "single", "often": 3, "where": {"r": 0.4},
		"looks": [[CEDAR, CEDAR, CHERRY, 3], [Color(0.63, 0.41, 0.22), Color(0.63, 0.41, 0.22), ASH, 2], [Color(0.42, 0.20, 0.11), Color(0.42, 0.20, 0.11), ASH, 1]]},
	"canvas": {"name": "Wood and canvas canoe", "type": CANOE, "stuff": "canvas", "long": 5.18, "wide": 0.90, "deep": 0.31, "bow": 0.63, "rocker": 0.05,
		"full": 2.1, "blunt": 0.84, "boxy": 2.7, "draft": 0.10, "mass": 33.0, "speed": 4.6, "turn": 0.72, "grip": 2.7, "cane": true, "ribs": true,
		"seat": [1.0, 0.25], "benches": [1.0, -1.25], "thwarts": [-0.05], "paddle": "single", "often": 3, "where": {"r": 0.5},
		"looks": [[Color(0.09, 0.22, 0.14), CEDAR, CHERRY, 4], [Color(0.45, 0.09, 0.06), CEDAR, CHERRY, 2], [Color(0.10, 0.20, 0.33), CEDAR, ASH, 2],
			[Color(0.68, 0.62, 0.47), CEDAR, CHERRY, 1]]},
	"bark": {"name": "Birchbark canoe", "type": CANOE, "stuff": "bark", "long": 4.55, "wide": 0.86, "deep": 0.31, "bow": 0.72, "rocker": 0.06,
		"full": 2.1, "blunt": 0.80, "boxy": 2.4, "draft": 0.10, "mass": 28.0, "speed": 4.4, "turn": 0.85, "grip": 2.4, "ribs": true, "lashed": true,
		"seat": [0.75, 0.20], "benches": [], "thwarts": [-1.1, -0.35, 0.35, 1.15], "paddle": "single", "often": 0.6, "where": {"r": 0.5},
		"looks": [[Color(0.66, 0.53, 0.36), CEDAR, ASH, 2], [Color(0.55, 0.38, 0.23), CEDAR, ASH, 1]]},
	"square": {"name": "Square-stern canoe", "type": CANOE, "stuff": "plastic", "long": 4.65, "wide": 1.02, "deep": 0.38, "bow": 0.55, "rocker": 0.02,
		"full": 2.4, "blunt": 0.76, "boxy": 3.6, "draft": 0.09, "mass": 46.0, "speed": 3.7, "turn": 0.60, "grip": 2.8, "transom": 0.62,
		"seat": [1.05, 0.28], "benches": [1.05, -1.05, 0.0], "thwarts": [], "paddle": "single", "often": 3, "where": {"r": 0.7, "l": 1.4},
		"looks": [[OLIVE, OLIVE, BLACK, 3], [Color(0.20, 0.29, 0.21), Color(0.40, 0.41, 0.36), ALLOY, 2], [GREY, GREY, BLACK, 1]], "camo": 0.4},
	"pack": {"name": "Pack canoe", "type": CANOE, "stuff": "kevlar", "long": 3.65, "wide": 0.70, "deep": 0.27, "bow": 0.41, "rocker": 0.03,
		"full": 2.2, "blunt": 0.82, "boxy": 2.5, "draft": 0.10, "mass": 11.0, "speed": 4.9, "turn": 1.0, "grip": 2.4,
		"seat": [0.18, 0.17], "benches": [], "pads": [0.18], "thwarts": [-0.75, 0.62], "paddle": "double", "often": 2.5, "where": {"g": 0.4},
		"looks": [[Color(0.60, 0.45, 0.16), Color(0.60, 0.45, 0.16), BLACK, 3], [Color(0.60, 0.45, 0.16), Color(0.60, 0.45, 0.16), CHERRY, 2],
			[Color(0.10, 0.10, 0.11), Color(0.10, 0.10, 0.11), CHERRY, 1]]},
	"rapids": {"name": "Whitewater canoe", "type": CANOE, "stuff": "plastic", "long": 3.95, "wide": 0.78, "deep": 0.39, "bow": 0.56, "rocker": 0.12,
		"full": 2.5, "blunt": 0.66, "boxy": 2.7, "draft": 0.12, "mass": 24.0, "speed": 4.1, "turn": 1.45, "grip": 1.5, "bags": true,
		"seat": [0.15, 0.27], "benches": [], "pads": [0.15], "thwarts": [-0.6, 0.7], "paddle": "single", "often": 1.0, "where": {"r": 4.0, "p": 0.3, "g": 0.2},
		"looks": [[PURPLE, GREY, BLACK, 1], [ORANGE, GREY, BLACK, 1], [TEAL, GREY, BLACK, 1]]},

	# ---------------------------------------------------------------- kayaks
	"rec": {"name": "Kayak", "type": KAYAK, "stuff": "plastic", "long": 3.05, "wide": 0.74, "deep": 0.24, "bow": 0.34, "rocker": 0.05,
		"full": 2.5, "blunt": 0.62, "boxy": 2.9, "draft": 0.10, "mass": 20.0, "speed": 4.7, "turn": 1.15, "grip": 2.2, "crown": 0.075,
		"seat": [0.22, 0.17], "holes": [[-0.02, 0.58, 0.25]], "hatches": [], "cords": 1, "paddle": "double", "often": 24, "where": {"p": 1.5},
		"looks": [[RED, RED, BLACK, 3], [BLUE, BLUE, BLACK, 3], [LIME, LIME, BLACK, 3], [ORANGE, YELLOW, BLACK, 3], [YELLOW, LIME, BLACK, 2],
			[SKY, BLUE, BLACK, 2], [RED, ORANGE, BLACK, 2], [TEAL, SKY, BLACK, 2], [PINK, PURPLE, BLACK, 1], [OLIVE, SAND, BLACK, 1], [GREY, BLACK, BLACK, 1]]},
	"top": {"name": "Sit-on-top kayak", "type": KAYAK, "stuff": "plastic", "long": 3.20, "wide": 0.78, "deep": 0.27, "bow": 0.38, "rocker": 0.06,
		"full": 2.6, "blunt": 0.58, "boxy": 3.2, "draft": 0.11, "mass": 24.0, "speed": 4.3, "turn": 1.10, "grip": 2.1, "crown": 0.05, "open_top": true,
		"seat": [0.15, 0.30], "cords": 1, "paddle": "double", "often": 14, "where": {"g": 2.5, "r": 0.6},
		"looks": [[YELLOW, ORANGE, BLACK, 3], [SKY, WHITE, BLACK, 3], [LIME, YELLOW, BLACK, 3], [RED, YELLOW, BLACK, 2], [TEAL, LIME, BLACK, 2],
			[BLUE, SKY, BLACK, 2], [PINK, YELLOW, BLACK, 1], [SAND, SAND, BLACK, 1]]},
	"sea": {"name": "Sea kayak", "type": KAYAK, "stuff": "gloss", "long": 5.05, "wide": 0.57, "deep": 0.23, "bow": 0.40, "rocker": 0.05,
		"full": 2.1, "blunt": 0.98, "boxy": 2.3, "draft": 0.11, "mass": 26.0, "speed": 5.9, "turn": 0.62, "grip": 3.4, "crown": 0.10, "rudder": true,
		"seat": [0.32, 0.17], "holes": [[0.12, 0.42, 0.20]], "hatches": [[-1.25, 0.12, 0.12], [1.15, 0.24, 0.17], [0.72, 0.09, 0.09]], "cords": 3,
		"paddle": "double", "often": 5, "where": {"g": 4.0, "p": 0.2, "r": 0.3},
		"looks": [[WHITE, RED, BLACK, 3], [WHITE, YELLOW, BLACK, 3], [WHITE, BLUE, BLACK, 3], [WHITE, ORANGE, BLACK, 2], [WHITE, TEAL, BLACK, 2],
			[BLACK, LIME, BLACK, 1], [WHITE, WHITE, RED, 1]]},
	"white": {"name": "Whitewater kayak", "type": KAYAK, "stuff": "plastic", "long": 2.55, "wide": 0.67, "deep": 0.27, "bow": 0.42, "rocker": 0.17,
		"full": 2.9, "blunt": 0.55, "boxy": 2.7, "draft": 0.12, "mass": 20.0, "speed": 4.1, "turn": 1.9, "grip": 1.2, "crown": 0.09,
		"seat": [0.10, 0.18], "holes": [[-0.05, 0.42, 0.21]], "hatches": [], "cords": 0, "paddle": "double", "often": 2, "where": {"r": 3.0, "p": 0.4, "g": 0.3},
		"looks": [[ORANGE, RED, BLACK, 2], [LIME, TEAL, BLACK, 2], [PURPLE, PINK, BLACK, 1], [BLUE, LIME, BLACK, 2], [YELLOW, RED, BLACK, 1]]},
	"fish": {"name": "Fishing kayak", "type": KAYAK, "stuff": "plastic", "long": 3.65, "wide": 0.86, "deep": 0.29, "bow": 0.40, "rocker": 0.04,
		"full": 2.7, "blunt": 0.56, "boxy": 3.4, "draft": 0.11, "mass": 36.0, "speed": 4.0, "turn": 0.85, "grip": 2.5, "crown": 0.04, "open_top": true, "angler": true,
		"seat": [0.20, 0.42], "cords": 1, "paddle": "double", "often": 9, "where": {"r": 0.9, "g": 0.8},
		"looks": [[OLIVE, OLIVE, BLACK, 3], [SAND, SAND, BLACK, 3], [Color(0.24, 0.27, 0.29), Color(0.24, 0.27, 0.29), BLACK, 2], [LIME, BLACK, BLACK, 1],
			[ORANGE, BLACK, BLACK, 1], [BLUE, GREY, BLACK, 1]], "camo": 0.35},
	"tandem": {"name": "Tandem kayak", "type": KAYAK, "stuff": "plastic", "long": 4.10, "wide": 0.84, "deep": 0.27, "bow": 0.37, "rocker": 0.04,
		"full": 2.7, "blunt": 0.62, "boxy": 3.1, "draft": 0.10, "mass": 33.0, "speed": 4.4, "turn": 0.75, "grip": 2.6, "crown": 0.06,
		"seat": [0.98, 0.18], "holes": [[0.76, 0.52, 0.27], [-0.72, 0.52, 0.27]], "hatches": [], "cords": 1, "paddle": "double", "often": 5, "where": {},
		"looks": [[RED, ORANGE, BLACK, 2], [BLUE, SKY, BLACK, 2], [YELLOW, ORANGE, BLACK, 2], [LIME, LIME, BLACK, 1], [TEAL, TEAL, BLACK, 1]]},
	"wood": {"name": "Wooden kayak", "type": KAYAK, "stuff": "strips", "long": 4.90, "wide": 0.59, "deep": 0.22, "bow": 0.38, "rocker": 0.05,
		"full": 2.1, "blunt": 0.98, "boxy": 2.0, "draft": 0.11, "mass": 19.0, "speed": 5.8, "turn": 0.70, "grip": 3.1, "crown": 0.10,
		"seat": [0.30, 0.17], "holes": [[0.10, 0.42, 0.20]], "hatches": [[1.10, 0.22, 0.15]], "cords": 2, "paddle": "double", "often": 1.6, "where": {"g": 2.0, "r": 0.3},
		"looks": [[CEDAR, Color(0.66, 0.44, 0.25), CHERRY, 2], [Color(0.36, 0.17, 0.10), Color(0.60, 0.37, 0.19), ASH, 2], [Color(0.10, 0.18, 0.28), CEDAR, CHERRY, 1]]},
	"skin": {"name": "Skin-on-frame kayak", "type": KAYAK, "stuff": "skin", "long": 5.20, "wide": 0.53, "deep": 0.20, "bow": 0.44, "rocker": 0.08,
		"full": 1.9, "blunt": 1.0, "boxy": 1.6, "draft": 0.11, "mass": 14.0, "speed": 6.2, "turn": 0.75, "grip": 2.7, "crown": 0.09,
		"seat": [0.28, 0.16], "holes": [[0.12, 0.33, 0.20]], "hatches": [], "cords": 2, "paddle": "stick", "often": 0.6, "where": {"g": 2.0, "r": 0.2},
		"looks": [[Color(0.55, 0.38, 0.20), Color(0.55, 0.38, 0.20), ASH, 2], [Color(0.68, 0.60, 0.44), Color(0.68, 0.60, 0.44), CHERRY, 1], [Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11), ASH, 1]]},
	"blow": {"name": "Inflatable kayak", "type": KAYAK, "stuff": "rubber", "long": 3.25, "wide": 0.92, "deep": 0.28, "bow": 0.42, "rocker": 0.05,
		"full": 2.6, "blunt": 0.62, "boxy": 3.0, "draft": 0.08, "mass": 14.0, "speed": 3.6, "turn": 1.25, "grip": 1.4, "tubes": 0.135,
		"seat": [0.32, 0.26], "paddle": "double", "often": 4, "where": {"p": 1.3, "g": 0.6},
		"looks": [[YELLOW, Color(0.10, 0.20, 0.42), BLACK, 3], [RED, GREY, BLACK, 2], [Color(0.33, 0.40, 0.18), Color(0.60, 0.60, 0.52), BLACK, 2], [SKY, GREY, BLACK, 1]]},
	"kid": {"name": "Kids' kayak", "type": KAYAK, "stuff": "plastic", "long": 1.90, "wide": 0.62, "deep": 0.20, "bow": 0.27, "rocker": 0.04,
		"full": 2.9, "blunt": 0.50, "boxy": 3.2, "draft": 0.13, "mass": 9.0, "speed": 3.2, "turn": 1.6, "grip": 1.7, "crown": 0.03, "open_top": true,
		"seat": [0.24, 0.27], "cords": 0, "paddle": "double", "often": 5, "where": {"p": 1.6, "r": 0.4, "g": 0.7},
		"looks": [[LIME, LIME, BLACK, 2], [PINK, PINK, BLACK, 2], [SKY, SKY, BLACK, 2], [YELLOW, YELLOW, BLACK, 1], [ORANGE, ORANGE, BLACK, 1]]},
}


## One of them for this kind of water, by a number from 0 to 1.
static func pick(water: String, dice: float) -> String:
	var whole := 0.0
	for id: String in ALL:
		whole += _odds(id, water)
	var left := dice * whole
	for id: String in ALL:
		left -= _odds(id, water)
		if left <= 0.0:
			return id
	return "rec"


static func _odds(id: String, water: String) -> float:
	return float(ALL[id].often) * float(ALL[id].where.get(water, 1.0))


static func pick_look(id: String, dice: float) -> int:
	var looks: Array = ALL[id].looks
	var whole := 0.0
	for l: Array in looks:
		whole += l[3]
	var left := dice * whole
	for k in looks.size():
		left -= looks[k][3]
		if left <= 0.0:
			return k
	return 0
