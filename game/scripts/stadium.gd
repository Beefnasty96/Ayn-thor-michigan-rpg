class_name Stadium
extends RefCounted
## Michigan's stadiums, arenas and ballparks, from college to the big leagues: the real ones under parody names.
## data/stadiums.json comes from tools/stadiums.py, measured from laser scans. Everything in it is in meters east and
## north of the place's "at" (EPSG:3078) and in meters above the sea; local() turns it into a tile's u and v. See there for
## what the entries are. The ground is taken out where a place is ("cut"), and StadiumStands, StadiumExterior and, for
## what is under a roof, StadiumBuilder put everything there. Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const KIND := "stadium"
const TILE := 1000.0
const APRON := 9.0                 ## level ground round a field, so that the ground's own grid can meet it
const SLOPE := 0.5
const LOW := 0.14                  ## the ground lies this much below the floor of an arena

## [wall, colour, its lowest part, colour, how high that is, roof, colour] by place; the others get one of LOOKS.
const OWN := {
	"bighouse": [S.BRICK, Color(0.47, 0.27, 0.22), S.ASHLAR, Color(0.66, 0.63, 0.58), 1.2],
	"spartan": [S.CONCRETE_PANEL, Color(0.72, 0.70, 0.66), S.BRICK, Color(0.50, 0.32, 0.26), 3.4],
	"comerica": [S.BRICK, Color(0.66, 0.36, 0.26), S.GRANITE, Color(0.50, 0.47, 0.44), 1.4],
	"fordfield": [S.BRICK, Color(0.58, 0.34, 0.26), S.GRANITE, Color(0.46, 0.45, 0.44), 1.6, S.TPO, Color(0.80, 0.81, 0.82)],
	"lca": [S.BRICK_ROMAN, Color(0.54, 0.34, 0.27), S.GRANITE, Color(0.32, 0.32, 0.33), 1.4, S.METAL_PANEL, Color(0.60, 0.12, 0.12)],
	"vanandel": [S.BRICK, Color(0.60, 0.40, 0.32), S.GRANITE, Color(0.44, 0.42, 0.42), 1.2, S.TPO, Color(0.74, 0.74, 0.72)],
	"breslin": [S.CONCRETE_PANEL, Color(0.76, 0.73, 0.67), S.BRICK, Color(0.48, 0.32, 0.26), 2.6, S.TPO, Color(0.66, 0.67, 0.66)],
	"crisler": [S.CONCRETE_PANEL, Color(0.64, 0.60, 0.54), S.BRICK, Color(0.44, 0.29, 0.24), 3.0, S.ROOF_SEAM, Color(0.34, 0.30, 0.27)],
	"yost": [S.BRICK_ENGLISH, Color(0.52, 0.31, 0.25), S.SANDSTONE, Color(0.72, 0.67, 0.58), 1.0, S.ROOF_SEAM, Color(0.36, 0.38, 0.38)],
	"superior": [S.CONCRETE_PANEL, Color(0.74, 0.72, 0.67), S.CMU_SPLIT, Color(0.60, 0.56, 0.50), 1.0, S.TPO, Color(0.88, 0.88, 0.86)],
	"keyworth": [S.CONCRETE_OLD, Color(0.70, 0.67, 0.61), S.CONCRETE_OLD, Color(0.58, 0.55, 0.50), 0.8],
	"hamtramck": [S.CONCRETE_OLD, Color(0.72, 0.69, 0.62), S.CONCRETE_OLD, Color(0.60, 0.56, 0.50), 0.8, S.ROOF_CORRUGATED, Color(0.34, 0.44, 0.36)],
	"jenison": [S.BRICK, Color(0.56, 0.35, 0.28), S.SANDSTONE, Color(0.74, 0.69, 0.60), 1.4, S.ROOF_SEAM, Color(0.38, 0.40, 0.40)],
	"readfh": [S.BRICK_IRONSPOT, Color(0.50, 0.36, 0.30), S.CONCRETE_PANEL, Color(0.66, 0.63, 0.58), 1.0, S.TPO, Color(0.82, 0.82, 0.80)],
	"calihan": [S.BRICK, Color(0.62, 0.46, 0.36), S.SANDSTONE, Color(0.74, 0.70, 0.62), 1.2, S.ROOF_SEAM, Color(0.42, 0.42, 0.42)],
	"lmcu": [S.CMU_SPLIT, Color(0.76, 0.68, 0.56), S.CMU_SPLIT, Color(0.56, 0.46, 0.38), 1.0],
	"jackson": [S.BRICK, Color(0.60, 0.36, 0.28), S.CMU_SPLIT, Color(0.66, 0.60, 0.52), 1.2],
	"dowdiamond": [S.BRICK, Color(0.62, 0.38, 0.29), S.CMU_SPLIT, Color(0.60, 0.55, 0.48), 1.0],
	"mis": [S.CONCRETE_PANEL, Color(0.74, 0.73, 0.70), S.CONCRETE_PANEL, Color(0.60, 0.58, 0.55), 0.8],
}
const LOOKS := [
	[S.BRICK, Color(0.58, 0.36, 0.28), S.CMU_SPLIT, Color(0.60, 0.55, 0.48), 1.0, S.TPO, Color(0.76, 0.76, 0.73)],
	[S.CONCRETE_PANEL, Color(0.72, 0.70, 0.65), S.BRICK, Color(0.50, 0.33, 0.27), 1.6, S.TPO, Color(0.70, 0.70, 0.68)],
	[S.BRICK_BLEND, Color(0.62, 0.42, 0.33), S.CONCRETE_PANEL, Color(0.66, 0.63, 0.58), 0.9, S.ROOF_SEAM, Color(0.42, 0.44, 0.45)],
	[S.CMU_SPLIT, Color(0.74, 0.67, 0.57), S.CMU_SPLIT, Color(0.54, 0.45, 0.37), 1.2, S.GRAVEL, Color(0.52, 0.50, 0.46)],
	[S.METAL_PANEL, Color(0.78, 0.78, 0.76), S.BRICK, Color(0.52, 0.34, 0.28), 2.4, S.ROOF_SEAM, Color(0.54, 0.56, 0.57)],
]

static var _all := []
static var _read := false
static var _lock := Mutex.new()


static func all() -> Array:
	_lock.lock()
	if not _read:
		for v: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/stadiums.json")).places:
			var at := Vector2(v.at[0], v.at[1])
			var box := Rect2(at, Vector2.ZERO)
			for ring: Array in v.cut + v.houses.map(func(h): return h.o) + (v.boards as Array if v.has("boards") else []).map(func(b): return [b]):
				for p: Array in ring:
					box = box.expand(at + Vector2(p[0], p[1]))
			for s: Dictionary in v.stands:
				for p: Array in s.p:
					box = box.expand(at + Vector2(p[2], p[3])).expand(at + Vector2(p[0], p[1]))
			for p: Array in v.get("track", {}).get("p", []):
				box = box.expand(at + Vector2(p[0], p[1]))
			v["box"] = box
			v["number"] = _all.size()
			_all.append(v)
		_read = true
	_lock.unlock()
	return _all


## The places that reach onto a tile, with `grow` meters round them.
static func near(k: Vector2i, grow := 0.0) -> Array:
	var tile := Rect2(k.x * TILE, k.y * TILE, TILE, TILE)
	return all().filter(func(v): return (v.box as Rect2).grow(grow).intersects(tile))


## The tile a place belongs to: it alone draws it.
static func tile_of(v: Dictionary) -> Vector2i:
	return Vector2i(floori(float(v.at[0]) / TILE), floori(float(v.at[1]) / TILE))


static func shift(v: Dictionary, k: Vector2i) -> Vector2:
	return Vector2(float(v.at[0]) - k.x * TILE, (k.y + 1) * TILE - float(v.at[1]))


## Points of a place on a tile.
static func local(v: Dictionary, k: Vector2i, a: Array) -> PackedVector2Array:
	var o := shift(v, k)
	var out := PackedVector2Array()
	for p: Array in a:
		out.append(Vector2(o.x + float(p[0]), o.y - float(p[1])))
	return out


## The outline of a stand of seats.
static func outline(s: Dictionary, o: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in s.p:
		out.append(Vector2(o.x + float(p[2]), o.y - float(p[3])))
	if not s.closed:
		for q in range(s.p.size() - 1, -1, -1):
			out.append(Vector2(o.x + float(s.p[q][0]), o.y - float(s.p[q][1])))
	return out


static func box_of(ring: PackedVector2Array) -> Rect2:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	return box


## Height of the lowest floor: the field's, or an arena's.
static func low(v: Dictionary) -> float:
	return v.fields[0].z if not v.fields.is_empty() else v.track.z


static func look(v: Dictionary) -> Array:
	return OWN.get(v.key, LOOKS[absi(hash(v.key)) % LOOKS.size()])


static func color(v: Dictionary, n: int) -> Color:
	return Color(v.colors[n])


# ------------------------------------------------------------------ the ground

## Level ground round the fields, the arenas and the stands with rooms under them; no trees there. Before the terrain's mesh is made.
static func level(t: Dictionary) -> void:
	if t.has("stadium_ground") or t.get("open_water", false):
		return
	t["stadium_ground"] = true
	var k := Vector2i(t.i, t.j)
	for v: Dictionary in near(k, 60.0):
		var o := shift(v, k)
		var flat := []               # [outline, height, how far it is level, how steep then, how far at most]
		if v.has("hall"):
			flat.append([local(v, k, v.hall.ring), float(v.hall.street) - LOW, APRON, 0.3, 40.0])
		else:
			var behind := []
			for s: Dictionary in v.stands:
				if s.base != "deck":
					behind.append(outline(s, o))
			for p: Dictionary in v.pads:
				flat.append([local(v, k, p.o), float(p.z), APRON, SLOPE, 60.0, behind])
			for s: Dictionary in v.stands:
				if s.base == "deck" or not s.get("gates", []).is_empty():
					flat.append([outline(s, o), float(s.ground), APRON, 0.3, 26.0, []])
		for f: Array in flat:
			_level(t, f[0], f[1], f[2], f[3], f[4], f[5] if f.size() > 5 else [])
		if v.has("track"):
			_bank(t, v, o)
		for c: Array in v.cut:
			_pave(t, local(v, k, c), 2.5)
		for s: Dictionary in v.stands:
			_pave(t, outline(s, o), 2.5)


static func _level(t: Dictionary, ring: PackedVector2Array, z: float, apron: float, slope: float, far_: float, behind := []) -> void:
	var side: float = t.s
	var w: int = int(t.n) + 1
	var h: PackedFloat32Array = t.h
	var box := box_of(ring).grow(apron + far_)
	for r in range(maxi(0, floori(box.position.y / side)), mini(w, ceili(box.end.y / side) + 1)):
		for c in range(maxi(0, floori(box.position.x / side)), mini(w, ceili(box.end.x / side) + 1)):
			var d := Mall.away(Vector2(c, r) * side, ring)
			if d < apron + far_:
				# (What lies behind the seats stays as high as it is.)
				if d > 0.5 and behind.any(func(o): return Mall.away(Vector2(c, r) * side, o) < d - 1.0):
					continue
				var off := maxf(d - apron, 0.0) * slope
				h[r * w + c] = clampf(h[r * w + c], z - off, z + off)
	t.h = h


static func _pave(t: Dictionary, ring: PackedVector2Array, margin: float) -> void:
	var n: int = t.m
	var cell := TILE / n
	var lc: PackedByteArray = t.lc
	var box := box_of(ring).grow(margin)
	for r in range(maxi(0, floori(box.position.y / cell)), mini(n, ceili(box.end.y / cell) + 1)):
		for c in range(maxi(0, floori(box.position.x / cell)), mini(n, ceili(box.end.x / cell) + 1)):
			if lc[r * n + c] & 127 != GroundPaint.WATER and Mall.away(Vector2(c + 0.5, r + 0.5) * cell, ring) < margin:
				lc[r * n + c] = GroundPaint.ASPHALT | GroundPaint.NO_VEG
	t.lc = lc


## The banks of the race track: the ground just under it.
static func _bank(t: Dictionary, v: Dictionary, o: Vector2) -> void:
	var side: float = t.s
	var w: int = int(t.n) + 1
	var h: PackedFloat32Array = t.h
	var p: Array = v.track.p
	for q in p.size():
		var a: Array = p[q]
		var b: Array = p[(q + 1) % p.size()]
		var a0 := Vector2(o.x + a[0], o.y - a[1])
		var a1 := Vector2(o.x + a[3], o.y - a[4])
		var b0 := Vector2(o.x + b[0], o.y - b[1])
		var b1 := Vector2(o.x + b[3], o.y - b[4])
		var box := Rect2(a0, Vector2.ZERO).expand(a1).expand(b0).expand(b1).grow(9.0)
		var m := (a0 + b0) * 0.5
		var across := (a1 + b1) * 0.5 - m
		var wide := across.length()
		across /= wide
		var e := Vector2(-across.y, across.x)
		var half := a0.distance_to(b0) * 0.5 + 0.5
		for r in range(maxi(0, floori(box.position.y / side)), mini(w, ceili(box.end.y / side) + 1)):
			for c in range(maxi(0, floori(box.position.x / side)), mini(w, ceili(box.end.x / side) + 1)):
				var d := Vector2(c, r) * side - m
				var x := d.dot(across)
				if absf(d.dot(e)) > half or x < -9.0 or x > wide + 9.0:
					continue
				h[r * w + c] = lerpf((float(a[2]) + float(b[2])) * 0.5, (float(a[5]) + float(b[5])) * 0.5, clampf(x / wide, 0.0, 1.0)) - 0.10
	t.h = h


## The places' outlines on a tile, everything inside of which has a floor of its own: [[outline, height of the lowest]].
static func cuts(t: Dictionary) -> Array:
	var k := Vector2i(t.i, t.j)
	var out := []
	for v: Dictionary in near(k, 1.0):
		for c: Array in v.cut:
			out.append([local(v, k, c), low(v)])
	return out


## Work out which cells of the terrain go: t.holes (cell -> [outlines and heights that reach into it] or, where nothing is
## left of it, a height), and what is left of them round the edges: t.rest = {"v", "n", "idx"}. The mesh and the collision
## leave out the cells and add the rest. The heights in t.h stay what they were.
static func cut(t: Dictionary, step: int) -> void:
	if t.get("open_water", false):
		return
	var all_ := cuts(t)
	if all_.is_empty():
		return
	var rings := all_.map(func(c): return c[0])
	var side: float = t.s
	var n: int = t.n
	var w := n + 1
	var h: PackedFloat32Array = t.h
	var holes := {}
	var parts := {}                 # cells of which something is left
	for one: Array in all_:
		var ring: PackedVector2Array = one[0]
		var box := box_of(ring)
		var lo := Vector2i(maxi(0, floori(box.position.x / side)), maxi(0, floori(box.position.y / side)))
		var up := Vector2i(mini(n - 1, floori(box.end.x / side)), mini(n - 1, floori(box.end.y / side)))
		var inside := {}
		for r in range(lo.y, up.y + 2):
			for c in range(lo.x, up.x + 2):
				inside[Vector2i(c, r)] = Geometry2D.is_point_in_polygon(Vector2(c, r) * side, ring)
		# Cells the outline runs through.
		var edge := {}
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			var steps := maxi(1, ceili(a.distance_to(b) / 0.5))
			for i in steps + 1:
				edge[Vector2i((a.lerp(b, float(i) / steps) / side).floor())] = true
		for r in range(lo.y, up.y + 1):
			for c in range(lo.x, up.x + 1):
				var g := Vector2i(c, r)
				if edge.has(g):
					parts[g] = true
					if not holes.has(g):
						holes[g] = []
					if holes[g] is Array:
						holes[g].append(one)
				elif inside[g]:
					holes[g] = float(one[1])
	if holes.is_empty():
		return
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	var at := func(c: int, r: int) -> Vector3: return Vector3(c * side, h[r * w + c], r * side)
	var slope := func(c: int, r: int) -> Vector3:
		var l := maxi(c - 1, 0)
		var e := mini(c + 1, n)
		var u := maxi(r - 1, 0)
		var d := mini(r + 1, n)
		return Vector3(-(h[r * w + e] - h[r * w + l]) / ((e - l) * side), 1.0, -(h[d * w + c] - h[u * w + c]) / ((d - u) * side)).normalized()
	var triangle := func(a: Vector2i, b: Vector2i, d: Vector2i, whole: bool) -> void:
		var p: Array[Vector3] = [at.call(a.x, a.y), at.call(b.x, b.y), at.call(d.x, d.y)]
		var s: Array[Vector3] = [slope.call(a.x, a.y), slope.call(b.x, b.y), slope.call(d.x, d.y)]
		var pieces: Array[PackedVector2Array] = [PackedVector2Array([Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[2].x, p[2].z)])]
		if not whole:
			for ring: PackedVector2Array in rings:
				var left: Array[PackedVector2Array] = []
				for piece in pieces:
					left.append_array(GroundDrape.without(piece, ring))
				pieces = left
		var o := pieces_origin(p[0], p[1], p[2])
		for piece in pieces:
			if piece.size() < 3 or absf(InteriorBuilder._signed_area(piece)) < 0.002:
				continue
			var first := v.size()
			for q in piece:
				var f := Vector2((q - o[0]).dot(o[1]), (q - o[0]).dot(o[2]))
				v.append(Vector3(q.x, p[0].y + (p[1].y - p[0].y) * f.x + (p[2].y - p[0].y) * f.y, q.y))
				nrm.append((s[0] * (1.0 - f.x - f.y) + s[1] * f.x + s[2] * f.y).normalized())
			var tri := PackedInt32Array([0, 1, 2]) if piece.size() == 3 else InteriorBuilder.triangles(piece)
			for q in range(0, tri.size(), 3):
				MapTileBuilder._add_tri(idx, v, first + tri[q], first + tri[q + 1], first + tri[q + 2], Vector3.UP)
	var cells := parts.keys()
	if step > 1:
		# From afar the ground has bigger cells: the ones that are cut come back in small ones.
		var big := {}
		for g: Vector2i in holes:
			big[g / step] = true
		cells = []
		for b: Vector2i in big:
			for r in step:
				for c in step:
					var g := b * step + Vector2i(c, r)
					if not holes.has(g) or parts.has(g):
						cells.append(g)
		t["big_holes"] = big
	for g: Vector2i in cells:
		var whole: bool = not parts.has(g)
		var b := g + Vector2i(1, 0)
		var d := g + Vector2i(0, 1)
		triangle.call(g, b, d, whole)
		triangle.call(b, g + Vector2i(1, 1), d, whole)
	t["holes"] = holes
	t["rest"] = {"v": v, "n": nrm, "idx": idx}


## How to get from a place to its share of the ways a-b and a-d of a triangle with a right angle: [corner, for a-b, for a-d].
static func pieces_origin(a: Vector3, b: Vector3, d: Vector3) -> Array:
	var o := Vector2(a.x, a.z)
	var e := Vector2(b.x, b.z) - o
	var f := Vector2(d.x, d.z) - o
	var det := e.cross(f)
	return [o, Vector2(f.y, -f.x) / det, Vector2(-e.y, e.x) / det]


## How high one stands at a point where the ground was taken out, or NAN.
static func floor_at(t: Dictionary, u: float, v: float) -> float:
	var e = t.holes.get(Vector2i(floori(u / float(t.s)), floori(v / float(t.s))))
	if e == null:
		return NAN
	if e is float:
		return e
	for one: Array in e:
		if Geometry2D.is_point_in_polygon(Vector2(u, v), one[0]):
			return one[1]
	return NAN


## The terrain's collision without the holes: takes the heights out of `data`, and gives back the faces of what goes with
## them but shouldn't.
static func open_shape(t: Dictionary, data: PackedFloat32Array) -> PackedVector3Array:
	var faces := PackedVector3Array()
	if not t.has("holes"):
		return faces
	var n: int = t.n
	var side: float = t.s
	var h: PackedFloat32Array = t.h
	for q: int in t.rest.idx:
		faces.append(t.rest.v[q])
	# A height that is no number takes away the six triangles around it (see Digs._cut).
	var done := {}
	for c: Vector2i in t.holes:
		data[c.y * (n + 1) + c.x + 1] = NAN
		for e: Array in [[c + Vector2i(0, -1), 1], [c + Vector2i(1, -1), 0], [c + Vector2i(1, -1), 1], [c + Vector2i(1, 0), 0]]:
			var o: Vector2i = e[0]
			if t.holes.has(o) or done.has(e) or o.x >= n or o.y < 0:
				continue
			done[e] = true
			var q := [o, o + Vector2i(1, 0), o + Vector2i(0, 1)] if int(e[1]) == 0 else [o + Vector2i(1, 0), o + Vector2i(1, 1), o + Vector2i(0, 1)]
			for p: Vector2i in q:
				faces.append(Vector3(p.x * side, h[p.y * (n + 1) + p.x], p.y * side))
	return faces


static func rest_shape(t: Dictionary) -> ConcavePolygonShape3D:
	var data := PackedFloat32Array()
	data.resize((t.h as PackedFloat32Array).size())
	var faces := open_shape(t, data)
	if faces.is_empty():
		return null
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


## Is a point of a tile where the ground was taken out for a place, or right beside it?
static func holds(t: Dictionary, p: Vector2, beside := false) -> bool:
	if not t.has("holes"):
		return false
	var g := Vector2i((p / float(t.s)).floor())
	if t.holes.has(g):
		return true
	if beside:
		for y in range(-2, 3):
			for x in range(-2, 3):
				if t.holes.has(g + Vector2i(x, y)):
					return true
	return false


## Outlines of everything that is built at the places on a tile, with `grow` meters round it.
static func grounds(t: Dictionary, grow := 0.7) -> Array:
	var k := Vector2i(t.i, t.j)
	var out := []
	for v: Dictionary in near(k):
		var o := shift(v, k)
		var rings := (v.stands as Array).map(func(s): return outline(s, o))
		rings.append_array((v.cut as Array).map(func(r): return local(v, k, r)))
		rings.append_array((v.fields as Array).map(func(f): return local(v, k, f.pad)))
		rings.append_array((v.boxes as Array).map(func(b): return local(v, k, b.p)))
		if v.has("hall"):
			rings.append(local(v, k, v.hall.ring))
		for ring: PackedVector2Array in rings:
			for r: PackedVector2Array in Geometry2D.offset_polygon(ring, grow):
				if not Geometry2D.is_polygon_clockwise(r):
					out.append(r)
	return out


## The ground is lower now in places: walls that end over it go down to it.
static func sink(t: Dictionary) -> void:
	var k := Vector2i(t.i, t.j)
	var places := near(k, 90.0)
	if places.is_empty() or t.get("open_water", false):
		return
	for b: Dictionary in t.vec.get("buildings", []):
		var ring := InteriorBuilder._ring(b)
		if ring.size() < 3 or b.has("stadium"):
			continue
		var box := box_of(ring)
		var there := Rect2(k.x * TILE + box.position.x, (k.y + 1) * TILE - box.end.y, box.size.x, box.size.y)
		if not places.any(func(v): return (v.box as Rect2).grow(90.0).intersects(there)):
			continue
		var low := INF
		for q in ring.size():
			var a := ring[q]
			var c := ring[(q + 1) % ring.size()]
			var many := maxi(1, ceili(a.distance_to(c) / 3.0))
			for n in many:
				var p := a.lerp(c, float(n) / many)
				low = minf(low, MapTileBuilder.height_at(t, p.x, p.y))
		b.b = minf(float(b.b), low - 0.4)


## Roads and paths end where a place begins.
static func clear_roads(t: Dictionary) -> void:
	if not t.vec.has("roads") or t.has("stadium_roads"):
		return
	t["stadium_roads"] = true
	var rings := []
	for r in cuts(t):
		rings.append([r[0], box_of(r[0])])
	var k := Vector2i(t.i, t.j)
	for v: Dictionary in near(k, 1.0):
		for s: Dictionary in v.stands:
			var ring := outline(s, shift(v, k))
			rings.append([ring, box_of(ring)])
	if rings.is_empty():
		return
	var out := []
	for rd: Dictionary in t.vec.roads:
		var p: Array = rd.p
		var hit := false
		for q in range(0, p.size() - 2, 3):
			for r: Array in rings:
				hit = hit or (r[1] as Rect2).grow(80.0).has_point(Vector2(p[q], p[q + 1]))
		if not hit or rd.has("br"):
			out.append(rd)
			continue
		var line: Array = MapTileBuilder._densify(p, 2.0)
		var piece := []
		var cut_ := false
		for q in line[0].size():
			var at: Vector2 = line[0][q]
			var gone := false
			for r: Array in rings:
				if (r[1] as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, r[0]):
					gone = true
					break
			if gone:
				cut_ = true
				if piece.size() >= 6:
					out.append(_with(rd, piece))
				piece = []
			else:
				piece.append_array([at.x, at.y, line[1][q]])
		if not cut_:
			out.append(rd)
		elif piece.size() >= 6:
			out.append(_with(rd, piece))
	t.vec["roads"] = out


static func _with(rd: Dictionary, p: Array) -> Dictionary:
	var out := rd.duplicate()
	# (Only the corners: they were filled in to find the place where it ends.)
	var q := 3
	while q < p.size() - 3:
		var a := Vector2(p[q] - p[q - 3], p[q + 1] - p[q - 2])
		var b := Vector2(p[q + 3] - p[q], p[q + 4] - p[q + 1])
		if absf(a.normalized().cross(b.normalized())) < 0.002 and absf(float(p[q + 2]) * 2.0 - float(p[q - 1]) - float(p[q + 5])) < 0.05:
			p = p.slice(0, q) + p.slice(q + 3)
		else:
			q += 3
	out["p"] = p
	return out


# ------------------------------------------------------------------ the buildings

## Take the map's own buildings away where the places are, and put theirs there: the arenas and what is built onto them,
## press towers. Before anybody gives the buildings numbers.
static func prepare(t: Dictionary) -> void:
	if t.has("stadiums") or t.get("open_water", false):
		return
	t["stadiums"] = true
	var k := Vector2i(t.i, t.j)
	var here := near(k, 150.0)
	if here.is_empty():
		return
	if not t.vec.has("buildings"):
		t.vec["buildings"] = []
	var drops := PackedVector2Array()
	for v: Dictionary in here:
		drops.append_array(local(v, k, v.drop))
	t.vec.buildings = (t.vec.buildings as Array).filter(func(b):
		var ring := InteriorBuilder._ring(b)
		if ring.size() < 3:
			return true
		var box := box_of(ring)
		for p in drops:
			if box.has_point(p) and Geometry2D.is_point_in_polygon(p, ring):
				return false
		return true)
	var tile := Rect2(0, 0, TILE, TILE)
	for v: Dictionary in here:
		for h: Dictionary in v.houses:
			var ring := local(v, k, h.o)
			if not tile.has_point(box_of(ring).get_center()):
				continue
			var cls := String(h.c)
			if cls in ["", "stadium", "grandstand", "stadium_house", "roof", "public", "civic", "sports_centre", "entertainment"]:
				cls = "office"
			t.vec.buildings.append({"o": _flat(ring), "i": [], "c": cls, "b": float(h.b), "t": float(h.t), "r": McFatface._flat_roof(ring), "venue": v, "tower": h.k == "press" or not v.has("hall") and float(h.t) - float(h.b) > 12.0})
		if v.has("hall") and tile_of(v) == k:
			var ring := local(v, k, v.hall.ring)
			t.vec.buildings.append({"o": _flat(ring), "i": [], "c": "arena", "b": float(v.hall.street) - 1.0, "t": float(v.hall.roof.eave), "r": [], "stadium": v})


static func _flat(ring: PackedVector2Array) -> Array:
	var o := []
	for p in ring:
		o.append_array([p.x, p.y])
	return o


static func rename(buildings: Array, listings: Dictionary) -> void:
	for bi in buildings.size():
		if buildings[bi].has("stadium"):
			listings.erase(bi)


## The windows of a press tower, a style of Facade's at street level and above for every wall: bands of glass toward the field,
## few to the street.
static func windows(b: Dictionary, k: Vector2i, floors: int) -> Array:
	var ring := InteriorBuilder._ring(b)
	var area := InteriorBuilder._signed_area(ring)
	var v: Dictionary = b.venue
	var o := shift(v, k)
	var f: Array = v.fields[0].c if not v.fields.is_empty() else [0.0, 0.0]
	var c := Vector2(o.x + float(f[0]), o.y - float(f[1]))
	var out := []
	for q in ring.size():
		var a := ring[q]
		var e := (ring[(q + 1) % ring.size()] - a).normalized()
		var away := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if away.dot((c - a).normalized()) > 0.55:
			out.append([Facade.CURTAIN if floors == 1 else Facade.NONE, Facade.CURTAIN])
		elif absi(hash([v.key, q])) % 5 < 2:
			out.append([Facade.FRONT, Facade.PUNCHED])
		else:
			out.append([Facade.NONE, Facade.NONE])
	return out


## {"wall", "base", "base_h", "roof"} for BuildingFinish.
static func finish(v: Dictionary) -> Dictionary:
	var l := look(v)
	return {"wall": S.tint(l[0], l[1]), "base": S.tint(l[2], l[3]), "base_h": l[4], "gable": S.tint(l[0], l[1]),
		"roof": S.tint(l[5], l[6]) if l.size() > 5 else S.tint(S.TPO, Color(0.72, 0.72, 0.70))}


## The entrances of an arena: two doors side by side each. As plan_building() wants them.
static func plan_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float) -> Dictionary:
	var v: Dictionary = b.stadium
	var out := []
	for d: Array in v.hall.doors:
		for side: float in [-1.0, 1.0]:
			var one := InteriorBuilder._door_at(ring, area, int(d[0]), float(d[1]) + side * (InteriorBuilder.DOOR_W * 0.5 + 0.22) - InteriorBuilder.DOOR_W * 0.5, float(v.hall.street), t)
			one["ground"] = float(v.hall.street) - LOW
			one["level"] = true
			one["use"] = "in"
			out.append(one)
	var plan: Dictionary = out[0]
	plan["extra"] = out.slice(1)
	plan["units"] = []
	return plan


## What else has something in it that is only made when somebody is near: the rooms under the stands and the press boxes. They
## come after all buildings, as buildings nobody else needs to know of. When everything else on the tile was planned.
static func add_insides(t: Dictionary, plans: Array) -> void:
	if t.get("open_water", false) or t.has("stadium_insides"):
		return
	t["stadium_insides"] = true
	var k := Vector2i(t.i, t.j)
	for v: Dictionary in near(k):
		if tile_of(v) != k or v.has("hall"):
			continue
		var o := shift(v, k)
		for n in v.stands.size():
			var s: Dictionary = v.stands[n]
			if s.get("gates", []).is_empty():
				continue
			var g: Array = s.p[int(s.gates[0][0])]
			var c := Vector2(o.x + float(g[2]), o.y - float(g[3]))
			var inward := (Vector2(o.x + float(g[0]), o.y - float(g[1])) - c).normalized()
			_inside(t, plans, {"o": _flat(outline(s, o)), "i": [], "c": "stadium", "b": float(s.floor) - 0.5, "t": float(s.floor) + 3.0, "r": [], "stadium": v, "stand": n}, c, inward, float(s.floor))
		for n in v.boxes.size():
			var ring := local(v, k, v.boxes[n].p)
			var c := (ring[2] + ring[3]) * 0.5
			var z: float = v.boxes[n].z
			_inside(t, plans, {"o": _flat(ring), "i": [], "c": "stadium", "b": z, "t": z + 3.2 * float(v.boxes[n].n), "r": [], "stadium": v, "box": n}, c, ((ring[0] + ring[1]) * 0.5 - c).normalized(), z)


static func _inside(t: Dictionary, plans: Array, b: Dictionary, c: Vector2, inward: Vector2, z: float) -> void:
	t.vec.buildings.append(b)
	var e := Vector2(-inward.y, inward.x)
	plans.append({"q": -1, "s": 0.0, "a": c, "e": e, "in": inward, "c": c, "floor": z, "ground": z, "open": 1.0, "inner": true, "extra": [], "units": [], "kind": KIND, "name": b.stadium.name,
		"bb": box_of(InteriorBuilder._ring(b)), "facade": {"id": 0, "kind": KIND, "floor": z, "floors": 1, "storey": 3.0, "rnd": 0, "top": 3.0, "walls": [], "finish": {}}})
