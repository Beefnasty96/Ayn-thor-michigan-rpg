class_name GearMaker
extends MilitaryMaker
## Models of all that is in Gear: how a thing looks packed (_g_... draws it standing at the origin with its front towards z; ItemMaker calls
## them for loose things), and set up as a piece of furniture (_cg_..., designs of FurnitureGear). Racks, heaps and the shelves of the army
## show the same models, each a thing of its own.

const CIVIL := [Color(0.80, 0.27, 0.13), Color(0.14, 0.34, 0.56), Color(0.16, 0.38, 0.27), Color(0.13, 0.46, 0.50), Color(0.82, 0.60, 0.16), Color(0.25, 0.27, 0.30), Color(0.50, 0.14, 0.19), Color(0.40, 0.29, 0.52)]
const COYOTE := Color(0.48, 0.38, 0.26, K.CLOTH / 255.0)
const CANVAS := Color(0.44, 0.43, 0.29, K.CLOTH / 255.0)
const FLAX := Color(0.84, 0.78, 0.63, K.CLOTH / 255.0)
const RAWHIDE := Color(0.42, 0.26, 0.15, K.LEATHER / 255.0)
const WEB := Color(0.13, 0.13, 0.14, K.CLOTH / 255.0)
const GUM := Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0)
const ALU := Color(0.72, 0.73, 0.74, K.BRUSHED / 255.0)
const BLADE := Color(0.66, 0.67, 0.69, K.BRUSHED / 255.0)
const DARK_BLADE := Color(0.17, 0.17, 0.18, K.STEEL / 255.0)
const TAN_FOAM := Color(0.60, 0.53, 0.38, K.PLASTIC / 255.0)
const REEL_GREEN := Color(0.15, 0.32, 0.20, K.ENAMEL / 255.0)
const ORANGE := Color(0.95, 0.40, 0.08, K.CLOTH / 255.0)


# ------------------------------------------------------------------ colors

func _civil(v: int, skin := K.CLOTH) -> Color:
	return Color(CIVIL[posmod(v, CIVIL.size())], skin / 255.0)


## What army things come in: olive, sand, camouflage, coyote brown.
func _army(v: int) -> Color:
	return [DRAB, W.of(W.GP_CAMO), SAND, COYOTE][posmod(v, 4)]


## A little darker or lighter, also where the color is only the number of a print.
func _dim(c: Color, f: float) -> Color:
	if c.a > 0.99 and c.b == 0.0:
		return Color(c.r, clampf(c.g * f, 0.0, 1.0), 0.0, 1.0)
	return Color(c.r * f, c.g * f, c.b * f, c.a) if f <= 1.0 else Color(c.lightened(f - 1.0), c.a)


func _look_as(c: Color, skin: int) -> Color:
	return Color(c.r, c.g, c.b, skin / 255.0)


## Glass of a lamp: it shines when the lamp is on.
func _glass(c: Color) -> Color:
	return Color(c.lightened(0.45), K.AM_LAMP / 255.0) if _on else Color(c.darkened(0.12), K.ENAMEL / 255.0)


var _on := false                     ## the lamp that is drawn is switched on


# ------------------------------------------------------------------ shapes

## Lying along x at height y: profile is [Vector2(radius, how far along), ...].
func _tube(p: Vector3, profile: Array, sides: int, c: Color, sy := 1.0, sz := 1.0, square := 2.0) -> void:
	inside(Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), p), func(): turned(0, 0, profile, sides, c, sz, sy, square))


## Lying along z: profile is [Vector2(radius, how far to the front), ...].
func _barrel(p: Vector3, profile: Array, sides: int, c: Color, sx := 1.0, sy := 1.0, square := 2.0) -> void:
	inside(Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), p), func(): turned(0, 0, profile, sides, c, sx, sy, square))


## A band of webbing through some points. across: which way it is wide.
func _band(points: Array, across: Vector3, wide: float, c: Color) -> void:
	var a := across.normalized() * wide * 0.5
	var run := 0.0
	for q in points.size() - 1:
		var p: Vector3 = points[q]
		var o: Vector3 = points[q + 1]
		var n := (o - p).cross(across).normalized()
		var on := run + p.distance_to(o)
		quad(p - a, p + a, o + a, o - a, n, c, Vector2(0, run), Vector2(wide, run), Vector2(wide, on), Vector2(0, on))
		run = on


## A skin over some rings of points, all with as many. mid: something inside it, so that it faces out.
func _loft(rings: Array, c: Color, mid: Vector3, closed := true) -> void:
	for r in rings.size() - 1:
		var a: Array = rings[r]
		var b: Array = rings[r + 1]
		for q in a.size() if closed else a.size() - 1:
			var p := [a[q], a[(q + 1) % a.size()], b[(q + 1) % a.size()], b[q]]
			var n: Vector3 = (p[2] - p[0]).cross(p[3] - p[1])
			if n.length_squared() < 1e-12:
				continue
			n = n.normalized()
			if n.dot((p[0] + p[1] + p[2] + p[3]) * 0.25 - mid) < 0.0:
				n = -n
			# Its print goes by where it is, seen from where it faces.
			var u := Vector3.RIGHT if absf(n.x) < 0.8 else Vector3.BACK
			var w := Vector3.UP if absf(n.y) < 0.8 else Vector3.BACK
			quad(p[0], p[1], p[2], p[3], n, c, Vector2(p[0].dot(u), p[0].dot(w)), Vector2(p[1].dot(u), p[1].dot(w)), Vector2(p[2].dot(u), p[2].dot(w)), Vector2(p[3].dot(u), p[3].dot(w)))


## Three corners.
func _tri(a: Vector3, b: Vector3, c_: Vector3, n: Vector3, c: Color) -> void:
	var u := Vector3.RIGHT if absf(n.x) < 0.8 else Vector3.BACK
	var w := Vector3.UP if absf(n.y) < 0.8 else Vector3.BACK
	quad(a, b, c_, c_, n, c, Vector2(a.dot(u), a.dot(w)), Vector2(b.dot(u), b.dot(w)), Vector2(c_.dot(u), c_.dot(w)), Vector2(c_.dot(u), c_.dot(w)))


## Something rolled up, lying along x with its foot at y: a bag, a pad, a tent. ends: the color one sees rolled up at its ends.
func _roll(p: Vector3, r: float, half: float, c: Color, ends: Color, strap := WEB, sides := 12) -> void:
	_tube(p + Vector3.UP * r, [Vector2(r * 0.97, -half), Vector2(r, -half * 0.96), Vector2(r, half * 0.96), Vector2(r * 0.97, half)], sides, c)
	for s: float in [-1.0, 1.0]:
		_tube(p + Vector3.UP * r, [Vector2(0.0, half * s), Vector2(r * 0.97, half * s)], sides, ends)
		for k: float in [0.72, 0.42]:
			_tube(p + Vector3.UP * r, [Vector2(r * (k - 0.07), (half + 0.001) * s), Vector2(r * k, (half + 0.001) * s)], sides, _dim(ends, 0.72))
		if strap.a > 0.0:
			_tube(p + Vector3.UP * r, [Vector2(r * 1.02, half * 0.52 * s - 0.013), Vector2(r * 1.02, half * 0.52 * s + 0.013)], sides, strap)


## A sack with a drawstring, lying along x.
func _sack(p: Vector3, r: float, half: float, c: Color, label := true) -> void:
	_tube(p + Vector3.UP * r, [Vector2(0, -half), Vector2(r * 0.72, -half), Vector2(r * 0.96, -half * 0.88), Vector2(r, -half * 0.2), Vector2(r * 0.97, half * 0.74), Vector2(r * 0.62, half * 0.94), Vector2(r * 0.18, half * 0.97), Vector2(r * 0.34, half * 1.08), Vector2(0, half * 1.02)], 11, c)
	for z: float in [-1.0, 1.0]:
		_band([p + Vector3(-half * 0.90, r * 1.25, z * r * 0.99), p + Vector3(half * 0.80, r * 1.25, z * r * 0.99)], Vector3.UP, 0.02, _dim(c, 0.6))
	if label:
		_loft_label(p + Vector3(-half * 0.05, r * 2.0 + 0.001, 0), half * 0.62, r * 0.62, c)


func _loft_label(p: Vector3, long: float, wide: float, c: Color) -> void:
	flat(p.x - long * 0.5, p.x + long * 0.5, p.z - wide * 0.5, p.z + wide * 0.5, p.y, _look_as(Color(0.90, 0.88, 0.82), K.PAINT))
	flat(p.x - long * 0.36, p.x + long * 0.36, p.z - wide * 0.14, p.z + wide * 0.14, p.y + 0.001, _look_as(_dim(c, 0.6), K.PAINT) if c.a < 0.99 else _look_as(DRAB, K.PAINT))


## The body of a pack: rounded, a little narrower at the top. Its back is flat enough to lean on somebody's.
func _body(w: float, h: float, d: float, c: Color, top := 0.86, y := 0.0) -> void:
	turned(0, 0, [Vector2(0, y), Vector2(0.84, y), Vector2(0.98, y + h * 0.05), Vector2(1.0, y + h * 0.30), Vector2(lerpf(1.0, top, 0.45), y + h * 0.76), Vector2(top, y + h * 0.94), Vector2(top * 0.72, y + h), Vector2(0, y + h)], 14, c, w * 0.5, d * 0.5, 5.0)


## The lid over a pack.
func _lid(w: float, y0: float, y1: float, d: float, c: Color) -> void:
	turned(0, 0.008, [Vector2(0.96, y0), Vector2(1.0, y0 + (y1 - y0) * 0.25), Vector2(0.95, y0 + (y1 - y0) * 0.72), Vector2(0.72, y1), Vector2(0, y1)], 14, c, w * 0.5, d * 0.5, 4.5)


## A pocket on the front of something, with its zipper.
func _pocket(x0: float, x1: float, y0: float, y1: float, z: float, deep: float, c: Color, zip := WEB) -> void:
	soft(x0, x1, y0, y1, z - 0.02, z + deep, minf(deep, 0.03), c)
	if zip.a > 0.0:
		front(x0 + 0.02, x1 - 0.02, y1 - (y1 - y0) * 0.20, y1 - (y1 - y0) * 0.20 + 0.007, z + deep + 0.001, zip)


## A pouch with a flap over it and something to keep that shut.
func _pouch(x0: float, x1: float, y0: float, y1: float, z: float, deep: float, c: Color, snap := WEB) -> void:
	soft(x0, x1, y0, y1 - 0.004, z - 0.01, z + deep, 0.012, c)
	soft(x0 - 0.004, x1 + 0.004, y1 - (y1 - y0) * 0.36, y1 + 0.004, z - 0.01, z + deep + 0.007, 0.008, _dim(c, 0.88))
	front((x0 + x1) * 0.5 - 0.009, (x0 + x1) * 0.5 + 0.009, y1 - (y1 - y0) * 0.44, y1 - (y1 - y0) * 0.24, z + deep + 0.009, snap)


## Straps for the shoulders at the back of a pack, and a grip on top.
func _shoulders(w: float, h: float, z: float, c: Color, belt := Color(0, 0, 0, 0)) -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * minf(w * 0.27, 0.085)
		_band([Vector3(x * 0.8, h * 0.93, z), Vector3(x, h * 0.90, z - 0.026), Vector3(x * 1.06, h * 0.66, z - 0.040), Vector3(x * 1.25, h * 0.40, z - 0.032), Vector3(s * w * 0.42, h * 0.08, z)], Vector3.RIGHT, 0.052, c)
		if belt.a > 0.0:
			_band([Vector3(s * 0.02, 0.05, z - 0.014), Vector3(s * w * 0.40, 0.05, z - 0.020), Vector3(s * w * 0.56, 0.06, z + 0.05)], Vector3.UP, 0.075, belt)
	bar([Vector3(-0.035, h * 0.97, z + 0.012), Vector3(-0.028, h * 1.0 + 0.022, z + 0.008), Vector3(0.028, h * 1.0 + 0.022, z + 0.008), Vector3(0.035, h * 0.97, z + 0.012)], 0.006, _look_as(WEB, K.CLOTH), 5)


## Rows of webbing to hang pouches on.
func _molle(x0: float, x1: float, y0: float, y1: float, z: float, c: Color, step := 0.038) -> void:
	var y := y0
	while y + 0.02 <= y1:
		front(x0, x1, y, y + 0.019, z, c)
		y += step


## A buckle.
func _clip(x: float, y: float, z: float, s := 0.014) -> void:
	box(x - s, x + s, y - s * 0.8, y + s * 0.8, z, z + 0.006, GUM)


# ------------------------------------------------------------------ loose things

## it: what is drawn. See ItemMaker.model().
func _look_gear(l: Array, it: Dictionary) -> void:
	_on = not Gear.light(it).is_empty()
	call("_g_" + String(l[1]), int(it.get("v", 0)))
	_on = false


## One of them somewhere on a rack: a thing of its own.
func gear(id: String, v: int, where: Transform3D) -> void:
	inside(where, func():
		thing(id, {"v": v})
		call("_g_" + String(Items.info(id).look[1]), v)
		done())


func _stands(id: String, v: int, x: float, y: float, z: float, yaw := 0.0) -> void:
	gear(id, v, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z)))


# ---- packs

func _g_school_pack(v: int) -> void:
	var c := _civil(v)
	_body(0.31, 0.42, 0.17, c, 0.80)
	_pocket(-0.115, 0.115, 0.04, 0.22, 0.085, 0.045, _dim(c, 0.88))
	front(-0.10, 0.10, 0.31, 0.318, 0.081, WEB)
	_shoulders(0.31, 0.42, -0.085, _dim(c, 0.6))


func _g_day_pack(v: int) -> void:
	var c := _civil(v)
	var two := _dim(c, 0.62)
	_body(0.30, 0.46, 0.17, c, 0.74)
	_pocket(-0.10, 0.10, 0.05, 0.25, 0.085, 0.040, two)
	_pocket(-0.085, 0.085, 0.29, 0.38, 0.072, 0.022, c)
	for s: float in [-1.0, 1.0]:
		soft(s * 0.148 - 0.022, s * 0.148 + 0.022, 0.03, 0.17, -0.05, 0.055, 0.02, two)
	# A bottle in one side pocket.
	turned(0.158, 0.0, [Vector2(0.030, 0.09), Vector2(0.030, 0.22), Vector2(0.018, 0.245), Vector2(0.018, 0.265), Vector2(0, 0.265)], 8, _look_as(Color(0.60, 0.74, 0.80), K.ENAMEL))
	_band([Vector3(-0.10, 0.27, 0.088), Vector3(0.10, 0.27, 0.088)], Vector3.UP, 0.014, WEB)
	_shoulders(0.30, 0.46, -0.085, two, WEB)


func _g_hiking_pack(v: int) -> void:
	var c := _civil(v)
	var two := _look_as(Color(0.22, 0.23, 0.25), K.CLOTH)
	_body(0.33, 0.56, 0.22, c, 0.88)
	_lid(0.31, 0.53, 0.64, 0.25, _dim(c, 0.80))
	_pocket(-0.11, 0.11, 0.06, 0.36, 0.105, 0.040, two)
	_pocket(-0.09, 0.09, 0.555, 0.605, 0.118, 0.018, _dim(c, 0.72))
	for s: float in [-1.0, 1.0]:
		soft(s * 0.163 - 0.026, s * 0.163 + 0.026, 0.04, 0.22, -0.07, 0.065, 0.022, two)
		_band([Vector3(s * 0.155, 0.42, -0.09), Vector3(s * 0.164, 0.42, 0.02), Vector3(s * 0.10, 0.41, 0.118)], Vector3.UP, 0.018, WEB)
		_band([Vector3(s * 0.075, 0.585, 0.139), Vector3(s * 0.078, 0.40, 0.152), Vector3(s * 0.078, 0.36, 0.150)], Vector3.RIGHT, 0.018, WEB)
		_clip(s * 0.078, 0.45, 0.148)
	_shoulders(0.33, 0.60, -0.11, two, two)


func _g_trekking_pack(v: int) -> void:
	var c := _civil(v)
	var two := _look_as(Color(0.20, 0.21, 0.23), K.CLOTH)
	_body(0.36, 0.72, 0.27, c, 0.92)
	_lid(0.35, 0.69, 0.82, 0.30, two)
	soft(-0.176, 0.176, 0.06, 0.24, -0.12, 0.138, 0.05, _dim(c, 0.78))
	front(-0.13, 0.13, 0.19, 0.197, 0.139, WEB)
	_pocket(-0.12, 0.12, 0.28, 0.58, 0.128, 0.035, two)
	for s: float in [-1.0, 1.0]:
		soft(s * 0.182 - 0.034, s * 0.182 + 0.034, 0.27, 0.56, -0.08, 0.08, 0.03, _dim(c, 0.88))
		side(s * 0.217, 0.30, 0.53, -0.004, 0.004, WEB, s > 0)
		_band([Vector3(s * 0.09, 0.76, 0.160), Vector3(s * 0.092, 0.55, 0.170), Vector3(s * 0.092, 0.50, 0.168)], Vector3.RIGHT, 0.020, WEB)
		_clip(s * 0.092, 0.62, 0.166)
		# Where a pad is strapped on below.
		_band([Vector3(s * 0.10, 0.10, 0.139), Vector3(s * 0.10, 0.02, 0.145), Vector3(s * 0.10, -0.0, 0.10)], Vector3.RIGHT, 0.020, WEB)
	_shoulders(0.36, 0.76, -0.135, two, _dim(c, 0.62))


## As they were made in the seventies: a frame of pipes, and an orange or blue bag on it.
func _g_frame_pack(v: int) -> void:
	var c: Color = [ORANGE, _civil(1), _civil(2), _civil(6)][posmod(v, 4)]
	for s: float in [-1.0, 1.0]:
		bar([Vector3(s * 0.165, 0.0, -0.045), Vector3(s * 0.165, 0.45, -0.060), Vector3(s * 0.160, 0.80, -0.050), Vector3(s * 0.12, 0.86, -0.040)], 0.010, ALU, 6)
	for y: float in [0.03, 0.24, 0.50, 0.70]:
		rod(Vector3(-0.165, y, -0.052), Vector3(0.165, y, -0.052), 0.008, ALU, 5)
	rod(Vector3(-0.12, 0.86, -0.040), Vector3(0.12, 0.86, -0.040), 0.010, ALU, 6)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.26, 0.055)), func():
		_body(0.35, 0.44, 0.19, c, 0.95)
		_lid(0.36, 0.38, 0.49, 0.22, _dim(c, 0.90))
		_pocket(-0.10, 0.10, 0.05, 0.22, 0.095, 0.042, _dim(c, 0.86))
		for s: float in [-1.0, 1.0]:
			soft(s * 0.178 - 0.028, s * 0.178 + 0.028, 0.03, 0.17, -0.05, 0.06, 0.02, _dim(c, 0.86))
			soft(s * 0.178 - 0.028, s * 0.178 + 0.028, 0.20, 0.34, -0.05, 0.06, 0.02, _dim(c, 0.86))
			_band([Vector3(s * 0.09, 0.45, 0.115), Vector3(s * 0.09, 0.30, 0.118)], Vector3.RIGHT, 0.016, RAWHIDE))
	_shoulders(0.33, 0.72, -0.062, _dim(c, 0.55), _dim(c, 0.55))


func _g_hydration_pack(v: int) -> void:
	var c := _civil(v)
	_body(0.23, 0.42, 0.075, c, 0.70)
	_pocket(-0.07, 0.07, 0.05, 0.19, 0.036, 0.018, _dim(c, 0.62))
	for q in 4:
		var y := 0.22 + q * 0.035
		_band([Vector3(-0.075, y, 0.041), Vector3(0.075, y + 0.03, 0.040)], Vector3.UP, 0.006, WEB)
	_shoulders(0.23, 0.42, -0.038, _dim(c, 0.55))
	bar([Vector3(0.05, 0.40, -0.03), Vector3(0.09, 0.38, -0.075), Vector3(0.10, 0.22, -0.085)], 0.005, _look_as(Color(0.36, 0.56, 0.70), K.PLASTIC), 5)
	rod(Vector3(0.10, 0.22, -0.085), Vector3(0.10, 0.185, -0.085), 0.008, GUM, 6)


func _g_sling_bag(v: int) -> void:
	var c := _civil(v + 5)
	_body(0.22, 0.34, 0.11, c, 0.52)
	_pocket(-0.07, 0.07, 0.04, 0.17, 0.052, 0.026, _dim(c, 0.80))
	front(-0.045, 0.045, 0.235, 0.241, 0.050, WEB)
	_band([Vector3(-0.02, 0.33, -0.05), Vector3(0.01, 0.30, -0.085), Vector3(0.06, 0.16, -0.090), Vector3(0.09, 0.03, -0.045)], Vector3.RIGHT, 0.048, _dim(c, 0.62))


## Rubbery, rolled shut at the top.
func _g_dry_bag(v: int) -> void:
	var c := Color([Color(0.92, 0.72, 0.10), Color(0.86, 0.22, 0.12), Color(0.14, 0.42, 0.68), Color(0.30, 0.56, 0.26)][posmod(v, 4)], K.PLASTIC / 255.0)
	turned(0, 0, [Vector2(0, 0), Vector2(0.122, 0.0), Vector2(0.128, 0.02), Vector2(0.128, 0.42), Vector2(0.112, 0.47)], 14, c)
	post(Vector3(0, 0.46, 0), Vector2(0.112, 0.10), Vector3(0, 0.55, 0), Vector2(0.135, 0.012), c)
	_tube(Vector3(0, 0.555, 0), [Vector2(0, -0.14), Vector2(0.018, -0.14), Vector2(0.018, 0.14), Vector2(0, 0.14)], 7, _dim(c, 0.72))
	for s: float in [-1.0, 1.0]:
		_band([Vector3(s * 0.14, 0.555, 0), Vector3(s * 0.132, 0.45, 0), Vector3(s * 0.130, 0.30, 0)], Vector3.BACK, 0.022, WEB)
	front(-0.06, 0.06, 0.16, 0.24, 0.1285, _look_as(Color(0.95, 0.95, 0.92), K.PAINT))
	_shoulders(0.24, 0.44, -0.125, WEB)


func _g_hunting_pack(_v: int) -> void:
	var c := W.of(W.GP_CAMO)
	_body(0.33, 0.50, 0.21, c, 0.88)
	_lid(0.32, 0.47, 0.58, 0.24, _dim(c, 0.86))
	_pocket(-0.115, 0.115, 0.05, 0.25, 0.10, 0.045, _dim(c, 0.86))
	_pocket(-0.10, 0.10, 0.28, 0.42, 0.095, 0.030, c)
	for s: float in [-1.0, 1.0]:
		soft(s * 0.168 - 0.030, s * 0.168 + 0.030, 0.04, 0.27, -0.07, 0.07, 0.025, _dim(c, 0.86))
		_band([Vector3(s * 0.08, 0.53, 0.134), Vector3(s * 0.08, 0.40, 0.130)], Vector3.RIGHT, 0.018, WEB)
	# So that nobody shoots at it.
	front(-0.05, 0.05, 0.50, 0.53, 0.1295, ORANGE)
	_shoulders(0.33, 0.54, -0.105, DRAB, DRAB)


## A big flat square of canvas with leather straps, for portages.
func _g_canoe_pack(v: int) -> void:
	var c: Color = [CANVAS, _look_as(Color(0.60, 0.50, 0.32), K.CLOTH), _look_as(Color(0.24, 0.32, 0.24), K.CLOTH)][posmod(v, 3)]
	turned(0, 0, [Vector2(0, 0), Vector2(0.90, 0), Vector2(1.0, 0.04), Vector2(1.0, 0.44), Vector2(0.94, 0.55), Vector2(0, 0.55)], 14, c, 0.235, 0.125, 6.0)
	soft(-0.232, 0.232, 0.26, 0.57, -0.12, 0.134, 0.03, _dim(c, 0.86))
	for x: float in [-0.13, 0.0, 0.13]:
		_band([Vector3(x, 0.50, 0.1355), Vector3(x, 0.26, 0.1355), Vector3(x, 0.14, 0.128)], Vector3.RIGHT, 0.024, RAWHIDE)
		box(x - 0.017, x + 0.017, 0.20, 0.225, 0.130, 0.137, Color(0.78, 0.62, 0.28, K.BRUSHED / 255.0))
	_shoulders(0.40, 0.52, -0.125, RAWHIDE)


func _g_assault_pack(v: int) -> void:
	var c := _army(v)
	var web := _dim(c, 0.74)
	_body(0.31, 0.47, 0.20, c, 0.86)
	soft(-0.125, 0.125, 0.05, 0.24, 0.07, 0.145, 0.025, _dim(c, 0.92))
	soft(-0.115, 0.115, 0.27, 0.40, 0.07, 0.125, 0.022, _dim(c, 0.92))
	_molle(-0.105, 0.105, 0.075, 0.205, 0.1462, web)
	_molle(-0.095, 0.095, 0.285, 0.36, 0.1262, web)
	for s: float in [-1.0, 1.0]:
		side(s * 0.1565, 0.10, 0.12, -0.07, 0.06, web, s > 0)
		side(s * 0.1555, 0.16, 0.18, -0.07, 0.06, web, s > 0)
		side(s * 0.1535, 0.22, 0.24, -0.07, 0.06, web, s > 0)
		_band([Vector3(s * 0.150, 0.33, -0.08), Vector3(s * 0.153, 0.33, 0.05), Vector3(s * 0.112, 0.33, 0.128)], Vector3.UP, 0.022, web)
		_clip(s * 0.135, 0.33, 0.105)
	_shoulders(0.31, 0.47, -0.10, _dim(c, 0.80), WEB)


## The big one: a frame, the sack, a bag for sleeping things under it and a pouch on each side.
func _g_molle_ruck(v: int) -> void:
	var c := _army(v + 1)
	var web := _dim(c, 0.74)
	soft(-0.17, 0.17, 0.01, 0.80, -0.155, -0.130, 0.012, GUM)
	soft(-0.18, 0.18, 0.02, 0.24, -0.13, 0.13, 0.05, _dim(c, 0.88))
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), func():
		_body(0.38, 0.50, 0.26, c, 0.92)
		_lid(0.37, 0.46, 0.58, 0.30, _dim(c, 0.90)))
	_molle(-0.13, 0.13, 0.30, 0.56, 0.1335, web)
	front(-0.12, 0.12, 0.12, 0.128, 0.1312, WEB)
	for s: float in [-1.0, 1.0]:
		soft(s * 0.205 - 0.045, s * 0.205 + 0.045, 0.27, 0.56, -0.09, 0.09, 0.03, _dim(c, 0.92))
		soft(s * 0.205 - 0.050, s * 0.205 + 0.050, 0.50, 0.58, -0.095, 0.095, 0.03, _dim(c, 0.82))
		_band([Vector3(s * 0.10, 0.74, 0.158), Vector3(s * 0.10, 0.60, 0.150), Vector3(s * 0.10, 0.50, 0.138)], Vector3.RIGHT, 0.024, web)
		_clip(s * 0.10, 0.62, 0.150, 0.017)
		_band([Vector3(s * 0.11, 0.22, 0.132), Vector3(s * 0.11, 0.05, 0.133)], Vector3.RIGHT, 0.024, web)
	_shoulders(0.38, 0.76, -0.155, _dim(c, 0.80), _dim(c, 0.80))


## Of the seventies and eighties: nylon, three pockets in a row on its front, on a frame of aluminum.
func _g_alice_pack(v: int) -> void:
	var c: Color = [DRAB, W.of(W.GP_CAMO, 0.9), DRAB, DRAB.lightened(0.06)][posmod(v, 4)]
	if posmod(v, 4) == 3:
		c.a = DRAB.a
	var web := _dim(DRAB, 0.70)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(s * 0.12, 0.02, -0.15), Vector3(s * 0.15, 0.12, -0.16), Vector3(s * 0.13, 0.48, -0.16), Vector3(s * 0.07, 0.54, -0.15)], 0.009, _look_as(web, K.PAINT), 5)
	rod(Vector3(-0.07, 0.54, -0.15), Vector3(0.07, 0.54, -0.15), 0.009, _look_as(web, K.PAINT), 5)
	turned(0, -0.01, [Vector2(0, 0.04), Vector2(0.92, 0.04), Vector2(1.0, 0.08), Vector2(1.0, 0.44), Vector2(0.84, 0.52), Vector2(0, 0.54)], 14, c, 0.205, 0.13, 5.0)
	_lid(0.38, 0.44, 0.58, 0.27, _dim(c, 0.92))
	for x: float in [-0.135, 0.0, 0.135]:
		_pouch(x - 0.058, x + 0.058, 0.07, 0.27, 0.115, 0.055, c, web)
	for x: float in [-0.09, 0.09]:
		_band([Vector3(x, 0.52, 0.138), Vector3(x, 0.44, 0.145), Vector3(x, 0.30, 0.124)], Vector3.RIGHT, 0.022, web)
		_clip(x, 0.36, 0.130)
	_shoulders(0.34, 0.54, -0.165, _dim(DRAB, 0.86), _dim(DRAB, 0.86))


## Standing on its end, with a name stenciled on it.
func _g_army_duffel(v: int) -> void:
	var c: Color = [DRAB, DRAB, SAND, W.of(W.GP_CAMO, 0.9)][posmod(v, 4)]
	turned(0, 0, [Vector2(0, 0), Vector2(0.150, 0.0), Vector2(0.158, 0.03), Vector2(0.164, 0.35), Vector2(0.158, 0.72), Vector2(0.120, 0.80), Vector2(0.055, 0.83), Vector2(0.070, 0.87), Vector2(0, 0.86)], 13, c)
	if c.a < 0.99:
		# (Letters lie flat: a little plate holds them off the round.)
		for q in 3:
			_word([["PVT", "GUS", "4077"], ["SGT", "DOE", "1138"], ["CPL", "RAY", "8675"], ["SPC", "LEE", "2112"]][posmod(v, 4)][q], 0, 0.50 - q * 0.075, 0.045, 0.1655, STENCIL, 0.15)
	_band([Vector3(0.03, 0.85, -0.07), Vector3(0.06, 0.70, -0.19), Vector3(0.05, 0.30, -0.20), Vector3(0.02, 0.05, -0.158)], Vector3.RIGHT, 0.045, _dim(DRAB, 0.72))
	_band([Vector3(-0.03, 0.85, -0.07), Vector3(-0.06, 0.70, -0.19), Vector3(-0.05, 0.30, -0.20), Vector3(-0.02, 0.05, -0.158)], Vector3.RIGHT, 0.045, _dim(DRAB, 0.72))
	rod(Vector3(0, 0.86, 0), Vector3(0.05, 0.89, 0.02), 0.006, ALU, 5)


func _cross_mark(x: float, y: float, z: float, r: float, white := true) -> void:
	if white:
		front(x - r * 1.35, x + r * 1.35, y - r * 1.35, y + r * 1.35, z, _look_as(Color(0.92, 0.91, 0.87), K.PAINT))
	var red := _look_as(Color(0.74, 0.10, 0.09), K.PAINT)
	front(x - r, x + r, y - r * 0.34, y + r * 0.34, z + 0.001, red)
	front(x - r * 0.34, x + r * 0.34, y - r, y + r, z + 0.0014, red)


func _g_medic_bag(v: int) -> void:
	var c := _army(v)
	_body(0.36, 0.42, 0.22, c, 0.92)
	soft(-0.145, 0.145, 0.05, 0.36, 0.08, 0.150, 0.03, _dim(c, 0.90))
	_cross_mark(0, 0.21, 0.1512, 0.055)
	front(-0.12, 0.12, 0.33, 0.337, 0.1512, WEB)
	for s: float in [-1.0, 1.0]:
		soft(s * 0.182 - 0.028, s * 0.182 + 0.028, 0.05, 0.30, -0.07, 0.07, 0.022, _dim(c, 0.90))
		_clip(s * 0.155, 0.35, 0.095)
	_shoulders(0.34, 0.42, -0.11, _dim(DRAB, 0.8))


func _g_haversack(v: int) -> void:
	var c: Color = [CANVAS, _look_as(Color(0.58, 0.51, 0.36), K.CLOTH), DRAB][posmod(v, 3)]
	soft(-0.17, 0.17, 0, 0.30, -0.06, 0.06, 0.035, c)
	soft(-0.175, 0.175, 0.12, 0.315, -0.062, 0.072, 0.025, _dim(c, 0.90))
	for x: float in [-0.09, 0.09]:
		_band([Vector3(x, 0.21, 0.074), Vector3(x, 0.09, 0.068)], Vector3.RIGHT, 0.020, RAWHIDE)
		box(x - 0.013, x + 0.013, 0.105, 0.125, 0.068, 0.076, Color(0.78, 0.62, 0.28, K.BRUSHED / 255.0))
	_word("US", 0, 0.20, 0.05, 0.0735, Color(0.12, 0.12, 0.10, K.PAINT / 255.0))
	_band([Vector3(-0.16, 0.29, -0.02), Vector3(-0.12, 0.40, -0.05), Vector3(0.0, 0.44, -0.06), Vector3(0.12, 0.40, -0.05), Vector3(0.16, 0.29, -0.02)], Vector3.BACK, 0.035, _dim(c, 0.82))


## The gear bag of the police and of ball players, along x.
func _g_gear_bag(v: int) -> void:
	var c: Color = [WEB, _civil(1), DRAB, _civil(6)][posmod(v, 4)]
	_tube(Vector3(0, 0.14, 0), [Vector2(0, -0.31), Vector2(0.88, -0.31), Vector2(1, -0.285), Vector2(1, 0.285), Vector2(0.88, 0.31), Vector2(0, 0.31)], 12, c, 0.14, 0.15, 3.0)
	_pocket(-0.17, 0.17, 0.05, 0.19, 0.148, 0.028, _dim(c, 0.80) if posmod(v, 4) != 0 else _look_as(Color(0.20, 0.20, 0.22), K.CLOTH))
	flat(-0.25, 0.25, -0.005, 0.005, 0.2815, ALU)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(-0.12, 0.16, s * 0.152), Vector3(-0.09, 0.30, s * 0.10), Vector3(0.0, 0.345, s * 0.05), Vector3(0.09, 0.30, s * 0.10), Vector3(0.12, 0.16, s * 0.152)], 0.009, _look_as(Color(0.24, 0.24, 0.26), K.CLOTH), 5)


# ---- round the waist: as worn, the buckle in front

## A belt round nobody: an oval as big as the hips.
func _hoop(y: float, high: float, rx: float, rz: float, c: Color, n := 18) -> void:
	var a := []
	var b := []
	for q in n:
		var t := TAU * q / n
		a.append(Vector3(sin(t) * rx, y, cos(t) * rz))
		b.append(Vector3(sin(t) * rx, y + high, cos(t) * rz))
	_loft([a, b], c, Vector3(0, y, 0))


const HIPS := Vector2(0.198, 0.160)      ## half of how wide and how deep a belt is


func _g_fanny_pack(v: int) -> void:
	var c: Color = [_civil(3), _civil(7), WEB, _look_as(Color(0.90, 0.30, 0.52), K.CLOTH), _civil(4)][posmod(v, 5)]
	_hoop(0.045, 0.025, HIPS.x, HIPS.y, WEB)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, HIPS.y)), func():
		turned(0, 0.03, [Vector2(0, 0), Vector2(0.80, 0), Vector2(1, 0.025), Vector2(1, 0.095), Vector2(0.86, 0.125), Vector2(0, 0.13)], 12, c, 0.125, 0.045, 3.0)
		_pocket(-0.075, 0.075, 0.015, 0.075, 0.068, 0.018, _dim(c, 0.78))
		front(-0.09, 0.09, 0.098, 0.103, 0.073, WEB))


func _g_butt_pack(v: int) -> void:
	var c := _army(v)
	_hoop(0.115, 0.045, HIPS.x + 0.006, HIPS.y + 0.006, _dim(DRAB, 0.86))
	_clip(0, 0.137, HIPS.y + 0.006, 0.022)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -HIPS.y)), func():
		soft(-0.13, 0.13, 0, 0.17, 0.0, 0.13, 0.03, c)
		soft(-0.134, 0.134, 0.10, 0.185, 0.0, 0.137, 0.022, _dim(c, 0.88))
		for x: float in [-0.07, 0.07]:
			_band([Vector3(x, 0.16, 0.139), Vector3(x, 0.06, 0.134)], Vector3.RIGHT, 0.022, _dim(DRAB, 0.70))
			_clip(x, 0.085, 0.136))


func _g_pistol_belt(v: int) -> void:
	var c: Color = [DRAB, SAND, COYOTE, WEB][posmod(v, 4)]
	_hoop(0.10, 0.055, HIPS.x + 0.006, HIPS.y + 0.006, c)
	box(-0.028, 0.028, 0.098, 0.157, HIPS.y + 0.004, HIPS.y + 0.012, _look_as(Color(0.20, 0.20, 0.18), K.BRUSHED))
	for s: float in [-1.0, 1.0]:
		# Pouches in front left and right, a canteen behind on one side.
		inside(Transform3D(Basis(Vector3.UP, s * 0.95), Vector3(s * 0.140, 0, 0.082)), func(): _pouch(-0.045, 0.045, 0.0, 0.15, 0.0, 0.045, _dim(c, 0.94)))
	inside(Transform3D(Basis(Vector3.UP, -2.5), Vector3(-0.108, 0, -0.108)), func():
		turned(0, 0.035, [Vector2(0, -0.03), Vector2(0.86, -0.03), Vector2(1, 0.0), Vector2(1, 0.11), Vector2(0.6, 0.145)], 12, c, 0.062, 0.036, 2.6)
		turned(0, 0.035, [Vector2(0.018, 0.14), Vector2(0.018, 0.17), Vector2(0, 0.17)], 8, GUM))


# ---- on the chest: rings round a body, front towards z, foot at the belly

const CHEST := Vector2(0.212, 0.170)     ## half of how wide and how deep a vest is


## A vest without sleeves: from y 0 to `high`, with holes for the arms, open at the neck. zip: closed in front by a line.
func _vest(high: float, c: Color, rx := CHEST.x, rz := CHEST.y, open_ := 0.0) -> void:
	var n := 20
	var rows := []
	for r in 3:
		var y: float = [0.0, high * 0.28, high * 0.52][r]
		var ring := []
		for q in n + 1:
			var t := lerpf(open_, TAU - open_, float(q) / n)
			ring.append(Vector3(sin(t) * rx * [0.97, 1.0, 1.0][r], y, _flat_cos(t) * rz * [0.96, 1.0, 1.0][r]))
		rows.append(ring)
	_loft(rows, c, Vector3(0, high * 0.3, 0), false)
	# Over the chest and the back up to the shoulders.
	for f: float in [1.0, -1.0]:
		for s: float in [-1.0, 1.0]:
			var x0 := s * (0.036 if f > 0.0 else 0.0)
			var gap := s * (rx * sin(open_) if f > 0.0 else 0.0)
			var a := Vector3(gap, high * 0.52, f * rz)
			var b := Vector3(s * rx * 0.80, high * 0.52, f * rz * 0.80)
			var d := Vector3(s * rx * 0.70, high * 0.86, f * rz * 0.72)
			var e := Vector3(s * rx * 0.42, high * 0.88 if f > 0.0 else high * 0.94, f * rz * 0.74)
			var g := Vector3(x0 if absf(x0) > absf(gap) else gap, high * (0.70 if f > 0.0 else 0.92), f * rz * 0.90)
			var nrm := Vector3(0, 0.1, f)
			quad(a, b, d, e, nrm, c, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(d.x, d.y), Vector2(e.x, e.y))
			_tri(a, e, g, nrm, c)
			var o := Vector3(s * rx * 0.72, high, 0)
			var i := Vector3(s * rx * 0.44, high * 1.005, 0)
			quad(e, d, o, i, Vector3(0, 1, f * 0.6).normalized(), c, Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.12), Vector2(0, 0.12))


## A body is flatter in front than round.
func _flat_cos(t: float) -> float:
	var x := cos(t)
	return signf(x) * pow(absf(x), 0.62)


func _g_chest_rig(v: int) -> void:
	var c := _army(v)
	var web := _dim(c, 0.78)
	_hoop(0.06, 0.03, CHEST.x, CHEST.y, web)
	soft(-0.165, 0.165, 0.0, 0.16, CHEST.y - 0.02, CHEST.y + 0.008, 0.012, c)
	for x: float in [-0.123, -0.041, 0.041, 0.123]:
		_pouch(x - 0.037, x + 0.037, 0.008, 0.155, CHEST.y + 0.008, 0.032, _dim(c, 0.95), web)
	for s: float in [-1.0, 1.0]:
		_band([Vector3(s * 0.12, 0.15, CHEST.y), Vector3(s * 0.105, 0.30, CHEST.y * 0.92), Vector3(s * 0.085, 0.385, 0.02), Vector3(s * 0.06, 0.33, -CHEST.y * 0.92), Vector3(-s * 0.10, 0.08, -CHEST.y)], Vector3.RIGHT, 0.045, web)


## Belt, braces and pouches, as everybody had them from Korea to the nineties.
## v: 0 to 2 dark, olive, tan.
func _g_pack_straps(v: int) -> void:
	var c: Color = [_look_as(Color(0.13, 0.13, 0.14), K.CLOTH), _dim(DRAB, 0.80), _dim(SAND, 0.80)][posmod(v, 3)]
	for s: float in [-1.0, 1.0]:
		_band([Vector3(s * 0.185, 0.03, 0.02), Vector3(s * 0.150, 0.08, 0.135), Vector3(s * 0.118, 0.18, 0.176), Vector3(s * 0.108, 0.30, 0.160), Vector3(s * 0.102, 0.40, 0.100), Vector3(s * 0.098, 0.435, 0.02), Vector3(s * 0.092, 0.40, -0.10)], Vector3(1.0, 0.0, -s * 0.25), 0.058, c)
	_band([Vector3(-0.112, 0.245, 0.174), Vector3(0.0, 0.243, 0.184), Vector3(0.112, 0.245, 0.174)], Vector3.UP, 0.020, c)
	_clip(0, 0.244, 0.186, 0.014)


func _g_web_gear(v: int) -> void:
	var c: Color = [DRAB, CANVAS, DRAB, W.of(W.GP_CAMO, 0.9)][posmod(v, 4)]
	var web := _dim(DRAB, 0.86)
	_hoop(0.03, 0.055, CHEST.x, CHEST.y, web)
	box(-0.03, 0.03, 0.028, 0.088, CHEST.y - 0.002, CHEST.y + 0.008, _look_as(Color(0.18, 0.18, 0.16), K.BRUSHED))
	for s: float in [-1.0, 1.0]:
		_band([Vector3(s * 0.10, 0.08, CHEST.y * 0.98), Vector3(s * 0.098, 0.30, CHEST.y * 0.92), Vector3(s * 0.085, 0.395, 0.02), Vector3(s * 0.05, 0.33, -CHEST.y * 0.92), Vector3(s * 0.03, 0.22, -CHEST.y), Vector3(s * 0.08, 0.08, -CHEST.y)], Vector3.RIGHT, 0.05, web)
		inside(Transform3D(Basis(Vector3.UP, s * 0.60), Vector3(s * 0.118, -0.055, CHEST.y * 0.86)), func(): _pouch(-0.05, 0.05, 0.0, 0.155, 0.0, 0.050, c, web))
		# A little flashlight on one brace, a pouch for bandages on the other.
		if s > 0.0:
			_pouch(0.075, 0.125, 0.23, 0.29, CHEST.y * 0.95, 0.02, web)
		else:
			box(-0.122, -0.078, 0.15, 0.27, CHEST.y * 0.98, CHEST.y * 0.98 + 0.028, _look_as(DRAB, K.PLASTIC))
			box(-0.124, -0.076, 0.27, 0.315, CHEST.y * 0.98, CHEST.y * 0.98 + 0.045, _look_as(DRAB, K.PLASTIC))
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.06, -CHEST.y)), func():
		turned(0.12, 0.035, [Vector2(0, 0), Vector2(0.86, 0), Vector2(1, 0.03), Vector2(1, 0.14), Vector2(0.6, 0.17), Vector2(0, 0.18)], 12, c, 0.062, 0.036, 2.6))


func _g_plate_carrier(v: int) -> void:
	var c := _army(v + 3)
	var web := _dim(c, 0.76)
	for f: float in [1.0, -1.0]:
		inside(Transform3D(Basis(Vector3.UP, 0.0 if f > 0.0 else PI), Vector3.ZERO), func():
			# A plate with its upper corners cut off.
			var z := CHEST.y + 0.004
			var pts := [Vector2(-0.135, 0.03), Vector2(0.135, 0.03), Vector2(0.140, 0.24), Vector2(0.085, 0.345), Vector2(-0.085, 0.345), Vector2(-0.140, 0.24)]
			var a := pts.map(func(p): return Vector3(p.x, p.y, z - 0.022))
			var b := pts.map(func(p): return Vector3(p.x, p.y, z + 0.018))
			_loft([a, b], c, Vector3(0, 0.18, z))
			var m := pts.map(func(p): return Vector3(p.x * 0.9, 0.18 + (p.y - 0.18) * 0.9, z + 0.026))
			_loft([b, m], c, Vector3(0, 0.18, z))
			quad(m[0], m[1], m[2], m[5], Vector3.BACK, c, Vector2(0, 0), Vector2(0.24, 0), Vector2(0.24, 0.2), Vector2(0, 0.2))
			quad(m[5], m[2], m[3], m[4], Vector3.BACK, c, Vector2(0, 0.2), Vector2(0.24, 0.2), Vector2(0.18, 0.3), Vector2(0.06, 0.3))
			_molle(-0.115, 0.115, 0.17, 0.30, z + 0.0275, web)
			if f > 0.0:
				for x: float in [-0.08, 0.0, 0.08]:
					_pouch(x - 0.036, x + 0.036, 0.03, 0.155, z + 0.024, 0.030, _dim(c, 0.95), web)
				front(-0.05, 0.05, 0.268, 0.300, z + 0.029, WEB)
			else:
				bar([Vector3(-0.04, 0.33, z), Vector3(-0.035, 0.375, z), Vector3(0.035, 0.375, z), Vector3(0.04, 0.33, z)], 0.007, web, 5))
	_hoop(0.06, 0.11, CHEST.x + 0.002, CHEST.y * 0.98, web)
	for s: float in [-1.0, 1.0]:
		_band([Vector3(s * 0.085, 0.33, CHEST.y), Vector3(s * 0.088, 0.405, 0.05), Vector3(s * 0.088, 0.405, -0.05), Vector3(s * 0.085, 0.33, -CHEST.y)], Vector3.RIGHT, 0.055, c)


func _g_tactical_vest(v: int) -> void:
	var c: Color = [WEB, DRAB, WEB, SAND][posmod(v, 4)]
	_vest(0.44, c, CHEST.x + 0.004, CHEST.y + 0.006, 0.02)
	var z := CHEST.y + 0.006
	front(-0.005, 0.005, 0.0, 0.32, z + 0.002, ALU)
	for s: float in [-1.0, 1.0]:
		for q in 2:
			_pouch(minf(s * 0.022, s * 0.085) + s * 0.068 * q, maxf(s * 0.022, s * 0.085) + s * 0.068 * q, 0.05, 0.17, z - 0.004 - 0.014 * q, 0.034, _dim(c, 1.12 if posmod(v, 2) == 0 else 0.92))
		_pouch(minf(s * 0.03, s * 0.10), maxf(s * 0.03, s * 0.10), 0.21, 0.27, z - 0.006, 0.018, _dim(c, 1.12 if posmod(v, 2) == 0 else 0.92))
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), func(): front(-0.10, 0.10, 0.27, 0.33, CHEST.y * 0.98 + 0.004, _dim(c, 1.25)))


func _g_fishing_vest(v: int) -> void:
	var c: Color = [_look_as(Color(0.66, 0.59, 0.42), K.CLOTH), _look_as(Color(0.40, 0.43, 0.32), K.CLOTH)][posmod(v, 2)]
	_vest(0.40, c, CHEST.x + 0.002, CHEST.y + 0.003, 0.24)
	var z := CHEST.y + 0.003
	for s: float in [-1.0, 1.0]:
		_pouch(minf(s * 0.052, s * 0.135), maxf(s * 0.052, s * 0.135), 0.03, 0.13, z - 0.010, 0.024, _dim(c, 0.92))
		_pouch(minf(s * 0.055, s * 0.120), maxf(s * 0.055, s * 0.120), 0.17, 0.245, z - 0.008, 0.018, _dim(c, 0.92))
	# Flies stuck to a patch of fleece.
	front(0.066, 0.110, 0.262, 0.296, z - 0.010, _look_as(Color(0.88, 0.86, 0.80), K.KNIT))
	for q in 3:
		box(0.072 + q * 0.013, 0.078 + q * 0.013, 0.272, 0.286, z - 0.010, z - 0.004, _civil(q * 3, K.PAINT))


func _g_hunting_vest(v: int) -> void:
	var c: Color = [ORANGE, ORANGE, W.of(W.GP_CAMO), W.of(W.GP_CAMO, 0.85)][posmod(v, 4)]
	_vest(0.43, c, CHEST.x + 0.004, CHEST.y + 0.004, 0.05)
	var z := CHEST.y + 0.004
	for s: float in [-1.0, 1.0]:
		_pouch(minf(s * 0.03, s * 0.145), maxf(s * 0.03, s * 0.145), 0.03, 0.15, z - 0.012, 0.030, _dim(c, 0.88), DRAB)
		# Loops with shells.
		for q in 4:
			rod(Vector3(s * (0.048 + q * 0.021), 0.205, z), Vector3(s * (0.048 + q * 0.021), 0.250, z), 0.009, _look_as(Color(0.70, 0.12, 0.10), K.PLASTIC), 6)
	front(-0.005, 0.005, 0.0, 0.28, z + 0.0015, WEB)


# ---- to sleep in and on, packed

func _g_sleeping_bag(v: int) -> void:
	var c := _civil(v)
	_roll(Vector3.ZERO, 0.115, 0.225, _look_as(c, K.CLOTH), _look_as([Color(0.72, 0.30, 0.24), Color(0.40, 0.46, 0.60), Color(0.62, 0.56, 0.40)][posmod(v, 3)], K.PLAID), WEB, 13)


func _g_mummy_bag(v: int) -> void:
	_sack(Vector3.ZERO, 0.095, 0.165, _civil(v + 1))


func _g_kids_bag(v: int) -> void:
	var c: Color = [_look_as(Color(0.90, 0.46, 0.62), K.CLOTH), _look_as(Color(0.24, 0.52, 0.80), K.CLOTH), _look_as(Color(0.40, 0.68, 0.34), K.CLOTH), _look_as(Color(0.55, 0.38, 0.70), K.CLOTH)][posmod(v, 4)]
	_roll(Vector3.ZERO, 0.092, 0.17, c, _look_as(Color(0.95, 0.82, 0.30), K.CLOTH), WEB, 12)
	# Stars.
	for q in 5:
		_loft_label(Vector3(-0.13 + q * 0.065, 0.185, 0.0), 0.026, 0.026, _look_as(Color(0.96, 0.90, 0.40), K.PAINT))


func _g_winter_bag(v: int) -> void:
	_sack(Vector3.ZERO, 0.135, 0.225, _civil(v + 5))


func _g_sleep_system(v: int) -> void:
	var c: Color = [W.of(W.GP_CAMO), DRAB, SAND, W.of(W.GP_CAMO, 0.85)][posmod(v, 4)]
	_sack(Vector3.ZERO, 0.150, 0.235, c, false)
	for x: float in [-0.12, 0.0, 0.12]:
		_tube(Vector3(x, 0.150, 0), [Vector2(0.153, -0.013), Vector2(0.153, 0.013)], 11, _dim(DRAB, 0.70))
		box(x - 0.018, x + 0.018, 0.298, 0.308, -0.014, 0.014, GUM)


func _g_bivy(v: int) -> void:
	_roll(Vector3.ZERO, 0.070, 0.16, _army(v + 1), _dim(DRAB, 0.60), _dim(DRAB, 0.66), 10)


func _g_foam_pad(v: int) -> void:
	var c := _look_as([Color(0.18, 0.40, 0.62), Color(0.34, 0.50, 0.26), Color(0.72, 0.36, 0.16), Color(0.40, 0.42, 0.46)][posmod(v, 4)], K.PLASTIC)
	_roll(Vector3.ZERO, 0.088, 0.255, c, _dim(c, 1.25), WEB, 14)


func _g_army_mat(_v: int) -> void:
	_roll(Vector3.ZERO, 0.092, 0.275, _look_as(Color(0.27, 0.30, 0.18), K.PLASTIC), _look_as(Color(0.12, 0.13, 0.10), K.PLASTIC), _dim(DRAB, 0.70), 14)


func _g_air_mattress(v: int) -> void:
	var c := _look_as([Color(0.16, 0.28, 0.50), Color(0.32, 0.36, 0.34)][posmod(v, 2)], K.PLASTIC)
	soft(-0.19, 0.19, 0, 0.13, -0.13, 0.13, 0.04, c)
	soft(-0.185, 0.185, 0.045, 0.085, -0.128, 0.137, 0.02, _dim(c, 1.15))
	_band([Vector3(-0.09, 0.0, 0.139), Vector3(-0.09, 0.132, 0.137), Vector3(-0.09, 0.132, -0.13)], Vector3.RIGHT, 0.025, WEB)
	_band([Vector3(0.09, 0.0, 0.139), Vector3(0.09, 0.132, 0.137), Vector3(0.09, 0.132, -0.13)], Vector3.RIGHT, 0.025, WEB)
	turned(0.14, 0.06, [Vector2(0.018, 0.128), Vector2(0.018, 0.138), Vector2(0, 0.138)], 8, _look_as(Color(0.90, 0.90, 0.90), K.PLASTIC))


func _long_sack(c: Color, long: float, r: float) -> void:
	_tube(Vector3(0, r, 0), [Vector2(0, -long * 0.5), Vector2(r * 0.9, -long * 0.5), Vector2(r, -long * 0.46), Vector2(r, long * 0.42), Vector2(r * 0.4, long * 0.49), Vector2(0, long * 0.5)], 10, c)
	_band([Vector3(-long * 0.36, r * 1.9, 0.0), Vector3(-long * 0.2, r * 2.0 + 0.05, r * 0.6), Vector3(long * 0.2, r * 2.0 + 0.05, r * 0.6), Vector3(long * 0.36, r * 1.9, 0.0)], Vector3.BACK, 0.03, WEB)


func _g_camp_cot(v: int) -> void:
	_long_sack(_civil(v + 1), 0.94, 0.095)


func _g_army_cot(_v: int) -> void:
	soft(-0.49, 0.49, 0.0, 0.10, -0.085, 0.085, 0.035, DRAB)
	soft(-0.49, 0.49, 0.075, 0.17, -0.075, 0.080, 0.035, _dim(DRAB, 0.92))
	for q in 3:
		rod(Vector3(-0.50, 0.045 + 0.04 * q, -0.045 + 0.045 * q), Vector3(0.50, 0.045 + 0.04 * q, -0.045 + 0.045 * q), 0.012, ALU, 6)
	for x: float in [-0.26, 0.26]:
		_band([Vector3(x, 0.0, 0.088), Vector3(x, 0.172, 0.083), Vector3(x, 0.172, -0.078), Vector3(x, 0.0, -0.088)], Vector3.RIGHT, 0.03, _dim(DRAB, 0.66))


func _g_wool_blanket(_v: int) -> void:
	for q in 3:
		soft(-0.21, 0.21, 0.035 * q, 0.035 * (q + 1), -0.155, 0.155 - 0.004 * q, 0.015, BLANKET if q % 2 == 0 else _dim(BLANKET, 0.93))
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.1062, 0.05)), func(): _word("US", 0, 0, 0.10, 0, Color(0.10, 0.10, 0.09, K.PAINT / 255.0)))


func _g_poncho_liner(v: int) -> void:
	var c: Color = W.of(W.GP_CAMO, 0.92) if posmod(v, 2) == 0 else _look_as(DRAB, K.CLOTH)
	for q in 2:
		soft(-0.17, 0.17, 0.04 * q, 0.04 * (q + 1), -0.12, 0.12 - 0.004 * q, 0.018, c if q == 0 else _dim(c, 0.92))
	_band([Vector3(0, 0.0, 0.123), Vector3(0, 0.082, 0.118), Vector3(0, 0.082, -0.12)], Vector3.RIGHT, 0.02, _dim(DRAB, 0.6))


func _g_camp_pillow(v: int) -> void:
	soft(-0.17, 0.17, 0, 0.10, -0.115, 0.115, 0.048, _civil(v + 1))


# ---- shelter, packed

func _g_solo_tent(v: int) -> void:
	_sack(Vector3.ZERO, 0.070, 0.215, _civil(v + 2))


func _g_dome_tent(v: int) -> void:
	_sack(Vector3.ZERO, 0.092, 0.30, _civil(v))
	for q in 2:
		rod(Vector3(-0.26, 0.17, 0.05 - 0.04 * q), Vector3(0.31, 0.17, 0.05 - 0.04 * q), 0.010, ALU, 5)


func _g_cabin_tent(v: int) -> void:
	_long_sack(_civil(v + 1), 1.05, 0.135)
	_loft_label(Vector3(-0.1, 0.271, 0), 0.34, 0.10, _civil(v + 1))


func _g_pup_tent(v: int) -> void:
	var c: Color = [CANVAS, DRAB, W.of(W.GP_CAMO, 0.9)][posmod(v, 3)]
	soft(-0.24, 0.24, 0.0, 0.11, -0.11, 0.11, 0.035, c)
	soft(-0.235, 0.235, 0.09, 0.155, -0.10, 0.10, 0.03, _dim(c, 0.92))
	for q in 3:
		rod(Vector3(-0.27, 0.165, -0.04 + 0.04 * q), Vector3(0.27, 0.165, -0.04 + 0.04 * q), 0.014, _look_as(Color(0.60, 0.46, 0.28), K.PINE), 6)
	for x: float in [-0.14, 0.14]:
		_band([Vector3(x, 0.0, 0.113), Vector3(x, 0.182, 0.10), Vector3(x, 0.182, -0.10), Vector3(x, 0.0, -0.113)], Vector3.RIGHT, 0.022, _dim(DRAB, 0.6))


func _g_crew_tent(v: int) -> void:
	var c: Color = [DRAB, W.of(W.GP_CAMO, 0.9), SAND][posmod(v, 3)]
	soft(-0.55, 0.55, 0.0, 0.34, -0.20, 0.20, 0.10, c)
	for x: float in [-0.33, 0.0, 0.33]:
		_band([Vector3(x, 0.02, 0.198), Vector3(x, 0.20, 0.205), Vector3(x, 0.33, 0.11), Vector3(x, 0.345, 0.0), Vector3(x, 0.33, -0.11), Vector3(x, 0.20, -0.205), Vector3(x, 0.02, -0.198)], Vector3.RIGHT, 0.04, _dim(DRAB, 0.62))
	for q in 3:
		rod(Vector3(-0.60, 0.36, -0.05 + q * 0.05), Vector3(0.60, 0.36, -0.05 + q * 0.05), 0.019, ALU, 6)
	if c.a < 0.99:
		_word("TENT CREW", 0, 0.13, 0.055, 0.2065, STENCIL, 0.5)


func _g_big_dome(v: int) -> void:
	_sack(Vector3.ZERO, 0.125, 0.34, _civil(v))
	for q in 3:
		rod(Vector3(-0.30, 0.235, 0.06 - 0.04 * q), Vector3(0.36, 0.235, 0.06 - 0.04 * q), 0.010, ALU, 5)


func _g_tunnel_tent(v: int) -> void:
	_sack(Vector3.ZERO, 0.105, 0.27, _civil(v + 2))


func _g_frame_tent(v: int) -> void:
	_bundle([_civil(4), ORANGE, _civil(1), _civil(2)][posmod(v, 4)], 0.24, 0.13, ALU)


## Folded canvas with its poles on top, two straps round it.
func _bundle(c: Color, half: float, high: float, poles: Color) -> void:
	soft(-half, half, 0.0, high * 0.7, -half * 0.42, half * 0.42, 0.04, c)
	soft(-half * 0.97, half * 0.97, high * 0.6, high, -half * 0.40, half * 0.40, 0.03, _dim(c, 0.92))
	for q in 3:
		rod(Vector3(-half * 1.1, high + 0.012, -0.04 + 0.04 * q), Vector3(half * 1.1, high + 0.012, -0.04 + 0.04 * q), 0.014, poles, 6)
	for x: float in [-half * 0.58, half * 0.58]:
		_band([Vector3(x, 0.0, half * 0.43), Vector3(x, high + 0.03, half * 0.38), Vector3(x, high + 0.03, -half * 0.38), Vector3(x, 0.0, -half * 0.43)], Vector3.RIGHT, 0.028, RAWHIDE if poles.a != ALU.a else WEB)


func _g_tipi_tent(v: int) -> void:
	_sack(Vector3.ZERO, 0.110, 0.30, [_look_as(Color(0.70, 0.60, 0.42), K.CLOTH), _civil(2), _civil(0)][posmod(v, 3)])


func _g_bell_tent(_v: int) -> void:
	_bundle(FLAX, 0.46, 0.24, _look_as(Color(0.60, 0.46, 0.28), K.PINE))


func _g_wall_tent(_v: int) -> void:
	_bundle(_dim(FLAX, 0.92), 0.50, 0.28, _look_as(Color(0.60, 0.46, 0.28), K.PINE))


func _g_hunting_blind(_v: int) -> void:
	_long_sack(W.of(W.GP_CAMO), 1.10, 0.115)


func _g_canopy(v: int) -> void:
	_long_sack(_civil(v + 1), 1.25, 0.125)
	for x: float in [-0.60]:
		for z: float in [-0.08, 0.08]:
			_barrel(Vector3(x, 0.03, z), [Vector2(0, -0.012), Vector2(0.03, -0.012), Vector2(0.03, 0.012), Vector2(0, 0.012)], 9, GUM)


func _g_arctic_tent(v: int) -> void:
	var c: Color = [DRAB, _look_as(Color(0.86, 0.87, 0.86), K.CLOTH), DRAB][posmod(v, 3)]
	_bundle(c, 0.50, 0.30, ALU)
	_word("ARCTIC", 0, 0.08, 0.06, 0.212, STENCIL if posmod(v, 3) != 1 else _look_as(DRAB, K.PAINT), 0.5)


func _g_tarp(v: int) -> void:
	var c := _look_as([Color(0.14, 0.40, 0.74), Color(0.42, 0.34, 0.22), Color(0.22, 0.42, 0.26), Color(0.70, 0.71, 0.72)][posmod(v, 4)], K.PLASTIC)
	for q in 3:
		soft(-0.17, 0.17, 0.022 * q, 0.022 * (q + 1), -0.13, 0.13 - 0.005 * q, 0.010, c if q % 2 == 0 else _dim(c, 0.88))
	for x: float in [-0.14, 0.14]:
		turned(x, 0.10, [Vector2(0.006, 0.0665), Vector2(0.012, 0.0675)], 8, ALU)


func _g_camo_net(_v: int) -> void:
	var c := W.of(W.GP_CAMO)
	_tube(Vector3(0, 0.16, 0), [Vector2(0, -0.42), Vector2(0.12, -0.42), Vector2(0.16, -0.34), Vector2(0.15, 0.0), Vector2(0.165, 0.32), Vector2(0.11, 0.42), Vector2(0, 0.42)], 11, c)
	for q in 26:
		var a := rng.randf_range(-0.6, PI + 0.6)
		var x := rng.randf_range(-0.40, 0.40)
		var p := Vector3(x, 0.16 + sin(a) * 0.155, cos(a) * 0.155)
		var out := Vector3(rng.randf_range(-0.4, 0.4), sin(a), cos(a)).normalized() * 0.05
		_tri(p + Vector3(-0.03, 0, 0), p + Vector3(0.03, 0, 0), p + out, Vector3(0, cos(a), -sin(a)), _dim(c, rng.randf_range(0.6, 1.0)))
	for x: float in [-0.22, 0.22]:
		_tube(Vector3(x, 0.16, 0), [Vector2(0.17, -0.016), Vector2(0.17, 0.016)], 11, _dim(DRAB, 0.6))


# ---- to sit and eat at, folded

func _g_camp_chair(v: int) -> void:
	_long_sack(_civil(v), 0.92, 0.075)
	for q in 2:
		rod(Vector3(0.44, 0.06 + 0.03 * q, 0.02 - 0.04 * q), Vector3(0.48, 0.06 + 0.03 * q, 0.02 - 0.04 * q), 0.011, GUM, 6)


func _g_camp_stool(v: int) -> void:
	for q in 3:
		rod(Vector3(-0.24, 0.02 + (0.025 if q == 1 else 0.0), -0.025 + 0.025 * q), Vector3(0.24, 0.02 + (0.025 if q == 1 else 0.0), -0.025 + 0.025 * q), 0.012, ALU, 6)
	soft(-0.22, 0.02, 0.02, 0.07, -0.05, 0.05, 0.02, _civil(v))


func _g_camp_table(v: int) -> void:
	soft(-0.30, 0.30, 0, 0.60, -0.035, 0.035, 0.008, _look_as([Color(0.88, 0.88, 0.85), Color(0.36, 0.38, 0.36)][posmod(v, 2)], K.PEBBLED))
	box(-0.302, 0.302, 0.295, 0.305, -0.036, 0.036, ALU, FRONT | BACK)
	bar([Vector3(-0.05, 0.60, 0), Vector3(-0.045, 0.635, 0), Vector3(0.045, 0.635, 0), Vector3(0.05, 0.60, 0)], 0.008, GUM, 5)


# ---- cooking and water

func _g_ice_chest(v: int) -> void:
	var c := _look_as([Color(0.74, 0.14, 0.12), Color(0.12, 0.32, 0.62), Color(0.18, 0.40, 0.28)][posmod(v, 3)], K.PLASTIC)
	soft(-0.27, 0.27, 0, 0.29, -0.17, 0.17, 0.03, c)
	soft(-0.275, 0.275, 0.285, 0.36, -0.175, 0.175, 0.025, _look_as(Color(0.90, 0.90, 0.88), K.PLASTIC))
	for s: float in [-1.0, 1.0]:
		bar([Vector3(s * 0.272, 0.24, -0.09), Vector3(s * 0.295, 0.30, -0.09), Vector3(s * 0.295, 0.30, 0.09), Vector3(s * 0.272, 0.24, 0.09)], 0.009, _look_as(Color(0.90, 0.90, 0.88), K.PLASTIC), 5)
	box(-0.03, 0.03, 0.25, 0.31, 0.172, 0.180, _look_as(Color(0.90, 0.90, 0.88), K.PLASTIC))


## Round, with a blanket cover and a strap.
func _g_canteen(v: int) -> void:
	var c := _look_as([Color(0.44, 0.24, 0.16), Color(0.24, 0.34, 0.46), Color(0.52, 0.48, 0.36)][posmod(v, 3)], K.PLAID)
	_barrel(Vector3(0, 0.095, 0), [Vector2(0, -0.034), Vector2(0.062, -0.034), Vector2(0.095, -0.012), Vector2(0.095, 0.012), Vector2(0.062, 0.034), Vector2(0, 0.034)], 14, c)
	rod(Vector3(0, 0.185, 0), Vector3(0, 0.205, 0), 0.016, ALU, 8)
	turned(0, 0, [Vector2(0.020, 0.203), Vector2(0.020, 0.224), Vector2(0, 0.224)], 9, GUM)
	_band([Vector3(-0.094, 0.10, 0), Vector3(-0.104, 0.18, 0.0), Vector3(-0.05, 0.25, -0.01), Vector3(0.05, 0.25, -0.01), Vector3(0.104, 0.18, 0.0), Vector3(0.094, 0.10, 0)], Vector3.BACK, 0.02, WEB)


func _g_army_canteen(v: int) -> void:
	var c := _army(v)
	turned(0, 0, [Vector2(0, 0), Vector2(0.84, 0), Vector2(1, 0.02), Vector2(1, 0.125), Vector2(0.92, 0.140)], 13, c, 0.066, 0.040, 2.6)
	turned(0, 0, [Vector2(0.88, 0.132), Vector2(0.80, 0.155), Vector2(0.34, 0.180)], 12, _look_as(DRAB, K.PLASTIC), 0.066, 0.040, 2.4)
	turned(0, 0, [Vector2(0.020, 0.176), Vector2(0.020, 0.202), Vector2(0, 0.204)], 9, GUM)
	soft(-0.068, 0.068, 0.085, 0.135, -0.042, 0.043, 0.012, _dim(c, 0.86))
	for x: float in [-0.038, 0.038]:
		turned(x, 0.045, [Vector2(0.006, 0.10), Vector2(0.006, 0.108)], 6, GUM)


func _g_big_canteen(v: int) -> void:
	var c: Color = _army(v)
	soft(-0.088, 0.088, 0, 0.185, -0.045, 0.045, 0.035, c)
	turned(-0.045, 0, [Vector2(0.018, 0.18), Vector2(0.018, 0.215), Vector2(0, 0.216)], 9, GUM)
	_band([Vector3(-0.088, 0.13, 0), Vector3(-0.085, 0.22, -0.02), Vector3(0.0, 0.27, -0.03), Vector3(0.085, 0.22, -0.02), Vector3(0.088, 0.13, 0)], Vector3.BACK, 0.028, _dim(DRAB, 0.76))
	front(-0.05, 0.05, 0.05, 0.11, 0.0455, _dim(c, 0.84))


func _g_thermos(v: int) -> void:
	turned(0, 0, [Vector2(0, 0), Vector2(0.050, 0), Vector2(0.054, 0.01), Vector2(0.054, 0.24), Vector2(0.040, 0.27)], 14, _look_as([Color(0.15, 0.32, 0.22), Color(0.16, 0.22, 0.38), Color(0.60, 0.61, 0.62)][posmod(v, 3)], K.HAMMERED))
	turned(0, 0, [Vector2(0.044, 0.262), Vector2(0.046, 0.34), Vector2(0.042, 0.35), Vector2(0, 0.35)], 14, ALU)
	bar([Vector3(0.052, 0.21, 0), Vector3(0.088, 0.20, 0), Vector3(0.088, 0.09, 0), Vector3(0.052, 0.07, 0)], 0.007, GUM, 5)


func _g_trail_bottle(v: int) -> void:
	var c := _civil(v + 1, K.ENAMEL).lightened(0.25)
	c.a = K.ENAMEL / 255.0
	turned(0, 0, [Vector2(0, 0), Vector2(0.042, 0), Vector2(0.045, 0.008), Vector2(0.045, 0.15), Vector2(0.034, 0.168)], 12, c)
	turned(0, 0, [Vector2(0.036, 0.166), Vector2(0.036, 0.198), Vector2(0, 0.198)], 12, GUM)
	bar([Vector3(0.034, 0.17, 0), Vector3(0.050, 0.19, 0), Vector3(0.036, 0.205, 0)], 0.003, GUM, 4)
	front(-0.012, 0.012, 0.03, 0.13, 0.0452, _look_as(Color(0.94, 0.94, 0.92), K.PAINT))


func _g_water_can(v: int) -> void:
	var c := _look_as([Color(0.32, 0.34, 0.22), Color(0.60, 0.53, 0.38)][posmod(v, 2)], K.PLASTIC)
	soft(-0.17, 0.17, 0, 0.44, -0.085, 0.085, 0.03, c)
	for f: float in [1.0, -1.0]:
		inside(Transform3D(Basis(Vector3.UP, 0.0 if f > 0.0 else PI), Vector3.ZERO), func():
			_lines_of(Vector2(-0.12, 0.08), Vector2(0.12, 0.36), 0.018, 0.0862, 0.0, _dim(c, 0.80))
			_lines_of(Vector2(-0.12, 0.36), Vector2(0.12, 0.08), 0.018, 0.0864, 0.0, _dim(c, 0.80)))
	for z: float in [-0.05, 0.0, 0.05]:
		bar([Vector3(-0.09, 0.43, z), Vector3(-0.07, 0.475, z), Vector3(0.05, 0.475, z), Vector3(0.07, 0.43, z)], 0.009, c, 5)
	turned(0.125, 0, [Vector2(0.036, 0.43), Vector2(0.036, 0.475), Vector2(0, 0.475)], 10, GUM)
	_word("WATER", 0, 0.20, 0.045, 0.0875, _look_as(Color(0.92, 0.90, 0.80), K.PAINT), 0.22)


func _g_water_filter(v: int) -> void:
	turned(0, 0, [Vector2(0, 0), Vector2(0.022, 0), Vector2(0.026, 0.01), Vector2(0.026, 0.11), Vector2(0.014, 0.125), Vector2(0.010, 0.15), Vector2(0, 0.15)], 10, _look_as([Color(0.20, 0.46, 0.70), Color(0.24, 0.25, 0.27)][posmod(v, 2)], K.PLASTIC))
	turned(0, 0, [Vector2(0.0266, 0.03), Vector2(0.0266, 0.09)], 10, _look_as(Color(0.93, 0.93, 0.91), K.PAINT))
	bar([Vector3(0.02, 0.02, 0), Vector3(0.05, 0.012, 0.02), Vector3(0.06, 0.008, 0.06), Vector3(0.02, 0.006, 0.075), Vector3(-0.04, 0.006, 0.05)], 0.005, _look_as(Color(0.80, 0.84, 0.86), K.PLASTIC), 5)


func _g_water_tablets(_v: int) -> void:
	turned(0, 0, [Vector2(0, 0), Vector2(0.018, 0), Vector2(0.018, 0.045), Vector2(0.014, 0.052)], 10, _look_as(Color(0.44, 0.26, 0.12), K.ENAMEL))
	turned(0, 0, [Vector2(0.016, 0.050), Vector2(0.016, 0.064), Vector2(0, 0.064)], 10, _look_as(Color(0.90, 0.90, 0.88), K.PLASTIC))
	turned(0, 0, [Vector2(0.0184, 0.010), Vector2(0.0184, 0.036)], 10, _look_as(Color(0.92, 0.90, 0.80), K.PAINT))


# ---- light and fire

func _g_propane_lantern(_v: int) -> void:
	turned(0, 0, [Vector2(0, 0), Vector2(0.050, 0), Vector2(0.050, 0.095), Vector2(0.034, 0.118), Vector2(0.018, 0.125), Vector2(0.018, 0.140)], 12, REEL_GREEN)
	turned(0, 0, [Vector2(0.050, 0.138), Vector2(0.056, 0.146), Vector2(0.056, 0.156)], 12, ALU)
	turned(0, 0, [Vector2(0.052, 0.156), Vector2(0.056, 0.205), Vector2(0.052, 0.256)], 12, _glass(Color(0.84, 0.86, 0.82)))
	if _on:
		turned(0, 0, [Vector2(0.012, 0.18), Vector2(0.022, 0.205), Vector2(0.010, 0.23)], 7, Color(1.0, 0.95, 0.82, K.AM_LAMP / 255.0))
	turned(0, 0, [Vector2(0.066, 0.256), Vector2(0.066, 0.264), Vector2(0.034, 0.290), Vector2(0.026, 0.300), Vector2(0, 0.302)], 12, REEL_GREEN)
	bar([Vector3(-0.056, 0.258, 0), Vector3(-0.070, 0.31, 0), Vector3(-0.036, 0.36, 0), Vector3(0.036, 0.36, 0), Vector3(0.070, 0.31, 0), Vector3(0.056, 0.258, 0)], 0.0035, ALU, 4)
	_barrel(Vector3(0, 0.145, 0.054), [Vector2(0.012, 0.0), Vector2(0.012, 0.018), Vector2(0, 0.018)], 7, _look_as(Color(0.72, 0.12, 0.10), K.PLASTIC))


func _g_led_lantern(v: int) -> void:
	var c := _look_as([Color(0.18, 0.19, 0.20), Color(0.78, 0.40, 0.10), Color(0.20, 0.36, 0.54)][posmod(v, 3)], K.PLASTIC)
	turned(0, 0, [Vector2(0, 0), Vector2(0.052, 0), Vector2(0.056, 0.01), Vector2(0.050, 0.060)], 12, c)
	turned(0, 0, [Vector2(0.042, 0.060), Vector2(0.042, 0.165)], 12, _glass(Color(0.88, 0.90, 0.92)))
	turned(0, 0, [Vector2(0.052, 0.163), Vector2(0.054, 0.180), Vector2(0.038, 0.196), Vector2(0, 0.198)], 12, c)
	for q in 3:
		var d := Vector3(cos(TAU * q / 3.0 + 0.5), 0, sin(TAU * q / 3.0 + 0.5)) * 0.049
		rod(d + Vector3.UP * 0.058, d + Vector3.UP * 0.168, 0.004, c, 4)
	bar([Vector3(-0.045, 0.185, 0), Vector3(-0.045, 0.23, 0), Vector3(0.045, 0.23, 0), Vector3(0.045, 0.185, 0)], 0.004, ALU, 4)
	front(-0.010, 0.010, 0.022, 0.040, 0.0545, _look_as(Color(0.80, 0.14, 0.10), K.PLASTIC))


## With a wick, a globe of glass and pipes on both sides.
func _g_storm_lantern(v: int) -> void:
	var c := _look_as([Color(0.62, 0.12, 0.10), Color(0.15, 0.24, 0.42), Color(0.54, 0.55, 0.56), Color(0.14, 0.30, 0.18)][posmod(v, 4)], K.ENAMEL)
	turned(0, 0, [Vector2(0, 0), Vector2(0.076, 0), Vector2(0.080, 0.012), Vector2(0.076, 0.050), Vector2(0.040, 0.064), Vector2(0.034, 0.085)], 12, c)
	turned(0, 0, [Vector2(0.034, 0.085), Vector2(0.052, 0.125), Vector2(0.050, 0.155), Vector2(0.032, 0.190)], 12, _glass(Color(0.86, 0.86, 0.78)))
	if _on:
		turned(0, 0, [Vector2(0.006, 0.095), Vector2(0.014, 0.115), Vector2(0.0, 0.150)], 6, Color(1.0, 0.80, 0.42, K.AM_LAMP / 255.0))
	turned(0, 0, [Vector2(0.036, 0.188), Vector2(0.044, 0.200), Vector2(0.030, 0.232), Vector2(0.044, 0.240), Vector2(0.026, 0.256), Vector2(0, 0.258)], 12, c)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(s * 0.066, 0.050, 0), Vector3(s * 0.082, 0.085, 0), Vector3(s * 0.078, 0.205, 0), Vector3(s * 0.034, 0.232, 0)], 0.0075, c, 6)
	bar([Vector3(-0.079, 0.17, 0), Vector3(-0.068, 0.29, 0), Vector3(-0.02, 0.335, 0), Vector3(0.02, 0.335, 0), Vector3(0.068, 0.29, 0), Vector3(0.079, 0.17, 0)], 0.0028, ALU, 4)


func _g_candle_lantern(_v: int) -> void:
	var brass := Color(0.76, 0.60, 0.28, K.BRUSHED / 255.0)
	turned(0, 0, [Vector2(0, 0), Vector2(0.026, 0), Vector2(0.026, 0.045)], 10, brass)
	turned(0, 0, [Vector2(0.024, 0.045), Vector2(0.024, 0.115)], 10, _glass(Color(0.90, 0.86, 0.74)))
	turned(0, 0, [Vector2(0.028, 0.113), Vector2(0.028, 0.128), Vector2(0.012, 0.140), Vector2(0, 0.140)], 10, brass)
	bar([Vector3(-0.026, 0.12, 0), Vector3(-0.022, 0.18, 0), Vector3(0.022, 0.18, 0), Vector3(0.026, 0.12, 0)], 0.002, brass, 4)


func _g_headlamp(v: int) -> void:
	var c := _civil(v)
	_hoop(0.012, 0.024, 0.085, 0.095, c, 16)
	soft(-0.032, 0.032, 0.0, 0.050, 0.088, 0.122, 0.010, GUM)
	_barrel(Vector3(0, 0.027, 0.120), [Vector2(0.020, 0.0), Vector2(0.021, 0.010), Vector2(0.017, 0.010)], 10, ALU)
	_barrel(Vector3(0, 0.027, 0.120), [Vector2(0.017, 0.007), Vector2(0, 0.007)], 10, _glass(Color(0.92, 0.94, 0.96)))


## With its head at a right angle, to clip on a brace.
func _g_angle_light(v: int) -> void:
	var c: Color = _look_as([DRAB, SAND, DRAB][posmod(v, 3)], K.PLASTIC)
	turned(0, 0, [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.023, 0.01), Vector2(0.022, 0.15)], 10, c)
	soft(-0.026, 0.026, 0.145, 0.205, -0.024, 0.030, 0.010, c)
	_barrel(Vector3(0, 0.176, 0.028), [Vector2(0.024, 0.0), Vector2(0.032, 0.012), Vector2(0.032, 0.028), Vector2(0.027, 0.028)], 12, c)
	_barrel(Vector3(0, 0.176, 0.028), [Vector2(0.027, 0.024), Vector2(0, 0.022)], 12, _glass(Color(0.94, 0.92, 0.84)))
	box(-0.009, 0.009, 0.08, 0.175, -0.036, -0.032, _look_as(Color(0.20, 0.20, 0.18), K.BRUSHED))


func _g_glow_stick(v: int) -> void:
	var c: Color = Gear.GLOWS[posmod(v, Gear.GLOWS.size())]
	_tube(Vector3(0, 0.009, 0), [Vector2(0, -0.075), Vector2(0.008, -0.075), Vector2(0.009, -0.06), Vector2(0.009, 0.066), Vector2(0.006, 0.072)], 8, Color(c, K.AM_LAMP / 255.0) if _on else Color(c.lerp(Color(0.7, 0.72, 0.68), 0.55), K.ENAMEL / 255.0))
	_tube(Vector3(0, 0.009, 0), [Vector2(0.007, 0.070), Vector2(0.007, 0.084), Vector2(0, 0.084)], 8, _look_as(Color(0.90, 0.90, 0.88), K.PLASTIC))


func _g_fire_steel(v: int) -> void:
	_tube(Vector3(0, 0.008, 0), [Vector2(0, -0.045), Vector2(0.008, -0.045), Vector2(0.008, -0.005), Vector2(0.0045, -0.003), Vector2(0.0045, 0.045), Vector2(0, 0.045)], 7, _civil(v, K.PLASTIC))
	box(-0.03, 0.025, 0, 0.003, 0.018, 0.030, DARK_BLADE)
	bar([Vector3(-0.045, 0.008, 0), Vector3(-0.055, 0.004, 0.012), Vector3(-0.03, 0.003, 0.024)], 0.002, ORANGE, 4)


# ---- blades and tools (lying along x)

## A blade from x0 to x1 with its edge at -z: `high` wide, a point at the end. belly: how far before its end it starts to narrow.
func _edge(x0: float, x1: float, high: float, thick: float, c: Color, belly := 0.05, z := 0.0, y := 0.01) -> void:
	var a := [Vector2(x0, z - high * 0.5), Vector2(x1 - belly, z - high * 0.5), Vector2(x1, z + high * 0.36), Vector2(x1 - belly * 0.6, z + high * 0.5), Vector2(x0, z + high * 0.5)]
	for s: float in [-1.0, 1.0]:
		var pts := a.map(func(p): return Vector3(p.x, y + s * thick * 0.5, p.y))
		quad(pts[0], pts[1], pts[3], pts[4], Vector3(0, s, 0), c, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
		_tri(pts[1], pts[2], pts[3], Vector3(0, s, 0), c)
	for q in 5:
		var p: Vector2 = a[q]
		var o: Vector2 = a[(q + 1) % 5]
		var n := Vector3(o.y - p.y, 0, p.x - o.x).normalized()
		quad(Vector3(p.x, y - thick * 0.5, p.y), Vector3(o.x, y - thick * 0.5, o.y), Vector3(o.x, y + thick * 0.5, o.y), Vector3(p.x, y + thick * 0.5, p.y), -n, _dim(c, 1.15), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.01), Vector2(0, 0.01))


## A handle of rings.
func _hilt(x0: float, x1: float, r: float, c: Color, y := 0.01) -> void:
	var profile := [Vector2(0, x0), Vector2(r, x0)]
	var n := 6
	for q in n:
		profile.append(Vector2(r * (1.0 if q % 2 == 0 else 0.88), lerpf(x0, x1, (q + 0.5) / n)))
	profile.append_array([Vector2(r, x1), Vector2(0, x1)])
	_tube(Vector3(0, y, 0), profile, 8, c, 0.72, 1.0)


func _g_folding_shovel(v: int) -> void:
	var c := _look_as([Color(0.20, 0.22, 0.17), Color(0.14, 0.14, 0.15)][posmod(v, 2)], K.PAINT)
	# The blade: a hollow plate with a point.
	var mid := [Vector2(0.10, 0.0), Vector2(0.14, 0.074), Vector2(0.25, 0.076), Vector2(0.31, 0.0)]
	for s: float in [-1.0, 1.0]:
		for q in 3:
			var p: Vector2 = mid[q]
			var o: Vector2 = mid[q + 1]
			quad(Vector3(p.x, 0.010, 0), Vector3(o.x, 0.010, 0), Vector3(o.x, 0.026, s * o.y), Vector3(p.x, 0.026, s * p.y), Vector3(0, 1, -s * 0.2).normalized(), c, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
	quad(Vector3(0.14, 0.0262, -0.074), Vector3(0.25, 0.0262, -0.076), Vector3(0.262, 0.0262, -0.062), Vector3(0.14, 0.0262, -0.066), Vector3.UP, _look_as(Color(0.62, 0.63, 0.64), K.BRUSHED), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.01), Vector2(0, 0.01))
	_tube(Vector3(0, 0.016, 0), [Vector2(0.015, 0.06), Vector2(0.017, 0.08), Vector2(0.017, 0.105), Vector2(0.010, 0.118)], 8, c)
	rod(Vector3(-0.22, 0.014, 0), Vector3(0.07, 0.014, 0), 0.0125, c, 8)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(-0.215, 0.014, 0), Vector3(-0.245, 0.014, s * 0.045), Vector3(-0.29, 0.014, s * 0.050)], 0.009, c, 6)
	rod(Vector3(-0.29, 0.014, -0.050), Vector3(-0.29, 0.014, 0.050), 0.0115, GUM, 7)


func _g_machete(_v: int) -> void:
	_edge(-0.12, 0.34, 0.052, 0.003, BLADE, 0.07, 0.004)
	_hilt(-0.255, -0.12, 0.016, GUM)


## Handles of kitchen knives: black, wood or red, and three rivets.
func _handle_riveted(x0: float, x1: float, v: int, half := 0.011) -> void:
	var c: Color = [GUM, _look_as(Color(0.45, 0.28, 0.15), K.PLASTIC), _look_as(Color(0.70, 0.12, 0.10), K.PLASTIC)][posmod(v, 3)]
	soft(x0, x1, 0.002, 0.018, -half, half, 0.004, c)
	soft(x0, x0 + 0.018, 0.002, 0.018, -half, half + 0.004, 0.004, c)
	for q in 3:
		var x := lerpf(x0 + 0.016, x1 - 0.012, q / 2.0)
		box(x - 0.0022, x + 0.0022, 0.0175, 0.0188, -0.0022, 0.0022, ALU)


## The teeth of a bread knife or a saw: little points along the edge.
func _teeth(x0: float, x1: float, z: float, n: int, c: Color, deep := 0.003) -> void:
	for q in n:
		var a := lerpf(x0, x1, float(q) / n)
		var o := lerpf(x0, x1, float(q + 1) / n)
		for s: float in [-1.0, 1.0]:
			_tri(Vector3(a, 0.01 + s * 0.0012, z), Vector3((a + o) * 0.5, 0.01, z + deep), Vector3(o, 0.01 + s * 0.0012, z), Vector3(0, s, 0), c)


## A blade of any outline. points: x and z, one after the other round it, bulging outward.
func _outline_blade(points: Array, thick: float, c: Color, y := 0.01) -> void:
	var mid := Vector2.ZERO
	for p: Vector2 in points:
		mid += p / points.size()
	for q in points.size():
		var a: Vector2 = points[q]
		var b: Vector2 = points[(q + 1) % points.size()]
		for s: float in [-1.0, 1.0]:
			_tri(Vector3(mid.x, y + s * thick * 0.5, mid.y), Vector3(a.x, y + s * thick * 0.5, a.y), Vector3(b.x, y + s * thick * 0.5, b.y), Vector3(0, s, 0), c)
		var n := Vector2(b.y - a.y, a.x - b.x).normalized()
		if n.dot(a - mid) < 0.0:
			n = -n
		quad(Vector3(a.x, y - thick * 0.5, a.y), Vector3(b.x, y - thick * 0.5, b.y), Vector3(b.x, y + thick * 0.5, b.y), Vector3(a.x, y + thick * 0.5, a.y), Vector3(n.x, 0, n.y), _dim(c, 1.15), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.01), Vector2(0, 0.01))


func _g_kitchen_knife(v: int) -> void:
	_outline_blade([Vector2(-0.02, -0.016), Vector2(0.10, -0.016), Vector2(0.185, 0.008), Vector2(0.15, 0.022), Vector2(0.08, 0.029), Vector2(-0.015, 0.029)], 0.003, BLADE)
	_handle_riveted(-0.145, -0.02, v)


func _g_bread_knife(v: int) -> void:
	_outline_blade([Vector2(-0.02, -0.013), Vector2(0.18, -0.013), Vector2(0.205, 0.002), Vector2(0.200, 0.013), Vector2(-0.015, 0.013)], 0.0025, BLADE)
	_teeth(0.0, 0.195, 0.013, 16, BLADE, 0.0035)
	_handle_riveted(-0.145, -0.02, v)


func _g_carving_knife(v: int) -> void:
	_outline_blade([Vector2(-0.02, -0.010), Vector2(0.17, -0.010), Vector2(0.225, 0.006), Vector2(0.17, 0.013), Vector2(-0.015, 0.014)], 0.0025, BLADE)
	_handle_riveted(-0.145, -0.02, v)


func _g_boning_knife(v: int) -> void:
	_outline_blade([Vector2(-0.02, -0.010), Vector2(0.06, -0.006), Vector2(0.145, -0.007), Vector2(0.11, 0.006), Vector2(0.03, 0.008), Vector2(-0.015, 0.016)], 0.0025, BLADE)
	_handle_riveted(-0.14, -0.02, v)


func _g_paring_knife(v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.008), Vector2(0.045, -0.007), Vector2(0.085, 0.005), Vector2(0.055, 0.010), Vector2(-0.008, 0.011)], 0.0022, BLADE)
	_handle_riveted(-0.105, -0.01, v, 0.009)


func _g_steak_knife(v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.008), Vector2(0.09, -0.008), Vector2(0.120, -0.004), Vector2(0.095, 0.008), Vector2(-0.008, 0.008)], 0.0022, BLADE)
	_teeth(0.015, 0.090, 0.008, 9, BLADE, 0.0022)
	_handle_riveted(-0.115, -0.01, v + 1, 0.009)


func _g_cleaver(v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.030), Vector2(0.165, -0.030), Vector2(0.170, 0.055), Vector2(-0.005, 0.058)], 0.005, BLADE)
	# The bright edge, and the hole to hang it by.
	box(-0.004, 0.169, 0.0068, 0.0132, 0.046, 0.0545, ALU)
	for y: float in [0.0070, 0.0130]:
		turned(0.150, -0.014, [Vector2(0, y - 0.0003), Vector2(0.006, y - 0.0003), Vector2(0.006, y + 0.0003), Vector2(0, y + 0.0003)], 8, GUM)
	_handle_riveted(-0.145, -0.01, v + 1, 0.013)


func _g_pocket_knife(v: int) -> void:
	var c := _look_as([Color(0.75, 0.10, 0.09), Color(0.10, 0.22, 0.42), Color(0.12, 0.30, 0.16), Color(0.45, 0.28, 0.15)][posmod(v, 4)], K.PLASTIC)
	soft(-0.045, 0.045, 0.001, 0.008, -0.010, 0.010, 0.0035, c)
	soft(-0.045, 0.045, 0.012, 0.019, -0.010, 0.010, 0.0035, c)
	box(-0.041, 0.041, 0.008, 0.012, -0.0085, 0.0085, BLADE)
	_outline_blade([Vector2(0.036, -0.007), Vector2(0.085, -0.006), Vector2(0.103, 0.002), Vector2(0.085, 0.007), Vector2(0.036, 0.007)], 0.0025, BLADE)
	box(-0.012, 0.000, 0.0188, 0.0196, -0.0018, 0.0018, ALU)
	box(-0.0078, -0.0042, 0.0188, 0.0196, -0.006, 0.006, ALU)


func _g_folding_knife(v: int) -> void:
	var c: Color = [RAWHIDE, GUM, _look_as(Color(0.28, 0.32, 0.20), K.PLASTIC), _look_as(Color(0.35, 0.36, 0.38), K.BRUSHED)][posmod(v, 4)]
	soft(-0.115, 0.0, 0.003, 0.017, -0.012, 0.012, 0.004, c)
	for x: float in [-0.121, -0.012]:
		soft(x, x + 0.016, 0.0025, 0.0175, -0.0125, 0.0125, 0.003, ALU)
	_outline_blade([Vector2(0.0, -0.010), Vector2(0.055, -0.009), Vector2(0.090, 0.002), Vector2(0.062, 0.011), Vector2(0.006, 0.012)], 0.003, BLADE)
	box(0.020, 0.032, 0.0112, 0.0124, -0.0065, -0.0035, GUM)


func _g_bushcraft_knife(v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.013), Vector2(0.095, -0.013), Vector2(0.118, 0.003), Vector2(0.090, 0.014), Vector2(-0.008, 0.014)], 0.0045, BLADE)
	_hilt(-0.125, -0.01, 0.0155, [_look_as(Color(0.62, 0.42, 0.22), K.PLASTIC), ORANGE, _look_as(Color(0.28, 0.32, 0.20), K.PLASTIC)][posmod(v, 3)])
	turned(-0.112, 0, [Vector2(0.003, 0.018), Vector2(0.006, 0.018), Vector2(0.006, 0.0215), Vector2(0.003, 0.0215)], 8, ALU)


## A round belly to skin with, and a hook on the back to open the hide.
func _g_skinning_knife(v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.012), Vector2(0.060, -0.014), Vector2(0.095, 0.002), Vector2(0.080, 0.021), Vector2(0.040, 0.026), Vector2(-0.008, 0.014)], 0.004, BLADE)
	_outline_blade([Vector2(0.058, -0.013), Vector2(0.050, -0.025), Vector2(0.063, -0.022), Vector2(0.078, -0.007)], 0.004, BLADE)
	_hilt(-0.115, -0.01, 0.0145, [RAWHIDE, _look_as(Color(0.76, 0.68, 0.52), K.PLASTIC), ORANGE][posmod(v, 3)])


## Long, thin and bent up a little.
func _g_fillet_knife(v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.009), Vector2(0.09, -0.006), Vector2(0.185, -0.015), Vector2(0.13, 0.004), Vector2(0.05, 0.009), Vector2(-0.008, 0.010)], 0.0018, BLADE)
	box(-0.014, -0.008, 0.003, 0.017, -0.014, 0.017, ALU)
	_hilt(-0.135, -0.014, 0.0145, [_look_as(Color(0.60, 0.40, 0.20), K.PLASTIC), _look_as(Color(0.10, 0.28, 0.55), K.PLASTIC), GUM][posmod(v, 3)])


## Two edges and a point, small enough for a boot.
func _g_boot_knife(_v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.010), Vector2(0.060, -0.010), Vector2(0.105, 0.0), Vector2(0.060, 0.010), Vector2(-0.01, 0.010)], 0.0045, DARK_BLADE)
	box(-0.005, 0.085, 0.0072, 0.0128, -0.0012, 0.0012, BLADE)
	box(-0.016, -0.009, 0.003, 0.017, -0.022, 0.022, DARK_BLADE)
	_hilt(-0.098, -0.016, 0.0115, GUM)


func _g_tanto_knife(v: int) -> void:
	_outline_blade([Vector2(-0.01, -0.013), Vector2(0.150, -0.013), Vector2(0.158, -0.008), Vector2(0.128, 0.015), Vector2(-0.008, 0.015)], 0.005, DARK_BLADE)
	box(-0.006, 0.126, 0.0070, 0.0130, 0.0105, 0.0148, BLADE)
	box(-0.016, -0.009, 0.002, 0.018, -0.018, 0.022, DARK_BLADE)
	_hilt(-0.135, -0.016, 0.0155, [GUM, _look_as(Color(0.55, 0.46, 0.32), K.PLASTIC), _look_as(Color(0.28, 0.32, 0.20), K.PLASTIC)][posmod(v, 3)])


## From the first world war: brass knuckles with a dagger in them.
func _g_trench_knife(_v: int) -> void:
	var brass := Color(0.70, 0.54, 0.27, K.BRUSHED / 255.0)
	_outline_blade([Vector2(-0.01, -0.012), Vector2(0.110, -0.012), Vector2(0.170, 0.0), Vector2(0.110, 0.012), Vector2(-0.01, 0.012)], 0.005, BLADE)
	soft(-0.125, -0.008, 0.002, 0.018, -0.013, 0.010, 0.004, brass)
	soft(-0.125, -0.008, 0.004, 0.016, 0.034, 0.042, 0.003, brass)
	for q in 5:
		var x := lerpf(-0.121, -0.012, q / 4.0)
		soft(x - 0.004, x + 0.004, 0.004, 0.016, 0.008, 0.036, 0.002, brass)
	for q in 4:
		var x := lerpf(-0.121, -0.012, (q + 0.5) / 4.0)
		_outline_blade([Vector2(x - 0.006, 0.041), Vector2(x, 0.049), Vector2(x + 0.006, 0.041)], 0.009, brass)
	soft(-0.136, -0.124, 0.003, 0.017, -0.009, 0.006, 0.003, brass)


## A claw with a ring for the finger.
func _g_karambit(v: int) -> void:
	var c: Color = [GUM, _look_as(Color(0.55, 0.46, 0.32), K.PLASTIC), _look_as(Color(0.60, 0.10, 0.10), K.PLASTIC)][posmod(v, 3)]
	var last := [Vector2(0.0, -0.011), Vector2(0.0, 0.012)]
	for q in 5:
		# Along a bend that gets narrower.
		var t := (q + 1) / 5.0
		var mid := Vector2(0.086 * sin(t * 1.35), 0.055 * (1.0 - cos(t * 1.35)))
		var across := Vector2(-sin(t * 1.35), cos(t * 1.35)) * 0.0115 * (1.0 - t * 0.96)
		var next := [mid - across, mid + across]
		_outline_blade([last[0], next[0], next[1], last[1]], 0.0035, DARK_BLADE)
		last = next
	soft(-0.052, 0.004, 0.003, 0.017, -0.012, 0.013, 0.004, c)
	inside(Transform3D(Basis(Vector3.UP, 0.35), Vector3(-0.048, 0, 0)), func(): soft(-0.045, 0.004, 0.003, 0.017, -0.012, 0.012, 0.004, c))
	turned(-0.102, 0.022, [Vector2(0.011, 0.006), Vector2(0.016, 0.006), Vector2(0.016, 0.014), Vector2(0.011, 0.014)], 12, DARK_BLADE)


func _g_hunting_knife(_v: int) -> void:
	_edge(-0.015, 0.115, 0.031, 0.004, BLADE, 0.045)
	box(-0.021, -0.014, 0.002, 0.018, -0.022, 0.022, ALU)
	_hilt(-0.130, -0.021, 0.0145, RAWHIDE)


func _g_combat_knife(_v: int) -> void:
	_edge(-0.02, 0.155, 0.030, 0.004, DARK_BLADE, 0.045)
	box(-0.026, -0.019, 0.002, 0.018, -0.030, 0.030, DARK_BLADE)
	_hilt(-0.145, -0.026, 0.0145, RAWHIDE)
	_tube(Vector3(0, 0.01, 0), [Vector2(0, -0.158), Vector2(0.0145, -0.158), Vector2(0.0145, -0.145)], 8, DARK_BLADE, 0.72)


func _g_bayonet(_v: int) -> void:
	_edge(-0.02, 0.165, 0.028, 0.005, DARK_BLADE, 0.055)
	box(-0.026, -0.019, 0.002, 0.018, -0.022, 0.046, DARK_BLADE)
	_barrel(Vector3(-0.0225, 0.010, 0.046), [Vector2(0.012, -0.012), Vector2(0.012, 0.012)], 8, DARK_BLADE)
	_hilt(-0.14, -0.026, 0.016, _look_as(Color(0.22, 0.24, 0.16), K.PLASTIC))


func _g_survival_knife(v: int) -> void:
	_edge(-0.01, 0.125, 0.034, 0.004, BLADE, 0.05)
	for q in 6:
		box(0.012 + q * 0.010, 0.017 + q * 0.010, 0.008, 0.012, 0.015, 0.021, BLADE)
	_hilt(-0.125, -0.01, 0.0155, [ORANGE, GUM, _look_as(DRAB, K.PLASTIC)][posmod(v, 3)])


func _g_multitool(_v: int) -> void:
	for s: float in [-1.0, 1.0]:
		soft(-0.05, 0.05, 0, 0.018, s * 0.011 - 0.0095, s * 0.011 + 0.0095, 0.004, BLADE)
	for q in 3:
		box(-0.035 + 0.004 * q, 0.042, 0.018, 0.0215, -0.014 + q * 0.011, -0.012 + q * 0.011, DARK_BLADE)
	turned(-0.044, 0, [Vector2(0.006, 0.018), Vector2(0.006, 0.021), Vector2(0, 0.021)], 7, DARK_BLADE)


func _g_tomahawk(v: int) -> void:
	rod(Vector3(-0.20, 0.014, 0), Vector3(0.20, 0.014, 0), 0.0125, [GUM, _look_as(Color(0.52, 0.36, 0.20), K.PLASTIC)][posmod(v, 2)], 7)
	box(0.145, 0.185, 0.003, 0.025, -0.022, 0.030, DARK_BLADE)
	for y: float in [0.010, 0.018]:
		quad(Vector3(0.150, y, 0.03), Vector3(0.180, y, 0.03), Vector3(0.205, 0.014, 0.105), Vector3(0.125, 0.014, 0.105), Vector3(0, signf(y - 0.014), 0), DARK_BLADE, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
		_tri(Vector3(0.152, y, -0.022), Vector3(0.178, y, -0.022), Vector3(0.165, 0.014, -0.085), Vector3(0, signf(y - 0.014), 0), DARK_BLADE)


func _g_folding_saw(v: int) -> void:
	soft(-0.19, 0.02, 0, 0.024, -0.018, 0.018, 0.008, [ORANGE, _civil(2, K.PLASTIC)][posmod(v, 2)])
	_edge(0.02, 0.20, 0.026, 0.002, BLADE, 0.02, 0.0, 0.012)
	for q in 9:
		box(0.032 + q * 0.018, 0.040 + q * 0.018, 0.0115, 0.0125, -0.018, -0.013, BLADE)


func _dial(r: float, y: float) -> void:
	turned(0, 0, [Vector2(r, y), Vector2(0, y)], 14, _look_as(Color(0.93, 0.92, 0.86), K.PAINT))
	for q in 8:
		var d := Vector3(sin(TAU * q / 8.0), 0, cos(TAU * q / 8.0))
		rod(Vector3(0, y + 0.0005, 0) + d * r * 0.76, Vector3(0, y + 0.0005, 0) + d * r * (0.92 if q % 2 == 0 else 0.84), 0.0007, GUM, 3)
	for s: float in [1.0, -1.0]:
		_tri(Vector3(-r * 0.10, y + 0.002, 0), Vector3(r * 0.10, y + 0.002, 0), Vector3(0, y + 0.002, -s * r * 0.72), Vector3.UP, _look_as(Color(0.80, 0.10, 0.08) if s > 0.0 else Color(0.16, 0.16, 0.18), K.PAINT))


func _g_compass(v: int) -> void:
	soft(-0.030, 0.030, 0, 0.006, -0.055, 0.045, 0.003, _look_as(Color(0.82, 0.86, 0.86), K.ENAMEL))
	turned(0, 0, [Vector2(0.027, 0.006), Vector2(0.027, 0.012), Vector2(0.023, 0.012)], 14, _civil(v, K.PLASTIC))
	inside(Transform3D(Basis(Vector3.UP, 0.7), Vector3.ZERO), func(): _dial(0.023, 0.010))
	bar([Vector3(0, 0.004, 0.045), Vector3(0.02, 0.003, 0.08), Vector3(-0.015, 0.003, 0.10), Vector3(0, 0.004, 0.045)], 0.0018, ORANGE, 4)


## Its lid stands open, with the slot to aim through.
func _g_army_compass(_v: int) -> void:
	var c := _look_as(Color(0.24, 0.26, 0.17), K.PAINT)
	turned(0, 0, [Vector2(0, 0), Vector2(0.030, 0), Vector2(0.032, 0.004), Vector2(0.032, 0.014), Vector2(0.027, 0.014)], 14, c)
	inside(Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO), func(): _dial(0.027, 0.0125))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.010, -0.032)), func():
		for s: float in [-1.0, 1.0]:
			box(minf(s * 0.004, s * 0.030), maxf(s * 0.004, s * 0.030), 0, 0.056, -0.003, 0.003, c)
		box(-0.030, 0.030, 0.050, 0.060, -0.003, 0.003, c))
	turned(0, 0.044, [Vector2(0.008, 0), Vector2(0.013, 0), Vector2(0.013, 0.004), Vector2(0.008, 0.004)], 9, c)


func _g_trail_map(_v: int) -> void:
	soft(-0.055, 0.055, 0, 0.008, -0.11, 0.11, 0.003, _look_as(Color(0.90, 0.88, 0.80), K.PAPER_EDGES))
	print_top(-0.055, 0.055, -0.11, 0.11, 0.0085, Color(1, 1, 1, K.MAP / 255.0))


func _g_field_manual(_v: int) -> void:
	box(-0.055, 0.055, 0, 0.022, -0.085, 0.085, _look_as(Color(0.88, 0.85, 0.74), K.PAPER_EDGES), SIDES)
	flat(-0.056, 0.056, -0.086, 0.086, 0.0225, _look_as(Color(0.36, 0.38, 0.26), K.PAINT))
	flat(-0.056, 0.056, -0.086, 0.086, 0.0, _look_as(Color(0.36, 0.38, 0.26), K.PAINT), false)
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0232, 0)), func():
		_word("SURVIVAL", 0, 0.035, 0.016, 0, GUM, 0.095)
		_word("FM 21-76", 0, 0.012, 0.009, 0, GUM, 0.06)
		_word("DON'T DIE", 0, -0.055, 0.010, 0, GUM, 0.07))


## A hank, tied round its middle.
func _g_paracord(v: int) -> void:
	var c: Color = [_look_as(DRAB, K.KNIT), _look_as(ORANGE, K.KNIT), _look_as(WEB, K.KNIT), _look_as(COYOTE, K.KNIT)][posmod(v, 4)]
	for q in 3:
		bar([Vector3(-0.085, 0.012 + q * 0.010, -0.018), Vector3(-0.095, 0.012 + q * 0.010, 0.0), Vector3(-0.085, 0.012 + q * 0.010, 0.018), Vector3(0.085, 0.012 + q * 0.010, 0.018), Vector3(0.095, 0.012 + q * 0.010, 0.0), Vector3(0.085, 0.012 + q * 0.010, -0.018), Vector3(-0.085, 0.012 + q * 0.010, -0.018)], 0.008, c if q != 1 else _dim(c, 0.85), 5)
	_tube(Vector3(0, 0.022, 0), [Vector2(0.026, -0.022), Vector2(0.028, -0.01), Vector2(0.026, 0.0), Vector2(0.028, 0.01), Vector2(0.026, 0.022)], 8, _dim(c, 0.92), 0.85)


func _g_carabiner(v: int) -> void:
	var c := _civil(v, K.BRUSHED)
	bar([Vector3(-0.045, 0.005, 0.012), Vector3(-0.038, 0.005, 0.024), Vector3(0.036, 0.005, 0.020), Vector3(0.045, 0.005, 0.008), Vector3(0.040, 0.005, -0.018), Vector3(0.024, 0.005, -0.022)], 0.005, c, 6)
	bar([Vector3(-0.045, 0.005, 0.012), Vector3(-0.040, 0.005, -0.012), Vector3(-0.026, 0.005, -0.022)], 0.005, c, 6)
	rod(Vector3(-0.026, 0.005, -0.022), Vector3(0.026, 0.005, -0.022), 0.0036, ALU, 5)


func _g_whistle(v: int) -> void:
	var c: Color = [ORANGE, _look_as(Color(0.86, 0.72, 0.12), K.PLASTIC), ALU][posmod(v, 3)]
	_barrel(Vector3(-0.012, 0.013, 0), [Vector2(0, -0.010), Vector2(0.013, -0.010), Vector2(0.013, 0.010), Vector2(0, 0.010)], 10, c)
	box(-0.012, 0.028, 0.014, 0.026, -0.009, 0.009, c)
	bar([Vector3(-0.024, 0.016, 0), Vector3(-0.045, 0.004, 0.015), Vector3(-0.03, 0.003, 0.04), Vector3(0.01, 0.003, 0.035)], 0.002, WEB, 4)


func _g_signal_mirror(_v: int) -> void:
	soft(-0.038, 0.038, 0, 0.005, -0.025, 0.025, 0.002, ALU)
	flat(-0.035, 0.035, -0.022, 0.022, 0.0055, Color(0.80, 0.88, 0.92, K.ENAMEL / 255.0))
	turned(0, 0, [Vector2(0.005, 0.0060), Vector2(0, 0.0060)], 8, GUM)


func _g_bear_spray(_v: int) -> void:
	turned(0, 0, [Vector2(0, 0), Vector2(0.026, 0), Vector2(0.026, 0.155), Vector2(0.018, 0.172)], 11, _look_as(Color(0.12, 0.12, 0.13), K.ENAMEL))
	turned(0, 0, [Vector2(0.0264, 0.03), Vector2(0.0264, 0.115)], 11, _look_as(Color(0.90, 0.34, 0.10), K.PAINT))
	_word("BEAR", 0, 0.065, 0.014, 0.0282, _look_as(Color(0.96, 0.94, 0.88), K.PAINT), 0.030)
	soft(-0.016, 0.016, 0.170, 0.205, -0.014, 0.022, 0.006, ORANGE)
	bar([Vector3(0, 0.20, -0.012), Vector3(0, 0.19, -0.035), Vector3(0, 0.15, -0.032)], 0.004, GUM, 5)


func _g_walkie_talkie(v: int) -> void:
	var c := _look_as([Color(0.86, 0.66, 0.10), Color(0.15, 0.15, 0.16), Color(0.24, 0.40, 0.56)][posmod(v, 3)], K.PLASTIC)
	soft(-0.028, 0.028, 0, 0.115, -0.016, 0.016, 0.008, c)
	turned(0.016, 0, [Vector2(0.007, 0.112), Vector2(0.006, 0.175), Vector2(0, 0.177)], 7, GUM)
	turned(-0.014, 0, [Vector2(0.007, 0.113), Vector2(0.007, 0.124), Vector2(0, 0.124)], 7, GUM)
	front(-0.018, 0.018, 0.074, 0.098, 0.0165, _look_as(Color(0.42, 0.52, 0.40), K.ENAMEL))
	for q in 4:
		front(-0.016, 0.016, 0.020 + q * 0.010, 0.024 + q * 0.010, 0.0165, GUM)


## A green box with a handset on a curly cord, to carry on the back or to stand on a table.
func _g_field_radio(_v: int) -> void:
	var c := _look_as(Color(0.28, 0.31, 0.20), K.PAINT)
	soft(-0.135, 0.135, 0, 0.27, -0.055, 0.055, 0.010, c)
	box(-0.120, 0.120, 0.19, 0.255, 0.055, 0.058, _dim(c, 0.80))
	for x: float in [-0.09, -0.04, 0.09]:
		_barrel(Vector3(x, 0.222, 0.058), [Vector2(0.016, 0), Vector2(0.014, 0.016), Vector2(0, 0.016)], 9, GUM)
	front(0.0, 0.055, 0.208, 0.238, 0.0585, _look_as(Color(0.86, 0.72, 0.36), K.ENAMEL))
	bar([Vector3(0.10, 0.27, -0.03), Vector3(0.10, 0.62, -0.04), Vector3(0.12, 0.86, -0.05)], 0.004, _look_as(DRAB, K.PAINT), 5)
	turned(0.10, -0.03, [Vector2(0.012, 0.268), Vector2(0.010, 0.30)], 8, GUM)
	bar([Vector3(-0.10, 0.295, -0.01), Vector3(0.05, 0.295, -0.01)], 0.013, GUM, 7)
	for x: float in [-0.105, 0.055]:
		soft(x - 0.022, x + 0.022, 0.272, 0.302, -0.032, 0.012, 0.008, GUM)
	var pts := []
	for q in 25:
		var t := q / 24.0
		pts.append(Vector3(-0.135 - sin(t * PI) * 0.03 + cos(t * TAU * 7.0) * 0.006, lerpf(0.28, 0.21, t) - sin(t * PI) * 0.13, 0.02 + sin(t * TAU * 7.0) * 0.006 + 0.03 * t))
	bar(pts, 0.0024, GUM, 4)
	_word("NO TALKING", 0, 0.09, 0.022, 0.0562, STENCIL, 0.18)


func _g_first_aid_kit(v: int) -> void:
	var c := _look_as([Color(0.76, 0.10, 0.09), Color(0.76, 0.10, 0.09), Color(0.92, 0.91, 0.88)][posmod(v, 3)], K.CLOTH if posmod(v, 3) < 2 else K.ENAMEL)
	soft(-0.12, 0.12, 0, 0.16, -0.045, 0.045, 0.015, c)
	_cross_mark(0, 0.08, 0.0458, 0.032, posmod(v, 3) < 2)
	_band([Vector3(-0.119, 0.135, 0), Vector3(0.0, 0.1612, 0), Vector3(0.119, 0.135, 0)], Vector3.BACK, 0.006, WEB)
	bar([Vector3(-0.04, 0.158, 0), Vector3(-0.035, 0.185, 0), Vector3(0.035, 0.185, 0), Vector3(0.04, 0.158, 0)], 0.005, WEB, 5)


func _g_army_first_aid(v: int) -> void:
	var c := _army(v)
	_pouch(-0.085, 0.085, 0, 0.17, -0.03, 0.07, c)
	_cross_mark(0, 0.055, 0.0412, 0.022)


func _g_gas_mask_bag(v: int) -> void:
	var c: Color = [CANVAS, DRAB, COYOTE][posmod(v, 3)]
	turned(0, 0, [Vector2(0, 0), Vector2(0.92, 0), Vector2(1, 0.02), Vector2(1, 0.24), Vector2(0.9, 0.27), Vector2(0, 0.27)], 14, c, 0.125, 0.065, 3.4)
	soft(-0.128, 0.128, 0.14, 0.275, -0.066, 0.074, 0.02, _dim(c, 0.88))
	for x: float in [-0.06, 0.06]:
		turned(x, 0.074, [Vector2(0.007, 0.160), Vector2(0.007, 0.172)], 6, GUM)
	_word("MASK", 0, 0.195, 0.032, 0.0755, Color(0.10, 0.10, 0.08, K.PAINT / 255.0), 0.12)
	_band([Vector3(-0.12, 0.25, -0.01), Vector3(-0.10, 0.36, -0.04), Vector3(0.0, 0.40, -0.05), Vector3(0.10, 0.36, -0.04), Vector3(0.12, 0.25, -0.01)], Vector3.BACK, 0.03, _dim(c, 0.80))


func _g_fishing_rod(v: int) -> void:
	_tube(Vector3(0, 0.05, 0), [Vector2(0, -0.90), Vector2(0.013, -0.90), Vector2(0.013, -0.68), Vector2(0.008, -0.66), Vector2(0.012, -0.64), Vector2(0.012, -0.56), Vector2(0.006, -0.55)], 8, _look_as(Color(0.74, 0.56, 0.36), K.CORK))
	_tube(Vector3(0, 0.05, 0), [Vector2(0.0055, -0.56), Vector2(0.0015, 0.90), Vector2(0, 0.90)], 5, _civil(v + 5, K.ENAMEL))
	for q in 5:
		var x := -0.30 + q * 0.28
		_tube(Vector3(x, 0.040 - 0.001 * q, 0), [Vector2(0.010 - q * 0.0014, -0.001), Vector2(0.010 - q * 0.0014, 0.001)], 7, ALU)
	soft(-0.655, -0.595, 0.008, 0.038, -0.018, 0.018, 0.008, GUM)
	_tube(Vector3(-0.585, 0.024, 0), [Vector2(0, -0.012), Vector2(0.022, -0.012), Vector2(0.018, 0.0), Vector2(0.022, 0.024), Vector2(0, 0.024)], 10, ALU)
	bar([Vector3(-0.625, 0.022, 0.018), Vector3(-0.625, 0.022, 0.035), Vector3(-0.590, 0.006, 0.040)], 0.003, ALU, 4)


func _g_tackle_box(v: int) -> void:
	var c := _look_as([Color(0.18, 0.36, 0.24), Color(0.56, 0.14, 0.12), Color(0.30, 0.34, 0.40)][posmod(v, 3)], K.PLASTIC)
	soft(-0.19, 0.19, 0, 0.12, -0.095, 0.095, 0.012, c)
	soft(-0.193, 0.193, 0.118, 0.18, -0.098, 0.098, 0.025, _dim(c, 1.16))
	bar([Vector3(-0.07, 0.178, 0), Vector3(-0.06, 0.212, 0), Vector3(0.06, 0.212, 0), Vector3(0.07, 0.178, 0)], 0.008, GUM, 6)
	for x: float in [-0.12, 0.12]:
		box(x - 0.014, x + 0.014, 0.095, 0.145, 0.096, 0.103, ALU)
	_word("BIG ONES", 0, 0.045, 0.030, 0.0958, _look_as(Color(0.93, 0.90, 0.80), K.PAINT), 0.2)


# ---- to eat

func _g_trail_mix(v: int) -> void:
	var c := _look_as([Color(0.80, 0.56, 0.24), Color(0.36, 0.52, 0.26), Color(0.70, 0.30, 0.18)][posmod(v, 3)], K.PLASTIC)
	turned(0, 0, [Vector2(0.6, 0), Vector2(0.96, 0.02), Vector2(1, 0.08), Vector2(0.86, 0.15)], 11, c, 0.068, 0.036, 4.0)
	post(Vector3(0, 0.148, 0), Vector2(0.058, 0.030), Vector3(0, 0.18, 0), Vector2(0.066, 0.003), _dim(c, 0.85))
	front(-0.045, 0.045, 0.035, 0.070, 0.0366, _look_as(Color(0.46, 0.28, 0.14), K.CONFETTI))
	_word("TRAIL MIX", 0, 0.088, 0.016, 0.0366, _look_as(Color(0.96, 0.93, 0.84), K.PAINT), 0.09)


func _g_energy_bar(v: int) -> void:
	var c := _civil(v, K.PLASTIC)
	soft(-0.055, 0.055, 0, 0.016, -0.022, 0.022, 0.006, c)
	for s: float in [-1.0, 1.0]:
		flat(minf(s * 0.053, s * 0.068), maxf(s * 0.053, s * 0.068), -0.022, 0.022, 0.008, _dim(c, 0.7))
	flat(-0.035, 0.035, -0.010, 0.010, 0.0165, _look_as(Color(0.95, 0.90, 0.76), K.PAINT))


# ------------------------------------------------------------------ set up (corner at 0, front at z = _dp)

func _look_v() -> int:
	if not _l.has("v"):
		_l["v"] = rng.randi() % 8
	return int(_l.v)


## Something soft that lies there: rings along z from the head (z 0) to the feet. wide and high: of each ring.
func _lying_bag(rows: Array, c: Color, puffy := false) -> void:
	var rings := []
	if puffy:
		# Chambers full of down: a seam every eight inches.
		var full := rows
		rows = [full[0]]
		for k in range(1, 20):
			var z := _dp * k / 20.0
			var i := 0
			while float(full[i + 1][0]) < z:
				i += 1
			var f := inverse_lerp(full[i][0], full[i + 1][0], z)
			rows.append([z, lerpf(full[i][1], full[i + 1][1], f), lerpf(full[i][2], full[i + 1][2], f) * (1.0 if k % 2 == 0 else 0.86)])
		rows.append(full[-1])
	for r: Array in rows:
		var ring := []
		for q in 9:
			var a := PI * q / 8.0
			var x := cos(a)
			var y := pow(maxf(sin(a), 0.0), 0.45)
			ring.append(Vector3(_w * 0.5 + x * float(r[1]) * 0.5, y * float(r[2]) + 0.004, float(r[0])))
		rings.append(ring)
	_loft(rings, c, Vector3(_w * 0.5, 0.0, _dp * 0.5), false)


func _cg_bag() -> void:
	var v := _look_v()
	match String(_d.pack):
		"sleeping_bag", "kids_bag":
			var kid: bool = _d.pack == "kids_bag"
			var c: Color = _look_as(_civil(v), K.CLOTH) if not kid else [_look_as(Color(0.90, 0.46, 0.62), K.CLOTH), _look_as(Color(0.24, 0.52, 0.80), K.CLOTH), _look_as(Color(0.40, 0.68, 0.34), K.CLOTH), _look_as(Color(0.55, 0.38, 0.70), K.CLOTH)][posmod(v, 4)]
			var lining := _look_as([Color(0.72, 0.30, 0.24), Color(0.40, 0.46, 0.60), Color(0.62, 0.56, 0.40)][posmod(v, 3)], K.PLAID) if not kid else _look_as(Color(0.95, 0.82, 0.30), K.CLOTH)
			soft(0.0, _w, 0.004, _h * 0.42, 0.0, _dp, 0.018, c)
			for k in 7:
				soft(0.0, _w, _h * 0.36, _h, 0.42 + (_dp - 0.42) * k / 7.0, 0.42 + (_dp - 0.42) * (k + 1) / 7.0, 0.028, c)
			# Turned back at the top so that one sees the lining.
			soft(0.012, _w - 0.012, _h * 0.40, _h * 0.44, 0.012, 0.44, 0.004, lining)
			quad(Vector3(_w * 0.36, _h + 0.004, 0.40), Vector3(_w, _h + 0.006, 0.40), Vector3(_w, _h + 0.012, 0.86), Vector3(_w * 0.96, _h + 0.010, 0.88), Vector3.UP, lining, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0.45, 0.5))
			flat(0.02, 0.028, 0.44, _dp - 0.04, _h + 0.001, WEB)
			if kid:
				for q in 7:
					_loft_label(Vector3(_w * (0.25 + 0.5 * (q % 2)), _h + 0.0015, 0.62 + q * 0.13), 0.06, 0.06, _look_as(Color(0.96, 0.90, 0.40), K.PAINT))
		_:
			var army: bool = _d.pack in ["sleep_system", "bivy"]
			var c: Color = _look_as(_civil(v + (5 if _d.pack == "winter_bag" else 1)), K.CLOTH)
			if army:
				c = [W.of(W.GP_CAMO), DRAB, SAND, W.of(W.GP_CAMO, 0.85)][posmod(v, 4)] if _d.pack == "sleep_system" else _army(v + 1)
			var full := _h
			_lying_bag([[0.0, _w * 0.30, full * 0.30], [0.05, _w * 0.56, full * 0.72], [0.22, _w * 0.72, full * 0.92], [0.42, _w, full], [0.9, _w * 0.94, full], [1.5, _w * 0.72, full * 0.94], [_dp - 0.10, _w * 0.60, full * 0.96], [_dp, _w * 0.44, full * 0.45]], c, not army)
			# The hole for the face.
			inside(Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(_w * 0.5, full * 0.90, 0.21)), func():
				turned(0, 0, [Vector2(0.10, 0.0), Vector2(0.13, 0.012), Vector2(0.115, 0.022)], 12, _dim(c, 0.72), 1.0, 1.15)
				turned(0, 0, [Vector2(0.108, 0.012), Vector2(0.0, 0.008)], 12, _look_as(Color(0.12, 0.12, 0.13), K.CLOTH), 1.0, 1.15))
			_band([Vector3(_w * 0.70, full * 0.98, 0.36), Vector3(_w * 0.74, full * 1.0, 0.9), Vector3(_w * 0.66, full * 0.98, 1.4)], Vector3.RIGHT, 0.010, ALU)


func _cg_pad() -> void:
	var v := _look_v()
	match String(_d.pack):
		"foam_pad", "army_mat":
			var c: Color = _look_as([Color(0.18, 0.40, 0.62), Color(0.34, 0.50, 0.26), Color(0.72, 0.36, 0.16), Color(0.40, 0.42, 0.46)][posmod(v, 4)], K.PLASTIC) if _d.pack == "foam_pad" else _look_as(Color(0.27, 0.30, 0.18), K.PLASTIC)
			soft(0, _w, 0.003, _h, 0, _dp, 0.006, c)
			for q in 11:
				var z := _dp * (q + 0.5) / 11.0
				soft(0.02, _w - 0.02, _h - 0.004, _h + 0.008, z - 0.045, z + 0.045, 0.006, _dim(c, 1.10))
		"air_mattress":
			var c := _look_as([Color(0.16, 0.28, 0.50), Color(0.32, 0.36, 0.34)][posmod(v, 2)], K.PLASTIC)
			soft(0, _w, 0.0, _h, 0, _dp, 0.06, c)
			for q in 5:
				var x := _w * (q + 0.5) / 5.0
				soft(x - _w * 0.094, x + _w * 0.094, _h - 0.05, _h + 0.022, 0.05, _dp - 0.05, 0.03, _dim(c, 1.14))
			soft(0.04, _w - 0.04, _h - 0.01, _h + 0.075, 0.05, 0.30, 0.04, _dim(c, 1.06))
		_:
			# A blanket spread out, one corner folded over.
			var c: Color = BLANKET if _d.pack == "wool_blanket" else W.of(W.GP_CAMO, 0.92) if posmod(v, 2) == 0 else _look_as(DRAB, K.CLOTH)
			soft(0, _w, 0.003, _h, 0, _dp, 0.008, c)
			soft(_w * 0.10, _w * 0.62, _h, _h + 0.012, _dp * 0.28, _dp * 0.36, 0.006, c)
			quad(Vector3(_w, _h + 0.004, 0.0), Vector3(_w, _h + 0.004, 0.42), Vector3(_w - 0.42, _h + 0.014, 0.42), Vector3(_w - 0.42, _h + 0.014, 0.41), Vector3.UP, _dim(c, 0.86), Vector2.ZERO, Vector2(0.4, 0), Vector2(0.4, 0.4), Vector2(0.4, 0.4))
			if _d.pack == "wool_blanket":
				inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.5, _h + 0.002, _dp * 0.60)), func(): _word("US", 0, 0, 0.34, 0, Color(0.10, 0.10, 0.09, K.PAINT / 255.0)))


func _cg_cot() -> void:
	var c := _civil(_look_v() + 1)
	soft(0.0, _w, _h - 0.045, _h - 0.01, 0.0, _dp, 0.014, c)
	soft(0.05, _w - 0.05, _h - 0.012, _h + 0.055, 0.04, 0.30, 0.03, _dim(c, 0.84))
	for x: float in [0.02, _w - 0.02]:
		rod(Vector3(x, _h - 0.028, 0), Vector3(x, _h - 0.028, _dp), 0.016, GUM, 6)
	for q in 3:
		var z := 0.18 + (_dp - 0.36) * q / 2.0
		bar([Vector3(0.03, _h - 0.03, z), Vector3(0.10, 0.02, z), Vector3(_w - 0.10, 0.02, z), Vector3(_w - 0.03, _h - 0.03, z)], 0.012, GUM, 5)


# ---- tents

func _stake(p: Vector3, to: Vector3) -> void:
	rod(p + Vector3.UP * 0.06, p, 0.006, ALU, 4)
	rod(p + Vector3.UP * 0.05, to, 0.003, _look_as(Color(0.86, 0.84, 0.78), K.CLOTH), 3)


## A dome on two crossed poles.
func _cg_dome() -> void:
	var v := _look_v()
	var c := _civil(v)
	var light := _look_as(c.lightened(0.40), K.CLOTH)
	var mid := Vector2(_w * 0.5, _dp * 0.5)
	const RISE := [[1.0, 0.0], [0.985, 0.18], [0.90, 0.46], [0.74, 0.72], [0.48, 0.91], [0.22, 0.985], [0.0, 1.0]]
	var profile := RISE.map(func(p): return Vector2(p[0], p[1] * _h))
	turned(mid.x, mid.y, profile.slice(0, 3), 16, light, _w * 0.46, _dp * 0.46, 3.6)
	# The fly over it, out a little further.
	turned(mid.x, mid.y, profile.slice(2).map(func(p): return Vector2(p.x * 1.035 + 0.004, p.y + 0.014)), 16, c, _w * 0.46, _dp * 0.46, 3.6)
	turned(mid.x, mid.y, [Vector2(0.98, 0.012), Vector2(0, 0.012)], 16, _dim(c, 0.6), _w * 0.46, _dp * 0.46, 3.6)
	for s: float in [-1.0, 1.0]:
		var pts := []
		for q in 13:
			var t := lerpf(-1.0, 1.0, q / 12.0)
			var r := absf(t)
			var y := 0.0
			for k in RISE.size() - 1:
				if r <= float(RISE[k][0]) and r >= float(RISE[k + 1][0]):
					y = lerpf(float(RISE[k][1]), float(RISE[k + 1][1]), inverse_lerp(float(RISE[k][0]), float(RISE[k + 1][0]), r))
			# (Along the diagonal of the rounded square.)
			var out := pow(2.0, 0.5 - 1.0 / 3.6) * 0.7071 * 1.05
			pts.append(Vector3(mid.x + t * _w * 0.46 * out, y * _h + 0.018, mid.y + t * s * _dp * 0.46 * out))
		bar(pts, 0.010, GUM, 5)
	# The door, half unzipped.
	var rows := []
	for q in 6:
		var f := q / 5.0
		var y := lerpf(0.05, 0.70, f)
		var out := 0.0
		for k in RISE.size() - 1:
			if y >= float(RISE[k][1]) and y <= float(RISE[k + 1][1]):
				out = lerpf(float(RISE[k][0]), float(RISE[k + 1][0]), inverse_lerp(float(RISE[k][1]), float(RISE[k + 1][1]), y))
		var half := _w * 0.21 * sqrt(maxf(1.0 - f * f * 0.80, 0.0))
		rows.append([half, y * _h, mid.y + _dp * 0.46 * out * 1.035 + 0.016])
	for q in 5:
		for s: float in [-1.0, 1.0]:
			var a: Array = rows[q]
			var b: Array = rows[q + 1]
			quad(Vector3(mid.x, a[1], a[2]), Vector3(mid.x + s * a[0], a[1], a[2] - 0.012), Vector3(mid.x + s * b[0], b[1], b[2] - 0.012), Vector3(mid.x, b[1], b[2]), Vector3(0, 0.3, 1).normalized(),
				_look_as(Color(0.10, 0.10, 0.11), K.CLOTH) if s < 0.0 else light, Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.2), Vector2(0, 0.2))
	for x: float in [0.02, _w - 0.02]:
		for z: float in [0.02, _dp - 0.02]:
			_stake(Vector3(x, 0, z), Vector3(lerpf(x, mid.x, 0.22), _h * 0.42, lerpf(z, mid.y, 0.22)))


## Low and long, for one: a hoop at the head, a smaller one at the feet.
func _cg_solo() -> void:
	var c := _civil(_look_v() + 2)
	var rings := []
	for r: Array in [[0.0, 0.42, 0.18], [0.10, 0.60, 0.42], [_dp * 0.36, 0.82, 0.72], [_dp * 0.72, 1.0, 1.0], [_dp * 0.93, 0.96, 0.62], [_dp - 0.01, 0.80, 0.10]]:
		var ring := []
		for q in 9:
			var a := PI * q / 8.0
			ring.append(Vector3(_w * 0.5 + cos(a) * _w * 0.47 * float(r[1]), pow(sin(a), 0.75) * _h * float(r[2]) if q % 8 != 0 else 0.0, float(r[0])))
		rings.append(ring)
	_loft(rings.slice(0, 5), c, Vector3(_w * 0.5, 0, _dp * 0.5), false)
	_loft(rings.slice(4), _look_as(c.lightened(0.35), K.CLOTH), Vector3(_w * 0.5, 0, _dp * 0.5), false)
	flat(_w * 0.10, _w * 0.90, 0.06, _dp - 0.06, 0.01, _dim(c, 0.55))
	for k: int in [2, 3]:
		bar((rings[k] as Array).map(func(p): return p + Vector3(0, 0.008, 0)), 0.008, ALU, 5)
	# The door at its side, with its zipper.
	bar([Vector3(_w * 0.89, 0.05, _dp * 0.42), Vector3(_w * 0.80, _h * 0.60, _dp * 0.50), Vector3(_w * 0.74, _h * 0.72, _dp * 0.62), Vector3(_w * 0.90, _h * 0.42, _dp * 0.74), Vector3(_w * 0.96, 0.05, _dp * 0.76)], 0.006, WEB, 4)
	for p: Vector3 in [Vector3(_w * 0.5, 0, 0.0), Vector3(0.01, 0, _dp * 0.72), Vector3(_w - 0.01, 0, _dp * 0.72)]:
		_stake(p, Vector3(lerpf(p.x, _w * 0.5, 0.25), _h * 0.30, lerpf(p.z, _dp * 0.5, 0.15)))


## Two halves that two soldiers button together: a prism, open in front.
func _cg_pup() -> void:
	var v := _look_v()
	var c: Color = [CANVAS, DRAB, W.of(W.GP_CAMO, 0.9)][posmod(v, 3)]
	if _d.pack == "frame_tent":
		c = [_civil(4), ORANGE, _civil(1), _civil(2)][posmod(v, 4)]
	var x0 := 0.10
	var x1 := _w - 0.10
	var z0 := 0.16
	var z1 := _dp - 0.20
	var m := _w * 0.5
	for s: float in [-1.0, 1.0]:
		var foot := x0 if s < 0.0 else x1
		var n := Vector3(s * _h, _w * 0.4, 0).normalized()
		# It sags a little between the poles.
		var sag := Vector3(-s * 0.04, -0.05, 0)
		var ridge := Vector3(m, _h - 0.05, (z0 + z1) * 0.5)
		for half: Array in [[Vector3(m, _h, z0), ridge, z0, (z0 + z1) * 0.5], [ridge, Vector3(m, _h, z1), (z0 + z1) * 0.5, z1]]:
			var lo := Vector3(foot, 0.02, half[2])
			var lo2 := Vector3(foot, 0.02, half[3])
			var mid_a: Vector3 = (half[0] + lo) * 0.5 + sag * 0.6
			var mid_b: Vector3 = (half[1] + lo2) * 0.5 + sag * 0.6
			quad(half[0], half[1], mid_b, mid_a, n, c, Vector2(half[2], 1), Vector2(half[3], 1), Vector2(half[3], 0.5), Vector2(half[2], 0.5))
			quad(mid_a, mid_b, lo2, lo, n, c, Vector2(half[2], 0.5), Vector2(half[3], 0.5), Vector2(half[3], 0), Vector2(half[2], 0))
		# Flaps in front, thrown open.
		_tri(Vector3(m, _h, z1), Vector3(foot, 0.02, z1), Vector3(foot + s * 0.06, 0.02, z1 + 0.18), Vector3(-s * 0.4, 0.1, 1).normalized(), _dim(c, 0.86))
		_stake(Vector3(foot + s * 0.08, 0, z0), Vector3(foot, 0.04, z0))
		_stake(Vector3(foot + s * 0.08, 0, z1), Vector3(foot, 0.04, z1))
		# Buttons along the ridge.
		for q in 5:
			box(m + s * 0.03 - 0.008, m + s * 0.03 + 0.008, _h - 0.055, _h - 0.040, lerpf(z0, z1, (q + 0.5) / 5.0) - 0.008, lerpf(z0, z1, (q + 0.5) / 5.0) + 0.008, _look_as(Color(0.60, 0.50, 0.30), K.BRUSHED))
	_tri(Vector3(x0, 0.02, z0), Vector3(x1, 0.02, z0), Vector3(m, _h, z0), Vector3.FORWARD, _dim(c, 0.92))
	flat(x0 + 0.03, x1 - 0.03, z0, z1, 0.012, _dim(DRAB, 0.60))
	if _d.pack == "frame_tent":
		# A second roof against the rain, a hand over the first.
		for s: float in [-1.0, 1.0]:
			quad(Vector3(m, _h + 0.05, z0 - 0.06), Vector3(m, _h + 0.05, z1 + 0.14), Vector3(m + s * (_w * 0.5 - 0.02), 0.30, z1 + 0.14), Vector3(m + s * (_w * 0.5 - 0.02), 0.30, z0 - 0.06), Vector3(s * _h, _w * 0.4, 0).normalized(), _look_as(c.lightened(0.35), K.CLOTH), Vector2(0, 1), Vector2(2, 1), Vector2(2, 0), Vector2(0, 0))
	for z: float in [z0 + 0.01, z1 - 0.01]:
		rod(Vector3(m, 0, z), Vector3(m, _h + 0.06, z), 0.013, _look_as(Color(0.60, 0.46, 0.28), K.PINE), 6)
	_stake(Vector3(m, 0, 0.0), Vector3(m, _h, z0))
	_stake(Vector3(m, 0, _dp), Vector3(m, _h, z1))


## A tent one can stand in: walls, a doorway in front, a roof with a ridge along z. Walls are something to bump into, the doorway isn't.
func _cg_house() -> void:
	var v := _look_v()
	var army: bool = _d.pack != "cabin_tent"        # (or of canvas: heavy cloth and real poles)
	var linen: bool = _d.pack == "wall_tent"
	var c: Color = _civil(v + 1) if not army else FLAX if linen else [DRAB, W.of(W.GP_CAMO, 0.9), SAND][posmod(v, 3)]
	var wall: Color = _look_as(c.lightened(0.42), K.CLOTH) if not army else _dim(c, 0.95)
	var x0 := 0.12
	var x1 := _w - 0.12
	var z0 := 0.12
	var z1 := _dp - 0.12
	var eave := _h * 0.72
	var m := _w * 0.5
	var door := 0.46                 # half of how wide it is
	var top := 1.96
	var dark := _look_as(Color(0.16, 0.18, 0.19), K.MESH)
	flat(x0, x1, z0, z1, 0.012, _dim(c, 0.62) if army else _look_as(Color(0.34, 0.36, 0.38), K.PLASTIC))
	for s: float in [-1.0, 1.0]:
		var x := x0 if s < 0.0 else x1
		var far := Vector3(s, 0.12, 0).normalized()
		# The side, with a window of net and its flap rolled up.
		var w0 := lerpf(z0, z1, 0.30)
		var w1 := lerpf(z0, z1, 0.70)
		for part: Array in [[z0, w0, 0.0, eave, wall], [w1, z1, 0.0, eave, wall], [w0, w1, 0.0, eave * 0.52, wall], [w0, w1, eave * 0.88, eave, wall], [w0, w1, eave * 0.52, eave * 0.88, dark]]:
			quad(Vector3(x, part[2], part[0]), Vector3(x, part[2], part[1]), Vector3(x, part[3], part[1]), Vector3(x, part[3], part[0]), far, part[4], Vector2(part[0], part[2]), Vector2(part[1], part[2]), Vector2(part[1], part[3]), Vector2(part[0], part[3]))
		rod(Vector3(x + s * 0.02, eave * 0.90, w0), Vector3(x + s * 0.02, eave * 0.90, w1), 0.028, c, 7)
		side(x + s * 0.002, 0.0, 0.10, z0, z1, _dim(c, 0.72), s > 0.0)
		bump(x - 0.025, x + 0.025, 0, eave, z0, z1)
		# The roof hangs over a little.
		var out := x + s * 0.10
		quad(Vector3(out, eave - 0.05, z0 - 0.08), Vector3(out, eave - 0.05, z1 + 0.10), Vector3(m, _h, z1 + 0.10), Vector3(m, _h, z0 - 0.08), Vector3(s * (_h - eave), _w * 0.5, 0).normalized(), c, Vector2(0, 0), Vector2(_dp, 0), Vector2(_dp, 1.6), Vector2(0, 1.6))
		for z: float in [z0, z1]:
			rod(Vector3(x, 0, z), Vector3(x, eave, z), 0.014, GUM if not army else ALU, 5)
			rod(Vector3(x, eave, z), Vector3(m, _h - 0.02, z), 0.012, GUM if not army else ALU, 5)
			_stake(Vector3(x + s * 0.11, 0, z), Vector3(out, eave - 0.05, z))
		# In front beside the doorway.
		var a := m + s * door
		quad(Vector3(a, 0, z1), Vector3(x, 0, z1), Vector3(x, eave, z1), Vector3(a, eave + (_h - eave) * (1.0 - door / (m - x0)), z1), Vector3.BACK, wall, Vector2(a, 0), Vector2(x, 0), Vector2(x, eave), Vector2(a, eave))
		bump(minf(a, x), maxf(a, x), 0, eave, z1 - 0.02, z1 + 0.02)
		# The door, tied back on both sides.
		_barrel_up(Vector3(a, 0.02, z1 + 0.03), 0.045, top - 0.05, _dim(c, 0.90))
		_band([Vector3(a - 0.05, top * 0.55, z1 + 0.05), Vector3(a, top * 0.55, z1 + 0.082), Vector3(a + 0.05, top * 0.55, z1 + 0.05)], Vector3.UP, 0.03, WEB)
	# Over the doorway, and the back.
	var y_door := eave + (_h - eave) * (1.0 - door / (m - x0))
	if y_door > top:
		quad(Vector3(m - door, top, z1), Vector3(m + door, top, z1), Vector3(m + door, y_door, z1), Vector3(m - door, y_door, z1), Vector3.BACK, wall, Vector2(0, 0), Vector2(door * 2, 0), Vector2(door * 2, 0.2), Vector2(0, 0.2))
	_tri(Vector3(m - door, y_door, z1), Vector3(m + door, y_door, z1), Vector3(m, _h, z1), Vector3.BACK, wall)
	quad(Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, eave, z0), Vector3(x0, eave, z0), Vector3.FORWARD, wall, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, eave), Vector2(x0, eave))
	_tri(Vector3(x0, eave, z0), Vector3(x1, eave, z0), Vector3(m, _h, z0), Vector3.FORWARD, wall)
	bump(x0, x1, 0, eave, z0 - 0.025, z0 + 0.025)
	if linen:
		# A pipe for a stove, through a plate in the roof.
		rod(Vector3(m + 0.75, eave - 0.10, z0 + 0.55), Vector3(m + 0.75, _h + 0.25, z0 + 0.55), 0.055, _look_as(Color(0.30, 0.30, 0.31), K.STEEL), 9)
		turned(m + 0.75, z0 + 0.55, [Vector2(0.09, _h + 0.25), Vector2(0.02, _h + 0.34), Vector2(0, _h + 0.34)], 9, _look_as(Color(0.30, 0.30, 0.31), K.STEEL))
	elif army:
		_word("CREW", m, _h - 0.27, 0.10, z1 + 0.012, STENCIL, 0.4)
		rod(Vector3(m, 0, z0 + 0.06), Vector3(m, _h, z0 + 0.06), 0.022, ALU, 6)


## Hoops in a row, the middle ones higher, a porch in front.
func _cg_tunnel() -> void:
	var c := _civil(_look_v() + 2)
	var rings := []
	for r: Array in [[0.04, 0.70, 0.10], [0.45, 0.88, 0.66], [_dp * 0.40, 1.0, 0.96], [_dp * 0.70, 1.0, 1.0], [_dp * 0.86, 0.96, 0.86], [_dp - 0.04, 0.80, 0.12]]:
		var ring := []
		for q in 11:
			var a := PI * q / 10.0
			ring.append(Vector3(_w * 0.5 + signf(cos(a)) * pow(absf(cos(a)), 0.75) * _w * 0.46 * float(r[1]), pow(sin(a), 0.70) * _h * float(r[2]) if q % 10 != 0 else 0.0, float(r[0])))
		rings.append(ring)
	var mid := Vector3(_w * 0.5, 0, _dp * 0.5)
	_loft(rings.slice(0, 4), c, mid, false)
	_loft(rings.slice(3, 5), _dim(c, 0.80), mid, false)
	_loft(rings.slice(4), _look_as(c.lightened(0.35), K.CLOTH), mid, false)
	flat(_w * 0.10, _w * 0.90, 0.10, _dp - 0.10, 0.01, _dim(c, 0.55))
	for k: int in [1, 2, 3]:
		bar((rings[k] as Array).map(func(p): return p + Vector3(0, 0.010, 0)), 0.010, GUM, 5)
	# A window in the porch, and the door beside it.
	for s: float in [-1.0, 1.0]:
		var a: Vector3 = (rings[3][3] if s > 0.0 else rings[3][7]) + Vector3(s * 0.02, 0, 0.06)
		var b: Vector3 = (rings[4][3] if s > 0.0 else rings[4][7]) + Vector3(s * 0.02, 0, -0.06)
		quad(a, b, b - Vector3(-s * 0.05, 0.34, 0), a - Vector3(-s * 0.05, 0.34, 0), Vector3(s, 0.3, 0).normalized(), _look_as(Color(0.72, 0.80, 0.84), K.ENAMEL), Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.3), Vector2(0, 0.3))
		for z: float in [_dp * 0.40, _dp * 0.70]:
			_stake(Vector3(_w * 0.5 + s * (_w * 0.5 - 0.01), 0, z), Vector3(_w * 0.5 + s * _w * 0.36, _h * 0.62, z))
	bar([Vector3(_w * 0.40, 0.10, _dp - 0.03), Vector3(_w * 0.42, _h * 0.55, _dp - 0.24), Vector3(_w * 0.5, _h * 0.76, _dp - 0.36), Vector3(_w * 0.58, _h * 0.55, _dp - 0.24), Vector3(_w * 0.60, 0.10, _dp - 0.03)], 0.007, WEB, 4)
	_stake(Vector3(_w * 0.5, 0, 0.0), Vector3(_w * 0.5, _h * 0.4, 0.30))


## A roof like a hat over one pole: a tipi with six sides and no walls, a bell tent, the army's tent for the snow. In front a porch with
## the doorway, high enough to walk through.
func _cg_round() -> void:
	var v := _look_v()
	var kind := String(_d.pack)
	var n: int = {"tipi_tent": 6, "bell_tent": 12, "arctic_tent": 6}[kind]
	var c: Color = FLAX
	if kind == "tipi_tent":
		c = [_look_as(Color(0.70, 0.60, 0.42), K.CLOTH), _civil(2), _civil(0)][posmod(v, 3)]
	elif kind == "arctic_tent":
		c = [DRAB, _look_as(Color(0.86, 0.87, 0.86), K.CLOTH), DRAB][posmod(v, 3)]
	var trim := _dim(c, 0.80)
	var eave: float = {"tipi_tent": 0.0, "bell_tent": 0.72, "arctic_tent": 0.85}[kind]
	var m := Vector2(_w * 0.5, _dp * 0.5)
	var r := _w * 0.5 - 0.16                    # to the middle of a side
	var corner := r / cos(PI / n)
	var tip := Vector3(m.x, _h, m.y)
	const HALF := 0.50                          # of the doorway
	const HIGH := 1.98
	# How far from the pole the roof is at some height.
	var out_at := func(y: float) -> float: return r if y <= eave else r * (_h - y) / (_h - eave)
	var at_ := func(a: float, y: float) -> Vector3: return Vector3(m.x + sin(a) * corner, y, m.y + cos(a) * corner)
	turned(m.x, m.y, [Vector2(corner * 0.98, 0.012), Vector2(0, 0.012)], n, _dim(c, 0.55) if kind != "bell_tent" else _look_as(Color(0.44, 0.40, 0.34), K.CLOTH))
	for q in n:
		var a0 := TAU * (q - 0.5) / n
		var a1 := TAU * (q + 0.5) / n
		var way := Vector3(sin(TAU * q / n), 0, cos(TAU * q / n))
		var up := (way * (_h - eave) + Vector3.UP * r).normalized()
		var lo0: Vector3 = at_.call(a0, 0.0)
		var lo1: Vector3 = at_.call(a1, 0.0)
		var hi0: Vector3 = at_.call(a0, eave)
		var hi1: Vector3 = at_.call(a1, eave)
		var shade_: Color = c if q % 2 == 0 or kind == "bell_tent" else _dim(c, 0.95)
		if q > 0:
			if eave > 0.0:
				quad(lo0, lo1, hi1, hi0, way, _dim(c, 0.94), Vector2(0, 0), Vector2(1, 0), Vector2(1, eave), Vector2(0, eave))
			_tri(hi0, hi1, tip, up, shade_)
			_solid([lo0, lo1, hi1 if eave > 0.0 else hi1.lerp(tip, 0.34), hi0 if eave > 0.0 else hi0.lerp(tip, 0.34)])
		else:
			# The side with the door: what is left and right of it, and what is over it.
			var z_top: float = m.y + out_at.call(HIGH)
			for s: float in [-1.0, 1.0]:
				var foot := lo1 if s > 0.0 else lo0
				var high := hi1 if s > 0.0 else hi0
				var x := m.x + s * HALF
				if eave > 0.0:
					quad(Vector3(x, 0, foot.z), foot, high, Vector3(x, eave, foot.z), Vector3.BACK, _dim(c, 0.94), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, eave), Vector2(0, eave))
				var f := HALF / absf(high.x - m.x)
				if f < 1.0:
					_tri(Vector3(x, eave, high.z), high, tip.lerp(high, f), up, shade_)
				_solid([Vector3(x, 0, foot.z), foot, high.lerp(tip, 0.2), Vector3(x, 0.8, foot.z - 0.1)])
				# The side of the porch.
				quad(Vector3(x, 0, foot.z + 0.02), Vector3(x, HIGH, foot.z + 0.02), Vector3(x, HIGH, z_top), Vector3(x, eave, foot.z), Vector3(s, 0, 0), trim, Vector2(0, 0), Vector2(0, 2), Vector2(1, 2), Vector2(0, eave))
				bump(x - 0.02, x + 0.02, 0, HIGH, m.y + out_at.call(1.75), foot.z + 0.02)
				_barrel_up(Vector3(x, 0.02, foot.z + 0.05), 0.05, HIGH - 0.06, _dim(c, 0.88))
				rod(Vector3(x, 0, foot.z + 0.02), Vector3(x, HIGH, foot.z + 0.02), 0.014, _look_as(Color(0.60, 0.46, 0.28), K.PINE) if kind == "bell_tent" else ALU, 5)
			quad(Vector3(m.x - HALF - 0.05, HIGH - 0.02, lo0.z + 0.10), Vector3(m.x + HALF + 0.05, HIGH - 0.02, lo0.z + 0.10), Vector3(m.x + HALF, HIGH + 0.05, z_top - 0.05), Vector3(m.x - HALF, HIGH + 0.05, z_top - 0.05), Vector3.UP, trim, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
			var g: float = (_h - HIGH) / (_h - eave)
			_tri(tip.lerp(hi0, g), tip.lerp(hi1, g), tip, up, shade_)
		# Ropes.
		if kind != "tipi_tent":
			var p: Vector3 = at_.call(a0, 0.0)
			_stake(p + (p - Vector3(m.x, 0, m.y)).normalized() * 0.07, hi0)
	# Nobody can stand where the roof is low.
	var keep: float = float(out_at.call(1.62)) + 0.14
	for q in range(1, n):
		var a := TAU * (q - 0.5) / n
		var b := TAU * (q + 0.5) / n
		var k := keep / cos(PI / n)
		var p := Vector3(m.x + sin(a) * k, 0.0, m.y + cos(a) * k)
		var o := Vector3(m.x + sin(b) * k, 0.0, m.y + cos(b) * k)
		# (Not in front of the door.)
		if p.z > m.y and o.x > m.x + HALF and p.x < m.x + HALF:
			p = p.lerp(o, (m.x + HALF - p.x) / (o.x - p.x))
		if o.z > m.y and p.x < m.x - HALF and o.x > m.x - HALF:
			o = o.lerp(p, (o.x - m.x + HALF) / (o.x - p.x))
		_solid([p, o, o + Vector3.UP * 2.0, p + Vector3.UP * 2.0])
	rod(Vector3(m.x, 0, m.y - 0.02), Vector3(m.x, _h + (0.12 if kind == "tipi_tent" else 0.03), m.y - 0.02), 0.025, _look_as(Color(0.60, 0.46, 0.28), K.PINE) if kind == "bell_tent" else ALU, 7)
	turned(m.x, m.y, [Vector2(corner * 0.075, lerpf(_h, eave, 0.07) + 0.012), Vector2(0.03, _h + 0.025), Vector2(0, _h + 0.03)], n, trim)


## Something flat to bump into, its corners in order.
func _solid(p: Array) -> void:
	solid.append_array([at * (p[0] as Vector3), at * (p[1] as Vector3), at * (p[2] as Vector3), at * (p[0] as Vector3), at * (p[2] as Vector3), at * (p[3] as Vector3)])


## A box of camouflage cloth with slits to look out of: hunters sit in it.
func _cg_blind() -> void:
	var c := W.of(W.GP_CAMO)
	var x0 := 0.08
	var x1 := _w - 0.08
	var z0 := 0.08
	var z1 := _dp - 0.08
	var top := _h - 0.12
	var m := Vector3(_w * 0.5, 0, _dp * 0.5)
	flat(x0, x1, z0, z1, 0.010, _dim(DRAB, 0.55))
	var ways := [[Vector3(x0, 0, z0), Vector3(x1, 0, z0)], [Vector3(x0, 0, z1), Vector3(x0, 0, z0)], [Vector3(x1, 0, z0), Vector3(x1, 0, z1)]]
	for k in 3:
		var a: Vector3 = ways[k][0]
		var b: Vector3 = ways[k][1]
		var out := ((a + b) * 0.5 - m).normalized()
		var row := func(y0: float, y1: float, f0: float, f1: float, col: Color):
			quad(a.lerp(b, f0) + Vector3.UP * y0, a.lerp(b, f1) + Vector3.UP * y0, a.lerp(b, f1) + Vector3.UP * y1, a.lerp(b, f0) + Vector3.UP * y1, out, col, Vector2(f0 * 1.7, y0), Vector2(f1 * 1.7, y0), Vector2(f1 * 1.7, y1), Vector2(f0 * 1.7, y1))
		row.call(0.0, 1.22, 0.0, 1.0, c)
		row.call(1.22, 1.62, 0.0, 0.14, c)
		row.call(1.22, 1.62, 0.86, 1.0, c)
		row.call(1.62, top, 0.0, 1.0, c)
		# The flap of the window hangs down before it.
		quad(a.lerp(b, 0.15) + Vector3.UP * 1.21 + out * 0.02, a.lerp(b, 0.85) + Vector3.UP * 1.21 + out * 0.02, a.lerp(b, 0.83) + Vector3.UP * 0.92 + out * 0.06, a.lerp(b, 0.17) + Vector3.UP * 0.92 + out * 0.06, out, _dim(c, 0.72), Vector2.ZERO, Vector2(1.2, 0), Vector2(1.2, 0.3), Vector2(0, 0.3))
		_solid([a, b, b + Vector3.UP * top, a + Vector3.UP * top])
		# The hub that holds it out.
		for s: float in [0.0, 1.0]:
			rod(a.lerp(b, s) + Vector3.UP * (top if s == 0.0 else 0.05), a.lerp(b, 0.5) + Vector3.UP * 0.85 + out * 0.055, 0.007, GUM, 4)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(m.x + s * 0.46, 0, z1)
		var b := Vector3(x1 if s > 0.0 else x0, 0, z1)
		quad(a, b, b + Vector3.UP * top, a + Vector3.UP * top, Vector3.BACK, c, Vector2(a.x, 0), Vector2(b.x, 0), Vector2(b.x, top), Vector2(a.x, top))
		_solid([a, b, b + Vector3.UP * top, a + Vector3.UP * top])
	# A flap thrown to one side of the doorway.
	_barrel_up(Vector3(m.x - 0.46, 0.02, z1 + 0.035), 0.05, top - 0.04, _dim(c, 0.80))
	var tip := Vector3(m.x, _h, m.z)
	var edge := [Vector3(x0, top, z0), Vector3(x1, top, z0), Vector3(x1, top, z1), Vector3(x0, top, z1)]
	for q in 4:
		var mid: Vector3 = (edge[q] + edge[(q + 1) % 4]) * 0.5
		_tri(edge[q], edge[(q + 1) % 4], tip, (Vector3.UP * 4.0 + (mid - tip)).normalized(), _dim(c, 0.92))


## Four legs and a roof, for picnics.
func _cg_canopy() -> void:
	var v := _look_v()
	var c := _civil(v + 1)
	var x := [0.06, _w - 0.06]
	var top := _h - 0.62
	var tip := Vector3(_w * 0.5, _h, _dp * 0.5)
	var edge := [Vector3(0, top, 0), Vector3(_w, top, 0), Vector3(_w, top, _dp), Vector3(0, top, _dp)]
	for q in 4:
		var a: Vector3 = edge[q]
		var b: Vector3 = edge[(q + 1) % 4]
		var out := ((a + b) * 0.5 - Vector3(tip.x, top, tip.z)).normalized()
		_tri(a, b, tip, (out * 0.62 + Vector3.UP * 1.5).normalized(), c if q % 2 == 0 else _dim(c, 0.95))
		quad(a - Vector3.UP * 0.22, b - Vector3.UP * 0.22, b, a, out, _dim(c, 0.88), Vector2(0, 0), Vector2(_w, 0), Vector2(_w, 0.22), Vector2(0, 0.22))
		# Scissors that hold the legs apart.
		var i := -out * 0.07 - Vector3.UP * 0.04
		for k in 2:
			var f := [k * 0.5, k * 0.5 + 0.5]
			rod(a.lerp(b, f[0]) + i, a.lerp(b, f[1]) + i - Vector3.UP * 0.30, 0.009, ALU, 4)
			rod(a.lerp(b, f[0]) + i - Vector3.UP * 0.30, a.lerp(b, f[1]) + i, 0.009, ALU, 4)
	for px: float in x:
		for pz: float in x:
			box(px - 0.018, px + 0.018, 0.0, top - 0.02, pz - 0.018, pz + 0.018, _look_as(Color(0.86, 0.87, 0.88), K.PAINT), SIDES)
			box(px - 0.045, px + 0.045, 0.0, 0.012, pz - 0.045, pz + 0.045, ALU)
			bump(px - 0.03, px + 0.03, 0, top, pz - 0.03, pz + 0.03)


func _barrel_up(p: Vector3, r: float, high: float, c: Color) -> void:
	turned(p.x, p.z, [Vector2(r * 0.7, p.y), Vector2(r, p.y + high * 0.2), Vector2(r * 0.55, p.y + high * 0.55), Vector2(r, p.y + high * 0.85), Vector2(r * 0.7, p.y + high)], 8, c)


## A tarp from the ground up over two poles.
func _cg_tarp() -> void:
	var c := _look_as([Color(0.14, 0.40, 0.74), Color(0.42, 0.34, 0.22), Color(0.22, 0.42, 0.26), Color(0.70, 0.71, 0.72)][posmod(_look_v(), 4)], K.PLASTIC)
	var z1 := _dp - 0.30
	var last := []
	for q in 5:
		var f := q / 4.0
		var row := []
		for k in 5:
			var g := k / 4.0
			row.append(Vector3(lerpf(0.10, _w - 0.10, g), 0.02 + (_h - 0.06) * f - sin(f * PI) * 0.07 - sin(g * PI) * 0.06 * f, lerpf(0.10, z1, f)))
		if q > 0:
			_loft([last, row], c, Vector3(_w * 0.5, -3.0, z1 + 1.0), false)
		last = row
	for x: float in [0.10, _w - 0.10]:
		rod(Vector3(x, 0, z1), Vector3(x, _h, z1), 0.018, _look_as(Color(0.46, 0.34, 0.22), K.OAK), 6)
		_stake(Vector3(x, 0, _dp - 0.01), Vector3(x, _h - 0.05, z1))
		_stake(Vector3(x, 0, 0.02), Vector3(x, 0.03, 0.10))
		bump(x - 0.02, x + 0.02, 0, _h, z1 - 0.02, z1 + 0.02)
	flat(0.25, _w - 0.25, 0.30, z1 - 0.10, 0.008, _look_as(Color(0.34, 0.33, 0.28), K.PLASTIC))


## A net with leaves of cloth over four poles.
func _cg_net() -> void:
	var c := W.of(W.GP_CAMO)
	var n := 6
	var high := func(i: int, j: int) -> float:
		var f := i / float(n)
		var g := j / float(n)
		var corner := maxf(absf(f - 0.5), absf(g - 0.5)) * 2.0
		return _h * (0.52 if corner > 0.99 else 0.93 - 0.10 * sin(f * PI * 2.0) * sin(g * PI * 2.0)) + (0.05 if (i + j) % 2 == 0 else 0.0)
	for i in n:
		for j in n:
			var p := []
			for k: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				p.append(Vector3(_w * (i + k[0]) / n, high.call(i + k[0], j + k[1]), _dp * (j + k[1]) / n))
			var nrm: Vector3 = (p[3] - p[0]).cross(p[1] - p[0]).normalized()
			quad(p[0], p[1], p[2], p[3], nrm, _dim(c, rng.randf_range(0.70, 1.0)), Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[2].x, p[2].z), Vector2(p[3].x, p[3].z))
	detail(true)
	for q in 60:
		var x := rng.randf_range(0.62, _w - 0.62)          # (its edge slopes)
		var z := rng.randf_range(0.62, _dp - 0.62)
		var y: float = high.call(int(x / _w * n), int(z / _dp * n)) - 0.02
		var d := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * 0.09
		_tri(Vector3(x, y, z) - d, Vector3(x, y, z) + d, Vector3(x, y, z) + Vector3(d.z, rng.randf_range(-0.22, 0.10), -d.x), Vector3(d.z, 0.2, -d.x).normalized(), _dim(c, rng.randf_range(0.6, 1.0)))
	detail(false)
	for x: float in [_w / n, _w - _w / n]:
		for z: float in [_dp / n, _dp - _dp / n]:
			rod(Vector3(x, 0, z), Vector3(x, _h * 0.95, z), 0.020, _look_as(DRAB, K.PAINT), 6)
			bump(x - 0.03, x + 0.03, 0, _h * 0.9, z - 0.03, z + 0.03)
	for x: float in [0.0, _w]:
		for z: float in [0.0, _dp]:
			_stake(Vector3(x, 0, z), Vector3(x, _h * 0.52, z))


# ---- to sit and eat at, and the fire

func _cg_chair() -> void:
	var c := _civil(_look_v())
	var seat := _h * 0.50
	for s: float in [-1.0, 1.0]:
		var x := _w * 0.5 + s * _w * 0.44
		var i := _w * 0.5 + s * _w * 0.34
		rod(Vector3(x, 0.01, _dp - 0.05), Vector3(_w * 0.5 + s * _w * 0.30, _h * 0.68, 0.14), 0.011, GUM, 5)
		rod(Vector3(x, 0.01, 0.06), Vector3(x, _h * 0.68, _dp - 0.08), 0.011, GUM, 5)
		rod(Vector3(x, 0.01, 0.06), Vector3(x, _h, 0.03), 0.011, GUM, 5)
		_band([Vector3(x, _h * 0.68, _dp - 0.06), Vector3(x, _h * 0.67, _dp * 0.4), Vector3(x, _h * 0.72, 0.05)], Vector3.RIGHT, 0.07, _dim(c, 0.86))
		quad(Vector3(i, seat - 0.02, 0.10), Vector3(x, seat + 0.03, 0.10), Vector3(x, seat + 0.03, _dp - 0.10), Vector3(i, seat - 0.02, _dp - 0.10), Vector3(-s, 2, 0).normalized(), c, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.4), Vector2(0, 0.4))
	for q in 2:
		rod(Vector3(_w * (0.06 if q == 0 else 0.94), 0.02, _dp - 0.05), Vector3(_w * (0.94 if q == 0 else 0.06), seat, 0.14 if q == 0 else _dp - 0.12), 0.009, GUM, 4)
	flat(_w * 0.16, _w * 0.84, 0.10, _dp - 0.10, seat - 0.02, c)
	quad(Vector3(_w * 0.16, seat - 0.02, 0.10), Vector3(_w * 0.84, seat - 0.02, 0.10), Vector3(_w * 0.92, _h, 0.03), Vector3(_w * 0.08, _h, 0.03), Vector3(0, 0.2, 1).normalized(), c, Vector2.ZERO, Vector2(0.5, 0), Vector2(0.55, 0.5), Vector2(-0.05, 0.5))
	turned(_w * 0.90, _dp - 0.10, [Vector2(0.042, _h * 0.60), Vector2(0.046, _h * 0.69)], 9, _dim(c, 0.7))


func _cg_stool() -> void:
	var c := _civil(_look_v())
	var m := Vector3(_w * 0.5, 0, _dp * 0.5)
	for q in 3:
		var d := Vector3(sin(TAU * q / 3.0 + 0.4), 0, cos(TAU * q / 3.0 + 0.4))
		rod(m + d * _w * 0.46, m - d * _w * 0.40 + Vector3.UP * (_h - 0.02), 0.011, ALU, 6)
	turned(m.x, m.z, [Vector2(_w * 0.42, _h - 0.03), Vector2(_w * 0.44, _h - 0.005), Vector2(0, _h - 0.045)], 3, c)


func _cg_table() -> void:
	var c := _look_as([Color(0.88, 0.88, 0.85), Color(0.36, 0.38, 0.36)][posmod(_look_v(), 2)], K.PEBBLED)
	soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, c)
	for s: float in [0.0, 1.0]:
		var x := lerpf(0.10, _w - 0.10, s)
		for z: float in [0.06, _dp - 0.06]:
			rod(Vector3(x, 0, z), Vector3(x, _h - 0.03, z), 0.012, ALU, 6)
		rod(Vector3(x, 0.18, 0.06), Vector3(x, 0.18, _dp - 0.06), 0.009, ALU, 5)
		rod(Vector3(x, 0.30, _dp * 0.5), Vector3(lerpf(x, _w * 0.5, 0.6), _h - 0.04, _dp * 0.5), 0.008, ALU, 5)
	bump(0, _w, _h - 0.05, _h, 0, _dp)
	bump(0.05, _w - 0.05, 0, _h - 0.05, 0.05, _dp - 0.05)


# ------------------------------------------------------------------ in shops, garages and barracks

## Shelves of slats between two posts, open in front.
func _slatted(levels: Array, c: Color) -> void:
	for x: float in [0.02, _w - 0.02]:
		for z: float in [0.03, _dp - 0.03]:
			rod(Vector3(x, 0, z), Vector3(x, _h, z), 0.016, c, 6)
	for y: float in levels:
		box(0, _w, y - 0.025, y, 0, _dp, c)
	box(0.02, _w - 0.02, 0.05, _h, 0.0, 0.015, _dim(c, 0.80), FRONT | BACK)


func _pick(ids: Array) -> String:
	return ids[rng.randi() % ids.size()]


## Packs hang in two rows, under them bags and pads: what an outfitter's wall looks like.
func _cg_rack() -> void:
	var c := _look_as(Color(0.52, 0.40, 0.27), K.PINE)
	_slatted([0.10, 0.56, 1.22], c)
	var sign := _look_as(Color(0.18, 0.34, 0.25), K.PAINT)
	box(0.02, _w - 0.02, _h - 0.20, _h, 0.01, 0.045, sign)
	_word(["OUTDOORS", "SLEEP OUTSIDE", "GET LOST", "GONE CAMPING"][rng.randi() % 4], _w * 0.5, _h - 0.15, 0.10, 0.047, _look_as(Color(0.93, 0.90, 0.80), K.PAINT), _w - 0.2)
	var x := 0.26
	while x < _w - 0.20:
		_stands(_pick(["hiking_pack", "day_pack", "trekking_pack", "frame_pack", "hiking_pack", "day_pack", "hunting_pack", "hydration_pack"]), rng.randi() % 8, x, 1.22, _dp * 0.46, rng.randf_range(-0.06, 0.06))
		x += 0.44
	x = 0.34
	while x < _w - 0.28:
		var id := _pick(["sleeping_bag", "mummy_bag", "foam_pad", "sleeping_bag", "dome_tent", "kids_bag", "winter_bag", "air_mattress", "solo_tent"])
		_stands(id, rng.randi() % 8, x, 0.56, _dp * 0.62, 0.0)
		if id in ["sleeping_bag", "mummy_bag", "foam_pad", "kids_bag"]:
			_stands(id, rng.randi() % 8, x, 0.56, _dp * 0.26, 0.0)
		x += 0.64
	x = 0.34
	while x < _w - 0.28:
		_stands(_pick(["ice_chest", "water_can", "dome_tent", "cabin_tent", "tackle_box", "gear_bag"]) if x < _w - 0.65 else "ice_chest", rng.randi() % 8, x, 0.10, _dp * 0.5, 0.0)
		x += 0.86


## An army surplus corner.
func _cg_surplus() -> void:
	var c := _tone(Color(0.33, 0.35, 0.26), K.STEEL)
	_slatted([0.10, 0.92, 1.44], c)
	box(0.02, _w - 0.02, _h - 0.18, _h, 0.01, 0.045, _look_as(DRAB, K.PAINT))
	_word("ARMY SURPLUS", _w * 0.5, _h - 0.14, 0.10, 0.047, STENCIL, _w - 0.2)
	var x := 0.28
	while x < _w - 0.22:
		_stands(_pick(["alice_pack", "alice_pack", "molle_ruck", "army_duffel", "assault_pack", "medic_bag"]), rng.randi() % 8, x, 0.10, _dp * 0.5, rng.randf_range(-0.05, 0.05))
		x += 0.50
	x = 0.26
	while x < _w - 0.20:
		_stands(_pick(["wool_blanket", "haversack", "gas_mask_bag", "poncho_liner", "sleep_system", "field_radio", "water_can", "army_mat"]), rng.randi() % 8, x, 0.92, _dp * 0.5, 0.0)
		x += 0.56
	x = 0.14
	while x < _w - 0.10:
		_stands(_pick(["army_canteen", "big_canteen", "angle_light", "army_first_aid", "army_compass", "field_manual", "folding_shovel", "combat_knife", "butt_pack"]), rng.randi() % 8, x, 1.44, _dp * 0.55, 0.0 if rng.randf() < 0.5 else 0.3)
		x += 0.46


## What a family keeps for one week of the year.
func _cg_heap() -> void:
	var tent := _pick(["dome_tent", "cabin_tent", "dome_tent"])
	_stands("ice_chest", rng.randi() % 3, 0.31, 0, _dp * 0.42, 0.05)
	_stands(tent, rng.randi() % 8, minf(_w - 0.56, 1.05), 0, _dp * 0.28, 0.0)
	_stands("sleeping_bag", rng.randi() % 8, _w - 0.32, 0, _dp - 0.20, 0.12)
	_stands(_pick(["sleeping_bag", "kids_bag", "foam_pad"]), rng.randi() % 8, _w - 0.86, 0, _dp - 0.17, -0.10)
	_stands(_pick(["propane_lantern", "led_lantern", "storm_lantern"]) if rng.randf() < 0.8 else "tackle_box", rng.randi() % 8, 0.31, 0.36, _dp * 0.42, 0.2)
	if rng.randf() < 0.6:
		_stands("camp_chair", rng.randi() % 8, minf(_w - 0.56, 1.05), 0.27 if tent == "cabin_tent" else 0.20, _dp * 0.26, 0.0)


## The rucksacks of the army, now with everything on them.
func _rucksack(p: Vector3, c: Color) -> void:
	var v := 2 if c.r > 0.5 else rng.randi() % 2
	_stands("molle_ruck" if c.r > 0.5 else _pick(["alice_pack", "alice_pack", "molle_ruck", "assault_pack"]), v, p.x, p.y, p.z)


func _mb_rucks() -> void:
	_open_rack([0.12, 1.02, _h - 0.02], _tone(Color(0.36, 0.38, 0.30), K.STEEL))
	var c := DRAB if int(_l.get("theme", 0)) % 2 else SAND
	var n := int((_w - 0.06) / 0.50)
	for q in n:
		var x := 0.03 + (_w - 0.06) * (q + 0.5) / n
		if rng.randf() < 0.75:
			_rucksack(Vector3(x, 0.12, _dp * 0.5), c)
		if rng.randf() < 0.55:
			_stands(_pick(["assault_pack", "alice_pack", "medic_bag", "assault_pack"]), (2 if c.r > 0.5 else rng.randi() % 2), x, 1.02, _dp * 0.5)
		elif rng.randf() < 0.7:
			_stands(_pick(["sleep_system", "army_mat", "wool_blanket", "poncho_liner", "bivy"]), rng.randi() % 4, x, 1.02, _dp * 0.5, PI * 0.5)


# ------------------------------------------------------------------ medical supplies and what they come in (Medicine)

const AID_GREEN := Color(0.06, 0.44, 0.27, K.PAINT / 255.0)
const AID_WHITE := Color(0.93, 0.93, 0.90, K.PAINT / 255.0)


## The sign for first aid, a white cross on green.
func _aid_mark(x: float, y: float, z: float, r: float, ground := true) -> void:
	if ground:
		front(x - r * 1.4, x + r * 1.4, y - r * 1.4, y + r * 1.4, z, AID_GREEN)
	front(x - r, x + r, y - r * 0.34, y + r * 0.34, z + 0.001, AID_WHITE)
	front(x - r * 0.34, x + r * 0.34, y - r, y + r, z + 0.0014, AID_WHITE)


## The same on something that lies flat.
func _aid_mark_flat(x: float, y: float, z: float, r: float, c := AID_GREEN) -> void:
	flat(x - r, x + r, z - r * 0.34, z + r * 0.34, y, c)
	flat(x - r * 0.34, x + r * 0.34, z - r, z + r, y + 0.0004, c)


## One of the kits, where it stands or hangs.
func _mk_kit() -> void:
	var id := _pick(_d.kits)
	var v := rng.randi() % 8
	# (Always there: what is in it says who came before.)
	var keep := sack
	sack = null
	if _d.has("hang"):
		for s: float in [-1.0, 1.0]:
			box(_w * 0.5 + s * 0.09 - 0.012, _w * 0.5 + s * 0.09 + 0.012, 0.0, 0.012, 0.0, _dp - 0.01, ALU)
	_stands(id, v, _w * 0.5, 0.012 if _d.has("hang") else 0.0, 0.058 if _d.has("hang") else _dp * 0.5, 0.0 if _d.has("hang") else rng.randf_range(-0.12, 0.12))
	sack = keep


## A hard case with a handle, as ambulances and factories have them.
func _g_med_kit(v: int) -> void:
	var c := _look_as([Color(0.90, 0.36, 0.08), Color(0.74, 0.11, 0.09), Color(0.92, 0.91, 0.87), Color(0.08, 0.42, 0.27)][posmod(v, 4)], K.PLASTIC)
	var rim := _dim(c, 0.80)
	soft(-0.175, 0.175, 0.0, 0.122, -0.092, 0.092, 0.016, c)
	soft(-0.175, 0.175, 0.128, 0.212, -0.092, 0.092, 0.020, c)
	soft(-0.179, 0.179, 0.114, 0.136, -0.096, 0.096, 0.004, rim)
	for s: float in [-1.0, 1.0]:
		# Latches, and ribs at the corners.
		box(s * 0.105 - 0.016, s * 0.105 + 0.016, 0.094, 0.152, 0.094, 0.103, ALU)
		box(s * 0.105 - 0.011, s * 0.105 + 0.011, 0.100, 0.118, 0.103, 0.107, GUM)
		box(s * 0.150 - 0.006, s * 0.150 + 0.006, 0.018, 0.104, 0.090, 0.0955, rim)
		box(s * 0.062 - 0.012, s * 0.062 + 0.012, 0.206, 0.226, -0.013, 0.013, GUM)
	bar([Vector3(-0.062, 0.218, 0), Vector3(-0.054, 0.244, 0), Vector3(0.054, 0.244, 0), Vector3(0.062, 0.218, 0)], 0.0095, GUM, 6)
	_aid_mark(0, 0.058, 0.0935, 0.031, posmod(v, 4) != 3)
	_aid_mark_flat(0, 0.2126, 0.055, 0.020, AID_GREEN if posmod(v, 4) == 2 else AID_WHITE)
	_word("MED KIT", 0, 0.160, 0.026, 0.0932, AID_GREEN if posmod(v, 4) == 2 else AID_WHITE, 0.15)


## The big soft bag of an ambulance: stripes that shine in headlights, pockets at the ends.
func _g_trauma_bag(v: int) -> void:
	var c := _look_as([Color(0.82, 0.30, 0.09), Color(0.70, 0.12, 0.10), Color(0.14, 0.32, 0.58), Color(0.15, 0.16, 0.18)][posmod(v, 4)], K.CLOTH)
	var shine := _look_as(Color(0.80, 0.82, 0.80), K.CLOTH)
	soft(-0.185, 0.185, 0.0, 0.245, -0.105, 0.105, 0.032, c)
	for s: float in [-1.0, 1.0]:
		soft(s * 0.205 - 0.032, s * 0.205 + 0.032, 0.018, 0.180, -0.085, 0.085, 0.020, _dim(c, 0.86))
		box(s * 0.205 - 0.033, s * 0.205 + 0.033, 0.086, 0.106, -0.086, 0.086, shine)
		_band([Vector3(s * 0.115, 0.012, 0.1355), Vector3(s * 0.115, 0.200, 0.1355)], Vector3.RIGHT, 0.030, GUM)
	soft(-0.150, 0.150, 0.014, 0.176, 0.090, 0.134, 0.018, _dim(c, 0.92))
	box(-0.151, 0.151, 0.030, 0.050, 0.120, 0.1348, shine)
	front(-0.150, 0.150, 0.196, 0.203, 0.1058, GUM)
	bar([Vector3(-0.085, 0.238, 0), Vector3(-0.070, 0.292, 0), Vector3(0.070, 0.292, 0), Vector3(0.085, 0.238, 0)], 0.010, GUM, 6)
	_aid_mark(0, 0.112, 0.1352, 0.046)


## A flat steel box from the wall of a workshop.
func _g_wall_med_kit(v: int) -> void:
	var c := _look_as([Color(0.92, 0.92, 0.89), Color(0.86, 0.88, 0.84), Color(0.10, 0.42, 0.28)][posmod(v, 3)], K.ENAMEL)
	var green := posmod(v, 3) == 2
	box(-0.145, 0.145, 0.0, 0.235, -0.050, 0.022, c)
	box(-0.148, 0.148, -0.0, 0.238, 0.025, 0.046, c)
	box(-0.143, 0.143, 0.004, 0.232, 0.022, 0.025, _dim(c, 0.55))
	for y: float in [0.045, 0.190]:
		rod(Vector3(-0.1485, y - 0.018, 0.0235), Vector3(-0.1485, y + 0.018, 0.0235), 0.005, ALU, 6)
	box(0.112, 0.134, 0.100, 0.140, 0.046, 0.053, ALU)
	bar([Vector3(-0.045, 0.238, -0.012), Vector3(-0.040, 0.262, -0.012), Vector3(0.040, 0.262, -0.012), Vector3(0.045, 0.238, -0.012)], 0.0045, ALU, 5)
	_aid_mark(0, 0.135, 0.0465, 0.050, not green)
	_word("FIRST AID", 0, 0.030, 0.026, 0.0467, AID_WHITE if green else AID_GREEN, 0.17)


## Soft, flat and zipped shut: from under the seat of a car.
func _g_car_med_kit(v: int) -> void:
	var c := _look_as([Color(0.76, 0.12, 0.10), Color(0.13, 0.14, 0.16), Color(0.08, 0.40, 0.27)][posmod(v, 3)], K.CLOTH)
	soft(-0.090, 0.090, 0.0, 0.118, -0.026, 0.026, 0.018, c)
	_band([Vector3(-0.088, 0.105, 0.0), Vector3(-0.076, 0.1185, 0.0), Vector3(0.076, 0.1185, 0.0), Vector3(0.088, 0.105, 0.0)], Vector3.BACK, 0.007, WEB)
	bar([Vector3(0.076, 0.117, 0.0), Vector3(0.092, 0.110, 0.004), Vector3(0.094, 0.092, 0.005)], 0.0022, ALU, 4)
	_band([Vector3(-0.091, 0.085, 0), Vector3(-0.104, 0.060, 0), Vector3(-0.091, 0.035, 0)], Vector3.BACK, 0.016, WEB)
	_aid_mark(0, 0.060, 0.0265, 0.025, posmod(v, 3) != 2)


## A bandage in its paper.
func _g_bandage(_v: int) -> void:
	soft(-0.042, 0.042, 0, 0.013, -0.031, 0.031, 0.005, AID_WHITE)
	for s: float in [-1.0, 1.0]:
		box(s * 0.045 - 0.005, s * 0.045 + 0.005, 0.005, 0.0066, -0.031, 0.031, _dim(AID_WHITE, 0.9))
	flat(-0.041, 0.041, 0.013, 0.024, 0.0134, _look_as(Color(0.18, 0.42, 0.66), K.PAINT))
	_aid_mark_flat(-0.020, 0.0135, -0.006, 0.011, _look_as(Color(0.18, 0.42, 0.66), K.PAINT))
	flat(0.0, 0.032, -0.010, -0.006, 0.0134, _look_as(Color(0.45, 0.47, 0.50), K.PAINT))
	flat(0.0, 0.026, -0.002, 0.002, 0.0134, _look_as(Color(0.45, 0.47, 0.50), K.PAINT))


## A thick pad with a long elastic bandage, in a tough bag.
func _g_trauma_dressing(v: int) -> void:
	var c := _look_as([Color(0.36, 0.37, 0.24), Color(0.60, 0.51, 0.36)][posmod(v, 2)], K.PLASTIC)
	soft(-0.062, 0.062, 0, 0.034, -0.038, 0.038, 0.013, c)
	for s: float in [-1.0, 1.0]:
		box(s * 0.066 - 0.007, s * 0.066 + 0.007, 0.014, 0.0165, -0.037, 0.037, _dim(c, 0.82))
	flat(-0.044, 0.044, -0.022, 0.022, 0.0344, AID_WHITE)
	_aid_mark_flat(-0.024, 0.0350, 0.0, 0.013, _look_as(Color(0.12, 0.12, 0.10), K.PAINT))
	for z: float in [-0.010, 0.0, 0.010]:
		flat(0.0, 0.036, z - 0.002, z + 0.002, 0.0350, _look_as(Color(0.12, 0.12, 0.10), K.PAINT))


func _g_antiseptic_wipe(_v: int) -> void:
	var blue := _look_as(Color(0.13, 0.36, 0.62), K.PAINT)
	soft(-0.027, 0.027, 0, 0.005, -0.027, 0.027, 0.002, AID_WHITE)
	box(-0.029, 0.029, 0.0016, 0.0030, -0.029, 0.029, _dim(AID_WHITE, 0.92))
	flat(-0.026, 0.026, -0.024, -0.010, 0.0054, blue)
	flat(-0.018, 0.018, 0.000, 0.004, 0.0054, blue)
	flat(-0.018, 0.010, 0.009, 0.012, 0.0054, _dim(blue, 0.8))


## Soft metal between two layers of foam, rolled up: bent around an arm or a leg it gets stiff.
func _g_splint(v: int) -> void:
	var outside := _look_as([Color(0.92, 0.42, 0.08), Color(0.42, 0.44, 0.32)][posmod(v, 2)], K.PLASTIC)
	var inner := _look_as([Color(0.20, 0.36, 0.62), Color(0.52, 0.48, 0.38)][posmod(v, 2)], K.PLASTIC)
	turned(0, 0, [Vector2(0.044, 0), Vector2(0.044, 0.108)], 14, outside)
	turned(0, 0, [Vector2(0.044, 0.108), Vector2(0.038, 0.108)], 14, outside)
	turned(0, 0, [Vector2(0.038, 0.1081), Vector2(0.031, 0.1081)], 14, inner)
	turned(0, 0, [Vector2(0.031, 0.1080), Vector2(0.025, 0.1080)], 14, outside)
	turned(0, 0, [Vector2(0.025, 0.1081), Vector2(0.018, 0.1081)], 14, inner)
	turned(0, 0, [Vector2(0.018, 0.1080), Vector2(0.018, 0.060), Vector2(0, 0.060)], 10, _dim(inner, 0.45))
	# The end of the roll, and the band that holds it.
	box(0.012, 0.046, 0.002, 0.106, 0.036, 0.046, outside)
	turned(0, 0, [Vector2(0.0455, 0.046), Vector2(0.0455, 0.062)], 14, WEB)


func _g_tweezers(_v: int) -> void:
	for s: float in [-1.0, 1.0]:
		bar([Vector3(-0.045, 0.003, 0), Vector3(-0.010, 0.003, s * 0.0075), Vector3(0.022, 0.003, s * 0.0068), Vector3(0.046, 0.003, s * 0.0012)], 0.0022, BLADE, 5)
	box(-0.052, -0.042, 0.0006, 0.0054, -0.003, 0.003, BLADE)


func _g_sleeping_pills(_v: int) -> void:
	var c := _look_as(Color(0.16, 0.15, 0.42), K.PLASTIC)
	turned(0, 0, [Vector2(0.021, 0), Vector2(0.0225, 0.003), Vector2(0.0225, 0.058), Vector2(0.016, 0.066)], 12, c)
	turned(0, 0, [Vector2(0.0185, 0.064), Vector2(0.0185, 0.082), Vector2(0, 0.082)], 12, AID_WHITE)
	turned(0, 0, [Vector2(0.0228, 0.012), Vector2(0.0228, 0.048)], 12, _look_as(Color(0.72, 0.74, 0.90), K.PAINT))
	# A moon on the label.
	var pts := []
	for q in 7:
		var a := lerpf(-1.9, 1.9, q / 6.0)
		pts.append(Vector3(-0.001 - cos(a) * 0.009, 0.030 + sin(a) * 0.010, 0.0234))
	bar(pts, 0.0017, _look_as(Color(0.95, 0.85, 0.42), K.PAINT), 4)
