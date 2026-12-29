class_name Ballistics
extends RefCounted
## How a bullet slows down and drops, in air and in flesh. SI units throughout. What the loads are is in Guns.LOADS.
##
## Checked by gun_test.gd against published tables: SIG Sauer's for their 230 grain .45 ACP (E45BA3: 830 / 816 / 803 / 777 ft/s at
## 0 / 25 / 50 / 100 yards, 12.9 inches low at 100 yards when sighted in at 50), their 9 mm, CCI's for the .22 LR,
## Magtech's for the 5.56 M193, Remington's and Federal's for the .308.

const FPS := 0.3048                  ## feet to meters
const YARD := 0.9144
const GRAVITY := 9.80665             ## the real one, not the snappier one the player jumps with
const AIR := 1.225                   ## kg per cubic meter: sea level, 15 C
const SOUND := 340.3

const GRAIN := 0.00006479891         ## kg
const PSI := 703.07                  ## lb per square inch to kg per square meter
const COMMON := "ammo_45"            ## the load meant when nobody says which

## Drag of the G1 standard projectile by Mach number.
const G1 := [
	[0.0, 0.2629], [0.1, 0.2487], [0.2, 0.2344], [0.3, 0.2214], [0.4, 0.2104], [0.5, 0.2032], [0.55, 0.2020], [0.6, 0.2034],
	[0.7, 0.2165], [0.725, 0.2230], [0.75, 0.2313], [0.775, 0.2417], [0.8, 0.2546], [0.825, 0.2706], [0.85, 0.2901],
	[0.875, 0.3136], [0.9, 0.3415], [0.925, 0.3734], [0.95, 0.4084], [0.975, 0.4448], [1.0, 0.4805], [1.1, 0.5883], [1.2, 0.6393],
	[1.3, 0.6589], [1.4, 0.6625], [1.5, 0.6573], [1.6, 0.6474], [1.8, 0.6210], [2.0, 0.5934], [2.2, 0.5685], [2.5, 0.5397], [2.8, 0.5211], [3.0, 0.5133], [3.5, 0.5040]]

## Flesh: a push that grows with the square of the speed, and a steady one that finally stops the bullet. How wide a bullet is in
## there follows from how deep it goes into ballistic gelatin ("gel" of its load): one that opens up is wide and soon stops.
const FLESH := 1040.0                ## kg per cubic meter
const FLESH_DRAG := 0.35
const FLESH_HOLD := 1.836e6          ## newtons per square meter

static var _wide := {}               ## load -> square meters in flesh


static func g1(mach: float) -> float:
	for i in range(1, G1.size()):
		if mach <= G1[i][0]:
			return remap(mach, G1[i - 1][0], G1[i][0], G1[i - 1][1], G1[i][1])
	return G1[-1][1]


static func mass(load_ := COMMON) -> float:
	return float(Guns.LOADS[load_].grains) * GRAIN


static func acceleration(v: Vector3, load_ := COMMON) -> Vector3:
	var speed := v.length()
	var drag := AIR * PI / 8.0 * g1(speed / SOUND) / (float(Guns.LOADS[load_].bc) * PSI) * speed
	return -v * drag + Vector3.DOWN * GRAVITY


## Moves a bullet on by dt. Returns [position, velocity]. Small shot slows down too fast for one step.
static func step(p: Vector3, v: Vector3, dt: float, load_ := COMMON) -> Array:
	var parts := clampi(ceili(v.length() * dt / 7.0 * 0.05 / float(Guns.LOADS[load_].bc)), 1, 8)
	dt /= parts
	for _k in parts:
		var mid := v + acceleration(v, load_) * dt * 0.5
		p += mid * dt
		v += acceleration(mid, load_) * dt
	return [p, v]


## Where a level shot is after so many meters: [seconds, drop in meters, speed].
static func level_shot(meters: float, speed := 830.0 * FPS, load_ := COMMON) -> Array:
	var p := Vector3.ZERO
	var v := Vector3(speed, 0, 0)
	var t := 0.0
	var dt := 0.0005
	while p.x < meters and t < 10.0:
		var s := step(p, v, dt, load_)
		p = s[0]
		v = s[1]
		t += dt
	return [t, -p.y, v.length()]


## How far the barrel points above the line of sight, in radians, for a gun sighted in at `meters`
## with its sights `height` above the barrel.
static func elevation(height: float, meters: float, speed := 830.0 * FPS, load_ := COMMON) -> float:
	return (level_shot(meters, speed, load_)[1] + height) / meters


static func _across(load_: String) -> float:
	if not _wide.has(load_):
		var l: Dictionary = Guns.LOADS[load_]
		var v := float(l.fps) * FPS
		var push := 0.5 * FLESH * FLESH_DRAG
		_wide[load_] = mass(load_) / (2.0 * push * float(l.gel) * 0.0254) * log(1.0 + push * v * v / FLESH_HOLD)
	return _wide[load_]


## Speed left after going through so much flesh. 0: it stopped inside.
static func through_flesh(speed: float, thick: float, load_ := COMMON) -> float:
	var push := 0.5 * FLESH * FLESH_DRAG
	var hold := FLESH_HOLD / push
	var left := (speed * speed + hold) * exp(-2.0 * push * _across(load_) * thick / mass(load_)) - hold
	return sqrt(maxf(left, 0.0))


## How far into flesh it gets at this speed, in meters.
static func depth(speed: float, load_ := COMMON) -> float:
	var push := 0.5 * FLESH * FLESH_DRAG
	return mass(load_) / (2.0 * push * _across(load_)) * log(1.0 + push * speed * speed / FLESH_HOLD)


static func energy(speed: float, load_ := COMMON) -> float:
	return 0.5 * mass(load_) * speed * speed
