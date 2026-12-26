class_name MeshKit
extends RefCounted
## Small toolbox for building props from code: tubes, boxes, lofts and panels, one
## surface per material, coloured per vertex. Used for vehicles and the rider.
##
## Faces are turned to point away from a reference point, so callers never have to
## think about winding.

const PLASTIC := "plastic"
const METAL := "metal"
const RUBBER := "rubber"
const CLOTH := "cloth"

static var _materials := {}
var _tools := {}      ## material name -> SurfaceTool
var _group := 0       ## smooth group: every curved part gets its own


static func material(kind: String) -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	match kind:
		PLASTIC:
			_materials[kind] = paint(0.38, 0.0, 0.5)
		METAL:
			_materials[kind] = paint(0.42, 0.65, 0.5)
		RUBBER:
			_materials[kind] = paint(0.95, 0.0, 0.2)
		_:
			_materials[kind] = paint(0.85, 0.0, 0.3)
	return _materials[kind]


## A material that takes the colors of the mesh. (Not a StandardMaterial3D: see sunlight.gdshaderinc.)
static func paint(rough: float, metal: float, gloss: float, srgb := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/paint.gdshader")
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("srgb", srgb)
	return m


func _st(mat: String) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
	return _tools[mat]


## One triangle facing away from `inside`. smooth = false gives a hard-edged face.
func tri(mat: String, col: Color, a: Vector3, b: Vector3, c: Vector3, inside: Vector3, smooth := false) -> void:
	var nrm := (c - a).cross(b - a)
	if nrm.length_squared() < 1e-14:
		return
	var st := _st(mat)
	st.set_smooth_group(_group if smooth else -1)
	st.set_color(col)
	st.add_vertex(a)
	if nrm.dot((a + b + c) / 3.0 - inside) >= 0.0:
		st.add_vertex(b)
		st.add_vertex(c)
	else:
		st.add_vertex(c)
		st.add_vertex(b)


func quad(mat: String, col: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, smooth := false) -> void:
	tri(mat, col, a, b, c, inside, smooth)
	tri(mat, col, a, c, d, inside, smooth)


func box(mat: String, col: Color, center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var p := []
	for k in 8:
		p.append(center + basis * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z))
	for f in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		quad(mat, col, p[f[0]], p[f[1]], p[f[2]], p[f[3]], center)


## Skin over a list of closed rings (all the same size). `cols` is one colour, or one per
## gap between rings, or a Callable(ring_index, side_index) -> Color.
func loft(mat: String, cols: Variant, rings: Array, caps := true) -> void:
	_group += 1
	var centers := []
	for r: PackedVector3Array in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p
		centers.append(c / r.size())
	var m: int = rings[0].size()
	for i in rings.size() - 1:
		var inside: Vector3 = (centers[i] + centers[i + 1]) * 0.5
		for k in m:
			var n := (k + 1) % m
			quad(mat, _pick(cols, i, k), rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k], inside, true)
	if caps:
		var last := rings.size() - 1
		for k in m:
			var n := (k + 1) % m
			tri(mat, _pick(cols, 0, k), centers[0], rings[0][k], rings[0][n], centers[1])
			tri(mat, _pick(cols, last - 1, k), centers[last], rings[last][k], rings[last][n], centers[last - 1])


static func _pick(cols: Variant, i: int, k: int) -> Color:
	if cols is Callable:
		return cols.call(i, k)
	if cols is Array:
		return cols[mini(i, cols.size() - 1)]
	return cols


static func ring(center: Vector3, ax: Vector3, ay: Vector3, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in sides:
		var a := TAU * k / sides
		out.append(center + ax * cos(a) + ay * sin(a))
	return out


## A rounded-rectangle ring across the vehicle at depth z: half width at the bottom and
## top, and the bottom and top heights. Good for tanks, seats and noses.
static func hull_ring(z: float, w_low: float, w_top: float, y0: float, y1: float) -> PackedVector3Array:
	var h := y1 - y0
	return PackedVector3Array([
		Vector3(w_low * 0.75, y0, z), Vector3(w_low, y0 + h * 0.18, z), Vector3(w_top, y0 + h * 0.72, z),
		Vector3(w_top * 0.65, y1, z), Vector3(-w_top * 0.65, y1, z), Vector3(-w_top, y0 + h * 0.72, z),
		Vector3(-w_low, y0 + h * 0.18, z), Vector3(-w_low * 0.75, y0, z)])


func tube(mat: String, col: Variant, a: Vector3, b: Vector3, r0: float, r1 := -1.0, sides := 8) -> void:
	path(mat, col, [a, b], r0, r1, sides)


## A bent tube through the given points. closed = true joins the ends.
func path(mat: String, col: Variant, pts: Array, r0: float, r1 := -1.0, sides := 6, closed := false) -> void:
	if r1 < 0.0:
		r1 = r0
	var rings := []
	var cnt := pts.size()
	var ax := Vector3.ZERO
	for i in cnt + (1 if closed else 0):
		var here: Vector3 = pts[i % cnt]
		var prev: Vector3 = pts[(i - 1 + cnt) % cnt] if closed or i > 0 else here
		var next: Vector3 = pts[(i + 1) % cnt] if closed or i < cnt - 1 else here
		var dir := ((next - here).normalized() + (here - prev).normalized()).normalized()
		# Carry the ring's orientation along the path so the tube doesn't twist.
		if ax == Vector3.ZERO:
			ax = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		ax = (ax - dir * ax.dot(dir)).normalized()
		var r := lerpf(r0, r1, float(i) / maxi(cnt - 1, 1)) if not closed else r0
		rings.append(ring(here, ax * r, dir.cross(ax) * r, sides))
	if closed:
		rings[rings.size() - 1] = rings[0]
	loft(mat, col, rings, not closed)


## Spin a profile of (offset along x, radius) points around the x axis.
func lathe(mat: String, cols: Variant, profile: Array, sides: int, caps := false) -> void:
	_group += 1
	for i in profile.size() - 1:
		var p: Vector2 = profile[i]
		var q: Vector2 = profile[i + 1]
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var d0 := Vector3(0, cos(a0), sin(a0))
			var d1 := Vector3(0, cos(a1), sin(a1))
			# Faces point left of the profile's direction of travel.
			var t := Vector2(q.x - p.x, q.y - p.y)
			var mid := (d0 + d1) * 0.5
			var out := Vector3(-t.y, 0, 0) + mid * t.x
			var a := Vector3(p.x, 0, 0) + d0 * p.y
			var b := Vector3(p.x, 0, 0) + d1 * p.y
			var c := Vector3(q.x, 0, 0) + d1 * q.y
			var d := Vector3(q.x, 0, 0) + d0 * q.y
			quad(mat, _pick(cols, i, k), a, b, c, d, (a + b + c + d) * 0.25 - out, true)
	if caps:
		for e in [0, profile.size() - 1]:
			var p: Vector2 = profile[e]
			var other: Vector2 = profile[1 if e == 0 else profile.size() - 2]
			for k in sides:
				var a0 := TAU * k / sides
				var a1 := TAU * (k + 1) / sides
				tri(mat, _pick(cols, 0, k), Vector3(p.x, 0, 0), Vector3(p.x, cos(a0) * p.y, sin(a0) * p.y),
					Vector3(p.x, cos(a1) * p.y, sin(a1) * p.y), Vector3(other.x * 2.0 - p.x, 0, 0))


## A thin curved panel (fender). `rows` is a grid of points; `cols` as in loft, called with
## (row, column). Drawn on both sides, `thick` apart along `up`.
func panel(mat: String, cols: Variant, rows: Array, up: Vector3, thick := 0.012) -> void:
	_group += 1
	var top := _group
	_group += 1
	var under := _group
	var off := up.normalized() * thick
	var far := up.normalized() * 50.0
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][k + 1]
			var c: Vector3 = rows[i + 1][k + 1]
			var d: Vector3 = rows[i + 1][k]
			var col := _pick(cols, i, k)
			_group = top
			quad(mat, col, a, b, c, d, a - far, true)
			_group = under
			quad(mat, col.darkened(0.45), a - off, b - off, c - off, d - off, a + far, true)
	# Close the rim.
	var edge: Array = []
	var last := rows.size() - 1
	for k in rows[0].size():
		edge.append(rows[0][k])
	for i in range(1, rows.size()):
		edge.append(rows[i][rows[i].size() - 1])
	for k in range(rows[last].size() - 2, -1, -1):
		edge.append(rows[last][k])
	for i in range(last - 1, 0, -1):
		edge.append(rows[i][0])
	var mid := Vector3.ZERO
	for p in edge:
		mid += p
	mid /= edge.size()
	for k in edge.size():
		var a: Vector3 = edge[k]
		var b: Vector3 = edge[(k + 1) % edge.size()]
		quad(mat, _pick(cols, 0, 0).darkened(0.2), a, b, b - off, a - off, mid)


func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for kind in _tools:
		var st: SurfaceTool = _tools[kind]
		st.generate_normals()
		st.index()
		st.set_material(material(kind))
		st.commit(mesh)
	return mesh


## Place `node` (whose mesh runs from z = 0 to z = 1) so that it spans a -> b.
static func span(node: Node3D, a: Vector3, b: Vector3, side := Vector3.UP) -> void:
	var z := b - a
	if z.length_squared() < 1e-8:
		return
	var x := side.cross(z)
	if x.length_squared() < 1e-8:
		x = Vector3.RIGHT.cross(z)
	x = x.normalized()
	var y := z.cross(x).normalized()
	node.transform = Transform3D(Basis(x, y, z), a)
