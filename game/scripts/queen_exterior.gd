class_name QueenExterior
extends TacoExterior
## The outside of a Burger Queen: a castle with turrets, a white palace with a gold dome, an old theater
## with bulbs, a curtain and a burger on its roof, or a dark box with a lipstick three stories high. Her
## Majesty stands at the door, and you whisper your order to a hand mirror. What isn't a Burger Queen goes
## on to TacoExterior.

enum { CASTLE, PALACE, THEATER, LIPSTICK }

const ROCK := Color(0.72, 0.69, 0.68, K.PAINT / 255.0)
const SLATE := Color(0.47, 0.23, 0.56, K.RIBBED / 255.0)
const STUCCO := Color(0.95, 0.91, 0.85, K.PAINT / 255.0)
const DARK_METAL := Color(0.29, 0.15, 0.33, K.STEEL / 255.0)
const ROSE := Color(0.93, 0.62, 0.71, K.CLOTH / 255.0)


func _is_queen() -> bool:
	return brand == McFatface.QUEEN


func _first() -> Color:
	return ROYAL if _is_queen() else super()


func _second() -> Color:
	return GILT if _is_queen() else super()


func _store(t: Dictionary, mcf: Dictionary, plan: Dictionary, occ: Dictionary) -> void:
	super(t, mcf, plan, occ)
	if not _is_queen() or mcf.to == Vector2.ZERO or mcf.tall:
		return
	var ring := InteriorBuilder._ring(t.vec.buildings[mcf.bi])
	var ext := McFatface.extent(ring, mcf.to)
	var side_ := McFatface.right_of(mcf.to)
	var wide: float = ext[1][1] - ext[1][0]
	for back: float in [0.5, 0.65, 0.8]:
		var p: Vector2 = mcf.to * (float(ext[0][1]) - wide * back) + side_ * (float(ext[1][0]) + wide * 0.5)
		if not Geometry2D.is_point_in_polygon(p, ring):
			continue
		var room := INF
		for q in ring.size():
			room = minf(room, Geometry2D.get_closest_point_to_segment(p, ring[q], ring[(q + 1) % ring.size()]).distance_to(p))
		_face(p, _floor + EDGE, mcf.to)
		match _style:
			CASTLE: _keep(clampf(room * 0.42, 1.0, 2.0))
			PALACE: _dome(clampf(room * 0.62, 1.3, 3.2))
			THEATER: _roof_burger(clampf(room * 0.50, 1.1, 2.3))
		return


## The tower she would be locked up in, if anybody dared.
func _keep(r: float) -> void:
	turned(0.0, 0.0, [Vector2(r, 0.0), Vector2(r, 2.3), Vector2(r * 1.16, 2.5), Vector2(r * 1.16, 2.9)], 18, ROCK)
	_teeth_round(r * 1.16, 2.9, 9)
	_spire(0.0, 0.0, r * 1.02, 2.9, r * 2.1)
	# A window, and her in it.
	box(-r * 0.40, r * 0.40, 0.75, 1.95, r * 0.80, r * 1.02, GILT, ALL & ~BACK)
	print_front(-r * 0.36, r * 0.36, 0.80, 1.90, r * 1.025, print_of(K.BQ_GLASS))


## Battlements on a round tower. n: how many.
func _teeth_round(r: float, y: float, n: int) -> void:
	for q in n:
		var a := TAU * q / n
		inside(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * (r - 0.12), y, cos(a) * (r - 0.12))), func():
			box(-r * 0.20, r * 0.20, 0.0, 0.34, -0.12, 0.12, ROCK, ALL & ~BOTTOM))


## A pointed roof with a gold ball and a pennant.
func _spire(x: float, z: float, r: float, y: float, h: float) -> void:
	turned(x, z, [Vector2(r * 1.12, y - 0.04), Vector2(r * 0.52, y + h * 0.46), Vector2(0.03, y + h)], 14, SLATE)
	_ball(Vector3(x, y + h + 0.06, z), 0.10, GILT)
	rod(Vector3(x, y + h, z), Vector3(x, y + h + 0.95, z), 0.025, GILT, 5)
	quad(Vector3(x + 0.02, y + h + 0.92, z), Vector3(x + 0.78, y + h + 0.74, z), Vector3(x + 0.78, y + h + 0.74, z), Vector3(x + 0.02, y + h + 0.54, z), Vector3.BACK, Color(ROUGE, K.CLOTH / 255.0), Vector2.ZERO, Vector2(0.5, 0.1), Vector2(0.5, 0.1), Vector2(0, 0.3))


## Gold, with the crown on it.
func _dome(r: float) -> void:
	turned(0.0, 0.0, [Vector2(r * 1.08, 0.0), Vector2(r * 1.08, 0.55), Vector2(r * 1.14, 0.60), Vector2(r * 1.14, 0.72), Vector2(r, 0.72)], 24, STUCCO)
	for q in 12:
		var a := TAU * q / 12.0
		turned(cos(a) * r * 1.09, sin(a) * r * 1.09, [Vector2(0.07, 0.02), Vector2(0.07, 0.56)], 7, GILT)
	var dome := []
	for q in 8:
		var a := PI * 0.5 * q / 7.0
		dome.append(Vector2(maxf(0.0, cos(a)) * r, 0.72 + sin(a) * r * 0.86))
	turned(0.0, 0.0, dome, 24, GILT)
	crown(Vector3(0.0, 0.62 + r * 0.86, 0.0), r * 0.34, r * 0.62, 8, Color(0.95, 0.80, 0.42, K.ENAMEL / 255.0))


## Under lights, as she is.
func _roof_burger(r: float) -> void:
	turned(0.0, 0.0, [Vector2(r * 1.25, 0.0), Vector2(r * 1.25, 0.42), Vector2(0.0, 0.44)], 22, ROYAL)
	turned(0.0, 0.0, [Vector2(r * 1.29, 0.30), Vector2(r * 1.29, 0.46), Vector2(r * 1.18, 0.46)], 22, GILT)
	for q in 18:
		var a := TAU * q / 18.0
		_ball(Vector3(cos(a) * r * 1.30, 0.38, sin(a) * r * 1.30), 0.07, BULB)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0.0, 0.42, 0.0)), func(): _burger(0.0, 0.0, 0.0, r))


# ------------------------------------------------------------------ the roof's edge

func _roof_edge(ring: PackedVector2Array, area: float, walls: Array, high: float, tall: bool) -> void:
	if not _is_queen():
		super(ring, area, walls, high, tall)
		return
	match _style if not tall else THEATER:
		CASTLE:
			_sweep(ring, area, walls, [Vector2(0.0, high - 0.70), Vector2(0.16, high - 0.55), Vector2(0.16, high + 0.30), Vector2(-0.22, high + 0.30), Vector2(-0.22, high)], ROCK)
			_sweep(ring, area, walls, [Vector2(0.17, high - 0.42), Vector2(0.17, high - 0.20)], CROWNS)
			_battlements(walls, high + 0.30)
			_awnings(ring, area, walls, CROWNS, GILT)
			_turrets(ring, area, walls, high)
		PALACE:
			_sweep(ring, area, walls, [Vector2(0.0, high - 0.80), Vector2(0.10, high - 0.74), Vector2(0.10, high - 0.30), Vector2(0.34, high - 0.12), Vector2(0.34, high + 0.04), Vector2(0.0, high + 0.10)], STUCCO)
			for y: float in [high - 0.72, high - 0.38]:
				_sweep(ring, area, walls, [Vector2(0.11, y), Vector2(0.14, y), Vector2(0.14, y + 0.07), Vector2(0.11, y + 0.07)], GILT)
			_sweep(ring, area, walls, [Vector2(0.35, high - 0.06), Vector2(0.35, high + 0.02)], GILT)
			_sweep(ring, area, walls, [Vector2(0.04, high + 0.62), Vector2(0.04, high + 0.74), Vector2(-0.18, high + 0.74), Vector2(-0.18, high + 0.62), Vector2(0.04, high + 0.62)], STUCCO)
			_balusters(walls, high)
			_awnings(ring, area, walls, ROSE, GILT)
		THEATER:
			var y0 := 2.92 if tall else high - 0.95
			var y1 := 3.64 if tall else high + 0.35
			_sweep(ring, area, walls, [Vector2(0.0, y0), Vector2(0.10, y0), Vector2(0.10, y1), Vector2(-0.2 if not tall else 0.0, y1)], CURTAIN)
			for y: float in [y0 - 0.04, y1 - 0.08]:
				_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(0.17, y), Vector2(0.17, y + 0.13), Vector2(0.0, y + 0.13)], GILT)
				_bulb_rows(walls, y + 0.065, 0.18)
			if not tall:
				_sweep(ring, area, walls, [Vector2(-0.2, y1), Vector2(-0.2, high)], STUCCO)
				_canopy(ring, area, walls, 2.72, 1.05, ROYAL, GILT)
		_:
			_sweep(ring, area, walls, [Vector2(0.06, 3.55), Vector2(0.06, high + 0.40), Vector2(-0.2, high + 0.40), Vector2(-0.2, high)], DARK_METAL)
			_sweep(ring, area, walls, [Vector2(0.0, 3.55), Vector2(0.06, 3.55)], BLACK)
			_sweep(ring, area, walls, [Vector2(0.075, high + 0.18), Vector2(0.075, high + 0.27)], ROUGE)
			_sweep(ring, area, walls, [Vector2(0.075, 3.60), Vector2(0.075, 3.66)], GILT)
			_canopy(ring, area, walls, 2.82, 1.10, DARK_METAL, ROUGE)


func _awnings(ring: PackedVector2Array, area: float, walls: Array, cloth: Color, edge: Color) -> void:
	_sweep(ring, area, walls, [Vector2(1.05, 2.58), Vector2(1.05, 2.80), Vector2(0.02, 3.30)], cloth)
	_sweep(ring, area, walls, [Vector2(0.02, 3.28), Vector2(1.05, 2.78)], Color(0.80, 0.74, 0.78, K.CLOTH / 255.0))
	_sweep(ring, area, walls, [Vector2(1.06, 2.56), Vector2(1.06, 2.61)], edge)


## Something every `gap` meters along each free wall: at.call(x) in the wall's own coordinates.
func _along(walls: Array, gap: float, put: Callable) -> void:
	for w: Dictionary in walls:
		var long: float = w.seg
		if not w.free or long < 0.8:
			continue
		_face(w.mid, _floor, w.out)
		var n := maxi(1, roundi(long / gap))
		for k in n:
			put.call(-long * 0.5 + long * (k + 0.5) / n)


func _battlements(walls: Array, y: float) -> void:
	_along(walls, 1.0, func(x: float): box(x - 0.27, x + 0.27, y, y + 0.42, -0.22, 0.16, ROCK, ALL & ~BOTTOM))


func _balusters(walls: Array, high: float) -> void:
	detail(true)
	_along(walls, 0.30, func(x: float): turned(x, -0.07, [Vector2(0.035, high + 0.08), Vector2(0.065, high + 0.26), Vector2(0.030, high + 0.46), Vector2(0.045, high + 0.63)], 5, STUCCO))
	detail(false)
	_along(walls, 3.2, func(x: float): box(x - 0.14, x + 0.14, high + 0.05, high + 0.80, -0.21, 0.07, STUCCO, ALL & ~BOTTOM))


func _bulb_rows(walls: Array, y: float, z: float) -> void:
	detail(true)
	_along(walls, 0.36, func(x: float): _ball(Vector3(x, y, z), 0.045, BULB))
	detail(false)


## On the corners, from above the doors up.
func _turrets(ring: PackedVector2Array, area: float, walls: Array, high: float) -> void:
	var by := {}
	for w: Dictionary in walls:
		by[int(w.q)] = w
	var n := ring.size()
	for q in n:
		var a: Dictionary = by.get((q + n - 1) % n, {})
		var b: Dictionary = by.get(q, {})
		if a.is_empty() or b.is_empty() or not (a.free and b.free) or minf(a.seg, b.seg) < 3.0:
			continue
		var turn := ((a.b as Vector2) - (a.a as Vector2)).cross((b.b as Vector2) - (b.a as Vector2)) * signf(area)
		if turn < 0.4 * float(a.seg) * float(b.seg):
			continue
		at = Transform3D(Basis.IDENTITY, Vector3(ring[q].x, _floor, ring[q].y))
		turned(0.0, 0.0, [Vector2(0.10, 2.95), Vector2(0.70, 3.65), Vector2(0.70, high + 0.75), Vector2(0.82, high + 0.88), Vector2(0.82, high + 1.12)], 14, ROCK)
		turned(0.0, 0.0, [Vector2(0.715, high - 0.42), Vector2(0.715, high - 0.20)], 14, CROWNS)
		_spire(0.0, 0.0, 0.76, high + 1.12, 1.75)


# ------------------------------------------------------------------ signs

## The name on a board framed in gold, bulbs all round.
func _royal_name(x: float, y: float, w: float, z: float, bulbs := false) -> void:
	var h := w * 0.1
	box(x - w * 0.5 - 0.13, x + w * 0.5 + 0.13, y - h - 0.13, y + h + 0.13, z - 0.5, z + 0.10, GILT, ALL & ~BACK)
	box(x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y - h - 0.05, y + h + 0.05, z + 0.10, z + 0.12, DUSK, ALL & ~BACK)
	name_sign(x - w * 0.5, x + w * 0.5, y - h, y + h, z + 0.124)
	if bulbs:
		_bulbs(x - w * 0.5 - 0.09, x + w * 0.5 + 0.09, y - h - 0.09, y + h + 0.09, z + 0.11, 0.035)


## Her face on a round shield, a crown over it.
func _royal_face(x: float, y: float, r: float, z: float) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, z)), func(): turned(0.0, 0.0, [Vector2(r + 0.08, 0.0), Vector2(r + 0.08, 0.12), Vector2(r, 0.12)], 26, GILT))
	_disc(Vector3(x, y, z + 0.115), r, 1.0, K.BQ_FACE)


func _signs(mcf: Dictionary, walls: Array, high: float, plan: Dictionary) -> void:
	if not _is_queen():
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
	for side: int in best:
		var w: Dictionary = best[side]
		var long: float = w.seg
		_face(w.mid, _floor, w.out)
		var width := clampf(long * 0.62, 2.0, 5.2)
		if mcf.tall:
			_royal_name(0.0, 3.28, minf(width, 2.9), 0.10)
			continue
		if side != 0 or long < 5.0:
			_royal_name(0.0, [high + 0.02, high - 0.02, high - 0.30, 4.12][_style], minf(width, 3.8), [0.22, 0.34, 0.16, 0.08][_style], _style == THEATER)
			continue
		match _style:
			CASTLE:
				# A gate tower between two pennants, the shield over the name.
				width = minf(width, 4.4)
				box(-width * 0.5 - 0.40, width * 0.5 + 0.40, high - 0.62, high + 1.75, -0.25, 0.26, ROCK, ALL)
				for q in 5:
					var x := lerpf(-width * 0.5 - 0.13, width * 0.5 + 0.13, q / 4.0)
					box(x - 0.27, x + 0.27, high + 1.75, high + 2.15, -0.25, 0.26, ROCK, ALL & ~BOTTOM)
				_royal_name(0.0, high + 0.02, width, 0.24)
				_royal_face(0.0, high + 1.22, 0.62, 0.26)
				for s: float in [-1.0, 1.0]:
					var x := s * (width * 0.25 + 0.42)
					front(x - 0.30, x + 0.30, high + 0.72, high + 1.66, 0.29, CROWNS)
			PALACE:
				# A pediment with her in it.
				width = minf(width, 4.6)
				box(-width * 0.5 - 0.55, width * 0.5 + 0.55, high - 0.80, high + 0.62, 0.0, 0.44, STUCCO)
				_royal_name(0.0, high - 0.10, width, 0.42)
				var a := width * 0.5 + 0.75
				for z: float in [0.50, -0.10]:
					quad(Vector3(-a, high + 0.62, z), Vector3(a, high + 0.62, z), Vector3(0.0, high + 2.15, z), Vector3(0.0, high + 2.15, z), Vector3(0, 0, signf(z)), STUCCO, Vector2.ZERO, Vector2(2.0 * a, 0), Vector2(a, 1.5), Vector2(a, 1.5))
				for e: Array in [[Vector3(-a, high + 0.62, 0.2), Vector3(0, high + 2.15, 0.2)], [Vector3(a, high + 0.62, 0.2), Vector3(0, high + 2.15, 0.2)], [Vector3(-a, high + 0.62, 0.2), Vector3(a, high + 0.62, 0.2)]]:
					var p: Vector3 = e[0]
					var o: Vector3 = e[1]
					var l := p.distance_to(o)
					var along := (o - p) / l
					inside(Transform3D(Basis(along, Vector3.BACK.cross(along), Vector3.BACK), (p + o) * 0.5), func(): box(-l * 0.5 - 0.06, l * 0.5 + 0.06, -0.08, 0.08, -0.36, 0.38, GILT))
				_royal_face(0.0, high + 1.20, 0.46, 0.50)
				crown(Vector3(0.0, high + 2.18, 0.2), 0.26, 0.55, 8)
			THEATER:
				# A marquee you can stand under, and what's on tonight. It is always her.
				width = minf(width, 4.8)
				var a := width * 0.5 + 0.35
				soft(-a, a, 2.94, 3.98, 0.0, 1.55, 0.05, ROYAL)
				for y: float in [2.92, 3.92]:
					box(-a - 0.05, a + 0.05, y, y + 0.09, 0.0, 1.60, GILT, ALL & ~BACK)
				var h := 0.84
				print_front(-h * 1.27, h * 1.27, 3.03, 3.03 + h, 1.555, print_of(K.BQ_BOARD))
				for s: float in [-1.0, 1.0]:
					var x := s * (h * 1.27 + (a - h * 1.27) * 0.5)
					var r := minf(0.38, (a - h * 1.27) * 0.44)
					if r > 0.15:
						_disc(Vector3(x, 3.46, 1.558), r, 1.0, K.BQ_FACE)
				_bulbs(-a + 0.05, a - 0.05, 2.965, 3.965, 1.62, 0.045)
				_royal_name(0.0, high + 0.12, width, 0.22, true)
				# A fan of gold behind it.
				for q in 9:
					var u := PI * (0.10 + 0.80 * q / 8.0)
					var d := Vector3(cos(u), sin(u), 0.0)
					var m := Vector3(0.0, high + 0.30, -0.02)
					var side_ := Vector3(-d.y, d.x, 0.0) * 0.16
					var l := width * 0.30 + (0.45 if q % 2 == 0 else 0.0)
					quad(m + d * 0.3 - side_ * 0.4, m + d * l - side_, m + d * l + side_, m + d * 0.3 + side_ * 0.4, Vector3.BACK, GILT if q % 2 == 0 else ROUGE, Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.3), Vector2(0, 0.3))
			_:
				# The lipstick at one corner.
				var x := (long * 0.5 - 1.15) * (1.0 if int(mcf.seed) / 8 % 2 == 0 else -1.0)
				inside(Transform3D(Basis(Vector3.UP, 0.0 if x < 0.0 else PI), Vector3(x, 2.98, 0.10)), func(): _lipstick(0.0, 0.0, 0.0, 5.6, ROUGE, 22))
				var room := long - 2.5
				width = minf(width, room - 0.35)
				var m := -1.15 if x > 0.0 else 1.15
				_royal_name(m, 4.14, width, 0.08)
				lips(Vector3(m, high + 0.98, 0.06), 1.5)
				for s: float in [-0.45, 0.45]:
					rod(Vector3(m + s, high + 0.3, -0.05), Vector3(m + s, high + 1.0, 0.0), 0.03, DARK_METAL, 5)


func _shopfront(high: float) -> void:
	if not _is_queen():
		super(high)
		return
	var y := clampf(high - 0.75, 2.62, 3.35)
	box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, CURTAIN, ALL & ~BACK)
	box(-3.0, 3.0, y - 0.50, y - 0.42, 0.0, 0.22, GILT, ALL & ~BACK)
	_royal_name(-0.45, y, 3.4, 0.10)
	_royal_face(2.30, y, 0.42, 0.14)
	detail(true)
	for x: float in [-1.45, 1.45]:
		box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, GILT)
		print_front(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, print_of(K.BQ_POSTER_A + rng.randi() % 3))
	detail(false)


## A red carpet, and gold round the door.
func _over_door(d: Dictionary) -> void:
	if not _is_queen() or d.has("back"):
		super(d)
		return
	_face(d.c, _floor, -(d["in"] as Vector2))
	detail(true)
	for x: float in [-0.68, 0.68]:
		box(x - 0.06, x + 0.06, 0.02, 2.40, 0.0, 0.07, GILT)
		_ball(Vector3(x, 2.50, 0.05), 0.09, GILT)
	box(-0.74, 0.74, 2.40, 2.48, 0.0, 0.08, GILT)
	# A red carpet, down the steps if there are any.
	var red := Color(0.70, 0.06, 0.16, K.VELVET / 255.0)
	var up := _floor - float(d.get("ground", _floor))
	var parts := [[0.05, 1.75]]
	if up > 0.06 and not d.has("stoop"):
		var n := InteriorBuilder.steps_count(up)
		var run := InteriorBuilder.steps_long(up) / n
		parts = range(n).map(func(k): return [run * k + (0.05 if k == 0 else 0.0), run * (k + 1)])
		parts.append([run * n, maxf(run * n + 0.5, 1.75)])
	for part: Array in parts:
		var z0: float = part[0]
		var z1: float = part[1]
		var y := _under(d, 0.0, (z0 + z1) * 0.5)
		if part == parts[-1]:
			y += 0.02                          # (the ground isn't as even)
		flat(-0.62, 0.62, z0, z1, y + 0.022, red)
		var under := y if part == parts[-1] else _under(d, 0.0, z1 + 0.01)
		if y - under > 0.03:
			front(-0.62, 0.62, under, y + 0.022, z1 + 0.004, red)
		for x: float in [-0.62, 0.62]:
			box(x - 0.03, x + 0.03, y + 0.005, y + 0.026, z0, z1, GILT, ALL & ~BOTTOM)
	detail(false)


# ------------------------------------------------------------------ around the building

## A hand mirror. Tell it what you want. It knows who is fairest.
func _speaker() -> void:
	if not _is_queen():
		super()
		return
	turned(0.0, 0.0, [Vector2(0.10, -0.2), Vector2(0.09, 0.05), Vector2(0.035, 0.12), Vector2(0.030, 0.50), Vector2(0.05, 0.56), Vector2(0.030, 0.62), Vector2(0.04, 0.88)], 10, GILT)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.20, -0.04)), func():
		turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.31, 0.0), Vector2(0.34, 0.05), Vector2(0.31, 0.09), Vector2(0.26, 0.07)], 22, GILT, 1.0, 1.14)
		turned(0.0, 0.0, [Vector2(0.27, 0.072), Vector2(0.0, 0.074)], 22, MIRROR, 1.0, 1.14))
	lips(Vector3(0.0, 1.13, 0.038), 0.28)
	crown(Vector3(0.0, 1.55, 0.0), 0.075, 0.17, 7)
	bump(-0.32, 0.32, 0.0, 1.7, -0.12, 0.12)


func _statue() -> void:
	if not _is_queen():
		super()
		return
	var keep := [_w, _h, _dp]
	match rng.randi() % 3:
		0:
			turned(0.0, 0.0, [Vector2(0.64, -0.3), Vector2(0.64, 0.10), Vector2(0.56, 0.14), Vector2(0.56, 0.40), Vector2(0.60, 0.46), Vector2(0.0, 0.47)], 20, STONE)
			turned(0.0, 0.0, [Vector2(0.565, 0.18), Vector2(0.565, 0.34)], 20, GILT)
			inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.46, 0)), func(): mascot(0.0, 0.0, 2.1))
			bump(-0.5, 0.5, 0.0, 2.5, -0.5, 0.5)
		1:
			# Take a seat. Take a picture. Move along.
			_w = 1.55
			_h = 2.25
			_dp = 1.15
			box(-0.78, 0.78, -0.3, 0.002, -0.58, 0.57, STONE, SIDES)
			inside(Transform3D(Basis.IDENTITY, Vector3(-0.775, 0.0, -0.575)), func(): _bq_throne())
			bump(-0.775, 0.775, 0.0, 0.26, -0.575, 0.575)
		_:
			# A burger as tall as you, crowned.
			turned(0.0, 0.0, [Vector2(0.80, -0.3), Vector2(0.80, 0.28), Vector2(0.86, 0.32), Vector2(0.86, 0.40), Vector2(0.0, 0.42)], 20, STONE)
			_cushion(0.0, 0.41, 0.0, 0.62)
			_burger(0.0, 0.50, 0.0, 0.52)
			bump(-0.7, 0.7, 0.0, 1.5, -0.7, 0.7)
	_w = keep[0]
	_h = keep[1]
	_dp = keep[2]


## Marble and gold, poufs, a parasol with a fringe.
func _parasol_table() -> void:
	if not _is_queen():
		super()
		return
	turned(0.0, 0.0, [Vector2(0.26, -0.2), Vector2(0.26, 0.04), Vector2(0.07, 0.10), Vector2(0.05, 0.50), Vector2(0.16, 0.70)], 14, GILT)
	turned(0.0, 0.0, [Vector2(0.0, 0.70), Vector2(0.56, 0.70), Vector2(0.58, 0.73), Vector2(0.56, 0.76), Vector2(0.0, 0.76)], 22, STONE)
	for q in 3:
		var a := PI * 0.25 + TAU * q / 3.0
		var x := cos(a) * 0.95
		var z := sin(a) * 0.95
		turned(x, z, [Vector2(0.19, -0.2), Vector2(0.19, 0.06)], 14, GILT)
		turned(x, z, [Vector2(0.20, 0.06), Vector2(0.23, 0.14), Vector2(0.23, 0.36), Vector2(0.18, 0.45), Vector2(0.0, 0.47)], 14, [Color(0.52, 0.08, 0.19, K.VELVET / 255.0), Color(0.40, 0.14, 0.48, K.VELVET / 255.0)][_style % 2])
	rod(Vector3(0, 0.76, 0), Vector3(0, 2.42, 0), 0.025, GILT, 7)
	var cloth: Array = [CROWNS, ROSE] if _style in [CASTLE, PALACE] else [Color(ROUGE, K.CLOTH / 255.0), Color(SATIN, K.CLOTH / 255.0)]
	for q in 8:
		var a0 := TAU * q / 8.0
		var a1 := TAU * (q + 1) / 8.0
		var col: Color = cloth[q % 2]
		var p := []
		for a: float in [a0, a1]:
			p.append([Vector3(cos(a) * 1.25, 1.98, sin(a) * 1.25), Vector3(cos(a) * 0.62, 2.24, sin(a) * 0.62), Vector3(0, 2.62, 0)])
		var n := Vector3(cos((a0 + a1) * 0.5), 2.4, sin((a0 + a1) * 0.5)).normalized()
		quad(p[0][0], p[1][0], p[1][1], p[0][1], n, col, Vector2(0, 0), Vector2(1, 0), Vector2(0.75, 0.7), Vector2(0.25, 0.7))
		quad(p[0][1], p[1][1], p[1][2], p[0][2], n, col, Vector2(0.25, 0.7), Vector2(0.75, 0.7), Vector2(0.5, 1.4), Vector2(0.5, 1.4))
		var o := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		quad(p[0][0] - Vector3.UP * 0.12, p[1][0] - Vector3.UP * 0.12, p[1][0], p[0][0], o, GILT, Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.12), Vector2(0, 0.12))
	crown(Vector3(0, 2.56, 0), 0.07, 0.15, 6)
	detail(true)
	if rng.randf() < 0.6:
		_tray(0.05, 0.765, 0.15, rng.randf() * TAU)
	if rng.randf() < 0.6:
		_coupe(-0.28, 0.76, -0.10, 0.18)
	detail(false)
	bump(-0.56, 0.56, 0.0, 0.76, -0.56, 0.56)


# ------------------------------------------------------------------ by the road

func _roadside(t: Dictionary, mcf: Dictionary, occ: Dictionary) -> void:
	if not _is_queen():
		super(t, mcf, occ)
		return
	var p: Vector2 = mcf.sign.at
	if InteriorBuilder._inside_other(occ, p, -1):
		return
	var style: int = mcf.style
	var high: bool = mcf.sign.tall
	_face(p, _low(t, p, 0.6), mcf.sign.dir)
	var k := 2.3 if high else 1.0
	var foot := 14.5 if high else (0.55 if style == LIPSTICK else 2.5)
	var w := 2.6 * k
	var d := 0.20 * k
	if high:
		turned(0.0, 0.0, [Vector2(0.62, -0.6), Vector2(0.62, 0.35), Vector2(0.42, 0.40), Vector2(0.33, foot + 0.4)], 14, [ROCK, STUCCO, ROYAL, DARK_METAL][style])
		for y: float in [0.4, 7.0, foot - 0.5]:
			turned(0.0, 0.0, [Vector2(0.44, y), Vector2(0.50, y + 0.12), Vector2(0.44, y + 0.24)], 14, GILT)
		bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4)
	elif style == LIPSTICK:
		box(-w * 0.5, w * 0.5, -0.6, foot, -0.3, 0.3, STONE)
		bump(-w * 0.5, w * 0.5, 0.0, foot, -0.3, 0.3)
	else:
		for x: float in [-w * 0.36, w * 0.36]:
			turned(x, 0.0, [Vector2(0.20, -0.6), Vector2(0.20, 0.16), Vector2(0.12, 0.22), Vector2(0.12, foot - 0.2), Vector2(0.18, foot + 0.02)], 12, [ROCK, STUCCO, GILT][style])
			bump(x - 0.14, x + 0.14, 0.0, foot, -0.14, 0.14)
	var y0 := foot
	if not high:
		box(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6, DUSK)
		_both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.04, d * 0.6 + 0.004, [K.BQ_BOARD])
		bump(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6)
		y0 += 1.16
	var name_w := w * 1.3
	box(-name_w * 0.5, name_w * 0.5, y0, y0 + name_w * 0.23, -d, d, GILT)
	_both(name_w * 0.485, y0 + name_w * 0.018, y0 + name_w * 0.212, d + 0.004, [K.BQ_NAME_A, K.BQ_NAME_B])
	if style == THEATER:
		for way in 2:
			inside(Transform3D(Basis(Vector3.UP, PI * way), Vector3.ZERO), func(): _bulbs(-name_w * 0.492, name_w * 0.492, y0 + 0.02 * k, y0 + name_w * 0.23 - 0.02 * k, d + 0.01, 0.040 * k))
	y0 += name_w * 0.23
	if style in [CASTLE, PALACE]:
		# Her head, in the round, looking up the road.
		var r := w * 0.27
		turned(0.0, 0.0, [Vector2(r * 1.5, y0), Vector2(r * 1.4, y0 + r * 0.26), Vector2(r * 1.05, y0 + r * 0.50), Vector2(r * 0.40, y0 + r * 0.62), Vector2(r * 0.34, y0 + r * 1.1)], 16, ERMINE, 1.0, 0.7)
		inside(Transform3D(Basis(Vector3.UP, 0.0 if int(mcf.seed) / 16 % 2 == 0 else PI), Vector3(0, y0 + r * 1.85, 0)), func(): queen_head(Vector3.ZERO, r))
		return
	var r := w * 0.44
	var mid := y0 + r + 0.08 * k
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, mid, -d * 0.7)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(r + 0.09 * k, 0.0), Vector2(r + 0.09 * k, d * 1.4), Vector2(0.0, d * 1.4)], 28, GILT))
	for way: float in [1.0, -1.0]:
		_disc(Vector3(0, mid, way * (d * 0.7 + 0.02)), r, way, K.BQ_FACE)
	crown(Vector3(0.0, mid + r + 0.02 * k, 0.0), 0.34 * k, 0.75 * k, 8)
	if style == LIPSTICK:
		_lipstick(w * 0.5 + 0.30 * k, foot, 0.0, name_w * 0.23 + r * 2.3 + (1.16 if not high else 0.0), ROUGE, 14)
