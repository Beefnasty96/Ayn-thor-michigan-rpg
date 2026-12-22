class_name RideSurface
extends RefCounted
## What wheels roll on. Roads are drawn a little above the terrain and have no collision
## of their own, so vehicles ask here for the height of the road, sidewalk or bridge deck
## under a point. Also knows where the water is.
##
## build() runs on the tile worker threads; sample() is a cheap lookup per wheel.

const CELL := 16.0
const MARGIN := 3.2          ## how far past the road edge sidewalks and ramps reach
const RAMP := 0.45           ## a road or curb edge is eased over this many meters

## Per segment values, STRIDE floats each: ax ay bx by az bz half lift edge along0,
## and for sidewalks from to (meters along the road) left right (1 where there is one)
const STRIDE := 14
const EDGE_NONE := 0.0
const EDGE_SIDEWALK := 1.0
const EDGE_SHOULDER := 2.0
const EDGE_BRIDGE := 3.0


static func build(t: Dictionary) -> Dictionary:
	var vec: Dictionary = t.vec
	var seg := PackedFloat32Array()
	var grid := {}
	for rd in vec.get("roads", []):
		var cls: String = rd.c
		var p: Array = rd.p
		if cls.begins_with("water_") or p.size() < 6:
			continue
		var style: Array = MapTileBuilder.ROAD_STYLE.get(cls, [Color.BLACK, 0.0, 0.017])
		var half: float = rd.w * 0.5
		var cnt := p.size() / 3
		var walk := [0.0, 0.0, 0.0, 0.0]
		var edge := EDGE_NONE
		if rd.has("br"):
			edge = EDGE_BRIDGE
		elif rd.has("walk"):
			edge = EDGE_SIDEWALK
			walk = [rd.walk.from, rd.walk.to, 1.0 if rd.walk.left else 0.0, 1.0 if rd.walk.right else 0.0]
		elif rd.has("sh"):
			edge = EDGE_SHOULDER
		var along := 0.0
		for q in cnt - 1:
			var a := Vector2(p[q * 3], p[q * 3 + 1])
			var b := Vector2(p[q * 3 + 3], p[q * 3 + 4])
			var length := a.distance_to(b)
			if length < 0.01:
				continue
			var id := seg.size() / STRIDE
			seg.append_array([a.x, a.y, b.x, b.y, p[q * 3 + 2], p[q * 3 + 5], half, style[2], edge, along])
			seg.append_array(walk)
			along += length
			var reach := half + MARGIN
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
		var sloped: bool = wb.has("t3")
		var tri := PackedFloat32Array(wb.t3 if sloped else wb.t)
		var n := 3 if sloped else 2
		var lo := Vector2(INF, INF)
		var up := Vector2(-INF, -INF)
		for q in range(0, tri.size(), n):
			var v := Vector2(tri[q], tri[q + 1])
			lo = lo.min(v)
			up = up.max(v)
		water.append({"box": Rect2(lo, up - lo), "tri": tri, "n": n, "z": 0.0 if sloped else float(wb.z)})
	return {"seg": seg, "grid": grid, "water": water}


## The drivable surface at tile-local (u, v): [height, normal, on_road]. `from_z` is the
## height of the wheel asking, which decides between driving over a bridge and under it.
static func sample(t: Dictionary, ride: Dictionary, u: float, v: float, from_z: float) -> Array:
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
		if d > half + MARGIN:
			continue
		var up := seg[o + 7]
		var edge := seg[o + 8]
		if edge == EDGE_BRIDGE:
			if d <= half + 0.2:
				var c := a + ab * f
				var z := maxf(lerpf(seg[o + 4], seg[o + 5], f), MapTileBuilder.height_at(t, c.x, c.y)) + up
				if from_z > z - 0.9 and z > deck:
					deck = z
					on_road = true
			continue
		var over := d - half
		if over <= 0.0:
			lift = maxf(lift, up)
			on_road = true
			continue
		if edge == EDGE_SIDEWALK:
			var along := seg[o + 9] + ab.length() * f
			var from := seg[o + 10]
			var to := seg[o + 11]
			var left := (here - a).dot(Vector2(-ab.y, ab.x)) > 0.0
			if along > from and along < to and seg[o + (12 if left else 13)] > 0.5:
				# Up the curb, along the slab, then down the grass to the lawn. The slab comes
				# down to the street at its ends (but not at a bridge, where it goes on).
				var ramp := MapTileBuilder.CURB_RAMP
				var w := MapTileBuilder.SIDEWALK_W
				var full := minf(1.0, (to - along) / ramp)
				if from > 0.0:
					full = minf(full, (along - from) / ramp)
				var slab := up + MapTileBuilder.CURB_H * full
				if over < 0.15:
					slab = lerpf(up, slab, over / 0.15)
				elif over > w:
					slab *= 1.0 - minf((over - w) / MapTileBuilder.VERGE_W, 1.0)
				lift = maxf(lift, slab)
				continue
		var reach := MapTileBuilder.SHOULDER_W if edge == EDGE_SHOULDER else RAMP
		lift = maxf(lift, up * (1.0 - minf(over / reach, 1.0)))
	if deck > ground + lift:
		return [deck, Vector3.UP, true]
	return [ground + lift, normal, on_road]


## Water level at tile-local (u, v), or NAN on dry land.
static func water_at(ride: Dictionary, u: float, v: float) -> float:
	var p := Vector2(u, v)
	for wb: Dictionary in ride.water:
		if not wb.box.has_point(p):
			continue
		var tri: PackedFloat32Array = wb.tri
		var n: int = wb.n
		for q in range(0, tri.size(), n * 3):
			var a := Vector2(tri[q], tri[q + 1])
			var b := Vector2(tri[q + n], tri[q + n + 1])
			var c := Vector2(tri[q + n * 2], tri[q + n * 2 + 1])
			if Geometry2D.point_is_inside_triangle(p, a, b, c):
				if n == 2:
					return wb.z
				return (tri[q + 2] + tri[q + 5] + tri[q + 8]) / 3.0
	return NAN
