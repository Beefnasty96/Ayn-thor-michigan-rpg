class_name TacoExterior
extends ClownExterior
## The outside of a Taco Shell: a mission with a tarp where the roof tiles were and a taco where a bell
## would hang, a shack of old iron, a striped stand with a giant taco on top, or a cheap dark box. The
## signs hang crooked and somebody has taped the menu. What isn't a Taco Shell goes on to ClownExterior.

enum { MISSION, SHACK, STAND, CHEAP_BOX }

const ADOBE := Color(0.87, 0.74, 0.55, K.PAINT / 255.0)
const ROOF_TILE := Color(0.62, 0.29, 0.18, K.RIBBED / 255.0)
const TARP := Color(0.20, 0.42, 0.72, K.CLOTH / 255.0)
const TIRE := Color(0.13, 0.13, 0.13, K.PEBBLED / 255.0)

static var SERAPE := K.of(K.TS_SERAPE, WHITE)
static var PATCHES := K.of(K.TS_PATCH, WHITE)
static var TILES := K.of(K.TS_TILE, WHITE)


func _is_shell() -> bool:
	return brand == McFatface.TACO


func _store(t: Dictionary, mcf: Dictionary, plan: Dictionary, occ: Dictionary) -> void:
	super(t, mcf, plan, occ)
	if not _is_shell() or mcf.to == Vector2.ZERO or mcf.tall:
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
		if _style == STAND:
			_roof_taco(clampf(room * 0.55, 1.2, 2.6))
		elif _style == SHACK:
			_roof_junk(clampf(room - 0.4, 0.8, 3.0))
		return


## Held up by scaffolding, more or less upright.
func _roof_taco(r: float) -> void:
	for x: float in [-r * 0.55, r * 0.55]:
		for z: float in [-0.5, 0.5]:
			rod(Vector3(x, 0.0, z), Vector3(x, 0.95, z * 0.6), 0.05, GREASY, 6)
	for z: float in [-0.5, 0.5]:
		rod(Vector3(-r * 0.55, 0.05, z), Vector3(r * 0.55, 0.92, z * 0.6), 0.03, GREASY, 5)
	box(-r * 0.7, r * 0.7, 0.88, 0.96, -0.42, 0.42, PALLET)
	inside(Transform3D(Basis(Vector3.BACK, -0.09), Vector3(0.0, 0.98, 0.0)), func(): taco(r, true, 18))
	rod(Vector3(r * 0.7, 0.98 + r * 0.6, -0.1), Vector3(r * 1.35, 0.0, -0.7), 0.04, PALLET, 5)


## Tires, so that the roof stays where it is.
func _roof_junk(r: float) -> void:
	for q in 6:
		var a := 2.4 * q + 0.5
		var p := Vector2(cos(a), sin(a)) * r * sqrt((q + 0.5) / 6.0)
		turned(p.x, p.y, [Vector2(0.17, 0.02), Vector2(0.31, 0.0), Vector2(0.34, 0.10), Vector2(0.31, 0.20), Vector2(0.17, 0.18), Vector2(0.17, 0.02)], 14, TIRE)
	inside(Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.2, 0.0, 0.1)), func():
		box(-1.1, 1.1, 0.01, 0.05, -0.8, 0.8, PATCHES))


# ------------------------------------------------------------------ the roof's edge

func _roof_edge(ring: PackedVector2Array, area: float, walls: Array, high: float, tall: bool) -> void:
	if not _is_shell():
		super(ring, area, walls, high, tall)
		return
	match _style if not tall else STAND:
		MISSION:
			_sweep(ring, area, walls, [Vector2(0.0, high - 0.62), Vector2(0.14, high - 0.62), Vector2(0.14, high + 0.35), Vector2(-0.22, high + 0.35), Vector2(-0.22, high)], ADOBE)
			_sweep(ring, area, walls, [Vector2(0.0, 2.92), Vector2(0.95, 2.86)], PALLET.darkened(0.3))
			_sweep(ring, area, walls, [Vector2(0.95, 2.86), Vector2(0.97, 3.00)], Color(0.40, 0.24, 0.15, K.OLD_WOOD / 255.0))
			_sweep(ring, area, walls, [Vector2(0.97, 2.98), Vector2(0.02, 3.62)], ROOF_TILE)
			_beams(walls, high - 0.95)
			_patched_roof(walls, Vector2(0.97, 2.98), Vector2(0.02, 3.62))
		SHACK:
			_sweep(ring, area, walls, [Vector2(0.02, 3.42), Vector2(0.10, 3.42), Vector2(0.10, high + 0.42), Vector2(-0.12, high + 0.42), Vector2(-0.12, high)], PATCHES)
			_sweep(ring, area, walls, [Vector2(1.12, 2.62), Vector2(0.02, 3.10)], PATCHES)
			_sweep(ring, area, walls, [Vector2(0.02, 3.06), Vector2(1.12, 2.58), Vector2(1.12, 2.62)], GREASY)
			_loose_iron(walls, high)
		STAND:
			var y0 := 2.92 if tall else high - 0.95
			var y1 := 3.64 if tall else high + 0.35
			_sweep(ring, area, walls, [Vector2(0.0, y0), Vector2(0.10, y0), Vector2(0.10, y1), Vector2(-0.2 if not tall else 0.0, y1)], SERAPE)
			for y: float in [y0 - 0.02, y1 - 0.06]:
				_sweep(ring, area, walls, [Vector2(0.0, y), Vector2(0.14, y), Vector2(0.14, y + 0.09), Vector2(0.0, y + 0.09)], LIME)
			if not tall:
				_sweep(ring, area, walls, [Vector2(-0.2, y1), Vector2(-0.2, high)], MASA)
				_sweep(ring, area, walls, [Vector2(1.05, 2.60), Vector2(1.05, 2.80), Vector2(0.02, 3.22)], SERAPE)
				_sweep(ring, area, walls, [Vector2(0.02, 3.20), Vector2(1.05, 2.78)], MASA)
		_:
			_sweep(ring, area, walls, [Vector2(0.06, 3.55), Vector2(0.06, high + 0.40), Vector2(-0.2, high + 0.40), Vector2(-0.2, high)], Color(0.22, 0.20, 0.19, K.STEEL / 255.0))
			_sweep(ring, area, walls, [Vector2(0.0, 3.55), Vector2(0.06, 3.55)], BLACK)
			_sweep(ring, area, walls, [Vector2(0.075, high + 0.18), Vector2(0.075, high + 0.26)], LIME)
			_canopy(ring, area, walls, 2.82, 1.10, Color(0.26, 0.24, 0.22, K.STEEL / 255.0), LIME)


## Round beam ends in the plaster; some are gone.
func _beams(walls: Array, y: float) -> void:
	detail(true)
	for w: Dictionary in walls:
		if not w.free or float(w.seg) < 1.5:
			continue
		var n := int(float(w.seg) / 0.95)
		_face(w.a, _floor, w.out)
		var way := 1.0 if (Vector2(w.out.y, -w.out.x)).dot((w.b as Vector2) - (w.a as Vector2)) > 0.0 else -1.0
		for k in n:
			if rng.randf() < 0.78:
				var x: float = way * float(w.seg) * (k + 0.5) / n
				rod(Vector3(x, y, -0.05), Vector3(x, y, rng.randf_range(0.18, 0.34)), 0.075, PALLET.darkened(0.25), 7)
	detail(false)


## Something laid on a slope given by its lower and upper edge as [meters out, height].
func _on_slope(lo: Vector2, hi: Vector2, x0: float, x1: float, t0: float, t1: float, thick: float, col: Color, turn := 0.0) -> void:
	var up := Vector3(0.0, hi.y - lo.y, hi.x - lo.x)
	var l := up.length()
	up /= l
	var mid := Vector3((x0 + x1) * 0.5, lo.y, lo.x) + up * l * (t0 + t1) * 0.5
	var b := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)) * Basis(Vector3.BACK, turn)
	inside(Transform3D(b, mid), func(): box((x0 - x1) * 0.5, (x1 - x0) * 0.5, -l * (t1 - t0) * 0.5, l * (t1 - t0) * 0.5, 0.0, thick, col, ALL & ~BACK))


## A tarp, planks, a sheet of iron: where it rained in.
func _patched_roof(walls: Array, lo: Vector2, hi: Vector2) -> void:
	for w: Dictionary in walls:
		var long: float = w.seg
		if not w.free or long < 2.6:
			continue
		_face(w.mid, _floor, w.out)
		var n := clampi(int(long / 5.0), 1, 4)
		for k in n:
			if rng.randf() < 0.25:
				continue
			var x := -long * 0.5 + long * (k + rng.randf_range(0.3, 0.7)) / n
			var half := minf(rng.randf_range(0.5, 1.1), long * 0.5 - absf(x) - 0.1)
			if half < 0.3:
				continue
			match rng.randi() % 3:
				0:
					_on_slope(lo, hi, x - half, x + half, 0.04, 0.96, 0.035, TARP, 0.03)
					detail(true)
					for s: float in [-0.7, 0.7]:
						_on_slope(lo, hi, x + half * s - 0.10, x + half * s + 0.10, 0.10, 0.28, 0.13, Color(0.56, 0.32, 0.25, K.PAINT / 255.0))
					detail(false)
				1: _on_slope(lo, hi, x - half * 0.8, x + half * 0.8, 0.10, 0.85, 0.045, PATCHES, -0.05)
				_:
					for q in 3:
						_on_slope(lo, hi, x - half, x + half, 0.14 + 0.25 * q, 0.30 + 0.25 * q, 0.05, PALLET, rng.randf_range(-0.05, 0.05))


## Sheets that came off at one corner.
func _loose_iron(walls: Array, high: float) -> void:
	for w: Dictionary in walls:
		var long: float = w.seg
		if not w.free or long < 2.6:
			continue
		_face(w.mid, _floor, w.out)
		for k in clampi(int(long / 3.4), 1, 6):
			var x := rng.randf_range(-long * 0.5 + 0.7, long * 0.5 - 0.7)
			var y := rng.randf_range(3.62, high - 0.05)
			var c: Color = [PATCHES, Color(0.44, 0.60, 0.20, K.RIBBED / 255.0), PALLET][rng.randi() % 3]
			inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.16, 0.16)), Vector3(x, y, 0.105)), func(): box(-0.55, 0.55, -0.36, 0.36, 0.0, 0.03, c, ALL & ~BACK))
		# What the awning rests on.
		for x: float in [-long * 0.5 + 0.25, long * 0.5 - 0.25]:
			rod(Vector3(x, 2.05, 0.02), Vector3(x, 2.68, 0.98), 0.035, PALLET, 5)


# ------------------------------------------------------------------ signs

## The name on a box, hung a little off. turn: how much.
func _shell_name(x: float, y: float, w: float, z: float, turn := 0.0) -> void:
	inside(Transform3D(Basis(Vector3.BACK, turn), Vector3(x, y, 0.0)), func():
		box(-w * 0.5 - 0.05, w * 0.5 + 0.05, -w * 0.1 - 0.05, w * 0.1 + 0.05, z - 0.4, z + 0.12, CHAR, ALL & ~BACK)
		name_sign(-w * 0.5, w * 0.5, -w * 0.1, w * 0.1, z + 0.124))


func _face_box(x: float, y: float, w: float, z: float, turn := 0.0) -> void:
	inside(Transform3D(Basis(Vector3.BACK, turn), Vector3(x, y, 0.0)), func():
		box(-w * 0.5 - 0.05, w * 0.5 + 0.05, -w * 0.5 - 0.05, w * 0.5 + 0.05, z - 0.2, z + 0.12, CORN, ALL & ~BACK)
		print_front(-w * 0.5, w * 0.5, -w * 0.5, w * 0.5, z + 0.124, print_of(K.TS_FACE)))


func _signs(mcf: Dictionary, walls: Array, high: float, plan: Dictionary) -> void:
	if not _is_shell():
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
			_shell_name(0.0, 3.28, minf(width, 3.0), 0.10, 0.02)
			continue
		var off := rng.randf_range(0.015, 0.045) * (1.0 if rng.randf() < 0.5 else -1.0)
		if side != 0 or long < 5.0:
			_shell_name(0.0, [high - 0.14, 4.18, high - 0.30, 4.14][_style], minf(width, 4.0), [0.15, 0.12, 0.12, 0.08][_style], off)
			continue
		match _style:
			MISSION:
				_gable(high)
				_shell_name(0.0, high - 0.24, minf(width, 4.2), 0.34, off)
			SHACK:
				# On a board, propped up from behind. One corner has let go.
				box(-width * 0.5 - 0.3, width * 0.5 + 0.3, high - 0.30, high + width * 0.2 + 0.25, 0.02, 0.10, PATCHES)
				_shell_name(0.0, high + width * 0.1 - 0.03, width, 0.12, off * 1.7)
				for x: float in [-width * 0.4, width * 0.4]:
					rod(Vector3(x, high + 0.7, 0.0), Vector3(x, high - 0.1, -1.0), 0.05, PALLET, 5)
			STAND:
				_shell_name(-0.65, high - 0.30, minf(width, long - 2.4), 0.14, off)
				_face_box(minf(width, long - 2.4) * 0.5 + 0.2, high - 0.10, 1.25, 0.18, -0.08)
			_:
				# A green fin at one corner, and news.
				var x := (long * 0.5 - 1.2) * (1.0 if int(mcf.seed) / 8 % 2 == 0 else -1.0)
				box(x - 0.95, x + 0.95, 2.98, high + 1.6, -0.25, 0.30, LIME)
				_face_box(x, high + 0.55, 1.45, 0.30)
				var room := long - 2.3
				width = minf(width, room - 0.3)
				_shell_name(-1.12 if x > 0.0 else 1.12, 4.18, width, 0.08, off * 0.5)


## The front of a mission in steps, with a taco in the arch for the bell.
func _gable(high: float) -> void:
	var z := 0.24
	box(-2.6, 2.6, high - 0.62, high + 0.85, -0.22, z, ADOBE)
	box(-1.75, 1.75, high + 0.85, high + 1.45, -0.22, z, ADOBE)
	for x: float in [-0.98, 0.78]:
		box(x, x + 0.20, high + 1.45, high + 2.45, -0.22, z, ADOBE)
	# The arch.
	for q in 10:
		var a0 := PI * q / 10.0
		var a1 := PI * (q + 1) / 10.0
		for f: float in [z, -0.22]:
			var way := 1.0 if f > 0.0 else -1.0
			quad(Vector3(cos(a0) * 0.78, high + 2.45 + sin(a0) * 0.6, f), Vector3(cos(a1) * 0.78, high + 2.45 + sin(a1) * 0.6, f), Vector3(cos(a1) * 0.98, high + 2.45 + sin(a1) * 0.80, f), Vector3(cos(a0) * 0.98, high + 2.45 + sin(a0) * 0.80, f),
				Vector3(0, 0, way), ADOBE, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))
		for r: Array in [[0.98, 0.80, 1.0], [0.78, 0.60, -1.0]]:
			var p := Vector3(cos(a0) * r[0], high + 2.45 + sin(a0) * r[1], z)
			var o := Vector3(cos(a1) * r[0], high + 2.45 + sin(a1) * r[1], z)
			var back := Vector3(0, 0, -z - 0.22)
			quad(p, o, o + back, p + back, Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0.0) * float(r[2]), ADOBE, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.4), Vector2(0, 0.4))
	rod(Vector3(0, high + 3.05, 0), Vector3(0, high + 2.62, 0), 0.03, DARK_STEEL, 6)
	inside(Transform3D(Basis(Vector3.BACK, 0.22), Vector3(0.10, high + 1.98, 0.0)), func(): taco(0.58, true, 12))
	# Steps, and coping on them, less one.
	for e: Array in [[-2.68, -1.70, 0.85], [1.70, 2.68, 0.85], [-1.82, -0.98, 1.45]]:
		box(e[0], e[1], high + float(e[2]), high + float(e[2]) + 0.09, -0.28, z + 0.06, Color(0.62, 0.29, 0.18, K.PLASTIC / 255.0))
	detail(true)
	for e: Array in [[-2.1, 0.35, 0.5], [1.95, 0.55, -0.4], [1.2, 1.2, 0.9]]:
		# Plaster that fell off.
		inside(Transform3D(Basis(Vector3.BACK, e[2]), Vector3(e[0], high + float(e[1]), z)), func(): box(-0.26, 0.26, -0.13, 0.13, 0.0, 0.004, Color(0.60, 0.34, 0.25, K.PAINT / 255.0), FRONT))
	detail(false)


func _shopfront(high: float) -> void:
	if not _is_shell():
		super(high)
		return
	var y := clampf(high - 0.75, 2.62, 3.35)
	box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, SERAPE, ALL & ~BACK)
	box(-3.0, 3.0, y - 0.50, y - 0.42, 0.0, 0.22, LIME, ALL & ~BACK)
	_shell_name(-0.45, y, 3.5, 0.10, -0.018)
	_face_box(2.30, y, 0.72, 0.12, 0.07)
	detail(true)
	for x: float in [-1.45, 1.45]:
		box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, _t("metal"))
		print_front(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, print_of(K.TS_POSTER_A + rng.randi() % 3))
	detail(false)


func _over_door(d: Dictionary) -> void:
	if not _is_shell() or d.has("back"):
		super(d)
		return
	_face(d.c, _floor, -(d["in"] as Vector2))
	detail(true)
	for x: float in [-0.66, 0.66]:
		box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, _t("metal"))
	box(-0.72, 0.72, 2.40, 2.50, 0.0, 0.08, LIME)
	for _q in 7:
		var x := rng.randf_range(-1.5, 1.5)
		var z := rng.randf_range(0.3, 1.7)
		_packet(x, _under(d, x, z) + 0.02, z, 0.045)
	detail(false)


# ------------------------------------------------------------------ around the building

## You order from him. He mumbles back.
func _speaker() -> void:
	if not _is_shell():
		super()
		return
	inside(Transform3D(Basis(Vector3.BACK, 0.07), Vector3.ZERO), func():
		box(-0.05, 0.05, -0.2, 0.92, -0.05, 0.05, GREASY, SIDES)
		inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.90, 0)), func(): taco(0.36, true, 12))
		detail(true)
		tape(0.0, 0.60, 0.052, 0.18, 0.4)
		tape(0.0, 0.52, 0.052, 0.18, -0.3)
		detail(false))
	bump(-0.36, 0.36, 0.0, 1.35, -0.15, 0.2)


func _statue() -> void:
	if not _is_shell():
		super()
		return
	var keep := [_w, _h, _dp]
	match rng.randi() % 3:
		0:
			turned(0.0, 0.0, [Vector2(0.62, -0.3), Vector2(0.62, 0.38), Vector2(0.0, 0.42)], 18, TILES)
			inside(Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0, 0.40, 0)), func(): mascot(0.0, 0.0, 2.0))
			bump(-0.5, 0.5, 0.0, 2.3, -0.5, 0.5)
		1:
			_w = 1.36
			_h = 1.45
			_dp = 0.76
			inside(Transform3D(Basis(Vector3.UP, -0.15), Vector3(-0.68, 0.0, -0.38)), func(): _ts_ride())
			bump(-0.68, 0.68, 0.0, 1.45, -0.4, 0.4)
		_:
			# The dumpster, with a view.
			box(-0.95, 0.95, 0.10, 1.15, -0.55, 0.45, Color(0.30, 0.42, 0.20, K.CHIPPED / 255.0), ALL & ~TOP)
			for x: float in [-0.8, -0.3, 0.3, 0.8]:
				box(x - 0.04, x + 0.04, 0.12, 1.12, 0.45, 0.50, Color(0.24, 0.34, 0.16, K.CHIPPED / 255.0))
			box(-0.98, 0.98, 1.10, 1.16, -0.58, 0.48, DARK_STEEL, SIDES)
			_litter(0.0, 1.05, -0.05, 0.88, 0.45, 0.55, 14)
			print_front(-0.24, 0.24, 0.42, 0.90, 0.455, print_of(K.TS_THANKS))
			inside(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 1.14, -0.56)), func(): box(-0.97, 0.97, 0.0, 0.95, -0.03, 0.0, BLACK))
			for x: float in [-0.85, 0.85]:
				_ball(Vector3(x, 0.06, 0.30), 0.09, BLACK)
			bump(-0.95, 0.95, 0.0, 1.6, -0.55, 0.45)
	_w = keep[0]
	_h = keep[1]
	_dp = keep[2]


## A cable spool with half a parasol.
func _parasol_table() -> void:
	if not _is_shell():
		super()
		return
	turned(0.0, 0.0, [Vector2(0.52, -0.1), Vector2(0.52, 0.05), Vector2(0.22, 0.05), Vector2(0.22, 0.68), Vector2(0.55, 0.68), Vector2(0.55, 0.74), Vector2(0.0, 0.74)], 16, PALLET)
	for q in 3:
		var a := PI * 0.25 + PI * 0.66 * q
		var p := Vector2(cos(a), sin(a)) * 0.95
		var c := Color(SAUCES[(q + rng.randi() % 2) % 4], K.PLASTIC / 255.0)
		inside(Transform3D(Basis(Vector3.UP, a), Vector3(p.x, 0, p.y)), func():
			box(-0.18, 0.18, -0.1, 0.40, -0.18, 0.18, c)
			box(-0.19, 0.19, 0.34, 0.41, -0.19, 0.19, c.darkened(0.15)))
	inside(Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, 0.72, 0)), func():
		rod(Vector3(0, 0, 0), Vector3(0, 1.62, 0), 0.025, WHITE, 6)
		for q in 8:
			if q in [2, 5]:
				continue
			var a0 := TAU * q / 8.0
			var a1 := TAU * (q + 1) / 8.0
			var p0 := Vector3(cos(a0) * 1.2, 1.32, sin(a0) * 1.2)
			var p1 := Vector3(cos(a1) * 1.2, 1.32, sin(a1) * 1.2)
			quad(p0, p1, Vector3(0, 1.74, 0), Vector3(0, 1.74, 0), Vector3(cos((a0 + a1) * 0.5), 3.0, sin((a0 + a1) * 0.5)).normalized(), SERAPE if q % 2 else Color(LIME, K.CLOTH / 255.0), Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1.2), Vector2(0.5, 1.2)))
	detail(true)
	for _q in 5:
		_packet(rng.randf_range(-0.35, 0.35), 0.745, rng.randf_range(-0.35, 0.35), 0.04)
	if rng.randf() < 0.6:
		_tray(0.12, 0.745, 0.12, rng.randf() * TAU)
	detail(false)
	bump(-0.55, 0.55, 0.0, 0.74, -0.55, 0.55)


# ------------------------------------------------------------------ by the road

func _roadside(t: Dictionary, mcf: Dictionary, occ: Dictionary) -> void:
	if not _is_shell():
		super(t, mcf, occ)
		return
	var p: Vector2 = mcf.sign.at
	if InteriorBuilder._inside_other(occ, p, -1):
		return
	var style: int = mcf.style
	var high: bool = mcf.sign.tall
	_face(p, _low(t, p, 0.6), mcf.sign.dir)
	var k := 2.3 if high else 1.0
	var foot := 14.5 if high else (0.5 if style == CHEAP_BOX else 2.5)
	var w := 2.6 * k
	var d := 0.20 * k
	if high:
		turned(0.0, 0.0, [Vector2(0.60, -0.6), Vector2(0.60, 0.3), Vector2(0.40, 0.32), Vector2(0.32, foot + 0.4)], 14, [ADOBE, GREASY, LIME, CHAR][style])
		# Mended, high up.
		for y: float in [5.0, 9.2]:
			turned(0.0, 0.0, [Vector2(0.42, y), Vector2(0.42, y + 0.9)], 14, TAPE if y < 6.0 else PATCHES)
		bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4)
	elif style == CHEAP_BOX:
		box(-w * 0.5, w * 0.5, -0.6, foot, -0.3, 0.3, Color(0.44, 0.42, 0.40, K.HAMMERED / 255.0))
		bump(-w * 0.5, w * 0.5, 0.0, foot, -0.3, 0.3)
	else:
		for x: float in [-w * 0.36, w * 0.36]:
			box(x - 0.12, x + 0.12, -0.6, foot + 0.05, -0.12, 0.12, [ADOBE, PALLET, SERAPE][style], SIDES)
			bump(x - 0.13, x + 0.13, 0.0, foot, -0.13, 0.13)
		rod(Vector3(w * 0.36, foot * 0.8, 0.1), Vector3(w * 0.36 + 0.2, -0.2, 1.1), 0.05, PALLET, 5)
	var lean := (0.02 if high else 0.035) * (1.0 if int(mcf.seed) / 16 % 2 == 0 else -1.0)
	var over := Transform3D(Basis(Vector3.BACK, lean), Vector3(0, foot, 0))
	inside(over, func():
		var y0 := 0.0
		if not high:
			box(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6, CHAR)
			_both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.04, d * 0.6 + 0.004, [K.TS_BOARD])
			y0 += 1.16
		var name_w := w * 1.3
		box(-name_w * 0.5, name_w * 0.5, y0, y0 + name_w * 0.23, -d, d, CHAR)
		_both(name_w * 0.485, y0 + name_w * 0.018, y0 + name_w * 0.212, d + 0.004, [K.TS_NAME_A, K.TS_NAME_B])
		y0 += name_w * 0.23
		if style in [MISSION, STAND]:
			# The taco himself, looking up and down the road.
			for x: float in [-w * 0.12, w * 0.12]:
				rod(Vector3(x, y0 - 0.05, 0), Vector3(x, y0 + 0.25 * k, 0), 0.05 * k, GREASY, 6)
			inside(Transform3D(Basis(Vector3.BACK, 0.07), Vector3(0, y0 + 0.2 * k, 0)), func():
				taco(w * 0.44, true, 16)
				inside(Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * w * 0.44), Vector3.ZERO), func(): _taco_face()))
			return
		# On a square that hangs from what is left of its frame.
		var r := w * 0.44
		inside(Transform3D(Basis(Vector3.BACK, -lean * 3.0), Vector3(0, y0 + r + 0.10 * k, 0)), func():
			box(-r - 0.07 * k, r + 0.07 * k, -r - 0.07 * k, r + 0.07 * k, -d * 0.7, d * 0.7, CORN)
			_both(r, -r, r, d * 0.7 + 0.006, [K.TS_FACE]))
		for x: float in [-r, r]:
			rod(Vector3(x, y0 - 0.05, 0), Vector3(x, y0 + 0.5 * k, 0), 0.04 * k, GREASY, 5))
	bump(-w * 0.5, w * 0.5, foot, foot + 1.1 * k, -d, d)
