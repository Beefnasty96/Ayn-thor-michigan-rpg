class_name FishModel
extends RefCounted
## How the fish of FishList look: a body of rings, fins, eyes and the marks of its kind, as large as the fish is. Swims along +x, its back is up,
## the middle of its body at (0, 0, 0). Low poly: about 150 to 400 triangles.

const K = preload("res://scripts/skins.gd")
const SCALES := K.ENAMEL
const INCH := 0.0254
const TAIL := 0.17                   ## of the length is the tail fin
const AT := [0.0, 0.05, 0.13, 0.25, 0.40, 0.55, 0.70, 0.84, 1.0]      ## where the numbers of PROFILE are, from the nose to where the tail begins

## [how high, how wide (of the length), the outline of it at AT, how much of that is above the middle, how deep the tail is cut, fins on the back
##  [from, to, height at its front, at its end], ..., fin under the tail [the same]]
const SHAPES := {
	"bass": [0.27, 0.13, [0.14, 0.46, 0.76, 0.97, 1.0, 0.90, 0.64, 0.40, 0.36], 0.52, 0.25, [[0.34, 0.58, 0.07, 0.03], [0.60, 0.80, 0.09, 0.06]], [0.66, 0.82, 0.08, 0.04]],
	"sunfish": [0.42, 0.13, [0.10, 0.42, 0.74, 0.97, 1.0, 0.92, 0.64, 0.33, 0.27], 0.54, 0.18, [[0.30, 0.60, 0.07, 0.07], [0.60, 0.84, 0.11, 0.07]], [0.60, 0.84, 0.09, 0.07]],
	"crappie": [0.36, 0.10, [0.10, 0.36, 0.62, 0.90, 1.0, 0.93, 0.66, 0.34, 0.28], 0.52, 0.20, [[0.42, 0.84, 0.08, 0.10]], [0.50, 0.84, 0.10, 0.09]],
	"perch": [0.22, 0.12, [0.16, 0.44, 0.70, 0.96, 1.0, 0.90, 0.68, 0.44, 0.34], 0.54, 0.30, [[0.28, 0.54, 0.09, 0.03], [0.60, 0.82, 0.08, 0.04]], [0.64, 0.80, 0.07, 0.04]],
	"darter": [0.16, 0.12, [0.26, 0.62, 0.88, 1.0, 0.96, 0.82, 0.64, 0.50, 0.42], 0.54, 0.08, [[0.28, 0.52, 0.06, 0.04], [0.56, 0.80, 0.07, 0.05]], [0.60, 0.78, 0.06, 0.04]],
	"drum": [0.27, 0.12, [0.16, 0.50, 0.82, 1.0, 0.98, 0.80, 0.56, 0.36, 0.26], 0.62, -0.10, [[0.32, 0.50, 0.11, 0.03], [0.50, 0.88, 0.07, 0.05]], [0.68, 0.78, 0.08, 0.04]],
	"pike": [0.145, 0.095, [0.22, 0.34, 0.62, 0.88, 0.98, 1.0, 0.92, 0.56, 0.42], 0.52, 0.34, [[0.76, 0.93, 0.08, 0.06]], [0.78, 0.93, 0.07, 0.05]],
	"gar": [0.085, 0.075, [0.16, 0.18, 0.22, 0.78, 1.0, 1.0, 0.98, 0.76, 0.62], 0.50, -0.10, [[0.82, 0.93, 0.06, 0.04]], [0.79, 0.90, 0.06, 0.04]],
	"shortgar": [0.105, 0.09, [0.20, 0.28, 0.50, 0.90, 1.0, 1.0, 0.96, 0.74, 0.60], 0.50, -0.10, [[0.82, 0.93, 0.06, 0.04]], [0.79, 0.90, 0.06, 0.04]],
	"trout": [0.215, 0.115, [0.20, 0.48, 0.74, 0.97, 1.0, 0.90, 0.68, 0.46, 0.38], 0.50, 0.12, [[0.42, 0.58, 0.09, 0.05], [0.83, 0.87, 0.045, 0.03]], [0.72, 0.83, 0.08, 0.04]],
	"salmon": [0.225, 0.12, [0.16, 0.44, 0.70, 0.96, 1.0, 0.90, 0.66, 0.42, 0.35], 0.50, 0.26, [[0.42, 0.58, 0.08, 0.04], [0.83, 0.87, 0.045, 0.03]], [0.68, 0.84, 0.08, 0.03]],
	"whitefish": [0.215, 0.10, [0.12, 0.38, 0.68, 0.97, 1.0, 0.88, 0.62, 0.38, 0.32], 0.52, 0.40, [[0.42, 0.56, 0.10, 0.03], [0.83, 0.87, 0.045, 0.03]], [0.72, 0.84, 0.07, 0.03]],
	"grayling": [0.20, 0.10, [0.14, 0.44, 0.70, 0.97, 1.0, 0.86, 0.62, 0.40, 0.32], 0.52, 0.36, [[0.26, 0.60, 0.12, 0.17], [0.83, 0.87, 0.045, 0.03]], [0.72, 0.84, 0.07, 0.03]],
	"slim": [0.145, 0.08, [0.18, 0.44, 0.72, 0.96, 1.0, 0.94, 0.74, 0.50, 0.40], 0.50, 0.40, [[0.52, 0.64, 0.08, 0.03]], [0.62, 0.84, 0.07, 0.03]],
	"catfish": [0.185, 0.17, [0.30, 0.62, 0.86, 1.0, 0.92, 0.80, 0.64, 0.46, 0.36], 0.52, 0.22, [[0.30, 0.40, 0.11, 0.03], [0.82, 0.88, 0.04, 0.03]], [0.62, 0.88, 0.07, 0.06]],
	"carp": [0.30, 0.16, [0.16, 0.46, 0.78, 1.0, 0.97, 0.82, 0.58, 0.40, 0.34], 0.58, 0.36, [[0.34, 0.78, 0.11, 0.05]], [0.74, 0.86, 0.08, 0.03]],
	"sucker": [0.205, 0.13, [0.26, 0.56, 0.80, 0.98, 1.0, 0.88, 0.66, 0.46, 0.38], 0.54, 0.34, [[0.42, 0.58, 0.10, 0.05]], [0.76, 0.86, 0.10, 0.03]],
	"minnow": [0.20, 0.11, [0.18, 0.50, 0.76, 0.97, 1.0, 0.88, 0.66, 0.46, 0.36], 0.50, 0.36, [[0.46, 0.60, 0.10, 0.04]], [0.66, 0.78, 0.08, 0.03]],
	"shiner": [0.27, 0.09, [0.12, 0.40, 0.64, 0.92, 1.0, 0.88, 0.58, 0.34, 0.28], 0.44, 0.40, [[0.48, 0.60, 0.10, 0.03]], [0.60, 0.82, 0.10, 0.03]],
	"stout": [0.23, 0.15, [0.30, 0.64, 0.86, 1.0, 1.0, 0.92, 0.72, 0.54, 0.46], 0.50, -0.12, [[0.54, 0.74, 0.08, 0.06]], [0.64, 0.80, 0.07, 0.05]],
	"topminnow": [0.18, 0.13, [0.24, 0.52, 0.76, 0.96, 1.0, 0.92, 0.74, 0.56, 0.48], 0.40, -0.12, [[0.64, 0.80, 0.08, 0.05]], [0.62, 0.80, 0.08, 0.05]],
	"sturgeon": [0.125, 0.12, [0.10, 0.34, 0.66, 0.98, 1.0, 0.88, 0.66, 0.42, 0.30], 0.56, 0.45, [[0.78, 0.92, 0.07, 0.03]], [0.80, 0.90, 0.06, 0.03]],
	"paddle": [0.16, 0.14, [0.10, 0.12, 0.12, 0.60, 1.0, 0.95, 0.72, 0.44, 0.32], 0.52, 0.42, [[0.66, 0.80, 0.09, 0.03]], [0.70, 0.84, 0.08, 0.03]],
	"bowfin": [0.165, 0.13, [0.34, 0.66, 0.88, 1.0, 1.0, 0.94, 0.80, 0.64, 0.52], 0.52, -0.25, [[0.32, 0.92, 0.06, 0.06]], [0.70, 0.80, 0.06, 0.04]],
	"eel": [0.062, 0.055, [0.40, 0.72, 0.95, 1.0, 1.0, 0.95, 0.84, 0.62, 0.36], 0.50, 0.0, [[0.32, 1.0, 0.018, 0.030]], [0.42, 1.0, 0.018, 0.030]],
	"lamprey": [0.060, 0.054, [0.86, 1.0, 1.0, 1.0, 1.0, 0.95, 0.80, 0.58, 0.34], 0.50, 0.0, [[0.54, 0.70, 0.022, 0.012], [0.73, 1.0, 0.030, 0.018]], [0.80, 1.0, 0.012, 0.018]],
	"loach": [0.105, 0.085, [0.40, 0.74, 0.92, 1.0, 1.0, 0.95, 0.86, 0.72, 0.60], 0.52, -0.15, [[0.56, 0.68, 0.06, 0.04]], [0.76, 0.85, 0.05, 0.04]],
	"burbot": [0.135, 0.125, [0.34, 0.70, 0.94, 1.0, 0.98, 0.86, 0.66, 0.44, 0.28], 0.52, -0.15, [[0.36, 0.45, 0.05, 0.03], [0.47, 0.98, 0.05, 0.05]], [0.50, 0.98, 0.045, 0.045]],
	"herring": [0.265, 0.085, [0.14, 0.44, 0.70, 0.95, 1.0, 0.86, 0.58, 0.34, 0.27], 0.42, 0.50, [[0.44, 0.58, 0.09, 0.03]], [0.68, 0.88, 0.05, 0.03]],
	"stickleback": [0.21, 0.09, [0.16, 0.46, 0.74, 0.98, 1.0, 0.78, 0.46, 0.22, 0.14], 0.50, 0.06, [[0.62, 0.84, 0.09, 0.03]], [0.64, 0.84, 0.08, 0.03]],
	"sculpin": [0.19, 0.22, [0.44, 0.84, 1.0, 0.92, 0.76, 0.60, 0.46, 0.34, 0.28], 0.52, -0.12, [[0.30, 0.48, 0.07, 0.05], [0.50, 0.88, 0.09, 0.06]], [0.56, 0.86, 0.08, 0.05]],
	"goby": [0.20, 0.16, [0.42, 0.80, 0.98, 1.0, 0.90, 0.78, 0.62, 0.46, 0.38], 0.52, -0.12, [[0.30, 0.46, 0.09, 0.06], [0.48, 0.88, 0.09, 0.07]], [0.54, 0.86, 0.07, 0.05]],
	"serpent": [0.095, 0.085, [0.30, 0.55, 0.50, 0.62, 0.95, 1.0, 0.80, 0.50, 0.22], 0.52, 0.30, [], []],
	"mitten": [0.86, 0.12, [], 0.5, 0.3, [], []],
}
const LIKE := {"furry": "trout", "undead": "perch", "threeeyes": "carp"}
## The Lower Peninsula, its fingers forward: to the nose, and up the coast of Lake Michigan.
const MITTEN: Array[Vector2] = [Vector2(-0.34, 0.22), Vector2(-0.34, -0.20), Vector2(-0.20, -0.25), Vector2(-0.06, -0.38), Vector2(0.06, -0.40), Vector2(0.09, -0.33), Vector2(-0.02, -0.20), Vector2(0.04, -0.15), Vector2(0.16, -0.21),
	Vector2(0.30, -0.18), Vector2(0.43, -0.05), Vector2(0.50, 0.06), Vector2(0.42, 0.14), Vector2(0.33, 0.21), Vector2(0.28, 0.17), Vector2(0.26, 0.24), Vector2(0.14, 0.28), Vector2(0.0, 0.30), Vector2(-0.12, 0.25)]

var kit: FurnitureKit
var long := 1.0                      ## meters
var s: Array
var back: Color
var side: Color
var belly: Color
var fins: Color
var mark: Color
var marks := ""
var bend := 0.0                      ## how much the body winds, of the length
var rng := RandomNumberGenerator.new()


static func draw(kit_: FurnitureKit, sp: String, inches: float) -> void:
	var f := FishModel.new()
	f.kit = kit_
	f.long = inches * INCH
	f.rng.seed = hash(sp)
	f._all(sp)


## A piece of meat. The skin is on its lower side.
static func fillet(m: FurnitureKit, sp: String, lb: float) -> void:
	var red := Fish.shape(sp) in ["trout", "salmon", "furry"]
	var c := Color(0.93, 0.50, 0.34) if red else Color(0.90, 0.82, 0.76)
	if Fish.legend(sp):
		c = c.lerp(_hex(String(Fish.row(sp)[10]).split(" ")[1]), 0.45)
	c.a = K.ENAMEL / 255.0
	var l := 0.21 * pow(maxf(lb, 0.02) / 0.5, 0.36)
	var h := l * 0.10
	m.soft(-l * 0.5, l * 0.34, 0.002, h, -l * 0.19, l * 0.19, h * 0.45, c)
	m.soft(l * 0.26, l * 0.5, 0.002, h * 0.7, -l * 0.13, l * 0.13, h * 0.3, c)
	for k in 5:
		var x := l * (-0.38 + 0.15 * k)
		m.flat(x, x + l * 0.012, -l * 0.15, l * 0.15, h + 0.0005, Color(c.lightened(0.35), c.a))


static func _hex(t: String) -> Color:
	return Color(Color.html(t), SCALES / 255.0)


func _all(sp: String) -> void:
	var r := Fish.row(sp)
	var kind: String = r[9]
	s = SHAPES[LIKE.get(kind, kind)]
	var c := String(r[10]).split(" ")
	back = _hex(c[0])
	side = _hex(c[1])
	belly = _hex(c[2])
	fins = _hex(c[3])
	if r[11] != "":
		var w := String(r[11]).split(" ")
		marks = w[0]
		mark = _hex(w[1])
	if kind == "mitten":
		_mitten()
		return
	bend = {"eel": 0.05, "lamprey": 0.05, "serpent": 0.07, "loach": 0.02}.get(kind, 0.0)
	_body()
	_tail(kind)
	for f: Array in s[5]:
		_fin(f, 1.0)
	if not (s[6] as Array).is_empty():
		_fin(s[6], -1.0)
	if not kind in ["eel", "lamprey", "serpent"]:
		_pair(0.25, -0.35, 0.11 if kind != "sculpin" and kind != "goby" else 0.17)
		_pair(0.52 if kind in ["trout", "salmon", "whitefish", "herring", "minnow", "carp", "sucker", "pike", "gar", "shortgar", "slim", "sturgeon", "furry", "threeeyes", "shiner"] else 0.33, -0.80, 0.08)
	elif kind != "lamprey":
		_pair(0.20, -0.2, 0.05)
	_marks()
	_eyes(kind)
	match kind:
		"catfish", "loach": _whiskers(0.12)
		"burbot": _whisker(Vector3(_x(0.04), -float(s[0]) * 0.30 * long, 0), Vector3(-0.02, -0.05, 0) * long)
		"carp", "threeeyes": _whiskers(0.03)
		"sturgeon": _whiskers(0.035)
		"furry": _fur()
		"stickleback":
			for k in 4:
				var t := 0.26 + k * 0.08
				_spike(Vector3(_x(t), _top(t), 0), Vector3(-0.02, 0.06, 0) * long, 0.012 * long, fins)
		"undead":
			_ribs()
		"serpent":
			for k in 12:
				var t := 0.10 + k * 0.075
				_spike(Vector3(_x(t), _top(t), _wind(t)), Vector3(-0.025, 0.045 * (1.0 - absf(t - 0.5)), 0) * long, 0.03 * long, fins)


# ------------------------------------------------------------------ measures

func _x(t: float) -> float:
	return long * (0.5 - t * (1.0 - TAIL))


func _high(t: float) -> float:
	var g: Array = s[2]
	for q in AT.size() - 1:
		if t <= AT[q + 1]:
			return lerpf(g[q], g[q + 1], (t - AT[q]) / (AT[q + 1] - AT[q])) * float(s[0]) * long
	return float(g[-1]) * float(s[0]) * long


func _top(t: float) -> float:
	return _high(t) * float(s[3]) + _hump(t)


func _low(t: float) -> float:
	return -_high(t) * (1.0 - float(s[3])) + _hump(t)


func _wide(t: float) -> float:
	# The tail is thinner than it is low.
	return _high(t) / float(s[0]) * float(s[1]) * 0.5 * lerpf(1.0, 0.45, smoothstep(0.5, 1.0, t))


func _wind(t: float) -> float:
	return sin(t * 8.0) * bend * long * smoothstep(0.0, 0.3, t)


func _hump(_t: float) -> float:
	return 0.0


# ------------------------------------------------------------------ faces

func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	if (c - a).cross(b - a).dot(n) < 0.0:
		var x := b
		b = c
		c = x
	var i := kit._b.v.size()
	for p: Vector3 in [a, b, c]:
		kit._vert(p, n, col, Vector2(p.x, p.y))
	kit._b.idx.append_array([i, i + 1, i + 2])


## Both sides of something thin.
func _sheet(points: Array, col: Color) -> void:
	for q in range(1, points.size() - 1):
		var n := ((points[q + 1] - points[0]) as Vector3).cross(points[q] - points[0])
		if n.length_squared() < 1e-16:
			continue
		n = n.normalized()
		_tri(points[0], points[q], points[q + 1], n, col)
		_tri(points[0], points[q], points[q + 1], -n, col)


func _body() -> void:
	var n := 14 if marks in ["bars", "saddles"] else 9
	if long < 0.13:
		n = 8 if n > 9 else 6
	const SIDES := 8
	for q in n:
		var a := float(q) / n
		var b := float(q + 1) / n
		var dark := q % 2 == 1 and q > 1
		for k in SIDES:
			var pts := []
			for e: Array in [[a, k], [b, k], [b, k + 1], [a, k + 1]]:
				var an := TAU * float(e[1]) / SIDES
				var up := sin(an)
				pts.append(Vector3(_x(e[0]), (_top(e[0]) - _hump(e[0]) if up > 0.0 else -(_low(e[0]) - _hump(e[0]))) * up + _hump(e[0]), _wide(e[0]) * cos(an) + _wind(e[0])))
			var mid := sin(TAU * (k + 0.5) / SIDES)
			var c := back if mid > 0.6 else side if mid > 0.0 else side.lerp(belly, 0.5) if mid > -0.6 else belly
			if a < 0.12 and mid > 0.0:
				c = c.darkened(0.12)         # the head
			if dark and (marks == "bars" and mid > -0.5 or marks == "saddles" and mid > 0.6):
				c = c.lerp(mark, 0.7 if mid > 0.0 else 0.35)
			var nrm: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[3])
			if nrm.length_squared() < 1e-16:
				continue
			nrm = nrm.normalized()
			if nrm.dot((pts[0] + pts[2]) * 0.5 - Vector3((pts[0].x + pts[2].x) * 0.5, _hump(a), _wind(a))) < 0.0:
				nrm = -nrm
			_tri(pts[0], pts[1], pts[2], nrm, c)
			_tri(pts[0], pts[2], pts[3], nrm, c)
	# The nose.
	var nose := []
	for k in SIDES:
		var an := TAU * float(k) / SIDES
		nose.append(Vector3(_x(0.0), (_top(0.0) if sin(an) > 0.0 else -_low(0.0)) * sin(an), _wide(0.0) * cos(an)))
	for k in range(1, SIDES - 1):
		_tri(nose[0], nose[k], nose[k + 1], Vector3.RIGHT, Color(0.16, 0.10, 0.09, SCALES / 255.0) if s == SHAPES.lamprey else back.lerp(side, 0.5))


func _tail(kind: String) -> void:
	var x0 := _x(1.0) + long * 0.02
	var z := _wind(1.0)
	var h := maxf(_high(1.0) * 1.0, 0.02 * long)
	var tall := clampf(float(s[0]) * 0.62, 0.07, 0.17) * long
	var end := -0.5 * long
	var cut: float = s[4]
	if kind in ["eel", "lamprey"]:
		_sheet([Vector3(x0, h * 0.5, z), Vector3(lerpf(x0, end, 0.7), h * 0.45, z), Vector3(end, 0, z), Vector3(lerpf(x0, end, 0.7), -h * 0.45, z), Vector3(x0, -h * 0.5, z)], fins)
		return
	var up := tall * (1.35 if kind in ["sturgeon", "paddle"] else 1.0)
	var down := tall * (0.70 if kind in ["sturgeon", "paddle"] else 1.0)
	var mid := Vector3(lerpf(end, x0, maxf(cut, 0.0)), 0, z)
	var tip := lerpf(end, x0, maxf(-cut, 0.0))
	_sheet([Vector3(x0, h * 0.42, z), Vector3(tip, up, z), Vector3(lerpf(tip, mid.x, 0.5), up * 0.55, z), mid, Vector3(x0, 0, z)], fins)
	_sheet([Vector3(x0, -h * 0.42, z), Vector3(tip, -down, z), Vector3(lerpf(tip, mid.x, 0.5), -down * 0.55, z), mid, Vector3(x0, 0, z)], fins)


## A fin on the back (way 1) or under the belly (-1).
func _fin(f: Array, way: float) -> void:
	var pts := []
	var parts := 5 if float(f[1]) - float(f[0]) > 0.3 else 2
	for q in parts + 1:
		var t := lerpf(f[0], f[1], float(q) / parts)
		pts.append(Vector3(_x(t), (_top(t) if way > 0.0 else _low(t)) - way * 0.01 * long, _wind(t)))
	for q in parts:
		var h0 := lerpf(f[2], f[3], float(q) / parts) * long * way * (0.75 if q == 0 else 1.0)
		var h1 := lerpf(f[2], f[3], float(q + 1) / parts) * long * way
		var lean := Vector3(-0.35 * absf(h0), h0, 0)
		_sheet([pts[q], pts[q] + lean, pts[q + 1] + Vector3(-0.35 * absf(h1), h1, 0), pts[q + 1]], fins if q % 2 == 0 else Color(fins.darkened(0.08), fins.a))
	if marks == "finspot" and way > 0.0 and f[0] < 0.4:
		var p := Vector3(_x(f[1]), _top(f[1]) + 0.03 * long, 0)
		for z: float in [-0.001, 0.001]:
			_spot(p + Vector3(0.02 * long, 0, z), 0.016 * long, mark, signf(z))


## Two fins at the sides. high: from the belly (-1) to the middle (0).
func _pair(t: float, high: float, size: float) -> void:
	for z: float in [-1.0, 1.0]:
		var at := Vector3(_x(t), _low(t) * -high, z * _wide(t) * sqrt(maxf(1.0 - high * high, 0.05)) * 0.95 + _wind(t))
		var l := size * long
		_sheet([at, at + Vector3(-0.55 * l, 0.05 * l, z * 0.35 * l), at + Vector3(-1.0 * l, -0.40 * l, z * 0.45 * l), at + Vector3(-0.35 * l, -0.40 * l, z * 0.12 * l)], fins)


func _spike(at: Vector3, to: Vector3, wide: float, c: Color) -> void:
	_sheet([at + Vector3(wide * 0.5, 0, 0), at + to, at - Vector3(wide * 0.5, 0, 0)], c)


## A flat spot of six corners, seen from the side.
func _spot(at: Vector3, r: float, c: Color, z: float, stretch := 1.0) -> void:
	var pts := []
	for k in 6:
		var an := TAU * k / 6.0 + 0.3
		pts.append(at + Vector3(cos(an) * r * stretch, sin(an) * r, 0))
	for q in range(1, 5):
		_tri(pts[0], pts[q], pts[q + 1], Vector3(0, 0, z), c)


## The skin of its side, high: -1 at the belly, 1 at the back.
func _skin(t: float, high: float, z: float, off := 0.0015) -> Vector3:
	var y := (_top(t) if high > 0.0 else -_low(t)) * high
	return Vector3(_x(t), y, z * (_wide(t) * (1.0 - 0.414 * absf(high) if absf(high) < 0.707 else maxf(0.707 - 2.414 * (absf(high) - 0.707), 0.0)) + off * long + 0.0004) + _wind(t))


func _stripe(high: float, thick: float, from: float, to: float, c: Color) -> void:
	for z: float in [-1.0, 1.0]:
		for q in 7:
			var a := lerpf(from, to, q / 7.0)
			var b := lerpf(from, to, (q + 1) / 7.0)
			var p := [_skin(a, high - thick, z, 0.004), _skin(b, high - thick, z, 0.004), _skin(b, high + thick, z, 0.004), _skin(a, high + thick, z, 0.004)]
			_tri(p[0], p[1], p[2], Vector3(0, 0, z), c)
			_tri(p[0], p[2], p[3], Vector3(0, 0, z), c)


func _dots(count: int, r: float, low: float, high: float, stretch := 1.0) -> void:
	for z: float in [-1.0, 1.0]:
		for k in count:
			var t := lerpf(0.17, 0.96, (k + rng.randf()) / count)
			_spot(_skin(t, rng.randf_range(low, high), z, 0.006), r * long * rng.randf_range(0.7, 1.2) * (0.6 + 0.4 * _high(t) / (float(s[0]) * long)), mark, z, stretch)


func _marks() -> void:
	match marks:
		"band": _stripe(0.02, 0.16, 0.05, 1.0, mark)
		"stripe": _stripe(0.02, 0.20, 0.16, 1.0, Color(side.lerp(mark, 0.75), side.a))
		"lines":
			for h: float in [-0.25, 0.05, 0.35]:
				_stripe(h, 0.045, 0.2, 1.0, mark)
		"rows":
			for z: float in [-1.0, 1.0]:
				for h: float in [-0.3, 0.0, 0.3]:
					for k in 9:
						_spot(_skin(0.24 + k * 0.075, h, z, 0.006), 0.009 * long, mark, z)
		"spots": _dots(20 if long > 0.12 else 9, 0.011, -0.25, 0.75, 1.5 if s == SHAPES.pike else 1.0)
		"mottle": _dots(15 if long > 0.12 else 7, 0.022 * minf(float(s[0]) / 0.18, 1.6), -0.2, 0.7, 1.6)
		"tailspot":
			for z: float in [-1.0, 1.0]:
				_spot(_skin(0.98, 0.0, z, 0.006), 0.026 * long, mark, z)
		"coral":
			for z: float in [-1.0, 1.0]:
				for k in 26:
					var t := 0.2 + (k / 5) * 0.14 + 0.05 * (k % 2)
					if t > 0.95:
						continue
					var at := _skin(t, -0.55 + 0.30 * (k % 5), z, 0.006)
					var r := 0.027 * long * (0.5 + 0.5 * _high(t) / (float(s[0]) * long))
					_spot(at, r, mark, z)
					_spot(at + Vector3(0, 0, z * 0.002 * long), r * 0.72, back, z)
					_spot(at + Vector3(0, 0, z * 0.004 * long), r * 0.24, mark, z)
		"wounds":
			_dots(6, 0.026, -0.4, 0.6, 1.3)
		"scutes":
			for k in 9:
				var t := 0.22 + k * 0.085
				_spike(Vector3(_x(t), _top(t) - 0.002 * long, 0), Vector3(-0.012, 0.016, 0) * long, 0.035 * long, mark)
				for z: float in [-1.0, 1.0]:
					_spot(_skin(t, 0.12, z, 0.006), 0.011 * long, mark, z, 1.4)


func _eyes(kind: String) -> void:
	var t: float = {"pike": 0.15, "gar": 0.24, "shortgar": 0.19, "paddle": 0.24, "catfish": 0.10, "sturgeon": 0.11, "eel": 0.03, "lamprey": 0.05, "serpent": 0.07}.get(kind, 0.075)
	var r := clampf(0.017 * long * (0.6 if kind in ["catfish", "sturgeon", "eel", "lamprey", "paddle", "carp"] else 1.0) * (1.5 if long < 0.13 else 1.0), 0.0006, 0.022)
	var ring := Color(0.86, 0.74, 0.36, SCALES / 255.0)
	var hole := Color(0.03, 0.03, 0.035, SCALES / 255.0)
	if kind == "undead":
		ring = Color(0.70, 0.76, 0.66, SCALES / 255.0)
		hole = Color(0.92, 0.94, 0.88, SCALES / 255.0)
	elif kind == "threeeyes":
		ring = Color(0.95, 0.95, 0.30, SCALES / 255.0)
		r *= 1.9
	elif kind == "serpent":
		ring = Color(0.95, 0.60, 0.10, SCALES / 255.0)
	for z: float in [-1.0, 1.0]:
		var at := _skin(t, 0.34, z, 0.4 * r / long + 0.001)
		_spot(at, r, ring, z)
		_spot(at + Vector3(0, 0, z * 0.0004 + z * 0.0012 * long), r * 0.62, hole, z)
	if kind == "threeeyes":
		# The third one looks up.
		var at := Vector3(_x(0.12), _top(0.12) + 0.004 * long, 0)
		for e: Array in [[r * 1.1, ring, 0.0], [r * 0.66, hole, 0.002 * long]]:
			var pts := []
			for k in 6:
				pts.append(at + Vector3(cos(TAU * k / 6.0) * e[0], e[2], sin(TAU * k / 6.0) * e[0]))
			for q in range(1, 5):
				_tri(pts[0], pts[q], pts[q + 1], Vector3.UP, e[1])
	# The edge of the gill cover.
	if long > 0.13 and not kind in ["eel", "lamprey", "serpent"]:
		for z: float in [-1.0, 1.0]:
			var g := 0.20 if not kind in ["pike", "gar", "shortgar"] else 0.27
			var c := Color(side.darkened(0.35), side.a)
			var p := [_skin(g - 0.02, 0.6, z, 0.005), _skin(g + 0.012, 0.0, z, 0.005), _skin(g - 0.015, -0.6, z, 0.005)]
			for q in 2:
				var off := Vector3(0.009 * long, 0, 0)
				_tri(p[q], p[q] + off, p[q + 1], Vector3(0, 0, z), c)
				_tri(p[q] + off, p[q + 1], p[q + 1] + off, Vector3(0, 0, z), c)


func _whisker(at: Vector3, to: Vector3) -> void:
	_sheet([at + Vector3(0, 0.003 * long, 0), at + to, at - Vector3(0, 0.003 * long, 0)], Color(back.darkened(0.2), back.a))


func _whiskers(size: float) -> void:
	for z: float in [-1.0, 1.0]:
		var at := Vector3(_x(0.03), _low(0.03) * 0.3, z * _wide(0.03) * 0.9)
		_whisker(at, Vector3(-0.8 * size, -0.35 * size, z * size * 0.7) * long)
		_whisker(Vector3(_x(0.035), _low(0.04) * 0.9, z * _wide(0.03) * 0.4), Vector3(-0.2 * size, -0.6 * size, z * size * 0.2) * long)


## Tufts all over.
func _fur() -> void:
	for z: float in [-1.0, 1.0]:
		for k in 70:
			var t := 0.17 + 0.82 * rng.randf()
			var h := rng.randf_range(-0.92, 0.95)
			var at := _skin(t, h, z, 0.0)
			var l := long * rng.randf_range(0.035, 0.06)
			var c: Color = [back, side, side.lerp(belly, 0.5)][rng.randi() % 3] if h > -0.4 else belly
			_sheet([at + Vector3(0.012 * long, 0.006 * long, 0), at + Vector3(-l, -0.3 * l + h * 0.3 * l, z * 0.45 * l), at - Vector3(0.012 * long, 0.006 * long, 0)], Color(c, K.CLOTH / 255.0))


## Where the meat is gone one sees the bones.
func _ribs() -> void:
	var hole := Color(0.25, 0.05, 0.05, SCALES / 255.0)
	var bone := Color(0.90, 0.88, 0.76, SCALES / 255.0)
	for z: float in [-1.0, 1.0]:
		_spot(_skin(0.52, 0.0, z, 0.008), 0.062 * long, hole, z, 1.5)
		for k in 5:
			var t := 0.45 + 0.035 * k
			var a := _skin(t, 0.42, z, 0.012)
			var b := _skin(t + 0.02, -0.42, z, 0.012)
			_tri(a, a + Vector3(0.007 * long, 0, 0), b, Vector3(0, 0, z), bone)
			_tri(a + Vector3(0.007 * long, 0, 0), b, b + Vector3(0.007 * long, 0, 0), Vector3(0, 0, z), bone)


func _mitten() -> void:
	var half := float(s[1]) * 0.5 * long
	var flat := PackedVector2Array(MITTEN)
	var idx := Geometry2D.triangulate_polygon(flat)
	for z: float in [-1.0, 1.0]:
		for q in range(0, idx.size(), 3):
			var p := []
			for e in 3:
				var v := flat[idx[q + e]] * long * 0.92
				p.append(Vector3(v.x, v.y, z * half))
			_tri(p[0], p[1], p[2], Vector3(0, 0, z), side)
	var turn := signf(Geometry2D.is_polygon_clockwise(flat) as int - 0.5)
	for q in flat.size():
		var a := flat[q] * long * 0.92
		var b := flat[(q + 1) % flat.size()] * long * 0.92
		var n := Vector3(-(b - a).y, (b - a).x, 0).normalized() * turn
		_tri(Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half), Vector3(b.x, b.y, half), n, back)
		_tri(Vector3(a.x, a.y, -half), Vector3(b.x, b.y, half), Vector3(a.x, a.y, half), n, back)
	# A knitted cuff, and a tail out of it.
	for z: float in [-1.0, 1.0]:
		for q in 2:
			var x := (-0.30 + 0.06 * q) * long
			var p := [Vector3(x, -0.17 * long, z * (half + 0.001)), Vector3(x + 0.03 * long, -0.17 * long, z * (half + 0.001)), Vector3(x + 0.03 * long, 0.19 * long, z * (half + 0.001)), Vector3(x, 0.19 * long, z * (half + 0.001))]
			_tri(p[0], p[1], p[2], Vector3(0, 0, z), belly)
			_tri(p[0], p[2], p[3], Vector3(0, 0, z), belly)
		var at := Vector3(0.36, 0.06, 0) * long + Vector3(0, 0, z * (half + 0.001))
		_spot(at, 0.035 * long, belly, z)
		_spot(at + Vector3(0, 0, z * 0.001), 0.019 * long, Color(0.03, 0.03, 0.035, SCALES / 255.0), z)
		_sheet([Vector3(0.12 * long, 0.02 * long, z * half), Vector3(0.0, 0.06 * long, z * half * 2.6), Vector3(-0.03 * long, -0.06 * long, z * half * 2.6)], back)
	_sheet([Vector3(-0.31 * long, 0.03 * long, 0), Vector3(-0.5 * long, 0.18 * long, 0), Vector3(-0.44 * long, 0.01 * long, 0), Vector3(-0.31 * long, -0.02 * long, 0)], back)
	_sheet([Vector3(-0.31 * long, -0.02 * long, 0), Vector3(-0.5 * long, -0.16 * long, 0), Vector3(-0.44 * long, 0.01 * long, 0), Vector3(-0.31 * long, 0.03 * long, 0)], back)
	_sheet([Vector3(0.16 * long, 0.25 * long, 0), Vector3(0.0, 0.40 * long, 0), Vector3(-0.14 * long, 0.36 * long, 0), Vector3(-0.12 * long, 0.22 * long, 0)], back)
