class_name InteriorBuilder
extends RefCounted
## Doors and generated interiors, so every building can be entered.
##
## Each building gets one front door, on the wall that faces the nearest street (and is
## not far above the ground outside). The door is cut into the building's outside walls
## when the tile is built, for every building, so the doorway and its collision always
## exist. The inside (floors, rooms, inner doorways, stairs, window light) is generated
## only for buildings near the player, by WorldStreamer, from the footprint alone: the
## same building always gets the same layout.
##
## Coordinates are tile-local: u east, v south (Vector2), z up; in Godot Vector3(u, z, v).
## Everything here is safe to run on a worker thread.

const DOOR_W := 1.0
const DOOR_H := 2.15
const ROLLED := 0.24        ## what still hangs down of a door for cars that is open
const SLAB := 0.25          ## floor slab thickness
const STAIR_W := FloorPlanner.STAIR_W
const PARTITION := 0.12     ## thickness of the walls between rooms
const MAX_FLOORS := 80      ## more than any building in Michigan has
const MOST_FLOOR := 100000.0 ## m² of all floors of a building together: what is higher up is sealed off, from the 13th on

const NO_DOOR := ["roof", "carport", "silo", "storage_tank", "parking", "bunker", "tank", "transformer_tower",
	"water_tower", "stadium", "grandstand", "bridge"]
## Chains with a plan by McFatface, WeedShop or GunPawn, which may have only a part of a building.
const SHOP_PARTS := ["mcfatface", WeedShop.KIND, GunPawn.KIND, Dealer.KIND]
## Those of them that are one of the shops where shops stand in a row.
const SELLERS := [WeedShop.KIND, GunPawn.KIND, Dealer.KIND]
const NO_UV := Vector2(-1, -1)
const CEILING := Color(0.93, 0.93, 0.91, Surfaces.PAINT / 255.0)
const STEP_STONE := Color(0.62, 0.61, 0.58, Surfaces.CONCRETE_FLOOR / 255.0)
const RAIL := Color(0.25, 0.24, 0.23, Surfaces.F_METAL / 255.0)


# ------------------------------------------------------------------ doors

## Street lookup for door placement: 8 m cells that a road, path or sidewalk crosses.
static func road_grid(roads: Array) -> Dictionary:
	var grid := {}
	for r in roads:
		var c: String = r.c
		if c == "rail" or c.begins_with("water") or r.has("mcf"):
			continue
		var p: Array = r.p
		var cnt := p.size() / 3
		for q in cnt - 1:
			var a := Vector2(p[q * 3], p[q * 3 + 1])
			var b := Vector2(p[q * 3 + 3], p[q * 3 + 4])
			var n := maxi(1, int(a.distance_to(b) / 4.0))
			for k in n + 1:
				var x := a.lerp(b, float(k) / n)
				grid[Vector2i(floori(x.x / 8.0), floori(x.y / 8.0))] = true
	return grid


## Which buildings cover each 8 m cell (for "is this spot inside another building?").
static func building_grid(buildings: Array) -> Dictionary:
	var cells := {}
	var rings := []
	for bi in buildings.size():
		var ring := _ring(buildings[bi])
		rings.append(ring)
		if ring.size() < 3 or buildings[bi].has("sky"):
			continue
		var lo := Vector2(INF, INF)
		var up := Vector2(-INF, -INF)
		for p in ring:
			lo = lo.min(p)
			up = up.max(p)
		for cx in range(floori(lo.x / 8.0), floori(up.x / 8.0) + 1):
			for cy in range(floori(lo.y / 8.0), floori(up.y / 8.0) + 1):
				var key := Vector2i(cx, cy)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(bi)
	return {"cells": cells, "rings": rings, "buildings": buildings}


## True when p is inside a building other than `self_bi` (a wall shared with a neighbour).
static func _inside_other(occ: Dictionary, p: Vector2, self_bi: int) -> bool:
	if occ.is_empty():
		return false
	for bi: int in occ.cells.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		if bi != self_bi and Geometry2D.is_point_in_polygon(p, occ.rings[bi]):
			return true
	return false


## Wall top of the highest building other than `self_bi` covering p, or -INF.
static func neighbour_top(occ: Dictionary, p: Vector2, self_bi: int) -> float:
	var found := -INF
	for bi: int in occ.cells.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		if bi != self_bi and Geometry2D.is_point_in_polygon(p, occ.rings[bi]):
			var nb: Dictionary = occ.buildings[bi]
			found = maxf(found, float(nb.e) if nb.has("g") else float(nb.t))
	return found


const TOUCH := 0.3               ## buildings this close hide each other's walls


## Which parts of a wall from a to b (outward normal `out`) are hidden by the buildings against
## it: [[from, to, height it is hidden up to (-INF: open air)], ...] in meters along the wall.
static func party_spans(occ: Dictionary, a: Vector2, b: Vector2, out: Vector2, self_bi: int) -> Array:
	var length := a.distance_to(b)
	var open := [[0.0, length, -INF]]
	var any := false
	for f: float in [0.5, 0.12, 0.88, 0.3, 0.7, 0.01, 0.99]:
		any = any or neighbour_top(occ, a.lerp(b, f) + out * TOUCH, self_bi) > -INF
	if not any:
		return open
	var n := clampi(ceili(length / 0.5), 3, 80)
	var spans := []
	var before := 0.0
	for k in n + 2:
		var x := clampf((k - 0.5) / n * length, 0.01, length - 0.01)
		var top := neighbour_top(occ, a.lerp(b, x / length) + out * TOUCH, self_bi)
		if spans.is_empty():
			spans.append([0.0, length, top])
		elif absf(float(spans.back()[2]) - top) > 0.01 and spans.back()[2] != top:
			# Exactly where the neighbor begins or ends: a few centimeters off, and one looks in past the end of the wall.
			var x0 := before
			var x1 := x
			for _t in 7:
				var mid := (x0 + x1) * 0.5
				if absf(neighbour_top(occ, a.lerp(b, mid / length) + out * TOUCH, self_bi) - float(spans.back()[2])) < 0.011 \
						or neighbour_top(occ, a.lerp(b, mid / length) + out * TOUCH, self_bi) == spans.back()[2]:
					x0 = mid
				else:
					x1 = mid
			var at := x1 + 0.01 if top > float(spans.back()[2]) else x0 - 0.01
			at = clampf(at, float(spans.back()[0]), length)
			spans.back()[1] = at
			spans.append([at, length, top])
		before = x
	return spans


## Buildings that touch are often a hand's breadth apart in the map. What closes the slot between them, as both leave out their
## walls there: [[four corners, normal], ...]. `base`: how far down.
static func slot_covers(occ: Dictionary, a: Vector2, b: Vector2, out: Vector2, self_bi: int, spans: Array, base: float, wall_top: float) -> Array:
	var covers := []
	var e := (b - a).normalized()
	var inset := 0.004 * (self_bi % 5)          # the neighbor makes them too
	for q in spans.size():
		var sp: Array = spans[q]
		if sp[2] == -INF or float(sp[1]) - float(sp[0]) < 0.06:
			continue
		var top := minf(sp[2], wall_top) - inset
		var ends := []
		for side in 2:
			var x: float = sp[side] + (0.02 + inset) * (1.0 if side == 0 else -1.0)
			var p := a + e * x
			var wide := 0.0
			if neighbour_top(occ, p + out * 0.004, self_bi) == -INF:
				var x0 := 0.0
				wide = TOUCH
				for _t in 6:
					var mid := (x0 + wide) * 0.5
					if neighbour_top(occ, p + out * mid, self_bi) == -INF:
						x0 = mid
					else:
						wide = mid
			ends.append([p, p + out * (wide + 0.01 if wide > 0.0 else 0.0)])
			if wide == 0.0:
				continue
			var next: float = -INF if q + side * 2 - 1 < 0 or q + side * 2 - 1 >= spans.size() else spans[q + side * 2 - 1][2]
			var from := maxf(base, next)
			if from < top - 0.02:
				var c: Vector2 = ends[side][1]
				var way := e * (-1.0 if side == 0 else 1.0)
				covers.append([Vector3(p.x, from, p.y), Vector3(c.x, from, c.y), Vector3(c.x, top, c.y), Vector3(p.x, top, p.y), Vector3(way.x, 0, way.y)])
		if ends[0][0] != ends[0][1] or ends[1][0] != ends[1][1]:
			var c := [ends[0][0], ends[1][0], ends[1][1], ends[0][1]].map(func(p): return Vector3(p.x, top, p.y))
			covers.append(c + [Vector3.UP])
	return covers


static func _ring(b: Dictionary) -> PackedVector2Array:
	var ring := PackedVector2Array()
	var o: Array = b.o
	for q in o.size() / 2:
		var p := Vector2(o[q * 2], o[q * 2 + 1])
		if ring.is_empty() or ring[ring.size() - 1].distance_to(p) > 0.01:
			ring.append(p)
	if ring.size() > 2 and ring[0].distance_to(ring[ring.size() - 1]) < 0.01:
		ring.remove_at(ring.size() - 1)
	return ring


## The triangles of a polygon (indices). Godot gives none at all for some outlines with a sliver
## a few centimeters wide: that left floors and ceilings out. Here every outline gets its triangles.
static func triangles(poly: PackedVector2Array) -> PackedInt32Array:
	var tri := Geometry2D.triangulate_polygon(poly)
	if not tri.is_empty() or poly.size() < 3:
		return tri
	var turn := signf(_signed_area(poly))
	var left := range(poly.size())
	while left.size() >= 3:
		var best := 0
		var least := INF
		for q in left.size():
			var a := poly[left[q - 1]]
			var b := poly[left[q]]
			var c := poly[left[(q + 1) % left.size()]]
			var area := (b - a).cross(c - b) * turn
			var cost := a.distance_squared_to(c)
			if absf(area) < 1e-6:
				cost = -1.0                                 # in line with its neighbors: no triangle lost
			elif area < 0.0:
				cost += 1e8
			else:
				for o: int in left:
					var p := poly[o]
					if p != a and p != b and p != c and (b - a).cross(p - a) * turn > 0.0 and (c - b).cross(p - b) * turn > 0.0 \
							and (a - c).cross(p - c) * turn > 0.0:
						cost += 1e6
						break
			if cost < least:
				least = cost
				best = q
		if least >= 0.0:
			tri.append_array([left[best - 1], left[best], left[(best + 1) % left.size()]])
		left.remove_at(best)
	return tri


static func _signed_area(ring: PackedVector2Array) -> float:
	var a := 0.0
	for q in ring.size():
		var p := ring[q]
		var n := ring[(q + 1) % ring.size()]
		a += p.x * n.y - n.x * p.y
	return a * 0.5


## Ground floor level: just above the highest ground under the building.
static func floor_level(ring: PackedVector2Array, t: Dictionary) -> float:
	var hi := -INF
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		hi = maxf(hi, MapTileBuilder.height_at(t, p.x, p.y))
		lo = lo.min(p)
		up = up.max(p)
	for gy in 4:
		for gx in 4:
			var p := lo + (up - lo) * Vector2((gx + 0.5) / 4.0, (gy + 0.5) / 4.0)
			if Geometry2D.is_point_in_polygon(p, ring):
				hi = maxf(hi, MapTileBuilder.height_at(t, p.x, p.y))
	return hi + 0.12


## Everything about how a building is entered and used, or {} if it can't be entered.
## The dictionary is also its main door (see _door_at), plus:
##   "kind": BuildingKinds kind, "name": business / place name ("" if none),
##   "extra": more doors (strip malls: one per store), "units": [] or, for a building split
##   into side-by-side shops, [{"x0", "x1" (along the building's long axis), "kind", "name",
##   "door": 0 = main door, n = extra[n - 1]}], "bb": footprint bounds, "cellar": {"depth"} if it has
##   a basement (see Cellar).
## `listings`: places inside the building, [{"n": name, "k": category, "u": Vector2}].
static func plan_building(b: Dictionary, t: Dictionary, grid: Dictionary, listings: Array,
		occ := {}, self_bi := -1) -> Dictionary:
	if not (b.i as Array).is_empty() or String(b.c) in NO_DOOR or b.has("farm"):
		return {}
	var ring := _ring(b)
	if ring.size() < 3:
		return {}
	var area := _signed_area(ring)
	if absf(area) < 14.0:
		return {}
	var wall_top: float = b.e if b.has("g") else b.t
	var fl := floor_level(ring, t)
	if Hospital.is_wing(b):
		fl = b.hosp.z
	elif b.has("ways"):
		fl = b.ways.fl
	elif b.has("sto"):
		fl = b.sto.z
	elif b.has("mh"):
		fl = b.mh.z
	if wall_top - fl < 2.45:
		return {}
	var kind := BuildingKinds.classify(String(b.c), listings, absf(area), wall_top - float(b.b))
	var name := ""
	var best_rank := 1 << 30
	for p in listings:
		var k := BuildingKinds.of_category(String(p.k))
		if k != "" and String(p.n) != "" and BuildingKinds.rank(k) < best_rank:
			best_rank = BuildingKinds.rank(k)
			name = p.n
	if kind == "house" or kind == "garage" or kind == "shed":
		name = ""
	var store: Dictionary = b.get("mcf", {})
	var seller: bool = store.get("kind", "") in SELLERS
	var chain := [store.get("kind", "mcfatface"), McFatface.title(store)]
	if not store.is_empty() and not store.share:
		kind = chain[0]
		name = chain[1]
	elif seller:
		# What the building is without it.
		var rest := listings.filter(func(p): return not p.k in [WeedShop.LISTING, GunPawn.LISTING])
		kind = BuildingKinds.classify(String(b.c), rest, absf(area), wall_top - float(b.b))
		name = rest[0].n if not rest.is_empty() else "Corner Store"
	var plan := {}
	if Hospital.is_wing(b):
		kind = Hospital.kind_of(b)
		name = b.hosp.name
		plan = Hospital.plan_doors(b, t, grid, ring, area, occ, self_bi)
		if plan.is_empty():
			return {}
	elif b.has("amt"):
		kind = "allmart"
		name = AllMart.NAMES[b.amt.brand]
		plan = AllMart.plan_doors(b, t, ring, area, fl, occ, self_bi)
	elif b.has("mall"):
		kind = Mall.KIND
		name = b.mall.name
		plan = Mall.plan_doors(b, t, ring, area, occ, self_bi)
		if plan.is_empty():
			return {}
	elif b.has("cap"):
		kind = Capitol.KIND
		name = Capitol.NAME
		plan = Capitol.plan_doors(t, ring, area)
	elif b.has("sto"):
		kind = SelfStorage.KIND
		name = SelfStorage.title(b.sto.site.brand)
		plan = SelfStorage.plan_doors(b, t, ring)
		if plan.is_empty():
			return {}
	elif b.has("stadium"):
		kind = Stadium.KIND
		name = b.stadium.name
		plan = Stadium.plan_doors(b, t, ring, area)
	elif b.has("mh"):
		kind = "house"
		name = ""
		plan = TrailerParks.plan_doors(b, t, ring, area)
	if not plan.is_empty():
		if store.get("share", false):
			# The restaurant in its front keeps its own door.
			var other := _share_with(b, t, grid, ring, area, fl, kind, name, occ, self_bi)
			if not other.is_empty():
				plan.extra.push_front(other.extra[0])
				plan.units = other.units
	elif b.has("vv") and not b.vv.share:
		kind = "mechanic"
		name = Vulvalean.NAMES[b.vv.brand]
		plan = Vulvalean.plan_doors(b, t, ring, area, fl, occ, self_bi)
	elif store.get("kind", "") == Dealer.KIND:
		plan = Dealer.plan_doors(b, t, ring, area, fl, occ, self_bi)
	elif store.get("share", false):
		if seller:
			# In a row of shops it is one of them.
			plan = _split_units(b, t, grid, ring, area, fl, "store", listings, wall_top, occ, self_bi)
			if plan.get("units", []).any(func(u): return u.kind == chain[0] and float(u.x1) - float(u.x0) > WeedShop.WIDEST):
				plan = {}
			if not plan.is_empty() and not kind in BuildingKinds.STOREFRONT:
				kind = "store"
		if plan.is_empty():
			plan = _share_with(b, t, grid, ring, area, fl, kind, name, occ, self_bi)
		if plan.is_empty():
			kind = chain[0]
			name = chain[1]
	else:
		plan = _split_units(b, t, grid, ring, area, fl, kind, listings, wall_top, occ, self_bi)
		if plan.is_empty() and b.has("vv"):
			Vulvalean.take_over(t, self_bi, grid)
			listings.clear()
			return plan_building(b, t, grid, listings, occ, self_bi)
	var links := Skywalks.links(b, t, ring, area, self_bi) if b.has("ways") else []
	if plan.is_empty():
		plan = _best_door(t, grid, ring, area, fl, occ, self_bi, store.get("doors", []))
		if plan.is_empty() and not store.is_empty():
			plan = _best_door(t, grid, ring, area, fl, occ, self_bi)
		if plan.is_empty() and not links.is_empty():
			plan = _door_at(ring, area, links[0].q, links[0].s, fl, t, links[0].w)
			plan["inner"] = true
		if plan.is_empty():
			return {}
		plan["extra"] = []
		plan["units"] = []
		if kind in SHOP_PARTS and not store.get("share", false):
			_store_doors(plan, b, t, grid, ring, area, fl, occ, self_bi)
	if not links.is_empty():
		plan["links"] = links
	if kind == "apartment" or UPPER_KIND.get(kind, "") == "apartment" and wall_top - fl > 5.0:
		plan["apt"] = Apartments.note(b, t, ring, Facade.storeys(kind, absf(area), wall_top - fl)[0], kind == "apartment")
		if kind == "apartment":
			if not links.is_empty() or b.has("ways"):
				plan.apt["ways"] = true
			name = plan.apt.name
			Apartments.back_doors(plan, t, ring, absf(area), area, fl, occ, self_bi)
	plan["kind"] = kind
	plan["name"] = name
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(p)
		up = up.max(p)
	plan["bb"] = Rect2(lo, up - lo)
	YardDecks.choose(plan, b, t, ring, area, fl, occ, grid, self_bi)
	if not Hospital.is_wing(b) and not b.has("mall") and not b.has("cap") and not b.has("stadium") and not b.has("sto"):
		Cellar.choose(plan, b, ring, absf(area), wall_top - fl < 4.4)
	return plan


## The main door and the extra ones.
static func all_doors(plan: Dictionary) -> Array:
	if plan.is_empty():
		return []
	var out := [plan] if not plan.has("inner") else []        # (a hospital's wing between others has no door of its own)
	out.append_array(plan.get("extra", []))
	return out


## All that have a leaf: also those inside, in the corridors of a self storage place (SelfStorage.plan_doors()). The outside ones come first.
static func leaves(plan: Dictionary) -> Array:
	return all_doors(plan) + plan.inside if plan.has("inside") else all_doors(plan)


static func _street_dist(grid: Dictionary, mid: Vector2, inward: Vector2) -> float:
	for k in range(1, 23):
		var x := mid - inward * (k * 2.0)
		if grid.has(Vector2i(floori(x.x / 8.0), floori(x.y / 8.0))):
			return k * 2.0
	return 45.0


## Doors for cars ("bay") say themselves how big they are.
static func door_w(d: Dictionary) -> float:
	return d.get("w", DOOR_W)


static func door_h(d: Dictionary) -> float:
	return d.get("h", DOOR_H)


## The holes the doors make in wall q, for Facade.pieces.
static func door_gaps(doors: Array, q: int) -> Array:
	return doors.filter(func(d): return int(d.q) == q).map(func(d): return [float(d.s), door_w(d), door_h(d)])


## A door on edge q of `ring`, starting s meters from the edge's first corner.
static func _door_at(ring: PackedVector2Array, area: float, q: int, s: float, fl: float, t: Dictionary, wide := DOOR_W) -> Dictionary:
	var p0 := ring[q]
	var p1 := ring[(q + 1) % ring.size()]
	var e := (p1 - p0).normalized()
	var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
	var c := p0 + e * (s + wide * 0.5)
	var outside := c - inward * 1.0
	return {"q": q, "s": s, "a": p0 + e * s, "e": e, "in": inward, "c": c, "floor": fl,
		"ground": MapTileBuilder.height_at(t, outside.x, outside.y), "open": 0.0}


## The front door: on the wall facing the nearest street, not high above the ground outside.
## Facade.plan then moves it to fit in with the windows. only: which walls it may be in ([]: any).
static func _best_door(t: Dictionary, grid: Dictionary, ring: PackedVector2Array,
		area: float, fl: float, occ := {}, self_bi := -1, only: Array = []) -> Dictionary:
	var best := {}
	var best_score := INF
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < DOOR_W + 0.9 or (not only.is_empty() and not only[q]):
			continue
		var e := (p1 - p0) / seg
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		var mid := (p0 + p1) * 0.5
		if _inside_other(occ, mid - inward * 0.8, self_bi) or _inside_other(occ, mid - inward * 2.0, self_bi):
			continue   # a party wall: the neighbour is right behind it
		var dist := _street_dist(grid, mid, inward)
		var outside := mid - inward * 1.0
		var g := MapTileBuilder.height_at(t, outside.x, outside.y)
		var score := dist + maxf(fl - g - 0.4, 0.0) * 12.0 - minf(seg, 12.0) * 0.15
		if score < best_score:
			best_score = score
			best = _door_at(ring, area, q, seg * 0.5 - DOOR_W * 0.5, fl, t)
	return best


## Strip malls and rows of shops: one building with several businesses side by side gets
## a store per business, each with its own front door on the street side.
static func _split_units(b: Dictionary, t: Dictionary, grid: Dictionary, ring: PackedVector2Array,
		area: float, fl: float, kind: String, listings: Array, wall_top: float, occ := {}, self_bi := -1) -> Dictionary:
	if not (kind in BuildingKinds.STOREFRONT) or wall_top - fl > 9.0:
		return {}
	var fr := Frame.new(ring)
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(fr.to_f(p))
		up = up.max(fr.to_f(p))
	var length := up.x - lo.x
	if length < 14.0 or up.y - lo.y < 6.0:
		return {}
	# Businesses along the long axis, one per 5 m at most.
	var shops := []
	var seen := {}
	for p in listings:
		var k := BuildingKinds.of_category(String(p.k))
		if k == "" or String(p.n) == "" or seen.has(p.n):
			continue
		seen[p.n] = true
		shops.append({"x": clampf(fr.to_f(p.u).x, lo.x, up.x), "kind": k, "name": p.n})
	if shops.size() < 2:
		return {}
	shops.sort_custom(func(a, c): return a.x < c.x)
	var kept := [shops[0]]
	for sh in shops.slice(1):
		if float(sh.x) - float(kept[kept.size() - 1].x) >= 5.0:
			kept.append(sh)
		elif sh.kind == "mechanic":
			kept[-1] = sh
	if kept.size() < 2:
		return {}
	kept = kept.slice(0, 10)
	# Street-side wall along the long axis.
	var best_q := -1
	var best_d := INF
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < length * 0.6 or absf((p1 - p0).normalized().dot(fr.ex)) < 0.97:
			continue
		var e := (p1 - p0) / seg
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		if _inside_other(occ, (p0 + p1) * 0.5 - inward * 0.8, self_bi):
			continue
		var d := _street_dist(grid, (p0 + p1) * 0.5, inward)
		if d < best_d:
			best_d = d
			best_q = q
	if best_q < 0:
		return {}
	var q0 := ring[best_q]
	var q1 := ring[(best_q + 1) % ring.size()]
	var xa := fr.to_f(q0).x
	var xb := fr.to_f(q1).x
	var emin := minf(xa, xb) + 0.6
	var emax := maxf(xa, xb) - 0.6 - DOOR_W
	# Unit boundaries halfway between neighbouring businesses.
	var units := []
	for n in kept.size():
		var x0 := lo.x if n == 0 else (float(kept[n - 1].x) + float(kept[n].x)) * 0.5
		var x1 := up.x if n == kept.size() - 1 else (float(kept[n].x) + float(kept[n + 1].x)) * 0.5
		units.append({"x0": x0, "x1": x1, "kind": kept[n].kind, "name": kept[n].name})
	for n in [0, units.size() - 1]:
		if units[n].kind == "mechanic":
			# Bays need more room than a shop: some of the neighbor's.
			var next: Dictionary = units[1 if n == 0 else n - 1]
			var width := clampf(length * 0.45, 9.5, 24.0)
			if n == 0:
				units[n].x1 = maxf(units[n].x1, minf(lo.x + width, float(next.x1) - 5.0))
				next.x0 = units[n].x1
			else:
				units[n].x0 = minf(units[n].x0, maxf(up.x - width, float(next.x0) + 5.0))
				next.x1 = units[n].x0
	var doors := []
	var bays := []
	for u in units:
		if u.kind == "mechanic":
			var own := Vulvalean.unit_doors(b, u, t, fr, ring, area, best_q, fl, wall_top - fl - 0.02, kind, occ, self_bi)
			if own.is_empty():
				return {}
			u["door"] = doors.size()
			doors.append(own[0])
			bays = own[1]
			continue
		var xd := clampf((float(u.x0) + float(u.x1)) * 0.5 - DOOR_W * 0.5, maxf(float(u.x0) + 0.5, emin),
			minf(float(u.x1) - 0.5 - DOOR_W, emax))
		if xd < float(u.x0) or xd + DOOR_W > float(u.x1):
			return {}
		var s := (xd - xa) if xb > xa else (xa - xd - DOOR_W)
		var d := _door_at(ring, area, best_q, s, fl, t)
		var dc: Vector2 = d.c
		var din: Vector2 = d.in
		if _inside_other(occ, dc - din * 0.8, self_bi) or _inside_other(occ, dc - din * 2.0, self_bi):
			return {}
		u["door"] = doors.size()
		doors.append(d)
	var plan: Dictionary = doors[0]
	plan["extra"] = doors.slice(1) + bays
	plan["units"] = units
	return plan


## A McFatface's other doors: a second one for customers, and one for the crew at the back.
static func _store_doors(plan: Dictionary, b: Dictionary, t: Dictionary, grid: Dictionary, ring: PackedVector2Array, area: float, fl: float,
		occ: Dictionary, self_bi: int) -> void:
	var others := []
	for q in ring.size():
		var e := (ring[(q + 1) % ring.size()] - ring[q]).normalized()
		others.append(b.mcf.doors[q] and absf(e.dot(plan.e)) < 0.3 and ring[q].distance_to(ring[(q + 1) % ring.size()]) > 4.0)
	if others.has(true):
		var d := _best_door(t, grid, ring, area, fl, occ, self_bi, others)
		if not d.is_empty() and fl - float(d.ground) < 1.2:
			plan.extra.append(d)
	var back := []
	match String(b.mcf.get("kind", "")):
		WeedShop.KIND: back = WeedShop.back_door(b, ring, area)
		GunPawn.KIND: back = GunPawn.back_door(b, ring, area)
		Dealer.KIND: pass
		_: back = McFatface.back_door(b, ring, area)
	if not back.is_empty():
		var d := _door_at(ring, area, back[0], back[1], fl, t)
		if not _inside_other(occ, d.c - d["in"] * 0.8, self_bi) and not _inside_other(occ, d.c - d["in"] * 2.0, self_bi) and fl - float(d.ground) < 1.6:
			d["back"] = true
			plan.extra.append(d)


## A McFatface (or a weed shop) in a gas station, a supermarket or an airport: its own part of the street front at the
## end nearest to where it is listed. What else is in the building has the rest.
static func _share_with(b: Dictionary, t: Dictionary, grid: Dictionary, ring: PackedVector2Array, area: float, fl: float, kind: String,
		name: String, occ: Dictionary, self_bi: int) -> Dictionary:
	var fr := Frame.new(ring)
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(fr.to_f(p))
		up = up.max(fr.to_f(p))
	var length := up.x - lo.x
	var depth := up.y - lo.y
	if length < 18.0 or depth < 7.0:
		return {}
	var width := clampf(length * 0.42, 8.5, 15.0)
	var at := clampf(fr.to_f(b.mcf.at).x, lo.x, up.x)
	# A wall along the building on the street side, long enough for both at that end.
	var best := {}
	var best_score := INF
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var seg := p0.distance_to(p1)
		if seg < 4.0 or absf((p1 - p0).normalized().dot(fr.ex)) < 0.97:
			continue
		var e := (p1 - p0) / seg
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		for low: bool in [true, false]:
			var x0 := lo.x if low else up.x - width
			var xc := x0 + width * 0.5
			var s := (xc - fr.to_f(p0).x) * signf(e.dot(fr.ex)) - DOOR_W * 0.5
			if s < 0.6 or s + DOOR_W > seg - 0.6:
				continue
			var d := _door_at(ring, area, q, s, fl, t)
			if _inside_other(occ, d.c - inward * 0.8, self_bi) or _inside_other(occ, d.c - inward * 2.0, self_bi):
				continue
			# Its depth there must do for a restaurant.
			if not Geometry2D.is_point_in_polygon(d.c + inward * 6.5, ring):
				continue
			var score := _street_dist(grid, d.c, inward) + absf(xc - at) * 0.6 + maxf(fl - float(d.ground) - 0.4, 0.0) * 12.0
			if score < best_score:
				best_score = score
				best = {"d": d, "x0": x0, "q": q, "low": low}
	if best.is_empty():
		return {}
	# The other door: anywhere on the walls that are not the restaurant's.
	var free := []
	for q in ring.size():
		var m := fr.to_f((ring[q] + ring[(q + 1) % ring.size()]) * 0.5).x
		free.append(m < float(best.x0) - 1.0 or m > float(best.x0) + width + 1.0)
	var main := {}
	var same := {}          # beside it in the same wall
	var bq: int = best.q
	var e := (ring[(bq + 1) % ring.size()] - ring[bq]).normalized()
	var xs := (float(best.x0) + width + up.x) * 0.5 if best.low else (float(best.x0) + lo.x) * 0.5
	var s := (xs - fr.to_f(ring[bq]).x) * signf(e.dot(fr.ex)) - DOOR_W * 0.5
	if s > 0.6 and s + DOOR_W < ring[bq].distance_to(ring[(bq + 1) % ring.size()]) - 0.6:
		same = _door_at(ring, area, bq, s, fl, t)
		if not _inside_other(occ, same.c - same["in"] * 0.8, self_bi) and not _inside_other(occ, same.c - same["in"] * 2.0, self_bi):
			main = same
	if main.is_empty() and free.has(true):
		main = _best_door(t, grid, ring, area, fl, occ, self_bi, free)
	if main.is_empty():
		return {}
	if not kind in BuildingKinds.LAYOUT or kind in ["restaurant", "commercial", "house", "garage", "shed"]:
		kind = "convenience"
	main["extra"] = [best.d]
	main["units"] = [{"x0": lo.x, "x1": up.x, "kind": kind, "name": name, "door": 0},
		{"x0": best.x0, "x1": float(best.x0) + width, "kind": b.mcf.get("kind", "mcfatface"), "name": McFatface.title(b.mcf), "door": 1, "within": true}]
	return main


## Transform of a door leaf (a box DOOR_W x DOOR_H centred on its origin) that is
## `open` (0 closed .. 1 open), swinging inward around its hinge. A door for cars rolls up instead.
static func door_xform(d: Dictionary, open: float) -> Transform3D:
	var e: Vector2 = d.e
	var inward: Vector2 = d.in
	if d.has("bay"):
		var high := lerpf(door_h(d), ROLLED, open)
		var at: Vector2 = d.c + inward * lerpf(0.05, 0.16, open)
		var turn := Basis(Vector3(e.x, 0, e.y), Vector3.UP, Vector3(e.x, 0, e.y).cross(Vector3.UP))
		return Transform3D(turn * Basis.from_scale(Vector3(door_w(d) / DOOR_W, high / DOOR_H, lerpf(1.0, 5.0, open))),
			Vector3(at.x, float(d.floor) + door_h(d) - high * 0.5, at.y))
	var hinge: Vector2 = d.a + inward * 0.05
	var ang := open * deg_to_rad(100.0)
	var x := (Vector3(e.x, 0, e.y) * cos(ang) + Vector3(inward.x, 0, inward.y) * sin(ang)).normalized()
	var z := x.cross(Vector3.UP)
	var basis := Basis(x, Vector3.UP, z)
	return Transform3D(basis, Vector3(hinge.x, d.floor, hinge.y) + x * (DOOR_W * 0.5) + Vector3.UP * (DOOR_H * 0.5))


## The same place without any scale in it, and the size of the leaf, for collision.
static func door_box(d: Dictionary, open: float) -> Array:
	var x := door_xform(d, open)
	return [Transform3D(x.basis.orthonormalized(), x.origin), Vector3(DOOR_W, DOOR_H, 1.0) * x.basis.get_scale()]


const DOOR_VIEW := 600.0             ## every leaf is drawn at least this far
const DOOR_PIECES := 4               ## a tile's leaves are in 4 x 4 pieces

## The door leaves of a tile, one MultiMesh for each piece of the tile that has doors. A piece is drawn or
## hidden as a whole, by how far its middle is: with all leaves in one MultiMesh the doors in the corners
## of a tile went missing. Sets "mm" (its MultiMesh) and "slot" (the instance in it) on each door, and on
## the MultiMesh the meta "reach": from its middle to its farthest leaf.
static func door_multimeshes(plans: Array, leaf: Mesh) -> Array:
	var out := []
	if leaf == null:
		return out
	var pieces := {}
	for p: Dictionary in plans:
		for d: Dictionary in leaves(p):
			var at := Vector2i((d.c as Vector2) / (1000.0 / DOOR_PIECES)).clampi(0, DOOR_PIECES - 1)
			if not pieces.has(at):
				pieces[at] = [[], []]
			pieces[at][0].append(d)
			pieces[at][1].append(leaf_look(d, p))
	for at: Vector2i in pieces:
		var doors: Array = pieces[at][0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = leaf
		mm.instance_count = doors.size()
		var places := PackedVector3Array()
		for n in doors.size():
			var d: Dictionary = doors[n]
			d["mm"] = mm
			d["slot"] = n
			var x := door_xform(d, 0.0)
			places.append(x.origin)
			mm.set_instance_transform(n, x)
			mm.set_instance_color(n, pieces[at][1][n])
		var box := AABB(places[0], Vector3.ZERO)
		for place in places:
			box = box.expand(place)
		var reach := 0.0
		for place in places:
			reach = maxf(reach, place.distance_to(box.get_center()))
		mm.set_meta("reach", reach)
		out.append(mm)
	return out


## Puts a door's leaf where it is when the door is `open` (0 to 1) of the way open.
static func swing(d: Dictionary, open: float) -> void:
	if d.has("mm"):
		(d.mm as MultiMesh).set_instance_transform(d.slot, door_xform(d, open))


static func leaf_look(d: Dictionary, plan: Dictionary) -> Color:
	return d.look if d.has("look") else _door_look(plan.get("kind", "") if not d.has("back") else "garage", absi(hash(d.c)))


const CASING := 0.07         ## how far a door's frame goes over the wall beside it
const LEAF := Vector3(DOOR_W - 0.04, DOOR_H - 0.02, 0.05)       ## the size of a leaf, a little smaller than its doorway

## The frame round a doorway: two posts, a lintel and a sill, from just outside the wall to behind the shut leaf, whose edges
## go into it. Without it you'd look past the leaf into the building. `ends`: how far the frame may go over the wall to
## the left and right. Returns boxes [x0, x1, y0, y1], meters from d.a along the wall and from the floor.
static func door_frame(d: Dictionary, ends: Array) -> Array:
	var w := door_w(d)
	var h := door_h(d)
	var x := (1.0 - LEAF.x / DOOR_W) * 0.5 * w + 0.002
	var y := (1.0 - LEAF.y / DOOR_H) * 0.5 * h + 0.002
	return [[-float(ends[0]), x, 0.0, h + CASING], [w - x, w + float(ends[1]), 0.0, h + CASING], [x, w - x, h - y, h + CASING], [x, w - x, 0.0, y]]


## Its paint: metal like the leaf for shops and garages, else the white (or dark) of the woodwork.
static func frame_paint(d: Dictionary, plan: Dictionary) -> Color:
	var leaf := leaf_look(d, plan)
	var c := Color(leaf.r, leaf.g, leaf.b) * 0.86
	if roundi(leaf.a * 16.0) & 7 in [DOOR_PANELS, DOOR_HALF_GLASS, DOOR_FAN, DOOR_PLANKS]:
		c = Color(0.88, 0.87, 0.83) if absi(hash(plan.c)) % 4 != 0 else Color(0.27, 0.23, 0.20)
	return Color(c.r, c.g, c.b, Surfaces.F_PAINTED / 255.0)


const DOOR_PAINTS := [Color(0.88, 0.87, 0.83), Color(0.20, 0.28, 0.40), Color(0.50, 0.14, 0.12), Color(0.30, 0.32, 0.30),
	Color(0.14, 0.14, 0.15), Color(0.22, 0.36, 0.30), Color(0.72, 0.56, 0.22), Color(0.42, 0.55, 0.62), Color(0.36, 0.22, 0.30),
	Color(0.62, 0.62, 0.60)]
const DOOR_WOODS := [Color(0.46, 0.30, 0.19), Color(0.58, 0.41, 0.26), Color(0.36, 0.23, 0.16)]
const DOOR_METALS := [Color(0.24, 0.25, 0.27), Color(0.66, 0.67, 0.68), Color(0.34, 0.28, 0.23), Color(0.86, 0.86, 0.84)]
## Styles of door.gdshader.
enum { DOOR_PANELS, DOOR_HALF_GLASS, DOOR_GLASS, DOOR_FLUSH, DOOR_FAN, DOOR_PLANKS, DOOR_ROLL, DOOR_SECTIONS }


## Colour and style of a door leaf, as door.gdshader wants it.
static func _door_look(kind: String, rnd: int) -> Color:
	var style := DOOR_GLASS
	if kind in ["house", "apartment"]:
		style = [DOOR_PANELS, DOOR_HALF_GLASS, DOOR_FAN, DOOR_PANELS, DOOR_FAN][rnd % 5]
	elif kind in ["church", "barn", "shed", "bar"]:
		style = DOOR_PLANKS if rnd % 4 != 0 else DOOR_PANELS
	elif kind in ["garage", "warehouse", "auto_service", "fire_station", "greenhouse"]:
		style = DOOR_FLUSH
	var more := rnd / 8
	if style == DOOR_GLASS or style == DOOR_FLUSH:
		return Color(DOOR_METALS[more % DOOR_METALS.size()], style / 16.0)
	if style == DOOR_PLANKS or more % 3 == 0:
		return Color(DOOR_WOODS[(more / 3) % DOOR_WOODS.size()], (style + 8) / 16.0)
	return Color(DOOR_PAINTS[(more / 3) % DOOR_PAINTS.size()], style / 16.0)


# ------------------------------------------------------------------ interiors

## Collects interior geometry and its collision faces. Every vertex has a surface texture (the
## alpha of its colour, see Surfaces) and texture coordinates in meters.
## UV2 = (1, skirting) on partition walls; outside walls have the facade's data instead.
class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var col := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var custom := PackedFloat32Array()
	var glass_v := PackedVector3Array()
	var glass_n := PackedVector3Array()
	var glass_uv := PackedVector2Array()
	var glass_uv2 := PackedVector2Array()
	var glass_custom := PackedFloat32Array()
	var glass_idx := PackedInt32Array()
	var fr: Frame
	var treads := []                 ## floors: [height, surface, polygon, ...], see Footing.layer_at()

	func _init(frame: Frame = null) -> void:
		fr = frame

	## A piece [x0, x1, z0, z1, has windows] of an outside wall's inner face, from a to b, in
	## the finish `f` of the room behind it (see RoomFinish); z is that room's floor.
	func outer_wall(look: Dictionary, w: Dictionary, a: Vector2, b: Vector2, pc: Array, z: float, nrm: Vector3,
			f: Dictionary) -> void:
		var floor0: float = look.floor
		var height := Facade.packed_heights(look.top, 0.0) + float(f.skirt)
		var split: float = clampf(z + float(f.low_h), pc[2], pc[3])
		for part in [[pc[2], split, f.low], [split, pc[3], f.wall]]:
			var z0: float = part[0]
			var z1: float = part[1]
			if z1 - z0 < 0.005:
				continue
			var i0 := v.size()
			quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y), nrm, part[2], false,
				PackedVector2Array([Vector2(pc[0], z0 - floor0), Vector2(pc[1], z0 - floor0), Vector2(pc[1], z1 - floor0), Vector2(pc[0], z1 - floor0)]))
			# (quad filled in plain values for these four corners)
			uv2.resize(i0)
			custom.resize(i0 * 4)
			Facade.attributes(look, w, pc[4], height, uv2, custom)
		if not pc[4] or int(w.n) == 0:
			return
		var g0 := glass_v.size()
		var y0: float = pc[2]
		var y1: float = pc[3]
		glass_v.append_array([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)])
		glass_n.append_array([nrm, nrm, nrm, nrm])
		glass_uv.append_array([Vector2(pc[0], y0 - floor0), Vector2(pc[1], y0 - floor0), Vector2(pc[1], y1 - floor0), Vector2(pc[0], y1 - floor0)])
		Facade.attributes(look, w, true, height, glass_uv2, glass_custom)
		glass_idx.append_array([g0, g0 + 1, g0 + 2, g0, g0 + 2, g0 + 3])

	## A planar convex quad p0-p1-p2-p3 (in order) facing `nrm`.
	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, color: Color,
			collide: bool, uvs := PackedVector2Array(), more := Vector2.ZERO) -> void:
		var i0 := v.size()
		v.append_array([p0, p1, p2, p3])
		n.append_array([nrm, nrm, nrm, nrm])
		c.append_array([color, color, color, color])
		uv2.append_array([more, more, more, more])
		custom.resize(v.size() * 4)
		if uvs.is_empty():
			uv.append_array([NO_UV, NO_UV, NO_UV, NO_UV])
		else:
			uv.append_array(uvs)
		MapTileBuilder._add_tri(idx, v, i0, i0 + 1, i0 + 2, nrm)
		MapTileBuilder._add_tri(idx, v, i0, i0 + 2, i0 + 3, nrm)
		if collide:
			col.append_array([p0, p1, p2, p0, p2, p3])

	## Horizontal polygon (u, v points) at height z, facing up or down. Its texture runs along
	## the building.
	func flat(poly: PackedVector2Array, z: float, up: bool, color: Color, collide: bool, draw := true) -> void:
		var tri := PackedInt32Array([0, 1, 2, 0, 2, 3]) if poly.size() == 4 and _convex(poly) else InteriorBuilder.triangles(poly)
		var nrm := Vector3.UP if up else Vector3.DOWN
		if collide:
			for k in tri:
				col.append(Vector3(poly[k].x, z, poly[k].y))
		if not draw:
			return
		if up:
			treads.append_array([z, roundi(color.a * 255.0), poly])
		var i0 := v.size()
		for p in poly:
			v.append(Vector3(p.x, z, p.y))
			n.append(nrm)
			c.append(color)
			uv.append(fr.to_f(p) if fr else NO_UV)
		uv2.resize(v.size())
		custom.resize(v.size() * 4)
		for q in range(0, tri.size(), 3):
			MapTileBuilder._add_tri(idx, v, i0 + tri[q], i0 + tri[q + 1], i0 + tri[q + 2], nrm)

	static func _convex(p: PackedVector2Array) -> bool:
		var s := 0.0
		for q in 4:
			var x := (p[(q + 1) % 4] - p[q]).cross(p[(q + 2) % 4] - p[(q + 1) % 4])
			if x * s < 0.0:
				return false
			s = x if x != 0.0 else s
		return true

	## Free-standing wall or board between a and b (u, v) from z0 to z1, both faces, `thick` meters thick.
	func wall(a: Vector2, b: Vector2, z0: float, z1: float, thick: float, color: Color, collide: bool) -> void:
		if a.distance_to(b) < 0.02 or z1 - z0 < 0.02:
			return
		var d := (b - a).normalized()
		var s := Vector2(-d.y, d.x) * (thick * 0.5)
		var s3 := Vector3(s.x, 0, s.y).normalized()
		var tex := _uvs(0.0, a.distance_to(b), z0, z1)
		for side: float in [1.0, -1.0]:
			var o := s * side
			var p0 := Vector3(a.x + o.x, z0, a.y + o.y)
			var p1 := Vector3(b.x + o.x, z0, b.y + o.y)
			quad(p0, p1, Vector3(p1.x, z1, p1.z), Vector3(p0.x, z1, p0.z), s3 * side, color, collide, tex)
		var d3 := Vector3(d.x, 0, d.y)
		for end in [[a, -1.0], [b, 1.0]]:
			var p: Vector2 = end[0]
			var q0 := Vector3(p.x + s.x, z0, p.y + s.y)
			var q1 := Vector3(p.x - s.x, z0, p.y - s.y)
			quad(q0, q1, Vector3(q1.x, z1, q1.z), Vector3(q0.x, z1, q0.z), d3 * float(end[1]), color, false, _uvs(0.0, thick, z0, z1))

	static func _uvs(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])

	## One face of a partition: from a to b, z0 to z1, seen from `nrm`, in the finish `f` of the
	## room on that side. x0: texture position of a; z: the room's floor.
	func partition(a: Vector2, b: Vector2, x0: float, z0: float, z1: float, z: float, nrm: Vector3, f: Dictionary,
			collide: bool) -> void:
		var split: float = clampf(z + float(f.low_h), z0, z1)
		var x1 := x0 + a.distance_to(b)
		for part in [[z0, split, f.low], [split, z1, f.wall]]:
			var y0: float = part[0]
			var y1: float = part[1]
			if y1 - y0 > 0.005:
				quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), nrm, part[2], collide,
					_uvs(x0, x1, y0 - z, y1 - z), Vector2(1.0, float(f.skirt)))

	## Axis-free box: a horizontal rectangle (4 corners, u v) from z0 to z1, top and sides.
	func block(corners: PackedVector2Array, z0: float, z1: float, color: Color) -> void:
		var center := (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25
		flat(corners, z1, true, color, false)
		for q in 4:
			var a := corners[q]
			var b := corners[(q + 1) % 4]
			var m := (a + b) * 0.5 - center
			var nrm := Vector3(m.x, 0, m.y).normalized()
			quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y), nrm, color, false,
				_uvs(0.0, a.distance_to(b), z0, z1))

	func result() -> Dictionary:
		if idx.is_empty():
			return {}
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_CUSTOM0] = custom
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Facade.VERTEX_FLAGS)
		mesh.set_meta("treads", treads)
		var glass: ArrayMesh = null
		if not glass_idx.is_empty():
			var ga := []
			ga.resize(Mesh.ARRAY_MAX)
			ga[Mesh.ARRAY_VERTEX] = glass_v
			ga[Mesh.ARRAY_NORMAL] = glass_n
			ga[Mesh.ARRAY_TEX_UV] = glass_uv
			ga[Mesh.ARRAY_TEX_UV2] = glass_uv2
			ga[Mesh.ARRAY_CUSTOM0] = glass_custom
			ga[Mesh.ARRAY_INDEX] = glass_idx
			glass = ArrayMesh.new()
			glass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ga, [], {}, Facade.VERTEX_FLAGS)
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(col)
		return {"mesh": mesh, "shape": shape, "glass": glass}


## Footprint-aligned frame: f = (along the longest wall, across it).
class Frame:
	var o: Vector2
	var ex: Vector2
	var ey: Vector2

	func _init(ring: PackedVector2Array) -> void:
		o = ring[0]
		var best := 0.0
		ex = Vector2(1, 0)
		for q in ring.size():
			var d := ring[(q + 1) % ring.size()] - ring[q]
			if d.length() > best:
				best = d.length()
				ex = d.normalized()
		ey = Vector2(-ex.y, ex.x)

	func to_f(p: Vector2) -> Vector2:
		return Vector2((p - o).dot(ex), (p - o).dot(ey))

	func to_uv(f: Vector2) -> Vector2:
		return o + ex * f.x + ey * f.y

	## A direction in the frame.
	func dir_f(d: Vector2) -> Vector2:
		return Vector2(d.dot(ex), d.dot(ey))

	func rect_uv(r: Rect2) -> PackedVector2Array:
		return PackedVector2Array([to_uv(r.position), to_uv(Vector2(r.end.x, r.position.y)),
			to_uv(r.end), to_uv(Vector2(r.position.x, r.end.y))])


## Remove [a, b] from a list of [start, end] intervals.
static func _cut(iv: Array, a: float, b: float) -> Array:
	var out := []
	for x in iv:
		if b <= x[0] or a >= x[1]:
			out.append(x)
			continue
		if a > x[0]:
			out.append([x[0], a])
		if b < x[1]:
			out.append([b, x[1]])
	return out


## Ground floor businesses with homes or offices above (downtown main streets).
const UPPER_KIND := {"store": "apartment", "restaurant": "apartment", "cafe": "apartment", "bar": "apartment",
	"convenience": "apartment", "salon": "apartment", "bank": "office", "library": "office", "museum": "office",
	"lobby": "office", "clinic": "office", "commercial": "office", "police": "office",
	"mcfatface": "office", "weed": "apartment", "gunpawn": "apartment", "dealer": "office", "grocery": "office", "gym": "office", "theater": "office", "auto_service": "office", "fire_station": "office",
	"mechanic": "office"}
const HALL_ROLE := {
	"store": "store", "grocery": "grocery", "convenience": "convenience", "restaurant": "restaurant",
	"cafe": "cafe", "bar": "bar", "church": "church", "gym": "gym", "library": "library",
	"museum": "museum", "theater": "theater", "warehouse": "warehouse", "barn": "barn",
	"greenhouse": "greenhouse", "garage": "garage", "shed": "shed", "fire_station": "fire_bay",
	"auto_service": "auto_bay", "mechanic": "auto_bay", "lobby": "lobby", "bank": "bank", "salon": "salon",
}
const BACK_ROLES := {
	"restaurant": ["kitchen_pro", "restroom", "storage"], "cafe": ["kitchen_pro", "restroom"],
	"bar": ["kitchen_pro", "restroom", "storage"], "store": ["storage", "restroom", "office"],
	"grocery": ["storage", "storage", "restroom", "office"], "convenience": ["storage", "restroom"],
	"church": ["office", "restroom"], "gym": ["locker", "locker", "restroom"], "library": ["office", "restroom"],
	"museum": ["storage", "restroom"], "theater": ["storage", "restroom"], "bank": ["vault", "office"],
	"salon": ["storage", "restroom"], "lobby": ["office", "restroom"], "fire_station": ["office", "locker", "kitchen"],
	"auto_service": ["office", "storage"], "mechanic": ["office", "storage"],
}


static func _corridor_role(kind: String, i: int, k: int) -> String:
	match kind:
		"school":
			if i == 0 and k == 0:
				return "office"
			return "restroom" if i % 9 == 8 else "classroom"
		"hospital":
			if i % 7 == 1:
				return "nurse"
			return "exam" if i % 4 == 0 else "patient"
		"hotel":
			return "restroom" if i % 15 == 7 and k == 0 else "hotel_room"
		"apartment":
			return "apartment"
		"clinic":
			return "restroom" if i % 7 == 3 else "exam"
		"police":
			return "restroom" if i % 7 == 3 else ("cells" if i % 5 == 1 else "office")
	return "restroom" if i % 8 == 5 else "office"


## Cells of a corridor layout with their uses on floor k, plus bathrooms inside flats and hotel rooms.
static func _name_corridor(layout: Dictionary, kind: String, k: int, door: Vector2, planner: FloorPlanner) -> Array:
	if kind == "apartment":
		return ApartmentRooms.cells(layout, k, door, planner)
	var out := []
	var reception := -1
	var best := 5.0
	for c: Dictionary in layout.cells:
		c = c.duplicate()
		if int(c.get("n", -1)) >= 0:
			c.role = _corridor_role(kind, int(c.n), k)
			var r: Rect2 = c.rect
			var d := door.distance_to(door.clamp(r.position, r.end))
			if k == 0 and kind != "apartment" and d < best:
				best = d
				reception = out.size()
		elif String(c.role).begins_with("corridor"):
			c.role = "corridor_" + kind
		out.append(c)
	if reception >= 0:
		out[reception].role = {"hotel": "lobby", "hospital": "waiting", "clinic": "waiting", "school": "office"}.get(kind, "reception")
	for n in out.size():
		var c: Dictionary = out[n]
		var r: Rect2 = c.rect
		if c.role in ["apartment", "hotel_room"] and r.size.x >= 3.9 and r.size.y >= 4.6:
			# In the corner by the corridor, leaving room for the way in.
			var w := 2.0
			var h := 2.3
			var x := r.position.x if int(c.n) % 2 == 0 else r.end.x - w
			var y := r.position.y if int(c.front) == 0 else r.end.y - h
			out.append(FloorPlanner.cell(Rect2(x, y, w, h), "bathroom", c.front, {"of": n}))
	return out


static var debug := false


## Generate the inside of building `b` from its plan (see plan_building). Returns
## {"mesh": ArrayMesh, "glass": ArrayMesh, "shape": ConcavePolygonShape3D, "floors", "stair",
## "homes": rooms for HomeFurnish, "windows": see _windows(), "cellar": see Cellar.build()} or {}.
static func build(b: Dictionary, t: Dictionary, plan: Dictionary) -> Dictionary:
	if plan.is_empty():
		return {}
	if b.has("mall"):
		return MallBuilder.build(b, t, plan)
	if b.has("cap"):
		return CapitolBuilder.build(b, t, plan)
	if Justice.is_block(b):
		return CellBlock.build(b, t, plan)
	if b.has("stadium"):
		return StadiumBuilder.build(b, t, plan)
	if b.has("sto"):
		return StorageBuilder.build(b, t, plan)
	var doors := all_doors(plan)
	var ring := _ring(b)
	var area := _signed_area(ring)
	var kind: String = plan.get("kind", "commercial")
	var units: Array = plan.get("units", [])
	var floor0: float = plan.floor
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(plan.c))
	var wing := Hospital.is_wing(b)
	var fr := Frame.new(ring) if not wing else HospitalRooms.frame(ring, b)
	var fring := PackedVector2Array()
	for p in ring:
		fring.append(fr.to_f(p))
	# Same storeys as the windows outside.
	var look: Dictionary = plan.facade
	var nfl := mini(int(look.floors), clampi(int(MOST_FLOOR / maxf(absf(area), 1.0)), 12, MAX_FLOORS))
	var storey: float = look.storey
	var down: float = plan.cellar.depth if plan.has("cellar") else 0.0
	var planner := FloorPlanner.new(fring, look, rng)
	for d in doors:
		planner.add_door(fr.to_f(d.c), fr.dir_f(d.in).normalized(), d.has("back"), d.get("w", 0.0))
		planner.doors[-1]["use"] = d.get("use", "")
		planner.doors[-1]["h"] = door_h(d)
		if b.has("mh") and d.has("hall"):
			planner.doors[-1]["zone"] = TrailerParks.hall_zone(planner.doors[-1])
	if plan.has("inner"):
		planner.add_door(fr.to_f(plan.c), fr.dir_f(plan.in).normalized())
	if plan.has("links"):
		HospitalRooms.add_links(planner, fr, plan)
	for l: Dictionary in plan.get("terraces", []):
		# To the balconies. (Like the ways to another wing of a hospital, but nobody comes in there.)
		var d := _door_at(ring, area, l.q, l.s, floor0, t)
		var c := fr.to_f(d.c)
		var to := fr.dir_f(d.in).normalized()
		planner.add_door(c, to, true, 0.0, 1, 1)
		var half := Vector2(-to.y, to.x) * 0.62
		planner.doors[-1].merge({"use": "balcony", "link": true, "zone": Rect2(c - half, Vector2.ZERO).expand(c + half).expand(c + half + to * 1.2).expand(c - half + to * 1.2)}, true)
	var region := Rect2(planner.lo, planner.up - planner.lo)
	var door_f: Vector2 = planner.doors[0].c
	var front := FloorPlanner.side_of(planner.doors[0].in)

	# ---- which rooms go where, and the stairs
	var upper_kind: String = UPPER_KIND.get(kind, kind)
	if plan.has("apt") and upper_kind == "apartment":
		ApartmentRooms.measure(planner, plan.apt)
	var bounds := []
	for n in range(1, units.size()):
		bounds.append(float(units[n].x0) if not units[n].kind in SHOP_PARTS or float(units[n].x0) > region.position.x + 0.1 else float(units[n].x1))
	var style := _style(kind, region, absf(area)) if units.is_empty() else "hall"
	var upper_style := _style(upper_kind, region, absf(area))
	if wing:
		upper_kind = kind
		style = Hospital.style(b, region, absf(area))
		upper_style = Hospital.style(b, region, absf(area), 1)
	var layout := {}
	var stair := {}
	if down > 0.0:
		planner.hatch = Cellar.hatch_area(plan.cellar, fr)
	if style == "corridor" or (nfl > 1 and upper_style == "corridor"):
		layout = planner.corridor_layout(kind if style == "corridor" else upper_kind, front, door_f, storey if nfl > 1 else down, bounds)
		if layout.is_empty() and nfl == 1 and down > 0.0:
			down = 0.0
			layout = planner.corridor_layout(kind, front, door_f, 0.0, bounds)
		if not layout.is_empty():
			stair = layout.stair
	for lay: Dictionary in [b.get("vv", {}).get("lay", {})] + units.map(func(u): return u.get("lay", {})):
		if not lay.is_empty():
			planner.no_stairs.append(Vulvalean.for_cars(lay, fr))
	if plan.has("engines"):
		planner.no_stairs.append_array(Firehouse.lanes(plan, fr))
	elif plan.has("planes"):
		planner.no_stairs.append_array(Airports.lanes(plan, fr))
	if Dealer.is_shop(b):
		planner.no_stairs.append_array(Dealer.for_cars(b.mcf, fr))
	if not stair.is_empty() and planner.no_stairs.any(func(o): return o.intersects(stair.room)):
		stair = {}
		layout = {}
	if (nfl > 1 or down > 0.0) and stair.is_empty():
		stair = planner.find_stairs(storey if nfl > 1 else down, bounds, 3.5 if kind == "house" else 7.0)
		if stair.is_empty():
			# No room for stairs: the floors above and the basement stay closed, but for those open to another wing.
			nfl = 1 if not wing else HospitalRooms.floors_without_stairs(plan, nfl)
			down = 0.0
			if style == "corridor":
				layout = planner.corridor_layout(kind, front, door_f, 0.0, bounds)
	if style == "corridor" and layout.is_empty():
		style = "rooms"

	var g := Geo.new(fr)
	# What you walk on: the whole ground floor, and the upper floors around the stairs.
	if down == 0.0:
		g.flat(ring, floor0, true, CEILING, true, false)
	if nfl > 1 and stair.is_empty():
		for k in range(1, nfl):
			g.flat(ring, floor0 + k * storey, true, CEILING, true, false)
	elif nfl > 1 or down > 0.0:
		_slabs(g, fr, fring, stair, floor0, storey, nfl, 1 if down == 0.0 else 0)
	var finish := RoomFinish.new(kind, rng)
	var store: Dictionary = b.get("mcf", {})
	if not store.is_empty():
		finish.theme = store.style
		finish.clowns = store.brand == McFatface.CLOWN
		finish.tacos = store.brand == McFatface.TACO
		finish.royal = store.brand == McFatface.QUEEN
	if b.has("amt"):
		finish.theme = b.amt.style
	var shop: Dictionary = b.get("vv", {})
	if not shop.is_empty():
		finish.shop = shop
	if b.has("hosp"):
		finish.ward = b.hosp.h
	if b.has("mh"):
		finish.trailer = b.mh
	var upper_finish := finish if upper_kind == kind else RoomFinish.new(upper_kind, rng)
	if plan.has("apt"):
		upper_finish.live_in(plan.apt)
	var furn := Furnish.new(g, fr, planner, rng)
	furn.focus = door_f
	var fate := Ransack._fate(hash([plan.c, plan.get("kind", "")]), "shop")
	if not b.has("hosp") and not (b.get("mcf", {}) as Dictionary).get("sealed", false):
		furn.sack = Ransack.with(fate)

	var solved := {}
	var closed := 0
	var homes := []
	var windows := []
	var mart := []        # the blocks of an All-Mart
	var over := {}
	var ladder := {}     # to the roof
	for k in mini(nfl, 2):
		var use := kind if k == 0 else upper_kind
		var cells := []
		var starts := []
		if k == 0:
			for d: Dictionary in planner.doors:
				if not d.back:
					starts.append(d.c + d.in * 0.6)
			if style == "corridor":
				cells = _name_corridor(layout, kind, 0, door_f, planner) if not wing else Hospital.cells(layout, 0, b, planner)
			elif b.has("mh"):
				cells = TrailerParks.cells(b, fr, front)
			elif units.is_empty() and kind in SHOP_PARTS:
				var to: Vector2 = -planner.doors[0].in if store.to == Vector2.ZERO else fr.dir_f(store.to)
				var lane: Vector2 = McFatface.right_of(store.to) if store.to != Vector2.ZERO else Vector2.ONE
				cells = _shop_rooms(store, region, to, fr.dir_f(lane), store.dining, 0)
			elif units.is_empty() and kind == "allmart":
				cells = AllMart.cells(b, fr, region)
			elif units.is_empty() and kind == "mechanic" and not (shop.lay as Dictionary).is_empty():
				cells = Vulvalean.cells(shop.lay, fr, region)
			elif units.is_empty():
				if wing and style == "hall":
					cells = Hospital.hall(b, planner, region, front, door_f, stair, 0)
				elif style == "hall":
					cells = planner.hall_layout(HALL_ROLE.get(kind, "storage"), BACK_ROLES.get(kind, []), region, front, door_f, stair)
				else:
					cells = planner.rooms_layout(kind, region, front, stair)
			for n in units.size():
				var u: Dictionary = units[n]
				var x0 := maxf(float(u.x0), region.position.x)
				var part := Rect2(Vector2(x0, region.position.y), Vector2(minf(float(u.x1), region.end.x) - x0, region.size.y))
				var ud: Dictionary = planner.doors[int(u.door)]
				var ufront := FloorPlanner.side_of(ud.in)
				if u.kind in SELLERS and not u.has("within"):
					# In a row of shops: all the way to the back.
					cells.append_array(_shop_rooms(store, part, -ud.in, Vector2.ONE, 0.0, n))
				elif u.kind in SHOP_PARTS:
					# As deep as it needs to be: the rest is the neighbour's, whose rooms come first.
					var most := 22.0
					if ufront == 0:
						part.position.y = maxf(part.position.y, ud.c.y)
					elif part.end.y > ud.c.y:
						part.size.y = ud.c.y - part.position.y
					if part.size.y > most + 4.0:
						if ufront == 2:
							part.position.y = part.end.y - most
						part.size.y = most
					cells.append_array(_shop_rooms(store, part, -ud.in, Vector2.ONE, 0.0, n))
				elif u.kind == "mechanic":
					cells.append_array(Vulvalean.cells(u.lay, fr, part, n))
				elif u.kind == "allmart":
					cells.append_array(AllMart.cells(b, fr, region, n))
				elif BuildingKinds.LAYOUT.get(u.kind, "rooms") == "hall":
					cells.append_array(planner.hall_layout(HALL_ROLE.get(u.kind, "storage"), BACK_ROLES.get(u.kind, []), part, ufront, ud.c, stair, n))
				else:
					cells.append_array(planner.rooms_layout(u.kind, part, ufront, stair, n))
		else:
			if stair.is_empty():
				starts = HospitalRooms.starts_above(planner)
			else:
				var f: Rect2 = stair.flight
				starts.append(_stair_end(stair, f.end[0 if stair.along_x else 1] + 0.45))
			if wing:
				if upper_style == "hall":
					cells = Hospital.hall(b, planner, region, front, door_f, stair, 1)
				else:
					cells = Hospital.cells(layout, 1, b, planner) if not layout.is_empty() else planner.rooms_layout(kind, region, front, stair)
			elif not layout.is_empty() and (upper_style == "corridor" or style == "corridor"):
				cells = _name_corridor(layout, upper_kind, 1, door_f, planner)
			elif upper_style == "hall":
				cells = planner.hall_layout(HALL_ROLE.get(upper_kind, "storage"), [], region, front, door_f, stair)
			else:
				cells = planner.landing_layout(upper_kind, stair)
		solved = planner.solve(cells, stair, starts, k)
		solved["surveys"] = {}
		closed += solved.rooms.values().filter(func(m): return int(m.depth) < 0 and minf(m.box.size.x, m.box.size.y) > 0.6).size()
		if plan.has("roof") and k == mini(nfl, 2) - 1:
			ladder = RoofAccess.choose_inside(b, planner, solved, fr, k, floor0 + (nfl - 1) * storey, plan.roof.instead)
			planner.keep = ladder
			if not ladder.is_empty():
				RoofAccess.shaft(g, fr, ladder, floor0 + nfl * storey - 0.01)
		if debug:
			print("INTERIOR %s floor=%d size=%s front=%d door=%s area=%.0f rooms=%d" % [use, k, region.size, front, door_f - region.position,
				absf(area), solved.rooms.size()])
			for r: int in solved.rooms:
				var m: Dictionary = solved.rooms[r]
				print("   %s %s doors=%d%s" % [m.role, Rect2((m.box as Rect2).position - region.position, (m.box as Rect2).size), m.doors.size(),
					"" if int(m.depth) >= 0 else " CLOSED"])
		for floor_k in (range(1, nfl) if k == 1 else [0]):
			if wing:
				Hospital.name_rooms(solved.rooms, planner, b, floor_k)
			_storey(g, furn, planner, solved, finish if k == 0 else upper_finish, use, units, plan, ring, area, floor_k, nfl, homes, store, shop, down > 0.0)
		if k == 0:
			windows = _windows(planner, solved, look, ring)
			if kind == "allmart":
				mart = AllMartFloor.fill(b, planner, solved, fr, region, floor0, storey, over)

	for k in (nfl - 1 if not stair.is_empty() else 0):
		_flight(g, fr, stair, floor0 + k * storey, storey)
	planner.keep = {}
	var cellar := {}
	if down > 0.0:
		cellar = Cellar.build(plan, planner, furn, ring, area, stair, homes)
	for d in doors:
		_front_steps(g, d, floor0)
	if wing:
		HospitalRooms.portals(g, plan, floor0, nfl, finish.trim)
	var res := g.result()
	if not res.is_empty():
		res["floors"] = nfl
		res["closed"] = closed
		if plan.has("roof"):
			res["ladder"] = ladder if not ladder.is_empty() else plan.roof.instead
		var key := rng.randi()
		HomeFurnish.assign(homes.filter(func(e): return not e.has("of")), kind if kind in HomeFurnish.KINDS else upper_kind, key)
		OfficeFurnish.assign_offices(homes.filter(func(e): return e.has("of")), key)
		if not mart.is_empty():
			homes.append_array(mart)
			AllMartFloor.draw_far(mart)
			res["over"] = over.over
		res["homes"] = homes
		res["windows"] = windows
		if furn.robbed:
			res["fate"] = fate              # the way its doors and windows are left, see BreakIns
		if not cellar.is_empty():
			res["cellar"] = cellar
		if nfl > 1 and not stair.is_empty():
			var a := 0 if stair.along_x else 1
			var dir := fr.ex if stair.along_x else fr.ey
			res["stair"] = {"start": fr.to_uv(_stair_end(stair, (stair.flight as Rect2).position[a] - 0.7)), "dir": dir, "z": floor0,
				"storey": storey, "length": (stair.flight as Rect2).size[a]}
	return res


## The windows at street level with a room behind them that can be reached from the doors, for Openings:
## [{"q": wall, "x", "y": its middle along the wall and above the floor, "c": the same place, "unit"}, ...]
static func _windows(planner: FloorPlanner, solved: Dictionary, look: Dictionary, ring: PackedVector2Array) -> Array:
	var out := []
	for q in ring.size():
		var w: Dictionary = look.walls[q]
		if int(w.n) == 0 or int(w.from) > 0 or not Facade.is_glass(w.g):
			continue
		var size := Facade.window_size(w.g, w.bw, look.storey)
		var e := (ring[(q + 1) % ring.size()] - ring[q]).normalized()
		var stretches := planner.behind(q)
		for bay in int(w.n):
			var x := Facade.MARGIN + (bay + 0.5) * float(w.bw)
			for s: Array in stretches:
				if x < s[0] or x > s[1] or int(s[2]) < 0 or int(solved.rooms[s[2]].depth) < 0:
					continue
				# Off the axis, where a shop's door would be.
				out.append({"q": q, "x": x + size.x * 0.5 - 0.1, "y": minf((size.y + size.z) * 0.5, size.y + 0.8), "c": ring[q] + e * x,
					"unit": solved.rooms[s[2]].unit})
				break
	return out


## "rooms", "hall" or "corridor" (see BuildingKinds.LAYOUT) for a storey of this size.
static func _style(kind: String, region: Rect2, area: float) -> String:
	var style: String = BuildingKinds.LAYOUT.get(kind, "rooms")
	if style == "rooms" and kind in FloorPlanner.CORRIDOR_WHEN_BIG and area > 170.0:
		style = "corridor"
	if style == "corridor" and not FloorPlanner.corridor_fits(region.size):
		style = "rooms"
	return style


## Point on the middle line of the flight at coordinate x along it.
static func _stair_end(stair: Dictionary, x: float) -> Vector2:
	var m := (stair.flight as Rect2).get_center()
	return Vector2(x, m.y) if stair.along_x else Vector2(m.x, x)


## Upper floors to walk on, with the stair opening cut out, its edges and railings.
static func _slabs(g: Geo, fr: Frame, fring: PackedVector2Array, stair: Dictionary, floor0: float, storey: float, nfl: int, lowest := 1) -> void:
	var well: Rect2 = stair.flight
	var big := 1e5
	var polys := []
	for r: Rect2 in [Rect2(-big, -big, well.position.x + big, 2 * big), Rect2(well.end.x, -big, big, 2 * big),
			Rect2(well.position.x, -big, well.size.x, well.position.y + big), Rect2(well.position.x, well.end.y, well.size.x, big)]:
		for poly in Geometry2D.intersect_polygons(fring, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
				Vector2(r.position.x, r.end.y)])):
			var out := PackedVector2Array()
			for f in poly:
				out.append(fr.to_uv(f))
			polys.append(out)
	var c := fr.rect_uv(well)
	var along_x: bool = stair.along_x
	for k in range(lowest, nfl):
		var z := floor0 + k * storey
		for poly in polys:
			g.flat(poly, z, true, CEILING, true, false)
		for q in 4:
			var a := c[q]
			var bb := c[(q + 1) % 4]
			var m := (a + bb) * 0.5 - (c[0] + c[2]) * 0.5
			var nrm := -Vector3(m.x, 0, m.y).normalized()
			g.quad(Vector3(a.x, z - SLAB, a.y), Vector3(bb.x, z - SLAB, bb.y), Vector3(bb.x, z, bb.y), Vector3(a.x, z, a.y), nrm, CEILING, false,
				Geo._uvs(0.0, a.distance_to(bb), 0.0, SLAB))
		if k == 0:
			continue           # see Cellar.enclose()
		# Railings on the long sides always; the start end too on the top floor (no flight above it).
		var sides := [[c[0], c[1]], [c[2], c[3]]] if along_x else [[c[1], c[2]], [c[3], c[0]]]
		if k == nfl - 1:
			sides.append([c[3], c[0]] if along_x else [c[0], c[1]])
		for sd in sides:
			g.wall(sd[0], sd[1], z, z + 0.95, 0.05, RAIL, true)


## Everything on one storey: floors, ceilings, walls, doorways, furniture.
static func _storey(g: Geo, furn: Furnish, planner: FloorPlanner, solved: Dictionary, finish: RoomFinish, use: String,
		units: Array, plan: Dictionary, ring: PackedVector2Array, area: float, k: int, nfl: int, homes: Array, store := {}, shop := {}, cellar := false) -> void:
	var fr := g.fr
	var look: Dictionary = plan.facade
	var storey: float = look.storey
	var floor0: float = plan.floor
	var z := floor0 + k * storey
	var z_top := z + storey - (SLAB if k < nfl - 1 else 0.01)
	var rooms: Dictionary = solved.rooms
	var fins := {}
	for r: int in rooms:
		var m: Dictionary = rooms[r]
		var room_use: String = use if units.is_empty() or k > 0 else String(units[int(m.unit)].kind)
		fins[r] = finish.room(m.role, room_use, int(m.flat))
	if use == "house" and k == 0:
		# The rooms you see from each other downstairs share a floor.
		for r: int in rooms:
			if rooms[r].role in ["stair", "foyer", "dining"]:
				fins[r] = (fins[r] as Dictionary).duplicate()
				fins[r].floor = fins[solved.first].floor if int(solved.first) >= 0 else fins[r].floor
	var plain: Dictionary = fins.values()[0]

	for up: bool in [true, false]:
		var parts := planner.pieces((k > 0 or cellar) if up else k < nfl - 1)
		for r: int in parts:
			var list: Array = parts[r]
			var cut := []
			for part: Variant in list:
				var pieces: Array = planner.trimmed(part) if part is Rect2 else []
				cut.append_array(pieces if not pieces.is_empty() else [part])
			if not up and k == nfl - 1 and not planner.keep.is_empty():
				list = cut
				cut = []
				for part: Variant in list:
					cut.append_array(RoofAccess.cut_out(part, planner.keep.hole))
			for part: Variant in cut:
				var poly := PackedVector2Array()
				if part is Rect2:
					poly = fr.rect_uv(part)
				else:
					for p: Vector2 in part:
						poly.append(fr.to_uv(p))
				g.flat(poly, z if up else z_top, up, fins[r].floor if up else fins[r].ceiling, false)

	# A second ceiling just above, in one piece from wall to wall: where the rooms' own leaves a gap
	# along a wall, you see this one and not the sky.
	var backs: Array = [planner.ring]
	for hole: Rect2 in [planner.stair().flight if k < nfl - 1 and not planner.stair().is_empty() else Rect2(),
			planner.keep.hole if k == nfl - 1 and not planner.keep.is_empty() else Rect2()]:
		if hole.has_area():
			var parts := []
			for part: PackedVector2Array in backs:
				parts.append_array(RoofAccess.cut_out(part, hole))
			backs = parts
	for part: PackedVector2Array in backs:
		var poly := PackedVector2Array()
		for p in part:
			poly.append(fr.to_uv(p))
		g.flat(poly, z_top + 0.005, false, plain.ceiling, false)

	# Inside face of the outside walls, with the same windows as outside, and the glass.
	for q in ring.size():
		var w: Dictionary = look.walls[q]
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var e := (p1 - p0).normalized()
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		var gaps := door_gaps(all_doors(plan), q) if k == 0 else []
		var stretches := planner.behind(q)
		if stretches.is_empty():
			stretches = [[0.0, float(w.seg), -1]]
		var solid := Facade.pieces(w, gaps, z, floor0, storey, z + storey if k < nfl - 1 else floor0 + storey * nfl)
		if plan.has("terraces"):
			solid = Apartments.open_terraces(solid, plan, q, floor0)
		for pc: Array in Hospital.open_links(solid, plan, q, floor0):
			for s in stretches:
				var x0 := maxf(pc[0], s[0])
				var x1 := minf(pc[1], s[1])
				if x1 - x0 > 0.0003:
					g.outer_wall(look, w, p0 + e * x0, p0 + e * x1, [x0, x1, pc[2], pc[3], pc[4]], z, Vector3(inward.x, 0, inward.y),
						fins.get(s[2], plain))

	for w: Dictionary in solved.walls:
		_partition(g, planner, solved.walls, w, fins, finish, z, z_top)
	if cellar and k == 0:
		var well := planner.stair()
		Cellar.enclose(g, fr, well, floor0, storey, nfl > 1, fins.get(planner.room_at((well.flight as Rect2).get_center()), plain).wall, finish.trim)

	furn.start(solved, z, z_top - z)
	for r: int in rooms:
		var m: Dictionary = rooms[r]
		if int(m.depth) < 0:
			continue
		var room_use: String = use if units.is_empty() or k > 0 else String(units[int(m.unit)].kind)
		var is_home := room_use in HomeFurnish.KINDS
		var is_mcf := String(m.role).left(3) in ["mf_", "wd_", "gp_", "dl_"]
		var is_shop := String(m.role).begins_with("vv_")
		var is_hosp: bool = Hospital.own_room(m.role) or plan.has("hosp") and m.role == "office"
		if m.role in AllMart.FLOORS:
			continue           # see AllMartFloor
		var is_shared := String(m.role).begins_with("ax_")
		if is_shared or is_mcf or is_shop or is_hosp or m.role in AllMart.SMALL_ROOMS or m.role == "library" or m.role in (HomeFurnish.ROLES if is_home else OfficeFurnish.OFFICE_ROLES):
			# Homes and offices are furnished later (HomeFurnish). All storeys above the first have the same rooms.
			if k <= 1:
				solved.surveys[r] = furn.survey(m, ring, look, k)
			if solved.surveys.get(r) != null:
				homes.append({"room": solved.surveys[r], "k": k, "z": z, "c": fr.to_uv((m.box as Rect2).get_center())})
				if plan.has("apt") and room_use == "apartment":
					homes[-1]["apt"] = plan.apt.level
					homes[-1]["look"] = int(plan.apt.seed)
				if is_shared:
					homes[-1]["use"] = m.role
					homes[-1]["name"] = plan.apt.name
				if not is_home or is_shared:
					homes[-1]["of"] = room_use
				if is_hosp:
					homes[-1]["use"] = m.role
					homes[-1]["hosp"] = plan.hosp
					if m.role == "fs_bay" or k == 0 and m.role.begins_with("mb_") and plan.has("engines") and m.role.trim_prefix("mb_") in Military.HALLS:
						homes[-1]["lanes"] = Firehouse.lanes(plan, fr)
						homes[-1]["over"] = nfl > 1
					elif String(m.role).begins_with("ap_"):
						homes[-1]["lanes"] = Airports.lanes(plan, fr) if k == 0 else []
						homes[-1]["gates"] = Airports.gates(plan, fr, k)
						homes[-1]["over"] = k < nfl - 1
						homes[-1]["high"] = storey
						homes[-1]["unit"] = int(m.unit)
				if is_shop:
					homes[-1]["vv"] = Vulvalean.brief(shop, shop.lay if units.is_empty() else units[int(m.unit)].lay, fr)
				if is_mcf:
					var to := (m.front as int)
					if not m.role in ["mf_dining", "wd_sales", "gp_sales", "dl_show", "dl_sales"]:
						for o: Dictionary in rooms.values():
							if o.role in ["mf_dining", "wd_sales", "gp_sales", "dl_show", "dl_sales"]:
								to = o.front
					# (Weed shops, gun stores and pawn shops know theirs by the style.)
					homes[-1]["mcf"] = {"brand": 0 if store.get("kind", "") in SELLERS else store.brand, "style": store.style, "seed": store.seed, "front": to, "lane": fr.dir_f(store.lane), "share": store.share, "sealed": store.get("sealed", false),
						"restrooms": rooms.values().filter(func(o): return o.role in ["mf_restroom", "wd_restroom", "gp_restroom", "dl_restroom"]).map(func(o): return o.box)}
					if store.get("kind", "") == Dealer.KIND:
						homes[-1].mcf.merge(Dealer.brief(store, fr))
		else:
			furn.room(m)


## Are there walls to both sides of where wall w ends?
static func _goes_on(walls: Array, w: Dictionary, end: float) -> bool:
	var before := false
	var after := false
	for o: Dictionary in walls:
		if int(o.axis) != int(w.axis) and absf(float(o.at) - end) < 0.02 and not (o.gaps as Array).any(func(gap): return gap.kind == "none"):
			before = before or float(o.t0) < float(w.at) - 0.1 and float(o.t1) > float(w.at) - 0.02
			after = after or float(o.t1) > float(w.at) + 0.1 and float(o.t0) < float(w.at) + 0.02
	return before and after


## The rooms of a chain's shop that fills `part`, see McFatface.rooms().
static func _shop_rooms(store: Dictionary, part: Rect2, to: Vector2, lane: Vector2, front: float, unit: int) -> Array:
	match String(store.get("kind", "")):
		WeedShop.KIND: return WeedShop.rooms(part, to, lane, front, unit)
		GunPawn.KIND: return GunPawn.rooms(part, to, lane, front, unit, store.style)
		Dealer.KIND: return Dealer.rooms(store, part, to, lane, unit)
	return McFatface.rooms(part, to, lane, front, unit, store.get("brand", 0) == McFatface.CLOWN)


## A wall between two rooms, with its doorways.
static func _partition(g: Geo, planner: FloorPlanner, walls: Array, w: Dictionary, fins: Dictionary, finish: RoomFinish, z: float, z_top: float) -> void:
	var fr := g.fr
	var a := 0 if int(w.axis) == 0 else 1        # the wall stands across this axis
	var t0: float = w.t0
	var t1: float = w.t1
	# Close the corner with a wall that meets this one, but stay inside the outline.
	for s: float in [-1.0, 1.0]:
		var end := t0 if s < 0.0 else t1
		var inside := Geometry2D.is_point_in_polygon(FloorPlanner.wall_point(w, end + s * 0.12, 0.05), planner.ring) \
			and Geometry2D.is_point_in_polygon(FloorPlanner.wall_point(w, end + s * 0.12, -0.05), planner.ring)
		var on := 0.12           # to the outside wall, wall_inside() cuts off the rest
		if inside:
			# Around a corner right up to the face of the other wall, or a line stays open there. Where that wall goes on past this
			# one, the end stays just inside it.
			on = PARTITION * 0.5 + (-0.002 if _goes_on(walls, w, end) else 0.0003)
		if s < 0.0:
			t0 -= on
		else:
			t1 += on
	var iv := [[t0, t1]]
	for gap: Dictionary in w.gaps:
		if gap.kind == "none":
			return   # opened up from end to end
		iv = _cut(iv, float(gap.t) - float(gap.w) * 0.5, float(gap.t) + float(gap.w) * 0.5)
	var off := PARTITION * 0.5
	var axis := Vector2(1, 0) if a == 0 else Vector2(0, 1)
	var n3 := Vector3(fr.to_uv(axis).x - fr.o.x, 0, fr.to_uv(axis).y - fr.o.y).normalized()
	var faces := [[-off, -n3, fins[w.ra]], [off, n3, fins[w.rb]]]
	for x in iv:
		if float(x[1]) - float(x[0]) < 0.02:
			continue
		for fc in faces:
			var e := planner.wall_inside(w, x[0], x[1], fc[0])
			if float(e[1]) - float(e[0]) < 0.02:
				continue
			g.partition(fr.to_uv(FloorPlanner.wall_point(w, e[0], fc[0])), fr.to_uv(FloorPlanner.wall_point(w, e[1], fc[0])), e[0], z, z_top, z,
				fc[1], fc[2], true)
	for gap: Dictionary in w.gaps:
		var c: float = gap.t
		var half: float = float(gap.w) * 0.5
		var head := z + (2.1 if gap.kind == "door" else minf(2.35, z_top - z - 0.25))
		for fc in faces:
			var e := planner.wall_inside(w, c - half, c + half, fc[0])
			if float(e[1]) - float(e[0]) < 0.02:
				continue
			g.partition(fr.to_uv(FloorPlanner.wall_point(w, e[0], fc[0])), fr.to_uv(FloorPlanner.wall_point(w, e[1], fc[0])), e[0],
				head, z_top, z, fc[1], fc[2], false)
		# Door frame, so doorways read from across the room.
		var col: Color = finish.trim
		for s: float in [-1.0, 1.0]:
			# (Not through the outside wall, where the doorway is right beside it.)
			var jamb := c + s * (half + 0.07)
			for o: float in [-0.09, 0.09]:
				var e := planner.wall_inside(w, minf(c, jamb), maxf(c, jamb), o)
				jamb = maxf(jamb, float(e[0])) if s < 0.0 else minf(jamb, float(e[1]))
			g.wall(fr.to_uv(FloorPlanner.wall_point(w, c + s * (half - 0.02), 0.0)), fr.to_uv(FloorPlanner.wall_point(w, jamb, 0.0)),
				z, head + 0.08, 0.18, col, false)
		var l0 := fr.to_uv(FloorPlanner.wall_point(w, c - half, 0.0))
		var l1 := fr.to_uv(FloorPlanner.wall_point(w, c + half, 0.0))
		g.wall(l0, l1, head, head + 0.08, 0.18, col, false)
		var s3 := n3 * 0.09
		var p0 := Vector3(l0.x, head, l0.y)
		var p1 := Vector3(l1.x, head, l1.y)
		g.quad(p0 - s3, p1 - s3, p1 + s3, p0 + s3, Vector3.DOWN, col, false, Geo._uvs(0.0, half * 2.0, 0.0, 0.18))


## A flight of stairs from z up to the next floor: visible steps, a smooth ramp for walking.
static func _flight(g: Geo, fr: Frame, stair: Dictionary, z: float, storey: float) -> void:
	var f: Rect2 = stair.flight
	var along_x: bool = stair.along_x
	var nsteps: int = stair.steps
	var run: float = stair.run
	var rise := storey / nsteps
	var dir := fr.ex if along_x else fr.ey
	var across := fr.ey if along_x else fr.ex
	var s0 := fr.to_uv(f.position)
	var w := STAIR_W
	var ls := nsteps * run
	var d3 := Vector3(dir.x, 0, dir.y)
	var tread := Surfaces.tint(Surfaces.F_WOOD, Color(0.55, 0.42, 0.30))
	for st in nsteps:
		var a := s0 + dir * (st * run)
		var zt := z + (st + 1) * rise
		var zb := maxf(z, zt - rise - 0.3)
		g.block(PackedVector2Array([a, a + dir * run, a + dir * run + across * w, a + across * w]), zb, zt, tread)
	var e := s0 + dir * ls
	var u0 := z
	var u1 := z + storey - 0.3
	g.quad(Vector3(s0.x, u0, s0.y), Vector3(s0.x + across.x * w, u0, s0.y + across.y * w),
		Vector3(e.x + across.x * w, u1, e.y + across.y * w), Vector3(e.x, u1, e.y), (d3 - Vector3.UP).normalized(), CEILING, false,
		Geo._uvs(0.0, w, 0.0, ls))
	var r1 := s0 + dir * (ls - run)
	var zr0 := z + 0.02
	var zr1 := z + storey
	g.col.append_array([
		Vector3(s0.x, zr0, s0.y), Vector3(r1.x, zr1, r1.y), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w),
		Vector3(s0.x, zr0, s0.y), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w), Vector3(s0.x + across.x * w, zr0, s0.y + across.y * w),
		Vector3(r1.x, zr1, r1.y), Vector3(e.x, zr1, e.y), Vector3(e.x + across.x * w, zr1, e.y + across.y * w),
		Vector3(r1.x, zr1, r1.y), Vector3(e.x + across.x * w, zr1, e.y + across.y * w), Vector3(r1.x + across.x * w, zr1, r1.y + across.y * w)])


## Concrete for cars to drive up to a door on.
static func _ramp(g: Geo, d: Dictionary, floor0: float) -> void:
	var up := floor0 - float(d.ground)
	var e: Vector2 = d.e * (door_w(d) * 0.5 + 0.2)
	var c: Vector2 = d.c
	var far: Vector2 = c - (d.in as Vector2) * ramp_length(up)
	var low := float(d.ground) - 0.06
	var p := [Vector3(c.x - e.x, floor0, c.y - e.y), Vector3(far.x - e.x, low, far.y - e.y), Vector3(far.x + e.x, low, far.y + e.y), Vector3(c.x + e.x, floor0, c.y + e.y)]
	var nrm: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[3] as Vector3) - p[0]).normalized()
	var length: float = (p[0] as Vector3).distance_to(p[1])
	g.quad(p[0], p[1], p[2], p[3], nrm if nrm.y > 0.0 else -nrm, STEP_STONE, true, Geo._uvs(0.0, length, 0.0, e.length() * 2.0))
	for s: Array in [[p[0], p[1], -1.0], [p[3], p[2], 1.0]]:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var deep := Vector3(a.x, low - 0.2, a.z)
		g.quad(a, b, Vector3(b.x, low - 0.2, b.z), deep, Vector3(e.x, 0, e.y).normalized() * float(s[2]), STEP_STONE, true, Geo._uvs(0.0, length, 0.0, up))


static func ramp_length(up: float) -> float:
	return clampf(up / 0.17, 0.7, 8.0)


## Front steps when a door is above the ground outside.
## Plain steps in front of a door `up` meters over the ground: half as wide, how far they come out, how many.
const STEPS_HALF := 0.8


static func steps_long(up: float) -> float:
	return clampf(up / 0.45, 0.6, 5.0)


static func steps_count(up: float) -> int:
	return maxi(1, ceili(up / 0.18))


static func _front_steps(g: Geo, d: Dictionary, floor0: float) -> void:
	var step_up := floor0 - float(d.ground)
	if step_up <= 0.06 or d.has("stoop"):       # FrontSteps made them with the tile
		return
	var e: Vector2 = d.e
	var out: Vector2 = -(d.in as Vector2)
	var c: Vector2 = d.c
	if d.has("bay"):
		_ramp(g, d, floor0)
		return
	var half := STEPS_HALF
	var length := steps_long(step_up)
	var n := steps_count(step_up)
	for st in n:
		var d0 := length * st / n
		var zt := floor0 - step_up * st / n
		var p := c + out * d0
		var run := out * (length / n)
		g.block(PackedVector2Array([p - e * half, p + run - e * half, p + run + e * half, p + e * half]), float(d.ground) - 0.3, zt, STEP_STONE)
	var far := c + out * length
	var zg := float(d.ground) - 0.05
	g.col.append_array([
		Vector3(c.x - e.x * half, floor0, c.y - e.y * half), Vector3(far.x - e.x * half, zg, far.y - e.y * half),
		Vector3(far.x + e.x * half, zg, far.y + e.y * half),
		Vector3(c.x - e.x * half, floor0, c.y - e.y * half), Vector3(far.x + e.x * half, zg, far.y + e.y * half),
		Vector3(c.x + e.x * half, floor0, c.y + e.y * half)])
