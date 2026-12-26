class_name MallExterior
extends AllMartExterior
## The outside of the malls on a tile: portals with the mall's name at its entrances, the department stores' signs
## and doors, glass roofs over the concourses, machines on the roof, docks at the back, parking lots and the
## sign by the road. Drawn in the tile's coordinates like AllMartExterior; the names are quads for mall_sign_material().
## Safe on worker threads.

const PORTAL := Color(0.86, 0.84, 0.79, K.PAINT / 255.0)
const DARK := Color(0.26, 0.27, 0.29, K.STEEL / 255.0)
const FRAME := Color(0.84, 0.85, 0.85, K.STEEL / 255.0)
const PANE := Color(0.27, 0.36, 0.41, K.ENAMEL / 255.0)
const COPING := Color(0.72, 0.71, 0.68, K.STEEL / 255.0)
const DOCK := Color(0.74, 0.74, 0.72, K.RIBBED / 255.0)
const GLASS_TOP := 4.72              ## where the glass of the entrances ends, see Facade
const MAIN_ROADS := ["trunk", "primary", "secondary", "tertiary", "unclassified", "residential"]

var names := MallBuilder.Quads.new()
var _m: Dictionary
var _k: Vector2i


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	var k := Vector2i(t.i, t.j)
	var around := Mall.near(k, Mall.LOT)
	if around.is_empty() or t.get("open_water", false):
		return {}
	var near := MallExterior.new()
	var tall := MallExterior.new()
	for o: MallExterior in [near, tall]:
		o._land = t
		o._occ = occ
		o._k = k
		o.carts = false
	for bi: int in t.get("malls", []):
		var m: Dictionary = t.vec.buildings[bi].mall
		for o: MallExterior in [near, tall]:
			o._m = m
			o.rng.seed = hash(m.key)
			o._amt = {"bi": bi}
			o._floor = m.z
			o._ring_ = InteriorBuilder._ring(t.vec.buildings[bi])
		var walls := near._walls(InteriorBuilder._signed_area(near._ring_))
		tall._coping(t.vec.buildings[bi], walls)
		tall._entrances_of(walls)
		tall._store_signs(walls)
		tall._skylights()
		tall._machines()
		near._loading(walls)
		near._before_the_doors(plans[bi])
		tall._pylon(walls)
	tall._skywalk()
	for m: Dictionary in around:
		near.rng.seed = hash([m.key, k])
		for l: Array in Mall.lanes(t, m):
			near._stalls(l[0], l[1], maxf(float(l[2].w) * 0.5, 2.6) + 0.35, (l[0] as Vector2).distance_to(l[1]))
	near.at = Transform3D.IDENTITY
	var solid_ := near.solid
	solid_.append_array(tall.solid)
	if near.main.idx.is_empty() and near.fine.idx.is_empty() and tall.main.idx.is_empty():
		return {}
	var idx: PackedInt32Array = near.main.idx.duplicate()
	for q: int in tall.main.idx:
		idx.append(q + near.main.v.size())
	var out := {"near": near.main.mesh(), "fine": near.fine.mesh(), "tall": tall.main.mesh(), "logos": tall.names.mesh(),
		"tris": [near.main.v + tall.main.v, idx], "walls": solid_}               # for RoofAccess
	if not solid_.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid_)
		out["shape"] = shape
	return out


## Sign `no` (see Mall.sign_of) with its middle at x, y, z of what is being drawn, w wide.
func _name(no: int, x: float, y: float, z: float, w: float) -> void:
	names.logo(no, at * Vector3(x, y, z), at.basis.z, w)


## A lit box with a name on it.
func _lit_box(no: int, x: float, y: float, z: float, w: float, deep := 0.16) -> void:
	box(x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y - w * 0.125 - 0.05, y + w * 0.125 + 0.05, z, z + deep, DARK, ALL & ~BACK)
	_name(no, x, y, z + deep + 0.015, w)


# ------------------------------------------------------------------ the walls

## A cap of metal on every wall.
func _coping(b: Dictionary, walls: Array) -> void:
	for w: Dictionary in walls:
		if not w.free:
			continue
		_face(w.mid, Mall.top(b, w.q), w.out)
		var half: float = float(w.seg) * 0.5
		box(-half - 0.08, half + 0.08, -0.22, 0.42, -0.30, 0.08, COPING, ALL & ~BOTTOM)


## The mall's own entrances: a portal that stands out from the wall and above the roof, with the name on it.
func _entrances_of(walls: Array) -> void:
	var stone: Color = (Mall.LOOKS[_m.wall] as Array)[1].lerp(Color(0.9, 0.88, 0.84), 0.45)
	stone.a = PORTAL.a
	var kind: String = _m.glass
	var name_ := Mall.brands.size() + int(_m.number)
	for w: Dictionary in walls:
		if int(_m.ent[w.q]) != 0:
			continue
		var half: float = float(w.seg) * 0.5
		_doors.append([w.mid, w.out, McFatface.right_of(w.out)])
		_face(w.mid, _floor, w.out)
		var top := clampf(float(_m.roof) + 1.3, 7.2, 12.5)
		for s: float in [-1.0, 1.0]:
			var x := s * (half + 0.35)
			# Two entrances in a corner: not in the other's way.
			var foot: Vector2 = w.mid + McFatface.right_of(w.out) * x + w.out * 0.5
			if _in_the_way(foot, w.q, 2.6):
				continue
			box(x - 0.55, x + 0.55, -0.3, top, -0.2, 0.95, stone, ALL & ~BOTTOM)
			box(x - 0.62, x + 0.62, -0.3, 0.75, -0.2, 1.02, stone.darkened(0.35), ALL & ~BOTTOM)
			box(x - 0.64, x + 0.64, top, top + 0.22, -0.3, 1.05, COPING)
			bump(x - 0.55, x + 0.55, 0.0, top, 0.0, 0.95)
		box(-half + 0.2, half - 0.2, GLASS_TOP, top - 0.35, -0.2, 0.62, stone)
		box(-half + 0.2, half - 0.2, top - 0.35, top - 0.12, -0.3, 0.74, COPING)
		# What stands on it differs with the mall's roofs.
		match kind:
			"dome":
				_arch(half - 0.2, top - 0.12, 1.9, 0.62, stone)
			"ridge", "tower":
				for z: float in [0.60, -0.10]:
					quad(Vector3(-half + 0.1, top - 0.12, z), Vector3(half - 0.1, top - 0.12, z), Vector3(0.0, top + 1.9, z), Vector3(0.0, top + 1.9, z), Vector3.BACK if z > 0.0 else Vector3.FORWARD, PANE if kind == "ridge" else stone,
						Vector2.ZERO, Vector2(half * 2.0, 0), Vector2(half, 2), Vector2(half, 2))
				for s: float in [-1.0, 1.0]:
					quad(Vector3(s * half, top - 0.12, -0.25), Vector3(s * half, top - 0.12, 0.85), Vector3(0.0, top + 2.0, 0.85), Vector3(0.0, top + 2.0, -0.25), Vector3(s * 2.0, half, 0).normalized(), FRAME, Vector2.ZERO, Vector2(1, 0), Vector2(1, half), Vector2(0, half))
					rod(Vector3(s * half, top - 0.12, 0.7), Vector3(0, top + 1.95, 0.7), 0.10, FRAME, 6)
		var wide := minf(half * 2.0 - 1.2, (top - 0.55 - GLASS_TOP) * 4.0 * 0.92)
		_lit_box(name_, 0.0, (GLASS_TOP + top - 0.35) * 0.5, 0.62, wide)
		# A roof against the rain, on two columns.
		var ok := true
		for x: float in [-half, 0.0, half]:
			var foot: Vector2 = w.mid + McFatface.right_of(w.out) * x + w.out * 3.4
			ok = ok and _is_free(foot, 0.4, 0.1) and not _in_the_way(foot, w.q, 4.5)
		box(-half + 0.2, half - 0.2, 4.40, 4.66, 0.0, 3.4 if ok else 1.5, DARK)
		quad(Vector3(-half + 0.5, 4.39, 0.2), Vector3(half - 0.5, 4.39, 0.2), Vector3(half - 0.5, 4.39, 3.2 if ok else 1.3), Vector3(-half + 0.5, 4.39, 3.2 if ok else 1.3), Vector3.DOWN, Color(0.95, 0.93, 0.86, K.PAINT / 255.0),
			Vector2.ZERO, Vector2(half * 2.0, 0), Vector2(half * 2.0, 3), Vector2(0, 3))
		if ok:
			for x: float in [-half + 0.6, half - 0.6]:
				turned(x, 3.0, [Vector2(0.30, -0.3), Vector2(0.30, 0.6), Vector2(0.17, 0.62), Vector2(0.17, 4.40)], 12, stone)
				bump(x - 0.2, x + 0.2, 0.0, 4.4, 2.8, 3.2)
		detail(true)
		for i in 4:
			var x := -half + (i + 0.5) * half * 0.5
			turned(x, 0.9 if not ok else 1.9, [Vector2(0.13, 4.36), Vector2(0.13, 4.40), Vector2(0.0, 4.40)], 8, Color(1.0, 0.96, 0.86, K.AM_LAMP / 255.0))
		detail(false)


## Is a point within `far` meters in front of an entrance other than q?
func _in_the_way(p: Vector2, q: int, far: float) -> bool:
	for n in _ring_.size():
		if n != q and int(_m.ent[n]) >= 0 and p.distance_to(Geometry2D.get_closest_point_to_segment(p, _ring_[n], _ring_[(n + 1) % _ring_.size()])) < far:
			return true
	return false


## A round gable: half an ellipse on top of a wall.
func _arch(half: float, y: float, high: float, z: float, col: Color) -> void:
	var n := 14
	for i in n:
		var a := PI * i / n
		var b := PI * (i + 1) / n
		var p := Vector2(-cos(a) * half, sin(a) * high)
		var q := Vector2(-cos(b) * half, sin(b) * high)
		for side_: float in [z, -0.15]:
			quad(Vector3(p.x, y, side_), Vector3(q.x, y, side_), Vector3(q.x, y + q.y, side_), Vector3(p.x, y + p.y, side_), Vector3.BACK if side_ == z else Vector3.FORWARD, col, Vector2(p.x, 0), Vector2(q.x, 0), q, p)
		var nrm := Vector3(-cos((a + b) * 0.5) * high, sin((a + b) * 0.5) * half, 0).normalized()
		quad(Vector3(p.x, y + p.y, -0.2), Vector3(q.x, y + q.y, -0.2), Vector3(q.x, y + q.y, z + 0.12), Vector3(p.x, y + p.y, z + 0.12), nrm, COPING, Vector2.ZERO, Vector2(p.distance_to(q), 0), Vector2(p.distance_to(q), 1), Vector2(0, 1))


## A department store has its name on its best walls and over its doors.
func _store_signs(walls: Array) -> void:
	for n in _m.anchors.size():
		var a: Dictionary = _m.anchors[n]
		var high: float = a.h
		var mine := walls.filter(func(w): return w.free and int(_m.who[w.q]) == n)
		var done := []
		# Over the doors: a panel of the store's own, higher than the wall if that is low.
		for w: Dictionary in mine:
			if int(_m.ent[w.q]) < 1:
				continue
			_doors.append([w.mid, w.out, McFatface.right_of(w.out)])
			_face(w.mid, _floor, w.out)
			var half: float = float(w.seg) * 0.5
			var wide := clampf(float(w.seg) * 0.95, 4.0, 9.5)
			var y := maxf(GLASS_TOP + 0.35 + wide * 0.125, minf(high - 1.2 - wide * 0.125, 9.0))
			var top := maxf(y + wide * 0.125 + 0.5, high + 0.42)
			var c := Color((Mall.ANCHORS.get(Mall.brands[int(a.b)][0], [0, Color(0.82, 0.79, 0.72)]) as Array)[1]).lerp(Color(0.94, 0.93, 0.90), 0.5)
			c.a = PORTAL.a
			box(-half - 0.6, half + 0.6, GLASS_TOP, top, -0.25, 0.45, c)
			box(-half - 0.68, half + 0.68, top, top + 0.18, -0.32, 0.55, COPING)
			for s: float in [-1.0, 1.0]:
				var x := s * (half + 0.12)
				box(x - 0.48, x + 0.48, -0.3, GLASS_TOP, -0.1, 0.45, c, ALL & ~BOTTOM)
				bump(x - 0.48, x + 0.48, 0.0, GLASS_TOP, 0.0, 0.45)
			_lit_box(int(a.b), 0.0, y, 0.45, wide)
			done.append(w.out)
		# And large on the longest wall of every other side.
		mine.sort_custom(func(x, y): return x.seg > y.seg)
		for w: Dictionary in mine:
			if int(_m.ent[w.q]) >= 0 or float(w.seg) < 9.0 or done.any(func(d): return d.dot(w.out) > 0.7):
				continue
			done.append(w.out)
			var wide := minf(float(w.seg) * 0.55, minf((high - 2.6) * 2.4, 15.0))
			if wide < 3.0:
				continue
			_face(w.mid, _floor, w.out)
			_lit_box(int(a.b), 0.0, high - 0.75 - wide * 0.125, 0.0, wide)


# ------------------------------------------------------------------ the roof

## Glass over the concourses: gables over the long ones, domes and pyramids over the courts.
func _skylights() -> void:
	at = Transform3D.IDENTITY
	var y: float = _floor + float(_m.high)
	var kind: String = _m.glass
	for sky: Array in _m.sky:
		var poly := Mall.local(_m, _k, sky)
		var c := Vector2.ZERO
		for p in poly:
			c += p / poly.size()
		_ring_of(poly, y - 0.2, poly, y + 0.45, FRAME)
		if poly.size() == 4:
			var long := 0 if poly[0].distance_to(poly[1]) > poly[1].distance_to(poly[2]) else 1
			var p := [poly[long], poly[long + 1], poly[(long + 2) % 4], poly[(long + 3) % 4]]
			var wide: float = p[1].distance_to(p[2])
			var base := y + 0.45
			if kind == "clerestory":
				# Upright windows under a flat lid.
				_ring_of(poly, base, poly, base + 1.5, PANE)
				for q in 4:
					var n := maxi(1, roundi(poly[q].distance_to(poly[(q + 1) % 4]) / 1.8))
					for i in n:
						var e := poly[q].lerp(poly[(q + 1) % 4], float(i) / n)
						rod(Vector3(e.x, base, e.y), Vector3(e.x, base + 1.5, e.y), 0.06, FRAME, 4)
				var lid := PackedVector2Array()
				for e in poly:
					lid.append(c + (e - c) + (e - c).normalized() * 0.5)
				_ring_of(lid, base + 1.5, lid, base + 1.8, COPING)
				_quad4(lid, base + 1.8, COPING)
				_solid_box(poly, y - 0.2, base + 1.8)
				continue
			var up := clampf(wide * 0.30, 0.8, 3.2)
			var in_: Vector2 = (p[1] - p[0]).normalized() * wide * 0.32
			var r0: Vector2 = (p[0] + p[3]) * 0.5 + in_
			var r1: Vector2 = (p[1] + p[2]) * 0.5 - in_
			if (r1 - r0).dot(in_) < 0.0:
				r0 = (r0 + r1) * 0.5
				r1 = r0
			_pane3(p[0], p[1], base, r1, r0, base + up, c)
			_pane3(p[2], p[3], base, r0, r1, base + up, c)
			_pane3(p[1], p[2], base, r1, r1, base + up, c)
			_pane3(p[3], p[0], base, r0, r0, base + up, c)
			rod(Vector3(r0.x, base + up, r0.y), Vector3(r1.x, base + up, r1.y), 0.08, FRAME, 5)
			var bars := maxi(2, roundi(p[0].distance_to(p[1]) / 1.8))
			for i in range(bars + 1):
				var f := float(i) / bars
				var ridge: Vector2 = r0 + (r1 - r0) * f
				for side_: Array in [[p[0], p[1]], [p[3], p[2]]]:
					var e: Vector2 = (side_[0] as Vector2).lerp(side_[1], f)
					rod(Vector3(e.x, base, e.y), Vector3(ridge.x, base + up, ridge.y), 0.05, FRAME, 4)
			_solid_box(poly, y - 0.2, base + up * 0.5)
			continue
		# Round: a dome, or as many panes that meet in a point.
		var r := 0.0
		for p in poly:
			r = maxf(r, p.distance_to(c))
		var rings := [[1.0, 0.0], [0.90, 0.36], [0.68, 0.69], [0.36, 0.92], [0.0, 1.0]] if kind == "dome" else ([[1.0, 0.0], [0.62, 0.42], [0.62, 0.62], [0.0, 1.0]] if kind == "tower" else [[1.0, 0.0], [0.0, 1.0]])
		var high := r * (0.62 if kind == "dome" else (0.95 if kind == "tower" else 0.45))
		for i in rings.size() - 1:
			var a := PackedVector2Array()
			var b := PackedVector2Array()
			for p in poly:
				a.append(c + (p - c) * float(rings[i][0]))
				b.append(c + (p - c) * float(rings[i + 1][0]))
			var y0: float = y + 0.45 + high * float(rings[i][1])
			var y1: float = y + 0.45 + high * float(rings[i + 1][1])
			_ring_of(a, y0, b, y1, PANE)
			for q in poly.size():
				rod(Vector3(a[q].x, y0, a[q].y), Vector3(b[q].x, y1, b[q].y), 0.07, FRAME, 4)
				if i > 0:
					var n := (q + 1) % poly.size()
					rod(Vector3(a[q].x, y0, a[q].y), Vector3(a[n].x, y0, a[n].y), 0.05, FRAME, 4)
		if kind != "ridge":
			rod(Vector3(c.x, y + 0.4 + high, c.y), Vector3(c.x, y + 2.6 + high, c.y), 0.05, FRAME, 5)
		_solid_box(poly, y - 0.2, y + 0.45 + high * 0.6)


## The band between two outlines with as many corners.
func _ring_of(a: PackedVector2Array, y0: float, b: PackedVector2Array, y1: float, col: Color) -> void:
	var c := Vector2.ZERO
	for p in a:
		c += p / a.size()
	for q in a.size():
		var n := (q + 1) % a.size()
		_pane3(a[q], a[n], y0, b[n], b[q], y1, c, col)


## One pane from a, b up to c, d; `mid` is on its inner side.
func _pane3(a: Vector2, b: Vector2, y0: float, c: Vector2, d: Vector2, y1: float, mid: Vector2, col := PANE) -> void:
	var p := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(c.x, y1, c.y), Vector3(d.x, y1, d.y)]
	var nrm: Vector3 = (p[1] - p[0]).cross(((p[2] + p[3]) - (p[0] + p[1])) * 0.5).normalized()
	var out := (a + b) * 0.5 - mid
	if nrm.dot(Vector3(out.x, 0.5, out.y)) < 0.0:
		nrm = -nrm
	var l := a.distance_to(b)
	var h: float = p[0].distance_to(p[3])
	quad(p[0], p[1], p[2], p[3], nrm, col, Vector2.ZERO, Vector2(l, 0), Vector2(l, h), Vector2(0, h))


func _quad4(r: PackedVector2Array, y: float, col: Color) -> void:
	quad(Vector3(r[0].x, y, r[0].y), Vector3(r[1].x, y, r[1].y), Vector3(r[2].x, y, r[2].y), Vector3(r[3].x, y, r[3].y), Vector3.UP, col, Vector2.ZERO, Vector2(r[0].distance_to(r[1]), 0), Vector2(r[0].distance_to(r[1]), r[1].distance_to(r[2])), Vector2(0, r[1].distance_to(r[2])))


## Something to bump into with this outline.
func _solid_box(r: PackedVector2Array, y0: float, y1: float) -> void:
	for q in r.size():
		var a := r[q]
		var b := r[(q + 1) % r.size()]
		solid.append_array([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)])
	for q in range(1, r.size() - 1):
		solid.append_array([Vector3(r[0].x, y1, r[0].y), Vector3(r[q].x, y1, r[q].y), Vector3(r[q + 1].x, y1, r[q + 1].y)])


## Air conditioners and fans, a few for every part of the roof.
func _machines() -> void:
	var box_ := Rect2(_ring_[0], Vector2.ZERO)
	for p in _ring_:
		box_ = box_.expand(p)
	var sky := (_m.sky as Array).map(func(s): return Mall.local(_m, _k, s))
	var up := (_m.get("up", []) as Array).map(func(s): return Mall.local(_m, _k, s))
	var stores := (_m.anchors as Array).map(func(s): return Mall.local(_m, _k, s.r))
	var level := func(p: Vector2) -> float:
		if not Geometry2D.is_point_in_polygon(p, _ring_):
			return -INF
		for n in stores.size():
			if Geometry2D.is_point_in_polygon(p, stores[n]):
				return _m.anchors[n].h
		for u: PackedVector2Array in up:
			if Geometry2D.is_point_in_polygon(p, u):
				return _m.high
		return _m.roof
	var step := 23.0
	for iy in int(box_.size.y / step) + 1:
		for ix in int(box_.size.x / step) + 1:
			var p := box_.position + Vector2(ix + rng.randf_range(0.2, 0.8), iy + rng.randf_range(0.2, 0.8)) * step
			var y: float = level.call(p)
			if y < 0.0 or rng.randf() < 0.2:
				continue
			var ok := true
			for o: Vector2 in [Vector2(3, 3), Vector2(-3, 3), Vector2(3, -3), Vector2(-3, -3), Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
				ok = ok and level.call(p + o) == y
			for s: PackedVector2Array in sky:
				ok = ok and Mall.away(p, s) > 4.5
			if not ok:
				continue
			_face(p, _floor + y, Vector2(1, 0) if rng.randf() < 0.5 else Vector2(0, 1))
			if rng.randf() < 0.7:
				var w := rng.randf_range(1.0, 1.9)
				var h := rng.randf_range(1.1, 1.8)
				soft(-w, w, 0.12, h, -1.0, 1.0, 0.05, Color(0.70, 0.71, 0.70, K.STEEL / 255.0))
				box(-w + 0.1, w - 0.1, 0.0, 0.12, -0.9, 0.9, DARK)
				turned(w * 0.45, 0.0, [Vector2(0.5, h), Vector2(0.5, h + 0.12), Vector2(0.0, h + 0.12)], 10, DARK_STEEL)
				bump(-w, w, 0.0, h, -1.0, 1.0)
			else:
				turned(0.0, 0.0, [Vector2(0.42, 0.0), Vector2(0.42, 0.5), Vector2(0.62, 0.55), Vector2(0.50, 0.85), Vector2(0.0, 0.95)], 10, FRAME)
				bump(-0.45, 0.45, 0.0, 0.9, -0.45, 0.45)


# ------------------------------------------------------------------ round the building

## Roll-up doors for trucks on the long plain walls far from the entrances.
func _loading(walls: Array) -> void:
	var doors := walls.filter(func(w): return int(_m.ent[w.q]) >= 0)
	var plain := walls.filter(func(w): return w.free and int(_m.ent[w.q]) < 0 and float(w.seg) > 13.0 and doors.all(func(d): return d.mid.distance_to(w.mid) > 34.0))
	plain.sort_custom(func(a, b): return a.seg > b.seg)
	var done := []
	var trailers := 0
	for w: Dictionary in plain:
		if done.size() >= 5 or done.any(func(p): return p.distance_to(w.mid) < 40.0):
			continue
		var e := McFatface.right_of(w.out)
		if not _is_free(w.mid + w.out * 6.0, 2.0, -2.0):
			continue
		done.append(w.mid)
		for i: int in [-1, 1]:
			# At one end, clear of the name on the wall.
			var p: Vector2 = w.mid + e * (float(w.seg) * 0.5 - 4.5 - (i + 1) * 2.1)
			_face(p, _floor, w.out)
			for y in 5:
				soft(-1.30, 1.30, 0.02 + y * 0.58, 0.58 + y * 0.58, 0.03, 0.11, 0.02, DOCK)
			for s: float in [-1.0, 1.0]:
				box(minf(s * 1.30, s * 1.62), maxf(s * 1.30, s * 1.62), -0.5, 3.3, 0.0, 0.40, BLACK)
			box(-1.62, 1.62, 2.95, 3.35, 0.0, 0.40, BLACK)
			bump(-1.62, 1.62, 0.0, 3.3, 0.0, 0.40)
			soft(-0.14, 0.14, 3.62, 3.82, 0.0, 0.24, 0.03, DARK_STEEL)
			if trailers < 3 and doors.all(func(d): return d.mid.distance_to(p) > 48.0) and rng.randf() < 0.45:
				var ok := true
				for d: float in [2.0, 5.0, 8.0, 11.0, 14.0]:
					ok = ok and _is_free(p + w.out * d, 1.3, -1.0)
				if ok:
					_plain_trailer(p + w.out * 0.6, w.out)
					trailers += 1


## _trailer() without a chain's name on it.
func _plain_trailer(p: Vector2, out: Vector2) -> void:
	_face(p, _low(_land, p + out * 7.0, 2.0), out)
	box(-1.28, 1.28, 1.15, 4.0, 0.0, 13.2, Color(0.88, 0.88, 0.87, K.RIBBED / 255.0))
	bump(-1.28, 1.28, 0.0, 4.0, 0.0, 13.2)
	for s: float in [-1.0, 1.0]:
		for z: float in [1.6, 2.8]:
			inside(Transform3D(Basis(Vector3.FORWARD, s * PI * 0.5), Vector3(s * 1.0, 0.52, z)), func():
				turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.52, 0.0), Vector2(0.52, 0.28), Vector2(0.28, 0.28), Vector2(0.24, 0.16), Vector2(0.0, 0.16)], 12, BLACK))
		box(s * 0.8 - 0.06, s * 0.8 + 0.06, 0.0, 1.15, 10.4, 10.5, DARK_STEEL, SIDES)
	box(-0.4, 0.4, 0.95, 1.15, 0.0, 13.0, DARK_STEEL, SIDES | BOTTOM)


## Bins, benches and posts against cars at the entrances.
func _before_the_doors(plan: Dictionary) -> void:
	if plan.is_empty():
		return
	var done := []
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		var out: Vector2 = -(d["in"] as Vector2)
		var e := McFatface.right_of(out)
		if done.any(func(p): return p.distance_to(d.c) < 9.0):
			continue
		done.append(d.c)
		_doors.append([d.c, out, e])
		for k in 9:
			var p: Vector2 = d.c + e * (k - 4) * 1.7 + out * 5.2
			if not _is_free(p, 0.3, 0.2) or _in_the_way(p, d.q, 4.8):
				continue
			_face(p, _low(_land, p, 0.2), out)
			turned(0.0, 0.0, [Vector2(0.10, -0.3), Vector2(0.10, 0.92), Vector2(0.07, 1.0), Vector2(0.0, 1.02)], 8, DARK)
			bump(-0.1, 0.1, 0, 1.0, -0.1, 0.1)
		_zebra(d.c + out * 1.2, out)
		for s: float in [-1.0, 1.0]:
			var p: Vector2 = d.c + e * s * 7.6 + out * 0.9
			if not _is_free(p, 0.5, 0.2) or _in_the_way(p, d.q, 3.0):
				continue
			_face(p, _low(_land, p, 0.4), out)
			turned(0.0, 0.0, [Vector2(0.30, 0.0), Vector2(0.30, 0.85), Vector2(0.24, 1.0), Vector2(0.0, 1.05)], 12, Color(0.40, 0.38, 0.34, K.PAINT / 255.0))
			bump(-0.3, 0.3, 0.0, 1.0, -0.3, 0.3)


## The sign by the nearest big road: the mall's name over those of its department stores.
func _pylon(walls: Array) -> void:
	var gates := walls.filter(func(w): return int(_m.ent[w.q]) == 0)
	if gates.is_empty():
		return
	var best := INF
	var spot := Vector2.ZERO
	var way := Vector2.RIGHT
	for r: Dictionary in _land.vec.get("roads", []):
		if not r.c in MAIN_ROADS or r.has("br"):
			continue
		var o: Array = r.p
		var worse: float = MAIN_ROADS.find(r.c) * 40.0
		for q in range(0, o.size() - 5, 3):
			var a := Vector2(o[q], o[q + 1])
			var b := Vector2(o[q + 3], o[q + 4])
			var l := a.distance_to(b)
			var x := 8.0
			while x < l:
				var p := a.lerp(b, x / l)
				x += 16.0
				for g: Dictionary in gates:
					var d: float = p.distance_to(g.mid) + worse
					if d >= best or p.distance_to(g.mid) < 60.0:
						continue
					var n := ((b - a) / l).orthogonal()
					if n.dot(g.mid - p) < 0.0:
						n = -n
					var s := p + n * (float(r.w) * 0.5 + 6.5)
					if Mall.away(s, _ring_) > 20.0 and _is_free(s, 2.4, 1.6):
						best = d
						spot = s
						way = ((b - a) / l)
	if best == INF:
		return
	_face(spot, _low(_land, spot, 1.0), way)
	var stone: Color = (Mall.LOOKS[_m.wall] as Array)[3]
	stone.a = K.PAINT / 255.0
	var big: Array = (_m.anchors as Array).map(func(a): return int(a.b))
	var rows := mini(5, big.size())
	var y := 2.0 + rows * 1.32
	box(-3.2, 3.2, -0.8, 1.0, -0.6, 0.6, stone, ALL & ~BOTTOM)
	for x: float in [-2.9, 2.9]:
		box(x - 0.22, x + 0.22, 1.0, y + 2.4, -0.28, 0.28, DARK)
	box(-3.4, 3.4, y + 2.4, y + 2.65, -0.42, 0.42, COPING)
	bump(-3.2, 3.2, 0.0, y + 2.4, -0.5, 0.5)
	box(-3.4, 3.4, y + 0.55, y + 2.35, -0.30, 0.30, DARK)
	for turn: float in [0.0, PI]:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
		_name(Mall.brands.size() + int(_m.number), 0.0, y + 1.45, 0.32, 6.6)
		for i in rows:
			_name(big[i], 0.0, y - 0.2 - i * 1.32, 0.24, 5.0)
		at = keep
	box(-2.6, 2.6, y - 0.2 - (rows - 1) * 1.32 - 0.66, y + 0.46, -0.22, 0.22, DARK)


## The glass bridge between the two halves of the Somerset Collection, over Big Beaver Road.
func _skywalk() -> void:
	var ends := {}
	for m: Dictionary in Mall.all():
		if not String(m.key).begins_with("somerset"):
			continue
		var north := String(m.key) == "somerset_n"
		if north and Mall.tile_of(m) != _k:
			return                  # drawn with the north mall
		var ring := Mall.local(m, _k, m.ring)
		for q in ring.size():
			if int(m.ent[q]) == 0:
				var mid := (ring[q] + ring[(q + 1) % ring.size()]) * 0.5
				# The north mall's southern entrance, the south mall's northern one (v runs south).
				if not ends.has(north) or (mid.y > ends[north][0].y) == north:
					ends[north] = [mid, float(m.z)]
	if ends.size() < 2:
		return
	var a: Vector2 = ends[true][0]
	var b: Vector2 = ends[false][0]
	var y: float = maxf(ends[true][1], ends[false][1]) + 5.6
	var dir := (b - a).normalized()
	var long := a.distance_to(b)
	var at_a := a + dir * 0.7
	# x runs along the bridge.
	at = Transform3D(Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(dir.x, 0, dir.y).cross(Vector3.UP)), Vector3(at_a.x, y, at_a.y))
	long -= 1.4
	box(0, long, -0.55, 0.0, -2.1, 2.1, FRAME)
	box(0, long, 3.0, 3.2, -2.2, 2.2, FRAME)
	for z: float in [-2.0, 2.0]:
		quad(Vector3(0, 0, z), Vector3(long, 0, z), Vector3(long, 3.0, z), Vector3(0, 3.0, z), Vector3(0, 0, signf(z)), PANE, Vector2.ZERO, Vector2(long, 0), Vector2(long, 3), Vector2(0, 3))
		var n := int(long / 3.0)
		for i in n + 1:
			box(i * long / n - 0.05, i * long / n + 0.05, 0.0, 3.0, z - 0.08, z + 0.08, FRAME, SIDES)
		box(0, long, 1.0, 1.08, z - 0.07, z + 0.07, FRAME)
	bump(0, long, -0.55, 3.2, -2.1, 2.1)
	var legs := maxi(3, int(long / 34.0))
	for i in range(1, legs):
		var x := i * long / legs
		for shift_: float in [0.0, 6.0, -6.0, 11.0, -11.0]:
			var p := at * Vector3(x + shift_, 0, 0)
			var foot := Vector2(p.x, p.z)
			if _is_free(foot, 1.6, 0.8):
				var g := _low(_land, foot, 1.0) - y
				for z: float in [-1.4, 1.4]:
					box(x + shift_ - 0.4, x + shift_ + 0.4, g - 0.5, -0.55, z - 0.4, z + 0.4, PORTAL, SIDES)
				bump(x + shift_ - 0.4, x + shift_ + 0.4, g, -0.55, -1.8, 1.8)
				break
