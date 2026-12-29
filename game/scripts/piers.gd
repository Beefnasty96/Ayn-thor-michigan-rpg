class_name Piers
extends LighthouseKit
## The piers and breakwaters that lead to the lighthouses: data/piers.json (tools/piers.py) has their real outlines. Concrete ones are
## flat with upright walls, those of rock slope down to the water, a wooden one stands on posts. One walks on them from the shore.
## prepare() and build() run on worker threads.

const FILE := "res://data/piers.json"
const TILE := 1000.0
const NEAR := 260.0              ## bollards and joints are seen from here on
const BED := 5.0                ## walls go so far down into the water
const ROCKS := [Color(0.47, 0.46, 0.44), Color(0.56, 0.54, 0.51), Color(0.40, 0.40, 0.40), Color(0.60, 0.57, 0.50), Color(0.51, 0.47, 0.42)]

static var ways := {}            ## name of a light -> [x, y, ...] on the map: from it to the shore
static var _all := []
static var _ground := {}
static var _on := {}             ## tile -> numbers of what lies there
static var _read := false
static var _guard := Mutex.new()


static func load_list() -> void:
	_guard.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if data is Dictionary:
			_all = data.piers
			_ground = data.ground
			ways = data.ways
			for n in _all.size():
				var o: Array = _all[n].o
				var box := Rect2(o[0], o[1], 0.0, 0.0)
				for q in range(2, o.size(), 2):
					box = box.expand(Vector2(o[q], o[q + 1]))
				for j in range(floori(box.position.y / TILE), floori(box.end.y / TILE) + 1):
					for i in range(floori(box.position.x / TILE), floori(box.end.x / TILE) + 1):
						_on[Vector2i(i, j)] = _on.get(Vector2i(i, j), []) + [n]
	_guard.unlock()


## The ground of a tile: the map has a pier as a row of humps, and those would come up through it. Level with it at the shore.
static func prepare(t: Dictionary) -> void:
	load_list()
	_clear(t)
	var edits: Array = _ground.get("%d_%d" % [t.i, t.j], [])
	if edits.is_empty() or t.has("piers_done"):
		return
	t["piers_done"] = true
	var step := 128 / int(t.n)
	var w := int(t.n) + 1
	var h: PackedFloat32Array = t.h
	for q in range(0, edits.size(), 3):
		var c := int(edits[q])
		var r := int(edits[q + 1])
		if step > 0 and c % step == 0 and r % step == 0:
			h[(r / step) * w + c / step] = edits[q + 2]
	t.h = h


## What the piers of a tile cover, in its own meters.
static func outlines(k: Vector2i) -> Array:
	load_list()
	return _on.get(k, []).map(func(n: int) -> PackedVector2Array: return _local(_all[n], k))


static func _local(d: Dictionary, k: Vector2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in range(0, d.o.size(), 2):
		out.append(Vector2(d.o[q] - k.x * TILE, (k.y + 1) * TILE - d.o[q + 1]))
	return out


## No map building or footbridge stands on a pier, and nothing grows there.
static func _clear(t: Dictionary) -> void:
	var rings := outlines(Vector2i(t.i, t.j))
	if rings.is_empty():
		return
	if t.vec.has("buildings"):
		t.vec.buildings = (t.vec.buildings as Array).filter(func(b: Dictionary) -> bool:
			var o := InteriorBuilder._ring(b)
			if o.size() < 3:
				return true
			var on := 0.0
			for r: PackedVector2Array in rings:
				for part: PackedVector2Array in Geometry2D.intersect_polygons(o, r):
					on += absf(LighthouseKit._area(part))
			return on < 0.15 * absf(LighthouseKit._area(o)))
	# A footbridge along it is the pier itself, and a path would come up through it.
	if t.vec.has("roads"):
		t.vec.roads = (t.vec.roads as Array).filter(func(rd: Dictionary) -> bool:
			if not String(rd.c) in ["footway", "path", "steps", "pedestrian", "cycleway"]:
				return true
			var all_ := 0
			var on := 0
			for q in range(0, rd.p.size() - 5, 3):
				var a := Vector2(rd.p[q], rd.p[q + 1])
				var b := Vector2(rd.p[q + 3], rd.p[q + 4])
				for e in maxi(1, ceili(a.distance_to(b) / 2.0)):
					var w := a.move_toward(b, e * 2.0 + 0.5)
					all_ += 1
					on += int(rings.any(func(r: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(w, r)))
			return on < (0.5 if rd.has("br") else 0.9) * all_)
	var n: int = t.m
	var cell := TILE / n
	var lc: PackedByteArray = t.lc
	for ring: PackedVector2Array in rings:
		for wide: PackedVector2Array in Geometry2D.offset_polygon(ring, 2.0) + [ring]:
			var box := Rect2(wide[0], Vector2.ZERO)
			for q in wide:
				box = box.expand(q)
			for r in range(clampi(int(box.position.y / cell), 0, n - 1), clampi(int(box.end.y / cell), 0, n - 1) + 1):
				for c in range(clampi(int(box.position.x / cell), 0, n - 1), clampi(int(box.end.x / cell), 0, n - 1) + 1):
					if lc[r * n + c] & 127 != GroundPaint.WATER and lc[r * n + c] < 128 and Geometry2D.is_point_in_polygon(Vector2(c + 0.5, r + 0.5) * cell, wide):
						lc[r * n + c] |= GroundPaint.NO_VEG
	t.lc = lc


## {"far": the mesh without small things, "near": those, "shape": to walk on}, or {}.
static func make_of(t: Dictionary, near_: bool) -> Dictionary:
	load_list()
	var k := Vector2i(t.i, t.j)
	if not _on.has(k):
		return {}
	var kit := Piers.new()
	kit.plain = not near_
	for n: int in _on[k]:
		kit._piece(_all[n], k, n)
	if kit.main.idx.is_empty():
		return {}
	var out := {"far": kit.main.mesh(), "near": kit.fine.mesh()}
	if near_:
		out["shape"] = ConcavePolygonShape3D.new()
		out.shape.backface_collision = true
		out.shape.set_faces(kit.solid)
	return out


static func show(node: Node3D, made: Dictionary) -> void:
	if made.is_empty():
		return
	var hold := Node3D.new()
	hold.name = "Piers"
	hold.add_to_group("piers")
	node.add_child(hold)
	Lighthouses._part(hold, made.far, WorldAssets.camp_material(), true)
	if made.near != null:
		var small := Lighthouses._part(hold, made.near, WorldAssets.camp_material(), true)
		small.visibility_range_end = NEAR + 700.0
	if made.has("shape"):
		var body := StaticBody3D.new()
		body.name = "Pier"
		body.collision_layer = FenceKit.SOLID_LAYER
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		shape.shape = made.shape
		body.add_child(shape)
		hold.add_child(body)


func _piece(d: Dictionary, k: Vector2i, n: int) -> void:
	var whole := _local(d, k)
	var tile := PackedVector2Array([Vector2.ZERO, Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, TILE)])
	for part: PackedVector2Array in Geometry2D.intersect_polygons(whole, tile):
		if Geometry2D.is_polygon_clockwise(part) or part.size() < 3:
			continue
		match d.k:
			"r": _rocks(d, whole, part, k, n)
			"w": _boards(d, part)
			_: _concrete(d, part)


## Is this edge only where the tile ends?
static func _cut_here(a: Vector2, b: Vector2) -> bool:
	for v: float in [0.0, TILE]:
		if absf(a.x - v) < 0.02 and absf(b.x - v) < 0.02 or absf(a.y - v) < 0.02 and absf(b.y - v) < 0.02:
			return true
	return false


func _flat(part: PackedVector2Array, y: float, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(part)
	for q in range(0, tris.size(), 3):
		var p := [part[tris[q]], part[tris[q + 1]], part[tris[q + 2]]]
		var v := p.map(func(c: Vector2) -> Vector3: return Vector3(c.x, y, c.y))
		fan(v, Vector3.UP, col, p)
		firm(v)


## A wall from a to b that looks away from the pier (the outline runs counterclockwise).
func _wall(a: Vector2, b: Vector2, y0: float, y1: float, col: Color, out := 0.0) -> void:
	var w := a.distance_to(b)
	if w < 0.01:
		return
	var n := Vector2((b - a).y, -(b - a).x) / w
	var o := n * out
	var p := [Vector3(a.x + o.x, y0, a.y + o.y), Vector3(b.x + o.x, y0, b.y + o.y), Vector3(b.x + o.x, y1, b.y + o.y), Vector3(a.x + o.x, y1, a.y + o.y)]
	fan(p, Vector3(n.x, 0.0, n.y), col, [Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)])


func _concrete(d: Dictionary, part: PackedVector2Array) -> void:
	var water: float = d.w
	var y: float = d.y
	var top := _dim(color("concrete"), 1.04)
	_flat(part, y, top)
	var done := 0.0
	for q in part.size():
		var a := part[q]
		var b := part[(q + 1) % part.size()]
		if _cut_here(a, b):
			continue
		_wall(a, b, water - BED, y, _dim(top, 0.86))
		firm([Vector3(a.x, water - BED, a.y), Vector3(b.x, water - BED, b.y), Vector3(b.x, y, b.y), Vector3(a.x, y, a.y)])
		if plain:
			continue
		# Darker where the water washes over it, joints every so often, and bollards.
		_wall(a, b, water - 0.8, water + 0.45, _dim(top, 0.55), 0.015)
		var long := a.distance_to(b)
		var way := (b - a) / maxf(long, 0.01)
		var in_ := Vector2(-way.y, way.x)
		detail(true)
		var next := ceilf(done / 7.0) * 7.0
		while next < done + long:
			var p := a + way * (next - done)
			_wall(p - way * 0.04, p + way * 0.04, water + 0.45, y - 0.02, _dim(top, 0.5), 0.02)
			if int(next / 7.0) % 4 == 1 and long > 8.0 and next - done > 1.0 and next - done < long - 1.0 and Geometry2D.is_point_in_polygon(p + in_ * 3.2, part):
				var c := p + in_ * 0.55
				turned(c.x, c.y, [Vector2(0.15, y), Vector2(0.12, y + 0.32), Vector2(0.19, y + 0.36), Vector2(0.17, y + 0.46), Vector2(0.0, y + 0.47)], 8, IRONWORK)
			next += 7.0
		done += long
		detail(false)


func _boards(d: Dictionary, part: PackedVector2Array) -> void:
	var y: float = d.y
	_flat(part, y, OLD)
	for q in part.size():
		var a := part[q]
		var b := part[(q + 1) % part.size()]
		if _cut_here(a, b):
			continue
		_wall(a, b, y - 0.28, y, _dim(OLD, 0.8))
		for e in range(0, ceili(a.distance_to(b)), 4):
			var p := a.lerp(b, e / a.distance_to(b))
			rod(Vector3(p.x, float(d.w) - 3.0, p.y), Vector3(p.x, y - 0.05, p.y), 0.11, _dim(OLD, 0.7), 6)


## A bank of rocks: a net of triangles, each a flat face of its own.
func _rocks(d: Dictionary, whole: PackedVector2Array, part: PackedVector2Array, k: Vector2i, n: int) -> void:
	var step := 5.5 if plain else 2.1
	var water: float = d.w
	var crest := float(d.y) - 0.05
	var inner := {}
	for q: float in d.get("in", []):
		inner[int(q)] = true
	var edges := PackedVector2Array()             # what it slopes down to
	var joins := PackedVector2Array()             # where it goes on as concrete: level with it
	for q in whole.size():
		(joins if inner.has(q) else edges).append_array([whole[q], whole[(q + 1) % whole.size()]])
	var run := clampf(float(d.half) * 0.75, 1.2, 4.0)
	var flats: Array = d.get("flat", []).map(func(f: Array) -> Vector3: return Vector3(f[0] - k.x * TILE, (k.y + 1) * TILE - f[1], f[2]))
	var points := PackedVector2Array()
	var high := PackedFloat32Array()
	# Along the edge, the same way from both sides of a tile's end.
	for q in part.size():
		var a := part[q]
		var b := part[(q + 1) % part.size()]
		var many := maxi(1, roundi(a.distance_to(b) / step))
		for e in many:
			var p := a.lerp(b, float(e) / many)
			points.append(p)
			high.append(_rock_top(p, edges, joins, run, water, crest, flats, k))
	var rim := points.size()
	var ring := points.duplicate()
	var box := Rect2(part[0], Vector2.ZERO)
	for p in part:
		box = box.expand(p)
	for r in range(floori(box.position.y / step), ceili(box.end.y / step) + 1):
		for c in range(floori(box.position.x / step), ceili(box.end.x / step) + 1):
			var rnd := hash(Vector2i(c + k.x * 500, r - k.y * 500))
			var p := Vector2(c + 0.5 * (r & 1) + (rnd % 97) / 97.0 * 0.4, r + (rnd / 97 % 89) / 89.0 * 0.4) * step
			if box.has_point(p) and Geometry2D.is_point_in_polygon(p, part) and _off(p, ring) > step * 0.4:
				points.append(p)
				high.append(_rock_top(p, edges, joins, run, water, crest, flats, k))
	var tris := Geometry2D.triangulate_delaunay(points)
	for q in range(0, tris.size(), 3):
		var a := points[tris[q]]
		var b := points[tris[q + 1]]
		var c := points[tris[q + 2]]
		var mid := (a + b + c) / 3.0
		if not Geometry2D.is_point_in_polygon(mid, part):
			continue
		var p := [Vector3(a.x, high[tris[q]], a.y), Vector3(b.x, high[tris[q + 1]], b.y), Vector3(c.x, high[tris[q + 2]], c.y)]
		var tone: Color = ROCKS[absi(hash(Vector2i(mid * 4.0) + k)) % ROCKS.size()]
		tone.a = K.GRANITE / 255.0
		if (p[0].y + p[1].y + p[2].y) / 3.0 < water + 0.35:
			tone = _dim(tone, 0.62)
		fan(p, _normal(p), tone, [a, b, c])
		firm(p)
	# And on down under the water.
	for q in rim:
		var a := ring[q]
		var b := ring[(q + 1) % rim]
		if _cut_here(a, b):
			continue
		var w := a.distance_to(b)
		var o := Vector2((b - a).y, -(b - a).x) / maxf(w, 0.01) * 2.6
		var p := [Vector3(a.x + o.x, water - BED, a.y + o.y), Vector3(b.x + o.x, water - BED, b.y + o.y), Vector3(b.x, high[(q + 1) % rim], b.y), Vector3(a.x, high[q], a.y)]
		fan(p, _normal(p), _dim(Color(ROCKS[2], K.GRANITE / 255.0), 0.6), [Vector2(0, 0), Vector2(w, 0), Vector2(w, 3), Vector2(0, 3)])
		firm(p)


static func _off(p: Vector2, ring: PackedVector2Array) -> float:
	var best := INF
	for q in ring:
		best = minf(best, p.distance_squared_to(q))
	return sqrt(best)


static func _rock_top(p: Vector2, edges: PackedVector2Array, joins: PackedVector2Array, run: float, water: float, crest: float, flats: Array, k: Vector2i) -> float:
	for f: Vector3 in flats:
		if p.distance_to(Vector2(f.x, f.y)) < f.z:
			return crest
	for q in range(0, joins.size(), 2):
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, joins[q], joins[q + 1])) < 4.0:
			return crest
	var far := INF
	for q in range(0, edges.size(), 2):
		far = minf(far, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, edges[q], edges[q + 1])))
	far = sqrt(far)
	var y := lerpf(water - 0.35, crest, clampf(far / run, 0.0, 1.0))
	var there := Vector2i(roundi((p.x + k.x * TILE) * 5.0), roundi((p.y - (k.y + 1) * TILE) * 5.0))
	return y + (absi(hash(there)) % 101 / 100.0 - 0.72) * (0.42 if far < run + 0.6 else 0.26)
