class_name BarnKit
extends FurnitureMaker
## The outside of the barns, sheds, coops, corn cribs and silos that Farmyards has planned: walls of boards or sheet
## metal with real openings, roofs, doors that stand open, ramps. BarnInside draws the rest once somebody comes near.
## Everything is drawn in the space of a rectangle of the barn, see Farmyards; a wall in a space of its own: x along it from
## its middle, to the right as one looks at it from outside, y up from the floor, z out of the barn. Safe on a worker thread.
##
## The shape of a rectangle: {"r", "type", "knots": the roof over the front eave, the ridge ... the back eave as (z, y), "eave",
##   "ridge", "walls": 4 of {"half", "holes": [{"t0", "t1", "y0", "y1", "kind", "open"}]} in the order of Farmyards.sides()}

const OVER := 0.34               ## how far a roof sticks out
const THICK := 0.06              ## of walls
const LID := 0.11                ## of roofs
const VIEW := 1900.0
const FINE := 85.0
const GRAY := Color(0.47, 0.44, 0.40)
const CONCRETE := Color(0.60, 0.59, 0.56)
const IN_WOOD := Color(0.44, 0.36, 0.27)
const DOORS := ["slide", "roll", "walk", "swing", "way", "pop"]      ## openings that somebody goes through

var t: Dictionary                ## the tile
var b: Dictionary                ## the barn
var p: Dictionary                ## the shape of the rectangle that is being drawn
var coarse := false              ## seen from afar: closed, without details
var boards := PackedVector3Array()       ## to bump into, bullets go through
var hard := PackedVector3Array()
var home: Transform3D
var _wall: Color
var _trim: Color
var _metal := false


# ------------------------------------------------------------------ the shape

static func shapes(barn: Dictionary) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = barn.seed
	var out := []
	for n in barn.parts.size():
		var r: Dictionary = barn.parts[n]
		var type: String = barn.type if n == 0 else "wing"
		var s := {"r": r, "type": type, "knots": _profile(type, r, out[0] if n > 0 else {}, dice), "walls": [], "others": barn.parts.filter(func(o): return not is_same(o, r))}
		s["eave"] = minf(s.knots[0].y, s.knots[-1].y)
		s["ridge"] = 0.0
		for k: Vector2 in s.knots:
			s.ridge = maxf(s.ridge, k.y)
		for q in 4:
			s.walls.append({"half": r.hl if q < 2 else r.hw, "holes": []})
		_openings(barn, s, dice)
		out.append(s)
	return out


static func _profile(type: String, r: Dictionary, main_: Dictionary, dice: RandomNumberGenerator) -> Array:
	var w: float = r.hw
	var half := []                                          # from the front eave to the ridge
	match type:
		"gambrel":
			var e := clampf(w * 0.80, 3.5, 4.9) * dice.randf_range(0.94, 1.08)
			half = [Vector2(w, e), Vector2(w * 0.60, e + w * 0.62), Vector2(0, e + w * 0.95)]
		"gable":
			var e := clampf(w * 0.76, 3.4, 4.8) * dice.randf_range(0.94, 1.08)
			half = [Vector2(w, e), Vector2(0, e + w * dice.randf_range(0.70, 0.95))]
		"round":
			var e := clampf(w * 0.55, 2.9, 3.6)
			for q in 6:
				var a := deg_to_rad(78.46) * q / 5.0
				half.append(Vector2(maxf(w * (1.25 * cos(a) - 0.25), 0.0), e + w * 1.25 * sin(a)))
		"pole":
			var e := clampf(w * 0.62, 3.6, 5.2) * dice.randf_range(0.95, 1.1)
			half = [Vector2(w, e), Vector2(0, e + w * 0.34)]
		"cows":
			half = [Vector2(w, 3.5), Vector2(0, 3.5 + w * 0.30)]
		"long":
			half = [Vector2(w, 2.75), Vector2(0, 2.75 + w * 0.36)]
		"hut":
			var e := dice.randf_range(2.45, 2.9)
			if dice.randf() < 0.4 and w > 1.9:
				half = [Vector2(w, e), Vector2(w * 0.62, e + w * 0.62), Vector2(0, e + w * 0.95)]
			else:
				half = [Vector2(w, e), Vector2(0, e + w * dice.randf_range(0.6, 0.95))]
		"coop":
			if w < 2.4:
				return [Vector2(w, 2.75), Vector2(-w, 2.1)]
			half = [Vector2(w, 2.15), Vector2(0, 2.15 + w * 0.5)]
		"crib":
			half = [Vector2(w, 3.0), Vector2(0, 3.0 + w * 0.72)]
		_:
			var e := clampf(float(main_.eave) - 0.7, 2.4, 3.2)
			half = [Vector2(w, e), Vector2(0, e + minf(w * 0.55, float(main_.ridge) - e - 0.4))]
	var out := half.duplicate()
	for q in range(half.size() - 2, -1, -1):
		out.append(Vector2(-half[q].x, half[q].y))
	return out


## The roof's height over a z.
static func roof_y(s: Dictionary, z: float) -> float:
	var k: Array = s.knots
	for q in k.size() - 1:
		if z >= k[q + 1].x - 0.0001:
			return lerpf(k[q].y, k[q + 1].y, clampf((k[q].x - z) / maxf(k[q].x - k[q + 1].x, 0.0001), 0.0, 1.0))
	return k[-1].y


## The top of a wall at an x along it.
static func top(s: Dictionary, q: int, x: float) -> float:
	match q:
		0:
			return s.knots[0].y
		1:
			return s.knots[-1].y
		2:
			return roof_y(s, -x)
	return roof_y(s, x)


static func _hole(s: Dictionary, q: int, x: float, wide: float, y0: float, y1: float, kind: String, open := 1.0) -> bool:
	var w: Dictionary = s.walls[q]
	var room := 0.12 if not kind in ["slide"] else 0.3
	if x - wide * 0.5 < -float(w.half) + room or x + wide * 0.5 > float(w.half) - room or y1 - y0 < 0.25:
		return false
	if minf(top(s, q, x - wide * 0.5), top(s, q, x + wide * 0.5)) < y1 + 0.1:
		return false
	for o: Dictionary in w.holes:
		var beside: float = (o.t1 - o.t0) * 0.5 * o.open + 0.3 if o.kind in ["slide", "swing", "hay"] else 0.25
		if x + wide * 0.5 > o.t0 - beside and x - wide * 0.5 < o.t1 + beside and y0 < o.y1 + 0.3 and y1 > o.y0 - 0.3:
			return false
	w.holes.append({"t0": x - wide * 0.5, "t1": x + wide * 0.5, "y0": y0, "y1": y1, "kind": kind, "open": open})
	return true


## A door, moved along the wall if another part of the barn is in the way there.
static func _farm_door(s: Dictionary, q: int, x: float, wide: float, high: float, kind: String, open := 1.0) -> bool:
	var half: float = s.walls[q].half
	var most := half - wide * 0.5 - 0.35
	var side: Array = Farmyards.sides(s.r)[q]
	var out: Vector2 = side[0]
	var along := Vector2(-out.y, out.x) * -1.0
	for there: float in [x, 0.0, -most * 0.5, most * 0.5, -most, most]:
		var free := true
		for k: float in [-0.6, 0.0, 0.6]:
			for far: float in [0.5, 1.8]:
				var p_: Vector2 = (s.r.c as Vector2) + out * (float(side[2]) + far) + along * (there + wide * k)
				free = free and not s.others.any(func(o): return Farmyards.inside(o, p_, 0.2))
		if free and _hole(s, q, there, wide, 0.0, high, kind, open):
			return true
	return false


static func _openings(barn: Dictionary, s: Dictionary, dice: RandomNumberGenerator) -> void:
	var r: Dictionary = s.r
	var hl: float = r.hl
	var hw: float = r.hw
	var in_: int = r["in"]
	var out: int = r["out"]
	var half := func(q: int) -> float: return hl if q < 2 else hw
	var most := func(q: int, wide: float) -> float: return minf(top(s, q, -wide * 0.5), top(s, q, wide * 0.5)) - 0.32
	match s.type:
		"gambrel", "gable", "round":
			for q: int in [in_, out]:
				if q < 0:
					continue
				var wide := minf(dice.randf_range(3.2, 4.2), half.call(q) * 2.0 - 1.6)
				var x: float = 0.0 if q >= 2 or hl < 6.5 else hl * [-0.36, 0.0, 0.36][dice.randi() % 3]
				_farm_door(s, q, x, wide, minf(most.call(q, wide), 3.5), "slide", dice.randf_range(0.7, 1.0) if q == in_ else dice.randf_range(0.35, 1.0))
			for q in 2:
				var n := int((hl * 2.0 - 1.4) / 2.7)
				for k in n:
					_hole(s, q, (k - (n - 1) * 0.5) * 2.7, 0.62, 1.35, 2.05, "window")
			var hay: int = in_ if in_ >= 2 else 2 + dice.randi() % 2
			s["hay"] = hay
			for q in range(2, 4):
				var e: float = s.eave
				if q == hay:
					_hole(s, q, 0.0, 1.5, e + 0.55, minf(e + 2.3, float(s.ridge) - 1.0), "hay", float(dice.randf() < 0.7))
				else:
					_hole(s, q, 0.0, 0.6, float(s.ridge) - 1.9, float(s.ridge) - 1.15, "window")
				for x: float in [-hw * 0.42, hw * 0.42]:
					_hole(s, q, x, 0.62, e + 0.35, e + 1.05, "window")
				for x: float in [-hw * 0.66, -hw * 0.22, hw * 0.22, hw * 0.66]:
					_hole(s, q, x, 0.62, 1.35, 2.05, "window")
		"pole":
			for q: int in [in_, out]:
				if q < 0 or q == out and dice.randf() < 0.45:
					continue
				var wide := minf(dice.randf_range(3.6, 4.8), half.call(q) * 2.0 - 1.8)
				var roll := dice.randf() < 0.5
				var x: float = 0.0 if half.call(q) < 5.0 or dice.randf() < 0.5 else half.call(q) * [-0.4, 0.4][dice.randi() % 2]
				_farm_door(s, q, x, wide, minf(minf(top(s, q, x - wide * 0.5), top(s, q, x + wide * 0.5)) - 0.35, 4.2), "roll" if roll else "slide", dice.randf_range(0.62, 1.0) if roll else dice.randf_range(0.5, 1.0))
				for side: float in [1.0, -1.0]:
					if q == in_ and _hole(s, q, x + side * (wide * (1.0 if not roll else 0.5) + 1.1), 0.95, 0.0, 2.1, "walk", dice.randf_range(0.0, 1.0)):
						break
			if dice.randf() < 0.6:
				for q in 2:
					for x: float in [-hl * 0.5, hl * 0.5]:
						_hole(s, q, x, 1.1, 1.25, 2.1, "window")
		"long":
			for q in range(2, 4):
				_hole(s, q, 0.0, minf(2.6, hw * 2.0 - 1.4), 0.0, 2.5, "slide", dice.randf_range(0.6, 1.0))
			for q in 2:
				var n := int((hl * 2.0 - 1.0) / 3.05)
				for k in n:
					_hole(s, q, (k - (n - 1) * 0.5) * 3.05, 2.75, 0.95, 1.95, "curtain", [0.0, 0.0, 0.5, 1.0][hash([barn.seed, q]) % 4])
		"cows":
			for q in range(2, 4):
				_hole(s, q, 0.0, minf(4.2, hw * 2.0 - 1.4), 0.0, 3.5, "way")
				for x: float in [-hw * 0.62, hw * 0.62]:
					_hole(s, q, x, 2.6, 0.0, 2.7, "way")
			for q in 2:
				var n := int((hl * 2.0 - 0.8) / 3.65)
				for k in n:
					_hole(s, q, (k - (n - 1) * 0.5) * 3.65, 3.35, 1.15, 3.2, "open")
		"crib":
			var wide := maxf(1.15, hw * 2.0 - 2.5)
			for q in range(2, 4):
				_hole(s, q, 0.0, minf(wide, hw * 2.0 - 0.5), 0.0, minf(most.call(q, wide), 3.2), "way")
		"coop":
			for h: float in [2.02, 1.92]:
				if _hole(s, in_, 0.0 if half.call(in_) < 1.6 else -half.call(in_) * 0.4, 0.86, 0.0, h, "swing", dice.randf_range(0.6, 1.0)):
					break
			for q in 4:
				_hole(s, q, half.call(q) * 0.5, 0.36, 0.02, 0.44, "pop")
				if q != in_ and dice.randf() < 0.5:
					(s.walls[q].holes as Array).clear()
				for x: float in [-half.call(q) * 0.45, half.call(q) * 0.45]:
					_hole(s, q, x, minf(1.2, half.call(q) * 0.7), 1.0, 1.65, "wire")
		_:
			var wide := minf(dice.randf_range(1.1, 2.6), half.call(in_) * 2.0 - 0.7)
			_farm_door(s, in_, 0.0, wide, minf(2.25, most.call(in_, wide) + 0.15), "swing", dice.randf_range(0.5, 1.0))
			for q in 4:
				_hole(s, q, 0.0, 0.62, 1.3, 1.95, "window")
	if barn.old > 0.5 and not barn.metal:
		# Boards that are gone.
		for q in 4:
			for k in int((barn.old - 0.45) * half.call(q) * 2.4):
				var x := roundf(dice.randf_range(-half.call(q) + 0.4, half.call(q) - 0.4) / 0.15) * 0.15
				var y := dice.randf_range(0.3, float(s.eave) - 0.7)
				_hole(s, q, x + 0.075, 0.15, y, minf(y + dice.randf_range(0.5, 2.4), top(s, q, x) - 0.15), "gap")


# ------------------------------------------------------------------ colours and small helpers

## Lighter or darker. (The skins of the second page keep their own colours: what is in theirs says that they are.)
static func _shade(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a) if c.g > 0.0 or c.b < 1.0 else c


func _tone(c: Color, by := 0.10) -> Color:
	return _shade(c, 1.0 + rng.randf_range(-by, by))


static func skin(k: int, c := Color.WHITE) -> Color:
	return Skins.of(k, c)


## From the middle of a wall to the barn.
func _at_wall(q: int, draw: Callable) -> void:
	var r: Dictionary = p.r
	var n: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][q]
	inside(Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), n * (float(r.hw) if q < 2 else float(r.hl))), draw)


## A squared timber from a to b.
func _beam(a: Vector3, e: Vector3, w: float, d: float, c: Color, ends := false) -> void:
	var z := e - a
	var long := z.length()
	if long < 0.02:
		return
	z /= long
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.BACK).cross(z).normalized()
	inside(Transform3D(Basis(x, z.cross(x), z), a), func():
		var far := Vector3(0, 0, long)
		for s: Array in [[Vector3.RIGHT, w, d], [Vector3.LEFT, w, d], [Vector3.UP, d, w], [Vector3.DOWN, d, w]]:
			var n: Vector3 = s[0] * s[1] * 0.5
			var o: Vector3 = Vector3(absf(s[0].y), absf(s[0].x), 0.0) * s[2] * 0.5
			quad(n - o, n + o, n + o + far, n - o + far, s[0], c, Vector2(0, 0), Vector2(0, s[2]), Vector2(long, s[2]), Vector2(long, 0))
		if ends:
			for z1: float in [0.0, long]:
				var o := Vector3(0, 0, z1)
				quad(Vector3(-w, -d, 0) * 0.5 + o, Vector3(w, -d, 0) * 0.5 + o, Vector3(w, d, 0) * 0.5 + o, Vector3(-w, d, 0) * 0.5 + o, Vector3.BACK if z1 > 0.0 else Vector3.FORWARD, _shade(c, 0.85),
					Vector2.ZERO, Vector2(w, 0), Vector2(w, d), Vector2(0, d)))


## Height of the ground at a place, over the floor.
func _ground(q: Vector3) -> float:
	var o := at * q
	return MapTileBuilder.height_at(t, clampf(o.x, 0.0, 999.9), clampf(o.z, 0.0, 999.9)) - at.origin.y


## What to bump into: a face in the space that is being drawn.
func _stop(to: PackedVector3Array, q: Array) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		to.append(at * (q[k] as Vector3))


func _stop_box(to: PackedVector3Array, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var c := PackedVector3Array()
	for k in 8:
		c.append(at * Vector3(x1 if k & 1 else x0, y1 if k & 2 else y0, z1 if k & 4 else z0))
	for f: Array in [[0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 3, 2], [4, 5, 7, 6]]:
		to.append_array([c[f[0]], c[f[1]], c[f[2]], c[f[0]], c[f[2]], c[f[3]]])


## The heights from y0 to y1 that are closed between x0 and x1.
static func between(holes: Array, x0: float, x1: float, y0: float, y1: float, gaps := true) -> Array:
	var out := [Vector2(y0, y1)]
	var mid := (x0 + x1) * 0.5
	for o: Dictionary in holes:
		if mid > o.t0 and mid < o.t1 and (gaps or o.kind != "gap"):
			var next := []
			for part: Vector2 in out:
				if o.y0 - part.x > 0.02:
					next.append(Vector2(part.x, minf(part.y, o.y0)))
				if part.y - o.y1 > 0.02:
					next.append(Vector2(maxf(part.x, o.y1), part.y))
			out = next
	return out


## Where a wall is cut into strips: at its openings, where the roof bends, and every few meters.
static func cuts(s: Dictionary, q: int, more: float, gaps := true, closed := false) -> Array:
	var w: Dictionary = s.walls[q]
	var half: float = w.half
	var out := [-half, half]
	for o: Dictionary in w.holes:
		if (gaps or o.kind != "gap") and not closed:
			out.append_array([o.t0, o.t1])
	if q >= 2:
		for k: Vector2 in s.knots.slice(1, -1):
			out.append(k.x)
	if more > 0.0:
		var n := int(half * 2.0 / more)
		for k in range(1, n):
			out.append(-half + half * 2.0 * k / n)
	out.sort()
	var clean := [out[0]]
	for x: float in out:
		if x - clean[-1] > 0.02:
			clean.append(x)
	clean[-1] = half
	return clean


# ------------------------------------------------------------------ a barn

func _barn(barn: Dictionary) -> void:
	b = barn
	rng.seed = hash([barn.seed, "shell"])
	if not barn.has("shapes"):
		barn["shapes"] = shapes(barn)
	_metal = barn.metal
	var faded: Color = barn.wall
	if not _metal:
		faded = faded.lerp(GRAY, clampf(float(barn.old) * (0.35 if not barn.bare else 0.1), 0.0, 0.4))
		faded = _shade(faded, 1.12)
	_wall = Color(faded, (K.RIBBED if _metal else K.BARN) / 255.0)
	_trim = Color((barn.trim as Color).lerp(GRAY, float(barn.old) * 0.4), (K.PAINT if barn.old < 0.35 or _metal else K.CHIPPED) / 255.0)
	for n in barn.shapes.size():
		p = barn.shapes[n]
		home = Farmyards.space(p.r, barn.floor)
		at = home
		shift = Vector2(rng.randf(), rng.randf())
		_foot()
		for q in 4:
			_side(q)
		_roof()
		if not coarse:
			for q in 4:
				for o: Dictionary in p.walls[q].holes:
					_at_wall(q, func(): _opening(q, o))
			if not _metal and not b.type == "crib" or p.type == "wing":
				_corner_boards()
		if n == 0:
			_ornaments()
	at = Transform3D.IDENTITY
	shift = Vector2.ZERO


## What it stands on: walls down to the ground, a floor to stand on.
func _foot() -> void:
	var r: Dictionary = p.r
	var deep: float = b.low - b.floor - 0.35
	var hl: float = r.hl
	var hw: float = r.hw
	var stone: bool = b.type in ["gambrel", "gable", "round"]
	var c := skin(K.FM_STONE) if stone else Color(CONCRETE, K.PAINT / 255.0)
	for q in 4:
		_at_wall(q, func():
			var half: float = p.walls[q].half
			var high := 0.02 if not stone else 0.55
			var z := 0.0 if not stone else 0.05
			var free := [[-half - z, half + z]]
			if stone:
				for o: Dictionary in p.walls[q].holes:
					if o.y0 < 0.3 and o.kind in DOORS:
						free = InteriorBuilder._cut(free, o.t0 - 0.12, o.t1 + 0.12)
			front(-half - z, half + z, deep, 0.0, z, c)
			if stone:
				for iv: Array in free:
					front(iv[0], iv[1], 0.0, high, z, c)
					quad(Vector3(iv[0], high, z), Vector3(iv[1], high, z), Vector3(iv[1], high + 0.04, 0.0), Vector3(iv[0], high + 0.04, 0.0), Vector3(0, 0.7, 0.7), c, Vector2(iv[0], 0), Vector2(iv[1], 0), Vector2(iv[1], 0.06), Vector2(iv[0], 0.06))
			if not coarse:
				_stop(hard, [Vector3(-half, deep, 0), Vector3(half, deep, 0), Vector3(half, 0, 0), Vector3(-half, 0, 0)]))
	if not coarse:
		_stop(hard, [Vector3(-hl, 0, -hw), Vector3(hl, 0, -hw), Vector3(hl, 0, hw), Vector3(-hl, 0, hw)])


## The texture of a wall: boards stand upright, the ribs of sheet metal are a hand apart.
func _uv(x: float, y: float) -> Vector2:
	return Vector2(x * 0.22, y * 0.07) if _metal else Vector2(y, x)


func _side(q: int) -> void:
	var holes: Array = p.walls[q].holes if not coarse else []
	var ribs: bool = b.type == "crib"
	_at_wall(q, func():
		var x := cuts(p, q, 0.0 if coarse else 2.7, true, coarse)
		for k in x.size() - 1:
			var x0: float = x[k]
			var x1: float = x[k + 1]
			var yl := top(p, q, x0)
			var yr := top(p, q, x1)
			var tone := _tone(_wall, 0.05)
			for part: Vector2 in between(holes, x0, x1, 0.0, maxf(yl, yr)):
				var last := part.y > maxf(yl, yr) - 0.001
				if ribs:
					_slats(x0, x1, part.x, part.y, yl, yr, tone)
					continue
				# Splashed with mud at the bottom.
				var y0 := part.x
				if y0 < 0.01 and part.y > 1.4 and not coarse:
					_strip(x0, x1, 0.0, 0.7, 0.7, _shade(tone.lerp(Color(0.36, 0.28, 0.20, tone.a), 0.16), 0.80), tone)
					y0 = 0.7
				_strip(x0, x1, y0, yl if last else part.y, yr if last else part.y, tone, tone)
		if coarse:
			return
		# To bump into.
		x = cuts(p, q, 0.0, false)
		for k in x.size() - 1:
			var yl := top(p, q, x[k])
			var yr := top(p, q, x[k + 1])
			for part: Vector2 in between(holes, x[k], x[k + 1], 0.0, maxf(yl, yr), false):
				var last := part.y > maxf(yl, yr) - 0.001
				for z: float in [0.0, -THICK]:
					_stop(boards, [Vector3(x[k], part.x, z), Vector3(x[k + 1], part.x, z), Vector3(x[k + 1], yr if last else part.y, z), Vector3(x[k], yl if last else part.y, z)]))


## A piece of wall with a slanted top. Its colour may change from the bottom to the top.
func _strip(x0: float, x1: float, y0: float, yl: float, yr: float, low: Color, high: Color) -> void:
	if maxf(yl, yr) - y0 < 0.01:
		return
	var i := _b.v.size()
	quad(Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, maxf(yr, y0), 0), Vector3(x0, maxf(yl, y0), 0), Vector3.BACK, high, _uv(x0, y0), _uv(x1, y0), _uv(x1, maxf(yr, y0)), _uv(x0, maxf(yl, y0)))
	_b.c[i] = low
	_b.c[i + 1] = low


## The walls of a corn crib: boards with gaps between them, so that the corn dries.
func _slats(x0: float, x1: float, y0: float, y1: float, yl: float, yr: float, c: Color) -> void:
	var y := maxf(y0, 0.15)
	if coarse:
		_strip(x0, x1, y0, yl if y1 >= maxf(yl, yr) else y1, yr if y1 >= maxf(yl, yr) else y1, c, c)
		return
	while y < y1 - 0.05:
		var e := minf(y + 0.125, y1)
		# Under a slanted roof they get shorter.
		var a := x0
		var d := x1
		if e > minf(yl, yr) and absf(yl - yr) > 0.02:
			var k := clampf((e - yl) / (yr - yl), 0.0, 1.0)
			if yr > yl:
				a = lerpf(x0, x1, k)
			else:
				d = lerpf(x0, x1, k)
		if d - a > 0.05:
			box(a, d, y, e, -0.025, 0.0, _tone(Color(c, K.OLD_WOOD / 255.0), 0.12), FRONT | TOP | BOTTOM | BACK)
		y += 0.19


# ------------------------------------------------------------------ the roof

## The roof's edge as (z, y), its outside `up` over the walls, `out` further out at the eaves.
func _outer(up: float, out: float) -> Array:
	var k: Array = (p.knots as Array).duplicate()
	var n := k.size()
	k[0] = k[0] + (k[0] - k[1]).normalized() * out
	k[n - 1] = k[n - 1] + (k[n - 1] - k[n - 2]).normalized() * out
	var res := []
	for q in n:
		var nrm := Vector2.ZERO
		var a: Vector2 = Vector2.ZERO
		for s in [q - 1, q]:
			if s >= 0 and s < n - 1:
				var d: Vector2 = (k[s + 1] - k[s]).normalized()
				a = Vector2(d.y, -d.x)
				if a.y < 0.0:
					a = -a
				nrm += a
		nrm = nrm.normalized()
		res.append(k[q] + nrm * (up / maxf(nrm.dot(a), 0.4)))
	return res


func _roof() -> void:
	var hl: float = p.r.hl
	var over := OVER if p.type in ["gambrel", "gable", "round", "hut", "coop", "crib"] else 0.22
	var rusty: bool = b.old > 0.5
	var tin: bool = b.tin
	var c: Color = Color((b.roof as Color).lerp(Color(0.46, 0.34, 0.26), 0.35 if rusty else 0.0), (K.RUSTY if rusty and not b.metal else K.RIBBED) / 255.0) if tin else skin(K.FM_SHINGLES)
	var k := _outer(LID, over)
	var x0 := -hl - over
	var x1 := hl + over
	var n := 1 if coarse else maxi(1, roundi((x1 - x0) / 2.8))
	var ruined: bool = b.old > 0.82 and not b.metal and not coarse
	if ruined:
		n *= 2
	p["gone"] = []
	for q in k.size() - 1:
		var a: Vector2 = k[q]
		var e: Vector2 = k[q + 1]
		var long := a.distance_to(e)
		var nrm := Vector3(0, a.x - e.x, e.y - a.y).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var rise := 1 if long < 2.5 or not ruined else roundi(long / 1.6)
		for m in n:
			for r in rise:
				if ruined and rng.randf() < 0.13:
					p.gone.append([q, m, r])
					continue
				var xa := lerpf(x0, x1, float(m) / n)
				var xb := lerpf(x0, x1, float(m + 1) / n)
				var o: Vector2 = a.lerp(e, float(r) / rise)
				var u: Vector2 = a.lerp(e, float(r + 1) / rise)
				var scale := Vector2(0.22, 0.07) if tin and int(c.a * 255.0 + 0.5) == K.RIBBED else Vector2.ONE
				var v0 := long * r / rise
				var v1 := long * (r + 1) / rise
				quad(Vector3(xa, o.y, o.x), Vector3(xb, o.y, o.x), Vector3(xb, u.y, u.x), Vector3(xa, u.y, u.x), nrm, _tone(c, 0.05),
					Vector2(xa, v0) * scale, Vector2(xb, v0) * scale, Vector2(xb, v1) * scale, Vector2(xa, v1) * scale)
		if not coarse:
			_stop(boards, [Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, e.y, e.x), Vector3(x0, e.y, e.x)])
		# The boards at its ends.
		for x: float in [x0, x1]:
			var d := Vector2(0, -0.20)
			quad(Vector3(x, a.y, a.x), Vector3(x, e.y, e.x), Vector3(x, e.y + d.y, e.x), Vector3(x, a.y + d.y, a.x), Vector3.RIGHT if x > 0.0 else Vector3.LEFT, _trim,
				Vector2(0, 0), Vector2(long, 0), Vector2(long, 0.2), Vector2(0, 0.2))
	for e: Vector2 in [k[0], k[-1]]:
		quad(Vector3(x0, e.y, e.x), Vector3(x1, e.y, e.x), Vector3(x1, e.y - 0.18, e.x), Vector3(x0, e.y - 0.18, e.x), Vector3.BACK if e.x > 0.0 else Vector3.FORWARD, _trim, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 0.18), Vector2(x0, 0.18))
	if coarse:
		return
	# The cap over the ridge.
	var ridge: Vector2 = Vector2(0, p.ridge)
	for e: Vector2 in k:
		if e.y > ridge.y:
			ridge = e
	if p.type != "coop" or p.knots.size() > 2:
		var cap: Color = Color(_shade(b.roof if tin else Color(0.34, 0.33, 0.31), 0.85), K.PAINT / 255.0)
		var open: bool = p.type in ["cows", "long"]
		var up := 0.26 if open else 0.03
		for s: float in [-1.0, 1.0]:
			quad(Vector3(x0, ridge.y + up, 0), Vector3(x1, ridge.y + up, 0), Vector3(x1, ridge.y + up - 0.12, s * 0.30), Vector3(x0, ridge.y + up - 0.12, s * 0.30), Vector3(0, 0.9, s * 0.4).normalized(), cap, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 0.3), Vector2(x0, 0.3))
			if open:
				front_back(x0, x1, ridge.y - 0.12, ridge.y + up - 0.1, s * 0.24, Color(0.10, 0.10, 0.10, K.PAINT / 255.0), s > 0.0)
	if p.has("hay") and b.type != "round":
		# A hood over the hay door, for the rope and its hook.
		var s := 1.0 if p.hay == 2 else -1.0
		var tip := Vector3((hl + over + 1.15) * s, ridge.y + 0.02, 0)
		for side: float in [-1.0, 1.0]:
			var z := side * 1.35
			var y := roof_y(p, z) + LID
			var foot := Vector3((hl + over - 0.01) * s, y, z)
			var top_ := Vector3((hl + over - 0.01) * s, ridge.y + 0.02, 0)
			quad(foot, tip, top_, top_, Vector3(0, 0.75, side * 0.6).normalized(), c, Vector2(0, 0), Vector2(1.2, 1.6), Vector2(0, 1.6), Vector2(0, 1.6))
			_beam(foot + Vector3(0, -0.06, 0), tip + Vector3(0, -0.06, 0), 0.05, 0.14, _trim)
		_beam(Vector3((hl - 0.2) * s, ridge.y - 0.24, 0), tip + Vector3(-0.15 * s, -0.24, 0), 0.10, 0.14, Color(_shade(IN_WOOD, 0.8), K.OLD_WOOD / 255.0), true)
		detail(true)
		var hook := tip + Vector3(-0.4 * s, -0.3, 0)
		rod(hook, hook + Vector3(0, -0.75, 0), 0.014, Color(0.60, 0.52, 0.36, K.CLOTH / 255.0), 5)
		rod(hook + Vector3(0, -0.75, 0), hook + Vector3(0, -0.95, 0.06), 0.016, Color(0.24, 0.20, 0.18, K.RUSTY / 255.0), 5)
		turned(hook.x, hook.z, [Vector2(0.0, hook.y - 0.06), Vector2(0.08, hook.y - 0.03), Vector2(0.08, hook.y + 0.03), Vector2(0.0, hook.y + 0.06)], 8, Color(0.24, 0.20, 0.18, K.RUSTY / 255.0))
		detail(false)


func front_back(x0: float, x1: float, y0: float, y1: float, z: float, c: Color, to_front: bool) -> void:
	quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3.BACK if to_front else Vector3.FORWARD, c, Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))


func _corner_boards() -> void:
	var hl: float = p.r.hl
	var hw: float = p.r.hw
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var y := (p.knots[0].y if z > 0.0 else p.knots[-1].y) as float
			inside(Transform3D(Basis(Vector3.UP, 0.0), Vector3(x * hl, 0, z * hw)), func():
				var a := -0.13 if x > 0.0 else -0.025
				var c := -0.13 if z > 0.0 else -0.025
				box(a, a + 0.155, 0.02, y, c, c + 0.155, _trim, SIDES, true))


# ------------------------------------------------------------------ openings, in the space of a wall

func _frame(o: Dictionary, wide: float, c: Color) -> void:
	for x: float in [o.t0 - wide, o.t1]:
		box(x, x + wide, o.y0, o.y1, -THICK - 0.03, 0.028, c, SIDES, true)
	box(o.t0 - wide, o.t1 + wide, o.y1, o.y1 + wide, -THICK - 0.03, 0.030, c)


func _opening(q: int, o: Dictionary) -> void:
	var w: float = o.t1 - o.t0
	var h: float = o.y1 - o.y0
	var mid: float = (o.t0 + o.t1) * 0.5
	if o.kind in ["slide", "roll", "way", "walk", "swing"]:
		_ramp(o)
	match o.kind:
		"gap":
			return
		"slide":
			_frame(o, 0.10, _trim)
			var leaves := 2 if w > 2.7 else 1
			var way := 1.0 if mid <= 0.0 else -1.0
			var each := w / leaves
			for n in leaves:
				var side: float = (-1.0 if n == 0 else 1.0) if leaves == 2 else way
				var x: float = mid + side * (each * 0.5 if leaves == 2 else 0.0) + side * each * float(o.open)
				# Not past the corner.
				x = clampf(x, -float(p.walls[q].half) + each * 0.5, float(p.walls[q].half) - each * 0.5)
				_leaf(x - each * 0.5 - 0.02, x + each * 0.5 + 0.02, 0.05, o.y1 + 0.03, 0.06)
			var run := each * float(o.open) + 0.1
			box(o.t0 - run if leaves == 2 or way < 0.0 else o.t0, o.t1 + run if leaves == 2 or way > 0.0 else o.t1, o.y1 + 0.04, o.y1 + 0.14, 0.03, 0.13, Color(0.42, 0.42, 0.42, K.GALVANIZED / 255.0), ALL & ~BACK)
		"roll":
			_frame(o, 0.09, _trim)
			var y0: float = o.y0 + h * float(o.open)
			if o.open < 0.97:
				box(o.t0, o.t1, y0, o.y1, -0.05, -0.02, Color(0.78, 0.78, 0.75, K.PAINT / 255.0), FRONT | BACK | BOTTOM)
				detail(true)
				var y := y0 + 0.5
				while y < o.y1:
					box(o.t0, o.t1, y, y + 0.02, -0.055, -0.015, Color(0.5, 0.5, 0.5, K.PAINT / 255.0), FRONT | BACK)
					y += 0.5
				detail(false)
				_stop_box(boards, o.t0, o.t1, y0, o.y1, -0.05, -0.02)
		"walk", "swing":
			_frame(o, 0.08, _trim)
			var leaves := 2 if w > 1.5 else 1
			for n in leaves:
				var side := -1.0 if n == 0 else 1.0
				var each := w / leaves - 0.02
				# (Never closed: it moved in the wind for years.)
				var turn := lerpf(1.5, 2.6, o.open)
				inside(Transform3D(Basis(Vector3.UP, side * turn if side > 0.0 else -turn), Vector3(o.t0 + 0.01 if side < 0.0 else o.t1 - 0.01, 0, 0.03)), func():
					if side < 0.0:
						_leaf(0.0, each, o.y0 + 0.04, o.y1 - 0.02, 0.0, o.kind == "swing")
					else:
						_leaf(-each, 0.0, o.y0 + 0.04, o.y1 - 0.02, 0.0, o.kind == "swing"))
		"hay":
			_frame(o, 0.09, _trim)
			if o.open < 0.5:
				_leaf(o.t0, mid, o.y0, o.y1, -0.02)
				_leaf(mid, o.t1, o.y0, o.y1, -0.02)
			else:
				_leaf(o.t0 - w * 0.5 - 0.05, o.t0 - 0.05, o.y0, o.y1, 0.035)
				_leaf(o.t1 + 0.05, o.t1 + w * 0.5 + 0.05, o.y0, o.y1, 0.035)
			box(o.t0 - 0.09, o.t1 + 0.09, o.y0 - 0.09, o.y0, -THICK - 0.03, 0.06, _trim)
		"window":
			var c := _trim
			_frame(o, 0.065, c)
			box(o.t0 - 0.065, o.t1 + 0.065, o.y0 - 0.065, o.y0, -THICK - 0.03, 0.055, c)
			if not b.metal:
				box(mid - 0.014, mid + 0.014, o.y0, o.y1, -0.045, -0.015, c, FRONT | BACK | LEFT | RIGHT, true)
				var y := (o.y0 + o.y1) * 0.5 as float
				box(o.t0, o.t1, y - 0.014, y + 0.014, -0.044, -0.016, c, FRONT | BACK | TOP | BOTTOM)
		"wire", "curtain":
			_frame(o, 0.05, _trim)
			box(o.t0 - 0.05, o.t1 + 0.05, o.y0 - 0.05, o.y0, -THICK - 0.02, 0.04, _trim)
			if o.kind == "curtain":
				# A canvas that is wound up or let down.
				var y0: float = lerpf(o.y1 - 0.12, o.y0, o.open)
				var canvas := Color(0.72, 0.74, 0.70, K.CLOTH / 255.0)
				if o.open > 0.1:
					box(o.t0, o.t1, y0, o.y1, 0.02, 0.03, canvas, FRONT | BACK)
				rod(Vector3(o.t0, y0, 0.04), Vector3(o.t1, y0, 0.04), 0.045 + 0.05 * (1.0 - o.open), canvas, 6)
			detail(true)
			var wire := Color(0.55, 0.55, 0.52, K.STEEL / 255.0)
			var n := int(w / 0.18)
			for k in range(1, n):
				var x: float = o.t0 + w * k / n
				box(x - 0.004, x + 0.004, o.y0, o.y1, -0.03, -0.025, wire, FRONT)
			for k in range(1, int(h / 0.18)):
				var y: float = o.y0 + h * k / int(h / 0.18)
				box(o.t0, o.t1, y - 0.004, y + 0.004, -0.031, -0.026, wire, FRONT)
			detail(false)
			_stop(boards, [Vector3(o.t0, o.y0, -0.03), Vector3(o.t1, o.y0, -0.03), Vector3(o.t1, o.y1, -0.03), Vector3(o.t0, o.y1, -0.03)])
		"open":
			for x: float in [o.t0, o.t1]:
				box(x - 0.08, x + 0.08, 0.0, o.y1, -0.16, 0.0, Color(0.52, 0.44, 0.34, K.OLD_WOOD / 255.0), SIDES, true)
		"pop":
			# The chickens' own door, with a little ramp.
			_frame(o, 0.05, _trim)
			var g := _ground(Vector3(mid, 0, 0.8))
			_beam(Vector3(mid, 0.0, -0.02), Vector3(mid, maxf(g, -1.0) + 0.01, 0.9), 0.32, 0.03, Color(IN_WOOD, K.OLD_WOOD / 255.0), true)
			box(o.t0, o.t1, o.y1 - 0.06, o.y1 + 0.35, 0.03, 0.05, _wall, ALL, true)


## A door of boards with a frame and a cross on it, or of sheet metal.
func _leaf(x0: float, x1: float, y0: float, y1: float, z: float, cross := true) -> void:
	var c := _wall if not _metal else Color(_shade(b.wall, 0.94), K.RIBBED / 255.0)
	var d := 0.045
	var i := _b.v.size()
	for s: float in [1.0, -1.0]:
		var zz := z + d if s > 0.0 else z
		quad(Vector3(x0, y0, zz), Vector3(x1, y0, zz), Vector3(x1, y1, zz), Vector3(x0, y1, zz), Vector3(0, 0, s), c, _uv(x0, y0), _uv(x1, y0), _uv(x1, y1), _uv(x0, y1))
	for q in range(i + 4, i + 8):
		_b.c[q] = _shade(c, 0.8)
	box(x0, x1, y0, y1, z, z + d, _shade(c, 0.8), LEFT | RIGHT | TOP | BOTTOM, true)
	var k := 0.13 if x1 - x0 > 0.9 else 0.09
	var f := z + d
	var o := 0.022
	for x: float in [x0, x1 - k]:
		box(x, x + k, y0, y1, f, f + o, _trim, FRONT | LEFT | RIGHT, true)
	for y: float in [y0, y1 - k] + ([(y0 + y1) * 0.5 - k * 0.5] if y1 - y0 > 2.6 else []):
		box(x0 + k, x1 - k, y, y + k, f, f + o, _trim, FRONT | TOP | BOTTOM)
	if cross:
		var halves := [[y0, (y0 + y1) * 0.5], [(y0 + y1) * 0.5, y1]] if y1 - y0 > 2.6 else [[y0, y1]]
		for e: Array in halves:
			for s: float in [-1.0, 1.0]:
				_brace(Vector2(x0 + k, e[0] + k if s > 0.0 else e[1] - k), Vector2(x1 - k, e[1] - k if s > 0.0 else e[0] + k), k * 0.85, f + o * (0.8 if s > 0.0 else 0.9))
	_stop_box(boards, x0, x1, y0, y1, z, z + d)


func _brace(a: Vector2, e: Vector2, wide: float, z: float) -> void:
	var d := (e - a).normalized().orthogonal() * wide * 0.5
	var long := a.distance_to(e)
	quad(Vector3(a.x + d.x, a.y + d.y, z), Vector3(e.x + d.x, e.y + d.y, z), Vector3(e.x - d.x, e.y - d.y, z), Vector3(a.x - d.x, a.y - d.y, z), Vector3.BACK, _trim, Vector2(0, 0), Vector2(long, 0), Vector2(long, wide), Vector2(0, wide))


## Earth heaped up to the door, where the ground is lower than the floor.
func _ramp(o: Dictionary) -> void:
	var x0: float = o.t0 - 0.35
	var x1: float = o.t1 + 0.35
	var mid := (x0 + x1) * 0.5
	var long := 0.9
	for n in 4:
		var drop := -_ground(Vector3(mid, 0, long))
		long = clampf(drop * 3.4, 0.9, 13.0)
	var y := minf(_ground(Vector3(mid, 0, long)), 0.0)
	var c := skin(K.FM_DIRT) if not b.type in ["cows", "long"] else Color(CONCRETE, K.PAINT / 255.0)
	var g := 1.0 + 0.25 * long
	var deep := y - 0.6
	var a := Vector3(x0, -0.005, -THICK - 0.05)
	var e := Vector3(x1, -0.005, -THICK - 0.05)
	var d := Vector3(x1 + g * 0.3, y - 0.05, long)
	var f := Vector3(x0 - g * 0.3, y - 0.05, long)
	quad(a, e, d, f, Vector3(0, 1, 0.3).normalized(), c, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, long), Vector2(x0, long))
	for s: Array in [[a, f, Vector3.LEFT, -1.0], [e, d, Vector3.RIGHT, 1.0]]:
		var u: Vector3 = s[0]
		var v: Vector3 = s[1]
		var out := Vector3(s[3], 0, 0) * minf(-y, 1.6) * 1.2
		quad(u, v, Vector3(v.x, deep, v.z), Vector3(u.x, deep, 0.0) + out, (s[2] as Vector3) + Vector3(0, 0.6, 0), c, Vector2(0, u.y), Vector2(long, v.y), Vector2(long, deep), Vector2(0, deep))
		_stop(hard, [u, v, Vector3(v.x, deep, v.z), Vector3(u.x, deep, 0.0) + out])
	_stop(hard, [a, e, d, f])


# ------------------------------------------------------------------ on it

func _ornaments() -> void:
	var hl: float = p.r.hl
	var old: bool = b.type in ["gambrel", "gable", "round"]
	var roll := (int(b.seed) >> 3) % 100
	if old and roll < 48 and b.old < 0.85:
		_cupola(0.0 if roll < 30 else hl * 0.45, p.ridge)
		if roll >= 30:
			_cupola(-hl * 0.45, p.ridge)
	elif old and not coarse:
		for x: float in ([0.0] if hl < 8.0 else [-hl * 0.5, hl * 0.5]):
			# Ventilators of sheet metal.
			var c := Color(0.62, 0.63, 0.62, K.GALVANIZED / 255.0)
			var y: float = p.ridge + LID
			turned(x, 0, [Vector2(0.28, y - 0.1), Vector2(0.24, y + 0.35), Vector2(0.24, y + 0.75), Vector2(0.42, y + 0.8), Vector2(0.30, y + 1.0), Vector2(0.0, y + 1.12)], 8, c)
	if coarse or not old:
		return
	# A barn quilt over the door, or an advertisement that was painted long ago.
	var quilt := (int(b.seed) >> 11) % 100
	var q: int = p.hay
	if quilt < 34 and b.old < 0.7:
		var size := clampf(p.r.hw * 0.42, 1.5, 2.4)
		var pic := skin(K.FM_QUILT_A if quilt % 2 else K.FM_QUILT_B)
		var spot := _bare(q, size)
		if spot.x < INF:
			_at_wall(q, func():
				box(spot.x - size * 0.5, spot.x + size * 0.5, spot.y, spot.y + size, 0.0, 0.035, _trim, SIDES)
				print_front(spot.x - size * 0.5, spot.x + size * 0.5, spot.y, spot.y + size, 0.036, pic))
	elif quilt > 86:
		var side: int = 0 if b.parts[0]["in"] != 0 else 1
		var wide := minf(4.6, float(p.eave) - 0.5)
		if p.r.hl * 2.0 > wide + 2.0:
			(p.walls[side].holes as Array).assign((p.walls[side].holes as Array).filter(func(o): return o.kind != "window" or absf(o.t0 + o.t1) * 0.5 > wide * 0.5 + 0.5))
			_at_wall(side, func(): print_front(-wide * 0.5, wide * 0.5, 0.35, 0.35 + wide, 0.012, skin(K.FM_MURAL)))
	# Lightning rods along the ridge.
	detail(true)
	for x: float in [-hl + 0.4, hl - 0.4]:
		var y: float = p.ridge + LID
		rod(Vector3(x, y, 0), Vector3(x, y + 1.3, 0), 0.011, Color(0.42, 0.36, 0.28, K.STEEL / 255.0), 5)
		turned(x, 0, [Vector2(0.0, y + 0.62), Vector2(0.06, y + 0.66), Vector2(0.075, y + 0.71), Vector2(0.06, y + 0.76), Vector2(0.0, y + 0.80)], 8, Color(0.34, 0.44, 0.62, K.ENAMEL / 255.0))
	detail(false)


## Room for a square on a gable wall: the lower middle of its place, or INF.
func _bare(q: int, size: float) -> Vector2:
	var holes: Array = p.walls[q].holes
	for x: float in [0.0, -float(p.r.hw) * 0.5, float(p.r.hw) * 0.5]:
		for k in 24:
			var y := 2.4 + k * 0.25
			if minf(top(p, q, x - size * 0.5), top(p, q, x + size * 0.5)) < y + size + 0.25:
				break
			var free := true
			for o: Dictionary in holes:
				var beside: float = (o.t1 - o.t0) * 0.5 + 0.1 if o.kind == "hay" else (o.t1 - o.t0) * o.open if o.kind == "slide" else 0.0
				free = free and (x + size * 0.5 < o.t0 - beside - 0.1 or x - size * 0.5 > o.t1 + beside + 0.1 or y + size < o.y0 - 0.12 or y > o.y1 + 0.2)
			if free:
				return Vector2(x, y)
	return Vector2(INF, 0)


func _cupola(x: float, ridge: float) -> void:
	var s := 0.55
	var y0 := ridge - 0.25
	var y1 := ridge + 1.15
	inside(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), func():
		box(-s, s, y0, y1, -s, s, _trim, SIDES, true)
		if not coarse:
			for q in 4:
				inside(Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO), func(): front(-s + 0.13, s - 0.13, ridge + 0.38, y1 - 0.12, s + 0.004, Color(0.40, 0.40, 0.39, K.LOUVER / 255.0)))
		var c := Color(b.roof, K.PAINT / 255.0) if b.tin else skin(K.FM_SHINGLES)
		var o := s + 0.17
		var tip := Vector3(0, y1 + 0.75, 0)
		for q in 4:
			inside(Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO), func():
				quad(Vector3(-o, y1 - 0.02, o), Vector3(o, y1 - 0.02, o), tip, tip, Vector3(0, 0.7, 0.75).normalized(), c, Vector2(-o, 0), Vector2(o, 0), Vector2(0, 1), Vector2(0, 1)))
		if coarse:
			return
		flat(-o, o, -o, o, y1 - 0.02, _shade(_trim, 0.7), false)
		# A weather vane: a rooster on an arrow.
		detail(true)
		var iron := Color(0.12, 0.12, 0.13, K.STEEL / 255.0)
		var y := tip.y
		rod(tip + Vector3(0, -0.1, 0), tip + Vector3(0, 0.75, 0), 0.012, iron, 5)
		for a in 2:
			var d := Vector3(0.3, 0, 0) if a else Vector3(0, 0, 0.3)
			rod(tip - d + Vector3(0, 0.2, 0), tip + d + Vector3(0, 0.2, 0), 0.008, iron, 4)
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(0, y + 0.55, 0)), func():
			rod(Vector3(-0.42, 0, 0), Vector3(0.42, 0, 0), 0.010, iron, 4)
			var bird := [Vector2(0.42, -0.07), Vector2(0.56, 0.0), Vector2(0.42, 0.07)]
			_cutout(bird, iron)
			_cutout([Vector2(-0.52, 0.09), Vector2(-0.40, 0.0), Vector2(-0.52, -0.09), Vector2(-0.34, 0.0)], iron)
			_cutout([Vector2(-0.10, 0.03), Vector2(0.02, 0.03), Vector2(0.10, 0.16), Vector2(0.13, 0.30), Vector2(0.06, 0.34), Vector2(0.0, 0.22), Vector2(-0.12, 0.18), Vector2(-0.24, 0.33), Vector2(-0.26, 0.16)], iron))
		detail(false))


## A flat piece of iron.
func _cutout(ring: Array, c: Color) -> void:
	var flat_ := PackedVector2Array(ring)
	var tri := InteriorBuilder.triangles(flat_)
	for q in range(0, tri.size(), 3):
		var a := flat_[tri[q]]
		var e := flat_[tri[q + 1]]
		var d := flat_[tri[q + 2]]
		quad(Vector3(a.x, a.y, 0), Vector3(e.x, e.y, 0), Vector3(d.x, d.y, 0), Vector3(d.x, d.y, 0), Vector3.BACK, c, a, e, d, d)


# ------------------------------------------------------------------ silos and bins

func _silo(s: Dictionary) -> void:
	rng.seed = s.seed
	at = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(s.p.x, s.y, s.p.y))
	shift = Vector2(rng.randf(), rng.randf())
	var r: float = s.r
	var h: float = s.high
	var sides := 8 if coarse else clampi(int(r * 3.0) + 9, 14, 26)
	var low := -0.8
	match s.type:
		"stave", "blue":
			var blue: bool = s.type == "blue"
			var c := skin(K.FM_STAVES) if not blue else Color(0.07, 0.15, 0.34, K.STEEL / 255.0)
			turned(0, 0, [Vector2(r, low), Vector2(r, h)], sides, c)
			var steel := Color(0.70, 0.71, 0.70, K.GALVANIZED / 255.0) if not blue else Color(0.09, 0.18, 0.38, K.STEEL / 255.0)
			var dome := [Vector2(r + 0.06, h - 0.12)]
			for q in 5:
				var a := PI * 0.5 * q / 4.0
				dome.append(Vector2((r + 0.06) * cos(a), h + (r * (0.72 if not blue else 0.4)) * sin(a)))
			turned(0, 0, dome, sides, steel)
			if blue and not coarse:
				for y: float in [h - 0.9, h - 1.15]:
					turned(0, 0, [Vector2(r + 0.012, y), Vector2(r + 0.012, y + 0.14)], sides, Color(0.88, 0.88, 0.86, K.PAINT / 255.0))
				for y in range(1, int(h / 1.4)):
					turned(0, 0, [Vector2(r + 0.03, y * 1.4), Vector2(r + 0.03, y * 1.4 + 0.05)], sides, Color(0.05, 0.11, 0.26, K.STEEL / 255.0))
			# The chute with the rungs, up the side.
			var chute := Color(0.60, 0.61, 0.60, K.GALVANIZED / 255.0) if not blue else Color(0.75, 0.76, 0.75, K.GALVANIZED / 255.0)
			if coarse:
				box(-0.42, 0.42, 0.4, h - 0.1, r - 0.2, r + 0.75, chute, SIDES)
			else:
				for x: float in [-0.42, 0.42]:
					box(x - 0.02, x + 0.02, 2.5, h + 0.2, r - 0.25, r + 0.72, chute, LEFT | RIGHT | BOTTOM)
				box(-0.42, 0.42, 2.5, h + 0.2, r + 0.70, r + 0.73, chute, FRONT | BACK | BOTTOM)
				box(-0.46, 0.46, h + 0.2, h + 0.26, r - 0.4, r + 0.80, chute)
				detail(true)
				var y := 0.4
				while y < h:
					rod(Vector3(-0.22, y, r + 0.12), Vector3(0.22, y, r + 0.12), 0.013, Color(0.35, 0.33, 0.31, K.RUSTY / 255.0), 4)
					if y < 2.5:
						for x: float in [-0.22, 0.22]:
							rod(Vector3(x, y, r - 0.05), Vector3(x, y, r + 0.12), 0.013, Color(0.35, 0.33, 0.31, K.RUSTY / 255.0), 4)
					y += 0.42
				detail(false)
				_stop_box(hard, -0.42, 0.42, 2.5, h, r - 0.2, r + 0.73)
		"bin":
			var c := Color(0.68, 0.69, 0.68, K.RIBBED / 255.0)
			_ribbed(r, 0.0, h, sides, c)
			var steel := Color(0.72, 0.73, 0.72, K.GALVANIZED / 255.0)
			turned(0, 0, [Vector2(r + 0.12, low), Vector2(r + 0.12, 0.12), Vector2(r, 0.13)], sides, Color(CONCRETE, K.PAINT / 255.0))
			var rise := r * 0.52
			turned(0, 0, [Vector2(r + 0.09, h - 0.05), Vector2(0.35, h + rise), Vector2(0.35, h + rise + 0.22), Vector2(0.0, h + rise + 0.3)], sides, steel)
			if not coarse:
				# A door with a wheel, a ladder in a cage, a fan.
				box(-0.42, 0.42, 0.55, 1.75, r - 0.2, r + 0.06, _shade(steel, 0.86), ALL & ~BACK)
				detail(true)
				for x: float in [-0.2, 0.2]:
					rod(Vector3(x, 1.8, r + 0.14), Vector3(x, h + 0.7, r + 0.14), 0.017, _shade(steel, 0.8), 5)
				var y := 1.9
				while y < h + 0.6:
					rod(Vector3(-0.2, y, r + 0.14), Vector3(0.2, y, r + 0.14), 0.012, _shade(steel, 0.8), 4)
					y += 0.3
				detail(false)
				inside(Transform3D(Basis(Vector3.UP, 1.9), Vector3.ZERO), func():
					turned(0, r + 0.55, [Vector2(0.40, -0.3), Vector2(0.40, 0.95), Vector2(0.0, 0.96)], 10, Color(0.72, 0.60, 0.14, K.PAINT / 255.0))
					box(-0.3, 0.3, 0.1, 0.6, r - 0.1, r + 0.5, steel))
		"tank":
			var c := Color(0.10, 0.17, 0.30, K.STEEL / 255.0) if int(s.seed) % 2 else Color(CONCRETE, K.PAINT / 255.0)
			turned(0, 0, [Vector2(r, low), Vector2(r, h), Vector2(r - 0.15, h), Vector2(r - 0.15, h - 1.2)], sides + 6, c)
			turned(0, 0, [Vector2(r - 0.14, h - 0.9), Vector2(0.0, h - 0.89)], sides + 6, Color(0.22, 0.17, 0.10, K.PAINT / 255.0))
	if not coarse:
		var n := 12
		for q in n:
			var a := Vector2.from_angle(TAU * q / n) * r
			var e := Vector2.from_angle(TAU * (q + 1) / n) * r
			_stop(hard, [Vector3(a.x, low, a.y), Vector3(e.x, low, e.y), Vector3(e.x, h, e.y), Vector3(a.x, h, a.y)])
			_stop(hard, [Vector3(a.x, h, a.y), Vector3(e.x, h, e.y), Vector3(0, h + r * 0.55, 0), Vector3(0, h + r * 0.55, 0)])
	at = Transform3D.IDENTITY
	shift = Vector2.ZERO


## Rings of corrugated steel.
func _ribbed(r: float, y0: float, y1: float, sides: int, c: Color) -> void:
	var girth := TAU * r / sides
	for k in sides:
		var a := Vector2.from_angle(TAU * k / sides)
		var e := Vector2.from_angle(TAU * (k + 1) / sides)
		var i := _b.v.size()
		quad(Vector3(a.x, 0, a.y) * r + Vector3(0, y0, 0), Vector3(e.x, 0, e.y) * r + Vector3(0, y0, 0), Vector3(e.x, 0, e.y) * r + Vector3(0, y1, 0), Vector3(a.x, 0, a.y) * r + Vector3(0, y1, 0),
			Vector3(a.x + e.x, 0, a.y + e.y).normalized(), c, Vector2(y0, k * girth) * 0.42, Vector2(y0, (k + 1) * girth) * 0.42, Vector2(y1, (k + 1) * girth) * 0.42, Vector2(y1, k * girth) * 0.42)
		for q in 4:
			_b.n[i + q] = (at.basis * Vector3(a.x, 0, a.y)) if q == 0 or q == 3 else (at.basis * Vector3(e.x, 0, e.y))
