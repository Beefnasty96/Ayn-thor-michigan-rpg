class_name HospitalMaker
extends QueenMaker
## Builds the designs of FurnitureHospital: beds that fold up, scanners, carts on casters, screens that glow, incubators.
## Knows everything the makers before it do. The look has "hue", the color this hospital likes.

const IVORY := Color(0.90, 0.89, 0.84, K.PLASTIC / 255.0)
const PALE := Color(0.84, 0.86, 0.87, K.PLASTIC / 255.0)
const GREY := Color(0.55, 0.57, 0.59, K.PLASTIC / 255.0)
const NAVY := Color(0.13, 0.22, 0.38, K.PLASTIC / 255.0)
const BLUE := Color(0.16, 0.40, 0.68, K.PLASTIC / 255.0)
const ALARM := Color(0.74, 0.09, 0.08, K.ENAMEL / 255.0)
const SHEET := Color(0.92, 0.93, 0.93, K.CLOTH / 255.0)
const PILLOW := Color(0.95, 0.95, 0.95, K.CLOTH / 255.0)
const BONE := Color(0.90, 0.86, 0.75, K.PLASTIC / 255.0)
const WATER := Color(0.36, 0.66, 0.74, K.ENAMEL / 255.0)
const LIT := Color(1.0, 0.98, 0.90, K.ENAMEL / 255.0)
const CLEAR := Color(0.78, 0.88, 0.90, K.ENAMEL / 255.0)
const GREEN := Color(0.12, 0.46, 0.26, K.ENAMEL / 255.0)
const TOYS_WOOD := Color(0.78, 0.62, 0.42, K.MAPLE / 255.0)
const BLANKETS := [Color(0.62, 0.76, 0.84), Color(0.70, 0.82, 0.74), Color(0.90, 0.88, 0.80), Color(0.52, 0.64, 0.80), Color(0.84, 0.80, 0.88)]

static var _names: Dictionary = (K as Script).get_script_constant_map()


# ------------------------------------------------------------------ parts of many things

func _hue(skin := K.PLASTIC) -> Color:
	return _tone(_l.get("hue", Color(0.20, 0.50, 0.52)), skin)


func _pic(name: String) -> Color:
	return print_of(_names[name])


## Wheels under the corners, i meters in.
func _casters(i := 0.05, r := 0.045, x1 := NAN, z1 := NAN) -> void:
	x1 = _w if is_nan(x1) else x1
	z1 = _dp if is_nan(z1) else z1
	for x: float in [i, x1 - i]:
		for z: float in [i, z1 - i]:
			rod(Vector3(x - 0.015, r, z), Vector3(x + 0.015, r, z), r, BLACK, 8)
			box(x - 0.022, x + 0.022, r, r * 2.1, z - 0.012, z + 0.012, STEEL, SIDES)


## A star of five feet on wheels round x, z.
func _star(x: float, z: float, r: float, col := STEEL) -> void:
	for q in 5:
		var a := TAU * q / 5.0 + 0.3
		var tip := Vector3(x + cos(a) * r, 0.065, z + sin(a) * r)
		rod(Vector3(x, 0.10, z), tip, 0.014, col, 5)
		_ball(tip + Vector3.DOWN * 0.035, 0.03, BLACK)


## A flat screen facing you, its middle at c. up: how far it leans back.
func _display(c: Vector3, w: float, h: float, pic: String, lean := 0.0, frame := BLACK, turn := 0.0) -> void:
	inside(Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -lean), c), func():
		soft(-w * 0.5, w * 0.5, -h * 0.5, h * 0.5, -0.045, 0.0, 0.012, frame)
		print_front(-w * 0.5 + 0.015, w * 0.5 - 0.015, -h * 0.5 + 0.02, h * 0.5 - 0.015, 0.002, _pic(pic)))


## Drawers one over the other with a long grip each.
func _trays_of(x0: float, x1: float, y0: float, y1: float, z: float, heights: Array, cols: Array) -> void:
	var total := 0.0
	for h: float in heights:
		total += h
	var y := y1
	for n in heights.size():
		var h: float = (y1 - y0) * float(heights[n]) / total
		var col: Color = cols[n % cols.size()]
		soft(x0, x1, y - h + 0.006, y - 0.006, z, z + 0.022, 0.006, col)
		detail(true)
		box(x0 + 0.06, x1 - 0.06, y - 0.045, y - 0.026, z + 0.022, z + 0.040, DARK_STEEL if col.get_luminance() > 0.3 else STEEL)
		detail(false)
		y -= h


## A mattress in three parts that can fold: the head raised by `up` radians, the knees a little.
func _mattress(x0: float, x1: float, y: float, z0: float, z1: float, thick: float, up: float, col: Color, blanket := true) -> void:
	var fold := z0 + (z1 - z0) * 0.40
	inside(Transform3D(Basis(Vector3.RIGHT, up), Vector3(0, y, fold)), func():
		soft(x0, x1, 0.0, thick, z0 - fold, 0.02, 0.035, col)
		soft(x0 + 0.02, x1 - 0.02, -0.03, 0.0, z0 - fold + 0.02, 0.0, 0.008, PALE)
		soft(x0 + 0.14, x1 - 0.14, thick - 0.01, thick + 0.10, z0 - fold + 0.05, z0 - fold + 0.43, 0.045, PILLOW))
	soft(x0, x1, y, y + thick, fold - 0.02, z1, 0.035, col)
	if blanket:
		var c: Color = _tone(St.pick(rng, BLANKETS), St.pick(rng, [K.KNIT, K.CLOTH, K.QUILT]))
		soft(x0 - 0.012, x1 + 0.012, y + thick * 0.35, y + thick + 0.018, lerpf(fold, z1, rng.randf_range(0.02, 0.25)), z1 + 0.012, 0.03, c)
		soft(x0 - 0.010, x1 + 0.010, y + thick * 0.4, y + thick + 0.024, lerpf(fold, z1, 0.02), lerpf(fold, z1, 0.12), 0.02, SHEET)


## A rail at the side of a bed: a frame with bars or a molded one with the controls in it.
func _rail(x: float, y: float, z0: float, z1: float, h: float, molded: bool, col: Color) -> void:
	if molded:
		soft(x - 0.018, x + 0.018, y, y + h, z0, z1, 0.017, col)
		detail(true)
		for s: float in [-1.0, 1.0]:
			box(x + s * 0.019 - 0.001, x + s * 0.019 + 0.001, y + h * 0.42, y + h * 0.72, lerpf(z0, z1, 0.2), lerpf(z0, z1, 0.8), _hue(), LEFT | RIGHT)
		detail(false)
		return
	bar([Vector3(x, y, z0), Vector3(x, y + h, z0 + 0.04), Vector3(x, y + h, z1 - 0.04), Vector3(x, y, z1)], 0.013, STEEL, 6)
	detail(true)
	for q in 3:
		var z := lerpf(z0, z1, 0.25 * (q + 1))
		rod(Vector3(x, y, z), Vector3(x, y + h, z), 0.008, STEEL, 5)
	detail(false)


## Lying in it: a body-long hose or cable that hangs.
func _cable(a: Vector3, b: Vector3, sag: float, r := 0.006, col := BLACK) -> void:
	var pts := []
	for q in 7:
		var t := q / 6.0
		pts.append(a.lerp(b, t) + Vector3.DOWN * sag * sin(t * PI))
	bar(pts, r, col, 4)


## A picture on the front of a thin plate.
func _hp_print() -> void:
	var frame: String = _opt("frame", "")
	var f := 0.0 if frame == "none" else 0.02
	if f > 0.0:
		box(0, _w, 0, _h, 0, _dp - 0.004, Color(0.36, 0.24, 0.16, K.WALNUT / 255.0) if frame == "wood" else STEEL)
	print_front(f, _w - f, f, _h - f, _dp, _pic(_d.which[0]))
	if frame == "wood":
		detail(true)
		for q in range(1, 4):
			box(_w * q / 4.0 - 0.006, _w * q / 4.0 + 0.006, f, _h - f, _dp, _dp + 0.008, DARK_STEEL, SIDES)
		box(f, _w - f, _h * 0.5 - 0.006, _h * 0.5 + 0.006, _dp, _dp + 0.008, DARK_STEEL)
		detail(false)


# ------------------------------------------------------------------ beds

func _hp_bed() -> void:
	var icu: bool = _opt("icu", false)
	var birth: bool = _opt("birth", false)
	var molded := icu or birth or hash(int(_l.get("theme", 0))) % 3 != 0
	var y := _h - 0.17
	var frame := PALE if not _opt("kid", false) else _tone(Color(0.95, 0.80, 0.42), K.PLASTIC)
	soft(0.08, _w - 0.08, y - 0.09, y - 0.01, 0.08, _dp - 0.10, 0.02, GREY)
	soft(0.14, _w - 0.14, 0.13, 0.22, 0.20, _dp - 0.24, 0.02, frame)
	for z: float in [0.42, _dp - 0.50]:
		for x: float in [0.22, _w - 0.22]:
			post(Vector3(x, 0.2, z), Vector2(0.035, 0.05), Vector3(x, y - 0.07, z + 0.12), Vector2(0.03, 0.04), STEEL)
	_casters(0.14, 0.07)
	_mattress(0.05, _w - 0.05, y, 0.05, _dp - 0.07 if not birth else _dp * 0.72, 0.17, rng.randf_range(0.15, 0.75) if not birth else 0.7, SHEET, not birth)
	# Boards at the ends, one to grab when they run.
	soft(0.03, _w - 0.03, y - 0.05, 0.98, 0.0, 0.035, 0.03, frame)
	soft(0.16, _w - 0.16, y + 0.14, 0.92, 0.034, 0.040, 0.003, _hue())
	if not birth:
		soft(0.03, _w - 0.03, y - 0.05, y + 0.36, _dp - 0.045, _dp - 0.005, 0.03, frame)
		soft(0.14, _w - 0.14, y + 0.03, y + 0.24, _dp - 0.006, _dp, 0.003, _hue())
	else:
		# The lower part is taken off, the legs go in holders.
		soft(0.12, _w - 0.12, y - 0.12, y - 0.03, _dp * 0.72, _dp - 0.03, 0.03, PALE)
		for s: float in [-1.0, 1.0]:
			var x := _w * 0.5 + s * _w * 0.46
			bar([Vector3(x, y, _dp * 0.62), Vector3(x, y + 0.34, _dp * 0.70)], 0.016, STEEL, 6)
			inside(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, y + 0.36, _dp * 0.72)), func(): soft(-0.07, 0.07, -0.02, 0.05, -0.10, 0.24, 0.03, NAVY))
	for x: float in [0.0 + 0.012, _w - 0.012]:
		_rail(x, y + 0.02, _dp * 0.16, _dp * 0.46, 0.34, molded, frame)
		if not birth and rng.randf() < 0.7:
			_rail(x, y + 0.02 - (0.26 if rng.randf() < 0.4 else 0.0), _dp * 0.52, _dp * 0.80, 0.30, molded, frame)
	detail(true)
	if icu:
		_display(Vector3(_w * 0.5, y + 0.14, _dp + 0.004), 0.26, 0.17, "HP_PUMP", 0.1)
		rod(Vector3(_w - 0.05, y - 0.05, 0.02), Vector3(_w - 0.05, 1.75, 0.02), 0.012, STEEL, 6)
		_drip(Vector3(_w - 0.05, 1.70, 0.03), 0)
	if rng.randf() < 0.5:
		box(_w * 0.5 - 0.11, _w * 0.5 + 0.11, y + 0.02, y + 0.30, _dp, _dp + 0.012, Color(0.66, 0.52, 0.36, K.CHIPBOARD / 255.0))     # the chart
		box(_w * 0.5 - 0.09, _w * 0.5 + 0.09, y + 0.03, y + 0.27, _dp + 0.012, _dp + 0.014, PAPER, FRONT)
	detail(false)


## A bag of fluid that hangs from p. what: 0 saline, 1 blood, 2 something yellow.
func _drip(p: Vector3, what: int) -> void:
	thing("blood_bag" if what == 1 else "iv_bag")
	var col := Color(0.86, 0.91, 0.93, K.PLASTIC / 255.0) if what == 0 else (Color(0.50, 0.04, 0.06, K.PLASTIC / 255.0) if what == 1 else Color(0.92, 0.80, 0.36, K.PLASTIC / 255.0))
	soft(p.x - 0.06, p.x + 0.06, p.y - 0.23, p.y - 0.02, p.z - 0.012, p.z + 0.022, 0.014, col)
	box(p.x - 0.04, p.x + 0.04, p.y - 0.17, p.y - 0.08, p.z + 0.023, p.z + 0.024, PAPER, FRONT)
	rod(p + Vector3(0, -0.23, 0.005), p + Vector3(0, -0.34, 0.005), 0.008, CLEAR, 5)
	done()


func _hp_crib() -> void:
	var y := _h - 0.12
	var c := WHITE
	soft(0.03, _w - 0.03, y - 0.08, y, 0.03, _dp - 0.03, 0.015, c)
	for p in _corners(0.03):
		rod(Vector3(p.x, 0.10, p.y), Vector3(p.x, 1.45, p.y), 0.018, STEEL, 7)
	_casters(0.03, 0.05)
	soft(0.05, _w - 0.05, y, y + 0.12, 0.05, _dp - 0.05, 0.03, _tone(Color(0.70, 0.84, 0.92), K.CLOTH))
	soft(_w * 0.2, _w * 0.8, y + 0.11, y + 0.18, 0.10, 0.36, 0.03, PILLOW)
	soft(0.05, _w - 0.05, y + 0.05, y + 0.14, _dp * 0.5, _dp - 0.05, 0.03, _tone(St.pick(rng, TOYS), K.QUILT).lightened(0.35))
	for h: float in [y + 0.02, 1.43]:
		for x: float in [0.03, _w - 0.03]:
			rod(Vector3(x, h, 0.03), Vector3(x, h, _dp - 0.03), 0.014, STEEL, 6)
		for z: float in [0.03, _dp - 0.03]:
			rod(Vector3(0.03, h, z), Vector3(_w - 0.03, h, z), 0.014, STEEL, 6)
	detail(true)
	var n := int(_dp / 0.11)
	for q in range(1, n):
		for x: float in [0.03, _w - 0.03]:
			rod(Vector3(x, y, _dp * q / n), Vector3(x, 1.43, _dp * q / n), 0.006, STEEL, 4)
	for q in range(1, 7):
		for z: float in [0.03, _dp - 0.03]:
			rod(Vector3(_w * q / 7.0, y, z), Vector3(_w * q / 7.0, 1.43, z), 0.006, STEEL, 4)
	detail(false)
	_bear(Vector3(_w * 0.32, y + 0.13, 0.46), 0.22)


## A teddy bear that sits at p.
func _bear(p: Vector3, h: float) -> void:
	thing("stuffed_bear")
	var c: Color = _tone(St.pick(rng, [Color(0.55, 0.36, 0.22), Color(0.80, 0.66, 0.48), Color(0.86, 0.60, 0.66), Color(0.50, 0.62, 0.78)]), K.VELVET)
	turned(p.x, p.z, [Vector2(h * 0.20, p.y), Vector2(h * 0.27, p.y + h * 0.18), Vector2(h * 0.20, p.y + h * 0.46), Vector2(0, p.y + h * 0.5)], 9, c)
	_ball(p + Vector3.UP * h * 0.68, h * 0.22, c)
	for s: float in [-1.0, 1.0]:
		_ball(p + Vector3(s * h * 0.17, h * 0.86, 0), h * 0.08, c)
		_ball(p + Vector3(s * h * 0.17, h * 0.09, h * 0.24), h * 0.11, c)
		_ball(p + Vector3(s * h * 0.27, h * 0.33, h * 0.08), h * 0.09, c)
		_ball(p + Vector3(s * h * 0.07, h * 0.72, h * 0.20), h * 0.025, BLACK)
	_ball(p + Vector3(0, h * 0.63, h * 0.19), h * 0.08, c.lightened(0.3))
	done()


func _hp_platform() -> void:
	soft(0, _w, 0, _h - 0.12, 0, _dp, 0.04, _tone(Color(0.62, 0.66, 0.66), K.PLASTIC))
	soft(0.03, _w - 0.03, _h - 0.12, _h, 0.03, _dp - 0.03, 0.04, _tone(Color(0.26, 0.42, 0.46), K.LEATHER))
	soft(0.14, _w - 0.14, _h - 0.01, _h + 0.08, 0.06, 0.40, 0.04, PILLOW)
	soft(0.02, _w - 0.02, _h - 0.06, _h + 0.02, _dp * 0.45, _dp - 0.03, 0.03, _tone(St.pick(rng, BLANKETS), K.KNIT))
	# An open box for what they have.
	box(_w - 0.004, _w, 0.08, _h - 0.16, _dp * 0.3, _dp * 0.7, SCREEN, RIGHT)


func _hp_gurney() -> void:
	var y := _h - 0.10
	soft(0.05, _w - 0.05, y - 0.05, y, 0.05, _dp - 0.05, 0.015, GREY)
	for z: float in [0.45, _dp - 0.45]:
		turned(_w * 0.5, z, [Vector2(0.09, 0.22), Vector2(0.09, 0.45), Vector2(0.065, 0.45), Vector2(0.065, y - 0.04)], 10, STEEL)
	soft(0.12, _w - 0.12, 0.17, 0.25, 0.16, _dp - 0.16, 0.03, PALE)
	_casters(0.10, 0.085)
	_mattress(0.06, _w - 0.06, y, 0.06, _dp - 0.06, 0.09, rng.randf_range(0.0, 0.6), _tone(Color(0.20, 0.26, 0.34), K.LEATHER), rng.randf() < 0.6)
	for x: float in [0.02, _w - 0.02]:
		_rail(x, y - 0.02, _dp * 0.22, _dp * 0.78, 0.30 if rng.randf() < 0.7 else 0.06, false, STEEL)
	detail(true)
	if rng.randf() < 0.5:
		rod(Vector3(0.05, y, 0.05), Vector3(0.05, 1.85, 0.05), 0.010, STEEL, 6)
		_drip(Vector3(0.05, 1.83, 0.06), 0)
	if rng.randf() < 0.5:
		rod(Vector3(_w * 0.5 - 0.02, 0.31, 0.5), Vector3(_w * 0.5 - 0.02, 0.31, 1.05), 0.055, GREEN, 9)      # oxygen under it
	detail(false)


func _hp_ortable() -> void:
	var y := _h - 0.09
	soft(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.0, 0.14, _dp * 0.30, _dp * 0.66, 0.04, STEEL)
	soft(_w * 0.5 - 0.13, _w * 0.5 + 0.13, 0.12, y - 0.08, _dp * 0.40, _dp * 0.56, 0.04, STEEL)
	soft(0.04, _w - 0.04, y - 0.09, y, 0.06, _dp - 0.05, 0.012, STEEL)
	var pad := _tone(Color(0.07, 0.08, 0.09), K.LEATHER)
	for e: Array in [[0.0, 0.14], [0.15, 0.50], [0.51, 0.74], [0.75, 1.0]]:
		soft(0.05 if e[1] > 0.2 else 0.15, _w - 0.05 if e[1] > 0.2 else _w - 0.15, y, y + 0.08, _dp * float(e[0]), _dp * float(e[1]), 0.025, pad)
	# Arm boards, straps.
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, s * 1.25), Vector3(_w * 0.5 + s * _w * 0.42, y + 0.01, _dp * 0.26)), func():
			soft(-0.07, 0.07, -0.02, 0.05, 0.0, 0.62, 0.02, pad)
			box(-0.075, 0.075, 0.05, 0.053, 0.36, 0.41, NAVY))
		detail(true)
		rod(Vector3(_w * 0.5 + s * _w * 0.49, y - 0.05, 0.2), Vector3(_w * 0.5 + s * _w * 0.49, y - 0.05, _dp - 0.2), 0.011, St.CHROME, 5)
		detail(false)
	box(0.03, _w - 0.03, y + 0.080, y + 0.084, _dp * 0.62, _dp * 0.65, NAVY)
	if rng.randf() < 0.6:
		soft(0.03, _w - 0.03, y + 0.05, y + 0.10, _dp * 0.30, _dp * 0.98, 0.03, _tone(Color(0.16, 0.42, 0.56), K.CLOTH))


func _hp_examtable() -> void:
	var y := _h - 0.12
	var c: Color = _hue(K.ENAMEL).lightened(0.35)
	soft(0.03, _w - 0.03, 0.06, y, 0.04, _dp - 0.14, 0.015, c)
	box(0.06, _w - 0.06, 0.0, 0.06, 0.08, _dp - 0.2, BLACK, SIDES)
	var pad := _tone(_l.get("hue", Color(0.2, 0.4, 0.45)), K.LEATHER).darkened(0.15)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, y, _dp * 0.42)), func():
		soft(0, _w, 0, 0.11, -_dp * 0.44, 0.02, 0.04, pad)
		box(0.10, _w - 0.10, 0.111, 0.113, -_dp * 0.43, 0.02, PAPER, TOP))
	soft(0, _w, y, y + 0.11, _dp * 0.41, _dp, 0.04, pad)
	box(0.10, _w - 0.10, y + 0.111, y + 0.113, _dp * 0.41, _dp, PAPER, TOP)
	box(0.10, _w - 0.10, y - 0.10, y + 0.11, _dp, _dp + 0.002, PAPER, FRONT)
	for q in 2:
		var a := _w * q * 0.5 + 0.05
		_trays_of(a, a + _w * 0.5 - 0.08, 0.34, y - 0.06, _dp - 0.14, [1, 1], [c.lightened(0.15)])
	soft(0.12, _w - 0.12, 0.12, 0.22, _dp - 0.16, _dp + 0.02, 0.01, STEEL)       # the step
	rod(Vector3(0.06, y + 0.18, 0.06), Vector3(_w - 0.06, y + 0.18, 0.06), 0.05, PAPER, 9)


func _hp_mattable() -> void:
	for p in _corners(0.10):
		box(p.x - 0.05, p.x + 0.05, 0, _h - 0.14, p.y - 0.05, p.y + 0.05, Color(0.66, 0.50, 0.33, K.MAPLE / 255.0), SIDES)
	box(0.03, _w - 0.03, _h - 0.16, _h - 0.09, 0.03, _dp - 0.03, Color(0.66, 0.50, 0.33, K.MAPLE / 255.0))
	soft(0, _w, _h - 0.09, _h, 0, _dp, 0.03, _hue(K.LEATHER))
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, _h, 0.25)), func(): soft(-0.35, 0.35, 0.0, 0.16, -0.15, 0.15, 0.06, NAVY))
	rod(Vector3(_w * 0.3, _h + 0.07, _dp * 0.7), Vector3(_w * 0.8, _h + 0.07, _dp * 0.75), 0.07, _tone(Color(0.90, 0.50, 0.16), K.PEBBLED), 10)


# ------------------------------------------------------------------ round a bed

func _hp_headwall() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.004, 0.02, Color(0.72, 0.60, 0.45, K.MAPLE / 255.0))
	var n := maxi(1, roundi(_w / 1.0))
	# Oxygen, air, suction and sockets are the middle of the picture.
	for q in n:
		var a := lerpf(0.04, _w - 0.04, float(q) / n)
		var b := lerpf(0.04, _w - 0.04, float(q + 1) / n)
		var s := shift
		shift = Vector2.ZERO
		quad(Vector3(a, 0.04, _dp), Vector3(b, 0.04, _dp), Vector3(b, 0.30, _dp), Vector3(a, 0.30, _dp), Vector3.BACK, _pic("HP_PANEL"), Vector2(0, 0.28), Vector2(1, 0.28), Vector2(1, 0.72), Vector2(0, 0.72))
		shift = s
	soft(0.05, _w - 0.05, _h - 0.08, _h - 0.02, _dp - 0.01, _dp + 0.05, 0.015, LIT)
	detail(true)
	# A flow meter and a jar for suction.
	turned(_w * 0.2, _dp + 0.05, [Vector2(0.018, 0.16), Vector2(0.018, 0.30), Vector2(0.0, 0.31)], 7, CLEAR)
	turned(_w * 0.2, _dp + 0.05, [Vector2(0.03, 0.06), Vector2(0.035, 0.15), Vector2(0.0, 0.16)], 8, GREEN)
	turned(_w * 0.8, _dp + 0.06, [Vector2(0.05, 0.0), Vector2(0.055, 0.16), Vector2(0.0, 0.17)], 9, CLEAR)
	_cable(Vector3(_w * 0.2, 0.08, _dp + 0.05), Vector3(_w * 0.42, -0.30, _dp + 0.1), 0.16, 0.007, GREEN)
	detail(false)


func _hp_monitor() -> void:
	box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h * 0.3, _h * 0.7, 0, 0.02, STEEL)
	rod(Vector3(_w * 0.5, _h * 0.5, 0.02), Vector3(_w * 0.5, _h * 0.5, _dp - 0.08), 0.022, STEEL, 7)
	soft(0, _w, 0, _h, _dp - 0.09, _dp - 0.004, 0.018, PALE)
	print_front(0.02, _w - 0.02, 0.05, _h - 0.02, _dp, _pic("HP_VITALS"))
	detail(true)
	for q in 5:
		_ball(Vector3(0.06 + q * 0.05, 0.026, _dp - 0.002), 0.009, [GREEN, GREY, GREY, YELLOW, ALARM][q])
	for q in 3:
		_cable(Vector3(0.05 + q * 0.03, 0.03, _dp - 0.05), Vector3(-0.10 + q * 0.05, -0.55, _dp), 0.12, 0.004, [GREEN, BLACK, GREY][q])
	detail(false)


func _hp_ivpole(pumps := 1) -> void:
	var c := Vector2(_w * 0.5, _dp * 0.5)
	_star(c.x, c.y, _w * 0.46)
	rod(Vector3(c.x, 0.10, c.y), Vector3(c.x, _h, c.y), 0.013, STEEL, 7)
	for q in 4:
		var a := TAU * q / 4.0 + 0.5
		bar([Vector3(c.x, _h - 0.02, c.y), Vector3(c.x + cos(a) * 0.12, _h - 0.03, c.y + sin(a) * 0.12), Vector3(c.x + cos(a) * 0.14, _h + 0.015, c.y + sin(a) * 0.14)], 0.006, STEEL, 5)
		if q < 1 + pumps and (q == 0 or rng.randf() < 0.75):
			_drip(Vector3(c.x + cos(a) * 0.125, _h - 0.03, c.y + sin(a) * 0.125), 0 if rng.randf() < 0.7 else rng.randi_range(1, 2))
	for q in pumps:
		var y := 1.12 + q * 0.22 - (0.24 if pumps > 2 else 0.0)
		soft(c.x - 0.11, c.x + 0.11, y, y + 0.19, c.y - 0.03, c.y + 0.10, 0.02, PALE)
		print_front(c.x - 0.095, c.x + 0.095, y + 0.02, y + 0.17, c.y + 0.102, _pic("HP_PUMP"))
	detail(true)
	_cable(Vector3(c.x + 0.1, _h - 0.38, c.y + 0.06), Vector3(c.x + 0.05, 1.30, c.y + 0.1), 0.05, 0.004, CLEAR)
	_cable(Vector3(c.x, 1.12, c.y + 0.1), Vector3(c.x + 0.16, 0.85, c.y + 0.2), 0.3, 0.004, CLEAR)
	detail(false)


func _hp_pumpstand() -> void:
	_hp_ivpole(4)


func _hp_vent() -> void:
	_casters(0.05, 0.05)
	soft(0.02, _w - 0.02, 0.09, 0.15, 0.02, _dp - 0.02, 0.02, GREY)
	soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.14, 0.80, _dp * 0.3, _dp * 0.5, 0.02, PALE)
	soft(0.04, _w - 0.04, 0.72, 1.02, 0.04, _dp - 0.08, 0.03, PALE)
	soft(0.08, _w - 0.08, 0.76, 0.86, _dp - 0.085, _dp - 0.075, 0.004, _hue())
	_display(Vector3(_w * 0.5, _h - 0.17, _dp * 0.55), _w - 0.04, 0.30, "HP_VITALS", 0.15)
	detail(true)
	# Hoses with ridges to the patient.
	for q in 2:
		var pts := []
		for k in 8:
			var t := k / 7.0
			pts.append(Vector3(0.12 + q * 0.12 - t * 0.35, 0.86 + 0.32 * sin(t * PI * 0.8), _dp - 0.06 + 0.10 * sin(t * PI)))
		bar(pts, 0.017, Color(0.72, 0.84, 0.90, K.RIBBED / 255.0) if q == 0 else Color(0.90, 0.90, 0.88, K.RIBBED / 255.0), 7)
	turned(_w - 0.10, _dp - 0.05, [Vector2(0.04, 0.60), Vector2(0.045, 0.70), Vector2(0.0, 0.72)], 9, CLEAR)
	detail(false)


func _hp_bedside() -> void:
	var c := Color(0.72, 0.58, 0.42, K.MAPLE / 255.0)
	_casters(0.05, 0.03)
	box(0, _w, 0.06, _h - 0.03, 0, _dp - 0.02, c, ALL & ~TOP, true)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.012, IVORY)
	_trays_of(0.01, _w - 0.01, _h * 0.62, _h - 0.04, _dp - 0.02, [1], [c])
	soft(0.01, _w - 0.01, 0.08, _h * 0.61, _dp - 0.02, _dp, 0.006, c)
	detail(true)
	box(0.06, 0.08, _h * 0.40, _h * 0.55, _dp, _dp + 0.02, STEEL)
	match rng.randi() % 4:
		0: _vase(Vector3(_w * 0.5, _h, _dp * 0.4))
		1: _bear(Vector3(_w * 0.4, _h, _dp * 0.4), 0.20)
		2: _jug(Vector3(_w * 0.35, _h, _dp * 0.45))
		_:
			_jug(Vector3(_w * 0.3, _h, _dp * 0.35))
			thing("tissues")
			soft(_w * 0.55, _w * 0.9, _h, _h + 0.08, _dp * 0.3, _dp * 0.7, 0.01, _tone(St.pick(rng, TOYS), K.CARDBOARD))    # tissues
			done()
	detail(false)


func _jug(p: Vector3) -> void:
	thing("water_pitcher")
	turned(p.x, p.z, [Vector2(0.045, p.y), Vector2(0.055, p.y + 0.17), Vector2(0.058, p.y + 0.18), Vector2(0.0, p.y + 0.19)], 10, _tone(Color(0.62, 0.78, 0.86), K.PLASTIC))
	turned(p.x + 0.13, p.z + 0.03, [Vector2(0.026, p.y), Vector2(0.034, p.y + 0.09)], 8, WHITE)
	done()


func _vase(p: Vector3, big := 1.0) -> void:
	thing("vase")
	turned(p.x, p.z, [Vector2(0.03 * big, p.y), Vector2(0.05 * big, p.y + 0.07 * big), Vector2(0.03 * big, p.y + 0.14 * big), Vector2(0.036 * big, p.y + 0.15 * big)], 9, _tone(St.pick(rng, TOYS), K.ENAMEL))
	for q in 8:
		var a := q * 2.4
		var tip := p + Vector3(cos(a) * 0.09, 0.26 + 0.05 * sin(q * 1.7), sin(a) * 0.08) * big
		rod(p + Vector3.UP * 0.13 * big, tip, 0.004, Color(0.22, 0.44, 0.20, K.PLASTIC / 255.0), 4)
		_ball(tip, 0.032 * big, _tone(St.pick(rng, [Color(0.90, 0.30, 0.40), Color(0.96, 0.78, 0.22), Color(0.94, 0.92, 0.90), Color(0.68, 0.40, 0.78), Color(0.95, 0.55, 0.30)]), K.VELVET))
	done()


func _hp_overbed() -> void:
	for z: float in [0.06, _dp - 0.06]:
		soft(0.0, _w * 0.75, 0.04, 0.08, z - 0.025, z + 0.025, 0.01, STEEL)
	for x: float in [0.05, _w * 0.7]:
		for z: float in [0.06, _dp - 0.06]:
			_ball(Vector3(x, 0.03, z), 0.03, BLACK)
	soft(0.0, 0.07, 0.05, _h - 0.04, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, 0.015, STEEL)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.012, Color(0.72, 0.58, 0.42, K.MAPLE / 255.0))
	detail(true)
	if rng.randf() < 0.65:
		_meal(Vector3(_w * 0.55, _h, _dp * 0.5))
	else:
		_jug(Vector3(_w * 0.4, _h, _dp * 0.5))
	detail(false)


## A tray with what they call lunch.
func _meal(p: Vector3) -> void:
	thing("meal_tray")
	soft(p.x - 0.21, p.x + 0.21, p.y, p.y + 0.014, p.z - 0.15, p.z + 0.15, 0.006, _hue().lightened(0.2))
	turned(p.x - 0.04, p.z + 0.02, [Vector2(0.06, p.y + 0.014), Vector2(0.105, p.y + 0.03), Vector2(0.0, p.y + 0.026)], 14, WHITE)
	soft(p.x - 0.10, p.x - 0.02, p.y + 0.028, p.y + 0.05, p.z - 0.03, p.z + 0.05, 0.012, Color(0.55, 0.34, 0.19, K.PLASTIC / 255.0))
	_ball(Vector3(p.x + 0.01, p.y + 0.04, p.z + 0.02), 0.025, Color(0.92, 0.88, 0.74, K.PLASTIC / 255.0))
	for q in 5:
		_ball(Vector3(p.x - 0.05 + q * 0.018, p.y + 0.036, p.z + 0.075), 0.009, Color(0.30, 0.54, 0.20, K.PLASTIC / 255.0))
	turned(p.x + 0.13, p.z - 0.07, [Vector2(0.026, p.y + 0.014), Vector2(0.034, p.y + 0.06), Vector2(0.0, p.y + 0.06)], 8, Color(0.86, 0.20, 0.16, K.PLASTIC / 255.0))    # Jell-O
	turned(p.x + 0.14, p.z + 0.06, [Vector2(0.026, p.y + 0.014), Vector2(0.032, p.y + 0.10), Vector2(0.0, p.y + 0.10)], 8, WHITE)
	done()


func _hp_curtain() -> void:
	rod(Vector3(0, _h, _dp * 0.5), Vector3(_w, _h, _dp * 0.5), 0.012, STEEL, 6)
	var n := int(_w / 0.10)
	var net := Color(0.88, 0.92, 0.92, K.CLOTH / 255.0)
	for side_: float in [1.0, -1.0]:
		for q in n:
			var x0 := _w * q / n
			var x1 := _w * (q + 1) / n
			var z0 := _dp * 0.5 + (0.032 if q % 2 else -0.032) + side_ * 0.003
			var z1 := _dp * 0.5 + (-0.032 if q % 2 else 0.032) + side_ * 0.003
			var nrm := Vector3(z0 - z1, 0, x1 - x0).normalized() * side_
			var u0 := q / 12.0
			var u1 := (q + 1) / 12.0
			quad(Vector3(x0, 0, z0), Vector3(x1, 0, z1), Vector3(x1, _h - 0.42, z1), Vector3(x0, _h - 0.42, z0), nrm, _pic("HP_CURTAIN"), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1.2), Vector2(u0, 1.2))
			quad(Vector3(x0, _h - 0.42, z0), Vector3(x1, _h - 0.42, z1), Vector3(x1, _h - 0.03, z1), Vector3(x0, _h - 0.03, z0), nrm, net, Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 0.4), Vector2(u0, 0.4))
	detail(true)
	for q in range(0, n + 1, 2):
		rod(Vector3(_w * q / n, _h - 0.03, _dp * 0.5), Vector3(_w * q / n, _h + 0.01, _dp * 0.5), 0.006, STEEL, 4)
	detail(false)


func _hp_recliner() -> void:
	var c: Color = _hue(K.LEATHER).darkened(0.1)
	var seat := 0.44
	_casters(0.08, 0.04)
	soft(0.10, _w - 0.10, 0.08, 0.30, 0.12, 0.70, 0.02, GREY)
	soft(0.11, _w - 0.11, 0.28, seat, 0.20, 0.76, 0.05, c)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.28), Vector3(0, seat - 0.08, 0.30)), func():
		soft(0.10, _w - 0.10, 0.0, _h - 0.36, -0.12, 0.02, 0.05, c)
		soft(0.20, _w - 0.20, _h - 0.62, _h - 0.42, 0.0, 0.06, 0.03, c.lightened(0.08)))
	for s: float in [0.0, 1.0]:
		var x := lerpf(0.0, _w - 0.12, s)
		soft(x, x + 0.12, seat + 0.10, seat + 0.18, 0.16, 0.78, 0.03, c)
		soft(x + 0.03, x + 0.09, 0.14, seat + 0.12, 0.22, 0.70, 0.02, IVORY)
	var foot := _dp - 0.02 if _opt("long", false) else 0.84
	inside(Transform3D(Basis(Vector3.RIGHT, 0.95 if not _opt("long", false) else 0.25), Vector3(0, seat - 0.06, 0.74)), func(): soft(0.12, _w - 0.12, -0.04, 0.05, 0.0, maxf(foot - 0.74, 0.30), 0.03, c))
	if _opt("long", false):
		box(_w - 0.02, _w + 0.10, seat + 0.19, seat + 0.205, 0.30, 0.62, IVORY)


func _hp_wardrobe() -> void:
	var c := Color(0.72, 0.58, 0.42, K.MAPLE / 255.0)
	box(0, _w, 0.06, _h, 0, _dp - 0.02, c, ALL, true)
	box(0.02, _w - 0.02, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES)
	var n := 2 if _w > 0.8 else 1
	for q in n:
		var a := _w * q / n + 0.005
		var b := _w * (q + 1) / n - 0.005
		soft(a, b, 0.42, _h - 0.02, _dp - 0.02, _dp, 0.006, c)
		detail(true)
		var x := b - 0.05 if q == 0 else a + 0.05
		rod(Vector3(x, 1.0, _dp + 0.025), Vector3(x, 1.25, _dp + 0.025), 0.008, STEEL, 6)
		detail(false)
	_trays_of(0.005, _w - 0.005, 0.08, 0.41, _dp - 0.02, [1], [c])


func _hp_wheelchair() -> void:
	var c := NAVY if rng.randf() < 0.6 else _tone(Color(0.50, 0.10, 0.12), K.PLASTIC)
	for x: float in [0.05, _w - 0.05]:
		var z := 0.36
		_tire(Vector3(x, 0.31, z), 0.30, 0.016)
		detail(true)
		for q in 8:
			var a := TAU * q / 8.0
			rod(Vector3(x, 0.31, z), Vector3(x, 0.31 + cos(a) * 0.29, z + sin(a) * 0.29), 0.003, STEEL, 3)
		_tire(Vector3(x + (-0.03 if x < _w * 0.5 else 0.03), 0.31, z), 0.25, 0.008, St.CHROME)
		detail(false)
		_tire(Vector3(x + (0.05 if x < _w * 0.5 else -0.05), 0.10, 0.78), 0.09, 0.014)
		var i := x + (0.06 if x < _w * 0.5 else -0.06)
		bar([Vector3(i, _h, 0.02), Vector3(i, _h - 0.03, 0.12), Vector3(i, 0.30, 0.17), Vector3(i, 0.28, 0.70), Vector3(i, 0.48, 0.74), Vector3(i, 0.12, 0.92)], 0.012, STEEL, 6)
		bar([Vector3(i, 0.66, 0.16), Vector3(i, 0.67, 0.56), Vector3(i, 0.48, 0.60)], 0.011, STEEL, 6)
		soft(i - 0.025, i + 0.025, 0.67, 0.70, 0.20, 0.52, 0.012, BLACK)
		soft(i - 0.07, i + 0.07, 0.10, 0.125, 0.82, 0.99, 0.008, BLACK)
	soft(0.12, _w - 0.12, 0.46, 0.51, 0.16, 0.60, 0.02, c)
	soft(0.12, _w - 0.12, 0.50, 0.88, 0.12, 0.15, 0.012, c)


## A wheel that stands across x.
func _tire(c: Vector3, r: float, thick: float, col := BLACK) -> void:
	var pts := []
	for q in 17:
		var a := TAU * q / 16.0
		pts.append(c + Vector3(0, cos(a) * r, sin(a) * r))
	bar(pts, thick, col, 5)


func _hp_walker() -> void:
	for x: float in [0.03, _w - 0.03]:
		bar([Vector3(x, 0.02, 0.04), Vector3(x, _h, 0.12), Vector3(x, _h, 0.34), Vector3(x, 0.02, _dp - 0.03)], 0.013, St.CHROME, 6)
		rod(Vector3(x, _h + 0.004, 0.16), Vector3(x, _h + 0.004, 0.31), 0.018, GREY, 7)
		rod(Vector3(x, 0.36, 0.08), Vector3(x, 0.36, 0.38), 0.010, St.CHROME, 5)
		for z: float in [0.04, _dp - 0.03]:
			_ball(Vector3(x, 0.03, z), 0.033, Color(0.78, 0.86, 0.20, K.VELVET / 255.0))      # tennis balls
	for y: float in [0.42, _h - 0.10]:
		rod(Vector3(0.03, y, 0.09), Vector3(_w - 0.03, y, 0.09), 0.011, St.CHROME, 6)


func _hp_commode() -> void:
	for p in _corners(0.05):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, 0.68, p.y), 0.013, STEEL, 6)
	for x: float in [0.05, _w - 0.05]:
		soft(x - 0.025, x + 0.025, 0.67, 0.71, 0.06, _dp - 0.05, 0.012, GREY)
	soft(0.06, _w - 0.06, 0.44, 0.48, 0.05, _dp - 0.04, 0.018, IVORY)
	soft(0.10, _w - 0.10, 0.48, 0.50, 0.08, _dp - 0.06, 0.01, WHITE)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.12, 0.20), Vector2(0.15, 0.43)], 12, GREY)
	soft(0.08, _w - 0.08, 0.62, _h, 0.03, 0.07, 0.02, IVORY)


func _hp_tv() -> void:
	rod(Vector3(_w * 0.5, _h * 0.5, 0), Vector3(_w * 0.5, _h * 0.5, _dp - 0.03), 0.02, BLACK, 6)
	soft(0, _w, 0, _h, _dp - 0.05, _dp - 0.003, 0.012, BLACK)
	box(0.02, _w - 0.02, 0.03, _h - 0.02, _dp - 0.003, _dp, SCREEN, FRONT)


func _hp_sharps() -> void:
	soft(0.0, 0.20, 0.0, 0.34, 0.0, _dp - 0.02, 0.015, ALARM)
	soft(0.02, 0.18, 0.34, 0.40, 0.0, _dp - 0.03, 0.015, CLEAR)
	_corner_of("HP_DANGER", 0.03, 0.17, 0.08, 0.22, _dp - 0.018, 0, 0)
	# Gloves in three sizes.
	for q in 3:
		var y := 0.02 + q * 0.165
		soft(0.24, _w, y, y + 0.15, 0.0, 0.10, 0.006, _tone([Color(0.62, 0.80, 0.90), Color(0.70, 0.86, 0.72), Color(0.86, 0.78, 0.90)][q], K.CARDBOARD))
		detail(true)
		soft(0.30, _w - 0.06, y + 0.05, y + 0.10, 0.09, 0.115, 0.012, Color(0.42, 0.56, 0.82, K.PLASTIC / 255.0))
		detail(false)


## One quarter of a picture that has four: col and row from the left top.
func _corner_of(pic: String, x0: float, x1: float, y0: float, y1: float, z: float, col: int, row: int) -> void:
	var s := shift
	shift = Vector2.ZERO
	var u := col * 0.5
	var v := 0.5 - row * 0.5
	quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3.BACK, _pic(pic), Vector2(u, v), Vector2(u + 0.5, v), Vector2(u + 0.5, v + 0.5), Vector2(u, v + 0.5))
	shift = s


func _hp_sanitizer() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.03, WHITE)
	soft(0.02, _w - 0.02, _h * 0.42, _h * 0.88, _dp - 0.006, _dp + 0.004, 0.004, _hue())
	box(_w * 0.35, _w * 0.65, 0.02, 0.06, _dp, _dp + 0.02, GREY)


func _hp_sink() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, Color(0.72, 0.58, 0.42, K.MAPLE / 255.0), 2 if _w > 0.7 else 1)
	soft(-0.005, _w + 0.005, _h - 0.03, _h, 0, _dp + 0.005, 0.012, IVORY)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.20, _h + 0.002), Vector2(0.17, _h - 0.004), Vector2(0.0, _h - 0.005)], 16, GREY.lightened(0.3), 1.0, 0.8)
	box(0, _w, _h, _h + 0.10, 0, 0.015, IVORY)
	# A high spout with long levers: for elbows.
	bar([Vector3(_w * 0.5, _h, 0.08), Vector3(_w * 0.5, _h + 0.28, 0.08), Vector3(_w * 0.5, _h + 0.33, 0.14), Vector3(_w * 0.5, _h + 0.28, 0.22)], 0.011, St.CHROME, 7)
	detail(true)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(_w * 0.5 + s * 0.09, _h + 0.02, 0.08), Vector3(_w * 0.5 + s * 0.12, _h + 0.04, 0.20), 0.008, St.CHROME, 5)
	soft(_w * 0.5 - 0.26, _w * 0.5 - 0.15, _h + 0.22, _h + 0.42, 0, 0.10, 0.02, WHITE)
	soft(minf(_w - 0.26, _w * 0.5 + 0.10), minf(_w, _w * 0.5 + 0.36), _h + 0.30, _h + 0.60, 0, 0.12, 0.01, PALE)
	box(minf(_w - 0.22, _w * 0.5 + 0.14), minf(_w - 0.04, _w * 0.5 + 0.32), _h + 0.26, _h + 0.30, 0.03, 0.08, PAPER)
	detail(false)


func _hp_scrubsink() -> void:
	soft(0, _w, 0.62, _h, 0, 0.06, 0.02, STEEL)
	box(0, _w, 0.66, 0.90, 0.05, _dp, STEEL, ALL & ~TOP)
	quad(Vector3(0.03, 0.90, _dp - 0.02), Vector3(_w - 0.03, 0.90, _dp - 0.02), Vector3(_w - 0.03, 0.74, 0.08), Vector3(0.03, 0.74, 0.08), Vector3(0, 1, 0.2).normalized(), DARK_STEEL, Vector2.ZERO, Vector2(_w, 0), Vector2(_w, 0.5), Vector2(0, 0.5))
	soft(-0.01, _w + 0.01, 0.88, 0.92, _dp - 0.03, _dp, 0.012, STEEL)
	box(0.0, _w, 0.92, _h + 0.42, 0.0, 0.03, STEEL)
	for x: float in [0.10, _w - 0.16]:
		box(x, x + 0.06, 0, 0.66, 0.05, 0.14, STEEL, SIDES)
	for q in maxi(2, int(_w / 0.75)):
		var x := _w * (q + 0.5) / maxi(2, int(_w / 0.75))
		bar([Vector3(x, 1.10, 0.03), Vector3(x, 1.24, 0.08), Vector3(x, 1.26, 0.22), Vector3(x, 1.18, 0.26)], 0.013, St.CHROME, 7)
		soft(x - 0.09, x + 0.09, 0.52, 0.62, _dp - 0.12, _dp - 0.02, 0.01, BLACK)          # with the knee
		detail(true)
		soft(x + 0.14, x + 0.24, 1.14, 1.32, 0.03, 0.10, 0.012, WHITE)
		soft(x - 0.27, x - 0.14, 1.10, 1.28, 0.03, 0.10, 0.006, _tone(Color(0.46, 0.66, 0.84), K.CARDBOARD))
		detail(false)


func _hp_grabbar() -> void:
	bar([Vector3(0.02, 0.03, 0), Vector3(0.02, 0.03, _dp - 0.02), Vector3(_w - 0.02, 0.03, _dp - 0.02), Vector3(_w - 0.02, 0.03, 0)], 0.016, St.CHROME, 8)
	for x: float in [0.02, _w - 0.02]:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.03, 0)), func(): turned(0, 0, [Vector2(0.035, 0), Vector2(0.03, 0.008), Vector2(0, 0.009)], 10, St.CHROME))


# ------------------------------------------------------------------ carts

func _hp_cart() -> void:
	var kind: String = _d.kind
	var body: Color = {"crash": ALARM, "med": PALE, "iso": YELLOW, "treat": BLUE, "iv": _tone(Color(0.36, 0.56, 0.44), K.PLASTIC)}[kind]
	_casters(0.07, 0.055)
	soft(0, _w, 0.12, 0.20, 0, _dp, 0.02, GREY)
	box(0.03, _w - 0.03, 0.18, _h - 0.05, 0.02, _dp - 0.03, body, ALL & ~TOP)
	soft(0, _w, _h - 0.06, _h - 0.02, 0, _dp, 0.02, body if kind != "med" else IVORY)
	for e: Array in [[0.0, 0.02, 0.0, _dp], [_w - 0.02, _w, 0.0, _dp], [0.0, _w, 0.0, 0.02]]:
		box(e[0], e[1], _h - 0.03, _h + 0.02, e[2], e[3], body)
	var cols := {"crash": [ALARM], "med": [BLUE, WHITE, WHITE], "iso": [YELLOW], "treat": [PALE], "iv": [IVORY]}
	_trays_of(0.04, _w - 0.04, 0.21, _h - 0.07, _dp - 0.03, [1, 1, 1, 1.5, 2] if kind != "iv" else [1, 1, 1.4, 1.4], cols[kind])
	bar([Vector3(_w, _h - 0.16, 0.10), Vector3(_w + 0.05, _h - 0.14, 0.10), Vector3(_w + 0.05, _h - 0.14, _dp - 0.10), Vector3(_w, _h - 0.16, _dp - 0.10)], 0.012, STEEL, 6)
	detail(true)
	match kind:
		"crash":
			# The defibrillator, with its paddles, oxygen at the side, a board for the back.
			soft(0.08, 0.46, _h - 0.02, _h + 0.28, 0.10, 0.40, 0.03, IVORY)
			print_front(0.11, 0.31, _h + 0.07, _h + 0.25, 0.402, _pic("HP_VITALS"))
			soft(0.33, 0.44, _h + 0.02, _h + 0.10, 0.40, 0.45, 0.02, ALARM)
			soft(0.33, 0.44, _h + 0.13, _h + 0.21, 0.40, 0.45, 0.02, BLACK)
			_cable(Vector3(0.38, _h + 0.03, 0.43), Vector3(0.62, _h + 0.02, 0.30), -0.12, 0.007)
			soft(0.55, 0.72, _h - 0.02, _h + 0.10, 0.14, 0.30, 0.02, _hue())
			soft(0.06, _w - 0.06, 0.24, _h + 0.10, -0.004, 0.014, 0.004, IVORY)
			rod(Vector3(-0.055, 0.25, 0.2), Vector3(-0.055, 0.75, 0.2), 0.05, GREEN, 9)
			box(0.10, _w - 0.10, _h - 0.15, _h - 0.10, _dp - 0.007, _dp - 0.005, WHITE, FRONT)
		"med":
			_display(Vector3(_w * 0.5, _h + 0.24, _dp * 0.35), 0.36, 0.26, "HP_RECORD", 0.12)
			soft(_w * 0.5 - 0.03, _w * 0.5 + 0.03, _h - 0.02, _h + 0.12, _dp * 0.25, _dp * 0.33, 0.01, BLACK)
			soft(_w * 0.5 - 0.17, _w * 0.5 + 0.17, _h - 0.02, _h, _dp * 0.55, _dp * 0.80, 0.006, BLACK)
			for q in 4:
				thing("medicine_vial")
				turned(0.08, _dp * 0.3 + q * 0.055, [Vector2(0.018, _h - 0.02), Vector2(0.022, _h + 0.03 + 0.03 * (q % 2)), Vector2(0, _h + 0.03 + 0.03 * (q % 2))], 7, WHITE)
				done()
		"iso":
			for q in 3:
				soft(0.05 + q * 0.19, 0.21 + q * 0.19, _h - 0.02, _h + 0.09, 0.08, 0.34, 0.006, _tone([Color(0.62, 0.80, 0.90), Color(0.94, 0.94, 0.92), Color(0.70, 0.86, 0.72)][q], K.CARDBOARD))
			_corner_of("HP_DANGER", _w * 0.5 - 0.09, _w * 0.5 + 0.09, 0.30, 0.48, _dp - 0.004, 0, 0)
		_:
			soft(0.06, 0.24, _h - 0.02, _h + 0.10, 0.06, 0.24, 0.006, _tone(Color(0.62, 0.80, 0.90), K.CARDBOARD))
			turned(_w * 0.6, _dp * 0.35, [Vector2(0.03, _h - 0.02), Vector2(0.03, _h + 0.12), Vector2(0.012, _h + 0.15), Vector2(0, _h + 0.17)], 8, Color(0.50, 0.26, 0.10, K.PLASTIC / 255.0))
			soft(_w * 0.72, _w * 0.92, _h - 0.02, _h + 0.03, _dp * 0.3, _dp * 0.6, 0.01, STEEL)
	detail(false)


func _hp_anesthesia() -> void:
	_casters(0.07, 0.06)
	soft(0, _w, 0.13, 0.20, 0, _dp, 0.02, GREY)
	soft(0.02, _w * 0.62, 0.18, 0.86, 0.02, _dp - 0.08, 0.02, PALE)
	_trays_of(0.04, _w * 0.60, 0.22, 0.62, _dp - 0.08, [1, 1, 1], [IVORY])
	soft(0, _w * 0.66, 0.84, 0.88, 0, _dp, 0.015, IVORY)
	soft(0.04, _w * 0.62, 0.88, 1.06, 0.02, 0.30, 0.02, PALE)
	_display(Vector3(_w * 0.33, _h - 0.17, 0.30), 0.42, 0.32, "HP_VITALS", 0.08)
	_display(Vector3(_w * 0.80, _h - 0.26, 0.28), 0.26, 0.22, "HP_PUMP", 0.08)
	# The gases: a purple, a yellow and a blue one.
	for q in 3:
		turned(0.12 + q * 0.13, 0.36, [Vector2(0.045, 0.89), Vector2(0.045, 0.99), Vector2(0.036, 1.0), Vector2(0.036, 1.05), Vector2(0.0, 1.05)], 10, _tone([Color(0.45, 0.22, 0.56), Color(0.92, 0.74, 0.16), Color(0.16, 0.38, 0.70)][q], K.PLASTIC))
	# Bellows in a glass, the canister, a black bag.
	turned(_w * 0.82, _dp * 0.4, [Vector2(0.10, 0.56), Vector2(0.10, 0.80), Vector2(0.06, 0.84), Vector2(0.0, 0.84)], 12, CLEAR)
	turned(_w * 0.82, _dp * 0.4, [Vector2(0.085, 0.30), Vector2(0.085, 0.54), Vector2(0.0, 0.55)], 12, WHITE)
	turned(_w * 0.74, _dp * 0.8, [Vector2(0.0, 0.50), Vector2(0.06, 0.56), Vector2(0.065, 0.68), Vector2(0.02, 0.80), Vector2(0.018, 0.88)], 10, _tone(Color(0.10, 0.14, 0.12), K.PEBBLED))
	for q in 3:
		rod(Vector3(_w * 0.60 + q * 0.12, 0.20, 0.05), Vector3(_w * 0.60 + q * 0.12, 0.86, 0.05), 0.05, [GREEN, BLUE, YELLOW][q], 8)
	detail(true)
	bar([Vector3(_w * 0.7, 0.86, _dp * 0.75), Vector3(_w * 0.95, 1.0, _dp * 0.95), Vector3(_w * 1.05, 0.90, _dp * 1.02), Vector3(_w * 0.9, 0.78, _dp * 1.0)], 0.016, Color(0.72, 0.84, 0.90, K.RIBBED / 255.0), 7)
	detail(false)


## An arm like a big C round a table.
func _hp_carm() -> void:
	soft(0.12, _w - 0.12, 0.14, 1.10, 0.02, 0.55, 0.05, PALE)
	soft(0.18, _w - 0.18, 0.60, 0.95, 0.545, 0.56, 0.006, _hue())
	for x: float in [0.10, _w - 0.10]:
		soft(x - 0.05, x + 0.05, 0.07, 0.15, 0.04, 1.15, 0.02, GREY)
		for z: float in [0.12, 1.08]:
			rod(Vector3(x - 0.02, 0.06, z), Vector3(x + 0.02, 0.06, z), 0.06, BLACK, 9)
	soft(_w * 0.5 - 0.09, _w * 0.5 + 0.09, 0.95, 1.10, 0.40, 0.85, 0.03, GREY)
	var c := Vector3(_w * 0.5, 1.10, _dp - 0.62)
	var pts := []
	for q in 15:
		var a := lerpf(0.55 * PI, 1.45 * PI, q / 14.0) + PI * 0.5
		pts.append(c + Vector3(0, -sin(a - PI * 0.5) * 0.70, cos(a - PI * 0.5) * 0.70))
	bar(pts, 0.055, WHITE, 8)
	turned(c.x, _dp - 0.36, [Vector2(0.17, 1.70), Vector2(0.19, 1.80), Vector2(0.19, _h - 0.02), Vector2(0.0, _h)], 14, PALE)
	turned(c.x, _dp - 0.36, [Vector2(0.10, 0.32), Vector2(0.13, 0.40), Vector2(0.13, 0.56), Vector2(0.06, 0.60), Vector2(0.0, 0.60)], 12, PALE)
	_display(Vector3(_w * 0.5, 1.30, 0.42), 0.50, 0.36, "HP_CHEST", 0.12)


func _hp_sono() -> void:
	var ecg: bool = _opt("ecg", false)
	_casters(0.08, 0.06)
	soft(0.04, _w - 0.04, 0.12, 0.60, 0.06, _dp * 0.72, 0.05, PALE)
	soft(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0.58, 0.84, _dp * 0.25, _dp * 0.5, 0.03, GREY)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0, 0.84, _dp * 0.28)), func():
		soft(0.0, _w, 0.0, 0.05, 0.0, _dp * 0.62, 0.02, PALE)
		detail(true)
		for q in 24:
			_key(0.10 + (q % 8) * (_w - 0.2) / 7.0, 0.05, 0.10 + (q / 8) * 0.045, GREY if q % 5 else _hue())
		_ball(Vector3(_w * 0.5, 0.05, 0.28), 0.024, BLUE)
		detail(false))
	_display(Vector3(_w * 0.5, _h - 0.17, _dp * 0.36), _w - 0.08, 0.34, "HP_ECG" if ecg else "HP_SONO", 0.1)
	soft(_w * 0.5 - 0.02, _w * 0.5 + 0.02, 0.86, _h - 0.25, _dp * 0.28, _dp * 0.33, 0.01, BLACK)
	detail(true)
	for q in (3 if not ecg else 1):
		var x := _w + 0.02
		var z := _dp * 0.40 + q * 0.09
		rod(Vector3(x, 0.84, z), Vector3(x, 0.98, z), 0.017, IVORY, 7)
		_cable(Vector3(x, 0.84, z), Vector3(x - 0.05, 0.40, _dp * 0.6), 0.25, 0.006)
	if ecg:
		print_top(_w * 0.2, _w * 0.8, _dp * 0.6, _dp * 0.95, 0.90, _pic("HP_ECG"))
	detail(false)


func _key(x: float, y: float, z: float, c: Color) -> void:
	box(x - 0.012, x + 0.012, y, y + 0.008, z - 0.014, z + 0.014, c, SIDES | TOP)


func _hp_endotower() -> void:
	_casters(0.06, 0.055)
	for x: float in [0.02, _w - 0.02]:
		box(x - 0.018, x + 0.018, 0.10, 1.12, 0.04, _dp - 0.12, PALE)
	for q in 4:
		var y := 0.14 + q * 0.26
		soft(0.02, _w - 0.02, y, y + 0.025, 0.02, _dp, 0.008, PALE)
		if q < 3:
			soft(0.07, _w - 0.07, y + 0.03, y + 0.18, 0.05, _dp - 0.08, 0.012, [BLACK, IVORY, GREY][q])
			detail(true)
			box(0.11, 0.24, y + 0.09, y + 0.15, _dp - 0.08, _dp - 0.077, Color(0.30, 0.80, 0.92, K.ENAMEL / 255.0), FRONT)
			_ball(Vector3(_w - 0.13, y + 0.10, _dp - 0.075), 0.02, BLUE)
			detail(false)
	soft(_w * 0.5 - 0.03, _w * 0.5 + 0.03, 0.94, _h - 0.3, 0.14, 0.20, 0.01, BLACK)
	_display(Vector3(_w * 0.5, _h - 0.19, 0.26), _w, 0.38, "HP_SONO", 0.05)
	detail(true)
	bar([Vector3(_w + 0.03, 1.25, 0.2), Vector3(_w + 0.05, 0.60, 0.22), Vector3(_w + 0.05, 0.38, 0.30), Vector3(_w + 0.04, 0.60, 0.38), Vector3(_w + 0.03, 1.15, 0.36)], 0.009, BLACK, 6)
	detail(false)


func _hp_dialyzer() -> void:
	_casters(0.06, 0.06)
	soft(0.02, _w - 0.02, 0.12, 0.28, 0.0, _dp, 0.03, GREY)
	soft(0.03, _w - 0.03, 0.26, 1.08, 0.04, _dp - 0.10, 0.03, IVORY)
	_display(Vector3(_w * 0.5, _h - 0.20, _dp * 0.6), _w - 0.10, 0.32, "HP_PUMP", 0.1, IVORY)
	for q in 2:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * (0.32 + 0.36 * q), 0.88, _dp - 0.10)), func():
			turned(0, 0, [Vector2(0.075, 0), Vector2(0.075, 0.03), Vector2(0.03, 0.035), Vector2(0, 0.035)], 14, GREY)
			_ball(Vector3(0, 0.04, 0), 0.022, ALARM if q == 0 else BLUE))
	# The filter, red in and blue out.
	rod(Vector3(_w + 0.05, 0.62, _dp * 0.5), Vector3(_w + 0.05, 0.92, _dp * 0.5), 0.028, Color(0.86, 0.72, 0.70, K.PLASTIC / 255.0), 9)
	for y: float in [0.60, 0.92]:
		rod(Vector3(_w + 0.05, y, _dp * 0.5), Vector3(_w + 0.05, y + 0.03, _dp * 0.5), 0.033, ALARM if y > 0.8 else BLUE, 9)
	detail(true)
	_cable(Vector3(_w + 0.05, 0.95, _dp * 0.5), Vector3(_w * 0.32, 0.92, _dp - 0.06), -0.14, 0.007, Color(0.55, 0.05, 0.07, K.PLASTIC / 255.0))
	_cable(Vector3(_w + 0.05, 0.60, _dp * 0.5), Vector3(_w * 0.68, 0.84, _dp - 0.06), 0.24, 0.007, Color(0.42, 0.05, 0.10, K.PLASTIC / 255.0))
	for q in 2:
		turned(0.15 + q * 0.2, _dp - 0.02, [Vector2(0.06, 0.28), Vector2(0.06, 0.48), Vector2(0.02, 0.52), Vector2(0.02, 0.55), Vector2(0, 0.55)], 9, WHITE if q else CLEAR)
	rod(Vector3(0.05, 1.05, 0.08), Vector3(0.05, 1.85, 0.08), 0.010, STEEL, 6)
	_drip(Vector3(0.05, 1.83, 0.09), 0)
	detail(false)


func _hp_mayo() -> void:
	soft(0.02, _w - 0.10, 0.03, 0.06, _dp * 0.5 - 0.14, _dp * 0.5 - 0.11, 0.01, STEEL)
	soft(0.02, _w - 0.10, 0.03, 0.06, _dp * 0.5 + 0.11, _dp * 0.5 + 0.14, 0.01, STEEL)
	box(0.02, 0.06, 0.03, 0.06, _dp * 0.5 - 0.14, _dp * 0.5 + 0.14, STEEL)
	rod(Vector3(0.04, 0.05, _dp * 0.5), Vector3(0.04, _h - 0.03, _dp * 0.5), 0.014, STEEL, 7)
	soft(0, _w, _h - 0.025, _h - 0.005, 0, _dp, 0.012, STEEL)
	print_top(0.03, _w - 0.03, 0.03, _dp - 0.03, _h, _pic("HP_TOOLS"))
	detail(true)
	_tools(4, _h)
	detail(false)


## Scissors and clamps you can see from the side as well.
func _tools(n: int, y: float) -> void:
	for q in n:
		var x := lerpf(0.10, _w - 0.10, (q + 0.5) / n)
		var z := _dp * 0.5 + rng.randf_range(-0.04, 0.04)
		thing("surgical_tool")
		rod(Vector3(x - 0.012, y + 0.008, z - 0.08), Vector3(x + 0.012, y + 0.008, z + 0.06), 0.004, St.CHROME, 4)
		rod(Vector3(x + 0.012, y + 0.010, z - 0.08), Vector3(x - 0.012, y + 0.010, z + 0.06), 0.004, St.CHROME, 4)
		done()


func _hp_backtable() -> void:
	_casters(0.06, 0.04)
	for p in _corners(0.06):
		rod(Vector3(p.x, 0.08, p.y), Vector3(p.x, _h - 0.02, p.y), 0.014, STEEL, 6)
	box(0.06, _w - 0.06, 0.24, 0.26, 0.06, _dp - 0.06, STEEL)
	var cloth := _tone(Color(0.16, 0.40, 0.58), K.CLOTH)
	box(-0.01, _w + 0.01, _h - 0.38, _h - 0.004, -0.004, _dp + 0.01, cloth, SIDES)
	box(-0.01, _w + 0.01, _h - 0.006, _h, -0.004, _dp + 0.01, cloth, TOP)
	print_top(0.05, _w * 0.5, 0.06, _dp - 0.06, _h + 0.002, _pic("HP_TOOLS"))
	soft(_w * 0.56, _w * 0.80, _h, _h + 0.06, 0.08, _dp - 0.24, 0.012, STEEL)
	turned(_w * 0.90, _dp * 0.3, [Vector2(0.05, _h), Vector2(0.09, _h + 0.06), Vector2(0.085, _h + 0.06), Vector2(0.0, _h + 0.02)], 12, STEEL)
	detail(true)
	turned(_w * 0.90, _dp * 0.68, [Vector2(0.03, _h), Vector2(0.05, _h + 0.09)], 9, STEEL)
	for q in 3:
		soft(_w * 0.58 + q * 0.09, _w * 0.58 + q * 0.09 + 0.07, _h, _h + 0.02, _dp - 0.20, _dp - 0.10, 0.006, WHITE)
	detail(false)


func _hp_bucket() -> void:
	var c := Vector2(_w * 0.5, _dp * 0.5)
	_star(c.x, c.y, _w * 0.45)
	turned(c.x, c.y, [Vector2(0.10, 0.09), Vector2(0.155, _h), Vector2(0.165, _h), Vector2(0.15, _h - 0.02), Vector2(0.10, 0.12), Vector2(0.0, 0.12)], 14, STEEL)
	soft(c.x - 0.10, c.x + 0.08, _h - 0.10, _h - 0.02, c.y - 0.08, c.y + 0.09, 0.03, WHITE)


func _hp_biobin() -> void:
	soft(0, _w, 0.0, _h - 0.05, 0, _dp, 0.03, ALARM)
	soft(-0.008, _w + 0.008, _h - 0.05, _h, -0.004, _dp + 0.008, 0.02, ALARM.darkened(0.12))
	_corner_of("HP_DANGER", _w * 0.5 - 0.13, _w * 0.5 + 0.13, _h * 0.35, _h * 0.35 + 0.26, _dp + 0.002, 0, 0)
	soft(_w * 0.5 - 0.09, _w * 0.5 + 0.09, 0.02, 0.05, _dp, _dp + 0.07, 0.01, BLACK)


func _hp_hamper() -> void:
	for p in _corners(0.03):
		rod(Vector3(p.x, 0.06, p.y), Vector3(p.x, _h - 0.02, p.y), 0.011, STEEL, 6)
		_ball(Vector3(p.x, 0.035, p.y), 0.035, BLACK)
	for y: float in [0.12, _h - 0.04]:
		bar([Vector3(0.03, y, 0.03), Vector3(_w - 0.03, y, 0.03), Vector3(_w - 0.03, y, _dp - 0.03), Vector3(0.03, y, _dp - 0.03), Vector3(0.03, y, 0.03)], 0.010, STEEL, 5)
	soft(0.05, _w - 0.05, 0.16, _h - 0.03, 0.05, _dp - 0.05, 0.07, _tone(St.pick(rng, [Color(0.30, 0.50, 0.72), Color(0.86, 0.88, 0.88), Color(0.86, 0.72, 0.30)]), K.CLOTH))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, _h - 0.01, 0.03)), func(): soft(0.01, _w - 0.01, 0, 0.02, 0, _dp - 0.03, 0.01, PALE))


func _hp_oxygen() -> void:
	var n := int(_w / 0.19)
	soft(0, _w, 0.0, 0.05, 0, _dp, 0.01, STEEL)
	for q in n:
		var x := _w * (q + 0.5) / n
		thing("oxygen_tank")
		turned(x, _dp * 0.5, [Vector2(0.078, 0.05), Vector2(0.08, _h - 0.28), Vector2(0.05, _h - 0.18), Vector2(0.024, _h - 0.14), Vector2(0.024, _h - 0.08), Vector2(0, _h - 0.08)], 12, GREEN if rng.randf() < 0.75 else STEEL)
		box(x - 0.05, x + 0.05, _h * 0.5, _h * 0.62, _dp * 0.5 + 0.075, _dp * 0.5 + 0.082, WHITE, FRONT | LEFT | RIGHT | TOP)
		detail(true)
		rod(Vector3(x - 0.04, _h - 0.06, _dp * 0.5), Vector3(x + 0.04, _h - 0.06, _dp * 0.5), 0.012, St.CHROME, 6)
		detail(false)
		done()
	for y: float in [0.45, 0.85]:
		rod(Vector3(0, y, _dp * 0.5 + 0.09), Vector3(_w, y, _dp * 0.5 + 0.09), 0.006, STEEL, 4)
	box(0, _w, 0.05, 0.95, 0, 0.02, STEEL)


func _hp_foodcart() -> void:
	_casters(0.08, 0.07)
	soft(0, _w, 0.15, _h, 0, _dp - 0.02, 0.03, STEEL)
	var open_ := rng.randf() < 0.5
	if not open_:
		soft(0.02, _w - 0.02, 0.18, _h - 0.03, _dp - 0.02, _dp, 0.01, STEEL)
		detail(true)
		rod(Vector3(_w - 0.08, 0.80, _dp + 0.03), Vector3(_w - 0.08, 1.10, _dp + 0.03), 0.012, DARK_STEEL, 6)
		detail(false)
		return
	box(0.03, _w - 0.03, 0.19, _h - 0.04, _dp - 0.022, _dp - 0.018, SCREEN, FRONT)
	for q in int((_h - 0.3) / 0.16):
		var y := 0.24 + q * 0.16
		for k in 2:
			var a := lerpf(0.05, _w - 0.05, k * 0.5) + 0.01
			soft(a, a + _w * 0.5 - 0.07, y, y + 0.014, _dp - 0.10, _dp, 0.005, _hue().lightened(0.2))
			if rng.randf() < 0.8:
				turned(a + _w * 0.22, _dp - 0.07, [Vector2(0.10, y + 0.014), Vector2(0.08, y + 0.07), Vector2(0, y + 0.08)], 10, GREY, 1.0, 0.6)


# ------------------------------------------------------------------ operating rooms and pictures

## Lamps on arms from the ceiling.
func _hp_orlight() -> void:
	var c := Vector3(_w * 0.5, _h, _dp * 0.5)
	turned(c.x, c.z, [Vector2(0.10, _h - 0.05), Vector2(0.12, _h)], 12, WHITE)
	rod(c, c + Vector3.DOWN * 0.18, 0.035, WHITE, 8)
	for s: float in [-1.0, 1.0]:
		var p := c + Vector3(s * _w * 0.27, -_h + 0.10 + (0.08 if s > 0.0 else 0.0), 0)
		bar([c + Vector3.DOWN * (0.12 + 0.05 * maxf(s, 0.0)), Vector3(p.x + s * 0.12, _h - 0.16, c.z - 0.10), p + Vector3.UP * 0.08], 0.024, WHITE, 7)
		inside(Transform3D(Basis(Vector3.BACK, s * 0.22), p), func():
			turned(0, 0, [Vector2(0.27, 0.0), Vector2(0.28, 0.03), Vector2(0.20, 0.09), Vector2(0.0, 0.10)], 18, WHITE)
			turned(0, 0, [Vector2(0.0, -0.002), Vector2(0.25, -0.001), Vector2(0.27, 0.0)], 18, GREY)
			for q in 7:
				var a := TAU * q / 6.0
				var r := 0.165 if q < 6 else 0.0
				turned(cos(a) * r, sin(a) * r, [Vector2(0.0, -0.012), Vector2(0.062, -0.010), Vector2(0.066, 0.0)], 10, LIT)
			rod(Vector3(0, -0.10, 0), Vector3(0, 0, 0), 0.016, GREEN, 7))


func _hp_screens() -> void:
	rod(Vector3(_w * 0.5, _h * 0.6, 0.06), Vector3(_w * 0.5, _h + 0.3, 0.06), 0.03, WHITE, 8)
	rod(Vector3(0.06, _h * 0.5, 0.06), Vector3(_w - 0.06, _h * 0.5, 0.06), 0.022, WHITE, 7)
	for q in 4:
		_display(Vector3(_w * (0.25 + 0.5 * (q % 2)), _h * (0.75 - 0.5 * (q / 2)), _dp * 0.7), _w * 0.49, _h * 0.48, ["HP_CHEST", "HP_VITALS", "HP_SCAN", "HP_SONO"][(q + int(_l.get("theme", 0))) % 4])


func _hp_lightbox() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.01, 0.012, PALE)
	var n := 2 if _w < 0.95 else 3
	for q in n:
		var a := lerpf(0.02, _w - 0.02, float(q) / n) + 0.004
		var b := lerpf(0.02, _w - 0.02, float(q + 1) / n) - 0.004
		var film := rng.randf()
		box(a, b, 0.05, _h - 0.03, _dp - 0.01, _dp - 0.006, LIT, FRONT)
		if film < 0.85:
			print_front(a + 0.02, b - 0.02, 0.08, _h - 0.04, _dp - 0.002, _pic("HP_CHEST" if film < 0.5 else "HP_HAND"))
	box(0.02, _w - 0.02, _h - 0.03, _h - 0.015, _dp - 0.01, _dp, STEEL)


func _hp_warmcab() -> void:
	_container("blankets", 0.65, AABB(Vector3.ZERO, Vector3(_w, _h * 0.62, _dp)))
	_container("warm fluids", 0.35, AABB(Vector3(0, _h * 0.62, 0), Vector3(_w, _h * 0.38, _dp)))
	box(0, _w, 0.10, _h, 0, _dp - 0.04, STEEL)
	box(0.03, _w - 0.03, 0, 0.10, 0.04, _dp - 0.08, BLACK, SIDES)
	for e: Array in [[0.13, _h * 0.61, "HP_LINEN"], [_h * 0.63, _h - 0.14, "HP_BLOOD"]]:
		for f: Array in [[0.01, 0.08, e[0], e[1]], [_w - 0.08, _w - 0.01, e[0], e[1]], [0.08, _w - 0.08, e[0], e[0] + 0.07], [0.08, _w - 0.08, e[1] - 0.07, e[1]]]:
			box(f[0], f[1], f[2], f[3], _dp - 0.04, _dp, STEEL)
		if e[2] == "HP_LINEN":
			print_front(0.08, _w - 0.08, float(e[0]) + 0.07, float(e[1]) - 0.07, _dp - 0.03, _pic(e[2]))
		else:
			box(0.08, _w - 0.08, float(e[0]) + 0.07, float(e[1]) - 0.07, _dp - 0.04, _dp - 0.03, SCREEN, FRONT)
			detail(true)
			for q in 4:
				soft(0.11 + q * (_w - 0.22) / 4.0, 0.09 + (q + 1) * (_w - 0.22) / 4.0, float(e[0]) + 0.07, float(e[0]) + 0.24, _dp - 0.034, _dp - 0.012, 0.01, CLEAR)
			detail(false)
		detail(true)
		rod(Vector3(_w - 0.045, float(e[0]) + 0.16, _dp + 0.03), Vector3(_w - 0.045, float(e[0]) + 0.40, _dp + 0.03), 0.010, DARK_STEEL, 6)
		detail(false)
	box(0.10, 0.30, _h - 0.11, _h - 0.04, _dp - 0.04, _dp - 0.035, Color(0.90, 0.30, 0.20, K.ENAMEL / 255.0), FRONT)


## A ring to go through, facing you: outer half width and height, hole, from z0 to z1, its middle at c.
func _gantry(c: Vector2, w: float, h: float, hole: float, z0: float, z1: float, col: Color, square: float) -> void:
	var n := 28
	for q in n:
		var p := []
		for k in 2:
			var a := TAU * (q + k) / n
			var d := Vector2(cos(a), sin(a))
			var r := pow(pow(absf(d.x), square) + pow(absf(d.y), square), -1.0 / square)
			var o := c + Vector2(d.x * r * w, d.y * r * h)
			o.y = maxf(o.y, 0.0)
			p.append([o, c + d * hole, d, c + d * (hole + 0.10)])
		var mid: Vector2 = ((p[0][2] as Vector2) + (p[1][2] as Vector2)).normalized()
		var v := func(e: Vector2, z: float) -> Vector3: return Vector3(e.x, e.y, z)
		# The outside, the face, the funnel, the bore.
		quad(v.call(p[0][0], z0), v.call(p[1][0], z0), v.call(p[1][0], z1), v.call(p[0][0], z1), Vector3(mid.x, mid.y, 0), col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 1), Vector2(0, 1))
		for s: float in [1.0, -1.0]:
			var z := z1 if s > 0.0 else z0
			quad(v.call(p[0][0], z), v.call(p[1][0], z), v.call(p[1][3], z), v.call(p[0][3], z), Vector3(0, 0, s), col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.4), Vector2(0, 0.4))
			quad(v.call(p[0][3], z), v.call(p[1][3], z), v.call(p[1][1], z - s * 0.12), v.call(p[0][1], z - s * 0.12), Vector3(-mid.x * 0.6, -mid.y * 0.6, s * 0.8).normalized(), col.darkened(0.06), Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))
		quad(v.call(p[0][1], z0 + 0.12), v.call(p[1][1], z0 + 0.12), v.call(p[1][1], z1 - 0.12), v.call(p[0][1], z1 - 0.12), Vector3(-mid.x, -mid.y, 0), col.darkened(0.12), Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 1), Vector2(0, 1))


## The couch of a scanner, from z0 into the ring to z1, x wide round the middle.
func _couch(y: float, z0: float, z1: float, foot0: float) -> void:
	var m := _w * 0.5
	soft(m - 0.24, m + 0.24, 0.0, 0.16, foot0, z1 - 0.10, 0.03, PALE)
	soft(m - 0.18, m + 0.18, 0.14, y - 0.10, foot0 + 0.10, z1 - 0.22, 0.04, WHITE)
	soft(m - 0.25, m + 0.25, y - 0.10, y - 0.03, z0, z1, 0.03, WHITE)
	soft(m - 0.21, m + 0.21, y - 0.04, y + 0.02, z0 + 0.03, z1 - 0.03, 0.025, _tone(Color(0.16, 0.20, 0.26), K.LEATHER))
	soft(m - 0.15, m + 0.15, y + 0.01, y + 0.08, z0 + 0.06, z0 + 0.34, 0.03, PILLOW)
	if rng.randf() < 0.6:
		soft(m - 0.22, m + 0.22, y - 0.02, y + 0.035, lerpf(z0, z1, 0.45), z1 - 0.05, 0.02, SHEET)


func _hp_ct() -> void:
	_gantry(Vector2(_w * 0.5, 0.96), _w * 0.5, _h - 0.96, 0.36, 0.30, 1.02, WHITE, 4.5)
	soft(0.10, _w - 0.10, 0.0, 0.10, 0.34, 0.98, 0.02, GREY)
	_couch(0.90, 0.55, _dp, 1.25)
	print_front(_w * 0.5 - 0.42, _w * 0.5 + 0.42, _h - 0.54, _h - 0.20 + 0.10, 1.022, _pic("HP_MAGNET"))
	detail(true)
	for q in 24:
		var a := TAU * q / 24.0
		_ball(Vector3(_w * 0.5 + cos(a) * 0.47, 0.96 + sin(a) * 0.47, 1.02), 0.012, Color(0.42, 0.78, 0.96, K.ENAMEL / 255.0))
	detail(false)
	for e: Array in [[0.0, _w, 0.0, _h, 0.30, 1.02], [_w * 0.5 - 0.27, _w * 0.5 + 0.27, 0.0, 0.92, 1.0, _dp]]:
		bump(e[0], e[1], e[2], minf(e[3], 2.2), e[4], e[5])


func _hp_mri() -> void:
	_gantry(Vector2(_w * 0.5, 1.02), _w * 0.5, _h - 1.02, 0.34, 0.05, 1.80, WHITE, 3.2)
	soft(0.16, _w - 0.16, 0.0, 0.12, 0.10, 1.74, 0.02, GREY)
	_couch(0.94, 1.0, _dp, 1.95)
	print_front(_w * 0.5 - 0.45, _w * 0.5 + 0.45, _h - 0.60, _h - 0.14, 1.803, _pic("HP_MAGNET"))
	# A light round the way in.
	var pts := []
	for q in 33:
		var a := TAU * q / 32.0
		pts.append(Vector3(_w * 0.5 + cos(a) * 0.445, 1.02 + sin(a) * 0.445, 1.80))
	bar(pts, 0.012, Color(0.45, 0.80, 0.98, K.ENAMEL / 255.0), 5)
	# The head coil.
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, 0.97, 2.05)), func():
		for q in 5:
			var a := lerpf(0.1, PI - 0.1, q / 4.0)
			rod(Vector3(cos(a) * 0.15, sin(a) * 0.20, 0), Vector3(cos(a) * 0.15, sin(a) * 0.20, 0.26), 0.012, PALE, 5))
	for e: Array in [[0.0, _w, 0.05, 1.80], [_w * 0.5 - 0.27, _w * 0.5 + 0.27, 1.78, _dp]]:
		bump(e[0], e[1], 0.0, _h if e[3] < 2.0 else 0.96, e[2], e[3])


## The arm turns round the couch: head above, detector below.
func _hp_linac() -> void:
	soft(0.05, _w - 0.05, 0.0, _h, 0.0, 0.75, 0.12, WHITE)
	soft(0.20, _w - 0.20, 0.30, _h - 0.25, 0.745, 0.755, 0.004, _hue().lightened(0.25))
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, 1.25, 0.75)), func(): turned(0, 0, [Vector2(0.62, 0.0), Vector2(0.62, 0.16), Vector2(0.50, 0.22), Vector2(0.0, 0.23)], 24, PALE))
	soft(_w * 0.5 - 0.30, _w * 0.5 + 0.30, 1.70, _h - 0.03, 0.85, 1.95, 0.10, WHITE)
	turned(_w * 0.5, 1.60, [Vector2(0.10, 1.50), Vector2(0.16, 1.53), Vector2(0.26, 1.66), Vector2(0.27, 1.74)], 16, GREY)
	turned(_w * 0.5, 1.60, [Vector2(0.0, 1.498), Vector2(0.10, 1.50)], 16, Color(0.95, 0.90, 0.55, K.ENAMEL / 255.0))
	soft(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.10, 0.22, 0.90, 1.95, 0.04, WHITE)
	for x: float in [_w * 0.5 - 0.55, _w * 0.5 + 0.55]:
		soft(x - 0.05, x + 0.05, 1.05, 1.45, 0.95, 1.65, 0.03, PALE)
	_couch(0.98, 1.25, _dp, 2.15)
	print_front(0.12, 0.55, 1.45, 1.88, 0.752, _pic("HP_RECORD"))
	bump(0, _w, 0, 2.2, 0, 0.98)
	bump(_w * 0.5 - 0.27, _w * 0.5 + 0.27, 0.0, 1.0, 1.25, _dp)


func _hp_xray() -> void:
	soft(0.20, 0.90, 0.0, 0.55, 0.35, _dp - 0.35, 0.05, PALE)
	soft(0.10, _w, 0.60, 0.68, 0.0, _dp, 0.02, WHITE)
	box(0.16, _w - 0.06, 0.681, 0.684, 0.10, _dp - 0.10, GREY, TOP)
	box(_w * 0.55, _w * 0.55 + 0.012, 0.684, 0.686, 0.10, _dp - 0.10, WHITE, TOP)
	# The tube on its column behind the table.
	box(0.0, 0.09, 0.0, _h, _dp * 0.5 - 0.09, _dp * 0.5 + 0.09, STEEL)
	soft(-0.01, 0.14, 1.55, 1.85, _dp * 0.5 - 0.13, _dp * 0.5 + 0.13, 0.03, PALE)
	rod(Vector3(0.10, 1.70, _dp * 0.5), Vector3(_w * 0.5, 1.70, _dp * 0.5), 0.045, STEEL, 8)
	rod(Vector3(_w * 0.5 + 0.02, 1.72, _dp * 0.5 - 0.24), Vector3(_w * 0.5 + 0.02, 1.72, _dp * 0.5 + 0.24), 0.10, WHITE, 12)
	soft(_w * 0.5 - 0.11, _w * 0.5 + 0.15, 1.44, 1.62, _dp * 0.5 - 0.13, _dp * 0.5 + 0.13, 0.02, GREY)
	flat(_w * 0.5 - 0.06, _w * 0.5 + 0.10, _dp * 0.5 - 0.07, _dp * 0.5 + 0.07, 1.438, LIT, false)
	detail(true)
	bar([Vector3(_w * 0.5 + 0.16, 1.60, _dp * 0.5 - 0.16), Vector3(_w * 0.5 + 0.26, 1.56, _dp * 0.5 - 0.16), Vector3(_w * 0.5 + 0.26, 1.56, _dp * 0.5 + 0.16), Vector3(_w * 0.5 + 0.16, 1.60, _dp * 0.5 + 0.16)], 0.014, BLACK, 6)
	_cable(Vector3(_w * 0.5, 1.80, _dp * 0.5 - 0.2), Vector3(0.05, _h - 0.05, _dp * 0.5), 0.25, 0.018, GREY)
	detail(false)
	soft(_w * 0.25, _w * 0.25 + 0.36, 0.684, 0.76, 0.08, 0.40, 0.03, PILLOW)


func _hp_bucky() -> void:
	soft(0.05, _w - 0.05, 0.0, 0.04, 0, _dp, 0.01, GREY)
	box(_w * 0.5 - 0.06, _w * 0.5 + 0.06, 0.0, _h, 0.02, 0.12, STEEL)
	soft(0.03, _w - 0.03, 1.08, 1.62, 0.12, _dp - 0.08, 0.02, WHITE)
	box(0.08, _w - 0.08, 1.13, 1.57, _dp - 0.08, _dp - 0.076, GREY, FRONT)
	soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 1.60, 1.66, 0.14, _dp - 0.06, 0.02, NAVY)
	for x: float in [0.0, _w]:
		bar([Vector3(x, 1.20, 0.16), Vector3(x + (0.05 if x > 0.1 else -0.05), 1.20, 0.24), Vector3(x + (0.05 if x > 0.1 else -0.05), 1.48, 0.24), Vector3(x, 1.48, 0.16)], 0.012, STEEL, 6)


func _hp_console() -> void:
	var c := Color(0.72, 0.58, 0.42, K.MAPLE / 255.0)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.01, IVORY)
	for x: float in [0.0, _w - 0.42]:
		box(x, x + 0.42, 0.04, _h - 0.03, 0.02, _dp - 0.10, c, ALL & ~TOP, true)
		_trays_of(x + 0.01, x + 0.41, 0.08, _h - 0.05, _dp - 0.10, [1, 1, 1.6], [c])
	var pics := ["HP_SCAN", "HP_RECORD", "HP_CHEST", "HP_SONO"]
	var n := 2 if _w < 1.6 else 3
	for q in n:
		var x := _w * (q + 0.5) / n
		_display(Vector3(x, _h + 0.27, 0.20), 0.50, 0.32, pics[(q + rng.randi() % 2) % 4], 0.03, BLACK, (_w * 0.5 - x) * 0.4)
		soft(x - 0.03, x + 0.03, _h, _h + 0.16, 0.12, 0.17, 0.01, BLACK)
		soft(x - 0.11, x + 0.11, _h, _h + 0.012, 0.06, 0.24, 0.005, BLACK)
	detail(true)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, _h, 0)), func():
		_keys(_w * 0.5, 0.46)
		_mug(0.14, 0.50))
	soft(_w * 0.5 + 0.28, _w * 0.5 + 0.50, _h, _h + 0.05, 0.36, 0.56, 0.015, PALE)
	_ball(Vector3(_w * 0.5 + 0.34, _h + 0.05, 0.42), 0.022, ALARM)
	_ball(Vector3(_w * 0.5 + 0.42, _h + 0.05, 0.42), 0.018, GREEN)
	detail(false)


func _hp_shield() -> void:
	for x: float in [0.10, _w - 0.10]:
		soft(x - 0.03, x + 0.03, 0.06, 0.10, 0, _dp, 0.012, STEEL)
		for z: float in [0.05, _dp - 0.05]:
			_ball(Vector3(x, 0.03, z), 0.032, BLACK)
	var z := _dp * 0.5
	soft(0, _w, 0.10, 0.98, z - 0.025, z + 0.025, 0.01, IVORY)
	for e: Array in [[0.0, 0.05, 0.98, _h], [_w - 0.05, _w, 0.98, _h], [0.0, _w, _h - 0.05, _h]]:
		box(e[0], e[1], e[2], e[3], z - 0.02, z + 0.02, STEEL)
	detail(true)
	for q in 3:
		var x := 0.12 + q * 0.09
		quad(Vector3(x, 1.10, z), Vector3(x + 0.02, 1.10, z), Vector3(x + 0.30, _h - 0.12, z), Vector3(x + 0.28, _h - 0.12, z), Vector3.BACK, CLEAR, Vector2.ZERO, Vector2(0.02, 0), Vector2(0.02, 1), Vector2(0, 1))
	detail(false)
	_corner_of("HP_DANGER", _w * 0.5 - 0.12, _w * 0.5 + 0.12, 0.55, 0.79, z + 0.027, 1, 0)


func _hp_aprons() -> void:
	for x: float in [0.04, _w - 0.04]:
		rod(Vector3(x, 0.05, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.016, STEEL, 7)
		soft(x - 0.025, x + 0.025, 0.04, 0.08, 0.02, _dp - 0.02, 0.01, STEEL)
	rod(Vector3(0.04, _h - 0.02, _dp * 0.5), Vector3(_w - 0.04, _h - 0.02, _dp * 0.5), 0.016, STEEL, 7)
	var n := int((_w - 0.2) / 0.10)
	for q in n:
		var x := lerpf(0.12, _w - 0.12, (q + 0.5) / n)
		var c := _tone(St.pick(rng, [Color(0.16, 0.26, 0.52), Color(0.14, 0.40, 0.42), Color(0.52, 0.16, 0.30), Color(0.30, 0.30, 0.34), Color(0.34, 0.24, 0.52)]), K.LEATHER)
		thing("lead_apron")
		soft(x - 0.032, x + 0.032, _h - 1.05 + rng.randf_range(0.0, 0.10), _h - 0.06, 0.02, _dp - 0.02, 0.028, c)
		rod(Vector3(x, _h - 0.06, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.006, St.CHROME, 4)
		done()


# ------------------------------------------------------------------ nurses, doctors, visitors

func _split_container() -> void:
	if _d.has("parts"):
		_container(_d.parts[0], 0.5, AABB(Vector3.ZERO, Vector3(_w * 0.5, _h, _dp)))
		_container(_d.parts[1], 0.5, AABB(Vector3(_w * 0.5, 0, 0), Vector3(_w * 0.5, _h, _dp)))


## A desk with a high front for the visitors: you stand before the front, they sit behind (z small).
func _hp_station() -> void:
	_split_container()
	var wood := Color(0.70, 0.55, 0.38, K.MAPLE / 255.0)
	box(0, _w, 0, _h - 0.04, _dp - 0.08, _dp - 0.02, wood, ALL & ~TOP)
	soft(0.0, _w, 0.30, 0.42, _dp - 0.022, _dp - 0.008, 0.004, _hue())
	soft(-0.02, _w + 0.02, _h - 0.04, _h, _dp - 0.30, _dp, 0.015, IVORY)
	soft(0, _w, 0.70, 0.74, 0.0, _dp - 0.08, 0.01, IVORY)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0, _h - 0.04, 0.02, _dp - 0.08, wood)
	for e: Array in [[0.05, 0.50], [_w - 0.50, _w - 0.05]]:
		box(e[0], e[1], 0.05, 0.70, 0.05, _dp - 0.12, wood, SIDES)
	print_front(_w * 0.5 - 0.14, _w * 0.5 + 0.14, 0.52, 0.80, _dp - 0.018, _pic("HP_STAR"))
	detail(true)
	for q in (2 if _w > 1.9 else 1):
		var x := _w * (0.28 + 0.44 * q) if _w > 1.9 else _w * 0.5
		_display(Vector3(x, 1.02, 0.36), 0.48, 0.30, "HP_VITALS" if q else "HP_RECORD", 0.03, BLACK, PI)
		soft(x - 0.03, x + 0.03, 0.74, 0.90, 0.38, 0.43, 0.01, BLACK)
	_pile(0.10, 0.34, _h, _dp - 0.26, _dp - 0.06, 0.04)
	soft(_w - 0.40, _w - 0.18, _h, _h + 0.10, _dp - 0.24, _dp - 0.10, 0.02, BLACK)       # the phone
	rod(Vector3(_w - 0.39, _h + 0.12, _dp - 0.17), Vector3(_w - 0.19, _h + 0.12, _dp - 0.17), 0.02, BLACK, 7)
	if rng.randf() < 0.5:
		_vase(Vector3(_w * 0.5, _h, _dp - 0.17), 0.8)
	detail(false)


func _hp_reception() -> void:
	_split_container()
	var stone: Color = _l.get("stone", Color(0.86, 0.84, 0.80, K.MARBLE / 255.0))
	var n := 7
	# A bowed front of wood under a stone top.
	for q in n:
		var a := lerpf(0.0, _w, float(q) / n)
		var b := lerpf(0.0, _w, float(q + 1) / n)
		var z0 := _dp - 0.16 + 0.14 * sin(PI * q / n)
		var z1 := _dp - 0.16 + 0.14 * sin(PI * (q + 1) / n)
		var nrm := Vector3(z0 - z1, 0, b - a).normalized()
		quad(Vector3(a, 0.0, z0), Vector3(b, 0.0, z1), Vector3(b, _h - 0.05, z1), Vector3(a, _h - 0.05, z0), nrm, Color(0.56, 0.38, 0.24, K.WALNUT / 255.0), Vector2(0, a), Vector2(0, b), Vector2(_h, b), Vector2(_h, a))
		quad(Vector3(a, 0.16, z0 + 0.004), Vector3(b, 0.16, z1 + 0.004), Vector3(b, 0.22, z1 + 0.004), Vector3(a, 0.22, z0 + 0.004), nrm, _hue(K.ENAMEL), Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
		box(a, b, _h - 0.05, _h, minf(z0, z1) - 0.30, maxf(z0, z1) + 0.03, stone)
	soft(0, _w, 0.71, 0.74, 0.0, _dp - 0.18, 0.01, IVORY)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0, _h - 0.05, 0.02, _dp - 0.17, Color(0.56, 0.38, 0.24, K.WALNUT / 255.0))
	print_front(_w * 0.5 - 0.17, _w * 0.5 + 0.17, 0.46, 0.80, _dp - 0.012, _pic("HP_H"))
	detail(true)
	_display(Vector3(_w * 0.32, 1.02, 0.34), 0.48, 0.30, "HP_RECORD", 0.03, BLACK, PI)
	_vase(Vector3(_w * 0.72, _h, _dp - 0.24), 1.3)
	soft(_w * 0.42, _w * 0.56, _h, _h + 0.13, _dp - 0.26, _dp - 0.16, 0.01, CLEAR)
	print_front(_w * 0.43, _w * 0.55, _h + 0.01, _h + 0.12, _dp - 0.158, _pic("HP_WASH"))
	detail(false)


func _hp_dispenser() -> void:
	_container("drawers", 0.5, AABB(Vector3.ZERO, Vector3(_w * 0.5, 1.2, _dp)))
	_container("tower", 0.5, AABB(Vector3(_w * 0.5, 0, 0), Vector3(_w * 0.5, _h, _dp)))
	var m := _w * 0.5
	box(0, m, 0.05, 1.12, 0, _dp - 0.03, PALE)
	soft(-0.005, m, 1.10, 1.14, 0, _dp, 0.01, IVORY)
	_trays_of(0.015, m - 0.01, 0.10, 1.08, _dp - 0.03, [1, 1, 1, 1, 1.4, 1.4, 1.8], [IVORY])
	_display(Vector3(m * 0.5, 1.40, _dp * 0.5), 0.40, 0.30, "HP_RECORD", 0.2, GREY)
	soft(m * 0.5 - 0.03, m * 0.5 + 0.03, 1.13, 1.30, _dp * 0.35, _dp * 0.42, 0.01, GREY)
	box(m, _w, 0.05, _h, 0, _dp - 0.03, PALE)
	print_front(m + 0.05, _w - 0.05, 0.16, _h - 0.14, _dp - 0.028, _pic("HP_PILLS"))
	for e: Array in [[m, m + 0.05, 0.05, _h], [_w - 0.05, _w, 0.05, _h], [m, _w, 0.05, 0.16], [m, _w, _h - 0.14, _h]]:
		box(e[0], e[1], e[2], e[3], _dp - 0.03, _dp, _hue(K.ENAMEL))
	detail(true)
	soft(m - 0.12, m - 0.04, 1.16, 1.24, _dp * 0.6, _dp * 0.78, 0.01, BLACK)            # a finger, please
	_ball(Vector3(m - 0.08, 1.24, _dp * 0.69), 0.016, GREEN)
	rod(Vector3(m + 0.025, 0.95, _dp + 0.03), Vector3(m + 0.025, 1.25, _dp + 0.03), 0.010, STEEL, 6)
	detail(false)


func _hp_chartrack() -> void:
	_casters(0.05, 0.045)
	box(0, _w, 0.10, 0.13, 0, _dp, STEEL)
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, 0.10, _h, 0, _dp, STEEL)
	for r in 3:
		var y := 0.13 + r * (_h - 0.16) / 3.0
		inside(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, y, 0.10)), func():
			box(0.02, _w - 0.02, 0.0, 0.015, 0, _dp - 0.12, STEEL)
			var x := 0.03
			while x < _w - 0.06:
				if rng.randf() < 0.85:
					soft(x, x + 0.032, 0.015, 0.015 + (_h - 0.16) / 3.0 - 0.06, 0.02, _dp - 0.14, 0.006, _tone(St.pick(rng, [Color(0.16, 0.30, 0.58), Color(0.62, 0.12, 0.14), Color(0.18, 0.44, 0.30), Color(0.86, 0.72, 0.20), Color(0.12, 0.12, 0.13)]), K.PLASTIC))
					detail(true)
					box(x + 0.006, x + 0.026, 0.06, 0.14, _dp - 0.14, _dp - 0.138, PAPER, FRONT)
					detail(false)
				x += 0.038)
	bar([Vector3(0, _h, 0.05), Vector3(0, _h + 0.05, 0.05), Vector3(_w, _h + 0.05, 0.05), Vector3(_w, _h, 0.05)], 0.011, STEEL, 6)


func _hp_tube() -> void:
	soft(0, _w, 0, _h * 0.72, 0, _dp - 0.03, 0.02, STEEL)
	box(0.08, _w - 0.08, 0.10, _h * 0.42, _dp - 0.03, _dp - 0.026, SCREEN, FRONT)
	rod(Vector3(_w * 0.5, _h * 0.7, _dp * 0.4), Vector3(_w * 0.5, _h + 0.9, _dp * 0.4), 0.075, Color(0.80, 0.84, 0.86, K.PLASTIC / 255.0), 12)
	rod(Vector3(_w * 0.5 - 0.05, 0.17, _dp - 0.05), Vector3(_w * 0.5 - 0.05, 0.42, _dp - 0.05), 0.055, CLEAR, 10)
	for y: float in [0.13, 0.42]:
		rod(Vector3(_w * 0.5 - 0.05, y, _dp - 0.05), Vector3(_w * 0.5 - 0.05, y + 0.04, _dp - 0.05), 0.062, ALARM, 10)
	detail(true)
	for q in 9:
		_key_front(_w * 0.5 - 0.06 + (q % 3) * 0.06, _h * 0.50 + (q / 3) * 0.055, _dp - 0.03)
	detail(false)
	soft(0.02, _w - 0.02, -0.02, 0.02, 0.02, _dp + 0.10, 0.012, STEEL)


func _key_front(x: float, y: float, z: float, c := IVORY) -> void:
	soft(x - 0.018, x + 0.018, y - 0.016, y + 0.016, z, z + 0.008, 0.004, c)


func _hp_aquarium() -> void:
	var c := Color(0.30, 0.20, 0.14, K.WALNUT / 255.0)
	var y := 0.72
	box(0, _w, 0, y, 0, _dp, c, ALL, true)
	detail(true)
	box(_w * 0.5 - 0.003, _w * 0.5 + 0.003, 0.08, y - 0.04, _dp, _dp + 0.002, BLACK, FRONT)
	for s: float in [-1.0, 1.0]:
		box(_w * 0.5 + s * 0.05 - 0.008, _w * 0.5 + s * 0.05 + 0.008, 0.34, 0.50, _dp, _dp + 0.02, STEEL)
	detail(false)
	# What is in there stands before a blue back; the glass is only its frame.
	box(0.015, _w - 0.015, y, _h - 0.10, 0.01, 0.03, Color(0.10, 0.36, 0.58, K.ENAMEL / 255.0), FRONT)
	flat(0.0, _w, 0.0, _dp, y + 0.05, Color(0.80, 0.70, 0.50, K.PEBBLED / 255.0))
	box(0.0, _w, y, y + 0.05, 0, _dp, Color(0.80, 0.70, 0.50, K.PEBBLED / 255.0), SIDES)
	soft(-0.01, _w + 0.01, _h - 0.12, _h, -0.004, _dp + 0.01, 0.015, c)
	flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h - 0.121, LIT, false)
	for p in _corners(0.008):
		box(p.x - 0.008, p.x + 0.008, y, _h - 0.12, p.y - 0.008, p.y + 0.008, CLEAR, SIDES)
	for q in 7:
		var f := Vector3(rng.randf_range(0.14, _w - 0.14), rng.randf_range(y + 0.14, _h - 0.20), rng.randf_range(0.10, _dp - 0.08))
		var fc := _tone(St.pick(rng, [Color(0.98, 0.50, 0.10), Color(0.98, 0.82, 0.16), Color(0.20, 0.42, 0.92), Color(0.90, 0.92, 0.94), Color(0.86, 0.20, 0.30)]), K.ENAMEL)
		var s := 1.0 if rng.randf() < 0.5 else -1.0
		inside(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.62, 0.30)), f), func(): _ball(Vector3.ZERO, 0.045, fc))
		quad(f + Vector3(s * 0.035, 0, 0), f + Vector3(s * 0.075, 0.03, 0), f + Vector3(s * 0.075, -0.03, 0), f + Vector3(s * 0.035, 0, 0), Vector3.BACK, fc, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
		_ball(f + Vector3(-s * 0.03, 0.006, 0.012), 0.005, BLACK)
	detail(true)
	for q in 9:
		var x := rng.randf_range(0.08, _w - 0.08)
		var z := rng.randf_range(0.08, _dp - 0.08)
		var h := rng.randf_range(0.14, 0.36)
		bar([Vector3(x, y + 0.05, z), Vector3(x + 0.03, y + 0.05 + h * 0.5, z), Vector3(x - 0.02, y + 0.05 + h, z)], 0.008, Color(0.16, 0.50, 0.24, K.PLASTIC / 255.0), 4)
	detail(false)
	turned(_w * 0.7, _dp * 0.5, [Vector2(0.09, y + 0.05), Vector2(0.08, y + 0.20), Vector2(0.09, y + 0.22), Vector2(0.0, y + 0.26)], 8, Color(0.60, 0.56, 0.52, K.PEBBLED / 255.0))


func _hp_scale() -> void:
	soft(0.04, _w - 0.04, 0.0, 0.07, 0.10, _dp, 0.012, GREY)
	box(0.08, _w - 0.08, 0.07, 0.074, 0.16, _dp - 0.04, BLACK, TOP)
	soft(_w * 0.5 - 0.04, _w * 0.5 + 0.04, 0.05, _h - 0.10, 0.04, 0.10, 0.012, WHITE)
	soft(0.02, _w - 0.02, _h - 0.12, _h - 0.04, 0.05, 0.09, 0.01, WHITE)
	detail(true)
	rod(Vector3(0.04, _h - 0.05, 0.10), Vector3(_w - 0.04, _h - 0.05, 0.10), 0.006, STEEL, 5)
	soft(_w * 0.35, _w * 0.35 + 0.04, _h - 0.09, _h - 0.02, 0.085, 0.115, 0.006, BLACK)
	rod(Vector3(_w * 0.5, _h - 0.1, 0.03), Vector3(_w * 0.5, _h + 0.40, 0.03), 0.007, STEEL, 5)
	rod(Vector3(_w * 0.5, _h + 0.38, 0.03), Vector3(_w * 0.5, _h + 0.38, 0.30), 0.007, STEEL, 5)
	detail(false)


func _hp_stool() -> void:
	_star(_w * 0.5, _dp * 0.5, _w * 0.45, St.CHROME)
	rod(Vector3(_w * 0.5, 0.09, _dp * 0.5), Vector3(_w * 0.5, _h - 0.05, _dp * 0.5), 0.022, St.CHROME, 8)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.15, _h - 0.08), Vector2(0.175, _h - 0.05), Vector2(0.17, _h - 0.01), Vector2(0.0, _h)], 16, _tone(Color(0.10, 0.11, 0.13), K.LEATHER))


func _hp_lamp() -> void:
	var c := Vector2(_w * 0.5, _dp * 0.4)
	_star(c.x, c.y, _w * 0.44, WHITE)
	rod(Vector3(c.x, 0.1, c.y), Vector3(c.x, _h - 0.35, c.y), 0.014, WHITE, 7)
	bar([Vector3(c.x, _h - 0.35, c.y), Vector3(c.x, _h - 0.08, c.y + 0.06), Vector3(c.x, _h, c.y + 0.22), Vector3(c.x, _h - 0.06, c.y + 0.34)], 0.011, GREY, 6)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(c.x, _h - 0.08, c.y + 0.36)), func():
		turned(0, 0, [Vector2(0.09, -0.08), Vector2(0.10, -0.04), Vector2(0.05, 0.03), Vector2(0, 0.04)], 14, WHITE)
		turned(0, 0, [Vector2(0, -0.075), Vector2(0.085, -0.075)], 14, LIT))


func _hp_eyechair() -> void:
	var c := Vector2(_w * 0.36, _dp * 0.5)
	turned(c.x, c.y, [Vector2(0.28, 0.0), Vector2(0.27, 0.05), Vector2(0.09, 0.08), Vector2(0.09, 0.36)], 16, GREY)
	var pad := _tone(Color(0.10, 0.12, 0.15), K.LEATHER)
	soft(c.x - 0.27, c.x + 0.27, 0.36, 0.50, c.y - 0.26, c.y + 0.30, 0.05, pad)
	soft(c.x - 0.25, c.x + 0.25, 0.48, 1.05, c.y - 0.34, c.y - 0.20, 0.05, pad)
	soft(c.x - 0.13, c.x + 0.13, 1.06, 1.24, c.y - 0.32, c.y - 0.22, 0.03, pad)
	for s: float in [-1.0, 1.0]:
		soft(c.x + s * 0.30 - 0.035, c.x + s * 0.30 + 0.035, 0.66, 0.71, c.y - 0.24, c.y + 0.22, 0.02, pad)
	soft(c.x - 0.18, c.x + 0.18, 0.12, 0.16, c.y + 0.28, c.y + 0.50, 0.015, STEEL)
	# The stand with the lenses on its arm.
	soft(_w - 0.30, _w, 0.0, 0.82, c.y - 0.30, c.y + 0.16, 0.03, IVORY)
	rod(Vector3(_w - 0.12, 0.80, c.y - 0.18), Vector3(_w - 0.12, _h, c.y - 0.18), 0.035, IVORY, 8)
	bar([Vector3(_w - 0.12, _h - 0.05, c.y - 0.18), Vector3(c.x + 0.10, _h - 0.05, c.y + 0.02), Vector3(c.x, _h - 0.05, c.y + 0.04), Vector3(c.x, 1.36, c.y + 0.04)], 0.018, IVORY, 7)
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x + s * 0.085, 1.27, c.y)), func():
			turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.09, 0.02), Vector2(0.09, 0.06), Vector2(0.03, 0.07), Vector2(0.028, 0.06), Vector2(0, 0.06)], 14, BLACK)
			for q in 3:
				_ball(Vector3(s * 0.06, 0.07, -0.05 + q * 0.05), 0.016, STEEL))
	_display(Vector3(_w - 0.15, 0.99, c.y + 0.02), 0.26, 0.20, "HP_RECORD", 0.4)


## A man of bones on a stand.
func _hp_skeleton() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	_star(m, z, _w * 0.44, BLACK)
	rod(Vector3(m, 0.1, z - 0.05), Vector3(m, _h - 0.02, z - 0.05), 0.010, STEEL, 6)
	var head := _h - 0.13
	turned(m, z, [Vector2(0.0, head - 0.05), Vector2(0.055, head - 0.03), Vector2(0.085, head + 0.04), Vector2(0.06, head + 0.11), Vector2(0.0, head + 0.13)], 12, BONE, 0.9, 1.1)
	soft(m - 0.042, m + 0.042, head - 0.11, head - 0.05, z, z + 0.085, 0.018, BONE)
	for s: float in [-1.0, 1.0]:
		_ball(Vector3(m + s * 0.033, head + 0.03, z + 0.078), 0.020, BLACK)
		var sh := Vector3(m + s * 0.17, _h - 0.34, z)
		rod(Vector3(m, _h - 0.30, z + 0.05), sh, 0.009, BONE, 5)
		for e: Array in [[sh, Vector3(m + s * 0.21, _h - 0.66, z), 0.014], [Vector3(m + s * 0.20, _h - 0.67, z), Vector3(m + s * 0.23, _h - 0.92, z + 0.03), 0.009], [Vector3(m + s * 0.22, _h - 0.67, z), Vector3(m + s * 0.25, _h - 0.92, z + 0.03), 0.008],
				[Vector3(m + s * 0.09, _h - 0.92, z), Vector3(m + s * 0.09, _h - 1.32, z + 0.02), 0.017], [Vector3(m + s * 0.09, _h - 1.34, z + 0.02), Vector3(m + s * 0.09, _h - 1.70, z), 0.013]]:
			rod(e[0], e[1], e[2], BONE, 6)
			_ball(e[0], float(e[2]) * 1.7, BONE)
			_ball(e[1], float(e[2]) * 1.6, BONE)
		soft(m + s * 0.09 - 0.03, m + s * 0.09 + 0.03, _h - 1.75, _h - 1.71, z - 0.04, z + 0.15, 0.012, BONE)
		inside(Transform3D(Basis(Vector3.BACK, s * 0.35), Vector3(m + s * 0.07, _h - 0.88, z)), func(): turned(0, 0, [Vector2(0.03, -0.05), Vector2(0.075, 0.03), Vector2(0.05, 0.05)], 9, BONE, 1.0, 0.6))
		detail(true)
		for q in 4:
			rod(Vector3(m + s * (0.235 + q * 0.011 - 0.016), _h - 0.94, z + 0.03), Vector3(m + s * (0.24 + q * 0.018 - 0.026), _h - 1.07, z + 0.05), 0.0045, BONE, 4)
		detail(false)
	for q in 13:
		soft(m - 0.017, m + 0.017, _h - 0.88 + q * 0.050, _h - 0.845 + q * 0.050, z - 0.035, z, 0.008, BONE)
	for q in 8:
		var y := _h - 0.36 - q * 0.042
		var r := 0.105 + 0.03 * sin(PI * (q + 1) / 9.0)
		var pts := []
		for k in 11:
			var a := lerpf(-0.40 * PI, 1.40 * PI, k / 10.0)
			pts.append(Vector3(m + cos(a) * r, y - 0.05 * sin(a) * 0.6, z + sin(a) * r * 0.72))
		bar(pts, 0.006, BONE, 4)
	soft(m - 0.014, m + 0.014, _h - 0.56, _h - 0.34, z + 0.085, z + 0.10, 0.006, BONE)


func _hp_aed() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.02, 0.015, WHITE)
	box(0.03, _w - 0.03, 0.03, _h - 0.10, _dp - 0.02, _dp - 0.016, SCREEN, FRONT)
	soft(0.08, _w - 0.08, 0.05, 0.23, _dp - 0.017, _dp - 0.004, 0.006, ALARM)
	box(0, _w, _h - 0.09, _h, _dp - 0.02, _dp - 0.01, ALARM)
	heart(Vector3(_w * 0.5, 0.15, _dp - 0.004), 0.045, 0.006, WHITE)


func _hp_drawchair() -> void:
	var c: Color = _hue(K.LEATHER).darkened(0.1)
	soft(0.16, _w - 0.16, 0.12, 0.40, 0.14, 0.62, 0.03, IVORY)
	soft(0.13, _w - 0.13, 0.40, 0.50, 0.14, 0.68, 0.04, c)
	soft(0.13, _w - 0.13, 0.48, _h, 0.04, 0.16, 0.04, c)
	for x: float in [0.02, _w - 0.14]:
		soft(x, x + 0.12, 0.72, 0.77, 0.12, 0.70, 0.02, c)
		rod(Vector3(x + 0.06, 0.12, 0.30), Vector3(x + 0.06, 0.73, 0.30), 0.016, STEEL, 7)
	inside(Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0, 0)), func(): soft(0.04, _w * 0.72, 0.80, 0.86, 0.58, _dp, 0.03, c))
	box(0.12, _w - 0.12, 0.0, 0.12, 0.12, 0.60, STEEL, SIDES)


func _hp_hyper() -> void:
	var r := _w * 0.42
	var y := _h - r - 0.06
	soft(0.12, _w - 0.12, 0.10, y - r + 0.16, 0.10, _dp - 0.10, 0.03, PALE)
	_casters(0.18, 0.06)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, y, 0.0)), func():
		turned(0, 0, [Vector2(0.0, 0.0), Vector2(r * 0.8, 0.02), Vector2(r + 0.03, 0.06), Vector2(r + 0.03, 0.26), Vector2(r, 0.26)], 24, BLUE)
		for q in 8:
			var a := TAU * (q + 0.5) / 8.0
			rod(Vector3(cos(a) * r, 0.26, sin(a) * r), Vector3(cos(a) * r, _dp - 0.26, sin(a) * r), 0.010, STEEL, 5)
		turned(0, 0, [Vector2(r, _dp - 0.28), Vector2(r + 0.03, _dp - 0.28), Vector2(r + 0.03, _dp - 0.06), Vector2(r * 0.8, _dp - 0.02), Vector2(0.0, _dp)], 24, BLUE)
		for z: float in [_dp * 0.36, _dp * 0.64]:
			turned(0, 0, [Vector2(r + 0.004, z), Vector2(r + 0.012, z + 0.02), Vector2(r + 0.004, z + 0.04)], 24, STEEL))
	soft(_w * 0.5 - 0.27, _w * 0.5 + 0.27, y - 0.26, y - 0.14, 0.28, _dp - 0.28, 0.04, SHEET)
	soft(_w * 0.5 - 0.20, _w * 0.5 + 0.20, y - 0.15, y - 0.04, 0.34, 0.66, 0.04, PILLOW)
	# What the glass shows of the light.
	detail(true)
	for a: float in [0.9, 1.15, 2.2]:
		var p := Vector2(cos(a), sin(a)) * (r + 0.002)
		var o := Vector2(cos(a + 0.05), sin(a + 0.05)) * (r + 0.002)
		quad(Vector3(_w * 0.5 + p.x, y + p.y, 0.30), Vector3(_w * 0.5 + p.x, y + p.y, _dp - 0.30), Vector3(_w * 0.5 + o.x, y + o.y, _dp - 0.30), Vector3(_w * 0.5 + o.x, y + o.y, 0.30), Vector3(p.x, p.y, 0).normalized(), CLEAR, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.1), Vector2(0, 0.1))
	detail(false)
	print_front(_w * 0.5 - 0.13, _w * 0.5 + 0.13, y - 0.13, y + 0.13, _dp + 0.002, _pic("HP_STAR"))


func _hp_whirlpool() -> void:
	soft(0, _w, 0.05, _h - 0.05, 0, _dp, 0.10, WHITE)
	soft(0.0, _w, _h - 0.09, _h - 0.03, 0.0, _dp, 0.03, IVORY)
	soft(0.09, _w - 0.09, _h - 0.05, _h - 0.022, 0.10, _dp - 0.12, 0.02, WATER)
	soft(_w - 0.004, _w + 0.01, 0.20, _h - 0.14, _dp * 0.35, _dp * 0.72, 0.004, _hue())
	bar([Vector3(0.10, _h - 0.04, 0.08), Vector3(0.10, _h + 0.20, 0.08), Vector3(0.10, _h + 0.22, 0.22), Vector3(0.10, _h + 0.12, 0.26)], 0.016, St.CHROME, 7)
	detail(true)
	for q in 14:
		_ball(Vector3(rng.randf_range(0.18, _w - 0.18), _h - 0.02, rng.randf_range(0.2, _dp - 0.2)), rng.randf_range(0.012, 0.03), Color(0.86, 0.94, 0.96, K.ENAMEL / 255.0))
	detail(false)
	bar([Vector3(_w - 0.05, _h - 0.05, _dp * 0.3), Vector3(_w - 0.05, _h + 0.16, _dp * 0.32), Vector3(_w - 0.05, _h + 0.16, _dp * 0.6), Vector3(_w - 0.05, _h - 0.05, _dp * 0.62)], 0.014, St.CHROME, 7)


# ------------------------------------------------------------------ babies

## Somebody new, asleep in a blanket. Head at p, feet along +z.
func _baby(p: Vector3) -> void:
	var c: Color = _tone(St.pick(rng, [Color(0.94, 0.72, 0.78), Color(0.62, 0.78, 0.92), Color(0.96, 0.92, 0.70), Color(0.94, 0.94, 0.94)]), K.KNIT)
	_ball(p + Vector3(0, 0.05, 0), 0.052, _tone(St.pick(rng, [Color(0.90, 0.68, 0.56), Color(0.56, 0.38, 0.27), Color(0.76, 0.56, 0.42)]), K.PLASTIC))
	turned(p.x, p.z - 0.012, [Vector2(0.055, p.y + 0.062), Vector2(0.045, p.y + 0.10), Vector2(0, p.y + 0.112)], 9, c)
	soft(p.x - 0.075, p.x + 0.075, p.y, p.y + 0.11, p.z + 0.03, p.z + 0.36, 0.05, c)


func _clear_tub(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	for e: Array in [[x0, x1, z0, z0], [x0, x1, z1, z1], [x0, x0, z0, z1], [x1, x1, z0, z1]]:
		rod(Vector3(e[0], y1, e[2]), Vector3(e[1], y1, e[3]), 0.007, CLEAR, 5)
		rod(Vector3(e[0], y0, e[2]), Vector3(e[1], y0, e[3]), 0.007, CLEAR, 5)
	for x: float in [x0, x1]:
		for z: float in [z0, z1]:
			rod(Vector3(x, y0, z), Vector3(x, y1, z), 0.007, CLEAR, 5)


func _hp_bassinet() -> void:
	_casters(0.05, 0.045)
	var wood := Color(0.72, 0.58, 0.42, K.MAPLE / 255.0)
	box(0.03, _w - 0.03, 0.12, 0.72, 0.04, _dp - 0.08, wood, ALL, true)
	_trays_of(0.035, _w - 0.035, 0.14, 0.70, _dp - 0.08, [1, 1, 1.6], [wood])
	soft(0.02, _w - 0.02, 0.74, 0.79, 0.04, _dp - 0.04, 0.02, SHEET)
	_clear_tub(0.01, _w - 0.01, 0.74, _h, 0.02, _dp - 0.02)
	if rng.randf() < 0.8:
		_baby(Vector3(_w * 0.5, 0.79, 0.20))
	detail(true)
	box(_w * 0.5 - 0.07, _w * 0.5 + 0.07, 0.86, 0.97, _dp - 0.018, _dp - 0.014, _tone(Color(0.90, 0.60, 0.70) if rng.randf() < 0.5 else Color(0.50, 0.70, 0.90), K.PAINT))
	detail(false)


func _hp_incubator() -> void:
	_casters(0.08, 0.06)
	soft(0.06, _w - 0.06, 0.14, 0.22, 0.06, _dp - 0.06, 0.02, GREY)
	soft(_w * 0.5 - 0.16, _w * 0.5 + 0.16, 0.20, 0.74, _dp * 0.30, _dp * 0.70, 0.03, PALE)
	_trays_of(_w * 0.5 - 0.15, _w * 0.5 + 0.15, 0.30, 0.66, _dp * 0.70, [1, 1], [IVORY])
	soft(0, _w, 0.74, 0.92, 0.0, _dp, 0.03, IVORY)
	soft(0.08, _w - 0.08, 0.92, 0.97, 0.12, _dp - 0.12, 0.02, _tone(Color(0.90, 0.84, 0.92), K.CLOTH))
	# The dome: slanted glass on a frame, with round doors for hands.
	var top := _h - 0.02
	for x: float in [0.03, _w - 0.03]:
		var i := 0.16 if x < 0.2 else _w - 0.16
		bar([Vector3(x, 0.92, 0.05), Vector3(i, top, 0.14), Vector3(i, top, _dp - 0.14), Vector3(x, 0.92, _dp - 0.05)], 0.010, CLEAR, 6)
		for z: float in [_dp * 0.32, _dp * 0.68]:
			var c := Vector3(lerpf(x, i, 0.42), lerpf(0.92, top, 0.42), z)
			var pts := []
			for q in 13:
				var a := TAU * q / 12.0
				pts.append(c + Vector3((i - x) * 0.18 * sin(a), 0.085 * sin(a), 0.085 * cos(a)))
			bar(pts, 0.011, BLUE, 5)
	for z: float in [0.14, _dp - 0.14]:
		rod(Vector3(0.16, top, z), Vector3(_w - 0.16, top, z), 0.010, CLEAR, 6)
	if rng.randf() < 0.75:
		_baby(Vector3(_w * 0.5, 0.97, 0.32))
	detail(true)
	_cable(Vector3(_w * 0.5, 1.0, 0.34), Vector3(_w + 0.05, 0.86, 0.3), -0.10, 0.004, GREY)
	detail(false)
	_display(Vector3(_w * 0.5, 0.83, _dp + 0.004), 0.30, 0.13, "HP_PUMP")
	rod(Vector3(_w - 0.05, 0.9, 0.03), Vector3(_w - 0.05, 1.75, 0.03), 0.011, STEEL, 6)
	_display(Vector3(_w - 0.10, 1.62, 0.09), 0.28, 0.22, "HP_VITALS")


func _hp_babywarmer() -> void:
	_casters(0.08, 0.06)
	soft(0.05, _w - 0.05, 0.14, 0.22, 0.05, _dp - 0.08, 0.02, GREY)
	soft(0.12, _w - 0.12, 0.22, 0.84, 0.10, _dp * 0.62, 0.02, IVORY)
	_trays_of(0.13, _w - 0.13, 0.30, 0.80, _dp * 0.62, [1, 1, 1], [PALE])
	soft(0.02, _w - 0.02, 0.86, 0.93, 0.16, _dp, 0.02, IVORY)
	soft(0.06, _w - 0.06, 0.93, 0.97, 0.20, _dp - 0.04, 0.02, _tone(Color(0.96, 0.80, 0.84), K.CLOTH))
	_clear_tub(0.03, _w - 0.03, 0.93, 1.08, 0.17, _dp - 0.01)
	# The heater looks down on them.
	soft(_w * 0.5 - 0.12, _w * 0.5 + 0.12, 0.20, _h, 0.02, 0.14, 0.03, PALE)
	soft(_w * 0.5 - 0.26, _w * 0.5 + 0.26, _h - 0.14, _h, 0.06, 0.62, 0.05, WHITE)
	flat(_w * 0.5 - 0.20, _w * 0.5 + 0.20, 0.24, 0.56, _h - 0.142, Color(1.0, 0.52, 0.22, K.ENAMEL / 255.0), false)
	_display(Vector3(_w * 0.5, 1.42, 0.16), 0.32, 0.26, "HP_VITALS", 0.05)
	if rng.randf() < 0.5:
		_baby(Vector3(_w * 0.5, 0.97, 0.36))


func _hp_toybox() -> void:
	box(0, _w, 0, _h, 0, _dp, TOYS_WOOD, ALL & ~TOP, true)
	for q in 3:
		soft(_w * (0.08 + 0.30 * q), _w * (0.08 + 0.30 * q) + _w * 0.24, _h * 0.25, _h * 0.72, _dp, _dp + 0.008, 0.004, _tone(TOYS[q], K.ENAMEL))
	soft(-0.008, _w + 0.008, _h - 0.03, _h, 0, _dp + 0.01, 0.01, _tone(TOYS[3], K.ENAMEL))
	_bear(Vector3(_w * 0.25, _h, _dp * 0.45), 0.30)
	for q in 3:
		box(_w * 0.55 + q * 0.07, _w * 0.55 + q * 0.07 + 0.06, _h, _h + 0.06, _dp * 0.4, _dp * 0.4 + 0.06, _tone(TOYS[q + 1], K.PLASTIC))
	box(_w * 0.585, _w * 0.645, _h + 0.06, _h + 0.12, _dp * 0.4, _dp * 0.4 + 0.06, _tone(TOYS[0], K.PLASTIC))
	_ball(Vector3(_w * 0.86, _h + 0.07, _dp * 0.5), 0.07, _tone(TOYS[5], K.PLASTIC))


func _hp_playtable() -> void:
	for p in _corners(0.07):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h - 0.03, p.y), 0.028, _tone(TOYS[int(p.x * 9.0) % 6], K.ENAMEL), 8)
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.02, TOYS_WOOD)
	for q in 4:
		var c := _tone(TOYS[q], K.ENAMEL)
		var pts := []
		for k in 13:
			var t := k / 12.0
			pts.append(Vector3(lerpf(0.10, _w - 0.10, t), _h + (0.16 + 0.06 * q) * sin(t * PI) + 0.05 * sin(t * PI * (3 + q)), _dp * (0.2 + 0.2 * q) + 0.08 * sin(t * TAU)))
		bar(pts, 0.006, c, 5)
		for k in 4:
			var at_: Vector3 = pts[2 + k]
			_ball(at_, 0.024, _tone(TOYS[(q + k) % 6], K.ENAMEL))
	bump(0, _w, 0, _h, 0, _dp)


# ------------------------------------------------------------------ laboratory, pharmacy, stores

func _hp_labbench() -> void:
	var scopes: bool = _opt("scopes", false)
	if _d.has("parts"):
		_container("cabinets", 0.7, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
		_container("reagent shelf", 0.3, AABB(Vector3(0, 1.3, 0), Vector3(_w, 0.55, 0.32)))
	_cabinet(0, _w, _h - 0.03, _dp - 0.02, PALE, maxi(2, roundi(_w / 0.5)))
	soft(-0.005, _w + 0.005, _h - 0.03, _h, 0, _dp, 0.008, _tone(Color(0.12, 0.12, 0.13), K.GRANITE))
	if scopes:
		for q in 2:
			_microscope(Vector3(_w * (0.27 + 0.46 * q), _h, _dp * 0.42))
		detail(true)
		_tubes(Vector3(_w * 0.5, _h, 0.16))
		detail(false)
		return
	for x: float in [0.03, _w - 0.03]:
		box(x - 0.02, x + 0.02, _h, 1.85, 0.03, 0.09, STEEL)
	for y: float in [1.32, 1.60]:
		box(0, _w, y, y + 0.02, 0, 0.30, STEEL)
	print_front(0.03, _w * 0.5, 1.34, 1.60, 0.27, _pic("HP_BOTTLES"))
	print_front(_w * 0.5, _w - 0.03, 1.62, 1.88, 0.27, _pic("HP_BOTTLES"))
	detail(true)
	for q in int(_w * 5.0):
		var x := 0.10 + q * 0.19
		if x > _w - 0.10:
			break
		var y := 1.62 if x < _w * 0.5 else 1.34
		var c := _tone(St.pick(rng, [Color(0.44, 0.24, 0.10), Color(0.80, 0.86, 0.90), Color(0.30, 0.50, 0.76)]), K.PLASTIC)
		thing("reagent_bottle")
		turned(x, 0.16, [Vector2(0.04, y), Vector2(0.04, y + 0.12), Vector2(0.016, y + 0.16), Vector2(0.018, y + 0.19), Vector2(0, y + 0.19)], 8, c)
		done()
	_tubes(Vector3(_w * 0.25, _h, _dp * 0.45))
	_tubes(Vector3(_w * 0.42, _h, _dp * 0.40))
	# A centrifuge.
	soft(_w * 0.62, _w * 0.62 + 0.36, _h, _h + 0.22, 0.14, 0.54, 0.04, IVORY)
	turned(_w * 0.62 + 0.18, 0.32, [Vector2(0.16, _h + 0.22), Vector2(0.14, _h + 0.26), Vector2(0, _h + 0.27)], 14, CLEAR)
	box(_w * 0.62 + 0.05, _w * 0.62 + 0.20, _h + 0.06, _h + 0.14, 0.54, 0.543, Color(0.90, 0.24, 0.18, K.ENAMEL / 255.0), FRONT)
	detail(false)


func _microscope(p: Vector3) -> void:
	thing("microscope")
	soft(p.x - 0.09, p.x + 0.09, p.y, p.y + 0.05, p.z - 0.12, p.z + 0.12, 0.02, IVORY)
	soft(p.x - 0.035, p.x + 0.035, p.y + 0.04, p.y + 0.30, p.z - 0.11, p.z - 0.05, 0.02, IVORY)
	soft(p.x - 0.07, p.x + 0.07, p.y + 0.14, p.y + 0.16, p.z - 0.05, p.z + 0.09, 0.005, BLACK)
	soft(p.x - 0.045, p.x + 0.045, p.y + 0.27, p.y + 0.34, p.z - 0.10, p.z + 0.06, 0.02, IVORY)
	turned(p.x, p.z + 0.02, [Vector2(0.018, p.y + 0.17), Vector2(0.022, p.y + 0.21), Vector2(0.034, p.y + 0.24), Vector2(0.034, p.y + 0.27)], 9, STEEL)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(p.x + s * 0.030, p.y + 0.32, p.z + 0.02), Vector3(p.x + s * 0.032, p.y + 0.40, p.z + 0.12), 0.016, BLACK, 8)
		rod(Vector3(p.x + s * 0.04, p.y + 0.10, p.z - 0.08), Vector3(p.x + s * 0.06, p.y + 0.10, p.z - 0.08), 0.022, BLACK, 9)
	done()


## A rack of tubes with blood in them.
func _tubes(p: Vector3) -> void:
	thing("blood_samples")
	soft(p.x - 0.11, p.x + 0.11, p.y, p.y + 0.05, p.z - 0.04, p.z + 0.04, 0.006, BLUE)
	for q in 10:
		var x := p.x - 0.09 + (q % 5) * 0.045
		var z := p.z - 0.02 + (q / 5) * 0.04
		rod(Vector3(x, p.y + 0.03, z), Vector3(x, p.y + 0.09, z), 0.008, _tone(St.pick(rng, [Color(0.52, 0.04, 0.06), Color(0.60, 0.08, 0.08), Color(0.88, 0.76, 0.36)]), K.PLASTIC), 5)
		rod(Vector3(x, p.y + 0.09, z), Vector3(x, p.y + 0.11, z), 0.010, _tone(TOYS[(q * 5 + 4) % 6], K.PLASTIC), 5)
	done()


func _hp_analyzer() -> void:
	soft(0, _w, 0.06, 0.86, 0, _dp, 0.03, IVORY)
	soft(0, _w, 0.84, _h, 0, _dp * 0.62, 0.03, WHITE)
	box(0.03, _w - 0.03, 0, 0.06, 0.05, _dp - 0.06, BLACK, SIDES)
	soft(0.02, _w - 0.02, 0.60, 0.72, _dp - 0.004, _dp + 0.004, 0.004, _hue())
	print_front(_w * 0.06, _w * 0.62, 0.92, _h - 0.06, _dp * 0.62 + 0.002, _pic("HP_BOTTLES"))
	_display(Vector3(_w * 0.82, _h - 0.02, _dp * 0.66), 0.34, 0.26, "HP_RECORD", 0.15)
	for x: float in [_w * 0.06, _w * 0.62]:
		box(x - 0.01, x + 0.01, 0.90, _h - 0.05, _dp * 0.62, _dp * 0.62 + 0.012, STEEL)
	detail(true)
	for q in 3:
		_tubes(Vector3(_w * 0.2 + q * 0.26, 0.86, _dp * 0.80))
	detail(false)


func _hp_biohood() -> void:
	for x: float in [0.04, _w - 0.04]:
		box(x - 0.03, x + 0.03, 0, 0.74, 0.06, _dp - 0.10, STEEL)
	soft(0, _w, 0.74, 0.84, 0, _dp, 0.02, IVORY)
	soft(0, _w, 1.48, _h, 0, _dp - 0.06, 0.03, IVORY)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.84, 1.48, 0, _dp - 0.10, IVORY)
	box(0.05, _w - 0.05, 0.84, 1.48, 0.0, 0.03, STEEL, FRONT)
	flat(0.05, _w - 0.05, 0.03, _dp - 0.10, 0.842, STEEL)
	flat(0.10, _w - 0.10, 0.10, 0.30, 1.478, LIT, false)
	soft(_w * 0.30, _w * 0.70, 1.60, 1.78, _dp - 0.065, _dp - 0.055, 0.004, _hue())
	box(_w * 0.74, _w * 0.90, 1.62, 1.72, _dp - 0.06, _dp - 0.055, Color(0.30, 0.86, 0.56, K.ENAMEL / 255.0), FRONT)
	rod(Vector3(0.05, 1.10, _dp - 0.10), Vector3(_w - 0.05, 1.10, _dp - 0.10), 0.012, STEEL, 6)
	detail(true)
	_tubes(Vector3(_w * 0.35, 0.844, 0.30))
	turned(_w * 0.6, 0.30, [Vector2(0.05, 0.844), Vector2(0.05, 0.86), Vector2(0, 0.86)], 12, CLEAR)
	turned(_w * 0.74, 0.32, [Vector2(0.06, 0.844), Vector2(0.03, 0.94), Vector2(0.018, 0.98), Vector2(0.022, 1.0)], 10, Color(0.90, 0.50, 0.60, K.PLASTIC / 255.0))
	detail(false)
	bump(0, _w, 0, 0.84, 0, _dp)


func _hp_glassfridge() -> void:
	var kind := "hp_blood" if _d.which[0] == "HP_BLOOD" else "hp_drugs"
	box(0, _w, 0.12, _h, 0, _dp - 0.05, WHITE)
	box(0.03, _w - 0.03, 0, 0.12, 0.05, _dp - 0.10, BLACK, SIDES)
	for e: Array in [[0.0, 0.07, 0.14, _h - 0.16], [_w - 0.07, _w, 0.14, _h - 0.16], [0.07, _w - 0.07, 0.14, 0.22], [0.07, _w - 0.07, _h - 0.24, _h - 0.16]]:
		box(e[0], e[1], e[2], e[3], _dp - 0.05, _dp, PALE)
	var m := (_h - 0.02) * 0.5
	for e: Array in [[0.22, m], [m, _h - 0.24]]:
		printed(kind, 9, 0.07, _w - 0.07, e[0], e[1], _dp - 0.03, _pic(_d.which[0]))
	soft(0, _w, _h - 0.15, _h, _dp - 0.05, _dp - 0.02, 0.01, _hue(K.ENAMEL) if _d.which[0] != "HP_BLOOD" else ALARM)
	detail(true)
	box(_w * 0.5 - 0.09, _w * 0.5 + 0.09, _h - 0.11, _h - 0.04, _dp - 0.02, _dp - 0.017, BLACK, FRONT)
	box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h - 0.095, _h - 0.055, _dp - 0.017, _dp - 0.015, Color(0.98, 0.36, 0.20, K.ENAMEL / 255.0), FRONT)
	rod(Vector3(_w - 0.035, 0.95, _dp + 0.03), Vector3(_w - 0.035, 1.30, _dp + 0.03), 0.011, STEEL, 6)
	detail(false)


## Shelves full of one kind of thing, seen from the front as a picture, with some of it in the round.
func _hp_goodsshelf() -> void:
	var wire: bool = _opt("wire", false)
	var frame := STEEL if wire else (Color(0.66, 0.50, 0.34, K.MAPLE / 255.0) if _opt("wood", false) else WHITE)
	var pic: String = _d.which[0]
	var kind: String = {"HP_PILLS": "g_meds", "HP_SUPPLIES": "hp_supplies", "HP_LINEN": "folded", "HP_BOTTLES": "g_meds"}.get(pic, "g_toys")
	for x: float in [0.0, _w - 0.03]:
		for z: float in ([0.0, _dp - 0.03] if wire else [0.0]):
			box(x, x + 0.03, 0, _h, z, z + (0.03 if wire else _dp), frame)
	var rows := 4 if pic in ["HP_PILLS", "HP_SUPPLIES"] else 3
	var y0 := 0.12
	var sheets := 2
	var sheet := (_h - y0 - 0.06) / sheets
	if not wire:
		box(0.03, _w - 0.03, 0, _h, 0, 0.015, frame, FRONT)
	for s in sheets:
		for r in rows:
			var y := y0 + sheet * s + sheet * r / rows
			box(0.02, _w - 0.02, y - 0.012, y + 0.012, 0.01, _dp, frame)
		var n := maxi(1, roundi((_w - 0.06) / sheet))
		var back := _dp - 0.10
		for q in n:
			var a := lerpf(0.03, _w - 0.03, float(q) / n)
			var b := lerpf(0.03, _w - 0.03, float(q + 1) / n)
			printed(kind, maxi(1, 15 / n), a, b, y0 + sheet * s, y0 + sheet * (s + 1), back, _pic(pic))
	detail(true)
	for s in sheets * rows:
		var y := y0 + sheet * s / rows + 0.012
		var room := sheet / rows - 0.05
		var x := 0.06 + rng.randf() * 0.2
		while x < _w - 0.24:
			_ware(pic, x, y, room)
			x += rng.randf_range(0.22, 0.60)
	detail(false)
	box(0, _w, _h - 0.012, _h, 0, _dp, frame)


## One thing on a shelf, in front of its picture.
func _ware(pic: String, x: float, y: float, room: float) -> void:
	var z := _dp - 0.06
	match pic:
		"HP_PILLS":
			thing("pill_bottle")
			turned(x, z, [Vector2(0.026, y), Vector2(0.026, y + minf(0.085, room * 0.6)), Vector2(0.0, y + minf(0.085, room * 0.6))], 8, Color(0.86, 0.44, 0.10, K.PLASTIC / 255.0))
			turned(x, z, [Vector2(0.029, y + minf(0.085, room * 0.6)), Vector2(0.029, y + minf(0.11, room * 0.75)), Vector2(0.0, y + minf(0.11, room * 0.75))], 8, WHITE)
			done()
		"HP_SUPPLIES":
			thing("medical_supplies")
			soft(x, x + 0.15, y, y + minf(room * 0.8, 0.14), z - 0.03, z + 0.05, 0.005, _tone(St.pick(rng, [Color(0.36, 0.56, 0.84), Color(0.92, 0.93, 0.92), Color(0.46, 0.74, 0.72), Color(0.92, 0.62, 0.24)]), K.CARDBOARD))
			done()
		"HP_LINEN":
			for k in rng.randi_range(2, 4):
				thing("blanket")
				soft(x, x + 0.22, y + k * 0.045, y + k * 0.045 + 0.042, z - 0.04, z + 0.05, 0.018, _tone(St.pick(rng, BLANKETS), K.CLOTH))
				done()
		_:
			if rng.randf() < 0.3:
				_bear(Vector3(x + 0.06, y, z), minf(room, 0.24))
			else:
				thing("toy")
				soft(x, x + 0.12, y, y + minf(room * 0.8, 0.16), z - 0.03, z + 0.05, 0.006, _tone(TOYS[rng.randi() % 6], K.CARDBOARD))
				done()


func _hp_pillcounter() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, PALE, 0, 4)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp + 0.01, 0.01, IVORY)
	_display(Vector3(_w * 0.24, _h + 0.20, 0.24), 0.36, 0.24, "HP_RECORD", 0.08)
	soft(_w * 0.24 - 0.03, _w * 0.24 + 0.03, _h, _h + 0.09, 0.16, 0.21, 0.01, BLACK)
	detail(true)
	soft(_w * 0.50, _w * 0.50 + 0.22, _h, _h + 0.015, _dp * 0.45, _dp * 0.85, 0.005, BLUE)       # counting them
	for q in 16:
		_ball(Vector3(_w * 0.50 + rng.randf_range(0.03, 0.19), _h + 0.02, _dp * rng.randf_range(0.5, 0.8)), 0.007, _tone(St.pick(rng, [Color(0.95, 0.95, 0.95), Color(0.90, 0.30, 0.30), Color(0.95, 0.80, 0.30)]), K.PLASTIC))
	for q in 7:
		var x := _w * 0.72 + (q % 4) * 0.07
		thing("pill_bottle")
		turned(x, 0.14 + (q / 4) * 0.08, [Vector2(0.025, _h), Vector2(0.025, _h + 0.08), Vector2(0.0, _h + 0.08)], 8, Color(0.86, 0.44, 0.10, K.PLASTIC / 255.0))
		turned(x, 0.14 + (q / 4) * 0.08, [Vector2(0.028, _h + 0.08), Vector2(0.028, _h + 0.10), Vector2(0.0, _h + 0.10)], 8, WHITE)
		done()
	for q in 3:
		box(_w * 0.86 + q * 0.015, _w * 0.86 + 0.10 + q * 0.015, _h, _h + 0.16, _dp * 0.55 + q * 0.03, _dp * 0.55 + q * 0.03 + 0.02, WHITE)
	detail(false)


func _hp_drugsafe() -> void:
	soft(0, _w, 0.04, _h, 0, _dp - 0.03, 0.012, _tone(Color(0.46, 0.50, 0.53), K.HAMMERED))
	soft(0.02, _w - 0.02, 0.07, _h - 0.03, _dp - 0.03, _dp, 0.01, _tone(Color(0.52, 0.56, 0.59), K.HAMMERED))
	detail(true)
	soft(_w * 0.5 - 0.08, _w * 0.5 + 0.08, _h * 0.60, _h * 0.60 + 0.16, _dp, _dp + 0.03, 0.008, BLACK)
	for q in 9:
		_key_front(_w * 0.5 - 0.045 + (q % 3) * 0.045, _h * 0.60 + 0.035 + (q / 3) * 0.045, _dp + 0.03, PALE)
	rod(Vector3(_w * 0.5 - 0.09, _h * 0.44, _dp + 0.04), Vector3(_w * 0.5 + 0.09, _h * 0.44, _dp + 0.04), 0.014, St.CHROME, 7)
	_ball(Vector3(_w - 0.10, _h - 0.10, _dp), 0.014, ALARM)
	detail(false)


func _hp_linencart() -> void:
	holds("folded", 20)
	_casters(0.08, 0.07)
	soft(0, _w, 0.14, 0.18, 0, _dp, 0.01, STEEL)
	var c := _tone(St.pick(rng, [Color(0.26, 0.44, 0.62), Color(0.34, 0.52, 0.48), Color(0.52, 0.54, 0.58)]), K.CLOTH)
	box(0.0, _w, 0.16, _h, 0, _dp - 0.04, c, ALL & ~FRONT)
	# The flap is half up.
	var y := _h * rng.randf_range(0.35, 0.7)
	print_front(0.03, _w - 0.03, 0.18, 0.18 + (_w - 0.06), _dp - 0.05, _pic("HP_LINEN"))
	box(0.0, _w, y, _h, _dp - 0.05, _dp - 0.03, c)
	rod(Vector3(0.0, y, _dp - 0.02), Vector3(_w, y, _dp - 0.02), 0.03, c, 7)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.16, _h, _dp - 0.05, _dp - 0.02, c)


func _hp_washer2() -> void:
	soft(0, _w, 0.05, _h, 0, _dp - 0.02, 0.02, STEEL)
	var c := Vector3(_w * 0.5, _h * 0.46, _dp - 0.02)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c), func():
		turned(0, 0, [Vector2(_w * 0.36, 0), Vector2(_w * 0.36, 0.03), Vector2(_w * 0.28, 0.06), Vector2(_w * 0.26, 0.05)], 24, St.CHROME)
		turned(0, 0, [Vector2(_w * 0.27, 0.045), Vector2(_w * 0.15, 0.09), Vector2(0, 0.10)], 24, Color(0.24, 0.34, 0.40, K.ENAMEL / 255.0)))
	soft(0.05, _w - 0.05, _h - 0.26, _h - 0.06, _dp - 0.025, _dp - 0.01, 0.006, NAVY)
	detail(true)
	box(0.12, 0.34, _h - 0.21, _h - 0.11, _dp - 0.01, _dp - 0.007, Color(0.40, 0.88, 0.70, K.ENAMEL / 255.0), FRONT)
	for q in 4:
		_ball(Vector3(0.46 + q * 0.09, _h - 0.16, _dp - 0.01), 0.022, [GREEN, YELLOW, ALARM, WHITE][q])
	soft(c.x + _w * 0.32, c.x + _w * 0.40, c.y - 0.06, c.y + 0.06, _dp, _dp + 0.06, 0.012, BLACK)
	detail(false)


func _hp_laundrycart() -> void:
	_casters(0.10, 0.06)
	soft(0, _w, 0.13, _h, 0, _dp, 0.05, _tone(Color(0.20, 0.42, 0.62), K.CLOTH))
	bar([Vector3(0.02, _h, 0.02), Vector3(_w - 0.02, _h, 0.02), Vector3(_w - 0.02, _h, _dp - 0.02), Vector3(0.02, _h, _dp - 0.02), Vector3(0.02, _h, 0.02)], 0.018, STEEL, 6)
	for q in 6:
		var x := lerpf(0.16, _w - 0.16, (q % 3) / 2.0)
		var z := _dp * (0.3 + 0.4 * (q / 3))
		inside(Transform3D(Basis(Vector3.UP, q * 1.1), Vector3(x, _h - 0.04, z)), func(): soft(-0.17, 0.17, 0, rng.randf_range(0.06, 0.16), -0.12, 0.12, 0.05, SHEET if q % 2 else _tone(St.pick(rng, BLANKETS), K.CLOTH)))


## Three drawers high, two or three wide. Somebody forgot to close one.
func _hp_morgue() -> void:
	_split_container()
	soft(0, _w, 0.05, _h, 0, _dp - 0.05, 0.015, STEEL)
	var cols := 2 if _w < 2.0 else 3
	for r in 3:
		for q in cols:
			var a := lerpf(0.03, _w - 0.03, float(q) / cols) + 0.015
			var b := lerpf(0.03, _w - 0.03, float(q + 1) / cols) - 0.015
			var y := 0.10 + r * (_h - 0.16) / 3.0
			var y1 := y + (_h - 0.16) / 3.0 - 0.03
			soft(a, b, y, y1, _dp - 0.05, _dp, 0.015, STEEL)
			detail(true)
			soft(b - 0.12, b - 0.04, (y + y1) * 0.5 - 0.05, (y + y1) * 0.5 + 0.05, _dp, _dp + 0.04, 0.01, DARK_STEEL)
			box(a + 0.06, a + 0.22, y1 - 0.13, y1 - 0.05, _dp, _dp + 0.003, PAPER, FRONT)
			detail(false)
	box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.055, _h - 0.012, _dp - 0.05, _dp - 0.045, Color(0.40, 0.76, 0.96, K.ENAMEL / 255.0), FRONT)


func _hp_autopsy() -> void:
	soft(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0, _h - 0.14, _dp * 0.35, _dp * 0.72, 0.03, STEEL)
	box(0, _w, _h - 0.14, _h - 0.02, 0, _dp, STEEL, ALL & ~TOP)
	flat(0.03, _w - 0.03, 0.03, _dp - 0.03, _h - 0.06, Color(0.62, 0.63, 0.64, K.PERFORATED / 255.0))
	for e: Array in [[0.0, 0.035, 0.0, _dp], [_w - 0.035, _w, 0.0, _dp], [0.0, _w, 0.0, 0.035], [0.0, _w, _dp - 0.035, _dp]]:
		box(e[0], e[1], _h - 0.08, _h, e[2], e[3], STEEL)
	bar([Vector3(0.12, _h, 0.05), Vector3(0.12, _h + 0.36, 0.05), Vector3(0.12, _h + 0.38, 0.20), Vector3(0.12, _h + 0.24, 0.26)], 0.013, St.CHROME, 7)
	soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.06, _h + 0.04, _dp * 0.14, _dp * 0.22, 0.02, BLACK)
	if rng.randf() < 0.55:
		# Under a sheet. A tag on a toe.
		var w := _tone(Color(0.90, 0.91, 0.91), K.CLOTH)
		var m := _w * 0.5
		soft(m - 0.13, m + 0.13, _h - 0.05, _h + 0.18, _dp * 0.12, _dp * 0.26, 0.09, w)
		soft(m - 0.27, m + 0.27, _h - 0.05, _h + 0.19, _dp * 0.24, _dp * 0.58, 0.10, w)
		soft(m - 0.20, m + 0.20, _h - 0.05, _h + 0.13, _dp * 0.55, _dp * 0.88, 0.08, w)
		for s: float in [-1.0, 1.0]:
			soft(m + s * 0.09 - 0.05, m + s * 0.09 + 0.05, _h - 0.05, _h + 0.18, _dp * 0.86, _dp * 0.92, 0.03, _tone(Color(0.70, 0.66, 0.62), K.PLASTIC))
		detail(true)
		box(m + 0.05, m + 0.12, _h + 0.02, _h + 0.10, _dp * 0.925, _dp * 0.927, _tone(Color(0.88, 0.76, 0.52), K.CARDBOARD))
		detail(false)


# ------------------------------------------------------------------ getting better

func _hp_bars() -> void:
	soft(0, _w, 0, 0.03, 0.0, _dp, 0.01, Color(0.66, 0.50, 0.33, K.MAPLE / 255.0))
	for x: float in [0.12, _w - 0.12]:
		for z: float in [0.20, _dp * 0.5, _dp - 0.20]:
			rod(Vector3(x, 0.03, z), Vector3(x, _h, z), 0.020, STEEL, 7)
		rod(Vector3(x, _h, 0.05), Vector3(x, _h, _dp - 0.05), 0.024, Color(0.72, 0.52, 0.32, K.MAPLE / 255.0), 9)
		bump(x - 0.03, x + 0.03, 0.0, _h, 0.05, _dp - 0.05)


func _hp_steps() -> void:
	var c := Color(0.66, 0.50, 0.33, K.MAPLE / 255.0)
	for q in 4:
		var y := 0.15 * (q + 1)
		var z := _dp - 0.28 * (q + 1)
		box(0.03, _w - 0.03, 0, y, 0.0 if q == 3 else z, z + 0.28, c)
		box(0.05, _w - 0.05, y, y + 0.006, 0.02 if q == 3 else z + 0.02, z + 0.27, BLACK, TOP | FRONT)
	for x: float in [0.03, _w - 0.03]:
		bar([Vector3(x, 0.60, 0.03), Vector3(x, _h, 0.03), Vector3(x, _h, 0.45), Vector3(x, 0.85, _dp - 0.10), Vector3(x, 0.0, _dp - 0.10)], 0.018, STEEL, 7)


func _hp_ballrack() -> void:
	for p in _corners(0.03):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h, p.y), 0.016, STEEL, 7)
	for r in 3:
		var y := 0.10 + r * 0.62
		for z: float in [0.12, _dp - 0.12]:
			rod(Vector3(0.03, y, z), Vector3(_w - 0.03, y, z), 0.014, STEEL, 6)
		var x := 0.32
		while x < _w - 0.20 and y < _h - 0.3:
			var rad := rng.randf_range(0.20, 0.28)
			var c := _tone(TOYS[rng.randi() % 6], K.PLASTIC)
			thing("exercise_ball")
			turned(x, _dp * 0.5, [Vector2(0.0, y), Vector2(rad * 0.6, y + rad * 0.2), Vector2(rad * 0.96, y + rad * 0.72), Vector2(rad, y + rad), Vector2(rad * 0.87, y + rad * 1.5), Vector2(rad * 0.5, y + rad * 1.87), Vector2(0, y + rad * 2.0)], 14, c)
			done()
			x += rad * 2.0 + 0.06


func _hp_pool2() -> void:
	var tile := _tone(Color(0.62, 0.78, 0.84), K.TILES)
	box(0, _w, 0, _h, 0, _dp, tile, SIDES)
	for e: Array in [[0.0, 0.25, 0.0, _dp], [_w - 0.25, _w, 0.0, _dp], [0.25, _w - 0.25, 0.0, 0.25], [0.25, _w - 0.25, _dp - 0.25, _dp]]:
		flat(e[0], e[1], e[2], e[3], _h, tile.lightened(0.15))
	flat(0.25, _w - 0.25, 0.25, _dp - 0.25, _h - 0.12, WATER)
	box(0.25, _w - 0.25, _h - 0.12, _h, 0.24, 0.25, tile, FRONT)
	side(0.25, _h - 0.12, _h, 0.25, _dp - 0.25, tile, true)
	side(_w - 0.25, _h - 0.12, _h, 0.25, _dp - 0.25, tile, false)
	for x: float in [_w * 0.5 - 0.32, _w * 0.5 + 0.32]:
		bar([Vector3(x, _h, _dp - 0.05), Vector3(x, _h + 0.75, _dp - 0.10), Vector3(x, _h + 0.75, _dp - 0.30), Vector3(x, _h - 0.12, _dp - 0.45)], 0.020, St.CHROME, 8)
	for q in 3:
		box(_w * 0.5 - 0.28, _w * 0.5 + 0.28, 0.25 * q + 0.21, 0.25 * q + 0.25, _dp - 0.004, _dp + 0.05, WHITE)
	rod(Vector3(_w * 0.2, _h - 0.09, _dp * 0.3), Vector3(_w * 0.6, _h - 0.09, _dp * 0.45), 0.05, _tone(TOYS[5], K.PLASTIC), 9)


# ------------------------------------------------------------------ everyone's

func _hp_serving() -> void:
	_cabinet(0, _w, _h - 0.06, _dp - 0.14, STEEL, maxi(2, roundi(_w / 0.6)))
	box(0, _w, _h - 0.06, _h, 0, _dp - 0.14, STEEL)
	var n := 2 if _w < 1.8 else 3
	for q in n:
		print_top(lerpf(0.04, _w - 0.04, float(q) / n), lerpf(0.04, _w - 0.04, float(q + 1) / n), 0.05, _dp - 0.20, _h + 0.002, _pic("HP_MEAL"))
	# Rails for the trays, a pane against coughs.
	for z: float in [_dp - 0.11, _dp - 0.06, _dp - 0.01]:
		rod(Vector3(0, _h - 0.05, z), Vector3(_w, _h - 0.05, z), 0.011, St.CHROME, 6)
	for x: float in [0.04, _w - 0.04]:
		bar([Vector3(x, _h, 0.20), Vector3(x, _h + 0.48, 0.24), Vector3(x, _h + 0.24, _dp - 0.18)], 0.012, STEEL, 6)
	soft(0, _w, _h + 0.46, _h + 0.50, 0.08, 0.36, 0.01, STEEL)
	flat(0.06, _w - 0.06, 0.12, 0.32, _h + 0.458, Color(1.0, 0.72, 0.36, K.ENAMEL / 255.0), false)
	rod(Vector3(0.04, _h + 0.24, _dp - 0.18), Vector3(_w - 0.04, _h + 0.24, _dp - 0.18), 0.008, CLEAR, 5)
	detail(true)
	for q in n * 2:
		var x := lerpf(0.14, _w - 0.14, (q + 0.5) / (n * 2))
		rod(Vector3(x, _h + 0.02, 0.26), Vector3(x + 0.05, _h + 0.14, 0.42), 0.007, St.CHROME, 5)
	detail(false)


func _hp_till() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, Color(0.66, 0.50, 0.34, K.MAPLE / 255.0), 2)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp + 0.01, 0.01, IVORY)
	soft(_w * 0.5 - 0.20, _w * 0.5 + 0.20, _h, _h + 0.09, 0.12, 0.48, 0.012, BLACK)
	_display(Vector3(_w * 0.5, _h + 0.22, 0.28), 0.32, 0.24, "HP_PUMP", 0.25)
	detail(true)
	for q in 5:
		box(0.05 + q * 0.03, 0.075 + q * 0.03, _h, _h + 0.09, _dp - 0.18, _dp - 0.06, _tone(TOYS[q], K.CARDBOARD))
	detail(false)


func _hp_flowers() -> void:
	for r in 3:
		var y := _h * (r + 1) / 3.0
		var z := _dp - _dp * (r + 1) / 3.0
		box(0, _w, y - 0.03, y, z, z + _dp / 3.0, Color(0.62, 0.46, 0.30, K.MAPLE / 255.0))
		for x: float in [0.0, _w - 0.03]:
			box(x, x + 0.03, 0, y - 0.03, z, z + _dp / 3.0, Color(0.62, 0.46, 0.30, K.MAPLE / 255.0))
		var n := int(_w / 0.30)
		for q in n:
			if rng.randf() < 0.85:
				_vase(Vector3(_w * (q + 0.5) / n, y, z + _dp / 6.0), 0.95)


func _hp_pew() -> void:
	var c := Color(0.54, 0.34, 0.20, K.OAK / 255.0)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0, 0.64, 0.04, _dp - 0.02, c, ALL, true)
		soft(x - 0.01, x + 0.06, 0.63, 0.67, 0.02, _dp, 0.012, c)
	soft(0.04, _w - 0.04, 0.42, 0.455, 0.10, _dp - 0.03, 0.01, c)
	soft(0.05, _w - 0.05, 0.455, 0.49, 0.14, _dp - 0.05, 0.015, _tone(Color(0.46, 0.10, 0.14), K.VELVET))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.42, 0.13)), func(): soft(0.04, _w - 0.04, 0, _h - 0.42, -0.035, 0, 0.012, c))
	detail(true)
	# Hymn books behind, for the next row.
	box(0.12, _w - 0.12, 0.56, 0.60, 0.0, 0.05, c)
	var x := 0.18
	while x < _w - 0.24:
		if rng.randf() < 0.6:
			box(x, x + 0.13, 0.60, 0.78, 0.01, 0.04, _tone(Color(0.50, 0.08, 0.10) if rng.randf() < 0.6 else Color(0.10, 0.14, 0.34), K.LEATHER))
		x += 0.22
	detail(false)


func _hp_altar() -> void:
	var c := Color(0.54, 0.34, 0.20, K.OAK / 255.0)
	box(0.06, _w - 0.06, 0, _h - 0.05, 0.05, _dp - 0.05, c, ALL, true)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, c)
	box(_w * 0.5 - 0.20, _w * 0.5 + 0.20, 0.30, _h + 0.004, 0.02, _dp + 0.006, _tone(Color(0.92, 0.90, 0.84), K.DAMASK))
	detail(true)
	for x: float in [_w * 0.12, _w * 0.88]:
		turned(x, _dp * 0.5, [Vector2(0.05, _h), Vector2(0.012, _h + 0.03), Vector2(0.012, _h + 0.10), Vector2(0.03, _h + 0.12)], 9, _tone(Color(0.86, 0.66, 0.28), K.ENAMEL))
		rod(Vector3(x, _h + 0.12, _dp * 0.5), Vector3(x, _h + 0.28, _dp * 0.5), 0.016, IVORY, 7)
		_ball(Vector3(x, _h + 0.30, _dp * 0.5), 0.012, Color(1.0, 0.80, 0.36, K.ENAMEL / 255.0))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(_w * 0.5, _h + 0.02, _dp * 0.35)), func():
		soft(-0.16, 0.16, 0.0, 0.03, 0.0, 0.22, 0.006, _tone(Color(0.24, 0.12, 0.10), K.LEATHER))
		flat(-0.15, 0.15, 0.01, 0.21, 0.032, PAPER))
	detail(false)
