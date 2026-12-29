class_name FrontSteps
extends RefCounted
## The steps up to doors: concrete, brick, stone or wood, with a landing, a small porch, side walls or railings. plan() runs
## when a tile is near, after Facade.plan() has moved the doors, and marks each door it takes care of with "stoop" (the
## others get InteriorBuilder._front_steps()). Safe on worker threads.

const LEAST := 0.06              ## a door this high above the ground needs steps
const HIGHEST := 3.2
const LOWER := 0.02              ## than the floor inside
const RISE := 0.18
const TREAD := 0.29
const CAP := 0.05                ## thickness of the slabs on top
const NOSE := 0.025              ## and how far they stick out
const RAIL_FROM := 0.55          ## from this height on there is always a railing
const CHEEK := 0.24              ## width of the walls beside the steps

enum {PLAIN, PYRAMID, CHEEKS, PORCH}

const CONCRETE := [Color(0.60, 0.59, 0.56), Color(0.52, 0.51, 0.49), Color(0.66, 0.63, 0.57), Color(0.56, 0.52, 0.48)]
const LIMESTONE := [Color(0.66, 0.62, 0.54), Color(0.58, 0.57, 0.54), Color(0.50, 0.49, 0.47)]
const WOOD := [Color(0.60, 0.42, 0.28), Color(0.52, 0.49, 0.45), Color(0.46, 0.27, 0.19), Color(0.45, 0.44, 0.43), Color(0.40, 0.29, 0.22), Color(0.42, 0.45, 0.48)]
const BLACK := Color(0.06, 0.06, 0.065, Surfaces.F_METAL / 255.0)
const WHITE := Color(0.88, 0.88, 0.86, Surfaces.F_PLASTIC / 255.0)


## [{"door", "bi", "c", "e", "out", "z", "low": ground at the foot, "steps", "shape", "wide" and "deep" of the landing, "stair": width
## of the steps, "body", "cap", "rail": colours, "kind": which railing or -1, "wood", "poly": landing, "way": with the steps}, ...]
static func plan(t: Dictionary, plans: Array, looks: Array, occ: Dictionary) -> Array:
	var out := []
	for bi in plans.size():
		var p: Dictionary = plans[bi]
		if p.is_empty() or looks[bi].is_empty() or p.kind in FloorPlanner.OWN_ROOMS or p.has("hosp"):
			continue
		for d: Dictionary in InteriorBuilder.all_doors(p):
			if d.has("deck") or d.has("bay") or float(d.floor) - float(d.ground) <= LEAST:
				continue
			var s := _one(t, d, bi, looks[bi], p.kind == "house", occ, t.vec.buildings[bi].get("mh", {}), is_same(d, p))
			if not s.is_empty():
				d["stoop"] = {"poly": s.poly, "z": s.z, "way": s.way, "foot": foot_of(s), "turned": s.has("turn")}
				out.append(s)
	return out


static func _one(t: Dictionary, d: Dictionary, bi: int, look: Dictionary, home: bool, occ: Dictionary, mh := {}, main := true) -> Dictionary:
	var e: Vector2 = d.e
	var away: Vector2 = -d["in"]
	var c: Vector2 = d.c
	var z := float(d.floor) - LOWER
	if z - float(d.ground) > HIGHEST:
		return {}
	var rnd := YardFences._hash(t, c, 71)
	var door := InteriorBuilder.door_w(d)
	var s := {"door": d, "bi": bi, "c": c, "e": e, "out": away, "z": z, "rnd": rnd}
	_look(s, look, home)
	if not mh.is_empty():
		_at_trailer(s, mh)
	var ring: PackedVector2Array = occ.rings[bi]
	var left := c.distance_to(ring[int(d.q)])             # how far the wall goes on beside the door
	var right := c.distance_to(ring[(int(d.q) + 1) % ring.size()])
	var pick := YardFences._share(rnd, 1)
	var width := door + 0.45 + 0.5 * YardFences._share(rnd, 2)
	var steps := ceili((z - float(d.ground)) / RISE)
	s["shape"] = PLAIN
	if not mh.is_empty():
		s.shape = PORCH if main and TrailerParks.has_porch(mh) else PLAIN
	elif home and pick < 0.30:
		s.shape = PORCH
	elif not s.wood and steps in [2, 3, 4] and pick < 0.52:
		s.shape = PYRAMID
	elif not s.wood and steps >= 3 and pick < 0.78:
		s.shape = CHEEKS
	# Smaller until nothing is in the way.
	for deep: float in ([1.8, 1.35, 0.9] if s.shape == PORCH else [1.2, 0.9, 0.6]):
		s["deep"] = deep if not s.wood else (1.8 if deep > 1.4 else 0.9)
		s["stair"] = width
		s["lo"] = -width * 0.5
		s["up"] = width * 0.5
		if s.shape == PORCH:
			var wide := 2.9 + 1.8 * YardFences._share(rnd, 3)
			var move := (YardFences._share(rnd, 4) - 0.5) * (wide - width)
			s.lo = maxf(move - wide * 0.5, -left + 0.08)
			s.up = minf(move + wide * 0.5, right - 0.08)
			s.lo = minf(s.lo, -width * 0.5)
			s.up = maxf(s.up, width * 0.5)
		_foot(t, s)
		if _free(s, ring, occ):
			break
		if s.shape != PLAIN and deep < 1.0:
			s.shape = PLAIN
			s.lo = -width * 0.5
			s.up = width * 0.5
			s.deep = 0.9 if s.wood else 0.6
			_foot(t, s)
	if not mh.is_empty():
		_turn(t, s, ring, occ, width)
	var high: float = z - float(s.low)
	var want := high > RAIL_FROM or int(s.steps) > 1 and YardFences._share(rnd, 0) < 0.35
	if s.shape == PYRAMID or not want:
		s.kind = -1
	s["one_side"] = high < 0.9 and rnd % 4 == 0
	if s.has("turn"):
		s.turn.kind = s.kind
		s.turn.one_side = false
	return s


## Where one stands before going up.
static func foot_of(s: Dictionary) -> Vector2:
	var v: Dictionary = s.get("turn", s)
	return (v.c as Vector2) + (v.out as Vector2) * (float(v.deep) + int(v.steps) * TREAD + 0.45)


## Between trailers there is often no room for steps straight out: then they go down along the wall. "turn" is what _build() makes then:
## the same as other steps, but their back is where the landing ends, and their side ("wall": -1 or 1) is at the home.
static func _turn(t: Dictionary, s: Dictionary, ring: PackedVector2Array, occ: Dictionary, width: float) -> void:
	var tight := not _free(s, ring, occ)
	if not tight and (s.shape != PLAIN or YardFences._share(s.rnd, 8) > 0.25):
		return
	var deep := 1.02 if s.wood else 0.96
	var first := 1.0 if YardFences._share(s.rnd, 9) < 0.5 else -1.0
	for m: float in [first, -first]:
		var v := s.duplicate()
		v.merge({"c": (s.c as Vector2) - (s.e as Vector2) * m * width * 0.5 + (s.out as Vector2) * deep * 0.5, "e": (s.out as Vector2) * -m,
			"out": (s.e as Vector2) * m, "shape": PLAIN, "deep": width, "stair": deep, "lo": -deep * 0.5, "up": deep * 0.5, "wall": m}, true)
		_foot(t, v)
		if _free(v, ring, occ):
			s["turn"] = v
			s.shape = PLAIN
			s.lo = -width * 0.5
			s.up = width * 0.5
			for key: String in ["steps", "low", "deepest", "poly", "way"]:
				s[key] = v[key]
			s.deep = deep
			return


## How many steps, down to where the ground is at their foot; and the areas.
static func _foot(t: Dictionary, s: Dictionary) -> void:
	var c: Vector2 = s.c
	var n := 1
	for _round in 5:
		var foot: Vector2 = c + (s.out as Vector2) * (float(s.deep) + n * TREAD)
		s["low"] = minf(MapTileBuilder.height_at(t, foot.x, foot.y), float(s.z) - 0.04)
		n = maxi(n, ceili((float(s.z) - float(s.low)) / RISE))
	s["steps"] = n
	var e: Vector2 = s.e
	var away: Vector2 = s.out
	var more := 0.0
	if s.shape == PYRAMID:
		more = (n - 1) * TREAD
	elif s.shape == CHEEKS:
		more = CHEEK
	var half := float(s.stair) * 0.5 + more
	var lo := minf(s.lo, -half)
	var up := maxf(s.up, half)
	s["poly"] = PackedVector2Array([c + e * float(s.lo), c + e * float(s.up), c + e * float(s.up) + away * float(s.deep), c + e * float(s.lo) + away * float(s.deep)])
	var far: float = float(s.deep) + n * TREAD
	s["way"] = PackedVector2Array([c + e * lo, c + e * up, c + e * up + away * (far + 0.7), c + e * lo + away * (far + 0.7)])
	# The ground under it, for how deep the walls go.
	var least: float = s.low
	for x: float in [lo, 0.0, up]:
		for y: float in [0.1, s.deep, far]:
			var p := c + e * x + away * y
			least = minf(least, MapTileBuilder.height_at(t, p.x, p.y))
	s["deepest"] = maxf(least, float(s.low) - 1.5) - 0.12


## Is no other building, nor another wing of this one, where the steps go?
static func _free(s: Dictionary, ring: PackedVector2Array, occ: Dictionary) -> bool:
	var way: PackedVector2Array = s.way
	for u: float in [0.03, 0.5, 0.97]:
		for v: float in [0.12, 0.5, 1.0]:
			var p := way[0].lerp(way[1], u).lerp(way[3].lerp(way[2], u), v)
			if Geometry2D.is_point_in_polygon(p, ring) or InteriorBuilder._inside_other(occ, p, s.bi):
				return false
	return true


## Boards, or blocks of concrete that came with the lot.
static func _at_trailer(s: Dictionary, mh: Dictionary) -> void:
	if not s.wood and int(s.rnd) % 100 < 78:
		var wood := Color(WOOD[int(s.rnd) / 7 % (WOOD.size() if float(mh.worn) < 0.6 else 4)], Surfaces.F_WOOD / 255.0)
		s.wood = true
		s.cap = wood
		s.body = wood.darkened(0.25)
		s.body.a = wood.a
		s.rail = wood
		s.kind = TrimKit.RAIL_WOOD
	elif not s.wood:
		s.body = Color(CONCRETE[int(s.rnd) % CONCRETE.size()], Surfaces.CMU / 255.0)
		s.cap = Color(CONCRETE[int(s.rnd) % CONCRETE.size()], Surfaces.CONCRETE_OLD / 255.0)


## What they are made of, to go with the house.
static func _look(s: Dictionary, look: Dictionary, home: bool) -> void:
	var rnd: int = s.rnd
	var wall: Color = look.finish.wall
	var layer := roundi(wall.a * 255.0)
	var brick := layer >= Surfaces.BRICK and layer <= Surfaces.BRICK_GLAZED or layer >= Surfaces.BRICK_ENGLISH and layer <= Surfaces.BRICK_PEELING or layer in Apartments.BRICKWORK
	var stone := not brick and layer >= Surfaces.MASONRY_FIRST and layer <= Surfaces.MASONRY_LAST
	var pick := YardFences._share(rnd, 7)
	var gray: Color = CONCRETE[rnd / 3 % CONCRETE.size()]
	var plain := Color(gray, Surfaces.CONCRETE_OLD / 255.0)
	var slab := Color(LIMESTONE[rnd / 5 % LIMESTONE.size()], Surfaces.CONCRETE_OLD / 255.0)
	s["wood"] = home and pick < (0.10 if brick or stone else 0.38)
	s["body"] = plain
	s["cap"] = plain
	s["kind"] = TrimKit.RAIL_METAL
	s["rail"] = BLACK if rnd % 5 < 4 else WHITE
	if s.wood:
		var wood := Color(WOOD[rnd / 7 % WOOD.size()], Surfaces.F_WOOD / 255.0)
		s.cap = wood
		s.body = Color(0.84, 0.84, 0.81, Surfaces.F_PLASTIC / 255.0) if rnd % 2 == 0 else wood.darkened(0.25)
		s.body.a = Surfaces.F_PLASTIC / 255.0 if rnd % 2 == 0 else wood.a
		s.rail = s.body if rnd % 2 == 0 else wood
		s.kind = TrimKit.RAIL_WOOD
	elif pick < 0.62 if not (brick or stone) else pick < 0.35:
		pass                                       # all concrete
	elif stone or not brick and pick > 0.84:
		s.body = wall if stone else Color(0.55, 0.52, 0.48, [Surfaces.FIELDSTONE, Surfaces.LEDGESTONE, Surfaces.COBBLE][rnd % 3] / 255.0)
		s.cap = slab
	else:
		var tint: Color = BuildingFinish.BRICKS[rnd / 11 % 6]
		s.body = wall if brick else Color(tint, Surfaces.BRICK / 255.0)
		s.cap = slab


static func add(parts: TrimKit.Parts, list: Array) -> void:
	for s: Dictionary in list:
		_build(parts, s.get("turn", s))


static func _build(parts: TrimKit.Parts, s: Dictionary) -> void:
	var away := Vector3(s.out.x, 0, s.out.y)
	var along := Vector3(s.e.x, 0, s.e.y)
	var z: float = s.z
	var deep: float = s.deep
	var n: int = s.steps
	var base: float = s.deepest
	var half: float = float(s.stair) * 0.5
	var rise := (z - float(s.low)) / n
	var at := func(x: float, y: float, h: float) -> Vector3:
		return Vector3(s.c.x, h, s.c.y) + along * x + away * y
	# A block with a slab on it, from x0 to x1 and y0 to y1, its top at `top`. `nose`: how far the slab sticks out at the sides.
	var block := func(x0: float, x1: float, y0: float, y1: float, top: float, nose: float) -> void:
		parts.put(TrimKit.BLOCK, at.call(x0, y0, base), at.call(x1, y0, base), top - CAP - base, away, s.body, y1 - y0)
		parts.put(TrimKit.SLAB, at.call(x0 - nose, y0, top - CAP - TrimKit.UP), at.call(x1 + nose, y0, top - CAP - TrimKit.UP), 1.0, away, s.cap, y1 - y0 + NOSE)
	block.call(s.lo, s.up, 0.0, deep, z - (0.004 if s.wood else 0.0), NOSE)
	if s.wood:
		for k in roundi(deep / TrimKit.STRIP):
			parts.put(TrimKit.PLANKS, at.call(s.lo, k * TrimKit.STRIP, z - TrimKit.UP), at.call(s.up, k * TrimKit.STRIP, z - TrimKit.UP), 1.0, away, s.cap)
	var pyramid: bool = s.shape == PYRAMID
	for k in range(1, n):
		var top := z - rise * k
		var y0 := deep + (k - 1) * TREAD
		var side := k * TREAD if pyramid else 0.0
		block.call(-half - side, half + side, y0, y0 + TREAD, top, 0.0 if s.shape == CHEEKS else NOSE)
		if pyramid:
			for x: float in [-half - side, half + side - TREAD]:
				block.call(x, x + TREAD, 0.0, y0, top, 0.0)
	# What one walks on, and the sides.
	var far := deep + n * TREAD
	var end := float(s.low) - 0.03
	parts.face(parts.solid, at.call(s.lo, 0.0, z), at.call(s.up, 0.0, z), at.call(s.up, deep, z), at.call(s.lo, deep, z))
	if pyramid:
		var wide := half + n * TREAD
		parts.face(parts.solid, at.call(-half, deep, z), at.call(half, deep, z), at.call(wide, far, end), at.call(-wide, far, end))
		for m: float in [-1.0, 1.0]:
			parts.face(parts.solid, at.call(half * m, 0.0, z), at.call(half * m, deep, z), at.call(wide * m, far, end), at.call(wide * m, 0.0, end))
		return
	parts.wall(at.call(s.lo, 0.0, 0.0), at.call(s.lo, deep, 0.0), base, z)
	parts.wall(at.call(s.up, 0.0, 0.0), at.call(s.up, deep, 0.0), base, z)
	for g: Array in [[s.lo, -half], [half, s.up]]:
		if float(g[1]) - float(g[0]) > 0.02:
			parts.wall(at.call(g[0], deep, 0.0), at.call(g[1], deep, 0.0), base, z)
	parts.face(parts.solid, at.call(-half, deep, z), at.call(half, deep, z), at.call(half, far, end), at.call(-half, far, end))
	for x: float in [-half, half]:
		parts.solid.append_array([at.call(x, deep, z), at.call(x, far, end), at.call(x, deep, base)])
	if s.shape == CHEEKS:
		_cheeks(parts, s, at, block, half, rise)
	if s.kind >= 0:
		_rails(parts, s, at, half, rise, away)


## Walls on both sides of the steps that go down in two stages.
static func _cheeks(parts: TrimKit.Parts, s: Dictionary, at: Callable, block: Callable, half: float, rise: float) -> void:
	var n: int = s.steps
	var deep: float = s.deep
	var first := n / 2                       # the upper stage goes along this many steps
	var stages := [[deep - 0.25, deep + first * TREAD, float(s.z) + 0.06], [deep + first * TREAD, deep + (n - 1) * TREAD + 0.12, float(s.z) - rise * first + 0.06]]
	for g: Array in stages:
		for m: float in [-1.0, 1.0]:
			var x0 := minf(half * m, (half + CHEEK) * m)
			var x1 := maxf(half * m, (half + CHEEK) * m)
			block.call(x0, x1, g[0], g[1], g[2], NOSE)
			parts.face(parts.solid, at.call(x0, g[0], g[2]), at.call(x1, g[0], g[2]), at.call(x1, g[1], g[2]), at.call(x0, g[1], g[2]))
			for x: float in [x0, x1]:
				parts.wall(at.call(x, g[0], 0.0), at.call(x, g[1], 0.0), s.deepest, g[2])
			parts.wall(at.call(x0, g[1], 0.0), at.call(x1, g[1], 0.0), s.deepest, g[2])


static func _rails(parts: TrimKit.Parts, s: Dictionary, at: Callable, half: float, rise: float, away: Vector3) -> void:
	var z: float = s.z
	var n: int = s.steps
	var deep: float = s.deep
	var thick: float = 1.0
	var post := TrimKit.POST if s.kind == TrimKit.RAIL_WOOD else TrimKit.MAST
	var stand := func(x: float, y: float, h: float) -> void:
		parts.stand(post, at.call(x, y, h - 0.02), thick + 0.03, away, s.rail)
	var bar := func(x0: float, y0: float, h0: float, x1: float, y1: float, h1: float) -> void:
		var a: Vector3 = at.call(x0, y0, h0)
		var b: Vector3 = at.call(x1, y1, h1)
		var m := maxi(1, ceili(a.distance_to(b) / 1.9))
		var side := ((b - a) * Vector3(1, 0, 1)).cross(Vector3.UP).normalized()
		for k in m:
			parts.put(s.kind, a.lerp(b, float(k) / m) - Vector3.UP * TrimKit.UP, a.lerp(b, float(k + 1) / m) - Vector3.UP * TrimKit.UP, 1.0, side, s.rail)
			if k > 0:
				var p := a.lerp(b, float(k) / m)
				parts.stand(post, p - Vector3.UP * 0.02, thick + 0.03, away, s.rail)
		parts.wall(a, b, 0.0, 1.0, true)
	var y1 := deep - 0.06
	if s.has("wall"):
		var x0: float = (half - 0.06) * s.wall
		stand.call(x0, 0.06, z)
		bar.call(x0, 0.06, z, -x0, 0.06, z)
	for m: float in [-1.0, 1.0]:
		if s.one_side and m > 0.0 or s.get("wall", 0.0) == m:
			continue
		var edge: float = float(s.lo) + 0.06 if m < 0.0 else float(s.up) - 0.06
		var x := (half - 0.06) * m
		# Along the side of the landing, its front, and down the steps.
		if deep > 0.7:
			stand.call(edge, 0.06, z)
			bar.call(edge, 0.06, z, edge, y1, z)
		stand.call(edge, y1, z)
		if absf(edge - x) > 0.25:
			bar.call(edge, y1, z, x, y1, z)
			stand.call(x, y1, z)
		if n > 1:
			var y2 := deep + (n - 1.5) * TREAD
			var h2 := z - rise * (n - 1)
			bar.call(x, y1, z, x, y2, h2)
			stand.call(x, y2, h2)
