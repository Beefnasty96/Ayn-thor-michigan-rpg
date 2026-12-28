class_name BoardwalkKit
extends RefCounted
## Draws the wooden walkways of a tile (Boardwalks): decks of boards, beams and piles under them, railings, stairs,
## benches. All decks at about the same height are one surface: what lies on another one is cut away, and the
## railing follows the outline of them all, open only where a path goes on. Worker threads.

const TILE := 1000.0
const PIECES := 4                ## a tile has 4 x 4 pieces with their own meshes
const SHARP := 0.72               ## lines that turn more than this (cosine) get a round piece at the bend
const VIEW_RAILS := 260.0        ## railings and benches are hidden farther away (from the middle of a piece: more)
const CELL := 6.0
const LEVEL := 0.8               ## surfaces closer in height than this are one deck
const LIFT := 0.02               ## as high as the paint of roads lies over the ground
const THICK := 0.26              ## edge beam
const RAIL := 1.07
const POST := 2.0                ## at most this far apart
const IN := 0.08                 ## posts stand this far inside of the edge
const PILES := 3.2
const SAWN := [Color(0.52, 0.41, 0.29), Color(0.47, 0.42, 0.35), Color(0.56, 0.40, 0.26)]      ## treated pine, weathered, cedar
const STONE := Color(0.62, 0.61, 0.58)

static var _material: ShaderMaterial
static var _tones: FastNoiseLite

var t: Dictionary
var near: bool
var shapes := []                 # {"poly", "z": per corner, "uv", "a", "way", "za", "zb", "long", "own", "line", "q", "area", "edges": which are outside, "open"}
var grid := {}                   # cell -> shapes
var rims := []                   # the outline: [from, to (Vector3), outwards (Vector2), railing?, stone?]
var decks := {}                  # piece -> Mesher
var rails := {}
var walk := PackedVector3Array() ## what one walks on
var stop := PackedVector3Array() ## railings


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/boardwalk.gdshader")
	return _material


## Made on the main thread.
static func prepare() -> void:
	material()
	if _tones == null:
		_tones = FastNoiseLite.new()
		_tones.seed = 19
		_tones.frequency = 1.0 / 900.0


## {"decks": [ArrayMesh], "rails": [ArrayMesh], "walk": faces, "open": shape or null}, {} without any.
static func build(tile: Dictionary, near_: bool) -> Dictionary:
	if not tile.has("walks"):
		return {}
	var k := BoardwalkKit.new()
	k.t = tile
	k.near = near_
	var here := Rect2(0, 0, TILE, TILE)
	for l: Dictionary in tile.walks.lines:
		if l.own or near_ and here.grow(8.0).intersects(l.box):
			k._line(l)
	if near_:
		k._joints(tile.walks.lines)
		for b: Dictionary in tile.walks.bays:
			k._bay(b)
		k._index()
		k._outline()
		k._surface()
		k._railings()
		for b: Dictionary in tile.walks.bays:
			k._bench(b)
		for l: Dictionary in tile.walks.lines:
			if l.own:
				k._under(l)
	else:
		k._simple()
	var out := {"decks": [], "rails": [], "walk": k.walk, "open": FenceKit._shape(k.stop)}
	for m: Mesher in k.decks.values():
		out.decks.append(m.done())
	for m: Mesher in k.rails.values():
		out.rails.append(m.done())
	return out


static func show(node: Node3D, res: Dictionary) -> void:
	for part: String in ["decks", "rails"]:
		for mesh: ArrayMesh in res.get(part, []):
			var mi := MeshInstance3D.new()
			mi.name = "Boardwalk_" + part
			mi.mesh = mesh
			mi.material_override = material()
			if part == "rails":
				mi.visibility_range_end = VIEW_RAILS + 180.0
			node.add_child(mi)
	if res.get("open") != null:
		var body := StaticBody3D.new()
		body.name = "Boardwalk_open"
		body.collision_layer = FenceKit.OPEN_LAYER
		body.collision_mask = 0
		body.add_to_group("fences")                # one can climb over a railing
		var faces := CollisionShape3D.new()
		faces.shape = res.open
		body.add_child(faces)
		node.add_child(body)


# ------------------------------------------------------------------ the pieces of deck

func _h(p: Vector2) -> float:
	return MapTileBuilder.height_at(t, p.x, p.y)


func _line(l: Dictionary) -> void:
	var pts: PackedVector2Array = l.pts
	var last := pts.size() - 1
	var half: float = l.half
	var ways := PackedVector2Array()
	for q in last:
		ways.append((pts[q + 1] - pts[q]).normalized())
	# Per point and side: where the edge runs, before and after it (they differ at a sharp bend).
	var before := PackedVector2Array()
	var after := PackedVector2Array()
	var sharp := {}
	for q in last + 1:
		var a: Vector2 = ways[maxi(q - 1, 0)]
		var b: Vector2 = ways[mini(q, last - 1)]
		var na := Vector2(-a.y, a.x)
		var nb := Vector2(-b.y, b.x)
		var c := a.dot(b)
		if c > SHARP:
			var n := (na + nb).normalized()
			n /= maxf(n.dot(nb), 0.5)
			before.append(n)
			after.append(n)
		else:
			before.append(na)
			after.append(nb)
			sharp[q] = true
	l["sharp"] = sharp
	var along := 0.0
	var stairs := []
	for q in last:
		var long := pts[q].distance_to(pts[q + 1])
		var rise: float = absf(l.z[q + 1] - l.z[q]) / maxf(long, 0.01)
		if l.stairs and rise > 0.13 and long > 0.05:
			stairs.append(q)
		var na := after[q] * half
		var nb := before[q + 1] * half
		# Corners against the clock as seen from above (v runs south): left is -n.
		var poly := PackedVector2Array([pts[q] - na, pts[q] + na, pts[q + 1] + nb, pts[q + 1] - nb])
		var edges := [q == 0 or sharp.has(q), true, q == last - 1 or sharp.has(q + 1), true]
		shapes.append({"poly": poly, "z": [l.z[q], l.z[q], l.z[q + 1], l.z[q + 1]],
			"uv": PackedVector2Array([Vector2(-half, along), Vector2(half, along), Vector2(half, along + long), Vector2(-half, along + long)]), "u0": along,
			"a": pts[q], "way": ways[q], "za": l.z[q], "zb": l.z[q + 1], "long": long, "own": l.own, "line": l, "q": q, "area": long * half * 2.0, "edges": edges, "open": [_goes_on(l, 0) if q == 0 else false, false, _goes_on(l, 1) if q == last - 1 else false, false],
			"stairs": l.stairs and rise > 0.13, "stone": l.stone})
		along += long


## Does the walk end on the ground or at a road there?
func _goes_on(l: Dictionary, end: int) -> bool:
	var q: int = 0 if end == 0 else l.pts.size() - 1
	var p: Vector2 = l.pts[q]
	if l.ends[end]:
		return true
	return p.x > 0.0 and p.y > 0.0 and p.x < TILE and p.y < TILE and l.z[q] - _h(p) < 0.35


## Round pieces where lines meet and at sharp bends.
func _joints(lines: Array) -> void:
	var found := {}                  # joint -> [half, way, place, height, lines]
	for l: Dictionary in lines:
		if not l.own and not l.box.grow(8.0).intersects(Rect2(0, 0, TILE, TILE)):
			continue
		var last: int = l.pts.size() - 1
		for q in last + 1:
			if q > 0 and q < last and not l.sharp.has(q) and not l.joints.has(l.node[q]):
				continue
			var n: int = l.node[q]
			var way: Vector2 = (l.pts[mini(q + 1, last)] - l.pts[maxi(q - 1, 0)]).normalized()
			if not found.has(n):
				found[n] = [0.0, way, l.pts[q], l.z[q], 0, l, false]
			var f: Array = found[n]
			f[4] += 1 if q == 0 or q == last else 2
			f[6] = f[6] or l.sharp.has(q)
			if l.half > f[0]:
				f[0] = l.half
				f[1] = way
				f[5] = l
	for f: Array in found.values():
		if f[4] < 2:
			continue
		var r: float = f[0] * 0.998
		var poly := PackedVector2Array()
		var uv := PackedVector2Array()
		for k in 8:
			var o := Vector2.from_angle(TAU * (k + 0.5) / 8.0) * r
			var w: Vector2 = f[1]
			poly.append(f[2] + w * o.y - Vector2(-w.y, w.x) * o.x)
			uv.append(Vector2(-o.x, o.y))
		if Geometry2D.is_polygon_clockwise(poly):
			poly.reverse()
			uv.reverse()
		shapes.append({"poly": poly, "z": [f[3], f[3], f[3], f[3], f[3], f[3], f[3], f[3]], "uv": uv, "u0": 0.0, "a": f[2], "way": f[1], "za": f[3], "zb": f[3], "long": 1.0,
			"own": true, "line": null, "q": -9, "area": r * r * 0.5, "edges": [true, true, true, true, true, true, true, true], "open": [false, false, false, false, false, false, false, false], "stairs": false, "stone": f[5].stone})


func _bay(b: Dictionary) -> void:
	var w: Vector2 = b.way * b.size.x * 0.5
	var a: Vector2 = b.p - b.out * b["in"]
	var far: Vector2 = b.p + b.out * b.size.y
	var poly := PackedVector2Array([a - w, a + w, far + w, far - w])
	var d: float = b.slope * b.size.x * 0.5
	var zs := [b.z - d, b.z + d, b.z + d, b.z - d]
	var uv := PackedVector2Array([Vector2(0, -b.size.x * 0.5), Vector2(0, b.size.x * 0.5), Vector2(b.size.y, b.size.x * 0.5), Vector2(b.size.y, -b.size.x * 0.5)])
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
		uv.reverse()
		zs.reverse()
	shapes.append({"poly": poly, "z": zs, "uv": uv, "u0": 0.0, "a": b.p - w, "way": b.way, "za": b.z - d, "zb": b.z + d, "long": b.size.x, "own": true, "line": null, "q": -9, "area": b.size.x * b.size.y,
		"edges": [true, true, true, true], "open": [false, false, false, false], "stairs": false, "stone": false})


func _index() -> void:
	for k in shapes.size():
		var s: Dictionary = shapes[k]
		if Geometry2D.is_polygon_clockwise(s.poly):
			# (edges[q] runs from corner q to the next)
			s.poly.reverse()
			s.uv.reverse()
			(s.z as Array).reverse()
			var n: int = s.poly.size()
			var e := []
			var o := []
			for q in n:
				e.append(s.edges[(2 * n - 2 - q) % n])
				o.append(s.open[(2 * n - 2 - q) % n])
			s.edges = e
			s.open = o
		var box := StreetEdges._box(s.poly)
		s["box"] = box
		for y in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
			for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
				var key := Vector2i(x, y)
				if not grid.has(key):
					grid[key] = PackedInt32Array()
				grid[key].append(k)


func _z(s: Dictionary, p: Vector2) -> float:
	return lerpf(s.za, s.zb, clampf((p - s.a).dot(s.way) / maxf(s.long, 0.01), 0.0, 1.0))


## The shapes around one.
func _others(k: int) -> Array:
	var s: Dictionary = shapes[k]
	var out := {}
	for y in range(floori(s.box.position.y / CELL), floori(s.box.end.y / CELL) + 1):
		for x in range(floori(s.box.position.x / CELL), floori(s.box.end.x / CELL) + 1):
			for o: int in grid.get(Vector2i(x, y), PackedInt32Array()):
				if o == k or out.has(o) or not (shapes[o].box as Rect2).grow(0.05).intersects(s.box):
					continue
				var b: Dictionary = shapes[o]
				if b.line != null and is_same(b.line, s.line) and absi(b.q - s.q) == 1 and not s.line.sharp.has(maxi(b.q, s.q)):
					continue
				out[o] = true
	return out.keys()


# ------------------------------------------------------------------ outline

func _outline() -> void:
	var mouths := _mouths()
	for k in shapes.size():
		var s: Dictionary = shapes[k]
		var others := _others(k)
		var n: int = s.poly.size()
		for q in n:
			if not s.edges[q]:
				continue
			var a: Vector2 = s.poly[q]
			var b: Vector2 = s.poly[(q + 1) % n]
			var za: float = s.z[q]
			var zb: float = s.z[(q + 1) % n]
			var long := a.distance_to(b)
			if long < 0.02:
				continue
			var parts := [Vector2(0.0, 1.0)]
			for o: int in others:
				var other: Dictionary = shapes[o]
				var on := _within(a, b, other.poly, 0.012 if o < k else -0.012)
				if on.y - on.x < 0.001:
					continue
				var mid := (on.x + on.y) * 0.5
				if absf(_z(other, a.lerp(b, mid)) - lerpf(za, zb, mid)) < LEVEL:
					parts = _less(parts, on)
					if parts.is_empty():
						break
			if parts.is_empty():
				continue
			# Only what is in this tile.
			var here := _within(a, b, PackedVector2Array([Vector2.ZERO, Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, TILE)]), -0.001)
			var way := (b - a) / long
			var out := Vector2(way.y, -way.x)
			for p: Vector2 in parts:
				var f := Vector2(maxf(p.x, here.x), minf(p.y, here.y))
				if (f.y - f.x) * long < 0.03:
					continue
				var railed := [f]
				var open: bool = s.open[q]
				if open:
					railed = []
				for m: Array in mouths:
					if railed.is_empty():
						break
					var c: Vector2 = m[0]
					var by := (c - a).dot(way)
					var off := absf((c - a).cross(way))
					if off >= m[1] or absf(lerpf(za, zb, clampf(by / long, 0.0, 1.0)) - m[2]) > 1.0:
						continue
					var w := sqrt(m[1] * m[1] - off * off)
					railed = _less(railed, Vector2((by - w) / long, (by + w) / long))
				rims.append([_at(a, b, za, zb, f.x), _at(a, b, za, zb, f.y), out, false, s.stone])
				for r: Vector2 in railed:
					if (r.y - r.x) * long > 0.03:
						rims.append([_at(a, b, za, zb, r.x), _at(a, b, za, zb, r.y), out, true, s.stone])


static func _at(a: Vector2, b: Vector2, za: float, zb: float, f: float) -> Vector3:
	var p := a.lerp(b, f)
	return Vector3(p.x, lerpf(za, zb, f), p.y)


## Which part of a-b lies in a convex shape (its corners run clockwise in x and south), made larger by `more`.
static func _within(a: Vector2, b: Vector2, poly: PackedVector2Array, more: float) -> Vector2:
	var lo := 0.0
	var up := 1.0
	var n := poly.size()
	for q in n:
		var p := poly[q]
		var e := poly[(q + 1) % n] - p
		var l := e.length()
		if l < 1e-4:
			continue
		var out := Vector2(e.y, -e.x) / l
		var da := out.dot(a - p) - more
		var db := out.dot(b - p) - more
		if da > 0.0 and db > 0.0:
			return Vector2.ZERO
		if da > 0.0:
			lo = maxf(lo, da / (da - db))
		elif db > 0.0:
			up = minf(up, da / (da - db))
	return Vector2(lo, up) if up > lo else Vector2.ZERO


static func _less(parts: Array, cut: Vector2) -> Array:
	var out := []
	for p: Vector2 in parts:
		if cut.y <= p.x or cut.x >= p.y:
			out.append(p)
			continue
		if cut.x > p.x + 0.0005:
			out.append(Vector2(p.x, cut.x))
		if cut.y < p.y - 0.0005:
			out.append(Vector2(cut.y, p.y))
	return out


## Where paths and roads on the ground come onto a deck: [[place, radius, height], ...]
func _mouths() -> Array:
	var out := []
	for own in [true, false]:
		for rd: Dictionary in t.vec.get("roads", []) if own else t.get("around", {}).get("roads", []):
			if rd.has("br") or String(rd.c).begins_with("water_") or rd.has("dw"):
				continue
			var pts := PackedVector2Array()
			if own:
				for q in range(0, rd.p.size() - 2, 3):
					pts.append(Vector2(rd.p[q], rd.p[q + 1]))
			else:
				pts = rd.pts
			for q in pts.size() - 1:
				var a := pts[q]
				var b := pts[q + 1]
				var steps := maxi(1, ceili(a.distance_to(b) / CELL))
				var tested := {}
				for k in steps + 1:
					for i: int in grid.get(Vector2i((a.lerp(b, float(k) / steps) / CELL).floor()), PackedInt32Array()):
						if tested.has(i):
							continue
						tested[i] = true
						var poly: PackedVector2Array = shapes[i].poly
						for e in poly.size():
							var hit: Variant = Geometry2D.segment_intersects_segment(a, b, poly[e], poly[(e + 1) % poly.size()])
							if hit == null:
								continue
							var z := _z(shapes[i], hit)
							if absf(z - _h(hit)) > 0.45:
								continue
							var sine := absf((b - a).normalized().cross((poly[(e + 1) % poly.size()] - poly[e]).normalized()))
							out.append([hit, minf((float(rd.w) * 0.5 + 0.25) / maxf(sine, 0.4), 6.0), z])
	return out


# ------------------------------------------------------------------ drawing

func _mesher(where: Dictionary, p: Vector2) -> Mesher:
	var key := Vector2i((p / (TILE / PIECES)).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (PIECES - 1))
	if not where.has(key):
		where[key] = Mesher.new()
	return where[key]


## The wood's colour at a place: it changes slowly over the map.
func _tone(p: Vector2, stone: bool) -> Color:
	if stone:
		return STONE
	var n := _tones.get_noise_2d(p.x + t.i * TILE, (t.j + 1) * TILE - p.y) * 2.6 if _tones != null else 0.0
	return SAWN[0].lerp(SAWN[1], clampf(n, 0.0, 1.0)).lerp(SAWN[2], clampf(-n, 0.0, 1.0))


func _surface() -> void:
	var order := range(shapes.size())
	order.sort_custom(func(a, b): return shapes[a].area > shapes[b].area)
	var rank := PackedInt32Array()
	rank.resize(shapes.size())
	for r in order.size():
		rank[order[r]] = r
	var tile := PackedVector2Array([Vector2.ZERO, Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, TILE)])
	var inner := Rect2(0, 0, TILE, TILE)
	for k in shapes.size():
		var s: Dictionary = shapes[k]
		if not inner.intersects(s.box):
			continue
		if s.stairs:
			_steps(s)
			continue
		var polys: Array = [s.poly]
		var cut := false
		for o: int in _others(k):
			var other: Dictionary = shapes[o]
			if rank[o] > rank[k] or other.stairs or absf(_z(other, s.box.get_center()) - _z(s, s.box.get_center())) > LEVEL:
				continue
			var next := []
			for p: PackedVector2Array in polys:
				var rest := Geometry2D.clip_polygons(p, other.poly)
				if rest.any(func(r): return Geometry2D.is_polygon_clockwise(r) != Geometry2D.is_polygon_clockwise(p)):
					next.append(p)               # (the other one lies all inside)
				else:
					next.append_array(rest)
			cut = cut or next.size() != 1 or next[0].size() != polys[0].size() or next[0][0] != polys[0][0]
			polys = next
			if polys.is_empty():
				break
		if not inner.encloses(s.box):
			var next := []
			for p: PackedVector2Array in polys:
				next.append_array(Geometry2D.intersect_polygons(p, tile))
			polys = next
			cut = true
		var m := _mesher(decks, s.box.get_center())
		var tone := _tone(s.box.get_center(), s.stone)
		var mid: Vector2 = s.box.get_center()
		var high: bool = _z(s, mid) - _h(mid.clamp(Vector2.ZERO, Vector2(TILE, TILE))) > 0.9
		for p: PackedVector2Array in polys:
			var pts := PackedVector3Array()
			var uv := PackedVector2Array()
			for c: Vector2 in p:
				var z := _z(s, c)
				var at := Vector2.ZERO
				var known := false
				for q in s.poly.size():
					if s.poly[q].distance_squared_to(c) < 1e-4:
						z = s.z[q]
						at = s.uv[q]
						known = true
				if not known:
					var d: Vector2 = c - s.a
					var way: Vector2 = s.way
					at = Vector2(Vector2(-way.y, way.x).dot(d), s.u0 + way.dot(d))
				pts.append(Vector3(c.x, z, c.y))
				uv.append(at)
			var tri := PackedInt32Array([0, 1, 2, 0, 2, 3]) if p.size() == 4 and not cut else InteriorBuilder.triangles(p)
			m.flat(pts, uv, tri, Vector3.UP * LIFT, true, Color(tone, 1.0 if not s.stone else 0.0))
			for i in tri:
				walk.append(pts[i])
			if high:
				m.flat(pts, uv, tri, Vector3.DOWN * 0.10, false, Color(tone.darkened(0.45), 0.0))
	# The beam along the edge.
	for r: Array in rims:
		if r[3]:
			continue
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var o := Vector3(r[2].x, 0, r[2].y)
		var tone := _tone(Vector2(a.x, a.z), r[4]).darkened(0.16)
		_mesher(decks, Vector2(a.x + b.x, a.z + b.z) * 0.5).quad(a + Vector3.DOWN * THICK, b + Vector3.DOWN * THICK, b + Vector3.UP * LIFT, a + Vector3.UP * LIFT, o, Color(tone, 0.0))


## A piece of stairs: treads and risers across it. One walks up a slope.
func _steps(s: Dictionary) -> void:
	var l: Dictionary = s.line
	var q: int = s.q
	var way: Vector2 = s.way
	var side := Vector2(-way.y, way.x) * float(l.half)
	var a: Vector2 = l.pts[q]
	var b: Vector2 = l.pts[q + 1]
	var za: float = l.z[q]
	var zb: float = l.z[q + 1]
	walk.append_array([_v(a - side, za), _v(a + side, za), _v(b + side, zb), _v(a - side, za), _v(b + side, zb), _v(b - side, zb)])
	var inner := Rect2(0, 0, TILE, TILE)
	if not inner.has_point((a + b) * 0.5):
		return
	var m := _mesher(decks, (a + b) * 0.5)
	var tone := _tone(a, s.stone)
	var n := maxi(1, roundi(absf(zb - za) / 0.175))
	var up := signf(zb - za)
	var rise := (zb - za) / n
	for k in n:
		var p := a.lerp(b, float(k) / n)
		var r := a.lerp(b, float(k + 1) / n)
		# The tread lies as high as the upper end of its stretch.
		var z := maxf(za + rise * k, za + rise * (k + 1)) - absf(rise) * 0.5 + LIFT
		var over := way * 0.03 * up
		m.quad(_v(p - side - over, z), _v(p + side - over, z), _v(r + side, z), _v(r - side, z), Vector3.UP, Color(tone, 0.5 if not s.stone else 0.0),
			PackedVector2Array([Vector2(-l.half, 0), Vector2(l.half, 0), Vector2(l.half, 0.29), Vector2(-l.half, 0.29)]))
		var front := p if up > 0.0 else r
		var away := Vector3(-way.x, 0, -way.y) * up
		m.quad(_v(front - side, z - absf(rise) - 0.01), _v(front + side, z - absf(rise) - 0.01), _v(front + side, z), _v(front - side, z), away, Color(tone.darkened(0.30), 0.0))


static func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, z, p.y)


## Beams and piles that hold it up.
func _under(l: Dictionary) -> void:
	if l.stone:
		return
	var inner := Rect2(0.5, 0.5, TILE - 1.0, TILE - 1.0)
	var s := 1.2
	var gone := 0.0
	for q in l.pts.size() - 1:
		var a: Vector2 = l.pts[q]
		var b: Vector2 = l.pts[q + 1]
		var long := a.distance_to(b)
		while s < gone + long:
			var f := (s - gone) / long
			var p := a.lerp(b, f)
			var z: float = lerpf(l.z[q], l.z[q + 1], f)
			var way := (b - a) / maxf(long, 0.01)
			var side := Vector2(-way.y, way.x)
			var ground := _h(p)
			var high := z - ground
			s += PILES if high < 2.6 else PILES * 2.0 if high < 7.0 else 14.0
			if not inner.has_point(p) or high < 0.42 or _something_below(p, l.half + 0.5, z):
				continue
			var m := _mesher(decks, p)
			var tone := _tone(p, false).darkened(0.34)
			var thick := 0.11 if high < 4.0 else 0.16
			var off: float = l.half - 0.16
			m.box(p, side, l.half - 0.03, 0.09, z - THICK - 0.14, z - 0.10, Color(tone, 0.0))
			for e: float in [-off, off]:
				var c := p + side * e
				m.box(c, side, thick, thick, _h(c) - 0.4, z - THICK - 0.1, Color(tone, 0.0), false)
			if high > 3.0:
				# Crossed braces.
				for e: float in [-1.0, 1.0]:
					m.bar(_v(p - side * off * e, ground + 0.5), _v(p + side * off * e, z - 0.5), 0.05, 0.05, Color(tone, 0.0))


func _something_below(p: Vector2, wide: float, z: float) -> bool:
	for rd: Dictionary in _roads_near(p):
		var pts: PackedVector2Array = rd.pts
		var on := BridgeEnds._nearest(pts, p)
		if on.d < rd.half + wide:
			return true
	for k: int in grid.get(Vector2i((p / CELL).floor()), PackedInt32Array()):
		var o: Dictionary = shapes[k]
		if _z(o, p) < z - LEVEL and Geometry2D.is_point_in_polygon(p, o.poly):
			return true
	return false


var _streets := {}

func _roads_near(p: Vector2) -> Array:
	if _streets.is_empty():
		_streets["all"] = []
		for rd: Dictionary in t.vec.get("roads", []):
			if String(rd.c).begins_with("water_") or rd.has("bw") or rd.p.size() < 6:
				continue
			var pts := PackedVector2Array()
			for q in range(0, rd.p.size() - 2, 3):
				pts.append(Vector2(rd.p[q], rd.p[q + 1]))
			_streets.all.append({"pts": pts, "half": rd.w * 0.5, "box": StreetEdges._box(pts).grow(rd.w * 0.5 + 2.0)})
	return _streets.all.filter(func(r): return r.box.has_point(p))


# ------------------------------------------------------------------ railings

func _railings() -> void:
	# Pieces of the outline that go on from each other, in one line.
	var some := rims.filter(func(r): return r[3])
	var starts := {}
	for k in some.size():
		var key := Vector2i((Vector2(some[k][0].x, some[k][0].z) * 8.0).floor())
		if not starts.has(key):
			starts[key] = []
		starts[key].append(k)
	var after := PackedInt32Array()
	var has_before := PackedByteArray()
	after.resize(some.size())
	has_before.resize(some.size())
	for k in some.size():
		after[k] = -1
		var e: Vector3 = some[k][1]
		var key := Vector2i((Vector2(e.x, e.z) * 8.0).floor())
		var best := 0.11
		for y in range(-1, 2):
			for x in range(-1, 2):
				for o: int in starts.get(key + Vector2i(x, y), []):
					var s: Vector3 = some[o][0]
					var d := Vector2(s.x - e.x, s.z - e.z).length()
					if o != k and d < best and absf(s.y - e.y) < 0.35 and has_before[o] == 0:
						best = d
						after[k] = o
		if after[k] >= 0:
			has_before[after[k]] = 1
	var used := PackedByteArray()
	used.resize(some.size())
	for turn in 2:
		for k in some.size():
			if used[k] or turn == 0 and has_before[k]:
				continue
			var line := PackedVector3Array([some[k][0]])
			var n := k
			while n >= 0 and not used[n]:
				used[n] = 1
				line.append(some[n][1])
				n = after[n]
			_railing(line, turn == 1, some[k][4])


func _railing(raw: PackedVector3Array, closed: bool, stone: bool) -> void:
	var line := _simpler(raw)
	var all := 0.0
	for q in line.size() - 1:
		all += line[q].distance_to(line[q + 1])
	if all < 0.45 or line.size() < 2:
		return
	var last := line.size() - 1
	# Posts at the ends and bends, and evenly between.
	var posts := []                  # [place at the deck, inwards]
	var normals := []
	for q in last:
		var w := Vector2(line[q + 1].x - line[q].x, line[q + 1].z - line[q].z).normalized()
		normals.append(Vector2(w.y, -w.x))
	var q0 := 0
	while q0 < last:
		var q1 := q0 + 1
		while q1 < last and normals[q1 - 1].dot(normals[q1]) > 0.965:
			q1 += 1
		var long := 0.0
		for q in range(q0, q1):
			long += _flat(line[q + 1] - line[q]).length()
		var n := maxi(1, ceili(long / POST - 0.15))
		for k in n + (1 if q1 == last and not closed else 0):
			var s := long * k / n
			var q := q0
			while q < q1 - 1 and s > _flat(line[q + 1] - line[q]).length():
				s -= _flat(line[q + 1] - line[q]).length()
				q += 1
			var p := line[q].lerp(line[q + 1], clampf(s / maxf(_flat(line[q + 1] - line[q]).length(), 0.001), 0.0, 1.0))
			var nor: Vector2 = normals[q]
			if k == 0 and (q0 > 0 or closed):
				var other: Vector2 = normals[q0 - 1] if q0 > 0 else normals[last - 1]
				nor = (nor + other).normalized() / maxf(sqrt((1.0 + nor.dot(other)) * 0.5), 0.45) if nor.dot(other) > -0.9 else nor
			# Not right at the opening.
			p -= Vector3(nor.x, 0, nor.y) * IN
			posts.append(p)
		q0 = q1
	if closed and posts.size() > 1:
		posts.append(posts[0])
	var tone := _tone(Vector2(line[0].x, line[0].z), false) if not stone else Color(0.20, 0.21, 0.22)
	for k in posts.size():
		var p: Vector3 = posts[k]
		var m := _mesher(rails, Vector2(p.x, p.z))
		var way := Vector2.RIGHT
		if posts.size() > 1:
			var d: Vector3 = posts[mini(k + 1, posts.size() - 1)] - posts[maxi(k - 1, 0)]
			way = _flat(d).normalized()
		if k == 0 or not closed or k < posts.size() - 1:
			m.box(Vector2(p.x, p.z), way, 0.045, 0.045, p.y - 0.18, p.y + RAIL, Color(tone.darkened(0.12), 0.0), false)
		if k + 1 >= posts.size():
			break
		var b: Vector3 = posts[k + 1]
		if _flat(b - p).length() < 0.06:
			continue
		m.bar(p + Vector3.UP * (RAIL + 0.02), b + Vector3.UP * (RAIL + 0.02), 0.075, 0.02, Color(tone.lightened(0.06), 0.0))
		for h: float in [0.90, 0.60, 0.30]:
			m.bar(p + Vector3.UP * h, b + Vector3.UP * h, 0.018, 0.045, Color(tone, 0.0))
		var up := Vector3.UP * (RAIL + 0.04)
		stop.append_array([p + Vector3.DOWN * 0.1, p + up, b + up, p + Vector3.DOWN * 0.1, b + up, b + Vector3.DOWN * 0.1])


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## Without points that hardly matter.
static func _simpler(line: PackedVector3Array) -> PackedVector3Array:
	var keep := PackedVector3Array([line[0]])
	var a := 0
	while a < line.size() - 1:
		var b := a + 1
		while b + 1 < line.size() and b - a < 12:
			var good := true
			for k in range(a + 1, b + 1):
				var c := Geometry3D.get_closest_point_to_segment(line[k], line[a], line[b + 1])
				if _flat(c - line[k]).length() > 0.045 or absf(c.y - line[k].y) > 0.03:
					good = false
					break
			if not good:
				break
			b += 1
		if line[b].distance_to(keep[-1]) > 0.04 or b == line.size() - 1:
			keep.append(line[b])
		a = b
	return keep


# ------------------------------------------------------------------ benches

## A bench that looks out over the railing of a bay.
func _bench(b: Dictionary) -> void:
	var out: Vector2 = b.out
	var way := Vector2(-out.y, out.x)
	# At the end of a walk it stands across from it, at the far railing: one comes in from this side.
	var p: Vector2 = b.p + out * (0.35 if not b.end else b.size.y - 0.95)
	var m := _mesher(rails, p)
	var z: float = b.z + LIFT
	var tone := _tone(p, false).lightened(0.05)
	var dark := Color(0.17, 0.18, 0.18, 0.0)
	var wide := 0.9 if b.size.x > 3.0 else 0.6
	for k in 3:
		m.box(p + out * (0.06 + k * 0.145), way, wide, 0.062, z + 0.43, z + 0.47, Color(tone, 0.0))
	for k in 2:
		var o := -0.035 - k * 0.035
		m.box(p + out * o, way, wide, 0.018, z + 0.55 + k * 0.17, z + 0.68 + k * 0.17, Color(tone, 0.0))
	for e: float in [-wide + 0.18, wide - 0.18]:
		var c := p + way * e
		m.box(c + out * 0.36, way, 0.025, 0.025, z, z + 0.43, dark, false)
		m.box(c - out * 0.03, way, 0.025, 0.025, z, z + 0.86, dark, false)
		m.box(c + out * 0.17, way, 0.025, 0.21, z + 0.39, z + 0.43, dark)
	# Solid, up to the seat and the back.
	for f: Array in [[-0.08, 0.40, 0.47], [-0.09, 0.0, 0.88]]:
		var c0: Vector2 = p + out * f[0] - way * wide
		var c1: Vector2 = p + out * f[0] + way * wide
		var c2: Vector2 = p + out * f[1] + way * wide
		var c3: Vector2 = p + out * f[1] - way * wide
		var ring := [c0, c1, c2, c3]
		for k in 4:
			var u: Vector2 = ring[k]
			var w: Vector2 = ring[(k + 1) % 4]
			walk.append_array([_v(u, z), _v(w, z), _v(w, z + f[2]), _v(u, z), _v(w, z + f[2]), _v(u, z + f[2])])
		walk.append_array([_v(c0, z + f[2]), _v(c1, z + f[2]), _v(c2, z + f[2]), _v(c0, z + f[2]), _v(c2, z + f[2]), _v(c3, z + f[2])])


# ------------------------------------------------------------------ far away

func _simple() -> void:
	for s: Dictionary in shapes:
		var m := _mesher(decks, s.box.get_center() if s.has("box") else s.a)
		var tone := _tone(s.a, s.stone)
		var c := []
		for q in 4:
			c.append(_v(s.poly[q], s.z[q] + LIFT))
		m.quad(c[0], c[1], c[2], c[3], Vector3.UP, Color(tone, 0.0))
		for q: int in [1, 3]:
			var a: Vector3 = c[q]
			var b: Vector3 = c[(q + 1) % 4]
			var o := Vector2(-s.way.y, s.way.x) * (1.0 if q == 1 else -1.0)
			m.quad(a + Vector3.DOWN * 0.4, b + Vector3.DOWN * 0.4, b + Vector3.UP * 0.7, a + Vector3.UP * 0.7, Vector3(o.x, 0, o.y), Color(tone.darkened(0.2), 0.0))


# ------------------------------------------------------------------ mesh

class Mesher:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nor: Vector3, color: Color, uvs := PackedVector2Array()) -> void:
		var i := v.size()
		v.append_array([p0, p1, p2, p3])
		n.append_array([nor, nor, nor, nor])
		c.append_array([color, color, color, color])
		uv.append_array(uvs if not uvs.is_empty() else PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]))
		if (p2 - p0).cross(p1 - p0).dot(nor) + (p3 - p0).cross(p2 - p0).dot(nor) >= 0.0:
			idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
		else:
			idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])

	func flat(pts: PackedVector3Array, uvs: PackedVector2Array, tri: PackedInt32Array, by: Vector3, up: bool, color: Color) -> void:
		var i := v.size()
		var nor := Vector3.UP if up else Vector3.DOWN
		for q in pts.size():
			v.append(pts[q] + by)
			n.append(nor)
			c.append(color)
		uv.append_array(uvs)
		for k in range(0, tri.size(), 3):
			var a := pts[tri[k]]
			var turned := (pts[tri[k + 2]] - a).cross(pts[tri[k + 1]] - a).dot(nor) < 0.0
			idx.append_array([i + tri[k], i + tri[k + 2 if turned else k + 1], i + tri[k + 1 if turned else k + 2]])

	## Upright box: half sizes along `ax` and across.
	func box(p: Vector2, ax: Vector2, hx: float, hy: float, z0: float, z1: float, color: Color, below := true) -> void:
		var ay := Vector2(-ax.y, ax.x)
		var k := [p - ax * hx - ay * hy, p + ax * hx - ay * hy, p + ax * hx + ay * hy, p - ax * hx + ay * hy]
		var nr := [-ay, ax, ay, -ax]
		for q in 4:
			var a: Vector2 = k[q]
			var b: Vector2 = k[(q + 1) % 4]
			quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y), Vector3(nr[q].x, 0, nr[q].y), color)
		quad(Vector3(k[0].x, z1, k[0].y), Vector3(k[1].x, z1, k[1].y), Vector3(k[2].x, z1, k[2].y), Vector3(k[3].x, z1, k[3].y), Vector3.UP, color)
		if below:
			quad(Vector3(k[0].x, z0, k[0].y), Vector3(k[1].x, z0, k[1].y), Vector3(k[2].x, z0, k[2].y), Vector3(k[3].x, z0, k[3].y), Vector3.DOWN, color)

	## Beam from a to b, half as wide and high as given.
	func bar(a: Vector3, b: Vector3, wide: float, high: float, color: Color) -> void:
		var d := (b - a).normalized()
		var s := d.cross(Vector3.UP).normalized() * wide
		var u := s.normalized().cross(d) * high
		quad(a + s - u, b + s - u, b + s + u, a + s + u, s.normalized(), color)
		quad(a - s - u, b - s - u, b - s + u, a - s + u, -s.normalized(), color)
		quad(a - s + u, b - s + u, b + s + u, a + s + u, u.normalized(), color)
		quad(a - s - u, b - s - u, b + s - u, a + s - u, -u.normalized(), color)

	func done() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
