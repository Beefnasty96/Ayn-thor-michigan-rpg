class_name Stamina
extends RefCounted
## The player's breath, 0 to 100, and what they carry. Sprinting, fighting, digging, climbing and paddling cost it, standing
## still brings it back. The more is used up, the slower and weaker the player gets, in four steps as in Project Zomboid.
## Whatever is carried goes into `loads` in pounds, each with a name of its own; Survivor puts in clothes and weapons.

## How much is used up, in percent, when each step begins, and what it is called.
const STEPS := [[25.0, "Moderate exertion"], [50.0, "High exertion"], [75.0, "Excessive exertion"], [90.0, "Exhausted"]]
## Pounds one can carry with each level of strength. (Project Zomboid's 6 to 20, times 3.5.)
const CARRY := [21.0, 24.5, 28.0, 31.5, 38.5, 42.0, 49.0, 52.5, 56.0, 63.0, 70.0]
const LOADS := [[1.0, "Fairly heavy load"], [1.25, "Heavy load"], [1.5, "Very heavy load"], [1.75, "Extremely heavy load"]]

const SPRINT := 1.25                 ## points a second
const SWIM := 0.45                   ## ... for getting ahead in deep water
const STAND := 0.95                  ## what comes back in a second: standing still, ...
const WALK := 0.38                   ## ... walking, ...
const SIT := 1.25                    ## ... and sitting in a vehicle
const WAIT := 1.0                    ## seconds after an effort before anything comes back

signal changed_step(step: int)

var left := 100.0
var loads := {}                      ## name -> pounds
var endless := false                 ## (other automated tests)
var winded := false                  ## no sprinting until some of it is back
var skills: Skills
var health: BodyHealth
var food := Nourishment.new()        ## hunger and weight
var mood := Mood.new()               ## boredom and sadness
var spent := 0.0                     ## points used up since Survivor last looked: they cost calories
var _wait := 0.0


func _init(skills_: Skills, health_: BodyHealth) -> void:
	skills = skills_
	health = health_


## Uses up so many points (of 100), fewer if the player is fit.
func spend(much: float) -> void:
	if endless or much <= 0.0:
		return
	var was := step()
	left = maxf(left - much * cost(), 0.0)
	spent += much
	_wait = WAIT
	if left < 25.0:
		winded = true
	if step() != was:
		changed_step.emit(step())


## How much an effort costs against somebody of fitness 5 and healthy weight.
func cost() -> float:
	var f := skills.level("fitness")
	return (1.5 - 0.1 * f if f <= 5 else 1.0 - 0.08 * (f - 5)) * food.puffs()


## Lets it come back: `rate` points a second for somebody of fitness 5.
func rest(rate: float, seconds: float) -> void:
	_wait -= seconds
	if _wait > 0.0:
		return
	var f := skills.level("fitness")
	rate *= 0.6 + 0.08 * f if f <= 5 else 1.0 + 0.1 * (f - 5)
	rate *= [1.0, 0.8, 0.55, 0.3, 0.0][burden()]
	# Broken ribs, illness and hunger take the breath away.
	rate *= (0.4 + 0.6 * health.use_of("chest")) * [1.0, 0.9, 0.7, 0.5, 0.3][health.sickness()] * food.breath() * mood.breath()
	var was := step()
	left = minf(left + rate * seconds, 100.0)
	if left > 40.0:
		winded = false
	if step() != was:
		changed_step.emit(step())


## 0 fresh to 4 exhausted.
func step() -> int:
	var n := 0
	for s: Array in STEPS:
		if 100.0 - left >= float(s[0]):
			n += 1
	return n


func carried() -> float:
	return loads.values().reduce(func(sum, lb): return sum + float(lb), 0.0)


## Pounds that can be carried without trouble.
func carry_limit() -> float:
	return CARRY[skills.level("strength")] * food.strong()


## 0 fine to 4 extremely heavy.
func burden() -> int:
	var part := carried() / carry_limit()
	var n := 0
	for l: Array in LOADS:
		if part > float(l[0]):
			n += 1
	return n
