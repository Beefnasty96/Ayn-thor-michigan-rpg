class_name StadiumStands
extends RefCounted
## The rows of seats of a stadium (see stadium.gd), as steps with benches or chairs, aisles, ways in from below, the walls
## round them, what they stand on, their stairs and roofs. The rows come in pieces of some 40 m, each a second time as a
## plain slope for whoever is far away. One walks on a slope through the middle of the rows. Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const AT := [0.0, 0.25, 0.5, 0.75, 1.0]      ## where the heights of a station were measured
const AISLE := 0.62                          ## half as wide as an aisle
const PLACE := 0.53                          ## a chair
const RAIL := 1.05
const HIGH := 0.92                           ## the walls in front of and beside rows of seats
const THICK := 0.18
const PART := 5                              ## sections to a piece
const ROWS := 40                             ## and rows, at most
const STEP := 0.19
const GOING := 0.29

const STONE := Color(0.70, 0.69, 0.66, S.CONCRETE_FLOOR / 255.0)
const RISER := Color(0.58, 0.57, 0.55, S.CONCRETE_FLOOR / 255.0)
const DARK := Color(0.44, 0.44, 0.43, S.CONCRETE_PANEL / 255.0)
const PLANK := Color(0.66, 0.68, 0.70, S.GALVANIZED / 255.0)
const PLANK_RISER := Color(0.46, 0.48, 0.50, S.GALVANIZED / 255.0)
const BENCH := Color(0.70, 0.72, 0.75, 1.0 / 255.0)
const PIPE := Color(0.66, 0.68, 0.70, 1.0 / 255.0)
const POST := Color(0.52, 0.54, 0.56, 1.0 / 255.0)
const EDGE := Color(0.86, 0.70, 0.18, 1.0 / 255.0)
const CAP := Color(0.74, 0.73, 0.70, S.CONCRETE_PANEL / 255.0)

var parts := []                              ## [near, far] StadiumMesh
var rest := StadiumMesh.new()                ## what is always drawn
var fine := StadiumMesh.new()                ## and what is too small from afar
var solid := PackedVector3Array()
var detail := true                           ## false: a tile far away, no rows
var indoor := false
var look: Array                              ## see Stadium.look
var chairs := Color(0.1, 0.2, 0.4)
var front_color := Color(0.5, 0.5, 0.5)
var base_at: Callable                        ## (Vector2) -> what the ground or the floor is there
var is_free: Callable                           ## (Vector2, float) -> is there room for stairs?
var open: Callable                           ## (Vector2) -> not where they play
var column: Callable                         ## (Vector2) -> may a column stand there?
var bridged := {}                            ## stations where a press box is entered over the back
var doorways := []                           ## [middle, out, floor, width, height] of the gates in the back walls

var _s: Dictionary
var _n := 0
var _count := 0
var _secs := 0
var _f := PackedVector2Array()
var _b := PackedVector2Array()
var _o := PackedVector2Array()
var _lv: Array[PackedFloat32Array] = []
var _rise := 0.3
var _aisle := PackedByteArray()
var _gaps := []                              ## per station: [r0, r1, z, half as wide]
var _stone: Color
var _stone_riser: Color
var _seat: Color
var _front_open := PackedFloat32Array()
var _back_open := PackedFloat32Array()


func stand(s: Dictionary, shift: Vector2) -> void:
	_s = s
	_n = s.n
	_count = s.p.size()
	_secs = _count if s.closed else _count - 1
	_f = PackedVector2Array()
	_b = PackedVector2Array()
	_o = PackedVector2Array()
	_lv = []
	_gaps = []
	var up := 0.0
	for p: Array in s.p:
		_f.append(Vector2(shift.x + float(p[0]), shift.y - float(p[1])))
		_b.append(Vector2(shift.x + float(p[2]), shift.y - float(p[3])))
		_o.append((_b[-1] - _f[-1]).normalized())
		up += float(p[8]) - float(p[4])
		_gaps.append([])
	_rise = up / _count / _n
	for i in _count:
		var one := PackedFloat32Array()
		for r in _n:
			one.append(z_at(i, (r + 0.5) / _n))
		_lv.append(one)
	for g: Array in s.gaps:
		_gaps[int(g[0])].append([int(g[1]), int(g[2]), float(g[3]), float(g[4]) * 0.5])
	var plank: bool = s.base == "open"
	_stone = PLANK if plank else STONE
	_stone_riser = PLANK_RISER if plank else RISER
	_seat = BENCH if s.seat == "bench" else Color(chairs, 1.0 / 255.0)
	_find_aisles()
	_front_open.resize(_count)
	_back_open.resize(_count)
	_front_open.fill(0.0)
	_back_open.fill(0.0)
	for i in _count:
		for g: Array in _gaps[i]:
			if g[0] == 0:
				_front_open[i] = g[3]
	_front_ways()
	_back_ways()
	for g: Array in s.get("gates", []):
		_back_open[int(g[0])] = float(g[1]) * 0.5
	_pieces()
	if s.base in ["deck", "open"] or s.has("clear") or s.get("under", false) or not s.gaps.is_empty():
		_underside()
	_front()
	_back()
	if not s.closed:
		_side(0, -1.0)
		_side(_count - 1, 1.0)
	for i in _count:
		for g: Array in _gaps[i]:
			_way(i, g)
	if s.base == "open":
		_legs()
	elif s.base == "deck":
		_columns()
	if float(s.roof) > 0.0:
		_roof()


func z_at(i: int, t: float) -> float:
	var p: Array = _s.p[i]
	var q := clampf(t, 0.0, 1.0) * 4.0
	var k := mini(int(q), 3)
	return lerpf(p[4 + k], p[5 + k], q - k)


func at(i: int, t: float) -> Vector2:
	return _f[i].lerp(_b[i], t)


func _next(i: int) -> int:
	return (i + 1) % _count


func _prev(i: int) -> int:
	return (i + _count - 1) % _count


## How far down the underside is: below the lowest corner of every step.
func _under(i: int, t: float) -> float:
	return z_at(i, t) - _rise * 0.5 - (0.05 if _s.base == "open" else 0.30)


## The first row that is as high as z.
func row_at(i: int, z: float) -> int:
	for r in _n + 1:
		if z_at(i, float(r) / _n) >= z:
			return r
	return _n


func _half(i: int, r: int) -> float:
	for g: Array in _gaps[i]:
		if r >= g[0] and r < g[1]:
			return g[3]
	return 0.0


## The point `d` meters beside a station (d > 0: along the section that starts there), a share t of the way back.
func _beside(i: int, t: float, d: float) -> Vector2:
	var p := at(i, t)
	var o := _next(i) if d > 0.0 else _prev(i)
	if not _s.closed and (o == 0 and d > 0.0 or o == _count - 1 and d < 0.0):
		o = _prev(i) if d > 0.0 else _next(i)
		return p - (at(o, t) - p).normalized() * absf(d)
	return p + (at(o, t) - p).normalized() * absf(d)


func _find_aisles() -> void:
	_aisle = PackedByteArray()
	_aisle.resize(_count)
	var gone := 9.0
	for i in _count:
		var inner: bool = _s.closed or (i > 0 and i < _count - 1)
		if inner and (gone >= 4.2 or not _gaps[i].is_empty()):
			_aisle[i] = 1
			gone = 0.0
		gone += _f[i].distance_to(_f[_next(i)])
	if _s.closed and gone < 3.0 and _gaps[0].is_empty():
		_aisle[0] = 0


## Which way the front of section i looks.
func _ahead(i: int) -> Vector2:
	var e := (_f[_next(i)] - _f[i]).normalized()
	var o := Vector2(e.y, -e.x)
	return o if o.dot(_o[i]) < 0.0 else -o


# ------------------------------------------------------------------ the rows

func _pieces() -> void:
	var cuts := [0]
	var many := ceili(float(_n) / ROWS)
	for k in many:
		cuts.append(int(round(float(_n) * (k + 1) / many)))
	for first in range(0, _secs, PART):
		for k in many:
			var near := StadiumMesh.new()
			var far := StadiumMesh.new()
			for i in range(first, mini(first + PART, _secs)):
				if detail:
					_rows(near, i, cuts[k], cuts[k + 1])
				_slope(far, i, cuts[k], cuts[k + 1])
			parts.append([near, far])
	for i in _secs:
		_walk(i)


func _light(t: float) -> float:
	return 1.0 if not indoor else (lerpf(0.80, 0.46, t) if _s.base != "deck" else lerpf(0.56, 0.40, t))


func _rows(m: StadiumMesh, i: int, from: int, to: int) -> void:
	var j := _next(i)
	var f0 := _f[i]
	var f1 := _f[j]
	var d0 := _b[i] - f0
	var d1 := _b[j] - f1
	var la := _lv[i]
	var lb := _lv[j]
	var o2 := _ahead(i)
	var ahead := Vector3(o2.x, 0, o2.y)
	var bench: bool = _s.seat == "bench"
	var sa0 := AISLE if _aisle[i] else (0.0 if _s.closed or i > 0 else 0.25)
	var sb0 := AISLE if _aisle[j] else (0.0 if _s.closed or j < _count - 1 else 0.25)
	for r in range(from, to):
		var t0 := float(r) / _n
		var t1 := float(r + 1) / _n
		var a0 := f0 + d0 * t0
		var b0 := f1 + d1 * t0
		var a1 := f0 + d0 * t1
		var b1 := f1 + d1 * t1
		var za := la[r]
		var zb := lb[r]
		var long_ := a0.distance_to(b0)
		if long_ < 0.05:
			continue
		var e := (b0 - a0) / long_
		var ga := _half(i, r)
		var gb := _half(j, r)
		m.light = _light(t0)
		a0 += e * ga
		a1 += e * ga
		b0 -= e * gb
		b1 -= e * gb
		m.quad(Vector3(a0.x, za, a0.y), Vector3(b0.x, zb, b0.y), Vector3(b1.x, zb, b1.y), Vector3(a1.x, za, a1.y), Vector3.UP, _stone,
			Vector2(ga, 0), Vector2(long_ - gb, 0), Vector2(long_ - gb, 0.84), Vector2(ga, 0.84))
		if r > 0:
			m.quad(Vector3(a0.x, la[r - 1], a0.y), Vector3(b0.x, lb[r - 1], b0.y), Vector3(b0.x, zb, b0.y), Vector3(a0.x, za, a0.y), ahead, _stone_riser,
				Vector2(ga, 0), Vector2(long_ - gb, 0), Vector2(long_ - gb, zb - lb[r - 1]), Vector2(ga, za - la[r - 1]))
		# The seats.
		var sa := maxf(sa0 - ga, 0.3 if ga > 0.0 else 0.0)
		var sb := maxf(sb0 - gb, 0.3 if gb > 0.0 else 0.0)
		var wide := long_ - ga - gb - sa - sb
		if wide < 0.6:
			continue
		if bench:
			var p0 := a0.lerp(a1, 0.50) + e * sa
			var q0 := b0.lerp(b1, 0.50) - e * sb
			var p1 := a0.lerp(a1, 0.86) + e * sa
			var q1 := b0.lerp(b1, 0.86) - e * sb
			m.quad(Vector3(p0.x, za + 0.43, p0.y), Vector3(q0.x, zb + 0.43, q0.y), Vector3(q1.x, zb + 0.43, q1.y), Vector3(p1.x, za + 0.43, p1.y), Vector3.UP, _seat,
				Vector2.ZERO, Vector2(wide, 0), Vector2(wide, 0.25), Vector2(0, 0.25), StadiumMesh.PLAIN)
			m.quad(Vector3(p0.x, za + 0.36, p0.y), Vector3(q0.x, zb + 0.36, q0.y), Vector3(q0.x, zb + 0.43, q0.y), Vector3(p0.x, za + 0.43, p0.y), ahead, _seat.darkened(0.12),
				Vector2.ZERO, Vector2(wide, 0), Vector2(wide, 0.07), Vector2(0, 0.07), StadiumMesh.PLAIN)
			continue
		var many := maxf(1.0, floorf(wide / PLACE))
		var p0 := a0.lerp(a1, 0.42) + e * sa
		var q0 := b0.lerp(b1, 0.42) - e * sb
		var p1 := a0.lerp(a1, 0.80) + e * sa
		var q1 := b0.lerp(b1, 0.80) - e * sb
		m.quad(Vector3(p0.x, za + 0.44, p0.y), Vector3(q0.x, zb + 0.44, q0.y), Vector3(q1.x, zb + 0.40, q1.y), Vector3(p1.x, za + 0.40, p1.y), Vector3.UP, _seat,
			Vector2(0, 0), Vector2(many, 0), Vector2(many, 1), Vector2(0, 1), StadiumMesh.SEAT)
		m.quad(Vector3(p0.x, za + 0.34, p0.y), Vector3(q0.x, zb + 0.34, q0.y), Vector3(q0.x, zb + 0.44, q0.y), Vector3(p0.x, za + 0.44, p0.y), ahead, _seat,
			Vector2(0, 0), Vector2(many, 0), Vector2(many, 0.2), Vector2(0, 0.2), StadiumMesh.SEAT)
		var p2 := a0.lerp(a1, 0.88) + e * sa
		var q2 := b0.lerp(b1, 0.88) - e * sb
		m.quad(Vector3(p1.x, za + 0.36, p1.y), Vector3(q1.x, zb + 0.36, q1.y), Vector3(q2.x, zb + 0.86, q2.y), Vector3(p2.x, za + 0.86, p2.y), ahead, _seat,
			Vector2(0, 0), Vector2(many, 0), Vector2(many, 1), Vector2(0, 1), StadiumMesh.BACK)
		m.quad(Vector3(p1.x, za + 0.20, p1.y), Vector3(q1.x, zb + 0.20, q1.y), Vector3(q2.x, zb + 0.86, q2.y), Vector3(p2.x, za + 0.86, p2.y), -ahead, _seat.darkened(0.18),
			Vector2(0, -0.3), Vector2(many, -0.3), Vector2(many, 1), Vector2(0, 1), StadiumMesh.BACK)
	# Half steps in the aisle at station i.
	if _aisle[i] and _rise > 0.24:
		var e := (at(j, 0.5) - at(i, 0.5)).normalized() - (at(_prev(i), 0.5) - at(i, 0.5)).normalized()
		e = e.normalized() * 0.56
		var o3 := Vector3(-_o[i].x, 0, -_o[i].y)
		var side := Vector3(e.x, 0, e.y).normalized()
		for r in range(maxi(from, 1), to):
			if _half(i, r) > 0.0 or _half(i, r - 1) > 0.0:
				continue
			var p := at(i, (r - 0.40) / _n)
			var q := at(i, float(r) / _n)
			var z0 := la[r - 1]
			var z1 := (la[r - 1] + la[r]) * 0.5
			m.light = _light(float(r) / _n)
			m.quad(Vector3(p.x - e.x, z1, p.y - e.y), Vector3(p.x + e.x, z1, p.y + e.y), Vector3(q.x + e.x, z1, q.y + e.y), Vector3(q.x - e.x, z1, q.y - e.y), Vector3.UP, _stone.lightened(0.08),
				Vector2.ZERO, Vector2(1.1, 0), Vector2(1.1, 0.3), Vector2(0, 0.3))
			m.quad(Vector3(p.x - e.x, z0, p.y - e.y), Vector3(p.x + e.x, z0, p.y + e.y), Vector3(p.x + e.x, z1, p.y + e.y), Vector3(p.x - e.x, z1, p.y - e.y), o3, _stone_riser,
				Vector2.ZERO, Vector2(1.1, 0), Vector2(1.1, 0.2), Vector2(0, 0.2))
			for w: float in [-1.0, 1.0]:
				m.quad(Vector3(p.x + e.x * w, z0, p.y + e.y * w), Vector3(q.x + e.x * w, z0, q.y + e.y * w), Vector3(q.x + e.x * w, z1, q.y + e.y * w), Vector3(p.x + e.x * w, z1, p.y + e.y * w), side * w, _stone_riser,
					Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.2), Vector2(0, 0.2))


## Shares of the way back at which something changes, between two rows.
func _bands(from: float, to: float, i := -1) -> PackedFloat32Array:
	var out := PackedFloat32Array([from])
	var more := AT.duplicate()
	if i >= 0:
		for k: int in [i, _next(i)]:
			for g: Array in _gaps[k]:
				more.append(float(g[0]) / _n)
				more.append(float(g[1]) / _n)
		more.sort()
	for t: float in more:
		if t > out[-1] + 0.0005 and t < to - 0.0005:
			out.append(t)
	out.append(to)
	return out


func _slope(m: StadiumMesh, i: int, from: int, to: int) -> void:
	var j := _next(i)
	var t := _bands(float(from) / _n, float(to) / _n)
	var bare := Color(_stone.r * 0.86, _stone.g * 0.86, _stone.b * 0.86, _stone.a)
	for k in t.size() - 1:
		var a0 := at(i, t[k])
		var b0 := at(j, t[k])
		var a1 := at(i, t[k + 1])
		var b1 := at(j, t[k + 1])
		var za0 := z_at(i, t[k]) + 0.1
		var zb0 := z_at(j, t[k]) + 0.1
		var za1 := z_at(i, t[k + 1]) + 0.1
		var zb1 := z_at(j, t[k + 1]) + 0.1
		var p := [Vector3(a0.x, za0, a0.y), Vector3(b0.x, zb0, b0.y), Vector3(b1.x, zb1, b1.y), Vector3(a1.x, za1, a1.y)]
		var up: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		if up.y < 0.0:
			up = -up
		m.light = _light((t[k] + t[k + 1]) * 0.5)
		var l0: float = maxf((p[0] as Vector3).distance_to(p[1]), 0.01)
		var l1: float = maxf((p[3] as Vector3).distance_to(p[2]), 0.01)
		var s0 := [0.0, minf(AISLE / l0, 0.4) if _aisle[i] else 0.0, 1.0 - (minf(AISLE / l0, 0.4) if _aisle[j] else 0.0), 1.0]
		var s1 := [0.0, minf(AISLE / l1, 0.4) if _aisle[i] else 0.0, 1.0 - (minf(AISLE / l1, 0.4) if _aisle[j] else 0.0), 1.0]
		for q in 3:
			if s0[q + 1] - s0[q] < 0.001 and s1[q + 1] - s1[q] < 0.001:
				continue
			var e := [(p[0] as Vector3).lerp(p[1], s0[q]), (p[0] as Vector3).lerp(p[1], s0[q + 1]), (p[3] as Vector3).lerp(p[2], s1[q + 1]), (p[3] as Vector3).lerp(p[2], s1[q])]
			m.quad(e[0], e[1], e[2], e[3], up, _seat if q == 1 else bare,
				Vector2(0, t[k] * _n), Vector2(1, t[k] * _n), Vector2(1, t[k + 1] * _n), Vector2(0, t[k + 1] * _n), StadiumMesh.SLOPE if q == 1 else StadiumMesh.PLAIN)


## What one walks on.
func _walk(i: int) -> void:
	var j := _next(i)
	var t := _bands(0.0, 1.0, i)
	for k in t.size() - 1:
		var r := int((t[k] + t[k + 1]) * 0.5 * _n)
		var p := []
		for q: float in [t[k], t[k + 1]]:
			var a := at(i, q)
			var b := at(j, q)
			var e := (b - a).normalized()
			a += e * _half(i, r)
			b -= e * _half(j, r)
			# (The first and the last row are level: no lip where one steps on.)
			var za := clampf(z_at(i, q), _lv[i][0], _lv[i][_n - 1])
			var zb := clampf(z_at(j, q), _lv[j][0], _lv[j][_n - 1])
			p.append_array([Vector3(a.x, za, a.y), Vector3(b.x, zb, b.y)])
		StadiumMesh.solid_quad(solid, p[0], p[1], p[3], p[2])


func _underside() -> void:
	var col := Color(0.40, 0.42, 0.44, S.GALVANIZED / 255.0) if _s.base == "open" else Color(0.62, 0.61, 0.58, S.CONCRETE_PANEL / 255.0)
	for i in _secs:
		var j := _next(i)
		var t := _bands(0.0, 1.0, i)
		for k in t.size() - 1:
			var r := int((t[k] + t[k + 1]) * 0.5 * _n)
			var e := (at(j, t[k]) - at(i, t[k])).normalized()
			var a0 := at(i, t[k]) + e * _half(i, r)
			var b0 := at(j, t[k]) - e * _half(j, r)
			var a1 := at(i, t[k + 1]) + e * _half(i, r)
			var b1 := at(j, t[k + 1]) - e * _half(j, r)
			var p := [Vector3(a0.x, _under(i, t[k]), a0.y), Vector3(b0.x, _under(j, t[k]), b0.y), Vector3(b1.x, _under(j, t[k + 1]), b1.y), Vector3(a1.x, _under(i, t[k + 1]), a1.y)]
			var nrm: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[1] as Vector3) - p[0]).normalized()
			if nrm.y > 0.0:
				nrm = -nrm
			rest.light = 0.42 if indoor else 0.7
			var l := (b0 - a0).length()
			var d := (p[3] as Vector3).distance_to(p[0])
			rest.quad(p[0], p[1], p[2], p[3], nrm, col, Vector2.ZERO, Vector2(l, 0), Vector2(l, d), Vector2(0, d))
	rest.light = 1.0


# ------------------------------------------------------------------ the walls round them

## A low wall from a to b: `into` is the way to the seats. The heights: outside from fa and fb, inside from ba and bb, up to ta and tb.
func _curb(m: StadiumMesh, a: Vector2, b: Vector2, into: Vector2, fa: float, fb: float, ba: float, bb: float, ta: float, tb: float, col: Color, inner: Color, along := 0.0) -> void:
	if a.distance_to(b) < 0.03:
		return
	var w := into * THICK
	m.wall(a, b, fa, ta, fb, tb, -into, col, 0.0, along)
	m.wall(a + w, b + w, ba, ta, bb, tb, into, inner, 0.0, along)
	var l := a.distance_to(b)
	m.quad(Vector3(a.x, ta, a.y), Vector3(b.x, tb, b.y), Vector3(b.x + w.x, tb, b.y + w.y), Vector3(a.x + w.x, ta, a.y + w.y), Vector3.UP, Color(inner.lightened(0.10), CAP.a), Vector2.ZERO, Vector2(l, 0), Vector2(l, THICK), Vector2(0, THICK))
	var e := (b - a) / l
	m.wall(a, a + w, minf(fa, ba), ta, minf(fa, ba), ta, -e, inner)
	m.wall(b, b + w, minf(fb, bb), tb, minf(fb, bb), tb, e, inner)
	StadiumMesh.solid_wall(solid, a + w * 0.5, b + w * 0.5, minf(fa, ba), ta, minf(fb, bb), tb)


## Rails from a to b, with posts.
func rail(a: Vector3, b: Vector3, posts := true, high := RAIL) -> void:
	var l := a.distance_to(b)
	if l < 0.15:
		return
	fine.light = 0.6 if indoor else 1.0
	for y: float in [high, high * 0.55]:
		fine.rod(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.024, PIPE)
	if posts:
		var many := maxi(1, roundi(l / 2.4))
		for k in many + 1:
			var p := a.lerp(b, float(k) / many)
			fine.rod(p, p + Vector3(0, high, 0), 0.024, PIPE)
	StadiumMesh.solid_quad(solid, a, b, b + Vector3(0, high, 0), a + Vector3(0, high, 0))


func _front() -> void:
	var kind: String = _s.base
	var low: float = HIGH if not indoor else 0.42
	var along := 0.0
	for i in _secs:
		var j := _next(i)
		var a := _f[i]
		var b := _f[j]
		var l := a.distance_to(b)
		if l < 0.05:
			continue
		var e := (b - a) / l
		var o := _ahead(i)
		var za := _lv[i][0]
		var zb := _lv[j][0]
		var ga: float = base_at.call(a + o * 0.4)
		var gb: float = base_at.call(b + o * 0.4)
		var high := low if maxf(za - ga, zb - gb) > 0.5 else 0.0
		rest.light = 0.85 if indoor else 1.0
		var oa := _front_open[i]
		var ob := _front_open[j]
		var a2 := a + e * oa
		var b2 := b - e * ob
		match kind:
			"open":
				# One sees under them, but for the first step.
				rest.wall(a, b, za - 0.24, za, zb - 0.24, zb, o, _stone_riser, 0.0, along)
				if high > 0.0:
					rail(Vector3(a2.x, za, a2.y), Vector3(b2.x, zb, b2.y))
			"deck":
				var col := Color(front_color, S.METAL_PANEL / 255.0)
				_curb(rest, a, b, -o, _under(i, 0.0) - 0.15, _under(j, 0.0) - 0.15, za, zb, za + HIGH, zb + HIGH, col, DARK.lightened(0.25), along)
			_:
				var col := Color(front_color, S.CMU_PAINTED / 255.0) if kind == "bowl" or _s.seat == "chair" else Color(0.66, 0.65, 0.62, S.CONCRETE_PANEL / 255.0)
				if high > 0.0:
					_curb(rest, a2, b2, -o, ga - 0.3, gb - 0.3, za, zb, za + high, zb + high, col, DARK.lightened(0.3), along)
				else:
					rest.wall(a2, b2, ga - 0.3, za, gb - 0.3, zb, o, col, 0.0, along)
				# Where steps lead down there is a wall under them all the same.
				for q: Array in [[i, a, a2, za, ga], [j, b2, b, zb, gb]]:
					if (q[1] as Vector2).distance_to(q[2]) > 0.05 and not _tunnel(q[0]):
						rest.wall(q[1], q[2], q[4] - 0.3, q[3], q[4] - 0.3, q[3], o, col)
				if high <= 0.0 and maxf(za - ga, zb - gb) > 0.32:
					StadiumMesh.solid_wall(solid, a2, b2, ga, za, gb, zb)
		along += l
	rest.light = 1.0


func _tunnel(i: int) -> bool:
	return _gaps[i].any(func(g): return g[0] == 0)


func _back() -> void:
	var kind: String = _s.base
	var outer := S.tint(look[0], look[1]) if not indoor else Color(0.62, 0.61, 0.58, S.CMU_PAINTED / 255.0)
	var foot := S.tint(look[2], look[3])
	var along := 0.0
	var gates := {}
	for g: Array in _s.get("gates", []):
		gates[int(g[0])] = true
	for i in _secs:
		var j := _next(i)
		var a := _b[i]
		var b := _b[j]
		var l := a.distance_to(b)
		if l < 0.05:
			continue
		var e := (b - a) / l
		var o := Vector2(e.y, -e.x)
		if o.dot(_o[i]) < 0.0:
			o = -o
		var za := _lv[i][_n - 1]
		var zb := _lv[j][_n - 1]
		var ga: float = base_at.call(a + o * 0.6)
		var gb: float = base_at.call(b + o * 0.6)
		var a2 := a + e * _back_open[i]
		var b2 := b - e * _back_open[j]
		rest.light = 0.55 if indoor else 1.0
		if kind == "open" or (indoor and not _s.get("under", false) and kind == "bowl"):
			rail(Vector3(a2.x, maxf(za, ga) if indoor else za, a2.y), Vector3(b2.x, maxf(zb, gb) if indoor else zb, b2.y))
			if indoor:
				# Up to the way round.
				rest.wall(a, b, za, maxf(ga, za), zb, maxf(gb, zb), -o, RISER)
			along += l
			continue
		if kind == "deck" or (indoor and (kind == "bowl" or _s.has("floor"))):
			_curb(rest, a, b, -o, _under(i, 1.0) - 0.1, _under(j, 1.0) - 0.1, za, zb, za + HIGH + 0.2, zb + HIGH + 0.2, outer, DARK.lightened(0.25), along)
			along += l
			continue
		var ta := maxf(za, ga) + HIGH + 0.15
		var tb := maxf(zb, gb) + HIGH + 0.15
		var fa := ga - 0.6
		var fb := gb - 0.6
		var inner := DARK.lightened(0.25)
		_curb(rest, a2, b2, -o, fa, fb, za, zb, ta, tb, outer, inner, along + _back_open[i])
		if not indoor and maxf(ta - ga, tb - gb) > 3.0:
			# The lowest part of the wall is of something else.
			var p := o * 0.06
			rest.wall(a2 + p, b2 + p, fa, ga + float(look[4]), fb, gb + float(look[4]), o, foot, 0.0, along)
			rest.quad(Vector3(a2.x, ga + float(look[4]), a2.y), Vector3(b2.x, gb + float(look[4]), b2.y), Vector3(b2.x + p.x, gb + float(look[4]), b2.y + p.y), Vector3(a2.x + p.x, ga + float(look[4]), a2.y + p.y), Vector3.UP, foot, Vector2.ZERO, Vector2(l, 0), Vector2(l, 0.06), Vector2(0, 0.06))
		for q: Array in [[i, a, a2, za, ga, ta], [j, b2, b, zb, gb, tb]]:
			if (q[1] as Vector2).distance_to(q[2]) < 0.05:
				continue
			if gates.has(q[0]):
				# Over the gate.
				var over: float = float(_s.floor) + 2.5
				var up: float = q[5] if not bridged.has(q[0]) else maxf(q[3], over + 0.1)
				_curb(rest, q[1], q[2], -o, over, over, minf(over, q[3]), minf(over, q[3]), up, up, outer, inner, along)
				rest.quad(Vector3(q[1].x, over, q[1].y), Vector3(q[2].x, over, q[2].y), Vector3(q[2].x - o.x * THICK, over, q[2].y - o.y * THICK), Vector3(q[1].x - o.x * THICK, over, q[1].y - o.y * THICK), Vector3.DOWN, inner, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
			else:
				rest.wall(q[1], q[2], q[4] - 0.6, q[3], q[4] - 0.6, q[3], o, outer, 0.0, along)
				rest.wall(q[1], q[2], q[3], q[4], q[3], q[4], -o, inner)
		along += l
	for i: int in gates:
		doorways.append([_b[i], _o[i], float(_s.floor), _back_open[i] * 2.0, 2.5])
	rest.light = 1.0


## The end of a stand: way = -1 at its first station, 1 at its last.
func _side(i: int, way: float) -> void:
	var o3 := (at(i, 0.5) - at(_next(i) if way < 0.0 else _prev(i), 0.5)).normalized()
	var kind: String = _s.base
	var t := _bands(0.0, 1.0)
	var outer := Color(0.68, 0.67, 0.63, S.CONCRETE_PANEL / 255.0) if not indoor else Color(0.62, 0.61, 0.58, S.CMU_PAINTED / 255.0)
	rest.light = 0.6 if indoor else 1.0
	for k in t.size() - 1:
		var a := at(i, t[k])
		var b := at(i, t[k + 1])
		var o := (b - a).normalized()
		o = Vector2(o.y, -o.x)
		if o.dot(o3) < 0.0:
			o = -o
		var za := z_at(i, t[k])
		var zb := z_at(i, t[k + 1])
		if kind == "open":
			rail(Vector3(a.x, za, a.y), Vector3(b.x, zb, b.y))
			rest.wall(a, b, za - _rise * 0.5 - 0.1, za + _rise * 0.5 + 0.02, zb - _rise * 0.5 - 0.1, zb + _rise * 0.5 + 0.02, o, PLANK_RISER)
			continue
		var fa := _under(i, t[k]) if kind == "deck" else minf(float(base_at.call(a + o * 0.6)), za) - 0.6
		var fb := _under(i, t[k + 1]) if kind == "deck" else minf(float(base_at.call(b + o * 0.6)), zb) - 0.6
		_curb(rest, a, b, -o, fa, fb, za - _rise * 0.5, zb - _rise * 0.5, za + HIGH, zb + HIGH, outer, DARK.lightened(0.25), t[k] * _f[i].distance_to(_b[i]))
	rest.light = 1.0


# ------------------------------------------------------------------ ways in from below

func _way(i: int, g: Array) -> void:
	var t0 := float(g[0]) / _n
	var t1 := float(g[1]) / _n
	var z: float = g[2]
	var half: float = g[3]
	var deep := _f[i].distance_to(_b[i])
	var t2 := t1 + 0.40 / deep
	var shut := false
	if _s.has("clear") and z > base_at.call(at(i, -0.6 / deep)) - 0.5 and not (indoor and g[0] == 0):
		t2 = maxf(t1, float(_s.clear))
	elif g[0] == 0:
		t2 = maxf(t1 + 0.05, float(row_at(i, z + 2.9)) / _n) if indoor else clampf(t1 + 13.0 / deep, 0.0, 0.94)
		shut = not indoor
	elif _s.base == "bowl":
		t2 = maxf(t1, float(row_at(i, z + 2.95)) / _n)
	var l := func(t: float) -> Vector2: return _beside(i, t, -half)
	var r := func(t: float) -> Vector2: return _beside(i, t, half)
	var wall_ := Color(0.70, 0.69, 0.66, S.CMU_PAINTED / 255.0)
	var glow := 0.6 if indoor else 0.75
	rest.light = glow
	# Its floor.
	var ring := PackedVector2Array([l.call(t0), at(i, t0), r.call(t0), r.call(t2), at(i, t2), l.call(t2)])
	rest.flat(ring, z, true, STONE)
	StadiumMesh.solid_flat(solid, ring, z)
	if g[0] > 0:
		var low := _lv[i][g[0] - 1]
		var a: Vector2 = l.call(t0)
		var b: Vector2 = r.call(t0)
		rest.wall(a, b, minf(low, z), maxf(low, z), minf(low, z), maxf(low, z), -_o[i] if z > low else _o[i], RISER)
	# The walls beside it: up to a parapet as long as it is open above, then up to the seats over it.
	for side: float in [-1.0, 1.0]:
		var e := (_beside(i, t0, side) - at(i, t0)).normalized()
		var f := l if side < 0.0 else r
		var t := _bands(t0, t1)
		for k in t.size() - 1:
			var a: Vector2 = f.call(t[k])
			var b: Vector2 = f.call(t[k + 1])
			var za := z_at(i, t[k])
			var zb := z_at(i, t[k + 1])
			_curb(rest, a, b, e, z, z, za - _rise * 0.5, zb - _rise * 0.5, maxf(za, z) + HIGH, maxf(zb, z) + HIGH, wall_, wall_)
		t = _bands(t1, t2)
		for k in t.size() - 1:
			var a: Vector2 = f.call(t[k])
			var b: Vector2 = f.call(t[k + 1])
			if t2 - t1 > 0.42 / deep:
				rest.wall(a, b, z, _under(i, t[k]), z, _under(i, t[k + 1]), -e, wall_)
				rest.wall(a + e * 0.12, b + e * 0.12, z, _under(i, t[k]), z, _under(i, t[k + 1]), e, wall_)
				StadiumMesh.solid_wall(solid, a, b, z, _under(i, t[k]), z, _under(i, t[k + 1]))
	# Over the opening.
	var a: Vector2 = l.call(t1)
	var b: Vector2 = r.call(t1)
	var under := _under(i, t1)
	_curb(rest, a, b, _o[i], under, under, _lv[i][mini(g[1], _n - 1)], _lv[i][mini(g[1], _n - 1)], _lv[i][mini(g[1], _n - 1)] + HIGH, _lv[i][mini(g[1], _n - 1)] + HIGH, wall_, wall_)
	if shut:
		# A tunnel ends at a door.
		var c: Vector2 = l.call(t2)
		var d: Vector2 = r.call(t2)
		var top := _under(i, t2)
		rest.light = 0.4
		rest.wall(c, d, z, z + 3.0, z, z + 3.0, -_o[i], Color(0.42, 0.44, 0.46, S.ROOF_RIB / 255.0))
		rest.wall(c, d, z + 3.0, maxf(top, z + 3.0), z + 3.0, maxf(top, z + 3.0), -_o[i], wall_)
		StadiumMesh.solid_wall(solid, c, d, z, z + 3.2, z, z + 3.2)
	rest.light = 1.0


# ------------------------------------------------------------------ stairs

## Steps from `top` down in the direction `out`, `high` deep and `run` long.
func steps(top: Vector3, out: Vector2, high: float, run: float, width: float, col := STONE, rails := true, base := INF) -> void:
	if high < 0.02:
		return
	var many := maxi(1, ceili(high / STEP - 0.01))
	var o := Vector3(out.x, 0, out.y)
	var e := Vector3(-out.y, 0, out.x) * width * 0.5
	var side := e.normalized()
	var low := top.y - high - 0.4 if base == INF else base
	var going := run / many
	for k in many:
		var y := top.y - high * k / many
		var y1 := top.y - high * (k + 1) / many
		var p := Vector3(top.x, 0, top.z) + o * going * k
		var q := p + o * going
		# (The first step is level with what is behind it.)
		rest.quad(p - e + Vector3(0, y, 0), p + e + Vector3(0, y, 0), q + e + Vector3(0, y, 0), q - e + Vector3(0, y, 0), Vector3.UP, col, Vector2.ZERO, Vector2(width, 0), Vector2(width, going), Vector2(0, going))
		rest.quad(q - e + Vector3(0, y1 if k < many - 1 else low, 0), q + e + Vector3(0, y1 if k < many - 1 else low, 0), q + e + Vector3(0, y, 0), q - e + Vector3(0, y, 0), o, Color(col.darkened(0.16), col.a), Vector2.ZERO, Vector2(width, 0), Vector2(width, y - y1), Vector2(0, y - y1))
		for s: float in [-1.0, 1.0]:
			rest.quad(p + e * s + Vector3(0, low, 0), q + e * s + Vector3(0, low, 0), q + e * s + Vector3(0, y, 0), p + e * s + Vector3(0, y, 0), side * s, Color(col.darkened(0.10), col.a),
				Vector2(k * going, low), Vector2((k + 1) * going, low), Vector2((k + 1) * going, y), Vector2(k * going, y))
	var foot := Vector3(top.x, top.y - high, top.z) + o * run
	StadiumMesh.solid_quad(solid, top - e, top + e, foot + e, foot - e)
	for s: float in [-1.0, 1.0]:
		StadiumMesh.solid_quad(solid, Vector3(top.x, low, top.z) + e * s, Vector3(foot.x, low, foot.z) + e * s, foot + e * s, top + e * s)
		if rails and high > 0.7:
			rail(top + e * s * 0.96, foot + e * s * 0.96, true, 0.92)


## Steps in front of the first row, down to where they play.
func _front_ways() -> void:
	if _s.base == "deck":
		return
	var since := 2
	for i in _count:
		if not _aisle[i] or _front_open[i] > 0.0:
			continue
		since += 1
		if since < (2 if indoor else 3) or _tunnel(i):
			continue
		var o := -_o[i]
		var z := _lv[i][0]
		var g: float = base_at.call(_f[i] + o * 0.5)
		var high := z - g
		if high < 0.33 or high > 3.4:
			continue
		var run := ceilf(high / STEP) * GOING
		var end := _f[i] + o * (run + 0.7)
		g = base_at.call(_f[i] + o * run)
		high = z - g
		if high > 4.0 or not open.call(end) or not open.call(_f[i] + o * run * 0.5) or not is_free.call(end, 0.6):
			continue
		steps(Vector3(_f[i].x, z, _f[i].y), o, high, run, 1.3, _stone)
		_front_open[i] = 0.68
		since = 0


## Ways in over the back.
func _back_ways() -> void:
	if indoor:
		if _s.base == "bowl" and not _s.get("under", false):
			for i in _count:
				if _aisle[i]:
					_back_open[i] = 0.8
					var z := _lv[i][_n - 1]
					var g: float = base_at.call(_b[i] + _o[i] * 0.6)
					if g - z > 0.24:
						steps(Vector3(_b[i].x, g, _b[i].y), -_o[i], (g - z) * 0.5, 0.3, 1.2, STONE, false, z - 0.1)
		return
	for i: int in bridged:
		_back_open[i] = 0.75
	if _s.base == "deck" or not _s.get("gates", []).is_empty():
		return
	var since := 9
	for i in _count:
		if bridged.has(i):
			since = 0
			continue
		if not _aisle[i]:
			continue
		since += 1
		var z := _lv[i][_n - 1]
		var g: float = base_at.call(_b[i] + _o[i] * 1.0)
		var high := z - g
		if since < (2 if absf(high) < 1.3 else 4) or high > 10.0 or high < -5.0:
			continue
		var top := Vector3(_b[i].x, z, _b[i].y)
		if high >= 0.0:
			var run := ceilf(high / STEP) * GOING
			g = base_at.call(_b[i] + _o[i] * run)
			high = maxf(z - g, 0.0)
			run = ceilf(high / STEP) * GOING
			var ok := true
			for d in range(0, ceili(run + 1.5) + 1, 1):
				ok = ok and is_free.call(_b[i] + _o[i] * (d + 0.5), 0.8)
			if not ok:
				continue
			steps(top, _o[i], high, run, 1.5, _stone if _s.base == "open" else STONE)
		else:
			# The ground behind is higher than the last row: steps down over the seats.
			var deep := _f[i].distance_to(_b[i])
			var x := 0.0
			while x < deep * 0.7 and g - x * 0.80 > z_at(i, 1.0 - x / deep):
				x += 0.1
			if not is_free.call(_b[i] + _o[i] * 1.0, 0.5):
				continue
			steps(Vector3(_b[i].x, g, _b[i].y), -_o[i], x * 0.80, x, 1.3, STONE, true, z_at(i, 1.0 - x / deep) - 0.4)
		_back_open[i] = 0.75
		since = 0


## Stairs that stand free: {"a": foot, "b": head, "w", "z0", "z1", "land": a landing}.
func flight(f: Dictionary, shift: Vector2) -> void:
	var a := Vector2(shift.x + float(f.a[0]), shift.y - float(f.a[1]))
	var b := Vector2(shift.x + float(f.b[0]), shift.y - float(f.b[1]))
	var out := (a - b).normalized()
	var high := float(f.z1) - float(f.z0)
	rest.light = 0.6 if indoor else 1.0
	steps(Vector3(b.x, f.z1, b.y), out, high, a.distance_to(b), f.w, STONE, true, INF)
	if not f.has("land"):
		rest.light = 1.0
		return
	var p := PackedVector2Array()
	for q: Array in f.land:
		p.append(Vector2(shift.x + float(q[0]), shift.y - float(q[1])))
	var z: float = f.z1
	rest.flat(p, z, true, STONE)
	rest.flat(p, z - 0.28, false, DARK.lightened(0.2))
	StadiumMesh.solid_flat(solid, p, z)
	var mid := (p[0] + p[2]) * 0.5
	for k in 4:
		var q0 := p[k]
		var q1 := p[(k + 1) % 4]
		var o := ((q0 + q1) * 0.5 - mid).normalized()
		rest.wall(q0, q1, z - 0.28, z, z - 0.28, z, o, DARK.lightened(0.2))
		if k > 0 and o.dot(out) < 0.5:
			rail(Vector3(q0.x, z, q0.y), Vector3(q1.x, z, q1.y))
	# It stands on a post.
	var foot: float = f.z0
	for q: Vector2 in [p[2].lerp(mid, 0.2), p[3].lerp(mid, 0.2)]:
		rest.at = Transform3D(Basis(), Vector3(q.x, 0, q.y))
		rest.box(-0.16, 0.16, foot - 0.3, z - 0.28, -0.16, 0.16, POST, StadiumMesh.ALL & ~(StadiumMesh.TOP | StadiumMesh.BOTTOM), StadiumMesh.PLAIN)
	rest.at = Transform3D.IDENTITY
	rest.light = 1.0


# ------------------------------------------------------------------ what they stand on

func _legs() -> void:
	for i in _count:
		if i % 2 == 1 and _f[i].distance_to(_f[_prev(i)]) < 3.0:
			continue
		var pts := []
		for t: float in [0.06, 0.38, 0.70, 0.98]:
			var p := at(i, t)
			var g: float = base_at.call(p)
			var top := _under(i, t) + 0.02
			if top - g < 0.25:
				continue
			pts.append([Vector3(p.x, g - 0.2, p.y), Vector3(p.x, top, p.y)])
		for k in pts.size():
			rest.rod(pts[k][0], pts[k][1], 0.06, POST)
			if k > 0 and (pts[k][1] as Vector3).y - (pts[k][0] as Vector3).y > 1.2:
				rest.rod(pts[k][0], pts[k - 1][1], 0.035, POST)
				rest.rod(pts[k - 1][0], pts[k][1], 0.035, POST)
		if not _s.closed and i == _count - 1:
			continue
		# Along the back.
		var j := _next(i)
		var a := at(i, 0.98)
		var b := at(j, 0.98)
		var ga: float = base_at.call(a)
		var gb: float = base_at.call(b)
		if _under(i, 0.98) - ga > 2.4 and i % 2 == 0:
			rest.rod(Vector3(a.x, ga, a.y), Vector3(b.x, _under(j, 0.98), b.y), 0.035, POST)
			rest.rod(Vector3(b.x, gb, b.y), Vector3(a.x, _under(i, 0.98), a.y), 0.035, POST)
	# One can't walk through what is under the lowest rows.
	for i in _secs:
		var j := _next(i)
		for t: float in [0.0, 0.33]:
			var a := at(i, t)
			var b := at(j, t)
			var ua := _under(i, t)
			var ub := _under(j, t)
			var ga: float = base_at.call(a)
			var gb: float = base_at.call(b)
			if maxf(ua - ga, ub - gb) < 2.0 or t == 0.0:
				StadiumMesh.solid_wall(solid, a, b, ga, maxf(ua, ga + 0.05), gb, maxf(ub, gb + 0.05))


func _columns() -> void:
	var col := Color(0.70, 0.68, 0.64, S.CONCRETE_PANEL / 255.0)
	rest.light = 0.55 if indoor else 1.0
	var gates := (_s.get("gates", []) as Array).map(func(g): return int(g[0]))
	for i in range(0, _count, 1 if _f[0].distance_to(_f[1]) > 6.0 else 2):
		if gates.has(i):
			continue
		for t: float in [0.30, 0.86]:
			var p := at(i, t)
			if not column.call(p):
				continue
			var g: float = base_at.call(p)
			var top := _under(i, t) + 0.1
			if top - g < 2.0:
				continue
			var o := _o[i]
			rest.at = Transform3D(Basis(Vector3(-o.y, 0, o.x), Vector3.UP, Vector3(-o.x, 0, -o.y)), Vector3(p.x, 0, p.y))
			rest.box(-0.38, 0.38, g - 0.4, top, -0.38, 0.38, col, StadiumMesh.ALL & ~(StadiumMesh.TOP | StadiumMesh.BOTTOM))
			StadiumMesh.solid_box(solid, rest.at, -0.38, 0.38, g, top, -0.38, 0.38)
	rest.at = Transform3D.IDENTITY
	rest.light = 1.0


func _roof() -> void:
	var top := -INF
	for i in _count:
		top = maxf(top, z_at(i, 1.0))
	var z := maxf(float(_s.roof), top + 2.9)
	var roof := S.tint(look[5], look[6]) if look.size() > 5 else Color(0.50, 0.52, 0.52, S.ROOF_SEAM / 255.0)
	var below := Color(0.72, 0.72, 0.69, S.METAL_DECK / 255.0)
	var edge := Color(front_color, S.METAL_PANEL / 255.0)
	var a := []
	for i in _count:
		var p := at(i, 0.22)
		var q := _b[i] + _o[i] * 0.9
		a.append([Vector3(p.x, z + 0.9, p.y), Vector3(q.x, z, q.y)])
	var thick := Vector3(0, 0.38, 0)
	for i in _secs:
		var j := _next(i)
		var p: Array = [a[i][0], a[j][0], a[j][1], a[i][1]]
		var up: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[1] as Vector3) - p[0]).normalized()
		up = up if up.y > 0.0 else -up
		var l := (p[0] as Vector3).distance_to(p[1])
		var d := (p[0] as Vector3).distance_to(p[3])
		var m := [Vector2.ZERO, Vector2(l, 0), Vector2(l, d), Vector2(0, d)]
		rest.quad(p[0] + thick, p[1] + thick, p[2] + thick, p[3] + thick, up, roof, m[0], m[1], m[2], m[3])
		rest.light = 0.8
		rest.quad(p[0], p[1], p[2], p[3], -up, below, m[0], m[1], m[2], m[3])
		rest.light = 1.0
		var o := _ahead(i)
		var o3 := Vector3(o.x, 0, o.y)
		rest.quad(p[0] - Vector3(0, 0.2, 0), p[1] - Vector3(0, 0.2, 0), p[1] + thick, p[0] + thick, o3, edge, Vector2.ZERO, Vector2(l, 0), Vector2(l, 0.6), Vector2(0, 0.6))
		rest.quad(p[3], p[2], p[2] + thick, p[3] + thick, -o3, edge, Vector2.ZERO, Vector2(l, 0), Vector2(l, 0.4), Vector2(0, 0.4))
		StadiumMesh.solid_quad(solid, p[0] + thick, p[1] + thick, p[2] + thick, p[3] + thick)
	if not _s.closed:
		for i: int in [0, _count - 1]:
			var e := (at(i, 0.5) - at(_next(i) if i == 0 else _prev(i), 0.5)).normalized()
			var p: Array = a[i]
			rest.quad(p[0] - Vector3(0, 0.2, 0), p[1], p[1] + thick, p[0] + thick, Vector3(e.x, 0, e.y), edge, Vector2.ZERO, Vector2(8, 0), Vector2(8, 0.5), Vector2(0, 0.5))
	for i in _count:
		if i % 2 == 1 and _count > 4 and i < _count - 1:
			continue
		for t: float in [0.44, 0.99]:
			var p := at(i, t)
			var y := z + lerpf(0.9, 0.0, (t - 0.22) / 0.78)
			var g := _lv[i][mini(int(t * _n), _n - 1)]
			rest.rod(Vector3(p.x, g, p.y), Vector3(p.x, y, p.y), 0.11, POST, 6)
