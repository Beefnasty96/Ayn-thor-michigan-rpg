class_name Nourishment
extends RefCounted
## Food in the body, in calories. What somebody eats is used up by all they do, as in reality: by how heavy they are, whether they
## sleep, stand, walk or fight, and what they carry. What they eat beyond that becomes weight, and when nothing is left the
## body lives off itself. Hunger runs in real time; weight comes and goes PACE times faster than in reality.
## Survivor calls pass_time(); Abilities and Stamina ask how much weaker or slower it makes them.

const PACE := 10.0                   ## how much faster than in reality weight changes
const POUND := 3500.0                ## calories in a pound of weight
const KILO := 2.20462
const START := 1200.0                ## calories in a new survivor
const PLENTY := 1500.0               ## what is above this goes on the hips, bit by bit ...
const STORES := 200.0                ## ... so many calories an hour
const FULL := 3.5                    ## pounds that go into the stomach
const EMPTIES := 0.7                 ## pounds an hour that leave it
const BMI := 24.0                    ## of a new survivor: height and weight in one number
const THIN_END := 13.0               ## nobody lives with less
const FATTEST := 60.0
const TALL := {"man": 1.778, "woman": 1.626}       ## meters
## Times what a body uses at complete rest: 1 calorie an hour for each kilogram.
const SLEEP := 0.95
const STAND := 1.6
const SIT := 1.3
const SNEAK := 3.0
const WALK := 4.3                    ## (the rest of what is faster or harder comes with the breath it costs)
const SWIM := 5.0
const CLIMB := 6.5
const BREATH := 0.15                 ## calories for each point of breath somebody uses up
## Calories left when each step of hunger begins, and what it is called. The last one goes by how much the body had to give.
const STEPS := [[700.0, "Peckish"], [350.0, "Hungry"], [1.0, "Very hungry"], [0.0, "Starving"]]
const STARVES := 1800.0
const WEIGHTS := [[15.0, "Skin and bones"], [17.0, "Very underweight"], [18.5, "Underweight"], [27.0, "Healthy weight"], [30.0, "Overweight"], [35.0, "Very overweight"], [1000.0, "Obese"]]
## BMI -> factor.
const STRONG := [[13.0, 0.50], [16.0, 0.74], [18.5, 0.93], [20.0, 1.0], [32.0, 1.0], [45.0, 0.92]]
const FAST := [[13.0, 0.70], [16.0, 0.88], [18.5, 1.0], [28.0, 1.0], [32.0, 0.94], [38.0, 0.84], [50.0, 0.66]]
const PUFFS := [[13.0, 1.5], [16.0, 1.25], [18.5, 1.05], [20.0, 1.0], [27.0, 1.0], [32.0, 1.15], [40.0, 1.40], [50.0, 1.6]]
## For each step of hunger: strength, breath coming back, wounds healing.
const HUNGRY := [[1.0, 1.0, 1.0], [1.0, 1.0, 1.0], [0.97, 0.92, 0.80], [0.90, 0.78, 0.50], [0.76, 0.55, 0.20]]
const HOURS := 24                    ## how far back it remembers what was eaten and used

signal changed_step(step: int)

var fuel := START                    ## calories from what was eaten that are still to be used
var owed := 0.0                      ## what the body had to give since it last had enough
var stomach := 0.4                   ## pounds in it
var bmi := BMI
var endless := false                 ## (other automated tests)
var woman := false
var ate := []                        ## calories eaten and used, for each of the last hours, the newest last
var used := []
var _hour := 0.0


func _init() -> void:
	begin()


func begin() -> void:
	fuel = START
	owed = 0.0
	stomach = 0.4
	bmi = BMI
	ate = [0.0]
	used = [0.0]
	_hour = 0.0


func _tall() -> float:
	return TALL.woman if woman else TALL.man


func kilos() -> float:
	return bmi * _tall() * _tall()


func pounds() -> float:
	return kilos() * KILO


# ------------------------------------------------------------------ eating

## Is there room for so many pounds of food?
func room_for(lb: float) -> bool:
	return stomach < FULL * 0.4 or stomach + lb <= FULL + 0.05


func eat(kcal: float, lb: float) -> void:
	var was := step()
	fuel += kcal
	stomach += lb
	ate[-1] += kcal
	owed = maxf(owed - kcal, 0.0)
	if step() != was:
		changed_step.emit(step())


# ------------------------------------------------------------------ time

## how: what they do, one of SLEEP to CLIMB. load: pounds they carry. breath: points of it they used up meanwhile.
func pass_time(seconds: float, how: float, load := 0.0, breath := 0.0) -> void:
	if endless:
		return
	var was := step()
	var hours := seconds / 3600.0
	var moving := clampf((how - SIT) / (WALK - SIT), 0.0, 1.0)
	burn(how * (kilos() + moving * load / KILO) * hours + breath * BREATH)
	if fuel > PLENTY:
		var over := minf(minf(STORES * maxf(1.0, fuel / PLENTY - 1.0) * hours, fuel - PLENTY), 2000.0)
		fuel -= over
		_weigh(over)
	stomach = maxf(stomach - EMPTIES * hours, 0.0)
	_hour += hours
	while _hour >= 1.0:
		_hour -= 1.0
		ate.append(0.0)
		used.append(0.0)
	if ate.size() > HOURS:
		ate = ate.slice(-HOURS)
		used = used.slice(-HOURS)
	if step() != was:
		changed_step.emit(step())


## Uses up calories, first those that were eaten, then the body's own.
func burn(kcal: float) -> void:
	used[-1] += kcal
	var from := minf(kcal, fuel)
	fuel -= from
	if kcal > from:
		owed += kcal - from
		_weigh(from - kcal)


## So many calories more (or fewer) on the body.
func _weigh(kcal: float) -> void:
	bmi = clampf(bmi + kcal / POUND * PACE / KILO / (_tall() * _tall()), THIN_END - 0.1, FATTEST)


## Has it come to the end?
func starved() -> bool:
	return bmi <= THIN_END and not endless


# ------------------------------------------------------------------ what it does

## 0 not hungry to 4 starving.
func step() -> int:
	if endless:
		return 0
	if owed >= STARVES and fuel < float(STEPS[1][0]):
		return 4
	return 3 if fuel < 1.0 else 2 if fuel < float(STEPS[1][0]) else 1 if fuel < float(STEPS[0][0]) else 0


## Health that hunger and being far too thin take away, up to 70.
func takes() -> float:
	return clampf((17.0 - bmi) / (17.0 - THIN_END), 0.0, 1.0) * 60.0 + (10.0 if step() == 4 else 0.0) if not endless else 0.0


## Factor for the strength of arms and back.
func strong() -> float:
	return Abilities.along(STRONG, bmi) * float(HUNGRY[step()][0])


## Factor for running.
func fast() -> float:
	return Abilities.along(FAST, bmi)


## How much more breath everything costs.
func puffs() -> float:
	return Abilities.along(PUFFS, bmi)


## How fast breath comes back, ...
func breath() -> float:
	return HUNGRY[step()][1]


## ... and how fast wounds heal.
func heals() -> float:
	return HUNGRY[step()][2]


# ------------------------------------------------------------------ in words

func say_weight() -> String:
	for w: Array in WEIGHTS:
		if bmi < float(w[0]):
			return w[1]
	return ""


func say_hunger() -> String:
	return STEPS[step() - 1][1] if step() > 0 else "Full" if stomach > FULL * 0.75 else "Well fed" if fuel > PLENTY else "Not hungry"


static func _sum(list: Array) -> float:
	return list.reduce(func(sum, x): return sum + float(x), 0.0)


func ate_today() -> float:
	return _sum(ate)


func used_today() -> float:
	return _sum(used)


## Which way the weight goes now: 1, -1 or 0.
func trend() -> int:
	return 1 if fuel > PLENTY else -1 if fuel < 1.0 else 0


# ------------------------------------------------------------------ on the disk

func save() -> Dictionary:
	return {"fuel": fuel, "owed": owed, "stomach": stomach, "bmi": bmi, "ate": ate, "used": used, "hour": _hour}


func restore(from: Dictionary) -> void:
	begin()
	fuel = clampf(float(from.get("fuel", START)), 0.0, 100000.0)
	owed = maxf(float(from.get("owed", 0.0)), 0.0)
	stomach = clampf(float(from.get("stomach", 0.0)), 0.0, 10.0)
	bmi = clampf(float(from.get("bmi", BMI)), THIN_END, FATTEST)
	_hour = clampf(float(from.get("hour", 0.0)), 0.0, 1.0)
	if from.get("ate") is Array and from.get("used") is Array and from.ate.size() == from.used.size() and not from.ate.is_empty():
		ate = from.ate
		used = from.used
