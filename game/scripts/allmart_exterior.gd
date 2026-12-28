class_name AllMartExterior
extends McFatExterior
## The outside of the All-Marts on a tile (and most of the Weijers', see WeijerExterior): the entrances with their portals, the signs, the fenced
## garden center, loading docks with trailers, what stands along the front, the sign by the road, and
## the parking lot with its lines, lamps and carts. Drawn in the tile's coordinates like McFatExterior.
## Safe on worker threads.

const EAVES := AllMart.HEIGHT
const LINE := Color(0.86, 0.86, 0.82, K.PAINT / 255.0)
const STALL := 2.75
const STALL_LONG := 5.4
const TILE := AllMart.TILE

var _amt: Dictionary
var _occ: Dictionary
var _ring_: PackedVector2Array


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	var near := SpeedballExterior.new()
	var tall := SpeedballExterior.new()
	near._land = t
	near._occ = occ
	for amt: Dictionary in t.get("amt", []):
		near.rng.seed = int(amt.seed)
		near.brand = amt.brand
		if not plans[amt.bi].is_empty():
			near._mart(t, amt, plans[amt.bi])
	if not t.get("open_water", false):
		near._lots()
		for sign: Dictionary in AllMart.signs_on(Vector2i(t.i, t.j)):
			tall.brand = sign.brand
			tall.rng.seed = int(sign.seed)
			tall._by_the_road(t, sign, occ)
	for c: Dictionary in Speedball.canopies_on(Vector2i(t.i, t.j)):
		tall.brand = Speedball.BRAND
		tall._land = t
		tall._occ = occ
		tall._fuel(c)
	near.at = Transform3D.IDENTITY
	var solid_ := near.solid
	solid_.append_array(tall.solid)
	if near.main.idx.is_empty() and near.fine.idx.is_empty() and tall.main.idx.is_empty():
		return {}
	var out := {"near": near.main.mesh(), "fine": near.fine.mesh(), "tall": tall.main.mesh(),
		"tris": [near.main.v, near.main.idx], "walls": solid_}               # for RoofAccess
	if not solid_.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid_)
		out["shape"] = shape
	out["corrals"] = PackedVector2Array(near._posts[1])      # no cars there
	out["trailers"] = near._trailers
	return out


func _ground(p: Vector2) -> float:
	return MapTileBuilder.height_at(_land, p.x, p.y)


## Nothing built and no road within r of a point?
func _is_free(p: Vector2, r := 1.0, road := 0.5) -> bool:
	if not Rect2(2, 2, TILE - 4, TILE - 4).has_point(p):
		return false
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if InteriorBuilder._inside_other(_occ, p + o, -1):
			return false
	return not _near_road(p, road)


var _segs := {}                  ## 16 m cells -> [[a, b, half the road's width, for walkers?], ...]


## _on_road() for asking often.
func _near_road(p: Vector2, margin: float) -> bool:
	if _segs.is_empty():
		_segs[Vector2i(-99, -99)] = []
		for r: Dictionary in _land.vec.get("roads", []):
			if String(r.c).begins_with("water_") or r.has("br"):
				continue
			var o: Array = r.p
			var walk: bool = r.c in ["footway", "sidewalk", "path", "steps", "cycleway"]
			for k in range(0, o.size() - 5, 3):
				var a := Vector2(o[k], o[k + 1])
				var b := Vector2(o[k + 3], o[k + 4])
				var box_ := Rect2(a, Vector2.ZERO).expand(b).grow(8.0)
				for y in range(floori(box_.position.y / 16.0), floori(box_.end.y / 16.0) + 1):
					for x in range(floori(box_.position.x / 16.0), floori(box_.end.x / 16.0) + 1):
						if not _segs.has(Vector2i(x, y)):
							_segs[Vector2i(x, y)] = []
						_segs[Vector2i(x, y)].append([a, b, float(r.w) * 0.5, walk])
	for e: Array in _segs.get(Vector2i(floori(p.x / 16.0), floori(p.y / 16.0)), []):
		if Geometry2D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p) < (float(e[2]) + margin if not e[3] else minf(margin, 1.0)):
			return true
	return false


func _mart(t: Dictionary, amt: Dictionary, plan: Dictionary) -> void:
	_amt = amt
	_floor = plan.floor
	_l = {"theme": 0}
	_ring_ = InteriorBuilder._ring(t.vec.buildings[amt.bi])
	var area := InteriorBuilder._signed_area(_ring_)
	var walls := _walls(area)
	_edge(area, walls)
	_entrances(walls)
	_wall_signs(walls)
	_along_the_front(walls, plan)
	_garden_center()
	_docks(walls)
	_on_the_roof()
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.has("back"):
			_face(d.c, _floor, -(d["in"] as Vector2))
			detail(true)
			soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL)
			strip(-0.55, 0.55, 2.55, 2.82, 0.03, K.AM_DEPT_G, 1)
			detail(false)


func _walls(area: float) -> Array:
	var walls := []
	for q in _ring_.size():
		var p0 := _ring_[q]
		var p1 := _ring_[(q + 1) % _ring_.size()]
		var seg := p0.distance_to(p1)
		if seg < 0.05:
			continue
		var e := (p1 - p0) / seg
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		var mid := (p0 + p1) * 0.5
		walls.append({"q": q, "a": p0, "b": p1, "seg": seg, "out": out, "mid": mid, "free": not InteriorBuilder._inside_other(_occ, mid + out * 1.0, _amt.bi)})
	return walls


func _accent() -> Color:
	return [AM_BLUE, Color(0.10, 0.28, 0.58, K.ENAMEL / 255.0), Color(0.12, 0.30, 0.52, K.ENAMEL / 255.0)][_amt.style]


## A band round the building and a cap on its wall.
func _edge(area: float, walls: Array) -> void:
	var cap := Color(0.80, 0.80, 0.78, K.STEEL / 255.0)
	_sweep(_ring_, area, walls, [Vector2(0.0, EAVES - 0.15), Vector2(0.10, EAVES - 0.10), Vector2(0.10, EAVES + 0.75), Vector2(-0.25, EAVES + 0.75), Vector2(-0.25, EAVES)], cap)
	match int(_amt.style):
		AllMart.GRAY:
			_sweep(_ring_, area, walls, [Vector2(0.0, EAVES - 1.30), Vector2(0.06, EAVES - 1.30), Vector2(0.06, EAVES - 0.55), Vector2(0.0, EAVES - 0.55)], _accent())
		AllMart.BLUE:
			_sweep(_ring_, area, walls, [Vector2(0.0, EAVES - 2.2), Vector2(0.06, EAVES - 2.2), Vector2(0.06, EAVES - 0.5), Vector2(0.0, EAVES - 0.5)], _accent())
			_sweep(_ring_, area, walls, [Vector2(0.0, EAVES - 2.45), Vector2(0.07, EAVES - 2.45), Vector2(0.07, EAVES - 2.25), Vector2(0.0, EAVES - 2.25)], AM_SUN)
		_:
			_sweep(_ring_, area, walls, [Vector2(0.0, EAVES - 0.75), Vector2(0.12, EAVES - 0.70), Vector2(0.12, EAVES - 0.45), Vector2(0.0, EAVES - 0.40)], Color(0.52, 0.33, 0.26, K.PAINT / 255.0))


# ------------------------------------------------------------------ the front

## [the glass walls, the groceries' first]
func _doorways(walls: Array) -> Array:
	var side_ := McFatface.right_of(_amt.to) * (-1.0 if _amt.flip else 1.0)
	var out := walls.filter(func(w): return _amt.glass[w.q])
	out.sort_custom(func(a, b): return a.mid.dot(side_) > b.mid.dot(side_))
	return out


func _entrances(walls: Array) -> void:
	var list := _doorways(walls)
	var c := _accent()
	for n in list.size():
		var w: Dictionary = list[n]
		_face(w.mid, _floor, w.out)
		var half: float = float(w.seg) * 0.5
		var up := EAVES + (2.3 if list.size() == 1 or n == 0 else 1.7)
		var body: Color = [c, Color(0.88, 0.88, 0.86, K.PAINT / 255.0), Color(0.80, 0.73, 0.60, K.PAINT / 255.0)][_amt.style]
		for s: float in [-1.0, 1.0]:
			var x0 := minf(s * half, s * (half + 1.5))
			box(x0, x0 + 1.5, -1.6, up, -0.3, 2.2, body, ALL & ~BOTTOM)
			box(x0 - 0.05, x0 + 1.55, -1.6, 1.0, -0.3, 2.26, Color(0.45, 0.44, 0.42, K.TILES / 255.0), SIDES | TOP)
			bump(x0, x0 + 1.5, 0.0, 4.0, 0.0, 2.2)
		box(-half, half, 3.5, up, -0.3, 2.0, body, ALL)
		box(-half - 1.5, half + 1.5, up, up + 0.18, -0.35, 2.3, Color(0.80, 0.80, 0.78, K.STEEL / 255.0), ALL)
		box(-half, half, 3.44, 3.5, 0.3, 1.7, Color(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM)
		box(-half - 1.5, half + 1.5, 3.55, 3.75, 2.2, 2.26, AM_SUN)
		# What this door is for, over it; the name over that when there is only one.
		var z := 2.02
		if list.size() == 1:
			_name_and_face(0.0, EAVES - 0.35, half * 1.75, z)
			_plate_sign(0.0, 4.45, 4.4, K.AM_OUT_B, 2, z)
		elif n == 0:
			_plate_sign(0.0, 5.9, 8.4, K.AM_OUT_A, 0, z)
		else:
			_plate_sign(0.0, 6.75, 7.2, K.AM_OUT_A, 1, z)
			_plate_sign(0.0, 4.85, 7.2, K.AM_OUT_A, 2, z)


## One line of a sign texture on a box, four times as wide as high.
func _plate_sign(x: float, y: float, w: float, skin: int, row: int, z: float) -> void:
	box(x - w * 0.5, x + w * 0.5, y - w * 0.125, y + w * 0.125, z, z + 0.14, AM_NAVY, ALL & ~BACK & ~FRONT)
	strip(x - w * 0.5, x + w * 0.5, y - w * 0.125, y + w * 0.125, z + 0.14, skin, row)


func _name_and_face(x: float, y: float, w: float, z: float) -> void:
	var h := w * 0.166
	box(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z, z + 0.22, AM_BLUE, ALL & ~BACK & ~FRONT)
	store_sign(x - w * 0.5, x - w * 0.5 + h * 5.0, y - h * 0.5, y + h * 0.5, z + 0.22)
	print_front(x - w * 0.5 + h * 5.0, x + w * 0.5, y - h * 0.5, y + h * 0.5, z + 0.22, print_of(K.AM_CART))


func _wall_signs(walls: Array) -> void:
	var to: Vector2 = _amt.to
	var glass := _doorways(walls)
	var fronts := walls.filter(func(w): return w.free and not _amt.glass[w.q] and w.out.dot(to) > 0.95 and float(w.seg) > 4.0)
	if fronts.is_empty():
		return
	var side_ := McFatface.right_of(to) * (-1.0 if _amt.flip else 1.0)
	fronts.sort_custom(func(a, b): return a.mid.dot(side_) > b.mid.dot(side_))
	if glass.size() > 1:
		# The name on the longest wall between the doors.
		var best := {}
		for w: Dictionary in fronts:
			if w.mid.dot(side_) < glass[0].mid.dot(side_) and w.mid.dot(side_) > glass[-1].mid.dot(side_) and (best.is_empty() or float(w.seg) > float(best.seg)):
				best = w
		if best.is_empty() or float(best.seg) < 9.0:
			best = fronts.reduce(func(a, b): return a if float(a.seg) > float(b.seg) else b)
		_face(best.mid, _floor, best.out)
		var w := minf(float(best.seg) * 0.72, 21.0)
		var y := 5.75
		box(-w * 0.5 - 1.2, w * 0.5 + 1.2, y - w * 0.083 - 0.9, EAVES + 1.9, -0.25, 0.45, [_accent(), Color(0.88, 0.88, 0.86, K.PAINT / 255.0), Color(0.80, 0.73, 0.60, K.PAINT / 255.0)][_amt.style], ALL)
		_name_and_face(0.0, y + 0.45, w, 0.45)
		_plate_sign(w * 0.5 - 2.6, y - w * 0.083 - 0.25, 4.4, K.AM_OUT_B, 2, 0.45)
	# Pickup at the groceries' end, the garden and the tires at the other.
	for e: Array in [[fronts[0], K.AM_OUT_A, 3, 1.0], [fronts[-1], K.AM_OUT_B, 0, -1.0]]:
		var w: Dictionary = e[0]
		var x := float(w.seg) * 0.5 - minf(4.5, float(w.seg) * 0.5)
		if McFatface.right_of(w.out).dot(side_) * float(e[3]) > 0.0:
			x = -x
		_face(w.mid, _floor, w.out)
		_plate_sign(x, 4.9, minf(5.6, float(w.seg) * 0.8), e[1], e[2], 0.02)
	var ends := walls.filter(func(w): return w.free and w.out.dot(-side_) > 0.95 and float(w.seg) > 22.0)
	if not ends.is_empty():
		var w: Dictionary = ends[0]
		var p: Vector2 = w.mid - to * float(w.seg) * 0.22
		_face(p, _floor, w.out)
		_plate_sign(0.0, 5.1, 6.4, K.AM_OUT_B, 1, 0.02)
		for k in 3:
			var x := -4.6 + k * 4.6
			for y in 5:
				soft(x - 1.6, x + 1.6, 0.02 + y * 0.66, 0.66 + y * 0.66, 0.03, 0.10, 0.02, CASE_WHITE)
			box(x - 1.7, x - 1.6, 0, 3.4, 0, 0.12, AM_SUN)
			box(x + 1.6, x + 1.7, 0, 3.4, 0, 0.12, AM_SUN)


## Draw a design standing on the ground: its back to a wall.
func _put(id: String, p: Vector2, out: Vector2, look := {}) -> void:
	var d := AllMartFloor.design(id)
	var size := HomeFurnish.Cat.size(rng, d)
	var l: Dictionary = HomeFurnish.Cat.look(rng, d, "budget")
	l.merge(look, true)
	var q := p + out * size.z * 0.5
	for s: float in [-0.5, 0.5]:
		if _near_road(q + McFatface.right_of(out) * size.x * s, 0.3):
			return
	_face(p, _low(_land, q, 0.5), out)
	var keep := _l
	l["brand"] = brand
	make(d, size, l, at * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.5, 0, 0)), rng.randi())
	_l = keep


func _along_the_front(walls: Array, plan: Dictionary) -> void:
	for w: Dictionary in _doorways(walls):
		var e := McFatface.right_of(w.out)
		_doors.append([w.mid, w.out, e])
		# Yellow posts against cars.
		for k in 11:
			var p: Vector2 = w.mid + e * (k - 5) * 1.6 + w.out * 4.2
			if not _is_free(p, 0.3, 0.2):
				continue
			_face(p, _low(_land, p, 0.2), w.out)
			turned(0.0, 0.0, [Vector2(0.09, -0.3), Vector2(0.09, 0.98), Vector2(0.06, 1.04), Vector2(0.0, 1.05)], 8, AM_SUN)
			bump(-0.09, 0.09, 0, 1.0, -0.09, 0.09)
		# Bins and carts beside the portal.
		for s: float in [-1.0, 1.0]:
			_put("m_bin", w.mid + e * s * (float(w.seg) * 0.5 + 2.1) + w.out * 0.1, w.out)
			_zebra(w.mid + e * s * 2.0, w.out)
	for w: Dictionary in walls:
		if not w.free or _amt.glass[w.q] or w.out.dot(_amt.to) < 0.95 or float(w.seg) < 8.0:
			continue
		var x := 3.4
		while x < float(w.seg) - 4.5:
			var p: Vector2 = w.a + (w.b - w.a).normalized() * x
			var ok := true
			for d: Dictionary in InteriorBuilder.all_doors(plan):
				ok = ok and p.distance_to(d.c) > 4.0
			if ok and rng.randf() < 0.75:
				var id: String = _outside()[rng.randi() % 10]
				_put(id, p + w.out * 0.08, w.out, {"goods": [K.G_WATER]})
			x += rng.randf_range(2.6, 7.0)


## What stands along the front wall, ten things.
func _outside() -> Array:
	return ["o_vending_drinks", "a_icechest", "a_bench", "a_watercooler", "a_cartrow", "a_soil", "a_grill", "o_vending_drinks", "a_plants", "a_mower"]


## Stripes for walkers from a door to the lot.
func _zebra(p: Vector2, out: Vector2) -> void:
	var e := McFatface.right_of(out)
	for k in 9:
		_line(p + out * (4.8 + k * 0.95) - e * 1.4, p + out * (4.8 + k * 0.95) + e * 1.4, 0.42, 0.07)


## A painted line on the ground from a to b, following it.
func _line(a: Vector2, b: Vector2, wide := 0.11, up := 0.05) -> void:
	if not (Rect2(0.5, 0.5, TILE - 1, TILE - 1).has_point(a) and Rect2(0.5, 0.5, TILE - 1, TILE - 1).has_point(b)):
		return
	at = Transform3D.IDENTITY
	var n := maxi(1, ceili(a.distance_to(b) / 2.8))
	var s := (b - a).normalized()
	s = Vector2(-s.y, s.x) * wide * 0.5
	for k in n:
		var p := a.lerp(b, float(k) / n)
		var q := a.lerp(b, float(k + 1) / n)
		var y0 := _ground(p) + up
		var y1 := _ground(q) + up
		quad(Vector3(p.x - s.x, y0, p.y - s.y), Vector3(q.x - s.x, y1, q.y - s.y), Vector3(q.x + s.x, y1, q.y + s.y), Vector3(p.x + s.x, y0, p.y + s.y), Vector3.UP, LINE, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.1), Vector2(0, 0.1))


# ------------------------------------------------------------------ the garden center

## A fenced yard against the garden end: plants, bags of soil, a roof over a part of it.
func _garden_center() -> void:
	var to: Vector2 = _amt.to
	var out := McFatface.right_of(to) * (1.0 if _amt.flip else -1.0)
	var ext := McFatface.extent(_ring_, out)
	var along: float = _amt.top - float(_amt.front)
	var door := {}
	for d: Array in _amt.doors:
		if d[2] == "garden":
			door = {"q": d[0], "s": d[1]}
	if door.is_empty():
		return
	var q: int = door.q
	var dc: Vector2 = _ring_[q] + (_ring_[(q + 1) % _ring_.size()] - _ring_[q]).normalized() * float(door.s)
	var wall := dc.dot(out)
	var deep := 17.0
	var long := 24.0
	var corner := func(o: float, a: float) -> Vector2: return out * (wall + o) + to * (along - 1.0 - a)
	for size: Array in [[17.0, 24.0], [12.0, 20.0], [8.0, 16.0], [0.0, 0.0]]:
		deep = size[0]
		long = size[1]
		if deep == 0.0:
			return
		var ok := true
		for i in 7:
			for j in 6:
				ok = ok and _is_free(corner.call(1.4 + (deep - 1.4) * j / 5.0, long * i / 6.0), 0.5, 0.2)
		if ok:
			break
	var frame := Color(0.16, 0.18, 0.20, K.STEEL / 255.0)
	var net := Color(0.24, 0.27, 0.30, K.MESH / 255.0)
	for e: Array in [[Vector2(0, 0), Vector2(deep, 0)], [Vector2(deep, 0), Vector2(deep, long)], [Vector2(deep, long), Vector2(0, long)]]:
		var a: Vector2 = corner.call(e[0].x, e[0].y)
		var b: Vector2 = corner.call(e[1].x, e[1].y)
		var n := roundi(a.distance_to(b) / 3.0)
		var dir := (b - a).normalized()
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			_face(p, _low(_land, p, 1.0), Vector2(dir.y, -dir.x))
			var half := a.distance_to(b) / n * 0.5
			# A gate stands open in the front.
			if e[0] == Vector2.ZERO and k == n / 2:
				box(-half, half, 2.9, 3.05, -0.04, 0.04, frame)
				strip(-half + 0.2, half - 0.2, 2.35, 2.35 + (half - 0.2) * 0.5, 0.06, K.AM_OUT_B, 0)
				continue
			box(-half - 0.04, -half + 0.04, -0.4, 3.05, -0.04, 0.04, frame, SIDES | TOP)
			box(-half, half, 2.95, 3.02, -0.03, 0.03, frame)
			box(-half, half, 0.05, 0.12, -0.03, 0.03, frame)
			front(-half, half, 0.12, 2.95, 0.0, net)
			bump(-half, half, 0.0, 3.0, -0.05, 0.05)
	# Half of it has a roof.
	var y := _floor + 4.2
	at = Transform3D.IDENTITY
	var r := [corner.call(0.0, long * 0.45), corner.call(deep, long * 0.45), corner.call(deep, long), corner.call(0.0, long)]
	for up: float in [0.0, 0.18]:
		var c := []
		for k in 4:
			c.append(Vector3(r[k].x, y + up - (0.35 if k in [1, 2] else 0.0), r[k].y))
		quad(c[0], c[1], c[2], c[3], Vector3.UP if up > 0.0 else Vector3.DOWN, Color(0.80, 0.81, 0.80, K.RIBBED / 255.0), Vector2(0, 0), Vector2(0, deep), Vector2(long * 0.5, deep), Vector2(long * 0.5, 0))
	for a: float in [long * 0.46, long * 0.72, long - 0.3]:
		var p: Vector2 = corner.call(deep - 0.3, a)
		_face(p, _low(_land, p, 0.3), out)
		box(-0.08, 0.08, -0.4, y - _low(_land, p, 0.3) - 0.3, -0.08, 0.08, frame, SIDES)
	for i in int((deep - 3.4) / 3.0):
		for j in int(long / 3.6):
			var p: Vector2 = corner.call(3.6 + i * 3.0, 2.2 + j * 3.6)
			if p.distance_to(dc) > 3.0 and rng.randf() < 0.85:
				_put(["a_plants", "a_plants", "a_soil", "a_soil", "a_flowers", "a_patio", "a_mower"][rng.randi() % 7], p, to)


# ------------------------------------------------------------------ the back

func _docks(walls: Array) -> void:
	var to: Vector2 = _amt.to
	var side_ := McFatface.right_of(to) * (-1.0 if _amt.flip else 1.0)
	var end := McFatface.extent(_ring_, side_)
	var trailers := 0
	for k in range(1, 5):
		# As in AllMartFloor._stock().
		var x: float = end[0][1] - (float(_amt.wide) * 0.34 + k * 4.2)
		var best := {}
		for w: Dictionary in walls:
			var a: float = w.a.dot(side_)
			var b: float = w.b.dot(side_)
			if w.free and w.out.dot(to) < -0.95 and minf(a, b) < x - 1.6 and maxf(a, b) > x + 1.6 and (best.is_empty() or w.mid.dot(to) < best.mid.dot(to)):
				best = w
		if best.is_empty():
			continue
		var p := side_ * x + to * (best.a as Vector2).dot(to)
		_face(p, _floor, best.out)
		for y in 5:
			soft(-1.30, 1.30, 0.02 + y * 0.58, 0.58 + y * 0.58, 0.03, 0.11, 0.02, CASE_WHITE)
		for s: float in [-1.0, 1.0]:
			box(minf(s * 1.30, s * 1.62), maxf(s * 1.30, s * 1.62), -1.0, 3.3, 0.0, 0.45, BLACK)
		box(-1.62, 1.62, 2.95, 3.35, 0.0, 0.45, BLACK)
		box(-1.45, 1.45, -1.1, 0.0, 0.0, 0.30, Color(0.60, 0.59, 0.56, K.PAINT / 255.0))
		digit(k, -0.35, 0.35, 3.45, 4.15, 0.03)
		if trailers < 2 and rng.randf() < 0.7:
			var ok := true
			for d: float in [2.0, 5.0, 8.0, 11.0, 14.0]:
				ok = ok and _is_free(p + best.out * d, 1.3, -1.0)
			if ok:
				_trailer(p + best.out * 0.6, best.out)
				trailers += 1


func _trailer(p: Vector2, out: Vector2) -> void:
	var y := _low(_land, p + out * 7.0, 2.0)
	_face(p, y, out)
	var white := Color(0.88, 0.88, 0.87, K.RIBBED / 255.0)
	box(-1.28, 1.28, 1.15, 4.0, 0.0, 13.2, white)
	bump(-1.28, 1.28, 0.0, 4.0, 0.0, 13.2)
	_trailers.append_array(PackedVector2Array([p, p + out * 13.2]))
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.30, 0, 6.6)), func(): _name_and_face(0.0, 2.7, 9.0, -0.2))
		for z: float in [1.6, 2.8]:
			inside(Transform3D(Basis(Vector3.FORWARD, s * PI * 0.5), Vector3(s * 1.0, 0.52, z)), func():
				turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.52, 0.0), Vector2(0.52, 0.28), Vector2(0.28, 0.28), Vector2(0.24, 0.16), Vector2(0.0, 0.16)], 12, BLACK))
		box(s * 0.8 - 0.06, s * 0.8 + 0.06, 0.0, 1.15, 10.4, 10.5, DARK_STEEL, SIDES)
	box(-0.4, 0.4, 0.95, 1.15, 0.0, 13.0, DARK_STEEL, SIDES | BOTTOM)


func _on_the_roof() -> void:
	var to: Vector2 = _amt.to
	var side_ := McFatface.right_of(to)
	for i in 4:
		for j in 3:
			var p: Vector2 = to * (float(_amt.top) - float(_amt.deep) * (j + 0.7) / 3.4) + side_ * (float(_amt.left) + float(_amt.wide) * (i + 0.5) / 4.0)
			if not Geometry2D.is_point_in_polygon(p, _ring_):
				continue
			_face(p, _floor + EAVES, to)
			soft(-1.6, 1.6, 0.05, 1.5, -1.0, 1.0, 0.04, Color(0.70, 0.71, 0.70, K.STEEL / 255.0))
			turned(0.7, 0.0, [Vector2(0.6, 1.5), Vector2(0.6, 1.6), Vector2(0.0, 1.6)], 12, DARK_STEEL)


# ------------------------------------------------------------------ the parking lot

## Stalls along the lanes in front of the stores near this tile (a lot may lie across its edge).
func _lots() -> void:
	for s: Array in AllMart.stores_near(Vector2i(_land.i, _land.j)):
		if s[5] == Speedball.BRAND:
			continue
		rng.seed = hash([s[0], s[1]])
		brand = s[5]
		for l: Array in AllMart.lanes(_land, s):
			_stalls(l[0], l[1], maxf(float(l[2].w) * 0.5, 2.6) + 0.35, (l[0] as Vector2).distance_to(l[1]))


func _stalls(a: Vector2, b: Vector2, off: float, long: float) -> void:
	var e := (b - a) / long
	var n := int((long - 5.0) / STALL)
	if n < 4:
		return
	var from := (long - n * STALL) * 0.5
	for s: float in [-1.0, 1.0]:
		var o := Vector2(-e.y, e.x) * s
		var last := false
		var corral := rng.randi_range(2, 14)
		for k in n:
			var p := a + e * (from + (k + 0.5) * STALL) + o * (off + STALL_LONG * 0.5)
			var cell := Vector2i((p / 2.2).round())
			var ok := not _taken.has(cell) and _is_free(p, 1.9, 0.4) and _is_free(p + o * 2.0, 0.5, 0.0)
			for d: Array in _doors:             # leave the way in free
				var v: Vector2 = p - d[0]
				ok = ok and (absf(v.dot(d[2])) > 8.0 or v.dot(d[1]) < 0.0 or v.dot(d[1]) > 16.5)
			for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				ok = ok and _taken.get(cell + q, o) == o
			if ok:
				_taken[cell] = o
				detail(true)
				for x: float in ([-0.5, 0.5] if not last else [0.5]):
					_line(p + e * x * STALL - o * STALL_LONG * 0.5, p + e * x * STALL + o * STALL_LONG * 0.5)
				detail(false)
				if carts and k == corral and _apart(p, 1, 32.0):
					_corral(p, o)
				elif k % 9 == 4 and _apart(p, 0, 24.0):
					_light(p + o * (STALL_LONG * 0.5 + 0.2), o)
				elif carts and rng.randf() < 0.012:
					_face(p, _low(_land, p, 0.4), e.rotated(rng.randf() * TAU))
					detail(true)
					cart(self, AM_BLUE)
					detail(false)
			last = ok


var carts := true                ## Shopping carts on the lot?
var _taken := {}
var _doors := []                 ## [middle, way out, along the wall] of the entrances
var _trailers := PackedVector2Array()        ## from, to of each one at a dock
var _posts := [[], []]           ## where lamps and corrals are


## At least so far from the others of its kind?
func _apart(p: Vector2, kind: int, far_: float) -> bool:
	if _posts[kind].any(func(o): return p.distance_to(o) < far_):
		return false
	_posts[kind].append(p)
	return true


func _corral(p: Vector2, o: Vector2) -> void:
	_face(p, _low(_land, p, 1.5), -o)
	for x: float in [-1.05, 1.05]:
		for y: float in [0.45, 0.95]:
			rod(Vector3(x, y, -2.4), Vector3(x, y, 2.4), 0.03, AM_BLUE, 5)
		for z: float in [-2.4, 0.0, 2.4]:
			box(x - 0.035, x + 0.035, -0.2, 1.0, z - 0.035, z + 0.035, AM_BLUE, SIDES | TOP)
		bump(x - 0.05, x + 0.05, 0.0, 1.0, -2.4, 2.4)
	box(-1.05, 1.05, 0.9, 0.98, -2.43, -2.37, AM_BLUE)
	box(-0.03, 0.03, 0.9, 2.3, -2.43, -2.37, DARK_STEEL, SIDES)
	box(-0.45, 0.45, 1.75, 2.65, -2.40, -2.36, AM_BLUE)
	print_front(-0.45, 0.45, 1.75, 2.65, -2.355, print_of(K.AM_CART))
	detail(true)
	for k in rng.randi_range(2, 9):
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3(-0.5 if k % 2 == 0 else 0.5, 0, 0.2 + (k / 2) * 0.28)), func(): cart(self, AM_BLUE))
	detail(false)


func _light(p: Vector2, o: Vector2) -> void:
	_face(p, _low(_land, p, 0.4), o)
	turned(0.0, 0.0, [Vector2(0.32, -0.3), Vector2(0.32, 0.75), Vector2(0.0, 0.75)], 10, Color(0.70, 0.68, 0.64, K.PAINT / 255.0))
	box(-0.08, 0.08, 0.75, 9.6, -0.08, 0.08, DARK_STEEL, SIDES)
	box(-0.05, 0.05, 9.45, 9.55, -1.1, 1.1, DARK_STEEL)
	for z: float in [-1.1, 1.1]:
		box(-0.22, 0.22, 9.40, 9.58, z - 0.38, z + 0.38, DARK_STEEL)
		box(-0.18, 0.18, 9.38, 9.40, z - 0.32, z + 0.32, Color(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM)
	bump(-0.3, 0.3, 0.0, 3.0, -0.3, 0.3)


# ------------------------------------------------------------------ by the road

func _by_the_road(t: Dictionary, amt: Dictionary, occ: Dictionary) -> void:
	var p: Vector2 = amt.sign.at
	if not Rect2(0, 0, TILE, TILE).has_point(p) or InteriorBuilder._inside_other(occ, p, -1):
		return
	_face(p, _low(t, p, 0.8), amt.sign.dir)
	var high: bool = amt.sign.tall
	var k := 2.0 if high else 1.0
	var foot := 15.0 if high else 2.2
	var w := 5.6 * k
	if high:
		turned(0.0, 0.0, [Vector2(0.8, -0.8), Vector2(0.8, 0.4), Vector2(0.6, 0.42), Vector2(0.42, foot + 0.5)], 14, Color(0.62, 0.63, 0.63, K.STEEL / 255.0))
		bump(-0.6, 0.6, 0.0, foot, -0.6, 0.6)
	else:
		box(-w * 0.5 - 0.3, w * 0.5 + 0.3, -0.8, 0.9, -0.55, 0.55, [Color(0.55, 0.54, 0.52, K.TILES / 255.0), Color(0.80, 0.80, 0.78, K.PAINT / 255.0), Color(0.55, 0.35, 0.27, K.TILES / 255.0)][amt.style])
		for x: float in [-w * 0.40, w * 0.40]:
			box(x - 0.2, x + 0.2, 0.9, foot, -0.2, 0.2, DARK_STEEL, SIDES)
		bump(-w * 0.5 - 0.3, w * 0.5 + 0.3, 0.0, 4.5, -0.5, 0.5)
	var d := 0.25 * k
	var h := w * 0.2
	box(-w * 0.5 - 0.1, w * 0.5 + 0.1, foot, foot + h + 0.2, -d, d, AM_NAVY)
	_both(w * 0.5, foot + 0.1, foot + 0.1 + h, d + 0.01, [K.AM_NAME_A, K.AM_NAME_B])
	var y := foot + h + 0.2
	var f := w * 0.27
	box(-f - 0.1, f + 0.1, y, y + f * 2.0 + 0.2, -d, d, AM_BLUE)
	_both(f, y + 0.1, y + 0.1 + f * 2.0, d + 0.01, [K.AM_CART])
	if not high:
		for turn: float in [0.0, PI]:
			inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), func(): strip(-1.5, 1.5, foot - 0.85, foot - 0.10, 0.12, K.AM_OUT_B, 2))
		box(-1.55, 1.55, foot - 0.9, foot - 0.05, -0.11, 0.11, AM_NAVY)
