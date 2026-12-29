class_name TrailerYards
extends RefCounted
## What hangs on a home in a trailer park and what stands around it. FrontYards calls it for each of them, once the driveway, the steps
## and the walk are where they are; its lists say what is free. The things are kinds of TrailerKit and YardKit. The same in every game.

const PAINTS := [Color(0.24, 0.44, 0.34), Color(0.52, 0.22, 0.18), Color(0.26, 0.40, 0.56), Color(0.46, 0.34, 0.24), Color(0.80, 0.78, 0.72), Color(0.56, 0.56, 0.54), Color(0.72, 0.60, 0.32)]
const SHEDS := [Color(0.84, 0.83, 0.79), Color(0.70, 0.66, 0.56), Color(0.44, 0.52, 0.46), Color(0.60, 0.62, 0.64), Color(0.76, 0.70, 0.58)]
const BARNS := [Color(0.55, 0.20, 0.16), Color(0.66, 0.60, 0.50), Color(0.52, 0.42, 0.32), Color(0.60, 0.64, 0.66), Color(0.42, 0.46, 0.40)]
const SOFAS := [Color(0.48, 0.36, 0.26), Color(0.62, 0.54, 0.38), Color(0.40, 0.44, 0.36), Color(0.52, 0.28, 0.26), Color(0.38, 0.42, 0.52)]
const BRIGHT := [Color(0.24, 0.52, 0.80), Color(0.22, 0.62, 0.52), Color(0.90, 0.42, 0.50), Color(0.94, 0.72, 0.24)]
const WEBS := [Color(0.26, 0.54, 0.40), Color(0.86, 0.52, 0.22), Color(0.28, 0.42, 0.66), Color(0.70, 0.24, 0.24)]


static func furnish(yard: FrontYards, y: Dictionary, mh: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(mh.seed, 77))
	_on_it(yard, y, mh, rng)
	_drive(yard, y, mh, rng)
	_around(yard, y, mh, rng)


## A place `a` meters from the front end and `b` from the wall with the door.
static func _at(mh: Dictionary, a: float, b: float) -> Vector2:
	return mh.o + mh.ax * a + mh.ay * b


## Height of the roof over the eaves, `b` meters from the wall with the door.
static func roof(mh: Dictionary, b: float) -> float:
	var half: float = mh.wide * 0.5
	var m: Dictionary = TrailerParks.MODELS[mh.model]
	var x := clampf((b - half) / half, -1.0, 1.0)
	return half * float(m.pitch) * (1.0 - x * x if m.bow else 1.0 - absf(x))


# ------------------------------------------------------------------ on the walls and the roof

static func _on_it(yard: FrontYards, y: Dictionary, mh: Dictionary, rng: RandomNumberGenerator) -> void:
	var parts := yard.parts
	var plan: Dictionary = yard.plans[y.bi]
	var z: float = mh.z
	var top := z + TrailerParks.EAVE
	var front: Vector2 = -mh.ax
	var door: Vector2 = -mh.ay
	var old: bool = mh.model in ["canned", "metal", "double_metal"]
	var newer: bool = mh.model in ["modern", "double_modern"]
	var up := func(p: Vector2, h: float) -> Vector3: return Vector3(p.x, h, p.y)
	var on_ground := func(p: Vector2) -> Vector3: return Vector3(p.x, yard._ground(p), p.y)
	# The hitch, and what stands beside it.
	var mid := _at(mh, 0.0, mh.wide * 0.5)
	var hitch := rng.randf() < (0.85 if old else 0.0 if newer else 0.40)
	if hitch and yard._free(mid + front * 0.9, 0.5):
		for b: Vector2 in ([mid] if not TrailerParks.is_double(mh) else [_at(mh, 0.0, mh.wide * 0.25)]):
			parts.put(TrailerKit.HITCH, on_ground.call(b + front * 0.02), front)
			yard._enter(b, b + front * 1.5, 0.5, FrontYards.THING)
	var gas := rng.randf()
	if gas < 0.62:
		var b: float = mh.wide * (0.86 if rng.randf() < 0.5 else 0.16)
		if rng.randf() < 0.6:
			yard._put(TrailerKit.BOTTLES, _at(mh, -0.30, b), front, 0.26)
		else:
			yard._put(TrailerKit.BOTTLES, _at(mh, mh.long * rng.randf_range(0.5, 0.9), mh.wide + 0.30), mh.ay, 0.26)
	elif gas < 0.74 and old:
		yard._put(TrailerKit.OIL_TANK, _at(mh, mh.long * 0.8, mh.wide + 0.75), mh.ay, 0.55, [Color(0.52, 0.24, 0.20), Color(0.62, 0.63, 0.62), Color(0.34, 0.40, 0.36)][rng.randi() % 3])
	yard._put(TrailerKit.PEDESTAL, _at(mh, mh.long * rng.randf_range(0.55, 0.8), mh.wide + rng.randf_range(0.8, 1.4)), mh.ay, 0.2)
	# An awning over the door.
	var c: Vector2 = plan.c
	var tint: Color = PAINTS[rng.randi() % PAINTS.size()]
	var out := TrailerKit.AWNING_DEEP if TrailerParks.has_porch(mh) else 0.0
	if not newer and rng.randf() < (0.75 if out > 0.0 else 0.32):
		var at := clampf((c - mh.o).dot(mh.ax) + rng.randf_range(-0.6, 0.6), TrailerKit.AWNING_WIDE * 0.5 + 0.1, mh.long - TrailerKit.AWNING_WIDE * 0.5 - 0.1)
		var wide := 1.0 if out == 0.0 else rng.randf_range(1.0, 1.4)
		at = clampf(at, TrailerKit.AWNING_WIDE * 0.5 * wide + 0.05, mh.long - TrailerKit.AWNING_WIDE * 0.5 * wide - 0.05)
		var p := _at(mh, at, 0.0)
		var ok := not InteriorBuilder._inside_other(yard.occ, p + door * 0.02, -1)
		for s: float in [-1.0, 1.0]:                # its posts
			var q: Vector2 = p + mh.ax * s * (TrailerKit.AWNING_WIDE * 0.5 * wide - 0.08) + door * (TrailerKit.AWNING_DEEP - 0.08)
			ok = ok and not FrontYards.on_drive(yard.keep, q) and not InteriorBuilder._inside_other(yard.occ, q, -1) and not yard.cars._on_road(q, 0.2)
		if ok:
			parts.put(TrailerKit.AWNING, up.call(p + door * 0.01, top - 0.03), door, tint, 1.0, wide)
			mh["awning"] = true
	# On the windows.
	var over := old and rng.randf() < 0.45
	for q in 4:
		var w: Dictionary = plan.facade.walls[q]
		if int(w.n) == 0:
			continue
		var a := _ring_at(mh, q)
		var b := _ring_at(mh, q + 1)
		var e := (b - a).normalized()
		var away: Vector2 = [door, mh.ax, mh.ay, front][q]
		for r: Rect2 in Facade.openings(plan.facade, w):
			var p := a + e * (r.position.x + r.size.x * 0.5)
			if InteriorBuilder.all_doors(plan).any(func(d): return int(d.q) == q and (d.c as Vector2).distance_to(p) < 1.15) or InteriorBuilder._inside_other(yard.occ, p + away * 0.02, -1):
				continue
			var hung := over and r.size.x < 1.3 and not (mh.has("awning") and q == 0 and p.distance_to(c) < 3.4)
			if hung:
				parts.put(TrailerKit.WIN_AWNING, up.call(p + away * 0.01, z + r.end.y + 0.12), away, tint)
			if InteriorBuilder.all_doors(plan).any(func(d): return d.has("stoop") and Geometry2D.is_point_in_polygon(p + away * 0.25, d.stoop.way)):
				continue                         # or one hits one's head on the steps
			if r.size.x < 1.3 and rng.randf() < (0.20 if not newer else 0.05):
				parts.put(TrailerKit.AC, up.call(p + away * 0.02, z + r.position.y + 0.03), away)
	# On the roof.
	if rng.randf() < 0.34:
		var a: float = 0.6 if rng.randf() < 0.5 else mh.long - 0.6
		var b: float = 0.25 if rng.randf() < 0.5 else mh.wide - 0.25
		parts.put(TrailerKit.DISH, up.call(_at(mh, a, b), top + roof(mh, b)), Vector2.from_angle(PI * 0.5 + rng.randf_range(-0.5, 0.5)))
	for a: float in [0.38, 0.62]:
		var b: float = mh.wide * (0.35 if a < 0.5 else 0.68)
		parts.put(TrailerKit.VENT, up.call(_at(mh, mh.long * a, b), top + roof(mh, b)), front)
	if TrailerParks.MODELS[mh.model].bow and float(mh.worn) > 0.45 and rng.randf() < 0.55:
		for k in 3 + rng.randi() % 6:
			var b: float = mh.wide * rng.randf_range(0.28, 0.72)
			parts.put(TrailerKit.ROOF_TIRE, up.call(_at(mh, mh.long * (k + rng.randf_range(0.2, 0.8)) / 8.0, b), top + roof(mh, b) + 0.01), Vector2.from_angle(rng.randf() * TAU))


static func _ring_at(mh: Dictionary, q: int) -> Vector2:
	return _at(mh, [0.0, mh.long, mh.long, 0.0][q % 4], [0.0, 0.0, mh.wide, mh.wide][q % 4])


# ------------------------------------------------------------------ the driveway and the shed

static func _drive(yard: FrontYards, y: Dictionary, mh: Dictionary, rng: RandomNumberGenerator) -> void:
	var drive: Dictionary = yard.drives_of.get(y.bi, {})
	if not drive.is_empty() and not mh.side and rng.randf() < 0.20:
		var line: PackedVector2Array = drive.line
		var d := (line[-1] - line[-2]).normalized()
		var p := line[-1] - d * (TrailerKit.CARPORT_LONG * 0.5 - 0.3)
		# (Not where the awning already is, nor into the neighbor's.)
		var ok := line[-1].distance_to(line[-2]) > TrailerKit.CARPORT_LONG + 4.0
		var half := TrailerKit.CARPORT_WIDE * 0.5 + 0.05
		for a: float in [-1.0, 0.0, 1.0]:
			for s: float in [-1.0, 1.0]:
				var q := p + d * a * TrailerKit.CARPORT_LONG * 0.5 + d.orthogonal() * s * half
				ok = ok and not InteriorBuilder._inside_other(yard.occ, q, -1) and not yard.cars._on_road(q, 0.2, 1) and not FrontYards.on_drive(yard.keep, q, FrontYards.STOOP)
		if mh.has("awning") and absf((p - mh.o).dot(mh.ay)) < TrailerKit.AWNING_DEEP + half:
			ok = false
		if ok:
			var low := INF
			for a: float in [-1.0, 0.0, 1.0]:
				low = maxf(low if low < INF else -INF, yard._ground(p + d * a * 2.4))
			yard.parts.put(TrailerKit.CARPORT, Vector3(p.x, low, p.y), -d, PAINTS[rng.randi() % PAINTS.size()])
			for a: float in [-1.0, 0.0, 1.0]:
				for s: float in [-1.0, 1.0]:
					var q := p + d * a * (TrailerKit.CARPORT_LONG * 0.5 - 0.25) + d.orthogonal() * s * (half - 0.13)
					yard.parts._block(Vector3(q.x, yard._ground(q), q.y), d, 0.05, 2.3, 0.05)
					yard._enter(q, q, 0.1, FrontYards.THING)
	if rng.randf() < 0.62:
		var barn: bool = rng.randf() < (0.25 if mh.model in ["canned", "metal"] else 0.55)
		var tint: Color = BARNS[rng.randi() % BARNS.size()] if barn else SHEDS[rng.randi() % SHEDS.size()]
		var front: Vector2 = -mh.ax
		for e: Array in [[mh.long - 1.4, -2.9], [mh.long + 2.5, mh.wide * 0.3], [mh.long - 1.8, mh.wide + 2.2], [mh.long + 1.2, -2.6], [mh.long * 0.62, -4.6], [mh.long + 2.2, mh.wide + 1.0]]:
			var p := _at(mh, e[0], e[1])
			var ok := yard._free(p, 1.45)
			for s: Vector2 in [Vector2(1.2, 1.5), Vector2(-1.2, 1.5), Vector2(1.2, -1.5), Vector2(-1.2, -1.5)]:
				ok = ok and not InteriorBuilder._inside_other(yard.occ, p + mh.ay * s.x + mh.ax * s.y, -1)
			if ok:
				yard._stand(TrailerKit.SHED_BARN if barn else TrailerKit.SHED, p, front, 1.75, tint)
				mh["shed"] = p
				break


# ------------------------------------------------------------------ in the yard

static func _around(yard: FrontYards, y: Dictionary, mh: Dictionary, rng: RandomNumberGenerator) -> void:
	var front: Vector2 = -mh.ax
	var door: Vector2 = -mh.ay
	var worn: float = mh.worn
	var long: float = mh.long
	var way := func() -> Vector2: return Vector2.from_angle(rng.randf() * TAU)
	var near := func(r: float) -> Vector2:             # somewhere on the side of the door
		for _try in 6:
			var p := _at(mh, rng.randf_range(0.2, long - 0.5), -rng.randf_range(r + 0.25, 4.6))
			if yard._free(p, r):
				return p
		return Vector2.INF
	var before := func(r: float) -> Vector2:           # before the end at the road
		for _try in 6:
			var p := _at(mh, -rng.randf_range(r + 0.4, 5.0), rng.randf_range(-1.5, mh.wide + 1.5))
			if yard._free(p, r):
				return p
		return Vector2.INF
	var put := func(kind: int, where: Callable, r: float, dir: Vector2, tint := Color.WHITE, size := 1.0) -> Vector2:
		var p: Vector2 = where.call(r)
		if p != Vector2.INF:
			yard._stand(kind, p, dir, r, tint, size)
		return p
	var chance := func(share: float) -> bool: return rng.randf() < share
	# Where they sit in the evening.
	if chance.call(0.46):
		var p: Vector2 = put.call(TrailerKit.GRILL if chance.call(0.5) else TrailerKit.SPOOL, near, 0.55, door.rotated(rng.randf_range(-0.4, 0.4)), [Color(0.13, 0.13, 0.14), Color(0.52, 0.14, 0.12), Color(0.20, 0.30, 0.24)][rng.randi() % 3])
		if p != Vector2.INF:
			var web: Color = WEBS[rng.randi() % WEBS.size()]
			var turn := rng.randf() * TAU
			for k in 1 + rng.randi() % 3:
				var a := Vector2.from_angle(turn + k * 1.5)
				yard._put(TrailerKit.LAWN_CHAIR, p + a * 1.25, -a, 0.32, web)
			if chance.call(0.5):
				yard._put(TrailerKit.BEER, p + Vector2.from_angle(turn - 1.2) * 1.1, way.call(), 0.35, BRIGHT[rng.randi() % 2] if chance.call(0.5) else Color(0.70, 0.18, 0.16))
	if chance.call(0.14):
		put.call(TrailerKit.LINE, near, 1.1, mh.ay if chance.call(0.5) else -mh.ay, [Color(0.36, 0.52, 0.66), Color(0.80, 0.66, 0.40), Color(0.52, 0.62, 0.46)][rng.randi() % 3])
	# Children.
	if chance.call(0.24):
		if chance.call(0.45):
			put.call(TrailerKit.POOL, near, 0.85, way.call(), BRIGHT[rng.randi() % BRIGHT.size()])
		if chance.call(0.45):
			put.call(TrailerKit.SLIDE, near if chance.call(0.6) else before, 0.8, way.call())
		if chance.call(0.5):
			put.call(YardKit.TRICYCLE, before, 0.4, way.call(), BRIGHT[rng.randi() % BRIGHT.size()])
		if chance.call(0.5):
			put.call(YardKit.BALL, before, 0.2, way.call(), BRIGHT[rng.randi() % BRIGHT.size()])
	# What didn't make it to the dump.
	var junk := maxf(worn - 0.38, 0.0) * 1.5
	for e: Array in [[TrailerKit.WASHER, 0.36, 0.42], [TrailerKit.SOFA, 0.34, 0.95], [TrailerKit.BAGS, 0.50, 0.65], [TrailerKit.TIRES, 0.45, 0.60], [TrailerKit.BARREL, 0.34, 0.36], [TrailerKit.TV, 0.22, 0.45]]:
		if chance.call(float(e[1]) * junk):
			var tint: Color = SOFAS[rng.randi() % SOFAS.size()]
			put.call(e[0], near if chance.call(0.7) else before, e[2], door.rotated(rng.randf_range(-0.5, 0.5)), tint)
	if worn > 0.55 and chance.call(0.4):
		for k in 2 + rng.randi() % 4:
			put.call(YardKit.WEED if chance.call(0.7) else YardKit.TALL_GRASS, near if k % 2 == 0 else before, 0.3, way.call(), Color(0.80, 0.92, 0.62), rng.randf_range(0.8, 1.3))
	# And whatever makes a lot a home.
	if chance.call(0.12):
		var p: Vector2 = before.call(0.6)
		if p != Vector2.INF:
			for k in 2 + rng.randi() % 3 if rng.randf() < 0.93 else 9:      # rarely, a whole flock
				yard._put(YardKit.FLAMINGO, p + Vector2.from_angle(k * 2.3) * 0.36 * k, way.call(), 0.2, Color.WHITE, rng.randf_range(0.9, 1.1))
	if chance.call(0.16):
		for k in 1 + rng.randi() % 3:
			put.call(YardKit.GNOME, before if chance.call(0.6) else near, 0.2, front.rotated(rng.randf_range(-0.9, 0.9)), [Color(0.20, 0.34, 0.62), Color(0.24, 0.48, 0.28), Color(0.66, 0.22, 0.20)][rng.randi() % 3], rng.randf_range(0.8, 1.15))
	for e: Array in [[YardKit.BIRDBATH, 0.07, 0.45], [YardKit.ORB, 0.07, 0.3], [YardKit.WHEEL, 0.05, 0.6], [YardKit.WELL, 0.03, 0.9], [YardKit.GOOSE, 0.06, 0.3], [YardKit.FLAGPOLE, 0.035, 0.5], [YardKit.BENCH, 0.05, 0.9]]:
		if chance.call(e[1]):
			put.call(e[0], before, e[2], front, [Color(0.55, 0.38, 0.25), Color(0.30, 0.44, 0.60), Color(0.66, 0.22, 0.30)][rng.randi() % 3])
	if chance.call(0.04):
		put.call(YardKit.FOR_SALE, before, 0.6, front, [Color(0.66, 0.13, 0.12), Color(0.12, 0.25, 0.48)][rng.randi() % 2])
	if chance.call(0.45):
		yard._put(YardKit.CART, _at(mh, rng.randf_range(0.4, 1.4), mh.wide + 0.45), mh.ay, 0.34, FrontYards.CARTS[int(mh.park.get("seed", 3)) % FrontYards.CARTS.size()])
	if chance.call(0.10):
		yard._put(YardKit.WOODPILE, _at(mh, long * 0.6, mh.wide + 0.40), mh.ay, 0.40)
	if chance.call(0.5) and float(y.care) > 0.35:
		# Pots along the steps.
		for k in 1 + rng.randi() % 3:
			yard._put(YardKit.POT, yard.plans[y.bi].c + door * (0.35 + k * 0.45) + mh.ax * (1.35 if rng.randf() < 0.5 else -1.35), door, 0.17, FrontYards.PETALS[rng.randi() % FrontYards.PETALS.size()])
	if chance.call(0.30) and not mh.model in ["canned", "metal"]:
		var a := _at(mh, -0.45, 0.6)
		for k in int(mh.wide / 0.85) - 1:
			yard._put([YardKit.BUSH, YardKit.BOX, YardKit.HOSTA][int(mh.seed) % 3], a + mh.ay * k * 0.85, front, 0.3, FrontYards.GREEN[int(mh.seed) / 3 % FrontYards.GREEN.size()], 0.8)
