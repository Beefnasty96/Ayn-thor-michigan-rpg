class_name CarArmy
extends RefCounted
## What vehicles of the army have on them besides their shape: turret and gun, canvas over the bed, antennas, cans, shackles and stenciled
## numbers. Drawn into a CarMaker for those whose look has "army": "top" (a hatch in the roof), "gun" (a turret), "canvas" (a cover of cloth over
## the bed or the box) or "plain". The far model gets only what one sees from there.

const CANVAS := Color(0.30, 0.31, 0.20)
const CANVAS_TAN := Color(0.56, 0.48, 0.35)
const GUN := Color(0.10, 0.10, 0.105)
const STENCIL := Color(0.08, 0.08, 0.07)
const RIM := Color(0.17, 0.18, 0.12)
const BRASS := Color(0.62, 0.48, 0.18)

var m: CarMaker
var near := true
var how := ""


static func fit(maker: CarMaker, near_: bool) -> void:
	var a := CarArmy.new()
	a.m = maker
	a.near = near_
	a.how = maker.look.army
	maker.part = CarMaker.NONE
	match a.how:
		"gun": a._turret(true)
		"top": a._turret(false)
		"canvas":
			if maker.s.has("cargo"):
				a._canvas_box()
			else:
				a._canvas_bed()
	if maker.s.has("tandem"):
		var r := CarRigs.new()
		r.m = maker
		r.near = near_
		r.x = float(maker.s.wide) * 0.5
		r._second_axle(maker.s.tandem)
	if near_:
		a._small_things()
	maker.part = CarMaker.NONE


func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col := Color.WHITE, mat := CarMaker.SOLID) -> void:
	m.box(minf(x0, x1), maxf(x0, x1), y0, y1, z0, z1, mat, col)


func _painted(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_box(x0, x1, y0, y1, z0, z1, Color.WHITE, CarMaker.PAINT)


## A ring in the roof; with a gunner's shields and a machine gun on it, or only the hatch.
func _turret(gun: bool) -> void:
	var z := (float(m.s.s_roof) + float(m.s.s_back)) * 0.5 + 0.05
	var y := m.high
	var r := minf(0.50, m.roof_w - 0.14)
	m.tube(m._v(0, y - 0.02, z), m._v(0, y + 0.06, z), r, CarMaker.PAINT, Color.WHITE * 0.9, 12 if near else 8, true)
	if not gun:
		m.tube(m._v(0, y + 0.06, z), m._v(0, y + 0.09, z), r * 0.84, CarMaker.PAINT, Color.WHITE, 12 if near else 8, true)
		if near:
			_box(-0.10, 0.10, y + 0.09, y + 0.12, z - r * 0.5, z - r * 0.5 + 0.03, CarMaker.BLACK)
		return
	# Shields: one ahead with a gap for the gun, two at the sides that lean in, a low one behind.
	var up := 0.50
	for side: float in [-1.0, 1.0]:
		var p := [m._v(side * 0.10, y + 0.06, z - r - 0.06), m._v(side * r, y + 0.06, z - r + 0.12), m._v(side * r * 0.92, y + up, z - r + 0.16), m._v(side * 0.10, y + up, z - r)]
		var q := [m._v(side * r, y + 0.06, z - r + 0.12), m._v(side * (r + 0.02), y + 0.06, z + r * 0.8), m._v(side * r * 0.94, y + up * 0.86, z + r * 0.7), m._v(side * r * 0.92, y + up, z - r + 0.16)]
		for e: Array in [[p, Vector3(side * 0.3, 0, -1)], [q, Vector3(side, 0, 0)]]:
			m.quad(e[0][0], e[0][1], e[0][2], e[0][3], e[1], CarMaker.PAINT, Color.WHITE)
			m.quad(e[0][0], e[0][1], e[0][2], e[0][3], -(e[1] as Vector3), CarMaker.PAINT, Color.WHITE * 0.7)
	_painted(-r * 0.9, r * 0.9, y + 0.06, y + 0.34, z + r * 0.86, z + r * 0.86 + 0.03)
	# The gun looks ahead.
	var g := y + 0.36
	_box(-0.05, 0.05, y + 0.06, g - 0.05, z - r * 0.72, z - r * 0.58, CarMaker.STEEL * 0.6)
	_box(-0.055, 0.055, g - 0.07, g + 0.07, z - r - 0.10, z + 0.12, GUN)
	m.tube(m._v(0, g + 0.02, z - r - 0.10), m._v(0, g + 0.02, z - r - 0.62), 0.036, CarMaker.SOLID, GUN * 1.2, 6, true)
	m.tube(m._v(0, g + 0.02, z - r - 0.62), m._v(0, g + 0.02, z - r - 1.02), 0.018, CarMaker.SOLID, GUN, 5, true)
	if near:
		_box(0.07, 0.24, g - 0.14, g + 0.04, z - r + 0.06, z - r + 0.30, CANVAS * 0.8)          # its ammunition
		for k in 6:
			_box(0.05 + k * 0.012, 0.07 + k * 0.012, g + 0.035 - k * 0.004, g + 0.055, z - r + 0.09, z - r + 0.20, BRASS)
		for side: float in [-1.0, 1.0]:
			_box(side * 0.05 - 0.012, side * 0.05 + 0.012, g - 0.06, g + 0.08, z + 0.12, z + 0.15, GUN)


## Cloth over hoops, from the cab to the tailgate. The back is open.
func _canvas_bed() -> void:
	var f := CarCatalog.bed_floor(m.s)
	var z0 := float(m.s.s_glass) + 0.06
	var z1 := m.L - 0.08
	var w := m.hw - 0.09
	var y0 := m.shoulder(z0) - 0.03
	var y1 := maxf(m.high - 0.02, f + 1.25)
	_cloth(w, y0, y1, z0, z1)
	if near:
		for k in 4:
			var z := lerpf(z0 + 0.05, z1 - 0.05, k / 3.0)
			for side: float in [-1.0, 1.0]:
				m.tube(m._v(side * (w - 0.03), y0 - 0.10, z), m._v(side * (w - 0.05), y1 - 0.16, z), 0.016, CarMaker.SOLID, CarMaker.STEEL * 0.7, 4)


func _cloth(w: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var c := CANVAS_TAN if m.look.has("tan") else CANVAS
	# Bows and hollows between the hoops.
	var n := 6 if near else 1
	var ring := func(z: float, sag: float) -> Array:
		return [m._v(-w - 0.01 + sag, y0, z), m._v(-w + 0.02 + sag, y1 - 0.20 - sag, z), m._v(-w * 0.80, y1 - 0.02 - sag, z), m._v(w * 0.80, y1 - 0.02 - sag, z), m._v(w - 0.02 - sag, y1 - 0.20 - sag, z), m._v(w + 0.01 - sag, y0, z)]
	var rows := []
	for k in n + 1:
		rows.append(ring.call(lerpf(z0, z1, float(k) / n), 0.03 if k % 2 == 1 and near else 0.0))
	var mid := m._v(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	for i in n:
		for k in 5:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i + 1][k + 1]
			var out := (a + b) * 0.5 - mid
			out.z = 0.0
			m.quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], out, CarMaker.SOLID, c * (1.0 if k != 2 else 1.08))
			if near and not m.s.has("cargo"):
				m.quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], -out, CarMaker.INDOORS, c * 0.7)
	var e: Array = rows[0]
	for k in range(1, 5):
		m.tri(e[0], e[k], e[k + 1], Vector3(0, 0, -1), CarMaker.SOLID, c)
	if m.s.has("cargo"):
		return
	# Half of the flap behind is rolled up.
	var back: Array = rows[-1]
	m.quad(back[1], back[4], back[3], back[2], Vector3(0, 0, 1), CarMaker.SOLID, c)
	m.quad(back[1], back[4], back[3], back[2], Vector3(0, 0, -1), CarMaker.SOLID, c * 0.7)
	m.tube((back[1] as Vector3) + Vector3(0.02, -0.02, 0.02), (back[4] as Vector3) + Vector3(-0.02, -0.02, 0.02), 0.05, CarMaker.SOLID, c * 0.9, 6, true)


## The same around the box of a big truck: under it is a room to walk into.
func _canvas_box() -> void:
	var x := float(m.s.wide) * 0.5 + 0.018
	var a := float(m.s.box.from) - 0.012
	var b := float(m.s.long) - 0.09
	var foot := float(m.s.cargo.floor) - 0.14
	var top := float(m.s.high)
	var c := CANVAS_TAN if m.look.has("tan") else CANVAS
	var side_top := foot + 0.86
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 0, 0)
		m.quad(m._v(side * x, side_top, a), m._v(side * x, side_top, b), m._v(side * x, top - 0.12, b), m._v(side * x, top - 0.12, a), out, CarMaker.SOLID, c)
		m.quad(m._v(side * x, top - 0.12, a), m._v(side * x, top - 0.12, b), m._v(side * (x - 0.22), top + 0.03, b), m._v(side * (x - 0.22), top + 0.03, a), Vector3(side, 1, 0), CarMaker.SOLID, c * 1.05)
		if not near:
			continue
		var n := 6
		for k in n + 1:
			var z := lerpf(a + 0.04, b - 0.04, float(k) / n)
			_box(side * x, side * (x + 0.022), side_top, top - 0.10, z - 0.03, z + 0.03, c * 0.86)
		# Boards along the side, and ropes from the cloth to them.
		for y: float in [foot + 0.16, foot + 0.44, foot + 0.72]:
			_painted(side * x, side * (x + 0.03), y - 0.10, y + 0.10, a + 0.05, b - 0.05)
		for k in 12:
			var z := lerpf(a + 0.2, b - 0.2, k / 11.0)
			_box(side * (x + 0.024), side * (x + 0.034), side_top - 0.16, side_top + 0.06, z - 0.008, z + 0.008, CarMaker.BLACK * 1.4)
	m.quad(m._v(-x + 0.22, top + 0.03, a), m._v(x - 0.22, top + 0.03, a), m._v(x - 0.22, top + 0.03, b), m._v(-x + 0.22, top + 0.03, b), Vector3.UP, CarMaker.SOLID, c * 1.1)
	m.quad(m._v(-x, side_top, a), m._v(x, side_top, a), m._v(x - 0.10, top + 0.02, a), m._v(-x + 0.10, top + 0.02, a), Vector3(0, 0, -1), CarMaker.SOLID, c)


## What one sees standing beside it.
func _small_things() -> void:
	var s := m.s
	var truck := m.is_truck()
	# Shackles to tow it by.
	for side: float in [-1.0, 1.0]:
		var o := side * m.hw * 0.30
		if not s.has("hull"):
			m.tube(m._v(o - 0.05, m.b0 + 0.12, -0.13), m._v(o + 0.05, m.b0 + 0.12, -0.13), 0.035, CarMaker.SOLID, CarMaker.STEEL * 0.5, 6, true)
		# Two whips that swing when it drives.
		if side < 0.0 or how == "gun":
			var z := m.L - 0.35 if not truck else float(s.s_back) - 0.10
			var foot := m.shoulder(z) if not truck else m.high - 0.05
			if how == "canvas" and not truck:
				z = float(s.s_back) - 0.12
				foot = m.high - 0.05
			var x := side * (m.half(z, m.shoulder(z)) - 0.10 if not truck else m.roof_w - 0.08)
			m.tube(m._v(x, foot, z), m._v(x, foot + 0.16, z), 0.03, CarMaker.SOLID, CarMaker.BLACK, 6, true)
			m.tube(m._v(x, foot + 0.16, z), m._v(x, foot + 1.75, z + 0.10), 0.008, CarMaker.SOLID, CarMaker.BLACK, 4)
	# What it says on the hood or the doors, and on the bumper.
	var words: String = m.look.get("words", "U.S. ARMY")
	var d: Array = s.s_door
	var on := (float(d[0]) + float(d[1])) * 0.5
	for side: float in ([] if s.has("hull") else [-1.0, 1.0]):
		var right := Vector3(0, 0, -side)
		var turn := Basis(right, Vector3.UP, right.cross(Vector3.UP))
		var y := (m.crease + m.shoulder(on)) * 0.5
		m.part = CarMaker.DOOR_FL if side < 0.0 else CarMaker.DOOR_FR
		m.write(words, Transform3D(turn, m._v(side * (m.half(on, y) + 0.012), y, on)), 0.085, CarMaker.SOLID, STENCIL, float(d[1]) - float(d[0]) - 0.24)
		m.part = CarMaker.NONE
	var flip := Transform3D(Basis(Vector3.UP, PI), m._v(m.hw * 0.62 if not s.has("hull") else 0.0, (m.b0 + m.b1) * 0.5 - (0.02 if s.has("hull") else 0.0), -0.094 if not s.has("hull") else -0.112))
	m.write("%d MI" % (120 + absi(hash(m.kind)) % 60), flip, 0.07, CarMaker.SOLID, CANVAS_TAN if not m.look.has("tan") else STENCIL, 0.42)
	if s.has("hull"):
		if s.hull == "slant":
			_can(-m.hw * 0.66, m.b0 + 0.18, m.L + 0.10)
		return
	# The windshield is two panes.
	var y := m.shoulder(s.s_cowl)
	var a := m._v(0, y, float(s.s_cowl) - 0.012)
	var b := m._v(0, m.high - 0.035, float(s.s_roof) - 0.012)
	var w := Vector3(0.028, 0, 0)
	m.quad(a - w, a + w, b + w, b - w, Vector3(0, 0.3, -1), CarMaker.PAINT, Color.WHITE)
	m.quad(a - w + Vector3(0, 0, 0.03), a + w + Vector3(0, 0, 0.03), b + w + Vector3(0, 0, 0.03), b - w + Vector3(0, 0, 0.03), Vector3(0, -0.3, 1), CarMaker.INDOORS, CANVAS * 0.5)
	if truck:
		# A can of fuel and one of water behind the cab.
		var z := float(s.box.from) - 0.16
		for x: float in [-0.62, -0.38]:
			_can(x, float(s.cargo.floor) + 0.02, z)
		return
	# Slots for air in the hood.
	var y0 := m.shoulder(0.62) + 0.036
	for k in 5:
		_box(-0.30, 0.30, y0 + k * 0.006, y0 + 0.012 + k * 0.006, 0.44 + k * 0.07, 0.47 + k * 0.07, CarMaker.BLACK)
	if s.form == "wagon":
		var z := m.L + 0.12
		_can(-m.hw * 0.72, m.b1 + 0.02, z)
		_box(-m.hw * 0.72 - 0.20, -m.hw * 0.72 + 0.20, m.b1 - 0.02, m.b1 + 0.02, m.L - 0.02, z + 0.12, CarMaker.STEEL * 0.6)


func _can(x: float, y: float, z: float) -> void:
	_box(x - 0.17, x + 0.17, y, y + 0.40, z - 0.075, z + 0.075, CANVAS * 0.85)
	_box(x - 0.11, x + 0.11, y + 0.41, y + 0.45, z - 0.02, z + 0.02, CANVAS * 0.7)
	_box(x - 0.13, x - 0.09, y + 0.40, y + 0.44, z - 0.02, z + 0.02, CANVAS * 0.7)
	_box(x + 0.09, x + 0.13, y + 0.40, y + 0.44, z - 0.02, z + 0.02, CANVAS * 0.7)
