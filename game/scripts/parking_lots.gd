class_name ParkingLots
extends RefCounted
## The paint of parking lots. The small roads of the map that run across paved ground are the lanes of a lot: on
## both sides of every straight piece go rows of spaces, wherever a row of three or more fits. The space next to
## the door of a shop, an office or a church is for the disabled, with a hatched strip beside it. Arrows show the
## way in the lanes, a bar is painted where a lot comes out onto a street, and the ends of long rows are hatched.
##   * The spaces are where AllMartExterior paints its own (All-Mart, Weijer and the malls keep theirs), and
##     CarSpots parks in them: `stalls` and stall_at().
##   * Never on the pavement or the sidewalk of a street, in a building, on a field or across another lane.
## plan() works it out, draw() makes the meshes (the material of the roads). The same in every game; safe on
## worker threads.

const TILE := 1000.0
const STALL := 2.75                  ## as AllMartExterior paints them
const STALL_LONG := 5.4
const ROW := 3                       ## fewer spaces side by side are none
const LONG_ROW := 6                  ## from here on its ends are hatched
const LINE_HALF := 0.055
const WHITE := Color(0.86, 0.86, 0.83, 0.6)       ## (alpha: all of it painted, see road.gdshader)
const BLUE := Color(0.20, 0.40, 0.74, 0.6)
const YELLOW := Color(0.85, 0.68, 0.18, 0.6)
const UP := 0.022                    ## of the paint over the ground,
const ON_LANE := 0.030               ## and where it lies on the asphalt of a lane
const ORDER := 18.0                  ## drawn over everything that lies on the ground
const VIEW := 230.0
const PIECES := 4                    ## meshes are cut into 4 x 4 pieces per tile
const CELL := 8.0
const DOOR := 4.0                    ## nobody parks this near in front of a door
const UNIT_DOOR := 7.5               ## the same for the doors of storage units: people load there (not over CELL)
const VISITED := 26.0                ## a space for the disabled is at most this far from the door it is for,
const APART := 48.0                  ## and this far from the next one
const HOMES := ["house", "garage", "shed", "barn", "parking", "roof", "carport", "silo", "greenhouse", "skywalk", "mechanic"]   ## no space for the disabled at their doors

enum {PLAIN, DISABLED, AISLE}        ## a space, one for the disabled, the hatched strip beside that (nobody parks there)


## {"stalls": [{"at", "o": from the lane to its far end, "e": along the lane, "kind", "paint": are there lines, "row"}],
## "rows": [{"a": where its lane starts, "stalls": numbers}], "marks": what else is painted, "cells": CELL -> numbers of stalls,
## "own": the lanes that a store paints itself, as CarSpots._straights() gives them: {a: b}}
static func plan(t: Dictionary, occ: Dictionary, plans: Array, edges: Dictionary, cars: CarSpots) -> Dictionary:
	var out := {"stalls": [], "rows": [], "marks": [], "cells": {}, "own": _own_lanes(t)}
	if t.get("open_water", false):
		return out
	var grounds := CarSpots.grounds_of(t) + SelfStorage.beyond(t, UNIT_DOOR - STALL_LONG * 0.5)
	var doors := {}                      # CELL -> [place, is it one that people visit, how near nobody parks]
	for plan: Dictionary in plans:
		for d: Dictionary in InteriorBuilder.all_doors(plan):
			var c := _cell(d.c)
			doors[c] = doors.get(c, []) + [[d.c, d == plan and not String(plan.get("kind", "house")) in HOMES and not d.has("unit"), UNIT_DOOR if d.has("unit") else DOOR]]       # (only the main door, and none for storage units)
	var list: Array = t.vec.get("roads", [])
	var lanes := []                      # [a, b, half width, stalls on it]
	for number in list.size():
		var r: Dictionary = list[number]
		if not is_lane(r):
			continue
		for l: Array in CarSpots._straights(r.p):
			var a: Vector2 = l[0]
			var b: Vector2 = l[1]
			if a.distance_to(b) <= 14.0 or out.own.get(a, Vector2.INF) == b:
				continue
			var had: int = out.stalls.size()
			_rows(out, t, occ, edges, cars, grounds, doors, a, b, maxf(float(r.w) * 0.5, 2.6) + 0.35)
			if out.stalls.size() > had:
				lanes.append([a, b, float(r.w) * 0.5, out.stalls.size() - had])
	if out.stalls.is_empty():
		return out
	_for_the_disabled(out, doors)
	_tips(out, t, occ, cars)
	for l: Array in lanes:
		_arrows(out, l[0], l[1], l[2], l[3])
	_ways_out(out, t, edges, cars, list)
	return out


## A small road that lots have for lanes?
static func is_lane(r: Dictionary) -> bool:
	return String(r.c) == "service" and not r.has("br") and not r.has("drive") and not r.has("mcf")


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())


## The lanes before All-Marts, Weijers and malls: AllMartExterior paints their spaces, with lamps and carts.
static func _own_lanes(t: Dictionary) -> Dictionary:
	var own := {}
	var k := Vector2i(t.i, t.j)
	for s: Array in AllMart.stores_near(k):
		if s[5] != Speedball.BRAND:
			for l: Array in AllMart.lanes(t, s):
				own[l[0]] = l[1]
	for m: Dictionary in Mall.near(k):
		for l: Array in Mall.lanes(t, m):
			own[l[0]] = l[1]
	return own


## The corners of a space, or of a strip `wide` across and `long` deep at its place.
static func corners(at: Vector2, e: Vector2, o: Vector2, wide := STALL, long := STALL_LONG) -> PackedVector2Array:
	return PackedVector2Array([at - e * wide * 0.5 - o * long * 0.5, at + e * wide * 0.5 - o * long * 0.5,
		at + e * wide * 0.5 + o * long * 0.5, at - e * wide * 0.5 + o * long * 0.5])


static func _paving(t: Dictionary, p: Vector2) -> int:
	var m: int = t.m
	return (t.layers as PackedByteArray)[clampi(int(p.y / TILE * m), 0, m - 1) * m + clampi(int(p.x / TILE * m), 0, m - 1)] & 63


## Rows on both sides of the lane from a to b, `off` meters from its middle.
static func _rows(out: Dictionary, t: Dictionary, occ: Dictionary, edges: Dictionary, cars: CarSpots, grounds: Array, doors: Dictionary,
		a: Vector2, b: Vector2, off: float) -> void:
	var long := a.distance_to(b)
	var e := (b - a) / long
	var n := int((long - 5.0) / STALL)
	if n < 4:
		return
	var from := (long - n * STALL) * 0.5
	for s: float in [-1.0, 1.0]:
		var o := Vector2(-e.y, e.x) * s
		var fits := PackedByteArray()
		fits.resize(n)
		for k in n:
			var p := a + e * (from + (k + 0.5) * STALL) + o * (off + STALL_LONG * 0.5)
			fits[k] = _fits(out, t, occ, edges, cars, grounds, doors, p, e, o)
		var k := 0
		while k < n:
			if fits[k] == 0:
				k += 1
				continue
			var to := k
			while to < n and fits[to] != 0:
				to += 1
			if to - k >= ROW:
				var row := {"a": a + o, "stalls": PackedInt32Array(), "e": e, "o": o}
				for q in range(k, to):
					var p := a + e * (from + (q + 0.5) * STALL) + o * (off + STALL_LONG * 0.5)
					var id: int = out.stalls.size()
					out.stalls.append({"at": p, "o": o, "e": e, "kind": PLAIN, "paint": fits[q] == 2, "row": out.rows.size()})
					row.stalls.append(id)
					for c in corners(p, e, o):
						var cell := _cell(c)
						if not (out.cells.get(cell, PackedInt32Array()) as PackedInt32Array).has(id):
							out.cells[cell] = out.cells.get(cell, PackedInt32Array()) + PackedInt32Array([id])
				out.rows.append(row)
			k = to


## Can somebody park at p? 0 no, 1 yes, 2 and there are lines (not on gravel).
static func _fits(out: Dictionary, t: Dictionary, occ: Dictionary, edges: Dictionary, cars: CarSpots, grounds: Array, doors: Dictionary,
		p: Vector2, e: Vector2, o: Vector2) -> int:
	if not Rect2(1.4, 1.4, TILE - 2.8, TILE - 2.8).has_point(p):
		return 0
	var paint := true
	for q: Vector2 in [p + o * 2.2, p - o * 1.5]:
		var g := _paving(t, q)
		if Airfields.on_pavement(t, q) or g != GroundLayers.ASPHALT and g != GroundLayers.PAVING and g != GroundLayers.GRAVEL:
			return 0
		paint = paint and g != GroundLayers.GRAVEL
	if cars._on_road(p + o * 2.3, 0.3) or cars._on_road(p, 1.2, 0):
		return 0
	var shape := corners(p, e, o)
	var low := INF
	var high := -INF
	for q: Vector2 in [p, shape[0], shape[1], shape[2], shape[3], p + o * (STALL_LONG * 0.5 + 0.3), p + e * 1.3, p - e * 1.3]:
		if InteriorBuilder._inside_other(occ, q, -1) or cars._on_road(q, 0.15, 1):
			return 0
		if not edges.is_empty() and (StreetEdges.lift_at(edges, q) >= 0.0 or StreetParking.lift_at(edges, q) >= 0.0):
			return 0                     # the pavement, the sidewalk or the lawn of a street, or a spot at its curb
		for g: Array in grounds:
			if (g[0] as Rect2).has_point(q) and Geometry2D.is_point_in_polygon(q, g[1]):
				return 0
		var h := MapTileBuilder.height_at(t, q.x, q.y)
		low = minf(low, h)
		high = maxf(high, h)
	if high - low > 0.7:
		return 0
	var cell := _cell(p)
	for y in range(-1, 2):
		for x in range(-1, 2):
			for d: Array in doors.get(cell + Vector2i(x, y), []):
				if p.distance_to(d[0]) < d[2]:
					return 0
			for id in out.cells.get(cell + Vector2i(x, y), PackedInt32Array()):
				var other: Dictionary = out.stalls[id]
				if p.distance_to(other.at) < 7.0 and not Geometry2D.intersect_polygons(shape, corners(other.at, other.e, other.o, STALL - 0.1, STALL_LONG - 0.1)).is_empty():
					return 0
	return 2 if paint else 1


## The space at p, or {}.
static func stall_at(lots: Dictionary, p: Vector2) -> Dictionary:
	for id in lots.cells.get(_cell(p), PackedInt32Array()):
		var s: Dictionary = lots.stalls[id]
		var rel: Vector2 = p - s.at
		if absf(rel.dot(s.e)) <= STALL * 0.5 and absf(rel.dot(s.o)) <= STALL_LONG * 0.5:
			return s
	return {}


## For every door that people visit: the nearest space is for the disabled, the one beside it a hatched strip.
static func _for_the_disabled(out: Dictionary, doors: Dictionary) -> void:
	for cell: Vector2i in doors:
		for d: Array in doors[cell]:
			if not d[1]:
				continue
			var best := -1
			var near := VISITED
			for y in range(-4, 5):
				for x in range(-4, 5):
					for id in out.cells.get(cell + Vector2i(x, y), PackedInt32Array()):
						var s: Dictionary = out.stalls[id]
						var far: float = (s.at as Vector2).distance_to(d[0])
						if far < near and s.paint and s.kind == PLAIN:
							near = far
							best = id
			if best < 0:
				continue
			var has := false
			for y in range(-6, 7):
				for x in range(-6, 7):
					for id in out.cells.get(_cell(out.stalls[best].at) + Vector2i(x, y), PackedInt32Array()):
						has = has or out.stalls[id].kind == DISABLED and (out.stalls[id].at as Vector2).distance_to(out.stalls[best].at) < APART
			if has:
				continue
			var row: PackedInt32Array = out.rows[out.stalls[best].row].stalls
			if row.size() < 4:
				continue
			var k := row.find(best)
			# The strip goes beside it, on the side that is nearer to the door.
			var beside := -1
			for q: int in [k - 1, k + 1]:
				if q >= 0 and q < row.size() and out.stalls[row[q]].kind == PLAIN and out.stalls[row[q]].paint and (beside < 0
						or (out.stalls[row[q]].at as Vector2).distance_to(d[0]) < (out.stalls[row[beside]].at as Vector2).distance_to(d[0])):
					beside = q
			if beside < 0:
				continue
			out.stalls[best].kind = DISABLED
			out.stalls[row[beside]].kind = AISLE
			# In a long row a second space shares the strip.
			var other := beside + (beside - k)
			if other >= 0 and other < row.size() and out.stalls[row[other]].kind == PLAIN and out.stalls[row[other]].paint and row.size() >= 8:
				out.stalls[row[other]].kind = DISABLED


## Long rows end in a hatched tip, half as wide as a space, where there is room for it.
static func _tips(out: Dictionary, t: Dictionary, occ: Dictionary, cars: CarSpots) -> void:
	for row: Dictionary in out.rows:
		var ids: PackedInt32Array = row.stalls
		if ids.size() < LONG_ROW:
			continue
		for end: Array in [[0, -1.0], [ids.size() - 1, 1.0]]:
			var s: Dictionary = out.stalls[ids[end[0]]]
			if not s.paint:
				continue
			var e: Vector2 = s.e * float(end[1])
			var mid: Vector2 = s.at + e * (STALL * 0.5 + 0.75)
			var box := corners(mid, e, s.o, 1.2, STALL_LONG - 0.5)
			var free := true
			for q: Vector2 in [box[0], box[1], box[2], box[3], mid, mid + e * 1.2]:
				var g := _paving(t, q)
				free = free and (g == GroundLayers.ASPHALT or g == GroundLayers.PAVING) and stall_at(out, q).is_empty() \
					and not InteriorBuilder._inside_other(occ, q, -1) and not cars._on_road(q, 0.2)
			if free:
				out.marks.append({"what": "tip", "at": mid, "box": PackedVector2Array([box[0], box[1], mid + s.o * (STALL_LONG - 0.5) * 0.5])})


## One arrow each way near the ends of a lane, on the right hand side; a narrow lane has one in its middle.
static func _arrows(out: Dictionary, a: Vector2, b: Vector2, half: float, stalls: int) -> void:
	var long := a.distance_to(b)
	if stalls < 6 or long < 26.0:
		return
	var e := (b - a) / long
	var right := Vector2(-e.y, e.x)
	if half < 2.6:
		out.marks.append({"what": "arrow", "at": a + e * long * 0.5, "way": e if hash(Vector2i(a * 4.0)) % 2 == 0 else -e})
		return
	var aside := minf(half * 0.5, 1.6)
	for end: Array in [[a + e * 7.0, e], [b - e * 7.0, -e]]:
		out.marks.append({"what": "arrow", "at": (end[0] as Vector2) + right * aside * (1.0 if end[1] == e else -1.0), "way": end[1]})


## Where a lane of a lot comes out onto a street: a bar across the right half of it.
static func _ways_out(out: Dictionary, t: Dictionary, edges: Dictionary, cars: CarSpots, list: Array) -> void:
	for r: Dictionary in list:
		if not is_lane(r):
			continue
		var p: Array = r.p
		var n := p.size() / 3
		if n < 2:
			continue
		for end: Array in [[0, 1], [n - 1, n - 2]]:
			var at := Vector2(p[end[0] * 3], p[end[0] * 3 + 1])
			var before := Vector2(p[end[1] * 3], p[end[1] * 3 + 1])
			if at.distance_to(before) < 0.5 or not Rect2(3, 3, TILE - 6, TILE - 6).has_point(at) or not cars._on_road(at, 0.4, 1):
				continue
			var way := (at - before).normalized()            # out of the lot
			# Back to where the street, its sidewalk and its lawn end.
			var s := 0.0
			var total := 0.0
			for q in n - 1:
				total += Vector2(p[q * 3], p[q * 3 + 1]).distance_to(Vector2(p[q * 3 + 3], p[q * 3 + 4]))
			var stop := Vector2.INF
			while s < minf(14.0, total - 2.0):
				var here := at - way * s
				if not cars._on_road(here, 0.3, 1) and (edges.is_empty() or StreetEdges.lift_at(edges, here) < 0.0):
					stop = here - way * 0.7
					break
				s += 0.5
			if stop == Vector2.INF or _lot_near(out, stop) < 6:
				continue
			var half := float(r.w) * 0.5
			var right := Vector2(way.y, -way.x) * -1.0        # of somebody who drives out (z goes south)
			out.marks.append({"what": "bar", "a": stop + right * 0.15, "b": stop + right * (half - 0.15)})


## How many spaces there are within 45 m.
static func _lot_near(out: Dictionary, p: Vector2) -> int:
	var cnt := 0
	var cell := _cell(p)
	for y in range(-6, 7):
		for x in range(-6, 7):
			cnt += (out.cells.get(cell + Vector2i(x, y), PackedInt32Array()) as PackedInt32Array).size()
	return cnt


# ------------------------------------------------------------------ drawing

static func _piece(p: Vector2) -> int:
	return clampi(int(p.y / TILE * PIECES), 0, PIECES - 1) * PIECES + clampi(int(p.x / TILE * PIECES), 0, PIECES - 1)


static func _line(ground: GroundDrape, acc: MapTileBuilder.Acc, a: Vector2, b: Vector2, col: Color, half := LINE_HALF, up := UP) -> void:
	var pts := PackedVector2Array([a, b])
	var fr := MapTileBuilder._frame(pts)
	ground.ribbon(acc, GroundDrape.line(pts, fr[0], fr[1]), -half, half, up, up, up, col, Vector2(ORDER, MapTileBuilder.PAINT + half))


static func _shape(ground: GroundDrape, acc: MapTileBuilder.Acc, ring: PackedVector2Array, col: Color, up := UP) -> void:
	ground.patch(acc, ring, up, col, Vector2(ORDER, MapTileBuilder.PAINT + 0.05))


## The meshes of the paint, one for each piece of the tile that has some.
static func draw(lots: Dictionary, ground: GroundDrape) -> Array:
	var accs := []
	for k in PIECES * PIECES:
		accs.append(MapTileBuilder.Acc.new())
	for row: Dictionary in lots.rows:
		var ids: PackedInt32Array = row.stalls
		var e: Vector2 = row.e
		var o: Vector2 = row.o
		for k in ids.size():
			var s: Dictionary = lots.stalls[ids[k]]
			if not s.paint:
				continue
			var acc: MapTileBuilder.Acc = accs[_piece(s.at)]
			var col := BLUE if s.kind != PLAIN else WHITE
			var before: Dictionary = lots.stalls[ids[k - 1]] if k > 0 else {}
			# The line before it, in blue if either side is for the disabled; the last one closes the row.
			var first := WHITE if before.is_empty() or before.kind == PLAIN or not before.paint else BLUE
			_line(ground, acc, s.at - e * STALL * 0.5 - o * STALL_LONG * 0.5, s.at - e * STALL * 0.5 + o * STALL_LONG * 0.5, BLUE if col == BLUE else first)
			if k == ids.size() - 1 or not lots.stalls[ids[k + 1]].paint:
				_line(ground, acc, s.at + e * STALL * 0.5 - o * STALL_LONG * 0.5, s.at + e * STALL * 0.5 + o * STALL_LONG * 0.5, col)
			if s.kind == DISABLED:
				_wheelchair(ground, acc, s.at - o * 0.9, e, o)
			elif s.kind == AISLE:
				# (The lines of the spaces are its sides.)
				var box := corners(s.at, e, o)
				_hatch(ground, acc, box, BLUE, false)
				_line(ground, acc, box[0], box[1], BLUE)
				_line(ground, acc, box[2], box[3], BLUE)
	for m: Dictionary in lots.marks:
		match String(m.what):
			"tip":
				_hatch(ground, accs[_piece(m.at)], m.box, YELLOW)
			"arrow":
				_arrow(ground, accs[_piece(m.at)], m.at, m.way)
			"bar":
				_line(ground, accs[_piece(m.a)], m.a, m.b, WHITE, 0.2, ON_LANE)
	var out := []
	for acc: MapTileBuilder.Acc in accs:
		if not acc.idx.is_empty():
			out.append(acc.mesh())
	return out


## A shape with slanted stripes across it: a box (the first corner and the two beside it tell the stripes' way) or a triangle.
static func _hatch(ground: GroundDrape, acc: MapTileBuilder.Acc, shape: PackedVector2Array, col: Color, outline := true) -> void:
	for q in shape.size() if outline else 0:
		_line(ground, acc, shape[q], shape[(q + 1) % shape.size()], col)
	var x := (shape[1] - shape[0]).normalized()
	var y := x.orthogonal()
	if y.dot(shape[2] - shape[0]) < 0.0:
		y = -y
	var way := (x + y).normalized()
	var across := way.orthogonal()
	var low := INF
	var high := -INF
	var reach := 0.0
	for p in shape:
		low = minf(low, across.dot(p - shape[0]))
		high = maxf(high, across.dot(p - shape[0]))
		reach = maxf(reach, absf(way.dot(p - shape[0])))
	var d := low + 0.6
	while d < high - 0.3:
		var mid := shape[0] + across * d
		for cut in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([mid - way * (reach + 1.0), mid + way * (reach + 1.0)]), shape):
			if cut.size() >= 2 and cut[0].distance_to(cut[cut.size() - 1]) > 0.25:
				_line(ground, acc, cut[0], cut[cut.size() - 1], col, 0.05)
		d += 0.6


## The sign for a wheelchair, white on a blue square: a head, a back, a seat, a leg and the wheel.
static func _wheelchair(ground: GroundDrape, acc: MapTileBuilder.Acc, at: Vector2, e: Vector2, o: Vector2) -> void:
	# Read from the lane: up is away from it.
	var to := func(x: float, y: float) -> Vector2: return at + e * x + o * y
	var square := PackedVector2Array([to.call(-0.62, -0.62), to.call(0.62, -0.62), to.call(0.62, 0.62), to.call(-0.62, 0.62)])
	_shape(ground, acc, square, BLUE)
	var white := Color(0.92, 0.92, 0.90, 0.6)
	var up := UP + 0.004
	var head := PackedVector2Array()
	for k in 6:
		head.append(to.call(-0.06 + 0.085 * cos(k * TAU / 6.0), 0.40 + 0.085 * sin(k * TAU / 6.0)))
	_shape(ground, acc, head, white, up)
	_line(ground, acc, to.call(-0.06, 0.28), to.call(-0.02, -0.02), white, 0.04, up)           # back
	_line(ground, acc, to.call(-0.04, 0.16), to.call(0.16, 0.14), white, 0.03, up)             # arm
	_line(ground, acc, to.call(-0.02, -0.02), to.call(0.22, -0.04), white, 0.04, up)           # seat
	_line(ground, acc, to.call(0.22, -0.04), to.call(0.34, -0.30), white, 0.04, up)            # leg
	_line(ground, acc, to.call(0.34, -0.30), to.call(0.44, -0.28), white, 0.035, up)           # foot
	var last := Vector2.INF
	for k in 9:                                                                              # the wheel, open at the front
		var ang := PI * 0.62 + k * (TAU * 0.80 / 8.0)
		var p: Vector2 = to.call(-0.04 + 0.27 * cos(ang), -0.16 + 0.27 * sin(ang))
		if last != Vector2.INF:
			_line(ground, acc, last, p, white, 0.035, up)
		last = p


## An arrow on the asphalt of a lane.
static func _arrow(ground: GroundDrape, acc: MapTileBuilder.Acc, at: Vector2, way: Vector2) -> void:
	var side := Vector2(-way.y, way.x)
	_line(ground, acc, at - way * 1.1, at + way * 0.35, WHITE, 0.075, ON_LANE)
	_shape(ground, acc, PackedVector2Array([at + way * 1.1, at + way * 0.3 + side * 0.36, at + way * 0.3 - side * 0.36]), WHITE, ON_LANE)
