class_name BoatSpots
extends RefCounted
## Which houses at the water own canoes and kayaks, and where those lie: with the nose on the shore, pulled up on the bank,
## turned over, or in the yard, some on a rack. The same in every game. Safe on worker threads.

const FAR := 85.0                    ## from the middle of a house to its shore, meters
const CELL := 32.0
const STREET := 2.6                  ## half width from which a road counts as one: nobody has their beach across it
const HIGHEST := 3.5                 ## a bank higher above the water than this is too steep to use
const LEAST := 900.0                 ## square meters: smaller ponds have no boats
## How many of the houses at the water have boats: on a Great Lake, a lake, a pond, a river.
const SHARE := {"g": 0.30, "l": 0.42, "p": 0.18, "r": 0.32}
## How many have a boat with a motor, at a dock where the water is deep enough for one.
const MOTORS := {"g": 0.16, "l": 0.46, "p": 0.10, "r": 0.18}
const DOCK := 24.0                   ## no dock is longer, meters
const PLANK := 1.2                   ## and so wide they are

var t: Dictionary
var occ: Dictionary
var ride: Dictionary
var trunks: Dictionary
var runs: Array
var shores := []                     ## [a, b, kind], a to b tile-local
var by := {}                         ## CELL -> shores
var fences := {}                     ## 16 m cell -> [a, b, ...], made when the first house needs it
var out := []


## [{"id", "kind", "look", "number", "wear", "at": tile-local, "yaw", "how": see Boat}, ...]
static func plan(tile: Dictionary, occ_: Dictionary, plans: Array, ride_: Dictionary, runs_: Array, trunks_: Dictionary) -> Array:
	if tile.get("open_water", false) or (ride_.water as Array).is_empty() or plans.is_empty():
		return []
	var p := BoatSpots.new()
	p.t = tile
	p.occ = occ_
	p.ride = ride_
	p.runs = runs_
	p.trunks = trunks_
	p._find_shores()
	if p.shores.is_empty():
		return []
	for bi in plans.size():
		if not plans[bi].is_empty() and String(plans[bi].get("kind", "")) == "house":
			p._house(bi)
	# Then the bigger ones with a motor, so that canoes lie where they always did.
	for bi in plans.size():
		if not plans[bi].is_empty() and String(plans[bi].get("kind", "")) == "house":
			p._dock(bi)
	return p.out


## The edges of the water that no second triangle shares.
func _find_shores() -> void:
	for wb: Dictionary in ride.water:
		var tri: PackedFloat32Array = wb.tri
		var area := 0.0
		var once := {}
		for q in range(0, tri.size(), 15):
			var c := [Vector2(tri[q], tri[q + 1]), Vector2(tri[q + 5], tri[q + 6]), Vector2(tri[q + 10], tri[q + 11])]
			area += absf((c[1] - c[0]).cross(c[2] - c[0])) * 0.5
			for e in 3:
				var a := Vector2i((c[e] * 100.0).round())
				var b := Vector2i((c[(e + 1) % 3] * 100.0).round())
				var key := Vector4i(a.x, a.y, b.x, b.y) if a < b else Vector4i(b.x, b.y, a.x, a.y)
				if once.has(key):
					once.erase(key)
				else:
					once[key] = true
		if area < LEAST:
			continue
		for key: Vector4i in once:
			var a := Vector2(key.x, key.y) / 100.0
			var b := Vector2(key.z, key.w) / 100.0
			if a.distance_to(b) < 0.05 or _at_rim(a, b):
				continue
			var id := shores.size()
			shores.append([a, b, wb.k])
			var lo := (a.min(b) / CELL).floor()
			var up := (a.max(b) / CELL).floor()
			for y in range(int(lo.y), int(up.y) + 1):
				for x in range(int(lo.x), int(up.x) + 1):
					var cell := Vector2i(x, y)
					if not by.has(cell):
						by[cell] = []
					by[cell].append(id)


## The end of the tile is no shore.
static func _at_rim(a: Vector2, b: Vector2) -> bool:
	for axis in 2:
		for rim: float in [0.0, 1000.0]:
			if absf(a[axis] - rim) < 0.3 and absf(b[axis] - rim) < 0.3:
				return true
	return false


## The nearest place on a shore: [distance, point, along the shore, kind], or [].
func _shore(p: Vector2, far: float) -> Array:
	var best := []
	var near := far
	var home := Vector2i((p / CELL).floor())
	var r := 0
	while (r - 1) * CELL < near:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				for id: int in by.get(home + Vector2i(x, y), []):
					var s: Array = shores[id]
					var at := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
					var d := at.distance_to(p)
					if d < near:
						near = d
						best = [d, at, ((s[1] as Vector2) - (s[0] as Vector2)).normalized(), s[2]]
		r += 1
	return best


func _wet(p: Vector2) -> PackedFloat32Array:
	return RideSurface.water_at(ride, p.x, p.y)


## How deep the water is at a point, less than 0 where the ground sticks out of it, -INF where there is none.
func _deep(p: Vector2) -> float:
	var w := _wet(p)
	return -INF if w.is_empty() else w[0] - MapTileBuilder.height_at(t, p.x, p.y)


## Where the water really begins: the ground of the map comes up out of it some meters before the mapped shore does.
## [point, towards the land, level] or [].
func _waterline(shore: Array) -> Array:
	var land: Vector2 = (shore[2] as Vector2).orthogonal()
	if not _wet(shore[1] + land * 0.6).is_empty():
		land = -land
	if not _wet(shore[1] + land * 0.6).is_empty():
		return []
	var before := 0.0
	for k in range(1, 40):
		var p: Vector2 = shore[1] - land * k * 0.6
		var d := _deep(p)
		if d == -INF:
			return []
		if d > 0.0:
			return [p + land * (0.6 * d / maxf(d - before, 0.001) if k > 1 else 0.0), land, _wet(p)[0]]
		before = d
	return []


func _house(bi: int) -> void:
	var ring: PackedVector2Array = occ.rings[bi]
	var c := Vector2.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	var s := _shore(c, FAR)
	if s.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi((t.i * 1000.0 + c.x) * 4.0), roundi(((t.j + 1) * 1000.0 - c.y) * 4.0), 4711))
	if rng.randf() > float(SHARE[s[3]]) or not _own_shore(bi, c, s[1]):
		return
	var many := rng.randf()
	for n in 3 if many < 0.09 else 2 if many < 0.36 else 1:
		_boat(bi, ring, c, s, rng)


# ------------------------------------------------------------------ boats with a motor

func _dock(bi: int) -> void:
	var ring: PackedVector2Array = occ.rings[bi]
	var c := Vector2.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	var s := _shore(c, FAR)
	if s.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi((t.i * 1000.0 + c.x) * 4.0), roundi(((t.j + 1) * 1000.0 - c.y) * 4.0), 4712))
	if rng.randf() > float(MOTORS[s[3]]) or not _own_shore(bi, c, s[1]):
		return
	var kind := BoatCatalog.pick_motor(s[3], rng.randf())
	var item := {"kind": kind, "look": BoatCatalog.pick_look(kind, rng.randf()), "number": rng.randi() % 100000, "wear": rng.randf() * rng.randf() * 0.8 + 0.06,
		"how": Boat.UPRIGHT, "from": "dock", "home": "%d_%d_%d" % [t.i, t.j, bi]}
	for trial in 8:
		var off := rng.randf_range(-1.0, 1.0) * (3.0 + trial * 1.6)
		var shore: Array = _shore(s[1] + s[2] * off, 20.0)
		if not shore.is_empty():
			shore = _waterline(shore)
		if shore.is_empty() or not _way_to(shore[0] + shore[1] * 1.6, shore[0]):
			continue
		if _moor(item, shore, rng):
			return
	# Too shallow for a dock: a small one lies on the shore instead, that goes everywhere.
	if s[3] == "g":
		return
	item.kind = "jon" if rng.randf() < 0.6 else "tin"
	item.look = BoatCatalog.pick_look(item.kind, rng.randf())
	item["from"] = "shore"
	var spec: Dictionary = BoatCatalog.ALL[item.kind]
	var half := float(spec.long) * 0.5
	for trial in 8:
		var shore: Array = _shore(s[1] + s[2] * rng.randf_range(-1.0, 1.0) * (4.0 + trial), 20.0)
		if not shore.is_empty():
			shore = _waterline(shore)
		if shore.is_empty():
			continue
		# Its bow on the shore: the motor stays in the water.
		var way: Vector2 = (shore[1] as Vector2).rotated(rng.randf_range(-0.3, 0.3))
		var at: Vector2 = shore[0] + shore[1] * half * rng.randf_range(0.1, 0.25)
		if _room(at, way, half + 0.15, float(spec.wide) * 0.5 + 0.2, true) and _launches(at, way, half, shore[1]):
			_lies(item, at, way)
			return


## Builds a dock out from the shore to where it is deep enough, with the boat along one side. False if that doesn't work out here.
func _moor(item: Dictionary, shore: Array, rng: RandomNumberGenerator) -> bool:
	var spec: Dictionary = BoatCatalog.ALL[item.kind]
	var out_: Vector2 = -(shore[1] as Vector2)
	var need := float(spec.draft) + 0.38
	var long: float = spec.long
	var side := out_.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
	var off := PLANK * 0.5 + float(spec.wide) * 0.5 + 0.28
	var far := long + 1.0
	while far < DOCK and [Vector2(-0.4, 0.0), Vector2(-0.4, off * 1.5), Vector2(-long, off), Vector2(-long * 0.5, off)].any(func(q): return _deep(shore[0] + out_ * (far + q.x) + side * q.y) < need):
		far += 1.0
	if far >= DOCK:
		return false
	# Not all the way over to the neighbors on the other side.
	for q: float in [5.0, 10.0, 15.0]:
		if _deep(shore[0] + out_ * (far + q)) < 0.4:
			return false
	var from: Vector2 = shore[0] + shore[1] * 1.6
	var to: Vector2 = shore[0] + out_ * far
	var at := to - out_ * (long * 0.5 + rng.randf_range(0.0, 0.4)) + side * off
	var way := out_ if rng.randf() < 0.45 else -out_
	for p: Vector2 in [from, to, at - out_ * long * 0.5, at + out_ * long * 0.5]:
		if p.x < 3.0 or p.y < 3.0 or p.x > 997.0 or p.y > 997.0:
			return false
	for k in range(-1, 5):
		if InteriorBuilder._inside_other(occ, from.lerp(to, k / 4.0), -1) or _on_road(from.lerp(to, k / 4.0), 0.0, 1.0):
			return false
	if _fenced(from, to, PLANK * 0.5 + 0.25) or _fenced(at - way * long * 0.5, at + way * long * 0.5, float(spec.wide) * 0.5 + 0.2):
		return false                             # (some fences run on into the water)
	if MapTileBuilder.height_at(t, from.x, from.y) - float(shore[2]) > 1.3:
		return false
	# Other boats and their docks.
	var a := at - way * long * 0.5
	var b := at + way * long * 0.5
	for o: Dictionary in out:
		var f := Vector2(-sin(o.yaw), -cos(o.yaw)) * float(BoatCatalog.ALL[o.kind].long) * 0.5
		var wide := float(BoatCatalog.ALL[o.kind].wide) * 0.5
		for mine: Array in [[a, b, float(spec.wide) * 0.5 + 0.8], [from, to, PLANK * 0.5 + 0.6]]:
			for its: Array in [[o.at - f, o.at + f, wide]] + ([[o.dock.from, o.dock.to, 2.5]] if o.has("dock") else []):
				var near := Geometry2D.get_closest_points_between_segments(mine[0], mine[1], its[0], its[1])
				if near[0].distance_to(near[1]) < float(mine[2]) + float(its[2]):
					return false
	for q in shores.size():
		if Geometry2D.segment_intersects_segment(shore[0] + out_ * 2.5, to, shores[q][0], shores[q][1]) != null:
			return false
	item["dock"] = {"from": from, "to": to, "wide": PLANK}
	_lies(item, at, way.rotated(rng.randf_range(-0.03, 0.03)))
	return true


func _lies(item: Dictionary, at: Vector2, way: Vector2) -> void:
	item["at"] = at
	item["yaw"] = atan2(-way.x, -way.y)
	item["id"] = "%d_%d_m%d" % [t.i, t.j, out.size()]
	out.append(item)


# ------------------------------------------------------------------ what is in the way

## Is there no street and no other building between a house and the shore?
func _own_shore(bi: int, c: Vector2, to: Vector2) -> bool:
	var steps := ceili(c.distance_to(to) / 2.5)
	for k in range(1, steps):
		var p := c.lerp(to, float(k) / steps)
		if InteriorBuilder._inside_other(occ, p, bi) or _on_road(p, STREET, 0.5):
			return false
	return true


## Within `more` meters of a road at least so wide?
func _on_road(p: Vector2, least: float, more: float) -> bool:
	var seg: PackedFloat32Array = ride.seg
	for id: int in ride.grid.get(Vector2i((p / RideSurface.CELL).floor()), PackedInt32Array()):
		var o := id * RideSurface.STRIDE
		if seg[o + 6] >= least and Geometry2D.get_closest_point_to_segment(p, Vector2(seg[o], seg[o + 1]), Vector2(seg[o + 2], seg[o + 3])).distance_to(p) < seg[o + 6] + more:
			return true
	return false


func _boat(bi: int, ring: PackedVector2Array, c: Vector2, s: Array, rng: RandomNumberGenerator) -> void:
	var water: String = s[3]
	var kind := BoatCatalog.pick(water, rng.randf())
	var spec: Dictionary = BoatCatalog.ALL[kind]
	var half := float(spec.long) * 0.5
	var dice := rng.randf()
	var item := {"kind": kind, "look": BoatCatalog.pick_look(kind, rng.randf()), "number": rng.randi() % 100000, "wear": rng.randf() * rng.randf() * 0.9 + 0.08,
		"how": Boat.UPRIGHT}
	var canoe: bool = spec.type == BoatCatalog.CANOE
	for trial in 14:
		if trial == 7:
			dice = 0.5                           # no room there: on the bank then
		var off := rng.randf_range(-1.0, 1.0) * (4.0 + trial)
		var at: Vector2
		var way: Vector2
		var shore: Array = _shore(s[1] + s[2] * off, 20.0)
		if not shore.is_empty():
			shore = _waterline(shore)
		if shore.is_empty():
			continue
		var land: Vector2 = shore[1]
		var skew := rng.randf_range(-0.35, 0.35)
		var nose := dice < 0.36
		if nose:
			way = land.rotated(skew) * (1.0 if rng.randf() < 0.6 else -1.0)
			at = shore[0] + land * half * rng.randf_range(0.12, 0.30)
		elif dice < 0.74:
			var across := rng.randf() < 0.55
			way = land.rotated(skew + (PI * 0.5 if not across else 0.0) + (PI if rng.randf() < 0.5 else 0.0))
			at = shore[0] + land * ((half if across else 0.7) + rng.randf_range(0.5, 3.5))
			item.how = Boat.OVER if rng.randf() < (0.6 if canoe else 0.3) and kind != "fish" else Boat.UPRIGHT
		else:
			# In the yard, on the side of the water.
			var d: Vector2 = ((s[1] as Vector2) - c).normalized()
			var out_ := 0.0
			for p in ring:
				out_ = maxf(out_, (p - c).dot(d))
			var free := float(s[0]) - out_
			if free < 5.0:
				dice = 0.5
				continue
			at = c + d * (out_ + 1.3 + rng.randf() * minf(free * 0.4, 9.0)) + d.orthogonal() * rng.randf_range(-7.0, 7.0)
			way = d.orthogonal().rotated(rng.randf_range(-0.2, 0.2))
			item.how = Boat.RACK if rng.randf() < 0.4 and kind not in ["fish", "blow", "kid"] else Boat.OVER if canoe or rng.randf() < 0.3 and kind != "fish" else Boat.UPRIGHT
		if not _room(at, way, half + 0.15, float(spec.wide) * 0.5 + 0.2, nose) or not _way_to(at, shore[0]):
			continue
		if MapTileBuilder.height_at(t, at.x, at.y) > shore[2] + HIGHEST or nose and not _launches(at, way, half, land):
			continue
		item["at"] = at
		item["yaw"] = atan2(-way.x, -way.y)
		item["id"] = "%d_%d_%d" % [t.i, t.j, out.size()]
		out.append(item)
		return


## Deep enough behind it to float off, and the nose on the shore, not up on a bank.
func _launches(at: Vector2, way: Vector2, half: float, land: Vector2) -> bool:
	var to := way * -signf(way.dot(land))
	var top := _deep(at - to * half)
	return _deep(at + to * (half + 0.8)) > 0.18 and _deep(at + to * (half + 4.0)) > 0.3 and top <= 0.0 and (top == -INF or top > half * -0.5)


## Is there room for a boat, on ground that is even enough?
func _room(at: Vector2, way: Vector2, half: float, wide: float, nose: bool) -> bool:
	var side := way.orthogonal()
	var lo := INF
	var up := -INF
	for k in range(-2, 3):
		for q in range(-1, 2):
			var p := at + way * half * k * 0.5 + side * wide * q
			if p.x < 3.0 or p.y < 3.0 or p.x > 997.0 or p.y > 997.0:
				return false
			if InteriorBuilder._inside_other(occ, p, -1) or _on_deck(p) or _on_road(p, 0.0, 0.4):
				return false
			if not nose and _deep(p) > -0.08:
				return false
			var h := MapTileBuilder.height_at(t, p.x, p.y)
			lo = minf(lo, h)
			up = maxf(up, h)
	if up - lo > half * (0.9 if nose else 0.6):
		return false
	var a := at - way * half
	var b := at + way * half
	var cell := (at / Digs.S).floor()
	for y in range(-1, 2):
		for x in range(-1, 2):
			for tree: Vector2 in trunks.get(Vector2i(cell) + Vector2i(x, y), []):
				if Geometry2D.get_closest_point_to_segment(tree, a, b).distance_to(tree) < wide + 0.35:
					return false
	for h: Dictionary in t.get("tree_houses", []):
		if Geometry2D.get_closest_point_to_segment(h.p, a, b).distance_to(h.p) < float(h.reach) + wide:
			return false                         # not under a tree house or in front of its ladder
	for o: Dictionary in out:
		if (o.at as Vector2).distance_to(at) < 9.0:
			var r := float(BoatCatalog.ALL[o.kind].long) * 0.5
			var f := Vector2(-sin(o.yaw), -cos(o.yaw)) * r
			var near := Geometry2D.get_closest_points_between_segments(a, b, o.at - f, o.at + f)
			if near[0].distance_to(near[1]) < wide + 0.75 or Geometry2D.segment_intersects_segment(a, b, o.at - f, o.at + f) != null:
				return false
	return not _fenced(a, b, wide + 0.15)


## Nothing in the way when it is pulled to the water.
func _way_to(at: Vector2, shore: Vector2) -> bool:
	if _fenced(at, shore, 0.3):
		return false
	var steps := ceili(at.distance_to(shore) / 2.0)
	for k in steps:
		var p := at.lerp(shore, float(k) / steps)
		if InteriorBuilder._inside_other(occ, p, -1) or _on_deck(p):
			return false
	return true


func _on_deck(p: Vector2) -> bool:
	return (t.get("decks", []) as Array).any(func(way): return Geometry2D.is_point_in_polygon(p, way))


func _fenced(a: Vector2, b: Vector2, near: float) -> bool:
	if fences.is_empty():
		fences[Vector2i(-9, -9)] = []
		for run: Dictionary in runs:
			var pts: PackedVector2Array = run.pts
			for q in pts.size() - 1:
				var lo := (pts[q].min(pts[q + 1]) / 16.0).floor()
				var up := (pts[q].max(pts[q + 1]) / 16.0).floor()
				for y in range(int(lo.y), int(up.y) + 1):
					for x in range(int(lo.x), int(up.x) + 1):
						var cell := Vector2i(x, y)
						if not fences.has(cell):
							fences[cell] = []
						fences[cell].append_array([pts[q], pts[q + 1]])
	var lo := ((a.min(b) - Vector2(near, near)) / 16.0).floor()
	var up := ((a.max(b) + Vector2(near, near)) / 16.0).floor()
	for y in range(int(lo.y), int(up.y) + 1):
		for x in range(int(lo.x), int(up.x) + 1):
			var list: Array = fences.get(Vector2i(x, y), [])
			for q in range(0, list.size(), 2):
				if Geometry2D.segment_intersects_segment(a, b, list[q], list[q + 1]) != null:
					return true
				var two := Geometry2D.get_closest_points_between_segments(a, b, list[q], list[q + 1])
				if two[0].distance_to(two[1]) < near:
					return true
	return false
