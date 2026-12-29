class_name LighthouseKit
extends CampHuts
## Builds a lighthouse from what data/lighthouses.json says about it (tools/lighthouse_facts.py explains the words): the tower with
## its winding stairs, the lantern with the lens and the gallery round it, what it stands on in the water. LighthouseHomes adds
## the keepers' houses. Lighthouses puts them on the map.
##
## In a light's own space the tower stands at (0, 0), its front looks along z, y = 0 is the ground (or the top of what stands
## in the water). The walls of a tower are flat sides ("facets"), counted against the clock from the front: facet k faces PI/2 + k * TAU / n,
## measured from x towards z. Safe on a worker thread.

const FLOOR := 0.24                      ## the floors lie so high over the ground
const LANTERN := 2.10                    ## how high the lantern's walls are
const HEAD := 1.25                       ## its roof with the ball on it
const WATCH := 2.55                      ## the stairs end so far under the lantern: a ladder leads on
const PITCH := 2.50                      ## winding stairs climb at least so much in one turn: room for a head below
const RAIL := 1.05
const RUNG := 0.30
const COLORS := {
	"white": Color(0.88, 0.88, 0.85, K.PAINT / 255.0), "cream": Color(0.80, 0.74, 0.60, K.PEBBLED / 255.0), "tan": Color(0.75, 0.64, 0.45, K.PEBBLED / 255.0),
	"brick": Color(0.52, 0.24, 0.18, K.PEBBLED / 255.0), "salmon": Color(0.72, 0.47, 0.36, K.PEBBLED / 255.0), "red": Color(0.66, 0.12, 0.09, K.PAINT / 255.0),
	"orange": Color(0.80, 0.30, 0.13, K.PAINT / 255.0), "darkred": Color(0.38, 0.13, 0.11, K.PLANKS / 255.0), "black": Color(0.09, 0.09, 0.10, K.PAINT / 255.0),
	"gray": Color(0.50, 0.52, 0.53, K.PAINT / 255.0), "green": Color(0.12, 0.38, 0.24, K.PAINT / 255.0), "stone": Color(0.55, 0.53, 0.50, K.GRANITE / 255.0),
	"sand": Color(0.60, 0.40, 0.30, K.GRANITE / 255.0), "granite": Color(0.52, 0.51, 0.50, K.GRANITE / 255.0), "lime": Color(0.72, 0.70, 0.64, K.GRANITE / 255.0),
	"concrete": Color(0.62, 0.61, 0.57, K.PEBBLED / 255.0), "marble": Color(0.90, 0.89, 0.86, K.MARBLE / 255.0), "bronze": Color(0.33, 0.27, 0.17, K.BRUSHED / 255.0),
	"brown": Color(0.36, 0.25, 0.17, K.PLANKS / 255.0), "shingle": Color(0.27, 0.26, 0.25, K.PLANKS / 255.0), "wood": Color(0.56, 0.52, 0.47, K.OLD_WOOD / 255.0),
	"rust": Color(0.36, 0.21, 0.14, K.RUSTY / 255.0), "ruin": Color(0.60, 0.50, 0.42, K.PEBBLED / 255.0), "yellow": Color(0.80, 0.66, 0.20, K.PAINT / 255.0)}
const STONES := ["cream", "tan", "brick", "salmon", "stone", "sand", "granite", "lime", "concrete", "marble", "ruin"]
const DECK_PAINT := Color(0.36, 0.38, 0.38, K.PAINT / 255.0)
const WHITEWASH := Color(0.80, 0.79, 0.74, K.PAINT / 255.0)
const IRONWORK := Color(0.17, 0.18, 0.19, K.STEEL / 255.0)
const TREADS := Color(0.24, 0.25, 0.26, K.TREAD / 255.0)
const BRASS := Color(0.72, 0.55, 0.24, K.BRUSHED / 255.0)
const LENS := Color(0.62, 0.80, 0.76, K.ENAMEL / 255.0)
const LAMP := Color(0.95, 0.90, 0.70, K.PLASTIC / 255.0)


## A finished lighthouse.
class Light:
	extends CampKit.Model
	var ladders := []                    ## as Ladders wants them, in the light's own space
	var lids := []                       ## of their hatches: [hinge, mesh], null where there is none
	var foot := []                       ## what it covers on the ground: [x0, x1, z0, z1], ...
	var walks := []                      ## places people come and go: Vector2
	var deck := 0.0                      ## height of the lantern's floor
	var stairs := []                     ## where the stairs of the tower run: Vector3, from the door up (for the test)


var it := {}
var out: Light
var ladders := []
var hatch_lids := []
var foot := []
var walks := []
var stairway := []
var deck_y := 0.0
var _n := 8
var _prof := PackedVector2Array()        ## (height, half its width) of the tower
var _thick := 0.2
var _openings := []                         ## of the tower: {"k", "y0", "y1", "w", "door" or "open" or neither}


static func color(name: String) -> Color:
	return COLORS.get(name, COLORS.white)


func light(d: Dictionary) -> Light:
	var other: LighthouseKit = get_script().new()
	other.plain = true
	other.it = d
	other.rng.seed = hash(d.n)
	other._build()
	it = d
	rng.seed = hash(d.n)
	_build()
	var m := Light.new()
	m.name = d.n
	m.far = other.main
	m.main = main.mesh()
	m.room = room.mesh()
	m.solid = solid
	m.shape = ConcavePolygonShape3D.new()
	m.shape.backface_collision = true
	m.shape.set_faces(solid)
	m.containers = containers
	m.doors = doors
	m.words = words
	m.ladders = ladders
	m.lids = hatch_lids
	m.foot = foot
	m.walks = walks
	m.deck = deck_y
	m.stairs = stairway
	m.box = AABB(main.v[0], Vector3.ZERO)
	for p in main.v:
		m.box = m.box.expand(p)
	return m


func _build() -> void:
	detail(false)
	if it.has("base"):
		_crib(it.base)
	if it.has("house"):
		_house(it.house, it.tower)
	if it.tower.k == "tower":
		_tower(it.tower)
	else:
		_frame(it.tower)
	if it.has("walk"):
		_catwalk(it.walk)


func _house(_h: Dictionary, _t: Dictionary) -> void:
	pass


# ------------------------------------------------------------------ flat shapes

## A flat shape (x, z) at the height `y` says (a number, or a function of a place), without the convex pieces in `gaps`.
func level_plate(shape: PackedVector2Array, gaps: Array, y: Variant, col: Color, up := true, hard := false) -> void:
	for part in minus(shape, gaps):
		var p := []
		var uvs := []
		for q in part:
			p.append(Vector3(q.x, y.call(q) if y is Callable else y, q.y))
			uvs.append(q)
		var n: Vector3 = _normal(p)
		fan(p, n if up else -n, col, uvs)
		if hard:
			firm(p)


static func _normal(p: Array) -> Vector3:
	var n := Vector3.ZERO
	for q in range(1, p.size() - 1):
		n += (p[q] - p[0]).cross(p[q + 1] - p[0])
	return (n if n.y > 0.0 else -n).normalized() if n.length() > 1e-9 else Vector3.UP


## What one bumps into: a flat shape.
func firm(p: Array) -> void:
	if plain:
		return
	for q in range(1, p.size() - 1):
		solid.append_array([at * p[0], at * p[q], at * p[q + 1]])


## A convex shape without some other convex ones, in convex pieces.
static func minus(shape: PackedVector2Array, gaps: Array) -> Array:
	var parts := [shape]
	for gap: PackedVector2Array in gaps:
		var mid := Vector2.ZERO
		for q in gap:
			mid += q / gap.size()
		var next := []
		for part: PackedVector2Array in parts:
			var rest := part
			for q in gap.size():
				var a := gap[q]
				var n := (gap[(q + 1) % gap.size()] - a).orthogonal().normalized()
				if n.dot(mid - a) > 0.0:
					n = -n
				var piece := GroundDrape._clip(rest, n, n.dot(a), -1.0)
				if _area(piece) > 0.0004:
					next.append(piece)
				rest = GroundDrape._clip(rest, n, n.dot(a), 1.0)
				if rest.size() < 3:
					break
		parts = next
	return parts


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for q in p.size():
		a += p[q].cross(p[(q + 1) % p.size()])
	return absf(a) * 0.5


static func rect(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


## The corners of something with n sides, one of them looking to the front, `r` from its middle to a side.
static func ngon(n: int, r: float, long := 1.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in n:
		p.append(Vector2.from_angle(PI * 0.5 + (k - 0.5) * TAU / n) * r / cos(PI / n) * Vector2(1.0, long))
	return p


## An upright body: its sides, from y0 to y1.
func prism(shape: PackedVector2Array, y0: float, y1: float, col: Color, hard := true, inwards := false) -> void:
	for q in shape.size():
		var a := shape[q]
		var b := shape[(q + 1) % shape.size()]
		var n := Vector3((b - a).y, 0.0, -(b - a).x).normalized()
		if n.dot(Vector3(a.x, 0, a.y)) < 0.0:
			n = -n
		if inwards:
			n = -n
		var w := a.distance_to(b)
		var p := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
		fan(p, n, col, [Vector2(q * w, y0), Vector2((q + 1) * w, y0), Vector2((q + 1) * w, y1), Vector2(q * w, y1)])
		if hard:
			firm(p)


## A railing along some points: posts, three bars, and nobody falls over it.
func railing(points: Array, col: Color, closed := false, high := RAIL) -> void:
	var many := points.size() if closed else points.size() - 1
	for q in many:
		var a: Vector3 = points[q]
		var b: Vector3 = points[(q + 1) % points.size()]
		var up := Vector3.UP * high
		firm([a, b, b + up, a + up])
		if plain:
			quad(a + up * 0.96, b + up * 0.96, b + up, a + up, Vector3(a.x + b.x, 0.0, a.z + b.z).normalized(), col, Vector2.ZERO, Vector2.ONE, Vector2.ONE, Vector2.ZERO)
			continue
		rod(a + up, b + up, 0.022, col, 5)
		for h: float in [0.36, 0.70]:
			rod(a + up * h, b + up * h, 0.012, col, 4)
		var steps := maxi(1, roundi(a.distance_to(b) / 1.3))
		for s in steps + (0 if closed else 1 if q == many - 1 else 0):
			var p := a.lerp(b, float(s) / steps)
			rod(p, p + up, 0.020, col, 5)


## A ladder at p (x, z), climbed looking along `way`, from y0 to a floor at y1. hatch: through a hole in that floor, with a lid.
func ladder(p: Vector2, way: Vector2, y0: float, y1: float, land: Vector3, hatch: bool, col := IRONWORK) -> void:
	var right := Vector3(-way.y, 0.0, way.x)
	var foot_ := Vector3(p.x, 0.0, p.y)
	detail(true)
	var over := 0.0 if hatch else 0.95
	for s: float in [-0.22, 0.22]:
		rod(foot_ + right * s + Vector3.UP * y0, foot_ + right * s + Vector3.UP * (y1 + over - 0.02), 0.022, col, 5)
	var many := maxi(1, roundi((y1 - y0) / RUNG))
	var step := (y1 - y0) / many
	for q in many:
		var y := y0 + (q + 0.5) * step
		rod(foot_ + right * -0.22 + Vector3.UP * y, foot_ + right * 0.22 + Vector3.UP * y, 0.013, col, 4)
	detail(false)
	if plain:
		return
	ladders.append({"p": p, "in": way, "off": 0.15, "body": p - way * RoofAccess.HANG, "low": y0, "top": y1 + 0.05, "rail": y1, "land": land, "hatch": false,
		"ceiling": y1 - 0.2, "tint": Color.WHITE, "bi": -1, "rung": step, "first": y0 + step * 0.5})
	if not hatch:
		hatch_lids.append(null)
		return
	# Its hinge is behind the rungs.
	var keep := _b
	var there := at
	_b = Buf.new()
	at = Transform3D.IDENTITY
	box(0.0, 0.80, -0.03, 0.012, -0.36, 0.36, TREADS)
	bar([Vector3(0.66, 0.0, -0.07), Vector3(0.66, 0.05, -0.05), Vector3(0.66, 0.05, 0.05), Vector3(0.66, 0.0, 0.07)], 0.010, BRASS, 4)
	var mesh := _b.mesh()
	_b = keep
	at = there
	var x := Vector3(-way.x, 0.0, -way.y)
	hatch_lids.append([Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(p.x + way.x * 0.07, y1, p.y + way.y * 0.07)), mesh])


## The hole for it.
static func hatch_hole(p: Vector2, way: Vector2) -> PackedVector2Array:
	var side := way.orthogonal() * 0.36
	var a := p + way * 0.07
	var b := a - way * 0.80
	return PackedVector2Array([a - side, a + side, b + side, b - side])


# ------------------------------------------------------------------ what stands in the water

func _crib(b: Dictionary) -> void:
	var n: int = b.n
	var r: float = b.r
	var col := color(b.c)
	var land: bool = b.get("land", 0)
	var long: float = b.get("long", 1.0)
	var shape := ngon(n, r, long)
	if b.get("prow", 0):
		# A bow against the waves.
		shape = PackedVector2Array([Vector2(-r, -r * long), Vector2(r, -r * long), Vector2(r, r * long), Vector2(0.0, r * (long + 0.75)), Vector2(-r, r * long)])
	var deep := -1.4 if land else -float(b.h) - 7.5
	level_plate(shape, [], 0.0, _dim(CEMENT, 1.05) if b.c != "marble" else col, true, true)
	prism(shape, deep, 0.0, col)
	var x := r + 0.1
	var z := r * long + 0.1
	foot.append([-x, x, -z, z])
	if b.has("waist"):
		prism(ngon(n, r + 0.04, long), -float(b.h) * 0.55, -0.5, color(b.waist), false)
	if not land:
		# Its edge, darker where the water washes over it.
		prism(ngon(n, r + 0.02, long) if not b.has("prow") else shape, -float(b.h) - 1.0, -float(b.h) + 0.6, _dim(col, 0.62), false)
	if land and float(b.h) > 0.0:
		turn(0.0, 0.0, r * long, 0.0, func(): _steps(-0.8, 0.8, 0.0, float(b.h), 0.0, col))
		turn(0.0, 0.0, -r * long, 180.0, func(): _steps(-0.8, 0.8, 0.0, float(b.h), 0.0, col))
		walks.append_array([Vector2(0.0, r * long + 0.8), Vector2(0.0, -r * long - 0.8)])
		return
	if b.get("pier", 0):
		walks.append_array([Vector2(0.0, r * long - 0.4), Vector2(0.0, 0.4 - r * long)])
		return                     # one comes on foot (Piers)
	# Ladders down to the water on two sides, and a rail round the rest.
	var gap := 0.42
	var front := shape[2].x if b.has("prow") else 0.0
	for s: float in [1.0, -1.0]:
		var way := Vector2(0.0, -s)
		var p := Vector2(0.0, s * (r * long + 0.12))
		if b.has("prow") and s > 0.0:
			# (Not over the bow: beside it.)
			way = Vector2(-1.0, 0.0)
			p = Vector2(front + 0.12, r * long * 0.55)
		var land_ := Vector3(p.x + way.x * 0.85, 0.02, p.y + way.y * 0.85)
		ladder(p, way, -float(b.h) - 0.5, 0.0, land_, false, _dim(GALVANIZED, 0.8))
		walks.append(p - way)
	if r < 2.9 and it.get("house") == null:
		return
	var col2 := GALVANIZED
	for q in shape.size():
		var a := shape[q] * (1.0 - 0.12 / r)
		var c := shape[(q + 1) % shape.size()] * (1.0 - 0.12 / r)
		var cuts := [0.0, 1.0]
		for l: Dictionary in (ladders if not plain else []):
			var t: float = (l.p - a).dot(c - a) / (c - a).length_squared()
			if t > 0.0 and t < 1.0 and (l.p as Vector2).distance_to(a.lerp(c, t)) < 0.5:
				var w := gap / a.distance_to(c)
				cuts = [0.0, t - w, t + w, 1.0]
		for e in range(0, cuts.size(), 2):
			if cuts[e + 1] > cuts[e]:
				var from := a.lerp(c, cuts[e])
				var to := a.lerp(c, cuts[e + 1])
				railing([Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y)], col2)


## Steps down from `high` over a ground `drop` under y = 0.
func _steps(x0: float, x1: float, high: float, drop: float, z0: float, c: Color) -> void:
	if high + drop < 0.05:
		return
	inside(Transform3D(Basis.IDENTITY, Vector3(0.0, -drop, 0.0)), func(): stairs(x0, x1, high + drop, z0, c, 0.30))


# ------------------------------------------------------------------ the tower

func rad(y: float) -> float:
	for q in range(1, _prof.size()):
		if y <= _prof[q].x:
			return lerpf(_prof[q - 1].y, _prof[q].y, clampf(inverse_lerp(_prof[q - 1].x, _prof[q].x, y), 0.0, 1.0))
	return _prof[-1].y


func rin(y: float) -> float:
	return rad(y) - _thick


static func way_of(k: float, n: int) -> Vector2:
	return Vector2.from_angle(PI * 0.5 + k * TAU / n)


## From the middle to the inside of the wall, in the direction `a`.
func reach(a: float, y: float) -> float:
	var side := TAU / _n
	return rin(y) / cos(fposmod(a - PI * 0.5 + side * 0.5, side) - side * 0.5)


## Draw something in a space like that of wall(), on facet k, `r` from the middle.
func on_facet(k: float, n: int, r: float, draw: Callable) -> void:
	var w := way_of(k, n)
	turn(w.x * r, 0.0, w.y * r, 90.0 - rad_to_deg(w.angle()), draw)


## A piece (x along it, y) of facet k, on the outside or the inside of the wall.
func _facet(k: int, part: PackedVector2Array, inner: bool, col: Color) -> void:
	var w := way_of(k, _n)
	var t := Vector3(w.y, 0.0, -w.x)
	var p := []
	var uvs := []
	for q in part:
		var r := rin(q.y) if inner else rad(q.y)
		p.append(Vector3(w.x * r, q.y, w.y * r) + t * q.x)
		uvs.append(Vector2(q.x + k * 1.7, q.y))
	var n := (p[1] - p[0]).cross(p[2] - p[0]) as Vector3
	if n.length() < 1e-9:
		n = Vector3(w.x, 0, w.y)
	n = n.normalized()
	if n.dot(Vector3(w.x, 0.0, w.y)) * (-1.0 if inner else 1.0) < 0.0:
		n = -n
	fan(p, n, col, uvs)


## (So that the corners meet, a little outside of the wall, but not through the walls of the house.)
func _wider(k: int, part: PackedVector2Array, within: Rect2) -> PackedVector2Array:
	var w := way_of(k, _n)
	var out_ := PackedVector2Array()
	for p in part:
		var x := p.x * (1.0 + 0.014 / rad(p.y)) if absf(p.x) > rad(p.y) * tan(PI / _n) - 0.01 else p.x
		if not within.grow(-0.10).has_point(w * rad(p.y) + Vector2(w.y, -w.x) * x):
			x -= signf(x) * 0.16
		out_.append(Vector2(x, p.y))
	return out_


func _out3(k: int) -> Vector3:
	var w := way_of(k, _n)
	return Vector3(w.x, 0.0, w.y)


func _side(y0: float, y1: float, inner: bool) -> PackedVector2Array:
	var t := tan(PI / _n)
	var a := (rin(y0) if inner else rad(y0)) * t
	var b := (rin(y1) if inner else rad(y1)) * t
	return PackedVector2Array([Vector2(-a, y0), Vector2(a, y0), Vector2(b, y1), Vector2(-b, y1)])


## The walls, from y0 to y1.
func _facets(t: Dictionary, y0: float, y1: float) -> void:
	var high := float(t.h)
	var col := color(t.c)
	var stops := [y0, y1]
	var bands := []
	for b: Array in t.get("bands", []):
		bands.append([b[0] * high, b[1] * high, color(b[2])])
	if t.has("lower"):
		bands.append([-1.0, high * 0.42, color(t.lower)])
	for b: Array in bands:
		stops.append_array([b[0], b[1]])
	for p in _prof:
		stops.append(p.x)
	stops = stops.filter(func(s): return s >= y0 and s <= y1)
	stops.sort()
	for q in stops.size() - 1:
		var a: float = stops[q]
		var b: float = stops[q + 1]
		if b - a < 0.01:
			continue
		var c := col
		for e: Array in bands:
			if e[0] <= a + 0.005 and e[1] >= b - 0.005:
				c = e[2]
		for k in _n:
			var paint := c
			if t.has("front") and (k == 0 or _n > 4 and k in [1, _n - 1]):
				paint = color(t.front)
			elif t.has("back") and k == _n / 2:
				paint = color(t.back)
			var own := _openings.filter(func(h): return h.k == k).map(func(h): return {"x0": -h.w * 0.5, "x1": h.w * 0.5, "y0": h.y0, "y1": h.y1})
			for part: PackedVector2Array in _cut(_side(a, b, false), [] if plain else own):
				if t.has("spiral"):
					_stripes(k, part, paint, color(t.spiral), high)
				else:
					_facet(k, part, false, paint)
	if t.has("stripe"):
		on_facet(0, _n, rad(y1) + 0.02, func(): front(-0.35, 0.35, y1 - (y1 - y0) * 0.55, y1 - 0.4, 0.0, color(t.stripe)))
	if plain:
		for h: Dictionary in _openings:
			on_facet(h.k, _n, rad(h.y0) + 0.01, func(): _painted([{"x0": -h.w * 0.5, "x1": h.w * 0.5, "y0": h.y0, "y1": h.y1}.merged(h)], 0.0))
		return
	# In the rooms of the house the tower is painted as they are.
	var home: Dictionary = it.get("house", {})
	if home.get("at") is String and home.at != "front":
		var eave := FLOOR + (int(home.f) - 1) * 2.7 + (1.13 if home.get("half", 0) and int(home.f) > 1 else 2.68)
		var within := Rect2(home.box[0], home.box[2], home.box[1] - home.box[0], home.box[3] - home.box[2]).grow(-0.05)
		for k in _n:
			if within.has_point(way_of(k, _n) * (rad(FLOOR) + 0.10)):
				var own := _openings.filter(func(h): return h.k == k and h.has("door")).map(func(h): return {"x0": -h.w * 0.5, "x1": h.w * 0.5, "y0": h.y0, "y1": h.y1})
				for part: PackedVector2Array in _cut(_side(FLOOR, minf(eave, y1), false), own):
					indoor(func(): inside(Transform3D(Basis.IDENTITY, _out3(k) * 0.014), func(): _facet(k, _wider(k, part, within), false, WHITEWASH)))
	for k in _n:
		var own := _openings.filter(func(h): return h.k == k)
		var cuts := own.map(func(h): return {"x0": -h.w * 0.5, "x1": h.w * 0.5, "y0": h.y0, "y1": h.y1})
		var gaps := own.filter(func(h): return h.has("door") or h.has("open")).map(func(h): return {"x0": -h.w * 0.5, "x1": h.w * 0.5, "y0": h.y0, "y1": h.y1})
		indoor(func():
			for q in _prof.size() - 1:
				var a := maxf(_prof[q].x, y0)
				var b := minf(_prof[q + 1].x, y1)
				if b - a > 0.01:
					for part: PackedVector2Array in _cut(_side(a, b, true), cuts):
						_facet(k, part, true, WHITEWASH if not t.has("wreck") else _dim(col, 0.9)))
		var w := way_of(k, _n)
		var along := Vector3(w.y, 0.0, -w.x)
		for q in _prof.size() - 1:
			var a := maxf(_prof[q].x, y0)
			var b := minf(_prof[q + 1].x, y1)
			if b - a > 0.01:
				for inner: bool in [false, true]:
					for part: PackedVector2Array in _cut(_side(a, b, inner), gaps):
						var p := []
						for e in part:
							var r := rin(e.y) if inner else rad(e.y)
							p.append(Vector3(w.x * r, e.y, w.y * r) + along * e.x)
						firm(p)
		for h: Dictionary in own:
			_opening(h, w, along)


## The thickness of the wall round a window or door, and what closes it.
func _opening(h: Dictionary, w: Vector2, along: Vector3) -> void:
	var trim := color(it.tower.get("trim", "white")) if it.tower.c != "white" or it.tower.has("trim") else _dim(COLORS.white, 0.8)
	var c := []
	for r: Array in [[h.y0, -1.0], [h.y0, 1.0], [h.y1, 1.0], [h.y1, -1.0]]:
		var side_: Vector3 = along * float(h.w) * 0.5 * float(r[1]) + Vector3.UP * float(r[0])
		c.append([Vector3(w.x, 0, w.y) * rad(r[0]) + side_, Vector3(w.x, 0, w.y) * rin(r[0]) + side_])
	indoor(func():
		for q in 4:
			var a: Array = c[q]
			var b: Array = c[(q + 1) % 4]
			var n: Vector3 = [Vector3.UP, -along, Vector3.DOWN, along][q]
			quad(a[0], b[0], b[1], a[1], n, trim, Vector2(0, 0), Vector2(1, 0), Vector2(1, _thick), Vector2(0, _thick)))
	if h.has("door") or h.has("open"):
		firm([c[1][0], c[2][0], c[2][1], c[1][1]])
		firm([c[0][0], c[3][0], c[3][1], c[0][1]])
	if h.has("open"):
		return
	if h.has("door"):
		on_facet(h.k, _n, rad(h.y0 + 1.0), func():
			_hang_door({"x0": -h.w * 0.5, "x1": h.w * 0.5, "y0": h.y0, "y1": h.y1, "door": h.door, "in": h.get("in", false)}, _thick)
			detail(true)
			for s: float in [-1.0, 1.0]:
				var x: float = s * (h.w * 0.5 + 0.05)
				box(x - 0.05, x + 0.05, h.y0, h.y1 + 0.10, -0.02, 0.05, trim, ALL, true)
			box(-h.w * 0.5, h.w * 0.5, h.y1, h.y1 + 0.10, -0.02, 0.05, trim)
			detail(false))
		return
	var r := rad(h.y0) - 0.07
	on_facet(h.k, _n, 0.0, func():
		quad(Vector3(-h.w * 0.5, h.y0, r), Vector3(h.w * 0.5, h.y0, r), Vector3(h.w * 0.5, h.y1, rad(h.y1) - 0.07), Vector3(-h.w * 0.5, h.y1, rad(h.y1) - 0.07), Vector3.BACK, PANE, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		detail(true)
		box(-h.w * 0.5 - 0.06, h.w * 0.5 + 0.06, h.y0 - 0.09, h.y0, r, r + 0.13, trim)
		box(-h.w * 0.5 - 0.06, h.w * 0.5 + 0.06, h.y1, h.y1 + 0.10, rad(h.y1) - 0.05, rad(h.y1) + 0.05, trim)
		var y := (float(h.y0) + float(h.y1)) * 0.5
		box(-h.w * 0.5, h.w * 0.5, y - 0.02, y + 0.02, rad(y) - 0.09, rad(y) - 0.05, trim)
		detail(false))


## Barber's stripes.
func _stripes(k: int, part: PackedVector2Array, a: Color, b: Color, high: float) -> void:
	var turn_ := high / 3.5
	# (Measured in shares of the side's width, so that they go on round the corners of a tower that gets narrower.)
	var wide := func(y: float) -> float: return 2.0 * rad(y) * tan(PI / _n)
	part = PackedVector2Array(Array(part).map(func(p): return Vector2(p.x / wide.call(p.y), p.y)))
	var d := Vector2(turn_ / _n, 1.0)
	var lo := INF
	var up := -INF
	for p in part:
		lo = minf(lo, p.dot(d))
		up = maxf(up, p.dot(d))
	var from := k * turn_ / _n
	for q in range(floori((lo - from) / turn_ * 2.0), ceili((up - from) / turn_ * 2.0)):
		var piece := GroundDrape._clip(GroundDrape._clip(part, d, from + q * turn_ * 0.5, -1.0), d, from + (q + 1) * turn_ * 0.5, 1.0)
		if piece.size() >= 3 and _area(piece) > 0.0005:
			piece = PackedVector2Array(Array(piece).map(func(p): return Vector2(p.x * wide.call(p.y), p.y)))
			_facet(k, piece, false, a if posmod(q, 2) == 0 else b)


## Which side the tower's own door is on.
func _door_side(h: Variant) -> int:
	if h == null:
		return 0
	match h.at:
		"mid": return 0
		"side": return _n * 3 / 4
	return _n / 2


## A round tower gets as many flat sides as leave room for a door in one of them.
static func round_sides(t: Dictionary) -> int:
	var n := int(t.n)
	if n < 12:
		return n
	var r := float(t.r[0]) - wall_of(t)
	return 16 if r * tan(PI / 16.0) > 0.39 else 12 if r * tan(PI / 12.0) > 0.39 else 8


## How thick its walls are.
static func wall_of(t: Dictionary) -> float:
	return clampf(minf(t.r[0], t.r[1]) - 1.08, 0.07, 0.42 if t.c in STONES else 0.32)


func _tower(t: Dictionary) -> void:
	_n = round_sides(t)
	var high := float(t.h)
	var bare: bool = t.get("bare", 0)
	deck_y = high - (1.2 if bare else LANTERN + HEAD)
	var r0: float = t.r[0]
	var r1: float = t.r[1]
	_prof = PackedVector2Array([Vector2(-0.4, r0), Vector2(FLOOR, r0), Vector2(deck_y, r1)])
	if t.get("bottle", 0):
		_prof = PackedVector2Array([Vector2(-0.4, r0), Vector2(deck_y * 0.20, r0 * 0.97), Vector2(deck_y * 0.27, r0 * 0.80), Vector2(deck_y * 0.38, r1 * 1.12), Vector2(deck_y, r1)])
	elif t.get("hour", 0):
		_prof = PackedVector2Array([Vector2(-0.4, r0), Vector2(FLOOR, r0), Vector2(deck_y * 0.78, r1 * 0.97), Vector2(deck_y, r1 * 1.22)])
	elif t.has("spiral"):
		_prof = PackedVector2Array([Vector2(-0.4, r0), Vector2(FLOOR, r0), Vector2(deck_y * 0.10, r0 * 0.82), Vector2(deck_y, r1)])
	_thick = wall_of(t)
	var h: Variant = it.get("house")
	var door := _door_side(h)
	var straight := deck_y - FLOOR < 5.6 or minf(r0, r1) - _thick < 1.04
	var wide := minf(0.86, 2.0 * rin(FLOOR + 1.9) * tan(PI / _n) - 0.02)
	_openings = [{"k": door, "y0": FLOOR, "y1": FLOOR + 1.98, "w": wide, "door": "panel" if h != null else "boards"}]
	if h == null:
		foot.append([-r0, r0, -r0, r0])
	# Windows, one over the other on the front and every other turn on a side.
	var y := FLOOR + (3.6 if h == null or h.at is float else 1.0)
	var least := FLOOR
	if h != null and h.at is String and h.at != "front":
		least = float(h.f) * 2.7 + (1.6 if h.has("flat") else 4.2)
	var q := 0
	while y < deck_y - 1.7:
		var k: int = [0, _n / 4, _n / 2, _n * 3 / 4][[0, 2, 1, 3][q % 4] if _n >= 8 else q % 4]
		var w := minf(0.50, rin(y + 1.0) * tan(PI / _n) * 1.3)
		var hidden: bool = y < least or h != null and k == _n / 2 and y < float(h.f) * 2.7 + 5.0
		if not hidden and w > 0.22:
			_openings.append({"k": k, "y0": y, "y1": y + 0.95, "w": w})
		y += clampf((deck_y - FLOOR) / 5.0, 2.2, 4.4)
		q += 1
	_facets(t, _prof[0].x, deck_y)
	indoor(func(): level_plate(ngon(_n, rin(FLOOR) + 0.05), [], FLOOR, _dim(CEMENT, 0.85) if h == null else WOOD_FLOOR, true, true))
	firm(Array(ngon(_n, rad(FLOOR) + 0.02)).map(func(p): return Vector3(p.x, FLOOR, p.y)))
	if door == 0 and h == null:
		on_facet(0, _n, rad(0.0), func(): _steps(-0.62, 0.62, FLOOR, 0.0, 0.0, CEMENT))
		walks.append(Vector2(0.0, r0 + 0.9))
		letters(Vector3(0.0, FLOOR + 2.32, rad(FLOOR + 2.3) + 0.05), "%d" % int(it.y), 0.16, 0.6, Color(0.10, 0.10, 0.11))
	for share: float in t.get("decks", []):
		_ring_deck(share * deck_y, color(t.get("gallery", t.c)))
	if t.get("fluted", 0) or t.get("deco", 0):
		# Ribs up its corners.
		for k in _n:
			var w := Vector2.from_angle(PI * 0.5 + (k + 0.5) * TAU / _n) / cos(PI / _n)
			var a := w * rad(0.0)
			var b := w * rad(deck_y)
			beam(Vector3(a.x, 0.0, a.y), Vector3(b.x, deck_y, b.y), 0.16, 0.16, color(t.c))
	if t.get("exo", 0):
		_buttresses(color(t.c))
	var up_from := FLOOR
	var a1 := PI * 0.5
	if not straight:
		up_from = deck_y - WATCH
		a1 = _wind(FLOOR, up_from, way_of(door, _n).angle() + deg_to_rad(31.0))
	else:
		a1 = way_of(door, _n).angle() + PI - deg_to_rad(20.0)
	if not plain and h == null and rin(1.0) > 1.3:
		var a := way_of(door, _n).angle() - deg_to_rad(72.0)
		var w := Vector2.from_angle(a)
		var far := rin(1.0) - 0.06
		indoor(func(): piece("toolbox" if rin(1.0) < 1.7 else "crate_wood", w.x * far, FLOOR, w.y * far, -90.0 - rad_to_deg(a)))
	_top(t, up_from, a1, bare)


## Winding stairs from y0 to y1, their foot at the angle a0. Returns where they arrive; from there a landing goes on.
func _wind(y0: float, y1: float, a0: float) -> float:
	var rise := y1 - y0
	var mid := (rin(y0) + rin(y1)) * 0.5
	var well := mid - 1.25 if mid > 2.05 else 0.0       # the middle is open where there is room
	var pitch := clampf(TAU * (mid - 0.6) * tan(deg_to_rad(33.0)), PITCH, 3.1)
	var steps := ceili(rise / 0.18)
	var high := rise / steps
	var da := TAU * high / pitch
	a0 += da          # (the slope to the first step begins before it)
	# (Where the walls lean in, they need the room at the height of the head.)
	var room_ := func(y: float) -> float: return minf(rin(y), rin(minf(y + 1.8, deck_y)) + 0.05)
	var core := func(y: float) -> float: return maxf(room_.call(y) - 1.30, 0.11) if well > 0.0 else 0.09
	var col := TREADS
	var spot := func(a: float, r: float, y: float) -> Vector3: return Vector3(cos(a) * r, y, sin(a) * r)
	stairway = []
	if not plain:
		indoor(func():
			for q in steps:
				var a := a0 + q * da
				var b := a + da * 1.12
				var y := y0 + (q + 1) * high
				var i: float = core.call(y)
				var ra := reach(a, y) + 0.02
				var rb := reach(b, y) + 0.02
				var p := [spot.call(a, i, y), spot.call(a, ra, y), spot.call(b, rb, y), spot.call(b, i, y)]
				fan(p, Vector3.UP, col, [Vector2(0, 0), Vector2(ra, 0), Vector2(rb, 0.3), Vector2(0, 0.3)])
				var low := Vector3.UP * 0.035
				fan(p.map(func(e): return e - low), Vector3.DOWN, _dim(col, 0.8), [Vector2(0, 0), Vector2(ra, 0), Vector2(rb, 0.3), Vector2(0, 0.3)])
				var back := Vector3(sin(a), 0.0, -cos(a))
				quad(p[0] - low * 1.5, p[1] - low * 1.5, p[1], p[0], back, _dim(col, 1.5), Vector2.ZERO, Vector2(ra, 0), Vector2(ra, 0.05), Vector2(0, 0.05))
				quad(p[3] - low, p[2] - low, p[2], p[3], -Vector3(sin(b), 0.0, -cos(b)), _dim(col, 1.2), Vector2.ZERO, Vector2(ra, 0), Vector2(ra, 0.05), Vector2(0, 0.05))
				if well > 0.0:
					rod(spot.call(a + da * 0.5, i + 0.04, y), spot.call(a + da * 0.5, i + 0.04, y + 0.95), 0.012, IRONWORK, 4)
					rod(spot.call(a - da * 0.5, i + 0.04, y - high + 0.95), spot.call(a + da * 0.5, i + 0.04, y + 0.95), 0.02, IRONWORK, 5)
			if well <= 0.0:
				rod(Vector3(0, y0, 0), Vector3(0, deck_y, 0), 0.10, IRONWORK, 8))
		# People walk up a slope over the edges of the steps.
		for q in range(-1, steps):
			var a := a0 + q * da
			var ya := y0 + (q + 1) * high
			var i: float = core.call(ya)
			# (In rings: a single piece from the middle to the wall is so twisted that one sticks at its edges.)
			var rs := [i, 0.55, 0.85, 1.15, 1.6, 9.0] if well > 0.0 else [0.24, 0.55, 0.85, 1.15, 1.6, 9.0]
			var yb := minf(ya + high, y1)
			for k in rs.size() - 1:
				var ra := [clampf(rs[k], i, reach(a, ya) + 0.05), clampf(rs[k + 1], i, reach(a, ya) + 0.05)]
				var rb := [clampf(rs[k], i, reach(a + da, ya) + 0.05), clampf(rs[k + 1], i, reach(a + da, ya) + 0.05)]
				if ra[1] - ra[0] > 0.01 and rb[1] - rb[0] > 0.01:
					firm([spot.call(a, ra[0], ya), spot.call(a, ra[1], ya), spot.call(a + da, rb[1], yb), spot.call(a + da, rb[0], yb)])
			stairway.append(spot.call(a, (maxf(i, 0.27) + rin(ya)) * 0.5 if well <= 0.0 else room_.call(ya) - 0.62, ya))
			if well > 0.0:
				var r := i + 0.05
				firm([spot.call(a, r, ya - 0.1), spot.call(a + da, r, ya + high - 0.1), spot.call(a + da, r, ya + high + RAIL), spot.call(a, r, ya + RAIL)])
	var a1 := a0 + (steps - 1) * da
	var span := deg_to_rad(66.0 if well <= 0.0 else 88.0)
	if plain:
		return a1 + span * 0.62
	if well <= 0.0:
		_pole(0.12, y0, deck_y)
	# The landing.
	var many := 6
	var i: float = core.call(y1)
	var ring := []
	if i > 0.4:
		# In a wide tower it reaches in to the ladder.
		var edge := a1 + da
		indoor(func(): railing([spot.call(edge, 0.36, y1), spot.call(edge, i + 0.03, y1)], IRONWORK))
		i = 0.32
	indoor(func():
		for q in many:
			var a := a1 + da + (span - da) * q / many
			var b := a1 + da + (span - da) * (q + 1) / many
			var p := [spot.call(a, i, y1), spot.call(a, reach(a, y1) + 0.02, y1), spot.call(b, reach(b, y1) + 0.02, y1), spot.call(b, i, y1)]
			var uv := p.map(func(e): return Vector2(e.x, e.z))
			fan(p, Vector3.UP, col, uv)
			fan(p.map(func(e): return e - Vector3.UP * 0.05), Vector3.DOWN, _dim(col, 0.8), uv)
			firm(p)
			ring.append(p)
		var end: float = a1 + span
		quad(spot.call(end, i, y1 - 0.05), spot.call(end, reach(end, y1), y1 - 0.05), spot.call(end, reach(end, y1), y1), spot.call(end, i, y1), Vector3(-sin(end), 0, cos(end)), _dim(col, 1.4), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		railing([spot.call(end, i + 0.03, y1), spot.call(end, reach(end, y1) - 0.02, y1)], IRONWORK)
		if well > 0.0:
			for q in many:
				railing([ring[q][0], ring[q][3]], IRONWORK))
	stairway.append(spot.call(a1 + span * 0.35, (maxf(i, 0.27) + rin(y1)) * 0.5, y1))
	return a1 + span * 0.62


## A round thing in the middle that is only felt.
func _pole(r: float, y0: float, y1: float, x := 0.0, z := 0.0) -> void:
	for k in 8:
		var a := Vector2.from_angle(k * TAU / 8.0) * r
		var b := Vector2.from_angle((k + 1) * TAU / 8.0) * r
		firm([Vector3(x + a.x, y0, z + a.y), Vector3(x + b.x, y0, z + b.y), Vector3(x + b.x, y1, z + b.y), Vector3(x + a.x, y1, z + a.y)])


func _ring_deck(y: float, col: Color) -> void:
	var r := rad(y)
	var shape := ngon(_n, r + 0.75)
	level_plate(shape, [ngon(_n, r - 0.1)], y, col)
	level_plate(shape, [ngon(_n, r - 0.1)], y - 0.1, _dim(col, 0.8), false)
	prism(shape, y - 0.1, y, col, false)
	railing(Array(ngon(_n, r + 0.70)).map(func(p): return Vector3(p.x, y, p.y)), color(it.tower.get("lantern", "black")), true)


func _buttresses(col: Color) -> void:
	for k in _n:
		var w := Vector2.from_angle(PI * 0.5 + (k + 0.5) * TAU / _n)
		var last := Vector3.ZERO
		for y: float in [0.0, deck_y * 0.25, deck_y * 0.5, deck_y * 0.75, deck_y - 0.1]:
			var r := lerpf(3.1, 2.15, y / deck_y)
			var p := Vector3(w.x * r, y, w.y * r)
			if y > 0.0:
				beam(last, p, 0.24, 0.24, col)
				beam(p, Vector3(w.x * rad(y), y, w.y * rad(y)), 0.12, 0.16, col)
				beam(p, Vector3(w.x * rad(y - 2.6), y - 2.6, w.y * rad(y - 2.6)), 0.10, 0.10, col)
			last = p
		_pole(0.16, 0.0, 3.0, w.x * 3.08, w.y * 3.08)
	foot.append([-3.3, 3.3, -3.3, 3.3])


# ------------------------------------------------------------------ its top

## The floor of the lantern at deck_y with the gallery round it, a ladder up to it from y0 at the angle a, and the lantern.
func _top(t: Dictionary, y0: float, a: float, bare: bool) -> void:
	var r1: float = _prof[-1].y
	var y := deck_y
	var lr := clampf(float(t.get("lr", r1 * 0.80)), 1.22, 2.1)
	var gcol := color(t.get("gallery", t.get("trim", t.get("lantern", t.c)) if not bare else t.c))
	var none: bool = t.get("nogallery", 0)
	var out_r := maxf(r1 + (0.12 if not bare else 0.30), (lr + 0.88) if not bare else 1.32)
	if t.get("k") == "frame":
		out_r = maxf(out_r, r1 + 0.2)
	var n := _n if _n <= 8 else 12
	var shape := ngon(n, out_r)
	var w := Vector2.from_angle(a)
	var rung := minf(minf(rin(y0 + 1.0) - 0.10, r1 - 0.2), 1.12)
	if not bare:
		rung = minf(rung, lr - 0.16)
	rung = maxf(rung, 0.60)
	var hole := hatch_hole(w * rung, w)
	# (Inside it is painted lighter than most are outside.)
	var room_ := ngon(n, lr) if not bare and not t.get("wreck", 0) else PackedVector2Array()
	var under := ngon(_n, minf(rin(y), out_r - 0.05)) if t.k == "tower" else PackedVector2Array()
	level_plate(shape, [room_, hole] if not room_.is_empty() else [hole], y, _dim(gcol, 0.9))
	if not room_.is_empty():
		level_plate(room_, [hole], y, DECK_PAINT)
	level_plate(shape, [under] if not under.is_empty() else [hole], y - 0.12, _dim(gcol, 0.75), false)
	if not under.is_empty():
		level_plate(under, [hole], y - 0.12, WHITEWASH, false)
	firm(Array(shape).map(func(p): return Vector3(p.x, y, p.y)))
	prism(shape, y - 0.12, y, gcol, false)
	detail(true)
	for q in 4:
		var p := hole[q]
		var s := hole[(q + 1) % 4]
		quad(Vector3(p.x, y - 0.12, p.y), Vector3(s.x, y - 0.12, s.y), Vector3(s.x, y, s.y), Vector3(p.x, y, p.y), Vector3(w.x * rung * 0.6 - (p.x + s.x) * 0.5, 0, w.y * rung * 0.6 - (p.y + s.y) * 0.5).normalized(), gcol, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	detail(false)
	if t.get("brackets", 0) and not plain:
		for k in _n:
			on_facet(k, _n, 0.0, func():
				beam(Vector3(0, y - 0.72, rad(y - 0.7)), Vector3(0, y - 0.12, out_r - 0.12), 0.09, 0.13, _dim(gcol, 0.9))
				box(-0.05, 0.05, y - 0.80, y - 0.12, rad(y - 0.4) - 0.02, rad(y - 0.4) + 0.09, gcol))
	elif out_r > r1 + 0.35 and t.get("k") != "frame":
		for k in _n:
			on_facet(k, _n, 0.0, func(): beam(Vector3(0, y - 0.45, rad(y - 0.5)), Vector3(0, y - 0.12, out_r - 0.10), 0.07, 0.07, gcol))
	var rail_col := color(t.get("lantern", "gray")) if not bare else GALVANIZED
	railing(Array(ngon(n, out_r - 0.06)).map(func(p): return Vector3(p.x, y, p.y)), rail_col, true)
	var beside := Vector2.from_angle(a + deg_to_rad(125.0)) * ((lr + 0.30) * 0.5 + 0.02 if not bare else 0.84)
	ladder(w * rung, w, y0, y, Vector3(beside.x, y + 0.02, beside.y), true)
	if bare:
		_beacon(t, y)
		return
	if t.get("wreck", 0):
		_birdcage(lr, y, color(t.lantern))
		return
	_lantern(lr, y, color(t.lantern), color(t.roof), a + PI, none)


## A lamp on a post, as the Coast Guard puts them up now.
func _beacon(t: Dictionary, y: float) -> void:
	var up := y
	if t.has("mast"):
		var c := color(t.mast)
		for sx: float in [-0.5, 0.5]:
			for sz: float in [-0.5, 0.5]:
				rod(Vector3(sx, y, sz), Vector3(sx * 0.4, y + 3.4, sz * 0.4), 0.035, c, 5)
		for h: float in [1.1, 2.2, 3.4]:
			var s := lerpf(0.5, 0.2, h / 3.4)
			for e: Array in [[-s, -s, s, -s], [s, -s, s, s], [s, s, -s, s], [-s, s, -s, -s]]:
				rod(Vector3(e[0], y + h, e[1]), Vector3(e[2], y + h, e[3]), 0.022, c, 4)
		up = y + 3.4
		_pole(0.4, y, y + 1.9)
	turned(0, 0, [Vector2(0.07, up), Vector2(0.07, up + 0.75), Vector2(0.16, up + 0.78), Vector2(0.16, up + 0.84)], 8, GALVANIZED)
	turned(0, 0, [Vector2(0.13, up + 0.84), Vector2(0.15, up + 1.00), Vector2(0.13, up + 1.14), Vector2(0.03, up + 1.20), Vector2(0.0, up + 1.20)], 10, LAMP)
	_pole(0.12, y, y + 1.2)
	detail(true)
	# What charges its battery.
	turn(0.0, up + 0.45, 0.22, 0.0, func(): quad(Vector3(-0.25, -0.12, 0.10), Vector3(0.25, -0.12, 0.10), Vector3(0.25, 0.18, -0.06), Vector3(-0.25, 0.18, -0.06), Vector3(0, 0.5, 1).normalized(), Color(0.08, 0.10, 0.20, K.ENAMEL / 255.0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN))
	detail(false)


## Round it stand eight or ten panes in iron. door: the angle it looks to.
func _lantern(r: float, y: float, col: Color, roof: Color, door: float, none: bool) -> void:
	var n := 8 if r < 1.55 else 10
	var own := roundi((door - PI * 0.5) / TAU * n)
	var low := 0.72
	for k in n:
		var w := way_of(k, n)
		var half := r * tan(PI / n)
		on_facet(k, n, r, func():
			var is_door: bool = posmod(own, n) == k and not none
			box(-half - 0.03, -half + 0.03, y, y + LANTERN, -0.05, 0.03, col, ALL, true)
			front(-half, half, y + LANTERN - 0.16, y + LANTERN, 0.0, col)
			quad(Vector3(-half, y + LANTERN - 0.16, -0.03), Vector3(half, y + LANTERN - 0.16, -0.03), Vector3(half, y + LANTERN, -0.03), Vector3(-half, y + LANTERN, -0.03), Vector3.FORWARD, WHITEWASH, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			flat(-half, half, -0.03, 0.0, y + LANTERN - 0.16, col, false)
			if is_door:
				var d := minf(0.86, half * 2.0 - 0.08)
				_hang_door({"x0": -d * 0.5, "x1": d * 0.5, "y0": y, "y1": y + 1.90, "door": "lantern"}, 0.03)
				for s: float in [-1.0, 1.0]:
					box(minf(s * d * 0.5, s * half), maxf(s * d * 0.5, s * half), y, y + LANTERN - 0.16, -0.03, 0.0, col, FRONT | BACK)
				return
			box(-half, half, y, y + low, -0.03, 0.0, col, FRONT | TOP)
			box(-half, half, y, y + low, -0.03, 0.0, WHITEWASH, BACK)
			if plain:
				front(-half, half, y + low, y + LANTERN - 0.16, -0.01, Color(0.45, 0.55, 0.57, K.ENAMEL / 255.0))
				return
			detail(true)
			box(-half, half, y + 1.32, y + 1.35, -0.035, 0.015, col)
			box(-0.012, 0.012, y + low, y + LANTERN - 0.16, -0.035, 0.015, col, ALL, true)
			detail(false)
			firm([Vector3(-half, y, 0), Vector3(half, y, 0), Vector3(half, y + LANTERN, 0), Vector3(-half, y + LANTERN, 0)]))
	var top := y + LANTERN
	turned(0, 0, [Vector2(r + 0.20, top - 0.05), Vector2(r + 0.16, top + 0.05), Vector2(r * 0.62, top + 0.52), Vector2(0.20, top + 0.78), Vector2(0.17, top + 0.92)], n, roof)
	turned(0, 0, [Vector2(0.0, top + 0.02), Vector2(r - 0.02, top - 0.05)], n, WHITEWASH)
	turned(0, 0, [Vector2(r - 0.02, top - 0.05), Vector2(r + 0.20, top - 0.05)], n, _dim(roof, 0.8))
	turned(0, 0, [Vector2(0.17, top + 0.90), Vector2(0.24, top + 1.02), Vector2(0.17, top + 1.14), Vector2(0.03, top + 1.18), Vector2(0.012, top + 1.18), Vector2(0.012, top + 1.75)], 8, roof)
	firm(Array(ngon(n, r)).map(func(p): return Vector3(p.x, top, p.y)))
	_lens(y, minf(0.33, r * 0.22))


## The lens on its pedestal.
func _lens(y: float, r: float) -> void:
	turned(0, 0, [Vector2(r * 0.9, y), Vector2(r * 0.9, y + 0.06), Vector2(r * 0.45, y + 0.12), Vector2(r * 0.45, y + 0.74), Vector2(r, y + 0.80), Vector2(r, y + 0.86)], 8, Color(0.16, 0.30, 0.24, K.ENAMEL / 255.0))
	turned(0, 0, [Vector2(r * 0.62, y + 0.86), Vector2(r * 0.95, y + 1.02), Vector2(r * 1.12, y + 1.25), Vector2(r * 0.95, y + 1.48), Vector2(r * 0.40, y + 1.72), Vector2(0.0, y + 1.74)], 8, LENS)
	detail(true)
	for h: Array in [[0.87, 0.66], [1.02, 0.98], [1.14, 1.07], [1.36, 1.07], [1.48, 0.98], [1.60, 0.72]]:
		turned(0, 0, [Vector2(r * h[1], y + h[0] - 0.012), Vector2(r * h[1] + 0.025, y + h[0]), Vector2(r * h[1], y + h[0] + 0.012)], 8, BRASS)
	for k in 8:
		var w := Vector2.from_angle(PI * 0.5 + (k + 0.5) * TAU / 8.0) / cos(PI / 8.0) * r
		bar([Vector3(w.x * 0.95, y + 1.02, w.y * 0.95), Vector3(w.x * 1.12, y + 1.25, w.y * 1.12), Vector3(w.x * 0.95, y + 1.48, w.y * 0.95), Vector3(w.x * 0.40, y + 1.72, w.y * 0.40)], 0.012, BRASS, 4)
	detail(false)
	_pole(r * 0.9, y, y + 1.75)


## The iron ribs that are left of a lantern of 1851.
func _birdcage(r: float, y: float, col: Color) -> void:
	for k in 10:
		var w := Vector2.from_angle((k + 0.5) * TAU / 10.0) * r
		if k in [3, 7]:
			continue
		bar([Vector3(w.x, y, w.y), Vector3(w.x, y + 1.7, w.y), Vector3(w.x * 0.65, y + 2.5, w.y * 0.65), Vector3(0, y + 2.8, 0)], 0.035, col, 5)
	for h: float in [0.8, 1.7]:
		for k in 10:
			var a := Vector2.from_angle((k + 0.5) * TAU / 10.0) * r
			var b := Vector2.from_angle((k + 1.5) * TAU / 10.0) * r
			if k != 4:
				rod(Vector3(a.x, y + h, a.y), Vector3(b.x, y + h, b.y), 0.022, col, 4)


# ------------------------------------------------------------------ towers of steel

func _frame(t: Dictionary) -> void:
	_n = 4
	var high := float(t.h)
	var bare := not t.has("lantern")
	deck_y = high - (1.2 if bare else LANTERN + HEAD)
	var r0: float = t.r[0]
	var r1: float = t.r[1]
	var col := color(t.c)
	var y := deck_y
	var r := func(h: float) -> float: return lerpf(r0, r1, h / y)
	foot.append([-r0 - 0.2, r0 + 0.2, -r0 - 0.2, r0 + 0.2])
	var thin := 0.055 if high < 15.0 else 0.085
	var bays := maxi(1, roundi(y / clampf(r0 * 1.7, 2.6, 5.5)))
	var room_: Array = t.get("room", [])
	var lo: float = y if room_.is_empty() else room_[0] * high
	var up: float = y if room_.is_empty() else minf(y, room_[1] * high)
	for q in 4:
		var c: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][q]
		var d: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][(q + 1) % 4]
		var spot := func(e: Vector2, h: float) -> Vector3: return Vector3(e.x * r.call(h), h, e.y * r.call(h))
		inside(Transform3D.IDENTITY, func():
			if plain:
				beam(spot.call(c, -0.2), spot.call(c, y), thin * 2.0, thin * 2.0, col)
			else:
				rod(spot.call(c, -0.2), spot.call(c, y), thin, col, 6))
		_pole(thin + 0.02, 0.0, 2.2, c.x * r.call(1.0), c.y * r.call(1.0))
		box(c.x * r0 - 0.35, c.x * r0 + 0.35, -0.6, 0.10, c.y * r0 - 0.35, c.y * r0 + 0.35, CEMENT)
		for b in bays:
			var h0: float = y * b / bays
			var h1: float = y * (b + 1) / bays
			if h0 >= lo - 0.3 and h1 <= up + 0.3:
				continue
			rod(spot.call(c, h1), spot.call(d, h1), thin * 0.7, col, 5)
			# (The front stays open at the bottom: that is where one goes in.)
			if b > 0 or q != 2:
				rod(spot.call(c, h0), spot.call(d, h1), thin * 0.45, col, 4)
				rod(spot.call(d, h0), spot.call(c, h1), thin * 0.45, col, 4)
	if t.has("column"):
		var pipe := t.duplicate()
		pipe.erase("column")
		_pipe(pipe, float(t.column), r1)
		return
	_prof = PackedVector2Array([Vector2(0.0, r0), Vector2(y, r1)])
	_thick = 0.06
	_openings = []
	var from := 0.0
	var a := PI * 0.5
	if not room_.is_empty():
		# A little room high up, closed with plates.
		if up - lo < 2.3:
			lo = up - 2.3
		var shape := ngon(4, rad(lo) + 0.02)
		var w := Vector2(0.0, -1.0)
		var p := Vector2(0.0, -0.25)
		var hole := hatch_hole(p, w)
		for k in 4:
			if rad(lo + 1.0) > 0.7:
				_openings.append({"k": k, "y0": lo + 1.05, "y1": lo + 1.75, "w": 0.5})
		_facets(t, lo, up)
		level_plate(shape, [hole], lo, TREADS)
		level_plate(shape, [hole], lo - 0.06, _dim(col, 0.8), false)
		firm(Array(shape).map(func(e): return Vector3(e.x, lo, e.y)))
		prism(shape, lo - 0.06, lo, col, false)
		ladder(p, w, 0.0, lo, Vector3(0.45, lo + 0.02, 0.35), true, col)
		walks.append(Vector2(0.0, r0 + 0.8))
		if up < y - 0.3:
			level_plate(ngon(4, rad(up) + 0.05), [rect(-0.45, 0.45, 0.1, 1.3)], up, col)
		if rin(lo + 1.0) > 0.95:
			indoor(func(): piece("toolbox", -rin(lo) + 0.32, lo, rin(lo) - 0.35, 0.0))
		from = lo
	else:
		walks.append(Vector2(0.0, r0 + 0.8))
	if t.has("day"):
		_daymark(t.day, r0, r1, y)
	_top(t, from, a, bare)


## The boards that show ships the way by day.
func _daymark(colors: Array, r0: float, r1: float, y: float) -> void:
	var y1 := y - 0.25
	var y0 := maxf(y * 0.42, 1.2)
	var half := lerpf(r0, r1, 0.6) * 0.95
	var z := lerpf(r0, r1, y0 / y) + 0.14
	box(-half, half, y0, y1, z, z + 0.03, color(colors[0]))
	front(-half * 0.32, half * 0.32, y0, y1, z + 0.035, color(colors[1]))
	bump(-half, half, y0, y1, z, z + 0.03)


## The pipe with the stairs in the middle of such a tower.
func _pipe(t: Dictionary, half: float, r1: float) -> void:
	_n = 12
	_prof = PackedVector2Array([Vector2(-0.2, half), Vector2(deck_y, half)])
	_thick = 0.06
	var h: Variant = it.get("house")
	var door := _door_side(h)
	_openings = [{"k": door, "y0": FLOOR, "y1": FLOOR + 1.95, "w": 2.0 * rin(1.0) * tan(PI / _n) - 0.02, "door": "steel" if h == null else "panel"}]
	# (One side of it is narrow for a door: people are 0.7 m wide.)
	if _openings[0].w < 0.78:
		_n = 8
		door = _door_side(h)
		_openings[0].k = door
		_openings[0].w = minf(0.84, 2.0 * rin(1.0) * tan(PI / _n) - 0.02)
	var y := FLOOR + 5.0
	var q := 0
	while y < deck_y - 1.5:
		_openings.append({"k": [0, _n / 4, _n / 2, _n * 3 / 4][q % 4], "y0": y, "y1": y + 0.7, "w": 0.34})
		y += 4.0
		q += 1
	_facets(t, _prof[0].x, deck_y)
	indoor(func(): level_plate(ngon(_n, rin(1.0) + 0.02), [], FLOOR, TREADS, true, true))
	if h == null:
		on_facet(0, _n, half, func(): _steps(-0.6, 0.6, FLOOR, 0.0, 0.0, CEMENT))
	walks.append(Vector2(0.0, half + 1.0))
	var up := deck_y - WATCH
	var a := _wind(FLOOR, up, way_of(door, _n).angle() + deg_to_rad(31.0))
	_prof[-1].y = half
	var keep := t.duplicate()
	keep["lr"] = maxf(1.3, half + 0.12)
	_top(keep, up, a, not t.has("lantern"))


# ------------------------------------------------------------------ the way out over a pier

## An iron walk on posts high over the pier, for storms: [which way it leads (degrees from north), how far].
func _catwalk(w: Array) -> void:
	var a := deg_to_rad(float(it.face) - float(w[0]) + 90.0)
	var way := Vector3(cos(a), 0.0, sin(a))
	var right := Vector3(-way.z, 0.0, way.x)
	var long: float = w[1]
	var y := 3.3
	var from := float(it.tower.r[0]) + 0.1
	if it.has("house"):
		from = maxf(from, float(it.house.w) * 0.5 + 0.1)
	var col := _dim(GALVANIZED, 0.75)
	var many := roundi((long - from) / 6.0)
	for q in many:
		var p := way * lerpf(from, long, float(q) / many)
		var e := way * lerpf(from, long, float(q + 1) / many)
		var h := Vector3.UP * y
		var s := right * 0.52                 # (one fits through between the posts)
		quad(p + h - s, e + h - s, e + h + s, p + h + s, Vector3.UP, TREADS, Vector2(0, 0), Vector2(6, 0), Vector2(6, 1), Vector2(0, 1))
		quad(p + h - s, e + h - s, e + h + s, p + h + s, Vector3.DOWN, _dim(TREADS, 0.8), Vector2(0, 0), Vector2(6, 0), Vector2(6, 1), Vector2(0, 1))
		for side_: float in [-1.0, 1.0]:
			var o := s * side_
			rod(e + o - Vector3.UP * 2.5, e + o + h, 0.05, col, 6)
			_pole(0.07, -1.5, y, (e + o).x, (e + o).z)
			detail(true)
			rod(p + o + h + Vector3.UP, e + o + h + Vector3.UP, 0.02, col, 4)
			rod(p + o + h + Vector3.UP * 0.5, e + o + h + Vector3.UP * 0.5, 0.014, col, 4)
			rod(e + o + h, e + o + h + Vector3.UP, 0.02, col, 4)
			rod(e + o + h - Vector3.UP * 0.1, p.lerp(e, 0.8) - o + h * 0.55, 0.018, col, 4)
			detail(false)


# ------------------------------------------------------------------ doors

func _leaf(kind: String, w: float, h: float) -> ArrayMesh:
	if not kind in ["panel", "lantern"]:
		return super(kind, w, h)
	var keep := _b
	var there := at
	_b = Buf.new()
	at = Transform3D.IDENTITY
	var g := 0.012
	if kind == "lantern":
		var c := color(it.tower.get("lantern", "black"))
		for x: float in [g, w - 0.08]:
			box(x, x + 0.07, 0.0, h - g, -0.018, 0.018, c, ALL, true)
		box(0.07, w - 0.07, 0.02, 0.74, -0.012, 0.012, c)
		box(0.07, w - 0.07, h - 0.10, h - g, -0.018, 0.018, c)
		box(0.07, w - 0.07, 1.26, 1.30, -0.015, 0.015, c)
	else:
		var c := Color(0.20, 0.33, 0.29, K.PAINT / 255.0)
		box(g, w - g, g, h - g, -0.018, 0.018, c, ALL, true)
		for z: Array in [[-0.026, -0.018], [0.018, 0.026]]:
			for x: Array in [[0.11, w * 0.5 - 0.04], [w * 0.5 + 0.04, w - 0.11]]:
				for y: Array in [[0.18, 0.82], [1.02, h - 0.16]]:
					box(x[0], x[1], y[0], y[1], z[0], z[1], _dim(c, 1.25), ALL, true)
			soft(w - 0.10, w - 0.05, 0.90, 0.95, z[0] - 0.03, z[1] + 0.03, 0.02, BRASS)
	var mesh := _b.mesh()
	_b = keep
	at = there
	return mesh
