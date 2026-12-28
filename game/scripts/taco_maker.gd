class_name TacoMaker
extends WeedMaker
## Builds the designs of FurnitureTaco, and McFatMaker's in Taco Shell's colors: with `brand` TACO red and
## yellow come out as lime and corn, and every McFatface sign as Taco Shell's. Hardly anything in there is in
## one piece: what broke was taped, and what the tape didn't hold got a note.

const LIME := Color(0.48, 0.67, 0.15, K.ENAMEL / 255.0)
const CORN := Color(0.95, 0.72, 0.26, K.ENAMEL / 255.0)
const CHILI := Color(0.62, 0.16, 0.09, K.ENAMEL / 255.0)
const MASA := Color(0.95, 0.90, 0.77, K.ENAMEL / 255.0)
const CHAR := Color(0.19, 0.11, 0.08, K.PLASTIC / 255.0)
const SHELL_ := Color(0.93, 0.68, 0.27, K.PEBBLED / 255.0)
const TOAST := Color(0.78, 0.49, 0.16, K.PEBBLED / 255.0)
const LETTUCE := Color(0.46, 0.68, 0.22, K.QUILT / 255.0)
const TOMATO := Color(0.82, 0.20, 0.14, K.PLASTIC / 255.0)
const CHEESE := Color(0.99, 0.76, 0.20, K.PLASTIC / 255.0)
const TAPE := Color(0.60, 0.61, 0.62, K.CLOTH / 255.0)
const PALLET := Color(0.66, 0.51, 0.34, K.OLD_WOOD / 255.0)
const GREASY := Color(0.52, 0.50, 0.46, K.STEEL / 255.0)
const SAUCES := [Color(0.64, 0.16, 0.09), Color(0.87, 0.43, 0.12), Color(0.48, 0.67, 0.15), Color(0.95, 0.72, 0.26)]
## Papers with something written on them: which quarter of TS_NOTES.
enum { BROKEN, CASH_ONLY, INCIDENT, NO_LICKING }

## McFatface's textures and what Taco Shell has instead.
const TACO_SIGNS := {K.MF_FACE: K.TS_FACE, K.MF_NAME_A: K.TS_NAME_A, K.MF_NAME_B: K.TS_NAME_B, K.MF_MENU_A: K.TS_MENU_A, K.MF_MENU_B: K.TS_MENU_B, K.MF_MENU_C: K.TS_MENU_C,
	K.MF_MENU_D: K.TS_MENU_D, K.MF_KIOSK: K.TS_KIOSK, K.MF_DRIVE: K.TS_DRIVE, K.MF_THRU: K.TS_THRU, K.MF_BOARD: K.TS_BOARD, K.MF_POSTER_A: K.TS_POSTER_A,
	K.MF_POSTER_B: K.TS_POSTER_B, K.MF_POSTER_C: K.TS_POSTER_C, K.MF_GRILL: K.TS_GRILL, K.MF_BURGERS: K.TS_TACOS, K.MF_FOUNTAIN: K.TS_FOUNTAIN, K.MF_TILL: K.TS_TILL,
	K.MF_TRAY: K.TS_TRAY, K.MF_THANKS: K.TS_THANKS, K.MF_MURAL: K.TS_MURAL, K.MF_CUPS: K.TS_CUPS, K.MF_BOXES: K.TS_BOXES}
const TACO_COATS := [[RED, LIME], [YELLOW, CORN]]

## Colours of a restaurant, as in McFatMaker.THEMES, per style of TacoExterior.
const TACO_LOOKS := [
	{"main": Color(0.66, 0.30, 0.17, K.PLASTIC / 255.0), "second": Color(0.93, 0.74, 0.34, K.PLASTIC / 255.0), "seat": Color(0.60, 0.24, 0.14, K.LEATHER_WORN / 255.0),
		"seat2": Color(0.46, 0.60, 0.20, K.PEBBLED / 255.0), "table": Color(0.72, 0.52, 0.32, K.OAK / 255.0), "wood": Color(0.46, 0.28, 0.17, K.OLD_WOOD / 255.0), "metal": Color(0.28, 0.20, 0.16, K.RUSTY / 255.0)},
	{"main": Color(0.52, 0.56, 0.52, K.GALVANIZED / 255.0), "second": Color(0.48, 0.66, 0.18, K.CHIPPED / 255.0), "seat": Color(0.38, 0.44, 0.24, K.LEATHER_WORN / 255.0),
		"seat2": Color(0.90, 0.62, 0.22, K.PEBBLED / 255.0), "table": Color(0.64, 0.50, 0.36, K.OLD_WOOD / 255.0), "wood": Color(0.60, 0.48, 0.34, K.OLD_WOOD / 255.0), "metal": Color(0.46, 0.38, 0.32, K.RUSTY / 255.0)},
	{"main": Color(0.46, 0.64, 0.18, K.PLASTIC / 255.0), "second": Color(0.94, 0.88, 0.74, K.PLASTIC / 255.0), "seat": Color(0.90, 0.56, 0.16, K.LEATHER_WORN / 255.0),
		"seat2": Color(0.44, 0.62, 0.18, K.PEBBLED / 255.0), "table": Color(0.92, 0.84, 0.62, K.FORMICA / 255.0), "wood": Color(0.82, 0.58, 0.30, K.FORMICA / 255.0), "metal": Color(0.62, 0.60, 0.56, K.STEEL / 255.0)},
	{"main": Color(0.30, 0.27, 0.25, K.PLASTIC / 255.0), "second": Color(0.52, 0.72, 0.18, K.PLASTIC / 255.0), "seat": Color(0.32, 0.30, 0.28, K.LEATHER_WORN / 255.0),
		"seat2": Color(0.50, 0.70, 0.18, K.PEBBLED / 255.0), "table": Color(0.62, 0.52, 0.42, K.CHIPBOARD / 255.0), "wood": Color(0.58, 0.44, 0.31, K.CHIPBOARD / 255.0), "metal": Color(0.17, 0.16, 0.16, K.STEEL / 255.0)},
]

var _dipped := {}               ## colors looked up so far


func dye(col: Color) -> Color:
	if brand != McFatface.TACO:
		return super(col)
	if _dipped.has(col):
		return _dipped[col]
	var out := col
	var layer := roundi(col.a * 255.0)
	if TACO_SIGNS.has(layer):
		out = print_of(TACO_SIGNS[layer])
	else:
		for d: Array in TACO_COATS:
			var from: Color = d[0]
			var k := maxf(col.r, maxf(col.g, col.b)) / maxf(from.r, maxf(from.g, from.b))
			if absf(from.r * k - col.r) + absf(from.g * k - col.g) + absf(from.b * k - col.b) < 0.02 * k:
				out = Color(clampf(d[1].r * k, 0, 1), clampf(d[1].g * k, 0, 1), clampf(d[1].b * k, 0, 1), col.a)
				break
	_dipped[col] = out
	return out


func make(design: Dictionary, size: Vector3, look: Dictionary, where: Transform3D, seed_: int) -> void:
	if not look.has("brand") and String(design.id).begins_with("ts_"):
		look = look.duplicate()
		look["brand"] = McFatface.TACO
	super(design, size, look, where, seed_)


func _t(key: String) -> Color:
	return TACO_LOOKS[int(_l.get("theme", 0)) % TACO_LOOKS.size()][key] if brand == McFatface.TACO else super(key)


func _ball(p: Vector3, r: float, c: Color) -> void:
	if brand != McFatface.TACO:
		super(p, r, c)
		return
	turned(p.x, p.z, [Vector2(0.0, p.y - r), Vector2(r * 0.87, p.y - r * 0.5), Vector2(r * 0.87, p.y + r * 0.5), Vector2(0.0, p.y + r)], 5 if r < 0.06 else 7, c)


# ------------------------------------------------------------------ tape, notes, sauce

static func _skin_of(skin: int) -> Color:
	return K.of(skin, Color.WHITE)


## A strip of tape on something that faces you.
func tape(x: float, y: float, z: float, long: float, turn: float, wide := 0.05) -> void:
	inside(Transform3D(Basis(Vector3.BACK, turn), Vector3(x, y, z)), func(): box(-long * 0.5, long * 0.5, -wide * 0.5, wide * 0.5, 0.0, 0.002, TAPE, FRONT))


## A sheet of paper, taped on by its corners.
func note(x: float, y: float, z: float, w: float, which: int, turn := 0.0) -> void:
	inside(Transform3D(Basis(Vector3.BACK, turn), Vector3(x, y, z)), func():
		box(-w * 0.5, w * 0.5, -w * 0.5, w * 0.5, 0.001, 0.003, WHITE, BACK)
		quarter(-w * 0.5, w * 0.5, -w * 0.5, w * 0.5, 0.004, K.TS_NOTES, which))


func _some_sauce() -> Color:
	return Color(SAUCES[rng.randi() % SAUCES.size()], K.ENAMEL / 255.0)


## A packet of sauce, lying about.
func _packet(x: float, y: float, z: float, s := 0.04) -> void:
	var c := _some_sauce()
	inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x, y, z)), func():
		thing("sauce_packet")
		box(-s, s, 0.0, 0.008, -s * 0.6, s * 0.6, c, ALL & ~BOTTOM)
		flat(-s * 0.45, s * 0.45, -s * 0.28, s * 0.28, 0.0085, MASA)
		done())


## A bin of them, seen from above.
func _packets_in(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	flat(x0, x1, z0, z1, y, _skin_of(K.TS_PACKETS))
	detail(true)
	for _n in int((x1 - x0) * (z1 - z0) * 160.0):
		_packet(rng.randf_range(x0 + 0.04, x1 - 0.04), y, rng.randf_range(z0 + 0.04, z1 - 0.04), 0.035)
	detail(false)


# ------------------------------------------------------------------ the taco

## Height above its fold -> how far the side of a shell of size 1 is from its middle.
static func _bulge(y: float) -> float:
	return 0.07 + 0.25 * sqrt(clampf(y / 1.1, 0.0, 1.0))


## A taco on its fold at the origin, 2 r wide; its face looks along z. n: how round it is. face: with one.
func taco(r: float, face := false, n := 14, filled := true) -> void:
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r), Vector3.ZERO), func(): _taco(face, n, filled))


func _taco(face: bool, n: int, filled: bool) -> void:
	var rim := []
	for k in n + 1:
		var a := PI * k / n
		var t := float(k) / n
		var bite := 0.24 * exp(-pow((t - 0.24) / 0.07, 2.0))
		if n >= 12 and k % 2 and t > 0.12 and t < 0.36:
			bite += 0.05
		rim.append(Vector2(cos(a), sin(a) * 1.1 * (1.0 - bite)))
	var bands := 3 if n >= 12 else 1
	for s: float in [1.0, -1.0]:
		for k in n:
			var p: Vector2 = rim[k]
			var o: Vector2 = rim[k + 1]
			for q in bands:
				var y := [p.y * q / bands, o.y * q / bands, o.y * (q + 1) / bands, p.y * (q + 1) / bands]
				var v := [Vector3(p.x, y[0], s * _bulge(y[0])), Vector3(o.x, y[1], s * _bulge(y[1])), Vector3(o.x, y[2], s * _bulge(y[2])), Vector3(p.x, y[3], s * _bulge(y[3]))]
				var slope := 0.30 / (1.0 + 2.2 * q)
				quad(v[0], v[1], v[2], v[3], Vector3(0.0, -slope, s).normalized(), SHELL_, Vector2(p.x, y[0]), Vector2(o.x, y[1]), Vector2(o.x, y[2]), Vector2(p.x, y[3]))
			if n < 12:
				continue
			# The edge is as thick as a shell is.
			var a := Vector3(p.x, p.y, s * _bulge(p.y))
			var b := Vector3(o.x, o.y, s * _bulge(o.y))
			var thick := Vector3(0, 0, -s * 0.045)
			quad(a, b, b + thick, a + thick, Vector3(p.x + o.x, p.y + o.y, 0).normalized(), TOAST, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.04), Vector2(0, 0.04))
	box(-0.98, 0.98, -0.03, 0.01, -0.075, 0.075, TOAST)
	if filled:
		var m := 11 if n >= 12 else 5
		for k in m:
			var a := PI * (0.07 + 0.86 * k / (m - 1.0))
			var big := 0.19 if m == 11 else 0.27
			_ball(Vector3(cos(a) * 0.95, sin(a) * 1.02, 0.0), big + 0.03 * (k % 2), LETTUCE if k % 3 != 1 else _skin_of(K.TS_MEAT))
		if n >= 12:
			for k in 5:
				var a := PI * (0.14 + 0.18 * k)
				var c := Vector3(cos(a) * 1.10, sin(a) * 1.20, 0.10 * (1.0 if k % 2 else -1.0))
				if k % 2 == 0:
					soft(c.x - 0.08, c.x + 0.08, c.y - 0.08, c.y + 0.06, c.z - 0.07, c.z + 0.07, 0.03, TOMATO)
				else:
					bar([c + Vector3(-0.14, -0.04, 0.06), c + Vector3(0.0, 0.05, 0.0), c + Vector3(0.12, -0.03, 0.10)], 0.026, CHEESE, 4)
	if face:
		_taco_face()


## One eye is done for the day, a crack is being held together, and there were more teeth.
func _taco_face() -> void:
	var on := func(x: float, y: float, out: float) -> Vector3: return Vector3(x, y, _bulge(y) + out)
	for e: Array in [[-0.24, 0.58, 0.20, 0.42], [0.30, 0.56, 0.155, 0.05]]:
		var c: Vector3 = on.call(e[0], e[1], 0.0)
		var r: float = e[2]
		turned(c.x, c.z, [Vector2(0.0, c.y - r), Vector2(r * 0.7, c.y - r * 0.75), Vector2(r, c.y), Vector2(r * 0.7, c.y + r * 0.75), Vector2(0.0, c.y + r)], 10, WHITE)
		_ball(c + Vector3(0.03 * signf(-c.x), -0.03, r * 0.86), r * 0.36, CHAR)
		# Lids, and bags under them.
		soft(c.x - r * 1.1, c.x + r * 1.1, c.y + r * float(e[3]), c.y + r * 1.12, c.z - 0.05, c.z + r * 1.06, r * 0.4, TOAST)
		bar([Vector3(c.x - r * 0.9, c.y - r * 0.8, c.z + r * 0.42), Vector3(c.x, c.y - r * 1.16, c.z + r * 0.34), Vector3(c.x + r * 0.9, c.y - r * 0.8, c.z + r * 0.42)], 0.025, TOAST, 4)
	# The mouth.
	var m := 8
	for k in m:
		var a0 := PI + PI * k / m
		var a1 := PI + PI * (k + 1) / m
		var mid: Vector3 = on.call(0.02, 0.33, 0.03)
		var p: Vector3 = on.call(0.02 + cos(a0) * 0.42, 0.33 + sin(a0) * 0.23, 0.03)
		var o: Vector3 = on.call(0.02 + cos(a1) * 0.42, 0.33 + sin(a1) * 0.23, 0.03)
		quad(mid, p, o, o, Vector3(0, -0.2, 1).normalized(), Color(0.34, 0.07, 0.06, K.PLASTIC / 255.0), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0.1, 0.1))
	for x: float in [-0.24, -0.09, 0.20]:
		soft(x, x + 0.12, 0.235, 0.345, _bulge(0.3) + 0.0, _bulge(0.3) + 0.06, 0.015, MASA)
	bar([on.call(-0.42, 0.345, 0.03), on.call(0.02, 0.33, 0.04), on.call(0.47, 0.38, 0.03)], 0.025, CHAR, 4)
	bar([on.call(0.40, 0.31, 0.03), on.call(0.41, 0.10, 0.03)], 0.030, CHILI, 4)
	# The crack, with a plaster over it.
	bar([on.call(-0.46, 0.96, 0.01), on.call(-0.40, 0.88, 0.02), on.call(-0.55, 0.80, 0.02), on.call(-0.47, 0.66, 0.02), on.call(-0.56, 0.52, 0.02)], 0.018, CHAR, 4)
	inside(Transform3D(Basis(Vector3.BACK, -0.42), on.call(-0.52, 0.76, 0.015)), func():
		soft(-0.17, 0.17, -0.06, 0.06, -0.02, 0.03, 0.03, Color(0.92, 0.74, 0.58, K.CLOTH / 255.0))
		soft(-0.055, 0.055, -0.05, 0.05, 0.0, 0.036, 0.01, Color(0.80, 0.60, 0.44, K.CLOTH / 255.0)))


## Crumbs, the mascot: a taco on thin legs in shoes from two pairs.
func mascot(x: float, z: float, h: float, sitting := false) -> void:
	if brand != McFatface.TACO:
		super(x, z, h, sitting)
		return
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (h / 1.80)), Vector3(x, 0.0, z)), func():
		var up := 0.48 if sitting else 0.80
		for sx: float in [-1.0, 1.0]:
			var hip := Vector3(sx * 0.17, up, 0.0)
			var knee := Vector3(sx * 0.22, 0.50, 0.38) if sitting else Vector3(sx * 0.20, up * 0.52, 0.06)
			var foot := Vector3(sx * 0.22, 0.09, 0.40) if sitting else Vector3(sx * 0.18, 0.09, 0.0)
			bar([hip, knee, foot], 0.038, TOAST, 7)
			_ball(knee, 0.052, TOAST)
			soft(foot.x - 0.075, foot.x + 0.075, 0.03, 0.14, foot.z - 0.09, foot.z + 0.21, 0.045, LIME if sx < 0.0 else CHILI)
			soft(foot.x - 0.080, foot.x + 0.080, 0.0, 0.04, foot.z - 0.10, foot.z + 0.22, 0.015, MASA)
			# One arm waves, for help maybe; the other has given up.
			var shoulder := Vector3(sx * 0.50, up + 0.20, 0.05)
			var elbow := Vector3(sx * 0.66, up + 0.10, 0.10) if sx > 0.0 else Vector3(sx * 0.62, up - 0.04, 0.05)
			var hand := Vector3(sx * 0.68, up + 0.42, 0.16) if sx > 0.0 else Vector3(sx * 0.56, up - 0.30, 0.10)
			bar([shoulder, elbow, hand], 0.030, TOAST, 6)
			_ball(hand, 0.068, WHITE)
			for q in 3:
				rod(hand, hand + Vector3(-0.05 + 0.05 * q, 0.13 if sx > 0.0 else -0.12, 0.02), 0.020, WHITE, 5)
		inside(Transform3D(Basis(Vector3.BACK, 0.06), Vector3(0.0, up, 0.0)), func(): taco(0.55, true))
		# What holds him together: a stick with a flag.
		rod(Vector3(-0.10, up + 0.55, 0.0), Vector3(-0.12, 1.78 if not sitting else up + 0.98, 0.0), 0.010, PALLET, 5)
		var top := 1.77 if not sitting else up + 0.97
		quad(Vector3(-0.12, top, 0), Vector3(0.10, top - 0.05, 0), Vector3(0.10, top - 0.05, 0), Vector3(-0.12, top - 0.13, 0), Vector3.BACK, LIME, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.05), Vector2(0, 0.1)))


## What comes on a tray.
func _burger(x: float, y: float, z: float, r := 0.05) -> void:
	if brand != McFatface.TACO:
		super(x, y, z, r)
		return
	inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 1.25), Vector3(x, y + r * 0.55, z)), func():
		thing("taco")
		taco(r * 1.5, false, 6)
		done())


# ------------------------------------------------------------------ the counter

## The front of a counter: tiles from two shops, iron from three roofs, faded cloth, or chipboard.
func _shabby(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	match int(_l.get("theme", 0)) % 4:
		0: front(x0, x1, y0, y1, z, _skin_of(K.TS_TILE))
		1: front(x0, x1, y0, y1, z, _skin_of(K.TS_PATCH))
		2:
			for q in 3:
				front(x0, x1, lerpf(y0, y1, q / 3.0) + 0.02, lerpf(y0, y1, (q + 1) / 3.0) - 0.02, z, [CORN, CHILI, LIME][q])
		_:
			front(x0, x1, y0, y1, z, _t("wood"))
			front(x0, x1, y0 + (y1 - y0) * 0.68, y0 + (y1 - y0) * 0.80, z + 0.002, LIME)


func _tape_somewhere(x0: float, x1: float, y0: float, y1: float, z: float, n: int) -> void:
	detail(true)
	for _q in n:
		var x := rng.randf_range(x0 + 0.12, x1 - 0.12)
		var y := rng.randf_range(y0 + 0.10, y1 - 0.10)
		var a := rng.randf_range(-0.7, 0.7)
		tape(x, y, z, rng.randf_range(0.14, 0.22), a)
		if rng.randf() < 0.5:
			tape(x, y, z + 0.001, 0.17, a + 1.3)
	detail(false)


func _ts_counter() -> void:
	var z1 := _dp - 0.05
	box(0, _w, 0.10, _h - 0.04, 0, z1, _t("main"), ALL & ~TOP)
	box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES)
	_shabby(0.0, _w, 0.11, _h - 0.05, z1 + 0.003)
	_tape_somewhere(0.0, _w, 0.12, _h - 0.08, z1 + 0.005, rng.randi() % 3)
	soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, _t("table"))
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.5), AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
		_container(parts[1], 1.0 - float(_opt("share", 0.5)), AABB(Vector3(0.06, _h, 0.06), Vector3(_w - 0.12, 0.40, _dp - 0.12)))
	var x := _w * 0.5
	if _opt("till", false):
		# A register from another age, with its screen taped on.
		soft(x - 0.20, x + 0.20, _h, _h + 0.11, 0.08, 0.48, 0.015, MASA)
		inside(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.35), Vector3(x, _h + 0.10, 0.26)), func():
			soft(-0.17, 0.17, 0.0, 0.26, -0.05, 0.0, 0.012, Color(0.80, 0.76, 0.64, K.PLASTIC / 255.0))
			print_front(-0.15, 0.15, 0.02, 0.245, 0.002, print_of(K.TS_TILL))
			inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.13, -0.05)), func(): note(0.0, 0.0, 0.0, 0.20, CASH_ONLY, rng.randf_range(-0.12, 0.12))))
		detail(true)
		for k in 6:
			_ball(Vector3(x - 0.14 + 0.055 * k, _h + 0.115, 0.16), 0.016, [LIME, CORN, CHILI][k % 3])
		# Tips: a cup with a button in it.
		turned(_w - 0.12, 0.42, [Vector2(0.038, _h), Vector2(0.046, _h + 0.10), Vector2(0.040, _h + 0.10), Vector2(0.034, _h + 0.02)], 9, WHITE)
		detail(false)
		if rng.randf() < 0.45:
			note(rng.randf_range(0.2, _w - 0.2), 0.68, z1 + 0.006, 0.26, NO_LICKING, rng.randf_range(-0.12, 0.12))
		return
	match String(_opt("top", "")):
		"tacos":
			_glass_box(0.06, _w - 0.06, _h, _h + 0.38, 0.08, _dp - 0.10)
			for q in 2:
				var a := 0.18
				while a < _w - 0.16:
					if rng.randf() < 0.75:
						inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)), Vector3(a, _h + 0.035 + 0.18 * q, _dp * 0.56)), func(): taco(0.082, false, 8))
					a += 0.19
		"packets":
			var n := 3
			for q in n:
				var a := lerpf(0.06, _w - 0.06, float(q) / n) + 0.01
				var b := lerpf(0.06, _w - 0.06, float(q + 1) / n) - 0.01
				box(a, b, _h, _h + 0.13, 0.12, _dp - 0.12, Color(SAUCES[q], K.PLASTIC / 255.0), SIDES)
				_packets_in(a + 0.01, b - 0.01, 0.13, _dp - 0.13, _h + 0.115)
		_:
			for k in rng.randi_range(0, 2):
				_tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.randf_range(-0.5, 0.5))
	detail(true)
	for _q in rng.randi_range(0, 4):
		if String(_opt("top", "")) == "":
			_packet(rng.randf_range(0.08, _w - 0.08), _h, rng.randf_range(0.08, _dp - 0.08))
	detail(false)


## A case with one shelf, and a lamp that keeps things as warm as they are.
func _glass_box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	box(x0, x1, y0, y0 + 0.03, z0, z1, GREASY)
	box(x0, x1, y1 - 0.02, y1, z0, z1, LIME)
	box(x0, x1, y0, y1, z0, z0 + 0.012, TOAST)
	box(x0, x1, (y0 + y1) * 0.5 - 0.005, (y0 + y1) * 0.5 + 0.005, z0, z1 - 0.01, GREASY)
	box(x0 + 0.10, x1 - 0.10, y1 - 0.035, y1 - 0.02, z0 + 0.08, z0 + 0.14, Color(1, 1, 1, K.AM_LAMP / 255.0))
	for p: Vector2 in [Vector2(x0, z1), Vector2(x1, z1), Vector2(x0, z0), Vector2(x1, z0)]:
		rod(Vector3(p.x, y0, p.y), Vector3(p.x, y1, p.y), 0.009, DARK_STEEL, 5)


# ------------------------------------------------------------------ behind it

## Meat*, under pressure.
func _ts_meatgun() -> void:
	_cabinet(0, _w, 0.86, _dp, GREASY, 1)
	soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, STEEL)
	var x := _w * 0.36
	var z := _dp * 0.42
	turned(x, z, [Vector2(0.17, 0.90), Vector2(0.17, _h - 0.16), Vector2(0.13, _h - 0.06), Vector2(0.03, _h - 0.02), Vector2(0.0, _h)], 14, STEEL)
	for y: float in [1.02, _h - 0.24]:
		turned(x, z, [Vector2(0.175, y), Vector2(0.175, y + 0.03)], 14, LIME)
	print_front(x - 0.10, x + 0.10, 1.12, 1.32, z + 0.172, print_of(K.TS_FACE))
	flat(_w * 0.60, _w - 0.03, 0.10, _dp - 0.06, 0.902, _skin_of(K.TS_MEAT))
	detail(true)
	turned(x + 0.02, z + 0.20, [Vector2(0.045, 1.44), Vector2(0.045, 1.445), Vector2(0.0, 1.446)], 9, WHITE)
	bar([Vector3(x + 0.16, 1.00, z), Vector3(_w - 0.10, 0.98, z + 0.04), Vector3(_w - 0.06, 1.22, z + 0.06), Vector3(_w - 0.12, 1.34, z + 0.12)], 0.020, BLACK, 7)
	# The gun: a trigger and a wide nose.
	rod(Vector3(_w - 0.12, 1.34, z + 0.12), Vector3(_w - 0.16, 1.16, z + 0.16), 0.030, CHILI, 7)
	rod(Vector3(_w - 0.16, 1.16, z + 0.16), Vector3(_w - 0.17, 1.10, z + 0.165), 0.040, STEEL, 8)
	detail(false)
	box(0, _w, 0.90, 1.05, 0.0, 0.02, STEEL)


## Wells of beans and what is with them.
func _ts_beanvat() -> void:
	_cabinet(0, _w, _h - 0.04, _dp, GREASY, 2)
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, STEEL)
	var n := 2 if _w < 1.1 else 3
	for q in n:
		var x := _w * (q + 0.5) / n
		var r := minf(0.17, _w / n * 0.42)
		turned(x, _dp * 0.48, [Vector2(r, _h), Vector2(r, _h + 0.12), Vector2(r + 0.01, _h + 0.13), Vector2(r - 0.015, _h + 0.13)], 14, STEEL)
		turned(x, _dp * 0.48, [Vector2(r - 0.012, _h + 0.10), Vector2(r * 0.5, _h + 0.125), Vector2(0.0, _h + 0.12)], 14, _skin_of([K.TS_BEANS, K.TS_MEAT, K.TS_BEANS][q]))
		detail(true)
		rod(Vector3(x + 0.03, _h + 0.08, _dp * 0.5), Vector3(x + 0.12, _h + 0.33, _dp * 0.62), 0.009, STEEL, 5)
		detail(false)
	box(0.0, _w, _h, _h + 0.34, 0.0, 0.02, GREASY)
	note(_w * 0.5, _h + 0.24, 0.022, 0.18, NO_LICKING, 0.08)


func _ts_warmer() -> void:
	_container("warmer", 0.6, AABB(Vector3(0, 0.82, 0), Vector3(_w, _h - 0.82, _dp)))
	_container("cupboard", 0.4, AABB(Vector3.ZERO, Vector3(_w, 0.80, _dp)))
	_cabinet(0, _w, 0.80, _dp, GREASY, 2)
	soft(0, _w, 0.80, _h, 0, _dp - 0.03, 0.02, _t("main"))
	print_front(0.07, _w - 0.07, 0.88, _h - 0.16, _dp - 0.028, print_of(K.TS_SHELLS if _d.id != "ts_tacowarmer" else K.TS_TACOS))
	for e: Array in [[0.03, 0.07, 0.84, _h - 0.12], [_w - 0.07, _w - 0.03, 0.84, _h - 0.12], [0.03, _w - 0.03, 0.84, 0.88], [0.03, _w - 0.03, _h - 0.16, _h - 0.12]]:
		box(e[0], e[1], e[2], e[3], _dp - 0.03, _dp - 0.005, STEEL)
	detail(true)
	rod(Vector3(0.10, 0.90, _dp + 0.01), Vector3(0.10, _h - 0.20, _dp + 0.01), 0.012, STEEL, 6)
	tape(0.10, 1.10, _dp + 0.024, 0.12, 0.1)
	for q in 3:
		_ball(Vector3(_w * (0.3 + 0.2 * q), _h - 0.06, _dp - 0.03), 0.02, [CHILI, CORN, BLACK][q])
	detail(false)


## Two tanks of something yellow, each with a pump.
func _ts_cheese() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, _t("main"), 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	for q in 2:
		var x := _w * (0.27 + 0.46 * q)
		var z := _dp * 0.44
		turned(x, z, [Vector2(0.13, _h), Vector2(0.14, _h + 0.04), Vector2(0.14, _h + 0.30), Vector2(0.10, _h + 0.34), Vector2(0.0, _h + 0.35)], 13, CHEESE if q == 0 else STEEL)
		rod(Vector3(x, _h + 0.34, z), Vector3(x, _h + 0.46, z), 0.016, STEEL, 6)
		turned(x, z, [Vector2(0.04, _h + 0.45), Vector2(0.045, _h + 0.48), Vector2(0.0, _h + 0.50)], 9, CHILI)
		bar([Vector3(x, _h + 0.38, z), Vector3(x, _h + 0.38, z + 0.17), Vector3(x, _h + 0.32, z + 0.20)], 0.014, STEEL, 6)
		detail(true)
		rod(Vector3(x, _h + 0.32, z + 0.20), Vector3(x, _h + 0.02, z + 0.20), 0.009, CHEESE, 5)
		turned(x + 0.01, z + 0.18, [Vector2(0.09, _h), Vector2(0.075, _h + 0.012), Vector2(0.0, _h + 0.02)], 11, CHEESE, 1.0, 0.8)
		bar([Vector3(x + 0.05, _h + 0.005, _dp - 0.02), Vector3(x + 0.05, _h - 0.01, _dp + 0.004), Vector3(x + 0.05, _h - 0.17, _dp + 0.004)], 0.014, CHEESE, 5)
		detail(false)


# ------------------------------------------------------------------ for customers

## Sauce, by how sorry you will be.
func _ts_saucebar() -> void:
	_cabinet(0, _w, _h - 0.05, _dp, _t("main"), maxi(2, int(_w / 0.55)))
	_shabby(0.0, _w, 0.14, _h - 0.08, _dp + 0.004)
	soft(-0.01, _w + 0.01, _h - 0.05, _h, 0, _dp + 0.01, 0.012, _t("table"))
	var n := 4
	for q in n:
		var a := lerpf(0.03, _w - 0.03, float(q) / n) + 0.008
		var b := lerpf(0.03, _w - 0.03, float(q + 1) / n) - 0.008
		var c := Color(SAUCES[q], K.PLASTIC / 255.0)
		box(a, b, _h, _h + 0.20, 0.06, 0.08, c)
		box(a, b, _h, _h + 0.12, 0.08, _dp - 0.08, c, SIDES)
		_packets_in(a + 0.012, b - 0.012, 0.085, _dp - 0.09, _h + 0.10)
		# How hot: that many tacos.
		detail(true)
		for k in 4 - q:
			_ball(Vector3(lerpf(a, b, (k + 0.5) / (4 - q)), _h + 0.05, _dp - 0.075), 0.017, CHILI if q != 0 else CORN)
		detail(false)
	box(0.0, _w, _h + 0.20, _h + 0.48, 0.02, 0.05, _t("wood"))
	print_front(_w * 0.5 - 0.13, _w * 0.5 + 0.13, _h + 0.21, _h + 0.47, 0.052, print_of(K.TS_POSTER_C))
	note(_w * 0.5 + 0.30, _h + 0.33, 0.052, 0.20, CASH_ONLY, -0.1)
	detail(true)
	for _q in 5:
		_packet(rng.randf_range(0.05, _w - 0.05), 0.0, _dp + 0.0, 0.03)
	detail(false)


## A trash can in its cabinet. Nobody has been.
func _ts_bin() -> void:
	var n: int = _opt("doors", 1)
	var high := _h - 0.22
	box(0, _w, 0.06, high - 0.03, 0, _dp - 0.02, _t("wood"), ALL & ~TOP, true)
	box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES)
	soft(-0.01, _w + 0.01, high - 0.03, high, 0, _dp, 0.010, _t("table"))
	for q in n:
		var a := _w * q / n + 0.03
		var b := _w * (q + 1) / n - 0.03
		soft(a, b, 0.09, high - 0.42, _dp - 0.02, _dp, 0.006, _t("main"))
		print_front(a + 0.04, b - 0.04, 0.12, 0.12 + b - a - 0.08, _dp + 0.002, print_of(K.TS_THANKS))
		soft(a, b, high - 0.38, high - 0.07, _dp - 0.02, _dp - 0.005, 0.006, BLACK)
		# It comes out at the front.
		for k in 5:
			var c := Vector3(lerpf(a + 0.08, b - 0.08, k / 4.0), high - 0.30 + 0.04 * (k % 3), _dp - 0.02)
			soft(c.x - 0.07, c.x + 0.07, c.y - 0.05, c.y + 0.07, c.z - 0.05, c.z + 0.018, 0.03, St.pick(rng, [WHITE, MASA, LIME, Color(0.80, 0.66, 0.46, K.CARDBOARD / 255.0)]))
		_litter(lerpf(a, b, 0.5), high, _dp * 0.5, (b - a) * 0.40, _dp * 0.34, 0.20, 11)
	for q in (_opt("parts", []) as Array).size():
		_container(_d.parts[q], 0.5, AABB(Vector3(_w * q * 0.5, 0, 0), Vector3(_w * 0.5, _h, _dp)))


## A heap of cups, wrappers and shells.
func _litter(x: float, y: float, z: float, rx: float, rz: float, h: float, n: int) -> void:
	turned(x, z, [Vector2(rx, y), Vector2(rx * 0.8, y + h * 0.3), Vector2(rx * 0.4, y + h * 0.55), Vector2(0.0, y + h * 0.65)], 9, _skin_of(K.TS_PACKETS), 1.0, rz / rx)
	for k in n:
		var a := 2.4 * k + rng.randf()
		var e := sqrt((k + 0.5) / n) * 0.85
		var p := Vector3(x + cos(a) * rx * e, y + h * 0.62 * (1.0 - e), z + sin(a) * rz * e)
		match k % 4:
			0: soft(p.x - 0.05, p.x + 0.05, p.y, p.y + 0.07, p.z - 0.05, p.z + 0.05, 0.025, St.pick(rng, [WHITE, LIME, MASA]))
			1: rod(p + Vector3(0, 0.035, 0), p + Vector3(cos(a) * 0.10, 0.05, sin(a) * 0.10), 0.034, St.pick(rng, [LIME, CHILI, WHITE]), 7)
			2: inside(Transform3D(Basis(Vector3.UP, a), p), func(): taco(0.06, false, 6))
			_: _packet(p.x, p.y + 0.03, p.z)


func _ts_booth() -> void:
	var type: String = _opt("type", "vinyl")
	var bench := 0.52
	for s in 2:
		inside(Transform3D.IDENTITY if s == 0 else Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3(_w, 0, _dp)), _sad_bench.bind(type, 0.45, bench))
	var x0 := bench + 0.06
	var x1 := _w - bench - 0.06
	soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, _t("table"))
	if type == "pallet":
		for y: float in [0.0, 0.36]:
			soft(_w * 0.5 - 0.17, _w * 0.5 + 0.17, y, y + 0.35, _dp * 0.5 - 0.17, _dp * 0.5 + 0.17, 0.01, Color(SAUCES[2 if y > 0.0 else 1], K.PLASTIC / 255.0))
	else:
		turned(_w * 0.5, _dp * 0.45, [Vector2(0.20, 0.0), Vector2(0.19, 0.02), Vector2(0.03, 0.045), Vector2(0.03, 0.715)], 10, _t("metal"))
	for q in 2:
		if rng.randf() < 0.55:
			_tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), PI * 0.5 * (1.0 if q == 0 else -1.0) + rng.randf_range(-0.6, 0.6))
	detail(true)
	for _q in rng.randi_range(0, 5):
		_packet(rng.randf_range(x0 + 0.03, x1 - 0.03), 0.746, rng.randf_range(0.06, _dp - 0.12))
	detail(false)


## One bench, its back at x = 0.
func _sad_bench(type: String, y: float, bench: float) -> void:
	match type:
		"pallet":
			for q in 4:
				var y0 := 0.02 + 0.10 * q
				box(0.0, bench - 0.02, y0, y0 + 0.02, 0.01, _dp - 0.02, PALLET)
				if q < 3:
					for z: float in [0.02, _dp * 0.5 - 0.05, _dp - 0.13]:
						box(0.02, bench - 0.04, y0 + 0.02, y0 + 0.10, z, z + 0.09, PALLET.darkened(0.15))
			soft(0.06, bench, 0.36, y + 0.02, 0.02, _dp - 0.04, 0.04, _skin_of(K.TS_SERAPE))
			for q in 4:
				var y0 := y + 0.06 + (_h - y - 0.10) * q / 4.0
				box(0.01, 0.035, y0, y0 + (_h - y) * 0.17, 0.0, _dp, PALLET)
			for z: float in [0.06, _dp - 0.13]:
				box(0.0, 0.012, 0.0, _h, z, z + 0.07, PALLET.darkened(0.2))
		"tile":
			# Masonry, for easy hosing.
			box(0.0, 0.14, 0.0, _h, 0.0, _dp, MASA)
			side(0.143, y, _h - 0.02, 0.0, _dp, _skin_of(K.TS_TILE), true)
			box(0.14, bench - 0.03, 0.0, y - 0.05, 0.0, _dp - 0.01, MASA, SIDES)
			front(0.0, bench - 0.03, 0.0, y - 0.05, _dp + 0.001, _skin_of(K.TS_TILE))
			soft(0.13, bench, y - 0.06, y + 0.02, 0.0, _dp - 0.01, 0.025, _skin_of(K.TS_SERAPE))
		_:
			box(0.0, bench, 0.0, 0.12, 0.05, _dp - 0.04, BLACK, SIDES)
			box(0.02, bench - 0.02, 0.12, y - 0.10, 0.02, _dp - 0.02, _t("wood"), SIDES, true)
			soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.045, _t("seat"))
			soft(0.0, 0.15, y - 0.10, _h, 0.01, _dp - 0.01, 0.045, _t("seat"))
			# Where the stuffing wanted out.
			detail(true)
			for _q in 2:
				var z := rng.randf_range(0.2, _dp - 0.2)
				var a := rng.randf_range(-0.5, 0.5)
				inside(Transform3D(Basis(Vector3.UP, a), Vector3(bench * 0.60, y + 0.021, z)), func(): flat(-0.12, 0.12, -0.026, 0.026, 0.0, TAPE))
				inside(Transform3D(Basis(Vector3.UP, a + 1.4), Vector3(bench * 0.60, y + 0.022, z)), func(): flat(-0.09, 0.09, -0.026, 0.026, 0.0, TAPE))
			_ball(Vector3(0.14, y + 0.26, _dp * 0.7), 0.028, Color(0.92, 0.86, 0.60, K.QUILT / 255.0))
			detail(false)


func _ts_table() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	match String(_opt("type", "square")):
		"spool":
			for y: float in [0.0, _h - 0.05]:
				turned(x, z, [Vector2(0.0, y), Vector2(_w * 0.49, y), Vector2(_w * 0.49, y + 0.05), Vector2(0.0, y + 0.05)], 16, PALLET)
			turned(x, z, [Vector2(_w * 0.24, 0.05), Vector2(_w * 0.24, _h - 0.05)], 12, PALLET.darkened(0.12))
		"drum":
			turned(x, z, [Vector2(0.27, 0.0), Vector2(0.27, 0.24), Vector2(0.285, 0.25), Vector2(0.27, 0.26), Vector2(0.27, 0.48), Vector2(0.285, 0.49), Vector2(0.27, 0.50), Vector2(0.27, _h - 0.03)], 16, Color(SAUCES[int(_l.get("theme", 0)) % 4], K.CHIPPED / 255.0))
			turned(x, z, [Vector2(0.0, _h - 0.03), Vector2(_w * 0.49, _h - 0.03), Vector2(_w * 0.49, _h), Vector2(0.0, _h)], 16, _t("table"))
			print_front(x - 0.11, x + 0.11, 0.27, 0.47, z + 0.288, print_of(K.TS_FACE))
		"door":
			# It was the restroom's.
			box(0, _w, _h - 0.04, _h, 0, _dp, Color(0.52, 0.62, 0.36, K.CHIPPED / 255.0), ALL)
			for q in 2:
				soft(_w * (0.08 + 0.46 * q), _w * (0.46 + 0.46 * q), _h - 0.002, _h + 0.004, 0.09, _dp - 0.09, 0.002, Color(0.46, 0.56, 0.32, K.CHIPPED / 255.0))
			detail(true)
			_ball(Vector3(_w - 0.05, _h + 0.02, z), 0.026, St.BRASS)
			detail(false)
			for s: float in [0.18, _w - 0.18]:
				for y: float in [0.0, 0.35]:
					soft(s - 0.16, s + 0.16, y, y + 0.345, z - 0.16, z + 0.16, 0.01, Color(SAUCES[(int(s * 9.0) + int(y * 4.0)) % 4], K.PLASTIC / 255.0))
		_:
			# One leg is short: napkins.
			soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, _t("table"))
			for p in _corners(0.06):
				var short := 0.03 if p.x < x and p.y > z else 0.0
				rod(Vector3(p.x, short, p.y), Vector3(p.x, _h - 0.03, p.y), 0.018, _t("metal"), 6)
			detail(true)
			thing("napkins")
			for q in 3:
				box(0.02, 0.10, 0.01 * q, 0.01 * q + 0.008, _dp - 0.11, _dp - 0.02, WHITE)
			done()
			detail(false)
	detail(true)
	for _q in rng.randi_range(0, 3):
		_packet(rng.randf_range(_w * 0.3, _w * 0.7), _h + 0.005, rng.randf_range(_dp * 0.3, _dp * 0.7))
	detail(false)


func _ts_chair() -> void:
	var y := 0.45
	match String(_opt("type", "")):
		"crate":
			var c := Color(SAUCES[rng.randi() % 4], K.PLASTIC / 255.0)
			for q in 3:
				var y0 := (_h - 0.04) * q / 3.0
				box(0.0, _w, y0, y0 + 0.05, 0.0, _dp, c, SIDES)
			for p in _corners(0.018):
				box(p.x - 0.018, p.x + 0.018, 0.0, _h - 0.05, p.y - 0.018, p.y + 0.018, c, SIDES)
			box(0.0, _w, _h - 0.09, _h - 0.03, 0.0, _dp, c)
			soft(0.03, _w - 0.03, _h - 0.03, _h, 0.03, _dp - 0.03, 0.012, _t("seat2"))
		"patio":
			# White, once.
			var c := Color(0.88, 0.86, 0.78, K.PLASTIC / 255.0)
			for p in _corners(0.03):
				rod(Vector3(p.x, 0.0, p.y), Vector3(lerpf(p.x, _w * 0.5, 0.10), y - 0.02, lerpf(p.y, _dp * 0.5, 0.10)), 0.020, c, 5)
			soft(0.02, _w - 0.02, y - 0.03, y, 0.04, _dp - 0.01, 0.012, c)
			for q in 5:
				var x := 0.05 + (_w - 0.10) * q / 4.0
				box(x - 0.022, x + 0.022, y, _h - 0.05, 0.02, 0.035, c)
			soft(0.01, _w - 0.01, _h - 0.08, _h, 0.01, 0.045, 0.015, c)
			for x: float in [0.0, _w - 0.04]:
				soft(x, x + 0.04, y + 0.18, y + 0.205, 0.02, _dp - 0.06, 0.010, c)
				rod(Vector3(x + 0.02, y - 0.02, _dp - 0.08), Vector3(x + 0.02, y + 0.18, _dp - 0.08), 0.014, c, 5)
			if rng.randf() < 0.5:
				tape(_w * 0.5, _h - 0.16, 0.037, 0.24, 0.5)
		_:
			# Folds, sometimes with you in it.
			var m := _t("metal")
			for x: float in [0.02, _w - 0.02]:
				rod(Vector3(x, 0.0, _dp - 0.03), Vector3(x, _h, 0.04), 0.012, m, 5)
				rod(Vector3(x, 0.0, 0.03), Vector3(x, y, _dp - 0.10), 0.012, m, 5)
			soft(0.03, _w - 0.03, y - 0.02, y + 0.01, 0.08, _dp - 0.02, 0.012, _t("seat"))
			inside(Transform3D(Basis(Vector3.RIGHT, -0.38), Vector3(0, _h - 0.22, 0.13)), func(): soft(0.02, _w - 0.02, 0.0, 0.20, -0.01, 0.012, 0.008, _t("seat2")))


## Under the leak.
func _ts_leak() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(_w * 0.49, 0.004), Vector2(_w * 0.40, 0.008), Vector2(0.0, 0.009)], 13, Color(0.50, 0.44, 0.34, K.GLASS_TOP / 255.0), 1.0, _dp / _w)
	turned(x, z, [Vector2(0.12, 0.0), Vector2(0.155, 0.32), Vector2(0.165, 0.32), Vector2(0.165, 0.34), Vector2(0.145, 0.34), Vector2(0.140, 0.28)], 13, _some_sauce())
	turned(x, z, [Vector2(0.142, 0.29), Vector2(0.0, 0.29)], 13, Color(0.42, 0.33, 0.20, K.GLASS_TOP / 255.0))
	detail(true)
	bar([Vector3(x - 0.155, 0.32, z), Vector3(x - 0.08, 0.22, z + 0.17), Vector3(x + 0.08, 0.22, z + 0.17), Vector3(x + 0.155, 0.32, z)], 0.006, STEEL, 4)
	# Something floats in it.
	inside(Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(x + 0.03, 0.29, z - 0.03)), func(): taco(0.05, false, 6))
	detail(false)


func _ts_statue() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.33, 0.0), Vector2(0.33, 0.16), Vector2(0.30, 0.17), Vector2(0.0, 0.17)], 16, CHILI)
	note(_w * 0.5, 0.10, _dp * 0.5 + 0.335, 0.15, NO_LICKING, 0.1)
	inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), Vector3(_w * 0.5, 0.17, _dp * 0.5)), func(): mascot(0.0, 0.0, _h - 0.17))


## Twenty-five cents for a minute on a taco. It took the coins, at least.
func _ts_ride() -> void:
	var x := _w * 0.52
	var z := _dp * 0.5
	soft(0.0, _w, 0.0, 0.20, 0.0, _dp, 0.03, LIME)
	front(0.05, _w - 0.05, 0.04, 0.17, _dp + 0.002, CORN)
	turned(x, z, [Vector2(0.10, 0.20), Vector2(0.06, 0.24), Vector2(0.06, 0.52)], 10, DARK_STEEL)
	# He leans: one of the bolts is gone.
	inside(Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, -0.10), Vector3(x, 0.52, z)), func():
		taco(_w * 0.40, true)
		soft(-0.17, 0.17, _w * 0.44, _w * 0.44 + 0.10, -0.16, 0.16, 0.05, CHILI))
	box(0.02, 0.24, 0.20, 0.98, 0.04, 0.24, CHILI)
	print_front(0.04, 0.22, 0.72, 0.90, 0.242, print_of(K.TS_FACE))
	detail(true)
	box(0.10, 0.16, 0.58, 0.66, 0.24, 0.25, St.CHROME)
	box(0.125, 0.135, 0.60, 0.64, 0.25, 0.252, BLACK)
	detail(false)
	note(_w * 0.60, 0.72, _dp * 0.5 + _w * 0.14, 0.30, BROKEN, -0.14)


## Tacos from a machine. B4 has been stuck since spring.
func _ts_vending() -> void:
	box(0, _w, 0.06, _h, 0, _dp - 0.03, CHILI)
	box(0.04, _w - 0.04, 0.0, 0.06, 0.04, _dp - 0.08, BLACK, SIDES)
	var b := _w * 0.72
	soft(0.02, _w - 0.02, 0.10, _h - 0.02, _dp - 0.03, _dp - 0.005, 0.01, _t("main"))
	print_front(0.05, b, _h - 0.62 - (b - 0.05) * 0.9, _h - 0.62, _dp - 0.003, print_of(K.TS_TACOS))
	name_sign(0.06, _w - 0.06, _h - 0.08 - (_w - 0.12) * 0.2, _h - 0.08, _dp - 0.003)
	print_front(0.05, 0.05 + 0.34, _h - 0.60, _h - 0.26, _dp - 0.003, print_of(K.TS_FACE))
	box(0.08, b - 0.03, 0.20, 0.36, _dp - 0.005, _dp, BLACK)
	detail(true)
	for q in 6:
		var x := b + 0.05 + 0.055 * (q % 2)
		box(x, x + 0.04, 1.02 + 0.055 * (q / 2), 1.06 + 0.055 * (q / 2), _dp - 0.005, _dp + 0.004, MASA)
	box(b + 0.05, b + 0.14, 0.86, 0.88, _dp - 0.005, _dp, BLACK)
	detail(false)
	tape(_w * 0.40, 0.90, _dp, 0.42, 0.5)
	if rng.randf() < 0.5:
		note(b + 0.03, _h - 0.42, _dp, 0.24, BROKEN, 0.1)


## Somebody was asked to put them away.
func _ts_packetpile() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(0.49 * _w, 0.0), Vector2(0.40 * _w, _h * 0.32), Vector2(0.26 * _w, _h * 0.66), Vector2(0.12 * _w, _h * 0.92), Vector2(0.0, _h * 0.97)], 12, _skin_of(K.TS_PACKETS), 1.0, _dp / _w)
	for k in 26:
		var a := 2.4 * k
		var e := sqrt((k + 0.5) / 26.0)
		_packet(x + cos(a) * _w * 0.42 * e, _h * 0.94 * (1.0 - e * 0.94) + 0.01, z + sin(a) * _dp * 0.42 * e, 0.045)


func _ts_fan() -> void:
	var c := Vector3(_w * 0.5, _h - _w * 0.5, _dp * 0.5)
	turned(c.x, c.z, [Vector2(0.20, 0.0), Vector2(0.19, 0.04), Vector2(0.03, 0.06), Vector2(0.022, c.y)], 12, DARK_STEEL)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c), func():
		for y: float in [-0.08, 0.08]:
			turned(0.0, 0.0, [Vector2(_w * 0.47, y - 0.008), Vector2(_w * 0.49, y), Vector2(_w * 0.47, y + 0.008)], 18, GREASY)
		turned(0.0, 0.0, [Vector2(0.0, -0.14), Vector2(0.07, -0.13), Vector2(0.08, -0.02), Vector2(0.05, 0.07), Vector2(0.0, 0.08)], 10, LIME))
	detail(true)
	for q in 12:
		var v := Vector3(cos(TAU * q / 12.0), sin(TAU * q / 12.0), 0.0) * _w * 0.48
		for z: float in [-0.08, 0.08]:
			rod(c + Vector3(0, 0, z * 1.2), c + v + Vector3(0, 0, z), 0.003, GREASY, 3)
	detail(false)
	for q in 3:
		# (There used to be four.)
		var a := TAU * q / 4.0 + 0.4
		var v := Vector3(cos(a), sin(a), 0.0)
		var s := Vector3(-sin(a), cos(a), 0.0)
		quad(c + v * 0.05 - s * 0.03, c + v * _w * 0.42 - s * 0.09 + Vector3(0, 0, 0.03), c + v * _w * 0.42 + s * 0.09 - Vector3(0, 0, 0.03), c + v * 0.05 + s * 0.03, Vector3.BACK, CORN, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))


# ------------------------------------------------------------------ on the walls

func _ts_grade() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.004, CHAR)
	print_front(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, print_of(K.TS_GRADE))


func _ts_note() -> void:
	inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08)), Vector3(_w * 0.5, _h * 0.5, 0.0)), func():
		quarter(-_w * 0.46, _w * 0.46, -_h * 0.46, _h * 0.46, _dp, K.TS_NOTES, _opt("which", 0)))


## A taco in neon. Half of it works.
func _ts_neon() -> void:
	box(0, _w, 0, _h, 0, 0.025, BLACK)
	var on := Color(0.98, 0.80, 0.30, K.AM_LAMP / 255.0)
	var off := Color(0.42, 0.38, 0.32, K.ENAMEL / 255.0)
	var r := minf(_w * 0.42, _h * 0.62)
	var c := Vector3(_w * 0.5, _h * 0.20, 0.05)
	var pts := []
	for k in 13:
		pts.append(c + Vector3(cos(PI * k / 12.0) * r, sin(PI * k / 12.0) * r, 0.0))
	bar(pts.slice(0, 8), 0.012, on, 5)
	bar(pts.slice(7), 0.012, off, 5)
	bar([pts[12], pts[0]], 0.012, on, 5)
	pts.clear()
	for k in 14:
		var a := PI * (0.06 + 0.88 * k / 13.0)
		pts.append(c + Vector3(cos(a), sin(a), 0.0) * (r * (1.10 if k % 2 else 1.20)))
	bar(pts, 0.010, LIME, 5)
	for x: float in [-0.3, 0.3]:
		rod(c + Vector3(x * r, r * 0.42, 0), c + Vector3(x * r, r * 0.56, 0), 0.014, on if x < 0.0 else off, 5)
	bar([c + Vector3(-r * 0.34, r * 0.20, 0), c + Vector3(0, r * 0.12, 0), c + Vector3(r * 0.34, r * 0.24, 0)], 0.010, on, 5)
	detail(true)
	bar([Vector3(_w * 0.86, 0.0, 0.03), Vector3(_w * 0.90, -0.12, 0.012), Vector3(_w * 0.88, -0.30, 0.012)], 0.006, BLACK, 4)
	detail(false)


## The founder.
func _ts_trophy() -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, _h * 0.45, 0.0)), func():
		turned(0.0, 0.0, [Vector2(_h * 0.44, 0.0), Vector2(_h * 0.44, 0.025), Vector2(_h * 0.40, 0.04), Vector2(0.0, 0.04)], 20, _t("wood"), _w / _h, 1.0))
	inside(Transform3D(Basis(Vector3.BACK, 0.05), Vector3(_w * 0.5, _h * 0.22, 0.15)), func(): taco(_w * 0.36, true))
	soft(_w * 0.5 - 0.11, _w * 0.5 + 0.11, _h * 0.07, _h * 0.07 + 0.05, 0.03, 0.05, 0.005, St.BRASS)


## Blue light for flies. The tray is full.
func _ts_zapper() -> void:
	box(0, _w, _h - 0.05, _h, 0, _dp, DARK_STEEL)
	box(0, _w, 0, 0.05, 0, _dp, DARK_STEEL)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.05, _h - 0.05, 0, _dp, DARK_STEEL)
	front(0.03, _w - 0.03, 0.05, _h - 0.05, 0.01, Color(0.36, 0.34, 0.66, K.ENAMEL / 255.0))
	for y: float in [0.36, 0.64]:
		rod(Vector3(0.04, _h * y, _dp * 0.5), Vector3(_w - 0.04, _h * y, _dp * 0.5), 0.016, Color(0.72, 0.70, 1.0, K.AM_LAMP / 255.0), 6)
	detail(true)
	for q in 9:
		var x := lerpf(0.05, _w - 0.05, q / 8.0)
		rod(Vector3(x, 0.05, _dp - 0.01), Vector3(x, _h - 0.05, _dp - 0.01), 0.003, GREASY, 3)
	for q in 12:
		_ball(Vector3(rng.randf_range(0.04, _w - 0.04), 0.057, rng.randf_range(0.02, _dp - 0.02)), 0.008, BLACK)
	detail(false)


# ------------------------------------------------------------------ the kitchen

func _ts_griddle() -> void:
	_container("warming drawers", 1.0, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_cabinet(0, _w, _h - 0.12, _dp, GREASY, 0, 2)
	box(0, _w, _h - 0.12, _h, 0, _dp, GREASY)
	print_top(0.03, _w - 0.03, 0.10, _dp - 0.08, _h + 0.002, print_of(K.TS_GRILL))
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, _h, _h + 0.10, 0.02, _dp - 0.10, STEEL)
	box(0, _w, _h, _h + 0.20, 0.0, 0.03, GREASY)
	turned(_w * 0.30, _dp * 0.42, [Vector2(0.19, _h), Vector2(0.13, _h + 0.05), Vector2(0.06, _h + 0.08), Vector2(0.0, _h + 0.085)], 11, _skin_of(K.TS_MEAT))
	detail(true)
	for q in 4:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * (0.2 + 0.2 * q), _h - 0.06, _dp)), func(): turned(0, 0, [Vector2(0.022, 0.0), Vector2(0.018, 0.025), Vector2(0.0, 0.026)], 8, LIME if q != 2 else TAPE))
	box(_w * 0.62, _w * 0.62 + 0.12, _h + 0.004, _h + 0.010, _dp * 0.42, _dp * 0.42 + 0.10, STEEL)
	rod(Vector3(_w * 0.62 + 0.06, _h + 0.01, _dp * 0.42 + 0.10), Vector3(_w * 0.62 + 0.08, _h + 0.07, _dp + 0.02), 0.009, BLACK, 5)
	detail(false)


## The line: shell, meat*, beans, green, orange, next.
func _ts_line() -> void:
	_container("refrigerated drawers", 0.75, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_container("topping pans", 0.25, AABB(Vector3(0, _h, 0), Vector3(_w, 0.30, _dp * 0.6)))
	_cabinet(0, _w, _h - 0.03, _dp, GREASY, 0, 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL)
	var fill := [_skin_of(K.TS_MEAT), _skin_of(K.TS_BEANS), LETTUCE, CHEESE, TOMATO, MASA]
	var n := maxi(4, int(_w / 0.28))
	box(0.02, _w - 0.02, _h, _h + 0.07, 0.04, _dp * 0.56, STEEL)
	for q in n:
		var a := lerpf(0.04, _w - 0.04, float(q) / n) + 0.012
		var b := lerpf(0.04, _w - 0.04, float(q + 1) / n) - 0.012
		soft(a, b, _h + 0.04, _h + rng.randf_range(0.080, 0.12), 0.06, _dp * 0.56 - 0.02, 0.025, fill[q % fill.size()])
	# A rack for shells, standing on their folds.
	for q in int((_w - 0.2) / 0.075):
		if rng.randf() < 0.7:
			inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.12 + 0.075 * q, _h + 0.02, _dp * 0.78)), func(): taco(0.075, false, 6, rng.randf() < 0.6))
	box(0.06, _w - 0.06, _h, _h + 0.02, _dp * 0.68, _dp * 0.90, STEEL)
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, _h, 0.03), Vector3(x, _h + 0.46, 0.03), 0.012, STEEL, 6)
	box(0, _w, _h + 0.44, _h + 0.46, 0.0, 0.26, GREASY)
	note(_w * 0.5, _h + 0.36, 0.035, 0.22, NO_LICKING, -0.06)


func _pail(x: float, y: float, z: float, r: float, h: float, c: Color, open_ := -1) -> void:
	thing("food_pail")
	turned(x, z, [Vector2(r * 0.86, y), Vector2(r * 0.98, y + h * 0.92), Vector2(r, y + h * 0.92), Vector2(r, y + h)] + ([Vector2(0.0, y + h)] if open_ < 0 else [Vector2(r * 0.92, y + h), Vector2(r * 0.90, y + h * 0.86)]), 12, c)
	if open_ >= 0:
		turned(x, z, [Vector2(r * 0.92, y + h * 0.86), Vector2(r * 0.4, y + h * 0.93), Vector2(0.0, y + h * 0.95)], 12, _skin_of(open_))
	done()


func _ts_pails() -> void:
	var r := minf(_w * 0.245, _dp * 0.49)
	for q in 2:
		var x := _w * (0.25 + 0.5 * q)
		var n := 3 - q
		var h := (_h - 0.02) / 3.0
		for k in n:
			thing("food_pail")
			_pail(x + rng.randf_range(-0.01, 0.01), h * k, _dp * 0.5, r, h, [MASA, LIME, CORN][(k + q) % 3], [K.TS_MEAT, K.TS_BEANS][q] if k == n - 1 else -1)
			detail(true)
			print_front(x - r * 0.5, x + r * 0.5, h * k + h * 0.18, h * k + h * 0.18 + r, _dp * 0.5 + r * 0.985, print_of(K.TS_BOXES))
			detail(false)
			done()


## Balls of dough go in. Something flat comes out.
func _ts_press() -> void:
	soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, GREASY)
	for p in _corners(0.05):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h - 0.03, p.y), 0.02, STEEL, 7)
	box(0.03, _w - 0.03, 0.24, 0.265, 0.03, _dp - 0.03, STEEL)
	for q in int((_w - 0.1) / 0.36):
		# Sacks of flour.
		soft(0.08 + 0.36 * q, 0.40 + 0.36 * q, 0.265, 0.265 + rng.randf_range(0.20, 0.32), 0.10, _dp - 0.10, 0.08, Color(0.86, 0.80, 0.66, K.CLOTH / 255.0))
	var x := _w * 0.30
	var z := _dp * 0.48
	turned(x, z, [Vector2(0.18, _h), Vector2(0.18, _h + 0.05), Vector2(0.0, _h + 0.05)], 14, DARK_STEEL)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(x, _h + 0.07, z - 0.17)), func():
		turned(0.0, 0.17, [Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.18, 0.05), Vector2(0.0, 0.05)], 14, DARK_STEEL)
		rod(Vector3(0, 0.06, 0.05), Vector3(0, 0.09, 0.46), 0.014, CHILI, 6))
	turned(x, z, [Vector2(0.06, _h + 0.05), Vector2(0.05, _h + 0.09), Vector2(0.0, _h + 0.10)], 9, MASA)
	for k in rng.randi_range(5, 12):
		turned(_w * 0.72 + rng.randf_range(-0.012, 0.012), z, [Vector2(0.0, _h + 0.007 * k), Vector2(0.145, _h + 0.007 * k), Vector2(0.145, _h + 0.007 * k + 0.006), Vector2(0.0, _h + 0.007 * k + 0.006)], 13, MASA.darkened(0.04 * (k % 3)))


## Trays of empty shells on wheels, one of which turns.
func _ts_shellrack() -> void:
	for p in _corners(0.02):
		box(p.x - 0.015, p.x + 0.015, 0.09, _h, p.y - 0.015, p.y + 0.015, GREASY, SIDES | TOP)
		_ball(Vector3(p.x, 0.045, p.y), 0.045, BLACK)
	var n := int((_h - 0.2) / 0.22)
	for q in n:
		var y := 0.16 + 0.22 * q
		box(0.02, _w - 0.02, y, y + 0.02, 0.02, _dp - 0.02, STEEL)
		var x := 0.10
		while x < _w - 0.08:
			if rng.randf() < 0.86:
				thing("taco_shell")
				inside(Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(1.0, 1.0, 2.0)), Vector3(x, y + 0.022, _dp * 0.5)), func(): taco(0.095, false, 5, false))
				done()
			x += 0.075


## Five microwaves are a kitchen.
func _ts_microwaves() -> void:
	var n := 4
	box(0.0, _w, 0.0, 0.10, 0.02, _dp - 0.02, DARK_STEEL)
	var y := 0.10
	for q in n:
		var h := (_h - 0.10) / n
		var c: Color = [WHITE, BLACK, Color(0.80, 0.74, 0.58, K.PLASTIC / 255.0), GREASY][(q + rng.randi() % 2) % 4]
		var o := rng.randf_range(0.0, 0.03)
		thing("microwave")
		soft(o, _w - 0.03 + o, y, y + h - 0.004, 0.02, _dp - 0.02, 0.012, c)
		box(o + 0.03, _w * 0.68, y + 0.04, y + h - 0.04, _dp - 0.02, _dp - 0.012, SCREEN)
		detail(true)
		box(_w * 0.74, _w * 0.90, y + h - 0.09, y + h - 0.05, _dp - 0.02, _dp - 0.014, Color(0.40, 0.90, 0.50, K.AM_LAMP / 255.0) if q != 1 else BLACK)
		for k in 6:
			box(_w * 0.74 + 0.034 * (k % 3), _w * 0.74 + 0.034 * (k % 3) + 0.024, y + 0.05 + 0.034 * (k / 3), y + 0.074 + 0.034 * (k / 3), _dp - 0.02, _dp - 0.015, MASA)
		detail(false)
		if q == 1:
			note(_w * 0.36, y + h * 0.5, _dp - 0.011, h * 0.62, BROKEN, 0.12)
		done()
		y += h


func _ts_kettle() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	var r := minf(_w, _dp) * 0.42
	for s: float in [-1.0, 1.0]:
		box(x + s * (r + 0.035) - 0.03, x + s * (r + 0.035) + 0.03, 0.0, _h * 0.72, z - 0.10, z + 0.10, GREASY)
	turned(x, z, [Vector2(0.0, 0.22), Vector2(r * 0.55, 0.26), Vector2(r * 0.92, 0.42), Vector2(r, 0.62), Vector2(r, _h - 0.12), Vector2(r * 1.05, _h - 0.10), Vector2(r * 1.05, _h - 0.07), Vector2(r * 0.94, _h - 0.07), Vector2(r * 0.94, _h - 0.14)], 18, GREASY)
	turned(x, z, [Vector2(r * 0.95, _h - 0.15), Vector2(r * 0.4, _h - 0.12), Vector2(0.0, _h - 0.11)], 16, _skin_of(K.TS_BEANS))
	detail(true)
	for q in 4:
		# It ran over.
		var a := 0.6 + 0.5 * q
		bar([Vector3(x + cos(a) * r * 1.05, _h - 0.08, z + sin(a) * r * 1.05), Vector3(x + cos(a) * r * 1.03, _h - 0.20 - 0.07 * (q % 3), z + sin(a) * r * 1.03)], 0.022, Color(0.52, 0.33, 0.23, K.PLASTIC / 255.0), 5)
	rod(Vector3(x - 0.05, _h - 0.18, z), Vector3(x + r * 0.9, _h + 0.24, z + 0.06), 0.014, PALLET, 6)
	detail(false)


# ------------------------------------------------------------------ the crew

## The night shift ends in here.
func _ts_cot() -> void:
	for p in _corners(0.05):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, 0.34, p.y), 0.016, DARK_STEEL, 6)
	box(0.0, _w, 0.32, 0.36, 0.0, _dp, _t("metal"))
	soft(0.01, _w - 0.01, 0.35, _h - 0.07, 0.01, _dp - 0.01, 0.05, Color(0.78, 0.74, 0.62, K.QUILT / 255.0))
	soft(_w * 0.34, _w, _h - 0.10, _h - 0.02, -0.0, _dp, 0.03, _skin_of(K.TS_SERAPE))
	soft(0.04, _w * 0.22, _h - 0.08, _h, 0.08, _dp - 0.08, 0.05, WHITE)


func _ts_lockers() -> void:
	var n: int = _opt("doors", 3)
	box(0, _w, 0.08, _h, 0, _dp - 0.02, GREASY)
	box(0.02, _w - 0.02, 0, 0.08, 0.03, _dp - 0.06, BLACK, SIDES)
	for q in n:
		var a := _w * q / n + 0.008
		var b := _w * (q + 1) / n - 0.008
		var c := Color(SAUCES[(q + rng.randi() % 2) % 4], K.CHIPPED / 255.0) if q != 1 else Color(0.56, 0.58, 0.56, K.RUSTY / 255.0)
		box(a, b, 0.10, _h - 0.02, _dp - 0.02, _dp, c, ALL & ~BACK)
		detail(true)
		for k in 3:
			box(a + 0.07, b - 0.07, _h - 0.16 - 0.04 * k, _h - 0.145 - 0.04 * k, _dp, _dp + 0.004, BLACK)
		box(b - 0.06, b - 0.035, 0.98, 1.10, _dp, _dp + 0.018, DARK_STEEL)
		detail(false)
	_tape_somewhere(0.05, _w - 0.05, 0.4, _h - 0.4, _dp + 0.003, 2)


# ------------------------------------------------------------------ the stock room and the cooler

func _ts_shelf() -> void:
	var stocked: String = _opt("goods", "cans")
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.013, GREASY, 6)
	for q in 4:
		var y := 0.16 + (_h - 0.34) * q / 3.0
		var room := (_h - 0.34) / 3.0 - 0.08
		flat(0, _w, 0, _dp, y, Color(0.62, 0.64, 0.65, K.MESH / 255.0))
		box(0, _w, y - 0.03, y, _dp - 0.008, _dp, STEEL, FRONT | BACK)
		if q == 3:
			room = 0.16
		var a := 0.02 + rng.randf_range(0.0, 0.10)
		var b := _w - 0.02 - rng.randf_range(0.0, 0.16)
		match stocked:
			"cans":
				var h := minf(room, 0.24)
				var c := _skin_of(K.TS_CANS)
				var s := shift
				shift = Vector2.ZERO
				var since := _b.v.size()
				quad(Vector3(a, y, _dp - 0.04), Vector3(b, y, _dp - 0.04), Vector3(b, y + h, _dp - 0.04), Vector3(a, y + h, _dp - 0.04), Vector3.BACK, c, Vector2(0.2 * q, 0.0), Vector2(0.2 * q + (b - a), 0.0), Vector2(0.2 * q + (b - a), 0.8), Vector2(0.2 * q, 0.8))
				shift = s
				for x: float in [a, b]:
					side(x, y, y + h, 0.05, _dp - 0.04, STEEL, x == b)
				flat(a, b, 0.05, _dp - 0.04, y + h, STEEL)
				goods("big_cans", since, a, b)
			"shells":
				var h := minf(room, 0.25)
				for k in 2:
					thing("shell_carton")
					box(lerpf(a, b, k * 0.5) + 0.01, lerpf(a, b, k * 0.5 + 0.5) - 0.01, y, y + h, 0.04, _dp - 0.05, KRAFT, ALL & ~FRONT)
					var u := 0.25 * ((q + k) % 4)
					patch(lerpf(a, b, k * 0.5) + 0.01, lerpf(a, b, k * 0.5 + 0.5) - 0.01, y, y + h, _dp - 0.05, print_of(K.TS_SHELLS), 0.0, 1.0, u, u + 0.25)
					done()
			"packets":
				var n := maxi(2, int((b - a) / 0.36))
				for k in n:
					var x0 := lerpf(a, b, float(k) / n) + 0.01
					var x1 := lerpf(a, b, float(k + 1) / n) - 0.01
					var h := minf(room, 0.20)
					thing("packet_box")
					box(x0, x1, y, y + h, 0.04, _dp - 0.04, Color(SAUCES[(q + k) % 4], K.PLASTIC / 255.0), SIDES)
					flat(x0 + 0.008, x1 - 0.008, 0.05, _dp - 0.05, y + h - 0.02, _skin_of(K.TS_PACKETS))
					done()
			_:
				var n := maxi(2, int((b - a) / 0.34))
				for k in n:
					if rng.randf() < 0.85:
						var x0 := lerpf(a, b, float(k) / n) + 0.01
						var x1 := lerpf(a, b, float(k + 1) / n) - 0.01
						if (k + q) % 3 == 1:
							_pail((x0 + x1) * 0.5, y, _dp * 0.5, minf((x1 - x0) * 0.48, _dp * 0.44), minf(room, 0.28), MASA)
						else:
							_patty_box(x0, x1, y, y + minf(room, 0.28), 0.04, _dp - 0.04)


## Sauce by the drum.
func _ts_drum() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	var r := _w * 0.48
	turned(x, z, [Vector2(r * 0.97, 0.0), Vector2(r * 0.97, _h * 0.32), Vector2(r, _h * 0.335), Vector2(r * 0.97, _h * 0.35), Vector2(r * 0.97, _h * 0.65), Vector2(r, _h * 0.665), Vector2(r * 0.97, _h * 0.68), Vector2(r * 0.97, _h - 0.03), Vector2(r, _h - 0.02), Vector2(r * 0.95, _h), Vector2(r * 0.93, _h - 0.025), Vector2(0.0, _h - 0.025)], 18, Color(SAUCES[rng.randi() % 3], K.CHIPPED / 255.0))
	print_front(x - r * 0.5, x + r * 0.5, _h * 0.37, _h * 0.37 + r, z + r * 0.99, print_of(K.TS_POSTER_C))
	detail(true)
	turned(x + r * 0.5, z, [Vector2(0.035, _h - 0.025), Vector2(0.035, _h), Vector2(0.0, _h)], 8, DARK_STEEL)
	for q in 3:
		var a := 0.9 + 0.5 * q
		rod(Vector3(x + cos(a) * r * 0.99, _h - 0.02, z + sin(a) * r * 0.99), Vector3(x + cos(a) * r * 0.99, _h - 0.16 - 0.10 * q, z + sin(a) * r * 0.99), 0.012, CHILI, 4)
	detail(false)


## A pallet of meat*, thawing.
func _ts_pallet() -> void:
	for q in 5:
		var x := (_w - 0.12) * q / 4.0
		box(x, x + 0.12, 0.10, 0.12, 0.0, _dp, PALLET)
	for z: float in [0.0, _dp * 0.5 - 0.04, _dp - 0.08]:
		box(0.0, _w, 0.0, 0.10, z, z + 0.08, PALLET.darkened(0.12))
	var cols := maxi(2, roundi(_w / 0.42))
	var high := _h - 0.12
	for q in cols:
		for k in 3:
			if k == 2 and q == cols - 1:
				continue
			var o := rng.randf_range(-0.012, 0.012)
			_patty_box(_w * q / cols + 0.012, _w * (q + 1) / cols - 0.012, 0.12 + high * k / 3.0, 0.12 + high * (k + 1) / 3.0 - 0.004, 0.04 + o, _dp - 0.03 + o)
