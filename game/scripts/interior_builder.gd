class_name InteriorBuilder
extends RefCounted
## Doors and generated interiors, so every building can be entered.
##
## Each building gets one front door, on the wall that faces the nearest street (and is
## not far above the ground outside). The door is cut into the building's outside walls
## when the tile is built, for every building, so the doorway and its collision always
## exist. The inside (floors, rooms, inner doorways, stairs, window light) is generated
## only for buildings near the player, by WorldStreamer, from the footprint alone: the
## same building always gets the same layout.
##
## Coordinates are tile-local: u east, v south (Vector2), z up; in Godot Vector3(u, z, v).
## Everything here is safe to run on a worker thread.

const DOOR_W := 1.0
const DOOR_H := 2.15
const SLAB := 0.25          ## floor slab thickness
const RISE := 0.19          ## max stair step height
const RUN := 0.27           ## stair step depth
const STAIR_W := 1.1
const LANDING := 1.1
const MAX_FLOORS := 12      ## floors above this are sealed off
const STOREY := 3.2

## One big room, full height (no upper floors).
const SINGLE_FLOOR := ["industrial", "warehouse", "retail", "supermarket", "church", "garage", "garages",
	"shed", "barn", "hangar", "sports_hall", "greenhouse", "farm_auxiliary", "cowshed", "stable",
	"riding_hall", "transportation", "service", "hut", "cabin"]
const NO_DOOR := ["roof", "carport", "silo", "storage_tank", "parking", "bunker", "tank", "transformer_tower",
	"water_tower", "stadium", "grandstand", "bridge"]
const HOUSE_LIKE := ["", "house", "detached", "residential", "semidetached_house", "bungalow", "cabin", "farm",
	"terrace", "apartments", "dormitory", "hut"]

const PLASTER := [Color(0.90, 0.88, 0.83), Color(0.86, 0.85, 0.80), Color(0.88, 0.84, 0.76),
	Color(0.80, 0.84, 0.86), Color(0.84, 0.86, 0.80), Color(0.92, 0.91, 0.88)]
## Floors: alpha picks the pattern in interior.gdshader (0.1 wood, 0.2 tiles, 0 plain).
const WOOD := Color(0.52, 0.37, 0.24, 0.1)
const CARPET := Color(0.47, 0.44, 0.42, 0.0)
const TILES := Color(0.74, 0.73, 0.70, 0.2)
const CONCRETE := Color(0.56, 0.56, 0.54, 0.0)
const CEILING := Color(0.93, 0.93, 0.91, 0.0)
const STAIR := Color(0.55, 0.42, 0.30, 0.0)
const STEP_STONE := Color(0.62, 0.61, 0.58, 0.0)
const RAIL := Color(0.25, 0.24, 0.23, 0.0)
const NO_UV := Vector2(-1, -1)


# ------------------------------------------------------------------ doors

## Street lookup for door placement: 8 m cells that a road, path or sidewalk crosses.
static func road_grid(roads: Array) -> Dictionary:
	var grid := {}
	for r in roads:
		var c: String = r.c
		if c == "rail" or c.begins_with("water"):
			continue
		var p: Array = r.p
		var cnt := p.size() / 3
		for q in cnt - 1:
			var a := Vector2(p[q * 3], p[q * 3 + 1])
			var b := Vector2(p[q * 3 + 3], p[q * 3 + 4])
			var n := maxi(1, int(a.distance_to(b) / 4.0))
			for k in n + 1:
				var x := a.lerp(b, float(k) / n)
				grid[Vector2i(floori(x.x / 8.0), floori(x.y / 8.0))] = true
	return grid


static func _ring(b: Dictionary) -> PackedVector2Array:
	var ring := PackedVector2Array()
	var o: Array = b.o
	for q in o.size() / 2:
		var p := Vector2(o[q * 2], o[q * 2 + 1])
		if ring.is_empty() or ring[ring.size() - 1].distance_to(p) > 0.01:
			ring.append(p)
	if ring.size() > 2 and ring[0].distance_to(ring[ring.size() - 1]) < 0.01:
		ring.remove_at(ring.size() - 1)
	return ring


static func _signed_area(ring: PackedVector2Array) -> float:
	var a := 0.0
	for q in ring.size():
		var p := ring[q]
		var n := ring[(q + 1) % ring.size()]
		a += p.x * n.y - n.x * p.y
	return a * 0.5


## Ground floor level: just above the highest ground under the building.
static func floor_level(ring: PackedVector2Array, t: Dictionary) -> float:
	var hi := -INF
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		hi = maxf(hi, MapTileBuilder.height_at(t, p.x, p.y))
		lo = lo.min(p)
		up = up.max(p)
	for gy in 4:
		for gx in 4:
			var p := lo + (up - lo) * Vector2((gx + 0.5) / 4.0, (gy + 0.5) / 4.0)
			if Geometry2D.is_point_in_polygon(p, ring):
				hi = maxf(hi, MapTileBuilder.height_at(t, p.x, p.y))
	return hi + 0.12


## The front door of a building, or {} if it gets none.
## {"q": edge index, "s": meters from the edge start to the doorway, "a": doorway start,
##  "e": edge direction, "in": inward normal, "c": doorway centre, "floor": ground floor z,
##  "ground": ground z outside the door, "bb": footprint bounds}
static func plan_door(b: Dictionary, t: Dictionary, grid: Dictionary) -> Dictionary:
	if not (b.i as Array).is_empty() or String(b.c) in NO_DOOR:
		return {}
	var ring := _ring(b)
	if ring.size() < 3:
		return {}
	var area := _signed_area(ring)
	if absf(area) < 14.0:
		return {}
	var wall_top: float = b.e if b.has("g") else b.t
	var fl := floor_level(ring, t)
	if wall_top - fl < 2.45:
		return {}
	# Put the door between two of the windows the facade shader paints.
	var style: float = MapTileBuilder.facade(b)[0].a
	var spacing := 0.0
	if style > 0.2 and style < 0.5:
		spacing = 4.5
	elif style > 0.5 and style < 0.8:
		spacing = 3.4
	elif style > 0.8:
		spacing = 3.2
	var best := {}
	var best_score := INF
	var along := 0.0
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		var along0 := along
		along += seg
		if seg < DOOR_W + 0.9:
			continue
		var e := (p1 - p0) / seg
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		var mid := (p0 + p1) * 0.5
		var dist := 45.0
		for k in range(1, 23):
			var x := mid - inward * (k * 2.0)
			if grid.has(Vector2i(floori(x.x / 8.0), floori(x.y / 8.0))):
				dist = k * 2.0
				break
		var outside := mid - inward * 1.0
		var g := MapTileBuilder.height_at(t, outside.x, outside.y)
		var score := dist + maxf(fl - g - 0.4, 0.0) * 12.0 - minf(seg, 12.0) * 0.15
		if score < best_score:
			best_score = score
			var s := seg * 0.5 - DOOR_W * 0.5
			var nowin := false
			if spacing > 0.0:
				var lo_c := along0 + 0.45 + DOOR_W * 0.5
				var hi_c := along0 + seg - 0.45 - DOOR_W * 0.5
				var aligned := roundf((along0 + seg * 0.5) / spacing) * spacing
				if aligned < lo_c:
					aligned += spacing
				elif aligned > hi_c:
					aligned -= spacing
				if aligned >= lo_c and aligned <= hi_c:
					s = aligned - along0 - DOOR_W * 0.5
				else:
					nowin = true
			best = {"q": q, "s": s, "a": p0 + e * s, "e": e, "in": inward, "c": p0 + e * (s + DOOR_W * 0.5),
				"floor": fl, "ground": g, "nowin": nowin}
	if best.is_empty():
		return {}
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(p)
		up = up.max(p)
	best["bb"] = Rect2(lo, up - lo)
	best["open"] = 0.0
	return best


## Facade style without windows (the door's wall, when no gap between windows fits it).
## See building.gdshader.
static func no_windows(style: float) -> float:
	if style > 0.2 and style < 0.5:
		return 0.43
	if style > 0.5 and style < 0.8:
		return 0.76
	if style > 0.8:
		return 0.9
	return style


## Transform of a door leaf (a box DOOR_W x DOOR_H centred on its origin) that is
## `open` (0 closed .. 1 open), swinging inward around its hinge.
static func door_xform(d: Dictionary, open: float) -> Transform3D:
	var e: Vector2 = d.e
	var inward: Vector2 = d.in
	var hinge: Vector2 = d.a + inward * 0.05
	var ang := open * deg_to_rad(100.0)
	var x := (Vector3(e.x, 0, e.y) * cos(ang) + Vector3(inward.x, 0, inward.y) * sin(ang)).normalized()
	var z := x.cross(Vector3.UP)
	var basis := Basis(x, Vector3.UP, z)
	return Transform3D(basis, Vector3(hinge.x, d.floor, hinge.y) + x * (DOOR_W * 0.5) + Vector3.UP * (DOOR_H * 0.5))


## All door leaves of a tile in one MultiMesh. Sets "mm" (instance index) on each door.
static func door_multimesh(doors: Array, leaf: Mesh) -> MultiMesh:
	var count := 0
	for d in doors:
		if not d.is_empty():
			count += 1
	if count == 0 or leaf == null:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = leaf
	mm.instance_count = count
	var n := 0
	for d in doors:
		if d.is_empty():
			continue
		d["mm"] = n
		mm.set_instance_transform(n, door_xform(d, 0.0))
		var h := absi(hash(d.c))
		var cols := [Color(0.40, 0.25, 0.16), Color(0.85, 0.84, 0.80), Color(0.20, 0.28, 0.40),
			Color(0.50, 0.14, 0.12), Color(0.30, 0.32, 0.30), Color(0.55, 0.40, 0.25)]
		mm.set_instance_color(n, cols[h % cols.size()])
		n += 1
	return mm


# ------------------------------------------------------------------ interiors

## Collects interior geometry and its collision faces.
class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var col := PackedVector3Array()

	## A planar convex quad p0-p1-p2-p3 (in order) facing `nrm`.
	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, color: Color,
			collide: bool, uvs := PackedVector2Array()) -> void:
		var i0 := v.size()
		v.append_array([p0, p1, p2, p3])
		n.append_array([nrm, nrm, nrm, nrm])
		c.append_array([color, color, color, color])
		if uvs.is_empty():
			uv.append_array([NO_UV, NO_UV, NO_UV, NO_UV])
		else:
			uv.append_array(uvs)
		MapTileBuilder._add_tri(idx, v, i0, i0 + 1, i0 + 2, nrm)
		MapTileBuilder._add_tri(idx, v, i0, i0 + 2, i0 + 3, nrm)
		if collide:
			col.append_array([p0, p1, p2, p0, p2, p3])

	## Horizontal polygon (u, v points) at height z, facing up or down.
	func flat(poly: PackedVector2Array, z: float, up: bool, color: Color, collide: bool) -> void:
		var tri := Geometry2D.triangulate_polygon(poly)
		var nrm := Vector3.UP if up else Vector3.DOWN
		for q in range(0, tri.size(), 3):
			var i0 := v.size()
			for k in 3:
				var p := poly[tri[q + k]]
				v.append(Vector3(p.x, z, p.y))
				n.append(nrm)
				c.append(color)
				uv.append(NO_UV)
			MapTileBuilder._add_tri(idx, v, i0, i0 + 1, i0 + 2, nrm)
			if collide:
				col.append_array([v[i0], v[i0 + 1], v[i0 + 2]])

	## Vertical wall between a and b (u, v) from z0 to z1, both faces, `thick` meters thick.
	func wall(a: Vector2, b: Vector2, z0: float, z1: float, thick: float, color: Color, collide: bool) -> void:
		if a.distance_to(b) < 0.02 or z1 - z0 < 0.02:
			return
		var d := (b - a).normalized()
		var s := Vector2(-d.y, d.x) * (thick * 0.5)
		var s3 := Vector3(s.x, 0, s.y).normalized()
		for side: float in [1.0, -1.0]:
			var o := s * side
			var p0 := Vector3(a.x + o.x, z0, a.y + o.y)
			var p1 := Vector3(b.x + o.x, z0, b.y + o.y)
			quad(p0, p1, Vector3(p1.x, z1, p1.z), Vector3(p0.x, z1, p0.z), s3 * side, color, collide)
		var d3 := Vector3(d.x, 0, d.y)
		for end in [[a, -1.0], [b, 1.0]]:
			var p: Vector2 = end[0]
			var q0 := Vector3(p.x + s.x, z0, p.y + s.y)
			var q1 := Vector3(p.x - s.x, z0, p.y - s.y)
			quad(q0, q1, Vector3(q1.x, z1, q1.z), Vector3(q0.x, z1, q0.z), d3 * end[1], color, false)

	## Axis-free box: a horizontal rectangle (4 corners, u v) from z0 to z1, top and sides.
	func block(corners: PackedVector2Array, z0: float, z1: float, color: Color) -> void:
		var center := (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25
		flat(corners, z1, true, color, false)
		for q in 4:
			var a := corners[q]
			var b := corners[(q + 1) % 4]
			var m := (a + b) * 0.5 - center
			var nrm := Vector3(m.x, 0, m.y).normalized()
			quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y), nrm, color, false)

	func result() -> Dictionary:
		if idx.is_empty():
			return {}
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(col)
		return {"mesh": mesh, "shape": shape}


## Footprint-aligned frame: f = (along the longest wall, across it).
class Frame:
	var o: Vector2
	var ex: Vector2
	var ey: Vector2

	func _init(ring: PackedVector2Array) -> void:
		o = ring[0]
		var best := 0.0
		ex = Vector2(1, 0)
		for q in ring.size():
			var d := ring[(q + 1) % ring.size()] - ring[q]
			if d.length() > best:
				best = d.length()
				ex = d.normalized()
		ey = Vector2(-ex.y, ex.x)

	func to_f(p: Vector2) -> Vector2:
		return Vector2((p - o).dot(ex), (p - o).dot(ey))

	func to_uv(f: Vector2) -> Vector2:
		return o + ex * f.x + ey * f.y

	func rect_uv(r: Rect2) -> PackedVector2Array:
		return PackedVector2Array([to_uv(r.position), to_uv(Vector2(r.end.x, r.position.y)),
			to_uv(r.end), to_uv(Vector2(r.position.x, r.end.y))])


static func _rect_inside(r: Rect2, fring: PackedVector2Array) -> bool:
	var step := 0.5
	var nx := maxi(1, ceili(r.size.x / step))
	var ny := maxi(1, ceili(r.size.y / step))
	for k in nx + 1:
		var x := r.position.x + r.size.x * k / nx
		if not Geometry2D.is_point_in_polygon(Vector2(x, r.position.y), fring) \
				or not Geometry2D.is_point_in_polygon(Vector2(x, r.end.y), fring):
			return false
	for k in ny + 1:
		var y := r.position.y + r.size.y * k / ny
		if not Geometry2D.is_point_in_polygon(Vector2(r.position.x, y), fring) \
				or not Geometry2D.is_point_in_polygon(Vector2(r.end.x, y), fring):
			return false
	return true


## Remove [a, b] from a list of [start, end] intervals.
static func _cut(iv: Array, a: float, b: float) -> Array:
	var out := []
	for x in iv:
		if b <= x[0] or a >= x[1]:
			out.append(x)
			continue
		if a > x[0]:
			out.append([x[0], a])
		if b < x[1]:
			out.append([b, x[1]])
	return out


## Generate the inside of building `b` with front door `door`. Returns
## {"mesh": ArrayMesh, "shape": ConcavePolygonShape3D} or {}.
static func build(b: Dictionary, t: Dictionary, door: Dictionary) -> Dictionary:
	if door.is_empty():
		return {}
	var ring := _ring(b)
	var area := _signed_area(ring)
	var abs_area := absf(area)
	var cls: String = b.c
	var base: float = b.b
	var wall_top: float = b.e if b.has("g") else b.t
	var floor0: float = door.floor
	var avail := wall_top - floor0 - 0.02
	var seed_val := absi(hash(door.c))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var house := cls in HOUSE_LIKE and abs_area < 400.0
	var fr := Frame.new(ring)
	var fring := PackedVector2Array()
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		var f := fr.to_f(p)
		fring.append(f)
		lo = lo.min(f)
		up = up.max(f)
	var door_f := fr.to_f(door.c)

	# ---- floors
	var nfl := 1
	var storey := avail
	if not (cls in SINGLE_FLOOR) and not (abs_area > 3000.0 and avail < 9.0):
		nfl = clampi(roundi(avail / STOREY), 1, MAX_FLOORS)
		storey = avail / nfl
		if storey > 4.2:
			storey = STOREY if nfl == MAX_FLOORS else storey
	if nfl == 1:
		storey = avail

	# ---- stairs (stacked flights in one well, each rising along +x or +y of the frame)
	var stair := Rect2()
	var along_x := true
	var nsteps := 0
	if nfl > 1:
		nsteps = ceili(storey / RISE)
		var ls := nsteps * RUN
		var best := -INF
		var gstep := maxf(0.5, maxf(up.x - lo.x, up.y - lo.y) / 40.0)
		for orient in [true, false]:
			var size := Vector2(ls + 2 * LANDING, STAIR_W) if orient else Vector2(STAIR_W, ls + 2 * LANDING)
			var y := lo.y + 0.15
			while y + size.y <= up.y - 0.15:
				var x := lo.x + 0.15
				while x + size.x <= up.x - 0.15:
					var r := Rect2(Vector2(x, y), size)
					var c := r.get_center()
					var score := c.distance_to(door_f)
					if score > best and r.grow(1.4).has_point(door_f) == false and _rect_inside(r.grow(0.05), fring):
						best = score
						stair = r
						along_x = orient
					x += gstep
				y += gstep
		if best == -INF:
			nfl = 1
			storey = minf(avail, 4.5)
		else:
			# The flight itself, between its two landings.
			if along_x:
				stair = Rect2(stair.position + Vector2(LANDING, 0), Vector2(ls, STAIR_W))
			else:
				stair = Rect2(stair.position + Vector2(0, LANDING), Vector2(STAIR_W, ls))
	var top_z := floor0 + storey * nfl

	var g := Geo.new()
	var plaster: Color = PLASTER[seed_val % PLASTER.size()]
	var floor_col := CONCRETE
	if house:
		floor_col = WOOD if seed_val % 3 != 0 else CARPET
	elif cls in ["industrial", "warehouse", "garage", "garages", "shed", "barn", "hangar", "farm_auxiliary"]:
		floor_col = CONCRETE
	elif abs_area > 150.0:
		floor_col = TILES if seed_val % 4 != 0 else CARPET
	else:
		floor_col = WOOD

	# ---- ground floor, upper slabs (with the stair well cut out), top ceiling
	g.flat(ring, floor0, true, floor_col, true)
	if nfl > 1:
		var big := 1e5
		var pieces := [
			Rect2(Vector2(-big, -big), Vector2(stair.position.x + big, 2 * big)),
			Rect2(Vector2(stair.end.x, -big), Vector2(big, 2 * big)),
			Rect2(Vector2(stair.position.x, -big), Vector2(stair.size.x, stair.position.y + big)),
			Rect2(Vector2(stair.position.x, stair.end.y), Vector2(stair.size.x, big)),
		]
		var slab_polys := []
		for r in pieces:
			for poly in Geometry2D.intersect_polygons(fring, PackedVector2Array([r.position,
					Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])):
				var uvp := PackedVector2Array()
				for f in poly:
					uvp.append(fr.to_uv(f))
				slab_polys.append(uvp)
		for k in range(1, nfl):
			var z := floor0 + k * storey
			for uvp in slab_polys:
				g.flat(uvp, z, true, floor_col, true)
				g.flat(uvp, z - SLAB, false, CEILING, false)
			# Edges of the well, and railings around it.
			var c := fr.rect_uv(stair)
			for q in 4:
				var a := c[q]
				var bb := c[(q + 1) % 4]
				var m := (a + bb) * 0.5 - (c[0] + c[2]) * 0.5
				var nrm := -Vector3(m.x, 0, m.y).normalized()
				g.quad(Vector3(a.x, z - SLAB, a.y), Vector3(bb.x, z - SLAB, bb.y), Vector3(bb.x, z, bb.y),
					Vector3(a.x, z, a.y), nrm, CEILING, false)
			# Long sides always; the start end too on the top floor (no flight above it).
			var sides := [[c[0], c[1]], [c[2], c[3]]] if along_x else [[c[1], c[2]], [c[3], c[0]]]
			if k == nfl - 1:
				sides.append([c[3], c[0]] if along_x else [c[0], c[1]])
			for sd in sides:
				g.wall(sd[0], sd[1], z, z + 0.95, 0.05, RAIL, true)
	g.flat(ring, top_z - 0.01, false, CEILING, false)

	# ---- inside face of the outside walls (window panes glow with daylight)
	var style: float = MapTileBuilder.facade(b)[0].a
	var skin := Color(plaster, style)
	var along := 0.0
	var outer: Array = b.o
	var cnt := outer.size() / 2
	for q in cnt:
		var p0 := Vector2(outer[q * 2], outer[q * 2 + 1])
		var p1 := Vector2(outer[((q + 1) % cnt) * 2], outer[((q + 1) % cnt) * 2 + 1])
		var seg := p0.distance_to(p1)
		if seg < 0.01:
			continue
		var e := (p1 - p0) / seg
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		var nrm := Vector3(inward.x, 0, inward.y)
		var spans := [[0.0, seg, floor0, top_z]]
		var col := skin
		if q == int(door.q) and door.get("nowin", false):
			col = Color(plaster, no_windows(style))
		if q == int(door.q):
			var s0: float = door.s
			spans = [[0.0, s0, floor0, top_z], [s0 + DOOR_W, seg, floor0, top_z],
				[s0, s0 + DOOR_W, floor0 + DOOR_H, top_z]]
		for sp in spans:
			var a := p0 + e * float(sp[0])
			var bb := p0 + e * float(sp[1])
			var z0: float = sp[2]
			var z1: float = sp[3]
			var u0: float = along + sp[0]
			var u1: float = along + sp[1]
			g.quad(Vector3(a.x, z0, a.y), Vector3(bb.x, z0, bb.y), Vector3(bb.x, z1, bb.y), Vector3(a.x, z1, a.y),
				nrm, col, false, PackedVector2Array([Vector2(u0, z0 - base), Vector2(u1, z0 - base),
				Vector2(u1, z1 - base), Vector2(u0, z1 - base)]))
		along += seg

	# ---- rooms: split the footprint's frame box into rooms; every inner wall has a doorway
	var max_room := 4.8 if house else (8.0 if abs_area < 1500.0 else 15.0)
	var keep_clear := [Rect2(door_f - Vector2(1.4, 1.4), Vector2(2.8, 2.8))]
	if nfl > 1:
		var well := stair.grow(0.35)
		if along_x:
			well = well.grow_individual(LANDING, 0, LANDING, 0)
		else:
			well = well.grow_individual(0, LANDING, 0, LANDING)
		keep_clear.append(well)
	for k in nfl:
		var z := floor0 + k * storey
		var z_top := z + storey - (SLAB if k < nfl - 1 else 0.01)
		var rects := [Rect2(lo, up - lo)]
		var walls := []
		var i := 0
		while i < rects.size() and rects.size() < 160:
			var r: Rect2 = rects[i]
			var split_x := r.size.x >= r.size.y
			var length := r.size.x if split_x else r.size.y
			if length > max_room and length >= 5.0:
				var at := rng.randf_range(0.38, 0.62) * length
				if split_x:
					walls.append([Vector2(r.position.x + at, r.position.y), Vector2(r.position.x + at, r.end.y), rng.randf()])
					rects.append(Rect2(r.position, Vector2(at, r.size.y)))
					rects.append(Rect2(Vector2(r.position.x + at, r.position.y), Vector2(r.size.x - at, r.size.y)))
				else:
					walls.append([Vector2(r.position.x, r.position.y + at), Vector2(r.end.x, r.position.y + at), rng.randf()])
					rects.append(Rect2(r.position, Vector2(r.size.x, at)))
					rects.append(Rect2(Vector2(r.position.x, r.position.y + at), Vector2(r.size.x, r.size.y - at)))
				rects.remove_at(i)
				continue
			i += 1
		for w in walls:
			var a: Vector2 = w[0]
			var bb: Vector2 = w[1]
			var horizontal := absf(a.y - bb.y) < 1e-4  # runs along frame x
			var pieces := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, bb]), fring)
			for pc in pieces:
				if pc.size() < 2:
					continue
				var pa: Vector2 = pc[0]
				var pb: Vector2 = pc[pc.size() - 1]
				var t0: float = pa.x if horizontal else pa.y
				var t1: float = pb.x if horizontal else pb.y
				if t0 > t1:
					var tmp := t0
					t0 = t1
					t1 = tmp
				t0 += 0.06
				t1 -= 0.06
				if t1 - t0 < 0.3:
					continue
				var fixed := a.y if horizontal else a.x
				var iv := [[t0, t1]]
				for zr: Rect2 in keep_clear:
					var lo_c := zr.position.y if horizontal else zr.position.x
					var hi_c := zr.end.y if horizontal else zr.end.x
					if fixed > lo_c and fixed < hi_c:
						iv = _cut(iv, zr.position.x if horizontal else zr.position.y, zr.end.x if horizontal else zr.end.y)
				# Doorway: where the split asked for it, else in the middle of a long piece.
				var dc := lerpf(t0, t1, clampf(float(w[2]), 0.2, 0.8))
				if t1 - t0 >= 1.6:
					iv = _cut(iv, dc - 0.48, dc + 0.48)
				for x in iv:
					if float(x[1]) - float(x[0]) < 0.05:
						continue
					var fa := Vector2(x[0], fixed) if horizontal else Vector2(fixed, x[0])
					var fb := Vector2(x[1], fixed) if horizontal else Vector2(fixed, x[1])
					g.wall(fr.to_uv(fa), fr.to_uv(fb), z, z_top, 0.12, plaster, true)
				if t1 - t0 >= 1.6:
					var fa := Vector2(dc - 0.48, fixed) if horizontal else Vector2(fixed, dc - 0.48)
					var fb := Vector2(dc + 0.48, fixed) if horizontal else Vector2(fixed, dc + 0.48)
					g.wall(fr.to_uv(fa), fr.to_uv(fb), z + 2.1, z_top, 0.12, plaster, false)

	# ---- stair flights: visible steps, a smooth ramp for walking
	if nfl > 1:
		var rise := storey / nsteps
		var dir := fr.ex if along_x else fr.ey
		var across := fr.ey if along_x else fr.ex
		var s0 := fr.to_uv(stair.position)
		var w := STAIR_W
		var ls := nsteps * RUN
		var d3 := Vector3(dir.x, 0, dir.y)
		for k in nfl - 1:
			var z := floor0 + k * storey
			for st in nsteps:
				var a := s0 + dir * (st * RUN)
				var zt := z + (st + 1) * rise
				var zb := maxf(z, zt - rise - 0.3)
				g.block(PackedVector2Array([a, a + dir * RUN, a + dir * RUN + across * w, a + across * w]), zb, zt, STAIR)
			# Underside of the flight.
			var e := s0 + dir * ls
			var u0 := z
			var u1 := z + storey - 0.3
			g.quad(Vector3(s0.x, u0, s0.y), Vector3(s0.x + across.x * w, u0, s0.y + across.y * w),
				Vector3(e.x + across.x * w, u1, e.y + across.y * w), Vector3(e.x, u1, e.y), (d3 - Vector3.UP).normalized(), STAIR, false)
			# Walking surface: from the start landing up to the top of the last step.
			var r1 := s0 + dir * (ls - RUN)
			var zr0 := z + 0.02
			var zr1 := z + storey
			g.col.append_array([
				Vector3(s0.x, zr0, s0.y), Vector3(r1.x, zr1, r1.y), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w),
				Vector3(s0.x, zr0, s0.y), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w), Vector3(s0.x + across.x * w, zr0, s0.y + across.y * w),
				Vector3(r1.x, zr1, r1.y), Vector3(e.x, zr1, e.y), Vector3(e.x + across.x * w, zr1, e.y + across.y * w),
				Vector3(r1.x, zr1, r1.y), Vector3(e.x + across.x * w, zr1, e.y + across.y * w), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w)])

	# ---- front steps when the door is above the ground outside
	var step_up := floor0 - float(door.ground)
	if step_up > 0.06:
		var e: Vector2 = door.e
		var out: Vector2 = -(door.in as Vector2)
		var c: Vector2 = door.c
		var half := 0.8
		var length := clampf(step_up / 0.45, 0.6, 5.0)
		var n := maxi(1, ceili(step_up / 0.18))
		for st in n:
			var d0 := length * st / n
			var zt := floor0 - step_up * st / n
			var p := c + out * d0
			g.block(PackedVector2Array([p - e * half, p + out * (length - d0) - e * half,
				p + out * (length - d0) + e * half, p + e * half]), float(door.ground) - 0.3, zt, STEP_STONE)
		var far := c + out * length
		var zg := float(door.ground) - 0.05
		g.col.append_array([
			Vector3(c.x - e.x * half, floor0, c.y - e.y * half), Vector3(far.x - e.x * half, zg, far.y - e.y * half),
			Vector3(far.x + e.x * half, zg, far.y + e.y * half),
			Vector3(c.x - e.x * half, floor0, c.y - e.y * half), Vector3(far.x + e.x * half, zg, far.y + e.y * half),
			Vector3(c.x + e.x * half, floor0, c.y + e.y * half)])
	var res := g.result()
	if not res.is_empty():
		res["floors"] = nfl
		if nfl > 1:
			var dir := fr.ex if along_x else fr.ey
			var across := fr.ey if along_x else fr.ex
			res["stair"] = {"start": fr.to_uv(stair.position) + across * (STAIR_W * 0.5) - dir * 0.7,
				"dir": dir, "z": floor0, "storey": storey}
	return res
