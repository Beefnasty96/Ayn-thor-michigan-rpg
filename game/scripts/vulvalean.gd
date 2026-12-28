class_name Vulvalean
extends RefCounted
## The mechanics and body shops: half of Michigan's are Vulvaleans, the other half The Family Steal
## Mechanic (data/vulvalean.json, written by tools/vulvalean.py). open_shops() turns the buildings there into
## shops before anything is built on the tile: which wall is the front, how many bays with doors for cars,
## where the lobby is. cells() lays out the rooms, VulvaleanFurnish fills them, VulvaleanExterior draws the
## signs and what stands outside. In the rest of the code both chains are of the kind "mechanic".
##
## A shop's plan is kept on its building as "vv":
##   "share"  true: one of several businesses in the building, which has a wall of its own in the front
##   "brand", "type", "seed", "bi", "at" (where the list has it)
##   "lay"    see _lay(), {} if the building is shared (its unit has it, see unit_doors())
##   "glass"  per outside wall: style of its windows at street level (Facade)
##   "doors"  [[wall, meters along it, width, height, "main" / "bay" / "back"], ...]
## Safe on worker threads.

const NAMES := ["Vulvalean", "The Family Steal Mechanic"]
const CATEGORY := "vulvalean"               ## of the listing they get in a shared building
const TILE := McFatface.TILE
enum { REPAIR, BODY, LUBE, TIRES }
const CEILING := 4.6
const TALL := 8.5                           ## higher buildings have offices above the shop
const DOOR_WIDE := 3.3                      ## doors for cars
const DOOR_HIGH := 3.1
const PITCH := 4.2                          ## narrowest bay
const MOST_BAYS := 8
const STEEP := 1.5                          ## no door for cars this high above the ground

static var _shops := {}                     ## tile -> [[x, y, type, brand], ...]
static var _read := false
static var _lock := Mutex.new()


static func data() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/vulvalean.json")).shops


## Shops whose point is on a tile or just outside it (its building may be stored on this one).
static func shops_near(k: Vector2i) -> Array:
	_lock.lock()
	if not _read:
		_read = true
		for s: Array in data():
			var at := Vector2i(floori(float(s[0]) / TILE), floori(float(s[1]) / TILE))
			if not _shops.has(at):
				_shops[at] = []
			_shops[at].append(s)
	_lock.unlock()
	var out := []
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for s: Array in _shops.get(k + Vector2i(di, dj), []):
				var u: float = s[0] - k.x * TILE
				var v: float = (k.y + 1) * TILE - float(s[1])
				if Rect2(-60, -60, TILE + 120, TILE + 120).has_point(Vector2(u, v)):
					out.append(s)
	return out


# ------------------------------------------------------------------ the buildings

## Turn the buildings of this tile's shops into Vulvaleans and Family Steal Mechanics (once), and list the
## shops there instead of whoever was. After the restaurants and big stores have theirs.
static func open_shops(t: Dictionary, grid: Dictionary, listings: Dictionary) -> void:
	if t.get("open_water", false):
		return
	var buildings: Array = t.vec.get("buildings", [])
	if not t.has("vv"):
		t["vv"] = []
		for s: Array in shops_near(Vector2i(t.i, t.j)):
			var p := McFatface._local(t, s[0], s[1])
			var bi := McFatface._building_at(buildings, p)
			if bi >= 0 and not (buildings[bi].has("vv") or buildings[bi].has("mcf") or buildings[bi].has("amt") or buildings[bi].has("mall") or Hospital.is_wing(buildings[bi]) or buildings[bi].has("stadium")):
				_make_shop(t, buildings, bi, p, int(s[2]), int(s[3]), grid, listings.get(bi, []))
	var old := RegEx.create_from_string("(?i)valvoline( instant oil change| express care)?")
	for bi: int in listings:
		listings[bi] = (listings[bi] as Array).map(func(p):
			if old.search(String(p.n)) == null:
				return p
			var o: Dictionary = p.duplicate()
			o.n = old.sub(String(p.n), NAMES[0], true)
			return o)
	for vv: Dictionary in t.vv:
		if vv.share:
			listings[vv.bi] = _others(listings.get(vv.bi, []), true) + [{"n": NAMES[vv.brand], "k": CATEGORY, "u": vv.end}]
		else:
			listings[vv.bi] = []


## The other businesses at the shop's address. all: also those who would have to go if there was no room.
static func _others(list: Array, all: bool) -> Array:
	return list.filter(func(p):
		var c := String(p.k)
		var k := BuildingKinds.of_category(c)
		return String(p.n) != "" and k in BuildingKinds.STOREFRONT and k != "auto_service" and not c.contains("dealer") and not c.contains("auto") \
			and (all or not k in ["office", "commercial", "lobby"]))


static func _make_shop(t: Dictionary, buildings: Array, bi: int, p: Vector2, type: int, brand: int, grid: Dictionary, listed: Array) -> void:
	var b: Dictionary = buildings[bi]
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3:
		return
	var area := InteriorBuilder._signed_area(ring)
	var fl := InteriorBuilder.floor_level(ring, t)
	var top: float = b.e if b.has("g") else b.t
	var seed_ := absi(hash([t.i, t.j, roundi(p.x), roundi(p.y), "shop"]))
	var vv := {"share": false, "brand": brand, "type": type, "seed": seed_, "bi": bi, "at": p, "glass": [], "doors": [], "lay": {}, "tall": false}
	if String(b.c) in InteriorBuilder.NO_DOOR or String(b.c) in BuildingKinds.RESIDENTIAL:
		b.c = "retail"
	var others := _others(listed, absf(area) > 900.0)
	if not others.is_empty() and (b.i as Array).is_empty() and top - fl <= 9.0 and top - fl > 3.0:
		vv["end"] = _free_end(ring, others)
		if vv.end is Vector2:
			vv.share = true
			b["vv"] = vv
			t.vv.append(vv)
			return
	b["vv"] = vv
	t.vv.append(vv)
	_alone(t, buildings, bi, grid)


## There is no room for a shop beside the others in this building after all: it gets all of it.
static func take_over(t: Dictionary, bi: int, grid: Dictionary) -> void:
	var vv: Dictionary = t.vec.buildings[bi].vv
	vv.share = false
	vv.lay = {}
	_alone(t, t.vec.buildings, bi, grid)


static func _alone(t: Dictionary, buildings: Array, bi: int, grid: Dictionary) -> void:
	var b: Dictionary = buildings[bi]
	var vv: Dictionary = b.vv
	var ring := InteriorBuilder._ring(b)
	var area := InteriorBuilder._signed_area(ring)
	var fl := InteriorBuilder.floor_level(ring, t)
	var top: float = b.e if b.has("g") else b.t
	# A flat roof, and one storey under it unless it is a high building.
	if b.has("g") or not (b.i as Array).is_empty():
		b.erase("g")
		b.erase("e")
		b.i = []
		b.r = McFatface._flat_roof(ring)
	vv.tall = top - fl > TALL
	b.t = top if vv.tall else fl + clampf(top - fl, 4.75, 5.5 if absf(area) < 900.0 else TALL)
	_find_front(t, buildings, bi, ring, area, fl, grid)


## The end of a shared building with most room beside the other businesses, or null if they fill it.
static func _free_end(ring: PackedVector2Array, others: Array) -> Variant:
	var fr := InteriorBuilder.Frame.new(ring)
	var box := Rect2(fr.to_f(ring[0]), Vector2.ZERO)
	for p in ring:
		box = box.expand(fr.to_f(p))
	if box.size.x < 16.0 or box.size.y < 6.5:
		return null
	var low := INF
	var high := INF
	var far_low := 0.0
	var far_high := 0.0
	for o: Dictionary in others:
		var x := clampf(fr.to_f(o.u).x, box.position.x, box.end.x)
		low = minf(low, x - box.position.x)
		high = minf(high, box.end.x - x)
		far_low = maxf(far_low, x - box.position.x)
		far_high = maxf(far_high, box.end.x - x)
	var at_low := low > high
	if (far_low if at_low else far_high) < 8.0:
		return null
	return fr.to_uv(Vector2(box.position.x + 1.0 if at_low else box.end.x - 1.0, box.get_center().y))


## Which wall gets the bay doors, and with it everything else.
static func _find_front(t: Dictionary, buildings: Array, bi: int, ring: PackedVector2Array, area: float, fl: float, grid: Dictionary) -> void:
	var fr := InteriorBuilder.Frame.new(ring)
	var best := -1
	var best_score := INF
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var seg := a.distance_to(c)
		if seg < 2.6:
			continue
		var e := (c - a) / seg
		var inward := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
		var mid := (a + c) * 0.5
		if McFatface._building_at_point(buildings, mid - inward * 0.8, bi) >= 0 or McFatface._building_at_point(buildings, mid - inward * 2.0, bi) >= 0:
			continue
		var g := MapTileBuilder.height_at(t, mid.x - inward.x * 1.5, mid.y - inward.y * 1.5)
		var score := InteriorBuilder._street_dist(grid, mid, inward) - minf(seg, 22.0) * 0.6 + maxf(fl - g - 0.4, 0.0) * 14.0
		if absf(e.dot(fr.ex)) < 0.97 and absf(e.dot(fr.ey)) < 0.97:
			score += 40.0
		if seg < 4.7:
			score += 30.0
		if _depth(ring, a, e, inward, seg) < 6.0:
			score += 25.0
		for far: float in [4.0, 7.0]:
			if McFatface._building_at_point(buildings, mid - inward * far, bi) >= 0:
				score += 10.0
		if score < best_score:
			best_score = score
			best = q
	if best < 0:
		return
	var vv: Dictionary = buildings[bi].vv
	var p0 := ring[best]
	var p1 := ring[(best + 1) % ring.size()]
	var e := (p1 - p0).normalized()
	var inward := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
	# The lobby at one end: where there is room for it.
	var turned: bool = int(vv.seed) % 2 == 0
	var probe := func(at: Vector2, d: Vector2) -> bool: return Geometry2D.is_point_in_polygon(at + d * 2.0 + inward * 5.0, ring)
	if probe.call(p0, e) != probe.call(p1, -e):
		turned = not probe.call(p0, e)
	var storey: float = storeys(buildings[bi], "mechanic", absf(area), float(buildings[bi].t) - fl - 0.02)[1]
	var lay := _lay(p1 if turned else p0, -e if turned else e, inward, p0.distance_to(p1), _depth(ring, p0, e, inward, p0.distance_to(p1)), ring, int(vv.type), int(vv.seed), storey)
	vv.lay = lay
	_build_walls(t, buildings, bi, ring, area, best, turned, fl)


## How far a building goes back behind a wall.
static func _depth(ring: PackedVector2Array, a: Vector2, e: Vector2, inward: Vector2, seg: float) -> float:
	var found := []
	for f: float in [0.2, 0.5, 0.8]:
		var d := 0.5
		while d < 80.0 and Geometry2D.is_point_in_polygon(a + e * seg * f + inward * d, ring):
			d += 0.5
		found.append(d)
	found.sort()
	return found[1]


## Everything that follows from the front wall. Places are meters along it from the lobby's end (q) and
## meters behind it (p).
##   "at", "along", "into"   its corner at the lobby's end, and the two directions
##   "long", "deep"          the wall, and how far back the building goes
##   "p0", "p1", "q0", "q1"  as far as the building goes at all, also beside and before the front wall
##   "lobby"                 how much of the wall is the lobby's (0: customers come in through the shop)
##   "lobby_deep", "bay_deep"
##   "bays"                  [[q0, q1], ...]
##   "booth"                 the bay with the paint booth, or -1
##   "doors"                 [[q of its middle, width, height, "main" / "bay"], ...]
static func _lay(at: Vector2, along: Vector2, into: Vector2, long: float, deep: float, ring: PackedVector2Array, type: int, seed_: int, storey: float) -> Dictionary:
	var out := {"at": at, "along": along, "into": into, "long": long, "deep": deep, "p0": 0.0, "p1": deep, "q0": 0.0, "q1": long, "lobby": 0.0,
		"lobby_deep": 0.0, "bay_deep": deep, "bays": [], "booth": -1, "doors": []}
	for p in ring:
		var d := p - at
		out.p0 = minf(out.p0, d.dot(into))
		out.p1 = maxf(out.p1, d.dot(into))
		out.q0 = minf(out.q0, d.dot(along))
		out.q1 = maxf(out.q1, d.dot(along))
	var high := minf(DOOR_HIGH, storey - 0.45)
	if long >= 8.5 and deep >= 5.5:
		var share: float = [0.27, 0.27, 0.24, 0.33][type]
		out.lobby = clampf(long * share, 3.6, 7.0 if type != TIRES else 8.5)
		out.lobby_deep = clampf(deep * 0.4, 4.0, 7.0)
		var room: float = long - out.lobby
		var n := clampi(int(room / PITCH), 1, MOST_BAYS)
		var pitch := minf(room / n, 6.2 if n > 1 else 9.0)
		for k in n:
			out.bays.append([out.lobby + pitch * k, out.lobby + pitch * (k + 1)])
		if type == BODY and n >= 3:
			out.booth = n - 1
		out.doors.append([float(out.lobby) * 0.5, InteriorBuilder.DOOR_W, InteriorBuilder.DOOR_H, "main"])
		for bay: Array in out.bays:
			out.doors.append([(float(bay[0]) + float(bay[1])) * 0.5, minf(DOOR_WIDE, pitch - 0.7), high, "bay"])
		if deep >= 14.5:
			out.bay_deep = clampf(deep * 0.72, 10.5, 18.0)
	else:
		out.doors.append([0.45 + InteriorBuilder.DOOR_W * 0.5, InteriorBuilder.DOOR_W, InteriorBuilder.DOOR_H, "main"])
		var wide := minf(DOOR_WIDE, long - 2.35)
		if wide >= 2.25:
			var from := 1.75
			out.bays.append([from, long])
			out.doors.append([from + (long - from) * 0.5 - 0.1, wide, high, "bay"])
	return out


## Point of a layout in the tile.
static func point(lay: Dictionary, p: float, q: float) -> Vector2:
	return lay.at + (lay.along as Vector2) * q + (lay.into as Vector2) * p


## A corner in the front wall where the lobby ends, windows for every wall, and the doors.
static func _build_walls(t: Dictionary, buildings: Array, bi: int, ring: PackedVector2Array, area: float, front: int, turned: bool, fl: float) -> void:
	var b: Dictionary = buildings[bi]
	var vv: Dictionary = b.vv
	var lay: Dictionary = vv.lay
	var storey: float = storeys(b, "mechanic", absf(area), float(b.t) - fl - 0.02)[1]
	var o := []
	var lobby: float = lay.lobby
	var bay_wall := -1
	var main_wall := -1
	var backs := []
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var seg := a.distance_to(c)
		var e := (c - a).normalized()
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if q != front:
			o.append_array([a.x, a.y])
			var high := storey >= 4.0 and seg > 5.0
			if out.dot(lay.into) > 0.96 and seg > 2.4:
				backs.append([(a - lay.at).dot(lay.into), vv.glass.size(), a, e, seg])
				high = false
			vv.glass.append(Facade.HIGH if high else Facade.NONE)
			continue
		if lobby == 0.0:
			main_wall = vv.glass.size()
			bay_wall = main_wall
			vv.glass.append(Facade.NONE)
			o.append_array([a.x, a.y])
			continue
		var m := a + e * (seg - lobby if turned else lobby)
		o.append_array([a.x, a.y, m.x, m.y])
		main_wall = vv.glass.size() + int(turned)
		bay_wall = vv.glass.size() + int(not turned)
		vv.glass.append_array([Facade.NONE, Facade.FRONT] if turned else [Facade.FRONT, Facade.NONE])
	b.o = o
	var changed := InteriorBuilder._ring(b)
	for d: Array in lay.doors:
		var wall := main_wall if d[3] == "main" else bay_wall
		var s: float = (point(lay, 0.0, d[0]) - changed[wall]).length() - float(d[1]) * 0.5
		vv.doors.append([wall, s, d[1], d[2], d[3]])
	# At the back: a door for people, and at a quick lube the cars drive out there.
	backs.sort_custom(func(x, y): return x[0] > y[0])
	var ends := int(vv.type) == LUBE and lobby > 0.0 and float(lay.deep) < 14.5
	for w: Array in backs:
		var along: Vector2 = lay.along
		if ends and float(w[0]) > float(lay.deep) - 0.8:
			for bay: Array in lay.bays:
				var s := (point(lay, 0.0, (float(bay[0]) + float(bay[1])) * 0.5) - (w[2] as Vector2)).dot(w[3]) - DOOR_WIDE * 0.5
				var wide: float = minf(DOOR_WIDE, float(bay[1]) - float(bay[0]) - 0.7)
				s += (DOOR_WIDE - wide) * 0.5
				if s > 0.3 and s + wide < float(w[4]) - 0.3:
					vv.doors.append([w[1], s, wide, minf(DOOR_HIGH, storey - 0.45), "bay"])
			break
		var s := float(w[4]) * 0.5 - InteriorBuilder.DOOR_W * 0.5
		if lobby > 0.0:
			# Into the bays or the store room behind them, not a customers' restroom.
			var from := (point(lay, 0.0, lobby) - (w[2] as Vector2)).dot(w[3])
			s = (from + maxf(0.0, float(w[4])) * 0.5) if (w[3] as Vector2).dot(along) > 0.0 else from * 0.5
		if s > 0.4 and s + InteriorBuilder.DOOR_W < float(w[4]) - 0.4:
			vv.doors.append([w[1], s, InteriorBuilder.DOOR_W, InteriorBuilder.DOOR_H, "back"])
			break


## [number of storeys, storey height], for Facade: high enough for cars on hoists.
static func storeys(b: Dictionary, kind: String, area: float, avail: float) -> Array:
	if b.vv.share:
		return [1, avail] if avail < 6.4 else Facade.storeys(kind, area, avail)
	if not b.vv.tall:
		return [1, minf(avail, CEILING)]
	var n := maxi(2, int(avail / 3.7))
	return [n, avail / n]


# ------------------------------------------------------------------ doors

## The doors of a shop that has its building to itself, as plan_building() wants them, or {}.
static func plan_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, fl: float, occ: Dictionary, self_bi: int) -> Dictionary:
	var out := []
	for e: Array in b.vv.doors:
		var d := _door(ring, area, e[0], e[1], e[2], e[3], e[4], fl, t, occ, self_bi, b.vv, out.size())
		if d.is_empty():
			if e[4] == "main":
				return {}
			continue
		out.append(d)
	if out.is_empty():
		return {}
	var plan: Dictionary = out[0]
	plan["extra"] = out.slice(1)
	plan["units"] = []
	return plan


static func _door(ring: PackedVector2Array, area: float, q: int, s: float, wide: float, high: float, use: String, fl: float, t: Dictionary, occ: Dictionary,
		self_bi: int, vv: Dictionary, n: int) -> Dictionary:
	var d := InteriorBuilder._door_at(ring, area, q, s, fl, t, wide)
	var side: Vector2 = d.e * (wide * 0.4)
	for p: Vector2 in ([d.c] if use != "bay" else [d.c - side, d.c + side]):
		for far: float in ([0.8, 2.0] if use != "bay" else [0.8, 2.0, 4.0]):
			if InteriorBuilder._inside_other(occ, p - d["in"] * far, self_bi):
				return {}
	d["use"] = use
	if use == "main":
		return d
	d["back"] = true
	if use == "back":
		return d if fl - float(d.ground) < 1.6 else {}
	var side_low := INF
	for p: Vector2 in [d.c - side, d.c + side]:
		var at: Vector2 = p - d["in"] * 1.0
		side_low = minf(side_low, MapTileBuilder.height_at(t, at.x, at.y))
	d.ground = minf(d.ground, side_low)
	if fl - float(d.ground) > STEEP:
		return {}
	d.merge({"w": wide, "h": high, "bay": true, "look": door_look(vv), "up": absi(hash([vv.seed, n, "up"])) % 4 == 0})
	return d


## Color and style of a shop's bay doors, for door.gdshader.
static func door_look(vv: Dictionary) -> Color:
	var r: int = int(vv.seed) / 7
	var paint: Color = [[Color(0.86, 0.87, 0.88), Color(0.86, 0.87, 0.88), Color(0.10, 0.20, 0.38), Color(0.62, 0.64, 0.66)],
		[Color(0.88, 0.85, 0.76), Color(0.10, 0.40, 0.42), Color(0.60, 0.57, 0.50), Color(0.52, 0.34, 0.22)]][vv.brand][r % 4]
	return Color(paint, (InteriorBuilder.DOOR_SECTIONS if r / 4 % 3 != 0 else InteriorBuilder.DOOR_ROLL) / 16.0)


## In a building with other businesses: the shop's part [x0, x1] of the front wall `q` gets a layout of its own.
## Returns [the customers' door, its bay doors], or [] if there is no room for the first.
static func unit_doors(b: Dictionary, u: Dictionary, t: Dictionary, fr: InteriorBuilder.Frame, ring: PackedVector2Array, area: float, q: int, fl: float,
		avail: float, kind: String, occ: Dictionary, self_bi: int) -> Array:
	var vv: Dictionary = b.vv
	var p0 := ring[q]
	var p1 := ring[(q + 1) % ring.size()]
	var e := (p1 - p0).normalized()
	var inward := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
	# Its stretch of the wall.
	var xa := fr.to_f(p0).x
	var sign_ := signf(e.dot(fr.ex))
	var s0 := (float(u.x0) - xa) * sign_
	var s1 := (float(u.x1) - xa) * sign_
	if s0 > s1:
		var x := s0
		s0 = s1
		s1 = x
	s0 = clampf(s0, 0.0, p0.distance_to(p1))
	s1 = clampf(s1, 0.0, p0.distance_to(p1))
	if s1 - s0 < 2.0:
		return []
	var turned: bool = int(vv.seed) % 2 == 0
	var storey: float = storeys(b, kind, absf(area), avail)[1]
	var at := p0 + e * (s1 if turned else s0)
	var lay := _lay(at, -e if turned else e, inward, s1 - s0, _depth(ring, p0 + e * s0, e, inward, s1 - s0), ring, int(vv.type), int(vv.seed), storey)
	lay.q0 = 0.0
	lay.q1 = lay.long
	u["lay"] = lay
	vv["wall"] = [p0 + e * s0, p0 + e * s1]
	var main := {}
	var bays := []
	for d: Array in lay.doors:
		var s := (point(lay, 0.0, d[0]) - p0).dot(e) - float(d[1]) * 0.5
		var one := _door(ring, area, q, s, d[1], d[2], d[3], fl, t, occ, self_bi, vv, bays.size() + 1)
		if d[3] == "main":
			main = one
		elif not one.is_empty():
			bays.append(one)
	return [main, bays] if not main.is_empty() else []


# ------------------------------------------------------------------ the inside

## Where cars and customers come in, in the building's frame: no place for stairs.
static func for_cars(lay: Dictionary, fr: InteriorBuilder.Frame) -> Rect2:
	var a := fr.to_f(point(lay, -0.5, minf(0.0, lay.q0)))
	return Rect2(a, Vector2.ZERO).expand(fr.to_f(point(lay, minf(lay.bay_deep, 11.0), lay.long)))


## The rooms of a shop that fills `part` (in the building's frame): the bays, the lobby and what is behind them.
static func cells(lay: Dictionary, fr: InteriorBuilder.Frame, part: Rect2, unit := 0) -> Array:
	var more := {"unit": unit}
	var hub := {"unit": unit, "hub": true}
	var front := FloorPlanner.side_of(fr.dir_f(lay.into))
	var a := 0 if front in [0, 2] else 1
	var from := fr.to_f(lay.at)
	var up := Vector2(signf(fr.dir_f(lay.along)[a]), signf(fr.dir_f(lay.into)[1 - a]))        # which way q and p run
	# Exactly along the frame, and exactly to the edges of the part: lines a hair apart would split rooms.
	var rect := func(p0: float, p1: float, q0: float, q1: float) -> Rect2:
		var t := []
		for e: Array in [[q0, lay.q0, lay.q1, a, up.x], [q1, lay.q0, lay.q1, a, up.x], [p0, lay.p0, lay.p1, 1 - a, up.y], [p1, lay.p0, lay.p1, 1 - a, up.y]]:
			if e[0] <= e[1] + 0.02 or e[0] >= e[2] - 0.02:
				t.append(part.end[e[3]] if (e[0] >= e[2] - 0.02) == (e[4] > 0.0) else part.position[e[3]])
			else:
				t.append(clampf(from[e[3]] + float(e[4]) * float(e[0]), part.position[e[3]], part.end[e[3]]))
		var lo := Vector2()
		var hi := Vector2()
		lo[a] = minf(t[0], t[1])
		hi[a] = maxf(t[0], t[1])
		lo[1 - a] = minf(t[2], t[3])
		hi[1 - a] = maxf(t[2], t[3])
		return Rect2(lo, hi - lo)
	var out := []
	var add := func(role: String, p0: float, p1: float, q0: float, q1: float) -> void:
		out.append(FloorPlanner.cell(rect.call(p0, p1, q0, q1), role, front, hub if role in ["vv_bay", "vv_lobby"] else more))
	var deep: float = lay.deep
	var end: float = lay.p1
	var lobby: float = lay.lobby
	var long: float = lay.long
	if end - deep > 5.0:
		add.call("vv_store", deep, end, lay.q0, lay.q1)         # a wing behind
	else:
		deep = end
	add.call("vv_bay", lay.p0, deep, lay.q0, lay.q1)
	if lobby == 0.0:
		if deep > 11.0 and long > 4.6:
			var wide := minf(2.1, long * 0.4)
			add.call("vv_office", deep - 3.2, deep, wide, lay.q1)
			add.call("vv_restroom", deep - 3.2, deep, lay.q0, wide)
		return out
	# Parts of the building beside the front wall.
	var q0: float = lay.q0
	var q1: float = lay.q1
	var last: float = lay.bays[-1][1]
	if q0 < -4.0:
		add.call("vv_store", lay.p0, deep, q0, 0.0)
		q0 = 0.0
	if q1 - last > 4.0:
		add.call("vv_store", lay.p0, deep, last, q1)
		q1 = last
	var bay_deep: float = lay.bay_deep if deep - float(lay.bay_deep) > 3.5 else deep
	if bay_deep < deep:
		add.call("vv_store", bay_deep, deep, lobby, q1)
	if int(lay.booth) >= 0:
		add.call("vv_paint", lay.p0, minf(bay_deep, 9.5) if bay_deep > 12.0 else bay_deep, lay.bays[lay.booth][0], q1)
	var p: float = lay.lobby_deep
	if deep - p < 2.0:
		p = deep
	add.call("vv_lobby", lay.p0, p, q0, lobby)
	var left := deep - p
	if left < 2.0:
		return out
	if lobby >= 5.2 and left >= 2.4:
		var d := left if left < 5.4 else 3.2
		add.call("vv_restroom", p, p + minf(d, 3.2), q0, 2.1)
		add.call("vv_office", p, p + d, 2.1, lobby)
		if d > 3.2:
			add.call("vv_store", p + 3.2, p + d, q0, 2.1)
		p += d
	else:
		var d := left if left < 4.4 else 2.2
		add.call("vv_restroom" if d < 3.6 else "vv_office", p, p + d, q0, lobby)
		p += d
		if deep - p > 1.0:
			d = deep - p if deep - p < 5.6 else 3.2
			add.call("vv_office", p, p + d, q0, lobby)
			p += d
	if deep - p > 1.0:
		add.call("vv_store", p, deep, q0, lobby)
	return out


## What VulvaleanFurnish has to know about a shop, in the building's frame: "front" (the side of the front
## wall), "line" (where that is), "bays": [[place along it, width, where the wall is there], ...].
static func brief(vv: Dictionary, lay: Dictionary, fr: InteriorBuilder.Frame) -> Dictionary:
	var side := FloorPlanner.side_of(fr.dir_f(lay.into))
	var a := 0 if side in [0, 2] else 1
	return {"brand": vv.brand, "type": vv.type, "seed": vv.seed, "front": side, "line": fr.to_f(lay.at)[1 - a], "small": float(lay.lobby) == 0.0, "booth": lay.booth,
		"bays": (lay.bays as Array).map(func(b):
			var lines := [fr.to_f(point(lay, 0.0, float(b[0]) + 0.4))[1 - a], fr.to_f(point(lay, 0.0, float(b[1]) - 0.4))[1 - a]]
			return [fr.to_f(point(lay, 0.0, (float(b[0]) + float(b[1])) * 0.5))[a], float(b[1]) - float(b[0]), lines.max() if side in [0, 3] else lines.min()])}
