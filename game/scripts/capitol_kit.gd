class_name CapitolKit
extends RefCounted
## Draws the State Capitol: walls with holes in them, moldings that run round corners, columns, arches, domes and
## winding stairs. Everything goes into meshes for capitol.gdshader:
##   COLOR    tint, and in its alpha a surface (Surfaces)
##   UV       meters along and up a surface; on a picture 0 to 1, or more where it repeats
##   UV2      x: 0, or 1 + a picture of CapitolPics; y: how much light gets there, 1 as a rule
##
## Plans are written as Vector2(east, north) in meters from the axis of the dome, heights from the ground floor.
## `at` puts that on the tile. Outlines run counterclockwise seen from above, so that "out" is to the right.
## Safe to use on a worker thread.

const S = preload("res://scripts/surfaces.gd")
const NONE := Vector2(INF, INF)


class Part:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func mesh() -> ArrayMesh:
		if idx.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return out


var main := Part.new()
var fine := Part.new()             ## small things, not drawn from afar
var solid := PackedVector3Array()  ## collision, triangles
var at := Transform3D.IDENTITY
var light := 1.0                   ## goes into UV2.y
var paper := {}                    ## while set, a picture on all that is drawn without one: see hang()
var _p := main


func detail(on: bool) -> void:
	_p = fine if on else main


static func p3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, -p.y)


static func d3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, -p.y)


static func tint(layer: int, r: float, g: float, b: float) -> Color:
	return Color(r, g, b, layer / 255.0)


## A point on a circle; angles run from east to north, in turns of 1.
static func round_(turn: float, r: float) -> Vector2:
	return Vector2(cos(turn * TAU), sin(turn * TAU)) * r


# ------------------------------------------------------------------ faces

## Draw with a picture for now: `wide` meters of it to a repeat, from height `top` down for `high` meters. half: 0 or 1 for the pictures
## that hold two bands, one over the other. On level faces "height" is how far north. Call it without anything to stop.
func hang(pic := -1, wide := 1.0, top := 0.0, high := 1.0, half := -1, from := 0.0) -> void:
	paper = {} if pic < 0 else {"pic": pic, "x": from, "w": wide, "top": top, "h": high, "v": maxi(half, 0) * 0.5 + (0.004 if half >= 0 else 0.0), "part": 1.0 if half < 0 else 0.492}


func _vert(p: Vector3, nrm: Vector3, col: Color, tex: Vector2, pic: int) -> void:
	if pic < 0 and not paper.is_empty():
		pic = paper.pic
		tex = Vector2((tex.x - float(paper.x)) / float(paper.w), float(paper.v) + (float(paper.top) - tex.y) / float(paper.h) * float(paper.part))
	_p.v.append(at * p)
	_p.n.append(at.basis * nrm)
	_p.c.append(col)
	_p.uv.append(tex)
	_p.uv2.append(Vector2(pic + 1, light))


## A flat face p0-p1-p2-p3 (in order round) that faces nrm. pic: -1 for a surface, or a picture.
func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3_: Vector3, nrm: Vector3, col: Color, t0: Vector2, t1: Vector2, t2: Vector2, t3: Vector2, pic := -1, collide := false) -> void:
	var i := _p.v.size()
	_vert(p0, nrm, col, t0, pic)
	_vert(p1, nrm, col, t1, pic)
	_vert(p2, nrm, col, t2, pic)
	_vert(p3_, nrm, col, t3, pic)
	# Godot's front faces run clockwise.
	if (p2 - p0).cross(p3_ - p1).dot(nrm) > 0.0:
		_p.idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
	else:
		_p.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	if collide:
		block4(p0, p1, p2, p3_)


## Only to bump into.
func block4(p0: Vector3, p1: Vector3, p2: Vector3, p3_: Vector3) -> void:
	solid.append_array([at * p0, at * p1, at * p2, at * p0, at * p2, at * p3_])


## Any flat outline (east, north) at height y, facing up or down.
func flat(poly: PackedVector2Array, y: float, up: bool, col: Color, collide := false, holes: Array = []) -> void:
	for part: PackedVector2Array in _without(poly, holes):
		var tri := Geometry2D.triangulate_polygon(part)
		var i := _p.v.size()
		var nrm := Vector3.UP if up else Vector3.DOWN
		for p in part:
			_vert(p3(p, y), nrm, col, p, -1)
		for q in range(0, tri.size(), 3):
			var a := part[tri[q]]
			var b := part[tri[q + 1]]
			var c := part[tri[q + 2]]
			# Counterclockwise from above is clockwise from below.
			if ((b - a).cross(c - a) > 0.0) == up:
				_p.idx.append_array([i + tri[q], i + tri[q + 2], i + tri[q + 1]])
			else:
				_p.idx.append_array([i + tri[q], i + tri[q + 1], i + tri[q + 2]])
			if collide:
				solid.append_array([at * p3(a, y), at * p3(b, y), at * p3(c, y)])


## An outline without what is cut out of it, in pieces that have no holes.
static func _without(poly: PackedVector2Array, holes: Array) -> Array:
	var out := [poly]
	for h: PackedVector2Array in holes:
		var box := Rect2(h[0], Vector2.ZERO)
		for p in h:
			box = box.expand(p)
		var next := []
		for part: PackedVector2Array in out:
			if Geometry2D.intersect_polygons(part, h).is_empty():
				next.append(part)
				continue
			# Cut along the middle of the hole, so that no piece goes all the way round it.
			var x := box.get_center().x
			for s: Array in [[-500.0, x], [x, 500.0]]:
				var half := PackedVector2Array([Vector2(s[0], -500), Vector2(s[1], -500), Vector2(s[1], 500), Vector2(s[0], 500)])
				for a: PackedVector2Array in Geometry2D.intersect_polygons(part, half):
					for b: PackedVector2Array in Geometry2D.clip_polygons(a, h):
						if not Geometry2D.is_polygon_clockwise(b):
							next.append(b)
		out = next
	return out


static func rect(x0: float, x1: float, n0: float, n1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, n0), Vector2(x1, n0), Vector2(x1, n1), Vector2(x0, n1)])


static func circle(r: float, sides: int, c := Vector2.ZERO, first := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in sides:
		out.append(c + round_(first + float(k) / sides, r))
	return out


## An upright face from a to b that looks towards `out`. x0: where its texture starts.
func face(a: Vector2, b: Vector2, y0: float, y1: float, out: Vector2, col: Color, collide := false, x0 := 0.0) -> void:
	if y1 - y0 < 0.002 or a.distance_to(b) < 0.002:
		return
	var x1 := x0 + a.distance_to(b)
	quad(p3(a, y0), p3(b, y0), p3(b, y1), p3(a, y1), d3(out), col, Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1), -1, collide)


## A picture on an upright face; seen from the front it starts at the left. times: how often it repeats sideways and up.
func picture(a: Vector2, b: Vector2, y0: float, y1: float, out: Vector2, pic: int, col := Color.WHITE, times := Vector2.ONE, from := Vector2.ZERO) -> void:
	# Somebody who looks at it has `out` in the face: their right hand is at out turned to the left.
	if (b - a).dot(Vector2(-out.y, out.x)) < 0.0:
		var c := a
		a = b
		b = c
	quad(p3(a, y0), p3(b, y0), p3(b, y1), p3(a, y1), d3(out), col, Vector2(from.x, from.y + times.y), from + times, Vector2(from.x + times.x, from.y), from, pic)


## A picture on a level face, x0..x1 east and n0..n1 north, repeated every `size` meters.
func floor_picture(x0: float, x1: float, n0: float, n1: float, y: float, up: bool, pic: int, size: Vector2, col := Color.WHITE) -> void:
	var c := Vector2(x0 + x1, n0 + n1) * 0.5
	var tex := func(p: Vector2) -> Vector2: return Vector2(0.5, 0.5) + (p - c) / size * Vector2(1.0, -1.0)
	var r := rect(x0, x1, n0, n1)
	quad(p3(r[0], y), p3(r[1], y), p3(r[2], y), p3(r[3], y), Vector3.UP if up else Vector3.DOWN, col, tex.call(r[0]), tex.call(r[1]), tex.call(r[2]), tex.call(r[3]), pic)


# ------------------------------------------------------------------ walls

## Points of an arch from left to right over a hole from x0 to x1 whose crown is at y1: [x, y] each. rise: how high it
## is; half its width makes half a circle, 0 none.
static func arch(x0: float, x1: float, y1: float, rise: float, steps := 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	if rise <= 0.0:
		return PackedVector2Array([Vector2(x0, y1), Vector2(x1, y1)])
	var half := (x1 - x0) * 0.5
	var r := (half * half + rise * rise) / (2.0 * rise)
	var a := asin(minf(half / r, 1.0))
	if rise > half:
		a = PI - a
	for k in steps + 1:
		var t := lerpf(-a, a, float(k) / steps)
		out.append(Vector2((x0 + x1) * 0.5 + r * sin(t), y1 - r + r * cos(t)))
	return out


## A wall from a to b that looks towards `out`, with holes [x0, x1, foot, crown, rise of its arch], x from a.
func wall(a: Vector2, b: Vector2, y0: float, y1: float, out: Vector2, col: Color, holes: Array = [], collide := false) -> void:
	var long := a.distance_to(b)
	if long < 0.01:
		return
	var e := (b - a) / long
	var cuts := [0.0, long]
	var list := []
	for h: Array in holes:
		var x0 := clampf(h[0], 0.0, long)
		var x1 := clampf(h[1], 0.0, long)
		if x1 - x0 < 0.01 or h[2] >= y1 or h[3] <= y0:
			continue
		list.append([maxf(h[2], y0), minf(h[3], y1), x0, x1])
		cuts.append_array([x0, x1])
		if h[4] > 0.0:
			var top := minf(h[3], y1)
			var pts := arch(x0, x1, h[3], h[4])
			for k in pts.size() - 1:
				var p := pts[k]
				var q := pts[k + 1]
				p.y = clampf(p.y, y0, top)
				q.y = clampf(q.y, y0, top)
				if p.y < top or q.y < top:
					quad(p3(a + e * p.x, p.y), p3(a + e * q.x, q.y), p3(a + e * q.x, top), p3(a + e * p.x, top), d3(out), col, p, q, Vector2(q.x, top), Vector2(p.x, top), -1, collide)
	cuts.sort()
	list.sort()
	# Upright strips from hole to hole; in each of them what is left between the holes, which may stand over one another.
	var x := 0.0
	for c: float in cuts:
		if c - x < 0.005:
			continue
		var mid := (x + c) * 0.5
		var y := y0
		for h: Array in list:
			if h[2] < mid and h[3] > mid:
				if h[0] - y > 0.001:
					face(a + e * x, a + e * c, y, h[0], out, col, collide, x)
				y = maxf(y, h[1])
		if y1 - y > 0.001:
			face(a + e * x, a + e * c, y, y1, out, col, collide, x)
		x = c


## What is seen of a wall's thickness in a hole of wall(): the sides, the top and the sill, `deep` meters inwards from `from`.
func reveal(a: Vector2, b: Vector2, out: Vector2, h: Array, from: float, deep: float, col: Color, collide := false, sill := true) -> void:
	var e := (b - a).normalized()
	var o0 := a - out * from
	var o1 := a - out * (from + deep)
	var pts := arch(h[0], h[1], h[3], h[4])
	var chain := PackedVector2Array([Vector2(h[0], h[2])])
	chain.append_array(pts)
	chain.append(Vector2(h[1], h[2]))
	if sill:
		chain.append(chain[0])
	var mid := Vector2((h[0] + h[1]) * 0.5, (h[2] + h[3]) * 0.5)
	var run := 0.0
	for k in chain.size() - 1:
		var p := chain[k]
		var q := chain[k + 1]
		var l := p.distance_to(q)
		if l < 0.001:
			continue
		var side := (q - p).orthogonal() / l
		if side.dot(mid - (p + q) * 0.5) < 0.0:
			side = -side
		var nrm := d3(e * side.x) + Vector3.UP * side.y
		quad(p3(o0 + e * p.x, p.y), p3(o0 + e * q.x, q.y), p3(o1 + e * q.x, q.y), p3(o1 + e * p.x, p.y), nrm, col, Vector2(0, run), Vector2(0, run + l), Vector2(deep, run + l), Vector2(deep, run), -1, collide)
		run += l


## A band round a hole, `wide` meters and `proud` of the wall: an archivolt or an architrave.
func trim(a: Vector2, b: Vector2, out: Vector2, h: Array, wide: float, proud: float, col: Color, steps := 10) -> void:
	var e := (b - a).normalized()
	var in_ := PackedVector2Array([Vector2(h[0], h[2])])
	in_.append_array(arch(h[0], h[1], h[3], h[4], steps))
	in_.append(Vector2(h[1], h[2]))
	var outer := PackedVector2Array([Vector2(h[0] - wide, h[2])])
	outer.append_array(arch(float(h[0]) - wide, float(h[1]) + wide, float(h[3]) + wide, float(h[4]) + (wide if h[4] > 0.0 else 0.0), steps))
	outer.append(Vector2(h[1] + wide, h[2]))
	var o := a + out * proud
	var n3 := d3(out)
	for k in in_.size() - 1:
		var p := [in_[k], in_[k + 1], outer[k + 1], outer[k]]
		var c := p.map(func(x): return p3(o + e * x.x, x.y))
		quad(c[0], c[1], c[2], c[3], n3, col, p[0], p[1], p[2], p[3])
		for s: Array in [[in_, -1.0], [outer, 1.0]]:
			var x: Vector2 = s[0][k]
			var y: Vector2 = s[0][k + 1]
			var side := (y - x).orthogonal().normalized()
			# in_ runs from the left foot over the top to the right one: to its left is outside.
			if side.dot((x + y) * 0.5 - Vector2((h[0] + h[1]) * 0.5, h[2])) * float(s[1]) < 0.0:
				side = -side
			quad(p3(o + e * x.x, x.y), p3(o + e * y.x, y.y), p3(o - out * proud + e * y.x, y.y), p3(o - out * proud + e * x.x, x.y), d3(e * side.x) + Vector3.UP * side.y, col,
				Vector2(0, 0), Vector2(x.distance_to(y), 0), Vector2(x.distance_to(y), proud), Vector2(0, proud))


## A box: a rect of the plan turned so that x runs along e, from height y0 to y1. c: its middle.
func box(c: Vector2, e: Vector2, wide: float, deep: float, y0: float, y1: float, col: Color, collide := false, bottom := false) -> void:
	var s := e.orthogonal()
	var p := [c - e * wide * 0.5 - s * deep * 0.5, c + e * wide * 0.5 - s * deep * 0.5, c + e * wide * 0.5 + s * deep * 0.5, c - e * wide * 0.5 + s * deep * 0.5]
	for k in 4:
		var a: Vector2 = p[k]
		var b: Vector2 = p[(k + 1) % 4]
		var out := ((a + b) * 0.5 - c).normalized()
		face(a, b, y0, y1, out, col, collide)
	quad(p3(p[0], y1), p3(p[1], y1), p3(p[2], y1), p3(p[3], y1), Vector3.UP, col, Vector2.ZERO, Vector2(wide, 0), Vector2(wide, deep), Vector2(0, deep), -1, collide)
	if bottom:
		quad(p3(p[0], y0), p3(p[1], y0), p3(p[2], y0), p3(p[3], y0), Vector3.DOWN, col, Vector2.ZERO, Vector2(wide, 0), Vector2(wide, deep), Vector2(0, deep), -1, collide)


## A molding along a path. prof: from the bottom up, [how far out, height] each. The path has "out" on its right.
func sweep(path: PackedVector2Array, closed: bool, prof: Array, col: Color, collide := false, ends := false) -> void:
	var n := path.size()
	var miter := PackedVector2Array()
	for k in n:
		var a := path[k - 1] if k > 0 else (path[n - 1] if closed else path[0])
		var b := path[(k + 1) % n] if k < n - 1 or closed else path[k]
		var o0 := _right(a, path[k]) if a != path[k] else _right(path[k], b)
		var o1 := _right(path[k], b) if b != path[k] else o0
		miter.append((o0 + o1) / maxf(1.0 + o0.dot(o1), 0.2))
	var along := 0.0
	for k in (n if closed else n - 1):
		var a := path[k]
		var b := path[(k + 1) % n]
		var ma := miter[k]
		var mb := miter[(k + 1) % n]
		var out := _right(a, b)
		var l := a.distance_to(b)
		var run := 0.0
		for q in prof.size() - 1:
			var p: Vector2 = prof[q]
			var r: Vector2 = prof[q + 1]
			var d := r - p
			var step := d.length()
			if step < 0.0005:
				continue
			var nrm := (d3(out) * d.y + Vector3.UP * -d.x) / step
			quad(p3(a + ma * p.x, p.y), p3(b + mb * p.x, p.y), p3(b + mb * r.x, r.y), p3(a + ma * r.x, r.y), nrm, col,
				Vector2(along + ma.dot(b - a) / l * p.x, run), Vector2(along + l + mb.dot(b - a) / l * p.x, run), Vector2(along + l + mb.dot(b - a) / l * r.x, run + step), Vector2(along + ma.dot(b - a) / l * r.x, run + step), -1, collide)
			run += step
		along += l
	if ends and not closed:
		for s: Array in [[path[0], (path[0] - path[1]).normalized(), miter[0]], [path[n - 1], (path[n - 1] - path[n - 2]).normalized(), miter[n - 1]]]:
			for q in prof.size() - 1:
				var p: Vector2 = prof[q]
				var r: Vector2 = prof[q + 1]
				if absf(r.y - p.y) > 0.001:
					quad(p3(s[0], p.y), p3(s[0] + s[2] * p.x, p.y), p3(s[0] + s[2] * r.x, r.y), p3(s[0], r.y), d3(s[1]), col, Vector2(0, p.y), p, r, Vector2(0, r.y))


static func _right(a: Vector2, b: Vector2) -> Vector2:
	var e := (b - a).normalized()
	return Vector2(e.y, -e.x)


# ------------------------------------------------------------------ round things

## Something round about c: prof is a list of Vector2(radius, height) from the bottom up. from, to: how much of the round, in
## turns. inside: seen from within. pic with times: a picture round it. smooth: the profile is one curve.
func turned(c: Vector2, prof: Array, sides: int, col: Color, inside := false, from := 0.0, to := 1.0, collide := false, smooth := false, pic := -1, times := Vector2.ONE) -> void:
	var sign_ := -1.0 if inside else 1.0
	var slopes := []
	for q in prof.size() - 1:
		var d: Vector2 = prof[q + 1] - prof[q]
		slopes.append(Vector2(d.y, -d.x).normalized())
	var run := 0.0
	var total := 0.0
	var girth := 0.0
	for q in prof.size():
		girth = maxf(girth, prof[q].x)
		if q > 0:
			total += prof[q].distance_to(prof[q - 1])
	girth *= TAU * (to - from)
	for q in prof.size() - 1:
		var p: Vector2 = prof[q]
		var r: Vector2 = prof[q + 1]
		var step := p.distance_to(r)
		if step < 0.0005:
			continue
		var s0: Vector2 = slopes[q]
		var s1: Vector2 = slopes[q]
		if smooth:
			s0 = (s0 + slopes[maxi(q - 1, 0)]).normalized()
			s1 = (s1 + slopes[mini(q + 1, slopes.size() - 1)]).normalized()
		var level := absf(slopes[q].x) < 0.25 and pic < 0
		var i := _p.v.size()
		for k in sides + 1:
			var f := float(k) / sides
			var way := round_(lerpf(from, to, f), 1.0)
			var t0 := Vector2(f * girth, p.y if absf(slopes[q].y) < 0.25 else run)
			var t1 := Vector2(f * girth, r.y if absf(slopes[q].y) < 0.25 else run + step)
			if level:
				t0 = way * p.x
				t1 = way * r.x
			elif pic >= 0:
				var g := (1.0 - f) if inside else f
				t0 = Vector2(g * times.x, (1.0 - run / total) * times.y)
				t1 = Vector2(g * times.x, (1.0 - (run + step) / total) * times.y)
			_vert(p3(c + way * p.x, p.y), (d3(way) * s0.x + Vector3.UP * s0.y) * sign_, col, t0, pic)
			_vert(p3(c + way * r.x, r.y), (d3(way) * s1.x + Vector3.UP * s1.y) * sign_, col, t1, pic)
		for k in sides:
			var a := i + k * 2
			if inside:
				_p.idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])
			else:
				_p.idx.append_array([a, a + 3, a + 2, a, a + 1, a + 3])
			if collide:
				solid.append_array([_p.v[a], _p.v[a + 2], _p.v[a + 3], _p.v[a], _p.v[a + 3], _p.v[a + 1]])
		run += step


## A level ring between two radii.
func ring(c: Vector2, r0: float, r1: float, y: float, up: bool, sides: int, col: Color, collide := false, from := 0.0, to := 1.0) -> void:
	turned(c, [Vector2(r1, y), Vector2(r0, y)] if up else [Vector2(r0, y), Vector2(r1, y)], sides, col, false, from, to, collide)


## A round wall with holes [turn of its middle, width in meters, foot, crown, rise], seen from inside or outside.
func round_wall(c: Vector2, r: float, y0: float, y1: float, inside: bool, sides: int, col: Color, holes: Array = [], collide := false) -> void:
	# As many flat walls, so that holes are easy; the normals are round.
	var cuts := []
	for h: Array in holes:
		if h[2] >= y1 or h[3] <= y0:
			continue
		var half := asin(minf(float(h[1]) * 0.5 / r, 1.0)) / TAU
		cuts.append([fposmod(float(h[0]) - half, 1.0), half * 2.0, h])
	cuts.sort_custom(func(a, b): return a[0] < b[0])
	if cuts.is_empty():
		turned(c, [Vector2(r, y0), Vector2(r, y1)], sides, col, inside, 0.0, 1.0, collide)
		return
	for k in cuts.size():
		var a: Array = cuts[k]
		var b: Array = cuts[(k + 1) % cuts.size()]
		var from: float = a[0] + a[1]
		var to: float = b[0] + (1.0 if k == cuts.size() - 1 else 0.0)
		if to > from + 0.0005:
			turned(c, [Vector2(r, y0), Vector2(r, y1)], maxi(1, ceili((to - from) * sides)), col, inside, from, to, collide)
		# The strip with the hole, round as well.
		var h: Array = a[2]
		var steps := 10 if h[4] > 0.0 else maxi(2, ceili(a[1] * sides))
		var wide: float = h[1]
		var pts := arch(0.0, wide, h[3], h[4], steps)
		if h[4] <= 0.0:
			pts = PackedVector2Array()
			for q in steps + 1:
				pts.append(Vector2(wide * q / steps, h[3]))
		for q in pts.size() - 1:
			var t0: float = h[0] + asin(clampf((pts[q].x - wide * 0.5) / r, -1.0, 1.0)) / TAU
			var t1: float = h[0] + asin(clampf((pts[q + 1].x - wide * 0.5) / r, -1.0, 1.0)) / TAU
			for s: Array in [[y0, y0, h[2], h[2]], [maxf(pts[q].y, y0), maxf(pts[q + 1].y, y0), y1, y1]]:
				if maxf(s[2] - s[0], s[3] - s[1]) < 0.005:
					continue
				var w0 := round_(t0, 1.0)
				var w1 := round_(t1, 1.0)
				var i := _p.v.size()
				var sg := -1.0 if inside else 1.0
				var g0 := fposmod(t0, 1.0) * TAU * r
				var g1 := g0 + (t1 - t0) * TAU * r
				_vert(p3(c + w0 * r, s[0]), d3(w0) * sg, col, Vector2(g0, s[0]), -1)
				_vert(p3(c + w1 * r, s[1]), d3(w1) * sg, col, Vector2(g1, s[1]), -1)
				_vert(p3(c + w1 * r, s[3]), d3(w1) * sg, col, Vector2(g1, s[3]), -1)
				_vert(p3(c + w0 * r, s[2]), d3(w0) * sg, col, Vector2(g0, s[2]), -1)
				if inside:
					_p.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
				else:
					_p.idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
				if collide:
					solid.append_array([_p.v[i], _p.v[i + 1], _p.v[i + 2], _p.v[i], _p.v[i + 2], _p.v[i + 3]])


## Winding stairs about c. steps_: a list of [turn, height, inner radius, outer radius]: between two of them it climbs evenly, or is
## a landing if they are equally high. rise: of a step. Drawn as steps, walked on as a slope.
func winding(c: Vector2, path: Array, col: Color, under: Color, rise := 0.18, thick := 0.16) -> void:
	for q in path.size() - 1:
		var a: Array = path[q]
		var b: Array = path[q + 1]
		var n := maxi(1, roundi((float(b[1]) - float(a[1])) / rise))
		if is_equal_approx(a[1], b[1]):
			n = maxi(1, ceili(absf(float(b[0]) - float(a[0])) * 40.0))
		var up: float = (float(b[1]) - float(a[1])) / n
		for k in n:
			var f0 := float(k) / n
			var f1 := float(k + 1) / n
			var t0 := lerpf(a[0], b[0], f0)
			var t1 := lerpf(a[0], b[0], f1)
			var p := [c + round_(t0, lerpf(a[2], b[2], f0)), c + round_(t0, lerpf(a[3], b[3], f0)), c + round_(t1, lerpf(a[3], b[3], f1)), c + round_(t1, lerpf(a[2], b[2], f1))]
			var y: float = float(a[1]) + up * (k + 1)
			var low: float = y - up - thick
			quad(p3(p[0], y), p3(p[1], y), p3(p[2], y), p3(p[3], y), Vector3.UP, col, p[0], p[1], p[2], p[3])
			var back := (p[0] - p[3]) as Vector2
			if up > 0.001:
				var nrm := (p[1] - p[0]).orthogonal().normalized() as Vector2
				face(p[0], p[1], y - up, y, nrm if nrm.dot(back) > 0.0 else -nrm, col)
			quad(p3(p[0], low), p3(p[1], low), p3(p[2], low + up), p3(p[3], low + up), Vector3.DOWN, under, p[0], p[1], p[2], p[3])
			for s: Array in [[0, 3, -1.0], [1, 2, 1.0]]:
				var x: Vector2 = p[s[0]]
				var z: Vector2 = p[s[1]]
				var out := ((x + z) * 0.5 - c).normalized() * float(s[2])
				quad(p3(x, low), p3(z, low + up), p3(z, y), p3(x, y), d3(out), col, Vector2(0, low), Vector2(x.distance_to(z), low + up), Vector2(x.distance_to(z), y), Vector2(0, y))
			# To walk on: a slope. Near the post it is steep, so it is cut finely, or half of every step would be too steep to climb.
			var s0: float = y - up
			var tight := float(a[2]) < 1.0
			var deep := maxi(1, ceili(absf(t1 - t0) * 60.0)) if tight else 1
			var strips := [0.0, 0.2, 0.45, 1.0] if tight else [0.0, 1.0]
			for m in deep:
				var g0 := lerpf(f0, f1, float(m) / deep)
				var g1 := lerpf(f0, f1, float(m + 1) / deep)
				var h0 := lerpf(s0, y, float(m) / deep)
				var h1 := lerpf(s0, y, float(m + 1) / deep)
				var from := round_(lerpf(a[0], b[0], g0), 1.0)
				var to := round_(lerpf(a[0], b[0], g1), 1.0)
				for r in strips.size() - 1:
					var i0 := lerpf(lerpf(a[2], b[2], g0), lerpf(a[3], b[3], g0), strips[r])
					var o0 := lerpf(lerpf(a[2], b[2], g0), lerpf(a[3], b[3], g0), strips[r + 1])
					var i1 := lerpf(lerpf(a[2], b[2], g1), lerpf(a[3], b[3], g1), strips[r])
					var o1 := lerpf(lerpf(a[2], b[2], g1), lerpf(a[3], b[3], g1), strips[r + 1])
					block4(p3(c + from * i0, h0), p3(c + from * o0, h0), p3(c + to * o1, h1), p3(c + to * i1, h1))
	# Nobody can squeeze up to the post, where it is too steep.
	if float(path[0][2]) < 0.3:
		for k in 8:
			var e0 := c + round_(k / 8.0, 0.27)
			var e1 := c + round_((k + 1) / 8.0, 0.27)
			block4(p3(e0, path[0][1]), p3(e1, path[0][1]), p3(e1, float(path[-1][1]) + 1.0), p3(e0, float(path[-1][1]) + 1.0))


## A round bar.
func rod(a: Vector3, b: Vector3, r: float, col: Color, sides := 6) -> void:
	var d := b - a
	var long := d.length()
	if long < 0.0001:
		return
	d /= long
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var i := _p.v.size()
	for k in sides + 1:
		var t := TAU * k / sides
		var nrm := u * cos(t) + w * sin(t)
		_vert(a + nrm * r, nrm, col, Vector2(0, k * r), -1)
		_vert(b + nrm * r, nrm, col, Vector2(long, k * r), -1)
	for k in sides:
		var q := i + k * 2
		_p.idx.append_array([q, q + 1, q + 3, q, q + 3, q + 2])


# ------------------------------------------------------------------ what classical buildings are made of

## A column with its base and capital. order: "tuscan", "ionic", "corinthian" or "composite".
func column(c: Vector2, y0: float, y1: float, r: float, order: String, col: Color, cap: Color, sides := 14, collide := true) -> void:
	var base := r * 0.9
	var high: float = {"tuscan": 0.9, "ionic": 1.0, "corinthian": 2.3, "composite": 2.3}[order] * r
	box(c, Vector2.RIGHT, r * 2.7, r * 2.7, y0, y0 + base * 0.38, cap)
	turned(c, [Vector2(r * 1.34, y0 + base * 0.38), Vector2(r * 1.34, y0 + base * 0.62), Vector2(r * 1.10, y0 + base * 0.70), Vector2(r * 1.18, y0 + base * 0.88), Vector2(r, y0 + base)], sides, cap)
	# A shaft swells a little and is thinner at the top.
	turned(c, [Vector2(r, y0 + base), Vector2(r * 0.99, lerpf(y0, y1, 0.40)), Vector2(r * 0.94, lerpf(y0, y1, 0.68)), Vector2(r * 0.86, y1 - high)], sides, col, false, 0.0, 1.0, false, true)
	capital(c, Vector2.RIGHT, y1 - high, y1, r * 0.86, order, cap, sides)
	if collide:
		var o := circle(r * 1.05, 8, c, 1.0 / 16.0)
		for k in 8:
			block4(p3(o[k], y0), p3(o[(k + 1) % 8], y0), p3(o[(k + 1) % 8], y1), p3(o[k], y1))


func capital(c: Vector2, e: Vector2, y0: float, y1: float, r: float, order: String, col: Color, sides := 14) -> void:
	var h := y1 - y0
	match order:
		"tuscan":
			turned(c, [Vector2(r, y0), Vector2(r * 1.10, y0 + h * 0.06), Vector2(r * 1.10, y0 + h * 0.16), Vector2(r, y0 + h * 0.20), Vector2(r, y0 + h * 0.40), Vector2(r * 1.32, y0 + h * 0.68)], sides, col)
			box(c, e, r * 2.9, r * 2.9, y0 + h * 0.68, y1, col, false, true)
		"ionic":
			turned(c, [Vector2(r, y0), Vector2(r * 1.10, y0 + h * 0.08), Vector2(r * 1.04, y0 + h * 0.18), Vector2(r * 1.24, y0 + h * 0.62)], sides, col)
			# Volutes: a roll on either side.
			var s := e.orthogonal()
			for q: float in [-1.0, 1.0]:
				var m := c + e * q * r * 1.24
				rod(p3(m - s * r * 1.22, y0 + h * 0.46), p3(m + s * r * 1.22, y0 + h * 0.46), h * 0.34, col, 10)
				for z: float in [-1.0, 1.0]:
					_disc(m + s * z * r * 1.221, s * z, y0 + h * 0.46, h * 0.34, col, 10)
			box(c, e, r * 2.9, r * 2.5, y0 + h * 0.76, y1, col, false, true)
		_:
			# A bell with two rows of leaves that curl over, and corners that reach out under the slab.
			turned(c, [Vector2(r * 1.06, y0), Vector2(r * 1.06, y0 + h * 0.05), Vector2(r, y0 + h * 0.07), Vector2(r * 1.02, y0 + h * 0.45), Vector2(r * 1.22, y0 + h * 0.86)], sides, col)
			for row in 2:
				var foot := y0 + h * (0.07 + row * 0.24)
				var tip := foot + h * 0.34
				for k in 8:
					var w := round_((k + row * 0.5) / 8.0, 1.0)
					var s := w.orthogonal() * r * 0.30
					var b := c + w * r * (1.04 + row * 0.04)
					var t := c + w * r * (1.20 + row * 0.10)
					quad(p3(b - s, foot), p3(b + s, foot), p3(t + s * 0.8, tip), p3(t - s * 0.8, tip), d3(w) * 0.95 + Vector3.UP * -0.3, col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.3), Vector2(0, 0.3))
					quad(p3(t - s * 0.8, tip), p3(t + s * 0.8, tip), p3(t + w * r * 0.20 + s * 0.4, tip - h * 0.07), p3(t + w * r * 0.20 - s * 0.4, tip - h * 0.07), d3(w) * 0.4 + Vector3.UP * 0.9, col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
			for k in 4:
				var w := (e * (1.0 if k in [0, 1] else -1.0) + e.orthogonal() * (1.0 if k in [1, 2] else -1.0)) / sqrt(2.0)
				rod(p3(c + w * r * 1.10, y0 + h * 0.58), p3(c + w * r * 1.80, y1 - h * 0.17), r * 0.15, col, 5)
			box(c, e, r * 2.75, r * 2.75, y1 - h * 0.13, y1, col, false, true)


func _disc(c: Vector2, out: Vector2, y: float, r: float, col: Color, sides: int) -> void:
	var s := out.orthogonal()
	var i := _p.v.size()
	_vert(p3(c, y), d3(out), col, Vector2.ZERO, -1)
	for k in sides + 1:
		var t := TAU * k / sides
		_vert(p3(c + s * cos(t) * r, y + sin(t) * r), d3(out), col, Vector2(cos(t), sin(t)) * r, -1)
	for k in sides:
		_tri(i, i + 1 + k, i + 2 + k, d3(out))


func _tri(a: int, b: int, c: int, nrm: Vector3) -> void:
	if (_p.v[b] - _p.v[a]).cross(_p.v[c] - _p.v[a]).dot(at.basis * nrm) > 0.0:
		_p.idx.append_array([a, c, b])
	else:
		_p.idx.append_array([a, b, c])


## Any three points.
func tri(a: Vector3, b: Vector3, c: Vector3, nrm: Vector3, col: Color, ta: Vector2, tb: Vector2, tc: Vector2, pic := -1) -> void:
	var i := _p.v.size()
	_vert(a, nrm, col, ta, pic)
	_vert(b, nrm, col, tb, pic)
	_vert(c, nrm, col, tc, pic)
	_tri(i, i + 1, i + 2, nrm)


## A flat column on a wall: p is its middle in the wall's face.
func pilaster(p: Vector2, out: Vector2, y0: float, y1: float, wide: float, proud: float, order: String, col: Color, cap: Color) -> void:
	var e := out.orthogonal()
	var c := p + out * proud * 0.5
	var r := wide * 0.5
	var high: float = {"tuscan": 0.55, "ionic": 0.75, "corinthian": 1.3, "composite": 1.3}[order] * wide
	box(c + out * 0.03, e, wide * 1.24, proud + 0.06, y0, y0 + wide * 0.30, cap)
	box(c + out * 0.015, e, wide * 1.12, proud + 0.03, y0 + wide * 0.30, y0 + wide * 0.45, cap)
	box(c, e, wide, proud, y0 + wide * 0.45, y1 - high, col)
	match order:
		"tuscan":
			box(c + out * 0.02, e, wide * 1.08, proud + 0.04, y1 - high, y1 - high * 0.80, cap, false, true)
			box(c, e, wide, proud, y1 - high * 0.80, y1 - high * 0.35, cap)
			box(c + out * 0.05, e, wide * 1.26, proud + 0.10, y1 - high * 0.35, y1, cap, false, true)
		"ionic":
			box(c, e, wide, proud, y1 - high, y1 - high * 0.45, cap)
			for q: float in [-1.0, 1.0]:
				var m := p + e * q * r * 1.02
				rod(p3(m, y1 - high * 0.48), p3(m + out * (proud + 0.07), y1 - high * 0.48), high * 0.32, cap, 9)
				_disc(m + out * (proud + 0.071), out, y1 - high * 0.48, high * 0.32, cap, 9)
			box(c + out * 0.05, e, wide * 1.30, proud + 0.10, y1 - high * 0.22, y1, cap, false, true)
		_:
			box(c + out * 0.02, e, wide * 1.06, proud + 0.04, y1 - high, y1 - high * 0.95, cap, false, true)
			box(c, e, wide, proud, y1 - high * 0.95, y1 - high * 0.12, cap)
			for row in 2:
				var foot := y1 - high * (0.94 - row * 0.32)
				var tip := foot + high * 0.40
				for k in 3 - row:
					var x := (k - (2 - row) * 0.5) * wide * 0.34
					var b := p + e * x + out * (proud + 0.01)
					var t := b + out * wide * (0.10 + row * 0.05)
					var s := e * wide * 0.15
					quad(p3(b - s, foot), p3(b + s, foot), p3(t + s * 0.8, tip), p3(t - s * 0.8, tip), d3(out) * 0.95 + Vector3.UP * -0.3, cap, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.3), Vector2(0, 0.3))
					quad(p3(t - s * 0.8, tip), p3(t + s * 0.8, tip), p3(t + out * wide * 0.09 + s * 0.4, tip - high * 0.06), p3(t + out * wide * 0.09 - s * 0.4, tip - high * 0.06), d3(out) * 0.4 + Vector3.UP * 0.9, cap, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
			for q: float in [-1.0, 1.0]:
				rod(p3(p + e * q * r * 0.72 + out * proud, y1 - high * 0.45), p3(p + e * q * r * 1.18 + out * (proud + wide * 0.18), y1 - high * 0.16), wide * 0.075, cap, 5)
			box(c + out * 0.05, e, wide * 1.30, proud + 0.10, y1 - high * 0.12, y1, cap, false, true)


## A baluster: a turned little post.
func baluster(c: Vector2, y0: float, y1: float, r: float, col: Color, sides := 6) -> void:
	var h := y1 - y0
	turned(c, [Vector2(r * 0.62, y0), Vector2(r * 0.62, y0 + h * 0.10), Vector2(r, y0 + h * 0.30), Vector2(r * 0.40, y0 + h * 0.66), Vector2(r * 0.40, y0 + h * 0.86), Vector2(r * 0.66, y1)], sides, col, false, 0.0, 1.0, false, true)


## A balustrade along a path: base, rail, posts, and balusters every `step` meters (those are fine details). gaps: stretches [from, to]
## of the path, in meters, that stay open.
func balustrade(path: PackedVector2Array, closed: bool, y: float, high: float, thick: float, col: Color, post_every := 3.2, step := 0.34, posts := true) -> void:
	var half := thick * 0.5
	for k in (path.size() if closed else path.size() - 1):
		var a := path[k]
		var b := path[(k + 1) % path.size()]
		var l := a.distance_to(b)
		if l < 0.1:
			continue
		var e := (b - a) / l
		var m := (a + b) * 0.5
		box(m, e, l, thick * 1.05, y, y + high * 0.16, col)
		box(m, e, l, thick * 1.15, y + high * 0.86, y + high, col, false, true)
		for s: float in [-half, half]:
			var o := e.orthogonal() * s
			block4(p3(a + o, y), p3(b + o, y), p3(b + o, y + high), p3(a + o, y + high))
		block4(p3(a - e.orthogonal() * half, y + high), p3(b - e.orthogonal() * half, y + high), p3(b + e.orthogonal() * half, y + high), p3(a + e.orthogonal() * half, y + high))
		var bays := maxi(1, roundi(l / post_every))
		for q in bays + 1:
			if posts and not (q == bays and (closed or k < path.size() - 2)):
				box(a + e * l * q / bays, e, thick * 1.45, thick * 1.45, y, y + high * 1.05, col)
		detail(true)
		for q in bays:
			var x0 := l * q / bays + (thick * 0.72 if posts else 0.0)
			var x1 := l * (q + 1) / bays - (thick * 0.72 if posts else 0.0)
			var n := maxi(1, roundi((x1 - x0) / step))
			for i in n:
				baluster(a + e * lerpf(x0, x1, (i + 0.5) / n), y + high * 0.16, y + high * 0.86, thick * 0.30, col, 5)
		detail(false)
