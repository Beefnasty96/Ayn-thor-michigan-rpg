class_name AllMart
extends RefCounted
## The All-Mart supercenters, one wherever Michigan has a Walmart (data/allmart.json), and the Weijers,
## one wherever it has a Meijer (data/weijer.json). Both lists are written by tools/allmart.py. prepare()
## turns the building there into a store before anything is built on the tile: which way it faces, where
## its entrances are. cells() lays out the rooms, AllMartFloor the departments with everything in them
## (WeijerFloor for Weijer), AllMartExterior and WeijerExterior draw the outside and the parking lot. In
## the rest of the code both are of the kind "allmart", and so are the Speedball gas stations, whose
## differences are in Speedball.
##
## A store's plan is kept on its building as "amt":
##   "to"      the way the front faces (in the tile: u east, v south)
##   "glass"   per outside wall: is it one of the entrances?
##   "doors"   [[wall, meters along it, "in" / "garden" / "back"], ...]
##   "flip"    groceries at the other end
##   "front", "back"   where the bulk of the store begins and ends, measured along -to from its front
##   "brand"   0: All-Mart, 1: Weijer, 2: Speedball
##   "sign", "style", "seed", "bi"
## Safe on worker threads.

const NAMES := ["All-Mart", "Weijer", "Speedball"]
const TILE := McFatface.TILE
enum { GRAY, BLUE, TAN, RED_BRICK, STONE, WHITE, SB_WHITE, SB_BRICK, SB_DARK }           ## looks of the outside: All-Mart's, Weijer's, Speedball's
const HEIGHT := 7.8                ## floor to the roof
const CEILING := 5.6
const ENTRANCE := 13.0             ## width of the glass at an entrance: four bays with doors in the middle two
const SMALL_ROOMS := ["am_back", "am_cooler", "am_crew", "am_office", "am_restroom"]      ## see AllMartFurnish
const BANK := 60.0                  ## how far the banks around a store on a slope go, see level()
const FLOORS := ["am_sales", "am_stock"]                                      ## see AllMartFloor

static var _stores := {}     ## tile -> [[x, y, sign, front, cut, brand], ...]
static var _read := false
static var _pads := []           ## [[highest ground allowed, meters around the outline, x, y, x, y, ...], ...]
static var _lock := Mutex.new()


## The data of a chain, as tools/allmart.py writes it.
static func stores_of(brand: int) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % ["allmart", "weijer", "speedball"][brand]))


static func is_weijer(amt: Dictionary) -> bool:
	return amt.brand == 1


## Stores whose point is on a tile or just outside it (its building may be stored on this one).
static func stores_near(k: Vector2i) -> Array:
	_lock.lock()
	if not _read:
		_read = true
		for brand in NAMES.size():
			var data := stores_of(brand)
			_pads.append_array(data.pads)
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
				if Rect2(-200, -200, TILE + 400, TILE + 400).has_point(Vector2(s[0] - k.x * TILE, (k.y + 1) * TILE - float(s[1]))):
					out.append(s)
	return out


## The signs by the road that stand on a tile, whichever tile their store is on: like "amt", with only
## what a sign needs.
static func signs_on(k: Vector2i) -> Array:
	stores_near(k)                     # reads the files
	var out := []
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var of := k + Vector2i(di, dj)
			for s: Array in _stores.get(of, []):
				if s[2] is Array and Vector2i(floori(float(s[2][0]) / TILE), floori(float(s[2][1]) / TILE)) == k:
					var seed_ := _seed(of, Vector2(s[0] - of.x * TILE, (of.y + 1) * TILE - float(s[1])))
					out.append({"sign": _sign(s[2], Vector2(s[2][0] - k.x * TILE, (k.y + 1) * TILE - float(s[2][1]))), "seed": seed_, "brand": s[5], "style": seed_ % 3 + int(s[5]) * 3})
	return out


static func _seed(tile: Vector2i, p: Vector2) -> int:
	return absi(hash([tile.x, tile.y, roundi(p.x), roundi(p.y)]))


static func _sign(s: Array, at: Vector2) -> Dictionary:
	return {"at": at, "dir": Vector2.from_angle(-deg_to_rad(float(s[2]))), "tall": int(s[3]) == 1}


## Take down the ground that would come through a store's floor: some stores are newer than the elevation
## data, which still has the hill that was dug away for them, and some stand on the edge of two tiles.
## Before anything is drawn on it. See AllMartTest for how "pads" in the data are found.
## A pad with less than 0 meters around it is for a store on a slope: level ground, filled up where it is
## lower, with banks on all sides.
static func level(t: Dictionary) -> void:
	if t.has("amt") or t.get("open_water", false):
		return
	stores_near(Vector2i(t.i, t.j))                     # reads the file
	var side: float = t.s
	var w: int = int(t.n) + 1
	for pad: Array in _pads:
		var ring := PackedVector2Array()
		for q in range(2, pad.size(), 2):
			ring.append(McFatface._local(t, pad[q], pad[q + 1]))
		var box := Rect2(ring[0], Vector2.ZERO)
		for p in ring:
			box = box.expand(p)
		var bank := BANK if pad[1] < 0.0 else 0.0
		if not box.grow(absf(pad[1]) + bank).intersects(Rect2(0, 0, TILE, TILE), true):
			continue
		var h: PackedFloat32Array = t.h
		if bank > 0.0:
			var all := box.grow(bank - pad[1])
			for r in range(maxi(0, floori(all.position.y / side)), mini(w, ceili(all.end.y / side) + 1)):
				for c in range(maxi(0, floori(all.position.x / side)), mini(w, ceili(all.end.x / side) + 1)):
					var p := Vector2(c, r) * side
					var far := 0.0
					if not Geometry2D.is_point_in_polygon(p, ring):
						far = INF
						for q in ring.size():
							far = minf(far, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
					if far < bank - pad[1]:
						var off := maxf(far + pad[1], 0.0) * 0.2
						h[r * w + c] = clampf(h[r * w + c], pad[0] - off, pad[0] + off)
			t.h = h
			continue
		for wide: PackedVector2Array in Geometry2D.offset_polygon(ring, pad[1]):
			var area := box.grow(pad[1])
			for r in range(maxi(0, floori(area.position.y / side)), mini(w, ceili(area.end.y / side) + 1)):
				for c in range(maxi(0, floori(area.position.x / side)), mini(w, ceili(area.end.x / side) + 1)):
					if h[r * w + c] > pad[0] and Geometry2D.is_point_in_polygon(Vector2(c, r) * side, wide):
						h[r * w + c] = pad[0]
		t.h = h


## The straight pieces of the lanes between a store's parking stalls: [[a, b, road], ...]. s: its line in
## the data, from stores_near().
static func lanes(t: Dictionary, s: Array) -> Array:
	var out := []
	var c := McFatface._local(t, s[0], s[1])
	var to := Vector2.from_angle(-deg_to_rad(float(s[3])))
	var side := McFatface.right_of(to)
	for r: Dictionary in t.vec.get("roads", []):
		if String(r.c) != "service" or r.has("br") or r.has("drive"):
			continue
		var o: Array = r.p
		var k := 0
		while k < o.size() - 5:
			# As far as it goes straight on.
			var a := Vector2(o[k], o[k + 1])
			var b := Vector2(o[k + 3], o[k + 4])
			var e := (b - a).normalized()
			k += 3
			while k < o.size() - 5 and (Vector2(o[k + 3], o[k + 4]) - b).normalized().dot(e) > 0.995:
				b = Vector2(o[k + 3], o[k + 4])
				k += 3
			var m := (a + b) * 0.5 - c
			if m.dot(to) > 35.0 and m.dot(to) < 230.0 and absf(m.dot(side)) < 130.0 and a.distance_to(b) > 14.0:
				out.append([a, b, r])
	return out


## The land cover has grass on some parking lots. Put asphalt under the stalls and before the doors.
static func pave(t: Dictionary) -> void:
	if t.has("amt") or t.get("open_water", false):
		return
	var all := []
	for s: Array in stores_near(Vector2i(t.i, t.j)):
		var strips := Speedball.strips(t, s) if s[5] == Speedball.BRAND else []
		for l: Array in lanes(t, s) if s[5] != Speedball.BRAND else []:
			strips.append([l[0], l[1], float(l[2].w) * 0.5 + 6.5])
		var bi := McFatface._building_at(t.vec.get("buildings", []), McFatface._local(t, s[0], s[1]))
		if bi >= 0 and not s[4] is Array:
			var ring := InteriorBuilder._ring(t.vec.buildings[bi])
			var to := Vector2.from_angle(-deg_to_rad(float(s[3])))
			var area := InteriorBuilder._signed_area(ring)
			for q in ring.size():
				var e := (ring[(q + 1) % ring.size()] - ring[q]).normalized()
				if (Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)).dot(to) > 0.9:
					strips.append([ring[q] + to * 7.0, ring[(q + 1) % ring.size()] + to * 7.0, 9.0])
		all.append_array(strips)
	pave_strips(t, all)


## Asphalt on strips of ground: [from, to, half as wide].
static func pave_strips(t: Dictionary, strips: Array) -> void:
	var m: int = t.m
	var cell := TILE / m
	var lc: PackedByteArray = t.lc
	var changed := false
	for strip: Array in strips:
		var box := Rect2(strip[0], Vector2.ZERO).expand(strip[1]).grow(strip[2])
		for r in range(maxi(0, floori(box.position.y / cell)), mini(m, ceili(box.end.y / cell))):
			for c in range(maxi(0, floori(box.position.x / cell)), mini(m, ceili(box.end.x / cell))):
				var p := Vector2(c + 0.5, r + 0.5) * cell
				var code := lc[r * m + c] & 127
				if code != GroundPaint.PAVING and code != GroundPaint.WATER and Geometry2D.get_closest_point_to_segment(p, strip[0], strip[1]).distance_to(p) < strip[2]:
					lc[r * m + c] = GroundPaint.ASPHALT | GroundPaint.NO_VEG
					changed = true
	if changed:
		t.lc = lc


# ------------------------------------------------------------------ the buildings

## Some maps have the canopies over a store's entrances as buildings of their own. They would stand before
## its doors: take them away. Before the buildings are given numbers.
static func uncover(t: Dictionary) -> void:
	if t.has("amt") or t.get("open_water", false):
		return
	Speedball.clear(t)
	McFatface.clear(t)
	var buildings: Array = t.vec.get("buildings", [])
	for s: Array in stores_near(Vector2i(t.i, t.j)):
		var bi := McFatface._building_at(buildings, McFatface._local(t, s[0], s[1])) if s[5] != Speedball.BRAND else -1
		if bi < 0:
			continue
		var wide := Geometry2D.offset_polygon(InteriorBuilder._ring(buildings[bi]), 1.0)
		var store: Dictionary = buildings[bi]
		buildings = buildings.filter(func(b):
			if is_same(b, store) or not String(b.c) in ["roof", "canopy", "carport"]:
				return true
			var ring := InteriorBuilder._ring(b)
			return ring.size() < 3 or absf(InteriorBuilder._signed_area(ring)) > 600.0 or not wide.any(func(w): return not Geometry2D.intersect_polygons(ring, w).is_empty()))
	if t.vec.has("buildings"):
		t.vec.buildings = buildings

## Turn the buildings of this tile's stores into All-Marts and Weijers. Works on a decoded tile, once.
static func prepare(t: Dictionary) -> void:
	if t.has("amt") or t.get("open_water", false):
		return
	t["amt"] = []
	var buildings: Array = t.vec.get("buildings", [])
	if buildings.is_empty():
		return
	for s: Array in stores_near(Vector2i(t.i, t.j)):
		var p := McFatface._local(t, s[0], s[1])
		var bi := McFatface._building_at(buildings, p)
		if bi < 0 or buildings[bi].has("amt"):
			continue
		if s[4] is Array:
			bi = _cut_out(t, buildings, bi, s[4])
		var sign := {}
		if s[2] is Array:
			sign = _sign(s[2], McFatface._local(t, s[2][0], s[2][1]))
		if s[5] == Speedball.BRAND:
			Speedball.make_store(t, buildings, bi, p, Vector2.from_angle(-deg_to_rad(float(s[3]))), sign)
			continue
		_make_store(t, buildings, bi, p, Vector2.from_angle(-deg_to_rad(float(s[3]))), sign, s[5])


## A store that is a part of a mall with one outline: a building of its own from here on.
static func _cut_out(t: Dictionary, buildings: Array, bi: int, cut: Array) -> int:
	var rings := []
	for part: Array in cut:
		var o := []
		for q in part.size() / 2:
			var p := McFatface._local(t, part[q * 2], part[q * 2 + 1])
			o.append_array([p.x, p.y])
		rings.append(o)
	var mall: Dictionary = buildings[bi]
	if mall.has("g"):
		mall.t = mall.e
		mall.erase("g")
		mall.erase("e")
	var store := mall.duplicate()
	mall.o = rings[1]
	mall.i = []
	mall.r = McFatface._flat_roof(InteriorBuilder._ring(mall))
	store.o = rings[0]
	buildings.append(store)
	return buildings.size() - 1


static func _make_store(t: Dictionary, buildings: Array, bi: int, p: Vector2, front: Vector2, sign: Dictionary, brand: int) -> void:
	var b: Dictionary = buildings[bi]
	var ring := InteriorBuilder._ring(b)
	if ring.size() < 3 or absf(InteriorBuilder._signed_area(ring)) < 1500.0:
		return
	var seed_ := _seed(Vector2i(t.i, t.j), p)
	b.c = "supermarket"
	b.erase("g")
	b.erase("e")
	b.i = []
	b.r = McFatface._flat_roof(ring)
	b.t = InteriorBuilder.floor_level(ring, t) + HEIGHT
	# Square with the walls.
	var fr := InteriorBuilder.Frame.new(ring)
	var to := fr.ex
	for d: Vector2 in [fr.ex, -fr.ex, fr.ey, -fr.ey]:
		if d.dot(front) > to.dot(front):
			to = d
	var amt := {"to": to, "sign": sign, "seed": seed_, "brand": brand, "style": seed_ % 3 + brand * 3, "bi": bi, "at": p, "flip": seed_ / 3 % 2 == 1, "glass": [], "doors": []}
	b["amt"] = amt
	t.amt.append(amt)
	_measure(amt, ring)
	_split(b, ring, b.get("mcf", {}))
	McFatface._clear_plants(t, b, sign)


## Where the bulk of the store begins and ends: porches and loading docks stick out of it.
static func _measure(amt: Dictionary, ring: PackedVector2Array) -> void:
	var to: Vector2 = amt.to
	var ext := McFatface.extent(ring, to)
	var side := McFatface.right_of(to)
	var width: float = ext[1][1] - ext[1][0]
	var ends := [0.0, float(ext[0][1]) - float(ext[0][0])]
	var full := []
	var p := 0.5
	while p < ends[1]:
		var line := to * (float(ext[0][1]) - p)
		var cut := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([line + side * (float(ext[1][0]) - 1.0), line + side * (float(ext[1][1]) + 1.0)]), ring)
		var long := 0.0
		for part: PackedVector2Array in cut:
			long += part[0].distance_to(part[part.size() - 1])
		if long > width * 0.5:
			full.append(p)
		p += 0.5
	amt["front"] = 0.0 if full.is_empty() or full[0] < 1.0 else float(full[0]) - 0.5
	amt["back"] = ends[1] if full.is_empty() or full[-1] > ends[1] - 1.0 else float(full[-1]) + 0.5
	amt["deep"] = ends[1]
	amt["wide"] = width
	amt["left"] = ext[1][0]
	amt["top"] = ext[0][1]


## Doors, and corners in the front wall round the glass of the entrances.
static func _split(b: Dictionary, ring: PackedVector2Array, mcf: Dictionary) -> void:
	var amt: Dictionary = b.amt
	var to: Vector2 = amt.to
	var side := McFatface.right_of(to)
	var area := InteriorBuilder._signed_area(ring)
	var width: float = amt.wide
	var left: float = amt.left
	# The walls customers see, by their distance from the very front.
	var fronts := []
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var e := (p1 - p0).normalized()
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if out.dot(to) > 0.97 and p0.distance_to(p1) > ENTRANCE + 1.0 and float(amt.top) - p0.dot(to) < float(amt.deep) * 0.35:
			fronts.append({"q": q, "a": minf(p0.dot(side), p1.dot(side)) - left, "b": maxf(p0.dot(side), p1.dot(side)) - left, "p": float(amt.top) - p0.dot(to)})
	var want := [0.24, 0.76] if width > 62.0 else [0.5]
	var at := []                    # [wall, middle along `side` from the left]
	for f: float in want:
		var best := {}
		var best_off := INF
		for w: Dictionary in fronts:
			var x := clampf(f * width, float(w.a) + ENTRANCE * 0.5 + 0.4, float(w.b) - ENTRANCE * 0.5 - 0.4)
			var off := absf(x - f * width) + float(w.p) * 0.5
			for other: Array in at:
				off += 1000.0 if absf(x - float(other[1])) < ENTRANCE + 6.0 else 0.0
			if off < best_off:
				best_off = off
				best = {"q": w.q, "x": x}
		if not best.is_empty() and best_off < width * 0.35:
			at.append([best.q, best.x])
	var o := []
	var glass := []
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		var e := (p1 - p0) / maxf(seg, 0.001)
		var cuts := []
		for a: Array in at:
			if int(a[0]) == q:
				var s := (float(a[1]) + left - p0.dot(side)) * signf(e.dot(side))
				cuts.append(s)
		cuts.sort()
		o.append_array([p0.x, p0.y])
		glass.append(false)
		for s: float in cuts:
			var g0 := p0 + e * (s - ENTRANCE * 0.5)
			var g1 := p0 + e * (s + ENTRANCE * 0.5)
			o.append_array([g0.x, g0.y, g1.x, g1.y])
			for k in [1, 2]:
				amt.doors.append([glass.size(), Facade.MARGIN + 3.0 * (k + 0.5) - InteriorBuilder.DOOR_W * 0.5, "in"])
			glass.append(true)
			glass.append(false)
	b.o = o
	amt.glass = glass
	# One to the garden center, one for the crew at the back.
	var cut := InteriorBuilder._ring(b)
	var garden := side if bool(amt.flip) else -side       # groceries are at the other end
	var backs := []
	for e: Array in [["garden", garden, float(amt.front) + 9.0], ["back", -to, 0.0]]:
		var way: Vector2 = e[1]
		var best := {}
		var most := 3.0
		for q in cut.size():
			var p0 := cut[q]
			var p1 := cut[(q + 1) % cut.size()]
			var seg := p0.distance_to(p1)
			var d := (p1 - p0) / maxf(seg, 0.001)
			var out := Vector2(d.y, -d.x) if area > 0.0 else Vector2(-d.y, d.x)
			if out.dot(way) < 0.97:
				continue
			var s := seg * 0.5 - 0.5
			if e[0] == "garden":
				s = (float(amt.top) - float(e[2]) - p0.dot(to)) * signf(d.dot(to))
				if s < 1.0 or s > seg - 2.0:
					continue
				seg = p0.dot(way) - left + 1000.0           # the outermost one
			if e[0] == "back" and float(amt.top) - (p0 + p1).dot(to) * 0.5 < float(amt.deep) * 0.6:
				continue                                     # behind a part that sticks out in front
			if e[0] == "back":
				# The ground may be too low there, or a neighbor in the way: plan_doors() takes the first that works.
				if seg > most:
					for at_: float in [0.5, 0.2, 0.8]:
						backs.append([seg - absf(at_ - 0.5), q, seg * at_ - 0.5])
				continue
			if seg > most:
				most = seg
				best = {"q": q, "s": s}
		if not best.is_empty():
			amt.doors.append([best.q, best.s, e[0]])
	backs.sort_custom(func(x, y): return x[0] > y[0])
	for e: Array in backs:
		amt.doors.append([e[1], e[2], "back"])


## The doors of a store: [the main one with "extra" and "units"] as plan_building() wants them, or {}.
static func plan_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, fl: float, occ: Dictionary, self_bi: int) -> Dictionary:
	var out := []
	var got := {}
	for e: Array in b.amt.doors:
		if e[2] == "back" and got.has("back"):
			continue
		var d := InteriorBuilder._door_at(ring, area, e[0], e[1], fl, t)
		if InteriorBuilder._inside_other(occ, d.c - d["in"] * 0.8, self_bi) or InteriorBuilder._inside_other(occ, d.c - d["in"] * 2.0, self_bi):
			continue
		if e[2] != "in":
			if fl - float(d.ground) > 1.6:
				continue
			d["back"] = true
		d["use"] = e[2]
		got[e[2]] = true
		out.append(d)
	if out.is_empty() or out[0].has("back"):
		return {}
	var plan: Dictionary = out[0]
	plan["extra"] = out.slice(1)
	plan["units"] = []
	return plan


## Whoever is listed in these buildings: the stores themselves by their signs, and nobody is called Walmart
## or Meijer any more. A Meijer gas station is a Weijer gas station; what is named after a person stays.
static func rename(buildings: Array, listings: Dictionary) -> void:
	var old := RegEx.create_from_string("(?i)\\bwal[\\s-]?mart\\b|^meijer( #?\\s?\\d+| super ?center| store| grocery)?$")
	var meijer := RegEx.create_from_string("(?i)\\bmeijer\\b")
	var person := RegEx.create_from_string("(?i)fred|hendrik|lena|doug|heart|royce|theater|trail|library|campus|honors|broadcast")
	for bi: int in listings:
		listings[bi] = (listings[bi] as Array).filter(func(p): return old.search(String(p.n)) == null).map(func(p):
			if meijer.search(String(p.n)) == null or person.search(String(p.n)) != null:
				return p
			var o: Dictionary = p.duplicate()
			o.n = meijer.sub(String(p.n), "Weijer", true)
			return o)
	Speedball.rename(listings)
	for bi in buildings.size():
		if buildings[bi].has("amt"):
			listings[bi] = []


# ------------------------------------------------------------------ the inside

## From the front wall to the back (p) and from the groceries to the garden center (q), in meters, to
## the building's frame.
class Map:
	var a := 0                    ## the frame's axis that p runs along
	var high := false             ## p runs down it
	var from := 0.0
	var qhigh := false
	var qfrom := 0.0
	var wide := 0.0
	var front := 0.0
	var back := 0.0
	var deep := 0.0

	func _init(b: Dictionary, fr: InteriorBuilder.Frame, region: Rect2) -> void:
		var amt: Dictionary = b.amt
		var to := fr.dir_f(amt.to)
		a = 0 if absf(to.x) > 0.7 else 1
		high = to[a] > 0.0
		from = region.end[a] if high else region.position[a]
		var side := fr.dir_f(McFatface.right_of(amt.to) * (-1.0 if amt.flip else 1.0))[1 - a]       # groceries to garden...
		qhigh = side > 0.0                                                                       # ...runs the other way
		qfrom = region.end[1 - a] if qhigh else region.position[1 - a]
		wide = region.size[1 - a]
		deep = region.size[a]
		front = amt.front
		back = amt.back

	func rect(p0: float, p1: float, q0: float, q1: float) -> Rect2:
		var r := Rect2()
		r.position[a] = from - p1 if high else from + p0
		r.size[a] = p1 - p0
		r.position[1 - a] = qfrom - q1 if qhigh else qfrom + q0
		r.size[1 - a] = q1 - q0
		return r

	func point(p: float, q: float) -> Vector2:
		var o := Vector2()
		o[a] = from - p if high else from + p
		o[1 - a] = qfrom - q if qhigh else qfrom + q
		return o

	## [p, q] of a point of the frame.
	func pq(f: Vector2) -> Vector2:
		return Vector2(from - f[a] if high else f[a] - from, qfrom - f[1 - a] if qhigh else f[1 - a] - qfrom)

	## Side number (FloorPlanner.side_of) of something that faces this way: x along p, y along q.
	func facing(d: Vector2) -> int:
		var o := Vector2()
		o[a] = -d.x if high else d.x
		o[1 - a] = -d.y if qhigh else d.y
		for side in 4:
			if RoomSurvey.inward(side).dot(o) > 0.9:
				return side
		return 0


## Rooms of the store: the sales floor in front, behind it the stock room with a cooler, and the crew's
## rooms and restrooms.
static func cells(b: Dictionary, fr: InteriorBuilder.Frame, region: Rect2, unit := 0) -> Array:
	if b.amt.brand == Speedball.BRAND:
		return Speedball.cells(b, fr, region, unit)
	var m := Map.new(b, fr, region)
	var front := m.facing(Vector2(1, 0))
	var bulk := m.back - m.front
	var line := m.back - clampf(bulk * 0.17, 7.5, 15.0)
	var out := [FloorPlanner.cell(m.rect(0.0, line, 0.0, m.wide), "am_sales", front, {"unit": unit, "hub": true}),
		FloorPlanner.cell(m.rect(line, m.deep, 0.0, m.wide), "am_stock", front, {"unit": unit})]
	var add := func(role: String, q0: float, q1: float, d: float) -> void:
		out.append(FloorPlanner.cell(m.rect(line, line + d, q0, q1), role, front, {"unit": unit}))
	# Where the building is wide enough, as close as can be to where they should be.
	var ring := PackedVector2Array()
	for p in InteriorBuilder._ring(b):
		ring.append(fr.to_f(p))
	var spot := func(want: float, long: float, lo: float, hi: float) -> float:
		for k in 200:
			var q := want + (k + 1) / 2 * (1.0 if k % 2 == 0 else -1.0)
			if q < lo or q + long > hi:
				continue
			var ok := true
			for i in 7:
				ok = ok and Geometry2D.is_point_in_polygon(m.point(line + 9.0, q - 1.0 + (long + 2.0) * i / 6.0), ring) \
					and Geometry2D.is_point_in_polygon(m.point(line - 2.0, q - 1.0 + (long + 2.0) * i / 6.0), ring)
			if ok:
				return q
		return want
	var q: float = spot.call(m.wide * 0.56, 20.9, 14.0, m.wide)
	var cold: float = spot.call(m.wide * 0.10, 8.0, 0.0, q - 4.0)
	add.call("am_cooler", cold, cold + 8.0, 6.0)
	for e: Array in [["am_restroom", 4.6], ["am_restroom", 4.6], ["am_crew", 7.5], ["am_office", 4.2]]:
		add.call(e[0], q, q + float(e[1]), 6.0)
		q += float(e[1])
	return out
