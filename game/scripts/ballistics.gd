class_name Ballistics
extends RefCounted
## How a bullet slows down and drops, in air and in flesh. SI units throughout.
##
## The load is a 230 grain (14.9 g) round-nose full metal jacket .45 ACP from a 5 inch barrel. SIG Sauer's
## published table for theirs (E45BA3: 830 ft/s, G1 ballistic coefficient 0.205) is what gun_test.gd checks against:
## 830 / 816 / 803 / 777 ft/s at 0 / 25 / 50 / 100 yards, 12.9 inches low at 100 yards when sighted in at 50.

const FPS := 0.3048                  ## feet to meters
const YARD := 0.9144
const GRAVITY := 9.80665             ## the real one, not the snappier one the player jumps with
const AIR := 1.225                   ## kg per cubic meter: sea level, 15 C
const SOUND := 340.3

const MASS := 0.0149                 ## kg
const CALIBER := 0.01148             ## m
const MUZZLE := 830.0 * FPS
const MUZZLE_SPREAD := 10.0 * FPS    ## standard deviation from round to round
const BC := 0.205 * 703.07           ## lb per square inch to kg per square meter
const GROUPING := 0.00045            ## radians, standard deviation: what the barrel itself scatters

## Drag of the G1 standard projectile by Mach number.
const G1 := [
	[0.0, 0.2629], [0.1, 0.2487], [0.2, 0.2344], [0.3, 0.2214], [0.4, 0.2104], [0.5, 0.2032], [0.55, 0.2020], [0.6, 0.2034],
	[0.7, 0.2165], [0.725, 0.2230], [0.75, 0.2313], [0.775, 0.2417], [0.8, 0.2546], [0.825, 0.2706], [0.85, 0.2901],
	[0.875, 0.3136], [0.9, 0.3415], [0.925, 0.3734], [0.95, 0.4084], [0.975, 0.4448], [1.0, 0.4805], [1.1, 0.5883], [1.2, 0.6393]]

## Flesh: a push that grows with the square of the speed, and a steady one that finally stops the bullet.
## Set so that a round at 830 ft/s goes 31 inches into ballistic gelatin, as tests of this load found.
const FLESH := 1040.0                ## kg per cubic meter
const FLESH_DRAG := 0.35
const FLESH_HOLD := 190.0            ## newtons


static func g1(mach: float) -> float:
	for i in range(1, G1.size()):
		if mach <= G1[i][0]:
			return remap(mach, G1[i - 1][0], G1[i][0], G1[i - 1][1], G1[i][1])
	return G1[-1][1]


static func acceleration(v: Vector3) -> Vector3:
	var speed := v.length()
	var drag := AIR * PI / 8.0 * g1(speed / SOUND) / BC * speed
	return -v * drag + Vector3.DOWN * GRAVITY


## Moves a bullet on by dt. Returns [position, velocity].
static func step(p: Vector3, v: Vector3, dt: float) -> Array:
	var mid := v + acceleration(v) * dt * 0.5
	return [p + mid * dt, v + acceleration(mid) * dt]


## Where a level shot is after so many meters: [seconds, drop in meters, speed].
static func level_shot(meters: float, speed := MUZZLE) -> Array:
	var p := Vector3.ZERO
	var v := Vector3(speed, 0, 0)
	var t := 0.0
	const DT := 0.0005
	while p.x < meters and t < 10.0:
		var s := step(p, v, DT)
		p = s[0]
		v = s[1]
		t += DT
	return [t, -p.y, v.length()]


## How far the barrel points above the line of sight, in radians, for a gun sighted in at `meters`
## with its sights `height` above the barrel.
static func elevation(height: float, meters: float) -> float:
	return (level_shot(meters)[1] + height) / meters


## Speed left after going through so much flesh. 0: it stopped inside.
static func through_flesh(speed: float, thick: float) -> float:
	var b := 0.5 * FLESH * FLESH_DRAG * PI * 0.25 * CALIBER * CALIBER
	var hold := FLESH_HOLD / b
	var left := (speed * speed + hold) * exp(-2.0 * b * thick / MASS) - hold
	return sqrt(maxf(left, 0.0))


static func energy(speed: float) -> float:
	return 0.5 * MASS * speed * speed
