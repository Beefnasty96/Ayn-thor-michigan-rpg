class_name MilitaryThings
extends RefCounted
## The big things of the armed forces: aircraft on the apron and in the hangars, the old tank before the armory, a howitzer, an anchor, the
## Coast Guard's boat on its trailer. Parodies of the real ones, drawn into whoever knows how to draw (FurnitureKit): MilitaryExterior outside,
## MilitaryMaker inside. The middle of each is at 0, 0 on the ground, its nose looks towards z.

const K := preload("res://scripts/skins.gd")

const ALL := {"warthog": [17.5, 4.5, 16.3], "tanker": [39.9, 12.7, 41.5], "hawk": [16.4, 5.1, 19.8], "hawk_folded": [3.6, 5.5, 17.7], "rescue": [16.4, 5.1, 19.8], "rescue_folded": [3.6, 5.5, 17.7], "tank": [3.65, 3.1, 9.4],
	"howitzer": [2.8, 2.2, 6.4], "anchor": [2.2, 2.6, 1.2], "boat": [2.6, 3.2, 8.8]}                      ## wide, high, long

const JET := Color(0.47, 0.50, 0.53, K.PAINT / 255.0)
const JET_DARK := Color(0.34, 0.37, 0.40, K.PAINT / 255.0)
const TANKER := Color(0.66, 0.68, 0.69, K.PAINT / 255.0)
const HAWK := Color(0.23, 0.26, 0.18, K.PAINT / 255.0)
const ORANGE := Color(0.84, 0.27, 0.10, K.PAINT / 255.0)
const LIGHT := Color(0.90, 0.90, 0.87, K.PAINT / 255.0)
const PANE := Color(0.10, 0.14, 0.17, K.ENAMEL / 255.0)
const BLACK := Color(0.09, 0.09, 0.10, K.PAINT / 255.0)
const RUBBER := Color(0.12, 0.12, 0.12, K.PEBBLED / 255.0)
const METAL := Color(0.48, 0.49, 0.50, K.STEEL / 255.0)
const OLIVE := Color(0.29, 0.31, 0.19, K.PAINT / 255.0)
const OLIVE_DARK := Color(0.21, 0.23, 0.14, K.PAINT / 255.0)
const FOAM := Color(0.92, 0.38, 0.10, K.PAINT / 255.0)
const BONE := Color(0.90, 0.88, 0.80, K.PAINT / 255.0)

var m: FurnitureKit


static func draw(maker: FurnitureKit, kind: String) -> void:
	var o := MilitaryThings.new()
	o.m = maker
	o.call("_" + kind)


# ------------------------------------------------------------------ helpers

## A hull through rings [z, y of its middle, half as wide, half as high], from the back to the front. from, to: only these corners of
## each ring (a stripe, a canopy), `out` a little outside.
func hull(rings: Array, sides: int, col: Color, square := 2.0, from := 0, to := -1, out := 0.0) -> void:
	var points := []
	for r: Array in rings:
		var ring := PackedVector3Array()
		for k in sides + 1:
			var a := TAU * k / sides
			var d := Vector2(cos(a), sin(a))
			if square > 2.0:
				d *= pow(pow(absf(d.x), square) + pow(absf(d.y), square), -1.0 / square)
			ring.append(Vector3(d.x * (float(r[2]) + out), float(r[1]) + d.y * (float(r[3]) + out), r[0]))
		points.append(ring)
	for q in rings.size() - 1:
		for k in range(from, sides if to < 0 else to):
			face([points[q][k], points[q][k + 1], points[q + 1][k + 1], points[q + 1][k]], col, Vector3(0, (float(rings[q][1]) + float(rings[q + 1][1])) * 0.5, (float(rings[q][0]) + float(rings[q + 1][0])) * 0.5))


## A flat face that looks away from `inner`.
func face(p: Array, col: Color, inner: Vector3) -> void:
	var a: Vector3 = p[2] - p[0]
	var n := a.cross(p[3] - p[1])
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	if n.dot((p[0] + p[1] + p[2] + p[3]) * 0.25 - inner) < 0.0:
		n = -n
	m.quad(p[0], p[1], p[2], p[3], n, col, Vector2(0, 0), Vector2(p[0].distance_to(p[1]), 0), Vector2(p[0].distance_to(p[1]), p[1].distance_to(p[2])), Vector2(0, p[1].distance_to(p[2])))


## A wing or a fin: four corners, thick at the first two, thin at the others.
func fin(a: Vector3, b: Vector3, c: Vector3, d: Vector3, thick: float, thin: float, col: Color) -> void:
	var up := (b - a).cross(d - a).normalized()
	var t := [a + up * thick * 0.5, b + up * thick * 0.5, c + up * thin * 0.5, d + up * thin * 0.5]
	var u := [a - up * thick * 0.5, b - up * thick * 0.5, c - up * thin * 0.5, d - up * thin * 0.5]
	var mid := (a + b + c + d) * 0.25
	face(t, col, mid)
	face(u, col.darkened(0.12), mid)
	for q in 4:
		var r := (q + 1) % 4
		face([t[q], t[r], u[r], u[q]], col.darkened(0.06), mid)


func both(draw_: Callable) -> void:
	for e: float in [-1.0, 1.0]:
		draw_.call(e)


## A wheel that stands at x, z.
func wheel(x: float, z: float, r: float, wide: float) -> void:
	m.rod(Vector3(x - wide * 0.5, r, z), Vector3(x + wide * 0.5, r, z), r, RUBBER, 10)
	for e: float in [-1.0, 1.0]:
		disc(Vector3(x + e * wide * 0.5, r, z), Vector3(e, 0, 0), r, RUBBER, 10)
		disc(Vector3(x + e * (wide * 0.5 + 0.004), r, z), Vector3(e, 0, 0), r * 0.55, METAL, 8)


func disc(c: Vector3, n: Vector3, r: float, col: Color, sides := 10) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := n.cross(u)
	for q in sides / 2:
		var a := PI * 2.0 * q / sides
		var b := PI * 2.0 * (q + 1) / sides
		var e := func(x: float) -> Vector3: return c + (u * cos(x) + w * sin(x)) * r
		m.quad(e.call(a), e.call(b), e.call(PI * 2.0 - b), e.call(PI * 2.0 - a), n, col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


## A round thing along z, open or shut at its ends.
func pipe(x: float, y: float, z0: float, z1: float, r0: float, r1: float, col: Color, sides := 10, shut := true) -> void:
	m.inside(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), func():
		hull([[z0, y, r0, r0], [z1, y, r1, r1]], sides, col)
		if shut:
			disc(Vector3(0, y, z0), Vector3.FORWARD, r0, col.darkened(0.3), sides)
			disc(Vector3(0, y, z1), Vector3.BACK, r1, col, sides))


# ------------------------------------------------------------------ aircraft

## Straight wings, two engines on its back, a gun as long as a car, and a grin.
func _warthog() -> void:
	var body := [[-8.0, 2.15, 0.10, 0.12], [-6.2, 2.10, 0.42, 0.42], [-3.0, 2.0, 0.66, 0.74], [0.5, 1.95, 0.72, 0.86], [3.6, 1.95, 0.70, 0.86], [5.6, 1.80, 0.62, 0.72], [7.2, 1.62, 0.44, 0.48], [8.0, 1.55, 0.16, 0.18]]
	hull(body, 10, JET, 2.6)
	hull([[2.3, 2.62, 0.10, 0.06], [3.0, 2.72, 0.40, 0.42], [4.4, 2.60, 0.44, 0.46], [5.7, 2.22, 0.28, 0.16]], 8, PANE)
	pipe(0.05, 1.32, 6.9, 8.45, 0.17, 0.14, BLACK, 8)
	# The grin.
	both(func(e: float):
		face([Vector3(e * 0.52, 1.30, 7.0), Vector3(e * 0.30, 1.28, 7.72), Vector3(e * 0.32, 1.52, 7.74), Vector3(e * 0.57, 1.62, 6.7)], Color(0.62, 0.08, 0.07, K.PAINT / 255.0), Vector3.ZERO + Vector3(0, 1.5, 7.2))
		for q in 4:
			var z := 6.95 + q * 0.18
			var x := lerpf(0.565, 0.34, q / 4.0)
			face([Vector3(e * (x + 0.012), 1.53, z), Vector3(e * (x - 0.022), 1.53, z + 0.15), Vector3(e * (x - 0.01), 1.40, z + 0.075), Vector3(e * (x - 0.01), 1.40, z + 0.075)], LIGHT, Vector3(0, 1.45, 7.2))
		face([Vector3(e * 0.55, 1.84, 6.60), Vector3(e * 0.50, 1.84, 6.86), Vector3(e * 0.47, 1.99, 6.86), Vector3(e * 0.52, 1.99, 6.60)], LIGHT, Vector3(0, 1.8, 6.7)))
	both(func(e: float):
		# Flat to the pods of the wheels, then up a little.
		fin(Vector3(e * 0.4, 1.55, 1.7), Vector3(e * 0.4, 1.55, -1.5), Vector3(e * 3.0, 1.55, -1.5), Vector3(e * 3.0, 1.55, 1.7), 0.36, 0.34, JET)
		fin(Vector3(e * 3.0, 1.55, 1.7), Vector3(e * 3.0, 1.55, -1.5), Vector3(e * 8.6, 2.15, -1.0), Vector3(e * 8.6, 2.15, 0.9), 0.34, 0.16, JET)
		m.inside(Transform3D(Basis.IDENTITY, Vector3(e * 2.75, 0, 0)), func(): hull([[-1.4, 1.36, 0.10, 0.12], [-0.4, 1.32, 0.30, 0.34], [1.6, 1.32, 0.30, 0.34], [2.6, 1.40, 0.08, 0.10]], 8, JET))
		wheel(e * 2.75, 0.9, 0.45, 0.24)
		m.rod(Vector3(e * 2.75, 0.45, 0.9), Vector3(e * 2.75, 1.2, 0.9), 0.07, LIGHT, 6)
		# Engines.
		m.inside(Transform3D(Basis.IDENTITY, Vector3(e * 1.30, 0, 0)), func():
			hull([[-5.3, 3.14, 0.42, 0.42], [-4.4, 3.12, 0.62, 0.62], [-2.4, 3.05, 0.72, 0.72], [-1.6, 3.02, 0.66, 0.66]], 10, JET)
			disc(Vector3(0, 3.02, -1.62), Vector3.BACK, 0.58, BLACK, 10)
			disc(Vector3(0, 3.14, -5.28), Vector3.FORWARD, 0.36, BLACK, 10))
		m.box(minf(e * 0.45, e * 0.95), maxf(e * 0.45, e * 0.95), 2.55, 2.80, -4.0, -2.4, JET_DARK)
		# The tail: a level plane with a fin at each end.
		fin(Vector3(0, 2.12, -6.2), Vector3(0, 2.12, -7.8), Vector3(e * 2.8, 2.12, -7.8), Vector3(e * 2.8, 2.12, -6.4), 0.20, 0.14, JET)
		fin(Vector3(e * 2.85, 1.55, -6.2), Vector3(e * 2.85, 1.55, -8.0), Vector3(e * 2.85, 4.35, -8.1), Vector3(e * 2.85, 4.35, -7.0), 0.16, 0.10, JET)
		# What hangs under the wings.
		for q in 3:
			var x := e * (3.6 + q * 1.15)
			var y := 1.24 + q * 0.12
			m.box(x - 0.05, x + 0.05, y + 0.05, y + 0.32, -0.6, 0.6, JET_DARK)
			m.inside(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), func(): hull([[-1.1, y, 0.06, 0.06], [-0.6, y, 0.14, 0.14], [0.7, y, 0.14, 0.14], [1.15, y, 0.02, 0.02]], 6, OLIVE if q else LIGHT)))
	wheel(0.28, 5.2, 0.34, 0.20)
	m.rod(Vector3(0.28, 0.34, 5.2), Vector3(0.28, 1.5, 5.2), 0.06, LIGHT, 6)
	m.bump(-0.75, 0.75, 0.9, 2.9, -7.6, 8.2)
	m.bump(-3.1, 3.1, 1.3, 1.75, -1.5, 1.7)
	m.bump(-8.6, 8.6, 1.6, 2.2, -1.3, 1.4)
	m.bump(-2.1, 2.1, 2.4, 3.75, -5.3, -1.6)
	both(func(e: float): m.bump(e * 2.75 - 0.35, e * 2.75 + 0.35, 0.0, 1.6, -0.5, 2.0))


## Four engines and a boom at the tail: a filling station that flies.
func _tanker() -> void:
	var y := 3.55
	hull([[-20.4, y + 1.3, 0.10, 0.16], [-17.0, y + 0.95, 0.80, 0.90], [-11.0, y + 0.2, 1.65, 1.85], [-4.0, y, 1.85, 2.05], [12.5, y, 1.85, 2.05], [16.5, y - 0.05, 1.65, 1.80], [18.8, y - 0.35, 1.05, 1.10], [20.1, y - 0.55, 0.20, 0.24]], 12, TANKER)
	hull([[17.0, y + 0.72, 1.0, 0.62], [18.3, y + 0.30, 0.80, 0.52]], 12, PANE, 2.0, 0, 6, 0.05)
	both(func(e: float):
		fin(Vector3(e * 1.3, 2.5, 6.6), Vector3(e * 1.3, 2.5, -2.6), Vector3(e * 19.7, 4.3, -9.0), Vector3(e * 19.7, 4.3, -6.4), 0.95, 0.26, TANKER)
		fin(Vector3(e * 0.6, y + 1.0, -15.0), Vector3(e * 0.6, y + 1.0, -18.4), Vector3(e * 6.9, y + 1.7, -20.4), Vector3(e * 6.9, y + 1.7, -18.9), 0.36, 0.16, TANKER)
		for p: Vector3 in [Vector3(8.0, 2.05, 3.0), Vector3(13.2, 2.55, -1.2)]:
			m.inside(Transform3D(Basis.IDENTITY, Vector3(e * p.x, 0, 0)), func():
				hull([[p.z - 3.0, p.y + 0.06, 0.46, 0.46], [p.z - 1.0, p.y, 0.86, 0.86], [p.z + 1.0, p.y, 0.98, 0.98], [p.z + 1.5, p.y, 0.86, 0.86]], 10, TANKER)
				disc(Vector3(0, p.y, p.z + 1.46), Vector3.BACK, 0.78, BLACK, 10)
				disc(Vector3(0, p.y + 0.06, p.z - 2.98), Vector3.FORWARD, 0.4, BLACK, 10)
				m.box(-0.10, 0.10, p.y + 0.6, p.y + 1.35, p.z - 3.2, p.z + 0.4, TANKER.darkened(0.1)))
		for z: float in [-0.6, 0.75]:
			for x: float in [2.75, 3.45]:
				wheel(e * x, z, 0.60, 0.40)
		m.rod(Vector3(e * 3.1, 0.6, 0.1), Vector3(e * 2.8, 2.6, 0.1), 0.14, LIGHT, 7)
		wheel(e * 0.26, 14.6, 0.44, 0.26))
	m.rod(Vector3(0, 0.44, 14.6), Vector3(0, 2.0, 14.6), 0.10, LIGHT, 7)
	fin(Vector3(0, y + 1.6, -12.8), Vector3(0, y + 1.5, -18.6), Vector3(0, y + 9.0, -20.3), Vector3(0, y + 9.0, -17.2), 0.34, 0.18, TANKER)
	fin(Vector3(0, y + 7.0, -16.40), Vector3(0, y + 7.0, -19.92), Vector3(0, y + 8.0, -20.12), Vector3(0, y + 8.0, -16.80), 0.36, 0.33, Color(0.16, 0.24, 0.44, K.PAINT / 255.0))
	# The boom, folded up under the tail.
	m.rod(Vector3(0, y - 0.9, -12.5), Vector3(0, y - 0.1, -20.6), 0.16, LIGHT, 7)
	both(func(e: float): fin(Vector3(0, y - 0.35, -17.4), Vector3(0, y - 0.28, -18.2), Vector3(e * 0.95, y + 0.35, -18.4), Vector3(e * 0.95, y + 0.35, -17.8), 0.06, 0.04, LIGHT))
	m.detail(true)
	both(func(e: float):
		for q in 3:
			m.box(e * 1.855 - 0.01, e * 1.855 + 0.01, y + 0.3, y + 0.62, 11.0 - q * 6.5, 11.4 - q * 6.5, PANE))
	m.detail(false)
	m.bump(-1.9, 1.9, 1.5, 5.7, -13.0, 19.6)
	m.bump(-9.0, 9.0, 2.0, 3.2, -5.5, 5.5)
	both(func(e: float):
		m.bump(e * 3.1 - 0.7, e * 3.1 + 0.7, 0.0, 2.5, -1.3, 1.4)
		m.bump(e * 8.0 - 0.9, e * 8.0 + 0.9, 1.1, 3.0, 0.0, 4.5)
		m.bump(e * 13.2 - 0.9, e * 13.2 + 0.9, 1.6, 3.5, -4.2, 0.3))
	m.bump(-0.4, 0.4, 0.0, 1.8, 14.1, 15.1)


func _hawk() -> void:
	_helicopter(HAWK, HAWK, false)


func _hawk_folded() -> void:
	m.inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.78)), func(): _helicopter(HAWK, HAWK, true))


## The Coast Guard's: white, orange at the nose and the tail.
func _rescue() -> void:
	_helicopter(LIGHT, ORANGE, false)


func _rescue_folded() -> void:
	m.inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.78)), func(): _helicopter(LIGHT, ORANGE, true))


func _helicopter(body: Color, ends: Color, folded: bool) -> void:
	# (The middle of the rotor is a little before the middle of it all.)
	hull([[-1.8, 1.75, 0.95, 0.72], [-0.6, 1.62, 1.16, 1.02], [3.6, 1.62, 1.16, 1.02]], 10, body, 3.2)
	hull([[3.6, 1.62, 1.16, 1.02], [5.0, 1.55, 1.10, 0.98], [6.3, 1.28, 0.88, 0.68], [7.0, 1.12, 0.40, 0.30]], 10, ends, 3.0)
	hull([[-8.4, 2.15, 0.16, 0.26], [-5.5, 2.0, 0.30, 0.38], [-1.8, 1.75, 0.92, 0.70]], 8, ends, 2.6)
	# Panes round the front.
	both(func(e: float):
		face([Vector3(e * 0.10, 1.75, 6.42), Vector3(e * 0.86, 1.72, 5.86), Vector3(e * 0.90, 2.42, 4.85), Vector3(e * 0.10, 2.50, 5.15)], PANE, Vector3(0, 1.4, 4.0))
		face([Vector3(e * 1.19, 1.62, 5.05), Vector3(e * 1.215, 1.62, 3.95), Vector3(e * 1.17, 2.36, 3.95), Vector3(e * 1.06, 2.36, 4.75)], PANE, Vector3(0, 1.6, 4.4))
		for z: float in [2.6, 1.2, 0.1]:
			face([Vector3(e * 1.20, 1.75, z), Vector3(e * 1.20, 1.75, z - 0.72), Vector3(e * 1.17, 2.32, z - 0.72), Vector3(e * 1.17, 2.32, z)], PANE, Vector3(0, 1.6, z)))
	# The engines on the roof, the mast.
	hull([[-1.6, 2.80, 0.50, 0.26], [-0.4, 2.90, 0.86, 0.44], [2.6, 2.90, 0.80, 0.42], [3.5, 2.75, 0.40, 0.20]], 8, body.darkened(0.08), 2.8)
	both(func(e: float):
		pipe(e * 0.86, 2.82, -1.1, 1.5, 0.26, 0.30, body.darkened(0.18), 8)
		disc(Vector3(e * 0.86, 2.82, 1.51), Vector3.BACK, 0.22, BLACK, 8))
	m.rod(Vector3(0, 3.2, 1.1), Vector3(0, 3.82, 1.1), 0.16, METAL, 8)
	m.rod(Vector3(0, 3.66, 1.1), Vector3(0, 3.86, 1.1), 0.42, METAL.darkened(0.3), 8)
	for q in 4:
		var a := TAU * q / 4.0 + 0.55
		var way := Vector3(cos(a), 0, sin(a))
		if folded:
			way = Vector3([-0.09, 0.09, -0.03, 0.03][q], -0.02, -1.0).normalized()
		var side := Vector3(-way.z, 0, way.x) * 0.26
		var c := Vector3(way.x * 0.4, 3.78, 1.1 + way.z * 0.4) + (Vector3(0, 0.03 * q, 0) if folded else Vector3.ZERO)
		var tip := Vector3(0, 3.78, 1.1) + way * 8.1 + Vector3(0, -0.42 if not folded else -0.1 + 0.03 * q, 0)
		fin(c - side, c + side, tip + side, tip - side, 0.05, 0.035, BLACK)
	# The tail bends up; its rotor is on the right.
	fin(Vector3(0, 2.05, -7.2), Vector3(0, 2.0, -8.5), Vector3(0, 4.35, -9.7), Vector3(0, 4.35, -8.9), 0.30, 0.20, ends)
	both(func(e: float): fin(Vector3(0, 2.15, -7.4), Vector3(0, 2.15, -8.5), Vector3(e * (2.1 if not folded else 1.5), 2.15, -8.5), Vector3(e * (2.1 if not folded else 1.5), 2.15, -7.7), 0.12, 0.08, ends))
	for q in 4:
		var a := TAU * q / 4.0 + 0.3
		var way := Vector3(0, sin(a), cos(a))
		var side := Vector3(0, -way.z, way.y) * 0.12
		var c := Vector3(0.30, 4.05, -9.2)
		fin(c - side, c + side, c + side + way * 1.35, c - side + way * 1.35, 0.03, 0.02, BLACK)
	m.rod(Vector3(0.0, 4.05, -9.2), Vector3(0.36, 4.05, -9.2), 0.12, METAL, 7)
	both(func(e: float):
		wheel(e * 1.35, 4.3, 0.34, 0.24)
		m.rod(Vector3(e * 1.35, 0.34, 4.3), Vector3(e * 1.05, 1.1, 3.5), 0.07, METAL, 6))
	wheel(0.0, -5.4, 0.22, 0.16)
	m.rod(Vector3(0, 0.22, -5.4), Vector3(0, 1.75, -4.7), 0.06, METAL, 6)
	if ends != body:
		# The slash of the Coast Guard, and a winch over the door.
		both(func(e: float):
			face([Vector3(e * 1.215, 0.8, -0.2), Vector3(e * 1.215, 0.8, -0.75), Vector3(e * 1.215, 1.66, -0.35), Vector3(e * 1.215, 1.66, 0.2)], ORANGE, Vector3(0, 1.4, 0))
			face([Vector3(e * 1.215, 0.8, -0.85), Vector3(e * 1.215, 0.8, -1.05), Vector3(e * 1.215, 1.66, -0.65), Vector3(e * 1.215, 1.66, -0.45)], Color(0.12, 0.24, 0.48, K.PAINT / 255.0), Vector3(0, 1.4, 0)))
		m.rod(Vector3(0.95, 2.72, 2.2), Vector3(1.75, 2.72, 2.2), 0.11, METAL, 7)
	m.bump(-1.2, 1.2, 0.5, 3.2, -1.6, 6.6)
	m.bump(-0.5, 0.5, 1.5, 2.4, -8.6, -1.6)
	m.bump(-0.25, 0.25, 2.2, 4.3, -9.6, -8.0)
	both(func(e: float): m.bump(e * 1.35 - 0.15, e * 1.35 + 0.15, 0.0, 0.7, 3.9, 4.7))


# ------------------------------------------------------------------ on the ground

## Something from the last century on its slab of concrete, the hatches welded shut.
func _tank() -> void:
	m.box(-2.9, 2.9, -0.6, 0.10, -5.2, 5.2, Color(0.66, 0.65, 0.61, K.TERRAZZO / 255.0), m.SIDES | m.TOP)
	m.bump(-2.9, 2.9, -0.5, 0.10, -5.2, 5.2)
	m.inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.10, -0.9)), func():
		both(func(e: float):
			var x0 := e * 1.18
			var x1 := e * 1.80
			var lo := minf(x0, x1)
			var hi := maxf(x0, x1)
			var track := [Vector2(-2.9, 0.62), Vector2(-2.3, 0.0), Vector2(2.4, 0.0), Vector2(3.15, 0.62), Vector2(3.0, 0.94), Vector2(-2.8, 0.94)]
			for q in track.size():
				var a: Vector2 = track[q]
				var b: Vector2 = track[(q + 1) % track.size()]
				face([Vector3(lo, a.y, a.x), Vector3(hi, a.y, a.x), Vector3(hi, b.y, b.x), Vector3(lo, b.y, b.x)], RUBBER, Vector3((lo + hi) * 0.5, 0.5, 0))
			for x: float in [lo, hi]:
				for t: Array in [[0, 1, 2, 3], [0, 3, 4, 5]]:
					face(t.map(func(q): return Vector3(x, track[q].y, track[q].x)), RUBBER.darkened(0.3), Vector3((lo + hi) * 0.5, 0.5, 0))
			for q in 6:
				var z := -2.15 + q * 0.90
				disc(Vector3(e * 1.815, 0.42, z), Vector3(e, 0, 0), 0.36, OLIVE_DARK, 10)
				disc(Vector3(e * 1.825, 0.42, z), Vector3(e, 0, 0), 0.15, METAL, 6)
			fin(Vector3(e * 1.14, 1.0, 3.1), Vector3(e * 1.14, 1.0, -3.0), Vector3(e * 1.83, 1.0, -3.0), Vector3(e * 1.83, 1.0, 3.1), 0.05, 0.05, OLIVE)
			for z: float in [-1.9, -0.6, 0.7]:
				m.box(minf(e * 1.22, e * 1.76), maxf(e * 1.22, e * 1.76), 1.02, 1.34, z - 0.5, z + 0.5, OLIVE_DARK))
		# The hull with its sloping front, the round turret.
		hull([[-3.1, 0.95, 1.12, 0.30], [-2.8, 0.95, 1.18, 0.50], [1.6, 0.92, 1.18, 0.52], [3.2, 0.72, 1.05, 0.16]], 8, OLIVE, 5.0)
		hull([[-1.9, 1.86, 0.70, 0.28], [-1.2, 1.88, 1.12, 0.42], [0.5, 1.88, 1.18, 0.44], [1.5, 1.80, 0.72, 0.32], [1.75, 1.78, 0.40, 0.24]], 10, OLIVE, 2.8)
		pipe(0, 1.84, 1.7, 5.0, 0.10, 0.075, OLIVE, 8)
		pipe(0, 1.84, 5.0, 5.35, 0.13, 0.13, OLIVE_DARK, 8)
		pipe(0, 1.84, 3.3, 3.8, 0.13, 0.13, OLIVE, 8)
		m.rod(Vector3(0.45, 2.24, -0.3), Vector3(0.45, 2.52, -0.3), 0.34, OLIVE, 9)
		disc(Vector3(0.45, 2.52, -0.3), Vector3.UP, 0.34, OLIVE_DARK, 9)
		m.rod(Vector3(-0.45, 2.26, -0.4), Vector3(-0.45, 2.34, -0.4), 0.28, OLIVE_DARK, 8)
		m.box(0.40, 0.50, 2.55, 2.68, -0.3, 0.9, BLACK)
		for e: Array in [[-1.21, -1.0], [1.21, 1.0]]:
			# (A white star, as they had them.)
			_star(Vector3(e[0], 1.88, -0.35), Vector3(e[1], 0, 0), 0.26))
	m.bump(-1.85, 1.85, 0.1, 1.45, -4.0, 2.3)
	m.bump(-1.15, 1.15, 1.45, 2.5, -2.8, 0.8)
	m.bump(-0.12, 0.12, 1.80, 2.08, 0.8, 4.4)


func _star(c: Vector3, n: Vector3, r: float) -> void:
	var u := Vector3.UP
	var w := n.cross(u).normalized()
	for q in 5:
		var at := func(a: float, far: float) -> Vector3: return c + (u * cos(a) + w * sin(a)) * far
		var a := TAU * q / 5.0
		m.quad(c, at.call(a - TAU / 10.0, r * 0.40), at.call(a, r), at.call(a + TAU / 10.0, r * 0.40), n, LIGHT, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


func _howitzer() -> void:
	m.box(-2.0, 2.0, -0.6, 0.08, -3.4, 3.4, Color(0.66, 0.65, 0.61, K.TERRAZZO / 255.0), m.SIDES | m.TOP)
	m.bump(-2.0, 2.0, -0.5, 0.08, -3.4, 3.4)
	m.inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0.6)), func():
		both(func(e: float):
			wheel(e * 1.05, 0.0, 0.62, 0.26)
			fin(Vector3(e * 0.42, 0.62, 0.1), Vector3(e * 0.42, 0.44, 0.1), Vector3(e * 1.15, 0.04, -3.5), Vector3(e * 1.15, 0.22, -3.5), 0.20, 0.14, OLIVE)
			m.box(e * 1.15 - 0.16, e * 1.15 + 0.16, -0.02, 0.26, -3.75, -3.5, OLIVE_DARK)
			fin(Vector3(e * 0.16, 0.55, 0.42), Vector3(e * 0.16, 1.55, 0.22), Vector3(e * 0.86, 1.45, 0.16), Vector3(e * 0.86, 0.62, 0.36), 0.04, 0.04, OLIVE))
		m.rod(Vector3(-0.95, 0.62, 0), Vector3(0.95, 0.62, 0), 0.10, OLIVE_DARK, 7)
		m.box(-0.20, 0.20, 0.62, 1.10, -0.35, 0.35, OLIVE_DARK)
		m.inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 1.18, 0)), func():
			pipe(0, 0.0, -1.1, 2.7, 0.13, 0.09, OLIVE, 8)
			pipe(0, 0.0, -1.35, -0.9, 0.20, 0.20, OLIVE_DARK, 8)
			pipe(0, -0.20, -0.9, 1.2, 0.10, 0.10, OLIVE_DARK, 7)
			pipe(0, 0.0, 2.7, 3.0, 0.14, 0.14, OLIVE_DARK, 8)))
	m.bump(-1.2, 1.2, 0.0, 1.5, -0.1, 1.3)
	m.bump(-0.2, 0.2, 1.0, 2.0, -0.6, 3.2)
	both(func(e: float): m.bump(e * 0.8 - 0.25, e * 0.8 + 0.25, 0.0, 0.7, -2.9, 0.0))


## An anchor somebody painted, leaning on its stone.
func _anchor() -> void:
	var c := Color(0.10, 0.11, 0.13, K.STEEL / 255.0)
	m.box(-1.2, 1.2, -0.5, 0.34, -0.55, 0.55, Color(0.56, 0.54, 0.50, K.GRANITE / 255.0), m.SIDES | m.TOP)
	m.bump(-1.2, 1.2, -0.4, 0.34, -0.55, 0.55)
	m.inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.36, 0)), func():
		m.rod(Vector3(0, 0.05, 0), Vector3(0, 2.0, 0), 0.075, c, 7)
		m.rod(Vector3(-0.62, 1.66, 0), Vector3(0.62, 1.66, 0), 0.05, c, 6)
		var ring := []
		for q in 9:
			ring.append(Vector3(cos(TAU * q / 8.0) * 0.15, 2.14 + sin(TAU * q / 8.0) * 0.15, 0))
		m.bar(ring, 0.035, c, 5)
		var arc := []
		for q in 7:
			var a := PI + PI * q / 6.0
			arc.append(Vector3(cos(a) * 0.86, 0.80 + sin(a) * 0.74, 0))
		m.bar(arc, 0.07, c, 6)
		both(func(e: float): fin(Vector3(e * 0.86, 1.18, -0.02), Vector3(e * 1.04, 0.78, -0.02), Vector3(e * 0.66, 0.66, 0.16), Vector3(e * 0.66, 0.66, 0.16), 0.06, 0.05, c)))
	m.bump(-0.9, 0.9, 0.34, 2.3, -0.15, 0.2)


## The fast boat with the thick orange collar, on its trailer.
func _boat() -> void:
	var alu := Color(0.66, 0.68, 0.69, K.BRUSHED / 255.0)
	both(func(e: float):
		m.box(e * 0.95 - 0.05, e * 0.95 + 0.05, 0.46, 0.58, -3.2, 2.6, METAL)
		wheel(e * 1.14, -1.7, 0.34, 0.22)
		wheel(e * 1.14, -0.9, 0.34, 0.22)
		m.rod(Vector3(e * 0.95, 0.52, 2.6), Vector3(0, 0.52, 4.3), 0.05, METAL, 5)
		m.rod(Vector3(e * 0.95, 0.52, -0.4), Vector3(e * 0.70, 0.95, -0.4), 0.05, METAL, 5))
	for z: float in [-2.6, 0.0, 2.4]:
		m.box(-0.95, 0.95, 0.48, 0.56, z - 0.05, z + 0.05, METAL)
	m.rod(Vector3(0, 0.0, 3.7), Vector3(0, 0.6, 3.7), 0.05, METAL, 6)
	# Hull: a V with the bow up, then the collar round it.
	var deep := [[-3.3, 1.02, 0.44, 0.62], [1.6, 1.02, 0.44, 0.60], [3.4, 0.62, 0.70, 0.30], [4.2, 0.05, 1.05, 0.05]]                 # [z, half wide, keel, chine less]
	for q in deep.size() - 1:
		var a: Array = deep[q]
		var b: Array = deep[q + 1]
		both(func(e: float):
			face([Vector3(0, a[2] + 0.14, a[0]), Vector3(e * a[1], a[2] + 0.42, a[0]), Vector3(e * b[1], b[2] + 0.42, b[0]), Vector3(0, b[2] + 0.14, b[0])], alu, Vector3(0, 1.5, 0))
			face([Vector3(e * a[1], a[2] + 0.42, a[0]), Vector3(e * a[1], 1.42, a[0]), Vector3(e * b[1], 1.52, b[0]), Vector3(e * b[1], b[2] + 0.42, b[0])], alu, Vector3(0, 1.2, a[0])))
	m.box(-1.0, 1.0, 0.9, 1.42, -3.32, -3.28, alu)
	m.box(-1.0, 1.0, 1.10, 1.14, -3.3, 2.0, Color(0.45, 0.47, 0.48, K.RIBBED / 255.0), m.TOP)
	both(func(e: float):
		disc(Vector3(e * 1.06, 1.44, -3.4), Vector3.FORWARD, 0.24, FOAM, 8))
	m.bar([Vector3(-1.06, 1.44, -3.4), Vector3(-1.06, 1.48, 1.6), Vector3(-0.66, 1.54, 3.4), Vector3(0, 1.58, 4.2), Vector3(0.66, 1.54, 3.4), Vector3(1.06, 1.48, 1.6), Vector3(1.06, 1.44, -3.4)], 0.24, FOAM, 8)
	# The cabin.
	hull([[-1.35, 1.75, 0.80, 0.62], [1.15, 1.75, 0.80, 0.62], [1.55, 1.50, 0.76, 0.36]], 8, alu, 5.0)
	both(func(e: float):
		face([Vector3(e * 0.815, 1.78, -1.1), Vector3(e * 0.815, 1.78, 0.95), Vector3(e * 0.80, 2.24, 0.80), Vector3(e * 0.80, 2.24, -1.1)], PANE, Vector3(0, 1.8, 0))
		face([Vector3(e * 0.04, 1.90, 1.56), Vector3(e * 0.66, 1.90, 1.55), Vector3(e * 0.66, 2.28, 1.25), Vector3(e * 0.04, 2.28, 1.26)], PANE, Vector3(0, 1.6, 0)))
	m.box(-0.72, 0.72, 2.38, 2.44, -1.3, 1.1, FOAM)
	m.rod(Vector3(0, 2.4, -0.7), Vector3(0, 3.05, -0.7), 0.04, LIGHT, 6)
	m.box(-0.30, 0.30, 2.72, 2.80, -0.80, -0.60, LIGHT)
	m.box(-0.10, 0.10, 2.44, 2.56, 0.5, 0.7, Color(0.14, 0.34, 0.86, K.ENAMEL / 255.0))
	both(func(e: float):
		m.soft(e * 0.42 - 0.20, e * 0.42 + 0.20, 1.40, 2.05, -3.85, -3.35, 0.06, BLACK)
		m.box(e * 0.42 - 0.07, e * 0.42 + 0.07, 0.72, 1.42, -3.75, -3.5, BLACK)
		face([Vector3(e * 1.30, 1.36, 0.9), Vector3(e * 1.30, 1.36, 0.6), Vector3(e * 1.30, 1.60, 0.72), Vector3(e * 1.30, 1.60, 1.02)], Color(0.12, 0.24, 0.48, K.PAINT / 255.0), Vector3.ZERO))
	m.bump(-1.25, 1.25, 0.3, 1.7, -3.9, 2.4)
	m.bump(-0.8, 0.8, 1.7, 2.4, -1.35, 1.4)
	m.bump(-0.6, 0.6, 0.4, 1.7, 2.4, 4.3)
