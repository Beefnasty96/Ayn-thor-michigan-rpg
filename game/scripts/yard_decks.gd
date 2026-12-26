class_name YardDecks
extends RefCounted
## Wooden decks behind some of the houses, with a back door that leads onto them. choose() runs when a house gets its
## doors, the same from near and far, so the doorway is always there; build() makes the deck when the tile is near,
## after Facade.plan() has moved the door between the windows. Safe on worker threads.

const SHARE := 0.45              ## of the houses that have room for one
const DEEPEST := 4               ## strips of boards (TrimKit.STRIP)
const HIGHEST := 2.3             ## above the ground
const RIM := 10.0                ## none this close to the edge of a tile: what stands behind it isn't known from afar
const LOWER := 0.02              ## than the floor inside
const RISE := 0.185
const TREAD := 0.28
const STAIR := 1.3
const RAIL_FROM := 0.6           ## from this height on a deck always has a railing
const RAMP := 1.6                ## an unseen slope instead of the edge of a low deck, so that one can walk up: meters per meter


## Gives a house a back door for a deck: an extra door with "deck": {"lo", "up": meters along the wall, "strips", "rnd"}.
static func choose(plan: Dictionary, b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, fl: float, occ: Dictionary, grid: Dictionary, bi: int) -> void:
	if plan.kind != "house" or not plan.extra.is_empty() or occ.is_empty() or String(b.c) == "static_caravan" or absf(area) < 55.0:
		return
	var rnd := YardFences._hash(t, ring[0], 53)
	if YardFences._share(rnd, 0) > SHARE:
		return
	var best := {}
	var best_score := 0.0
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var long := p0.distance_to(p1)
		if long < 3.6 or q == int(plan.q):
			continue
		var e := (p1 - p0) / long
		var inward := Vector2(-e.y, e.x) if area > 0 else Vector2(e.y, -e.x)
		var back := -inward.dot(plan["in"])
		if back < 0.7:
			continue
		var wide := minf(3.6 + 3.0 * YardFences._share(rnd, 1), long - 0.3)
		var strips := 3 + (1 if YardFences._share(rnd, 2) < 0.5 else 0)
		var at := lerpf(0.15 + wide * 0.5, long - 0.15 - wide * 0.5, YardFences._share(rnd, 3))
		while strips >= 3:
			var need := _need(p0, e, -inward, at - wide * 0.5, at + wide * 0.5, long, strips * TrimKit.STRIP, fl, t, ring, occ, grid, bi)
			if need:
				var score := back * 4.0 + minf(long, 9.0) + strips
				if score > best_score:
					best_score = score
					best = InteriorBuilder._door_at(ring, area, q, at - InteriorBuilder.DOOR_W * 0.5, fl, t)
					best["deck"] = {"lo": at - wide * 0.5, "up": at + wide * 0.5, "long": long, "strips": strips, "rnd": rnd}
				break
			strips -= 1
	if not best.is_empty():
		best["ground"] = fl - LOWER
		plan.extra.append(best)


## Is there room for a deck and the steps down from it?
static func _need(p0: Vector2, e: Vector2, out: Vector2, lo: float, up: float, long: float, deep: float, fl: float, t: Dictionary,
		ring: PackedVector2Array, occ: Dictionary, grid: Dictionary, bi: int) -> bool:
	# Facade.plan() may still move the door, and the deck with it.
	var from := maxf(lo - 1.2, 0.1)
	var to := minf(up + 1.2, long - 0.1)
	var inside := Rect2(0, 0, 1000, 1000).grow(-RIM)
	var most := 0.0
	for y: float in [0.3, deep * 0.5, deep, deep + 1.4]:
		for k in 7:
			var p := p0 + e * lerpf(from, to, k / 6.0) + out * y
			if not inside.has_point(p) or Geometry2D.is_point_in_polygon(p, ring) or InteriorBuilder._inside_other(occ, p, bi):
				return false
			var high := fl - MapTileBuilder.height_at(t, p.x, p.y)
			if y <= deep and high < LOWER + 0.03:
				return false                     # the ground would come through
			most = maxf(most, high)
	if most > HIGHEST:
		return false
	for y: float in [deep * 0.5, deep]:
		for k in 3:
			var p := p0 + e * lerpf(from, to, k / 2.0) + out * y
			if grid.has(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))):
				return false
	if most > 0.8:
		# The steps go farther.
		var far := deep + ceilf(most / RISE) * TREAD + 0.8
		for k in 5:
			var p := p0 + e * lerpf(from, to, k / 4.0) + out * far
			if not inside.has_point(p) or Geometry2D.is_point_in_polygon(p, ring) or InteriorBuilder._inside_other(occ, p, bi):
				return false
	return true


## The decks of a tile: [{"bi", "p0": where its wall starts, "e", "out", "lo", "up", "deep", "z", "poly", "door", "rnd", "rail",
## "stair": middle of the steps along the wall, "low": height of the ground at their foot, "steps": how many, "way": poly with the steps}, ...]
static func plan(t: Dictionary, plans: Array) -> Array:
	var out := []
	for bi in plans.size():
		for d: Dictionary in plans[bi].get("extra", []):
			if not d.has("deck"):
				continue
			var k: Dictionary = d.deck
			var e: Vector2 = d.e
			var away: Vector2 = -d["in"]
			var p0: Vector2 = (d.a as Vector2) - e * float(d.s)
			# To where the door is now.
			var lo: float = k.lo
			var up: float = k.up
			var move := maxf(0.0, float(d.s) + InteriorBuilder.DOOR_W + 0.35 - up) - maxf(0.0, lo - float(d.s) + 0.35)
			lo = clampf(lo + move, 0.05, float(k.long) - 0.05)
			up = clampf(up + move, 0.05, float(k.long) - 0.05)
			var deep: float = int(k.strips) * TrimKit.STRIP
			var z: float = float(d.floor) - LOWER
			var deck := {"bi": bi, "p0": p0, "e": e, "out": away, "lo": lo, "up": up, "deep": deep, "z": z, "door": d, "rnd": k.rnd,
				"poly": PackedVector2Array([p0 + e * lo, p0 + e * up, p0 + e * up + away * deep, p0 + e * lo + away * deep])}
			var most := 0.0
			for x: float in [lo, (lo + up) * 0.5, up]:
				var p := p0 + e * x + away * deep
				most = maxf(most, z - MapTileBuilder.height_at(t, p.x, p.y))
			deck["high"] = most
			deck["rail"] = most > RAIL_FROM or YardFences._share(k.rnd, 5) < 0.55
			var half := STAIR * 0.5 + 0.1
			deck["stair"] = lerpf(lo + half, up - half, [0.0, 0.5, 1.0][int(k.rnd) % 3])
			# Down to where the ground is at their foot, which may go on falling away.
			var n := 1
			for _round in 5:
				var foot: Vector2 = p0 + e * float(deck.stair) + away * (deep + n * TREAD)
				deck["low"] = MapTileBuilder.height_at(t, foot.x, foot.y)
				n = maxi(n, ceili((z - float(deck.low)) / RISE))
			deck["steps"] = n
			# With the steps, and room to get to them: no fence there.
			var far: float = deep + n * TREAD + 1.1
			var s0: float = float(deck.stair) - half
			var s1: float = float(deck.stair) + half
			deck["way"] = PackedVector2Array([p0 + e * lo, p0 + e * up, p0 + e * up + away * deep, p0 + e * s1 + away * deep, p0 + e * s1 + away * far,
				p0 + e * s0 + away * far, p0 + e * s0 + away * deep, p0 + e * lo + away * deep])
			out.append(deck)
	return out


## Nothing grows through a deck.
static func clear(t: Dictionary, decks: Array) -> void:
	if decks.is_empty():
		return
	var m: int = t.m
	var lc: PackedByteArray = t.lc
	for d: Dictionary in decks:
		var box := StreetEdges._box(d.poly).grow(0.3)
		for y in range(maxi(0, int(box.position.y / 1000.0 * m)), mini(m, int(box.end.y / 1000.0 * m) + 1)):
			for x in range(maxi(0, int(box.position.x / 1000.0 * m)), mini(m, int(box.end.x / 1000.0 * m) + 1)):
				lc[y * m + x] |= MapTileBuilder.NO_VEG
	t.lc = lc


## [boards, railing]: colours with the layer of their texture, and which railing.
static func _look(rnd: int) -> Array:
	var wood: Color = [Color(0.60, 0.42, 0.28), Color(0.52, 0.49, 0.45), Color(0.46, 0.27, 0.19), Color(0.58, 0.50, 0.36), Color(0.45, 0.44, 0.43), Color(0.40, 0.29, 0.22)][rnd / 7 % 6]
	wood.a = Surfaces.F_WOOD / 255.0
	var pick := YardFences._share(rnd, 6)
	if pick < 0.6:
		return [wood, wood, TrimKit.RAIL_WOOD]
	if pick < 0.82:
		return [wood, Color(0.90, 0.90, 0.88, Surfaces.F_PLASTIC / 255.0), TrimKit.RAIL_WOOD]
	return [wood, Color(0.06, 0.06, 0.065, Surfaces.F_METAL / 255.0), TrimKit.RAIL_METAL]


static func add(parts: TrimKit.Parts, t: Dictionary, decks: Array) -> void:
	for d: Dictionary in decks:
		_deck(parts, t, d)


static func _deck(parts: TrimKit.Parts, t: Dictionary, d: Dictionary) -> void:
	var look := _look(d.rnd)
	var wood: Color = look[0]
	var paint: Color = look[1]
	var z: float = d.z
	var lo: float = d.lo
	var up: float = d.up
	var deep: float = d.deep
	var along := Vector3(d.e.x, 0, d.e.y)
	var away := Vector3(d.out.x, 0, d.out.y)
	var at := func(x: float, y: float, h: float) -> Vector3:
		return Vector3(d.p0.x, h, d.p0.y) + along * x + away * y
	var ground := func(x: float, y: float) -> float:
		var p: Vector3 = at.call(x, y, 0.0)
		return MapTileBuilder.height_at(t, p.x, p.z)
	var bar := func(kind: int, x0: float, y0: float, x1: float, y1: float, h: float, high: float, tint: Color) -> void:
		var a: Vector3 = at.call(x0, y0, h)
		var b: Vector3 = at.call(x1, y1, h)
		var side := (b - a).cross(Vector3.UP).normalized()
		parts.put(kind, a, b, high, side, tint)
	for k in int(round(deep / TrimKit.STRIP)):
		var y0 := k * TrimKit.STRIP
		parts.put(TrimKit.PLANKS, at.call(lo, y0, z - TrimKit.UP), at.call(up, y0, z - TrimKit.UP), 1.0, away, wood)
	var edges := [[lo, 0.0, lo, deep], [lo, deep, up, deep], [up, deep, up, 0.0]]
	var closed: bool = d.high < 0.8
	for g: Array in edges:
		var low := INF
		for f: float in [0.0, 0.5, 1.0]:
			low = minf(low, ground.call(lerpf(g[0], g[2], f), lerpf(g[1], g[3], f)))
		var skirt := maxf(z - low + 0.12, 0.2) if closed else 0.26
		bar.call(TrimKit.SHEET, g[0], g[1], g[2], g[3], z - skirt - 0.006, skirt, wood)
		parts.wall(at.call(g[0], g[1], z), at.call(g[2], g[3], z), -skirt, 0.0)
	parts.face(parts.solid, at.call(lo, 0.0, z), at.call(up, 0.0, z), at.call(up, deep, z), at.call(lo, deep, z))
	if not closed:
		parts.face(parts.solid, at.call(lo, 0.0, z - 0.26), at.call(up, 0.0, z - 0.26), at.call(up, deep, z - 0.26), at.call(lo, deep, z - 0.26))
		var n := maxi(1, ceili((up - lo) / 2.6))
		for k in n + 1:
			var x := lerpf(lo + 0.08, up - 0.08, float(k) / n)
			var low: float = ground.call(x, deep - 0.1) - 0.3
			var foot: Vector3 = at.call(x, deep - 0.1, low)
			parts.stand(TrimKit.POST, foot, z - 0.05 - low, away, wood)
			for side: Vector3 in [along, away]:
				var half := side * 0.05
				parts.wall(foot - half, foot + half, 0.0, z - low - 0.05)
	_steps(parts, d, at, ground, bar, wood, paint, look[2])
	var gap0: float = d.stair - STAIR * 0.5
	var gap1: float = d.stair + STAIR * 0.5
	if d.rail:
		for g: Array in [[lo + 0.05, 0.08, lo + 0.05, deep - 0.05], [lo + 0.05, deep - 0.05, gap0, deep - 0.05], [gap1, deep - 0.05, up - 0.05, deep - 0.05], [up - 0.05, deep - 0.05, up - 0.05, 0.08]]:
			var long := Vector2(g[0], g[1]).distance_to(Vector2(g[2], g[3]))
			if long < 0.12:
				continue
			var n := maxi(1, ceili(long / 1.9))
			for k in n:
				var a := Vector2(g[0], g[1]).lerp(Vector2(g[2], g[3]), float(k) / n)
				var b := Vector2(g[0], g[1]).lerp(Vector2(g[2], g[3]), float(k + 1) / n)
				if long > 0.35:
					bar.call(look[2], a.x, a.y, b.x, b.y, z - TrimKit.UP, 1.0, paint)
				if k > 0 or g[1] < 0.1 or g[0] == gap1:
					parts.stand(TrimKit.POST, at.call(a.x, a.y, z - 0.1), 1.14, away, paint)
			parts.stand(TrimKit.POST, at.call(g[2], g[3], z - 0.1), 1.14, away, paint)
			parts.wall(at.call(g[0], g[1], z), at.call(g[2], g[3], z), 0.0, 1.0, true)
	else:
		# Walk up anywhere.
		for g: Array in [[lo, 0.0, lo, deep, -1.0, 0.0], [lo, deep, up, deep, 0.0, 1.0], [up, deep, up, 0.0, 1.0, 0.0]]:
			_slope(parts, d, at, ground, g)


## An unseen slope from the edge of a low deck to the ground. g: from, to, and which way it goes down (along the wall, away from it).
static func _slope(parts: TrimKit.Parts, d: Dictionary, at: Callable, ground: Callable, g: Array) -> void:
	var z: float = d.z
	var pts := []
	for e in 2:
		var x: float = g[e * 2]
		var y: float = g[e * 2 + 1]
		var far := maxf(z - ground.call(x, y), 0.03) * RAMP + 0.05
		var low: float = ground.call(x + g[4] * far, y + g[5] * far)
		pts.append([at.call(x, y, z), at.call(x + g[4] * far, y + g[5] * far, minf(low, z) - 0.03)])
	parts.face(parts.solid, pts[0][0], pts[1][0], pts[1][1], pts[0][1])


static func _steps(parts: TrimKit.Parts, d: Dictionary, at: Callable, ground: Callable, bar: Callable, wood: Color, paint: Color, rail: int) -> void:
	var z: float = d.z
	var deep: float = d.deep
	var x0: float = d.stair - STAIR * 0.5
	var x1: float = d.stair + STAIR * 0.5
	var high: float = z - float(d.low)
	var n: int = d.steps                     # how often one steps up
	if n < 2:
		if d.rail:
			_slope(parts, d, at, ground, [x0, deep, x1, deep, 0.0, 1.0])
		return
	var rise := high / n
	for k in n - 1:
		var top := z - rise * (k + 1)
		var low := maxf(top - 0.36, float(d.low) - 0.12) if high > 0.8 else float(d.low) - 0.12
		var a: Vector3 = at.call(x0, deep + 0.02 + k * TREAD, low)
		var b: Vector3 = at.call(x1, deep + 0.02 + k * TREAD, low)
		parts.put(TrimKit.STEP, a, b, top - low, Vector3(d.out.x, 0, d.out.y), wood)
	var far := deep + n * TREAD
	var end := float(d.low) - 0.02
	parts.face(parts.solid, at.call(x0, deep, z), at.call(x1, deep, z), at.call(x1, far, end), at.call(x0, far, end))
	for x: float in [x0, x1]:
		var a: Vector3 = at.call(x, deep, z)
		var b: Vector3 = at.call(x, far, end)
		var foot: Vector3 = at.call(x, deep, end - 0.2)
		parts.solid.append_array([a, b, foot])
		if high > 0.7:
			# Handrails.
			var y1 := deep + (n - 1) * TREAD
			var h1 := z - rise * (n - 1)
			var p: Vector3 = at.call(x, deep, z - TrimKit.UP)
			var q: Vector3 = at.call(x, y1, h1 - TrimKit.UP)
			parts.put(rail, p, q, 1.0, ((q - p) * Vector3(1, 0, 1)).cross(Vector3.UP).normalized(), paint)
			parts.stand(TrimKit.POST, at.call(x, y1, float(d.low) - 0.2), h1 - float(d.low) + 1.2, Vector3(d.out.x, 0, d.out.y), paint)
			parts.wall(a, b, 0.0, 1.0, true)
