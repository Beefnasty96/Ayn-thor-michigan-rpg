class_name SchoolMaker
extends StadiumMaker
## Builds the designs of FurnitureSchool: desks with their chairs, boards, lockers, lab tables, bleachers, a stage, a pool.
## Knows everything the makers before it do. The look has "hue" and "hue2", the school's colors, and "site", its line in the
## data (Schools).

const DESK := Color(0.80, 0.66, 0.47, K.FORMICA / 255.0)
const BIRCH := Color(0.82, 0.68, 0.48, K.MAPLE / 255.0)
const OAKEN := Color(0.62, 0.43, 0.26, K.OAK / 255.0)
const SLATE := Color(0.13, 0.13, 0.14, K.GRANITE / 255.0)
const BRASS := Color(0.86, 0.66, 0.26, K.ENAMEL / 255.0)
const CAST := Color(0.34, 0.42, 0.38, K.STEEL / 255.0)          # machines in a shop class
const CORKY := Color(0.72, 0.54, 0.36, K.CORK / 255.0)
const LEAD := Color(0.24, 0.25, 0.27, K.STEEL / 255.0)
const BALLS := Color(0.82, 0.40, 0.14, K.PEBBLED / 255.0)
const BRIGHT := [Color(0.86, 0.22, 0.18), Color(0.18, 0.44, 0.78), Color(0.95, 0.74, 0.18), Color(0.26, 0.62, 0.34), Color(0.58, 0.32, 0.68), Color(0.94, 0.50, 0.16)]
const SHELLS := [Color(0.20, 0.34, 0.60), Color(0.62, 0.16, 0.18), Color(0.16, 0.42, 0.36), Color(0.22, 0.23, 0.26), Color(0.86, 0.46, 0.16), Color(0.42, 0.48, 0.56)]

## Letters as lines, thick ones: each a list of lines through points in a box of 1 by 1.
const GLYPHS := {
	"A": [[0, 0, 0, 0.8, 0.22, 1, 0.78, 1, 1, 0.8, 1, 0], [0, 0.42, 1, 0.42]], "B": [[0, 0, 0.78, 0, 1, 0.16, 1, 0.36, 0.8, 0.52, 0, 0.52], [0.8, 0.52, 0.96, 0.66, 0.96, 0.86, 0.76, 1, 0, 1, 0, 0]],
	"C": [[1, 0.24, 0.76, 0, 0.24, 0, 0, 0.22, 0, 0.78, 0.24, 1, 0.76, 1, 1, 0.76]], "D": [[0, 0, 0.7, 0, 1, 0.26, 1, 0.74, 0.7, 1, 0, 1, 0, 0]], "E": [[1, 0, 0, 0, 0, 1, 1, 1], [0, 0.5, 0.8, 0.5]],
	"F": [[0, 0, 0, 1, 1, 1], [0, 0.5, 0.8, 0.5]], "G": [[1, 0.76, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.48, 0.58, 0.48]], "H": [[0, 0, 0, 1], [1, 0, 1, 1], [0, 0.5, 1, 0.5]],
	"I": [[0.5, 0, 0.5, 1], [0.15, 0, 0.85, 0], [0.15, 1, 0.85, 1]], "J": [[0, 0.24, 0.24, 0, 0.7, 0, 0.94, 0.24, 0.94, 1]], "K": [[0, 0, 0, 1], [1, 1, 0.1, 0.46], [0.34, 0.6, 1, 0]], "L": [[0, 1, 0, 0, 1, 0]],
	"M": [[0, 0, 0, 1, 0.5, 0.4, 1, 1, 1, 0]], "N": [[0, 0, 0, 1, 1, 0, 1, 1]], "O": [[0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0]],
	"P": [[0, 0, 0, 1, 0.76, 1, 1, 0.82, 1, 0.6, 0.76, 0.42, 0, 0.42]], "Q": [[0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0], [0.6, 0.3, 1, -0.06]],
	"R": [[0, 0, 0, 1, 0.76, 1, 1, 0.82, 1, 0.62, 0.76, 0.46, 0, 0.46], [0.5, 0.46, 1, 0]], "S": [[0, 0.2, 0.24, 0, 0.76, 0, 1, 0.18, 1, 0.38, 0.76, 0.52, 0.24, 0.52, 0, 0.66, 0, 0.84, 0.24, 1, 0.76, 1, 1, 0.82]],
	"T": [[0.5, 0, 0.5, 1], [0, 1, 1, 1]], "U": [[0, 1, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.22, 1, 1]], "V": [[0, 1, 0.5, 0, 1, 1]], "W": [[0, 1, 0.2, 0, 0.5, 0.62, 0.8, 0, 1, 1]], "X": [[0, 0, 1, 1], [0, 1, 1, 0]],
	"Y": [[0, 1, 0.5, 0.5, 1, 1], [0.5, 0.5, 0.5, 0]], "Z": [[0, 1, 1, 1, 0, 0, 1, 0]], "0": [[0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0]], "1": [[0.2, 0.8, 0.5, 1, 0.5, 0], [0.15, 0, 0.85, 0]],
	"2": [[0, 0.8, 0.24, 1, 0.76, 1, 1, 0.8, 1, 0.62, 0, 0, 1, 0]], "3": [[0, 0.82, 0.24, 1, 0.76, 1, 1, 0.8, 0.8, 0.52, 1, 0.24, 0.76, 0, 0.24, 0, 0, 0.18]], "4": [[0.8, 0, 0.8, 1, 0, 0.32, 1, 0.32]],
	"5": [[1, 1, 0, 1, 0, 0.56, 0.76, 0.56, 1, 0.38, 1, 0.2, 0.76, 0, 0, 0]], "6": [[1, 0.84, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.2, 1, 0.38, 0.76, 0.54, 0, 0.54]], "7": [[0, 1, 1, 1, 0.36, 0]],
	"8": [[0.24, 0.52, 0, 0.7, 0, 0.84, 0.24, 1, 0.76, 1, 1, 0.84, 1, 0.7, 0.76, 0.52, 0.24, 0.52, 0, 0.34, 0, 0.18, 0.24, 0, 0.76, 0, 1, 0.18, 1, 0.34, 0.76, 0.52]],
	"9": [[0, 0.16, 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.8, 0, 0.62, 0.24, 0.46, 1, 0.46]], "-": [[0.15, 0.45, 0.85, 0.45]], "/": [[0, 0, 1, 1]], ".": [[0.4, 0.04, 0.6, 0.04]], "'": [[0.5, 0.75, 0.5, 1]],
	"&": [[1, 0, 0.2, 0.74, 0.34, 1, 0.62, 1, 0.74, 0.8, 0, 0.3, 0.2, 0, 0.6, 0, 1, 0.44]],
}


# ------------------------------------------------------------------ parts of many things

func _team(skin := K.ENAMEL) -> Color:
	return _tone(_l.get("hue", Color(0.16, 0.30, 0.60)), skin)


func _second(skin := K.ENAMEL) -> Color:
	return _tone(_l.get("hue2", Color(0.94, 0.94, 0.92)), skin)


func _lines_of(a: Vector2, b: Vector2, thick: float, z: float, deep: float, col: Color) -> void:
	var e := (b - a).normalized() * thick * 0.5
	var n := Vector2(-e.y, e.x)
	var p := [a - e - n, b + e - n, b + e + n, a - e + n]
	quad(Vector3(p[0].x, p[0].y, z), Vector3(p[1].x, p[1].y, z), Vector3(p[2].x, p[2].y, z), Vector3(p[3].x, p[3].y, z), Vector3.BACK, col, p[0], p[1], p[2], p[3])
	if deep > 0.0:
		var side_ := col.darkened(0.25)
		for q in 4:
			var o: Vector2 = p[q]
			var i: Vector2 = p[(q + 1) % 4]
			var nrm := Vector3(i.y - o.y, o.x - i.x, 0).normalized()
			quad(Vector3(o.x, o.y, z - deep), Vector3(i.x, i.y, z - deep), Vector3(i.x, i.y, z), Vector3(o.x, o.y, z), nrm, side_, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)


## A word of blocky letters, its middle at x, h high, its face at z. No wider than `most`. Returns its width.
func _word(text: String, x: float, y: float, h: float, z: float, col: Color, most := INF, deep := 0.0) -> float:
	text = text.to_upper()
	const WIDE := 0.66
	const GAP := 0.30
	var long := 0.0
	for c in text:
		long += (WIDE + GAP) * h if GLYPHS.has(c) else 0.5 * h
	long -= GAP * h
	var f := minf(1.0, most / maxf(long, 0.01))
	var at_ := x - long * f * 0.5
	var thick := h * 0.19 * lerpf(1.0, f, 0.5)
	for c in text:
		if not GLYPHS.has(c):
			at_ += 0.5 * h * f
			continue
		for line: Array in GLYPHS[c]:
			for q in range(0, line.size() - 2, 2):
				_lines_of(Vector2(at_ + float(line[q]) * WIDE * h * f, y + thick * 0.5 + float(line[q + 1]) * (h - thick)),
					Vector2(at_ + float(line[q + 2]) * WIDE * h * f, y + thick * 0.5 + float(line[q + 3]) * (h - thick)), thick, z, deep, col)
		at_ += (WIDE + GAP) * h * f
	return long * f


## The school's mascot, or its letter on a disc, r in every direction from (x, y).
func _emblem(x: float, y: float, r: float, z: float, skin := K.PAINT) -> void:
	var site: Dictionary = _l.site
	var name := Schools.mascot(site)
	if name == "":
		_disc(x, y, r, z, _second(skin))
		_disc(x, y, r * 0.90, z + 0.0015, _team(skin))
		var ink := _tone(Schools.against(site, _l.hue), skin)
		_word(Schools.letter(site), x, y - r * 0.52, r * 1.04, z + 0.003, ink)
		return
	var n := 0
	for s: Array in Schools.shapes(name):
		var pts := PackedVector2Array()
		for q in range(1, s.size() - 1, 2):
			pts.append(Vector2(x + float(s[q]) * r, y + float(s[q + 1]) * r))
		_flat_shape(pts, z + n * 0.0012, _tone(Schools.tone(site, int(s[0])), skin))
		n += 1


func _flat_shape(pts: PackedVector2Array, z: float, col: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(pts)
	var i := _b.v.size()
	for p in pts:
		_vert(Vector3(p.x, p.y, z), Vector3.BACK, col, p)
	for q in range(0, tri.size(), 3):
		var a := pts[tri[q]]
		var turn := (pts[tri[q + 1]] - a).cross(pts[tri[q + 2]] - a) > 0.0
		_b.idx.append_array([i + tri[q], i + tri[q + (2 if turn else 1)], i + tri[q + (1 if turn else 2)]])


func _disc(x: float, y: float, r: float, z: float, col: Color, sides := 20) -> void:
	var pts := PackedVector2Array()
	for q in sides:
		pts.append(Vector2(x, y) + Vector2.from_angle(TAU * q / sides) * r)
	_flat_shape(pts, z, col)


## A school chair at (x, z), its seat h high, looking to the back (turn 0) or turned to the left.
func _pupil_chair(x: float, z: float, h: float, col: Color, turn := 0.0) -> void:
	inside(Transform3D(Basis(Vector3.UP, turn), Vector3(x, 0, z)), func():
		var k := h / 0.45
		soft(-0.20 * k, 0.20 * k, h - 0.015, h + 0.015, -0.20 * k, 0.17 * k, 0.014, col)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, h + 0.14 * k, 0.18 * k)), func(): soft(-0.19 * k, 0.19 * k, 0.0, 0.26 * k, -0.012, 0.014, 0.012, col))
		detail(true)
		for s: float in [-1.0, 1.0]:
			bar([Vector3(s * 0.17 * k, 0.0, -0.18 * k), Vector3(s * 0.16 * k, h - 0.02, -0.12 * k)], 0.011, St.CHROME, 5)
			bar([Vector3(s * 0.18 * k, 0.0, 0.20 * k), Vector3(s * 0.16 * k, h - 0.02, 0.10 * k), Vector3(s * 0.15 * k, h + 0.20 * k, 0.19 * k)], 0.011, St.CHROME, 5)
		detail(false))


func _sc_shell() -> Color:
	# One color to a school, sometimes its own.
	var n := int(_l.get("theme", 0))
	return _team(K.PLASTIC) if n % 4 == 0 else _tone(SHELLS[n % SHELLS.size()], K.PLASTIC)


## What pupils leave on a desk.
func _on_desk(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	detail(true)
	if rng.randf() < 0.45:
		var a := lerpf(x0, x1, rng.randf_range(0.15, 0.5))
		var b := lerpf(z0, z1, rng.randf_range(0.15, 0.45))
		if rng.randf() < 0.5:
			thing("school_book")
			soft(a, a + 0.17, y, y + rng.randf_range(0.02, 0.05), b, b + 0.22, 0.004, _tone(St.pick(rng, BRIGHT), K.CARDBOARD))
			done()
		else:
			thing("papers")
			box(a, a + 0.20, y, y + 0.003, b, b + 0.27, PAPER, TOP)
			rod(Vector3(a + 0.03, y + 0.008, b + 0.05), Vector3(a + 0.12, y + 0.008, b + 0.18), 0.004, YELLOW, 4)
			done()
	detail(false)


func _sc_legs(i: float, h: float, r: float, col: Color, sides := 6) -> void:
	for p in _corners(i):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, h, p.y), r, col, sides)


# ------------------------------------------------------------------ desks

func _sc_desk() -> void:
	var y := _h
	var c := _sc_shell()
	var top := DESK if int(_l.get("theme", 0)) % 3 else Color(0.66, 0.68, 0.70, K.FORMICA / 255.0)
	match String(_d.type):
		"combo":
			soft(0.03, _w - 0.03, y - 0.022, y, 0.0, 0.46, 0.010, top)
			_pupil_chair(_w * 0.5 - 0.02, _dp - 0.24, 0.44, c)
			bar([Vector3(_w - 0.06, y - 0.03, 0.10), Vector3(_w - 0.05, y - 0.03, 0.50), Vector3(_w - 0.06, 0.40, 0.56), Vector3(_w * 0.5 + 0.14, 0.40, _dp - 0.30)], 0.014, St.CHROME, 5)
			for x: float in [0.08, _w - 0.08]:
				rod(Vector3(x, 0.0, 0.05), Vector3(x, y - 0.02, 0.12), 0.012, St.CHROME, 5)
			detail(true)
			box(0.14, _w - 0.18, 0.20, 0.215, _dp - 0.46, _dp - 0.12, WIRE)
			detail(false)
			_on_desk(0.05, _w - 0.25, 0.04, 0.40, y)
		"open":
			soft(0.0, _w, y - 0.02, y, 0.0, 0.46, 0.010, top)
			box(0.03, _w - 0.03, y - 0.14, y - 0.02, 0.02, 0.44, _tone(Color(0.42, 0.44, 0.47), K.PLASTIC), LEFT | RIGHT | BACK | BOTTOM)
			front(0.03, _w - 0.03, y - 0.14, y - 0.02, 0.43, Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0))
			if rng.randf() < 0.7:
				box(0.09, _w * 0.6, y - 0.13, y - 0.06, 0.10, 0.435, _tone(St.pick(rng, BRIGHT), K.CARDBOARD), FRONT | TOP)
			for x: float in [0.05, _w - 0.05]:
				bar([Vector3(x, 0.0, 0.03), Vector3(x, y - 0.14, 0.06)], 0.012, St.CHROME, 5)
				bar([Vector3(x, 0.0, 0.45), Vector3(x, y - 0.14, 0.40)], 0.012, St.CHROME, 5)
			_pupil_chair(_w * 0.5, _dp - 0.24, 0.62 * y, c)
			_on_desk(0.03, _w - 0.2, 0.04, 0.40, y)
		"lift":
			# Cast iron and oak, with a hole for the ink.
			inside(Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, y - 0.05, 0.10)), func():
				soft(0.0, _w, 0.0, 0.025, 0.0, 0.40, 0.008, OAKEN)
				turned(_w - 0.08, -0.02, [Vector2(0.025, 0.022), Vector2(0.025, 0.028), Vector2(0.0, 0.026)], 8, BLACK))
			soft(0.0, _w, y - 0.04, y - 0.01, 0.0, 0.12, 0.006, OAKEN)
			box(0.03, _w - 0.03, y - 0.18, y - 0.06, 0.03, 0.46, OAKEN.darkened(0.15), LEFT | RIGHT | BACK | FRONT | BOTTOM)
			for x: float in [0.04, _w - 0.04]:
				for q in 2:
					post(Vector3(x, 0.0, 0.05 + q * 0.36), Vector2(0.016, 0.04), Vector3(x, y - 0.18, 0.14 + q * 0.18), Vector2(0.014, 0.05), LEAD)
				rod(Vector3(x, 0.18, 0.09), Vector3(x, 0.18, _dp - 0.10), 0.014, LEAD, 5)
			for q in 3:
				box(0.05, _w - 0.05, 0.43, 0.45, _dp - 0.38 + q * 0.09, _dp - 0.30 + q * 0.09, OAKEN)
			for q in 2:
				box(0.05, _w - 0.05, 0.58 + q * 0.12, 0.67 + q * 0.12, _dp - 0.06, _dp - 0.04, OAKEN)
			for x: float in [0.07, _w - 0.07]:
				post(Vector3(x, 0.0, _dp - 0.20), Vector2(0.016, 0.06), Vector3(x, 0.43, _dp - 0.20), Vector2(0.014, 0.12), LEAD)
				rod(Vector3(x, 0.43, _dp - 0.07), Vector3(x, 0.80, _dp - 0.03), 0.012, LEAD, 5)
		"duo":
			soft(0.0, _w, y - 0.03, y, 0.0, 0.52, 0.010, top)
			for x: float in [0.06, _w - 0.06]:
				for z: float in [0.05, 0.47]:
					rod(Vector3(x, 0.0, z), Vector3(x, y - 0.02, z), 0.018, St.CHROME, 6)
			box(0.05, _w - 0.05, 0.30, y - 0.06, 0.03, 0.045, Color(0.52, 0.54, 0.56, K.PERFORATED / 255.0), FRONT | BACK)
			for q in 2:
				_pupil_chair(_w * (0.26 + 0.48 * q), _dp - 0.24 + rng.randf_range(-0.03, 0.01), 0.45, c, rng.randf_range(-0.15, 0.15))
				_on_desk(_w * 0.5 * q + 0.05, _w * 0.5 * q + _w * 0.3, 0.05, 0.44, y)


## Four desks pushed together, two pupils on either side.
func _sc_pod() -> void:
	var c := _sc_shell()
	var m := _dp * 0.5
	for q in 4:
		var x0 := (q % 2) * _w * 0.5 + 0.005
		var z0 := m - 0.46 if q < 2 else m + 0.005
		soft(x0, x0 + _w * 0.5 - 0.01, _h - 0.02, _h, z0, z0 + 0.455, 0.010, DESK)
		box(x0 + 0.03, x0 + _w * 0.5 - 0.04, _h - 0.14, _h - 0.02, z0 + 0.02, z0 + 0.44, _tone(Color(0.42, 0.44, 0.47), K.PLASTIC), ALL & ~TOP)
		for x: float in [x0 + 0.04, x0 + _w * 0.5 - 0.05]:
			rod(Vector3(x, 0, z0 + (0.04 if q < 2 else 0.41)), Vector3(x, _h - 0.14, z0 + (0.04 if q < 2 else 0.41)), 0.012, St.CHROME, 5)
		_pupil_chair(x0 + _w * 0.25, (m - 0.68) if q < 2 else (m + 0.68), _h * 0.61, c, (PI if q < 2 else 0.0) + rng.randf_range(-0.12, 0.12))
		_on_desk(x0 + 0.03, x0 + _w * 0.3, z0 + 0.04, z0 + 0.38, _h)
	detail(true)
	# Name tags, and a caddy with pencils in the middle.
	for q in 4:
		box((q % 2) * _w * 0.5 + 0.12, (q % 2) * _w * 0.5 + 0.42, _h, _h + 0.002, m - 0.44 if q < 2 else m + 0.38, m - 0.38 if q < 2 else m + 0.44, _tone(BRIGHT[q], K.PLASTIC), TOP)
	soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h, _h + 0.09, m - 0.07, m + 0.07, 0.01, _tone(St.pick(rng, BRIGHT), K.PLASTIC))
	for q in 5:
		rod(Vector3(_w * 0.5 - 0.06 + q * 0.03, _h + 0.05, m), Vector3(_w * 0.5 - 0.07 + q * 0.035, _h + 0.17, m + 0.01), 0.005, _tone(BRIGHT[q], K.PLASTIC), 4)
	detail(false)


func _sc_kidtable() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var r := _w * 0.5 - 0.36
	turned(c.x, c.y, [Vector2(r, _h - 0.03), Vector2(r, _h), Vector2(0, _h)], 14, _tone(St.pick(rng, [Color(0.90, 0.80, 0.46), Color(0.62, 0.80, 0.88), Color(0.82, 0.86, 0.62), Color(0.84, 0.70, 0.50)]), K.FORMICA))
	turned(c.x, c.y, [Vector2(r + 0.004, _h - 0.028), Vector2(r + 0.004, _h - 0.006)], 14, _tone(BRIGHT[1], K.PLASTIC))
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		rod(Vector3(c.x + cos(a) * r * 0.75, 0, c.y + sin(a) * r * 0.75), Vector3(c.x + cos(a) * r * 0.72, _h - 0.02, c.y + sin(a) * r * 0.72), 0.018, St.CHROME, 6)
	var n := 5
	for q in n:
		var a := TAU * q / n + 0.3
		_pupil_chair(c.x + cos(a) * (r + 0.12), c.y + sin(a) * (r + 0.12), 0.32, _tone(BRIGHT[q % BRIGHT.size()], K.PLASTIC), PI * 0.5 - a)
	detail(true)
	for q in 4:
		var a := TAU * q / 4.0 + rng.randf()
		var p := c + Vector2(cos(a), sin(a)) * r * 0.55
		box(p.x - 0.11, p.x + 0.11, _h, _h + 0.003, p.y - 0.14, p.y + 0.14, PAPER if q % 2 else _tone(BRIGHT[(q + 2) % 6].lightened(0.4), K.PLASTIC), TOP)
	turned(c.x, c.y, [Vector2(0.09, _h), Vector2(0.10, _h + 0.08), Vector2(0.08, _h + 0.07), Vector2(0.0, _h + 0.06)], 9, _tone(BRIGHT[0], K.PLASTIC))
	for q in 7:
		var a := TAU * q / 7.0
		rod(Vector3(c.x + cos(a) * 0.05, _h + 0.05, c.y + sin(a) * 0.05), Vector3(c.x + cos(a) * 0.09, _h + 0.15, c.y + sin(a) * 0.09), 0.007, _tone(BRIGHT[q % 6], K.PLASTIC), 4)
	detail(false)


## A half-round table: the teacher in the notch, the readers around it.
func _sc_kidney() -> void:
	var pts := []
	var c := Vector2(_w * 0.5, 0.42)
	for q in 11:
		var a := PI * q / 10.0
		pts.append(c + Vector2(cos(a) * (_w * 0.5 - 0.10), sin(a) * (_dp - 0.90)))
	pts.append(Vector2(0.10, 0.22))
	pts.append(Vector2(_w * 0.32, 0.18))
	pts.append(Vector2(_w * 0.68, 0.18))
	pts.append(Vector2(_w - 0.10, 0.22))
	plate(pts, _h - 0.03, _h, _tone(Color(0.70, 0.80, 0.86), K.FORMICA))
	for p: Vector2 in [Vector2(0.24, 0.34), Vector2(_w - 0.24, 0.34), Vector2(_w * 0.3, _dp - 0.66), Vector2(_w * 0.7, _dp - 0.66)]:
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h - 0.02, p.y), 0.018, St.CHROME, 6)
	for q in 4:
		var a := PI * (q + 0.5) / 4.0
		var p := c + Vector2(cos(a) * (_w * 0.5 - 0.06), sin(a) * (_dp - 0.72))
		p.x = clampf(p.x, 0.22, _w - 0.22)
		_pupil_chair(p.x, minf(p.y, _dp - 0.22), 0.38, _tone(BRIGHT[q], K.PLASTIC), PI * 0.5 - a)
	detail(true)
	for q in 3:
		soft(_w * (0.3 + 0.2 * q) - 0.08, _w * (0.3 + 0.2 * q) + 0.08, _h, _h + 0.012, 0.50 + 0.1 * (q % 2), 0.72 + 0.1 * (q % 2), 0.003, _tone(BRIGHT[q + 1], K.CARDBOARD))
	detail(false)


func _sc_teacherdesk() -> void:
	var c := OAKEN if Schools.is_old(_l.site) else Color(0.55, 0.57, 0.58, K.STEEL / 255.0)
	soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, DESK if c != OAKEN else OAKEN)
	for x: float in [0.03, _w - 0.45]:
		box(x, x + 0.42, 0.08, _h - 0.035, 0.03, _dp - 0.04, c, ALL & ~TOP)
		_trays_of(x + 0.01, x + 0.41, 0.09, _h - 0.05, _dp - 0.04, [1, 1, 1.6], [c.lightened(0.05)])
	box(0.45, _w - 0.45, 0.30, _h - 0.035, 0.03, 0.05, c)
	detail(true)
	# An apple, a cup of pens, papers to correct, a computer.
	_ball(Vector3(_w * 0.14, _h + 0.04, _dp * 0.35), 0.042, RED)
	rod(Vector3(_w * 0.14, _h + 0.07, _dp * 0.35), Vector3(_w * 0.15, _h + 0.11, _dp * 0.35), 0.005, DARK_WOOD, 4)
	turned(_w * 0.27, _dp * 0.25, [Vector2(0.038, _h), Vector2(0.042, _h + 0.10)], 8, _team(K.PLASTIC))
	for q in 4:
		rod(Vector3(_w * 0.27, _h + 0.05, _dp * 0.25), Vector3(_w * 0.27 + 0.02 * (q - 1.5), _h + 0.17, _dp * 0.25 + 0.01 * q), 0.005, _tone(BRIGHT[q], K.PLASTIC), 4)
	soft(_w * 0.72, _w * 0.72 + 0.23, _h, _h + rng.randf_range(0.02, 0.07), _dp * 0.3, _dp * 0.3 + 0.30, 0.002, PAPER)
	_display(Vector3(_w * 0.5, _h + 0.24, _dp * 0.30), 0.50, 0.31, "SC_SLIDE", 0.05)
	rod(Vector3(_w * 0.5, _h, _dp * 0.26), Vector3(_w * 0.5, _h + 0.14, _dp * 0.26), 0.02, BLACK, 6)
	box(_w * 0.5 - 0.20, _w * 0.5 + 0.20, _h, _h + 0.02, _dp * 0.55, _dp * 0.55 + 0.14, BLACK)
	detail(false)


# ------------------------------------------------------------------ on the walls

func _sc_board() -> void:
	var chalk: bool = _opt("chalk", false)
	var smart: bool = _opt("smart", false)
	var f := OAKEN if chalk and Schools.is_old(_l.site) else STEEL
	box(0, _w, 0, _h, 0, 0.02, f)
	var n := roundi(_w / 1.2)
	var a := (_w - 0.02) / n
	var pic := rng.randi() % n if not smart else n / 2
	for q in n:
		var x0 := 0.01 + q * a + 0.006
		var x1 := x0 + a - 0.012
		if q == pic:
			var which: Array = _d.which
			print_front(x0, x1, 0.03, _h - 0.03, 0.025 if not smart else 0.045, _pic(which[rng.randi() % which.size()]))
			if smart:
				box(x0 - 0.02, x1 + 0.02, 0.01, _h - 0.01, 0.02, 0.042, PALE)
		else:
			front(x0, x1, 0.03, _h - 0.03, 0.022, Color(0.13, 0.27, 0.21, K.PAINT / 255.0) if chalk else Color(0.93, 0.94, 0.94, K.ENAMEL / 255.0))
	soft(0.05, _w - 0.05, -0.02, 0.01, 0.02, _dp, 0.006, f)
	detail(true)
	for q in 4:
		var x := lerpf(0.2, _w - 0.3, rng.randf())
		var c: Color = PAPER if chalk else _tone([RED, BLUE, GREEN, BLACK][q], K.PLASTIC)
		rod(Vector3(x, 0.018, _dp - 0.03), Vector3(x + (0.07 if chalk else 0.12), 0.018, _dp - 0.03), 0.008, c, 5)
	soft(_w * 0.5, _w * 0.5 + 0.13, 0.01, 0.045, _dp - 0.055, _dp - 0.01, 0.006, BLACK)
	if smart:
		# The projector on its arm.
		rod(Vector3(_w * 0.5, _h + 0.10, 0.0), Vector3(_w * 0.5, _h + 0.14, 0.62), 0.025, WHITE, 6)
		soft(_w * 0.5 - 0.16, _w * 0.5 + 0.16, _h + 0.04, _h + 0.16, 0.52, 0.80, 0.02, WHITE)
	detail(false)


func _sc_strip() -> void:
	var rows: Array = _d.rows
	var a := _w / rows.size()
	for q in rows.size():
		strip(q * a, (q + 1) * a, 0, _h, _dp, K.SC_STRIPS, int(rows[q]))


func _sc_pin() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.005, OAKEN if _dp > 0.025 else WHITE)
	print_front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, _pic(_d.which[0]))


## One picture of a print that has four.
func _sc_quarter() -> void:
	var qs: Array = _d.q
	var q: int = qs[rng.randi() % qs.size()]
	if _dp > 0.02:
		box(0, _w, 0, _h, 0, _dp - 0.004, STEEL)
	_corner_of(_d.which[0], 0.01, _w - 0.01, 0.01, _h - 0.01, _dp, q % 2, q / 2)


func _sc_flag() -> void:
	# On a pole that leans out from the wall.
	var a := Vector3(0.06, 0.06, 0.0)
	var b := Vector3(0.10, _h, _dp - 0.02)
	rod(a, b, 0.012, OAKEN, 6)
	_ball(b + Vector3(0, 0.02, 0.01), 0.022, BRASS)
	var hang := func(t: float) -> Vector3: return a.lerp(b, t)
	var s := shift
	shift = Vector2.ZERO
	# The blue field at the pole's tip, the stripes hang down in two folds.
	for q in 4:
		var t0 := 0.96 - q * 0.17
		var t1 := t0 - 0.17
		var p0: Vector3 = hang.call(t0)
		var p1: Vector3 = hang.call(t1)
		var drop := Vector3(0.0, -0.62, 0.03 * (1.0 if q % 2 else -1.0))
		var out := Vector3(0.13 * (q % 2), 0, 0)
		var out1 := Vector3(0.13 * ((q + 1) % 2), 0, 0)
		var n := (p1 + out1 - p0 - out).cross(drop).normalized()
		for w: float in [1.0, -1.0]:
			quad(p0 + out, p1 + out1, p1 + out1 + drop, p0 + out + drop, n * w, _pic("SC_FLAG"), Vector2(0, 1.0 - q * 0.25), Vector2(0, 0.75 - q * 0.25), Vector2(1, 0.75 - q * 0.25), Vector2(1, 1.0 - q * 0.25))
	shift = s


func _sc_map() -> void:
	rod(Vector3(0, _h, 0.045), Vector3(_w, _h, 0.045), 0.032, STEEL, 8)
	var row := rng.randi() % 2
	patch(0.04, _w - 0.04, 0.02, _h - 0.02, 0.05, _pic("SC_MAPS"), 0.0, 1.0, 0.5 - row * 0.5, 1.0 - row * 0.5)
	rod(Vector3(0.02, 0.02, 0.05), Vector3(_w - 0.02, 0.02, 0.05), 0.010, OAKEN, 5)
	detail(true)
	rod(Vector3(_w * 0.5, 0.02, 0.05), Vector3(_w * 0.5, -0.06, 0.05), 0.003, PAPER, 4)
	detail(false)


func _sc_clock() -> void:
	turned_out(_w * 0.5, _h * 0.5, 0.0, [Vector2(_w * 0.5, 0.0), Vector2(_w * 0.5, _dp - 0.01), Vector2(_w * 0.45, _dp), Vector2(_w * 0.44, _dp - 0.012), Vector2(0.0, _dp - 0.012)], 14, BLACK)
	_disc(_w * 0.5, _h * 0.5, _w * 0.44, _dp - 0.010, WHITE)
	detail(true)
	for q in 12:
		var a := TAU * q / 12.0
		var d := Vector2(cos(a), sin(a))
		_lines_of(Vector2(_w, _h) * 0.5 + d * _w * 0.34, Vector2(_w, _h) * 0.5 + d * _w * 0.40, 0.008, _dp - 0.008, 0.0, BLACK)
	# (Stopped at ten to three: nearly the bell.)
	_lines_of(Vector2(_w, _h) * 0.5, Vector2(_w, _h) * 0.5 + Vector2.from_angle(deg_to_rad(5.0)) * _w * 0.22, 0.014, _dp - 0.006, 0.0, BLACK)
	_lines_of(Vector2(_w, _h) * 0.5, Vector2(_w, _h) * 0.5 + Vector2.from_angle(deg_to_rad(150.0)) * _w * 0.34, 0.009, _dp - 0.004, 0.0, BLACK)
	detail(false)


func _sc_speaker() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.02, OAKEN if Schools.is_old(_l.site) else IVORY)
	box(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, _dp + 0.003, Color(0.34, 0.32, 0.29, K.PERFORATED / 255.0), FRONT)


func _sc_mascot() -> void:
	_emblem(_w * 0.5, _h * 0.5, minf(_w, _h) * 0.5, 0.006)


func _sc_name() -> void:
	_word(Schools.short_name(_l.site), _w * 0.5, 0.0, _h, _dp, _tone(Schools.against(_l.site, Color(0.88, 0.87, 0.83)), K.ENAMEL), _w, _dp - 0.005)


func _sc_banner() -> void:
	var flip := rng.randf() < 0.5
	var c := _team(K.VELVET) if not flip else _second(K.VELVET)
	var ink := _tone(Schools.against(_l.site, c), K.CLOTH)
	var pts := PackedVector2Array([Vector2(0, _h), Vector2(0, 0.18), Vector2(_w * 0.5, 0), Vector2(_w, 0.18), Vector2(_w, _h)])
	pts.reverse()
	_flat_shape(pts, _dp, c)
	rod(Vector3(-0.03, _h, _dp), Vector3(_w + 0.03, _h, _dp), 0.012, STEEL, 5)
	_word(["STATE", "REGION", "DISTRICT", "LEAGUE"][rng.randi() % 4], _w * 0.5, _h - 0.26, 0.13, _dp + 0.003, ink, _w - 0.12)
	_word("CHAMPS", _w * 0.5, _h - 0.44, 0.12, _dp + 0.003, ink, _w - 0.12)
	_word(str(rng.randi_range(1962, 2025)), _w * 0.5, 0.26, 0.24, _dp + 0.003, ink, _w - 0.16)
	_lines_of(Vector2(0.06, _h - 0.52), Vector2(_w - 0.06, _h - 0.52), 0.02, _dp + 0.003, 0.0, ink)


func _sc_wallmats() -> void:
	var n := maxi(1, roundi(_w / 0.6))
	for q in n:
		soft(_w * q / n + 0.004, _w * (q + 1) / n - 0.004, 0, _h, 0, _dp, 0.02, _team(K.LEATHER) if (q / 2 + int(_l.theme)) % 2 == 0 else _second(K.LEATHER))


func _sc_scoreboard() -> void:
	var sq := minf(_w * 0.62, _h)
	soft(0, _w, 0, _h, 0, _dp - 0.01, 0.02, _team())
	print_front(_w * 0.5 - sq * 0.5, _w * 0.5 + sq * 0.5, 0.03, _h - 0.03, _dp, _pic("SC_SCORE"))
	for s: float in [-1.0, 1.0]:
		_emblem(_w * 0.5 + s * (sq * 0.5 + (_w - sq) * 0.25), _h * 0.5, (_w - sq) * 0.22, _dp - 0.004, K.ENAMEL)


# ------------------------------------------------------------------ in the corridors

func _sc_lockers() -> void:
	var tiers: int = _d.tiers
	var n := maxi(1, roundi(_w / 0.31))
	var theme := int(_l.get("theme", 0))
	var c := _team(K.STEEL)
	if theme % 3 == 1:
		c = _tone([Color(0.62, 0.60, 0.54), Color(0.42, 0.50, 0.56), Color(0.70, 0.66, 0.54), Color(0.30, 0.42, 0.42)][theme / 3 % 4], K.STEEL)
	var other := _second(K.STEEL) if theme % 3 == 2 and _second().get_luminance() < 0.8 else c
	box(0, _w, 0.10, _h, 0, _dp - 0.022, c.darkened(0.12), ALL & ~BOTTOM)
	box(0.01, _w - 0.01, 0, 0.10, 0.02, _dp - 0.05, BLACK, SIDES)
	var a := _w / n
	for q in n:
		for r in tiers:
			var y0 := lerpf(0.11, _h - 0.01, float(r) / tiers) + 0.004
			var y1 := lerpf(0.11, _h - 0.01, float(r + 1) / tiers) - 0.004
			box(q * a + 0.005, (q + 1) * a - 0.005, y0, y1, _dp - 0.024, _dp - 0.004, c if (q / 3) % 2 == 0 else other, FRONT | LEFT | RIGHT | TOP)
	detail(true)
	for q in n:
		for r in tiers:
			var y0 := lerpf(0.11, _h - 0.01, float(r) / tiers)
			var y1 := lerpf(0.11, _h - 0.01, float(r + 1) / tiers)
			var m := (q + 0.5) * a
			for v in (3 if tiers < 3 else 2):
				box(m - 0.07, m + 0.07, y1 - 0.09 - v * 0.028, y1 - 0.08 - v * 0.028, _dp - 0.004, _dp - 0.002, BLACK, FRONT)
			box((q + 1) * a - 0.055, (q + 1) * a - 0.03, lerpf(y0, y1, 0.5), lerpf(y0, y1, 0.5) + minf(0.13, (y1 - y0) * 0.35), _dp - 0.004, _dp + 0.006, STEEL)
			if rng.randf() < 0.30:
				_ball(Vector3((q + 1) * a - 0.042, lerpf(y0, y1, 0.5) - 0.02, _dp + 0.008), 0.02, St.CHROME)       # a padlock
			elif rng.randf() < 0.12 and tiers == 1:
				box(m - 0.05, m + 0.05, y1 - 0.40, y1 - 0.28, _dp - 0.004, _dp - 0.001, _tone(St.pick(rng, BRIGHT), K.PLASTIC), FRONT)     # a sticker
	detail(false)


func _sc_teamlockers() -> void:
	var n := maxi(2, roundi(_w / 0.75))
	var a := _w / n
	box(0, _w, 0, _h, 0, 0.02, OAKEN)
	for q in n + 1:
		box(minf(q * a, _w - 0.03), minf(q * a, _w - 0.03) + 0.03, 0, _h, 0.02, _dp, OAKEN)
	for q in n:
		var x0 := q * a + 0.03
		var x1 := (q + 1) * a
		box(x0, x1, 0, 0.44, 0.02, _dp - 0.02, OAKEN, FRONT | TOP)
		soft(x0, x1, 0.44, 0.49, 0.03, _dp, 0.02, _team(K.LEATHER))
		box(x0, x1, _h - 0.34, _h - 0.31, 0.02, _dp - 0.06, OAKEN)
		box(x0, x1, _h - 0.03, _h, 0.02, _dp, OAKEN)
		rod(Vector3(x0, _h - 0.42, 0.24), Vector3(x1, _h - 0.42, 0.24), 0.012, St.CHROME, 5)
		if rng.randf() < 0.75:
			# A jersey with a number on it.
			var m := (x0 + x1) * 0.5
			var c := _team(K.CLOTH) if rng.randf() < 0.7 else _second(K.CLOTH)
			soft(m - 0.20, m + 0.20, _h - 1.05, _h - 0.45, 0.18, 0.28, 0.03, c)
			for s: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(m + s * 0.18, _h - 0.52, 0.23)), func(): soft(-0.08, 0.08, -0.22, 0.02, -0.04, 0.04, 0.02, c))
			_word(str(rng.randi_range(1, 89)), m, _h - 0.88, 0.24, 0.285, _tone(Schools.against(_l.site, c), K.CLOTH))
		if rng.randf() < 0.6:
			_football_helmet(Vector3((x0 + x1) * 0.5, _h - 0.18, 0.26))


func _football_helmet(p: Vector3) -> void:
	thing("sports_helmet")
	turned(p.x, p.z, [Vector2(0.11, p.y - 0.12), Vector2(0.135, p.y - 0.02), Vector2(0.11, p.y + 0.08), Vector2(0.0, p.y + 0.12)], 10, _team())
	box(p.x - 0.015, p.x + 0.015, p.y + 0.02, p.y + 0.125, p.z - 0.10, p.z + 0.10, _second())
	detail(true)
	for q in 3:
		bar([Vector3(p.x - 0.11, p.y - 0.05 - q * 0.03, p.z + 0.06), Vector3(p.x, p.y - 0.06 - q * 0.03, p.z + 0.18), Vector3(p.x + 0.11, p.y - 0.05 - q * 0.03, p.z + 0.06)], 0.007, GREY, 4)
	detail(false)
	done()


func _sc_plank() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.012, BIRCH)
	for x: float in [0.25, _w - 0.25]:
		rod(Vector3(x, 0, _dp * 0.5), Vector3(x, _h - 0.03, _dp * 0.5), 0.028, LEAD, 7)
		soft(x - 0.08, x + 0.08, 0, 0.012, _dp * 0.5 - 0.08, _dp * 0.5 + 0.08, 0.004, LEAD)


func _sc_waitbench() -> void:
	for x: float in [0.04, _w - 0.09]:
		box(x, x + 0.05, 0, 0.64, 0.06, _dp - 0.02, OAKEN)
		box(x, x + 0.05, 0.60, 0.64, 0.02, _dp, OAKEN)
	soft(0.03, _w - 0.03, 0.42, 0.46, 0.06, _dp - 0.02, 0.012, OAKEN)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.46, 0.09)), func():
		box(0.05, _w - 0.05, _h - 0.54, _h - 0.46, -0.01, 0.02, OAKEN)
		for q in 7:
			box(lerpf(0.12, _w - 0.18, q / 6.0), lerpf(0.12, _w - 0.18, q / 6.0) + 0.06, 0.0, _h - 0.54, 0.0, 0.014, OAKEN, SIDES))


func _sc_fountain() -> void:
	# A high one with a filler for bottles, and a low one.
	for q in 2:
		var x0 := q * (_w * 0.5) + 0.01
		var x1 := x0 + _w * 0.5 - 0.02
		var y := 0.42 - q * 0.14
		soft(x0, x1, y - 0.30, y, 0.0, _dp - 0.02, 0.03, STEEL)
		soft(x0 + 0.03, x1 - 0.03, y - 0.004, y + 0.002, 0.10, _dp - 0.06, 0.002, DARK_STEEL)
		detail(true)
		rod(Vector3(x1 - 0.10, y, 0.14), Vector3(x1 - 0.12, y + 0.05, 0.16), 0.012, St.CHROME, 6)
		soft((x0 + x1) * 0.5 - 0.06, (x0 + x1) * 0.5 + 0.06, y - 0.13, y - 0.08, _dp - 0.02, _dp, 0.006, BLUE)
		detail(false)
	soft(0.02, _w * 0.5 - 0.02, 0.44, _h, 0.0, 0.14, 0.02, PALE)
	box(0.08, _w * 0.5 - 0.08, 0.50, _h - 0.14, 0.139, 0.142, BLACK, FRONT)
	box(0.10, 0.20, _h - 0.10, _h - 0.05, 0.14, 0.144, GREEN, FRONT)


func _sc_cup(p: Vector3, h: float, col: Color) -> void:
	thing("trophy_cup")
	box(p.x - h * 0.16, p.x + h * 0.16, p.y, p.y + h * 0.22, p.z - h * 0.14, p.z + h * 0.14, DARK_WOOD, SIDES | TOP)
	turned(p.x, p.z, [Vector2(h * 0.04, p.y + h * 0.22), Vector2(h * 0.05, p.y + h * 0.45), Vector2(h * 0.16, p.y + h * 0.62), Vector2(h * 0.19, p.y + h * 0.88)], 8, col)
	detail(true)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(p.x + s * h * 0.17, p.y + h * 0.82, p.z), Vector3(p.x + s * h * 0.29, p.y + h * 0.76, p.z), Vector3(p.x + s * h * 0.12, p.y + h * 0.58, p.z)], h * 0.018, col, 4)
	_ball(Vector3(p.x, p.y + h * 0.94, p.z), h * 0.06, col)
	detail(false)
	done()


func _sc_trophies() -> void:
	var c := OAKEN
	box(0, _w, 0, 0.42, 0, _dp, c, ALL & ~BOTTOM)
	box(0, _w, _h - 0.10, _h, 0, _dp, c)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.42, _h - 0.10, 0, _dp, c)
	print_front(0.05, _w - 0.05, 0.42, _h - 0.10, 0.03, _pic("SC_TROPHIES"))
	var lo := 0.42
	for q in 3:
		var y := lerpf(lo, _h - 0.10, q / 3.0)
		if q > 0:
			box(0.05, _w - 0.05, y - 0.008, y, 0.03, _dp - 0.06, GLASS)
		for k in 3:
			if rng.randf() < 0.8:
				_sc_cup(Vector3(lerpf(0.22, _w - 0.22, (k + rng.randf_range(0.2, 0.8)) / 3.0), y, _dp * 0.62), rng.randf_range(0.26, 0.42), BRASS if rng.randf() < 0.75 else _tone(Color(0.80, 0.81, 0.84), K.ENAMEL))
	detail(true)
	for q in range(1, 3):
		box(_w * q / 3.0 - 0.01, _w * q / 3.0 + 0.01, 0.42, _h - 0.10, _dp - 0.02, _dp, STEEL, SIDES)
	_word("GO " + String(_l.site.t if String(_l.site.t) != "" else "TEAM"), _w * 0.5, 0.14, 0.15, _dp + 0.003, BRASS, _w - 0.3)
	detail(false)


func _sc_cubbies() -> void:
	box(0, _w, 0, _h, 0, 0.02, BIRCH)
	print_front(0.02, _w - 0.02, 0.02, _h - 0.02, 0.03, _pic("SC_BACKPACKS"))
	var n := 4
	for q in n + 1:
		var x := lerpf(0.0, _w - 0.025, float(q) / n)
		box(x, x + 0.025, 0, _h, 0.02, _dp, BIRCH, ALL & ~BACK)
	for y: float in [0.0, _h * 0.24, _h * 0.72, _h - 0.025]:
		box(0.02, _w - 0.02, y, y + 0.025, 0.02, _dp - (0.0 if y > 0.1 and y < 1.0 else 0.03), BIRCH, FRONT | TOP | BOTTOM)
	for q in n:
		var x := lerpf(0.0, _w, (q + 0.5) / n)
		if rng.randf() < 0.55:
			var c := _tone(St.pick(rng, BRIGHT), K.CLOTH)
			thing("backpack")
			soft(x - 0.13, x + 0.13, _h * 0.28, _h * 0.60, 0.08, 0.30, 0.05, c)
			soft(x - 0.09, x + 0.09, _h * 0.29, _h * 0.42, 0.28, 0.35, 0.03, c.darkened(0.15))
			done()
		if rng.randf() < 0.5:
			thing("lunch_box")
			soft(x - 0.13, x + 0.13, _h * 0.745, _h * 0.92, 0.08, _dp - 0.05, 0.02, _tone(BRIGHT[(q + 2) % 6], K.PLASTIC))
			done()


# ------------------------------------------------------------------ for the little ones

func _sc_lowshelf() -> void:
	box(0, _w, 0, _h, 0, 0.02, BIRCH)
	var n := 3
	for q in n + 1:
		var x := lerpf(0.0, _w - 0.025, float(q) / n)
		box(x, x + 0.025, 0, _h, 0.02, _dp, BIRCH, ALL & ~BACK)
	for y: float in [0.03, _h * 0.5, _h - 0.025]:
		box(0.02, _w - 0.02, y, y + 0.025, 0.02, _dp - 0.01, BIRCH, FRONT | TOP)
	for q in n:
		for r in 2:
			var x0 := lerpf(0.0, _w, float(q) / n) + 0.05
			var x1 := lerpf(0.0, _w, float(q + 1) / n) - 0.03
			var y := 0.055 if r == 0 else _h * 0.5 + 0.025
			var what := rng.randi() % 4
			thing(["toy_bin", "toy_bin", "few_books", "play_ball"][what])
			match what:
				0, 1: soft(x0, x1, y, y + 0.17, 0.05, _dp - 0.01, 0.02, _tone(St.pick(rng, BRIGHT), K.PLASTIC))
				2:
					for k in 4:
						soft(x0 + k * 0.07, x0 + k * 0.07 + 0.06, y, y + 0.06 + 0.05 * (k % 3), 0.10, 0.22, 0.004, _tone(BRIGHT[(k + q) % 6], K.PAINT))
				_: _ball(Vector3((x0 + x1) * 0.5, y + 0.10, _dp * 0.5), 0.10, _tone(St.pick(rng, BRIGHT), K.PLASTIC))
			done()
	if rng.randf() < 0.5:
		_bear(Vector3(_w * 0.3, _h, _dp * 0.45), 0.28)
	else:
		_vase(Vector3(_w * 0.7, _h, _dp * 0.45))


func _sc_bookbin() -> void:
	# Three steps with the covers to the front.
	box(0, 0.025, 0, _h, 0, _dp, BIRCH)
	box(_w - 0.025, _w, 0, _h, 0, _dp, BIRCH)
	box(0.025, _w - 0.025, 0, _h, 0, 0.02, BIRCH)
	for q in 3:
		var y0 := 0.06 + q * (_h - 0.08) / 3.0
		var y1 := y0 + (_h - 0.10) / 3.0
		var z := lerpf(_dp - 0.02, 0.12, q / 2.0)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, y0, z - 0.03)), func():
			var since := _b.v.size()
			patch(0.03, _w - 0.03, 0.0, y1 - y0, 0.0, _pic("SC_COVERS"), 0.0, 1.0, 1.0 - (q + 1) / 3.0, 1.0 - q / 3.0)
			goods("picture_books", since, 0.03, _w - 0.03, 0, 1.0 / (_w - 0.06)))
		box(0.025, _w - 0.025, y0 - 0.02, y0 + 0.05, z - 0.01, z + 0.01, BIRCH)


func _sc_rug() -> void:
	print_top(0, _w, 0, _dp, _h, _pic("SC_RUG"))
	box(0, _w, 0, _h, 0, _dp, _tone(BRIGHT[1], K.CLOTH), SIDES)


func _sc_easel() -> void:
	for s: float in [0.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, PI * s), Vector3(_w * s, 0, _dp * s)), func():
			inside(Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, 0, _dp - 0.03)), func():
				for x: float in [0.02, _w - 0.05]:
					box(x, x + 0.03, 0, _h, -0.02, 0.0, BIRCH)
				box(0.03, _w - 0.03, _h * 0.42, _h * 0.98, 0.0, 0.012, WHITE)
				if s == 0.0:
					var col := rng.randi() % 3
					patch(0.08, _w - 0.08, _h * 0.46, _h * 0.94, 0.016, _pic("SC_PAINTINGS"), col / 3.0 + 0.02, (col + 1) / 3.0 - 0.02, 0.68, 0.98)
				soft(0.02, _w - 0.02, _h * 0.36, _h * 0.42, 0.0, 0.10, 0.01, BIRCH)
				for q in 4:
					turned(lerpf(0.12, _w - 0.12, q / 3.0), 0.055, [Vector2(0.034, _h * 0.40), Vector2(0.036, _h * 0.46), Vector2(0.0, _h * 0.455)], 7, _tone(BRIGHT[q], K.PLASTIC))))


func _sc_playkitchen() -> void:
	var c := _tone(Color(0.86, 0.74, 0.54), K.MAPLE)
	box(0, _w, 0, 0.54, 0, _dp - 0.02, c, ALL & ~BOTTOM)
	box(0, _w, 0.54, _h, 0, 0.03, _tone(Color(0.94, 0.52, 0.42), K.PAINT))
	soft(0.03, _w * 0.48, 0.06, 0.48, _dp - 0.02, _dp, 0.008, WHITE)
	box(0.09, _w * 0.42, 0.18, 0.40, _dp, _dp + 0.003, BLACK, FRONT)
	soft(_w * 0.52, _w - 0.03, 0.06, 0.48, _dp - 0.02, _dp, 0.008, _tone(BRIGHT[1].lightened(0.3), K.PAINT))
	for q in 4:
		_disc_top(_w * 0.13 + (q % 2) * 0.18, _dp * 0.3 + (q / 2) * 0.16, 0.065, 0.543, BLACK)
	soft(_w * 0.60, _w * 0.88, 0.535, 0.545, 0.08, _dp - 0.09, 0.004, STEEL)
	rod(Vector3(_w * 0.74, 0.54, 0.05), Vector3(_w * 0.74, 0.70, 0.06), 0.014, St.CHROME, 6)
	box(0.04, _w - 0.04, 0.80, 0.82, 0.03, 0.18, c)
	turned(_w * 0.16, _dp * 0.32, [Vector2(0.07, 0.545), Vector2(0.075, 0.62), Vector2(0.0, 0.625)], 9, RED)
	for q in 3:
		_ball(Vector3(_w * (0.25 + 0.22 * q), 0.86, 0.11), 0.045, _tone(BRIGHT[[0, 2, 3][q]], K.PLASTIC))


func _disc_top(x: float, z: float, r: float, y: float, col: Color) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, y, z)), func(): _disc(0, 0, r, 0.0, col, 10))


func _sc_beanbag() -> void:
	var c := _tone(St.pick(rng, BRIGHT), K.CORDUROY)
	turned(_w * 0.5, _dp * 0.52, [Vector2(_w * 0.40, 0.0), Vector2(_w * 0.50, 0.14), Vector2(_w * 0.44, 0.32), Vector2(_w * 0.24, 0.42), Vector2(0.0, 0.36)], 10, c)
	turned(_w * 0.5, _dp * 0.30, [Vector2(_w * 0.32, 0.20), Vector2(_w * 0.30, _h * 0.76), Vector2(_w * 0.14, _h * 0.96), Vector2(0.0, _h)], 9, c, 1.0, 0.62)


func _sc_blocks() -> void:
	for q in 12:
		var a := rng.randf_range(0.06, _w - 0.22)
		var b := rng.randf_range(0.04, _dp - 0.18)
		var y := 0.0 if q < 8 else 0.10
		var c := _tone(BRIGHT[q % 6], K.PAINT) if q % 2 else BIRCH
		thing("toy_block")
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * 1.5), Vector3(a + 0.08, y, b + 0.07)), func(): soft(-0.07, 0.07 + 0.07 * (q % 2), 0, 0.10, -0.05, 0.05, 0.006, c))
		done()
	for q in 4:
		thing("toy_block")
		soft(_w * 0.5 - 0.06, _w * 0.5 + 0.06, 0.2 + q * 0.08, 0.28 + q * 0.08, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, 0.006, _tone(BRIGHT[(q * 2 + 1) % 6], K.PAINT))
		done()
		if 0.36 + q * 0.08 > _h:
			break


# ------------------------------------------------------------------ computers and science

func _sc_laptopcart() -> void:
	_casters(0.07, 0.055)
	soft(0, _w, 0.11, _h - 0.03, 0, _dp - 0.03, 0.02, PALE)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.012, GREY)
	for q in 2:
		var x0 := q * _w * 0.5 + 0.015
		soft(x0, x0 + _w * 0.5 - 0.03, 0.14, _h - 0.05, _dp - 0.03, _dp - 0.012, 0.008, _team())
		detail(true)
		for k in 6:
			box(x0 + 0.08, x0 + _w * 0.5 - 0.11, 0.24 + k * 0.03, 0.25 + k * 0.03, _dp - 0.012, _dp - 0.010, BLACK, FRONT)
		detail(false)
	rod(Vector3(0.02, _h - 0.12, _dp + 0.01), Vector3(_w * 0.4, _h - 0.12, _dp + 0.01), 0.012, St.CHROME, 5)
	detail(true)
	soft(_w * 0.2, _w * 0.2 + 0.32, _h, _h + 0.022, 0.12, 0.34, 0.005, GREY)
	_cable(Vector3(_w - 0.05, 0.4, 0.02), Vector3(_w + 0.02, 0.02, 0.1), 0.05)
	detail(false)


func _sc_pctable() -> void:
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, DESK)
	for x: float in [0.03, _w - 0.06]:
		box(x, x + 0.03, 0, _h - 0.03, 0.06, _dp - 0.10, GREY)
	box(0.06, _w - 0.06, 0.34, _h - 0.03, 0.05, 0.07, GREY)
	for q in 2:
		var m := _w * (0.26 + 0.48 * q)
		soft(m - 0.10, m + 0.10, _h, _h + 0.015, 0.10, 0.28, 0.006, BLACK)
		rod(Vector3(m, _h, 0.18), Vector3(m, _h + 0.18, 0.18), 0.018, BLACK, 6)
		soft(m - 0.27, m + 0.27, _h + 0.09, _h + 0.43, 0.19, 0.23, 0.012, BLACK)
		_corner_of("SC_SCREENS", m - 0.255, m + 0.255, _h + 0.11, _h + 0.415, 0.232, rng.randi() % 2, rng.randi() % 2)
		detail(true)
		box(m - 0.21, m + 0.21, _h, _h + 0.02, 0.38, 0.52, BLACK)
		box(m - 0.20, m + 0.20, _h + 0.02, _h + 0.021, 0.385, 0.515, print_of(K.KEYBOARD), TOP)
		soft(m + 0.25, m + 0.31, _h, _h + 0.03, 0.40, 0.50, 0.012, BLACK)
		detail(false)


func _flask(p: Vector3, h: float, col: Color) -> void:
	thing("flask")
	turned(p.x, p.z, [Vector2(h * 0.40, p.y), Vector2(h * 0.42, p.y + h * 0.10), Vector2(h * 0.13, p.y + h * 0.66), Vector2(h * 0.12, p.y + h * 0.95), Vector2(h * 0.16, p.y + h)], 8, CLEAR)
	turned(p.x, p.z, [Vector2(h * 0.43, p.y + h * 0.01), Vector2(h * 0.32, p.y + h * 0.34), Vector2(0.0, p.y + h * 0.34)], 8, col)
	done()


func _sc_tubes(p: Vector3) -> void:
	thing("test_tubes")
	box(p.x - 0.12, p.x + 0.12, p.y, p.y + 0.09, p.z - 0.03, p.z + 0.03, BIRCH)
	for q in 5:
		turned(p.x - 0.09 + q * 0.045, p.z, [Vector2(0.012, p.y + 0.05), Vector2(0.012, p.y + 0.17)], 6, _tone(BRIGHT[q], K.ENAMEL))
	done()


func _burner(p: Vector3) -> void:
	thing("bunsen_burner")
	turned(p.x, p.z, [Vector2(0.05, p.y), Vector2(0.045, p.y + 0.02), Vector2(0.012, p.y + 0.03), Vector2(0.012, p.y + 0.15)], 8, BRASS)
	done()


func _gas_taps(x: float, y: float, z: float) -> void:
	turned(x, z, [Vector2(0.03, y), Vector2(0.018, y + 0.02), Vector2(0.016, y + 0.12), Vector2(0.0, y + 0.13)], 7, St.CHROME)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(x, y + 0.09, z), Vector3(x + s * 0.10, y + 0.09, z), 0.009, St.CHROME, 5)
		box(x + s * 0.05 - 0.008, x + s * 0.05 + 0.008, y + 0.10, y + 0.14, z - 0.012, z + 0.012, YELLOW)


func _lab_top(x0: float, x1: float, z0: float, z1: float) -> void:
	soft(x0, x1, _h - 0.035, _h, z0, z1, 0.006, SLATE)


## A small sink of black stone with a goose neck.
func _lab_sink(x: float, z: float) -> void:
	box(x - 0.18, x + 0.18, _h, _h + 0.012, z - 0.14, z + 0.14, BLACK, SIDES)
	box(x - 0.15, x + 0.15, _h + 0.001, _h + 0.003, z - 0.11, z + 0.11, LEAD, TOP)
	bar([Vector3(x, _h, z - 0.16), Vector3(x, _h + 0.26, z - 0.16), Vector3(x, _h + 0.30, z - 0.08), Vector3(x, _h + 0.24, z - 0.02)], 0.011, St.CHROME, 6)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(x + s * 0.06, _h, z - 0.16), Vector3(x + s * 0.06, _h + 0.05, z - 0.16), 0.014, BLUE if s < 0.0 else RED, 6)


func _sc_labtable() -> void:
	# For four, the sink and the gas in the middle.
	var c := BIRCH if int(_l.theme) % 2 else _tone(Color(0.50, 0.58, 0.62), K.STEEL)
	box(0.10, _w - 0.10, 0.08, _h - 0.035, 0.20, _dp - 0.20, c, SIDES)
	box(0.13, _w - 0.13, 0, 0.08, 0.24, _dp - 0.24, BLACK, SIDES)
	_lab_top(0, _w, 0, _dp)
	detail(true)
	for s: float in [0.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, PI * s), Vector3(_w * s, 0, _dp * s)), func():
			for q in 4:
				var a := lerpf(0.12, _w - 0.12, q / 4.0) + 0.01
				var b := lerpf(0.12, _w - 0.12, (q + 1) / 4.0) - 0.01
				box(a, b, 0.11, _h * 0.68, _dp - 0.20, _dp - 0.185, c.lightened(0.06), FRONT | SIDES)
				box(a, b, _h * 0.71, _h - 0.05, _dp - 0.20, _dp - 0.185, c.lightened(0.06), FRONT | SIDES)
				box((a + b) * 0.5 - 0.05, (a + b) * 0.5 + 0.05, _h * 0.80, _h * 0.82, _dp - 0.185, _dp - 0.17, STEEL))
	detail(false)
	_lab_sink(_w * 0.5, _dp * 0.55)
	for s: float in [-1.0, 1.0]:
		_gas_taps(_w * 0.5 + s * _w * 0.26, _h, _dp * 0.5)
	detail(true)
	for q in 4:
		var p := Vector3(_w * (0.17 + 0.66 * (q % 2)), _h, _dp * (0.24 if q < 2 else 0.76))
		match rng.randi() % 6:
			0: _flask(p, 0.17, _tone(St.pick(rng, BRIGHT), K.ENAMEL))
			1: _sc_tubes(p)
			2: _burner(p)
			3: _sc_scope(p)
			_: box(p.x - 0.1, p.x + 0.1, _h, _h + 0.003, p.z - 0.13, p.z + 0.13, PAPER, TOP)
	detail(false)


func _sc_scope(p: Vector3) -> void:
	thing("microscope")
	soft(p.x - 0.07, p.x + 0.07, p.y, p.y + 0.03, p.z - 0.10, p.z + 0.10, 0.01, WHITE)
	soft(p.x - 0.025, p.x + 0.025, p.y + 0.02, p.y + 0.28, p.z - 0.09, p.z - 0.04, 0.012, WHITE)
	box(p.x - 0.06, p.x + 0.06, p.y + 0.12, p.y + 0.13, p.z - 0.06, p.z + 0.07, BLACK)
	rod(Vector3(p.x, p.y + 0.16, p.z + 0.01), Vector3(p.x, p.y + 0.36, p.z + 0.06), 0.020, BLACK, 7)
	done()


func _sc_labwall() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, BIRCH if int(_l.theme) % 2 else _tone(Color(0.50, 0.58, 0.62), K.STEEL), maxi(2, roundi(_w / 0.55)))
	_lab_top(0, _w, 0, _dp)
	box(0, _w, _h, _h + 0.10, 0, 0.02, SLATE)
	_lab_sink(_w * 0.25, _dp * 0.55)
	_gas_taps(_w * 0.55, _h, _dp * 0.3)
	detail(true)
	_flask(Vector3(_w * 0.70, _h, _dp * 0.45), 0.20, _tone(BRIGHT[3], K.ENAMEL))
	_flask(Vector3(_w * 0.80, _h, _dp * 0.35), 0.15, _tone(BRIGHT[0], K.ENAMEL))
	_sc_scope(Vector3(_w * 0.92, _h, _dp * 0.45))
	detail(false)


func _sc_demobench() -> void:
	var c := BIRCH if int(_l.theme) % 2 else _tone(Color(0.50, 0.58, 0.62), K.STEEL)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w, 0, _dp)), func(): _cabinet(0, _w, _h - 0.03, _dp - 0.04, c, 4))
	_lab_top(-0.02, _w + 0.02, -0.02, _dp + 0.02)
	_lab_sink(_w * 0.86, _dp * 0.55)
	_gas_taps(_w * 0.62, _h, _dp * 0.3)
	# A tripod with something boiling on it.
	var p := Vector3(_w * 0.30, _h, _dp * 0.5)
	_burner(p)
	for q in 3:
		var a := TAU * q / 3.0
		rod(p + Vector3(cos(a) * 0.09, 0, sin(a) * 0.09), p + Vector3(cos(a) * 0.06, 0.18, sin(a) * 0.06), 0.006, LEAD, 4)
	_flask(p + Vector3(0, 0.185, 0), 0.16, _tone(BRIGHT[3], K.ENAMEL))
	_sc_tubes(Vector3(_w * 0.46, _h, _dp * 0.6))
	detail(true)
	soft(_w * 0.08, _w * 0.08 + 0.22, _h, _h + 0.05, _dp * 0.3, _dp * 0.3 + 0.28, 0.004, _tone(BRIGHT[1], K.CARDBOARD))
	detail(false)


func _sc_chemcab() -> void:
	box(0, _w, 0.06, _h, 0, _dp - 0.02, YELLOW, ALL)
	box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES)
	for q in 2:
		soft(q * _w * 0.5 + 0.01, (q + 1) * _w * 0.5 - 0.01, 0.09, _h - 0.03, _dp - 0.02, _dp, 0.006, YELLOW)
	box(0.10, _w - 0.10, _h - 0.42, _h - 0.18, _dp, _dp + 0.003, RED, FRONT)
	_word("FLAMMABLE", _w * 0.5, _h - 0.34, 0.09, _dp + 0.006, WHITE, _w - 0.28)
	detail(true)
	box(_w * 0.5 - 0.05, _w * 0.5 - 0.02, _h * 0.42, _h * 0.52, _dp, _dp + 0.03, BLACK)
	detail(false)


func _sc_fumehood() -> void:
	_cabinet(0, _w, 0.86, _dp - 0.06, PALE, 3)
	soft(0, _w, 0.86, 0.90, 0, _dp, 0.006, SLATE)
	box(0, _w, 0.90, _h, 0, 0.03, PALE)
	for x: float in [0.0, _w - 0.10]:
		box(x, x + 0.10, 0.90, _h, 0.03, _dp - 0.04, PALE)
	box(0.10, _w - 0.10, 1.78, _h, 0.03, _dp - 0.04, PALE)
	box(0.10, _w - 0.10, 1.32, 1.80, _dp - 0.12, _dp - 0.11, GLASS, FRONT)
	box(0.10, _w - 0.10, 1.30, 1.33, _dp - 0.13, _dp - 0.08, STEEL)
	box(0.12, _w - 0.12, 1.70, 1.74, 0.10, 0.16, LIT)
	_flask(Vector3(_w * 0.35, 0.90, _dp * 0.45), 0.20, _tone(BRIGHT[4], K.ENAMEL))
	_burner(Vector3(_w * 0.62, 0.90, _dp * 0.4))
	detail(true)
	_word("KEEP SASH DOWN", _w * 0.5, 2.0, 0.05, _dp - 0.036, ALARM, _w * 0.5)
	detail(false)


func _sc_shower() -> void:
	rod(Vector3(_w * 0.5, 0, 0.06), Vector3(_w * 0.5, _h, 0.06), 0.022, YELLOW, 7)
	soft(_w * 0.5 - 0.12, _w * 0.5 + 0.12, 0, 0.012, 0.0, 0.18, 0.004, YELLOW)
	rod(Vector3(_w * 0.5, _h - 0.02, 0.06), Vector3(_w * 0.5, _h - 0.02, _dp - 0.20), 0.018, YELLOW, 7)
	turned(_w * 0.5, _dp - 0.20, [Vector2(0.10, _h - 0.14), Vector2(0.03, _h - 0.03)], 10, YELLOW)
	turned(_w * 0.5, 0.26, [Vector2(0.05, 0.86), Vector2(0.15, 0.94), Vector2(0.14, 0.95), Vector2(0.0, 0.90)], 10, YELLOW)
	rod(Vector3(_w * 0.5, 0.88, 0.06), Vector3(_w * 0.5, 0.88, 0.24), 0.018, YELLOW, 6)
	detail(true)
	rod(Vector3(_w * 0.5 + 0.14, _h - 0.02, 0.30), Vector3(_w * 0.5 + 0.14, _h - 0.62, 0.30), 0.005, STEEL, 4)
	bar([Vector3(_w * 0.5 + 0.14, _h - 0.62, 0.30), Vector3(_w * 0.5 + 0.06, _h - 0.74, 0.30), Vector3(_w * 0.5 + 0.22, _h - 0.74, 0.30), Vector3(_w * 0.5 + 0.14, _h - 0.62, 0.30)], 0.007, STEEL, 4)
	detail(false)
	box(_w * 0.5 - 0.14, _w * 0.5 + 0.14, 1.40, 1.62, 0.088, 0.092, GREEN, FRONT)
	_word("EYE WASH", _w * 0.5, 1.47, 0.07, 0.096, WHITE, 0.24)


func _sc_labstool() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(0.165, _h - 0.03), Vector2(0.17, _h - 0.01), Vector2(0.15, _h), Vector2(0.0, _h)], 10, BIRCH)
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		rod(Vector3(c.x + cos(a) * 0.17, 0, c.y + sin(a) * 0.17), Vector3(c.x + cos(a) * 0.12, _h - 0.02, c.y + sin(a) * 0.12), 0.011, GREY, 5)
	detail(true)
	turned(c.x, c.y, [Vector2(0.150, 0.22), Vector2(0.150, 0.24)], 10, GREY)
	detail(false)


func _sc_terrarium() -> void:
	box(0, _w, 0, 0.70, 0, _dp, BIRCH, ALL & ~BOTTOM)
	for q in 2:
		soft(q * _w * 0.5 + 0.01, (q + 1) * _w * 0.5 - 0.01, 0.04, 0.66, _dp, _dp + 0.015, 0.005, BIRCH)
	box(0.05, _w - 0.05, 0.70, 0.76, 0.03, _dp - 0.03, Color(0.52, 0.38, 0.25, K.CORK / 255.0), SIDES | TOP)
	box(0.05, _w - 0.05, 0.76, _h - 0.05, 0.03, 0.035, _tone(Color(0.44, 0.62, 0.42), K.PAINT), FRONT)
	for p in [Vector2(0.05, 0.03), Vector2(_w - 0.05, 0.03), Vector2(0.05, _dp - 0.03), Vector2(_w - 0.05, _dp - 0.03)]:
		rod(Vector3(p.x, 0.70, p.y), Vector3(p.x, _h - 0.04, p.y), 0.008, BLACK, 4)
	soft(0.03, _w - 0.03, _h - 0.05, _h, 0.01, _dp - 0.01, 0.01, BLACK)
	# A log, a stone, and a turtle.
	rod(Vector3(_w * 0.2, 0.80, _dp * 0.4), Vector3(_w * 0.55, 0.82, _dp * 0.5), 0.05, DARK_WOOD, 7)
	_ball(Vector3(_w * 0.80, 0.79, _dp * 0.45), 0.07, CINDER)
	turned(_w * 0.66, _dp * 0.66, [Vector2(0.075, 0.77), Vector2(0.07, 0.80), Vector2(0.0, 0.83)], 8, _tone(Color(0.30, 0.44, 0.22), K.PEBBLED))
	_ball(Vector3(_w * 0.66 + 0.09, 0.785, _dp * 0.68), 0.022, _tone(Color(0.50, 0.60, 0.30), K.PLASTIC))


# ------------------------------------------------------------------ art and music

func _sc_arttable() -> void:
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, _tone(Color(0.70, 0.56, 0.40), K.CHIPPED))
	for p in _corners(0.08):
		box(p.x - 0.04, p.x + 0.04, 0, _h - 0.05, p.y - 0.04, p.y + 0.04, BIRCH, SIDES)
	box(0.10, _w - 0.10, _h - 0.16, _h - 0.05, 0.10, _dp - 0.10, BIRCH, SIDES)
	detail(true)
	# Spilled paint, jars with brushes, sheets half done.
	for q in 7:
		_disc_top(rng.randf_range(0.1, _w - 0.1), rng.randf_range(0.1, _dp - 0.1), rng.randf_range(0.02, 0.07), _h + 0.001 + q * 0.0003, _tone(BRIGHT[q % 6], K.PAINT))
	for q in 3:
		var p := Vector3(_w * (0.22 + 0.27 * q), _h, _dp * rng.randf_range(0.4, 0.6))
		thing("paint_jar")
		turned(p.x, p.z, [Vector2(0.04, p.y), Vector2(0.045, p.y + 0.10)], 8, _tone(BRIGHT[(q * 2) % 6], K.ENAMEL))
		for k in 3:
			rod(p + Vector3(0, 0.03, 0), p + Vector3(0.03 * (k - 1), 0.21, 0.02 * (k % 2)), 0.005, BIRCH, 4)
		done()
	for q in 2:
		var a := Vector2(_w * (0.12 + 0.5 * q), _dp * (0.10 + 0.55 * q))
		var row := rng.randi() % 3
		var s := shift
		shift = Vector2.ZERO
		quad(Vector3(a.x, _h + 0.004, a.y), Vector3(a.x + 0.42, _h + 0.004, a.y), Vector3(a.x + 0.42, _h + 0.004, a.y + 0.32), Vector3(a.x, _h + 0.004, a.y + 0.32), Vector3.UP, _pic("SC_PAINTINGS"),
			Vector2(row / 3.0 + 0.02, 0.98), Vector2(row / 3.0 + 0.31, 0.98), Vector2(row / 3.0 + 0.31, 0.69), Vector2(row / 3.0 + 0.02, 0.69))
		shift = s
	detail(false)


func _sc_kiln() -> void:
	for p in _corners(0.12):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, 0.22, p.y), 0.018, LEAD, 5)
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(_w * 0.44, 0.20), Vector2(_w * 0.46, 0.22), Vector2(_w * 0.46, 0.86), Vector2(_w * 0.44, 0.88), Vector2(_w * 0.46, 0.89), Vector2(_w * 0.46, _h - 0.02), Vector2(_w * 0.42, _h), Vector2(0.0, _h)], 8, STEEL)
	soft(_w * 0.5 - 0.11, _w * 0.5 + 0.11, 0.34, 0.74, _dp - 0.10, _dp, 0.012, LEAD)
	detail(true)
	for q in 3:
		turned_out(_w * 0.5, 0.42 + q * 0.11, _dp, [Vector2(0.028, 0.0), Vector2(0.024, 0.02), Vector2(0.0, 0.022)], 8, BLACK)
	_word("HOT", _w * 0.5, 0.78, 0.06, _dp - 0.02, ALARM)
	detail(false)


func _sc_wheel() -> void:
	soft(0.04, _w - 0.04, 0.10, 0.44, 0.02, 0.60, 0.03, _tone(Color(0.30, 0.50, 0.62), K.PLASTIC))
	soft(0.0, _w, 0.42, 0.56, 0.0, 0.64, 0.05, IVORY)
	turned(_w * 0.5, 0.32, [Vector2(0.17, 0.555), Vector2(0.17, 0.575), Vector2(0.0, 0.575)], 12, STEEL)
	turned(_w * 0.5, 0.32, [Vector2(0.055, 0.575), Vector2(0.09, 0.64), Vector2(0.07, _h + 0.06), Vector2(0.055, _h + 0.05), Vector2(0.0, 0.62)], 10, _tone(Color(0.62, 0.42, 0.32), K.PLASTIC))
	turned(_w * 0.5, _dp - 0.20, [Vector2(0.17, 0.44), Vector2(0.175, 0.47), Vector2(0.0, 0.47)], 10, _tone(BRIGHT[0], K.LEATHER))
	for q in 3:
		var a := TAU * q / 3.0 + 0.5
		rod(Vector3(_w * 0.5 + cos(a) * 0.17, 0, _dp - 0.20 + sin(a) * 0.17), Vector3(_w * 0.5 + cos(a) * 0.08, 0.45, _dp - 0.20 + sin(a) * 0.08), 0.013, GREY, 5)
	soft(_w * 0.12, _w * 0.30, 0.0, 0.10, 0.44, 0.72, 0.02, BLACK)


func _sc_dryrack() -> void:
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.05, p.y), Vector3(p.x, _h, p.y), 0.012, LEAD, 5)
	_casters(0.03, 0.03)
	var n := 12
	for q in n:
		var y := lerpf(0.12, _h - 0.03, float(q) / (n - 1))
		box(0.02, _w - 0.02, y, y + 0.006, 0.02, _dp - 0.02, WIRE, TOP | BOTTOM | FRONT)
		if rng.randf() < 0.6:
			box(0.06, _w - 0.10, y + 0.007, y + 0.010, 0.05, _dp - 0.01, _tone(St.pick(rng, BRIGHT), K.PLASTIC).lightened(rng.randf_range(0.0, 0.5)), TOP | FRONT)


func _sc_sinkcab() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, BIRCH, maxi(2, roundi(_w / 0.5)))
	soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, _tone(Color(0.70, 0.70, 0.68), K.FORMICA))
	box(0, _w, _h, _h + 0.10, 0, 0.02, _tone(Color(0.70, 0.70, 0.68), K.FORMICA))
	for q in (2 if _w > 1.5 else 1):
		var x := _w * (0.28 + 0.34 * q)
		soft(x - 0.22, x + 0.22, _h - 0.005, _h + 0.006, 0.12, _dp - 0.08, 0.005, STEEL)
		box(x - 0.18, x + 0.18, _h + 0.006, _h + 0.007, 0.16, _dp - 0.12, DARK_STEEL, TOP)
		bar([Vector3(x, _h, 0.09), Vector3(x, _h + 0.24, 0.09), Vector3(x, _h + 0.26, 0.18), Vector3(x, _h + 0.20, 0.22)], 0.012, St.CHROME, 6)
	detail(true)
	soft(_w - 0.30, _w - 0.05, _h, _h + 0.12, 0.10, 0.24, 0.01, WHITE)
	turned(_w * 0.10, _dp * 0.4, [Vector2(0.03, _h), Vector2(0.03, _h + 0.12), Vector2(0.01, _h + 0.16)], 7, _tone(BRIGHT[3], K.PLASTIC))
	detail(false)


## The chair looks to the back, the stand between it and the conductor.
func _sc_musicchair() -> void:
	_pupil_chair(_w * 0.5, _dp - 0.25, 0.46, _tone(Color(0.14, 0.14, 0.15), K.PLASTIC))
	var x := _w * 0.5 + 0.02
	for q in 3:
		var a := TAU * q / 3.0 + 0.5
		rod(Vector3(x, 0.10, 0.22), Vector3(x + cos(a) * 0.18, 0.005, 0.22 + sin(a) * 0.18), 0.009, BLACK, 4)
	rod(Vector3(x, 0.08, 0.22), Vector3(x, 0.86, 0.22), 0.011, BLACK, 5)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(x, 0.84, 0.24)), func():
		soft(-0.25, 0.25, 0.0, 0.32, -0.01, 0.0, 0.004, BLACK)
		box(-0.25, 0.25, 0.0, 0.012, 0.0, 0.05, BLACK)
		box(-0.21, 0.21, 0.02, 0.29, 0.001, 0.004, PAPER, FRONT)
		detail(true)
		for q in 6:
			box(-0.19, -0.01, 0.06 + q * 0.036, 0.063 + q * 0.036, 0.004, 0.005, BLACK, FRONT)
			box(0.01, 0.19, 0.06 + q * 0.036, 0.063 + q * 0.036, 0.004, 0.005, BLACK, FRONT)
		detail(false))


func _sc_podium() -> void:
	soft(0, _w, 0, 0.20, 0, _dp, 0.012, _tone(Color(0.28, 0.29, 0.32), K.PANEL_CLOTH))
	rod(Vector3(_w * 0.5, 0.20, _dp - 0.18), Vector3(_w * 0.5, 0.98, _dp - 0.18), 0.016, BLACK, 6)
	soft(_w * 0.5 - 0.16, _w * 0.5 + 0.16, 0.20, 0.22, _dp - 0.34, _dp - 0.02, 0.006, BLACK)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(_w * 0.5, 0.98, _dp - 0.22)), func():
		soft(-0.34, 0.34, 0.0, 0.40, -0.01, 0.0, 0.004, BLACK)
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.012)), func(): front(-0.30, 0.30, 0.03, 0.34, 0.0, PAPER)))


func _sc_timpani() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(0.0, 0.26), Vector2(_w * 0.30, 0.34), Vector2(_w * 0.46, 0.60), Vector2(_w * 0.47, _h - 0.05)], 12, _tone(Color(0.78, 0.44, 0.26), K.HAMMERED))
	turned(c.x, c.y, [Vector2(_w * 0.50, _h - 0.05), Vector2(_w * 0.50, _h - 0.01), Vector2(_w * 0.46, _h)], 12, St.CHROME)
	_disc_top(c.x, c.y, _w * 0.47, _h - 0.004, IVORY)
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		var d := Vector2(cos(a), sin(a))
		bar([Vector3(c.x + d.x * _w * 0.49, _h - 0.05, c.y + d.y * _w * 0.49), Vector3(c.x + d.x * _w * 0.34, 0.24, c.y + d.y * _w * 0.34), Vector3(c.x + d.x * _w * 0.42, 0.0, c.y + d.y * _w * 0.42)], 0.014, STEEL, 5)


func _sc_bassdrum() -> void:
	for x: float in [0.10, _w - 0.10]:
		bar([Vector3(x, 0, 0.03), Vector3(_w * 0.5 + (x - _w * 0.5) * 0.6, 0.34, _dp * 0.5), Vector3(x, 0, _dp - 0.03)], 0.014, STEEL, 5)
	turned_out(_w * 0.5, _h - _w * 0.5, 0.08, [Vector2(_w * 0.46, 0.0), Vector2(_w * 0.46, _dp - 0.16)], 14, _team())
	for z: float in [0.08, _dp - 0.10]:
		turned_out(_w * 0.5, _h - _w * 0.5, z, [Vector2(_w * 0.49, 0.0), Vector2(_w * 0.49, 0.03), Vector2(_w * 0.45, 0.032)], 14, _second())
	_disc(_w * 0.5, _h - _w * 0.5, _w * 0.46, _dp - 0.07, WHITE, 14)
	_emblem(_w * 0.5, _h - _w * 0.5, _w * 0.28, _dp - 0.066, K.PLASTIC)


func _sc_xylophone() -> void:
	for x: float in [0.10, _w - 0.10]:
		rod(Vector3(x, 0.05, 0.08), Vector3(x, _h - 0.06, 0.12), 0.018, LEAD, 5)
		rod(Vector3(x, 0.05, _dp - 0.08), Vector3(x, _h - 0.06, _dp - 0.12), 0.018, LEAD, 5)
	_casters(0.08, 0.035)
	for z: float in [0.10, _dp * 0.48, _dp - 0.08]:
		rod(Vector3(0.05, _h - 0.05, z), Vector3(_w - 0.05, _h - 0.05, z), 0.014, DARK_WOOD, 5)
	var n := 18
	for q in n:
		var x := lerpf(0.06, _w - 0.10, float(q) / (n - 1))
		var long := lerpf(0.19, 0.12, float(q) / n)
		soft(x, x + 0.055, _h - 0.03, _h - 0.01, _dp * 0.72 - long, _dp * 0.72 + long, 0.005, _tone(Color(0.52, 0.26, 0.16), K.MAHOGANY))
		detail(true)
		rod(Vector3(x + 0.027, _h - 0.06, _dp * 0.72), Vector3(x + 0.027, _h - 0.06 - lerpf(0.48, 0.12, float(q) / n), _dp * 0.72), 0.018, BRASS, 6)
		detail(false)
		if not q % 7 in [2, 6]:
			soft(x + 0.03, x + 0.085, _h - 0.005, _h + 0.012, _dp * 0.26 - long * 0.7, _dp * 0.26 + long * 0.7, 0.005, _tone(Color(0.52, 0.26, 0.16), K.MAHOGANY))


func _sc_cases() -> void:
	box(0, _w, 0, _h, 0, 0.02, BIRCH)
	print_front(0.02, _w - 0.02, 0.03, _h - 0.02, _dp * 0.55, _pic("SC_CASES"))
	for x: float in [0.0, _w * 0.5 - 0.015, _w - 0.03]:
		box(x, x + 0.03, 0, _h, 0.02, _dp, BIRCH)
	for q in 4:
		var y := (_h - 0.03) * q / 3.0
		box(0.03, _w - 0.03, y, y + 0.03, 0.02, _dp - 0.005, BIRCH, FRONT | TOP | BOTTOM)
	for q in 4:
		var x := lerpf(0.10, _w - 0.75, rng.randf())
		if absf(x + 0.32 - _w * 0.5) < 0.36:
			x = 0.08 if q % 2 else _w * 0.5 + 0.06
		var y := (_h - 0.03) * (q % 3) / 3.0 + 0.03
		thing("instrument_case")
		soft(x, x + 0.62, y, y + 0.20 + 0.06 * (q % 2), _dp * 0.5, _dp - 0.05, 0.03, _tone(St.pick(rng, [Color(0.12, 0.12, 0.13), Color(0.24, 0.16, 0.11), Color(0.16, 0.20, 0.30)]), K.LEATHER))
		detail(true)
		box(x + 0.24, x + 0.38, y + 0.10, y + 0.12, _dp - 0.05, _dp - 0.02, BRASS)
		detail(false)
		done()


func _sc_tuba() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(0.05, 0.36), Vector2(0.09, 0.62), Vector2(0.15, 0.86), Vector2(0.30, _h - 0.02), Vector2(0.31, _h), Vector2(0.15, _h - 0.18), Vector2(0.0, 0.70)], 12, BRASS)
	for q in 3:
		bar([Vector3(c.x - 0.10 - q * 0.05, 0.62, c.y + 0.02 * q), Vector3(c.x - 0.12 - q * 0.05, 0.20 + q * 0.03, c.y), Vector3(c.x, 0.10 + q * 0.05, c.y), Vector3(c.x + 0.12 + q * 0.04, 0.22 + q * 0.03, c.y), Vector3(c.x + 0.10 + q * 0.05, 0.60, c.y + 0.02 * q)], 0.035 - q * 0.006, BRASS, 7)
	for q in 3:
		turned(c.x - 0.05 + q * 0.05, c.y + 0.11, [Vector2(0.022, 0.40), Vector2(0.022, 0.64), Vector2(0.010, 0.645), Vector2(0.012, 0.69), Vector2(0.0, 0.695)], 7, BRASS)
	for q in 3:
		var a := TAU * q / 3.0
		rod(Vector3(c.x, 0.20, c.y), Vector3(c.x + cos(a) * 0.26, 0.0, c.y + sin(a) * 0.24), 0.012, BLACK, 5)


## Three steps for a choir, highest at the back.
func _sc_riser() -> void:
	for q in 3:
		var y := _h * (3 - q) / 3.0
		var z := _dp * q / 3.0
		soft(0, _w, y - 0.05, y, z, z + _dp / 3.0, 0.008, _tone(Color(0.30, 0.31, 0.34), K.PANEL_CLOTH))
		box(0.02, _w - 0.02, 0, y - 0.05, z + 0.02, z + _dp / 3.0 - 0.01, STEEL, FRONT | LEFT | RIGHT)
		bump(0, _w, 0, y, z, z + _dp / 3.0)
	bar([Vector3(0.02, _h, 0.02), Vector3(0.02, _h + 0.85, 0.02), Vector3(_w - 0.02, _h + 0.85, 0.02), Vector3(_w - 0.02, _h, 0.02)], 0.016, STEEL, 6)


# ------------------------------------------------------------------ shop

func _sc_bench() -> void:
	soft(0, _w, _h - 0.09, _h, 0, _dp, 0.012, _tone(Color(0.74, 0.58, 0.38), K.BUTCHER))
	box(0.10, _w - 0.10, 0.06, _h - 0.09, 0.14, _dp - 0.14, OAKEN, SIDES)
	detail(true)
	for s: float in [0.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, PI * s), Vector3(_w * s, 0, _dp * s)), func():
			for q in 3:
				var a := lerpf(0.12, _w - 0.12, q / 3.0) + 0.012
				var b := lerpf(0.12, _w - 0.12, (q + 1) / 3.0) - 0.012
				box(a, b, 0.09, 0.52, _dp - 0.14, _dp - 0.12, OAKEN.lightened(0.08), FRONT | SIDES)
				box(a, b, 0.54, _h - 0.11, _dp - 0.14, _dp - 0.12, OAKEN.lightened(0.08), FRONT | SIDES)
				box((a + b) * 0.5 - 0.04, (a + b) * 0.5 + 0.04, 0.62, 0.64, _dp - 0.12, _dp - 0.09, LEAD))
	detail(false)
	for s: float in [0.0, 1.0]:
		var x := 0.25 if s == 0.0 else _w - 0.25
		var z := 0.22 if s == 0.0 else _dp - 0.22
		var o := -1.0 if s == 0.0 else 1.0
		soft(x - 0.11, x + 0.11, _h - 0.02, _h + 0.10, z - 0.05, z + 0.05, 0.01, CAST)
		soft(x - 0.11, x + 0.11, _h - 0.02, _h + 0.10, z + o * 0.12 - 0.03, z + o * 0.12 + 0.03, 0.01, CAST)
		detail(true)
		rod(Vector3(x, _h + 0.03, z), Vector3(x, _h + 0.03, z + o * 0.24), 0.014, STEEL, 6)
		rod(Vector3(x - 0.10, _h + 0.03, z + o * 0.24), Vector3(x + 0.10, _h + 0.03, z + o * 0.24), 0.008, STEEL, 5)
		detail(false)
	detail(true)
	# A birdhouse, like every year.
	inside(Transform3D(Basis(Vector3.UP, 0.5), Vector3(_w * 0.55, _h, _dp * 0.45)), func():
		box(-0.07, 0.07, 0, 0.14, -0.07, 0.07, BIRCH, SIDES)
		_disc(0, 0.08, 0.022, 0.0705, BLACK, 8)
		for e: float in [-1.0, 1.0]:
			inside(Transform3D(Basis(Vector3.BACK, e * 0.7), Vector3(0, 0.215, 0)), func(): box(-0.005 if e < 0.0 else -0.125, 0.125 if e < 0.0 else 0.005, -0.01, 0.0, -0.09, 0.09, _tone(BRIGHT[0], K.PAINT))))
	rod(Vector3(_w * 0.30, _h + 0.02, _dp * 0.62), Vector3(_w * 0.42, _h + 0.02, _dp * 0.70), 0.013, BIRCH, 5)
	soft(_w * 0.42, _w * 0.46, _h, _h + 0.05, _dp * 0.66, _dp * 0.77, 0.008, LEAD)
	detail(false)


func _sc_tablesaw() -> void:
	soft(0.12, 0.72, 0.05, _h - 0.05, 0.16, _dp - 0.16, 0.02, CAST)
	soft(0.02, _w - 0.02, _h - 0.05, _h, 0.04, _dp - 0.06, 0.006, STEEL)
	for z: float in [0.18, _dp - 0.20]:
		rod(Vector3(_w - 0.10, 0, z), Vector3(_w - 0.10, _h - 0.04, z), 0.018, LEAD, 5)
	turned_side(Vector3(0.42, _h + 0.02, _dp * 0.42), 0.12, STEEL)
	soft(0.38, 0.46, _h + 0.03, _h + 0.17, _dp * 0.20, _dp * 0.62, 0.02, _tone(BRIGHT[5], K.PLASTIC))
	soft(_w * 0.62, _w * 0.62 + 0.05, _h, _h + 0.07, 0.02, _dp - 0.01, 0.006, STEEL)
	rod(Vector3(0.0, _h - 0.05, _dp - 0.03), Vector3(_w, _h - 0.05, _dp - 0.03), 0.02, STEEL, 6)
	detail(true)
	soft(0.20, 0.34, _h - 0.26, _h - 0.12, _dp - 0.16, _dp - 0.10, 0.01, BLACK)
	turned_out(0.27, _h - 0.17, _dp - 0.10, [Vector2(0.02, 0.0), Vector2(0.018, 0.015), Vector2(0, 0.016)], 8, RED)
	turned_out(0.52, _h * 0.5, _dp - 0.16, [Vector2(0.09, 0.02), Vector2(0.09, 0.04), Vector2(0.07, 0.04), Vector2(0.07, 0.02)], 12, BLACK)
	detail(false)


## A thin wheel standing across x: saw blades.
func turned_side(p: Vector3, r: float, col: Color) -> void:
	inside(Transform3D(Basis(Vector3.UP, PI * 0.5), p), func():
		_disc(0, 0, r, 0.003, col, 16)
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), func(): _disc(0, 0, r, 0.003, col, 16)))


func _sc_bandsaw() -> void:
	soft(0.10, _w - 0.10, 0, 0.56, 0.10, _dp - 0.10, 0.02, CAST)
	soft(0.06, _w - 0.06, 0.56, 0.90, 0.10, _dp * 0.55, 0.05, CAST)
	soft(0.06, _w - 0.06, _h - 0.44, _h, 0.10, _dp * 0.55, 0.06, CAST)
	soft(0.06, 0.20, 0.86, _h - 0.40, 0.12, _dp * 0.5, 0.02, CAST)
	soft(0.14, _w, 0.94, 0.98, 0.06, _dp, 0.006, STEEL)
	box(_w * 0.60, _w * 0.60 + 0.004, 0.98, _h - 0.42, _dp * 0.34, _dp * 0.36, STEEL)
	soft(_w * 0.60 - 0.03, _w * 0.60 + 0.03, 1.12, 1.24, _dp * 0.30, _dp * 0.42, 0.01, BLACK)
	detail(true)
	turned_out(_w * 0.5, _h - 0.22, _dp * 0.55, [Vector2(0.05, 0.0), Vector2(0.045, 0.02), Vector2(0.0, 0.022)], 9, RED)
	detail(false)


func _sc_drillpress() -> void:
	var x := _w * 0.5
	soft(x - 0.16, x + 0.16, 0, 0.06, 0.04, _dp - 0.06, 0.01, CAST)
	rod(Vector3(x, 0.05, 0.16), Vector3(x, _h - 0.10, 0.16), 0.045, STEEL, 9)
	soft(x - 0.12, x + 0.12, _h - 0.42, _h - 0.08, 0.10, _dp - 0.12, 0.03, CAST)
	soft(x - 0.14, x + 0.14, _h - 0.10, _h, 0.02, _dp - 0.10, 0.03, CAST)
	soft(x - 0.17, x + 0.17, 0.90, 0.93, 0.20, _dp - 0.08, 0.008, STEEL)
	turned(x, _dp - 0.24, [Vector2(0.008, 1.02), Vector2(0.008, 1.12), Vector2(0.028, 1.13), Vector2(0.034, 1.20), Vector2(0.034, _h - 0.42)], 8, STEEL)
	detail(true)
	for q in 3:
		var a := TAU * q / 3.0 + 0.4
		var o := Vector3(x + 0.14, _h - 0.28, _dp - 0.26)
		rod(o, o + Vector3(0.02, sin(a) * 0.17, cos(a) * 0.17), 0.008, STEEL, 5)
		_ball(o + Vector3(0.02, sin(a) * 0.17, cos(a) * 0.17), 0.018, BLACK)
	detail(false)


func _sc_lathe() -> void:
	for x: float in [0.12, _w - 0.24]:
		soft(x, x + 0.14, 0, 0.80, 0.08, _dp - 0.08, 0.02, CAST)
	for z: float in [_dp * 0.36, _dp * 0.62]:
		box(0.10, _w - 0.06, 0.80, 0.87, z - 0.03, z + 0.03, STEEL)
	soft(0.04, 0.36, 0.86, _h, _dp * 0.22, _dp * 0.78, 0.03, CAST)
	soft(_w - 0.34, _w - 0.12, 0.86, _h - 0.12, _dp * 0.32, _dp * 0.68, 0.02, CAST)
	# A table leg half turned.
	inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.36, _h - 0.17, _dp * 0.5)), func():
		var long := _w - 0.72
		turned(0, 0, [Vector2(0.035, 0.0), Vector2(0.035, long * 0.2), Vector2(0.018, long * 0.26), Vector2(0.038, long * 0.36), Vector2(0.024, long * 0.7), Vector2(0.034, long * 0.8), Vector2(0.034, long)], 9, BIRCH))
	box(_w * 0.34, _w * 0.62, _h - 0.22, _h - 0.20, _dp * 0.66, _dp * 0.72, STEEL)
	detail(true)
	for q in 9:
		# Shavings on the floor.
		var x := rng.randf_range(0.35, _w - 0.35)
		var z := rng.randf_range(0.10, _dp - 0.10)
		box(x, x + 0.05, 0, 0.008 + 0.004 * (q % 3), z, z + 0.03, BIRCH, TOP | FRONT)
	detail(false)


func _sc_lumber() -> void:
	for x: float in [0.10, _w * 0.5, _w - 0.10]:
		box(x - 0.03, x + 0.03, 0, _h, 0, 0.06, LEAD, SIDES | TOP)
		for q in 4:
			var y := 0.20 + q * (_h - 0.35) / 3.0
			box(x - 0.02, x + 0.02, y - 0.03, y, 0.06, _dp - 0.04, LEAD)
	for q in 4:
		var y := 0.20 + q * (_h - 0.35) / 3.0
		for k in rng.randi_range(3, 5):
			var z := 0.08 + k * 0.10
			if z + 0.09 > _dp - 0.03:
				break
			var a := rng.randf_range(0.0, 0.25)
			var hi := rng.randf_range(0.04, 0.14)
			box(a, _w - rng.randf_range(0.0, 0.3), y, y + hi, z, z + 0.09, St.pick(rng, [BIRCH, WOOD, OAKEN, _tone(Color(0.46, 0.30, 0.20), K.WALNUT)]))


func _sc_dust() -> void:
	soft(0, _w, 0, 0.10, 0.02, _dp - 0.02, 0.02, CAST)
	for q in 2:
		var x := _w * (0.27 + 0.46 * q)
		turned(x, _dp * 0.55, [Vector2(0.22, 0.20), Vector2(0.24, 0.24), Vector2(0.24, 0.98), Vector2(0.20, 1.02)], 10, Color(0.80, 0.82, 0.78, K.PLASTIC / 255.0))
		turned(x, _dp * 0.55, [Vector2(0.25, 1.00), Vector2(0.25, 1.10)], 10, CAST)
		turned(x, _dp * 0.55, [Vector2(0.20, 1.10), Vector2(0.24, 1.18), Vector2(0.24, _h - 0.10), Vector2(0.10, _h)], 10, _tone(Color(0.86, 0.84, 0.76), K.CLOTH))
	soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.10, 0.52, 0.05, 0.30, 0.03, BLACK)
	rod(Vector3(_w * 0.5, 0.45, 0.18), Vector3(_w * 0.5, 1.05, 0.30), 0.06, STEEL, 8)


func _sc_engine() -> void:
	for x: float in [0.06, _w - 0.06]:
		rod(Vector3(x, 0.07, 0.06), Vector3(x, 0.07, _dp - 0.08), 0.025, RED, 6)
	rod(Vector3(0.06, 0.07, 0.10), Vector3(_w - 0.06, 0.07, 0.10), 0.025, RED, 6)
	_casters(0.05, 0.03)
	rod(Vector3(_w * 0.5, 0.07, 0.10), Vector3(_w * 0.5, 0.78, 0.10), 0.03, RED, 6)
	soft(_w * 0.22, _w * 0.78, 0.55, 0.88, 0.18, _dp - 0.18, 0.03, LEAD)
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, -s * 0.7), Vector3(_w * 0.5 + s * 0.12, 0.82, _dp * 0.52)), func():
			soft(-0.09, 0.09, 0.0, 0.18, -0.26, 0.26, 0.02, _team()))
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.14, 0.98), Vector2(0.15, _h - 0.02), Vector2(0.03, _h), Vector2(0.0, _h)], 12, St.CHROME)
	turned_out(_w * 0.5, 0.64, _dp - 0.18, [Vector2(0.12, 0.0), Vector2(0.12, 0.05), Vector2(0.0, 0.055)], 12, STEEL)


## A car without its hood and wheels, on stands.
func _sc_shopcar() -> void:
	var c := _tone(St.pick(rng, CAR_PAINTS), K.CHIPPED)
	soft(0.02, _w - 0.02, 0.42, 0.86, 0.10, _dp - 0.10, 0.10, c)
	soft(0.16, _w - 0.16, 0.82, _h, _dp * 0.34, _dp * 0.80, 0.16, c)
	for z: Array in [[_dp * 0.34, -0.012], [_dp * 0.80, 0.012]]:
		box(0.30, _w - 0.30, 0.94, _h - 0.12, float(z[0]) + minf(z[1], 0.0), float(z[0]) + maxf(z[1], 0.0), DARK_GLASS, FRONT | BACK)
	for x: Array in [[0.16, -0.008, LEFT], [_w - 0.16, 0.008, RIGHT]]:
		box(float(x[0]) + minf(x[1], 0.0), float(x[0]) + maxf(x[1], 0.0), 0.94, _h - 0.14, _dp * 0.42, _dp * 0.56, DARK_GLASS, x[2])
		box(float(x[0]) + minf(x[1], 0.0), float(x[0]) + maxf(x[1], 0.0), 0.94, _h - 0.14, _dp * 0.59, _dp * 0.73, DARK_GLASS, x[2])
	box(0.24, _w - 0.24, 0.862, 0.866, 0.30, _dp * 0.30, BLACK, TOP)
	soft(_w * 0.32, _w * 0.68, 0.80, 0.98, 0.50, 1.10, 0.05, LEAD)
	turned(_w * 0.5, 0.78, [Vector2(0.16, 0.97), Vector2(0.17, 1.05), Vector2(0.0, 1.06)], 10, St.CHROME)
	for z: float in [_dp * 0.18, _dp * 0.80]:
		for x: float in [0.14, _w - 0.14]:
			post(Vector3(x, 0.0, z), Vector2(0.10, 0.10), Vector3(x, 0.42, z), Vector2(0.03, 0.03), RED)
			turned_side(Vector3(x, 0.44, z), 0.14, RUST)
	detail(true)
	for s: float in [-1.0, 1.0]:
		soft(_w * 0.5 + s * _w * 0.34 - 0.10, _w * 0.5 + s * _w * 0.34 + 0.10, 0.62, 0.74, _dp - 0.12, _dp - 0.08, 0.02, ALARM)
		soft(_w * 0.5 + s * _w * 0.34 - 0.10, _w * 0.5 + s * _w * 0.34 + 0.10, 0.62, 0.74, 0.06, 0.12, 0.02, IVORY)
	detail(false)


func _sc_weldbooth() -> void:
	var c := _tone(Color(0.86, 0.44, 0.14), K.PLASTIC)
	box(0, _w, 0, _h, 0, 0.03, LEAD)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.15, _h, 0.03, _dp - 0.25, LEAD)
	bump(0, _w, 0, _h, 0, 0.06)
	bump(0, 0.05, 0, _h, 0, _dp - 0.25)
	bump(_w - 0.05, _w, 0, _h, 0, _dp - 0.25)
	soft(0.12, _w - 0.12, 0.80, 0.84, 0.06, 0.72, 0.006, RUST)
	for x: float in [0.16, _w - 0.16]:
		rod(Vector3(x, 0, 0.66), Vector3(x, 0.80, 0.66), 0.024, LEAD, 5)
	bump(0.10, _w - 0.10, 0, 0.84, 0.03, 0.74)
	# The curtain is pulled aside, the welder stands under the table.
	for q in 4:
		soft(0.03 + q * 0.07, 0.11 + q * 0.07, 0.25, _h - 0.06, _dp - 0.25 + 0.03 * (q % 2), _dp - 0.21 + 0.03 * (q % 2), 0.015, c)
	rod(Vector3(0, _h - 0.04, _dp - 0.22), Vector3(_w, _h - 0.04, _dp - 0.22), 0.014, STEEL, 5)
	soft(_w * 0.35, _w * 0.72, 0.06, 0.52, 0.16, 0.62, 0.03, _tone(Color(0.16, 0.36, 0.66), K.STEEL))
	detail(true)
	_cable(Vector3(_w * 0.5, 0.40, 0.62), Vector3(_w * 0.3, 0.86, 0.50), 0.25, 0.012)
	soft(_w * 0.62, _w * 0.80, 0.84, 1.08, 0.30, 0.50, 0.05, BLACK)       # a mask
	box(_w * 0.65, _w * 0.77, 0.96, 1.03, 0.50, 0.505, GREEN, FRONT)
	rod(Vector3(_w * 0.2, 0.855, 0.3), Vector3(_w * 0.42, 0.855, 0.42), 0.02, RUST, 6)
	detail(false)


# ------------------------------------------------------------------ cooking and sewing

func _sc_kitchenette() -> void:
	var c := BIRCH
	var stove := _w * 0.5 - 0.30
	_cabinet(0, stove, 0.86, 0.60, c, 2)
	inside(Transform3D(Basis.IDENTITY, Vector3(stove + 0.61, 0, 0)), func(): _cabinet(0, _w - stove - 0.61, 0.86, 0.60, c, 2))
	soft(0, stove, 0.86, 0.90, 0, 0.62, 0.008, _tone(Color(0.72, 0.70, 0.66), K.FORMICA))
	soft(stove + 0.61, _w, 0.86, 0.90, 0, 0.62, 0.008, _tone(Color(0.72, 0.70, 0.66), K.FORMICA))
	# A stove, a sink, cupboards over them.
	box(stove + 0.005, stove + 0.605, 0, 0.90, 0, 0.62, WHITE, ALL & ~BOTTOM)
	print_top(stove + 0.02, stove + 0.59, 0.05, 0.60, 0.902, print_of(K.STOVETOP))
	box(stove + 0.08, stove + 0.53, 0.34, 0.66, 0.62, 0.624, BLACK, FRONT)
	rod(Vector3(stove + 0.06, 0.74, 0.65), Vector3(stove + 0.55, 0.74, 0.65), 0.012, STEEL, 5)
	soft(stove + 0.005, stove + 0.605, 0.90, 1.06, 0, 0.05, 0.01, WHITE)
	var x := (stove + 0.61 + _w) * 0.5
	soft(x - 0.24, x + 0.24, 0.895, 0.906, 0.12, 0.54, 0.005, STEEL)
	box(x - 0.20, x + 0.20, 0.906, 0.907, 0.16, 0.50, DARK_STEEL, TOP)
	bar([Vector3(x, 0.90, 0.09), Vector3(x, 1.14, 0.09), Vector3(x, 1.16, 0.20), Vector3(x, 1.10, 0.24)], 0.012, St.CHROME, 6)
	for e: Array in [[0.0, stove], [stove + 0.61, _w]]:
		box(e[0], e[1], 1.44, _h, 0, 0.32, c)
		for q in 2:
			soft(lerpf(e[0], e[1], q * 0.5) + 0.01, lerpf(e[0], e[1], (q + 1) * 0.5) - 0.01, 1.46, _h - 0.02, 0.32, 0.34, 0.005, c.lightened(0.05))
	soft(stove + 0.005, stove + 0.605, 1.62, 1.78, 0, 0.44, 0.015, WHITE)
	detail(true)
	soft(0.12, 0.38, 0.90, 1.10, 0.10, 0.42, 0.02, _tone(BRIGHT[0], K.ENAMEL))          # a mixer
	turned(stove + 0.18, 0.40, [Vector2(0.10, 0.905), Vector2(0.105, 1.02), Vector2(0.0, 1.03)], 10, STEEL)
	detail(false)


func _sc_sewing() -> void:
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, DESK)
	for x: float in [0.04, _w - 0.07]:
		box(x, x + 0.03, 0, _h - 0.03, 0.05, _dp - 0.05, GREY)
	var m := _w * 0.45
	soft(m - 0.20, m + 0.20, _h, _h + 0.06, 0.18, 0.36, 0.015, IVORY)
	soft(m + 0.10, m + 0.20, _h + 0.05, _h + 0.30, 0.19, 0.35, 0.02, IVORY)
	soft(m - 0.20, m + 0.20, _h + 0.20, _h + 0.31, 0.20, 0.34, 0.03, IVORY)
	detail(true)
	rod(Vector3(m - 0.15, _h + 0.20, 0.27), Vector3(m - 0.15, _h + 0.07, 0.27), 0.008, St.CHROME, 5)
	turned(m + 0.05, 0.27, [Vector2(0.02, _h + 0.31), Vector2(0.02, _h + 0.37)], 7, _tone(St.pick(rng, BRIGHT), K.PLASTIC))
	inside(Transform3D(Basis(Vector3.FORWARD, -PI * 0.5), Vector3(m + 0.20, _h + 0.22, 0.27)), func(): turned(0, 0, [Vector2(0.05, 0.0), Vector2(0.05, 0.02), Vector2(0.0, 0.02)], 10, St.CHROME))
	box(m - 0.42, m - 0.05, _h, _h + 0.006, 0.12, _dp - 0.02, _tone(St.pick(rng, BRIGHT), K.PLAID), TOP | SIDES)
	soft(_w - 0.26, _w - 0.06, _h, _h + 0.09, 0.10, 0.30, 0.01, _tone(St.pick(rng, BRIGHT), K.WICKER))
	detail(false)


# ------------------------------------------------------------------ library

func _sc_stack() -> void:
	var n := maxi(1, roundi(_w / 0.92))
	var rows := 4 if _h > 1.3 else 3
	var c := OAKEN if int(_l.theme) % 2 else BIRCH
	box(0, _w, 0, 0.10, 0.03, _dp - 0.03, c, SIDES)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.006, c)
	for s: float in [0.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, PI * s), Vector3(_w * s, 0, _dp * s)), func():
			for q in n:
				# (Three rows in the print.)
				for r in rows:
					var y0 := lerpf(0.10, _h - 0.03, float(r) / rows)
					var y1 := lerpf(0.10, _h - 0.03, float(r + 1) / rows)
					var k := (r + q) % 3
					var since := _b.v.size()
					patch(_w * q / n + 0.02, _w * (q + 1) / n - 0.02, y0 + 0.02, y1, _dp - 0.07, _pic("SC_BOOKS"), 0.0, 1.0, k / 3.0 + 0.012, (k + 1) / 3.0)
					goods("books", since, _w * q / n + 0.02, _w * (q + 1) / n - 0.02, 0, 1.0 / (_w / n - 0.04))
					box(_w * q / n + 0.02, _w * (q + 1) / n - 0.02, y0, y0 + 0.02, _dp - 0.10, _dp - 0.02, c, FRONT | TOP)
			for q in n + 1:
				var x := clampf(_w * q / n - 0.015, 0.0, _w - 0.03)
				box(x, x + 0.03, 0, _h - 0.03, _dp * 0.5, _dp - 0.01, c, FRONT | LEFT | RIGHT))
	detail(true)
	box(0.0 - 0.004, 0.0, _h * 0.62, _h * 0.74, _dp * 0.3, _dp * 0.7, PAPER, LEFT)
	if rng.randf() < 0.6:
		for q in 3:
			soft(_w * 0.3 + q * 0.04, _w * 0.3 + q * 0.04 + 0.03, _h, _h + 0.24 - q * 0.02, _dp * 0.35, _dp * 0.6, 0.004, _tone(BRIGHT[q + 1], K.CARDBOARD))
	detail(false)


func _sc_bookwall() -> void:
	var n := maxi(1, roundi(_w / 0.92))
	var c := OAKEN if int(_l.theme) % 2 else BIRCH
	box(0, _w, 0, _h, 0, 0.02, c)
	box(0, _w, 0, 0.08, 0.02, _dp - 0.02, c, FRONT)
	soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp + 0.01, 0.008, c)
	for q in n + 1:
		var x := clampf(_w * q / n - 0.015, 0.0, _w - 0.03)
		box(x, x + 0.03, 0, _h - 0.04, 0.02, _dp, c, FRONT | LEFT | RIGHT)
	for q in n:
		for r in 5:
			var y0 := lerpf(0.08, _h - 0.04, r / 5.0)
			var y1 := lerpf(0.08, _h - 0.04, (r + 1) / 5.0)
			var k := (r * 2 + q) % 3
			var since := _b.v.size()
			patch(_w * q / n + 0.02, _w * (q + 1) / n - 0.02, y0 + 0.02, y1, _dp - 0.07, _pic("SC_BOOKS"), 0.0, 1.0, k / 3.0 + 0.012, (k + 1) / 3.0)
			goods("books", since, _w * q / n + 0.02, _w * (q + 1) / n - 0.02, 0, 1.0 / (_w / n - 0.04))
			box(_w * q / n + 0.02, _w * (q + 1) / n - 0.02, y0, y0 + 0.02, 0.10, _dp - 0.01, c, FRONT | TOP)


func _sc_circ() -> void:
	var c := OAKEN if int(_l.theme) % 2 else BIRCH
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w, 0, _dp)), func(): _cabinet(0, _w, _h - 0.30, _dp * 0.6, c, 4))
	box(0, _w, 0, _h - 0.04, _dp - 0.05, _dp - 0.02, c)
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0, _h - 0.04, 0.05, _dp - 0.02, c)
	soft(-0.02, _w + 0.02, _h - 0.04, _h, _dp - 0.34, _dp + 0.02, 0.010, _tone(Color(0.74, 0.72, 0.68), K.FORMICA))
	_emblem(_w * 0.5, _h * 0.46, 0.30, _dp - 0.012)
	detail(true)
	_display(Vector3(_w * 0.26, _h + 0.05, _dp - 0.40), 0.50, 0.30, "SC_SLIDE", 0.05, BLACK, PI)
	for q in 3:
		var a := _w * (0.55 + q * 0.13)
		for k in rng.randi_range(1, 5):
			soft(a, a + 0.16, _h + k * 0.03 - 0.03, _h + k * 0.03 - 0.002, _dp - 0.28, _dp - 0.06, 0.004, _tone(BRIGHT[(q + k) % 6], K.CARDBOARD))
	soft(_w - 0.24, _w - 0.10, _h, _h + 0.07, _dp - 0.24, _dp - 0.10, 0.02, STEEL)
	detail(false)


func _sc_libtable() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.014, OAKEN if int(_l.theme) % 2 else BIRCH)
	for p in _corners(0.09):
		post(Vector3(p.x, 0, p.y), Vector2(0.028, 0.028), Vector3(p.x, _h - 0.04, p.y), Vector2(0.04, 0.04), OAKEN if int(_l.theme) % 2 else BIRCH)
	box(0.10, _w - 0.10, _h - 0.12, _h - 0.04, 0.10, _dp - 0.10, OAKEN if int(_l.theme) % 2 else BIRCH, SIDES)
	detail(true)
	if rng.randf() < 0.7:
		var p := Vector3(_w * rng.randf_range(0.3, 0.7), _h, _dp * rng.randf_range(0.3, 0.7))
		for s: float in [-1.0, 1.0]:
			inside(Transform3D(Basis(Vector3.BACK, s * 0.12), p), func(): soft(-0.17 if s < 0.0 else 0.0, 0.0 if s < 0.0 else 0.17, 0.002, 0.016, -0.12, 0.12, 0.004, PAPER))
	detail(false)


func _sc_globe() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var r := _w * 0.42
	for q in 3:
		var a := TAU * q / 3.0
		bar([Vector3(c.x, 0.40, c.y), Vector3(c.x + cos(a) * 0.10, 0.18, c.y + sin(a) * 0.10), Vector3(c.x + cos(a) * r, 0.0, c.y + sin(a) * r)], 0.018, OAKEN, 6)
	rod(Vector3(c.x, 0.40, c.y), Vector3(c.x, _h - r * 2.0 - 0.04, c.y), 0.022, OAKEN, 7)
	var m := Vector3(c.x, _h - r - 0.02, c.y)
	inside(Transform3D(Basis(Vector3.BACK, 0.41), m), func():
		# The lower half of the map is the world, wound round.
		var s := shift
		shift = Vector2.ZERO
		var n := 12
		for q in n:
			for k in 6:
				var p := []
				for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := TAU * (q + e.x) / n
					var b := PI * (k + e.y) / 6.0 - PI * 0.5
					p.append([Vector3(cos(a) * cos(b), sin(b), -sin(a) * cos(b)), Vector2(float(q + e.x) / n, 0.04 + 0.42 * (k + e.y) / 6.0)])
				var i := _b.v.size()
				for v: Array in p:
					_vert(v[0] * r * 0.94, v[0], _pic("SC_MAPS"), v[1])
				_b.idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
		shift = s
		detail(true)
		var ringed := []
		for q in 9:
			ringed.append(Vector3(cos(PI * q / 8.0 - PI * 0.5) * r, sin(PI * q / 8.0 - PI * 0.5) * r, 0))
		bar(ringed, 0.008, BRASS, 5)
		detail(false))


func _sc_spinner() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(0.24, 0.0), Vector2(0.24, 0.03), Vector2(0.03, 0.05), Vector2(0.02, _h)], 10, BLACK)
	for q in 4:
		inside(Transform3D(Basis(Vector3.UP, TAU * q / 4.0 + 0.2), Vector3(c.x, 0, c.y)), func():
			for r in 4:
				var y := 0.24 + r * (_h - 0.36) / 4.0
				var k := (q + r) % 3
				inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, y, 0.17)), func():
					patch(-0.15, 0.15, 0, (_h - 0.36) / 4.0 - 0.04, 0.0, _pic("SC_COVERS"), (q % 2) * 0.5, (q % 2) * 0.5 + 0.5, k / 3.0 + 0.01, (k + 1) / 3.0))
				box(-0.16, 0.16, y - 0.015, y + 0.03, 0.12, 0.21, BLACK))


# ------------------------------------------------------------------ cafeteria

func _sc_lunch() -> void:
	var m := _dp * 0.5
	var c := _team(K.PLASTIC) if int(_l.theme) % 2 else _tone(SHELLS[int(_l.theme) / 2 % SHELLS.size()], K.PLASTIC)
	soft(0, _w * 0.5 - 0.01, _h - 0.03, _h, m - 0.38, m + 0.38, 0.012, _tone(Color(0.80, 0.79, 0.74), K.FORMICA))
	soft(_w * 0.5 + 0.01, _w, _h - 0.03, _h, m - 0.38, m + 0.38, 0.012, _tone(Color(0.80, 0.79, 0.74), K.FORMICA))
	for x: float in [0.38, _w * 0.5 - 0.10, _w * 0.5 + 0.10, _w - 0.38]:
		bar([Vector3(x, 0.06, m - 0.30), Vector3(x, _h - 0.03, m - 0.10)], 0.018, St.CHROME, 5)
		bar([Vector3(x, 0.06, m + 0.30), Vector3(x, _h - 0.03, m + 0.10)], 0.018, St.CHROME, 5)
		for z: float in [m - 0.30, m + 0.30]:
			_ball(Vector3(x, 0.035, z), 0.035, BLACK)
	for q in 4:
		for s: float in [-1.0, 1.0]:
			var x := _w * (q + 0.5) / 4.0
			var z := m + s * (_dp * 0.5 - 0.17)
			turned(x, z, [Vector2(0.15, 0.42), Vector2(0.165, 0.44), Vector2(0.15, 0.455), Vector2(0.0, 0.45)], 9, c)
			bar([Vector3(x, 0.42, z), Vector3(x, 0.16, z), Vector3(x, 0.12, m + s * 0.24)], 0.016, St.CHROME, 5)
	detail(true)
	for q in rng.randi_range(1, 4):
		var x := _w * (rng.randi() % 4 + 0.5) / 4.0
		var s := -1.0 if rng.randf() < 0.5 else 1.0
		var z := m + s * 0.20
		var t := _tone(BRIGHT[(int(_l.theme) + 1) % 6], K.PLASTIC)
		soft(x - 0.19, x + 0.19, _h, _h + 0.016, z - 0.13, z + 0.13, 0.006, t)
		soft(x + 0.05, x + 0.12, _h + 0.016, _h + 0.10, z - 0.10, z - 0.03, 0.004, WHITE)
		_ball(Vector3(x - 0.10, _h + 0.045, z), 0.032, RED)
		box(x - 0.05, x + 0.04, _h + 0.017, _h + 0.04, z, z + 0.09, BUN)
	detail(false)


func _sc_lunchround() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var r := _w * 0.5 - 0.30
	turned(c.x, c.y, [Vector2(r, _h - 0.03), Vector2(r + 0.01, _h - 0.015), Vector2(r, _h), Vector2(0, _h)], 16, _tone(Color(0.80, 0.79, 0.74), K.FORMICA))
	rod(Vector3(c.x, 0.05, c.y), Vector3(c.x, _h - 0.02, c.y), 0.05, STEEL, 8)
	for q in 8:
		var a := TAU * (q + 0.5) / 8.0
		var d := Vector2(cos(a), sin(a))
		var p := c + d * (_w * 0.5 - 0.17)
		turned(p.x, p.y, [Vector2(0.15, 0.42), Vector2(0.165, 0.44), Vector2(0.15, 0.455), Vector2(0.0, 0.45)], 9, _team(K.PLASTIC) if q % 2 else _second(K.PLASTIC))
		bar([Vector3(p.x, 0.42, p.y), Vector3(p.x, 0.10, p.y), Vector3(c.x, 0.08, c.y)], 0.016, STEEL, 5)


func _sc_milk() -> void:
	soft(0, _w, 0.08, _h - 0.04, 0, _dp - 0.02, 0.03, WHITE)
	box(0.05, _w - 0.05, 0, 0.08, 0.05, _dp - 0.08, BLACK, SIDES)
	soft(-0.005, _w + 0.005, _h - 0.05, _h, 0, _dp, 0.02, STEEL)
	soft(0.06, _w * 0.48, _h, _h + 0.02, 0.10, _dp - 0.05, 0.006, STEEL)
	var sq := minf(_w * 0.5, _h - 0.24)
	_corner_of("SC_MENUS", _w * 0.5 - sq * 0.5, _w * 0.5 + sq * 0.5, 0.13, 0.13 + sq, _dp - 0.016, 0, 1)
	# Half of it is open: cartons.
	for q in 4:
		for r in 3:
			var x := _w * 0.54 + q * 0.10
			if x + 0.09 < _w - 0.04:
				thing("milk_carton")
				box(x, x + 0.085, _h, _h + 0.05, 0.12 + r * 0.19, 0.12 + r * 0.19 + 0.085, WHITE if (q + r) % 3 else _tone(Color(0.46, 0.28, 0.18), K.PLASTIC), SIDES | TOP)
				done()


func _sc_oven() -> void:
	for p in _corners(0.05):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, 0.14, p.y), 0.024, STEEL, 6)
	for q in 2:
		var y := 0.14 + q * (_h - 0.14) * 0.5
		var hi := (_h - 0.14) * 0.5 - 0.02
		soft(0, _w, y, y + hi, 0, _dp - 0.04, 0.015, STEEL)
		for k in 2:
			var x0 := 0.02 + k * (_w - 0.20) * 0.5
			var x1 := x0 + (_w - 0.20) * 0.5 - 0.01
			soft(x0, x1, y + 0.05, y + hi - 0.05, _dp - 0.04, _dp - 0.01, 0.008, STEEL)
			box(x0 + 0.06, x1 - 0.06, y + 0.20, y + hi - 0.12, _dp - 0.01, _dp - 0.006, SCREEN, FRONT)
		rod(Vector3((_w - 0.18) * 0.5 - 0.03, y + 0.14, _dp + 0.02), Vector3((_w - 0.18) * 0.5 - 0.03, y + hi - 0.10, _dp + 0.02), 0.012, DARK_STEEL, 5)
		detail(true)
		for k in 3:
			turned_out(_w - 0.09, y + 0.20 + k * 0.13, _dp - 0.04, [Vector2(0.03, 0.0), Vector2(0.026, 0.025), Vector2(0.0, 0.026)], 8, BLACK)
		detail(false)


func _sc_traycart() -> void:
	_casters(0.06, 0.045)
	for p in _corners(0.03):
		rod(Vector3(p.x, 0.08, p.y), Vector3(p.x, 0.42, p.y), 0.014, STEEL, 5)
	soft(0, _w, 0.16, 0.19, 0, _dp, 0.006, STEEL)
	for q in 2:
		var x := _w * (0.26 + 0.48 * q)
		for k in 9:
			if 0.19 + (k + 1) * 0.08 > _h:
				break
			thing("lunch_tray")
			soft(x - 0.17, x + 0.17, 0.19 + k * 0.08, 0.26 + k * 0.08, 0.06, _dp - 0.06, 0.006, _tone(BRIGHT[(int(_l.theme) + q) % 6], K.PLASTIC) if k % 2 == 0 else _tone(BRIGHT[(int(_l.theme) + q) % 6], K.PLASTIC).darkened(0.12))
			done()


# ------------------------------------------------------------------ gym

func _court_line(a: Vector2, b: Vector2, col: Color, wide := 0.05) -> void:
	var e := (b - a).normalized() * wide * 0.5
	var n := Vector2(-e.y, e.x)
	var p := [a - e - n, b + e - n, b + e + n, a - e + n]
	quad(Vector3(p[0].x, _h, p[0].y), Vector3(p[1].x, _h, p[1].y), Vector3(p[2].x, _h, p[2].y), Vector3(p[3].x, _h, p[3].y), Vector3.UP, col, p[0], p[1], p[2], p[3])


func _court_arc(c: Vector2, r: float, a0: float, a1: float, col: Color, wide := 0.05) -> void:
	var n := maxi(4, int(absf(a1 - a0) * 4.0))
	for q in n:
		_court_line(c + Vector2.from_angle(lerpf(a0, a1, float(q) / n)) * r, c + Vector2.from_angle(lerpf(a0, a1, float(q + 1) / n)) * r, col, wide)


## The lines of a basketball court: hoops at the low and the high x end. The team's mascot in the middle.
func _sc_court() -> void:
	var line := _team(K.PAINT)
	var other := _second(K.PAINT) if _second().get_luminance() < 0.8 else _tone(Color(0.92, 0.92, 0.90), K.PAINT)
	var m := _dp * 0.5
	for e: Array in [[0.0, 0.0, _w, 0.0], [_w, 0.0, _w, _dp], [_w, _dp, 0.0, _dp], [0.0, _dp, 0.0, 0.0], [_w * 0.5, 0.0, _w * 0.5, _dp]]:
		_court_line(Vector2(e[0], e[1]), Vector2(e[2], e[3]), line)
	var key := minf(5.8, _w * 0.26)
	for s: float in [0.0, 1.0]:
		var o := 1.0 if s == 0.0 else -1.0
		var x := _w * s
		flat(minf(x, x + o * key), maxf(x, x + o * key), m - 1.8, m + 1.8, _h - 0.002, other)
		for z: float in [m - 1.8, m + 1.8]:
			_court_line(Vector2(x, z), Vector2(x + o * key, z), line)
		_court_line(Vector2(x + o * key, m - 1.8), Vector2(x + o * key, m + 1.8), line)
		_court_arc(Vector2(x + o * key, m), 1.8, -PI * 0.5 if s == 0.0 else PI * 0.5, PI * 0.5 if s == 0.0 else PI * 1.5, line)
		if _dp > 12.5:
			_court_arc(Vector2(x + o * 1.6, m), 6.0, -PI * 0.5 if s == 0.0 else PI * 0.5, PI * 0.5 if s == 0.0 else PI * 1.5, line)
	var r := minf(1.83, _dp * 0.14)
	_court_arc(Vector2(_w * 0.5, m), r, 0.0, TAU, line)
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.5, _h, m)), func(): _emblem(0, 0, r * 0.92, 0.0, K.PAINT))


## On arms from the wall: the rim is 30 cm over this piece's foot.
func _sc_hoop() -> void:
	var z := _dp - 0.62
	for x: float in [_w * 0.25, _w * 0.75]:
		bar([Vector3(x, _h * 0.8, 0.0), Vector3(x, _h * 0.7, z)], 0.024, STEEL, 6)
		bar([Vector3(x, 0.05, 0.0), Vector3(x, 0.35, z)], 0.024, STEEL, 6)
	soft(0, _w, 0.08, _h - 0.05, z, z + 0.04, 0.012, WHITE)
	var c := _team()
	for e: Array in [[0.02, _w - 0.02, _h - 0.12, _h - 0.07], [0.02, _w - 0.02, 0.10, 0.15], [0.02, 0.07, 0.10, _h - 0.07], [_w - 0.07, _w - 0.02, 0.10, _h - 0.07]]:
		front(e[0], e[1], e[2], e[3], z + 0.043, c)
	for e: Array in [[-0.30, 0.30, 0.72, 0.76], [-0.30, 0.30, 0.33, 0.37], [-0.30, -0.26, 0.33, 0.76], [0.26, 0.30, 0.33, 0.76]]:
		front(_w * 0.5 + e[0], _w * 0.5 + e[1], e[2], e[3], z + 0.043, c)
	soft(0.0, _w, 0.0, 0.10, z - 0.01, z + 0.06, 0.03, _second(K.LEATHER))
	var rim := Vector3(_w * 0.5, 0.30, z + 0.04 + 0.15 + 0.23)
	box(rim.x - 0.06, rim.x + 0.06, 0.25, 0.32, z + 0.04, z + 0.20, ORANGE_V)
	var ringed := []
	for q in 13:
		ringed.append(rim + Vector3(cos(TAU * q / 12.0), 0, sin(TAU * q / 12.0)) * 0.23)
	bar(ringed, 0.010, ORANGE_V, 5)
	detail(true)
	for q in 12:
		var a := TAU * q / 12.0
		var b := TAU * (q + 1) / 12.0
		var low := rim + Vector3(cos((a + b) * 0.5) * 0.13, -0.40, sin((a + b) * 0.5) * 0.13)
		rod(rim + Vector3(cos(a), 0, sin(a)) * 0.22, low, 0.005, WHITE, 3)
		rod(rim + Vector3(cos(b), 0, sin(b)) * 0.22, low, 0.005, WHITE, 3)
	detail(false)


func _sc_bleachers() -> void:
	# Five rows, the lowest in front.
	var n := 5
	for q in n:
		var y := 0.42 + q * (_h - 0.42) / (n - 1)
		var z1 := _dp - q * _dp / n
		var z0 := z1 - _dp / n
		soft(0, _w, y - 0.05, y, z0 + 0.20, z1 - 0.06, 0.012, BIRCH if int(_l.theme) % 2 else _team(K.PLASTIC))
		var foot := y - 0.42 if q > 0 else 0.0
		if q > 0:
			box(0, _w, foot - 0.03, foot, z0 + 0.30, z1 + 0.18, BIRCH.darkened(0.1))
			box(0.02, _w - 0.02, maxf(0.0, foot - 0.36), foot - 0.03, z1 + 0.14, z1 + 0.16, LEAD, FRONT)
		bump(0, _w, 0, y, z0 + 0.20, z1 - 0.06)
		if q > 0:
			bump(0, _w, 0, foot, z0 + 0.06, z1 + 0.18)
	for x: float in [0.10, _w * 0.5, _w - 0.14]:
		for q in range(1, n):
			var y := 0.42 + q * (_h - 0.42) / (n - 1)
			var z := _dp - q * _dp / n - 0.10
			rod(Vector3(x, 0, z), Vector3(x, y - 0.05, z), 0.018, LEAD, 5)
	bar([Vector3(0.03, 0.0, 0.05), Vector3(0.03, _h + 0.70, 0.05), Vector3(_w - 0.03, _h + 0.70, 0.05), Vector3(_w - 0.03, 0.0, 0.05)], 0.02, LEAD, 6)
	rod(Vector3(0.03, _h + 0.36, 0.05), Vector3(_w - 0.03, _h + 0.36, 0.05), 0.014, LEAD, 5)


func _sc_bleachershut() -> void:
	var n := 7
	for q in n:
		var y := _h * q / n
		box(0, _w, y + 0.01, y + _h / n - 0.02, 0, _dp - 0.04 - 0.02 * (q % 2), BIRCH if int(_l.theme) % 2 else _team(K.PLASTIC), FRONT | LEFT | RIGHT)
		soft(0, _w, y + _h / n - 0.06, y + _h / n, 0.0, _dp, 0.012, BIRCH)
	detail(true)
	for x: float in [_w * 0.25, _w * 0.75]:
		box(x - 0.06, x + 0.06, 0.28, 0.32, _dp, _dp + 0.02, LEAD)
	detail(false)


func _sc_ballcart() -> void:
	_casters(0.06, 0.05)
	for p in _corners(0.03):
		rod(Vector3(p.x, 0.10, p.y), Vector3(p.x, _h - 0.08, p.y), 0.014, STEEL, 5)
	for q in 3:
		var y := 0.18 + q * 0.27
		for z: float in [0.12, _dp - 0.12]:
			rod(Vector3(0.03, y, z), Vector3(_w - 0.03, y, z), 0.012, STEEL, 5)
		for k in 4:
			if rng.randf() < 0.88:
				var c: Color = BALLS if (q + int(_l.theme)) % 3 else (WHITE if q % 2 else _tone(BRIGHT[k], K.PEBBLED))
				thing("basketball")
				_ball(Vector3(0.15 + k * (_w - 0.30) / 3.0, y + 0.12, _dp * 0.5), 0.118, c)
				done()


func _sc_matstack() -> void:
	var n := maxi(2, roundi(_h / 0.065))
	for q in n:
		var a := rng.randf_range(-0.02, 0.02)
		soft(0.02 + a, _w - 0.02 + a, q * _h / n, (q + 1) * _h / n - 0.004, 0.02, _dp - 0.02, 0.02, _team(K.LEATHER) if q % 3 else _second(K.LEATHER))


func _sc_volley() -> void:
	for x: float in [0.12, _w - 0.12]:
		turned(x, _dp * 0.5, [Vector2(0.15, 0.0), Vector2(0.15, 0.03), Vector2(0.045, 0.05), Vector2(0.045, _h)], 8, _tone(Color(0.80, 0.80, 0.78), K.STEEL))
		turned(x, _dp * 0.5, [Vector2(0.10, 0.05), Vector2(0.10, 1.70)], 8, _team(K.LEATHER))
		bump(x - 0.12, x + 0.12, 0, 2.2, _dp * 0.5 - 0.12, _dp * 0.5 + 0.12)
	for s: float in [0.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, PI * s), Vector3(_w * s, 0, _dp * s)), func():
			front(0.16, _w - 0.16, _h - 0.92, _h - 0.07, _dp * 0.5, Color(0.86, 0.86, 0.84, K.MESH / 255.0))
			front(0.16, _w - 0.16, _h - 0.08, _h, _dp * 0.5 + 0.003, WHITE)
			front(0.16, _w - 0.16, _h - 0.96, _h - 0.91, _dp * 0.5 + 0.003, WHITE))


func _sc_scoretable() -> void:
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, _tone(Color(0.76, 0.75, 0.71), K.FORMICA))
	box(0, _w, 0.05, _h - 0.03, _dp - 0.05, _dp - 0.02, _team())
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0, _h - 0.03, 0.04, _dp - 0.03, _team())
	_emblem(_w * 0.5, _h * 0.48, _h * 0.40, _dp - 0.018, K.ENAMEL)
	var ink := _tone(Schools.against(_l.site, _l.hue), K.ENAMEL)
	_word("HOME", _w * 0.17, _h * 0.38, 0.16, _dp - 0.016, ink, _w * 0.26)
	_word("VISITOR", _w * 0.83, _h * 0.38, 0.16, _dp - 0.016, ink, _w * 0.28)
	detail(true)
	soft(_w * 0.5 - 0.20, _w * 0.5 + 0.20, _h, _h + 0.10, 0.12, 0.36, 0.02, BLACK)
	soft(_w * 0.25, _w * 0.25 + 0.22, _h, _h + 0.01, 0.10, 0.40, 0.003, PAPER)
	detail(false)


func _sc_cage() -> void:
	for p in _corners(0.02):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h, p.y), 0.018, STEEL, 5)
	for y: float in [0.02, _h]:
		for z: float in [0.02, _dp - 0.02]:
			rod(Vector3(0.02, y, z), Vector3(_w - 0.02, y, z), 0.014, STEEL, 5)
	box(0.02, _w - 0.02, 0.02, _h, 0.02, _dp - 0.02, WIRE, SIDES)
	box(0.04, _w - 0.04, 0.92, 0.94, 0.04, _dp - 0.06, STEEL)
	for q in 9:
		var c: Color = [BALLS, WHITE, _tone(BRIGHT[0], K.PEBBLED), _tone(BRIGHT[1], K.PEBBLED), _tone(Color(0.46, 0.26, 0.15), K.PEBBLED)][q % 5]
		_ball(Vector3(lerpf(0.18, _w - 0.18, (q % 5) / 4.0), (0.14 if q < 5 else 1.06), _dp * (0.35 if q % 2 else 0.6)), 0.115, c)
	for q in 5:
		rod(Vector3(_w * 0.2 + q * 0.06, 0.95, _dp * 0.8), Vector3(_w * 0.2 + q * 0.09, 1.75, _dp * 0.3), 0.016, _tone(BRIGHT[q], K.PLASTIC) if q % 2 else BIRCH, 5)
	detail(true)
	box(_w * 0.5 - 0.04, _w * 0.5 + 0.04, _h * 0.48, _h * 0.55, _dp - 0.02, _dp + 0.01, BRASS)
	detail(false)


## A bar with plates, its middle at p, `long` meters.
func _barbell(p: Vector3, long: float, plates: int) -> void:
	thing("barbell")
	rod(p - Vector3(long * 0.5, 0, 0), p + Vector3(long * 0.5, 0, 0), 0.015, St.CHROME, 6)
	for s: float in [-1.0, 1.0]:
		for q in plates:
			var x := p.x + s * (long * 0.5 - 0.30 + q * 0.055)
			inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * s), Vector3(x, p.y, p.z)), func():
				turned(0, 0, [Vector2(0.03, 0.0), Vector2(0.21 - q * 0.03, 0.0), Vector2(0.21 - q * 0.03, 0.045), Vector2(0.03, 0.045)], 14, _team(K.PLASTIC) if q == 0 else BLACK))
	done()


func _sc_rack() -> void:
	for x: float in [_w * 0.5 - 0.58, _w * 0.5 + 0.58]:
		for z: float in [0.08, _dp - 0.22]:
			box(x - 0.035, x + 0.035, 0, _h, z - 0.035, z + 0.035, BLACK, SIDES | TOP)
		box(x - 0.035, x + 0.035, 0, 0.07, 0.05, _dp, BLACK)
		box(x - 0.03, x + 0.03, _h - 0.07, _h, 0.08, _dp - 0.22, BLACK)
		box(x - 0.02, x + 0.02, 0.78, 0.82, 0.08, _dp - 0.10, _team())
	for z: float in [0.08, _dp - 0.22]:
		rod(Vector3(_w * 0.5 - 0.58, _h - 0.04, z), Vector3(_w * 0.5 + 0.58, _h - 0.04, z), 0.022, BLACK, 6)
	_barbell(Vector3(_w * 0.5, 1.42, _dp - 0.15), _w, 2)
	soft(_w * 0.5 - 0.70, _w * 0.5 + 0.70, 0, 0.02, 0.04, _dp - 0.04, 0.008, _tone(Color(0.14, 0.14, 0.15), K.TREAD))


func _sc_benchpress() -> void:
	soft(_w * 0.5 - 0.15, _w * 0.5 + 0.15, 0.38, 0.46, 0.24, _dp, 0.03, _team(K.LEATHER))
	for z: float in [0.40, _dp - 0.15]:
		box(_w * 0.5 - 0.20, _w * 0.5 + 0.20, 0, 0.05, z - 0.03, z + 0.03, BLACK)
		box(_w * 0.5 - 0.03, _w * 0.5 + 0.03, 0.05, 0.38, z - 0.03, z + 0.03, BLACK)
	for x: float in [_w * 0.5 - 0.55, _w * 0.5 + 0.55]:
		box(x - 0.03, x + 0.03, 0, _h - 0.08, 0.14, 0.20, BLACK)
		box(x - 0.03, x + 0.03, 0, 0.05, 0.0, 0.60, BLACK)
		box(x - 0.03, x + 0.03, _h - 0.14, _h - 0.08, 0.18, 0.28, BLACK)
	box(_w * 0.5 - 0.55, _w * 0.5 + 0.55, 0.30, 0.35, 0.14, 0.19, BLACK)
	_barbell(Vector3(_w * 0.5, _h - 0.055, 0.24), _w, rng.randi_range(1, 3))


func _sc_dumbbells() -> void:
	for x: float in [0.05, _w - 0.10]:
		post(Vector3(x + 0.02, 0, _dp - 0.10), Vector2(0.03, 0.05), Vector3(x + 0.02, _h, 0.10), Vector2(0.03, 0.05), BLACK)
		box(x, x + 0.05, 0, 0.05, 0.05, _dp, BLACK)
	for q in 3:
		var y := 0.24 + q * (_h - 0.34) / 2.0
		var z := lerpf(_dp - 0.24, 0.16, q / 2.0)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, y, z)), func():
			box(0.03, _w - 0.03, -0.02, 0.0, -0.11, 0.13, BLACK)
			var n := int((_w - 0.1) / 0.19)
			for k in n:
				var x := 0.14 + k * (_w - 0.28) / maxf(n - 1, 1)
				var r := 0.045 + 0.012 * (2 - q)
				thing("dumbbell")
				for s: float in [-1.0, 1.0]:
					inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, r, s * 0.075 - 0.03)), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.06), Vector2(0.0, 0.06)], 6, BLACK if k % 4 else _team(K.PLASTIC)))
				rod(Vector3(x, r, -0.06), Vector3(x, r, 0.06), 0.014, St.CHROME, 5)
				done())


# ------------------------------------------------------------------ auditorium and pool

func _sc_seats() -> void:
	var n := maxi(2, roundi(_w / 0.56))
	var a := _w / n
	var c := _team(K.VELVET)
	for q in n:
		var x0 := q * a + 0.03
		var x1 := (q + 1) * a - 0.03
		inside(Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0, 0.42, 0.14)), func():
			soft(x0, x1, 0.0, _h - 0.43, -0.03, 0.05, 0.03, c)
			box(x0 + 0.02, x1 - 0.02, 0.02, _h - 0.46, -0.05, -0.03, OAKEN))
		# Seats tip up, but for some.
		if rng.randf() < 0.75:
			soft(x0, x1, 0.40, 0.80, 0.22, 0.30, 0.03, c)
		else:
			soft(x0, x1, 0.38, 0.46, 0.20, 0.60, 0.03, c)
	for q in n + 1:
		var x := clampf(q * a, 0.025, _w - 0.025)
		box(x - 0.018, x + 0.018, 0, 0.62, 0.16, 0.44, LEAD, SIDES)
		soft(x - 0.028, x + 0.028, 0.61, 0.645, 0.12, 0.56, 0.008, OAKEN)


## The house looks at its front (high z). Steps at both ends, curtains drawn halfway.
func _sc_stage() -> void:
	var y := _h
	var front_ := _dp - 0.9
	var c := _tone((_l.hue as Color).darkened(0.1), K.VELVET)
	box(0, _w, 0, y, 0, front_, _tone(Color(0.70, 0.52, 0.34), K.OAK), TOP)
	box(0, _w, 0, y, front_ - 0.02, front_, OAKEN.darkened(0.25), FRONT)
	box(0, _w, y - 0.06, y + 0.004, front_ - 0.03, front_ + 0.02, OAKEN)
	bump(0, _w, 0, y, 0, front_)
	for s: float in [0.0, 1.0]:
		var x0 := 0.15 if s == 0.0 else _w - 1.25
		for q in 4:
			var hi := y * (4 - q) / 5.0
			box(x0, x0 + 1.1, 0, hi, front_ + q * 0.22, front_ + (q + 1) * 0.22, OAKEN, SIDES | TOP)
			bump(x0, x0 + 1.1, 0, hi, front_ + q * 0.22, front_ + (q + 1) * 0.22)
	var top := float(_l.get("room", 5.0)) - 0.08
	if top < y + 1.9:
		return
	# The wall round the opening with the curtains behind it.
	var high := minf(top, y + 4.6)
	var side_ := clampf(_w * 0.10, 0.6, 1.6)
	for e: Array in [[0.0, side_], [_w - side_, _w]]:
		box(e[0], e[1], y, high, front_ - 0.62, front_ - 0.50, IVORY)
		bump(e[0], e[1], y, high, front_ - 0.62, front_ - 0.50)
	if high > y + 2.8:
		box(side_, _w - side_, high - 0.55, high, front_ - 0.62, front_ - 0.50, IVORY)
		_emblem(_w * 0.5, high - 0.28, 0.24, front_ - 0.497)
	var folds := 7
	var wide := (_w - 2.0 * side_) * 0.17
	for e: Array in [[side_ - 0.1, 1.0], [_w - side_ + 0.1, -1.0]]:
		for q in folds:
			var x := float(e[0]) + float(e[1]) * wide * (q + 0.5) / folds
			turned(x, front_ - 0.76 - 0.05 * (q % 2), [Vector2(wide / folds * 0.75, y), Vector2(wide / folds * 0.70, high - 0.06)], 6, c)
	var n := maxi(3, int(_w / 0.9))
	for q in n:
		box(side_ + (_w - 2.0 * side_) * q / n, side_ + (_w - 2.0 * side_) * (q + 1) / n, high - 0.80 - 0.12 * (q % 2), high - 0.08, front_ - 0.72, front_ - 0.68, c.darkened(0.12), FRONT)
	box(0.05, _w - 0.05, y, high, 0.06, 0.08, _tone(Color(0.10, 0.10, 0.12), K.VELVET), FRONT)
	# What is left of the last play.
	soft(_w * 0.36, _w * 0.36 + 0.9, y, y + 0.45, 0.8, 1.4, 0.03, OAKEN)
	box(_w * 0.60, _w * 0.60 + 1.5, y, y + 1.7, 0.60, 0.63, _tone(Color(0.52, 0.70, 0.84), K.PAINT))
	box(_w * 0.60 + 0.3, _w * 0.60 + 1.1, y, y + 1.1, 0.63, 0.65, _tone(BRIGHT[0], K.PAINT))
	box(_w * 0.60 + 0.6, _w * 0.60 + 0.85, y, y + 0.65, 0.65, 0.66, BLACK, FRONT)


func _sc_lectern() -> void:
	post(Vector3(_w * 0.5, 0, _dp * 0.5), Vector2(_w * 0.42, _dp * 0.42), Vector3(_w * 0.5, _h - 0.12, _dp * 0.5), Vector2(_w * 0.48, _dp * 0.46), OAKEN)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, _h - 0.12, 0)), func(): soft(0, _w, 0, 0.10, 0, _dp, 0.012, OAKEN))
	_emblem(_w * 0.5, _h * 0.56, _w * 0.30, _dp * 0.96 + 0.004)
	detail(true)
	_cable(Vector3(_w * 0.5, _h - 0.02, _dp * 0.5), Vector3(_w * 0.5, _h + 0.20, _dp * 0.3), -0.05, 0.006)
	_ball(Vector3(_w * 0.5, _h + 0.21, _dp * 0.29), 0.02, BLACK)
	detail(false)


## A rim to step over with the water in it, lanes along x.
func _sc_pool() -> void:
	const RIM := 0.45
	var tile := _tone(Color(0.80, 0.86, 0.88), K.TILES)
	for e: Array in [[0.0, _w, 0.0, RIM], [0.0, _w, _dp - RIM, _dp], [0.0, RIM, RIM, _dp - RIM], [_w - RIM, _w, RIM, _dp - RIM]]:
		box(e[0], e[1], 0, _h, e[2], e[3], tile, SIDES | TOP)
		bump(e[0], e[1], 0, _h, e[2], e[3])
	var y := _h - 0.12
	flat(RIM, _w - RIM, RIM, _dp - RIM, y, WATER)
	bump(RIM, _w - RIM, 0, 0.10, RIM, _dp - RIM)
	var n := clampi(int((_dp - 2.0 * RIM) / 2.1), 2, 8)
	var a := (_dp - 2.0 * RIM) / n
	for q in n:
		var z := RIM + a * (q + 0.5)
		# The black line on the bottom, seen through the water.
		box(RIM + 1.2, _w - RIM - 1.2, y + 0.002, y + 0.003, z - 0.13, z + 0.13, _tone(Color(0.10, 0.26, 0.40), K.ENAMEL), TOP)
		if q > 0:
			var c := 0
			var x := RIM
			while x < _w - RIM - 0.05:
				var x1 := minf(x + 1.2, _w - RIM)
				rod(Vector3(x, y + 0.02, z - a * 0.5), Vector3(x1, y + 0.02, z - a * 0.5), 0.05, _team(K.PLASTIC) if c % 2 else _second(K.PLASTIC), 6)
				x = x1
				c += 1
		# Starting blocks with the number of the lane.
		post(Vector3(0.22, _h, z), Vector2(0.10, 0.16), Vector3(0.24, _h + 0.44, z), Vector2(0.10, 0.18), WHITE)
		inside(Transform3D(Basis(Vector3.BACK, -0.14), Vector3(0.24, _h + 0.46, z)), func(): soft(-0.24, 0.24, -0.02, 0.02, -0.25, 0.25, 0.01, _team(K.TREAD)))
	detail(true)
	for z: float in [RIM + 0.7, _dp - RIM - 0.7]:
		for s: float in [-0.25, 0.25]:
			bar([Vector3(_w - 0.10, _h, z + s), Vector3(_w - 0.14, _h + 0.75, z + s), Vector3(_w - 0.50, _h + 0.75, z + s), Vector3(_w - 0.60, _h - 0.1, z + s)], 0.02, St.CHROME, 6)
	detail(false)


func _sc_guard() -> void:
	for x: float in [0.05, _w - 0.05]:
		bar([Vector3(x, 0, 0.05), Vector3(x, _h - 0.55, 0.22), Vector3(x, _h, 0.18)], 0.024, WHITE, 6)
		rod(Vector3(x, 0, _dp - 0.05), Vector3(x, _h - 0.55, 0.62), 0.024, WHITE, 6)
	for q in 5:
		var t := q / 5.0
		rod(Vector3(0.05, 0.20 + t * 1.35, lerpf(_dp - 0.10, 0.64, t)), Vector3(_w - 0.05, 0.20 + t * 1.35, lerpf(_dp - 0.10, 0.64, t)), 0.018, WHITE, 5)
	soft(0.05, _w - 0.05, _h - 0.58, _h - 0.52, 0.16, 0.66, 0.02, RED)
	soft(0.08, _w - 0.08, _h - 0.32, _h - 0.02, 0.15, 0.20, 0.02, RED)
	detail(true)
	_word("GUARD", _w * 0.5, _h - 0.23, 0.12, 0.205, WHITE, _w - 0.24)
	detail(false)


func _sc_kickboards() -> void:
	_casters(0.05, 0.04)
	soft(0, _w, 0.08, 0.12, 0, _dp, 0.006, STEEL)
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.1, p.y), Vector3(p.x, _h, p.y), 0.014, STEEL, 5)
	rod(Vector3(0.02, _h, _dp - 0.02), Vector3(_w - 0.02, _h, _dp - 0.02), 0.012, STEEL, 5)
	var n := int((_w - 0.10) / 0.055)
	for q in n:
		thing("kickboard")
		soft(0.05 + q * 0.055, 0.05 + q * 0.055 + 0.035, 0.12, 0.12 + rng.randf_range(0.40, 0.44), 0.08, _dp - 0.10, 0.012, _tone(BRIGHT[(q / 3) % 6], K.PLASTIC))
		done()
	rod(Vector3(0.06, 0.74, _dp * 0.3), Vector3(_w - 0.06, 0.74, _dp * 0.3), 0.06, _tone(BRIGHT[2], K.PLASTIC), 7)
	rod(Vector3(0.06, 0.74, _dp * 0.6), Vector3(_w - 0.06, 0.74, _dp * 0.6), 0.06, _tone(BRIGHT[1], K.PLASTIC), 7)


# ------------------------------------------------------------------ offices, the nurse, quiet rooms, stores

func _sc_counter() -> void:
	var c := OAKEN if int(_l.theme) % 2 else BIRCH
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w, 0, _dp)), func(): _cabinet(0, _w, _h - 0.32, _dp - 0.14, c, 4))
	box(0, _w, 0.0, _h - 0.05, _dp - 0.10, _dp - 0.06, c)
	for q in maxi(2, roundi(_w / 0.8)):
		var n := maxi(2, roundi(_w / 0.8))
		box(_w * q / n + 0.05, _w * (q + 1) / n - 0.05, 0.12, _h - 0.16, _dp - 0.06, _dp - 0.045, c.lightened(0.07), FRONT | SIDES)
	soft(-0.01, _w + 0.01, _h - 0.05, _h, _dp - 0.42, _dp, 0.010, _tone(Color(0.72, 0.70, 0.66), K.FORMICA))
	soft(0, _w, _h - 0.34, _h - 0.30, 0.02, _dp - 0.10, 0.006, _tone(Color(0.72, 0.70, 0.66), K.FORMICA))
	detail(true)
	# A bell, the sign-in sheet, late slips, a little flag, the screen of the secretary.
	turned(_w * 0.42, _dp - 0.16, [Vector2(0.045, _h), Vector2(0.042, _h + 0.02), Vector2(0.02, _h + 0.045), Vector2(0.0, _h + 0.055)], 9, BRASS)
	box(_w * 0.60, _w * 0.60 + 0.23, _h, _h + 0.008, _dp - 0.32, _dp - 0.04, DARK_WOOD, TOP | SIDES)
	box(_w * 0.61, _w * 0.61 + 0.20, _h + 0.009, _h + 0.010, _dp - 0.31, _dp - 0.05, PAPER, TOP)
	for q in 3:
		soft(_w * 0.82 + q * 0.09, _w * 0.82 + q * 0.09 + 0.07, _h, _h + 0.06, _dp - 0.2, _dp - 0.12, 0.004, _tone(BRIGHT[q], K.PLASTIC))
	_display(Vector3(_w * 0.24, _h - 0.08, _dp - 0.52), 0.48, 0.30, "SC_SLIDE", 0.05, BLACK, PI)
	detail(false)


func _sc_mailboxes() -> void:
	var c := OAKEN if int(_l.theme) % 2 else BIRCH
	box(0, _w, 0, _h, 0, 0.02, c)
	var n := roundi(_w / 0.28)
	var rows := 7
	for q in n + 1:
		var x := lerpf(0.0, _w - 0.018, float(q) / n)
		box(x, x + 0.018, 0, _h, 0.02, _dp, c, ALL & ~BACK)
	for r in rows + 1:
		var y := lerpf(0.0, _h - 0.018, float(r) / rows)
		box(0.01, _w - 0.01, y, y + 0.018, 0.02, _dp - 0.01, c, FRONT | TOP | BOTTOM)
	front(0.01, _w - 0.01, 0.01, _h - 0.01, 0.022, c.darkened(0.45))
	detail(true)
	for q in n:
		for r in rows:
			if rng.randf() < 0.6:
				var x := lerpf(0.0, _w, float(q) / n) + 0.03
				var y := lerpf(0.0, _h - 0.018, float(r) / rows) + 0.018
				box(x, x + 0.20, y, y + rng.randf_range(0.01, 0.07), 0.06, _dp - 0.02, PAPER if rng.randf() < 0.6 else _tone(St.pick(rng, BRIGHT), K.CARDBOARD), FRONT | TOP)
	detail(false)


func _sc_cot() -> void:
	for p in _corners(0.08):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, 0.34, p.y), 0.018, STEEL, 5)
	soft(0.02, _w - 0.02, 0.32, 0.36, 0.02, _dp - 0.02, 0.01, STEEL)
	soft(0, _w, 0.36, _h - 0.02, 0, _dp, 0.04, _tone(Color(0.36, 0.52, 0.50), K.LEATHER))
	box(0.10, _w - 0.10, _h - 0.02, _h - 0.017, 0.02, _dp - 0.02, PAPER, TOP)
	soft(0.12, _w - 0.12, _h - 0.03, _h + 0.06, 0.06, 0.38, 0.04, PILLOW)
	soft(0.0, _w, _h - 0.10, _h + 0.01, _dp * 0.62, _dp - 0.02, 0.03, _team(K.KNIT))


func _sc_bubbles() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(_w * 0.5, 0.0), Vector2(_w * 0.5, 0.34), Vector2(_w * 0.46, 0.40), Vector2(0.0, 0.40)], 12, _tone(BRIGHT[4], K.LEATHER))
	turned(c.x, c.y, [Vector2(0.09, 0.40), Vector2(0.09, _h - 0.05)], 12, _tone([Color(0.40, 0.72, 0.92), Color(0.66, 0.46, 0.90), Color(0.42, 0.86, 0.70)][rng.randi() % 3], K.ENAMEL))
	turned(c.x, c.y, [Vector2(0.11, _h - 0.06), Vector2(0.11, _h - 0.01), Vector2(0.0, _h)], 10, WHITE)
	detail(true)
	for q in 12:
		var a := q * 2.4
		_ball(Vector3(c.x + cos(a) * 0.088, 0.48 + q * (_h - 0.6) / 12.0, c.y + sin(a) * 0.088), 0.014 + 0.006 * (q % 3), WHITE)
	detail(false)


func _sc_swing() -> void:
	for x: float in [0.05, _w - 0.05]:
		bar([Vector3(x, 0, 0.05), Vector3(x, _h, _dp * 0.5), Vector3(x, 0, _dp - 0.05)], 0.03, _tone(BRIGHT[1], K.PLASTIC), 7)
	rod(Vector3(0.05, _h, _dp * 0.5), Vector3(_w - 0.05, _h, _dp * 0.5), 0.03, _tone(BRIGHT[1], K.PLASTIC), 7)
	var c := Vector2(_w * 0.5, _dp * 0.5)
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.28, 0.28]:
			rod(Vector3(c.x + x, 0.50, c.y + z), Vector3(c.x + x * 0.3, _h - 0.02, c.y), 0.012, IVORY, 4)
	soft(c.x - 0.42, c.x + 0.42, 0.44, 0.54, c.y - 0.34, c.y + 0.34, 0.04, _tone(BRIGHT[3], K.LEATHER))


func _sc_scrubber() -> void:
	soft(0.06, _w - 0.06, 0.14, 0.70, 0.30, _dp - 0.20, 0.08, _tone(Color(0.16, 0.42, 0.66), K.PLASTIC))
	soft(0.04, _w - 0.04, 0.68, 0.76, 0.26, _dp - 0.24, 0.03, GREY)
	turned(_w * 0.5, _dp - 0.28, [Vector2(0.27, 0.02), Vector2(0.27, 0.12), Vector2(0.20, 0.16)], 12, BLACK)
	box(0.0, _w, 0.02, 0.08, 0.20, 0.26, BLACK)
	for x: float in [0.10, _w - 0.10]:
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.03, 0.12, 0.46)), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.12, 0.06), Vector2(0.0, 0.06)], 10, BLACK))
	bar([Vector3(0.12, 0.70, 0.34), Vector3(0.12, _h - 0.05, 0.12), Vector3(_w - 0.12, _h - 0.05, 0.12), Vector3(_w - 0.12, 0.70, 0.34)], 0.018, BLACK, 6)
	soft(_w * 0.5 - 0.14, _w * 0.5 + 0.14, _h - 0.16, _h, 0.12, 0.24, 0.02, GREY)
	detail(true)
	_cable(Vector3(_w * 0.5, 0.60, 0.30), Vector3(_w * 0.5, 0.06, 0.22), 0.08, 0.02, GREY)
	detail(false)


func _sc_mopsink() -> void:
	var c := _tone(Color(0.74, 0.73, 0.69), K.TERRAZZO)
	for e: Array in [[0.0, _w, 0.0, 0.05], [0.0, _w, _dp - 0.05, _dp], [0.0, 0.05, 0.05, _dp - 0.05], [_w - 0.05, _w, 0.05, _dp - 0.05]]:
		box(e[0], e[1], 0, _h, e[2], e[3], c, SIDES | TOP)
	flat(0.05, _w - 0.05, 0.05, _dp - 0.05, 0.06, c.darkened(0.2))
	rod(Vector3(_w * 0.5, 0.96, 0.0), Vector3(_w * 0.5, 0.94, 0.16), 0.018, St.CHROME, 6)
	detail(true)
	_cable(Vector3(_w * 0.5, 0.92, 0.16), Vector3(_w * 0.4, 0.20, 0.3), 0.05, 0.012, _tone(BRIGHT[3], K.PLASTIC))
	rod(Vector3(_w * 0.75, 0.10, 0.20), Vector3(_w * 0.85, 1.50, 0.04), 0.012, BIRCH, 5)
	turned(_w * 0.75, 0.20, [Vector2(0.10, 0.06), Vector2(0.07, 0.24), Vector2(0.02, 0.30)], 8, _tone(Color(0.78, 0.76, 0.70), K.KNIT))
	detail(false)


func _sc_chairstack() -> void:
	var n := 7
	var c := _sc_shell()
	for q in n:
		var y := q * (_h - 0.85) / (n - 1)
		soft(0.04, _w - 0.04, 0.44 + y, 0.47 + y, 0.18 + q * 0.012, _dp - 0.10 + q * 0.008, 0.012, c)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.58 + y, 0.16 + q * 0.012)), func(): soft(0.05, _w - 0.05, 0.0, 0.24, -0.012, 0.012, 0.010, c))
	for x: float in [0.04, _w - 0.04]:
		for z: float in [0.10, _dp - 0.06]:
			rod(Vector3(x, 0, z), Vector3(x, 0.44, z), 0.012, St.CHROME, 5)
			rod(Vector3(x + 0.012, 0.10, z), Vector3(x + 0.012, 0.52, z + 0.012), 0.012, St.CHROME, 5)


func _sc_janitorshelf() -> void:
	for p in _corners(0.02):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h, p.y), 0.016, LEAD, 5)
	for q in 4:
		var y := 0.12 + q * (_h - 0.45) / 3.0
		box(0.02, _w - 0.02, y - 0.02, y, 0.02, _dp - 0.02, LEAD)
		var x := 0.06
		while x < _w - 0.16:
			var k := rng.randi() % 5
			if k == 0:
				thing("carton")
				soft(x, x + 0.28, y, y + 0.26, 0.05, _dp - 0.05, 0.004, KRAFT)
				done()
				x += 0.32
			elif k == 1:
				for r in 3:
					thing("toilet_paper")
					turned(x + 0.06, _dp * 0.5, [Vector2(0.055, y + r * 0.10), Vector2(0.055, y + r * 0.10 + 0.095), Vector2(0.0, y + r * 0.10 + 0.095)], 8, WHITE)       # paper rolls
					done()
				x += 0.15
			elif k == 2:
				thing("spray_cleaner")
				soft(x, x + 0.13, y, y + 0.20, _dp * 0.3, _dp * 0.65, 0.02, _tone(St.pick(rng, [BRIGHT[0], BRIGHT[1], BRIGHT[2]]), K.PLASTIC))
				turned(x + 0.065, _dp * 0.47, [Vector2(0.02, y + 0.20), Vector2(0.02, y + 0.25)], 6, WHITE)
				done()
				x += 0.16
			elif k == 3:
				thing("bleach")
				turned(x + 0.045, _dp * 0.55, [Vector2(0.04, y), Vector2(0.04, y + 0.16), Vector2(0.015, y + 0.21), Vector2(0.02, y + 0.26)], 7, _tone(St.pick(rng, BRIGHT), K.PLASTIC))
				done()
				x += 0.11
			else:
				thing("bucket")
				turned(x + 0.13, _dp * 0.5, [Vector2(0.11, y), Vector2(0.13, y + 0.24)], 9, YELLOW)
				done()
				x += 0.30


func _sc_supplies() -> void:
	var c := _tone(Color(0.62, 0.62, 0.58), K.STEEL)
	box(0, _w, 0, _h, 0, 0.015, c)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0, _h, 0.015, _dp, c)
	for q in 5:
		var y := 0.06 + q * (_h - 0.10) / 4.0
		box(0.03, _w - 0.03, y - 0.02, y, 0.015, _dp - 0.01, c, FRONT | TOP | BOTTOM)
		if q == 4:
			break
		var x := 0.05
		while x < _w - 0.14:
			var k := rng.randi() % 5
			if k <= 1:
				for r in rng.randi_range(2, 5):
					thing("paper_ream")
					soft(x, x + 0.23, y + r * 0.055, y + r * 0.055 + 0.05, 0.05, 0.36, 0.003, PAPER if k == 0 else _tone(BRIGHT[(r + q) % 6], K.CARDBOARD))        # reams of paper, notebooks
					done()
				x += 0.26
			elif k == 2:
				thing("storage_box")
				soft(x, x + 0.24, y, y + 0.17, 0.04, _dp - 0.05, 0.015, _tone(St.pick(rng, BRIGHT), K.PLASTIC))
				done()
				x += 0.27
			elif k == 3:
				for r in 3:
					thing("glue")
					turned(x + 0.04 + r * 0.075, _dp * 0.6, [Vector2(0.033, y), Vector2(0.033, y + 0.13), Vector2(0.014, y + 0.16), Vector2(0.0, y + 0.19)], 7, _tone(BRIGHT[(r + q) % 6], K.PLASTIC))     # paint
					done()
				x += 0.25
			else:
				thing("crayons")
				soft(x, x + 0.16, y, y + 0.22, 0.05, 0.34, 0.004, _tone(Color(0.96, 0.74, 0.16), K.CARDBOARD))
				done()
				x += 0.18
