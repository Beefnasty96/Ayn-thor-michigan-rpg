class_name McFatMaker
extends OfficeMaker
## Builds the designs of FurnitureMcFatface, and the parts McFatExterior is made of. Knows everything
## OfficeMaker does.

const STEEL := Color(0.68, 0.69, 0.70, K.BRUSHED / 255.0)
const DARK_STEEL := Color(0.30, 0.31, 0.32, K.BRUSHED / 255.0)
const WHITE := Color(0.90, 0.90, 0.88, K.ENAMEL / 255.0)
const RED := Color(0.72, 0.08, 0.08, K.ENAMEL / 255.0)
const YELLOW := Color(0.95, 0.70, 0.12, K.ENAMEL / 255.0)
const GLASS := Color(0.62, 0.74, 0.77, K.ENAMEL / 255.0)
const SKIN := Color(0.97, 0.76, 0.20, K.PLASTIC / 255.0)
const FLESH := Color(0.90, 0.52, 0.32, K.PLASTIC / 255.0)
const BUN := Color(0.82, 0.52, 0.24, K.PLASTIC / 255.0)
const TOYS := [Color(0.85, 0.16, 0.14), Color(0.16, 0.42, 0.80), Color(0.95, 0.74, 0.14), Color(0.22, 0.62, 0.30), Color(0.60, 0.28, 0.66), Color(0.94, 0.48, 0.14)]

## Colours of a restaurant, per McFatface style. main and second: counters and panels; seat, seat2:
## chairs and booths; table: tops; wood: panels and frames; metal: legs.
const THEMES := [
	{"main": Color(0.70, 0.10, 0.08, K.PLASTIC / 255.0), "second": Color(0.93, 0.68, 0.14, K.PLASTIC / 255.0), "seat": Color(0.70, 0.12, 0.10, K.LEATHER / 255.0),
		"seat2": Color(0.88, 0.50, 0.14, K.PEBBLED / 255.0), "table": Color(0.74, 0.55, 0.34, K.OAK / 255.0), "wood": Color(0.46, 0.27, 0.16, K.OAK / 255.0), "metal": Color(0.30, 0.20, 0.15, K.STEEL / 255.0)},
	{"main": Color(0.26, 0.26, 0.27, K.PLASTIC / 255.0), "second": Color(0.95, 0.72, 0.12, K.PLASTIC / 255.0), "seat": Color(0.34, 0.35, 0.36, K.LEATHER / 255.0),
		"seat2": Color(0.93, 0.70, 0.14, K.PEBBLED / 255.0), "table": Color(0.78, 0.68, 0.52, K.OAK / 255.0), "wood": Color(0.62, 0.46, 0.31, K.WALNUT / 255.0), "metal": Color(0.13, 0.13, 0.14, K.STEEL / 255.0)},
	{"main": Color(0.76, 0.08, 0.08, K.ENAMEL / 255.0), "second": Color(0.92, 0.92, 0.90, K.ENAMEL / 255.0), "seat": Color(0.74, 0.08, 0.09, K.TUFTED / 255.0),
		"seat2": Color(0.80, 0.12, 0.10, K.PEBBLED / 255.0), "table": Color(0.90, 0.89, 0.86, K.FORMICA / 255.0), "wood": Color(0.90, 0.90, 0.88, K.ENAMEL / 255.0), "metal": Color(0.78, 0.79, 0.80, K.ENAMEL / 255.0)},
	{"main": Color(0.42, 0.14, 0.12, K.PLASTIC / 255.0), "second": Color(0.80, 0.56, 0.20, K.PLASTIC / 255.0), "seat": Color(0.24, 0.32, 0.22, K.LEATHER / 255.0),
		"seat2": Color(0.58, 0.32, 0.18, K.PEBBLED / 255.0), "table": Color(0.48, 0.32, 0.21, K.WALNUT / 255.0), "wood": Color(0.38, 0.24, 0.16, K.WALNUT / 255.0), "metal": Color(0.14, 0.13, 0.13, K.STEEL / 255.0)},
]


## A colour of the restaurant's theme.
func _t(key: String) -> Color:
	return THEMES[int(_l.get("theme", 0)) % THEMES.size()][key]


static func _tone(c: Color, skin: int) -> Color:
	return Color(c, skin / 255.0)


# ------------------------------------------------------------------ signs, food, the mascot

## The name, five times as wide as high.
func name_sign(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var m := (x0 + x1) * 0.5
	print_front(x0, m, y0, y1, z, print_of(K.MF_NAME_A))
	print_front(m, x1, y0, y1, z, print_of(K.MF_NAME_B))


func _cup(x: float, y: float, z: float, h := 0.15, c := RED) -> void:
	thing("soda_cup")
	turned(x, z, [Vector2(h * 0.20, y), Vector2(h * 0.28, y + h * 0.94)], 8, c)
	turned(x, z, [Vector2(h * 0.30, y + h * 0.93), Vector2(h * 0.30, y + h * 0.98), Vector2(0.0, y + h)], 8, WHITE)
	rod(Vector3(x, y + h, z), Vector3(x + h * 0.12, y + h * 1.4, z), h * 0.022, RED, 4)
	done()


func _fries(x: float, y: float, z: float) -> void:
	thing("fries")
	box(x - 0.035, x + 0.035, y, y + 0.075, z - 0.016, z + 0.016, RED)
	for k in 5:
		var a := x - 0.026 + k * 0.013
		var h := 0.10 + 0.035 * absf(sin(k * 2.3 + x * 40.0))
		box(a - 0.005, a + 0.005, y + 0.07, y + h, z - 0.006 + 0.006 * (k % 2), z + 0.004 + 0.006 * (k % 2), Color(0.95, 0.76, 0.26, K.PLASTIC / 255.0), SIDES | TOP)
	done()


func _burger(x: float, y: float, z: float, r := 0.05) -> void:
	thing("burger")
	turned(x, z, [Vector2(r * 0.9, y), Vector2(r, y + r * 0.35), Vector2(0.0, y + r * 0.36)], 9, BUN)
	turned(x, z, [Vector2(r * 1.10, y + r * 0.36), Vector2(r * 1.10, y + r * 0.62)], 9, Color(0.30, 0.17, 0.11, K.PLASTIC / 255.0))
	turned(x, z, [Vector2(r * 1.18, y + r * 0.60), Vector2(r * 1.14, y + r * 0.70), Vector2(0.0, y + r * 0.72)], 9, Color(0.36, 0.60, 0.20, K.PLASTIC / 255.0))
	turned(x, z, [Vector2(r * 1.02, y + r * 0.70), Vector2(r * 0.94, y + r * 1.05), Vector2(r * 0.55, y + r * 1.32), Vector2(0.0, y + r * 1.40)], 9, BUN.lightened(0.05))
	done()


func _meal_box(x: float, y: float, z: float, c: Color) -> void:
	thing("meal_box")
	soft(x - 0.06, x + 0.06, y, y + 0.07, z - 0.055, z + 0.055, 0.012, c)
	done()


## A tray with somebody's lunch, its middle at x, z.
func _tray(x: float, y: float, z: float, turn: float) -> void:
	inside(Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z)), func():
		thing("lunch_tray")
		soft(-0.20, 0.20, 0.0, 0.018, -0.145, 0.145, 0.008, Color(0.34, 0.20, 0.14, K.PLASTIC / 255.0))
		print_top(-0.17, 0.17, -0.12, 0.12, 0.0195, print_of(K.MF_TRAY))
		detail(true)
		var y1 := 0.02
		if rng.randf() < 0.75:
			_cup(-0.13, y1, -0.07, rng.randf_range(0.12, 0.18), RED if rng.randf() < 0.7 else Color(0.92, 0.62, 0.72, K.PLASTIC / 255.0))
		if rng.randf() < 0.7:
			_fries(rng.randf_range(-0.03, 0.05), y1, -0.07)
		if rng.randf() < 0.6:
			_burger(0.03, y1, 0.05)
		elif rng.randf() < 0.7:
			_meal_box(0.06, y1, 0.04, St.pick(rng, [Color(0.86, 0.72, 0.42, K.CARDBOARD / 255.0), Color(0.36, 0.58, 0.82, K.PLASTIC / 255.0), YELLOW]))
		detail(false)
		done())


## The fat man himself, standing with his feet at (x, z) or sitting on a bench. h: how tall he stands.
func mascot(x: float, z: float, h: float, sitting := false) -> void:
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (h / 1.78)), Vector3(x, 0.0, z)), func():
		var up := -0.33 if sitting else 0.0
		var blue := Color(0.16, 0.24, 0.52, K.PLASTIC / 255.0)
		var shoe := Color(0.10, 0.10, 0.10, K.PLASTIC / 255.0)
		for sx: float in [-1.0, 1.0]:
			if sitting:
				rod(Vector3(sx * 0.15, 0.50, 0.05), Vector3(sx * 0.17, 0.48, 0.40), 0.105, blue, 10)
				rod(Vector3(sx * 0.17, 0.48, 0.40), Vector3(sx * 0.17, 0.10, 0.44), 0.085, blue, 10)
				soft(sx * 0.17 - 0.09, sx * 0.17 + 0.09, 0.0, 0.11, 0.36, 0.66, 0.045, shoe)
			else:
				turned(sx * 0.15, 0.0, [Vector2(0.10, 0.05), Vector2(0.115, 0.35), Vector2(0.13, 0.55)], 10, blue)
				soft(sx * 0.15 - 0.09, sx * 0.15 + 0.09, 0.0, 0.11, -0.10, 0.22, 0.045, shoe)
			# Arms: one up in the air.
			var hand := Vector3(sx * 0.50, 1.36 + up, 0.12) if sx > 0.0 and not sitting else Vector3(sx * 0.46, 0.72 + up, 0.16)
			var elbow := Vector3(sx * 0.50, 0.98 + up, 0.05)
			bar([Vector3(sx * 0.28, 1.06 + up, 0.0), elbow], 0.075, RED, 9)
			bar([elbow, hand], 0.055, SKIN, 8)
			_ball(hand, 0.075, SKIN)
		# A belly like a barrel in a red shirt, a yellow belt.
		turned(0.0, 0.0, [Vector2(0.20, 0.46 + up), Vector2(0.34, 0.58 + up), Vector2(0.395, 0.74 + up), Vector2(0.36, 0.94 + up), Vector2(0.24, 1.10 + up), Vector2(0.0, 1.15 + up)], 18, RED, 1.0, 0.86)
		turned(0.0, 0.0, [Vector2(0.342, 0.575 + up), Vector2(0.366, 0.61 + up), Vector2(0.376, 0.64 + up)], 18, YELLOW, 1.02, 0.88)
		# Three chins, cheeks, a bun of a nose.
		turned(0.0, 0.03, [Vector2(0.12, 1.04 + up), Vector2(0.235, 1.09 + up), Vector2(0.17, 1.14 + up)], 16, SKIN)
		turned(0.0, 0.03, [Vector2(0.14, 1.11 + up), Vector2(0.255, 1.17 + up), Vector2(0.20, 1.23 + up)], 16, SKIN)
		turned(0.0, 0.0, [Vector2(0.16, 1.17 + up), Vector2(0.255, 1.26 + up), Vector2(0.262, 1.38 + up), Vector2(0.225, 1.52 + up), Vector2(0.13, 1.61 + up), Vector2(0.0, 1.64 + up)], 18, SKIN)
		for sx: float in [-1.0, 1.0]:
			_ball(Vector3(sx * 0.145, 1.315 + up, 0.175), 0.075, FLESH)
			_ball(Vector3(sx * 0.085, 1.44 + up, 0.205), 0.042, WHITE)
			_ball(Vector3(sx * 0.082, 1.44 + up, 0.238), 0.022, shoe)
			_ball(Vector3(sx * 0.255, 1.38 + up, 0.0), 0.05, SKIN)
			box(sx * 0.085 - 0.045, sx * 0.085 + 0.045, 1.495 + up, 1.512 + up, 0.20, 0.232, Color(0.30, 0.17, 0.10, K.PLASTIC / 255.0))
		_ball(Vector3(0.0, 1.375 + up, 0.27), 0.045, FLESH)
		soft(-0.085, 0.085, 1.25 + up, 1.29 + up, 0.18, 0.272, 0.018, Color(0.45, 0.08, 0.08, K.PLASTIC / 255.0))
		# A paper hat.
		turned(0.0, 0.0, [Vector2(0.17, 1.565 + up), Vector2(0.185, 1.70 + up), Vector2(0.14, 1.78 + up), Vector2(0.0, 1.76 + up)], 14, WHITE, 1.0, 0.8)
		turned(0.0, 0.0, [Vector2(0.176, 1.575 + up), Vector2(0.182, 1.62 + up)], 14, RED, 1.02, 0.83))


func _ball(p: Vector3, r: float, c: Color) -> void:
	turned(p.x, p.z, [Vector2(0.0, p.y - r), Vector2(r * 0.7, p.y - r * 0.7), Vector2(r, p.y), Vector2(r * 0.7, p.y + r * 0.7), Vector2(0.0, p.y + r)], 9, c)


## A cabinet of steel: a box with doors (or drawers), on short legs or a plinth.
func _cabinet(x0: float, x1: float, y1: float, z1: float, c: Color, doors: int, drawers := 0) -> void:
	box(x0, x1, 0.10, y1, 0.0, z1 - 0.02, c, ALL & ~TOP)
	box(x0 + 0.03, x1 - 0.03, 0.0, 0.10, 0.03, z1 - 0.07, BLACK, SIDES)
	var top := y1 - 0.03
	if drawers > 0:
		var n := maxi(1, roundi((x1 - x0) / 0.6))
		for q in n:
			for r in drawers:
				var a := lerpf(x0, x1, float(q) / n) + 0.008
				var b := lerpf(x0, x1, float(q + 1) / n) - 0.008
				var lo := lerpf(0.12, top, float(r) / drawers) + 0.005
				var hi := lerpf(0.12, top, float(r + 1) / drawers) - 0.005
				soft(a, b, lo, hi, z1 - 0.02, z1, 0.006, c)
				detail(true)
				box(a + 0.08, b - 0.08, hi - 0.05, hi - 0.025, z1, z1 + 0.018, DARK_STEEL)
				detail(false)
		return
	for q in doors:
		var a := lerpf(x0, x1, float(q) / doors) + 0.008
		var b := lerpf(x0, x1, float(q + 1) / doors) - 0.008
		soft(a, b, 0.12, top, z1 - 0.02, z1, 0.006, c)
		detail(true)
		var hx := b - 0.05 if q % 2 == 0 else a + 0.05
		rod(Vector3(hx, top - 0.26, z1 + 0.02), Vector3(hx, top - 0.08, z1 + 0.02), 0.008, DARK_STEEL, 5)
		detail(false)


# ------------------------------------------------------------------ the counter

func _mf_counter() -> void:
	var z1 := _dp - 0.05
	box(0, _w, 0.10, _h - 0.04, 0, z1, _t("main"), ALL & ~TOP)
	box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES)
	box(0, _w, 0.62, 0.72, z1, z1 + 0.006, _t("second"), FRONT | TOP | BOTTOM)
	if int(_l.get("theme", 0)) % 4 in [1, 3]:
		front(0.0, _w, 0.12, 0.62, z1 + 0.003, _t("wood"), true)
	soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, _t("table") if int(_l.get("theme", 0)) % 4 != 1 else WHITE)
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.5), AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
		_container(parts[1], 1.0 - float(_opt("share", 0.5)), AABB(Vector3(0.06, _h, 0.06), Vector3(_w - 0.12, 0.40, _dp - 0.12)))
	var x := _w * 0.5
	if _opt("till", false):
		# The till faces the crew; customers see its back and the card reader.
		soft(x - 0.17, x + 0.17, _h, _h + 0.07, 0.12, 0.44, 0.012, BLACK)
		inside(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.35), Vector3(x, _h + 0.07, 0.24)), func():
			soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, BLACK)
			print_front(-0.155, 0.155, 0.015, 0.255, 0.002, print_of(K.MF_TILL)))
		detail(true)
		box(x - 0.045, x + 0.045, _h + 0.10, _h + 0.20, 0.36, 0.38, SCREEN)
		soft(x + 0.24, x + 0.33, _h, _h + 0.05, 0.40, 0.54, 0.010, DARK_STEEL)
		detail(false)
	elif _d.has("order"):
		for k in rng.randi_range(0, 2):
			_tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.randf_range(-0.2, 0.2))
		detail(true)
		if rng.randf() < 0.6:
			box(x - 0.09, x + 0.09, _h, _h + 0.26, 0.10, 0.18, Color(0.84, 0.74, 0.56, K.CARDBOARD / 255.0))
		box(_w - 0.18, _w - 0.05, _h, _h + 0.12, _dp - 0.22, _dp - 0.10, WHITE)
		detail(false)
	else:
		_case_on_top(0.06, _w - 0.06, _h, _h + 0.38, 0.08, _dp - 0.10, "pies" if _d.has("pies") else "toys")


## A glass case with two shelves of something in it.
func _case_on_top(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, what: String) -> void:
	box(x0, x1, y0, y0 + 0.03, z0, z1, _t("main"))
	box(x0, x1, y1 - 0.02, y1, z0, z1, _t("main"))
	box(x0, x1, y0, y1, z0, z0 + 0.012, _t("wood"))
	for p: Vector2 in [Vector2(x0, z1), Vector2(x1, z1), Vector2(x0, z0), Vector2(x1, z0)]:
		rod(Vector3(p.x, y0, p.y), Vector3(p.x, y1, p.y), 0.008, STEEL, 4)
	var levels := maxi(1, int((y1 - y0) / 0.24))
	detail(true)
	for q in levels:
		var y := y0 + 0.03 + (y1 - y0 - 0.05) * q / levels
		if q > 0:
			box(x0, x1, y - 0.008, y, z0, z1 - 0.01, GLASS)
		var x := x0 + 0.08
		while x < x1 - 0.06:
			if what == "pies":
				thing("pie")
				soft(x - 0.045, x + 0.045, y, y + 0.035, z0 + 0.06, z1 - 0.06, 0.012, Color(0.80, 0.52, 0.24, K.PLASTIC / 255.0))
				done()
				x += 0.12
			else:
				_toy(x, y, (z0 + z1) * 0.5)
				x += 0.14
	detail(false)


## A little plastic toy.
func _toy(x: float, y: float, z: float) -> void:
	thing("toy")
	var c := _tone(St.pick(rng, TOYS), K.PLASTIC)
	match rng.randi() % 4:
		0:
			turned(x, z, [Vector2(0.03, y), Vector2(0.04, y + 0.03), Vector2(0.02, y + 0.06)], 7, c)
			_ball(Vector3(x, y + 0.085, z), 0.032, SKIN)
		1:
			soft(x - 0.045, x + 0.045, y + 0.015, y + 0.05, z - 0.025, z + 0.025, 0.012, c)
			soft(x - 0.022, x + 0.022, y + 0.045, y + 0.075, z - 0.02, z + 0.02, 0.010, WHITE)
		2:
			_ball(Vector3(x, y + 0.04, z), 0.04, c)
		_:
			_burger(x, y, z, 0.04)
	done()


func _mf_menu() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, BLACK)
	print_front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, print_of(K.MF_MENU_A + int(_l.get("page", rng.randi())) % 4))


func _mf_kiosk() -> void:
	var c := _t("main") if rng.randf() < 0.6 else WHITE
	var x := _w * 0.5
	var z := _dp * 0.5
	soft(0.04, _w - 0.04, 0.0, 0.03, 0.02, _dp - 0.02, 0.012, DARK_STEEL)
	if _opt("slim", false):
		box(x - 0.05, x + 0.05, 0.03, _h - 0.70, z - 0.04, z + 0.04, STEEL, SIDES)
	else:
		soft(0.03, _w - 0.03, 0.03, _h - 0.80, z - 0.10, z + 0.09, 0.02, c)
	soft(0, _w, _h - 0.86, _h, z - 0.05, z + 0.055, 0.02, c)
	print_front(0.03, _w - 0.03, _h - 0.76, _h - 0.04, z + 0.058, print_of(K.MF_KIOSK))
	detail(true)
	soft(x - 0.05, x + 0.05, _h - 0.98, _h - 0.87, z + 0.04, z + 0.10, 0.01, BLACK)
	detail(false)


# ------------------------------------------------------------------ behind the counter

func _mf_shake() -> void:
	_cabinet(0, _w, 0.62, _dp, STEEL, 1)
	soft(0, _w, 0.62, _h, 0, _dp * 0.72, 0.012, STEEL)
	soft(0.02, _w - 0.02, 0.62, 0.67, _dp * 0.5, _dp, 0.012, DARK_STEEL)
	print_front(0.05, _w - 0.05, _h - 0.44, _h - 0.06, _dp * 0.72 + 0.002, print_of(K.MF_POSTER_C))
	detail(true)
	for q in 3:
		var x := _w * (q + 1) / 4.0
		box(x - 0.025, x + 0.025, 0.98, 1.08, _dp * 0.72, _dp * 0.72 + 0.09, BLACK)
		rod(Vector3(x, 0.98, _dp * 0.72 + 0.06), Vector3(x, 0.92, _dp * 0.72 + 0.06), 0.014, STEEL, 6)
	detail(false)


func _mf_coffee() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, _t("main"), 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	for q in 2:
		var x := _w * (0.28 + 0.44 * q)
		soft(x - 0.12, x + 0.12, _h, _h + 0.05, 0.08, 0.42, 0.01, BLACK)
		soft(x - 0.12, x + 0.12, _h + 0.05, _h + 0.48, 0.08, 0.18, 0.01, STEEL)
		soft(x - 0.12, x + 0.12, _h + 0.33, _h + 0.50, 0.08, 0.40, 0.015, BLACK)
		detail(true)
		turned(x, 0.29, [Vector2(0.062, _h + 0.055), Vector2(0.075, _h + 0.13), Vector2(0.045, _h + 0.20), Vector2(0.052, _h + 0.22)], 10, Color(0.22, 0.12, 0.08, K.ENAMEL / 255.0) if q == 0 else GLASS)
		detail(false)


func _mf_cups() -> void:
	_cabinet(0, _w, 0.86, _dp, _t("main") if not _d.has("bags") else STEEL, 2)
	soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, STEEL)
	box(0, _w, 0.90, _h, 0, 0.02, STEEL)
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, 0.90, _h, 0, _dp * 0.7, STEEL)
	var levels := 2
	for q in levels:
		var y := lerpf(0.90, _h, float(q) / levels)
		if q > 0:
			box(0.02, _w - 0.02, y - 0.015, y, 0.02, _dp * 0.7, STEEL)
		if _d.has("bags") and q == 0:
			var x := 0.05
			while x < _w - 0.2:
				thing("paper_bags")
				soft(x, x + 0.17, y, y + 0.20, 0.05, 0.20, 0.004, Color(0.80, 0.66, 0.46, K.CARDBOARD / 255.0) if rng.randf() < 0.6 else WHITE)
				done()
				x += 0.20
		else:
			var since := _b.v.size()
			quad(Vector3(0.03, y, 0.18), Vector3(_w - 0.03, y, 0.18), Vector3(_w - 0.03, y + 0.27, 0.18), Vector3(0.03, y + 0.27, 0.18), Vector3.BACK, print_of(K.MF_CUPS),
				Vector2(0, 0), Vector2(_w - 0.06, 0), Vector2(_w - 0.06, 0.396), Vector2(0, 0.396))
			flat(0.03, _w - 0.03, 0.03, 0.18, y + 0.27, WHITE)
			goods("paper_cups", since, 0.03, _w - 0.03)
	box(0, _w, _h - 0.015, _h, 0, _dp * 0.7, STEEL)


func _mf_chute() -> void:
	_container("cupboard", 0.55, AABB(Vector3.ZERO, Vector3(_w, 0.88, _dp)))
	_container("heated shelves", 0.45, AABB(Vector3(0, 0.92, 0), Vector3(_w, _h - 0.92, _dp)))
	_cabinet(0, _w, 0.88, _dp, STEEL, 2)
	soft(0, _w, 0.88, 0.92, 0, _dp, 0.008, STEEL)
	box(0, _w, 0.92, _h, 0, _dp - 0.02, STEEL, ALL & ~FRONT)
	print_front(0.02, _w - 0.02, 0.93, _h - 0.02, _dp - 0.06, print_of(K.MF_BURGERS))
	box(0, _w, _h - 0.05, _h, _dp - 0.03, _dp, _t("second"))
	box(0, 0.02, 0.92, _h - 0.05, _dp - 0.06, _dp - 0.02, STEEL)
	box(_w - 0.02, _w, 0.92, _h - 0.05, _dp - 0.06, _dp - 0.02, STEEL)


func _mf_soda() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, _t("main"), 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	_soda_tower(0.03, _w - 0.03, _h, _h + 0.68, _dp)


func _soda_tower(x0: float, x1: float, y0: float, y1: float, z1: float) -> void:
	soft(x0, x1, y0, y1, 0.02, z1 * 0.55, 0.012, STEEL)
	soft(x0, x1, y1 - 0.28, y1, 0.02, z1 * 0.74, 0.02, STEEL)
	print_front(x0 + 0.01, x1 - 0.01, y0 + 0.05, y1 - 0.02, z1 * 0.74 + 0.002, print_of(K.MF_FOUNTAIN))
	soft(x0 + 0.02, x1 - 0.02, y0, y0 + 0.05, z1 * 0.5, z1 * 0.96, 0.008, DARK_STEEL)


# ------------------------------------------------------------------ for customers

func _mf_fountain() -> void:
	_cabinet(0, _w, _h - 0.04, _dp, _t("wood"), maxi(2, int(_w / 0.55)))
	soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp + 0.01, 0.012, _t("table") if int(_l.get("theme", 0)) % 4 != 0 else STEEL)
	_soda_tower(0.04, 1.06, _h, _h + 0.80, _dp)
	detail(true)
	var x := 1.18
	while x < _w - 0.08:
		# Cups, lids and straws beside it.
		for k in rng.randi_range(2, 5):
			turned(x, _dp * 0.35, [Vector2(0.040, _h + 0.05 * k), Vector2(0.046, _h + 0.05 * k + 0.05)], 8, RED if k % 2 == 0 else WHITE)
		soft(x - 0.05, x + 0.05, _h, _h + 0.10, _dp * 0.58, _dp * 0.80, 0.008, BLACK)
		x += 0.16
	detail(false)


func _mf_condiments() -> void:
	_cabinet(0, _w, _h - 0.04, _dp, _t("main"), 2)
	soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp + 0.01, 0.012, _t("table"))
	box(0.03, _w - 0.03, _h, _h + 0.30, 0.02, 0.05, _t("wood"))
	detail(true)
	var n := maxi(2, int(_w / 0.24))
	for q in n:
		var x := _w * (q + 0.5) / n
		match q % 4:
			0, 1:
				# Ketchup and mustard pumps.
				thing("sauce_pump")
				var c := RED if q % 4 == 0 else YELLOW
				soft(x - 0.07, x + 0.07, _h, _h + 0.20, 0.08, 0.24, 0.012, STEEL)
				soft(x - 0.05, x + 0.05, _h + 0.06, _h + 0.15, 0.24, 0.245, 0.002, c)
				rod(Vector3(x, _h + 0.20, 0.16), Vector3(x, _h + 0.27, 0.16), 0.008, STEEL, 5)
				bar([Vector3(x, _h + 0.27, 0.13), Vector3(x, _h + 0.27, 0.25), Vector3(x, _h + 0.23, 0.27)], 0.010, BLACK, 5)
				done()
			2:
				thing("napkin_box")
				soft(x - 0.08, x + 0.08, _h, _h + 0.13, 0.08, 0.28, 0.01, BLACK)
				box(x - 0.055, x + 0.055, _h + 0.10, _h + 0.135, 0.10, 0.285, PAPER)
				done()
			_:
				thing("tray_stack")
				for k in 3:
					soft(x - 0.09, x + 0.09, _h + 0.015 * k, _h + 0.012 + 0.015 * k, 0.10, 0.40, 0.004, _t("second") if k % 2 else WHITE)
				done()
	detail(false)


func _mf_bin() -> void:
	var n: int = _opt("doors", 1)
	var c := _t("wood") if rng.randf() < 0.6 else _t("main")
	box(0, _w, 0.06, _h - 0.03, 0, _dp - 0.02, c, ALL & ~TOP, true)
	box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.010, _t("table"))
	for q in n:
		var a := _w * q / n + 0.03
		var b := _w * (q + 1) / n - 0.03
		soft(a, b, 0.09, _h - 0.42, _dp - 0.02, _dp, 0.006, c.lightened(0.04))
		soft(a, b, _h - 0.37, _h - 0.07, _dp - 0.02, _dp, 0.006, BLACK)
		print_front(a + 0.02, b - 0.02, _h - 0.35, _h - 0.09, _dp + 0.002, print_of(K.MF_THANKS))
	# Trays piled on top.
	detail(true)
	for k in rng.randi_range(0, 6):
		soft(_w * 0.5 - 0.20, _w * 0.5 + 0.20, _h + 0.02 * k, _h + 0.014 + 0.02 * k, _dp * 0.5 - 0.14, _dp * 0.5 + 0.14, 0.005, Color(0.34, 0.20, 0.14, K.PLASTIC / 255.0))
	detail(false)
	for q in (_opt("parts", []) as Array).size():
		_container(_d.parts[q], 0.5, AABB(Vector3(_w * q * 0.5, 0, 0), Vector3(_w * 0.5, _h, _dp)))


## Two benches with a table between them, at right angles to the wall behind.
func _mf_booth() -> void:
	var type: String = _opt("type", "molded")
	var y := 0.45
	var bench := 0.52
	for s in 2:
		inside(Transform3D.IDENTITY if s == 0 else Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3(_w, 0, _dp)), _bench.bind(type, y, bench))
	var x0 := bench + 0.06
	var x1 := _w - bench - 0.06
	soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, _t("table"))
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.20, 0.0), Vector2(0.19, 0.02), Vector2(0.03, 0.045), Vector2(0.03, 0.715)], 10, _t("metal"))
	for q in 2:
		if rng.randf() < 0.42:
			_tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), PI * 0.5 * (1.0 if q == 0 else -1.0) + rng.randf_range(-0.3, 0.3))


## One bench of a booth, its back at x = 0.
func _bench(type: String, y: float, bench: float) -> void:
	match type:
		"padded":
			box(0.0, bench, 0.0, 0.12, 0.05, _dp - 0.04, BLACK, SIDES)
			box(0.02, bench - 0.02, 0.12, y - 0.10, 0.02, _dp - 0.02, _t("wood"), SIDES, true)
			soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.04, _t("seat"))
			soft(0.0, 0.15, y - 0.10, _h, 0.01, _dp - 0.01, 0.045, _t("seat"))
		"wood":
			box(0.0, 0.035, 0.0, _h, 0.0, _dp, _t("wood"), ALL, true)
			box(0.035, bench - 0.05, 0.0, y - 0.05, 0.03, 0.06, _t("wood"), SIDES, true)
			box(0.035, bench - 0.05, 0.0, y - 0.05, _dp - 0.06, _dp - 0.03, _t("wood"), SIDES, true)
			soft(0.03, bench, y - 0.055, y, 0.0, _dp, 0.015, _t("wood"))
			soft(0.035, 0.09, y + 0.12, _h - 0.08, 0.05, _dp - 0.05, 0.02, _t("seat"))
		"shell":
			rod(Vector3(0.22, 0.05, _dp * 0.5 - 0.3), Vector3(0.22, 0.05, _dp * 0.5 + 0.3), 0.022, _t("metal"))
			for k in 2:
				var z := _dp * (0.26 + 0.48 * k)
				rod(Vector3(0.24, 0.0, z), Vector3(0.24, y - 0.02, z), 0.03, _t("metal"), 8)
				inside(Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(0.02, 0, z + 0.22)), func():
					_shell(0.0, 0.44, y, _h, 0.0, 0.46, _t("seat2")))
		_:
			box(0.06, bench - 0.10, 0.0, y - 0.05, 0.10, _dp - 0.10, _t("metal"), SIDES)
			soft(0.04, bench, y - 0.05, y, 0.0, _dp, 0.02, _t("seat2"))
			inside(Transform3D(Basis(Vector3.BACK, 0.16), Vector3(0.10, y - 0.02, 0.0)), func(): soft(0.0, 0.045, 0.0, _h - y, 0.0, _dp, 0.02, _t("seat2")))


func _mf_table() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	if _opt("shape", "") == "round":
		turned(x, z, [Vector2(0.0, _h - 0.03), Vector2(0.97, _h - 0.03), Vector2(1.0, _h - 0.015), Vector2(0.98, _h), Vector2(0.0, _h)], 22, _t("table"), _w * 0.5, _dp * 0.5)
	else:
		soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, _t("table"))
	for q in (1 if _w < 1.3 else 2):
		var px := x if _w < 1.3 else _w * (0.25 + 0.5 * q)
		turned(px, z, [Vector2(0.24, 0.0), Vector2(0.23, 0.02), Vector2(0.032, 0.045), Vector2(0.032, _h - 0.03)], 12, _t("metal"))


func _mf_chair() -> void:
	var m := _t("metal")
	var y := 0.45
	match String(_opt("type", "shell")):
		"wood":
			for p in _corners(0.03):
				box(p.x - 0.016, p.x + 0.016, 0.0, y if p.y > _dp * 0.5 else _h, p.y - 0.016, p.y + 0.016, _t("wood"), SIDES | TOP, true)
			soft(0.0, _w, y - 0.03, y + 0.01, 0.02, _dp, 0.012, _t("seat"))
			for q in 3:
				soft(0.03, _w - 0.03, y + 0.14 + 0.11 * q, y + 0.19 + 0.11 * q, 0.018, 0.045, 0.008, _t("wood"))
		"metal":
			for p in _corners(0.03):
				rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, y if p.y > _dp * 0.5 else _h, p.y), 0.013, m, 7)
			soft(0.01, _w - 0.01, y - 0.02, y + 0.01, 0.03, _dp - 0.01, 0.010, _t("table"))
			soft(0.03, _w - 0.03, _h - 0.17, _h, 0.018, 0.042, 0.010, _t("table"))
		"padded":
			for p in _corners(0.04):
				rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, y, p.y), 0.013, m, 7)
			soft(0.0, _w, y - 0.05, y + 0.03, 0.02, _dp, 0.03, _t("seat"))
			soft(0.01, _w - 0.01, y + 0.08, _h, 0.0, 0.07, 0.03, _t("seat"))
		_:
			for x: float in [0.05, _w - 0.05]:
				rod(Vector3(x, 0.0, _dp * 0.88), Vector3(x, y - 0.01, _dp * 0.74), 0.011, m, 6)
				rod(Vector3(x, 0.0, _dp * 0.06), Vector3(x, y - 0.01, _dp * 0.24), 0.011, m, 6)
			_shell(0.01, _w - 0.01, y, _h, _dp * 0.06, _dp * 0.94, _t("seat2") if rng.randf() < 0.75 else _t("second"))


## A high counter against the window with stools.
func _mf_bar() -> void:
	soft(0, _w, _h - 0.04, _h, 0, 0.38, 0.012, _t("table"))
	for x: float in [0.12, _w - 0.12]:
		rod(Vector3(x, 0.0, 0.19), Vector3(x, _h - 0.04, 0.19), 0.03, _t("metal"), 8)
		turned(x, 0.19, [Vector2(0.17, 0.0), Vector2(0.16, 0.02), Vector2(0.0, 0.03)], 10, _t("metal"))
	var n := int(_w / 0.58)
	for q in n:
		var x := _w * (q + 0.5) / n
		var z := _dp - 0.20
		turned(x, z, [Vector2(0.17, 0.0), Vector2(0.16, 0.02), Vector2(0.025, 0.04), Vector2(0.025, 0.68), Vector2(0.10, 0.70)], 10, _t("metal"))
		turned(x, z, [Vector2(0.15, 0.70), Vector2(0.17, 0.74), Vector2(0.15, 0.78), Vector2(0.0, 0.785)], 14, _t("seat"))
		if rng.randf() < 0.3:
			_tray(x, _h, 0.19, rng.randf_range(-0.2, 0.2))


## Trays on a table as large as this.
func _mf_trays() -> void:
	var n := maxi(1, int(_w / 0.55))
	var always := rng.randi() % n
	for q in n:
		if q == always or rng.randf() < 0.4:
			_tray(_w * (q + 0.5) / n, 0.0, _dp * 0.5, rng.randf_range(-0.35, 0.35))


func _mf_highchair() -> void:
	var c := _t("wood") if int(_l.get("theme", 0)) % 4 != 2 else Color(0.70, 0.50, 0.30, K.OAK / 255.0)
	for p in _corners(0.03):
		box(p.x - 0.018, p.x + 0.018, 0.0, _h - 0.18 if p.y > _dp * 0.5 else _h, p.y - 0.018, p.y + 0.018, c, SIDES | TOP, true)
	box(0.03, _w - 0.03, 0.50, 0.53, 0.03, _dp - 0.03, c)
	for y: float in [0.62, 0.74, _h - 0.05]:
		box(0.03, _w - 0.03, y, y + 0.045, 0.02, 0.045, c)
	for x: float in [0.018, _w - 0.042]:
		box(x, x + 0.024, 0.72, 0.78, 0.03, _dp - 0.03, c)
	box(0.03, _w - 0.03, 0.72, 0.78, _dp - 0.045, _dp - 0.02, c)


func _mf_toycase() -> void:
	box(0, _w, 0.0, 0.62, 0, _dp, _t("main"))
	print_front(0.06, _w - 0.06, 0.06, 0.06 + minf(_w - 0.12, 0.52), _dp + 0.002, print_of(K.MF_FACE))
	_case_on_top(0.0, _w, 0.62, _h - 0.16, 0.0, _dp, "toys")
	box(0, _w, _h - 0.16, _h, 0, _dp, _t("second"))
	name_sign(_w * 0.5 - 0.30, _w * 0.5 + 0.30, _h - 0.14, _h - 0.02, _dp + 0.002)


func _mf_claw() -> void:
	box(0, _w, 0.0, 0.74, 0, _dp, RED)
	print_front(0.10, 0.10 + 0.36, 0.14, 0.50, _dp + 0.002, print_of(K.MF_FACE))
	box(_w - 0.30, _w - 0.08, 0.12, 0.34, _dp, _dp + 0.01, BLACK)
	soft(0.04, _w - 0.04, 0.72, 0.80, _dp - 0.03, _dp + 0.06, 0.012, YELLOW)
	box(0, _w, _h - 0.26, _h, 0, _dp, RED)
	name_sign(0.04, _w - 0.04, _h - 0.22, _h - 0.06, _dp + 0.002)
	for p in _corners(0.02):
		box(p.x - 0.02, p.x + 0.02, 0.74, _h - 0.26, p.y - 0.02, p.y + 0.02, YELLOW, SIDES)
	box(0.02, _w - 0.02, 0.74, _h - 0.26, 0.0, 0.015, Color(0.36, 0.58, 0.82, K.PLASTIC / 255.0))
	detail(true)
	for q in 26:
		var p := Vector3(rng.randf_range(0.10, _w - 0.10), 0.78 + rng.randf_range(0.0, 0.12), rng.randf_range(0.10, _dp - 0.10))
		_ball(p, rng.randf_range(0.05, 0.075), _tone(St.pick(rng, TOYS), K.PLASTIC))
	var c := Vector3(_w * 0.55, _h - 0.62, _dp * 0.5)
	rod(c + Vector3(0, 0.36, 0), c, 0.012, STEEL, 5)
	for q in 3:
		var a := TAU * q / 3.0
		bar([c, c + Vector3(cos(a) * 0.08, -0.05, sin(a) * 0.08), c + Vector3(cos(a) * 0.05, -0.14, sin(a) * 0.05)], 0.008, STEEL, 4)
	rod(Vector3(_w * 0.35, 0.80, _dp + 0.01), Vector3(_w * 0.35, 0.90, _dp + 0.01), 0.010, BLACK, 5)
	_ball(Vector3(_w * 0.35, 0.91, _dp + 0.01), 0.022, RED)
	detail(false)


func _mf_arcade() -> void:
	var c := _tone(St.pick(rng, TOYS), K.PLASTIC)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, _h, 0.0, _dp * 0.66, c)
		box(x, x + 0.03, 0.0, 0.92, _dp * 0.66, _dp, c)
	box(0.03, _w - 0.03, 0.0, 0.88, 0.0, _dp - 0.05, BLACK)
	box(0.03, _w - 0.03, 0.88, _h, 0.0, _dp * 0.42, BLACK)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.98, _dp * 0.56)), func(): print_front(0.07, _w - 0.07, 0.0, 0.46, 0.0, print_of(K.MF_POSTER_B)))
	soft(0.03, _w - 0.03, 0.86, 0.92, _dp * 0.55, _dp, 0.01, DARK_STEEL)
	box(0.03, _w - 0.03, _h - 0.22, _h, 0.0, _dp * 0.64, BLACK)
	name_sign(0.05, _w - 0.05, _h - 0.19, _h - 0.05, _dp * 0.64 + 0.002)
	detail(true)
	for q in 5:
		_ball(Vector3(_w * (0.45 + 0.09 * q), 0.925, _dp * 0.80), 0.014, _tone(TOYS[q], K.PLASTIC))
	rod(Vector3(_w * 0.25, 0.92, _dp * 0.80), Vector3(_w * 0.25, 1.0, _dp * 0.80), 0.008, STEEL, 5)
	_ball(Vector3(_w * 0.25, 1.01, _dp * 0.80), 0.022, RED)
	detail(false)


func _mf_mascot() -> void:
	if _opt("bench", false):
		for x: float in [0.12, _w - 0.18]:
			box(x, x + 0.06, 0.0, 0.43, 0.08, _dp - 0.22, RED)
		soft(0.0, _w, 0.43, 0.48, 0.05, _dp - 0.18, 0.015, YELLOW)
		soft(0.0, _w, 0.60, 0.88, 0.02, 0.07, 0.02, YELLOW)
		for x: float in [0.12, _w - 0.18]:
			box(x, x + 0.06, 0.43, 0.70, 0.02, 0.05, RED)
		inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.0)), func(): mascot(_w * 0.32, 0.24, 1.50, true))
	else:
		turned(_w * 0.5, _dp * 0.45, [Vector2(0.42, 0.0), Vector2(0.42, 0.06), Vector2(0.0, 0.062)], 18, RED)
		inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), func(): mascot(_w * 0.5, _dp * 0.42, _h - 0.08))


## A soft play corner: a ball pit in a net with a slide.
func _mf_play() -> void:
	var small: bool = _opt("small", false)
	var wall := 0.52
	for q in 4:
		var c := _tone(TOYS[q], K.PEBBLED)
		match q:
			0: soft(0, _w, 0, wall, _dp - 0.12, _dp, 0.04, c)
			1: soft(0, _w, 0, wall, 0, 0.12, 0.04, c)
			2: soft(0, 0.12, 0, wall, 0.06, _dp - 0.06, 0.04, c)
			3: soft(_w - 0.12, _w, 0, wall, 0.06, _dp - 0.06, 0.04, c)
	flat(0.08, _w - 0.08, 0.08, _dp - 0.08, wall - 0.12, print_of(K.MF_BALLS))
	detail(true)
	for q in int(_w * _dp * 7.0):
		_ball(Vector3(rng.randf_range(0.2, _w - 0.2), wall - 0.13 + rng.randf_range(0.0, 0.05), rng.randf_range(0.2, _dp - 0.2)), 0.045, _tone(St.pick(rng, TOYS), K.PLASTIC))
	detail(false)
	for p in _corners(0.07):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.045, YELLOW, 10)
	for y: float in [_h - 0.03, (_h + wall) * 0.5]:
		bar([Vector3(0.07, y, 0.07), Vector3(_w - 0.07, y, 0.07), Vector3(_w - 0.07, y, _dp - 0.07), Vector3(0.07, y, _dp - 0.07), Vector3(0.07, y, 0.07)], 0.035, RED, 8)
	if small:
		return
	# Netting on the outer sides, a deck with a roof, and the slide down into the balls.
	var net := Color(0.20, 0.30, 0.62, K.MESH / 255.0)
	detail(true)
	front(0.07, _w - 0.07, wall, _h, 0.07, net)
	side(0.07, wall, _h, 0.07, _dp - 0.07, net, false)
	detail(false)
	var deck := _w * 0.36
	soft(0.05, deck, 1.32, 1.40, 0.05, _dp * 0.62, 0.02, _tone(TOYS[1], K.PEBBLED))
	rod(Vector3(deck, 0.0, _dp * 0.60), Vector3(deck, _h, _dp * 0.60), 0.04, YELLOW, 8)
	inside(Transform3D(Basis(Vector3.BACK, -atan2(0.95, _w * 0.50)), Vector3(deck, 1.38, _dp * 0.14)), func():
		var l := Vector2(_w * 0.50, 0.95).length()
		box(0.0, l, -0.03, 0.0, 0.0, 0.52, RED)
		box(0.0, l, 0.0, 0.16, 0.0, 0.03, RED)
		box(0.0, l, 0.0, 0.16, 0.49, 0.52, RED))
	inside(Transform3D(Basis.IDENTITY, Vector3(deck * 0.5, _h - 0.55, _dp * 0.62)), func():
		soft(-0.36, 0.36, -0.02, 0.54, -0.04, 0.0, 0.01, RED)
		print_front(-0.34, 0.34, 0.0, 0.52, 0.002, print_of(K.MF_FACE)))
	for q in 4:
		rod(Vector3(0.14, 0.35 + 0.26 * q, _dp * 0.62), Vector3(deck - 0.06, 0.35 + 0.26 * q, _dp * 0.62), 0.02, _tone(TOYS[3], K.PLASTIC), 6)


func _mf_papers() -> void:
	box(0, 0.02, 0, _h, 0, _dp * 0.5, _t("metal"))
	box(_w - 0.02, _w, 0, _h, 0, _dp * 0.5, _t("metal"))
	box(0.02, _w - 0.02, 0, _h, 0, 0.02, _t("main"))
	for q in 3:
		var y := 0.18 + (_h - 0.30) * q / 3.0
		box(0.02, _w - 0.02, y, y + 0.02, 0.02, _dp * 0.5, _t("metal"))
		box(0.02, _w - 0.02, y, y + 0.12, _dp * 0.5 - 0.015, _dp * 0.5, _t("metal"))
		detail(true)
		var x := 0.04
		while x < _w - 0.16:
			if rng.randf() < 0.8:
				thing("flyer")
				print_front(x, x + 0.13, y + 0.04, y + 0.23, _dp * 0.42, print_of(K.MF_POSTER_A + rng.randi() % 3))
				done()
			x += 0.15
		detail(false)
	box(0, _w, 0, 0.04, 0, _dp, _t("metal"))


func _mf_planter() -> void:
	box(0, _w, 0, _h - 0.10, 0, _dp, _t("wood"), ALL & ~TOP, true)
	box(0, _w, _h - 0.10, _h, 0, _dp, _t("main"), ALL)
	detail(true)
	var x := 0.08
	while x < _w - 0.06:
		for q in 5:
			var a := rng.randf() * TAU
			var h := rng.randf_range(0.16, 0.34)
			var r := rng.randf_range(0.05, 0.12)
			var p := Vector3(x, _h, _dp * 0.5)
			var e := p + Vector3(cos(a) * r, h, sin(a) * r)
			var w := Vector3(-sin(a), 0, cos(a)) * 0.022
			quad(p - w * 0.4, p + w * 0.4, e + w, e - w, Vector3(cos(a), 0.6, sin(a)).normalized(), Color(0.22, 0.46, 0.20, K.PLASTIC / 255.0), Vector2.ZERO, Vector2(0.03, 0), Vector2(0.03, 0.2), Vector2(0, 0.2))
		x += 0.09
	detail(false)


func _mf_poster() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, _t("metal"))
	print_front(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, print_of(K.MF_POSTER_A + rng.randi() % 3))


func _mf_mural() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.005, _t("wood"))
	var s := shift
	shift = Vector2.ZERO
	quad(Vector3(0.03, 0.03, _dp), Vector3(_w - 0.03, 0.03, _dp), Vector3(_w - 0.03, _h - 0.03, _dp), Vector3(0.03, _h - 0.03, _dp), Vector3.BACK, print_of(K.MF_MURAL),
		Vector2(0, 0), Vector2(roundf(_w / 1.2) * 1.2, 0), Vector2(roundf(_w / 1.2) * 1.2, 2.4), Vector2(0, 2.4))
	shift = s


func _mf_name() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.005, RED)
	if _opt("face", false):
		print_front(0, _w, 0, _h, _dp, print_of(K.MF_FACE))
	else:
		name_sign(0, _w, 0, _h, _dp)


# ------------------------------------------------------------------ the kitchen

func _mf_fryer() -> void:
	var n: int = _opt("vats", 1)
	_cabinet(0, _w, _h - 0.10, _dp, STEEL, 2 * n)
	box(0, _w, _h - 0.10, _h, 0, _dp, STEEL)
	box(0, _w, _h, _h + 0.20, 0, 0.10, STEEL)
	for q in n:
		var a := _w * q / n + 0.04
		var b := _w * (q + 1) / n - 0.04
		print_top(a, b, 0.14, _dp - 0.08, _h + 0.002, print_of(K.MF_FRY))
		detail(true)
		for k in 2:
			var x := lerpf(a, b, 0.25 + 0.5 * k)
			rod(Vector3(x, _h + 0.04, _dp * 0.5), Vector3(x, _h + 0.14, _dp + 0.05), 0.010, BLACK, 5)
		box(a, b, _h - 0.085, _h - 0.02, _dp, _dp + 0.006, BLACK)
		detail(false)


## Where the fries are salted and packed.
func _mf_frystation() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, STEEL, 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	box(0.03, _w - 0.03, _h, _h + 0.10, 0.12, 0.14, STEEL)
	box(0.03, 0.05, _h, _h + 0.10, 0.12, _dp - 0.08, STEEL)
	box(_w - 0.05, _w - 0.03, _h, _h + 0.10, 0.12, _dp - 0.08, STEEL)
	soft(0.06, _w - 0.06, _h, _h + 0.07, 0.15, _dp - 0.12, 0.03, Color(0.94, 0.74, 0.26, K.WICKER / 255.0))
	# A heat lamp over them, cartons on a rack behind.
	for x: float in [0.05, _w - 0.05]:
		rod(Vector3(x, _h, 0.06), Vector3(x, _h + 0.62, 0.06), 0.014, STEEL, 6)
	soft(0.0, _w, _h + 0.56, _h + 0.63, 0.02, _dp * 0.6, 0.015, STEEL)
	flat(0.06, _w - 0.06, 0.08, _dp * 0.55, _h + 0.558, Color(1.0, 0.66, 0.30, K.ENAMEL / 255.0), false)
	detail(true)
	var x := 0.12
	while x < _w - 0.10:
		for k in 4:
			box(x, x + 0.075, _h + 0.24, _h + 0.35, 0.03 + 0.02 * k, 0.034 + 0.02 * k, RED)
		x += 0.10
	box(0.06, _w - 0.06, _h + 0.23, _h + 0.24, 0.02, 0.14, STEEL)
	detail(false)


func _mf_grill() -> void:
	_cabinet(0, _w, _h - 0.12, _dp, STEEL, 2)
	box(0, _w, _h - 0.12, _h, 0, _dp, STEEL)
	print_top(0.03, _w - 0.03, 0.10, _dp - 0.08, _h + 0.002, print_of(K.MF_GRILL))
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, _h, _h + 0.08, 0.04, _dp - 0.10, STEEL)
	box(0, _w, _h, _h + 0.16, 0.02, 0.05, STEEL)
	if not _opt("flat", false):
		# The upper plates stand open.
		for q in 2:
			var a := _w * q / 2.0 + 0.03
			var b := _w * (q + 1) / 2.0 - 0.03
			inside(Transform3D(Basis(Vector3.RIGHT, -1.05 if q == 0 else -0.55), Vector3(0, _h + 0.10, 0.12)), func():
				soft(a, b, 0.0, 0.09, 0.0, _dp - 0.24, 0.015, STEEL)
				detail(true)
				rod(Vector3(a + 0.05, 0.05, _dp - 0.20), Vector3(b - 0.05, 0.05, _dp - 0.20), 0.012, BLACK, 6)
				detail(false))
	detail(true)
	for q in 4:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * (0.2 + 0.2 * q), _h - 0.06, _dp)), func(): turned(0, 0, [Vector2(0.022, 0.0), Vector2(0.018, 0.025), Vector2(0.0, 0.026)], 8, BLACK))
	detail(false)


func _mf_hood() -> void:
	var z0 := 0.0
	box(0, _w, 0.0, 0.14, z0, _dp, STEEL, ALL & ~BOTTOM)
	quad(Vector3(0, 0.14, _dp), Vector3(_w, 0.14, _dp), Vector3(_w, _h, _dp * 0.6), Vector3(0, _h, _dp * 0.6), Vector3(0, 0.7, 0.7), STEEL, Vector2(0, 0), Vector2(_w, 0), Vector2(_w, 0.5), Vector2(0, 0.5))
	box(0, _w, 0.14, _h, z0, _dp * 0.6, STEEL, LEFT | RIGHT)
	flat(0.0, _w, z0, _dp, 0.03, Color(0.42, 0.42, 0.42, K.RIBBED / 255.0), false)
	detail(true)
	soft(_w * 0.5 - 0.2, _w * 0.5 + 0.2, 0.005, 0.03, _dp * 0.6, _dp * 0.75, 0.008, Color(1.0, 0.96, 0.84, K.ENAMEL / 255.0))
	detail(false)


func _mf_prep() -> void:
	_container("refrigerated drawers", 0.75, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_container("topping pans", 0.25, AABB(Vector3(0, _h, 0), Vector3(_w, 0.30, _dp * 0.6)))
	_cabinet(0, _w, _h - 0.03, _dp, STEEL, 0, 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	# Pans of toppings along the back, wrappers on a shelf over them.
	var pans := [Color(0.40, 0.62, 0.22), Color(0.82, 0.22, 0.16), Color(0.92, 0.90, 0.80), Color(0.42, 0.52, 0.18), Color(0.96, 0.72, 0.20), Color(0.90, 0.86, 0.72)]
	var n := maxi(4, int(_w / 0.24))
	box(0.02, _w - 0.02, _h, _h + 0.06, 0.04, 0.32, STEEL)
	detail(true)
	for q in n:
		var a := lerpf(0.04, _w - 0.04, float(q) / n)
		var b := lerpf(0.04, _w - 0.04, float(q + 1) / n)
		soft(a + 0.012, b - 0.012, _h + 0.04, _h + 0.075, 0.06, 0.30, 0.012, _tone(pans[q % pans.size()], K.QUILT))
	detail(false)
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, _h, 0.05), Vector3(x, _h + 0.44, 0.05), 0.012, STEEL, 6)
	box(0, _w, _h + 0.42, _h + 0.44, 0.0, 0.28, STEEL)
	detail(true)
	var x := 0.06
	while x < _w - 0.2:
		var c: Color = St.pick(rng, [WHITE, YELLOW, RED, Color(0.36, 0.58, 0.82, K.PLASTIC / 255.0)])
		soft(x, x + 0.13, _h + 0.44, _h + 0.44 + rng.randf_range(0.05, 0.16), 0.05, 0.20, 0.004, c)
		x += rng.randf_range(0.15, 0.24)
	if rng.randf() < 0.7:
		for k in rng.randi_range(1, 4):
			_burger(_w * (0.15 + 0.2 * k), _h, _dp * 0.72)
	detail(false)


## Steel tables with a shelf underneath.
func _mf_steel() -> void:
	soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, STEEL)
	if _opt("drawers", false):
		_cabinet(0.02, _w - 0.02, _h - 0.035, _dp - 0.02, STEEL, 0, 3)
	else:
		for p in _corners(0.05):
			rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h - 0.03, p.y), 0.02, STEEL, 7)
		box(0.03, _w - 0.03, 0.24, 0.265, 0.03, _dp - 0.03, STEEL)
		var x := 0.08
		while x < _w - 0.40:
			if rng.randf() < 0.75:
				_kitchen_goods(x, x + 0.32, 0.265, 0.36, 0.08, _dp - 0.08)
			x += 0.36
	if _opt("toaster", false):
		soft(0.10, 0.62, _h, _h + 0.46, 0.10, 0.52, 0.015, STEEL)
		box(0.15, 0.57, _h + 0.30, _h + 0.36, 0.52, 0.526, BLACK)
		box(0.15, 0.57, _h + 0.04, _h + 0.12, 0.52, 0.526, BLACK)
		detail(true)
		for k in 3:
			_burger(0.76 + 0.09 * (k % 2), _h, 0.22 + 0.12 * k, 0.045)
		detail(false)
	elif _opt("microwaves", false):
		for q in 2:
			soft(0.06 + 0.54 * q, 0.54 + 0.54 * q, _h, _h + 0.32, 0.08, 0.50, 0.012, STEEL)
			box(0.09 + 0.54 * q, 0.40 + 0.54 * q, _h + 0.04, _h + 0.28, 0.50, 0.505, SCREEN)
		soft(0.06, 0.54, _h + 0.32, _h + 0.64, 0.08, 0.50, 0.012, STEEL)
		box(0.09, 0.40, _h + 0.36, _h + 0.60, 0.50, 0.505, SCREEN)
	elif _opt("goods", false):
		detail(true)
		var x := 0.12
		while x < _w - 0.30:
			if rng.randf() < 0.6:
				_kitchen_goods(x, x + 0.24, _h, 0.24, 0.10, _dp - 0.20)
			x += 0.32
		detail(false)


## Something a kitchen keeps on its shelves, from x0 to x1.
func _kitchen_goods(x0: float, x1: float, y: float, room: float, z0: float, z1: float) -> void:
	match rng.randi() % 5:
		0:
			_patty_box(x0, x1, y, y + minf(room, 0.22), z0, z1)
		1:
			thing("food_pan")
			var h := minf(room * 0.8, 0.18)
			soft(x0 + 0.01, x1 - 0.01, y, y + h, z0 + 0.02, z1 - 0.02, 0.012, STEEL)
			box(x0 + 0.03, x1 - 0.03, y + h, y + h + 0.004, z0 + 0.04, z1 - 0.04, Color(0.40, 0.60, 0.24, K.QUILT / 255.0), TOP)
			done()
		2:
			thing("food_tub")
			turned((x0 + x1) * 0.5, (z0 + z1) * 0.5, [Vector2(0.11, y), Vector2(0.12, y + minf(room * 0.85, 0.30)), Vector2(0.0, y + minf(room * 0.85, 0.30))], 12, _tone(St.pick(rng, [Color(0.90, 0.90, 0.88), Color(0.92, 0.72, 0.20), Color(0.74, 0.16, 0.12)]), K.PLASTIC))
			done()
		3:
			for k in 2:
				var x := lerpf(x0, x1, 0.28 + 0.44 * k)
				thing("sauce_jug")
				turned(x, (z0 + z1) * 0.5, [Vector2(0.055, y), Vector2(0.06, y + 0.14), Vector2(0.02, y + 0.20), Vector2(0.02, y + 0.23)], 8, RED if rng.randf() < 0.5 else YELLOW)
				done()
		_:
			for k in 2:
				var h := minf(room * 0.42, 0.11)
				thing("bun_bag")
				soft(x0, x1 - 0.02, y + h * k, y + h * (k + 1) - 0.004, z0 + 0.01, z1 - 0.01, 0.01, Color(0.84, 0.62, 0.36, K.PLASTIC / 255.0))
				done()


func _patty_box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	thing("food_carton")
	var c := Color(0.80, 0.66, 0.48, K.CARDBOARD / 255.0)
	box(x0, x1, y0, y1, z0, z1, c, ALL & ~FRONT)
	print_front(x0, x1, y0, y1, z1, Color(0.80, 0.66, 0.48, K.MF_BOXES / 255.0))
	done()


func _mf_bunrack() -> void:
	for p in _corners(0.02):
		box(p.x - 0.015, p.x + 0.015, 0.09, _h, p.y - 0.015, p.y + 0.015, STEEL, SIDES | TOP)
		_ball(Vector3(p.x, 0.045, p.y), 0.04, BLACK)
	var n := int((_h - 0.2) / 0.19)
	for q in n:
		var y := 0.16 + 0.19 * q
		box(0.02, _w - 0.02, y, y + 0.035, 0.02, _dp - 0.02, Color(0.42, 0.26, 0.17, K.PLASTIC / 255.0))
		if rng.randf() < 0.85:
			for k in 3:
				var a := lerpf(0.05, _w - 0.05, k / 3.0)
				thing("bun_bag")
				soft(a + 0.008, a + (_w - 0.10) / 3.0 - 0.008, y + 0.03, y + 0.105, 0.05, _dp - 0.04, 0.03, BUN)
				done()


func _mf_holding() -> void:
	soft(0, _w, 0.10, _h, 0, _dp - 0.03, 0.015, STEEL)
	for p in _corners(0.06):
		_ball(Vector3(p.x, 0.05, p.y), 0.05, BLACK)
	soft(0.03, _w - 0.03, 0.14, _h - 0.18, _dp - 0.03, _dp, 0.008, STEEL)
	box(0.10, _w - 0.10, 0.55, _h - 0.26, _dp, _dp + 0.004, SCREEN)
	detail(true)
	box(0.06, _w - 0.06, _h - 0.14, _h - 0.04, _dp - 0.03, _dp - 0.02, BLACK)
	rod(Vector3(_w - 0.07, 0.70, _dp + 0.035), Vector3(_w - 0.07, 1.05, _dp + 0.035), 0.011, DARK_STEEL, 6)
	detail(false)


func _mf_reachin() -> void:
	var n: int = _opt("doors", 1)
	var glass: bool = _opt("glass", false)
	var c := STEEL if not glass else WHITE
	box(0, _w, 0.12, _h, 0, _dp - 0.05, c)
	box(0.02, _w - 0.02, 0.0, 0.12, 0.05, _dp - 0.09, BLACK, SIDES)
	for q in n:
		var a := _w * q / n + 0.006
		var b := _w * (q + 1) / n - 0.006
		if glass:
			for e: Array in [[a, a + 0.05, 0.16, _h - 0.22], [b - 0.05, b, 0.16, _h - 0.22], [a, b, 0.14, 0.20], [a, b, _h - 0.26, _h - 0.20]]:
				box(e[0], e[1], e[2], e[3], _dp - 0.05, _dp, BLACK)
			box(a + 0.05, b - 0.05, 0.20, _h - 0.26, _dp - 0.05, _dp - 0.045, SCREEN)
			detail(true)
			for k in 4:
				var y := 0.24 + (_h - 0.52) * k / 4.0
				var x := a + 0.09
				while x < b - 0.09:
					var tone: Color = St.pick(rng, TOYS)
					turned(x, _dp - 0.075, [Vector2(0.030, y), Vector2(0.032, y + 0.13), Vector2(0.012, y + 0.18), Vector2(0.012, y + 0.21)], 6, _tone(tone, K.PLASTIC), 1.0, 1.0)
					x += 0.075
				box(a + 0.05, b - 0.05, y - 0.012, y, _dp - 0.044, _dp - 0.04, STEEL)
			detail(false)
		else:
			soft(a, b, 0.15, _h - 0.20, _dp - 0.05, _dp, 0.012, STEEL)
		detail(true)
		var hx := b - 0.045 if q % 2 == 0 else a + 0.045
		rod(Vector3(hx, 0.95, _dp + 0.04), Vector3(hx, 1.30, _dp + 0.04), 0.012, DARK_STEEL, 6)
		detail(false)
		if n > 1:
			_container(_d.parts[q], 0.5, AABB(Vector3(_w * q / n, 0, 0), Vector3(_w / n, _h, _dp)))
	box(0, _w, _h - 0.19, _h, _dp - 0.05, _dp - 0.03, c if not glass else RED)
	if glass:
		name_sign(0.04, _w - 0.04, _h - 0.16, _h - 0.03, _dp - 0.028)
	elif _opt("cold", false):
		detail(true)
		box(0.05, 0.19, _h - 0.13, _h - 0.07, _dp - 0.03, _dp - 0.026, Color(0.36, 0.72, 0.92, K.ENAMEL / 255.0))
		detail(false)


func _mf_chest() -> void:
	soft(0, _w, 0.06, _h - 0.07, 0, _dp - 0.02, 0.02, WHITE)
	soft(-0.005, _w + 0.005, _h - 0.07, _h, 0, _dp, 0.02, STEEL)
	print_front(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.22, 0.66, _dp - 0.018, print_of(K.MF_FACE))
	box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES)


func _mf_sink3() -> void:
	for p in _corners(0.06):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h - 0.30, p.y), 0.02, STEEL, 7)
	var board := _w * 0.17
	for x: float in [0.0, _w - board]:
		soft(x, x + board, _h - 0.05, _h, 0, _dp, 0.012, STEEL)
	var n := 3
	for q in n:
		var a := board + (_w - 2.0 * board) * q / n
		var b := board + (_w - 2.0 * board) * (q + 1) / n
		box(a, b, _h - 0.36, _h, 0.0, _dp, STEEL, ALL & ~TOP)
		flat(a + 0.02, b - 0.02, 0.06, _dp - 0.03, _h - 0.30 if q != 0 else _h - 0.10, DARK_STEEL if q != 0 else Color(0.80, 0.88, 0.92, K.ENAMEL / 255.0))
		for e: Array in [[a, a + 0.02, 0.0, _dp], [b - 0.02, b, 0.0, _dp], [a, b, 0.0, 0.06], [a, b, _dp - 0.03, _dp]]:
			box(e[0], e[1], _h - 0.005, _h, e[2], e[3], STEEL, TOP)
		box(a + 0.02, b - 0.02, _h - 0.30, _h, 0.055, 0.06, STEEL, FRONT)
		side(a + 0.02, _h - 0.30, _h, 0.06, _dp - 0.03, STEEL, true)
		side(b - 0.02, _h - 0.30, _h, 0.06, _dp - 0.03, STEEL, false)
	box(0, _w, _h, _h + 0.22, 0, 0.025, STEEL)
	box(0.06, _w - 0.06, 0.20, 0.22, 0.06, _dp - 0.10, STEEL)
	detail(true)
	for q in 2:
		var x := lerpf(board, _w - board, 0.33 + 0.34 * q)
		bar([Vector3(x, _h + 0.08, 0.025), Vector3(x, _h + 0.16, 0.08), Vector3(x, _h + 0.30, 0.10), Vector3(x, _h + 0.30, 0.24), Vector3(x, _h + 0.22, 0.27)], 0.012, St.CHROME, 6)
	for q in rng.randi_range(1, 3):
		soft(0.03, board - 0.02, _h + 0.035 * q, _h + 0.03 + 0.035 * q, 0.12, _dp - 0.15, 0.008, STEEL)
	detail(false)
	_kitchen_goods(0.15, 0.45, 0.22, 0.30, 0.10, _dp - 0.14)


func _mf_handsink() -> void:
	soft(0, _w, _h - 0.16, _h, 0, _dp, 0.03, STEEL)
	flat(0.05, _w - 0.05, 0.08, _dp - 0.05, _h + 0.002, DARK_STEEL)
	box(0, _w, _h, _h + 0.22, 0, 0.02, STEEL)
	rod(Vector3(_w * 0.5, 0.05, 0.12), Vector3(_w * 0.5, _h - 0.16, 0.12), 0.025, STEEL, 8)
	detail(true)
	bar([Vector3(_w * 0.5, _h, 0.05), Vector3(_w * 0.5, _h + 0.18, 0.05), Vector3(_w * 0.5, _h + 0.18, 0.16), Vector3(_w * 0.5, _h + 0.13, 0.18)], 0.010, St.CHROME, 6)
	soft(_w - 0.12, _w - 0.03, _h + 0.24, _h + 0.40, 0, 0.10, 0.01, WHITE)
	detail(false)


func _mf_ice() -> void:
	soft(0, _w, 0.10, 0.98, 0, _dp, 0.02, STEEL)
	for p in _corners(0.07):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, 0.10, p.y), 0.022, BLACK, 7)
	soft(0.02, _w - 0.02, 0.98, _h, 0, _dp * 0.78, 0.02, STEEL)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.78, _dp - 0.10)), func(): soft(0.05, _w - 0.05, -0.12, 0.24, -0.03, 0.02, 0.012, DARK_STEEL))
	detail(true)
	box(0.10, _w - 0.10, 1.10, _h - 0.35, _dp * 0.78, _dp * 0.78 + 0.004, Color(0.40, 0.41, 0.42, K.RIBBED / 255.0))
	box(0.08, 0.30, _h - 0.24, _h - 0.12, _dp * 0.78, _dp * 0.78 + 0.005, Color(0.24, 0.50, 0.78, K.ENAMEL / 255.0))
	detail(false)


func _mf_drivetill() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, STEEL, 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	var x := _w * 0.68
	soft(x - 0.16, x + 0.16, _h, _h + 0.07, 0.16, 0.46, 0.012, BLACK)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(x, _h + 0.07, 0.28)), func():
		soft(-0.16, 0.16, 0.0, 0.26, -0.03, 0.0, 0.008, BLACK)
		print_front(-0.145, 0.145, 0.015, 0.245, 0.002, print_of(K.MF_TILL)))
	detail(true)
	for k in rng.randi_range(1, 3):
		_cup(0.12 + 0.10 * k, _h, 0.18, 0.16)
	if rng.randf() < 0.7:
		box(0.10, 0.27, _h, _h + 0.27, 0.32, 0.42, Color(0.84, 0.74, 0.56, K.CARDBOARD / 255.0))
	detail(false)


func _mf_screen() -> void:
	rod(Vector3(_w * 0.5, _h * 0.5, 0.0), Vector3(_w * 0.5, _h * 0.5, 0.06), 0.02, BLACK, 6)
	soft(0, _w, 0, _h, 0.05, _dp - 0.005, 0.01, BLACK)
	print_front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, print_of(K.MF_TILL))


func _mf_wallshelf() -> void:
	box(0, _w, 0.0, 0.02, 0, _dp, STEEL)
	for x: float in [0.08, _w - 0.10]:
		box(x, x + 0.02, -0.14, 0.0, 0, 0.02, STEEL)
		quad(Vector3(x, -0.14, 0.02), Vector3(x + 0.02, -0.14, 0.02), Vector3(x + 0.02, 0.0, _dp - 0.03), Vector3(x, 0.0, _dp - 0.03), Vector3(0, -0.7, 0.7), STEEL, Vector2.ZERO, Vector2(0.02, 0), Vector2(0.02, 0.2), Vector2(0, 0.2))
	var x := 0.03
	while x < _w - 0.26:
		if rng.randf() < 0.85:
			_kitchen_goods(x, x + 0.24, 0.02, 0.36, 0.03, _dp - 0.02)
		x += 0.27


# ------------------------------------------------------------------ cooler and stock room

func _mf_stockshelf() -> void:
	var stocked: String = _opt("goods", "")
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.013, STEEL, 6)
	var wire := Color(0.62, 0.64, 0.65, K.MESH / 255.0)
	for q in 4:
		var y := 0.16 + (_h - 0.34) * q / 3.0
		flat(0, _w, 0, _dp, y, wire)
		box(0, _w, y - 0.03, y, _dp - 0.008, _dp, STEEL, FRONT | BACK)
		var room := (_h - 0.34) / 3.0 - 0.06 if q < 3 else 0.28
		var x := 0.03
		while x < _w - 0.24:
			var w := rng.randf_range(0.24, 0.42)
			w = minf(w, _w - 0.03 - x)
			if rng.randf() < 0.86:
				if stocked == "cups":
					var since := _b.v.size()
					quad(Vector3(x, y, _dp * 0.8), Vector3(x + w, y, _dp * 0.8), Vector3(x + w, y + minf(room, 0.34), _dp * 0.8), Vector3(x, y + minf(room, 0.34), _dp * 0.8), Vector3.BACK, print_of(K.MF_CUPS),
						Vector2(0, 0), Vector2(w, 0), Vector2(w, 0.396), Vector2(0, 0.396))
					flat(x, x + w, 0.04, _dp * 0.8, y + minf(room, 0.34), WHITE)
					goods("paper_cups", since, x, x + w)
				elif stocked == "food":
					_kitchen_goods(x, x + w, y + 0.002, room, 0.04, _dp - 0.04)
				elif stocked == "boxes" or rng.randf() < 0.6:
					_patty_box(x, x + w, y + 0.002, y + minf(room, rng.randf_range(0.18, 0.36)), 0.03, _dp - 0.03)
				else:
					_kitchen_goods(x, x + w, y + 0.002, room, 0.04, _dp - 0.04)
			x += w + 0.02


func _mf_boxstack() -> void:
	var y := 0.0
	if _opt("pallet", false):
		var c := Color(0.68, 0.52, 0.34, K.BARN / 255.0)
		for q in 5:
			box(0, _w, 0.10, 0.125, _dp * q / 5.0 + 0.02, _dp * (q + 1) / 5.0 - 0.02, c)
		for x: float in [0.0, _w * 0.5 - 0.04, _w - 0.08]:
			box(x, x + 0.08, 0.0, 0.10, 0.02, _dp - 0.02, c)
		y = 0.125
	var n := maxi(1, roundi(_w / 0.5))
	var deep := maxi(1, roundi(_dp / 0.5))
	while y < _h - 0.12:
		var h := minf(rng.randf_range(0.20, 0.34), _h - y)
		for q in n:
			for r in deep:
				if y > _h * 0.6 and rng.randf() < 0.25:
					continue
				var o := rng.randf_range(-0.01, 0.01)
				_patty_box(_w * q / n + 0.012 + o, _w * (q + 1) / n - 0.012 + o, y, y + h - 0.003, _dp * r / deep + 0.012, _dp * (r + 1) / deep - 0.012)
		y += h


## Bags of syrup in boxes, and the pumps that send it to the fountain.
func _mf_syrup() -> void:
	for p in _corners(0.02):
		box(p.x - 0.015, p.x + 0.015, 0.0, _h, p.y - 0.015, p.y + 0.015, DARK_STEEL, SIDES | TOP)
	for q in 4:
		var y := 0.12 + 0.36 * q
		box(0, _w, y - 0.02, y, 0, _dp, DARK_STEEL)
		var n := int(_w / 0.32)
		for k in n:
			var a := _w * k / n + 0.02
			var b := _w * (k + 1) / n - 0.02
			thing("syrup_box")
			box(a, b, y, y + 0.27, 0.04, _dp - 0.02, Color(0.86, 0.84, 0.80, K.CARDBOARD / 255.0), ALL)
			box(a + 0.03, b - 0.03, y + 0.09, y + 0.21, _dp - 0.02, _dp - 0.016, _tone(TOYS[(q * 3 + k) % TOYS.size()], K.PAINT), FRONT)
			done()
			detail(true)
			rod(Vector3((a + b) * 0.5, y + 0.05, _dp - 0.02), Vector3((a + b) * 0.5, y + 0.05, _dp + 0.03), 0.016, BLACK, 6)
			bar([Vector3((a + b) * 0.5, y + 0.05, _dp + 0.03), Vector3(b + 0.015, y + 0.14, _dp + 0.025), Vector3(b + 0.015, _h - 0.05, _dp - 0.005)], 0.007, Color(0.72, 0.20, 0.16, K.PLASTIC / 255.0), 4)
			detail(false)


func _mf_gas() -> void:
	var n := int(_w / 0.26)
	for q in n:
		var x := _w * (q + 0.5) / n
		thing("gas_cylinder")
		var c := _tone(St.pick(rng, [Color(0.55, 0.57, 0.58), Color(0.24, 0.42, 0.34), Color(0.62, 0.62, 0.60)]), K.ENAMEL)
		turned(x, _dp * 0.5, [Vector2(0.11, 0.0), Vector2(0.115, 0.05), Vector2(0.115, _h - 0.30), Vector2(0.07, _h - 0.18), Vector2(0.035, _h - 0.14), Vector2(0.03, _h - 0.05), Vector2(0.0, _h - 0.05)], 14, c)
		detail(true)
		rod(Vector3(x - 0.05, _h - 0.06, _dp * 0.5), Vector3(x + 0.05, _h - 0.06, _dp * 0.5), 0.016, St.BRASS, 6)
		detail(false)
		done()
	bar([Vector3(0, _h * 0.62, 0.02), Vector3(0.02, _h * 0.62, _dp * 0.9), Vector3(_w - 0.02, _h * 0.62, _dp * 0.9), Vector3(_w, _h * 0.62, 0.02)], 0.006, STEEL, 4)


func _mf_crates() -> void:
	var milk: bool = _opt("milk", false)
	var h := 0.28 if milk else 0.16
	var c: Color = _tone(St.pick(rng, [Color(0.72, 0.14, 0.12), Color(0.18, 0.34, 0.62), Color(0.28, 0.28, 0.30), Color(0.86, 0.66, 0.16)]), K.PEBBLED)
	for q in maxi(1, int(_h / h)):
		var y := h * q
		thing(("milk_crate" if milk else "bread_crate"))
		for e: Array in [[0.0, _w, 0.0, 0.02], [0.0, _w, _dp - 0.02, _dp], [0.0, 0.02, 0.0, _dp], [_w - 0.02, _w, 0.0, _dp]]:
			box(e[0], e[1], y, y + h * 0.42, e[2], e[3], c)
			box(e[0], e[1], y + h * 0.82, y + h - 0.004, e[2], e[3], c)
		for p in _corners(0.02):
			box(p.x - 0.02, p.x + 0.02, y, y + h - 0.004, p.y - 0.02, p.y + 0.02, c, SIDES)
		if milk:
			box(0.02, _w - 0.02, y + 0.01, y + 0.235, 0.02, _dp - 0.02, Color(0.88, 0.90, 0.92, K.PLASTIC / 255.0))
		else:
			soft(0.03, _w - 0.03, y + 0.01, y + 0.12, 0.03, _dp - 0.03, 0.03, BUN)
		done()


func _mf_handtruck() -> void:
	for x: float in [0.09, _w - 0.09]:
		bar([Vector3(x, 0.10, _dp * 0.55), Vector3(x, _h - 0.08, 0.06), Vector3(lerpf(x, _w * 0.5, 0.5), _h, 0.02)], 0.016, RED, 7)
		inside(Transform3D(Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK), Vector3(x - 0.09 if x < 0.2 else x + 0.03, 0.12, _dp * 0.42)), func():
			turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.12, 0.06), Vector2(0.0, 0.06)], 14, BLACK))
	rod(Vector3(_w * 0.25, _h - 0.02, 0.03), Vector3(_w * 0.75, _h - 0.02, 0.03), 0.016, BLACK, 7)
	for q in 3:
		var f := 0.25 + 0.25 * q
		rod(Vector3(0.09, lerpf(0.10, _h - 0.08, f), lerpf(_dp * 0.55, 0.06, f)), Vector3(_w - 0.09, lerpf(0.10, _h - 0.08, f), lerpf(_dp * 0.55, 0.06, f)), 0.010, RED, 6)
	box(0.06, _w - 0.06, 0.012, 0.024, _dp * 0.55, _dp, DARK_STEEL)


func _mf_mop() -> void:
	soft(0, _w, 0.07, 0.36, 0.04, _dp, 0.03, YELLOW)
	soft(0.04, _w - 0.04, 0.34, 0.50, 0.04, _dp * 0.5, 0.02, YELLOW)
	for p in _corners(0.07):
		_ball(Vector3(p.x, 0.035, p.y), 0.035, BLACK)
	flat(0.03, _w - 0.03, _dp * 0.5, _dp - 0.03, 0.362, Color(0.42, 0.44, 0.40, K.ENAMEL / 255.0))
	rod(Vector3(_w * 0.5, 0.30, _dp * 0.6), Vector3(_w * 0.62, _h, 0.03), 0.013, Color(0.72, 0.56, 0.36, K.OAK / 255.0), 6)


func _mf_wetfloor() -> void:
	for s in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * s) * Basis(Vector3.RIGHT, -0.22), Vector3(_w * 0.5, 0.0, _dp * (0.92 if s == 0 else 0.08))), func():
			soft(-_w * 0.5, _w * 0.5, 0.0, _h, -0.008, 0.008, 0.004, YELLOW)
			box(-0.06, 0.06, _h * 0.35, _h * 0.42, 0.008, 0.010, BLACK, FRONT)
			box(-0.09, 0.09, _h * 0.52, _h * 0.57, 0.008, 0.010, BLACK, FRONT)
			box(-0.09, 0.09, _h * 0.64, _h * 0.69, 0.008, 0.010, BLACK, FRONT))


# ------------------------------------------------------------------ restrooms

func _mf_stall() -> void:
	var c: Color = St.pick(rng, [_t("main"), Color(0.52, 0.54, 0.56, K.PLASTIC / 255.0), Color(0.74, 0.66, 0.52, K.PLASTIC / 255.0), Color(0.68, 0.69, 0.70, K.BRUSHED / 255.0)])
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.28, _h - 0.05, 0.0, _dp - 0.03, c)
	for x: float in [0.0, _w - 0.14]:
		box(x, x + 0.14, 0.0, _h, _dp - 0.04, _dp - 0.01, c)
	box(0.145, _w - 0.145, 0.28, _h - 0.05, _dp - 0.035, _dp - 0.015, c)
	box(0.0, _w, _h - 0.03, _h, _dp - 0.05, _dp, STEEL)
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5 - 0.21, 0.0, 0.0)), func():
		var w := _w
		var d := _dp
		_w = 0.42
		_dp = 0.68
		_toilet()
		_w = w
		_dp = d)
	detail(true)
	soft(_w - 0.25, _w - 0.18, 1.0, 1.05, _dp - 0.015, _dp, 0.008, STEEL)
	turned(0.09, 0.62, [Vector2(0.0, 0.60), Vector2(0.055, 0.60), Vector2(0.055, 0.70), Vector2(0.0, 0.70)], 10, WHITE)
	detail(false)


func _mf_urinal() -> void:
	soft(0, _w, 0.50, _h, 0, 0.14, 0.05, St.PORCELAIN)
	soft(0.0, _w, 0.42, 0.72, 0.02, _dp, 0.08, St.PORCELAIN)
	soft(0.06, _w - 0.06, 0.62, _h - 0.10, 0.13, 0.145, 0.006, St.PORCELAIN.darkened(0.12))
	detail(true)
	rod(Vector3(_w * 0.5, _h, 0.06), Vector3(_w * 0.5, _h + 0.18, 0.06), 0.014, St.CHROME, 6)
	soft(_w * 0.5 - 0.04, _w * 0.5 + 0.04, _h + 0.10, _h + 0.17, 0.03, 0.12, 0.012, St.CHROME)
	detail(false)


func _mf_washstand() -> void:
	_cabinet(0, _w, _h - 0.16, _dp - 0.05, _t("wood"), 2)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, _t("table") if int(_l.get("theme", 0)) % 4 == 1 else WHITE)
	box(0, _w, _h - 0.17, _h - 0.05, 0, _dp - 0.02, _t("wood"), ALL)
	turned(_w * 0.5, _dp * 0.54, [Vector2(0.20, _h + 0.001), Vector2(0.17, _h + 0.004), Vector2(0.0, _h - 0.0)], 16, St.PORCELAIN.darkened(0.15), 1.0, 0.75)
	detail(true)
	bar([Vector3(_w * 0.5, _h, 0.07), Vector3(_w * 0.5, _h + 0.13, 0.07), Vector3(_w * 0.5, _h + 0.13, 0.18), Vector3(_w * 0.5, _h + 0.09, 0.20)], 0.012, St.CHROME, 6)
	soft(_w - 0.14, _w - 0.06, _h, _h + 0.15, 0.06, 0.13, 0.012, _tone(Color(0.92, 0.62, 0.72), K.PLASTIC))
	detail(false)


func _mf_towels() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.02, STEEL)
	detail(true)
	box(0.05, _w - 0.05, _h * 0.46, _h * 0.50, _dp, _dp + 0.003, BLACK)
	box(_w * 0.5 - 0.09, _w * 0.5 + 0.09, _h * 0.34, _h * 0.47, _dp * 0.6, _dp + 0.03, PAPER, FRONT | BOTTOM)
	box(0.05, _w - 0.05, 0.03, _h * 0.30, _dp, _dp + 0.003, DARK_STEEL)
	detail(false)


func _mf_dryer() -> void:
	soft(0, _w, 0.03, _h, 0, _dp, 0.05, WHITE)
	soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.0, 0.06, _dp * 0.4, _dp * 0.8, 0.012, St.CHROME)


func _mf_changing() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.025, Color(0.74, 0.74, 0.72, K.PEBBLED / 255.0))
	detail(true)
	print_front(_w * 0.5 - 0.12, _w * 0.5 + 0.12, 0.16, 0.40, _dp + 0.002, print_of(K.MF_FACE))
	soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.07, _h - 0.03, _dp, _dp + 0.02, 0.008, DARK_STEEL)
	detail(false)


func _mf_mirror() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, STEEL)
	front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp - 0.008, MIRROR)
