class_name BoatCatalog
extends RefCounted
## Every boat of the game, canoes, kayaks and those with a motor: its shape, what it is made of, how it handles and in which colors it comes.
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
const MOTOR := "motor"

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
	# ---------------------------------------------------------------- with a motor: MotorBoatMaker builds them, MotorBoat drives them
	#   build         what kind of hull: jon, tin, bass, bow (a runabout one can sit in the bow of), skiff, pontoon
	#   dead, chine   how high the edge between bottom and side lies over the keel, and how far out (share of the width)
	#   floor         height of the floor inside
	#   seat          [z, height, x] of the hips of whoever steers; stand: where one stands in it [x, z]
	#   wheel         [x, y, z] of the steering wheel and how far it leans, or none: then the motor has a tiller
	#   hp, makes     of the motor; pull: it starts with a cord, needs no battery and no key
	#   mph, push     at full throttle with a good motor, and m/s2 from standing
	#   plane         how much it rises and tips up when it gets on top of the water; bank: radians into a turn
	#   tank          gallons; gph: what it burns at full throttle; hold: pounds of things it has room for
	#   trailer       which one carries it, see Trailer
	"jon": {"name": "Lunk 14 jon boat", "type": MOTOR, "build": "jon", "stuff": "metal", "long": 4.27, "wide": 1.45, "deep": 0.50, "bow": 0.54,
		"full": 2.6, "blunt": 0.6, "dead": 0.03, "chine": 0.84, "transom": 0.94, "draft": 0.13, "floor": 0.17, "mass": 150.0, "speed": 8.0, "turn": 0.95, "grip": 2.4,
		"seat": [1.32, 0.46, 0.20], "stand": [0.0, 0.62], "hp": 9.9, "class": 0, "pull": true, "mph": 18.0, "push": 2.3, "plane": 0.45, "bank": 0.10, "tank": 6.0, "gph": 1.0, "hold": 120.0,
		"trailer": "small", "often": 0, "where": {}, "share": {"p": 3.0, "l": 1.0, "r": 3.0, "g": 0.1}, "looks": [[OLIVE, OLIVE, BLACK, 4], [Color(0.42, 0.44, 0.40), GREY, BLACK, 2], [SAND, SAND, BLACK, 1]], "camo": 0.3},
	"tin": {"name": "Aluminacrap 16 fishing boat", "type": MOTOR, "build": "tin", "stuff": "metal", "long": 4.95, "wide": 1.80, "deep": 0.66, "bow": 0.86,
		"full": 2.5, "blunt": 0.66, "dead": 0.10, "chine": 0.80, "transom": 0.90, "draft": 0.17, "floor": 0.23, "mass": 230.0, "speed": 12.0, "turn": 0.90, "grip": 2.6,
		"seat": [1.62, 0.58, 0.24], "stand": [0.0, 0.70], "hp": 25.0, "class": 0, "pull": true, "mph": 27.0, "push": 2.8, "plane": 0.65, "bank": 0.16, "tank": 6.0, "gph": 2.3, "hold": 180.0,
		"trailer": "small", "often": 0, "where": {}, "share": {"p": 1.5, "l": 3.0, "r": 2.5, "g": 1.2}, "looks": [[ALLOY, GREEN, BLACK, 3], [ALLOY, RED, BLACK, 3], [ALLOY, BLUE, BLACK, 2], [Color(0.20, 0.27, 0.20), ALLOY, BLACK, 1]]},
	"walleye": {"name": "Crustliner 17 fishing boat", "type": MOTOR, "build": "tin", "stuff": "gloss", "long": 5.25, "wide": 2.10, "deep": 0.84, "bow": 1.04,
		"full": 2.5, "blunt": 0.64, "dead": 0.14, "chine": 0.80, "transom": 0.92, "draft": 0.24, "floor": 0.31, "mass": 620.0, "speed": 17.9, "turn": 0.85, "grip": 2.9,
		"seat": [0.45, 0.74, 0.46], "stand": [-0.05, 1.10], "wheel": [0.46, 1.03, -0.10, 0.45], "hp": 75.0, "class": 1, "mph": 40.0, "push": 3.4, "plane": 0.8, "bank": 0.26, "tank": 18.0, "gph": 7.0, "hold": 320.0,
		"trailer": "medium", "often": 0, "where": {}, "share": {"p": 0.0, "l": 2.4, "r": 0.8, "g": 4.0}, "looks": [[RED, ALLOY, BLACK, 3], [BLUE, ALLOY, BLACK, 3], [Color(0.10, 0.11, 0.12), ALLOY, BLACK, 2], [WHITE, BLUE, BLACK, 1]]},
	"bass": {"name": "Bass Slacker 18 bass boat", "type": MOTOR, "build": "bass", "stuff": "gloss", "long": 5.60, "wide": 2.30, "deep": 0.62, "bow": 0.72,
		"full": 2.4, "blunt": 0.68, "dead": 0.15, "chine": 0.78, "transom": 0.88, "draft": 0.25, "floor": 0.32, "mass": 830.0, "speed": 27.7, "turn": 0.90, "grip": 3.1,
		"seat": [0.55, 0.62, 0.42], "stand": [0.0, 0.10], "wheel": [0.42, 0.90, -0.02, 0.5], "hp": 150.0, "class": 1, "mph": 62.0, "push": 4.9, "plane": 1.0, "bank": 0.34, "tank": 28.0, "gph": 14.0, "hold": 300.0,
		"trailer": "medium", "often": 0, "where": {}, "share": {"p": 0.0, "l": 1.4, "r": 0.4, "g": 0.6}, "looks": [[RED, BLACK, BLACK, 3], [BLUE, BLACK, BLACK, 2], [Color(0.09, 0.10, 0.11), RED, BLACK, 2], [PURPLE, BLACK, BLACK, 1], [Color(0.09, 0.30, 0.16), BLACK, BLACK, 1]]},
	"runabout": {"name": "Sea Rage 18 runabout", "type": MOTOR, "build": "bow", "stuff": "gloss", "long": 5.60, "wide": 2.30, "deep": 0.96, "bow": 1.12,
		"full": 2.4, "blunt": 0.62, "dead": 0.20, "chine": 0.80, "transom": 0.92, "draft": 0.29, "floor": 0.37, "mass": 980.0, "speed": 19.7, "turn": 0.90, "grip": 2.9,
		"seat": [0.42, 0.80, 0.56], "stand": [0.0, 0.85], "wheel": [0.56, 1.10, -0.14, 0.45], "hp": 135.0, "class": 1, "mph": 44.0, "push": 4.1, "plane": 0.9, "bank": 0.30, "tank": 26.0, "gph": 12.0, "hold": 340.0,
		"trailer": "medium", "often": 0, "where": {}, "share": {"p": 0.0, "l": 2.6, "r": 0.8, "g": 2.0}, "looks": [[WHITE, RED, BLACK, 3], [WHITE, BLUE, BLACK, 3], [WHITE, BLACK, BLACK, 2], [WHITE, TEAL, BLACK, 2], [WHITE, YELLOW, BLACK, 1], [WHITE, PURPLE, BLACK, 1]]},
	"skiff": {"name": "Boston Failer 16 center console", "type": MOTOR, "build": "skiff", "stuff": "gloss", "long": 5.00, "wide": 2.05, "deep": 0.70, "bow": 0.92,
		"full": 2.8, "blunt": 0.52, "dead": 0.13, "chine": 0.82, "transom": 0.93, "draft": 0.21, "floor": 0.28, "mass": 540.0, "speed": 17.0, "turn": 0.95, "grip": 2.8,
		"seat": [0.62, 0.88, 0.0], "stand": [0.62, 0.80], "wheel": [0.0, 1.20, 0.10, 0.5], "hp": 70.0, "class": 1, "mph": 38.0, "push": 3.5, "plane": 0.8, "bank": 0.24, "tank": 16.0, "gph": 6.5, "hold": 260.0,
		"trailer": "medium", "often": 0, "where": {}, "share": {"p": 0.0, "l": 0.8, "r": 0.8, "g": 2.6}, "looks": [[WHITE, BLUE, BLACK, 3], [Color(0.62, 0.74, 0.76), WHITE, BLACK, 2], [WHITE, WHITE, BLACK, 2]]},
	"pontoon": {"name": "Bendoverton 20 pontoon boat", "type": MOTOR, "build": "pontoon", "stuff": "metal", "long": 6.10, "wide": 2.56, "deep": 1.40, "bow": 1.40,
		"tubes_at": [0.93], "tube": 0.31, "deck": 0.70, "draft": 0.30, "floor": 0.70, "mass": 850.0, "speed": 9.4, "turn": 0.62, "grip": 2.6,
		"seat": [0.62, 1.14, 0.72], "stand": [0.0, 0.40], "wheel": [0.72, 1.46, 0.10, 0.4], "hp": 40.0, "class": 1, "mph": 21.0, "push": 1.9, "plane": 0.12, "bank": -0.03, "tank": 24.0, "gph": 3.8, "hold": 500.0, "shade": 0.7,
		"trailer": "pontoon", "often": 0, "where": {}, "share": {"p": 0.6, "l": 5.0, "r": 0.8, "g": 0.4}, "looks": [[RED, SAND, SAND, 2], [BLUE, WHITE, BLUE, 2], [GREEN, SAND, GREEN, 2], [TEAL, WHITE, TEAL, 2], [Color(0.30, 0.10, 0.13), SAND, SAND, 1]]},
	"party": {"name": "Harass 24 party pontoon", "type": MOTOR, "build": "pontoon", "stuff": "metal", "long": 7.40, "wide": 2.58, "deep": 1.45, "bow": 1.45,
		"tubes_at": [0.93, 0.0], "tube": 0.33, "deck": 0.74, "draft": 0.31, "floor": 0.74, "mass": 1180.0, "speed": 14.3, "turn": 0.62, "grip": 2.8,
		"seat": [0.72, 1.18, 0.72], "stand": [0.0, 0.50], "wheel": [0.72, 1.50, 0.20, 0.4], "hp": 115.0, "class": 1, "mph": 32.0, "push": 2.7, "plane": 0.30, "bank": 0.06, "tank": 32.0, "gph": 10.5, "hold": 600.0, "shade": 1.0,
		"trailer": "pontoon", "often": 0, "where": {}, "share": {"p": 0.0, "l": 2.4, "r": 0.3, "g": 0.6}, "looks": [[BLACK, GREY, BLACK, 3], [Color(0.10, 0.17, 0.32), GREY, BLACK, 2], [WHITE, BLACK, BLACK, 2], [Color(0.45, 0.08, 0.07), GREY, BLACK, 2]]},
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


## The same for boats with a motor.
static func pick_motor(water: String, dice: float) -> String:
	var kinds := motors()
	var whole: float = kinds.reduce(func(sum, id): return sum + float(ALL[id].share.get(water, 0.0)), 0.0)
	var left := dice * whole
	for id: String in kinds:
		left -= float(ALL[id].share.get(water, 0.0))
		if left <= 0.0 and float(ALL[id].share.get(water, 0.0)) > 0.0:
			return id
	return "tin"


static func motors() -> Array:
	return ALL.keys().filter(func(id): return ALL[id].type == MOTOR)


static func has_motor(id: String) -> bool:
	return ALL[id].type == MOTOR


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
