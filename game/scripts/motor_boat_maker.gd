class_name MotorBoatMaker
extends BoatMaker
## Builds the boats with a motor from the numbers in BoatCatalog: hull, inside, seats, console, windshield, motor, propeller and
## steering wheel, and what one bumps into. Flat panels with hard edges, drawn with boat.gdshader. -Z is the bow, the origin lies on
## the bottom in the middle. Safe on worker threads.

const WALL := 0.05                   ## how thick the sides are
const MAKES := [["Murkury", Color(0.07, 0.07, 0.075), Color(0.62, 0.62, 0.64)], ["Yamahaha", Color(0.27, 0.31, 0.37), Color(0.10, 0.11, 0.13)],
	["Evenruder", Color(0.84, 0.84, 0.82), Color(0.12, 0.22, 0.48)], ["Honduh", Color(0.55, 0.57, 0.58), Color(0.62, 0.09, 0.07)]]
const NAVY := Color(0.10, 0.16, 0.30)

var solids: Array[AABB] = []         ## what one can't walk through, apart from the hull
var fixed: Array[AABB] = []          ## seats and the like one walks through, but nothing can be put there
var panes: BoatMaker                 ## the windows, a mesh of their own
var number := 0


static func of(id: String) -> MotorBoatMaker:
	var m := MotorBoatMaker.new()
	m.s = BoatCatalog.ALL[id]
	m.half = float(m.s.long) * 0.5
	m.panes = BoatMaker.new()
	return m


## [near, far, windows or null, motor, propeller, steering wheel or null]
static func all(id: String, look: int, seed_: int) -> Array:
	var near := of(id)
	near._draw(look, seed_)
	var far := of(id)
	far.fine = false
	far._draw(look, seed_)
	var make: Array = MAKES[seed_ % MAKES.size()]
	return [near.mesh(), far.mesh(), near.panes.mesh() if not near.panes.idx.is_empty() else null, motor(id, make), propeller(id), _wheel() if near.s.has("wheel") else null]


static func make_of(seed_: int) -> String:
	return MAKES[seed_ % MAKES.size()][0]


func _draw(look: int, seed_: int) -> void:
	number = seed_
	var colors: Array = s.looks[look]
	if s.build == "pontoon":
		_pontoon(colors)
	else:
		_hull(colors, float(seed_ % 100) / 100.0 < float(s.get("camo", 0.0)))


# ------------------------------------------------------------------ the shape of a hull

func beam(u: float) -> float:
	var w := float(s.wide) * 0.5
	if u > 0.0:
		return w * (1.0 - (1.0 - float(s.get("transom", 1.0))) * pow(u, 2.4))
	if s.build == "jon":
		return w * (1.0 - 0.28 * pow(-u, 2.2))
	if s.build == "pontoon":
		return w
	return w * pow(maxf(1.0 - pow(-u, float(s.full)), 0.0), float(s.blunt))


func sheer(u: float) -> float:
	return lerpf(float(s.deep), float(s.bow), pow(maxf(-u, 0.0), 1.8))


func keel(u: float) -> float:
	if u >= 0.0:
		return 0.0
	if s.build == "jon":
		return 0.60 * sheer(-1.0) * pow(maxf(-u - 0.45, 0.0) / 0.55, 1.5)
	var from := 1.0 - clampf(float(s.bow) * 1.7 / half, 0.2, 0.62)
	var f := maxf(-u - from, 0.0) / (1.0 - from)
	return (sheer(u) * 0.97) * (1.0 - sqrt(maxf(1.0 - f * f, 0.0)))


## The edge between the bottom and the side: [x, y].
func chine(u: float) -> Vector2:
	var fore := maxf(-u, 0.0)
	return Vector2(beam(u) * float(s.chine) * lerpf(1.0, 0.74, fore * fore), minf(keel(u) + float(s.dead) * (1.0 + 1.3 * pow(fore, 1.5)), sheer(u) - 0.03))


func skin(u: float, t: float) -> Vector3:
	if s.build == "pontoon":
		return Vector3(float(s.wide) * 0.5 * minf(t * 2.0, 1.0), float(s.floor) * maxf(t * 2.0 - 1.0, 0.0), u * half)
	var c_ := chine(u)
	if t < 0.4:
		return Vector3(c_.x * t / 0.4, lerpf(keel(u), c_.y, t / 0.4), u * half)
	var f := (t - 0.4) / 0.6
	return Vector3(lerpf(c_.x, beam(u), f), lerpf(c_.y, sheer(u), f), u * half)


## Half the width of the outside at a height.
func side_at(u: float, y: float) -> float:
	var c_ := chine(u)
	if y <= c_.y:
		return c_.x * clampf((y - keel(u)) / maxf(c_.y - keel(u), 0.001), 0.0, 1.0)
	return lerpf(c_.x, beam(u), clampf((y - c_.y) / maxf(sheer(u) - c_.y, 0.001), 0.0, 1.0))


func _in(u: float, y: float) -> float:
	return maxf(side_at(u, y) - WALL, 0.0)


## Height of the mount of the motor over the bottom, and of the propeller.
static func mount_of(id: String) -> Vector2:
	var b: Dictionary = BoatCatalog.ALL[id]
	return Vector2(minf(float(b.deep), 0.62), -0.11 if int(b["class"]) == 0 else -0.17)


# ------------------------------------------------------------------ what one bumps into

static var _shapes := {}
static var _fixed := {}
static func shapes_of(id: String) -> Array:
	if not _shapes.has(id):
		var m := of(id)
		m.fine = false
		m._draw(0, 0)
		_fixed[id] = m.fixed
		_shapes[id] = m._hulls()
	return _shapes[id]


static func _convex(points: Array) -> ConvexPolygonShape3D:
	var h := ConvexPolygonShape3D.new()
	h.points = PackedVector3Array(points)
	return h


func _hulls() -> Array:
	var out := []
	for b in solids:
		out.append(_convex(range(8).map(func(k): return b.get_endpoint(k))))
	if s.build == "pontoon":
		for x: float in _tubes():
			var r: float = s.tube
			var p := []
			for e: float in [-1.0, 1.0]:
				p.append_array([Vector3(x + e * r * 0.6, 0.0, -half + 0.75), Vector3(x + e * r * 0.6, 0.0, half - 0.1), Vector3(x + e * r, r, -half + 0.4), Vector3(x + e * r, r, half - 0.1),
					Vector3(x + e * r * 0.5, float(s.floor) - 0.1, -half + 0.1), Vector3(x + e * r * 0.5, float(s.floor) - 0.1, half - 0.1)])
			out.append(_convex(p))
		return out
	var front := _front()
	var floor_y: float = s.floor
	var low := []
	for u: float in [front, front * 0.5, 0.0, 0.5, 0.995]:
		var c_ := chine(u)
		for e: float in [-1.0, 1.0]:
			low.append_array([Vector3(0, keel(u), u * half), Vector3(e * side_at(u, minf(c_.y, floor_y)), minf(c_.y, floor_y), u * half), Vector3(e * side_at(u, floor_y), floor_y, u * half)])
	out.append(_convex(low))
	var fore := []
	for u: float in [-0.985, -0.8, lerpf(front, -0.8, 0.5), front]:
		var c_ := chine(u)
		var top := _deck_y(u)
		for e: float in [-1.0, 1.0]:
			fore.append_array([Vector3(0, keel(u), u * half), Vector3(e * c_.x, c_.y, u * half), Vector3(e * side_at(u, top), top, u * half)])
	out.append(_convex(fore))
	var us := [-0.985, lerpf(front, -0.985, 0.5), front, front * 0.4, 0.3, 0.995]
	for k in us.size() - 1:
		for e: float in [-1.0, 1.0]:
			var p := []
			for u: float in [us[k], us[k + 1]]:
				var y0: float = floor_y if u >= front - 0.001 else _deck_y(u)
				var top := sheer(u)
				if top - y0 < 0.04:
					top = y0 + 0.04
				p.append_array([Vector3(e * side_at(u, y0), y0 - 0.02, u * half), Vector3(e * maxf(side_at(u, y0) - 0.07, 0.0), y0 - 0.02, u * half), Vector3(e * beam(u), top, u * half), Vector3(e * maxf(beam(u) - 0.07, 0.0), top, u * half)])
			out.append(_convex(p))
	var w := beam(1.0)
	out.append(_convex([Vector3(-w, floor_y - 0.02, half), Vector3(w, floor_y - 0.02, half), Vector3(-w, sheer(1.0), half), Vector3(w, sheer(1.0), half),
		Vector3(-w, floor_y - 0.02, half - 0.08), Vector3(w, floor_y - 0.02, half - 0.08), Vector3(-w, sheer(1.0), half - 0.08), Vector3(w, sheer(1.0), half - 0.08)]))
	return out


## Seats, gas can and table of a kind of boat, see BoatLoad.
static func fixed_of(id: String) -> Array:
	shapes_of(id)
	return _fixed[id]


static func has_shade(spec: Dictionary, seed_: int) -> bool:
	return float(seed_ % 97) / 97.0 < float(spec.get("shade", 0.0))


func block(center: Vector3, size: Vector3) -> void:
	fixed.append(AABB(center - size * 0.5, size))


func solid(center: Vector3, size: Vector3) -> void:
	solids.append(AABB(center - size * 0.5, size))


# ------------------------------------------------------------------ flat pieces

## A flat polygon that looks to `out`.
func face(pts: Array, out: Vector3, paint: Color, to: BoatMaker = null) -> void:
	var m: BoatMaker = self if to == null else to
	var normal: Vector3 = ((pts[2] as Vector3) - pts[0]).cross((pts[1] as Vector3) - pts[0]).normalized()
	if normal.dot(out) < 0.0:
		pts = pts.duplicate()
		pts.reverse()
		normal = -normal
	var base := m.v.size()
	for p: Vector3 in pts:
		m._add(p, normal, paint, Vector2(p.z, p.x if absf(normal.y) > 0.6 else p.y))
	for k in range(1, pts.size() - 1):
		m.idx.append_array([base, base + k, base + k + 1])


## Panels along the boat between two edges, on both sides. a, b: from u to a point on the right. way: 1 they look down and out, -1 up and in.
func strip(us: Array, a: Callable, b: Callable, paint: Color, way := 1.0) -> void:
	for k in us.size() - 1:
		var p: Array = [a.call(us[k]), b.call(us[k]), b.call(us[k + 1]), a.call(us[k + 1])]
		for e: float in [1.0, -1.0]:
			var q := p.map(func(x): return Vector3(x.x * e, x.y, x.z))
			var normal: Vector3 = ((q[2] as Vector3) - q[0]).cross((q[3] as Vector3) - q[1]) * e * way
			if normal.length() < 0.00001:
				continue
			normal = normal.normalized()
			var base := v.size()
			for x: Vector3 in ([q[0], q[3], q[2], q[1]] if e * way > 0.0 else q):
				_add(x, normal, paint, Vector2(x.z, x.x if absf(normal.y) > 0.6 else x.y))
			idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## A shape seen from the side, pulled out across the boat: profile is [z, y], one after the other around it.
func prism(x0: float, x1: float, profile: Array, paint: Color, lid := Color(-1, 0, 0)) -> void:
	var mid := Vector2.ZERO
	for p: Vector2 in profile:
		mid += p / profile.size()
	for k in profile.size():
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[(k + 1) % profile.size()]
		var out := (a + b) * 0.5 - mid
		var n2 := (b - a).orthogonal()
		n2 *= signf(n2.dot(out))
		face([Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x)], Vector3(0, n2.y, n2.x), lid if lid.r >= 0.0 and n2.normalized().y > 0.5 else paint)
	face(profile.map(func(p): return Vector3(x0, p.y, p.x)), Vector3.LEFT, paint)
	face(profile.map(func(p): return Vector3(x1, p.y, p.x)), Vector3.RIGHT, paint)


## Rings of eight corners, one above the other or behind the other. Each: [middle, half width, half depth]. up: the way from ring to ring.
func loft(rings: Array, paints: Array, up := Vector3.UP) -> void:
	var ax := Vector3.RIGHT
	var ay := Vector3.BACK if up == Vector3.UP else Vector3.UP
	var rows := []
	for r: Array in rings:
		var row := []
		for q: Vector2 in [Vector2(-0.6, -1), Vector2(0.6, -1), Vector2(1, -0.6), Vector2(1, 0.6), Vector2(0.6, 1), Vector2(-0.6, 1), Vector2(-1, 0.6), Vector2(-1, -0.6)]:
			row.append((r[0] as Vector3) + ax * q.x * float(r[1]) + ay * q.y * float(r[2]))
		rows.append(row)
	for i in rows.size() - 1:
		var mid: Vector3 = ((rings[i][0] as Vector3) + rings[i + 1][0]) * 0.5
		for k in 8:
			var p := [rows[i][k], rows[i][(k + 1) % 8], rows[i + 1][(k + 1) % 8], rows[i + 1][k]]
			face(p, ((p[0] + p[1] + p[2] + p[3]) as Vector3) * 0.25 - mid, paints[mini(i, paints.size() - 1)])
	face(rows[0], -up, paints[0])
	face(rows[-1], up, paints[-1])


## A cushion.
func pad(center: Vector3, size: Vector3, paint: Color, b := Basis.IDENTITY) -> void:
	if not fine:
		box(center, size, paint, b)
		return
	var h := size * 0.5
	var c_ := minf(minf(size.x, size.z), size.y) * 0.28
	var low := []
	var mid := []
	var top := []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		low.append(center + b * Vector3(q.x * h.x, -h.y, q.y * h.z))
		mid.append(center + b * Vector3(q.x * h.x, h.y - c_, q.y * h.z))
		top.append(center + b * Vector3(q.x * (h.x - c_), h.y, q.y * (h.z - c_)))
	for pair: Array in [[low, mid], [mid, top]]:
		for k in 4:
			var p := [pair[0][k], pair[0][(k + 1) % 4], pair[1][(k + 1) % 4], pair[1][k]]
			face(p, ((p[0] + p[1]) as Vector3) * 0.5 - center + b.y * (0.2 * size.y if pair[0] == mid else 0.0), paint)
	face(top, b.y, paint)


## A seat on a post, looking forward. y: height of the floor.
func chair(at: Vector3, hips: float, paint: Color, trim: Color, wide := 0.46) -> void:
	tube([at, Vector3(at.x, hips - 0.12, at.z)], 0.035, ink(BoatCatalog.BLACK, METAL), 6)
	if fine:
		box(at + Vector3(0, 0.01, 0), Vector3(0.22, 0.02, 0.22), ink(BoatCatalog.ALLOY, METAL))
	pad(Vector3(at.x, hips - 0.06, at.z - 0.02), Vector3(wide, 0.12, 0.44), paint)
	block(Vector3(at.x, (at.y + hips + 0.44) * 0.5, at.z + 0.02), Vector3(wide, hips + 0.44 - at.y, 0.52))
	var tilt := Basis(Vector3.RIGHT, 0.16)
	pad(Vector3(at.x, hips + 0.22, at.z + 0.22), Vector3(wide * 0.94, 0.46, 0.09), paint, tilt)
	if fine:
		pad(Vector3(at.x, hips + 0.24, at.z + 0.165), Vector3(wide * 0.5, 0.30, 0.03), trim, tilt)


## A long seat: its middle, how long, and to which side its back is.
func sofa(center: Vector3, size: Vector3, back: Vector3, base: Color, cloth: Color, trim: Color) -> void:
	var high := size.y
	box(center + Vector3(0, high * 0.36, 0), Vector3(size.x - 0.03, high * 0.72, size.z - 0.03), base)
	pad(center + Vector3(0, high * 0.86, 0), Vector3(size.x, high * 0.28, size.z), cloth)
	var deep := 0.11
	var flat := Vector3(size.x if absf(back.x) < 0.5 else deep, 0.38, size.z if absf(back.z) < 0.5 else deep)
	pad(center + Vector3(0, high + 0.17, 0) + back * ((size.x if absf(back.x) > 0.5 else size.z) * 0.5 - deep * 0.5), flat, cloth)
	if fine:
		var line := flat - Vector3(0.0, 0.34, 0.0) + Vector3(0.012, 0, 0.012)
		box(center + Vector3(0, high + 0.12, 0) + back * ((size.x if absf(back.x) > 0.5 else size.z) * 0.5 - deep * 0.5), line, trim)
	solid(center + Vector3(0, high * 0.5, 0), Vector3(size.x, high, size.z))


## A window with its frame along the upper edge.
func pane(pts: Array, frame: Color) -> void:
	face(pts, Vector3.FORWARD, Color(1, 1, 1), panes)
	tube([pts[0], pts[1], pts[2], pts[3]], 0.011, frame, 4)


# ------------------------------------------------------------------ hulls

## The cockpit begins here (u).
func _front() -> float:
	return {"jon": -0.76, "tin": -0.66 if s.stuff == "metal" else -0.34, "bass": -0.16, "bow": -0.80, "skiff": -0.62}[s.build]


## Height of the deck before the cockpit.
func _deck_y(u: float) -> float:
	var lower: float = {"jon": 0.03, "tin": 0.07 if s.stuff == "metal" else 0.24, "bass": 0.06, "bow": 0.02, "skiff": 0.16}[s.build]
	return maxf(sheer(u) - lower, keel(u) + 0.01) if s.build != "bass" and s.build != "tin" else maxf(minf(float(s.deep) - lower + 0.02, sheer(u) - 0.03), keel(u) + 0.01)


func _hull(colors: Array, camo: bool) -> void:
	var stuff: int = CAMO if camo else STUFF[s.stuff]
	var metal: bool = s.stuff == "metal"
	var main := ink(colors[0], stuff if colors[0] != BoatCatalog.ALLOY else METAL)
	var second := ink(colors[1], stuff if colors[1] != BoatCatalog.ALLOY else METAL)
	var trim := ink(colors[2], PLAIN)
	var alloy := ink(BoatCatalog.ALLOY, METAL)
	var pale := ink(Color(0.74, 0.74, 0.71), PLAIN)
	var inner: Color = ink((colors[0] as Color).lerp(BoatCatalog.GREY, 0.5), stuff) if metal else pale if s.build in ["bow", "skiff"] else ink(Color(0.42, 0.43, 0.44), PLAIN)
	var carpet := ink(Color(0.36, 0.37, 0.38) if s.build != "bass" else Color(0.24, 0.25, 0.27), CLOTH)
	if metal:
		carpet = inner
	elif s.build in ["skiff", "bow"]:
		carpet = ink(Color(0.60, 0.60, 0.57), PLAIN)
	var front := _front()
	var us := []
	for k in (17 if fine else 7):
		var f := k / (16.0 if fine else 6.0)
		us.append(-1.0 + 2.0 * pow(f, 1.25))
	var fore := us.filter(func(u): return u < front - 0.02) + [front]
	var aft := [front] + us.filter(func(u): return u > front + 0.02)
	us = fore + aft.slice(1)
	var edge := func(t: float) -> Callable:
		return func(u: float) -> Vector3:
			var c_ := chine(u)
			return Vector3(lerpf(c_.x, beam(u), t), lerpf(c_.y, sheer(u), t), u * half)
	# Bottom and sides, with a stripe.
	strip(us, func(u): return Vector3(0, keel(u), u * half), edge.call(0.0), main if s.build != "bow" and s.build != "bass" else ink(BoatCatalog.WHITE if s.build == "bow" else colors[1], GLOSS))
	var bands: Array = {"jon": [[0.0, 1.0, main]], "tin": [[0.0, 0.46, main], [0.46, 0.80, second], [0.80, 1.0, main]] if metal else [[0.0, 0.30, second], [0.30, 0.86, main], [0.86, 1.0, second]],
		"bass": [[0.0, 0.34, second], [0.34, 0.42, alloy], [0.42, 1.0, main]], "bow": [[0.0, 0.42, main], [0.42, 0.78, second], [0.78, 1.0, main]], "skiff": [[0.0, 0.86, main], [0.86, 1.0, second]]}[s.build]
	for b: Array in bands:
		strip(us, edge.call(b[0]), edge.call(b[1]), b[2])
	_end(1.0, main)
	if s.build == "jon":
		_end(-1.0, main)
	# The inside: floor, walls, and a flat edge on top.
	var fl: float = s.floor
	strip(aft, func(u): return Vector3(0, fl, u * half), func(u): return Vector3(_in(u, fl), fl, u * half), carpet, -1.0)
	strip(aft, func(u): return Vector3(_in(u, fl), fl, u * half), func(u): return Vector3(_in(u, sheer(u)), sheer(u), u * half), inner, -1.0)
	strip(us, func(u): return Vector3(_in(u, sheer(u)), sheer(u) + 0.008, u * half), func(u): return Vector3(beam(u) + 0.012, sheer(u) + 0.008, u * half), trim if not metal else main, -1.0)
	if fine:
		for e: float in [-1.0, 1.0]:
			tube(us.map(func(u): return Vector3(e * (beam(u) + 0.008), sheer(u) - 0.012, u * half)), 0.020, trim if not metal else alloy, 5)
	# The wall at the stern, and the deck at the bow with the step down from it.
	var w1 := _in(1.0, sheer(1.0))
	box(Vector3(0, (fl + sheer(1.0)) * 0.5, half - 0.04), Vector3(w1 * 2.0 + 0.06, sheer(1.0) - fl, 0.05), inner)
	box(Vector3(0, sheer(1.0) + 0.004, half - 0.03), Vector3(beam(1.0) * 2.0, 0.022, 0.09), trim if not metal else main)
	var deck_paint: Color = carpet if s.build in ["bass", "tin"] else main if s.build == "bow" else inner
	strip(fore, func(u): return Vector3(0, _deck_y(u), u * half), func(u): return Vector3(maxf(side_at(u, _deck_y(u)) - 0.02, 0.0), _deck_y(u), u * half), deck_paint, -1.0)
	strip(fore, func(u): return Vector3(maxf(side_at(u, _deck_y(u)) - 0.02, 0.0), _deck_y(u), u * half), func(u): return Vector3(_in(u, sheer(u)), sheer(u), u * half), inner, -1.0)
	var dy := _deck_y(front)
	face([Vector3(-side_at(front, dy) + 0.03, dy, front * half), Vector3(side_at(front, dy) - 0.03, dy, front * half), Vector3(_in(front, fl), fl, front * half), Vector3(-_in(front, fl), fl, front * half)], Vector3.BACK, inner)
	match s.build:
		"jon": _fit_jon(inner, alloy)
		"tin":
			if metal:
				_fit_tin(inner, second)
			else:
				_fit_walleye(main, second, carpet)
		"bass": _fit_bass(main, second, carpet)
		"bow": _fit_runabout(main, second, pale)
		"skiff": _fit_skiff(main, second, pale)
	if not fine:
		return
	_registration(func(side, z, y): return Vector3(side * (side_at(z / half, y) + 0.006), y, z), -half * 0.50, lerpf(chine(-0.5).y, sheer(-0.5), 0.60 if s.build != "bow" else 0.88),
		BoatCatalog.BLACK if (colors[0] as Color).get_luminance() > 0.42 and s.build != "bow" and not s.build == "tin" or s.build == "bow" else BoatCatalog.WHITE)
	# Cleats, a ring at the bow, lights for the night.
	for e: float in [-1.0, 1.0]:
		for u: float in [0.9, -0.55]:
			var at := Vector3(e * (beam(u) - 0.03), sheer(u) + 0.03, u * half)
			box(at, Vector3(0.022, 0.018, 0.15), alloy)
			box(at - Vector3(0, 0.015, 0), Vector3(0.02, 0.03, 0.05), alloy)
	var tip := 0.93 if s.build != "jon" else 0.97
	box(Vector3(-0.035, sheer(-tip) + 0.035, -half * tip), Vector3(0.06, 0.045, 0.08), ink(Color(0.75, 0.06, 0.05), PLAIN))
	box(Vector3(0.035, sheer(-tip) + 0.035, -half * tip), Vector3(0.06, 0.045, 0.08), ink(Color(0.05, 0.60, 0.20), PLAIN))
	var pole := Vector3(-beam(0.93) + 0.05, sheer(1.0), half * 0.93)
	tube([pole, pole + Vector3(0, 0.62, 0)], 0.009, alloy, 5)
	box(pole + Vector3(0, 0.65, 0), Vector3(0.05, 0.06, 0.05), ink(BoatCatalog.WHITE, PLAIN))


## The flat end of a hull.
func _end(u: float, paint: Color) -> void:
	var c_ := chine(u)
	var z := u * half
	face([Vector3(0, keel(u), z), Vector3(c_.x, c_.y, z), Vector3(beam(u), sheer(u), z), Vector3(-beam(u), sheer(u), z), Vector3(-c_.x, c_.y, z)], Vector3(0, 0, signf(u)), paint)


func _bench_seat(z: float, deep: float, top: float, paint: Color) -> void:
	var w := _in(z / half, top)
	var low: float = _in(z / half, float(s.floor))
	for e: float in [-1.0, 1.0]:
		face([Vector3(-low, s.floor, z + e * deep * 0.5), Vector3(low, s.floor, z + e * deep * 0.5), Vector3(w, top, z + e * deep * 0.5), Vector3(-w, top, z + e * deep * 0.5)], Vector3(0, 0, e), paint)
	box(Vector3(0, top + 0.008, z), Vector3(w * 2.0, 0.016, deep + 0.04), paint)


## The red can the gas of a small motor is in, with its hose.
func _gas_can(z: float, x: float) -> void:
	var red := ink(Color(0.62, 0.07, 0.05), PLAIN)
	var at := Vector3(x, s.floor, z)
	pad(at + Vector3(0, 0.12, 0), Vector3(0.36, 0.24, 0.26), red)
	block(at + Vector3(0, 0.15, 0), Vector3(0.36, 0.30, 0.26))
	if fine:
		box(at + Vector3(-0.08, 0.255, 0), Vector3(0.07, 0.035, 0.07), ink(BoatCatalog.BLACK, PLAIN))
		tube([at + Vector3(0.08, 0.24, 0), at + Vector3(0.10, 0.30, 0.10), Vector3(x * 0.7, float(s.floor) + 0.10, z + 0.34), Vector3(0.05, mount_y() - 0.05, half + 0.02)], 0.009, ink(BoatCatalog.BLACK, RUBBER), 5)


func mount_y() -> float:
	return minf(float(s.deep), 0.62)


func _rods(at: Vector3, many: int, way := Vector3(0.10, 0.92, 0.35)) -> void:
	if not fine:
		return
	for k in many:
		var a := at + Vector3(0.0, 0, 0.16 * k)
		var d := (way + Vector3(0.05 * k, 0, 0.12 * k)).normalized()
		tube([a, a + d * 0.32, a + d * 1.0, a + d * 1.9], [0.012, 0.011, 0.006, 0.003], ink([BoatCatalog.BLACK, Color(0.30, 0.07, 0.05), Color(0.10, 0.18, 0.32)][k % 3], PLAIN), 4)
		box(a + d * 0.36 + Vector3(0.03, 0, -0.02), Vector3(0.05, 0.06, 0.06), ink(BoatCatalog.GREY, METAL))


func _fit_jon(inner: Color, _alloy: Color) -> void:
	for z: float in [1.36, 0.10, -1.02]:
		_bench_seat(z, 0.34, 0.40, inner)
	_gas_can(1.76, -0.42)
	if fine and number % 3 != 0:
		# A cushion, and an oar for when the gas is gone.
		pad(Vector3(0.20, 0.44, 1.34), Vector3(0.40, 0.06, 0.38), ink(Color(0.66, 0.26, 0.05), CLOTH))
		tube([Vector3(-0.44, 0.24, -1.0), Vector3(-0.50, 0.44, 0.7)], 0.016, ink(BoatCatalog.ASH, WOOD), 5)
		box(Vector3(-0.425, 0.215, -1.22), Vector3(0.15, 0.012, 0.46), ink(BoatCatalog.ASH, WOOD), Basis(Vector3.RIGHT, 0.10))


func _fit_tin(inner: Color, second: Color) -> void:
	var cloth := ink(Color(0.46, 0.47, 0.47), CLOTH)
	for z: float in [1.66, 0.10, -0.95]:
		_bench_seat(z, 0.36, 0.52, inner)
	pad(Vector3(0.24, 0.555, 1.64), Vector3(0.44, 0.06, 0.40), cloth)
	_gas_can(2.08, -0.50)
	for z: float in [0.10, -0.95]:
		chair(Vector3(0, 0.53, z), 0.82, cloth, second)
	_rods(Vector3(0.66, 0.56, -0.5), 1 + number % 3)
	if fine:
		box(Vector3(-0.40, 0.33, 0.62), Vector3(0.42, 0.20, 0.24), ink(Color(0.12, 0.28, 0.20), PLAIN))      # the tackle box
		box(Vector3(-0.40, 0.445, 0.62), Vector3(0.16, 0.03, 0.04), ink(BoatCatalog.BLACK, PLAIN))


## Dashboard, steering wheel and windshield. x: its middle, wide: how wide it is, z: its front, top: the height of the dash.
func _console(x: float, wide: float, z: float, deep: float, top: float, paint: Color, glass: float) -> void:
	var fl: float = s.floor
	prism(x - wide * 0.5, x + wide * 0.5, [Vector2(z, fl), Vector2(z + 0.02, top + 0.02), Vector2(z + deep * 0.45, top + 0.06), Vector2(z + deep, top - 0.12), Vector2(z + deep - 0.08, fl)], paint, ink(Color(0.10, 0.10, 0.11), PLAIN))
	solid(Vector3(x, (fl + top) * 0.5, z + deep * 0.5), Vector3(wide, top - fl, deep))
	if fine:
		# Dials, and a screen that shows the depth.
		var lean := Basis(Vector3.RIGHT, atan2(0.18, deep * 0.55))
		for k in 3:
			box(Vector3(x - wide * 0.30 + k * 0.10, top - 0.005, z + deep * 0.70), Vector3(0.075, 0.012, 0.075), ink(BoatCatalog.WHITE, PLAIN), lean)
		box(Vector3(x + wide * 0.24, top + 0.13, z + deep * 0.42), Vector3(0.20, 0.13, 0.03), ink(BoatCatalog.BLACK, PLAIN))
		box(Vector3(x + wide * 0.24, top + 0.13, z + deep * 0.42 + 0.017), Vector3(0.165, 0.10, 0.004), ink(Color(0.10, 0.30, 0.45), PLAIN))
		var hand := Vector3(x + wide * 0.5 + 0.02, top - 0.10, z + deep * 0.9)
		box(hand, Vector3(0.05, 0.10, 0.12), ink(BoatCatalog.BLACK, PLAIN))
		tube([hand + Vector3(0, 0.04, 0), hand + Vector3(0, 0.20, -0.04)], 0.013, ink(BoatCatalog.BLACK, PLAIN), 5)
	if glass > 0.0:
		var a := top + 0.03
		var w := wide * 0.5
		var frame := ink(BoatCatalog.BLACK, PLAIN)
		pane([Vector3(x - w, a, z + 0.06), Vector3(x - w * 0.86, a + glass, z + 0.06 + glass * 0.55), Vector3(x + w * 0.86, a + glass, z + 0.06 + glass * 0.55), Vector3(x + w, a, z + 0.06)], frame)
		for e: float in [-1.0, 1.0]:
			face([Vector3(x + e * w, a, z + 0.06), Vector3(x + e * w * 0.86, a + glass, z + 0.06 + glass * 0.55), Vector3(x + e * w, a, z + 0.06 + glass * 1.0)], Vector3(e, 0, 0), Color(1, 1, 1), panes)


func _fit_walleye(main: Color, second: Color, carpet: Color) -> void:
	var cloth := ink(Color(0.62, 0.62, 0.60), CLOTH)
	var wx: float = s.wheel[0]
	_console(wx, 0.72, -0.56, 0.44, 0.96, main, 0.40)
	_console(-wx, 0.72, -0.56, 0.36, 0.92, main, 0.40)
	var fl: float = s.floor
	chair(Vector3(wx, fl, s.seat[0]), s.seat[1], cloth, second)
	chair(Vector3(-wx, fl, s.seat[0]), s.seat[1], cloth, second)
	sofa(Vector3(0, fl, half - 0.36), Vector3(1.50, 0.34, 0.42), Vector3.BACK, carpet, cloth, second)
	chair(Vector3(0, _deck_y(-0.6), -half * 0.6), _deck_y(-0.6) + 0.34, cloth, second, 0.40)
	_trolling_motor()
	_rods(Vector3(0.88, 0.80, 1.2), 2 + number % 2)
	_rods(Vector3(-0.92, 0.80, 1.2), number % 3, Vector3(-0.10, 0.92, 0.35))


func _fit_bass(main: Color, second: Color, carpet: Color) -> void:
	var cloth := ink(Color(0.50, 0.50, 0.51), CLOTH)
	var fl: float = s.floor
	var rear := 1.12
	# The deck at the stern, with lids to the wells below it.
	var top: float = float(s.deep) - 0.05
	var w := _in(0.7, top)
	box(Vector3(0, (fl + top) * 0.5, (rear + half) * 0.5), Vector3(w * 2.0 - 0.04, top - fl, half - rear - 0.06), carpet)
	solid(Vector3(0, (fl + top) * 0.5, (rear + half) * 0.5), Vector3(w * 2.0 - 0.04, top - fl, half - rear - 0.06))
	if fine:
		var lid_ := ink(Color(0.30, 0.31, 0.33), CLOTH)
		for l: Array in [[-0.45, 1.75, 0.62, 0.5, top], [0.45, 1.75, 0.62, 0.5, top], [0.0, -1.0, 0.9, 0.52, _deck_y(-0.35)], [0.0, -1.6, 0.6, 0.42, _deck_y(-0.55)]]:
			box(Vector3(l[0], float(l[4]) + 0.008, l[1]), Vector3(l[2], 0.012, l[3]), lid_)
			box(Vector3(l[0], float(l[4]) + 0.016, float(l[1]) + float(l[3]) * 0.38), Vector3(0.09, 0.008, 0.04), ink(BoatCatalog.ALLOY, METAL))
	_console(s.wheel[0], 0.62, -0.42, 0.40, 0.84, main, 0.22)
	for x: float in [s.seat[2], -float(s.seat[2])]:
		pad(Vector3(x, float(s.seat[1]) - 0.07, 0.62), Vector3(0.54, 0.14, 0.50), cloth)
		box(Vector3(x, (fl + float(s.seat[1]) - 0.14) * 0.5, 0.62), Vector3(0.48, float(s.seat[1]) - 0.14 - fl, 0.44), carpet)
		pad(Vector3(x, float(s.seat[1]) + 0.20, 0.90), Vector3(0.52, 0.44, 0.11), cloth, Basis(Vector3.RIGHT, 0.20))
		block(Vector3(x, (fl + float(s.seat[1]) + 0.42) * 0.5, 0.68), Vector3(0.54, float(s.seat[1]) + 0.42 - fl, 0.62))
		if fine:
			pad(Vector3(x, float(s.seat[1]) + 0.22, 0.835), Vector3(0.26, 0.30, 0.03), second if (second.get_luminance() > 0.1) else main, Basis(Vector3.RIGHT, 0.20))
	for z: float in [-half * 0.58, 1.95]:
		var y := _deck_y(z / half) if z < 0.0 else top
		chair(Vector3(0, y, z), y + 0.44, cloth, main, 0.38)
	_trolling_motor()
	_rods(Vector3(-0.72, _deck_y(-0.4), -0.9), 2, Vector3(0.06, 0.16, -1.0))


## The small electric one at the bow of whoever fishes, laid down on the deck.
func _trolling_motor() -> void:
	if not fine:
		return
	var y := _deck_y(-0.72) + 0.09
	var black := ink(BoatCatalog.BLACK, PLAIN)
	var z := -half * 0.92
	tube([Vector3(-0.14, y + 0.08, z + 0.05), Vector3(-0.24, y + 0.03, z + 1.15)], 0.016, ink(BoatCatalog.GREY, METAL), 6)
	box(Vector3(-0.17, y, z + 0.30), Vector3(0.10, 0.10, 0.46), black)
	loft([[Vector3(-0.25, y + 0.03, z + 1.05), 0.05, 0.05], [Vector3(-0.26, y + 0.03, z + 1.12), 0.08, 0.07], [Vector3(-0.27, y + 0.03, z + 1.32), 0.07, 0.06]], [black], Vector3.BACK)
	loft([[Vector3(-0.13, y + 0.09, z - 0.12), 0.02, 0.02], [Vector3(-0.13, y + 0.09, z - 0.04), 0.05, 0.05], [Vector3(-0.13, y + 0.09, z + 0.18), 0.04, 0.04]], [black], Vector3.BACK)


func _fit_runabout(main: Color, second: Color, pale: Color) -> void:
	var cloth := ink(Color(0.80, 0.79, 0.75), CLOTH)
	var fl: float = s.floor
	var wx: float = s.wheel[0]
	_console(wx, 0.72, -0.62, 0.46, 1.04, main, 0.0)
	_console(-wx, 0.72, -0.62, 0.40, 1.02, main, 0.0)
	# The windshield goes all the way across, its middle opens to the bow.
	var frame := ink(BoatCatalog.ALLOY, METAL)
	var y := 1.05
	var w := beam(-0.2) - 0.06
	for e: float in [-1.0, 1.0]:
		var a := [Vector3(e * 0.24, y, -0.66), Vector3(e * 0.24, y + 0.42, -0.40), Vector3(e * w * 0.84, y + 0.42, -0.30), Vector3(e * w * 0.94, y, -0.55)]
		pane(a, frame)
		pane([a[3], a[2], Vector3(e * (w - 0.02), y + 0.34, 0.12), Vector3(e * (w + 0.01), y - 0.04, 0.42)], frame)
	pane([Vector3(-0.22, y, -0.67), Vector3(-0.22, y + 0.42, -0.41), Vector3(0.22, y + 0.42, -0.41), Vector3(0.22, y, -0.67)], frame)
	# Seats in the bow, along both sides.
	for e: float in [-1.0, 1.0]:
		var pts := []
		for u: float in [-0.30, -0.45, -0.60, -0.74]:
			pts.append(u)
		for k in pts.size() - 1:
			var u0: float = pts[k]
			var u1: float = pts[k + 1]
			var o0 := _in(u0, 0.7) - 0.03
			var o1 := _in(u1, 0.7) - 0.03
			var i0 := minf(0.26, o0 * 0.4)
			var i1 := minf(0.26, o1 * 0.4)
			var top := [Vector3(e * i0, 0.70, u0 * half), Vector3(e * o0, 0.70, u0 * half), Vector3(e * o1, 0.70, u1 * half), Vector3(e * i1, 0.70, u1 * half)]
			face(top, Vector3.UP, cloth)
			face([top[0], top[3], Vector3(e * i1, fl, u1 * half), Vector3(e * i0, fl, u0 * half)], Vector3(-e, 0, 0), pale)
			face([Vector3(e * (o0 - 0.10), 0.70, u0 * half), Vector3(e * (o1 - 0.10), 0.70, u1 * half), Vector3(e * _in(u1, 0.98), 0.98, u1 * half), Vector3(e * _in(u0, 0.98), 0.98, u0 * half)], Vector3(-e, 0.4, 0), second)
		block(Vector3(e * 0.69, (fl + 0.98) * 0.5, -0.52 * half), Vector3(0.88, 0.98 - fl, 0.46 * half))
	for x: float in [s.seat[2], -float(s.seat[2])]:
		chair(Vector3(x, fl, s.seat[0]), s.seat[1], cloth, second, 0.50)
	sofa(Vector3(0, fl, 1.52), Vector3(1.86, 0.40, 0.48), Vector3.BACK, pale, cloth, second)
	# A place to lie in the sun over the stern, and a ladder.
	pad(Vector3(0, 0.90, 2.24), Vector3(1.94, 0.16, 0.90), cloth)
	box(Vector3(0, (fl + 0.82) * 0.5, 2.24), Vector3(1.90, 0.82 - fl, 0.92), pale)
	solid(Vector3(0, (fl + 0.98) * 0.5, 2.24), Vector3(1.94, 0.98 - fl, 0.92))
	if fine:
		for x: float in [-0.5, 0.5]:
			box(Vector3(x, 0.985, 2.24), Vector3(0.05, 0.012, 0.88), second)
		_rail([Vector3(-beam(-0.62) + 0.05, sheer(-0.62), -0.62 * half), Vector3(-beam(-0.8) + 0.05, sheer(-0.8) + 0.12, -0.8 * half), Vector3(-beam(-0.92) + 0.03, sheer(-0.92) + 0.13, -0.92 * half)])
		_rail([Vector3(beam(-0.62) - 0.05, sheer(-0.62), -0.62 * half), Vector3(beam(-0.8) - 0.05, sheer(-0.8) + 0.12, -0.8 * half), Vector3(beam(-0.92) - 0.03, sheer(-0.92) + 0.13, -0.92 * half)])


func _rail(pts: Array) -> void:
	tube(pts, 0.013, ink(BoatCatalog.ALLOY, METAL), 5)


func _fit_skiff(main: Color, second: Color, pale: Color) -> void:
	var cloth := ink(Color(0.78, 0.77, 0.73), CLOTH)
	var fl: float = s.floor
	_console(0.0, 0.70, -0.34, 0.56, 1.14, main, 0.38)
	pad(Vector3(0, 0.56, -0.56), Vector3(0.60, 0.12, 0.42), cloth)
	block(Vector3(0, (fl + 0.62) * 0.5, -0.56), Vector3(0.62, 0.62 - fl, 0.44))
	box(Vector3(0, (fl + 0.50) * 0.5, -0.56), Vector3(0.62, 0.50 - fl, 0.44), pale)
	# A box to lean on, with rod holders behind it.
	var z: float = s.seat[0]
	box(Vector3(0, (fl + 0.76) * 0.5, z + 0.04), Vector3(0.78, 0.76 - fl, 0.40), pale)
	pad(Vector3(0, float(s.seat[1]) - 0.06, z + 0.02), Vector3(0.86, 0.12, 0.42), cloth)
	pad(Vector3(0, float(s.seat[1]) + 0.20, z + 0.26), Vector3(0.84, 0.22, 0.07), cloth)
	solid(Vector3(0, (fl + 0.82) * 0.5, z + 0.05), Vector3(0.80, 0.82 - fl, 0.40))
	_rods(Vector3(0.30, 0.86, z + 0.32), 1, Vector3(0.12, 0.95, 0.2))
	_rods(Vector3(-0.30, 0.86, z + 0.32), 1 + number % 2, Vector3(-0.12, 0.95, 0.2))
	sofa(Vector3(0, fl, half - 0.34), Vector3(1.50, 0.34, 0.38), Vector3.BACK, pale, cloth, second)
	if not fine:
		return
	for e: float in [-1.0, 1.0]:
		var pts := []
		for u: float in [-0.10, -0.35, -0.60, -0.80, -0.93]:
			pts.append(Vector3(e * maxf(beam(u) - 0.05, 0.02), sheer(u) + (0.0 if u == -0.10 else 0.24), u * half))
		_rail(pts)
		for u: float in [-0.35, -0.60, -0.80]:
			_rail([Vector3(e * (beam(u) - 0.05), sheer(u), u * half), Vector3(e * (beam(u) - 0.05), sheer(u) + 0.24, u * half)])


# ------------------------------------------------------------------ pontoon boats

func _tubes() -> Array:
	var out := []
	for x: float in s.tubes_at:
		out.append(x)
		if x > 0.0:
			out.append(-x)
	return out


func _pontoon(colors: Array) -> void:
	var alloy := ink(BoatCatalog.ALLOY, METAL)
	var main := ink(colors[0], GLOSS)
	var pale := ink(colors[1], PLAIN)
	var cloth := ink(Color(0.80, 0.77, 0.70) if colors[1] != BoatCatalog.GREY and colors[1] != BoatCatalog.BLACK else Color(0.66, 0.66, 0.66), CLOTH)
	var base := ink(Color(0.68, 0.67, 0.63), PLAIN)
	var w := float(s.wide) * 0.5
	var y: float = s.floor
	var r: float = s.tube
	for x: float in _tubes():
		var pts := []
		var rs := []
		for e: Vector3 in [Vector3(-half + 0.06, r * 0.95, 0.03), Vector3(-half + 0.22, r * 0.55, r * 0.50), Vector3(-half + 0.55, r * 0.15, r * 0.86), Vector3(-half + 0.95, 0.0, r), Vector3(half - 0.12, 0.0, r), Vector3(half - 0.10, 0.0, 0.02)]:
			pts.append(Vector3(x, r + e.y, e.x))
			rs.append(e.z)
		tube(pts, rs, alloy, 10 if fine else 5)
		if fine:
			for e: float in [-1.0, 1.0]:
				box(Vector3(x + e * r * 0.55, y - 0.13, 0.1), Vector3(0.02, 0.16, float(s.long) - 0.7), alloy)
	# The deck on its beams.
	box(Vector3(0, y - 0.035, 0), Vector3(w * 2.0, 0.07, float(s.long)), alloy)
	box(Vector3(0, y + 0.003, 0), Vector3(w * 2.0 - 0.05, 0.008, float(s.long) - 0.05), ink(Color(0.44, 0.42, 0.38) if number % 2 == 0 else Color(0.33, 0.35, 0.37), CLOTH))
	solid(Vector3(0, y - 0.05, 0), Vector3(w * 2.0, 0.10, s.long))
	if fine:
		var z := -half + 0.6
		while z < half:
			box(Vector3(0, y - 0.10, z), Vector3(w * 2.0 - 0.15, 0.06, 0.05), alloy)
			z += 0.85
	# What the motor hangs on.
	prism(-0.32, 0.32, [Vector2(half - 0.95, y - 0.08), Vector2(half - 0.75, 0.24), Vector2(half, 0.24), Vector2(half, y - 0.08)], alloy)
	# The fence, with gates: before the bow, on the left side, and behind on the right.
	var x1 := w - 0.05
	var z0 := -half + 0.42
	var z1 := half - 0.62
	var gate := -0.35 if s.has("tubes_at") and half < 3.3 else -0.55
	for f: Array in [[Vector3(-x1, 0, z0), Vector3(-0.42, 0, z0)], [Vector3(0.42, 0, z0), Vector3(x1, 0, z0)], [Vector3(-x1, 0, z0), Vector3(-x1, 0, gate - 0.38)], [Vector3(-x1, 0, gate + 0.38), Vector3(-x1, 0, z1)],
			[Vector3(x1, 0, z0), Vector3(x1, 0, z1)], [Vector3(-x1, 0, z1), Vector3(0.38, 0, z1)]]:
		_fence(f[0], f[1], y, main, pale, alloy)
	# Sofas all along the bow, the wheel on the right, a lounge at the stern.
	var trim := main
	var long := half * 0.62
	sofa(Vector3(x1 - 0.31, y, z0 + 0.06 + long * 0.5), Vector3(0.58, 0.42, long), Vector3.RIGHT, base, cloth, trim)
	sofa(Vector3(-x1 + 0.31, y, z0 + 0.06 + (gate - 0.42 - z0 - 0.06) * 0.5), Vector3(0.58, 0.42, gate - 0.42 - z0 - 0.06), Vector3.LEFT, base, cloth, trim)
	sofa(Vector3(-x1 + 0.31, y, (gate + 0.46 + z1) * 0.5), Vector3(0.58, 0.42, z1 - gate - 0.52), Vector3.LEFT, base, cloth, trim)
	if half > 3.3:
		sofa(Vector3(x1 - 0.62, y, z1 - 0.38), Vector3(1.10, 0.42, 0.60), Vector3.BACK, base, cloth, trim)
	var wh: Array = s.wheel
	_console(wh[0], 0.74, float(wh[2]) - 0.46, 0.46, float(wh[1]) - 0.02, main, 0.24)
	chair(Vector3(s.seat[2], y, s.seat[0]), s.seat[1], cloth, trim, 0.54)
	block(Vector3(-0.10, y + 0.32, z0 + 1.15), Vector3(0.52, 0.64, 0.52))
	if fine:
		var at := Vector3(-0.10, y, z0 + 1.15)
		tube([at, at + Vector3(0, 0.60, 0)], 0.03, alloy, 6)
		lid(at + Vector3(0, 0.60, 0), 0.30, 0.30, 0.03, ink(Color(0.70, 0.69, 0.65), PLAIN))
		for e: float in [-1.0, 1.0]:
			box(Vector3(e * (w - 0.06), y + 0.05, -half + 0.10), Vector3(0.05, 0.05, 0.10), ink(Color(0.75, 0.06, 0.05) if e < 0.0 else Color(0.05, 0.60, 0.20), PLAIN))
			for z: float in [-half + 0.22, half - 0.30]:
				box(Vector3(e * (w - 0.07), y + 0.035, z), Vector3(0.025, 0.02, 0.16), alloy)
		# The ladder at the stern.
		for x: float in [0.62, 0.98]:
			tube([Vector3(x, y + 0.55, half - 0.24), Vector3(x, y + 0.55, half - 0.04), Vector3(x, y - 0.05, half + 0.03), Vector3(x, 0.30, half + 0.05)], 0.014, alloy, 5)
		for h: float in [0.36, 0.60]:
			tube([Vector3(0.62, h, half + 0.045), Vector3(0.98, h, half + 0.045)], 0.013, alloy, 5)
		_registration(func(side, z, h): return Vector3(side * (x1 + 0.034), h, z), -half * 0.62, y + 0.33, BoatCatalog.WHITE if (colors[0] as Color).get_luminance() < 0.45 else BoatCatalog.BLACK)
	if has_shade(s, number):
		_shade(ink(colors[2] if colors[2] != BoatCatalog.SAND else colors[0], CLOTH), alloy, y)


func _fence(a: Vector3, b: Vector3, y: float, main: Color, pale: Color, alloy: Color) -> void:
	var long := a.distance_to(b)
	var d := (b - a) / long
	var mid := (a + b) * 0.5
	var size := func(high: float, thick: float) -> Vector3:
		return Vector3(long if absf(d.x) > 0.5 else thick, high, long if absf(d.z) > 0.5 else thick)
	box(mid + Vector3(0, y + 0.33, 0), size.call(0.52, 0.022), main)
	box(mid + Vector3(0, y + 0.13, 0), size.call(0.09, 0.030), pale)
	box(mid + Vector3(0, y + 0.655, 0), size.call(0.045, 0.045), alloy)
	box(mid + Vector3(0, y + 0.045, 0), size.call(0.035, 0.040), alloy)
	solid(mid + Vector3(0, y + 0.34, 0), size.call(0.68, 0.05))
	if fine:
		var n_ := maxi(ceili(long / 0.95), 1)
		for k in n_ + 1:
			box(a.lerp(b, float(k) / n_) + Vector3(0, y + 0.33, 0), Vector3(0.036, 0.64, 0.036), alloy)


## A roof of cloth on bent pipes.
func _shade(cloth: Color, alloy: Color, y: float) -> void:
	var w := float(s.wide) * 0.5 - 0.06
	var from := -half * 0.14
	var to := half * 0.80
	var top := y + 1.98
	var rows := []
	for k in 5:
		var row := PackedVector3Array()
		var z := lerpf(from, to, k / 4.0)
		for x: float in [-1.0, -0.92, -0.5, 0.0, 0.5, 0.92, 1.0]:
			row.append(Vector3(x * w, top - 0.16 * pow(absf(x), 3.0) - (0.05 if absf(x) == 1.0 else 0.0) - 0.03 * absf(k - 2.0), z))
		rows.append(row)
	for i in 4:
		for k in 6:
			face([rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]], Vector3.UP, cloth)
	for e: float in [-1.0, 1.0]:
		var foot := Vector3(e * w, y + 0.66, lerpf(from, to, 0.5))
		for f: float in [0.0, 0.5, 1.0]:
			tube([foot, Vector3(e * w, top - 0.20, lerpf(from, to, f))], 0.013, alloy, 5)


# ------------------------------------------------------------------ numbers of the State of Michigan

const STROKES := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg", "M": "efbcxy", "C": "afed",
	"A": "efabcg", "F": "aefg", "H": "febcg", "J": "bcde", "L": "fed", "P": "efabg", "U": "fedcb", "E": "afged", " ": ""}
const BARS := {"a": [0, 1, 1, 1], "b": [1, 1, 1, 0.5], "c": [1, 0.5, 1, 0], "d": [0, 0, 1, 0], "e": [0, 0.5, 0, 0], "f": [0, 1, 0, 0.5], "g": [0, 0.5, 1, 0.5], "x": [0, 1, 0.5, 0.4], "y": [0.5, 0.4, 1, 1]}


## "MC 1234 PH" on both sides of the bow. at: from (side, z, y) to a point just outside the hull.
func _registration(at: Callable, z: float, y: float, color: Color) -> void:
	const HIGH := 0.085
	const WIDE := 0.050
	const LETTERS := "ACEFHJLPU"
	var text := "MC %04d %s%s" % [1000 + number * 7 % 9000, LETTERS[number % 9], LETTERS[number / 9 % 9]]
	var paint := ink(color, PLAIN)
	for side: float in [-1.0, 1.0]:
		var long := text.length() * WIDE * 1.5
		for k in text.length():
			for bar: String in STROKES[text[k]]:
				var e: Array = BARS[bar]
				var a := Vector2(k * WIDE * 1.5 + float(e[0]) * WIDE, float(e[1]) * HIGH)
				var b := Vector2(k * WIDE * 1.5 + float(e[2]) * WIDE, float(e[3]) * HIGH)
				var o := (b - a).normalized() * 0.006
				a -= o
				b += o
				o = o.orthogonal()
				var pts := []
				for p: Vector2 in [a - o, a + o, b + o, b - o]:
					pts.append(at.call(side, z - side * (p.x - long * 0.5), y + p.y - HIGH * 0.5))
				face(pts, Vector3(side, 0, 0), paint)


# ------------------------------------------------------------------ the motor

## The motor on its mount: the origin is where it turns, z goes back.
static func motor(id: String, make: Array) -> ArrayMesh:
	var m := of(id)
	var big: bool = int(m.s["class"]) == 1
	var k := 1.0 if big else 0.72
	if float(m.s.hp) > 100.0:
		k = 1.14
	elif float(m.s.hp) < 12.0:
		k = 0.60
	var mount := mount_of(id)
	var low := mount.y - mount.x
	var hood := ink(make[1], GLOSS)
	var band := ink(make[2], GLOSS)
	var leg := ink((make[1] as Color).lerp(BoatCatalog.BLACK, 0.35), GLOSS)
	var steel := ink(BoatCatalog.GREY.darkened(0.35), METAL)
	# Clamps on the transom.
	m.box(Vector3(0, -0.10 * k, -0.03), Vector3(0.24 * k, 0.26 * k, 0.09), steel)
	m.box(Vector3(0, -0.02, 0.10 * k), Vector3(0.14 * k, 0.12 * k, 0.22 * k), steel)
	var z := 0.26 * k
	# The hood.
	m.loft([[Vector3(0, 0.02 * k, z), 0.15 * k, 0.21 * k], [Vector3(0, 0.12 * k, z + 0.01), 0.20 * k, 0.29 * k], [Vector3(0, 0.22 * k, z + 0.01), 0.205 * k, 0.30 * k], [Vector3(0, 0.44 * k, z + 0.02), 0.19 * k, 0.28 * k],
		[Vector3(0, 0.56 * k, z + 0.04), 0.145 * k, 0.21 * k]], [hood, band, hood, hood])
	# Its leg down to the propeller.
	m.loft([[Vector3(0, low + 0.10, z + 0.02), 0.035 * k, 0.10 * k], [Vector3(0, low + 0.30 * k, z), 0.045 * k, 0.12 * k], [Vector3(0, -0.06 * k, z), 0.085 * k, 0.15 * k], [Vector3(0, 0.03 * k, z), 0.12 * k, 0.18 * k]], [leg])
	m.box(Vector3(0, low + 0.23 * k, z + 0.10 * k), Vector3(0.22 * k, 0.012, 0.44 * k), leg)
	m.loft([[Vector3(0, low, z - 0.24 * k), 0.010, 0.010], [Vector3(0, low, z - 0.14 * k), 0.045 * k, 0.045 * k], [Vector3(0, low, z + 0.10 * k), 0.055 * k, 0.055 * k], [Vector3(0, low, z + 0.20 * k), 0.045 * k, 0.045 * k]], [leg], Vector3.BACK)
	m.prism(-0.008, 0.008, [Vector2(z - 0.10 * k, low - 0.03 * k), Vector2(z + 0.02 * k, low - 0.17 * k), Vector2(z + 0.10 * k, low - 0.17 * k), Vector2(z + 0.14 * k, low - 0.03 * k)], leg)
	if not m.s.has("wheel"):
		var a := Vector3(0, 0.13 * k, z - 0.26 * k)
		m.tube([a, a + Vector3(0, 0.05, -0.18), a + Vector3(0, 0.07, -0.40)], [0.026, 0.020, 0.018], leg, 6)
		m.tube([a + Vector3(0, 0.07, -0.38), a + Vector3(0, 0.08, -0.56)], 0.024, ink(BoatCatalog.BLACK, RUBBER), 6)
	return m.mesh()


## Where the hand holds the tiller, from where the motor turns.
static func grip_of(id: String) -> Vector3:
	var k := 0.60 if float(BoatCatalog.ALL[id].hp) < 12.0 else 0.72
	return Vector3(0, 0.13 * k + 0.08, -0.49)


## Middle of the propeller, from where the motor turns.
static func screw_of(id: String) -> Vector3:
	var hp: float = BoatCatalog.ALL[id].hp
	var k := 1.14 if hp > 100.0 else 1.0 if hp > 30.0 else 0.60 if hp < 12.0 else 0.72
	var mount := mount_of(id)
	return Vector3(0, mount.y - mount.x, (0.26 + 0.24) * k)


static func propeller(id: String) -> ArrayMesh:
	var m := of(id)
	var r := 0.12 if int(m.s["class"]) == 0 else 0.17
	var paint := ink(BoatCatalog.ALLOY if int(m.s["class"]) == 1 else BoatCatalog.BLACK, METAL)
	m.loft([[Vector3(0, 0, -0.05), 0.045, 0.045], [Vector3(0, 0, 0.05), 0.035, 0.035], [Vector3(0, 0, 0.08), 0.010, 0.010]], [paint], Vector3.BACK)
	for k in 3:
		var b := Basis(Vector3.BACK, k * TAU / 3.0)
		var p := [Vector3(-0.02, 0.03, 0.03), Vector3(-0.075, r * 0.6, 0.045), Vector3(-0.04, r, 0.03), Vector3(0.05, r * 0.92, -0.02), Vector3(0.07, r * 0.5, -0.045), Vector3(0.02, 0.03, -0.03)]
		m.face(p.map(func(x): return b * x), Vector3.BACK, paint)
	return m.mesh()


## z looks to whoever steers.
static func _wheel() -> ArrayMesh:
	var m := MotorBoatMaker.new()
	var black := ink(Color(0.08, 0.08, 0.085), PLAIN)
	m.tube(range(14).map(func(k): return Vector3(cos(k * TAU / 14.0), sin(k * TAU / 14.0), 0) * 0.175), 0.014, black, 5, true)
	for k in 3:
		var a := PI * 0.5 + k * TAU / 3.0
		m.tube([Vector3(0, 0, -0.03), Vector3(cos(a), sin(a), 0) * 0.17], 0.010, ink(BoatCatalog.ALLOY, METAL), 4)
	m.box(Vector3(0, 0, -0.03), Vector3(0.09, 0.09, 0.04), black)
	return m.mesh()


## Where the steering wheel is, z to whoever steers.
static func wheel_of(id: String) -> Transform3D:
	var wh: Array = BoatCatalog.ALL[id].wheel
	return Transform3D(Basis(Vector3.RIGHT, -float(wh[3])), Vector3(wh[0], wh[1], wh[2]))
