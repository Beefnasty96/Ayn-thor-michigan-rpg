class_name PlaneKit
extends CampKit
## The aircraft of the airports, as models (CampModels): from an ultralight to an airliner with two aisles. Built of few, flat faces.
## A model's name is "air_KIND_LOOK_WAY": the look picks its colors, the way is how people get on: 0 its door is shut, 1 a jet bridge
## comes to it, 2 stairs stand before it. The airliners have a cabin to walk through, a cockpit, and bags to search; the small ones are
## searched from outside.
##
## In here a plane's nose points along x, z is to its right; it stands with its nose to the front (see CampKit).

## In the order of PLANES in tools/airfields.py.
const TYPES := ["trainer", "lowwing", "cub", "twin", "ultralight", "glider", "heli", "kingair", "feeder", "jet", "bigjet", "crj", "ejet", "narrow", "wide", "cargo", "warbird", "bomber", "seaplane"]
const AIRLINERS := ["crj", "ejet", "narrow", "wide"]
const SMALL_ONES := ["trainer", "lowwing", "cub", "twin", "ultralight", "glider", "heli", "warbird", "seaplane"]
const PAINTS := K.ENAMEL / 255.0
const WHITE_ := Color(0.88, 0.88, 0.87, PAINTS)
const SILVER := Color(0.66, 0.67, 0.69, K.BRUSHED / 255.0)
const TIRE := Color(0.10, 0.10, 0.10, K.PEBBLED / 255.0)
const LEG := Color(0.62, 0.63, 0.64, PAINTS)
const COWL := Color(0.45, 0.46, 0.48, K.BRUSHED / 255.0)
const HOLE := Color(0.05, 0.05, 0.055, K.CLOTH / 255.0)
const LINER := Color(0.82, 0.81, 0.77, K.PAINT / 255.0)
const CARPET := Color(0.22, 0.25, 0.33, K.CLOTH / 255.0)

## Airlines: name, belly and body, tail, second color, seats.
const AIRLINES := [
	["DULLTAH", Color(0.90, 0.90, 0.90), Color(0.10, 0.16, 0.38), Color(0.72, 0.12, 0.17), Color(0.14, 0.20, 0.42)],
	["DULLTAH", Color(0.90, 0.90, 0.90), Color(0.10, 0.16, 0.38), Color(0.72, 0.12, 0.17), Color(0.14, 0.20, 0.42)],
	["DULLTAH", Color(0.90, 0.90, 0.90), Color(0.10, 0.16, 0.38), Color(0.72, 0.12, 0.17), Color(0.14, 0.20, 0.42)],
	["UNTIED", Color(0.88, 0.88, 0.89), Color(0.10, 0.28, 0.62), Color(0.76, 0.60, 0.22), Color(0.20, 0.26, 0.40)],
	["AMERICAN'T", Color(0.76, 0.78, 0.81), Color(0.14, 0.30, 0.55), Color(0.76, 0.14, 0.16), Color(0.24, 0.24, 0.27)],
	["SPEARIT", Color(0.94, 0.80, 0.10), Color(0.94, 0.80, 0.10), Color(0.08, 0.08, 0.08), Color(0.12, 0.12, 0.13)],
	["SOUTHWORST", Color(0.16, 0.26, 0.60), Color(0.82, 0.30, 0.12), Color(0.94, 0.66, 0.14), Color(0.18, 0.24, 0.46)],
	["FRONTEAR", Color(0.90, 0.91, 0.90), Color(0.10, 0.40, 0.24), Color(0.30, 0.62, 0.34), Color(0.16, 0.30, 0.22)],
]
const FREIGHT := [["FEDUP", Color(0.90, 0.90, 0.90), Color(0.32, 0.12, 0.48), Color(0.94, 0.42, 0.08)], ["UPSET", Color(0.90, 0.90, 0.90), Color(0.30, 0.18, 0.09), Color(0.92, 0.68, 0.14)]]
## Small planes: body, stripe.
const SCHEMES := [[Color(0.90, 0.90, 0.88), Color(0.66, 0.12, 0.13)], [Color(0.90, 0.90, 0.88), Color(0.12, 0.24, 0.52)], [Color(0.88, 0.86, 0.78), Color(0.16, 0.36, 0.22)], [Color(0.90, 0.90, 0.88), Color(0.86, 0.48, 0.10)],
	[Color(0.90, 0.72, 0.12), Color(0.08, 0.08, 0.09)], [Color(0.70, 0.13, 0.13), Color(0.90, 0.90, 0.88)], [Color(0.78, 0.80, 0.82), Color(0.14, 0.18, 0.34)]]

var look := 0
var way := 0
var body := WHITE_
var stripe := WHITE_


func build(name_: String) -> void:
	var p := name_.split("_")
	look = int(p[2]) if p.size() > 2 else 0
	way = int(p[3]) if p.size() > 3 else 0
	var s: Array = SCHEMES[posmod(look, SCHEMES.size())]
	body = Color(s[0], PAINTS)
	stripe = Color(s[1], PAINTS)
	turn(0, 0, 0, -90.0, func(): call("_p_" + p[1]))


## How many looks a kind has.
static func looks(kind: String) -> int:
	return AIRLINES.size() if kind in AIRLINERS else FREIGHT.size() if kind == "cargo" else 3 if kind in ["warbird", "bomber"] else SCHEMES.size()


## The number on its tail.
func tail_number() -> String:
	var r := hash("%s %d" % [get_script().resource_path, look * 7 + way])
	return "N%d%s%s" % [100 + absi(r) % 899, "ABCDEFGHJKLMNPQRSTUVWXYZ"[absi(r / 7) % 24], "ABCDEFGHJKLMNPQRSTUVWXYZ"[absi(r / 91) % 24]]


# ------------------------------------------------------------------ shapes

## A hull along x. st: its cross sections from the nose back, [x, height of the middle, half as wide, half as high, (z of the middle)];
## ang: degrees round one side, from the belly (-90) to the top (90). tint.call(number of the section, of the angle, side) -> color, or
## null to leave that face out. inward: seen from inside.
func hull(st: Array, ang: Array, tint: Callable, inward := false) -> void:
	for s: float in [1.0, -1.0]:
		var run := 0.0
		for i in st.size() - 1:
			var a: Array = st[i]
			var b: Array = st[i + 1]
			var long := absf(float(a[0]) - float(b[0]))
			for k in ang.size() - 1:
				var c: Variant = tint.call(i, k, s)
				if c == null:
					continue
				var p := [_on_hull(a, ang[k], s), _on_hull(a, ang[k + 1], s), _on_hull(b, ang[k + 1], s), _on_hull(b, ang[k], s)]
				_face(p, c, Vector3(0.0, float(a[1]) + float(b[1]), (float(a[4]) + float(b[4])) if a.size() > 4 else 0.0) * 0.5, run, inward)
			run += long


static func _on_hull(s: Array, deg: float, side_: float) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(s[0], float(s[1]) + sin(a) * float(s[3]), (float(s[4]) if s.size() > 4 else 0.0) + side_ * cos(a) * float(s[2]))


## A flat face of three or four corners that looks away from a line along x (or to it).
func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, col: Color, u0: Vector2, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
	# (The way round is read from the first three corners: they must not be two only, as at the point of a cone.)
	if p0.is_equal_approx(p1):
		super.quad(p2, p3, p0, p1, nrm, col, u2, u3, u0, u1)
	else:
		super.quad(p0, p1, p2, p3, nrm, col, u0, u1, u2, u3)


func _face(p: Array, c: Color, axis: Vector3, run := 0.0, inward := false) -> void:
	var n: Vector3 = (p[2] - p[0]).cross(p[3] - p[1])
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	var mid: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25
	var out := Vector3(0.0, mid.y - axis.y, mid.z - axis.z)
	if out.length_squared() < 1e-5:
		out = Vector3(mid.x, 0, 0)
	if n.dot(out) < 0.0 and absf(n.x) < 0.98:
		n = -n
	if inward:
		n = -n
	var h: float = p[0].distance_to(p[1])
	var long: float = absf(p[0].x - p[3].x)
	quad(p[0], p[1], p[2], p[3], n, c, Vector2(run, 0), Vector2(run, h), Vector2(run + long, h), Vector2(run + long, 0))


## A round shape along x round (y, z): [[x, radius], ...] from front to back. hollow: seen from inside, as the mouth of an engine.
func pipe(list: Array, y: float, z: float, c: Color, sides := 10, hollow := false) -> void:
	if plain:
		sides = 6
	for i in list.size() - 1:
		var a: Array = list[i]
		var b: Array = list[i + 1]
		for k in sides:
			var u := TAU * (k + 0.5) / sides
			var v := TAU * (k + 1.5) / sides
			var p := [Vector3(a[0], y + sin(u) * a[1], z + cos(u) * a[1]), Vector3(a[0], y + sin(v) * a[1], z + cos(v) * a[1]), Vector3(b[0], y + sin(v) * b[1], z + cos(v) * b[1]), Vector3(b[0], y + sin(u) * b[1], z + cos(u) * b[1])]
			if absf(float(a[0]) - float(b[0])) < 0.001:
				var n := Vector3.RIGHT if float(a[1]) < float(b[1]) else Vector3.LEFT
				quad(p[0], p[1], p[2], p[3], n, c, Vector2(p[0].z, p[0].y), Vector2(p[1].z, p[1].y), Vector2(p[2].z, p[2].y), Vector2(p[3].z, p[3].y))
			else:
				_face(p, c, Vector3(0, y, z), 0.0, hollow)


## A wing, tail or fin: from its leading edge at a, ca deep, to that at b, cb deep; ta and tb thick. `up`: which way its top looks.
func foil(a: Vector3, ca: float, b: Vector3, cb: float, ta: float, tb: float, up: Vector3, c: Color, end := Color(0, 0, 0, 0)) -> void:
	var tip := end if end.a > 0.0 else c
	var p := []
	for e: Array in [[a, ca, ta], [b, cb, tb]]:
		var o: Vector3 = e[0]
		p.append([o, o + Vector3(-float(e[1]) * 0.35, 0, 0) + up * float(e[2]) * 0.5, o + Vector3(-float(e[1]), 0, 0), o + Vector3(-float(e[1]) * 0.35, 0, 0) - up * float(e[2]) * 0.5])
	for k in 4:
		var q: Array = [p[0][k], p[0][(k + 1) % 4], p[1][(k + 1) % 4], p[1][k]]
		var n: Vector3 = (q[2] - q[0]).cross(q[3] - q[1])
		if n.length_squared() < 1e-8:
			n = (q[1] - q[0]).cross(q[2] - q[0])
		n = n.normalized()
		if n.dot(up) * (1.0 if k < 2 else -1.0) < 0.0:
			n = -n
		var wide: float = a.distance_to(b)
		quad(q[0], q[1], q[2], q[3], n, c, Vector2(0, 0), Vector2(0, ca * 0.5), Vector2(wide, ca * 0.5), Vector2(wide, 0))
	var out := (b - a).normalized()
	fan(p[1], out, tip, [Vector2.ZERO, Vector2(cb * 0.35, tb), Vector2(cb, 0), Vector2(cb * 0.35, -tb)])


## Both sides of a wing.
func pair(a: Vector3, ca: float, b: Vector3, cb: float, ta: float, tb: float, c: Color, end := Color(0, 0, 0, 0)) -> void:
	for s: float in [1.0, -1.0]:
		foil(Vector3(a.x, a.y, a.z * s), ca, Vector3(b.x, b.y, b.z * s), cb, ta, tb, Vector3.UP, c, end)


## What one bumps into on such a wing: in steps along it, from the middle out.
func _wing_solid(a: Vector3, ca: float, b: Vector3, cb: float, thick: float, steps := 3, hull := 0.0) -> void:
	if plain:
		return
	var from := hull / maxf(b.z, 0.01)          # (inside the body of an airliner is its cabin, not the wing)
	for s: float in [1.0, -1.0]:
		for q in steps:
			var f0 := lerpf(from, 1.0, float(q) / steps)
			var f1 := lerpf(from, 1.0, float(q + 1) / steps)
			var u := a.lerp(b, (f0 + f1) * 0.5)
			var c := lerpf(ca, cb, (f0 + f1) * 0.5)
			var z0 := lerpf(a.z, b.z, f0) * s
			var z1 := lerpf(a.z, b.z, f1) * s
			bump(u.x - c, u.x, u.y - thick * 0.5, u.y + thick * 0.5, minf(z0, z1), maxf(z0, z1))


## A wheel on a leg from (x, y, z) down.
func wheel(x: float, y: float, z: float, r: float, wide := 0.16, two := 0.0, leg := 0.05, c := LEG, foot := INF) -> void:
	var fz := z if foot == INF else foot
	rod(Vector3(x, y, z), Vector3(x, r, fz), leg, c, 6)
	for o: float in [-two, two] if two > 0.0 else [0.0]:
		if plain:
			box(x - r * 0.8, x + r * 0.8, 0.02, r * 1.8, fz + o - wide * 0.5, fz + o + wide * 0.5, TIRE)
		else:
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, r, fz + o)), func():
				turned(0, 0, [Vector2(0.0, -wide * 0.42), Vector2(r * 0.5, -wide * 0.45), Vector2(r * 0.86, -wide * 0.5), Vector2(r, -wide * 0.25), Vector2(r, wide * 0.25), Vector2(r * 0.86, wide * 0.5), Vector2(r * 0.5, wide * 0.45), Vector2(0.0, wide * 0.42)], 10, TIRE)
				for q: float in [-1.0, 1.0]:
					turned(0, 0, [Vector2(r * 0.5, q * wide * 0.46), Vector2(0.0, q * wide * 0.48)], 8, SILVER))
		if leg > 0.03:
			bump(x - r * 0.8, x + r * 0.8, 0.0, r * 1.8, fz + o - wide * 0.5, fz + o + wide * 0.5)


## A propeller at the front of something, with its cone.
func prop(x: float, y: float, z: float, r: float, blades: int, turn_: float, cone := SILVER) -> void:
	pipe([[x + 0.22, 0.01], [x + 0.12, 0.09], [x - 0.04, 0.14]], y, z, cone, 6)
	for q in blades:
		var a := turn_ + TAU * q / blades
		inside(Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, y, z)), func():
			box(-0.018, 0.018, 0.1, r * 0.86, -r * 0.055, r * 0.055, Color(0.13, 0.13, 0.14, PAINTS))
			box(-0.018, 0.018, r * 0.86, r, -r * 0.055, r * 0.055, Color(0.85, 0.66, 0.12, PAINTS)))


func _bulk(x0: float, x1: float, y0: float, y1: float, half: float) -> void:
	bump(x0, x1, y0, y1, -half, half)


# ------------------------------------------------------------------ small ones with propellers

const SIDE := [-90.0, -48.0, -8.0, 38.0, 72.0, 90.0]


## The body of a small plane. glass: which sections (from the nose) have windows at the sides; shield: which has the windshield.
func _light(st: Array, glass: Array, shield: int, row := 2, band := 1) -> void:
	hull(st, SIDE, func(i: int, k: int, _s: float) -> Variant:
		if i in glass and k == row or i == shield and k >= row:
			return PANE
		return stripe if k == band and i > 0 else body)
	hull([st[-1], [float(st[-1][0]) - 0.02, st[-1][1], 0.001, 0.001]], SIDE, func(_i, _k, _s): return stripe)


func _numbers(x: float, y: float, z: float, caps := 0.26) -> void:
	for s: float in [1.0, -1.0]:
		turn(x, y, z * s, 0.0 if s > 0.0 else 180.0, func(): letters(Vector3.ZERO, tail_number(), caps, 1.7, stripe if look != 5 else Color(0.2, 0.2, 0.2)))


func _tail(x: float, y: float, half: float, chord: float, high: float, c: Color) -> void:
	pair(Vector3(x + chord, y, 0.0), chord, Vector3(x + chord * 0.75, y, half), chord * 0.72, 0.09, 0.05, c, stripe)
	foil(Vector3(x + chord * 1.15, y, 0.0), chord * 1.15, Vector3(x + chord * 0.30, y + high, 0.0), chord * 0.62, 0.10, 0.05, Vector3.BACK, stripe)
	_wing_solid(Vector3(x + chord, y, 0.0), chord, Vector3(x + chord * 0.75, y, half), chord * 0.72, 0.12, 1)


func _trainer_body() -> void:
	_light([[3.80, 1.32, 0.30, 0.30], [3.45, 1.32, 0.50, 0.42], [2.30, 1.34, 0.56, 0.50], [1.62, 1.55, 0.60, 0.74], [0.75, 1.55, 0.60, 0.75], [-0.25, 1.53, 0.56, 0.72], [-1.15, 1.46, 0.42, 0.52], [-3.75, 1.55, 0.11, 0.20], [-4.10, 1.58, 0.06, 0.19]], [3, 4, 5], 2)
	prop(3.86, 1.32, 0.0, 0.95, 2, 0.5 + look)
	pipe([[3.80, 0.0], [3.80, 0.30]], 1.32, 0, stripe, 8)
	pair(Vector3(1.55, 2.24, 0.0), 1.62, Vector3(1.42, 2.36, 5.45), 1.15, 0.20, 0.12, body, stripe)
	_wing_solid(Vector3(1.55, 2.24, 0.0), 1.62, Vector3(1.42, 2.36, 5.45), 1.15, 0.18)
	for s: float in [1.0, -1.0]:
		rod(Vector3(1.0, 1.02, 0.56 * s), Vector3(0.95, 2.22, 2.5 * s), 0.045, body, 5)
	_tail(-4.12, 1.60, 1.70, 1.0, 1.35, body)
	_numbers(-2.4, 1.52, 0.30)
	bump(-1.1, 3.8, 0.85, 2.2, -0.56, 0.56)
	bump(-4.1, -1.1, 1.3, 1.8, -0.22, 0.22)
	hold("cockpit", 60, 0.2, 1.8, 0.95, 1.7, -0.60, 0.60, "suitcase_old")
	hold("baggage compartment", 120, -1.1, 0.1, 1.0, 1.7, -0.60, 0.60, "suitcase")


func _p_trainer() -> void:
	_trainer_body()
	wheel(2.75, 0.95, 0.0, 0.20, 0.13)
	for s: float in [1.0, -1.0]:
		wheel(0.35, 0.86, 0.45 * s, 0.22, 0.15, 0.0, 0.045, body, 1.22 * s)


## The same on floats.
func _p_seaplane() -> void:
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), _trainer_body)
	for s: float in [1.0, -1.0]:
		var st := []
		for e: Array in [[3.6, 0.62, 0.10, 0.10], [3.0, 0.48, 0.34, 0.30], [0.4, 0.42, 0.38, 0.36], [-0.2, 0.50, 0.34, 0.28], [-3.0, 0.62, 0.12, 0.14]]:
			st.append(e + [1.25 * s])
		hull(st, [-90.0, -30.0, 40.0, 90.0], func(_i, k, _s): return stripe if k == 0 else Color(0.80, 0.81, 0.82, PAINTS))
		for x: float in [1.9, 0.2]:
			rod(Vector3(x, 0.72, 1.25 * s), Vector3(x - 0.1, 1.75, 0.5 * s), 0.05, SILVER, 5)
		bump(-3.0, 3.5, 0.05, 0.78, 1.25 * s - 0.34, 1.25 * s + 0.34)
	rod(Vector3(1.9, 0.6, -1.25), Vector3(1.9, 0.6, 1.25), 0.04, SILVER, 5)
	rod(Vector3(0.2, 0.6, -1.25), Vector3(0.2, 0.6, 1.25), 0.04, SILVER, 5)


func _p_lowwing() -> void:
	_light([[3.30, 1.18, 0.30, 0.28], [2.95, 1.18, 0.50, 0.40], [1.85, 1.20, 0.57, 0.46], [1.10, 1.36, 0.60, 0.66], [0.30, 1.37, 0.60, 0.68], [-0.55, 1.34, 0.55, 0.62], [-1.35, 1.26, 0.42, 0.44], [-3.35, 1.32, 0.12, 0.20], [-3.65, 1.34, 0.06, 0.18]], [3, 4, 5], 2)
	prop(3.36, 1.18, 0.0, 0.93, 2, 1.1 + look * 0.7)
	pipe([[3.30, 0.0], [3.30, 0.28]], 1.18, 0, stripe, 8)
	pair(Vector3(1.35, 0.90, 0.0), 1.65, Vector3(1.10, 1.30, 5.3), 1.20, 0.22, 0.12, body, stripe)
	_wing_solid(Vector3(1.35, 0.90, 0.0), 1.65, Vector3(1.10, 1.30, 5.3), 1.20, 0.2)
	_tail(-3.68, 1.42, 1.65, 0.9, 1.15, body)
	_numbers(-2.2, 1.30, 0.28)
	wheel(2.25, 0.85, 0.0, 0.19, 0.13)
	for s: float in [1.0, -1.0]:
		wheel(0.45, 0.95, 1.5 * s, 0.20, 0.14, 0.0, 0.05, body)
	bump(-1.3, 3.3, 0.75, 2.0, -0.55, 0.55)
	bump(-3.6, -1.3, 1.1, 1.6, -0.2, 0.2)
	hold("cockpit", 60, -0.2, 1.4, 0.95, 1.8, -0.60, 0.60, "suitcase_old")
	hold("baggage compartment", 100, -1.3, -0.2, 0.95, 1.7, -0.58, 0.58, "suitcase")


## An old one of tubes and cloth that sits on its tail. Most are yellow.
func _p_cub() -> void:
	if look % 3 != 2:
		body = Color(SCHEMES[4][0], PAINTS)
		stripe = Color(SCHEMES[4][1], PAINTS)
	inside(Transform3D(Basis(Vector3.BACK, 0.19), Vector3(1.55, 0.0, 0.0)), func():
		inside(Transform3D(Basis.IDENTITY, Vector3(-1.45, 0.10, 0.0)), func():
			_light([[3.05, 1.15, 0.22, 0.26], [2.75, 1.15, 0.36, 0.36], [2.00, 1.18, 0.38, 0.46], [1.35, 1.36, 0.40, 0.66], [0.10, 1.34, 0.40, 0.64], [-0.95, 1.22, 0.33, 0.48], [-3.35, 1.10, 0.06, 0.16], [-3.45, 1.10, 0.05, 0.15]], [3, 4], 2)
			prop(3.12, 1.15, 0.0, 0.90, 2, 0.3)
			for s: float in [1.0, -1.0]:
				for q in 2:
					rod(Vector3(2.6 - q * 0.25, 1.15, 0.30 * s), Vector3(2.6 - q * 0.25, 1.12, 0.62 * s), 0.09, COWL, 5)
				rod(Vector3(1.45, 0.72, 0.38 * s), Vector3(0.9, 1.98, 2.4 * s), 0.035, body, 5)
			pair(Vector3(1.45, 2.02, 0.0), 1.60, Vector3(1.40, 2.10, 5.3), 1.50, 0.18, 0.12, body, body)
			_wing_solid(Vector3(1.45, 2.02, 0.0), 1.60, Vector3(1.40, 2.10, 5.3), 1.50, 0.16, 2)
			_tail(-3.55, 1.22, 1.45, 0.85, 0.95, body)
			bump(-0.9, 3.0, 0.75, 1.95, -0.38, 0.38)
			bump(-3.5, -0.9, 0.95, 1.4, -0.16, 0.16)
			hold("cockpit", 40, -0.8, 1.4, 0.85, 1.75, -0.40, 0.40, "suitcase_old")))
	for s: float in [1.0, -1.0]:
		wheel(1.75, 1.05, 0.34 * s, 0.30, 0.20, 0.0, 0.04, Color(0.1, 0.1, 0.1, PAINTS), 0.90 * s)
	wheel(-3.25, 0.42, 0.0, 0.09, 0.07, 0.0, 0.02)


func _nacelle(x: float, y: float, z: float, r: float, long: float, blades: int, pr: float) -> void:
	pipe([[x, r * 0.62], [x - 0.35, r], [x - long * 0.55, r], [x - long, r * 0.30]], y, z, body, 8)
	pipe([[x, 0.0], [x, r * 0.62]], y, z, HOLE, 8)
	prop(x + 0.08, y, z, pr, blades, z * 1.7 + look)
	bump(x - long, x, y - r, y + r, z - r, z + r)


func _p_twin() -> void:
	_light([[4.75, 1.45, 0.08, 0.08], [4.2, 1.46, 0.38, 0.32], [2.55, 1.50, 0.60, 0.50], [1.75, 1.66, 0.64, 0.70], [0.65, 1.66, 0.64, 0.72], [-0.55, 1.62, 0.60, 0.68], [-1.6, 1.56, 0.46, 0.50], [-4.5, 1.68, 0.12, 0.22], [-4.8, 1.70, 0.06, 0.2]], [3, 4, 5], 2)
	pair(Vector3(1.7, 1.12, 0.0), 1.9, Vector3(1.2, 1.55, 6.15), 1.10, 0.26, 0.12, body, stripe)
	_wing_solid(Vector3(1.7, 1.12, 0.0), 1.9, Vector3(1.2, 1.55, 6.15), 1.10, 0.22)
	for s: float in [1.0, -1.0]:
		_nacelle(2.6, 1.30, 1.95 * s, 0.38, 2.7, 3, 0.95)
		wheel(0.7, 1.15, 1.95 * s, 0.24, 0.17)
	_tail(-4.85, 1.80, 2.2, 1.15, 1.6, body)
	_numbers(-2.9, 1.62, 0.36)
	wheel(3.6, 1.2, 0.0, 0.19, 0.13)
	bump(-1.6, 4.6, 1.05, 2.3, -0.6, 0.6)
	bump(-4.7, -1.6, 1.35, 1.95, -0.24, 0.24)
	hold("cockpit", 80, 0.5, 2.0, 1.1, 2.0, -0.64, 0.64, "suitcase_old")
	hold("baggage compartment", 200, -1.6, 0.0, 1.1, 2.0, -0.62, 0.62, "suitcase")
	hold("nose compartment", 90, 2.6, 4.2, 1.1, 1.8, -0.58, 0.58, "suitcase")


func _p_kingair() -> void:
	_light([[6.55, 1.60, 0.10, 0.10], [5.9, 1.62, 0.45, 0.38], [4.55, 1.70, 0.72, 0.62], [3.85, 1.84, 0.80, 0.80], [2.2, 1.86, 0.80, 0.82], [0.4, 1.86, 0.80, 0.82], [-1.6, 1.86, 0.78, 0.80], [-3.0, 1.88, 0.62, 0.62], [-5.9, 2.10, 0.16, 0.28], [-6.3, 2.12, 0.08, 0.24]], [], 2)
	detail(true)
	for s: float in [1.0, -1.0]:
		for q in 5:
			turn(2.9 - q * 0.95, 2.06, 0.775 * s, 0.0 if s > 0 else 180.0, func(): _porthole(0.17))
	detail(false)
	pair(Vector3(2.5, 1.25, 0.0), 2.3, Vector3(1.6, 1.85, 8.25), 1.0, 0.32, 0.12, body, stripe)
	_wing_solid(Vector3(2.5, 1.25, 0.0), 2.3, Vector3(1.6, 1.85, 8.25), 1.0, 0.25)
	for s: float in [1.0, -1.0]:
		_nacelle(4.3, 1.52, 2.55 * s, 0.46, 4.4, 4, 1.18)
		wheel(1.4, 1.35, 2.55 * s, 0.25, 0.16, 0.15)
	foil(Vector3(-4.3, 2.2, 0), 2.2, Vector3(-5.75, 4.35, 0), 1.45, 0.16, 0.1, Vector3.BACK, stripe)
	pair(Vector3(-5.55, 4.32, 0), 1.35, Vector3(-6.0, 4.35, 2.8), 0.85, 0.13, 0.07, body, stripe)
	_numbers(-3.7, 1.95, 0.52, 0.30)
	wheel(5.2, 1.4, 0.0, 0.22, 0.15)
	bump(-3.0, 6.4, 1.15, 2.6, -0.76, 0.76)
	bump(-6.2, -3.0, 1.6, 2.4, -0.35, 0.35)
	hold("cabin", 160, 0.4, 3.9, 1.2, 2.4, -0.8, 0.8, "suitcase")
	hold("baggage compartment", 200, -3.0, 0.2, 1.2, 2.4, -0.78, 0.78, "suitcase")


func _porthole(r: float) -> void:
	var points := range(8).map(func(q: int) -> Vector3: return Vector3(cos(TAU * (q + 0.5) / 8.0) * r * 0.85, sin(TAU * (q + 0.5) / 8.0) * r, 0.02))
	fan(points, Vector3.BACK, PANE, points.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))


## A big single for parcels and islands.
func _p_feeder() -> void:
	_light([[5.35, 1.75, 0.30, 0.34], [4.9, 1.75, 0.50, 0.50], [3.1, 1.80, 0.70, 0.68], [2.4, 2.02, 0.80, 0.95], [1.0, 2.04, 0.82, 0.98], [-1.5, 2.04, 0.82, 0.98], [-2.8, 2.02, 0.68, 0.80], [-5.6, 2.35, 0.18, 0.34], [-6.0, 2.38, 0.08, 0.30]], [3], 2)
	prop(5.42, 1.75, 0.0, 1.32, 3, 0.4 + look)
	pipe([[5.35, 0.0], [5.35, 0.32]], 1.75, 0, HOLE, 8)
	detail(true)
	for s: float in [1.0, -1.0]:
		for q in 3:
			turn(0.5 - q * 0.95, 2.22, 0.80 * s, 0.0 if s > 0 else 180.0, func(): front(-0.25, 0.25, -0.2, 0.2, 0.02, PANE))
	detail(false)
	pair(Vector3(2.15, 2.98, 0.0), 2.0, Vector3(1.85, 3.25, 7.9), 1.25, 0.28, 0.14, body, stripe)
	_wing_solid(Vector3(2.15, 2.98, 0.0), 2.0, Vector3(1.85, 3.25, 7.9), 1.25, 0.24)
	for s: float in [1.0, -1.0]:
		rod(Vector3(1.5, 1.2, 0.75 * s), Vector3(1.3, 2.95, 3.4 * s), 0.07, body, 5)
		wheel(0.2, 1.15, 0.6 * s, 0.34, 0.22, 0.0, 0.08, body, 1.75 * s)
	soft(-1.6, 3.0, 0.72, 1.12, -0.55, 0.55, 0.12, body)
	_tail(-6.0, 2.45, 3.0, 1.4, 2.2, body)
	_numbers(-3.6, 2.12, 0.62, 0.34)
	wheel(4.2, 1.3, 0.0, 0.26, 0.18)
	bump(-2.8, 5.3, 0.75, 3.0, -0.78, 0.78)
	bump(-5.9, -2.8, 1.7, 2.7, -0.4, 0.4)
	hold("cargo hold", 900, -2.6, 1.0, 1.1, 2.7, -0.82, 0.82, "box_stack_3")
	hold("cargo pod", 300, -1.6, 3.0, 0.7, 1.15, -0.58, 0.58, "suitcase")
	hold("cockpit", 60, 1.2, 2.9, 1.2, 2.6, -0.80, 0.80, "suitcase_old")


# ------------------------------------------------------------------ light things

func _p_ultralight() -> void:
	var tube := Color(0.72, 0.73, 0.75, K.BRUSHED / 255.0)
	var cloth := Color(stripe, K.CLOTH / 255.0)
	pair(Vector3(0.7, 2.25, 0.0), 1.55, Vector3(0.35, 2.45, 4.6), 1.35, 0.14, 0.10, cloth, Color(body, K.CLOTH / 255.0))
	for s: float in [1.0, -1.0]:
		rod(Vector3(0.3, 0.55, 0.3 * s), Vector3(0.2, 2.3, 2.6 * s), 0.025, tube, 5)
		wheel(-0.35, 0.8, 0.12 * s, 0.22, 0.13, 0.0, 0.03, tube, 0.75 * s)
		rod(Vector3(-0.6, 2.15, 0.12 * s), Vector3(-2.7, 1.2, 0.05 * s), 0.025, tube, 5)
	rod(Vector3(1.7, 0.45, 0.0), Vector3(-2.75, 0.95, 0.0), 0.04, tube, 6)
	rod(Vector3(0.1, 0.6, 0.0), Vector3(-0.1, 2.2, 0.0), 0.035, tube, 6)
	rod(Vector3(1.4, 0.5, 0.0), Vector3(0.6, 2.2, 0.0), 0.03, tube, 6)
	wheel(1.5, 0.45, 0.0, 0.17, 0.10, 0.0, 0.03, tube)
	pipe([[1.85, 0.05], [1.4, 0.30], [0.9, 0.36]], 0.68, 0.0, stripe, 8)
	soft(-0.05, 0.40, 0.62, 0.72, -0.22, 0.22, 0.03, DARK)
	soft(-0.12, 0.02, 0.70, 1.25, -0.22, 0.22, 0.04, DARK)
	soft(-0.75, -0.30, 1.72, 2.05, -0.2, 0.2, 0.05, COWL)
	turn(-0.85, 0, 0, 180.0, func(): prop(0.0, 1.85, 0.0, 0.72, 2, 0.9))
	_tail(-3.1, 1.0, 1.15, 0.7, 0.95, cloth)
	bump(-0.6, 1.8, 0.1, 1.2, -0.3, 0.3)
	bump(-2.9, -0.6, 0.7, 1.2, -0.08, 0.08)
	hold("seat pouch", 15, -0.1, 0.5, 0.4, 1.0, -0.3, 0.3, "suitcase_old")


func _p_glider() -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, 0.09), Vector3(0, 0, 0)), func():
		hull([[2.7, 0.62, 0.03, 0.03], [2.2, 0.66, 0.22, 0.22], [1.2, 0.74, 0.32, 0.42], [0.1, 0.80, 0.33, 0.46], [-0.9, 0.86, 0.26, 0.32], [-3.7, 1.02, 0.08, 0.10]], SIDE, func(i, k, _s): return PANE if i in [1, 2] and k >= 3 else WHITE_)
		pair(Vector3(0.45, 1.02, 0.0), 0.95, Vector3(0.20, 1.35, 7.5), 0.42, 0.14, 0.05, WHITE_, stripe)
		_wing_solid(Vector3(0.45, 1.02, 0.0), 0.95, Vector3(0.20, 1.35, 7.5), 0.42, 0.12)
		foil(Vector3(-3.0, 1.0, 0), 0.9, Vector3(-3.45, 2.15, 0), 0.6, 0.09, 0.05, Vector3.BACK, WHITE_)
		pair(Vector3(-3.4, 2.12, 0.0), 0.5, Vector3(-3.5, 2.14, 1.3), 0.32, 0.06, 0.04, WHITE_, stripe)
		bump(-0.9, 2.4, 0.25, 1.25, -0.32, 0.32)
		bump(-3.7, -0.9, 0.8, 1.15, -0.12, 0.12))
	wheel(0.5, 0.4, 0.0, 0.18, 0.12, 0.0, 0.03)
	hold("cockpit", 30, 0.0, 2.0, 0.4, 1.2, -0.35, 0.35, "suitcase_old")


func _p_heli() -> void:
	hull([[1.95, 1.25, 0.12, 0.15], [1.65, 1.28, 0.52, 0.48], [0.95, 1.38, 0.66, 0.72], [-0.25, 1.42, 0.66, 0.76], [-1.0, 1.50, 0.46, 0.58], [-1.7, 1.75, 0.18, 0.26], [-5.2, 2.05, 0.08, 0.10]], SIDE, func(i, k, _s): return PANE if i <= 1 and k >= 2 or i == 2 and k == 2 else stripe if k == 1 else body)
	rod(Vector3(-0.2, 2.1, 0), Vector3(-0.2, 2.75, 0), 0.07, COWL, 6)
	soft(-0.95, 0.35, 2.05, 2.40, -0.28, 0.28, 0.1, body)
	pipe([[-0.1, 0.0], [-0.1, 0.12], [-0.3, 0.12], [-0.3, 0.0]], 2.76, 0, COWL, 6)
	turn(-0.2, 2.74, 0, 24.0 + look * 31.0, func():
		for s: float in [1.0, -1.0]:
			quad(Vector3(0.1 * s, 0.04, -0.13), Vector3(0.1 * s, 0.04, 0.13), Vector3(5.2 * s, -0.12, 0.13), Vector3(5.2 * s, -0.12, -0.13), Vector3.UP, Color(0.22, 0.22, 0.23, PAINTS), Vector2(0, 0), Vector2(0.26, 0), Vector2(0.26, 5), Vector2(0, 5))
			quad(Vector3(0.1 * s, 0.02, -0.13), Vector3(0.1 * s, 0.02, 0.13), Vector3(5.2 * s, -0.14, 0.13), Vector3(5.2 * s, -0.14, -0.13), Vector3.DOWN, Color(0.22, 0.22, 0.23, PAINTS), Vector2(0, 0), Vector2(0.26, 0), Vector2(0.26, 5), Vector2(0, 5)))
	foil(Vector3(-4.6, 2.05, 0), 0.75, Vector3(-5.3, 3.0, 0), 0.45, 0.08, 0.05, Vector3.BACK, stripe)
	foil(Vector3(-4.7, 2.05, 0), 0.6, Vector3(-5.2, 1.35, 0), 0.4, 0.08, 0.05, Vector3.FORWARD, stripe)
	pair(Vector3(-3.6, 1.95, 0.0), 0.5, Vector3(-3.7, 1.95, 0.8), 0.4, 0.06, 0.04, body)
	inside(Transform3D(Basis(Vector3.BACK, 0.7), Vector3(-5.3, 2.05, -0.16)), func(): box(-0.75, 0.75, -0.05, 0.05, -0.012, 0.012, COWL))
	for s: float in [1.0, -1.0]:
		rod(Vector3(1.5, 0.12, 0.95 * s), Vector3(-1.5, 0.05, 0.95 * s), 0.045, COWL, 6)
		rod(Vector3(1.5, 0.12, 0.95 * s), Vector3(1.85, 0.28, 0.95 * s), 0.045, COWL, 6)
		for x: float in [0.8, -0.7]:
			rod(Vector3(x, 0.09, 0.95 * s), Vector3(x, 0.85, 0.42 * s), 0.035, COWL, 6)
	_numbers(-3.0, 1.85, 0.17, 0.17)
	bump(-1.0, 1.8, 0.75, 2.2, -0.62, 0.62)
	bump(-5.2, -1.0, 1.6, 2.2, -0.16, 0.16)
	hold("cabin", 80, -0.9, 1.2, 0.8, 1.9, -0.68, 0.68, "suitcase")


# ------------------------------------------------------------------ business jets

func _jet(k: float, windows: int) -> void:
	var y := 1.75 * k
	hull([[7.2 * k, y - 0.22 * k, 0.05, 0.05], [6.7 * k, y - 0.17 * k, 0.40 * k, 0.34 * k], [5.6 * k, y - 0.08 * k, 0.72 * k, 0.62 * k], [4.9 * k, y, 0.82 * k, 0.80 * k], [3.0 * k, y, 0.86 * k, 0.86 * k], [-2.4 * k, y, 0.86 * k, 0.86 * k], [-4.2 * k, y + 0.12 * k, 0.66 * k, 0.68 * k], [-6.8 * k, y + 0.42 * k, 0.16 * k, 0.24 * k]], SIDE, func(i, q, _s): return PANE if i == 2 and q >= 2 and q <= 3 else stripe if q == 1 and i > 1 else body)
	hull([[-6.8 * k, y + 0.42 * k, 0.16 * k, 0.24 * k], [-6.82 * k, y + 0.42 * k, 0.001, 0.001]], SIDE, func(_i, _q, _s): return HOLE)
	detail(true)
	for s: float in [1.0, -1.0]:
		for q in windows:
			turn(2.7 * k - q * 5.0 * k / windows, y + 0.26 * k, 0.835 * k * s, 0.0 if s > 0 else 180.0, func(): _porthole(0.17 * k))
	turn(3.6 * k, 0, -0.862 * k, 180.0, func():
		for x: float in [-0.35 * k, 0.35 * k]:
			box(x - 0.012, x + 0.012, y - 0.5 * k, y + 0.62 * k, -0.2, 0.0, COWL))
	detail(false)
	var root := Vector3(1.5 * k, y - 0.62 * k, 0.0)
	var tip := Vector3(-1.4 * k, y - 0.25 * k, 7.0 * k)
	pair(root, 3.0 * k, tip, 0.95 * k, 0.36 * k, 0.1 * k, Color(0.78, 0.79, 0.80, PAINTS), stripe)
	_wing_solid(root, 3.0 * k, tip, 0.95 * k, 0.3 * k)
	for s: float in [1.0, -1.0]:
		foil(tip * Vector3(1, 1, s), 0.95 * k, tip * Vector3(1, 1, s) + Vector3(-0.6 * k, 0.75 * k, 0.15 * k * s), 0.4 * k, 0.07, 0.04, Vector3(0, 0, -s), stripe)
		var z := 1.42 * k * s
		pipe([[-2.3 * k, 0.36 * k], [-2.5 * k, 0.46 * k], [-3.6 * k, 0.46 * k], [-4.7 * k, 0.28 * k]], y + 0.42 * k, z, body, 9)
		pipe([[-2.36 * k, 0.0], [-2.3 * k, 0.36 * k]], y + 0.42 * k, z, HOLE, 9, true)
		pipe([[-4.7 * k, 0.28 * k], [-4.6 * k, 0.0]], y + 0.42 * k, z, HOLE, 9, true)
		box(-4.0 * k, -2.8 * k, y + 0.34 * k, y + 0.46 * k, minf(0.6 * k * s, z), maxf(0.6 * k * s, z), body)
		bump(-4.6 * k, -2.3 * k, y, y + 0.85 * k, z - 0.45 * k, z + 0.45 * k)
		wheel(-1.0 * k, y - 0.6 * k, 1.35 * k * s, 0.27 * k, 0.16 * k, 0.15 * k if k > 1.2 else 0.0)
	foil(Vector3(-4.3 * k, y + 0.7 * k, 0), 2.6 * k, Vector3(-6.4 * k, y + 2.9 * k, 0), 1.5 * k, 0.2 * k, 0.12 * k, Vector3.BACK, stripe)
	pair(Vector3(-6.3 * k, y + 2.86 * k, 0), 1.35 * k, Vector3(-7.1 * k, y + 2.92 * k, 2.6 * k), 0.75 * k, 0.12 * k, 0.07 * k, body, stripe)
	_numbers(-3.0 * k, y - 0.02, 0.80 * k, 0.24 * k)
	wheel(5.4 * k, y - 0.4 * k, 0.0, 0.21 * k, 0.12 * k, 0.1 * k)
	bump(-4.2 * k, 6.6 * k, y - 0.82 * k, y + 0.82 * k, -0.8 * k, 0.8 * k)
	bump(-6.8 * k, -4.2 * k, y - 0.3 * k, y + 0.7 * k, -0.4 * k, 0.4 * k)
	hold("cabin", 200, -1.5 * k, 4.6 * k, y - 0.8 * k, y + 0.5 * k, -0.86 * k, 0.86 * k, "suitcase")
	hold("baggage compartment", 300, -4.4 * k, -1.6 * k, y - 0.8 * k, y + 0.5 * k, -0.84 * k, 0.84 * k, "suitcase")


func _p_jet() -> void:
	if look % 3 == 0:
		body = WHITE_
	_jet(1.0, 6)


func _p_bigjet() -> void:
	body = WHITE_ if look % 2 == 0 else Color(0.80, 0.81, 0.82, PAINTS)
	_jet(1.62, 7)


# ------------------------------------------------------------------ airliners

## o: "long", "hw", "hh": half width and height of the body, "cy": height of its middle, "floor", "nose", "tail": how long they taper,
## "span", "root", "tip": of the wing, "sweep": how far back its tips are, "wx", "wy": where it starts, "eng": on "wing" or "tail",
## "er", "el": radius and length of an engine, "ez": how far out, "fin": height, "tee": the tailplane is on top of it,
## "seats": across, "rows": every so many meters
func _airliner(o: Dictionary) -> void:
	var a: Array = AIRLINES[posmod(look, AIRLINES.size())]
	var c := Color(a[1], PAINTS)
	var tail_c := Color(a[2], PAINTS)
	var second := Color(a[3], PAINTS)
	var belly := Color(0.72, 0.73, 0.75, PAINTS) if a[0] != "SPEARIT" else c
	var L: float = o.long
	var hw: float = o.hw
	var hh: float = o.hh
	var cy: float = o.cy
	var fl: float = o.floor
	var top: float = fl + 2.06
	var x1: float = L * 0.5 - float(o.nose)
	var x0: float = -L * 0.5 + float(o.tail)
	var da: float = x1 - 0.55
	var db: float = da - 1.05
	var a_low := rad_to_deg(asin((fl - cy) / hh))
	var a_top := rad_to_deg(asin(minf((top - cy) / hh, 0.985)))
	var ang := [-90.0, -56.0, a_low, lerpf(a_low, a_top, 0.42), a_top, maxf(a_top + 8.0, 72.0), 90.0]
	var N: float = o.nose
	var st := [[L * 0.5, cy - hh * 0.30, 0.03, 0.03], [L * 0.5 - N * 0.10, cy - hh * 0.27, hw * 0.34, hh * 0.32], [L * 0.5 - N * 0.34, cy - hh * 0.17, hw * 0.66, hh * 0.62], [L * 0.5 - N * 0.60, cy - hh * 0.05, hw * 0.87, hh * 0.90],
		[x1, cy, hw, hh], [da, cy, hw, hh], [db, cy, hw, hh], [0.0, cy, hw, hh], [x0, cy, hw, hh], [x0 - float(o.tail) * 0.45, cy + hh * 0.16, hw * 0.74, hh * 0.80], [-L * 0.5 + 0.4, cy + hh * 0.52, hw * 0.16, hh * 0.24]]
	var open := way > 0 and not plain
	hull(st, ang, func(i: int, k: int, s: float) -> Variant:
		if i == 5 and s < 0.0 and (k == 2 or k == 3):
			return null if open else belly if way > 0 else c
		if i == 2 and (k == 3 or k == 4):
			return PANE
		if i >= 9:
			return tail_c
		return belly if k <= 1 and i > 1 else c)
	pipe([[-L * 0.5 + 0.4, hh * 0.2], [-L * 0.5 + 0.38, 0.0]], cy + hh * 0.52, 0, HOLE, 8)
	# The wing.
	var root := Vector3(o.wx, o.wy, 0.0)
	var tip := Vector3(float(o.wx) - float(o.sweep), float(o.wy) + float(o.span) * 0.045, float(o.span) * 0.5)
	var gray := Color(0.70, 0.71, 0.73, PAINTS)
	pair(root, o.root, tip, o.tip, float(o.root) * 0.13, float(o.tip) * 0.1, gray, tail_c)
	_wing_solid(root, o.root, tip, o.tip, float(o.root) * 0.12, 5, hw - 0.05)
	for s: float in [1.0, -1.0]:
		foil(tip * Vector3(1, 1, s), o.tip, tip * Vector3(1, 1, s) + Vector3(-float(o.tip) * 0.7, float(o.tip) * 1.2, float(o.tip) * 0.25 * s), float(o.tip) * 0.45, 0.10, 0.05, Vector3(0, 0, -s), tail_c)
		var r: float = o.er
		var el: float = o.el
		var ex: float
		var ey: float
		var z: float = float(o.ez) * s
		if o.eng == "wing":
			var f: float = float(o.ez) / (float(o.span) * 0.5)
			ex = lerpf(root.x, tip.x, f) + el * 0.55
			ey = lerpf(root.y, tip.y, f) - r * 1.02 - 0.12
			box(ex - el * 0.9, ex - el * 0.25, ey + r * 0.8, ey + r * 1.02 + 0.3, z - 0.12, z + 0.12, gray)
		else:
			ex = x0 + 0.6
			ey = cy + hh * 0.38
			box(ex - el * 0.75, ex - el * 0.3, ey - 0.12, ey + 0.12, minf(z, hw * 0.7 * s), maxf(z, hw * 0.7 * s), gray)
		pipe([[ex, r * 0.86], [ex - el * 0.10, r], [ex - el * 0.55, r * 0.98], [ex - el * 0.82, r * 0.74]], ey, z, tail_c if a[0] != "SPEARIT" else second, 10)
		pipe([[ex - 0.25, 0.0], [ex, r * 0.86]], ey, z, HOLE, 10, true)
		pipe([[ex - el * 0.80, r * 0.74], [ex - el * 0.80, r * 0.52]], ey, z, HOLE, 10)
		pipe([[ex - el * 0.80, r * 0.52], [ex - el, r * 0.26], [ex - el * 0.98, 0.0]], ey, z, SILVER, 8)
		bump(ex - el, ex, ey - r, ey + r, z - r, z + r)
		var mz: float = o.get("track", hw * 1.35)
		wheel(root.x - float(o.root) * 0.80, o.wy, mz * s, o.wheel, float(o.wheel) * 0.7, float(o.wheel) * 0.75, 0.12)
		if o.get("four", false):
			wheel(root.x - float(o.root) * 0.80 - float(o.wheel) * 2.3, float(o.wheel) * 1.1, mz * s, o.wheel, float(o.wheel) * 0.7, float(o.wheel) * 0.75, 0.10)
	wheel(x1 - 0.2, cy - hh * 0.8, 0.0, float(o.wheel) * 0.72, float(o.wheel) * 0.5, float(o.wheel) * 0.5, 0.09)
	# The tail.
	var fx: float = -L * 0.5 + float(o.tail) * 0.72
	var fh: float = o.fin
	var fr: float = float(o.tail) * 0.62
	foil(Vector3(fx, cy + hh * 0.75, 0), fr, Vector3(fx - fh * 0.78, cy + hh * 0.75 + fh, 0), fr * 0.42, 0.32, 0.16, Vector3.BACK, tail_c, second)
	var tz: float = float(o.span) * 0.19
	if o.get("tee", false):
		pair(Vector3(fx - fh * 0.74, cy + hh * 0.75 + fh * 0.97, 0), fr * 0.45, Vector3(fx - fh * 0.74 - tz * 0.5, cy + hh * 0.75 + fh * 0.97, tz), fr * 0.22, 0.2, 0.08, gray, tail_c)
	else:
		pair(Vector3(fx - fr * 0.25, cy + hh * 0.42, 0), fr * 0.62, Vector3(fx - fr * 0.25 - tz * 0.6, cy + hh * 0.42 + tz * 0.1, tz), fr * 0.26, 0.22, 0.08, gray, tail_c)
	if plain:
		return
	# Its name, windows, doors that stay shut.
	var y0 := fl + 1.02
	var y1 := y0 + 0.36
	var zy := func(y: float) -> float:
		for k in ang.size() - 1:
			var u := sin(deg_to_rad(ang[k])) * hh + cy
			var v := sin(deg_to_rad(ang[k + 1])) * hh + cy
			if y <= v:
				return lerpf(cos(deg_to_rad(ang[k])) * hw, cos(deg_to_rad(ang[k + 1])) * hw, clampf((y - u) / maxf(v - u, 0.01), 0.0, 1.0))
		return 0.0
	var holes := []                         # x of the middle of each window
	var x := db - 1.3
	while x > x0 + 0.6:
		holes.append(x)
		x -= float(o.pitch)
	var za: float = zy.call(y0) + 0.012
	var zb: float = zy.call(y1) + 0.012
	for s: float in [1.0, -1.0]:
		var n := Vector3(0, za - zb, (y1 - y0) * s).normalized() if s > 0 else Vector3(0, za - zb, -(y1 - y0)).normalized()
		for h: float in holes:
			quad(Vector3(h - 0.13, y0, za * s), Vector3(h + 0.13, y0, za * s), Vector3(h + 0.13, y1, zb * s), Vector3(h - 0.13, y1, zb * s), n, PANE, Vector2.ZERO, Vector2(0.26, 0), Vector2(0.26, 0.36), Vector2(0, 0.36))
		# (Letters are upright, see Campgrounds._write: under the windows the hull is, too.)
		var word: String = a[0]
		var caps := hh * 0.25
		var yy := y0 - caps * 0.95
		var out := maxf(float(zy.call(yy - caps * 0.75)), float(zy.call(yy + caps * 0.75))) + 0.025
		turn(db - 1.0 - word.length() * caps * 0.45, yy, out * s, 0.0 if s > 0 else 180.0, func(): letters(Vector3.ZERO, word, caps, word.length() * caps * 1.1, tail_c if c.r > 0.5 else second))
	_cabin(o, a, x1, x0, da, db, ang, holes, y0, y1)
	if way == 2:
		_airstairs((da + db) * 0.5, fl, zy.call(fl))


## The inside of an airliner.
func _cabin(o: Dictionary, a: Array, x1: float, x0: float, da: float, db: float, _ang: Array, holes: Array, y0: float, y1: float) -> void:
	var hw: float = o.hw - 0.10
	var hh: float = o.hh - 0.08
	var cy: float = o.cy
	var fl: float = o.floor
	var top: float = fl + 2.06
	var zi := func(y: float) -> float: return sqrt(maxf(0.0, 1.0 - pow((y - cy) / hh, 2.0))) * hw
	var levels := [fl, y0, y1, top, minf(top + 0.14, cy + hh * 0.97)]
	var front_x: float = x1 + float(o.nose) * 0.34                   # the instrument panel
	var ends := [x1 - 0.25, x0 + 0.1]
	var seat := Color(a[4], K.CLOTH / 255.0)
	var open := way > 0
	indoor(func():
		for s: float in [1.0, -1.0]:
			for k in levels.size():
				var ya: float = levels[k]
				var last: bool = k == levels.size() - 1
				var yb: float = ya if last else levels[k + 1]
				var u: float = zi.call(ya)
				var v: float = 0.0 if last else zi.call(yb)
				var n := Vector3(0, u - v, (yb - ya) * s) * -1.0 if not last else Vector3.DOWN
				n = Vector3(0, -absf(u - v), -(yb - ya) * s).normalized() if not last else n
				var spans := [[ends[1], ends[0]]]
				if s < 0.0 and open and k < 3:
					spans = [[ends[1], db], [da, ends[0]]]
				if k == 1:
					var cut := []
					for e: Array in spans:
						var at_: float = e[1]
						for h: float in holes:
							if h < e[1] and h > e[0]:
								cut.append([h + 0.13, at_])
								at_ = h - 0.13
						cut.append([e[0], at_])
					spans = cut
				for e: Array in spans:
					quad(Vector3(e[0], ya, u * s), Vector3(e[1], ya, u * s), Vector3(e[1], yb, v * s), Vector3(e[0], yb, v * s), n, LINER, Vector2(e[0], ya), Vector2(e[1], ya), Vector2(e[1], yb), Vector2(e[0], yb))
		flat(ends[1], front_x, -zi.call(fl), zi.call(fl), fl, CARPET)
		# Behind the seats is a wall; before them one with the way to the cockpit.
		var w: float = zi.call(fl + 0.9)
		var lid: float = levels[-1]
		var gap := 0.40
		for s: float in [1.0, -1.0]:
			for k in levels.size() - 1:
				var u := minf(zi.call(levels[k]), zi.call(levels[k + 1]))
				for face: Array in [[ends[1], true, 0.0], [ends[0], false, gap], [ends[0] + 0.08, true, gap]]:
					if u > float(face[2]):
						side(face[0], levels[k], levels[k + 1], minf(float(face[2]) * s, u * s), maxf(float(face[2]) * s, u * s), LINER, face[1])
			quad(Vector3(ends[0], fl, gap * s), Vector3(ends[0] + 0.08, fl, gap * s), Vector3(ends[0] + 0.08, lid, gap * s), Vector3(ends[0], lid, gap * s), Vector3(0, 0, -s), LINER, Vector2.ZERO, Vector2(0.08, 0), Vector2(0.08, 2), Vector2(0, 2))
		# The cockpit narrows to the panel.
		var w2 := w * 0.80
		for s: float in [1.0, -1.0]:
			quad(Vector3(ends[0] + 0.08, fl, w * s), Vector3(front_x, fl, w2 * s), Vector3(front_x, fl + 1.0, w2 * s), Vector3(ends[0] + 0.08, fl + 1.0, w * s), Vector3(0, 0, -s), Color(0.34, 0.36, 0.38, K.PAINT / 255.0), Vector2.ZERO, Vector2(2, 0), Vector2(2, 1), Vector2(0, 1))
			var pillar := front_x - 0.75
			quad(Vector3(ends[0] + 0.08, fl + 1.0, w * s), Vector3(pillar, fl + 1.0, lerpf(w, w2, 0.7) * s), Vector3(pillar, lid, lerpf(w, w2, 0.7) * s * 0.9), Vector3(ends[0] + 0.08, lid, w * s * 0.9), Vector3(0, -0.1, -s).normalized(), Color(0.34, 0.36, 0.38, K.PAINT / 255.0), Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
			soft(front_x - 1.25, front_x - 0.80, fl + 0.36, fl + 0.48, 0.45 * s - 0.24, 0.45 * s + 0.24, 0.04, DARK)
			soft(front_x - 1.32, front_x - 1.18, fl + 0.44, fl + 1.12, 0.45 * s - 0.23, 0.45 * s + 0.23, 0.05, DARK)
			box(front_x - 1.12, front_x - 0.95, fl, fl + 0.36, 0.45 * s - 0.1, 0.45 * s + 0.1, IRON, SIDES)
			rod(Vector3(front_x - 0.42, fl + 0.05, 0.45 * s), Vector3(front_x - 0.52, fl + 0.72, 0.45 * s), 0.02, IRON, 5)
			rod(Vector3(front_x - 0.52, fl + 0.72, 0.45 * s - 0.14), Vector3(front_x - 0.52, fl + 0.72, 0.45 * s + 0.14), 0.02, IRON, 5)
			bump(front_x - 1.32, front_x - 0.8, fl, fl + 1.0, 0.45 * s - 0.24, 0.45 * s + 0.24)
		flat(ends[0], front_x - 0.75, -w * 0.9, w * 0.9, lid, Color(0.34, 0.36, 0.38, K.PAINT / 255.0), false)
		box(front_x - 0.30, front_x, fl, fl + 1.0, -w2, w2, Color(0.20, 0.21, 0.23, K.PAINT / 255.0), LEFT | TOP)
		turn(front_x - 0.302, 0, 0, -90.0, func():
			for q in 4:
				var z := -w2 * 0.78 + q * w2 * 0.52
				print_front(z - 0.17, z + 0.17, fl + 0.62, fl + 0.95, 0.004, print_of(K.AP_PANEL))
			front(-0.13, 0.13, fl + 0.30, fl + 0.58, 0.004, print_of(K.CONTROLS)))
		box(front_x - 0.95, front_x - 0.3, fl, fl + 0.52, -0.14, 0.14, Color(0.20, 0.21, 0.23, K.PAINT / 255.0), ALL)
		for z: float in [-0.05, 0.05]:
			rod(Vector3(front_x - 0.6, fl + 0.5, z), Vector3(front_x - 0.52, fl + 0.70, z), 0.018, SILVER, 5)
		hold("flight bag", 25, ends[0] + 0.10, ends[0] + 0.45, fl, fl + 0.45, w * 0.5, w * 0.5 + 0.4, "suitcase_old")
		soft(ends[0] + 0.10, ends[0] + 0.45, fl, fl + 0.40, w * 0.5, w * 0.5 + 0.4, 0.04, Color(0.12, 0.11, 0.10, K.LEATHER / 255.0))
		# The galley, across from the door.
		# (In a small one it is lower and not so deep, so that one gets past it.)
		var gh := 1.95
		while gh > 1.45 and float(zi.call(fl + gh)) < 0.98:
			gh -= 0.1
		var zg: float = zi.call(fl + gh)
		var zf := maxf(zg - 0.62, 0.36)
		box(db, da, fl, fl + gh, zf, zg, SILVER, BACK | LEFT | RIGHT | TOP)
		for q in 3:
			var xa := db + 0.03 + q * 0.335
			box(xa, xa + 0.315, fl + 0.06, fl + 0.98, zf - 0.025, zf, Color(0.60, 0.61, 0.63, K.BRUSHED / 255.0), BACK)
			box(xa + 0.08, xa + 0.235, fl + 0.86, fl + 0.90, zf - 0.045, zf - 0.025, IRON, BACK | TOP)
		box(db + 0.03, da - 0.03, fl + 1.06, fl + 1.40, zf - 0.02, zf, HOLE, BACK)
		bump(db, da, fl, fl + gh, zf - 0.02, zg)
		hold("galley cart", 140, db, da, fl, fl + 1.0, zf - 0.04, zg, "cooler")
		hold("galley cupboard", 80, db, da, fl + 1.0, fl + gh, zf - 0.04, zg, "utility_cabinet")
		# Seats and what is over them.
		var across: Array = o.seats
		var sw: float = o.seat
		var aisles := across.size() - 1
		var total := 0
		for n: int in across:
			total += n
		var aisle: float = (2.0 * float(zi.call(fl + 0.5)) - 0.06 - total * sw) / aisles
		var from := db - 0.75
		var till: float = ends[1] + 1.35
		var row := 0
		var rx := from
		while rx - 0.75 > till:
			var z: float = -zi.call(fl + 0.5) + 0.03
			for block: int in across:
				var z1 := z + block * sw
				box(rx - 0.62, rx - 0.14, fl + 0.30, fl + 0.45, z + 0.02, z1 - 0.02, seat, ALL & ~BOTTOM)
				box(rx - 0.55, rx - 0.45, fl, fl + 0.30, z + 0.12, z1 - 0.12, IRON, LEFT | RIGHT)
				for q in block:
					quad(Vector3(rx - 0.60, fl + 0.44, z + (q + 0.06) * sw), Vector3(rx - 0.60, fl + 0.44, z + (q + 0.94) * sw), Vector3(rx - 0.76, fl + 1.16, z + (q + 0.88) * sw), Vector3(rx - 0.76, fl + 1.16, z + (q + 0.12) * sw), Vector3(1, 0.2, 0).normalized(), seat, Vector2.ZERO, Vector2(0.4, 0), Vector2(0.4, 0.7), Vector2(0, 0.7))
					quad(Vector3(rx - 0.72, fl + 0.34, z + (q + 0.06) * sw), Vector3(rx - 0.72, fl + 0.34, z + (q + 0.94) * sw), Vector3(rx - 0.84, fl + 1.16, z + (q + 0.88) * sw), Vector3(rx - 0.84, fl + 1.16, z + (q + 0.12) * sw), Vector3.LEFT, _dim(seat, 0.75), Vector2.ZERO, Vector2(0.4, 0), Vector2(0.4, 0.7), Vector2(0, 0.7))
					quad(Vector3(rx - 0.76, fl + 1.16, z + (q + 0.12) * sw), Vector3(rx - 0.76, fl + 1.16, z + (q + 0.88) * sw), Vector3(rx - 0.84, fl + 1.16, z + (q + 0.88) * sw), Vector3(rx - 0.84, fl + 1.16, z + (q + 0.12) * sw), Vector3.UP, _dim(seat, 1.1), Vector2.ZERO, Vector2(0.4, 0), Vector2(0.4, 0.1), Vector2(0, 0.1))
				bump(rx - 0.80, rx - 0.14, fl, fl + 1.05, z + 0.09, z1 - 0.09)         # (so that one gets through easily)
				z = z1 + aisle
			row += 1
			rx -= 0.86
		var bins := maxi(1, roundi((from - rx) / 2.6))
		for s: float in [1.0, -1.0]:
			var out: float = zi.call(fl + 1.98)
			for q in bins:
				var xa := lerpf(from, rx, float(q) / bins)
				var xb := lerpf(from, rx, float(q + 1) / bins)
				var zz := [minf((out - 0.42) * s, out * s), maxf((out - 0.42) * s, out * s)]
				box(xb + 0.02, xa - 0.02, fl + 1.60, fl + 1.98, zz[0], zz[1], LINER, (BACK if s > 0.0 else FRONT) | BOTTOM | LEFT | RIGHT)
				box((xa + xb) * 0.5 - 0.1, (xa + xb) * 0.5 + 0.1, fl + 1.64, fl + 1.68, (out - 0.43) * s - 0.01, (out - 0.43) * s + 0.01, IRON, FRONT | BACK)
				hold("overhead bin", 90, xb, xa, fl + 1.55, fl + 2.0, zz[0], zz[1], "suitcase")
			bump(rx, from, fl + 1.60, fl + 2.0, minf(maxf(out - 0.40, 0.55) * s, maxf(out, 0.6) * s), maxf(maxf(out - 0.40, 0.55) * s, maxf(out, 0.6) * s))
		if aisles == 2:
			for q in bins:
				var xa := lerpf(from, rx, float(q) / bins)
				var xb := lerpf(from, rx, float(q + 1) / bins)
				box(xb + 0.02, xa - 0.02, fl + 1.66, fl + 2.02, -0.42, 0.42, LINER, FRONT | BACK | BOTTOM | LEFT | RIGHT)
				hold("overhead bin", 90, xb, xa, fl + 1.6, fl + 2.05, -0.42, 0.42, "suitcase")
		# The washroom at the back.
		var zb: float = zi.call(lid)
		for s: float in [1.0, -1.0]:
			if s < 0.0 or hw > 1.5:
				var za: float = zb - minf(0.95, hw * 0.55)
				box(ends[1], till - 0.05, fl, lid, minf(za * s, zb * s), maxf(za * s, zb * s), LINER, (BACK if s > 0.0 else FRONT) | RIGHT)
				bump(ends[1], till - 0.05, fl, lid, minf(za * s, zb * s), maxf(za * s, zb * s))
				hold("washroom cabinet" if s < 0.0 else "crew closet", 50, ends[1], till, fl, fl + 2.0, minf(za * s, zb * s) - 0.03, maxf(za * s, zb * s) + 0.03, "linen_cabinet" if s < 0.0 else "locker_1"))
	# What holds one: floor, walls, roof, and everything round the cabin.
	var wf: float = zi.call(fl) + 0.10
	var wall_ := hw + 0.02
	bump(x0, front_x, fl - 0.12, fl, -wf, wf)
	bump(x0 - 1.0, x1 + 1.0, cy - hh, fl - 0.12, -hw * 0.8, hw * 0.8)
	bump(x0, front_x, minf(top + 0.14, cy + hh), cy + hh + 0.05, -hw * 0.5, hw * 0.5)
	bump(x0, front_x, fl, top + 0.2, wall_ - 0.10, wall_ + 0.05)
	if open:
		bump(x0, db, fl, top + 0.2, -wall_ - 0.05, -wall_ + 0.10)
		bump(da, front_x, fl, top + 0.2, -wall_ - 0.05, -wall_ + 0.10)
	else:
		bump(x0, front_x, fl, top + 0.2, -wall_ - 0.05, -wall_ + 0.10)
	bump(front_x - 0.32, float(o.long) * 0.5 - 0.3, cy - hh * 0.8, cy + hh * 0.7, -hw * 0.6, hw * 0.6)
	bump(-float(o.long) * 0.5, x0 + 0.1, cy - hh * 0.5, cy + hh * 0.95, -hw * 0.6, hw * 0.6)
	for s: float in [1.0, -1.0]:
		bump(ends[0], ends[0] + 0.08, fl, top, minf(0.42 * s, hw * s), maxf(0.42 * s, hw * s))


## Stairs on wheels before the door on the left, whose middle is at x.
func _airstairs(x: float, fl: float, z: float) -> void:
	turn(x, 0, -z + 0.12, 180.0, func():
		box(-0.65, 0.65, fl - 0.16, fl - 0.02, -0.05, 1.25, SILVER)
		bump(-0.65, 0.65, fl - 0.3, fl - 0.01, -0.12, 1.25)
		stairs(-0.55, 0.55, fl - 0.02, 1.2, Color(0.62, 0.64, 0.66, K.TREAD / 255.0), 0.30)
		var run := 0.30 * ceili((fl - 0.02) / 0.20)
		for s: float in [1.0, -1.0]:
			rod(Vector3(0.62 * s, fl + 0.95, 0.05), Vector3(0.62 * s, fl + 0.95, 1.25), 0.025, Color(0.90, 0.72, 0.12, PAINTS), 5)
			rod(Vector3(0.62 * s, fl + 0.95, 1.25), Vector3(0.62 * s, 0.95, 1.25 + run), 0.025, Color(0.90, 0.72, 0.12, PAINTS), 5)
			for q in 4:
				var f := q / 3.0
				rod(Vector3(0.62 * s, (fl - 0.1) * (1.0 - f), 1.25 + run * f), Vector3(0.62 * s, (fl) * (1.0 - f) + 0.95, 1.25 + run * f), 0.02, SILVER, 5)
			rod(Vector3(0.62 * s, fl - 0.05, 0.05), Vector3(0.62 * s, fl + 0.95, 0.05), 0.02, SILVER, 5)
			bump(0.60 * s - 0.03, 0.60 * s + 0.03, 0.0, fl + 0.95, 0.0, 1.25)
			for zz: float in [0.25, 1.9]:
				wheel(0.45 * s, 0.7, zz, 0.20, 0.12, 0.0, 0.03))


func _p_crj() -> void:
	_airliner({"long": 26.8, "hw": 1.48, "hh": 1.56, "cy": 2.30, "floor": 1.62, "nose": 4.2, "tail": 7.2, "span": 21.2, "root": 5.0, "tip": 1.5, "sweep": 5.2, "wx": 2.6, "wy": 1.35, "eng": "tail", "er": 0.68, "el": 3.6, "ez": 2.25, "fin": 3.4, "tee": true,
		"seats": [2, 2], "seat": 0.47, "pitch": 0.86, "wheel": 0.36, "track": 1.6})


func _p_ejet() -> void:
	_airliner({"long": 31.7, "hw": 1.60, "hh": 1.76, "cy": 3.00, "floor": 2.35, "nose": 4.6, "tail": 8.2, "span": 26.0, "root": 5.8, "tip": 1.6, "sweep": 6.4, "wx": 4.2, "wy": 2.00, "eng": "wing", "er": 0.80, "el": 3.9, "ez": 4.4, "fin": 5.0,
		"seats": [2, 2], "seat": 0.50, "pitch": 0.86, "wheel": 0.42, "track": 2.6})


func _p_narrow() -> void:
	_airliner({"long": 38.0, "hw": 1.98, "hh": 2.05, "cy": 3.45, "floor": 2.80, "nose": 5.0, "tail": 10.0, "span": 34.5, "root": 7.4, "tip": 1.7, "sweep": 8.6, "wx": 5.6, "wy": 2.35, "eng": "wing", "er": 1.02, "el": 4.6, "ez": 5.6, "fin": 6.0,
		"seats": [3, 3], "seat": 0.46, "pitch": 0.86, "wheel": 0.52, "track": 3.0})


func _p_wide() -> void:
	_airliner({"long": 62.0, "hw": 2.88, "hh": 2.90, "cy": 5.10, "floor": 4.45, "nose": 7.5, "tail": 17.0, "span": 58.0, "root": 12.0, "tip": 2.6, "sweep": 15.5, "wx": 9.5, "wy": 3.45, "eng": "wing", "er": 1.52, "el": 6.6, "ez": 9.0, "fin": 8.6,
		"seats": [2, 3, 2], "seat": 0.52, "pitch": 1.10, "wheel": 0.62, "track": 4.9, "four": true})


## A freighter: no windows, a wide door that is shut.
func _p_cargo() -> void:
	var a: Array = FREIGHT[posmod(look, FREIGHT.size())]
	var c := Color(a[1], PAINTS)
	var t := Color(a[2], PAINTS)
	var u := Color(a[3], PAINTS)
	var st := [[27.4, 3.9, 0.03, 0.03], [26.8, 4.0, 0.8, 0.8], [25.2, 4.25, 1.6, 1.6], [23.6, 4.5, 2.1, 2.3], [21.6, 4.6, 2.45, 2.5], [6.0, 4.6, 2.45, 2.5], [-12.5, 4.6, 2.45, 2.5], [-20.0, 5.0, 1.7, 1.9], [-27.0, 5.9, 0.35, 0.5]]
	hull(st, [-90.0, -50.0, -14.0, 18.0, 46.0, 90.0], func(i: int, k: int, _s: float) -> Variant:
		if i == 2 and k == 3:
			return PANE
		if i >= 6 or i == 5 and k <= 1:
			return t
		return u if k == 1 and i >= 3 else c)
	pair(Vector3(8.0, 3.2, 0), 10.0, Vector3(-3.5, 5.0, 23.8), 2.2, 1.2, 0.25, Color(0.70, 0.71, 0.73, PAINTS), t)
	_wing_solid(Vector3(8.0, 3.2, 0), 10.0, Vector3(-3.5, 5.0, 23.8), 2.2, 1.1, 5)
	for s: float in [1.0, -1.0]:
		var z := 7.5 * s
		pipe([[8.0, 1.1], [7.4, 1.3], [4.6, 1.28], [3.0, 0.95]], 2.05, z, t, 10)
		pipe([[7.7, 0.0], [8.0, 1.1]], 2.05, z, HOLE, 10, true)
		pipe([[3.05, 0.95], [1.9, 0.3], [1.92, 0.0]], 2.05, z, SILVER, 8)
		box(1.0, 5.0, 3.1, 3.7, z - 0.14, z + 0.14, c)
		bump(2.0, 8.0, 0.75, 3.35, z - 1.3, z + 1.3)
		wheel(-0.5, 3.1, 3.9 * s, 0.58, 0.42, 0.5, 0.14)
		wheel(-2.0, 1.0, 3.9 * s, 0.58, 0.42, 0.5, 0.10)
	wheel(21.5, 2.6, 0, 0.45, 0.3, 0.3, 0.1)
	foil(Vector3(-15.5, 6.6, 0), 9.0, Vector3(-23.0, 14.2, 0), 3.4, 0.5, 0.25, Vector3.BACK, t, u)
	pair(Vector3(-19.5, 5.6, 0), 5.0, Vector3(-25.0, 6.3, 9.0), 1.9, 0.4, 0.15, Color(0.70, 0.71, 0.73, PAINTS), t)
	detail(true)
	turn(0, 0, 0, 180.0, func():
		for x: Array in [[-18.2, -14.6]]:
			for e: float in [x[0], x[1]]:
				box(e - 0.03, e + 0.03, 4.0, 6.3, 2.30, 2.47, COWL)
			box(x[0], x[1], 3.97, 4.03, 2.36, 2.48, COWL))
	for s: float in [1.0, -1.0]:
		inside(Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI) * Basis(Vector3.RIGHT, -0.62), Vector3(10.0, 6.35, 1.86 * s)), func(): letters(Vector3.ZERO, a[0], 1.15, 7.0, t))
	detail(false)
	bump(-12.5, 25.5, 2.2, 7.0, -2.3, 2.3)
	bump(-26.0, -12.5, 3.6, 6.8, -1.5, 1.5)
	hold("cargo hold", 2000, -8.0, 4.0, 2.0, 4.4, -2.5, 2.5, "box_stack_3")


# ------------------------------------------------------------------ old warplanes, for museums and their friends

const OLIVES := [Color(0.62, 0.64, 0.66), Color(0.30, 0.33, 0.20), Color(0.20, 0.28, 0.42)]


func _p_warbird() -> void:
	body = Color(OLIVES[posmod(look, 3)], PAINTS if look % 3 else K.BRUSHED / 255.0)
	stripe = Color([Color(0.80, 0.62, 0.10), Color(0.78, 0.76, 0.70), Color(0.86, 0.86, 0.84)][posmod(look, 3)], PAINTS)
	inside(Transform3D(Basis(Vector3.BACK, 0.20), Vector3(1.3, 0.0, 0.0)), func():
		inside(Transform3D(Basis.IDENTITY, Vector3(-1.3, 0.45, 0.0)), func():
			_light([[4.55, 1.45, 0.30, 0.32], [3.9, 1.45, 0.46, 0.50], [1.6, 1.48, 0.50, 0.62], [0.95, 1.60, 0.48, 0.78], [-0.55, 1.62, 0.46, 0.80], [-1.6, 1.50, 0.38, 0.58], [-4.4, 1.50, 0.10, 0.22], [-4.8, 1.50, 0.04, 0.20]], [], 2, 9)
			hull([[1.0, 2.05, 0.10, 0.10], [0.6, 2.12, 0.30, 0.34], [-0.4, 2.12, 0.32, 0.36], [-1.6, 1.95, 0.10, 0.10]], SIDE, func(_i, k, _s): return PANE if k >= 1 else null)
			prop(4.65, 1.45, 0.0, 1.65, 4, 0.5, stripe)
			pair(Vector3(1.9, 1.02, 0.0), 2.5, Vector3(1.3, 1.45, 5.6), 1.25, 0.32, 0.14, body, stripe)
			_wing_solid(Vector3(1.9, 1.02, 0.0), 2.5, Vector3(1.3, 1.45, 5.6), 1.25, 0.25)
			_tail(-4.85, 1.62, 2.0, 1.15, 1.5, body)
			soft(-1.2, 0.6, 0.62, 1.0, -0.26, 0.26, 0.1, body)
			bump(-1.6, 4.5, 0.9, 2.3, -0.46, 0.46)
			bump(-4.8, -1.6, 1.2, 1.8, -0.2, 0.2)
			detail(true)
			for s: float in [1.0, -1.0]:
				turn(-2.2, 1.52, 0.36 * s, 0.0 if s > 0 else 180.0, func(): _roundel(0.34))
			detail(false)
			hold("cockpit", 40, -0.8, 1.0, 1.4, 2.4, -0.48, 0.48, "suitcase_old")))
	for s: float in [1.0, -1.0]:
		wheel(1.75, 1.35, 1.75 * s, 0.34, 0.20, 0.0, 0.06, SILVER)
	wheel(-4.1, 0.6, 0.0, 0.14, 0.10, 0.0, 0.03)


## A white star on a blue disc.
func _roundel(r: float) -> void:
	var ring := range(12).map(func(q: int) -> Vector3: return Vector3(cos(TAU * q / 12.0) * r, sin(TAU * q / 12.0) * r, 0.012))
	fan(ring, Vector3.BACK, Color(0.10, 0.16, 0.34, PAINTS), ring.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))
	for q in 5:
		var a := PI * 0.5 + TAU * q / 5.0
		var p := [Vector3(cos(a) * r * 0.94, sin(a) * r * 0.94, 0.02), Vector3(cos(a + 0.63) * r * 0.36, sin(a + 0.63) * r * 0.36, 0.02), Vector3(0, 0, 0.02), Vector3(cos(a - 0.63) * r * 0.36, sin(a - 0.63) * r * 0.36, 0.02)]
		fan(p, Vector3.BACK, Color(0.90, 0.90, 0.88, PAINTS), p.map(func(e: Vector3) -> Vector2: return Vector2(e.x, e.y)))


func _p_bomber() -> void:
	body = Color(OLIVES[posmod(look, 2)], PAINTS if look % 2 else K.BRUSHED / 255.0)
	stripe = Color(0.78, 0.60, 0.12, PAINTS)
	inside(Transform3D(Basis(Vector3.BACK, 0.075), Vector3(3.0, 0.0, 0.0)), func():
		inside(Transform3D(Basis.IDENTITY, Vector3(-3.0, 0.0, 0.0)), func():
			hull([[11.3, 2.75, 0.2, 0.2], [10.7, 2.75, 0.75, 0.75], [9.4, 2.85, 1.05, 1.10], [7.6, 3.05, 1.12, 1.35], [6.4, 3.15, 1.15, 1.45], [-1.5, 3.05, 1.12, 1.30], [-9.5, 3.15, 0.45, 0.60], [-11.3, 3.2, 0.2, 0.3]], SIDE, func(i, k, _s): return PANE if i <= 1 or i == 3 and k == 3 else body)
			pair(Vector3(5.6, 2.35, 0.0), 5.4, Vector3(2.4, 3.15, 15.8), 1.9, 0.9, 0.2, body, stripe)
			_wing_solid(Vector3(5.6, 2.35, 0.0), 5.4, Vector3(2.4, 3.15, 15.8), 1.9, 0.7, 4)
			for s: float in [1.0, -1.0]:
				for z: float in [3.3, 7.0]:
					var x := 6.4 - z * 0.2
					var y := 2.45 + z * 0.05
					pipe([[x, 0.55], [x - 0.25, 0.68], [x - 1.2, 0.68], [x - 3.2, 0.3]], y, z * s, body, 8)
					pipe([[x, 0.0], [x, 0.55]], y, z * s, HOLE, 8)
					prop(x + 0.12, y, z * s, 1.7, 3, z + s, IRON)
					bump(x - 2.5, x, y - 0.6, y + 0.6, z * s - 0.6, z * s + 0.6)
			foil(Vector3(-5.0, 3.5, 0), 6.0, Vector3(-9.6, 6.6, 0), 2.0, 0.35, 0.15, Vector3.BACK, body, stripe)
			pair(Vector3(-7.6, 3.3, 0), 2.7, Vector3(-8.6, 3.4, 6.5), 1.4, 0.3, 0.12, body, stripe)
			detail(true)
			for s: float in [1.0, -1.0]:
				turn(-4.4, 3.1, 0.92 * s, 0.0 if s > 0 else 180.0, func(): _roundel(0.62))
			detail(false)
			bump(-2.0, 11.0, 1.7, 4.4, -1.05, 1.05)
			bump(-11.0, -2.0, 2.4, 3.8, -0.6, 0.6)
			hold("bomb bay", 400, -1.0, 4.5, 1.6, 3.0, -1.2, 1.2, "crate_wood")
			hold("cockpit", 80, 5.0, 9.0, 1.7, 4.0, -1.2, 1.2, "suitcase_old")))
	for s: float in [1.0, -1.0]:
		wheel(4.4, 2.3, 3.3 * s, 0.70, 0.42, 0.0, 0.12, SILVER)
	wheel(-9.8, 1.9, 0.0, 0.28, 0.18, 0.0, 0.06)
