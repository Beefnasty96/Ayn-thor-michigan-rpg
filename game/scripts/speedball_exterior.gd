class_name SpeedballExterior
extends WeijerExterior
## The outside of a Speedball: the band round the shop, the name over its door, what stands along the
## front, the canopies with their pumps, the price sign by the road. What isn't a Speedball goes on to
## WeijerExterior.

const UNDER := 4.5               ## clear height under a canopy
const FASCIA := 0.95
const CONCRETE := Color(0.64, 0.63, 0.60, K.PAINT / 255.0)


func _mart(t: Dictionary, amt: Dictionary, plan: Dictionary) -> void:
	if brand != Speedball.BRAND:
		super(t, amt, plan)
		return
	_amt = amt
	_floor = plan.floor
	_l = {"theme": 0}
	_ring_ = InteriorBuilder._ring(t.vec.buildings[amt.bi])
	var area := InteriorBuilder._signed_area(_ring_)
	var walls := _walls(area)
	_band(area, walls)
	_shop_front(walls)
	_shop_sides(walls, plan)
	_roof_units()
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.has("back"):
			_face(d.c, _floor, -(d["in"] as Vector2))
			detail(true)
			soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL)
			strip(-0.45, 0.45, 2.55, 2.775, 0.03, K.SB_DEPT_B, 3)
			detail(false)


## A band under the edge of the roof, all round: orange, or dark, with a thin line of yellow.
func _band(area: float, walls: Array) -> void:
	var y := Speedball.HEIGHT
	var c: Color = [FLAME, FLAME, TAR][int(_amt.style) % 3]
	_sweep(_ring_, area, walls, [Vector2(0.0, y - 0.80), Vector2(0.10, y - 0.80), Vector2(0.10, y + 0.45), Vector2(-0.20, y + 0.45), Vector2(-0.20, y)], c)
	_sweep(_ring_, area, walls, [Vector2(0.10, y - 0.72), Vector2(0.115, y - 0.72), Vector2(0.115, y - 0.60), Vector2(0.10, y - 0.60)], [LEMON, FOAM, FLAME][int(_amt.style) % 3])


func _shop_front(walls: Array) -> void:
	for w: Dictionary in _doorways(walls):
		_face(w.mid, _floor, w.out)
		var half: float = float(w.seg) * 0.5
		# The name on a raised piece over the glass.
		var wide := clampf(float(w.seg) * 0.62, 3.0, 8.5)
		var h := wide * 0.2
		var y0 := 3.42
		var high := maxf(y0 + h + 0.25, Speedball.HEIGHT + 0.75)
		box(-wide * 0.5 - 0.35, wide * 0.5 + 0.35, y0 - 0.12, high, -0.25, 0.30, FLAME)
		box(-wide * 0.5 - 0.42, wide * 0.5 + 0.42, high, high + 0.12, -0.30, 0.36, TAR)
		var y := (y0 + high) * 0.5
		store_sign(-wide * 0.5, wide * 0.5, y - h * 0.5, y + h * 0.5, 0.305)
		# A small roof over the door.
		box(-half - 0.2, half + 0.2, 3.02, 3.14, 0.0, 1.35, TAR)
		box(-half + 0.2, half - 0.2, 3.005, 3.02, 0.5, 0.85, Color(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM)
		var e := McFatface.right_of(w.out)
		var door: Vector2 = w.mid
		for d: Array in _amt.doors:
			if d[0] == w.q:
				door = w.a + (w.b - w.a).normalized() * (float(d[1]) + InteriorBuilder.DOOR_W * 0.5)
		for k in roundi(half * 2.0 / 1.5) + 1:
			var p: Vector2 = w.mid + e * (-half + k * 1.5) + w.out * 2.3
			if p.distance_to(door + w.out * 2.3) < 0.7 or not _is_free(p, 0.3, -1.0) or _under_way(p):
				continue
			_face(p, _low(_land, p, 0.2), w.out)
			turned(0.0, 0.0, [Vector2(0.08, -0.3), Vector2(0.08, 0.95), Vector2(0.05, 1.01), Vector2(0.0, 1.02)], 8, LEMON)
			bump(-0.08, 0.08, 0, 1.0, -0.08, 0.08)


## Is a point where an island of pumps is?
func _under_way(p: Vector2) -> bool:
	for c: Dictionary in Speedball.canopies_on(Vector2i(_land.i, _land.j)):
		var v: Vector2 = p - c.at
		if absf(v.dot(c.along)) < float(c.long) * 0.5 and absf(v.dot(Vector2(-c.along.y, c.along.x))) < float(c.wide) * 0.5 - 0.5:
			return true
	return false


func _shop_sides(walls: Array, plan: Dictionary) -> void:
	var doors := InteriorBuilder.all_doors(plan)
	var used := 0
	var plates := [[K.SB_OUT, 1], [K.SB_OUT, 0], [K.SB_OUT, 2]]
	var order := walls.filter(func(w): return w.free and not _amt.glass[w.q] and float(w.seg) > 1.6)
	order.sort_custom(func(a, b): return a.out.dot(_amt.to) * 100.0 + float(a.seg) > b.out.dot(_amt.to) * 100.0 + float(b.seg))
	var things := ["s_icebox", "s_propane", "s_firewood", "s_washer", "s_trash", "o_vending_drinks", "s_firewood", "s_icebox"]
	var next := rng.randi() % 3
	for w: Dictionary in order:
		var ahead: float = w.out.dot(_amt.to)
		if ahead < -0.7:
			continue
		if used < 3 and float(w.seg) > 2.6:
			_face(w.mid, _floor, w.out)
			_plate_sign(0.0, 3.1, minf(2.8, float(w.seg) - 0.4), plates[used][0], plates[used][1], 0.0)
			used += 1
		var x := 0.5
		var most := 4 if ahead > 0.7 else 2
		while x < float(w.seg) - 1.9 and most > 0:
			var id: String = things[next % things.size()]
			var size: float = AllMartFloor.design(id).w[1]
			var p: Vector2 = w.a + (w.b - w.a).normalized() * (x + size * 0.5)
			if x + size < float(w.seg) - 0.2 and doors.all(func(d): return p.distance_to(d.c) > 1.4 + size * 0.5) and _is_free(p + w.out * 0.7, 0.4, -1.0):
				_put(id, p + w.out * 0.10, w.out, {"goods": [K.G_OIL]} if id == "s_washer" else {})
				next += 1
				most -= 1
				x += size + rng.randf_range(0.3, 1.2)
			else:
				x += 0.4
	# Air, at a corner of the lot.
	if not order.is_empty():
		var w: Dictionary = order[-1]
		for e: Dictionary in order:
			if absf(e.out.dot(_amt.to)) < 0.5:
				w = e
		var p: Vector2 = w.mid + w.out * 3.2
		if _is_free(p, 0.8, 0.3) and not _under_way(p):
			_put("s_air", p, w.out)


func _roof_units() -> void:
	var to: Vector2 = _amt.to
	var side_ := McFatface.right_of(to)
	for i in (2 if float(_amt.wide) > 14.0 else 1):
		var p: Vector2 = to * (float(_amt.top) - float(_amt.deep) * 0.6) + side_ * (float(_amt.left) + float(_amt.wide) * (0.32 + 0.38 * i))
		if Geometry2D.is_point_in_polygon(p, _ring_):
			_face(p, _floor + Speedball.HEIGHT, to)
			soft(-1.1, 1.1, 0.05, 1.05, -0.75, 0.75, 0.04, Color(0.70, 0.71, 0.70, K.STEEL / 255.0))
			turned(0.45, 0.0, [Vector2(0.42, 1.05), Vector2(0.42, 1.13), Vector2(0.0, 1.13)], 12, DARK_STEEL)


# ------------------------------------------------------------------ the pumps

## A canopy with its columns, islands and pumps. c: see Speedball.canopies_on().
func _fuel(c: Dictionary) -> void:
	rng.seed = int(c.seed)
	_l = {"theme": 0}
	var along: Vector2 = c.along
	var over := Vector2(-along.y, along.x)
	var half := float(c.long) * 0.5
	var deep := float(c.wide) * 0.5
	var high := -INF
	for i in 5:
		for j in 3:
			var q: Vector2 = c.at + along * half * (i - 2) * 0.5 + over * deep * (j - 1)
			high = maxf(high, _ground(q.clamp(Vector2.ONE, Vector2.ONE * (TILE - 1))))
	var base := high + UNDER
	_face(c.at, base, over)
	var trim := 0.12
	box(-half, half, 0.0, FASCIA, -deep, deep, FLAME, SIDES)
	box(-half - 0.02, half + 0.02, -0.02, 0.13, -deep - 0.02, deep + 0.02, TAR, SIDES | BOTTOM)
	box(-half - 0.02, half + 0.02, 0.16, 0.24, -deep - 0.02, deep + 0.02, LEMON, SIDES)
	box(-half - 0.03, half + 0.03, FASCIA - trim, FASCIA, -deep - 0.03, deep + 0.03, FOAM, SIDES)
	flat(-half, half, -deep, deep, FASCIA - 0.25, Color(0.46, 0.46, 0.45, K.PAINT / 255.0))
	flat(-half, half, -deep, deep, -0.022, Color(0.90, 0.90, 0.88, K.RIBBED / 255.0), false)
	bump(-half, half, 0.0, FASCIA, -deep, deep)
	# The name on the long sides, Rollo at the ends.
	for turn in 4:
		var wide := (half if turn % 2 == 0 else deep)
		var out := (deep if turn % 2 == 0 else half) + 0.04
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO), func():
			var s := 2.05
			if wide > s + 0.6:
				box(-s - 0.08, s + 0.08, 0.10, 0.10 + s * 0.4 + 0.10, out - 0.1, out + 0.06, FLAME)
				store_sign(-s, s, 0.14, 0.14 + s * 0.4, out + 0.065)
			print_front(wide - 1.25, wide - 0.3, 0.0, FASCIA, out + 0.01, print_of(K.SB_BALL)))
	# Lamps.
	var n := maxi(1, roundi(half * 2.0 / 7.8))
	var step := half * 2.0 / n
	for k in n:
		for z: float in [-deep * 0.55, 0.0, deep * 0.55]:
			for s: float in [-0.25, 0.25]:
				var x := -half + (k + 0.5 + s) * step
				box(x - 0.30, x + 0.30, -0.07, -0.02, z - 0.30, z + 0.30, Color(0.82, 0.82, 0.80, K.ENAMEL / 255.0), SIDES)
				box(x - 0.26, x + 0.26, -0.08, -0.07, z - 0.26, z + 0.26, Color(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM)
	# An island across the canopy every seven or eight meters, with one, two or three pumps.
	var pumps := clampi(int((deep * 2.0 - 1.5) / 5.6), 1, 4)
	var number := 0
	for k in n:
		var spots := []
		for j in pumps:
			spots.append((j - (pumps - 1) * 0.5) * (deep * 2.0 - 1.0) / pumps)
		var mid: Vector2 = c.at + along * (-half + (k + 0.5) * step)
		for j in pumps:
			_island(mid + over * float(spots[j]), over, base, number, j == 0 or pumps < 3 or j == pumps - 1)
			number += 2


func _island(p: Vector2, over: Vector2, top: float, number: int, column: bool) -> void:
	if not Rect2(2, 2, TILE - 4, TILE - 4).has_point(p):
		return
	var y := _ground(p)
	var blocked := InteriorBuilder._inside_other(_occ, p, -1)
	var side_ := Vector2(over.y, -over.x)
	_face(p, y, side_)                       # x runs across the canopy
	if column:
		box(0.55, 0.85, -0.3, top - y, -0.15, 0.15, FOAM, SIDES)
		box(0.53, 0.87, 0.15, 1.15, -0.17, 0.17, FLAME, SIDES)
		bump(0.55, 0.85, 0.0, top - y, -0.15, 0.15)
	if blocked:
		return
	soft(-1.75, 1.75, -0.4, 0.13, -0.55, 0.55, 0.05, CONCRETE)
	box(-1.76, 1.76, 0.02, 0.10, -0.555, 0.555, LEMON, SIDES)
	var keep := at
	var pump := AllMartFloor.design("s_pump")
	var look := {"brand": brand}
	make(pump, Vector3(0.90, 2.15, 0.56), look, keep * Transform3D(Basis.IDENTITY, Vector3(-0.72, 0.13, -0.28)), rng.randi())
	if rng.randf() < 0.7:
		make(AllMartFloor.design("s_trash"), Vector3(0.52, 1.15, 0.52), look, keep * Transform3D(Basis.IDENTITY, Vector3(-1.50, 0.13, -0.26)), rng.randi())
	at = keep
	for q in 2:
		inside(Transform3D(Basis(Vector3.UP, q * PI), Vector3(0.70, 0, 0)), func():
			box(-0.14, 0.14, 2.0, 2.34, 0.15, 0.18, TAR)
			digit(number + q + 1, -0.13, 0.13, 2.02, 2.32, 0.182))
	for x: float in [-1.95, 1.95]:
		turned(x, 0.0, [Vector2(0.08, -0.4), Vector2(0.08, 0.92), Vector2(0.05, 0.98), Vector2(0.0, 0.99)], 8, LEMON)
		bump(x - 0.08, x + 0.08, 0.0, 1.0, -0.08, 0.08)


# ------------------------------------------------------------------ by the road

func _by_the_road(t: Dictionary, amt: Dictionary, occ: Dictionary) -> void:
	if brand != Speedball.BRAND:
		super(t, amt, occ)
		return
	var p: Vector2 = amt.sign.at
	if not Rect2(0, 0, TILE, TILE).has_point(p) or InteriorBuilder._inside_other(occ, p, -1):
		return
	_amt = amt
	_face(p, _low(t, p, 0.8), amt.sign.dir)
	var high: bool = amt.sign.tall
	var k := 2.0 if high else 1.0
	var foot := 14.0 if high else 1.5
	var half := 1.5 * k
	var name_h := half * 0.4
	var row := 0.62 * k
	var top := foot + 3.0 * row + name_h + 0.15 * k
	if high:
		for x: float in [-half * 0.5, half * 0.5]:
			turned(x, 0.0, [Vector2(0.40, -0.8), Vector2(0.40, 0.4), Vector2(0.28, 0.42), Vector2(0.24, foot + 0.4)], 12, Color(0.62, 0.63, 0.63, K.STEEL / 255.0))
			bump(x - 0.3, x + 0.3, 0.0, foot, -0.3, 0.3)
	else:
		box(-half - 0.25, half + 0.25, -0.8, 0.45, -0.45, 0.45, [Color(0.60, 0.60, 0.58, K.TILES / 255.0), Color(0.56, 0.38, 0.30, K.TILES / 255.0), Color(0.42, 0.42, 0.44, K.TILES / 255.0)][int(amt.style) % 3])
		for x: float in [-half + 0.12, half - 0.12]:
			box(x - 0.12, x + 0.12, 0.45, top + 0.1, -0.16, 0.16, TAR, SIDES | TOP)
		bump(-half - 0.2, half + 0.2, 0.0, top, -0.3, 0.3)
	var d := 0.17 * k
	box(-half, half, foot, top, -d, d, TAR)
	_both(half - 0.02, top - name_h, top, d + 0.006, [K.AM_NAME_A, K.AM_NAME_B])
	var r := 0.72 * k
	box(-r, r, top, top + r * 2.0, -d, d, TAR)
	_both(r - 0.03, top + 0.03, top + r * 2.0 - 0.03, d + 0.006, [K.AM_CART])
	# Three prices: nobody has changed them for a while, and a few of the lights are gone.
	var cost := rng.randi_range(305, 389)
	for q in 3:
		var y := foot + (2 - q) * row + 0.06 * k
		var cells := [12 + q, cost / 100, cost / 10 % 10, cost % 10, 10]
		cost += rng.randi_range(18, 52)
		for n in 5:
			if n > 0 and rng.randf() < 0.05:
				cells[n] = 11
		var width := (half * 2.0 - 0.2 * k) / 5.0
		for turn: float in [0.0, PI]:
			inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), func():
				for n in 5:
					var c: int = cells[n]
					var x := -half + 0.1 * k + n * width
					patch(x, x + width, y, y + row - 0.08 * k, d + 0.006, print_of(K.SB_PRICE), c % 4 * 0.25, (c % 4 + 1) * 0.25, 1.0 - (c / 4 + 1) * 0.25, 1.0 - (c / 4) * 0.25)
				box(-half + 0.1 * k + 2.0 * width - 0.02 * k, -half + 0.1 * k + 2.0 * width + 0.02 * k, y + 0.05 * k, y + 0.10 * k, d + 0.006, d + 0.012 * k, FLAME))
