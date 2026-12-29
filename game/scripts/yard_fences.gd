class_name YardFences
extends RefCounted
## Fences around the yards of houses, and the fences that are on the map (StreetData).
## Every house gets a lot: the street in front, the side lines in the middle between it and its neighbours,
## the back line in the middle of the block or at the alley. Most back yards are fenced: from the walls of
## the house to the side lines, back along them and across, with a gate beside the house and a wide one
## where a garage stands behind. Neighbours share the fence between them.
## Houses in the rim of the next tiles are worked out as well, in the same order from both sides, so the
## fences of two tiles fit together; each tile only gets those of its own houses. Safe on worker threads.

const TILE := 1000.0
const RIM := 55.0
const REACH := 60.0              ## to the street in front
const HOUSE := 62.0              ## smaller buildings are garages and sheds
const WALK_GATE := 1.05
const MOVED := 1.6               ## fences closer together than this are the same one
const AT_WALL := 0.45            ## a fence this close to a wall and along it isn't there: nobody fits in between
const NEAR_MAPPED := 3.0         ## no second fence beside one that is on the map


# ------------------------------------------------------------------ what a tile gets

## {"runs", "gates"} for FenceKit.build(), and "world" if there are houses.
static func plan(t: Dictionary, occ: Dictionary, plans: Array, edges: Dictionary) -> Dictionary:
	var out := {"runs": [], "gates": []}
	if t.get("open_water", false):
		return out
	var done := {}                   # 8 m cell -> [a, b, ...] of the fences there
	var doorsteps: Array = Mall.doorsteps(t) + t.get("decks", []) + t.get("aprons", []) + Farmyards.doorsteps(t)
	for f: Dictionary in StreetData.fences(t.i, t.j):
		var rnd := _hash(t, f.pts[0], 77)
		for pts: PackedVector2Array in _open(f.pts, doorsteps):
			out.runs.append({"kind": f.kind, "high": f.high, "tint": tint(f.kind, rnd), "pts": pts})
			for q in pts.size() - 1:
				_enter(done, pts[q], pts[q + 1], true)
	if edges.town.most < 0.02 and t.vec.get("buildings", []).is_empty():
		_leave_out(out, Lighthouses.grounds(t))
		return out
	var w := World.new(t, occ, plans, edges)
	out["world"] = w
	var yards := w.yards()
	for y: Dictionary in yards:
		_fence(out, w, y, done)
	_free_gates(out, _before_garages(plans))
	_leave_out(out, Stadium.grounds(t) + Lighthouses.grounds(t))
	return out


## No fences through a stadium or a lighthouse.
static func _leave_out(out: Dictionary, areas: Array) -> void:
	if areas.is_empty():
		return
	var kept := []
	for run: Dictionary in out.runs:
		for part: PackedVector2Array in _open(run.pts, areas):
			var piece := run.duplicate()
			piece.pts = part
			kept.append(piece)
	out.runs = kept
	out.gates = (out.gates as Array).filter(func(g): return not areas.any(func(r): return Geometry2D.is_point_in_polygon((g.a + g.b) * 0.5, r)))


const BEFORE_GARAGE := 5.0           ## no fence this far in front of a garage door

## The way out of every garage, as wide as its door, and to the door for people where that is at the side.
static func _before_garages(plans: Array) -> Array:
	var out := []
	for plan: Dictionary in plans:
		for d: Dictionary in InteriorBuilder.all_doors(plan):
			if d.has("rolls"):
				var e: Vector2 = d.e * (InteriorBuilder.door_w(d) * 0.5 + 0.1)
				var to: Vector2 = d.c - (d.in as Vector2) * BEFORE_GARAGE
				out.append(PackedVector2Array([d.c - e, d.c + e, to + e, to - e]))
			elif d.has("aside"):
				var e: Vector2 = d.e * 0.6
				var to: Vector2 = d.c - (d.in as Vector2) * 1.3
				out.append(PackedVector2Array([d.c - e, d.c + e, to + e, to - e]))
	return out


## Fences that were made longer to meet another one may run across a gate: takes that part out of them, and what is in the
## way of a garage door. (A gate stays: it opens.)
static func _free_gates(out: Dictionary, ways: Array) -> void:
	var at := {}                     # 8 m cell -> what to keep free
	for way: PackedVector2Array in ways:
		var box := StreetEdges._box(way)
		for cy in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
			for cx in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
				var key := Vector2i(cx, cy)
				at[key] = at.get(key, []) + [way]
	for g: Dictionary in out.gates:
		var d: Vector2 = (g.b - g.a).normalized()
		var n := d.orthogonal() * 0.12
		var a: Vector2 = g.a + d * 0.02
		var b: Vector2 = g.b - d * 0.02
		var key := Vector2i(((a + b) / 16.0).floor())
		at[key] = at.get(key, []) + [PackedVector2Array([a - n, b - n, b + n, a + n])]
	var kept := []
	for run: Dictionary in out.runs:
		var near := {}
		for q in run.pts.size() - 1:
			var box := Rect2(run.pts[q], Vector2.ZERO).expand(run.pts[q + 1]).grow(2.0)
			for cy in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
				for cx in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
					near[Vector2i(cx, cy)] = true
		var cuts := []
		for key: Vector2i in near:
			cuts.append_array(at.get(key, []))
		if cuts.is_empty():
			kept.append(run)
			continue
		for part: PackedVector2Array in _open(run.pts, cuts):
			var piece := run.duplicate()
			piece.pts = part
			kept.append(piece)
	out.runs = kept


## A line without what lies in one of the areas.
static func _open(line: PackedVector2Array, areas: Array) -> Array:
	var out := [line]
	for area: PackedVector2Array in areas:
		var left := []
		for part: PackedVector2Array in out:
			left.append_array(Geometry2D.clip_polyline_with_polygon(part, area))
		out = left
	return out.filter(func(part): return part.size() > 1)


## A number that is the same for a place in every tile that sees it.
static func _hash(t: Dictionary, p: Vector2, salt := 0) -> int:
	return hash(Vector3i(roundi((t.i * TILE + p.x) * 5.0), roundi(((t.j + 1) * TILE - p.y) * 5.0), salt))


static func _share(rnd: int, k: int) -> float:
	return float((rnd >> (k * 5 % 24)) & 1023) / 1023.0


## Colour and surface for a fence of a kind.
static func tint(kind: int, rnd: int) -> Color:
	var r := rnd % 100
	match kind:
		FenceKit.CHAIN:
			return Color(0.60, 0.62, 0.63) if r < 78 else Color(0.09, 0.09, 0.10) if r < 92 else Color(0.10, 0.24, 0.16)
		FenceKit.PRIVACY:
			var layer: int = [Surfaces.WOOD_PANEL, Surfaces.WOOD_PANEL, Surfaces.CEDAR_BOARDS, Surfaces.BARN_BOARD, Surfaces.SHIPLAP][rnd / 100 % 5]
			var c: Color = [Color(0.62, 0.45, 0.30), Color(0.52, 0.36, 0.25), Color(0.55, 0.52, 0.47), Color(0.60, 0.57, 0.52), Color(0.44, 0.27, 0.19),
				Color(0.68, 0.55, 0.40), Color(0.38, 0.33, 0.29), Color(0.47, 0.44, 0.40)][r % 8]
			c.a = layer / 255.0
			return c
		FenceKit.PICKET:
			return Color(0.90, 0.90, 0.88) if r < 80 else Color(0.62, 0.50, 0.38)
		FenceKit.IRON:
			return Color(0.055, 0.055, 0.06) if r < 90 else Color(0.20, 0.15, 0.11)
		FenceKit.RAIL:
			return [Color(0.52, 0.45, 0.37), Color(0.45, 0.36, 0.28), Color(0.56, 0.52, 0.47)][r % 3]
		FenceKit.WIRE:
			return Color(0.40, 0.38, 0.35)
		FenceKit.VINYL:
			return Color(0.91, 0.91, 0.89) if r < 72 else Color(0.76, 0.70, 0.60) if r < 90 else Color(0.62, 0.62, 0.62)
		FenceKit.WALL:
			var c: Color = [Color(0.52, 0.28, 0.22), Color(0.45, 0.24, 0.19), Color(0.60, 0.58, 0.54), Color(0.58, 0.50, 0.40)][r % 4]
			c.a = (Surfaces.BRICK if r % 4 < 2 else Surfaces.CMU if r % 4 == 2 else Surfaces.BRICK_TUMBLED) / 255.0
			return c
		FenceKit.STONE:
			return Color(0.5, 0.5, 0.5, [Surfaces.FIELDSTONE, Surfaces.LEDGESTONE, Surfaces.COBBLE][r % 3] / 255.0)
		FenceKit.HEDGE:
			return [Color(0.20, 0.33, 0.14), Color(0.17, 0.28, 0.13), Color(0.25, 0.36, 0.15)][r % 3]
	return Color(0.66, 0.66, 0.67)


## What the fence of a yard is made of: {"kind", "high", "tint"}. `town`: see StreetData.
static func _style(rnd: int, town: float) -> Dictionary:
	var K := FenceKit
	var pick := _share(rnd, 1)
	var odds: Array
	if town >= 1.6:
		odds = [[K.CHAIN, 0.50], [K.PRIVACY, 0.29], [K.VINYL, 0.06], [K.IRON, 0.05], [K.PICKET, 0.05], [K.HEDGE, 0.03], [K.RAIL, 0.02]]
	elif town >= 0.8:
		odds = [[K.CHAIN, 0.31], [K.PRIVACY, 0.35], [K.VINYL, 0.14], [K.IRON, 0.09], [K.PICKET, 0.05], [K.HEDGE, 0.03], [K.RAIL, 0.03]]
	else:
		odds = [[K.PRIVACY, 0.22], [K.RAIL, 0.26], [K.CHAIN, 0.18], [K.PICKET, 0.12], [K.WIRE, 0.12], [K.VINYL, 0.10]]
	var kind: int = odds[0][0]
	for o: Array in odds:
		kind = o[0]
		pick -= o[1]
		if pick < 0.0:
			break
	var h := _share(rnd, 2)
	var high: float = {K.CHAIN: 1.22 if h < 0.72 else 1.52, K.PRIVACY: 1.83 if h < 0.85 else 1.52, K.VINYL: 1.83, K.IRON: 1.37, K.PICKET: 1.07,
		K.HEDGE: 1.35 + h * 0.4, K.RAIL: 1.15, K.WIRE: 1.2}[kind]
	return {"kind": kind, "high": high, "tint": tint(kind, rnd)}


# ------------------------------------------------------------------ houses and their lots

class World:
	var t: Dictionary
	var town: StreetData.Town
	var streets: Array
	var lanes: Array                 ## driveways, alleys, paths and rails
	var street_at: Dictionary        ## 16 m cell -> [street, point, ...]
	var lane_at: Dictionary
	var rings := []                  ## buildings of the tile, then those of the rim
	var cells: Dictionary
	var own := 0
	var plans: Array
	var classes := []
	var houses := []                 ## see _house()
	var by := {}                     ## 24 m cell -> houses
	var house_of := {}               ## building -> house

	func _init(tile: Dictionary, occ: Dictionary, p: Array, edges: Dictionary) -> void:
		t = tile
		plans = p
		town = edges.town
		streets = edges.lines.filter(func(l): return l.street and not l.bridge)
		lanes = edges.lines.filter(func(l): return not l.street and not l.bridge)
		street_at = StreetEdges._segment_grid(streets)
		lane_at = StreetEdges._segment_grid(lanes)
		rings = occ.rings.duplicate()
		own = rings.size()
		cells = occ.cells.duplicate()
		for b: Dictionary in t.vec.get("buildings", []):
			classes.append(String(b.c))
		var near := Rect2(0, 0, TILE, TILE).grow(RIM + 25.0)
		for b: Dictionary in t.get("around", {}).get("buildings", []):
			if b.ring.size() < 3 or not near.has_point(b.ring[0]):
				continue
			var box := StreetEdges._box(b.ring)
			for cx in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
				for cy in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
					var key := Vector2i(cx, cy)
					cells[key] = cells.get(key, []) + [rings.size()]
			rings.append(b.ring)
			classes.append(String(b.c))

	## The building that covers p, or -1.
	func hit(p: Vector2, but := -1) -> int:
		for bi: int in cells.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
			if bi != but and Geometry2D.is_point_in_polygon(p, rings[bi]):
				return bi
		return -1

	## No building within `far` meters before or behind a gate from a to b.
	func way_free(a: Vector2, b: Vector2, far: float) -> bool:
		var n := (b - a).normalized().orthogonal()
		for f: float in [0.2, 0.8]:
			for x: float in [-1.0, -0.45, -0.1, 0.1, 0.45, 1.0]:
				if hit(a.lerp(b, f) + n * far * x) >= 0:
					return false
		return true

	## The nearest places on streets around c: [[distance, point, street, piece], ...], at most one per street.
	func fronts(c: Vector2, reach: float) -> Array:
		var best := {}
		var nearest := INF
		var home := Vector2i((c / 16.0).floor())
		var r := 0
		while r * 16.0 - 16.0 < minf(reach, nearest * 1.7 + 6.0):
			for y in range(-r, r + 1):
				for x in range(-r, r + 1):
					if maxi(absi(x), absi(y)) != r:
						continue
					var list: PackedInt32Array = street_at.get(home + Vector2i(x, y), PackedInt32Array())
					for e in range(0, list.size(), 2):
						var l: Dictionary = streets[list[e]]
						var at := Geometry2D.get_closest_point_to_segment(c, l.pts[list[e + 1]], l.pts[list[e + 1] + 1])
						var d := at.distance_to(c) - float(l.half)
						if d < reach and (not best.has(list[e]) or best[list[e]][0] > d):
							best[list[e]] = [d, at, list[e], list[e + 1]]
							nearest = minf(nearest, d)
			r += 1
		var out := best.values()
		out.sort_custom(func(a, b): return a[0] < b[0])
		return out

	## How far there is nothing from c on along `dir`, for a strip as wide as the house: [meters, building].
	func room(house: Dictionary, dir: Vector2, far: float) -> Array:
		var side := Vector2(-dir.y, dir.x)
		var lo := INF
		var up := -INF
		var from := -INF
		for p: Vector2 in house.ring:
			lo = minf(lo, (p - house.c).dot(side))
			up = maxf(up, (p - house.c).dot(side))
			from = maxf(from, (p - house.c).dot(dir))
		var d := from + 0.7
		while d < from + far:
			for f: float in [0.15, 0.5, 0.85]:
				var b := hit(house.c + dir * d + side * lerpf(lo, up, f), house.bi)
				if b >= 0:
					return [d - from, b]
			d += 1.4
		return [far, -1]

	var taken := {}                  ## 16 m cell -> yards that have a fence, a little smaller

	func settle(yard: PackedVector2Array) -> void:
		for part in Geometry2D.offset_polygon(yard, -0.3):
			var box := StreetEdges._box(part)
			for cy in range(floori(box.position.y / 16.0), floori(box.end.y / 16.0) + 1):
				for cx in range(floori(box.position.x / 16.0), floori(box.end.x / 16.0) + 1):
					var key := Vector2i(cx, cy)
					if not taken.has(key):
						taken[key] = []
					taken[key].append(part)

	## A yard with a fence is grass, where the map only knows that there is a lot of pavement around.
	func lawn(yard: PackedVector2Array) -> void:
		var m: int = t.m
		var box := StreetEdges._box(yard)
		var layers: PackedByteArray = t.layers
		for y in range(maxi(0, int(box.position.y / TILE * m)), mini(m, int(box.end.y / TILE * m) + 1)):
			for x in range(maxi(0, int(box.position.x / TILE * m)), mini(m, int(box.end.x / TILE * m) + 1)):
				var code := layers[y * m + x] & 63
				if code != GroundLayers.ASPHALT and code != GroundLayers.PAVING and code != GroundLayers.GRAVEL:
					continue
				var p := Vector2(x + 0.5, y + 0.5) * TILE / m
				if Geometry2D.is_point_in_polygon(p, yard) and _lane_free(p):
					layers[y * m + x] = GroundLayers.LAWN_WILD if (x * 7 + y * 3) % 4 == 0 else GroundLayers.LAWN
		t.layers = layers

	func _lane_free(p: Vector2) -> bool:
		var list: PackedInt32Array = lane_at.get(Vector2i((p / 16.0).floor()), PackedInt32Array())
		for e in range(0, list.size(), 2):
			var l: Dictionary = lanes[list[e]]
			if Geometry2D.get_closest_point_to_segment(p, l.pts[list[e + 1]], l.pts[list[e + 1] + 1]).distance_to(p) < l.half + 2.0:
				return false
		return true

	func _house(bi: int) -> void:
		var ring: PackedVector2Array = rings[bi]
		if ring.size() < 3:
			return
		var area := absf(InteriorBuilder._signed_area(ring))
		var cls: String = classes[bi]
		if area > 480.0 or area < (45.0 if cls in BuildingKinds.RESIDENTIAL else HOUSE):
			return
		if BuildingKinds.classify(cls, [], area, 5.0) != "house" and not (cls == "" and area < 420.0):
			return
		var c := Vector2.ZERO
		for p in ring:
			c += p
		c /= ring.size()
		if not Rect2(0, 0, TILE, TILE).grow(RIM).has_point(c):
			return
		if bi < own and not plans[bi].is_empty() and plans[bi].kind != "house":
			return
		var h := {"bi": bi, "ring": ring, "c": c, "area": area, "rnd": YardFences._hash(t, ring[0]), "class": cls}
		var ways := fronts(c, REACH)
		if ways.is_empty():
			return
		var way: Array = ways[0]
		var f: Vector2 = (way[1] - c).normalized()
		# On a corner: the back yard is where there is more room.
		for w: Array in ways.slice(1):
			var g: Vector2 = (w[1] - c).normalized()
			if absf(g.dot(f)) < 0.6 and w[0] < way[0] * 1.8 + 5.0:
				if room(h, -g, 26.0)[0] > room(h, -f, 26.0)[0] + 3.0:
					way = w
					f = g
				break
		h["front"] = way[0]                       # from the middle of the house to the street
		h["f"] = f
		h["x"] = Vector2(f.y, -f.x)               # along the street
		var x0 := INF
		var x1 := -INF
		var y0 := INF
		var y1 := -INF
		for p in ring:
			var r := p - c
			x0 = minf(x0, r.dot(h.x))
			x1 = maxf(x1, r.dot(h.x))
			y0 = minf(y0, -r.dot(f))
			y1 = maxf(y1, -r.dot(f))
		h.merge({"x0": x0, "x1": x1, "y0": y0, "y1": y1})
		if way[0] < -y0 - 1.0:
			return                                # on the street
		# Behind another building it is no house with a yard of its own.
		var d := -y0 + 1.0
		while d < way[0] - 2.0:
			if hit(c + f * d, bi) >= 0:
				return
			d += 3.0
		h["town"] = town.at(c)
		house_of[bi] = houses.size()
		var key := Vector2i((c / 24.0).floor())
		by[key] = by.get(key, []) + [houses.size()]
		houses.append(h)

	func yards() -> Array:
		for bi in rings.size():
			_house(bi)
		var out := []
		for h: Dictionary in houses:
			var share := 0.90 if h.town >= 1.05 else 0.83 if h.town >= 0.75 else 0.68 if h.town > 0.35 else 0.40
			if h.class == "static_caravan":
				share = 0.1
			if YardFences._share(h.rnd, 0) > share:
				continue
			var y := _yard(h)
			if not y.is_empty():
				out.append(y)
		out.sort_custom(func(a, b): return a.rnd < b.rnd)
		return out

	## The house beside h, on its left (-1) or right (1) as seen along h.x, and how far its wall is.
	func _beside(h: Dictionary, side: int) -> Array:
		var best := [INF, {}]
		var home := Vector2i((h.c / 24.0).floor())
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				for id: int in by.get(home + Vector2i(dx, dy), []):
					var n: Dictionary = houses[id]
					if n.bi == h.bi or n.f.dot(h.f) < 0.7:
						continue
					var r: Vector2 = n.c - h.c
					var x := r.dot(h.x) * side
					var y := -r.dot(h.f)
					if x < 2.0 or y + n.y1 < h.y0 - 5.0 or y + n.y0 > h.y1 + 5.0:
						continue
					var gap: float = x + (n.x0 if side > 0 else -n.x1) - (h.x1 if side > 0 else -h.x0)
					if gap < best[0]:
						best = [gap, n]
		return best

	## The line between the lots of h and n: [a point, its direction]. The same from both sides.
	static func _between(h: Dictionary, n: Dictionary) -> Array:
		var d := (h.f + n.f as Vector2).normalized()
		var e := Vector2(-d.y, d.x)
		var first: bool = h.c.dot(e) < n.c.dot(e)
		var a: Dictionary = h if first else n
		var b: Dictionary = n if first else h
		var lo := -INF
		var up := INF
		for p: Vector2 in a.ring:
			lo = maxf(lo, p.dot(e))
		for p: Vector2 in b.ring:
			up = minf(up, p.dot(e))
		return [e * (lo + up) * 0.5, d]

	func _yard(h: Dictionary) -> Dictionary:
		var c: Vector2 = h.c
		var f: Vector2 = h.f
		var x: Vector2 = h.x
		var wide := 13.0 if h.town >= 1.6 else 22.0 if h.town >= 0.8 else 32.0
		var sides := []
		for s: int in [-1, 1]:
			var n := _beside(h, s)
			if n[0] < wide:
				sides.append(_between(h, n[1]))
			else:
				var room := (2.6 + 2.2 * YardFences._share(h.rnd, 3 + s)) if h.town >= 1.05 else 5.0 + 4.0 * YardFences._share(h.rnd, 3 + s)
				sides.append([c + x * ((h.x1 + room) if s > 0 else (h.x0 - room)), f])
		# How far back.
		var deep: float = h.y1 + (20.0 if h.town >= 1.6 else 24.0 if h.town >= 0.8 else 20.0) + 6.0 * YardFences._share(h.rnd, 5)
		var alley := false
		var behind := room(h, -f, deep - h.y1 + 14.0)
		var other: Dictionary = houses[house_of[behind[1]]] if house_of.has(behind[1]) else {}
		if not other.is_empty() and other.f.dot(f) < -0.6 or other.is_empty():
			# The middle of the block, if there is a street on its other side.
			var back := _street_behind(c, -f, 2.0 * deep + float(h.front))
			if back > 0.0:
				deep = minf(deep, (back - float(h.front)) * 0.5)
		if not other.is_empty() and other.f.dot(f) >= -0.6:
			deep = minf(deep, h.y1 + maxf(behind[0] - 3.0, behind[0] * 0.5))
		elif behind[1] >= 0 and other.is_empty() and absf(InteriorBuilder._signed_area(rings[behind[1]])) > 120.0:
			deep = minf(deep, h.y1 + maxf(behind[0] - 2.0, behind[0] * 0.5))
		var lane := _lane_behind(c, -f, h.y1 + 3.0, deep + 5.0)
		if lane > 0.0:
			deep = minf(deep, lane)
			alley = deep == lane
		if deep < h.y1 + 3.5 or _at_pumps(h, sides, deep):
			return {}
		var y := h.duplicate()
		y["deep"] = deep
		y["alley"] = alley
		y["sides"] = sides
		return y

	## The shop of a gas station, or a house so close to one that its yard would reach below the canopy.
	func _at_pumps(h: Dictionary, sides: Array, deep: float) -> bool:
		if (t.get("aprons", []) as Array).is_empty():
			return false
		var ring := PackedVector2Array()
		for e: Array in [[0, h.y0], [0, deep], [1, deep], [1, h.y0]]:
			var a: Vector2 = sides[e[0]][0]
			var d: Vector2 = sides[e[0]][1]
			ring.append(a + d * (-float(e[1]) - (a - h.c).dot(h.f)) / d.dot(h.f))
		return (t.aprons as Array).any(func(o): return not Geometry2D.intersect_polygons(ring, o).is_empty())

	## How far the next street is from c along dir (to its near edge), or -1.
	func _street_behind(c: Vector2, dir: Vector2, far: float) -> float:
		var best := INF
		var d := 8.0
		var seen := {}
		while d < far + 12.0:
			var list: PackedInt32Array = street_at.get(Vector2i(((c + dir * d) / 16.0).floor()), PackedInt32Array())
			for e in range(0, list.size(), 2):
				var id := Vector2i(list[e], list[e + 1])
				if seen.has(id):
					continue
				seen[id] = true
				var l: Dictionary = streets[id.x]
				var hit_at: Variant = Geometry2D.segment_intersects_segment(c, c + dir * (far + 12.0), l.pts[id.y], l.pts[id.y + 1])
				if hit_at != null:
					best = minf(best, c.distance_to(hit_at) - float(l.half))
			if best < d:
				return best
			d += 10.0
		return -1.0

	## An alley or driveway across the yard: how far from c its near side is, or -1.
	func _lane_behind(c: Vector2, dir: Vector2, from: float, to: float) -> float:
		var best := INF
		var d := from
		while d < to + 8.0:
			var list: PackedInt32Array = lane_at.get(Vector2i(((c + dir * d) / 16.0).floor()), PackedInt32Array())
			for e in range(0, list.size(), 2):
				var l: Dictionary = lanes[list[e]]
				var a: Vector2 = l.pts[list[e + 1]]
				var b: Vector2 = l.pts[list[e + 1] + 1]
				if absf((b - a).normalized().dot(dir)) > 0.6:
					continue
				var at: Variant = Geometry2D.segment_intersects_segment(c + dir * from, c + dir * (to + 8.0), a, b)
				if at != null:
					best = minf(best, c.distance_to(at) - float(l.half) - 0.7)
			d += 8.0
		return best if best < to else -1.0


# ------------------------------------------------------------------ the fence of one yard

static func _cross(a: Array, p: Vector2, d: Vector2) -> Variant:
	return Geometry2D.line_intersects_line(a[0], a[1], p, d)


## The corners of a back yard: [[beside the house on the left, at the back], the same on the right], or [] if it is no use.
static func corners(y: Dictionary) -> Array:
	var c: Vector2 = y.c
	var f: Vector2 = y.f
	var x: Vector2 = y.x
	var deep: float = y.deep
	var tall: float = y.y1 - y.y0
	# The wings start at the walls, near the back corners.
	var wing := maxf(y.y1 - tall * (0.08 + 0.30 * _share(y.rnd, 6)), y.y0 + 1.0)
	var at := []                     # at the left and the right: wing, back corner
	for s in 2:
		var line: Array = y.sides[s]
		var p: Variant = _cross(line, c - f * wing, x)
		var q: Variant = _cross(line, c - f * deep, x)
		if p == null or q == null:
			return []
		if absf((q - p).dot(x)) > 11.0:              # lots that spread out too much
			q = p + ((q as Vector2) - p) * 11.0 / absf((q - p).dot(x))
		at.append([p, q])
	var l0: Vector2 = at[0][0]
	var l1: Vector2 = at[0][1]
	var r0: Vector2 = at[1][0]
	var r1: Vector2 = at[1][1]
	if (r1 - l1).dot(x) < 4.0 or (r0 - l0).dot(x) < 4.0 or (l0 - l1).dot(f) < 2.5 or (r0 - r1).dot(f) < 2.5:
		return []
	return at


static func _fence(out: Dictionary, w: World, y: Dictionary, done: Dictionary) -> void:
	var at := corners(y)
	if at.is_empty():
		return
	var c: Vector2 = y.c
	var f: Vector2 = y.f
	var x: Vector2 = y.x
	var l0: Vector2 = at[0][0]
	var l1: Vector2 = at[0][1]
	var r0: Vector2 = at[1][0]
	var r1: Vector2 = at[1][1]
	var style := _style(y.rnd, y.town)
	var kind: int = style.kind
	# From the walls to the side lines.
	var ring: PackedVector2Array = y.ring
	var parts := Geometry2D.clip_polyline_with_polygon(PackedVector2Array([l0, r0]), ring)
	var wall_l := Vector2.INF
	var wall_r := Vector2.INF
	for part in parts:
		if part[0].distance_to(l0) < 0.05:
			wall_l = part[part.size() - 1]
		if part[part.size() - 1].distance_to(r0) < 0.05:
			wall_r = part[0]
	var legs := []                   # [from, to] in the order around the yard, null: a gap
	var gates := []
	var garage := _garage(w, y, at)
	var wings := [wall_l, wall_r]
	var ends := [l0, r0]
	var room := [0.0, 0.0]
	for s in 2:
		if wings[s] != Vector2.INF and wings[s].distance_to(ends[s]) > 0.3:
			room[s] = wings[s].distance_to(ends[s])
	var walk := 0 if room[0] > room[1] else 1
	for s in 2:
		# Rather where one gets through, and beside the way to a garage.
		if room[walk] < 0.85 or not w.way_free(wings[walk], ends[walk], 1.1) or (garage == walk * 2 - 1 and room[walk] >= 2.3 and room[1 - walk] >= 0.85):
			walk = 1 - walk
	var wing_legs := [[], []]
	for s in 2:
		if room[s] <= 0.0:
			continue
		var a: Vector2 = wings[s]
		var b: Vector2 = ends[s]
		var d: Vector2 = (b - a) / room[s]
		if garage == s * 2 - 1 and room[s] >= 2.3 and w.way_free(a, b, 2.2):
			# The way to the garage: a gate with two leaves, or open.
			var span := minf(room[s] - 0.1, 3.4)
			var from: Vector2 = a + d * 0.05
			var to: Vector2 = from + d * span
			if _share(y.rnd, 7) < 0.6:
				var mid: Vector2 = (from + to) * 0.5
				gates.append([from, mid, 1 if s == 0 else -1])
				gates.append([to, mid, -1 if s == 0 else 1])
			if room[s] - span > 0.4:
				wing_legs[s].append([to, b])
		elif s == walk and room[s] >= 0.85 and w.way_free(a, a + d * minf(room[s], 1.5), 1.1):
			var g := minf(WALK_GATE, room[s] - 0.05)
			var from: Vector2 = a + d * (0.3 if room[s] > g + 0.6 else 0.02)
			var to: Vector2 = from + d * g
			gates.append([from, to, 1 if s == 0 else -1])
			if a.distance_to(from) > 0.15:
				wing_legs[s].append([a, from])
			if to.distance_to(b) > 0.1:
				wing_legs[s].append([to, b])
		else:
			wing_legs[s].append([a, b])
	legs.append_array(wing_legs[0])
	legs.append([l0, l1])
	if y.alley and _share(y.rnd, 8) < 0.8:
		# A gate to the alley.
		var d := (r1 - l1).normalized()
		var long := l1.distance_to(r1)
		var a := l1 + d * long * (0.2 + 0.5 * _share(y.rnd, 9))
		var b := a + d * WALK_GATE
		if w.way_free(a, b, 1.1) and long > 4.0:
			gates.append([a, b, 1])
			legs.append([l1, a])
			legs.append([b, r1])
		else:
			legs.append([l1, r1])
	else:
		legs.append([l1, r1])
	legs.append([r1, r0])
	for e: Array in wing_legs[1].duplicate():
		legs.append([e[1], e[0]])
	_emit(out, w, y, legs, gates, style, done)
	w.settle(PackedVector2Array([l0, l1, r1, r0]))
	if garage == 0:
		w.lawn(PackedVector2Array([l0, l1, r1, r0]))
	if y.town > 1.15 and _share(y.rnd, 10) < 0.20 and float(y.front) > -y.y0 + 7.0:
		_front(out, w, y, at, done, garage)


## Is there a garage behind the house? -1: on the left, 1: on the right, 0: no.
static func _garage(w: World, y: Dictionary, at: Array) -> int:
	var c: Vector2 = y.c
	var f: Vector2 = y.f
	var x: Vector2 = y.x
	var d: float = y.y1 + 2.0
	while d < y.deep + 3.0:
		for s: int in [-1, 1]:
			var p: Vector2 = c - f * d + x * ((y.x0 + 0.5) if s < 0 else (y.x1 - 0.5))
			for more: float in [0.0, 2.5]:
				var b := w.hit(p + x * s * more, y.bi)
				if b >= 0 and not w.house_of.has(b) and absf(InteriorBuilder._signed_area(w.rings[b])) > 16.0:
					return s
		d += 2.5
	return 0


## A low fence around the front yard as well.
static func _front(out: Dictionary, w: World, y: Dictionary, at: Array, done: Dictionary, garage: int) -> void:
	var c: Vector2 = y.c
	var f: Vector2 = y.f
	var x: Vector2 = y.x
	var line: float = float(y.front) - StreetEdges.LAWN - StreetEdges.WALK - 0.75
	var path := w._lane_behind(c, f, -y.y0 + 1.0, line + 4.0)
	if path > 0.0:
		line = minf(line, path - 0.1)
	if line < -y.y0 + 2.5:
		return
	var pts := []
	for s in 2:
		var q: Variant = _cross(y.sides[s], c + f * line, x)
		if q == null or (q - at[s][0]).dot(f) < 2.0:
			return
		pts.append(q)
	var K := FenceKit
	var pick := _share(y.rnd, 11)
	var kind: int = K.CHAIN if pick < 0.55 else K.PICKET if pick < 0.78 else K.IRON if pick < 0.95 else K.HEDGE
	var style := {"kind": kind, "high": {K.CHAIN: 1.07, K.PICKET: 0.95, K.IRON: 1.1, K.HEDGE: 0.9}[kind], "tint": tint(kind, y.rnd / 7)}
	var l: Vector2 = pts[0]
	var r: Vector2 = pts[1]
	var d := (r - l).normalized()
	var long := l.distance_to(r)
	# The way to the door, and an open side where the driveway goes in.
	var door := lerpf(-l.dot(d) + (c + x * lerpf(y.x0, y.x1, 0.5)).dot(d), long * 0.5, 0.3)
	if y.bi < w.own and not w.plans[y.bi].is_empty():
		door = ((w.plans[y.bi].c as Vector2) - l).dot(d)
	door = clampf(door, 1.2, long - 1.2)
	var gates := []
	var a := l + d * (door - 0.55)
	var b := l + d * (door + 0.55)
	if _share(y.rnd, 12) < 0.65:
		gates.append([a, b, -1])
	var from := 0.0
	var to := long
	if garage < 0:
		from = 3.0
	elif garage > 0:
		to = long - 3.0
	var legs := []
	legs.append([at[0][0], l])
	if door - 0.55 - from > 0.5:
		legs.append([l + d * from, a])
	if to - door - 0.55 > 0.5:
		legs.append([b, l + d * to])
	legs.append([r, at[1][0]])
	_emit(out, w, y, legs, gates, style, done)
	w.settle(PackedVector2Array([l, at[0][0], at[1][0], r]))


# ------------------------------------------------------------------ cutting it to what is there

## Adds legs of fence where there is room for them and no other fence.
static func _emit(out: Dictionary, w: World, y: Dictionary, legs: Array, gates: Array, style: Dictionary, done: Dictionary) -> void:
	# Leave out what a neighbour has built already.
	var lines := []                  # polylines
	for leg: Array in legs:
		for part: Array in _without(done, leg[0], leg[1]):
			if not lines.is_empty() and lines[lines.size() - 1][-1].distance_to(part[0]) < 0.02:
				lines[lines.size() - 1].append(part[1])
			else:
				lines.append(PackedVector2Array(part))
	# Where it now stops short of the neighbour's fence, it goes on to there.
	for l: PackedVector2Array in lines:
		for e in 2:
			var i := 0 if e == 0 else l.size() - 1
			var way := (l[i] - l[1 if e == 0 else i - 1]).normalized()
			var to := _meets(done, l[i], way)
			if to != l[i]:
				l[i] = to
	for leg: Array in legs:
		_enter(done, leg[0], leg[1])
	gates = gates.filter(func(g): return _free_of(done, g[0], g[1]))
	for g: Array in gates:
		_enter(done, g[0], g[1])
	if y.bi >= w.own:
		return
	var box := Rect2(y.c, Vector2.ZERO)
	for l: PackedVector2Array in lines:
		for p in l:
			box = box.expand(p)
	box = box.grow(1.0)
	var cuts := _obstacles(w, box)
	cuts.append_array(w.t.get("decks", []).filter(func(d): return box.intersects(StreetEdges._box(d))))
	for cy in range(floori(box.position.y / 16.0), floori(box.end.y / 16.0) + 1):
		for cx in range(floori(box.position.x / 16.0), floori(box.end.x / 16.0) + 1):
			for yard: PackedVector2Array in w.taken.get(Vector2i(cx, cy), []):
				if not yard in cuts:
					cuts.append(yard)
	var kept := lines
	for cut: PackedVector2Array in cuts:
		var next := []
		for l: PackedVector2Array in kept:
			next.append_array(Geometry2D.clip_polyline_with_polygon(l, cut))
		kept = next
	var open := []
	for l: PackedVector2Array in kept:
		open.append_array(_off_walls(w, l))
	for l: PackedVector2Array in open:
		for part in _dry(w.t, l):
			var long := 0.0
			for q in part.size() - 1:
				long += part[q].distance_to(part[q + 1])
			if long > 0.45:
				out.runs.append({"kind": style.kind, "high": style.high, "tint": style.tint, "pts": part})
	for g: Array in gates:
		var a: Vector2 = g[0]
		var b: Vector2 = g[1]
		var mid := (a + b) * 0.5
		if cuts.any(func(p): return Geometry2D.is_point_in_polygon(mid, p) or Geometry2D.is_point_in_polygon(a, p) and Geometry2D.is_point_in_polygon(b, p)):
			continue
		if absf(MapTileBuilder.height_at(w.t, a.x, a.y) - MapTileBuilder.height_at(w.t, b.x, b.y)) > 0.35:
			continue
		var kind: int = style.kind
		var own: bool = FenceKit.GATE_OF[kind] == kind
		out.gates.append({"kind": kind, "high": style.high if own else 1.3, "tint": style.tint if own else Color(0.06, 0.06, 0.065), "a": a, "b": b,
			"side": g[2], "id": _hash(w.t, a, 5)})


## Buildings, roads, paths and rails in a box, as polygons to keep clear of.
static func _obstacles(w: World, box: Rect2) -> Array:
	var out := []
	var seen := {}
	for cy in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
		for cx in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
			for bi: int in w.cells.get(Vector2i(cx, cy), []):
				if not seen.has(bi):
					seen[bi] = true
					out.append(w.rings[bi])
	for set in 2:
		var list: Array = w.streets if set == 0 else w.lanes
		var grid: Dictionary = w.street_at if set == 0 else w.lane_at
		var more := StreetEdges.LAWN + StreetEdges.WALK + 0.4 if set == 0 else 0.45
		var near := {}
		var wide := box.grow(more if set == 0 else 0.0)
		for cy in range(floori(wide.position.y / 16.0), floori(wide.end.y / 16.0) + 1):
			for cx in range(floori(wide.position.x / 16.0), floori(wide.end.x / 16.0) + 1):
				var ids: PackedInt32Array = grid.get(Vector2i(cx, cy), PackedInt32Array())
				for e in range(0, ids.size(), 2):
					near[ids[e]] = true
		for id: int in near:
			var l: Dictionary = list[id]
			if not l.has("clear"):
				var half: float = l.half + more
				if set == 0 and w.town.at(l.pts[l.pts.size() / 2]) < StreetEdges.WALKS:
					half = l.half + 2.0
				elif l.c == "rail":
					half = l.half + 2.5
				l["clear"] = []
				for shape in StreetEdges._road_shapes(l.pts, half):
					l.clear.append([StreetEdges._box(shape), shape])
			for shape: Array in l.clear:
				if box.intersects(shape[0]):
					out.append(shape[1])
	return out


## Leaves out what runs right along a wall: there the building is the fence.
static func _off_walls(w: World, line: PackedVector2Array) -> Array:
	var out := []
	var now := PackedVector2Array()
	for q in line.size() - 1:
		var a := line[q]
		var b := line[q + 1]
		var long := a.distance_to(b)
		if long < 0.05:
			continue
		var d := (b - a) / long
		var free := [[0.0, long]]
		var box := Rect2(a, Vector2.ZERO).expand(b).grow(AT_WALL)
		for cy in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
			for cx in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
				for bi: int in w.cells.get(Vector2i(cx, cy), []):
					var ring: PackedVector2Array = w.rings[bi]
					for e in ring.size():
						var p := ring[e] - a
						var r := ring[(e + 1) % ring.size()] - a
						if absf(p.cross(d)) < AT_WALL and absf(r.cross(d)) < AT_WALL and p.distance_to(r) > 0.8:
							free = InteriorBuilder._cut(free, minf(p.dot(d), r.dot(d)), maxf(p.dot(d), r.dot(d)))
		for iv: Array in free:
			var from: Vector2 = a + d * iv[0]
			if now.is_empty() or iv[0] > 0.0 or now[-1].distance_to(a) > 0.02:
				if now.size() > 1:
					out.append(now)
				now = PackedVector2Array([from])
			now.append(a + d * iv[1])
	if now.size() > 1:
		out.append(now)
	return out


## Cuts a line where there is water or where it is too steep.
static func _dry(t: Dictionary, line: PackedVector2Array) -> Array:
	var out := []
	var now := PackedVector2Array()
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	for q in line.size() - 1:
		var a := line[q]
		var b := line[q + 1]
		var n := maxi(1, ceili(a.distance_to(b) / 3.5))
		for k in n:
			var p0 := a.lerp(b, float(k) / n)
			var p1 := a.lerp(b, float(k + 1) / n)
			var p := (p0 + p1) * 0.5
			var code := lc[clampi(int(p.y / TILE * m), 0, m - 1) * m + clampi(int(p.x / TILE * m), 0, m - 1)] & 127
			if code == GroundPaint.WATER or code == GroundPaint.BANK or \
					absf(MapTileBuilder.height_at(t, p0.x, p0.y) - MapTileBuilder.height_at(t, p1.x, p1.y)) > 0.7 * p0.distance_to(p1) + 0.1:
				if not now.is_empty():
					if now[now.size() - 1] != p0:
						now.append(p0)
					out.append(now)
					now = PackedVector2Array()
				continue
			if now.is_empty():
				now.append(p0)
			if k == n - 1:
				now.append(b)
	if now.size() > 1:
		out.append(now)
	return out


# ------------------------------------------------------------------ fences that are there

static func _enter(done: Dictionary, a: Vector2, b: Vector2, mapped := false) -> void:
	var wide := Vector2.ONE * (NEAR_MAPPED if mapped else MOVED)
	var steps := maxi(1, ceili(a.distance_to(b) / 5.0))
	var last := []
	for e in steps:
		var p0 := a.lerp(b, float(e) / steps)
		var p1 := a.lerp(b, float(e + 1) / steps)
		var lo := (p0.min(p1) - wide) / StreetEdges.CELL
		var up := (p0.max(p1) + wide) / StreetEdges.CELL
		for y in range(floori(lo.y), floori(up.y) + 1):
			for x in range(floori(lo.x), floori(up.x) + 1):
				var key := Vector2i(x, y)
				if key in last:
					continue
				last.append(key)
				if not done.has(key):
					done[key] = []
				done[key].append([a, b, mapped])


## The parts of a to b that have no other fence beside them: [[from, to], ...].
static func _without(done: Dictionary, a: Vector2, b: Vector2) -> Array:
	var long := a.distance_to(b)
	if long < 0.05:
		return []
	var d := (b - a) / long
	var free := [[0.0, long]]
	var seen := {}
	var steps := ceili(long / 6.0)
	for e in steps + 1:
		var key := Vector2i((a.lerp(b, float(e) / steps) / StreetEdges.CELL).floor())
		if seen.has(key):
			continue
		seen[key] = true
		for it: Array in done.get(key, []):
			var p: Vector2 = it[0]
			var q: Vector2 = it[1]
			var way := (q - p).normalized()
			if absf(way.dot(d)) < 0.94:
				continue
			var off := absf(((p + q) * 0.5 - a).cross(d))
			if off > (NEAR_MAPPED if it[2] else MOVED):
				continue
			var s0 := (p - a).dot(d)
			var s1 := (q - a).dot(d)
			free = InteriorBuilder._cut(free, minf(s0, s1) - 0.05, maxf(s0, s1) + 0.05)
	return free.filter(func(iv): return iv[1] - iv[0] > 0.25).map(func(iv): return [a + d * iv[0], a + d * iv[1]])


## The nearest place on another fence straight ahead of p, or p.
static func _meets(done: Dictionary, p: Vector2, way: Vector2) -> Vector2:
	var out := p
	var best := MOVED + 0.1
	for it: Array in done.get(Vector2i((p / StreetEdges.CELL).floor()), []):
		var at: Variant = Geometry2D.segment_intersects_segment(p - way * 0.01, p + way * best, it[0], it[1])
		if at != null and absf(((it[1] - it[0]) as Vector2).normalized().dot(way)) < 0.8:
			best = p.distance_to(at)
			out = at
	return out


## No gate where the fence of somebody else goes through.
static func _free_of(done: Dictionary, a: Vector2, b: Vector2) -> bool:
	var parts := _without(done, a, b)
	return parts.size() == 1 and (parts[0][0] as Vector2).distance_to(parts[0][1]) > a.distance_to(b) - 0.3
