class_name Mall
extends RefCounted
## Michigan's malls with their real outlines and concourses, and parodies of their real stores.
## data/malls.json comes from tools/malls.py: "brands" (see below) and "malls", each with
##   "o", "z"     its corner (EPSG:3078) and the height of the ground floor; everything else is in meters east
##                and north of the corner, local() turns it into the tile's u and v
##   "ring"       the outline; "who": per wall -1 or the number of the department store behind it;
##                "ent": per wall -1, 0 (an entrance of the mall) or 1 + the department store it leads into
##   "roof", "high", "low", "up", "edge"      the roofs over the stores and over the concourses
##   "anchors"    department stores: {"b": brand, "r": outline, "h": height, "n": floors, "esc"}
##   "rooms"      see MallBuilder; "things": what stands in the concourses, see MallFurnish; "esc", "sky", "base"
## A mall is one building with everything on it as "mall". MallBuilder makes its inside, MallExterior what is on
## its walls and roof. Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const KIND := "mall"
const TILE := McFatface.TILE
const PAD := 10.0                  ## level ground round a mall
const BANK := 45.0                 ## and how far the slopes round that go
const SLOPE := 0.2
const LOT := 190.0                 ## parking lots reach so far from a mall
const STOREY := 5.2
const BASE := 4.4                  ## the basement's floor, below the ground floor

## [wall, colour, its lowest part, colour, how high that is]
const LOOKS := {
	"limestone": [S.TRAVERTINE, Color(0.86, 0.82, 0.73), S.GRANITE, Color(0.55, 0.50, 0.46), 1.0],
	"brick_tan": [S.BRICK, Color(0.76, 0.63, 0.48), S.CMU_SPLIT, Color(0.62, 0.55, 0.46), 0.9],
	"brick_brown": [S.BRICK_IRONSPOT, Color(0.50, 0.37, 0.29), S.CMU_SPLIT, Color(0.46, 0.38, 0.32), 0.7],
	"brick_red": [S.BRICK, Color(0.60, 0.33, 0.25), S.CMU_SPLIT, Color(0.60, 0.54, 0.47), 0.9],
	"brick_white": [S.BRICK_PAINTED, Color(0.86, 0.85, 0.81), S.BRICK_PAINTED, Color(0.62, 0.60, 0.56), 0.9],
	"stucco_white": [S.STUCCO_JOINTS, Color(0.87, 0.86, 0.82), S.CMU_SPLIT, Color(0.58, 0.56, 0.53), 0.9],
	"stucco_blue": [S.STUCCO_JOINTS, Color(0.55, 0.63, 0.70), S.LEDGESTONE, Color(0.52, 0.47, 0.41), 1.4],
	"concrete": [S.CONCRETE_RIBBED, Color(0.72, 0.69, 0.63), S.CONCRETE_PANEL, Color(0.58, 0.55, 0.50), 0.9],
	"stone": [S.STUCCO_JOINTS, Color(0.80, 0.75, 0.66), S.LEDGESTONE, Color(0.55, 0.49, 0.42), 1.8],
}
## Department stores and big boxes, by the kind of look their real counterparts have.
const ANCHORS := {
	"JCNickel": [S.BRICK, Color(0.70, 0.56, 0.42)], "Messy's": [S.STUCCO_JOINTS, Color(0.84, 0.81, 0.75)], "Tears": [S.CONCRETE_PANEL, Color(0.80, 0.78, 0.73)],
	"Bonkers": [S.BRICK, Color(0.66, 0.50, 0.40)], "Arson's": [S.BRICK, Color(0.55, 0.32, 0.26)], "Elder-Beerbelly": [S.BRICK, Color(0.72, 0.62, 0.52)],
	"Von Less": [S.BRICK_ROMAN, Color(0.66, 0.42, 0.32)], "Nerdstrom": [S.TRAVERTINE, Color(0.88, 0.85, 0.78)], "Needless Markup": [S.TRAVERTINE, Color(0.90, 0.86, 0.78)],
	"Sacks Fifth Avenue": [S.GRANITE, Color(0.72, 0.68, 0.64)], "Lard & Tailor": [S.BRICK_PAINTED, Color(0.90, 0.88, 0.83)], "Coals": [S.BRICK, Color(0.66, 0.46, 0.36)],
	"Off Target": [S.CMU_SPLIT, Color(0.76, 0.66, 0.54)], "Blurlington": [S.STUCCO_JOINTS, Color(0.86, 0.84, 0.80)], "Marshmalls": [S.STUCCO_JOINTS, Color(0.82, 0.80, 0.76)],
	"T.J. Minn": [S.STUCCO_JOINTS, Color(0.84, 0.80, 0.72)], "Richard's Sporting Goods": [S.STUCCO_JOINTS, Color(0.80, 0.77, 0.70)], "Dunno's Sports": [S.CMU_PAINTED, Color(0.82, 0.80, 0.76)],
	"Bass Amateur Shops": [S.LOGS, Color(0.52, 0.36, 0.24)], "Worst Buy": [S.STUCCO, Color(0.16, 0.28, 0.58)], "Hobby Snobby": [S.STUCCO_JOINTS, Color(0.88, 0.86, 0.80)],
	"Barns & Nobles": [S.BRICK, Color(0.62, 0.40, 0.30)], "Schooler Books": [S.BRICK, Color(0.58, 0.36, 0.28)], "Mudson's": [S.BRICK, Color(0.60, 0.42, 0.34)],
	"Growley's": [S.BRICK, Color(0.70, 0.58, 0.46)], "Planet Fatness": [S.STUCCO, Color(0.42, 0.24, 0.56)], "Harbor Fright Tools": [S.CMU_PAINTED, Color(0.84, 0.83, 0.80)],
	"Sea Lice Aquarium": [S.STUCCO, Color(0.24, 0.50, 0.66)], "LEGGOLAND": [S.STUCCO, Color(0.86, 0.70, 0.18)], "A.M. See Theatres": [S.STUCCO_JOINTS, Color(0.62, 0.52, 0.46)],
	"Round Won Bowling & Arcade": [S.STUCCO, Color(0.30, 0.18, 0.36)], "Folly's Bargain Outlet": [S.CMU_PAINTED, Color(0.86, 0.82, 0.68)], "Shopkaput": [S.CMU_SPLIT, Color(0.74, 0.68, 0.58)],
	"M&L Sleet Supply": [S.CMU_PAINTED, Color(0.80, 0.80, 0.76)],
}

## Signs that aren't a store's: they follow the stores' and the malls' names in textures/mall_signs.
const SIGNS := ["EMPLOYEES ONLY", "RESTROOMS", "COMING SOON", "STORE CLOSING", "SPACE FOR LEASE", "PARDON OUR DUST", "THANK YOU", "FOOD COURT", "MALL DIRECTORY", "SANTA", "NO REFUNDS", "NOW HIRING", "SALE", "MENU"]

static var brands := []           ## [name, kind of store, colour of the letters, colour behind them]
static var _malls := []
static var _read := false
static var _lock := Mutex.new()


static func all() -> Array:
	_lock.lock()
	if not _read:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/malls.json"))
		brands = data.brands
		for m: Dictionary in data.malls:
			var ring := points(m.ring)
			var box := Rect2(ring[0], Vector2.ZERO)
			for p in ring:
				box = box.expand(p)
			m["box"] = Rect2(box.position + Vector2(m.o[0], m.o[1]), box.size)
			m["number"] = _malls.size()
			_malls.append(m)
		_read = true
	_lock.unlock()
	return _malls


## The number of a sign in textures/mall_signs: stores first, then the malls, then SIGNS.
static func sign_of(text: String) -> int:
	return brands.size() + _malls.size() + SIGNS.find(text)


static func points(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in a:
		out.append(Vector2(p[0], p[1]))
	return out


## The malls that lie on a tile, with `grow` meters round them.
static func near(k: Vector2i, grow := 0.0) -> Array:
	var tile := Rect2(k.x * TILE, k.y * TILE, TILE, TILE)
	return all().filter(func(m): return (m.box as Rect2).grow(grow).intersects(tile))


## The tile a mall belongs to.
static func tile_of(m: Dictionary) -> Vector2i:
	return Vector2i(floori(float(m.at[0]) / TILE), floori(float(m.at[1]) / TILE))


## From a mall's coordinates to a tile's.
static func shift(m: Dictionary, k: Vector2i) -> Vector2:
	return Vector2(float(m.o[0]) - k.x * TILE, (k.y + 1) * TILE - float(m.o[1]))


static func local(m: Dictionary, k: Vector2i, a: Array) -> PackedVector2Array:
	var o := shift(m, k)
	var out := PackedVector2Array()
	for p: Array in a:
		out.append(Vector2(o.x + float(p[0]), o.y - float(p[1])))
	return out


## Meters from a point to an outline, 0 inside.
static func away(p: Vector2, ring: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, ring):
		return 0.0
	var far := INF
	for q in ring.size():
		far = minf(far, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()])))
	return sqrt(far)


# ------------------------------------------------------------------ the ground

## Level ground for the malls on a tile, with slopes round it, and asphalt instead of grass and trees.
static func level(t: Dictionary) -> void:
	if t.has("malls") or t.has("mall_ground") or t.get("open_water", false):
		return
	t["mall_ground"] = true
	var k := Vector2i(t.i, t.j)
	var side: float = t.s
	var w: int = int(t.n) + 1
	for m: Dictionary in near(k, PAD + BANK):
		var ring := local(m, k, m.ring)
		var box := Rect2(ring[0], Vector2.ZERO)
		for p in ring:
			box = box.expand(p)
		var z: float = float(m.z) - 0.14
		var h: PackedFloat32Array = t.h
		var all_ := box.grow(PAD + BANK)
		for r in range(maxi(0, floori(all_.position.y / side)), mini(w, ceili(all_.end.y / side) + 1)):
			for c in range(maxi(0, floori(all_.position.x / side)), mini(w, ceili(all_.end.x / side) + 1)):
				var far := away(Vector2(c, r) * side, ring)
				if far < PAD + BANK:
					var off := maxf(far - PAD, 0.0) * SLOPE
					h[r * w + c] = clampf(h[r * w + c], z - off, z + off)
		t.h = h
		var n: int = t.m
		var cell := TILE / n
		var lc: PackedByteArray = t.lc
		for r in range(maxi(0, floori(box.position.y / cell) - 1), mini(n, ceili(box.end.y / cell) + 1)):
			for c in range(maxi(0, floori(box.position.x / cell) - 1), mini(n, ceili(box.end.x / cell) + 1)):
				if lc[r * n + c] & 127 != GroundPaint.WATER and away(Vector2(c + 0.5, r + 0.5) * cell, ring) < 5.0:
					lc[r * n + c] = GroundPaint.ASPHALT | GroundPaint.NO_VEG
		t.lc = lc


## The lanes of a mall's parking lots on a tile, straight pieces of them: [from, to, road].
static func lanes(t: Dictionary, m: Dictionary) -> Array:
	var out := []
	var ring := local(m, Vector2i(t.i, t.j), m.ring)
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
			var far := away((a + b) * 0.5, ring)
			if far > 9.0 and far < LOT and a.distance_to(b) > 16.0:
				out.append([a, b, r])
	return out


## Asphalt under the parking lots.
static func pave(t: Dictionary) -> void:
	if t.has("malls") or t.get("open_water", false):
		return
	var strips := []
	for m: Dictionary in near(Vector2i(t.i, t.j), LOT):
		for l: Array in lanes(t, m):
			strips.append([l[0], l[1], float(l[2].w) * 0.5 + 6.5])
	if not strips.is_empty():
		AllMart.pave_strips(t, strips)


## The ground in front of the entrances, where no fence may stand.
static func doorsteps(t: Dictionary) -> Array:
	var out := []
	var k := Vector2i(t.i, t.j)
	for m: Dictionary in near(k, 12.0):
		var ring := local(m, k, m.ring)
		var ccw := InteriorBuilder._signed_area(ring) > 0.0
		for q in ring.size():
			if int(m.ent[q]) >= 0:
				var b := ring[(q + 1) % ring.size()]
				var e := (b - ring[q]).normalized()
				var away_ := (Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)) * 11.0
				out.append(PackedVector2Array([ring[q] - e * 2.0, b + e * 2.0, b + e * 2.0 + away_, ring[q] - e * 2.0 + away_]))
	return out


# ------------------------------------------------------------------ the building

## Take the map's own buildings out from under the malls. Before the buildings are given numbers. One with
## a real All-Mart in the same outline is only marked: AllMart.prepare() cuts the store out of it first.
static func uncover(t: Dictionary) -> void:
	if t.has("malls") or t.get("open_water", false) or not t.vec.has("buildings"):
		return
	var k := Vector2i(t.i, t.j)
	for m: Dictionary in near(k, 100.0):
		var ring := local(m, k, m.ring)
		var box := Rect2(ring[0], Vector2.ZERO)
		for p in ring:
			box = box.expand(p)
		var doorsteps := []
		var ccw := InteriorBuilder._signed_area(ring) > 0.0
		for q in ring.size():
			if int(m.ent[q]) >= 0:
				var b := ring[(q + 1) % ring.size()]
				var e := (b - ring[q]).normalized()
				for f: float in [0.2, 0.5, 0.8]:
					doorsteps.append(ring[q].lerp(b, f) + (Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)) * 1.5)
		var stores := AllMart.stores_near(k).filter(func(s): return s[4] is Array).map(func(s): return McFatface._local(t, s[0], s[1]))
		t.vec.buildings = (t.vec.buildings as Array).filter(func(b):
			var o := InteriorBuilder._ring(b)
			if o.size() < 3 or not box.has_point(o[0]) and not box.grow(400.0).has_point(o[0]):
				return true
			var area := absf(InteriorBuilder._signed_area(o))
			var under := 0.0
			for part: PackedVector2Array in Geometry2D.intersect_polygons(o, ring):
				under += absf(InteriorBuilder._signed_area(part))
			if under < area * 0.45 and under < 1500.0:
				# (Canopies and footbridges in front of an entrance are solid buildings on the map.)
				return area > 1500.0 or not doorsteps.any(func(p): return Geometry2D.is_point_in_polygon(p, o))
			if stores.any(func(p): return Geometry2D.is_point_in_polygon(p, o)):
				b["mall_here"] = m.number
				return true
			return false)


## Put the malls that belong to this tile on it. After AllMart.prepare().
static func prepare(t: Dictionary) -> void:
	if t.has("malls") or t.get("open_water", false):
		return
	t["malls"] = []
	var k := Vector2i(t.i, t.j)
	var here: Array = near(k).filter(func(m): return tile_of(m) == k)
	if here.is_empty():
		return
	if not t.vec.has("buildings"):
		t.vec["buildings"] = []
	var buildings: Array = t.vec.buildings
	for m: Dictionary in here:
		var ring := local(m, k, m.ring)
		var o := []
		for p in ring:
			o.append_array([p.x, p.y])
		var roofs := []
		for part: Array in m.low:
			roofs.append_array(McFatface._flat_roof(local(m, k, part)))
		var b := {"o": o, "i": [], "c": "retail", "b": float(m.z) - 1.0, "t": float(m.z) + float(m.roof), "r": roofs, "mall": m}
		var bi := buildings.size()
		for n in buildings.size():
			if buildings[n].get("mall_here", -1) == m.number and not buildings[n].has("amt"):
				bi = n
		if bi == buildings.size():
			buildings.append(b)
		else:
			buildings[bi] = b
		t.malls.append(bi)


## Nobody else has a sign here: the stores inside have their own.
static func rename(buildings: Array, listings: Dictionary) -> void:
	for bi in buildings.size():
		if buildings[bi].has("mall"):
			listings.erase(bi)


## Doors: two in the middle of the glass of every entrance. As plan_building() wants them.
static func plan_doors(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, occ: Dictionary, self_bi: int) -> Dictionary:
	var m: Dictionary = b.mall
	var out := []
	for q in ring.size():
		if int(m.ent[q]) < 0:
			continue
		var seg := ring[q].distance_to(ring[(q + 1) % ring.size()])
		var bays := Facade.bays(Facade.SHOP, Facade.NONE, seg)
		var n: int = bays[0]
		if n < 1:
			continue
		var bw: float = bays[1]
		for k: int in ([(n - 1) / 2, (n - 1) / 2 + 1] if n > 1 else [0]):
			var d := InteriorBuilder._door_at(ring, area, q, Facade.MARGIN + (k + 0.5) * bw - InteriorBuilder.DOOR_W * 0.5, float(m.z), t)
			if InteriorBuilder._inside_other(occ, d.c - d["in"] * 1.2, self_bi):
				continue
			d["use"] = "in"
			d["ent"] = int(m.ent[q])
			if not Rect2(0, 0, TILE, TILE).has_point(d.c):
				d["ground"] = float(m.z) - 0.14           # level() made it so; this tile doesn't know
				d["level"] = true                         # Facade.plan() leaves that as it is
			out.append(d)
	if out.is_empty():
		return {}
	out.sort_custom(func(x, y): return x.ent < y.ent)
	var plan: Dictionary = out[0]
	plan["extra"] = out.slice(1)
	plan["units"] = []
	if m.has("base"):
		plan["cellar"] = {"depth": BASE}
	return plan


## Glass only at the entrances: [street level, above] for Facade.
static func windows(b: Dictionary) -> Array:
	return (b.mall.ent as Array).map(func(e): return [Facade.SHOP if int(e) >= 0 else Facade.NONE, Facade.NONE])


## Top of outside wall q, above the sea.
static func top(b: Dictionary, q: int) -> float:
	var who: int = b.mall.who[q]
	return float(b.t) if who < 0 else float(b.mall.z) + float(b.mall.anchors[who].h)


## {"wall", "base", "base_h"} of outside wall q, or of a department store's own walls.
static func finish(m: Dictionary, who: int) -> Dictionary:
	var l: Array = LOOKS.get(m.wall, LOOKS.brick_tan)
	if who < 0:
		return {"wall": S.tint(l[0], l[1]), "base": S.tint(l[2], l[3]), "base_h": l[4]}
	var a: Array = ANCHORS.get(brands[int(m.anchors[who].b)][0], [S.STUCCO_JOINTS, Color(0.82, 0.79, 0.72)])
	var c: Color = a[1]
	return {"wall": S.tint(a[0], c), "base": S.tint(S.CMU_SPLIT if a[0] != S.TRAVERTINE else S.GRANITE, c.darkened(0.22)), "base_h": 0.9}


## What stands above the main roof: [{"r": triangles, "z", "walls": [[a, b, outward, from, to, colour], ...]}].
static func above(b: Dictionary, k: Vector2i) -> Array:
	var m: Dictionary = b.mall
	var out := []
	var z: float = m.z
	var low: float = b.t
	var add := func(rings: Array, tris: Array, z1: float, col: Color, from: float) -> void:
		var walls := []
		for n in rings.size():
			var ring: PackedVector2Array = rings[n]
			var area := InteriorBuilder._signed_area(ring)
			for q in ring.size():
				var p0 := ring[q]
				var p1 := ring[(q + 1) % ring.size()]
				var e := (p1 - p0).normalized()
				walls.append([p0, p1, (Vector2(e.y, -e.x) if (area > 0.0) == (n == 0) else Vector2(-e.y, e.x)), from, z1, col])
		out.append({"r": tris, "z": z1, "walls": walls})
	if m.has("up"):
		var tris := []
		for part: Array in m.up:
			tris.append_array(McFatface._flat_roof(local(m, k, part)))
		add.call((m.edge as Array).map(func(r): return local(m, k, r)), tris, z + float(m.high), S.tint(S.METAL_PANEL, Color(0.80, 0.79, 0.76)), low - 0.05)
	var outline := local(m, k, m.ring)
	var stores := (m.anchors as Array).map(func(a): return local(m, k, a.r))
	for n in stores.size():
		var ring: PackedVector2Array = stores[n]
		var own: float = z + float(m.anchors[n].h)
		var area := InteriorBuilder._signed_area(ring)
		var walls := []
		for q in ring.size():
			var p0 := ring[q]
			var p1 := ring[(q + 1) % ring.size()]
			var e := (p1 - p0).normalized()
			var out_ := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			var mid := (p0 + p1) * 0.5
			if not Geometry2D.is_point_in_polygon(mid + out_ * 0.6, outline):
				continue                     # an outside wall
			var other := low
			var who := -1
			for i in stores.size():
				if i != n and Geometry2D.is_point_in_polygon(mid + out_ * 0.6, stores[i]):
					who = i
					other = z + float(m.anchors[i].h)
			if own > other:
				walls.append([p0, p1, out_, other - 0.05, own, finish(m, n).wall])
			elif who < 0:
				walls.append([p0, p1, -out_, own - 0.05, low, finish(m, -1).wall])
		out.append({"r": McFatface._flat_roof(ring), "z": own, "walls": walls})
	return out
