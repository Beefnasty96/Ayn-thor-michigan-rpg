class_name McFatface
extends RefCounted
## The McFatface restaurants: one wherever Michigan has a McDonald's (data/mcfatface.json, written
## by tools/mcfatface.py). Clown Bitch, one for every Wendy's (data/clownbitch.json), and Taco Shell, one for
## every Taco Bell (data/tacoshell.json), are brands with the same plans, whose own things are in ClownExterior,
## ClownFurnish and ClownMaker, TacoExterior, TacoFurnish and TacoMaker. prepare() turns the building there
## into a restaurant before anything is built on the tile: which end is the dining room, which side the drive-through goes round, what
## style it is. rooms() lays out the inside. McFatExterior draws the outside, McFatFurnish
## arranges the furniture.
##
## A store's plan is kept on its building as "mcf":
##   "share"   true: only a part of a larger building (a gas station, a supermarket, an airport)
##   "to"      direction from the kitchen to the end with the dining room (in the tile: u east, v south)
##   "dining"  meters of the building's length that are the dining room
##   "glass"   per outside wall: is there a dining room behind it?
##   "doors"   per outside wall: may customers come in there?
##   "lane"    side of the drive-through, ZERO: none
##   "style", "seed"
##   "brand"   0: McFatface, CLOWN: Clown Bitch, TACO: Taco Shell, QUEEN: Burger Queen
## Safe on worker threads.

const CLOWN := 3             ## Clown Bitch's brand (1 and 2 are Weijer and Speedball, see WeijerMaker.brand)
const TACO := 4              ## Taco Shell's
const QUEEN := 5             ## Burger Queen's
const NAMES := {0: "McFatface", CLOWN: "Clown Bitch", TACO: "Taco Shell", QUEEN: "Burger Queen"}
const FILES := {0: "res://data/mcfatface.json", CLOWN: "res://data/clownbitch.json", TACO: "res://data/tacoshell.json", QUEEN: "res://data/burgerqueen.json"}
const TILE := 1000.0
## Looks of the outside. The inside follows.
enum { MANSARD, MODERN, RETRO, BRICK }
const HEIGHT := 4.7          ## floor to the edge of the roof
const CEILING := 3.4
const TALL := 8.5            ## buildings higher than this have offices above the restaurant
const LANE_W := 3.4
const LANE_OUT := 2.75       ## from the wall to the middle of the drive-through
const LANE_BACK := 5.2       ## the same behind the building, where the menu stands
const RESTAURANTS := ["restaurant", "cafe"]

static var _stores := {}     ## tile -> [[x, y, share, sign, build, brand], ...]
static var _read := false
static var _lock := Mutex.new()


## Stores whose point is on a tile or just outside it (its building may be stored on this one).
static func stores_near(k: Vector2i) -> Array:
	_lock.lock()
	if not _read:
		_read = true
		for brand: int in FILES:
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILES[brand]))
			if not data is Dictionary:
				continue
			for s: Array in data.stores:
				s.append(brand)
				var at := Vector2i(floori(float(s[0]) / TILE), floori(float(s[1]) / TILE))
				if not _stores.has(at):
					_stores[at] = []
				_stores[at].append(s)
	_lock.unlock()
	var out := []
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for s: Array in _stores.get(k + Vector2i(di, dj), []):
				var u: float = s[0] - k.x * TILE
				var v: float = (k.y + 1) * TILE - float(s[1])
				if Rect2(-80, -80, TILE + 160, TILE + 160).has_point(Vector2(u, v)):
					out.append(s)
	return out


static func is_store(b: Dictionary) -> bool:
	return b.has("mcf")


## The name of the shop of a plan, whichever chain it is.
static func title(mcf: Dictionary) -> String:
	match String(mcf.get("kind", "")):
		WeedShop.KIND: return WeedShop.NAMES[mcf.brand]
		GunPawn.KIND: return GunPawn.title(mcf)
		Dealer.KIND: return Dealer.title(mcf)
	return NAMES[mcf.get("brand", 0)]


static func _local(t: Dictionary, x: float, y: float) -> Vector2:
	return Vector2(x - t.i * TILE, (t.j + 1) * TILE - y)


# ------------------------------------------------------------------ the buildings

## Turn the buildings of this tile's stores into restaurants. Works on a decoded tile, once.
static func prepare(t: Dictionary) -> void:
	if t.has("mcf") or t.get("open_water", false):
		return
	t["mcf"] = []
	var stores := stores_near(Vector2i(t.i, t.j))
	if stores.is_empty():
		return
	var vec: Dictionary = t.vec
	if not vec.has("buildings"):
		vec["buildings"] = []
	var buildings: Array = vec.buildings
	for s: Array in stores:
		var p := _local(t, s[0], s[1])
		var bi := _building_at(buildings, p)
		if bi < 0 and s[4] is Array and Rect2(0, 0, TILE, TILE).has_point(p):
			bi = buildings.size()
			buildings.append(_new_building(t, s[4]))
		if bi < 0 or buildings[bi].has("mcf"):
			continue
		var sign := {}
		if s[3] is Array:
			# Map angles turn the other way: v runs south.
			sign = {"at": _local(t, s[3][0], s[3][1]), "dir": Vector2.from_angle(-deg_to_rad(float(s[3][2]))), "tall": int(s[3][3]) == 1}
		_make_store(t, buildings, bi, p, int(s[2]) == 1, sign, s[5])


## Some maps have a building twice, the second time in parts. The parts would stand in the restaurant: take
## them away. Before the buildings are given numbers.
static func clear(t: Dictionary) -> void:
	var buildings: Array = t.vec.get("buildings", [])
	for s: Array in stores_near(Vector2i(t.i, t.j)):
		var bi := _building_at(buildings, _local(t, s[0], s[1])) if int(s[2]) == 0 else -1
		if bi < 0:
			continue
		var store: Dictionary = buildings[bi]
		var ring := InteriorBuilder._ring(store)
		buildings = buildings.filter(func(b):
			if is_same(b, store) or absf(float(b.o[0]) - ring[0].x) > 100.0 or absf(float(b.o[1]) - ring[0].y) > 100.0:
				return true
			var other := InteriorBuilder._ring(b)
			if other.size() < 3:
				return true
			var both := 0.0
			for x in Geometry2D.intersect_polygons(ring, other):
				both += absf(InteriorBuilder._signed_area(x))
			return both < 0.8 * absf(InteriorBuilder._signed_area(other)))
	if t.vec.has("buildings"):
		t.vec.buildings = buildings


static func _building_at(buildings: Array, p: Vector2) -> int:
	var best := -1
	var best_d := 3.0
	for bi in buildings.size():
		var o: Array = buildings[bi].o
		if o.size() < 6 or absf(float(o[0]) - p.x) > 400.0 or absf(float(o[1]) - p.y) > 400.0:
			continue
		var ring := InteriorBuilder._ring(buildings[bi])
		if ring.size() < 3:
			continue
		if Geometry2D.is_point_in_polygon(p, ring):
			return bi
		for q in ring.size():
			var d := Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()]).distance_to(p)
			if d < best_d:
				best_d = d
				best = bi
	return best


static func _new_building(t: Dictionary, corners: Array) -> Dictionary:
	var o := []
	for q in corners.size() / 2:
		var p := _local(t, corners[q * 2], corners[q * 2 + 1])
		o.append_array([p.x, p.y])
	var ring := InteriorBuilder._ring({"o": o})
	var low := INF
	for p in ring:
		low = minf(low, MapTileBuilder.height_at(t, p.x, p.y))
	return {"o": o, "i": [], "c": "fast_food", "b": low - 0.4, "t": InteriorBuilder.floor_level(ring, t) + HEIGHT, "r": _flat_roof(ring)}


static func _flat_roof(ring: PackedVector2Array) -> Array:
	var out := []
	for k in Geometry2D.triangulate_polygon(ring):
		out.append_array([ring[k].x, ring[k].y])
	return out


static func _make_store(t: Dictionary, buildings: Array, bi: int, p: Vector2, share: bool, sign: Dictionary, brand := 0) -> void:
	var b: Dictionary = buildings[bi]
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3:
		return
	var seed_ := absi(hash([t.i, t.j, roundi(p.x), roundi(p.y)]))
	var mcf := {"share": share, "to": Vector2.ZERO, "dining": 0.0, "glass": [], "doors": [], "lane": Vector2.ZERO, "style": seed_ % 4, "seed": seed_,
		"at": p, "sign": sign, "bi": bi, "brand": brand}
	b["mcf"] = mcf
	t.mcf.append(mcf)
	if String(b.c) in InteriorBuilder.NO_DOOR:
		b.c = "retail"
	if share:
		return
	_flatten(b, ring, t)
	_orient(t, buildings, bi, ring, sign)
	_split(b, ring)
	if mcf.lane != Vector2.ZERO:
		_plan_lane(t, buildings, bi)
	_clear_plants(t, b, sign)


## One storey under a flat roof, whatever was there. Downtown it's the street level of a taller building.
static func _flatten(b: Dictionary, ring: PackedVector2Array, t: Dictionary) -> void:
	var fl := InteriorBuilder.floor_level(ring, t)
	var top: float = b.e if b.has("g") else b.t
	if b.has("g") or not (b.i as Array).is_empty():
		b.erase("g")
		b.erase("e")
		b.i = []
		b.r = _flat_roof(ring)
		b.t = top
	b.mcf["tall"] = float(b.t) - fl > TALL
	if not b.mcf.tall:
		b.t = fl + HEIGHT


## The building's extent along `to` and across it: [[from, to], [from, to]].
static func extent(ring: PackedVector2Array, to: Vector2) -> Array:
	var side := right_of(to)
	var a := [INF, -INF]
	var c := [INF, -INF]
	for p in ring:
		a = [minf(a[0], p.dot(to)), maxf(a[1], p.dot(to))]
		c = [minf(c[0], p.dot(side)), maxf(c[1], p.dot(side))]
	return [a, c]


## To the right of a direction, seen from above (v runs south).
static func right_of(d: Vector2) -> Vector2:
	return Vector2(-d.y, d.x)


## Which end gets the dining room, and is there room for a drive-through? Cars go round with the
## building on the driver's side, so the lane is always on the right of the way to the dining room.
static func _orient(t: Dictionary, buildings: Array, bi: int, ring: PackedVector2Array, sign: Dictionary) -> void:
	var mcf: Dictionary = buildings[bi].mcf
	var fr := InteriorBuilder.Frame.new(ring)
	var c := Vector2.ZERO
	for p in ring:
		c += p / ring.size()
	var road: Vector2 = sign.at if not sign.is_empty() else c + fr.ex * 30.0
	var ways := []
	for d: Vector2 in [fr.ex, -fr.ex, fr.ey, -fr.ey]:
		var ext := extent(ring, d)
		var length: float = ext[0][1] - ext[0][0]
		var width: float = ext[1][1] - ext[1][0]
		var score := (road - c).normalized().dot(d) + 1.6 * minf(length / width, 1.5)
		var lane := right_of(d)
		# The street should see the other long side, with its windows and doors.
		score -= 0.35 * (road - c).normalized().dot(lane)
		var free := 0
		for k in 8:
			var q := d * lerpf(ext[0][0], ext[0][1], (k + 0.5) / 8.0) + lane * (float(ext[1][1]) + LANE_OUT + 1.4)
			free += int(_building_at_point(buildings, q, bi) < 0)
		if free < 8:
			lane = Vector2.ZERO
			score -= 0.8
		ways.append([score, d, lane, length])
	ways.sort_custom(func(x, y): return x[0] > y[0])
	mcf.to = ways[0][1]
	mcf.lane = ways[0][2] if not mcf.tall else Vector2.ZERO
	var length: float = ways[0][3]
	var kitchen := clampf(length * 0.48, minf(5.0, length * 0.5), 15.0)
	mcf.dining = minf(length - kitchen, 26.0)


static func _building_at_point(buildings: Array, p: Vector2, but := -1) -> int:
	for bi in buildings.size():
		if bi == but:
			continue
		var o: Array = buildings[bi].o
		if o.size() < 6 or absf(float(o[0]) - p.x) > 150.0 or absf(float(o[1]) - p.y) > 150.0:
			continue
		if Geometry2D.is_point_in_polygon(p, InteriorBuilder._ring(buildings[bi])):
			return bi
	return -1


## Put a corner into the long walls where the dining room ends, so each part has its own windows.
static func _split(b: Dictionary, ring: PackedVector2Array) -> void:
	var mcf: Dictionary = b.mcf
	var to: Vector2 = mcf.to
	var ext := extent(ring, to)
	var cut: float = ext[0][1] - float(mcf.dining)
	var area := InteriorBuilder._signed_area(ring)
	var o := []
	var glass := []
	var doors := []
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var parts := [[p0, p1]]
		var a := p0.dot(to) - cut
		var c := p1.dot(to) - cut
		if a * c < 0.0 and minf(absf(a), absf(c)) > 0.9:
			var m := p0.lerp(p1, a / (a - c))
			parts = [[p0, m], [m, p1]]
		var e := (p1 - p0).normalized()
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		for part: Array in parts:
			var mid: Vector2 = (part[0] + part[1]) * 0.5
			var dining := mid.dot(to) > cut + 0.2
			o.append_array([part[0].x, part[0].y])
			glass.append(dining)
			doors.append(dining and (mcf.lane == Vector2.ZERO or out.dot(mcf.lane) < 0.7))
	b.o = o
	mcf.glass = glass
	mcf.doors = doors


## No trees or bushes against the restaurant, on its drive-through or before its sign.
static func _clear_plants(t: Dictionary, b: Dictionary, sign: Dictionary) -> void:
	var ring := InteriorBuilder._ring(b)
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	var areas := [box.grow(9.0)]
	if not sign.is_empty():
		areas.append(Rect2(sign.at, Vector2.ZERO).grow(7.0))
	var n: int = t.m
	var lc: PackedByteArray = t.lc
	for r: Rect2 in areas:
		var x0 := clampi(int(r.position.x / TILE * n), 0, n - 1)
		var x1 := clampi(int(r.end.x / TILE * n), 0, n - 1)
		for y in range(clampi(int(r.position.y / TILE * n), 0, n - 1), clampi(int(r.end.y / TILE * n), 0, n - 1) + 1):
			for x in range(x0, x1 + 1):
				lc[y * n + x] |= MapTileBuilder.NO_VEG
	t.lc = lc


# ------------------------------------------------------------------ the drive-through

## The lane goes round the kitchen end, past the windows and out at the front: a service road of its
## own, unless the map has one there already.
static func _plan_lane(t: Dictionary, buildings: Array, bi: int) -> void:
	var b: Dictionary = buildings[bi]
	var mcf: Dictionary = b.mcf
	var to: Vector2 = mcf.to
	var lane: Vector2 = mcf.lane
	var ext := extent(InteriorBuilder._ring(b), to)
	var back: float = ext[0][0] - LANE_BACK
	var front: float = ext[0][1] + 7.0
	var near: float = ext[1][1] + LANE_OUT
	var far: float = ext[1][0] + 1.0
	var pts := [Vector2(back, far - 3.0), Vector2(back, near - 4.0)]
	for k in range(1, 6):
		var a := PI * 0.5 * k / 6.0
		pts.append(Vector2(back + 4.0 - cos(a) * 4.0, near - 4.0 + sin(a) * 4.0))
	pts.append_array([Vector2(back + 4.0, near), Vector2(front, near)])
	var line := PackedVector2Array()
	for p: Vector2 in pts:
		line.append(to * p.x + lane * p.y)
	mcf["way"] = line
	var hits := 0
	var tries := 0
	var roads: Array = t.vec.get("roads", [])
	var close := roads.filter(func(r): return not String(r.c).begins_with("water_") and not r.c in ["rail", "footway", "sidewalk", "path", "steps", "cycleway", "crosswalk"] \
		and _near_line(r.p, line[4], 60.0))
	for q in line.size() - 1:
		var n := maxi(1, int(line[q].distance_to(line[q + 1]) / 1.5))
		for k in n:
			var p := line[q].lerp(line[q + 1], float(k) / n)
			if not Rect2(1, 1, TILE - 2, TILE - 2).has_point(p):
				mcf["way"] = PackedVector2Array()
				return
			var d := (line[q + 1] - line[q]).normalized()
			for s: float in [-1.5, 1.5]:
				if _building_at_point(buildings, p + right_of(d) * s, bi) >= 0:
					mcf["way"] = PackedVector2Array()        # no room behind the building
					return
			tries += 1
			hits += int(close.any(func(r): return _near_line(r.p, p, 2.8)))
	if hits > tries * 0.4:
		mcf["mapped"] = true
		return
	var road := []
	for p in line:
		road.append_array([p.x, p.y, MapTileBuilder.height_at(t, p.x, p.y)])
	if not t.vec.has("roads"):
		t.vec["roads"] = []
	t.vec.roads.append({"c": "service", "w": LANE_W, "p": road, "mcf": true})


static func _near_line(p: Array, at: Vector2, within: float) -> bool:
	for q in range(0, p.size() - 3, 3):
		var a := Vector2(p[q], p[q + 1])
		var b := Vector2(p[q + 3], p[q + 4])
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < within:
			return true
	return false


# ------------------------------------------------------------------ names

## Whoever is listed in these buildings: McFatface, Clown Bitch, Taco Shell or Burger Queen, and no restaurant is called McDonald's, Wendy's, Taco Bell or Burger King any more.
static func rename(buildings: Array, listings: Dictionary) -> void:
	var old := RegEx.create_from_string("(?i)\\bmc\\s?donald\\W?s?\\b|\\bmc\\s?caf[eé]\\b|^\\W*wendy\\W?s\\b|\\btaco\\s?bell\\b|\\bburger\\s?king\\b")
	var just := RegEx.create_from_string("(?i)^\\W*mc\\s?donald\\W?s\\W*$")
	for bi: int in listings:
		listings[bi] = (listings[bi] as Array).filter(func(p):
			if just.search(String(p.n)) != null:
				return false
			return old.search(String(p.n)) == null or not BuildingKinds.of_category(String(p.k)) in RESTAURANTS)
	for bi in buildings.size():
		if buildings[bi].has("mcf") and not buildings[bi].mcf.share:
			listings[bi] = []


# ------------------------------------------------------------------ the inside

## Rooms of a restaurant that fills `part` (in the building's frame): the dining room, the kitchen
## behind the counter, restrooms beside it, and at the back the cooler, the stock room, the crew room
## and the office. dining: length of the dining room (0: about half). clowns: rather a room to dress in than an office.
static func rooms(part: Rect2, to: Vector2, lane: Vector2, dining: float, unit := 0, clowns := false) -> Array:
	var a := 0 if absf(to.x) > 0.7 else 1
	var c := 1 - a
	var front := (1 if to.x > 0.0 else 3) if a == 0 else (2 if to.y > 0.0 else 0)
	var length := part.size[a]
	var width := part.size[c]
	var from_high := to[a] > 0.0
	var lane_high := lane[c] > 0.0
	if dining <= 0.0:
		dining = clampf(length * 0.52, 5.0, 14.0)
	# p: meters from the dining end, q: meters from the drive-through's side.
	var rect := func(p0: float, p1: float, q0: float, q1: float) -> Rect2:
		var r := Rect2()
		r.position[a] = part.end[a] - p1 if from_high else part.position[a] + p0
		r.size[a] = p1 - p0
		r.position[c] = part.end[c] - q1 if lane_high else part.position[c] + q0
		r.size[c] = q1 - q0
		return r
	var out := [FloorPlanner.cell(rect.call(0.0, dining, 0.0, width), "mf_dining", front, {"unit": unit, "hub": true})]
	var kitchen := length - dining
	if kitchen < 3.0:
		return out
	out.append(FloorPlanner.cell(rect.call(dining, length, 0.0, width), "mf_kitchen", front, {"unit": unit}))
	if kitchen >= 7.6 and width >= 5.0:
		var deep := clampf(kitchen * 0.36, 2.7, 3.8)
		var back: Array = [["mf_stock"], ["mf_cooler", "mf_stock"], ["mf_cooler", "mf_stock", "mf_office"],
			["mf_cooler", "mf_stock", "mf_crew", "mf_office"]][clampi(int(width / 3.0), 1, 4) - 1]
		if clowns and back.size() == 3:
			back[2] = "mf_crew"
		for n in back.size():
			out.append(FloorPlanner.cell(rect.call(length - deep, length, width * n / back.size(), width * (n + 1) / back.size()), back[n], front, {"unit": unit}))
	var many := 2 if width >= 10.0 else (1 if width >= 6.4 else 0)
	for n in many:
		out.append(FloorPlanner.cell(rect.call(dining, dining + minf(3.0, kitchen - 1.6), width - 2.15 * (n + 1), width - 2.15 * n), "mf_restroom", front, {"unit": unit}))
	return out


## The door of the stock room at the back of the building: [wall, meters along it], or [].
static func back_door(b: Dictionary, ring: PackedVector2Array, area: float) -> Array:
	var mcf: Dictionary = b.mcf
	var to: Vector2 = mcf.to
	var ext := extent(ring, to)
	var side := right_of(to)
	var width: float = ext[1][1] - ext[1][0]
	var kitchen: float = ext[0][1] - ext[0][0] - float(mcf.dining)
	var n := clampi(int(width / 3.0), 1, 4) if kitchen >= 7.6 else 1
	# q runs from the drive-through's side.
	var q0: float = ext[1][1] - width * ((1.5 if n > 1 else 0.5) / n)
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < 2.2:
			continue
		var e := (p1 - p0) / seg
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if out.dot(to) > -0.95 or p0.dot(to) > float(ext[0][0]) + 1.5:
			continue
		var s := (q0 - p0.dot(side)) * signf(e.dot(side)) - InteriorBuilder.DOOR_W * 0.5
		if s > 0.4 and s < seg - 0.4 - InteriorBuilder.DOOR_W:
			return [q, s]
	return []
