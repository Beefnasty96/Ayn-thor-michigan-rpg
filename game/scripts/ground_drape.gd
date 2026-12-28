class_name GroundDrape
extends RefCounted
## Lays roads, sidewalks and verges on the ground. Every shape is cut along the terrain's own
## triangles, so it follows the ground exactly: no gaps underneath, nothing poking through,
## and only a few centimeters of lift are needed.

const NO_GRID := Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
const OVERLAP := 0.006          ## pieces overlap a little, or the ground would show in hairlines between them

var n: int
var s: float
var h: PackedFloat32Array
var nrm: PackedVector3Array     ## terrain vertex normals, same grid as h
var _cellars := {}              ## 8 m cell -> outlines of the buildings with a basement there
# Height and normal at the last sampled point.
var _z := 0.0
var _nrm := Vector3.UP


func _init(t: Dictionary, normals: PackedVector3Array) -> void:
	n = t.n
	s = t.s
	h = t.h
	nrm = normals


## Nothing is laid across buildings with a basement: a path that the map has too close to a house would show in
## the stairs down. occ: InteriorBuilder.building_grid(), plans: from plan_building().
func leave_out_cellars(occ: Dictionary, plans: Array) -> void:
	for cell: Vector2i in occ.cells:
		for bi: int in occ.cells[cell]:
			if plans[bi].has("cellar"):
				if not _cellars.has(cell):
					_cellars[cell] = []
				_cellars[cell].append(occ.rings[bi])


## Nor over small holes: manholes.
func leave_out(rings: Array) -> void:
	for ring: PackedVector2Array in rings:
		var cells := {}
		for p in ring:
			cells[Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))] = true
		for cell: Vector2i in cells:
			if not _cellars.has(cell):
				_cellars[cell] = []
			_cellars[cell].append(ring)


## Nor over large ones, which can be wider than a piece of a road: stadiums.
func leave_out_large(rings: Array) -> void:
	for ring: PackedVector2Array in rings:
		var box := Rect2(ring[0], Vector2.ZERO)
		for p in ring:
			box = box.expand(p)
		for y in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
			for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
				var o := Vector2(x, y) * 8.0
				if Geometry2D.intersect_polygons(PackedVector2Array([o, o + Vector2(8, 0), o + Vector2(8, 8), o + Vector2(0, 8)]), ring).is_empty():
					continue
				var cell := Vector2i(x, y)
				if not _cellars.has(cell):
					_cellars[cell] = []
				_cellars[cell].append(ring)


func _in_cellar(p: Vector2) -> bool:
	return _cellars.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []).any(func(ring): return Geometry2D.is_point_in_polygon(p, ring))


## Could there be a basement under a shape? (Then it has to be cut.)
func _by_cellar(shape: Array) -> bool:
	if _cellars.is_empty():
		return false
	var box := Rect2(shape[0], Vector2.ZERO)
	for p: Vector2 in shape:
		box = box.expand(p)
	for y in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
		for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
			if _cellars.has(Vector2i(x, y)):
				return true
	return false


## A polygon with the inside of a ring taken out. Where the ring lies all inside of it, in two halves.
static func without(part: PackedVector2Array, ring: PackedVector2Array) -> Array[PackedVector2Array]:
	var rest := Geometry2D.clip_polygons(part, ring)
	if not rest.any(func(q): return Geometry2D.is_polygon_clockwise(q)):
		return rest
	var out: Array[PackedVector2Array] = []
	var m := ring[0].lerp(ring[ring.size() / 2], 0.5).x
	for x: float in [m - 5000.0, m]:
		for half in Geometry2D.intersect_polygons(part, PackedVector2Array([Vector2(x, -5000), Vector2(x + 5000.0, -5000), Vector2(x + 5000.0, 5000), Vector2(x, 5000)])):
			out.append_array(Geometry2D.clip_polygons(half, ring).filter(func(q): return not Geometry2D.is_polygon_clockwise(q)))
	return out


## What is left of convex pieces outside the basements, in convex pieces.
func _outside(pieces: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for piece in pieces:
		var rings := []
		if piece.size() >= 3:
			var box := Rect2(piece[0], Vector2.ZERO)
			for p in piece:
				box = box.expand(p)
			for y in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
				for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
					for ring: PackedVector2Array in _cellars.get(Vector2i(x, y), []):
						if not ring in rings:
							rings.append(ring)
		var left: Array[PackedVector2Array] = [piece]
		var cut := false
		for ring: PackedVector2Array in rings:
			if Geometry2D.intersect_polygons(piece, ring).is_empty():
				continue
			cut = true
			var rest: Array[PackedVector2Array] = []
			for part in left:
				rest.append_array(without(part, ring))
			left = rest
		if not cut:
			out.append(piece)
			continue
		for part in left:
			# (decompose_polygon_in_convex() gives up on the slivers that clipping can leave.)
			var three := Geometry2D.triangulate_polygon(part)
			for q in range(0, three.size(), 3):
				out.append(PackedVector2Array([part[three[q]], part[three[q + 1]], part[three[q + 2]]]))
	return out


func _sample(p: Vector2) -> void:
	var c := clampf(p.x / s, 0.0, n - 0.0001)
	var r := clampf(p.y / s, 0.0, n - 0.0001)
	var c0 := int(c)
	var r0 := int(r)
	var fc := c - c0
	var fr := r - r0
	var a := r0 * (n + 1) + c0
	var d := a + n + 1
	if fc + fr <= 1.0:
		_z = h[a] + (h[a + 1] - h[a]) * fc + (h[d] - h[a]) * fr
		_nrm = nrm[a] + (nrm[a + 1] - nrm[a]) * fc + (nrm[d] - nrm[a]) * fr
	else:
		_z = h[d + 1] + (h[d] - h[d + 1]) * (1.0 - fc) + (h[a + 1] - h[d + 1]) * (1.0 - fr)
		_nrm = nrm[d + 1] + (nrm[d] - nrm[d + 1]) * (1.0 - fc) + (nrm[a + 1] - nrm[d + 1]) * (1.0 - fr)


## The part of a convex polygon where p.dot(d) <= lim (sgn 1) or >= lim (sgn -1).
static func _clip(poly: PackedVector2Array, d: Vector2, lim: float, sgn: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cnt := poly.size()
	if cnt == 0:
		return out
	var a := poly[cnt - 1]
	var da := (a.dot(d) - lim) * sgn
	for b in poly:
		var db := (b.dot(d) - lim) * sgn
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
		if db <= 0.0:
			out.append(b)
		a = b
		da = db
	return out


## Cut a small convex polygon along the terrain triangles.
func _split(poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var lo := poly[0]
	var up := poly[0]
	for p in poly:
		lo = lo.min(p)
		up = up.max(p)
	var c0 := clampi(floori(lo.x / s), 0, n - 1)
	var c1 := clampi(floori(up.x / s), 0, n - 1)
	var r0 := clampi(floori(lo.y / s), 0, n - 1)
	var r1 := clampi(floori(up.y / s), 0, n - 1)
	for c in range(c0, c1 + 1):
		var col := poly
		if c > c0:
			col = _clip(col, Vector2.RIGHT, c * s - OVERLAP, -1.0)
		if c < c1:
			col = _clip(col, Vector2.RIGHT, (c + 1) * s + OVERLAP, 1.0)
		if col.size() < 3:
			continue
		for r in range(r0, r1 + 1):
			var cell := col
			if r > r0:
				cell = _clip(cell, Vector2.DOWN, r * s - OVERLAP, -1.0)
			if r < r1:
				cell = _clip(cell, Vector2.DOWN, (r + 1) * s + OVERLAP, 1.0)
			if cell.size() < 3:
				continue
			var lim := (c + r + 1) * s
			var below := false
			var above := false
			for p in cell:
				below = below or p.x + p.y < lim - 0.001
				above = above or p.x + p.y > lim + 0.001
			if below and above:
				out.append(_clip(cell, Vector2.ONE, lim + OVERLAP, 1.0))
				out.append(_clip(cell, Vector2.ONE, lim - OVERLAP, -1.0))
			else:
				out.append(cell)
	return out if _cellars.is_empty() else _outside(out)


## A strip of ground along the line `ln` (see line()), from `a` to `b` meters left of it.
## Heights above the ground: ha at a, hb at b, each scaled by the line's "f" towards `flat`.
func ribbon(acc: MapTileBuilder.Acc, ln: Dictionary, a: float, b: float, ha: float, hb: float, flat: float,
		col: Color, uv2: Vector2, uv0 := 0.0) -> void:
	var pts: PackedVector2Array = ln.pts
	var sides: PackedVector2Array = ln.sides
	var along: PackedFloat32Array = ln.along
	var f: PackedFloat32Array = ln.f
	for q in pts.size() - 1:
		var p0 := pts[q]
		var p1 := pts[q + 1]
		var length := p0.distance_to(p1)
		if length < 0.01:
			continue
		var dir := (p1 - p0) / length
		var nor := Vector2(-dir.y, dir.x)
		var f0 := f[q]
		var f1 := f[q + 1]
		for poly in _split(PackedVector2Array([p0 + sides[q] * a, p0 + sides[q] * b, p1 + sides[q + 1] * b,
				p1 + sides[q + 1] * a])):
			if poly.size() < 3:
				continue
			var i0 := acc.v.size()
			for p in poly:
				var rel := p - p0
				var off := rel.dot(nor)
				var x := rel.dot(dir)
				_sample(p)
				var up := lerpf(ha, hb, clampf((off - a) / (b - a), 0.0, 1.0))
				up = lerpf(minf(flat, up), up, lerpf(f0, f1, clampf(x / length, 0.0, 1.0)))
				acc.add(Vector3(p.x, _z + up, p.y), _nrm, col, Vector2(off - uv0, along[q] + x), uv2)
			for k in range(1, poly.size() - 1):
				MapTileBuilder._add_tri(acc.idx, acc.v, i0, i0 + k, i0 + k + 1, Vector3.UP)


## A small stream on the ground along `pts` (downstream), `half` meters wide to either side plus
## `bank` meters of wet ground. See MapTileBuilder._water_mesh for what the vertices carry.
func stream(acc: MapTileBuilder.Acc, pts: PackedVector2Array, half: PackedFloat32Array, bank: float, lift: float,
		speed: float, drop: PackedFloat32Array, kind: float) -> void:
	var cnt := pts.size()
	var sides := PackedVector2Array()
	for q in cnt:
		# Mitred, so the width stays even round the bends.
		var d0 := (pts[q] - pts[maxi(q - 1, 0)]).normalized()
		var d1 := (pts[mini(q + 1, cnt - 1)] - pts[q]).normalized()
		var d := (d0 + d1).normalized() if (d0 + d1).length_squared() > 1e-4 else d1
		var m := 1.0 / clampf(d.dot(d1 if d1 != Vector2.ZERO else d0), 0.6, 1.0)
		sides.append(Vector2(-d.y, d.x) * m)
	for q in cnt - 1:
		var p0 := pts[q]
		var p1 := pts[q + 1]
		var length := p0.distance_to(p1)
		if length < 0.05:
			continue
		var dir := (p1 - p0) / length
		var nor := Vector2(-dir.y, dir.x)
		var w0 := half[q] + bank
		var w1 := half[q + 1] + bank
		for poly in _split(PackedVector2Array([p0 - sides[q] * w0, p0 + sides[q] * w0, p1 + sides[q + 1] * w1,
				p1 - sides[q + 1] * w1])):
			if poly.size() < 3:
				continue
			var i0 := acc.v.size()
			for p in poly:
				var rel := p - p0
				var x := clampf(rel.dot(dir) / length, 0.0, 1.0)
				_sample(p)
				var h2 := lerpf(half[q], half[q + 1], x)
				# The current turns with the line and is slower at the sides.
				var way := Vector2(sides[q].y, -sides[q].x).lerp(Vector2(sides[q + 1].y, -sides[q + 1].x), x).normalized()
				acc.add(Vector3(p.x, _z + lift, p.y), _nrm, Color(kind, lerpf(drop[q], drop[q + 1], x), 0.0), way * speed,
					Vector2(clampf(rel.dot(nor), -h2 - bank, h2 + bank), h2))
			for k in range(1, poly.size() - 1):
				MapTileBuilder._add_tri(acc.idx, acc.v, i0, i0 + k, i0 + k + 1, Vector3.UP)


## An upright face along the line, `off` meters left of it, from h0 to h1 above the ground
## (h1 scaled like in ribbon), facing left (sgn 1) or right (sgn -1).
func face(acc: MapTileBuilder.Acc, ln: Dictionary, off: float, h0: float, h1: float, flat: float, sgn: float,
		col: Color, uv2: Vector2) -> void:
	var pts: PackedVector2Array = ln.pts
	var sides: PackedVector2Array = ln.sides
	var f: PackedFloat32Array = ln.f
	for q in pts.size() - 1:
		var a := pts[q] + sides[q] * off
		var b := pts[q + 1] + sides[q + 1] * off
		var d := b - a
		if d.length_squared() < 1e-4:
			continue
		# Where the line crosses the terrain's triangle edges.
		var cuts := [0.0, 1.0]
		for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			var x0 := a.dot(axis) / s
			var x1 := b.dot(axis) / s
			for k in range(ceili(minf(x0, x1)), floori(maxf(x0, x1)) + 1):
				if absf(x1 - x0) > 1e-6:
					cuts.append(clampf((k - x0) / (x1 - x0), 0.0, 1.0))
		cuts.sort()
		var side := sides[q] * sgn
		var want := Vector3(side.x, 0.0, side.y)
		var prev := -1
		for x: float in cuts:
			var p := a.lerp(b, x)
			_sample(p)
			var top := lerpf(minf(flat, h1), h1, lerpf(f[q], f[q + 1], x))
			var i0 := acc.v.size()
			acc.add(Vector3(p.x, _z + minf(h0, top), p.y), want, col, Vector2(0.0, x), uv2)
			acc.add(Vector3(p.x, _z + top, p.y), want, col, Vector2(0.2, x), uv2)
			if prev >= 0 and (_cellars.is_empty() or not _in_cellar(p)):
				MapTileBuilder._add_tri(acc.idx, acc.v, prev, prev + 1, i0, want)
				MapTileBuilder._add_tri(acc.idx, acc.v, prev + 1, i0 + 1, i0, want)
			prev = i0


## A strip beside a curb, from p0 to p1 with n0 and n1 pointing away from the street: from a0 (at p0) and
## a1 (at p1) to b0 and b1 meters behind it. Heights over the ground at those corners: ha0, ha1, hb0, hb1.
## Where the ground is as good as flat it is a single piece.
func strip(acc: MapTileBuilder.Acc, p0: Vector2, p1: Vector2, n0: Vector2, n1: Vector2, a0: float, a1: float, b0: float, b1: float,
		ha0: float, ha1: float, hb0: float, hb1: float, s0: float, s1: float, col: Color, uv2: Vector2) -> void:
	var c0 := p0 + n0 * a0
	var c1 := p1 + n1 * a1
	var c2 := p1 + n1 * b1
	var c3 := p0 + n0 * b0
	_sample(c0)
	var z0 := _z
	_sample(c1)
	var z1 := _z
	_sample(c2)
	var z2 := _z
	_sample(c3)
	var z3 := _z
	var flat := not _by_cellar([c0, c1, c2, c3])
	var steps := maxi(2, ceili(maxf(c0.distance_to(c1), c3.distance_to(c2)) / 2.6))
	for k in steps + 1 if flat else 0:
		var f := float(k) / steps
		var lo := c0.lerp(c1, f)
		var up := c3.lerp(c2, f)
		for g: float in [0.0, 0.5, 1.0]:
			_sample(lo.lerp(up, g))
			if absf(_z - lerpf(lerpf(z0, z1, f), lerpf(z3, z2, f), g)) > 0.012:
				flat = false
				break
		if not flat:
			break
	if flat:
		var i0 := acc.v.size()
		acc.add(Vector3(c0.x, z0 + ha0, c0.y), _nrm, col, Vector2(a0, s0), uv2)
		acc.add(Vector3(c1.x, z1 + ha1, c1.y), _nrm, col, Vector2(a1, s1), uv2)
		acc.add(Vector3(c2.x, z2 + hb1, c2.y), _nrm, col, Vector2(b1, s1), uv2)
		acc.add(Vector3(c3.x, z3 + hb0, c3.y), _nrm, col, Vector2(b0, s0), uv2)
		MapTileBuilder._add_tri(acc.idx, acc.v, i0, i0 + 1, i0 + 2, Vector3.UP)
		MapTileBuilder._add_tri(acc.idx, acc.v, i0, i0 + 2, i0 + 3, Vector3.UP)
		return
	var length := p0.distance_to(p1)
	var dir := (p1 - p0) / length
	var nor := Vector2(-dir.y, dir.x)
	for poly in _split(PackedVector2Array([c0, c3, c2, c1])):
		if poly.size() < 3:
			continue
		var i0 := acc.v.size()
		for p in poly:
			var rel := p - p0
			var f := clampf(rel.dot(dir) / length, 0.0, 1.0)
			var x := rel.dot(nor)
			var a := lerpf(a0, a1, f)
			var g := clampf((x - a) / maxf(lerpf(b0, b1, f) - a, 1e-3), 0.0, 1.0)
			_sample(p)
			acc.add(Vector3(p.x, _z + lerpf(lerpf(ha0, ha1, f), lerpf(hb0, hb1, f), g), p.y), _nrm, col, Vector2(x, lerpf(s0, s1, f)), uv2)
		for k in range(1, poly.size() - 1):
			MapTileBuilder._add_tri(acc.idx, acc.v, i0, i0 + k, i0 + k + 1, Vector3.UP)


## A piece of gutter and curb from p0 to p1. The curb is top0 and top1 over the ground, the street `lift`.
func curb(acc: MapTileBuilder.Acc, p0: Vector2, p1: Vector2, n0: Vector2, n1: Vector2, s0: float, s1: float, lift: float,
		top0: float, top1: float, layer: float, exact := false) -> void:
	# Where the ground bends under it.
	var stops := [0.0]
	var bent := false
	var cuts := []
	for back: float in [0.0, StreetEdges.GUTTER] if exact else [0.0]:       # (exact: also under its gutter)
		var a := p0 - n0 * back
		var b := p1 - n1 * back
		_sample(a)
		var z0 := _z
		_sample(b)
		var z1 := _z
		for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			var x0 := a.dot(axis) / s
			var x1 := b.dot(axis) / s
			for k in range(ceili(minf(x0, x1)), floori(maxf(x0, x1)) + 1):
				if absf(x1 - x0) > 1e-6:
					var f := (k - x0) / (x1 - x0)
					if f > 0.01 and f < 0.99:
						cuts.append(f)
						_sample(a.lerp(b, f))
						bent = bent or absf(_z - lerpf(z0, z1, f)) > 0.003
	if bent:
		stops.append_array(cuts)
	var hides := _by_cellar([p0 - n0 * StreetEdges.GUTTER, p0 + n0 * StreetEdges.STONE, p1 - n1 * StreetEdges.GUTTER, p1 + n1 * StreetEdges.STONE])
	if hides:
		var many := ceili(p0.distance_to(p1) / 0.4)
		for k in range(1, many):
			stops.append(float(k) / many)
	stops.sort()
	stops.append(1.0)
	var uv2 := Vector2(layer + 1.0, MapTileBuilder.CONCRETE + 1.0)
	var i0 := acc.v.size()
	for f: float in stops:
		var p := p0.lerp(p1, f)
		var n := n0.lerp(n1, f)
		var along := lerpf(s0, s1, f)
		var top := lerpf(top0, top1, f)
		var out := Vector3(-n.x, 0.0, -n.y)
		_sample(p - n * StreetEdges.GUTTER)
		acc.add(Vector3(p.x - n.x * StreetEdges.GUTTER, _z + lift + 0.009, p.y - n.y * StreetEdges.GUTTER), _nrm, StreetEdges.GUTTER_COLOR, Vector2(-0.4, along), uv2)
		_sample(p)
		acc.add(Vector3(p.x, _z + lift + 0.006, p.y), _nrm, StreetEdges.GUTTER_COLOR * 0.86, Vector2(0.0, along), uv2)
		acc.add(Vector3(p.x, _z + lift - 0.01, p.y), out, StreetEdges.CURB_COLOR * 0.9, Vector2(0.0, along), uv2)
		acc.add(Vector3(p.x + n.x * 0.015, _z + top, p.y + n.y * 0.015), (out + _nrm).normalized(), StreetEdges.CURB_COLOR, Vector2(0.1, along), uv2)
		acc.add(Vector3(p.x + n.x * StreetEdges.STONE, _z + top, p.y + n.y * StreetEdges.STONE), _nrm, StreetEdges.CURB_COLOR, Vector2(0.3, along), uv2)
	for k in stops.size() - 1:
		if hides:
			var f: float = (stops[k] + stops[k + 1]) * 0.5
			var mid := p0.lerp(p1, f)
			var n := n0.lerp(n1, f)
			if [mid - n * StreetEdges.GUTTER, mid, mid + n * StreetEdges.STONE].any(_in_cellar):
				continue
		var a := i0 + k * 5
		for e: int in [0, 2, 3]:
			acc.idx.append_array([a + e, a + e + 6, a + e + 1, a + e, a + e + 5, a + e + 6])


## Any shape laid on the ground, `up` meters over it. `grid`: the axes and origin of its texture, if it has one.
func patch(acc: MapTileBuilder.Acc, ring: PackedVector2Array, up: float, col: Color, uv2: Vector2, grid := NO_GRID) -> void:
	var tri := Geometry2D.triangulate_polygon(ring)
	for q in range(0, tri.size(), 3):
		_lay(acc, PackedVector2Array([ring[tri[q]], ring[tri[q + 1]], ring[tri[q + 2]]]), up, col, uv2, grid)


## The asphalt between a street corner and the round curb.
func corner(acc: MapTileBuilder.Acc, c: Vector2, bend: PackedVector2Array, up: float, col: Color, uv2: Vector2) -> void:
	# From a little behind the corner, so that it reaches under the asphalt of both streets.
	var mid := bend[bend.size() / 2]
	var root := c + (c - mid).normalized() * 0.3
	for q in bend.size() - 1:
		_lay(acc, PackedVector2Array([root, bend[q], bend[q + 1]]), up, col, uv2)


func _lay(acc: MapTileBuilder.Acc, shape: PackedVector2Array, up: float, col: Color, uv2: Vector2, grid := NO_GRID) -> void:
	var from := grid.affine_inverse() if grid != NO_GRID else grid
	for poly in _split(shape):
		if poly.size() < 3:
			continue
		var i0 := acc.v.size()
		for p in poly:
			_sample(p)
			acc.add(Vector3(p.x, _z + up, p.y), _nrm, col, from * p if grid != NO_GRID else Vector2(0.0, 0.3), uv2)
		for k in range(1, poly.size() - 1):
			MapTileBuilder._add_tri(acc.idx, acc.v, i0, i0 + k, i0 + k + 1, Vector3.UP)


## Leave out points that are within `tol` meters of the line without them (the ground gives
## the heights, so straight stretches need no points in between).
static func simplify(pts: PackedVector2Array, tol: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	var i := 0
	while i < pts.size() - 1:
		var j := i + 1
		while j + 1 < pts.size() and j - i < 24:
			var ok := true
			for k in range(i + 1, j + 1):
				if Geometry2D.get_closest_point_to_segment(pts[k], pts[i], pts[j + 1]).distance_squared_to(pts[k]) > tol * tol:
					ok = false
					break
			if not ok:
				break
			j += 1
		out.append(pts[j])
		i = j
	return out


## A line to lay things along: {"pts", "sides" (unit vectors to the left), "along" (meters),
## "f"}. "f" is 1, falling to 0 over the first / last `ramp` meters when `ramp0` / `ramp1`.
## Cut to [from, to] meters of the road's line.
static func line(pts: PackedVector2Array, sides: PackedVector2Array, along: PackedFloat32Array, from := 0.0,
		to := INF, ramp := 0.0, ramp0 := false, ramp1 := false) -> Dictionary:
	var end := minf(to, along[along.size() - 1])
	var stops := [from, end]
	if ramp0:
		stops.append(from + ramp)
	if ramp1:
		stops.append(end - ramp)
	stops.sort()
	var out := {"pts": PackedVector2Array(), "sides": PackedVector2Array(), "along": PackedFloat32Array(), "f": PackedFloat32Array()}
	var k := 0
	for q in pts.size():
		while k < stops.size() and (q == pts.size() - 1 or stops[k] < along[q]):
			var x: float = stops[k]
			k += 1
			var i := maxi(q - 1, 0) if x < along[q] else q
			var j := q
			var w := 0.0 if i == j else (x - along[i]) / maxf(along[j] - along[i], 1e-6)
			_push(out, pts[i].lerp(pts[j], w), sides[i].lerp(sides[j], w), x, from, end, ramp, ramp0, ramp1)
		if along[q] > from and along[q] < end:
			_push(out, pts[q], sides[q], along[q], from, end, ramp, ramp0, ramp1)
	return out


static func _push(out: Dictionary, p: Vector2, side: Vector2, x: float, from: float, end: float, ramp: float,
		ramp0: bool, ramp1: bool) -> void:
	var cnt: int = out.along.size()
	if cnt > 0 and x - out.along[cnt - 1] < 0.02:
		return
	var f := 1.0
	if ramp0:
		f = minf(f, (x - from) / ramp)
	if ramp1:
		f = minf(f, (end - x) / ramp)
	out.pts.append(p)
	out.sides.append(side.normalized())
	out.along.append(x)
	out.f.append(clampf(f, 0.0, 1.0))
