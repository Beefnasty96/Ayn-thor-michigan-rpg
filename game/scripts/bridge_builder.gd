class_name BridgeBuilder
extends RefCounted
## Bridges of one tile: decks, girders, railings and piers from the "br" roads, and the
## towers and cables of Michigan's landmark bridges ("lm"). See tools/bridges.py for the data and
## BridgeEnds for how they meet the ground.
## Drawn with the road material (vertex colour, road paint on the deck). Worker-thread safe.

const CONCRETE := Color(0.60, 0.59, 0.56, 0.0)
const CONCRETE_DARK := Color(0.45, 0.44, 0.42, 0.0)
const STEEL := Color(0.34, 0.38, 0.40, 0.0)
const GREEN := Color(0.16, 0.36, 0.27, 0.0)
const IVORY := Color(0.86, 0.84, 0.76, 0.0)
const PLANKS := Color(0.50, 0.40, 0.29, 0.0)
const TIMBER := Color(0.40, 0.31, 0.22, 0.0)
const HEADROOM := 2.05           ## over the wooden walks
const FOOT := ["footway", "sidewalk", "crosswalk", "path", "cycleway", "steps", "bridleway", "pedestrian"]


## {"mesh": ArrayMesh, "shape": ConcavePolygonShape3D (near tiles)} or {} if there are none.
static func build(t: Dictionary, near: bool) -> Dictionary:
	var g := InteriorBuilder.Geo.new()
	for rd in t.vec.get("roads", []):
		if rd.has("br") and not rd.has("bw") and (rd.p as Array).size() >= 6:
			_bridge(g, t, rd, near)
	for part in t.vec.get("lm", []):
		if part.k == "tower":
			_tower(g, t, part)
		else:
			_cable(g, part, near)
	return g.result()


static func _bridge(g: InteriorBuilder.Geo, t: Dictionary, rd: Dictionary, near: bool) -> void:
	var cls: String = rd.c
	var style: Array = MapTileBuilder.ROAD_STYLE.get(cls, [Color(0.28, 0.28, 0.29), 0.0, 0.16])
	var foot := cls in FOOT
	var big := rd.has("lm")
	var half: float = rd.w * 0.5
	var lift := MapTileBuilder.road_lift(rd, style)
	var depth := 0.35 if foot else (2.6 if big else 1.0)
	var paint: Color = style[0]
	paint.a = MapTileBuilder.road_marks(rd, style)
	if cls == "footway" or cls == "path" or cls == "cycleway":
		paint = Color(PLANKS, 0.0)
	var side_col := TIMBER if foot else (GREEN if big else CONCRETE_DARK)
	# On top of the ground road where the deck begins. (See road.gdshader.)
	var layer := roundf((lift - 0.008) / 0.002) + 2.0
	var tex := Vector2(layer, half) if not foot else Vector2.ZERO
	var walk_tex := Vector2(layer, MapTileBuilder.CONCRETE + 1.0)

	var line := BridgeEnds.line_of(rd)
	var pts: PackedVector2Array = line.pts
	var z: PackedFloat32Array = line.z
	var first: int = line.first
	var last: int = line.last
	var cnt := pts.size()
	var keep := PackedInt32Array()
	for q in cnt:
		# Far away every third point is plenty.
		if near or q <= first or q >= last or (q - first) % 3 == 0:
			keep.append(q)
	if not foot:
		depth = minf(depth, maxf(_room_below(t, line) + lift, 0.4))
	var gates := [] if foot else _walks_to(t, line)
	var fr := MapTileBuilder._frame(pts)
	var sides: PackedVector2Array = fr[0]
	var along: PackedFloat32Array = fr[1]
	var a0: float = float(rd.get("a", 0.0)) - along[first]
	var rails := [String(rd.get("rl", "")), String(rd.get("rr", ""))]
	var at := func(q: int, off: float, dz: float) -> Vector3:
		var c: Vector2 = pts[q] + sides[q] * off
		return Vector3(c.x, z[q] + dz, c.y)
	for n in keep.size() - 1:
		var i := keep[n]
		var j := keep[n + 1]
		if pts[i].distance_to(pts[j]) < 0.02:
			continue
		var slab: bool = i < first or j > last or line.slab
		var va := a0 + along[i]
		var vb := a0 + along[j]
		# Deck, girders and underside.
		g.quad(at.call(i, -half, lift), at.call(i, half, lift), at.call(j, half, lift), at.call(j, -half, lift), Vector3.UP,
			paint, false, PackedVector2Array([Vector2(-half, va), Vector2(half, va), Vector2(half, vb), Vector2(-half, vb)]), tex)
		if not slab:
			g.quad(at.call(i, -line.el[i], lift - depth), at.call(i, line.er[i], lift - depth), at.call(j, line.er[j], lift - depth),
				at.call(j, -line.el[j], lift - depth), Vector3.DOWN, side_col, false)
		if near:
			# Walkable surface, level with the ground roads' collision (paint floats a little above).
			var c0: Vector3 = at.call(i, -line.el[i], 0.0)
			var c1: Vector3 = at.call(i, line.er[i], 0.0)
			var c2: Vector3 = at.call(j, line.er[j], 0.0)
			var c3: Vector3 = at.call(j, -line.el[j], 0.0)
			g.col.append_array([c0, c1, c2, c0, c2, c3])
		for s in 2:
			var sg := -1.0 if s == 0 else 1.0
			var wide: PackedFloat32Array = line.el if s == 0 else line.er
			var out := Vector3(sides[i].x, 0, sides[i].y) * sg
			var walk := not foot and minf(wide[i], wide[j]) > half + 1.0
			# Down to the ground where the deck lies on it.
			var low_i := lift - depth
			var low_j := lift - depth
			if slab:
				low_i = minf(_ground(t, at.call(i, sg * wide[i], 0.0)) - z[i], 0.0) - 0.4
				low_j = minf(_ground(t, at.call(j, sg * wide[j], 0.0)) - z[j], 0.0) - 0.4
			# Sidewalk, or a narrow shoulder, up to the railing.
			var top := lift + (MapTileBuilder.CURB_H if walk else 0.0)
			var rim := top if slab else maxf(top, lift + 0.12)
			g.quad(at.call(i, sg * wide[i], low_i), at.call(j, sg * wide[j], low_j), at.call(j, sg * wide[j], rim),
				at.call(i, sg * wide[i], rim), out, side_col if not slab or foot else CONCRETE, false)
			if walk:
				g.quad(at.call(i, sg * half, top), at.call(i, sg * wide[i], top), at.call(j, sg * wide[j], top), at.call(j, sg * half, top),
					Vector3.UP, Color(StreetEdges.WALK_COLOR, StreetEdges.SQUARES), false,
					PackedVector2Array([Vector2(half, va), Vector2(wide[i], va), Vector2(wide[j], vb), Vector2(half, vb)]), walk_tex)
				if near:
					g.quad(at.call(i, sg * half, lift - 0.05), at.call(j, sg * half, lift - 0.05), at.call(j, sg * half, top),
						at.call(i, sg * half, top), -out, StreetEdges.CURB_COLOR, false)
			else:
				g.quad(at.call(i, sg * half, top), at.call(i, sg * wide[i], top), at.call(j, sg * wide[j], top), at.call(j, sg * half, top),
					Vector3.UP, CONCRETE if not foot else side_col, false)
			if slab:
				# On a wall above a lower road beside it.
				var drop := minf(-low_i, -low_j)
				if near and drop > 0.8:
					g.col.append_array([at.call(i, sg * wide[i], low_i), at.call(j, sg * wide[j], low_j), at.call(j, sg * wide[j], 0.0),
						at.call(i, sg * wide[i], low_i), at.call(j, sg * wide[j], 0.0), at.call(i, sg * wide[i], 0.0)])
				if drop < 1.3 or foot or cls == "rail":
					continue
			var mask: String = rails[s]
			if mask != "" and (mask[clampi(i - first, 0, mask.length() - 1)] == "0" or mask[clampi(j - first, 0, mask.length() - 1)] == "0"):
				continue
			if not gates.is_empty() and pts[i].distance_to(pts[j]) < 6.0:
				# A wooden walk or stairs come up here.
				var a: Vector2 = pts[i] + sides[i] * sg * wide[i]
				var b: Vector2 = pts[j] + sides[j] * sg * wide[j]
				if gates.any(func(e): return Geometry2D.get_closest_point_to_segment(e[0], a, b).distance_to(e[0]) < e[2] and absf(z[i] - e[1]) < 0.7):
					continue
			if foot or cls == "rail":
				if near:
					_handrail(g, at, i, j, sg * wide[i], sg * wide[j], lift, TIMBER if foot else STEEL)
			else:
				_parapet(g, at, i, j, sg, wide[i], wide[j], top, out, big)
			if near:
				var r0: Vector3 = at.call(i, sg * wide[i], -0.2)
				var r1: Vector3 = at.call(j, sg * wide[j], -0.2)
				var up := Vector3.UP * 1.4
				g.col.append_array([r0, r1, r1 + up, r0, r1 + up, r0 + up])
	# A wall under each end that lies on the ground, towards what the bridge crosses.
	for e in 2:
		var q := first if e == 0 else last
		if foot or (first == 0 if e == 0 else last == cnt - 1):
			continue
		var way := pts[mini(first + 1, last)] - pts[first] if e == 0 else pts[maxi(last - 1, first)] - pts[last]
		var a: Vector3 = at.call(q, -line.el[q], lift - 0.1)
		var b: Vector3 = at.call(q, line.er[q], lift - 0.1)
		var low := minf(minf(_ground(t, a), _ground(t, b)), _ground(t, (a + b) * 0.5)) - 1.5
		if low < a.y - 0.4:
			g.quad(Vector3(a.x, low, a.z), Vector3(b.x, low, b.z), b, a, Vector3(way.x, 0, way.y).normalized(), CONCRETE_DARK, near)
	for q: int in rd.get("pi", []):
		var i := _pier_at(t, pts, sides, line, first + q, first, last)
		if i < 0:
			continue
		var mid: float = (line.er[i] - line.el[i]) * 0.5
		_pier(g, t, pts[i] + sides[i] * mid, sides[i], z[i] + lift - depth, (line.er[i] + line.el[i]) * 0.5, foot, big)


## Where wooden walks end near a deck: [place, height, how near the railing may not come].
static func _walks_to(t: Dictionary, line: Dictionary) -> Array:
	var out := []
	var box := StreetEdges._box(line.pts).grow(15.0)
	for l: Dictionary in t.get("walks", {}).get("lines", []):
		for q: int in [0, l.pts.size() - 1]:
			if box.has_point(l.pts[q]):
				out.append([l.pts[q], l.z[q], l.half + 0.4])
	return out


## How thick the deck may be, so that one can walk upright on the wooden walks below it.
static func _room_below(t: Dictionary, line: Dictionary) -> float:
	var out := INF
	var pts: PackedVector2Array = line.pts
	var box := StreetEdges._box(pts)
	for l: Dictionary in t.get("walks", {}).get("lines", []):
		if not (l.box as Rect2).grow(12.0).intersects(box):
			continue
		for q in l.pts.size():
			if not box.grow(12.0).has_point(l.pts[q]):
				continue
			var on := BridgeEnds._nearest(pts, l.pts[q])
			var over: float = lerpf(line.z[on.q], line.z[on.q + 1], on.f) - l.z[q]
			if on.d < maxf(line.el[on.q], line.er[on.q]) + l.half + 1.0 and over > 1.4 and over < 5.0:
				out = minf(out, over - HEADROOM)
	return out


## The point of the line for a pier: the next one where it doesn't stand on a wooden walk. -1: there is none.
static func _pier_at(t: Dictionary, pts: PackedVector2Array, sides: PackedVector2Array, line: Dictionary, i: int, first: int, last: int) -> int:
	var keep: Dictionary = t.get("walks", {}).get("keep", {})
	if keep.is_empty():
		return i
	for by: int in [0, -1, 1, -2, 2]:
		var k := i + by
		if by != 0 and (k <= first or k >= last or pts[k].distance_to(pts[i]) > 14.0):
			continue
		var free := true
		for f in 7:
			var p: Vector2 = pts[k] + sides[k] * lerpf(-line.el[k], line.er[k], f / 6.0)
			free = free and not FrontYards.crowded(keep, p, 0.8)
		if free:
			return k
	return -1


static func _ground(t: Dictionary, p: Vector3) -> float:
	return MapTileBuilder.height_at(t, p.x, p.z)


## Solid concrete barrier with a steel rail on top.
static func _parapet(g: InteriorBuilder.Geo, at: Callable, i: int, j: int, sg: float, edge_i: float, edge_j: float, z: float,
		out: Vector3, big: bool) -> void:
	var col := GREEN if big else CONCRETE
	var h := 0.55 if big else 0.75
	var inner := sg * (edge_i - 0.28)
	var outer := sg * edge_i
	var inner_j := sg * (edge_j - 0.28)
	var outer_j := sg * edge_j
	g.quad(at.call(i, inner, z), at.call(j, inner_j, z), at.call(j, inner_j, z + h), at.call(i, inner, z + h), -out, col, false)
	g.quad(at.call(i, outer, z), at.call(j, outer_j, z), at.call(j, outer_j, z + h), at.call(i, outer, z + h), out, col, false)
	g.quad(at.call(i, inner, z + h), at.call(i, outer, z + h), at.call(j, outer_j, z + h), at.call(j, inner_j, z + h), Vector3.UP, col, false)
	var mid := sg * (edge_i - 0.14)
	_bar(g, at.call(i, mid, z + h + 0.28), at.call(j, sg * (edge_j - 0.14), z + h + 0.28), 0.05, STEEL)
	_bar(g, at.call(i, mid, z + h), at.call(i, mid, z + h + 0.3), 0.045, STEEL)


static func _handrail(g: InteriorBuilder.Geo, at: Callable, i: int, j: int, off_i: float, off_j: float, z: float, col: Color) -> void:
	for h in [0.55, 1.05]:
		_bar(g, at.call(i, off_i, z + h), at.call(j, off_j, z + h), 0.04, col)
	var a: Vector3 = at.call(i, off_i, z - 0.1)
	var b: Vector3 = at.call(j, off_j, z - 0.1)
	var n := maxi(1, roundi(a.distance_to(b) / 2.0))
	for q in n:
		var c := a.lerp(b, float(q) / n)
		_bar(g, c, c + Vector3.UP * 1.18, 0.05, col)


## Square bar from a to b, r = half its thickness.
static func _bar(g: InteriorBuilder.Geo, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var d := (b - a)
	if d.length_squared() < 1e-4:
		return
	d = d.normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var u := s.cross(d)
	for e: Vector3 in [s, u, -s, -u]:
		var f := d.cross(e)
		g.quad(a + (e + f) * r, b + (e + f) * r, b + (e - f) * r, a + (e - f) * r, e, col, false)


## Upright box centred on (c), `ax` across x half-size, seen from the sides and above.
static func _box(g: InteriorBuilder.Geo, c: Vector2, ax: Vector2, hx: float, hy: float, z0: float, z1: float, col: Color,
		solid := false) -> void:
	var ay := Vector2(-ax.y, ax.x)
	var k := [c - ax * hx - ay * hy, c + ax * hx - ay * hy, c + ax * hx + ay * hy, c - ax * hx + ay * hy]
	var nr := [-ay, ax, ay, -ax]
	for q in 4:
		var a: Vector2 = k[q]
		var b: Vector2 = k[(q + 1) % 4]
		var m: Vector2 = nr[q]
		g.quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y), Vector3(m.x, 0, m.y), col, solid)
	for up in [true, false]:
		var z := z1 if up else z0
		g.quad(Vector3(k[0].x, z, k[0].y), Vector3(k[1].x, z, k[1].y), Vector3(k[2].x, z, k[2].y), Vector3(k[3].x, z, k[3].y),
			Vector3.UP if up else Vector3.DOWN, col, false)


static func _pier(g: InteriorBuilder.Geo, t: Dictionary, c: Vector2, side: Vector2, top: float, edge: float, foot: bool,
		big: bool) -> void:
	var ground := MapTileBuilder.height_at(t, c.x, c.y) - 1.0
	if top - ground < 1.2:
		return
	if foot:
		for s in [-1.0, 1.0]:
			_box(g, c + side * (s * (edge - 0.25)), side, 0.13, 0.13, ground, top, TIMBER)
		return
	var cap := 1.1
	_box(g, c, side, edge - 0.1, 0.65, top - cap, top, CONCRETE)
	if big:
		_box(g, c, side, edge * 0.8, 1.3, ground, top - cap, CONCRETE, true)
		return
	var n := clampi(roundi(edge / 2.4), 2, 5)
	for q in n:
		var off := lerpf(-1.0, 1.0, float(q) / (n - 1)) * (edge - 1.1)
		_box(g, c + side * off, side, 0.5, 0.5, ground, top - cap, CONCRETE, true)


## Two legs with cross beams, straddling the deck.
static func _tower(g: InteriorBuilder.Geo, t: Dictionary, part: Dictionary) -> void:
	var c := Vector2(part.p[0], part.p[1])
	var d := Vector2(part.d[0], part.d[1])
	var side := Vector2(-d.y, d.x)
	var hw: float = part.hw
	var z0: float = part.z0
	var z1: float = part.z1
	var ground := MapTileBuilder.height_at(t, c.x, c.y) - 2.0
	var leg := clampf((z1 - z0) * 0.02, 1.5, 3.2)
	_box(g, c, side, hw + leg * 2.4, leg * 2.6, ground, z0 - 14.0, CONCRETE, true)
	for s in [-1.0, 1.0]:
		_box(g, c + side * (s * (hw + leg * 0.6)), side, leg, leg * 1.3, z0 - 14.0, z1, IVORY, true)
	var n := 4
	for q in n + 1:
		var z := z0 - 5.0 if q == 0 else lerpf(z0 + 12.0, z1 - 2.0, float(q - 1) / (n - 1))
		_box(g, c, side, hw + leg, leg * 0.7, z - 1.6, z + 1.6, IVORY)


static func _cable(g: InteriorBuilder.Geo, part: Dictionary, near: bool) -> void:
	var p: Array = part.p
	var a := Vector3(p[0], p[2], p[1])
	var b := Vector3(p[3], p[5], p[4])
	var r: float = part.r
	_bar(g, a, b, r if near else r * 1.5, GREEN if r > 0.5 or part.has("h") else IVORY)
	if part.has("h") and a.y - float(part.h) > 2.0:
		_bar(g, Vector3(a.x, part.h, a.z), a, 0.09 if near else 0.2, GREEN)
