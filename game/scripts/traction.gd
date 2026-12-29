class_name Traction
extends RefCounted
## How well tires hold: on what (the kinds of ground of Footing), which tires, how good they are and how much tread is left. And which wheels
## the engine turns. Vehicle asks for every wheel on its own: a car can have one bald tire, or two wheels on the grass beside the road.

## Kinds of ground: how hard they are. Tread hardly matters on pavement and is everything in mud.
enum { HARD, LOOSE, SOFT }

## [kind, grip of a new road tire against asphalt, how much of that is left once it slides, how hard it is to roll through (part of the
## weight on the wheel, for a car that is low; see roll())]
const GROUND := {
	"asphalt": [HARD, 1.00, 0.80, 0.0], "concrete": [HARD, 0.98, 0.80, 0.0], "rock": [HARD, 0.86, 0.84, 0.012], "tile": [HARD, 0.80, 0.80, 0.0],
	"rubber": [HARD, 0.90, 0.80, 0.0], "carpet": [HARD, 0.80, 0.85, 0.01], "wood": [HARD, 0.80, 0.80, 0.0], "old_wood": [HARD, 0.70, 0.80, 0.005],
	"metal": [HARD, 0.70, 0.80, 0.0],
	"gravel": [LOOSE, 0.66, 0.92, 0.022], "dirt": [LOOSE, 0.68, 0.90, 0.030], "grass": [LOOSE, 0.55, 0.88, 0.075], "lawn": [LOOSE, 0.56, 0.86, 0.060],
	"brush": [LOOSE, 0.52, 0.90, 0.110], "leaves": [LOOSE, 0.48, 0.86, 0.075], "needles": [LOOSE, 0.50, 0.88, 0.070], "moss": [LOOSE, 0.46, 0.84, 0.080],
	"stones": [LOOSE, 0.52, 0.92, 0.095], "crops": [LOOSE, 0.50, 0.92, 0.130],
	"soil": [SOFT, 0.48, 0.94, 0.130], "sand": [SOFT, 0.44, 0.94, 0.140], "water": [SOFT, 0.44, 0.90, 0.100], "mud": [SOFT, 0.34, 0.92, 0.170],
	"marsh": [SOFT, 0.30, 0.92, 0.200],
}

## What spinning wheels throw up: smoke, dirt, mud.
const COLORS := [Color(0.72, 0.72, 0.72), Color(0.42, 0.34, 0.24), Color(0.24, 0.18, 0.12)]
const SAND := Color(0.74, 0.66, 0.48)
## In words, where the name alone won't do.
const CALLED := {"lawn": "grass", "needles": "pine needles", "marsh": "swamp", "soil": "loose soil", "old_wood": "boards", "wood": "boards", "rock": "stone"}

## Tires: how they do on hard, loose and soft ground. The first three are those of the classes of cars (CarCatalog.STANDARD, HEAVY, SPORT).
enum { ROAD, ALL_TERRAIN, SUMMER, KNOBBY }
const TIRES := [[1.0, 1.0, 1.0], [0.96, 1.18, 1.24], [1.08, 0.84, 0.74], [1.0, 1.45, 1.70]]
## Cheap, from the factory, premium: on hard, loose and soft ground.
const MADE := [[0.88, 0.84, 0.80], [1.0, 1.0, 1.0], [1.10, 1.13, 1.18]]
const BALD := [0.70, 0.55, 0.40]     ## what is left of the grip when nothing is left of the tread
const TREAD := 60.0                  ## percent of a tire from which on it holds like a new one
const FLAT := [0.42, 0.32, 0.20]
const RIM := [0.30, 0.22, 0.14]      ## no tire at all

## Which wheels the engine turns.
const DRIVES := {
	"f": {"n": "Front-wheel drive", "s": "FWD"}, "r": {"n": "Rear-wheel drive", "s": "RWD"},
	"a": {"n": "All-wheel drive", "s": "AWD"}, "4": {"n": "Four-wheel drive", "s": "4WD"},
}
## An axle drives both of its wheels equally hard, so the one that slips decides how much the other can do: so many times what the
## slipping one still holds. Sports cars and trucks come with a limited-slip differential.
const OPEN := 1.35
const LIMITED := 2.6
const FREE := 0.10                   ## of its usual load: what a wheel in the air still holds against, the drag of the axle and the brakes
const SENDS := 0.5                   ## all-wheel drive sends up to so much of the pull to the axle that doesn't drive at first


## Grip of a tire against a new road tire on asphalt. tread: 0 to 100 percent, 0 for a flat one, less than 0 for none.
static func grip(ground: String, tires: int, made: int, tread: float) -> float:
	var g: Array = GROUND.get(ground, GROUND.grass)
	var k: int = g[0]
	if tread < 0.0:
		return float(g[1]) * float(RIM[k])
	if tread == 0.0:
		return float(g[1]) * float(FLAT[k])
	return float(g[1]) * float(TIRES[tires][k]) * float(MADE[made][k]) * lerpf(BALD[k], 1.0, clampf(tread / TREAD, 0.0, 1.0))


static func kind(ground: String) -> int:
	return (GROUND.get(ground, GROUND.grass) as Array)[0]


static func hard(ground: String) -> bool:
	return kind(ground) == HARD


## What is left of the grip while it slides.
static func sliding(ground: String) -> float:
	return (GROUND.get(ground, GROUND.grass) as Array)[2]


## How hard the ground is to roll through, as part of the weight on the wheel. rough: how well the car does off the road.
static func roll(ground: String, rough: float) -> float:
	return float((GROUND.get(ground, GROUND.grass) as Array)[3]) * lerpf(1.6, 0.60, clampf(rough, 0.0, 1.0))


## Slowly one gets through more easily: how much of that counts at some speed.
static func at_speed(v: float) -> float:
	return minf(0.35 + absf(v) * 0.0722, 1.0)


## Splits what the engine gives between the two wheels of an axle: [left, right]. holds: what each could take, bias: see OPEN.
static func across(pull: float, holds_l: float, holds_r: float, bias: float) -> Vector2:
	var low := minf(holds_l, holds_r)
	if pull * 0.5 <= low or pull * 0.5 >= maxf(holds_l, holds_r):
		return Vector2(pull, pull) * 0.5
	var high := minf(pull - low, low * bias)        # (never more than the other lets through)
	return Vector2(pull - high, high) if holds_l <= holds_r else Vector2(high, pull - high)


## What an axle can bring to the ground.
static func takes(holds_l: float, holds_r: float, bias: float) -> float:
	var low := minf(holds_l, holds_r)
	return low + minf(maxf(holds_l, holds_r), low * bias)


## Splits it between the front and the rear axle: [front, rear]. main: the axle an all-wheel drive car drives first, 0 front, 1 rear.
static func along(pull: float, drive: String, front: float, rear: float, main := 0) -> Vector2:
	match drive:
		"f":
			return Vector2(pull, 0.0)
		"r":
			return Vector2(0.0, pull)
		"a":
			var one := front if main == 0 else rear
			var most := pull * SENDS
			var other := clampf(maxf(pull - one, pull * 0.25), 0.0, most)
			return Vector2(pull - other, other) if main == 0 else Vector2(other, pull - other)
	# Four-wheel drive locks the axles together: what one can't take, the other gets.
	var both := front + rear
	if pull >= both:
		return Vector2(front, rear) * (pull / maxf(both, 1.0))
	var f := clampf(pull * 0.5, pull - rear, front)
	return Vector2(f, pull - f)


## "96% on pavement, 81% on dirt and grass, 60% in mud and sand"
static func says(tires: int, made: int, tread: float) -> String:
	var g := []
	for ground: String in ["asphalt", "grass", "mud"]:
		g.append(roundi(grip(ground, tires, made, tread) / float(GROUND[ground][1]) * 100.0))
	return "Grip: %d%% on pavement, %d%% off the road, %d%% in mud." % g
