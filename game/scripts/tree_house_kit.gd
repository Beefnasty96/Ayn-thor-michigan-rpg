class_name TreeHouseKit
extends FurnitureMaker
## Builds a tree house (TreeHouses has the plans) out of single boards, and puts something in it.
## Everything is drawn in the house's own space, see TreeHouses; a wall in a space of its own: x along it, y up from the floor,
## z out of the house, the outside at 0. Safe on a worker thread.

const FLIGHT := 1.15                     ## meters of stairs per meter up
const SLIDE := 1.32                      ## the same for a slide
const THICK := 0.045                     ## of walls and floors
const RAIL := 0.92
const GAP := 0.46                        ## half the width of the way through a railing
const RUNG := 0.29

const RAW := [Color(0.72, 0.56, 0.37), Color(0.64, 0.44, 0.28), Color(0.58, 0.41, 0.27)]           ## pine, cedar, treated
const GRAY := Color(0.47, 0.44, 0.40)
const PAINTS := [Color(0.52, 0.17, 0.14), Color(0.22, 0.36, 0.26), Color(0.34, 0.49, 0.62), Color(0.80, 0.68, 0.36), Color(0.80, 0.79, 0.74),
	Color(0.24, 0.33, 0.45), Color(0.56, 0.62, 0.50), Color(0.74, 0.42, 0.22)]
const TIN := [Color(0.60, 0.61, 0.61), Color(0.45, 0.18, 0.14), Color(0.22, 0.34, 0.26), Color(0.46, 0.38, 0.32)]
const PLASTIC_BRIGHT := [Color(0.85, 0.62, 0.12), Color(0.70, 0.14, 0.12), Color(0.16, 0.34, 0.62), Color(0.22, 0.48, 0.24)]
const SIGNS := ["KEEP OUT", "CLUBHOUSE", "PASSWORD?", "NO GROWN-UPS", "MEMBERS ONLY", "PIRATES ONLY", "FORT AWESOME", "TOP SECRET", "NO ZOMBIES"]
const SIGNS_WOODS := ["KEEP OUT", "PRIVATE", "NO TRESPASSING", "STAY AWAY", "NO ZOMBIES"]

const FOR_KIDS := ["toy_box", "toy_box", "crate_milk", "crate_wood", "cooler", "footlocker", "toy_bench", "cube_ottoman", "bucket", "sports_bin", "tackle_box"]
const FOR_HUNTERS := ["cooler", "bucket", "ammo_can", "tackle_box", "toolbox", "crate_wood"]
const FOR_HIDING := ["footlocker", "crate_wood", "cooler", "toolbox", "suitcase_old", "ammo_can", "bucket", "tackle_box", "cl_army_trunk", "crate_milk"]

var h: Dictionary                        ## the tree house
var t: Dictionary                        ## the tile
var f: float                             ## height of the floor
var home: Transform3D
var signs := []
var roots := PackedVector2Array()        ## where it stands in the ground, in the tile
var _sets := {}                          ## "solid", "boards", "rails" -> triangles
var _wood: Color                         ## frame, floor, rails
var _paint: Color                        ## walls outside
var _trim: Color


## What TreeHouses.show() needs, added to the plan.
static func build(house: Dictionary, tile: Dictionary) -> void:
	var kit := TreeHouseKit.new()
	kit.h = house
	kit.t = tile
	kit._build()


func _build() -> void:
	f = h.floor
	home = h.at
	at = home
	rng.seed = h.seed
	_wood = _aged(Color(RAW[rng.randi() % 3], (K.PINE if h.age < 0.3 else K.OLD_WOOD) / 255.0))
	var painted: bool = rng.randf() < (0.55 if not h.woods else 0.2)
	_paint = _aged(Color(PAINTS[rng.randi() % PAINTS.size()], (K.PAINT if h.age < 0.25 else K.CHIPPED) / 255.0)) if painted else _aged(Color(RAW[rng.randi() % 3], (K.BARN if h.age > 0.4 else K.PINE) / 255.0))
	_trim = _aged(Color(Color(0.84, 0.83, 0.78) if painted else _wood.lightened(0.1), (K.PAINT if painted else K.PINE) / 255.0))
	_floor()
	_frame()
	_keep("boards")
	_posts()
	_trunk()
	_keep("solid")
	for w: Dictionary in h.walls:
		_wall(w)
	_roof()
	_keep("boards")
	_railing()
	_keep("rails")
	_way_up()
	if h.slide != 0:
		_slide()
	_keep("boards")
	if h.swing != null:
		_swing()
	_things()
	_keep("solid")
	var shapes := {}
	for key: String in _sets:
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(_sets[key])
		shapes[key] = shape
	for n in containers.size():
		containers[n]["key"] = "%s/%d" % [h.id, n]
		containers[n]["room"] = "tree house"
	h.merge({"main": main.mesh(), "fine": fine.mesh(), "shadow": shadow.mesh(), "shapes": shapes, "containers": containers, "signs": signs, "roots": roots})
	var foot := Vector3(h.p.x, h.y, h.p.y)
	h["tree"] = {"mesh": TreeModels.trimmed(h.model, h.trim), "wood": TreeModels.wood(h.model, h.trim), "at": home * (h.tree as Transform3D), "own": h.own, "picture": Woods.picture(h.model, foot, h.size, h.own)}


## What was made last is something to bump into, of this kind.
func _keep(which: String) -> void:
	if solid.is_empty():
		return
	_sets[which] = (_sets.get(which, PackedVector3Array()) as PackedVector3Array) + solid
	solid = PackedVector3Array()


# ------------------------------------------------------------------ colours

func _aged(c: Color) -> Color:
	return Color(c.lerp(GRAY, clampf(float(h.age) * 0.75, 0.0, 0.75)), c.a)


## No two boards are the same.
func _tone(c: Color, by := 0.13) -> Color:
	var k := 1.0 + rng.randf_range(-by, by) * (1.0 + float(h.age) * 0.6)
	return Color(c.r * k, c.g * k, c.b * k, c.a)


static func _shade(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## Height of the ground at a place, over that at the trunk.
func _ground(p: Vector2) -> float:
	var o := home * Vector3(p.x, 0, p.y)
	return MapTileBuilder.height_at(t, o.x, o.z) - float(h.y)


## A squared timber from a to b.
func _beam(a: Vector3, b: Vector3, w: float, d: float, c: Color) -> void:
	var z := b - a
	var long := z.length()
	if long < 0.02:
		return
	z /= long
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.BACK).cross(z).normalized()
	inside(Transform3D(Basis(x, z.cross(x), z), a), func():
		for s: Array in [[Vector3.RIGHT, w, d], [Vector3.LEFT, w, d], [Vector3.UP, d, w], [Vector3.DOWN, d, w]]:
			var n: Vector3 = s[0] * s[1] * 0.5
			var o: Vector3 = Vector3(absf(s[0].y), absf(s[0].x), 0.0) * s[2] * 0.5
			var e := Vector3(0, 0, long)
			quad(n - o, n + o, n + o + e, n - o + e, s[0], c, Vector2(0, 0), Vector2(0, s[2]), Vector2(long, s[2]), Vector2(long, 0))
		for z1: float in [0.0, long]:
			var e := Vector3(0, 0, z1)
			quad(Vector3(-w, -d, 0) * 0.5 + e, Vector3(w, -d, 0) * 0.5 + e, Vector3(w, d, 0) * 0.5 + e, Vector3(-w, d, 0) * 0.5 + e, Vector3.BACK if z1 > 0.0 else Vector3.FORWARD, _shade(c, 0.8),
				Vector2.ZERO, Vector2(w, 0), Vector2(w, d), Vector2(0, d)))


# ------------------------------------------------------------------ floor and what holds it

## From where to where an outline goes at a z.
static func _across(ring: PackedVector2Array, z: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		if minf(a.y, b.y) > z + 0.0001 or maxf(a.y, b.y) < z - 0.0001:
			continue
		for x: float in ([a.x, b.x] if absf(a.y - b.y) < 0.0001 else [lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))]):
			out = Vector2(minf(out.x, x), maxf(out.y, x))
	return out


func _floor() -> void:
	var areas: Array = [h.poly]
	if h.has("porch"):
		areas.append(TreeHouses._outline(h.porch))
	var hole: Rect2 = h.get("hatch", Rect2())
	for ring: PackedVector2Array in areas:
		var z0 := INF
		var z1 := -INF
		for p in ring:
			z0 = minf(z0, p.y)
			z1 = maxf(z1, p.y)
		var n := roundi((z1 - z0) / 0.143)
		var wide := (z1 - z0) / n
		for q in n:
			var a := z0 + q * wide
			var b := a + wide - 0.007
			var o := _across(ring, a + 0.001)
			var u := _across(ring, b)
			var x0 := maxf(o.x, u.x) - 0.02
			var x1 := minf(o.y, u.y) + 0.02
			var parts := [Vector2(x0, x1)]
			if hole.has_area() and b > hole.position.y and a < hole.end.y:
				parts = [Vector2(x0, hole.position.x), Vector2(hole.end.x, x1)]
			for part: Vector2 in parts:
				# Where it falls apart, boards are missing. (Whoever steps there finds something to stand on.)
				if h.age > 0.95 and rng.randf() < 0.16 and absf((a + b) * 0.5 - float(h.ladder.z) + TreeHouses.LAND) > 0.35:
					continue
				var c := _tone(_wood)
				var up := f - rng.randf_range(0.0, 0.004)
				box(part.x, part.y, up - 0.035, up, a, b, c, TOP | LEFT | RIGHT | (FRONT if q == n - 1 else 0) | (BACK if q == 0 else 0))
				flat(part.x, part.y, a, b, up - 0.035, _shade(c, 0.6), false)
		# One piece to stand on, also where the hatch is: whoever climbs goes through.
		for q in range(1, ring.size() - 1):
			for y: float in [f, f - 0.12]:
				for p: Vector2 in [ring[0], ring[q], ring[q + 1]]:
					solid.append(home * Vector3(p.x, y, p.y))
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			var p := [Vector3(a.x, f - 0.12, a.y), Vector3(b.x, f - 0.12, b.y), Vector3(b.x, f, b.y), Vector3(a.x, f, a.y)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				solid.append(home * (p[k] as Vector3))


func _frame() -> void:
	var c := _shade(_wood, 0.82)
	var y := f - 0.035
	for ring: PackedVector2Array in [h.poly] + ([TreeHouses._outline(h.porch)] if h.has("porch") else []):
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			_beam(Vector3(a.x, y - 0.075, a.y), Vector3(b.x, y - 0.075, b.y), 0.04, 0.15, _tone(c))
	# Joists from the back to the front, on two beams.
	var d: Rect2 = h.deck
	var n := roundi(d.size.x / 0.5)
	var hole: Rect2 = h.get("hatch", Rect2())
	for q in range(1, n):
		var x := d.position.x + d.size.x * q / n
		var along := _across_x(h.poly, x)
		if hole.has_area() and x > hole.position.x and x < hole.end.x:
			_beam(Vector3(x, y - 0.06, along.x), Vector3(x, y - 0.06, hole.position.y), 0.04, 0.12, _tone(c))
			along.x = hole.end.y
		_beam(Vector3(x, y - 0.06, along.x), Vector3(x, y - 0.06, along.y), 0.04, 0.12, _tone(c))
	if h.has("hatch"):
		for z: float in [hole.position.y, hole.end.y]:
			_beam(Vector3(hole.position.x - 0.2, y - 0.07, z), Vector3(hole.end.x + 0.2, y - 0.07, z), 0.05, 0.14, _tone(c))


static func _across_x(ring: PackedVector2Array, x: float) -> Vector2:
	var turned := PackedVector2Array()
	for p in ring:
		turned.append(Vector2(p.y, p.x))
	return _across(turned, x)


func _posts() -> void:
	var c := _shade(_wood, 0.9)
	var y := f - 0.17
	var d: Rect2 = h.deck
	for p: Vector2 in h.posts:
		var w := 0.10 if f < 3.2 else 0.13
		var g := _ground(p)
		if h.woods and h.age > 0.6 and h.kind != "blind":
			# Young trunks, cut nearby.
			rod(Vector3(p.x, g - 0.3, p.y), Vector3(p.x, y, p.y), 0.062, Color(0.36, 0.30, 0.24, K.BARN / 255.0), 7)
		else:
			_beam(Vector3(p.x, g - 0.3, p.y), Vector3(p.x, y, p.y), w, w, _tone(c))
		bump(p.x - w * 0.5, p.x + w * 0.5, g - 0.3, y, p.y - w * 0.5, p.y + w * 0.5)
		var o := (d.get_center() - p)
		for way: Vector2 in [Vector2(signf(o.x), 0), Vector2(0, signf(o.y))]:
			if way == Vector2.ZERO or h.kind == "round":
				continue
			_beam(Vector3(p.x, y - 0.62, p.y), Vector3(p.x + way.x * 0.62, y, p.y + way.y * 0.62), 0.04, 0.09, _tone(c))
		roots.append(_tile_place(p))
	# Braces up from the trunk.
	var low := _trunk_at(f - minf(1.25, f * 0.45))
	var high := _trunk_at(f - 0.2)
	for q in 8:
		var way := Vector2.from_angle(TAU * q / 8.0)
		var to := Vector2(high[0].x, high[0].z) + way * (float(high[1]) + 0.95)
		if (q % 2 == 1) == (h.kind != "round") or not d.grow(-0.02).has_point(to):
			continue
		if h.has("hatch") and way.y > 0.5:
			continue
		var from: Vector3 = low[0] + Vector3(way.x, 0, way.y) * (float(low[1]) * 0.9)
		_beam(from, Vector3(to.x, f - 0.16, to.y), 0.07, 0.10, _tone(c))
	# Two timbers bolted to the trunk.
	for s: float in [-1.0, 1.0]:
		var z: float = high[0].z + s * (float(high[1]) + 0.03)
		var x := _across(h.poly, clampf(z, d.position.y + 0.05, d.end.y - 0.05))
		if s > 0.0 and h.has("hatch"):
			continue
		if h.deck.position.y > z:
			# The floor begins in front of the tree: the timbers go from the trunk to under it.
			x = Vector2(high[0].x - 0.9, high[0].x + 0.9)
		_beam(Vector3(x.x, y - 0.09, z), Vector3(x.y, y - 0.09, z), 0.06, 0.18, _tone(c))
	if h.deck.position.y > high[0].z:
		for s: float in [-1.0, 1.0]:
			var x: float = high[0].x + s * (float(high[1]) + 0.03)
			_beam(Vector3(x, y - 0.24, high[0].z - float(high[1])), Vector3(x, y - 0.24, minf(h.deck.position.y + 1.4, h.deck.end.y)), 0.06, 0.16, _tone(c))


func _tile_place(p: Vector2) -> Vector2:
	var o := home * Vector3(p.x, 0, p.y)
	return Vector2(o.x, o.z)


## Middle and radius of the trunk at a height, in the house's space.
func _trunk_at(y: float) -> Array:
	var e := TreeModels.trunk_at(h.trunk, y / float(h.size))
	return [(h.tree as Transform3D) * (e[0] as Vector3), float(e[1]) * float(h.size)]


func _trunk() -> void:
	var top: float = f + 3.0
	var steps := 4
	for q in steps:
		var a := _trunk_at(top * q / steps)
		var b := _trunk_at(top * (q + 1) / steps)
		for k in 8:
			var p := []
			for e: Array in [[a, k], [a, k + 1], [b, k + 1], [b, k]]:
				var way := Vector2.from_angle(TAU * e[1] / 8.0) * float(e[0][1])
				p.append(home * ((e[0][0] as Vector3) + Vector3(way.x, 0, way.y)))
			for i: int in [0, 1, 2, 0, 2, 3]:
				solid.append(p[i])


# ------------------------------------------------------------------ walls

## In the space of a wall.
func _at_wall(a: Vector2, b: Vector2, draw: Callable) -> void:
	var way := (b - a).normalized()
	var x := Vector3(way.x, 0, way.y)
	inside(Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, f, a.y)), draw)


func _wall(w: Dictionary) -> void:
	var a: Vector2 = w.a
	var b: Vector2 = w.b
	var long := a.distance_to(b)
	var top := func(x: float) -> float: return TreeHouses.under_roof(h, a.lerp(b, x / long))
	var style: String = h.walls_of
	_at_wall(a, b, func():
		var plain := float(h.high)
		if style in ["lap", "logs"]:
			plain = minf(plain, minf(top.call(0.0), top.call(long)))
			_siding(w.holes, long, plain, style)
			if top.call(long * 0.5) > plain + 0.05 or top.call(0.0) > plain + 0.05 or top.call(long) > plain + 0.05:
				_upright([], long, plain, top, "boards")
		else:
			_upright(w.holes, long, -0.14, top, style)
		_studs(w.holes, long, top)
		for o: Dictionary in w.holes:
			_around(o)
		# To bump into: the pieces between the openings.
		var cuts := [0.0, long]
		for o: Dictionary in w.holes:
			cuts.append_array([o.t0, o.t1])
		cuts.sort()
		for q in cuts.size() - 1:
			if cuts[q + 1] - cuts[q] < 0.01:
				continue
			for part: Vector2 in _between(w.holes, cuts[q], cuts[q + 1], 0.0, maxf(top.call(cuts[q]), top.call(cuts[q + 1]))):
				bump(cuts[q], cuts[q + 1], part.x, part.y, -THICK - 0.02, 0.0))


## The heights from y0 to y1 that are closed between x0 and x1.
static func _between(holes: Array, x0: float, x1: float, y0: float, y1: float) -> Array:
	var out := [Vector2(y0, y1)]
	var mid := (x0 + x1) * 0.5
	for o: Dictionary in holes:
		if mid > o.t0 and mid < o.t1:
			var next := []
			for part: Vector2 in out:
				if o.y0 - part.x > 0.02:
					next.append(Vector2(part.x, minf(part.y, o.y0)))
				if part.y - o.y1 > 0.02:
					next.append(Vector2(maxf(part.x, o.y1), part.y))
			out = next
	return out


## Boards, sheets of plywood or tin that stand side by side, up to the roof.
func _upright(holes: Array, long: float, y0: float, top: Callable, style: String) -> void:
	var cuts := []
	var x := 0.0
	var wide := {"boards": Vector2(0.13, 0.16), "scrap": Vector2(0.10, 0.34), "ply": Vector2(0.9, 1.22), "camo": Vector2(0.9, 1.22), "metal": Vector2(0.62, 0.70)}[style] as Vector2
	while x < long - 0.05:
		cuts.append([x, x + rng.randf_range(wide.x, wide.y)])
		x = cuts[-1][1]
	cuts[-1][1] = long
	for e: Array in cuts:
		var c := _paint
		var o := rng.randf_range(-0.004, 0.006)
		match style:
			"scrap":
				var pick := rng.randf()
				c = _aged(Color(PAINTS[rng.randi() % PAINTS.size()], K.CHIPPED / 255.0)) if pick < 0.28 else _aged(Color(RAW[rng.randi() % 3], K.OLD_WOOD / 255.0)) if pick < 0.75 \
					else Color(0.66, 0.54, 0.38, K.CHIPBOARD / 255.0) if pick < 0.88 else Color(0.55, 0.50, 0.46, K.RUSTY / 255.0)
				o = rng.randf_range(-0.004, 0.018)
			"ply":
				c = Color(0.68, 0.55, 0.38, K.CHIPBOARD / 255.0) if (hash([h.seed, "osb"]) % 2) == 0 else _paint
			"camo":
				c = Color([Color(0.28, 0.31, 0.20), Color(0.34, 0.31, 0.22), Color(0.24, 0.27, 0.19)][hash([h.seed, "camo"]) % 3], K.PAINT / 255.0)
			"metal":
				c = _tin()
		c = _tone(c, 0.13 if style in ["boards", "scrap"] else 0.05)
		if h.age > 0.95 and rng.randf() < 0.10:
			continue
		# Cut where an opening begins or ends.
		var parts := [e[0], e[1]]
		for q: Dictionary in holes:
			for cut: float in [q.t0, q.t1]:
				if cut > e[0] + 0.004 and cut < e[1] - 0.004:
					parts.append(cut)
		parts.sort()
		var slip := rng.randf() * 0.9
		for q in parts.size() - 1:
			var a: float = parts[q]
			var b: float = parts[q + 1]
			var ya: float = top.call(a)
			var yb: float = top.call(b)
			for part: Vector2 in _between(holes, a, b, y0, maxf(ya, yb)):
				var at_top := part.y > maxf(ya, yb) - 0.001
				_plank(a, b - (0.004 if q == parts.size() - 2 else 0.0), part.x, ya if at_top else part.y, yb if at_top else part.y, o, c, slip)


func _tin() -> Color:
	var c: Color = TIN[hash([h.seed, "tin"]) % TIN.size()]
	return Color(c, (K.RUSTY if h.age > 0.6 else K.RIBBED) / 255.0)


## An upright board with a slanted top.
func _plank(x0: float, x1: float, y0: float, yl: float, yr: float, o: float, c: Color, slip: float) -> void:
	var u := func(x: float, y: float) -> Vector2: return Vector2(y + slip, x)
	if int(c.a * 255.0 + 0.5) in [K.RIBBED, K.CHIPBOARD, K.RUSTY]:
		u = func(x: float, y: float) -> Vector2: return Vector2(x, y)
	quad(Vector3(x0, y0, o), Vector3(x1, y0, o), Vector3(x1, yr, o), Vector3(x0, yl, o), Vector3.BACK, c, u.call(x0, y0), u.call(x1, y0), u.call(x1, yr), u.call(x0, yl))
	var z := -THICK
	var i := _shade(c if h.walls_of in ["scrap", "metal", "ply"] else Color(_wood, c.a if h.walls_of != "camo" else _wood.a), 0.72)
	quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, yr, z), Vector3(x0, yl, z), Vector3.FORWARD, i, u.call(x0, y0), u.call(x1, y0), u.call(x1, yr), u.call(x0, yl))
	# (The edges: seen at corners, openings and where a board is missing.)
	for x: float in [x0, x1]:
		var y1 := yl if x == x0 else yr
		quad(Vector3(x, y0, z), Vector3(x, y0, o), Vector3(x, y1, o), Vector3(x, y1, z), Vector3.LEFT if x == x0 else Vector3.RIGHT, _shade(c, 0.7), Vector2(y0, 0), Vector2(y0, 0.05), Vector2(y1, 0.05), Vector2(y1, 0))


## Siding that overlaps, or logs.
func _siding(holes: Array, long: float, high: float, style: String) -> void:
	var logs := style == "logs"
	var n := roundi((high + 0.12) / (0.145 if logs else 0.15))
	var tall := (high + 0.12) / n
	for r in n:
		var y0 := -0.12 + r * tall
		var y1 := y0 + tall
		var free := [[0.0, long]]
		for o: Dictionary in holes:
			if y1 > o.y0 + 0.02 and y0 < o.y1 - 0.02:
				free = InteriorBuilder._cut(free, o.t0, o.t1)
		for iv: Array in free:
			var a: float = iv[0]
			var b: float = iv[1]
			if logs:
				var c := _tone(_aged(Color(Color(0.50, 0.36, 0.24), K.OLD_WOOD / 255.0)))
				var more := 0.10 if r % 2 == 0 else 0.0
				rod(Vector3(a - (more if a == 0.0 else 0.0), y0 + tall * 0.5, -THICK * 0.5), Vector3(b + (more if b == long else 0.0), y0 + tall * 0.5, -THICK * 0.5), tall * 0.53, c, 7)
				continue
			var c := _tone(_paint, 0.06)
			var s := rng.randf()
			quad(Vector3(a, y0, 0.018), Vector3(b, y0, 0.018), Vector3(b, y1, 0.003), Vector3(a, y1, 0.003), Vector3(0, 0.1, 1).normalized(), c, Vector2(a + s, y0), Vector2(b + s, y0), Vector2(b + s, y1), Vector2(a + s, y1))
			quad(Vector3(a, y0, 0.018), Vector3(b, y0, 0.018), Vector3(b, y0, 0.0), Vector3(a, y0, 0.0), Vector3.DOWN, _shade(c, 0.5), Vector2(a, 0), Vector2(b, 0), Vector2(b, 0.02), Vector2(a, 0.02))
			quad(Vector3(a, y0, -THICK), Vector3(b, y0, -THICK), Vector3(b, y1, -THICK), Vector3(a, y1, -THICK), Vector3.FORWARD, _shade(_tone(_wood), 0.72), Vector2(a + s, y0), Vector2(b + s, y0), Vector2(b + s, y1), Vector2(a + s, y1))
	if logs:
		return
	for x: float in [0.0, long]:
		box(x - 0.05, x + 0.05, -0.12, high, -THICK, 0.03, _trim, SIDES, true)


## The frame inside, and posts at the corners.
func _studs(holes: Array, long: float, top: Callable) -> void:
	if h.walls_of == "logs":
		return
	detail(true)
	var n := maxi(1, roundi(long / 0.6))
	for q in n + 1:
		var x := clampf(long * q / n, 0.05, long - 0.05)
		var c := _shade(_tone(_wood), 0.76)
		for part: Vector2 in _between(holes, x, x, 0.0, minf(top.call(x), 9.0) - 0.02):
			box(x - 0.02, x + 0.02, part.x, part.y, -THICK - 0.07, -THICK, c, BACK | LEFT | RIGHT, true)
	detail(false)


## Boards round a door or window, a cross in some windows.
func _around(o: Dictionary) -> void:
	var c := _tone(_trim, 0.05)
	var k := 0.065
	for x: float in [o.t0 - k, o.t1]:
		box(x, x + k, o.y0 - (0.0 if o.door else k), o.y1, -0.01, 0.032, c, SIDES, true)
		box(x, x + k, o.y0, o.y1, -THICK - 0.03, -THICK + 0.01, _shade(c, 0.75), BACK | LEFT | RIGHT, true)
	box(o.t0 - k, o.t1 + k, o.y1, o.y1 + k, -THICK - 0.03, 0.036, c, ALL)
	if o.door:
		if h.age < 0.9 and rng.randf() < 0.45:
			# A door of planks, wide open.
			var x: float = o.t1 + 0.03
			if x + 0.76 < float(_long_of(o)) + 0.5:
				for q in 5:
					box(x + q * 0.15, x + q * 0.15 + 0.146, 0.04, o.y1 - 0.03, 0.05, 0.078, _tone(_paint), ALL, true)
				for y: float in [0.3, 1.45]:
					box(x + 0.02, x + 0.72, y, y + 0.09, 0.078, 0.098, _tone(_trim), FRONT | TOP | BOTTOM)
		return
	box(o.t0 - k, o.t1 + k, o.y0 - k, o.y0, -THICK - 0.05, 0.07, c, ALL)
	if h.kind != "blind" and rng.randf() < 0.45:
		var x: float = (o.t0 + o.t1) * 0.5
		var y: float = (o.y0 + o.y1) * 0.5
		box(x - 0.014, x + 0.014, o.y0, o.y1, -0.030, -0.008, c, SIDES, true)
		box(o.t0, o.t1, y - 0.014, y + 0.014, -0.031, -0.009, c, FRONT | BACK | TOP | BOTTOM)
	elif rng.randf() < 0.4:
		# A shutter, propped up.
		var high: float = o.y1 - o.y0
		inside(Transform3D(Basis(Vector3.RIGHT, -1.05), Vector3(o.t0, o.y1 + 0.02, 0.04)), func():
			box(0, o.t1 - o.t0, -high, 0, 0, 0.02, _tone(_trim), ALL))
		detail(true)
		rod(Vector3(o.t1 - 0.04, o.y0, 0.05), Vector3(o.t1 - 0.04, o.y1 + 0.02 - high * 0.45, 0.04 + high * 0.82), 0.008, _wood, 5)
		detail(false)


func _long_of(o: Dictionary) -> float:
	for w: Dictionary in h.walls:
		if o in w.holes:
			return (w.a as Vector2).distance_to(w.b)
	return 0.0


# ------------------------------------------------------------------ roof

func _roof() -> void:
	var type: String = h.roof.type
	if type == "none":
		return
	var c: Rect2 = h.get("cabin", h.deck)
	var y := f + float(h.high)
	var rise: float = h.roof.rise
	var over := TreeHouses.OVER
	var skin := "tin" if h.walls_of in ["metal", "scrap", "camo"] or rng.randf() < 0.25 else "shakes"
	match type:
		"gable":
			var along: bool = h.roof.along == "z"
			var half := (c.size.x if along else c.size.y) * 0.5
			var fall := rise * over / half
			var m := c.get_center()
			for s: float in [-1.0, 1.0]:
				# From the eaves to the ridge.
				var p := []
				for e: Vector2 in [Vector2(half + over, 0), Vector2(half + over, 1), Vector2(0, 1), Vector2(0, 0)]:
					var side := s * e.x
					var ends := (c.position.y if along else c.position.x) - over if e.y == 0.0 else (c.end.y if along else c.end.x) + over
					var up := y - fall if e.x > 0.0 else y + rise
					p.append(Vector3(m.x + side, up, ends) if along else Vector3(ends, up, m.y + side))
				_panel(p, skin)
			var a := Vector3(m.x, y + rise + 0.05, c.position.y - over) if along else Vector3(c.position.x - over, y + rise + 0.05, m.y)
			var b := Vector3(m.x, y + rise + 0.05, c.end.y + over) if along else Vector3(c.end.x + over, y + rise + 0.05, m.y)
			_beam(a, b, 0.14, 0.03, _tone(_shade(_wood, 0.9)))
		"shed":
			var r := c.grow(over)
			var slope := rise / c.size.y
			var low := y - 0.05 - slope * over
			var high := y - 0.05 + rise + slope * over
			_panel([Vector3(r.position.x, low, r.position.y), Vector3(r.end.x, low, r.position.y), Vector3(r.end.x, high, r.end.y), Vector3(r.position.x, high, r.end.y)], skin)
		"cone":
			var ring: PackedVector2Array = h.poly
			var out := 1.0 + over / ring[0].length()
			for q in ring.size():
				var a := ring[q] * out
				var b := ring[(q + 1) % ring.size()] * out
				var low := y - rise * (out - 1.0)
				var tip := Vector3(0, y + rise, 0)
				_panel([Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), tip, tip], skin)
		"tarp":
			_tarp(c, y)


## A slope of a roof: the eaves p[0] p[1], the ridge p[2] p[3]. In ruins half of it is gone.
func _panel(p: Array, skin: String) -> void:
	var out := ((p[1] - p[0]) as Vector3).cross(p[3] - p[0]).normalized()
	if out.length_squared() < 0.5:
		out = ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()
	if out.y < 0.0:
		out = -out
	var wide := (p[0] as Vector3).distance_to(p[1])
	var deep := ((p[0] + p[1]) * 0.5 as Vector3).distance_to((p[2] + p[3]) * 0.5)
	var point := func(u: float, v: float) -> Vector3:
		return (p[0] as Vector3).lerp(p[1], u).lerp((p[3] as Vector3).lerp(p[2], u), v)
	for q: Array in [[0, 1, 2], [0, 2, 3]]:
		for k: int in q:
			solid.append(home * (p[k] as Vector3))
	# From below: boards.
	var under := _shade(_wood, 0.62)
	var boards := roundi(deep / 0.2)
	var gone: bool = h.age > 0.95
	for r in boards:
		if gone and rng.randf() < 0.45:
			continue
		var v0 := float(r) / boards
		var v1 := float(r + 1) / boards - 0.012
		quad(point.call(0, v0), point.call(1, v0), point.call(1, v1), point.call(0, v1), -out, _tone(under), Vector2(0, v0 * deep), Vector2(wide, v0 * deep), Vector2(wide, v1 * deep), Vector2(0, v1 * deep))
		if gone:
			quad(point.call(0, v0) + out * 0.02, point.call(1, v0) + out * 0.02, point.call(1, v1) + out * 0.02, point.call(0, v1) + out * 0.02, out, _tone(_wood), Vector2(0, v0 * deep), Vector2(wide, v0 * deep), Vector2(wide, v1 * deep), Vector2(0, v1 * deep))
	if gone:
		return
	var up := out * 0.035
	if skin == "tin":
		var c := _tin()
		var n := maxi(1, roundi(wide / 0.75))
		for q in n:
			var u0 := float(q) / n
			var u1 := float(q + 1) / n
			var o := out * (0.004 * (q % 2)) + up
			quad(point.call(u0, 0) + o, point.call(u1, 0) + o, point.call(u1, 1) + o, point.call(u0, 1) + o, out, _tone(c, 0.05), Vector2(u0 * wide, 0), Vector2(u1 * wide, 0), Vector2(u1 * wide, deep), Vector2(u0 * wide, deep))
	else:
		var c := _aged(Color([Color(0.46, 0.34, 0.24), Color(0.36, 0.30, 0.26), Color(0.52, 0.40, 0.28)][hash([h.seed, "roof"]) % 3], K.OLD_WOOD / 255.0))
		var rows := maxi(3, roundi(deep / 0.2))
		for r in rows:
			var v0 := float(r) / rows
			var v1 := minf(float(r + 1.25) / rows, 1.0)
			var span := lerpf(wide, (p[2] as Vector3).distance_to(p[3]), v0)
			var n := maxi(1, roundi(span / 0.26))
			var slip := rng.randf_range(-0.3, 0.3) / n if n > 2 else 0.0
			for q in n:
				var u0 := 0.0 if q == 0 else float(q) / n + slip
				var u1 := 1.0 if q == n - 1 else float(q + 1) / n + slip
				var e := (1.0 - 0.012 / maxf(span / n, 0.05)) * (u1 - u0) + u0
				var drop := rng.randf_range(-0.012, 0.012) / deep if r > 0 else 0.0
				var tone := _tone(c, 0.2)
				var lift := out * 0.028
				var a: Vector3 = point.call(u0, v0 + drop) + up + lift
				var b: Vector3 = point.call(e, v0 + drop) + up + lift
				quad(a, b, point.call(e, v1) + up * 0.4, point.call(u0, v1) + up * 0.4, out, tone, Vector2(0, u0 * wide), Vector2(0, e * wide), Vector2(0.25, e * wide), Vector2(0.25, u0 * wide))
				quad(a, b, b - lift, a - lift, -((p[3] as Vector3) - p[0]).normalized(), _shade(tone, 0.6), Vector2(0, 0), Vector2(0, 0.2), Vector2(0.03, 0.2), Vector2(0.03, 0))
	# The boards at the edges.
	for e: Array in [[0, 1], [1, 2], [3, 0]]:
		if (p[e[0]] as Vector3).distance_to(p[e[1]]) > 0.1:
			_beam(p[e[0]] + up * 0.3, p[e[1]] + up * 0.3, 0.025, 0.09, _tone(_trim))


## A tarpaulin over poles, sagging in the middle.
func _tarp(r: Rect2, y: float) -> void:
	var c := Color([Color(0.16, 0.32, 0.56), Color(0.24, 0.34, 0.24), Color(0.42, 0.36, 0.26)][rng.randi() % 3], K.PLASTIC / 255.0)
	var n := 6
	var high := func(u: float, v: float) -> Vector3:
		var sag := 0.30 * sin(PI * u) * sin(PI * v)
		var ridge := 0.35 * (1.0 - absf(v * 2.0 - 1.0)) if h.age < 0.5 else 0.0
		return Vector3(lerpf(r.position.x, r.end.x, u), y - sag + ridge + 0.05 * sin(u * 9.0) * sin(v * 7.0), lerpf(r.position.y, r.end.y, v))
	for i in n:
		for j in n:
			var q := []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				q.append(high.call(float(i + o.x) / n, float(j + o.y) / n))
			var up := ((q[3] - q[0]) as Vector3).cross(q[1] - q[0]).normalized()
			quad(q[0], q[1], q[2], q[3], up, _tone(c, 0.04), Vector2(q[0].x, q[0].z), Vector2(q[1].x, q[1].z), Vector2(q[2].x, q[2].z), Vector2(q[3].x, q[3].z))
	for p: Vector2 in TreeHouses._outline(r.grow(-0.05)):
		rod(Vector3(p.x, f, p.y), Vector3(p.x, y + 0.04, p.y), 0.028, _tone(_wood), 6)


# ------------------------------------------------------------------ railings

func _railing() -> void:
	if h.rails == "none":
		return
	var d: Rect2 = h.deck if not h.has("porch") else h.porch
	var ring := TreeHouses._outline(d)
	var l: Dictionary = h.ladder
	for q in 4:
		if h.has("porch") and q == 2:
			continue
		var a := ring[q]
		var b := ring[(q + 1) % 4]
		var long := a.distance_to(b)
		var way := (b - a) / long
		var free := [[0.0, long]]
		if q == 0 and l.type != "trunk":
			var x := (Vector2(l.x, a.y) - a).dot(way)
			free = InteriorBuilder._cut(free, x - GAP, x + GAP)
		if h.slide != 0 and q == (1 if h.slide > 0 else 3):
			var z := (Vector2(a.x, TreeHouses.slide_z(h)) - a).dot(way)
			free = InteriorBuilder._cut(free, z - 0.38, z + 0.38)
		if h.has("cabin") and not h.has("porch"):
			# Its walls stand at the edge.
			for w: Dictionary in h.walls:
				if absf(((w.a as Vector2) - a).cross(way)) < 0.1 and absf(((w.b as Vector2) - a).cross(way)) < 0.1:
					var u := ((w.a as Vector2) - a).dot(way)
					var v := ((w.b as Vector2) - a).dot(way)
					free = InteriorBuilder._cut(free, minf(u, v), maxf(u, v))
		for iv: Array in free:
			if iv[1] - iv[0] < 0.10:
				continue
			_at_wall(a, b, func(): _rail(iv[0], iv[1]))


## A stretch of it, in the space of a wall.
func _rail(x0: float, x1: float) -> void:
	var c := _wood
	var z := -0.05
	var long := x1 - x0
	bump(x0, x1, 0.0, RAIL, z - 0.03, z + 0.03)
	var style: String = h.rails
	if style == "wall":
		# The wall of a fort.
		var n := maxi(1, roundi(long / 0.145))
		for q in n:
			var a := x0 + long * q / n
			var b := x0 + long * (q + 1) / n - 0.005
			var high := RAIL + (0.24 if (q / 2) % 2 == 0 else 0.0) + rng.randf_range(-0.01, 0.01)
			box(a, b, -0.14, high, z - 0.015, z + 0.015, _tone(_paint), ALL & ~BOTTOM, true)
		box(x0, x1, 0.55, 0.64, z - 0.05, z - 0.015, _shade(c, 0.85))
		return
	if style == "branches":
		c = Color(0.38, 0.30, 0.23, K.BARN / 255.0)
	for x: float in [x0 + 0.045, x1 - 0.045]:
		if style == "branches":
			rod(Vector3(x, -0.12, z), Vector3(x + rng.randf_range(-0.02, 0.02), RAIL + 0.08, z), 0.035, c, 6)
		else:
			box(x - 0.045, x + 0.045, -0.14, RAIL + (0.05 if style == "rope" else 0.0), z - 0.045, z + 0.045, _tone(c), ALL & ~BOTTOM, true)
	match style:
		"rope":
			var rope := Color(0.66, 0.56, 0.38, K.CLOTH / 255.0)
			for y: float in [0.48, 0.90]:
				var last := Vector3(x0, y, z)
				for q in range(1, 7):
					var u := q / 6.0
					var next := Vector3(lerpf(x0, x1, u), y - 0.05 * long * 4.0 * u * (1.0 - u) * 0.6, z)
					rod(last, next, 0.014, rope, 5)
					last = next
		"branches":
			rod(Vector3(x0, RAIL - 0.02, z), Vector3(x1, RAIL + 0.01, z), 0.032, c, 6)
			rod(Vector3(x0, 0.14, z), Vector3(x1, 0.12, z), 0.026, c, 6)
			var n := maxi(1, roundi(long / 0.2))
			for q in n:
				var x := x0 + long * (q + 0.5) / n
				rod(Vector3(x + rng.randf_range(-0.05, 0.05), 0.12, z), Vector3(x + rng.randf_range(-0.05, 0.05), RAIL, z), rng.randf_range(0.011, 0.018), _tone(c), 5)
		"planks":
			for y: float in [0.22, 0.50, 0.78]:
				box(x0, x1, y, y + 0.11, z + 0.045, z + 0.068, _tone(c), ALL)
			box(x0, x1, RAIL - 0.02, RAIL + 0.02, z - 0.07, z + 0.07, _tone(c), ALL)
		"cross":
			var n := maxi(1, roundi(long / 0.95))
			for q in n:
				var a := x0 + long * q / n + 0.02
				var b := x0 + long * (q + 1) / n - 0.02
				_beam(Vector3(a, 0.12, z), Vector3(b, RAIL - 0.06, z), 0.03, 0.055, _tone(c))
				_beam(Vector3(a, RAIL - 0.06, z), Vector3(b, 0.12, z), 0.028, 0.055, _tone(c))
				if q > 0:
					box(a - 0.05, a + 0.01, 0.0, RAIL, z - 0.03, z + 0.03, _tone(c), SIDES, true)
			for y: float in [0.08, RAIL - 0.05]:
				box(x0, x1, y, y + 0.045, z - 0.035, z + 0.035, _tone(c), ALL)
			box(x0, x1, RAIL - 0.01, RAIL + 0.025, z - 0.07, z + 0.07, _tone(c), ALL)
		_:
			for y: float in [0.09, RAIL - 0.06]:
				box(x0, x1, y, y + 0.05, z - 0.02, z + 0.02, _tone(c), ALL)
			box(x0, x1, RAIL - 0.01, RAIL + 0.025, z - 0.07, z + 0.07, _tone(c), ALL)
			detail(false)
			var n := maxi(1, roundi(long / 0.125))
			for q in n:
				if h.age > 0.6 and rng.randf() < 0.12:
					continue
				var x := x0 + long * (q + 0.5) / n
				box(x - 0.017, x + 0.017, 0.12, RAIL - 0.05, z - 0.017, z + 0.017, _tone(c), SIDES, true)


# ------------------------------------------------------------------ up and down

func _way_up() -> void:
	var l: Dictionary = h.ladder
	var type: String = l.type
	if type == "stairs":
		_stairs()
		return
	var trunk := type == "trunk"
	var z: float = l.z + (0.0 if trunk else 0.10)
	var hang := z + RoofAccess.HANG
	var low := _ground(Vector2(l.x, hang))
	var n := maxi(3, roundi((f - low) / RUNG))
	var step := (f - low) / n
	var c := _wood
	var x: float = l.x
	# As RoofAccess describes ladders, in the tile.
	var out := _tile_place(Vector2(x, 0.0)) - _tile_place(Vector2(x, 1.0))
	var land := Vector2(x, h.hatch.end.y + 0.42) if trunk else Vector2(x, l.z - TreeHouses.LAND)
	var there := _tile_place(land)
	h["way"] = {"p": _tile_place(Vector2(x, z)), "in": out.normalized(), "off": 0.1, "body": _tile_place(Vector2(x, hang)), "low": h.y + low, "top": h.y + f + 0.06, "rail": h.y + f,
		"land": Vector3(there.x, h.y + f + 0.02, there.y), "hatch": trunk, "ceiling": h.y + f - 0.2, "tint": Color.WHITE, "bi": -1, "rung": step, "first": h.y + low + step * 0.5}
	if trunk:
		# Boards nailed to the trunk, two more over the floor to hold on to.
		for q in n + 3:
			var y := low + step * (q + 0.5)
			var e := _trunk_at(y)
			var wide := rng.randf_range(0.40, 0.52)
			var front_: float = maxf(e[0].z + float(e[1]) + 0.004, z - 0.03)
			inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3(x + rng.randf_range(-0.02, 0.02), y, front_)), func():
				box(-wide * 0.5, wide * 0.5, -0.045, 0.045, -0.05, 0.028, _tone(c, 0.2), ALL))
		_lid()
		return
	if type == "rope":
		var rope := Color(0.68, 0.58, 0.40, K.CLOTH / 255.0)
		for s: float in [-0.19, 0.19]:
			rod(Vector3(x + s, f + 0.01, l.z - 0.25), Vector3(x + s, f + 0.02, z), 0.013, rope, 5)
			rod(Vector3(x + s, f + 0.02, z), Vector3(x + s, low + 0.12, z), 0.013, rope, 5)
		for q in n:
			var y := low + step * (q + 0.5)
			rod(Vector3(x - 0.23, y, z), Vector3(x + 0.23, y, z), 0.019, _tone(c), 6)
	else:
		for s: float in [-0.23, 0.23]:
			_beam(Vector3(x + s, low - 0.12, z), Vector3(x + s, f + 0.86, z), 0.045, 0.075, _tone(c))
			_beam(Vector3(x + s, f - 0.10, z), Vector3(x + s, f - 0.10, l.z - 0.02), 0.05, 0.10, _tone(c))
		for q in n:
			var y := low + step * (q + 0.5)
			if h.kind in ["blind", "lookout"]:
				rod(Vector3(x - 0.23, y, z), Vector3(x + 0.23, y, z), 0.02, _tone(c), 6)
			else:
				box(x - 0.25, x + 0.25, y - 0.038, y + 0.038, z + 0.036, z + 0.060, _tone(c), ALL)


## The hatch opens by itself for whoever climbs (Ladders).
func _lid() -> void:
	var r: Rect2 = h.hatch
	var way := -1.0 if h.deck.get_center().x > 0.0 else 1.0          # to the side with less room
	var keep := [main, at]
	main = Buf.new()
	_b = main
	at = Transform3D.IDENTITY
	var wide := r.size.x
	var n := 6
	for q in n:
		var z0 := r.position.y + r.size.y * q / n
		box(minf(0.0, -way * wide), maxf(0.0, -way * wide), 0.0, 0.03, z0, z0 + r.size.y / n - 0.006, _tone(_paint), ALL)
	for x: float in [0.18, 0.68]:
		box(-way * wide * x - 0.045, -way * wide * x + 0.045, -0.03, 0.0, r.position.y + 0.04, r.end.y - 0.04, _shade(_wood, 0.8), ALL)
	bar([Vector3(-way * wide * 0.86, 0.03, r.get_center().y - 0.07), Vector3(-way * wide * 0.86, 0.055, r.get_center().y - 0.05), Vector3(-way * wide * 0.86, 0.055, r.get_center().y + 0.05),
		Vector3(-way * wide * 0.86, 0.03, r.get_center().y + 0.07)], 0.009, Color(0.2, 0.2, 0.2, K.STEEL / 255.0), 5)
	# (Its hinge is at the side.)
	h["lid"] = {"mesh": main.mesh(), "at": Vector3(r.get_center().x + way * wide * 0.5, f - 0.012, 0.0), "way": way}
	main = keep[0]
	_b = main
	at = keep[1]


func _stairs() -> void:
	var x: float = h.ladder.x
	var z0: float = h.ladder.z
	var far := f * FLIGHT
	var low := _ground(Vector2(x, z0 + far))
	var n := roundi((f - low) / 0.2)
	var rise := (f - low) / n
	var run := far / n
	for q in range(1, n):
		var y := f - rise * q
		var z := z0 + run * (q - 1)
		box(x - 0.42, x + 0.42, y - 0.035, y, z, z + run + 0.03, _tone(_wood), ALL)
	for s: float in [-0.44, 0.44]:
		_beam(Vector3(x + s, f - 0.14, z0), Vector3(x + s, low - 0.05, z0 + far), 0.045, 0.22, _tone(_wood))
	var a := Vector3(x, f + 0.008, z0)          # (over the edge of the floor, or that would be a step)
	var b := Vector3(x, low, z0 + far)
	var w := Vector3(0.44, 0, 0)
	for p: Vector3 in [a - w, a + w, b + w, a - w, b + w, b - w]:
		solid.append(home * p)
	_keep("boards")
	# A handrail on both sides.
	for s: float in [-0.44, 0.44]:
		var o := Vector3(s, 0, 0)
		_beam(a + o + Vector3.UP * RAIL, b + o + Vector3.UP * RAIL, 0.06, 0.05, _tone(_wood))
		for u: float in [0.02, 0.36, 0.70, 0.99]:
			var p := (a + o).lerp(b + o, u)
			_beam(p - Vector3.UP * 0.15, p + Vector3.UP * RAIL, 0.05, 0.05, _tone(_wood))
		for p: Vector3 in [a + o, b + o, b + o + Vector3.UP * RAIL, a + o, b + o + Vector3.UP * RAIL, a + o + Vector3.UP * RAIL]:
			solid.append(home * p)
	_keep("rails")
	roots.append(_tile_place(Vector2(x, z0 + far)))


func _slide() -> void:
	var s := float(h.slide)
	var x0: float = h.deck.end.x if s > 0.0 else h.deck.position.x
	var z := TreeHouses.slide_z(h)
	var c := Color(PLASTIC_BRIGHT[rng.randi() % 4], K.PLASTIC / 255.0)
	var long := f * SLIDE
	var low := _ground(Vector2(x0 + s * long, z))
	# From the top: a lip, straight down, and flat at the end.
	var line := []
	for e: Array in [[-0.05, f + 0.01], [0.12, f - 0.02], [0.30, f - 0.14]]:
		line.append(Vector2(e[0], e[1]))
	line.append_array([Vector2(long - 0.55, low + 0.44), Vector2(long - 0.25, low + 0.27), Vector2(long + 0.35, low + 0.20)])
	for q in line.size() - 1:
		var a: Vector2 = line[q]
		var b: Vector2 = line[q + 1]
		var n := Vector3(-(b.y - a.y) * s, (b.x - a.x), 0).normalized()
		var pa := Vector3(x0 + s * a.x, a.y, z)
		var pb := Vector3(x0 + s * b.x, b.y, z)
		var w := Vector3(0, 0, 0.25)
		quad(pa - w, pb - w, pb + w, pa + w, n, c, Vector2(a.x, 0), Vector2(b.x, 0), Vector2(b.x, 0.5), Vector2(a.x, 0.5))
		quad(pa - w - n * 0.02, pb - w - n * 0.02, pb + w - n * 0.02, pa + w - n * 0.02, -n, _shade(c, 0.6), Vector2(a.x, 0), Vector2(b.x, 0), Vector2(b.x, 0.5), Vector2(a.x, 0.5))
		for k: float in [-0.27, 0.27]:
			_beam(pa + Vector3(0, 0.07, k), pb + Vector3(0, 0.07, k), 0.04, 0.19, c)
		var wide := Vector3(0, 0, 0.36)
		for p: Vector3 in [pa - wide, pb - wide, pb + wide, pa - wide, pb + wide, pa + wide]:
			solid.append(home * p)
	for k: float in [-0.24, 0.24]:
		var o: Vector2 = (line[2] as Vector2).lerp(line[3], 0.62)
		var g := _ground(Vector2(x0 + s * o.x, z + k))
		_beam(Vector3(x0 + s * o.x, g - 0.2, z + k), Vector3(x0 + s * o.x, o.y - 0.02, z + k), 0.07, 0.07, _tone(_wood))


# ------------------------------------------------------------------ what children and others left

## A tire or a board on ropes, from a limb.
func _swing() -> void:
	var from: Vector3 = h.swing[0]
	var r: float = h.swing[1]
	var g := _ground(Vector2(from.x, from.z))
	var rope := Color(0.64, 0.55, 0.38, K.CLOTH / 255.0)
	if rng.randf() < 0.65:
		var mid := Vector3(from.x, g + 0.78, from.z)
		rod(from + Vector3.UP * r, mid + Vector3.UP * 0.30, 0.014, rope, 5)
		var turn := rng.randf() * PI
		inside(Transform3D(Basis(Vector3.UP, turn), mid), func(): _tire(0.24, 0.10))
	else:
		for s: float in [-0.24, 0.24]:
			rod(from + Vector3(s, r * 0.5, 0), Vector3(from.x + s, g + 0.48, from.z), 0.011, rope, 5)
		box(from.x - 0.29, from.x + 0.29, g + 0.45, g + 0.48, from.z - 0.10, from.z + 0.10, _tone(_wood), ALL)


## A tire, standing.
func _tire(big: float, small: float) -> void:
	var c := Color(0.13, 0.13, 0.14, K.PEBBLED / 255.0)
	var n := 16
	var k := 7
	for q in n:
		for e in k:
			var p := []
			var out := []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := TAU * (q + o.x) / n
				var b := TAU * (e + o.y) / k
				var way := Vector3(cos(a), sin(a), 0)
				var side := way * cos(b) + Vector3(0, 0, sin(b))
				p.append(way * big + side * small)
				out.append(side)
			var i := _b.v.size()
			for m in 4:
				_vert(p[m], out[m], c, Vector2((q + (1 if m in [1, 2] else 0)) * 0.1, (e + (1 if m > 1 else 0)) * 0.09))
			_b.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3] if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(out[0]) < 0.0 else [i, i + 2, i + 1, i, i + 3, i + 2])


func _things() -> void:
	var ruin: bool = h.age > 0.95
	var kids: bool = not h.woods and not ruin
	var ring: PackedVector2Array = h.poly
	if h.has("cabin") and not h.has("porch"):
		ring = TreeHouses._outline(h.cabin)
	var room := PackedVector2Array()
	for p in ring:
		room.append(p + (_middle(ring) - p).normalized() * 0.16)
	# Not in the way: the trunk, the door, where one climbs up.
	var taken: Array = [Rect2(Vector2.ZERO, Vector2.ZERO).grow(float(h.r) + 0.08)]
	if h.has("way"):
		var land: Vector3 = home.affine_inverse() * (h.way.land as Vector3)
		taken.append(Rect2(Vector2(land.x, land.z), Vector2.ZERO).grow(0.50))
	if h.has("hatch"):
		taken.append((h.hatch as Rect2).grow(0.06))
	for w: Dictionary in h.walls:
		for o: Dictionary in w.holes:
			if o.door:
				var way: Vector2 = ((w.b as Vector2) - (w.a as Vector2)).normalized()
				var c: Vector2 = (w.a as Vector2) + way * (float(o.t0) + float(o.t1)) * 0.5 + Vector2(way.y, -way.x) * 0.45
				taken.append(Rect2(c, Vector2.ZERO).grow(0.55))
	var list: Array = (FOR_KIDS if kids else FOR_HUNTERS if h.kind == "blind" else FOR_HIDING).duplicate()
	var many: int = {"club": 3, "lookout": 4, "round": 3, "shack": 3, "fort": 2, "nest": 1, "ruin": 1, "blind": 2}[h.kind]
	if (h.woods and h.kind in ["lookout", "shack"]) or (kids and h.kind in ["club", "round"] and rng.randf() < 0.4):
		_place(room, taken, Vector2(1.86, 0.74), func(): _sleeping_bag(1.86))
	for _n in many:
		var d := FurnitureCatalog.design(list.pop_at(rng.randi() % list.size()))
		var size := FurnitureCatalog.size(rng, d)
		var look := FurnitureCatalog.look(rng, d, String(FurnitureStyles.pick(rng, FurnitureStyles.HOUSEHOLDS)))
		var seed_ := rng.randi()
		_place(room, taken, Vector2(size.x, size.z), func():
			var state := rng.state
			var s := rng.seed
			make(d, size, look, at, seed_)
			rng.seed = s
			rng.state = state
			shift = Vector2.ZERO)
	if h.kind == "blind" or (kids and rng.randf() < 0.5):
		_place(room, taken, Vector2(0.36, 0.36), func(): _stool())
	if kids or h.woods and h.kind != "blind" and rng.randf() < 0.5:
		_place(room, taken, Vector2(0.34, 0.28), func(): _papers())
	_keep("solid")
	if not h.walls.is_empty() and not ruin:
		for _n in 2:
			_pin_up(kids)
	if kids and h.kind in ["fort", "nest"] or kids and rng.randf() < 0.3:
		_flag()
	if not ruin and rng.randf() < (0.75 if kids else 0.35) and h.kind != "blind":
		_sign(kids)
	if h.has("cabin") and h.kind != "blind" and not ruin:
		_lantern()


static func _middle(ring: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in ring:
		c += p
	return c / ring.size()


## Puts something `size` large with its back to the edge of the room, if there is room for it.
func _place(room: PackedVector2Array, taken: Array, size: Vector2, draw: Callable) -> bool:
	for _try in 24:
		var q := rng.randi() % room.size()
		var a := room[q]
		var b := room[(q + 1) % room.size()]
		var long := a.distance_to(b)
		if long < size.x + 0.02:
			continue
		var way := (b - a) / long
		var into := Vector2(way.y, -way.x)
		var u := rng.randf_range(0.01, long - size.x - 0.01)
		var at_: Vector2 = a + way * u
		var box_ := Rect2(at_, Vector2.ZERO)
		var fits := true
		for i in 4:
			for j in 4:
				var p := at_ + way * size.x * (i / 3.0) + into * (size.y * (j / 3.0) + 0.005)
				box_ = box_.expand(p)
				fits = fits and Geometry2D.is_point_in_polygon(p, room) and not taken.any(func(r): return (r as Rect2).has_point(p))
		if not fits:
			continue
		taken.append(box_.grow(0.03))
		# The left back corner of somebody who stands in front of it.
		var corner := at_ + way * size.x
		inside(Transform3D(Basis(Vector3(-way.x, 0, -way.y), Vector3.UP, Vector3(into.x, 0, into.y)), Vector3(corner.x, f + 0.002, corner.y)), draw)
		return true
	return false


func _sleeping_bag(long: float) -> void:
	var c := Color(FABRIC_COLOURS[rng.randi() % FABRIC_COLOURS.size()], (K.QUILT if rng.randf() < 0.5 else K.PLAID) / 255.0)
	soft(0.0, long - 0.30, 0.0, 0.09, 0.02, 0.70, 0.04, c)
	soft(long - 0.55, long - 0.28, 0.07, 0.13, 0.02, 0.70, 0.03, _shade(c, 1.25))
	soft(long - 0.38, long - 0.02, 0.02, 0.13, 0.12, 0.60, 0.05, Color(0.80, 0.78, 0.72, K.CLOTH / 255.0))
	shade(0.0, long, 0.0, 0.72, 0.5, 0.07)


func _stool() -> void:
	var c := _tone(_wood)
	if rng.randf() < 0.5:
		turned(0.18, 0.18, [Vector2(0.17, 0.0), Vector2(0.165, 0.40), Vector2(0.0, 0.40)], 10, Color(0.42, 0.33, 0.25, K.BARN / 255.0))        # a piece of a trunk
		flat(0.05, 0.31, 0.05, 0.31, 0.402, Color(0.74, 0.60, 0.42, K.PINE / 255.0))
	else:
		for p: Vector2 in [Vector2(0.05, 0.05), Vector2(0.31, 0.05), Vector2(0.05, 0.31), Vector2(0.31, 0.31)]:
			box(p.x - 0.02, p.x + 0.02, 0, 0.40, p.y - 0.02, p.y + 0.02, _shade(c, 0.9), SIDES, true)
		soft(0, 0.36, 0.40, 0.44, 0, 0.36, 0.01, c)
	bump(0.02, 0.34, 0, 0.42, 0.02, 0.34)
	shade(0, 0.36, 0, 0.36)


## Comics and magazines on the floor.
func _papers() -> void:
	detail(true)
	for q in 3:
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)), Vector3(0.03 + 0.05 * q, 0.004 + 0.008 * q, 0.03)), func():
			box(0, 0.19, 0, 0.007, 0, 0.26, Color(0.85, 0.84, 0.80, K.PAPER_EDGES / 255.0), SIDES)
			print_top(0, 0.19, 0, 0.26, 0.0075, Color(0.5, 0.5, 0.5, K.MAGAZINES / 255.0)))
	detail(false)


## Drawings, maps and calendars on the walls inside.
func _pin_up(kids: bool) -> void:
	var w: Dictionary = h.walls[rng.randi() % h.walls.size()]
	var long: float = (w.a as Vector2).distance_to(w.b)
	var wide := rng.randf_range(0.30, 0.44)
	var u := rng.randf_range(0.2, maxf(long - wide - 0.2, 0.21))
	for o: Dictionary in w.holes:
		if u < o.t1 + 0.12 and u + wide > o.t0 - 0.12:
			return
	if (w.a as Vector2).lerp(w.b, (u + wide * 0.5) / long).length() < float(h.r) + 0.45 or u + wide > long:
		return
	var skin: int = [K.DRAWING, K.DRAWING, K.MAP, K.BLUEPRINT][rng.randi() % 4] if kids else [K.MAP, K.CALENDAR, K.LANDSCAPE][rng.randi() % 3]
	var y := rng.randf_range(1.15, 1.35)
	detail(true)
	_at_wall(w.a, w.b, func():
		inside(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3(u + wide, y, -THICK - 0.076 if h.walls_of != "logs" else -0.105)), func():
			print_front(0, wide, 0, wide * 0.8, 0, Color(0.46, 0.46, 0.46, skin / 255.0))))
	detail(false)


func _flag() -> void:
	var ring := TreeHouses._outline((h.deck as Rect2).grow(-0.07))
	var p := ring[2]
	if p.length() < float(h.r) + 0.3:
		p = ring[3]
	var top := f + float(h.high) + 0.9 + float(h.roof.rise)
	rod(Vector3(p.x, f, p.y), Vector3(p.x, top, p.y), 0.02, _tone(_wood), 6)
	var c := Color([Color(0.10, 0.10, 0.11), Color(0.62, 0.12, 0.10), Color(0.12, 0.26, 0.52)][rng.randi() % 3], K.CLOTH / 255.0)
	var n := 7
	for q in n:
		var a := float(q) / n
		var b := float(q + 1) / n
		var za := 0.05 * sin(a * 7.0) * a * 1.4
		var zb := 0.05 * sin(b * 7.0) * b * 1.4
		quad(Vector3(p.x + a * 0.62, top - 0.44 - a * 0.05, p.y + za), Vector3(p.x + b * 0.62, top - 0.44 - b * 0.05, p.y + zb), Vector3(p.x + b * 0.62, top - 0.03 - b * 0.05, p.y + zb), Vector3(p.x + a * 0.62, top - 0.03 - a * 0.05, p.y + za),
			Vector3.BACK, c, Vector2(a * 0.62, 0), Vector2(b * 0.62, 0), Vector2(b * 0.62, 0.41), Vector2(a * 0.62, 0.41))


## A board with something painted on it: beside the door, or on the railing or the edge of the floor.
func _sign(kids: bool) -> void:
	var text: String = SIGNS[rng.randi() % SIGNS.size()] if kids else SIGNS_WOODS[rng.randi() % SIGNS_WOODS.size()]
	var size := 26
	var wide := text.length() * size * 0.00635 * 0.66 + 0.10
	var tall := 0.23
	var p := Vector3.ZERO
	var front_: float = h.deck.end.y
	if h.walls.is_empty() or h.ladder.type == "trunk":
		p = Vector3(h.deck.get_center().x, f + (0.30 if h.rails == "wall" else 0.45), front_ + (0.0 if h.rails == "wall" else 0.03))
		if h.has("cabin"):
			p = Vector3(h.deck.get_center().x, f + 0.42, front_ + 0.03)
	else:
		# Over the door.
		var w: Dictionary = h.walls[0]
		for o: Dictionary in w.holes:
			if o.door:
				var m := (w.a as Vector2).lerp(w.b, (float(o.t0) + float(o.t1)) * 0.5 / (w.a as Vector2).distance_to(w.b))
				p = Vector3(m.x, f + TreeHouses.DOOR_HIGH + 0.24, m.y + 0.055)
	if p == Vector3.ZERO:
		return
	var c := _aged(Color(0.78, 0.74, 0.64, K.CHIPPED / 255.0)) if rng.randf() < 0.5 else _tone(_wood)
	inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), p), func():
		box(-wide * 0.5, wide * 0.5, -tall * 0.5, tall * 0.5, 0, 0.022, c, ALL)
		signs.append({"text": text, "size": size, "color": Color(0.55, 0.08, 0.06) if rng.randf() < 0.5 else Color(0.08, 0.08, 0.09), "at": at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.027))}))


## An old camping lantern on a hook under the roof.
func _lantern() -> void:
	var c: Rect2 = h.cabin
	var m := c.get_center()
	if m.length() < float(h.r) + 0.5:
		m += Vector2(0.0, float(h.r) + 0.55)
	var y := f + TreeHouses.under_roof(h, m) - 0.02
	detail(true)
	inside(Transform3D(Basis.IDENTITY, Vector3(m.x, y - 0.42, m.y)), func():
		var iron := Color(0.30, 0.34, 0.24, K.ENAMEL / 255.0)
		rod(Vector3(0, 0.26, 0), Vector3(0, 0.42, 0), 0.004, Color(0.3, 0.3, 0.3, K.STEEL / 255.0), 4)
		turned(0, 0, [Vector2(0.065, 0.0), Vector2(0.065, 0.05), Vector2(0.035, 0.06)], 8, iron)
		turned(0, 0, [Vector2(0.045, 0.06), Vector2(0.050, 0.11), Vector2(0.045, 0.17)], 8, Color(0.75, 0.74, 0.62, K.PLASTIC / 255.0))
		turned(0, 0, [Vector2(0.07, 0.17), Vector2(0.05, 0.21), Vector2(0.015, 0.25), Vector2(0.0, 0.26)], 8, iron))
	detail(false)
