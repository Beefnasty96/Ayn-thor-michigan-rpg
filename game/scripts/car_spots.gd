class_name CarSpots
extends RefCounted
## Where cars stand: in driveways, in the spaces of parking lots, along the curbs of towns, at gas pumps, at mechanics, dealers and police
## stations, and left behind or wrecked on the roads. Houses without a driveway on the map get one first. The same in every
## game. Safe on worker threads.

const TILE := 1000.0
const FEW := 0.2                       ## of the cars that would stand at a military base elsewhere
const NEAR_BASE := 60.0                ## so far around its buildings
const STREETS := ["motorway", "trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street"]
const CELL := 16.0
const LANE := 2.9                    ## width of a new driveway, meters
const REACH := 42.0                  ## from the middle of a house in town to its street, at most,
const FAR := 110.0                   ## and in the country
const STALL := 2.75                  ## as AllMartExterior paints them
const STALL_LONG := 5.4
const TOWN := 1.35                   ## StreetData.Town from which on it is a town, below it are suburbs
const COUNTRY := 0.55                ## and below this the country

## How many of the places have a car.
const AT_HOUSE := 0.55
const SECOND := 0.24
const AT_FARM := 0.85                ## in the country
const IN_YARD := 0.65                ## there, without a driveway
const IN_LOT := 0.13
const AT_CURB := 0.030
const BESIDE := 11.0                 ## from a car at the curb to the middle of a marked spot, at least
const IN_BAY := 0.26                 ## in the marked spots of business streets
## Cars left on the road per 100 m of it.
const CRASH := 0.030                 ## of the crossings in a town have two cars in each other, half as many in the country,
const AT_EXIT := 0.07                ## of the ways out of a parking lot have one or two that didn't make it out,
const ON_RAMP := 0.45                ## and per 100 m of a highway ramp there is this often a line of cars that got stuck
const LEFT := {"motorway": 0.30, "trunk": 0.26, "primary": 0.24, "secondary": 0.16, "tertiary": 0.14, "residential": 0.06, "unclassified": 0.05, "living_street": 0.05}

var t: Dictionary
var occ: Dictionary
var plans: Array
var town: StreetData.Town
var ride := {}
var edges := {}                      ## the curbs and sidewalks, see StreetEdges
var in_bay := false                  ## the car that is put now goes in a marked spot at the curb
var trunks := {}
var runs: Array = []
var bases := []                        ## boxes around the buildings of military bases, see _at_a_base()
var fences := {}                     ## CELL -> [a, b, ...]
var roads := {}                      ## CELL -> [[a, b, half width, is it a street, number of the road], ...]
var lanes := []                      ## the new driveways: {"line": from the street to its end, "bi", "road", "garage": building or -1}
var on_map := []                     ## those that the map has, the same way
var taken := {}                      ## CELL -> [[a, b, half width], ...] of the cars and boats
var owners := {}                     ## building -> cars its people have
var grounds := []                    ## [box, outline] of the places where nobody parks
var any_road := false                ## _street_ahead() may find service roads too
var _steps_at := {}                  ## CELL -> [[door, end of its steps], ...] of trailers
var marked := {}                     ## CELL -> [middle of each marked spot of business streets]
var special := []                    ## [place, what] of police stations, mechanics, dealers...
var out: Array = []
var dealt := {}                      ## the numbers of the spaces that are a car dealer's: nobody else parks there


func _init(tile: Dictionary, occ_: Dictionary, plans_: Array) -> void:
	t = tile
	occ = occ_
	plans = plans_


func _rng(p: Vector2, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi((t.i * TILE + p.x) * 4.0), roundi(((t.j + 1) * TILE - p.y) * 4.0), salt))
	return rng


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())


# ------------------------------------------------------------------ driveways

## Gives houses driveways: new roads in the tile. Before StreetEdges.plan(), which lowers the curbs for them.
func drives() -> void:
	if t.get("open_water", false):
		return
	town = StreetData.town(t.i, t.j)
	var list: Array = t.vec.get("roads", [])
	for r in list.size():
		_know(list[r], r)
	var garages := {}
	for bi in plans.size():
		if not plans[bi].is_empty() and plans[bi].kind == "house":
			_drive(bi, garages)
	_find_mapped()


func _know(rd: Dictionary, number: int) -> void:
	var cls := String(rd.c)
	var street := cls in STREETS or cls == "rail"
	if not street and not cls in ["service", "track"]:
		return
	var p: Array = rd.p
	for q in range(0, p.size() - 3, 3):
		var a := Vector2(p[q], p[q + 1])
		var b := Vector2(p[q + 3], p[q + 4])
		var piece := [a, b, float(rd.w) * 0.5, street, number, rd.has("br") or rd.has("lk") or cls in ["motorway", "rail"]]
		var n := maxi(1, ceili(a.distance_to(b) / (CELL * 0.5)))
		var last := {}
		for k in n + 1:
			var m := a.lerp(b, float(k) / n)
			for d: Vector2 in [Vector2(-6, -6), Vector2(6, -6), Vector2(-6, 6), Vector2(6, 6)]:
				last[_cell(m + d)] = true
		for c: Vector2i in last:
			if not roads.has(c):
				roads[c] = []
			roads[c].append(piece)


## The nearest piece of a street to p: [distance to its middle, point, piece], or [].
func _street(p: Vector2, far: float) -> Array:
	var best := []
	var near := far
	var home := _cell(p)
	var r := 0
	while (r - 1) * CELL < near:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				for piece: Array in roads.get(home + Vector2i(x, y), []):
					if not piece[3]:
						continue
					var q := Geometry2D.get_closest_point_to_segment(p, piece[0], piece[1])
					var d := q.distance_to(p)
					if d < near:
						near = d
						best = [d, q, piece]
		r += 1
	return best


## Within `more` meters of a road at p? what: 0 any, 1 only streets, 2 only lanes. but: the number of a road that doesn't count.
func _on_road(p: Vector2, more: float, what := 0, but := -1) -> bool:
	for piece: Array in roads.get(_cell(p), []):
		if what == 1 and not piece[3] or what == 2 and piece[3] or piece[4] == but:
			continue
		if Geometry2D.get_closest_point_to_segment(p, piece[0], piece[1]).distance_to(p) < float(piece[2]) + more:
			return true
	return false


static func _middle(ring: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in ring:
		c += p
	return c / ring.size()


## The driveway of a home in a trailer park goes beside it as far as the door, or before one of its ends if it stands along the road. Its
## road is often one that the map calls a service road.
func _park_drive(bi: int, c: Vector2) -> void:
	var mh: Dictionary = t.vec.buildings[bi].mh
	var rng := _rng(c, 1819)
	if rng.randf() > 0.93:
		return
	for y in range(-1, 2):
		for k in range(-1, 2):
			for piece: Array in roads.get(_cell(c) + Vector2i(k, y), []):
				if not piece[3] and not t.vec.roads[piece[4]].has("drive"):
					var q := Geometry2D.get_closest_point_to_segment(c, piece[0], piece[1])
					var short := 0.0
					var p: Array = t.vec.roads[piece[4]].p
					for e in range(0, p.size() - 3, 3):
						short += Vector2(p[e], p[e + 1]).distance_to(Vector2(p[e + 3], p[e + 4]))
					if short < 30.0 and TrailerParks.away(mh, q) < 4.0:
						return                      # the map has one
	var tries := []                              # [the way out, across it, x of the lane, how far out the home goes, how far back the lane goes]
	var half := Vector2(float(mh.long), float(mh.wide)) * 0.5
	var steps := TrailerParks.steps_out(mh)
	var door := Vector2(-mh.ay)
	var front := Vector2(-mh.ax)
	var beside := [[front, door, half.y + steps + LANE * 0.5 + 0.1, half.x, half.x - lerpf(4.0, minf(9.0, mh.long * 0.6), rng.randf())],
		[front, -door, half.y + 0.45 + LANE * 0.5, half.x, half.x - lerpf(4.0, minf(9.0, mh.long * 0.6), rng.randf())],
		[front, door, half.y + steps + LANE * 0.5 + 0.1, half.x, half.x - 1.0]]
	var along := []
	for s: float in [1.0, -1.0]:
		along.append([door, front, (half.x + 0.55 + LANE * 0.5) * s, half.y, -half.y * 0.4])
	tries = along + beside if mh.side else beside + along
	any_road = true
	for a: Array in tries:
		var f: Vector2 = a[0]
		var from: Vector2 = c + (a[1] as Vector2) * a[2] + f * a[3]
		var hit: Variant = _street_ahead(from, f, 26.0)
		if hit == null:
			continue
		var line := PackedVector2Array([hit, c + (a[1] as Vector2) * a[2] + f * a[4]])
		var wide := _half_at(hit)
		if line[0].distance_to(line[1]) - wide < 6.2 or not _is_free(line, wide, -1) or _at_steps(line, bi):
			continue
		_make_lane(line, bi, 1.0, rng, -1)
		break
	any_road = false


## Half the width of the road at p.
func _half_at(p: Vector2) -> float:
	var wide := 2.5
	for piece: Array in roads.get(_cell(p), []):
		if Geometry2D.get_closest_point_to_segment(p, piece[0], piece[1]).distance_to(p) < 0.1:
			wide = piece[2]
	return wide


## Would a driveway go over the steps of a door of a trailer?
func _at_steps(line: PackedVector2Array, _bi: int) -> bool:
	if _steps_at.is_empty():
		_steps_at[Vector2i(-99, -99)] = []
		for n in plans.size():
			if t.vec.buildings[n].has("mh") and not plans[n].is_empty():
				for d: Dictionary in InteriorBuilder.all_doors(plans[n]):
					var out: Vector2 = -(d["in"] as Vector2)
					var deep := TrailerParks.steps_out(t.vec.buildings[n].mh) if is_same(d, plans[n]) else TrailerParks.STEPS
					var way := [d.c, d.c + out * (deep - 0.35)]
					for k: Vector2i in {_cell(way[0]): 1, _cell(way[1]): 1}:
						_steps_at.get_or_add(k, []).append(way)
	var a := line[0]
	var b := line[1]
	var n := ceili(a.distance_to(b) / 8.0)
	for q in n + 1:
		var home := _cell(a.lerp(b, float(q) / n))
		for y in range(-1, 2):
			for x in range(-1, 2):
				for way: Array in _steps_at.get(home + Vector2i(x, y), []):
					var near := Geometry2D.get_closest_points_between_segments(a, b, way[0], way[1])
					if near[0].distance_to(near[1]) < LANE * 0.5 + (0.75 if absf((way[1] - way[0]).normalized().dot((b - a).normalized())) > 0.5 else 0.0):
						return true
	return false


func _drive(bi: int, garages: Dictionary) -> void:
	var ring: PackedVector2Array = occ.rings[bi]
	var c := _middle(ring)
	if not Rect2(0, 0, TILE, TILE).has_point(c):
		return
	if t.vec.buildings[bi].has("mh"):
		_park_drive(bi, c)
		return
	var how := town.at(c)
	var s := _street(c, REACH if how > COUNTRY else FAR)
	if s.is_empty() or s[2][5]:
		return
	# The walls are square to each other: the way out is the one of them that looks most at the street.
	var to: Vector2 = ((s[1] as Vector2) - c).normalized()
	var e := Vector2.RIGHT
	var longest := 0.0
	for q in ring.size():
		var d := ring[(q + 1) % ring.size()] - ring[q]
		if d.length() > longest:
			longest = d.length()
			e = d.normalized()
	var f := e
	for d: Vector2 in [-e, e.orthogonal(), -e.orthogonal()]:
		if d.dot(to) > f.dot(to):
			f = d
	var along: Vector2 = ((s[2][1] as Vector2) - (s[2][0] as Vector2)).normalized()
	if absf(f.dot(along)) > 0.5:
		return
	var x := Vector2(-f.y, f.x)
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		var q := Vector2((p - c).dot(x), (p - c).dot(f))
		lo = lo.min(q)
		up = up.max(q)
	# One on the map already?
	for y in range(-2, 3):
		for k in range(-2, 3):
			for piece: Array in roads.get(_cell(c) + Vector2i(k, y), []):
				if not piece[3]:
					var q: Vector2 = Geometry2D.get_closest_point_to_segment(c, piece[0], piece[1]) - c
					if Vector2(maxf(absf(q.dot(x) - (lo.x + up.x) * 0.5) - (up.x - lo.x) * 0.5, 0.0), maxf(absf(q.dot(f) - (lo.y + up.y) * 0.5) - (up.y - lo.y) * 0.5, 0.0)).length() < 5.0:
						return
	var rng := _rng(ring[0], 1801)
	if rng.randf() > 0.86:
		return
	var tries := []                      # [x of the lane, how far it goes, garage: [x, y of its front] or []]
	var garage := _garage(c, x, f, lo, up, garages)
	if not garage.is_empty():
		var gx: float = garage[0]
		var side := 1.0 if gx > (lo.x + up.x) * 0.5 else -1.0
		var by := (up.x + LANE * 0.5 + 0.35) if side > 0.0 else (lo.x - LANE * 0.5 - 0.35)
		tries.append([maxf(gx, by) if side > 0.0 else minf(gx, by), garage[1] + 0.25, [gx, garage[1] + 0.25, garage[2]]])
	var sides := [1.0, -1.0]
	if rng.randf() < 0.5:
		sides.reverse()
	for side: float in sides:
		tries.append([(up.x + LANE * 0.5 + 0.35) if side > 0.0 else (lo.x - LANE * 0.5 - 0.35), lerpf(up.y, lo.y, rng.randf_range(0.25, 0.75)), []])
	var door := ((plans[bi].c as Vector2) - c).dot(x)
	for side: float in sides:
		var at := (up.x - LANE * 0.5 - 0.1) if side > 0.0 else (lo.x + LANE * 0.5 + 0.1)
		if absf(at - door) > LANE * 0.5 + 0.9:
			tries.append([at, up.y + 0.7, []])
	for a: Array in tries:
		var from: Vector2 = c + x * a[0] + f * up.y
		var hit: Variant = Geometry2D.line_intersects_line(from, f, s[2][0], along)
		if hit == null or (hit as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(hit, s[2][0], s[2][1])) > 1.0:
			hit = _street_ahead(from, f, FAR)
			if hit == null:
				continue
		var line := PackedVector2Array([hit])
		var end := float(a[1])
		var start := ((hit as Vector2) - c).dot(f) - float(s[2][2])
		if start - end < 6.2:
			continue
		if not a[2].is_empty() and absf(a[2][0] - a[0]) > 0.8:
			if start - end < 9.0:
				continue
			line.append(c + x * a[0] + f * (end + 5.5))
			line.append(c + x * a[2][0] + f * (end + 1.6))
			line.append(c + x * a[2][0] + f * end)
		else:
			line.append(c + x * a[0] + f * end)
		if not _is_free(line, float(s[2][2]), a[2][2] if not a[2].is_empty() else -1):
			continue
		if not a[2].is_empty():
			garages[a[2][2]] = true
		_make_lane(line, bi, how, rng, a[2][2] if not a[2].is_empty() else -1)
		return


## Where the next street is, going from p along f.
func _street_ahead(p: Vector2, f: Vector2, far: float) -> Variant:
	var d := 1.0
	while d < far:
		var q := p + f * d
		for piece: Array in roads.get(_cell(q), []):
			if piece[3] or any_road and not t.vec.roads[piece[4]].has("drive"):
				if piece[5]:
					return null
				var hit: Variant = Geometry2D.segment_intersects_segment(q - f * 1.0, q + f * 4.0, piece[0], piece[1])
				if hit != null and absf(f.dot(((piece[1] as Vector2) - (piece[0] as Vector2)).normalized())) < 0.5:
					return hit
		d += 4.0
	return null


## A garage that belongs to a house: [x of its middle, y of its front, building], or [].
func _garage(c: Vector2, x: Vector2, f: Vector2, lo: Vector2, up: Vector2, used: Dictionary) -> Array:
	var best := []
	var least := 26.0
	var home := Vector2i((c / 8.0).floor())
	var seen := {}
	for cy in range(-3, 4):
		for cx in range(-3, 4):
			for gi: int in occ.cells.get(home + Vector2i(cx, cy), []):
				if seen.has(gi) or used.has(gi):
					continue
				seen[gi] = true
				var cls := String(t.vec.buildings[gi].c)
				if cls != "garage" and not (not plans[gi].is_empty() and plans[gi].kind == "garage"):
					continue
				var ring: PackedVector2Array = occ.rings[gi]
				var m := _middle(ring) - c
				var front := -INF
				for p in ring:
					front = maxf(front, (p - c).dot(f))
				var d := m.length()
				if d < least and absf(m.dot(x)) < maxf(-lo.x, up.x) + 9.0:
					least = d
					best = [m.dot(x), front, gi]
	return best


## Nothing in the way of a lane? half: of the street it starts on. to: the garage it may touch.
func _is_free(line: PackedVector2Array, half: float, to: int) -> bool:
	var gone := 0.0
	var last := NAN
	for q in line.size() - 1:
		var long := line[q].distance_to(line[q + 1])
		var e := (line[q + 1] - line[q]) / maxf(long, 0.01)
		var o := e.orthogonal()
		var n := maxi(1, ceili(long / 1.2))
		for k in n + 1:
			var p := line[q] + e * long * k / n
			var on := gone + long * k / n
			for x: float in [-LANE * 0.5 - 0.1, 0.0, LANE * 0.5 + 0.1]:
				var a := p + o * x
				if a.x < 1.0 or a.y < 1.0 or a.x > TILE - 1.0 or a.y > TILE - 1.0:
					return false
				if on < half + 0.5:
					continue
				if InteriorBuilder._inside_other(occ, a, to):
					return false
				if on > half + 2.5 and _on_road(a, 0.5):
					return false
			if on > half + 1.0:
				var h := MapTileBuilder.height_at(t, p.x, p.y)
				if not is_nan(last) and absf(h - last) > 0.34:
					return false
				last = h
				var m: int = t.m
				if (t.lc as PackedByteArray)[clampi(int(p.y / TILE * m), 0, m - 1) * m + clampi(int(p.x / TILE * m), 0, m - 1)] & 127 in [GroundPaint.WATER, GroundPaint.WETLAND]:
					return false
		gone += long
	return true


func _make_lane(line: PackedVector2Array, bi: int, how: float, rng: RandomNumberGenerator, garage: int) -> void:
	var p := []
	var pts := PackedVector2Array()
	for q in line.size() - 1:
		var n := maxi(1, ceili(line[q].distance_to(line[q + 1]) / 9.0))
		for k in n:
			pts.append(line[q].lerp(line[q + 1], float(k) / n))
	pts.append(line[-1])
	for a in pts:
		p.append_array([a.x, a.y, MapTileBuilder.height_at(t, a.x, a.y)])
	var dirt := how < COUNTRY and rng.randf() < 0.55
	var rd := {"c": "track" if dirt else "service", "w": LANE, "p": p, "drive": true}
	if not t.vec.has("roads"):
		t.vec["roads"] = []
	t.vec.roads.append(rd)
	_know(rd, t.vec.roads.size() - 1)
	lanes.append({"line": line, "bi": bi, "road": rd, "garage": garage})
	# No trees and no tall grass on it.
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	var from := pts[0]
	for q in range(1, pts.size()):
		var n := maxi(1, ceili(from.distance_to(pts[q]) / 1.5))
		var o := (pts[q] - from).normalized().orthogonal()
		for k in n + 1:
			for x: float in [-1.7, 0.0, 1.7]:
				var a := (from.lerp(pts[q], float(k) / n) + o * x) / TILE * m
				if a.x >= 0.0 and a.y >= 0.0 and a.x < m and a.y < m:
					lc[int(a.y) * m + int(a.x)] |= GroundPaint.NO_VEG
		from = pts[q]
	t.lc = lc


# ------------------------------------------------------------------ cars

## After everything else is in its place. res: what the tile has so far. Returns [{"id", "kind", "look", "at": tile-local, "yaw",
## "how": see CarState.found(), "home": building or ""}, ...]
func park(res: Dictionary, runs_: Array, lots: Dictionary) -> Array:
	if t.get("open_water", false):
		return []
	ride = res.ride
	edges = ride.get("edges", {})
	trunks = res.get("trunks", {})
	runs = runs_
	for b: Dictionary in res.get("boats", []):
		var f := Vector2(-sin(b.yaw), -cos(b.yaw)) * float(BoatCatalog.ALL[b.kind].long) * 0.5
		_take_place(b.at - f, b.at + f, float(BoatCatalog.ALL[b.kind].wide) * 0.5)
	_stands_about()
	grounds = grounds_of(t)
	_find_special()
	for car: Dictionary in res.get("vulvalean", {}).get("waiting", []):
		var rng := _rng(car.at, 1806)
		_put(_kind(car.at, rng), car.at, car.way, "bent" if car.bent else "shop", _keeper(car.at), rng, 0.1)
	_engines()
	_on_base()
	_at_dealers(lots)
	_at_houses()
	for p: Vector2 in (res.get("storage", {}) as Dictionary).get("wolves", []):
		_take_place(p - Vector2(0.4, 0), p + Vector2(0.4, 0), 1.6)
	_haulers(res.get("allmart", {}).get("trailers", PackedVector2Array()))
	_at_pumps(res.get("gas", {}).get("pumps", []))
	_on_lots(res.get("allmart", {}).get("corrals", PackedVector2Array()), lots)
	for spot: Dictionary in res.get("parking", []):
		var cell := _cell(spot.at)
		marked[cell] = marked.get(cell, []) + [spot.at]
		var rng := _rng(spot.at, 1805)
		if rng.randf() < IN_BAY:
			var kind := _kind(spot.at, rng)
			for _try in 3:
				if float(CarCatalog.shape(kind).long) < float(spot.get("long", 6.0)) + 0.4:
					break
				kind = _kind(spot.at, rng)
			if float(CarCatalog.shape(kind).long) < float(spot.get("long", 6.0)) + 0.4:
				in_bay = true
				_put(kind, spot.at, Vector2(-sin(spot.yaw), -cos(spot.yaw)) * (1.0 if rng.randf() < 0.8 else -1.0), "lot", "", rng, 0.3)
				in_bay = false
	_along_roads()
	_crashes(lots)
	res["trailers"] = _trailers()
	_in_units()
	return out


## Fire engines behind their doors (Firehouse.engines): nothing else can stand there, and their floor is that of the hall.
func _engines() -> void:
	for bi in plans.size():
		for e: Dictionary in plans[bi].get("engines", []):
			var way: Vector2 = e.to
			_take_place(e.at - way * float(e.deep) * 0.5, e.at + way * float(e.deep) * 0.5, float(e.wide) * 0.5)
			# (Whoever parks before a fire station is towed.)
			_take_place(e.door.c + way * 1.0, e.door.c + way * 7.0, float(e.door.w) * 0.5)
			out.append({"id": "%d_%d_f%d_%d" % [t.i, t.j, bi, int(e.n)], "kind": e.kind, "look": e.get("look", maxi(CarCatalog.ENGINES.find(Firehouse.paint(plans[bi].hosp)), 0)), "at": e.at, "yaw": atan2(-way.x, -way.y),
				"how": "fleet", "home": "%d_%d_%d" % [t.i, t.j, bi]})
			if not e.has("outside"):
				out[-1]["floor"] = float(plans[bi].floor)


## Beside a building of a base? There are only a few cars.
func _at_a_base(p: Vector2) -> bool:
	if bases.is_empty():
		bases.append(Rect2())
		for h: Dictionary in Hospital.near(Vector2i(t.i, t.j), NEAR_BASE, Military.SET):
			if h.k != "g":
				var b: Rect2 = h.box
				bases.append(Rect2(b.position.x - t.i * TILE, (t.j + 1) * TILE - b.end.y, b.size.x, b.size.y).grow(NEAR_BASE))
	return bases.any(func(b: Rect2): return b.has_point(p))


## Rows of army trucks in the yards of a base (Military), and what else stands on its ground.
func _on_base() -> void:
	for h: Dictionary in Military.grounds(Vector2i(t.i, t.j)):
		for th: Array in h.get("things", []):
			var p := Hospital._local(t, h, Vector2(th[1], th[2]))
			var way := Hospital._way(th[3])
			var size: Array = MilitaryThings.ALL[th[0]]
			_take_place(p - way * float(size[2]) * 0.5, p + way * float(size[2]) * 0.5, float(size[0]) * 0.5)
		for c: Array in h.get("cars", []):
			var p := Hospital._local(t, h, Vector2(c[1], c[2]))
			if not Rect2(0, 0, MapTileBuilder.TILE, MapTileBuilder.TILE).has_point(p) or InteriorBuilder._inside_other(occ, p, -1):
				continue
			var rng := _rng(p, 1947)
			if _put(c[0], p, Hospital._way(c[3]), "fleet", "", rng, 0.05):
				out[-1]["look"] = Firehouse.luck(h, "color") % 3 if h.a != "f" else 1


# ------------------------------------------------------------------ boats on trailers

## Next to the driveways and in the yards of people who have a boat, the sooner the more water there is around, and at marinas and ramps.
## Last of all, so that the cars stand where they always did.
func _trailers() -> Array:
	var list := []
	var water := 0.0
	for wb: Dictionary in ride.get("water", []):
		water += 1.0 if wb.k in ["l", "g"] else 0.4
	water = minf(water, 2.0)
	for l: Dictionary in lanes + on_map:
		var line: PackedVector2Array = l.line
		var end := line[-1]
		var rng := _rng(end, 1811)
		if rng.randf() > (0.075 if town.at(end) <= COUNTRY else 0.028) * (1.0 + water):
			continue
		var e := (end - line[-2]).normalized()
		var one := _boat_on(rng)
		var back := rng.randf() < 0.75                 # backed in, its tongue to the street
		for off: Vector2 in [Vector2(-1.0, 3.1), Vector2(-1.0, -3.1), Vector2(1.5, 3.4), Vector2(1.5, -3.4), Vector2(-4.5, 3.2), Vector2(-4.5, -3.2), Vector2(6.0, 4.5), Vector2(6.0, -4.5)]:
			var flip := 1.0 if rng.randf() < 0.5 else -1.0
			var way := (-e if back else e).rotated(rng.randf_range(-0.12, 0.12))
			if _put_trailer(list, one, end - e * (3.0 - off.x) + e.orthogonal() * off.y * flip, way, "%d_%d_%d" % [t.i, t.j, l.bi]):
				break
	for p: Dictionary in t.vec.get("places", []):
		var k := String(p.k)
		if not (k.contains("marina") or k.contains("boat")) or k.contains("tour") or k.contains("charter"):
			continue
		var c := Vector2(p.p[0], p.p[1])
		var rng := _rng(c, 1812)
		var way := Vector2.from_angle(rng.randf() * TAU)
		var left := rng.randi_range(1, 2) if k.contains("ramp") else rng.randi_range(3, 7)
		for trial in 50:
			if left <= 0:
				break
			# In rows, all the same way.
			var at := c + way * ((trial / 10) * 9.5 - 19.0) + way.orthogonal() * ((trial % 10) * 3.4 - 15.3)
			if not _on_road(at, 0.4) and rng.randf() < 0.6 and _put_trailer(list, _boat_on(rng), at, way.rotated(rng.randf_range(-0.06, 0.06)), "", "lot"):
				left -= 1
	return list


## A trailer and what is on it, if anything.
func _boat_on(rng: RandomNumberGenerator) -> Dictionary:
	var kind := BoatCatalog.pick_motor("l" if rng.randf() < 0.75 else "r", rng.randf())
	var one := {"kind": BoatCatalog.ALL[kind].trailer}
	var boat := {"kind": kind, "look": BoatCatalog.pick_look(kind, rng.randf()), "number": rng.randi() % 100000, "wear": rng.randf() * rng.randf() * 0.85 + 0.06, "from": "trailer"}
	if rng.randf() > 0.15:
		one["boat"] = boat
	return one


## What people walk on to the doors of a house: [door, some meters before it], ...
func _walks(home: String) -> Array:
	if home == "":
		return []
	var plan: Dictionary = plans[int(home.get_slice("_", 2))]
	return InteriorBuilder.all_doors(plan).map(func(d): return [d.c, d.c - (plan["in"] as Vector2) * 9.0])


func _put_trailer(list: Array, one: Dictionary, at: Vector2, way: Vector2, home: String, from := "trailer") -> bool:
	var k: Dictionary = Trailer.KINDS[one.kind]
	var front: float = Trailer.TONGUE - float(k.winch)
	var back: float = k.tail
	var wide := float(k.track) + 0.15
	if one.has("boat"):
		var s: Dictionary = BoatCatalog.ALL[one.boat.kind]
		back = maxf(back, float(k.winch) + 0.12 + float(s.long) + 0.45)
		wide = maxf(wide, float(s.wide) * 0.5)
	var half := (front + back) * 0.5
	var mid := at + way * (front - back) * 0.5
	if not _room(mid, way, half, wide, 0.45, false):
		return false
	for q in 5:
		if _on_road(at + way * lerpf(-back, front, q / 4.0), wide * 0.6):
			return false                         # nor in the driveway
	for d: Array in _walks(home):
		var near := Geometry2D.get_closest_points_between_segments(mid - way * half, mid + way * half, d[0], d[1])
		if near[0].distance_to(near[1]) < wide + 0.8:
			return false                         # nor across the way to the door
	_take_place(mid - way * half, mid + way * half, wide)
	var item := one.duplicate(true)
	item.merge({"id": "%d_%d_t%d" % [t.i, t.j, list.size()], "at": at, "yaw": atan2(-way.x, -way.y), "home": home})
	if item.has("boat"):
		item.boat["home"] = home
		item.boat["from"] = from
	list.append(item)
	return true


## The cars people keep in storage units (SelfStorage). They have numbers of their own, so that all others keep theirs.
func _in_units() -> void:
	for s: Dictionary in t.get("sto", []):
		for bi: int in s.bis:
			var sto: Dictionary = t.vec.buildings[bi].sto
			for n in (sto.units as Array).size():
				var u: Dictionary = sto.units[n]
				if not u.has("car"):
					continue
				var side: int = u.ways[0][0]
				var into := RoomSurvey.inward(side)
				var c := (u.r as Rect2).get_center()
				var at := Vector2(float(u.ways[0][1]), u.r.position.y if side == 0 else u.r.end.y) if side in [0, 2] else Vector2(u.r.end.x if side == 1 else u.r.position.x, float(u.ways[0][1]))
				at += into * (SelfStorage.WALL * 0.5 + float(u.car.gap) + float(u.car.long) * 0.5)
				if not (u.r as Rect2).has_point(at):
					at = c
				var way: Vector2 = (sto.ex * into.x + sto.ey * into.y) * (-1.0 if u.car.nose else 1.0)
				out.append({"id": "%d_%d_u%d_%d" % [t.i, t.j, bi, n], "kind": u.car.kind, "look": int(u.car.look) % 60, "at": SelfStorage.frame(sto).to_uv(at), "yaw": atan2(-way.x, -way.y),
					"how": "stored", "home": "", "floor": float(sto.z)})


## Silos and machines of farms, tents and huts of campgrounds: no building, but in the way.
func _stands_about() -> void:
	for o: Array in t.get("yard_things", []):
		_take_place(o[0] - Vector2(0.05, 0.0), o[0] + Vector2(0.05, 0.0), o[1])
	for f: Dictionary in t.get("farms", []):
		for o: Dictionary in f.get("silos", []) + f.get("props", []):
			_take_place(o.p - Vector2(0.05, 0.0), o.p + Vector2(0.05, 0.0), float(o.r))
	var seen := {}
	var keep: Dictionary = t.get("camps", {}).get("keep", {})
	for cell: Vector2i in keep:
		for it: Array in keep[cell]:                # [middle, way of its x, half its size]
			if seen.has(it[0]):
				continue
			seen[it[0]] = true
			var x: Vector2 = it[1]
			var half: Vector2 = it[2]
			if half.x < half.y:
				x = x.orthogonal()
				half = Vector2(half.y, half.x)
			var along := x * maxf(half.x - half.y, 0.05)
			_take_place(it[0] - along, it[0] + along, half.y)


## Stadiums, and what schools have to play on: [box, outline], tile-local.
static func grounds_of(t: Dictionary) -> Array:
	var rings := Stadium.grounds(t, 0.5)
	for e: Array in Schools.fields_on(Vector2i(t.i, t.j)):
		var f: Array = e[1]                    # [kind, x, y, degrees, length, width, ...], a diamond from home plate
		var c := Hospital._local(t, e[0], Vector2(f[1], f[2]))
		var d := Hospital._way(f[3])
		var side := d.orthogonal()
		if f[0] == "ball":
			rings.append(PackedVector2Array([c, c + (d + side) * 14.0, c + d * 28.0, c + (d - side) * 14.0]))
			continue
		d *= float(f[4]) * 0.5
		side *= float(f[5]) * 0.5
		rings.append(PackedVector2Array([c - d - side, c + d - side, c + d + side, c - d + side]))
	return rings.map(func(ring): return [Stadium.box_of(ring), ring])


## How the people of a place drive: 0 town, 1 suburbs, 2 country.
func _where(p: Vector2) -> int:
	var how := town.at(p)
	return 0 if how > TOWN else 1 if how > COUNTRY else 2


func _find_special() -> void:
	for bi in plans.size():
		if plans[bi].is_empty():
			continue
		var c: Vector2 = plans[bi].c
		match String(plans[bi].kind):
			"police": special.append([c, "police", 55.0])
			"clinic": special.append([c, "clinic", 30.0])
			"mechanic", "auto_service": special.append([c, "shop", 34.0, "%d_%d_%d" % [t.i, t.j, bi]])
			"hotel", "lobby": special.append([c, "taxi", 40.0])
			"warehouse": special.append([c, "parcels", 45.0])
			_:
				if plans[bi].kind == Hospital.KIND:
					special.append([c, "ambulance", 60.0])
	for p: Dictionary in t.vec.get("places", []):
		var k := String(p.k)
		if k.contains("shipping") or k.contains("post_office"):
			special.append([Vector2(p.p[0], p.p[1]), "parcels", 40.0])


## What a place is known for, or "".
func _what(p: Vector2) -> String:
	for s: Array in special:
		if p.distance_squared_to(s[0]) < s[2] * s[2]:
			return s[1]
	return ""


## The mechanic who has the keys of the cars before the shop: a building, or "".
func _keeper(p: Vector2) -> String:
	for s: Array in special:
		if s.size() > 3 and p.distance_squared_to(s[0]) < s[2] * s[2]:
			return s[3]
	return ""


func _shop_near(p: Vector2) -> int:
	var best := -1
	var far := 45.0
	for bi in plans.size():
		if plans[bi].is_empty() or plans[bi].kind == "house":
			continue
		var d := p.distance_to(plans[bi].c)
		if d < far:
			far = d
			best = bi
	return best


func _kind(p: Vector2, rng: RandomNumberGenerator) -> String:
	var r := rng.randf()
	match _what(p):
		"police": if r < 0.6: return "police" if r < 0.28 else "sheriff" if r < 0.45 else "trooper"
		"ambulance": if r < 0.22: return "ambulance"
		"clinic": if r < 0.04: return "ambulance"
		"taxi": if r < 0.14: return "taxi"
		"parcels": if r < 0.24: return ["upset", "fedup", "scamazon", "poomaster"][int(r / 0.06)]
	return CarCatalog.pick(_where(p), rng.randf())


## Puts a car there if there is room. way: where it looks. more: free space it wants around it.
## tight: it may touch what stands there already (after a crash).
func _put(kind: String, at: Vector2, way: Vector2, how: String, home: String, rng: RandomNumberGenerator, more := 0.35, on_street := false,
		tight := false) -> bool:
	var s := CarCatalog.shape(kind)
	var half := float(s.long) * 0.5
	var wide := float(s.wide) * 0.5
	if how != "fleet" and _at_a_base(at) and rng.randf() > FEW:
		return false
	if not _room(at, way, half, wide, more, on_street, tight):
		return false
	_take_place(at - way * half, at + way * half, wide)
	out.append({"id": "%d_%d_c%d" % [t.i, t.j, out.size()], "kind": kind, "look": rng.randi() % 60, "at": at, "yaw": atan2(-way.x, -way.y), "how": how, "home": home})
	return true


func _take_place(a: Vector2, b: Vector2, wide: float) -> void:
	var c := _cell((a + b) * 0.5)
	if not taken.has(c):
		taken[c] = []
	taken[c].append([a, b, wide])


static func _box(a: Vector2, b: Vector2, wide: float) -> PackedVector2Array:
	var side := (b - a).normalized().orthogonal() * wide
	return PackedVector2Array([a + side, b + side, b - side, a - side])


func _room(at: Vector2, way: Vector2, half: float, wide: float, more: float, on_street: bool, tight := false) -> bool:
	var a := at - way * half
	var b := at + way * half
	if not Rect2(4, 4, TILE - 8, TILE - 8).has_point(at):
		return false
	var cell := _cell(at)
	for y in range(-1, 2):
		for x in range(-1, 2):
			for o: Array in taken.get(cell + Vector2i(x, y), []):
				if tight:
					# Bumper to door is fine, as long as the two aren't in each other.
					if not Geometry2D.intersect_polygons(_box(a, b, wide + 0.03), _box(o[0], o[1], float(o[2]) + 0.03)).is_empty():
						return false
					continue
				if Geometry2D.segment_intersects_segment(a, b, o[0], o[1]) != null:
					return false
				var near := Geometry2D.get_closest_points_between_segments(a, b, o[0], o[1])
				if near[0].distance_to(near[1]) < wide + float(o[2]) + more:
					return false
	var side := way.orthogonal()
	var lo := INF
	var up := -INF
	for k in range(-2, 3):
		for q in range(-1, 2):
			var p := at + way * (half + 0.1) * k * 0.5 + side * (wide + 0.12) * q
			if InteriorBuilder._inside_other(occ, p, -1) or not on_street and (_on_road(p, -0.1, 1) or not in_bay and _on_pavement(p)):
				return false
			for g: Array in grounds:
				if (g[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, g[1]):
					return false
			if q != 0:
				var h := MapTileBuilder.height_at(t, p.x, p.y)
				lo = minf(lo, h)
				up = maxf(up, h)
	if up - lo > half * 0.36 or not RideSurface.water_at(ride, at.x, at.y).is_empty():
		return false
	for d: PackedVector2Array in t.get("decks", []):
		if absf(d[0].x - at.x) < 14.0 and absf(d[0].y - at.y) < 14.0:
			for k in range(-2, 3):
				for q in range(-1, 2):
					if Geometry2D.is_point_in_polygon(at + way * half * k * 0.5 + side * wide * q, d):
						return false
	var home := Vector2i((at / Digs.S).floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			for tree: Vector2 in trunks.get(home + Vector2i(x, y), []):
				if Geometry2D.get_closest_point_to_segment(tree, a, b).distance_to(tree) < wide + 0.35:
					return false
	return not _fenced(a, b, wide + 0.1)


## On the pavement that a street has from its curb to the buildings? Nobody parks there: beside it are spots.
func _on_pavement(p: Vector2) -> bool:
	return not edges.is_empty() and StreetEdges.paved_at(edges, p) and StreetParking.lift_at(edges, p) < 0.0


func _fenced(a: Vector2, b: Vector2, near: float) -> bool:
	if fences.is_empty():
		fences[Vector2i(-9, -9)] = []
		for run: Dictionary in runs:
			var pts: PackedVector2Array = run.pts
			for q in pts.size() - 1:
				var lo := _cell(pts[q].min(pts[q + 1]))
				var up := _cell(pts[q].max(pts[q + 1]))
				for y in range(lo.y, up.y + 1):
					for x in range(lo.x, up.x + 1):
						var cell := Vector2i(x, y)
						if not fences.has(cell):
							fences[cell] = []
						fences[cell].append_array([pts[q], pts[q + 1]])
	var from := _cell(a.min(b) - Vector2(near, near))
	var to := _cell(a.max(b) + Vector2(near, near))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var list: Array = fences.get(Vector2i(x, y), [])
			for q in range(0, list.size(), 2):
				if Geometry2D.segment_intersects_segment(a, b, list[q], list[q + 1]) != null:
					return true
				var two := Geometry2D.get_closest_points_between_segments(a, b, list[q], list[q + 1])
				if two[0].distance_to(two[1]) < near:
					return true
	return false


## At the end of the new driveways, and of those that the map has.
func _at_houses() -> void:
	for l: Dictionary in lanes + on_map:
		if not owners.has(l.bi):
			_in_drive(l.line, l.bi)
	_in_yards()


## The driveways of the map: small roads that end at a house.
func _find_mapped() -> void:
	var has := {}
	for l: Dictionary in lanes:
		has[l.bi] = true
	for r: Dictionary in t.vec.get("roads", []):
		if not String(r.c) in ["service", "track"] or r.has("drive") or r.has("mcf") or r.has("br") or r.p.size() < 6:
			continue
		var pts := PackedVector2Array()
		for q in range(0, r.p.size(), 3):
			pts.append(Vector2(r.p[q], r.p[q + 1]))
		var number := -1
		for turn in 2:
			var end := pts[-1]
			# A dead end at a house?
			if Rect2(5, 5, TILE - 10, TILE - 10).has_point(end):
				if number < 0:
					number = _number_of(end, pts[-2])
				if not _on_road(end, -float(r.w) * 0.5 + 0.6, 0, number):
					var bi := _house_near(end)
					if bi >= 0 and not has.has(bi):
						has[bi] = true
						on_map.append({"line": pts.duplicate(), "bi": bi, "road": r, "garage": -1})
						break
			pts.reverse()


func _number_of(a: Vector2, b: Vector2) -> int:
	for piece: Array in roads.get(_cell(a), []):
		if not piece[3] and (piece[1] == a and piece[0] == b or piece[0] == a and piece[1] == b):
			return piece[4]
	return -1


func _house_near(p: Vector2) -> int:
	var home := Vector2i((p / 8.0).floor())
	var best := -1
	var least := 13.0
	for y in range(-2, 3):
		for x in range(-2, 3):
			for bi: int in occ.cells.get(home + Vector2i(x, y), []):
				if plans[bi].is_empty() or plans[bi].kind != "house":
					continue
				var ring: PackedVector2Array = occ.rings[bi]
				for q in ring.size():
					var d := Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()]).distance_to(p)
					if d < least:
						least = d
						best = bi
	return best


## In the country nobody lives without a car: where there is no driveway they park on the grass.
func _in_yards() -> void:
	for bi in plans.size():
		if owners.has(bi) or plans[bi].is_empty() or plans[bi].kind != "house":
			continue
		var c: Vector2 = plans[bi].c
		var rng := _rng(c, 1807)
		if town.at(c) > COUNTRY or rng.randf() > IN_YARD:
			continue
		var kind := CarCatalog.pick(2, rng.randf())
		var into: Vector2 = plans[bi]["in"]
		var o := into.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		for off: Vector2 in [Vector2(-5.0, 4.5), Vector2(-5.0, -4.5), Vector2(-7.5, 7.0), Vector2(-7.5, -7.0), Vector2(-9.0, 2.0), Vector2(-11.0, -5.0)]:
			var way := (into if rng.randf() < 0.5 else o).rotated(rng.randf_range(-0.4, 0.4))
			if _put(kind, c + into * off.x + o * off.y, way, "house", "%d_%d_%d" % [t.i, t.j, bi], rng, 0.6):
				break


func _in_drive(line: PackedVector2Array, bi: int) -> void:
	var rng := _rng(line[-1], 1802)
	owners[bi] = 1
	var country := town.at(line[-1]) <= COUNTRY
	if rng.randf() > (AT_FARM if country else AT_HOUSE):
		return
	var home := "%d_%d_%d" % [t.i, t.j, bi]
	var end := line[-1]
	var e := (end - line[-2]).normalized()
	var straight := end.distance_to(line[-2])
	var q := line.size() - 2
	while q > 0 and (line[q] - line[q - 1]).normalized().dot(e) > 0.985:
		q -= 1
		straight += line[q].distance_to(line[q + 1])
	var back := 0.5 + rng.randf() * 1.2
	for n in 2 if rng.randf() < SECOND * (1.8 if country else 1.0) else 1:
		var kind := CarCatalog.pick(_where(end), rng.randf())
		for _try in 3:                           # nobody buys a truck that is longer than the driveway
			if back + float(CarCatalog.shape(kind).long) <= straight - 3.6:
				break
			kind = CarCatalog.pick(_where(end), rng.randf())
		if town.at(end) > 0.4 and rng.randf() < 0.008:
			kind = "police"                      # somebody took it home
		var long: float = CarCatalog.shape(kind).long
		if back + long > straight - 3.6:
			return
		var skew := rng.randf_range(-0.05, 0.05)
		var at := end - e * (back + long * 0.5) + e.orthogonal() * rng.randf_range(-0.2, 0.2)
		if _put(kind, at, e.rotated(skew) * (1.0 if rng.randf() < 0.78 else -1.0), "house", home, rng, 0.3):
			back += long + 0.7 + rng.randf()
		else:
			back += 2.5


func _at_pumps(pumps: Array) -> void:
	for p: Dictionary in pumps:
		var rng := _rng(p.at, 1803)
		if rng.randf() > 0.2:
			continue
		var e := Vector2(-sin(p.yaw), -cos(p.yaw)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var kind := CarCatalog.pick(3, rng.randf())
		_put(kind, p.at + e.orthogonal() * (1.0 + float(CarCatalog.shape(kind).wide) * 0.5 + rng.randf() * 0.3) + e * rng.randf_range(-0.6, 0.6), e.rotated(rng.randf_range(-0.05, 0.05)), "lot", "", rng, 0.2)


## In the spaces of parking lots (ParkingLots). All-Marts, Weijers and malls paint their own, beside their lanes.
func _on_lots(corrals: PackedVector2Array, lots: Dictionary) -> void:
	var doors := {}
	for plan: Dictionary in plans:
		for d: Dictionary in InteriorBuilder.all_doors(plan):
			var c := _cell(d.c)
			doors[c] = doors.get(c, []) + [d]
	for r: Dictionary in t.vec.get("roads", []):
		if not ParkingLots.is_lane(r):
			continue
		for l: Array in _straights(r.p):
			if (l[0] as Vector2).distance_to(l[1]) > 14.0 and lots.own.get(l[0], Vector2.INF) == l[1]:
				_stalls(l[0], l[1], maxf(float(r.w) * 0.5, 2.6) + 0.35, doors, corrals)
	for row: Dictionary in lots.rows:
		var rng := _rng(row.a, 1804)
		var lot := IN_LOT * rng.randf_range(0.35, 1.9)
		for id in row.stalls:
			var s: Dictionary = lots.stalls[id]
			var r := rng.randf()
			if r > 0.65 or s.kind == ParkingLots.AISLE or dealt.has(id):
				continue
			_in_stall(s.at, s.e, s.o, r / (0.35 if s.kind == ParkingLots.DISABLED else 1.0), lot, rng)


## A car in the space at p, if the people of the place have that many. r: 0 to 1, the lower the sooner.
func _in_stall(p: Vector2, e: Vector2, o: Vector2, r: float, lot: float, rng: RandomNumberGenerator) -> void:
	if not Rect2(6, 6, TILE - 12, TILE - 12).has_point(p):
		return
	var what := _what(p)
	if r > {"shop": 0.36, "police": 0.40}.get(what, lot):
		return
	var kind := _kind(p, rng)
	var half: float = CarCatalog.shape(kind).long * 0.5
	var how := "shop" if what == "shop" and rng.randf() < 0.7 else "lot"
	_put(kind, p + o * (STALL_LONG * 0.5 - half - 0.15) + e * rng.randf_range(-0.12, 0.12), (o if rng.randf() < 0.8 else -o).rotated(rng.randf_range(-0.04, 0.04)), how,
		_keeper(p) if how == "shop" else "", rng, 0.25)


## What the car dealerships have for sale (Dealer): 2 to 10 cars each. Some stand inside, some hang on hoists (DealerFurnish), and at
## least two are outside: in the spaces nearest to it, in a row before it, or wherever there is room.
func _at_dealers(lots: Dictionary) -> void:
	for mcf: Dictionary in t.get("dls", []):
		var bi: int = mcf.bi
		if plans[bi].is_empty():
			continue
		var ring: PackedVector2Array = occ.rings[bi]
		var c := _middle(ring)
		var rng := _rng(c, 1811)
		var brand := int(mcf.brand) - Dealer.FIRST
		var home := "%d_%d_%d" % [t.i, t.j, bi]
		var how := "new" if brand < Dealer.MAKES else "used"
		for e: Array in mcf.get("things", []):
			_take_place(e[0] - Vector2(0.05, 0.0), e[0] + Vector2(0.05, 0.0), e[1])
		# Nobody can get in or out if a car stands there.
		for d: Dictionary in InteriorBuilder.all_doors(plans[bi]):
			_take_place(d.c - d["in"] * 0.3, d.c - d["in"] * (6.5 if d.has("bay") else 2.0), InteriorBuilder.door_w(d) * 0.5 - 0.1)
		var got := 0
		for e: Array in mcf.stand:
			var kind := _for_sale(brand, rng, Dealer.SHOW_LONG)
			if kind == "":
				continue
			out.append({"id": "%d_%d_c%d" % [t.i, t.j, out.size()], "kind": kind, "look": rng.randi() % 60, "at": e[0], "yaw": atan2(-e[1].x, -e[1].y), "how": how, "home": home,
				"floor": float(plans[bi].floor)})
			got += 1
		var want := int(mcf.count) - got - int(mcf.raised)
		var first := out.size()
		var to: Vector2 = mcf.to
		var side := McFatface.right_of(to)
		var ext := McFatface.extent(ring, to)
		var before: Vector2 = plans[bi].c - plans[bi]["in"] * 11.0
		var spots := []                  # [how far, place, way it looks, wiggle]
		for id in lots.stalls.size():
			var s: Dictionary = lots.stalls[id]
			var far := _from_ring(s.at, ring)
			if far > 42.0 or _others_nearer(s.at, bi, far):
				continue
			dealt[id] = true
			if s.kind == ParkingLots.PLAIN:
				spots.append([far + (s.at as Vector2).distance_to(before) * 0.6, s.at, (s.o as Vector2) * (1.0 if (s.o as Vector2).dot(to) > 0.3 else -1.0 if (s.o as Vector2).dot(to) < -0.3 else 1.0), true])
		# In a row before the front, looking at whoever drives by: before the lots of old cars it comes first.
		for row in 2:
			var x := float(ext[1][0]) - 6.0
			while x < float(ext[1][1]) + 6.0:
				for far: float in [8.5 + row * 7.5]:
					var p := to * (float(ext[0][1]) + far) + side * x
					spots.append([(30.0 if brand < Dealer.MAKES else -30.0) + row * 20.0 + p.distance_to(before) * 0.5, p, to.rotated(0.32 if brand >= Dealer.MAKES else 0.0), false])
				x += 3.4
		spots.sort_custom(func(a, b): return a[0] < b[0])
		for e: Array in spots:
			if out.size() - first >= want:
				break
			var kind := _for_sale(brand, rng, 6.0)
			_put(kind, e[1], (e[2] as Vector2).rotated(rng.randf_range(-0.03, 0.03)), how, home, rng, 0.45)
		# Behind it, beside it, across the grass.
		var least := mini(want, Dealer.FEWEST)
		for far: float in [2.2, 4.5, 8.0, 12.0, 17.0, 24.0, 32.0]:
			for q in 24:
				if out.size() - first >= (want if far < 20.0 else least):
					break
				var d := to.rotated(TAU * q / 24.0 * (1.0 if q % 2 == 0 else -1.0))
				var e2 := McFatface.extent(ring, d)
				var p := d * (float(e2[0][1]) + far) + d.orthogonal() * d.orthogonal().dot(c)
				var way := d.orthogonal() if far < 4.0 else d
				_put(_for_sale(brand, rng, 5.6), p, way, how, home, rng, 0.3)
		mcf["cars"] = got + out.size() - first


## A kind of car that a dealer has, no longer than that: "" if none is.
func _for_sale(brand: int, rng: RandomNumberGenerator, longest: float) -> String:
	for _try in 14:
		var kind := Dealer.sells(brand, rng.randf())
		var s := CarCatalog.shape(kind)
		if float(s.long) < longest and float(s.high) < 2.2 and not s.has("cargo"):
			return kind
	return ""


static func _from_ring(p: Vector2, ring: PackedVector2Array) -> float:
	var out_ := INF
	for q in ring.size():
		out_ = minf(out_, Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()]).distance_to(p))
	return out_


## Is a building that people use nearer to p than building `but`?
func _others_nearer(p: Vector2, but: int, far: float) -> bool:
	var home := Vector2i((p / 8.0).floor())
	var r := ceili(far / 8.0)
	var seen := {}
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			for bi: int in occ.cells.get(home + Vector2i(x, y), []):
				if bi != but and not seen.has(bi) and not plans[bi].is_empty():
					seen[bi] = true
					if _from_ring(p, occ.rings[bi]) < far:
						return true
	return false


## The pieces of a road that go straight on, as AllMart.lanes() finds them: [[a, b], ...]
static func _straights(o: Array) -> Array:
	var out_ := []
	var k := 0
	while k < o.size() - 5:
		var a := Vector2(o[k], o[k + 1])
		var b := Vector2(o[k + 3], o[k + 4])
		var e := (b - a).normalized()
		k += 3
		while k < o.size() - 5 and (Vector2(o[k + 3], o[k + 4]) - b).normalized().dot(e) > 0.995:
			b = Vector2(o[k + 3], o[k + 4])
			k += 3
		out_.append([a, b])
	return out_


func _stalls(a: Vector2, b: Vector2, off: float, doors: Dictionary, corrals: PackedVector2Array) -> void:
	var long := a.distance_to(b)
	var e := (b - a) / long
	var n := int((long - 5.0) / STALL)
	if n < 4:
		return
	var from := (long - n * STALL) * 0.5
	var rng := _rng(a, 1804)
	var lot := IN_LOT * rng.randf_range(0.35, 1.9)
	for s: float in [-1.0, 1.0]:
		var o := Vector2(-e.y, e.x) * s
		for k in n:
			var r := rng.randf()
			if r > 0.65:
				continue
			var p := a + e * (from + (k + 0.5) * STALL) + o * (off + STALL_LONG * 0.5)
			if not _paved(p + o * 2.2) or not _paved(p - o * 1.5) or _on_road(p + o * 2.3, 0.3) or _on_road(p, 1.2, 0):
				continue
			var way_free := true
			for c in corrals:
				way_free = way_free and p.distance_to(c) > 2.7
			for y in range(-1, 2):
				for x in range(-1, 2):
					for d: Dictionary in doors.get(_cell(p) + Vector2i(x, y), []):
						way_free = way_free and p.distance_to(d.c) > 6.0
			if way_free:
				_in_stall(p, e, o, r, lot, rng)


func _paved(p: Vector2) -> bool:
	var m: int = t.m
	var g: int = (t.layers as PackedByteArray)[clampi(int(p.y / TILE * m), 0, m - 1) * m + clampi(int(p.x / TILE * m), 0, m - 1)] & 63
	return g == GroundLayers.ASPHALT or g == GroundLayers.PAVING or g == GroundLayers.GRAVEL


## Along the curbs of towns, and in the middle of the road.
func _along_roads() -> void:
	var list: Array = t.vec.get("roads", [])
	for number in list.size():
		var r: Dictionary = list[number]
		var cls := String(r.c)
		if not cls in STREETS or r.has("br"):
			continue
		var half := float(r.w) * 0.5
		var ow := int(r.get("ow", 0))
		if r.has("lk"):
			_on_ramp(r, half, ow)
			continue
		for l: Array in _straights(r.p):
			var a: Vector2 = l[0]
			var b: Vector2 = l[1]
			var long := a.distance_to(b)
			if long < 0.5:
				continue
			var e := (b - a) / long
			var right := Vector2(-e.y, e.x)          # in the tile z goes south: the right hand side
			var rng := _rng(a, 1806)
			var how := town.at(a)
			# At the curb.
			if how > 0.9 and half >= 3.4 and cls in ["residential", "living_street", "unclassified", "tertiary", "secondary"]:
				var chance := AT_CURB * (1.6 if how > 1.5 else 1.0) * (0.5 if cls in ["tertiary", "secondary"] else 1.0)
				for s: float in [-1.0, 1.0]:
					var d := 3.5 + rng.randf() * 3.0
					while d < long - 3.0:
						if rng.randf() < chance:
							var kind := _kind(a, rng)
							var at := a + e * d + right * s * (half - 0.35 - float(CarCatalog.shape(kind).wide) * 0.5)
							if not _crossing(at, e, number) and not _marked_near(at):
								var way := e * (s if ow == 0 else float(ow))
								_put(kind, at, way.rotated(rng.randf_range(-0.03, 0.03)), "street", "", rng, 0.5, true)
						d += 7.0
			# Left behind.
			var many := long / 100.0 * float(LEFT[cls]) * (1.0 if how > 0.1 else 0.55)
			if rng.randf() < many:
				var d := rng.randf() * long
				var pile := rng.randf() < 0.14 and half > 3.5
				var before := out.size()
				for n in rng.randi_range(2, 5) if pile else 1:
					var s := 1.0 if rng.randf() < 0.65 else -1.0
					var at := a + e * (d + n * rng.randf_range(4.0, 7.5)) + right * s * half * rng.randf_range(0.2, 0.85)
					var way := e * (s if ow == 0 else float(ow))
					if at.x < 4.0 or at.y < 4.0 or _middle(PackedVector2Array([a, b])).distance_to(at) > long * 0.5 + half + 2.0:
						continue
					var bad := rng.randf() < (0.7 if pile else 0.34)
					way = way.rotated(rng.randfn(0.0, 0.7 if bad else 0.12))
					if rng.randf() < 0.18:
						at = a + e * d + right * s * (half + 1.6)          # half in the ditch
					var kind := _kind(at, rng) if cls != "motorway" else CarCatalog.pick(3, rng.randf())
					# In a pile the next one often went into the one before.
					if out.size() > before and rng.randf() < 0.55 and _into(out[-1], kind, rng.randf() < 0.5, rng):
						continue
					_put(kind, at, way, "wreck" if bad else "road", "", rng, 0.05, true)


# ------------------------------------------------------------------ crashes

## Puts a car that ran into `car`, which stands already: into its back, or (side) into its side. Is it there now?
func _into(car: Dictionary, kind: String, side: bool, rng: RandomNumberGenerator) -> bool:
	var s := CarCatalog.shape(car.kind)
	var mine := CarCatalog.shape(kind)
	var half := float(mine.long) * 0.5
	var ahead := Vector2(-sin(car.yaw), -cos(car.yaw))
	var across := ahead.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
	var turn := rng.randf_range(-0.22, 0.22)
	var along := rng.randf_range(-0.55, 0.55) * float(s.long) * 0.5
	# A little farther away each time, until the two don't touch.
	for gap: float in [0.07, 0.22, 0.45, 0.8]:
		var way := (-across if side else ahead).rotated(turn)
		var nose: Vector2 = car.at + across * (float(s.wide) * 0.5 + gap) + ahead * along if side else car.at - ahead * (float(s.long) * 0.5 + gap) + across * rng.randf_range(-0.5, 0.5)
		# (Turned, a corner of it comes first.)
		var at := nose - way * (half + absf(sin(turn)) * float(mine.wide) * 0.5)
		if _put(kind, at, way, "wreck", "", rng, 0.0, true, true):
			return true
	return false


## Two cars in each other at crossings, and at the ways out of parking lots; behind them sometimes a third.
func _crashes(lots: Dictionary) -> void:
	var legs := {}                       # a point of a street -> [ways from there along the streets, half width]
	for r: Dictionary in t.vec.get("roads", []):
		if not String(r.c) in STREETS or r.has("br") or r.has("lk") or String(r.c) == "motorway":
			continue
		var p: Array = r.p
		var n := p.size() / 3
		for q in n:
			var at := Vector2(p[q * 3], p[q * 3 + 1])
			var key := Vector2i((at * 4.0).round())
			if not legs.has(key):
				legs[key] = [at]
			for other: int in [q - 1, q + 1]:
				if other >= 0 and other < n:
					var to := Vector2(p[other * 3], p[other * 3 + 1]) - at
					if to.length() > 0.5:
						legs[key].append([to.normalized(), float(r.w) * 0.5])
	for key: Vector2i in legs:
		var here: Array = legs[key]
		if here.size() < 4 or not Rect2(14, 14, TILE - 28, TILE - 28).has_point(here[0]):
			continue
		var at: Vector2 = here[0]
		var rng := _rng(at, 1811)
		if rng.randf() > CRASH * (1.0 if town.at(at) > 0.9 else 0.5):
			continue
		# One came along the first street, the other from the side.
		var first: Array = here[1 + rng.randi() % (here.size() - 1)]
		var e: Vector2 = first[0]
		var from_side := []
		for k in range(1, here.size()):
			if absf((here[k][0] as Vector2).dot(e)) < 0.6:
				from_side.append(here[k])
		if from_side.is_empty():
			continue
		at += e * rng.randf_range(-1.0, 1.0) + e.orthogonal() * rng.randf_range(-1.0, 1.0)
		if not _put(_kind(at, rng), at, e.rotated(rng.randf_range(-0.5, 0.5)), "wreck", "", rng, 0.3, true):
			continue
		var hit: Dictionary = out[-1]
		if _into(hit, _kind(at, rng), true, rng) and rng.randf() < 0.35:
			_into(out[-1], _kind(at, rng), false, rng)
	for m: Dictionary in lots.get("marks", []):
		if String(m.what) != "bar":
			continue
		var rng := _rng(m.a, 1812)
		if rng.randf() > AT_EXIT:
			continue
		# Stopped at the bar, on the right: the other half of the lane stays free.
		var right: Vector2 = (m.b - m.a).normalized()
		var way := right.orthogonal()                       # out of the lot (z goes south)
		var kind := _kind(m.a, rng)
		var at: Vector2 = (m.a as Vector2).lerp(m.b, 0.5) - way * (float(CarCatalog.shape(kind).long) * 0.5 + rng.randf_range(-1.5, 0.6))
		if _put(kind, at, way.rotated(rng.randf_range(-0.2, 0.2)), "wreck" if rng.randf() < 0.6 else "road", "", rng, 0.1, true) and rng.randf() < 0.6:
			_into(out[-1], _kind(m.a, rng), false, rng)


## A highway ramp: now and then a line of cars that got stuck on it, some of them in the one before.
func _on_ramp(r: Dictionary, half: float, ow: int) -> void:
	for l: Array in _straights(r.p):
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var long := a.distance_to(b)
		if long < 18.0:
			continue
		var rng := _rng(a, 1813)
		if rng.randf() > long / 100.0 * ON_RAMP:
			continue
		var e := (b - a) / long * (1.0 if ow >= 0 else -1.0)
		var right := Vector2(-e.y, e.x)
		var d := rng.randf_range(6.0, long - 8.0)
		var from := a if ow >= 0 else b
		var before := out.size()
		for n in rng.randi_range(2, 4):
			var kind := CarCatalog.pick(3, rng.randf()) if rng.randf() < 0.3 else _kind(from, rng)
			if out.size() > before and rng.randf() < 0.45 and _into(out[-1], kind, false, rng):
				continue
			# On the right, so that the left of the ramp stays free.
			var at := from + e * d + right * (half - 0.5 - float(CarCatalog.shape(kind).wide) * 0.5) * rng.randf_range(0.5, 1.0)
			if _put(kind, at, e.rotated(rng.randfn(0.0, 0.10)), "wreck" if rng.randf() < 0.3 else "road", "", rng, 0.1, true):
				d -= rng.randf_range(6.5, 11.0)
			if d < 4.0:
				break


## Marked spots beside this place? Then nobody stops in front of them.
func _marked_near(at: Vector2) -> bool:
	var cell := _cell(at)
	for y in range(-1, 2):
		for x in range(-1, 2):
			if (marked.get(cell + Vector2i(x, y), []) as Array).any(func(p): return at.distance_to(p) < BESIDE):
				return true
	return false


## Another road or a driveway right there?
func _crossing(at: Vector2, e: Vector2, number: int) -> bool:
	for d: float in [-6.5, -3.0, 0.0, 3.0, 6.5]:
		var p := at + e * d
		if _on_road(p, 2.5, 1, number) or absf(d) < 4.0 and _on_road(p, 0.6, 2):
			return true
	return false


# ------------------------------------------------------------------ trucks for deliveries

## Who has some, by the name of the place (as the map has it, in lower case): [words, how likely, from how many, to how many, which].
const FLEETS := [
	[["u-haul", "uhaul"], 1.0, 2, 5, ["u_howl", "u_howl", "u_howl_big"]],
	[["penske truck", "ryder truck", "truck rental"], 1.0, 2, 5, ["penskunk"]],
	[["postal service", "post office", "usps"], 1.0, 1, 3, ["postal"]],
	[["ups customer", "ups lan", "ups freight", "united parcel"], 1.0, 2, 5, ["upset"]],
	[["ups store", "ups access", "ups authorized", "ups drop", "ups alliance"], 0.30, 1, 1, ["upset"]],
	[["fedex"], 0.75, 1, 3, ["fedup"]],
	[["amazon"], 0.40, 1, 2, ["scamazon"]],
	[["moving", "movers"], 0.8, 1, 2, ["u_howl", "penskunk"]],
	[["bakery", "bread"], 0.35, 1, 1, ["blunder"]],
	[["storage", "stor-it"], 0.45, 1, 2, ["u_howl", "u_howl", "u_howl_big", "penskunk"]],
]
## And by the kind of the place, if the name says nothing.
const HAULING := ["shipping", "transportation_and_storage", "distributor", "wholesaler"]
const ANY_HAULER := ["penskunk", "poomaster", "poomaster", "blunder", "upset", "scamazon", "fedup"]


## Moving trucks at those who rent them out, vans at post offices and warehouses, the trucks of the big stores behind them.
## trailers: [from, to, ...] of those that stand at the docks already.
func _haulers(trailers: PackedVector2Array) -> void:
	for k in trailers.size() / 2:
		_take_place(trailers[k * 2], trailers[k * 2 + 1], 1.3)
	var served := {}                       # building -> true
	for p: Dictionary in t.vec.get("places", []):
		var at := Vector2(p.p[0], p.p[1])
		var fleet := _fleet(String(p.n).to_lower(), String(p.k))
		var bi := -1
		if not fleet.is_empty():
			bi = McFatface._building_at(t.vec.buildings, at)
			if bi < 0 or plans[bi].is_empty() or plans[bi].kind == "house":
				bi = _shop_near(at)
		if bi < 0 or served.has(bi) or t.vec.buildings[bi].has("mcf") or int(t.vec.buildings[bi].get("amt", {}).get("brand", 9)) < 2:
			continue
		var rng := _rng(at, 1808)
		if rng.randf() < fleet[1]:
			served[bi] = true
			_beside(bi, fleet[4], rng.randi_range(fleet[2], fleet[3]), Vector2.ZERO, rng)
	for bi in plans.size():
		if plans[bi].is_empty() or served.has(bi):
			continue
		var b: Dictionary = t.vec.buildings[bi]
		var rng := _rng(plans[bi].c, 1809)
		if b.has("amt") and int(b.amt.brand) < 2:
			_beside(bi, ["weijer_truck" if int(b.amt.brand) == 1 else "allmart_truck"], rng.randi_range(2, 3), b.amt.to, rng)
		elif plans[bi].kind == "grocery" and rng.randf() < 0.16:
			_beside(bi, ["blunder"], 1, Vector2.ZERO, rng)
		elif plans[bi].kind == "warehouse" and rng.randf() < 0.30 and absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))) > 300.0:
			_beside(bi, ANY_HAULER, rng.randi_range(1, 2), Vector2.ZERO, rng)


static func _fleet(n: String, k: String) -> Array:
	for f: Array in FLEETS:
		if (f[0] as Array).any(func(w): return n.contains(w)):
			return f
	return [[], 0.5, 1, 2, ANY_HAULER] if HAULING.any(func(w): return k.contains(w)) else []


## Up to `many` trucks along the walls of a building, side by side or behind one another, with room to open the back.
## front: where its entrance looks, none stand there. Its keys are in the building.
func _beside(bi: int, kinds: Array, many: int, front: Vector2, rng: RandomNumberGenerator) -> void:
	var ring := InteriorBuilder._ring(t.vec.buildings[bi])
	var turn := 1.0 if InteriorBuilder._signed_area(ring) > 0.0 else -1.0
	var doors := InteriorBuilder.all_doors(plans[bi])
	var walls := []
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var e := (b - a).normalized()
		var o := Vector2(e.y, -e.x) * turn
		if a.distance_to(b) > 5.0 and o.dot(front) < 0.5:
			walls.append([a, b, e, o, rng.randf() + o.dot(front) * 0.6])
	walls.sort_custom(func(x, y): return x[4] < y[4])
	for w: Array in walls:
		var long: float = (w[0] as Vector2).distance_to(w[1])
		var e: Vector2 = w[2]
		var o: Vector2 = w[3]
		var nose := rng.randf() < 0.5              # to the wall
		var across := rng.randf() < 0.65
		var d := rng.randf_range(1.5, maxf(1.6, long * 0.4))
		while d < long and many > 0:
			var kind: String = kinds[rng.randi() % kinds.size()]
			var half: float = CarCatalog.shape(kind).long * 0.5
			var wide: float = CarCatalog.shape(kind).wide * 0.5
			var there := false
			for side: bool in [across, not across]:
				var at := (w[0] as Vector2) + e * (d + (wide if side else half)) + o * ((half + (1.2 if nose else 4.4)) if side else wide + 1.0)
				var way := (-o if nose else o) if side else (e if nose else -e)
				var far := half + 0.3
				if not _paved(at) or not _paved(at + way * far) or not _paved(at - way * far) or _on_road(at, 0.4, 0):
					continue
				if doors.any(func(x): return Geometry2D.get_closest_point_to_segment(x.c, at - way * half, at + way * half).distance_to(x.c) < wide + 1.6):
					continue
				if _put(kind, at, way.rotated(rng.randf_range(-0.03, 0.03)), "fleet", "%d_%d_%d" % [t.i, t.j, bi], rng, 0.7):
					there = true
					many -= 1
					d += (wide if side else half) * 2.0 + rng.randf_range(0.9, 1.6) + (0.0 if side else 3.4)
					break
			if not there:
				d += 2.0
