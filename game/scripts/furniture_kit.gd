class_name FurnitureKit
extends RefCounted
## Draws furniture out of panels, soft-edged boxes, turned parts and rods, into three meshes for
## a whole house: the furniture itself, its details (handles, taps, glazing bars; not drawn
## from afar) and the soft shadows under it.
##
## A piece is drawn in its own space: x to the right as you stand in front of it, y up, z from
## its back (0) towards you. `at` places that in the tile.
## Safe to use on a worker thread.

enum { LEFT = 1, RIGHT = 2, BOTTOM = 4, TOP = 8, BACK = 16, FRONT = 32, SIDES = 51, ALL = 63 }


class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	## Forget what was drawn since: from is a number of a corner, tri the number of an index.
	func cut(from: int, tri: int) -> void:
		v.resize(from)
		n.resize(from)
		c.resize(from)
		uv.resize(from)
		idx.resize(tri)

	func mesh() -> ArrayMesh:
		if idx.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


var main := Buf.new()
var fine := Buf.new()
var shadow := Buf.new()
var solid := PackedVector3Array()      ## collision triangles
var at := Transform3D.IDENTITY
var shift := Vector2.ZERO              ## moves the texture, so that no two pieces look alike
var _b: Buf = main
static var _soft_idx := _soft_table()
## Things somebody can pick up, see thing(): {"id", "more", "at": Transform3D, "box": AABB in there, "v": where it is in the
## buffers (Props), "n": the how manieth of its piece, "of": which piece of furniture}
var things: Array[Dictionary] = []
var _deep := 0
var _now := {}
var _count := 0                        ## things made so far with this piece


## What is drawn from here to done() is a thing of its own that the player can pick up: `id` is what it is in Items, `more`
## goes into the item. Its own upright and front are those of `at`. A thing within a thing belongs to it.
func thing(id: String, more := {}) -> void:
	_deep += 1
	if _deep == 1:
		_now = {"id": id, "more": more, "at": at, "v": PackedInt32Array([main.v.size(), main.idx.size(), fine.v.size(), fine.idx.size(), shadow.v.size(), solid.size()])}


func done() -> void:
	_deep -= 1
	if _deep > 0:
		return
	var from: PackedInt32Array = _now.v
	var to := PackedInt32Array([main.v.size(), main.idx.size(), fine.v.size(), fine.idx.size(), shadow.v.size(), solid.size()])
	if to[0] == from[0] and to[2] == from[2]:
		return
	_now["n"] = _count
	_count += 1
	if _is_gone(_now, from):
		main.cut(from[0], from[1])
		fine.cut(from[2], from[3])
		shadow.v.resize(from[4])
		shadow.n.resize(from[4])
		shadow.c.resize(from[4])
		shadow.uv.resize(from[4])
		while not shadow.idx.is_empty() and shadow.idx[-1] >= from[4]:
			shadow.idx.resize(shadow.idx.size() - 1)
		solid.resize(from[5])
		return
	var back: Transform3D = (_now.at as Transform3D).affine_inverse()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for part: Array in [[main, 0], [fine, 2]]:
		var v := (part[0] as Buf).v
		for q in range(from[part[1]], to[part[1]]):
			var p := back * v[q]
			lo = lo.min(p)
			hi = hi.max(p)
	_now["box"] = AABB(lo, hi - lo)
	_now.v = from + to
	things.append(_now)


## Did somebody take the thing just drawn before the player came? See Ransack. from: where it begins in the buffers.
func _is_gone(_t: Dictionary, _from: PackedInt32Array) -> bool:
	return false


## Draw into the detail mesh (true) or the main one.
func detail(on: bool) -> void:
	_b = fine if on else main


# ------------------------------------------------------------------ surfaces

func _vert(p: Vector3, nrm: Vector3, col: Color, uv: Vector2) -> void:
	_b.v.append(at * p)
	_b.n.append(at.basis * nrm)
	_b.c.append(col)
	_b.uv.append(uv + shift)


## A flat four-sided face p0-p1-p2-p3 (in order round) that faces `nrm`.
func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, col: Color,
		u0: Vector2, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
	var i := _b.v.size()
	_vert(p0, nrm, col, u0)
	_vert(p1, nrm, col, u1)
	_vert(p2, nrm, col, u2)
	_vert(p3, nrm, col, u3)
	# Godot's front faces run clockwise.
	if (p1 - p0).cross(p2 - p0).dot(nrm) > 0.0:
		_b.idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
	else:
		_b.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


## Upright face at depth z, towards you. up: the grain stands up.
func front(x0: float, x1: float, y0: float, y1: float, z: float, col: Color, up := false) -> void:
	if up:
		quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3.BACK, col,
			Vector2(y0, x0), Vector2(y0, x1), Vector2(y1, x1), Vector2(y1, x0))
	else:
		quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3.BACK, col,
			Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))


## The same with a whole print (one unit of a picture, a stove top) stretched over it.
func print_front(x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	var s := shift
	shift = Vector2.ZERO
	quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3.BACK, col,
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	shift = s


func print_top(x0: float, x1: float, z0: float, z1: float, y: float, col: Color) -> void:
	var s := shift
	shift = Vector2.ZERO
	quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, col,
		Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))
	shift = s


## Level face at height y.
func flat(x0: float, x1: float, z0: float, z1: float, y: float, col: Color, up := true) -> void:
	quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP if up else Vector3.DOWN, col,
		Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1))


## Upright face at x, looking right (or left).
func side(x: float, y0: float, y1: float, z0: float, z1: float, col: Color, right: bool, up := false) -> void:
	var a := Vector2(z0, y0)
	var b := Vector2(z1, y1)
	quad(Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0), Vector3.RIGHT if right else Vector3.LEFT, col,
		Vector2(a.y, a.x) if up else a, Vector2(a.y, b.x) if up else Vector2(b.x, a.y), Vector2(b.y, b.x) if up else b,
		Vector2(b.y, a.x) if up else Vector2(a.x, b.y))


func box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, faces := ALL, up := false) -> void:
	if faces & FRONT:
		front(x0, x1, y0, y1, z1, col, up)
	if faces & BACK:
		var p := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0)]
		if up:
			quad(p[0], p[1], p[2], p[3], Vector3.FORWARD, col, Vector2(y0, x0), Vector2(y0, x1), Vector2(y1, x1), Vector2(y1, x0))
		else:
			quad(p[0], p[1], p[2], p[3], Vector3.FORWARD, col, Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))
	if faces & LEFT:
		side(x0, y0, y1, z0, z1, col, false, up)
	if faces & RIGHT:
		side(x1, y0, y1, z0, z1, col, true, up)
	if faces & TOP:
		flat(x0, x1, z0, z1, y1, col)
	if faces & BOTTOM:
		flat(x0, x1, z0, z1, y0, col, false)


## A box whose edges are rounded off by r: worktops, cushions, appliances. Shaded smoothly, and
## no more vertices than a plain box.
func soft(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, r: float, col: Color) -> void:
	r = minf(r, minf(x1 - x0, minf(y1 - y0, z1 - z0)) * 0.49)
	var i := _b.v.size()
	for k in 8:
		var sx := 1.0 if k & 1 else -1.0
		var sy := 1.0 if k & 2 else -1.0
		var sz := 1.0 if k & 4 else -1.0
		var x := x1 if k & 1 else x0
		var y := y1 if k & 2 else y0
		var z := z1 if k & 4 else z0
		var xi := x - sx * r
		var yi := y - sy * r
		var zi := z - sz * r
		_vert(Vector3(x, yi, zi), Vector3(sx, 0, 0), col, Vector2(x1 + z1 - zi, yi))
		_vert(Vector3(xi, y, zi), Vector3(0, sy, 0), col, Vector2(xi, y1 + z1 - zi))
		_vert(Vector3(xi, yi, z), Vector3(0, 0, sz), col, Vector2(xi, yi))
	for q in _soft_idx:
		_b.idx.append(i + q)


## Triangles of soft(): vertex 3 * corner + axis.
static func _soft_table() -> PackedInt32Array:
	var pos := PackedVector3Array()
	for k in 8:
		var s := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
		for a in 3:
			var p := s * 0.7
			p[a] = s[a]
			pos.append(p)
	var out := PackedInt32Array()
	var tri := func(a: int, b: int, c: int) -> void:
		var nrm := (pos[b] - pos[a]).cross(pos[c] - pos[a])
		if nrm.dot(pos[a] + pos[b] + pos[c]) > 0.0:
			out.append_array([a, c, b])
		else:
			out.append_array([a, b, c])
	for a in 3:
		var b := (a + 1) % 3
		var c := (a + 2) % 3
		for s in 2:
			var k := [s << a, (s << a) | (1 << b), (s << a) | (1 << b) | (1 << c), (s << a) | (1 << c)]
			tri.call(k[0] * 3 + a, k[1] * 3 + a, k[2] * 3 + a)
			tri.call(k[0] * 3 + a, k[2] * 3 + a, k[3] * 3 + a)
			for s2 in 2:
				# Edge between a face on axis a and one on axis b, along c.
				var e: int = (s << a) | (s2 << b)
				var f: int = e | (1 << c)
				tri.call(e * 3 + a, f * 3 + a, f * 3 + b)
				tri.call(e * 3 + a, f * 3 + b, e * 3 + b)
	for k in 8:
		tri.call(k * 3, k * 3 + 1, k * 3 + 2)
	return out


## Four-sided post whose foot and head may differ in size and place: legs.
func post(foot: Vector3, foot_half: Vector2, head: Vector3, head_half: Vector2, col: Color) -> void:
	var f := foot_half
	var h := head_half
	var p := [foot + Vector3(-f.x, 0, -f.y), foot + Vector3(f.x, 0, -f.y), foot + Vector3(f.x, 0, f.y), foot + Vector3(-f.x, 0, f.y),
		head + Vector3(-h.x, 0, -h.y), head + Vector3(h.x, 0, -h.y), head + Vector3(h.x, 0, h.y), head + Vector3(-h.x, 0, h.y)]
	var normals := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
	for q in 4:
		var n := (q + 1) % 4
		quad(p[q], p[n], p[n + 4], p[q + 4], normals[q], col, Vector2(foot.y, 0), Vector2(foot.y, f.x * 2), Vector2(head.y, f.x * 2), Vector2(head.y, 0))


## Something turned: `profile` is a list of (radius, height) from the bottom up. sx, sz stretch it;
## square > 2 makes it a rounded square (a superellipse of that power).
func turned(x: float, z: float, profile: Array, sides: int, col: Color, sx := 1.0, sz := 1.0, square := 2.0) -> void:
	var dirs := PackedVector2Array()
	var outs := PackedVector2Array()
	for k in sides + 1:
		var a := TAU * (k + 0.5) / sides
		var d := Vector2(cos(a), sin(a))
		if square > 2.0:
			var r := pow(pow(absf(d.x), square) + pow(absf(d.y), square), -1.0 / square)
			outs.append(Vector2(signf(d.x) * pow(absf(d.x), square - 1.0), signf(d.y) * pow(absf(d.y), square - 1.0)).normalized())
			d *= r
		else:
			outs.append(d)
		dirs.append(d * Vector2(sx, sz))
	var girth := 0.0
	for p: Vector2 in profile:
		girth = maxf(girth, p.x)
	girth *= TAU * (sx + sz) * 0.5 / sides
	for q in profile.size() - 1:
		var p: Vector2 = profile[q]
		var o: Vector2 = profile[q + 1]
		var slope := Vector2(o.y - p.y, p.x - o.x)
		if slope.length_squared() < 1e-9:
			continue
		slope = slope.normalized()
		var run := p.distance_to(o)
		var level := absf(slope.x) < 0.3
		var i := _b.v.size()
		for k in sides + 1:
			var d := dirs[k]
			var n := Vector3(outs[k].x * slope.x, slope.y, outs[k].y * slope.x)
			if level:
				_vert(Vector3(x + d.x * p.x, p.y, z + d.y * p.x), n, col, d * p.x)
				_vert(Vector3(x + d.x * o.x, o.y, z + d.y * o.x), n, col, d * o.x)
			else:
				_vert(Vector3(x + d.x * p.x, p.y, z + d.y * p.x), n, col, Vector2(k * girth, p.y))
				_vert(Vector3(x + d.x * o.x, o.y, z + d.y * o.x), n, col, Vector2(k * girth, p.y + run))
		for k in sides:
			var a := i + k * 2
			_b.idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])


## A round bar from a to b.
func rod(a: Vector3, b: Vector3, r: float, col: Color, sides := 6) -> void:
	var d := b - a
	var length := d.length()
	if length < 1e-4:
		return
	d /= length
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var i := _b.v.size()
	for k in sides + 1:
		var an := TAU * k / sides
		var n := u * cos(an) + w * sin(an)
		_vert(a + n * r, n, col, Vector2(0, k * r))
		_vert(b + n * r, n, col, Vector2(length, k * r))
	for k in sides:
		var q := i + k * 2
		_b.idx.append_array([q, q + 1, q + 3, q, q + 3, q + 2])


## A bar through several points.
func bar(points: Array, r: float, col: Color, sides := 6) -> void:
	for k in points.size() - 1:
		rod(points[k], points[k + 1], r, col, sides)


## Draw something in a space of its own inside this piece.
func inside(local: Transform3D, draw: Callable) -> void:
	var keep := at
	at = at * local
	draw.call()
	at = keep


# ------------------------------------------------------------------ the rest

## What you bump into.
func bump(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var p := PackedVector3Array()
	for k in 8:
		p.append(at * Vector3(x1 if k & 1 else x0, y1 if k & 2 else y0, z1 if k & 4 else z0))
	for f: Array in [[0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 3, 2], [4, 5, 7, 6]]:
		solid.append_array([p[f[0]], p[f[1]], p[f[2]], p[f[0]], p[f[2]], p[f[3]]])


## A soft shadow on the floor under x0..x1, z0..z1. The colour's alpha is how dark it is.
func shade(x0: float, x1: float, z0: float, z1: float, dark := 0.5, blur := 0.09) -> void:
	var i := shadow.v.size()
	for ring in 2:
		var g := -0.02 if ring == 0 else blur
		for p: Vector3 in [Vector3(x0 - g, 0.014, z0 - g), Vector3(x1 + g, 0.014, z0 - g), Vector3(x1 + g, 0.014, z1 + g), Vector3(x0 - g, 0.014, z1 + g)]:
			shadow.v.append(at * p)
			shadow.n.append(Vector3.UP)
			shadow.c.append(Color(0, 0, 0, dark if ring == 0 else 0.0))
			shadow.uv.append(Vector2.ZERO)
	shadow.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	for k in 4:
		var n := (k + 1) % 4
		shadow.idx.append_array([i + k, i + 4 + k, i + 4 + n, i + k, i + 4 + n, i + n])
