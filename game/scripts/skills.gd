class_name Skills
extends RefCounted
## What the player can do and how well, 0 to 10, as in Project Zomboid: one gets better at a thing by doing it.
## What each level changes is worked out in Abilities. A new skill is one line in LIST; then anything can ask
## `player.skills.level("mechanics")` and give experience with `player.skills.gain("mechanics", 4.0)`.

signal rose(id: String, level: int)

const HIGHEST := 10
## Points it takes from each level to the next, the numbers of Project Zomboid.
const STEPS := [75.0, 150.0, 300.0, 750.0, 1500.0, 3000.0, 4500.0, 6000.0, 7500.0, 9000.0]
## The body itself takes far longer.
const BODY_STEPS := [1500.0, 3000.0, 6000.0, 9000.0, 18000.0, 30000.0, 60000.0, 90000.0, 120000.0, 150000.0]

## In the order of the skills page. "start": the level a new survivor has.
const LIST := {
	"strength": {"name": "Strength", "group": "Body", "start": 5, "does": "Harder blows, a heavier load, faster digging and pulling", "by": "Fighting, digging, climbing, carrying a lot"},
	"fitness": {"name": "Fitness", "group": "Body", "start": 5, "does": "You tire later and get your breath back sooner", "by": "Sprinting, fighting, paddling, climbing"},
	"sprinting": {"name": "Sprinting", "group": "Moving", "start": 0, "does": "You sprint faster and farther", "by": "Sprinting"},
	"nimble": {"name": "Nimble", "group": "Moving", "start": 0, "does": "You walk faster while aiming and climb faster", "by": "Walking while you aim, climbing fences and windows"},
	"axe": {"name": "Axe", "group": "Fighting", "start": 0, "does": "Harder and faster swings of the axe and the pickaxe that cost less breath", "by": "Hitting zombies with those"},
	"long_blunt": {"name": "Long blunt", "group": "Fighting", "start": 0, "does": "The same with the shovel and the pry bar", "by": "Hitting zombies with those"},
	"aiming": {"name": "Aiming", "group": "Fighting", "start": 0, "does": "A steadier hand and tighter shots", "by": "Hitting zombies with a gun"},
	"reloading": {"name": "Reloading", "group": "Fighting", "start": 0, "does": "You reload faster", "by": "Reloading"},
	"first_aid": {"name": "First aid", "group": "Working", "start": 0, "does": "You treat wounds faster, bandages last longer, broken bones heal faster", "by": "Treating wounds"},
	"mechanics": {"name": "Mechanics", "group": "Working", "start": 0, "does": "You can work on more parts of cars and boat motors, and break fewer", "by": "Working on cars and boat motors"},
	"cooking": {"name": "Cooking", "group": "Working", "start": 0, "does": "Food takes longer to burn while you do something else", "by": "Cooking meals"},
	"fishing": {"name": "Fishing", "group": "Working", "start": 0, "does": "Fish bite sooner, more of them are big, your line snaps less and you cast farther", "by": "Catching fish, most with a kind you never had"},
	"sewing": {"name": "Sewing", "group": "Working", "start": 0, "does": "Patches and linings hold more out and keep you warmer, you sew faster and with less thread", "by": "Mending and reinforcing clothes, stitching wounds"},
}

var still := false                   ## nothing is learned (other automated tests)
var keen := 1.0                      ## factor for all that is learned: the bored learn less (Mood)
var points := {}                     ## skill -> all the points it ever got, those of the start level included


func _init() -> void:
	begin()


## Those of a new survivor.
func begin() -> void:
	points.clear()
	for id: String in LIST:
		points[id] = sum_to(id, int(LIST[id].start))


static func steps(id: String) -> Array:
	return BODY_STEPS if LIST[id].group == "Body" else STEPS


## All the points it takes to get to a level.
static func sum_to(id: String, level_: int) -> float:
	return steps(id).slice(0, level_).reduce(func(sum, s): return sum + s, 0.0)


func level(id: String) -> int:
	return int(_stand(id)[0])


## How far to the next level: [points, of so many]. At the highest level both are 0.
func progress(id: String) -> Array:
	var s := _stand(id)
	return [s[1], s[2]]


func _stand(id: String) -> Array:
	if not LIST.has(id):
		return [0, 0.0, 0.0]
	var left: float = points[id]
	var all := steps(id)
	for k in HIGHEST:
		# (Sums of large numbers: a hair below the step counts as there.)
		if left < float(all[k]) - 0.001:
			return [k, left, all[k]]
		left -= float(all[k])
	return [HIGHEST, 0.0, 0.0]


func gain(id: String, much: float) -> void:
	if still or not LIST.has(id) or much <= 0.0:
		return
	var was := level(id)
	points[id] = minf(points[id] + much * keen, sum_to(id, HIGHEST))
	var now := level(id)
	if now > was:
		rose.emit(id, now)


## Learns from a book: so many levels more, as far as somebody is into the one they are at.
func learn(id: String, levels := 1.0) -> void:
	if still or not LIST.has(id):
		return
	var was := _stand(id)
	var to := minf(float(was[0]) + (float(was[1]) / float(was[2]) if float(was[2]) > 0.0 else 0.0) + levels, HIGHEST)
	points[id] = sum_to(id, int(to)) + (to - floorf(to)) * (float(steps(id)[int(to)]) if int(to) < HIGHEST else 0.0)
	if level(id) > int(was[0]):
		rose.emit(id, level(id))


func save() -> Dictionary:
	return points.duplicate()


func restore(from: Dictionary) -> void:
	begin()
	for id: String in LIST:
		if from.has(id):
			points[id] = clampf(float(from[id]), 0.0, sum_to(id, HIGHEST))
