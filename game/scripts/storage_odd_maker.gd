class_name StorageOddMaker
extends DealerMaker
## Builds the designs of FurnitureOddities: the things in the whackier storage units (StorageOddities). StorageMaker goes on from here.

const SO_CARD := Color(0.70, 0.53, 0.34, K.CARDBOARD / 255.0)
const SO_INK := Color(0.13, 0.12, 0.12, K.PAINT / 255.0)
const SO_PINK := Color(0.96, 0.44, 0.58, K.PLASTIC / 255.0)
const SO_BONE := Color(0.88, 0.84, 0.72, K.PLASTIC / 255.0)
const SO_FOIL := Color(0.80, 0.82, 0.84, K.HAMMERED / 255.0)
const SO_WOOD := Color(0.56, 0.42, 0.28, K.PINE / 255.0)
const SO_TIN := Color(0.62, 0.64, 0.66, K.GALVANIZED / 255.0)
const SO_EARTH := Color(0.32, 0.22, 0.14, K.PEBBLED / 255.0)
const SO_CLOTHES := [Color(0.24, 0.32, 0.50), Color(0.62, 0.20, 0.20), Color(0.30, 0.42, 0.30), Color(0.72, 0.52, 0.22), Color(0.50, 0.34, 0.52), Color(0.80, 0.50, 0.54), Color(0.92, 0.80, 0.22)]
const SO_LAMPS := [Color(1.0, 0.86, 0.52, K.AM_LAMP / 255.0), Color(1.0, 0.36, 0.28, K.AM_LAMP / 255.0), Color(0.42, 0.95, 0.52, K.AM_LAMP / 255.0), Color(0.46, 0.62, 1.0, K.AM_LAMP / 255.0), Color(0.94, 0.42, 0.90, K.AM_LAMP / 255.0)]


# ------------------------------------------------------------------ shapes

func _so_ball(p: Vector3, r: float, col: Color, sides := 10, tall := 1.0, deep := 1.0) -> void:
	var line := []
	for q in 7:
		var a := lerpf(-PI * 0.5, PI * 0.5, q / 6.0)
		line.append(Vector2(cos(a) * r if q > 0 and q < 6 else 0.0, p.y + sin(a) * r * tall))
	turned(p.x, p.z, line, sides, col, 1.0, deep)


## A closed cylinder, or a cone, from a to b.
func _so_roll(a: Vector3, b: Vector3, r: float, col: Color, sides := 12, r2 := -1.0) -> void:
	var up := (b - a).normalized()
	var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var long := a.distance_to(b)
	inside(Transform3D(Basis(x, up, x.cross(up)), a), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r if r2 < 0.0 else r2, long), Vector2(0.0, long)], sides, col))


func _so_hoop(c: Vector3, r: float, thick: float, col: Color, u := Vector3.RIGHT, v := Vector3.UP, n := 14) -> void:
	for q in n:
		var a := TAU * q / n
		var b := TAU * (q + 1) / n
		rod(c + (u * cos(a) + v * sin(a)) * r, c + (u * cos(b) + v * sin(b)) * r, thick, col, 5)


func _so_eyes(x: float, y: float, z: float, apart: float, r: float, col := SO_INK) -> void:
	for e: float in [-1.0, 1.0]:
		soft(x + e * apart - r, x + e * apart + r, y - r, y + r, z - r * 0.4, z + r * 0.6, r * 0.5, col)


func _so_lines(lines: Array, x: float, top: float, high: float, z: float, col: Color, most: float) -> void:
	for q in lines.size():
		_word(lines[q], x, top - (q + 0.82) * high, high * 0.62, z, col, most)


func _so_table(top: Color, legs: Color) -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.008, top)
	for x: float in [0.05, _w - 0.05]:
		for z: float in [0.05, _dp - 0.05]:
			rod(Vector3(x, 0, z), Vector3(x, _h - 0.04, z), 0.022, legs, 6)


# ------------------------------------------------------------------ words nobody wrote before

const WHO := ["DAVE", "LINDA", "GARY", "MOM", "UNCLE RAY", "DEB", "KEVIN", "GRANDPA", "THE EX", "TODD", "BRENDA", "THE DOG", "STEVE", "AUNT PAM", "RANDY", "CHAD", "NOBODY", "THE OTHER GARY"]
const WHAT := ["SOUP", "TEETH", "WIRES", "SPOONS", "WIGS", "HATS", "TAXES", "REGRETS", "TRAINS", "BUTTONS", "KNEES", "PUPPETS", "CURTAINS", "LEFT GLOVES", "TROPHIES", "GRAVEL", "MAGNETS", "PLANS", "CANDLES", "RECEIPTS", "BATTERIES", "BEARS",
	"NAPKINS", "FEELINGS", "DOORKNOBS", "TAPES", "MARBLES", "TOENAILS", "SOCKS", "YARN", "MAPS", "SECRETS", "BEARDS", "SAND", "KAZOOS", "LIDS", "MOTHS", "LOOSE PEAS"]
const HOW := ["GOOD", "BAD", "OLD", "WET", "SPARE", "ILLEGAL", "FAKE", "EXTRA", "CURSED", "LOUD", "ANGRY", "USED", "SMALL", "NICE", "UNLUCKY", "WARM", "BORROWED"]
const VERBS := ["FEED", "TOUCH", "WAKE", "PAINT", "KISS", "TRUST", "FOLLOW", "TICKLE", "LICK", "SELL", "ASK", "UNPLUG", "BLAME", "HUG", "COUNT", "WASH"]
const THEM := ["THE GEESE", "GARY", "THE TOASTER", "THE MOON", "LINDA", "THE SOUP", "THE BEAR", "UNIT 12", "THE GNOMES", "THE MAYOR", "DAVE", "THE BOX", "THE SMALL ONE", "OHIO", "THE DUCK", "THE HUMMING", "MY EX", "THE RACCOON"]
const RULES := ["DO NOT", "NEVER", "PLEASE", "ALWAYS", "SOMEBODY", "REMEMBER TO", "I SAID", "TRY TO", "PLEASE DO NOT", "ASK BEFORE YOU"]
const WHYS := ["AGAIN", "IT KNOWS", "BY FRIDAY", "OR ELSE", "THANKS", "THEY TALK", "NOT FUNNY", "I MEAN IT", "SEE BACK", "LOVE MOM", "ON TUESDAYS", "IT BITES", "WE TRIED", "HE IS FINE"]


## What is written on a box: millions of them.
static func label(r: RandomNumberGenerator) -> String:
	var what: String = WHAT[r.randi() % WHAT.size()]
	match r.randi() % 6:
		0: return WHO[r.randi() % WHO.size()] + "'S " + what
		1: return HOW[r.randi() % HOW.size()] + " " + what
		2: return what + " " + str(r.randi_range(2, 9))
		3: return what + " " + str(r.randi_range(1961, 2024))
		4: return "NOT " + what
	return what + " & " + String(WHAT[r.randi() % WHAT.size()])


static func rule(r: RandomNumberGenerator) -> Array:
	var out := [RULES[r.randi() % RULES.size()], String(VERBS[r.randi() % VERBS.size()]) + " " + String(THEM[r.randi() % THEM.size()])]
	if r.randf() < 0.6:
		out.append(WHYS[r.randi() % WHYS.size()])
	return out


## A piece of cardboard with a rule on it.
func _so_rule() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.004, SO_CARD.lightened(rng.randf() * 0.2) if rng.randf() < 0.6 else PAPER)
	var lines := rule(rng)
	detail(true)
	_so_lines(lines, _w * 0.5, _h - 0.03, (_h - 0.06) / lines.size(), _dp + 0.002, SO_INK if rng.randf() < 0.6 else REDDISH, _w - 0.08)
	for x: float in [0.04, _w - 0.04]:
		box(x - 0.03, x + 0.03, _h - 0.05, _h + 0.02, _dp, _dp + 0.002, SO_TIN, FRONT)
	detail(false)


# ------------------------------------------------------------------ birds and beasts

## The goose people have by the front door, dressed for something.
func _so_goose() -> void:
	var m := _w * 0.5
	var z := _dp * 0.42
	var white := _tone(Color(0.92, 0.91, 0.87), K.GRANITE)
	var beak := _tone(Color(0.92, 0.52, 0.12), K.ENAMEL)
	for e: float in [-1.0, 1.0]:
		box(m + e * 0.07 - 0.04, m + e * 0.07 + 0.04, 0, 0.03, z, z + 0.14, beak, ALL)
	turned(m, z, [Vector2(m * 0.45, 0.02), Vector2(m * 0.92, _h * 0.16), Vector2(m * 0.86, _h * 0.36), Vector2(m * 0.40, _h * 0.56), Vector2(m * 0.27, _h * 0.76), Vector2(m * 0.36, _h * 0.88), Vector2(m * 0.22, _h * 0.97), Vector2(0.0, _h)], 10, white, 1.0, 1.15)
	_so_roll(Vector3(m, _h * 0.88, z + m * 0.30), Vector3(m, _h * 0.855, z + m * 0.86), 0.035, beak, 7, 0.012)
	_so_eyes(m, _h * 0.91, z + m * 0.30, m * 0.22, 0.012)
	var c := _tone(St.pick(rng, SO_CLOTHES), K.CLOTH)
	match rng.randi() % 7:
		0:                              # a raincoat, with its hat
			var y := _tone(Color(0.95, 0.80, 0.14), K.PLASTIC)
			turned(m, z, [Vector2(m * 1.0, _h * 0.10), Vector2(m * 0.94, _h * 0.36), Vector2(m * 0.46, _h * 0.58)], 10, y, 1.0, 1.15)
			turned(m, z, [Vector2(m * 0.66, _h * 0.93), Vector2(m * 0.40, _h * 0.96), Vector2(m * 0.30, _h * 1.05), Vector2(0.0, _h * 1.07)], 10, y)
		1:                              # a bonnet
			turned(m, z - 0.02, [Vector2(m * 0.52, _h * 0.90), Vector2(m * 0.44, _h * 0.98), Vector2(0.0, _h * 1.05)], 10, c)
			turned(m, z, [Vector2(m * 1.02, _h * 0.08), Vector2(m * 0.50, _h * 0.55)], 10, c, 1.0, 1.15)
		2:                              # Santa
			var red := _tone(Color(0.78, 0.10, 0.10), K.CLOTH)
			turned(m, z, [Vector2(m * 1.02, _h * 0.10), Vector2(m * 0.95, _h * 0.38), Vector2(m * 0.45, _h * 0.58)], 10, red, 1.0, 1.15)
			turned(m, z, [Vector2(m * 0.40, _h * 0.95), Vector2(m * 0.24, _h * 1.05), Vector2(0.0, _h * 1.16)], 9, red)
			turned(m, z, [Vector2(m * 0.42, _h * 0.93), Vector2(m * 0.46, _h * 0.96), Vector2(m * 0.40, _h * 0.985)], 9, WHITE)
		3:                              # a bow tie and a top hat
			_flat_shape(PackedVector2Array([Vector2(m - 0.09, _h * 0.66), Vector2(m, _h * 0.69), Vector2(m - 0.09, _h * 0.73)]), z + m * 0.42, REDDISH)
			_flat_shape(PackedVector2Array([Vector2(m + 0.09, _h * 0.73), Vector2(m, _h * 0.69), Vector2(m + 0.09, _h * 0.66)]), z + m * 0.42, REDDISH)
			turned(m, z, [Vector2(m * 0.55, _h * 0.96), Vector2(m * 0.55, _h * 0.975), Vector2(m * 0.34, _h * 0.98), Vector2(m * 0.34, _h * 1.14), Vector2(0.0, _h * 1.14)], 10, SO_INK)
		4:                              # striped like a prisoner
			for q in 4:
				turned(m, z, [Vector2(m * (0.98 - q * 0.10 - (0.14 if q > 2 else 0.0)), _h * (0.14 + q * 0.10)), Vector2(m * (0.96 - q * 0.12 - (0.14 if q > 2 else 0.0)), _h * (0.19 + q * 0.10))], 10, SO_INK, 1.0, 1.15)
		5:                              # a cape
			turned(m, z - 0.03, [Vector2(m * 1.08, _h * 0.06), Vector2(m * 0.42, _h * 0.66)], 8, c, 1.0, 1.0)
		6: pass


func _so_flamingo() -> void:
	var m := _w * 0.5
	var y := _h * 0.52
	var pink := SO_PINK.lightened(rng.randf() * 0.15)
	for e: float in [-0.03, 0.03]:
		rod(Vector3(m + e, 0, _dp * 0.48 + e), Vector3(m + e, y, _dp * 0.48), 0.006, SO_TIN, 4)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(m, y + 0.08, _dp * 0.46)), func():
		_so_ball(Vector3.ZERO, 0.125, pink, 9, 0.9, 1.75)
		_so_roll(Vector3(0, 0.02, -0.16), Vector3(0, 0.06, -0.31), 0.07, pink.darkened(0.12), 7, 0.015))
	var neck := [Vector3(m, y + 0.12, _dp * 0.66), Vector3(m, y + 0.26, _dp * 0.76), Vector3(m, _h - 0.14, _dp * 0.68), Vector3(m, _h - 0.05, _dp * 0.74), Vector3(m, _h - 0.05, _dp * 0.84)]
	bar(neck, 0.027, pink, 7)
	_so_ball(Vector3(m, _h - 0.05, _dp * 0.84), 0.045, pink, 8)
	_so_roll(Vector3(m, _h - 0.055, _dp * 0.88), Vector3(m, _h - 0.12, _dp * 0.97), 0.024, SO_INK, 6, 0.006)
	_so_eyes(m, _h - 0.035, _dp * 0.86, 0.038, 0.008)


## A gold cat that waves.
func _so_cat() -> void:
	var m := _w * 0.5
	var gold := _tone([Color(0.92, 0.70, 0.22), Color(0.94, 0.93, 0.90), Color(0.92, 0.70, 0.22), Color(0.14, 0.14, 0.15)][rng.randi() % 4], K.ENAMEL)
	var z := _dp * 0.48
	turned(m, z, [Vector2(m * 0.80, 0.0), Vector2(m * 0.92, _h * 0.18), Vector2(m * 0.62, _h * 0.48)], 10, gold, 1.0, 0.9)
	_so_ball(Vector3(m, _h * 0.66, z), m * 0.74, gold, 10, _h * 0.24 / (m * 0.74), 0.85)
	for e: float in [-1.0, 1.0]:
		_so_roll(Vector3(m + e * m * 0.46, _h * 0.82, z), Vector3(m + e * m * 0.54, _h, z), m * 0.24, gold, 5, 0.004)
		soft(m + e * m * 0.42 - 0.03, m + e * m * 0.42 + 0.03, 0.0, 0.05, z + m * 0.5, z + m * 0.95, 0.02, gold)
	bar([Vector3(m + m * 0.66, _h * 0.38, z + 0.03), Vector3(m + m * 0.86, _h * 0.62, z + 0.08), Vector3(m + m * 0.80, _h * 0.84, z + 0.10)], m * 0.16, gold, 6)
	detail(true)
	_so_eyes(m, _h * 0.69, z + m * 0.60, m * 0.26, m * 0.07)
	soft(m - 0.012, m + 0.012, _h * 0.63, _h * 0.65, z + m * 0.62, z + m * 0.68, 0.006, SO_PINK)
	turned(m, z, [Vector2(m * 0.66, _h * 0.45), Vector2(m * 0.68, _h * 0.48), Vector2(m * 0.62, _h * 0.51)], 10, REDDISH, 1.0, 0.92)
	_disc(m, _h * 0.42, m * 0.18, z + m * 0.74, REAL_GOLD, 10)
	detail(false)


## The bear from the fair that nobody could get into the car.
func _so_teddy() -> void:
	var c := _tone(St.pick(rng, [Color(0.62, 0.42, 0.24), Color(0.86, 0.74, 0.56), Color(0.86, 0.46, 0.58), Color(0.48, 0.60, 0.78)]), K.VELVET)
	var pale := c.lightened(0.35)
	inside(Transform3D(Basis.from_scale(Vector3(_w / 1.3, _h / 1.5, _dp / 1.2)), Vector3(_w * 0.5, 0, _dp * 0.42)), func():
		turned(0, 0, [Vector2(0.34, 0.0), Vector2(0.44, 0.20), Vector2(0.38, 0.55), Vector2(0.22, 0.86)], 11, c)
		_so_ball(Vector3(0, 0.42, 0.18), 0.27, pale, 10, 1.05)
		_so_ball(Vector3(0, 1.10, 0.02), 0.32, c, 11, 0.95)
		_so_ball(Vector3(0, 1.02, 0.28), 0.14, pale, 9, 0.8)
		soft(-0.045, 0.045, 1.05, 1.11, 0.38, 0.43, 0.02, SO_INK)
		_so_eyes(0, 1.17, 0.30, 0.11, 0.025)
		for e: float in [-1.0, 1.0]:
			_so_ball(Vector3(e * 0.26, 1.36, 0.0), 0.11, c, 8, 1.0, 0.6)
			_so_roll(Vector3(e * 0.26, 0.15, 0.10), Vector3(e * 0.40, 0.15, 0.62), 0.15, c, 9, 0.13)
			_disc(e * 0.40, 0.15, 0.10, 0.64, pale, 10)
			_so_roll(Vector3(e * 0.28, 0.74, 0.04), Vector3(e * 0.52, 0.36, 0.24), 0.12, c, 8, 0.10)
		_flat_shape(PackedVector2Array([Vector2(-0.20, 0.74), Vector2(0.0, 0.80), Vector2(-0.20, 0.90)]), 0.27, REDDISH)
		_flat_shape(PackedVector2Array([Vector2(0.20, 0.90), Vector2(0.0, 0.80), Vector2(0.20, 0.74)]), 0.27, REDDISH))


## Somebody has been waiting in this lawn chair for a while.
func _so_skeleton() -> void:
	var m := _w * 0.5
	var c := _tone(St.pick(rng, SO_CLOTHES), K.CLOTH)
	for x: float in [0.03, _w - 0.03]:
		bar([Vector3(x, 0, _dp * 0.80), Vector3(x, 0.60, _dp * 0.66), Vector3(x, 0.62, _dp * 0.18)], 0.013, SO_TIN, 5)
		bar([Vector3(x, 0, _dp * 0.14), Vector3(x, 0.42, _dp * 0.42), Vector3(x, 0.98, _dp * 0.08)], 0.013, SO_TIN, 5)
	soft(0.03, _w - 0.03, 0.40, 0.43, _dp * 0.22, _dp * 0.72, 0.01, c)
	quad(Vector3(0.03, 0.43, _dp * 0.24), Vector3(_w - 0.03, 0.43, _dp * 0.24), Vector3(_w - 0.03, 0.96, _dp * 0.08), Vector3(0.03, 0.96, _dp * 0.08), Vector3(0, 0.3, 1).normalized(), c, Vector2(0, 0), Vector2(_w, 0), Vector2(_w, 0.5), Vector2(0, 0.5))
	var z := _dp * 0.30
	bar([Vector3(m, 0.46, z), Vector3(m, 0.76, z - 0.02), Vector3(m, 1.06, z)], 0.020, SO_BONE, 6)
	for q in 5:
		_so_hoop(Vector3(m, 0.68 + q * 0.065, z + 0.02), 0.085 + 0.045 * sin(PI * (q + 1) / 6.0), 0.009, SO_BONE, Vector3.RIGHT, Vector3(0, -0.2, 0.75), 9)
	soft(m - 0.12, m + 0.12, 0.44, 0.52, z - 0.06, z + 0.06, 0.03, SO_BONE)
	for e: float in [-1.0, 1.0]:
		bar([Vector3(m + e * 0.08, 0.48, z), Vector3(m + e * 0.12, 0.50, _dp * 0.78), Vector3(m + e * 0.13, 0.06, _dp * 0.90)], 0.018, SO_BONE, 5)
		soft(m + e * 0.13 - 0.035, m + e * 0.13 + 0.035, 0.0, 0.05, _dp * 0.84, _dp, 0.02, SO_BONE)
		bar([Vector3(m + e * 0.14, 0.98, z), Vector3(m + e * 0.23, 0.70, z + 0.02), Vector3(m + e * (0.24 if e < 0.0 else 0.16), 0.66, z + 0.26)], 0.014, SO_BONE, 5)
		rod(Vector3(m, 0.99, z), Vector3(m + e * 0.14, 0.98, z), 0.012, SO_BONE, 5)
	_so_ball(Vector3(m, 1.17, z + 0.01), 0.095, SO_BONE, 10, 1.05, 1.1)
	soft(m - 0.05, m + 0.05, 1.05, 1.11, z + 0.02, z + 0.11, 0.015, SO_BONE)
	_so_eyes(m, 1.17, z + 0.095, 0.036, 0.020)
	detail(true)
	for q in 5:
		box(m - 0.038 + q * 0.017, m - 0.026 + q * 0.017, 1.075, 1.10, z + 0.108, z + 0.112, SO_INK, FRONT)
	detail(false)
	match rng.randi() % 5:
		0: turned(m, z, [Vector2(0.10, 1.24), Vector2(0.0, 1.50)], 9, _tone(St.pick(rng, BRIGHT), K.PAINT))
		1:
			turned(m, z, [Vector2(0.20, 1.23), Vector2(0.20, 1.245), Vector2(0.10, 1.25), Vector2(0.09, 1.36), Vector2(0.0, 1.37)], 11, Color(0.80, 0.68, 0.44, K.CANE / 255.0))
		2: box(m - 0.09, m + 0.09, 1.155, 1.195, z + 0.10, z + 0.125, SO_INK, ALL)
		3: turned(m, z, [Vector2(0.104, 1.20), Vector2(0.09, 1.27), Vector2(0.0, 1.30)], 9, _tone(St.pick(rng, SO_CLOTHES), K.KNIT))
	thing("beer_bottle")
	turned(m + 0.16, z + 0.30, [Vector2(0.032, 0.62), Vector2(0.032, 0.74), Vector2(0.0, 0.74)], 8, _tone(Color(0.70, 0.14, 0.12), K.ENAMEL))
	done()


## Took him nine winters. It is mostly one animal.
func _so_dino() -> void:
	var m := _w * 0.5
	var L := _dp
	var spine := [Vector3(m, _h * 0.42, 0.02), Vector3(m, _h * 0.50, L * 0.16), Vector3(m, _h * 0.55, L * 0.32), Vector3(m, _h * 0.60, L * 0.46), Vector3(m, _h * 0.68, L * 0.58), Vector3(m, _h * 0.80, L * 0.66), Vector3(m, _h * 0.90, L * 0.72)]
	for q in spine.size() - 1:
		var n := 3
		for k in n:
			var p: Vector3 = (spine[q] as Vector3).lerp(spine[q + 1], (k + 0.5) / n)
			var r := 0.022 + 0.030 * sin(PI * clampf((q * n + k) / 17.0, 0.0, 1.0))
			_so_ball(p, r * 1.35, SO_BONE, 7)
			rod(p, p + Vector3(0, r * 3.2, -0.01), r * 0.35, SO_BONE, 4)
		rod(spine[q], spine[q + 1], 0.014, SO_BONE, 5)
	for q in 6:
		var p: Vector3 = Vector3(m, _h * (0.565 + q * 0.018), L * (0.36 + q * 0.040))
		_so_hoop(p + Vector3(0, -_h * 0.075, 0), _h * (0.070 + 0.010 * sin(PI * q / 5.0)), 0.011, SO_BONE, Vector3.RIGHT, Vector3(0, 1.1, 0.25), 10)
	for e: float in [-1.0, 1.0]:
		bar([Vector3(m + e * 0.10, _h * 0.52, L * 0.32), Vector3(m + e * 0.20, _h * 0.32, L * 0.46), Vector3(m + e * 0.20, _h * 0.16, L * 0.30), Vector3(m + e * 0.21, 0.04, L * 0.38)], 0.030, SO_BONE, 6)
		for t in 3:
			_so_roll(Vector3(m + e * 0.21, 0.035, L * 0.38), Vector3(m + e * 0.21 + (t - 1) * 0.07, 0.02, L * 0.50), 0.022, SO_BONE, 5, 0.006)
		bar([Vector3(m + e * 0.12, _h * 0.60, L * 0.58), Vector3(m + e * 0.15, _h * 0.52, L * 0.62), Vector3(m + e * 0.11, _h * 0.53, L * 0.69)], 0.013, SO_BONE, 5)
	# The head, with its mouth open.
	inside(Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(m, _h * 0.90, L * 0.72)), func():
		soft(-0.13, 0.13, 0.0, 0.20, -0.06, 0.22, 0.05, SO_BONE)
		soft(-0.09, 0.09, 0.02, 0.13, 0.18, 0.50, 0.03, SO_BONE)
		_so_eyes(0, 0.13, 0.215, 0.085, 0.030)
		for e: float in [-1.0, 1.0]:
			for q in 6:
				_so_roll(Vector3(e * 0.075, 0.03, 0.24 + q * 0.045), Vector3(e * 0.075, -0.035, 0.24 + q * 0.045), 0.013, WHITE, 5, 0.002))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(m, _h * 0.885, L * 0.72)), func(): soft(-0.075, 0.075, -0.05, 0.0, 0.0, 0.42, 0.02, SO_BONE))
	rod(Vector3(m, 0, L * 0.40), Vector3(m, _h * 0.56, L * 0.40), 0.014, SO_INK, 5)
	box(m - 0.25, m + 0.25, 0.0, 0.03, L * 0.30, L * 0.52, SO_INK, ALL)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(m + 0.02, 0.16, L - 0.05)), func():
		soft(-0.26, 0.26, 0.0, 0.17, -0.012, 0.0, 0.004, PAPER)
		_word(["TODDOSAURUS", "T. RUSS", "RIBS BY TIM", "OLD DEBRA"][rng.randi() % 4], 0, 0.06, 0.055, 0.003, SO_INK, 0.44))


func _so_spider() -> void:
	var m := _w * 0.5
	var c := _tone(Color(0.13, 0.11, 0.12), K.VELVET)
	var z := _dp * 0.5
	_so_ball(Vector3(m, _h * 0.52, z - _dp * 0.16), _w * 0.20, c, 11, 0.85, 1.15)
	_so_ball(Vector3(m, _h * 0.42, z + _dp * 0.10), _w * 0.12, c, 10, 0.85, 1.1)
	for e: float in [-1.0, 1.0]:
		for q in 4:
			var a := lerpf(-0.95, 0.95, q / 3.0)
			var d := Vector3(e * cos(a), 0, sin(a))
			bar([Vector3(m, _h * 0.42, z + _dp * 0.06) + d * _w * 0.09, Vector3(m, _h * 0.98, z) + d * _w * 0.30, Vector3(m, 0.02, z) + Vector3(d.x * _w * 0.48, 0, d.z * _dp * 0.48)], 0.025, c.lightened(0.05), 5)
		for q in 2:
			soft(m + e * (0.035 + q * 0.05) - 0.018, m + e * (0.035 + q * 0.05) + 0.018, _h * 0.46 + q * 0.03, _h * 0.46 + q * 0.03 + 0.036, z + _dp * 0.10 + _w * 0.11, z + _dp * 0.10 + _w * 0.135, 0.012, SO_LAMPS[1])
		_so_roll(Vector3(m + e * 0.04, _h * 0.36, z + _dp * 0.10 + _w * 0.11), Vector3(m + e * 0.03, _h * 0.22, z + _dp * 0.10 + _w * 0.13), 0.02, SO_BONE, 5, 0.003)


func _so_pinata() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	var cols := [BRIGHT[rng.randi() % 6], BRIGHT[rng.randi() % 6], Color(0.96, 0.95, 0.92)]
	for q in 5:
		soft(m - 0.11, m + 0.11, _h * 0.40, _h * 0.68, _dp * (0.10 + q * 0.13), _dp * (0.10 + (q + 1) * 0.13), 0.01, _tone(cols[q % 3], K.CORDUROY))
	for x: float in [m - 0.075, m + 0.075]:
		for q in 2:
			for y in 3:
				box(x - 0.03, x + 0.03, _h * 0.14 * y, _h * 0.14 * (y + 1), _dp * (0.13 + q * 0.50), _dp * (0.23 + q * 0.50), _tone(cols[(y + q) % 3], K.CORDUROY), SIDES)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(m, _h * 0.62, _dp * 0.68)), func(): soft(-0.07, 0.07, 0.0, _h * 0.30, -0.06, 0.06, 0.01, _tone(cols[1], K.CORDUROY)))
	soft(m - 0.065, m + 0.065, _h * 0.78, _h * 0.92, _dp * 0.74, _dp * 0.98, 0.02, _tone(cols[0], K.CORDUROY))
	_so_eyes(m, _h * 0.88, _dp * 0.90, 0.066, 0.014)
	for e: float in [-1.0, 1.0]:
		_so_roll(Vector3(m + e * 0.045, _h * 0.90, _dp * 0.76), Vector3(m + e * 0.07, _h * 1.02, _dp * 0.74), 0.025, _tone(cols[2], K.CORDUROY), 5, 0.004)
	holds("g_candy", rng.randi_range(4, 9))


# ------------------------------------------------------------------ somebody built that

func _so_robot() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	var c := SO_CARD if rng.randf() < 0.45 else SO_TIN if rng.randf() < 0.6 else _tone(St.pick(rng, SHELLS), K.STEEL)
	for e: float in [-1.0, 1.0]:
		_so_roll(Vector3(m + e * _w * 0.17, 0.06, z), Vector3(m + e * _w * 0.17, _h * 0.40, z), 0.075, SO_TIN, 9)
		soft(m + e * _w * 0.17 - 0.09, m + e * _w * 0.17 + 0.09, 0, 0.08, z - 0.10, z + 0.16, 0.01, c)
		var up := rng.randf() < 0.4
		bar([Vector3(m + e * _w * 0.34, _h * 0.68, z), Vector3(m + e * _w * 0.45, _h * 0.54, z + 0.03), Vector3(m + e * _w * 0.42, _h * (0.86 if up else 0.42), z + 0.16)], 0.045, SO_TIN, 8)
		for q: float in [-0.03, 0.03]:
			box(m + e * _w * 0.42 + q - 0.012, m + e * _w * 0.42 + q + 0.012, _h * (0.86 if up else 0.36), _h * (0.92 if up else 0.42), z + 0.13, z + 0.19, REDDISH, ALL)
	soft(m - _w * 0.32, m + _w * 0.32, _h * 0.38, _h * 0.74, z - _dp * 0.32, z + _dp * 0.32, 0.01, c)
	_so_roll(Vector3(m, _h * 0.73, z), Vector3(m, _h * 0.78, z), 0.06, SO_TIN, 8)
	soft(m - _w * 0.22, m + _w * 0.22, _h * 0.77, _h * 0.95, z - _dp * 0.25, z + _dp * 0.25, 0.01, c)
	var lamp: Color = SO_LAMPS[rng.randi() % 4]
	for e: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(m + e * _w * 0.10, _h * 0.885, z + _dp * 0.25)), func():
			turned(0, 0, [Vector2(0.040, 0.0), Vector2(0.040, 0.02), Vector2(0.0, 0.03)], 9, lamp))
		rod(Vector3(m + e * 0.05, _h * 0.95, z), Vector3(m + e * 0.09, _h, z), 0.005, SO_TIN, 4)
		_so_ball(Vector3(m + e * 0.09, _h, z), 0.016, REDDISH, 6)
	detail(true)
	box(m - _w * 0.12, m + _w * 0.12, _h * 0.80, _h * 0.825, z + _dp * 0.25, z + _dp * 0.255, SO_INK, FRONT)
	for q in 5:
		box(m - _w * 0.10 + q * _w * 0.045, m - _w * 0.08 + q * _w * 0.045, _h * 0.802, _h * 0.823, z + _dp * 0.255, z + _dp * 0.258, WHITE, FRONT)
	_word(["BRENDA", "ROB BOT", "MK 7", "BUTLER", "HUG ME", "SORRY", "SON", "UNIT"][rng.randi() % 8], m, _h * 0.64, 0.075, z + _dp * 0.324, SO_INK, _w * 0.54)
	for q in 6:
		soft(m - _w * 0.22 + (q % 3) * 0.09, m - _w * 0.22 + (q % 3) * 0.09 + 0.05, _h * 0.45 + (q / 3) * 0.08, _h * 0.45 + (q / 3) * 0.08 + 0.05, z + _dp * 0.31, z + _dp * 0.335, 0.012, SO_LAMPS[rng.randi() % 5] if rng.randf() < 0.5 else _tone(St.pick(rng, BRIGHT), K.PLASTIC))
	_disc(m + _w * 0.18, _h * 0.50, 0.05, z + _dp * 0.324, PAPER, 12)
	rod(Vector3(m + _w * 0.18, _h * 0.50, z + _dp * 0.33), Vector3(m + _w * 0.18 + 0.03, _h * 0.50 + 0.025, z + _dp * 0.33), 0.004, REDDISH, 4)
	detail(false)


func _so_rocket() -> void:
	var m := _w * 0.5
	var c := _tone(Color(0.90, 0.89, 0.86), K.STEEL)
	var r := _w * 0.29
	for q in 4:
		var a := TAU * q / 4.0 + PI * 0.25
		inside(Transform3D(Basis(Vector3.UP, -a), Vector3(m, 0, _dp * 0.5)), func():
			_flat_shape(PackedVector2Array([Vector2(r * 0.8, 0.10), Vector2(_w * 0.48, 0.0), Vector2(_w * 0.48, 0.20), Vector2(r * 0.8, _h * 0.36)]), 0.012, REDDISH)
			_flat_shape(PackedVector2Array([Vector2(r * 0.8, _h * 0.36), Vector2(_w * 0.48, 0.20), Vector2(_w * 0.48, 0.0), Vector2(r * 0.8, 0.10)]), -0.012, REDDISH))
	turned(m, _dp * 0.5, [Vector2(r * 0.55, 0.05), Vector2(r * 0.75, 0.0), Vector2(r * 0.5, 0.16)], 11, DARK_STEEL)
	turned(m, _dp * 0.5, [Vector2(r * 0.80, 0.14), Vector2(r, _h * 0.22), Vector2(r, _h * 0.62)], 14, c)
	turned(m, _dp * 0.5, [Vector2(r, _h * 0.62), Vector2(r * 0.80, _h * 0.78), Vector2(r * 0.36, _h * 0.93), Vector2(0.0, _h)], 14, REDDISH)
	turned(m, _dp * 0.5, [Vector2(r * 1.015, _h * 0.27), Vector2(r * 1.015, _h * 0.30)], 14, SO_INK)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(m, _h * 0.53, _dp * 0.5 + r * 0.92)), func():
		turned(0, 0, [Vector2(0.13, 0.0), Vector2(0.13, 0.05), Vector2(0.10, 0.06), Vector2(0.10, 0.035)], 14, BRASS)
		turned(0, 0, [Vector2(0.10, 0.04), Vector2(0.0, 0.045)], 14, SCREEN))
	detail(true)
	var say: String = ["OHIO OR BUST", "MOON", "PLAN B", "USED", "ONE WAY", "BYE LINDA"][rng.randi() % 6]
	for q in say.length():
		_word(say[q], m, _h * 0.455 - q * 0.058, 0.044, _dp * 0.5 + r * 1.02, SO_INK)
	detail(false)
	# The ladder to it.
	for x: float in [m + r + 0.02, m + r + 0.24]:
		rod(Vector3(x, 0, _dp * 0.86), Vector3(x, _h * 0.56, _dp * 0.62), 0.014, SO_TIN, 5)
	for q in 5:
		rod(Vector3(m + r + 0.02, _h * (0.09 + q * 0.10), _dp * (0.82 - q * 0.043)), Vector3(m + r + 0.24, _h * (0.09 + q * 0.10), _dp * (0.82 - q * 0.043)), 0.010, SO_TIN, 5)


## Two water tanks, a paint can and a dream.
func _so_sub() -> void:
	var m := _w * 0.5
	var c := _tone([Color(0.94, 0.76, 0.14), Color(0.40, 0.46, 0.42), Color(0.60, 0.20, 0.18)][rng.randi() % 3], K.STEEL)
	var r := minf(_w * 0.42, _h * 0.32)
	var y := r + 0.16
	for z: float in [_dp * 0.26, _dp * 0.70]:
		soft(m - r * 0.9, m + r * 0.9, 0, 0.20, z - 0.06, z + 0.06, 0.005, SO_WOOD)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(m, y, 0)), func():
		turned(0, 0, [Vector2(0.0, _dp * 0.05), Vector2(r * 0.45, _dp * 0.08), Vector2(r * 0.94, _dp * 0.26), Vector2(r, _dp * 0.36), Vector2(r, _dp * 0.76), Vector2(r * 0.78, _dp * 0.90), Vector2(r * 0.40, _dp * 0.97), Vector2(0.0, _dp * 0.985)], 14, c)
		for q in 3:
			turned(0, 0, [Vector2(r * 1.02, _dp * (0.36 + q * 0.19)), Vector2(r * 1.04, _dp * (0.37 + q * 0.19)), Vector2(r * 1.02, _dp * (0.38 + q * 0.19))], 14, DARK_STEEL)
		turned(0, 0, [Vector2(r * 0.44, _dp * 0.955), Vector2(r * 0.40, _dp * 0.985), Vector2(0.0, _dp * 0.99)], 12, BRASS)
		turned(0, 0, [Vector2(r * 0.34, _dp * 0.988), Vector2(0.0, _dp * 1.0)], 12, SCREEN))
	turned(m, _dp * 0.52, [Vector2(r * 0.52, y + r * 0.8), Vector2(r * 0.48, y + r + 0.28), Vector2(r * 0.54, y + r + 0.29), Vector2(r * 0.50, y + r + 0.33), Vector2(0.0, y + r + 0.36)], 12, c)
	bar([Vector3(m + 0.10, y + r + 0.2, _dp * 0.46), Vector3(m + 0.10, _h, _dp * 0.46), Vector3(m + 0.10, _h, _dp * 0.46 + 0.14)], 0.030, SO_TIN, 7)
	for q in 4:
		var a := TAU * q / 4.0
		inside(Transform3D(Basis(Vector3.BACK, a), Vector3(m, y, _dp * 0.035)), func(): inside(Transform3D(Basis(Vector3.UP, 0.6), Vector3(0, 0.12, 0)), func(): soft(-0.05, 0.05, -0.08, 0.10, -0.008, 0.008, 0.004, BRASS)))
	for e: float in [-1.0, 1.0]:
		for q in 2:
			inside(Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3(m + e * r * 0.98, y + r * 0.12, _dp * (0.44 + q * 0.20))), func():
				_disc(0, 0, 0.12, 0.030, BRASS, 12)
				_disc(0, 0, 0.09, 0.036, SCREEN, 12))
	soft(m - r * 0.7, m + r * 0.7, y - r * 1.02, y - r * 0.72, _dp * 0.955, _dp * 0.965, 0.004, WHITE)
	_word(["USS LINDA", "WET DAVE", "SS NOPE", "LAKE EERIE"][rng.randi() % 4], m, y - r * 0.95, r * 0.17, _dp * 0.967, SO_INK, r * 1.25)


func _so_ufo() -> void:
	var m := _w * 0.5
	var y := _h * 0.44
	for q in 3:
		var a := TAU * q / 3.0 + PI * 0.5
		bar([Vector3(m + cos(a) * m * 0.45, y, m + sin(a) * m * 0.45), Vector3(m + cos(a) * m * 0.72, 0.03, m + sin(a) * m * 0.72)], 0.025, SO_TIN, 6)
		turned(m + cos(a) * m * 0.72, m + sin(a) * m * 0.72, [Vector2(0.09, 0.0), Vector2(0.07, 0.03), Vector2(0.0, 0.035)], 9, DARK_STEEL)
	turned(m, m, [Vector2(m * 0.20, y - 0.10), Vector2(m * 0.60, y - 0.02), Vector2(m * 0.98, y + 0.11), Vector2(m * 0.98, y + 0.15), Vector2(m * 0.60, y + 0.29), Vector2(m * 0.44, y + 0.32)], 18, SO_FOIL)
	turned(m, m, [Vector2(m * 0.42, y + 0.31), Vector2(m * 0.38, y + 0.46), Vector2(m * 0.24, _h - 0.03), Vector2(0.0, _h)], 14, SO_LAMPS[2].darkened(0.25))
	for q in 12:
		var a := TAU * q / 12.0
		_so_ball(Vector3(m + cos(a) * m * 0.80, y + 0.215, m + sin(a) * m * 0.80), 0.040, SO_LAMPS[q % 5], 7)
	detail(true)
	box(m - 0.20, m + 0.20, y - 0.005, y + 0.09, m * 1.80, m * 1.96 + 0.006, _tone(Color(0.16, 0.30, 0.56), K.ENAMEL), FRONT)
	_word(["MICHIGAN", "ALN 1", "NOT A UFO", "RENTAL"][rng.randi() % 4], m, y + 0.02, 0.05, m * 1.96 + 0.009, WHITE, 0.34)
	detail(false)


func _so_organ() -> void:
	var c := _tone(Color(0.30, 0.20, 0.14), K.WALNUT)
	soft(0, _w, 0, 0.74, 0.04, _dp * 0.60, 0.01, c)
	soft(0.10, _w - 0.10, 0.70, 0.76, _dp * 0.50, _dp, 0.008, c.lightened(0.08))
	var n := int((_w - 0.30) / 0.026)
	for q in n:
		box(0.15 + q * 0.026, 0.15 + q * 0.026 + 0.022, 0.76, 0.775, _dp * 0.70, _dp * 0.96, WHITE, TOP | FRONT)
		if q % 7 in [1, 2, 4, 5, 6]:
			box(0.143 + q * 0.026, 0.143 + q * 0.026 + 0.014, 0.775, 0.79, _dp * 0.70, _dp * 0.86, SO_INK, ALL)
	var pipes := int(_w / 0.115)
	for q in pipes:
		var t := absf(q - (pipes - 1) * 0.5) / (pipes * 0.5)
		var x := _w * (q + 0.5) / pipes
		var top := lerpf(_h, _h * 0.62, t)
		var col: Color = [SO_TIN, WHITE, Color(0.72, 0.40, 0.24, K.HAMMERED / 255.0)][q % 3]
		turned(x, _dp * 0.28, [Vector2(0.020, 0.72), Vector2(0.044, 0.90), Vector2(0.044, top), Vector2(0.036, top), Vector2(0.036, top - 0.05)], 8, col)
		box(x - 0.022, x + 0.022, 0.97, 1.02, _dp * 0.28 + 0.03, _dp * 0.28 + 0.046, SO_INK, FRONT)
	detail(true)
	soft(_w * 0.5 - 0.18, _w * 0.5 + 0.18, 0.78, 1.02, _dp * 0.60, _dp * 0.61, 0.003, PAPER)
	_word("POLKA IN D", _w * 0.5, 0.90, 0.035, _dp * 0.613, SO_INK, 0.30)
	detail(false)


## Round and black, with a fuse, like in the cartoons. That makes it worse.
func _so_bomb() -> void:
	var m := _w * 0.5
	var r := m * 0.92
	var c := _tone(Color(0.12, 0.12, 0.13), K.ENAMEL)
	turned(m, m, [Vector2(m * 0.62, 0.0), Vector2(m * 0.56, 0.14), Vector2(0.0, 0.14)], 12, SO_WOOD)
	_so_ball(Vector3(m, 0.10 + r, m), r, c, 16)
	turned(m, m, [Vector2(r * 0.28, 0.06 + r * 1.94), Vector2(r * 0.28, 0.12 + r * 2.10), Vector2(0.0, 0.12 + r * 2.10)], 11, DARK_STEEL)
	bar([Vector3(m, r * 2.1 + 0.1, m), Vector3(m + 0.03, _h - 0.10, m), Vector3(m + 0.14, _h - 0.03, m + 0.02), Vector3(m + 0.24, _h - 0.08, m + 0.03)], 0.014, Color(0.80, 0.74, 0.60, K.CLOTH / 255.0), 5)
	_word(["OOPS", "BOMB", "1 TON", "DAVE", "FISH"][rng.randi() % 5], m, 0.10 + r * 0.92, r * 0.30, m * 1.98, WHITE, r * 1.1, 0.03)


func _so_button() -> void:
	var c := _tone(Color(0.66, 0.67, 0.68), K.STEEL)
	soft(0.04, _w - 0.04, 0, _h * 0.76, 0.04, _dp - 0.04, 0.01, c)
	soft(0, _w, _h * 0.74, _h * 0.82, 0, _dp, 0.01, YELLOW)
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.36, _h * 0.82), Vector2(_w * 0.34, _h * 0.88), Vector2(_w * 0.28, _h * 0.88), Vector2(_w * 0.28, _h * 0.96), Vector2(_w * 0.20, _h), Vector2(0.0, _h)], 14, REDDISH)
	var lines: Array = [["DO NOT", "PUSH"], ["PUSH", "MAYBE"], ["SNACKS"], ["GARAGE", "DOOR", "OHIO"], ["ENDS", "EVERYTHING"]][rng.randi() % 5]
	detail(true)
	soft(0.09, _w - 0.09, _h * 0.36, _h * 0.66, _dp - 0.05, _dp - 0.034, 0.004, PAPER)
	_so_lines(lines, _w * 0.5, _h * 0.65, _h * 0.28 / lines.size(), _dp - 0.032, SO_INK, _w - 0.24)
	detail(false)


# ------------------------------------------------------------------ places one can keep in a unit

func _so_throne() -> void:
	var m := _w * 0.5
	var cloth := _tone(Color(0.48, 0.06, 0.16), K.VELVET)
	for q in 3:
		soft(q * 0.10, _w - q * 0.10, q * 0.13, (q + 1) * 0.13, 0, _dp - q * 0.20, 0.008, [HO_STONE, cloth][q % 2])
	soft(m - 0.36, m + 0.36, 0.39, _h, 0.02, 0.10, 0.02, cloth)
	for x: float in [m - 0.40, m + 0.40]:
		turned(x, 0.08, [Vector2(0.05, 0.39), Vector2(0.035, 0.6), Vector2(0.035, _h - 0.16), Vector2(0.06, _h - 0.12), Vector2(0.0, _h - 0.02)], 9, REAL_GOLD)
	for q in 5:
		_so_roll(Vector3(m - 0.20 + q * 0.10, _h, 0.06), Vector3(m - 0.20 + q * 0.10, _h + (0.16 if q % 2 == 0 else 0.10), 0.06), 0.035, REAL_GOLD, 5, 0.004)
	soft(m - 0.23, m + 0.23, 0.76, 1.12, 0.12, 0.30, 0.03, REAL_GOLD)
	turned(m, 0.52, [Vector2(0.13, 0.39), Vector2(0.11, 0.50), Vector2(0.20, 0.74), Vector2(0.22, 0.78), Vector2(0.15, 0.79), Vector2(0.10, 0.70), Vector2(0.0, 0.66)], 14, REAL_GOLD, 1.0, 1.2)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(m, 0.79, 0.33)), func(): soft(-0.20, 0.20, 0.0, 0.44, -0.02, 0.01, 0.01, REAL_GOLD))
	rod(Vector3(m + 0.23, 1.02, 0.24), Vector3(m + 0.31, 0.98, 0.26), 0.012, STEEL, 5)
	thing("toilet_paper")
	turned(m - 0.34, 0.44, [Vector2(0.055, 0.40), Vector2(0.055, 0.50), Vector2(0.0, 0.50)], 9, WHITE)
	done()


func _so_sarcophagus() -> void:
	var m := _w * 0.5
	var blue := _tone(Color(0.12, 0.24, 0.52), K.ENAMEL)
	var z := _dp * 0.5
	var widths := [[0.0, 0.62], [0.10, 0.70], [0.55, 0.86], [0.72, 1.0], [0.80, 0.94], [0.84, 0.56], [0.92, 0.60], [0.985, 0.42], [1.0, 0.0]]
	for q in widths.size() - 1:
		var col := REAL_GOLD
		turned(m, z, [Vector2(m * widths[q][1], _h * widths[q][0]), Vector2(m * widths[q + 1][1], _h * widths[q + 1][0])], 12, col if q != 5 else REAL_GOLD.darkened(0.1), 1.0, _dp * 0.48 / m)
	for q in 9:
		var y := _h * (0.08 + q * 0.055)
		var r := m * lerpf(0.72, 0.88, q / 8.0) + 0.004
		turned(m, z, [Vector2(r, y), Vector2(r, y + 0.030)], 12, [blue, REDDISH][q % 2], 1.0, _dp * 0.485 / m)
	for e: float in [-1.0, 1.0]:
		for q in 4:
			soft(m + e * m * 0.60 - 0.035, m + e * m * 0.60 + 0.035, _h * (0.73 + q * 0.055), _h * (0.755 + q * 0.055), z + _dp * 0.05, z + _dp * 0.40, 0.012, blue)
		bar([Vector3(m + e * m * 0.72, _h * 0.72, z + _dp * 0.32), Vector3(m - e * m * 0.26, _h * 0.63, z + _dp * 0.46)], 0.035, REAL_GOLD.darkened(0.12), 6)
	_so_ball(Vector3(m, _h * 0.90, z + _dp * 0.20), m * 0.36, REAL_GOLD.lightened(0.15), 10, 1.15, 0.8)
	_so_eyes(m, _h * 0.915, z + _dp * 0.20 + m * 0.28, m * 0.14, 0.018)
	bar([Vector3(m, _h * 0.855, z + _dp * 0.42), Vector3(m, _h * 0.80, z + _dp * 0.46)], 0.018, blue, 5)
	detail(true)
	_word(["KING TOD", "TUT TUT", "MUMMY", "DO NOT UNWRAP"][rng.randi() % 4], m, _h * 0.335, 0.045, z + _dp * 0.50, SO_INK, m * 1.0)
	detail(false)


## The freezer with the chain around it.
func _so_freezer() -> void:
	var c := _tone([Color(0.90, 0.90, 0.88), Color(0.74, 0.70, 0.56), Color(0.56, 0.66, 0.62)][rng.randi() % 3], K.ENAMEL)
	soft(0, _w, 0.04, _h - 0.09, 0, _dp, 0.02, c)
	soft(-0.005, _w + 0.005, _h - 0.08, _h, 0, _dp + 0.01, 0.025, c.lightened(0.04))
	if rng.randf() < 0.6:
		for x: float in [_w * 0.28, _w * 0.72]:
			var y := 0.05
			while y < _h:
				soft(x - 0.018, x + 0.018, y, y + 0.05, _dp + 0.004, _dp + 0.018, 0.006, SO_TIN)
				y += 0.062
			box(x - 0.014, x + 0.014, _h, _h + 0.012, 0.0, _dp + 0.012, SO_TIN, ALL)
	detail(true)
	var lines: Array = [["DO NOT", "OPEN"], ["VENISON", "PROBABLY"], ["DAVE"], ["SNOWBALLS", "1978"], ["NOT", "GRANDMA"], ["LEFTOVERS"], ["IT", "HUMS"], ["JUST FISH"], ["ICE", "FOR LATER"]][rng.randi() % 9]
	soft(_w * 0.5 - 0.17, _w * 0.5 + 0.17, _h * 0.44, _h * 0.72, _dp, _dp + 0.004, 0.002, PAPER)
	_so_lines(lines, _w * 0.5, _h * 0.71, _h * 0.26 / lines.size(), _dp + 0.006, SO_INK, 0.30)
	detail(false)
	holds("g_meat", rng.randi_range(2, 7))
	holds("g_frozen", rng.randi_range(1, 5))


## He is nearly at the bank, or he was.
func _so_hole() -> void:
	var m := _w * 0.5
	var z := _dp * 0.55
	turned(m, z, [Vector2(m * 0.92, 0.0), Vector2(m * 0.66, 0.05), Vector2(m * 0.56, 0.05), Vector2(m * 0.50, 0.012)], 13, Color(0.58, 0.57, 0.54, K.GRANITE / 255.0), 1.0, 0.85)
	turned(m, z, [Vector2(m * 0.51, 0.014), Vector2(0.0, 0.013)], 13, Color(0.03, 0.025, 0.02, K.PAINT / 255.0), 1.0, 0.85)
	for q in 2:
		var x := m * (0.42 + 1.16 * q)
		turned(x, _dp * 0.18, [Vector2(m * 0.42, 0.0), Vector2(m * 0.26, _h * 0.30), Vector2(m * 0.08, _h * 0.50), Vector2(0.0, _h * 0.53)], 10, SO_EARTH, 1.0, 0.7)
	for q in 9:
		var a := rng.randf() * TAU
		var r := m * rng.randf_range(0.60, 0.88)
		_so_ball(Vector3(m + cos(a) * r, 0.03, z + sin(a) * r * 0.8), rng.randf_range(0.03, 0.07), [SO_EARTH, GRAVE][q % 2], 6, 0.7)
	for x: float in [m - 0.15, m + 0.15]:
		rod(Vector3(x, 0.0, z - 0.10), Vector3(x, _h * 0.86, z - 0.28), 0.018, SO_WOOD, 5)
	for q in 3:
		rod(Vector3(m - 0.15, _h * (0.18 + q * 0.24), z - 0.137 - q * 0.05), Vector3(m + 0.15, _h * (0.18 + q * 0.24), z - 0.137 - q * 0.05), 0.013, SO_WOOD, 5)
	inside(Transform3D(Basis(Vector3.BACK, 0.22), Vector3(m * 1.62, _h * 0.30, _dp * 0.20)), func():
		rod(Vector3(0, 0.0, 0), Vector3(0, _h * 0.66, 0), 0.016, SO_WOOD, 6)
		soft(-0.05, 0.05, _h * 0.66, _h * 0.69, -0.014, 0.014, 0.008, SO_WOOD))
	detail(true)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(m * 0.42, _h * 0.22, _dp * 0.42)), func():
		soft(-0.17, 0.17, 0.0, 0.20, -0.008, 0.0, 0.003, SO_CARD)
		_so_lines([["BANK", "300 FT"], ["CHINA", "SOON"], ["ALMOST", "OUT"], ["WRONG", "WAY"]][rng.randi() % 4], 0, 0.19, 0.085, 0.002, SO_INK, 0.30))
	detail(false)


## The whole town, and the 4:15 that never stops.
func _so_trains() -> void:
	var y := _h * 0.72
	box(0, _w, y - 0.10, y, 0, _dp, SO_WOOD, ALL)
	for x: float in [0.06, _w - 0.06]:
		for z: float in [0.06, _dp - 0.06]:
			box(x - 0.04, x + 0.04, 0, y - 0.10, z - 0.04, z + 0.04, SO_WOOD, SIDES)
	box(0.02, _w - 0.02, y, y + 0.008, 0.02, _dp - 0.02, Color(0.30, 0.44, 0.20, K.VELVET / 255.0), TOP | FRONT | SIDES)
	y += 0.008
	turned(_w * 0.24, _dp * 0.32, [Vector2(0.24, y), Vector2(0.17, y + 0.12), Vector2(0.06, _h - 0.03), Vector2(0.0, _h)], 9, Color(0.40, 0.42, 0.34, K.GRANITE / 255.0))
	turned(_w * 0.24, _dp * 0.32, [Vector2(0.085, _h - 0.055), Vector2(0.0, _h + 0.004)], 9, WHITE)
	var c := Vector3(_w * 0.5, y + 0.008, _dp * 0.5)
	var at_ := func(a: float) -> Vector3: return c + Vector3(cos(a) * _w * 0.43, 0, sin(a) * _dp * 0.40)
	for q in 30:
		var a: Vector3 = at_.call(TAU * q / 30.0)
		var b: Vector3 = at_.call(TAU * (q + 1) / 30.0)
		var side_ := (b - a).normalized().cross(Vector3.UP) * 0.018
		rod(a - side_, b - side_, 0.004, SO_TIN, 4)
		rod(a + side_, b + side_, 0.004, SO_TIN, 4)
	var from := rng.randf() * TAU
	for q in 5:
		var a := from - q * 0.24
		var p: Vector3 = at_.call(a)
		var d: Vector3 = (at_.call(a + 0.05) as Vector3) - p
		inside(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), p), func():
			var col := SO_INK if q == 0 else _tone(BRIGHT[q % 6], K.ENAMEL)
			soft(-0.026, 0.026, 0.01, 0.062, -0.065, 0.065, 0.006, col)
			if q == 0:
				turned(0, 0.035, [Vector2(0.012, 0.06), Vector2(0.016, 0.095), Vector2(0.0, 0.095)], 7, SO_INK)
				soft(-0.024, 0.024, 0.06, 0.09, -0.06, -0.02, 0.004, REDDISH))
	for q in 9:
		var x := _w * (0.36 + (q % 5) * 0.095)
		var z := _dp * (0.40 + (q / 5) * 0.22)
		var s := rng.randf_range(0.032, 0.046)
		var h := rng.randf_range(0.045, 0.085)
		box(x - s, x + s, y, y + h, z - s, z + s, _tone(St.pick(rng, [Color(0.90, 0.88, 0.80), Color(0.62, 0.30, 0.24), Color(0.44, 0.54, 0.62), Color(0.84, 0.72, 0.40)]), K.PAINT), SIDES)
		turned(x, z, [Vector2(s * 1.55, y + h), Vector2(0.0, y + h + s * 1.2)], 4, _tone(Color(0.30, 0.20, 0.17), K.PAINT))
	for q in 10:
		var a := rng.randf() * TAU
		var p := Vector2(_w * 0.5 + cos(a) * _w * 0.32, _dp * 0.5 + sin(a) * _dp * 0.28)
		turned(p.x, p.y, [Vector2(0.024, y), Vector2(0.0, y + 0.075)], 6, Color(0.14, 0.32, 0.18, K.VELVET / 255.0))


## A storage place in a storage unit. There is a smaller one in it.
func _so_tiny() -> void:
	var y := _h * 0.62
	soft(0, _w, y - 0.04, y, 0, _dp, 0.008, SO_WOOD)
	for x: float in [0.06, _w - 0.06]:
		for z: float in [0.06, _dp - 0.06]:
			rod(Vector3(x, 0, z), Vector3(x, y - 0.04, z), 0.022, SO_WOOD, 6)
	box(0.03, _w - 0.03, y, y + 0.006, 0.03, _dp - 0.03, Color(0.30, 0.30, 0.31, K.GRANITE / 255.0), TOP)
	for r in 3:
		var z := _dp * (0.10 + r * 0.29)
		var h := 0.13
		box(0.08, _w - 0.08, y, y + h, z, z + _dp * 0.17, Color(0.86, 0.84, 0.78, K.PAINT / 255.0), ALL)
		box(0.07, _w - 0.07, y + h, y + h + 0.012, z - 0.012, z + _dp * 0.17 + 0.012, _team(K.ENAMEL), ALL)
		var n := int((_w - 0.20) / 0.105)
		detail(true)
		for q in n:
			var x := 0.10 + q * (_w - 0.20) / n
			box(x + 0.010, x + 0.090, y + 0.004, y + 0.100, z + _dp * 0.17, z + _dp * 0.17 + 0.003, _team(K.ENAMEL) if rng.randf() < 0.88 else SO_INK, FRONT)
		detail(false)
	soft(_w * 0.5 - 0.36, _w * 0.5 + 0.36, _h - 0.17, _h, 0.02, 0.04, 0.006, _team(K.ENAMEL))
	for e: float in [-0.3, 0.3]:
		rod(Vector3(_w * 0.5 + e, y, 0.03), Vector3(_w * 0.5 + e, _h - 0.17, 0.03), 0.012, SO_TIN, 5)
	_word("SELF SELF STORAGE", _w * 0.5, _h - 0.115, 0.055, 0.043, WHITE, 0.64)


## One small step, take 14.
func _so_moon() -> void:
	box(0, _w, 0, _h, 0, 0.04, Color(0.02, 0.02, 0.03, K.PAINT / 255.0), ALL)
	detail(true)
	for q in 34:
		var x := rng.randf_range(0.05, _w - 0.05)
		var y := rng.randf_range(_h * 0.32, _h - 0.05)
		var r := rng.randf_range(0.006, 0.016)
		box(x - r, x + r, y - r, y + r, 0.04, 0.042, WHITE, FRONT)
	_disc(_w * 0.80, _h * 0.78, 0.15, 0.045, _tone(Color(0.16, 0.40, 0.74), K.PAINT), 16)
	_flat_shape(PackedVector2Array([Vector2(_w * 0.80 - 0.08, _h * 0.76), Vector2(_w * 0.80 + 0.02, _h * 0.74), Vector2(_w * 0.80 + 0.06, _h * 0.82), Vector2(_w * 0.80 - 0.03, _h * 0.85)]), 0.048, _tone(Color(0.24, 0.52, 0.26), K.PAINT))
	detail(false)
	var dust := Color(0.58, 0.58, 0.57, K.PEBBLED / 255.0)
	box(0, _w, 0, 0.07, 0.04, _dp, dust, ALL)
	for q in 5:
		var x := _w * (0.12 + q * 0.19)
		var z := _dp * rng.randf_range(0.30, 0.82)
		var r := rng.randf_range(0.10, 0.17)
		turned(x, z, [Vector2(r, 0.07), Vector2(r * 0.80, 0.115), Vector2(r * 0.62, 0.11), Vector2(r * 0.44, 0.075), Vector2(0.0, 0.074)], 10, dust.lightened(0.06))
	rod(Vector3(_w * 0.26, 0.07, _dp * 0.46), Vector3(_w * 0.26, 1.46, _dp * 0.46), 0.012, SO_TIN, 5)
	for q in 7:
		box(_w * 0.26, _w * 0.26 + 0.52, 1.12 + q * 0.047, 1.12 + (q + 1) * 0.047, _dp * 0.46 - 0.004, _dp * 0.46 + 0.004, REDDISH if q % 2 == 0 else WHITE, ALL)
	box(_w * 0.26, _w * 0.26 + 0.22, 1.26, 1.45, _dp * 0.46 - 0.006, _dp * 0.46 + 0.006, _tone(Color(0.14, 0.22, 0.46), K.CLOTH), ALL)
	# The clapper lies on the ground.
	inside(Transform3D(Basis(Vector3.RIGHT, -1.2), Vector3(_w * 0.68, 0.08, _dp * 0.84)), func():
		soft(-0.15, 0.15, 0, 0.20, -0.01, 0.0, 0.003, SO_INK)
		_so_lines(["MOON", "TAKE 14"], 0, 0.19, 0.085, 0.002, WHITE, 0.26))


func _so_astronaut() -> void:
	var m := _w * 0.5
	var z := _dp * 0.52
	var c := _tone(Color(0.90, 0.90, 0.88), K.CLOTH)
	for e: float in [-1.0, 1.0]:
		soft(m + e * 0.12 - 0.09, m + e * 0.12 + 0.09, 0.05, _h * 0.47, z - 0.10, z + 0.10, 0.05, c)
		soft(m + e * 0.12 - 0.10, m + e * 0.12 + 0.10, 0, 0.12, z - 0.12, z + 0.18, 0.04, Color(0.56, 0.57, 0.58, K.PLASTIC / 255.0))
		var up := e > 0.0 and rng.randf() < 0.6
		bar([Vector3(m + e * 0.22, _h * 0.74, z), Vector3(m + e * 0.31, _h * 0.60, z + 0.02), Vector3(m + e * 0.29, _h * (0.84 if up else 0.47), z + 0.14)], 0.072, c, 8)
		_so_ball(Vector3(m + e * 0.29, _h * (0.86 if up else 0.45), z + 0.14), 0.07, REDDISH, 8)
	soft(m - 0.24, m + 0.24, _h * 0.43, _h * 0.80, z - 0.14, z + 0.14, 0.08, c)
	soft(m - 0.20, m + 0.20, _h * 0.46, _h * 0.86, 0.0, z - 0.12, 0.03, c.darkened(0.08))
	_so_ball(Vector3(m, _h * 0.89, z), 0.17, c, 12)
	_so_ball(Vector3(m, _h * 0.89, z + 0.05), 0.135, Color(0.86, 0.62, 0.18, K.ENAMEL / 255.0), 12, 0.8)
	soft(m - 0.11, m + 0.11, _h * 0.58, _h * 0.68, z + 0.13, z + 0.19, 0.01, SO_TIN)
	detail(true)
	_word(["NEIL", "BUZZ", "KYLE", "INTERN"][rng.randi() % 4], m, _h * 0.715, 0.04, z + 0.142, SO_INK, 0.22)
	detail(false)


func _so_spot() -> void:
	var m := _w * 0.5
	for q in 3:
		var a := TAU * q / 3.0 + 0.5
		rod(Vector3(m, _h * 0.44, m), Vector3(m + cos(a) * m * 0.9, 0.01, m + sin(a) * m * 0.9), 0.014, SO_INK, 5)
	rod(Vector3(m, _h * 0.3, m), Vector3(m, _h * 0.86, m), 0.016, SO_INK, 6)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(m, _h * 0.88, m)), func():
		_so_roll(Vector3(0, 0, -0.18), Vector3(0, 0, 0.12), 0.11, BLACK, 12, 0.16)
		_disc(0, 0, 0.145, 0.124, SO_LAMPS[0], 14)
		for e: float in [-1.0, 1.0]:
			inside(Transform3D(Basis(Vector3.UP, e * 0.5), Vector3(e * 0.16, 0, 0.12)), func(): box(-0.005, 0.005, -0.14, 0.14, 0, 0.17, BLACK, ALL)))


## Nobody ate any of it.
func _so_cake() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	turned(m, z, [Vector2(m * 0.98, 0.0), Vector2(m * 0.92, 0.70), Vector2(m * 0.94, 0.74), Vector2(0.0, 0.745)], 14, LINEN)
	var y := 0.745
	var tiers := 5
	var lean := rng.randf_range(0.004, 0.022)
	var ice := _tone([Color(0.94, 0.92, 0.86), Color(0.92, 0.78, 0.78), Color(0.80, 0.86, 0.80)][rng.randi() % 3], K.PLASTIC)
	for q in tiers:
		var r := m * lerpf(0.78, 0.22, q / float(tiers - 1))
		var h := (_h - 0.745 - 0.20) / tiers
		var x := m + lean * q * q
		turned(x, z, [Vector2(r, y), Vector2(r, y + h - 0.01), Vector2(r * 0.96, y + h), Vector2(0.0, y + h)], 14, ice.darkened(0.03 * (q % 2)))
		for k in 10:
			var a := TAU * k / 10.0
			_so_ball(Vector3(x + cos(a) * r, y + 0.02, z + sin(a) * r), 0.026, ice.lightened(0.2), 6)
		y += h
	for e: float in [-1.0, 1.0]:
		if e > 0.0 and rng.randf() < 0.5:
			continue                    # one of the two has left
		var x := m + lean * 16.0 + e * 0.035
		turned(x, z, [Vector2(0.030, y), Vector2(0.018, y + 0.09), Vector2(0.0, y + 0.10)], 7, SO_INK if e < 0.0 else WHITE)
		_so_ball(Vector3(x, y + 0.118, z), 0.018, PEACH, 7)
	detail(true)
	for q in 8:                         # cobwebs
		var a := TAU * q / 8.0
		bar([Vector3(m + lean * 9.0, _h - 0.14, z), Vector3(m + cos(a) * m * 0.72, 0.98, z + sin(a) * m * 0.72), Vector3(m + cos(a) * m * 0.95, 0.75, z + sin(a) * m * 0.95)], 0.0022, Color(0.80, 0.80, 0.78, K.CLOTH / 255.0), 3)
	detail(false)


func _so_bride() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	var dress := Color(0.90, 0.88, 0.82, K.CLOTH / 255.0).darkened(rng.randf() * 0.12)
	turned(m, z, [Vector2(m * 0.98, 0.0), Vector2(m * 0.70, _h * 0.22), Vector2(m * 0.36, _h * 0.50), Vector2(m * 0.26, _h * 0.60), Vector2(m * 0.42, _h * 0.76), Vector2(m * 0.20, _h * 0.83)], 14, dress, 1.0, _dp / _w)
	var skin := Color(0.88, 0.86, 0.82, K.PLASTIC / 255.0)
	turned(m, z, [Vector2(0.045, _h * 0.82), Vector2(0.045, _h * 0.87)], 7, skin)
	_so_ball(Vector3(m, _h * 0.92, z), 0.085, skin, 9, 1.25)
	for e: float in [-1.0, 1.0]:
		bar([Vector3(m + e * 0.17, _h * 0.78, z), Vector3(m + e * 0.23, _h * 0.62, z + 0.03), Vector3(m + e * 0.05, _h * 0.56, z + 0.20)], 0.034, skin, 6)
	for q in 7:
		var a := TAU * q / 7.0
		_so_ball(Vector3(m + cos(a) * 0.05, _h * 0.58 + sin(a) * 0.04, z + 0.25), 0.035, _tone([Color(0.44, 0.34, 0.22), Color(0.56, 0.40, 0.30)][q % 2], K.CLOTH), 6)
	turned(m, z - 0.03, [Vector2(m * 0.62, _h * 0.44), Vector2(m * 0.42, _h * 0.80), Vector2(0.105, _h * 0.96), Vector2(0.0, _h)], 11, Color(0.92, 0.92, 0.90, K.CLOTH / 255.0), 1.0, 0.72)
	_so_ball(Vector3(m, _h * 0.92, z + 0.055), 0.062, skin, 8, 1.3)


func _so_ring() -> void:
	var c := _tone(Color(0.20, 0.30, 0.56), K.CLOTH)
	var y := _h * 0.42
	box(0, _w, 0, y - 0.03, 0, _dp, c, SIDES)
	box(0.0, _w, y - 0.03, y, 0.0, _dp, WHITE, ALL)
	for x: float in [0.06, _w - 0.06]:
		for z: float in [0.06, _dp - 0.06]:
			rod(Vector3(x, y, z), Vector3(x, _h, z), 0.024, REDDISH, 7)
			_so_ball(Vector3(x, _h, z), 0.036, BRASS, 7)
	for r in 3:
		var h := y + (_h - y) * (0.32 + r * 0.28)
		bar([Vector3(0.06, h, 0.06), Vector3(_w - 0.06, h, 0.06), Vector3(_w - 0.06, h, _dp - 0.06), Vector3(0.06, h, _dp - 0.06), Vector3(0.06, h, 0.06)], 0.010, [REDDISH, WHITE, _tone(Color(0.16, 0.34, 0.70), K.PLASTIC)][r], 5)
	call("_gnome", _w * 0.36, _dp * 0.5, y, 0.42, PI * 0.5)
	call("_gnome", _w * 0.64, _dp * 0.5, y, 0.42, -PI * 0.5)
	_word(["GNOMEMANIA", "NO HOLDS BARRED", "ROUND 41"][rng.randi() % 3], _w * 0.5, y * 0.30, y * 0.32, _dp + 0.003, WHITE, _w * 0.8)


func _so_teaset() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.20, 0.0), Vector2(0.05, 0.05), Vector2(0.05, _h * 0.6), Vector2(_w * 0.44, _h * 0.62), Vector2(_w * 0.5, _h * 0.66), Vector2(0.0, _h * 0.665)], 14, WHITE)
	var y := _h * 0.665
	var c := _tone(St.pick(rng, [Color(0.84, 0.60, 0.66), Color(0.56, 0.68, 0.80), Color(0.92, 0.90, 0.84)]), K.ENAMEL)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.05, y), Vector2(0.10, y + 0.06), Vector2(0.08, y + 0.13), Vector2(0.02, y + 0.15), Vector2(0.0, y + 0.18)], 10, c)
	bar([Vector3(_w * 0.5 + 0.08, y + 0.05, _dp * 0.5), Vector3(_w * 0.5 + 0.17, y + 0.12, _dp * 0.5)], 0.014, c, 6)
	for q in 5:
		var a := TAU * q / 5.0
		var p := Vector2(_w * 0.5 + cos(a) * _w * 0.36, _dp * 0.5 + sin(a) * _w * 0.36)
		thing("mug")
		turned(p.x, p.y, [Vector2(0.055, y), Vector2(0.060, y + 0.008), Vector2(0.024, y + 0.010), Vector2(0.040, y + 0.055), Vector2(0.032, y + 0.050), Vector2(0.0, y + 0.045)], 8, c)
		done()


## Lamps full of slow blobs, all of them on.
func _on_lava(y: float, high: float) -> void:
	var n := int(_w / 0.17)
	for q in n:
		if rng.randf() < 0.12:
			continue
		var x := _w * (q + 0.5) / n
		var z := _dp * 0.5
		var h := minf(high * 0.95, rng.randf_range(0.26, 0.36))
		var c: Color = SO_LAMPS[rng.randi() % 5]
		turned(x, z, [Vector2(0.05, y), Vector2(0.030, y + h * 0.18), Vector2(0.044, y + h * 0.32)], 8, SO_TIN)
		turned(x, z, [Vector2(0.044, y + h * 0.32), Vector2(0.026, y + h * 0.86)], 8, c.darkened(0.45))
		_so_ball(Vector3(x, y + h * rng.randf_range(0.42, 0.56), z + 0.022), 0.024, c, 6)
		_so_ball(Vector3(x, y + h * rng.randf_range(0.64, 0.76), z + 0.018), 0.016, c, 6)
		turned(x, z, [Vector2(0.028, y + h * 0.86), Vector2(0.016, y + h), Vector2(0.0, y + h)], 8, SO_TIN)


func _on_mayo(y: float, high: float) -> void:
	var blue := _tone(Color(0.16, 0.30, 0.62), K.PLASTIC)
	var h := minf(high * 0.82, 0.24)
	var n := int(_w / 0.145)
	box(0.06, _w - 0.06, y, y + h * 0.8, 0.05, _dp * 0.42, Color(0.95, 0.93, 0.84, K.ENAMEL / 255.0).darkened(0.12), FRONT | SIDES | TOP)
	for q in n:
		var x := _w * (q + 0.5) / n
		turned(x, _dp * 0.68, [Vector2(0.062, y), Vector2(0.062, y + h * 0.76), Vector2(0.046, y + h * 0.86)], 6, Color(0.95, 0.93, 0.84, K.ENAMEL / 255.0))
		turned(x, _dp * 0.68, [Vector2(0.050, y + h * 0.86), Vector2(0.050, y + h), Vector2(0.0, y + h)], 6, blue)
		box(x - 0.042, x + 0.042, y + h * 0.26, y + h * 0.58, _dp * 0.68 + 0.045, _dp * 0.68 + 0.0635, blue, FRONT)
	detail(true)
	for q in n:
		_word("MAYO", _w * (q + 0.5) / n, y + h * 0.36, 0.024, _dp * 0.68 + 0.065, WHITE, 0.075)
	detail(false)


func _on_cheese(y: float, high: float) -> void:
	var n := int(_w / 0.36)
	for q in n:
		var x := _w * (q + 0.5) / n
		var h := y
		var c := _tone(St.pick(rng, [Color(0.94, 0.76, 0.30), Color(0.92, 0.62, 0.20), Color(0.92, 0.86, 0.66), Color(0.76, 0.14, 0.12)]), K.PLASTIC)
		while h < y + high - 0.13:
			turned(x, _dp * 0.5, [Vector2(0.155, h), Vector2(0.165, h + 0.02), Vector2(0.165, h + 0.09), Vector2(0.155, h + 0.11), Vector2(0.0, h + 0.11)], 13, c)
			h += 0.112
			if rng.randf() < 0.35:
				break


## Left ones.
func _on_shoes(y: float, _high: float) -> void:
	var n := int(_w / 0.125)
	for q in n:
		var x := _w * (q + 0.5) / n
		var c := _tone(St.pick(rng, SO_CLOTHES + [Color(0.10, 0.10, 0.11), Color(0.40, 0.26, 0.16), Color(0.92, 0.92, 0.90)]), K.LEATHER)
		var l := rng.randf_range(0.24, 0.30)
		soft(x - 0.044, x + 0.044, y, y + 0.022, _dp * 0.5 - l * 0.5, _dp * 0.5 + l * 0.5, 0.01, SO_INK if rng.randf() < 0.6 else WHITE)
		soft(x - 0.040, x + 0.040, y + 0.02, y + 0.075, _dp * 0.5 - l * 0.05, _dp * 0.5 + l * 0.48, 0.024, c)
		soft(x - 0.038, x + 0.038, y + 0.02, y + (0.11 if rng.randf() < 0.7 else 0.20), _dp * 0.5 - l * 0.48, _dp * 0.5 + l * 0.04, 0.02, c)


func _on_heads(y: float, high: float) -> void:
	var n := int(_w / 0.26)
	for q in n:
		var x := _w * (q + 0.5) / n
		var h := minf(high * 0.94, 0.33)
		var skin := Color(0.90, 0.88, 0.84, K.PLASTIC / 255.0) if rng.randf() < 0.7 else PEACH
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)), Vector3(x, y, _dp * 0.5)), func():
			turned(0, 0, [Vector2(0.075, 0.0), Vector2(0.045, h * 0.16), Vector2(0.045, h * 0.34)], 9, skin)
			_so_ball(Vector3(0, h * 0.66, 0.0), h * 0.26, skin, 10, 1.25, 1.1)
			_so_eyes(0, h * 0.70, h * 0.27, 0.034, 0.010)
			_so_roll(Vector3(0, h * 0.66, h * 0.26), Vector3(0, h * 0.57, h * 0.33), 0.012, skin, 5, 0.014)
			box(-0.024, 0.024, h * 0.475, h * 0.50, h * 0.235, h * 0.262, REDDISH, FRONT)
			if rng.randf() < 0.6:
				var hair := _tone(St.pick(rng, [Color(0.86, 0.70, 0.30), Color(0.16, 0.12, 0.10), Color(0.66, 0.24, 0.12), Color(0.92, 0.44, 0.66), Color(0.34, 0.64, 0.42)]), K.PEBBLED)
				_so_ball(Vector3(0, h * 0.78, -0.02), h * 0.30, hair, 9, 0.95)
				for e: float in [-1.0, 1.0]:
					soft(e * 0.075 - 0.025, e * 0.075 + 0.025, h * 0.36, h * 0.80, -0.06, 0.03, 0.02, hair))


## None of them agrees with another.
func _on_clocks(y: float, high: float) -> void:
	var x := 0.06
	while x < _w - 0.16:
		var r := minf(high * 0.42, rng.randf_range(0.07, 0.13))
		if x + r * 2.0 > _w - 0.04:
			break
		var c := _tone(St.pick(rng, BRIGHT + [Color(0.44, 0.28, 0.16), Color(0.86, 0.66, 0.26), Color(0.20, 0.20, 0.22)]), K.ENAMEL)
		var m := x + r
		if rng.randf() < 0.5:
			_so_roll(Vector3(m, y + r, _dp * 0.42), Vector3(m, y + r, _dp * 0.42 + 0.07), r, c, 13)
		else:
			soft(x, x + r * 2.0, y, y + r * 2.0, _dp * 0.42, _dp * 0.42 + 0.07, 0.015, c)
		detail(true)
		_disc(m, y + r, r * 0.84, _dp * 0.42 + 0.073, PAPER, 13)
		for l: float in [0.45, 0.70]:
			var a := rng.randf() * TAU
			rod(Vector3(m, y + r, _dp * 0.42 + 0.077), Vector3(m + cos(a) * r * l, y + r + sin(a) * r * l, _dp * 0.42 + 0.077), 0.005, SO_INK, 4)
		detail(false)
		x += r * 2.0 + 0.03


# ------------------------------------------------------------------ borrowed from the state

func _so_cones() -> void:
	var n := maxi(1, int(_w / 0.36))
	for q in n:
		var x := _w * (q + 0.5) / n
		var y := 0.0
		for k in rng.randi_range(1, 7):
			box(x - 0.16, x + 0.16, y, y + 0.025, _dp * 0.5 - 0.16, _dp * 0.5 + 0.16, Color(0.13, 0.13, 0.13, K.PLASTIC / 255.0), ALL)
			turned(x, _dp * 0.5, [Vector2(0.125, y + 0.025), Vector2(0.075, y + 0.28), Vector2(0.060, y + 0.36), Vector2(0.025, y + 0.56), Vector2(0.0, y + 0.56)], 10, Color(0.94, 0.38, 0.08, K.PLASTIC / 255.0))
			turned(x, _dp * 0.5, [Vector2(0.078, y + 0.285), Vector2(0.061, y + 0.375)], 10, WHITE)
			y += 0.085
			if y > _h - 0.56:
				break


func _so_roadsigns() -> void:
	var n := maxi(3, int(_w / 0.34))
	for q in n:
		var x := lerpf(0.36, _w - 0.36, q / maxf(n - 1.0, 1.0))
		var z := 0.10 + 0.06 * (q % 3)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.12) * Basis(Vector3.BACK, rng.randf_range(-0.16, 0.16)), Vector3(x, 0.0, z + 0.10)), func():
			var kind := rng.randi() % 5
			var y := rng.randf_range(0.36, _h - 0.42)
			match kind:
				0:
					var pts := PackedVector2Array()
					for k in 8:
						var a := TAU * (k + 0.5) / 8.0
						pts.append(Vector2(cos(a) * 0.34, y + sin(a) * 0.34))
					_flat_shape(pts, 0.0, REDDISH)
					_word("STOP", 0, y - 0.07, 0.15, 0.003, WHITE, 0.52)
				1:
					_flat_shape(PackedVector2Array([Vector2(0, y - 0.36), Vector2(0.36, y), Vector2(0, y + 0.36), Vector2(-0.36, y)]), 0.0, YELLOW)
					_so_lines([["DEER", "MAYBE"], ["BUMP"], ["DIP"], ["GEESE"]][rng.randi() % 4], 0, y + 0.10, 0.13, 0.003, SO_INK, 0.42)
				2:
					soft(-0.26, 0.26, y - 0.33, y + 0.33, -0.006, 0.0, 0.003, WHITE)
					_so_lines(["SPEED", "LIMIT", str([3, 25, 70, 0, 88][rng.randi() % 5])], 0, y + 0.29, 0.19, 0.003, SO_INK, 0.42)
				3:
					soft(-0.36, 0.36, y - 0.13, y + 0.13, -0.006, 0.0, 0.003, _tone(Color(0.06, 0.36, 0.22), K.ENAMEL))
					_word(["HELL 4", "OHIO", "CLIMAX 12", "PARADISE", "EXIT"][rng.randi() % 5], 0, y - 0.05, 0.10, 0.003, WHITE, 0.62)
				4:
					soft(-0.30, 0.30, y - 0.30, y + 0.30, -0.006, 0.0, 0.003, Color(0.94, 0.44, 0.08, K.ENAMEL / 255.0))
					_so_lines([["ROAD", "WORK", "FOREVER"], ["DETOUR"], ["EXPECT", "DELAYS"]][rng.randi() % 3], 0, y + 0.24, 0.16, 0.003, SO_INK, 0.50)
			rod(Vector3(0, 0, -0.03), Vector3(0, minf(y + 0.30, _h), -0.03), 0.020, SO_TIN, 5))


func _so_light() -> void:
	var m := _w * 0.5
	turned(m, _dp * 0.5, [Vector2(m * 0.9, 0.0), Vector2(m * 0.8, 0.05), Vector2(0.03, 0.06), Vector2(0.03, _h * 0.45)], 10, DARK_STEEL)
	soft(m - 0.17, m + 0.17, _h * 0.44, _h, _dp * 0.5 - 0.12, _dp * 0.5 + 0.10, 0.02, YELLOW)
	var on := rng.randi() % 3
	for q in 3:
		var y := _h * 0.44 + (_h * 0.56) * (0.20 + q * 0.30)
		var c := [Color(0.24, 0.80, 0.42), Color(1.0, 0.76, 0.20), Color(0.96, 0.18, 0.12)][q] as Color
		_disc(m, y, 0.105, _dp * 0.5 + 0.103, Color(c, K.AM_LAMP / 255.0) if q == on else _tone(c.darkened(0.68), K.ENAMEL), 14)
		for k in 7:
			var a := PI * k / 6.0
			var b := PI * (k + 1) / 6.0
			if k < 6:
				quad(Vector3(m + cos(a) * 0.12, y + sin(a) * 0.12, _dp * 0.5 + 0.10), Vector3(m + cos(b) * 0.12, y + sin(b) * 0.12, _dp * 0.5 + 0.10), Vector3(m + cos(b) * 0.12, y + sin(b) * 0.12, _dp * 0.5 + 0.22), Vector3(m + cos(a) * 0.12, y + sin(a) * 0.12, _dp * 0.5 + 0.22), Vector3(cos(a), sin(a), 0), YELLOW, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


func _so_shopcart() -> void:
	var c := STEEL
	for x: float in [0.06, _w - 0.06]:
		for z: float in [0.14, _dp - 0.10]:
			_so_roll(Vector3(x - 0.015, 0.05, z), Vector3(x + 0.015, 0.05, z), 0.05, SO_INK, 8)
		bar([Vector3(x, 0.09, _dp - 0.10), Vector3(x, 0.24, 0.10), Vector3(x, _h - 0.02, 0.0)], 0.013, c, 5)
	for q in 4:
		var y := 0.46 + q * (_h - 0.54) / 3.0
		var i := 0.05 * (1.0 - q / 3.0)
		bar([Vector3(i, y, 0.05), Vector3(i, y, _dp - 0.04 - i * 2.0), Vector3(_w - i, y, _dp - 0.04 - i * 2.0), Vector3(_w - i, y, 0.05), Vector3(i, y, 0.05)], 0.006, c, 4)
	for q in 9:
		var z := 0.05 + (_dp - 0.13) * q / 8.0
		for x: float in [0.0, _w]:
			rod(Vector3(x + (0.05 if x == 0.0 else -0.05), 0.46, z), Vector3(x, _h - 0.08, z), 0.004, c, 4)
	for q in 5:
		var x := 0.05 + (_w - 0.10) * q / 4.0
		rod(Vector3(x, 0.46, 0.05), Vector3(x, 0.46, _dp - 0.14), 0.004, c, 4)
		rod(Vector3(x, 0.46, _dp - 0.14), Vector3(x, _h - 0.08, _dp - 0.04), 0.004, c, 4)
	rod(Vector3(0.0, _h, 0.0), Vector3(_w, _h, 0.0), 0.018, _tone(St.pick(rng, [Color(0.76, 0.10, 0.10), Color(0.14, 0.32, 0.66), Color(0.16, 0.50, 0.26)]), K.PLASTIC), 7)


# ------------------------------------------------------------------ fun, once

func _so_windmill() -> void:
	var m := _w * 0.5
	var z := _dp * 0.42
	turned(m, z, [Vector2(m * 0.72, 0.0), Vector2(m * 0.44, _h * 0.62), Vector2(m * 0.50, _h * 0.63), Vector2(m * 0.32, _h * 0.74), Vector2(0.0, _h * 0.80)], 8, _tone(Color(0.88, 0.86, 0.80), K.PAINT))
	turned(m, z, [Vector2(m * 0.52, _h * 0.62), Vector2(m * 0.34, _h * 0.745), Vector2(0.0, _h * 0.81)], 8, _tone(Color(0.62, 0.16, 0.14), K.PAINT))
	box(m - 0.09, m + 0.09, 0, 0.17, z + m * 0.40, z + m * 0.70, SO_INK, FRONT | TOP | SIDES)
	var c := Vector3(m, _h * 0.60, z + m * 0.58)
	rod(Vector3(m, _h * 0.60, z), c, 0.03, SO_INK, 6)
	var from := rng.randf() * PI * 0.5
	for q in 4:
		inside(Transform3D(Basis(Vector3.BACK, from + TAU * q / 4.0), c), func():
			box(-0.012, 0.012, 0.0, _h * 0.38, -0.01, 0.01, SO_WOOD, ALL)
			box(0.012, 0.13, _h * 0.08, _h * 0.38, -0.004, 0.004, [REDDISH, WHITE][q % 2], ALL))
	box(0.0, _w, 0.0, 0.02, z + m * 0.70, _dp, Color(0.16, 0.48, 0.24, K.VELVET / 255.0), ALL)
	turned(m, _dp - 0.14, [Vector2(0.055, 0.021), Vector2(0.0, 0.0212)], 10, SO_INK)
	_so_ball(Vector3(m + 0.12, 0.045, _dp - 0.30), 0.022, WHITE, 7)


func _so_floor() -> void:
	var n := maxi(3, roundi(_w / 0.40))
	var k := maxi(3, roundi(_dp / 0.40))
	box(0, _w, 0, 0.05, 0, _dp, BLACK, SIDES)
	for q in n:
		for r in k:
			var c := _tone([Color(0.86, 0.62, 0.10), Color(0.80, 0.12, 0.12), Color(0.10, 0.62, 0.24), Color(0.12, 0.28, 0.82), Color(0.66, 0.14, 0.62)][(q * 2 + r * 3 + rng.randi() % 2) % 5], K.ENAMEL)
			box(_w * q / n + 0.012, _w * (q + 1) / n - 0.012, 0.05, 0.056, _dp * r / k + 0.012, _dp * (r + 1) / k - 0.012, c.darkened(0.0 if (q + r) % 2 == 0 else 0.45), TOP)


func _so_disco() -> void:
	var m := _w * 0.5
	turned(m, m, [Vector2(m * 0.8, 0.0), Vector2(m * 0.7, 0.04), Vector2(0.018, 0.05), Vector2(0.018, _h - m * 1.6)], 10, SO_INK)
	var r := m * 0.86
	var on := func(a: float, b: float) -> Vector3: return Vector3(cos(a) * cos(b), sin(b), cos(a + PI * 0.5) * -cos(b))
	for q in 9:
		for k in 14:
			var a := TAU * k / 14.0
			var a2 := TAU * (k + 1) / 14.0
			var b := lerpf(-PI * 0.5, PI * 0.5, q / 9.0)
			var b2 := lerpf(-PI * 0.5, PI * 0.5, (q + 1) / 9.0)
			var c := Vector3(m, _h - r, m)
			var col: Color = SO_LAMPS[rng.randi() % 5] if rng.randf() < 0.12 else [SHINY, STEEL, WHITE, DARK_STEEL][rng.randi() % 4]
			quad(c + on.call(a2, b) * r, c + on.call(a, b) * r, c + on.call(a, b2) * r, c + on.call(a2, b2) * r, on.call((a + a2) * 0.5, (b + b2) * 0.5), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


## They still hold air, most of them.
func _so_balloons() -> void:
	for q in 26:
		var r := rng.randf_range(0.11, 0.15)
		var up := q > 15
		var p := Vector3(rng.randf_range(r, _w - r), 0.0, rng.randf_range(r, _dp - r))
		p.y = r + (0.0 if q < 9 else 0.18) if not up else _h - r - rng.randf() * 0.25
		_so_ball(p, r, _tone(St.pick(rng, BRIGHT + [Color(0.94, 0.58, 0.72), Color(0.92, 0.92, 0.94)]), K.ENAMEL), 9, 1.15)
		if up:
			rod(p - Vector3(0, r, 0), Vector3(_w * 0.5, 0.5, _dp * 0.5), 0.002, WHITE, 3)
	soft(_w * 0.5 - 0.06, _w * 0.5 + 0.06, 0.40, 0.52, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, 0.02, GRAVE)


## Voices get in otherwise.
func _so_foil() -> void:
	soft(0, _w, 0.10, 0.42, 0.10, _dp, 0.03, SO_FOIL)
	soft(0.04, _w - 0.04, 0.30, 1.02, 0.04, 0.24, 0.04, SO_FOIL)
	for x: float in [0.0, _w - 0.16]:
		soft(x, x + 0.16, 0.10, 0.62, 0.12, _dp - 0.04, 0.03, SO_FOIL.darkened(0.06))
	var m := _w * 0.5
	turned(m, 0.34, [Vector2(0.19, 1.24), Vector2(0.17, 1.36), Vector2(0.0, 1.44)], 9, SO_FOIL.lightened(0.1))
	rod(Vector3(m, 1.0, 0.16), Vector3(m, 1.26, 0.30), 0.010, SO_TIN, 5)
	for e: float in [-1.0, 1.0]:
		rod(Vector3(m + e * 0.05, 1.42, 0.34), Vector3(m + e * 0.22, _h, 0.30), 0.006, SO_TIN, 4)
		_so_ball(Vector3(m + e * 0.22, _h, 0.30), 0.022, SO_FOIL, 6)
	soft(_w - 0.15, _w - 0.02, 0.62, 0.66, _dp - 0.30, _dp - 0.12, 0.01, SO_INK)


## Something is going to hatch.
func _so_pod() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	turned(m, z, [Vector2(m * 0.98, 0.0), Vector2(m * 0.66, 0.05), Vector2(m * 0.50, 0.12)], 10, ROTTEN.darkened(0.35))
	turned(m, z, [Vector2(m * 0.48, 0.06), Vector2(m * 0.80, _h * 0.30), Vector2(m * 0.74, _h * 0.62), Vector2(m * 0.36, _h * 0.90)], 10, ROTTEN.darkened(0.15))
	for q in 5:
		var a := TAU * q / 5.0 + 0.3
		bar([Vector3(m + cos(a) * m * 0.44, 0.06, z + sin(a) * m * 0.44), Vector3(m + cos(a) * m * 0.82, _h * 0.32, z + sin(a) * m * 0.82), Vector3(m + cos(a) * m * 0.74, _h * 0.64, z + sin(a) * m * 0.74), Vector3(m + cos(a) * m * 0.50, _h, z + sin(a) * m * 0.50)], 0.030, ROTTEN.darkened(0.4), 5)
	turned(m, z, [Vector2(m * 0.34, _h * 0.88), Vector2(0.0, _h * 0.84)], 10, SO_LAMPS[2])


## The second largest in the world. The other one is in Kansas.
func _so_twine() -> void:
	var m := _w * 0.5
	var c := Color(0.76, 0.62, 0.38, K.CANE / 255.0)
	var r := _h * 0.5
	_so_ball(Vector3(m, r, m), r * 0.97, c, 16)
	for q in 9:
		var t := Basis(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), rng.randf() * TAU)
		_so_hoop(Vector3(m, r, m), r * 0.965, 0.022, c.darkened(rng.randf() * 0.22), t.x, t.y, 20)
	bar([Vector3(m + r * 0.7, r * 0.3, m + r * 0.6), Vector3(m + r * 0.85, 0.02, m + r * 0.85), Vector3(m + r * 0.4, 0.02, m + r * 1.0)], 0.018, c, 5)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(m * 0.55, 0.0, _dp - 0.05)), func():
		soft(-0.24, 0.24, 0.0, 0.24, -0.012, 0.0, 0.003, PAPER)
		_so_lines(["2ND LARGEST", "IN THE WORLD"], 0, 0.22, 0.10, 0.002, SO_INK, 0.42))


## Grown-ups need the password.
func _so_fort() -> void:
	var a := _tone(St.pick(rng, SO_CLOTHES), K.PLAID)
	var b := _tone(St.pick(rng, SO_CLOTHES), K.CLOTH)
	var top := _h - 0.12
	for x: float in [0.0, _w - 0.10]:
		soft(x, x + 0.10, 0, top * 0.78, 0.0, _dp * 0.94, 0.03, b)
	quad(Vector3(-0.02, top * 0.74, _dp), Vector3(_w * 0.5, top, _dp), Vector3(_w * 0.5, top, 0), Vector3(-0.02, top * 0.74, 0), Vector3(-0.35, 1, 0).normalized(), a, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1.6), Vector2(0, 1.6))
	quad(Vector3(_w * 0.5, top, _dp), Vector3(_w + 0.02, top * 0.74, _dp), Vector3(_w + 0.02, top * 0.74, 0), Vector3(_w * 0.5, top, 0), Vector3(0.35, 1, 0).normalized(), a, Vector2(1, 0), Vector2(2, 0), Vector2(2, 1.6), Vector2(1, 1.6))
	box(0.05, _w - 0.05, 0, top * 0.80, 0.0, 0.03, b.darkened(0.2), ALL)
	for e: float in [-1.0, 1.0]:
		var x := _w * 0.5 + e * _w * 0.33
		soft(x - _w * 0.15, x + _w * 0.15, 0.0, top * 0.84, _dp - 0.03, _dp, 0.012, a.darkened(0.1))
	soft(0.14, _w - 0.14, 0.0, 0.10, 0.10, _dp - 0.10, 0.04, _tone(St.pick(rng, SO_CLOTHES), K.KNIT))
	_so_roll(Vector3(_w * 0.5, 0.13, _dp * 0.55), Vector3(_w * 0.5 + 0.16, 0.13, _dp * 0.66), 0.02, REDDISH, 7, 0.03)
	soft(_w * 0.5 - 0.30, _w * 0.5 + 0.30, top * 0.84, top * 0.84 + 0.22, _dp, _dp + 0.012, 0.004, SO_CARD)
	_so_lines([["NO", "GROWN UPS"], ["PASSWORD", "IS BUTT"], ["KEVINS NOT", "ALLOWED"], ["CASTLE"]][rng.randi() % 4], _w * 0.5, top * 0.84 + 0.21, 0.10, _dp + 0.014, SO_INK, 0.52)
	rod(Vector3(_w * 0.5, top - 0.02, _dp * 0.5), Vector3(_w * 0.5, _h + 0.10, _dp * 0.5), 0.010, SO_WOOD, 5)
	_flat_shape(PackedVector2Array([Vector2(_w * 0.5, _h - 0.04), Vector2(_w * 0.5 + 0.20, _h + 0.03), Vector2(_w * 0.5, _h + 0.10)]), _dp * 0.5, REDDISH)
	holds("g_candy", rng.randi_range(1, 5))


func _so_beans() -> void:
	var c := WHITE
	for x: float in [0.12, _w - 0.12]:
		for z: float in [_dp * 0.22, _dp * 0.80]:
			turned(x, z, [Vector2(0.05, 0.0), Vector2(0.03, 0.06), Vector2(0.05, 0.14)], 7, REAL_GOLD)
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.32, 0.12), Vector2(_w * 0.42, 0.18), Vector2(_w * 0.48, _h * 0.9), Vector2(_w * 0.5, _h), Vector2(_w * 0.45, _h), Vector2(_w * 0.44, _h * 0.86)], 18, c, 1.0, _dp / _w, 3.0)
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.445, _h * 0.86), Vector2(0.0, _h * 0.90)], 18, Color(0.56, 0.22, 0.09, K.ENAMEL / 255.0), 1.0, _dp / _w, 3.0)
	for q in 46:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.40
		_so_ball(Vector3(_w * (0.5 + cos(a) * r), _h * 0.885, _dp * (0.5 + sin(a) * r)), 0.026, Color(0.66, 0.34, 0.16, K.ENAMEL / 255.0), 6, 0.7, 1.4)
	bar([Vector3(_w * 0.35, _h * 0.88, _dp * 0.6), Vector3(_w * 0.10, _h * 1.35, _dp * 0.8)], 0.012, STEEL, 5)
	soft(_w * 0.62, _w * 0.76, _h * 0.89, _h * 1.0, _dp * 0.34, _dp * 0.40, 0.02, DUCKY)


const DUCKY := Color(0.96, 0.78, 0.12, K.PLASTIC / 255.0)


## Works for free.
func _so_scarecrow() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	var straw := Color(0.84, 0.70, 0.36, K.CANE / 255.0)
	var shirt := _tone(St.pick(rng, SO_CLOTHES), K.PLAID)
	rod(Vector3(m, 0, z), Vector3(m, _h * 0.88, z), 0.028, SO_WOOD, 6)
	turned(m, z, [Vector2(m * 0.46, 0.0), Vector2(m * 0.40, 0.04), Vector2(0.0, 0.05)], 8, SO_WOOD, 1.0, 0.8)
	rod(Vector3(0.02, _h * 0.72, z), Vector3(_w - 0.02, _h * 0.72, z), 0.022, SO_WOOD, 6)
	soft(m - 0.17, m + 0.17, _h * 0.42, _h * 0.77, z - 0.09, z + 0.10, 0.05, shirt)
	for e: float in [-1.0, 1.0]:
		_so_roll(Vector3(m + e * 0.15, _h * 0.72, z), Vector3(m + e * (m - 0.10), _h * 0.715, z), 0.062, shirt, 8, 0.072)
		for q in 4:
			rod(Vector3(m + e * (m - 0.11), _h * 0.715, z), Vector3(m + e * m, _h * (0.69 + q * 0.017), z + (q - 1.5) * 0.02), 0.007, straw, 4)
		_so_roll(Vector3(m + e * 0.09, _h * 0.44, z), Vector3(m + e * 0.12, _h * 0.12, z), 0.075, _tone(Color(0.22, 0.30, 0.46), K.CLOTH), 8, 0.085)
	_so_ball(Vector3(m, _h * 0.86, z), 0.12, Color(0.80, 0.68, 0.48, K.CLOTH / 255.0), 9, 1.1)
	_so_eyes(m, _h * 0.875, z + 0.105, 0.042, 0.018)
	bar([Vector3(m - 0.05, _h * 0.825, z + 0.105), Vector3(m, _h * 0.815, z + 0.115), Vector3(m + 0.05, _h * 0.825, z + 0.105)], 0.006, SO_INK, 4)
	turned(m, z, [Vector2(0.24, _h * 0.915), Vector2(0.23, _h * 0.925), Vector2(0.115, _h * 0.93), Vector2(0.09, _h), Vector2(0.0, _h)], 11, Color(0.62, 0.48, 0.26, K.CANE / 255.0))


# ------------------------------------------------------------------ large things off roofs

func _so_hotdog() -> void:
	var y := _h * 0.40
	var z := _dp * 0.5
	for x: float in [_w * 0.24, _w * 0.76]:
		soft(x - 0.05, x + 0.05, 0, 0.24, z - _dp * 0.30, z + _dp * 0.30, 0.005, SO_WOOD)
	for e: float in [-1.0, 1.0]:
		_so_roll(Vector3(_w * 0.09, y, z + e * _dp * 0.21), Vector3(_w * 0.91, y, z + e * _dp * 0.21), _dp * 0.27, BUN, 12)
		for x: float in [_w * 0.09, _w * 0.91]:
			_so_ball(Vector3(x, y, z + e * _dp * 0.21), _dp * 0.27, BUN, 10)
	_so_roll(Vector3(_w * 0.07, y + _dp * 0.26, z), Vector3(_w * 0.93, y + _dp * 0.26, z), _dp * 0.21, _tone(Color(0.66, 0.24, 0.14), K.PLASTIC), 12)
	for x: float in [_w * 0.07, _w * 0.93]:
		_so_ball(Vector3(x, y + _dp * 0.26, z), _dp * 0.21, _tone(Color(0.66, 0.24, 0.14), K.PLASTIC), 10)
	var pts := []
	for q in 15:
		pts.append(Vector3(_w * (0.08 + q * 0.06), y + _dp * 0.475, z + (0.07 if q % 2 == 0 else -0.07)))
	bar(pts, 0.032, YELLOW, 6)


func _so_potato() -> void:
	var m := _w * 0.5
	var c := _tone(Color(0.68, 0.50, 0.30), K.PEBBLED)
	soft(m - 0.40, m + 0.40, 0, 0.16, _dp * 0.5 - 0.34, _dp * 0.5 + 0.34, 0.01, OAKEN)
	var k := (_h - 0.14) * 0.5
	inside(Transform3D(Basis(Vector3.BACK, 0.10), Vector3(m, 0.14 + k, _dp * 0.5)), func():
		_so_ball(Vector3.ZERO, m * 0.86, c, 13, k * 0.98 / (m * 0.86), _dp * 0.46 / (m * 0.86))
		_so_ball(Vector3(m * 0.16, k * 0.20, 0.02), m * 0.72, c, 11, k * 0.74 / (m * 0.72), _dp * 0.46 / (m * 0.72))
		_so_eyes(0.03, k * 0.30, _dp * 0.44, 0.13, 0.045)
		for q in 9:
			var a := rng.randf() * TAU
			_so_ball(Vector3(cos(a) * m * 0.66, sin(a) * k * 0.66, _dp * 0.28), 0.022, c.darkened(0.35), 6)
		bar([Vector3(-0.12, -k * 0.02, _dp * 0.455), Vector3(0.0, -k * 0.09, _dp * 0.47), Vector3(0.16, -k * 0.0, _dp * 0.455)], 0.016, SO_INK, 5))
	_word(["MR. PRESIDENT", "SPUD", "OUR LEADER", "GREG"][rng.randi() % 4], m, 0.045, 0.075, _dp * 0.5 + 0.344, SO_INK, 0.70)


func _so_wedge() -> void:
	var c := _tone(Color(0.95, 0.76, 0.24), K.PLASTIC)
	var h := _h - 0.02
	var a := Vector2(0.02, _dp)
	var b := Vector2(_w - 0.02, _dp)
	var d := Vector2(_w * 0.5, 0.02)
	var i := Vector3(0, 0, 1)
	quad(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y), i, c, Vector2(0, 0), Vector2(_w, 0), Vector2(_w, h), Vector2(0, h))
	quad(Vector3(b.x, 0, b.y), Vector3(d.x, 0, d.y), Vector3(d.x, h, d.y), Vector3(b.x, h, b.y), Vector3(0.9, 0, -0.45).normalized(), c, Vector2(0, 0), Vector2(_dp, 0), Vector2(_dp, h), Vector2(0, h))
	quad(Vector3(d.x, 0, d.y), Vector3(a.x, 0, a.y), Vector3(a.x, h, a.y), Vector3(d.x, h, d.y), Vector3(-0.9, 0, -0.45).normalized(), c, Vector2(0, 0), Vector2(_dp, 0), Vector2(_dp, h), Vector2(0, h))
	quad(Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(d.x + 0.01, h, d.y), Vector3(d.x - 0.01, h, d.y), Vector3.UP, c.lightened(0.1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	for q in 9:
		_disc(rng.randf_range(0.16, _w - 0.16), rng.randf_range(0.14, h - 0.14), rng.randf_range(0.04, 0.11), _dp + 0.003, c.darkened(0.42), 12)
	# Somebody small lives in it.
	_disc(_w * 0.5, 0.11, 0.10, _dp + 0.004, SO_INK, 12)
	_so_ball(Vector3(_w * 0.5 + 0.22, 0.05, _dp + 0.06), 0.05, GRAVE, 8, 0.8, 1.3)
	for e: float in [-1.0, 1.0]:
		_so_ball(Vector3(_w * 0.5 + 0.22 + e * 0.03, 0.095, _dp + 0.10), 0.018, SO_PINK, 6)


## Nothing on it, and that is the point.
func _so_plinth() -> void:
	soft(0, _w, 0, 0.10, 0, _dp, 0.008, HO_STONE)
	soft(0.06, _w - 0.06, 0.10, _h - 0.08, 0.06, _dp - 0.06, 0.008, HO_STONE)
	soft(0.02, _w - 0.02, _h - 0.08, _h, 0.02, _dp - 0.02, 0.008, HO_STONE)
	detail(true)
	soft(0.09, _w - 0.09, _h * 0.48, _h * 0.76, _dp - 0.06, _dp - 0.052, 0.003, BRASS)
	var lines: Array = [["INVISIBLE", "CAT"], ["STOLEN"], ["THE LAST", "HONEST MAN"], ["AIR, 1974"], ["YOUR AD", "HERE"], ["GHOST", "(SHY)"], ["VERY SMALL", "HORSE"], ["GONE FOR", "LUNCH"], ["SILENCE", "NO. 4"]][rng.randi() % 9]
	_so_lines(lines, _w * 0.5, _h * 0.75, _h * 0.26 / lines.size(), _dp - 0.050, SO_INK, _w - 0.24)
	detail(false)
	if rng.randf() < 0.35:
		turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.36, _h), Vector2(_w * 0.36, _h + 0.02), Vector2(0.0, _h + 0.02)], 12, _tone(Color(0.46, 0.06, 0.14), K.VELVET))
