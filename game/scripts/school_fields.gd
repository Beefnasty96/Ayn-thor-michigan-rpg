class_name SchoolFields
extends SchoolMaker
## What the schools on a tile have to play on, where it really is (Schools.fields_on): football fields with the team's name
## in the end zones, tracks, baseball and softball diamonds, soccer goals, tennis and basketball courts, playgrounds.
## Everything flat lies on the ground's own triangles (GroundDrape). The fences go to FenceKit, see `runs`.
## A field has a frame of its own: `a` meters along it from its middle (a diamond: from home plate), `b` across it.
## Safe on worker threads.

const PAINTED := Color(0.93, 0.93, 0.91, K.PAINT / 255.0)
const YELLOWED := Color(0.94, 0.78, 0.16, K.PAINT / 255.0)
const INFIELD := Color(0.58, 0.44, 0.34, K.CORK / 255.0)
const ASPHALT := Color(0.27, 0.27, 0.28, K.CORK / 255.0)
const CHIPS := Color(0.60, 0.46, 0.32, K.CHIPBOARD / 255.0)
const ALUMINUM := Color(0.74, 0.76, 0.78, K.RIBBED / 255.0)
const POLE_ := Color(0.62, 0.64, 0.66, K.STEEL / 255.0)
const LAMP_ := Color(0.84, 0.86, 0.88, K.PLASTIC / 255.0)
const TIMBER := Color(0.50, 0.38, 0.27, K.OLD_WOOD / 255.0)
const LOW_ := 0.030                ## how high the surface of a field lies on the ground, and the lines on it
const LINE_ := 0.050
const FINE_VIEW := 110.0           ## small things are seen from this far, beyond the edge of their field
const EDGE_ := 1.0                 ## nothing stands closer than this to the edge of a tile

var land: Dictionary
var ground: GroundDrape
var occ: Dictionary
var roads: Dictionary              ## see roads_of()
var runs := []                     ## fences for FenceKit
var parts := []                    ## [ArrayMesh, seen from how far]: the small things of each field
var _h_: Dictionary                ## the school
var _mid_ := Vector2.ZERO
var _da := Vector2.RIGHT           ## the ways a and b go on the tile
var _db := Vector2.DOWN


func start(t: Dictionary, drape: GroundDrape, buildings: Dictionary, streets: Dictionary) -> void:
	roads = streets
	land = t
	ground = drape
	occ = buildings


## One school at a time.
func of_school(h: Dictionary) -> void:
	_h_ = h
	var c := Schools.colors(h)
	_l = {"hue": c[0], "hue2": c[1], "theme": int(h.i), "site": h, "room": 9.0}


func all_on(k: Vector2i) -> void:
	for f: Array in Schools.fields_on(k):
		of_school(f[0])
		field(f[1])


func field(f: Array) -> void:
	_mid_ = Hospital._local(land, _h_, Vector2(f[1], f[2]))
	_da = Hospital._way(f[3])
	_db = Vector2(-_da.y, _da.x)
	rng.seed = hash([_h_.key, f[1], f[2]])
	shift = Vector2.ZERO
	at = Transform3D.IDENTITY
	fine = Buf.new()
	detail(false)
	match String(f[0]):
		"foot": _football(f)
		"soc": _soccer(f)
		"track": _track(f)
		"ball": _diamond(f)
		"ten": _tennis(f)
		"bas": _hoops(f)
		"vol": _volleyball(f)
		"four": _four_square(f)
		"gaga": _gaga(f)
		"play": _playground(f)
	detail(false)
	at = Transform3D.IDENTITY
	if not fine.idx.is_empty():
		parts.append([fine.mesh(), FINE_VIEW + maxf(f[4], f[5]) * 0.55])


## The pieces of road on this tile: 16 m cell -> [[from, to, half as wide, a footpath?]].
static func roads_of(t: Dictionary) -> Dictionary:
	var out := {}
	for r: Dictionary in t.vec.get("roads", []):
		if String(r.c).begins_with("water_") or r.has("br"):
			continue
		var o: Array = r.p
		var foot: bool = r.c in ["footway", "sidewalk", "path", "steps", "cycleway"]
		var half: float = 1.0 if foot else float(r.w) * 0.5
		for q in range(0, o.size() - 5, 3):
			var a := Vector2(o[q], o[q + 1])
			var b := Vector2(o[q + 3], o[q + 4])
			var piece := [a, b, half, foot]
			var lo := ((a.min(b) - Vector2.ONE * (half + 1.0)) / 16.0).floor()
			var up := ((a.max(b) + Vector2.ONE * (half + 1.0)) / 16.0).floor()
			for x in range(maxi(int(lo.x), 0), mini(int(up.x), 63) + 1):
				for y in range(maxi(int(lo.y), 0), mini(int(up.y), 63) + 1):
					var k := x * 64 + y
					if not out.has(k):
						out[k] = []
					out[k].append(piece)
	return out


## Is p on a road, or less than `margin` (at most 1 m) beside it?
func on_road(p: Vector2, margin: float) -> bool:
	for r: Array in roads.get(int(p.x / 16.0) * 64 + int(p.y / 16.0), []):
		if Geometry2D.get_closest_point_to_segment(p, r[0], r[1]).distance_to(p) < r[2] + (0.0 if r[3] else margin):
			return true
	return false


# ------------------------------------------------------------------ flat on the ground

func _on(a: float, b: float) -> Vector2:
	return _mid_ + _da * a + _db * b


## A convex shape on the ground, points in the field's frame, `up` over it.
func _lay(pts: PackedVector2Array, up: float, col: Color) -> void:
	var there := PackedVector2Array()
	var box_ := Rect2(_on(pts[0].x, pts[0].y), Vector2.ZERO)
	for p in pts:
		there.append(_on(p.x, p.y))
		box_ = box_.expand(there[-1])
	var tile := Rect2(0, 0, MapTileBuilder.TILE, MapTileBuilder.TILE)
	if not tile.intersects(box_):
		return
	if not tile.encloses(box_):
		var cut := Geometry2D.intersect_polygons(there, PackedVector2Array([Vector2.ZERO, Vector2(tile.end.x, 0), tile.end, Vector2(0, tile.end.y)]))
		if cut.is_empty():
			return
		there = cut[0]
	for poly in ground._split(there):
		if poly.size() < 3:
			continue
		var i0 := _b.v.size()
		for p in poly:
			ground._sample(p)
			_b.v.append(Vector3(p.x, ground._z + up, p.y))
			_b.n.append(ground._nrm.normalized())
			_b.c.append(col)
			_b.uv.append(p)
		for k in range(1, poly.size() - 1):
			MapTileBuilder._add_tri(_b.idx, _b.v, i0, i0 + k, i0 + k + 1, Vector3.UP)


## A rectangle from a0 to a1 and b0 to b1.
func _area(a0: float, a1: float, b0: float, b1: float, up: float, col: Color) -> void:
	var na := maxi(1, ceili((a1 - a0) / 12.0))
	var nb := maxi(1, ceili((b1 - b0) / 12.0))
	for q in na:
		for k in nb:
			var x0 := lerpf(a0, a1, float(q) / na)
			var x1 := lerpf(a0, a1, float(q + 1) / na)
			var y0 := lerpf(b0, b1, float(k) / nb)
			var y1 := lerpf(b0, b1, float(k + 1) / nb)
			_lay(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]), up, col)


## A painted line: cut where it goes over an edge of the ground's triangles.
func _line_on(p: Vector2, q: Vector2, wide: float, col: Color, up := LINE_) -> void:
	var a := _on(p.x, p.y)
	var b := _on(q.x, q.y)
	const T := MapTileBuilder.TILE
	if minf(a.x, b.x) < 0.0 or minf(a.y, b.y) < 0.0 or maxf(a.x, b.x) > T or maxf(a.y, b.y) > T:
		# What is on the next tile is drawn there.
		var in_ := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), PackedVector2Array([Vector2.ZERO, Vector2(T, 0), Vector2(T, T), Vector2(0, T)]))
		if in_.is_empty():
			return
		a = in_[0][0]
		b = in_[0][in_[0].size() - 1]
	var long := a.distance_to(b)
	if long < 0.02:
		return
	var off := (b - a).orthogonal() / long * wide * 0.5
	var cuts := [0.0, 1.0]
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var x0 := a.dot(axis) / ground.s
		var x1 := b.dot(axis) / ground.s
		if absf(x1 - x0) > 1e-6:
			for k in range(ceili(minf(x0, x1)), floori(maxf(x0, x1)) + 1):
				cuts.append(clampf((k - x0) / (x1 - x0), 0.0, 1.0))
	cuts.sort()
	var before := -1
	var last := -1.0
	for x: float in cuts:
		if (x - last) * long < 0.05:
			continue
		last = x
		var m := a.lerp(b, x)
		ground._sample(m)
		var n := ground._nrm.normalized()
		var lean := (off.x * n.x + off.y * n.z) / maxf(n.y, 0.2)
		var i := _b.v.size()
		for side_: float in [1.0, -1.0]:
			_b.v.append(Vector3(m.x + off.x * side_, ground._z + up - lean * side_, m.y + off.y * side_))
			_b.n.append(n)
			_b.c.append(col)
			_b.uv.append(Vector2(x * long, side_ * wide * 0.5))
		if before >= 0:
			MapTileBuilder._add_tri(_b.idx, _b.v, before, before + 1, i, Vector3.UP)
			MapTileBuilder._add_tri(_b.idx, _b.v, before + 1, i + 1, i, Vector3.UP)
		before = i


## Lines round a rectangle.
func _frame(a0: float, a1: float, b0: float, b1: float, wide: float, col: Color, up := LINE_) -> void:
	var o := wide * 0.5
	_line_on(Vector2(a0 - o, b0), Vector2(a1 + o, b0), wide, col, up)
	_line_on(Vector2(a0 - o, b1), Vector2(a1 + o, b1), wide, col, up)
	_line_on(Vector2(a0, b0 + o), Vector2(a0, b1 - o), wide, col, up)
	_line_on(Vector2(a1, b0 + o), Vector2(a1, b1 - o), wide, col, up)


func _arc_on(c: Vector2, r: float, from: float, to: float, wide: float, col: Color, up := LINE_) -> void:
	var n := maxi(4, ceili(absf(to - from) * maxf(r, 1.0) / 1.6))
	for q in n:
		_line_on(c + Vector2.from_angle(lerpf(from, to, float(q) / n)) * r, c + Vector2.from_angle(lerpf(from, to, float(q + 1) / n)) * r, wide, col, up)


## A round spot.
func _spot_on(c: Vector2, r: float, up: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for q in 14:
		pts.append(c + Vector2.from_angle(TAU * q / 14.0) * r)
	_lay(pts, up, col)


## Letters painted on the ground, h high, their middle at c: `top` is the way their tops point.
func _word_on(text: String, c: Vector2, h: float, top: Vector2, col: Color, most := INF, up := LINE_) -> void:
	text = text.to_upper()
	const WIDE := 0.66
	const GAP := 0.30
	var right := Vector2(-top.y, top.x)
	var long := 0.0
	for l in text:
		long += (WIDE + GAP) * h if GLYPHS.has(l) else 0.5 * h
	long -= GAP * h
	var f := minf(1.0, most / maxf(long, 0.01))
	var x := -long * f * 0.5
	var thick := h * 0.19 * lerpf(1.0, f, 0.6)
	for l in text:
		if not GLYPHS.has(l):
			x += 0.5 * h * f
			continue
		for line: Array in GLYPHS[l]:
			for q in range(0, line.size() - 2, 2):
				var p0 := c + right * (x + float(line[q]) * WIDE * h * f) + top * ((float(line[q + 1]) - 0.5) * (h - thick))
				var p1 := c + right * (x + float(line[q + 2]) * WIDE * h * f) + top * ((float(line[q + 3]) - 0.5) * (h - thick))
				var e := (p1 - p0).normalized() * thick * 0.5
				_line_on(p0 - e, p1 + e, thick, col, up)
		x += (WIDE + GAP) * h * f


## The mascot (or the school's letter) on the ground, r in every direction from c.
func _emblem_on(c: Vector2, r: float, top: Vector2) -> void:
	var name := Schools.mascot(_h_)
	var right := Vector2(-top.y, top.x)
	var up := LINE_ + 0.012
	if name == "":
		_spot_on(c, r, up, _second(K.PAINT))
		_spot_on(c, r * 0.90, up + 0.010, _team(K.PAINT))
		_word_on(Schools.letter(_h_), c, r * 1.1, top, _tone(Schools.against(_h_, _l.hue), K.PAINT), INF, up + 0.02)
		return
	for s: Array in Schools.shapes(name):
		var pts := PackedVector2Array()
		for q in range(1, s.size() - 1, 2):
			pts.append(c + (right * float(s[q]) + top * float(s[q + 1])) * r)
		var tri := Geometry2D.triangulate_polygon(pts)
		var col := _tone(Schools.tone(_h_, int(s[0])), K.PAINT)
		for q in range(0, tri.size(), 3):
			_lay(PackedVector2Array([pts[tri[q]], pts[tri[q + 1]], pts[tri[q + 2]]]), up, col)
		up += 0.006


# ------------------------------------------------------------------ standing on it

func _here(p: Vector2) -> bool:
	return Rect2(EDGE_, EDGE_, MapTileBuilder.TILE - EDGE_ * 2.0, MapTileBuilder.TILE - EDGE_ * 2.0).has_point(p)


func _height(p: Vector2) -> float:
	return MapTileBuilder.height_at(land, p.x, p.y)


## Go to (a, b), to draw something there that faces `way` (in the field's frame). False if that is on another tile.
func _go_to(a: float, b: float, way: Vector2, y := NAN) -> bool:
	var p := _on(a, b)
	if not _here(p):
		return false
	var out := _da * way.x + _db * way.y
	at = Transform3D(Basis(Vector3(out.y, 0, -out.x), Vector3.UP, Vector3(out.x, 0, out.y)), Vector3(p.x, _height(p) if is_nan(y) else y, p.y))
	return true


## Is a rectangle round (a, b) free of buildings and roads, and on this tile?
func _is_free(a: float, b: float, half_a: float, half_b: float) -> bool:
	for q in 5:
		for k in 3:
			var p := _on(a + half_a * (q * 0.5 - 1.0), b + half_b * (k - 1.0))
			if not _here(p) or InteriorBuilder._inside_other(occ, p, -1):
				return false
	return not [Vector2(-0.8, 0), Vector2(0, 0), Vector2(0.8, 0)].any(func(o): return on_road(_on(a + o.x * half_a, b + o.y * half_b), 0.5))


## The lowest and highest ground under a rectangle.
func _lies(a: float, b: float, half_a: float, half_b: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for q in 5:
		for k in 3:
			var y := _height(_on(a + half_a * (q * 0.5 - 1.0), b + half_b * (k - 1.0)))
			out = Vector2(minf(out.x, y), maxf(out.y, y))
	return out


## A fence through points of the field's frame. Not where there is one already.
func _fence(pts: Array, high: float, closed := false, tint := Color(0.70, 0.72, 0.72)) -> void:
	var line := []
	for p: Vector2 in pts:
		line.append(_on(p.x, p.y))
	if closed:
		line.append(line[0])
	var piece := PackedVector2Array()
	for q in line.size() - 1:
		var a: Vector2 = line[q]
		var b: Vector2 = line[q + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 6.0))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var e := a.lerp(b, float(k + 1) / n)
			var ok := _here(p) and _here(e) and not _fenced(p.lerp(e, 0.5)) and not InteriorBuilder._inside_other(occ, p, -1) and not InteriorBuilder._inside_other(occ, e, -1)
			if ok:
				if piece.is_empty():
					piece.append(p)
				piece.append(e)
			if not ok or q == line.size() - 2 and k == n - 1:
				if piece.size() > 1:
					runs.append({"kind": FenceKit.CHAIN, "high": high, "tint": tint, "pts": _corners_of(piece)})
				piece = PackedVector2Array()


## Without the points on straight stretches.
static func _corners_of(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for q in range(1, pts.size() - 1):
		if pts[q].distance_to(out[-1]) > 0.05 and absf((pts[q] - out[-1]).normalized().cross((pts[q + 1] - pts[q]).normalized())) > 0.01:
			out.append(pts[q])
	out.append(pts[-1])
	return out


func _fenced(p: Vector2) -> bool:
	for f: Dictionary in land.vec.get("fences", []):
		if McFatface._near_line(f.p, p, 3.5):
			return true
	return false


## A tall pole with floodlights that look the way `way`.
func _floodlight(a: float, b: float, way: Vector2, high := 21.0) -> void:
	if not _is_free(a, b, 0.6, 0.6) or not _go_to(a, b, way):
		return
	turned(0.0, 0.0, [Vector2(0.42, -0.4), Vector2(0.42, 0.7), Vector2(0.22, 0.72), Vector2(0.11, high)], 8, POLE_)
	for y: float in [high - 0.3, high - 1.5]:
		box(-2.1, 2.1, y - 0.07, y + 0.07, -0.02, 0.12, POLE_)
		for q in 5:
			inside(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-1.8 + q * 0.9, y, 0.28)), func(): box(-0.30, 0.30, -0.28, 0.28, -0.12, 0.10, LAMP_))
	bump(-0.3, 0.3, 0.0, high, -0.3, 0.3)


## Rows of planks: `long` wide, they face b's `way` (1 or -1), the lowest at distance b from the middle.
func _stands(a: float, b: float, way: float, long: float, rows: int, press := false) -> bool:
	const RISE := 0.24
	const DEEP := 0.70
	var deep := rows * DEEP + 0.6
	var mid := b - way * deep * 0.5
	if not _is_free(a, mid, long * 0.5 + 0.6, deep * 0.5):
		return false
	var lies := _lies(a, mid, long * 0.5, deep * 0.5)
	if lies.y - lies.x > 2.4:
		return false
	_go_to(a, b, Vector2(0, way), lies.y)
	var low := lies.x - lies.y - 0.2
	var half := long * 0.5
	var seat := ALUMINUM if int(_h_.i) % 3 else _team(K.PLASTIC)
	for q in rows:
		var z := -q * DEEP
		var y := q * RISE + 0.20
		box(-half, half, y, y + 0.05, z - DEEP - 0.02, z, ALUMINUM, FRONT | TOP | BOTTOM)                          # to walk on
		box(-half, half, y + 0.40, y + 0.45, z - DEEP - 0.02, z - DEEP + 0.24, seat, ALL)
		bump(-half, half, y - 0.1, y + 0.05, z - DEEP, z)
		bump(-half, half, y + 0.05, y + 0.45, z - DEEP, z - DEEP + 0.24)
	var top := rows * RISE + 0.20
	var back := -rows * DEEP
	var n := maxi(2, roundi(long / 5.0))
	for q in n + 1:
		var x := lerpf(-half + 0.1, half - 0.1, float(q) / n)
		rod(Vector3(x, 0.10, 0.0), Vector3(x, top - 0.05, back), 0.05, POLE_, 5)
		for k in 3:
			var z := back * (0.33 * k + 0.32)
			rod(Vector3(x, low, z), Vector3(x, -z / DEEP * RISE + 0.15, z), 0.045, POLE_, 5)
	for y: float in [0.55, 1.05]:
		bar([Vector3(-half, y + 0.2, 0.0), Vector3(-half, top + y, back), Vector3(half, top + y, back), Vector3(half, y + 0.2, 0.0)], 0.028, POLE_, 5)
	for x: float in [-half, half]:
		rod(Vector3(x, 0.0, 0.0), Vector3(x, 1.25, 0.0), 0.028, POLE_, 5)
		rod(Vector3(x, low, back), Vector3(x, top + 1.05, back), 0.04, POLE_, 5)
	var fence_ := PackedVector3Array()
	for p: Array in [[Vector3(-half, 0, 0), Vector3(-half, 0, back), 0.0, top], [Vector3(half, 0, 0), Vector3(half, 0, back), 0.0, top], [Vector3(-half, 0, back), Vector3(half, 0, back), top, top]]:
		var c: Array = [p[0] + Vector3(0, p[2], 0), p[1] + Vector3(0, p[3], 0), p[1] + Vector3(0, float(p[3]) + 1.1, 0), p[0] + Vector3(0, float(p[2]) + 1.1, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			fence_.append(at * (c[k] as Vector3))
	solid.append_array(fence_)
	if press:
		var y := top + 0.35
		var wide := minf(5.0, half * 0.5)
		box(-wide, wide, y, y + 2.5, back - 2.6, back - 0.1, _team(K.STEEL), ALL)
		box(-wide + 0.3, wide - 0.3, y + 1.0, y + 1.9, back - 0.1, back - 0.06, Color(0.10, 0.12, 0.14, K.PAINT / 255.0), FRONT)
		box(-wide - 0.25, wide + 0.25, y + 2.5, y + 2.62, back - 2.8, back + 0.35, _second(K.STEEL), ALL)
		_word(Schools.short_name(_h_), 0.0, y + 2.02, 0.36, back - 0.055, _tone(Schools.against(_h_, _l.hue), K.PAINT), wide * 2.0 - 0.5)
		for x: float in [-wide + 0.2, wide - 0.2]:
			for z: float in [back - 2.4, back - 0.3]:
				rod(Vector3(x, low, z), Vector3(x, y, z), 0.09, POLE_, 6)
		bump(-wide, wide, y, y + 2.6, back - 2.6, back - 0.1)
	return true


## A long bench for the team.
func _team_bench(a: float, b: float, way: Vector2, long := 5.0) -> void:
	if not _is_free(a, b, 0.5, 0.5) or not _go_to(a, b, way):
		return
	box(-long * 0.5, long * 0.5, 0.42, 0.46, -0.15, 0.15, ALUMINUM, ALL)
	for q in 3:
		var x := (q - 1) * long * 0.42
		box(x - 0.03, x + 0.03, -0.15, 0.42, -0.14, 0.14, POLE_, SIDES)
	bump(-long * 0.5, long * 0.5, 0.0, 0.46, -0.15, 0.15)


# ------------------------------------------------------------------ football

func _track_round(f: Array) -> Array:
	for o: Array in _h_.f:
		if o[0] == "track" and Vector2(o[1], o[2]).distance_to(Vector2(f[1], f[2])) < 26.0:
			return o
	return []


func _football(f: Array) -> void:
	var big: bool = _h_.k in ["h", "c", "t"]
	var full := float(f[4]) >= 98.0
	var long: float = clampf(f[4], 98.0, 109.73) if full else float(f[4])
	var wide: float = minf(f[5], 48.8) if full else minf(f[5], long * 0.45)
	var yard := long / 120.0
	var track := _track_round(f)
	var lit := int(f[6]) == 1
	var turf := big and full and (lit or not track.is_empty()) and rng.randf() < 0.72
	var s := long * 0.5
	var w := wide * 0.5
	if turf:
		var green := Color(0.20, 0.36, 0.18, K.TWEED / 255.0)
		for q in range(1, 11):
			_area(-s + q * yard * 10.0, -s + (q + 1) * yard * 10.0, -w - 2.4, w + 2.4, LOW_, green if q % 2 else green.lightened(0.07))
		for e: float in [-1.0, 1.0]:
			_area(minf(e * s, e * (s - yard * 10.0)), maxf(e * s, e * (s - yard * 10.0)), -w, w, LOW_, _team(K.TWEED))
			_area(minf(e * s, e * (s + 2.4)), maxf(e * s, e * (s + 2.4)), -w - 2.4, w + 2.4, LOW_, green)
			for g: float in [-1.0, 1.0]:
				_area(minf(e * s, e * (s - yard * 10.0)), maxf(e * s, e * (s - yard * 10.0)), minf(g * w, g * (w + 2.4)), maxf(g * w, g * (w + 2.4)), LOW_, green)
	var white := PAINTED if turf else Color(0.86, 0.87, 0.83, K.PAINT / 255.0)
	_frame(-s, s, -w, w, 0.32 if big else 0.16, white)
	for q in range(1, 22):
		var a := -s + yard * (5.0 + q * 5.0)
		_line_on(Vector2(a, -w), Vector2(a, w), 0.24 if q == 1 or q == 21 else 0.13, white)
	if big:
		detail(true)
		for q in range(1, 100):
			var a := -s + yard * (10.0 + q)
			if q % 5 == 0:
				continue
			for b: float in [-w + 0.6, -w * 0.33, w * 0.33, w - 0.6]:
				_line_on(Vector2(a, b - 0.3), Vector2(a, b + 0.3), 0.10, white)
		detail(false)
		for q in range(1, 10):
			var a := -s + yard * (10.0 + q * 10.0)
			var n := str(mini(q, 10 - q))
			for e: float in [-1.0, 1.0]:
				# Whoever stands at the side can read them.
				var top := Vector2(0, -e)
				var right := Vector2(-top.y, top.x)
				_word_on(n, Vector2(a, e * (w - 8.0)) - right * 1.15, 1.9, top, white)
				_word_on("0", Vector2(a, e * (w - 8.0)) + right * 1.15, 1.9, top, white)
	if big and (turf or rng.randf() < 0.5):
		var names := [Schools.short_name(_h_), String(_h_.t) if String(_h_.t) != "" and String(_h_.t).length() < 16 else Schools.short_name(_h_)]
		for q in 2:
			var e := -1.0 if q == 0 else 1.0
			var ink := _tone(Schools.against(_h_, _l.hue), K.PAINT) if turf else white
			_word_on(names[q], Vector2(e * (s - yard * 5.0), 0.0), 5.4, Vector2(e, 0), ink, wide - 6.0)
		if turf:
			_emblem_on(Vector2.ZERO, 6.2, Vector2(0, -1))
	for e: float in [-1.0, 1.0]:
		_goalpost(e * (s + 0.4), e, big)
	if not big:
		return
	var off := w + 6.5
	var beyond := s + 12.0
	if not track.is_empty():
		off = float(track[5]) * 0.5 + 3.5
		beyond = float(track[4]) * 0.5 + 4.0
	for e: float in [-1.0, 1.0]:
		_team_bench(-6.0, e * (w + 4.4), Vector2(0, -e), 6.0)
		_team_bench(6.0, e * (w + 4.4), Vector2(0, -e), 6.0)
	# The side near the school is the home side.
	var home := 1.0 if _on(0, off).distance_to(Hospital._local(land, _h_, Vector2.ZERO)) < _on(0, -off).distance_to(Hospital._local(land, _h_, Vector2.ZERO)) else -1.0
	var size := clampf(float(_h_.c) / 1200.0, 0.35, 1.0)
	if lit or not track.is_empty() or rng.randf() < 0.4:
		if not _stands(0.0, home * off, -home, roundf(lerpf(22.0, 60.0, size)), roundi(lerpf(6.0, 14.0, size)), true):
			_stands(0.0, -home * off, home, roundf(lerpf(18.0, 46.0, size)), roundi(lerpf(5.0, 11.0, size)), true)
		else:
			_stands(0.0, -home * off, home, roundf(lerpf(14.0, 36.0, size)), roundi(lerpf(4.0, 8.0, size)))
		for e: float in [1.0, -1.0]:
			if _scoreboard(e * beyond, 0.0, Vector2(-e, 0)):
				break
	if lit:
		for a: float in [-s * 0.72, s * 0.72]:
			for e: float in [-1.0, 1.0]:
				for more: float in [9.5, 5.0, 1.5]:
					if _is_free(a, e * (off + more), 0.6, 0.6):
						_floodlight(a, e * (off + more), Vector2(0, -e))
						break


func _goalpost(a: float, e: float, big: bool) -> void:
	if not _is_free(a + e * 1.0, 0.0, 0.5, 3.6) or not _go_to(a, 0.0, Vector2(-e, 0)):
		return
	var c := YELLOWED if int(_h_.i) % 3 else PAINTED
	var half := 3.55
	var top := 9.2 if big else 6.4
	if big:
		bar([Vector3(0, -0.4, -1.4), Vector3(0, 2.5, -1.4), Vector3(0, 3.05, -0.8), Vector3(0, 3.05, 0)], 0.085, c, 8)
		turned(0.0, -1.4, [Vector2(0.26, -0.1), Vector2(0.26, 1.85), Vector2(0.20, 1.9), Vector2(0.0, 1.9)], 10, _team(K.LEATHER))
		bump(-0.26, 0.26, 0.0, 2.6, -1.66, -1.14)
	else:
		for x: float in [-half, half]:
			rod(Vector3(x, -0.4, 0), Vector3(x, 3.05, 0), 0.06, c, 6)
			bump(x - 0.07, x + 0.07, 0.0, 3.0, -0.07, 0.07)
	rod(Vector3(-half, 3.05, 0), Vector3(half, 3.05, 0), 0.07, c, 8)
	for x: float in [-half, half]:
		rod(Vector3(x, 3.05, 0), Vector3(x, top, 0), 0.05, c, 6)


func _scoreboard(a: float, b: float, way: Vector2) -> bool:
	var across := Vector2(way.y, -way.x)
	if not _is_free(a, b, 0.8 + 3.4 * absf(across.x), 0.8 + 3.4 * absf(across.y)) or not _go_to(a, b, way):
		return false
	var half := 3.6
	for x: float in [-2.4, 2.4]:
		box(x - 0.13, x + 0.13, -0.5, 5.9, -0.30, -0.06, POLE_, SIDES)
		bump(x - 0.13, x + 0.13, 0.0, 5.9, -0.30, -0.06)
	box(-half, half, 2.6, 5.1, -0.06, 0.16, _team(K.STEEL), ALL)
	box(-half, half, 5.1, 6.0, -0.06, 0.12, _second(K.STEEL), ALL)
	bump(-half, half, 2.6, 6.0, -0.06, 0.16)
	_word(Schools.short_name(_h_), 0.0, 5.28, 0.54, 0.125, _tone(Schools.against(_h_, _l.hue2), K.PAINT), half * 2.0 - 0.6)
	var ink := _tone(Schools.against(_h_, _l.hue), K.PAINT)
	var black := Color(0.06, 0.06, 0.07, K.PLASTIC / 255.0)
	var amber := Color(0.80, 0.50, 0.12, K.PLASTIC / 255.0)
	for e: Array in [["HOME", -2.4], ["GUEST", 2.4]]:
		_word(e[0], e[1], 4.58, 0.30, 0.165, ink, 1.8)
		box(float(e[1]) - 0.75, float(e[1]) + 0.75, 3.35, 4.40, 0.16, 0.175, black, FRONT)
	_word("QTR", 0.0, 3.28, 0.20, 0.165, ink)
	box(-1.05, 1.05, 3.75, 4.75, 0.16, 0.175, black, FRONT)
	box(-0.28, 0.28, 2.72, 3.20, 0.16, 0.175, black, FRONT)
	detail(true)
	# As it was when everybody ran.
	_word(str(rng.randi_range(0, 34)), -2.4, 3.48, 0.78, 0.18, amber, 1.3)
	_word(str(rng.randi_range(0, 34)), 2.4, 3.48, 0.78, 0.18, amber, 1.3)
	_word("%d.%02d" % [rng.randi_range(0, 11), rng.randi_range(0, 59)], 0.0, 3.92, 0.62, 0.18, amber, 1.9)
	_word(str(rng.randi_range(2, 4)), 0.0, 2.78, 0.36, 0.18, amber)
	detail(false)
	return true


# ------------------------------------------------------------------ the track

func _track(f: Array) -> void:
	var out: float = f[5] * 0.5
	var straight := maxf(0.0, (float(f[4]) - float(f[5])) * 0.5)
	var full := float(f[4]) > 140.0
	var lanes := 8 if full and _h_.k in ["h", "c"] else 6 if full else 4
	var wide := minf(lanes * 1.07, out * 0.34)
	var n := absi(hash(_h_.key))
	var rubber: Color = [Color(0.56, 0.24, 0.18), Color(0.56, 0.24, 0.18), Color(0.20, 0.20, 0.21), (_l.hue as Color).lerp(Color(0.3, 0.3, 0.32), 0.45)][n % 4]
	rubber = _tone(rubber, K.CORK)
	# Right round: the way out from the middle line at every step, and where the bend's middle is.
	var steps := []
	var ns := maxi(1, ceili(straight * 2.0 / 11.0))
	var nb := 18
	for q in ns:
		steps.append([Vector2(lerpf(-straight, straight, float(q) / ns), 0), Vector2(0, 1)])
	for q in nb:
		steps.append([Vector2(straight, 0), Vector2.from_angle(PI * 0.5 - PI * q / nb)])
	for q in ns:
		steps.append([Vector2(lerpf(straight, -straight, float(q) / ns), 0), Vector2(0, -1)])
	for q in nb:
		steps.append([Vector2(-straight, 0), Vector2.from_angle(-PI * 0.5 - PI * q / nb)])
	var at_ := func(q: int, r: float) -> Vector2: return steps[q % steps.size()][0] + steps[q % steps.size()][1] * r
	for q in steps.size():
		_lay(PackedVector2Array([at_.call(q, out - wide), at_.call(q, out), at_.call(q + 1, out), at_.call(q + 1, out - wide)]), LOW_, rubber)
		for e: float in [out - 0.05, out - wide + 0.05]:
			_line_on(at_.call(q, e), at_.call(q + 1, e), 0.10, PAINTED)
		detail(true)
		for l in range(1, lanes):
			_line_on(at_.call(q, out - wide * l / lanes), at_.call(q + 1, out - wide * l / lanes), 0.055, PAINTED)
		detail(false)
	# The finish, and the lanes' numbers behind it.
	_line_on(Vector2(straight, out - wide), Vector2(straight, out), 0.14, PAINTED)
	if full:
		for l in lanes:
			_word_on(str(lanes - l), Vector2(straight - 1.6, out - wide * (l + 0.5) / lanes), 0.80, Vector2(1, 0), PAINTED)
		# Long jump: a strip and a box of sand, inside the bend if there is room.
		if out - wide > 26.0:
			var a := straight + 9.0
			_area(a - 1.2, a, -20.0, 8.0, LOW_ + 0.004, rubber)
			_area(a - 2.0, a + 0.8, 8.0, 15.0, LOW_ + 0.004, Color(0.80, 0.70, 0.50, K.CORK / 255.0))
			# High jump: the fan, two posts and a mat.
			var h := -straight - 12.0
			if _is_free(h - 3.0, 0.0, 2.0, 3.0) and _go_to(h - 3.2, 0.0, Vector2(1, 0)):
				soft(-2.6, 2.6, -0.05, 0.68, -1.6, 1.4, 0.08, _team(K.CLOTH))
				bump(-2.6, 2.6, 0.0, 0.68, -1.6, 1.4)
				for x: float in [-2.1, 2.1]:
					rod(Vector3(x, 0, 1.75), Vector3(x, 2.1, 1.75), 0.03, PAINTED, 5)
				rod(Vector3(-2.1, 1.55, 1.75), Vector3(2.1, 1.55, 1.75), 0.018, YELLOWED, 5)
	# Hurdles somebody left in the lanes.
	if full and rng.randf() < 0.6:
		var side_ := 1.0 if rng.randf() < 0.5 else -1.0
		for q in rng.randi_range(2, 5):
			for l in lanes:
				if rng.randf() < 0.45 and _go_to(-straight * 0.7 + q * 8.5, side_ * (out - wide * (l + 0.5) / lanes), Vector2(-side_, 0)):
					var down := rng.randf() < 0.3
					if down:
						at = at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.04, 0))
					box(-0.52, 0.52, 0.76, 0.84, -0.02, 0.02, PAINTED, ALL)
					for x: float in [-0.44, 0.44]:
						bar([Vector3(x, 0.80, 0), Vector3(x, 0.03, 0), Vector3(x, 0.03, 0.55)], 0.017, POLE_, 5)


# ------------------------------------------------------------------ baseball and softball

func _diamond(f: Array) -> void:
	var reach: float = f[4]
	var hard := reach > 98.0
	# From base to base, to the pitcher, and how far the dirt goes from there.
	var side_ := 27.4 if hard else 18.3 if reach > 52.0 else clampf(reach * 0.32, 8.0, 18.3)
	var mound := side_ * (18.44 / 27.43 if hard else 13.1 / 18.29)
	var arc := side_ * (28.9 / 27.4 if hard else 1.03)
	var big: bool = _h_.k in ["h", "c", "t"]
	var dirt := _tone(Color.from_hsv(INFIELD.h, INFIELD.s * rng.randf_range(0.75, 1.1), INFIELD.v * rng.randf_range(0.92, 1.12)), K.CORK)
	# (a: to the middle of the outfield, so that first and third base are at 45 degrees.)
	var edge := func(w: float) -> float:
		var d := Vector2.from_angle(w)
		var m := d.x * mound
		return m + sqrt(maxf(arc * arc - mound * mound + m * m, 0.0))
	const N := 16
	var inset := side_ * 0.075
	var lawn := side_ - inset * 2.0
	var grass := hard and (big or rng.randf() < 0.6)
	for q in N:
		var w0 := lerpf(-PI * 0.27, PI * 0.27, float(q) / N)
		var w1 := lerpf(-PI * 0.27, PI * 0.27, float(q + 1) / N)
		var d0 := Vector2.from_angle(w0)
		var d1 := Vector2.from_angle(w1)
		var o0: float = edge.call(w0)
		var o1: float = edge.call(w1)
		if grass:
			# A square of lawn inside the bases.
			var i0 := _through(w0, inset, lawn)
			var i1 := _through(w1, inset, lawn)
			if i0.x < i0.y or i1.x < i1.y:
				_lay(PackedVector2Array([Vector2.ZERO, d0 * i0.x, d1 * i1.x]), LOW_, dirt)
				_lay(PackedVector2Array([d0 * i0.y, d0 * o0, d1 * o1, d1 * i1.y]), LOW_, dirt)
				continue
		_lay(PackedVector2Array([Vector2.ZERO, d0 * o0, d1 * o1]), LOW_, dirt)
	_spot_on(Vector2.ZERO, side_ * 0.145, LOW_ - 0.006, dirt)
	if grass:
		_spot_on(Vector2(mound, 0), 2.74, LOW_, dirt)
	# How far to the fence.
	var fence := reach * 0.93
	for e: float in [-1.0, 1.0]:
		var d := Vector2.from_angle(e * PI * 0.25)
		_line_on(d * side_ * 0.045, d * fence * 0.90, 0.10, PAINTED)
		# The box where who bats stands.
		_frame(-0.9, 0.9, minf(e * 0.37, e * 1.57), maxf(e * 0.37, e * 1.57), 0.07, PAINTED)
	detail(true)
	for p: Vector2 in [Vector2.from_angle(-PI * 0.25) * side_, Vector2(side_ * sqrt(2.0), 0), Vector2.from_angle(PI * 0.25) * side_]:
		if _go_to(p.x, p.y, Vector2.from_angle(PI * 0.25)):
			soft(-0.19, 0.19, 0.02, 0.10, -0.19, 0.19, 0.03, PAINTED)
	if _go_to(0, 0, Vector2(1, 0)):
		box(-0.21, 0.21, 0.03, 0.06, -0.21, 0.21, PAINTED, ALL & ~BOTTOM)
	if _go_to(mound, 0, Vector2(1, 0)):
		if hard:
			turned(0.0, 0.0, [Vector2(1.5, 0.03), Vector2(0.7, 0.20), Vector2(0.0, 0.21)], 12, dirt)
		box(-0.30, 0.30, 0.05, 0.24 if hard else 0.06, -0.07, 0.07, PAINTED, ALL & ~BOTTOM)
	detail(false)
	# The backstop, and wings of it along the benches.
	var back := side_ * (0.42 if hard else 0.36)
	var tall := 5.4 if big else 4.2
	var far := side_ * 0.80
	var g := back * 1.30
	var hook := func(e: float) -> Array:
		return [Vector2(-back, e * back * 0.62), Vector2(-back * 0.35, e * g)]
	_fence([hook.call(-1.0)[1], hook.call(-1.0)[0], hook.call(1.0)[0], hook.call(1.0)[1]], tall)
	for e: float in [-1.0, 1.0]:
		var d := Vector2.from_angle(e * PI * 0.25)
		var n := Vector2.from_angle(e * PI * 0.75)
		var s0: Vector2 = hook.call(e)[1]
		# (With a gap to get in.)
		_fence([d * (s0.dot(d) + 1.4) + n * back * 0.95, d * (far + side_ * 0.35) + n * back * 0.95], 1.85 if big else 1.25)
		var bench := d * far + n * (back * 0.95 + (1.5 if big else 0.9))
		if big:
			_dugout(bench, -n, minf(side_ * 0.36, 9.0))
		else:
			_team_bench(bench.x, bench.y, -n, 4.6)
	if big or rng.randf() < 0.3:
		var rows := 5 if big else 3
		for e: float in ([-1.0, 1.0] if big else [1.0 if rng.randf() < 0.5 else -1.0]):
			_small_stands(Vector2(-back - 1.6, e * back * 0.95), Vector2(1, 0).rotated(-e * 0.35), 5.5, rows)
	# Round the outfield.
	if big or int(f[6]) == 1 or rng.randf() < 0.22:
		var pts := []
		for q in 13:
			var w := lerpf(-PI * 0.25, PI * 0.25, q / 12.0)
			pts.append(Vector2.from_angle(w) * fence * lerpf(0.90, 1.0, cos(w * 2.0)))
		_fence(pts, 1.85 if hard else 1.5)
		if big:
			_scoreboard(fence * 0.985 + 1.8, fence * 0.18, Vector2(-1, 0))
	if int(f[6]) == 1:
		for e: float in [-1.0, 1.0]:
			var d := Vector2.from_angle(e * PI * 0.25)
			var n := Vector2.from_angle(e * PI * 0.75)
			for x: float in [0.45, fence * 0.62]:
				var p := d * (side_ * 0.35 if x < 1.0 else x) + n * (back + 7.0)
				_floodlight(p.x, p.y, (Vector2(side_, 0) - p).normalized(), 18.0)


## From where to where the way out from home plate at an angle goes over the lawn inside the bases.
func _through(w: float, inset: float, lawn: float) -> Vector2:
	# In the frame of the bases: x to first base, y to third.
	var d := Vector2.from_angle(w + PI * 0.25)
	if d.x < 0.02 or d.y < 0.02:
		return Vector2(1, 0)
	return Vector2(maxf(inset / d.x, inset / d.y), minf((inset + lawn) / d.x, (inset + lawn) / d.y))


func _dugout(p: Vector2, way: Vector2, long: float) -> void:
	if not _is_free(p.x, p.y, long * 0.5 + 0.3, 1.2) or not _go_to(p.x, p.y, way):
		return
	var half := long * 0.5
	var low := -0.4
	var wall := Color(0.62, 0.60, 0.56, K.PEBBLED / 255.0)
	box(-half, half, low, 2.15, -1.25, -1.05, wall, ALL & ~BOTTOM)
	for x: float in [-half, half - 0.2]:
		box(x, x + 0.2, low, 2.15, -1.05, 0.9, wall, ALL & ~BOTTOM)
	box(-half - 0.2, half + 0.2, 2.15, 2.33, -1.45, 1.25, _team(K.STEEL), ALL)
	_word(String(_h_.t) if String(_h_.t) != "" and String(_h_.t).length() < 16 else Schools.short_name(_h_), 0.0, 2.17, 0.13, 1.26, _tone(Schools.against(_h_, _l.hue), K.PAINT), long - 0.6)
	box(-half + 0.3, half - 0.3, 0.42, 0.47, -0.98, -0.62, OAKEN, ALL)
	for q in 3:
		box((q - 1) * half * 0.8 - 0.04, (q - 1) * half * 0.8 + 0.04, low, 0.42, -0.95, -0.68, POLE_, SIDES)
	for q in 3:
		rod(Vector3((q - 1) * (half - 0.15), low, 0.95), Vector3((q - 1) * (half - 0.15), 2.15, 0.95), 0.04, POLE_, 6)
	bump(-half, half, 0.0, 2.33, -1.25, -1.05)
	for x: float in [-half, half - 0.2]:
		bump(x, x + 0.2, 0.0, 2.15, -1.05, 0.9)
	bump(-half - 0.2, half + 0.2, 2.15, 2.33, -1.45, 1.25)
	bump(-half + 0.3, half - 0.3, 0.0, 0.47, -0.98, -0.62)


## A few rows of planks on a frame, as they stand behind every backstop.
func _small_stands(p: Vector2, way: Vector2, long: float, rows: int) -> void:
	var deep := rows * 0.6
	var c := p - way * deep * 0.5
	if not _is_free(c.x, c.y, maxf(long, deep) * 0.5, maxf(long, deep) * 0.5) or not _go_to(p.x, p.y, way):
		return
	var half := long * 0.5
	for q in rows:
		var y := 0.42 + q * 0.26
		var z := -q * 0.6
		box(-half, half, y - 0.04, y, z - 0.42, z - 0.16, ALUMINUM, ALL)
		if q > 0:
			box(-half, half, y - 0.45, y - 0.41, z - 0.14, z + 0.14, ALUMINUM, ALL)
		bump(-half, half, y - 0.5, y, z - 0.42, z - 0.16)
	for x: float in [-half + 0.3, 0.0, half - 0.3]:
		bar([Vector3(x, -0.3, -0.1), Vector3(x, 0.40 + (rows - 1) * 0.26, -(rows - 1) * 0.6 - 0.3), Vector3(x, -0.3, -(rows - 1) * 0.6 - 0.3)], 0.035, POLE_, 5)
		rod(Vector3(x, 0.02, 0.1), Vector3(x, 0.02, -deep), 0.035, POLE_, 5)


# ------------------------------------------------------------------ soccer

func _soccer(f: Array) -> void:
	var long: float = f[4]
	var wide: float = f[5]
	for o: Array in _h_.f:
		if o[0] == "foot" and Vector2(o[1], o[2]).distance_to(Vector2(f[1], f[2])) < 30.0:
			return                       # (played on the football field)
	var s := long * 0.5
	var w := wide * 0.5
	var k := clampf(wide / 66.0, 0.3, 1.0)
	var lines: bool = _h_.k != "e" or rng.randf() < 0.45
	if lines:
		var white := Color(0.86, 0.87, 0.83, K.PAINT / 255.0)
		_frame(-s, s, -w, w, 0.14, white)
		_line_on(Vector2(0, -w), Vector2(0, w), 0.14, white)
		_arc_on(Vector2.ZERO, 9.15 * k, 0.0, TAU, 0.14, white)
		for e: float in [-1.0, 1.0]:
			for q: Array in [[16.5, 20.16], [5.5, 9.16]]:
				var a := e * (s - float(q[0]) * k)
				_line_on(Vector2(a, -float(q[1]) * k), Vector2(a, float(q[1]) * k), 0.14, white)
				for g: float in [-1.0, 1.0]:
					_line_on(Vector2(e * s, g * float(q[1]) * k), Vector2(a, g * float(q[1]) * k), 0.14, white)
	var wide_goal := 7.32 if k > 0.7 else 5.5 if k > 0.5 else 3.66
	for e: float in [-1.0, 1.0]:
		_goal(e * s, e, wide_goal, 2.44 if k > 0.7 else 2.0 if k > 0.5 else 1.6)
	if _h_.k in ["h", "c"]:
		_team_bench(-5.0, w + 2.5, Vector2(0, -1))
		_team_bench(5.0, w + 2.5, Vector2(0, -1))
	if int(f[6]) == 1:
		for a: float in [-s * 0.6, s * 0.6]:
			for e: float in [-1.0, 1.0]:
				_floodlight(a, e * (w + 6.0), Vector2(0, -e), 18.0)


func _goal(a: float, e: float, wide: float, high: float) -> void:
	if not _is_free(a + e * 0.8, 0.0, 0.8, wide * 0.5) or not _go_to(a, 0.0, Vector2(-e, 0)):
		return
	var half := wide * 0.5
	var deep := high * 0.75
	bar([Vector3(-half, -0.2, 0), Vector3(-half, high, 0), Vector3(half, high, 0), Vector3(half, -0.2, 0)], 0.055, PAINTED, 6)
	bar([Vector3(-half, high, 0), Vector3(-half, high * 0.96, -0.7), Vector3(-half, 0.04, -deep), Vector3(half, 0.04, -deep), Vector3(half, high * 0.96, -0.7), Vector3(half, high, 0)], 0.03, POLE_, 5)
	for x: float in [-half, half]:
		rod(Vector3(x, 0.04, -deep), Vector3(x, 0.04, 0), 0.03, POLE_, 5)
		bump(x - 0.06, x + 0.06, 0, high, -0.06, 0.06)
	detail(true)
	# The net, as strings.
	var white := Color(0.90, 0.90, 0.88, K.PLASTIC / 255.0)
	var n := ceili(wide / 0.6)
	for q in n + 1:
		var x := lerpf(-half, half, float(q) / n)
		bar([Vector3(x, high, 0), Vector3(x, high * 0.95, -0.7), Vector3(x, 0.05, -deep)], 0.008, white, 3)
	for q in 5:
		var y := lerpf(0.3, high * 0.95, q / 4.0)
		var z := -lerpf(deep, 0.7, (y - 0.05) / (high * 0.95 - 0.05))
		bar([Vector3(-half, y, 0), Vector3(-half, y, z), Vector3(half, y, z), Vector3(half, y, 0)], 0.008, white, 3)
	detail(false)
	var c := [Vector3(-half, high, -0.05), Vector3(half, high, -0.05), Vector3(half, 0.0, -deep), Vector3(-half, 0.0, -deep)]
	for q: int in [0, 1, 2, 0, 2, 3]:
		solid.append(at * (c[q] as Vector3))


# ------------------------------------------------------------------ courts

func _tennis(f: Array) -> void:
	# One court each, or a place with several.
	var long: float = f[4]
	var wide: float = f[5]
	var spots := []
	if long < 34.0 and wide < 17.0:
		spots = [[Vector2.ZERO, Vector2(1, 0)]]
	else:
		var a := [maxi(1, int((long + 2.0) / 16.0)), maxi(1, int((wide + 2.0) / 34.0))]      # side by side along a
		var b := [maxi(1, int((long + 2.0) / 34.0)), maxi(1, int((wide + 2.0) / 16.0))]
		var turned_: bool = a[0] * a[1] >= b[0] * b[1] and wide > 24.0
		var n: Array = a if turned_ else b
		for q in n[0]:
			for k in n[1]:
				spots.append([Vector2((q + 0.5) / n[0] * long - long * 0.5, (k + 0.5) / n[1] * wide - wide * 0.5), Vector2(0, 1) if turned_ else Vector2(1, 0)])
	var n := absi(hash(_h_.key))
	var outer: Color = [Color(0.22, 0.40, 0.28), Color(0.24, 0.42, 0.30), Color(0.50, 0.22, 0.18), Color(0.30, 0.46, 0.34)][n % 4]
	var inner: Color = [Color(0.20, 0.34, 0.56), Color(0.28, 0.46, 0.34), Color(0.24, 0.42, 0.28), Color(0.20, 0.32, 0.54)][n % 4]
	outer.a = K.PAINT / 255.0
	inner.a = K.PAINT / 255.0
	for spot: Array in spots:
		var c: Vector2 = spot[0]
		var u: Vector2 = spot[1]
		var v := Vector2(-u.y, u.x)
		var at_ := func(x: float, y: float) -> Vector2: return c + u * x + v * y
		var slab := func(x: float, y: float, up: float, col: Color) -> void:
			var p0: Vector2 = at_.call(-x, -y)
			var p1: Vector2 = at_.call(x, y)
			_area(minf(p0.x, p1.x), maxf(p0.x, p1.x), minf(p0.y, p1.y), maxf(p0.y, p1.y), up, col)
		slab.call(17.0, 7.6, LOW_ - 0.008, outer)
		slab.call(11.88, 5.48, LOW_ + 0.006, inner)
		for g: float in [-1.0, 1.0]:
			_line_on(at_.call(-11.88, g * 5.48), at_.call(11.88, g * 5.48), 0.08, PAINTED)
			_line_on(at_.call(-11.88, g * 4.11), at_.call(11.88, g * 4.11), 0.07, PAINTED)
			_line_on(at_.call(g * 11.88, -5.48), at_.call(g * 11.88, 5.48), 0.10, PAINTED)
			_line_on(at_.call(g * 6.4, -4.11), at_.call(g * 6.4, 4.11), 0.07, PAINTED)
		_line_on(at_.call(-6.4, 0.0), at_.call(6.4, 0.0), 0.07, PAINTED)
		if _go_to(c.x, c.y, u):
			_net(6.4, 1.07, 0.0)
	_court_fence(f, spots)


## A net across, `half` to each side.
func _net(half: float, high: float, low: float) -> void:
	for x: float in [-half, half]:
		rod(Vector3(x, -0.3, 0), Vector3(x, high + 0.04, 0), 0.05, POLE_, 6)
		bump(x - 0.06, x + 0.06, 0, high, -0.06, 0.06)
	box(-half, half, high - 0.07, high, -0.012, 0.012, PAINTED, ALL)
	detail(true)
	var c := Color(0.16, 0.17, 0.18, K.PLASTIC / 255.0)
	for q in ceili(half * 2.0 / 0.32):
		var x := -half + q * 0.32
		rod(Vector3(x, low + 0.04, 0), Vector3(x, high - 0.05, 0), 0.006, c, 3)
	for q in 5:
		var y := lerpf(low + 0.05, high - 0.1, q / 4.0)
		rod(Vector3(-half, y, 0), Vector3(half, y, 0), 0.006, c, 3)
	detail(false)
	var p := [Vector3(-half, low, 0), Vector3(half, low, 0), Vector3(half, high, 0), Vector3(-half, high, 0)]
	for q: int in [0, 1, 2, 0, 2, 3]:
		solid.append(at * (p[q] as Vector3))


## The courts that lie side by side have one fence round them: the first of them draws it.
func _court_fence(f: Array, spots: Array) -> void:
	var group := [f]
	var todo := [f]
	while not todo.is_empty():
		var o: Array = todo.pop_back()
		for m: Array in _h_.f:
			if m[0] == "ten" and not group.any(func(g): return is_same(g, m)) and Vector2(m[1], m[2]).distance_to(Vector2(o[1], o[2])) < (44.0 if absf(m[4]) < 34.0 else 60.0):
				group.append(m)
				todo.append(m)
	for m: Array in group:
		if m[1] < f[1] or m[1] == f[1] and m[2] < f[2]:
			return
	var lo := Vector2(INF, INF)
	var hi := -lo
	for m: Array in group:
		var c := Hospital._local(land, _h_, Vector2(m[1], m[2])) - _mid_
		var d := Hospital._way(m[3])
		var one: bool = m[4] < 34.0 and m[5] < 17.0
		var l: float = 17.0 if one else float(m[4]) * 0.5
		var w: float = 7.6 if one else float(m[5]) * 0.5
		for e: Vector2 in [Vector2(l, w), Vector2(-l, w), Vector2(l, -w), Vector2(-l, -w)]:
			var p := c + d * e.x + Vector2(-d.y, d.x) * e.y
			var q := Vector2(p.dot(_da), p.dot(_db))
			lo = lo.min(q)
			hi = hi.max(q)
	lo -= Vector2(0.3, 0.3)
	hi += Vector2(0.3, 0.3)
	# Two ways in, in the long sides.
	var m := (lo + hi) * 0.5
	if hi.x - lo.x > hi.y - lo.y:
		_fence([Vector2(m.x - 0.7, lo.y), lo, Vector2(lo.x, hi.y), Vector2(m.x - 0.7, hi.y)], 3.05)
		_fence([Vector2(m.x + 0.7, hi.y), hi, Vector2(hi.x, lo.y), Vector2(m.x + 0.7, lo.y)], 3.05)
	else:
		_fence([Vector2(lo.x, m.y - 0.7), lo, Vector2(hi.x, lo.y), Vector2(hi.x, m.y - 0.7)], 3.05)
		_fence([Vector2(hi.x, m.y + 0.7), hi, Vector2(lo.x, hi.y), Vector2(lo.x, m.y + 0.7)], 3.05)


func _hoops(f: Array) -> void:
	var long: float = f[4]
	var wide: float = f[5]
	var courts := maxi(1, int(wide / 17.0))
	var line := PAINTED if rng.randf() < 0.7 else YELLOWED
	_area(-long * 0.5, long * 0.5, -wide * 0.5, wide * 0.5, LOW_ + 0.008, ASPHALT)
	for q in courts:
		var m := (q + 0.5) / courts * wide - wide * 0.5
		var l := minf(long - 1.0, 28.6) * 0.5
		var w := minf(wide / courts - 1.0, 15.2) * 0.5
		if l < 2.6 or w < 2.4:
			continue
		_frame(-l, l, m - w, m + w, 0.06, line)
		var both := long > 15.0
		if both:
			_line_on(Vector2(0, m - w), Vector2(0, m + w), 0.06, line)
			_arc_on(Vector2(0, m), minf(1.8, w * 0.5), 0.0, TAU, 0.06, line)
		for e: float in ([-1.0, 1.0] if both else [1.0]):
			var key := minf(5.8, l * 0.7)
			for g: float in [-1.0, 1.0]:
				_line_on(Vector2(e * l, m + g * 1.8), Vector2(e * (l - key), m + g * 1.8), 0.06, line)
			_line_on(Vector2(e * (l - key), m - 1.8), Vector2(e * (l - key), m + 1.8), 0.06, line)
			_arc_on(Vector2(e * (l - key), m), 1.8, 0.0, TAU, 0.06, line)
			_hoop_post(e * (l + 0.35), m, Vector2(-e, 0), 2.44 if _h_.k == "e" else 3.05)


func _hoop_post(a: float, b: float, way: Vector2, rim: float) -> void:
	if InteriorBuilder._inside_other(occ, _on(a, b), -1) or not _go_to(a, b, way):
		return
	var here_ := at
	bar([Vector3(0, -0.3, 0), Vector3(0, rim - 0.25, 0), Vector3(0, rim + 0.25, 0.75)], 0.06, POLE_, 7)
	bump(-0.07, 0.07, 0, rim, -0.07, 0.07)
	var size := Vector3(1.4, 0.95, 0.68)
	make(FurnitureCatalog.design("sc_hoop"), size, _l, here_ * Transform3D(Basis.IDENTITY, Vector3(-0.7, rim - 0.30, 0.74)), rng.randi())
	at = here_


func _volleyball(f: Array) -> void:
	_area(-float(f[4]) * 0.5, float(f[4]) * 0.5, -float(f[5]) * 0.5, float(f[5]) * 0.5, LOW_, Color(0.80, 0.70, 0.50, K.CORK / 255.0))
	if _go_to(0.0, 0.0, Vector2(1, 0)):
		_net(minf(4.9, float(f[5]) * 0.45), 2.3, 1.35)


func _four_square(f: Array) -> void:
	var h := minf(float(f[4]), float(f[5])) * 0.5
	var c := YELLOWED if rng.randf() < 0.5 else PAINTED
	_area(-h - 0.4, h + 0.4, -h - 0.4, h + 0.4, LOW_ + 0.008, ASPHALT)
	_frame(-h, h, -h, h, 0.07, c)
	_line_on(Vector2(-h, 0), Vector2(h, 0), 0.07, c)
	_line_on(Vector2(0, -h), Vector2(0, h), 0.07, c)
	for q in 4:
		_word_on(str(q + 1), Vector2(-0.5 if q in [0, 3] else 0.5, -0.5 if q < 2 else 0.5) * h, h * 0.35, Vector2(0, -1), c)


## The pit with eight walls where they play gaga ball.
func _gaga(f: Array) -> void:
	var r := clampf(maxf(f[4], f[5]) * 0.5, 2.6, 4.4)
	_spot_on(Vector2.ZERO, r * 0.98, LOW_, CHIPS)
	for q in 8:
		var w := TAU * (q + 0.5) / 8.0
		var d := Vector2.from_angle(w)
		if not _go_to(d.x * r, d.y * r, -d):
			continue
		var half := r * tan(PI / 8.0)
		for y in 3:
			box(-half, half, 0.02 + y * 0.25, 0.25 + y * 0.25, -0.045, 0.0, TIMBER if y % 2 else TIMBER.lightened(0.08), ALL)
		box(half - 0.05, half + 0.05, -0.2, 0.82, -0.10, 0.02, TIMBER.darkened(0.2), SIDES | TOP)
		bump(-half, half, 0.0, 0.77, -0.05, 0.0)


# ------------------------------------------------------------------ the playground

func _playground(f: Array) -> void:
	var a: float = float(f[4]) * 0.5
	var b: float = float(f[5]) * 0.5
	var soft_: bool = rng.randf() < 0.18
	var bed := CHIPS if not soft_ else _tone((_l.hue as Color).lerp(Color(0.36, 0.38, 0.40), 0.5), K.CORK)
	# (Longer than 40 m: a whole yard with grass, the things stand in the middle of it.)
	a = minf(a, 17.0)
	b = minf(b, 12.0)
	var cut := minf(a, b) * 0.35
	_area(-a + cut, a - cut, -b, b, LOW_ - 0.004, bed)
	for e: float in [-1.0, 1.0]:
		_lay(PackedVector2Array([Vector2(e * (a - cut), -b), Vector2(e * a, -b + cut), Vector2(e * a, b - cut), Vector2(e * (a - cut), b)]), LOW_ - 0.004, bed)
	# Courts can be in the middle of it.
	var courts := []
	for o: Array in _h_.f:
		if o[0] in ["bas", "four", "gaga", "ten", "vol"]:
			courts.append([Hospital._local(land, _h_, Vector2(o[1], o[2])), Hospital._way(o[3]), float(o[4]) * 0.5, float(o[5]) * 0.5])
	var on_court := func(p: Vector2, r: float) -> bool:
		return courts.any(func(o): return absf((p - o[0]).dot(o[1])) < o[2] + r and absf((p - o[0]).cross(o[1])) < o[3] + r)
	var edge := [Vector2(-a + cut, -b), Vector2(a - cut, -b), Vector2(a, -b + cut), Vector2(a, b - cut), Vector2(a - cut, b), Vector2(-a + cut, b), Vector2(-a, b - cut), Vector2(-a, -b + cut)]
	for q in 8:
		var p: Vector2 = edge[q]
		var e: Vector2 = edge[(q + 1) % 8]
		var n := maxi(1, roundi(p.distance_to(e) / 2.4))
		for k in n:
			var m := p.lerp(e, (k + 0.5) / n)
			var d := (e - p).normalized()
			if _go_to(m.x, m.y, Vector2(-d.y, d.x)) and not on_road(_on(m.x, m.y), 0.2) and not on_court.call(_on(m.x, m.y), 0.3):
				var half := p.distance_to(e) / n * 0.5
				box(-half, half, -0.15, 0.16, -0.08, 0.08, TIMBER if not soft_ else _team(K.PLASTIC), ALL & ~BOTTOM)
	# The biggest first: [what, half as long, half as deep]
	var things := []
	if a * b > 60.0:
		things.append(["tower", 5.6, 3.2])
	elif a * b > 26.0:
		things.append(["house", 3.0, 2.2])
	things.append_array([["swings", 4.2, 2.4], ["dome", 2.3, 2.3], ["bars", 2.4, 1.1], ["round", 1.8, 1.8], ["slide", 2.9, 1.0], ["seesaw", 2.2, 0.8], ["rider", 0.9, 0.8], ["rider", 0.9, 0.8], ["bars", 2.4, 1.1], ["swings", 4.2, 2.4], ["beam", 1.8, 0.5], ["rider", 0.9, 0.8]])
	var stood := []
	for t: Array in things:
		if stood.size() >= clampi(int(a * b / 22.0), 2, 9):
			break
		for _try in 14:
			var turned_ := rng.randf() < 0.35
			var ha: float = t[2] if turned_ else t[1]
			var hb: float = t[1] if turned_ else t[2]
			if ha > a - 0.3 or hb > b - 0.3:
				continue
			var p := Vector2(rng.randf_range(-1, 1) * (a - 0.3 - ha), rng.randf_range(-1, 1) * (b - 0.3 - hb))
			if absf(p.x) + ha > a - cut and absf(p.y) + hb > b - cut * 0.4:
				continue
			var spot := Rect2(p - Vector2(ha, hb), Vector2(ha, hb) * 2.0)
			if stood.any(func(o): return (o as Rect2).grow(0.9).intersects(spot)) or on_court.call(_on(p.x, p.y), maxf(ha, hb)) or not _is_free(p.x, p.y, ha, hb):
				continue
			var way := (Vector2(1, 0) if turned_ else Vector2(0, 1)) * (1.0 if rng.randf() < 0.5 else -1.0)
			var lies := _lies(p.x, p.y, ha, hb)
			if lies.y - lies.x > 1.3 or not _go_to(p.x, p.y, way, lies.x * 0.4 + lies.y * 0.6):
				continue
			call("_play_" + String(t[0]))
			stood.append(spot)
			break
	for e: float in [-1.0, 1.0]:
		var p := Vector2(e * a * 0.4, b + 1.3)
		if _is_free(p.x, p.y, 0.9, 0.5) and _go_to(p.x, p.y, Vector2(0, -1)):
			_park_bench()


func _bright(n: int, skin := K.ENAMEL) -> Color:
	var c := BRIGHT + [_l.hue, _l.hue]
	return _tone(c[absi(hash([_h_.key, n])) % c.size()], skin)


func _park_bench() -> void:
	var c := _bright(9, K.MESH)
	soft(-0.9, 0.9, 0.42, 0.46, -0.22, 0.22, 0.02, c)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.46, -0.22)), func(): soft(-0.9, 0.9, 0.04, 0.44, -0.02, 0.02, 0.02, c))
	for x: float in [-0.7, 0.7]:
		bar([Vector3(x, -0.2, 0.16), Vector3(x, 0.43, 0.16), Vector3(x, 0.43, -0.18), Vector3(x, -0.2, -0.20)], 0.025, LEAD, 5)
	bump(-0.9, 0.9, 0.0, 0.46, -0.22, 0.22)


## A slide from (x, y, 0) down towards you.
func _chute(x: float, y: float, z: float, long: float, col: Color) -> void:
	var p := [Vector3(x, y, z), Vector3(x, y, z + 0.35), Vector3(x, 0.45, z + long - 0.75), Vector3(x, 0.38, z + long)]
	for q in 3:
		var a: Vector3 = p[q]
		var b: Vector3 = p[q + 1]
		var up := Vector3(0, b.z - a.z, a.y - b.y).normalized()
		var w := Vector3(0.24, 0, 0)
		_two(a - w, a + w, b + w, b - w, up, col)
		for s: float in [-1.0, 1.0]:
			var e := w * s
			var rim := Vector3(s * 0.05, 0.17, 0)
			_two(a + e, b + e, b + e + rim, a + e + rim, Vector3(-s, 0.2, 0).normalized(), col)
		for k: Vector3 in [a - w, a + w, b + w, a - w, b + w, b - w]:
			solid.append(at * k)
	rod(Vector3(x, -0.2, z + long - 0.3), Vector3(x, 0.38, z + long - 0.3), 0.04, POLE_, 6)


## A face seen from both sides.
func _two(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	for s: float in [1.0, -1.0]:
		quad(a, b, c, d, n * s, col, Vector2.ZERO, Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), b.distance_to(c)), Vector2(0, b.distance_to(c)))


## The big one: platforms of two heights with roofs, slides, a ladder, a climbing wall and a bridge between.
func _play_tower() -> void:
	var posts := _bright(1)
	var roof := _bright(2, K.PLASTIC)
	var chute := _bright(3, K.PLASTIC)
	var panel := _bright(4, K.PLASTIC)
	var deck := Color(0.34, 0.35, 0.37, K.PERFORATED / 255.0)
	for t: Array in [[-3.0, 1.55, 0], [3.0, 1.10, 1]]:
		var x: float = t[0]
		var y: float = t[1]
		for e: Vector2 in [Vector2(-0.65, -0.65), Vector2(0.65, -0.65), Vector2(-0.65, 0.65), Vector2(0.65, 0.65)]:
			rod(Vector3(x + e.x, -0.4, e.y - 1.0), Vector3(x + e.x, y + 1.95, e.y - 1.0), 0.06, posts, 8)
		box(x - 0.68, x + 0.68, y - 0.07, y, -1.68, -0.32, deck, ALL)
		bump(x - 0.68, x + 0.68, y - 0.07, y, -1.68, -0.32)
		# A pointed roof, or a barrel.
		if int(t[2]) == 0:
			var top := Vector3(x, y + 2.85, -1.0)
			var c := [Vector3(x - 0.95, y + 1.95, -1.95), Vector3(x + 0.95, y + 1.95, -1.95), Vector3(x + 0.95, y + 1.95, -0.05), Vector3(x - 0.95, y + 1.95, -0.05)]
			for q in 4:
				var n: Vector3 = ((c[q] + c[(q + 1) % 4]) * 0.5 - Vector3(x, y + 1.95, -1.0) + Vector3(0, 0.95, 0)).normalized()
				_two(c[q], c[(q + 1) % 4], top, top, n, roof)
		else:
			for q in 6:
				var w0 := PI * q / 6.0
				var w1 := PI * (q + 1) / 6.0
				_two(Vector3(x + cos(w0) * 0.9, y + 1.9 + sin(w0) * 0.55, -1.9), Vector3(x + cos(w1) * 0.9, y + 1.9 + sin(w1) * 0.55, -1.9), Vector3(x + cos(w1) * 0.9, y + 1.9 + sin(w1) * 0.55, -0.1), Vector3(x + cos(w0) * 0.9, y + 1.9 + sin(w0) * 0.55, -0.1), Vector3(cos((w0 + w1) * 0.5), sin((w0 + w1) * 0.5), 0), roof)
		box(x - 0.62, x + 0.62, y + 0.08, y + 0.85, -1.67, -1.63, panel, ALL)
		bump(x - 0.65, x + 0.65, y, y + 0.9, -1.68, -1.62)
		_chute(x + (0.3 if x < 0.0 else -0.3), y, -0.35, 3.0 if y > 1.3 else 2.3, chute)
	detail(true)
	# On its panel: a sun and a face.
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(-3.0, 2.05, -1.675)), func():
		_disc(0, 0, 0.26, 0.004, _bright(5, K.PLASTIC))
		for e: float in [-0.09, 0.09]:
			_disc(e, 0.06, 0.03, 0.008, LEAD, 8))
	detail(false)
	# The bridge from one to the other, of planks on chains.
	var n := 14
	for q in n:
		var f := (q + 0.5) / n
		var y := lerpf(1.55, 1.10, f) - 0.22 * sin(PI * f)
		var x := lerpf(-2.32, 2.32, f)
		box(x - 0.14, x + 0.14, y - 0.05, y, -1.45, -0.55, TIMBER, ALL)
	for z: float in [-1.5, -0.5]:
		var rail := []
		for q in 9:
			var f := q / 8.0
			rail.append(Vector3(lerpf(-2.35, 2.35, f), lerpf(1.55, 1.10, f) + 0.78 - 0.16 * sin(PI * f), z))
		bar(rail, 0.022, posts, 5)
	for q in 6:
		var f0 := q / 6.0
		var f1 := (q + 1) / 6.0
		var h := func(f: float) -> float: return lerpf(1.55, 1.10, f) - 0.22 * sin(PI * f)
		var c := [Vector3(lerpf(-2.35, 2.35, f0), h.call(f0), -1.5), Vector3(lerpf(-2.35, 2.35, f1), h.call(f1), -1.5), Vector3(lerpf(-2.35, 2.35, f1), h.call(f1), -0.5), Vector3(lerpf(-2.35, 2.35, f0), h.call(f0), -0.5)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			solid.append(at * (c[k] as Vector3))
	# Steps up on the left, a wall to climb on the right.
	for q in 5:
		var y := 1.55 * (q + 1) / 6.0
		var x := -3.68 - 0.26 * (5 - q)
		box(x, x + 0.27, y - 0.05, y, -1.45, -0.55, deck, ALL)
		bump(x, x + 0.27, y - 0.26, y, -1.45, -0.55)
	for z: float in [-1.48, -0.52]:
		bar([Vector3(-5.05, 0.0, z), Vector3(-5.05, 0.85, z), Vector3(-3.70, 2.35, z)], 0.028, posts, 6)
	inside(Transform3D(Basis(Vector3.BACK, 0.32), Vector3(3.70, 1.10, -1.0)), func():
		box(0.0, 0.06, -1.25, 0.05, -0.6, 0.6, panel, ALL)
		detail(true)
		for q in 9:
			var p := Vector3(0.08, -1.05 + 0.13 * q, -0.42 + 0.42 * (q * 2 % 3))
			soft(p.x - 0.03, p.x + 0.04, p.y - 0.05, p.y + 0.05, p.z - 0.07, p.z + 0.07, 0.03, _bright(q, K.PLASTIC))
		detail(false))
	bump(3.70, 4.1, 0.0, 1.0, -1.6, -0.4)


## For the small ones: a hut with a slide.
func _play_house() -> void:
	var c := _bright(1, K.PLASTIC)
	for e: Vector2 in [Vector2(-0.6, -1.6), Vector2(0.6, -1.6), Vector2(-0.6, -0.4), Vector2(0.6, -0.4)]:
		rod(Vector3(e.x, -0.3, e.y), Vector3(e.x, 2.25, e.y), 0.05, _bright(3), 7)
	box(-0.62, 0.62, 0.83, 0.90, -1.62, -0.38, Color(0.34, 0.35, 0.37, K.PERFORATED / 255.0), ALL)
	bump(-0.62, 0.62, 0.80, 0.90, -1.62, -0.38)
	for s: float in [-1.0, 1.0]:
		_two(Vector3(0, 2.85, -1.85), Vector3(s * 0.95, 2.2, -1.85), Vector3(s * 0.95, 2.2, -0.15), Vector3(0, 2.85, -0.15), Vector3(s * 0.55, 0.83, 0), _bright(2, K.PLASTIC))
		box(minf(s * 0.60, s * 0.64), maxf(s * 0.60, s * 0.64), 0.98, 1.60, -1.55, -0.45, c, ALL)
		bump(minf(s * 0.60, s * 0.64), maxf(s * 0.60, s * 0.64), 0.9, 1.6, -1.55, -0.45)
	_chute(0.0, 0.90, -0.40, 2.2, _bright(4, K.PLASTIC))
	for q in 3:
		box(-0.45, 0.45, 0.20 + q * 0.22, 0.25 + q * 0.22, -2.2 + q * 0.18, -2.0 + q * 0.18, TIMBER, ALL)
	bump(-0.45, 0.45, 0.0, 0.45, -2.1, -1.65)


func _play_swings() -> void:
	var c := _bright(6)
	var high := 2.5
	for x: float in [-3.8, 0.0, 3.8]:
		for z: float in [-1.1, 1.1]:
			rod(Vector3(x, -0.3, z), Vector3(x, high, 0), 0.05, c, 7)
			bump(x - 0.06, x + 0.06, 0, 1.0, z * 0.85 - 0.06, z * 0.85 + 0.06)
	rod(Vector3(-3.95, high, 0), Vector3(3.95, high, 0), 0.055, c, 8)
	for x: float in [-2.65, -1.2, 1.2, 2.65]:
		var broken := rng.randf() < 0.12
		var lean := rng.randf_range(-0.10, 0.10)
		var seat := Vector3(x, 0.52, lean * 2.0)
		detail(true)
		for s: float in [-0.23, 0.23]:
			if not broken or s < 0.0:
				rod(Vector3(x + s, high, 0), seat + Vector3(s, 0.0, 0), 0.008, POLE_, 3)
		detail(false)
		if broken:
			inside(Transform3D(Basis(Vector3.BACK, -1.1), seat - Vector3(0.23, 0, 0)), func(): soft(0.0, 0.46, -0.015, 0.015, -0.09, 0.09, 0.012, LEAD))
		else:
			soft(seat.x - 0.24, seat.x + 0.24, seat.y - 0.015, seat.y + 0.015, seat.z - 0.09, seat.z + 0.09, 0.012, LEAD)


func _play_dome() -> void:
	var c := _bright(7)
	var r := 1.9
	var rings := []
	for k in 4:
		var row := []
		var w := PI * 0.5 * k / 3.6
		var n := 10
		for q in n + 1:
			var a := TAU * (q + 0.5 * (k % 2)) / n
			row.append(Vector3(cos(a) * cos(w) * r, sin(w) * r * 0.95, sin(a) * cos(w) * r))
		rings.append(row)
		if k > 0:
			bar(row, 0.022, c, 5)
	for k in 3:
		for q in 10:
			rod(rings[k][q], rings[k + 1][q], 0.022, c, 5)
			rod(rings[k][(q + 1) % 10] if k % 2 == 0 else rings[k][q], rings[k + 1][q] if k % 2 == 0 else rings[k + 1][(q + 1) % 10], 0.022, c, 5)
	for q in 10:
		for k in 3:
			for p: Vector3 in [rings[k][q], rings[k][q + 1], rings[k + 1][q], rings[k][q + 1], rings[k + 1][q + 1], rings[k + 1][q]]:
				solid.append(at * p)


## Monkey bars.
func _play_bars() -> void:
	var c := _bright(8)
	for x: float in [-2.1, 2.1]:
		for z: float in [-0.45, 0.45]:
			rod(Vector3(x, -0.3, z), Vector3(x, 2.05, z), 0.045, c, 7)
			bump(x - 0.05, x + 0.05, 0, 2.0, z - 0.05, z + 0.05)
		for y: float in [0.45, 0.90, 1.35]:
			rod(Vector3(x, y, -0.45), Vector3(x, y, 0.45), 0.022, POLE_, 5)
	for z: float in [-0.45, 0.45]:
		var rail := []
		for q in 7:
			rail.append(Vector3(lerpf(-2.1, 2.1, q / 6.0), 2.05 + 0.22 * sin(PI * q / 6.0), z))
		bar(rail, 0.04, c, 6)
	for q in range(1, 10):
		var y := 2.05 + 0.22 * sin(PI * q / 10.0)
		rod(Vector3(lerpf(-2.1, 2.1, q / 10.0), y, -0.45), Vector3(lerpf(-2.1, 2.1, q / 10.0), y, 0.45), 0.018, POLE_, 5)


## The merry-go-round.
func _play_round() -> void:
	turned(0, 0, [Vector2(0.12, -0.2), Vector2(0.12, 0.22)], 8, LEAD)
	turned(0, 0, [Vector2(1.40, 0.24), Vector2(1.45, 0.27), Vector2(1.45, 0.31), Vector2(1.40, 0.33), Vector2(0.0, 0.33)], 18, _bright(2))
	for q in 6:
		inside(Transform3D(Basis(Vector3.UP, TAU * q / 6.0), Vector3.ZERO), func(): bar([Vector3(0.35, 0.33, 0), Vector3(0.42, 0.98, 0), Vector3(1.20, 0.98, 0), Vector3(1.32, 0.33, 0)], 0.022, _bright(q % 2 + 3), 6))
	bump(-1.15, 1.15, 0.0, 0.33, -1.15, 1.15)


## An old slide of steel, by itself.
func _play_slide() -> void:
	inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), func():
		_chute(0.0, 2.1, -0.9, 3.7, Color(0.76, 0.78, 0.80, K.STEEL / 255.0))
		var c := _bright(4)
		for x: float in [-0.28, 0.28]:
			bar([Vector3(x, -0.3, -2.6), Vector3(x, 2.1, -1.2), Vector3(x, 2.85, -1.0), Vector3(x, 2.65, -0.4), Vector3(x, 2.2, -0.3)], 0.024, c, 6)
			rod(Vector3(x, 2.1, -0.9), Vector3(x, -0.3, -0.7), 0.03, c, 6)
		for q in 7:
			var f := (q + 0.7) / 7.4
			box(-0.27, 0.27, 2.1 * f - 0.02, 2.1 * f + 0.01, lerpf(-2.55, -1.2, f) - 0.05, lerpf(-2.55, -1.2, f) + 0.06, POLE_, ALL)
		box(-0.28, 0.28, 2.06, 2.10, -1.25, -0.88, POLE_, ALL)
		bump(-0.28, 0.28, 0.0, 2.1, -1.5, -0.95))


func _play_seesaw() -> void:
	var lean := 0.24 if rng.randf() < 0.5 else -0.24
	for z: float in [-0.35, 0.35]:
		rod(Vector3(0, -0.2, z), Vector3(0, 0.62, z * 0.6), 0.04, LEAD, 6)
	rod(Vector3(0, 0.6, -0.25), Vector3(0, 0.6, 0.25), 0.04, LEAD, 6)
	inside(Transform3D(Basis(Vector3.BACK, lean), Vector3(0, 0.62, 0)), func():
		box(-2.1, 2.1, 0.0, 0.05, -0.13, 0.13, _bright(5), ALL)
		for s: float in [-1.0, 1.0]:
			soft(s * 1.85 - 0.2, s * 1.85 + 0.2, 0.05, 0.09, -0.15, 0.15, 0.02, LEAD)
			bar([Vector3(s * 1.45, 0.05, -0.12), Vector3(s * 1.45, 0.36, -0.12), Vector3(s * 1.45, 0.36, 0.12), Vector3(s * 1.45, 0.05, 0.12)], 0.016, POLE_, 5)
		bump(-2.1, 2.1, 0.0, 0.06, -0.13, 0.13))


## A horse, a duck or a fish on a spring.
func _play_rider() -> void:
	var c := _bright(rng.randi_range(10, 40), K.PLASTIC)
	turned(0, 0, [Vector2(0.18, -0.05), Vector2(0.18, 0.03), Vector2(0.10, 0.05), Vector2(0.12, 0.16), Vector2(0.09, 0.22), Vector2(0.12, 0.30), Vector2(0.09, 0.36), Vector2(0.11, 0.42)], 10, LEAD)
	soft(-0.36, 0.36, 0.42, 0.62, -0.11, 0.11, 0.08, c)
	var head: Array = [[Vector2(0.18, 0.55), Vector2(0.42, 0.98), Vector2(0.62, 0.90), Vector2(0.58, 0.78), Vector2(0.38, 0.52)], [Vector2(0.16, 0.55), Vector2(0.22, 0.90), Vector2(0.40, 0.98), Vector2(0.66, 0.80), Vector2(0.36, 0.55)]][rng.randi() % 2]
	for z: float in [-0.05, 0.05]:
		var pts := PackedVector2Array(head)
		if z > 0.0:
			_flat_shape(pts, z, c.lightened(0.12))
		else:
			inside(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), func(): _flat_shape(PackedVector2Array(head.map(func(p): return Vector2(-p.x, p.y))), -z, c.lightened(0.12)))
	for q in head.size():
		var p: Vector2 = head[q]
		var e: Vector2 = head[(q + 1) % head.size()]
		var n := (e - p).orthogonal().normalized()
		_two(Vector3(p.x, p.y, -0.05), Vector3(e.x, e.y, -0.05), Vector3(e.x, e.y, 0.05), Vector3(p.x, p.y, 0.05), Vector3(n.x, n.y, 0), c)
	detail(true)
	for z: float in [-0.054, 0.054]:
		soft(0.44, 0.49, 0.84, 0.89, z - 0.012, z + 0.012, 0.01, LEAD)
	rod(Vector3(0.24, 0.80, -0.20), Vector3(0.24, 0.80, 0.20), 0.018, LEAD, 6)
	detail(false)
	bump(-0.36, 0.36, 0.0, 0.62, -0.11, 0.11)


func _play_beam() -> void:
	box(-1.7, 1.7, 0.22, 0.34, -0.07, 0.07, TIMBER, ALL)
	for x: float in [-1.4, 1.4]:
		box(x - 0.06, x + 0.06, -0.2, 0.22, -0.12, 0.12, TIMBER.darkened(0.15), SIDES)
	bump(-1.7, 1.7, 0.0, 0.34, -0.07, 0.07)
