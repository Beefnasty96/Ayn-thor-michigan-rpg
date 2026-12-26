class_name SewerKit
extends RefCounted
## Builds what Sewers has planned: one mesh and one collision shape for each chamber, tunnel and passage. Drawn by
## sewer.gdshader: COLOR as everywhere (Surfaces), UV in meters, UV2 = [what it is (SHOWN ...), height over the floor].
## Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const SHOWN := 0.0
const SEWAGE := 1.0
const LAMP := 2.0                ## the glass of the lamp in the ceiling
const FLUE := 3.0                ## in a shaft: UV2.y is how far down it is
const DARK := 4.0                ## mouths of pipes

const SPRING := 1.10             ## where the vault begins
const CROWN := 2.60
const STEPS := 9
const GUTTER := 0.72             ## half the channel's width
const DEEP := 0.30               ## its depth
const LEVEL := -0.15             ## of the sewage
const PIPE := 0.055

const BRICKS := [Color(0.42, 0.30, 0.25, S.BRICK_SOOT / 255.0), Color(0.46, 0.36, 0.30, S.BRICK_OLD / 255.0), Color(0.40, 0.33, 0.28, S.BRICK_COMMON / 255.0), Color(0.47, 0.41, 0.34, S.BRICK_ENGLISH / 255.0)]
const WALKWAY := Color(0.40, 0.39, 0.36, S.CONCRETE_OLD / 255.0)
const CEILING := Color(0.44, 0.43, 0.40, S.CONCRETE_OLD / 255.0)
const BOTTOM := Color(0.24, 0.22, 0.17, S.CONCRETE_CRACKED / 255.0)
const SMOOTH := Color(0.46, 0.45, 0.42, S.CONCRETE_OLD / 255.0)
const IRON := Color(0.30, 0.22, 0.18, S.F_METAL / 255.0)


class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var col := PackedVector3Array()

	## p0-p1-p2-p3 in order; a normal for all, or one for each edge p0-p3 and p1-p2.
	func quad(p: Array, nrm: Vector3, color: Color, uvs: Array, what: float, low: float, high: float, collide := true, nrm2 := Vector3.INF) -> void:
		var i := v.size()
		var second := nrm if nrm2 == Vector3.INF else nrm2
		v.append_array(PackedVector3Array(p))
		n.append_array([nrm, nrm, second, second] if nrm2 != Vector3.INF else [nrm, nrm, nrm, nrm])
		for _q in 4:
			c.append(color)
		uv.append_array(PackedVector2Array(uvs))
		uv2.append_array([Vector2(what, low), Vector2(what, low), Vector2(what, high), Vector2(what, high)])
		MapTileBuilder._add_tri(idx, v, i, i + 1, i + 2, nrm + second)
		MapTileBuilder._add_tri(idx, v, i, i + 2, i + 3, nrm + second)
		if collide:
			col.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])

	## An upright wall from a to b, z0 to z1, seen from `nrm`. over: the floor it is measured from.
	func wall(a: Vector2, b: Vector2, z0: float, z1: float, nrm: Vector2, color: Color, over: float, x0 := 0.0, collide := true, what := SHOWN) -> void:
		if z1 - z0 < 0.002 or a.distance_to(b) < 0.002:
			return
		var x1 := x0 + a.distance_to(b)
		quad([Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y)], Vector3(nrm.x, 0, nrm.y), color,
			[Vector2(x0, z0 - over), Vector2(x1, z0 - over), Vector2(x1, z1 - over), Vector2(x0, z1 - over)], what, z0 - over, z1 - over, collide)

	func flat(poly: PackedVector2Array, z: float, up: bool, color: Color, what := SHOWN, height := 1.0, collide := true) -> void:
		var tri := Geometry2D.triangulate_polygon(poly)
		var i := v.size()
		for p in poly:
			v.append(Vector3(p.x, z, p.y))
			n.append(Vector3.UP if up else Vector3.DOWN)
			c.append(color)
			uv.append(p)
			uv2.append(Vector2(what, height))
		for q in range(0, tri.size(), 3):
			MapTileBuilder._add_tri(idx, v, i + tri[q], i + tri[q + 1], i + tri[q + 2], Vector3.UP if up else Vector3.DOWN)
			if collide:
				for k in 3:
					col.append(Vector3(poly[tri[q + k]].x, z, poly[tri[q + k]].y))

	## A long thin box.
	func bar(a: Vector3, b: Vector3, wide: float, high: float, color: Color, over: float) -> void:
		var d := (b - a).normalized()
		var right := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := right.cross(d)
		var long := a.distance_to(b)
		for e: Array in [[right * wide * 0.5, up * high * 0.5], [-right * wide * 0.5, up * high * 0.5], [up * high * 0.5, right * wide * 0.5], [-up * high * 0.5, right * wide * 0.5]]:
			quad([a + e[0] - e[1], b + e[0] - e[1], b + e[0] + e[1], a + e[0] + e[1]], (e[0] as Vector3).normalized(), color,
				[Vector2(0, 0), Vector2(long, 0), Vector2(long, high), Vector2(0, high)], SHOWN, a.y - over, b.y - over, false)

	func result() -> Dictionary:
		var out := {"mesh": null, "shape": null}
		if not idx.is_empty():
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_COLOR] = c
			arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_TEX_UV2] = uv2
			arr[Mesh.ARRAY_INDEX] = idx
			out.mesh = ArrayMesh.new()
			out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if not col.is_empty():
			out.shape = ConcavePolygonShape3D.new()
			out.shape.backface_collision = true
			out.shape.set_faces(col)
		return out


static func bricks(p: Vector2) -> Color:
	# (The same through a whole quarter.)
	return BRICKS[absi(hash(Vector2i((p / 260.0).floor()))) % BRICKS.size()]


## Points of the vault from the left springing to the right one: [across, up].
static func arch(half: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in STEPS + 1:
		var a := PI * (1.0 - float(q) / STEPS)
		out.append(Vector2(cos(a) * half, SPRING + sin(a) * (CROWN - SPRING)))
	return out


static func build(s: Dictionary, what: String, n: int) -> Dictionary:
	match what:
		"n": return chamber(s, n)
		"e": return tunnel(s, n)
	return passage(s, n)


# ------------------------------------------------------------------ tunnels

static func tunnel(s: Dictionary, k: int) -> Dictionary:
	var g := Buf.new()
	var e: Dictionary = s.edges[k]
	var pts: PackedVector2Array = e.pts
	var side: PackedVector2Array = e.side
	var z: PackedFloat32Array = e.z
	var brick := bricks(pts[pts.size() / 2])
	# The outline, once round: [across (share of half), up, turned to (across, up), texture position, colour, walls]
	var lines := []
	var vault := arch(1.0)
	var l0 := vault[0]
	lines.append([Vector2(-1.0, 0.0), Vector2(-1.0, SPRING), Vector2(1, 0), Vector2(1, 0), 0.0, SPRING, brick])
	var along := SPRING
	for q in STEPS:
		var a := vault[q]
		var b := vault[q + 1]
		var long := (a * Vector2(Sewers.HALF, 1)).distance_to(b * Vector2(Sewers.HALF, 1))
		lines.append([a, b, _inward(q), _inward(q + 1), along, along + long, brick])
		along += long
	lines.append([Vector2(1.0, SPRING), Vector2(1.0, 0.0), Vector2(-1, 0), Vector2(-1, 0), along, along + SPRING, brick])
	var w := GUTTER / Sewers.HALF
	for m: float in [-1.0, 1.0]:
		lines.append([Vector2(m, 0.0), Vector2(m * w, 0.0), Vector2(0, 1), Vector2(0, 1), 0.0, Sewers.HALF - GUTTER, WALKWAY])
		lines.append([Vector2(m * w, 0.0), Vector2(m * w, -DEEP), Vector2(-m, 0), Vector2(-m, 0), 0.0, DEEP, WALKWAY])
	lines.append([Vector2(-w, -DEEP), Vector2(w, -DEEP), Vector2(0, 1), Vector2(0, 1), 0.0, GUTTER * 2.0, BOTTOM])
	lines.append([Vector2(-w, LEVEL), Vector2(w, LEVEL), Vector2(0, 1), Vector2(0, 1), 0.0, GUTTER * 2.0, Color(0.20, 0.19, 0.11, S.CONCRETE_OLD / 255.0)])
	var far := 0.0
	var right := 1.0
	for q in pts.size() - 1:
		var step := pts[q].distance_to(pts[q + 1])
		var place := func(o: Vector2, m: int) -> Vector3:
			var p := pts[m] + side[m] * o.x
			return Vector3(p.x, z[m] + o.y, p.y)
		for n in lines.size():
			var l: Array = lines[n]
			var water := n == lines.size() - 1
			var out := (side[q] + side[q + 1]).normalized()
			var n0 := Vector3(out.x * l[2].x, l[2].y, out.y * l[2].x)
			var n1 := Vector3(out.x * l[3].x, l[3].y, out.y * l[3].x)
			# (Texture: upright bricks along the tunnel.)
			var uvs := [Vector2(far, l[4]), Vector2(far + step, l[4]), Vector2(far + step, l[5]), Vector2(far, l[5])]
			g.quad([place.call(l[0], q), place.call(l[0], q + 1), place.call(l[1], q + 1), place.call(l[1], q)], n0, l[6], uvs, SEWAGE if water else SHOWN, l[0].y, l[1].y, not water, n1)
		far += step
	right = right if hash(pts[0].round()) % 2 == 0 else -1.0
	# A pipe along the wall, and the mouths of drains.
	var reach := (Sewers.HALF - 0.17) / Sewers.HALF * right
	for q in pts.size() - 1:
		var a := pts[q] + side[q] * reach
		var b := pts[q + 1] + side[q + 1] * reach
		g.bar(Vector3(a.x, z[q] + 1.52, a.y), Vector3(b.x, z[q + 1] + 1.52, b.y), PIPE * 2.0, PIPE * 2.0, IRON, z[q])
		if q % 2 == 1:
			var c := a + side[q].normalized() * right * 0.10
			g.bar(Vector3(a.x, z[q] + 1.44, a.y), Vector3(c.x, z[q] + 1.44, c.y), 0.05, 0.03, IRON, z[q])
	far = 0.0
	var next := 5.0 + float(absi(hash(pts[0].round())) % 70) * 0.1
	for q in pts.size() - 1:
		var step := pts[q].distance_to(pts[q + 1])
		while next < far + step:
			var f := (next - far) / step
			var m := -right if absi(hash(Vector2i(k, int(next)))) % 3 > 0 else right
			var way := (side[q] + side[q + 1]).normalized() * m
			var p := pts[q].lerp(pts[q + 1], f) + side[q].lerp(side[q + 1], f) * m
			_mouth(g, p, way, lerpf(z[q], z[q + 1], f), 0.13 + 0.05 * (absi(hash(Vector2i(int(next), k))) % 3))
			next += 9.0 + float(absi(hash(Vector2i(k + 7, int(next)))) % 130) * 0.1
		far += step
	return g.result()


## The way the vault faces at point q of arch().
static func _inward(q: int) -> Vector2:
	var a := PI * (1.0 - float(q) / STEPS)
	return Vector2(-cos(a) / Sewers.HALF, -sin(a) / (CROWN - SPRING)).normalized()


## The mouth of a drain in the wall at p; `way`: into the wall.
static func _mouth(g: Buf, p: Vector2, way: Vector2, z: float, r: float) -> void:
	var up := 0.62
	var x := way.orthogonal()
	var ring := func(k: int, rad: float, out: float) -> Vector3:
		var a := TAU * k / 10.0
		var at := p - way * out + x * cos(a) * rad
		return Vector3(at.x, z + up + sin(a) * rad, at.y)
	var face := Vector3(-way.x, 0, -way.y)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var n := Vector3(x.x * cos(a), sin(a), x.y * cos(a))
		g.quad([ring.call(k, r + 0.05, 0.0), ring.call(k + 1, r + 0.05, 0.0), ring.call(k + 1, r + 0.05, 0.07), ring.call(k, r + 0.05, 0.07)], n, SMOOTH, [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], SHOWN, up, up, false)
		g.quad([ring.call(k, r, 0.07), ring.call(k + 1, r, 0.07), ring.call(k + 1, r + 0.05, 0.07), ring.call(k, r + 0.05, 0.07)], face, SMOOTH, [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.05), Vector2(0, 0.05)], SHOWN, up, up, false)
		g.quad([ring.call(k, 0.0, 0.03), ring.call(k, r, 0.03), ring.call(k + 1, r, 0.03), ring.call(k + 1, 0.0, 0.03)], face, SMOOTH, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], DARK, up, up, false)


## Closes a tunnel at the border where nothing goes on behind it.
static func bulkhead(s: Dictionary, end: Dictionary) -> Dictionary:
	var g := Buf.new()
	var e: Dictionary = s.edges[end.edge]
	var q: int = 0 if int(end.end) == 0 else e.pts.size() - 1
	var p: Vector2 = e.pts[q]
	var side: Vector2 = e.side[q]
	var z: float = e.z[q]
	var into: Vector2 = (e.pts[1] - p if q == 0 else e.pts[q - 1] - p).normalized()
	p += into * 0.04
	var ring := [Vector2(-1, -DEEP)]
	ring.append_array(Array(arch(1.0)))
	ring.append(Vector2(1, -DEEP))
	for k in ring.size() - 1:
		var a: Vector2 = ring[k]
		var b: Vector2 = ring[k + 1]
		var pa := p + side * a.x
		var pb := p + side * b.x
		if absf(a.x - b.x) < 0.001:
			continue
		g.quad([Vector3(pa.x, z - DEEP, pa.y), Vector3(pb.x, z - DEEP, pb.y), Vector3(pb.x, z + b.y, pb.y), Vector3(pa.x, z + a.y, pa.y)], Vector3(into.x, 0, into.y), CEILING,
			[Vector2(a.x, -DEEP) * 1.0, Vector2(b.x, -DEEP), b, a], SHOWN, -DEEP, 1.5)
	return g.result()


# ------------------------------------------------------------------ chambers

## The wall of a chamber: [[corner, what the side from here to the next one is: -1 wall, or number of the way]].
static func outline(n: Dictionary) -> Array:
	var c: Vector2 = n.p
	var rc: float = n.rc
	var marks := []                  # [angle, way that begins here or -1, end of one]
	var add := func(dir: Vector2, half: float, way: int) -> void:
		var h := asin(half / rc)
		marks.append([fposmod(dir.angle() - h, TAU), way, 2.0 * h])
	for w in n.ways.size():
		add.call(n.ways[w].dir, n.ways[w].half, w)
	if n.has("ladder"):
		add.call(n.ladder["in"], ladder_half(n), -2)
	marks.sort_custom(func(x, y): return x[0] < y[0])
	var out := []
	for m in marks.size():
		var a: float = marks[m][0]
		out.append([c + Vector2.from_angle(a) * rc, marks[m][1]])
		var from: float = a + float(marks[m][2])
		var to: float = float(marks[m + 1][0]) if m + 1 < marks.size() else float(marks[0][0]) + TAU
		if to - from < 0.01:
			continue
		var many := maxi(1, ceili((to - from) / (0.42 if rc > 2.0 else 0.7)))
		for k in many:
			out.append([c + Vector2.from_angle(lerpf(from, to, float(k) / many)) * rc, -1])
	return out


static func ladder_half(n: Dictionary) -> float:
	return 0.5 if n.has("small") else Sewers.LADDER


static func chamber(s: Dictionary, k: int) -> Dictionary:
	var g := Buf.new()
	var n: Dictionary = s.nodes[k]
	var c: Vector2 = n.p
	var z: float = n.z
	var top := z + float(n.high)
	var small: bool = n.has("small")
	var brick := bricks(c) if not small else SMOOTH
	var ring := PackedVector2Array()
	var line := outline(n)
	for e: Array in line:
		ring.append(e[0])
	# The walls.
	var x := 0.0
	for q in line.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var inward := (c - (a + b) * 0.5).normalized()
		var way: int = line[q][1]
		if way < 0:
			g.wall(a, b, z, top, inward, brick, z, x)
		elif n.ways[way].has("edge"):
			# Over the vault.
			var side := (b - a) * 0.5
			var mid := (a + b) * 0.5
			var vault := arch(1.0)
			for m in STEPS:
				var p0 := vault[m]
				var p1 := vault[m + 1]
				var q0 := mid + side * p0.x
				var q1 := mid + side * p1.x
				g.quad([Vector3(q0.x, z + p0.y, q0.y), Vector3(q1.x, z + p1.y, q1.y), Vector3(q1.x, top, q1.y), Vector3(q0.x, top, q0.y)], Vector3(inward.x, 0, inward.y), brick,
					[Vector2(x + p0.x, p0.y), Vector2(x + p1.x, p1.y), Vector2(x + p1.x, top - z), Vector2(x + p0.x, top - z)], SHOWN, 1.5, top - z)
		else:
			g.wall(a, b, z + Sewers.PASS_HIGH, top, inward, brick, z, x)
		x += a.distance_to(b)
	# The floor, with the channels through it.
	var gutter := PackedVector2Array()
	if not small:
		gutter = Sewers.circle(c, GUTTER, 16)
		for w: Dictionary in n.ways:
			if w.has("edge"):
				var d: Vector2 = w.dir
				var o := d.orthogonal() * GUTTER
				var strip := PackedVector2Array([c - o, c + d * (float(w.far) + 0.02) - o, c + d * (float(w.far) + 0.02) + o, c + o])
				var all := Geometry2D.merge_polygons(gutter, strip)
				gutter = all[0]
				for part in all:
					if part.size() > 2 and absf(InteriorBuilder._signed_area(part)) > absf(InteriorBuilder._signed_area(gutter)):
						gutter = part
	if gutter.is_empty():
		g.flat(ring, z, true, WALKWAY, SHOWN, 0.0)
	else:
		for part in Geometry2D.clip_polygons(ring, gutter):
			g.flat(part, z, true, WALKWAY, SHOWN, 0.0)
		var bed := Geometry2D.intersect_polygons(ring, gutter)
		for part in bed:
			g.flat(part, z - DEEP, true, BOTTOM, SHOWN, -DEEP)
			g.flat(part, z + LEVEL, true, Color(0.20, 0.19, 0.11, S.CONCRETE_OLD / 255.0), SEWAGE, LEVEL, false)
			var turn := InteriorBuilder._signed_area(part) > 0.0
			for q in part.size():
				var a := part[q]
				var b := part[(q + 1) % part.size()]
				var m := (a + b) * 0.5
				if n.ways.any(func(w): return w.has("edge") and absf((m - c).dot(w.dir) - float(w.far)) < 0.03 and absf((b - a).normalized().dot(w.dir)) < 0.1):
					continue                   # the tunnel goes on here
				var i := (b - a).normalized().orthogonal() * (-1.0 if turn else 1.0)
				g.wall(a, b, z - DEEP, z, i, WALKWAY, z)
	# The ceiling, and the shaft through it.
	if not n.has("ladder"):
		g.flat(ring, top, false, CEILING, SHOWN, 2.0)
	else:
		var p: Vector2 = n.ladder.body
		holed(g, ring, p, top, false, CEILING)
		shaft(g, p, top, n.top)
	if float(n.get("lamp", 0.0)) != 0.0 or (not small and absi(hash(c.round())) % 3 > 0):
		_lamp(g, c, top, float(n.get("lamp", 0.0)) != 0.0)
	var out := g.result()
	if n.has("ladder"):
		out["ladder"] = n.ladder
	return out


## A flat polygon with a round hole (Sewers.SHAFT) around p.
static func holed(g: Variant, poly: PackedVector2Array, p: Vector2, z: float, up: bool, color: Color) -> void:
	for part in around_hole(poly, p):
		g.flat(part, z, up, color)


static func around_hole(poly: PackedVector2Array, p: Vector2) -> Array:
	var r := Sewers.SHAFT * cos(PI / 12.0)            # the flat sides of the shaft
	var out := RoofAccess.cut_out(poly, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0))
	var round_ := Sewers.circle(p, Sewers.SHAFT)
	for q in 4:
		var corner := p + Vector2(1.0 if q in [0, 3] else -1.0, 1.0 if q < 2 else -1.0) * r
		var bit := PackedVector2Array([corner])
		for k in 3:                                    # (corners of the ring lie at 15, 45, 75 degrees)
			bit.append(round_[(q * 3 + 2 - k) % 12])
		out.append(bit)
	return _sewn(out)


## The same pieces with the corners of their neighbors put into their edges, or specks of light show at the seams.
static func _sewn(parts: Array) -> Array:
	var out := []
	for part: PackedVector2Array in parts:
		var more := PackedVector2Array()
		for q in part.size():
			var a := part[q]
			var b := part[(q + 1) % part.size()]
			more.append(a)
			var on := []
			for other: PackedVector2Array in parts:
				for p in other:
					if p.distance_to(a) > 0.002 and p.distance_to(b) > 0.002 and Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 0.0005:
						if not on.any(func(o): return o.distance_to(p) < 0.002):
							on.append(p)
			on.sort_custom(func(m, n): return m.distance_squared_to(a) < n.distance_squared_to(a))
			more.append_array(PackedVector2Array(on))
		out.append(more if _covered(more) > _covered(part) - 0.0005 else part)
	return out


## How many square meters its triangles have.
static func _covered(poly: PackedVector2Array) -> float:
	var sum := 0.0
	var tris := Geometry2D.triangulate_polygon(poly)
	for q in range(0, tris.size(), 3):
		sum += absf((poly[tris[q + 1]] - poly[tris[q]]).cross(poly[tris[q + 2]] - poly[tris[q]])) * 0.5
	return sum


## The shaft from the ceiling (z0) up to the cover.
static func shaft(g: Buf, p: Vector2, z0: float, z1: float) -> void:
	var ring := Sewers.circle(p, Sewers.SHAFT)
	for q in 12:
		var a := ring[q]
		var b := ring[(q + 1) % 12]
		var nrm := (p - (a + b) * 0.5).normalized()
		var x := q * a.distance_to(b)
		var y := z0
		while y < z1 - 0.01:
			# (In pieces: the light of day fades on the way down.)
			var e := minf(y + 1.5, z1)
			var i := g.v.size()
			g.wall(a, b, y, e, nrm, SMOOTH, z0, x, true, FLUE)
			for k in 4:
				g.uv2[i + k] = Vector2(FLUE, z1 - (y if k < 2 else e))
			y = e


## A lamp in a cage under the ceiling.
static func _lamp(g: Buf, c: Vector2, top: float, burns: bool) -> void:
	g.bar(Vector3(c.x, top, c.y), Vector3(c.x, top - 0.10, c.y), 0.16, 0.16, IRON, top - 3.0)
	for q in 4:
		var d := Vector2.from_angle(TAU * q / 4.0) * 0.075
		g.bar(Vector3(c.x + d.x, top - 0.10, c.y + d.y), Vector3(c.x + d.x, top - 0.27, c.y + d.y), 0.008, 0.008, IRON, top - 3.0)
	var r := 0.05
	for q in 6:
		var a := Vector2.from_angle(TAU * q / 6.0)
		var b := Vector2.from_angle(TAU * (q + 1) / 6.0)
		var m := (a + b).normalized()
		g.quad([Vector3(c.x + a.x * r, top - 0.24, c.y + a.y * r), Vector3(c.x + b.x * r, top - 0.24, c.y + b.y * r), Vector3(c.x + b.x * r, top - 0.10, c.y + b.y * r), Vector3(c.x + a.x * r, top - 0.10, c.y + a.y * r)],
			Vector3(m.x, 0, m.y), Color(0.9, 0.86, 0.7, S.PAINT / 255.0), [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.14), Vector2(0, 0.14)], LAMP if burns else SHOWN, 2.7, 2.8, false)
		g.quad([Vector3(c.x, top - 0.27, c.y), Vector3(c.x + a.x * r, top - 0.24, c.y + a.y * r), Vector3(c.x + b.x * r, top - 0.24, c.y + b.y * r), Vector3(c.x, top - 0.27, c.y)],
			Vector3(m.x * 0.4, -1, m.y * 0.4).normalized(), Color(0.9, 0.86, 0.7, S.PAINT / 255.0), [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.05), Vector2(0, 0.05)], LAMP if burns else SHOWN, 2.7, 2.7, false)


# ------------------------------------------------------------------ passages

static func passage(s: Dictionary, k: int) -> Dictionary:
	var g := Buf.new()
	var l: Dictionary = s.links[k]
	var from: Dictionary = s.nodes[l.node]
	var to: Dictionary = s.nodes[l.end]
	var far := func(n: Dictionary) -> float: return n.ways.filter(func(w): return int(w.get("pass", -1)) == k)[0].far
	var d: Vector2 = l.dir
	var a: Vector2 = from.p + d * float(far.call(from))
	var b: Vector2 = to.p - d * float(far.call(to))
	var o := d.orthogonal() * Sewers.NARROW
	var z: float = from.z
	var floor_ := PackedVector2Array([a - o, b - o, b + o, a + o])
	g.flat(floor_, z, true, WALKWAY, SHOWN, 0.0)
	g.flat(floor_, z + Sewers.PASS_HIGH, false, CEILING, SHOWN, 2.0)
	for m: float in [1.0, -1.0]:
		g.wall(a + o * m, b + o * m, z, z + Sewers.PASS_HIGH, -o.normalized() * m, SMOOTH, z)
	var e := o * 0.84
	g.bar(Vector3(a.x + e.x, z + 2.02, a.y + e.y), Vector3(b.x + e.x, z + 2.02, b.y + e.y), 0.07, 0.07, IRON, z)
	return g.result()
