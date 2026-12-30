class_name RideSurface
extends RefCounted
## What wheels roll on. Roads are drawn a little above the terrain and have no collision
## of their own, so vehicles ask here for the height of the road, sidewalk or bridge deck
## under a point. Also knows where the water is.
##
## build() runs on the tile worker threads; sample() is a cheap lookup per wheel.

const CELL := 16.0
const MARGIN := 1.4          ## how far past the road edge shoulders reach
const WATER_CELL := 32.0
const WATERS := ["g", "l", "p", "r"]      ## Great Lake, lake, pond, river
const RAMP := 0.45           ## a road or curb edge is eased over this many meters

## Per segment values, STRIDE floats each: ax ay bx by az bz half lift edge, and of a bridge how far its deck
## reaches to the left and right (its sidewalks if that is more than 1 m past the road)
const STRIDE := 11
const EDGE_NONE := 0.0
const EDGE_SHOULDER := 2.0
const EDGE_BRIDGE := 3.0

static var _native: Object           ## NativeSurface, see sample()


## `edges`: the curbs and sidewalks, StreetEdges.plan().
static func build(t: Dictionary, edges: Dictionary) -> Dictionary:
	var vec: Dictionary = t.vec
	var seg := PackedFloat32Array()
	var ways := PackedStringArray()          # what each piece is made of, see Footing
	var grid := {}
	# Overlooks beside the wooden walks are short wide bridges.
	var bays: Array = t.get("walks", {}).get("bays", []).map(func(b: Dictionary) -> Dictionary:
		var mid: Vector2 = b.p + b.out * b.size.y * 0.5
		var a: Vector2 = mid - b.way * b.size.x * 0.5
		var c: Vector2 = mid + b.way * b.size.x * 0.5
		var d: float = b.slope * b.size.x * 0.5
		return {"c": "path", "w": b.size.y, "br": 1, "p": [a.x, a.y, b.z - d, c.x, c.y, b.z + d]})
	for rd in vec.get("roads", []) + bays:
		var cls: String = rd.c
		var p: Array = rd.p
		if cls.begins_with("water_") or p.size() < 6:
			continue
		var style: Array = MapTileBuilder.ROAD_STYLE.get(cls, [Color.BLACK, 0.0, 0.017])
		var half: float = rd.w * 0.5
		var line := BridgeEnds.line_of(rd) if rd.has("br") else {}
		var cnt := p.size() / 3 if line.is_empty() else int(line.pts.size())
		var edge := EDGE_NONE
		if rd.has("br"):
			edge = EDGE_BRIDGE
		elif rd.has("sh"):
			edge = EDGE_SHOULDER
		for q in cnt - 1:
			var a: Vector2 = Vector2(p[q * 3], p[q * 3 + 1]) if line.is_empty() else line.pts[q]
			var b: Vector2 = Vector2(p[q * 3 + 3], p[q * 3 + 4]) if line.is_empty() else line.pts[q + 1]
			var length := a.distance_to(b)
			if length < 0.01:
				continue
			var id := seg.size() / STRIDE
			var reach := half + MARGIN
			ways.append(Footing.of_road(rd))
			if line.is_empty():
				seg.append_array([a.x, a.y, b.x, b.y, p[q * 3 + 2], p[q * 3 + 5], half, style[2], edge, half, half])
			else:
				var left := minf(line.el[q], line.el[q + 1])
				var right := minf(line.er[q], line.er[q + 1])
				seg.append_array([a.x, a.y, b.x, b.y, line.z[q], line.z[q + 1], half, style[2], edge, left, right])
				reach = maxf(reach, maxf(left, right))
			var steps := maxi(1, int(ceil(length / CELL)))
			for k in steps:
				var s0 := a.lerp(b, float(k) / steps)
				var s1 := a.lerp(b, float(k + 1) / steps)
				var lo := s0.min(s1) - Vector2(reach, reach)
				var up := s0.max(s1) + Vector2(reach, reach)
				for cy in range(floori(lo.y / CELL), floori(up.y / CELL) + 1):
					for cx in range(floori(lo.x / CELL), floori(up.x / CELL) + 1):
						var key := Vector2i(cx, cy)
						if not grid.has(key):
							grid[key] = {}
						grid[key][id] = true
	for key in grid:
		grid[key] = PackedInt32Array(grid[key].keys())
	var water := []
	for wb in vec.get("water", []):
		# Triangles as rows of [u, v, level, current east, current south].
		var tri := PackedFloat32Array()
		if wb.has("v"):
			for k: int in wb.i:
				for e in 5:
					tri.append(wb.v[k * 5 + e])
		elif wb.has("t3"):
			for q in range(0, wb.t3.size(), 3):
				tri.append_array([wb.t3[q], wb.t3[q + 1], wb.t3[q + 2], 0.0, 0.0])
		else:
			for q in range(0, wb.t.size(), 2):
				tri.append_array([wb.t[q], wb.t[q + 1], wb.z, 0.0, 0.0])
		var lo := Vector2(INF, INF)
		var up := Vector2(-INF, -INF)
		for q in range(0, tri.size(), 5):
			var v := Vector2(tri[q], tri[q + 1])
			lo = lo.min(v)
			up = up.max(v)
		water.append({"box": Rect2(lo, up - lo), "tri": tri, "cells": _water_cells(tri), "k": wb.get("k", "l")})
	return {"seg": seg, "grid": grid, "water": water, "edges": edges, "ways": ways}


## The drivable surface at tile-local (u, v): [height, normal, on_road]. `from_z` is the
## height of the wheel asking, which decides between driving over a bridge and under it.
## TWIN: native/src/surface.cpp does the same in C++ where that library is there (Native.on). Whoever changes sample_script(),
## MapTileBuilder.raw_height_at, StreetParking.lift_at or StreetEdges._look changes that too; `--zombies=twin` compares them.
static func sample(t: Dictionary, ride: Dictionary, u: float, v: float, from_z: float) -> Array:
	if _native == null and Native.on:
		_native = ClassDB.instantiate(&"NativeSurface")
	if _native != null and not t.has("holes"):       # (a stadium's bowl: the script knows it)
		return _native.sample(t, ride, u, v, from_z)
	return sample_script(t, ride, u, v, from_z)


static func sample_script(t: Dictionary, ride: Dictionary, u: float, v: float, from_z: float) -> Array:
	var ground := MapTileBuilder.height_at(t, u, v)
	var e := 0.4
	var gx := MapTileBuilder.height_at(t, u + e, v) - MapTileBuilder.height_at(t, u - e, v)
	var gz := MapTileBuilder.height_at(t, u, v + e) - MapTileBuilder.height_at(t, u, v - e)
	var normal := Vector3(-gx, 2.0 * e, -gz).normalized()
	var lift := 0.0
	var deck := -INF
	var on_road := false
	var seg: PackedFloat32Array = ride.seg
	var here := Vector2(u, v)
	for id: int in ride.grid.get(Vector2i(floori(u / CELL), floori(v / CELL)), PackedInt32Array()):
		var o := id * STRIDE
		var a := Vector2(seg[o], seg[o + 1])
		var ab := Vector2(seg[o + 2], seg[o + 3]) - a
		var f := clampf((here - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := here.distance_to(a + ab * f)
		var half := seg[o + 6]
		var up := seg[o + 7]
		var edge := seg[o + 8]
		if edge == EDGE_BRIDGE:
			var wide := seg[o + 10] if ab.cross(here - a) > 0.0 else seg[o + 9]
			var aside := absf(ab.cross(here - a)) / ab.length()
			if aside <= maxf(half + 0.2, wide):
				# Only the piece one is on (a little more, for bends), or a steep deck would go up in steps.
				var on := (here - a).dot(ab) / ab.length_squared()
				if maxf(-on, on - 1.0) * ab.length() > 0.8:
					continue
				var z := lerpf(seg[o + 4], seg[o + 5], on) + up
				if aside > half and wide > half + 1.0:
					z += MapTileBuilder.CURB_H * minf((aside - half) / RAMP, 1.0)
				if from_z > z - 0.9 and z > deck:
					deck = z
					on_road = on_road or aside <= half + 0.2
			continue
		if d > half + MARGIN:
			continue
		var over := d - half
		if over <= 0.0:
			lift = maxf(lift, up)
			on_road = true
			continue
		var reach := MapTileBuilder.SHOULDER_W if edge == EDGE_SHOULDER else RAMP
		lift = maxf(lift, up * (1.0 - minf(over / reach, 1.0)))
	var bay := StreetParking.lift_at(ride.edges, here)
	if bay >= 0.0:                       # (A path that crosses one ends at its curb.)
		lift = bay
		on_road = true
	# Paths too lie on the raised ground behind a curb.
	lift = maxf(lift, StreetEdges.lift_at(ride.edges, here, 0.15))
	if deck > ground + lift:
		return [deck, Vector3.UP, on_road]
	return [ground + lift, normal, on_road]


## Is tile-local p on a street, or on the sidewalk beside it? Quicker than sample().
static func on_road(ride: Dictionary, p: Vector2, beside := 1.6) -> bool:
	var seg: PackedFloat32Array = ride.seg
	for id: int in ride.grid.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), PackedInt32Array()):
		var o := id * STRIDE
		if seg[o + 8] == EDGE_BRIDGE:
			continue
		if Geometry2D.get_closest_point_to_segment(p, Vector2(seg[o], seg[o + 1]), Vector2(seg[o + 2], seg[o + 3])).distance_to(p) < seg[o + 6] + beside:
			return true
	return false


## Which triangles touch each WATER_CELL of a body of water: some rivers and lakes have hundreds.
static func _water_cells(tri: PackedFloat32Array) -> Dictionary:
	var cells := {}
	for q in range(0, tri.size(), 15):
		var a := Vector2(tri[q], tri[q + 1])
		var b := Vector2(tri[q + 5], tri[q + 6])
		var c := Vector2(tri[q + 10], tri[q + 11])
		var lo := (a.min(b).min(c) / WATER_CELL).floor()
		var up := (a.max(b).max(c) / WATER_CELL).floor()
		for y in range(int(lo.y), int(up.y) + 1):
			for x in range(int(lo.x), int(up.x) + 1):
				var key := Vector2i(x, y)
				if cells.has(key):
					(cells[key] as Array).append(q)
				else:
					cells[key] = [q]
	return cells


## Water at tile-local (u, v): [level, current east, current south, kind (WATERS)], or [] on dry land.
static func water_at(ride: Dictionary, u: float, v: float) -> PackedFloat32Array:
	var p := Vector2(u, v)
	var key := Vector2i((p / WATER_CELL).floor())
	for wb: Dictionary in ride.water:
		if not wb.box.has_point(p):
			continue
		var tri: PackedFloat32Array = wb.tri
		for q: int in wb.cells.get(key, []):
			var a := Vector2(tri[q], tri[q + 1])
			var b := Vector2(tri[q + 5], tri[q + 6])
			var c := Vector2(tri[q + 10], tri[q + 11])
			if Geometry2D.point_is_inside_triangle(p, a, b, c):
				# In between its corners, as it is drawn.
				var whole := (b - a).cross(c - a)
				var fb := (p - a).cross(c - a) / whole if absf(whole) > 1e-6 else 0.0
				var fc := (b - a).cross(p - a) / whole if absf(whole) > 1e-6 else 0.0
				var out := PackedFloat32Array()
				for e in range(2, 5):
					out.append(tri[q + e] * (1.0 - fb - fc) + tri[q + 5 + e] * fb + tri[q + 10 + e] * fc)
				out.append(maxi(WATERS.find(wb.k), 0))
				return out
	return PackedFloat32Array()
