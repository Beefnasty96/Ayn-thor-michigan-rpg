class_name GasStations
extends RefCounted
## Every gas station has a canopy with pumps. Speedballs draw their own (SpeedballExterior); all others get theirs here,
## where the map has one (as a block that would stand in the way) or in front of the shop. And here is where all of them
## stand, for GasPumps and CarSpots. Safe on worker threads.

const TILE := 1000.0
const UNDER := 4.45                  ## free height below a canopy, meters
const THICK := 0.8
const TRIMS := [Color(0.62, 0.13, 0.11), Color(0.16, 0.28, 0.52), Color(0.16, 0.36, 0.24), Color(0.78, 0.40, 0.10), Color(0.80, 0.64, 0.16), Color(0.20, 0.42, 0.46)]
const WHITE := Color(0.78, 0.78, 0.75)
const CONCRETE := Color(0.60, 0.59, 0.56)
const DARK := Color(0.13, 0.13, 0.14)
const LAMP := Color(0.93, 0.93, 0.88)

var t: Dictionary
var occ: Dictionary
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var solid := PackedVector3Array()
var at := Transform3D.IDENTITY


static var _paint: ShaderMaterial


## Main thread.
static func material() -> ShaderMaterial:
	if _paint == null:
		_paint = MeshKit.paint(1.0, 0.0, 0.0)
	return _paint


## Which stations there are, and away with their canopies on the map. Before the buildings are given numbers.
static func clear(t_: Dictionary) -> void:
	if t_.has("gas") or t_.get("open_water", false):
		return
	var list := []
	t_["gas"] = list
	var chain := []
	for p: Dictionary in t_.vec.get("places", []):
		var k := String(p.k)
		if not (k.contains("gas_station") or k.contains("fueling")):
			continue
		if chain.is_empty():
			chain = AllMart.stores_near(Vector2i(t_.i, t_.j)).filter(func(s): return s[5] == Speedball.BRAND).map(func(s): return McFatface._local(t_, s[0], s[1]))
			chain.append(Vector2(-1e6, 0))
		var here := Vector2(p.p[0], p.p[1])
		if chain.any(func(o): return here.distance_to(o) < 75.0) or list.any(func(o): return here.distance_to(o.near) < 55.0):
			continue
		var s := {"near": here, "roofs": [], "seed": hash([t_.i, t_.j, roundi(here.x), roundi(here.y)])}
		list.append(s)
		var kept := []
		for b: Dictionary in t_.vec.get("buildings", []):
			if String(b.c) in ["roof", "canopy", "carport"] and absf(b.o[0] - here.x) < 60.0 and absf(b.o[1] - here.y) < 60.0:
				var ring := InteriorBuilder._ring(b)
				var area := absf(InteriorBuilder._signed_area(ring)) if ring.size() > 2 else 0.0
				var r := _around(ring) if area > 0.0 else {}
				if area > 36.0 and area < 900.0 and r.wide > 4.0 and here.distance_to(r.at) < 48.0:
					s.roofs.append(r)
					continue
			kept.append(b)
		if not s.roofs.is_empty():
			t_.vec.buildings = kept


## The rectangle around a ring, along its longest side.
static func _around(ring: PackedVector2Array) -> Dictionary:
	var e := Vector2.RIGHT
	var longest := 0.0
	for q in ring.size():
		var d := ring[(q + 1) % ring.size()] - ring[q]
		if d.length() > longest:
			longest = d.length()
			e = d.normalized()
	var o := e.orthogonal()
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		var q := Vector2(p.dot(e), p.dot(o))
		lo = lo.min(q)
		up = up.max(q)
	var mid := (lo + up) * 0.5
	var size := up - lo
	if size.y > size.x:
		return {"at": e * mid.x + o * mid.y, "along": o, "long": size.y, "wide": size.x}
	return {"at": e * mid.x + o * mid.y, "along": e, "long": size.x, "wide": size.y}


## Where the canopies stand, and what has to be paved for them: t["aprons"], for fences and yards too. After the plans of the
## buildings, before the streets.
static func settle(t_: Dictionary, occ_: Dictionary, plans: Array) -> void:
	var aprons := []
	t_["aprons"] = aprons
	if t_.get("open_water", false):
		return
	var g := GasStations.new()
	g.t = t_
	g.occ = occ_
	for f: Dictionary in Speedball.canopies_on(Vector2i(t_.i, t_.j)):
		aprons.append(_apron(f, 3.0))
	for s: Dictionary in t_.get("gas", []):
		if s.roofs.is_empty():
			var r := g._place(s.near, plans)
			if not r.is_empty():
				s.roofs.append(r)
		for r: Dictionary in s.roofs:
			aprons.append(_apron(r, 6.0))
			_pave(t_, aprons[-1])


static func _apron(r: Dictionary, more: float) -> PackedVector2Array:
	var e: Vector2 = r.along * (float(r.long) * 0.5 + more)
	var o: Vector2 = (r.along as Vector2).orthogonal() * (float(r.wide) * 0.5 + more)
	return PackedVector2Array([r.at - e - o, r.at + e - o, r.at + e + o, r.at - e + o])


static func _pave(t_: Dictionary, ring: PackedVector2Array) -> void:
	var m: int = t_.m
	var lc: PackedByteArray = t_.lc
	var layers: PackedByteArray = t_.layers
	var box := StreetEdges._box(ring)
	for y in range(maxi(0, int(box.position.y / TILE * m)), mini(m, int(box.end.y / TILE * m) + 1)):
		for x in range(maxi(0, int(box.position.x / TILE * m)), mini(m, int(box.end.x / TILE * m) + 1)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5) * TILE / m, ring):
				lc[y * m + x] |= GroundPaint.NO_VEG
				layers[y * m + x] = GroundLayers.ASPHALT
	t_.lc = lc
	t_.layers = layers


## {"mesh", "shape", "pumps": [{"at": tile-local, "yaw": along its island, "station": id}]}
static func plan(t_: Dictionary, occ_: Dictionary) -> Dictionary:
	var out := {"pumps": []}
	if t_.get("open_water", false):
		return out
	var key := "%d_%d" % [t_.i, t_.j]
	var g := GasStations.new()
	g.t = t_
	g.occ = occ_
	for f: Dictionary in Speedball.canopies_on(Vector2i(t_.i, t_.j)):
		for p: Array in islands(f, true):
			for q: float in p[2]:
				out.pumps.append({"at": p[0] + p[1] * q, "yaw": atan2(-p[1].x, -p[1].y), "station": "s%d_%d" % [roundi(f.store.x + t_.i * TILE), roundi(f.store.y - t_.j * TILE)]})
	for i in (t_.get("gas", []) as Array).size():
		var s: Dictionary = t_.gas[i]
		for r: Dictionary in s.roofs:
			if not Rect2(12, 12, TILE - 24, TILE - 24).has_point(r.at):
				continue
			g._canopy(r, int(s.seed))
			for p: Array in islands(r, false):
				g._island(p[0], p[1], p[2])
				for q: float in p[2]:
					out.pumps.append({"at": p[0] + p[1] * q, "yaw": atan2(-p[1].x, -p[1].y), "station": "%s:%d" % [key, i]})
	if not g.v.is_empty():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = g.v
		a[Mesh.ARRAY_NORMAL] = g.n
		a[Mesh.ARRAY_COLOR] = g.c
		out["mesh"] = ArrayMesh.new()
		(out.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out["shape"] = ConcavePolygonShape3D.new()
		out.shape.set_faces(g.solid)
	return out


## The islands below a canopy: [middle, along it, [where on it its pumps are]]. As SpeedballExterior._fuel() does it.
static func islands(r: Dictionary, chain: bool) -> Array:
	var out := []
	var along: Vector2 = r.along
	var over := Vector2(-along.y, along.x)
	var many := maxi(1, roundi(float(r.long) / 7.8))
	var step := float(r.long) / many
	var pumps := clampi(int((float(r.wide) - 1.5) / 5.6), 1, 4)
	for k in many:
		var mid: Vector2 = r.at + along * (-float(r.long) * 0.5 + (k + 0.5) * step)
		if chain:
			for j in pumps:
				var p := mid + over * (j - (pumps - 1) * 0.5) * (float(r.wide) - 1.0) / pumps
				if Rect2(2, 2, TILE - 4, TILE - 4).has_point(p):
					out.append([p, over, [-0.27]])
		elif pumps == 1:
			out.append([mid, over, [0.0]])
		else:
			out.append([mid, over, [-1.7, 1.7]])
	return out


## In front of the shop, if there is room.
func _place(near: Vector2, plans: Array) -> Dictionary:
	var best := {}
	var far := 32.0
	for bi in plans.size():
		if plans[bi].is_empty() or plans[bi].kind == "house":
			continue
		var d: float = (plans[bi].c as Vector2).distance_to(near)
		if d < far:
			far = d
			best = plans[bi]
	if best.is_empty():
		return {}
	var out: Vector2 = -(best.in as Vector2)
	var e := out.orthogonal()
	for size: Vector2 in [Vector2(15.0, 7.5), Vector2(8.0, 7.0)]:
		for off: float in [8.5, 10.5, 13.0, 16.0, 20.0]:
			for x: float in [0.0, 4.0, -4.0, 9.0, -9.0]:
				var mid: Vector2 = best.c + out * off + e * x
				if _free(mid, e, size):
					return {"at": mid, "along": e, "long": size.x, "wide": size.y}
	return {}


func _free(mid: Vector2, e: Vector2, size: Vector2) -> bool:
	var o := e.orthogonal()
	var lo := INF
	var up := -INF
	for y in range(-3, 4):
		for x in range(-5, 6):
			var p := mid + e * size.x * x * 0.1 + o * size.y * y / 6.0
			if p.x < 12.0 or p.y < 12.0 or p.x > TILE - 12.0 or p.y > TILE - 12.0 or InteriorBuilder._inside_other(occ, p, -1):
				return false
			var h := MapTileBuilder.height_at(t, p.x, p.y)
			lo = minf(lo, h)
			up = maxf(up, h)
	if up - lo > 0.9:
		return false
	for r: Dictionary in t.vec.get("roads", []):
		if String(r.c) in CarSpots.STREETS or String(r.c) == "rail":
			var pts: Array = r.p
			for q in range(0, pts.size() - 3, 3):
				var a := Vector2(pts[q], pts[q + 1])
				var b := Vector2(pts[q + 3], pts[q + 4])
				if Geometry2D.get_closest_point_to_segment(mid, a, b).distance_to(mid) < float(r.w) * 0.5 + size.x * 0.5 + 1.5:
					var near := Geometry2D.get_closest_points_between_segments(a, b, mid - e * size.x * 0.5, mid + e * size.x * 0.5)
					if near[0].distance_to(near[1]) < float(r.w) * 0.5 + size.y * 0.5 + 1.0:
						return false
	return true


# ------------------------------------------------------------------ what they look like

func _ground(p: Vector2) -> float:
	return MapTileBuilder.height_at(t, p.x, p.y)


## x along `e`, y up, z across.
func _face(p: Vector2, y: float, e: Vector2) -> void:
	at = Transform3D(Basis(Vector3(e.x, 0, e.y), Vector3.UP, Vector3(-e.y, 0, e.x)), Vector3(p.x, y, p.y))


func _box(lo: Vector3, up: Vector3, col: Color, hard := false, below := true) -> void:
	var p := []
	for k in 8:
		p.append(at * Vector3(up.x if k & 1 else lo.x, up.y if k & 2 else lo.y, up.z if k & 4 else lo.z))
	for f: Array in [[4, 6, 7, 5, Vector3.BACK], [1, 3, 2, 0, Vector3.FORWARD], [5, 7, 3, 1, Vector3.RIGHT], [0, 2, 6, 4, Vector3.LEFT], [6, 2, 3, 7, Vector3.UP], [0, 4, 5, 1, Vector3.DOWN]]:
		if f[4] == Vector3.DOWN and not below:
			continue
		var tris := PackedVector3Array([p[f[0]], p[f[1]], p[f[2]], p[f[0]], p[f[2]], p[f[3]]])
		v.append_array(tris)
		var nor: Vector3 = at.basis * (f[4] as Vector3)
		for _k in 6:
			n.append(nor)
			c.append(col)
		if hard:
			solid.append_array(tris)


func _canopy(r: Dictionary, seed_: int) -> void:
	var half := float(r.long) * 0.5
	var deep := float(r.wide) * 0.5
	var over := (r.along as Vector2).orthogonal()
	var high := -INF
	for i in 5:
		for j in 3:
			high = maxf(high, _ground(r.at + r.along * half * (i - 2) * 0.5 + over * deep * (j - 1)))
	_face(r.at, high + UNDER, r.along)
	var trim: Color = TRIMS[posmod(seed_, TRIMS.size())]
	_box(Vector3(-half, 0.0, -deep), Vector3(half, THICK, deep), WHITE, true)
	for z: float in [-deep - 0.02, deep - 0.02]:
		_box(Vector3(-half - 0.02, 0.18, z), Vector3(half + 0.02, 0.56, z + 0.04), trim)
	for x: float in [-half - 0.02, half - 0.02]:
		_box(Vector3(x, 0.18, -deep), Vector3(x + 0.04, 0.56, deep), trim)
	var many := maxi(1, roundi(half * 2.0 / 7.8))
	for k in many:
		var x := -half + (k + 0.5) * half * 2.0 / many
		for s: float in [-1.0, 1.0]:
			for z: float in [-deep * 0.45, deep * 0.45]:
				_box(Vector3(x + s * 1.9 - 0.3, -0.04, z - 0.3), Vector3(x + s * 1.9 + 0.3, 0.0, z + 0.3), LAMP)
	_trim = trim
	_top = high + UNDER


var _trim := WHITE
var _top := 0.0


func _island(p: Vector2, over: Vector2, pumps: Array) -> void:
	var y := _ground(p)
	_face(p, y, over)
	var half: float = 1.5 if pumps.size() == 1 else 3.1
	_box(Vector3(-half, -0.4, -0.55), Vector3(half, 0.14, 0.55), CONCRETE, true, false)
	if pumps.size() == 1:
		_box(Vector3(1.0, 0.1, -0.14), Vector3(1.28, _top - y + 0.02, 0.14), WHITE, true, false)
	else:
		_box(Vector3(-0.15, 0.1, -0.15), Vector3(0.15, _top - y + 0.02, 0.15), WHITE, true, false)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * (half - 0.16) - 0.06, 0.1, -0.06), Vector3(s * (half - 0.16) + 0.06, 0.95, 0.06), Color(0.80, 0.64, 0.16), true, false)
	for x: float in pumps:
		_box(Vector3(x - 0.46, 0.12, -0.27), Vector3(x + 0.46, 0.28, 0.27), DARK, false, false)
		_box(Vector3(x - 0.44, 0.28, -0.25), Vector3(x + 0.44, 1.62, 0.25), WHITE, true, false)
		_box(Vector3(x - 0.46, 1.62, -0.27), Vector3(x + 0.46, 2.0, 0.27), _trim)
		for s: float in [-1.0, 1.0]:
			var z := 0.25 * s
			var out := 0.015 * s
			_box(Vector3(x - 0.30, 1.16, minf(z, z + out)), Vector3(x + 0.30, 1.48, maxf(z, z + out)), DARK)              # the numbers
			_box(Vector3(x - 0.24, 1.34, minf(z, z + out * 1.6)), Vector3(x + 0.10, 1.43, maxf(z, z + out * 1.6)), Color(0.52, 0.58, 0.44))
			for q in 2:                                                                                                   # nozzles and hoses
				var h := x - 0.22 + q * 0.44
				_box(Vector3(h - 0.06, 0.74, minf(z, z + out * 6.0)), Vector3(h + 0.06, 1.02, maxf(z, z + out * 6.0)), DARK)
				_box(Vector3(h - 0.03, 0.86, minf(z + out * 5.0, z + out * 9.0)), Vector3(h + 0.03, 0.98, maxf(z + out * 5.0, z + out * 9.0)), [Color(0.16, 0.36, 0.24), DARK][q])
				_box(Vector3(h + 0.07, 0.34, minf(z, z + out * 4.0)), Vector3(h + 0.10, 0.92, maxf(z, z + out * 4.0)), DARK)
