class_name Abilities
extends RefCounted
## What the player can do right now: skills, breath, load, hunger, weight, mood, pain and every single injury put together, as factors for what
## moves and hits. With the skills of a new survivor, unhurt and rested, nearly all of them are 1.
## This is the one place where these effects are weighed. The steps are Project Zomboid's, but without its jumps.

## Percent of the breath used up -> factor.
const TIRED_LEGS := [[50.0, 1.0], [75.0, 0.84], [90.0, 0.62], [100.0, 0.48]]
const TIRED_SPRINT := [[25.0, 1.0], [50.0, 0.90], [75.0, 0.78]]
const TIRED_BLOWS := [[15.0, 1.0], [50.0, 0.62], [75.0, 0.32], [90.0, 0.16], [100.0, 0.10]]
const TIRED_ARMS := [[20.0, 1.0], [50.0, 0.90], [75.0, 0.80], [100.0, 0.68]]
const LOADED := [1.0, 0.95, 0.78, 0.58, 0.40]
## Pain and overall health -> factor for speed and strength.
const HURTS := [[20.0, 1.0], [40.0, 0.95], [65.0, 0.86], [90.0, 0.72]]
const WEAK := [[10.0, 0.62], [40.0, 0.82], [60.0, 0.95], [75.0, 1.0]]

var skills: Skills
var health: BodyHealth
var stamina: Stamina


func _init(skills_: Skills, health_: BodyHealth, stamina_: Stamina) -> void:
	skills = skills_
	health = health_
	stamina = stamina_


static func along(points: Array, x: float) -> float:
	if x <= float(points[0][0]):
		return points[0][1]
	for k in points.size() - 1:
		if x <= float(points[k + 1][0]):
			return remap(x, points[k][0], points[k + 1][0], points[k][1], points[k + 1][1])
	return points[-1][1]


func _used() -> float:
	return 100.0 - stamina.left


## Pain and weakness, which slow everything.
func _spirit() -> float:
	return along(HURTS, health.pain()) * along(WEAK, health.health())


## The two legs together: it goes by the worse one.
func legs() -> float:
	var l := health.leg("l")
	var r := health.leg("r")
	return minf(l, r) * (0.7 + 0.3 * maxf(l, r))


func arms() -> float:
	return minf(health.arm("l"), health.arm("r")) * 0.7 + maxf(health.arm("l"), health.arm("r")) * 0.3


func can_sprint() -> bool:
	return not stamina.winded and stamina.burden() < 3 and minf(health.leg("l"), health.leg("r")) > 0.60


## Factor for the speed on foot.
func walk() -> float:
	return clampf(legs() * _spirit() * (0.85 if health.drowsy > 0.0 else 1.0) * along(TIRED_LEGS, _used()) * LOADED[stamina.burden()] * (0.5 + 0.5 * stamina.food.fast()), 0.18, 1.0)


func sprint() -> float:
	return walk() * along(TIRED_SPRINT, _used()) * stamina.food.fast() * (1.0 + 0.02 * skills.level("sprinting"))


## What a second of sprinting costs.
func sprint_cost() -> float:
	return Stamina.SPRINT * (1.0 - 0.03 * skills.level("sprinting")) * (1.0 + 0.25 * stamina.burden())


## Walking with the sights before the eyes.
func aim_walk() -> float:
	return 0.65 + 0.035 * skills.level("nimble")


## How high they jump.
func jump() -> float:
	return clampf(sqrt(legs() * LOADED[stamina.burden()] * stamina.food.fast()) * along(TIRED_ARMS, _used()), 0.35, 1.0)


func climb() -> float:
	return clampf((1.0 + 0.04 * skills.level("nimble") + 0.02 * (skills.level("strength") - 5)) * _spirit() * along(TIRED_ARMS, _used()) * sqrt(arms() * legs()) * stamina.food.fast() * stamina.food.strong(), 0.3, 1.6)


## Factor for the joules of a blow. `skill`: "axe" or "long_blunt".
func blow(skill: String) -> float:
	return (0.75 + 0.05 * skills.level("strength")) * (1.0 + 0.03 * skills.level(skill)) * along(TIRED_BLOWS, _used()) * _spirit() * arms() * stamina.food.strong() * stamina.mood.might()


func swing_rate(skill: String) -> float:
	return clampf((1.0 + 0.025 * skills.level(skill)) * along(TIRED_ARMS, _used()) * lerpf(0.5, 1.0, arms()), 0.45, 1.3)


func swing_cost(skill: String) -> float:
	return 1.0 - 0.02 * skills.level(skill)


## Shoving and stomping: how hard, ...
func push() -> float:
	return along(TIRED_ARMS, _used()) * along(TIRED_BLOWS, _used() * 0.6) * _spirit() * stamina.food.strong() * lerpf(0.4, 1.0, arms())


## ... and how fast.
func push_rate() -> float:
	return clampf(along(TIRED_ARMS, _used()) * lerpf(0.6, 1.0, arms()), 0.55, 1.0)


## Strength and fitness together (0 to 10) -> how sore muscles get from fighting.
const UNTRAINED := [[0.0, 2.0], [3.0, 1.45], [5.0, 0.8], [7.0, 0.35], [8.0, 0.12], [10.0, 0.0]]

## What fighting does to the muscles, against what it would do to somebody of level 4 or so.
func strain(skill := "") -> float:
	var body := 0.6 * skills.level("strength") + 0.4 * skills.level("fitness")
	return along(UNTRAINED, body) * (1.0 - 0.05 * (skills.level(skill) if Skills.LIST.has(skill) else 0)) * (1.0 + clampf(_used() / 100.0 - 0.4, 0.0, 0.6))


## Digging and prying: how fast.
func work_rate() -> float:
	return clampf((1.0 + 0.04 * (skills.level("strength") - 5)) * stamina.food.strong() * stamina.mood.spry() * along(TIRED_ARMS, _used()) * lerpf(0.5, 1.0, arms()), 0.45, 1.3)


## Pulling a boat, paddling.
func pull() -> float:
	return clampf((1.0 + 0.04 * (skills.level("strength") - 5)) * stamina.food.strong() * along(TIRED_LEGS, _used()) * _spirit() * lerpf(0.35, 1.0, arms()), 0.3, 1.25)


## How much the gun wanders, and how far shots spread: over 1 is worse.
func shaking() -> float:
	var calm := lerpf(1.0, 0.45, skills.level("aiming") / 10.0)
	return calm * (1.4 if health.drowsy > 0.0 else 1.0) * (1.0 + 1.6 * (_used() / 100.0) + health.pain() / 60.0) / clampf(arms(), 0.35, 1.0)


func aim_rate() -> float:
	return (1.0 + 0.06 * skills.level("aiming")) * lerpf(0.5, 1.0, arms())


func reload_rate() -> float:
	return (1.0 + 0.07 * skills.level("reloading")) * lerpf(0.4, 1.0, arms()) * stamina.mood.spry()


func treat_rate() -> float:
	return (1.0 + 0.1 * skills.level("first_aid")) * lerpf(0.6, 1.0, maxf(health.arm("l"), health.arm("r"))) * stamina.mood.spry()
