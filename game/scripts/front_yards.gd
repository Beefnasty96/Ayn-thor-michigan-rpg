class_name FrontYards
extends RefCounted
## What lies and stands between a house and its street: driveways of concrete, blacktop, bricks, gravel or two strips for the
## wheels, walks to the front doors, flower beds along the walls, lawns that somebody kept or didn't, street trees, and the things
## people have in their yards (YardKit). The same in every game. In this order, as the parts of a tile depend on each other:
##   drives()   which driveway is made of what. Before StreetEdges.plan(), which makes the aprons at the curbs.
##   plan()     walks, beds, trees and things. After the fences, the steps at the doors and the power lines.
##   draw()     the meshes.
## Safe on worker threads.

const TILE := 1000.0
const HOOD := 170.0              ## meters: neighbors tend to have the same taste
const CITY := 1.35               ## StreetData.Town from which on it is a city, below it are suburbs
const COUNTRY := 0.55            ## and below this the country
const PIECES := 4
const MARGIN := 2.5              ## what is entered in `keep` is found from this far away
const VIEW := 330.0              ## of walks and beds
const CELL := 8.0
const STEP := 0.45                ## meters between the places looked at along a wall

enum {SLABS, STRIPS, BLACKTOP, BRICKS, GRAVEL, DIRT, STONES_}
enum {DRIVE, WALK, BED, THING, STOOP}
const PAVED := [GroundLayers.ASPHALT, GroundLayers.PAVING, GroundLayers.GRAVEL]
const LAWNS := [GroundLayers.LAWN, GroundLayers.LAWN_WILD, GroundLayers.YARD, GroundLayers.TURF, GroundLayers.MEADOW]
const IN_CITY := [[SLABS, 0.45], [STRIPS, 0.13], [BLACKTOP, 0.26], [BRICKS, 0.04], [GRAVEL, 0.12]]
const IN_SUBURB := [[SLABS, 0.38], [BLACKTOP, 0.40], [BRICKS, 0.08], [GRAVEL, 0.11], [STRIPS, 0.03]]
const IN_COUNTRY := [[GRAVEL, 0.50], [BLACKTOP, 0.24], [DIRT, 0.15], [SLABS, 0.11]]
## What shape a driveway is in: how it looks in yard_ground.gdshader.
enum {FRESH, WORN, TARRED, BROKEN}        ## blacktop: new sealcoat, sealcoat worn off, cracks filled with tar, falling apart
enum {LOOSE, DRIVEN, GRASSY, HOLES}       ## gravel and dirt: new, wheel tracks, grass between them, puddles and weeds
enum {PLAIN, PEBBLED, MENDED, CRACKED}    ## concrete: smooth, pebbles showing, cracks filled with tar, broken up
const ACROSS := 2.4                       ## meters from one crack across a driveway to the next, see cracks() in the shader
const LENGTHWISE := 4.2

const POURED := [Color(0.655, 0.64, 0.605), Color(0.60, 0.59, 0.565), Color(0.68, 0.655, 0.61), Color(0.565, 0.555, 0.53)]
const BRICK := [Color(0.52, 0.29, 0.23), Color(0.58, 0.36, 0.27), Color(0.56, 0.50, 0.43), Color(0.50, 0.49, 0.48), Color(0.47, 0.30, 0.26)]
const STONES := [Color(0.55, 0.52, 0.475), Color(0.49, 0.455, 0.41), Color(0.45, 0.445, 0.445)]
const PEBBLES := [Color(0.63, 0.60, 0.55), Color(0.56, 0.52, 0.46), Color(0.60, 0.51, 0.42)]
## Gravel of driveways: its colour and its texture in the shader (0 crushed stone, 1 round pebbles, 3 fine).
const GRAVELS := [[Color(0.70, 0.685, 0.65), 0], [Color(0.61, 0.58, 0.53), 0], [Color(0.66, 0.57, 0.46), 1], [Color(0.50, 0.505, 0.52), 3], [Color(0.58, 0.54, 0.48), 1],
	[Color(0.335, 0.33, 0.335), 3], [Color(0.60, 0.47, 0.40), 0], [Color(0.74, 0.70, 0.62), 3]]
const WEEDS := [Color(0.80, 0.92, 0.62), Color(0.95, 1.0, 0.72), Color(0.72, 0.86, 0.66), Color(1.12, 1.06, 0.70)]
const EARTH := Color(0.43, 0.345, 0.255)
const BARK := [Color(0.40, 0.27, 0.18), Color(0.30, 0.19, 0.13), Color(0.45, 0.22, 0.15), Color(0.21, 0.16, 0.13)]
const GREEN := [Color(0.31, 0.48, 0.20), Color(0.26, 0.42, 0.19), Color(0.38, 0.52, 0.22), Color(0.23, 0.39, 0.23), Color(0.46, 0.54, 0.24)]
const DEAD := Color(0.46, 0.36, 0.22)
const HOSTAS := [Color(0.35, 0.52, 0.24), Color(0.30, 0.45, 0.33), Color(0.56, 0.64, 0.30), Color(0.44, 0.58, 0.36)]
const PETALS := [Color(0.88, 0.25, 0.28), Color(0.95, 0.80, 0.22), Color(0.92, 0.50, 0.66), Color(0.95, 0.94, 0.90), Color(0.58, 0.40, 0.76), Color(0.94, 0.52, 0.18), Color(0.80, 0.22, 0.48)]
const GRASSES := [Color(0.58, 0.60, 0.32), Color(0.44, 0.54, 0.26), Color(0.70, 0.60, 0.38)]

const BORDERS := [Color.WHITE, Color(0.44, 0.33, 0.23), Color(0.55, 0.31, 0.25), Color(0.13, 0.13, 0.14)]
const MAILBOXES := [Color(0.13, 0.13, 0.14), Color(0.13, 0.13, 0.14), Color(0.85, 0.85, 0.83), Color(0.58, 0.60, 0.61), Color(0.20, 0.32, 0.24), Color(0.45, 0.16, 0.15)]
const CARTS := [Color(0.16, 0.30, 0.22), Color(0.17, 0.24, 0.42), Color(0.24, 0.24, 0.25), Color(0.33, 0.24, 0.17)]
const CHAIRS := [Color(0.86, 0.86, 0.83), Color(0.55, 0.38, 0.25), Color(0.23, 0.42, 0.44), Color(0.70, 0.22, 0.19), Color(0.62, 0.59, 0.53), Color(0.80, 0.66, 0.28)]
const HYDRANTS := [Color(0.76, 0.17, 0.12), Color(0.86, 0.68, 0.14), Color(0.76, 0.17, 0.12), Color(0.80, 0.80, 0.78)]

const STREET_TREES := ["norway_maple", "red_maple", "honeylocust", "littleleaf_linden", "silver_maple", "callery_pear", "london_plane", "pin_oak", "ginkgo", "hackberry", "green_ash", "sugar_maple"]
const YARD_TREES := ["crabapple", "redbud", "flowering_dogwood", "japanese_maple", "saucer_magnolia", "serviceberry", "purpleleaf_plum", "blue_spruce", "arborvitae", "river_birch", "european_birch", "weeping_willow", "norway_spruce", "crabapple"]

var t: Dictionary
var occ: Dictionary
var plans: Array
var cars: CarSpots
var town: StreetData.Town
var edges: Dictionary
var world: YardFences.World
var keep := {"grid": {}, "items": PackedFloat32Array()}    ## what lies where, see _enter() and crowded()
var poles := {}                      ## CELL -> [Vector2] of power poles, signs and street lights
var paths := []                      ## those of the map
var path_at := {}
var decks := {}                      ## CELL -> [ring] of decks and steps
var stoops := {}                     ## building -> what FrontSteps made at its door
var drives_of := {}                  ## building -> its driveway, see CarSpots.lanes
var ways := []                       ## the walks: {"pts", "half", "from", "to": heights at its ends, "fall": the last meters come down, "kind", "tone"}
var beds := []                       ## [ring, colour]
var trees := []                      ## [species, place, biggest half width, form: 0 young, 1 grown, 2 old, 10 to 14 as in the woods, highest]
var parts := YardKit.Parts.new()


func _init(tile: Dictionary, occ_: Dictionary, plans_: Array, cars_: CarSpots) -> void:
	t = tile
	occ = occ_
	plans = plans_
	cars = cars_


static func _share(rnd: int, k: int) -> float:
	return (hash(Vector2i(rnd, k * 7 + 3)) & 0xffff) / 65536.0


static func _of(list: Array, rnd: int, k: int) -> Variant:
	return list[mini(int(_share(rnd, k) * list.size()), list.size() - 1)]


## A number from 0 to 1 that a neighborhood shares.
func _hood(p: Vector2, salt: int, size := HOOD) -> float:
	return (hash(Vector3i(floori((t.i * TILE + p.x) / size), floori(((t.j + 1) * TILE - p.y) / size), salt)) & 0xffff) / 65536.0


static func _pick(odds: Array, at: float) -> int:
	for o: Array in odds:
		at -= o[1]
		if at < 0.0:
			return o[0]
	return odds[0][0]


# ------------------------------------------------------------------ which driveways there are

func drives() -> void:
	var homes := PackedByteArray()
	homes.resize(plans.size())
	for bi in plans.size():
		homes[bi] = 1 if not plans[bi].is_empty() and plans[bi].kind == "house" else 0
	t["homes"] = homes
	if t.get("open_water", false):
		return
	town = cars.town
	for l: Dictionary in cars.lanes + cars.on_map:
		_choose(l)
		drives_of[l.bi] = l


## Marks its road with "dw": {"kind", "look": a number, "age": 0 new to 1 worn out, "cuts": see StreetEdges._cut(), "half"}.
func _choose(l: Dictionary) -> void:
	var rd: Dictionary = l.road
	var end: Vector2 = l.line[-1]
	var rnd := YardFences._hash(t, end, 91)
	var how := town.at(end)
	var long := 0.0
	for q in l.line.size() - 1:
		long += l.line[q].distance_to(l.line[q + 1])
	var at := _hood(end, 31) if _share(rnd, 1) < 0.4 else _share(rnd, 0)
	var kind := _pick(IN_CITY if how > CITY else IN_SUBURB if how > COUNTRY else IN_COUNTRY, at)
	if rd.c == "track":
		kind = DIRT if at < 0.45 else GRAVEL
	elif long > 60.0 and kind in [SLABS, STRIPS, BRICKS]:
		kind = BLACKTOP if at < 0.4 else GRAVEL
	if not rd.has("drive"):
		rd.w = minf(rd.w, 3.0 + 0.8 * _share(rnd, 2))
	if kind == STRIPS:
		rd.w = minf(rd.w, 2.6)
	var age := _share(rnd, 3) * 0.7 + 0.3 * _hood(end, 32)
	var look := int(_share(rnd, 4) * 997.0)
	var state := _share(rnd, 5) * 0.6 + age * 0.4
	var style := 0
	var what := 0
	match kind:
		BLACKTOP:
			style = FRESH if state < 0.35 else WORN if state < 0.50 else TARRED if state < 0.60 else BROKEN
		GRAVEL:
			style = LOOSE if state < 0.34 else DRIVEN if state < 0.52 else GRASSY if state < 0.65 else HOLES
			what = GRAVELS[look % GRAVELS.size()][1]
		DIRT:
			style = GRASSY if state < 0.6 else HOLES
			what = 2
		SLABS, STRIPS:
			style = PEBBLED if kind == SLABS and _share(rnd, 6) < 0.15 else PLAIN if state < 0.50 else MENDED if state < 0.61 else CRACKED
	rd["dw"] = {"kind": kind, "look": look, "age": age, "cuts": [], "half": float(rd.w) * 0.5, "number": style + what * 4 + int(_share(rnd, 7) * 16.0) * 16}


## The colour and the second texture coordinate for yard_ground.gdshader. dw: what _choose() decided. layer: a whole number.
static func _surface(dw: Dictionary, half: float, layer: float) -> Array:
	var look: int = dw.look
	var age: float = dw.age
	var at := layer + (float(dw.number) + 0.5) / 256.0
	match int(dw.kind):
		STRIPS:
			return [Color(POURED[look % POURED.size()], 0.5 + 0.45 * age), Vector2(at, MapTileBuilder.DRIVE + half)]
		BLACKTOP:
			var gray := Color(0.37, 0.365, 0.355).lerp(Color(0.49, 0.475, 0.445) if look % 3 else Color(0.46, 0.46, 0.455), age)
			return [Color(gray, age), Vector2(at, MapTileBuilder.BLACKTOP + half)]
		BRICKS:
			return [Color(BRICK[look % BRICK.size()], 0.22 if look % 3 > 0 else 0.30), Vector2(at, MapTileBuilder.PAVERS + half)]
		GRAVEL:
			return [Color(GRAVELS[look % GRAVELS.size()][0], age), Vector2(at, MapTileBuilder.CRUSHED + half)]
		DIRT:
			return [Color(EARTH.lightened(0.02 * (look % 5)), age), Vector2(at, MapTileBuilder.CRUSHED + half)]
	return [Color(POURED[look % POURED.size()], 0.45 * age), Vector2(at, MapTileBuilder.DRIVE + half)]


# ------------------------------------------------------------------ what is where

## Remembers that something lies from a to b, `half` meters to its sides.
func _enter(a: Vector2, b: Vector2, half: float, what: int) -> void:
	var id: int = keep.items.size() / 6
	keep.items.append_array([a.x, a.y, b.x, b.y, half, what])
	StreetEdges._mark(keep.grid, a, b, half + MARGIN, [id])


## Is there a driveway, a walk, a bed or a thing within `more` (up to MARGIN) meters of p? keep: "yard_keep" of a tile.
## but: a kind of them that doesn't count.
static func crowded(keep_: Dictionary, p: Vector2, more: float, but := -1) -> bool:
	if keep_.is_empty():
		return false
	var items: PackedFloat32Array = keep_.items
	for id: int in keep_.grid.get(Vector2i((p / CELL).floor()), PackedInt32Array()):
		var o := id * 6
		if int(items[o + 5]) == but:
			continue
		var near := Geometry2D.get_closest_point_to_segment(p, Vector2(items[o], items[o + 1]), Vector2(items[o + 2], items[o + 3]))
		if near.distance_to(p) < items[o + 4] + more:
			return true
	return false


## Is p on a driveway (or what else `what` says)?
static func on_drive(keep_: Dictionary, p: Vector2, what := DRIVE) -> bool:
	var items: PackedFloat32Array = keep_.items
	for id: int in keep_.grid.get(Vector2i((p / CELL).floor()), PackedInt32Array()):
		var o := id * 6
		if int(items[o + 5]) == what and Geometry2D.get_closest_point_to_segment(p, Vector2(items[o], items[o + 1]), Vector2(items[o + 2], items[o + 3])).distance_to(p) < items[o + 4]:
			return true
	return false


## Height of what one stands on at p: the ground, or the raised ground beside a street.
func _ground(p: Vector2) -> float:
	return MapTileBuilder.height_at(t, p.x, p.y) + maxf(StreetEdges.lift_at(edges, p), 0.0)


func _pole_near(p: Vector2, far: float) -> bool:
	for y in range(floori((p.y - far) / CELL), floori((p.y + far) / CELL) + 1):
		for x in range(floori((p.x - far) / CELL), floori((p.x + far) / CELL) + 1):
			for o: Vector2 in poles.get(Vector2i(x, y), []):
				if o.distance_to(p) < far:
					return true
	return false


## Within `more` meters of a sidewalk or path of the map?
func _on_path(p: Vector2, more: float) -> bool:
	var seen := {}
	for o: Vector2 in [Vector2(more, more), Vector2(more, -more), Vector2(-more, more), Vector2(-more, -more)]:
		var home := Vector2i(((p + o) / 16.0).floor())
		if seen.has(home):
			continue
		seen[home] = true
		var list: PackedInt32Array = path_at.get(home, PackedInt32Array())
		for e in range(0, list.size(), 2):
			var pts: PackedVector2Array = paths[list[e]].pts
			if Geometry2D.get_closest_point_to_segment(p, pts[list[e + 1]], pts[list[e + 1] + 1]).distance_to(p) < float(paths[list[e]].half) + more:
				return true
	return false


## Within `more` meters of a small road that is nobody's driveway?
func _on_lane(p: Vector2, more: float) -> bool:
	for piece: Array in cars.roads.get(CarSpots._cell(p), []):
		if not piece[3] and not t.vec.roads[piece[4]].has("dw") and Geometry2D.get_closest_point_to_segment(p, piece[0], piece[1]).distance_to(p) < float(piece[2]) + more:
			return true
	return false


## Room for something `r` meters around p? On the lawn, or with `curb` on the raised ground beside a street.
func _free(p: Vector2, r: float, curb := false) -> bool:
	if not Rect2(2, 2, TILE - 4, TILE - 4).has_point(p) or crowded(keep, p, r) or cars._on_road(p, r) or _pole_near(p, r + 0.35) or _on_path(p, r):
		return false
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if InteriorBuilder._inside_other(occ, p + o, -1):
			return false
	if not curb and StreetEdges.lift_at(edges, p) > 0.0:
		return false
	for d: PackedVector2Array in decks.get(Vector2i((p / CELL).floor()), []):
		if Geometry2D.is_point_in_polygon(p, d) or r > 0.3 and Geometry2D.is_point_in_polygon(p + (d[0] - p).limit_length(r), d):
			return false
	return not cars._fenced(p - Vector2(0.05, 0), p + Vector2(0.05, 0), r + 0.05)


## stoops_: from FrontSteps.plan(), wires: from PowerLines.plan().
func plan(edges_: Dictionary, yards: Dictionary, stoops_: Array, wires: Dictionary) -> void:
	edges = edges_
	t["yard_keep"] = keep
	t["planted"] = trees
	t["yard_things"] = []
	t["front_homes"] = []
	t["front_ways"] = ways
	if t.get("open_water", false):
		return
	world = yards.get("world")
	cars.runs = yards.runs
	paths = edges.lines.filter(func(l): return not l.bridge and l.c in ["footway", "sidewalk", "cycleway", "pedestrian", "path"])
	path_at = StreetEdges._segment_grid(paths)
	var data := StreetSigns.read(t.i, t.j)
	var posts: Array = wires.poles.map(func(p): return p.at) + data.posts.map(func(p): return p.at)
	for s: Dictionary in data.lights:
		posts.append_array(s.poles)
	for p: Vector2 in posts:
		var c := Vector2i((p / CELL).floor())
		if not poles.has(c):
			poles[c] = []
		poles[c].append(p)
	for d: PackedVector2Array in t.get("decks", []):
		var lo := d[0]
		var up := d[0]
		for p in d:
			lo = lo.min(p)
			up = up.max(p)
		for y in range(floori((lo.y - 1.0) / CELL), floori((up.y + 1.0) / CELL) + 1):
			for x in range(floori((lo.x - 1.0) / CELL), floori((up.x + 1.0) / CELL) + 1):
				if not decks.has(Vector2i(x, y)):
					decks[Vector2i(x, y)] = []
				decks[Vector2i(x, y)].append(d)
	for s: Dictionary in stoops_:
		if t.homes[s.bi] == 0:
			continue
		if is_same(s.door, plans[s.bi]):
			stoops[s.bi] = s
		var way: PackedVector2Array = s.way
		_enter((way[0] + way[1]) * 0.5, (way[2] + way[3]) * 0.5 - (s.out as Vector2) * 0.6, way[0].distance_to(way[1]) * 0.5, STOOP)
	for l: Dictionary in drives_of.values():
		for q in l.line.size() - 1:
			_enter(l.line[q], l.line[q + 1], float(l.road.w) * 0.5, DRIVE)
		for c: Dictionary in l.road.dw.cuts:
			_enter(c.p, c.p + c.n * 1.0, c.half + StreetEdges.FLARE, DRIVE)
	for l: Dictionary in drives_of.values():
		_pad(l)
	for bi in plans.size():
		if t.homes[bi] == 1:
			_yard(bi)
	_streets()


## More room at the end of a driveway: as wide as the garage, or for a second car beside the first.
func _pad(l: Dictionary) -> void:
	var dw: Dictionary = l.road.dw
	var pts: PackedVector2Array = l.line
	var end := pts[-1]
	var d := (end - pts[-2]).normalized()
	var x := Vector2(-d.y, d.x)
	var half: float = dw.half
	var lo := -half
	var up := half
	var long := 5.6
	var rnd: int = int(dw.look) + roundi(end.x * 7.0)
	if int(l.garage) >= 0:
		for p: Vector2 in occ.rings[l.garage]:
			lo = minf(lo, (p - end).dot(x) + 0.15)
			up = maxf(up, (p - end).dot(x) - 0.15)
		for p in pts:
			if p.distance_to(end) < 6.2:
				lo = minf(lo, (p - end).dot(x) - half)
				up = maxf(up, (p - end).dot(x) + half)
		lo = maxf(lo, -5.0)
		up = minf(up, 5.0)
	elif _share(rnd, 70) < 0.30 and end.distance_to(pts[-2]) > 9.0:
		var more := 2.3 + 0.5 * _share(rnd, 71)
		if InteriorBuilder._inside_other(occ, end + x * (half + 1.2) - d * 2.0, -1) or _share(rnd, 72) < 0.5:
			lo -= more
		else:
			up += more
	l["pads"] = []
	for side: float in [-1.0, 1.0]:
		var from := half * side
		var to := up if side > 0.0 else lo
		var wide := absf(to - from)
		if wide < 0.4:
			continue
		var m := end + x * (from + to) * 0.5
		var ok := not cars._fenced(m, m - d * long, wide * 0.5)
		for k in 8:
			for u: float in [-0.48, 0.0, 0.48]:
				var p := m - d * (0.2 + long * k / 7.0) + x * wide * u
				ok = ok and not InteriorBuilder._inside_other(occ, p, -1) and not cars._on_road(p, 0.2, 1) and not _on_lane(p, 0.2) and Rect2(1, 1, TILE - 2, TILE - 2).has_point(p) \
					and not crowded(keep, p, 0.1, DRIVE)
		if ok:
			l.pads.append([m, d, wide * 0.5, long])
			_enter(m, m - d * long, wide * 0.5, DRIVE)


func _yard(bi: int) -> void:
	var plan_: Dictionary = plans[bi]
	var ring: PackedVector2Array = occ.rings[bi]
	var mid := CarSpots._middle(ring)
	if not Rect2(0, 0, TILE, TILE).has_point(mid) or not plan_.has("in"):
		return
	var h: Dictionary = world.houses[world.house_of[bi]] if world != null and world.house_of.has(bi) else {}
	var away: Vector2 = -plan_["in"]
	var f: Vector2 = h.f if not h.is_empty() else away
	var x := Vector2(f.y, -f.x)
	var how := town.at(mid)
	var rnd := YardFences._hash(t, ring[0], 93)
	# "care": how much somebody looked after it, 0 to 1. The front of the house is `wall` meters from its middle, the lot goes
	# from x0 to x1 and `room` meters on from the wall to the street.
	var y := {"bi": bi, "rnd": rnd, "ring": ring, "mid": mid, "f": f, "x": x, "how": how, "door": plan_.c, "away": away, "house": h,
		"care": clampf(0.10 + 0.55 * _share(rnd, 0) + 0.45 * _hood(mid, 33) - (0.12 if how > 1.9 else 0.0), 0.0, 1.0)}
	var lo := INF
	var up := -INF
	var wall := 0.0
	for p in ring:
		lo = minf(lo, (p - mid).dot(x))
		up = maxf(up, (p - mid).dot(x))
		wall = maxf(wall, (p - mid).dot(f))
	y["wall"] = wall
	var room := 13.0 if how > COUNTRY else 18.0
	var ahead := StreetEdges.edge_ahead(edges, mid + f * (wall - 0.5), f, 40.0)
	if not ahead.is_empty():
		room = ahead.far - 0.5
	elif not h.is_empty():
		room = minf(room, float(h.front) - wall - 0.6)
	y["room"] = room
	var most := 3.5 if how > CITY else 6.0 if how > COUNTRY else 10.0
	var sides := [most, most]
	if not h.is_empty():
		for s in 2:
			sides[s] = minf(most, float(world._beside(h, s * 2 - 1)[0]) * 0.5)
	y["x0"] = lo - maxf(sides[0], 0.0)
	y["x1"] = up + maxf(sides[1], 0.0)
	var mh: Dictionary = t.vec.buildings[bi].get("mh", {})
	if not h.is_empty() and room > 1.5:
		_lawn(y)
	_walk(y)
	if not mh.is_empty():
		y.care = clampf(1.05 - float(mh.worn) * 0.9 - 0.25 * _share(rnd, 0), 0.0, 1.0)
		TrailerYards.furnish(self, y, mh)
	if mh.is_empty() or y.care > 0.45 and _share(rnd, 80) < 0.6:
		_beds(y)
	if mh.is_empty():
		_things(y)
	# (For YardsTest.)
	var drive: Dictionary = drives_of.get(bi, {})
	t.front_homes.append({"mid": mid, "f": f, "wall": wall, "room": room, "drive": -1 if drive.is_empty() else int(drive.road.dw.kind), "walk": int(y.walk.kind) if y.has("walk") else -1,
		"bed": y.get("plants", -1), "side": 0.0 if drive.is_empty() else (drive.line[-1] - mid).dot(x)})


## The front lawn is as its people left it. Where the map only knows that there is a lot of pavement around, it is one too.
func _lawn(y: Dictionary) -> void:
	var m: int = t.m
	var s := TILE / m
	var layers: PackedByteArray = t.layers
	var care: float = y.care
	var rnd: int = y.rnd
	var kinds := [GroundLayers.LAWN, GroundLayers.LAWN, GroundLayers.LAWN, GroundLayers.LAWN_WILD]
	if care < 0.22:
		kinds = [GroundLayers.MEADOW, GroundLayers.LAWN_WILD, GroundLayers.MEADOW, GroundLayers.DRY_GRASS] if rnd % 3 > 0 else [GroundLayers.LAWN_WILD, GroundLayers.DIRT, GroundLayers.LAWN_WILD, GroundLayers.LAWN_WILD]
	elif care < 0.55:
		kinds = [GroundLayers.LAWN_WILD, GroundLayers.LAWN_WILD, GroundLayers.LAWN, GroundLayers.LAWN_WILD]
	var seen := {}
	var v := float(y.wall) - 1.0
	var end: float = float(y.wall) + minf(y.room, 18.0) + 0.5
	while v < end + 1.9:
		var u: float = y.x0
		while u < float(y.x1) + 1.9:
			var p: Vector2 = y.mid + y.x * minf(u, y.x1) + y.f * minf(v, end)
			u += 2.0
			var c := Vector2i((p / s).floor())
			if seen.has(c) or c.x < 0 or c.y < 0 or c.x >= m or c.y >= m:
				continue
			seen[c] = true
			var q := c.y * m + c.x
			var g := layers[q] & 63
			if g in PAVED:
				if _on_lane((Vector2(c) + Vector2(0.5, 0.5)) * s, 1.0):
					continue
			elif not g in LAWNS:
				continue
			layers[q] = kinds[(c.x * 7 + c.y * 3 + rnd) % 4]
		v += 2.0
	t.layers = layers


# ------------------------------------------------------------------ the way to the door

func _walk(y: Dictionary) -> void:
	var bi: int = y.bi
	var plan_: Dictionary = plans[bi]
	if plan_.has("deck"):
		return
	var rnd: int = y.rnd
	var away: Vector2 = y.away
	var from: Vector2 = y.door + away * 0.08
	if stoops.has(bi):
		from = FrontSteps.foot_of(stoops[bi]) if stoops[bi].has("turn") else y.door + away * (float(stoops[bi].deep) + int(stoops[bi].steps) * FrontSteps.TREAD - 0.10)
	elif float(plan_.get("floor", 0.0)) - float(plan_.get("ground", 0.0)) > FrontSteps.LEAST:
		from = y.door + away * 0.7
	var how: float = y.how
	var odds := [[SLABS, 0.80], [BRICKS, 0.11], [STONES_, 0.06], [GRAVEL, 0.03]] if how > CITY else [[SLABS, 0.56], [BRICKS, 0.19], [STONES_, 0.17], [GRAVEL, 0.08]] if how > COUNTRY \
		else [[SLABS, 0.36], [STONES_, 0.30], [GRAVEL, 0.22], [BRICKS, 0.12]]
	var kind := _pick(odds, _hood(y.mid, 34) if _share(rnd, 11) < 0.3 else _share(rnd, 10))
	var half: float = {SLABS: 0.50 + 0.14 * _share(rnd, 12), BRICKS: 0.55, STONES_: 0.36, GRAVEL: 0.52}[kind]
	var look := int(_share(rnd, 13) * 997.0)
	# Straight on to the sidewalk, or over to the driveway.
	var ahead := StreetEdges.edge_ahead(edges, from, away, 32.0)
	var drive: Dictionary = drives_of.get(bi, {})
	var tries := []
	var walk := int(ahead.get("walk", 0))
	var on := 0.0
	if walk > 0 or not ahead.is_empty() and drive.is_empty():
		# Up to the middle of a sidewalk that the map has, which lies on top of it. Without one up to the curb.
		var over := _path_ahead(from, away, ahead.far + float(ahead.deep)) - float(ahead.far) if walk == 2 else 0.0
		on = ((over if over > 0.2 else 1.5) * absf(away.dot(ahead.n)) - 0.2 if walk == 2 else 0.0 if walk == 1 else maxf(float(ahead.deep) - StreetEdges.STONE - 0.2, 0.0)) / absf(away.dot(ahead.n))
		var path := _path_ahead(from, away, ahead.far - 0.5)
		if path > 1.2:
			tries.append([PackedVector2Array([from, from + away * path]), {}])
		else:
			tries.append([PackedVector2Array([from, ahead.at + away * (0.2 + on)]), ahead])
	elif ahead.is_empty() and drive.is_empty() and how > COUNTRY and _share(rnd, 14) < 0.5:
		var path := _path_ahead(from, away, 24.0)
		tries.append([PackedVector2Array([from, from + away * (path if path > 1.2 else 24.0)]), {}])
	if not drive.is_empty() and _share(rnd, 15) < (0.75 if how < COUNTRY else 1.0):
		var side := PackedVector2Array([from])
		var turn := from + away * (0.75 + half + 0.8 * _share(rnd, 16))
		var best := Vector2.INF
		for q in drive.line.size() - 1:
			var at := Geometry2D.get_closest_point_to_segment(turn, drive.line[q], drive.line[q + 1])
			if at.distance_to(turn) < best.distance_to(turn):
				best = at
		if best.distance_to(turn) < 17.0 and best.distance_to(turn) > float(drive.road.w) * 0.5 + 0.4:
			side.append(turn)
			side.append(best)
			tries.append([side, {}])
	if tries.size() > 1 and _share(rnd, 17) < (0.12 if how > CITY else 0.35):
		tries.reverse()
	for a: Array in tries:
		var pts := _clear(_rounded(a[0]) if kind != STONES_ else a[0], half)
		if pts.is_empty():
			continue
		var end := pts[-1]
		var w := {"pts": pts, "half": half, "kind": kind, "look": look, "age": 1.0 - float(y.care), "h1": 0.0, "level": 0.0}
		var edge: Dictionary = a[1]
		if not edge.is_empty() and end.distance_to(a[0][-1]) < 0.05 and edge.soft:
			w.h1 = float(edge.lift) + StreetEdges.HIGH * float(edge.back)
			w["level"] = on
			if walk > 0 and edge.back > 0.98 and how > 1.0 and _share(rnd, 18) < 0.5:
				_over_the_strip(edge, half, look)
		ways.append(w)
		for q in pts.size() - 1:
			_enter(pts[q], pts[q + 1], half, WALK)
		y["walk"] = w
		return


## How far from p along `dir` a sidewalk or path of the map runs across, or -1.
func _path_ahead(p: Vector2, dir: Vector2, far: float) -> float:
	var best := INF
	var seen := {}
	var d := 0.0
	while d < far + 8.0:
		var list: PackedInt32Array = path_at.get(Vector2i(((p + dir * minf(d, far)) / 16.0).floor()), PackedInt32Array())
		d += 8.0
		for e in range(0, list.size(), 2):
			var id := Vector2i(list[e], list[e + 1])
			if seen.has(id):
				continue
			seen[id] = true
			var a: Vector2 = paths[id.x].pts[id.y]
			var b: Vector2 = paths[id.x].pts[id.y + 1]
			if absf((b - a).normalized().dot(dir)) > 0.75:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(p, p + dir * far, a, b)
			if hit != null:
				best = minf(best, p.distance_to(hit))
	return best if best < INF else -1.0


## In older neighborhoods the walk goes on from the sidewalk to the curb.
func _over_the_strip(edge: Dictionary, half: float, look: int) -> void:
	var strip := StreetEdges.LAWN + 0.05 if edge.walk == 1 else float(edge.deep) - 1.9 - 0.4
	if strip < 1.2:
		return
	var a: Vector2 = edge.at - edge.n * (float(edge.deep) - strip)
	var b: Vector2 = edge.at - edge.n * (float(edge.deep) - StreetEdges.STONE)
	var side := (edge.n as Vector2).orthogonal() * (half + 0.2)
	for p: Vector2 in [a, b, a + side, a - side]:
		var up := StreetEdges.lift_at(edges, p + edge.n * 0.02)
		if up < float(edge.lift) + StreetEdges.HIGH * 0.97 or cars._on_road(p, StreetEdges.FLARE + 0.3, 2) or _pole_near(p, half + 0.2):
			return
	var up := float(edge.lift) + StreetEdges.HIGH
	ways.append({"pts": PackedVector2Array([a, b]), "half": half, "kind": SLABS, "look": look, "age": 0.6, "h1": up, "h0": up, "level": 0.0})
	_enter(a, b, half, WALK)


## A line with its bends made round.
static func _rounded(line: PackedVector2Array) -> PackedVector2Array:
	if line.size() < 3:
		return line
	var out := PackedVector2Array([line[0]])
	for q in range(1, line.size() - 1):
		var r := minf(1.3, minf(line[q].distance_to(line[q - 1]), line[q].distance_to(line[q + 1])) * 0.85)
		var a := line[q] + (line[q - 1] - line[q]).normalized() * r
		var b := line[q] + (line[q + 1] - line[q]).normalized() * r
		for e in 5:
			var g := e / 4.0
			out.append(a.lerp(line[q], g).lerp(line[q].lerp(b, g), g))
	out.append(line[-1])
	return out


## The line as far as it can go: up to a driveway or a street. [] if something is in the way.
func _clear(line: PackedVector2Array, half: float) -> PackedVector2Array:
	var out := PackedVector2Array([line[0]])
	var gone := 0.0
	var last := NAN
	for q in line.size() - 1:
		var long := line[q].distance_to(line[q + 1])
		if long < 0.02:
			continue
		var d := (line[q + 1] - line[q]) / long
		var o := d.orthogonal() * half
		var n := ceili(long / 0.65)
		for k in range(1, n + 1):
			var p := line[q] + d * long * k / n
			var on := gone + long * k / n
			if not Rect2(1, 1, TILE - 2, TILE - 2).has_point(p):
				return PackedVector2Array()
			if cars._on_road(p, 0.0) or on_drive(keep, p):
				if on < 0.8:
					return PackedVector2Array()
				out.append(p + d * 0.35)
				return out if not cars._fenced(line[0], p, half * 0.6) or out.size() > 2 else PackedVector2Array()
			if _pole_near(p, half + 0.25) or on > 0.5 and (InteriorBuilder._inside_other(occ, p, -1) or InteriorBuilder._inside_other(occ, p + o, -1) or InteriorBuilder._inside_other(occ, p - o, -1)):
				return PackedVector2Array()
			var h := MapTileBuilder.height_at(t, p.x, p.y)
			if not is_nan(last) and absf(h - last) > 0.26:
				return PackedVector2Array()
			last = h
		if cars._fenced(line[q] + d * minf(0.3, long * 0.5), line[q + 1], half * 0.6):
			return PackedVector2Array()
		gone += long
		out.append(line[q + 1])
	return out if gone > 0.8 else PackedVector2Array()


# ------------------------------------------------------------------ flower beds

func _beds(y: Dictionary) -> void:
	var rnd: int = y.rnd
	var care: float = y.care
	if _share(rnd, 20) > 0.34 + 0.60 * care:
		return
	var soil: Color = Color(_of(BARK, rnd, 21), 0.0)
	var pick := _share(rnd, 22)
	if care < 0.35 or pick < 0.20:
		soil = Color(0.32, 0.25, 0.18, 0.25)
	elif pick > 0.80:
		soil = Color(_of(PEBBLES, rnd, 21), 0.5 if pick > 0.88 else 0.75)
	var style := {"soil": soil, "border": _pick([[0, 0.30], [1, 0.25], [2, 0.20], [3, 0.10], [4, 0.15]], _share(rnd, 23)), "shape": int(_share(rnd, 24) * 3.0),
		"plants": _pick([[0, 0.15], [1, 0.19], [2, 0.12], [3, 0.16], [4, 0.17], [5, 0.21]], _share(rnd, 25)) if care > 0.3 else 6,
		"green": _of(GREEN, rnd, 26), "petals": [_of(PETALS, rnd, 27), _of(PETALS, rnd, 28)], "flowers": _share(rnd, 30), "deep": 0.85 + 0.65 * _share(rnd, 29)}
	var ring: PackedVector2Array = y.ring
	var doors := []                      # [place, how much of the wall it takes to each side]
	for e: Dictionary in InteriorBuilder.all_doors(plans[y.bi]):
		doors.append([e.c, InteriorBuilder.door_w(e) * 0.5 + 0.45])
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var long := a.distance_to(b)
		if long < 1.7:
			continue
		var d := (b - a) / long
		var o := Vector2(d.y, -d.x)
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + o * 0.05, ring):
			o = -o
		if o.dot(y.f) < 0.9:
			continue
		var deep: float = style.deep
		# Where there is room for it along the wall.
		var n := int(long / STEP)
		var from := -1
		for k in n + 2:
			var p := a + d * (k * STEP)
			var ok := k <= n and not doors.any(func(e): return (e[0] as Vector2).distance_to(p + o * 0.2) < e[1]) and not crowded(keep, p + o * 0.3, 0.16) and not crowded(keep, p + o * deep, 0.10) and StreetEdges.lift_at(edges, p + o * (deep + 0.2)) <= 0.0 \
				and not InteriorBuilder._inside_other(occ, p + o * 0.35, -1) and not InteriorBuilder._inside_other(occ, p + o * (deep + 0.3), -1) and not cars._on_road(p + o * deep, 0.15) \
				and not cars._fenced(p + o * 0.2, p + o * deep, 0.16)
			if ok:
				if from < 0:
					from = k
			elif from >= 0:
				var s0 := from * STEP
				var s1 := minf((k - 1) * STEP, long)
				if s1 - s0 > 1.2:
					_bed(y, style, a + d * s0, d, o, s1 - s0, deep, q * 100 + from)
				from = -1


## One bed along a wall, from a on `long` meters along d, going out along o. (Never on the raised ground beside a street.)
func _bed(y: Dictionary, style: Dictionary, a: Vector2, d: Vector2, o: Vector2, long: float, deep: float, own: int) -> void:
	var line := []                       # its outer edge: [along, out]
	match int(style.shape):
		0: line = [[0.0, 0.0], [0.0, deep], [long, deep], [long, 0.0]]
		1:
			var cut := minf(0.45, long * 0.25)
			line = [[0.0, 0.0], [0.0, deep - cut], [cut, deep], [long - cut, deep], [long, deep - cut], [long, 0.0]]
		_:
			line = [[0.0, 0.0]]
			var n := maxi(3, roundi(long / 0.8))
			for k in n + 1:
				line.append([long * k / n, deep * (0.62 + 0.38 * absf(sin(PI * k / n * maxf(1.0, roundf(long / 3.2)))))])
			line.append([long, 0.0])
	var ring := PackedVector2Array()
	for e: Array in line:
		ring.append(a + d * e[0] + o * (e[1] if e[1] > 0.0 else -0.05))
	beds.append([ring, style.soil])
	y["plants"] = style.plants
	_enter(a + o * deep * 0.5, a + d * long + o * deep * 0.5, deep * 0.5, BED)
	var border := int(style.border)
	for q in range(0, ring.size() - 1) if border > 0 else []:
		var p0: Vector2 = a + d * line[q][0] + o * line[q][1]
		var p1: Vector2 = a + d * line[q + 1][0] + o * line[q + 1][1]
		var far := p0.distance_to(p1)
		if far < 0.1:
			continue
		var e := (p1 - p0) / far
		if border == 4:
			var n := maxi(1, roundi(far / 0.27))
			for k in n:
				var p := p0 + e * far * (k + 0.5) / n
				var r := YardFences._hash(t, p, 5)
				parts.put(YardKit.STONE, Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y), p.y), Vector2.from_angle(_share(r, 0) * TAU), (_of(STONES, r, 1) as Color).lightened(0.12 * _share(r, 2)), 0.85 + 0.4 * _share(r, 3))
			continue
		var n := maxi(1, ceili(far / 1.3))
		for k in n:
			var p := p0 + e * far * (k + 0.5) / n
			parts.put(YardKit.EDGE, Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y), p.y), e.orthogonal(), BORDERS[border], 1.0, far / n + (0.06 if border != 3 else 0.02), 1.0 if border != 3 else 0.75)
	_plants(y, style, a, d, o, long, deep, own)


func _plants(y: Dictionary, style: Dictionary, a: Vector2, d: Vector2, o: Vector2, long: float, deep: float, own: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(y.rnd, own))
	var green: Color = style.green
	# Rows are of one kind of shrub, flower or hosta (which: 0 to 1, see PlantKit), beds with a bit of everything are not.
	var one := _share(y.rnd, 31)
	var mixed := int(style.plants) > 4
	var put := func(kind: int, s: float, out: float, size: float, tint: Color, wide := 1.0, tall := 1.0, turn := true, which := -1.0) -> void:
		var p: Vector2 = a + d * s + o * out
		if which < 0.0:
			which = rng.randf() if mixed else one
		if kind == YardKit.BUSH and tint.r > tint.g:
			which = 0.0                      # a dead one doesn't bloom
		parts.put(kind, Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y), p.y), Vector2.from_angle(rng.randf() * TAU) if turn else o, tint, size, wide, tall, which)
	var some := func(c: Color) -> Color:
		var f := rng.randf_range(0.86, 1.14)
		return Color(c.r * f, c.g * f, c.b * f)
	var back := minf(deep * 0.5, 0.62)
	match int(style.plants):
		0:                                       # clipped to a low hedge
			var n := maxi(1, roundi((long - 0.2) / 0.92))
			var step := (long - 0.2) / n
			var high := rng.randf_range(0.75, 1.15)
			for k in n:
				put.call(YardKit.BOX, 0.1 + (k + 0.5) * step, back, 0.86, some.call(green), step / 0.86 / 0.86, high, false)
			if deep > 1.2:
				_flowers(put, some, style, rng, long, deep - 0.22, 0.42)
		1:
			var n := maxi(1, roundi((long - 0.1) / 1.12))
			for k in n:
				if rng.randf() < 0.07:
					continue
				put.call(YardKit.BUSH, (k + 0.5) * long / n, back, rng.randf_range(0.78, 1.08), some.call(green if rng.randf() > 0.05 else DEAD))
		2:
			for s: float in [0.5, long - 0.5] if long > 2.2 else [long * 0.5]:
				put.call(YardKit.CONE, s, back, rng.randf_range(0.85, 1.05), some.call(GREEN[3]))
			var n := int((long - 2.0) / 0.95)
			for k in n:
				put.call(YardKit.BUSH, 1.0 + (k + 0.5) * (long - 2.0) / n, back, rng.randf_range(0.62, 0.8), some.call(green))
		3:                                       # shrubs with hostas before them
			var n := maxi(1, roundi((long - 0.1) / 1.25))
			for k in n:                          # two kinds in turn
				put.call(YardKit.BUSH, (k + 0.5) * long / n, back, rng.randf_range(0.88, 1.18), some.call(green), 1.0, 1.0, true, fposmod(one + 0.4 * (k % 2), 1.0))
			for k in int(long / 0.62) if deep > 1.05 else 0:
				put.call(YardKit.HOSTA, 0.3 + k * 0.62, deep - 0.28, rng.randf_range(0.7, 1.0), some.call(HOSTAS[y.rnd % HOSTAS.size()]))
		4:
			_flowers(put, some, style, rng, long, deep * 0.30, 0.40)
			_flowers(put, some, style, rng, long, deep * 0.68, 0.40)
		5:                                       # a bit of everything
			var s := 0.35
			while s < long - 0.25:
				var r := rng.randf()
				if r < 0.22:
					put.call(YardKit.BUSH, s, back, rng.randf_range(0.6, 0.95), some.call(green))
					s += 0.45
				elif r < 0.36:
					put.call(YardKit.TALL_GRASS, s, back, rng.randf_range(0.8, 1.15), some.call(GRASSES[y.rnd % GRASSES.size()]))
				elif r < 0.62:
					put.call(YardKit.HOSTA, s, back + rng.randf_range(-0.1, 0.2), rng.randf_range(0.75, 1.1), some.call(HOSTAS[rng.randi() % HOSTAS.size()]))
				elif r < 0.68:
					put.call(YardKit.CONE, s, back, rng.randf_range(0.65, 0.85), some.call(GREEN[3]))
				elif r < 0.74:
					put.call(YardKit.BUSH, s + 0.1, back, rng.randf_range(1.0, 1.25), some.call(green), 1.0, 1.2)
					s += 0.55
				else:
					put.call(YardKit.FLOWERS, s, back + rng.randf_range(-0.15, 0.25), rng.randf_range(0.85, 1.25), some.call(style.petals[rng.randi() % 2]))
				s += rng.randf_range(0.50, 0.72)
		_:                                       # nobody has weeded here
			var s := 0.3
			while s < long:
				var r := rng.randf()
				if r < 0.45:
					put.call(YardKit.TALL_GRASS, s, back, rng.randf_range(0.6, 1.0), some.call(GRASSES[rng.randi() % GRASSES.size()]))
				elif r < 0.62:
					put.call(YardKit.BUSH, s, back, rng.randf_range(0.7, 1.15), some.call(DEAD if r < 0.52 else green), 1.0, rng.randf_range(0.9, 1.3))
				s += rng.randf_range(0.6, 1.5)


static func _flowers(put: Callable, some: Callable, style: Dictionary, rng: RandomNumberGenerator, long: float, out: float, step: float) -> void:
	var n := int((long - 0.3) / step)
	for k in n:
		if rng.randf() > 0.08:
			put.call(YardKit.FLOWERS, 0.3 + k * step + rng.randf_range(-0.06, 0.06), out + rng.randf_range(-0.05, 0.05), rng.randf_range(0.8, 1.1), some.call(style.petals[k % 2]), 1.0, 1.0, true, fposmod(float(style.get("flowers", 0.0)) + 0.37 * (k % 2), 1.0))


# ------------------------------------------------------------------ what people have

## Puts a thing there if there is room. NAN: on the ground.
func _put(kind: int, p: Vector2, way: Vector2, r: float, tint := Color.WHITE, size := 1.0, curb := false) -> bool:
	if not _free(p, r, curb):
		return false
	_stand(kind, p, way, r, tint, size)
	return true


func _stand(kind: int, p: Vector2, way: Vector2, r: float, tint := Color.WHITE, size := 1.0) -> void:
	parts.put(kind, Vector3(p.x, _ground(p), p.y), way, tint, size)
	_enter(p - Vector2(0.02, 0), p + Vector2(0.02, 0), r * 0.8, THING)
	if YardKit.SOLID.has(kind) or TrailerKit.SOLID.has(kind):
		t.yard_things.append([p, r * 0.8])


## Somewhere on the front lawn, `r` meters from everything, or INF. near: rather close to the house.
func _spot(y: Dictionary, r: float, rng: RandomNumberGenerator, near := false) -> Vector2:
	for _try in 7:
		var u := rng.randf_range(float(y.x0) + r, float(y.x1) - r)
		var most: float = maxf(minf(y.room, 16.0) - r, 0.0)
		var v: float = float(y.wall) + (rng.randf_range(0.6, minf(3.0, most)) if near else rng.randf_range(minf(1.8, most), most))
		var p: Vector2 = y.mid + y.x * u + y.f * v
		if _free(p, r):
			return p
	return Vector2.INF


func _things(y: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(y.rnd, 41))
	var how: float = y.how
	var care: float = y.care
	var f: Vector2 = y.f
	var x: Vector2 = y.x
	var drive: Dictionary = drives_of.get(y.bi, {})
	# Where the driveway meets the street: [place at the curb, into the lot, half its width].
	var mouth := []
	if not drive.is_empty():
		var cuts: Array = drive.road.dw.cuts
		if not cuts.is_empty():
			mouth = [cuts[0].p, cuts[0].n, float(cuts[0].half) + StreetEdges.FLARE]
		else:
			var line: PackedVector2Array = drive.line
			var d := (line[1] - line[0]).normalized()
			var s := 0.0
			while s < 9.0 and cars._on_road(line[0] + d * s, 0.0, 1):
				s += 0.3
			if s > 0.0 and s < 9.0:
				mouth = [line[0] + d * s, d, float(drive.road.w) * 0.5 + 0.8]
	var hand := 1.0 if rng.randf() < 0.5 else -1.0
	if not mouth.is_empty():
		var along := (mouth[1] as Vector2).orthogonal() * hand
		if how < 1.25 and rng.randf() < 0.85:
			var tint: Color = MAILBOXES[rng.randi() % MAILBOXES.size()]
			var brick := care > 0.6 and rng.randf() < 0.22
			_put(YardKit.BRICK_MAILBOX if brick else YardKit.MAILBOX, mouth[0] + along * (float(mouth[2]) + 0.6) + mouth[1] * (0.55 if not (drive.road.dw.cuts as Array).is_empty() else 1.0), -mouth[1], 0.22,
				BRICK[rng.randi() % BRICK.size()] if brick else tint, 1.0, true)
		if how > COUNTRY and rng.randf() < 0.30:
			var tint: Color = CARTS[int(_hood(y.mid, 35, 900.0) * CARTS.size()) % CARTS.size()]
			var p: Vector2 = mouth[0] - along * (float(mouth[2]) + 0.5) + mouth[1] * 0.75
			if _put(YardKit.CART, p, (-mouth[1] as Vector2).rotated(rng.randf_range(-0.2, 0.2)), 0.36, tint, 1.0, true) and rng.randf() < 0.55:
				_put(YardKit.BIN, p - along * 0.85, (-mouth[1] as Vector2).rotated(rng.randf_range(-0.4, 0.4)), 0.32, Color(0.16, 0.32, 0.58) if rng.randf() < 0.7 else Color(0.20, 0.42, 0.26), 1.0, true)
	if not drive.is_empty() and rng.randf() < 0.10:
		var line: PackedVector2Array = drive.line
		var d := (line[-1] - line[-2]).normalized()
		var o := d.orthogonal() * hand
		for s: float in [hand, -hand]:
			var side := d.orthogonal() * s
			if _put(YardKit.HOOP, line[-1] - d * minf(3.5, line[-1].distance_to(line[-2]) * 0.4) + side * (float(drive.road.w) * 0.5 + 0.62), -side, 0.45):
				break
	# At the corners of the house.
	for s: float in [hand, -hand]:
		var wall := _side_wall(y, s)
		if wall.is_empty():
			continue
		var corner: Vector2 = wall[0]
		var out: Vector2 = wall[1]
		if s == hand and how > COUNTRY and rng.randf() < 0.42:
			var tint: Color = CARTS[int(_hood(y.mid, 35, 900.0) * CARTS.size()) % CARTS.size()]
			_put(YardKit.CART, corner - f * 0.9 + out * 0.48, out, 0.34, tint)
			if rng.randf() < 0.4:
				_put(YardKit.CART, corner - f * 1.7 + out * 0.48, out, 0.34, Color(0.17, 0.30, 0.52))
		if s != hand and rng.randf() < 0.45:
			_put(YardKit.COOLER, corner - f * minf(3.2, wall[2] * 0.6) + out * 0.72, out, 0.48)
		if s == hand and rng.randf() < (0.16 if how < COUNTRY else 0.05):
			_put(YardKit.WOODPILE, corner - f * minf(3.6, wall[2] * 0.7) + out * 0.42, out, 0.40)
		if s != hand and rng.randf() < 0.16:
			_put(YardKit.HOSE, corner + f * -0.7 + out * 0.6, out, 0.42, [Color(0.18, 0.42, 0.22), Color(0.72, 0.58, 0.16), Color(0.15, 0.30, 0.45)][rng.randi() % 3])
		if how < COUNTRY and s == hand and rng.randf() < 0.5:
			_put(YardKit.TANK, corner - f * minf(5.0, wall[2] * 0.7) + out * 3.4, f.rotated(PI * 0.5 * (rng.randi() % 2)), 1.5)
	# At the door.
	_at_the_door(y, rng)
	# Beside the walk.
	if y.has("walk"):
		var pts: PackedVector2Array = y.walk.pts
		var half: float = y.walk.half
		var long := 0.0
		for q in pts.size() - 1:
			long += pts[q].distance_to(pts[q + 1])
		if rng.randf() < 0.10 * (1.0 + care) and how > 0.3:
			var at := _along(pts, minf(long * 0.75, long - 1.0))
			_put(YardKit.LAMP, at[0] + at[1].orthogonal() * hand * (half + 0.35), f, 0.2, Color(0.10, 0.10, 0.11) if rng.randf() < 0.75 else Color(0.88, 0.88, 0.86))
		if care > 0.5 and rng.randf() < 0.24 and long > 3.0:
			var s := 0.7
			while s < long - 0.6:
				var at := _along(pts, s)
				for e: float in [1.0, -1.0]:
					var p: Vector2 = at[0] + at[1].orthogonal() * e * (half + 0.16)
					if StreetEdges.lift_at(edges, p) <= 0.0 and not crowded(keep, p, 0.05, WALK) and not cars._on_road(p, 0.1):
						parts.put(YardKit.PATH_LIGHT, Vector3(p.x, _ground(p), p.y), f)
				s += 1.7
		elif care > 0.62 and rng.randf() < 0.30 and long > 3.0:
			# Flowers all along it.
			var c0: Color = PETALS[rng.randi() % PETALS.size()]
			for e: float in [1.0, -1.0]:
				var s := 0.6
				while s < long - 0.5:
					var at := _along(pts, s)
					var p: Vector2 = at[0] + at[1].orthogonal() * e * (half + 0.24)
					if StreetEdges.lift_at(edges, p) <= 0.0 and not crowded(keep, p, 0.08, WALK) and not cars._on_road(p, 0.15):
						parts.put(YardKit.FLOWERS, Vector3(p.x, _ground(p), p.y), Vector2.from_angle(s * 9.0), c0.lightened(rng.randf() * 0.15), rng.randf_range(0.7, 0.95))
					s += 0.5
	if y.house.is_empty() or float(y.room) < 3.0:
		return
	# On the lawn.
	if rng.randf() < (0.30 if how > CITY else 0.42) and float(y.room) > 5.0:
		var key: String = YARD_TREES[rng.randi() % YARD_TREES.size()]
		var p := _spot(y, 1.6 if how > CITY else 2.2, rng)
		if p != Vector2.INF:
			trees.append([key, p, 3.6 if how > CITY else 5.0, 0 if rng.randf() < 0.6 else 1, 99.0])
			_enter(p - Vector2(0.02, 0), p + Vector2(0.02, 0), 0.7, THING)
			if care > 0.45:
				var ring := PackedVector2Array()
				for k in 8:
					ring.append(p + Vector2.from_angle(TAU * k / 8.0) * (0.85 + 0.12 * _share(y.rnd, 60 + k)))
				beds.append([ring, Color(_of(BARK, y.rnd, 21), 0.0)])
	var chance := func(share: float) -> bool: return rng.randf() < share
	if chance.call(0.025):
		_lawn_thing(y, YardKit.FLAGPOLE, 0.5, rng)
	if chance.call(0.045):
		_lawn_thing(y, YardKit.FOR_SALE, 0.7, rng, [Color(0.66, 0.13, 0.12), Color(0.12, 0.25, 0.48), Color(0.10, 0.36, 0.22), Color(0.80, 0.52, 0.10)][rng.randi() % 4])
	if chance.call(0.06):
		_lawn_thing(y, YardKit.YARD_SIGN, 0.4, rng, [Color(0.62, 0.14, 0.14), Color(0.13, 0.24, 0.50), Color(0.14, 0.40, 0.24)][rng.randi() % 3])
	# Some have none of these, some have many.
	var likes := pow(rng.randf(), 3.0) * 5.0
	while likes > 0.35:
		likes -= 1.0
		match rng.randi() % 13:
			0, 1:
				var at := _spot(y, 0.35, rng, true)
				if at != Vector2.INF:
					_stand(YardKit.GNOME, at, f.rotated(rng.randf_range(-0.7, 0.7)), 0.2, [Color(0.20, 0.34, 0.62), Color(0.24, 0.48, 0.28), Color(0.66, 0.22, 0.20)][rng.randi() % 3], rng.randf_range(0.8, 1.15))
			2:
				var at := _spot(y, 0.8, rng)
				if at != Vector2.INF:
					for k in 2 + rng.randi() % 3:
						_put(YardKit.FLAMINGO, at + Vector2.from_angle(k * 2.3) * 0.42 * k, Vector2.from_angle(rng.randf() * TAU), 0.2, Color.WHITE, rng.randf_range(0.9, 1.1))
			3: _lawn_thing(y, YardKit.BIRDBATH, 0.45, rng)
			4: _lawn_thing(y, YardKit.ORB, 0.35, rng, [Color(0.15, 0.32, 0.66), Color(0.50, 0.18, 0.50), Color(0.16, 0.48, 0.46), Color(0.72, 0.60, 0.24)][rng.randi() % 4])
			5:
				var at := _spot(y, 0.75, rng, true)
				if at != Vector2.INF:
					_stand(YardKit.BENCH, at, f, 0.7, [Color(0.52, 0.36, 0.23), Color(0.60, 0.57, 0.52), Color(0.30, 0.42, 0.32)][rng.randi() % 3])
			6:
				var at := _spot(y, 1.0, rng)
				if at != Vector2.INF:
					var tint: Color = CHAIRS[rng.randi() % CHAIRS.size()]
					var side := x * 0.62
					for s: float in [1.0, -1.0]:
						if _free(at + side * s, 0.45):
							_stand(YardKit.CHAIR, at + side * s, (f - x * 0.35 * s).normalized(), 0.4, tint)
			7:
				_lawn_thing(y, YardKit.TRICYCLE, 0.4, rng, [Color(0.80, 0.16, 0.14), Color(0.20, 0.40, 0.75), Color(0.90, 0.45, 0.65)][rng.randi() % 3])
				_lawn_thing(y, YardKit.BALL, 0.25, rng, [Color(0.85, 0.35, 0.12), Color(0.90, 0.88, 0.82), Color(0.20, 0.45, 0.80)][rng.randi() % 3])
			8, 9:
				var at := _spot(y, 0.7, rng)
				if at != Vector2.INF:
					var tint: Color = _of(STONES, rng.randi() % 99, 1)
					_stand(YardKit.BOULDER, at, Vector2.from_angle(rng.randf() * TAU), 0.55, tint, rng.randf_range(0.7, 1.25))
					if rng.randf() < 0.4:
						_put(YardKit.BOULDER, at + Vector2.from_angle(rng.randf() * TAU) * 0.85, Vector2.from_angle(rng.randf() * TAU), 0.3, tint, rng.randf_range(0.4, 0.6))
			10: _lawn_thing(y, YardKit.WHEEL, 0.6, rng, Color(0.46, 0.35, 0.25))
			11: _lawn_thing(y, YardKit.WELL if rng.randf() < 0.35 else YardKit.BIRDBATH, 0.8, rng, STONES[rng.randi() % STONES.size()])
			12: _lawn_thing(y, YardKit.BARROW, 0.7, rng, [Color(0.18, 0.36, 0.22), Color(0.66, 0.16, 0.13), Color(0.25, 0.33, 0.48)][rng.randi() % 3])


func _lawn_thing(y: Dictionary, kind: int, r: float, rng: RandomNumberGenerator, tint := Color.WHITE) -> void:
	var at := _spot(y, r, rng)
	if at != Vector2.INF:
		_stand(kind, at, (y.f as Vector2).rotated(rng.randf_range(-0.35, 0.35)), r * 0.8, tint)


## A place on a line, `s` meters along: [place, direction].
static func _along(pts: PackedVector2Array, s: float) -> Array:
	for q in pts.size() - 1:
		var long := pts[q].distance_to(pts[q + 1])
		if s <= long or q == pts.size() - 2:
			var d := (pts[q + 1] - pts[q]) / maxf(long, 0.001)
			return [pts[q] + d * s, d]
		s -= long
	return [pts[0], Vector2.RIGHT]


## The wall of a house on one side (-1, 1): [its corner in front, away from it, its length], or [].
func _side_wall(y: Dictionary, s: float) -> Array:
	var ring: PackedVector2Array = y.ring
	var best := []
	var most := -INF
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var d := (b - a).normalized()
		if absf(d.dot(y.f)) < 0.92 or a.distance_to(b) < 2.0:
			continue
		var out: Vector2 = y.x * s
		out = d.orthogonal() * signf(d.orthogonal().dot(out))
		var at: float = (a - y.mid).dot(y.x) * s
		if at > most:
			most = at
			best = [a if a.dot(y.f) > b.dot(y.f) else b, out, a.distance_to(b)]
	return best


func _at_the_door(y: Dictionary, rng: RandomNumberGenerator) -> void:
	var bi: int = y.bi
	var plan_: Dictionary = plans[bi]
	if plan_.has("deck"):
		return
	var away: Vector2 = y.away
	var e := away.orthogonal()
	var door: Vector2 = y.door
	var wide := InteriorBuilder.door_w(plan_) * 0.5
	var stoop: Dictionary = stoops.get(bi, {})
	var z := _ground(door + away * 0.4) if stoop.is_empty() else float(stoop.z)
	var fits := func(s: float) -> bool:              # on the landing, or on the ground before the wall
		var p := door + e * s + away * 0.3
		if stoop.is_empty():
			return StreetEdges.lift_at(edges, p) <= 0.0 and not InteriorBuilder._inside_other(occ, p, -1) and not crowded(keep, p, 0.1)
		return s > float(stoop.lo) + 0.2 and s < float(stoop.up) - 0.2
	if rng.randf() < 0.20:
		# The flag at the wall beside the door.
		var s := (wide + 0.42) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p := door + e * s
		if Geometry2D.is_point_in_polygon(p - away * 0.1, y.ring) and not Geometry2D.is_point_in_polygon(p + away * 0.1, y.ring):
			parts.put(YardKit.FLAG, Vector3(p.x, maxf(z, float(plan_.get("floor", z))) + 1.75, p.y) + Vector3(away.x, 0, away.y) * 0.02, away)
	var porch: bool = not stoop.is_empty() and stoop.shape == FrontSteps.PORCH
	if rng.randf() < 0.18 + 0.35 * float(y.care):
		var tint: Color = PETALS[rng.randi() % PETALS.size()]
		for s: float in [wide + 0.26, -wide - 0.26]:
			if fits.call(s):
				var p := door + e * s + away * (0.26 if stoop.is_empty() else minf(0.3, float(stoop.deep) - 0.2))
				parts.put(YardKit.POT, Vector3(p.x, z, p.y), away, tint, rng.randf_range(0.9, 1.15))
	elif rng.randf() < 0.10:
		var s := (wide + 0.28) * (1.0 if rng.randf() < 0.5 else -1.0)
		if fits.call(s):
			var p := door + e * s + away * 0.28
			parts.put(YardKit.GOOSE, Vector3(p.x, z, p.y), away, [Color(0.75, 0.20, 0.22), Color(0.88, 0.76, 0.22), Color(0.25, 0.42, 0.68), Color(0.80, 0.50, 0.62)][rng.randi() % 4])
	if porch and rng.randf() < 0.6:
		var room := [float(stoop.up) - wide - 0.5, -float(stoop.lo) - wide - 0.5]
		var side := 0 if room[0] > room[1] else 1
		if room[side] > 0.75 and float(stoop.deep) > 1.2:
			var s: float = (wide + 0.5 + room[side] * 0.5) * (1.0 if side == 0 else -1.0)
			var p := door + e * s + away * 0.52
			parts.put(YardKit.CHAIR, Vector3(p.x, z, p.y), away, CHAIRS[rng.randi() % CHAIRS.size()])


# ------------------------------------------------------------------ along the streets

func _streets() -> void:
	# Hydrants, at some of the corners.
	for c: Dictionary in edges.patches:
		var bend: PackedVector2Array = c.bend
		var rnd := YardFences._hash(t, c.c, 51)
		if town.at(c.c) < 0.9 or _share(rnd, 0) > 0.24:
			continue
		var along: Vector2 = (bend[0] - c.c).normalized()
		var into: Vector2 = bend[-1] - c.c
		into = (into - along * into.dot(along)).normalized()
		var p: Vector2 = bend[0] + along * 1.9 + into * 0.62
		if StreetEdges.lift_at(edges, p) > StreetEdges.HIGH * 0.9 and not StreetEdges.paved_at(edges, p):
			_put(YardKit.HYDRANT, p, -into, 0.3, HYDRANTS[int(_hood(c.c, 36, 2000.0) * HYDRANTS.size()) % HYDRANTS.size()], 1.0, true)
	# Trees between the curb and the sidewalk.
	for run: Dictionary in edges.runs:
		if run.median or run.fill > 0.0:
			continue
		var st: Dictionary = run.at
		var s := 5.0
		for k in st.s.size() - 1:
			while s < st.s[k + 1]:
				var at := s
				s += 11.5
				if at < st.s[k] or not st.in[k] or st.corner[k] or st.hard[k] or st.back[k] < 0.98 or st.low[k] < 0.98:
					continue
				var strip := StreetEdges.LAWN if st.walk[k] else float(st.deep[k]) - 1.9 - 0.75 if st.path[k] else 0.0
				if strip < 1.35 or strip > 5.0 or float(st.deep[k]) < strip + 0.5:
					continue
				var f := (at - float(st.s[k])) / maxf(float(st.s[k + 1]) - float(st.s[k]), 0.01)
				var n: Vector2 = (st.n[k] as Vector2).normalized()
				var p: Vector2 = (st.p[k] as Vector2).lerp(st.p[k + 1], f) + n * (strip + StreetEdges.STONE) * 0.5
				var rnd := YardFences._hash(t, p, 52)
				var green := _hood(p, 42, 210.0)
				if _share(rnd, 0) > 0.04 + 0.62 * green * green or town.at(p) < 0.85:
					continue
				if not Rect2(1, 1, TILE - 2, TILE - 2).has_point(p) or cars._on_road(p, 1.5, 2) or crowded(keep, p, 0.7) or _pole_near(p, 5.0):
					continue
				var alike: String = STREET_TREES[int(_hood(p, 43, 130.0) * STREET_TREES.size()) % STREET_TREES.size()]
				var key: String = alike if _share(rnd, 1) < 0.7 else _of(STREET_TREES, rnd, 2)
				# (Those that grew up between others have their branches higher up, like trees at a street that somebody trims.)
				trees.append([key, p, 6.5, 0 if _share(rnd, 4) < 0.18 else 11 if _share(rnd, 4) < 0.66 else 13 + int(_share(rnd, 3) * 2.0), 99.0])
				_enter(p - Vector2(0.02, 0), p + Vector2(0.02, 0), 0.5, THING)


# ------------------------------------------------------------------ the meshes

## {"drives": mesh or null, "ways": [mesh or null], "paths": [mesh or null], "parts", "solid"}. The paths are the walks of
## plain concrete and the stepping stones: the road shader draws them, like the sidewalks (see StreetEdges.draw()).
func draw(ground: GroundDrape) -> Dictionary:
	var drive := MapTileBuilder.Acc.new()
	for l: Dictionary in drives_of.values():
		_draw_drive(drive, ground, l)
	var out := parts.done() if not parts.list.is_empty() else {"parts": [], "solid": null}
	out["drives"] = drive.mesh()
	var pieces := []
	for k in PIECES * PIECES:
		pieces.append(MapTileBuilder.Acc.new())
	for b: Array in beds:
		var ring: PackedVector2Array = b[0]
		ground.patch(pieces[StreetEdges._piece(ring[0])], ring, 0.022, b[1], Vector2(3.0, MapTileBuilder.BED + 50.0))
	for w: Dictionary in ways:
		_draw_walk(pieces[StreetEdges._piece(w.pts[0])], ground, w)
	out["ways"] = []
	out["paths"] = []
	for acc: MapTileBuilder.Acc in pieces:
		var parts := acc.split(MapTileBuilder.DRIVE)
		out.paths.append((parts[0] as MapTileBuilder.Acc).mesh())
		out.ways.append((parts[1] as MapTileBuilder.Acc).mesh())
	return out


func _draw_drive(acc: MapTileBuilder.Acc, ground: GroundDrape, l: Dictionary) -> void:
	var dw: Dictionary = l.road.dw
	var pts := GroundDrape.simplify(l.line, 0.06)
	var fr := MapTileBuilder._frame(pts)
	var sides: PackedVector2Array = fr[0]
	var along: PackedFloat32Array = fr[1]
	var total := along[-1]
	if total < 1.0:
		return
	var half: float = dw.half
	var kind: int = dw.kind
	var lift := 0.012
	# It begins behind the sidewalk or at the edge of the street.
	var from := 0.0
	var to := total
	var skew := 0.0
	var high := lift
	var fall := false
	var level := 0.0                 # so far it is as high as the sidewalk
	for c: Dictionary in dw.cuts:
		var at := _nearest(pts, along, c.p)
		var way: Vector2 = at[1]
		var into := way.dot(c.n)
		if absf(into) < 0.25:
			continue
		# (A sidewalk of the map lies on top of it.)
		var s: float = at[0] + (float(c.to) if c.walk == 2 and not c.hard else float(c.deep)) / into
		if into > 0.0 and s > from:
			from = s
			level = maxf((float(c.deep) - float(c.to)) / into, 0.0) if c.walk == 2 and not c.hard else 0.0
			var curb := (c.n as Vector2).orthogonal()
			skew = curb.dot(way) / curb.dot(Vector2(-way.y, way.x))
			fall = c.walk > 0 and not c.hard
			high = float(c.lift) + (StreetEdges.HIGH if fall else 0.0) + 0.002
		elif into < 0.0:
			to = minf(to, s)
	var flare := false
	if dw.cuts.is_empty():
		while from < minf(total, 20.0) and cars._on_road(_along(pts, from)[0], -0.2, 1):
			from += 0.2
		flare = from > 0.0
	if to - from < 0.8:
		return
	var tex := _surface(dw, half, 4.0)
	var secs := []
	var stops := PackedFloat32Array([from, to])
	if fall:
		stops.append(from + level)
		stops.append(from + level + StreetEdges.BACK)
	if flare:
		stops.append(from + 1.6)
	for s in along:
		if s > from and s < to:
			stops.append(s)
	stops.sort()
	var last := -1.0
	for s in stops:
		if s - last < 0.03 or s > to:
			continue
		last = s
		var at := _along(pts, s)
		var q := clampi(along.bsearch(s), 0, along.size() - 1)
		var side: Vector2 = sides[q] if absf(along[q] - s) < 0.01 else Vector2(-at[1].y, at[1].x)
		var near := clampf(1.0 - (s - from - level) / StreetEdges.BACK, 0.0, 1.0)
		var wide := half + (0.85 * clampf(1.0 - (s - from) / 1.6, 0.0, 1.0) if flare else 0.0)
		secs.append([at[0], side, s, wide, wide, skew if s < from + level + StreetEdges.BACK + 0.01 and not dw.cuts.is_empty() else 0.0, lerpf(lift, high, near) if not dw.cuts.is_empty() else lift])
	if flare and kind != STRIPS:
		# Wider at the street: a piece of its own, or the edges of its texture would be in the wrong place.
		var first := secs.filter(func(e): return e[2] < from + 1.61)
		_band(acc, ground, first, tex[0], tex[1] + Vector2(0, 0.85))
		secs = secs.filter(func(e): return e[2] > from + 1.55)
	elif flare:
		for e: Array in secs:
			e[3] = half
			e[4] = half
	_band(acc, ground, secs, tex[0], tex[1])
	for e: Array in _weeds(dw, pts, from + (level + StreetEdges.BACK if fall else 1.6 if flare else 0.3), to):
		if Rect2(0, 0, TILE, TILE).has_point(e[1]) and not InteriorBuilder._inside_other(occ, e[1], -1) and not _on_path(e[1], 0.0):
			parts.put(e[0], Vector3(e[1].x, MapTileBuilder.height_at(t, e[1].x, e[1].y) + 0.008, e[1].y), e[2], e[3], e[4])
	for pad: Array in l.get("pads", []):
		# [middle of its end, along the driveway, half its width, how long]
		var as_ := dw.duplicate()
		as_.kind = SLABS if kind == STRIPS else kind
		if kind == GRAVEL or kind == DIRT:
			as_.number = (int(dw.number) & ~3) | LOOSE       # (without tracks)
		var mine := _surface(as_, pad[2], 3.0)
		var x := Vector2(-pad[1].y, pad[1].x)
		_band(acc, ground, [[pad[0] - pad[1] * pad[3], x, 0.0, pad[2], pad[2], 0.0, 0.0105], [pad[0], x, pad[3], pad[2], pad[2], 0.0, 0.0105]], mine[0], mine[1])


## The same as roll() in yard_ground.gdshader: whole numbers of 32 bits.
static func _roll(a: int, b: int) -> float:
	var h := (a * 0x9e3779b1 + b * 0x85ebca77) & 0xffffffff
	h ^= h >> 15
	h = (h * 0x2c1b3c6d) & 0xffffffff
	h ^= h >> 12
	h = (h * 0x297a2d39) & 0xffffffff
	return ((h ^ (h >> 15)) & 0xffff) / 65536.0


static func _wander(along: float, piece: float, id: int) -> float:
	var k := floori(along / piece)
	return lerpf(_roll(k, id), _roll(k + 1, id), along / piece - k) - 0.5


## Places on the cracks that cracks() in yard_ground.gdshader draws between `from` and `to` meters: (to the left, along).
static func _cracks(half: float, id: int, many: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(floori(from / ACROSS), ceili(to / ACROSS)):
		if _roll(k, id) < many:
			for q in 4:
				var x := (hash(Vector3i(k, q, id)) % 1000 * 0.002 - 1.0) * (half - 0.05)
				out.append(Vector2(x, (k + 0.35 + 0.3 * _roll(k, id + 2)) * ACROSS + (_roll(k, id + 1) - 0.5) * 0.45 * x + _wander(x, 0.45, id + 16 + 8 * k) * 0.38))
	for part in range(floori(from / LENGTHWISE), ceili(to / LENGTHWISE)):
		for side in 2:
			if _roll(part, id + 3 + side) < many * 0.75:
				for q in 5:
					var y := (part + hash(Vector3i(part, q + 9, id + side)) % 1000 * 0.001) * LENGTHWISE
					out.append(Vector2((side * 2.0 - 1.0) * half * (0.12 + 0.55 * _roll(side, id + 7)) + _wander(y, 0.55, id + 5 + side) * 0.5, y))
	return out


## Weeds grow out of the cracks and joints of a driveway, along its edges and between its tracks: [[what of YardKit, where, turned
## how, tint, size], ...]
static func _weeds(dw: Dictionary, pts: PackedVector2Array, from: float, to: float) -> Array:
	var out := []
	if to - from < 1.0:
		return out
	var half: float = dw.half
	var id := int(dw.number) * 1024
	var style := int(dw.number) & 3
	var rnd: int = hash(Vector3i(dw.number, int(pts[0].x * 7.0), int(pts[0].y * 7.0)))
	var spots := PackedVector2Array()
	var odds := 0.0
	var edge := 0.0                  # weeds per meter of both edges
	var middle := 0.0                # and between the wheels
	match int(dw.kind):
		BLACKTOP:
			if style == WORN or style == BROKEN:
				spots = _cracks(half, id, 0.55 if style == WORN else 0.92, from, to)
				odds = 0.12 if style == WORN else 0.46
			edge = [0.0, 0.15, 0.3, 0.8][style]
		SLABS, STRIPS:
			var size := 1.8 + 0.6 * ((int(dw.number) >> 4) & 3)
			odds = [0.10, 0.0, 0.16, 0.42][style] * (0.5 + float(dw.age))
			for k in range(ceili(from / size), ceili(to / size)):
				for q in 3:
					var x := (hash(Vector3i(k, q, rnd)) % 1000 * 0.002 - 1.0) * half
					if dw.kind == SLABS or absf(x) > 0.5:
						spots.append(Vector2(x, k * size))
			if style == CRACKED:
				spots.append_array(_cracks(half, id, 0.75, from, to))
			edge = [0.10, 0.0, 0.2, 0.6][style]
			middle = 0.5 if dw.kind == STRIPS else 0.0
		GRAVEL, DIRT:
			edge = [0.05, 0.3, 0.6, 0.9][style]
			middle = [0.0, 0.25, 0.9, 0.7][style]
		BRICKS:
			edge = 0.15 * float(dw.age)
	for q in mini(int((to - from) * edge), 40):
		spots.append(Vector2((1.0 if hash(Vector2i(q, rnd)) & 1 else -1.0) * (half - 0.12 * _share(rnd, q + 50)), lerpf(from, to, _share(rnd, q + 100))))
	for q in mini(int((to - from) * middle), 40):
		spots.append(Vector2(0.45 * (_share(rnd, q + 150) - 0.5), lerpf(from, to, _share(rnd, q + 200))))
	var sure := spots.size() - mini(int((to - from) * edge), 40) - mini(int((to - from) * middle), 40)
	for q in spots.size():
		var p := spots[q]
		if p.y < from or p.y > to or (q < sure and _share(rnd, q + 300) > odds):
			continue
		var at := _along(pts, p.y)
		var way: Vector2 = at[1]
		var c: Vector2 = at[0] + Vector2(-way.y, way.x) * p.x
		var r := _share(rnd, q + 400)
		var size := 0.65 + 0.85 * fposmod(r * 7.0, 1.0)
		var turn := Vector2.from_angle(r * 100.0)
		var tint: Color = WEEDS[int(r * 97.0) % WEEDS.size()]
		out.append([YardKit.DANDELION if fposmod(r * 31.0, 1.0) < 0.3 else YardKit.WEED, c, turn, tint, size])
	return out


## The place on a line that is nearest to p: [meters along, direction there].
static func _nearest(pts: PackedVector2Array, along: PackedFloat32Array, p: Vector2) -> Array:
	var best := INF
	var out := [0.0, Vector2.RIGHT]
	for q in pts.size() - 1:
		var at := Geometry2D.get_closest_point_to_segment(p, pts[q], pts[q + 1])
		if at.distance_to(p) < best:
			best = at.distance_to(p)
			out = [along[q] + pts[q].distance_to(at), (pts[q + 1] - pts[q]).normalized()]
	return out


func _draw_walk(acc: MapTileBuilder.Acc, ground: GroundDrape, w: Dictionary) -> void:
	var pts: PackedVector2Array = w.pts
	var half: float = w.half
	var look: int = w.look
	var fr := MapTileBuilder._frame(pts)
	var sides: PackedVector2Array = fr[0]
	var along: PackedFloat32Array = fr[1]
	var total := along[-1]
	var h0: float = w.get("h0", 0.0)
	var h1: float = maxf(w.h1, 0.010)
	var level: float = w.level
	var up := func(s: float) -> float:
		if h0 > 0.0:
			return h0 + 0.003
		return 0.010 + clampf(1.0 - (total - 0.2 - level - s) / StreetEdges.BACK, 0.0, 1.0) * (h1 - 0.010)
	if w.kind == STONES_:
		var n := maxi(1, int((total - 0.1) / 0.66))
		for k in n:
			var s := 0.36 + k * (total - 0.4) / n
			var at := _along(pts, s)
			var rnd := look * 31 + k
			var ring := PackedVector2Array()
			var o: Vector2 = at[1].orthogonal()
			for e in 6:
				var a := TAU * (e + 0.35 * _share(rnd, e)) / 6.0
				ring.append(at[0] + at[1] * cos(a) * 0.27 * (0.85 + 0.25 * _share(rnd, e + 8)) + o * (sin(a) * half * (0.85 + 0.25 * _share(rnd, e + 16)) + 0.05 * (k % 2 * 2 - 1)))
			var tone: Color = STONES[look % STONES.size()].lightened(0.10 * _share(rnd, 30))
			ground.patch(acc, ring, up.call(s) + 0.012, Color(tone, 0.01), Vector2(3.0, MapTileBuilder.CONCRETE + 50.0))
		return
	var col: Color = Color(POURED[look % POURED.size()], 0.0)
	var tex := Vector2(3.0, MapTileBuilder.CONCRETE + half)
	if w.kind == BRICKS:
		col = Color(BRICK[look % BRICK.size()], 0.22)
		tex.y = MapTileBuilder.PAVERS + half
	elif w.kind == GRAVEL:
		col = Color(PEBBLES[look % PEBBLES.size()], 0.5 if look % 2 else 0.75)
		tex.y = MapTileBuilder.BED + half
	var stops := along.duplicate()
	if h1 > 0.02 and h0 == 0.0:
		stops.append(maxf(total - 0.2 - level - StreetEdges.BACK, 0.02))
		stops.append(maxf(total - 0.2 - level, 0.04))
	stops.sort()
	var secs := []
	var last := -1.0
	for s in stops:
		if s - last < 0.03:
			continue
		last = s
		var at := _along(pts, s)
		var q := clampi(along.bsearch(s), 0, along.size() - 1)
		secs.append([at[0], sides[q] if absf(along[q] - s) < 0.01 else Vector2(-at[1].y, at[1].x), s, half, half, 0.0, up.call(s)])
	_band(acc, ground, secs, col, tex)


## A band along cross sections: [[middle, unit vector to the left, meters along, how far to the left, to the right, how much farther
## along per meter to the left (it can be cut off at a slant), height over the ground], ...]
static func _band(acc: MapTileBuilder.Acc, ground: GroundDrape, secs: Array, col: Color, uv2: Vector2) -> void:
	for q in secs.size() - 1:
		var a: Array = secs[q]
		var b: Array = secs[q + 1]
		var p0: Vector2 = a[0]
		var long := p0.distance_to(b[0])
		if long < 0.01:
			continue
		var d := ((b[0] as Vector2) - p0) / long
		var o := Vector2(-d.y, d.x)
		var ka: float = a[5]
		var kb: float = b[5]
		var shape := PackedVector2Array([p0 + a[1] * a[3] + d * ka * a[3], p0 - a[1] * a[4] - d * ka * a[4], b[0] - b[1] * b[4] - d * kb * b[4], b[0] + b[1] * b[3] + d * kb * b[3]])
		for poly in ground._split(shape):
			if poly.size() < 3:
				continue
			var i0 := acc.v.size()
			for p in poly:
				var rel := p - p0
				var off := rel.dot(o)
				var x := rel.dot(d)
				var f := clampf((x - ka * off) / maxf(long + (kb - ka) * off, 0.01), 0.0, 1.0)
				ground._sample(p)
				acc.add(Vector3(p.x, ground._z + lerpf(a[6], b[6], f), p.y), ground._nrm, col, Vector2(off, float(a[2]) + x), uv2)
			for k in range(1, poly.size() - 1):
				MapTileBuilder._add_tri(acc.idx, acc.v, i0, i0 + k, i0 + k + 1, Vector3.UP)


## Adds all of it to the node of a tile.
static func show(node: Node3D, made: Dictionary, material: Material, plain: Material) -> void:
	if made.is_empty():
		return
	var paths: Array = made.get("paths", [])
	for m: ArrayMesh in [made.drives] + made.ways + paths:
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Yard_ways"
		mi.mesh = m
		mi.material_override = plain if m in paths else material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = VIEW if m != made.drives else 0.0
		node.add_child(mi)
	YardKit.show(node, made)
