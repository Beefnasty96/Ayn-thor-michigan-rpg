class_name Speedball
extends RefCounted
## The Speedball gas stations, one wherever Michigan has a Speedway (data/speedball.json, written by
## tools/speedball.py). Most of what makes a building a store is AllMart's: a station is a store of its
## third brand, with the same plan ("amt") on its building and the same kind "allmart". Here is what is
## different about a small shop with a canopy over its pumps: make_store() plans the glass front and the
## doors, cells() the rooms, canopies_on() says where the canopies stand. SpeedballFloor fills the shop,
## SpeedballExterior draws the outside, the pumps and the price sign. Safe on worker threads.

const BRAND := 2
const TILE := McFatface.TILE
const HEIGHT := 4.5              ## floor to the roof
const CEILING := 3.2
const SHALLOW := 8.8             ## a shop less deep has its small rooms at the end
const BAY := 3.0                 ## of the glass in the front


## The canopies whose middle is on a tile, whichever tile their station is on.
static func canopies_on(k: Vector2i) -> Array:
	var out := []
	for s: Array in AllMart.stores_near(k):
		if s[5] != BRAND:
			continue
		for n in (s[4].canopies as Array).size():
			var c: Array = s[4].canopies[n]
			var at := Vector2(c[0] - k.x * TILE, (k.y + 1) * TILE - float(c[1]))
			if Rect2(0, 0, TILE, TILE).has_point(at):
				var store := Vector2(s[0] - k.x * TILE, (k.y + 1) * TILE - float(s[1]))
				out.append({"at": at, "along": Vector2.from_angle(-deg_to_rad(float(c[2]))), "long": float(c[3]), "wide": float(c[4]), "store": store,
					"seed": hash([roundi(s[0]), roundi(s[1]), n])})
	return out


## Take away the canopies that the map has as buildings, and add the buildings it doesn't have. Before
## the buildings are given numbers.
static func clear(t: Dictionary) -> void:
	var k := Vector2i(t.i, t.j)
	var stores := AllMart.stores_near(k).filter(func(s): return s[5] == BRAND)
	if stores.is_empty():
		return
	if not t.vec.has("buildings"):
		t.vec["buildings"] = []
	var buildings: Array = t.vec.buildings
	for s: Array in stores:
		var p := McFatface._local(t, s[0], s[1])
		var bi := McFatface._building_at(buildings, p)
		var store: Dictionary = buildings[bi] if bi >= 0 else {}
		for c: Array in s[4].canopies:
			var mid := McFatface._local(t, c[0], c[1])
			buildings = buildings.filter(func(b):
				if is_same(b, store):
					return true
				var ring := InteriorBuilder._ring(b)
				if ring.size() < 3 or absf(ring[0].x - mid.x) > 80.0 or absf(ring[0].y - mid.y) > 80.0:
					return true
				if String(b.c) in ["roof", "canopy", "carport"]:
					return not Geometry2D.is_point_in_polygon(mid, Geometry2D.convex_hull(ring))
				# (one that looks like a building from the air)
				return absf(InteriorBuilder._signed_area(ring)) > float(c[3]) * float(c[4]) * 1.3 or not Geometry2D.is_point_in_polygon(mid, ring))
		if bi < 0 and s[4].has("build") and Rect2(0, 0, TILE, TILE).has_point(p):
			buildings.append(McFatface._new_building(t, s[4].build))
	t.vec.buildings = buildings


## Asphalt under the canopies and round the shop.
static func strips(t: Dictionary, s: Array) -> Array:
	var out := []
	var store := McFatface._local(t, s[0], s[1])
	for c: Array in s[4].canopies:
		var at := McFatface._local(t, c[0], c[1])
		var half := Vector2.from_angle(-deg_to_rad(float(c[2]))) * float(c[3]) * 0.5
		out.append([at - half, at + half, float(c[4]) * 0.5 + 6.5])
		out.append([at, store, 9.0])
	return out


static func make_store(t: Dictionary, buildings: Array, bi: int, p: Vector2, front: Vector2, sign: Dictionary) -> void:
	var b: Dictionary = buildings[bi]
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3 or absf(InteriorBuilder._signed_area(ring)) < 60.0:
		return
	var seed_ := AllMart._seed(Vector2i(t.i, t.j), p)
	b.c = "retail"
	b.erase("g")
	b.erase("e")
	b.i = []
	b.r = McFatface._flat_roof(ring)
	b.t = InteriorBuilder.floor_level(ring, t) + HEIGHT
	var amt := {"sign": sign, "seed": seed_, "brand": BRAND, "style": seed_ % 3 + BRAND * 3, "bi": bi, "at": p, "flip": seed_ / 3 % 2 == 1, "glass": [], "doors": []}
	# Of the walls square with the building, the one that looks at the pumps and is long enough.
	var fr := InteriorBuilder.Frame.new(ring)
	var ways := []
	for d: Vector2 in [fr.ex, -fr.ex, fr.ey, -fr.ey]:
		var ext := McFatface.extent(ring, d)
		ways.append([d.dot(front) + 0.35 * minf(float(ext[1][1] - ext[1][0]) / maxf(float(ext[0][1] - ext[0][0]), 1.0), 2.0), d])
	ways.sort_custom(func(x, y): return x[0] > y[0])
	var wall := -1
	for way: Array in ways + [ways[0]]:
		amt["to"] = way[1]
		AllMart._measure(amt, ring)
		wall = _front_wall(amt, ring, buildings)
		if wall >= 0:
			break
	b["amt"] = amt
	t.amt.append(amt)
	_behind(amt, ring)
	_split(b, ring, wall)
	McFatface._clear_plants(t, b, sign)


## The wall for the glass front: long, far forward, nothing built before it. -1: none.
static func _front_wall(amt: Dictionary, ring: PackedVector2Array, buildings: Array) -> int:
	var to: Vector2 = amt.to
	var area := InteriorBuilder._signed_area(ring)
	var best := -1
	var most := 0.0
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var e := (p1 - p0).normalized()
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		var long := p0.distance_to(p1)
		var worth := long - (float(amt.top) - maxf(p0.dot(to), p1.dot(to))) * 0.8
		if out.dot(to) < 0.9 or long < 3.2 or worth < most:
			continue
		var mid := (p0 + p1) * 0.5
		var free := true
		for d: float in [0.8, 2.0]:
			for s: float in [-2.0, 0.0, 2.0]:
				var hit := McFatface._building_at(buildings, mid + out * d + e * s * minf(1.0, long / 6.0))
				free = free and (hit < 0 or hit == int(amt.bi))
		if free:
			most = worth
			best = q
	return best


## Where the building reaches along its back ("lo" and "hi", in meters from the counter's end): it may be
## narrower there than in front.
static func _behind(amt: Dictionary, ring: PackedVector2Array) -> void:
	var side := McFatface.right_of(amt.to)
	var from := -1.0
	amt["lo"] = 0.0
	amt["hi"] = 0.0
	for k in int(float(amt.wide) / 0.2) + 1:
		var q := (k + 0.5) * 0.2
		var s: float = float(amt.left) + q if amt.flip else float(amt.left) + float(amt.wide) - q
		var in_ := q < float(amt.wide)
		for back: float in [0.5, 2.4]:
			in_ = in_ and Geometry2D.is_point_in_polygon(amt.to * (float(amt.top) - float(amt.back) + back) + side * s, ring)
		if in_ and from < 0.0:
			from = q - 0.1
		elif not in_ and from >= 0.0:
			if q - 0.1 - from > float(amt.hi) - float(amt.lo):
				amt["lo"] = from
				amt["hi"] = q - 0.1
			from = -1.0


## The glass front with the door in its middle, and a door for the crew into the stock room.
static func _split(b: Dictionary, ring: PackedVector2Array, best: int) -> void:
	var amt: Dictionary = b.amt
	var to: Vector2 = amt.to
	var side := McFatface.right_of(to)
	var area := InteriorBuilder._signed_area(ring)
	var o := []
	var glass := []
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		o.append_array([p0.x, p0.y])
		glass.append(false)
		if q != best:
			continue
		var seg := p0.distance_to(p1)
		var e := (p1 - p0) / seg
		var n := clampi(int((seg - 1.0 - Facade.MARGIN * 2.0) / BAY), 1, 7)
		var wide := minf(n * BAY + Facade.MARGIN * 2.0, seg)
		if seg - wide > 0.4:
			var g0 := p0 + e * (seg - wide) * 0.5
			var g1 := p1 - e * (seg - wide) * 0.5
			o.append_array([g0.x, g0.y, g1.x, g1.y])
			glass.append_array([true, false])
			amt.doors.append([glass.size() - 2, Facade.MARGIN + BAY * (n / 2 + 0.5) - InteriorBuilder.DOOR_W * 0.5, "in"])
		else:
			glass[-1] = true
			amt.doors.append([glass.size() - 1, seg * 0.5 - InteriorBuilder.DOOR_W * 0.5, "in"])
	b.o = o
	amt.glass = glass
	# The crew's door is where the stock room is.
	var cut := InteriorBuilder._ring(b)
	var plan := layout(amt)
	var way := -to if not plan.beside else (side if amt.flip else -side)
	var goal: Array = plan.rooms[0].duplicate()
	if not plan.beside:
		goal[1] = maxf(goal[1], amt.lo)
	var backs := []
	for q in cut.size():
		var p0 := cut[q]
		var p1 := cut[(q + 1) % cut.size()]
		var seg := p0.distance_to(p1)
		if seg < 2.0:
			continue
		var e := (p1 - p0) / seg
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if out.dot(way) < 0.95:
			continue
		for f: float in [0.5, 0.3, 0.7]:
			var want := lerpf(goal[1], goal[2], f)
			# Its place along the wall.
			var s := 0.0
			if plan.beside:
				s = (float(amt.top) - want - p0.dot(to)) * signf(e.dot(to))
			else:
				var end: float = float(amt.left) + float(amt.wide) - want if not amt.flip else float(amt.left) + want
				s = (end - p0.dot(side)) * signf(e.dot(side))
			s -= InteriorBuilder.DOOR_W * 0.5
			if s > 0.4 and s < seg - 0.4 - InteriorBuilder.DOOR_W:
				backs.append([p0.dot(way) - absf(f - 0.5), q, s])
	backs.sort_custom(func(x, y): return x[0] > y[0])
	for e: Array in backs:
		amt.doors.append([e[1], e[2], "back"])


## The small rooms: {"deep": of the strip they are in, "beside": is it at the end instead of the back?,
## "rooms": [[role, from, to], ...] along the strip}. The stock room comes first.
static func layout(amt: Dictionary) -> Dictionary:
	var deep: float = amt.deep
	var wide: float = amt.wide
	if deep < SHALLOW:
		var toilet := deep - 2.3
		return {"deep": 2.7, "beside": true, "rooms": [["am_back", 0.0, toilet], ["am_restroom", toilet, deep]]}
	var out := []
	var lo: float = amt.lo
	var end: float = amt.hi if amt.hi > lo + 3.0 else wide
	var long := end - lo
	var to := wide                 # (what is beyond the building is cut off)
	for e: Array in [["am_restroom", 2.6, 0.0], ["am_office", 3.0, 13.0], ["am_cooler", 3.8, 19.0], ["am_crew", 4.4, 27.0]]:
		if long >= float(e[2]):
			end -= minf(e[1], long * 0.5)
			out.append([e[0], end, to])
			to = end
	return {"deep": clampf(float(amt.back) * 0.26, 2.6, 4.6) + deep - float(amt.back), "beside": false, "rooms": [["am_back", 0.0, end]] + out}


static func cells(b: Dictionary, fr: InteriorBuilder.Frame, region: Rect2, unit := 0) -> Array:
	var m := AllMart.Map.new(b, fr, region)
	var front := m.facing(Vector2(1, 0))
	var plan := layout(b.amt)
	var d: float = plan.deep
	var out := [FloorPlanner.cell(m.rect(0.0, m.deep, 0.0, m.wide - d) if plan.beside else m.rect(0.0, m.deep - d, 0.0, m.wide), "am_sales", front, {"unit": unit, "hub": true})]
	for e: Array in plan.rooms:
		out.append(FloorPlanner.cell(m.rect(e[1], e[2], m.wide - d, m.wide) if plan.beside else m.rect(m.deep - d, m.deep, e[1], e[2]), e[0], front, {"unit": unit}))
	return out


## Nobody is called Speedway any more, but for the racetracks.
static func rename(listings: Dictionary) -> void:
	var old := RegEx.create_from_string("(?i)^(7-eleven ?/ ?)?(atm )?speedway( gas( station)?| super ?america| fuel)?( ?#? ?\\d+)?$")
	for bi: int in listings:
		listings[bi] = (listings[bi] as Array).map(func(p):
			if old.search(String(p.n)) == null:
				return p
			var o: Dictionary = p.duplicate()
			o.n = "Speedball"
			return o)
