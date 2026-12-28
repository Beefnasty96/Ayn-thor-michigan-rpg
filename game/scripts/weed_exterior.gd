class_name WeedExterior
extends McFatExterior
## The outside of the weed shops on a tile, in one of four styles:
##   420 Blaze It      NIGHT   dark walls, a slatted band and neon
##                     SUNSET  painted brick with stripes of orange and yellow, a wooden roof over the windows
##   Pothead Express   DEPOT   a railway station: a wide roof on brackets, a gable with the face in it
##                     RAILCAR a dining car: ribbed steel, green and gold stripes, wheels
## The drive-through and the tables outside are McFatface's in other colours.
## Safe on worker threads.

const NIGHT_BAND := Color(0.13, 0.10, 0.17, K.SLATS / 255.0)
const PLANKS := Color(0.52, 0.33, 0.20, K.SLATS / 255.0)
const SHINGLE := Color(0.17, 0.33, 0.23, K.RIBBED / 255.0)
const STATION := Color(0.92, 0.87, 0.74, K.PAINT / 255.0)
const CAR := Color(0.76, 0.78, 0.78, K.RIBBED / 255.0)
const BOTTLE := Color(0.13, 0.36, 0.22, K.ENAMEL / 255.0)
const BRASSY := Color(0.93, 0.70, 0.22, K.ENAMEL / 255.0)
const EMBER := Color(0.93, 0.36, 0.08, K.ENAMEL / 255.0)
const VIOLET := Color(0.26, 0.12, 0.34, K.ENAMEL / 255.0)
const SUN := Color(0.99, 0.72, 0.18, K.ENAMEL / 255.0)


## As McFatExterior.build().
static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	if (t.get("wsp", []) as Array).is_empty():
		return {}
	return _build_all(t, t.wsp, plans, occ, WeedExterior.new(), WeedExterior.new())


func _first() -> Color:
	return VIOLET if _brand() == WeedShop.BLAZE else BOTTLE


func _second() -> Color:
	return EMBER if _brand() == WeedShop.BLAZE else BRASSY


func name_sign(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	shop_name(x0, x1, y0, y1, z)


func _art(skin: int) -> Color:
	match skin:
		K.MF_FACE: return _own(W.BZ_FACE)
		K.MF_DRIVE: return _own(W.BZ_MENU_B)
		K.MF_MENU_A: return _own(W.BZ_MENU_A)
		K.MF_THRU: return _own(W.BZ_WINDOW)
		K.MF_POSTER_A: return _own(W.BZ_POSTER_A)
		K.MF_TILL: return _own(W.BZ_HOURS)
		K.MF_BOARD: return _own(W.BZ_BOARD)
	return _own(W.BZ_POSTER_A + absi(skin) % 3)


## A tube of light along the building.
func _tube(ring: PackedVector2Array, area: float, walls: Array, d: float, y: float, glow: int) -> void:
	_sweep(ring, area, walls, [Vector2(d, y), Vector2(d + 0.05, y), Vector2(d + 0.05, y + 0.05), Vector2(d, y + 0.05)], W.of(glow))


func _roof_edge(ring: PackedVector2Array, area: float, walls: Array, high: float, tall: bool) -> void:
	# Downtown there is another storey on top: only the band over the windows.
	var top := high + 0.42 if not tall else high + 0.02
	var cap := [Vector2(0.10, top), Vector2(-0.2, top), Vector2(-0.2, high - 0.02)] if not tall else [Vector2(0.10, top), Vector2(0.0, top)]
	match _style:
		WeedShop.NIGHT:
			_sweep(ring, area, walls, [Vector2(0.0, 2.98), Vector2(0.10, 2.98), Vector2(0.10, top)] + cap, NIGHT_BAND)
			_tube(ring, area, walls, 0.10, 3.04, W.GLOW_FIRE)
			_tube(ring, area, walls, 0.10, top - 0.10, W.GLOW_GREEN)
			if not tall:
				_canopy(ring, area, walls, 2.70, 0.80, Color(0.16, 0.15, 0.18, K.STEEL / 255.0), EMBER)
		WeedShop.SUNSET:
			var y := 2.98
			for c: Color in [VIOLET, Color(0.74, 0.16, 0.18, K.ENAMEL / 255.0), EMBER, SUN]:
				_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(0.05, y), Vector2(0.05, y + 0.17), Vector2(0.0, y + 0.17)], c)
				y += 0.17
			if not tall:
				_sweep(ring, area, walls, [Vector2(0.0, high - 0.10), Vector2(0.14, high - 0.06), Vector2(0.14, top), Vector2(-0.2, top), Vector2(-0.2, high)], Color(0.36, 0.20, 0.16, K.STEEL / 255.0))
				_canopy(ring, area, walls, 2.68, 1.0, PLANKS, SUN)
		WeedShop.DEPOT:
			if tall:
				_sweep(ring, area, walls, [Vector2(0.0, 2.92), Vector2(0.10, 2.92), Vector2(0.10, 3.60), Vector2(0.0, 3.60)], BOTTLE)
				return
			# A roof that comes far out, on brackets.
			_sweep(ring, area, walls, [Vector2(0.0, 2.94), Vector2(1.45, 2.86)], STATION)
			_sweep(ring, area, walls, [Vector2(1.45, 2.86), Vector2(1.48, 3.06)], BRASSY)
			_sweep(ring, area, walls, [Vector2(1.48, 3.06), Vector2(0.12, high - 0.30)], SHINGLE)
			_sweep(ring, area, walls, [Vector2(0.12, high - 0.30), Vector2(0.12, high + 0.12), Vector2(0.22, high + 0.18), Vector2(0.22, high + 0.34), Vector2(-0.2, high + 0.34), Vector2(-0.2, high)], STATION)
			for w: Dictionary in walls:
				if not w.free or float(w.seg) < 2.2:
					continue
				var n := maxi(2, roundi(float(w.seg) / 3.0))
				for k in n:
					_face((w.a as Vector2).lerp(w.b, (k + 0.5) / n if n > 2 else 0.12 + 0.76 * k), _floor, w.out)
					box(-0.05, 0.05, 2.10, 2.92, 0.02, 0.11, BOTTLE, ALL & ~BACK)
					inside(Transform3D(Basis(Vector3.RIGHT, 0.88), Vector3(0, 2.12, 0.09)), func(): box(-0.045, 0.045, 0.0, 1.18, -0.03, 0.05, BOTTLE))
		_:
			_sweep(ring, area, walls, [Vector2(0.0, 2.94), Vector2(0.12, 2.94), Vector2(0.12, 3.10), Vector2(0.0, 3.10)], BRASSY)
			_sweep(ring, area, walls, [Vector2(0.0, 3.10), Vector2(0.10, 3.10), Vector2(0.10, 3.66), Vector2(0.0, 3.66)], BOTTLE)
			if tall:
				return
			# Its roof is round.
			_sweep(ring, area, walls, [Vector2(0.0, 3.66), Vector2(0.14, 3.70), Vector2(0.14, high - 0.35), Vector2(0.06, high - 0.02), Vector2(-0.14, high + 0.22), Vector2(-0.50, high + 0.36), Vector2(-1.00, high + 0.40), Vector2(-1.00, high)], CAR)
			_sweep(ring, area, walls, [Vector2(0.0, 0.50), Vector2(0.07, 0.50), Vector2(0.07, 0.62), Vector2(0.0, 0.62)], BRASSY)


func _signs(mcf: Dictionary, walls: Array, high: float, plan: Dictionary) -> void:
	var to: Vector2 = mcf.to
	# The largest wall of the sales floor on each side.
	var best := {}
	for w: Dictionary in walls:
		if not w.free or float(w.seg) < 2.4 or not mcf.glass[w.q]:
			continue
		var side_ := 0 if w.out.dot(to) > 0.8 else (1 if w.out.dot(McFatface.right_of(to)) > 0.8 else (2 if w.out.dot(McFatface.right_of(to)) < -0.8 else -1))
		if side_ >= 0 and (not best.has(side_) or float(w.seg) > float(best[side_].seg)):
			best[side_] = w
	for side_: int in best:
		var w: Dictionary = best[side_]
		_face(w.mid, _floor, w.out)
		if mcf.tall:
			_sign_box(0.0, 3.26, clampf(float(w.seg) * 0.6, 2.0, 3.1), clampf(float(w.seg) * 0.6, 2.0, 3.1) * 0.2, 0.12, 0.26, false)
			continue
		_wall_sign(float(w.seg), high, side_ == 0)
	if not mcf.tall:
		_on_the_walls(mcf, walls, plan)


## The name on a wall of a length; front: the street's, with more on it.
func _wall_sign(long: float, high: float, front: bool) -> void:
	var width := clampf(long * 0.62, 2.0, 5.4)
	match _style:
		WeedShop.NIGHT:
			if front and long > 6.0:
				# A black wall over the roof, and the neon on it.
				var x := long * 0.5 - 1.55
				box(x - 1.30, x + 1.30, 2.98, high + 1.75, -0.25, 0.24, Color(0.10, 0.08, 0.13, K.PLASTIC / 255.0))
				for e: float in [-1.30, 1.24]:
					box(x + e, x + e + 0.06, 2.98, high + 1.75, 0.24, 0.29, W.of(W.GLOW_FIRE))
				box(x - 1.30, x + 1.30, high + 1.69, high + 1.75, 0.24, 0.29, W.of(W.GLOW_FIRE))
				print_front(x - 1.14, x + 1.14, high - 0.62, high + 1.66, 0.25, _own(W.BZ_NEON))
				width = minf(width, long - 3.4)
				_sign_box(-1.5, 3.98, width, width * 0.2, 0.10, 0.26, false)
			else:
				_name_and_more(long, 3.98, width, 0.10)
		WeedShop.SUNSET:
			if front and long > 5.0:
				# A front with steps, as high as the money went.
				var w := minf(long * 0.40, 3.3)
				box(-w, w, 3.70, high + 0.75, -0.25, 0.16, VIOLET)
				box(-w * 0.55, w * 0.55, high + 0.75, high + 1.75, -0.25, 0.16, VIOLET)
				for e: Array in [[w, high + 0.75], [w * 0.55, high + 1.75]]:
					box(-float(e[0]) - 0.06, float(e[0]) + 0.06, e[1], float(e[1]) + 0.10, -0.30, 0.22, SUN)
				_sign_box(0.0, high + 0.02, w * 1.84, w * 0.368, 0.16, 0.28, false)
				_sign_box(0.0, high + 1.24, 1.36, 1.36, 0.16, 0.28, true)
			else:
				_name_and_more(long, high - 0.42, width, 0.12)
		WeedShop.DEPOT:
			if front and long > 4.5:
				# A gable over the roof with the face in it, like the clock of a station.
				var w := minf(long * 0.42, 3.0)
				box(-w, w, 3.10, high + 0.30, -0.6, 1.30, STATION, FRONT | LEFT | RIGHT)
				_gable_end(w, high + 0.30, high + 0.30 + w * 0.72, 1.30)
				for s: float in [-1.0, 1.0]:
					var a := Vector3(s * (w + 0.25), high + 0.12, 1.50)
					var b := Vector3(0, high + 0.30 + w * 0.72 + 0.06, 1.50)
					var n := Vector3(s * 0.72, 1.0, 0.0).normalized()
					var back := Vector3(0, 0, -2.6)
					quad(a, b, b + back, a + back, n, SHINGLE, Vector2.ZERO, Vector2(2.4, 0), Vector2(2.4, 2.6), Vector2(0, 2.6))
					quad(a, b, b + Vector3(0, 0.14, 0), a + Vector3(0, 0.14, 0), Vector3.BACK, BRASSY, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.1), Vector2(0, 0.1))
				_sign_box(0.0, high - 0.42, w * 1.8, w * 0.36, 1.30, 1.40, false)
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, high + 0.30 + w * 0.24, 1.30)), func(): turned(0.0, 0.0, [Vector2(w * 0.29, 0.0), Vector2(w * 0.29, 0.07), Vector2(0.0, 0.07)], 26, BRASSY))
				var f := w * 0.185
				print_front(-f, f, high + 0.30 + w * 0.24 - f, high + 0.30 + w * 0.24 + f, 1.38, _own(W.BZ_FACE))
			else:
				_name_and_more(long, high - 0.12, width, 0.24)
		_:
			if front and long > 5.0:
				_sign_box(0.0, high + 0.62, minf(long * 0.8, 7.0), minf(long * 0.8, 7.0) * 0.2, -0.10, 0.20, false)
				for s: float in [-1.0, 1.0]:
					box(s * minf(long * 0.3, 2.6) - 0.05, s * minf(long * 0.3, 2.6) + 0.05, high - 0.3, high + 0.3, -0.05, 0.08, DARK_STEEL)
				_sign_box(-long * 0.5 + 0.85, 3.95, 1.15, 1.15, 0.14, 0.24, true)
				# The lamp of the engine.
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(long * 0.5 - 0.85, 3.95, 0.12)), func():
					turned(0.0, 0.0, [Vector2(0.40, 0.0), Vector2(0.36, 0.40), Vector2(0.40, 0.42), Vector2(0.33, 0.42)], 18, DARK_STEEL)
					turned(0.0, 0.0, [Vector2(0.33, 0.36), Vector2(0.0, 0.40)], 18, W.of(W.GLOW_FIRE)))
			else:
				_name_and_more(long, high - 0.42, width, 0.16)


func _gable_end(half: float, y0: float, y1: float, z: float) -> void:
	quad(Vector3(-half, y0, z), Vector3(half, y0, z), Vector3(0, y1, z), Vector3(0, y1, z), Vector3.BACK, STATION, Vector2(-half, 0), Vector2(half, 0), Vector2(0, y1 - y0), Vector2(0, y1 - y0))


func _name_and_more(long: float, y: float, width: float, z: float) -> void:
	if long > width + 2.6:
		_sign_box(width * 0.5 + 0.35, y, 1.05, 1.05, z, z + 0.14, true)
		_sign_box(-0.55, y, width, width * 0.2, z, z + 0.14, false)
	else:
		_sign_box(0.0, y, width, width * 0.2, z, z + 0.14, false)


## Murals and posters on the walls without windows, wheels under a railway car.
func _on_the_walls(mcf: Dictionary, walls: Array, plan: Dictionary) -> void:
	var doors := InteriorBuilder.all_doors(plan)
	var painted := false
	for w: Dictionary in walls:
		if not w.free or float(w.seg) < 2.0:
			continue
		if _style == WeedShop.RAILCAR:
			_wheels(w, doors)
		if mcf.glass[w.q] or painted or float(w.seg) < 7.0 or w.out.dot(mcf.lane) > 0.8 or _style == WeedShop.RAILCAR:
			continue
		if doors.any(func(d): return absf((d.c - w.mid).dot(w.out)) < 0.8 and d.c.distance_to(w.mid) < 4.0):
			continue
		# As large as the wall: the whole town talks about it.
		painted = true
		_face(w.mid, _floor, w.out)
		var half := minf(float(w.seg) * 0.42, 3.6)
		var h := 1.95
		patch(-half, half, 0.75, 0.75 + h, 0.012, _own(W.BZ_MURAL), 0.0, maxf(1.0, roundf(half * 2.0 / h * 0.5)), 0.0, 1.0)
		for y: float in [0.70, 0.75 + h]:
			box(-half, half, y, y + 0.05, 0.0, 0.03, _second(), FRONT | TOP | BOTTOM)


func _wheels(w: Dictionary, doors: Array) -> void:
	var n := int(float(w.seg) / 1.5)
	var free := func(k: int) -> bool: return not doors.any(func(d): return d.c.distance_to((w.a as Vector2).lerp(w.b, (k + 0.5) / n)) < 1.6)
	for k in n:
		var p: Vector2 = (w.a as Vector2).lerp(w.b, (k + 0.5) / n)
		if k % 4 > 1 or not free.call(k):
			continue
		# On the ground, two and two at the same height.
		var y := INF
		for n_ in [k - k % 4, k - k % 4 + 1]:
			var o: Vector2 = (w.a as Vector2).lerp(w.b, (minf(n_, n - 1) + 0.5) / n)
			y = minf(y, MapTileBuilder.height_at(_land, o.x + w.out.x * 0.1, o.y + w.out.y * 0.1))
		_face(p, minf(y + 0.32, _floor), w.out)
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.12, 0)), func():
			turned(0.0, 0.0, [Vector2(0.44, 0.0), Vector2(0.44, 0.07), Vector2(0.36, 0.10), Vector2(0.34, 0.05), Vector2(0.12, 0.05), Vector2(0.10, 0.12), Vector2(0.0, 0.12)], 18, DARK_STEEL))
		if k % 4 == 0 and k + 1 < n and free.call(k + 1):
			box(-0.05, float(w.seg) / n + 0.05, 0.08, 0.16, 0.10, 0.14, STEEL)


## One in a row of shops: a front in its colours round the door.
func _shopfront(high: float) -> void:
	var y := clampf(high - 0.75, 2.66, 3.35)
	var c: Color = [NIGHT_BAND, VIOLET, BOTTLE, CAR][_style - WeedShop.NIGHT]
	box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, c, ALL & ~BACK)
	box(-3.0, 3.0, y - 0.47, y - 0.42, 0.0, 0.20, _second() if _style != WeedShop.NIGHT else W.of(W.GLOW_FIRE), ALL & ~BACK)
	box(-3.0, 3.0, y + 0.42, y + 0.47, 0.0, 0.20, _second() if _style != WeedShop.NIGHT else W.of(W.GLOW_GREEN), ALL & ~BACK)
	_sign_box(-0.45, y, 3.7, 0.74, 0.16, 0.22, false)
	_sign_box(2.25, y, 0.80, 0.80, 0.16, 0.26, true)
	# One across the pavement, for people on foot.
	box(-3.0, -2.94, y - 0.02, y + 0.04, 0.16, 1.05, DARK_STEEL)
	box(-3.01, -2.93, y - 0.78, y - 0.04, 0.26, 1.0, _second())
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * (0.5 + turn)), Vector3(-2.97, y - 0.41, 0.63)), func(): print_front(-0.35, 0.35, -0.35, 0.35, 0.043, _own(W.BZ_FACE)))
	detail(true)
	for x: float in [-1.45, 1.45]:
		box(x - 0.36, x + 0.36, 0.85, 1.57, 0.02, 0.05, _t("metal"))
		print_front(x - 0.34, x + 0.34, 0.87, 1.55, 0.052, _own(W.BZ_POSTER_A + rng.randi() % 3) if x < 0.0 else _own(W.BZ_HOURS))
	detail(false)


func _over_door(d: Dictionary) -> void:
	if d.has("back"):
		super(d)
		_face(d.c, _floor, -(d["in"] as Vector2))
		detail(true)
		print_front(0.75, 1.15, 1.30, 1.70, 0.012, W.of(W.KEEP_OUT))
		detail(false)
		return
	_face(d.c, _floor, -(d["in"] as Vector2))
	detail(true)
	for x: float in [-0.66, 0.66]:
		box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, _t("metal"))
	if _style == WeedShop.NIGHT:
		for x: float in [-0.76, 0.72]:
			box(x, x + 0.04, 0.02, 2.50, 0.0, 0.05, W.of(W.GLOW_GREEN))
		box(-0.76, 0.76, 2.50, 2.54, 0.0, 0.05, W.of(W.GLOW_GREEN))
	detail(false)
	# A pot at each side of the door, of what they sell. On the ground, however high the door is.
	for x: float in [-1.15, 1.15]:
		if rng.randf() < 0.75:
			var y := _under(d, x, 0.42)
			turned(x, 0.42, [Vector2(0.17, y - 0.3), Vector2(0.20, y), Vector2(0.27, y + 0.42), Vector2(0.27, y + 0.48), Vector2(0.0, y + 0.46)], 12, TERRACOTTA if _brand() == WeedShop.EXPRESS else _second())
			weed_plant(x, y + 0.46, 0.42, 1.05, 0.36, 1.0, true)
			bump(x - 0.25, x + 0.25, y, y + 1.0, 0.17, 0.67)


func _statue() -> void:
	turned(0.0, 0.0, [Vector2(0.62, -0.3), Vector2(0.62, 0.38), Vector2(0.56, 0.42), Vector2(0.0, 0.42)], 20, _first())
	turned(0.0, 0.0, [Vector2(0.63, 0.22), Vector2(0.63, 0.30)], 20, _second())
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), func(): shop_mascot(0.0, 0.0, 2.3))
	bump(-0.5, 0.5, 0.0, 2.4, -0.5, 0.5)


func _left_on_table() -> void:
	inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(0.25, 0.77, 0.12)), func():
		soft(-0.17, 0.17, 0.0, 0.018, -0.12, 0.12, 0.008, _second())
		print_top(-0.155, 0.155, -0.105, 0.105, 0.0195, W.of(W.TRAY)))
	_pipe(-0.22, 0.77, 0.10, 0.30)


## Fans and filters, and on some roofs something to be seen from the highway.
func _roof_things(ring: PackedVector2Array, mcf: Dictionary) -> void:
	super(ring, mcf)
	if int(mcf.seed) / 7 % 5 > 1:
		return
	var to: Vector2 = mcf.to
	var ext := McFatface.extent(ring, to)
	var side_ := McFatface.right_of(to)
	var p := to * (float(ext[0][1]) - 2.9) + side_ * lerpf(ext[1][0], ext[1][1], 0.36)
	for o: Vector2 in [Vector2.ZERO, Vector2(1.6, 1.6), Vector2(-1.6, 1.6), Vector2(1.6, -1.6), Vector2(-1.6, -1.6)]:
		if not Geometry2D.is_point_in_polygon(p + o, ring):
			return
	_face(p, _floor + EDGE, to)
	if _brand() == WeedShop.BLAZE:
		# A joint as long as a car, lit.
		for x: float in [-1.4, 1.2]:
			box(x - 0.08, x + 0.08, -0.05, 1.10 + (x + 1.4) * 0.22, -0.08, 0.08, DARK_STEEL, SIDES)
		inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 + 0.22), Vector3(-2.5, 1.15, 0.0)), func():
			turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.18, 0.9)], 14, Color(0.80, 0.62, 0.34, K.CARDBOARD / 255.0))
			turned(0.0, 0.0, [Vector2(0.18, 0.9), Vector2(0.36, 4.5)], 16, PAPER)
			turned(0.0, 0.0, [Vector2(0.36, 4.5), Vector2(0.34, 4.75), Vector2(0.20, 4.98), Vector2(0.0, 5.02)], 16, W.of(W.GLOW_FIRE))
			turned(0.0, 0.0, [Vector2(0.365, 4.40), Vector2(0.365, 4.52)], 16, Color(0.20, 0.16, 0.14, K.PLASTIC / 255.0)))
	else:
		# (Over the name on a railway car's roof.)
		var y := 1.35 if _style == WeedShop.RAILCAR else 0.10
		box(-0.9, 0.9, -0.02, y + 0.02, -0.8, 0.8, DARK_STEEL)
		inside(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), func(): pothead_man(0.0, 0.0, 3.6, true))


# ------------------------------------------------------------------ by the road

func _roadside(t: Dictionary, mcf: Dictionary, occ: Dictionary) -> void:
	var p: Vector2 = mcf.sign.at
	if InteriorBuilder._inside_other(occ, p, -1):
		return
	_style = mcf.style
	_face(p, _low(t, p, 0.6), mcf.sign.dir)
	var high: bool = mcf.sign.tall
	var k := 2.3 if high else 1.0
	var foot := 14.5 if high else 2.5
	var w := 2.6 * k
	var d := 0.20 * k
	var post_c: Color = [Color(0.12, 0.11, 0.14, K.STEEL / 255.0), Color(0.36, 0.20, 0.16, K.STEEL / 255.0), Color(0.17, 0.33, 0.23, K.STEEL / 255.0), Color(0.70, 0.72, 0.72, K.STEEL / 255.0)][_style - WeedShop.NIGHT]
	if high:
		turned(0.0, 0.0, [Vector2(0.55, -0.6), Vector2(0.55, 0.3), Vector2(0.42, 0.32), Vector2(0.30, foot + 0.5)], 14, post_c)
		bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4)
	elif _style in [WeedShop.NIGHT, WeedShop.RAILCAR]:
		box(-0.15, 0.15, -0.6, foot + 0.1, -0.15, 0.15, post_c, SIDES)
		bump(-0.2, 0.2, 0.0, foot, -0.2, 0.2)
	else:
		for x: float in [-w * 0.42, w * 0.42]:
			box(x - 0.13, x + 0.13, -0.6, foot + 0.1, -0.13, 0.13, post_c, SIDES)
		bump(-w * 0.42 - 0.13, w * 0.42 + 0.13, 0.0, foot, -0.13, 0.13)
	var y := foot
	if not high:
		# Letters to change.
		box(-w * 0.5, w * 0.5, y, y + 1.15, -d * 0.6, d * 0.6, DARK_STEEL)
		_prints(w * 0.5 - 0.06, y + 0.06, y + 1.09, d * 0.6 + 0.004, [_own(W.BZ_BOARD)])
		bump(-w * 0.5, w * 0.5, y, y + 1.15, -d * 0.6, d * 0.6)
		y += 1.22
	var n := w * 1.3
	box(-n * 0.5, n * 0.5, y, y + n * 0.24, -d, d, _first())
	_prints(n * 0.48, y + n * 0.024, y + n * 0.216, d + 0.004, [_own(W.BZ_NAME_A), _own(W.BZ_NAME_B), _own(W.BZ_NAME_C)])
	y += n * 0.24 + 0.05 * k
	match _style:
		WeedShop.NIGHT:
			box(-w * 0.5, w * 0.5, y, y + w, -d, d, SOOT)
			for e: Array in [[-0.5, -0.47], [0.47, 0.5]]:
				box(w * float(e[0]), w * float(e[1]), y, y + w, -d - 0.03, d + 0.03, W.of(W.GLOW_FIRE))
			_prints(w * 0.46, y + w * 0.04, y + w * 0.96, d + 0.01, [_own(W.BZ_NEON)])
		WeedShop.SUNSET:
			# The sun going down, or up, who knows by then.
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y + w * 0.5, -d * 0.7)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(w * 0.60, 0.0), Vector2(w * 0.60, d * 1.4), Vector2(0.0, d * 1.4)], 28, SUN))
			_prints(w * 0.40, y + w * 0.10, y + w * 0.90, d * 0.7 + 0.01, [_own(W.BZ_FACE)])
		_:
			# A railway crossing: the face in the middle of the cross, a red light at each side.
			for a: float in [-0.78, 0.78]:
				inside(Transform3D(Basis(Vector3.BACK, a), Vector3(0, y + w * 0.5, 0)), func(): box(-w * 0.10, w * 0.10, -w * 0.74, w * 0.74, -d * (0.6 if a > 0.0 else 0.5), d * (0.6 if a > 0.0 else 0.5), WHITE))
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y + w * 0.5, -d)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(w * 0.46, 0.0), Vector2(w * 0.46, d * 2.0), Vector2(0.0, d * 2.0)], 28, BRASSY))
			_prints(w * 0.31, y + w * 0.19, y + w * 0.81, d + 0.01, [_own(W.BZ_FACE)])
			for s: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * w * 0.62, y + w * 0.5, -d)), func():
					turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(w * 0.13, 0.0), Vector2(w * 0.13, d * 2.0), Vector2(0.0, d * 2.0)], 16, SOOT))
				for turn in 2:
					inside(Transform3D(Basis(Vector3.UP, PI * turn) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * w * 0.62, y + w * 0.5, 0)), func(): turned(0.0, 0.0, [Vector2(w * 0.085, d), Vector2(w * 0.085, d + 0.03), Vector2(0.0, d + 0.06)], 14, W.of(W.GLOW_FIRE)))


## As _both(), of the weed shops' own prints.
func _prints(x: float, y0: float, y1: float, z: float, prints: Array) -> void:
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO), func():
			for q in prints.size():
				print_front(lerpf(-x, x, float(q) / prints.size()), lerpf(-x, x, float(q + 1) / prints.size()), y0, y1, z, prints[q]))
