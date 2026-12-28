class_name Farmyards
extends RefCounted
## Farms: which of the buildings out in the country are barns, sheds and chicken coops, what kind of barn each is, and
## what stands round them: silos, grain bins, a tractor, wagons, a windmill, a paddock. The map knows the outlines of the
## buildings but hardly ever says that one is a barn. A group of buildings with farm land round it is a farm; the one
## that lies best to the road is the house, the others get their kind from their size and shape. BarnKit draws them
## instead of MapTileBuilder, BarnInside what is in them (FarmStreamer). Always the same ones at the same places.
## Safe on worker threads.
##
## A farm: {"id", "p": its middle, "reach", "house": a building or -1, "barns": [...], "silos": [...], "props": [...], "coops": [...]}
## A barn (also as `farm` in its building): {"bi", "type", "parts": rectangles, the biggest first, "floor", "low": the lowest ground
##   round it, "doors", "wall", "trim", "roof": colours, "metal": sheet metal instead of boards and shingles, "old": 0 to 1, "seed"}
## A rectangle: {"c": middle, "u": along its long side, "hl", "hw": half its length and width}. In the space of a barn x runs
## along the ridge, y up from its floor, z to the front.

const COUNTRY := 0.5             ## StreetData.town: from here on nobody farms
const LINK := 32.0               ## buildings this close belong together
const HOUSES := ["house", "detached", "bungalow", "farm", "cabin", "residential", "static_caravan", "semidetached_house"]
const BARNS := ["barn", "stable", "cowshed", "farm_auxiliary", "sty", "chicken_coop"]
const OTHERS := ["", "shed", "garage", "garages", "carport", "silo", "storage_tank", "service", "industrial", "warehouse", "outbuilding", "agricultural", "hut"]
const TAKEN := ["mcf", "amt", "hosp", "mall", "vv", "weed", "sky", "ways", "finish"]    ## buildings that are something else already
const NOT_ROADS := ["service", "track", "path", "footway", "cycleway", "steps", "bridleway", "rail", "driveway", "pedestrian", "alley"]

const RED := [Color(0.47, 0.12, 0.09), Color(0.52, 0.16, 0.11), Color(0.42, 0.13, 0.10), Color(0.55, 0.20, 0.14)]
const WHITE := [Color(0.84, 0.83, 0.79), Color(0.78, 0.77, 0.72)]
const BARE := [Color(0.50, 0.46, 0.41), Color(0.44, 0.40, 0.36), Color(0.56, 0.50, 0.42)]
const OTHER_PAINT := [Color(0.30, 0.38, 0.26), Color(0.36, 0.24, 0.16), Color(0.72, 0.60, 0.30)]
const SHEETS := [Color(0.82, 0.83, 0.81), Color(0.82, 0.83, 0.81), Color(0.72, 0.65, 0.52), Color(0.60, 0.62, 0.62), Color(0.50, 0.15, 0.12), Color(0.38, 0.47, 0.42), Color(0.34, 0.42, 0.52)]
const SHEET_ROOFS := [Color(0.62, 0.64, 0.64), Color(0.82, 0.83, 0.82), Color(0.20, 0.33, 0.24), Color(0.44, 0.15, 0.12), Color(0.34, 0.28, 0.23), Color(0.22, 0.30, 0.42)]


# ------------------------------------------------------------------ which buildings

## Leaves the farms in t.farms and marks their barns. After GroundPaint.layers() and before the buildings are planned.
static func prepare(t: Dictionary, listings: Dictionary, occ: Dictionary) -> void:
	t["farms"] = []
	var buildings: Array = t.vec.get("buildings", [])
	if buildings.is_empty() or t.get("open_water", false):
		return
	var town := StreetData.town(t.i, t.j)
	var list := []
	for bi in buildings.size():
		var b: Dictionary = buildings[bi]
		var cls := String(b.c)
		if not (b.i as Array).is_empty() or not (cls in HOUSES or cls in BARNS or cls in OTHERS) or TAKEN.any(func(k): return b.has(k)):
			continue
		if (listings.get(bi, []) as Array).any(func(l): return not String(l.k) in ["", "farm"]):
			continue
		var ring := InteriorBuilder._ring(b)
		if ring.size() < 3:
			continue
		var x := box_of(ring)
		if town.at(x.c) > COUNTRY:
			continue
		x["bi"] = bi
		x["cls"] = cls
		list.append(x)
	var group := range(list.size())
	for a in list.size():
		for b in a:
			var far: float = (list[a].c as Vector2).distance_to(list[b].c) - list[a].hl * 0.8 - list[b].hl * 0.8
			if far < LINK:
				var from := _root(group, a)
				var to := _root(group, b)
				group[from] = to
	var groups := {}
	for a in list.size():
		var r := _root(group, a)
		groups[r] = groups.get(r, []) + [list[a]]
	for r: int in groups:
		_farm(t, groups[r], buildings, occ)


static func _root(group: Array, a: int) -> int:
	while group[a] != a:
		a = group[a]
	return a


## The smallest rectangle round an outline, and how much of it the outline fills. "round": it is one of the circles
## that silos and grain bins are on the map.
static func box_of(ring: PackedVector2Array) -> Dictionary:
	var best := {}
	var n := ring.size()
	var around := 0.0
	for q in n:
		var d := ring[(q + 1) % n] - ring[q]
		around += d.length()
		if d.length() < 1.5 and not best.is_empty():
			continue
		var u := d.normalized()
		var lo := Vector2(INF, INF)
		var up := -lo
		for p in ring:
			var o := Vector2(p.dot(u), p.dot(u.orthogonal()))
			lo = lo.min(o)
			up = up.max(o)
		var size := up - lo
		if best.is_empty() or size.x * size.y < best.all - 0.01:
			var c := (lo + up) * 0.5
			best = {"all": size.x * size.y, "c": u * c.x + u.orthogonal() * c.y, "u": u if size.x >= size.y else u.orthogonal(),
				"hl": maxf(size.x, size.y) * 0.5, "hw": minf(size.x, size.y) * 0.5}
	var area := absf(InteriorBuilder._signed_area(ring))
	best["area"] = area
	best["fill"] = area / maxf(best.all, 0.01)
	best["round"] = n >= 8 and area > 5.0 and 4.0 * PI * area / (around * around) > 0.93
	return best


## An outline as up to three rectangles, the biggest first: the main barn and what was built onto it.
static func rectangles(ring: PackedVector2Array, x: Dictionary) -> Array:
	var whole := {"c": x.c, "u": x.u, "hl": x.hl, "hw": x.hw}
	if x.fill > 0.86 or ring.size() < 6 or ring.size() > 16:
		return [whole]
	var u: Vector2 = x.u
	var w := u.orthogonal()
	var xs := []
	var ys := []
	var flat := PackedVector2Array()
	for p in ring:
		var o := Vector2((p - (x.c as Vector2)).dot(u), (p - (x.c as Vector2)).dot(w))
		flat.append(o)
		if not xs.any(func(k): return absf(k - o.x) < 0.9):
			xs.append(o.x)
		if not ys.any(func(k): return absf(k - o.y) < 0.9):
			ys.append(o.y)
	xs.sort()
	ys.sort()
	var free := {}
	for a in xs.size() - 1:
		for b in ys.size() - 1:
			if Geometry2D.is_point_in_polygon(Vector2(xs[a] + xs[a + 1], ys[b] + ys[b + 1]) * 0.5, flat):
				free[Vector2i(a, b)] = true
	var out := []
	for _n in 3:
		var best := Rect2i()
		var most := 0.0
		for a0 in xs.size() - 1:
			for b0 in ys.size() - 1:
				var high := ys.size() - 1
				for a1 in range(a0, xs.size() - 1):
					var b1 := b0
					while b1 < high and free.has(Vector2i(a1, b1)):
						b1 += 1
					high = b1
					if high == b0:
						break
					var side := Vector2(xs[a1 + 1] - xs[a0], ys[high] - ys[b0])
					if side.x * side.y > most and minf(side.x, side.y) > 3.2:
						most = side.x * side.y
						best = Rect2i(a0, b0, a1 - a0 + 1, high - b0)
		if most < 16.0:
			break
		for a in range(best.position.x, best.end.x):
			for b in range(best.position.y, best.end.y):
				free.erase(Vector2i(a, b))
		var lo := Vector2(xs[best.position.x], ys[best.position.y])
		var up := Vector2(xs[best.end.x], ys[best.end.y])
		var size := up - lo
		var c := (lo + up) * 0.5
		out.append({"c": (x.c as Vector2) + u * c.x + w * c.y, "u": u if size.x >= size.y else w, "hl": maxf(size.x, size.y) * 0.5, "hw": minf(size.x, size.y) * 0.5})
	return out if not out.is_empty() else [whole]


static func _farm(t: Dictionary, group: Array, buildings: Array, occ: Dictionary) -> void:
	var mid := Vector2.ZERO
	var weight := 0.0
	var sure := false
	for x: Dictionary in group:
		mid += (x.c as Vector2) * x.area
		weight += x.area
		sure = sure or x.cls in BARNS
	mid /= weight
	var around := 0
	for q in 24:
		around += int(FarmData.at(t, (mid + Vector2.from_angle(q * 2.39996) * (45.0 + q * 4.6)).clamp(Vector2.ZERO, Vector2(999.0, 999.0))) > 0)
	if around < (3 if sure else 7):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([t.i, t.j, roundi(mid.x), roundi(mid.y), "farm"])
	var roads: Array = t.vec.get("roads", []).filter(func(r): return not String(r.c) in NOT_ROADS and not String(r.c).begins_with("water"))
	for x: Dictionary in group:
		x["road"] = _road(roads, x.c)
	# The house.
	var house := -1
	for n in group.size():
		if group[n].cls in HOUSES and (house < 0 or group[n].road < group[house].road):
			house = n
	if house < 0:
		var least := 95.0 if group.size() == 1 else 400.0
		for n in group.size():
			var x: Dictionary = group[n]
			if x.area < 55.0 or x.area > 420.0 or x.hw < 2.6 or x.hw > 10.0 or x.round or x.cls in BARNS:
				continue
			var cost: float = x.road + absf(x.area - 150.0) * 0.16 + (30.0 if x.hl > x.hw * 2.3 else 0.0)
			if cost < least:
				least = cost
				house = n
	var home: Vector2 = group[house].c if house >= 0 else mid
	var rest := []
	for n in group.size():
		if n != house and not group[n].cls in HOUSES:
			rest.append(group[n])
	var big := rest.filter(func(x): return x.area >= 75.0 and not x.round)
	var f := {"id": "f_%d_%d_%d" % [t.i, t.j, (t.farms as Array).size()], "p": mid, "home": home, "reach": 0.0, "house": group[house].bi if house >= 0 else -1,
		"barns": [], "silos": [], "props": [], "coops": [], "seed": rng.randi(), "farmed": around}
	for x: Dictionary in group:
		f.reach = maxf(f.reach, (x.c as Vector2).distance_to(mid) + x.hl)
	# The old barn: the one with the right size for it.
	var old := -1
	var best := INF
	for n in big.size():
		var x: Dictionary = big[n]
		if x.area > 105.0 and x.hw > 3.9 and x.hw < 9.5 and x.hl < 22.0 and x.hl < x.hw * 2.9:
			var cost: float = absf(x.area - 230.0) + (0.0 if x.cls in BARNS else 40.0)
			if cost < best:
				best = cost
				old = n
	if old >= 0 and rng.randf() > (0.9 if big.size() > 1 or sure else 0.5):
		old = -1
	var paint := rng.randf()
	var sheet: Color = SHEETS[rng.randi() % SHEETS.size()]
	var sheet_roof: Color = SHEET_ROOFS[rng.randi() % SHEET_ROOFS.size()]
	for n in rest.size():
		var x: Dictionary = rest[n]
		var b: Dictionary = buildings[x.bi]
		if x.round:
			if x.area > 9.0:
				f.silos.append({"p": x.c, "r": sqrt(x.area / PI), "bi": x.bi, "seed": rng.randi()})
				b["farm"] = f.silos[-1]
			continue
		var is_old: bool = old >= 0 and is_same(x, big[old])
		var type := _type(x, is_old, f, rng)
		if type == "":
			if x.cls == "":
				b.c = "garage" if x.area > 24.0 else "shed"
			continue
		var made := is_old or type in ["coop", "crib", "hut"]
		var worn := rng.randf_range(0.15, 0.75) if made else rng.randf_range(0.0, 0.35)
		if group.size() == 1 and house < 0:
			worn = rng.randf_range(0.5, 1.0)                  # alone out in a field
		var roll := rng.randf() if not is_old else paint
		var wall: Color = sheet if rng.randf() < 0.7 else SHEETS[rng.randi() % SHEETS.size()]
		if made:
			wall = RED[rng.randi() % RED.size()] if roll < 0.56 else WHITE[rng.randi() % 2] if roll < 0.74 else BARE[rng.randi() % 3] if roll < 0.93 else OTHER_PAINT[rng.randi() % 3]
		var barn := {"bi": x.bi, "type": type, "parts": rectangles(InteriorBuilder._ring(b), x), "metal": not made, "old": worn, "seed": rng.randi(), "area": x.area,
			"wall": wall, "bare": made and roll >= 0.74 and roll < 0.93, "trim": WHITE[0] if not made or roll < 0.56 or roll >= 0.93 else BARE[0] if roll >= 0.74 else [WHITE[0], Color(0.24, 0.33, 0.25), RED[0]][rng.randi() % 3],
			"tin": not made or rng.randf() < 0.45, "roof": sheet_roof if not made else SHEET_ROOFS[rng.randi() % SHEET_ROOFS.size()], "id": "%s_%d" % [f.id, n]}
		_place(t, barn, home, occ)
		b["farm"] = barn
		f.barns.append(barn)
	if f.barns.is_empty():
		return
	(t.farms as Array).append(f)
	_silos(t, f, occ, roads, rng)
	_trodden(t, f)


static func _road(roads: Array, p: Vector2) -> float:
	var best := 400.0
	for rd: Dictionary in roads:
		var l: Array = rd.p
		for q in range(0, l.size() - 3, 3):
			var a := Vector2(l[q], l[q + 1])
			if absf(a.x - p.x) > best + 200.0 or absf(a.y - p.y) > best + 200.0:
				continue
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, a, Vector2(l[q + 3], l[q + 4])).distance_to(p))
	return best


## "": an ordinary garage or shed.
static func _type(x: Dictionary, is_old: bool, f: Dictionary, rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	if x.hw < 1.3:
		return ""
	if is_old:
		return "gambrel" if roll < 0.56 else "gable" if roll < 0.90 else "round"
	if x.area < 26.0:
		return "coop" if x.cls == "chicken_coop" or roll < 0.42 else "hut" if roll < 0.65 else ""
	if x.area < 75.0:
		if x.cls in ["garage", "garages", "carport"] or (x.c as Vector2).distance_to(f.home) < 26.0 and roll < 0.7 and x.cls not in BARNS:
			return ""
		return "crib" if x.hl > x.hw * 1.6 and roll < 0.32 else "coop" if roll < 0.50 else "hut"
	if x.hl > 17.0 and x.hw > 9.5 and x.hw < 24.0 and roll < 0.75:
		return "cows"
	if x.hl > 21.0 and x.hl > x.hw * 3.0:
		return "long"
	return "pole"


# ------------------------------------------------------------------ where the doors are

## The four sides of a rectangle: way out, half the length of the side.
static func sides(r: Dictionary) -> Array:
	var u: Vector2 = r.u
	var w := Vector2(-u.y, u.x)
	return [[w, r.hl, r.hw], [-w, r.hl, r.hw], [u, r.hw, r.hl], [-u, r.hw, r.hl]]


static func _place(t: Dictionary, barn: Dictionary, home: Vector2, occ: Dictionary) -> void:
	var r: Dictionary = barn.parts[0]
	var u: Vector2 = r.u
	var w := Vector2(-u.y, u.x)
	var high := -INF
	var low := INF
	for a in range(-3, 4):
		for b in range(-2, 3):
			var p: Vector2 = (r.c as Vector2) + u * (r.hl * a / 3.0) + w * (r.hw * b / 2.0)
			var h := MapTileBuilder.height_at(t, p.x, p.y)
			high = maxf(high, h)
			low = minf(low, h)
	barn["floor"] = high + 0.05
	barn["low"] = low
	var long: bool = barn.type in ["long", "cows"]
	var order := []
	var all := sides(r)
	for s in 4:
		var out: Vector2 = all[s][0]
		var at: Vector2 = (r.c as Vector2) + out * (float(all[s][2]) + 2.5)
		var cost := (float(barn.floor) - MapTileBuilder.height_at(t, at.x, at.y)) * 2.2 - (home - (r.c as Vector2)).normalized().dot(out) * 1.2
		if InteriorBuilder._inside_other(occ, at, -1) or InteriorBuilder._inside_other(occ, at + out * 2.5, -1):
			cost += 20.0
		if barn.parts.size() > 1 and barn.parts.slice(1).any(func(o): return inside(o, at)):
			cost += 20.0
		if long and s < 2:
			cost += 8.0
		elif barn.type in ["gambrel", "gable"] and s >= 2:
			cost += 1.0
		elif barn.type in ["pole", "round"] and s < 2:
			cost += 0.7
		order.append([cost, s])
	order.sort_custom(func(a, b): return a[0] < b[0])
	barn["way_in"] = order[0][1]
	barn["way_out"] = order[1][1] if order[1][0] < 10.0 else -1
	if long:
		barn.way_out = (barn.way_in as int) ^ 1


static func inside(r: Dictionary, p: Vector2, more := 0.0) -> bool:
	var d := p - (r.c as Vector2)
	return absf(d.dot(r.u)) < r.hl + more and absf(d.dot((r.u as Vector2).orthogonal())) < r.hw + more


## From the space of a barn's rectangle to the tile.
static func space(r: Dictionary, floor_: float) -> Transform3D:
	var u: Vector2 = r.u
	return Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(-u.y, 0, u.x)), Vector3(r.c.x, floor_, r.c.y))


# ------------------------------------------------------------------ silos

static func _silos(t: Dictionary, f: Dictionary, occ: Dictionary, roads: Array, rng: RandomNumberGenerator) -> void:
	var main: Dictionary = f.barns[0]
	for b: Dictionary in f.barns:
		if b.type in ["gambrel", "round"] and not main.type in ["gambrel", "round"] or b.type == "cows" and main.type != "cows":
			main = b
	if f.silos.is_empty():
		var r: Dictionary = main.parts[0]
		var many := 0
		if main.type in ["gambrel", "round", "gable"] and f.farmed > 10 and r.hl > 7.0:
			many = 0 if rng.randf() < 0.32 else 1 if rng.randf() < 0.72 else 2
		elif main.type == "cows":
			many = 1 + rng.randi() % 3
		var side := rng.randi() % 4
		for n in many:
			var rad := rng.randf_range(2.1, 3.1) if main.type != "cows" else rng.randf_range(2.8, 3.7)
			for q in 4:
				var s: Array = sides(r)[(side + q) % 4]
				if (side + q) % 4 == main.way_in or (side + q) % 4 == main.way_out and main.type == "cows":
					continue
				var along := (s[0] as Vector2).orthogonal()
				var p: Vector2 = (r.c as Vector2) + (s[0] as Vector2) * (float(s[2]) + rad + 0.6) + along * (float(s[1]) * rng.randf_range(-0.7, 0.7))
				if _clear(t, f, occ, roads, p, rad + 0.5):
					f.silos.append({"p": p, "r": rad, "bi": -1, "seed": rng.randi(), "high": rng.randf_range(3.6, 5.4) * rad + 2.0,
						"type": "blue" if (main.type == "cows" or main.type == "gambrel") and rng.randf() < 0.22 else "stave"})
					break
		# Steel bins for the grain.
		if f.barns.any(func(b): return b.type == "pole") and main.type != "cows" and rng.randf() < 0.5:
			var from: Dictionary = f.barns.filter(func(b): return b.type == "pole")[0].parts[0]
			var a := rng.randf() * TAU
			var rad := rng.randf_range(2.7, 5.0)
			for q in 14:
				var p: Vector2 = (from.c as Vector2) + Vector2.from_angle(a + q * 0.45) * (from.hl + rad + 3.0 + q * 0.9)
				var along := Vector2.from_angle(a + q * 0.45 + PI * 0.5)
				var row := 1 + rng.randi() % 4
				var free := 0
				while free < row and _clear(t, f, occ, roads, p + along * free * (rad * 2.0 + 0.9), rad + 0.6):
					free += 1
				if free == 0:
					continue
				for k in free:
					f.silos.append({"p": p + along * k * (rad * 2.0 + 0.9), "r": rad, "bi": -1, "seed": rng.randi(), "high": rad * rng.randf_range(1.5, 2.1) + 1.0, "type": "bin"})
				break
	for s: Dictionary in f.silos:
		if not s.has("type"):
			# From the map: how big it is says what it is.
			var narrow: bool = s.r < 3.3 and f.barns.any(func(b): return b.type in ["gambrel", "round", "gable", "cows"])
			s["type"] = "tank" if s.r > 11.0 else "stave" if narrow else "bin"
			s["high"] = 3.4 if s.type == "tank" else s.r * 4.4 + 2.0 if narrow else s.r * lerpf(1.9, 1.0, clampf((s.r - 3.0) / 6.0, 0.0, 1.0)) + 1.0
		s["y"] = MapTileBuilder.height_at(t, s.p.x, s.p.y)
		f.reach = maxf(f.reach, (s.p as Vector2).distance_to(f.p) + s.r)
		_keep_clear(t, s.p, s.r + 1.2)


## Nothing built, no road, no silo here, and in this tile.
static func _clear(t: Dictionary, f: Dictionary, occ: Dictionary, roads: Array, p: Vector2, r: float) -> bool:
	if p.x < r + 1.0 or p.y < r + 1.0 or p.x > 999.0 - r or p.y > 999.0 - r:
		return false
	for q in 8:
		if InteriorBuilder._inside_other(occ, p + Vector2.from_angle(q * TAU / 8.0) * r, -1):
			return false
	if InteriorBuilder._inside_other(occ, p, -1) or Bunkers._cover_at(t, p) in [GroundPaint.WATER, GroundPaint.BANK]:
		return false
	for s: Dictionary in f.silos + f.props:
		if (s.p as Vector2).distance_to(p) < s.r + r:
			return false
	for b: Dictionary in f.barns:
		# Not before a door either.
		for way: int in [b.way_in, b.way_out]:
			if way >= 0:
				var s: Array = sides(b.parts[0])[way]
				if ((b.parts[0].c as Vector2) + (s[0] as Vector2) * (float(s[2]) + 4.0)).distance_to(p) < r + 3.5:
					return false
	return not Bunkers._road_near(t.vec.get("roads", []), p, r + 2.6)


## No trees, no crops.
static func _keep_clear(t: Dictionary, p: Vector2, r: float) -> void:
	_cells(t, p, r, func(c: Array) -> void:
		c[0] = GroundPaint.YARD | GroundPaint.NO_VEG
		c[1] = GroundPaint.G.GRAVEL)


## `change` gets [land cover, texture] of every cell round a place and may change them.
static func _cells(t: Dictionary, p: Vector2, r: float, change: Callable) -> void:
	var m: int = t.m
	var cell := 1000.0 / m
	var lc: PackedByteArray = t.lc
	var layers: PackedByteArray = t.layers
	var crops: PackedByteArray = t.crops
	for y in range(maxi(int((p.y - r) / cell), 0), mini(int((p.y + r) / cell), m - 1) + 1):
		for x in range(maxi(int((p.x - r) / cell), 0), mini(int((p.x + r) / cell), m - 1) + 1):
			if Vector2((x + 0.5) * cell, (y + 0.5) * cell).distance_to(p) < r:
				var at := y * m + x
				var box := [lc[at], layers[at]]
				change.call(box)
				if box[0] != lc[at] or box[1] != layers[at]:
					lc[at] = box[0]
					layers[at] = box[1]
					crops[at] = 0
	t["lc"] = lc
	t["layers"] = layers
	t["crops"] = crops


## Earth and gravel where people and machines go: before the doors and between the barns.
static func _trodden(t: Dictionary, f: Dictionary) -> void:
	var soft := [GroundPaint.CROP, GroundPaint.MEADOW, GroundPaint.YARD, GroundPaint.LAWN, GroundPaint.SHRUB, GroundPaint.SCRUB, GroundPaint.TREE, GroundPaint.GARDEN_TREE]
	var spots := []
	for b: Dictionary in f.barns:
		if b.type in ["coop", "hut", "crib"]:
			continue
		for way: int in [b.way_in, b.way_out]:
			if way < 0:
				continue
			var s: Array = sides(b.parts[0])[way]
			var door: Vector2 = (b.parts[0].c as Vector2) + (s[0] as Vector2) * (float(s[2]) + 3.5)
			spots.append([door, 6.5])
			if way == b.way_in and f.house >= 0:
				# Towards the house, but not up to it.
				var to: Vector2 = f.home
				var far := door.distance_to(to)
				var k := 5.0
				while k < minf(far - 16.0, 60.0):
					spots.append([door.lerp(to, k / far), 3.4])
					k += 4.0
	for s: Array in spots:
		_cells(t, s[0], s[1], func(c: Array) -> void:
			if (int(c[0]) & 127) in soft and not int(c[0]) & GroundPaint.NO_VEG:
				c[0] = GroundPaint.YARD
				c[1] = GroundPaint.G.DIRT if (int(s[0].x) + int(s[0].y)) % 3 else GroundPaint.G.GRAVEL)
