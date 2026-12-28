class_name StadiumMesh
extends RefCounted
## Collects what stadiums are built of, for stadium.gdshader: COLOR = tint and surface (surfaces.gd), UV in meters,
## UV2.x = MODE, UV2.y = how light it is there. And, apart from that, what one can bump into. Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")

enum {SURFACE, PLAIN, BACK, SEAT, SLOPE, TURF}     ## UV2.x: textured, one colour, backs of chairs (UV.y from 0 to 1), their seats, rows of seats from afar

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()
var light := 1.0
var at := Transform3D.IDENTITY      ## for box(), rod() and face()


func is_empty() -> bool:
	return idx.is_empty()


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
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Four corners in order round it, seen from where nrm points.
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nrm: Vector3, col: Color, ua: Vector2, ub: Vector2, ud: Vector2, ue: Vector2, mode := 0.0) -> void:
	var i := v.size()
	v.append(a)
	v.append(b)
	v.append(d)
	v.append(e)
	var more := Vector2(mode, light)
	for q in 4:
		n.append(nrm)
		c.append(col)
		uv2.append(more)
	uv.append(ua)
	uv.append(ub)
	uv.append(ud)
	uv.append(ue)
	if (d - a).cross(b - a).dot(nrm) + (e - a).cross(d - a).dot(nrm) >= 0.0:
		idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	else:
		idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])


## An upright wall from a to b, from the heights a0 and b0 up to a1 and b1, seen from `out`.
func wall(a: Vector2, b: Vector2, a0: float, a1: float, b0: float, b1: float, out: Vector2, col: Color, mode := 0.0, along := 0.0) -> void:
	var long_ := a.distance_to(b)
	if long_ < 0.004 or (a1 - a0 < 0.004 and b1 - b0 < 0.004):
		return
	quad(Vector3(a.x, a0, a.y), Vector3(b.x, b0, b.y), Vector3(b.x, b1, b.y), Vector3(a.x, a1, a.y), Vector3(out.x, 0, out.y), col,
		Vector2(along, a0), Vector2(along + long_, b0), Vector2(along + long_, b1), Vector2(along, a1), mode)


## A level floor (up) or ceiling.
func flat(ring: PackedVector2Array, z: float, up: bool, col: Color, mode := 0.0) -> void:
	var tri := InteriorBuilder.triangles(ring)
	var i := v.size()
	var more := Vector2(mode, light)
	for p in ring:
		v.append(Vector3(p.x, z, p.y))
		n.append(Vector3.UP if up else Vector3.DOWN)
		c.append(col)
		uv.append(p)
		uv2.append(more)
	for q in range(0, tri.size(), 3):
		MapTileBuilder._add_tri(idx, v, i + tri[q], i + tri[q + 1], i + tri[q + 2], Vector3.UP if up else Vector3.DOWN)


const LEFT := 1
const RIGHT := 2
const BOTTOM := 4
const TOP := 8
const BACK_ := 16
const FRONT := 32
const ALL := 63


## A box in the coordinates of `at`: x to the right, y up, z toward whoever looks at it.
func box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, sides := ALL, mode := 0.0) -> void:
	if sides & FRONT:
		face(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK, col, mode)
	if sides & BACK_:
		face(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3.FORWARD, col, mode)
	if sides & LEFT:
		face(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3.LEFT, col, mode)
	if sides & RIGHT:
		face(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3.RIGHT, col, mode)
	if sides & TOP:
		face(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3.UP, col, mode)
	if sides & BOTTOM:
		face(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.DOWN, col, mode)


## A flat piece with square corners in the coordinates of `at`; its texture starts at a.
func face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nrm: Vector3, col: Color, mode := 0.0) -> void:
	var w := a.distance_to(b)
	var h := a.distance_to(e)
	quad(at * a, at * b, at * d, at * e, at.basis * nrm, col, Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h), mode)


## A pipe or a beam from a to b (in the coordinates of `at`), with that many sides.
func rod(a: Vector3, b: Vector3, r: float, col: Color, sides := 4, mode := 1.0) -> void:
	var p := at * a
	var q := at * b
	var e := (q - p).normalized()
	var s := e.cross(Vector3.UP if absf(e.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := s.cross(e)
	var long_ := p.distance_to(q)
	for k in sides:
		var g0 := TAU * (k - 0.5) / sides
		var g1 := TAU * (k + 0.5) / sides
		var d0 := (s * cos(g0) + u * sin(g0)) * r
		var d1 := (s * cos(g1) + u * sin(g1)) * r
		quad(p + d0, p + d1, q + d1, q + d0, (d0 + d1).normalized(), col, Vector2(k * r, 0), Vector2((k + 1) * r, 0), Vector2((k + 1) * r, long_), Vector2(k * r, long_), mode)


func append(o: StadiumMesh) -> void:
	var i := v.size()
	v.append_array(o.v)
	n.append_array(o.n)
	c.append_array(o.c)
	uv.append_array(o.uv)
	uv2.append_array(o.uv2)
	for q: int in o.idx:
		idx.append(q + i)


# ------------------------------------------------------------------ what one bumps into

static func solid_quad(to: PackedVector3Array, a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	to.append(a)
	to.append(b)
	to.append(d)
	to.append(a)
	to.append(d)
	to.append(e)


static func solid_wall(to: PackedVector3Array, a: Vector2, b: Vector2, a0: float, a1: float, b0: float, b1: float) -> void:
	solid_quad(to, Vector3(a.x, a0, a.y), Vector3(b.x, b0, b.y), Vector3(b.x, b1, b.y), Vector3(a.x, a1, a.y))


static func solid_flat(to: PackedVector3Array, ring: PackedVector2Array, z: float) -> void:
	for q: int in InteriorBuilder.triangles(ring):
		to.append(Vector3(ring[q].x, z, ring[q].y))


## The sides and the top of a box in the coordinates of `frame`.
static func solid_box(to: PackedVector3Array, frame: Transform3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var p := [frame * Vector3(x0, 0, z0), frame * Vector3(x1, 0, z0), frame * Vector3(x1, 0, z1), frame * Vector3(x0, 0, z1)]
	var y := frame.origin.y
	for k in 4:
		var a: Vector3 = p[k]
		var b: Vector3 = p[(k + 1) % 4]
		solid_wall(to, Vector2(a.x, a.z), Vector2(b.x, b.z), y + y0, y + y1, y + y0, y + y1)
	var up := Vector3(0, y1, 0)
	solid_quad(to, p[0] + up, p[1] + up, p[2] + up, p[3] + up)
