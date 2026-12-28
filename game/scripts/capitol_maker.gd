class_name CapitolMaker
extends MallMaker
## Builds the designs of FurnitureCapitol. Knows everything the makers before it do. The look has "back", the color of
## the leather, and "house": 1 in the House, -1 in the Senate.

const WAL := Color(0.38, 0.235, 0.15, K.WALNUT / 255.0)
const WAL_LOW := Color(0.29, 0.18, 0.12, K.WALNUT / 255.0)
const WAL_TOP := Color(0.42, 0.27, 0.18, K.BURL / 255.0)
const HIDE := Color(0.42, 0.16, 0.12, K.LEATHER / 255.0)
const BRONZE_ := Color(0.34, 0.25, 0.17, K.HAMMERED / 255.0)
const STONE_ := Color(0.80, 0.78, 0.74, K.MARBLE / 255.0)
const PLATE := Color(0.10, 0.09, 0.09, K.ENAMEL / 255.0)
const UNION := Color(0.14, 0.19, 0.33, K.CLOTH / 255.0)


func _hide() -> Color:
	return _tone(_l.get("back", HIDE), K.LEATHER)


## A raised panel on something's front at depth z; turned: on its back instead.
func _field_of(x0: float, x1: float, y0: float, y1: float, z: float, c: Color, back := false) -> void:
	var f := -1.0 if back else 1.0
	var a := minf(0.05, (x1 - x0) * 0.2)
	var draw := func(p0: Vector2, p1: Vector2, d: float, col: Color) -> void:
		quad(Vector3(p0.x, p0.y, z + d * f), Vector3(p1.x, p0.y, z + d * f), Vector3(p1.x, p1.y, z + d * f), Vector3(p0.x, p1.y, z + d * f), Vector3.BACK * f, col, Vector2(p0.y, p0.x), Vector2(p0.y, p1.x), Vector2(p1.y, p1.x), Vector2(p1.y, p0.x))
	draw.call(Vector2(x0, y0), Vector2(x1, y1), 0.002, c.darkened(0.45))
	draw.call(Vector2(x0 + a * 0.35, y0 + a * 0.35), Vector2(x1 - a * 0.35, y1 - a * 0.35), 0.006, c)
	draw.call(Vector2(x0 + a * 1.2, y0 + a * 1.2), Vector2(x1 - a * 1.2, y1 - a * 1.2), 0.010, c.lightened(0.07))


## A microphone on a goose neck.
func _mic(x: float, y: float, z: float, lean := 0.10) -> void:
	thing("microphone")
	bar([Vector3(x, y, z), Vector3(x, y + 0.17, z + lean * 0.3), Vector3(x, y + 0.24, z + lean)], 0.005, BLACK, 4)
	rod(Vector3(x, y + 0.235, z + lean * 0.95), Vector3(x, y + 0.27, z + lean * 1.45), 0.011, BLACK, 6)
	box(x - 0.045, x + 0.045, y, y + 0.022, z - 0.04, z + 0.05, BLACK)
	done()


## A name in brass on black, for whoever sits opposite.
func _nameplate(x: float, y: float, z: float) -> void:
	thing("name_plate")
	quad(Vector3(x - 0.13, y, z), Vector3(x + 0.13, y, z), Vector3(x + 0.13, y + 0.065, z + 0.025), Vector3(x - 0.13, y + 0.065, z + 0.025), Vector3(0, 0.36, -0.93), PLATE, Vector2.ZERO, Vector2(0.26, 0), Vector2(0.26, 0.07), Vector2(0, 0.07))
	quad(Vector3(x - 0.09, y + 0.022, z + 0.006), Vector3(x + 0.09, y + 0.022, z + 0.006), Vector3(x + 0.09, y + 0.044, z + 0.014), Vector3(x - 0.09, y + 0.044, z + 0.014), Vector3(0, 0.36, -0.93), GILDED, Vector2.ZERO, Vector2(0.18, 0), Vector2(0.18, 0.02), Vector2(0, 0.02))
	quad(Vector3(x - 0.13, y, z + 0.05), Vector3(x + 0.13, y, z + 0.05), Vector3(x + 0.13, y + 0.065, z + 0.025), Vector3(x - 0.13, y + 0.065, z + 0.025), Vector3(0, 0.36, 0.93), WAL_LOW, Vector2.ZERO, Vector2(0.26, 0), Vector2(0.26, 0.07), Vector2(0, 0.07))
	done()


# ------------------------------------------------------------------ the chambers

## Desks of walnut from 1879. Behind each seat's drawers a lid with buttons to vote with. z = 0 looks at the rostrum.
func _cp_desk() -> void:
	var n: int = _d.seats
	var top := _h - 0.028
	box(0.03, _w - 0.03, 0.06, top, 0.03, 0.055, WAL, BACK | FRONT)
	for x: float in [0.0, _w - 0.035]:
		box(x, x + 0.035, 0.0, top, 0.02, _dp - 0.10, WAL, SIDES)
	box(0.0, _w, 0.0, 0.07, 0.01, 0.07, WAL_LOW, BACK | TOP)
	var k := n * 2
	for q in k:
		_field_of(0.05 + q * (_w - 0.10) / k + 0.015, 0.05 + (q + 1) * (_w - 0.10) / k - 0.015, 0.11, top - 0.04, 0.03, WAL, true)
	soft(-0.02, _w + 0.02, top, _h, -0.01, _dp, 0.008, WAL_TOP)
	box(0.0, _w, _h, _h + 0.10, 0.0, 0.16, WAL, LEFT | RIGHT | BACK)
	quad(Vector3(0, _h + 0.10, 0.0), Vector3(_w, _h + 0.10, 0.0), Vector3(_w, _h + 0.10, 0.11), Vector3(0, _h + 0.10, 0.11), Vector3.UP, WAL_TOP, Vector2(0, 0), Vector2(_w, 0), Vector2(_w, 0.11), Vector2(0, 0.11))
	quad(Vector3(0, _h, 0.19), Vector3(_w, _h, 0.19), Vector3(_w, _h + 0.10, 0.11), Vector3(0, _h + 0.10, 0.11), Vector3(0, 0.62, 0.78), WAL, Vector2(0, 0), Vector2(_w, 0), Vector2(_w, 0.13), Vector2(0, 0.13))
	for q in n:
		var x0 := _w * q / n
		var x1 := _w * (q + 1) / n
		var m := (x0 + x1) * 0.5
		box(x0 + 0.05, x1 - 0.05, top - 0.12, top, 0.055, _dp - 0.05, WAL, FRONT | BOTTOM)
		_field_of(x0 + 0.08, x1 - 0.08, top - 0.108, top - 0.012, _dp - 0.05, WAL)
		detail(true)
		turned_out(m, top - 0.06, _dp - 0.045, [Vector2(0.008, 0), Vector2(0.013, 0.012), Vector2(0.0, 0.018)], 6, GILDED)
		_nameplate(m, _h + 0.10, 0.02)
		# Yes, no, and the light that says one has spoken long enough.
		for b: Array in [[-0.10, Color(0.12, 0.60, 0.22)], [-0.05, Color(0.72, 0.12, 0.10)], [0.0, Color(0.90, 0.88, 0.82)]]:
			inside(Transform3D(Basis(Vector3.RIGHT, 0.67), Vector3(m + float(b[0]) + 0.05, _h + 0.055, 0.152)), func(): box(-0.014, 0.014, 0.0, 0.010, -0.012, 0.012, _tone(b[1], K.ENAMEL)))
		_mic(m + 0.17, _h + 0.10, 0.06)
		if rng.randf() < 0.75:
			inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func(): _sheet(m + rng.randf_range(-0.22, 0.02), 0.40, rng.randf_range(-0.35, 0.35)))
		if rng.randf() < 0.30:
			inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func(): _laptop(m + 0.10, 0.27))
		elif rng.randf() < 0.45:
			inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func(): _mug(m + 0.28, 0.34))
		detail(false)


## A leather chair on a swivel. z = 0 is its back.
func _cp_chair() -> void:
	var c := _hide()
	var o := Vector3(_w * 0.5, 0, _dp * 0.5)
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		rod(o + d * 0.03 + Vector3.UP * 0.11, o + d * 0.27 + Vector3.UP * 0.05, 0.022, WAL_LOW, 4)
	rod(o + Vector3.UP * 0.05, o + Vector3.UP * 0.44, 0.028, BLACK, 5)
	soft(_w * 0.12, _w * 0.88, 0.42, 0.52, _dp * 0.16, _dp * 0.92, 0.04, c)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0, 0.48, _dp * 0.16)), func():
		soft(_w * 0.12, _w * 0.88, 0.0, _h - 0.50, -0.05, 0.06, 0.045, c)
		detail(true)
		for q in 6:
			_knob(Vector3(_w * (0.30 + 0.20 * (q % 3)), 0.24 + 0.16 * (q / 3), 0.062), c.darkened(0.4))
		detail(false))
	for s: float in [_w * 0.02, _w * 0.88]:
		box(s, s + _w * 0.10, 0.66, 0.70, _dp * 0.18, _dp * 0.76, WAL)
		box(s + 0.02, s + _w * 0.10 - 0.02, 0.46, 0.66, _dp * 0.55, _dp * 0.68, WAL, SIDES)


func _knob(p: Vector3, c: Color) -> void:
	box(p.x - 0.008, p.x + 0.008, p.y - 0.008, p.y + 0.008, p.z - 0.006, p.z + 0.004, c, FRONT)


## High, with a carved frame.
func _cp_highchair() -> void:
	var c := _hide()
	for x: float in [0.02, _w - 0.09]:
		box(x, x + 0.07, 0.0, _h - 0.14, 0.02, 0.10, WAL)
		turned(x + 0.035, 0.06, [Vector2(0.035, _h - 0.14), Vector2(0.045, _h - 0.10), Vector2(0.02, _h - 0.05), Vector2(0.0, _h - 0.03)], 8, GILDED)
		box(x, x + 0.07, 0.0, 0.68, _dp - 0.12, _dp - 0.05, WAL, SIDES)
		soft(x - 0.01, x + 0.08, 0.68, 0.73, 0.08, _dp - 0.02, 0.015, WAL)
	soft(0.06, _w - 0.06, 0.40, 0.52, 0.08, _dp - 0.04, 0.035, c)
	box(0.06, _w - 0.06, 0.30, 0.41, 0.06, _dp - 0.06, WAL, SIDES)
	soft(0.10, _w - 0.10, 0.54, _h - 0.22, 0.05, 0.13, 0.03, c)
	box(0.09, _w - 0.09, 0.50, _h - 0.16, 0.03, 0.07, WAL, SIDES)
	# The crest.
	for q: Array in [[0.0, 0.0], [0.10, 0.05], [0.19, 0.09]]:
		box(0.09 + float(q[0]), _w - 0.09 - float(q[0]), _h - 0.17 + float(q[1]), _h - 0.11 + float(q[1]), 0.03, 0.09, WAL)


## A gavel, a book, a microphone, a lamp: what the Speaker has before them.
func _cp_speaker() -> void:
	_banker_lamp(0.16, 0.18)
	_mic(_w * 0.5, 0.0, 0.10, 0.16)
	inside(Transform3D(Basis(Vector3.UP, 0.5), Vector3(_w * 0.72, 0, 0.24)), func():
		turned(0, 0, [Vector2(0.06, 0), Vector2(0.06, 0.03), Vector2(0, 0.031)], 12, WAL_LOW)
		rod(Vector3(-0.045, 0.06, 0), Vector3(0.045, 0.06, 0), 0.026, WAL_TOP, 8)
		rod(Vector3(0, 0.055, 0.02), Vector3(0, 0.035, 0.24), 0.009, WAL_TOP, 6))
	_sheet(_w * 0.46, 0.26, 0.1)
	box(_w - 0.16, _w - 0.01, 0, 0.05, 0.12, 0.33, _tone(Color(0.38, 0.10, 0.10), K.LEATHER))


# ------------------------------------------------------------------ committees, the court

## One place wide enough for two at a committee's table. z = 0 is the side of the public.
func _cp_dais() -> void:
	var top := _h - 0.04
	box(0.0, _w, 0.0, top, 0.02, 0.06, WAL, BACK | FRONT)
	box(0.0, _w, 0.0, 0.08, 0.0, 0.03, WAL_LOW, BACK | TOP)
	for q in 3:
		_field_of(q * _w / 3.0 + 0.03, (q + 1) * _w / 3.0 - 0.03, 0.12, top - 0.05, 0.02, WAL, true)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, top, 0.06, _dp - 0.12, WAL, SIDES)
	soft(-0.005, _w + 0.005, top, _h, -0.03, _dp, 0.01, WAL_TOP)
	detail(true)
	for q in 2:
		var x := _w * (0.25 + 0.5 * q)
		_nameplate(x, _h, 0.04)
		_mic(x + 0.16, _h, 0.14)
		inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func():
			_sheet(x - 0.06, 0.48, rng.randf_range(-0.3, 0.3))
			if rng.randf() < 0.5:
				_mug(x + 0.24, 0.42))
	detail(false)


func _cp_table() -> void:
	var top := _h - 0.035
	soft(0, _w, top, _h, 0, _dp, 0.01, WAL_TOP)
	box(0.10, _w - 0.10, top - 0.10, top, 0.09, _dp - 0.09, WAL, SIDES)
	for x: float in [0.12, _w - 0.12]:
		for z: float in [0.12, _dp - 0.12]:
			turned(x, z, [Vector2(0.022, 0.0), Vector2(0.04, 0.06), Vector2(0.026, 0.16), Vector2(0.044, 0.44), Vector2(0.03, 0.56), Vector2(0.045, 0.60), Vector2(0.045, top)], 8, WAL)
	detail(true)
	for q in int(_opt("mics", 1)):
		var x := _w * (q + 0.5) / int(_opt("mics", 1))
		_mic(x, _h, _dp * 0.22)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func():
		for q in 3:
			_sheet(_w * (0.2 + 0.3 * q), _dp * rng.randf_range(0.45, 0.7), rng.randf_range(-0.6, 0.6))
		turned(_w * 0.9, _dp * 0.25, [Vector2(0.05, 0), Vector2(0.06, 0.10), Vector2(0.035, 0.18), Vector2(0.045, 0.22)], 10, GLASS))
	detail(false)


func _cp_pew() -> void:
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0, 0.66, 0.02, _dp - 0.02, WAL, ALL, true)
		box(x, x + 0.05, 0.66, _h, 0.0, 0.09, WAL, ALL, true)
		soft(x - 0.01, x + 0.06, 0.65, 0.69, 0.04, _dp, 0.012, WAL_TOP)
	soft(0.04, _w - 0.04, 0.41, 0.46, 0.08, _dp - 0.03, 0.012, WAL_TOP)
	box(0.04, _w - 0.04, 0.30, 0.42, _dp - 0.12, _dp - 0.09, WAL_LOW, FRONT | BACK)
	box(0.04, _w - 0.04, 0.36, _h - 0.03, 0.03, 0.06, WAL, FRONT | BACK)
	var n := maxi(2, roundi(_w / 0.8))
	for q in n:
		_field_of(0.06 + q * (_w - 0.12) / n + 0.02, 0.06 + (q + 1) * (_w - 0.12) / n - 0.02, 0.50, _h - 0.08, 0.06, WAL)
	soft(0.0, _w, _h - 0.04, _h + 0.01, 0.01, 0.09, 0.012, WAL_TOP)


# ------------------------------------------------------------------ halls

## A bench with a carved back and a seat of leather.
func _cp_bench() -> void:
	var c := _hide()
	for x: float in [0.0, _w - 0.08]:
		box(x, x + 0.08, 0.0, _h - 0.06, 0.02, 0.10, WAL)
		box(x, x + 0.08, 0.0, 0.62, _dp - 0.12, _dp - 0.04, WAL, SIDES)
		soft(x - 0.01, x + 0.09, 0.62, 0.67, 0.04, _dp, 0.018, WAL_TOP)
		turned(x + 0.04, 0.06, [Vector2(0.04, _h - 0.06), Vector2(0.05, _h - 0.03), Vector2(0.03, _h + 0.02), Vector2(0.0, _h + 0.05)], 8, WAL_TOP)
	box(0.06, _w - 0.06, 0.24, 0.40, 0.06, _dp - 0.07, WAL, SIDES)
	soft(0.05, _w - 0.05, 0.38, 0.47, 0.09, _dp - 0.03, 0.03, c)
	box(0.08, _w - 0.08, 0.44, _h - 0.10, 0.04, 0.07, WAL, FRONT | BACK)
	box(0.06, _w - 0.06, _h - 0.14, _h - 0.05, 0.03, 0.09, WAL_TOP)
	for q in 3:
		_field_of(0.10 + q * (_w - 0.20) / 3.0 + 0.02, 0.10 + (q + 1) * (_w - 0.20) / 3.0 - 0.02, 0.52, _h - 0.17, 0.07, WAL)


## Somebody who once mattered, in bronze, on a pedestal of marble. (Nobody real.)
func _cp_bust() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var foot := 1.12
	var stone := STONE_ if rng.randf() < 0.5 else _tone(Color(0.36, 0.46, 0.40), K.MARBLE)
	box(0.02, _w - 0.02, 0.0, 0.10, 0.02, _dp - 0.02, stone)
	turned(c.x, c.y, [Vector2(0.21, 0.10), Vector2(0.17, 0.16), Vector2(0.155, foot - 0.10), Vector2(0.19, foot - 0.05)], 14, stone)
	box(0.05, _w - 0.05, foot - 0.05, foot, 0.05, _dp - 0.05, stone)
	box(c.x - 0.09, c.x + 0.09, foot, foot + 0.07, c.y - 0.08, c.y + 0.08, BRONZE_)
	# Shoulders with lapels, neck, head; hair, a beard or a bun.
	turned(c.x, c.y, [Vector2(0.09, foot + 0.07), Vector2(0.15, foot + 0.14), Vector2(0.215, foot + 0.26), Vector2(0.19, foot + 0.31), Vector2(0.075, foot + 0.34), Vector2(0.062, foot + 0.42)], 12, BRONZE_, 1.0, 0.62)
	var h := foot + 0.52
	turned(c.x, c.y + 0.012, [Vector2(0.0, h - 0.15), Vector2(0.055, h - 0.135), Vector2(0.080, h - 0.06), Vector2(0.088, h + 0.02), Vector2(0.078, h + 0.085), Vector2(0.045, h + 0.125), Vector2(0.0, h + 0.135)], 12, BRONZE_, 0.92, 1.10)
	soft(c.x - 0.016, c.x + 0.016, h - 0.045, h + 0.025, c.y + 0.085, c.y + 0.125, 0.010, BRONZE_)
	for s: float in [-1.0, 1.0]:
		soft(c.x + s * 0.033 - 0.018, c.x + s * 0.033 + 0.018, h + 0.022, h + 0.036, c.y + 0.075, c.y + 0.105, 0.005, BRONZE_)
		soft(c.x + s * 0.084 - 0.010, c.x + s * 0.084 + 0.010, h - 0.03, h + 0.03, c.y - 0.015, c.y + 0.02, 0.006, BRONZE_)
		inside(Transform3D(Basis(Vector3.BACK, s * 0.45), Vector3(c.x + s * 0.055, foot + 0.20, c.y + 0.115)), func(): soft(-0.022, 0.022, -0.06, 0.10, -0.012, 0.012, 0.006, BRONZE_))
	if rng.randf() < 0.55:
		soft(c.x - 0.052, c.x + 0.052, h - 0.17, h - 0.055, c.y + 0.045, c.y + 0.115, 0.025, BRONZE_)
	else:
		_ball(Vector3(c.x, h + 0.06, c.y - 0.085), 0.045, BRONZE_)
	soft(c.x - 0.085, c.x + 0.085, h + 0.05, h + 0.142, c.y - 0.085, c.y + 0.055, 0.035, BRONZE_)
	detail(true)
	box(c.x - 0.08, c.x + 0.08, foot - 0.32, foot - 0.22, c.y + 0.155, c.y + 0.166, GILDED, SIDES | TOP)
	detail(false)


## Two posts of brass with a red rope between them.
func _cp_rope() -> void:
	var z := _dp * 0.5
	for x: float in [0.16, _w - 0.16]:
		turned(x, z, [Vector2(0.155, 0.0), Vector2(0.155, 0.02), Vector2(0.05, 0.05), Vector2(0.024, 0.07), Vector2(0.024, 0.88), Vector2(0.045, 0.90), Vector2(0.03, 0.95), Vector2(0.0, 0.98)], 10, GILDED)
		bump(x - 0.10, x + 0.10, 0, 0.95, z - 0.10, z + 0.10)
	var last := Vector3(0.18, 0.84, z)
	for q in range(1, 9):
		var f := q / 8.0
		var p := Vector3(lerpf(0.18, _w - 0.18, f), 0.84 - 0.22 * (1.0 - pow(2.0 * f - 1.0, 2.0)), z)
		rod(last, p, 0.020, _tone(Color(0.52, 0.07, 0.10), K.VELVET), 6)
		last = p


## A gate to walk through, with lamps that don't light up any more.
func _cp_scanner() -> void:
	var grey := _tone(Color(0.62, 0.63, 0.65), K.PLASTIC)
	for x: float in [0.0, _w - 0.09]:
		soft(x, x + 0.09, 0.0, _h - 0.16, 0.02, _dp - 0.02, 0.02, grey)
		bump(x, x + 0.09, 0, _h, 0, _dp)
		box(x + 0.02, x + 0.07, 0.4, 1.9, _dp - 0.02, _dp - 0.012, _tone(Color(0.10, 0.10, 0.11), K.PLASTIC), FRONT)
	soft(0.0, _w, _h - 0.20, _h, 0.02, _dp - 0.02, 0.03, grey)
	box(_w * 0.3, _w * 0.7, _h - 0.15, _h - 0.05, _dp - 0.02, _dp - 0.012, BLACK, FRONT)
	bump(0, _w, _h - 0.18, _h, 0, _dp)


## A folding table with trays for keys and phones, a wand, and a log book.
func _cp_guard() -> void:
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.01, _tone(Color(0.86, 0.86, 0.84), K.PLASTIC))
	for x: float in [0.12, _w - 0.12]:
		for z: float in [0.08, _dp - 0.08]:
			rod(Vector3(x, 0, z), Vector3(x, _h - 0.03, z), 0.014, BLACK, 5)
	box(0.0, _w, 0.10, _h - 0.03, 0.0, 0.01, _tone(Color(0.16, 0.22, 0.36), K.CLOTH), FRONT | BACK)
	for q in 3:
		var x := 0.12 + q * 0.42
		var c := _tone(Color(0.48, 0.49, 0.50), K.PLASTIC)
		box(x, x + 0.36, _h, _h + 0.09, 0.16, 0.42, c, SIDES)
		flat(x, x + 0.36, 0.16, 0.42, _h + 0.02, c.darkened(0.3))
		detail(true)
		for k in 3:
			var p := Vector3(x + rng.randf_range(0.05, 0.31), _h + 0.03, rng.randf_range(0.2, 0.38))
			box(p.x - 0.03, p.x + 0.03, _h + 0.02, _h + 0.035, p.z - 0.04, p.z + 0.04, _tone(_color(), K.PLASTIC))
		detail(false)
	detail(true)
	rod(Vector3(_w - 0.38, _h + 0.02, 0.50), Vector3(_w - 0.08, _h + 0.02, 0.44), 0.018, BLACK, 6)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func(): _sheet(_w - 0.22, 0.24, 0.2))
	detail(false)


## The desk of the tour guides. z = 0 is where visitors stand.
func _cp_info() -> void:
	var top := _h - 0.04
	box(0.0, _w, 0.0, top, 0.06, 0.12, WAL, SIDES)
	box(0.0, _w, 0.0, 0.10, 0.03, 0.12, WAL_LOW, SIDES | TOP)
	for q in 4:
		_field_of(q * _w / 4.0 + 0.05, (q + 1) * _w / 4.0 - 0.05, 0.15, top - 0.06, 0.06, WAL, true)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.0, top, 0.12, _dp, WAL)
	soft(-0.03, _w + 0.03, top, _h, 0.0, 0.42, 0.012, STONE_)
	box(0.05, _w - 0.05, 0.70, 0.74, 0.12, _dp - 0.02, WAL_TOP)
	for x: float in [0.05, _w - 0.55]:
		box(x, x + 0.50, 0.02, 0.70, 0.20, _dp - 0.06, WAL, SIDES)
		for q in 3:
			_field_of(x + 0.02, x + 0.48, 0.05 + q * 0.215, 0.245 + q * 0.215, _dp - 0.06, WAL)
	# Folders to take along, a bell, a brass sign.
	detail(true)
	for q in 5:
		var x := 0.30 + q * 0.26
		box(x, x + 0.17, _h, _h + 0.12, 0.10, 0.20, _tone(_color(), K.PLASTIC))
		print_front(x + 0.01, x + 0.16, _h + 0.12, _h + 0.26, 0.14, print_of(K.MAIL))
		box(x + 0.01, x + 0.16, _h + 0.10, _h + 0.26, 0.11, 0.138, PAPER, SIDES | TOP)
	turned(_w - 0.5, 0.2, [Vector2(0.05, _h), Vector2(0.045, _h + 0.03), Vector2(0.02, _h + 0.05), Vector2(0.0, _h + 0.055)], 10, GILDED)
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, 0.74, 0.30)), func():
		_phone(-0.5, 0.1)
		_monitor(0.2, 0.0, 0.45, true)
		_keys(0.2, 0.30))
	detail(false)


# ------------------------------------------------------------------ exhibits

## The posts and edges of a glass box; what is behind the glass is seen through nothing at all.
func _showcase(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, c: Color) -> void:
	for x: float in [x0, x1 - 0.02]:
		for z: float in [z0, z1 - 0.02]:
			box(x, x + 0.02, y0, y1, z, z + 0.02, c, SIDES)
	box(x0, x1, y1 - 0.02, y1, z0, z0 + 0.02, c)
	box(x0, x1, y1 - 0.02, y1, z1 - 0.02, z1, c)
	box(x0, x0 + 0.02, y1 - 0.02, y1, z0, z1, c)
	box(x1 - 0.02, x1, y1 - 0.02, y1, z0, z1, c)


## Relics on red or blue cloth.
func _cp_case() -> void:
	var y := 0.70
	box(0.0, _w, 0.0, y, 0.0, _dp, WAL, SIDES)
	box(-0.015, _w + 0.015, 0.0, 0.08, -0.015, _dp + 0.015, WAL_LOW, SIDES | TOP)
	for b: bool in [false, true]:
		for q in 2:
			_field_of(q * _w * 0.5 + 0.05, (q + 1) * _w * 0.5 - 0.05, 0.13, y - 0.06, 0.0 if b else _dp, WAL, b)
	box(-0.01, _w + 0.01, y - 0.02, y + 0.03, -0.01, _dp + 0.01, WAL_TOP)
	var cloth := _tone(Color(0.42, 0.09, 0.11) if rng.randf() < 0.5 else Color(0.12, 0.17, 0.32), K.VELVET)
	flat(0.03, _w - 0.03, 0.03, _dp - 0.03, y + 0.034, cloth)
	_showcase(0.0, _w, y + 0.03, _h, 0.0, _dp, GILDED)
	var m := y + 0.036
	match rng.randi() % 5:
		0:      # a rifle, and a bayonet beside it
			var z := _dp * 0.42
			rod(Vector3(0.62, m + 0.05, z), Vector3(_w - 0.10, m + 0.05, z), 0.012, _tone(Color(0.42, 0.43, 0.46), K.STEEL), 6)
			box(0.50, _w - 0.32, m + 0.02, m + 0.05, z - 0.018, z + 0.018, WAL_TOP)
			quad(Vector3(0.10, m + 0.03, z + 0.09), Vector3(0.52, m + 0.03, z + 0.03), Vector3(0.52, m + 0.03, z - 0.02), Vector3(0.10, m + 0.03, z - 0.02), Vector3.UP, WAL_TOP, Vector2(0, 0), Vector2(0.4, 0), Vector2(0.4, 0.1), Vector2(0, 0.1))
			rod(Vector3(_w * 0.4, m + 0.015, z + 0.18), Vector3(_w * 0.7, m + 0.015, z + 0.20), 0.009, _tone(Color(0.60, 0.61, 0.63), K.STEEL), 4)
		1:      # caps and a canteen
			for q in 2:
				var x := 0.30 + q * 0.42
				turned(x, _dp * 0.42, [Vector2(0.105, m), Vector2(0.10, m + 0.07), Vector2(0.075, m + 0.13), Vector2(0.0, m + 0.12)], 12, UNION)
				quad(Vector3(x - 0.09, m + 0.02, _dp * 0.42 + 0.06), Vector3(x + 0.09, m + 0.02, _dp * 0.42 + 0.06), Vector3(x + 0.05, m + 0.005, _dp * 0.42 + 0.17), Vector3(x - 0.05, m + 0.005, _dp * 0.42 + 0.17), Vector3(0, 0.97, 0.15), BLACK, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
			turned(_w - 0.28, _dp * 0.45, [Vector2(0.0, m), Vector2(0.12, m + 0.02), Vector2(0.12, m + 0.05), Vector2(0.0, m + 0.07)], 14, _tone(Color(0.46, 0.42, 0.34), K.CLOTH))
		2:      # an open book and letters
			for s: float in [-1.0, 1.0]:
				quad(Vector3(_w * 0.35, m + 0.05, 0.22), Vector3(_w * 0.35 + s * 0.24, m + 0.03, 0.22), Vector3(_w * 0.35 + s * 0.24, m + 0.03, 0.56), Vector3(_w * 0.35, m + 0.05, 0.56), Vector3(-s * 0.1, 1, 0).normalized(), print_of(K.PAPERS), Vector2(0.1, 0.1), Vector2(0.5, 0.1), Vector2(0.5, 0.7), Vector2(0.1, 0.7))
			for q in 3:
				inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(_w * 0.68 + q * 0.09, m + 0.002 * q, 0.25 + q * 0.12)), func(): flat(-0.09, 0.09, -0.06, 0.06, 0.002, _tone(Color(0.86, 0.80, 0.64), K.PAINT)))
		3:      # tools of the masons, and a piece of the old dome
			for q in 4:
				var x := 0.22 + q * 0.20
				rod(Vector3(x, m + 0.02, 0.20), Vector3(x + 0.02, m + 0.02, 0.56), 0.013, WAL_TOP if q % 2 == 0 else _tone(Color(0.34, 0.33, 0.33), K.RUSTY), 6)
				if q % 2 == 0:
					box(x - 0.05, x + 0.05, m, m + 0.05, 0.16, 0.22, _tone(Color(0.32, 0.31, 0.31), K.RUSTY))
			box(_w - 0.50, _w - 0.18, m, m + 0.16, 0.24, 0.52, _tone(Color(0.86, 0.82, 0.72), K.CRACKLE))
		_:      # medals and a sword
			for q in 6:
				var x := 0.20 + q * 0.13
				box(x - 0.02, x + 0.02, m, m + 0.004, 0.24, 0.32, _tone([Color(0.70, 0.12, 0.14), Color(0.16, 0.24, 0.60), Color(0.86, 0.84, 0.78)][q % 3], K.CLOTH), TOP)
				turned(x, 0.355, [Vector2(0.026, m), Vector2(0.026, m + 0.006), Vector2(0.0, m + 0.008)], 8, GILDED)
			rod(Vector3(0.22, m + 0.02, 0.56), Vector3(_w - 0.18, m + 0.02, 0.50), 0.011, _tone(Color(0.70, 0.71, 0.73), K.STEEL), 4)
			_ball(Vector3(0.24, m + 0.03, 0.56), 0.03, GILDED)
	detail(true)
	quad(Vector3(_w * 0.36, m + 0.002, _dp - 0.13), Vector3(_w * 0.64, m + 0.002, _dp - 0.13), Vector3(_w * 0.64, m + 0.04, _dp - 0.20), Vector3(_w * 0.36, m + 0.04, _dp - 0.20), Vector3(0, 0.88, 0.48), PAPER, Vector2(0, 0), Vector2(0.3, 0), Vector2(0.3, 0.08), Vector2(0, 0.08))
	detail(false)


## A soldier's coat, or a gown, behind glass.
func _cp_tallcase() -> void:
	box(0.0, _w, 0.0, 0.30, 0.0, _dp, WAL)
	_field_of(0.05, _w - 0.05, 0.06, 0.26, _dp, WAL)
	box(0.0, _w, 0.30, _h, 0.0, 0.03, _tone(Color(0.62, 0.58, 0.50), K.CLOTH), FRONT | BACK)
	box(0.0, _w, _h - 0.14, _h, 0.0, _dp, WAL)
	box(-0.02, _w + 0.02, _h, _h + 0.04, -0.01, _dp + 0.02, WAL_TOP)
	for x: float in [0.0, _w - 0.03]:
		for z: float in [0.0, _dp - 0.03]:
			box(x, x + 0.03, 0.30, _h - 0.14, z, z + 0.03, WAL, SIDES)
	var c := Vector2(_w * 0.5, _dp * 0.48)
	var gown := rng.randf() < 0.35
	var coat := UNION if not gown else _tone(St.pick(rng, [Color(0.42, 0.14, 0.22), Color(0.20, 0.36, 0.32), Color(0.62, 0.52, 0.36)]), K.DAMASK)
	turned(c.x, c.y, [Vector2(0.14, 0.30), Vector2(0.14, 0.32), Vector2(0.02, 0.34), Vector2(0.018, 0.8)], 10, BLACK)
	if gown:
		turned(c.x, c.y, [Vector2(0.36, 0.34), Vector2(0.30, 0.62), Vector2(0.20, 0.98), Vector2(0.115, 1.20), Vector2(0.155, 1.40), Vector2(0.165, 1.50), Vector2(0.06, 1.57)], 14, coat, 1.0, 0.80)
	else:
		turned(c.x, c.y, [Vector2(0.21, 0.80), Vector2(0.18, 1.10), Vector2(0.205, 1.38), Vector2(0.19, 1.50), Vector2(0.06, 1.57)], 14, coat, 1.0, 0.70)
	turned(c.x, c.y, [Vector2(0.05, 1.56), Vector2(0.05, 1.66), Vector2(0.0, 1.67)], 8, WAL_TOP)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(c.x + s * 0.17, 1.47, c.y), Vector3(c.x + s * 0.24, 1.20, c.y + 0.02), Vector3(c.x + s * 0.21, 0.96, c.y + 0.08)], 0.05, coat, 7)
	if not gown:
		turned(c.x, c.y, [Vector2(0.10, 1.70), Vector2(0.095, 1.76), Vector2(0.075, 1.81), Vector2(0.0, 1.80)], 10, UNION)
		box(c.x - 0.19, c.x + 0.19, 1.02, 1.07, c.y + 0.125, c.y + 0.14, BLACK, SIDES | TOP)
		detail(true)
		for q in 7:
			_ball(Vector3(c.x, 1.10 + q * 0.055, c.y + 0.142), 0.012, GILDED)
		box(c.x - 0.03, c.x + 0.03, 1.015, 1.075, c.y + 0.14, c.y + 0.148, GILDED, FRONT)
		detail(false)
	detail(true)
	print_front(0.10, 0.34, 0.95, 1.25, 0.034, print_of(K.NOTICE))
	detail(false)


## The building itself, one to two hundred and fifty, on a table.
func _cp_model() -> void:
	var y := 0.72
	box(0.0, _w, 0.0, y, 0.0, _dp, WAL, SIDES)
	box(-0.02, _w + 0.02, 0.0, 0.09, -0.02, _dp + 0.02, WAL_LOW, SIDES | TOP)
	for b: bool in [false, true]:
		for q in 3:
			_field_of(q * _w / 3.0 + 0.05, (q + 1) * _w / 3.0 - 0.05, 0.14, y - 0.06, 0.0 if b else _dp, WAL, b)
	box(-0.015, _w + 0.015, y, y + 0.03, -0.015, _dp + 0.015, WAL_TOP)
	flat(0.03, _w - 0.03, 0.03, _dp - 0.03, y + 0.034, _tone(Color(0.30, 0.42, 0.20), K.CLOTH))
	_showcase(0.0, _w, y + 0.03, _h, 0.0, _dp, GILDED)
	var c := Vector3(_w * 0.5, y + 0.034, _dp * 0.5)
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0148), c), func():
		var wall := _tone(Color(0.86, 0.82, 0.72), K.PAINT)
		var roof := _tone(Color(0.36, 0.38, 0.40), K.PAINT)
		var white := _tone(Color(0.93, 0.92, 0.88), K.PAINT)
		for r: Array in [[-17.0, 17.0, -28.0, 28.0], [-53.0, 53.0, -12.0, 12.0], [-52.0, -38.0, -18.0, 18.0], [38.0, 52.0, -18.0, 18.0]]:
			box(r[0], r[1], 0.0, 26.0, r[2], r[3], wall, SIDES)
			flat(r[0], r[1], r[2], r[3], 26.0, roof)
			for lv in 4:
				for k in maxi(1, int((r[1] - r[0]) / 5.0)):
					var x: float = r[0] + (k + 0.5) * (r[1] - r[0]) / maxi(1, int((r[1] - r[0]) / 5.0))
					for b: float in [r[2] - 0.15, r[3] + 0.15]:
						quad(Vector3(x - 0.8, 2.0 + lv * 6.0, b), Vector3(x + 0.8, 2.0 + lv * 6.0, b), Vector3(x + 0.8, 5.6 + lv * 6.0, b), Vector3(x - 0.8, 5.6 + lv * 6.0, b), Vector3.BACK * signf(b), roof, Vector2.ZERO, Vector2(0.02, 0), Vector2(0.02, 0.05), Vector2(0, 0.05))
		# The front with its columns and gable.
		box(-9.0, 9.0, 0.0, 26.0, 28.0, 31.0, wall)
		for q in 6:
			rod(Vector3(-7.5 + q * 3.0, 6.0, 31.6), Vector3(-7.5 + q * 3.0, 24.0, 31.6), 0.7, white, 6)
		for s: float in [1.0, -1.0]:
			quad(Vector3(-9.6, 26.0, s * 31.2), Vector3(9.6, 26.0, s * 31.2), Vector3(0, 31.5, s * 31.2), Vector3(0, 31.5, s * 31.2), Vector3.BACK * s, wall, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.1, 0.1), Vector2(0.1, 0.1))
		quad(Vector3(-9.6, 26.0, -31.2), Vector3(0, 31.5, -31.2), Vector3(0, 31.5, 31.2), Vector3(-9.6, 26.0, 31.2), Vector3(-0.5, 0.86, 0), roof, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.9), Vector2(0, 0.9))
		quad(Vector3(9.6, 26.0, -31.2), Vector3(0, 31.5, -31.2), Vector3(0, 31.5, 31.2), Vector3(9.6, 26.0, 31.2), Vector3(0.5, 0.86, 0), roof, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.9), Vector2(0, 0.9))
		# The dome.
		turned(0, 0, [Vector2(11.0, 26.0), Vector2(11.0, 33.0), Vector2(10.2, 34.0), Vector2(7.6, 34.0), Vector2(7.6, 43.0), Vector2(10.4, 43.0), Vector2(10.2, 44.6), Vector2(8.0, 45.0), Vector2(8.0, 48.0), Vector2(7.4, 51.5), Vector2(6.0, 55.6), Vector2(3.8, 59.4), Vector2(2.6, 61.0), Vector2(2.6, 67.0), Vector2(1.4, 70.0), Vector2(0.4, 73.0), Vector2(0.0, 80.0)], 20, white)
		for q in 16:
			var a := TAU * q / 16.0
			rod(Vector3(cos(a) * 9.4, 34.0, sin(a) * 9.4), Vector3(cos(a) * 9.4, 43.0, sin(a) * 9.4), 0.6, white, 5))
	for q in 9:
		var x := 0.12 + q * (_w - 0.24) / 8.0
		turned(x, _dp - 0.12, [Vector2(0.008, y + 0.03), Vector2(0.03, y + 0.05), Vector2(0.022, y + 0.09), Vector2(0.0, y + 0.13)], 6, _tone(Color(0.22, 0.40, 0.18), K.KNIT))


## A drum of a Michigan regiment with rifles stacked round it.
func _cp_drum() -> void:
	var c := Vector2(_w, _dp) * 0.5
	box(0.0, _w, 0.0, 0.12, 0.0, _dp, WAL)
	flat(0.02, _w - 0.02, 0.02, _dp - 0.02, 0.122, _tone(Color(0.42, 0.09, 0.11), K.VELVET))
	var hoop := _tone(Color(0.62, 0.12, 0.12), K.PAINT)
	turned(c.x, c.y, [Vector2(0.23, 0.12), Vector2(0.23, 0.17)], 16, hoop)
	turned(c.x, c.y, [Vector2(0.215, 0.17), Vector2(0.215, 0.46)], 16, _tone(Color(0.18, 0.26, 0.48), K.PAINT))
	turned(c.x, c.y, [Vector2(0.23, 0.46), Vector2(0.23, 0.51), Vector2(0.21, 0.51), Vector2(0.0, 0.505)], 16, _tone(Color(0.90, 0.86, 0.74), K.LEATHER))
	detail(true)
	for q in 12:
		var a := TAU * q / 12.0
		var b := TAU * (q + 0.5) / 12.0
		rod(Vector3(c.x + cos(a) * 0.222, 0.47, c.y + sin(a) * 0.222), Vector3(c.x + cos(b) * 0.222, 0.16, c.y + sin(b) * 0.222), 0.005, PAPER, 3)
	detail(false)
	for q in 3:
		var a := TAU * (q + 0.25) / 3.0
		var foot := Vector3(c.x + cos(a) * 0.48, 0.13, c.y + sin(a) * 0.48)
		var head := Vector3(c.x + cos(a + 0.5) * 0.05, _h, c.y + sin(a + 0.5) * 0.05)
		rod(foot, foot.lerp(head, 0.30), 0.030, WAL_TOP, 5)
		rod(foot.lerp(head, 0.28), foot.lerp(head, 0.78), 0.019, WAL_TOP, 5)
		rod(foot.lerp(head, 0.70), head, 0.010, _tone(Color(0.46, 0.47, 0.50), K.STEEL), 5)


# ------------------------------------------------------------------ the library and so on

## An oak table for eight with two lamps of green glass, and what was being read.
func _cp_reading() -> void:
	var top := _h - 0.045
	soft(0, _w, top, _h, 0, _dp, 0.012, WAL_TOP)
	box(0.12, _w - 0.12, top - 0.11, top, 0.12, _dp - 0.12, WAL, SIDES)
	for x: float in [0.22, _w - 0.22]:
		turned(x, _dp * 0.5, [Vector2(0.10, 0.08), Vector2(0.06, 0.16), Vector2(0.09, 0.36), Vector2(0.05, 0.56), Vector2(0.10, top - 0.10)], 10, WAL)
		soft(x - 0.06, x + 0.06, 0.0, 0.09, 0.14, _dp - 0.14, 0.02, WAL_LOW)
	box(0.22, _w - 0.22, 0.14, 0.22, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, WAL_LOW, SIDES | TOP)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func():
		for x: float in [_w * 0.27, _w * 0.73]:
			turned(x, _dp * 0.5, [Vector2(0.09, 0), Vector2(0.09, 0.02), Vector2(0.03, 0.04), Vector2(0.014, 0.06), Vector2(0.012, 0.34)], 10, St.BRASS)
			soft(x - 0.20, x + 0.20, 0.33, 0.40, _dp * 0.5 - 0.08, _dp * 0.5 + 0.08, 0.03, Color(0.08, 0.36, 0.21, K.ENAMEL / 255.0))
		for q in 4:
			var x := _w * (0.16 + 0.22 * q) + rng.randf_range(-0.05, 0.05)
			var z := _dp * (0.24 if q % 2 == 0 else 0.76)
			if rng.randf() < 0.7:
				inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(x, 0, z)), func():
					for s: float in [-1.0, 1.0]:
						quad(Vector3(0, 0.035, -0.13), Vector3(s * 0.18, 0.02, -0.13), Vector3(s * 0.18, 0.02, 0.13), Vector3(0, 0.035, 0.13), Vector3(-s * 0.08, 1, 0).normalized(), PAPER, Vector2(0, 0), Vector2(0.18, 0), Vector2(0.18, 0.26), Vector2(0, 0.26))
					box(-0.19, 0.19, 0.0, 0.012, -0.14, 0.14, _tone(_color().darkened(0.4), K.LEATHER)))
			else:
				var y := 0.0
				for k in rng.randi_range(2, 4):
					var t := rng.randf_range(0.03, 0.06)
					var o := rng.randf_range(-0.02, 0.02)
					box(x - 0.09 + o, x + 0.09 + o, y, y + t, z - 0.13, z + 0.13, _tone(_color().darkened(0.45), K.LEATHER))
					y += t)


## Books on both sides.
func _cp_stack() -> void:
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.0, _h, 0.0, _dp, WAL, ALL, true)
	box(0.0, _w, _h - 0.03, _h + 0.02, -0.01, _dp + 0.01, WAL_TOP)
	box(0.05, _w - 0.05, 0.0, 0.10, 0.02, _dp - 0.02, WAL_LOW, SIDES)
	var rows := 6
	for q in rows:
		var y := 0.10 + q * (_h - 0.13) / rows
		var high := (_h - 0.13) / rows
		box(0.05, _w - 0.05, y, y + 0.025, 0.01, _dp - 0.01, WAL, FRONT | BACK | TOP)
		for b: float in [0.0, 1.0]:
			_row_of_books(0.06, _w - 0.06, y + 0.025, high - 0.05, 0.05 if b == 0.0 else _dp - 0.05, b == 0.0)
	for x: float in [_w * 0.5]:
		box(x - 0.015, x + 0.015, 0.10, _h - 0.03, 0.012, _dp - 0.012, WAL, FRONT | BACK)


## A strip of spines, with gaps where somebody took one.
func _row_of_books(x0: float, x1: float, y: float, high: float, z: float, back: bool) -> void:
	var x := x0
	while x < x1 - 0.05:
		var l := minf(rng.randf_range(0.45, 1.1), x1 - x)
		var h := high * rng.randf_range(0.80, 0.96)
		var c := _tone(Color(0.92, 0.88, 0.84).lerp(_color(), rng.randf() * 0.22), K.BOOKS)
		var u := rng.randf()
		var n := Vector3.FORWARD if back else Vector3.BACK
		var since := _b.v.size()
		quad(Vector3(x, y, z), Vector3(x + l, y, z), Vector3(x + l, y + h, z), Vector3(x, y + h, z), n, c, Vector2(u, 0), Vector2(u + l, 0), Vector2(u + l, h), Vector2(u, h))
		quad(Vector3(x, y + h, z), Vector3(x + l, y + h, z), Vector3(x + l, y + h, _dp * 0.5), Vector3(x, y + h, _dp * 0.5), Vector3.UP, PAPER.darkened(0.25), Vector2(0, 0), Vector2(l, 0), Vector2(l, 0.2), Vector2(0, 0.2))
		goods("books", since, x, x + l)
		x += l + (rng.randf_range(0.05, 0.16) if rng.randf() < 0.4 else 0.0)


## A tall case of law books against the wall.
func _cp_books() -> void:
	for x: float in [0.0, _w * 0.5 - 0.02, _w - 0.04]:
		box(x, x + 0.04, 0.0, _h - 0.10, 0.0, _dp, WAL, SIDES, true)
	box(0.0, _w, 0.0, _h - 0.10, 0.0, 0.02, WAL_LOW, FRONT)
	box(-0.03, _w + 0.03, _h - 0.10, _h - 0.03, 0.0, _dp + 0.03, WAL)
	box(-0.05, _w + 0.05, _h - 0.03, _h, 0.0, _dp + 0.05, WAL_TOP)
	box(0.0, _w, 0.0, 0.52, 0.02, _dp, WAL, FRONT | TOP)
	for q in 4:
		_field_of(q * _w / 4.0 + 0.025, (q + 1) * _w / 4.0 - 0.025, 0.08, 0.48, _dp, WAL)
	var rows := 5
	for q in rows:
		var y := 0.52 + q * (_h - 0.62) / rows
		var high := (_h - 0.62) / rows
		if q > 0:
			box(0.04, _w - 0.04, y, y + 0.022, 0.02, _dp - 0.02, WAL, FRONT | TOP)
		for s in 2:
			_row_of_books(0.05 + s * _w * 0.5, _w * 0.5 - 0.03 + s * _w * 0.5 - 0.01, y + 0.022, high - 0.04, _dp - 0.07, false)


func _cp_globe() -> void:
	var c := Vector2(_w, _dp) * 0.5
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3(c.x, 0, c.y)
		bar([o + d * 0.30, o + d * 0.24 + Vector3.UP * 0.35, o + d * 0.38 + Vector3.UP * 0.72], 0.022, WAL, 6)
	rod(Vector3(c.x - 0.20, 0.22, c.y - 0.20), Vector3(c.x + 0.20, 0.22, c.y + 0.20), 0.014, WAL, 5)
	rod(Vector3(c.x - 0.20, 0.22, c.y + 0.20), Vector3(c.x + 0.20, 0.22, c.y - 0.20), 0.014, WAL, 5)
	turned(c.x, c.y, [Vector2(0.36, 0.71), Vector2(0.43, 0.71), Vector2(0.43, 0.75), Vector2(0.36, 0.75)], 20, WAL_TOP)
	var y := 0.78
	var r := 0.34
	var prof := []
	for q in 9:
		var a := -PI * 0.5 + PI * q / 8.0
		prof.append(Vector2(cos(a) * r, y + sin(a) * r))
	turned(c.x, c.y, prof, 18, _tone(Color(0.80, 0.82, 0.72), K.MAP))
	rod(Vector3(c.x, y + r, c.y), Vector3(c.x, y + r + 0.05, c.y), 0.012, GILDED, 6)


func _cp_camera() -> void:
	var c := Vector2(_w, _dp) * 0.5
	for q in 3:
		var a := TAU * (q + 0.25) / 3.0
		rod(Vector3(c.x, 1.28, c.y), Vector3(c.x + cos(a) * 0.38, 0.02, c.y + sin(a) * 0.38), 0.018, BLACK, 5)
		rod(Vector3(c.x, 0.62, c.y), Vector3(c.x + cos(a) * 0.20, 0.66, c.y + sin(a) * 0.20), 0.010, BLACK, 4)
	rod(Vector3(c.x, 0.60, c.y), Vector3(c.x, 1.36, c.y), 0.022, BLACK, 6)
	soft(c.x - 0.08, c.x + 0.08, 1.36, 1.58, c.y - 0.20, c.y + 0.16, 0.02, _tone(Color(0.17, 0.17, 0.18), K.PLASTIC))
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x, 1.47, c.y + 0.16)), func(): turned(0, 0, [Vector2(0.05, 0.0), Vector2(0.05, 0.12), Vector2(0.07, 0.14), Vector2(0.07, 0.17), Vector2(0.0, 0.15)], 10, BLACK))
	bar([Vector3(c.x + 0.05, 1.36, c.y - 0.12), Vector3(c.x + 0.10, 1.26, c.y - 0.38)], 0.010, BLACK, 5)
	soft(c.x - 0.13, c.x - 0.08, 1.48, 1.57, c.y - 0.16, c.y - 0.02, 0.01, BLACK)
	rod(Vector3(c.x, 1.61, c.y - 0.08), Vector3(c.x, 1.61, c.y + 0.12), 0.016, BLACK, 6)


## A small desk in a row of small desks, with a telephone and yesterday's news. z = 0 stands at the wall or the next desk.
func _cp_pressdesk() -> void:
	var c := _tone(Color(0.54, 0.50, 0.42), K.STEEL)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, _tone(Color(0.34, 0.26, 0.20), K.LINOLEUM))
	box(0.0, 0.42, 0.04, _h - 0.03, 0.04, _dp - 0.03, c, SIDES)
	for q in 3:
		_field_of(0.02, 0.40, 0.06 + q * 0.225, 0.27 + q * 0.225, _dp - 0.03, c)
	box(_w - 0.04, _w, 0.0, _h - 0.03, 0.04, _dp - 0.03, c, SIDES)
	box(0.42, _w - 0.04, 0.30, _h - 0.03, 0.04, 0.06, c, FRONT | BACK)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func():
		if rng.randf() < 0.4:
			_typewriter(_w * 0.56, 0.20)
		else:
			_laptop(_w * 0.56, 0.26)
		detail(true)
		_phone(0.18, 0.18)
		_sheet(_w * 0.86, 0.36, rng.randf_range(-0.4, 0.4))
		_sheet(0.24, 0.48, rng.randf_range(-0.4, 0.4))
		_mug(_w * 0.80, 0.12)
		detail(false))


## Three booths of oak with folding doors; the telephones are long dead.
func _cp_phones() -> void:
	var n := 3
	var w := _w / n
	box(0.0, _w, 0.0, _h, 0.0, 0.03, WAL, FRONT | BACK, true)
	box(-0.03, _w + 0.03, _h - 0.16, _h, 0.0, _dp + 0.03, WAL)
	box(0.0, _w, 0.0, 0.05, 0.0, _dp, WAL_LOW)
	for q in n + 1:
		box(clampf(q * w - 0.025, 0.0, _w - 0.05), clampf(q * w - 0.025, 0.0, _w - 0.05) + 0.05, 0.05, _h - 0.16, 0.0, _dp, WAL, SIDES, true)
	for q in n:
		var x := q * w + w * 0.5
		soft(x - 0.24, x + 0.24, 0.44, 0.49, 0.04, 0.36, 0.01, WAL_TOP)
		box(x - 0.11, x + 0.11, 1.10, 1.52, 0.03, 0.14, BLACK)
		detail(true)
		turned_out(x, 1.36, 0.14, [Vector2(0.05, 0), Vector2(0.05, 0.012), Vector2(0.02, 0.015), Vector2(0.0, 0.015)], 12, STEEL)
		bar([Vector3(x - 0.10, 1.20, 0.10), Vector3(x - 0.17, 1.02, 0.14), Vector3(x - 0.08, 0.92, 0.10), Vector3(x - 0.05, 1.10, 0.10)], 0.007, BLACK, 4)
		detail(false)
		rod(Vector3(x - 0.155, 1.18, 0.10), Vector3(x - 0.155, 1.40, 0.10), 0.018, BLACK, 6)
