class_name StreetEdges
extends RefCounted
## Curbs and sidewalks of a tile. The streets cut the land into blocks; along the edge of every block that
## lies at a town street runs a curb with a gutter, round at the corners. Behind it the ground is as high
## as the curb: a strip of lawn (pavement downtown), the sidewalk, and grass falling back to the yard.
##   * Which streets: where StreetData says that it is a town.
##   * Sidewalks that are on the map stay where they are, and the raised ground reaches past them. Where
##     there are none, they are made, except in loose suburbs, on medians and at building fronts without room.
##   * Downtown it steps back for parking spots where the pavement is wide (StreetParking).
##   * The curb comes down where driveways and alleys meet the street, and in ramps where a path crosses it.
##     The driveway of a house has an apron there, wider at the street, and the sidewalk goes on level across it.
## plan() works it out, draw() makes the meshes, lift_at() is the height for wheels and feet.
## Blocks and heights are the same seen from both sides of a tile's edge. Safe on worker threads.

const TILE := 1000.0
const RIM := MapCatalog.RIM
const CURBS := 0.80                  ## how much of a town (StreetData.Town) it takes for curbs,
const DOWNTOWN := 1.5                ## and for squares in front of buildings,
const WALKS := 1.05                  ## and for sidewalks that aren't on the map
const STREETS := ["trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street"]
const BUSY := ["trunk", "primary", "secondary", "tertiary"]
const PATHS := ["footway", "sidewalk", "crosswalk", "cycleway", "path", "pedestrian", "steps", "bridleway"]

const HIGH := 0.13                   ## of a curb above the street
const STONE := 0.16                  ## its width
const GUTTER := 0.42
const LAWN := 1.75                   ## between the curb and a sidewalk
const WALK := 1.5
const FRONT := 3.4                   ## paved from the curb on, downtown
const BACK := 1.3                    ## the grass behind falls to the level of the yard over this distance
const RISE := 1.5                    ## a curb ramp is this long
const RADIUS := 5.0                  ## of the curb at a corner
const SQUARE := 10.0                 ## the pavement at a corner downtown is one piece up to this far along the curbs
const PLAZA := 20.0                  ## downtown it is paved to the fronts of buildings up to this far from the curb
const PIECES := 4                    ## meshes are cut into 4 x 4 pieces per tile

const PATH_TOP := 0.2                ## path_line() measures heights against this
const GUTTER_COLOR := Color(0.585, 0.58, 0.56, 0.0)
const CURB_COLOR := Color(0.70, 0.69, 0.66, 0.0)
const SQUARES := 0.02                ## as alpha: joints both ways, not only across
const WALK_COLOR := Color(0.64, 0.63, 0.60, 0.0)

## Per piece of curb in `seg`, STRIDE floats each: ax ay bx by, how deep the raised ground is at a and b,
## curb height at a and b (0 to 1), height behind the ramp at a and b, height of the street, slope behind (1) or not,
## paved right to the curb (1) or not, sidewalk: 1 made here, 2 on the map, 0 none
const STRIDE := 14
const CELL := 8.0
const OUT := 2.0
const FLARE := 0.8                   ## the apron of a driveway is this much wider at the curb, on both sides
const APRON := [Color(0.655, 0.64, 0.605), Color(0.60, 0.59, 0.565), Color(0.68, 0.655, 0.61)]


# ------------------------------------------------------------------ the plan

## {"runs", "patches", "islands", "seg", "grid", "town", "blocks", "lanes"}, see below, and the parking bays:
## {"bays", "parking"}, see StreetParking.
static func plan(t: Dictionary, occ: Dictionary) -> Dictionary:
	var town := StreetData.town(t.i, t.j)
	var out := {"runs": [], "patches": [], "islands": [], "medians": [], "seg": PackedFloat32Array(), "grid": {}, "town": town,
		"blocks": [], "lines": [], "squares": [], "on": {}, "bays": [], "parking": []}
	if t.get("open_water", false):
		return out
	var lines := _lines(t)
	out.lines = lines
	if town.most < 0.5:
		return out
	var streets := lines.filter(func(l): return l.street)
	out.blocks = _blocks(lines)
	for l: Dictionary in streets:
		if l.has("shapes"):
			l["box"] = _box(l.pts).grow(l.half)
	var near := _segment_grid(streets)
	var inside := Rect2(0, 0, TILE, TILE)
	for block: PackedVector2Array in out.blocks:
		if _box(block).grow(2.0).intersects(inside):
			_outline(out, t, block, streets, near)
	var edges := _run_grid(out.runs)
	_cut(out.runs, edges, lines)
	var walks := _walk_cells(lines)
	var poles := PackedVector2Array()
	var lanes := lines.filter(func(l): return l.lane and not l.bridge)
	for rd: Dictionary in t.vec.get("roads", []):
		if rd.has("br") and rd.p.size() >= 6:
			var deck := BridgeEnds.line_of(rd)
			var wide := float(rd.w) * 0.5
			for q in deck.pts.size():
				wide = maxf(wide, maxf(deck.el[q], deck.er[q]))
			lanes.append({"pts": deck.pts, "half": wide, "bridge": true})
	for l: Dictionary in lanes:
		l["around"] = _box(l.pts).grow(l.half)
	var signs := StreetSigns.read(t.i, t.j)
	for post: Dictionary in signs.posts:
		poles.append(post.at)
	for set_: Dictionary in signs.lights:
		poles.append_array(set_.poles)
	for run: Dictionary in out.runs:
		_dress(run, t, town, walks, occ, poles, lanes, out.bays)
		if not run.bays.is_empty():
			StreetParking.lay_out(out, run, _along.bind(run))
	if not out.bays.is_empty():
		for run: Dictionary in out.runs:
			run["box"] = _box(run.at.p)
		StreetParking.clear(out)
	for run: Dictionary in out.runs:
		if not run.median and run.fill == 0.0:
			_squares(out, run, occ)
	_index(out)
	return out


## The roads, paths and railways in and around the tile: {"c", "half", "pts", "raw" (all points), "street":
## does it part blocks, "bridge", "sw", "ow", "lift"}.
static func _lines(t: Dictionary) -> Array:
	var out := []
	for own in [true, false]:
		for rd: Dictionary in t.vec.get("roads", []) if own else t.get("around", {}).get("roads", []):
			var cls: String = rd.c
			if cls.begins_with("water_"):
				continue
			var raw := PackedVector2Array()
			if own:
				var p: Array = rd.p
				for q in range(0, p.size(), 3):
					raw.append(Vector2(p[q], p[q + 1]))
			else:
				raw = rd.pts
			if raw.size() < 2:
				continue
			var style: Array = MapTileBuilder.ROAD_STYLE.get(cls, [Color(0.28, 0.28, 0.29), 0.0, 0.017])
			var line := {"c": cls, "half": float(rd.w) * 0.5, "raw": raw, "pts": raw, "street": cls in STREETS or cls == "motorway",
				"bridge": rd.has("br"), "sw": rd.has("sw"), "ow": int(rd.get("ow", 0)), "link": rd.has("lk"), "lane": not cls in PATHS,
				"lift": MapTileBuilder.road_lift(rd, style), "color": style[0], "way": rd if own else null}
			if not line.bridge:
				line.pts = GroundDrape.simplify(raw, 0.06)
				out.append(line)
			elif line.street:
				# Only its ends count down here, so that no curb runs across the way onto the bridge.
				for ends in 2:
					var end := line.duplicate()
					var a := raw[0] if ends == 0 else raw[raw.size() - 1]
					var b := raw[1] if ends == 0 else raw[raw.size() - 2]
					end.pts = PackedVector2Array([a, a + (b - a).normalized() * 4.0])
					end.raw = end.pts
					out.append(end)
	return out


static func _box(pts: PackedVector2Array) -> Rect2:
	var lo := pts[0]
	var up := pts[0]
	for p in pts:
		lo = lo.min(p)
		up = up.max(p)
	return Rect2(lo, up - lo)


## The land between the streets, as polygons. The tile and its rim are cut up road by road, going along
## the streets from the outside in, so that every cut goes on from an earlier one and no holes come up.
static func _blocks(lines: Array) -> Array:
	var whole := Rect2(0, 0, TILE, TILE).grow(RIM)
	var at := {}                     # place -> lines through it
	var use := []
	for l: Dictionary in lines:
		if not l.lane or l.c == "rail" or l.c == "track":
			continue
		var id := use.size()
		use.append(l)
		for p: Vector2 in l.raw:
			var key := Vector2i((p * 100.0).round())
			if not at.has(key):
				at[key] = PackedInt32Array()
			at[key].append(id)
	# Streets that stop between the tile and the rim (the next tile isn't there yet) go on straight.
	var inner := Rect2(0, 0, TILE, TILE)
	var order := []
	var from := {}                   # line -> the one it was reached from
	for id in use.size():
		var l: Dictionary = use[id]
		if not l.street or l.bridge:
			continue
		for e in 2:
			var end: Vector2 = l.raw[0] if e == 0 else l.raw[l.raw.size() - 1]
			if not inner.has_point(end) and whole.has_point(end) and at[Vector2i((end * 100.0).round())].size() < 2:
				var way: Vector2 = (end - (l.raw[1] if e == 0 else l.raw[l.raw.size() - 2])).normalized()
				var pts: PackedVector2Array = l.pts.duplicate()
				if e == 0:
					pts.insert(0, end + way * (RIM * 3.0))
				else:
					pts.append(end + way * (RIM * 3.0))
				l.pts = pts
		for p: Vector2 in l.pts:
			if not whole.has_point(p):
				order.append(id)
				from[id] = -1
				break
	# Along the streets first, then over driveways to streets that have no other way out.
	for lanes in [false, true]:
		var queue := range(order.size()) if not lanes else from.keys()
		var ids: Array = order.duplicate() if not lanes else queue
		var k := 0
		while k < ids.size():
			var l: Dictionary = use[ids[k]]
			for p: Vector2 in l.raw:
				for id: int in at[Vector2i((p * 100.0).round())]:
					if from.has(id) or (not lanes and not use[id].street):
						continue
					from[id] = ids[k]
					ids.append(id)
					if use[id].street:
						if lanes:
							var back := []
							var b: int = from[id]
							while b >= 0 and not use[b].street and not b in order:
								back.push_front(b)
								b = from[b]
							order.append_array(back)
						order.append(id)
			k += 1
	var pieces := [_corners(whole)]
	var boxes := [whole]
	for id: int in order:
		use[id]["shapes"] = _road_shapes(use[id].pts, use[id].half)
		for cut in use[id].shapes:
			var box := _box(cut)
			for k in range(pieces.size() - 1, -1, -1):
				if not (boxes[k] as Rect2).intersects(box):
					continue
				var parts := Geometry2D.clip_polygons(pieces[k], cut)
				if parts.any(func(p): return Geometry2D.is_polygon_clockwise(p)):
					continue                                 # it would leave a hole
				pieces.remove_at(k)
				boxes.remove_at(k)
				for p in parts:
					if absf(InteriorBuilder._signed_area(p)) > 2.0:
						pieces.append(p)
						boxes.append(_box(p))
	return pieces


static func _corners(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The area a road covers. A road that closes a circle comes in two halves.
static func _road_shapes(pts: PackedVector2Array, half: float) -> Array:
	var shape := Geometry2D.offset_polyline(pts, half, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	if shape.size() <= 1 or pts.size() < 3:
		return shape
	var m := pts.size() / 2
	return _road_shapes(pts.slice(0, m + 1), half) + _road_shapes(pts.slice(m), half)


## Street segments by 16 m cell: cell -> [street, point, street, point, ...].
static func _segment_grid(streets: Array) -> Dictionary:
	var grid := {}
	for k in streets.size():
		var l: Dictionary = streets[k]
		var pts: PackedVector2Array = l.pts
		for q in pts.size() - 1:
			var steps := maxi(1, ceili(pts[q].distance_to(pts[q + 1]) / 12.0))
			var last := Vector2i(1 << 30, 0)
			for e in steps + 1:
				var c := pts[q].lerp(pts[q + 1], float(e) / steps)
				var r: float = l.half + 1.0
				for y in range(floori((c.y - r) / 16.0), floori((c.y + r) / 16.0) + 1):
					for x in range(floori((c.x - r) / 16.0), floori((c.x + r) / 16.0) + 1):
						var key := Vector2i(x, y)
						if key == last:
							continue
						last = key
						if not grid.has(key):
							grid[key] = PackedInt32Array()
						var list: PackedInt32Array = grid[key]
						if list.size() >= 2 and list[list.size() - 2] == k and list[list.size() - 1] == q:
							continue
						list.append(k)
						list.append(q)
						grid[key] = list
	return grid


## The street whose edge p lies on, or -1.
static func _street_at(p: Vector2, streets: Array, near: Dictionary) -> int:
	var best := -1
	var best_d := 0.45
	var list: PackedInt32Array = near.get(Vector2i((p / 16.0).floor()), PackedInt32Array())
	for e in range(0, list.size(), 2):
		var l: Dictionary = streets[list[e]]
		var a: Vector2 = l.pts[list[e + 1]]
		var b: Vector2 = l.pts[list[e + 1] + 1]
		var d := absf(Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) - float(l.half))
		if d < best_d:
			best_d = d
			best = list[e]
	return best


static func _curbed(l: Dictionary, p: Vector2, town: StreetData.Town) -> bool:
	if l.bridge or l.link or not l.c in STREETS:
		return false
	return town.at(p) >= (CURBS if not l.sw else 0.5)


## Follows the edge of a block: rounds its corners and collects the stretches that get a curb.
## A run: {"pts" (the block is to their right on the map), "street": per piece, "corner": per piece, "go": per piece, does
## the traffic beside it go the same way, "closed", "median", "bays": parking,
## "keep": [curb goes on over a bridge at the start, at the end], "fill": meters across, for small islands}.
static func _outline(out: Dictionary, t: Dictionary, block: PackedVector2Array, streets: Array, near: Dictionary) -> void:
	var town: StreetData.Town = out.town
	var ring := PackedVector2Array()
	for p in block:
		if ring.is_empty() or ring[ring.size() - 1].distance_squared_to(p) > 0.0025:
			ring.append(p)
	while ring.size() > 3 and ring[0].distance_squared_to(ring[ring.size() - 1]) < 0.0025:
		ring.remove_at(ring.size() - 1)
	if ring.size() < 3:
		return
	var area := InteriorBuilder._signed_area(ring)
	if area < 0.0:
		ring.reverse()
		area = -area
	var cnt := ring.size()
	var street := PackedInt32Array()
	var any := false
	var around := 0.0
	var length := PackedFloat32Array()
	for q in cnt:
		var a := ring[q]
		var b := ring[(q + 1) % cnt]
		length.append(a.distance_to(b))
		around += length[q]
		var s := _street_at((a + b) * 0.5, streets, near)
		street.append(s)
		any = any or (s >= 0 and _curbed(streets[s], (a + b) * 0.5, town))
	if not any:
		return
	var across := 2.0 * area / around
	if across < 0.35:
		return
	# Corners: a curve from `cut` meters before to `cut` meters after each.
	var cut := PackedFloat32Array()
	var turn := PackedFloat32Array()
	cut.resize(cnt)
	turn.resize(cnt)
	for q in cnt:
		var d0 := ring[q] - ring[(q - 1 + cnt) % cnt]
		var d1 := ring[(q + 1) % cnt] - ring[q]
		turn[q] = d0.angle_to(d1)
		if turn[q] > 0.6 and street[q] >= 0 and street[(q - 1 + cnt) % cnt] >= 0 \
				and not streets[street[q]].bridge and not streets[street[(q - 1 + cnt) % cnt]].bridge:
			var k := tan((PI - turn[q]) * 0.5)
			cut[q] = minf(minf(RADIUS, 7.0 * k) / maxf(k, 0.05), across * 1.2)
	var pts := PackedVector2Array()
	var side := PackedInt32Array()       # the street beside the piece from here to the next point
	var corner := PackedByteArray()
	var used := PackedFloat32Array()     # how much of each edge its corners take
	used.resize(cnt)
	for q in cnt:
		used[q] = minf(1.0, 0.94 * length[q] / maxf(cut[q] + cut[(q + 1) % cnt], 1e-4))
	for q in cnt:
		var prev := (q - 1 + cnt) % cnt
		if cut[q] <= 0.0:
			pts.append(ring[q])
			side.append(street[q])
			corner.append(0)
		else:
			var c := ring[q]
			var r := cut[q] * minf(used[prev], used[q])
			if r > 0.3:
				var a := c + (ring[prev] - c).normalized() * r
				var b := c + (ring[(q + 1) % cnt] - c).normalized() * r
				var n := clampi(ceili(turn[q] / 0.32), 2, 7)
				var bend := PackedVector2Array()
				for e in n + 1:
					var f := float(e) / n
					bend.append(a.lerp(c, f).lerp(c.lerp(b, f), f))
				for e in n + 1:
					pts.append(bend[e])
					side.append(street[q] if e * 2 >= n else street[prev])
					corner.append(1 if e < n else 0)
				if Rect2(-9, -9, TILE + 18, TILE + 18).has_point(c):
					var wide := street[prev] if streets[street[prev]].half > streets[street[q]].half else street[q]
					out.patches.append({"c": c, "bend": bend, "lift": minf(streets[street[prev]].lift, streets[street[q]].lift), "color": streets[wide].color})
			else:
				pts.append(c)
				side.append(street[q])
				corner.append(0)
	# Long pieces in parts, as a town ends somewhere along them.
	var fine := PackedVector2Array()
	var fine_side := PackedInt32Array()
	var fine_corner := PackedByteArray()
	var fine_go := PackedByteArray()
	var curb := PackedByteArray()
	cnt = pts.size()
	var left := 0
	var right := 0
	for q in cnt:
		var a := pts[q]
		var b := pts[(q + 1) % cnt]
		var steps := maxi(1, ceili(a.distance_to(b) / 24.0))
		var s := side[q]
		var go := 1
		if s >= 0 and streets[s].ow != 0:
			# Is the block to the left of the traffic?
			var way := _way_at((a + b) * 0.5, streets[s])
			if way.dot(b - a) * streets[s].ow < 0.0:
				left += steps
				go = 0
			else:
				right += steps
		elif s >= 0:
			right += steps
		for e in steps:
			fine.append(a.lerp(b, float(e) / steps))
			fine_side.append(s)
			fine_corner.append(corner[q])
			fine_go.append(go)
			curb.append(1 if s >= 0 and _curbed(streets[s], a.lerp(b, (e + 0.5) / steps), town) else 0)
	cnt = fine.size()
	var median := left > right * 6 and across < 14.0
	var start := curb.find(0)
	var closed := start < 0
	var fill := across if closed and across < 3.3 else 0.0
	if closed:
		start = 0
	if fill > 0.0 and Rect2(-20, -20, TILE + 40, TILE + 40).encloses(_box(fine)):
		out.islands.append({"ring": fine, "paved": across < 1.15, "lift": streets[fine_side[0]].lift})
	if median:
		out.medians.append(fine)
	var k := 0
	while k < cnt:
		var q := (start + k) % cnt
		if curb[q] == 0:
			k += 1
			continue
		var run := {"pts": PackedVector2Array(), "street": PackedInt32Array(), "corner": PackedByteArray(), "closed": closed,
			"median": median, "keep": [false, false], "fill": fill, "cuts": [], "lift": PackedFloat32Array(), "class": [], "go": PackedByteArray(),
			"bays": []}
		var before := fine_side[(q - 1 + cnt) % cnt]
		run.keep[0] = before >= 0 and streets[before].bridge and streets[before].sw
		var total := 0.0
		while k < cnt and curb[(start + k) % cnt] == 1:
			q = (start + k) % cnt
			run.pts.append(fine[q])
			run.street.append(fine_side[q])
			run.corner.append(fine_corner[q])
			run.go.append(fine_go[q])
			run.lift.append(streets[fine_side[q]].lift)
			run.class.append(streets[fine_side[q]].c)
			run["color"] = streets[fine_side[q]].color
			total += fine[q].distance_to(fine[(q + 1) % cnt])
			k += 1
		q = (start + k) % cnt
		run.pts.append(fine[q])
		var after := fine_side[q]
		run.keep[1] = not closed and after >= 0 and streets[after].bridge and streets[after].sw
		if total > (1.5 if closed else 6.0) and _box(run.pts).grow(1.0).intersects(Rect2(0, 0, TILE, TILE)):
			out.runs.append(run)


static func _way_at(p: Vector2, l: Dictionary) -> Vector2:
	var best := INF
	var way := Vector2.ZERO
	var pts: PackedVector2Array = l.pts
	for q in pts.size() - 1:
		var d := Geometry2D.get_closest_point_to_segment(p, pts[q], pts[q + 1]).distance_squared_to(p)
		if d < best:
			best = d
			way = pts[q + 1] - pts[q]
	return way


## Pieces of curb by 8 m cell: cell -> [run, piece, ...].
static func _run_grid(runs: Array) -> Dictionary:
	var grid := {}
	for k in runs.size():
		var run: Dictionary = runs[k]
		var pts: PackedVector2Array = run.pts
		var along := PackedFloat32Array([0.0])
		for q in pts.size() - 1:
			along.append(along[q] + pts[q].distance_to(pts[q + 1]))
			_mark(grid, pts[q], pts[q + 1], 0.0, [k, q])
		run["along"] = along
	return grid


## Enters `what` in the cells that a line from a to b (`wide` to its sides) goes through.
static func _mark(grid: Dictionary, a: Vector2, b: Vector2, wide: float, what: Array) -> void:
	var steps := maxi(1, ceili(a.distance_to(b) / 4.0))
	var done := {}
	for e in steps:
		var p0 := a.lerp(b, float(e) / steps)
		var p1 := a.lerp(b, float(e + 1) / steps)
		var lo := (p0.min(p1) - Vector2(wide, wide)) / CELL
		var up := (p0.max(p1) + Vector2(wide, wide)) / CELL
		for y in range(floori(lo.y), floori(up.y) + 1):
			for x in range(floori(lo.x), floori(up.x) + 1):
				var key := Vector2i(x, y)
				if done.has(key):
					continue
				done[key] = true
				if not grid.has(key):
					grid[key] = PackedInt32Array()
				grid[key].append_array(what)


## Where driveways, alleys, rails and paths cross the curb: run.cuts = [[meters along, half the width,
## length of the ramp beside it, all the way back (true) or only at the curb], ...].
static func _cut(runs: Array, edges: Dictionary, lines: Array) -> void:
	for l: Dictionary in lines:
		if l.street or l.bridge:
			continue
		var pts: PackedVector2Array = l.pts
		for q in pts.size() - 1:
			var a := pts[q]
			var b := pts[q + 1]
			var steps := maxi(1, ceili(a.distance_to(b) / 5.0))
			var last := Vector2i(1 << 30, 0)
			var seen := {}
			for e in steps + 1:
				var key := Vector2i((a.lerp(b, float(e) / steps) / CELL).floor())
				if key == last:
					continue
				last = key
				var list: PackedInt32Array = edges.get(key, PackedInt32Array())
				for x in range(0, list.size(), 2):
					var id := Vector2i(list[x], list[x + 1])
					if seen.has(id):
						continue
					seen[id] = true
					var run: Dictionary = runs[id.x]
					var c: Vector2 = run.pts[id.y]
					var d: Vector2 = run.pts[id.y + 1]
					var hit: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
					if hit == null:
						continue
					var slant := absf((b - a).normalized().cross((d - c).normalized()))
					if slant < 0.3:
						continue
					var s: float = run.along[id.y] + c.distance_to(hit)
					if l.lane:
						var drive: Dictionary = l.way.get("dw", {}) if l.way != null else {}
						if drive.is_empty() or run.median or run.fill > 0.0:
							run.cuts.append([s, l.half / slant + 0.35, 1.2, true])
							continue
						var along := (d - c).normalized()
						var way := (b - a).normalized()
						var into := Vector2(-along.y, along.x)
						if way.dot(into) < 0.0:
							way = -way
						# How the driveway crosses it, for FrontYards too: {"s", "half" along the curb, "cot": how far it goes along
						# it per meter into the block, "p", "n", "lift", "walk": the sidewalk there is 1 made here, 2 on the map,
						# 0 none, "to": where the apron ends, "deep": the raised ground, "hard": all is paved}.
						var info := {"s": s, "half": l.half / slant, "cot": clampf(way.dot(along) / way.dot(into), -1.2, 1.2), "p": hit, "n": into,
							"lift": run.lift[id.y], "walk": 0, "to": 0.0, "deep": 0.0, "hard": false, "look": drive.get("look", 0)}
						run.cuts.append([s, l.half / slant + FLARE, 0.6, true, info])
						drive.cuts.append(info)
					else:
						run.cuts.append([s, clampf(l.half * 0.8, 0.75, 1.6) / slant, 0.9, false])


## Mapped sidewalks and paths as 2 m cells: cell -> direction there.
static func _walk_cells(lines: Array) -> Dictionary:
	var cells := {}
	for l: Dictionary in lines:
		if l.lane or l.bridge or l.c in ["path", "steps", "bridleway"]:
			continue
		var pts: PackedVector2Array = l.pts
		for q in pts.size() - 1:
			var a := pts[q]
			var b := pts[q + 1]
			var cnt := maxi(1, ceili(a.distance_to(b) / 1.5))
			var way := (b - a).normalized()
			for k in cnt:
				cells[Vector2i((a.lerp(b, float(k) / cnt) / 2.0).floor())] = way
	return cells


## Gives a run its stations: places along the curb with everything that changes along it. "s" (meters
## along), "p", "n" (into the block), "deep": the raised ground, "lawn": 0 paved from the curb on,
## else where the sidewalk begins, "walk": is one made here, "low" and "back": heights, see _index.
static func _dress(run: Dictionary, t: Dictionary, town: StreetData.Town, walks: Dictionary, occ: Dictionary, poles: PackedVector2Array,
		lanes: Array, taken: Array) -> void:
	var pts: PackedVector2Array = run.pts
	var along: PackedFloat32Array = run.along
	var total := along[along.size() - 1]
	var closed: bool = run.closed
	if not closed:
		# Where a curb ends, it goes down into the ground.
		if not run.keep[0]:
			run.cuts.append([0.0, 0.0, minf(2.0, total * 0.4), true])
		if not run.keep[1]:
			run.cuts.append([total, 0.0, minf(2.0, total * 0.4), true])
	# First look every few meters: is there a sidewalk on the map, is the ground paved?
	var last := pts.size() - 1
	var normals := PackedVector2Array()
	for q in last:
		var d := (pts[q + 1] - pts[q]).normalized()
		normals.append(Vector2(-d.y, d.x))
	var looks := maxi(2, ceili(total / 5.0))
	var path := PackedFloat32Array()     # how far from the curb the mapped sidewalk is, -1 none
	var paved := PackedByteArray()
	var walk := PackedByteArray()
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var q := 0
	for k in looks:
		var s := (k + 0.5) / looks * total
		while q < last - 1 and along[q + 1] < s:
			q += 1
		var n := normals[q]
		var p := pts[q].lerp(pts[q + 1], (s - along[q]) / maxf(along[q + 1] - along[q], 1e-4))
		var found := -1.0
		if run.fill == 0.0:
			for e in 8:
				var x := 0.6 + e * 1.6
				var way: Vector2 = walks.get(Vector2i(((p + n * x) / 2.0).floor()), Vector2.ZERO)
				if absf(way.dot(n)) < 0.4 and way != Vector2.ZERO:
					found = x
					break
		path.append(found)
		# On side streets the whole front has to be paved, or it is only a driveway or a parking spot.
		var stone := 1
		for x: float in [2.0] if run.class[q] in BUSY else [2.0, 8.0, 13.0]:
			var at := p + n * x
			var code := lc[clampi(int(at.y / TILE * m), 0, m - 1) * m + clampi(int(at.x / TILE * m), 0, m - 1)] & 127
			if code != GroundPaint.ASPHALT and code != GroundPaint.PAVING and not InteriorBuilder._inside_other(occ, at, -1):
				stone = 0
		paved.append(stone if not run.median else 0)
		walk.append(1 if not run.median and run.fill == 0.0 and town.at(p) >= (WALKS if run.class[q] != "living_street" else 9.0) else 0)
		if paved[k] and _before_a_home(t, occ, p, n):
			paved[k] = 0
	var reach := maxi(1, roundi(14.0 * looks / total))
	var mapped_at := PackedFloat32Array()
	var deep := PackedFloat32Array()
	var made := PackedByteArray()
	var hard := PackedByteArray()
	for k in looks:
		var hits := 0
		var most := 0.0
		var stone := 0
		var count := 0
		for e in range(-reach, reach + 1):
			var i := posmod(k + e, looks) if closed else k + e
			if i < 0 or i >= looks:
				continue
			count += 1
			stone += paved[i]
			if path[i] >= 0.0:
				hits += 1
				if absi(e) <= 2:
					most = maxf(most, path[i])
		var mapped := hits > count * 0.4
		var h: bool = stone * 2 > count and run.fill == 0.0
		made.append(1 if walk[k] and not mapped else 0)
		hard.append(1 if h else 0)
		mapped_at.append(most if most < 8.0 and run.fill == 0.0 else 0.0)
		if run.fill > 0.0:
			deep.append(run.fill + 0.6)
		elif most > 0.0:
			deep.append(most + 1.9 if most < 8.0 else 1.7)
		elif made[k]:
			deep.append(FRONT if h else LAWN + WALK)
		else:
			deep.append(1.7)
	var even := deep.duplicate()
	for k in looks:
		var a := posmod(k - 1, looks) if closed else maxi(k - 1, 0)
		var b := (k + 1) % looks if closed else mini(k + 1, looks - 1)
		deep[k] = maxf(even[k], (even[a] + even[k] + even[b]) / 3.0)
	for k in looks:                      # no scraps
		if made[k] and looks > 3 and not closed:
			if not made[maxi(k - 1, 0)] and not made[mini(k + 1, looks - 1)]:
				made[k] = 0
	# Ramps at the corners of sidewalks made here. (Mapped ones have paths that cross.)
	q = 0
	while q < last:
		if run.corner[q]:
			var e := q
			while e < last and run.corner[e]:
				e += 1
			var mid := (along[q] + along[e]) * 0.5
			if made[clampi(int(mid / total * looks), 0, looks - 1)] and along[e] - along[q] > 2.5:
				run.cuts.append([mid, 0.8, 1.0, false])
			q = e
		q += 1
	for c: Array in run.cuts:
		if c.size() > 4:
			var at := clampi(int(c[0] / total * looks), 0, looks - 1)
			var info: Dictionary = c[4]
			info.hard = hard[at] == 1
			if info.hard:
				c[1] = info.half + 0.35
				c[2] = 1.2
				continue
			info.walk = 1 if made[at] else 2 if mapped_at[at] > 0.0 else 0
			info.to = LAWN if made[at] else maxf(mapped_at[at], 1.0) if info.walk == 2 else deep[at]
			c[3] = info.walk == 0
	var bays := StreetParking.choose(run, normals, hard, total, town, occ, poles, lanes, taken)
	run.bays = bays
	# The stations: the points, where ramps begin and end, and every so often in between.
	var stops := along.duplicate()
	for c: Array in run.cuts:
		if c.size() > 4 and not c[4].hard:
			for x: float in [c[0] - c[4].half, c[0] + c[4].half]:
				if x > 0.0 and x < total:
					stops.append(x)
		for x: float in [c[0] - c[1] - c[2], c[0] - c[1], c[0] + c[1], c[0] + c[1] + c[2]]:
			if x > 0.0 and x < total:
				stops.append(x)
	for k in range(1, looks):
		if made[k] != made[k - 1] or hard[k] != hard[k - 1] or absf(deep[k] - deep[k - 1]) > 0.05:
			stops.append(float(k) / looks * total)
	for b: Dictionary in bays:
		stops.append_array([b.from, b.from + b.taper, b.to - b.taper, b.to])
	for k in looks:
		if hard[k]:                      # the fronts of buildings aren't as straight as the curb
			stops.append((k + 0.5) / looks * total)
	for e in last:
		# Exactly at the tile's edge, where the next tile takes over.
		for axis in 2:
			for lim: float in [0.0, TILE]:
				var a := pts[e][axis] - lim
				var b := pts[e + 1][axis] - lim
				if a * b < 0.0:
					stops.append(lerpf(along[e], along[e + 1], a / (a - b)))
	stops.sort()
	var st := {"s": PackedFloat32Array(), "p": PackedVector2Array(), "n": PackedVector2Array(), "deep": PackedFloat32Array(),
		"low": PackedFloat32Array(), "back": PackedFloat32Array(), "walk": PackedByteArray(), "hard": PackedByteArray(),
		"corner": PackedByteArray(), "lift": PackedFloat32Array(), "tight": PackedByteArray(), "in": PackedByteArray(),
		"apron": PackedFloat32Array(), "cot": PackedFloat32Array(), "drive": [], "path": PackedByteArray(),
		"old": PackedVector2Array(), "bay": PackedFloat32Array()}
	q = 0
	var before := -1.0
	for s in stops:
		if s - before < 0.04:
			continue
		before = s
		while q < last - 1 and along[q + 1] <= s:
			q += 1
		var f := (s - along[q]) / maxf(along[q + 1] - along[q], 1e-4)
		var n := normals[q]
		if f < 0.01 or f > 0.99:
			var other := q - 1 if f < 0.01 else q + 1
			if closed:
				other = posmod(other, last)
			if other >= 0 and other < last:
				n = (n + normals[other]).normalized()
				n /= maxf(n.dot(normals[q]), 0.75)
		var p := pts[q].lerp(pts[q + 1], f)
		var low := 1.0
		var back := 1.0
		var apron := 0.0
		var drive := {}
		for c: Array in run.cuts:
			var off := absf(s - float(c[0]))
			if closed:
				off = minf(off, total - off)
			var up := clampf((off - float(c[1])) / float(c[2]), 0.0, 1.0)
			low = minf(low, up)
			if c[3]:
				back = minf(back, up)
			if c.size() > 4 and not c[4].hard:
				var on := clampf((float(c[1]) - off) / FLARE, 0.0, 1.0)
				if on > apron or off < float(c[1]) + 0.05 and drive.is_empty():
					apron = on
					drive = c[4]
		var x := s / total * looks - 0.5
		var k0 := clampi(floori(x), 0, looks - 1)
		var k1 := mini(k0 + 1, looks - 1)
		if closed:
			k0 = posmod(floori(x), looks)
			k1 = (k0 + 1) % looks
		var d := lerpf(deep[k0], deep[k1], clampf(x - floorf(x), 0.0, 1.0))
		var tight := 0
		var shift := StreetParking.shift_at(bays, s)
		if run.fill == 0.0 and Rect2(0, 0, TILE, TILE).has_point(p):
			# Up to the wall of a building, and downtown also where that is farther away.
			var y := 0.5
			var most := (PLAZA if town.at(p) > DOWNTOWN else 13.0) if hard[clampi(int((s + 0.05) / total * looks), 0, looks - 1)] else d + BACK
			most += 0.8 if shift > 0.0 else 0.0
			while y < most:
				if InteriorBuilder._inside_other(occ, p + n * y, -1):
					var y0 := y - 0.4
					for _half in 4:
						var m2 := (y0 + y) * 0.5
						if InteriorBuilder._inside_other(occ, p + n * m2, -1):
							y = m2
						else:
							y0 = m2
					d = maxf(y0 - 0.02, 0.3)
					tight = 1
					break
				y += 0.4
		st.old.append(p)
		st.bay.append(shift)
		if shift > 0.0:
			p += n * shift
			if tight:
				d = maxf(d - shift, 0.3)
		st.s.append(s)
		st.p.append(p)
		st.n.append(n)
		st.deep.append(d)
		st.low.append(low)
		st.back.append(back)
		st.apron.append(apron)
		st.cot.append(float(drive.get("cot", 0.0)) * minf(apron, 1.0))
		st.drive.append(drive)
		st.tight.append(tight)
		var mid := clampi(int((s + 0.05) / total * looks), 0, looks - 1)
		st.walk.append(made[mid])
		st.path.append(1 if mapped_at[mid] > 0.0 else 0)
		st.hard.append(hard[mid])
		st.corner.append(run.corner[q])
		st.lift.append(run.lift[q])
	for k in st.s.size() - 1:
		st.in.append(1 if Rect2(0, 0, TILE, TILE).has_point((st.p[k] + st.p[k + 1]) * 0.5) else 0)
	st["square"] = PackedByteArray()
	st.square.resize(st.s.size())
	for c: Array in run.cuts:
		if c.size() > 4:
			c[4].deep = st.deep[clampi(st.s.bsearch(c[0]), 0, st.s.size() - 1)]
	st["line"] = _stone_ways(st, closed)
	run["at"] = st
	run.erase("cuts")


## Is the next building behind the curb somebody's home? Before it is a yard, not a square, whatever the land cover says.
static func _before_a_home(t: Dictionary, occ: Dictionary, p: Vector2, n: Vector2) -> bool:
	var homes: PackedByteArray = t.get("homes", PackedByteArray())
	if homes.is_empty():
		return false
	for k in 9:
		var at := p + n * (1.5 + k * 3.0)
		for bi: int in occ.cells.get(Vector2i(floori(at.x / 8.0), floori(at.y / 8.0)), []):
			if Geometry2D.is_point_in_polygon(at, occ.rings[bi]):
				return homes[bi] == 1
	return false


## The ways across the curb stone at the stations: st.n, except where the curb steps back for parking.
static func _stone_ways(st: Dictionary, closed: bool) -> PackedVector2Array:
	var out: PackedVector2Array = st.n.duplicate()
	var last: int = st.s.size() - 1
	for k in st.s.size():
		if st.bay[k] == 0.0 and (k == 0 or st.bay[k - 1] == 0.0) and (k == last or st.bay[k + 1] == 0.0):
			continue
		var sum := Vector2.ZERO
		var one := Vector2.ZERO
		for q: int in [k - 1, k]:
			if q >= 0 and q < last and st.p[q].distance_to(st.p[q + 1]) > 0.01:
				var d: Vector2 = (st.p[q + 1] - st.p[q]).normalized()
				one = Vector2(-d.y, d.x)
				sum += one
		if sum != Vector2.ZERO:
			sum = sum.normalized()
			out[k] = sum / maxf(sum.dot(one), 0.6)
	return out


## `s` meters along a run's curb, as it is without parking: [place, into the block, height of the street, 1 if the traffic
## beside it goes the way of the run, else -1].
static func _along(s: float, run: Dictionary) -> Array:
	var along: PackedFloat32Array = run.along
	var q := clampi(along.bsearch(s) - 1, 0, along.size() - 2)
	var a: Vector2 = run.pts[q]
	var b: Vector2 = run.pts[q + 1]
	var d := (b - a).normalized()
	return [a.lerp(b, (s - along[q]) / maxf(along[q + 1] - along[q], 1e-4)), Vector2(-d.y, d.x), run.lift[q], 1.0 if run.go[q] else -1.0]


## The pavement at the corners downtown. The strips of both streets would lie over each other there, with
## gaps in between, so from the ramps on it is a single piece: out.squares, {"ring", "lift", "at" (where its
## joints start), "way" (along the first street), "skirt": the edges where it falls off to the ground}. Pieces of
## curb whose strip it takes the place of are marked in run.at.square.
static func _squares(out: Dictionary, run: Dictionary, occ: Dictionary) -> void:
	var st: Dictionary = run.at
	var cnt: int = st.s.size() - 1       # pieces
	if cnt < 3:
		return
	var closed: bool = run.closed
	var fits := func(k: int) -> bool:
		return st.hard[k] and maxf(st.bay[k], st.bay[k + 1]) == 0.0 and minf(st.back[k], st.back[k + 1]) > 0.98 and minf(st.deep[k], st.deep[k + 1]) > RISE + 0.1
	for first in cnt:
		if not st.corner[first] or (st.corner[first - 1] if first > 0 else (closed and st.corner[cnt - 1])):
			continue
		var pieces := []
		var k := first
		while pieces.size() < cnt and st.corner[k]:
			pieces.append(k)
			k = k + 1 if k + 1 < cnt else (0 if closed else k)
			if k == pieces[-1]:
				break
		if not pieces.all(fits) or pieces.any(func(e): return st.square[e]):
			continue
		var bend0: Vector2 = st.p[pieces[0]]
		var bend1: Vector2 = st.p[pieces[-1] + 1]
		if not Rect2(-30, -30, TILE + 60, TILE + 60).has_point(bend0):
			continue
		# And some of the straight curb on both sides.
		for back: bool in [true, false]:
			var gone := 0.0
			while gone < SQUARE:
				var e: int = (pieces[0] - 1) if back else (pieces[-1] + 1)
				if e < 0 or e >= cnt:
					if not closed:
						break
					e = posmod(e, cnt)
				if e in pieces or st.square[e] or st.corner[e] or not fits.call(e):
					break
				gone += st.s[e + 1] - st.s[e]
				if back:
					pieces.push_front(e)
				else:
					pieces.append(e)
		var lead: int = pieces[0]
		var way: Vector2 = (st.p[lead + 1] - st.p[lead]).normalized()
		var shapes: Array[PackedVector2Array] = []
		var bands: Array[PackedVector2Array] = []
		var box := Rect2(bend0, Vector2.ZERO).expand(bend1)
		for e: int in pieces:
			var quad := PackedVector2Array()
			for f: Array in [[e, RISE - 0.02], [e + 1, RISE - 0.02], [e + 1, st.deep[e + 1]], [e, st.deep[e]]]:
				quad.append(st.p[f[0]] + st.n[f[0]] * f[1])
			shapes = _merged(shapes, Geometry2D.convex_hull(quad))
			box = box.expand(quad[2]).expand(quad[3])
			bands.append(Geometry2D.convex_hull(PackedVector2Array([st.p[e] - st.n[e] * 4.0, st.p[e + 1] - st.n[e + 1] * 4.0,
				st.p[e + 1] + st.n[e + 1] * (RISE - 0.03), st.p[e] + st.n[e] * (RISE - 0.03)])))
		for b: Dictionary in out.bays:
			if not is_same(b.of, st) and (b.box as Rect2).intersects(box):
				bands.append(b.ring)
		var bays := bands.size()
		for e: int in [pieces[0] - 1, pieces[0] - 2, pieces[-1] + 1, pieces[-1] + 2]:
			e = posmod(e, cnt) if closed else clampi(e, 0, cnt - 1)
			if maxf(st.bay[e], st.bay[e + 1]) > 0.0:
				bands.append(Geometry2D.convex_hull(PackedVector2Array([st.old[e] - st.n[e] * 4.0, st.old[e + 1] - st.n[e + 1] * 4.0,
					st.p[e + 1] + st.n[e + 1] * (RISE - 0.03), st.p[e] + st.n[e] * (RISE - 0.03)])))
		var houses := _houses(occ, box.grow(4.0))
		for house in houses:
			shapes = _merged(shapes, house.duplicate())    # so that gaps before their walls close too
		# Close gaps up to 6 m across.
		var closed_up: Array[PackedVector2Array] = []
		for shape in shapes:
			for wide in Geometry2D.offset_polygon(shape, 3.0, Geometry2D.JOIN_MITER):
				if not Geometry2D.is_polygon_clockwise(wide):
					closed_up = _merged(closed_up, wide)
		shapes = []
		for wide in closed_up:
			for shape in Geometry2D.offset_polygon(wide, -3.0, Geometry2D.JOIN_MITER):
				if not Geometry2D.is_polygon_clockwise(shape):
					shapes.append(shape)
		var limit := box.grow(1.0)
		var around: Array[PackedVector2Array] = []
		for shape in shapes:
			around.append_array(Geometry2D.intersect_polygons(shape, _corners(limit)))
		shapes = around
		for cut: PackedVector2Array in bands + houses:
			var left: Array[PackedVector2Array] = []
			for shape in shapes:
				left.append_array(Geometry2D.clip_polygons(shape, cut))
			shapes = left
		if shapes.is_empty() or shapes.any(func(p): return Geometry2D.is_polygon_clockwise(p)):
			continue
		for e: int in pieces:
			st.square[e] = 1
		for shape in shapes:
			if InteriorBuilder._signed_area(shape) < 0.2:
				continue
			var id: int = out.squares.size()
			var square := {"ring": shape, "lift": st.lift[first], "at": st.p[lead] - way * float(st.s[lead]), "way": way, "skirt": []}
			for q in shape.size():
				var a := shape[q]
				var b := shape[(q + 1) % shape.size()]
				var n := (b - a).normalized()
				n = Vector2(n.y, -n.x)                # away from it
				if a.distance_to(b) < 0.05:
					continue
				# (Beside parking spots only where it doesn't reach over the curb.)
				var parts := ceili(a.distance_to(b) / 0.5) if bands.size() > bays else 1
				for part in parts:
					var from := a.lerp(b, float(part) / parts)
					var to := a.lerp(b, (part + 1.0) / parts)
					var by := (from + to) * 0.5 + n * 0.3
					var end := (from + to) * 0.5 + n * BACK
					if not (bands + houses).any(func(p): return Geometry2D.is_point_in_polygon(by, p)) and not bands.slice(bays).any(func(p): return Geometry2D.is_point_in_polygon(end, p)):
						square.skirt.append([from, to, n])
			out.squares.append(square)
			var o := _box(shape)
			for y in range(floori(o.position.y / CELL), floori(o.end.y / CELL) + 1):
				for x in range(floori(o.position.x / CELL), floori(o.end.x / CELL) + 1):
					var c := Vector2i(x, y)
					if not out.on.has(c):
						out.on[c] = PackedInt32Array()
					out.on[c].append(id)


## `list` with one more polygon joined to those it touches. No holes are kept.
static func _merged(list: Array[PackedVector2Array], more: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if more.size() < 3:
		return list
	if Geometry2D.is_polygon_clockwise(more):
		more.reverse()
	for p in list:
		if Geometry2D.intersect_polygons(p, more).is_empty():
			out.append(p)
			continue
		for q in Geometry2D.merge_polygons(p, more):
			if not Geometry2D.is_polygon_clockwise(q):
				more = q
				break
	out.append(more)
	return out


## The outlines of the buildings in a box.
static func _houses(occ: Dictionary, box: Rect2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if occ.is_empty():
		return out
	var seen := {}
	for y in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
		for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
			for bi: int in occ.cells.get(Vector2i(x, y), []):
				if not seen.has(bi):
					seen[bi] = true
					out.append(occ.rings[bi])
	return out


## The square that p is on, or -1.
static func _square_at(edges: Dictionary, p: Vector2) -> int:
	for id in edges.on.get(Vector2i((p / CELL).floor()), PackedInt32Array()):
		if Geometry2D.is_point_in_polygon(p, edges.squares[id].ring):
			return id
	return -1


## Is there pavement from the curb on at p, so that a path across it needn't be drawn?
static func paved_at(edges: Dictionary, p: Vector2) -> bool:
	return _look(edges, p, 0.0).y > 0.5


## Makes the table for lift_at().
static func _index(out: Dictionary) -> void:
	var seg := PackedFloat32Array()
	for run: Dictionary in out.runs:
		var st: Dictionary = run.at
		for k in st.s.size() - 1:
			var a: Vector2 = st.p[k]
			var b: Vector2 = st.p[k + 1]
			var wide := maxf(st.deep[k], st.deep[k + 1]) + (0.0 if st.tight[k] else BACK)
			if not Rect2(-12, -12, TILE + 24, TILE + 24).has_point(a):
				continue
			var id := seg.size() / STRIDE
			seg.append_array([a.x, a.y, b.x, b.y, st.deep[k], st.deep[k + 1], st.low[k], st.low[k + 1], st.back[k], st.back[k + 1],
				st.lift[k], 0.0 if st.tight[k] and st.tight[k + 1] else 1.0,
				1.0 if st.hard[k] and not run.median and minf(st.back[k], st.back[k + 1]) > 0.98 else 0.0,
				1.0 if st.walk[k] else 2.0 if st.path[k] else 0.0])
			# Also a bit out on the street, or a curb farther away would count there.
			var mid := (wide - OUT) * 0.5
			_mark(out.grid, a + (st.n[k] as Vector2) * mid, b + (st.n[k + 1] as Vector2) * mid, (wide + OUT) * 0.5, [id])
	out.seg = seg


## How high the raised ground beside a street is over the terrain at p, or -1 where there is none.
## `ease`: over how many meters wheels climb the curb.
static func lift_at(edges: Dictionary, p: Vector2, ease := 0.0) -> float:
	return _look(edges, p, ease).x


## Where the raised ground behind a curb begins, going from p along `dir` out to the street: {"far": meters from p, "at", "n": from
## the street into the block, "deep": how far from the curb, "lift": height of the street, "back": 1 if it is as high as the curb there,
## "walk": the sidewalk on it, see `seg`}, or {}.
static func edge_ahead(edges: Dictionary, p: Vector2, dir: Vector2, far: float) -> Dictionary:
	var seg: PackedFloat32Array = edges.seg
	var out := {}
	var best := far
	var seen := {}
	var d := 0.0
	while d < best + CELL:
		var home := Vector2i(((p + dir * d) / CELL).floor())
		d += 5.0
		for id: int in edges.grid.get(home, PackedInt32Array()):
			if seen.has(id):
				continue
			seen[id] = true
			var o := id * STRIDE
			var a := Vector2(seg[o], seg[o + 1])
			var b := Vector2(seg[o + 2], seg[o + 3])
			var way := (b - a).normalized()
			var n := Vector2(-way.y, way.x)
			if n.dot(dir) > -0.35:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(p, p + dir * far, a + n * seg[o + 4] - way * 0.05, b + n * seg[o + 5] + way * 0.05)
			if hit != null and p.distance_to(hit) < best:
				best = p.distance_to(hit)
				var g := clampf(((hit as Vector2) - a).dot(way) / maxf(a.distance_to(b), 0.01), 0.0, 1.0)
				out = {"far": best, "at": hit, "n": n, "deep": lerpf(seg[o + 4], seg[o + 5], g), "lift": seg[o + 10], "back": lerpf(seg[o + 8], seg[o + 9], g),
					"walk": int(seg[o + 13]), "soft": seg[o + 11] > 0.0}
	return out


## lift_at() and whether it is paved there from the curb on.
static func _look(edges: Dictionary, p: Vector2, ease: float) -> Vector2:
	if not edges.on.is_empty():
		var id := _square_at(edges, p)
		if id >= 0:
			return Vector2(float(edges.squares[id].lift) + HIGH, 1.0)
	var list: PackedInt32Array = edges.grid.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), PackedInt32Array())
	if list.is_empty():
		return Vector2(-1.0, 0.0)
	var seg: PackedFloat32Array = edges.seg
	var best := INF
	var aside := 0.0
	var out := -1.0
	var hard := 0.0
	for id in list:
		var o := id * STRIDE
		var a := Vector2(seg[o], seg[o + 1])
		var ab := Vector2(seg[o + 2], seg[o + 3]) - a
		var long := ab.length()
		var way := ab / long
		var rel := p - a
		var f := rel.dot(way) / long
		if maxf(-f, f - 1.0) * long > 3.0:
			continue
		var g := clampf(f, 0.0, 1.0)
		var d := p.distance_squared_to(a + ab * g)
		var x := way.cross(rel)                      # into the block
		# Of two that meet in the nearest point, the one it is more beside tells the side.
		if d > best + 0.0002 or d > best - 0.0002 and absf(x) <= aside:
			continue
		best = minf(d, best)
		aside = absf(x)
		if x < 0.0:
			out = -1.0
			hard = 0.0
			continue
		x = sqrt(d)
		var deep := lerpf(seg[o + 4], seg[o + 5], g)
		var back := lerpf(seg[o + 8], seg[o + 9], g)
		var up := seg[o + 10] + HIGH * lerpf(lerpf(seg[o + 6], seg[o + 7], g), back, minf(x / RISE, 1.0))
		if x > deep:
			if seg[o + 11] == 0.0 or x > deep + BACK:
				out = -1.0
				hard = 0.0
				continue
			up *= 1.0 - (x - deep) / BACK
		elif x < ease:
			up = lerpf(seg[o + 10], up, x / ease)
		out = up
		hard = seg[o + 12] if x <= deep else 0.0
	return Vector2(out, hard)


## Is a road between curbs all along?
static func is_town(edges: Dictionary, pts: PackedVector2Array, cls: String) -> bool:
	if not cls in STREETS:
		return false
	for p: Vector2 in [pts[0], pts[pts.size() / 2], pts[pts.size() - 1]]:
		if edges.town.at(p) < CURBS + 0.02:
			return false
	return true


## The lines of a path that goes over raised ground, for GroundDrape.ribbon(): its height is
## lerp(lift, PATH_TOP, f). It stops at the curbs of streets. [] if it stays away from curbs.
static func path_lines(edges: Dictionary, pts: PackedVector2Array, half: float, lift: float) -> Array:
	var grid: Dictionary = edges.grid
	var near := false
	for q in pts.size() - 1:
		var steps := maxi(1, ceili(pts[q].distance_to(pts[q + 1]) / 5.0))
		for e in steps + 1:
			near = near or grid.has(Vector2i((pts[q].lerp(pts[q + 1], float(e) / steps) / CELL).floor()))
	if not near:
		return []
	var parts := [pts]
	var box := _box(pts)
	for l: Dictionary in edges.lines:
		if l.has("box") and (l.box as Rect2).intersects(box, true):
			for shape: PackedVector2Array in l.shapes:
				var next := []
				for part: PackedVector2Array in parts:
					next.append_array(Geometry2D.clip_polyline_with_polygon(part, shape))
				parts = next
	for b: Dictionary in edges.bays:
		if (b.box as Rect2).intersects(box, true):
			var next := []
			for part: PackedVector2Array in parts:
				next.append_array(Geometry2D.clip_polyline_with_polygon(part, b.ring))
			parts = next
	var out := []
	for part: PackedVector2Array in parts:
		out.append_array(_path_line(edges, part, half, lift))
	# (An empty one tells that it was here, but under the pavement.)
	return out if not out.is_empty() else [{}]


## Where everything is paved anyway, there is no path to be seen: it is left out.
static func _path_line(edges: Dictionary, pts: PackedVector2Array, half: float, lift: float) -> Array:
	var grid: Dictionary = edges.grid
	var dense := PackedVector2Array()
	var fixed := PackedByteArray()
	var total := 0.0
	for q in pts.size() - 1:
		var a := pts[q]
		var b := pts[q + 1]
		var steps := maxi(1, ceili(a.distance_to(b) / 1.5))
		total += a.distance_to(b)
		var on := false
		for e in range(0, steps + 2, 3):
			on = on or grid.has(Vector2i((a.lerp(b, minf(float(e) / steps, 1.0)) / CELL).floor()))
		for e in steps if on else 1:
			dense.append(a.lerp(b, float(e) / steps))
			fixed.append(1 if e == 0 else 0)
	if total < 0.2:
		return []
	dense.append(pts[pts.size() - 1])
	var many := dense.size()
	var high := PackedFloat32Array()
	var under := PackedByteArray()
	for q in many:
		var p := dense[q]
		var here := _look(edges, p, 0.0)
		var side := (dense[mini(q + 1, many - 1)] - dense[maxi(q - 1, 0)]).normalized().orthogonal() * half * 0.9
		# (Pavement is over the ends of a path that goes on beside it.)
		high.append(clampf((maxf(here.x + (0.014 if here.y < 0.5 else -0.008), lift) - lift) / (PATH_TOP - lift), 0.0, 1.0))
		under.append(1 if here.y > 0.5 and paved_at(edges, p + side) and paved_at(edges, p - side) else 0)
	var out := []
	var from := 0
	while from < many:
		if under[from]:
			from += 1
			continue
		var to := from
		while to + 1 < many and not under[to + 1]:
			to += 1
		var a := maxi(from - 1, 0)
		var b := mini(to + 1, many - 1)
		from = to + 1
		if b == a:
			continue
		# Only the points where it bends or changes its height.
		var keep := PackedVector2Array([dense[a]])
		var f := PackedFloat32Array([high[a]])
		for q in range(a + 1, b):
			if fixed[q] or absf(high[q] - high[q - 1]) > 0.01 or absf(high[q + 1] - high[q]) > 0.01:
				keep.append(dense[q])
				f.append(high[q])
		keep.append(dense[b])
		f.append(high[b])
		var fr := MapTileBuilder._frame(keep)
		out.append({"pts": keep, "sides": fr[0], "along": fr[1], "f": f})
	return out


## Painted crosswalks: where mapped paths cross a busy street. [{"pts", "half", "lift", "bars"}].
static func crossings(edges: Dictionary) -> Array:
	var out := []
	if edges.runs.is_empty():
		return out
	var busy := []
	for l: Dictionary in edges.lines:
		if l.has("box") and not l.bridge and l.c in BUSY and edges.town.at(l.pts[l.pts.size() / 2]) > CURBS:
			busy.append(l)
	for l: Dictionary in edges.lines:
		if l.way == null or l.bridge or not l.c in ["footway", "sidewalk", "crosswalk", "cycleway"]:
			continue
		var box := _box(l.pts)
		for b: Dictionary in busy:
			if not (b.box as Rect2).intersects(box, true):
				continue
			for shape: PackedVector2Array in b.shapes:
				for part in Geometry2D.intersect_polyline_with_polygon(l.pts, shape):
					var length := 0.0
					for q in part.size() - 1:
						length += part[q].distance_to(part[q + 1])
					if length < b.half * 1.6 or length > b.half * 3.4 or part[0].distance_to(part[part.size() - 1]) < length * 0.9:
						continue
					var a := part[0]
					var c := part[part.size() - 1]
					var way := (c - a).normalized()
					if out.any(func(o): return o.pts[0].distance_to(a) < 1.5 or o.pts[1].distance_to(a) < 1.5):
						continue
					out.append({"pts": PackedVector2Array([a + way * 0.5, c - way * 0.5]), "half": 1.35, "lift": float(b.lift) + 0.004,
						"bars": hash(Vector2i((a / 60.0).round())) % 3 > 0})
	return out


# ------------------------------------------------------------------ the meshes

## {"curbs", "walks", "aprons", "verges": [mesh or null] * PIECES * PIECES}: curb stones and gutters, sidewalks with the
## parking bays and their lines (all for the road shader), the aprons of driveways (for the yard shader), and raised
## grass (for the terrain shader).
static func draw(edges: Dictionary, ground: GroundDrape) -> Dictionary:
	var out := {"curbs": [], "walks": [], "verges": []}
	if edges.runs.is_empty():
		out["aprons"] = []
		return out
	for kind: String in out:
		for k in PIECES * PIECES:
			out[kind].append(MapTileBuilder.Acc.new())
	for run: Dictionary in edges.runs:
		var st: Dictionary = run.at
		for k in st.s.size() - 1:
			if not st.in[k]:
				continue
			var p0: Vector2 = st.p[k]
			var p1: Vector2 = st.p[k + 1]
			var n0: Vector2 = st.n[k]
			var n1: Vector2 = st.n[k + 1]
			var piece := _piece((p0 + p1) * 0.5)
			var lift: float = st.lift[k]
			var layer := roundf((lift - 0.008) / 0.002)
			var s0: float = st.s[k]
			var s1: float = st.s[k + 1]
			var low0: float = st.low[k]
			var low1: float = st.low[k + 1]
			if maxf(st.bay[k], st.bay[k + 1]) > 0.0:
				# The ground of parking spots, from over the dusty edge of the street to the curb.
				ground.strip(out.walks[piece], st.old[k], st.old[k + 1], n0, n1, -0.7, -0.7, st.bay[k] + 0.03, st.bay[k + 1] + 0.03, lift + 0.002, lift + 0.002,
					lift + 0.002, lift + 0.002, s0, s1, Color(run.color, 0.0), Vector2(layer + 0.8, MapTileBuilder.ASPHALT + 50.0))
			var over := 1.0 if maxf(st.bay[k], st.bay[k + 1]) > 0.0 else 0.0      # its gutter lies on that ground
			ground.curb(out.curbs[piece], p0, p1, st.line[k], st.line[k + 1], s0, s1, lift + 0.004 * over, lift + HIGH * low0 + 0.004, lift + HIGH * low1 + 0.004, layer + 1.6 * over, over > 0.0)
			if run.fill > 0.0:
				continue
			var back0: float = st.back[k]
			var back1: float = st.back[k + 1]
			var deep0: float = st.deep[k]
			var deep1: float = st.deep[k + 1]
			var verge: MapTileBuilder.Acc = out.verges[piece]
			var walks: MapTileBuilder.Acc = out.walks[piece]
			var conc := Vector2(layer + 1.0, MapTileBuilder.CONCRETE + 1.0)
			# Through a driveway everything is paved.
			var drive := back0 < 0.02 and back1 < 0.02
			var made: bool = st.walk[k] and deep0 > 1.0 and deep1 > 1.0
			var lawn := LAWN
			if made and (st.hard[k] or st.corner[k] or drive):
				lawn = 0.0
			elif drive or (st.hard[k] and not run.median):
				made = true
				lawn = 0.0
			var h := func(x: float, a: bool) -> float:
				return lift + HIGH * lerpf(low0 if a else low1, back0 if a else back1, minf(x / RISE, 1.0))
			# From the curb back: strips up to these distances, and whether each is sidewalk.
			var strips := []
			var square: bool = st.square[k]
			var ramp := absf(low0 - back0) > 0.01 or absf(low1 - back1) > 0.01
			var first := STONE - 0.03
			if maxf(st.apron[k], st.apron[k + 1]) > 0.01 and not square and not st.hard[k]:
				var from := _apron(ground, st, k, verge, walks, h, layer)
				if from > 0.0 and st.walk[k] and minf(deep0, deep1) > from + 0.3:
					strips.append([from, from, deep0, deep1, true])
				elif from > 0.0:
					strips.append([from, from, deep0, deep1, false])
				drive = false
			elif square:
				strips.append([first, first, RISE, RISE, true])
			elif made and lawn == 0.0:
				if ramp and minf(deep0, deep1) > RISE:
					strips.append([first, first, RISE, RISE, true])
					strips.append([RISE, RISE, deep0, deep1, true])
				else:
					strips.append([first, first, deep0, deep1, true])
			else:
				var end0 := minf(lawn, deep0) if made else deep0
				var end1 := minf(lawn, deep1) if made else deep1
				if ramp and minf(end0, end1) > RISE:
					strips.append([first, first, RISE, RISE, false])
					strips.append([RISE, RISE, end0, end1, false])
				else:
					strips.append([first, first, end0, end1, false])
				if made and deep0 > lawn + 0.3 and deep1 > lawn + 0.3:
					strips.append([lawn, lawn, deep0, deep1, true])
			# (A hair longer than the piece of curb, or the ground shows between one strip and the next.)
			var hair := (p1 - p0).normalized() * 0.008
			var q0 := p0 - hair
			var q1 := p1 + hair
			for q in strips.size():
				var e: Array = strips[q]
				var more := 0.03 if q < strips.size() - 1 else 0.0
				if e[4]:
					var up := 0.006 if drive else 0.0
					ground.strip(walks, q0, q1, n0, n1, e[0], e[1], e[2] + more, e[3] + more, h.call(e[0], true) + up, h.call(e[1], false) + up,
						h.call(e[2], true) + up, h.call(e[3], false) + up, s0, s1, Color(WALK_COLOR, SQUARES if st.hard[k] else 0.0), conc)
				else:
					ground.strip(verge, q0, q1, n0, n1, e[0], e[1], e[2] + more, e[3] + more, h.call(e[0], true) - 0.012, h.call(e[1], false) - 0.012,
						h.call(e[2], true) - 0.012, h.call(e[3], false) - 0.012, s0, s1, Color.WHITE, Vector2.ZERO)
			if not square and not (st.tight[k] and st.tight[k + 1]) and maxf(back0, back1) > 0.02:
				ground.strip(verge, p0, p1, n0, n1, deep0 - 0.02, deep1 - 0.02, deep0 + BACK, deep1 + BACK, lift + HIGH * back0 - 0.006,
					lift + HIGH * back1 - 0.006, -0.03, -0.03, s0, s1, Color.WHITE, Vector2.ZERO)
		for e: Array in run.get("lines", []):
			var fr := MapTileBuilder._frame(PackedVector2Array(e))
			ground.ribbon(out.walks[_piece(e[0])], GroundDrape.line(PackedVector2Array(e), fr[0], fr[1]), -StreetParking.LINE_HALF, StreetParking.LINE_HALF,
				run.lift[0] + 0.006, run.lift[0] + 0.006, run.lift[0], StreetParking.LINE, Vector2(18.0, MapTileBuilder.PAINT + StreetParking.LINE_HALF))
	var whole := PackedVector2Array([Vector2.ZERO, Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, TILE)])
	for q: Dictionary in edges.squares:
		var layer := roundf((float(q.lift) - 0.008) / 0.002)
		var up := float(q.lift) + HIGH
		for ring in Geometry2D.intersect_polygons(q.ring, whole):
			ground.patch(out.walks[_piece(_box(ring).get_center())], ring, up, Color(WALK_COLOR, SQUARES), Vector2(layer + 1.0, MapTileBuilder.CONCRETE + 1.0),
				Transform2D((q.way as Vector2).orthogonal(), q.way, q.at))
		for e: Array in q.skirt:
			var mid: Vector2 = (e[0] + e[1]) * 0.5
			if whole[0].x <= mid.x and mid.x < TILE and 0.0 <= mid.y and mid.y < TILE:
				ground.strip(out.verges[_piece(mid)], e[0], e[1], e[2], e[2], -0.02, -0.02, BACK, BACK, up - 0.006, up - 0.006, -0.03, -0.03, 0.0,
					(e[0] as Vector2).distance_to(e[1]), Color.WHITE, Vector2.ZERO)
	for i: Dictionary in edges.islands:
		var mid := _box(i.ring).get_center()
		if not Rect2(0, 0, TILE, TILE).has_point(mid):
			continue
		var acc: MapTileBuilder.Acc = (out.walks if i.paved else out.verges)[_piece(mid)]
		ground.patch(acc, i.ring, float(i.lift) + HIGH - 0.004, WALK_COLOR if i.paved else Color.WHITE,
			Vector2(roundf((float(i.lift) - 0.008) / 0.002) + 1.0, MapTileBuilder.CONCRETE + 50.0) if i.paved else Vector2.ZERO)
	var aprons := []
	for kind: String in out:
		for k in out[kind].size():
			var acc: MapTileBuilder.Acc = out[kind][k]
			if kind == "verges":         # they take their colours from the terrain shader, by position in the tile
				for q in acc.v.size():
					acc.uv[q] = Vector2(acc.v[q].x, acc.v[q].z) / TILE
			elif kind == "walks":
				# Sidewalks are drawn like the curbs and the roads. The yard shader, with all it knows about driveways, loses
				# the sunlight on the graphics chip of the AYN Thor wherever it draws plain slabs.
				var parts := acc.split(MapTileBuilder.DRIVE)
				acc = parts[0]
				aprons.append((parts[1] as MapTileBuilder.Acc).mesh())
			out[kind][k] = acc.mesh()
	out["aprons"] = aprons
	return out


## The apron of a driveway between the curb and the sidewalk, and the grass beside it, for the piece of curb from station k on. It
## narrows from the curb on and then goes the way of the driveway. -> how far from the curb the rest begins, 0 if there is none.
static func _apron(ground: GroundDrape, st: Dictionary, k: int, verge: MapTileBuilder.Acc, walks: MapTileBuilder.Acc, h: Callable, layer: float) -> float:
	var on0: float = st.apron[k]
	var on1: float = st.apron[k + 1]
	var drive: Dictionary = st.drive[k] if on0 > on1 else st.drive[k + 1]
	var deep := minf(st.deep[k], st.deep[k + 1])
	var to := minf(drive.to, deep)
	var first := STONE - 0.03
	var bend := minf(RISE, to)
	var p0: Vector2 = st.p[k]
	var p1: Vector2 = st.p[k + 1]
	var way := (p1 - p0).normalized()
	var n0: Vector2 = st.n[k] + way * float(st.cot[k])
	var n1: Vector2 = st.n[k + 1] + way * float(st.cot[k + 1])
	var s0: float = st.s[k] - float(drive.s)
	var s1: float = st.s[k + 1] - float(drive.s)
	var tone: Color = APRON[int(drive.look) % APRON.size()]
	tone.a = 0.06 + 0.09 * (int(drive.look) / 3 % 5)
	var style: int = [FrontYards.PLAIN, FrontYards.PLAIN, FrontYards.CRACKED, FrontYards.PLAIN, FrontYards.PLAIN, FrontYards.PLAIN, FrontYards.MENDED, FrontYards.CRACKED][int(drive.look) / 7 % 8]
	var half := Vector2(layer + 1.0 + (style + 16 * (int(drive.look) % 16) + 0.5) / 256.0, MapTileBuilder.DRIVE + 3.0)
	var e0 := lerpf(first, bend, on0)
	var e1 := lerpf(first, bend, on1)
	var pave := func(a0: float, a1: float, b0: float, b1: float) -> void:
		ground.strip(walks, p0, p1, n0, n1, a0, a1, b0, b1, h.call(a0, true) + 0.004, h.call(a1, false) + 0.004, h.call(b0, true) + 0.004, h.call(b1, false) + 0.004,
			s0, s1, tone, half)
	var grass := func(a0: float, a1: float, b0: float, b1: float) -> void:
		ground.strip(verge, p0, p1, n0, n1, a0, a1, b0, b1, h.call(a0, true) - 0.012, h.call(a1, false) - 0.012, h.call(b0, true) - 0.012, h.call(b1, false) - 0.012,
			s0, s1, Color.WHITE, Vector2.ZERO)
	pave.call(first, first, e0, e1)
	var whole := minf(on0, on1) > 0.99
	if whole:
		if to > bend + 0.02:
			pave.call(bend, bend, to, to)
	else:
		grass.call(e0, e1, bend, bend)
		if to > bend + 0.02:
			grass.call(bend, bend, to, to)
	return to if deep > to + 0.05 else 0.0


static func _piece(p: Vector2) -> int:
	return clampi(int(p.y / TILE * PIECES), 0, PIECES - 1) * PIECES + clampi(int(p.x / TILE * PIECES), 0, PIECES - 1)


## The strip beside the curb and the medians are lawn, whatever the land cover says there, and no trees or
## tall grass grow on raised ground.
static func paint(edges: Dictionary, t: Dictionary) -> void:
	if edges.runs.is_empty():
		return
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var layers: PackedByteArray = t.layers
	for run: Dictionary in edges.runs:
		var st: Dictionary = run.at
		for k in st.s.size() - 1:
			var n := maxi(1, ceili((st.s[k + 1] - st.s[k]) / 3.0))
			for e in n:
				var p: Vector2 = st.p[k].lerp(st.p[k + 1], (e + 0.5) / n)
				var x := 0.6
				while x < st.deep[k] + 0.6:
					var at: Vector2 = (p + st.n[k] * x) / TILE * m
					if at.x >= 0.0 and at.y >= 0.0 and at.x < m and at.y < m:
						var c := int(at.y) * m + int(at.x)
						lc[c] |= GroundPaint.NO_VEG
						if not st.hard[k]:
							layers[c] = GroundLayers.LAWN if (int(at.x) * 7 + int(at.y) * 3) % 5 > 0 else GroundLayers.LAWN_WILD
					x += 1.6
				x = -0.8
				while x > -maxf(st.bay[k], st.bay[k + 1]) + 0.4:      # parking
					var at: Vector2 = (p + st.n[k] * x) / TILE * m
					if at.x >= 0.0 and at.y >= 0.0 and at.x < m and at.y < m:
						lc[int(at.y) * m + int(at.x)] |= GroundPaint.NO_VEG
						layers[int(at.y) * m + int(at.x)] = GroundLayers.ASPHALT
					x -= 1.6
		# Downtown no asphalt is left between the pavement and the paths at a corner.
		for k in st.s.size() - 1:
			if not st.corner[k] or not st.hard[k]:
				continue
			for y in range(-2, 3):
				for x in range(1, 5):
					var at: Vector2 = (st.p[k] + st.n[k] * x * 2.5 + st.n[k].orthogonal() * y * 2.5) / TILE * m
					if at.x >= 0.0 and at.y >= 0.0 and at.x < m and at.y < m and (layers[int(at.y) * m + int(at.x)] & 63) == GroundLayers.ASPHALT:
						layers[int(at.y) * m + int(at.x)] = GroundLayers.PAVING
	for ring: PackedVector2Array in edges.medians:
		var box := _box(ring)
		for y in range(maxi(0, int(box.position.y / TILE * m)), mini(m, int(box.end.y / TILE * m) + 1)):
			for x in range(maxi(0, int(box.position.x / TILE * m)), mini(m, int(box.end.x / TILE * m) + 1)):
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5) * TILE / m, ring):
					layers[y * m + x] = GroundLayers.LAWN
	t.lc = lc
	t.layers = layers
