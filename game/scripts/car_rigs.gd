class_name CarRigs
extends RefCounted
## What a fire engine has behind its cab: pump panel, lockers with doors that roll up, hoses, ladders, tanks. Drawn into a CarMaker for
## those whose shape has a "rig": {"from": where it begins, "foot", "top": of the lockers, "floor": what a bullet hits above and below,
## "tandem": a second rear axle so far behind the first (or none)}. Which one it is goes by the kind.

const SILVER := Color(0.60, 0.61, 0.62)
const TREAD := Color(0.44, 0.45, 0.46)
const HOSE := Color(0.70, 0.62, 0.34)
const HOSE2 := Color(0.62, 0.62, 0.58)
const BEAM := Color(0.50, 0.05, 0.05)
const CLEAR := Color(0.80, 0.80, 0.74)
const LIME := Color(0.72, 0.72, 0.12)
const LETTER := Color(0.76, 0.60, 0.22)

var m: CarMaker
var x := 1.25                        ## half its width
var a := 0.0
var b := 0.0
var foot := 0.6
var top := 2.0
var near := true


static func draw(maker: CarMaker, near_: bool) -> void:
	var r := CarRigs.new()
	r.m = maker
	r.near = near_
	var g: Dictionary = maker.s.rig
	r.x = float(maker.s.wide) * 0.5
	r.a = g.from
	r.b = float(maker.s.long) - 0.10
	r.foot = g.foot
	r.top = g.top
	maker.part = CarMaker.NONE
	r._cab()
	match String(maker.kind):
		"fire_ladder": r._ladder_truck()
		"fire_tanker": r._tanker()
		"fire_rescue": r._rescue()
		_: r._pumper()
	r._back()
	if g.has("tandem"):
		r._second_axle(g.tandem)
	maker.part = CarMaker.NONE


func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col := Color.WHITE, mat := CarMaker.PAINT) -> void:
	m.box(x0, x1, y0, y1, z0, z1, mat, col)


func _solid(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color) -> void:
	m.box(minf(x0, x1), maxf(x0, x1), y0, y1, z0, z1, CarMaker.SOLID, col)


## A flat piece on one side of the body, `out` in front of it.
func _on(side: float, z0: float, z1: float, y0: float, y1: float, col: Color, out := 0.008, mat := CarMaker.SOLID) -> void:
	var o := side * (x + out)
	m.quad(m._v(o, y0, z0), m._v(o, y0, z1), m._v(o, y1, z1), m._v(o, y1, z0), Vector3(side, 0, 0), mat, col)


func _behind(x0: float, x1: float, y0: float, y1: float, col: Color, out := 0.008, mat := CarMaker.SOLID) -> void:
	var z := b + out
	m.quad(m._v(x0, y0, z), m._v(x1, y0, z), m._v(x1, y1, z), m._v(x0, y1, z), Vector3(0, 0, 1), mat, col)


## Doors of ribbed metal that roll up.
func _locker(side: float, z0: float, z1: float, y0: float, y1: float) -> void:
	_on(side, z0, z1, y0, y1, SILVER)
	if not near:
		return
	var n := maxi(3, int((y1 - y0) / 0.17))
	for k in range(1, n):
		var y := lerpf(y0, y1, k / float(n))
		_on(side, z0, z1, y - 0.006, y + 0.006, CarMaker.STEEL, 0.011)
	_solid(side * (x + 0.005), side * (x + 0.035), y0 + 0.06, y0 + 0.09, z0 + 0.10, z1 - 0.10, CarMaker.CHROME)


# ------------------------------------------------------------------ on all of them

## The back of the cab, the lights on its roof, the siren and the bumper.
func _cab() -> void:
	var s := m.s
	var l := float(s.cab)
	var w := m.hw - 0.02
	var high := float(s.head)
	m.quad(m._v(-w, m.low, l), m._v(w, m.low, l), m._v(w, m.shoulder(l), l), m._v(-w, m.shoulder(l), l), Vector3(0, 0, 1), CarMaker.PAINT, Color.WHITE)
	m.quad(m._v(-w, m.shoulder(l), l), m._v(w, m.shoulder(l), l), m._v(m.roof_w, high - 0.035, l), m._v(-m.roof_w, high - 0.035, l), Vector3(0, 0, 1), CarMaker.PAINT, Color.WHITE)
	var z := float(s.s_roof) + 0.30
	_solid(-0.95, 0.95, high - 0.02, high + 0.03, z - 0.13, z + 0.13, CarMaker.BLACK)
	for k in 5:
		var x0 := -0.94 + k * 0.38
		_box(x0, x0 + 0.36, high + 0.03, high + 0.16, z - 0.14, z + 0.14, CLEAR if k == 2 else BEAM, CarMaker.GLOW)
	if not near:
		return
	# Letters of gold on the doors.
	var d: Array = s.s_door
	var on := (float(d[0]) + float(d[1])) * 0.5
	var y := (m.crease + m.shoulder(on)) * 0.5 + 0.04
	for side: float in [-1.0, 1.0]:
		m.part = CarMaker.DOOR_FL if side < 0.0 else CarMaker.DOOR_FR
		var right := Vector3(0, 0, -side)
		m.write("FIRE", Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), m._v(side * (m.half(on, y) + 0.014), y, on)), 0.20, CarMaker.SOLID, LETTER, float(d[1]) - float(d[0]) - 0.16)
		m.part = CarMaker.NONE
		m.tube(m._v(side * (w - 0.18), high - 0.02, z + 0.40), m._v(side * (w - 0.18), high + 0.10, z + 0.40), 0.05, CarMaker.SOLID, CarMaker.CHROME, 6)
		m.tube(m._v(side * (w - 0.18), high + 0.10, z + 0.05), m._v(side * (w - 0.18), high + 0.10, z + 0.75), 0.05, CarMaker.SOLID, CarMaker.CHROME, 7, true)
		# Red lights beside the grille.
		_box(side * 0.62 - 0.09, side * 0.62 + 0.09, m.b1 + 0.02, m.b1 + 0.10, -0.03, 0.05, BEAM, CarMaker.GLOW)
	# On the bumper: a siren one hears a mile away, and a bell.
	_solid(-m.hw + 0.12, m.hw - 0.12, m.b1 - 0.01, m.b1 + 0.02, -0.16, 0.02, TREAD)
	m.tube(m._v(0.52, m.b1 + 0.13, -0.17), m._v(0.52, m.b1 + 0.13, 0.02), 0.115, CarMaker.SOLID, CarMaker.CHROME, 10, true)
	m.tube(m._v(-0.52, m.b1 + 0.02, -0.07), m._v(-0.52, m.b1 + 0.16, -0.07), 0.085, CarMaker.SOLID, LETTER, 9, true)


## The body with its lockers, cut out over the wheels. from: where they begin. bays: shares of what is before the wheels.
func _lockers(from: float, bays: Array, y1: float) -> void:
	var s := m.s
	var g: Dictionary = s.rig
	var rear := float(s.axle) + float(s.base)
	var w0 := rear - float(s.r) - 0.12
	var w1 := rear + float(g.get("tandem", 0.0)) + float(s.r) + 0.12
	var over := float(s.r) * 2.0 + 0.16
	_box(-x, x, foot, y1, from, w0)
	_box(-x, x, over, y1, w0, w1)
	_box(-x, x, foot, y1, w1, b)
	_solid(-x + 0.5, x - 0.5, foot, over, w0, w1, CarMaker.UNDER)
	for side: float in [-1.0, 1.0]:
		var at := from + 0.06
		var sum := 0.0
		for f: float in bays:
			sum += f
		for f: float in bays:
			var next := at + (w0 - from - 0.06) * f / sum
			_locker(side, at + 0.03, next - 0.05, foot + 0.10, y1 - 0.12)
			at = next
		if y1 - over > 0.45:
			_locker(side, w0 + 0.05, w1 - 0.05, over + 0.10, y1 - 0.12)
		if b - w1 > 0.5:
			_locker(side, w1 + 0.05, b - 0.06, foot + 0.10, y1 - 0.12)
		# A line that shines in headlights, from the bumper to the back.
		var y := m.crease + 0.02
		_on(side, from, b, y - 0.05, y + 0.05, CarCatalog.COLORS.white, 0.014)
		_solid(side * (x - 0.02), side * (x + 0.03), foot - 0.05, foot, from, w0, TREAD)
		_solid(side * (x - 0.02), side * (x + 0.03), foot - 0.05, foot, w1, b, TREAD)
		if near:
			for z: float in [from + 0.25, b - 0.25]:
				_box(side * (x + 0.01) - 0.02, side * (x + 0.01) + 0.02, y1 - 0.09, y1 - 0.02, z - 0.09, z + 0.09, BEAM, CarMaker.GLOW)
	_solid(-x, x, y1, y1 + 0.015, from, b, TREAD)


## Behind: a step, the big locker, stripes in red and yellow, lights.
func _back() -> void:
	_solid(-x, x, foot - 0.09, foot, b - 0.02, b + 0.14, TREAD)
	var hatch := 0.60
	var y1 := minf(top - 0.15, foot + 1.30)
	for side: float in [-1.0, 1.0]:
		# Slanting stripes, up towards the middle.
		var n := 7
		for k in n:
			var y := foot + (y1 - foot) * k / n
			var h := (y1 - foot) / n
			var o := side * hatch
			var u := side * (x - 0.02)
			var z := b + 0.010
			m.quad(m._v(o, y + 0.12, z), m._v(u, y, z), m._v(u, y + h, z), m._v(o, minf(y + h + 0.12, y1 + 0.12), z), Vector3(0, 0, 1), CarMaker.SOLID, BEAM * 1.15 if k % 2 == 0 else LIME)
		m.part = CarMaker.TAIL_L if side < 0.0 else CarMaker.TAIL_R
		var c := side * (x - 0.14)
		_behind(c - 0.08, c + 0.08, y1 + 0.16, y1 + 0.34, CarMaker.RED, 0.016, CarMaker.TAIL)
		m.part = CarMaker.NONE
		_box(c - 0.09, c + 0.09, top - 0.02, top + 0.10, b - 0.14, b + 0.01, BEAM, CarMaker.GLOW)
		if near:
			_behind(c - 0.08, c + 0.08, y1 + 0.36, y1 + 0.46, CarMaker.AMBER, 0.016, CarMaker.BLINK)
			m.tube(m._v(side * (hatch + 0.10), foot + 0.55, b + 0.07), m._v(side * (hatch + 0.10), y1 + 0.40, b + 0.07), 0.018, CarMaker.SOLID, CarMaker.CHROME, 5)
	_behind(-hatch, hatch, foot + 0.04, y1, CarMaker.BLACK * 0.7, 0.012)
	m.part = CarMaker.TRUNK
	_behind(-hatch, hatch, foot + 0.04, y1, SILVER, 0.022)
	if near:
		for k in range(1, 7):
			var y := lerpf(foot + 0.04, y1, k / 7.0)
			_behind(-hatch, hatch, y - 0.006, y + 0.006, CarMaker.STEEL, 0.026)
		_solid(-hatch + 0.1, hatch - 0.1, foot + 0.10, foot + 0.13, b + 0.02, b + 0.05, CarMaker.CHROME)
	m.part = CarMaker.NONE
	if near:
		m._plate(m._v(-0.42, foot + 0.10 - 0.30, b + 0.02), 0.7)


func _second_axle(off: float) -> void:
	var z := float(m.s.axle) + float(m.s.base) + off - m.zero
	var at := x - 0.145
	for side: float in [-1.0, 1.0]:
		if near:
			m._wheel(Vector3(side * at, m.s.r, z), side)
			continue
		var ring := []
		for q: Array in [[float(m.s.r), 0.0, CarMaker.TYRE], [float(m.s.r) * 0.6, 0.01, CarMaker.STEEL]]:
			ring = []
			for k in 8:
				var p := Vector2.from_angle(TAU * (k + 0.5) / 8.0) * float(q[0])
				ring.append(Vector3(side * (x + float(q[1]) + 0.004), float(m.s.r) + p.y, z + p.x))
			for k in range(1, 7):
				m.tri(ring[0], ring[k], ring[k + 1], Vector3(side, 0, 0), CarMaker.SOLID, q[2])
	if not near:
		return
	m.tube(Vector3(-at, m.s.r, z), Vector3(at, m.s.r, z), 0.07, CarMaker.SOLID, CarMaker.STEEL * 0.6, 6)


## Where the pump is: gauges, caps, levers. Hoses lie across over it.
func _pump(z0: float, z1: float) -> void:
	_box(-x + 0.04, x - 0.04, foot, top - 0.10, z0, z1)
	for side: float in [-1.0, 1.0]:
		_on(side, z0 + 0.03, z1 - 0.03, foot + 0.05, top - 0.14, TREAD, -0.03)
		if not near:
			continue
		var o := side * (x - 0.03)
		var mid := (z0 + z1) * 0.5
		# The big one for the hydrant, small ones for the hoses.
		m.tube(m._v(o, foot + 0.34, mid - 0.05), m._v(o + side * 0.09, foot + 0.34, mid - 0.05), 0.15, CarMaker.SOLID, CarMaker.CHROME, 12, true)
		for q: float in [-0.30, 0.27]:
			m.tube(m._v(o, foot + 0.30, mid + q), m._v(o + side * 0.08, foot + 0.28, mid + q), 0.06, CarMaker.SOLID, CarMaker.CHROME if q < 0.0 else BEAM * 1.2, 8, true)
		for k in 6:
			var c := Vector2(z0 + 0.17 + (k % 3) * (z1 - z0 - 0.34) * 0.5, top - 0.30 - (k / 3) * 0.24)
			var r := 0.085 if k < 3 else 0.065
			for e: Array in [[r, CarMaker.CHROME, 0.004], [r * 0.82, Color(0.82, 0.82, 0.78), 0.008]]:
				var ring := []
				for q in 10:
					ring.append(m._v(o + side * float(e[2]), c.y + sin(TAU * q / 10.0) * float(e[0]), c.x + cos(TAU * q / 10.0) * float(e[0])))
				for q in range(1, 9):
					m.tri(ring[0], ring[q], ring[q + 1], Vector3(side, 0, 0), CarMaker.SOLID, e[1])
			m.quad(m._v(o + side * 0.012, c.y, c.x - 0.006), m._v(o + side * 0.012, c.y, c.x + 0.006), m._v(o + side * 0.012, c.y + r * 0.7, c.x + 0.035), m._v(o + side * 0.012, c.y + r * 0.7, c.x + 0.025), Vector3(side, 0, 0), CarMaker.SOLID, CarMaker.BLACK)
		for k in 5:
			var z := z0 + 0.14 + k * (z1 - z0 - 0.28) / 4.0
			_solid(o, o + side * 0.05, top - 0.74, top - 0.70, z - 0.03, z + 0.03, [BEAM, Color(0.75, 0.62, 0.12), Color(0.12, 0.24, 0.50), Color(0.12, 0.34, 0.18), CarMaker.BLACK][k] * 1.1)
	# The hoses that are pulled out first.
	_solid(-x + 0.02, x - 0.02, top - 0.10, top + 0.06, z0 + 0.04, z1 - 0.04, CarMaker.BLACK)
	for k in 3:
		var z := z0 + 0.10 + k * (z1 - z0 - 0.20) / 3.0
		_solid(-x - 0.01, x + 0.01, top + 0.02, top + 0.20, z + 0.02, z + (z1 - z0 - 0.20) / 3.0 - 0.02, [HOSE, BEAM * 1.2, HOSE2][k])


## A ladder that lies along the car, on edge or flat.
func _ladder(o: Vector3, long: float, wide: float, flat: bool, col := SILVER) -> void:
	var step := Vector3(wide, 0, 0) if flat else Vector3(0, wide, 0)
	var r := 0.028 if near else 0.035
	for e: Vector3 in [o, o + step]:
		m.box(e.x - r, e.x + r, e.y - r * 1.4, e.y + r * 1.4, e.z, e.z + long, CarMaker.SOLID, col)
	var n := int(long / (0.32 if near else 0.9))
	for k in n:
		var z := o.z + (k + 0.5) * long / n
		m.box(o.x - (0.0 if flat else 0.015), o.x + (wide if flat else 0.015), o.y - (0.015 if flat else 0.0), o.y + (0.015 if flat else wide), z - 0.015, z + 0.015, CarMaker.SOLID, col)


# ------------------------------------------------------------------ each kind

func _pumper() -> void:
	var p := a + 1.02
	_pump(a, p)
	_lockers(p, [1.0, 1.0], top)
	# The bed for the hoses, folded back and forth.
	var h := 0.42
	for side: float in [-1.0, 1.0]:
		_box(minf(side * x, side * (x - 0.06)), maxf(side * x, side * (x - 0.06)), top, top + h, p + 0.05, b - 0.05)
	_box(-x, x, top, top + h, p, p + 0.06)
	var n := 6
	var w := (x * 2.0 - 0.20) / n
	for k in n:
		var x0 := -x + 0.10 + k * w
		var y: float = top + h * [0.82, 0.70, 0.78, 0.60, 0.80, 0.66][k]
		_solid(x0 + 0.01, x0 + w - 0.01, top, y, p + 0.10, b - 0.10, [HOSE, HOSE2, HOSE, LIME * 0.9, HOSE2, HOSE][k])
		if near:
			for q in 4:
				var yy := lerpf(top + 0.05, y - 0.03, q / 3.0)
				_solid(x0 + 0.012, x0 + w - 0.012, yy - 0.006, yy + 0.006, b - 0.10, b - 0.094, [HOSE, HOSE2, HOSE, LIME * 0.9, HOSE2, HOSE][k] * 0.6)
	# The gun on the roof of the pump.
	var z := (a + p) * 0.5
	_solid(-0.10, 0.10, top + 0.18, top + 0.34, z - 0.10, z + 0.10, CarMaker.STEEL)
	m.tube(m._v(0, top + 0.36, z + 0.25), m._v(0, top + 0.52, z - 0.50), 0.055, CarMaker.SOLID, CarMaker.CHROME, 8, true)
	# Ladders on the right, stiff hoses for ponds on the left.
	_ladder(m._v(x + 0.06, top - 0.36, p + 0.25), b - p - 0.40, 0.48, false)
	for y: float in [top - 0.02, top + 0.20]:
		m.tube(m._v(-x - 0.09, y, p + 0.30), m._v(-x - 0.09, y, b - 0.30), 0.085, CarMaker.SOLID, CarMaker.BLACK * 1.2, 7, true)
	if near:
		_sign("PULL TO THE RIGHT", (p + b) * 0.5, top + h * 0.5, 0.13, LETTER, b - p - 1.0, 0.006)


func _ladder_truck() -> void:
	_lockers(a, [1.0, 1.0, 1.0, 1.0], top)
	var z := float(m.s.axle) + float(m.s.base) + 0.65
	# The turntable, and the ladder over all of the truck: three in each other.
	m.tube(m._v(0, top, z), m._v(0, top + 0.22, z), 0.85, CarMaker.SOLID, CarMaker.STEEL, 14, true)
	_box(-0.62, -0.40, top + 0.20, top + 0.92, z - 0.35, z + 0.55)
	_box(0.40, 0.62, top + 0.20, top + 0.92, z - 0.35, z + 0.55)
	_solid(-0.95, -0.66, top + 0.22, top + 0.95, z - 0.1, z + 0.35, CarMaker.STEEL * 1.2)
	var from := 1.0
	var y := float(m.s.head) + 0.24
	for k in 3:
		var w := 0.48 - k * 0.09
		var o := from + k * 0.35
		var end := z + 0.6 - k * 0.5
		for side: float in [-1.0, 1.0]:
			_solid(side * w - 0.035, side * w + 0.035, y + k * 0.06, y + k * 0.06 + 0.08, o, end, SILVER * 1.1)
			_solid(side * w - 0.02, side * w + 0.02, y + k * 0.06 + 0.34, y + k * 0.06 + 0.39, o, end, SILVER * 1.1)
			var n := int((end - o) / (0.62 if near else 2.0))
			for q in n:
				var z0 := o + (end - o) * q / n
				var z1 := o + (end - o) * (q + 0.5) / n
				var z2 := o + (end - o) * (q + 1.0) / n
				var c := side * w
				m.tube(m._v(c, y + k * 0.06 + 0.06, z0), m._v(c, y + k * 0.06 + 0.36, z1), 0.016, CarMaker.SOLID, SILVER, 4)
				m.tube(m._v(c, y + k * 0.06 + 0.36, z1), m._v(c, y + k * 0.06 + 0.06, z2), 0.016, CarMaker.SOLID, SILVER, 4)
		if k == 0 or near:
			for q in int((end - o) / (0.34 if near else 1.0)):
				var z0 := o + (q + 0.5) * (0.34 if near else 1.0)
				_solid(-w, w, y + k * 0.06 + 0.02, y + k * 0.06 + 0.05, z0 - 0.018, z0 + 0.018, SILVER)
	# The basket in front of the cab's roof.
	_box(-0.62, 0.62, y - 0.05, y + 0.02, from - 0.75, from + 0.02)
	for e: Array in [[-0.62, -0.57, from - 0.75, from], [0.57, 0.62, from - 0.75, from], [-0.62, 0.62, from - 0.75, from - 0.70]]:
		_box(e[0], e[1], y, y + 0.44, e[2], e[3])
	m.tube(m._v(0, y + 0.42, from - 0.72), m._v(0, y + 0.46, from - 1.10), 0.05, CarMaker.SOLID, CarMaker.CHROME, 7, true)
	_solid(-0.4, 0.4, float(m.s.head), y, 1.55, 1.70, CarMaker.STEEL)
	# Its name on the ladder, and the feet it stands on.
	for side: float in [-1.0, 1.0]:
		m.box(side * 0.50 - 0.01, side * 0.50 + 0.01, y + 0.07, y + 0.34, a + 0.5, a + 3.3, CarMaker.PAINT, Color.WHITE)
		_solid(side * (x - 0.05), side * (x + 0.05), foot - 0.12, foot + 0.55, a + 0.02, a + 0.16, CarMaker.STEEL * 1.2)
	if near:
		for side: float in [-1.0, 1.0]:
			var right := Vector3(0, 0, -side)
			m.write("TALL ENOUGH", Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), m._v(side * 0.514, y + 0.205, a + 1.9)), 0.17, CarMaker.SOLID, LETTER, 2.6)


func _tanker() -> void:
	# A flat oval drum the size of a small pool.
	_solid(-0.5, 0.5, foot - 0.06, foot + 0.12, a, b, CarMaker.UNDER)
	var mid := (foot + 0.10 + top) * 0.5
	var high := (top - foot - 0.10) * 0.5
	var rings := []
	for z: float in [a + 0.04, b - 0.30]:
		var ring := []
		var n := 16 if near else 10
		for k in n:
			var c := cos(TAU * (k + 0.5) / n)
			var s := sin(TAU * (k + 0.5) / n)
			ring.append(m._v(signf(c) * pow(absf(c), 0.55) * (x - 0.02), mid + signf(s) * pow(absf(s), 0.65) * high, z))
		rings.append(ring)
	m.loft(rings, CarMaker.PAINT, Color.WHITE)
	_box(-x, x, foot, top, b - 0.30, b)
	var rear := float(m.s.axle) + float(m.s.base)
	for side: float in [-1.0, 1.0]:
		# Fenders, a locker before them, a basin that folds up.
		var z0 := rear - float(m.s.r) - 0.14
		var z1 := rear + float(m.s.rig.get("tandem", 0.0)) + float(m.s.r) + 0.14
		_solid(side * (x - 0.42), side * (x + 0.02), float(m.s.r) * 2.0 + 0.10, float(m.s.r) * 2.0 + 0.15, z0, z1, TREAD)
		_box(minf(side * (x - 0.5), side * x), maxf(side * (x - 0.5), side * x), foot - 0.02, foot + 0.55, a + 0.15, z0 - 0.05)
		_locker(side, a + 0.22, z0 - 0.12, foot + 0.05, foot + 0.48)
		_on(side, a + 0.10, b, m.crease + 0.30, m.crease + 0.40, CarCatalog.COLORS.white, 0.004)
		if near:
			_on(side, b - 0.24, b - 0.05, foot + 0.5, foot + 1.0, BEAM, 0.004)
	_solid(-x - 0.09, -x + 0.0, mid - 0.05, top - 0.06, a + 0.5, b - 0.6, Color(0.13, 0.24, 0.42))
	_solid(-0.35, 0.35, top, top + 0.10, (a + b) * 0.5 - 0.35, (a + b) * 0.5 + 0.35, CarMaker.STEEL)
	if near:
		_sign("WATER", (a + b) * 0.5, mid + 0.26, 0.42, CarCatalog.COLORS.white, 3.0, 0.10, 1.0)
		m.tube(m._v(-0.4, foot + 0.1, b), m._v(-0.4, foot + 0.1, b + 0.13), 0.13, CarMaker.SOLID, CarMaker.CHROME, 10, true)


func _rescue() -> void:
	_lockers(a, [1.0, 1.0], top)
	_solid(-x + 0.3, x - 0.3, top + 0.01, top + 0.09, a + 0.3, b - 0.3, TREAD)
	for side: float in [-1.0, 1.0]:
		_solid(side * (x - 0.05), side * (x + 0.55), top + 0.02, top + 0.09, a + 0.4, b - 0.4, CarCatalog.COLORS.white * 0.9)
	# A mast with lamps, lying down.
	_solid(-0.3, 0.3, top + 0.09, top + 0.22, a + 0.5, a + 0.8, CarMaker.STEEL)
	for q: float in [-0.2, 0.2]:
		_box(q - 0.14, q + 0.14, top + 0.12, top + 0.24, a + 0.9, a + 1.2, CLEAR, CarMaker.GLOW)
	if near:
		for side: float in [-1.0, 1.0]:
			_sign("RESCUE", (a + b) * 0.5, top - 0.065, 0.10, LETTER, 2.0, 0.010)


## Words on both sides. side: 0 both, 1 or -1 that one.
func _sign(words: String, z: float, y: float, tall: float, col: Color, most: float, out := 0.012, only := 0.0) -> void:
	for side: float in [-1.0, 1.0]:
		if only != 0.0 and side != only:
			continue
		var right := Vector3(0, 0, -side)
		m.write(words, Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), m._v(side * (x + (out if only == 0.0 else 0.012)), y, z)), tall, CarMaker.SOLID, col, most)


## What stands in the bed of a brush truck: water, a pump, a reel. s: CarMaker.
static func skid(m_: CarMaker) -> void:
	var s := m_.s
	var f := CarCatalog.bed_floor(s)
	var z := float(s.s_glass) + 0.10
	m_.box(-0.66, 0.66, f, f + 0.62, z, z + 0.66, CarMaker.SOLID, Color(0.78, 0.78, 0.72))
	m_.box(-0.66, 0.66, f + 0.62, f + 0.66, z, z + 0.66, CarMaker.SOLID, CarMaker.STEEL)
	m_.box(0.14, 0.62, f, f + 0.40, z + 0.72, z + 1.06, CarMaker.SOLID, BEAM * 1.2)
	m_.tube(m_._v(-0.60, f + 0.34, z + 0.92), m_._v(0.02, f + 0.34, z + 0.92), 0.26, CarMaker.SOLID, BEAM * 1.35, 12, true)
	for q: float in [-0.62, 0.04]:
		m_.tube(m_._v(q - 0.015, f + 0.34, z + 0.92), m_._v(q + 0.015, f + 0.34, z + 0.92), 0.31, CarMaker.SOLID, CarMaker.STEEL, 12, true)
	var y := float(s.high)
	for side: float in [-1.0, 1.0]:
		m_.tube(m_._v(side * 0.80, f, z - 0.03), m_._v(side * 0.70, y + 0.08, z - 0.03), 0.03, CarMaker.SOLID, CarMaker.BLACK, 5)
	m_.tube(m_._v(-0.70, y + 0.08, z - 0.03), m_._v(0.70, y + 0.08, z - 0.03), 0.03, CarMaker.SOLID, CarMaker.BLACK, 5, true)
