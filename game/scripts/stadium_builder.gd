class_name StadiumBuilder
extends RefCounted
## What is inside, made when somebody comes near: an arena with its seats, its ice or court, the way round and the rooms at
## street level and below; the rooms under the stands of a stadium (a building of "stand"); a press box (of "box").
## See stadium.gd. Floors, walls and rooms are drawn like everybody else's (InteriorBuilder.Geo), the seats and what they play
## on by StadiumExterior. Safe on worker threads.

## Words for doors and walls, on the first layer of textures/stadium_signs.jpg (tools/make_stadium_signs.py reads this line).
const SIGNS := ["SNACKS", "RESTROOMS", "TEAM STORE", "LOCKER ROOM", "TICKETS", "FIRST AID", "SECURITY", "MEDIA", "NOSEBLEED BAR", "OFFICIALS", "TRAINER", "EQUIPMENT", "EMPLOYEES ONLY", "NO REFUNDS"]
const S = preload("res://scripts/surfaces.gd")
const K = preload("res://scripts/skins.gd")
const M = preload("res://scripts/stadium_mesh.gd")
const WALL := 0.12                 ## how thick the walls of rooms are
const SKIN := 0.25                 ## and an arena's
const SLAB := 0.30
const DROP := 0.35                 ## the ceiling under the roof
const LOW := 2.42                  ## rooms under seats

## What is over a door, and how wide and high it is: [word, meters taken from the width, most, high]
const DOORS := {
	"concession": ["SNACKS", 0.9, 12.0, 2.30], "restroom": ["RESTROOMS", 2.0, 1.2, 2.15], "store": ["TEAM STORE", 1.4, 4.4, 2.35], "locker": ["LOCKER ROOM", 2.0, 1.1, 2.15],
	"tickets": ["TICKETS", 0.9, 12.0, 2.30], "firstaid": ["FIRST AID", 2.0, 1.1, 2.15], "security": ["SECURITY", 2.0, 1.0, 2.15], "media": ["MEDIA", 2.0, 1.1, 2.15], "bar": ["NOSEBLEED BAR", 1.4, 4.6, 2.35],
	"officials": ["OFFICIALS", 2.0, 1.0, 2.15], "trainer": ["TRAINER", 2.0, 1.1, 2.15], "equipment": ["EQUIPMENT", 2.0, 1.4, 2.15], "janitor": ["EMPLOYEES ONLY", 1.6, 1.0, 2.15], "laundry": ["EMPLOYEES ONLY", 2.0, 1.1, 2.15],
	"office": ["EMPLOYEES ONLY", 2.0, 1.0, 2.15], "weights": ["EMPLOYEES ONLY", 2.0, 1.4, 2.15], "mascot": ["EMPLOYEES ONLY", 2.0, 1.1, 2.15], "zamboni": ["", 1.6, 3.6, 2.62],
}
const PALE := Color(0.88, 0.87, 0.82)

var v: Dictionary
var k: Vector2i
var o: Vector2
var plan: Dictionary
var g: InteriorBuilder.Geo
var x := StadiumExterior.new()
var kit := SpeedballMaker.new()        ## lamps
var homes := []
var team: Color
var other: Color
var rng := RandomNumberGenerator.new()


static func build(b: Dictionary, t: Dictionary, plan_: Dictionary) -> Dictionary:
	var f := StadiumBuilder.new()
	f.v = b.stadium
	f.k = Vector2i(t.i, t.j)
	f.o = Stadium.shift(f.v, f.k)
	f.plan = plan_
	f.team = Stadium.color(f.v, 0)
	f.other = Stadium.color(f.v, 1)
	f.rng.seed = hash([f.v.key, b.get("stand", -1), b.get("box", -1)])
	var ring := InteriorBuilder._ring(b)
	f.g = InteriorBuilder.Geo.new(InteriorBuilder.Frame.new(ring))
	f.x.start(t, f.v, {})
	if b.has("stand"):
		f._under_stand(int(b.stand))
	elif b.has("box"):
		f._press_box(int(b.box))
	else:
		f._hall(ring)
	f.g.col.append_array(f.x.solid)
	var res := f.g.result()
	if res.is_empty():
		return {}
	res["floors"] = 1
	res["closed"] = 0
	res["homes"] = f.homes
	res["windows"] = []
	res["over"] = f.kit.main.mesh()
	res["stadium"] = f.x.made()
	return res


# ------------------------------------------------------------------ small things

func _at(p: Array) -> Vector2:
	return Vector2(o.x + float(p[0]), o.y - float(p[1]))


func _ring_of(a: Array) -> PackedVector2Array:
	return Stadium.local(v, k, a)


## A floor or ceiling with holes in it.
func _floor(ring: PackedVector2Array, holes: Array, z: float, up: bool, col: Color, collide := true) -> void:
	# In quarters first, so that no piece has a hole in its middle.
	var mid := Vector2.ZERO
	for p in ring:
		mid += p / ring.size()
	var parts: Array[PackedVector2Array] = []
	for q: Vector2 in [Vector2(-5000, -5000), Vector2(0, -5000), Vector2(-5000, 0), Vector2(0, 0)]:
		var a := mid + q
		parts.append_array(Geometry2D.intersect_polygons(ring, PackedVector2Array([a, a + Vector2(5000, 0), a + Vector2(5000, 5000), a + Vector2(0, 5000)])))
	for hole: PackedVector2Array in holes:
		var left: Array[PackedVector2Array] = []
		for part in parts:
			left.append_array(GroundDrape.without(part, hole))
		parts = left
	for part in parts:
		if part.size() >= 3 and absf(InteriorBuilder._signed_area(part)) > 0.01:
			g.flat(part, z, up, col, collide)


## An upright face with a straight foot and a sloping top, seen from `out`.
func _face(a: Vector2, b: Vector2, z0: float, za: float, zb: float, out: Vector2, col: Color, collide := true, along := 0.0) -> void:
	var l := a.distance_to(b)
	if l < 0.01 or maxf(za, zb) - z0 < 0.01:
		return
	g.quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, zb, b.y), Vector3(a.x, za, a.y), Vector3(out.x, 0, out.y), col, collide,
		PackedVector2Array([Vector2(along, 0), Vector2(along + l, 0), Vector2(along + l, zb - z0), Vector2(along, za - z0)]))


## One of SIGNS on a board, `out` toward the reader.
func sign_at(word: String, c: Vector2, z: float, out: Vector2, w: float) -> void:
	var n := SIGNS.find(word)
	if n < 0:
		return
	var f := StadiumExterior.facing(c, z, out)
	x.rest.at = f
	x.rest.light = 1.0
	x.rest.box(-w * 0.5 - 0.03, w * 0.5 + 0.03, -w * 0.125 - 0.03, w * 0.125 + 0.03, 0.0, 0.05, Color(0.14, 0.15, 0.16, M.PLAIN / 255.0), M.ALL & ~M.BACK_, M.PLAIN)
	x.rest.at = Transform3D.IDENTITY
	var a := Vector2(n % 2 * 0.5, 0.125 + n / 2 * 0.125) + Vector2(0.002, 0.002)
	var b := a + Vector2(0.496, 0.121)
	var m := f * Vector3(0, 0, 0.055)
	var right := f.basis.x * w * 0.5
	var up := Vector3(0, w * 0.125, 0)
	x.signs.add([m - right - up, m + right - up, m + right + up, m - right + up], f.basis.z, [Vector2(a.x, b.y), b, Vector2(b.x, a.y), a], Vector2(0.0, 0.0))


## How high the seats of a stand are at a share t of the way back.
static func seat_z(s: Dictionary, i: int, t: float) -> float:
	var p: Array = s.p[i]
	var q := clampf(t, 0.0, 1.0) * 4.0
	var n := mini(int(q), 3)
	return lerpf(p[4 + n], p[5 + n], q - n)


static func _rise(s: Dictionary) -> float:
	var up := 0.0
	for p: Array in s.p:
		up += float(p[8]) - float(p[4])
	return up / s.p.size() / float(s.n)


## The underside of the seats.
static func _under(s: Dictionary, i: int, t: float) -> float:
	return seat_z(s, i, t) - _rise(s) * 0.5 - 0.30


func _spot(s: Dictionary, i: int, t: float) -> Vector2:
	var p: Array = s.p[i]
	return _at([lerpf(p[0], p[2], t), lerpf(p[1], p[3], t)])


## Half as wide as the ways through at a station whose floor is at z.
static func _gap_half(s: Dictionary, i: int, z: float) -> float:
	for e: Array in s.gaps:
		if int(e[0]) == i and absf(float(e[3]) - z) < 0.4:
			return float(e[4]) * 0.5
	return 0.0


## A wall under rows of seats, where they get too low to stand under: a share t of the way back.
func _low_wall(s: Dictionary, t: Array, z: float, look: Dictionary, slab := false) -> void:
	var n: int = s.p.size()
	var along := 0.0
	for i in n if s.closed else n - 1:
		var j := (i + 1) % n
		var a := _spot(s, i, t[i])
		var b := _spot(s, j, t[j])
		var l := a.distance_to(b)
		if l < 0.05:
			continue
		var e := (b - a) / l
		var out := (_spot(s, i, 1.0) - _spot(s, i, 0.0)).normalized()
		var nrm := e.orthogonal()
		nrm = nrm if nrm.dot(out) > 0.0 else -nrm
		var a2 := a + e * _gap_half(s, i, z)
		var b2 := b - e * _gap_half(s, j, z)
		var za := _under(s, i, t[i]) + 0.12
		var zb := _under(s, j, t[j]) + 0.12
		var low := z + float(look.low_h)
		_face(a2, b2, z, minf(low, za), minf(low, zb), nrm, look.low, true, along)
		if minf(za, zb) > low:
			_face(a2, b2, low, za, zb, nrm, look.wall, false, along)
		if slab:
			_face(a, b, z - SLAB - 0.05, za, zb, -nrm, look.wall, true, along)
		along += l


## Lights in a ceiling. poly: where; ex: along what they lie.
func _lamps(poly: PackedVector2Array, z: float, ex: Vector2, step := Vector2(2.7, 2.4), size := Vector2(0.60, 0.15), glow := Color(1.0, 0.97, 0.90)) -> void:
	var ey := ex.orthogonal()
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in poly:
		var f := Vector2(p.dot(ex), p.dot(ey))
		lo = lo.min(f)
		up = up.max(f)
	var n := Vector2i(((up - lo) / step).ceil()).max(Vector2i.ONE)
	for iy in n.y:
		for ix in n.x:
			var c := lo + (up - lo) * Vector2((ix + 0.5) / n.x, (iy + 0.5) / n.y)
			var pts := []
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var f := c + s * size
				var p := ex * f.x + ey * f.y
				if not Geometry2D.is_point_in_polygon(p, poly):
					break
				pts.append(Vector3(p.x, z, p.y))
			if pts.size() == 4:
				kit.quad(pts[0], pts[1], pts[2], pts[3], Vector3.DOWN, Color(glow, K.AM_LAMP / 255.0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)


## An entry of "homes" for StadiumFurnish. poly is in the frame: x along the front, y inward.
func _home(fr: InteriorBuilder.Frame, poly: PackedVector2Array, z: float, use: String, more: Dictionary) -> Dictionary:
	var s := RoomSurvey.new()
	s.id = 1000 + homes.size()
	s.role = "am_block"
	s.frame = fr
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	s.box = box
	var e := {"room": s, "k": 0, "z": z, "c": fr.to_uv(box.get_center()), "half": box.size * 0.5, "ex": fr.ex, "of": "stadium", "use": use, "home": hash(v.key), "seed": hash([v.key, use, homes.size()]),
		"poly": poly, "place": v.name, "team": team, "other": other, "sport": v.sport, "seats": int(v.seats), "keep": []}
	e.merge(more, true)
	homes.append(e)
	return e


# ------------------------------------------------------------------ rooms

func _finish(kind: String) -> Dictionary:
	var dark := team.lerp(Color(0.35, 0.36, 0.38), 0.25)
	var pale := team.lerp(Color(0.90, 0.89, 0.86), 0.78)
	var out := {"floor": S.tint(S.VCT, Color(0.74, 0.73, 0.69)), "wall": S.tint(S.PAINT, PALE), "low": PALE, "low_h": 0.0, "ceiling": S.tint(S.CEILING_2X4, Color(0.92, 0.91, 0.88)), "skirt": RoomFinish.SKIRT_NONE}
	match kind:
		"concession", "tickets":
			out.floor = S.tint(S.TERRACOTTA_FLOOR, Color(0.58, 0.40, 0.32))
			out.wall = S.tint(S.TILE_SQUARE, Color(0.90, 0.89, 0.85))
			out.low = S.tint(S.TILE_SQUARE, dark)
			out.low_h = 1.0
		"restroom":
			out.floor = S.tint(S.TILE_HEX, Color(0.70, 0.69, 0.66))
			out.wall = S.tint(S.CMU_PAINTED, PALE)
			out.low = S.tint(S.TILE_SUBWAY, pale)
			out.low_h = 1.5
		"store":
			out.floor = S.tint(S.CONCRETE_FLOOR, Color(0.60, 0.58, 0.55))
			out.wall = S.tint(S.PAINT, dark)
		"locker":
			out.floor = S.tint(S.CARPET_LOOP, dark)
			out.wall = S.tint(S.PAINT, pale)
			out.low = S.tint(S.CMU_PAINTED, dark)
			out.low_h = 1.2
		"bar":
			out.floor = S.tint(S.WIDE_PLANK, Color(0.44, 0.31, 0.21))
			out.wall = S.tint(S.BRICK_FLOOR, Color(0.52, 0.34, 0.27))
			out.low = S.tint(S.WOOD_PANEL, Color(0.42, 0.29, 0.20))
			out.low_h = 1.1
			out.ceiling = S.tint(S.TIN, Color(0.42, 0.40, 0.37))
		"weights", "trainer":
			out.floor = S.tint(S.RUBBER, Color(0.26, 0.27, 0.28))
			out.low = S.tint(S.PAINT, dark)
			out.low_h = 1.2
		"office", "media", "press":
			out.floor = S.tint(S.CARPET_TILES, Color(0.36, 0.38, 0.42))
			out.wall = S.tint(S.PAINT, Color(0.80, 0.79, 0.75))
		"equipment", "janitor", "laundry", "zamboni", "mascot":
			out.floor = S.tint(S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.56))
			out.wall = S.tint(S.CMU_PAINTED, PALE)
			out.ceiling = S.tint(S.PAINT, Color(0.80, 0.79, 0.76))
		"firstaid":
			out.wall = S.tint(S.PAINT, Color(0.88, 0.91, 0.90))
	return out


## The corners of a room's inner face.
static func _inset(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var mid := (p[0] + p[1] + p[2] + p[3]) * 0.25
	var out := PackedVector2Array()
	for q in 4:
		var l := []
		for e: Array in [[(q + 3) % 4, q], [q, (q + 1) % 4]]:
			var a := p[e[0]]
			var dir := (p[e[1]] - a).normalized()
			var n := dir.orthogonal()
			n = n if n.dot(mid - a) > 0.0 else -n
			l.append([a + n * d, dir])
		var hit: Variant = Geometry2D.line_intersects_line(l[0][0], l[0][1], l[1][0], l[1][1])
		out.append(hit if hit != null else p[q])
	return out


## A room as a box on the floor: p = front left, front right, back right, back left as one looks at it from outside; the door
## is in the front. side, back: how far its outer walls stand off from p, to close the slits between neighbours.
func _room(kind: String, p: PackedVector2Array, z: float, high: float, side: float, back: float, outer: Dictionary) -> void:
	var f := _finish(kind)
	var e := (p[1] - p[0]).normalized()
	var w := p[0].distance_to(p[1])
	var mid := (p[0] + p[1] + p[2] + p[3]) * 0.25
	var into := e.orthogonal()
	into = into if into.dot(mid - p[0]) > 0.0 else -into
	var top := z + high
	var roof := top + 0.25
	var c := (p[0] + p[1]) * 0.5
	var door: Array = DOORS[kind]
	var half := minf(w - float(door[1]), float(door[2])) * 0.5
	half = maxf(half, 0.48)
	var up := z + float(door[3])
	var q := PackedVector2Array([p[0] - e * side, p[1] + e * side, p[2] + (p[2] - p[3]).normalized() * side + into * back, p[3] - (p[2] - p[3]).normalized() * side + into * back])
	# Outside.
	for n: int in [0, 1, 3, 2]:
		var a := q[n]
		var b := q[(n + 1) % 4]
		var out := (b - a).normalized().orthogonal()
		out = out if out.dot((a + b) * 0.5 - mid) > 0.0 else -out
		if n == 0:
			_with_door(a, b, c, half, z, up, roof, out, outer)
		elif n != 2 or back < 0.1:
			g.partition(a, b, 0.0, z, roof, z, Vector3(out.x, 0, out.y), outer, true)
	g.flat(q, roof, true, S.tint(S.PAINT, Color(0.66, 0.65, 0.62)), true)
	# Inside.
	var r := _inset(p, WALL)
	for n in 4:
		var a := r[n]
		var b := r[(n + 1) % 4]
		var out := (b - a).normalized().orthogonal()
		out = out if out.dot(mid - a) > 0.0 else -out
		if n == 0:
			_with_door(a, b, c + into * WALL, half, z, up, top, out, f)
		else:
			g.partition(a, b, 0.0, z, top, z, Vector3(out.x, 0, out.y), f, true)
	g.flat(r, z + 0.008, true, f.floor, false)
	g.flat(r, top, false, f.ceiling, true)
	_lamps(r, top - 0.012, e)
	# Round the door.
	var frame := S.tint(S.F_METAL, team.lerp(Color(0.4, 0.4, 0.4), 0.2))
	for s: float in [-1.0, 1.0]:
		var a := c + e * half * s
		_face(a, a + into * WALL, z, up, up, -e * s, frame)
		g.block(PackedVector2Array([a, a + e * s * 0.07, a + e * s * 0.07 - into * 0.025, a - into * 0.025]), z, up + 0.07, frame)
	g.flat(PackedVector2Array([c - e * half, c + e * half, c + e * half + into * WALL, c - e * half + into * WALL]), up, false, frame, false)
	g.block(PackedVector2Array([c - e * half, c + e * half, c + e * half - into * 0.025, c - e * half - into * 0.025]), up, up + 0.07, frame)
	g.flat(PackedVector2Array([c - e * half, c + e * half, c + e * half + into * WALL, c - e * half + into * WALL]), z + 0.009, true, f.floor, false)
	if door[0] != "":
		var wide := minf(1.6 if roof - up < 0.62 else (2.0 if half < 1.0 else 2.6), w)
		sign_at(door[0], c - into * 0.01, (up + 0.07 + roof) * 0.5, -into, wide)
	else:
		x.show(StadiumExterior.WORD, StadiumExterior.facing(c - into * 0.01, (up + 0.07 + roof) * 0.5, -into), 0.0, 0.0, 0.02, 1.8)
	# What is in it.
	var fr := MallBuilder.frame_at(c + into * WALL, into)
	var poly := PackedVector2Array()
	for a in r:
		poly.append(fr.to_f(a))
	_home(fr, poly, z, "st_" + kind, {"high": high, "wide": w - WALL * 2.0, "door": half, "keep": [Rect2(-half - 0.1, -0.5, half * 2.0 + 0.2, 1.7)] if half < 1.0 else []})
	# And before it, at the walls beside the door.
	var beside := w * 0.5 - half - 0.12
	if beside > 0.55:
		var out_ := MallBuilder.frame_at(c, into)
		_home(out_, PackedVector2Array([Vector2(-w * 0.5, -1.0), Vector2(w * 0.5, -1.0), Vector2(w * 0.5, -0.01), Vector2(-w * 0.5, -0.01)]), z, "st_front", {"kind": kind, "keep": [Rect2(-half - 0.12, -1.0, half * 2.0 + 0.24, 1.0)], "wide": w})


## A wall from a to b with an opening of `half` to both sides of c, up to `up`.
func _with_door(a: Vector2, b: Vector2, c: Vector2, half: float, z: float, up: float, top: float, out: Vector2, f: Dictionary) -> void:
	var e := (b - a).normalized()
	var n := Vector3(out.x, 0, out.y)
	var m := (c - a).dot(e)
	g.partition(a, a + e * (m - half), 0.0, z, top, z, n, f, true)
	g.partition(a + e * (m + half), b, m + half, z, top, z, n, f, true)
	g.partition(a + e * (m - half), a + e * (m + half), m - half, up, top, z, n, f, true)


# ------------------------------------------------------------------ arenas

## Everything under an arena's roof.
func _hall(ring: PackedVector2Array) -> void:
	var h: Dictionary = v.hall
	var street: float = h.street
	var low := Stadium.low(v)
	var area := InteriorBuilder._signed_area(ring)
	var top := float(h.roof.eave) - DROP
	var way := _ring_of(h.way["in"])
	var below := _ring_of(h.below["in"]) if h.has("below") else PackedVector2Array()
	x.indoor = true
	x.way = way
	for r: Dictionary in v.rooms:
		x.keep.append(_ring_of(r.p))
	var dark := team.lerp(Color(0.32, 0.33, 0.35), 0.25)
	var ground_ := S.tint(S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.56)) if int(v.seats) > 4500 else S.tint(S.VCT, Color(0.72, 0.71, 0.67))
	var look := {"wall": S.tint(S.CMU_PAINTED, PALE), "low": S.tint(S.CMU_PAINTED, dark), "low_h": 1.2, "skirt": RoomFinish.SKIRT_NONE}
	var front := {"wall": S.tint(S.PAINT, Color(0.80, 0.79, 0.75)), "low": S.tint(S.TILE_SUBWAY, dark), "low_h": 1.05, "skirt": RoomFinish.SKIRT_NONE}
	# Floors, and the ceiling over the level below.
	var wells := []
	for f: Dictionary in v.flights:
		if f.get("well", false):
			wells.append(_well_ring(f))
	var holes := [way] if way.size() > 2 else (v.pads as Array).map(func(p): return _ring_of(p.o))
	_floor(ring, holes + wells, street, true, ground_)
	var inner := McFatExterior._grown(ring, area, -SKIN)
	if below.size() > 2:
		_floor(ring, [below], low, true, S.tint(S.CONCRETE_FLOOR, Color(0.54, 0.54, 0.53)))
		_floor(ring, [way] + wells, street - SLAB, false, S.tint(S.PAINT, Color(0.78, 0.77, 0.74)))
		for e: Array in MallBuilder.edges_of(inner, true):
			g.partition(e[0], e[1], 0.0, low, street - SLAB, low, Vector3(e[2].x, 0, e[2].y), look, true)
		_ring_lamps(below, street - SLAB - 0.012, 1.5)
	# The walls, with the ways out.
	var doors := InteriorBuilder.all_doors(plan)
	for q in ring.size():
		_outer_wall(ring, inner, area, q, doors.filter(func(d): return int(d.q) == q), street, top, look, ground_)
	# Seats and what they look at.
	x._seats()
	for s: Dictionary in v.stands:
		if s.base == "deck":
			continue
		if s.closed and s.base == "bowl":
			if way.size() == s.p.size() and s.get("under", false):
				_low_wall(s, _shares(s, way), street, look, below.size() > 2)
			if below.size() == s.p.size():
				_low_wall(s, _shares(s, below), low, look)
		elif s.has("clear"):
			var t := []
			t.resize(s.p.size())
			t.fill(float(s.clear))
			_low_wall(s, t, street, look)
	for f: Dictionary in v.fields:
		x._field(f)
	for w in wells.size():
		_well(v.flights.filter(func(f): return f.get("well", false))[w], wells[w])
	# Rooms.
	for r: Dictionary in v.rooms:
		var p := _ring_of(r.p)
		var mid := (p[0] + p[1] + p[2] + p[3]) * 0.25
		var under_: bool = v.stands.any(func(s): return s.has("floor") and Geometry2D.is_point_in_polygon(mid, Stadium.outline(s, o)))
		if under_:
			_room(r.k, p, r.z, minf(r.h, LOW), 0.0, 0.0, front)
		else:
			_room(r.k, p, r.z, minf(r.h, (street - SLAB - low - 0.27) if float(r.z) < street - 1.0 else top - street - 0.4), 0.125, 0.4 - SKIN, front if float(r.z) > street - 1.0 else look)
	for d: Array in h.doors:
		_entry(ring, area, d, street, top)
	_overhead(ring, area, low, top)


## Where a ring with a point per station runs between the front and the back of the seats.
func _shares(s: Dictionary, ring: PackedVector2Array) -> Array:
	var out := []
	for i in s.p.size():
		var a := _spot(s, i, 0.0)
		var b := _spot(s, i, 1.0)
		out.append(clampf((ring[i] - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.0, 1.0))
	return out


## Lamps on a ceiling in a ring round something.
func _ring_lamps(ring: PackedVector2Array, z: float, off: float) -> void:
	var out := McFatExterior._grown(ring, InteriorBuilder._signed_area(ring), off)
	var since := 9.0
	for q in out.size():
		var a := out[q]
		var b := out[(q + 1) % out.size()]
		since += a.distance_to(b)
		if since < 5.0:
			continue
		since = 0.0
		var c := (a + b) * 0.5
		var e := (b - a).normalized()
		var n := e.orthogonal() * 0.15
		e *= 0.6
		kit.quad(Vector3(c.x - e.x - n.x, z, c.y - e.y - n.y), Vector3(c.x + e.x - n.x, z, c.y + e.y - n.y), Vector3(c.x + e.x + n.x, z, c.y + e.y + n.y), Vector3(c.x - e.x + n.x, z, c.y - e.y + n.y), Vector3.DOWN,
			Color(1.0, 0.97, 0.90, K.AM_LAMP / 255.0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)


## The inner face of an outer wall, SKIN behind the outer one, with a pair of doors where there is one.
func _outer_wall(ring: PackedVector2Array, inner: PackedVector2Array, area: float, q: int, doors: Array, z: float, top: float, look: Dictionary, floor_: Color) -> void:
	var j := (q + 1) % ring.size()
	var a := inner[q]
	var b := inner[j]
	var e := (ring[j] - ring[q]).normalized()
	var into := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
	var n := Vector3(into.x, 0, into.y)
	var pairs := []
	doors.sort_custom(func(p, s): return float(p.s) < float(s.s))
	for d: Dictionary in doors:
		var s0 := float(d.s)
		var s1 := s0 + InteriorBuilder.door_w(d)
		if not pairs.is_empty() and s0 - float(pairs[-1][-1][1]) < 1.0:
			pairs[-1].append([s0, s1])
		else:
			pairs.append([[s0, s1]])
	var from := (ring[q] - a).dot(e)          # where the wall's own meters begin
	var at_ := 0.0
	var long_ := a.distance_to(b)
	var up := z + InteriorBuilder.DOOR_H
	for pair: Array in pairs:
		var x0 := from + float(pair[0][0])
		var x1 := from + float(pair[-1][1])
		_tall(a + e * at_, a + e * x0, at_, z, z, top, n, look)
		_tall(a + e * x0, a + e * x1, x0, z, up, top, n, look)
		at_ = x1
		var p := ring[q] + e * float(pair[0][0])
		var r := ring[q] + e * float(pair[-1][1])
		_face(p, a + e * x0, z, up, up, e, look.wall)
		_face(r, a + e * x1, z, up, up, -e, look.wall)
		g.flat(PackedVector2Array([p, r, a + e * x1, a + e * x0]), up, false, look.wall, false)
		for m in pair.size() - 1:
			# Between two doors.
			var c := ring[q] + e * float(pair[m][1])
			var d := ring[q] + e * float(pair[m + 1][0])
			g.partition(c, d, 0.0, z, up, z, n, look, true)
	_tall(a + e * at_, b, at_, z, z, top, n, look)


## A wall of an arena from `from` up to the roof: light where people are, a stripe in the team's color, dark above.
func _tall(a: Vector2, b: Vector2, along: float, z: float, from: float, top: float, n: Vector3, look: Dictionary) -> void:
	if top - z < 6.0:
		g.partition(a, b, along, from, top, z, n, look, true)
		return
	var paint := {"wall": S.tint(S.PAINT, team.lerp(Color(0.4, 0.4, 0.4), 0.15)), "low": PALE, "low_h": 0.0, "skirt": RoomFinish.SKIRT_NONE}
	var dark := {"wall": S.tint(S.CMU_PAINTED, Color(0.42, 0.42, 0.44).lerp(team, 0.12)), "low": PALE, "low_h": 0.0, "skirt": RoomFinish.SKIRT_NONE}
	g.partition(a, b, along, from, z + 4.2, z, n, look, true)
	g.partition(a, b, along, z + 4.2, z + 4.8, z, n, paint, true)
	g.partition(a, b, along, z + 4.8, top, z, n, dark, true)


## Just inside the doors.
func _entry(ring: PackedVector2Array, area: float, d: Array, z: float, top: float) -> void:
	var p0 := ring[int(d[0])]
	var e := (ring[(int(d[0]) + 1) % ring.size()] - p0).normalized()
	var into := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
	var c := p0 + e * float(d[1]) + into * SKIN
	var fr := MallBuilder.frame_at(c, into)
	_home(fr, PackedVector2Array([Vector2(-2.35, 0.0), Vector2(2.35, 0.0), Vector2(2.35, 5.0), Vector2(-2.35, 5.0)]), z, "st_entry", {"keep": [Rect2(-1.3, 0.0, 2.6, 1.7)]})
	var f := StadiumExterior.facing(c + into * 0.01, z, into)
	if top - z > 3.6:
		x.show(StadiumExterior.NAME, f, 0.0, 2.95, 0.03, minf(4.4, (top - z - 2.5) * 4.0))


# ------------------------------------------------------------------ stairs down

func _well_ring(f: Dictionary) -> PackedVector2Array:
	var a := _at(f.a)
	var b := _at(f.b)
	var e := (a - b).normalized()
	var s := e.orthogonal() * (float(f.w) * 0.5 + 0.04)
	return PackedVector2Array([b - s, b + s, a + s, a - s])


## Rails round the hole, and the edges of the floor.
func _well(f: Dictionary, ring: PackedVector2Array) -> void:
	var z: float = f.z1
	var mid := (ring[0] + ring[2]) * 0.5
	var col := S.tint(S.CONCRETE_FLOOR, Color(0.52, 0.51, 0.49))
	for q in 4:
		var a := ring[q]
		var b := ring[(q + 1) % 4]
		var n := (b - a).normalized().orthogonal()
		n = n if n.dot(mid - a) > 0.0 else -n
		_face(a, b, z - SLAB - 0.05, z, z, n, col, false)
		if q > 0:
			_rail(a, b, z)


func _rail(a: Vector2, b: Vector2, z: float) -> void:
	var col := S.tint(S.F_METAL, team.lerp(Color(0.4, 0.4, 0.4), 0.2))
	var l := a.distance_to(b)
	for y: float in [0.55, 1.05]:
		Cellar.bar(g, Vector3(a.x, z + y, a.y), Vector3(b.x, z + y, b.y), 0.05, 0.05, col)
	var n := maxi(1, roundi(l / 1.6))
	for i in n + 1:
		var c := a.lerp(b, float(i) / n)
		Cellar.bar(g, Vector3(c.x, z, c.y), Vector3(c.x, z + 1.05, c.y), 0.05, 0.05, col)
	g.col.append_array([Vector3(a.x, z, a.y), Vector3(b.x, z, b.y), Vector3(b.x, z + 1.08, b.y), Vector3(a.x, z, a.y), Vector3(b.x, z + 1.08, b.y), Vector3(a.x, z + 1.08, a.y)])


# ------------------------------------------------------------------ over their heads

## How high the ceiling is over a point.
func _ceiling(p: Vector2, ring: PackedVector2Array, mid: Vector2) -> float:
	var r: Dictionary = v.hall.roof
	var eave := float(r.eave) - DROP
	var ridge := float(r.ridge) - DROP
	match String(r.k):
		"gable", "vault":
			var d := Vector2(float(r.d[0]), -float(r.d[1])).normalized()
			var a := Vector2(-d.y, d.x)
			var lo := INF
			var hi := -INF
			for q in ring:
				lo = minf(lo, q.dot(a))
				hi = maxf(hi, q.dot(a))
			var u := clampf(absf(p.dot(a) - (lo + hi) * 0.5) / ((hi - lo) * 0.5), 0.0, 1.0)
			return eave + (ridge - eave) * ((1.0 - u) if r.k == "gable" else 1.0 - u * u)
		"dome", "mansard":
			var d := p - mid
			if d.length() < 0.5:
				return ridge
			var edge := 1e9
			for q in ring.size():
				var hit: Variant = Geometry2D.segment_intersects_segment(mid, mid + d.normalized() * 2000.0, ring[q], ring[(q + 1) % ring.size()])
				if hit != null:
					edge = minf(edge, mid.distance_to(hit))
			var f := clampf(d.length() / edge, 0.0, 1.0)
			if r.k == "dome":
				return eave + (ridge - eave) * (1.0 - f * f) - 0.25
			return minf(ridge, eave + (ridge - eave) * (edge - d.length()) / maxf(float(r.slope), 0.5))
	return eave


func _overhead(ring: PackedVector2Array, _area: float, low: float, top: float) -> void:
	var h: Dictionary = v.hall
	var tent: bool = v.key == "superior"
	var mid := Vector2.ZERO
	for p in ring:
		mid += p / ring.size()
	var under_ := S.tint(S.METAL_DECK, Color(0.50, 0.50, 0.50)) if not tent else S.tint(S.F_FABRIC, Color(0.93, 0.92, 0.88))
	x.rest.light = 0.55 if not tent else 0.95
	StadiumExterior.roof(x.rest, h.roof, ring, false, DROP, under_, S.tint(S.CMU_PAINTED, Color(0.42, 0.42, 0.44).lerp(team, 0.12)))
	# The highest seat decides how deep the trusses may be.
	var most := low
	for s: Dictionary in v.stands:
		for i in s.p.size():
			most = maxf(most, float(s.p[i][8]))
	var d := Vector2.ZERO
	var long_ := 0.0
	for q in ring.size():
		var e := ring[(q + 1) % ring.size()] - ring[q]
		if e.length() > long_:
			long_ = e.length()
			d = e.normalized()
	if h.roof.has("d"):
		d = Vector2(float(h.roof.d[0]), -float(h.roof.d[1])).normalized()
	var across := d.orthogonal()
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in ring:
		var q := Vector2(p.dot(d), p.dot(across))
		lo = lo.min(q)
		up = up.max(q)
	var steel := Color(0.52, 0.54, 0.56, M.PLAIN / 255.0)
	var many := clampi(roundi((up.x - lo.x) / 10.0), 2, 16)
	var deep := clampf(top - most - 2.7, 0.0, 2.2)
	x.rest.light = 0.62
	if not tent and deep > 0.35:
		for k_ in many:
			var s := lerpf(lo.x, up.x, (k_ + 0.5) / many)
			for line: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([d * s + across * (lo.y - 5.0), d * s + across * (up.y + 5.0)]), ring):
				var a := line[0]
				var b := line[-1]
				var n := maxi(2, roundi(a.distance_to(b) / 5.0))
				var last := []
				for i in n + 1:
					var p := a.lerp(b, clampf(float(i) / n, 0.004, 0.996))
					var y := _ceiling(p, ring, mid) - 0.12
					var now := [Vector3(p.x, y, p.y), Vector3(p.x, y - deep, p.y)]
					if not last.is_empty():
						x.rest.rod(last[0], now[0], 0.09, steel)
						x.rest.rod(last[1], now[1], 0.09, steel)
						x.rest.rod(last[i % 2], now[1 - i % 2], 0.05, steel)
					last = now
	# Lamps under them.
	var step := Vector2((up.x - lo.x) / maxf(1.0, roundf((up.x - lo.x) / 10.0)), (up.y - lo.y) / maxf(1.0, roundf((up.y - lo.y) / 9.0)))
	var u := lo.x + step.x * 0.5
	while u < up.x:
		var w := lo.y + step.y * 0.5
		while w < up.y:
			var p := d * u + across * w
			if Geometry2D.is_point_in_polygon(p, ring) and Mall.away(p, ring) <= 0.0:
				var y := _ceiling(p, ring, mid) - deep - 0.35
				x.rest.at = Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(p.x, y, p.y))
				x.rest.light = 0.6
				x.rest.box(-0.75, 0.75, 0.0, 0.14, -0.35, 0.35, steel, M.ALL & ~M.BOTTOM, M.PLAIN)
				x.rest.light = 1.9
				x.rest.box(-0.70, 0.70, -0.01, 0.0, -0.30, 0.30, Color(1.0, 0.98, 0.94, M.PLAIN / 255.0), M.BOTTOM, M.PLAIN)
			w += step.y
		u += step.x
	x.rest.at = Transform3D.IDENTITY
	x.rest.light = 1.0
	var f: Dictionary = v.fields[0]
	var c := x.at(f.c)
	var over := _ceiling(c, ring, mid) - deep
	if int(v.seats) > 4500 and f.k in ["hockey", "basketball"] and over - low > 11.5:
		_cube(f, c, low + clampf((over - low) * 0.5, 7.5, 13.0), over, clampf(sqrt(float(v.seats)) * 0.055, 3.6, 7.6))
	elif f.k == "football" and over - low > 20.0:
		for way: float in [-1.0, 1.0]:
			_hung_board(f, way, low + 15.0, over)
	_wall_boards(ring, f, top)
	_flags(ring, mid, f, deep, most)


## The scoreboard over the middle.
func _cube(f: Dictionary, c: Vector2, y: float, over: float, w: float) -> void:
	var d := (x.from_field(f, 1.0, 0.0) - x.from_field(f, 0.0, 0.0)).normalized()
	var dark := Color(0.11, 0.12, 0.13, M.PLAIN / 255.0)
	var h := w * 0.62
	for q in 4:
		var n := d.rotated(PI * 0.5 * q)
		var fr := StadiumExterior.facing(c + n * w * 0.5, y, n)
		x.rest.at = fr
		x.rest.box(-w * 0.5, w * 0.5, 0.0, h, -0.2, 0.0, dark, M.ALL, M.PLAIN)
		x.rest.box(-w * 0.52, w * 0.52, h, h + w * 0.24, -0.2, 0.12, Color(team, M.PLAIN / 255.0), M.ALL, M.PLAIN)
		x.rest.box(-w * 0.44, w * 0.44, -w * 0.16, 0.0, -0.6, -0.1, Color(team, M.PLAIN / 255.0), M.ALL, M.PLAIN)
		x.rest.at = Transform3D.IDENTITY
		x.show(StadiumExterior.FACE, fr, 0.0, h * 0.5, 0.02, h * 0.92)
		x.show(StadiumExterior.LOGO, fr, -w * 0.39, h * 0.5, 0.02, w * 0.19)
		x.show(StadiumExterior.LOGO, fr, w * 0.39, h * 0.5, 0.02, w * 0.19)
		x.show(StadiumExterior.NAME, fr, 0.0, h + w * 0.12, 0.14, w * 0.90)
		x.show(StadiumExterior.WORD, fr, 0.0, -w * 0.08, -0.08, w * 0.58)
	var low := PackedVector2Array()
	for q in 4:
		low.append(c + d.rotated(PI * 0.5 * q + PI * 0.25) * w * 0.70)
	x.rest.flat(low, y, false, dark, M.PLAIN)
	x.rest.flat(low, y + h + w * 0.24, true, dark, M.PLAIN)
	for p in low:
		var q := c.lerp(p, 0.8)
		x.rest.rod(Vector3(q.x, y + h, q.y), Vector3(q.x, over + 1.0, q.y), 0.05, Color(0.5, 0.52, 0.54, M.PLAIN / 255.0))


func _hung_board(f: Dictionary, way: float, y: float, over: float) -> void:
	var p := x.from_field(f, way * (float(f.l) * 0.5 + 2.0), 0.0)
	var n := (x.from_field(f, 0.0, 0.0) - p).normalized()
	for side: float in [1.0, -1.0]:
		var fr := StadiumExterior.facing(p + n * side * 0.35, y, n * side)
		x.rest.at = fr
		x.rest.box(-15.0, 15.0, 0.0, 6.6, -0.35, 0.0, Color(0.11, 0.12, 0.13, M.PLAIN / 255.0), M.ALL, M.PLAIN)
		x.rest.box(-15.2, 15.2, 6.6, 7.1, -0.35, 0.15, Color(team, M.PLAIN / 255.0), M.ALL, M.PLAIN)
		x.rest.at = Transform3D.IDENTITY
		x.show(StadiumExterior.FACE, fr, 0.0, 3.3, 0.03, 6.2)
		for s: float in [-1.0, 1.0]:
			x.show(StadiumExterior.LOGO, fr, s * 6.0, 3.3, 0.03, 5.2)
			x.show(StadiumExterior.WORD, fr, s * 11.8, 3.3, 0.03, 5.8)
	var e := n.orthogonal()
	for s: float in [-12.0, -4.0, 4.0, 12.0]:
		var q := p + e * s
		x.rest.rod(Vector3(q.x, y + 7.0, q.y), Vector3(q.x, over + 1.0, q.y), 0.08, Color(0.5, 0.52, 0.54, M.PLAIN / 255.0))


## Scoreboards on the walls behind both ends.
func _wall_boards(ring: PackedVector2Array, f: Dictionary, top: float) -> void:
	var street: float = v.hall.street
	if top - street < 5.2:
		return
	var c := x.at(f.c)
	for way: float in [-1.0, 1.0]:
		var d := (x.from_field(f, way, 0.0) - c).normalized()
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			var hit: Variant = Geometry2D.segment_intersects_segment(c, c + d * 400.0, a, b)
			if hit == null:
				continue
			var n := (b - a).normalized().orthogonal()
			n = n if n.dot(d) < 0.0 else -n
			var size := clampf((top - street - 3.6) * 0.7, 1.4, 4.2)
			var fr := StadiumExterior.facing((hit as Vector2) + n * (SKIN + 0.02), top - 0.35 - size, n)
			x.rest.at = fr
			x.rest.box(-size * 1.35, size * 1.35, -0.12, size + 0.12, 0.0, 0.16, Color(0.12, 0.13, 0.14, M.PLAIN / 255.0), M.ALL, M.PLAIN)
			x.rest.at = Transform3D.IDENTITY
			x.show(StadiumExterior.FACE, fr, 0.0, size * 0.5, 0.18, size * 0.96)
			for s: float in [-1.0, 1.0]:
				x.show(StadiumExterior.LOGO, fr, s * size * 0.92, size * 0.5, 0.18, size * 0.72)
			break


## Flags under the roof for everything they ever won.
func _flags(ring: PackedVector2Array, mid: Vector2, f: Dictionary, deep: float, _most: float) -> void:
	var n := clampi(int(v.seats) / 1200, 2, 8)
	var low := Stadium.low(v)
	for way: float in [-1.0, 1.0]:
		var d := (x.from_field(f, way, 0.0) - x.from_field(f, 0.0, 0.0)).normalized()
		for q in n:
			var p := x.from_field(f, way * (float(f.l) * 0.5 - 1.0), (q - (n - 1) * 0.5) * 2.9)
			if not Geometry2D.is_point_in_polygon(p, ring):
				continue
			var y := _ceiling(p, ring, mid) - deep - 0.15
			var h := clampf((y - low) * 0.26, 1.6, 4.4)
			if y - h - low < 5.0:
				continue
			var w := minf(h * 0.56, 2.4)
			var col := team if q % 2 == 0 else other
			for side: float in [-1.0, 1.0]:
				var fr := StadiumExterior.facing(p, y - h, d * side)
				x.rest.at = fr
				x.rest.face(Vector3(-w * 0.5, 0, 0.02), Vector3(w * 0.5, 0, 0.02), Vector3(w * 0.5, h, 0.02), Vector3(-w * 0.5, h, 0.02), Vector3.BACK, Color(col, S.F_FABRIC / 255.0))
				x.rest.at = Transform3D.IDENTITY
				x.show(StadiumExterior.LOGO, fr, 0.0, h * 0.62, 0.035, w * 0.78)
				x.show(StadiumExterior.WORD, fr, 0.0, h * 0.20, 0.035, w * 0.86)


# ------------------------------------------------------------------ under the stands

func _under_stand(n: int) -> void:
	var s: Dictionary = v.stands[n]
	var z: float = s.floor
	var clear: float = s.clear
	var dark := team.lerp(Color(0.32, 0.33, 0.35), 0.25)
	var look := {"wall": S.tint(S.CMU_PAINTED, PALE), "low": S.tint(S.CMU_PAINTED, dark), "low_h": 1.2, "skirt": RoomFinish.SKIRT_NONE}
	var ground_ := S.tint(S.CONCRETE_FLOOR, Color(0.60, 0.59, 0.56))
	var count: int = s.p.size()
	var gates := {}
	for e: Array in s.gates:
		gates[int(e[0])] = float(e[1]) * 0.5
	var walk: float = s.get("walk", 0.0)
	var deep := _spot(s, count / 2, 0.0).distance_to(_spot(s, count / 2, 1.0))
	for i in count - 1:
		var a := _spot(s, i, clear)
		var b := _spot(s, i + 1, clear)
		var c := _spot(s, i + 1, 1.0)
		var d := _spot(s, i, 1.0)
		g.flat(PackedVector2Array([a, b, c, d]), z, true, ground_, true)
		# The back wall's inner side.
		var e := (c - d).normalized()
		var into := e.orthogonal()
		into = into if into.dot(a - d) > 0.0 else -into
		var p := d + into * StadiumStands.THICK
		var q := c + into * StadiumStands.THICK
		var a2 := p + e * float(gates.get(i, 0.0))
		var b2 := q - e * float(gates.get(i + 1, 0.0))
		_face(a2, b2, z, z + 1.2, z + 1.2, into, look.low)
		_face(a2, b2, z + 1.2, _under(s, i, 1.0) + 0.1, _under(s, i + 1, 1.0) + 0.1, into, look.wall)
		for m: Array in [[i, d, p, a2, e], [i + 1, c, q, b2, -e]]:
			if gates.has(m[0]):
				# Beside and over the gate.
				var up := z + 2.5
				_face(m[3], (m[3] as Vector2) - into * StadiumStands.THICK, z, up, up, -(m[4] as Vector2), look.wall)
				_face(m[2], m[3], up, _under(s, m[0], 1.0) + 0.1, _under(s, m[0], 1.0) + 0.1, into, look.wall)
		# A lamp over the way along the back.
		if walk > 0.0:
			var m := (p + q) * 0.5 + into * walk * 0.45
			var y := z + 2.75
			var h := e * 0.6
			var w := into * 0.09
			kit.quad(Vector3(m.x - h.x - w.x, y, m.y - h.y - w.y), Vector3(m.x + h.x - w.x, y, m.y + h.y - w.y), Vector3(m.x + h.x + w.x, y, m.y + h.y + w.y), Vector3(m.x - h.x + w.x, y, m.y - h.y + w.y), Vector3.DOWN,
				Color(1.0, 0.97, 0.90, K.AM_LAMP / 255.0), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
			var up_ := minf(_under(s, i, 1.0), _under(s, i + 1, 1.0)) - y
			for t: float in [-0.8, 0.8]:
				kit.rod(Vector3(m.x + h.x * t, y + 0.02, m.y + h.y * t), Vector3(m.x + h.x * t, y + maxf(up_, 0.1), m.y + h.y * t), 0.012, Color(0.5, 0.5, 0.5, K.STEEL / 255.0), 4)
	var t := []
	t.resize(count)
	t.fill(clear)
	_low_wall(s, t, z, look)
	for i: int in [0, count - 1]:
		var a := _spot(s, i, clear)
		var b := _spot(s, i, 1.0)
		var n_ := (b - a).normalized().orthogonal()
		n_ = n_ if n_.dot(_spot(s, count / 2, 0.8) - a) > 0.0 else -n_
		_face(a + n_ * StadiumStands.THICK, b + n_ * StadiumStands.THICK, z, _under(s, i, clear) + 0.1, _under(s, i, 1.0) + 0.1, n_, look.wall)
	# The rooms.
	var ring := Stadium.outline(s, o)
	for r: Dictionary in v.rooms:
		var p := _ring_of(r.p)
		var mid := (p[0] + p[1] + p[2] + p[3]) * 0.25
		if not Geometry2D.is_point_in_polygon(mid, ring):
			continue
		if walk <= 0.0:
			# No way along the back: the door is at the side, by the way to the seats.
			var best := -1
			var near := 2.2
			for q: int in [1, 3]:
				var m := (p[q] + p[(q + 1) % 4]) * 0.5
				for i: int in s.gates.map(func(e): return int(e[0])):
					var a := _spot(s, i, 0.0)
					var e := (_spot(s, i, 1.0) - a).normalized()
					var off := absf((m - a).cross(e))
					if off < near:
						near = off
						best = q
			if best < 0:
				continue
			p = PackedVector2Array([p[best], p[(best + 1) % 4], p[(best + 2) % 4], p[(best + 3) % 4]])
		_room(r.k, p, z, minf(r.h, LOW), 0.0, 0.0, look)


# ------------------------------------------------------------------ press boxes

## Where one gets into a press box: {"stand", "station", "at": meters along its front from the left end as in "p"}, or {}.
static func box_door(v_: Dictionary, n: int) -> Dictionary:
	var p: Array = v_.boxes[n].p
	var a := Vector2(p[0][0], p[0][1])
	var b := Vector2(p[1][0], p[1][1])
	var e := (b - a).normalized()
	var w := a.distance_to(b)
	var out := (a - Vector2(p[3][0], p[3][1])).normalized()
	var best := {}
	var most := INF
	for m in v_.stands.size():
		var s: Dictionary = v_.stands[m]
		for i in s.p.size():
			if not s.closed and (i == 0 or i == s.p.size() - 1):
				continue
			var q := Vector2(s.p[i][2], s.p[i][3])
			var t := (q - a).dot(e)
			var far := (q - a).dot(out)
			if t < 0.9 or t > w - 0.9 or far < -0.5 or far > 14.0 or absf(float(s.p[i][8]) - float(v_.boxes[n].z)) > 1.2:
				continue
			# As near to an end as can be.
			var score := minf(t, w - t) + far
			if score < most:
				most = score
				best = {"stand": m, "station": i, "at": t, "far": far}
	return best


func _press_box(n: int) -> void:
	var b: Dictionary = v.boxes[n]
	var p := _ring_of(b.p)
	var z: float = b.z
	var levels: int = b.n
	var f := _finish("press")
	var e := (p[1] - p[0]).normalized()
	var w := p[0].distance_to(p[1])
	var into := (p[3] - p[0]).normalized()
	var deep := p[0].distance_to(p[3])
	var r := _inset(p, 0.21)
	var mid := (p[0] + p[2]) * 0.5
	var door := box_door(v, n)
	# Stairs to the floors above, along the back wall at the end away from the door.
	var stairs := levels > 1 and deep > 6.0 and w > 11.0
	var flip: bool = float(door.get("at", 0.0)) > w * 0.5
	var run := 5.0
	var well := PackedVector2Array()
	if stairs:
		var from := (p[3] if flip else p[2]) - into * 0.25 + (e if flip else -e) * 0.9
		var dir := e if flip else -e
		well = PackedVector2Array([from, from + dir * run, from + dir * run - into * 1.1, from - into * 1.1])
	for l in levels if stairs else 1:
		var y := z + l * 3.2
		var top := y + 2.93
		_floor(r, [well] if stairs and l > 0 else [], y, true, f.floor)
		_floor(r, [well] if stairs and l < levels - 1 else [], top, false, f.ceiling)
		for q in 4:
			var a := r[q]
			var c := r[(q + 1) % 4]
			var nrm := (c - a).normalized().orthogonal()
			nrm = nrm if nrm.dot(mid - a) > 0.0 else -nrm
			var n3 := Vector3(nrm.x, 0, nrm.y)
			if q > 0:
				g.partition(a, c, 0.0, y, top, y, n3, f, true)
				continue
			# The long window, with a door in it on the lowest floor.
			var cuts := [[0.0, a.distance_to(c)]]
			if l == 0 and not door.is_empty():
				var t := float(door.at) - 0.21
				cuts = [[0.0, t - 0.55], [t + 0.55, a.distance_to(c)]]
			for s: Array in cuts:
				if s[1] - s[0] < 0.05:
					continue
				g.partition(a + e * s[0], a + e * s[1], s[0], y, y + 0.95, y, n3, f, true)
			g.partition(a, c, 0.0, y + 2.55, top, y, n3, f, true)
		_lamps(r, top - 0.012, e, Vector2(3.0, 2.6))
		if stairs and l < levels - 1:
			_box_stairs(well, y, 3.2, e if flip else -e, into)
		if stairs and l > 0:
			for q: int in [1, 2]:
				_rail(well[q], well[(q + 1) % 4], y)
		var fr := MallBuilder.frame_at(p[0] + e * w * 0.5 + into * 0.21, into)
		var poly := PackedVector2Array()
		for a in r:
			poly.append(fr.to_f(a))
		var keep := []
		if stairs:
			keep.append(MallBuilder._box_in(fr, well).grow(0.5))
		if l == 0 and not door.is_empty():
			var c := fr.to_f(p[0] + e * float(door.at) + into * 0.21)
			keep.append(Rect2(c.x - 0.6, -0.5, 1.2, deep))
		# In pieces: they are long.
		var parts := maxi(1, roundi(w / 14.0))
		for q in parts:
			var x0 := -w * 0.5 + 0.21 + (w - 0.42) * q / parts
			var x1 := -w * 0.5 + 0.21 + (w - 0.42) * (q + 1) / parts
			_home(fr, PackedVector2Array([Vector2(x0, 0.0), Vector2(x1, 0.0), Vector2(x1, deep - 0.42), Vector2(x0, deep - 0.42)]), y, "st_press", {"high": 2.9, "wide": x1 - x0, "keep": keep, "level": l, "last": q == parts - 1})


func _box_stairs(well: PackedVector2Array, z: float, high: float, dir: Vector2, into: Vector2) -> void:
	var n := 18
	var foot := well[1] - into * 0.55
	var run := well[0].distance_to(well[1])
	var col := S.tint(S.CONCRETE_FLOOR, Color(0.50, 0.49, 0.47))
	var half := into * 0.53
	for i in n:
		var a := foot - dir * (run * i / n)
		var b := foot - dir * (run * (i + 1) / n)
		var y := z + high * (i + 1) / n
		g.block(PackedVector2Array([a - half, a + half, b + half, b - half]), maxf(z, y - 0.4), y, col)
	var q := foot - dir * run
	g.col.append_array([Vector3(foot.x - half.x, z, foot.y - half.y), Vector3(foot.x + half.x, z, foot.y + half.y), Vector3(q.x + half.x, z + high, q.y + half.y),
		Vector3(foot.x - half.x, z, foot.y - half.y), Vector3(q.x + half.x, z + high, q.y + half.y), Vector3(q.x - half.x, z + high, q.y - half.y)])
