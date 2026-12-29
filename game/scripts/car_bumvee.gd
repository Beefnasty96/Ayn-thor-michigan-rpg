class_name CarBumVee
extends RefCounted
## What makes a Bum Vee of a car, drawn into a CarMaker for shapes with "hull": the broad hood that slopes down to the fenders, the face with
## seven slots and round lights, the black bumper between the wheels, the upright windshield in two panes and the marks on the doors.
## hull "wagon" or "bed": the back is that of any wagon or pickup. "slant": the roof slopes down to the tail. "camper": a box to live in stands
## on it, with a door at its right side, steps and a bed over the cab (see `camper` in CarCatalog.SHAPES and Car.back_way()).

const EDGE := 0.86                   ## the face is so wide (half), the fenders bend back from there
const FOOT := 0.74                   ## the fenders end this high ahead of the wheels
const RUBBER := Color(0.10, 0.10, 0.10)
const PLY := Color(0.60, 0.47, 0.31)
const PALE := Color(0.74, 0.71, 0.63)
const FLOOR := Color(0.33, 0.31, 0.28)

var m: CarMaker
var s := {}
var near := true


static func draw(maker: CarMaker, near_: bool) -> void:
	var b := CarBumVee.new()
	b.m = maker
	b.s = maker.s
	b.near = near_
	maker.part = CarMaker.NONE
	b._hood()
	b._face()
	b._bumper()
	if near_:
		b._windshield()
		b._doors()
		b._tub()
	match String(maker.s.hull):
		"slant": b._slant()
		"camper": b._camper()
	maker.part = CarMaker.NONE


func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col := Color.WHITE, mat := CarMaker.PAINT) -> void:
	m.box(minf(x0, x1), maxf(x0, x1), y0, y1, z0, z1, mat, col)


## The openings for the wheels: straight edges, wider at the bottom.
static func arch(at: float, r: float, front: bool) -> PackedVector2Array:
	var top := r * 2.0 + 0.055
	var a := r + 0.13
	var out := PackedVector2Array([Vector2(at - a - 0.02, 0.10), Vector2(at - a, FOOT - 0.10), Vector2(at - r * 0.80, top), Vector2(at + r * 0.80, top), Vector2(at + a, FOOT - 0.10), Vector2(at + a + 0.02, 0.10)])
	if front:
		out[0].x = at - r - 0.10
		out[1].x = at - r - 0.09
	return out


# ------------------------------------------------------------------ the front

## How high the hood is in its middle.
func _top(z: float) -> float:
	return lerpf(m.shoulder(0.0) + 0.075, float(s.cowl) + 0.085, clampf(z / float(s.s_cowl), 0.0, 1.0))


func _hood() -> void:
	var to := float(s.s_cowl) - 0.02
	var stops := [0.03, 0.13, 0.62, to] if near else [0.03, to]
	var rows := []
	for z: float in stops:
		var y := _top(z) - (0.028 if z < 0.05 and near else 0.0)
		var t := lerpf(0.70, 0.82, z / to)
		var f := m.shoulder(z)
		var w := m.half(z, f)
		rows.append([m._v(-w, f, maxf(z, _lead(w))), m._v(-t - 0.13, f + 0.012, z), m._v(-t, y, z), m._v(t, y, z), m._v(t + 0.13, f + 0.012, z), m._v(w, f, maxf(z, _lead(w)))])
	for i in rows.size() - 1:
		for k in 5:
			m.part = CarMaker.HOOD if k in [1, 2, 3] else CarMaker.NONE
			m.quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector3(k - 2, 2.5, 0), CarMaker.PAINT, Color.WHITE)
	m.part = CarMaker.HOOD
	var end: Array = rows[-1]
	m.quad(end[1], end[2], end[3], end[4], Vector3(0, 0, 1), CarMaker.PAINT, Color.WHITE * 0.7)
	# The grille in it, over the radiator.
	var a := 0.60 if near else 0.62
	var b := to - 0.10
	var lift := 0.008
	var v := func(x: float, z: float, up: float) -> Vector3: return m._v(x, _top(z) + up, z)
	m.quad(v.call(-0.40, a, lift), v.call(0.40, a, lift), v.call(0.52, b, lift), v.call(-0.52, b, lift), Vector3.UP, CarMaker.SOLID, RUBBER * 0.8)
	if near:
		for k in 7:
			var z := lerpf(a + 0.03, b - 0.03, k / 6.0)
			var w := lerpf(0.39, 0.50, k / 6.0)
			m.quad(v.call(-w, z - 0.018, lift + 0.004), v.call(w, z - 0.018, lift + 0.004), v.call(w, z + 0.018, lift + 0.018), v.call(-w, z + 0.018, lift + 0.018), Vector3.UP, CarMaker.SOLID, CarMaker.STEEL * 0.62)
		for side: float in [-1.0, 1.0]:
			# Its seams, two latches, a handle to lift it by.
			for i in rows.size() - 1:
				var p: Vector3 = (rows[i][1 if side < 0.0 else 4] as Vector3) + Vector3(0, 0.004, 0)
				var q: Vector3 = (rows[i + 1][1 if side < 0.0 else 4] as Vector3) + Vector3(0, 0.004, 0)
				m.quad(p - Vector3(0.007, 0, 0), p + Vector3(0.007, 0, 0), q + Vector3(0.007, 0, 0), q - Vector3(0.007, 0, 0), Vector3.UP, CarMaker.LINE, CarMaker.BLACK)
			var y := m.shoulder(to - 0.22) + 0.012
			_box(side * 0.955, side * 0.985, y, y + 0.05, to - 0.30, to - 0.12, RUBBER, CarMaker.SOLID)
			_box(side * 0.44, side * 0.62, _top(0.20), _top(0.20) + 0.028, 0.18, 0.21, RUBBER, CarMaker.SOLID)
	m.part = CarMaker.NONE


## So far behind the face the corner of a fender is, x meters out.
func _lead(x: float) -> float:
	return clampf((x - EDGE) / 0.18, 0.0, 1.0) * 0.13


func _face() -> void:
	var y0 := m.b1
	var y1 := _top(0.0) - 0.03
	var yf := m.shoulder(0.05) + 0.012
	var z := 0.03
	var ahead := Vector3(0, 0, -1)
	var white := Color.WHITE
	m.quad(m._v(-EDGE, y0, z), m._v(EDGE, y0, z), m._v(EDGE, yf, z), m._v(-EDGE, yf, z), ahead, CarMaker.PAINT, white)
	m.quad(m._v(-EDGE + 0.03, yf, z), m._v(EDGE - 0.03, yf, z), m._v(0.70, y1, z), m._v(-0.70, y1, z), ahead, CarMaker.PAINT, white)
	var w := m.half(0.16, y0)
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side * 0.7, 0, -1)
		m.quad(m._v(side * EDGE, y0, z), m._v(side * w, FOOT, 0.16), m._v(side * m.half(0.16, yf), m.shoulder(0.16), 0.16), m._v(side * EDGE, yf, z), out, CarMaker.PAINT, white)
		# Lights: a socket and a round lamp, and one that blinks on the fender.
		var c := m._v(side * 0.665, lerpf(y0, y1, 0.52), z)
		if near:
			m._disc(c + Vector3(0, 0, -0.004), 0.122, CarMaker.SOLID, RUBBER, -1.0, 12)
			m._disc(c + Vector3(0, 0, -0.012), 0.112, CarMaker.PAINT, white * 0.72, -1.0, 12)
		m.part = CarMaker.HEAD_L if side < 0.0 else CarMaker.HEAD_R
		m._disc(c + Vector3(0, 0, -0.024), 0.092 if near else 0.10, CarMaker.LAMP, CarMaker.LENS, -1.0, 12 if near else 6)
		m.part = CarMaker.NONE
		if near:
			var n := out.normalized()
			var o := m._v(side * 0.945, lerpf(FOOT, yf, 0.62), 0.095) + n * 0.006
			_lamp(o, n, 0.072, 0.060)
			# And one on its side, behind the light.
			var p := Vector2(0.33, m.shoulder(0.33) - 0.055)
			_lamp(m._v(side * m.half(p.x, p.y), p.y, p.x), Vector3(side, 0, 0), 0.036, 0.024)
	# Seven slots.
	var h0 := y0 + 0.055
	var h1 := y1 - 0.06
	if not near:
		m.quad(m._v(-0.47, h0, z - 0.012), m._v(0.47, h0, z - 0.012), m._v(0.47, h1, z - 0.012), m._v(-0.47, h1, z - 0.012), ahead, CarMaker.SOLID, RUBBER)
		return
	for k in 7:
		var x := (k - 3) * 0.128
		var ring := []
		for q: Array in [[-0.030, h0 + 0.03], [-0.012, h0], [0.012, h0], [0.030, h0 + 0.03], [0.030, h1 - 0.03], [0.012, h1], [-0.012, h1], [-0.030, h1 - 0.03]]:
			ring.append(m._v(x + float(q[0]) * 1.12, q[1], z - 0.005))
		for q in range(1, 7):
			m.tri(ring[0], ring[q], ring[q + 1], ahead, CarMaker.SOLID, RUBBER * 0.75)


## An amber lamp on a plate of metal: n is where it looks.
func _lamp(o: Vector3, n: Vector3, w: float, h: float) -> void:
	var x := n.cross(Vector3.UP).normalized() * w
	var y := Vector3.UP * h
	var up := n * 0.03
	m.quad(o - x - y, o + x - y, o + x + y, o - x + y, n, CarMaker.SOLID, RUBBER)
	x *= 0.76
	y *= 0.76
	m.quad(o - x - y + up, o + x - y + up, o + x + y + up, o - x + y + up, n, CarMaker.BLINK, CarMaker.AMBER)
	for e: Array in [[-x - y, x - y], [x - y, x + y], [x + y, -x + y], [-x + y, -x - y]]:
		m.quad(o + e[0], o + e[1], o + (e[1] as Vector3) + up, o + (e[0] as Vector3) + up, (e[0] as Vector3) + (e[1] as Vector3), CarMaker.SOLID, CarMaker.AMBER * 0.7)


## A steel channel between the front wheels, with hooks and shackles; for some a guard of pipes before the lights.
func _bumper() -> void:
	var y0 := m.b1 - 0.225
	var y1 := m.b1 - 0.005
	var col := CarMaker.CHROME if m.look.has("chrome") else RUBBER * 1.25
	_box(-0.72, 0.72, y0, y1, -0.10, 0.04, col, CarMaker.SOLID)
	m.quad(m._v(-0.62, m.low + 0.10, 0.05), m._v(0.62, m.low + 0.10, 0.05), m._v(0.62, y0 + 0.02, 0.05), m._v(-0.62, y0 + 0.02, 0.05), Vector3(0, 0, -1), CarMaker.SOLID, CarMaker.UNDER)
	if not near:
		return
	_box(-0.70, 0.70, y0 + 0.05, y1 - 0.05, -0.104, -0.09, col * 0.7, CarMaker.SOLID)
	for side: float in [-1.0, 1.0]:
		for x: float in [0.30, 0.56]:
			_box(side * (x - 0.022), side * (x + 0.022), y0 + 0.03, y1 - 0.03, -0.17, -0.10, CarMaker.STEEL * 0.55, CarMaker.SOLID)
		m.tube(m._v(side * 0.24, y0 + 0.11, -0.16), m._v(side * 0.36, y0 + 0.11, -0.16), 0.042, CarMaker.SOLID, CarMaker.STEEL * 0.45, 7, true)
	if m.look.has("guard"):
		var tone := Color.WHITE * 0.92
		var top := m.shoulder(0.0) + 0.02
		var p := func(x: float, y: float, z: float) -> Vector3: return m._v(x, y, z)
		for y: float in [m.b1 + 0.03, top]:
			m.tube(p.call(-0.90, y, -0.20), p.call(0.90, y, -0.20), 0.020, CarMaker.PAINT, tone, 5)
			for side: float in [-1.0, 1.0]:
				m.tube(p.call(side * 0.90, y, -0.20), p.call(side * 1.05, y, 0.10), 0.020, CarMaker.PAINT, tone, 5)
		for x: float in [-1.05, -0.90, -0.42, 0.42, 0.90, 1.05]:
			var z := 0.10 if absf(x) > 1.0 else -0.20
			m.tube(p.call(x, m.b1 + 0.03 if absf(x) > 0.5 else y0 + 0.02, z), p.call(x, top, z), 0.020, CarMaker.PAINT, tone, 5)


## What one sees when the hood is up: a tub between the wheels with the engine in it.
func _tub() -> void:
	var to := float(s.s_cowl) - 0.06
	var bottom := m.low + 0.10
	var top := float(s.r) * 2.0 + 0.045
	var w := 0.62
	var dark := CarMaker.UNDER * 1.4
	m.quad(m._v(-w, bottom, 0.08), m._v(w, bottom, 0.08), m._v(w, bottom, to), m._v(-w, bottom, to), Vector3.UP, CarMaker.SOLID, CarMaker.UNDER)
	for side: float in [-1.0, 1.0]:
		m.quad(m._v(side * w, bottom, 0.08), m._v(side * w, top, 0.08), m._v(side * w, top, to), m._v(side * w, bottom, to), Vector3(-side, 0, 0), CarMaker.SOLID, dark)
		m.quad(m._v(side * w, bottom, 0.08), m._v(side * w, top, 0.08), m._v(side * w, top, to), m._v(side * w, bottom, to), Vector3(side, 0, 0), CarMaker.SOLID, CarMaker.UNDER)
		m.quad(m._v(side * w, top, 0.08), m._v(side * 1.0, top, 0.14), m._v(side * 1.0, top, to), m._v(side * w, top, to), Vector3.UP, CarMaker.SOLID, dark)
		m.quad(m._v(side * w, top - 0.004, 0.08), m._v(side * 1.0, top - 0.004, 0.14), m._v(side * 1.0, top - 0.004, to), m._v(side * w, top - 0.004, to), Vector3.DOWN, CarMaker.SOLID, CarMaker.UNDER)
	for e: Array in [[to, -1.0], [0.08, 1.0]]:
		m.quad(m._v(-w, bottom, e[0]), m._v(w, bottom, e[0]), m._v(w, float(s.cowl) - 0.02 if e[1] < 0.0 else top, e[0]), m._v(-w, float(s.cowl) - 0.02 if e[1] < 0.0 else top, e[0]), Vector3(0, 0, e[1]), CarMaker.SOLID, dark)
	var mid := 0.74
	var y := top - 0.02
	_box(-0.25, 0.25, bottom, y - 0.12, mid - 0.34, mid + 0.34, CarMaker.STEEL * 0.8, CarMaker.SOLID)
	for x: float in [-0.18, 0.18]:
		_box(x - 0.09, x + 0.09, y - 0.12, y - 0.04, mid - 0.31, mid + 0.31, Color(0.22, 0.27, 0.20), CarMaker.SOLID)
	m.tube(m._v(0, y - 0.06, mid), m._v(0, y + 0.02, mid), 0.16, CarMaker.SOLID, RUBBER * 1.2, 10, true)
	_box(0.36, 0.58, bottom + 0.14, y - 0.06, to - 0.40, to - 0.16, RUBBER * 1.1, CarMaker.SOLID)
	_box(0.38, 0.42, y - 0.06, y - 0.03, to - 0.34, to - 0.30, CarMaker.RED, CarMaker.SOLID)
	_box(0.52, 0.56, y - 0.06, y - 0.03, to - 0.34, to - 0.30, CarMaker.STEEL, CarMaker.SOLID)
	_box(-0.56, -0.36, bottom + 0.15, y - 0.05, to - 0.38, to - 0.16, Color(0.60, 0.62, 0.58), CarMaker.SOLID)
	_box(-0.50, 0.50, bottom + 0.05, y - 0.02, 0.12, 0.18, RUBBER, CarMaker.SOLID)


## The post between the two panes, and wipers that hang from above.
func _windshield() -> void:
	var y := m.shoulder(s.s_cowl)
	var a := m._v(0, y, float(s.s_cowl) - 0.014)
	var b := m._v(0, m.high - 0.035, float(s.s_roof) - 0.014)
	var w := Vector3(0.045, 0, 0)
	m.quad(a - w, a + w, b + w, b - w, Vector3(0, 0.3, -1), CarMaker.PAINT, Color.WHITE)
	var back := Vector3(0, 0, 0.034)
	m.quad(a - w + back, a + w + back, b + w + back, b - w + back, Vector3(0, -0.3, 1), CarMaker.INDOORS, m.cabin * 0.8)
	for side: float in [-1.0, 1.0]:
		var p := b.lerp(a, 0.10) + Vector3(side * 0.52, 0, -0.02)
		var q := b.lerp(a, 0.70) + Vector3(side * 0.24, 0, -0.02)
		m.tube(p, q, 0.009, CarMaker.SOLID, RUBBER, 4)
		m.tube(q + Vector3(-0.05, 0.16, 0.0), q + Vector3(0.05, -0.14, 0.0), 0.012, CarMaker.SOLID, RUBBER, 4)
		_box(side * 0.49, side * 0.55, p.y - 0.03, p.y + 0.03, p.z + m.zero - 0.02, p.z + m.zero + 0.02, RUBBER, CarMaker.SOLID)
	# The roof stands over it a little, like a brow.
	_box(-m.roof_w + 0.02, m.roof_w - 0.02, m.high - 0.045, m.high - 0.012, float(s.s_roof) - 0.035, float(s.s_roof) + 0.02)


## An X pressed into each door, big hinges, a square mirror on an arm.
func _doors() -> void:
	var d: Array = s.s_door
	var sill: float = m.low + float(s.get("sill", 0.09))
	for side: float in [-1.0, 1.0]:
		for k in d.size() - 1:
			m.part = (CarMaker.DOOR_FL if side < 0.0 else CarMaker.DOOR_FR) + k * 2
			var a: float = d[k] + 0.07
			var b: float = d[k + 1] - 0.07
			var lo := sill + 0.07
			var hi := m.shoulder(a) - 0.09
			for e: Array in [[Vector2(a, lo), Vector2(b, hi)], [Vector2(a, hi), Vector2(b, lo)]]:
				var dir := (e[1] as Vector2) - (e[0] as Vector2)
				var n := dir.normalized().orthogonal() * 0.012
				for q: Array in [[n, 0.70], [-n, 1.12]]:
					var o: Vector2 = q[0]
					var poly := PackedVector2Array([e[0], e[1], (e[1] as Vector2) + o, (e[0] as Vector2) + o])
					m._panel(poly, side, CarMaker.PAINT, Color.WHITE * float(q[1]) if q[1] < 1.0 else Color(1, 1, 1), 0.0, 0.004)
			for y: float in [lo + 0.02, hi - 0.02]:
				var x := m.half(a, y)
				_box(side * (x - 0.01), side * (x + 0.022), y - 0.035, y + 0.035, float(d[k]) - 0.035, float(d[k]) + 0.045, RUBBER, CarMaker.SOLID)
	m.part = CarMaker.NONE


# ------------------------------------------------------------------ the back that slopes

func _slant() -> void:
	var a: float = s.s_back
	var g: float = s.s_glass
	var l := m.L
	var end := l - 0.07
	var y0 := m.high - 0.035
	var y1 := float(s.tail) + 0.17
	var x0 := m.roof_w
	var x1 := m.half(end, float(s.tail)) - 0.05
	var white := Color.WHITE
	var tail: float = m.shoulder(l)
	var on := func(x: float, f: float, off := 0.0) -> Vector3: return m._v(x * lerpf(x0, x1, f), lerpf(y0, y1, f) + off, lerpf(a, end, f) + off * 0.4)
	var up := Vector3(0, 1, 0.4)
	for side: float in [-1.0, 1.0]:
		var belt := m._pane(g, 0.0, side)
		var low := m._v(side * m.half(l, tail), tail, l)
		m.quad(on.call(side, 0.0), belt, low, on.call(side, 1.0), Vector3(side, 0.2, 0), CarMaker.PAINT, white)
		m.quad(belt, m._side(Vector2(g, m.shoulder(g)), side), m._side(Vector2(l, tail), side), low, Vector3.UP, CarMaker.PAINT, white)
		if near:
			# A rib along the edge.
			m.quad(on.call(side, 0.0, 0.004), on.call(side, 1.0, 0.004), on.call(side * 0.955, 1.0, 0.018), on.call(side * 0.955, 0.0, 0.018), up, CarMaker.PAINT, white)
	var w := 0.80
	if not near:
		m.quad(on.call(-1.0, 0.0), on.call(1.0, 0.0), on.call(1.0, 1.0), on.call(-1.0, 1.0), up, CarMaker.PAINT, white)
		m.quad(m._v(-x1, y1, end), m._v(x1, y1, end), m._v(x1, tail, l), m._v(-x1, tail, l), Vector3(0, 0, 1), CarMaker.PAINT, white)
		var x := m.half(l, m.b1)
		m.quad(m._v(-x, m.b1, l), m._v(x, m.b1, l), m._v(x, tail, l), m._v(-x, tail, l), Vector3(0, 0, 1), CarMaker.PAINT, white)
		m.quad(m._v(-x, m.low, l), m._v(x, m.low, l), m._v(x, m.b1, l), m._v(-x, m.b1, l), Vector3(0, 0, 1), CarMaker.SOLID, CarMaker.UNDER)
	else:
		for side: float in [-1.0, 1.0]:
			m.quad(on.call(side, 0.0), on.call(side * w, 0.0), on.call(side * w, 1.0), on.call(side, 1.0), up, CarMaker.PAINT, white)
			m.quad(m._v(side * x1 * w, y1, end), m._v(side * x1, y1, end), m._v(side * m.half(l, tail), tail, l), m._v(side * x1 * w, tail, l), Vector3(0, 0, 1), CarMaker.PAINT, white)
			m.quad(m._v(side * x1 * w, m.b1, l), m._v(side * m.half(l, m.b1), m.b1, l), m._v(side * m.half(l, tail), tail, l), m._v(side * x1 * w, tail, l), Vector3(0, 0, 1), CarMaker.PAINT, white)
			var p: Vector3 = on.call(side * w, 0.02, 0.005)
			var q: Vector3 = on.call(side * w, 1.0, 0.005)
			m.quad(p - Vector3(0.007, 0, 0), p + Vector3(0.007, 0, 0), q + Vector3(0.007, 0, 0), q - Vector3(0.007, 0, 0), up, CarMaker.LINE, CarMaker.BLACK)
		# The lid with a small window, and what hangs down from it at the back.
		m.part = CarMaker.TRUNK
		var f0 := 0.16
		var f1 := 0.56
		m.quad(on.call(-w, 0.0), on.call(w, 0.0), on.call(w, f0), on.call(-w, f0), up, CarMaker.PAINT, white)
		m.quad(on.call(-w, f1), on.call(w, f1), on.call(w, 1.0), on.call(-w, 1.0), up, CarMaker.PAINT, white)
		m._framed([on.call(-w, f1), on.call(w, f1), on.call(w, f0), on.call(-w, f0)], CarMaker.BACK_GLASS, up, 0.11, white, CarMaker.PAINT)
		var x2 := x1 * w
		m.quad(m._v(-x2, y1, end), m._v(x2, y1, end), m._v(x2, tail, l), m._v(-x2, tail, l), Vector3(0, 0, 1), CarMaker.PAINT, white)
		m.quad(m._v(-x2, m.b1, l), m._v(x2, m.b1, l), m._v(x2, tail, l), m._v(-x2, tail, l), Vector3(0, 0, 1), CarMaker.PAINT, white)
		m.quad(m._v(-x2, m.b1, l - 0.04), m._v(x2, m.b1, l - 0.04), m._v(x2, tail, l - 0.04), m._v(-x2, tail, l - 0.04), Vector3(0, 0, -1), CarMaker.SOLID, m.cabin * 0.7)
		m.quad(on.call(-w, 0.0, -0.03), on.call(w, 0.0, -0.03), on.call(w, f0, -0.03), on.call(-w, f0, -0.03), -up, CarMaker.INDOORS, m.cabin * 0.7)
		m.quad(on.call(-w, f1, -0.03), on.call(w, f1, -0.03), on.call(w, 1.0, -0.03), on.call(-w, 1.0, -0.03), -up, CarMaker.INDOORS, m.cabin * 0.7)
		m.quad(m._v(-x2, tail + 0.03, l + 0.003), m._v(x2, tail + 0.03, l + 0.003), m._v(x2, tail + 0.044, l + 0.003), m._v(-x2, tail + 0.044, l + 0.003), Vector3(0, 0, 1), CarMaker.LINE, CarMaker.BLACK)
		for side: float in [-1.0, 1.0]:
			m.quad(m._v(side * x2 - 0.007, m.b1, l + 0.004), m._v(side * x2 + 0.007, m.b1, l + 0.004), m._v(side * x2 + 0.007, tail, l + 0.004), m._v(side * x2 - 0.007, tail, l + 0.004), Vector3(0, 0, 1), CarMaker.LINE, CarMaker.BLACK)
			_box(side * 0.36, side * 0.44, tail - 0.10, tail - 0.04, l, l + 0.03, RUBBER, CarMaker.SOLID)
		m.part = CarMaker.NONE
		m._plate(m._v(-0.30, m.b1 + 0.13, l + 0.010), 1.0)
		# What one looks into when it is open.
		var f := m.low + 0.36
		var x := m.hw - 0.12
		m.quad(m._v(-x, f, g), m._v(x, f, g), m._v(x, f, l - 0.05), m._v(-x, f, l - 0.05), Vector3.UP, CarMaker.INDOORS, m.cabin * 0.5)
		for side: float in [-1.0, 1.0]:
			m.quad(m._v(side * x, f, g), m._v(side * x, m.shoulder(g), g), m._v(side * x, tail, l - 0.05), m._v(side * x, f, l - 0.05), Vector3(-side, 0, 0), CarMaker.INDOORS, m.cabin * 0.7)
			m.quad((on.call(side, 0.0) as Vector3) - Vector3(side * 0.03, 0.02, 0), m._pane(g, 0.0, side, 0.03), m._v(side * (m.half(l, tail) - 0.03), tail, l - 0.02), (on.call(side, 1.0) as Vector3) - Vector3(side * 0.03, 0.02, 0), Vector3(-side, 0, 0), CarMaker.INDOORS, m.cabin * 0.7)
	_tail(l)


## Lights at the corners, and two short bumpers with a hitch between them.
func _tail(l: float) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * (m.half(l, 0.95) - 0.12)
		m.part = CarMaker.TAIL_L if side < 0.0 else CarMaker.TAIL_R
		m._disc(m._v(x, 1.02, l + 0.020), 0.062 if near else 0.09, CarMaker.TAIL, CarMaker.RED * 1.1, 1.0, 10 if near else 6)
		m.part = CarMaker.NONE
		if near:
			m._disc(m._v(x, 1.02, l + 0.006), 0.075, CarMaker.SOLID, RUBBER, 1.0, 10)
			m._disc(m._v(x, 0.87, l + 0.006), 0.060, CarMaker.SOLID, RUBBER, 1.0, 10)
			m._disc(m._v(x, 0.87, l + 0.018), 0.048, CarMaker.BLINK, CarMaker.AMBER, 1.0, 10)
		_box(side * 0.44, side * (m.hw - 0.04), m.b0, m.b0 + 0.17, l - 0.02, l + 0.11, RUBBER * 1.25, CarMaker.SOLID)
	if near:
		m.quad(m._v(-m.hw + 0.05, m.low, l), m._v(m.hw - 0.05, m.low, l), m._v(m.hw - 0.05, m.b1, l), m._v(-m.hw + 0.05, m.b1, l), Vector3(0, 0, 1), CarMaker.SOLID, CarMaker.UNDER)
		_box(-0.10, 0.10, m.b0 + 0.02, m.b0 + 0.12, l, l + 0.10, CarMaker.STEEL * 0.6, CarMaker.SOLID)
		m.tube(m._v(-0.05, m.b0 + 0.07, l + 0.15), m._v(0.05, m.b0 + 0.07, l + 0.15), 0.045, CarMaker.SOLID, CarMaker.STEEL * 0.45, 7, true)


# ------------------------------------------------------------------ the camper

## A flat piece with holes in it, along the car: outline and holes in (s, y), `at` gives the place in the world.
func _wall(outline: PackedVector2Array, holes: Array, at: Callable, out: Vector3, mat: int, col: Color) -> void:
	var xs := [-1.0, 20.0]
	for h: Rect2 in holes:
		xs.append_array([h.position.x, h.end.x])
	xs.sort()
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] < 0.001:
			continue
		var mid: float = (xs[i] + xs[i + 1]) * 0.5
		var ys := [-1.0]
		var over := holes.filter(func(h: Rect2): return mid > h.position.x and mid < h.end.x)
		over.sort_custom(func(p: Rect2, q: Rect2): return p.position.y < q.position.y)
		for h: Rect2 in over:
			ys.append_array([h.position.y, h.end.y])
		ys.append(20.0)
		for j in range(0, ys.size(), 2):
			var cell := PackedVector2Array([Vector2(xs[i], ys[j]), Vector2(xs[i + 1], ys[j]), Vector2(xs[i + 1], ys[j + 1]), Vector2(xs[i], ys[j + 1])])
			for p in Geometry2D.intersect_polygons(outline, cell):
				var idx := Geometry2D.triangulate_polygon(p)
				for k in range(0, idx.size(), 3):
					m.tri(at.call(p[idx[k]]), at.call(p[idx[k + 1]]), at.call(p[idx[k + 2]]), out, mat, col)


## The outline of the box from the side.
static func outline(s: Dictionary) -> PackedVector2Array:
	var c: Dictionary = s.camper
	var b := float(s.long) - 0.04
	var top: float = s.high
	return PackedVector2Array([Vector2(c.from, c.foot), Vector2(b, c.foot), Vector2(b, top - 0.10), Vector2(b - 0.12, top), Vector2(float(c.nose) + 0.42, top), Vector2(float(c.nose), float(c.sole) + 0.42), Vector2(float(c.nose) + 0.09, float(c.sole) + 0.20), Vector2(float(c.nose) + 0.50, c.sole), Vector2(c.from, c.sole)])


func _camper() -> void:
	var c: Dictionary = s.camper
	var x := float(s.wide) * 0.5
	var white := Color.WHITE
	var line := outline(s)
	var gate: Rect2 = c.gate
	var cut := 0.09                                     # the edge of the roof is bent
	var bent := float(s.high) - 0.15
	for side: float in [-1.0, 1.0]:
		var holes: Array = (c.windows[0 if side < 0.0 else 1] as Array).duplicate()
		if side > 0.0:
			holes.append(gate)
		var at := func(p: Vector2) -> Vector3: return m._v(side * x, p.y, p.x)
		if near:
			_wall(Geometry2D.intersect_polygons(line, PackedVector2Array([Vector2(-1, -1), Vector2(20, -1), Vector2(20, bent), Vector2(-1, bent)]))[0], holes, at, Vector3(side, 0, 0), CarMaker.PAINT, white)
		else:
			_wall(Geometry2D.intersect_polygons(line, PackedVector2Array([Vector2(-1, -1), Vector2(20, -1), Vector2(20, bent), Vector2(-1, bent)]))[0], [], at, Vector3(side, 0, 0), CarMaker.PAINT, white)
			for h: Rect2 in c.windows[0 if side < 0.0 else 1]:
				m.quad(m._v(side * (x + 0.012), h.position.y, h.position.x), m._v(side * (x + 0.012), h.position.y, h.end.x), m._v(side * (x + 0.012), h.end.y, h.end.x), m._v(side * (x + 0.012), h.end.y, h.position.x), Vector3(side, 0, 0), CarMaker.SOLID, CarMaker.GLASS)
	# Over, before, behind and under it: from corner to corner of the outline. What is above `bent` leans in.
	var lean := func(p: Vector2) -> float: return x - cut * clampf((p.y - bent) / 0.15, 0.0, 1.0)
	var round_ := PackedVector2Array()
	for k in line.size():
		var p := line[k]
		var q := line[(k + 1) % line.size()]
		round_.append(p)
		if (p.y - bent) * (q.y - bent) < 0.0:
			round_.append(p.lerp(q, (bent - p.y) / (q.y - p.y)))
	var heart := m._v(0, 1.9, 3.0)
	for k in round_.size():
		var p := round_[k]
		var q := round_[(k + 1) % round_.size()]
		var wp: float = lean.call(p)
		var wq: float = lean.call(q)
		var mid := m._v(0, (p.y + q.y) * 0.5, (p.x + q.x) * 0.5)
		var n := Vector3(0, q.x - p.x, -(q.y - p.y)).normalized()
		if n.dot(mid - heart) < 0.0:
			n = -n
		m.quad(m._v(-wp, p.y, p.x), m._v(wp, p.y, p.x), m._v(wq, q.y, q.x), m._v(-wq, q.y, q.x), n, CarMaker.PAINT if n.y > -0.9 else CarMaker.SOLID, white if n.y > -0.9 else CarMaker.UNDER)
	for side: float in [-1.0, 1.0]:
		var ring := []
		for p in Geometry2D.intersect_polygons(line, PackedVector2Array([Vector2(-1, bent), Vector2(20, bent), Vector2(20, 9), Vector2(-1, 9)]))[0]:
			ring.append(m._v(side * float(lean.call(p)), p.y, p.x))
		for k in range(1, ring.size() - 1):
			m.tri(ring[0], ring[k], ring[k + 1], Vector3(side, 0.5, 0), CarMaker.PAINT, white)
	_gate(gate, x)
	# A black trunk on its back (it belongs to it, one can't open it), with lights below.
	var l := float(s.long) - 0.04
	_box(-0.86, 0.86, 1.36, 2.30, l, l + 0.26, RUBBER * 1.25, CarMaker.SOLID)
	_tail(l)
	if near:
		m._plate(m._v(-0.40, m.b1 + 0.13, l + 0.012), 1.0)
		_camper_things(c, x, l)
		_camper_inside(c)


## The door: a frame, a leaf with a small window, hinges at its front edge.
func _gate(g: Rect2, x: float) -> void:
	var a := g.position.x
	var b := g.end.x
	var y0 := g.position.y
	var y1 := g.end.y
	var out := Vector3.RIGHT
	var face := x - 0.012
	var leaf := func(h: Rect2, at: float, n: Vector3, mat: int, col: Color) -> void:
		m.quad(m._v(at, h.position.y, h.position.x), m._v(at, h.position.y, h.end.x), m._v(at, h.end.y, h.end.x), m._v(at, h.end.y, h.position.x), n, mat, col)
	var glass := Rect2(a + 0.24, y0 + 1.12, 0.36, 0.52)
	if not near:
		leaf.call(g, face - 0.10, out, CarMaker.SOLID, CarMaker.BLACK * 0.6)
		m.part = CarMaker.TRUNK
		leaf.call(g, x + 0.006, out, CarMaker.PAINT, Color.WHITE * 0.92)
		leaf.call(glass, x + 0.012, out, CarMaker.SOLID, CarMaker.GLASS)
		m.part = CarMaker.NONE
		return
	var whole := PackedVector2Array([g.position, Vector2(b, y0), g.end, Vector2(a, y1)])
	# The frame, as deep as the wall is thick.
	var inner := float(s.cargo.half)
	for e: Array in [[Vector2(a, y0), Vector2(a, y1), Vector3(0, 0, 1)], [Vector2(b, y0), Vector2(b, y1), Vector3(0, 0, -1)], [Vector2(a, y1), Vector2(b, y1), Vector3.DOWN], [Vector2(a, y0), Vector2(b, y0), Vector3.UP]]:
		var p: Vector2 = e[0]
		var q: Vector2 = e[1]
		m.quad(m._v(x, p.y, p.x), m._v(x, q.y, q.x), m._v(inner, q.y, q.x), m._v(inner, p.y, p.x), e[2], CarMaker.SOLID, RUBBER * 1.3)
	for e: Array in [[a - 0.035, a, y0 - 0.03, y1 + 0.035], [b, b + 0.035, y0 - 0.03, y1 + 0.035], [a, b, y1, y1 + 0.035], [a, b, y0 - 0.03, y0]]:
		leaf.call(Rect2(e[0], e[2], float(e[1]) - float(e[0]), float(e[3]) - float(e[2])), x + 0.006, out, CarMaker.SOLID, RUBBER)
	m.part = CarMaker.TRUNK
	_wall(whole, [glass], func(p: Vector2) -> Vector3: return m._v(face, p.y, p.x), out, CarMaker.PAINT, Color.WHITE)
	_wall(whole, [glass], func(p: Vector2) -> Vector3: return m._v(face - 0.035, p.y, p.x), -out, CarMaker.INDOORS, PALE * 0.9)
	m._to_glass = true
	leaf.call(glass, face - 0.015, out, CarMaker.SOLID, CarMaker.GLASS)
	m._to_glass = false
	for e: Array in [[0.0, 0.03, 0.0, 0.52], [0.33, 0.36, 0.0, 0.52], [0.03, 0.33, 0.0, 0.03], [0.03, 0.33, 0.49, 0.52]]:
		_box(face - 0.045, face + 0.012, glass.position.y + float(e[2]), glass.position.y + float(e[3]), glass.position.x + float(e[0]), glass.position.x + float(e[1]), RUBBER, CarMaker.SOLID)
	_box(face, face + 0.04, y0 + 0.92, y0 + 1.04, b - 0.12, b - 0.07, RUBBER, CarMaker.SOLID)
	_box(face - 0.075, face - 0.035, y0 + 0.92, y0 + 1.04, b - 0.12, b - 0.07, RUBBER, CarMaker.SOLID)
	for y: float in [y0 + 0.20, y0 + 1.00, y1 - 0.20]:
		_box(face, face + 0.022, y - 0.05, y + 0.05, a + 0.004, a + 0.05, RUBBER, CarMaker.SOLID)
	m.part = CarMaker.NONE


## Frames of the windows, a bar of lights over the cab, corners of metal, a vent on the roof.
func _camper_things(c: Dictionary, x: float, l: float) -> void:
	var inner := float(s.cargo.half)
	for n in 2:
		var side := -1.0 if n == 0 else 1.0
		for h: Rect2 in c.windows[n]:
			m._to_glass = true
			m.quad(m._v(side * (x - 0.03), h.position.y, h.position.x), m._v(side * (x - 0.03), h.position.y, h.end.x), m._v(side * (x - 0.03), h.end.y, h.end.x), m._v(side * (x - 0.03), h.end.y, h.position.x), Vector3(side, 0, 0), CarMaker.SOLID, CarMaker.GLASS)
			m._to_glass = false
			var f := 0.035
			for e: Array in [[h.position.x - f, h.position.x, h.position.y - f, h.end.y + f], [h.end.x, h.end.x + f, h.position.y - f, h.end.y + f], [h.position.x, h.end.x, h.end.y, h.end.y + f], [h.position.x, h.end.x, h.position.y - f, h.position.y]]:
				_box(side * (inner - 0.012), side * (x + 0.014), e[2], e[3], e[0], e[1], RUBBER * 1.1, CarMaker.SOLID)
	var top: float = s.high
	var z := float(c.nose) + 0.50
	_box(-0.66, 0.66, top + 0.03, top + 0.10, z, z + 0.07, RUBBER, CarMaker.SOLID)
	m.quad(m._v(-0.64, top + 0.04, z - 0.004), m._v(0.64, top + 0.04, z - 0.004), m._v(0.64, top + 0.09, z - 0.004), m._v(-0.64, top + 0.09, z - 0.004), Vector3(0, 0, -1), CarMaker.SOLID, CarMaker.LENS)
	for side: float in [-1.0, 1.0]:
		_box(side * 0.60, side * 0.64, top - 0.01, top + 0.04, z, z + 0.06, RUBBER, CarMaker.SOLID)
		_box(side * 0.70, side * 0.80, top - 0.075, top - 0.045, l - 0.02, l + 0.02, CarMaker.RED * 1.2, CarMaker.BLINK)
	_box(-0.24, 0.24, top, top + 0.10, 3.60, 4.10, PALE * 0.8, CarMaker.SOLID)
	_box(-0.55, 0.55, top + 0.02, top + 0.05, 2.20, 3.30, Color(0.07, 0.09, 0.16), CarMaker.SOLID)                # it makes its own current
	# Brackets that hold the front up, over the roof of the cab.
	for side: float in [-1.0, 1.0]:
		m.tube(m._v(side * 0.80, m.high - 0.02, float(s.s_roof) + 0.30), m._v(side * 0.80, float(c.sole) + 0.02, float(s.s_roof) + 0.30), 0.03, CarMaker.SOLID, RUBBER, 5)


## Where one lives: plywood walls, a floor, boxes over the wheels, a shelf for a mattress over the cab.
func _camper_inside(c: Dictionary) -> void:
	var r: Dictionary = s.cargo
	var x: float = r.half
	var f: float = r.floor
	var t: float = r.top
	var a: float = r.from
	var b: float = r.to
	var y: float = s.loft.floor
	var z: float = s.loft.from
	var ins := CarMaker.INDOORS
	var room := PackedVector2Array([Vector2(a, f), Vector2(b, f), Vector2(b, t), Vector2(z, t), Vector2(z, y), Vector2(a, y)])
	for n in 2:
		var side := -1.0 if n == 0 else 1.0
		var holes: Array = (c.windows[n] as Array).duplicate()
		if n == 1:
			holes.append(c.gate)
		_wall(room, holes, func(p: Vector2) -> Vector3: return m._v(side * x, p.y, p.x), Vector3(-side, 0, 0), ins, PALE)
		# Plywood up to the belt, a ledge over it.
		for e: Array in ([[a, b]] if n == 0 else [[(c.gate as Rect2).end.x + 0.04, b]]):
			m.quad(m._v(side * (x - 0.008), f, e[0]), m._v(side * (x - 0.008), f, e[1]), m._v(side * (x - 0.008), f + 0.80, e[1]), m._v(side * (x - 0.008), f + 0.80, e[0]), Vector3(-side, 0, 0), ins, PLY)
			_box(side * (x - 0.022), side * x, f + 0.80, f + 0.83, e[0], e[1], PLY * 0.7, ins)
		var well := CarMaker.well(m.kind)
		var at := float(s.axle) + float(s.base)
		_box(side * well.x, side * x, f, well.y, at - well.z, at + well.z, PLY * 0.85, ins)
	for k in 8:
		var x0 := lerpf(-x, x, k / 8.0)
		var x1 := lerpf(-x, x, (k + 1) / 8.0)
		m.quad(m._v(x0, f, a), m._v(x1, f, a), m._v(x1, f, b), m._v(x0, f, b), Vector3.UP, ins, FLOOR * (1.0 + 0.12 * sin(k * 2.4)))
	m.quad(m._v(-x, f, a), m._v(x, f, a), m._v(x, y, a), m._v(-x, y, a), Vector3(0, 0, 1), ins, PLY)
	m.quad(m._v(-x, f, b), m._v(x, f, b), m._v(x, t, b), m._v(-x, t, b), Vector3(0, 0, -1), ins, PALE * 0.95)
	m.quad(m._v(-x, t, z), m._v(x, t, z), m._v(x, t, b), m._v(-x, t, b), Vector3.DOWN, ins, Color(0.86, 0.85, 0.79))
	m.quad(m._v(-x, y, z), m._v(x, y, z), m._v(x, y, a), m._v(-x, y, a), Vector3.UP, ins, PLY * 1.1)
	m.quad(m._v(-x, y, z), m._v(x, y, z), m._v(x, t, z), m._v(-x, t, z), Vector3(0, 0, 1), ins, PALE * 0.9)
	_box(-x, x, y - 0.05, y + 0.012, a - 0.02, a + 0.02, PLY * 0.6, ins)
	# The way to the seats, and two steps up to the bed beside it.
	m._indoors = true
	m._hatch(a + 0.004, f, 1.0, PLY * 0.75)
	m._indoors = false
	for h: float in [0.38, 0.76]:
		_box(-0.78, -0.42, f + h - 0.03, f + h, a, a + 0.16, PLY * 0.6, ins)
	for q in 4:
		_box(-x, x, t - 0.03, t - 0.001, lerpf(z + 0.4, b - 0.25, q / 3.0) - 0.02, lerpf(z + 0.4, b - 0.25, q / 3.0) + 0.02, PLY * 0.7, ins)
	_box(-0.10, 0.10, t - 0.05, t - 0.03, (a + b) * 0.5 - 0.16, (a + b) * 0.5 + 0.16, Color(0.80, 0.80, 0.72), CarMaker.GLOW)


## Steps from the edge of the floor (at the origin) down along +Z, over a slope of this size. They lie in that slope.
static func steps(wide: float, size: float, steep: float) -> ArrayMesh:
	var k := CarMaker.new()
	var w := wide * 0.5
	var n := maxi(roundi(size * sin(steep) / 0.21), 2)
	var level := Transform3D(Basis(Vector3.RIGHT, -steep), Vector3.ZERO)
	for i in n:
		# (Level again: the slope turns them down.)
		var z := (i + 0.72) * size / n
		var at := Transform3D(Basis.IDENTITY, Vector3(0, -0.012, z)) * level
		k.box(-w, w, -0.03, 0.0, -0.13, 0.13, CarMaker.SOLID, CarMaker.STEEL * 0.9, at)
		k.box(-w + 0.02, w - 0.02, 0.0, 0.006, -0.11, 0.11, CarMaker.SOLID, RUBBER * 1.4, at)
	for side: float in [-1.0, 1.0]:
		k.box(side * w - 0.02, side * w + 0.02, -0.12, -0.05, 0.0, size, CarMaker.SOLID, CarMaker.STEEL * 0.7)
	return CarMaker._mesh(k._a)


# ------------------------------------------------------------------ what one bumps into

## The walls of the camper, for Car.shapes_of().
static func walls(s: Dictionary) -> Array:
	var c: Dictionary = s.camper
	var r: Dictionary = s.cargo
	var l := float(s.long) * 0.5
	var w := float(s.wide) * 0.5
	var x: float = r.half
	var f: float = r.floor
	var top: float = s.high
	var a := float(r.from) - l
	var b := float(r.to) - l
	var g: Rect2 = c.gate
	var g0 := g.position.x - l
	var g1 := g.end.x - l
	var end := l - 0.04
	var z := float(s.loft.from) - l
	var y: float = s.loft.floor
	var axle := float(s.axle) + float(s.base) - l
	var out := [Car._slab(-w, w, f - 0.08, f, a - 0.05, end), Car._slab(-w, -x, f, top - 0.1, a - 0.05, end), Car._slab(x, w, f, top - 0.1, a - 0.05, g0), Car._slab(x, w, f, top - 0.1, g1, end),
		Car._slab(x, w, g.end.y, top - 0.1, g0, g1), Car._slab(-w, w, f, top - 0.1, b, end), Car._slab(-0.86, 0.86, 1.36, 2.30, end, end + 0.26), Car._slab(-w + 0.09, w - 0.09, r.top, top, z, end), Car._slab(-w, w, f, y, a - 0.06, a),
		Car._slab(-w, w, c.sole, y, float(c.nose) + 0.50 - l, a), Car._slab(-w, -x, y, top - 0.1, z, a), Car._slab(x, w, y, top - 0.1, z, a),
		Car._hull([Vector3(-w, float(c.sole) + 0.2, float(c.nose) + 0.09 - l), Vector3(w, float(c.sole) + 0.2, float(c.nose) + 0.09 - l), Vector3(-w, float(c.sole) + 0.42, float(c.nose) - l), Vector3(w, float(c.sole) + 0.42, float(c.nose) - l),
			Vector3(-w + 0.09, top, float(c.nose) + 0.42 - l), Vector3(w - 0.09, top, float(c.nose) + 0.42 - l), Vector3(-w, c.sole, z), Vector3(w, c.sole, z), Vector3(-w + 0.09, top, z), Vector3(w - 0.09, top, z)]),
		# Under it: the body of the car, a little in from the wheels.
		Car._slab(-w + 0.09, w - 0.09, float(s.low) + 0.09, f - 0.06, a - 0.1, end - 0.05)]
	var well := CarMaker.well("bumvee_camper")
	for side: float in [-1.0, 1.0]:
		out.append(Car._slab(minf(side * well.x, side * x), maxf(side * well.x, side * x), f, well.y, axle - well.z, axle + well.z))
	return out
