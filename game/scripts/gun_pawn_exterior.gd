class_name GunPawnExterior
extends McFatExterior
## The outside of the gun stores and pawn shops on a tile, one look for each of the eight chains (GunPawn):
##   Right to Bare Arms     a log lodge with antlers, the bear flexing on the roof
##   Granny Get Your Gun    a pink cottage with lace, a ball of yarn with shotguns for needles
##   The Second Amendmint   candy canes and a pediment, a wrapped peppermint as large as a car
##   The Compensator        black, chrome and flames, a revolver as long as the building
##   The Prawn Shop         a boat shed with ropes and life rings, and His Prawnness
##   Pawn of the Dead       a crooked house with slime and graves, a hand out of the roof
##   Pawnography            a theater with a marquee and pink neon, the pawn himself
##   Hock-a-Loogie          a saloon with a porch and a false front, Loogie running down it
## Hardly any windows, and those only beside the door: see GunPawn._openings().
## Safe on worker threads.

const LODGE := Color(0.50, 0.32, 0.18, K.PINE / 255.0)
const LODGE_ROOF := Color(0.20, 0.32, 0.22, K.RIBBED / 255.0)
const COTTAGE_ROOF := Color(0.52, 0.36, 0.52, K.SLATS / 255.0)
const TRIM_WHITE := Color(0.95, 0.93, 0.92, K.PAINT / 255.0)
const COLONIAL := Color(0.95, 0.96, 0.94, K.PAINT / 255.0)
const NIGHT_STEEL := Color(0.09, 0.09, 0.10, K.ENAMEL / 255.0)
const DRIFTWOOD := Color(0.70, 0.66, 0.58, K.OLD_WOOD / 255.0)
const ROPE := Color(0.80, 0.68, 0.46, K.KNIT / 255.0)
const COFFIN := Color(0.20, 0.14, 0.20, K.OLD_WOOD / 255.0)
const EAVES := 0.42              ## how far gable roofs come out over the walls, and a bit
const WROUGHT := Color(0.10, 0.10, 0.11, K.HAMMERED / 255.0)
const SHUTTER := Color(0.47, 0.49, 0.51, K.RIBBED / 255.0)
const MARQUEE := Color(0.13, 0.05, 0.10, K.ENAMEL / 255.0)
const FRONTIER := Color(0.62, 0.41, 0.25, K.BARN / 255.0)
const FRONTIER_DARK := Color(0.36, 0.23, 0.14, K.OLD_WOOD / 255.0)
const FIRES := [Color(0.90, 0.18, 0.05, K.ENAMEL / 255.0), Color(0.98, 0.46, 0.07, K.ENAMEL / 255.0), Color(1.0, 0.78, 0.18, K.ENAMEL / 255.0)]
const YARN := Color(0.72, 0.30, 0.52, K.KNIT / 255.0)

var _pitched := false             ## is there a gable roof over it?
var _high := EDGE                ## floor to the edge of the roof
var _long := 0.0                 ## of the front with the door
var _door_x := 0.0               ## where in it the door is, from its middle


## As McFatExterior.build().
static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	if (t.get("gps", []) as Array).is_empty():
		return {}
	return _build_all(t, t.gps, plans, occ, GunPawnExterior.new(), GunPawnExterior.new())


func _first() -> Color:
	return [LODGE, Color(0.88, 0.50, 0.66, K.ENAMEL / 255.0), MINTY, NIGHT_STEEL, LAGOON, COFFIN, MARQUEE, FRONTIER_DARK][_chain()]


func _second() -> Color:
	return [Color(0.95, 0.46, 0.08, K.ENAMEL / 255.0), LACE, CANDY_RED, SHINY, SHRIMP, SLIME, HOT_PINK, REAL_GOLD][_chain()]


## What shines in the dark on each.
func _tube_of_light() -> Color:
	return W.of([W.GLOW_FIRE, W.GLOW_PINK, W.GLOW_GREEN, W.GLOW_FIRE, W.GP_GLOW_ICE, W.GLOW_GREEN, W.GLOW_PINK, W.GLOW_FIRE][_chain()])


func name_sign(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	gp_name(x0, x1, y0, y1, z)


func _art(skin: int) -> Color:
	return _mine(W.GA_FACE if skin == K.MF_FACE else (W.GA_BOARD if skin == K.MF_BOARD else W.GA_POSTER_A + absi(skin) % 2))


# ------------------------------------------------------------------ along the walls

## As _sweep() for one step of a profile, but in stripes about `pitch` wide. skew: meters each leans.
func _striped(ring: PackedVector2Array, area: float, walls: Array, p: Vector2, o: Vector2, pitch: float, cols: Array, skew := 0.0) -> void:
	at = Transform3D.IDENTITY
	var r0 := _grown(ring, area, p.x)
	var r1 := _grown(ring, area, o.x)
	for w: Dictionary in walls:
		if not w.free:
			continue
		var q: int = w.q
		var e := (q + 1) % ring.size()
		var l: float = w.seg
		var n := maxi(1, roundi(l / pitch / cols.size())) * cols.size()
		if l < pitch:
			n = 1
		var slope := Vector2(o.y - p.y, p.x - o.x)
		var nrm := (Vector3(w.out.x, 0, w.out.y) * slope.x + Vector3.UP * slope.y).normalized()
		for k in n:
			var a0 := float(k) / n
			var a1 := float(k + 1) / n
			var b0 := minf(a0 + skew / l, 1.0) if k > 0 else 0.0
			var b1 := minf(a1 + skew / l, 1.0) if k < n - 1 else 1.0
			var c := [r0[q].lerp(r0[e], a0), r0[q].lerp(r0[e], a1), r1[q].lerp(r1[e], b1), r1[q].lerp(r1[e], b0)]
			quad(Vector3(c[0].x, _floor + p.y, c[0].y), Vector3(c[1].x, _floor + p.y, c[1].y), Vector3(c[2].x, _floor + o.y, c[2].y), Vector3(c[3].x, _floor + o.y, c[3].y),
				nrm, cols[k % cols.size()], Vector2(0, 0), Vector2(l / n, 0), Vector2(l / n, p.distance_to(o)), Vector2(0, p.distance_to(o)))


## Draw something again and again along the walls, about `step` meters apart: draw(x, k) with x in the
## wall's own space (see _face).
func _along_walls(walls: Array, step: float, draw: Callable, end := 0.0) -> void:
	for w: Dictionary in walls:
		var l := float(w.seg) - end * 2.0
		if not w.free or l < step * 0.6:
			continue
		var n := maxi(1, roundi(l / step))
		_face(w.mid, _floor, w.out)
		for k in n:
			draw.call(-l * 0.5 + l * (k + 0.5) / n, k)


## The longest straight piece of wall on each side: 0 front, 1 and 2 the sides, 3 the back.
func _spans(mcf: Dictionary, walls: Array) -> Dictionary:
	var to: Vector2 = mcf.to
	var side_ := McFatface.right_of(to)
	var out := {}
	for n in 4:
		var d: Vector2 = [to, side_, -side_, -to][n]
		var along := Vector2(d.y, -d.x)
		var mine := walls.filter(func(w): return w.free and (w.out as Vector2).dot(d) > 0.97)
		mine.sort_custom(func(a, b): return a.mid.dot(along) < b.mid.dot(along))
		var parts := []
		for w: Dictionary in mine:
			var x0: float = minf(w.a.dot(along), w.b.dot(along))
			var x1: float = maxf(w.a.dot(along), w.b.dot(along))
			var y: float = w.mid.dot(d)
			if not parts.is_empty() and absf(float(parts[-1].y) - y) < 0.35 and x0 - float(parts[-1].x1) < 0.35:
				parts[-1].x1 = x1
				parts[-1].glass = parts[-1].glass or mcf.doors[w.q]
			else:
				parts.append({"x0": x0, "x1": x1, "y": y, "glass": mcf.doors[w.q]})
		for p: Dictionary in parts:
			var seg := float(p.x1) - float(p.x0)
			if not out.has(n) or (seg > float(out[n].seg) if p.glass == out[n].glass else p.glass):
				out[n] = {"seg": seg, "out": d, "mid": along * (float(p.x0) + float(p.x1)) * 0.5 + d * float(p.y), "glass": p.glass}
	return out


# ------------------------------------------------------------------ one of them

func _store(t: Dictionary, mcf: Dictionary, plan: Dictionary, occ: Dictionary) -> void:
	_high = mcf.high if not mcf.tall else 3.62
	_pitched = t.vec.buildings[mcf.bi].has("g")
	super(t, mcf, plan, occ)
	if mcf.get("sealed", false):
		_plates(t, mcf, plan)


## Sheets of steel over the windows of a store that was locked up in time (see BreakIns for its doors).
func _plates(t: Dictionary, mcf: Dictionary, plan: Dictionary) -> void:
	var look: Dictionary = plan.get("facade", {})
	var ring := InteriorBuilder._ring(t.vec.buildings[mcf.bi])
	var area := InteriorBuilder._signed_area(ring)
	if look.is_empty():
		return
	for q in ring.size():
		var w: Dictionary = look.walls[q]
		var p0 := ring[q]
		var e := (ring[(q + 1) % ring.size()] - p0).normalized()
		for bay in int(w.n):
			var axis := Facade.MARGIN + (bay + 0.5) * float(w.bw)
			var size := Facade.window_size(int(w.g), float(w.bw), look.storey)
			if Openings.window_at({"w": w, "look": look, "plan": plan, "q": q}, axis, (size.y + size.z) * 0.5).is_empty():
				continue
			_face(p0 + e * axis, float(look.floor), Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x))
			var x := size.x * 0.5 + 0.10
			box(-x, x, size.y - 0.10, size.z + 0.10, 0.01, 0.07, SHUTTER)
			for y: float in [size.y + 0.12, size.z - 0.22]:
				box(-x - 0.08, x + 0.08, y, y + 0.10, 0.07, 0.105, WROUGHT)


func _roof_edge(ring: PackedVector2Array, area: float, walls: Array, _high_: float, tall: bool) -> void:
	var h := _high
	if tall:
		# Only a band over the windows: somebody else lives upstairs.
		_sweep(ring, area, walls, [Vector2(0.0, 2.92), Vector2(0.10, 2.92), Vector2(0.10, 3.62), Vector2(0.0, 3.62)], _first())
		for y: float in [2.90, 3.58]:
			_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(0.13, y), Vector2(0.13, y + 0.06), Vector2(0.0, y + 0.06)], _tube_of_light())
		return
	match _chain():
		GunPawn.BARE_ARMS:
			# Eaves of green steel on the ends of the logs.
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.62), Vector2(0.72, h - 0.50)], LODGE)
			_sweep(ring, area, walls, [Vector2(0.72, h - 0.50), Vector2(0.76, h - 0.30)], LODGE.darkened(0.25))
			_sweep(ring, area, walls, [Vector2(0.76, h - 0.30), Vector2(0.05, h + 0.48)], LODGE_ROOF)
			_sweep(ring, area, walls, [Vector2(0.05, h + 0.48), Vector2(-0.24, h + 0.48), Vector2(-0.24, h)], LODGE_ROOF)
			_along_walls(walls, 1.25, func(x: float, _k: int): limb(Vector3(x, h - 0.72, 0.0), Vector3(x, h - 0.62, 0.62), 0.085, 0.085, LODGE.lightened(0.08), 7))
		GunPawn.GRANNY:
			# A roof of shingles, and lace all the way round it.
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.95), Vector2(0.60, h - 0.95)], TRIM_WHITE)
			_sweep(ring, area, walls, [Vector2(0.60, h - 0.95), Vector2(0.62, h - 0.80)], TRIM_WHITE)
			_sweep(ring, area, walls, [Vector2(0.62, h - 0.80), Vector2(0.06, h + 0.55)], COTTAGE_ROOF)
			_sweep(ring, area, walls, [Vector2(0.06, h + 0.55), Vector2(0.06, h + 0.64), Vector2(-0.24, h + 0.64), Vector2(-0.24, h)], TRIM_WHITE)
			_along_walls(walls, 0.34, func(x: float, k: int): _scallop(x, h - 0.93, 0.17, 0.625, LACE if k % 2 == 0 else Color(0.93, 0.70, 0.80, K.CLOTH / 255.0)), -0.5)
		GunPawn.MINT:
			_sweep(ring, area, walls, [Vector2(0.0, 3.02), Vector2(0.10, 3.02), Vector2(0.10, 3.16), Vector2(0.0, 3.16)], CANDY_RED)
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.42), Vector2(0.10, h - 0.38), Vector2(0.10, h - 0.30), Vector2(0.24, h - 0.20)], COLONIAL)
			_striped(ring, area, walls, Vector2(0.24, h - 0.20), Vector2(0.24, h + 0.34), 0.42, [CANDY_RED, CANDY_WHITE], 0.40)
			_sweep(ring, area, walls, [Vector2(0.24, h + 0.34), Vector2(0.30, h + 0.40), Vector2(0.30, h + 0.48), Vector2(-0.24, h + 0.48), Vector2(-0.24, h)], COLONIAL)
		GunPawn.COMPENSATOR:
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.70), Vector2(0.10, h - 0.70), Vector2(0.10, h + 0.40)], NIGHT_STEEL)
			for y: float in [h - 0.66, h + 0.28]:
				_sweep(ring, area, walls, [Vector2(0.10, y), Vector2(0.17, y + 0.02), Vector2(0.17, y + 0.10), Vector2(0.10, y + 0.12)], SHINY)
			_sweep(ring, area, walls, [Vector2(0.10, h - 0.10), Vector2(0.13, h - 0.10), Vector2(0.13, h - 0.05), Vector2(0.10, h - 0.05)], _tube_of_light())
			_sweep(ring, area, walls, [Vector2(0.10, h + 0.40), Vector2(-0.24, h + 0.40), Vector2(-0.24, h)], SHINY)
		GunPawn.PRAWN:
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.55), Vector2(0.12, h - 0.55), Vector2(0.12, h + 0.36), Vector2(-0.24, h + 0.36), Vector2(-0.24, h)], TRIM_WHITE)
			# Waves, and a rope as thick as an arm.
			_along_walls(walls, 0.62, func(x: float, _k: int): _wave(x, h - 0.36, 0.62, 0.42, 0.125), -0.12)
			_sweep(ring, area, walls, [Vector2(0.10, h + 0.31), Vector2(0.19, h + 0.36), Vector2(0.19, h + 0.44), Vector2(0.10, h + 0.49), Vector2(0.0, h + 0.44), Vector2(0.0, h + 0.36)], ROPE)
			_sweep(ring, area, walls, [Vector2(0.12, h - 0.62), Vector2(0.18, h - 0.58), Vector2(0.18, h - 0.52), Vector2(0.12, h - 0.48)], ROPE)
		GunPawn.DEAD:
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.30), Vector2(0.55, h - 0.16)], COFFIN)
			_sweep(ring, area, walls, [Vector2(0.55, h - 0.16), Vector2(0.58, h + 0.02)], SLIME_DARK)
			_sweep(ring, area, walls, [Vector2(0.58, h + 0.02), Vector2(0.10, h + 0.62)], Color(0.20, 0.17, 0.24, K.SLATS / 255.0))
			_sweep(ring, area, walls, [Vector2(0.10, h + 0.62), Vector2(-0.24, h + 0.62), Vector2(-0.24, h)], COFFIN)
			_along_walls(walls, 0.52, func(x: float, _k: int): _slime_drip(x + rng.randf_range(-0.2, 0.2), h - 0.02, 0.57, rng.randf_range(0.10, 0.62) * (1.0 if rng.randf() < 0.8 else 1.7), rng.randf_range(0.035, 0.07)))
			# A row of iron spikes, some bent.
			_along_walls(walls, 0.46, func(x: float, _k: int): rod(Vector3(x, h + 0.55, -0.05), Vector3(x + rng.randf_range(-0.06, 0.06), h + 0.98, -0.05), 0.018, WROUGHT, 4))
			_sweep(ring, area, walls, [Vector2(-0.03, h + 0.74), Vector2(-0.03, h + 0.79), Vector2(-0.07, h + 0.79), Vector2(-0.07, h + 0.74)], WROUGHT)
		GunPawn.PAWNO:
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.80), Vector2(0.09, h - 0.80), Vector2(0.09, h + 0.42), Vector2(-0.24, h + 0.42), Vector2(-0.24, h)], MARQUEE)
			for y: float in [h - 0.76, h + 0.32]:
				_sweep(ring, area, walls, [Vector2(0.09, y), Vector2(0.15, y), Vector2(0.15, y + 0.055), Vector2(0.09, y + 0.055)], _tube_of_light())
			_sweep(ring, area, walls, [Vector2(0.0, 2.98), Vector2(0.05, 2.98), Vector2(0.05, 3.03), Vector2(0.0, 3.03)], W.of(W.GP_GLOW_VIOLET))
			_along_walls(walls, 0.42, func(x: float, _k: int): orb(Vector3(x, h - 0.17, 0.11), Vector3(0.05, 0.05, 0.05), Color(1.0, 0.90, 0.62, K.AM_LAMP / 255.0), 6, 4))
		_:
			# Boards, and what ran over the edge.
			_sweep(ring, area, walls, [Vector2(0.0, h - 0.26), Vector2(0.16, h - 0.20), Vector2(0.16, h + 0.30), Vector2(-0.24, h + 0.30), Vector2(-0.24, h)], FRONTIER_DARK)
			_along_walls(walls, 1.9, func(x: float, _k: int):
				if rng.randf() < 0.65:
					for q in 3:
						_slime_drip(x + q * 0.17 - 0.17, h + 0.30, 0.17, rng.randf_range(0.25, 1.05), rng.randf_range(0.05, 0.085)))


## Half a disc of lace hanging from y.
func _scallop(x: float, y: float, r: float, z: float, col: Color) -> void:
	var p := Vector3(x, y, z)
	for q in 4:
		var a0 := PI + PI * q / 4.0
		var a1 := PI + PI * (q + 1) / 4.0
		quad(p, p + Vector3(cos(a0) * r, sin(a0) * r, 0), p + Vector3(cos(a1) * r, sin(a1) * r, 0), p + Vector3(cos(a1) * r, sin(a1) * r, 0), Vector3.BACK, col,
			Vector2.ZERO, Vector2(cos(a0) * r, sin(a0) * r), Vector2(cos(a1) * r, sin(a1) * r), Vector2(cos(a1) * r, sin(a1) * r))


## A wave as children paint them, w wide.
func _wave(x: float, y: float, w: float, h: float, z: float) -> void:
	var pts := []
	for q in 7:
		var u := q / 6.0
		pts.append(Vector2(x - w * 0.5 + w * u, y + h * (0.35 + 0.65 * pow(sin(PI * minf(u * 1.35, 1.0)), 1.5))))
	for q in 6:
		var a: Vector2 = pts[q]
		var b: Vector2 = pts[q + 1]
		quad(Vector3(a.x, y - 0.17, z), Vector3(b.x, y - 0.17, z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z), Vector3.BACK, LAGOON, Vector2(a.x, 0), Vector2(b.x, 0), Vector2(b.x, b.y - y), Vector2(a.x, a.y - y))


## Slime down from y, l long.
func _slime_drip(x: float, y: float, z: float, l: float, r: float) -> void:
	limb(Vector3(x, y, z), Vector3(x, y - l, z), r * 1.15, r * 0.62, SLIME, 7)
	orb(Vector3(x, y - l, z), Vector3(r, r * 1.35, r), SLIME, 7, 5)


# ------------------------------------------------------------------ the front

func _signs(mcf: Dictionary, walls: Array, _h: float, plan: Dictionary) -> void:
	var spans := _spans(mcf, walls)
	_door_x = 0.0
	_long = 0.0
	if spans.has(0):
		var s: Dictionary = spans[0]
		_long = s.seg
		for d: Dictionary in InteriorBuilder.all_doors(plan):
			if not d.has("back") and (d["in"] as Vector2).dot(s.out) < -0.9:
				_door_x = ((d.c as Vector2) - s.mid).dot(Vector2(s.out.y, -s.out.x))
				break
	for n: int in spans:
		var s: Dictionary = spans[n]
		if float(s.seg) < 2.4 or n == 3:
			continue
		_face(s.mid, _floor, s.out)
		if mcf.tall:
			var w := clampf(float(s.seg) * 0.6, 2.0, 3.2)
			_sign_box(0.0, 3.27, w, w * 0.2, 0.12, 0.26, false)
		elif n == 0:
			_grand_front(float(s.seg))
		else:
			# On the sides only the name.
			var w := clampf(float(s.seg) * 0.5, 2.0, 5.0 if _high < 6.0 else 9.0)
			var z: float = [0.02, 0.02, 0.02, 0.12, 0.13, 0.02, 0.10, 0.02][_chain()]
			var y: float = _high - [1.35, 1.75, 0.95, 0.15, 1.25, 1.05, 0.20, 0.95][_chain()]
			_sign_box(0.0, minf(y, _high - w * 0.1 - 0.3) if _chain() not in [GunPawn.COMPENSATOR, GunPawn.PAWNO] else y, w, w * 0.2, z, z + 0.12, false)
	if not mcf.tall:
		_on_the_walls(mcf, walls, plan)


## A portal around the door of a front `long` meters long, as high as it takes, with the name on it.
func _grand_front(long: float) -> void:
	var h := _high
	var k := clampf(h / EDGE, 1.0, 1.75)                         # how much larger than a usual one
	var half := clampf(long * 0.36, 1.7, 4.0 * k)                # of the portal
	half = minf(half, long * 0.5)
	var x := clampf(_door_x, -long * 0.5 + half, long * 0.5 - half)
	var w := half * 1.84                                         # of the name
	inside(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), _one_front.bind(half, w, h, k))


func _one_front(half: float, w: float, h: float, k: float) -> void:
	match _chain():
		GunPawn.BARE_ARMS: _lodge_front(half, w, h, k)
		GunPawn.GRANNY: _cottage_front(half, w, h, k)
		GunPawn.MINT: _candy_front(half, w, h, k)
		GunPawn.COMPENSATOR: _chrome_front(half, w, h, k)
		GunPawn.PRAWN: _harbor_front(half, w, h, k)
		GunPawn.DEAD: _haunted_front(half, w, h, k)
		GunPawn.PAWNO: _theater_front(half, w, h, k)
		_: _saloon_front(half, w, h, k)


## Three sides of a gable that comes `z` out of the wall: its roof, and a face of `col`.
func _gable(half: float, y0: float, y1: float, z: float, col: Color, roof: Color, trim: Color, over := 0.30) -> void:
	quad(Vector3(-half, y0, z), Vector3(half, y0, z), Vector3(0, y1, z), Vector3(0, y1, z), Vector3.BACK, col, Vector2(-half, 0), Vector2(half, 0), Vector2(0, y1 - y0), Vector2(0, y1 - y0))
	quad(Vector3(-half, y0, -0.9), Vector3(half, y0, -0.9), Vector3(0, y1, -0.9), Vector3(0, y1, -0.9), Vector3.FORWARD, col, Vector2(-half, 0), Vector2(half, 0), Vector2(0, y1 - y0), Vector2(0, y1 - y0))
	var slope := (y1 - y0) / half
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * (half + over), y0 - over * slope, z + over)
		var b := Vector3(0, y1, z + over)
		var back := Vector3(0, 0, -(z + over + 1.2))
		var n := Vector3(s * slope, 1.0, 0.0).normalized()
		var up := Vector3(0, 0.13, 0)
		var l := Vector2(half + over, y1 - y0).length()
		quad(a + up, b + up, b + up + back, a + up + back, n, roof, Vector2.ZERO, Vector2(0, l), Vector2(-back.z, l), Vector2(-back.z, 0))
		quad(a, b, b + back, a + back, -n, trim, Vector2.ZERO, Vector2(l, 0), Vector2(l, 1), Vector2(0, 1))
		quad(a - Vector3(0, 0.10, 0), b - Vector3(0, 0.10, 0), b + up, a + up, Vector3.BACK, trim, Vector2.ZERO, Vector2(l, 0), Vector2(l, 0.2), Vector2(0, 0.2))


## A post from the ground up to y.
func _log_post(x: float, y: float, z: float, r: float) -> void:
	rod(Vector3(x, -0.8, z), Vector3(x, y, z), r, LODGE, 10)
	turned(x, z, [Vector2(r * 1.35, -0.8), Vector2(r * 1.30, 0.55), Vector2(r, 0.62)], 10, Color(0.52, 0.50, 0.47, K.GRANITE / 255.0))
	bump(x - r, x + r, -0.8, 2.4, z - r, z + r)


func _lodge_front(half: float, w: float, h: float, k: float) -> void:
	var z := 1.7 * k
	var r := 0.15 * k
	var y := h - 0.55
	for s: float in [-1.0, 1.0]:
		_log_post(s * (half - r), y, z, r)
		limb(Vector3(s * (half - r), y - 0.95 * k, z), Vector3(s * (half - 1.0 * k), y - 0.05, z), r * 0.7, r * 0.7, LODGE.lightened(0.06), 7)
	for q in 2:
		limb(Vector3(-half - 0.25, y + q * r * 1.9, z), Vector3(half + 0.25, y + q * r * 1.9, z), r, r, LODGE.lightened(0.05 * q), 9)
	box(-half, half, y + r, h - 0.16, 0.0, z - 0.05, LODGE, ALL & ~(BACK | FRONT))
	var top := h + half * 0.62
	_gable(half, h - 0.20, top, z - 0.02, LODGE.darkened(0.08), LODGE_ROOF, LODGE.darkened(0.3), 0.45)
	_sign_box(0.0, h + w * 0.1 - 0.10, w * 0.90, w * 0.18, z, z + 0.54, false)           # (before the rafters)
	# The antlers of something that was here first.
	var u := half * 0.13
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * u), Vector3(0, h + w * 0.2 + 0.05, z + 0.46)), func(): antlers(4.2))


func _cottage_front(half: float, w: float, h: float, k: float) -> void:
	var z := 1.5 * k
	for s: float in [-1.0, 1.0]:
		turned(s * (half - 0.16), z, [Vector2(0.16, -0.8), Vector2(0.16, 0.10), Vector2(0.10, 0.16), Vector2(0.11, 0.9), Vector2(0.14, 1.0), Vector2(0.10, 1.1), Vector2(0.08, h - 1.35), Vector2(0.15, h - 1.22), Vector2(0.15, h - 0.95)], 12, TRIM_WHITE)
		bump(s * (half - 0.16) - 0.13, s * (half - 0.16) + 0.13, -0.8, 2.4, z - 0.13, z + 0.13)
	box(-half - 0.1, half + 0.1, h - 0.98, h - 0.30, -0.1, z + 0.16, TRIM_WHITE, ALL & ~BACK)
	var n := maxi(4, roundi(half * 2.0 / 0.30))
	for q in n:
		_scallop(lerpf(-half - 0.1, half + 0.1, (q + 0.5) / n), h - 0.95, half / n * 1.06, z + 0.18, LACE if q % 2 == 0 else Color(0.93, 0.70, 0.80, K.CLOTH / 255.0))
	var top := h + half * 0.95
	_gable(half, h - 0.30, top, z + 0.14, Color(0.95, 0.78, 0.84, K.BEAD / 255.0), COTTAGE_ROOF, TRIM_WHITE, 0.34)
	_sign_box(0.0, h - 0.30 + w * 0.12, w * 0.92, w * 0.184, z + 0.14, z + 0.56, false)
	# Her portrait in a round frame, like a plate on a wall.
	var r := half * 0.24
	disc(Vector3(0, h + half * 0.42, z + 0.12), r * 1.18, 0.10, TRIM_WHITE, 24)
	disc(Vector3(0, h + half * 0.42, z + 0.16), r * 1.02, 0.09, Color(0.80, 0.24, 0.46, K.ENAMEL / 255.0), 24)
	print_front(-r * 0.70, r * 0.70, h + half * 0.42 - r * 0.70, h + half * 0.42 + r * 0.70, z + 0.255, _mine(W.GA_FACE))


## A pole with stripes that wind round it. hook: it ends like a cane, towards x.
func candy_pole(a: Vector3, y1: float, r: float, hook := 0.0) -> void:
	var path := [a, Vector3(a.x, y1, a.z)]
	if hook != 0.0:
		var c := Vector3(a.x + hook, y1, a.z)
		for q in range(1, 9):
			var g := PI - PI * q / 8.0
			path.append(c + Vector3(cos(g) * hook, sin(g) * absf(hook), 0))
		path.append(path[-1] - Vector3(0, absf(hook) * 0.4, 0))
	# Along the path in short pieces, each a ring of eight faces whose colours move on.
	var step := r * 1.1
	var pts := [path[0]]
	for q in path.size() - 1:
		var l: float = (path[q + 1] - path[q]).length()
		var m := maxi(1, roundi(l / step))
		for e in m:
			pts.append((path[q] as Vector3).lerp(path[q + 1], (e + 1.0) / m))
	var n := 8
	var rings := []
	for q in pts.size():
		var d: Vector3 = ((pts[mini(q + 1, pts.size() - 1)] as Vector3) - pts[maxi(q - 1, 0)]).normalized()
		var side_ := Vector3(0, 0, 1)
		var o := d.cross(side_).normalized()
		var ring := []
		for e in n + 1:
			var g := TAU * e / n
			ring.append((o * cos(g) + side_ * sin(g)))
		rings.append(ring)
	for q in pts.size() - 1:
		for e in n:
			var p: Vector3 = pts[q]
			var o: Vector3 = pts[q + 1]
			quad(p + rings[q][e] * r, p + rings[q][e + 1] * r, o + rings[q + 1][e + 1] * r, o + rings[q + 1][e] * r, (rings[q][e] + rings[q][e + 1]).normalized(),
				CANDY_RED if posmod(q + e, 8) < 4 else CANDY_WHITE, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


func _candy_front(half: float, w: float, h: float, k: float) -> void:
	var z := 1.6 * k
	var r := 0.17 * k
	var xs := [half - r * 1.4, maxf(half * 0.52, 1.05)] if half > 2.2 else [half - r * 1.4]
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			candy_pole(Vector3(s * x, -0.8, z), h - 0.42, r)
			for e: Array in [[-0.8, 0.10], [h - 0.55, h - 0.40]]:
				turned(s * x, z, [Vector2(0.0, e[0]), Vector2(r * 1.5, e[0]), Vector2(r * 1.5, e[1]), Vector2(0.0, e[1])], 12, COLONIAL)
			bump(s * x - r, s * x + r, -0.8, 2.4, z - r, z + r)
	box(-half - 0.1, half + 0.1, h - 0.42, h + 0.10 + w * 0.2, -0.3, z + r + 0.10, COLONIAL)
	_sign_box(0.0, h - 0.16 + w * 0.1, w, w * 0.2, z + r + 0.10, z + r + 0.20, false)
	var y := h + 0.10 + w * 0.2
	box(-half - 0.25, half + 0.25, y, y + 0.14, -0.4, z + r + 0.26, CANDY_RED)
	_gable(half, y + 0.14, y + 0.14 + half * 0.42, z + r + 0.02, MINTY, Color(0.20, 0.42, 0.36, K.SLATS / 255.0), COLONIAL, 0.22)
	peppermint(Vector3(0, y + 0.10 + half * 0.18, z + r + 0.06), half * 0.13, 0.30)


func _chrome_front(half: float, w: float, h: float, k: float) -> void:
	var top := h + 1.35 * k + w * 0.1
	box(-half, half, 2.86, top, -0.35, 0.42, NIGHT_STEEL)
	for s: float in [-1.0, 1.0]:
		# Exhaust pipes as wide as a person, from the ground to over the roof.
		var x := s * (half + 0.24 * k)
		turned(x, 0.42, [Vector2(0.17 * k, -0.8), Vector2(0.17 * k, 1.0), Vector2(0.23 * k, 1.05), Vector2(0.23 * k, 2.3), Vector2(0.17 * k, 2.35), Vector2(0.17 * k, top + 0.35)], 12, SHINY)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, top + 0.32, 0.42)), func(): turned(0.0, 0.0, [Vector2(0.17 * k, -0.1), Vector2(0.175 * k, 0.32), Vector2(0.0, 0.18)], 12, SHINY))
		bump(x - 0.2, x + 0.2, -0.8, 2.6, 0.2, 0.64)
		box(s * half - 0.05, s * half + 0.05, 2.86, top, 0.40, 0.46, _tube_of_light())
	box(-half, half, top - 0.05, top + 0.05, -0.38, 0.48, SHINY)
	_flames(-half + 0.06, half - 0.06, 2.90, (top - 2.9) * 0.42, 0.425)
	_sign_box(0.0, h - 0.10 + w * 0.02, w, w * 0.2, 0.43, 0.56, false)
	var r := minf(0.62 * k, half * 0.40)
	_sign_box(0.0, top + r * 0.80, r * 2.0, r * 2.0, -0.05, 0.40, true)
	hoop(Vector3(0, top + r * 0.80, 0.38), r * 1.46, 0.06, SHINY, 4)
	# A roof of diamond plate over the door.
	box(-1.5, 1.5, 2.72, 2.84, 0.0, 1.35, Color(0.60, 0.61, 0.63, K.TREAD / 255.0))
	box(-1.5, 1.5, 2.74, 2.80, 1.35, 1.38, _tube_of_light(), FRONT)


## Flames from y up, up to h high.
func _flames(x0: float, x1: float, y: float, h: float, z: float) -> void:
	for layer in 3:
		var n := maxi(3, roundi((x1 - x0) / (0.52 + 0.1 * layer)))
		var w := (x1 - x0) / n
		for q in n:
			var x := x0 + w * (q + 0.5)
			var top: float = h * [1.0, 0.68, 0.40][layer] * (0.62 + 0.38 * absf(sin(q * 2.3 + layer * 1.7)))
			var lean := w * 0.35 * sin(q * 1.9 + layer)
			var c: Color = FIRES[layer]
			var zz := z + 0.004 * layer
			var mid := Vector3(x + lean * 0.3, y + top * 0.45, zz)
			quad(Vector3(x - w * 0.5, y, zz), Vector3(x + w * 0.5, y, zz), mid + Vector3(w * 0.36, 0, 0), mid - Vector3(w * 0.36, 0, 0), Vector3.BACK, c, Vector2.ZERO, Vector2(w, 0), Vector2(w, top * 0.5), Vector2(0, top * 0.5))
			quad(mid - Vector3(w * 0.36, 0, 0), mid + Vector3(w * 0.36, 0, 0), Vector3(x + lean, y + top, zz), Vector3(x + lean, y + top, zz), Vector3.BACK, c, Vector2.ZERO, Vector2(w, 0), Vector2(w, top * 0.5), Vector2(0, top * 0.5))


func _harbor_front(half: float, w: float, h: float, k: float) -> void:
	var z := 1.5 * k
	for s: float in [-1.0, 1.0]:
		# Piles of a pier, tied with rope.
		turned(s * (half - 0.2), z, [Vector2(0.19 * k, -0.8), Vector2(0.17 * k, h - 0.55)], 10, DRIFTWOOD)
		for y: float in [0.9, 2.2, h - 1.1]:
			for q in 3:
				turned(s * (half - 0.2), z, [Vector2(0.18 * k, y + q * 0.06), Vector2(0.21 * k, y + q * 0.06 + 0.03), Vector2(0.18 * k, y + q * 0.06 + 0.06)], 10, ROPE)
		bump(s * (half - 0.2) - 0.18, s * (half - 0.2) + 0.18, -0.8, 2.4, z - 0.18, z + 0.18)
	var top := h + half * 0.66
	box(-half - 0.1, half + 0.1, h - 0.60, h - 0.20, -0.1, z + 0.22, DRIFTWOOD)
	_gable(half, h - 0.20, top, z + 0.18, Color(0.90, 0.94, 0.94, K.PLANKS / 255.0), Color(0.12, 0.36, 0.42, K.RIBBED / 255.0), LAGOON, 0.40)
	_sign_box(0.0, h - 0.02 + w * 0.08, w * 0.88, w * 0.176, z + 0.20, z + 0.66, false)
	# A porthole with him in it.
	var r := half * 0.17
	var y := h + half * 0.36
	disc(Vector3(0, y, z + 0.16), r * 1.30, 0.12, St.BRASS, 24)
	print_front(-r * 0.86, r * 0.86, y - r * 0.86, y + r * 0.86, z + 0.29, _mine(W.GA_FACE))
	for q in 8:
		var a := TAU * (q + 0.5) / 8.0
		orb(Vector3(cos(a) * r * 1.15, y + sin(a) * r * 1.15, z + 0.29), Vector3(0.03, 0.03, 0.02) * k, St.BRASS.darkened(0.3), 6, 4)
	# A net over one corner, with a float or two.
	for s: float in [-1.0, 1.0]:
		orb(Vector3(s * (half + 0.05), h - 0.85, z + 0.30), Vector3(0.14, 0.17, 0.14) * k, [SHRIMP_DARK, TRIM_WHITE][int(s > 0.0)], 10, 6)
		rod(Vector3(s * (half + 0.05), h - 0.70, z + 0.30), Vector3(s * (half + 0.02), h - 0.35, z + 0.20), 0.014, ROPE, 4)


func _haunted_front(half: float, w: float, h: float, k: float) -> void:
	var z := 1.35 * k
	# Nothing here is straight.
	for s: float in [-1.0, 1.0]:
		var lean := 0.16 * s * k
		post(Vector3(s * (half - 0.2) - lean, -0.8, z), Vector2(0.13, 0.13) * k, Vector3(s * (half - 0.2), h - 0.40, z), Vector2(0.10, 0.10) * k, COFFIN)
		limb(Vector3(s * (half - 0.2), h - 1.15 * k, z), Vector3(s * (half - 0.95 * k), h - 0.42, z), 0.06 * k, 0.05 * k, COFFIN, 5)
		bump(s * (half - 0.2) - 0.2, s * (half - 0.2) + 0.2, -0.8, 2.4, z - 0.15, z + 0.15)
	box(-half - 0.15, half + 0.15, h - 0.45, h - 0.15, -0.1, z + 0.16, COFFIN)
	var top := h + half * 1.25
	inside(Transform3D(Basis(Vector3.BACK, -0.045), Vector3.ZERO), func():
		_gable(half, h - 0.15, top, z + 0.10, Color(0.34, 0.26, 0.42, K.OLD_WOOD / 255.0), Color(0.18, 0.15, 0.22, K.SLATS / 255.0), COFFIN, 0.42)
		# A pointed window up there, lit green, boarded up.
		var y := h + half * 0.38
		var r := half * 0.17
		box(-r, r, y, y + r * 1.5, z + 0.10, z + 0.13, _tube_of_light(), FRONT)
		quad(Vector3(-r, y + r * 1.5, z + 0.13), Vector3(r, y + r * 1.5, z + 0.13), Vector3(0, y + r * 2.7, z + 0.13), Vector3(0, y + r * 2.7, z + 0.13), Vector3.BACK, _tube_of_light(), Vector2.ZERO, Vector2.RIGHT, Vector2(0.5, 1), Vector2(0.5, 1))
		for q in 2:
			inside(Transform3D(Basis(Vector3.BACK, [0.35, -0.22][q]), Vector3(0, y + r * [0.6, 1.4][q], z + 0.14)), func(): box(-r * 1.4, r * 1.4, -r * 0.16, r * 0.16, 0.0, 0.03, DRIFTWOOD.darkened(0.35), ALL & ~BACK)))
	_sign_box(0.0, h - 0.15 + w * 0.11, w, w * 0.2, z + 0.18, z + 0.60, false)
	for q in 7:
		_slime_drip(lerpf(-w * 0.47, w * 0.47, q / 6.0) + rng.randf_range(-0.1, 0.1), h - 0.10 + w * 0.012, z + 0.61, rng.randf_range(0.15, 0.62) * k, rng.randf_range(0.035, 0.06) * k)
	rod(Vector3(half * 0.05, top - 0.2, z), Vector3(half * 0.05 + 0.12, top + 0.95 * k, z), 0.03 * k, WROUGHT, 5)
	bat(Vector3(half * 0.05 + 0.14, top + 1.05 * k, z), 0.62 * k)


## A bat with its wings out, r to each side.
func bat(c: Vector3, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		var pts := [Vector3(0, 0.16, 0), Vector3(s * 0.45, 0.40, -0.05), Vector3(s, 0.22, -0.02), Vector3(s * 0.80, -0.12, 0), Vector3(s * 0.55, 0.02, 0), Vector3(s * 0.32, -0.18, 0), Vector3(0, -0.10, 0)]
		for q in range(1, 6):
			for f: float in [1.0, -1.0]:
				quad(c + pts[0] * r, c + pts[q] * r, c + pts[q + 1] * r, c + pts[q + 1] * r, Vector3(0, 0, f), WROUGHT, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0.2, 0.2))
	orb(c, Vector3(0.14, 0.24, 0.12) * r, WROUGHT, 8, 6)


func _theater_front(half: float, w: float, h: float, k: float) -> void:
	# A wall of light, and a marquee that comes out over the door like the bow of a ship.
	var top := h + 1.5 * k
	box(-half, half, 2.9, top, -0.35, 0.24, MARQUEE)
	for q in 5:
		var x := half * (0.96 - 0.10 * q)
		var y := top - 0.10 - 0.16 * q * k
		for s: float in [-1.0, 1.0]:
			box(s * x - 0.03, s * x + 0.03, 3.4, y, 0.24, 0.30, _tube_of_light() if q % 2 == 0 else W.of(W.GP_GLOW_VIOLET))
		if q < 3:
			box(-x, x, y - 0.03, y + 0.03, 0.24, 0.30, _tube_of_light() if q % 2 == 0 else W.of(W.GP_GLOW_VIOLET))
	_sign_box(0.0, h + 0.30 * k, w * 0.86, w * 0.172, 0.25, 0.42, false)
	var y0 := 2.78
	var y1 := y0 + 0.95 * k
	var b := half * 0.92
	var f := half * 0.42
	var z := 1.75 * k
	for e: Array in [[Vector3(-b, 0, 0.2), Vector3(-f, 0, z)], [Vector3(-f, 0, z), Vector3(f, 0, z)], [Vector3(f, 0, z), Vector3(b, 0, 0.2)]]:
		var p: Vector3 = e[0]
		var o: Vector3 = e[1]
		var d := (o - p).normalized()
		var l := p.distance_to(o)
		inside(Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), (p + o) * 0.5), func():
			box(-l * 0.5, l * 0.5, y0, y1, -0.05, 0.0, HOT_PINK, FRONT)
			var c := minf(l * 0.5 - 0.10, (y1 - y0) * 1.3)
			patch(-c, c, y0 + 0.13, y1 - 0.13, 0.02, _mine(W.GA_BOARD), 0.0, 1.0, 0.0 if l > half else 0.5, 0.5 if l > half else 1.0)
			var m := maxi(3, roundi(l / 0.26))
			for q in m:
				for y: float in [y0 + 0.06, y1 - 0.06]:
					orb(Vector3(lerpf(-l * 0.5, l * 0.5, (q + 0.5) / m), y, 0.02), Vector3(0.042, 0.042, 0.042), Color(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 6, 4))
	for y: float in [y0, y1]:
		quad(Vector3(-b, y, 0.2), Vector3(-f, y, z), Vector3(f, y, z), Vector3(b, y, 0.2), Vector3.UP if y > y0 else Vector3.DOWN, MARQUEE.lightened(0.05), Vector2(-b, 0), Vector2(-f, z), Vector2(f, z), Vector2(b, 0))
	for q in 6:
		orb(Vector3(lerpf(-f, f, (q % 3) / 2.0), y0, 0.6 + 0.7 * (q / 3)), Vector3(0.07, 0.05, 0.07), Color(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 7, 4)


func _saloon_front(half: float, w: float, h: float, k: float) -> void:
	# A front of boards twice as high as what is behind it.
	var y1 := h + 0.55 * k + w * 0.1
	var y2 := y1 + 0.75 * k
	box(-half, half, 3.1, y1, -0.30, 0.16, FRONTIER)
	box(-half * 0.62, half * 0.62, y1, y2, -0.30, 0.16, FRONTIER)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y2, -0.30)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(half * 0.34, 0.0), Vector2(half * 0.34, 0.46), Vector2(0.0, 0.46)], 22, FRONTIER))
	for e: Array in [[half * 0.62, half, y1], [half * 0.34, half * 0.62, y2]]:
		for s: float in [-1.0, 1.0]:
			box(minf(s * float(e[0]), s * float(e[1])) - 0.07, maxf(s * float(e[0]), s * float(e[1])) + 0.07, e[2], float(e[2]) + 0.12, -0.36, 0.26, FRONTIER_DARK)
	_sign_box(0.0, h + 0.05 + w * 0.06, w, w * 0.2, 0.17, 0.30, false)
	var r := half * 0.24
	print_front(-r, r, y2 - r * 0.75, y2 + r * 1.25, 0.175, _mine(W.GA_FACE))
	# The porch: posts, a roof of shakes, a rail to tie a horse to.
	var z := 2.0
	quad(Vector3(-half, 2.78, z), Vector3(half, 2.78, z), Vector3(half, 3.18, 0.1), Vector3(-half, 3.18, 0.1), Vector3(0, 1, 0.2).normalized(), Color(0.46, 0.33, 0.22, K.SLATS / 255.0), Vector2.ZERO, Vector2(half * 2, 0), Vector2(half * 2, z), Vector2(0, z))
	quad(Vector3(-half, 2.70, z), Vector3(half, 2.70, z), Vector3(half, 3.10, 0.1), Vector3(-half, 3.10, 0.1), Vector3(0, -1, -0.2).normalized(), FRONTIER_DARK, Vector2.ZERO, Vector2(half * 2, 0), Vector2(half * 2, z), Vector2(0, z))
	box(-half, half, 2.62, 2.80, z - 0.05, z + 0.03, FRONTIER_DARK)
	var xs := [half - 0.12, maxf(half * 0.45, 1.15)] if half > 2.0 else [half - 0.12]
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			box(s * x - 0.07, s * x + 0.07, -0.8, 2.66, z - 0.14, z, FRONTIER_DARK, SIDES)
			limb(Vector3(s * x, 2.15, z - 0.07), Vector3(s * (x - 0.42), 2.64, z - 0.07), 0.04, 0.04, FRONTIER_DARK, 5)
			bump(s * x - 0.08, s * x + 0.08, -0.8, 2.6, z - 0.15, z)
	if xs.size() > 1 and half > 2.4:
		for s: float in [-1.0, 1.0]:
			for y: float in [0.55, 0.95]:
				rod(Vector3(s * xs[1], y, z - 0.07), Vector3(s * xs[0], y, z - 0.07), 0.045, FRONTIER_DARK, 6)
			bump(minf(s * xs[1], s * xs[0]), maxf(s * xs[1], s * xs[0]), 0.0, 1.0, z - 0.12, z - 0.02)
	for q in 5:
		_slime_drip(rng.randf_range(-half * 0.9, half * 0.9), y1 + 0.12, 0.27, rng.randf_range(0.3, 1.0), rng.randf_range(0.05, 0.09))


# ------------------------------------------------------------------ on the walls without windows

func _on_the_walls(mcf: Dictionary, walls: Array, plan: Dictionary) -> void:
	var doors := InteriorBuilder.all_doors(plan)
	var painted := 0
	# The paintings go where people drive by.
	var sorted := walls.duplicate()
	sorted.sort_custom(func(a, b): return (a.out as Vector2).dot(mcf.to) - a.q * 0.0001 > (b.out as Vector2).dot(mcf.to) - b.q * 0.0001)
	for w: Dictionary in sorted:
		if not w.free or mcf.doors[w.q] or float(w.seg) < 2.6:
			continue
		var clear := func(x: float, r: float) -> bool:
			var p: Vector2 = w.mid + Vector2(w.out.y, -w.out.x) * x
			return not doors.any(func(d): return (d.c as Vector2).distance_to(p) < r + 0.9)
		_face(w.mid, _floor, w.out)
		var l: float = w.seg
		if l > 7.0 and painted < (2 if _high < 6.0 else 4) and clear.call(0.0, minf(l * 0.42, 5.0)):
			# As large as the wall: the whole town has complained.
			painted += 1
			var h := 1.95 if _high < 6.0 else 3.4
			var y0 := 0.75
			if _high >= 6.0 and _chain() in [GunPawn.MINT, GunPawn.PAWNO]:
				h = 2.7                       # (over the stripe that runs round the building)
				y0 = 3.30
			var half := minf(l * 0.42, h * 2.0)
			patch(-half, half, y0, y0 + h, 0.012, _mine(W.GA_MURAL), 0.0, maxf(1.0, roundf(half * 2.0 / h * 0.5)), 0.0, 1.0)
			for y: float in [y0 - 0.05, y0 + h]:
				box(-half, half, y, y + 0.06, 0.0, 0.03, _second(), FRONT | TOP | BOTTOM)
			continue
		if _chain() == GunPawn.COMPENSATOR and clear.call(0.0, l * 0.5):
			_flames(-l * 0.5 + 0.05, l * 0.5 - 0.05, 0.02, 1.7, 0.01)
			continue
		var n := int(l / 2.6)
		for q in n:
			var x := -l * 0.5 + l * (q + 0.5) / n
			if not clear.call(x, 0.7) or rng.randf() < 0.35:
				continue
			_thing_on_wall(x, 1.75)


func _thing_on_wall(x: float, y: float) -> void:
	match _chain():
		GunPawn.BARE_ARMS:
			inside(Transform3D(Basis.IDENTITY, Vector3(x, y, 0)), func():
				disc(Vector3(0, 0.0, 0.0), 0.62, 0.07, Color(0.80, 0.60, 0.36, K.PINE / 255.0), 20)
				print_front(-0.40, 0.40, -0.40, 0.40, 0.075, W.of(W.GP_BULLSEYE)))
		GunPawn.GRANNY:
			_flower_box(x, 1.0)
			heart(Vector3(x, y + 0.45, 0.04), 0.30, 0.06, Color(0.80, 0.24, 0.46, K.ENAMEL / 255.0))
		GunPawn.MINT:
			peppermint(Vector3(x, y, 0.02), 0.46, 0.30)
		GunPawn.PRAWN:
			# A life ring; it says who to call when you can't pay.
			hoop(Vector3(x, y, 0.09), 0.36, 0.095, TRIM_WHITE, 16, 7)
			for q in 4:
				var a := PI * 0.25 + PI * 0.5 * q
				inside(Transform3D(Basis(Vector3.BACK, a), Vector3(x + cos(a) * 0.36, y + sin(a) * 0.36, 0.09)), func(): orb(Vector3.ZERO, Vector3(0.112, 0.10, 0.108), SHRIMP_DARK, 8, 5))
			hoop(Vector3(x, y, 0.09), 0.49, 0.014, ROPE, 12, 4)
		GunPawn.DEAD:
			for q in 3:
				inside(Transform3D(Basis(Vector3.BACK, [0.12, -0.30, 0.24][q]), Vector3(x, y - 0.35 + 0.35 * q, 0.03 + 0.012 * q)), func(): box(-0.72, 0.72, -0.075, 0.075, -0.02, 0.012, DRIFTWOOD.darkened(0.42), ALL & ~BACK))
		GunPawn.PAWNO:
			inside(Transform3D(Basis.IDENTITY, Vector3(x, y, 0)), func():
				box(-0.42, 0.42, -0.58, 0.58, 0.0, 0.05, REAL_GOLD, ALL & ~BACK)
				print_front(-0.36, 0.36, -0.36, 0.36, 0.055, _mine(W.GA_POSTER_A + rng.randi() % 2)))
		GunPawn.LOOGIE:
			# A wagon wheel.
			hoop(Vector3(x, y - 0.4, 0.08), 0.62, 0.045, FRONTIER_DARK, 18, 6)
			for q in 4:
				var a := PI * q / 4.0
				rod(Vector3(x - cos(a) * 0.60, y - 0.4 - sin(a) * 0.60, 0.08), Vector3(x + cos(a) * 0.60, y - 0.4 + sin(a) * 0.60, 0.08), 0.022, FRONTIER_DARK, 5)
			disc(Vector3(x, y - 0.4, 0.02), 0.11, 0.13, FRONTIER_DARK, 10)


## Flowers under a window that isn't there.
func _flower_box(x: float, y: float) -> void:
	box(x - 0.62, x + 0.62, y - 0.24, y, 0.0, 0.26, TRIM_WHITE, ALL & ~BACK)
	for q in 9:
		var p := Vector3(x - 0.54 + 0.135 * q, y + 0.05 + 0.06 * sin(q * 2.1), 0.13 + 0.06 * sin(q * 3.7))
		orb(p, Vector3(0.09, 0.09, 0.08), LEAF_GREEN, 6, 4)
		orb(p + Vector3(0.02, 0.09, 0.04), Vector3(0.055, 0.045, 0.055), _tone(PARTY[q % 4], K.PLASTIC), 6, 4)


# ------------------------------------------------------------------ one in a row of shops

func _shopfront(high: float) -> void:
	_high = high
	var y := clampf(high - 0.75, 2.66, 3.35)
	if _pitched:
		# A roof comes out over the door: the name hangs before its edge.
		y = clampf(high - 0.05, 2.80, 3.60)
		for x: float in [-2.6, 0.0, 2.6]:
			rod(Vector3(x, 2.44, 0.0), Vector3(x, y - 0.36, EAVES), 0.025, DARK_STEEL, 5)
		inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, EAVES)), _name_board.bind(y))
	else:
		_name_board(y)
	detail(true)
	for x: float in [-1.45, 1.45]:
		box(x - 0.36, x + 0.36, 0.95, 1.67, 0.02, 0.05, _t("metal"))
		print_front(x - 0.34, x + 0.34, 0.97, 1.65, 0.052, _mine(W.GA_POSTER_A + rng.randi() % 2) if x < 0.0 else _mine(W.GA_HOURS))
	detail(false)


## The board with the name, its middle at y, and what the chain hangs on it.
func _name_board(y: float) -> void:
	var high := _high
	var c := _chain()
	box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, _first())
	for e: float in [y - 0.48, y + 0.42]:
		box(-3.0, 3.0, e, e + 0.06, 0.0, 0.20, _second() if c not in [GunPawn.COMPENSATOR, GunPawn.PAWNO, GunPawn.DEAD] else _tube_of_light())
	_sign_box(-0.45, y, 3.7, 0.74, 0.16, 0.22, false)
	_sign_box(2.25, y, 0.84, 0.84, 0.16, 0.28, true)
	match c:
		GunPawn.BARE_ARMS:
			for s: float in [-1.0, 1.0]:
				limb(Vector3(s * 3.0, y - 0.46, 0.08), Vector3(s * 3.0, y + 0.46, 0.08), 0.10, 0.10, LODGE, 8)
			if high - y > 0.9:
				inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.5), Vector3(-0.45, y + 0.5, 0.16)), func(): antlers(1.0))
		GunPawn.GRANNY:
			for q in 20:
				_scallop(-2.85 + 0.30 * q, y - 0.46, 0.155, 0.205, LACE if q % 2 == 0 else Color(0.93, 0.70, 0.80, K.CLOTH / 255.0))
		GunPawn.MINT:
			for s: float in [-1.0, 1.0]:
				candy_pole(Vector3(s * 3.0, y - 0.55, 0.12), y + 0.55, 0.09)
		GunPawn.COMPENSATOR:
			_flames(-2.98, -2.36, y - 0.40, 0.76, 0.165)
			_flames(1.44, 1.80, y - 0.40, 0.70, 0.165)
		GunPawn.PRAWN:
			for e: float in [y - 0.45, y + 0.45]:
				rod(Vector3(-3.02, e, 0.18), Vector3(3.02, e, 0.18), 0.055, ROPE, 7)
		GunPawn.DEAD, GunPawn.LOOGIE:
			for q in 11:
				_slime_drip(-2.8 + 0.56 * q + rng.randf_range(-0.2, 0.2), y - 0.40, 0.19, rng.randf_range(0.06, 0.34), rng.randf_range(0.03, 0.05))
		GunPawn.PAWNO:
			for q in 15:
				orb(Vector3(-2.87 + 0.41 * q, y - 0.37, 0.18), Vector3(0.035, 0.035, 0.035), Color(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 6, 4)
	# One across the pavement, for people on foot.
	box(-3.0, -2.94, y - 0.02, y + 0.04, 0.16, 1.05, DARK_STEEL)
	box(-3.01, -2.93, y - 0.78, y - 0.04, 0.26, 1.0, _second())
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * (0.5 + turn)), Vector3(-2.97, y - 0.41, 0.63)), func(): print_front(-0.35, 0.35, -0.35, 0.35, 0.043, _mine(W.GA_FACE)))


func _over_door(d: Dictionary) -> void:
	_face(d.c, _floor, -(d["in"] as Vector2))
	detail(true)
	if d.has("back"):
		soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL)
		print_front(0.75, 1.15, 1.30, 1.70, 0.012, W.of(W.KEEP_OUT))
		detail(false)
		return
	for x: float in [-0.66, 0.66]:
		box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, _t("metal"))
	box(-0.71, 0.71, 2.40, 2.48, 0.0, 0.06, _t("metal"))
	# When they are open, and the neon.
	for s: float in [-1.0, 1.0]:
		var x := s * 1.12
		box(x - 0.29, x + 0.29, 1.20, 1.78, 0.012, 0.045, _t("line"))
		print_front(x - 0.27, x + 0.27, 1.22, 1.76, 0.047, _mine(W.GA_HOURS if s < 0.0 else W.GA_NEON))
	detail(false)


# ------------------------------------------------------------------ in front of it

func _terrace(t: Dictionary, mcf: Dictionary, walls: Array, plan: Dictionary, occ: Dictionary) -> void:
	# Beside the door: the character of the place on a stand, and on the other side what goes with it.
	var door := {}
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if not d.has("back") and (d["in"] as Vector2).dot(mcf.to) < -0.9:
			door = d
			break
	if door.is_empty():
		return
	var out: Vector2 = -(door["in"] as Vector2)
	var along := Vector2(out.y, -out.x)
	var spots := []
	for s: float in [-1.0, 1.0]:
		for far: float in [2.7, 3.6, 4.8, 6.4, 8.2]:
			var p: Vector2 = door.c + along * s * far + out * 0.95
			# With a wall behind it, on level ground, and not in the road.
			var wall := walls.any(func(w): return w.free and (w.out as Vector2).dot(out) > 0.97 and absf((w.mid - p).dot(out)) < 1.25 and absf((w.mid - p).dot(along)) < float(w.seg) * 0.5 - 0.6)
			if wall and not InteriorBuilder._inside_other(occ, p + out * 0.9, mcf.bi) and not _on_road(t, p, 1.6):
				spots.append([p, s])
				break
	for q in spots.size():
		var p: Vector2 = spots[q][0]
		_face(p, _low(t, p, 0.6), out)
		if q == 0:
			_statue()
		else:
			_props(float(spots[q][1]))


func _statue() -> void:
	turned(0.0, 0.0, [Vector2(0.66, -0.4), Vector2(0.66, 0.30), Vector2(0.58, 0.36), Vector2(0.0, 0.36)], 20, _first())
	turned(0.0, 0.0, [Vector2(0.67, 0.14), Vector2(0.67, 0.22)], 20, _second())
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0)), func(): gp_mascot(0.0, 0.0, 2.25))
	bump(-0.6, 0.6, 0.0, 2.4, -0.5, 0.5)


## What else stands at the door, its middle at 0 on the ground.
func _props(_s: float) -> void:
	match _chain():
		GunPawn.BARE_ARMS:
			# A pile of firewood, and the axe in it.
			for row in 3:
				for q in 5 - row:
					rod(Vector3(-0.60 + 0.28 * q + 0.14 * row, 0.13 + 0.235 * row, -0.42), Vector3(-0.60 + 0.28 * q + 0.14 * row, 0.13 + 0.235 * row, 0.42), 0.135, LODGE.darkened(0.12 * ((q + row) % 3)), 8)
			limb(Vector3(0.05, 0.72, 0.1), Vector3(0.62, 1.22, 0.1), 0.022, 0.026, LODGE.lightened(0.15), 6)
			soft(-0.06, 0.12, 0.66, 0.82, 0.07, 0.13, 0.012, STEEL)
			bump(-0.75, 0.75, 0.0, 0.8, -0.42, 0.42)
		GunPawn.GRANNY:
			# Her chair on the porch, the knitting left on it.
			var c := TRIM_WHITE
			for s: float in [-1.0, 1.0]:
				bar([Vector3(s * 0.27, 0.10, -0.46), Vector3(s * 0.27, 0.03, -0.15), Vector3(s * 0.27, 0.03, 0.2), Vector3(s * 0.27, 0.10, 0.46)], 0.022, c, 5)
				rod(Vector3(s * 0.27, 0.04, 0.22), Vector3(s * 0.27, 0.66, 0.26), 0.022, c, 6)
				rod(Vector3(s * 0.25, 0.04, -0.2), Vector3(s * 0.25, 1.20, -0.40), 0.024, c, 6)
				soft(s * 0.27 - 0.045, s * 0.27 + 0.045, 0.64, 0.68, -0.28, 0.34, 0.012, c)
			soft(-0.30, 0.30, 0.38, 0.42, -0.26, 0.30, 0.015, c)
			for q in 6:
				rod(Vector3(-0.17 + 0.068 * q, 0.42, -0.25), Vector3(-0.17 + 0.068 * q, 1.12, -0.38), 0.011, c, 4)
			soft(-0.28, 0.28, 1.10, 1.24, -0.42, -0.37, 0.02, c)
			soft(-0.25, 0.25, 0.42, 0.50, -0.20, 0.26, 0.035, FROCK)
			orb(Vector3(0.04, 0.60, 0.04), Vector3(0.12, 0.12, 0.12), YARN, 10, 6)
			rod(Vector3(-0.10, 0.70, 0.12), Vector3(0.18, 0.54, 0.0), 0.007, St.BRASS, 4)
			bump(-0.3, 0.3, 0.0, 0.7, -0.4, 0.4)
		GunPawn.MINT:
			candy_pole(Vector3(-0.42, -0.4, 0.0), 1.75, 0.085, 0.30)
			candy_pole(Vector3(0.42, -0.4, 0.05), 1.35, 0.075, -0.26)
			for e: Array in [[-0.05, 0.22, 0.22], [0.12, 0.20, -0.22]]:
				peppermint(Vector3(e[0], e[1], e[2]), 0.24, 0.20)
			bump(-0.5, 0.5, 0.0, 1.4, -0.12, 0.12)
		GunPawn.COMPENSATOR:
			# A tire taller than the owner.
			inside(Transform3D(Basis(Vector3.UP, 0.25), Vector3(0, 0.86, 0.0)), func():
				disc(Vector3(0, 0, -0.30), 0.88, 0.60, SOOT, 24)
				for q in 24:
					var a := TAU * q / 24.0
					inside(Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO), func(): box(0.86, 0.94, -0.07, 0.07, -0.28, 0.28, SOOT))
				disc(Vector3(0, 0, 0.29), 0.52, 0.03, SHINY, 20)
				disc(Vector3(0, 0, 0.31), 0.40, 0.03, SOOT, 20)
				for q in 6:
					var a := TAU * q / 6.0
					limb(Vector3(cos(a) * 0.08, sin(a) * 0.08, 0.34), Vector3(cos(a) * 0.46, sin(a) * 0.46, 0.33), 0.055, 0.04, SHINY, 6)
				orb(Vector3(0, 0, 0.34), Vector3(0.13, 0.13, 0.07), SHINY, 10, 5))
			bump(-0.85, 0.85, 0.0, 1.7, -0.3, 0.3)
		GunPawn.PRAWN:
			# An anchor leaning on a lobster trap.
			box(-0.50, 0.50, 0.0, 0.46, -0.32, 0.32, Color(0.80, 0.70, 0.46, K.MESH / 255.0))
			for x: float in [-0.50, 0.0, 0.47]:
				box(x, x + 0.04, 0.0, 0.49, -0.34, 0.34, DRIFTWOOD)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.05, 0.05, 0.62)), func():
				rod(Vector3(0, 0.12, 0), Vector3(0, 1.45, 0), 0.05, WROUGHT, 8)
				hoop(Vector3(0, 1.57, 0), 0.12, 0.03, WROUGHT, 12, 5)
				rod(Vector3(-0.36, 1.26, 0), Vector3(0.36, 1.26, 0), 0.035, WROUGHT, 7)
				bar([Vector3(-0.58, 0.52, 0), Vector3(-0.42, 0.20, 0), Vector3(0, 0.06, 0), Vector3(0.42, 0.20, 0), Vector3(0.58, 0.52, 0)], 0.05, WROUGHT, 7)
				for s: float in [-1.0, 1.0]:
					limb(Vector3(s * 0.58, 0.40, 0), Vector3(s * 0.60, 0.68, 0), 0.10, 0.015, WROUGHT, 6))
			bump(-0.6, 0.6, 0.0, 1.3, -0.32, 0.68)
		GunPawn.DEAD:
			for q in 3:
				var x: float = [-0.72, 0.05, 0.80][q]
				gravestone(x, [0.05, -0.12, 0.10][q], 0.52, [0.95, 1.25, 0.80][q], [0.12, -0.05, 0.16][q])
				orb(Vector3(x, 0.0, 0.62), Vector3(0.28, 0.12, 0.46), DIRT, 10, 5)
			bump(-1.0, 1.1, 0.0, 1.0, -0.25, 0.25)
		GunPawn.PAWNO:
			# A rope for the crowds.
			for x: float in [-0.75, 0.0, 0.75]:
				turned(x, 0.0, [Vector2(0.17, 0.0), Vector2(0.17, 0.03), Vector2(0.03, 0.07), Vector2(0.025, 0.92), Vector2(0.05, 0.96), Vector2(0.0, 1.02)], 12, REAL_GOLD)
			for x: float in [-0.75, 0.0]:
				bar([Vector3(x, 0.88, 0), Vector3(x + 0.18, 0.70, 0), Vector3(x + 0.375, 0.63, 0), Vector3(x + 0.57, 0.70, 0), Vector3(x + 0.75, 0.88, 0)], 0.030, WINE_RED, 7)
			flat(-1.0, 1.0, 0.05, 1.1, 0.02, WINE_RED)
			bump(-0.8, 0.8, 0.0, 0.95, -0.05, 0.05)
		_:
			_spittoon(-0.55, 0.0, 0.30, 0.42)
			barrel(0.30, -0.05, 0.36, 0.95, Color(0.46, 0.29, 0.17, K.PLANKS / 255.0))
			cowboy_hat(Vector3(0.30, 0.97, -0.05), 0.16, HAT_LEATHER)
			bump(-0.05, 0.65, 0.0, 0.95, -0.4, 0.3)


func _roof_things(ring: PackedVector2Array, mcf: Dictionary) -> void:
	var to: Vector2 = mcf.to
	var ext := McFatface.extent(ring, to)
	var side_ := McFatface.right_of(to)
	var length: float = ext[0][1] - ext[0][0]
	var width: float = ext[1][1] - ext[1][0]
	for q in 4:
		var p := to * lerpf(ext[0][0], ext[0][1], [0.16, 0.30, 0.44, 0.22][q]) + side_ * lerpf(ext[1][0], ext[1][1], [0.28, 0.70, 0.36, 0.52][q])
		if not Geometry2D.is_point_in_polygon(p, ring):
			continue
		_face(p, _floor + _high, to)
		if q % 2 == 0:
			soft(-0.95, 0.95, 0.05, 0.95, -0.65, 0.65, 0.03, Color(0.70, 0.70, 0.68, K.STEEL / 255.0))
			turned(0.35, 0.0, [Vector2(0.42, 0.95), Vector2(0.42, 1.03), Vector2(0.0, 1.03)], 14, DARK_STEEL)
		else:
			turned(0.0, 0.0, [Vector2(0.24, 0.0), Vector2(0.24, 0.45), Vector2(0.34, 0.55), Vector2(0.34, 0.72), Vector2(0.0, 0.84)], 12, Color(0.62, 0.65, 0.67, K.GALVANIZED / 255.0))
	# And the big one. It stands near the front, where the roof carries it.
	var k := clampf(minf(length, width) / 11.0, 0.75, 1.9)
	for side__: float in [_roof_x(), 0.5, 0.3, 0.7]:
		var p := to * (float(ext[0][1]) - 3.3 * k) + side_ * lerpf(ext[1][0], ext[1][1], side__)
		var r := 1.9 * k
		if [Vector2.ZERO, Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)].all(func(o): return Geometry2D.is_point_in_polygon(p + o, ring)):
			_face(p, _floor + _high, to)
			_big_one(k, minf(length * 0.8, 13.0))
			return


func _roof_x() -> float:
	return 0.5 if _chain() in [GunPawn.COMPENSATOR, GunPawn.PAWNO] else [0.32, 0.68][rng.randi() % 2]


## What people see from the highway.
func _big_one(k: float, room: float) -> void:
	match _chain():
		GunPawn.GRANNY:
			# Knitting, with what she has at hand.
			var r := 1.75 * k
			var c := Vector3(0, r + 0.1, 0)
			orb(c, Vector3(r, r, r), YARN, 24, 14)
			for q in 14:
				var tilt := Basis(Vector3(sin(q * 1.7), cos(q * 2.3), sin(q * 0.9 + 1.0)).normalized(), q * 0.9)
				var pts := []
				for e in 19:
					var a := TAU * e / 18.0
					pts.append(c + tilt * (Vector3(cos(a), 0.0, sin(a)) * r * sqrt(1.0 - pow(0.12 * (q % 5) - 0.24, 2.0)) + Vector3.UP * r * (0.12 * (q % 5) - 0.24)) * 1.012)
				bar(pts, 0.035 * k, YARN.lightened(0.16 if q % 3 == 0 else -0.04), 5)
			for s: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.UP, s * 0.35 + (PI if s > 0.0 else 0.0)) * Basis(Vector3.BACK, 0.72), c + Vector3(s * 1.9 * k, -0.5 * k, s * 0.3)), long_gun.bind(5.6 * k, 1, GUN_WOODS[1], false, 9))
			bar([Vector3(0, 0.2, r * 0.8), Vector3(0.8 * k, 0.06, r + 0.6), Vector3(0.2 * k, 0.06, r + 1.1), Vector3(-1.2 * k, 0.06, r + 0.9)], 0.05 * k, YARN, 6)
			bump(-r, r, 0.0, r * 2.0, -r, r)
		GunPawn.MINT:
			# Wrapped: a twist of paper at each side.
			var r := 1.55 * k
			var c := Vector3(0, r + 0.55 * k, 0)
			box(-0.9 * k, 0.9 * k, -0.05, 0.75 * k, -0.5 * k, 0.5 * k, COLONIAL)
			peppermint(c, r, 1.1 * k)
			for s: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), c + Vector3(s * r * 0.94, 0, 0)), func():
					turned(0.0, 0.0, [Vector2(0.42 * k, -0.05), Vector2(0.18 * k, 0.22 * k), Vector2(0.95 * k, 1.15 * k), Vector2(0.80 * k, 1.05 * k), Vector2(0.0, 0.30 * k)], 14, Color(0.86, 0.97, 0.92, K.ENAMEL / 255.0), 1.0, 0.6))
			bump(-r, r, 0.0, r * 2.0, -0.6 * k, 0.6 * k)
		GunPawn.COMPENSATOR:
			var l := maxf(room, 6.0)
			var y := l * 0.36
			for x: float in [-1.0, 1.0]:
				for z: float in [-l * 0.33, 1.0]:
					rod(Vector3(x * l * 0.10, 0, z), Vector3(0, y - l * 0.06, z), 0.09 * k, SHINY, 7)
			# Its muzzle looks at whoever drives in.
			inside(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, y, 3.3 * k + 1.7 - l)), revolver.bind(l, SHINY, GUN_WOODS[3], 20))
			bump(-0.5, 0.5, 0.0, y, -l * 0.45, 2.0)
		GunPawn.DEAD:
			gp_mascot(0.0, 0.0, 5.0 * k)
			for q in 10:
				var a := q * 2.4
				inside(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.7), Vector3(sin(a) * 1.5 * k, 0.1, cos(a) * 1.35 * k)), func(): box(-0.22 * k, 0.22 * k, -0.1, 0.9 * k, -0.03, 0.03, COFFIN))
			bump(-1.2 * k, 1.2 * k, 0.0, 4.0 * k, -1.0 * k, 1.0 * k)
		_:
			var y := 0.55 * k
			turned(0.0, 0.0, [Vector2(1.55 * k, -0.05), Vector2(1.55 * k, y - 0.1), Vector2(1.42 * k, y), Vector2(0.0, y)], 24, _first())
			turned(0.0, 0.0, [Vector2(1.57 * k, y * 0.4), Vector2(1.57 * k, y * 0.65)], 24, _tube_of_light())
			inside(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), func(): gp_mascot(0.0, 0.0, 4.6 * k))
			bump(-1.2 * k, 1.2 * k, 0.0, 4.4 * k, -0.9 * k, 0.9 * k)


# ------------------------------------------------------------------ by the road

func _roadside(t: Dictionary, mcf: Dictionary, occ: Dictionary) -> void:
	var p: Vector2 = mcf.sign.at
	if InteriorBuilder._inside_other(occ, p, -1):
		return
	_style = mcf.style
	_face(p, _low(t, p, 0.6), mcf.sign.dir)
	var high: bool = mcf.sign.tall
	var k := 2.3 if high else 1.0
	var foot := 14.5 if high else 2.4
	var w := 2.6 * k
	var d := 0.20 * k
	var c := _chain()
	if high:
		turned(0.0, 0.0, [Vector2(0.55, -0.6), Vector2(0.55, 0.3), Vector2(0.42, 0.32), Vector2(0.30, foot + 0.5)], 14, _first() if c not in [GunPawn.COMPENSATOR, GunPawn.GRANNY] else [TRIM_WHITE, SHINY][int(c == GunPawn.COMPENSATOR)])
		bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4)
	else:
		for s: float in [-1.0, 1.0]:
			var x := s * w * 0.42
			match c:
				GunPawn.BARE_ARMS, GunPawn.PRAWN:
					rod(Vector3(x, -0.6, 0), Vector3(x, foot + 0.1, 0), 0.15, LODGE if c == GunPawn.BARE_ARMS else DRIFTWOOD, 10)
				GunPawn.MINT:
					candy_pole(Vector3(x, -0.6, 0), foot + 0.1, 0.13)
				GunPawn.DEAD:
					post(Vector3(x - 0.18 * s, -0.6, 0), Vector2(0.13, 0.13), Vector3(x, foot + 0.1, 0), Vector2(0.10, 0.10), COFFIN)
				_:
					box(x - 0.12, x + 0.12, -0.6, foot + 0.1, -0.12, 0.12, [LODGE, TRIM_WHITE, MINTY, SHINY, DRIFTWOOD, COFFIN, MARQUEE, FRONTIER_DARK][c], SIDES)
		bump(-w * 0.42 - 0.13, w * 0.42 + 0.13, 0.0, foot, -0.13, 0.13)
	var y := foot
	if not high:
		# Letters to change. Nobody has checked the spelling.
		box(-w * 0.5, w * 0.5, y - 0.35, y + 1.15, -d * 0.6, d * 0.6, DARK_STEEL)
		_prints(w * 0.5 - 0.06, y - 0.28, y + 1.09, d * 0.6 + 0.004, [_mine(W.GA_BOARD)])
		bump(-w * 0.5, w * 0.5, y - 0.35, y + 1.15, -d * 0.6, d * 0.6)
		y += 1.22
	var n := w * 1.3
	box(-n * 0.5, n * 0.5, y, y + n * 0.24, -d, d, _second())
	_prints(n * 0.485, y + n * 0.023, y + n * 0.217, d + 0.004, [_mine(W.GA_NAME_A), _mine(W.GA_NAME_B), _mine(W.GA_NAME_C)])
	if c in [GunPawn.DEAD, GunPawn.LOOGIE]:
		for turn in 2:
			inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO), func():
				for q in 6:
					_slime_drip(lerpf(-n * 0.46, n * 0.46, q / 5.0) + rng.randf_range(-0.1, 0.1) * k, y + 0.03, d * 0.92, rng.randf_range(0.08, 0.35) * k, rng.randf_range(0.03, 0.05) * k))
	y += n * 0.24 + 0.04 * k
	match c:
		GunPawn.BARE_ARMS, GunPawn.GRANNY, GunPawn.PRAWN:
			# Under a small roof of its own; the prawn has a porthole.
			if c == GunPawn.PRAWN:
				inside(Transform3D(Basis.IDENTITY, Vector3(0, y + w * 0.52, 0)), func():
					disc(Vector3(0, 0, -d), w * 0.56, d * 2.0, St.BRASS, 28)
					for turn in 2:
						inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO), func(): disc(Vector3(0, 0, d * 0.9), w * 0.48, d * 0.2, LAGOON, 28)))
				_prints(w * 0.36, y + w * 0.16, y + w * 0.88, d * 1.1 + 0.01, [_mine(W.GA_FACE)])
			else:
				box(-w * 0.5, w * 0.5, y, y + w, -d, d, _first())
				_prints(w * 0.47, y + w * 0.03, y + w * 0.97, d + 0.01, [_mine(W.GA_FACE)])
				for s: float in [-1.0, 1.0]:
					inside(Transform3D(Basis(Vector3.BACK, -s * 0.62), Vector3(0, y + w * 1.42, 0)), func(): box(minf(0.0, s * w * 0.80), maxf(0.0, s * w * 0.80), -0.06 * k, 0.05 * k, -d * 2.2, d * 2.2, LODGE_ROOF if c == GunPawn.BARE_ARMS else COTTAGE_ROOF))
		GunPawn.MINT:
			for turn in 2:
				inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3(0, y + w * 0.52, 0)), func(): disc(Vector3(0, 0, 0), w * 0.55, d * 0.9, CANDY_RED if turn == 0 else CANDY_WHITE, 30))
			_prints(w * 0.40, y + w * 0.12, y + w * 0.92, d * 0.9 + 0.01, [_mine(W.GA_FACE)])
			for s: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * w * 0.53, y + w * 0.52, 0)), func(): turned(0.0, 0.0, [Vector2(0.10 * k, 0.0), Vector2(0.44 * k, 0.55 * k), Vector2(0.0, 0.15 * k)], 12, Color(0.86, 0.97, 0.92, K.ENAMEL / 255.0), 1.0, 0.45))
		GunPawn.COMPENSATOR:
			box(-w * 0.5, w * 0.5, y, y + w, -d, d, SHINY)
			_prints(w * 0.47, y + w * 0.03, y + w * 0.97, d + 0.01, [_mine(W.GA_NEON)])
			inside(Transform3D(Basis.IDENTITY, Vector3(-w * 0.85, y + w + 0.52 * k, 0)), revolver.bind(w * 1.8, SHINY, GUN_WOODS[3], 12))
		GunPawn.DEAD:
			# A grave for a giant.
			inside(Transform3D(Basis(Vector3.BACK, 0.06), Vector3(0, y, 0)), func():
				box(-w * 0.5, w * 0.5, -0.05, w * 0.62, -d, d, GRAVE)
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, w * 0.62, -d)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.5, d * 2.0), Vector2(0.0, d * 2.0)], 26, GRAVE))
				_prints(w * 0.40, w * 0.12, w * 0.92, d + 0.01, [_mine(W.GA_FACE)]))
		GunPawn.PAWNO:
			box(-w * 0.5, w * 0.5, y, y + w, -d, d, MARQUEE)
			_prints(w * 0.46, y + w * 0.04, y + w * 0.96, d + 0.01, [_mine(W.GA_NEON)])
			for turn in 2:
				inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO), func():
					for q in 28:
						var u := q / 7.0
						var e: Vector2 = [Vector2(u, 0), Vector2(1, u - 1.0), Vector2(3.0 - u, 1), Vector2(0, 4.0 - u)][int(u)]
						orb(Vector3((e.x - 0.5) * w * 0.97, y + w * (0.015 + 0.97 * e.y), d + 0.02), Vector3.ONE * 0.04 * k, Color(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 6, 4))
			# An arrow that says where, in case anybody asks.
			var tip := Vector3(0, y + w + 0.12 * k, 0)
			box(-w * 0.5, w * 0.34, y + w + 0.14 * k, y + w + 0.40 * k, -d * 0.6, d * 0.6, HOT_PINK)
			for f: float in [-1.0, 1.0]:
				quad(tip + Vector3(w * 0.34, -0.12 * k, f * d * 0.6), tip + Vector3(w * 0.34, 0.42 * k, f * d * 0.6), tip + Vector3(w * 0.60, 0.15 * k, f * d * 0.6), tip + Vector3(w * 0.60, 0.15 * k, f * d * 0.6), Vector3(0, 0, f), HOT_PINK, Vector2.ZERO, Vector2(0, 1), Vector2(1, 0.5), Vector2(1, 0.5))
		_:
			box(-w * 0.5, w * 0.5, y, y + w, -d, d, FRONTIER)
			_prints(w * 0.45, y + w * 0.05, y + w * 0.95, d + 0.01, [_mine(W.GA_FACE)])
			cowboy_hat(Vector3(0, y + w + 0.02, 0), w * 0.27, HAT_LEATHER)


## The same prints on the front and the back of a sign, side by side from -x to x.
func _prints(x: float, y0: float, y1: float, z: float, prints: Array) -> void:
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO), func():
			for q in prints.size():
				print_front(lerpf(-x, x, float(q) / prints.size()), lerpf(-x, x, float(q + 1) / prints.size()), y0, y1, z, prints[q]))
