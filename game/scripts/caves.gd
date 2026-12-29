class_name Caves
extends RefCounted
## Caves, far from every road and on no map: a pile of rock in the woods with a dark opening, and behind it a way down. Few of the
## tiles with woods have one, more in the Upper Peninsula, where some are the mines of people long gone.
## plan() decides with the tile (Wilds asks for it, before boulders and cabins take the place), CaveKit makes the rock and the rooms,
## Underground puts them into the world near the player and cuts the way in out of the ground.
##
## A cave: {"id", "kind": "den" (one room), "cave" or "mine", "p": the middle of its mouth, "dir": the way in, "parts": [Part],
## "spots": [Spot] rooms and corners of its ways, "bb", "low", "high": how deep and how high it all is, "ring": what is cut out of the ground,
## "stones": the rock over the mouth, "items": [[model, place, way it looks], ...], "glow": [[place, colour], ...], "pool": [middle, radius, level] or null,
## "bats": number of the spot where they hang or -1, "seed"}. Everything in the tile's coordinates.
## It is a function of the place alone, the same in every game. Safe on worker threads.

const TILE := 1000.0
const CHANCE := 0.06                 ## of the tiles with a lot of woods have one ...
const CHANCE_UP := 0.11              ## ... and in the Upper Peninsula
const COVER := 2.3                   ## at least so much rock over a room
const STEEP := 0.44                  ## no way goes down steeper than that (rise over run)
const LEVEL := 1.0                   ## behind the mouth it is level at first
const CUT := 0.35                    ## from here on the ground over the way in is open
const MOUTH_HIGH := 2.55
const EDGE := 75.0                   ## a cave stays inside its tile
const WET := [GroundPaint.WATER, GroundPaint.WETLAND, GroundPaint.BANK]
const FADE := 6.5                    ## after so many meters of a way daylight has gone down to a third

static var _walls: FastNoiseLite
static var _floors: FastNoiseLite


## A room or a stretch of a way: what is hollow. A way goes from a to b, a room is round a (b is the same).
class Part:
	var a: Vector2
	var b: Vector2
	var za := 0.0                    ## the floor at both ends
	var zb := 0.0
	var ra := 1.0                    ## half its width (of a room also along)
	var rb := 1.0
	var ha := 2.5                    ## height
	var hb := 2.5
	var square := false              ## dug by people
	var s0 := 0.0                    ## how far it is from the mouth to either end
	var s1 := 0.0
	var room := false
	var long := 0.0
	var _d: Vector2

	func done() -> Part:
		long = a.distance_to(b)
		_d = (b - a) / long if long > 0.001 else Vector2.ZERO
		return self

	## How far along p is, 0 to 1.
	func along(p: Vector2) -> float:
		return clampf((p - a).dot(_d) / long, 0.0, 1.0) if long > 0.001 else 0.0

	## Meters from p to its wall or ceiling, below 0 inside. (The floor is another matter, see floor_under.)
	func far(p: Vector3) -> float:
		var q := Vector2(p.x, p.z)
		var t := clampf((q - a).dot(_d) / long, 0.0, 1.0) if long > 0.001 else 0.0
		var side := q.distance_to(a + _d * (t * long))
		var r := lerpf(ra, rb, t)
		var h := lerpf(ha, hb, t)
		var y := p.y - lerpf(za, zb, t)
		if square:
			return maxf(side - r, y - h)
		var up := (y - 0.38 * h) / (0.62 * h)
		side /= r
		return (sqrt(side * side + up * up) - 1.0) * minf(r, 0.62 * h)

	## How far from the mouth somebody at q is.
	func from_mouth(q: Vector2) -> float:
		return s0 + q.distance_to(a) if room else lerpf(s0, s1, along(q))

	func box() -> AABB:
		var r := maxf(ra, rb)
		return AABB(Vector3(minf(a.x, b.x) - r, minf(za, zb), minf(a.y, b.y) - r), Vector3(absf(a.x - b.x) + 2.0 * r, absf(za - zb) + maxf(ha, hb), absf(a.y - b.y) + 2.0 * r))


## Where ways meet or turn.
class Spot:
	var p: Vector2
	var z := 0.0
	var r := 0.0                     ## 0: only a corner
	var high := 0.0
	var from := -1                   ## the spot before it, on the way in
	var s := 0.0
	var use := ""


static func prepare() -> void:
	if _walls != null:
		return
	_walls = FastNoiseLite.new()
	_walls.seed = 77
	_walls.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_walls.frequency = 0.21
	_walls.fractal_octaves = 2
	_floors = FastNoiseLite.new()
	_floors.seed = 78
	_floors.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_floors.frequency = 0.33


# ------------------------------------------------------------------ asking

## Meters from p to the rock around a cave, below 0 in it. rough: with the bumps of its walls.
static func hollow(c: Dictionary, p: Vector3, rough := true) -> float:
	var best := INF
	var bump := bump_at(c, p.x, p.z) if rough else 0.0
	var wall := _walls.get_noise_3dv(p) if rough else 0.0
	var quiet := quiet_at(c, Vector2(p.x, p.z))
	for a: Part in c.parts:
		best = minf(best, a.far(p) + rough_of(wall, a.square, quiet))
	return maxf(best, floor_at(c, Vector2(p.x, p.z)) + bump - p.y)


## Where the floor should be at a place in a cave: of the way that leads past it, not of the round end of the next one. (No two are over each other.)
static func floor_at(c: Dictionary, q: Vector2) -> float:
	var best := INF
	var z: float = c.z
	for a: Part in c.parts:
		var t := (q - a.a).dot(a._d) / a.long if a.long > 0.001 else 0.0
		var on := clampf(t, 0.0, 1.0)
		var far := q.distance_to(a.a + a._d * (on * a.long)) / lerpf(a.ra, a.rb, on) + (3.0 if on != t else 0.0)
		if far < best:
			best = far
			z = lerpf(a.za, a.zb, on)
	return z


## What the noise does to a wall. It bulges less into the room than out of it: somebody has to fit through.
## quiet: how much of that there is, see quiet_at().
static func rough_of(noise: float, square: bool, quiet: float) -> float:
	return noise * (0.18 if square else 0.75 * quiet if noise < 0.0 else 0.22)


## Little of it near the mouth, where there isn't much rock around it.
static func quiet_at(c: Dictionary, q: Vector2) -> float:
	return smoothstep(2.0, 9.0, (q - (c.p as Vector2)).dot(c.dir))


## How far the floor there is over or under where it should be: it isn't even, and there is the bed of the pool.
static func bump_at(c: Dictionary, x: float, z: float) -> float:
	var b := _floors.get_noise_2d(x, z) * 0.10
	if c.pool != null:
		var d := Vector2(x, z).distance_to(c.pool[0]) / float(c.pool[1])
		b -= 0.60 * maxf(1.0 - d * d * 0.85, 0.0)
	return b


## Is a point in a cave, or so close to it?
static func holds(c: Dictionary, p: Vector3, more := 0.0) -> bool:
	if not (c.bb as AABB).grow(more + 0.1).has_point(p) or before(c, p) < CUT:
		return false
	if p.y < floor_at(c, Vector2(p.x, p.z)) - 0.35 - more:
		return false
	for a: Part in c.parts:
		if a.far(p) < more:
			return true
	return false


## How far behind the line of the mouth a point is. Deep down everything is.
static func before(c: Dictionary, p: Vector3) -> float:
	return INF if p.y < float(c.z) - 1.6 else (Vector2(p.x, p.z) - (c.p as Vector2)).dot(c.dir)


## The floor under somebody whose feet are not above y, or -INF where there is none.
static func floor_under(c: Dictionary, q: Vector2, y: float) -> float:
	var p := Vector3(q.x, y - 0.25, q.y)
	if not (c.bb as AABB).grow(0.3).has_point(p) or before(c, p) < CUT:
		return -INF
	var f := floor_at(c, q)
	if f > y + 0.25:
		return -INF
	p.y = maxf(p.y, f + 0.3)
	for a: Part in c.parts:
		if a.far(p) < 0.25:
			return f + bump_at(c, q.x, q.y)
	return -INF


## How far somebody has to go from there to the mouth.
static func from_mouth(c: Dictionary, p: Vector3) -> float:
	var best := INF
	var out := 0.0
	for a: Part in c.parts:
		var d := a.far(p)
		if d < best:
			best = d
			out = a.from_mouth(Vector2(p.x, p.z))
	return out


## How much of the day gets there, 0 to 1.
static func day_at(s: float) -> float:
	return exp(-maxf(s - 0.5, 0.0) / FADE)


## The same with what glows down there.
static func light_at(c: Dictionary, p: Vector3) -> float:
	var sum := day_at(from_mouth(c, p)) + 0.03
	for g: Array in c.glow:
		sum += 0.5 * (g[1] as Color).a / (1.0 + p.distance_squared_to(g[0]) * 0.35)
	return clampf(sum, 0.03, 1.0)


## The way from a spot to the open, as places over the floor.
static func way_out(c: Dictionary, spot: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	while spot >= 0:
		var s: Spot = c.spots[spot]
		out.append(Vector3(s.p.x, s.z + (1.6 if s.r == 0.0 else minf(s.high * 0.55, 2.6)), s.p.y))
		spot = s.from
	out.append(Vector3(c.p.x - c.dir.x * 3.0, float(c.z) + 1.7, c.p.y - c.dir.y * 3.0))
	return out


# ------------------------------------------------------------------ where

static func _luck(id: String) -> float:
	return float(absi(hash([id, "is there one"])) % 10000) / 10000.0


## Might there be one? (For tests: not in a tile where this is false.)
static func maybe(id: String) -> bool:
	return _luck(id) < CHANCE_UP


## The cave of a tile, or {}. around: its roads and buildings; region: Woods.regions_at.
static func plan(t: Dictionary, around: Wilds.Around, region: PackedFloat32Array, woods: float, out: Dictionary) -> Dictionary:
	var up := region[2] + region[3]
	var id := "cave_%d_%d" % [t.i, t.j]
	if _luck(id) >= lerpf(CHANCE, CHANCE_UP, up) * smoothstep(0.22, 0.45, woods):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([id, "place"])
	rng.randf()
	var luck := rng.randf()
	var kind := "den" if luck < 0.34 else "mine" if luck > 1.0 - 0.36 * up else "cave"
	for only: String in [kind, "den"]:
		for _n in 14:
			var at := _spot(t, around, rng, out)
			if at.is_empty():
				break
			var c := _dig(t, around, rng, only, at[0], at[1])
			if not c.is_empty():
				c["id"] = id
				c["seed"] = absi(hash(id))
				_furnish(c, rng)
				return c
	return {}


## [the middle of a mouth, the way in]: in the woods, best where the ground rises behind it.
static func _spot(t: Dictionary, around: Wilds.Around, rng: RandomNumberGenerator, out: Dictionary) -> Array:
	var best := []
	var most := -INF
	var camps: Dictionary = t.get("camps", {}).get("keep", {})
	for _n in 60:
		var p := Vector2(rng.randf_range(EDGE, TILE - EDGE), rng.randf_range(EDGE, TILE - EDGE))
		if Wilds._cover(t, p) != GroundPaint.TREE:
			continue
		var h := MapTileBuilder.height_at(t, p.x, p.y)
		var slope := Vector2(MapTileBuilder.height_at(t, p.x + 7.0, p.y) - MapTileBuilder.height_at(t, p.x - 7.0, p.y), MapTileBuilder.height_at(t, p.x, p.y + 7.0) - MapTileBuilder.height_at(t, p.x, p.y - 7.0)) / 14.0
		var steep := slope.length()
		if steep > 0.42 or steep < most:
			continue
		var dir := slope / steep if steep > 0.03 else Vector2.from_angle(rng.randf() * TAU)
		var ok := true
		for q in 12:
			var o := p + dir * 4.0 + Vector2.from_angle(TAU * q / 12.0) * 13.0
			ok = ok and Wilds._cover(t, o) & 127 in [GroundPaint.TREE, GroundPaint.SHRUB, GroundPaint.MOSS]
		# Level enough from one side of the mouth to the other, and before it.
		var side := dir.orthogonal() * 3.0
		ok = ok and absf(MapTileBuilder.height_at(t, p.x + side.x, p.y + side.y) - MapTileBuilder.height_at(t, p.x - side.x, p.y - side.y)) < 0.9
		ok = ok and h - MapTileBuilder.height_at(t, p.x - dir.x * 4.0, p.y - dir.y * 4.0) < 1.7
		if not ok or around.near(p + dir * 5.0, 90.0, 32.0, 120.0) or Wilds.taken(t, p, 2.4) or (not camps.is_empty() and Campgrounds.crowds(camps, p, 60.0)) or Airfields.covers(t, p):
			continue
		if Lighthouses.grounds(t).any(func(r: PackedVector2Array) -> bool: return Mall.away(p, r) < 80.0):
			continue
		most = steep
		best = [p, dir]
	return best


## The lowest ground over a circle; -INF if something is there that has to stay away from caves.
static func _ground(t: Dictionary, around: Wilds.Around, p: Vector2, r: float) -> float:
	var low := INF
	if p.x < r + 12.0 or p.y < r + 12.0 or p.x > TILE - r - 12.0 or p.y > TILE - r - 12.0 or around.near(p, r + 10.0, r * 0.5, r + 30.0):
		return -INF
	for q in 13:
		var o := p + (Vector2.from_angle(TAU * q / 6.0) * r * (1.0 if q < 6 else 0.5) if q < 12 else Vector2.ZERO)
		if Wilds._cover(t, o) & 127 in WET:
			return -INF
		low = minf(low, MapTileBuilder.height_at(t, o.x, o.y))
	return low


# ------------------------------------------------------------------ rooms and ways

class Digger:
	var t: Dictionary
	var around: Wilds.Around
	var rng: RandomNumberGenerator
	var parts: Array = []
	var spots: Array = []
	var square := false

	func way(from: int, to: Vector2, z: float, r: float, h: float) -> int:
		var o: Spot = spots[from]
		var w := Part.new()
		w.a = o.p
		w.b = to
		w.za = o.z
		w.zb = z
		w.ra = r
		w.rb = r
		w.ha = h
		w.hb = h
		w.square = square
		w.s0 = o.s
		w.s1 = o.s + o.p.distance_to(to)
		parts.append(w.done())
		var s := Spot.new()
		s.p = to
		s.z = z
		s.from = from
		s.s = w.s1
		s.high = h
		spots.append(s)
		return spots.size() - 1

	func room(at: int, r: float, h: float) -> void:
		var s: Spot = spots[at]
		s.r = r
		s.high = h
		var w := Part.new()
		w.a = s.p
		w.b = s.p
		w.za = s.z
		w.zb = s.z
		w.ra = r
		w.rb = r
		w.ha = h
		w.hb = h
		w.room = true
		w.s0 = s.s
		w.s1 = s.s
		parts.append(w.done())
		# Not quite round.
		for q in 2 if r > 3.0 else 1:
			var o := Part.new()
			o.a = s.p + Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.45, 0.62)
			o.b = o.a
			o.za = s.z
			o.zb = s.z
			o.ra = r * rng.randf_range(0.50, 0.70)
			o.rb = o.ra
			o.ha = h * rng.randf_range(0.6, 0.9)
			o.hb = o.ha
			o.room = true
			o.s0 = s.s
			o.s1 = s.s
			parts.append(o.done())

	## Is a room of that size there clear of everything but the way to it?
	func clear(p: Vector2, r: float) -> bool:
		for a: Part in parts:
			var d := Geometry2D.get_closest_point_to_segment(p, a.a, a.b).distance_to(p) if a.long > 0.0 else a.a.distance_to(p)
			if d < r + maxf(a.ra, a.rb) + 2.6:
				return false
		return true

	## On from a spot into a new room so far away. -1 if there is no place for it.
	func on(from: int, heading: float, spread: float, long: float, r: float, h: float, width: float, tall: float, corners := 1) -> int:
		var o: Spot = spots[from]
		for _n in 14:
			var a := heading + rng.randf_range(-spread, spread)
			var goal := o.p + Vector2.from_angle(a) * (o.r + long + r)
			if not clear(goal, r * 1.1):
				continue
			var low := Caves._ground(t, around, goal, r * 1.3)
			if low == -INF:
				continue
			var z := minf(o.z - rng.randf_range(0.2, 1.4), low - COVER - h)
			if o.z - z > STEEP * long * 0.92:
				continue
			# Out of the old room level, then down with a bend or two, and level into the new one.
			var out := Vector2.from_angle(a)
			var side := out.orthogonal()
			var first := parts.size()
			var had := spots.size()
			var at := from
			if o.r > 0.5:
				at = way(at, o.p + out * o.r * 0.85, o.z, width, tall)
			var start: Vector2 = spots[at].p
			var end := goal - out * r * 0.85
			var ok := true
			for q in corners:
				var f := (q + 1.0) / (corners + 1.0)
				var p := start.lerp(end, f) + side * rng.randf_range(-0.16, 0.16) * long
				at = way(at, p, lerpf(o.z, z, f), width * rng.randf_range(0.9, 1.25), tall * rng.randf_range(0.95, 1.2))
			at = way(at, end, z, width, tall)
			at = way(at, goal, z, width, tall)
			for q in range(first, parts.size()):
				var w: Part = parts[q]
				for f: float in [0.0, 0.5, 1.0]:
					var p := w.a.lerp(w.b, f)
					ok = ok and Caves._ground(t, around, p, 2.0) > lerpf(w.za, w.zb, f) + w.ha + COVER * 0.5
				if w.long > 0.5 and absf(w.zb - w.za) > w.long * (STEEP + 0.04):
					ok = false
				# Doesn't run into another one.
				for e in first:
					var x: Part = parts[e]
					var two := Geometry2D.get_closest_points_between_segments(w.a, w.b, x.a, x.b + Vector2(0.01, 0.0))
					# (They may meet where this one begins.)
					ok = ok and (two[0].distance_to(two[1]) > w.ra + x.ra + 1.6 or two[0].distance_to(o.p) < o.r + 3.0)
			if not ok:
				parts.resize(first)
				spots.resize(had)
				continue
			room(at, r, h)
			return at
		return -1


static func _dig(t: Dictionary, around: Wilds.Around, rng: RandomNumberGenerator, kind: String, p: Vector2, dir: Vector2) -> Dictionary:
	var g := Digger.new()
	g.t = t
	g.around = around
	g.rng = rng
	g.square = kind == "mine"
	var h0 := MapTileBuilder.height_at(t, p.x + dir.x * CUT, p.y + dir.y * CUT) - 0.06
	var wide := 1.25 if g.square else 1.85
	var tall := 2.45 if g.square else MOUTH_HIGH
	var s := Spot.new()
	s.p = p - dir * 3.0
	s.z = h0
	s.s = -3.0
	g.spots.append(s)
	var at := g.way(0, p + dir * LEVEL, h0, wide, tall)
	# Straight on until the way is under the ground.
	var x := LEVEL
	var under := 0.0
	var end := 0.0
	while x < 17.0:
		x += 0.5
		var z := h0 - (x - LEVEL) * STEEP
		var o := p + dir * x
		under = minf(MapTileBuilder.height_at(t, o.x + dir.y * wide, o.y - dir.x * wide), MapTileBuilder.height_at(t, o.x - dir.y * wide, o.y + dir.x * wide)) - z - tall
		if end == 0.0 and under > 0.45:
			end = x
		if under > 1.7:
			break
	if under <= 1.7 or end == 0.0:
		return {}
	at = g.way(at, p + dir * x, h0 - (x - LEVEL) * STEEP, wide * 0.92, tall)
	var heading := dir.angle()
	match kind:
		"den":
			at = g.on(at, heading, 0.5, rng.randf_range(4.0, 7.0), rng.randf_range(2.9, 3.9), rng.randf_range(2.4, 3.0), 1.35, 2.35, 1)
			if at < 0:
				return {}
			g.spots[at].use = "den"
		"cave":
			at = g.on(at, heading, 0.6, rng.randf_range(5.0, 9.0), rng.randf_range(3.3, 4.6), rng.randf_range(3.0, 3.8), 1.45, 2.4, 1)
			if at < 0:
				return {}
			g.spots[at].use = "hall"
			var first := at
			var turn := rng.randf_range(-0.6, 0.6)
			at = g.on(first, heading + turn, 0.9, rng.randf_range(11.0, 18.0), rng.randf_range(6.0, 8.2), rng.randf_range(4.8, 6.6), 1.35, 2.35, 2)
			if at < 0:
				return {}
			g.spots[at].use = "great"
			var great := at
			var left := rng.randi_range(1, 3)
			for q in left:
				var from := great if q != 1 or rng.randf() < 0.5 else first
				var more := g.on(from, heading + (q - 1) * 1.7 + rng.randf_range(-0.5, 0.5), 0.9, rng.randf_range(6.0, 14.0), rng.randf_range(2.4, 4.0), rng.randf_range(2.4, 3.4), 1.25, 2.3, 1)
				if more >= 0:
					g.spots[more].use = "side"
		"mine":
			at = g.on(at, heading, 0.05, rng.randf_range(8.0, 14.0), 1.9, 2.5, 1.2, 2.4, 0)
			if at < 0:
				return {}
			var many := rng.randi_range(1, 3)
			for q in many:
				# A stub to one side, and on.
				var stub := g.on(at, heading + (1.57 if (q + int(rng.seed % 2)) % 2 == 0 else -1.57), 0.12, rng.randf_range(4.0, 9.0), 1.7, 2.5, 1.15, 2.35, 0)
				if stub >= 0:
					g.spots[stub].use = "stub"
				var on := g.on(at, heading, 0.14, rng.randf_range(9.0, 15.0), 1.9, 2.5, 1.2, 2.4, 0)
				if on < 0:
					break
				at = on
			g.square = false
			var stope := g.on(at, heading, 0.7, rng.randf_range(4.0, 7.0), rng.randf_range(4.2, 5.8), rng.randf_range(3.8, 5.0), 1.35, 2.4, 0)
			if stope < 0:
				return {}
			g.spots[stope].use = "stope"
	var c := {"kind": kind, "p": p, "dir": dir, "z": h0, "parts": g.parts, "spots": g.spots, "items": [], "glow": [], "pool": null, "bats": -1}
	var bb := (g.parts[0] as Part).box()
	for a: Part in g.parts:
		bb = bb.merge(a.box())
	c["bb"] = bb.grow(0.8)
	var side := dir.orthogonal()
	var w0 := wide * (1.0 if g.parts[0].square else 0.86) + 0.12
	c["ring"] = PackedVector2Array([p + dir * CUT - side * w0, p + dir * 1.6 - side * (wide + 0.5), p + dir * end - side * (wide + 0.5), p + dir * end + side * (wide + 0.5), p + dir * 1.6 + side * (wide + 0.5), p + dir * CUT + side * w0])
	c["stones"] = _rock(t, c, rng, wide, tall, end)
	# Nothing grows on it.
	c["foot"] = [p - dir * 1.5, p + dir * (end + 1.5), 4.4]
	return c


## The rock around the mouth: [[middle, half its size (x: along the way in), its flat sides: [normal, how far out], ...], ...]
static func _rock(t: Dictionary, c: Dictionary, rng: RandomNumberGenerator, wide: float, tall: float, end: float) -> Array:
	var out := []
	var dir: Vector2 = c.dir
	var side := dir.orthogonal()
	var add := func(along: float, across: float, over: float, half: Vector3) -> void:
		var p: Vector2 = c.p + dir * along + side * across
		var z := MapTileBuilder.height_at(t, p.x, p.y) + over
		var sides := []
		for q in 9:
			var n := Vector3(rng.randfn(), rng.randfn() * 0.9 + 0.15, rng.randfn()).normalized()
			sides.append([n, rng.randf_range(0.74, 0.94)])
		out.append([Vector3(p.x, z, p.y), half, sides])
	# (The two that carry it are of different height, and the one across them hangs over the way in.)
	var hand := 1.0 if rng.randf() < 0.5 else -1.0
	add.call(1.5, -hand * (wide + 1.65), 0.9, Vector3(2.7, 3.2, 2.3))
	add.call(1.2, hand * (wide + 1.65), 0.5, Vector3(2.5, 2.7, 2.3))
	add.call(1.9, rng.randf_range(-0.4, 0.4), tall + 0.75, Vector3(2.9, 1.65, wide + 2.7))
	add.call(-0.6, hand * (wide + 3.4), 0.1, Vector3(1.5, 1.3, 1.3))
	add.call(0.3, -hand * (wide + 4.0), 0.3, Vector3(1.9, 1.9, 1.5))
	var x := 4.2
	while x < end + 0.8:
		# As high as it has to be to cover the way.
		var o: Vector2 = c.p + dir * x
		var top := maxf(float(c.z) - (x - LEVEL) * STEEP + tall - MapTileBuilder.height_at(t, o.x, o.y), 0.0)
		add.call(x, rng.randf_range(-0.4, 0.4), top * 0.45, Vector3(2.9, top * 0.55 + rng.randf_range(1.1, 1.7), wide + rng.randf_range(1.7, 2.3)))
		x += 2.2
	for q in 3:
		add.call(rng.randf_range(2.0, end), (1.0 if q % 2 else -1.0) * (wide + rng.randf_range(1.8, 2.8)), 0.1, Vector3(1.6, rng.randf_range(0.9, 1.8), 1.5) * rng.randf_range(0.8, 1.2))
	return out


## Meters from p to the rock of the mouth, below 0 in it.
static func rock(c: Dictionary, p: Vector3) -> float:
	var best := INF
	for s: Array in c.stones:
		var half: Vector3 = s[1]
		var d: Vector3 = p - (s[0] as Vector3)
		var small := minf(half.x, minf(half.y, half.z))
		var flat := Vector2(d.x, d.z)
		if absf(d.y) > half.y + 1.2 or flat.length() > maxf(half.x, half.z) + 1.2:
			continue
		var u := Vector3(flat.dot(c.dir) / half.x, d.y / half.y, flat.dot((c.dir as Vector2).orthogonal()) / half.z)
		var e := u.length() - 1.0
		for n: Array in s[2]:
			e = maxf(e, u.dot(n[0]) - float(n[1]))
		best = minf(best, e * small)
	return best


# ------------------------------------------------------------------ what is in it

const FOXFIRE := Color(0.35, 1.0, 0.55, 0.30)       ## foxfire: a fungus on old wood, faint and green
const EMBER := Color(1.0, 0.45, 0.16, 0.85)
const LAMP := Color(1.0, 0.80, 0.50, 1.0)

static func _furnish(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var free := Place.new(c, rng)
	match String(c.kind):
		"den":
			var s := _use(c, "den")
			var luck := rng.randf()
			if luck < 0.42:
				free.put("cave_nest", s, 0.35, 1.3)
				free.put("cave_bones", s, 0.6, 0.6)
				if rng.randf() < 0.6:
					free.put("cave_bones_big", s, 0.7, 0.8)
				if rng.randf() < 0.5:
					free.put("cave_torn_pack", s, 0.8, 0.5)
			elif luck < 0.78:
				_camp(c, free, s, rng)
			else:
				_stash(free, s, rng)
			_rubble(free, s, rng, 4)
			_spikes(c, free, s, rng, 0.3)
		"cave":
			for q in c.spots.size():
				var s: Spot = c.spots[q]
				match s.use:
					"hall":
						if rng.randf() < 0.45:
							_camp(c, free, q, rng)
						elif rng.randf() < 0.5:
							free.put("cave_bones", q, 0.7, 0.6)
						_rubble(free, q, rng, 4)
						_spikes(c, free, q, rng, 0.5)
					"great":
						if rng.randf() < 0.75:
							var r := s.r * rng.randf_range(0.26, 0.36)
							var a := rng.randf() * TAU
							for _n in 12:
								a += TAU / 12.0
								var p := s.p + Vector2.from_angle(a) * s.r * 0.48
								if free.clear(p, r + 0.4):
									c.pool = [p, r, s.z - 0.10]
									free.taken.append([p, r + 0.2])
									break
						c.bats = q
						free.put("cave_guano", q, 0.15, 0.9)
						for _n in rng.randi_range(1, 3):
							free.put("cave_column", q, 0.62, 0.8, true)
						_spikes(c, free, q, rng, 1.0)
						_rubble(free, q, rng, 7)
					"side":
						var luck := rng.randf()
						if luck < 0.34:
							_crystals(c, free, q, rng)
						elif luck < 0.62:
							_stash(free, q, rng)
						elif luck < 0.86:
							free.put("cave_hiker", q, 0.72, 0.7, false, true)
							free.put("cave_rope", q, 0.4, 0.5)
						_spikes(c, free, q, rng, 0.7)
						_rubble(free, q, rng, 3)
		"mine":
			_works(c, free, rng)


static func _use(c: Dictionary, use: String) -> int:
	for q in c.spots.size():
		if c.spots[q].use == use:
			return q
	return -1


static func _camp(c: Dictionary, free: Place, s: int, rng: RandomNumberGenerator) -> void:
	var it := free.put("cave_fire", s, 0.12, 0.9)
	if not it.is_empty() and rng.randf() < 0.3:
		# Whoever sat here isn't long gone.
		c.glow.append([(it[1] as Vector3) + Vector3.UP * 0.25, EMBER])
		it[0] = "cave_fire_warm"
	free.put("cave_bed", s, 0.66, 1.1, false, true)
	free.put("cave_pack", s, 0.72, 0.5, false, true)
	free.put("cave_cans", s, 0.5, 0.4)
	if rng.randf() < 0.5:
		free.put("cave_crate", s, 0.75, 0.5, false, true)


static func _stash(free: Place, s: int, rng: RandomNumberGenerator) -> void:
	free.put("cave_trunk", s, 0.72, 0.7, false, true)
	free.put("cave_ammo", s, 0.72, 0.5, false, true)
	if rng.randf() < 0.5:
		free.put("cave_rifles", s, 0.74, 0.8, false, true)
	if rng.randf() < 0.6:
		free.put("cave_crate", s, 0.74, 0.5, false, true)
	free.put("cave_cans", s, 0.5, 0.4)


static func _crystals(c: Dictionary, free: Place, s: int, rng: RandomNumberGenerator) -> void:
	for _n in rng.randi_range(4, 7):
		free.put("cave_crystal_%s" % ["a", "b", "c"][rng.randi() % 3], s, rng.randf_range(0.70, 0.86), 0.35, false, true)


static func _rubble(free: Place, s: int, rng: RandomNumberGenerator, many: int) -> void:
	for _n in many:
		free.put("cave_rubble_%s" % ["a", "b", "c"][rng.randi() % 3], s, rng.randf_range(0.55, 0.92), 0.45)


## Dripstone: from the floor and from the ceiling, mostly one over the other.
static func _spikes(c: Dictionary, free: Place, s: int, rng: RandomNumberGenerator, much: float) -> void:
	var o: Spot = c.spots[s]
	for _n in int(o.r * o.r * 0.55 * much):
		var up := free.put("cave_spike_%s" % ["a", "b", "c"][rng.randi() % 3], s, rng.randf_range(0.50, 0.90), 0.45)
		if up.is_empty():
			continue
		_hang(c, Vector2(up[1].x, up[1].z), rng)
	for _n in int(o.r * o.r * 0.9 * much):
		_hang(c, o.p + Vector2.from_angle(rng.randf() * TAU) * o.r * sqrt(rng.randf()) * 0.85, rng)


static func _hang(c: Dictionary, q: Vector2, rng: RandomNumberGenerator) -> void:
	var y := roof_at(c, q)
	var low := floor_under(c, q, y - 0.4)
	if y == -INF or low == -INF:
		return
	var names := ["cave_drip_a", "cave_drip_b", "cave_drip_c"].slice(0, 1 if y - low < 3.0 else 2 if y - low < 3.9 else 3)
	c.items.append([names[rng.randi() % names.size()], Vector3(q.x, y + 0.12, q.y), Vector2.from_angle(rng.randf() * TAU)])


## The ceiling over a place, or -INF.
static func roof_at(c: Dictionary, q: Vector2) -> float:
	var y := -INF
	var f := floor_at(c, q)
	for a: Part in c.parts:
		if a.far(Vector3(q.x, f + 1.0, q.y)) < -0.3:
			y = f + 1.0
	if y == -INF:
		return y
	for _n in 40:
		if hollow(c, Vector3(q.x, y, q.y)) > 0.0:
			return y - 0.1
		y += 0.2
	return -INF


## Looks for places on the floor of a room where nobody has to pass.
class Place:
	var c: Dictionary
	var rng: RandomNumberGenerator
	var taken := []                  ## [middle, radius]

	func _init(cave: Dictionary, r: RandomNumberGenerator) -> void:
		c = cave
		rng = r

	func clear(p: Vector2, r: float) -> bool:
		for e: Array in taken:
			if p.distance_to(e[0]) < r + float(e[1]):
				return false
		for a: Part in c.parts:
			if not a.room and Geometry2D.get_closest_point_to_segment(p, a.a, a.b).distance_to(p) < r + 0.75:
				return false
		return true

	## A model about so far out from the middle of a room (1: at its wall) with r meters for itself. high: it reaches the ceiling;
	## back: it stands with its back to the wall. [its entry in items] or [].
	func put(name: String, s: int, out: float, r: float, high := false, back := false) -> Array:
		var o: Spot = c.spots[s]
		for _n in 16:
			var way := Vector2.from_angle(rng.randf() * TAU)
			var p := o.p + way * o.r * clampf(out + rng.randf_range(-0.12, 0.12), 0.0, 0.95)
			if back:
				# Out to the wall there.
				var far := o.r * 0.3
				while far < o.r * 1.7 and Caves.hollow(c, Vector3(o.p.x + way.x * far, o.z + 0.45, o.p.y + way.y * far)) < -r * 0.62:
					far += 0.1
				p = o.p + way * far
			if not clear(p, r) or Caves.hollow(c, Vector3(p.x, o.z + 0.6, p.y)) > -0.28:
				continue
			var y := Caves.floor_under(c, p, o.z + 0.5)
			if y == -INF or absf(y - o.z) > 0.3:
				continue
			taken.append([p, r])
			var it := [name, Vector3(p.x, y - 0.02, p.y), -way if back else Vector2.from_angle(rng.randf() * TAU)]
			if high:
				it.append(Caves.roof_at(c, p) - y)
			c.items.append(it)
			return it
		return []


## Timber, rails and what the miners left.
static func _works(c: Dictionary, free: Place, rng: RandomNumberGenerator) -> void:
	var first := true
	var main := {}
	var s := _use(c, "stope")
	while s >= 0:
		main[s] = true
		s = c.spots[s].from
	c.items.append(["cave_portal", Vector3(c.p.x + c.dir.x * 0.1, float(c.z) + 0.04, c.p.y + c.dir.y * 0.1), -(c.dir as Vector2)])
	for q in range(1, c.spots.size()):
		var o: Spot = c.spots[q]
		var from: Spot = c.spots[o.from]
		var long := from.p.distance_to(o.p)
		var d := (o.p - from.p) / maxf(long, 0.01)
		var x := 3.0 + 2.4 if first else 0.9
		var fallen := 0
		while x < long - 0.4 and o.use != "stope":
			var p := from.p + d * x
			var z := lerpf(from.z, o.z, x / long)
			if o.r == 0.0 or p.distance_to(o.p) > o.r + 0.2:
				var broken := fallen == 0 and rng.randf() < 0.12
				fallen += int(broken)
				c.items.append(["cave_timber_old" if broken else "cave_timber", Vector3(p.x, z, p.y), d])
				if rng.randf() < 0.10 and c.glow.size() < 3:
					c.items.append(["cave_foxfire", Vector3(p.x, z, p.y), d])
					c.glow.append([Vector3(p.x, z + 1.0, p.y), FOXFIRE])
			x += 2.4
		if main.has(q):
			x = 3.5 if first else 0.0
			while x < long - 0.05:
				var part := minf(2.0, long - x)
				var p0 := from.p + d * x
				c.items.append(["cave_rails", Vector3(p0.x, lerpf(from.z, o.z, x / long), p0.y), d, part / 2.0, (o.z - from.z) / maxf(long, 0.01)])
				x += 2.0
		first = false
		match o.use:
			"stub":
				free.put(["cave_tools", "cave_powder", "cave_tools"][rng.randi() % 3], q, 0.2, 0.3)
				_rubble(free, q, rng, 3)
			"stope":
				var it := free.put("cave_cart", q, 0.3, 0.9)
				if not it.is_empty():
					it[2] = d.rotated(0.3)
				free.put("cave_tools", q, 0.7, 0.6, false, true)
				free.put("cave_powder", q, 0.7, 0.6, false, true)
				free.put("cave_ore", q, 0.6, 1.0)
				if rng.randf() < 0.5:
					free.put("cave_miner", q, 0.75, 0.7, false, true)
				if rng.randf() < 0.45:
					_stash(free, q, rng)
				for _n in 4:
					free.put("cave_copper", q, 0.85, 0.3, false, true)
				_rubble(free, q, rng, 7)
				if rng.randf() < 0.7:
					c.bats = q
