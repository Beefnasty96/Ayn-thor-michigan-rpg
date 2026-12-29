class_name Gutters
extends RefCounted
## Gutters along the eaves of every house, and downspouts from them to the ground at the corners.
## Safe on worker threads.

const KINDS := ["house", "apartment"]
const GARAGES := 0.4             ## share of the garages that have them too
const AT_CORNER := 0.13          ## from the end of a wall to the middle of a downspout
const OFF := 0.035               ## and from the wall
const WIDE := 0.12
const HUNG := 0.035              ## a gutter on the wall itself: its back is 2 cm off the wall. Right on the wall, it showed in the rooms


static func add(parts: TrimKit.Parts, t: Dictionary, plans: Array, looks: Array, occ: Dictionary, decks: Array) -> void:
	var buildings: Array = t.vec.get("buildings", [])
	var deck_of := {}
	for d: Dictionary in decks:
		deck_of[d.bi] = d
	for bi in buildings.size():
		var look: Dictionary = looks[bi]
		if look.is_empty():
			continue
		var b: Dictionary = buildings[bi]
		if TrailerParks.is_bowed(b) or b.has("mh") and int(b.mh.seed) % 3 != 0:
			continue
		var rnd := YardFences._hash(t, occ.rings[bi][0], 31)
		if not (look.kind in KINDS and (look.kind == "house" or b.has("g"))) \
				and not (look.kind == "garage" and b.has("g") and YardFences._share(rnd, 0) < GARAGES):
			continue
		var tint := _tint(rnd)
		var doors := InteriorBuilder.all_doors(plans[bi])
		var deck: Dictionary = deck_of.get(bi, {})
		if b.has("g"):
			_pitched(parts, t, b, bi, occ, doors, deck, tint, rnd)
		else:
			_flat(parts, t, b, bi, occ, doors, deck, tint)


static func _tint(rnd: int) -> Color:
	var r := rnd % 100
	return Color(0.86, 0.86, 0.84) if r < 62 else Color(0.30, 0.22, 0.17) if r < 76 else Color(0.70, 0.64, 0.54) if r < 87 \
		else Color(0.10, 0.10, 0.11) if r < 94 else Color(0.42, 0.43, 0.44)


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Along both eaves of a pitched roof.
static func _pitched(parts: TrimKit.Parts, t: Dictionary, b: Dictionary, bi: int, occ: Dictionary, doors: Array, deck: Dictionary, tint: Color, rnd: int) -> void:
	var g := RoofAccess.gable(b)
	var out: Vector2 = g.out
	var long: float = g.long
	var pitch := (float(b.t) - float(b.e)) / maxf(g.half, 0.1)
	var beyond := minf(0.32, 0.35 / maxf(pitch, 0.01))      # as MapTileBuilder._gable_roof()
	var y := float(b.e) - pitch * beyond
	for s: float in [1.0, -1.0]:
		var away := out * s
		var e := Vector2(-away.y, away.x)
		var wall: Vector2 = g.mid + away * float(g.half)
		var free := _free(occ, bi, wall - e * long, wall + e * long, away)
		for span: Array in free:
			var x0: float = span[0] - long - (0.32 if span[0] < 0.01 else 0.0)
			var x1: float = span[1] - long + (0.32 if span[1] > 2.0 * long - 0.01 else 0.0)
			var edge := wall + away * beyond
			parts.put(TrimKit.GUTTER, _v3(edge + e * x0, y - TrimKit.UP), _v3(edge + e * x1, y - TrimKit.UP), 1.0, _v3(away, 0), tint)
		if free.is_empty():
			continue
		# Where the walls stand under this eave: [from, to, how far back].
		var walls := []
		var ring: PackedVector2Array = occ.rings[bi]
		for q in ring.size():
			var p := ring[q] - wall
			var r := ring[(q + 1) % ring.size()] - wall
			if absf((r - p).normalized().dot(e)) > 0.97 and p.dot(away) > -0.6 and r.dot(away) > -0.6 and p.distance_to(r) > 0.5:
				walls.append([minf(p.dot(e), r.dot(e)), maxf(p.dot(e), r.dot(e)), (p + r).dot(away) * 0.5])
		var lo := [INF, 0.0]
		var up := [-INF, 0.0]
		for w: Array in walls:
			if w[0] < lo[0]:
				lo = [w[0], w[2]]
			if w[1] > up[0]:
				up = [w[1], w[2]]
		if walls.is_empty():
			lo = [-long, 0.0]
			up = [long, 0.0]
		var ends := [[lo[0] + AT_CORNER, lo[1]], [up[0] - AT_CORNER, up[1]]]
		if long < 4.5:
			ends = [ends[(rnd >> 3) & 1]]
		for end: Array in ends:
			var x: float = end[0]
			if not free.any(func(f): return x + long > f[0] - 0.2 and x + long < f[1] + 0.2):
				continue
			_spout(parts, t, wall + e * x + away * float(end[1]), away, beyond - float(end[1]), y - 0.10, doors, deck, tint)


## Where nothing is built against a wall from a to b: [[from, to], ...] in meters from a.
static func _free(occ: Dictionary, bi: int, a: Vector2, b: Vector2, away: Vector2) -> Array:
	var long := a.distance_to(b)
	var n := maxi(3, ceili(long / 1.0))
	var out := []
	for k in n:
		if InteriorBuilder._inside_other(occ, a.lerp(b, (k + 0.5) / n) + away * 0.35, bi):
			continue
		if not out.is_empty() and absf(out[-1][1] - long * k / n) < 0.001:
			out[-1][1] = long * (k + 1) / n
		else:
			out.append([long * k / n, long * (k + 1) / n])
	return out


## A pipe down the wall at p, from a gutter that hangs `far` before it.
static func _spout(parts: TrimKit.Parts, t: Dictionary, p: Vector2, away: Vector2, far: float, top: float, doors: Array, deck: Dictionary, tint: Color) -> void:
	for d: Dictionary in doors:
		if (d.c as Vector2).distance_to(p) < InteriorBuilder.door_w(d) * 0.5 + 0.2:
			return
	var foot := p + away * OFF
	var low := MapTileBuilder.height_at(t, foot.x, foot.y) + 0.10
	var on_deck := not deck.is_empty() and Geometry2D.is_point_in_polygon(p + away * 0.1, deck.poly)
	if on_deck:
		low = maxf(low, float(deck.z) + 0.10)
	for d: Dictionary in doors:
		if d.has("stoop") and Geometry2D.is_point_in_polygon(p + away * 0.1, d.stoop.poly):
			low = maxf(low, float(d.stoop.z) + 0.10)
	var side := _v3(away, 0)
	var bend := top
	if far > 0.03:
		# From the gutter back to the wall.
		var from := _v3(p + away * (far + 0.045), top)
		bend = top - maxf(far * 0.8, 0.12)
		var to := _v3(foot, bend)
		var tip := (from - to).normalized()
		parts.stand(TrimKit.SPOUT, to, from.distance_to(to), (side - tip * side.dot(tip)).normalized(), tint, tip)
	if bend - low < 0.4:
		return
	parts.stand(TrimKit.SPOUT, _v3(foot, low), bend - low + 0.02, side, tint)
	# Away from the wall at the bottom.
	var out := (side * 0.95 - Vector3.UP * 0.25).normalized()
	parts.stand(TrimKit.SPOUT, _v3(foot, low + 0.02), 0.26, (Vector3.UP - out * out.y).normalized(), tint, out)


## Round a house with a flat roof.
static func _flat(parts: TrimKit.Parts, t: Dictionary, b: Dictionary, bi: int, occ: Dictionary, doors: Array, deck: Dictionary, tint: Color) -> void:
	var ring: PackedVector2Array = occ.rings[bi]
	var n := ring.size()
	if n < 3:
		return
	var turn := signf(InteriorBuilder._signed_area(ring))
	var y := float(b.t) - 0.03
	var spouts := PackedVector2Array()
	for q in n:
		var p0 := ring[q]
		var p1 := ring[(q + 1) % n]
		var long := p0.distance_to(p1)
		if long < 0.25:
			continue
		var e := (p1 - p0) / long
		var away := Vector2(e.y, -e.x) * turn
		var before := (p0 - ring[(q + n - 1) % n]).normalized()
		var after := (ring[(q + 2) % n] - p1).normalized()
		var free := _free(occ, bi, p0, p1, away)
		for span: Array in free:
			# Round the outer corners, and only up to the other gutter in the inner ones.
			var x0: float = span[0]
			var x1: float = span[1]
			if x0 < 0.01:
				x0 -= WIDE * clampf(before.cross(e) * turn, -1.0, 1.0)
			if x1 > long - 0.01:
				x1 += WIDE * clampf(e.cross(after) * turn, -1.0, 1.0)
			if x1 - x0 > 0.2:
				var a := _v3(p0 + e * x0 + away * HUNG, y - TrimKit.UP)
				parts.put(TrimKit.GUTTER, a, a + _v3(e, 0) * (x1 - x0), 1.0, _v3(away, 0), tint)
		if long < 2.0 or free.is_empty():
			continue
		for x: float in [AT_CORNER, long - AT_CORNER]:
			var p := p0 + e * x
			if x > free[0][0] and x < free[-1][1] and not Array(spouts).any(func(o): return o.distance_to(p) < 6.5):
				spouts.append(p)
				_spout(parts, t, p, away, 0.0, y - 0.09, doors, deck, tint)
