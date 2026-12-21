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


## Which buildings cover each 8 m cell (for "is this spot inside another building?").
static func building_grid(buildings: Array) -> Dictionary:
	var cells := {}
	var rings := []
	for bi in buildings.size():
		var ring := _ring(buildings[bi])
		rings.append(ring)
		if ring.size() < 3:
			continue
		var lo := Vector2(INF, INF)
		var up := Vector2(-INF, -INF)
		for p in ring:
			lo = lo.min(p)
			up = up.max(p)
		for cx in range(floori(lo.x / 8.0), floori(up.x / 8.0) + 1):
			for cy in range(floori(lo.y / 8.0), floori(up.y / 8.0) + 1):
				var key := Vector2i(cx, cy)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(bi)
	return {"cells": cells, "rings": rings}


## True when p is inside a building other than `self_bi` (a wall shared with a neighbour).
static func _inside_other(occ: Dictionary, p: Vector2, self_bi: int) -> bool:
	if occ.is_empty():
		return false
	for bi: int in occ.cells.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		if bi != self_bi and Geometry2D.is_point_in_polygon(p, occ.rings[bi]):
			return true
	return false


## Height up to which a wall from a to b (outward normal `out`) is hidden by the
## buildings against it: their lowest wall top, or -INF when it is open air anywhere.
static func party_wall_top(occ: Dictionary, buildings: Array, a: Vector2, b: Vector2, out: Vector2,
		self_bi: int) -> float:
	var top := INF
	for f in [0.12, 0.5, 0.88]:
		var p := a.lerp(b, f) + out * 0.3
		var found := -INF
		for bi: int in occ.cells.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
			if bi != self_bi and Geometry2D.is_point_in_polygon(p, occ.rings[bi]):
				var nb: Dictionary = buildings[bi]
				found = maxf(found, float(nb.e) if nb.has("g") else float(nb.t))
		if found == -INF:
			return -INF
		top = minf(top, found)
	return top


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


## Everything about how a building is entered and used, or {} if it can't be entered.
## The dictionary is also its main door (see _door_at), plus:
##   "kind": BuildingKinds kind, "name": business / place name ("" if none),
##   "extra": more doors (strip malls: one per store), "units": [] or, for a building split
##   into side-by-side shops, [{"x0", "x1" (along the building's long axis), "kind", "name",
##   "door": 0 = main door, n = extra[n - 1]}], "bb": footprint bounds.
## `listings`: places inside the building, [{"n": name, "k": category, "u": Vector2}].
static func plan_building(b: Dictionary, t: Dictionary, grid: Dictionary, listings: Array,
		occ := {}, self_bi := -1) -> Dictionary:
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
	var kind := BuildingKinds.classify(String(b.c), listings, absf(area), wall_top - float(b.b))
	var name := ""
	var best_rank := 1 << 30
	for p in listings:
		var k := BuildingKinds.of_category(String(p.k))
		if k != "" and String(p.n) != "" and BuildingKinds.rank(k) < best_rank:
			best_rank = BuildingKinds.rank(k)
			name = p.n
	if kind == "house" or kind == "garage" or kind == "shed":
		name = ""
	var plan := _split_units(b, t, grid, ring, area, fl, kind, listings, wall_top, occ, self_bi)
	if plan.is_empty():
		plan = _best_door(b, t, grid, ring, area, fl, kind, occ, self_bi)
		if plan.is_empty():
			return {}
		plan["extra"] = []
		plan["units"] = []
	plan["kind"] = kind
	plan["name"] = name
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(p)
		up = up.max(p)
	plan["bb"] = Rect2(lo, up - lo)
	return plan


## The main door and the extra ones.
static func all_doors(plan: Dictionary) -> Array:
	if plan.is_empty():
		return []
	var out := [plan]
	out.append_array(plan.get("extra", []))
	return out


static func _street_dist(grid: Dictionary, mid: Vector2, inward: Vector2) -> float:
	for k in range(1, 23):
		var x := mid - inward * (k * 2.0)
		if grid.has(Vector2i(floori(x.x / 8.0), floori(x.y / 8.0))):
			return k * 2.0
	return 45.0


## A door on edge q of `ring`, starting s meters from the edge's first corner.
static func _door_at(ring: PackedVector2Array, area: float, q: int, s: float, fl: float, t: Dictionary) -> Dictionary:
	var p0 := ring[q]
	var p1 := ring[(q + 1) % ring.size()]
	var e := (p1 - p0).normalized()
	var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
	var c := p0 + e * (s + DOOR_W * 0.5)
	var outside := c - inward * 1.0
	return {"q": q, "s": s, "a": p0 + e * s, "e": e, "in": inward, "c": c, "floor": fl,
		"ground": MapTileBuilder.height_at(t, outside.x, outside.y), "open": 0.0}


## The front door: on the wall facing the nearest street, not high above the ground
## outside, and between two of the windows the facade shader paints.
static func _best_door(b: Dictionary, t: Dictionary, grid: Dictionary, ring: PackedVector2Array,
		area: float, fl: float, kind: String, occ := {}, self_bi := -1) -> Dictionary:
	var style: float = MapTileBuilder.facade(b, kind)[0].a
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
		if _inside_other(occ, mid - inward * 0.8, self_bi):
			continue   # a party wall: the neighbour is right behind it
		var dist := _street_dist(grid, mid, inward)
		var outside := mid - inward * 1.0
		var g := MapTileBuilder.height_at(t, outside.x, outside.y)
		var score := dist + maxf(fl - g - 0.4, 0.0) * 12.0 - minf(seg, 12.0) * 0.15
		if score >= best_score:
			continue
		var s := seg * 0.5 - DOOR_W * 0.5
		var nowin := false
		if spacing > 0.0 and not (kind in BuildingKinds.STOREFRONT):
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
		var cand := _door_at(ring, area, q, s, fl, t)
		var cc: Vector2 = cand.c
		if _inside_other(occ, cc - inward * 0.8, self_bi) or _inside_other(occ, cc - inward * 2.0, self_bi):
			continue
		best_score = score
		best = cand
		best["nowin"] = nowin
	return best


## Strip malls and rows of shops: one building with several businesses side by side gets
## a store per business, each with its own front door on the street side.
static func _split_units(b: Dictionary, t: Dictionary, grid: Dictionary, ring: PackedVector2Array,
		area: float, fl: float, kind: String, listings: Array, wall_top: float, occ := {}, self_bi := -1) -> Dictionary:
	if not (kind in BuildingKinds.STOREFRONT) or wall_top - fl > 9.0:
		return {}
	var fr := Frame.new(ring)
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(fr.to_f(p))
		up = up.max(fr.to_f(p))
	var length := up.x - lo.x
	if length < 14.0 or up.y - lo.y < 6.0:
		return {}
	# Businesses along the long axis, one per 5 m at most.
	var shops := []
	var seen := {}
	for p in listings:
		var k := BuildingKinds.of_category(String(p.k))
		if k == "" or String(p.n) == "" or seen.has(p.n):
			continue
		seen[p.n] = true
		shops.append({"x": clampf(fr.to_f(p.u).x, lo.x, up.x), "kind": k, "name": p.n})
	if shops.size() < 2:
		return {}
	shops.sort_custom(func(a, c): return a.x < c.x)
	var kept := [shops[0]]
	for sh in shops.slice(1):
		if float(sh.x) - float(kept[kept.size() - 1].x) >= 5.0:
			kept.append(sh)
	if kept.size() < 2:
		return {}
	kept = kept.slice(0, 10)
	# Street-side wall along the long axis.
	var best_q := -1
	var best_d := INF
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < length * 0.6 or absf((p1 - p0).normalized().dot(fr.ex)) < 0.97:
			continue
		var e := (p1 - p0) / seg
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		if _inside_other(occ, (p0 + p1) * 0.5 - inward * 0.8, self_bi):
			continue
		var d := _street_dist(grid, (p0 + p1) * 0.5, inward)
		if d < best_d:
			best_d = d
			best_q = q
	if best_q < 0:
		return {}
	var q0 := ring[best_q]
	var q1 := ring[(best_q + 1) % ring.size()]
	var xa := fr.to_f(q0).x
	var xb := fr.to_f(q1).x
	var emin := minf(xa, xb) + 0.6
	var emax := maxf(xa, xb) - 0.6 - DOOR_W
	# Unit boundaries halfway between neighbouring businesses.
	var units := []
	for n in kept.size():
		var x0 := lo.x if n == 0 else (float(kept[n - 1].x) + float(kept[n].x)) * 0.5
		var x1 := up.x if n == kept.size() - 1 else (float(kept[n].x) + float(kept[n + 1].x)) * 0.5
		units.append({"x0": x0, "x1": x1, "kind": kept[n].kind, "name": kept[n].name})
	var doors := []
	for u in units:
		var xd := clampf((float(u.x0) + float(u.x1)) * 0.5 - DOOR_W * 0.5, maxf(float(u.x0) + 0.5, emin),
			minf(float(u.x1) - 0.5 - DOOR_W, emax))
		if xd < float(u.x0) or xd + DOOR_W > float(u.x1):
			return {}
		var s := (xd - xa) if xb > xa else (xa - xd - DOOR_W)
		var d := _door_at(ring, area, best_q, s, fl, t)
		var dc: Vector2 = d.c
		var din: Vector2 = d.in
		if _inside_other(occ, dc - din * 0.8, self_bi) or _inside_other(occ, dc - din * 2.0, self_bi):
			return {}
		d["nowin"] = false
		u["door"] = doors.size()
		doors.append(d)
	var plan: Dictionary = doors[0]
	plan["extra"] = doors.slice(1)
	plan["units"] = units
	return plan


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
static func door_multimesh(plans: Array, leaf: Mesh) -> MultiMesh:
	var doors := []
	for p in plans:
		doors.append_array(all_doors(p))
	if doors.is_empty() or leaf == null:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = leaf
	mm.instance_count = doors.size()
	var cols := [Color(0.40, 0.25, 0.16), Color(0.85, 0.84, 0.80), Color(0.20, 0.28, 0.40),
		Color(0.50, 0.14, 0.12), Color(0.30, 0.32, 0.30), Color(0.55, 0.40, 0.25)]
	for n in doors.size():
		var d: Dictionary = doors[n]
		d["mm"] = n
		mm.set_instance_transform(n, door_xform(d, 0.0))
		mm.set_instance_color(n, cols[absi(hash(d.c)) % cols.size()])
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


## Kinds that are one big storey however tall the building is.
const ONE_STOREY := ["grocery", "warehouse", "church", "garage", "shed", "barn", "greenhouse", "fire_station",
	"auto_service", "theater", "gym"]
## Ground floor businesses with homes or offices above (downtown main streets).
const UPPER_KIND := {"store": "apartment", "restaurant": "apartment", "cafe": "apartment", "bar": "apartment",
	"convenience": "apartment", "salon": "apartment", "bank": "office", "library": "office", "museum": "office",
	"lobby": "office", "clinic": "office", "commercial": "office", "police": "office"}
const FLOOR_BY_KIND := {
	"house": "wood", "apartment": "wood", "hotel": "carpet", "office": "carpet", "commercial": "carpet",
	"police": "tiles", "bank": "tiles", "store": "tiles", "grocery": "tiles", "convenience": "tiles",
	"clinic": "tiles", "hospital": "tiles", "school": "tiles", "lobby": "tiles", "cafe": "wood",
	"restaurant": "tiles", "bar": "wood", "church": "wood", "theater": "carpet", "library": "wood",
	"museum": "wood", "salon": "tiles", "gym": "rubber",
}
const HALL_ROLE := {
	"store": "store", "grocery": "grocery", "convenience": "convenience", "restaurant": "restaurant",
	"cafe": "cafe", "bar": "bar", "church": "church", "gym": "gym", "library": "library",
	"museum": "museum", "theater": "theater", "warehouse": "warehouse", "barn": "barn",
	"greenhouse": "greenhouse", "garage": "garage", "shed": "shed", "fire_station": "fire_bay",
	"auto_service": "auto_bay", "lobby": "lobby", "bank": "bank", "salon": "salon",
}
const BACK_ROLES := {
	"restaurant": ["kitchen_pro", "restroom", "storage"], "cafe": ["kitchen_pro", "restroom"],
	"bar": ["kitchen_pro", "restroom", "storage"], "store": ["storage", "restroom", "office"],
	"grocery": ["storage", "storage", "restroom", "office"], "convenience": ["storage", "restroom"],
	"church": ["office", "restroom"], "gym": ["locker", "locker", "restroom"], "library": ["office", "restroom"],
	"museum": ["storage", "restroom"], "theater": ["storage", "restroom"], "bank": ["vault", "office"],
	"salon": ["storage", "restroom"], "lobby": ["office", "restroom"], "fire_station": ["office", "locker", "kitchen"],
	"auto_service": ["office", "storage"],
}
const ROOM_SIZE := {"house": 4.8, "office": 6.5, "commercial": 6.5, "clinic": 4.5, "police": 5.0}
const CORRIDOR_DEPTH := {"school": 8.0, "hospital": 5.5, "hotel": 5.5, "apartment": 8.0, "office": 6.5}
const CORRIDOR_ROOM := {"school": 8.0, "hospital": 4.6, "hotel": 4.2, "apartment": 6.5, "office": 5.5}


static func _floor_color(kind: String, rnd: int) -> Color:
	match FLOOR_BY_KIND.get(kind, "concrete"):
		"wood":
			return WOOD if rnd % 4 != 0 else CARPET
		"carpet":
			return CARPET
		"tiles":
			return TILES
		"rubber":
			return Color(0.24, 0.24, 0.26, 0.0)
	return CONCRETE


## Side of a frame rect a direction comes from: 0 = low y, 1 = high x, 2 = high y, 3 = low x.
static func _side_from_inward(din: Vector2) -> int:
	if absf(din.x) > absf(din.y):
		return 3 if din.x > 0 else 1
	return 0 if din.y > 0 else 2


## Interior plan of one floor of a region (a frame-aligned rect): walls
## [[a, b, doorway fraction or -1]] and rooms [{"rect", "role", "front"}].
static func _layout(kind: String, region: Rect2, front: int, k: int, door_f: Vector2,
		rng: RandomNumberGenerator) -> Dictionary:
	var walls := []
	var rooms := []
	var style: String = BuildingKinds.LAYOUT.get(kind, "rooms")
	if style == "corridor" and (region.size.y < 10.0 or region.size.x < 12.0):
		style = "rooms"
	if style == "hall":
		var role: String = HALL_ROLE.get(kind, "storage")
		var backs: Array = BACK_ROLES.get(kind, [])
		var depth := region.size.y if front in [0, 2] else region.size.x
		var width := region.size.x if front in [0, 2] else region.size.y
		# Room left in front of the entrance (the door may sit in a notch, not on the outline's edge).
		var ahead: float = [region.end.y - door_f.y, door_f.x - region.position.x,
			door_f.y - region.position.y, region.end.x - door_f.x][front]
		if backs.is_empty() or ahead < 14.0 or width < 6.0:
			rooms.append({"rect": region, "role": role, "front": front})
			return {"walls": walls, "rooms": rooms}
		var bd := clampf(depth * 0.22, 3.0, 6.0)
		# Hall at the front, a row of back rooms along the back wall.
		var hall := region
		var strip := region
		match front:
			0:
				hall = Rect2(region.position, Vector2(region.size.x, depth - bd))
				strip = Rect2(Vector2(region.position.x, region.end.y - bd), Vector2(region.size.x, bd))
			2:
				hall = Rect2(Vector2(region.position.x, region.position.y + bd), Vector2(region.size.x, depth - bd))
				strip = Rect2(region.position, Vector2(region.size.x, bd))
			3:
				hall = Rect2(region.position, Vector2(depth - bd, region.size.y))
				strip = Rect2(Vector2(region.end.x - bd, region.position.y), Vector2(bd, region.size.y))
			1:
				hall = Rect2(Vector2(region.position.x + bd, region.position.y), Vector2(depth - bd, region.size.y))
				strip = Rect2(region.position, Vector2(bd, region.size.y))
		rooms.append({"rect": hall, "role": role, "front": front})
		var n := clampi(int(width / 4.5), 1, backs.size())
		for i in n:
			var f0 := float(i) / n
			var f1 := float(i + 1) / n
			var r: Rect2
			var wa: Vector2
			var wb: Vector2
			if front in [0, 2]:
				r = Rect2(Vector2(lerpf(strip.position.x, strip.end.x, f0), strip.position.y),
					Vector2(strip.size.x / n, strip.size.y))
				var y := strip.position.y if front == 0 else strip.end.y
				wa = Vector2(r.position.x, y)
				wb = Vector2(r.end.x, y)
				if i > 0:
					walls.append([Vector2(r.position.x, strip.position.y), Vector2(r.position.x, strip.end.y), -1.0])
			else:
				r = Rect2(Vector2(strip.position.x, lerpf(strip.position.y, strip.end.y, f0)),
					Vector2(strip.size.x, strip.size.y / n))
				var x := strip.position.x if front == 3 else strip.end.x
				wa = Vector2(x, r.position.y)
				wb = Vector2(x, r.end.y)
				if i > 0:
					walls.append([Vector2(strip.position.x, r.position.y), Vector2(strip.end.x, r.position.y), -1.0])
			walls.append([wa, wb, rng.randf_range(0.3, 0.7)])
			rooms.append({"rect": r, "role": backs[i], "front": front})
		return {"walls": walls, "rooms": rooms}
	if style == "corridor":
		# Bands of two room rows on a corridor (along frame x), stacked across y; a cross
		# corridor through the entrance joins the bands.
		var room_w: float = CORRIDOR_ROOM.get(kind, 5.0)
		var room_d: float = CORRIDOR_DEPTH.get(kind, 7.0)
		var nb := maxi(1, roundi(region.size.y / (2.0 * room_d + 2.4)))
		var band_h := region.size.y / nb
		var rd := (band_h - 2.4) * 0.5
		var cross := nb > 1 or front in [0, 2]
		var cx := clampf(door_f.x, region.position.x + 1.4, region.end.x - 1.4)
		var segs := []
		if cross:
			if cx - 1.4 - region.position.x > 2.0:
				segs.append([region.position.x, cx - 1.4])
			if region.end.x - (cx + 1.4) > 2.0:
				segs.append([cx + 1.4, region.end.x])
			rooms.append({"rect": Rect2(Vector2(cx - 1.4, region.position.y), Vector2(2.8, region.size.y)),
				"role": "corridor_" + kind, "front": front, "open": true})
		else:
			segs.append([region.position.x, region.end.x])
		var count := 0
		for bi in nb:
			var y0 := region.position.y + bi * band_h
			var c0 := y0 + rd
			var c1 := c0 + 2.4
			rooms.append({"rect": Rect2(Vector2(region.position.x, c0), Vector2(region.size.x, 2.4)),
				"role": "corridor_" + kind, "front": 0})
			for sg in segs:
				var sx0: float = sg[0]
				var sx1: float = sg[1]
				if bi > 0:
					walls.append([Vector2(sx0, y0), Vector2(sx1, y0), -1.0])   # back to back with the band before
				var n := maxi(1, int((sx1 - sx0) / room_w))
				for side in 2:
					var ry0 := y0 if side == 0 else c1
					var ry1 := c0 if side == 0 else y0 + band_h
					var cy_wall := c0 if side == 0 else c1
					if cross:
						# Close the rows off from the cross corridor.
						var xw := sx1 if sx1 <= cx else sx0
						walls.append([Vector2(xw, ry0), Vector2(xw, ry1), -1.0])
					for i in n:
						var x0 := lerpf(sx0, sx1, float(i) / n)
						var x1 := lerpf(sx0, sx1, float(i + 1) / n)
						var r := Rect2(Vector2(x0, ry0), Vector2(x1 - x0, ry1 - ry0))
						walls.append([Vector2(x0, cy_wall), Vector2(x1, cy_wall), 0.5])
						if i > 0:
							walls.append([Vector2(x0, ry0), Vector2(x0, ry1), -1.0])
						var role := _corridor_role(kind, count, n * 2 * nb * segs.size(), side, k)
						count += 1
						if k == 0 and r.grow(0.6).has_point(door_f):
							role = "reception"
						rooms.append({"rect": r, "role": role, "front": 2 if side == 0 else 0})
		return {"walls": walls, "rooms": rooms}
	# "rooms": split the region into rooms (BSP); every inner wall has a doorway.
	var max_room: float = ROOM_SIZE.get(kind, 6.0)
	if kind == "house" and region.get_area() > 400.0:
		max_room = 6.0
	var rects := [region]
	var i := 0
	while i < rects.size() and rects.size() < 160:
		var r: Rect2 = rects[i]
		var split_x := r.size.x >= r.size.y
		var length := r.size.x if split_x else r.size.y
		if length > max_room and length >= 5.0:
			var at := rng.randf_range(0.38, 0.62) * length
			# Keep inner walls out of the entrance: at least 1.7 m to either side of the door.
			var start := r.position.x if split_x else r.position.y
			var dc := door_f.x if split_x else door_f.y
			if absf(start + at - dc) < 1.7:
				var alt := dc - start + (1.7 if start + at >= dc else -1.7)
				if alt < 0.3 * length or alt > 0.7 * length:
					alt = dc - start - (1.7 if start + at >= dc else -1.7)
				at = clampf(alt, 0.3 * length, 0.7 * length)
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
	rects.sort_custom(func(a, c): return a.get_area() > c.get_area())
	if k == 0:
		# The room the front door opens into comes first: living room, lobby, waiting room...
		for j in rects.size():
			if rects[j].grow(0.3).has_point(door_f) and rects[j].get_area() >= 9.0:
				rects.push_front(rects.pop_at(j))
				break
	for n in rects.size():
		rooms.append({"rect": rects[n], "role": _room_role(kind, n, rects.size(), rects[n], k, door_f),
			"front": front})
	return {"walls": walls, "rooms": rooms}


static func _corridor_role(kind: String, i: int, n: int, side: int, k: int) -> String:
	match kind:
		"school":
			if i == 0 and k == 0:
				return "office"
			return "restroom" if i % 9 == 8 else "classroom"
		"hospital":
			if i % 7 == 1:
				return "nurse"
			return "exam" if i % 4 == 0 else "patient"
		"hotel":
			return "restroom" if i % 15 == 7 and k == 0 else "hotel_room"
		"apartment":
			return "apartment"
		"office":
			return "restroom" if i % 8 == 5 else "office"
	return "office"


## Room n of a split floor (rooms sorted by size, biggest first).
static func _room_role(kind: String, n: int, count: int, r: Rect2, k: int, door_f: Vector2) -> String:
	var small := r.get_area() < 7.0
	match kind:
		"house":
			if count >= 3 and n == count - 1:
				return "bathroom"
			if small:
				return "closet"
			if k == 0:
				return ["living", "kitchen", "bedroom", "dining", "bedroom", "office"][mini(n, 5)]
			return ["bedroom", "bedroom", "bedroom", "office", "bedroom"][mini(n, 4)]
		"clinic":
			if n == 0 and k == 0:
				return "waiting"
			return "restroom" if (count >= 4 and n == count - 1) else "exam"
		"police":
			if n == 0 and k == 0:
				return "reception"
			return "cells" if n == 1 else "office"
		"hotel", "apartment", "school", "hospital":
			if n == 0 and k == 0 and kind != "apartment":
				return "lobby" if kind == "hotel" else ("waiting" if kind == "hospital" else "office")
			if count >= 4 and n == count - 1:
				return "restroom" if kind != "apartment" else "bathroom"
			if small:
				return "closet"
			return {"hotel": "hotel_room", "apartment": "apartment", "school": "classroom",
				"hospital": "patient" if n % 3 else "exam"}[kind]
	if count >= 4 and n == count - 1:
		return "restroom"
	if n == 0 and k == 0 and r.grow(1.0).has_point(door_f) and r.get_area() > 30.0:
		return "reception"
	return "office"


## Walls of one floor: clipped to the footprint, kept out of `clear` zones, with doorways.
## Returns the doorways as frame rects (to keep furniture out of them).
static func _emit_walls(g: Geo, fr: Frame, fring: PackedVector2Array, walls: Array, clear: Array,
		z: float, z_top: float, col: Color) -> Array:
	var doorways := []
	for w in walls:
		var a: Vector2 = w[0]
		var bb: Vector2 = w[1]
		var door_t: float = w[2]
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
			for zr: Rect2 in clear:
				var lo_c := zr.position.y if horizontal else zr.position.x
				var hi_c := zr.end.y if horizontal else zr.end.x
				if fixed > lo_c and fixed < hi_c:
					iv = _cut(iv, zr.position.x if horizontal else zr.position.y, zr.end.x if horizontal else zr.end.y)
			var has_door := door_t >= 0.0 and t1 - t0 >= 1.6
			var dc := 0.0
			if has_door:
				# The doorway sits at its fraction of the whole wall when that falls on this piece.
				var full0: float = a.x if horizontal else a.y
				var full1: float = bb.x if horizontal else bb.y
				dc = lerpf(full0, full1, door_t)
				if dc < t0 + 0.6 or dc > t1 - 0.6:
					dc = (t0 + t1) * 0.5
				iv = _cut(iv, dc - 0.48, dc + 0.48)
			for x in iv:
				if float(x[1]) - float(x[0]) < 0.05:
					continue
				var fa := Vector2(x[0], fixed) if horizontal else Vector2(fixed, x[0])
				var fb := Vector2(x[1], fixed) if horizontal else Vector2(fixed, x[1])
				g.wall(fr.to_uv(fa), fr.to_uv(fb), z, z_top, 0.12, col, true)
			if has_door:
				var fa := Vector2(dc - 0.48, fixed) if horizontal else Vector2(fixed, dc - 0.48)
				var fb := Vector2(dc + 0.48, fixed) if horizontal else Vector2(fixed, dc + 0.48)
				g.wall(fr.to_uv(fa), fr.to_uv(fb), z + 2.1, z_top, 0.12, col, false)
				# Wooden door frame, so doorways read from across the room.
				var axis := Vector2(1, 0) if horizontal else Vector2(0, 1)
				g.wall(fr.to_uv(fa - axis * 0.07), fr.to_uv(fa + axis * 0.02), z, z + 2.18, 0.18, TRIM, false)
				g.wall(fr.to_uv(fb - axis * 0.02), fr.to_uv(fb + axis * 0.07), z, z + 2.18, 0.18, TRIM, false)
				g.wall(fr.to_uv(fa), fr.to_uv(fb), z + 2.1, z + 2.18, 0.18, TRIM, false)
				doorways.append(Rect2(fa, Vector2.ZERO).expand(fb).grow(0.9))
	return doorways


## Generate the inside of building `b` from its plan (see plan_building). Returns
## {"mesh": ArrayMesh, "shape": ConcavePolygonShape3D, "floors", "stair"} or {}.
const TRIM := Color(0.42, 0.30, 0.20)
static var debug := false


static func build(b: Dictionary, t: Dictionary, plan: Dictionary) -> Dictionary:
	if plan.is_empty():
		return {}
	var doors := all_doors(plan)
	var ring := _ring(b)
	var area := _signed_area(ring)
	var abs_area := absf(area)
	var kind: String = plan.get("kind", "commercial")
	var units: Array = plan.get("units", [])
	var base: float = b.b
	var wall_top: float = b.e if b.has("g") else b.t
	var floor0: float = plan.floor
	var avail := wall_top - floor0 - 0.02
	var seed_val := absi(hash(plan.c))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var fr := Frame.new(ring)
	var fring := PackedVector2Array()
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		var f := fr.to_f(p)
		fring.append(f)
		lo = lo.min(f)
		up = up.max(f)
	var door_f := fr.to_f(plan.c)
	var din_w: Vector2 = plan.in
	var front := _side_from_inward(Vector2(din_w.dot(fr.ex), din_w.dot(fr.ey)))

	# ---- floors
	var nfl := 1
	var storey := avail
	if not (kind in ONE_STOREY) and not (abs_area > 3000.0 and avail < 9.0):
		nfl = clampi(roundi(avail / STOREY), 1, MAX_FLOORS)
		storey = avail / nfl
		if storey > 4.2:
			storey = STOREY if nfl == MAX_FLOORS else storey
	if nfl == 1:
		storey = avail

	# ---- stairs (stacked flights in one well, each rising along +x or +y of the frame)
	var door_zones := []
	for d in doors:
		var df := fr.to_f(d.c)
		door_zones.append(Rect2(df - Vector2(1.4, 1.4), Vector2(2.8, 2.8)))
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
					var score := r.get_center().distance_to(door_f)
					var blocked := false
					for dz: Rect2 in door_zones:
						if dz.intersects(r):
							blocked = true
							break
					if score > best and not blocked and _rect_inside(r.grow(0.05), fring):
						best = score
						stair = r
						along_x = orient
					x += gstep
				y += gstep
		if best == -INF:
			nfl = 1
			storey = minf(avail, 4.5)
		elif along_x:
			stair = Rect2(stair.position + Vector2(LANDING, 0), Vector2(ls, STAIR_W))
		else:
			stair = Rect2(stair.position + Vector2(0, LANDING), Vector2(STAIR_W, ls))
	var top_z := floor0 + storey * nfl

	var g := Geo.new()
	var plaster: Color = PLASTER[seed_val % PLASTER.size()]
	var upper_kind: String = UPPER_KIND.get(kind, kind)

	# ---- ground floor, upper slabs (with the stair well cut out), top ceiling
	g.flat(ring, floor0, true, _floor_color(kind, seed_val), true)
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
		var upper_floor := _floor_color(upper_kind, seed_val)
		for k in range(1, nfl):
			var z := floor0 + k * storey
			for uvp in slab_polys:
				g.flat(uvp, z, true, upper_floor, true)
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
	var style: float = MapTileBuilder.facade(b, kind)[0].a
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
		var col := skin
		var gaps := []
		for d in doors:
			if int(d.q) == q:
				gaps.append(float(d.s))
				if d.get("nowin", false):
					col = Color(plaster, no_windows(style))
				elif kind in BuildingKinds.STOREFRONT:
					col = Color(plaster, MapTileBuilder.FACADE_STOREFRONT)
		gaps.sort()
		var spans := []
		var x := 0.0
		for gs: float in gaps:
			spans.append([x, gs, floor0, top_z])
			spans.append([gs, gs + DOOR_W, floor0 + DOOR_H, top_z])
			x = gs + DOOR_W
		spans.append([x, seg, floor0, top_z])
		for sp in spans:
			if float(sp[1]) - float(sp[0]) < 0.01:
				continue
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

	# ---- rooms and furniture, floor by floor
	var well := Rect2()
	if nfl > 1:
		well = stair.grow(0.35)
		well = well.grow_individual(LANDING, 0, LANDING, 0) if along_x else well.grow_individual(0, LANDING, 0, LANDING)
	var furn := Furnish.new(g, fr, fring, rng)
	furn.focus = door_f
	var keep_free := door_zones.duplicate()
	for d in doors:
		# A clear walkway straight in from each door, so furniture never blocks the entrance.
		var df := fr.to_f(d.c)
		var din: Vector2 = d.in
		var fi := Vector2(din.dot(fr.ex), din.dot(fr.ey)).normalized()
		var side := Vector2(-fi.y, fi.x)
		var path := Rect2(df - side * 1.1, Vector2.ZERO)
		for pt in [df + side * 1.1, df - side * 1.1 + fi * 4.5, df + side * 1.1 + fi * 4.5]:
			path = path.expand(pt)
		keep_free.append(path)
	if nfl > 1:
		keep_free.append(well)
	for k in nfl:
		var z := floor0 + k * storey
		var z_top := z + storey - (SLAB if k < nfl - 1 else 0.01)
		var clear := door_zones.duplicate()
		if nfl > 1:
			clear.append(well)
		var layouts := []
		if k == 0 and not units.is_empty():
			for n in units.size():
				var u: Dictionary = units[n]
				var x0 := maxf(float(u.x0), lo.x)
				var x1 := minf(float(u.x1), up.x)
				var ud: Dictionary = doors[int(u.door)]
				var udf := fr.to_f(ud.c)
				var uin: Vector2 = ud.in
				var ufront := _side_from_inward(Vector2(uin.dot(fr.ex), uin.dot(fr.ey)))
				layouts.append(_layout(String(u.kind), Rect2(Vector2(x0, lo.y), Vector2(x1 - x0, up.y - lo.y)),
					ufront, k, udf, rng))
				if n < units.size() - 1:
					# Party wall between two shops: no doorway, only cut for the stairs.
					_emit_walls(g, fr, fring, [[Vector2(x1, lo.y - 1.0), Vector2(x1, up.y + 1.0), -1.0]],
						[well] if nfl > 1 else [], z, z_top, plaster)
		else:
			layouts.append(_layout(kind if k == 0 else upper_kind, Rect2(lo, up - lo), front, k, door_f, rng))
		furn.blocked = keep_free.duplicate()
		if debug and k == 0:
			print("INTERIOR %s size=%s front=%d door=%s area=%.0f fill=%.2f" % [kind, up - lo, front, door_f - lo, abs_area, abs_area / maxf(1.0, (up - lo).x * (up - lo).y)])
			for lay in layouts:
				for room in lay.rooms:
					print("   %s %s" % [room.role, Rect2(room.rect.position - lo, room.rect.size)])
		for lay in layouts:
			furn.blocked.append_array(_emit_walls(g, fr, fring, lay.walls, clear, z, z_top, plaster))
		for lay in layouts:
			for room in lay.rooms:
				if room.get("open", false):
					furn.blocked.append(room.rect)   # keep crossings clear
		for lay in layouts:
			for room in lay.rooms:
				furn.room(String(room.role), room.rect, z, int(room.front), z_top - z)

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
			var e := s0 + dir * ls
			var u0 := z
			var u1 := z + storey - 0.3
			g.quad(Vector3(s0.x, u0, s0.y), Vector3(s0.x + across.x * w, u0, s0.y + across.y * w),
				Vector3(e.x + across.x * w, u1, e.y + across.y * w), Vector3(e.x, u1, e.y), (d3 - Vector3.UP).normalized(), STAIR, false)
			var r1 := s0 + dir * (ls - RUN)
			var zr0 := z + 0.02
			var zr1 := z + storey
			g.col.append_array([
				Vector3(s0.x, zr0, s0.y), Vector3(r1.x, zr1, r1.y), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w),
				Vector3(s0.x, zr0, s0.y), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w), Vector3(s0.x + across.x * w, zr0, s0.y + across.y * w),
				Vector3(r1.x, zr1, r1.y), Vector3(e.x, zr1, e.y), Vector3(e.x + across.x * w, zr1, e.y + across.y * w),
				Vector3(r1.x, zr1, r1.y), Vector3(e.x + across.x * w, zr1, e.y + across.y * w), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w)])

	# ---- front steps when a door is above the ground outside
	for d in doors:
		var step_up := floor0 - float(d.ground)
		if step_up <= 0.06:
			continue
		var e: Vector2 = d.e
		var out: Vector2 = -(d.in as Vector2)
		var c: Vector2 = d.c
		var half := 0.8
		var length := clampf(step_up / 0.45, 0.6, 5.0)
		var n := maxi(1, ceili(step_up / 0.18))
		for st in n:
			var d0 := length * st / n
			var zt := floor0 - step_up * st / n
			var p := c + out * d0
			g.block(PackedVector2Array([p - e * half, p + out * (length - d0) - e * half,
				p + out * (length - d0) + e * half, p + e * half]), float(d.ground) - 0.3, zt, STEP_STONE)
		var far := c + out * length
		var zg := float(d.ground) - 0.05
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
