class_name WeijerExterior
extends AllMartExterior
## The outside of a Weijer, where it isn't an All-Mart in other colors: gabled porches on brick posts, a
## stepped front with the name between them, a green awning, the bottle return, the pony on its post by
## the road. What isn't a Weijer goes on to AllMartExterior.

const ROOF := Color(0.13, 0.33, 0.24, K.RIBBED / 255.0)
const TRIM := Color(0.90, 0.86, 0.76, K.PAINT / 255.0)


func _brick() -> Color:
	return [Color(0.60, 0.32, 0.25, K.TILES / 255.0), Color(0.58, 0.52, 0.44, K.TILES / 255.0), Color(0.48, 0.27, 0.22, K.TILES / 255.0)][int(_amt.style) % 3]


func _body() -> Color:
	return [Color(0.62, 0.34, 0.27, K.PAINT / 255.0), Color(0.76, 0.69, 0.58, K.PAINT / 255.0), Color(0.88, 0.87, 0.82, K.PAINT / 255.0)][int(_amt.style) % 3]


func _edge(area: float, walls: Array) -> void:
	if brand == 0:
		super(area, walls)
		return
	_sweep(_ring_, area, walls, [Vector2(0.0, EAVES - 0.35), Vector2(0.14, EAVES - 0.20), Vector2(0.14, EAVES + 0.05), Vector2(0.22, EAVES + 0.12), Vector2(0.22, EAVES + 0.60), Vector2(-0.25, EAVES + 0.60), Vector2(-0.25, EAVES)], TRIM)
	var band: Color = [TRIM, WINE, PINE][int(_amt.style) % 3]
	_sweep(_ring_, area, walls, [Vector2(0.0, EAVES - 1.25), Vector2(0.05, EAVES - 1.25), Vector2(0.05, EAVES - 0.85), Vector2(0.0, EAVES - 0.85)], band)


## A piece of roof with four corners, facing about the way of `out`.
func _plane(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	n *= signf(n.dot(out))
	quad(a, b, c, d, n, col, Vector2.ZERO, Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), b.distance_to(c)), Vector2(0, b.distance_to(c)))


## A gable end: wide at y0, a point at y1.
func _gable(half: float, y0: float, y1: float, z: float, col: Color) -> void:
	quad(Vector3(-half, y0, z), Vector3(half, y0, z), Vector3(0, y1, z), Vector3(0, y1, z), Vector3.BACK, col, Vector2(-half, y0), Vector2(half, y0), Vector2(0, y1), Vector2(0, y1))


func _entrances(walls: Array) -> void:
	if brand == 0:
		super(walls)
		return
	var list := _doorways(walls)
	for n in list.size():
		var w: Dictionary = list[n]
		_face(w.mid, _floor, w.out)
		var half: float = float(w.seg) * 0.5 + 1.3
		var deep := 3.5
		var low := 4.3
		var high := EAVES + (3.4 if n == 0 else 2.6)
		# Posts of brick with a stone on top.
		for x: float in [-half + 0.45, -half * 0.36, half * 0.36, half - 0.45]:
			box(x - 0.45, x + 0.45, -1.6, 1.25, deep - 0.9, deep, _brick(), SIDES)
			box(x - 0.50, x + 0.50, 1.25, 1.37, deep - 0.95, deep + 0.05, TRIM)
			box(x - 0.24, x + 0.24, 1.37, low, deep - 0.69, deep - 0.21, TRIM, SIDES)
			bump(x - 0.45, x + 0.45, 0.0, low, deep - 0.9, deep)
		# The beam, the gable over it, the roof back over the wall.
		box(-half - 0.2, half + 0.2, low, low + 0.55, deep - 0.75, deep - 0.05, PINE)
		_gable(half + 0.1, low + 0.55, high, deep - 0.10, _body())
		for s: float in [-1.0, 1.0]:
			var x := s * (half + 0.75)
			var drop := low + 0.55 - (high - low - 0.55) * 0.65 / (half + 0.1)
			for up: float in [0.0, 0.16]:
				_plane(Vector3(x, drop + up, deep + 0.35), Vector3(x, drop + up, 0.0), Vector3(0, high + 0.05 + up, 0.0), Vector3(0, high + 0.05 + up, deep + 0.35), Vector3.UP if up > 0.0 else Vector3.DOWN, ROOF if up > 0.0 else TRIM)
			# What is higher than the wall slopes down to the store's roof.
			var e := x * (high - EAVES) / (high - drop)
			_plane(Vector3(e, EAVES, 0.0), Vector3(0, high + 0.21, 0.0), Vector3(0, EAVES, -6.0), Vector3(0, EAVES, -6.0), Vector3(s, 1.0, -1.0), ROOF)
			_plane(Vector3(x, drop, deep + 0.35), Vector3(0, high + 0.05, deep + 0.35), Vector3(0, high + 0.33, deep + 0.35), Vector3(x, drop + 0.28, deep + 0.35), Vector3.BACK, TRIM)
			_plane(Vector3(x, drop, deep + 0.35), Vector3(x, drop, 0.0), Vector3(x, drop + 0.16, 0.0), Vector3(x, drop + 0.16, deep + 0.35), Vector3(s, 0, 0), TRIM)
			# Cheeks between the roof and the wall.
			_plane(Vector3(s * half, low + 0.5, 0.0), Vector3(s * half, low + 0.5, deep - 0.4), Vector3(s * half, low + 0.62, deep - 0.4), Vector3(s * half, low + 0.62, 0.0), Vector3(s, 0, 0), TRIM)
		box(-half, half, low + 0.45, low + 0.55, 0.0, deep - 0.4, TRIM, BOTTOM)
		for x: float in [-half * 0.68, 0.0, half * 0.68]:
			box(x - 0.6, x + 0.6, low + 0.42, low + 0.45, 1.2, 1.6, Color(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM)
		var z := deep - 0.08
		if list.size() == 1:
			_name_and_face(0.0, low + 1.75, half * 1.15, z)
			_plate_sign(0.0, low + 0.27, 2.0, K.AM_OUT_B, 2, z + 0.04)
		else:
			_plate_sign(0.0, low + 1.55, 6.4, K.AM_OUT_A, 0 if n == 0 else 1, z)
			_plate_sign(0.0, low + 0.27, 2.0, K.AM_OUT_B, 3, z + 0.04)
			var r := 0.75
			print_front(-r, r, low + 2.55, low + 2.55 + r * 2.0, z + 0.05, print_of(K.AM_CART))
			box(-r, r, low + 2.55, low + 2.55 + r * 2.0, z - 0.02, z + 0.04, WINE)


func _wall_signs(walls: Array) -> void:
	if brand == 0:
		super(walls)
		return
	var to: Vector2 = _amt.to
	var glass := _doorways(walls)
	var fronts := walls.filter(func(w): return w.free and not _amt.glass[w.q] and w.out.dot(to) > 0.95 and float(w.seg) > 4.0)
	if fronts.is_empty():
		return
	var side_ := McFatface.right_of(to) * (-1.0 if _amt.flip else 1.0)
	fronts.sort_custom(func(a, b): return a.mid.dot(side_) > b.mid.dot(side_))
	var best := {}
	if glass.size() > 1:
		for w: Dictionary in fronts:
			if w.mid.dot(side_) < glass[0].mid.dot(side_) and w.mid.dot(side_) > glass[-1].mid.dot(side_) and (best.is_empty() or float(w.seg) > float(best.seg)):
				best = w
		if best.is_empty() or float(best.seg) < 9.0:
			best = fronts.reduce(func(a, b): return a if float(a.seg) > float(b.seg) else b)
		# A front in steps, highest in the middle.
		_face(best.mid, _floor, best.out)
		var w := minf(float(best.seg) * 0.66, 19.0)
		for e: Array in [[0.66, EAVES + 1.2, 0.30], [0.56, EAVES + 2.2, 0.36], [0.30, EAVES + 3.1, 0.42]]:
			box(-w * float(e[0]), w * float(e[0]), 4.0 if e[0] > 0.6 else 4.3, e[1], -0.25, e[2], _body(), ALL)
			box(-w * float(e[0]) - 0.12, w * float(e[0]) + 0.12, e[1], float(e[1]) + 0.20, -0.30, float(e[2]) + 0.10, TRIM, ALL)
		box(-w * 0.5, w * 0.5, 6.05 - w * 0.1 - 0.1, 6.05 + w * 0.1 + 0.1, 0.40, 0.50, PINE, ALL)
		store_sign(-w * 0.5 + 0.1, w * 0.5 - 0.1, 6.05 - w * 0.1, 6.05 + w * 0.1, 0.51)
		var r := 1.05
		print_front(-r, r, EAVES + 0.45, EAVES + 0.45 + r * 2.0, 0.44, print_of(K.AM_CART))
	# Green awnings over the rest of the front.
	for f: Dictionary in fronts:
		if f == best and float(f.seg) < 30.0:
			continue
		var n := int((float(f.seg) - 2.0) / 5.4)
		for k in n:
			var x := (k - (n - 1) * 0.5) * 5.4
			if f == best and absf(x) < minf(float(best.seg) * 0.66, 19.0) * 0.66 + 2.4:
				continue
			_face(f.mid, _floor, f.out)
			quad(Vector3(x - 1.7, 3.1, 1.3), Vector3(x + 1.7, 3.1, 1.3), Vector3(x + 1.7, 4.0, 0.02), Vector3(x - 1.7, 4.0, 0.02), Vector3(0, 1, 0.7).normalized(), ROOF, Vector2.ZERO, Vector2(3.4, 0), Vector2(3.4, 1.4), Vector2(0, 1.4))
			box(x - 1.7, x + 1.7, 2.85, 3.1, 1.28, 1.31, TRIM, ALL)
			for s: float in [-1.7, 1.7]:
				quad(Vector3(x + s, 3.1, 1.3), Vector3(x + s, 3.1, 0.02), Vector3(x + s, 4.0, 0.02), Vector3(x + s, 4.0, 0.02), Vector3(signf(s), 0, 0), ROOF, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(1, 1))
			_plate_sign_wall(x)
	# Pickup at the groceries' end, the pharmacy at the other.
	for e: Array in [[fronts[0], K.AM_OUT_A, 3, 1.0], [fronts[-1], K.AM_OUT_A, 2, -1.0]]:
		var w: Dictionary = e[0]
		var x := float(w.seg) * 0.5 - minf(4.2, float(w.seg) * 0.5)
		if McFatface.right_of(w.out).dot(side_) * float(e[3]) > 0.0:
			x = -x
		_face(w.mid, _floor, w.out)
		_plate_sign(x, 5.25, minf(5.2, float(w.seg) * 0.8), e[1], e[2], 0.02)
	# Round the corner: the bottle return on the groceries' side, the garden on the other.
	for s: float in [1.0, -1.0]:
		var ends := walls.filter(func(w): return w.free and w.out.dot(side_ * s) > 0.95 and float(w.seg) > 12.0)
		if ends.is_empty():
			continue
		ends.sort_custom(func(a, b): return a.mid.dot(to) > b.mid.dot(to))
		var w: Dictionary = ends[0]
		var p: Vector2 = w.mid + to * (float(w.seg) * 0.5 - 6.0)
		_face(p, _floor, w.out)
		_plate_sign(0.0, 4.9, 6.0, K.AM_OUT_B, 1 if s > 0.0 else 0, 0.02)
		if s > 0.0:
			# Its doors have been shut for years: use the front.
			box(-1.5, 1.5, 0.0, 2.9, 0.03, 0.10, TRIM, ALL & ~BACK)
			for x: float in [-0.70, 0.70]:
				box(x - 0.62, x + 0.62, 0.05, 2.55, 0.10, 0.14, DARK_STEEL)
				front(x - 0.48, x + 0.48, 0.30, 2.40, 0.142, BLACK)
			print_front(-0.30, 0.30, 1.30, 1.90, 0.15, print_of(K.AM_DEAL_C))


## Under an awning: a window painted with this week's offers.
func _plate_sign_wall(x: float) -> void:
	box(x - 1.45, x + 1.45, 0.7, 2.8, 0.03, 0.08, TRIM, ALL & ~BACK)
	front(x - 1.33, x + 1.33, 0.82, 2.68, 0.082, Color(0.20, 0.25, 0.27, K.ENAMEL / 255.0))
	for s: float in [-0.68, 0.68]:
		if rng.randf() < 0.75:
			_deal(x + s, 1.10, 0.09, 1.15)


func _outside() -> Array:
	return super() if brand == 0 else ["w_pumpkins", "a_icechest", "w_crates", "a_bench", "w_pumpkins", "a_plants", "a_soil", "o_vending_drinks", "a_watercooler", "w_kidcart"]


func _by_the_road(t: Dictionary, amt: Dictionary, occ: Dictionary) -> void:
	if brand == 0:
		super(t, amt, occ)
		return
	var p: Vector2 = amt.sign.at
	if not Rect2(0, 0, TILE, TILE).has_point(p) or InteriorBuilder._inside_other(occ, p, -1):
		return
	_amt = amt
	_face(p, _low(t, p, 0.8), amt.sign.dir)
	var high: bool = amt.sign.tall
	var k := 1.9 if high else 1.0
	var foot := 14.0 if high else 1.7
	var half := 3.0 * k
	var top := foot + 1.2 * k + 0.2
	# Two posts and the name between them, with the pony looking over it.
	for s: float in [-1.0, 1.0]:
		var x := s * (half + 0.45 * k)
		if high:
			turned(x, 0.0, [Vector2(0.55, -0.8), Vector2(0.55, 0.5), Vector2(0.40, 0.55), Vector2(0.34, top + 0.6)], 10, DARK_STEEL)
		else:
			box(x - 0.45, x + 0.45, -0.8, top + 0.35, -0.45, 0.45, _brick(), SIDES)
			box(x - 0.55, x + 0.55, top + 0.35, top + 0.50, -0.55, 0.55, TRIM)
		bump(x - 0.45, x + 0.45, 0.0, foot, -0.45, 0.45)
	if not high:
		box(-half, half, -0.8, 0.7, -0.30, 0.30, _brick(), SIDES | TOP)
		bump(-half, half, 0.0, top, -0.3, 0.3)
	var d := 0.20 * k
	box(-half, half, foot, top, -d, d, PINE)
	_both(half - 0.08, foot + 0.1, top - 0.1, d + 0.01, [K.AM_NAME_A, K.AM_NAME_B])
	var r := 0.95 * k
	box(-r - 0.1, r + 0.1, top, top + r * 2.0 + 0.2, -d, d, TRIM)
	_both(r, top + 0.1, top + 0.1 + r * 2.0, d + 0.01, [K.AM_CART])
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), func(): strip(-1.35 * k, 1.35 * k, foot - 0.75 * k, foot - 0.075 * k, 0.12, K.AM_OUT_B, 2))
	box(-1.4 * k, 1.4 * k, foot - 0.78 * k, foot - 0.04 * k, -0.11, 0.11, PINE)
