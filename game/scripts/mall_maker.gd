class_name MallMaker
extends GunPawnMaker
## Builds the designs of FurnitureMall. Knows everything the makers before it do. The look has the colors of the
## store: "back" and "ink", and "goods", the textures of what it sells.

const STONY := Color(0.72, 0.67, 0.59, K.GRANITE / 255.0)
const SOIL := Color(0.24, 0.17, 0.12, K.CONFETTI / 255.0)
const LEAF := Color(0.24, 0.42, 0.20, K.PLASTIC / 255.0)
const GILDED := Color(0.84, 0.64, 0.24, K.HAMMERED / 255.0)
const SNOW := Color(0.94, 0.95, 0.97, K.CLOTH / 255.0)
const LAMPS := Color(1.0, 0.86, 0.52, K.AM_LAMP / 255.0)
const PALE_WOOD := Color(0.76, 0.62, 0.44, K.OAK / 255.0)
const HORSES := [Color(0.94, 0.92, 0.88), Color(0.44, 0.28, 0.18), Color(0.20, 0.18, 0.18), Color(0.82, 0.66, 0.44), Color(0.62, 0.62, 0.66)]


func _back(skin := K.ENAMEL) -> Color:
	return _tone(_l.get("back", Color(0.30, 0.42, 0.52)), skin)


func _ink(skin := K.ENAMEL) -> Color:
	return _tone(_l.get("ink", Color(0.92, 0.92, 0.90)), skin)


func _what(other := K.G_KITCHEN) -> int:
	var g: Array = _l.get("goods", [])
	return g[rng.randi() % g.size()] if not g.is_empty() else other


func _color() -> Color:
	return COLOURS[rng.randi() % COLOURS.size()].lerp(Color(0.75, 0.75, 0.75), rng.randf() * 0.5)


## Something round, for what you bump into.
func _round_bump(r: float, h: float) -> void:
	var c := Vector2(_w, _dp) * 0.5
	for a: Array in [[r, r * 0.42], [r * 0.42, r], [r * 0.74, r * 0.74]]:
		bump(c.x - a[0], c.x + a[0], 0, h, c.y - a[1], c.y + a[1])


# ------------------------------------------------------------------ the concourses

func _horse(p: Vector3, turn: float, s: float, c: Color) -> void:
	inside(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), p), func():
		var coat := _tone(c, K.PLASTIC)
		var mane := _tone(c.darkened(0.5) if c.v > 0.5 else Color(0.86, 0.74, 0.5), K.PLASTIC)
		for e: Array in [[-0.38, -0.58, -0.10], [-0.34, -0.50, 0.10], [0.24, 0.46, -0.10], [0.20, 0.36, 0.10]]:
			var knee := Vector3(lerpf(e[0], e[1], 0.6), -0.30, e[2])
			rod(Vector3(e[0], -0.08, e[2]), knee, 0.055, coat, 6)
			rod(knee, Vector3(e[1], -0.46, e[2]), 0.04, coat, 6)
		soft(-0.46, 0.34, -0.18, 0.20, -0.17, 0.17, 0.15, coat)
		rod(Vector3(0.24, 0.06, 0), Vector3(0.50, 0.46, 0), 0.11, coat, 8)
		soft(0.40, 0.64, 0.36, 0.60, -0.09, 0.09, 0.08, coat)
		soft(0.56, 0.76, 0.30, 0.47, -0.07, 0.07, 0.06, coat.lightened(0.15))
		rod(Vector3(0.18, 0.24, 0), Vector3(0.42, 0.60, 0), 0.06, mane, 5)
		rod(Vector3(-0.42, 0.10, 0), Vector3(-0.62, -0.16, 0), 0.05, mane, 5)
		soft(-0.20, 0.12, 0.16, 0.27, -0.19, 0.19, 0.05, _tone(_color(), K.LEATHER))
		box(-0.26, 0.16, -0.02, 0.12, -0.178, 0.178, _tone(_color(), K.VELVET), FRONT | BACK))


func _ml_carousel() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var r := _w * 0.5
	var red := Color(0.72, 0.12, 0.14, K.ENAMEL / 255.0)
	var cream := Color(0.94, 0.88, 0.74, K.ENAMEL / 255.0)
	turned(c.x, c.y, [Vector2(r, 0.0), Vector2(r, 0.26), Vector2(r - 0.05, 0.30), Vector2(0.0, 0.301)], 28, _tone(Color(0.60, 0.44, 0.30), K.PLANKS))
	turned(c.x, c.y, [Vector2(0.95, 0.30), Vector2(0.95, 3.0), Vector2(1.10, 3.1)], 12, cream)
	for q in 12:
		var a := TAU * (q + 0.5) / 12.0
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(c.x + cos(a) * 0.95, 0, c.y + sin(a) * 0.95)), func(): front(-0.17, 0.17, 0.9, 2.5, 0.01, MIRROR))
	# The top: a striped tent with a border of lamps.
	var n := 16
	for q in n:
		var a := TAU * q / n
		var b := TAU * (q + 1) / n
		var p := Vector3(c.x + cos(a) * r, 0, c.y + sin(a) * r)
		var s := Vector3(c.x + cos(b) * r, 0, c.y + sin(b) * r)
		var out := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		var col := red if q % 2 == 0 else cream
		var mid := Vector3(c.x, _h, c.y)
		quad(p + Vector3.UP * (_h - 0.62), s + Vector3.UP * (_h - 0.62), mid, mid, (out + Vector3.UP * 3.0).normalized(), col, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		quad(p + Vector3.UP * (_h - 1.10), s + Vector3.UP * (_h - 1.10), s + Vector3.UP * (_h - 0.60), p + Vector3.UP * (_h - 0.60), out, cream if q % 2 == 0 else red, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.5), Vector2(0, 0.5))
		quad(p + Vector3.UP * (_h - 1.10), s + Vector3.UP * (_h - 1.10), mid - Vector3.UP * 0.9, mid - Vector3.UP * 0.9, Vector3.DOWN, cream.darkened(0.15), Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		_ball(p.lerp(s, 0.5) + Vector3.UP * (_h - 0.85) + out * 0.02, 0.07, LAMPS)
		_ball(p + Vector3.UP * (_h - 0.58), 0.05, GILDED)
	# Horses, frozen in the middle of a round.
	for ring in 2:
		var many := 12 if ring == 0 else 8
		var at_ := r - 0.75 if ring == 0 else r - 2.05
		for q in many:
			var a := TAU * (q + 0.5 * ring) / many
			var y := 1.10 + 0.22 * sin(q * 2.4 + ring)
			var p := Vector3(c.x + cos(a) * at_, y, c.y + sin(a) * at_)
			rod(Vector3(p.x, 0.30, p.z), Vector3(p.x, _h - 1.0, p.z), 0.024, GILDED, 6)
			_horse(p, -a - PI * 0.5, 1.0, HORSES[rng.randi() % HORSES.size()])
			bump(p.x - 0.35, p.x + 0.35, 0.3, 1.5, p.z - 0.35, p.z + 0.35)
	_round_bump(r - 0.05, 0.30)
	bump(c.x - 0.9, c.x + 0.9, 0.3, 3.0, c.y - 0.9, c.y + 0.9)


func _ml_fountain() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var r := _w * 0.5
	turned(c.x, c.y, [Vector2(r, 0.0), Vector2(r, 0.46), Vector2(r - 0.36, 0.48), Vector2(r - 0.38, 0.30)], 24, STONY)
	turned(c.x, c.y, [Vector2(r - 0.37, 0.34), Vector2(0.0, 0.341)], 24, _tone(Color(0.30, 0.52, 0.58), K.ENAMEL))
	detail(true)
	for q in int(r * 14.0):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (r - 0.5)
		var x := c.x + cos(a) * d
		var z := c.y + sin(a) * d
		flat(x - 0.02, x + 0.02, z - 0.02, z + 0.02, 0.345, Color(0.70, 0.42, 0.22, K.HAMMERED / 255.0))
	detail(false)
	var top := _h
	turned(c.x, c.y, [Vector2(0.42, 0.30), Vector2(0.30, 0.55), Vector2(0.16, 0.70), Vector2(0.18, top * 0.48), Vector2(r * 0.42, top * 0.60), Vector2(r * 0.44, top * 0.64), Vector2(0.0, top * 0.60)], 18, STONY)
	turned(c.x, c.y, [Vector2(r * 0.42, top * 0.625), Vector2(0.0, top * 0.626)], 18, _tone(Color(0.36, 0.60, 0.66), K.ENAMEL))
	turned(c.x, c.y, [Vector2(0.12, top * 0.60), Vector2(0.09, top * 0.80), Vector2(r * 0.20, top * 0.88), Vector2(r * 0.21, top * 0.91), Vector2(0.0, top * 0.90)], 14, STONY)
	_ball(Vector3(c.x, top * 0.95, c.y), 0.10, STONY)
	_round_bump(r, 0.48)
	bump(c.x - 0.4, c.x + 0.4, 0, top, c.y - 0.4, c.y + 0.4)


func _fir(x: float, z: float, h: float, r: float) -> void:
	turned(x, z, [Vector2(0.06, 0.0), Vector2(0.06, 0.35)], 6, _tone(Color(0.34, 0.24, 0.17), K.BARN))
	for q in 4:
		var y := 0.25 + (h - 0.3) * q / 4.0
		var k := 1.0 - q * 0.23
		turned(x, z, [Vector2(r * k, y), Vector2(r * k * 0.98, y + 0.03), Vector2(r * k * 0.30, y + (h - 0.2) * 0.34)], 11, _tone(Color(0.13, 0.33, 0.17), K.KNIT))
	for q in 26:
		var a := q * 2.4
		var t := (q + 0.5) / 26.0
		var d := r * (1.0 - t) * 0.92 + 0.05
		_ball(Vector3(x + cos(a) * d, 0.34 + (h - 0.45) * t, z + sin(a) * d), 0.045, LAMPS if q % 3 == 0 else _tone(TOYS[q % TOYS.size()], K.ENAMEL))
	_ball(Vector3(x, h, z), 0.09, GILDED)


func _present(x: float, z: float, s: float) -> void:
	thing("gift_box")
	var c := _tone(TOYS[rng.randi() % TOYS.size()], K.ENAMEL)
	var h := s * rng.randf_range(0.6, 1.1)
	box(x - s * 0.5, x + s * 0.5, 0.12, 0.12 + h, z - s * 0.5, z + s * 0.5, c)
	var b := _tone(Color(0.94, 0.90, 0.78), K.ENAMEL)
	box(x - s * 0.07, x + s * 0.07, 0.12, 0.125 + h, z - s * 0.51, z + s * 0.51, b)
	box(x - s * 0.51, x + s * 0.51, 0.12, 0.125 + h, z - s * 0.07, z + s * 0.07, b)
	_ball(Vector3(x, 0.14 + h, z), s * 0.12, b)
	done()


func _ml_tree() -> void:
	_fir(_w * 0.5, _dp * 0.5, _h - 0.1, _w * 0.48)


func _ml_santa() -> void:
	soft(0, _w, 0, 0.12, 0, _dp, 0.05, SNOW)
	# A little house front with snow on the roof, the throne before it.
	var x0 := _w * 0.5 - 1.3
	var x1 := _w * 0.5 + 1.3
	box(x0, x1, 0.12, 2.3, 0.10, 0.55, _tone(Color(0.62, 0.40, 0.24), K.PLANKS))
	for s: float in [-1.0, 1.0]:
		var m := _w * 0.5
		quad(Vector3(m, 3.25, 0.0), Vector3(m, 3.25, 0.80), Vector3(m + s * 1.65, 2.15, 0.80), Vector3(m + s * 1.65, 2.15, 0.0), Vector3(s * 0.55, 0.83, 0), SNOW, Vector2.ZERO, Vector2(0.8, 0), Vector2(0.8, 2), Vector2(0, 2))
		quad(Vector3(m, 3.18, 0.0), Vector3(m, 3.18, 0.80), Vector3(m + s * 1.65, 2.08, 0.80), Vector3(m + s * 1.65, 2.08, 0.0), Vector3(-s * 0.55, -0.83, 0), _tone(Color(0.62, 0.14, 0.14), K.PLANKS), Vector2.ZERO, Vector2(0.8, 0), Vector2(0.8, 2), Vector2(0, 2))
		box(m + s * 0.95 - 0.22, m + s * 0.95 + 0.22, 1.05, 1.65, 0.55, 0.57, LAMPS, FRONT)
		box(m + s * 0.95 - 0.02, m + s * 0.95 + 0.02, 1.05, 1.65, 0.57, 0.585, SNOW, FRONT)
	quad(Vector3(x0, 2.3, 0.55), Vector3(x1, 2.3, 0.55), Vector3(_w * 0.5, 3.16, 0.55), Vector3(_w * 0.5, 3.16, 0.55), Vector3.BACK, _tone(Color(0.62, 0.40, 0.24), K.PLANKS), Vector2.ZERO, Vector2(2.6, 0), Vector2(1.3, 0.9), Vector2(1.3, 0.9))
	var velvet := _tone(Color(0.62, 0.08, 0.10), K.VELVET)
	var c := _w * 0.5
	box(c - 0.75, c + 0.75, 0.12, 0.28, 0.6, 1.9, velvet)
	soft(c - 0.45, c + 0.45, 0.28, 0.72, 0.80, 1.45, 0.06, velvet)
	soft(c - 0.45, c + 0.45, 0.70, 1.85, 0.72, 0.90, 0.08, velvet)
	for s: float in [-1.0, 1.0]:
		soft(c + s * 0.48 - 0.07, c + s * 0.48 + 0.07, 0.28, 1.00, 0.76, 1.45, 0.03, GILDED)
		_ball(Vector3(c + s * 0.42, 1.92, 0.80), 0.08, GILDED)
	_fir(0.75, 0.85, 2.7, 0.70)
	_fir(_w - 0.75, 0.85, 2.7, 0.70)
	for e: Array in [[0.9, 1.9, 0.42], [1.35, 1.65, 0.30], [0.55, 2.35, 0.34], [_w - 0.9, 1.9, 0.40], [_w - 1.4, 1.75, 0.28], [_w - 0.6, 2.4, 0.36]]:
		_present(e[0], e[1], e[2])
	# Candy canes and a chain along the line of children.
	for e: Array in [[0.25, _dp - 0.2], [_w * 0.33, _dp - 0.2], [_w * 0.67, _dp - 0.2], [_w - 0.25, _dp - 0.2], [0.25, _dp * 0.55], [_w - 0.25, _dp * 0.55]]:
		var p := Vector3(e[0], 0.12, e[1])
		for q in 6:
			rod(p + Vector3.UP * 0.16 * q, p + Vector3.UP * 0.16 * (q + 1), 0.035, _tone(Color(0.78, 0.08, 0.10) if q % 2 == 0 else Color(0.94, 0.94, 0.94), K.ENAMEL), 7)
		bar([p + Vector3(0, 0.96, 0), p + Vector3(0.04, 1.08, 0), p + Vector3(0.12, 1.12, 0), p + Vector3(0.19, 1.05, 0)], 0.035, _tone(Color(0.78, 0.08, 0.10), K.ENAMEL), 7)
	for x: float in [0.25, _w * 0.67]:
		rod(Vector3(x, 0.75, _dp - 0.2), Vector3(x + _w * 0.33 - 0.25, 0.75, _dp - 0.2), 0.018, velvet, 5)
	bump(x0, x1, 0, 2.3, 0.1, 1.5)
	bump(0.2, 1.3, 0, 2.0, 0.3, 1.4)
	bump(_w - 1.3, _w - 0.2, 0, 2.0, 0.3, 1.4)
	bump(0, _w, 0, 0.12, 0, _dp)


func _leaves_at(p: Vector3, h: float, n: int) -> void:
	for q in n:
		var a := rng.randf() * TAU
		var lean := rng.randf_range(0.15, 0.55)
		var t := p + Vector3(cos(a) * lean * h, h * rng.randf_range(0.6, 1.0), sin(a) * lean * h)
		var side_ := Vector3(-sin(a), 0, cos(a)) * h * 0.10
		var mid := p.lerp(t, 0.55) + Vector3.UP * h * 0.08
		var c := LEAF.lightened(rng.randf() * 0.18).darkened(rng.randf() * 0.2)
		quad(p, mid - side_, t, mid + side_, Vector3(cos(a) * 0.4, 0.9, sin(a) * 0.4).normalized(), c, Vector2(0, 0), Vector2(0.1, 0.5), Vector2(0, 1), Vector2(-0.1, 0.5))


func _palm(p: Vector3, h: float) -> void:
	rod(p, p + Vector3(0.05, h * 0.6, 0.02), 0.045, _tone(Color(0.46, 0.36, 0.25), K.BARN), 6)
	_leaves_at(p + Vector3(0.05, h * 0.55, 0.02), h * 0.55, 13 if not far else 6)


func _ml_planter() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.04, STONY)
	flat(0.08, _w - 0.08, 0.08, _dp - 0.08, _h + 0.004, SOIL)
	for q in 4:
		_leaves_at(Vector3(_w * (q + 0.5) / 4.0, _h, _dp * rng.randf_range(0.35, 0.65)), rng.randf_range(0.45, 0.95), 9 if not far else 4)


func _ml_planter_big() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var r := _w * 0.5
	turned(c.x, c.y, [Vector2(r - 0.10, 0.0), Vector2(r - 0.10, 0.40), Vector2(r, 0.42), Vector2(r, _h - 0.02), Vector2(r - 0.42, _h), Vector2(r - 0.42, _h + 0.18), Vector2(r - 0.52, _h + 0.18), Vector2(r - 0.54, _h + 0.10), Vector2(0.0, _h + 0.10)], 20, STONY)
	turned(c.x, c.y, [Vector2(r - 0.54, _h + 0.105), Vector2(0.0, _h + 0.106)], 20, SOIL)
	turned(c.x, c.y, [Vector2(r + 0.005, _h - 0.05), Vector2(r + 0.005, _h + 0.005), Vector2(r - 0.40, _h + 0.006)], 20, PALE_WOOD)
	_palm(Vector3(c.x, _h, c.y), 3.0)
	for q in 7:
		var a := TAU * q / 7.0
		_leaves_at(Vector3(c.x + cos(a) * 0.55, _h + 0.1, c.y + sin(a) * 0.55), rng.randf_range(0.5, 0.8), 7 if not far else 3)


## Two benches back to back.
func _ml_bench() -> void:
	for x: float in [0.18, _w - 0.24]:
		box(x, x + 0.06, 0, _h - 0.04, 0.10, _dp - 0.10, DARK_STEEL)
	for q in 8:
		var z := 0.04 + q * (_dp - 0.08) / 8.0
		if q in [3, 4]:
			continue
		soft(0, _w, _h - 0.05, _h, z, z + (_dp - 0.08) / 8.0 - 0.015, 0.01, PALE_WOOD)
	for s: float in [-1.0, 1.0]:
		for q in 3:
			var y := _h + 0.06 + q * 0.13
			var z := _dp * 0.5 + s * (0.08 - 0.015 * q)
			box(0, _w, y, y + 0.10, minf(z, z + s * 0.03), maxf(z, z + s * 0.03), PALE_WOOD)
	for x: float in [0.18, _w - 0.24]:
		box(x, x + 0.06, _h - 0.04, _h + 0.44, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, DARK_STEEL)


func _ml_directory() -> void:
	soft(0, _w, 0, 0.12, 0, _dp, 0.02, DARK_STEEL)
	soft(0.05, _w - 0.05, 0.12, _h, 0.08, _dp - 0.08, 0.02, _tone(Color(0.20, 0.24, 0.28), K.ENAMEL))
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			front(-0.48, 0.48, 0.55, _h - 0.35, _dp * 0.5 - 0.075, _tone(Color(0.93, 0.93, 0.90), K.AM_LAMP))
			var i := 0
			# The plan of the mall, as far as anybody can read it, and the list of the stores.
			for q in 9:
				var x := -0.42 + 0.093 * q
				for s in 2:
					front(x, x + 0.082, 1.28 + s * 0.20, 1.40 + s * 0.20, _dp * 0.5 - 0.072, _tone(TOYS[(q * 5 + s * 3) % TOYS.size()].lerp(Color.WHITE, 0.45), K.AM_LAMP))
			front(-0.03, 0.03, 1.41, 1.47, _dp * 0.5 - 0.071, _tone(Color(0.85, 0.05, 0.05), K.AM_LAMP))
			for col in 3:
				for row in 11:
					var x := -0.42 + 0.30 * col
					front(x, x + 0.10 + 0.13 * absf(sin(row * 2.7 + col * 1.3)), 0.62 + row * 0.052, 0.64 + row * 0.052, _dp * 0.5 - 0.072, _tone(Color(0.25, 0.27, 0.30), K.AM_LAMP))
				i += 1)


func _ml_kiosk() -> void:
	var back := _back()
	# A ring of counters with room for one bored person in the middle.
	for e: Array in [[0.0, _w, 0.0, 0.55], [0.0, _w, _dp - 0.55, _dp], [0.0, 0.55, 0.55, _dp - 0.55]]:
		box(e[0], e[1], 0, 0.55, e[2], e[3], back, SIDES)
		box(e[0], e[1], 0.55, 0.60, e[2], e[3], PALE_WOOD)
		box(e[0] + 0.01, e[1] - 0.01, 0.60, 0.98, e[2] + 0.01, e[3] - 0.01, GLASS, SIDES)
		soft(e[0], e[1], 0.98, 1.02, e[2], e[3], 0.01, PALE_WOOD)
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			row_of(-_w * 0.5 + 0.10, _w * 0.5 - 0.10, 0.62, 0.92, _dp * 0.5 - 0.006, _what(K.G_GADGETS))
			for q in 3:
				var x := -_w * 0.5 + 0.3 + q * (_w - 0.6) / 3.0
				# Little stands on the counter.
				box(x, x + 0.70, 1.02, 1.05, _dp * 0.5 - 0.45, _dp * 0.5 - 0.10, BLACK)
				if rng.randf() < 0.8:
					row_of(x + 0.03, x + 0.67, 1.05, 1.42, _dp * 0.5 - 0.20, _what(K.G_GADGETS))
					box(x + 0.02, x + 0.68, 1.05, 1.43, _dp * 0.5 - 0.40, _dp * 0.5 - 0.21, back.lightened(0.1)))
	for x: float in [0.06, _w - 0.12]:
		for z: float in [0.06, _dp - 0.12]:
			box(x, x + 0.06, 1.02, _h - 0.42, z, z + 0.06, STEEL, SIDES)
	box(0, _w, _h - 0.45, _h, 0, _dp, back)
	box(-0.03, _w + 0.03, _h - 0.03, _h + 0.02, -0.03, _dp + 0.03, _ink())
	box(-0.03, _w + 0.03, _h - 0.47, _h - 0.43, -0.03, _dp + 0.03, _ink())
	soft(_w - 0.95, _w - 0.60, 1.02, 1.22, 0.15, 0.42, 0.02, BLACK)


func _ml_ride() -> void:
	var z := _dp * 0.5
	var c := _tone(TOYS[rng.randi() % TOYS.size()], K.ENAMEL)
	soft(0.04, _w - 0.04, 0, 0.22, 0.04, _dp - 0.04, 0.05, DARK_STEEL)
	rod(Vector3(_w * 0.5, 0.2, z), Vector3(_w * 0.5, 0.45, z), 0.07, STEEL, 8)
	if rng.randf() < 0.5:         # a rocket
		inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 + 0.25), Vector3(0.18, 0.62, z)), func():
			turned(0, 0, [Vector2(0.10, 0.0), Vector2(0.24, 0.15), Vector2(0.27, 0.55), Vector2(0.22, 0.95), Vector2(0.0, 1.30)], 14, c)
			for q in 4:
				inside(Transform3D(Basis(Vector3.UP, q * PI * 0.5 + 0.7), Vector3.ZERO), func(): box(0.20, 0.42, -0.02, 0.30, -0.02, 0.02, _tone(Color(0.92, 0.92, 0.88), K.ENAMEL))))
		soft(_w * 0.42, _w * 0.62, 0.78, 1.10, z - 0.17, z + 0.17, 0.05, _tone(Color(0.16, 0.16, 0.18), K.LEATHER))
	else:                          # a car
		soft(0.10, _w - 0.10, 0.40, 0.72, 0.08, _dp - 0.08, 0.12, c)
		soft(0.10, 0.55, 0.60, 0.90, 0.12, _dp - 0.12, 0.12, c)
		soft(0.50, 0.95, 0.66, 0.78, 0.18, _dp - 0.18, 0.04, _tone(Color(0.16, 0.16, 0.18), K.LEATHER))
		quad(Vector3(_w - 0.55, 0.72, 0.14), Vector3(_w - 0.55, 0.72, _dp - 0.14), Vector3(_w - 0.72, 1.08, _dp - 0.18), Vector3(_w - 0.72, 1.08, 0.18), Vector3(0.9, 0.4, 0), GLASS, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		for x: float in [0.36, _w - 0.36]:
			for s: float in [0.06, _dp - 0.06]:
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.44, s)), func(): turned(0, 0, [Vector2(0.0, -0.05), Vector2(0.17, -0.05), Vector2(0.17, 0.05), Vector2(0.0, 0.05)], 12, BLACK))
		for s: float in [0.24, _dp - 0.24]:
			_ball(Vector3(_w - 0.12, 0.58, s), 0.07, LAMPS)
	soft(0.0, 0.14, 0.22, 0.95, _dp - 0.20, _dp - 0.02, 0.02, _tone(Color(0.90, 0.76, 0.20), K.ENAMEL))


func _ml_massage() -> void:
	var c := _tone(Color(0.14, 0.13, 0.14), K.LEATHER)
	soft(0, 0.20, 0, 0.66, 0.15, _dp - 0.25, 0.07, c)
	soft(_w - 0.20, _w, 0, 0.66, 0.15, _dp - 0.25, 0.07, c)
	soft(0.18, _w - 0.18, 0.12, 0.46, 0.20, _dp - 0.35, 0.07, c.lightened(0.1))
	quad(Vector3(0.18, 0.12, _dp - 0.30), Vector3(_w - 0.18, 0.12, _dp - 0.30), Vector3(_w - 0.18, 0.44, _dp - 0.34), Vector3(0.18, 0.44, _dp - 0.34), Vector3.BACK, c, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.40, 0.30)), func():
		soft(0.16, _w - 0.16, 0.0, 0.84, -0.10, 0.12, 0.09, c.lightened(0.06))
		soft(0.26, _w - 0.26, 0.62, 0.84, 0.06, 0.18, 0.05, c))
	soft(_w - 0.18, _w - 0.02, 0.66, 0.92, _dp - 0.62, _dp - 0.52, 0.02, _tone(Color(0.80, 0.16, 0.12), K.ENAMEL))


func _ml_trash() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.03, _tone(Color(0.56, 0.44, 0.33), K.PEBBLED))
	box(0.05, _w - 0.05, 0.10, _h - 0.38, _dp, _dp + 0.012, _tone(Color(0.70, 0.58, 0.44), K.OAK), FRONT)
	front(0.10, _w - 0.10, _h - 0.30, _h - 0.12, _dp + 0.003, BLACK)
	soft(-0.02, _w + 0.02, _h, _h + 0.04, -0.01, _dp + 0.02, 0.01, DARK_STEEL)
	if rng.randf() < 0.6:
		_cup(_w * rng.randf_range(0.25, 0.75), _h + 0.04, _dp * 0.5, 0.15, _tone(_color(), K.PLASTIC))


func _ml_payphone() -> void:
	box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0, 0.85, 0.02, 0.14, DARK_STEEL)
	box(0, 0.03, 0.85, _h, 0, _dp, _tone(Color(0.24, 0.40, 0.60), K.PLASTIC))
	box(_w - 0.03, _w, 0.85, _h, 0, _dp, _tone(Color(0.24, 0.40, 0.60), K.PLASTIC))
	box(0, _w, 0.85, _h, 0, 0.03, STEEL)
	box(0, _w, 0.85, 0.89, 0, _dp, STEEL)
	soft(0.20, 0.52, 1.02, 1.58, 0.03, 0.18, 0.02, BLACK)
	for q in 12:
		var x := 0.34 + 0.05 * (q % 3)
		front(x, x + 0.034, 1.18 + 0.045 * (q / 3), 1.212 + 0.045 * (q / 3), 0.183, STEEL)
	soft(0.215, 0.275, 1.16, 1.46, 0.17, 0.24, 0.025, _tone(Color(0.1, 0.1, 0.1), K.PLASTIC))
	bar([Vector3(0.24, 1.17, 0.2), Vector3(0.28, 0.98, 0.24), Vector3(0.36, 1.03, 0.16)], 0.008, STEEL, 5)


func _ml_table() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(0.28, 0.0), Vector2(0.27, 0.03), Vector2(0.04, 0.05), Vector2(0.04, _h - 0.04)], 10, DARK_STEEL)
	soft(0, _w, _h - 0.035, _h, 0, _dp, 0.012, _tone([Color(0.80, 0.72, 0.60), Color(0.62, 0.70, 0.70), Color(0.78, 0.76, 0.72)][int(_l.get("theme", 0)) % 3], K.FORMICA))
	detail(true)
	if rng.randf() < 0.55:
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)), Vector3(c.x, 0, c.y)), func():
			soft(-0.20, 0.20, _h, _h + 0.018, -0.14, 0.14, 0.01, _tone(_color(), K.PLASTIC))
			_cup(0.12, _h + 0.018, -0.05, 0.15, _tone(_color(), K.PLASTIC))
			soft(-0.15, 0.02, _h + 0.018, _h + 0.05, -0.08, 0.08, 0.015, _tone(Color(0.94, 0.94, 0.92), K.PLASTIC)))


func _ml_chair() -> void:
	var c := _tone([Color(0.24, 0.42, 0.46), Color(0.70, 0.34, 0.18), Color(0.20, 0.21, 0.23)][int(_l.get("theme", 0)) % 3], K.PLASTIC)
	for x: float in [0.04, _w - 0.04]:
		rod(Vector3(x, 0, _dp - 0.04), Vector3(x, 0.44, _dp - 0.08), 0.012, STEEL, 5)
		rod(Vector3(x, 0, 0.02), Vector3(x, _h - 0.05, 0.06), 0.012, STEEL, 5)
	soft(0.01, _w - 0.01, 0.43, 0.46, 0.06, _dp, 0.012, c)
	soft(0.02, _w - 0.02, 0.58, _h, 0.04, 0.07, 0.012, c)


# ------------------------------------------------------------------ food

func _ml_foodcounter() -> void:
	box(0, _w, 0, 0.10, 0.06, _dp - 0.06, BLACK, SIDES)
	box(0, _w, 0.10, _h - 0.05, 0.03, _dp - 0.03, _back(), SIDES)
	box(0, _w, 0.72, 0.80, _dp - 0.03, _dp - 0.02, _ink(), FRONT)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, _tone(Color(0.72, 0.71, 0.68), K.GRANITE))
	if _l.get("till", false):
		var x := _w * 0.5
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3(x, _h, 0.25)), func():
			soft(-0.20, 0.20, 0.0, 0.10, -0.18, 0.18, 0.015, BLACK)
			_panel(-0.18, 0.18, 0.14, 0.40, -0.03, 0.01, K.AM_TILL, BLACK))
		row_of(x + 0.45, _w - 0.10, _h, _h + 0.2, 0.40, K.SNACKS)
	else:                          # pans of something behind glass
		for q in 4:
			var x := 0.08 + q * (_w - 0.16) / 4.0
			box(x, x + (_w - 0.16) / 4.0 - 0.03, _h - 0.02, _h + 0.03, 0.10, 0.52, STEEL)
			print_top(x + 0.02, x + (_w - 0.16) / 4.0 - 0.05, 0.12, 0.50, _h + 0.031, print_of([K.SB_HOTCASE, K.HP_MEAL, K.G_DELI, K.TS_TACOS, K.CB_SALAD, K.SB_ROLLER][rng.randi() % 6]))
		quad(Vector3(0.02, _h, _dp - 0.12), Vector3(_w - 0.02, _h, _dp - 0.12), Vector3(_w - 0.02, _h + 0.38, _dp - 0.34), Vector3(0.02, _h + 0.38, _dp - 0.34), Vector3(0, 0.4, 0.9), GLASS, Vector2.ZERO, Vector2(2, 0), Vector2(2, 0.4), Vector2(0, 0.4))
		box(0.02, _w - 0.02, _h + 0.38, _h + 0.40, 0.10, _dp - 0.33, STEEL)
		for x: float in [0.03, _w - 0.05]:
			box(x, x + 0.02, _h, _h + 0.38, 0.12, 0.14, STEEL, SIDES)


func _ml_menu() -> void:
	box(0, _w, 0, _h, 0, _dp, BLACK)
	var ink := _ink(K.AM_LAMP)
	var back := _back(K.AM_LAMP)
	if absf(ink.get_luminance() - back.get_luminance()) < 0.25:
		ink = Color(0.96, 0.95, 0.90, K.AM_LAMP / 255.0)
	for q in 3:
		var x0 := 0.03 + q * _w / 3.0
		var x1 := (q + 1) * _w / 3.0 - 0.03
		front(x0, x1, 0.03, _h - 0.03, _dp + 0.002, back.darkened(0.25))
		front(x0 + 0.04, x1 - 0.10, _h - 0.16, _h - 0.09, _dp + 0.004, ink)
		if q == 1:
			print_front(x0 + 0.12, x1 - 0.12, 0.08, _h - 0.22, _dp + 0.004, print_of([K.MF_BURGERS, K.BQ_BURGERS, K.CB_BURGERS, K.TS_TACOS, K.HP_MEAL][rng.randi() % 5]))
			continue
		for row in 6:
			var y := 0.08 + row * 0.085
			front(x0 + 0.04, x0 + 0.30 + 0.12 * absf(sin(row * 3.1 + q)), y, y + 0.03, _dp + 0.004, ink.lerp(back, 0.2))
			front(x1 - 0.14, x1 - 0.05, y, y + 0.03, _dp + 0.004, _tone(Color(0.98, 0.80, 0.30), K.AM_LAMP))


func _ml_concession() -> void:
	box(0, _w, 0, 0.45, 0.03, _dp - 0.03, _back(), SIDES)
	box(0.01, _w - 0.01, 0.45, _h - 0.05, 0.05, _dp - 0.05, GLASS, SIDES)
	for q in 2:
		row_of(0.08, _w - 0.08, 0.47 + q * 0.29, 0.70 + q * 0.29, _dp - 0.046, K.G_CANDY)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, _tone(Color(0.20, 0.20, 0.22), K.GRANITE))
	# The popcorn machine.
	var x := 0.15
	box(x, x + 0.80, _h, _h + 0.10, 0.12, 0.62, _tone(Color(0.72, 0.10, 0.10), K.ENAMEL))
	box(x + 0.02, x + 0.78, _h + 0.10, _h + 0.62, 0.14, 0.60, GLASS, SIDES)
	print_front(x + 0.04, x + 0.76, _h + 0.10, _h + 0.36, 0.605, print_of(K.CB_POPCORN))
	box(x, x + 0.80, _h + 0.62, _h + 0.78, 0.12, 0.62, _tone(Color(0.72, 0.10, 0.10), K.ENAMEL))
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.55, _h, 0.25)), func():
		soft(-0.20, 0.20, 0.0, 0.10, -0.18, 0.18, 0.015, BLACK)
		_panel(-0.18, 0.18, 0.14, 0.40, -0.03, 0.01, K.AM_TILL, BLACK))
	for q in 4:
		_cup(_w - 0.55 + 0.13 * q, _h, 0.45, 0.22, _tone(Color(0.75, 0.12, 0.12), K.PLASTIC))


# ------------------------------------------------------------------ stores

func _ml_cashwrap() -> void:
	var body := _back(K.FORMICA) if _l.get("tier", "m") != "u" else _tone(Color(0.86, 0.83, 0.77), K.MARBLE)
	box(0, _w, 0, 0.08, 0.05, _dp - 0.05, BLACK, SIDES)
	box(0, _w, 0.08, _h - 0.04, 0.02, _dp - 0.02, body, SIDES)
	soft(-0.02, _w + 0.02, _h - 0.04, _h, 0, _dp, 0.01, PALE_WOOD)
	detail(true)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w, 0, _dp)), func():
		front(0.05, _w - 0.05, 0.14, 0.52, _dp - 0.018, BLACK)
		front(0.05, _w - 0.05, 0.56, 0.90, _dp - 0.018, BLACK))
	detail(false)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.35, _h, 0.28)), func():
		soft(-0.20, 0.20, 0.0, 0.10, -0.18, 0.18, 0.015, BLACK)
		_panel(-0.18, 0.18, 0.14, 0.38, -0.03, 0.01, K.AM_TILL, BLACK))
	row_of(_w * 0.62, _w - 0.12, _h, _h + 0.22, 0.52, _what(K.G_CANDY))
	box(_w * 0.62, _w - 0.12, _h, _h + 0.12, 0.36, 0.515, BLACK)


func _ml_wallrack() -> void:
	box(0, _w, 0.05, _h, 0, 0.04, _back(K.PAINT).lerp(_tone(Color(0.85, 0.84, 0.80), K.PAINT), 0.65))
	for x: float in [0.0, _w * 0.5 - 0.015, _w - 0.03]:
		box(x, x + 0.03, 0.05, _h, 0.04, 0.07, DARK_STEEL, SIDES)
	var two := rng.randf() < 0.6
	for y: float in ([1.02, 2.02] if two else [1.72]):
		box(0.02, _w - 0.02, y - 0.025, y, _dp - 0.15, _dp - 0.12, STEEL)
		for x: float in [0.10, _w * 0.5, _w - 0.10]:
			box(x - 0.01, x + 0.01, y - 0.025, y, 0.04, _dp - 0.12, STEEL)
		var x := 0.05
		while x < _w - 0.4:
			var w := minf(rng.randf_range(0.45, 0.95), _w - 0.05 - x)
			var long := rng.randf_range(0.70, 0.86) if two else rng.randf_range(0.85, 1.35)
			_hung(x, x + w, y - long, y - 0.02, _dp - 0.02)
			flat(x, x + w, 0.08, _dp - 0.02, y - 0.03, _tone(_color(), K.CLOTH))
			x += w + rng.randf_range(0.0, 0.18)
	if not two:
		box(0.02, _w - 0.02, 1.95, 1.98, 0.04, _dp - 0.05, PALE_WOOD)
		for q in 5:
			var x := 0.08 + q * (_w - 0.16) / 5.0
			var n := rng.randi_range(1, 4)
			for k in n:
				thing("folded_clothes")
				soft(x, x + 0.36, 1.98 + k * 0.06, 2.035 + k * 0.06, 0.06, _dp - 0.08, 0.015, _tone(_color(), K.CLOTH))
				done()


func _ml_shoewall() -> void:
	box(0, _w, 0, _h, 0, 0.04, _tone(Color(0.86, 0.86, 0.84), K.SLATS))
	box(0, _w, 0, 0.30, 0.04, _dp, _back())
	for q in 6:
		var y := 0.42 + q * 0.31
		box(0.02, _w - 0.02, y - 0.015, y, 0.04, 0.26, GLASS)
		row_of(0.05, _w - 0.05, y, y + 0.17, 0.20, K.G_SHOES)


func _cap(p: Vector3, c: Color) -> void:
	if far:
		box(p.x - 0.08, p.x + 0.08, p.y, p.y + 0.10, p.z - 0.05, p.z + 0.12, c, FRONT | TOP | SIDES)
		return
	thing("ball_cap")
	turned(p.x, p.z, [Vector2(0.090, p.y), Vector2(0.074, p.y + 0.09), Vector2(0.0, p.y + 0.12)], 7, c)
	box(p.x - 0.065, p.x + 0.065, p.y, p.y + 0.012, p.z + 0.05, p.z + 0.17, c.darkened(0.2), ALL & ~BACK)
	done()


func _ml_hatwall() -> void:
	box(0, _w, 0, _h, 0, 0.04, _tone(Color(0.20, 0.20, 0.21), K.SLATS))
	box(0, _w, 0, 0.34, 0.04, _dp, BLACK)
	for row in 8:
		for q in 9:
			if rng.randf() < 0.06:
				continue
			var x := 0.16 + q * (_w - 0.32) / 8.0
			_cap(Vector3(x, 0.44 + row * 0.225, 0.13), _tone(COLOURS[(q / 2 + row * 3) % COLOURS.size()], K.CLOTH))


func _ml_shelfwall() -> void:
	var body := _tone(Color(0.90, 0.89, 0.86), K.ENAMEL) if int(_l.get("theme", 0)) != 1 else PALE_WOOD
	box(0, _w, 0, _h, 0, 0.03, body)
	for x: float in [0.0, _w * 0.5 - 0.015, _w - 0.03]:
		box(x, x + 0.03, 0, _h, 0.03, _dp - 0.02, body, SIDES)
	for q in 6:
		var y := 0.10 + q * (_h - 0.22) / 5.4
		box(0.02, _w - 0.02, y - 0.02, y, 0.03, _dp, body)
		if y > _h - 0.25:
			continue
		for s in 2:
			var x0 := 0.05 + s * _w * 0.5
			row_of(x0, x0 + _w * 0.5 - 0.10, y, y + (_h - 0.22) / 5.4 - 0.10 - 0.04 * rng.randf(), _dp - 0.03, _what())
	box(0, _w, _h - 0.03, _h + 0.09, 0, _dp + 0.01, _back())


func _ml_gondola() -> void:
	box(0, _w, 0, 0.14, 0.02, _dp - 0.02, _back(), SIDES)
	box(0, _w, 0.14, _h, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, RACK_WHITE)
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			for q in 3:
				var y := 0.14 + q * 0.41
				box(-_w * 0.5, _w * 0.5, y - 0.02, y, 0.02, _dp * 0.5 - 0.06 * q, RACK_WHITE)
				for s in 2:
					row_of(-_w * 0.5 + 0.03 + s * _w * 0.5, -0.03 + s * _w * 0.5, y, y + 0.30 + 0.05 * rng.randf(), _dp * 0.5 - 0.02 - 0.06 * q, _what()))
	box(0, _w, _h, _h + 0.03, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, _back())


## Round tables on top of each other, full of small expensive things.
func _ml_tiers() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var goods := _tone(_l.get("back", Color(0.8, 0.8, 0.8)), K.PLASTIC)
	for q in 3:
		var r := _w * (0.5 - q * 0.15)
		var y := 0.45 + q * 0.30
		turned(c.x, c.y, [Vector2(0.10, 0.0 if q == 0 else y - 0.30), Vector2(0.10, y - 0.04), Vector2(r, y - 0.035), Vector2(r, y), Vector2(0.0, y + 0.001)], 18, PALE_WOOD)
		var n := 14 - q * 4
		for k in (n if not far else 5):
			var a := TAU * k / (n if not far else 5) + q
			var p := Vector3(c.x + cos(a) * (r - 0.09), y, c.y + sin(a) * (r - 0.09))
			match rng.randi() % 3:
				0: turned(p.x, p.z, [Vector2(0.045, y), Vector2(0.045, y + 0.11), Vector2(0.0, y + 0.13)], 6, _tone(TOYS[(k + q) % TOYS.size()].lerp(goods, 0.4), K.PLASTIC))
				1: turned(p.x, p.z, [Vector2(0.03, y), Vector2(0.03, y + 0.14), Vector2(0.012, y + 0.18)], 6, goods.lightened(0.2))
				_: box(p.x - 0.05, p.x + 0.05, y, y + 0.06, p.z - 0.04, p.z + 0.04, _tone(TOYS[(k * 3 + q) % TOYS.size()].lightened(0.3), K.PLASTIC), ALL & ~BOTTOM)


func _ml_case() -> void:
	var wood := DARK_WOOD if _l.get("tier", "m") != "u" else _tone(Color(0.88, 0.86, 0.80), K.ENAMEL)
	box(0, _w, 0, 0.62, 0, _dp, wood, SIDES)
	flat(0, _w, 0, _dp, 0.72, _tone(Color(0.90, 0.88, 0.84), K.VELVET))
	box(0, _w, 0.62, _h - 0.02, 0, 0.02, wood)
	box(0.005, _w - 0.005, 0.72, _h - 0.02, 0.02, _dp - 0.005, GLASS, LEFT | RIGHT)
	for x: float in [0.0, _w - 0.015]:
		box(x, x + 0.015, 0.62, _h, _dp - 0.015, _dp, GILDED, SIDES)
	box(0, _w, 0.62, 0.72, _dp - 0.012, _dp, wood, FRONT | TOP)
	box(0, _w, _h - 0.015, _h, _dp - 0.015, _dp, GILDED)
	box(0, _w, _h - 0.015, _h, 0, 0.15, wood)
	# Busts with necklaces, trays of rings, watches on cushions.
	for q in 6:
		var x := 0.15 + q * (_w - 0.3) / 5.0
		match (q + rng.randi()) % 3:
			0:
				turned(x, 0.24, [Vector2(0.05, 0.72), Vector2(0.075, 0.80), Vector2(0.03, 0.87), Vector2(0.0, 0.88)], 9, _tone(Color(0.16, 0.15, 0.18), K.VELVET))
				detail(true)
				turned(x, 0.27, [Vector2(0.052, 0.825), Vector2(0.056, 0.83)], 10, GILDED)
				_ball(Vector3(x, 0.79, 0.325), 0.014, _tone(TOYS[rng.randi() % TOYS.size()], K.ENAMEL))
				detail(false)
			1:
				quad(Vector3(x - 0.11, 0.73, 0.50), Vector3(x + 0.11, 0.73, 0.50), Vector3(x + 0.11, 0.80, 0.26), Vector3(x - 0.11, 0.80, 0.26), Vector3(0, 0.95, 0.3), _tone(Color(0.18, 0.16, 0.22), K.VELVET), Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
				detail(true)
				for k in 6:
					_ball(Vector3(x - 0.07 + 0.07 * (k % 3), 0.750 + 0.03 * (k / 3), 0.44 - 0.10 * (k / 3)), 0.011, GILDED if k % 3 else St.CHROME)
				detail(false)
			_:
				soft(x - 0.05, x + 0.05, 0.72, 0.79, 0.30, 0.40, 0.02, _tone(Color(0.92, 0.90, 0.86), K.VELVET))
				detail(true)
				soft(x - 0.018, x + 0.018, 0.79, 0.80, 0.33, 0.37, 0.006, GILDED)
				detail(false)


func _ml_plinth() -> void:
	soft(0, _w, 0, _h - 0.35, 0, _dp, 0.01, _tone(Color(0.90, 0.89, 0.86), K.ENAMEL))
	var c := Vector2(_w, _dp) * 0.5
	var y := _h - 0.35
	match String(_l.get("on", "bag")):
		"bag":
			var col := _tone(_color(), K.LEATHER)
			thing("handbag")
			soft(c.x - 0.17, c.x + 0.17, y, y + 0.22, c.y - 0.07, c.y + 0.07, 0.04, col)
			bar([Vector3(c.x - 0.09, y + 0.20, c.y), Vector3(c.x - 0.06, y + 0.33, c.y), Vector3(c.x + 0.06, y + 0.33, c.y), Vector3(c.x + 0.09, y + 0.20, c.y)], 0.010, col.darkened(0.3), 5)
			done()
		"shoe":
			thing("dress_shoes")
			for s: float in [-0.07, 0.07]:
				soft(c.x + s - 0.045, c.x + s + 0.045, y, y + 0.07, c.y - 0.14, c.y + 0.14, 0.03, _tone(_color(), K.LEATHER))
			done()
		"vase":
			_vase(Vector3(c.x, y, c.y), 1.3)
		"bear":
			_bear(Vector3(c.x, y, c.y), 0.36)
		_:
			thing("packaged_goods")
			soft(c.x - 0.14, c.x + 0.14, y, y + 0.26, c.y - 0.10, c.y + 0.10, 0.01, _back())
			done()


func _ml_demo() -> void:
	for x: float in [0.10, _w - 0.18]:
		box(x, x + 0.08, 0, _h - 0.05, 0.12, _dp - 0.12, PALE_WOOD)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, PALE_WOOD)
	var laptops: bool = _l.get("on", "phones") == "laptops"
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, _h, _dp * 0.5)), func():
			var n := 4 if laptops else 7
			for q in n:
				var x := -_w * 0.5 + (q + 0.5) * _w / n
				if laptops:
					soft(x - 0.16, x + 0.16, 0, 0.015, 0.14, 0.38, 0.005, _tone(Color(0.75, 0.76, 0.78), K.ENAMEL))
					inside(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(x, 0.015, 0.14)), func():
						box(-0.16, 0.16, 0, 0.21, -0.012, 0, _tone(Color(0.75, 0.76, 0.78), K.ENAMEL))
						front(-0.148, 0.148, 0.012, 0.198, 0.002, _tone([Color(0.30, 0.55, 0.85), Color(0.85, 0.45, 0.30), Color(0.30, 0.65, 0.50)][q % 3], K.AM_LAMP)))
				else:
					box(x - 0.012, x + 0.012, 0, 0.09, 0.30, 0.33, STEEL)
					inside(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(x, 0.08, 0.34)), func():
						soft(-0.038, 0.038, -0.02, 0.13, -0.008, 0.0, 0.003, BLACK)
						front(-0.034, 0.034, -0.014, 0.124, 0.002, _tone([Color(0.35, 0.60, 0.90), Color(0.92, 0.60, 0.35), Color(0.60, 0.40, 0.80), Color(0.35, 0.72, 0.52)][q % 4], K.AM_LAMP))))


func _ml_optical() -> void:
	box(0, _w, 0, 0.50, 0, _dp, _back())
	box(0, _w, 0.50, _h, 0, 0.05, _tone(Color(0.93, 0.94, 0.94), K.ENAMEL))
	front(0.02, _w - 0.02, _h - 0.14, _h - 0.02, 0.052, LAMPS.lightened(0.5))
	for row in 6:
		for q in 9:
			var x := 0.17 + q * (_w - 0.34) / 8.0
			var y := 0.68 + row * 0.215
			box(x - 0.09, x + 0.09, y - 0.035, y - 0.025, 0.05, 0.12, GLASS)
			var c := _tone([Color(0.10, 0.10, 0.11), Color(0.36, 0.20, 0.12), Color(0.62, 0.62, 0.64), Color(0.55, 0.14, 0.16)][(q + row * 2) % 4], K.PLASTIC)
			detail(true)
			for s: float in [-0.035, 0.035]:
				front(x + s - 0.030, x + s + 0.030, y - 0.022, y + 0.020, 0.118, c)
				front(x + s - 0.024, x + s + 0.024, y - 0.017, y + 0.015, 0.120, GLASS)
			detail(false)
			box(x - 0.066, x + 0.066, y + 0.012, y + 0.018, 0.06, 0.117, c, TOP | FRONT)


func _ml_salonchair() -> void:
	# A mirror with a shelf on the wall, the chair before it.
	box(0.05, _w - 0.05, 0.0, 0.86, 0, 0.36, _tone(Color(0.24, 0.23, 0.25), K.FORMICA))
	soft(0.02, _w - 0.02, 0.86, 0.89, 0, 0.40, 0.01, _tone(Color(0.90, 0.90, 0.88), K.GRANITE))
	box(0.18, _w - 0.18, 1.0, _h, 0, 0.03, BLACK)
	front(0.21, _w - 0.21, 1.03, _h - 0.03, 0.032, MIRROR)
	detail(true)
	for q in 5:
		turned(0.16 + 0.10 * q, 0.14, [Vector2(0.026, 0.89), Vector2(0.028, 1.04 + 0.02 * (q % 3)), Vector2(0.010, 1.07), Vector2(0.0, 1.08 + 0.02 * (q % 3))], 7, _tone(TOYS[(q * 2 + 1) % TOYS.size()], K.PLASTIC))
	detail(false)
	var c := Vector2(_w * 0.5, 1.12)
	var black := _tone(Color(0.13, 0.12, 0.13), K.LEATHER)
	turned(c.x, c.y, [Vector2(0.28, 0), Vector2(0.27, 0.03), Vector2(0.05, 0.06), Vector2(0.05, 0.42)], 12, STEEL)
	soft(c.x - 0.27, c.x + 0.27, 0.42, 0.56, c.y - 0.25, c.y + 0.25, 0.05, black)
	soft(c.x - 0.25, c.x + 0.25, 0.56, 1.02, c.y + 0.18, c.y + 0.29, 0.05, black)
	for s: float in [-0.30, 0.30]:
		soft(c.x + s - 0.03, c.x + s + 0.03, 0.66, 0.71, c.y - 0.16, c.y + 0.24, 0.02, black)
	bump(0, _w, 0, 1.0, 0, 0.40)
	bump(c.x - 0.30, c.x + 0.30, 0, 1.0, c.y - 0.28, c.y + 0.30)


func _ml_nailtable() -> void:
	var z0 := _dp * 0.5 - 0.23
	box(0.05, 0.10, 0, _h - 0.03, z0 + 0.03, z0 + 0.43, WHITE)
	box(_w - 0.10, _w - 0.05, 0, _h - 0.03, z0 + 0.03, z0 + 0.43, WHITE)
	soft(0, _w, _h - 0.03, _h, z0, z0 + 0.46, 0.01, WHITE)
	for q in 6:
		turned(0.12 + 0.055 * q, z0 + 0.10, [Vector2(0.014, _h), Vector2(0.014, _h + 0.04), Vector2(0.006, _h + 0.045), Vector2(0.006, _h + 0.08), Vector2(0.0, _h + 0.08)], 6, _tone(TOYS[q % TOYS.size()], K.PLASTIC))
	bar([Vector3(_w - 0.15, _h, z0 + 0.10), Vector3(_w - 0.15, _h + 0.30, z0 + 0.08), Vector3(_w * 0.55, _h + 0.33, z0 + 0.20)], 0.012, STEEL, 5)
	soft(_w * 0.48, _w * 0.62, _h + 0.30, _h + 0.34, z0 + 0.16, z0 + 0.24, 0.01, LAMPS)
	for s: float in [0.24, _dp - 0.24]:
		turned(_w * 0.5, s, [Vector2(0.20, 0), Vector2(0.03, 0.05), Vector2(0.03, 0.42), Vector2(0.19, 0.43), Vector2(0.20, 0.48), Vector2(0.0, 0.50)], 11, _back(K.LEATHER))
	bump(0, _w, 0, _h, z0, z0 + 0.46)


func _ml_guitars() -> void:
	box(0, _w, 0, _h, 0, 0.04, _tone(Color(0.62, 0.47, 0.32), K.SLATS))
	for row in 2:
		for q in 6:
			var x := 0.22 + q * (_w - 0.44) / 5.0
			var y := 0.18 + row * 1.10
			var c := _tone([Color(0.76, 0.42, 0.16), Color(0.66, 0.08, 0.08), Color(0.10, 0.10, 0.11), Color(0.88, 0.84, 0.72), Color(0.16, 0.36, 0.60), Color(0.42, 0.20, 0.10)][(q + row * 2 + rng.randi() % 2) % 6], K.ENAMEL)
			thing("guitar")
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y + 0.17, 0.08)), func():
				turned(0, 0.02, [Vector2(0.0, 0.0), Vector2(0.165, 0.0), Vector2(0.165, 0.06), Vector2(0.0, 0.061)], 9, c)
				turned(0, -0.18, [Vector2(0.0, 0.0), Vector2(0.125, 0.0), Vector2(0.125, 0.06), Vector2(0.0, 0.061)], 8, c))
			box(x - 0.024, x + 0.024, y + 0.40, y + 0.92, 0.10, 0.145, _tone(Color(0.28, 0.18, 0.12), K.WALNUT))
			box(x - 0.04, x + 0.04, y + 0.90, y + 1.02, 0.09, 0.12, c.darkened(0.3))
			detail(true)
			front(x - 0.015, x + 0.015, y + 0.10, y + 0.92, 0.147, STEEL)
			detail(false)
			done()


func _ml_drums() -> void:
	var c := _tone(TOYS[rng.randi() % TOYS.size()], K.ENAMEL)
	var skin := _tone(Color(0.93, 0.92, 0.88), K.PLASTIC)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, 0.29, _dp * 0.62)), func():
		turned(0, 0, [Vector2(0.0, -0.2), Vector2(0.28, -0.2), Vector2(0.28, 0.2)], 16, c)
		turned(0, 0, [Vector2(0.28, 0.2), Vector2(0.27, 0.21), Vector2(0.0, 0.211)], 16, skin))
	for e: Array in [[0.33, 0.55, 0.62, 0.15, 0.20], [0.67, 0.55, 0.62, 0.17, 0.22], [0.14, 0.42, 0.35, 0.19, 0.30], [0.86, 0.42, 0.48, 0.17, 0.14]]:
		var x: float = _w * float(e[0])
		var z: float = _dp * float(e[1])
		turned(x, z, [Vector2(e[3], e[2]), Vector2(e[3], float(e[2]) + float(e[4]))], 13, c)
		turned(x, z, [Vector2(e[3], float(e[2]) + float(e[4])), Vector2(0.0, float(e[2]) + float(e[4]) + 0.003)], 13, skin)
		rod(Vector3(x, 0, z), Vector3(x, e[2], z), 0.018, STEEL, 5)
	for e: Array in [[0.10, 0.75, 1.10], [0.90, 0.72, 1.18], [0.06, 0.30, 0.85]]:
		rod(Vector3(_w * float(e[0]), 0, _dp * float(e[1])), Vector3(_w * float(e[0]), e[2], _dp * float(e[1])), 0.012, STEEL, 5)
		turned(_w * float(e[0]), _dp * float(e[1]), [Vector2(0.22, e[2]), Vector2(0.03, float(e[2]) + 0.03), Vector2(0.0, float(e[2]) + 0.04)], 14, GILDED)
	turned(_w * 0.5, 0.16, [Vector2(0.16, 0), Vector2(0.03, 0.04), Vector2(0.03, 0.46), Vector2(0.17, 0.47), Vector2(0.0, 0.52)], 11, BLACK)


func _ml_bears() -> void:
	var c := _back()
	box(0, _w, 0, _h, 0, 0.04, c)
	for q in 3:
		var y := q * 0.48
		box(0, _w, y, y + 0.05, 0.04, _dp - 0.12 * q, _tone(Color(0.94, 0.80, 0.36), K.ENAMEL))
		box(0, _w, y + 0.05, y + 0.13, _dp - 0.14 - 0.12 * q, _dp - 0.12 * q, c)
		var n := 5
		for k in n:
			if far:
				soft(_w * (k + 0.2) / n, _w * (k + 0.8) / n, y + 0.05, y + 0.36, 0.12, 0.35, 0.05, _tone(Color(0.62, 0.42, 0.28), K.VELVET))
			else:
				_bear(Vector3(_w * (k + 0.5) / n, y + 0.05, _dp - 0.33 - 0.12 * q), rng.randf_range(0.30, 0.38))


func _ml_perfume() -> void:
	box(0, _w, 0, 0.50, 0.02, _dp - 0.02, _tone(Color(0.93, 0.92, 0.90), K.ENAMEL), SIDES)
	box(0.01, _w - 0.01, 0.50, _h - 0.04, 0.02, _dp - 0.02, GLASS, SIDES)
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.01, _tone(Color(0.90, 0.89, 0.87), K.MARBLE))
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			row_of(-_w * 0.5 + 0.06, _w * 0.5 - 0.06, 0.56, 0.86, _dp * 0.5 - 0.014, K.G_MAKEUP)
			for q in 7:
				var x := -_w * 0.5 + 0.15 + q * (_w - 0.3) / 6.0
				var h := 0.09 + 0.05 * ((q * 3) % 4) / 3.0
				thing("perfume")
				soft(x - 0.035, x + 0.035, _h, _h + h, _dp * 0.5 - 0.22, _dp * 0.5 - 0.17, 0.012, _tone([Color(0.90, 0.72, 0.52), Color(0.86, 0.62, 0.70), Color(0.62, 0.76, 0.82), Color(0.80, 0.80, 0.60)][q % 4], K.ENAMEL))
				turned(x, _dp * 0.5 - 0.195, [Vector2(0.014, _h + h), Vector2(0.014, _h + h + 0.035), Vector2(0.0, _h + h + 0.036)], 7, GILDED)
				done())
	box(_w * 0.5 - 0.22, _w * 0.5 + 0.22, _h, _h + 0.42, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, BLACK)
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, _h, _dp * 0.5)), func(): front(-0.20, 0.20, 0.02, 0.40, 0.022, MIRROR))


# ------------------------------------------------------------------ cinemas

func _ml_seats() -> void:
	var c := _tone(_l.get("back", Color(0.5, 0.1, 0.1)).lerp(Color(0.42, 0.10, 0.12), 0.6), K.VELVET)
	var n := 4
	for q in n + 1:
		var x := q * (_w - 0.06) / n
		box(x, x + 0.06, 0, 0.62, 0.18, _dp - 0.10, BLACK)
		if q < n:
			turned(x + 0.03, _dp - 0.14, [Vector2(0.045, 0.60), Vector2(0.045, 0.635)], 8, BLACK)
	for q in n:
		var x0 := 0.06 + q * (_w - 0.06) / n
		var x1 := x0 + (_w - 0.06) / n - 0.06
		soft(x0, x1, 0.40, 0.52, 0.22, _dp - 0.04, 0.05, c)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.42, 0.20)), func(): soft(x0, x1, 0, _h - 0.42, -0.05, 0.07, 0.05, c))


func _ml_screen() -> void:
	box(0, _w, 0.5, _h, 0, 0.12, BLACK)
	front(0.08, _w - 0.08, 0.58, _h - 0.08, 0.122, _tone(Color(0.74, 0.75, 0.78), K.AM_LAMP))
	for s: float in [0.0, _w - 0.45]:
		for q in 4:
			box(s + q * 0.11, s + q * 0.11 + 0.10, 0.02, _h, 0.14 + 0.05 * (q % 2), 0.22 + 0.05 * (q % 2), _tone(Color(0.52, 0.08, 0.10), K.VELVET))


func _ml_wall() -> void:
	box(0, _w, 0, _h, 0, _dp, _tone(_l.get("back", Color(0.4, 0.2, 0.2)).lerp(Color(0.30, 0.16, 0.18), 0.5), K.PAINT))
	box(0, _w, 0, 0.14, -0.01, _dp + 0.01, BLACK, FRONT | BACK | TOP)


func _ml_lanes() -> void:
	var wood := _tone(Color(0.80, 0.62, 0.40), K.MAPLE)
	for q in 2:
		var x := q * _w * 0.5
		box(x, x + 0.26, 0, 0.05, 0, _dp, BLACK)
		box(x + 0.26, x + 1.32, 0, _h, 0, _dp, wood, TOP | FRONT | LEFT | RIGHT)
		box(x + 1.32, x + _w * 0.5, 0, 0.05, 0, _dp, BLACK)
		for row in 4:
			for k in row + 1:
				var p := Vector2(x + 0.79 + (k - row * 0.5) * 0.30, 1.35 - row * 0.26)
				if rng.randf() < 0.75:
					turned(p.x, p.y, [Vector2(0.028, _h), Vector2(0.060, _h + 0.12), Vector2(0.024, _h + 0.25), Vector2(0.032, _h + 0.33), Vector2(0.0, _h + 0.38)], 8, _tone(Color(0.95, 0.94, 0.90), K.PLASTIC))
	box(0, _w, 1.0, 2.6, 0.20, 0.28, _back())
	bump(0, _w, 1.0, 2.6, 0.0, 0.28)


# ------------------------------------------------------------------ the basement

func _ml_decor() -> void:
	box(0, _w, 0, 0.12, 0, _dp, _tone(Color(0.62, 0.48, 0.32), K.PINE))
	_fir(0.50, _dp * 0.5, _h - 0.05, 0.42)
	# A reindeer that lost its nose, giant ornaments, a wreath, boxes of lights.
	var fur := _tone(Color(0.52, 0.36, 0.22), K.VELVET)
	var x := _w * 0.60
	var z := _dp * 0.5
	for e: Vector2 in [Vector2(-0.22, -0.09), Vector2(-0.20, 0.09), Vector2(0.20, -0.09), Vector2(0.22, 0.09)]:
		rod(Vector3(x + e.x, 0.12, z + e.y), Vector3(x + e.x * 0.9, 0.70, z + e.y), 0.035, fur, 6)
	soft(x - 0.32, x + 0.30, 0.62, 0.92, z - 0.14, z + 0.14, 0.11, fur)
	rod(Vector3(x + 0.24, 0.84, z), Vector3(x + 0.40, 1.22, z), 0.075, fur, 7)
	soft(x + 0.32, x + 0.62, 1.14, 1.32, z - 0.075, z + 0.075, 0.06, fur)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(x + 0.38, 1.30, z + s * 0.04), Vector3(x + 0.34, 1.50, z + s * 0.16), Vector3(x + 0.42, 1.68, z + s * 0.20)], 0.014, _tone(Color(0.72, 0.60, 0.44), K.PLASTIC), 5)
	for q in 3:
		_ball(Vector3(_w - 0.22 - 0.05 * q, 0.32 + 0.36 * q, 0.20 + 0.2 * (q % 2)), 0.19, _tone(TOYS[q * 2 % TOYS.size()], K.ENAMEL))


func _ml_dummies() -> void:
	var skin := _tone(Color(0.86, 0.83, 0.78), K.PLASTIC)
	for q in 4:
		var x := _w * (q + 0.5) / 4.0
		var z := _dp * (0.36 if q % 2 == 0 else 0.66)
		var head := rng.randf() > 0.25
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)).scaled(Vector3.ONE * (_h / 1.8)), Vector3(x, 0, z)), func():
			for s: float in [-1.0, 1.0]:
				turned(s * 0.09, 0, [Vector2(0.045, 0.0), Vector2(0.06, 0.45), Vector2(0.085, 0.85)], 7, skin)
				if rng.randf() < 0.75:
					bar([Vector3(s * 0.19, 1.38, 0), Vector3(s * 0.26, 1.10, 0.02), Vector3(s * 0.22, 0.86, 0.10)], 0.036, skin, 6)
			turned(0, 0, [Vector2(0.16, 0.80), Vector2(0.13, 1.05), Vector2(0.19, 1.34), Vector2(0.16, 1.44), Vector2(0.045, 1.49), Vector2(0.045, 1.52)], 10, skin, 1.0, 0.62)
			if head:
				turned(0, 0, [Vector2(0.05, 1.52), Vector2(0.085, 1.60), Vector2(0.09, 1.69), Vector2(0.06, 1.76), Vector2(0.0, 1.78)], 9, skin, 0.9, 1.05))


func _ml_cage() -> void:
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0, _h, z, z + 0.04, STEEL, SIDES)
	for y: float in [0.02, 1.1, _h - 0.04]:
		box(0, _w, y, y + 0.04, _dp - 0.04, _dp, STEEL)
	front(0.04, _w - 0.04, 0.06, _h - 0.04, _dp - 0.02, WIRE)
	side(0.02, 0.06, _h - 0.04, 0.04, _dp - 0.04, WIRE, false)
	side(_w - 0.02, 0.06, _h - 0.04, 0.04, _dp - 0.04, WIRE, true)
	soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 1.02, 1.14, _dp, _dp + 0.03, 0.01, GILDED)
	_boxes(0.15, _w - 0.15, 0, rng.randf_range(0.9, 1.6), 0.10, _dp - 0.25, 3)


func _ml_compactor() -> void:
	var c := _tone(Color(0.16, 0.38, 0.26), K.ENAMEL)
	box(0, _w * 0.62, 0.12, _h - 0.1, 0, _dp, c)
	for q in 5:
		box(0.08 + q * _w * 0.12, 0.16 + q * _w * 0.12, 0.12, _h - 0.1, _dp, _dp + 0.05, c.darkened(0.15))
	box(_w * 0.62, _w, 0.12, 1.15, 0.08, _dp - 0.08, _tone(Color(0.80, 0.62, 0.14), K.ENAMEL))
	box(_w * 0.66, _w - 0.05, 0.85, 1.16, 0.18, _dp - 0.18, BLACK, TOP | FRONT)
	for q in 4:
		_ball(Vector3(_w * 0.72 + 0.22 * q, 1.22, _dp * (0.4 + 0.1 * (q % 3))), 0.17, _tone(Color(0.12, 0.12, 0.13), K.PLASTIC))
	soft(_w - 0.35, _w - 0.05, 1.25, 1.75, _dp - 0.12, _dp - 0.02, 0.02, _tone(Color(0.6, 0.6, 0.6), K.ENAMEL))
	_ball(Vector3(_w - 0.27, 1.60, _dp - 0.02), 0.03, _tone(Color(0.8, 0.08, 0.06), K.ENAMEL))
	_ball(Vector3(_w - 0.14, 1.60, _dp - 0.02), 0.03, _tone(Color(0.1, 0.6, 0.2), K.ENAMEL))


func _ml_switchgear() -> void:
	for q in 4:
		var x0 := q * _w / 4.0
		var x1 := x0 + _w / 4.0 - 0.01
		box(x0, x1, 0.05, _h, 0, _dp, _tone(Color(0.52, 0.56, 0.55), K.ENAMEL))
		front(x0 + 0.05, x1 - 0.05, 0.12, _h - 0.55, _dp + 0.003, _tone(Color(0.60, 0.64, 0.62), K.ENAMEL))
		soft(x0 + 0.10, x0 + 0.25, _h - 0.42, _h - 0.27, _dp, _dp + 0.03, 0.02, BLACK)
		_ball(Vector3(x1 - 0.12, _h - 0.34, _dp + 0.01), 0.022, _tone(Color(0.9, 0.15, 0.08) if q % 2 else Color(0.2, 0.8, 0.3), K.AM_LAMP))
		box(x1 - 0.10, x1 - 0.07, 0.9, 1.15, _dp, _dp + 0.05, BLACK)
		print_front(x0 + 0.16, x0 + 0.42, 1.20, 1.46, _dp + 0.005, print_of(K.HP_DANGER))


func _ml_monitors() -> void:
	for x: float in [0.04, _w - 0.10]:
		box(x, x + 0.06, 0, 0.72, 0.10, _dp - 0.08, DARK_STEEL)
	soft(0, _w, 0.72, 0.76, 0, _dp, 0.01, _tone(Color(0.45, 0.45, 0.46), K.FORMICA))
	box(0, _w, 0.76, _h, 0, 0.10, BLACK)
	for row in 2:
		for q in 4:
			var x := 0.05 + q * (_w - 0.1) / 4.0
			var y := 0.95 + row * 0.50
			soft(x, x + (_w - 0.1) / 4.0 - 0.04, y, y + 0.44, 0.10, 0.22, 0.02, BLACK)
			# Most of the cameras still work. Nobody watches.
			var on := rng.randf() < 0.7
			front(x + 0.04, x + (_w - 0.1) / 4.0 - 0.08, y + 0.05, y + 0.39, 0.222, _tone(Color(0.36, 0.44, 0.42) if on else Color(0.05, 0.06, 0.06), K.AM_LAMP))
			if on:
				for k in 3:
					var a := x + 0.06 + rng.randf() * 0.35
					front(a, a + rng.randf_range(0.03, 0.09), y + 0.06, y + rng.randf_range(0.14, 0.32), 0.224, _tone(Color(0.16, 0.20, 0.20), K.AM_LAMP))
	soft(_w * 0.4, _w * 0.62, 0.76, 0.78, 0.45, 0.62, 0.005, BLACK)
	_cup(_w * 0.75, 0.76, 0.5, 0.13, WHITE)
