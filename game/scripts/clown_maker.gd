class_name ClownMaker
extends SpeedballMaker
## Builds the designs of FurnitureClown, and McFatMaker's in Clown Bitch's colors: with `brand` CLOWN red
## and yellow come out as pink and teal, and every McFatface sign as Clown Bitch's.

const PINK := Color(0.86, 0.15, 0.45, K.ENAMEL / 255.0)
const TEAL := Color(0.09, 0.58, 0.58, K.ENAMEL / 255.0)
const PLUM := Color(0.24, 0.10, 0.26, K.ENAMEL / 255.0)
const CHALK := Color(0.96, 0.92, 0.86, K.ENAMEL / 255.0)
const GOLD := Color(0.92, 0.68, 0.20, K.ENAMEL / 255.0)
const CURLS := Color(0.12, 0.66, 0.64, K.PEBBLED / 255.0)
const NOSE := Color(0.86, 0.10, 0.13, K.ENAMEL / 255.0)
const BULB := Color(1, 1, 1, K.AM_LAMP / 255.0)
const PARTY := [Color(0.86, 0.15, 0.45), Color(0.09, 0.58, 0.58), Color(0.94, 0.74, 0.22), Color(0.42, 0.26, 0.66), Color(0.90, 0.44, 0.14), Color(0.34, 0.66, 0.26)]

## McFatface's textures and what Clown Bitch has instead.
const SIGNS := {K.MF_FACE: K.CB_FACE, K.MF_NAME_A: K.CB_NAME_A, K.MF_NAME_B: K.CB_NAME_B, K.MF_MENU_A: K.CB_MENU_A, K.MF_MENU_B: K.CB_MENU_B, K.MF_MENU_C: K.CB_MENU_C,
	K.MF_MENU_D: K.CB_MENU_D, K.MF_KIOSK: K.CB_KIOSK, K.MF_DRIVE: K.CB_DRIVE, K.MF_THRU: K.CB_THRU, K.MF_BOARD: K.CB_BOARD, K.MF_POSTER_A: K.CB_POSTER_A,
	K.MF_POSTER_B: K.CB_POSTER_B, K.MF_POSTER_C: K.CB_POSTER_C, K.MF_GRILL: K.CB_GRILL, K.MF_BURGERS: K.CB_BURGERS, K.MF_FOUNTAIN: K.CB_FOUNTAIN, K.MF_TILL: K.CB_TILL,
	K.MF_TRAY: K.CB_TRAY, K.MF_THANKS: K.CB_THANKS, K.MF_MURAL: K.CB_MURAL, K.MF_CUPS: K.CB_CUPS, K.MF_BOXES: K.CB_BOXES}
const COATS := [[RED, PINK], [YELLOW, TEAL]]

## Colours of a restaurant, as in McFatMaker.THEMES, per style of ClownExterior.
const LOOKS := [
	{"main": Color(0.82, 0.16, 0.44, K.PLASTIC / 255.0), "second": Color(0.95, 0.90, 0.82, K.PLASTIC / 255.0), "seat": Color(0.80, 0.16, 0.42, K.TUFTED / 255.0),
		"seat2": Color(0.10, 0.56, 0.56, K.PEBBLED / 255.0), "table": Color(0.93, 0.90, 0.85, K.FORMICA / 255.0), "wood": Color(0.90, 0.72, 0.36, K.OAK / 255.0), "metal": Color(0.82, 0.64, 0.24, K.STEEL / 255.0)},
	{"main": Color(0.28, 0.14, 0.31, K.PLASTIC / 255.0), "second": Color(0.86, 0.18, 0.47, K.PLASTIC / 255.0), "seat": Color(0.34, 0.20, 0.38, K.LEATHER / 255.0),
		"seat2": Color(0.84, 0.18, 0.46, K.PEBBLED / 255.0), "table": Color(0.76, 0.66, 0.54, K.OAK / 255.0), "wood": Color(0.56, 0.42, 0.32, K.WALNUT / 255.0), "metal": Color(0.14, 0.12, 0.15, K.STEEL / 255.0)},
	{"main": Color(0.10, 0.54, 0.54, K.ENAMEL / 255.0), "second": Color(0.94, 0.92, 0.88, K.ENAMEL / 255.0), "seat": Color(0.10, 0.50, 0.50, K.TUFTED / 255.0),
		"seat2": Color(0.92, 0.70, 0.24, K.PEBBLED / 255.0), "table": Color(0.94, 0.84, 0.86, K.FORMICA / 255.0), "wood": Color(0.94, 0.92, 0.88, K.ENAMEL / 255.0), "metal": Color(0.78, 0.79, 0.80, K.ENAMEL / 255.0)},
	{"main": Color(0.62, 0.16, 0.36, K.PLASTIC / 255.0), "second": Color(0.90, 0.68, 0.24, K.PLASTIC / 255.0), "seat": Color(0.44, 0.22, 0.48, K.LEATHER / 255.0),
		"seat2": Color(0.70, 0.22, 0.40, K.PEBBLED / 255.0), "table": Color(0.60, 0.42, 0.27, K.WALNUT / 255.0), "wood": Color(0.48, 0.31, 0.20, K.WALNUT / 255.0), "metal": Color(0.16, 0.14, 0.14, K.STEEL / 255.0)},
]

var _coated := {}               ## colors looked up so far


func dye(col: Color) -> Color:
	if brand != McFatface.CLOWN:
		return super(col)
	if _coated.has(col):
		return _coated[col]
	var out := col
	var layer := roundi(col.a * 255.0)
	if SIGNS.has(layer):
		out = print_of(SIGNS[layer])
	else:
		for d: Array in COATS:
			var from: Color = d[0]
			var k := maxf(col.r, maxf(col.g, col.b)) / maxf(from.r, maxf(from.g, from.b))
			if absf(from.r * k - col.r) + absf(from.g * k - col.g) + absf(from.b * k - col.b) < 0.02 * k:
				out = Color(clampf(d[1].r * k, 0, 1), clampf(d[1].g * k, 0, 1), clampf(d[1].b * k, 0, 1), col.a)
				break
	_coated[col] = out
	return out


func make(design: Dictionary, size: Vector3, look: Dictionary, where: Transform3D, seed_: int) -> void:
	if not look.has("brand") and String(design.id).begins_with("c_"):
		look = look.duplicate()
		look["brand"] = McFatface.CLOWN
	super(design, size, look, where, seed_)


func _t(key: String) -> Color:
	return LOOKS[int(_l.get("theme", 0)) % LOOKS.size()][key] if brand == McFatface.CLOWN else super(key)


## There are so many of them in here (curls, bulbs, noses) that they have to be simple.
func _ball(p: Vector3, r: float, c: Color) -> void:
	if brand != McFatface.CLOWN:
		super(p, r, c)
		return
	turned(p.x, p.z, [Vector2(0.0, p.y - r), Vector2(r * 0.87, p.y - r * 0.5), Vector2(r * 0.87, p.y + r * 0.5), Vector2(0.0, p.y + r)], 5 if r < 0.08 else 6, c)


# ------------------------------------------------------------------ the lady herself

func _party(q := -1) -> Color:
	return Color(PARTY[(rng.randi() if q < 0 else q) % PARTY.size()], K.PLASTIC / 255.0)


## Her head, r: half its width; it looks along z. mouth: a hole, for bins and loudspeakers.
func clown_head(c: Vector3, r: float, mouth := false) -> void:
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r), c), func():
		turned(0.0, 0.0, [Vector2(0.0, -1.10), Vector2(0.55, -0.98), Vector2(0.90, -0.55), Vector2(1.0, 0.0), Vector2(0.88, 0.55), Vector2(0.52, 0.96), Vector2(0.0, 1.08)], 13, CHALK, 1.0, 0.92)
		for sx: float in [-1.0, 1.0]:
			for p: Vector3 in [Vector3(1.05, -0.35, -0.05), Vector3(1.28, 0.05, -0.05), Vector3(1.12, 0.50, -0.05), Vector3(0.76, 0.82, -0.12), Vector3(0.98, 0.10, -0.50)]:
				_ball(Vector3(p.x * sx, p.y, p.z), 0.40, CURLS)
			# Eyes at half mast, over a diamond of paint.
			for q in 2:
				var y0 := 0.16
				var y1 := 0.70 if q == 0 else -0.30
				quad(Vector3(sx * 0.36 - 0.20, y0, 0.86), Vector3(sx * 0.36 + 0.20, y0, 0.86), Vector3(sx * 0.36, y1, 0.80 if q == 0 else 0.90), Vector3(sx * 0.36, y1, 0.80 if q == 0 else 0.90), Vector3.BACK,
					TEAL if sx < 0.0 else PINK, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.05, 0.1), Vector2(0.05, 0.1))
			_ball(Vector3(sx * 0.36, 0.17, 0.80), 0.18, WHITE)
			_ball(Vector3(sx * 0.36 + 0.05, 0.14, 0.94), 0.075, BLACK)
			soft(sx * 0.36 - 0.20, sx * 0.36 + 0.20, 0.20, 0.38, 0.72, 1.01, 0.08, PLUM)
		# One eyebrow has left.
		bar([Vector3(-0.60, 0.50, 0.80), Vector3(-0.16, 0.44, 0.94)], 0.045, PLUM, 4)
		bar([Vector3(0.14, 0.60, 0.88), Vector3(0.38, 0.84, 0.72), Vector3(0.62, 0.70, 0.68)], 0.045, PLUM, 4)
		_ball(Vector3(0.0, -0.08, 1.0), 0.20, NOSE)
		if mouth:
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.52, 0.66)), func():
				turned(0.0, 0.0, [Vector2(0.44, 0.0), Vector2(0.46, 0.22), Vector2(0.32, 0.26)], 11, PINK, 1.15, 0.72)
				turned(0.0, 0.0, [Vector2(0.33, 0.235), Vector2(0.0, 0.235)], 11, BLACK, 1.15, 0.72))
		else:
			bar([Vector3(-0.46, -0.38, 0.78), Vector3(-0.22, -0.56, 0.84), Vector3(0.10, -0.60, 0.86), Vector3(0.40, -0.46, 0.80), Vector3(0.58, -0.22, 0.74)], 0.075, PINK, 5)
		# A hat for a much smaller clown.
		inside(Transform3D(Basis(Vector3.BACK, -0.28), Vector3(0.24, 0.90, 0.10)), func():
			turned(0.0, 0.0, [Vector2(0.40, 0.0), Vector2(0.27, 0.32), Vector2(0.14, 0.64), Vector2(0.0, 0.95)], 8, PLUM)
			turned(0.0, 0.0, [Vector2(0.305, 0.25), Vector2(0.255, 0.38)], 8, GOLD)
			_ball(Vector3(0.0, 0.98, 0.0), 0.12, CHALK)))


func mascot(x: float, z: float, h: float, sitting := false) -> void:
	if brand != McFatface.CLOWN:
		super(x, z, h, sitting)
		return
	var stripes := K.of(K.CB_STRIPES, WHITE)
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (h / 1.92)), Vector3(x, 0.0, z)), func():
		var up := -0.36 if sitting else 0.0
		for sx: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 0.17, 0.0, 0.40) if sitting else Vector3(sx * 0.17, 0.0, 0.0)
			if sitting:
				rod(Vector3(sx * 0.13, 0.52, 0.04), Vector3(sx * 0.17, 0.50, 0.40), 0.10, stripes, 10)
				rod(Vector3(sx * 0.17, 0.50, 0.40), Vector3(sx * 0.17, 0.10, 0.42), 0.09, stripes, 10)
			else:
				turned(sx * 0.15, 0.0, [Vector2(0.14, 0.09), Vector2(0.13, 0.35), Vector2(0.12, 0.80)], 11, stripes)
			# Shoes for somebody else.
			soft(foot.x - 0.10, foot.x + 0.10, 0.0, 0.13, foot.z - 0.12, foot.z + 0.40, 0.06, GOLD)
			_ball(Vector3(foot.x, 0.10, foot.z + 0.32), 0.115, GOLD)
			# One hand on the hip, the other one: talk to it.
			var shoulder := Vector3(sx * 0.21, 1.24 + up, 0.0)
			var elbow := Vector3(sx * 0.50, 1.02 + up, 0.02) if sx < 0.0 else Vector3(sx * 0.44, 1.08 + up, 0.10)
			var hand := Vector3(sx * 0.25, 0.86 + up, 0.10) if sx < 0.0 else Vector3(sx * 0.42, 1.40 + up, 0.24)
			bar([shoulder, elbow, hand], 0.062, TEAL, 8)
			_ball(elbow, 0.064, TEAL)
			_ball(hand, 0.082, CHALK)
			if sx > 0.0:
				for q in 4:
					rod(hand + Vector3(-0.045 + 0.03 * q, 0.05, 0.0), hand + Vector3(-0.06 + 0.04 * q, 0.15, 0.0), 0.016, CHALK, 5))
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (h / 1.92)), Vector3(x, -0.36 * h / 1.92 if sitting else 0.0, z)), func():
		turned(0.0, 0.0, [Vector2(0.20, 0.74), Vector2(0.27, 0.84), Vector2(0.27, 1.00), Vector2(0.24, 1.18), Vector2(0.12, 1.31), Vector2(0.0, 1.32)], 16, PINK, 1.0, 0.80)
		for q in 3:
			_ball(Vector3(0.0, 0.88 + 0.13 * q, 0.215 - 0.012 * q), 0.038, GOLD)
		turned(0.0, 0.0, [Vector2(0.10, 1.28), Vector2(0.27, 1.27), Vector2(0.29, 1.32), Vector2(0.12, 1.36)], 14, CHALK)
		for q in 10:
			_ball(Vector3(cos(TAU * q / 10.0) * 0.26, 1.30, sin(TAU * q / 10.0) * 0.24), 0.055, CHALK if q % 2 else TEAL)
		clown_head(Vector3(0.0, 1.53, 0.02), 0.185))


# ------------------------------------------------------------------ the counter

## The front of something in canvas stripes or harlequin, under a scalloped edge.
func _circus_front(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	front(x0, x1, y0, y1, z, K.of(K.CB_DIAMOND if int(_l.get("theme", 0)) % 4 == 2 else K.CB_STRIPES, WHITE))
	var n := maxi(2, roundi((x1 - x0) / 0.15))
	detail(true)
	for q in n:
		var c := (x0 + (x1 - x0) * (q + 0.5) / n)
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c, y1, z)), func():
			turned(0.0, 0.0, [Vector2((x1 - x0) / n * 0.5, 0.0), Vector2((x1 - x0) / n * 0.5, 0.008), Vector2(0.0, 0.009)], 10, GOLD if q % 2 else TEAL))
	detail(false)


func _cb_counter() -> void:
	var z1 := _dp - 0.05
	box(0, _w, 0.10, _h - 0.04, 0, z1, _t("main"), ALL & ~TOP)
	box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES)
	_circus_front(0.0, _w, 0.12, _h - 0.14, z1 + 0.003)
	soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, _t("table"))
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.5), AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
		_container(parts[1], 1.0 - float(_opt("share", 0.5)), AABB(Vector3(0.06, _h, 0.06), Vector3(_w - 0.12, 0.40, _dp - 0.12)))
	var x := _w * 0.5
	if _opt("till", false):
		soft(x - 0.17, x + 0.17, _h, _h + 0.07, 0.12, 0.44, 0.012, PLUM)
		inside(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.35), Vector3(x, _h + 0.07, 0.24)), func():
			soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, PLUM)
			print_front(-0.155, 0.155, 0.015, 0.255, 0.002, print_of(K.CB_TILL)))
		detail(true)
		box(x - 0.045, x + 0.045, _h + 0.10, _h + 0.20, 0.36, 0.38, SCREEN)
		# A bell. Don't.
		turned(x + 0.34, 0.46, [Vector2(0.05, _h), Vector2(0.05, _h + 0.012), Vector2(0.042, _h + 0.04), Vector2(0.0, _h + 0.055)], 10, St.BRASS)
		detail(false)
		return
	match String(_opt("top", "")):
		"horns", "pies":
			var pies: bool = _d.top == "pies"
			_glass_case(0.06, _w - 0.06, _h, _h + 0.38, 0.08, _dp - 0.10)
			detail(true)
			for q in 2:
				var a := 0.16
				while a < _w - 0.14:
					if pies:
						_pie(a + 0.02, _h + 0.03 + 0.18 * q, _dp * 0.45, 0.09)
						a += 0.21
					else:
						_horn(a, _h + 0.08 + 0.18 * q, _dp * 0.40)
						a += 0.13
			detail(false)
		_:
			for k in rng.randi_range(0, 2):
				_tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.randf_range(-0.2, 0.2))


func _glass_case(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	box(x0, x1, y0, y0 + 0.03, z0, z1, PLUM)
	box(x0, x1, y1 - 0.02, y1, z0, z1, PINK)
	box(x0, x1, y0, y1, z0, z0 + 0.012, _t("wood"))
	box(x0, x1, (y0 + y1) * 0.5 - 0.005, (y0 + y1) * 0.5 + 0.005, z0, z1 - 0.01, GLASS)
	for p: Vector2 in [Vector2(x0, z1), Vector2(x1, z1), Vector2(x0, z0), Vector2(x1, z0)]:
		rod(Vector3(p.x, y0, p.y), Vector3(p.x, y1, p.y), 0.009, St.BRASS, 5)


## A pie of whipped cream, to be thrown.
func _pie(x: float, y: float, z: float, r: float) -> void:
	thing("cream_pie")
	turned(x, z, [Vector2(r * 0.75, y), Vector2(r, y + r * 0.30), Vector2(r * 1.05, y + r * 0.32)], 8, STEEL)
	turned(x, z, [Vector2(r * 0.96, y + r * 0.30), Vector2(r * 0.80, y + r * 0.60), Vector2(r * 0.35, y + r * 0.85), Vector2(0.0, y + r * 1.05)], 8, CHALK)
	done()


## A horn with a rubber ball, to be honked.
func _horn(x: float, y: float, z: float) -> void:
	thing("clown_horn")
	_ball(Vector3(x, y, z - 0.08), 0.035, _party())
	rod(Vector3(x, y, z - 0.05), Vector3(x, y, z + 0.04), 0.012, St.BRASS, 6)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, z + 0.03)), func(): turned(0.0, 0.0, [Vector2(0.012, 0.0), Vector2(0.022, 0.05), Vector2(0.048, 0.09)], 7, St.BRASS))
	done()


func _cb_frost() -> void:
	_cabinet(0, _w, 0.90, _dp, STEEL, 1)
	soft(0.02, _w - 0.02, 0.90, _h - 0.22, 0.02, _dp * 0.74, 0.02, STEEL)
	soft(0.0, _w, _h - 0.22, _h, 0.0, _dp * 0.80, 0.03, TEAL)
	print_front(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.21, _h - 0.01, _dp * 0.80 + 0.002, print_of(K.CB_FACE))
	print_front(0.10, _w - 0.10, 1.16, minf(1.16 + _w - 0.20, _h - 0.24), _dp * 0.74 + 0.002, print_of(K.CB_POSTER_C))
	soft(0.04, _w - 0.04, 0.90, 0.94, _dp * 0.5, _dp * 0.98, 0.008, DARK_STEEL)
	detail(true)
	for q in 2:
		var x := _w * (0.32 + 0.36 * q)
		box(x - 0.045, x + 0.045, 1.07, 1.17, _dp * 0.70, _dp * 0.86, STEEL)
		rod(Vector3(x, 1.07, _dp * 0.80), Vector3(x, 1.03, _dp * 0.80), 0.018, DARK_STEEL, 7)
		rod(Vector3(x, 1.14, _dp * 0.86), Vector3(x, 1.20, _dp * 0.94), 0.010, NOSE, 5)
		if rng.randf() < 0.6:
			_frostbitch(x, 0.94, _dp * 0.80)
	detail(false)


func _frostbitch(x: float, y: float, z: float) -> void:
	thing("frozen_dessert")
	turned(x, z, [Vector2(0.026, y), Vector2(0.038, y + 0.08)], 8, TEAL)
	turned(x, z, [Vector2(0.040, y + 0.08), Vector2(0.030, y + 0.105), Vector2(0.0, y + 0.14)], 8, Color(0.46, 0.29, 0.20, K.PLASTIC / 255.0))
	done()


## Wells of chili, their lids, and a tower of cups.
func _cb_chili() -> void:
	_cabinet(0, _w, _h - 0.04, _dp, STEEL, 2)
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, STEEL)
	var n := 2 if _w < 1.1 else 3
	for q in n:
		var x := 0.20 + (_w - 0.52) * q / maxf(1.0, n - 1)
		turned(x, _dp * 0.46, [Vector2(0.155, _h), Vector2(0.155, _h + 0.12), Vector2(0.165, _h + 0.13), Vector2(0.140, _h + 0.13)], 14, STEEL)
		if q == 1 and n > 1:
			turned(x, _dp * 0.46, [Vector2(0.15, _h + 0.13), Vector2(0.10, _h + 0.17), Vector2(0.0, _h + 0.18)], 14, STEEL)
			_ball(Vector3(x, _h + 0.195, _dp * 0.46), 0.02, BLACK)
		else:
			turned(x, _dp * 0.46, [Vector2(0.142, _h + 0.10), Vector2(0.0, _h + 0.10)], 14, Color(0.44, 0.12, 0.07, K.QUILT / 255.0))
			detail(true)
			rod(Vector3(x + 0.03, _h + 0.08, _dp * 0.5), Vector3(x + 0.13, _h + 0.34, _dp * 0.62), 0.009, STEEL, 5)
			detail(false)
	detail(true)
	thing("cup_stack")
	for k in 8:
		turned(_w - 0.10, _dp * 0.5, [Vector2(0.040, _h + 0.028 * k), Vector2(0.052, _h + 0.028 * k + 0.05)], 9, PINK if k % 2 else CHALK)
	done()
	detail(false)
	box(0.05, _w - 0.05, _h + 0.0, _h + 0.34, 0.0, 0.02, STEEL)


func _cb_spudoven() -> void:
	_container("oven", 0.6, AABB(Vector3(0, 0.82, 0), Vector3(_w, _h - 0.82, _dp)))
	_container("cupboard", 0.4, AABB(Vector3.ZERO, Vector3(_w, 0.80, _dp)))
	_cabinet(0, _w, 0.80, _dp, STEEL, 2)
	soft(0, _w, 0.80, _h, 0, _dp - 0.03, 0.02, DARK_STEEL)
	print_front(0.07, _w - 0.07, 0.88, _h - 0.16, _dp - 0.028, print_of(K.CB_POTATO))
	for e: Array in [[0.03, 0.07, 0.84, _h - 0.12], [_w - 0.07, _w - 0.03, 0.84, _h - 0.12], [0.03, _w - 0.03, 0.84, 0.88], [0.03, _w - 0.03, _h - 0.16, _h - 0.12]]:
		box(e[0], e[1], e[2], e[3], _dp - 0.03, _dp - 0.005, STEEL)
	detail(true)
	rod(Vector3(0.10, _h - 0.20, _dp + 0.01), Vector3(_w - 0.10, _h - 0.20, _dp + 0.01), 0.012, STEEL, 6)
	for q in 3:
		_ball(Vector3(_w * (0.3 + 0.2 * q), _h - 0.06, _dp - 0.03), 0.02, [NOSE, GOLD, BLACK][q])
	detail(false)


# ------------------------------------------------------------------ for customers

## An island with pans on ice, a roof of glass over them, and nobody watching.
func _cb_saladbar() -> void:
	_container("cupboards", 0.7, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_container("salad pans", 0.3, AABB(Vector3(0.05, _h, 0.05), Vector3(_w - 0.10, 0.45, _dp - 0.10)))
	box(0.04, _w - 0.04, 0.0, 0.10, 0.04, _dp - 0.04, BLACK, SIDES)
	box(0, _w, 0.10, _h - 0.06, 0, _dp, _t("main"), SIDES)
	_circus_front(0.0, _w, 0.12, _h - 0.12, _dp + 0.003)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w, 0, _dp)), func(): _circus_front(0.0, _w, 0.12, _h - 0.12, _dp + 0.003))
	soft(-0.03, _w + 0.03, _h - 0.06, _h, -0.03, _dp + 0.03, 0.02, _t("table"))
	var n := roundi((_w - 0.16) / (_dp - 0.24))
	for q in n:
		print_top(lerpf(0.08, _w - 0.08, float(q) / n) + 0.01, lerpf(0.08, _w - 0.08, float(q + 1) / n) - 0.01, 0.12, _dp - 0.12, _h + 0.003, print_of(K.CB_SALAD))
	# Posts, and a striped roof.
	for p in _corners(0.05):
		rod(Vector3(p.x, _h, p.y), Vector3(p.x, _h + 0.46, p.y), 0.016, St.BRASS, 7)
	box(0.0, _w, _h + 0.46, _h + 0.49, 0.0, _dp, K.of(K.CB_STRIPES, WHITE))
	for e: Array in [[_dp + 0.005, 0.0], [-0.013, 0.0]]:
		front(0.0, _w, _h + 0.38, _h + 0.49, e[0], K.of(K.CB_STRIPES, WHITE))
	detail(true)
	for k in 6:
		soft(_w - 0.02, _w + 0.0, _h + 0.02, _h + 0.03, 0.1, 0.2, 0.004, CHALK)
	for q in 3:
		var x := _w * (0.2 + 0.3 * q)
		rod(Vector3(x, _h + 0.02, _dp * 0.6), Vector3(x + 0.06, _h + 0.10, _dp * 0.95), 0.007, STEEL, 4)
	detail(false)


## Her mouth is where it goes.
func _cb_bin() -> void:
	var n: int = _opt("doors", 1)
	for q in n:
		var w := _w / n
		var c := TEAL if (q + int(_l.get("theme", 0))) % 2 == 0 else PINK
		inside(Transform3D(Basis.IDENTITY, Vector3(w * q, 0, 0)), func():
			box(0.02, w - 0.02, 0.0, 0.08, 0.04, _dp - 0.05, BLACK, SIDES)
			soft(0.0, w, 0.08, 0.72, 0.0, _dp - 0.02, 0.05, c)
			print_front(0.07, w - 0.07, 0.12, 0.12 + w - 0.14, _dp - 0.018, print_of(K.CB_THANKS))
			# A ruff, then the head.
			for k in 7:
				_ball(Vector3(w * (0.08 + 0.14 * k), 0.75, _dp * 0.62), w * 0.095, CHALK if k % 2 else GOLD)
			soft(0.03, w - 0.03, 0.70, 0.78, 0.03, _dp - 0.06, 0.03, CHALK)
			clown_head(Vector3(w * 0.5, 1.03, _dp * 0.44), w * 0.36, true))
	for q in (_opt("parts", []) as Array).size():
		_container(_d.parts[q], 0.5, AABB(Vector3(_w * q * 0.5, 0, 0), Vector3(_w * 0.5, _h, _dp)))


func _cb_booth() -> void:
	var type: String = _opt("type", "tufted")
	var bench := 0.52
	for s in 2:
		inside(Transform3D.IDENTITY if s == 0 else Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3(_w, 0, _dp)), _circus_bench.bind(type, 0.45, bench))
	var x0 := bench + 0.06
	var x1 := _w - bench - 0.06
	soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, _t("table"))
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.20, 0.0), Vector2(0.19, 0.02), Vector2(0.03, 0.045), Vector2(0.03, 0.715)], 10, _t("metal"))
	_ball(Vector3(_w * 0.5, 0.38, _dp * 0.45), 0.10, _party(int(_l.get("theme", 0))))
	for q in 2:
		if rng.randf() < 0.42:
			_tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), PI * 0.5 * (1.0 if q == 0 else -1.0) + rng.randf_range(-0.3, 0.3))


## One bench, its back at x = 0.
func _circus_bench(type: String, y: float, bench: float) -> void:
	var stripes := K.of(K.CB_STRIPES, WHITE)
	match type:
		"wagon":
			# The side of a circus wagon with a wheel on its end.
			box(0.0, 0.06, 0.10, _h - 0.08, 0.0, _dp, _t("main"))
			for z: float in [0.0, _dp - 0.04]:
				box(-0.004, 0.075, 0.10, _h, z, z + 0.04, GOLD)
			soft(-0.005, 0.08, _h - 0.10, _h, 0.0, _dp, 0.02, GOLD)
			box(0.06, bench - 0.03, 0.10, y - 0.09, 0.02, _dp - 0.02, stripes, SIDES)
			soft(0.06, bench, y - 0.10, y + 0.02, 0.01, _dp - 0.01, 0.04, _t("seat"))
			soft(0.06, 0.14, y + 0.08, _h - 0.14, 0.05, _dp - 0.05, 0.035, _t("seat"))
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(bench * 0.5, 0.21, _dp - 0.02)), func():
				turned(0.0, 0.0, [Vector2(0.21, 0.0), Vector2(0.21, 0.03), Vector2(0.17, 0.03), Vector2(0.17, 0.0)], 14, GOLD)
				turned(0.0, 0.0, [Vector2(0.05, 0.0), Vector2(0.05, 0.045), Vector2(0.0, 0.045)], 8, PINK))
			detail(true)
			for q in 6:
				var a := TAU * q / 6.0
				rod(Vector3(bench * 0.5, 0.21, _dp), Vector3(bench * 0.5 + cos(a) * 0.18, 0.21 + sin(a) * 0.18, _dp), 0.012, CHALK, 5)
			detail(false)
		"box":
			# A box of popcorn on its side: stripes, and a crust along the top.
			box(0.0, 0.14, 0.0, _h - 0.05, 0.0, _dp, stripes)
			box(0.14, bench - 0.02, 0.0, y - 0.05, 0.02, _dp - 0.02, stripes, SIDES)
			soft(0.10, bench, y - 0.06, y + 0.02, 0.01, _dp - 0.01, 0.035, _t("seat2"))
			var n := int(_dp / 0.13)
			for q in n:
				_ball(Vector3(0.07 + 0.025 * (q % 2), _h - 0.05, _dp * (q + 0.5) / n), 0.075, Color(0.97, 0.88, 0.66, K.PEBBLED / 255.0))
		_:
			box(0.0, bench, 0.0, 0.12, 0.05, _dp - 0.04, BLACK, SIDES)
			box(0.02, bench - 0.02, 0.12, y - 0.10, 0.02, _dp - 0.02, stripes, SIDES)
			soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.04, _t("seat"))
			soft(0.0, 0.15, y - 0.10, _h, 0.01, _dp - 0.01, 0.045, Color(_t("seat"), K.TUFTED / 255.0))
			for z: float in [0.03, _dp - 0.03]:
				_ball(Vector3(0.075, _h + 0.02, z), 0.045, GOLD)


## A drum as in a circus: slanting ropes between two hoops.
func _drum(x: float, z: float, r: float, y0: float, y1: float, c: Color) -> void:
	turned(x, z, [Vector2(r * 0.94, y0 + 0.03), Vector2(r * 0.94, y1 - 0.03)], 12, c)
	for y: float in [y0, y1 - 0.045]:
		turned(x, z, [Vector2(r, y), Vector2(r, y + 0.045)], 12, GOLD)
	detail(true)
	for q in 8:
		var a := TAU * q / 8.0
		var b := TAU * (q + (0.5 if q % 2 else -0.5) * 1.6) / 8.0
		rod(Vector3(x + cos(a) * r * 0.965, y0 + 0.04, z + sin(a) * r * 0.965), Vector3(x + cos(b) * r * 0.965, y1 - 0.04, z + sin(b) * r * 0.965), 0.007, CHALK, 4)
	detail(false)


func _cb_table() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	match String(_opt("type", "square")):
		"drum":
			_drum(x, z, _w * 0.36, 0.0, _h - 0.03, _t("main"))
			turned(x, z, [Vector2(0.0, _h - 0.03), Vector2(_w * 0.48, _h - 0.03), Vector2(_w * 0.5, _h - 0.015), Vector2(_w * 0.49, _h), Vector2(0.0, _h)], 16, _t("table"))
		"ball":
			turned(x, z, [Vector2(0.26, 0.0), Vector2(0.24, 0.07), Vector2(0.10, 0.10)], 14, PINK)
			_ball_striped(Vector3(x, 0.36, z), 0.27)
			rod(Vector3(x, 0.60, z), Vector3(x, _h - 0.03, z), 0.05, _t("metal"), 8)
			turned(x, z, [Vector2(0.0, _h - 0.03), Vector2(_w * 0.48, _h - 0.03), Vector2(_w * 0.5, _h - 0.015), Vector2(_w * 0.49, _h), Vector2(0.0, _h)], 16, _t("table"))
		_:
			soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, _t("table"))
			box(0.0, _w, _h - 0.028, _h - 0.004, 0.0, _dp, _t("second"), SIDES)
			turned(x, z, [Vector2(0.25, 0.0), Vector2(0.24, 0.02), Vector2(0.06, 0.06), Vector2(0.06, _h - 0.03)], 12, K.of(K.CB_STRIPES, WHITE))


## A beach ball.
func _ball_striped(c: Vector3, r: float) -> void:
	var sides := 12
	for q in 6:
		var a0 := -PI * 0.5 + PI * q / 6.0
		var a1 := -PI * 0.5 + PI * (q + 1) / 6.0
		for k in sides:
			var b0 := TAU * k / sides
			var b1 := TAU * (k + 1) / sides
			var p := func(a: float, b: float) -> Vector3: return Vector3(cos(a) * cos(b), sin(a), cos(a) * sin(b))
			var v := [p.call(a0, b0), p.call(a0, b1), p.call(a1, b1), p.call(a1, b0)]
			quad(c + v[0] * r, c + v[1] * r, c + v[2] * r, c + v[3] * r, (v[0] + v[1] + v[2] + v[3]).normalized(), [PINK, CHALK, TEAL, CHALK, GOLD, CHALK][k / 2], Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


func _cb_chair() -> void:
	var m := _t("metal")
	var y := 0.45
	if String(_opt("type", "")) == "drum":
		_drum(_w * 0.5, _dp * 0.5, _w * 0.46, 0.0, _h - 0.05, _party())
		turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.44, _h - 0.05), Vector2(_w * 0.47, _h - 0.03), Vector2(_w * 0.42, _h), Vector2(0.0, _h + 0.005)], 12, _t("seat"))
		return
	for p in _corners(0.04):
		rod(Vector3(p.x, 0.0, p.y), Vector3(lerpf(p.x, _w * 0.5, 0.12), y - 0.02, lerpf(p.y, _dp * 0.5, 0.12)), 0.013, m, 4)
	turned(_w * 0.5, _dp * 0.52, [Vector2(_w * 0.46, y - 0.03), Vector2(_w * 0.49, y - 0.01), Vector2(_w * 0.46, y + 0.02), Vector2(0.0, y + 0.03)], 12, _t("seat"))
	var c := Vector3(_w * 0.5, _h - _w * 0.44, 0.045)
	for x: float in [0.07, _w - 0.07]:
		rod(Vector3(x, y - 0.03, 0.05), Vector3(lerpf(x, c.x, 0.2), c.y - 0.10, 0.045), 0.012, m, 4)
	if String(_opt("type", "")) == "star":
		var pts := []
		for q in 10:
			var a := PI * 0.5 + TAU * q / 10.0
			var r := _w * (0.44 if q % 2 == 0 else 0.22)
			pts.append(c + Vector3(cos(a) * r, sin(a) * r, 0.0))
		var col := _t("second") if rng.randf() < 0.3 else _t("seat2")
		for q in 5:
			for face: float in [-0.015, 0.015]:
				quad(c + Vector3(0, 0, face), pts[(q * 2 + 9) % 10] + Vector3(0, 0, face), pts[q * 2] + Vector3(0, 0, face), pts[q * 2 + 1] + Vector3(0, 0, face), Vector3.BACK * signf(face), col,
					Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
		for q in 10:
			var a: Vector3 = pts[q]
			var b: Vector3 = pts[(q + 1) % 10]
			var nrm := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
			quad(a + Vector3(0, 0, -0.015), b + Vector3(0, 0, -0.015), b + Vector3(0, 0, 0.015), a + Vector3(0, 0, 0.015), nrm if nrm.dot(a - c) > 0.0 else -nrm, col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.03), Vector2(0, 0.03))
	else:
		var ring := []
		for q in 11:
			var a := TAU * q / 10.0
			ring.append(c + Vector3(cos(a), sin(a), 0.0) * _w * 0.42)
		bar(ring, 0.018, _t("second"), 4)
		_ball(c, 0.05, _t("seat2"))
		for q in 5:
			var a := TAU * q / 5.0 + 0.3
			rod(c, c + Vector3(cos(a), sin(a), 0.0) * _w * 0.41, 0.008, m, 4)


## A quarter of a circus ring in a corner: curtain, spotlight, a tub, and her trunk.
func _cb_stage() -> void:
	var stripes := K.of(K.CB_STRIPES, WHITE)
	soft(0.0, _w, 0.0, 0.16, 0.0, _dp, 0.03, PINK)
	flat(0.03, _w - 0.03, 0.03, _dp - 0.03, 0.163, Color(0.80, 0.64, 0.42, K.PEBBLED / 255.0))
	var n := int(_w / 0.30)
	for q in n:
		var x := _w * (q + 0.5) / n
		_ball(Vector3(x, 0.08, _dp), 0.045, GOLD if q % 2 else CHALK)
	# Curtains drawn aside, and their rail.
	for x: float in [0.05, _w - 0.05]:
		rod(Vector3(x, 0.16, 0.06), Vector3(x, _h, 0.06), 0.035, St.BRASS, 8)
		_ball(Vector3(x, _h - 0.02, 0.06), 0.055, GOLD)
	front(0.06, _w - 0.06, 0.16, _h - 0.05, 0.03, Color(0.30, 0.12, 0.34, K.VELVET / 255.0), true)
	for s in 2:
		for q in 5:
			var x := 0.10 + 0.10 * q
			x = x if s == 0 else _w - x
			rod(Vector3(x, _h - 0.10, 0.09), Vector3(lerpf(x, 0.12 if s == 0 else _w - 0.12, 0.6), 0.95, 0.10), 0.055, Color(0.78, 0.13, 0.40, K.VELVET / 255.0), 6)
			rod(Vector3(lerpf(x, 0.12 if s == 0 else _w - 0.12, 0.6), 0.95, 0.10), Vector3(x, 0.20, 0.10), 0.055, Color(0.78, 0.13, 0.40, K.VELVET / 255.0), 6)
	front(0.04, _w - 0.04, _h - 0.32, _h - 0.04, 0.15, stripes)
	box(0.04, _w - 0.04, _h - 0.04, _h, 0.0, 0.16, GOLD)
	name_sign(_w * 0.5 - 0.62, _w * 0.5 + 0.62, _h - 0.62, _h - 0.372, 0.06)
	# What the show needs.
	inside(Transform3D(Basis(Vector3.UP, 0.20), Vector3(_w * 0.10, 0.165, _dp * 0.24)), func(): _trunk(0.95, 0.56, 0.50))
	_drum(_w * 0.72, _dp * 0.46, 0.30, 0.165, 0.55, TEAL)
	turned(_w * 0.72, _dp * 0.46, [Vector2(0.30, 0.55), Vector2(0.0, 0.55)], 12, GOLD)
	_ball_striped(Vector3(_w * 0.72, 0.78, _dp * 0.46), 0.22)
	detail(true)
	bar([Vector3(_w - 0.28, 0.17, _dp * 0.78), Vector3(_w - 0.28, 1.25, _dp * 0.78), Vector3(_w - 0.33, 1.32, _dp * 0.80)], 0.012, STEEL, 6)
	_ball(Vector3(_w - 0.35, 1.34, _dp * 0.81), 0.035, DARK_STEEL)
	for q in 3:
		var p := Vector3(_w * 0.5 + 0.09 * q, 0.165, _dp * (0.62 + 0.08 * q))
		turned(p.x, p.z, [Vector2(0.018, p.y), Vector2(0.038, p.y + 0.14), Vector2(0.014, p.y + 0.24), Vector2(0.016, p.y + 0.34)], 7, _party(q))
	detail(false)


## A trunk with bands and a rounded lid.
func _trunk(w: float, h: float, d: float) -> void:
	box(0, w, 0, h * 0.72, 0, d, TEAL, ALL & ~TOP)
	soft(0, w, h * 0.70, h, 0, d, h * 0.13, TEAL)
	for x: float in [0.0, w * 0.5 - 0.03, w - 0.06]:
		soft(x - 0.004, x + 0.064, 0.0, h + 0.006, -0.004, d + 0.008, h * 0.12, GOLD)
	box(0, w, h * 0.66, h * 0.70, 0.0, d + 0.012, GOLD, FRONT | TOP | BOTTOM)
	detail(true)
	soft(w * 0.5 - 0.05, w * 0.5 + 0.05, h * 0.56, h * 0.76, d, d + 0.03, 0.01, St.BRASS)
	print_front(w * 0.18, w * 0.18 + h * 0.36, h * 0.18, h * 0.54, d + 0.004, print_of(K.CB_FACE))
	detail(false)


func _cb_trunk() -> void:
	_trunk(_w, _h, _dp)


func _cb_popcorn() -> void:
	var y := 0.72
	box(0.06, _w - 0.06, 0.30, y, 0.04, _dp - 0.04, PINK)
	print_front(_w * 0.5 - 0.18, _w * 0.5 + 0.18, 0.33, 0.69, _dp - 0.036, print_of(K.CB_FACE))
	soft(0.02, _w - 0.02, y, y + 0.05, 0.0, _dp, 0.015, GOLD)
	for x: float in [0.24, _w - 0.24]:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.22, _dp - 0.05)), func():
			turned(0.0, 0.0, [Vector2(0.22, 0.0), Vector2(0.22, 0.035), Vector2(0.18, 0.035), Vector2(0.18, 0.0)], 16, GOLD)
			turned(0.0, 0.0, [Vector2(0.04, 0.0), Vector2(0.04, 0.05), Vector2(0.0, 0.05)], 8, GOLD))
		for q in 4:
			var a := PI * q / 4.0
			var v := Vector3(cos(a), sin(a), 0.0) * 0.19
			rod(Vector3(x, 0.22, _dp - 0.03) - v, Vector3(x, 0.22, _dp - 0.03) + v, 0.010, GOLD, 4)
	for p in _corners(0.07):
		box(p.x - 0.03, p.x + 0.03, 0.0, 0.30, p.y - 0.03, p.y + 0.03, DARK_STEEL, SIDES)
		rod(Vector3(p.x, y + 0.05, p.y), Vector3(p.x, _h - 0.26, p.y), 0.016, St.BRASS, 6)
	# A drift of popcorn behind glass.
	soft(0.08, _w - 0.08, y + 0.05, y + 0.30, 0.08, _dp - 0.08, 0.08, K.of(K.CB_POPCORN, WHITE))
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.10, _h - 0.52), Vector2(0.13, _h - 0.40), Vector2(0.10, _h - 0.36), Vector2(0.0, _h - 0.35)], 12, STEEL)
	rod(Vector3(_w * 0.5, _h - 0.36, _dp * 0.5), Vector3(_w * 0.5, _h - 0.26, _dp * 0.5), 0.012, STEEL, 5)
	quad(Vector3(0, _h - 0.26, _dp), Vector3(_w, _h - 0.26, _dp), Vector3(_w - 0.12, _h, _dp * 0.5 + 0.06), Vector3(0.12, _h, _dp * 0.5 + 0.06), Vector3(0, 0.6, 0.8), K.of(K.CB_STRIPES, WHITE), Vector2(0, 0), Vector2(_w, 0), Vector2(_w - 0.12, 0.3), Vector2(0.12, 0.3))
	quad(Vector3(0, _h - 0.26, 0), Vector3(_w, _h - 0.26, 0), Vector3(_w - 0.12, _h, _dp * 0.5 - 0.06), Vector3(0.12, _h, _dp * 0.5 - 0.06), Vector3(0, 0.6, -0.8), K.of(K.CB_STRIPES, WHITE), Vector2(0, 0), Vector2(_w, 0), Vector2(_w - 0.12, 0.3), Vector2(0.12, 0.3))
	for x: float in [0.0, _w]:
		var e := 0.12 if x == 0.0 else _w - 0.12
		quad(Vector3(x, _h - 0.26, 0), Vector3(x, _h - 0.26, _dp), Vector3(e, _h, _dp * 0.5 + 0.06), Vector3(e, _h, _dp * 0.5 - 0.06), Vector3(-0.8 if x == 0.0 else 0.8, 0.6, 0), PINK, Vector2(0, 0), Vector2(_dp, 0), Vector2(_dp * 0.5, 0.3), Vector2(_dp * 0.4, 0.3))
	flat(0.0, _w, 0.0, _dp, _h - 0.26, PLUM, false)
	flat(0.12, _w - 0.12, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, _h, GOLD)


func _cb_gumball() -> void:
	var n := 2 if _w < 0.74 else 3
	box(0.0, _w, 0.30, 0.34, _dp * 0.3, _dp * 0.7, DARK_STEEL)
	for q in n:
		var x := _w * (q + 0.5) / n
		var z := _dp * 0.5
		var c := _party(q)
		turned(x, z, [Vector2(0.12, 0.0), Vector2(0.11, 0.03), Vector2(0.03, 0.05), Vector2(0.03, 0.62)], 10, DARK_STEEL)
		turned(x, z, [Vector2(0.07, 0.62), Vector2(0.11, 0.66), Vector2(0.09, 0.84), Vector2(0.06, 0.88)], 10, c)
		turned(x, z, [Vector2(0.06, 0.88), Vector2(0.125, 0.96), Vector2(0.13, 1.03), Vector2(0.10, 1.11), Vector2(0.05, 1.14)], 12, Color(0.8, 0.8, 0.8, K.CONFETTI / 255.0))
		turned(x, z, [Vector2(0.07, 1.13), Vector2(0.06, 1.18), Vector2(0.02, _h - 0.02), Vector2(0.0, _h - 0.02)], 10, c)
		detail(true)
		soft(x - 0.03, x + 0.03, 0.70, 0.78, z + 0.08, z + 0.12, 0.008, St.CHROME)
		detail(false)


func _cb_cutout() -> void:
	box(0.0, _w, 0.0, _h, 0.10, 0.14, _t("wood"), ALL & ~FRONT)
	print_front(0.0, _w, _h - _w * 1.35, _h, 0.142, print_of(K.CB_CUTOUT))
	front(0.0, _w, 0.0, _h - _w * 1.35, 0.142, TEAL)
	for x: float in [0.10, _w - 0.14]:
		box(x, x + 0.04, 0.0, 0.05, 0.0, _dp, _t("wood"))
		rod(Vector3(x + 0.02, 0.04, _dp - 0.02), Vector3(x + 0.02, 0.45, 0.14), 0.014, _t("wood"), 5)


func _cb_statue() -> void:
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.40, 0.0), Vector2(0.40, 0.14), Vector2(0.0, 0.141)], 18, K.of(K.CB_STRIPES, WHITE))
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.415, 0.10), Vector2(0.415, 0.145), Vector2(0.0, 0.146)], 18, GOLD)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.145, 0)), func(): mascot(_w * 0.5, _dp * 0.36, _h - 0.30))


## Room for one, or for fourteen.
func _cb_car() -> void:
	var c := _party(int(_l.get("theme", 0)) + 1)
	var z := _dp * 0.5
	soft(0.10, _w - 0.10, 0.06, 0.16, 0.16, _dp - 0.16, 0.02, DARK_STEEL)
	soft(0.03, _w - 0.03, 0.24, 0.62, 0.06, _dp - 0.06, 0.14, c)
	soft(0.20, _w * 0.66, 0.55, _h - 0.04, 0.10, _dp - 0.10, 0.12, c)
	soft(0.18, _w * 0.68, _h - 0.14, _h - 0.02, 0.08, _dp - 0.08, 0.05, CHALK)
	for s: float in [0.098, _dp - 0.098]:
		box(0.30, _w * 0.60, 0.66, _h - 0.18, s - 0.004, s + 0.004, SCREEN)
	inside(Transform3D(Basis(Vector3.BACK, 0.0), Vector3(_w * 0.66, 0, 0)), func(): box(0.0, 0.006, 0.66, _h - 0.18, 0.18, _dp - 0.18, SCREEN))
	for x: float in [0.28, _w - 0.30]:
		for s: float in [0.0, _dp - 0.10]:
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.20, s + 0.10)), func():
				turned(0.0, 0.0, [Vector2(0.0, -0.10), Vector2(0.17, -0.10), Vector2(0.18, -0.05), Vector2(0.17, 0.0), Vector2(0.0, 0.0)], 14, BLACK)
				turned(0.0, 0.0, [Vector2(0.0, -0.106), Vector2(0.09, -0.104)], 10, GOLD)
				turned(0.0, 0.0, [Vector2(0.09, 0.004), Vector2(0.0, 0.006)], 10, GOLD))
	# A nose for a hood ornament, eyes for lights.
	_ball(Vector3(_w - 0.03, 0.46, z), 0.075, NOSE)
	for s: float in [-0.20, 0.20]:
		_ball(Vector3(_w - 0.07, 0.56, z + s), 0.065, CHALK)
	soft(_w - 0.06, _w, 0.24, 0.32, 0.08, _dp - 0.08, 0.03, St.CHROME)
	soft(0.0, 0.06, 0.24, 0.32, 0.08, _dp - 0.08, 0.03, St.CHROME)
	detail(true)
	for q in 9:
		_ball(Vector3(rng.randf_range(0.15, _w - 0.2), rng.randf_range(0.32, 0.55), _dp - 0.075), 0.035, _party())
	detail(false)


func _cb_balloons() -> void:
	var x := _w * 0.5
	var z := _dp * 0.42
	turned(x, z, [Vector2(0.13, 0.0), Vector2(0.135, 0.05), Vector2(0.135, 0.72), Vector2(0.09, 0.84), Vector2(0.04, 0.88), Vector2(0.035, 0.96), Vector2(0.0, 0.96)], 14, PINK)
	print_front(x - 0.08, x + 0.08, 0.36, 0.52, z + 0.137, print_of(K.CB_FACE))
	for q in 7:
		var a := TAU * q / 7.0 + rng.randf() * 0.5
		var r := 0.17 if q < 6 else 0.0
		var p := Vector3(x + cos(a) * r, _h - 0.30 + 0.09 * (q % 2) + (0.06 if q == 6 else 0.0), _dp * 0.5 + sin(a) * r)
		turned(p.x, p.z, [Vector2(0.0, p.y - 0.15), Vector2(0.05, p.y - 0.12), Vector2(0.115, p.y), Vector2(0.105, p.y + 0.08), Vector2(0.06, p.y + 0.14), Vector2(0.0, p.y + 0.16)], 10, _party(q))
		detail(true)
		rod(Vector3(p.x, p.y - 0.15, p.z), Vector3(x, 0.95, z), 0.003, CHALK, 3)
		detail(false)


func _cb_wheel() -> void:
	var c := Vector3(_w * 0.5, _h - _w * 0.5, _dp * 0.5)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(c.x + s * 0.30, 0.03, 0.04), Vector3(c.x, c.y, c.z - 0.06), 0.022, _t("wood"), 6)
		rod(Vector3(c.x + s * 0.30, 0.03, _dp - 0.04), Vector3(c.x, c.y, c.z - 0.06), 0.022, _t("wood"), 6)
	soft(c.x - 0.36, c.x + 0.36, 0.0, 0.32, 0.03, _dp - 0.03, 0.03, TEAL)
	print_front(c.x - 0.14, c.x + 0.14, 0.02, 0.30, _dp - 0.026, print_of(K.CB_FACE))
	var r := _w * 0.48
	for q in 12:
		var a0 := TAU * q / 12.0
		var a1 := TAU * (q + 1) / 12.0
		var p0 := c + Vector3(cos(a0), sin(a0), 0.0) * r
		var p1 := c + Vector3(cos(a1), sin(a1), 0.0) * r
		for face: float in [0.02, -0.02]:
			quad(c + Vector3(0, 0, face), p0 + Vector3(0, 0, face), p1 + Vector3(0, 0, face), p1 + Vector3(0, 0, face), Vector3.BACK * signf(face), _party(q), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0.1, 0.1))
		detail(true)
		_ball(p0 + Vector3(0, 0, 0.02), 0.022, GOLD)
		detail(false)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c - Vector3(0, 0, 0.022)), func(): turned(0.0, 0.0, [Vector2(r, 0.0), Vector2(r + 0.02, 0.0), Vector2(r + 0.02, 0.044), Vector2(r, 0.044)], 24, GOLD))
	_ball(c + Vector3(0, 0, 0.03), 0.06, NOSE)


func _cb_rope() -> void:
	for x: float in [0.15, _w - 0.15]:
		turned(x, _dp * 0.5, [Vector2(0.14, 0.0), Vector2(0.13, 0.025), Vector2(0.03, 0.05), Vector2(0.025, _h - 0.09)], 12, St.BRASS)
		_ball(Vector3(x, _h - 0.05, _dp * 0.5), 0.05, NOSE)
	var pts := []
	for q in 9:
		var a := q / 8.0
		pts.append(Vector3(lerpf(0.15, _w - 0.15, a), _h - 0.14 - 0.22 * (1.0 - pow(a * 2.0 - 1.0, 2.0)), _dp * 0.5))
	bar(pts, 0.020, Color(0.80, 0.16, 0.44, K.VELVET / 255.0), 6)


## Glass that bends, in a frame of bulbs: strips that lean one way and the other.
func _cb_mirror() -> void:
	box(0, _w, 0, _h, 0, 0.02, GOLD)
	var n := 10
	for q in n:
		var y0 := 0.06 + (_h - 0.12) * q / n
		var y1 := 0.06 + (_h - 0.12) * (q + 1) / n
		var lean0 := sin(TAU * 1.5 * q / n) * 0.35
		var lean1 := sin(TAU * 1.5 * (q + 1) / n) * 0.35
		var i := _b.v.size()
		for e: Array in [[0.06, y0, lean0], [_w - 0.06, y0, lean0], [_w - 0.06, y1, lean1], [0.06, y1, lean1]]:
			_vert(Vector3(e[0], e[1], 0.032), Vector3(0, e[2], 1.0).normalized(), MIRROR, Vector2(e[0], e[1]))
		_b.idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
	for e: Array in [[0.0, 0.06, 0.0, _h], [_w - 0.06, _w, 0.0, _h], [0.06, _w - 0.06, 0.0, 0.06], [0.06, _w - 0.06, _h - 0.06, _h]]:
		box(e[0], e[1], e[2], e[3], 0.02, 0.045, PINK)
	_bulbs(0.03, _w - 0.03, 0.03, _h - 0.03, 0.05)


## Bulbs round a frame.
func _bulbs(x0: float, x1: float, y0: float, y1: float, z: float, r := 0.014) -> void:
	detail(true)
	var nx := maxi(2, int((x1 - x0) / 0.16))
	var ny := maxi(2, int((y1 - y0) / 0.16))
	for q in nx + 1:
		for y: float in [y0, y1]:
			_ball(Vector3(lerpf(x0, x1, float(q) / nx), y, z), r, BULB)
	for q in range(1, ny):
		for x: float in [x0, x1]:
			_ball(Vector3(x, lerpf(y0, y1, float(q) / ny), z), r, BULB)
	detail(false)


## Her head on the wall, larger than life.
func _cb_mask() -> void:
	var r := minf(_w * 0.29, _h * 0.38)
	soft(0.02, _w - 0.02, 0.02, _h * 0.86, 0.0, 0.03, 0.01, PLUM)
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.42)), Vector3(_w * 0.5, _h * 0.44, 0.02 + r * 0.38)), func(): clown_head(Vector3.ZERO, r))


# ------------------------------------------------------------------ the kitchen

func _cb_griddle() -> void:
	_container("warming drawers", 1.0, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_cabinet(0, _w, _h - 0.12, _dp, STEEL, 0, 2)
	box(0, _w, _h - 0.12, _h, 0, _dp, STEEL)
	print_top(0.03, _w - 0.03, 0.10, _dp - 0.08, _h + 0.002, print_of(K.CB_GRILL))
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, _h, _h + 0.10, 0.02, _dp - 0.10, STEEL)
	box(0, _w, _h, _h + 0.20, 0.0, 0.03, STEEL)
	detail(true)
	for q in 4:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * (0.2 + 0.2 * q), _h - 0.06, _dp)), func(): turned(0, 0, [Vector2(0.022, 0.0), Vector2(0.018, 0.025), Vector2(0.0, 0.026)], 8, PINK))
	# A spatula, square.
	box(_w * 0.62, _w * 0.62 + 0.10, _h + 0.004, _h + 0.010, _dp * 0.42, _dp * 0.42 + 0.10, STEEL)
	rod(Vector3(_w * 0.62 + 0.05, _h + 0.01, _dp * 0.42 + 0.10), Vector3(_w * 0.62 + 0.06, _h + 0.07, _dp + 0.02), 0.009, BLACK, 5)
	detail(false)


## Where round patties learn.
func _cb_press() -> void:
	soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, STEEL)
	for p in _corners(0.05):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h - 0.03, p.y), 0.02, STEEL, 7)
	box(0.03, _w - 0.03, 0.24, 0.265, 0.03, _dp - 0.03, STEEL)
	var x := 0.08
	while x < _w - 0.38:
		_patty_box(x, x + 0.32, 0.265, 0.265 + rng.randf_range(0.20, 0.34), 0.08, _dp - 0.08)
		x += 0.36
	x = _w * 0.32
	soft(x - 0.18, x + 0.18, _h, _h + 0.10, 0.16, 0.52, 0.015, DARK_STEEL)
	for s: float in [-0.14, 0.14]:
		rod(Vector3(x + s, _h + 0.10, 0.24), Vector3(x + s, _h + 0.50, 0.24), 0.018, STEEL, 7)
	soft(x - 0.17, x + 0.17, _h + 0.46, _h + 0.55, 0.18, 0.34, 0.02, PINK)
	rod(Vector3(x, _h + 0.46, 0.32), Vector3(x, _h + 0.24, 0.34), 0.025, STEEL, 8)
	box(x - 0.09, x + 0.09, _h + 0.20, _h + 0.24, 0.26, 0.44, STEEL)
	box(x - 0.07, x + 0.07, _h + 0.10, _h + 0.13, 0.28, 0.42, Color(0.66, 0.27, 0.22, K.PEBBLED / 255.0))
	detail(true)
	bar([Vector3(x + 0.17, _h + 0.50, 0.28), Vector3(x + 0.26, _h + 0.50, 0.34), Vector3(x + 0.28, _h + 0.44, 0.60)], 0.013, BLACK, 5)
	_ball(Vector3(x + 0.28, _h + 0.43, 0.61), 0.03, NOSE)
	# The graduates.
	for q in 2:
		for k in rng.randi_range(2, 7):
			var a := _w * 0.66 + 0.18 * q
			box(a - 0.07, a + 0.07, _h + 0.022 * k, _h + 0.022 * k + 0.018, 0.26, 0.40, Color(0.66, 0.27, 0.22, K.PEBBLED / 255.0))
	detail(false)


func _cb_saladtable() -> void:
	_container("refrigerated drawers", 0.75, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_container("salad pans", 0.25, AABB(Vector3(0, _h, 0), Vector3(_w, 0.25, _dp * 0.7)))
	_cabinet(0, _w, _h - 0.03, _dp, STEEL, 0, 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	var n := maxi(2, roundi(_w / 0.62))
	for q in n:
		print_top(lerpf(0.04, _w - 0.04, float(q) / n) + 0.01, lerpf(0.04, _w - 0.04, float(q + 1) / n) - 0.01, 0.05, _dp * 0.62, _h + 0.004, print_of(K.CB_SALAD))
	box(0, _w, _h, _h + 0.22, 0, 0.02, STEEL)
	soft(0.05, _w - 0.05, _h, _h + 0.02, _dp * 0.68, _dp - 0.03, 0.008, Color(0.90, 0.90, 0.86, K.PLASTIC / 255.0))
	detail(true)
	for q in 3:
		var x := _w * (0.2 + 0.28 * q)
		thing("lettuce")
		_ball(Vector3(x, _h + 0.07, _dp * 0.82), 0.055, Color(0.42, 0.66, 0.24, K.QUILT / 255.0))
		done()
	detail(false)


## A kettle on trunnions, big enough to hide in.
func _cb_kettle() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	var r := minf(_w, _dp) * 0.42
	for s: float in [-1.0, 1.0]:
		box(x + s * (r + 0.035) - 0.03, x + s * (r + 0.035) + 0.03, 0.0, _h * 0.72, z - 0.10, z + 0.10, STEEL)
	turned(x, z, [Vector2(0.0, 0.22), Vector2(r * 0.55, 0.26), Vector2(r * 0.92, 0.42), Vector2(r, 0.62), Vector2(r, _h - 0.12), Vector2(r * 1.05, _h - 0.10), Vector2(r * 1.05, _h - 0.07), Vector2(r * 0.94, _h - 0.07), Vector2(r * 0.94, _h - 0.14)], 18, STEEL)
	turned(x, z, [Vector2(r * 0.94, _h - 0.15), Vector2(0.0, _h - 0.14)], 18, Color(0.44, 0.12, 0.07, K.QUILT / 255.0))
	print_front(x - 0.13, x + 0.13, 0.50, 0.76, z + r + 0.004, print_of(K.CB_FACE))
	detail(true)
	rod(Vector3(x - 0.05, _h - 0.18, z), Vector3(x + r * 0.9, _h + 0.24, z + 0.06), 0.014, Color(0.72, 0.52, 0.32, K.OAK / 255.0), 6)
	rod(Vector3(x + r, 0.34, z + 0.06), Vector3(x + r, 0.34, z + r * 0.9), 0.02, STEEL, 6)
	detail(false)


func _cb_spuds() -> void:
	var c := Color(0.70, 0.52, 0.32, K.PINE / 255.0)
	for q in 4:
		var y := 0.06 + (_h - 0.30) * q / 4.0
		box(0, _w, y, y + (_h - 0.30) / 4.0 - 0.02, _dp - 0.025, _dp, c)
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, 0.0, _h - 0.12, 0.0, _dp, c)
	box(0, _w, 0.0, _h, 0.0, 0.025, c)
	soft(0.03, _w - 0.03, 0.10, _h - 0.24, 0.03, _dp - 0.04, 0.05, Color(0.62, 0.44, 0.27, K.PEBBLED / 255.0))
	print_top(0.03, _w - 0.03, 0.03, _dp - 0.03, _h - 0.235, Color(0.8, 0.8, 0.8, K.P_POTATOES / 255.0))
	detail(true)
	for q in 9:
		thing("potato")
		_ball(Vector3(rng.randf_range(0.10, _w - 0.10), _h - 0.22, rng.randf_range(0.10, _dp - 0.10)), rng.randf_range(0.04, 0.06), Color(0.62, 0.43, 0.26, K.PEBBLED / 255.0))
		done()
	detail(false)


# ------------------------------------------------------------------ the dressing room

func _cb_vanity() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.012, _t("table"))
	for x: float in [0.0, _w - 0.34]:
		box(x + 0.01, x + 0.33, 0.10, _h - 0.04, 0.02, _dp - 0.03, PINK)
		box(x + 0.04, x + 0.30, 0.0, 0.10, 0.05, _dp - 0.07, BLACK, SIDES)
		for q in 3:
			var y := 0.13 + 0.19 * q
			soft(x + 0.03, x + 0.31, y, y + 0.17, _dp - 0.03, _dp - 0.012, 0.006, CHALK)
			detail(true)
			_ball(Vector3(x + 0.17, y + 0.085, _dp), 0.016, NOSE)
			detail(false)
	box(0.08, _w - 0.08, _h + 0.08, 1.70, 0, 0.03, GOLD)
	front(0.13, _w - 0.13, _h + 0.13, 1.65, 0.032, MIRROR)
	_bulbs(0.105, _w - 0.105, _h + 0.105, 1.675, 0.04, 0.020)
	detail(true)
	# Greasepaint, powder, a nose or two.
	var x := 0.10
	while x < _w - 0.08:
		var z := rng.randf_range(0.12, _dp - 0.12)
		thing("stage_makeup")
		match rng.randi() % 4:
			0: turned(x, z, [Vector2(0.035, _h), Vector2(0.035, _h + 0.03), Vector2(0.0, _h + 0.03)], 9, _party())
			1: rod(Vector3(x, _h, z), Vector3(x, _h + 0.08, z), 0.012, _party(), 6)
			2: _ball(Vector3(x, _h + 0.025, z), 0.027, NOSE)
			_:
				turned(x, z, [Vector2(0.03, _h), Vector2(0.03, _h + 0.07), Vector2(0.015, _h + 0.09)], 8, CHALK)
				for k in 3:
					rod(Vector3(x, _h + 0.08, z), Vector3(x - 0.02 + 0.02 * k, _h + 0.17, z), 0.004, BLACK, 4)
		done()
		x += rng.randf_range(0.08, 0.15)
	detail(false)


func _cb_costumes() -> void:
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, 0.05, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.016, STEEL, 7)
		rod(Vector3(x, 0.07, 0.04), Vector3(x, 0.07, _dp - 0.04), 0.016, STEEL, 7)
		for z: float in [0.04, _dp - 0.04]:
			_ball(Vector3(x, 0.035, z), 0.035, BLACK)
	rod(Vector3(0.0, _h - 0.02, _dp * 0.5), Vector3(_w, _h - 0.02, _dp * 0.5), 0.016, STEEL, 7)
	var col := K.of(K.CB_COSTUMES, WHITE)
	var y0 := _h - 1.16
	for z: float in [_dp * 0.18, _dp * 0.82]:
		quad(Vector3(0.08, y0, z), Vector3(_w - 0.08, y0, z), Vector3(_w - 0.08, _h - 0.06, z), Vector3(0.08, _h - 0.06, z), Vector3.BACK * signf(z - _dp * 0.5), col, Vector2(0, 0), Vector2(_w - 0.16, 0), Vector2(_w - 0.16, 1.0), Vector2(0, 1.0))
	for x: float in [0.08, _w - 0.08]:
		side(x, y0, _h - 0.08, _dp * 0.18, _dp * 0.82, _party(3 if x < 0.2 else 0), x > 0.2)
	flat(0.08, _w - 0.08, _dp * 0.18, _dp * 0.82, _h - 0.08, CHALK)
	# Boxes below.
	soft(0.10, _w * 0.5, 0.10, 0.36, 0.08, _dp - 0.08, 0.01, K.of(K.CB_STRIPES, WHITE))


func _cb_wigs() -> void:
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, 0.0, _h, 0.0, _dp, _t("wood"), ALL, true)
	box(0.025, _w - 0.025, 0.0, _h, 0.0, 0.015, PLUM)
	var n := 4
	for q in n + 1:
		var y := 0.06 + (_h - 0.09) * q / n
		box(0.025, _w - 0.025, y, y + 0.025, 0.0, _dp - 0.01, _t("wood"))
		if q == n:
			break
		var m := int((_w - 0.1) / 0.26)
		for k in m:
			if rng.randf() < 0.14:
				continue
			var x := _w * (k + 0.5) / m
			thing("clown_wig")
			var c := Color(PARTY[rng.randi() % PARTY.size()], K.PEBBLED / 255.0)
			turned(x, _dp * 0.5, [Vector2(0.03, y + 0.025), Vector2(0.03, y + 0.09), Vector2(0.065, y + 0.13), Vector2(0.07, y + 0.21), Vector2(0.0, y + 0.27)], 8, CHALK)
			for e: Vector3 in [Vector3(-0.07, 0.21, 0.0), Vector3(0.07, 0.21, 0.0), Vector3(0.0, 0.27, -0.01)]:
				turned(x + e.x, _dp * 0.5 + e.z, [Vector2(0.03, y + e.y - 0.055), Vector2(0.066, y + e.y - 0.01), Vector2(0.050, y + e.y + 0.045), Vector2(0.0, y + e.y + 0.065)], 7, c)
			done()


func _cb_shoes() -> void:
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, _h, 0.0, _dp - 0.06, _t("wood"), ALL, true)
	var n := 4
	for q in n:
		var y := 0.06 + (_h - 0.24) * q / (n - 1.0)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, y, 0.02)), func():
			box(0.03, _w - 0.03, 0.0, 0.02, 0.0, _dp - 0.10, _t("wood"))
			var m := int((_w - 0.08) / 0.30)
			for k in m:
				var c := _party()
				for s: float in [-0.066, 0.066]:
					var x := _w * (k + 0.5) / m + s
					thing("clown_shoe")
					soft(x - 0.055, x + 0.055, 0.02, 0.12, 0.03, _dp - 0.12, 0.045, c)
					_ball(Vector3(x, 0.075, _dp - 0.15), 0.066, c)
					soft(x - 0.045, x + 0.045, 0.10, 0.17, 0.03, 0.15, 0.03, CHALK)
					done())


func _cb_lockers() -> void:
	var n: int = _opt("doors", 3)
	box(0, _w, 0.08, _h, 0, _dp - 0.02, PLUM)
	box(0.02, _w - 0.02, 0, 0.08, 0.03, _dp - 0.06, BLACK, SIDES)
	for q in n:
		var a := _w * q / n + 0.008
		var b := _w * (q + 1) / n - 0.008
		box(a, b, 0.10, _h - 0.02, _dp - 0.02, _dp, _party(q), ALL & ~BACK & ~FRONT)
		front(a, b, 0.10, _h - 0.02, _dp, K.of(K.CB_STRIPES if q % 2 == 0 else K.CB_DIAMOND, WHITE))
		detail(true)
		for k in 3:
			box(a + 0.07, b - 0.07, _h - 0.16 - 0.04 * k, _h - 0.145 - 0.04 * k, _dp, _dp + 0.004, PLUM)
		_ball(Vector3(b - 0.05, 1.02, _dp + 0.012), 0.022, NOSE)
		detail(false)


func _cb_cannon() -> void:
	var c := Vector3(_w * 0.40, 0.52, _dp * 0.5)
	for z: float in [0.04, _dp - 0.10]:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x, 0.34, z + 0.06)), func():
			turned(0.0, 0.0, [Vector2(0.34, -0.06), Vector2(0.34, 0.0), Vector2(0.28, 0.0), Vector2(0.28, -0.06), Vector2(0.34, -0.06)], 18, GOLD)
			turned(0.0, 0.0, [Vector2(0.0, -0.07), Vector2(0.07, -0.07), Vector2(0.07, 0.01), Vector2(0.0, 0.01)], 10, GOLD))
		for q in 4:
			var a := PI * q / 4.0
			var v := Vector3(cos(a), sin(a), 0.0) * 0.29
			rod(Vector3(c.x, 0.34, z + 0.03) - v, Vector3(c.x, 0.34, z + 0.03) + v, 0.018, CHALK, 5)
	bar([Vector3(c.x, 0.40, c.z), Vector3(0.06, 0.05, c.z)], 0.05, PLUM, 7)
	inside(Transform3D(Basis(Vector3.BACK, -1.02), c), func():
		turned(0.0, 0.0, [Vector2(0.0, -0.36), Vector2(0.14, -0.32), Vector2(0.19, -0.20), Vector2(0.17, 0.62), Vector2(0.21, 0.66), Vector2(0.21, 0.74), Vector2(0.15, 0.74), Vector2(0.14, 0.40)], 16, PINK)
		for y: float in [-0.12, 0.14, 0.40]:
			turned(0.0, 0.0, [Vector2(0.195, y), Vector2(0.195, y + 0.05)], 16, GOLD)
		_ball(Vector3(0.0, -0.38, 0.0), 0.05, NOSE))


func _cb_unicycles() -> void:
	for q in 3:
		var x := _w * (0.2 + 0.3 * q)
		var c := _party(q + 1)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(x, 0.0, _dp * 0.55)), func():
			thing("unicycle")
			var ring := []
			for k in 13:
				var a := TAU * k / 12.0
				ring.append(Vector3(0.0, 0.24 + sin(a) * 0.22, cos(a) * 0.22))
			bar(ring, 0.022, BLACK, 5)
			for k in 4:
				var v := Vector3(0.0, sin(PI * k / 4.0), cos(PI * k / 4.0)) * 0.21
				rod(Vector3(0, 0.24, 0) - v, Vector3(0, 0.24, 0) + v, 0.004, STEEL, 3)
			bar([Vector3(-0.04, 0.24, 0.0), Vector3(-0.04, 0.50, 0.0), Vector3(0.04, 0.50, 0.0), Vector3(0.04, 0.24, 0.0)], 0.013, c, 6)
			rod(Vector3(0, 0.50, 0), Vector3(0, _h - 0.10, 0), 0.015, STEEL, 6)
			soft(-0.055, 0.055, _h - 0.12, _h - 0.05, -0.14, 0.14, 0.03, c)
			for s: float in [-1.0, 1.0]:
				rod(Vector3(s * 0.05, 0.24, 0.0), Vector3(s * 0.06, 0.24 + s * 0.12, 0.05), 0.010, STEEL, 5)
				soft(s * 0.10 - 0.04, s * 0.10 + 0.04, 0.23 + s * 0.12, 0.25 + s * 0.12, 0.02, 0.08, 0.005, BLACK)
			done())


# ------------------------------------------------------------------ the stock room and the cooler

func _cb_shelf() -> void:
	var goods: String = _opt("goods", "party")
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.013, STEEL, 6)
	for q in 4:
		var y := 0.16 + (_h - 0.34) * q / 3.0
		flat(0, _w, 0, _dp, y, Color(0.62, 0.64, 0.65, K.MESH / 255.0))
		box(0, _w, y - 0.03, y, _dp - 0.008, _dp, STEEL, FRONT | BACK)
		var x := 0.05
		match goods:
			"cream":
				# Cans, two rows of them.
				while x < _w - 0.05:
					for z: float in [_dp * 0.32, _dp * 0.72]:
						if rng.randf() < 0.85:
							thing("whipped_cream")
							turned(x, z, [Vector2(0.030, y), Vector2(0.030, y + 0.17), Vector2(0.008, y + 0.23)], 5, [PINK, TEAL, CHALK][(q + int(x * 3.0)) % 3])
							done()
					x += 0.075
			"pies":
				x = 0.14
				while x < _w - 0.10:
					for k in rng.randi_range(1, 2):
						_pie(x, y + 0.13 * k - 0.13, _dp * 0.5, 0.105)
					x += 0.25
			_:
				while x < _w - 0.22:
					match rng.randi() % 4:
						0:
							thing("party_box")
							box(x, x + 0.22, y, y + 0.22, 0.05, _dp - 0.05, K.of(K.CB_STRIPES, WHITE))
							done()
						1:
							_patty_box(x, x + 0.22, y, y + 0.26, 0.04, _dp - 0.04)
						2:
							thing("nose_box")
							soft(x, x + 0.21, y, y + 0.12, 0.06, _dp - 0.06, 0.01, _party())
							for k in 6:
								_ball(Vector3(x + 0.04 + 0.065 * (k % 3), y + 0.13, _dp * (0.35 + 0.28 * (k / 3))), 0.035, NOSE)
							done()
						_:
							thing("party_hats")
							for k in 3:
								turned(x + 0.10, _dp * 0.5, [Vector2(0.09, y + 0.05 * k), Vector2(0.0, y + 0.05 * k + 0.24)], 9, _party())
							done()
					x += 0.25


func _cb_noses() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	var r := _w * 0.46
	turned(x, z, [Vector2(r * 0.84, 0.0), Vector2(r * 0.98, _h * 0.35), Vector2(r * 0.98, _h * 0.55), Vector2(r * 0.86, _h - 0.08), Vector2(r * 0.78, _h - 0.08), Vector2(r * 0.80, _h - 0.16)], 16, Color(0.62, 0.42, 0.26, K.OAK / 255.0))
	for y: float in [_h * 0.16, _h * 0.72]:
		turned(x, z, [Vector2(r * 0.97, y), Vector2(r * 0.97, y + 0.04)], 16, DARK_STEEL)
	turned(x, z, [Vector2(r * 0.80, _h - 0.12), Vector2(0.0, _h - 0.10)], 14, NOSE)
	detail(true)
	for q in 16:
		var a := rng.randf() * TAU
		var e := sqrt(rng.randf()) * r * 0.66
		_ball(Vector3(x + cos(a) * e, _h - 0.085 + rng.randf() * 0.03, z + sin(a) * e), 0.036, NOSE)
	detail(false)
