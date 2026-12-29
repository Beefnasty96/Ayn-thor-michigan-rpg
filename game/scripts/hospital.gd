class_name Hospital
extends RefCounted
## Every real hospital in Michigan, built like the real one: with its own wings and towers at their real
## height, its real name on it, the emergency entrance and the helipads where they are, and the departments
## it is known for. What is known about each is in res://data/hospitals.json (tools/hospitals.py).
##
## The map has a hospital as one big building with one height. prepare() puts its wings in the place of
## that, each a building of its own with "hosp" in it:
##   {"h": the hospital's line in the data, "id": which wing, "w": its line, "main": 1 if not only offices, "name": of
##    the building, "links": openings to other wings, see _links(), "dir": the way its corridors run, "z": lowest floor,
##    "use": {"main" and "er": [wall, meters along it]} if that is where people come in}
## Wings that meet are open to each other on every floor they share (Passages closes the way with fire doors until
## the next wing's inside is there).

## Other places that are made of wings share all this: police stations, jails and prisons (Justice), schools, hotels, fire stations (Firehouse), military bases (Military), airports (Airports). Each such SET has data of
## the same form and says here where it is ("file": all of it in one; "dir": a file "{ri}_{rj}.json" for each region of 32 x 32
## tiles, by the site's own x, y0, read when somebody comes near) and which ways in its sites have ("uses": names of keys with [x, y,
## degrees] or 0; "pairs": two doors side by side in each). What a set does its own way is asked for in one place each, see "what each set does its own way".

const KIND := "hospital"
const SETS := {
	"hospital": {"file": "res://data/hospitals.json", "uses": ["main", "er"], "pairs": true},
	"police": {"dir": "res://data/justice", "uses": ["main", "er", "bays"]},
	"school": {"dir": "res://data/schools", "uses": ["main", "gym"], "pairs": true},
	"hotel": {"dir": "res://data/hotels", "uses": ["main"], "pairs": true},
	"fire": {"dir": "res://data/fire", "uses": ["main", "bays"]},
	"base": {"dir": "res://data/base", "uses": ["main", "bays"]},
	"airport": {"dir": "res://data/airports", "uses": ["main", "bays", "back", "apron"], "pairs": true},
}
const REGION := 32                 ## tiles to a side of a region
const TILE := MapTileBuilder.TILE
const STOREY := 4.1                ## floor to floor, as in tools/hospitals.py; a wing with "s" has its own
const LINK_H := 2.35               ## the openings between wings
const SHUT := "x"                  ## closed for good

## Walls, "l" in the data: what a real one looks like, as BuildingFinish wants it: [layer, colour] of the walls, the same for
## the foot, how high that goes, and the windows.
const LOOKS := {
	"red": [[Surfaces.BRICK, Color(0.58, 0.33, 0.26)], [Surfaces.CONCRETE_PANEL, Color(0.74, 0.71, 0.66)], 0.9, Facade.PUNCHED],
	"brown": [[Surfaces.BRICK_BLEND, Color(0.50, 0.38, 0.31)], [Surfaces.CONCRETE_PANEL, Color(0.66, 0.62, 0.56)], 0.9, Facade.OFFICE],
	"tan": [[Surfaces.BRICK, Color(0.76, 0.66, 0.53)], [Surfaces.CMU_SPLIT, Color(0.60, 0.54, 0.46)], 0.9, Facade.OFFICE],
	"white": [[Surfaces.CONCRETE_PANEL, Color(0.86, 0.86, 0.83)], [Surfaces.GRANITE, Color(0.46, 0.46, 0.47)], 0.9, Facade.OFFICE],
	"gray": [[Surfaces.METAL_PANEL, Color(0.68, 0.70, 0.72)], [Surfaces.LEDGESTONE, Color(0.48, 0.47, 0.46)], 1.2, Facade.OFFICE],
	"stone": [[Surfaces.ASHLAR, Color(0.76, 0.71, 0.62)], [Surfaces.RUSTICATED, Color(0.62, 0.58, 0.52)], 1.2, Facade.PUNCHED],
	"wood": [[Surfaces.WOOD_CLADDING, Color(0.60, 0.43, 0.29)], [Surfaces.LEDGESTONE, Color(0.54, 0.50, 0.45)], 1.4, Facade.OFFICE],
	"glass": [[Surfaces.METAL_PANEL, Color(0.62, 0.70, 0.76)], [Surfaces.GRANITE, Color(0.36, 0.37, 0.40)], 0.9, Facade.CURTAIN],
}

static var _sites := {}            ## set -> its sites that were read: "file" sets all, "dir" sets those of the regions seen so far
static var _by_tile := {}          ## Vector2i -> [[site, building], ...]: by the middle of the building
static var _over := {}             ## Vector2i -> [site, ...]: those whose box is over a tile
static var _seen := {}             ## which files were read
static var _lock := Mutex.new()


# ------------------------------------------------------------------ the data

## All sites of a set (one with a "file").
static func all(set_ := KIND) -> Array:
	_lock.lock()
	if SETS[set_].has("file"):
		_read(set_, SETS[set_].file, set_)
	else:
		for file: String in DirAccess.get_files_at(SETS[set_].dir):
			_read(set_, "%s/%s" % [SETS[set_].dir, file], "%s_%s" % [set_, file.get_basename()])
	var out: Array = _sites.get(set_, []).duplicate()
	_lock.unlock()
	return out


## What is known about a tile and those around it.
static func _read_around(k: Vector2i) -> void:
	for set_: String in SETS:
		if SETS[set_].has("file"):
			_read(set_, SETS[set_].file, set_)
			continue
		# (Two tiles: the playing fields of a school can be that far from it.)
		for d: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
			var r := Vector2i(floori(float(k.x + d.x) / REGION), floori(float(k.y + d.y) / REGION))
			_read(set_, "%s/%d_%d.json" % [SETS[set_].dir, r.x, r.y], "%s_%d_%d" % [set_, r.x, r.y])


static func _read(set_: String, path: String, name: String) -> void:
	if _seen.has(name):
		return
	_seen[name] = true
	if not _sites.has(set_):
		_sites[set_] = []
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		var list: Array = data.get("sites", data.get("hospitals", []))
		for n in list.size():
			_get_ready(list[n], set_, name, n)
		_sites[set_].append_array(list)


## h["set"], h["key"]: its name, the same in every game, "i": a number for what differs from one to the next.
static func _get_ready(h: Dictionary, set_: String, file: String, n: int) -> void:
	h["set"] = set_
	h["key"] = "%s_%d" % [file, n]
	h["i"] = n
	var box := Rect2()
	for bi in h.bld.size():
		var b: Dictionary = h.bld[bi]
		var k := Vector2i(int(b.tile[0]), int(b.tile[1]))
		if not _by_tile.has(k):
			_by_tile[k] = []
		_by_tile[k].append([h, bi])
		for w: Dictionary in b.w:
			w["use"] = {}
			w["links"] = []
			# (InteriorBuilder._ring() leaves out points that are the same as the one before: the walls would have other numbers.)
			var o := []
			var now := []                     # the numbers its walls get
			for q in range(0, w.o.size(), 2):
				var m := o.size()
				now.append(m / 2)
				if m == 0 or Vector2(o[m - 2], o[m - 1]).distance_to(Vector2(w.o[q], w.o[q + 1])) > 0.02:
					o.append_array([w.o[q], w.o[q + 1]])
				else:
					now[-1] = m / 2 - 1
			for e: Array in w.get("e", []):
				e[0] = now[int(e[0])]
			while o.size() > 6 and Vector2(o[0], o[1]).distance_to(Vector2(o[-2], o[-1])) <= 0.02:
				o.resize(o.size() - 2)
			w.o = o
			for q in range(0, w.o.size(), 2):
				var p := Vector2(w.o[q], w.o[q + 1])
				box = Rect2(p, Vector2.ZERO) if box.size == Vector2.ZERO and box.position == Vector2.ZERO else box.expand(p)
	h["box"] = Rect2(Vector2(h.x, h.y0) + box.position, box.size)
	if h.has("f"):
		Schools.place_fields(h)
	for i in range(floori(h.box.position.x / TILE), floori(h.box.end.x / TILE) + 1):
		for j in range(floori(h.box.position.y / TILE), floori(h.box.end.y / TILE) + 1):
			if not _over.has(Vector2i(i, j)):
				_over[Vector2i(i, j)] = []
			_over[Vector2i(i, j)].append(h)
	for l: Array in h.links:
		h.bld[l[0]].w[l[1]].links.append({"at": Vector2(l[4], l[5]), "w": float(l[6]), "k": int(l[7]), "n": int(l[9]), "to": [int(l[2]), int(l[3])], "first": true})
		h.bld[l[2]].w[l[3]].links.append({"at": Vector2(l[4], l[5]), "w": float(l[6]), "k": int(l[8]), "n": int(l[9]), "to": [int(l[0]), int(l[1])], "first": false})
	for use: String in uses(h):
		if not h.get(use) is Array:
			continue
		var at := Vector2(h[use][0], h[use][1])
		var best := {}
		var near_ := 3.0
		for b: Dictionary in h.bld:
			for w: Dictionary in b.w:
				var hit := _on_wall(w.o, at)
				if hit[2] < near_:
					near_ = hit[2]
					best = w
		if not best.is_empty():
			best.use[use] = _on_wall(best.o, at).slice(0, 2)


## The ways in that sites of this one's set can have: h[use] is [x, y, degrees] or 0.
static func uses(h: Dictionary) -> Array:
	return SETS[h.set].uses


## Which wall of an outline a point is on, how far along it, and how far away: [wall, meters, meters].
static func _on_wall(o: Array, p: Vector2) -> Array:
	var out := [0, 0.0, INF]
	var n := o.size() / 2
	for q in n:
		var a := Vector2(o[q * 2], o[q * 2 + 1])
		var b := Vector2(o[(q + 1) % n * 2], o[(q + 1) % n * 2 + 1])
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) < float(out[2]) - 0.001:
			out = [q, a.distance_to(c), c.distance_to(p)]
	return out


## [[site, building], ...] whose middle is on a tile.
static func on_tile(k: Vector2i) -> Array:
	_lock.lock()
	_read_around(k)
	var out: Array = _by_tile.get(k, []).duplicate()
	_lock.unlock()
	return out


## Sites with something within `around` meters of a tile (at most 1000), of one set or of all.
static func near(k: Vector2i, around := 30.0, set_ := "") -> Array:
	var tile := Rect2(k.x * TILE, k.y * TILE, TILE, TILE).grow(around)
	var out := []
	_lock.lock()
	_read_around(k)
	for i in range(k.x - 1, k.x + 2):
		for j in range(k.y - 1, k.y + 2):
			for h: Dictionary in _over.get(Vector2i(i, j), []):
				if (set_ == "" or h.set == set_) and (h.box as Rect2).intersects(tile) and not out.any(func(o): return is_same(o, h)):
					out.append(h)
	_lock.unlock()
	return out


static func is_wing(b: Dictionary) -> bool:
	return b.has("hosp")


## Which set a wing is of.
static func set_of(b: Dictionary) -> String:
	return b.hosp.h.set


## From floor to floor in a wing.
static func storey(b: Dictionary) -> float:
	return float(b.hosp.w.get("s", STOREY))


## The same, of a plan with openings to others (also the pieces of a tall building, Skywalks).
static func step(plan: Dictionary) -> float:
	return plan.get("step", STOREY)


# ------------------------------------------------------------------ what each set does its own way

## Rooms that start with these are furnished by the set's own arranger (HomeFurnish.furnisher).
const ROOMS := ["hp_", "pd_", "sc_", "ho_", "fs_", "mb_", "ap_"]


static func own_room(role: String) -> bool:
	return ROOMS.any(func(r): return role.begins_with(r))


## The kind of building, as BuildingKinds has them.
static func kind_of(b: Dictionary) -> String:
	match set_of(b):
		"school": return Schools.KIND
		"hotel": return Hotels.KIND
		Firehouse.SET, Military.SET: return Firehouse.KIND
		Airports.SET: return Airports.KIND
		Justice.KIND: return Justice.KIND
		_: return KIND


## What the map calls such a building.
static func class_of(h: Dictionary, bld: Dictionary) -> String:
	match String(h.set):
		"school": return Schools.class_of(bld)
		"hotel": return Hotels.class_of(bld)
		Firehouse.SET: return Firehouse.class_of(bld)
		Military.SET: return Military.class_of(bld)
		Airports.SET: return Airports.class_of(bld)
		Justice.KIND: return Justice.class_of(h)
		_: return "hospital" if int(bld.main) == 1 else "clinic"


## Walls and windows, as in LOOKS.
static func look(b: Dictionary) -> Array:
	match set_of(b):
		"school": return Schools.look(b)
		"hotel": return Hotels.look(b)
		Firehouse.SET: return Firehouse.look(b)
		Military.SET: return Military.look(b)
		Airports.SET: return Airports.look(b)
		Justice.KIND: return Justice.look(b)
		_: return LOOKS.get(b.hosp.h.l[1 if b.hosp.tower else 0], LOOKS.tan)


## How a storey (k: 0, or 1 for all above) is divided: "corridor", "rooms" or "hall" (one big room, see hall()).
static func style(b: Dictionary, region: Rect2, area: float, k := 0) -> String:
	if set_of(b) == Military.SET:
		return Military.style(b, region, area, k)
	if set_of(b) == Airports.SET:
		return Airports.style(b, region, area, k)
	if b.hosp.w.has("e"):
		return Firehouse.style(b, region, area, k)
	match set_of(b):
		"school": return Schools.style(b, region, area)
		"hotel": return Hotels.style(b, region, area)
		Firehouse.SET: return Firehouse.style(b, region, area, k)
		Justice.KIND: return Justice.style(b, region, area)
		_: return InteriorBuilder._style(KIND, region, area)


## The cells of a storey that is one hall (style() says so).
static func hall(b: Dictionary, planner: FloorPlanner, region: Rect2, front: int, door: Vector2, stair: Dictionary, k: int) -> Array:
	if set_of(b) == Military.SET:
		return Military.hall(b, region, front)
	if set_of(b) == Airports.SET:
		return AirportRooms.hall(b, planner, region, front, stair, k)
	if b.hosp.w.has("e"):
		return Firehouse.hall(region, front)
	match set_of(b):
		"school": return Schools.hall(b, region, front)
		"hotel": return Hotels.hall(b, planner, region, front)
		Justice.KIND: return Justice.hall(b, planner, region, front, door, stair)
	return planner.hall_layout("storage", [], region, front, door, stair)


## The cells of a storey with a corridor.
static func cells(layout: Dictionary, k: int, b: Dictionary, planner: FloorPlanner) -> Array:
	match set_of(b):
		"school": return SchoolRooms.cells(layout, k, b, planner)
		"hotel": return HotelRooms.cells(layout, k, b, planner)
		Firehouse.SET: return HospitalRooms.cells(layout, k, b, planner, FireRooms.BOOK)
		Military.SET: return HospitalRooms.cells(layout, k, b, planner, MilitaryRooms.BOOK)
		Airports.SET: return HospitalRooms.cells(layout, k, b, planner, AirportRooms.BOOK)
		Justice.KIND: return HospitalRooms.cells(layout, k, b, planner, JusticeRooms.BOOK)
		_: return HospitalRooms.cells(layout, k, b, planner)


## Gives the rooms of floor k their use.
static func name_rooms(rooms: Dictionary, planner: FloorPlanner, b: Dictionary, k: int) -> void:
	match set_of(b):
		"school": SchoolRooms.name_rooms(rooms, planner, b, k)
		"hotel": HotelRooms.name_rooms(rooms, planner, b, k)
		Firehouse.SET: HospitalRooms.name_rooms(rooms, planner, b, k, FireRooms.BOOK)
		Military.SET: HospitalRooms.name_rooms(rooms, planner, b, k, MilitaryRooms.BOOK)
		Airports.SET: AirportRooms.name_rooms(rooms, planner, b, k)
		Justice.KIND: HospitalRooms.name_rooms(rooms, planner, b, k, JusticeRooms.BOOK)
		_: HospitalRooms.name_rooms(rooms, planner, b, k)


## The windows of each wall, for Facade.layout: [street level, above].
static func windows(b: Dictionary, plan: Dictionary) -> Array:
	match set_of(b):
		"school": return Schools.windows(b, plan)
		"hotel": return Hotels.windows(b, plan)
		Firehouse.SET: return Firehouse.windows(b, plan)
		Military.SET: return Military.windows(b, plan)
		Airports.SET: return Airports.windows(b, plan)
		Justice.KIND: return Justice.windows(b, plan)
		_: return _windows(b, plan)


## A point in the data to the tile. Map angles turn the other way: v runs south.
static func _local(t: Dictionary, h: Dictionary, p: Vector2) -> Vector2:
	return McFatface._local(t, float(h.x) + p.x, float(h.y0) + p.y)


static func _way(degrees: float) -> Vector2:
	return Vector2.from_angle(-deg_to_rad(degrees))


# ------------------------------------------------------------------ the ground

## Take down the ground that would come through a floor. Before anything is drawn on it.
static func level(t: Dictionary) -> void:
	if t.has("hosp") or t.get("open_water", false):
		return
	var side: float = t.s
	var n := int(t.n) + 1
	for h: Dictionary in near(Vector2i(t.i, t.j), 40.0):
		var heights: PackedFloat32Array = t.h
		# The drive to an entrance comes up (or down) to its door.
		for use: String in uses(h):
			for w: Dictionary in _used_by(h, use):
				var c := _local(t, h, Vector2(h[use][0], h[use][1]))
				var out := _way(h[use][2])
				var right := McFatface.right_of(out)
				var wide := 8.0
				if use in ["bays", "back"]:
					var wall := int(w.e[0 if use == "bays" else 1][0]) * 2             # as wide as the hall
					wide = maxf(wide, Vector2(w.o[wall], w.o[wall + 1]).distance_to(Vector2(w.o[(wall + 2) % w.o.size()], w.o[(wall + 3) % w.o.size()])) * 0.5 + 1.0)
				var reach := 32.0 + wide
				for r in range(maxi(0, ceili((c.y - reach) / side)), mini(n, floori((c.y + reach) / side) + 1)):
					for q in range(maxi(0, ceili((c.x - reach) / side)), mini(n, floori((c.x + reach) / side) + 1)):
						var d := Vector2(q, r) * side - c
						var far := Vector2(maxf(absf(d.dot(right)) - wide, 0.0), maxf(absf(d.dot(out) - 4.0) - 7.0, 0.0)).length()
						if far < 18.0:
							heights[r * n + q] = lerpf(float(w.z) - 0.16, heights[r * n + q], smoothstep(0.0, 18.0, far))
		for b: Dictionary in h.bld:
			for w: Dictionary in b.w:
				var ring := _outline(t, h, w)
				var box := _box(ring).grow(side)
				if not box.intersects(Rect2(0, 0, TILE, TILE), true):
					continue
				var most: float = float(w.z) - 0.14
				for r in range(maxi(0, ceili(box.position.y / side)), mini(n, floori(box.end.y / side) + 1)):
					for c in range(maxi(0, ceili(box.position.x / side)), mini(n, floori(box.end.x / side) + 1)):
						if heights[r * n + c] <= most:
							continue
						# Every corner of a square of the ground that a floor is over.
						var p := Vector2(c, r) * side
						var near_ := Geometry2D.is_point_in_polygon(p, ring)
						for q in ring.size():
							near_ = near_ or p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])) < side * 1.15
						if near_:
							heights[r * n + c] = most
		t.h = heights
	# Helicopters land on level ground.
	for h: Dictionary in near(Vector2i(t.i, t.j), 420.0):
		for pad: Array in h.get("pads", []):
			var c := _local(t, h, Vector2(pad[0], pad[1]))
			if int(pad[2]) == 1 or not Rect2(0, 0, TILE, TILE).has_point(c):
				continue
			var y := MapTileBuilder.height_at(t, c.x, c.y)
			var heights: PackedFloat32Array = t.h
			for r in range(maxi(1, ceili((c.y - 22.0) / side)), mini(n - 1, floori((c.y + 22.0) / side) + 1)):
				for q in range(maxi(1, ceili((c.x - 22.0) / side)), mini(n - 1, floori((c.x + 22.0) / side) + 1)):
					var far := maxf(absf(q * side - c.x), absf(r * side - c.y))
					heights[r * n + q] = lerpf(y, heights[r * n + q], smoothstep(11.0, 22.0, far))
			t.h = heights


## The wing with the main or the emergency entrance, in a list, or [].
static func _used_by(h: Dictionary, use: String) -> Array:
	for b: Dictionary in h.bld:
		for w: Dictionary in b.w:
			if w.use.has(use) if not use in ["bays", "back"] else w.has("e") and w.e.size() > (0 if use == "bays" else 1):
				return [w]
	return []


static func _outline(t: Dictionary, h: Dictionary, w: Dictionary) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for q in range(0, w.o.size(), 2):
		ring.append(_local(t, h, Vector2(w.o[q], w.o[q + 1])))
	return ring


static func _box(ring: PackedVector2Array) -> Rect2:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	return box


# ------------------------------------------------------------------ the buildings

## Take away the map's roofs on posts at the entrances: HospitalExterior builds its own. Before the buildings get their numbers.
static func uncover(t: Dictionary) -> void:
	if t.has("hosp") or not t.vec.has("buildings"):
		return
	var spots := []
	for h: Dictionary in near(Vector2i(t.i, t.j)):
		for use: String in uses(h):
			if h.get(use) is Array:
				spots.append(_local(t, h, Vector2(h[use][0], h[use][1])) + _way(h[use][2]) * 5.0)
	if spots.is_empty():
		return
	t.vec.buildings = t.vec.buildings.filter(func(b):
		if not String(b.c) in ["roof", "canopy", "carport"]:
			return true
		var ring := InteriorBuilder._ring(b)
		return ring.size() < 3 or absf(InteriorBuilder._signed_area(ring)) > 900.0 or not spots.any(func(p): return Geometry2D.is_point_in_polygon(p, ring) \
			or range(ring.size()).any(func(q): return p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])) < 11.0)))


## Put the wings of this tile's hospitals where the map has them in one. Works on a decoded tile, once.
static func prepare(t: Dictionary) -> void:
	if t.has("hosp") or t.get("open_water", false):
		return
	t["hosp"] = {}                 # wing -> number of the building
	var k := Vector2i(t.i, t.j)
	var here := on_tile(k)
	if not t.vec.has("buildings"):
		if here.is_empty():
			return
		t.vec["buildings"] = []
	var buildings: Array = t.vec.buildings
	for e: Array in here:
		var h: Dictionary = e[0]
		var bld: Dictionary = h.bld[e[1]]
		var old := McFatface._building_at(buildings, _local(t, h, Vector2(bld.at[0], bld.at[1])))
		if old < 0 and not bld.has("new") or old >= 0 and is_wing(buildings[old]):
			continue
		# Some buildings are on the map twice, whole or a part of them: the copy makes room for the second wing.
		var twin := McFatface._building_at_point(buildings, _local(t, h, Vector2(bld.at[0], bld.at[1])), old) if old >= 0 and bld.w.size() > 1 else -1
		if twin >= 0 and (is_wing(buildings[twin]) or not _lies_in(buildings[twin], buildings[old])):
			twin = -1
		for wi in bld.w.size():
			var b := _wing(t, h, e[1], wi)
			var instead: int = [old, twin][wi] if wi < 2 else -1
			if instead >= 0:
				buildings[instead] = b
				b["hosp"]["bi"] = instead
			else:
				b["hosp"]["bi"] = buildings.size()
				buildings.append(b)
			t.hosp[b.hosp.id] = b.hosp.bi
			McFatface._clear_plants(t, b, {})
	for h: Dictionary in near(k, 420.0):
		for pad: Array in h.get("pads", []) + ([h.sign] if h.get("sign") is Array else []):
			var c := _local(t, h, Vector2(pad[0], pad[1]))
			if Rect2(0, 0, TILE, TILE).has_point(c) and t.has("lc"):
				McFatface._clear_plants(t, {"o": [c.x - 1.0, c.y - 1.0, c.x + 1.0, c.y - 1.0, c.x + 1.0, c.y + 1.0, c.x - 1.0, c.y + 1.0]}, {})
		for r: Array in h.get("ramps", []):
			if int(r[3]) == t.i and int(r[4]) == t.j:
				var bi := McFatface._building_at(buildings, _local(t, h, Vector2(r[0], r[1])))
				if bi >= 0 and not is_wing(buildings[bi]) and not buildings[bi].has("g"):
					buildings[bi].t = float(buildings[bi].b) + float(r[2])
					buildings[bi].c = "parking"


static func _lies_in(b: Dictionary, other: Dictionary) -> bool:
	var ring := InteriorBuilder._ring(b)
	var both := 0.0
	for p: PackedVector2Array in Geometry2D.intersect_polygons(ring, InteriorBuilder._ring(other)):
		both += absf(InteriorBuilder._signed_area(p))
	return both > 0.85 * absf(InteriorBuilder._signed_area(ring))


static func _wing(t: Dictionary, h: Dictionary, bi: int, wi: int) -> Dictionary:
	var bld: Dictionary = h.bld[bi]
	var w: Dictionary = bld.w[wi]
	var ring := _outline(t, h, w)
	var o := []
	var low := INF
	for p in ring:
		o.append_array([p.x, p.y])
		low = minf(low, MapTileBuilder.height_at(t, p.x, p.y))
	var z: float = w.z
	var hosp := {"h": h, "id": "%s_%d_%d" % [h.key, bi, wi], "w": w, "main": int(bld.main), "name": String(bld.n) if String(bld.n) != "" else String(h.n),
		"dir": _way(w.d), "z": z, "use": w.use, "links": [], "tower": int(w.f) >= 5}
	var turn := InteriorBuilder._signed_area(ring) > 0.0
	for l: Dictionary in w.links:
		var hit := _on_wall(w.o, l.at)
		var q: int = hit[0]
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var e := (b - a).normalized()
		var wide: float = minf(l.w, a.distance_to(b) - 0.3)
		var s := clampf(float(hit[1]) - wide * 0.5, 0.15, maxf(a.distance_to(b) - wide - 0.15, 0.15))
		var to: Dictionary = h.bld[l.to[0]]
		hosp.links.append({"q": q, "s": s, "w": wide, "e": e, "in": Vector2(-e.y, e.x) if turn else Vector2(e.y, -e.x), "c": a + e * (s + wide * 0.5), "k": l.k, "n": l.n,
			"first": l.first, "to": "%s_%d_%d" % [h.key, l.to[0], l.to[1]], "tile": Vector2i(int(to.tile[0]), int(to.tile[1]))})
	if h.set == Airports.SET:
		hosp.links.append_array(Airports.gate_links(h, bi, wi, ring, Vector2i(t.i, t.j)))
	var out := {"o": o, "i": [], "c": class_of(h, bld), "b": minf(low, z) - 0.4, "t": z + float(w.h), "r": McFatface._flat_roof(ring), "hosp": hosp}
	if int(w.get("up", 0)) > 0:
		out.b = z - 0.26                   # it stands on the floor below (Hotels)
	if int(w.get("g", 0)) == 1:
		_pitch(out, ring, float(w.f) * float(w.s))
		if h.set in [Firehouse.SET, Airports.SET]:
			Firehouse.pitch(out, t)
	return out


## A pitched roof over a wing that is nearly a rectangle, as the map's houses have them.
static func _pitch(b: Dictionary, ring: PackedVector2Array, high: float) -> void:
	var along: Vector2 = b.hosp.dir
	var across := Vector2(-along.y, along.x)
	var lo := Vector2(INF, INF)
	var up := -lo
	for p in ring:
		var q := Vector2(p.dot(along), p.dot(across))
		lo = lo.min(q)
		up = up.max(q)
	b["g"] = []
	for q: Vector2 in [lo, Vector2(up.x, lo.y), up, Vector2(lo.x, up.y), lo]:
		var p := along * q.x + across * q.y
		b.g.append_array([p.x, p.y])
	var narrow := minf(up.x - lo.x, up.y - lo.y)
	b["e"] = float(b.hosp.z) + high + 0.12
	b.t = float(b.e) + clampf(narrow * 0.21, 1.0, 3.4)
	b.erase("r")


## Nobody else has their name on these: the hospital's own is on them.
static func rename(buildings: Array, listings: Dictionary) -> void:
	for bi in buildings.size():
		if is_wing(buildings[bi]):
			listings[bi] = []


## Storeys of a wing, for Facade.storeys. The walls may go on above the ceiling.
static func storeys(b: Dictionary, avail: float) -> Array:
	if Justice.is_block(b):
		return Justice.storeys(b, avail)
	var n := int(b.hosp.w.f)
	return [n, storey(b) if n > 1 else minf(avail, storey(b))]


static func _windows(b: Dictionary, plan: Dictionary) -> Array:
	var look_ := look(b)
	var out := []
	for q in b.o.size() / 2:
		out.append([look_[3], look_[3]])
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") in ["main", "er"]:
			# All glass if it is no longer than an entrance.
			var o := Vector2(b.o[d.q * 2], b.o[d.q * 2 + 1])
			var next: int = (int(d.q) + 1) % out.size()
			out[d.q][0] = Facade.SHOP if o.distance_to(Vector2(b.o[next * 2], b.o[next * 2 + 1])) < 14.0 else Facade.FRONT
	return out


## How far a point of the tile is from a wing: 0 inside.
static func away(b: Dictionary, p: Vector2) -> float:
	var o: Array = b.o
	var ring := PackedVector2Array()
	for q in range(0, o.size(), 2):
		ring.append(Vector2(o[q], o[q + 1]))
	if Geometry2D.is_point_in_polygon(p, ring):
		return 0.0
	var out := INF
	for q in ring.size():
		out = minf(out, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
	return out


# ------------------------------------------------------------------ ways in

## Doors of a wing: the main and the emergency entrance where they are, else a side door where there is
## room for one. A wing with other wings on all sides has none: then the plan is of an opening ("inner").
static func plan_doors(b: Dictionary, t: Dictionary, grid: Dictionary, ring: PackedVector2Array, area: float, occ: Dictionary, bi: int) -> Dictionary:
	var hosp: Dictionary = b.hosp
	var fl: float = hosp.z
	var out := []
	for use: String in hosp.use:
		if use in ["bays", "back"]:
			continue
		var q: int = hosp.use[use][0]
		var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
		var mid: float = hosp.use[use][1]
		for x: float in ([-1.7, 1.7] if seg > 8.0 and SETS[hosp.h.set].has("pairs") and (hosp.h.set != Airports.SET or hosp.h.k == "t" and use == "main") else [0.0]):
			var s := clampf(clampf(mid, 2.6, maxf(seg - 2.6, 2.6)) + x - InteriorBuilder.DOOR_W * 0.5, 0.3, maxf(seg - 1.3, 0.3))
			var d := Justice.bay(b, t, ring, area, q, mid, use) if hosp.h.set == Justice.KIND else {}
			if d.is_empty():
				d = InteriorBuilder._door_at(ring, area, q, s, fl, t)
			d["use"] = use
			if x != 0.0 and hosp.h.set != KIND:
				d["pair"] = clampf(mid, 2.6, maxf(seg - 2.6, 2.6))
				d["off"] = x
			out.append(d)
		_forecourt(out.filter(func(d): return d.use == use), fl, t, occ, bi)
	if hosp.w.has("m"):
		# (The office is one of them.)
		out = Hotels.motel_doors(b, t, ring, area)
		for d: Dictionary in out:
			if d.use == "main":
				_forecourt([d], fl, t, occ, bi)
		out.sort_custom(func(p, q): return p.use == "main" and q.use != "main")
	if hosp.w.has("e"):
		out.append_array(Firehouse.engine_doors(b, t, ring, area) if hosp.h.set != Airports.SET else Airports.hangar_doors(b, t, ring, area))
	if out.is_empty():
		var d := InteriorBuilder._best_door(t, grid, ring, area, fl, occ, bi)
		if not d.is_empty() and absf(fl - float(d.ground)) < 2.4:
			if hosp.h.set == Airports.SET:
				d = Airports.beside_gates(d, hosp.links, ring, area, fl, t)
			d["use"] = "side"
			out.append(d)
	if out.is_empty():
		var at_ground: Array = hosp.links.filter(func(l): return l.k == 0)
		if at_ground.is_empty():
			return {}
		var l: Dictionary = at_ground[0]
		var d := InteriorBuilder._door_at(ring, area, l.q, l.s, fl, t, l.w)
		d["inner"] = true
		out.append(d)
	var plan: Dictionary = out[0]
	plan["extra"] = out.slice(1)
	plan["units"] = []
	plan["links"] = hosp.links
	plan["hosp"] = hosp.h
	plan["step"] = storey(b)
	if hosp.h.set == Airports.SET:
		plan["planes"] = Airports.planes_in(b, t)
	elif hosp.w.has("e"):
		plan["engines"] = Firehouse.engines(b, out) if hosp.h.set != Military.SET else Military.parked(b, out)
	return plan


## Does a machine room, an air conditioner or a helipad stand within r of a place on the roof?
static func roof_busy(b: Dictionary, p: Vector2, r: float) -> bool:
	for ring: PackedVector2Array in b.get("hosp", {}).get("roof", []):
		if Geometry2D.is_point_in_polygon(p, ring):
			return true
		for q in ring.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])) < r:
				return true
	return false


## Where a lower wing next to it takes the ground away in front of an entrance, a level place goes over the hole: its doors get
## "court" {"c": middle at the wall, "l", "r": meters to the left and right, "deep", "low": the ground under it, "end": the
## ground where it stops, both from the floor}. HospitalExterior builds it.
static func _forecourt(doors: Array, fl: float, t: Dictionary, occ: Dictionary, bi: int) -> void:
	var c := Vector2.ZERO
	for d: Dictionary in doors:
		c += d.c / doors.size()
		# The ground of the next tile isn't known here, level() brings it up to the door.
		if not Rect2(0, 0, TILE, TILE).has_point(d.c - d["in"]):
			d.ground = fl - 0.16
			d["level"] = true
	if doors.is_empty() or doors.all(func(d): return fl - float(d.ground) < 0.9):
		return
	var out: Vector2 = -(doors[0]["in"] as Vector2)
	var right := Vector2(out.y, -out.x)                # as in HospitalExterior
	var need := 0.8
	for d: Dictionary in doors:
		need = maxf(need, absf((d.c - c).dot(right)) + 0.8)
	var low := 0.0
	var deep := 0.0
	var end := 0.0
	for m in range(1, 23):
		var least := INF
		for x: float in [-need, 0.0, need]:
			var p := c + right * x + out * m
			if InteriorBuilder._inside_other(occ, p, bi):
				return
			var g := -0.16
			if Rect2(0, 0, TILE, TILE).has_point(p):
				g = MapTileBuilder.height_at(t, p.x, p.y) - fl
			least = minf(least, g)
		low = minf(low, least)
		if m >= 3 and least > -0.75:
			deep = m
			end = least
			break
	if deep == 0.0:
		return
	var wide := [need, need]
	for side in 2:
		while wide[side] < 6.4:
			var x: float = (wide[side] + 0.5) * (1.0 if side == 1 else -1.0)
			if range(1, int(deep) + 1).any(func(m): return InteriorBuilder._inside_other(occ, c + right * x + out * m, bi)):
				break
			wide[side] += 0.4
	var court := {"c": c, "l": wide[0], "r": wide[1], "deep": deep, "low": low - 0.8, "end": end}
	for d: Dictionary in doors:
		d["court"] = court
		d["level"] = true          # Facade.plan moves doors a little, the ground stays as it is here
		d.ground = fl - 0.04


## Pieces of a wall (Facade.pieces) without the openings to other wings. from, to: storeys the pieces are of.
static func open_links(pieces: Array, plan: Dictionary, q: int, floor0: float) -> Array:
	for l: Dictionary in plan.get("links", []):
		if l.q != q:
			continue
		for k in range(l.k, l.k + l.n):
			var z := floor0 + k * step(plan)
			var out := []
			if l.has("gate"):
				pieces = _no_windows(pieces, gate_bays(plan.facade.walls[q], l), z, z + step(plan))
			for pc: Array in pieces:
				var x0 := maxf(pc[0], l.s)
				var x1 := minf(pc[1], l.s + l.w)
				var z0 := maxf(pc[2], z)
				var z1 := minf(pc[3], z + LINK_H)
				if x1 - x0 < 0.005 or z1 - z0 < 0.005:
					out.append(pc)
					continue
				for r: Array in [[pc[0], x0, pc[2], pc[3]], [x1, pc[1], pc[2], pc[3]], [x0, x1, pc[2], z0], [x0, x1, z1, pc[3]]]:
					if r[1] - r[0] > 0.005 and r[3] - r[2] > 0.005:
						out.append(r + [pc[4]])
			pieces = out
	return pieces


## The stretch of a wall whose windows make room for the way to a jet bridge (Airports.gate_links): [from, to].
static func gate_bays(w: Dictionary, l: Dictionary) -> Array:
	if int(w.n) == 0 or Facade.runs(w):
		return [0.0, 0.0]
	var bw: float = w.bw
	return [Facade.MARGIN + floorf((float(l.s) - Facade.MARGIN) / bw + 0.001) * bw, Facade.MARGIN + ceilf((float(l.s) + float(l.w) - Facade.MARGIN) / bw - 0.001) * bw]


static func _no_windows(pieces: Array, bays: Array, z0: float, z1: float) -> Array:
	if bays[1] - bays[0] < 0.01:
		return pieces
	var out := []
	for pc: Array in pieces:
		var x0 := maxf(pc[0], bays[0])
		var x1 := minf(pc[1], bays[1])
		var y0 := maxf(pc[2], z0)
		var y1 := minf(pc[3], z1)
		if not pc[4] or x1 - x0 < 0.005 or y1 - y0 < 0.005:
			out.append(pc)
			continue
		for r: Array in [[pc[0], x0, pc[2], pc[3], true], [x1, pc[1], pc[2], pc[3], true], [x0, x1, pc[2], y0, true], [x0, x1, y0, y1, false], [x0, x1, y1, pc[3], true]]:
			if r[1] - r[0] > 0.005 and r[3] - r[2] > 0.005:
				out.append(r)
	return out
