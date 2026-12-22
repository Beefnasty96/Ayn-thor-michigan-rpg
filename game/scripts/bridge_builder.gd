class_name BridgeBuilder
extends RefCounted
## Bridges of one tile: decks, girders, railings and piers from the "br" roads, and the
## towers and cables of Michigan's landmark bridges ("lm"). See tools/bridges.py for the data.
## Drawn with the road material (vertex colour, road paint on the deck). Worker-thread safe.

const CONCRETE := Color(0.60, 0.59, 0.56, 0.0)
const CONCRETE_DARK := Color(0.45, 0.44, 0.42, 0.0)
const STEEL := Color(0.34, 0.38, 0.40, 0.0)
const GREEN := Color(0.16, 0.36, 0.27, 0.0)
const IVORY := Color(0.86, 0.84, 0.76, 0.0)
const PLANKS := Color(0.50, 0.40, 0.29, 0.0)
const TIMBER := Color(0.40, 0.31, 0.22, 0.0)
const FOOT := ["footway", "sidewalk", "crosswalk", "path", "cycleway", "steps", "bridleway", "pedestrian"]


## {"mesh": ArrayMesh, "shape": ConcavePolygonShape3D (near tiles)} or {} if there are none.
static func build(t: Dictionary, near: bool) -> Dictionary:
	var g := InteriorBuilder.Geo.new()
	for rd in t.vec.get("roads", []):
		if rd.has("br") and (rd.p as Array).size() >= 6:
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
	var walk := rd.has("sw")
	var half: float = rd.w * 0.5
	var lift := MapTileBuilder.road_lift(rd, style)
	var edge := half + (MapTileBuilder.SIDEWALK_W if walk else (0.15 if foot else 0.45))
	var depth := 0.35 if foot else (2.6 if big else 1.0)
	var paint: Color = style[0]
	paint.a = MapTileBuilder.road_marks(rd, style)
	if cls == "footway" or cls == "path" or cls == "cycleway":
		paint = Color(PLANKS, 0.0)
	var side_col := TIMBER if foot else (GREEN if big else CONCRETE_DARK)

	var p: Array = rd.p
	var cnt := p.size() / 3
	var keep := PackedInt32Array()
	for q in cnt:
		# Far away every third point is plenty.
		if near or q == 0 or q == cnt - 1 or q % 3 == 0:
			keep.append(q)
	var pts := PackedVector2Array()
	for q in cnt:
		pts.append(Vector2(p[q * 3], p[q * 3 + 1]))
	var fr := MapTileBuilder._frame(pts)
	var sides: PackedVector2Array = fr[0]
	var along: PackedFloat32Array = fr[1]
	var a0: float = rd.get("a", 0.0)
	var rails := [String(rd.get("rl", "")), String(rd.get("rr", ""))]
	for n in keep.size() - 1:
		var i := keep[n]
		var j := keep[n + 1]
		if pts[i].distance_to(pts[j]) < 0.02:
			continue
		var at := func(q: int, off: float, dz: float) -> Vector3:
			var c: Vector2 = pts[q] + sides[q] * off
			return Vector3(c.x, float(p[q * 3 + 2]) + dz, c.y)
		var va := a0 + along[i]
		var vb := a0 + along[j]
		# Deck, girders and underside.
		g.quad(at.call(i, -half, lift), at.call(i, half, lift), at.call(j, half, lift), at.call(j, -half, lift), Vector3.UP,
			paint, false, PackedVector2Array([Vector2(-half, va), Vector2(half, va), Vector2(half, vb), Vector2(-half, vb)]))
		g.quad(at.call(i, -edge, lift - depth), at.call(i, edge, lift - depth), at.call(j, edge, lift - depth),
			at.call(j, -edge, lift - depth), Vector3.DOWN, side_col, false)
		if near:
			# Walkable surface, level with the ground roads' collision (paint floats a little above).
			var c0: Vector3 = at.call(i, -edge, 0.0)
			var c1: Vector3 = at.call(i, edge, 0.0)
			var c2: Vector3 = at.call(j, edge, 0.0)
			var c3: Vector3 = at.call(j, -edge, 0.0)
			g.col.append_array([c0, c1, c2, c0, c2, c3])
		for s in 2:
			var sg := -1.0 if s == 0 else 1.0
			var out := Vector3(sides[i].x, 0, sides[i].y) * sg
			g.quad(at.call(i, sg * edge, lift - depth), at.call(j, sg * edge, lift - depth), at.call(j, sg * edge, lift + 0.12),
				at.call(i, sg * edge, lift + 0.12), out, side_col, false)
			# Sidewalk, or a narrow shoulder, up to the railing.
			var top := lift + (MapTileBuilder.CURB_H if walk else 0.0)
			g.quad(at.call(i, sg * half, top), at.call(i, sg * edge, top), at.call(j, sg * edge, top), at.call(j, sg * half, top),
				Vector3.UP, CONCRETE if not foot else side_col, false)
			if walk and near:
				g.quad(at.call(i, sg * half, lift - 0.05), at.call(j, sg * half, lift - 0.05), at.call(j, sg * half, top),
					at.call(i, sg * half, top), -out, CONCRETE, false)
			var mask: String = rails[s]
			if mask != "" and (mask[i] == "0" or mask[mini(j, mask.length() - 1)] == "0"):
				continue
			if foot or cls == "rail":
				if near:
					_handrail(g, at, i, j, sg * edge, lift, out, TIMBER if foot else STEEL)
			else:
				_parapet(g, at, i, j, sg, edge, top, out, big)
			if near:
				var r0: Vector3 = at.call(i, sg * edge, -0.2)
				var r1: Vector3 = at.call(j, sg * edge, -0.2)
				var up := Vector3.UP * 1.4
				g.col.append_array([r0, r1, r1 + up, r0, r1 + up, r0 + up])
	for q in rd.get("pi", []):
		_pier(g, t, pts[int(q)], sides[int(q)], float(p[int(q) * 3 + 2]) + lift - depth, edge, foot, big)


## Solid concrete barrier with a steel rail on top.
static func _parapet(g: InteriorBuilder.Geo, at: Callable, i: int, j: int, sg: float, edge: float, z: float,
		out: Vector3, big: bool) -> void:
	var col := GREEN if big else CONCRETE
	var h := 0.55 if big else 0.75
	var inner := sg * (edge - 0.28)
	var outer := sg * edge
	g.quad(at.call(i, inner, z), at.call(j, inner, z), at.call(j, inner, z + h), at.call(i, inner, z + h), -out, col, false)
	g.quad(at.call(i, outer, z), at.call(j, outer, z), at.call(j, outer, z + h), at.call(i, outer, z + h), out, col, false)
	g.quad(at.call(i, inner, z + h), at.call(i, outer, z + h), at.call(j, outer, z + h), at.call(j, inner, z + h), Vector3.UP, col, false)
	var mid := sg * (edge - 0.14)
	_bar(g, at.call(i, mid, z + h + 0.28), at.call(j, mid, z + h + 0.28), 0.05, STEEL)
	_bar(g, at.call(i, mid, z + h), at.call(i, mid, z + h + 0.3), 0.045, STEEL)


static func _handrail(g: InteriorBuilder.Geo, at: Callable, i: int, j: int, off: float, z: float, _out: Vector3,
		col: Color) -> void:
	for h in [0.55, 1.05]:
		_bar(g, at.call(i, off, z + h), at.call(j, off, z + h), 0.04, col)
	var a: Vector3 = at.call(i, off, z - 0.1)
	var b: Vector3 = at.call(j, off, z - 0.1)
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
