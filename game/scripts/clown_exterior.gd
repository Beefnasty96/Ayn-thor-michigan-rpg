class_name ClownExterior
extends McFatExterior
## The outside of a Clown Bitch: a striped awning under a tent on the roof, a dark modern box with a pink
## fin, a band of harlequin, or a brick playhouse; her head on the roof or on a pole by the road, and on
## the box you shout your order at. What isn't a Clown Bitch goes on to McFatExterior.

enum { BIG_TOP, MODERN, HARLEQUIN, PLAYHOUSE }

static var STRIPES := K.of(K.CB_STRIPES, WHITE)
static var DIAMONDS := K.of(K.CB_DIAMOND, WHITE)

var _peak := Vector2.INF         ## where her head or the tent stands on the roof


func _store(t: Dictionary, mcf: Dictionary, plan: Dictionary, occ: Dictionary) -> void:
	_peak = Vector2.INF
	if brand == McFatface.CLOWN and mcf.to != Vector2.ZERO and not mcf.tall:
		var ring := InteriorBuilder._ring(t.vec.buildings[mcf.bi])
		var ext := McFatface.extent(ring, mcf.to)
		var side_ := McFatface.right_of(mcf.to)
		var wide: float = ext[1][1] - ext[1][0]
		_floor = plan.floor
		for back: float in [0.5, 0.65, 0.8]:
			var p: Vector2 = mcf.to * (float(ext[0][1]) - wide * back) + side_ * (float(ext[1][0]) + wide * 0.5)
			if Geometry2D.is_point_in_polygon(p, ring):
				_peak = p
				break
	super(t, mcf, plan, occ)
	if _peak != Vector2.INF:
		var ring := InteriorBuilder._ring(t.vec.buildings[mcf.bi])
		var room := INF
		for q in ring.size():
			room = minf(room, Geometry2D.get_closest_point_to_segment(_peak, ring[q], ring[(q + 1) % ring.size()]).distance_to(_peak))
		_face(_peak, _floor + EDGE, mcf.to)
		if int(mcf.style) == BIG_TOP:
			_tent(clampf(room - 0.3, 1.6, 5.5))
		elif int(mcf.style) == PLAYHOUSE or (int(mcf.style) == HARLEQUIN and int(mcf.seed) / 4 % 2 == 0):
			_roof_head(clampf(room * 0.28, 0.75, 1.35))


## A big top, on top.
func _tent(r: float) -> void:
	turned(0.0, 0.0, [Vector2(r, 0.0), Vector2(r, 0.75)], 24, STRIPES)
	turned(0.0, 0.0, [Vector2(r + 0.25, 0.62), Vector2(r * 0.52, 0.75 + r * 0.34), Vector2(r * 0.20, 0.75 + r * 0.66), Vector2(0.06, 0.75 + r * 1.0)], 24, STRIPES)
	for q in 24:
		var a := TAU * (q + 0.5) / 24.0
		_ball(Vector3(cos(a) * (r + 0.22), 0.58, sin(a) * (r + 0.22)), 0.11, GOLD if q % 2 else TEAL)
	var top := 0.75 + r
	rod(Vector3(0, top - 0.1, 0), Vector3(0, top + 1.3, 0), 0.04, GOLD, 6)
	quad(Vector3(0.02, top + 1.25, 0), Vector3(0.95, top + 1.02, 0), Vector3(0.95, top + 1.02, 0), Vector3(0.02, top + 0.75, 0), Vector3.BACK, PINK, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.2), Vector2(0, 0.3))


func _roof_head(r: float) -> void:
	turned(0.0, 0.0, [Vector2(r * 1.5, 0.0), Vector2(r * 1.5, 0.30), Vector2(0.0, 0.31)], 18, STRIPES)
	for q in 12:
		var a := TAU * q / 12.0
		_ball(Vector3(cos(a) * r * 0.95, 0.42, sin(a) * r * 0.95), r * 0.30, CHALK if q % 2 else PINK)
	clown_head(Vector3(0.0, 0.42 + r * 1.12, 0.0), r)


# ------------------------------------------------------------------ the roof's edge

func _roof_edge(ring: PackedVector2Array, area: float, walls: Array, high: float, tall: bool) -> void:
	if brand != McFatface.CLOWN:
		super(ring, area, walls, high, tall)
		return
	match _style if not tall else HARLEQUIN:
		BIG_TOP:
			# Canvas all round, scalloped, on a gutter of gold.
			_sweep(ring, area, walls, [Vector2(0.0, high - 0.70), Vector2(0.0, high + 0.30), Vector2(-0.2, high + 0.30), Vector2(-0.2, high)], CHALK)
			_sweep(ring, area, walls, [Vector2(0.10, high + 0.18), Vector2(0.10, high + 0.32), Vector2(-0.05, high + 0.34)], GOLD)
			_sweep(ring, area, walls, [Vector2(1.10, 2.86), Vector2(0.02, 3.72)], STRIPES)
			_sweep(ring, area, walls, [Vector2(1.10, 2.62), Vector2(1.10, 2.86)], STRIPES)
			_scallops(walls, ring, area, 1.10, 2.62)
		MODERN:
			_sweep(ring, area, walls, [Vector2(0.06, 3.55), Vector2(0.06, high + 0.40), Vector2(-0.2, high + 0.40), Vector2(-0.2, high)], Color(0.20, 0.13, 0.22, K.STEEL / 255.0))
			_sweep(ring, area, walls, [Vector2(0.0, 3.55), Vector2(0.06, 3.55)], BLACK)
			_sweep(ring, area, walls, [Vector2(0.075, high + 0.18), Vector2(0.075, high + 0.26)], PINK)
			_canopy(ring, area, walls, 2.82, 1.15, Color(0.24, 0.16, 0.26, K.STEEL / 255.0), TEAL)
		HARLEQUIN:
			var y0 := 2.92 if tall else high - 0.95
			var y1 := 3.64 if tall else high + 0.35
			_sweep(ring, area, walls, [Vector2(0.0, y0), Vector2(0.10, y0), Vector2(0.10, y1), Vector2(-0.2 if not tall else 0.0, y1)], DIAMONDS)
			for y: float in [y0 - 0.02, y1 - 0.06]:
				_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(0.15, y), Vector2(0.15, y + 0.09), Vector2(0.0, y + 0.09)], PLUM)
			if not tall:
				_sweep(ring, area, walls, [Vector2(-0.2, y1), Vector2(-0.2, high)], CHALK)
				_canopy(ring, area, walls, 2.72, 0.95, CHALK, PINK)
		_:
			# A steep teal roof like that of a toy house.
			_sweep(ring, area, walls, [Vector2(0.0, 2.95), Vector2(0.62, 2.95)], PLASTER)
			_sweep(ring, area, walls, [Vector2(0.62, 2.95), Vector2(0.68, 3.14)], GOLD)
			_sweep(ring, area, walls, [Vector2(0.66, 3.12), Vector2(0.14, high + 0.55)], Color(0.10, 0.44, 0.45, K.RIBBED / 255.0))
			_sweep(ring, area, walls, [Vector2(0.14, high + 0.55), Vector2(0.20, high + 0.68), Vector2(-0.16, high + 0.68), Vector2(-0.16, high)], PINK)


## Round tabs along the lower edge of an awning.
func _scallops(walls: Array, ring: PackedVector2Array, area: float, out: float, y: float) -> void:
	var r1 := _grown(ring, area, out + 0.005)
	at = Transform3D.IDENTITY
	detail(true)
	for w: Dictionary in walls:
		if not w.free:
			continue
		var a := r1[w.q]
		var b := r1[(int(w.q) + 1) % ring.size()]
		var l := a.distance_to(b)
		var n := maxi(1, roundi(l / 0.30))
		var nrm := Vector3(w.out.x, 0, w.out.y)
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var o := a.lerp(b, float(k + 1) / n)
			var c := PINK if k % 2 else CHALK
			quad(Vector3(p.x, _floor + y, p.y), Vector3(o.x, _floor + y, o.y), Vector3(lerpf(p.x, o.x, 0.75), _floor + y - 0.12, lerpf(p.y, o.y, 0.75)), Vector3(lerpf(p.x, o.x, 0.25), _floor + y - 0.12, lerpf(p.y, o.y, 0.25)),
				nrm, c, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
	detail(false)


# ------------------------------------------------------------------ signs

func _signs(mcf: Dictionary, walls: Array, high: float, plan: Dictionary) -> void:
	if brand != McFatface.CLOWN:
		super(mcf, walls, high, plan)
		return
	var to: Vector2 = mcf.to
	var best := {}
	for w: Dictionary in walls:
		if not w.free or float(w.seg) < 2.4 or not mcf.glass[w.q]:
			continue
		var side := 0 if w.out.dot(to) > 0.8 else (1 if w.out.dot(McFatface.right_of(to)) > 0.8 else (2 if w.out.dot(McFatface.right_of(to)) < -0.8 else -1))
		if side >= 0 and (not best.has(side) or float(w.seg) > float(best[side].seg)):
			best[side] = w
	var style := _style if not mcf.tall else HARLEQUIN
	for side: int in best:
		var w: Dictionary = best[side]
		var long: float = w.seg
		_face(w.mid, _floor, w.out)
		var width := clampf(long * 0.62, 2.0, 5.4)
		if mcf.tall:
			_name_box(0.0, 3.28, minf(width, 3.0), 0.10)
			continue
		var fin: bool = side == 0 and long > 5.0 and style != BIG_TOP
		if fin:
			# A tower at one corner.
			var x := (long * 0.5 - 1.35) * (1.0 if int(mcf.seed) / 8 % 2 == 0 else -1.0)
			var up := high + (2.4 if style == MODERN else 1.5)
			var z: float = [0.0, 0.32, 0.30, 0.78][style]
			box(x - 1.0, x + 1.0, 2.98, up, -0.25, z, [CHALK, PINK, STRIPES, Color(0.52, 0.31, 0.25, K.PAINT / 255.0)][style], ALL & ~TOP)
			box(x - 1.08, x + 1.08, up, up + 0.12, -0.33, z + 0.08, GOLD if style != MODERN else PLUM)
			_round_face(x, up - 1.0, 0.82, z)
			var room := long - 2.5
			width = minf(width, room - 0.3)
			_name_box((-1.25 if x > 0.0 else 1.25), [0.0, 4.16, high - 0.30, 4.02][style], width, [0.0, 0.08, 0.16, 0.62][style])
			continue
		match style:
			BIG_TOP:
				# On a board that stands up over the canvas.
				if side == 0:
					var h := width * 0.2 + 0.35
					box(-width * 0.5 - 0.35, width * 0.5 + 0.35, high - 0.52, high - 0.52 + h, -0.10, 0.12, PLUM)
					_name_box(0.0, high - 0.52 + h * 0.5, width, 0.12)
					_lights(-width * 0.5 - 0.24, width * 0.5 + 0.24, high - 0.45, high - 0.59 + h, 0.13)
				else:
					_name_box(0.0, 4.25, minf(width, 3.6), 0.02)
			MODERN: _name_box(0.0, 4.14, width, 0.08)
			HARLEQUIN: _name_box(0.0, high - 0.30, minf(width, 4.4), 0.16)
			_: _name_box(0.0, 4.02, minf(width, 4.6), 0.62)


func _name_box(x: float, y: float, w: float, z: float) -> void:
	box(x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y - w * 0.1 - 0.05, y + w * 0.1 + 0.05, z - 0.5, z + 0.12, PLUM, ALL & ~BACK)
	name_sign(x - w * 0.5, x + w * 0.5, y - w * 0.1, y + w * 0.1, z + 0.124)


## The logo on a disc of light.
func _round_face(x: float, y: float, r: float, z: float) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, z)), func(): turned(0.0, 0.0, [Vector2(r + 0.07, 0.0), Vector2(r + 0.07, 0.12), Vector2(r, 0.12)], 26, GOLD))
	_disc(Vector3(x, y, z + 0.115), r, 1.0)


## A round piece of the logo's print (or another's), looking along z (or away, way -1).
func _disc(c: Vector3, r: float, way: float, skin := K.CB_FACE) -> void:
	var s := shift
	shift = Vector2.ZERO
	var n := 26
	for q in n:
		var a0 := TAU * q / n
		var a1 := TAU * (q + 1) / n
		var u := func(a: float) -> Vector2: return Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5)
		var p := func(a: float) -> Vector3: return c + Vector3(cos(a) * way, sin(a), 0.0) * r
		quad(c, p.call(a0), p.call(a1), p.call(a1), Vector3(0, 0, way), print_of(skin), Vector2(0.5, 0.5), u.call(a0), u.call(a1), u.call(a1))
	shift = s


func _lights(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	_bulbs(x0, x1, y0, y1, z, 0.045)


func _shopfront(high: float) -> void:
	if brand != McFatface.CLOWN:
		super(high)
		return
	var y := clampf(high - 0.75, 2.62, 3.35)
	box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, DIAMONDS, ALL & ~BACK)
	box(-3.0, 3.0, y - 0.50, y - 0.42, 0.0, 0.22, GOLD, ALL & ~BACK)
	_name_box(-0.45, y, 3.5, 0.10)
	_round_face(2.30, y, 0.46, 0.14)
	detail(true)
	for x: float in [-1.45, 1.45]:
		box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, _t("metal"))
		print_front(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, print_of(K.CB_POSTER_A + rng.randi() % 3))
	detail(false)


func _over_door(d: Dictionary) -> void:
	if brand != McFatface.CLOWN or d.has("back"):
		super(d)
		return
	_face(d.c, _floor, -(d["in"] as Vector2))
	if _style in [HARLEQUIN, PLAYHOUSE]:
		# A little striped awning.
		quad(Vector3(-1.15, 2.46, 1.15), Vector3(1.15, 2.46, 1.15), Vector3(1.05, 2.86, 0.02), Vector3(-1.05, 2.86, 0.02), Vector3(0, 0.94, 0.33), STRIPES, Vector2(0, 0), Vector2(2.3, 0), Vector2(2.2, 1.2), Vector2(0.1, 1.2))
		front(-1.15, 1.15, 2.32, 2.46, 1.15, STRIPES)
	detail(true)
	for x: float in [-0.66, 0.66]:
		box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, PINK if x < 0.0 else TEAL)
	detail(false)


# ------------------------------------------------------------------ around the building

## You order from her. She listens with her mouth open.
func _speaker() -> void:
	if brand != McFatface.CLOWN:
		super()
		return
	box(-0.06, 0.06, -0.2, 0.92, -0.06, 0.06, STRIPES, SIDES)
	for k in 5:
		_ball(Vector3(-0.16 + 0.08 * k, 0.93, 0.05), 0.07, CHALK if k % 2 else TEAL)
	clown_head(Vector3(0.0, 1.18, 0.0), 0.23, true)
	bump(-0.25, 0.25, 0.0, 1.45, -0.2, 0.25)


func _statue() -> void:
	if brand != McFatface.CLOWN:
		super()
		return
	match rng.randi() % 3:
		0:
			turned(0.0, 0.0, [Vector2(0.62, -0.3), Vector2(0.62, 0.38), Vector2(0.0, 0.42)], 20, STRIPES)
			turned(0.0, 0.0, [Vector2(0.65, 0.32), Vector2(0.65, 0.42), Vector2(0.0, 0.425)], 20, GOLD)
			inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), func(): mascot(0.0, -0.05, 2.15))
			bump(-0.5, 0.5, 0.0, 2.4, -0.5, 0.5)
		1:
			# Put your head through it.
			box(-0.56, 0.56, -0.2, 1.90, -0.02, 0.02, PLUM, ALL & ~FRONT)
			print_front(-0.56, 0.56, 0.40, 1.90, 0.022, print_of(K.CB_CUTOUT))
			front(-0.56, 0.56, -0.2, 0.40, 0.022, TEAL)
			bump(-0.56, 0.56, 0.0, 1.9, -0.05, 0.05)
		_:
			# The staff has arrived. All of it.
			var keep := [_w, _h, _dp]
			_w = 1.95
			_h = 1.55
			_dp = 1.05
			inside(Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.9, 0.0, -0.75)), func(): _cb_car())
			bump(-0.95, 0.95, 0.0, 1.5, -0.75, 0.45)
			_w = keep[0]
			_h = keep[1]
			_dp = keep[2]


# ------------------------------------------------------------------ by the road

func _roadside(t: Dictionary, mcf: Dictionary, occ: Dictionary) -> void:
	if brand != McFatface.CLOWN:
		super(t, mcf, occ)
		return
	var p: Vector2 = mcf.sign.at
	if InteriorBuilder._inside_other(occ, p, -1):
		return
	var style: int = mcf.style
	var y := _low(t, p, 0.6)
	var high: bool = mcf.sign.tall
	_face(p, y, mcf.sign.dir)
	var k := 2.3 if high else 1.0
	var foot := 14.5 if high else (0.5 if style == MODERN else 2.5)
	var w := 2.6 * k
	var d := 0.20 * k
	if high:
		turned(0.0, 0.0, [Vector2(0.60, -0.6), Vector2(0.60, 0.3), Vector2(0.40, 0.32), Vector2(0.32, foot + 0.4)], 14, STRIPES if style in [BIG_TOP, HARLEQUIN] else PLUM)
		bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4)
	elif style == MODERN:
		box(-w * 0.5, w * 0.5, -0.6, foot, -0.3, 0.3, Color(0.52, 0.50, 0.50, K.HAMMERED / 255.0))
		bump(-w * 0.5, w * 0.5, 0.0, foot, -0.3, 0.3)
	else:
		for x: float in [-w * 0.36, w * 0.36]:
			turned(x, 0.0, [Vector2(0.13, -0.6), Vector2(0.13, foot + 0.05)], 12, STRIPES if style != PLAYHOUSE else GOLD)
			bump(x - 0.13, x + 0.13, 0.0, foot, -0.13, 0.13)
	var y0 := foot
	if not high:
		box(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6, PLUM)
		_both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.04, d * 0.6 + 0.004, [K.CB_BOARD])
		bump(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6)
		y0 += 1.16
	var name_w := w * 1.3
	box(-name_w * 0.5, name_w * 0.5, y0, y0 + name_w * 0.23, -d, d, PLUM)
	_both(name_w * 0.485, y0 + name_w * 0.018, y0 + name_w * 0.212, d + 0.004, [K.CB_NAME_A, K.CB_NAME_B])
	y0 += name_w * 0.23
	if style == PLAYHOUSE or (style == BIG_TOP and int(mcf.seed) / 4 % 2 == 0):
		# Her head, in the round, looking up the road.
		var r := w * 0.33
		for q in 7:
			_ball(Vector3(lerpf(-w * 0.36, w * 0.36, q / 6.0), y0 + r * 0.12, 0.0), r * 0.26, CHALK if q % 2 else PINK)
		inside(Transform3D(Basis(Vector3.UP, 0.0 if rng.randf() < 0.5 else PI), Vector3(0, y0 + r * 1.25, 0)), func(): clown_head(Vector3.ZERO, r))
		return
	var r := w * 0.47
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y0 + r + 0.08 * k, -d * 0.7)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(r + 0.09 * k, 0.0), Vector2(r + 0.09 * k, d * 1.4), Vector2(0.0, d * 1.4)], 28, GOLD))
	for way: float in [1.0, -1.0]:
		_disc(Vector3(0, y0 + r + 0.08 * k, way * (d * 0.7 + 0.02)), r, way)
