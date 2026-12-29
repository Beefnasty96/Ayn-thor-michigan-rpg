class_name Campgrounds
extends RefCounted
## Every campground of Michigan's state parks, recreation areas and state forests, site for site: data/campgrounds.json says
## where each site starts, which way it goes in and its number (tools/campgrounds.py lays them out from the DNR's open data and
## OpenStreetMap). This puts on every site what stands there: the pad, the fire ring, the table, its numbered post and, on many,
## the tent or camper of somebody who never came back. The same in every game: it hangs on the campground and the number only.
## Models: CampModels. Doors: FenceGates opens them. plan() and build() run on worker threads.

const FILE := "res://data/campgrounds.json"
const TILE := 1000.0
const PIECE := 62.5              ## a MultiMesh covers so many meters of a tile
const TOWERS := 100000            ## added to the number of a piece: what is in it stands alone, at this place in meters
const INSIDE := 1000             ## added to it: what is in it is inside a building
const CELL := 16.0               ## for what the player can search
const NUMBERS := 60.0            ## how far away the numbers on the posts are drawn
const NAMES := 260.0
const PADS := 420.0
const MOST_TILT := 0.08          ## no camper on steeper ground (rise over run), and no tent on ground a good deal steeper
const SMALL := 330.0             ## map buildings up to this size (square meters) are replaced with a model of ours

## What stands on level ground, and therefore gets some.
const HUTS := {"vault": "vault", "bath": "bath_small", "office": "office", "pavilion": "pavilion", "cabin": "cabin_log", "mini": "cabin_mini",
	"camper": "cabin_camper", "store": "store", "lodge": "cabin_log", "yurt": "yurt"}
## Their fronts are on the short side.
const NARROW := ["cabin_mini", "cabin_camper"]
const UPRIGHT := ["sign", "board", "post", "pedestal", "tap", "pump", "picket", "hitch"]
const CAMPERS := ["travel_red", "travel_teal", "fifth", "retro", "popup", "teardrop", "horse_trailer"]
## Shots go through these.
const CLOTH := ["dome_small", "dome_big", "tunnel", "tent_cabin", "tent_big", "tent_wall", "tent_flat", "canopy"]
## Names of kinds of campground, the second line of their signs.
const KINDS := ["State", "Modern", "Rustic", "Semi-Modern", "Semi-modern", "Group", "Group-Use", "Equestrian", "Walk-In", "Walk-in", "Horse", "Horsemen's", "Campground", "Organization", "Backcountry", "Hike-In", "Hike-in", "Boat-In", "Tent", "Full-Hookup", "Youth"]
const TENTS := [Color(0.80, 0.30, 0.22), Color(0.88, 0.55, 0.20), Color(0.36, 0.52, 0.34), Color(0.30, 0.46, 0.66), Color(0.58, 0.60, 0.58), Color(0.72, 0.64, 0.46), Color(0.44, 0.38, 0.52), Color(0.32, 0.56, 0.58)]
const SAND := Color(0.64, 0.56, 0.42)
const GRAVEL := Color(0.54, 0.52, 0.48)
const EARTH := Color(0.42, 0.35, 0.26)
const TAR := Color(0.30, 0.30, 0.31)
const SLAB := Color(0.62, 0.60, 0.57)

static var camps: Array = []     ## as in the file
static var _sites := {}          ## tile -> [[number of the camp, number of the site], ...]
static var _things := {}
static var _huts := {}           ## tile -> buildings
static var _read := false
static var _lock := Mutex.new()


static func load_list() -> void:
	_lock.lock()
	if not _read:
		_read = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if data is Dictionary:
			camps = data.camps
			for c in camps.size():
				var camp: Dictionary = camps[c]
				for s in (camp.sites as Array).size():
					var e: Array = camp.sites[s]
					# A site belongs to the tile that has its middle.
					var mid := Vector2(e[0], e[1]) + Vector2.from_angle(deg_to_rad(e[2])) * float(e[4]) * 0.5
					_file(_sites, mid, [c, s])
				for e: Array in camp.things:
					_file(_things, Vector2(e[1], e[2]), [c, e])
			for b: Array in data.buildings:
				_file(_huts, Vector2(b[1], b[2]), b)
	_lock.unlock()


## Campgrounds by name, for the search of AddressBook, in the same form: the nearest to `here` (world meters) first.
## Each word may be only the start of one ("inter camp"), and "state park" and the like need not be in the name.
## One stands before the sign, or at the first site if there is none.
static func find(words: PackedStringArray, here: Vector2) -> Array:
	load_list()
	var out := []
	var telling := Array(words).filter(func(w: String) -> bool: return not w in ["state", "park", "recreation", "area", "forest", "campground", "campsite", "camp", "camping"])
	if telling.is_empty():
		telling = Array(words)
	for camp: Dictionary in camps:
		var name := String(camp.n)
		var own := name.to_lower().replace("-", " ").replace("'", "").split(" ", false)
		if not telling.all(func(w: String) -> bool: return Array(own).any(func(o: String) -> bool: return o.begins_with(w.replace("'", "")))):
			continue
		var s: Array = camp.sites[0]
		var w := Vector2(s[0], s[1])
		var look := _way(s[2])
		for e: Array in camp.things:
			if e[0] == "sign":
				w = Vector2(e[1], e[2])
				look = -_way(e[3])
		var k := Vector2i((w / TILE).floor())
		out.append({"title": name, "place": "%d site%s" % [(camp.sites as Array).size(), "" if (camp.sites as Array).size() == 1 else "s"], "note": "campground", "w": w, "k": k, "at": Vector2(w.x - k.x * TILE, (k.y + 1) * TILE - w.y), "flags": AddressBook.NO_BUILDING,
			"look": look, "rank": w.distance_to(here)})
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.rank < q.rank)
	return out


static func _file(into: Dictionary, at: Vector2, what: Array) -> void:
	var k := Vector2i((at / TILE).floor())
	if not into.has(k):
		into[k] = []
	into[k].append(what)


static func _around(from: Dictionary, k: Vector2i) -> Array:
	var out := []
	for dj in range(-1, 2):
		for di in range(-1, 2):
			out.append_array(from.get(k + Vector2i(di, dj), []))
	return out


static func sites_on(k: Vector2i) -> int:
	load_list()
	return (_sites.get(k, []) as Array).size()


# ------------------------------------------------------------------ the plan of a tile

## One thing that stands on a campground.
class Item:
	var name: String
	var at: Transform3D
	var tint := Color.WHITE
	var id: String                   ## the same in every game
	var room := "campsite"
	var within := false              ## in a building: nobody sees it from afar
	var tower := false               ## so high that it is a piece of its own


## Decides what stands where on a decoded tile, levels the ground under the huts and paints the ground of the sites. Before the
## ground is drawn. From afar (`near` false) only the ground changes.
static func plan(t: Dictionary, near: bool) -> void:
	if t.has("camps") or t.get("open_water", false):
		return
	load_list()
	var k := Vector2i(t.i, t.j)
	var huts := _around(_huts, k)
	var things := _around(_things, k)
	var sites: Array = _sites.get(k, [])
	if huts.is_empty() and things.is_empty() and sites.is_empty():
		return
	var out := {"items": [], "pads": [], "keep": {}, "numbers": [], "names": [], "huts": []}
	t["camps"] = out
	var roads := Roads.new(t)
	var placed := _place_huts(t, roads, huts, things)
	_level(t, placed)
	_unpave(t, _around(_sites, k))
	if not near:
		return
	for h: Dictionary in placed:
		if Rect2(0, 0, TILE, TILE).has_point(h.p):
			var it := _put(t, out, h.model, h.p, h.front, h.id, true)
			it.at.origin.y = h.z
			out.huts.append(h.foot)
			it.room = h.room
	var occ := InteriorBuilder.building_grid(t.vec.get("buildings", []))
	for e: Array in sites:
		_site(t, out, occ, roads, camps[e[0]], camps[e[0]].sites[e[1]])
	for e: Array in things:
		var what: String = e[1][0]
		var p := McFatface._local(t, e[1][1], e[1][2])
		if HUTS.has(what) or not Rect2(0, 0, TILE, TILE).has_point(p) or _wet(t, p) or InteriorBuilder._inside_other(occ, p, -1):
			continue
		if not what in ["picket", "hitch"]:
			p = _free_spot(t, out, occ, roads, p, _way(e[1][3]), CampModels.of(what).box)
			if p == Vector2.INF:
				continue
		elif _taken(out, _corners(p, _way(e[1][3]), CampModels.of(what).box.grow(0.2))):
			continue
		var it := _put(t, out, what, p, _way(e[1][3]), "%s/%s/%d" % [what, camps[e[0]].n, hash(Vector2(e[1][1], e[1][2]))])
		if what == "sign":
			out.names.append([it.at, camps[e[0]].n])
	_paint(t, out)


## The roads and creeks of a tile, to keep things off them.
class Roads:
	const SIZE := 32.0
	const ON_FOOT := ["footway", "sidewalk", "path", "cycleway", "bridleway", "steps", "crosswalk", "pedestrian"]
	var cells := {}                  ## 32 m cell -> [[a, b, half the width], ...]

	func _init(t: Dictionary) -> void:
		for r: Dictionary in t.vec.get("roads", []):
			if r.c in ON_FOOT:
				continue
			var p: Array = r.p
			for q in range(0, p.size() - 5, 3):
				var a := Vector2(p[q], p[q + 1])
				var b := Vector2(p[q + 3], p[q + 4])
				var box := Rect2(a, Vector2.ZERO).expand(b).grow(float(r.w) * 0.5 + 12.0)
				for y in range(floori(box.position.y / SIZE), floori(box.end.y / SIZE) + 1):
					for x in range(floori(box.position.x / SIZE), floori(box.end.x / SIZE) + 1):
						var cell := Vector2i(x, y)
						if not cells.has(cell):
							cells[cell] = []
						cells[cell].append([a, b, float(r.w) * 0.5])

	## Does something with that outline stand on a road, or closer than `gap`? (Good for things up to some 20 m.)
	func touch(foot: PackedVector2Array, gap: float) -> bool:
		var mid := (foot[0] + foot[2]) * 0.5
		var reach := foot[0].distance_to(foot[2]) * 0.5
		for l: Array in cells.get(Vector2i((mid / SIZE).floor()), []):
			var close: float = l[2] + gap
			var d := mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, l[0], l[1]))
			if d < close:
				return true
			if d > close + reach:
				continue
			for q in foot.size():
				var two := Geometry2D.get_closest_points_between_segments(foot[q], foot[(q + 1) % foot.size()], l[0], l[1])
				if two[0].distance_to(two[1]) < close:
					return true
		return false


## The nearest place to `p` where a thing of that size is in nobody's way, Vector2.INF: none.
static func _free_spot(t: Dictionary, out: Dictionary, occ: Dictionary, roads: Roads, p: Vector2, front: Vector2, box: AABB) -> Vector2:
	for n in 60:
		var q := p + (Vector2.ZERO if n == 0 else Vector2.from_angle(n * 2.4) * 2.1 * sqrt(n))
		if not Rect2(2, 2, TILE - 4, TILE - 4).has_point(q) or _wet(t, q):
			continue
		var foot := _corners(q, front, box.grow(0.3))
		if Array(foot).all(func(c): return not InteriorBuilder._inside_other(occ, c, -1) and not _wet(t, c)) and not _taken(out, foot) and not roads.touch(foot, 0.4):
			return q
	return Vector2.INF


## Is something there already?
static func _taken(out: Dictionary, foot: PackedVector2Array) -> bool:
	var mid := (foot[0] + foot[2]) * 0.5
	var seen := []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for it: Array in out.keep.get(Vector2i(floori(mid.x / 8.0) + dx, floori(mid.y / 8.0) + dy), []):
				if not it in seen:
					seen.append(it)
					if not Geometry2D.intersect_polygons(foot, _ring(it)).is_empty():
						return true
	return false


static func _ring(it: Array) -> PackedVector2Array:
	var x: Vector2 = it[1] * float(it[2].x)
	var y: Vector2 = Vector2(-it[1].y, it[1].x) * float(it[2].y)
	return PackedVector2Array([it[0] - x - y, it[0] + x - y, it[0] + x + y, it[0] - x + y])


## The state doesn't pave the roads of its forest campgrounds.
static func _unpave(t: Dictionary, sites: Array) -> void:
	var starts := []
	for e: Array in sites:
		if camps[e[0]].k in ["rustic", "horse", "walk", "group"]:
			var s: Array = camps[e[0]].sites[e[1]]
			starts.append(McFatface._local(t, s[0], s[1]))
	if starts.is_empty():
		return
	var left := []                   # the other service roads near the sites: [road, its ends]
	var ends := {}                   # where unpaved roads end
	for r: Dictionary in t.vec.get("roads", []):
		if r.c != "service" or r.has("br"):
			continue
		var pts := PackedVector2Array()
		for q in range(0, (r.p as Array).size(), 3):
			pts.append(Vector2(r.p[q], r.p[q + 1]))
		var at_site := false
		for q in pts.size() - 1:
			at_site = at_site or starts.any(func(s: Vector2): return s.distance_to(Geometry2D.get_closest_point_to_segment(s, pts[q], pts[q + 1])) < float(r.w) * 0.5 + 2.0)
		var both := [Vector2i(pts[0].round()), Vector2i(pts[-1].round())]
		if at_site:
			r.c = "track"
			ends[both[0]] = true
			ends[both[1]] = true
		elif Array(pts).all(func(p: Vector2): return starts.any(func(s: Vector2): return s.distance_to(p) < 180.0)):
			left.append([r, both])
	# And what joins them on the campground.
	for _q in 4:
		for e: Array in left:
			if e[0].c == "service" and (ends.has(e[1][0]) or ends.has(e[1][1])):
				e[0].c = "track"
				ends[e[1][0]] = true
				ends[e[1][1]] = true


## Map angles turn the other way: v runs south.
static func _way(degrees: float) -> Vector2:
	return Vector2.from_angle(-deg_to_rad(degrees))


static func _wet(t: Dictionary, p: Vector2) -> bool:
	var m: int = t.m
	var c := int(p.x / TILE * m)
	var r := int(p.y / TILE * m)
	return c >= 0 and r >= 0 and c < m and r < m and (int(t.lc[r * m + c]) & 127) == GroundPaint.WATER


## Upright, its front looking along `front`.
static func _facing(front: Vector2) -> Basis:
	var z := Vector3(front.x, 0.0, front.y)
	return Basis(Vector3.UP.cross(z), Vector3.UP, z)


## Puts a model on the ground, leaning with it if it is wide.
static func _put(t: Dictionary, out: Dictionary, name: String, p: Vector2, front: Vector2, id: String, level := false) -> Item:
	var it := Item.new()
	it.name = name
	it.id = id
	var b := _facing(front)
	it.at = Transform3D(b, Vector3(p.x, MapTileBuilder.height_at(t, p.x, p.y), p.y))
	var box := CampModels.of(name).box
	if not level and not name in UPRIGHT:
		# (Somebody put blocks under the wheels of a camper.)
		it.at = _lean(t, it.at, box, 0.35 if name in CAMPERS else 1.0)
	out.items.append(it)
	_keep(out, it.at, box)
	return it


## The same place on the slope of the ground under a box. follow: how much of the slope it takes on.
static func _lean(t: Dictionary, at: Transform3D, box: AABB, follow := 1.0) -> Transform3D:
	var h := func(x: float, z: float) -> float:
		var q := at * Vector3(x, 0.0, z)
		return MapTileBuilder.height_at(t, q.x, q.z)
	var a := box.position
	var e := box.end
	var mx := (a.x + e.x) * 0.5
	var mz := (a.z + e.z) * 0.5
	var x: Vector3 = at.basis.x * box.size.x + Vector3.UP * (h.call(e.x, mz) - h.call(a.x, mz)) * follow
	var z: Vector3 = at.basis.z * box.size.z + Vector3.UP * (h.call(mx, e.z) - h.call(mx, a.z)) * follow
	var up := z.cross(x).normalized()
	x = x.normalized()
	z = x.cross(up).normalized()
	var basis := Basis(x, up, z)
	var mid: float = (h.call(a.x, mz) + h.call(e.x, mz) + h.call(mx, a.z) + h.call(mx, e.z)) * 0.25
	var middle := at * Vector3(mx, 0.0, mz)
	return Transform3D(basis, Vector3(middle.x, mid, middle.z) - basis * Vector3(mx, 0.0, mz))


## Rise over run under a box.
static func _steep(t: Dictionary, at: Transform3D, box: AABB) -> float:
	var up := _lean(t, at, box).basis.y
	return Vector2(up.x, up.z).length() / maxf(up.y, 0.1)


## No trees in and right beside this.
static func _keep(out: Dictionary, at: Transform3D, box: AABB) -> void:
	var mid := at * box.get_center()
	var x := Vector2(at.basis.x.x, at.basis.x.z).normalized()
	_keep_out(out, Vector2(mid.x, mid.z), x, Vector2(box.size.x, box.size.z) * 0.5)


static func _keep_out(out: Dictionary, mid: Vector2, x: Vector2, half: Vector2) -> void:
	var reach := half.length() + 2.5
	var it := [mid, x, half]
	for r in range(floori((mid.y - reach) / 8.0), floori((mid.y + reach) / 8.0) + 1):
		for c in range(floori((mid.x - reach) / 8.0), floori((mid.x + reach) / 8.0) + 1):
			var cell := Vector2i(c, r)
			if not out.keep.has(cell):
				out.keep[cell] = []
			out.keep[cell].append(it)


## Would a tree with a crown so wide be in the way of a campsite? keep: "keep" of the plan.
static func crowds(keep: Dictionary, p: Vector2, half: float) -> bool:
	var room := 0.6 + minf(half, 4.0) * 0.35
	for it: Array in keep.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		var d: Vector2 = p - it[0]
		var x: Vector2 = it[1]
		var h: Vector2 = it[2]
		if absf(d.dot(x)) < h.x + room and absf(d.dot(Vector2(-x.y, x.x))) < h.y + room:
			return true
	return false


# ------------------------------------------------------------------ huts

## Which model stands where: [{"model", "p", "front", "id", "room", "z"}]. Small buildings the map has there make room.
static func _place_huts(t: Dictionary, roads: Roads, huts: Array, things: Array) -> Array:
	var all := []
	for b: Array in huts:
		all.append([b[0], b[1], b[2], b[3], int(b[5]) == 1])
	for e: Array in things:
		if HUTS.has(e[1][0]):
			all.append([e[1][0], e[1][1], e[1][2], e[1][3], false])
	var buildings: Array = t.vec.get("buildings", [])
	var rings := buildings.map(func(b): return InteriorBuilder._ring(b))
	var gone := {}
	var out := []
	for b: Array in all:
		var p := McFatface._local(t, b[1], b[2])
		if not Rect2(-40, -40, TILE + 80, TILE + 80).has_point(p):
			continue
		var model: String = HUTS[b[0]]
		var front := _way(b[3])
		var most := SMALL if b[0] != "vault" else 45.0
		# The building on the map.
		var best := -1
		var best_d := 14.0 if b[4] else 6.0
		for bi in rings.size():
			var ring: PackedVector2Array = rings[bi]
			if gone.has(bi) or ring.size() < 3 or ring[0].distance_squared_to(p) > 6400.0:
				continue
			var d := 0.0
			if not Geometry2D.is_point_in_polygon(p, ring):
				d = INF
				for q in ring.size():
					d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
			if b[0] == "vault" and d < 10.0 and absf(InteriorBuilder._signed_area(ring)) < 20.0:
				# Toilets often stand in pairs on the map, each no more than a cabinet: ours has two doors.
				gone[bi] = true
				if d < best_d:
					best_d = d
					p = _fit(ring, front, false)[0]
				continue
			if d < best_d:
				best_d = d
				best = bi
		if best >= 0:
			var area := absf(InteriorBuilder._signed_area(rings[best]))
			if area > most:
				if b[0] != "vault" or best_d <= 0.0:
					continue                     # a big one stays as it is, with rooms like all buildings
			else:
				gone[best] = true
				if b[0] == "bath" and area > 130.0:
					model = "bath_large"
				var fit := _fit(rings[best], front, model in NARROW)
				p = fit[0]
				front = fit[1]
		var box := CampModels.of(model).box
		var foot := _corners(p, front, box)
		if best >= 0:
			for bi in rings.size():
				if not gone.has(bi) and rings[bi].size() >= 3 and rings[bi][0].distance_squared_to(p) < 1600.0 and absf(InteriorBuilder._signed_area(rings[bi])) < 60.0 \
						and not Geometry2D.intersect_polygons(foot, rings[bi]).is_empty():
					gone[bi] = true                  # a shed, or the same building a second time
		var free := false
		for n in 1 if best >= 0 else 50:
			# Where the map has nothing, the state's point can be on the road, or too close to something for our model.
			var q := p + (Vector2.ZERO if n == 0 else Vector2.from_angle(n * 2.4) * 1.9 * sqrt(n))
			foot = _corners(q, front, box)
			if _wet(t, q) or best < 0 and roads.touch(foot, 0.3) or out.any(func(h: Dictionary): return not Geometry2D.intersect_polygons(foot, h.foot).is_empty()):
				continue
			free = true
			for bi in rings.size():
				if free and not gone.has(bi) and rings[bi].size() >= 3 and rings[bi][0].distance_squared_to(q) < 14400.0:
					free = Geometry2D.intersect_polygons(foot, rings[bi]).is_empty()
			if free:
				p = q
				break
		if not free:
			continue
		out.append({"model": model, "p": p, "front": front, "foot": foot, "id": "%s/%d" % [model, hash(Vector2(b[1], b[2]))], "room": b[0]})
	if not gone.is_empty():
		var left := []
		for bi in buildings.size():
			if not gone.has(bi):
				left.append(buildings[bi])
		t.vec.buildings = left
	return out


static func _corners(p: Vector2, front: Vector2, box: AABB) -> PackedVector2Array:
	var x := Vector2(front.y, -front.x)           # as in _facing()
	var o := PackedVector2Array()
	for q: Vector2 in [Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.position.z), Vector2(box.end.x, box.end.z), Vector2(box.position.x, box.end.z)]:
		o.append(p + x * q.x + front * q.y)
	return o


## The middle of a footprint, and the way out of it that comes closest to `front`: square to its long side, or along it.
static func _fit(ring: PackedVector2Array, front: Vector2, narrow: bool) -> Array:
	var e := Vector2.RIGHT
	var long := 0.0
	for q in ring.size():
		var d := ring[(q + 1) % ring.size()] - ring[q]
		if d.length() > long:
			long = d.length()
			e = d / long
	var n := Vector2(-e.y, e.x)
	var lo := Vector2(INF, INF)
	var up := -lo
	for p in ring:
		var q := Vector2(p.dot(e), p.dot(n))
		lo = lo.min(q)
		up = up.max(q)
	var mid := (lo + up) * 0.5
	var size := up - lo
	var ways := [e, -e] if narrow == (size.x >= size.y) else [n, -n]
	if maxf(size.x, size.y) < minf(size.x, size.y) * 1.15:
		ways = [e, -e, n, -n]
	var best: Vector2 = ways[0]
	for w: Vector2 in ways:
		if w.dot(front) > best.dot(front):
			best = w
	return [e * mid.x + n * mid.y, best]


## Level ground under every hut, one height for those that stand side by side.
static func _level(t: Dictionary, placed: Array) -> void:
	var side: float = t.s
	var n: int = t.n
	var w := n + 1
	var h: PackedFloat32Array = t.h
	var groups := []                 # [posts of the grid, huts]
	for hut: Dictionary in placed:
		var posts := {}
		var box := Rect2(hut.foot[0], Vector2.ZERO)
		for p: Vector2 in hut.foot:
			box = box.expand(p)
		box = box.grow(0.4)
		for r in range(floori(box.position.y / side), ceili(box.end.y / side) + 1):
			for c in range(floori(box.position.x / side), ceili(box.end.x / side) + 1):
				posts[Vector2i(c, r)] = true
		var group := [posts, [hut]]
		for g: Array in groups.duplicate():
			if posts.keys().any(func(q): return g[0].has(q)):
				group[0].merge(g[0])
				group[1].append_array(g[1])
				groups.erase(g)
		groups.append(group)
	for g: Array in groups:
		var sum := 0.0
		for hut: Dictionary in g[1]:
			sum += MapTileBuilder.height_at(t, hut.p.x, hut.p.y)
		var z: float = sum / (g[1] as Array).size()
		# The edge of a tile has to fit the next one, so its posts stay: not lower than those, or the ground comes through the floor.
		var fixed := (g[0] as Dictionary).keys().filter(func(q: Vector2i): return q.x <= 0 or q.y <= 0 or q.x >= n or q.y >= n)
		if not fixed.is_empty():
			z = fixed.map(func(q: Vector2i): return h[clampi(q.y, 0, n) * w + clampi(q.x, 0, n)]).max()
		for q: Vector2i in g[0]:
			if q.x > 0 and q.y > 0 and q.x < n and q.y < n and not _wet(t, Vector2(q) * side):
				h[q.y * w + q.x] = z
		for hut: Dictionary in g[1]:
			hut["z"] = z
	t.h = h


# ------------------------------------------------------------------ a site

## The frame of a site: `a` meters to the right of its middle and `b` meters in, as seen from the road.
class Frame:
	var o: Vector2
	var f: Vector2
	var r: Vector2

	func _init(start: Vector2, into: Vector2) -> void:
		o = start
		f = into
		r = Vector2(-into.y, into.x)

	func on(a: float, b: float) -> Vector2:
		return o + r * a + f * b


static func _site(t: Dictionary, out: Dictionary, occ: Dictionary, roads: Roads, camp: Dictionary, s: Array) -> void:
	var fr := Frame.new(McFatface._local(t, s[0], s[1]), _way(s[2]))
	var wide: float = s[3]
	var deep: float = s[4]
	var mid := fr.on(0.0, deep * 0.5)
	if _wet(t, mid) or InteriorBuilder._inside_other(occ, mid, -1):
		return
	var rng := RandomNumberGenerator.new()
	var id := "%s/%d" % [camp.n, int(s[5])]
	rng.seed = hash(id)
	var kind: String = camp.k
	var in_group := kind == "group"
	var put := func(name: String, a: float, b: float, turned: float, tint := Color.WHITE) -> Item:
		var p := fr.on(a, b)
		if _wet(t, p) or InteriorBuilder._inside_other(occ, p, -1):
			return null
		var front := (-fr.f).rotated(-deg_to_rad(turned))
		var foot := _corners(p, front, CampModels.of(name).box)
		if roads.touch(foot, -0.1 if name != "post" else -0.8) or out.huts.any(func(h: PackedVector2Array): return h[0].distance_squared_to(p) < 900.0 and not Geometry2D.intersect_polygons(foot, h).is_empty()):
			return null
		if in_group and _taken(out, foot):
			return null
		var it := _put(t, out, name, p, front, "%s/%s" % [id, name])
		it.tint = tint
		return it
	var roll := rng.randf()
	if in_group:
		_group(out, fr, wide, deep, rng, put, roll)
	else:
		var pad := _pad(camp, rng)
		var pad_at := 0.0
		var left := -wide * 0.5 + 0.5
		var live := 0.0
		if pad.is_empty():
			live = 0.0
		else:
			pad_at = clampf(wide * 0.22, 1.7, 3.4) if wide > 7.0 else wide * 0.5 - 1.5
			var long := minf(deep - 0.8, 12.6 if kind != "horse" else 16.0) if kind != "rustic" else minf(deep * 0.68, 10.0)
			out.pads.append([fr.on(pad_at, -0.7), fr.on(pad_at, long), 1.65, pad[0], pad[1]])
			_keep_out(out, fr.on(pad_at, long * 0.5), fr.r, Vector2(1.7, long * 0.5))
			live = (left + pad_at - 1.9) * 0.5
		_live(t, out, fr, kind, wide, deep, rng, put, roll, live, pad_at, not pad.is_empty())
	# The number at the road.
	var post: Item = put.call("post", clampf(-wide * 0.5 + 0.7, -4.2, 0.0) if kind != "modern" else -wide * 0.5 + 0.6, 0.35, 0.0)
	if post != null:
		out.numbers.append([post.at, str(int(s[5]))])


## The ground of the parking space: [surface as in the shader of the roads, colour], or [] for none.
static func _pad(camp: Dictionary, rng: RandomNumberGenerator) -> Array:
	if camp.k == "walk":
		return []
	var words: PackedStringArray = String(camp.text).split(" ", false)
	var what := ""
	if not words.is_empty():
		what = words[rng.randi() % words.size()]
	elif camp.k in ["modern", "semi"]:
		what = "paved" if hash(camp.n) % 5 < 2 and camp.k == "modern" else "gravel"
	elif camp.k == "horse":
		what = "gravel"
	match what:
		"paved", "asphalt":
			return [MapTileBuilder.ASPHALT, TAR]
		"concrete":
			return [MapTileBuilder.CONCRETE, SLAB]
		"gravel":
			return [MapTileBuilder.DIRT, GRAVEL]
		"sand":
			return [MapTileBuilder.DIRT, SAND]
	return [MapTileBuilder.DIRT, EARTH]


static func _pick(rng: RandomNumberGenerator, shares: Dictionary) -> String:
	var sum := 0.0
	for k: String in shares:
		sum += shares[k]
	var x := rng.randf() * sum
	for k: String in shares:
		x -= shares[k]
		if x <= 0.0:
			return k
	return shares.keys()[0]


## The place to live: fire, table, and maybe somebody's camp. live: the middle of it, pad_at: of the parking space.
static func _live(t: Dictionary, out: Dictionary, fr: Frame, kind: String, wide: float, deep: float, rng: RandomNumberGenerator, put: Callable, roll: float,
		live: float, pad_at: float, has_pad: bool) -> void:
	var modern := kind in ["modern", "semi"]
	var ring_a := live - rng.randf_range(0.0, 0.5)
	var ring_b := deep * rng.randf_range(0.30, 0.36)
	var table_a := live + rng.randf_range(-0.2, 0.3)
	var table_b := deep * rng.randf_range(0.57, 0.63)
	var turned := rng.randf_range(-14.0, 14.0) + (90.0 if wide > 11.0 and rng.randf() < 0.3 else 0.0)
	var used := false
	var campers := {"modern": 0.45, "semi": 0.35, "rustic": 0.12, "horse": 0.30, "walk": 0.0}
	var tents := {"modern": 0.20, "semi": 0.25, "rustic": 0.36, "horse": 0.30, "walk": 0.40}
	if has_pad and roll < float(campers[kind]):
		var shares := {"travel_red": 0.22, "travel_teal": 0.22, "fifth": 0.14, "retro": 0.13, "popup": 0.18, "teardrop": 0.11} if modern else {"retro": 0.25, "popup": 0.40, "teardrop": 0.35}
		if kind == "horse":
			shares = {"horse_trailer": 0.75, "retro": 0.1, "travel_teal": 0.15}
		var what := _pick(rng, shares)
		var box := CampModels.of(what).box
		if box.size.x > deep - 0.6:
			what = "popup" if deep > 7.0 else "teardrop"
			box = CampModels.of(what).box
		# Backed in: the hitch towards the road, the door towards the fire.
		var b := clampf(deep * 0.5 + 0.5, box.end.x + 0.3, maxf(deep + box.position.x + 0.8, box.end.x + 0.3))
		if _steep(t, Transform3D(_facing((-fr.f).rotated(PI * 0.5)), Vector3(fr.on(pad_at, b).x, 0.0, fr.on(pad_at, b).y)), box) < MOST_TILT:
			var it: Item = put.call(what, pad_at, b, -90.0)
			if it != null:
				used = true
				it.room = "camper"
				var dull := rng.randf_range(0.86, 1.0)
				it.tint = Color(dull, dull, dull)
				# Beside the door, not in front of it.
				if what in ["travel_red", "travel_teal", "fifth"]:
					table_b = minf(table_b + 0.6, deep - 1.2)
	elif roll < float(campers[kind]) + float(tents[kind]):
		var shares := {"dome_small": 0.24, "dome_big": 0.28, "tunnel": 0.14, "tent_cabin": 0.14, "tent_big": 0.08, "tent_flat": 0.12}
		if kind == "walk":
			shares = {"dome_small": 0.5, "dome_big": 0.15, "tunnel": 0.25, "tent_flat": 0.10}
		elif kind == "horse":
			shares = {"tent_wall": 0.45, "tent_cabin": 0.25, "dome_big": 0.3}
		elif kind == "rustic":
			shares["tent_wall"] = 0.05
		var what := _pick(rng, shares)
		var box := CampModels.of(what).box
		# Room for the chairs at the fire, the table, and to walk in.
		var way_in: float = {"tent_cabin": 1.55, "tent_big": 1.65, "tent_wall": 2.3}.get(what, box.end.z)
		var walk := 1.7 if what.begins_with("tent_") and what != "tent_flat" else 0.9
		if box.size.x > wide * 0.5 + 1.6 and has_pad or ring_b + 2.7 + walk + way_in - box.position.z + 0.1 > deep:
			what = "dome_small"
			box = CampModels.of(what).box
			way_in = box.end.z
			walk = 0.9
		var a := maxf(live - 0.3, -wide * 0.5 + box.size.x * 0.5 - 0.2)
		var b := deep + box.position.z - 0.1
		table_b = minf(table_b, b - way_in - walk - 0.75)
		if _steep(t, Transform3D(_facing(-fr.f), Vector3(fr.on(a, b).x, 0.0, fr.on(a, b).y)), box) < MOST_TILT * (2.8 if what in ["dome_small", "tent_flat"] else 1.5):
			var it: Item = put.call(what, a, b, rng.randf_range(-12.0, 12.0), TENTS[rng.randi() % TENTS.size()] if what != "tent_wall" else Color.WHITE)
			if it != null:
				used = true
				it.room = "tent"
	if wide < 7.0:
		# A place in a row on a beach: hardly wider than a camper, and no fires.
		table_a = -wide * 0.5 + 0.95
		table_b = deep * 0.35
		turned = 90.0
	var ring: Item = null if wide < 7.0 else put.call("ring_fresh" if used and rng.randf() < 0.45 else "ring", ring_a, ring_b, rng.randf_range(-30.0, 30.0))
	var table: Item = put.call("table" if not modern or rng.randf() < 0.5 else "table_steel", table_a, table_b, turned)
	if modern:
		put.call("pedestal", pad_at + 2.0, deep * 0.62, 90.0) if wide > 7.0 else put.call("pedestal", wide * 0.5 - 0.15, deep - 0.5, 90.0)
	if used:
		if ring != null:
			var seats: String = ["seats_two", "seats_two", "seats_four", "seats_mess"][rng.randi() % 4]
			put.call(seats, ring_a, ring_b, rng.randf_range(-22.0, 22.0), TENTS[rng.randi() % TENTS.size()] if seats == "seats_two" else Color.WHITE)
			if rng.randf() < 0.6:
				put.call("woodpile", ring_a - 1.5, ring_b - rng.randf_range(0.4, 1.4), rng.randf_range(60.0, 120.0))
		if table != null and rng.randf() < 0.75:
			_on_table(out, table, "meal" if rng.randf() < 0.55 else "groceries")
		if rng.randf() < 0.32 and has_pad and roll < float(campers[kind]):
			put.call("supplies", live - 0.2, minf(table_b + 1.7, deep - 0.6), rng.randf_range(-15.0, 15.0))
		if rng.randf() < 0.22:
			put.call("bikes", -wide * 0.5 + 0.9, deep * 0.45, 90.0 + rng.randf_range(-15.0, 15.0))
	elif rng.randf() < 0.12:
		put.call("woodpile", ring_a - 1.4, ring_b - 0.8, rng.randf_range(60.0, 120.0))


static func _on_table(out: Dictionary, table: Item, what: String) -> void:
	var it := Item.new()
	it.name = what
	it.at = table.at
	it.id = table.id + "/" + what
	out.items.append(it)


## A site for a whole troop: a big fire, tables, a ring of tents.
static func _group(out: Dictionary, fr: Frame, wide: float, deep: float, rng: RandomNumberGenerator, put: Callable, roll: float) -> void:
	var c := deep * 0.45
	put.call("campfire", 0.0, c, rng.randf_range(0.0, 70.0))
	put.call("woodpile", -4.2, c + rng.randf_range(-1.0, 1.0), 90.0)
	var used := roll < 0.6
	for q in 3:
		var table: Item = put.call("table", (q - 1) * 3.0 + rng.randf_range(-0.3, 0.3), 2.8, rng.randf_range(-10.0, 10.0))
		if used and table != null and rng.randf() < 0.6:
			_on_table(out, table, "meal" if rng.randf() < 0.5 else "groceries")
	if not used:
		return
	if rng.randf() < 0.6:
		put.call("canopy", minf(wide * 0.5 - 1.8, 7.0), 5.5, 0.0, TENTS[rng.randi() % TENTS.size()])
	var hue: Color = TENTS[rng.randi() % TENTS.size()]
	var n := rng.randi_range(4, 7)
	for q in n:
		if rng.randf() < 0.15:
			continue
		# In an arc round the fire, all looking at it.
		var a := lerpf(-105.0, 105.0, q / float(n - 1)) + rng.randf_range(-5.0, 5.0)
		var out_ := Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a))) * Vector2(minf(wide * 0.5 - 1.5, 9.0), minf(deep - c - 1.5, 9.0))
		var it: Item = put.call(["dome_small", "dome_small", "dome_big", "tunnel", "tent_flat"][rng.randi() % 5], out_.x, c + out_.y, a, hue if rng.randf() < 0.7 else TENTS[rng.randi() % TENTS.size()])
		if it != null:
			it.id += "/%d" % q
			it.room = "tent"


## The ground of the sites: bare earth round the fires and tables, mown grass, nothing growing in tents and on pads.
static func _paint(t: Dictionary, out: Dictionary) -> void:
	var m: int = t.m
	var cell := TILE / m
	var lc: PackedByteArray = t.lc
	var over := func(mid: Vector2, x: Vector2, half: Vector2, bare: bool) -> void:
		var reach := absf(x.x) * half.x + absf(x.y) * half.y
		var reach_v := absf(x.y) * half.x + absf(x.x) * half.y
		for r in range(maxi(0, int((mid.y - reach_v) / cell)), mini(m, int((mid.y + reach_v) / cell) + 1)):
			for c in range(maxi(0, int((mid.x - reach) / cell)), mini(m, int((mid.x + reach) / cell) + 1)):
				var d := Vector2(c + 0.5, r + 0.5) * cell - mid
				if absf(d.dot(x)) > half.x or absf(d.dot(Vector2(-x.y, x.x))) > half.y:
					continue
				var what := lc[r * m + c] & 127
				if what == GroundPaint.WATER:
					continue
				if bare and not what in [GroundPaint.SAND, GroundPaint.GRAVEL, GroundPaint.ASPHALT, GroundPaint.PAVING, GroundPaint.DUNE]:
					what = GroundPaint.DIRT
				lc[r * m + c] = what | GroundPaint.NO_VEG
	for it: Item in out.items:
		if it.name in ["post", "pedestal", "meal", "groceries", "seats_two", "seats_four", "seats_mess", "woodpile", "bikes", "supplies"]:
			continue
		var box := CampModels.of(it.name).box
		var mid := it.at * box.get_center()
		var x := Vector2(it.at.basis.x.x, it.at.basis.x.z).normalized()
		var bare: bool = it.name in ["ring", "ring_fresh", "table", "table_steel", "campfire", "manure", "hitch", "picket"]
		over.call(Vector2(mid.x, mid.z), x, Vector2(box.size.x, box.size.z) * 0.5 + Vector2.ONE * (1.7 if bare else 1.3), bare)
	for p: Array in out.pads:
		over.call((p[0] + p[1]) * 0.5, (p[1] - p[0]).normalized(), Vector2(p[0].distance_to(p[1]) * 0.5, 1.9), false)
	t.lc = lc


# ------------------------------------------------------------------ from the plan to meshes

## Everything the plan of a tile has, ready for show(). `gates`: "gate_cells" of its fences, the doors go there too.
## `plan_`: what stands where, as plan() leaves it in the tile: also for others who put models of CampModels on the map (Airfields).
static func build(t: Dictionary, ground: GroundDrape, gates: Dictionary, plan_: Dictionary = t.get("camps", {})) -> Dictionary:
	if plan_.is_empty():
		return {}
	var out := {"parts": [], "far": [], "rooms": [], "solid": [], "cloth": [], "doors": [], "cells": {}, "pads": null, "texts": []}
	var batches := {}
	var drop := func(key: Array, mesh: Mesh, at: Transform3D, tint: Color) -> Array:
		if not batches.has(key):
			batches[key] = [mesh, PackedFloat32Array(), 0, null]
		var b: Array = batches[key]
		b[1].append_array([at.basis.x.x, at.basis.y.x, at.basis.z.x, at.origin.x, at.basis.x.y, at.basis.y.y, at.basis.z.y, at.origin.y, at.basis.x.z, at.basis.y.z, at.basis.z.z, at.origin.z, tint.r, tint.g, tint.b, 1.0])
		b[2] += 1
		return b
	var kits := {}
	var pieces := {}                 # what stands on each: [its simple version, lowest, highest, colours]
	for it: Item in plan_.items:
		var m := CampModels.of(it.name)
		var p := Vector2(it.at.origin.x, it.at.origin.z)
		var c := Vector2i((p / PIECE).floor())
		if it.tower:
			c = Vector2i(TOWERS + roundi(p.x), roundi(p.y))
		elif it.within:
			c.x += INSIDE
		if not pieces.has(c):
			pieces[c] = [FurnitureKit.Buf.new(), INF, -INF]
		var piece: Array = pieces[c]
		piece[1] = minf(piece[1], it.at.origin.y - 1.5)
		piece[2] = maxf(piece[2], it.at.origin.y + (6.0 if not it.tower else m.box.end.y + 1.0))
		if not it.name in CampModels.SMALL and not it.within:
			_add_far(piece[0], m, it)
		if m.main != null:
			drop.call([it.name, "main", c], m.main, it.at, it.tint)
		if m.room != null:
			out.rooms.append([m.room, it.at])
		if m.shape != null:
			(out.cloth if it.name in CLOTH else out.solid).append([m.shape, it.at])
		for q in m.doors.size():
			var d: Dictionary = m.doors[q]
			var at: Transform3D = it.at * (d.at as Transform3D)
			var b: Array = drop.call([it.name, "door%d" % q, c], d.mesh, at, it.tint)
			var latch := at * Vector3(d.size.x, 0.0, 0.0)
			var g := {"id": hash("%s/%d" % [it.id, q]), "kind": -1, "a": Vector2(at.origin.x, at.origin.z), "b": Vector2(latch.x, latch.z), "high": d.size.y, "side": 1,
				"at": at, "swing": d.swing, "roll": d.roll, "word": d.word, "index": b[2] - 1, "batch": b}
			out.doors.append(g)
			var there := Vector2i(((g.a as Vector2) / 32.0).floor())
			gates[there] = gates.get(there, []) + [g]
		for w: Array in m.words:
			_write(_kit(kits, p, NAMES), it.at * (w[0] as Vector3), -(it.at.basis * (w[1] as Vector3)), w[2], w[3], w[4], w[5])
		if not m.containers.is_empty():
			var cell := Vector2i((p / CELL).floor())
			if not out.cells.has(cell):
				out.cells[cell] = []
			out.cells[cell].append({"item": it})
	for key: Array in batches:
		var b: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = b[0]
		mm.instance_count = b[2]
		mm.buffer = b[1]
		b[3] = mm
		# (Godot measures to the middle of its box. All parts of a piece have the same box, so they change at the same moment.)
		mm.custom_aabb = _box(key[2], pieces[key[2]])
		out.parts.append([mm, key[0]])
	for c: Vector2i in pieces:
		var mesh: ArrayMesh = pieces[c][0].mesh()
		if mesh != null:
			mesh.custom_aabb = _box(c, pieces[c])
			out.far.append(mesh)
	for g: Dictionary in out.doors:
		g["mm"] = g.batch[3]
		g.erase("batch")
	var acc := MapTileBuilder.Acc.new()
	for p: Array in plan_.pads:
		var pts := PackedVector2Array([p[0], p[1]])
		var frame := MapTileBuilder._frame(pts)
		var lift := 0.015 if p[3] < MapTileBuilder.DIRT else 0.012
		var half: float = p[2] + (0.25 if p[3] >= MapTileBuilder.DIRT else 0.0)
		ground.ribbon(acc, GroundDrape.line(pts, frame[0], frame[1]), -half, half, lift, lift, lift, Color(p[4], 0.0), Vector2(roundf((lift - 0.008) / 0.002), float(p[3]) + half))
	if not acc.idx.is_empty():
		out.pads = acc.mesh()
	for e: Array in plan_.numbers:
		var at: Transform3D = e[0]
		var kit := _kit(kits, Vector2(at.origin.x, at.origin.z), NUMBERS)
		var way := -at.basis.z
		var mid := at * Vector3(0.0, 0.80, 0.082)
		kit.box(mid, way, Vector3(0.20, 0.13, 0.02), CampKit.BROWN_PAINT * 0.8, Color(CampKit.BROWN_PAINT, 0.5))
		_write(kit, mid - way * 0.0115, way, e[1], 0.088, 0.18, CampKit.BROWN_PAINT, false)
	for e: Array in plan_.names:
		var at: Transform3D = e[0]
		var kit := _kit(kits, Vector2(at.origin.x, at.origin.z), NAMES)
		var two := split_name(e[1])
		_plate(kit, at * Vector3(0.0, 1.18, 0.052), -at.basis.z, Vector2(2.82, 1.2), CampKit.BROWN_PAINT)
		_write(kit, at * Vector3(0.0, 1.32 if two[1] != "" else 1.18, 0.054), -at.basis.z, two[0], 0.27, 2.6, CampKit.BROWN_PAINT, false)
		_write(kit, at * Vector3(0.0, 0.88, 0.054), -at.basis.z, two[1], 0.14, 2.4, CampKit.BROWN_PAINT, false)
	for key: Array in kits:
		var mesh: ArrayMesh = kits[key].mesh()
		if mesh != null:
			out.texts.append([mesh, float(key[1]) + PIECE * 0.5])
	return out


static func _box(c: Vector2i, piece: Array) -> AABB:
	if c.x >= TOWERS:
		return AABB(Vector3(c.x - TOWERS - 8.0, piece[1], c.y - 8.0), Vector3(16.0, piece[2] - piece[1], 16.0))
	if c.x >= INSIDE:
		c.x -= INSIDE
	return AABB(Vector3(c.x * PIECE - 8.0, piece[1], c.y * PIECE - 8.0), Vector3(PIECE + 16.0, piece[2] - piece[1], PIECE + 16.0))


## Put the simple version of something into the mesh of its piece of the tile.
static func _add_far(into: FurnitureKit.Buf, m: CampKit.Model, it: Item) -> void:
	var from := into.v.size()
	into.v.append_array(it.at * m.far.v)
	into.n.append_array(Transform3D(it.at.basis, Vector3.ZERO) * m.far.n)
	into.uv.append_array(m.far.uv)
	if it.tint == Color.WHITE:
		into.c.append_array(m.far.c)
	else:
		for c in m.far.c:
			into.c.append(Color(c.r * it.tint.r, c.g * it.tint.g, c.b * it.tint.b, c.a))
	for q in m.far.idx:
		into.idx.append(from + q)


static func _kit(kits: Dictionary, p: Vector2, far: float) -> StreetSigns.Kit:
	var key := [Vector2i((p / PIECE).floor()), far]
	if not kits.has(key):
		kits[key] = StreetSigns.Kit.new()
	return kits[key]


## "Portage Bay State Forest Campground" -> ["Portage Bay", "State Forest Campground"].
static func split_name(n: String) -> Array:
	var words := n.split(" ", false)
	for q in range(1, words.size()):
		if words[q].trim_suffix(",").get_slice("/", 0) in KINDS:
			return [" ".join(words.slice(0, q)), " ".join(words.slice(q))]
	return [n, ""]


## White letters on something painted, read along `way`. mid: their middle, right on the paint. `plate`: with a painted
## plate behind them, of the same material (what is under it would look darker in the shade).
static func _write(kit: StreetSigns.Kit, mid: Vector3, way: Vector3, text: String, caps: float, widest: float, paint: Color, plate := true) -> void:
	if text == "":
		return
	paint.a = 0.5                        # stays readable in the shade
	var scale := caps / SignArt.CAPS
	var wide := 0.0
	for q in text.length():
		wide += SignArt.LETTERS[clampi(text.unicode_at(q) - 32, 0, 94) * 3 + 2]
	scale = minf(scale, widest / wide)
	var r := way.cross(Vector3.UP)
	if plate:
		_plate(kit, mid - way * 0.002, way, Vector2(wide * scale + caps * 0.8, SignArt.CAPS * scale * 1.5), paint)
	var x := -wide * scale * 0.5
	for q in text.length():
		var code := clampi(text.unicode_at(q) - 32, 0, 94)
		var w: float = SignArt.LETTERS[code * 3 + 2]
		if code > 0:
			var art := Rect2(SignArt.LETTERS[code * 3], SignArt.ROWS_TOP + SignArt.ROW * SignArt.LETTERS[code * 3 + 1] + SignArt.INNER.x + 2.5, w, SignArt.INNER.y - SignArt.INNER.x - 5.0)
			kit.picture(mid - way * 0.004 + r * (x + w * scale * 0.5), way, Vector2(w * scale, art.size.y * scale), art, paint)
		x += w * scale


static func _plate(kit: StreetSigns.Kit, mid: Vector3, way: Vector3, size: Vector2, paint: Color) -> void:
	paint.a = 0.5
	var r := way.cross(Vector3.UP) * size.x * 0.5
	var u := Vector3.UP * size.y * 0.5
	kit.quad(mid - r + u, mid + r + u, mid + r - u, mid - r - u, -way, paint)


# ------------------------------------------------------------------ in the scene

## Adds what build() made to the node of a tile. On the main thread.
static func show(node: Node3D, made: Dictionary, road_material: Material, sign_material: Material, name := "Campground", far := CampModels.FAR) -> void:
	if made.is_empty():
		return
	var hold := Node3D.new()
	hold.name = name
	hold.add_to_group("campgrounds")
	node.add_child(hold)
	var look := WorldAssets.camp_material()
	for part: Array in made.parts:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = part[0]
		mmi.material_override = look
		mmi.visibility_range_end = CampModels.NEAR
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.set_meta("model", part[1])
		hold.add_child(mmi)
	# The simple version is what one sees from afar, and what casts the shadows close by.
	for mesh: ArrayMesh in made.far:
		for near_ in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = look
			if near_:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				mi.visibility_range_end = CampModels.NEAR
			else:
				mi.visibility_range_begin = CampModels.NEAR
				mi.visibility_range_end = far
			hold.add_child(mi)
	for r: Array in made.rooms:
		var mi := MeshInstance3D.new()
		mi.mesh = r[0]
		mi.transform = r[1]
		mi.material_override = WorldAssets.camp_room_material()
		mi.visibility_range_end = CampModels.ROOM
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(mi)
	for e: Array in [[made.pads, PADS, road_material]] + made.texts.map(func(x): return [x[0], x[1], sign_material]):
		if e[0] != null:
			var mi := MeshInstance3D.new()
			mi.mesh = e[0]
			mi.material_override = e[2]
			mi.visibility_range_end = e[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hold.add_child(mi)
	for part: String in ["solid", "cloth"]:
		if (made[part] as Array).is_empty():
			continue
		var body := StaticBody3D.new()
		body.name = "Camp_" + part
		body.collision_layer = FenceKit.SOLID_LAYER
		body.collision_mask = 0
		if part == "cloth":
			body.add_to_group("boards")
		# One shape for each model, shared by all of them: no nodes, and little to work out for the physics.
		for s: Array in made[part]:
			PhysicsServer3D.body_add_shape(body.get_rid(), (s[0] as Shape3D).get_rid(), s[1])
		hold.add_child(body)
	for g: Dictionary in made.doors:
		g["node"] = node


## What can be searched around a place of a tile, as FurnitureStreamer has buildings: added to `into`.
static func near(into: Dictionary, made: Dictionary, k: Vector2i, node: Node3D, here: Vector2) -> void:
	var c := Vector2i((here / CELL).floor())
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for e: Dictionary in made.cells.get(c + Vector2i(dx, dy), []):
				if not e.has("bb"):
					_fill(e, k)
				into[e.key] = {"k": k, "bb": e.bb, "node": node, "containers": e.containers}


static func _fill(e: Dictionary, k: Vector2i) -> void:
	var it: Item = e.item
	var m := CampModels.of(it.name)
	e["key"] = "camp/%d_%d/%s" % [k.x, k.y, it.id]
	e["bb"] = Rect2(it.at.origin.x, it.at.origin.z, 0.0, 0.0).grow(m.box.size.length() * 0.6)
	e["containers"] = m.containers.map(func(c: Dictionary) -> Dictionary:
		var o := c.duplicate()
		o["at"] = it.at * (c.at as Transform3D)
		o["key"] = "%s/%d" % [e.key, int(c.id)]
		o["room"] = it.room
		return o)


## Where the leaf of a door is when it is `open` (0 to 1): on its hinge, or a flap rolled up.
static func door_place(g: Dictionary, open: float) -> Transform3D:
	if g.roll:
		var s := lerpf(1.0, 0.1, open)
		return g.at * Transform3D(Basis.from_scale(Vector3(1.0, s, 1.0)), Vector3(0.0, float(g.high) * (1.0 - s), 0.0))
	return g.at * Transform3D(Basis(Vector3.UP, 1.75 * open * float(g.swing)), Vector3.ZERO)
