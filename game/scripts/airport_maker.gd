class_name AirportMaker
extends GearMaker
## Builds the designs of FurnitureAirport. Knows everything the makers before it do. The look has "site" (its line in the data,
## Airports), "hue" (the color of the airport's signs), "theme" (a number for the airport), "airline" (which of PlaneKit.AIRLINES),
## "text" (what a sign says).

const LAMINATE := Color(0.62, 0.64, 0.66, K.FORMICA / 255.0)
const SAFE_YELLOW := Color(0.92, 0.72, 0.10, K.ENAMEL / 255.0)
const SEAT := Color(0.12, 0.13, 0.15, K.LEATHER / 255.0)
const BAGS := [Color(0.10, 0.10, 0.12), Color(0.14, 0.20, 0.36), Color(0.52, 0.12, 0.14), Color(0.16, 0.36, 0.38), Color(0.46, 0.46, 0.48), Color(0.40, 0.22, 0.44), Color(0.84, 0.46, 0.14), Color(0.76, 0.70, 0.56), Color(0.20, 0.34, 0.20)]
const GLASSY := Color(0.60, 0.72, 0.76, K.ENAMEL / 255.0)
const SIGN_BLACK := Color(0.10, 0.105, 0.115, K.ENAMEL / 255.0)
const SIGN_YELLOW := Color(0.95, 0.78, 0.14, K.PAINT / 255.0)
const MAGNETO := Color(0.44, 0.46, 0.47, K.STEEL / 255.0)
const ALUMINUM := Color(0.58, 0.60, 0.62, K.BRUSHED / 255.0)
const NAMES_FOOD := ["STARBUCKED", "PIZZA HURT", "SUBWEIGH", "CINNABUMS", "CONEY DOGGED", "WET PRETZELS", "HARD CROCK CAFE", "PANDA EXPIRED"]
const LETTER_WHITE := Color(0.95, 0.95, 0.93, K.PAINT / 255.0)


func _theme() -> int:
	return absi(int(_l.get("theme", 0)))


func _airline() -> Array:
	return PlaneKit.AIRLINES[absi(int(_l.get("airline", 0))) % PlaneKit.AIRLINES.size()]


func _mat(c: Color, skin := K.PAINT) -> Color:
	return _tone(c, skin)


## Somebody's bag, the middle of its foot at a place. It lies, or stands.
func _luggage(x: float, y: float, z: float, lies: bool, turn := 0.0) -> void:
	var c: Color = BAGS[rng.randi() % BAGS.size()]
	var kind := rng.randf()
	inside(Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z)), func():
		if kind < 0.18:
			thing("gear_bag")
			soft(-0.30, 0.30, 0.0, 0.28, -0.15, 0.15, 0.09, _mat(c, K.CLOTH))
			bar([Vector3(-0.14, 0.26, 0), Vector3(-0.10, 0.37, 0), Vector3(0.10, 0.37, 0), Vector3(0.14, 0.26, 0)], 0.014, _mat(c.darkened(0.3), K.CLOTH), 5)
			done()
		elif kind < 0.30:
			thing("backpack")
			soft(-0.16, 0.16, 0.0, 0.42, -0.11, 0.09, 0.07, _mat(c, K.CLOTH))
			soft(-0.12, 0.12, 0.03, 0.22, 0.07, 0.14, 0.03, _mat(c.darkened(0.15), K.CLOTH))
			done()
		else:
			var w := rng.randf_range(0.34, 0.50)
			var h := rng.randf_range(0.50, 0.74)
			var d := rng.randf_range(0.20, 0.30)
			var skin := K.PLASTIC if kind < 0.72 else K.CLOTH
			if lies:
				soft(-h * 0.5, h * 0.5, 0.0, d, -w * 0.5, w * 0.5, 0.04, _mat(c, skin))
				detail(true)
				box(-h * 0.5 - 0.012, -h * 0.5, d * 0.5 - 0.02, d * 0.5 + 0.02, -0.09, 0.09, BLACK)
				if rng.randf() < 0.5:
					box(h * 0.2, h * 0.2 + 0.05, -0.001, d + 0.004, -w * 0.5 - 0.004, w * 0.5 + 0.004, [RED, SAFE_YELLOW, WHITE][rng.randi() % 3], TOP | FRONT | BACK)
				detail(false)
			else:
				soft(-w * 0.5, w * 0.5, 0.03, h, -d * 0.5, d * 0.5, 0.04, _mat(c, skin))
				detail(true)
				for s: float in [-0.10, 0.10]:
					rod(Vector3(s, h, -d * 0.3), Vector3(s, h + 0.20, -d * 0.3), 0.008, STEEL, 4)
				rod(Vector3(-0.11, h + 0.20, -d * 0.3), Vector3(0.11, h + 0.20, -d * 0.3), 0.014, BLACK, 5)
				for s: float in [-1.0, 1.0]:
					box(s * w * 0.4 - 0.02, s * w * 0.4 + 0.02, 0.0, 0.05, -d * 0.4, d * 0.4, BLACK)
				detail(false))


## A screen on a thin foot, its middle at a place, seen from the back of the counter (from -z).
func _agent_screen(x: float, y: float, z: float) -> void:
	detail(true)
	box(x - 0.05, x + 0.05, y, y + 0.012, z - 0.05, z + 0.05, BLACK)
	rod(Vector3(x, y, z), Vector3(x, y + 0.14, z), 0.012, BLACK, 5)
	soft(x - 0.20, x + 0.20, y + 0.10, y + 0.36, z - 0.012, z + 0.012, 0.005, BLACK)
	detail(false)


# ------------------------------------------------------------------ before the flight

## The front is for passengers. On the right the scale with the short belt behind it.
func _ap_checkin() -> void:
	var a := _airline()
	var x1 := _w - 0.72
	soft(0, x1, 0.10, 1.02, _dp - 0.10, _dp, 0.01, _mat(a[2], K.FORMICA))
	box(0.03, x1 - 0.03, 0.0, 0.10, _dp - 0.12, _dp - 0.03, BLACK, FRONT | LEFT | RIGHT)
	for x: float in [0.0, x1 - 0.05]:
		box(x, x + 0.05, 0.0, 1.02, 0.12, _dp - 0.10, LAMINATE)
	soft(-0.01, x1 + 0.01, 1.02, 1.06, _dp - 0.36, _dp + 0.03, 0.008, STEEL)
	soft(0.05, x1 - 0.05, 0.72, 0.75, 0.08, _dp - 0.12, 0.006, LAMINATE)
	box(0.06, 0.46, 0.12, 0.70, 0.16, _dp - 0.14, LAMINATE.darkened(0.15), BACK | LEFT | RIGHT)
	_word(a[0], x1 * 0.5, 0.56, 0.12, _dp + 0.003, LETTER_WHITE, x1 * 0.8)
	box(0.0, x1, 0.40, 0.45, _dp, _dp + 0.004, _mat(a[3]), FRONT)
	_agent_screen(x1 * 0.42, 0.75, 0.34)
	detail(true)
	soft(x1 * 0.42 - 0.20, x1 * 0.42 + 0.18, 0.75, 0.77, 0.10, 0.22, 0.005, BLACK)
	box(x1 - 0.42, x1 - 0.22, 0.75, 0.90, 0.24, 0.46, IVORY)
	if rng.randf() < 0.7:
		thing("papers")
		box(x1 * 0.75 - 0.11, x1 * 0.75 + 0.11, 1.06, 1.068, _dp - 0.28, _dp - 0.02, PAPER)
		done()
	detail(false)
	# The scale.
	soft(x1 + 0.04, _w, 0.0, 0.26, 0.0, _dp + 0.0, 0.01, STEEL)
	box(x1 + 0.07, _w - 0.03, 0.26, 0.275, 0.03, _dp - 0.03, RUBBER, TOP | FRONT)
	box(x1 + 0.02, x1 + 0.07, 0.26, 1.16, _dp - 0.30, _dp - 0.24, DARK_STEEL)
	soft(x1 + 0.01, x1 + 0.27, 1.02, 1.16, _dp - 0.30, _dp - 0.23, 0.01, BLACK)
	_word("54.5", x1 + 0.14, 1.06, 0.055, _dp - 0.228, Color(1.0, 0.25, 0.12, K.AM_LAMP / 255.0), 0.20)
	if rng.randf() < 0.45:
		_luggage((x1 + _w) * 0.5 + 0.02, 0.275, _dp * 0.5, false, rng.randf_range(-0.3, 0.3))


func _ap_airline() -> void:
	var a := _airline()
	soft(0, _w, 0, _h, 0, _dp - 0.01, 0.01, _mat(a[2]))
	box(0, _w, 0.05, 0.10, _dp - 0.01, _dp - 0.004, _mat(a[3]), FRONT)
	_word(a[0], _w * 0.5, _h * 0.38, _h * 0.42, _dp, LETTER_WHITE, _w * 0.86, 0.0)


func _ap_kiosk() -> void:
	var a := _airline()
	var m := _w * 0.5
	soft(0.02, _w - 0.02, 0.0, 0.05, 0.02, _dp - 0.02, 0.01, DARK_STEEL)
	soft(m - 0.17, m + 0.17, 0.05, 1.0, 0.12, 0.30, 0.03, _mat(a[2]))
	soft(m - 0.24, m + 0.24, 0.92, 1.02, 0.10, _dp - 0.04, 0.02, STEEL)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(0.0, 1.0, 0.24)), func():
		soft(m - 0.24, m + 0.24, 0.0, 0.46, -0.05, 0.02, 0.02, BLACK)
		box(m - 0.21, m + 0.21, 0.04, 0.42, 0.02, 0.022, Color(0.16, 0.34, 0.62, K.AM_LAMP / 255.0), FRONT)
		_word("SORRY", m, 0.27, 0.055, 0.025, LETTER_WHITE, 0.34)
		_word("See an agent", m, 0.17, 0.035, 0.025, LETTER_WHITE, 0.36))
	detail(true)
	box(m - 0.12, m + 0.12, 0.72, 0.75, 0.30, 0.302, BLACK, FRONT)
	_word(a[0], m, 0.45, 0.045, 0.303, LETTER_WHITE, 0.28)
	detail(false)


## Two posts and what is between them.
func _ap_queue() -> void:
	var z := _dp * 0.5
	for x: float in [0.17, _w - 0.17]:
		turned(x, z, [Vector2(0.17, 0.0), Vector2(0.17, 0.02), Vector2(0.03, 0.05), Vector2(0.03, _h - 0.09), Vector2(0.036, _h - 0.09), Vector2(0.036, _h), Vector2(0.0, _h)], 12, DARK_STEEL)
	var c := _hue(K.CLOTH)
	for f: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		quad(Vector3(0.20, _h - 0.075, z), Vector3(_w - 0.20, _h - 0.075, z), Vector3(_w - 0.20, _h - 0.025, z), Vector3(0.20, _h - 0.025, z), f, c, Vector2.ZERO, Vector2(1.5, 0), Vector2(1.5, 0.05), Vector2(0, 0.05))


func _ap_sizer() -> void:
	var c := _hue(K.STEEL)
	for x: float in [0.02, _w - 0.02]:
		for z: float in [0.04, _dp - 0.04]:
			rod(Vector3(x, 0, z), Vector3(x, 0.78, z), 0.016, c, 5)
	for y: float in [0.10, 0.78]:
		for e: Array in [[Vector3(0.02, y, 0.04), Vector3(_w - 0.02, y, 0.04)], [Vector3(0.02, y, _dp - 0.04), Vector3(_w - 0.02, y, _dp - 0.04)], [Vector3(0.02, y, 0.04), Vector3(0.02, y, _dp - 0.04)], [Vector3(_w - 0.02, y, 0.04), Vector3(_w - 0.02, y, _dp - 0.04)]]:
			rod(e[0], e[1], 0.014, c, 5)
	box(0.03, _w - 0.03, 0.10, 0.115, 0.05, _dp - 0.05, STEEL)
	soft(0.0, _w, 0.86, _h, 0.02, 0.05, 0.01, c)
	_word("If it fits", _w * 0.5, _h - 0.14, 0.065, 0.053, LETTER_WHITE, _w * 0.86)
	_word("we will", _w * 0.5, _h - 0.25, 0.05, 0.053, LETTER_WHITE, _w * 0.8)
	_word("still charge", _w * 0.5, _h - 0.35, 0.05, 0.053, LETTER_WHITE, _w * 0.8)


## Pushed into each other, the way they come out of the machine.
func _ap_trolleys() -> void:
	var n := int((_dp - 0.7) / 0.24) + 1
	for q in n:
		var z := _dp - 0.70 - q * 0.24
		if z < 0.0:
			break
		for x: float in [0.05, _w - 0.05]:
			bar([Vector3(x, 0.14, z + 0.68), Vector3(x, 0.17, z + 0.06), Vector3(x, 0.98, z)], 0.014, STEEL, 5)
			rod(Vector3(x - 0.02, 0.07, z + 0.55), Vector3(x + 0.02, 0.07, z + 0.55), 0.07, BLACK, 8)
			rod(Vector3(x - 0.02, 0.07, z + 0.10), Vector3(x + 0.02, 0.07, z + 0.10), 0.07, BLACK, 8)
		rod(Vector3(0.05, 0.98, z), Vector3(_w - 0.05, 0.98, z), 0.022, _hue(K.PLASTIC), 6)
		rod(Vector3(0.05, 0.62, z + 0.02), Vector3(_w - 0.05, 0.62, z + 0.02), 0.010, STEEL, 4)
		detail(true)
		for k in 3:
			rod(Vector3(0.18 + k * 0.15, 0.17, z + 0.06), Vector3(0.18 + k * 0.15, 0.145, z + 0.66), 0.008, STEEL, 4)
		detail(false)


func _ap_wheelchair() -> void:
	var c := _mat(Color(0.14, 0.22, 0.42), K.CLOTH)
	for x: float in [0.04, _w - 0.04]:
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.0, 0.0)), func():
			_wheel(-0.40, 0.30, [Vector2(0.30, -0.015), Vector2(0.30, 0.015), Vector2(0.26, 0.015), Vector2(0.26, -0.015), Vector2(0.30, -0.015)], RUBBER, 16)
			for q in 4:
				var a := PI * q / 4.0
				rod(Vector3(-0.40 + cos(a) * 0.27, 0.30 + sin(a) * 0.27, 0), Vector3(-0.40 - cos(a) * 0.27, 0.30 - sin(a) * 0.27, 0), 0.005, STEEL, 4)
			_wheel(-0.82, 0.09, [Vector2(0.09, -0.012), Vector2(0.09, 0.012), Vector2(0.0, 0.012)], RUBBER, 10))
		bar([Vector3(x, 0.92, 0.06), Vector3(x, 0.88, 0.16), Vector3(x, 0.14, 0.20)], 0.013, STEEL, 5)
		bar([Vector3(x, 0.68, 0.18), Vector3(x, 0.68, 0.56), Vector3(x, 0.44, 0.60), Vector3(x, 0.12, 0.86)], 0.013, STEEL, 5)
		soft(x - 0.03, x + 0.03, 0.68, 0.71, 0.22, 0.52, 0.01, BLACK)
	soft(0.07, _w - 0.07, 0.44, 0.49, 0.18, 0.62, 0.02, c)
	soft(0.07, _w - 0.07, 0.48, 0.86, 0.15, 0.19, 0.02, c)
	for x: float in [0.18, _w - 0.18]:
		box(x - 0.09, x + 0.09, 0.10, 0.12, 0.76, 0.92, STEEL)


func _ap_board() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.004, 0.012, SIGN_BLACK)
	print_front(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, _pic("AP_DEPART"))


func _ap_boardstand() -> void:
	var z := _dp * 0.5
	for x: float in [0.14, _w - 0.14]:
		soft(x - 0.10, x + 0.10, 0.0, 0.04, 0.02, _dp - 0.02, 0.01, DARK_STEEL)
		box(x - 0.045, x + 0.045, 0.04, _h, z - 0.045, z + 0.045, DARK_STEEL, SIDES)
	soft(0, _w, 1.05, _h, z - 0.08, z + 0.08, 0.012, SIGN_BLACK)
	for k in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * k), Vector3(_w * k, 0, _dp * k)), func():
			print_front(0.05, _w - 0.05, 1.10, _h - 0.05, z + 0.084, _pic("AP_DEPART")))


# ------------------------------------------------------------------ security

## Rollers, the tunnel with its curtains, rollers. Seen from where the people wait for their shoes.
func _ap_xray() -> void:
	var a := _w * 0.36
	var b := _w * 0.66
	var y := 0.72
	for e: Array in [[0.0, a], [b, _w]]:
		for z: float in [0.12, _dp - 0.20]:
			box(e[0], e[1], y - 0.10, y + 0.02, z, z + 0.05, STEEL)
			for x: float in [e[0] + 0.12, e[1] - 0.12]:
				box(x - 0.03, x + 0.03, 0.0, y - 0.10, z, z + 0.05, STEEL, SIDES)
		var n := int((e[1] - e[0]) / 0.13)
		for q in n:
			var x: float = e[0] + (q + 0.5) * (e[1] - e[0]) / n
			rod(Vector3(x, y - 0.02, 0.16), Vector3(x, y - 0.02, _dp - 0.18), 0.028, BARE, 5)
	soft(a, b, 0.12, _h, 0.0, _dp - 0.06, 0.03, IVORY)
	box(a + 0.04, b - 0.04, 0.0, 0.12, 0.08, _dp - 0.14, BLACK, SIDES)
	for s: Array in [[a, true], [b, false]]:
		var x: float = s[0]
		for q in 5:
			box(x - (0.012 if s[1] else -0.002), x + (0.012 if not s[1] else -0.002), y + 0.02, y + 0.50, 0.14 + q * 0.13, 0.26 + q * 0.13, RUBBER, LEFT if s[1] else RIGHT)
	detail(true)
	_word("X-RAY", (a + b) * 0.5, 0.95, 0.11, _dp - 0.057, _mat(Color(0.16, 0.24, 0.42)), 0.8)
	box(a + 0.1, b - 0.1, 0.30, 0.34, _dp - 0.06, _dp - 0.056, SAFE_YELLOW, FRONT)
	turned_out(b - 0.18, 1.32, _dp - 0.06, [Vector2(0.05, 0.0), Vector2(0.05, 0.02), Vector2(0.03, 0.04), Vector2(0.0, 0.045)], 10, RED)
	detail(false)
	# What the guard sees, over the belt behind it.
	soft(a + 0.10, a + 0.62, _h, _h + 0.36, 0.20, 0.28, 0.01, BLACK)
	print_front(a + 0.12, a + 0.60, _h + 0.02, _h + 0.34, 0.284, _pic("AP_XRAY"))
	for q in 3:
		if rng.randf() < 0.75:
			var x: float = [0.45, 1.15, b + 0.55][q]
			_graybin(x, y + 0.012, _dp * 0.46, q != 1)
	bump(0, _w, 0, y, 0.1, _dp - 0.12)
	bump(a, b, 0, _h, 0, _dp - 0.06)


## A gray bin, with somebody's things in it.
func _graybin(x: float, y: float, z: float, full: bool) -> void:
	var c := _mat(Color(0.50, 0.53, 0.56), K.PLASTIC)
	box(x - 0.27, x + 0.27, y, y + 0.015, z - 0.20, z + 0.20, c)
	for s: float in [-1.0, 1.0]:
		box(x + s * 0.27 - 0.01, x + s * 0.27 + 0.01, y, y + 0.13, z - 0.20, z + 0.20, c)
		box(x - 0.27, x + 0.27, y, y + 0.13, z + s * 0.20 - 0.01, z + s * 0.20 + 0.01, c)
	if not full:
		return
	match rng.randi() % 4:
		0:
			thing("sports_shoes")
			for s: float in [-0.09, 0.09]:
				soft(x + s - 0.045, x + s + 0.045, y + 0.015, y + 0.10, z - 0.14, z + 0.13, 0.03, _mat(BAGS[rng.randi() % BAGS.size()], K.CLOTH))
			done()
		1:
			thing("coat")
			soft(x - 0.22, x + 0.22, y + 0.015, y + 0.15, z - 0.15, z + 0.15, 0.06, _mat(BAGS[rng.randi() % BAGS.size()], K.CLOTH))
			done()
		2:
			soft(x - 0.17, x + 0.17, y + 0.015, y + 0.035, z - 0.12, z + 0.12, 0.008, _mat(Color(0.70, 0.71, 0.73), K.BRUSHED))
		_:
			thing("water_bottle")
			rod(Vector3(x - 0.10, y + 0.05, z), Vector3(x + 0.10, y + 0.05, z), 0.034, _mat(Color(0.72, 0.84, 0.90), K.PLASTIC), 8)
			done()


## One walks through it. It never says why.
func _ap_arch() -> void:
	for x: float in [0.0, _w - 0.14]:
		soft(x, x + 0.14, 0.0, _h - 0.20, 0.0, _dp, 0.02, _mat(Color(0.70, 0.72, 0.73), K.PLASTIC))
		bump(x, x + 0.14, 0.0, _h, 0.0, _dp)
		detail(true)
		box(x + 0.05, x + 0.09, 0.30, _h - 0.30, _dp, _dp + 0.004, _mat(Color(0.24, 0.40, 0.60)), FRONT)
		detail(false)
	soft(0.0, _w, _h - 0.20, _h, 0.0, _dp, 0.02, _mat(Color(0.70, 0.72, 0.73), K.PLASTIC))
	detail(true)
	_word("Next", _w * 0.5, _h - 0.135, 0.07, _dp + 0.003, Color(0.20, 0.90, 0.30, K.AM_LAMP / 255.0), 0.5)
	box(0.14, _w - 0.14, 0.0, 0.012, 0.02, _dp - 0.02, RUBBER, TOP | FRONT | BACK)
	detail(false)


## The one in which one holds up both hands: a round booth, open in front and behind.
func _ap_scanner() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	var r := minf(m, z) - 0.02
	turned(m, z, [Vector2(r + 0.03, 0.0), Vector2(r + 0.03, 0.03), Vector2(0.0, 0.03)], 20, RUBBER)
	turned(m, z, [Vector2(r + 0.02, _h - 0.22), Vector2(r + 0.05, _h - 0.18), Vector2(r + 0.05, _h - 0.04), Vector2(r - 0.02, _h), Vector2(0.0, _h)], 20, IVORY)
	turned(m, z, [Vector2(0.0, _h - 0.22), Vector2(r + 0.02, _h - 0.221)], 20, GREY)
	for s: float in [-1.0, 1.0]:
		for q in 7:
			var a := (q - 3.5) * 0.24
			var b := (q - 2.5) * 0.24
			var p := Vector3(m + s * cos(a) * r, 0.03, z + sin(a) * r)
			var t := Vector3(m + s * cos(b) * r, 0.03, z + sin(b) * r)
			var c := GREY if q == 3 else GLASSY
			for f: float in [1.0, -1.0]:
				quad(p, t, t + Vector3(0, _h - 0.25, 0), p + Vector3(0, _h - 0.25, 0), Vector3(s * cos((a + b) * 0.5), 0, sin((a + b) * 0.5)) * f, c, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 2), Vector2(0, 2))
		for e: float in [-1.0, 1.0]:
			rod(Vector3(m + s * cos(0.84) * r, 0.0, z + e * sin(0.84) * r), Vector3(m + s * cos(0.84) * r, _h - 0.2, z + e * sin(0.84) * r), 0.03, STEEL, 6)
		bump(m + s * r - 0.06, m + s * r + 0.06, 0.0, _h, z - r * 0.7, z + r * 0.7)
	detail(true)
	for s: float in [-0.12, 0.12]:
		soft(m + s - 0.05, m + s + 0.05, 0.030, 0.033, z - 0.13, z + 0.13, 0.001, SAFE_YELLOW)
	detail(false)


func _ap_bins() -> void:
	for x: float in [0.05, _w - 0.05]:
		for z: float in [0.06, _dp - 0.06]:
			rod(Vector3(x, 0, z), Vector3(x, 0.74, z), 0.02, STEEL, 6)
	soft(0, _w, 0.74, 0.77, 0, _dp, 0.006, STEEL)
	box(0.05, _w - 0.05, 0.22, 0.24, 0.05, _dp - 0.05, STEEL)
	var n := 2
	for q in n:
		var x := _w * (q + 0.5) / n
		for k in 1 + rng.randi() % 7:
			_graybin(x, 0.77 + k * 0.045, _dp * 0.5, false)
	for q in 5:
		_graybin(_w * 0.5 - 0.3, 0.24 + q * 0.045, _dp * 0.5, false)


# ------------------------------------------------------------------ at the gate

func _ap_seats() -> void:
	var n := roundi((_w - 0.02) / 0.60)
	var c := [SEAT, _mat(Color(0.16, 0.24, 0.38), K.LEATHER), _mat(Color(0.40, 0.18, 0.14), K.LEATHER), _mat(Color(0.30, 0.32, 0.33), K.LEATHER)][_theme() % 4] as Color
	rod(Vector3(0.05, 0.36, 0.34), Vector3(_w - 0.05, 0.36, 0.34), 0.035, DARK_STEEL, 6)
	for x: float in ([0.35, _w - 0.35] if n < 5 else [0.35, _w * 0.5, _w - 0.35]):
		box(x - 0.025, x + 0.025, 0.03, 0.36, 0.30, 0.38, STEEL, SIDES)
		soft(x - 0.035, x + 0.035, 0.0, 0.035, 0.05, _dp - 0.03, 0.01, STEEL)
	var table := 2 if n > 4 else -1
	for q in n:
		var x := 0.01 + q * 0.60
		if q == table and _theme() % 3 == 0:
			soft(x + 0.05, x + 0.55, 0.40, 0.43, 0.16, _dp - 0.10, 0.02, STEEL)
			continue
		soft(x + 0.045, x + 0.555, 0.38, 0.46, 0.14, _dp - 0.02, 0.03, c)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0.0, 0.44, 0.17)), func(): soft(x + 0.045, x + 0.555, 0.0, 0.44, -0.05, 0.01, 0.03, c))
	for q in n + 1:
		var x := clampf(0.01 + q * 0.60, 0.025, _w - 0.025)
		bar([Vector3(x, 0.36, 0.30), Vector3(x, 0.60, 0.20), Vector3(x, 0.62, 0.52), Vector3(x, 0.38, 0.50)], 0.016, STEEL, 5)
		soft(x - 0.025, x + 0.025, 0.61, 0.64, 0.20, 0.54, 0.01, BLACK)
	if rng.randf() < 0.35:
		var q := rng.randi() % n
		_luggage(0.31 + q * 0.60, 0.47, 0.42, true, PI * 0.5) if rng.randf() < 0.4 else _left_there(0.31 + q * 0.60, 0.462, 0.42)


## What people leave on a seat.
func _left_there(x: float, y: float, z: float) -> void:
	match rng.randi() % 3:
		0:
			thing("magazine")
			inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)), Vector3(x, y, z)), func():
				box(-0.10, 0.10, 0.0, 0.010, -0.14, 0.14, PAPER)
				var cell := rng.randi() % 24
				var keep := shift
				shift = Vector2.ZERO
				quad(Vector3(-0.10, 0.011, 0.14), Vector3(0.10, 0.011, 0.14), Vector3(0.10, 0.011, -0.14), Vector3(-0.10, 0.011, -0.14), Vector3.UP, _pic("AP_COVERS"), Vector2((cell % 6) / 6.0, 1.0 - (cell / 6 + 1) / 4.0), Vector2((cell % 6 + 1) / 6.0, 1.0 - (cell / 6 + 1) / 4.0), Vector2((cell % 6 + 1) / 6.0, 1.0 - (cell / 6) / 4.0), Vector2((cell % 6) / 6.0, 1.0 - (cell / 6) / 4.0))
				shift = keep)
			done()
		1:
			thing("paper_cup")
			turned(x, z, [Vector2(0.03, y), Vector2(0.042, y + 0.12), Vector2(0.0, y + 0.125)], 9, WHITE)
			done()
		_:
			thing("backpack")
			soft(x - 0.15, x + 0.15, y, y + 0.40, z - 0.10, z + 0.09, 0.07, _mat(BAGS[rng.randi() % BAGS.size()], K.CLOTH))
			done()


func _ap_podium() -> void:
	var a := _airline()
	soft(0, _w, 0.08, 1.06, _dp - 0.10, _dp, 0.02, _mat(Color(0.44, 0.31, 0.21), K.OAK))
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.0, 1.06, 0.10, _dp - 0.08, _mat(Color(0.40, 0.28, 0.19), K.OAK))
	soft(-0.01, _w + 0.01, 1.06, 1.10, _dp - 0.34, _dp + 0.03, 0.008, SIGN_BLACK)
	soft(0.05, _w - 0.05, 0.80, 0.83, 0.06, _dp - 0.10, 0.006, LAMINATE)
	box(0.05, _w - 0.05, 0.10, 0.12, 0.10, _dp - 0.12, LAMINATE)
	box(0.10, _w - 0.10, 0.30, 0.90, _dp, _dp + 0.005, _mat(a[2]), FRONT)
	_word(a[0], _w * 0.5, 0.62, 0.11, _dp + 0.008, LETTER_WHITE, _w * 0.66)
	for x: float in ([_w * 0.5] if _w < 1.6 else [_w * 0.3, _w * 0.7]):
		_agent_screen(x, 0.83, 0.36)
	detail(true)
	soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.83, 0.92, 0.16, 0.30, 0.02, BLACK)
	bar([Vector3(_w - 0.22, 0.83, 0.30), Vector3(_w - 0.22, 1.10, 0.28), Vector3(_w - 0.22, 1.20, 0.18)], 0.008, BLACK, 5)
	detail(false)
	if rng.randf() < 0.6:
		thing("papers")
		box(0.20, 0.42, 1.10, 1.112, _dp - 0.26, _dp - 0.02, PAPER)
		done()


## Over the door, on a bracket from the floor: "Gate 12".
func _ap_gate() -> void:
	var m := _w * 0.5
	soft(m - 0.62, m - 0.52, 0.0, _h, 0.02, 0.12, 0.02, DARK_STEEL)
	soft(0.0, _w, _h - 0.62, _h, 0.04, 0.20, 0.015, SIGN_BLACK)
	box(0.0, _w, _h - 0.62, _h - 0.57, 0.20, 0.204, SIGN_YELLOW, FRONT)
	_word(String(_l.get("text", "GATE")), m, _h - 0.42, 0.24, 0.205, SIGN_YELLOW, _w * 0.86)


## It has stood still since the power went out. One can still walk on it.
func _ap_walkway() -> void:
	for x: float in [0.0, _w - 0.20]:
		soft(x, x + 0.20, 0.0, 0.90, 0.35, _dp - 0.35, 0.02, BARE)
		for z: Array in [[0.0, 0.7], [_dp - 0.7, _dp]]:
			soft(x + 0.02, x + 0.18, 0.0, 0.88, z[0] + 0.12, z[1] - 0.12, 0.05, BARE)
		bar([Vector3(x + 0.10, 0.62, 0.10), Vector3(x + 0.10, 0.92, 0.12), Vector3(x + 0.10, 0.99, 0.30), Vector3(x + 0.10, 0.99, _dp - 0.30), Vector3(x + 0.10, 0.92, _dp - 0.12), Vector3(x + 0.10, 0.62, _dp - 0.10)], 0.040, RUBBER, 6)
		bump(x, x + 0.20, 0.0, 1.0, 0.05, _dp - 0.05)
	box(0.20, _w - 0.20, 0.0, 0.035, 0.0, _dp, DARK_STEEL, TOP | FRONT | BACK)
	detail(true)
	for q in int(_dp / 0.4):
		box(0.24, _w - 0.24, 0.035, 0.042, 0.1 + q * 0.4, 0.14 + q * 0.4, GREY, TOP | FRONT | BACK)
	for z: float in [0.02, _dp - 0.10]:
		box(0.20, _w - 0.20, 0.035, 0.044, z, z + 0.08, SAFE_YELLOW, TOP)
	detail(false)
	bump(0.20, _w - 0.20, 0.0, 0.035, 0.0, _dp)


# ------------------------------------------------------------------ bags

## An oval of rubber scales round a middle of steel. Half of the bags are still going to Cleveland.
func _ap_carousel() -> void:
	var r := _dp * 0.5
	var ring := func(inset: float) -> Array:
		var out := []
		for side in 2:
			for q in 9:
				var a := PI * 0.5 - PI * q / 8.0 + PI * side
				var c := Vector2(_w - r if side == 0 else r, r)
				out.append(c + Vector2(cos(a), -sin(a)) * (r - inset) * Vector2(1, -1))
		return out
	var base: Array = ring.call(0.06)
	var rim: Array = ring.call(0.0)
	var inner: Array = ring.call(0.98)
	for q in base.size():
		var n := (q + 1) % base.size()
		var out: Vector2 = ((base[q] + base[n]) * 0.5 - Vector2(clampf(((base[q] + base[n]) * 0.5).x, r, _w - r), r)).normalized()
		var v := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
		var long: float = (base[q] as Vector2).distance_to(base[n])
		quad(v.call(base[q], 0.0), v.call(base[n], 0.0), v.call(rim[n], 0.34), v.call(rim[q], 0.34), Vector3(out.x, 0, out.y), ALUMINUM, Vector2.ZERO, Vector2(long, 0), Vector2(long, 0.34), Vector2(0, 0.34))
		quad(v.call(rim[q], 0.34), v.call(rim[n], 0.34), v.call(rim[n], 0.42), v.call(rim[q], 0.42), Vector3(out.x, 0, out.y), RUBBER, Vector2.ZERO, Vector2(long, 0), Vector2(long, 0.08), Vector2(0, 0.08))
		quad(v.call(rim[q], 0.42), v.call(rim[n], 0.42), v.call(inner[n], 0.62), v.call(inner[q], 0.62), Vector3(out.x * 0.2, 1, out.y * 0.2).normalized(), RUBBER, Vector2.ZERO, Vector2(long, 0), Vector2(long, 1.0), Vector2(0, 1.0))
		quad(v.call(inner[q], 0.62), v.call(inner[n], 0.62), v.call(inner[n], 0.74), v.call(inner[q], 0.74), Vector3(out.x, 0, out.y), ALUMINUM, Vector2.ZERO, Vector2(long, 0), Vector2(long, 0.12), Vector2(0, 0.12))
	var top: Array = []
	for p: Vector2 in inner:
		top.append(p)
	plate(top, 0.73, 0.74, STEEL)
	detail(true)
	for q in int((_w - _dp) / 0.45):
		var x := r + 0.2 + q * 0.45
		for z: float in [0.02, _dp - 0.98]:
			quad(Vector3(x, 0.425 + (0.2 if z > 1.0 else 0.0), z), Vector3(x + 0.02, 0.425 + (0.2 if z > 1.0 else 0.0), z), Vector3(x + 0.02, 0.625 - (0.2 if z > 1.0 else 0.0), z + 0.96), Vector3(x, 0.625 - (0.2 if z > 1.0 else 0.0), z + 0.96), Vector3.UP, GREY, Vector2.ZERO, Vector2(0.02, 0), Vector2(0.02, 1), Vector2(0, 1))
	detail(false)
	# The post with the number of the flight.
	box(_w * 0.5 - 0.04, _w * 0.5 + 0.04, 0.74, 2.1, r - 0.04, r + 0.04, DARK_STEEL, SIDES)
	soft(_w * 0.5 - 0.60, _w * 0.5 + 0.60, 1.75, 2.25, r - 0.07, r + 0.07, 0.01, SIGN_BLACK)
	for k in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * k), Vector3(_w * k, 0, _dp * k)), func():
			_word("Bags %d" % (1 + _theme() % 4), _w * 0.5, 1.98, 0.15, r + 0.074, SIGN_YELLOW, 1.0)
			_word("Delayed", _w * 0.5, 1.82, 0.09, r + 0.074, Color(1.0, 0.45, 0.10, K.AM_LAMP / 255.0), 1.0))
	for q in int(_w * 1.3):
		if rng.randf() < 0.55:
			var x := lerpf(r, _w - r, rng.randf())
			var front_ := rng.randf() < 0.6
			var z := _dp - 0.50 if front_ else 0.50
			inside(Transform3D(Basis(Vector3.RIGHT, 0.20 if front_ else -0.20), Vector3(x, 0.53, z)), func(): _luggage(0, 0.0, 0, true, PI * 0.5 + rng.randf_range(-0.5, 0.5)))
	bump(r * 0.35, _w - r * 0.35, 0, 0.62, 0, _dp)
	bump(0.03, _w - 0.03, 0, 0.62, r * 0.45, _dp - r * 0.45)


func _ap_belt() -> void:
	soft(0, _w, 0.0, 0.42, 0.0, _dp, 0.012, ALUMINUM)
	box(0.02, _w - 0.02, 0.42, 0.435, 0.12, _dp - 0.10, RUBBER, TOP | FRONT)
	soft(0, _w, 0.42, 0.52, _dp - 0.08, _dp, 0.012, STEEL)
	# A hatch in the wall with a curtain, where the bags come from.
	box(0.0, 0.10, 0.42, 1.05, 0.0, _dp, IVORY)
	box(0.0, _w, 0.42, 0.60, 0.0, 0.06, IVORY, FRONT | TOP)
	for q in 6:
		box(0.10, 0.108, 0.44, 0.98, 0.10 + q * 0.125, 0.215 + q * 0.125, RUBBER, RIGHT)
	for q in int(_w / 0.7):
		if rng.randf() < 0.6:
			_luggage(0.55 + q * 0.7, 0.436, _dp * 0.5, rng.randf() < 0.8, rng.randf_range(-0.4, 0.4) + PI * 0.5)


func _ap_sorter() -> void:
	var y := 0.80
	for z: float in [0.0, _dp - 0.08]:
		soft(0, _w, y - 0.22, y + 0.12, z, z + 0.08, 0.01, SAFE_YELLOW if _theme() % 2 else _mat(Color(0.20, 0.32, 0.52), K.ENAMEL))
	box(0.02, _w - 0.02, y - 0.02, y, 0.08, _dp - 0.08, RUBBER, TOP | LEFT | RIGHT)
	for x in range(0, int(_w / 1.4) + 1):
		var at_ := clampf(x * 1.4 + 0.2, 0.1, _w - 0.1)
		for z: float in [0.02, _dp - 0.08]:
			box(at_ - 0.04, at_ + 0.04, 0.0, y - 0.22, z, z + 0.06, DARK_STEEL, SIDES)
	for x: float in [0.06, _w - 0.06]:
		rod(Vector3(x, y - 0.07, 0.08), Vector3(x, y - 0.07, _dp - 0.08), 0.065, BARE, 8)
	soft(_w * 0.4, _w * 0.4 + 0.5, y - 0.62, y - 0.22, 0.2, _dp - 0.2, 0.03, MAGNETO)
	for q in int(_w / 0.8):
		if rng.randf() < 0.55:
			_luggage(0.5 + q * 0.8, y, _dp * 0.5, rng.randf() < 0.85, rng.randf_range(-0.5, 0.5))
	bump(0, _w, 0, y + 0.1, 0, _dp)


## On four wheels, with curtains against the rain. The front is where it is pulled.
func _ap_dolly() -> void:
	var c := _mat([Color(0.20, 0.28, 0.44), Color(0.36, 0.38, 0.40), Color(0.60, 0.50, 0.24)][_theme() % 3], K.ENAMEL)
	soft(0, _w, 0.42, 0.54, 0.30, _dp, 0.012, c)
	for x: float in [0.06, _w - 0.06]:
		for z: float in [0.55, _dp - 0.30]:
			rod(Vector3(x - 0.06, 0.20, z), Vector3(x + 0.06, 0.20, z), 0.20, RUBBER, 10)
			rod(Vector3(x - 0.065, 0.20, z), Vector3(x + 0.065, 0.20, z), 0.10, STEEL, 7)
		for z: float in [0.33, _dp - 0.03]:
			box(x - 0.025, x + 0.025, 0.54, _h - 0.06, z - 0.02, z + 0.02, STEEL, SIDES)
	soft(-0.02, _w + 0.02, _h - 0.07, _h, 0.28, _dp + 0.02, 0.02, c)
	rod(Vector3(_w * 0.5, 0.36, 0.40), Vector3(_w * 0.5, 0.30, 0.0), 0.028, STEEL, 6)
	box(0.03, _w - 0.03, 0.54, _h - 0.07, _dp - 0.03, _dp - 0.02, c.darkened(0.1), FRONT | BACK)
	box(0.03, _w - 0.03, 0.54, _h - 0.07, 0.31, 0.32, c.darkened(0.1), FRONT | BACK)
	# One side is open, on the other the curtain is down.
	for f: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
		quad(Vector3(0.02, 0.56, 0.34), Vector3(0.02, 0.56, _dp - 0.04), Vector3(0.02, _h - 0.08, _dp - 0.04), Vector3(0.02, _h - 0.08, 0.34), f, _mat(Color(0.32, 0.36, 0.40), K.CLOTH), Vector2.ZERO, Vector2(2, 0), Vector2(2, 1.2), Vector2(0, 1.2))
	for k in 2:
		for q in int((_dp - 0.5) / 0.52):
			if rng.randf() < 0.8 - k * 0.35:
				_luggage(_w * 0.5 + 0.1, 0.54 + k * 0.30, 0.62 + q * 0.52, true, rng.randf_range(-0.15, 0.15))


func _ap_tug() -> void:
	var c := _mat([Color(0.88, 0.70, 0.16), Color(0.86, 0.86, 0.84), Color(0.22, 0.34, 0.54)][(_theme() / 3) % 3], K.ENAMEL)
	soft(0.05, _w - 0.05, 0.30, 0.86, 1.50, _dp - 0.02, 0.05, c)
	soft(0.05, _w - 0.05, 0.22, 0.40, 0.05, 1.60, 0.03, DARK_STEEL)
	soft(0.05, _w - 0.05, 0.40, 0.74, 0.05, 0.62, 0.04, c)
	soft(0.0, _w, 0.24, 0.42, _dp - 0.14, _dp, 0.03, BLACK)
	for x: float in [0.10, _w - 0.10]:
		for z: float in [0.45, _dp - 0.50]:
			rod(Vector3(x - 0.09, 0.28, z), Vector3(x + 0.09, 0.28, z), 0.28, RUBBER, 12)
			rod(Vector3(x - 0.095, 0.28, z), Vector3(x + 0.095, 0.28, z), 0.14, STEEL, 8)
	for s: float in [-1.0, 1.0]:
		soft(_w * 0.5 + s * 0.30 - 0.22, _w * 0.5 + s * 0.30 + 0.22, 0.74, 0.84, 0.30, 0.76, 0.03, SEAT)
		soft(_w * 0.5 + s * 0.30 - 0.22, _w * 0.5 + s * 0.30 + 0.22, 0.82, 1.24, 0.24, 0.34, 0.03, SEAT)
		detail(true)
		turned_out(_w * 0.5 + s * 0.42, 0.66, _dp - 0.02, [Vector2(0.08, 0.0), Vector2(0.08, 0.02), Vector2(0.0, 0.03)], 10, LIT)
		detail(false)
	rod(Vector3(_w * 0.5 - 0.30, 0.80, 1.52), Vector3(_w * 0.5 - 0.30, 1.05, 1.30), 0.018, BLACK, 5)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.28), Vector3(_w * 0.5 - 0.30, 1.05, 1.28)), func(): _torus(0.17, 0.016, BLACK))
	for x: float in [0.10, _w - 0.10]:
		rod(Vector3(x, 0.74, 0.14), Vector3(x, _h - 0.05, 0.14), 0.02, BLACK, 5)
		rod(Vector3(x, 0.84, 1.56), Vector3(x, _h - 0.05, 1.46), 0.02, BLACK, 5)
	soft(0.05, _w - 0.05, _h - 0.06, _h, 0.06, 1.56, 0.02, c)
	rod(Vector3(_w * 0.5, 0.30, 0.10), Vector3(_w * 0.5, 0.30, 0.0), 0.05, STEEL, 6)


## A ring round y.
func _torus(r: float, thick: float, c: Color) -> void:
	for q in 12:
		var a := TAU * q / 12.0
		var b := TAU * (q + 1) / 12.0
		rod(Vector3(cos(a) * r, 0, sin(a) * r), Vector3(cos(b) * r, 0, sin(b) * r), thick, c, 4)


# ------------------------------------------------------------------ freight

## Shaped to fit the belly of a plane: one lower corner is cut off.
func _ap_uld() -> void:
	var a: Array = PlaneKit.FREIGHT[rng.randi() % 2]
	var pts := [Vector2(0.44, 0.06), Vector2(_w, 0.06), Vector2(_w, _h), Vector2(0.0, _h), Vector2(0.0, 0.56)]
	for q in 5:
		var p: Vector2 = pts[q]
		var n: Vector2 = pts[(q + 1) % 5]
		var out := Vector2(n.y - p.y, p.x - n.x).normalized()
		quad(Vector3(p.x, p.y, _dp), Vector3(n.x, n.y, _dp), Vector3(n.x, n.y, 0), Vector3(p.x, p.y, 0), Vector3(out.x, out.y, 0), ALUMINUM, Vector2.ZERO, Vector2(p.distance_to(n), 0), Vector2(p.distance_to(n), _dp), Vector2(0, _dp))
	for f in 2:
		var z := _dp if f == 0 else 0.0
		var way := Vector3.BACK if f == 0 else Vector3.FORWARD
		quad(Vector3(0.44, 0.06, z), Vector3(_w, 0.06, z), Vector3(_w, 0.56, z), Vector3(0.0, 0.56, z), way, ALUMINUM, Vector2(0.44, 0), Vector2(_w, 0), Vector2(_w, 0.5), Vector2(0, 0.5))
		quad(Vector3(0.0, 0.56, z), Vector3(_w, 0.56, z), Vector3(_w, _h, z), Vector3(0.0, _h, z), way, ALUMINUM, Vector2(0, 0.5), Vector2(_w, 0.5), Vector2(_w, _h), Vector2(0, _h))
	box(0.40, _w, 0.0, 0.06, 0.0, _dp, STEEL)
	box(0.0, _w, 0.90, 1.24, _dp + 0.001, _dp + 0.004, _mat(a[2]), FRONT)
	_word(a[0], _w * 0.5, 0.97, 0.20, _dp + 0.007, _mat(a[3]) if rng.randf() < 0.0 else LETTER_WHITE, _w * 0.7)
	detail(true)
	for x: float in [0.02, _w * 0.5, _w - 0.05]:
		box(x, x + 0.03, 0.58, _h, _dp, _dp + 0.012, STEEL)
	box(_w * 0.72, _w * 0.78, 0.30, 0.44, _dp, _dp + 0.03, RED)
	detail(false)


## Boxes under a net, on a sheet of aluminum.
func _ap_pallet() -> void:
	box(0, _w, 0.0, 0.05, 0, _dp, BARE)
	var y := 0.05
	var low := _w * 0.94
	while y < _h - 0.25:
		var high := minf(rng.randf_range(0.34, 0.52), _h - y - 0.05)
		var x := (_w - low) * 0.5
		while x < _w - 0.25 - (_w - low) * 0.5:
			var w := minf(rng.randf_range(0.40, 0.75), _w - (_w - low) * 0.5 - x)
			if w < 0.2:
				break
			for z: Array in [[0.05, _dp * 0.5 - 0.005], [_dp * 0.5 + 0.005, _dp - 0.05]]:
				var h := high - (rng.randf_range(0.0, 0.10) if y + high > _h - 0.35 else 0.0)
				soft(x, x + w - 0.012, y, y + h - 0.006, z[0], z[1], 0.008, _mat([Color(0.66, 0.50, 0.33), Color(0.60, 0.46, 0.30), Color(0.72, 0.56, 0.38), Color(0.86, 0.86, 0.83)][rng.randi() % 4], K.CARDBOARD))
			x += w
		y += high
	print_front(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.42, 0.86, _dp - 0.045, _pic("AP_FREIGHT"))
	detail(true)
	var net := _mat(Color(0.84, 0.56, 0.12), K.CLOTH)
	for q in 7:
		var x := 0.06 + q * (_w - 0.12) / 6.0
		for z: float in [_dp - 0.035, 0.035]:
			rod(Vector3(x, 0.05, z), Vector3(x, _h - 0.05, z), 0.008, net, 4)
		rod(Vector3(x, _h - 0.05, 0.03), Vector3(x, _h - 0.05, _dp - 0.03), 0.008, net, 4)
	for q in 5:
		var y_ := 0.2 + q * (_h - 0.3) / 4.0
		for z: float in [_dp - 0.035, 0.035]:
			rod(Vector3(0.03, y_, z), Vector3(_w - 0.03, y_, z), 0.008, net, 4)
	detail(false)


# ------------------------------------------------------------------ shops and rental cars

func _ap_rental() -> void:
	var q := absi(int(_l.get("firm", 0))) % 4
	var c := [_mat(Color(0.92, 0.76, 0.12)), _mat(Color(0.70, 0.12, 0.12)), _mat(Color(0.88, 0.42, 0.10)), _mat(Color(0.12, 0.42, 0.24))][q] as Color
	soft(0, _w, 0.08, 1.04, _dp - 0.10, _dp, 0.012, LAMINATE)
	box(0.0, _w, 0.70, 0.86, _dp, _dp + 0.005, c, FRONT)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.0, 1.04, 0.14, _dp - 0.08, LAMINATE)
	soft(-0.01, _w + 0.01, 1.04, 1.08, _dp - 0.40, _dp + 0.03, 0.008, SIGN_BLACK)
	soft(0.05, _w - 0.05, 0.74, 0.77, 0.10, _dp - 0.10, 0.006, LAMINATE)
	for x: float in [0.06, _w - 0.10]:
		box(x, x + 0.04, 0.0, _h, 0.02, 0.07, DARK_STEEL, SIDES)
	soft(0.0, _w, _h - 0.62, _h, 0.0, 0.08, 0.01, SIGN_BLACK)
	strip(0.02, _w - 0.02, _h - 0.60, _h - 0.02, 0.084, K.AP_RENTAL, q)
	_agent_screen(_w * 0.32, 0.77, 0.40)
	_agent_screen(_w * 0.72, 0.77, 0.40)
	detail(true)
	# The keys nobody came back with.
	for k in 5:
		if rng.randf() < 0.6:
			thing("room_key")
			box(_w * 0.5 - 0.18 + k * 0.08, _w * 0.5 - 0.13 + k * 0.08, 1.08, 1.088, _dp - 0.24, _dp - 0.14, c)
			done()
	detail(false)


func _ap_foodbar() -> void:
	var q := absi(int(_l.get("firm", 0))) % NAMES_FOOD.size()
	var c := [_mat(Color(0.10, 0.34, 0.24)), _mat(Color(0.70, 0.12, 0.12)), _mat(Color(0.16, 0.44, 0.22)), _mat(Color(0.24, 0.30, 0.52)), _mat(Color(0.12, 0.20, 0.42)), _mat(Color(0.16, 0.34, 0.62)), _mat(Color(0.44, 0.28, 0.14)), _mat(Color(0.62, 0.10, 0.10))][q] as Color
	soft(0, _w, 0.08, 0.92, _dp - 0.30, _dp, 0.012, _mat(Color(0.50, 0.36, 0.24), K.OAK) if q % 2 == 0 else WHITE)
	soft(-0.01, _w + 0.01, 0.92, 0.96, _dp - 0.42, _dp + 0.03, 0.008, SIGN_BLACK)
	box(0, _w, 0.0, 0.08, _dp - 0.28, _dp - 0.03, BLACK, FRONT | LEFT | RIGHT)
	box(0.0, _w, 0.46, 0.56, _dp, _dp + 0.005, c, FRONT)
	# Glass over what was fresh.
	var x1 := _w * 0.55
	for x: float in [0.02, x1]:
		box(x, x + 0.02, 0.96, 1.30, _dp - 0.38, _dp - 0.02, STEEL)
	box(0.02, x1 + 0.02, 1.28, 1.31, _dp - 0.38, _dp - 0.10, STEEL)
	for k in int((x1 - 0.1) / 0.22):
		var x := 0.16 + k * 0.22
		var food: String = ["muffin", "bun_bag", "pie"][(q + k) % 3]
		if rng.randf() < 0.55:
			thing(food)
			soft(x - 0.085, x + 0.085, 0.958, 0.966, _dp - 0.305, _dp - 0.135, 0.004, WHITE)
			turned(x, _dp - 0.22, [Vector2(0.05, 0.966), Vector2(0.075, 1.01), Vector2(0.05, 1.05), Vector2(0.0, 1.06)], 8, _mat([Color(0.62, 0.38, 0.18), Color(0.74, 0.52, 0.28), Color(0.44, 0.24, 0.12)][k % 3], K.PAINT))
			done()
	# The till, and cups.
	soft(x1 + 0.25, x1 + 0.55, 0.96, 1.02, _dp - 0.32, _dp - 0.08, 0.01, BLACK)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(x1 + 0.40, 1.02, _dp - 0.20)), func():
		soft(-0.15, 0.15, 0.0, 0.22, -0.02, 0.02, 0.01, BLACK))
	thing("cup_stack")
	turned(_w - 0.14, _dp - 0.20, [Vector2(0.034, 0.96), Vector2(0.045, 1.26), Vector2(0.0, 1.265)], 9, WHITE)
	done()
	# At the back: machines under the name.
	soft(0, _w, 0.0, 0.90, 0.0, 0.30, 0.01, STEEL)
	soft(0.12, 0.62, 0.90, 1.32, 0.02, 0.28, 0.02, DARK_STEEL)
	soft(0.80, 1.15, 0.90, 1.45, 0.02, 0.28, 0.02, BLACK)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.90, _h, 0.0, 0.10, DARK_STEEL, SIDES)
	soft(0.0, _w, _h - 0.55, _h, 0.0, 0.14, 0.012, c)
	_word(NAMES_FOOD[q], _w * 0.5, _h - 0.38, 0.22, 0.144, LETTER_WHITE, _w * 0.86)


func _ap_news() -> void:
	var c := _mat(Color(0.34, 0.24, 0.17), K.OAK)
	soft(0, _w, 0.0, 0.42, 0.0, _dp, 0.01, c)
	box(0, _w, 0.42, _h, 0.0, 0.04, c)
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0.42, _h, 0.0, _dp * 0.6, c)
	soft(0, _w, _h - 0.20, _h, 0.0, _dp * 0.62, 0.01, _hue(K.PAINT))
	_word("Old news", _w * 0.5, _h - 0.155, 0.11, _dp * 0.62 + 0.004, LETTER_WHITE, _w * 0.8)
	var rows := 4
	var n := int((_w - 0.10) / 0.24)
	for k in rows:
		var y := 0.44 + k * 0.32
		var z := _dp - 0.12 - k * 0.07
		box(0.04, _w - 0.04, y, y + 0.05, z - 0.02, z, c, FRONT | TOP)
		for q in n:
			if rng.randf() < 0.22:
				continue
			var x := 0.05 + (q + 0.5) * (_w - 0.10) / n
			var cell := (q + k * 7 + _theme()) % 24
			thing("magazine")
			inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(x, y + 0.012, z - 0.03)), func():
				box(-0.105, 0.105, 0.0, 0.275, -0.012, 0.0, PAPER, ALL & ~FRONT)
				patch(-0.105, 0.105, 0.0, 0.275, 0.001, _pic("AP_COVERS"), (cell % 6) / 6.0, (cell % 6 + 1) / 6.0, 1.0 - (cell / 6 + 1) / 4.0, 1.0 - (cell / 6) / 4.0))
			done()


## Shaped like horseshoes. Nobody has ever slept on a plane because of one.
func _ap_neck() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	turned(m, z, [Vector2(0.24, 0.0), Vector2(0.24, 0.03), Vector2(0.03, 0.05), Vector2(0.03, _h), Vector2(0.0, _h)], 10, DARK_STEEL)
	for k in 3:
		for side: float in [-1.0, 1.0]:
			var y := 0.62 + k * 0.38
			rod(Vector3(m, y + 0.10, z), Vector3(m + side * 0.34, y + 0.14, z), 0.010, STEEL, 5)
			if rng.randf() < 0.3:
				continue
			var c := _mat(BAGS[rng.randi() % BAGS.size()].lightened(0.15), K.VELVET)
			var pts := []
			for q in 7:
				var a := PI * 0.5 + 0.45 + (TAU - 0.9) * q / 6.0
				pts.append(Vector3(m + side * 0.24 + cos(a) * 0.11, y, z + sin(a) * 0.11))
			bar(pts, 0.052, c, 7)


# ------------------------------------------------------------------ the hangar

## Four cylinders lying across from each other, as in nearly every small plane.
func _ap_engine() -> void:
	var m := _w * 0.5
	var red := _mat(Color(0.66, 0.14, 0.12), K.ENAMEL)
	for x: float in [0.10, _w - 0.10]:
		box(x - 0.03, x + 0.03, 0.06, 0.12, 0.05, _dp - 0.05, red)
		for z: float in [0.08, _dp - 0.08]:
			rod(Vector3(x - 0.02, 0.05, z), Vector3(x + 0.02, 0.05, z), 0.05, RUBBER, 8)
	box(0.10, _w - 0.10, 0.06, 0.12, 0.10, 0.16, red)
	box(m - 0.05, m + 0.05, 0.10, 0.92, 0.08, 0.16, red)
	rod(Vector3(m, 0.14, _dp - 0.25), Vector3(m, 0.80, 0.14), 0.03, red, 6)
	soft(m - 0.16, m + 0.16, 0.76, 1.08, 0.24, _dp - 0.30, 0.05, MAGNETO)
	for side: float in [-1.0, 1.0]:
		for z: float in [0.46, 0.78]:
			for q in 5:
				var x := m + side * (0.18 + q * 0.045)
				rod(Vector3(x - 0.014, 0.93, z), Vector3(x + 0.014, 0.93, z), 0.125, MAGNETO, 9)
			soft(minf(m + side * 0.40, m + side * 0.50), maxf(m + side * 0.40, m + side * 0.50), 0.83, 1.03, z - 0.10, z + 0.10, 0.03, _mat(Color(0.24, 0.26, 0.28), K.STEEL))
			bar([Vector3(m + side * 0.42, 0.83, z), Vector3(m + side * 0.40, 0.66, z), Vector3(m + side * 0.14, 0.62, 0.40)], 0.028, _mat(Color(0.44, 0.32, 0.24), K.STEEL), 6)
			detail(true)
			bar([Vector3(m + side * 0.44, 1.03, z), Vector3(m + side * 0.30, 1.12, z), Vector3(m + side * 0.08, 1.10, 0.34)], 0.008, RED, 4)
			detail(false)
	turned_out(m, 0.94, _dp - 0.32, [Vector2(0.09, 0.0), Vector2(0.09, 0.12), Vector2(0.15, 0.13), Vector2(0.15, 0.16), Vector2(0.0, 0.17)], 12, BARE)
	soft(m - 0.10, m + 0.10, 1.08, 1.22, 0.42, 0.64, 0.02, DARK_STEEL)


func _ap_turbofan() -> void:
	var m := _w * 0.5
	var y := 1.12
	var blue := _mat(Color(0.18, 0.34, 0.60), K.ENAMEL)
	for x: float in [0.12, _w - 0.12]:
		box(x - 0.05, x + 0.05, 0.10, 0.20, 0.10, _dp - 0.10, blue)
		for z: float in [0.25, _dp - 0.25]:
			rod(Vector3(x - 0.05, 0.09, z), Vector3(x + 0.05, 0.09, z), 0.09, RUBBER, 9)
		rod(Vector3(x, 0.20, 0.6), Vector3(m + signf(x - m) * 0.62, y - 0.15, 0.7), 0.05, blue, 6)
		rod(Vector3(x, 0.20, _dp - 0.6), Vector3(m + signf(x - m) * 0.70, y - 0.15, _dp - 0.7), 0.05, blue, 6)
	for z: float in [0.3, _dp - 0.3]:
		box(0.12, _w - 0.12, 0.10, 0.20, z - 0.05, z + 0.05, blue)
	_wheel(m, y, [Vector2(0.24, 0.10), Vector2(0.32, 0.55), Vector2(0.46, 0.85), Vector2(0.50, 1.35), Vector2(0.72, 1.55), Vector2(0.82, 1.75), Vector2(0.84, _dp - 0.35), Vector2(0.86, _dp - 0.06), Vector2(0.80, _dp - 0.04), Vector2(0.78, _dp - 0.45)], ALUMINUM, 18)
	_wheel(m, y, [Vector2(0.80, _dp - 0.46), Vector2(0.0, _dp - 0.45)], BLACK, 18)
	_wheel(m, y, [Vector2(0.24, 0.10), Vector2(0.16, 0.14), Vector2(0.0, 0.0)], DARK_STEEL, 12)
	for q in 16:
		var a := TAU * q / 16.0
		var d := Vector3(cos(a), sin(a), 0)
		var e := Vector3(cos(a + 0.26), sin(a + 0.26), 0)
		quad(Vector3(m, y, _dp - 0.36) + d * 0.16, Vector3(m, y, _dp - 0.30) + e * 0.16, Vector3(m, y, _dp - 0.26) + e * 0.77, Vector3(m, y, _dp - 0.38) + d * 0.77, Vector3(0, 0, 1), STEEL if q % 2 else ALUMINUM, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.6), Vector2(0, 0.6))
	_wheel(m, y, [Vector2(0.18, _dp - 0.36), Vector2(0.13, _dp - 0.18), Vector2(0.0, _dp - 0.06)], DARK_STEEL, 12)
	detail(true)
	for q in 6:
		var a := TAU * q / 6.0
		bar([Vector3(m + cos(a) * 0.36, y + sin(a) * 0.36, 0.62), Vector3(m + cos(a) * 0.52, y + sin(a) * 0.52, 0.95), Vector3(m + cos(a + 0.4) * 0.54, y + sin(a + 0.4) * 0.54, 1.35)], 0.018, [BRASS, STEEL, BLACK][q % 3], 5)
	detail(false)


func _blade(from: Vector3, way: Vector3, long: float, c: Color) -> void:
	var side_ := Vector3(-way.y, way.x, 0.0)
	var a := from + way * 0.06
	var last := [a - side_ * 0.035, a + side_ * 0.035]
	for q in 5:
		var f := (q + 1) / 5.0
		var w: float = [0.075, 0.085, 0.080, 0.070, 0.040][q]
		var p := from + way * (long * f)
		var next := [p - side_ * w, p + side_ * w]
		for z: float in [0.022, -0.022]:
			var up := Vector3(0, 0, z)
			quad(last[0] + up, last[1] + up, next[1] + up, next[0] + up, Vector3(0, 0, signf(z)), c if q < 4 else SAFE_YELLOW, Vector2.ZERO, Vector2(0.15, 0), Vector2(0.15, 0.2), Vector2(0, 0.2))
		quad(last[0] + Vector3(0, 0, 0.022), last[0] - Vector3(0, 0, 0.022), next[0] - Vector3(0, 0, 0.022), next[0] + Vector3(0, 0, 0.022), -side_, c, Vector2.ZERO, Vector2(0.04, 0), Vector2(0.04, 0.2), Vector2(0, 0.2))
		quad(last[1] + Vector3(0, 0, 0.022), last[1] - Vector3(0, 0, 0.022), next[1] - Vector3(0, 0, 0.022), next[1] + Vector3(0, 0, 0.022), side_, c, Vector2.ZERO, Vector2(0.04, 0), Vector2(0.04, 0.2), Vector2(0, 0.2))
		last = next


## Of wood, from a plane that landed better than this one.
func _ap_prop() -> void:
	var wood := _mat([Color(0.52, 0.30, 0.16), Color(0.42, 0.22, 0.12), Color(0.24, 0.25, 0.27)][rng.randi() % 3], K.WALNUT)
	var m := Vector3(_w * 0.5, _h * 0.5, 0.08)
	_blade(m, Vector3.RIGHT, _w * 0.5, wood)
	_blade(m, Vector3.LEFT, _w * 0.5, wood)
	turned_out(_w * 0.5, _h * 0.5, 0.0, [Vector2(0.09, 0.0), Vector2(0.09, 0.13), Vector2(0.05, 0.15), Vector2(0.0, 0.15)], 12, wood)
	detail(true)
	for q in 6:
		var a := TAU * q / 6.0
		_ball(Vector3(_w * 0.5 + cos(a) * 0.06, _h * 0.5 + sin(a) * 0.06, 0.14), 0.010, BRASS)
	detail(false)


func _ap_propstand() -> void:
	for x: float in [0.03, _w - 0.03]:
		for z: float in [0.04, _dp - 0.04]:
			box(x - 0.025, x + 0.025, 0.0, _h, z - 0.025, z + 0.025, DARK_STEEL, SIDES | TOP)
	for y: float in [0.12, _h - 0.10]:
		for z: float in [0.04, _dp - 0.04]:
			box(0.0, _w, y, y + 0.05, z - 0.02, z + 0.02, DARK_STEEL)
	var n := int((_w - 0.2) / 0.24)
	for q in n:
		if rng.randf() < 0.25:
			continue
		var x := 0.16 + q * 0.24
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 1.02, _dp * 0.5)), func():
			var c := _mat([Color(0.20, 0.21, 0.23), Color(0.60, 0.61, 0.62)][q % 2], K.ENAMEL)
			_blade(Vector3.ZERO, Vector3.UP, 0.86, c)
			_blade(Vector3.ZERO, Vector3.DOWN, 0.86, c)
			_wheel(0, 0, [Vector2(0.09, -0.05), Vector2(0.09, 0.05), Vector2(0.0, 0.06)], BARE, 10))


func _ap_jacks() -> void:
	var c := _mat([Color(0.20, 0.36, 0.60), Color(0.72, 0.16, 0.12)][_theme() % 2], K.ENAMEL)
	for k in 2:
		var x := 0.36 + k * (_w - 0.72)
		var z := _dp * 0.5
		var h := 0.98 - k * 0.12
		for q in 3:
			var a := TAU * q / 3.0 + 0.4
			var p := Vector3(x + cos(a) * 0.32, 0.03, z + sin(a) * 0.32)
			rod(p, Vector3(x, h * 0.72, z), 0.026, c, 6)
			rod(p, Vector3(x, 0.14, z), 0.018, c, 5)
			soft(p.x - 0.05, p.x + 0.05, 0.0, 0.03, p.z - 0.05, p.z + 0.05, 0.008, STEEL)
		turned(x, z, [Vector2(0.06, 0.12), Vector2(0.06, h * 0.8), Vector2(0.035, h * 0.8), Vector2(0.035, h - 0.03), Vector2(0.05, h - 0.02), Vector2(0.03, h), Vector2(0.0, h)], 10, c)
		rod(Vector3(x + 0.06, 0.24, z), Vector3(x + 0.30, 0.44, z + 0.10), 0.012, STEEL, 5)


## One man with this moves a whole airplane.
func _ap_dragger() -> void:
	var c := _mat([Color(0.72, 0.14, 0.12), Color(0.88, 0.70, 0.14)][_theme() % 2], K.ENAMEL)
	soft(0.06, _w - 0.06, 0.18, 0.46, _dp - 0.62, _dp - 0.14, 0.04, c)
	for x: float in [0.06, _w - 0.06]:
		rod(Vector3(x - 0.05, 0.16, _dp - 0.40), Vector3(x + 0.05, 0.16, _dp - 0.40), 0.16, RUBBER, 10)
	for x: float in [_w * 0.5 - 0.12, _w * 0.5 + 0.12]:
		rod(Vector3(x, 0.10, _dp - 0.20), Vector3(x, 0.10, _dp - 0.0), 0.022, STEEL, 5)
		bar([Vector3(x, 0.36, _dp - 0.60), Vector3(x, 0.72, 0.42), Vector3(x, 0.98, 0.10)], 0.018, BLACK, 5)
	rod(Vector3(_w * 0.5 - 0.20, 1.0, 0.08), Vector3(_w * 0.5 + 0.20, 1.0, 0.08), 0.022, BLACK, 6)
	soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.46, 0.58, _dp - 0.52, _dp - 0.26, 0.03, DARK_STEEL)


func _ap_steps() -> void:
	var c := SAFE_YELLOW if _theme() % 2 else _mat(Color(0.24, 0.40, 0.62), K.ENAMEL)
	var top := 1.32
	var n := 5
	for q in n:
		var y := top * (q + 1) / n
		var z := _dp - 0.10 - q * (_dp - 0.75) / (n - 1)
		box(0.05, _w - 0.05, y - 0.035, y, z - 0.26, z, _mat(Color(0.60, 0.61, 0.62), K.TREAD))
	box(0.03, _w - 0.03, top - 0.04, top, 0.03, 0.62, _mat(Color(0.60, 0.61, 0.62), K.STEEL))
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, 0.08, _dp - 0.02), Vector3(x, top, 0.56), 0.022, c, 6)
		rod(Vector3(x, 0.0, 0.05), Vector3(x, _h, 0.05), 0.022, c, 6)
		rod(Vector3(x, 0.0, 0.60), Vector3(x, _h, 0.60), 0.022, c, 6)
		rod(Vector3(x, 0.08, 0.05), Vector3(x, 0.08, _dp - 0.02), 0.022, c, 6)
		for y: float in [top + 0.5, _h - 0.02]:
			rod(Vector3(x, y, 0.05), Vector3(x, y, 0.60), 0.020, c, 6)
		rod(Vector3(x, _h - 0.02, 0.60), Vector3(x, 0.95, _dp - 0.06), 0.020, c, 6)
		rod(Vector3(x - 0.02, 0.06, _dp - 0.10), Vector3(x + 0.02, 0.06, _dp - 0.10), 0.06, RUBBER, 8)
	for y: float in [top + 0.5, _h - 0.02]:
		rod(Vector3(0.03, y, 0.05), Vector3(_w - 0.03, y, 0.05), 0.020, c, 6)


func _ap_oil() -> void:
	for x: float in [0.02, _w - 0.02]:
		for z: float in [0.03, _dp - 0.03]:
			box(x - 0.02, x + 0.02, 0, _h, z - 0.02, z + 0.02, MAGNETO, SIDES | TOP)
	for k in 4:
		var y := 0.10 + k * 0.42
		box(0, _w, y, y + 0.025, 0, _dp, MAGNETO)
		if k == 3:
			break
		var n := int((_w - 0.08) / 0.13)
		var c := _mat([Color(0.70, 0.14, 0.12), Color(0.88, 0.74, 0.18), Color(0.16, 0.30, 0.58)][(k + _theme()) % 3], K.PLASTIC)
		for q in n:
			for row in 2:
				if rng.randf() < 0.38:
					continue
				var x := 0.06 + (q + 0.5) * (_w - 0.12) / n
				var z := 0.12 + row * 0.17
				thing("motor_oil")
				soft(x - 0.05, x + 0.05, y + 0.025, y + 0.20, z - 0.032, z + 0.032, 0.012, c)
				turned(x + 0.02, z, [Vector2(0.018, y + 0.20), Vector2(0.018, y + 0.235), Vector2(0.0, y + 0.236)], 7, BLACK)
				done()


func _ap_gpu() -> void:
	var c := _mat([Color(0.86, 0.86, 0.83), Color(0.88, 0.70, 0.16)][_theme() % 2], K.ENAMEL)
	soft(0.05, _w - 0.05, 0.30, _h - 0.10, 0.10, _dp - 0.20, 0.03, c)
	box(0.0, _w, 0.24, 0.30, 0.05, _dp - 0.12, BLACK)
	for x: float in [0.06, _w - 0.06]:
		for z: float in [0.28, _dp - 0.38]:
			rod(Vector3(x - 0.05, 0.16, z), Vector3(x + 0.05, 0.16, z), 0.16, RUBBER, 10)
	rod(Vector3(_w * 0.5, 0.26, _dp - 0.14), Vector3(_w * 0.5, 0.40, _dp), 0.018, BLACK, 5)
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, _h - 0.09, 0)), func(): pass)
	for q in 3:
		inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, _h - 0.08 + q * 0.035, 0.45)), func(): _torus(0.24 - q * 0.02, 0.018, BLACK))
	detail(true)
	box(0.14, _w - 0.14, 0.62, 0.86, _dp - 0.20, _dp - 0.19, DARK_STEEL, FRONT)
	for x: float in [0.26, _w - 0.26]:
		turned_out(x, 0.74, _dp - 0.19, [Vector2(0.07, 0.0), Vector2(0.07, 0.01), Vector2(0.0, 0.012)], 12, IVORY)
	_word("28 V", _w * 0.5, 0.44, 0.09, _dp - 0.196, _mat(Color(0.66, 0.12, 0.10)), 0.4)
	detail(false)


func _ap_cylinder() -> void:
	var m := _w * 0.5
	turned(m, _dp * 0.42, [Vector2(0.0, 0.16), Vector2(0.17, 0.20), Vector2(0.18, 0.28), Vector2(0.18, 1.02), Vector2(0.13, 1.14), Vector2(0.05, 1.20), Vector2(0.05, 1.28), Vector2(0.0, 1.28)], 12, RED)
	for x: float in [0.05, _w - 0.05]:
		rod(Vector3(x - 0.04, 0.20, _dp * 0.34), Vector3(x + 0.04, 0.20, _dp * 0.34), 0.20, RUBBER, 11)
		bar([Vector3(x + signf(m - x) * 0.10, 0.20, _dp * 0.34), Vector3(x + signf(m - x) * 0.10, 1.10, 0.08), Vector3(m, 1.34, 0.03)], 0.014, STEEL, 5)
	bar([Vector3(m, 1.24, _dp * 0.42), Vector3(m + 0.16, 1.18, _dp * 0.6), Vector3(m + 0.20, 0.7, _dp * 0.62), Vector3(m + 0.10, 0.42, _dp * 0.66), Vector3(m, 0.60, _dp * 0.68)], 0.017, BLACK, 5)
	_word("Fire", m, 0.66, 0.08, _dp * 0.42 + 0.183, LETTER_WHITE, 0.24)


## Skin half off, ribs to be seen: somebody's project since 1987.
func _ap_wingstand() -> void:
	for x: float in [_w * 0.18, _w * 0.82]:
		for z: float in [0.05, _dp - 0.05]:
			rod(Vector3(x, 0.05, z), Vector3(x, 1.05, _dp * 0.5 + (z - _dp * 0.5) * 0.4), 0.03, _mat(Color(0.62, 0.48, 0.30), K.PINE), 5)
		box(x - 0.05, x + 0.05, 0.0, 0.07, 0.0, _dp, _mat(Color(0.62, 0.48, 0.30), K.PINE))
		soft(x - 0.05, x + 0.05, 0.30, 0.42, 0.10, _dp - 0.10, 0.02, _mat(Color(0.40, 0.36, 0.30), K.KNIT))
	var z := _dp * 0.5
	var alu := _mat(Color(0.66, 0.70, 0.62), K.BRUSHED)
	var prof := func(x: float) -> Array: return [Vector3(x, 0.40, z), Vector3(x, 0.52, z + 0.09), Vector3(x, 0.85, z + 0.09), Vector3(x, _h, z + 0.008), Vector3(x, _h, z - 0.008), Vector3(x, 0.85, z - 0.07), Vector3(x, 0.52, z - 0.07)]
	var cut := _w * 0.58
	var a: Array = prof.call(0.0)
	var b: Array = prof.call(cut)
	for q in 7:
		var n := (q + 1) % 7
		var out := Vector3.ZERO
		out = Vector3(0, a[q].z - a[n].z, a[n].y - a[q].y).normalized()
		out = out if out.dot((a[q] as Vector3 + a[n]) * 0.5 - Vector3(0, 0.95, z)) > 0.0 else -out
		quad(a[q], b[q], b[n], a[n], out, WHITE if q in [1, 2] else alu, Vector2.ZERO, Vector2(cut, 0), Vector2(cut, 0.3), Vector2(0, 0.3))
	for y: float in [0.58, 1.05]:
		box(cut, _w, y, y + 0.05, z - 0.05, z + 0.06, alu)
	for k in 5:
		var x := cut + 0.02 + k * (_w - cut - 0.04) / 4.0
		var p: Array = prof.call(x)
		for f: float in [1.0, -1.0]:
			quad(p[0], p[1], p[6], p[0], Vector3(f, 0, 0), alu, Vector2.ZERO, Vector2(0.1, 0.1), Vector2(0, 0.1), Vector2.ZERO)
			quad(p[1], p[2], p[5], p[6], Vector3(f, 0, 0), alu, Vector2.ZERO, Vector2(0, 0.3), Vector2(0.1, 0.3), Vector2(0.1, 0))
			quad(p[2], p[3], p[4], p[5], Vector3(f, 0, 0), alu, Vector2.ZERO, Vector2(0, 0.8), Vector2(0.1, 0.8), Vector2(0.1, 0))


# ------------------------------------------------------------------ pilots

func _ap_fbo() -> void:
	var c := _mat([Color(0.46, 0.31, 0.20), Color(0.34, 0.24, 0.17), Color(0.60, 0.48, 0.34)][_theme() % 3], K.OAK)
	soft(0, _w, 0.08, 1.04, _dp - 0.10, _dp, 0.012, c)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.0, 1.04, 0.05, _dp - 0.08, c)
	soft(-0.01, _w + 0.01, 1.04, 1.09, _dp - 0.36, _dp + 0.04, 0.01, _mat(Color(0.22, 0.23, 0.25), K.GRANITE))
	soft(0.05, _w - 0.05, 0.72, 0.75, 0.05, _dp - 0.10, 0.006, LAMINATE)
	box(0.08, 0.48, 0.10, 0.70, 0.12, _dp - 0.14, LAMINATE, BACK | LEFT | RIGHT)
	box(0.0, _w, 0.0, 0.08, _dp - 0.10, _dp - 0.03, BLACK, FRONT)
	_word("Flight line", _w * 0.5, 0.55, 0.12, _dp + 0.004, _mat(Color(0.88, 0.78, 0.50)), _w * 0.62)
	_agent_screen(_w * 0.62, 0.75, 0.36)
	# A little airplane, and mints.
	_toy_plane(Vector3(_w * 0.22, 1.24, _dp - 0.14), 0.22, 0.5)
	rod(Vector3(_w * 0.22, 1.09, _dp - 0.14), Vector3(_w * 0.22, 1.23, _dp - 0.14), 0.006, STEEL, 4)
	thing("bowl")
	turned(_w * 0.46, _dp - 0.14, [Vector2(0.03, 1.09), Vector2(0.075, 1.14), Vector2(0.065, 1.14), Vector2(0.0, 1.11)], 10, GLASSY)
	done()
	detail(true)
	thing("name_plate")
	box(_w * 0.80 - 0.12, _w * 0.80 + 0.12, 1.09, 1.15, _dp - 0.10, _dp - 0.07, STEEL)
	_word("Back at 3", _w * 0.80, 1.105, 0.03, _dp - 0.068, BLACK, 0.2)
	done()
	detail(false)


## A small plane, half meters from its middle to the tips.
func _toy_plane(p: Vector3, half: float, turn: float) -> void:
	inside(Transform3D(Basis(Vector3.UP, turn), p), func():
		var k := half / 0.5
		var c := _mat([Color(0.88, 0.88, 0.86), Color(0.86, 0.68, 0.14), Color(0.72, 0.15, 0.13)][rng.randi() % 3], K.ENAMEL)
		_wheel(0, 0, [Vector2(0.0, -0.45 * k), Vector2(0.03 * k, -0.40 * k), Vector2(0.075 * k, -0.05 * k), Vector2(0.075 * k, 0.25 * k), Vector2(0.05 * k, 0.33 * k), Vector2(0.0, 0.36 * k)], c, 8)
		soft(-0.5 * k, 0.5 * k, 0.065 * k, 0.085 * k, 0.0, 0.17 * k, 0.006 * k, c)
		soft(-0.17 * k, 0.17 * k, 0.0, 0.015 * k, -0.45 * k, -0.35 * k, 0.004 * k, c)
		soft(-0.008 * k, 0.008 * k, 0.0, 0.17 * k, -0.46 * k, -0.35 * k, 0.003 * k, RED)
		box(-0.02 * k, 0.02 * k, -0.17 * k, 0.17 * k, 0.36 * k, 0.37 * k, BLACK)
		for s: float in [-0.1, 0.1]:
			rod(Vector3(s * k, -0.16 * k, 0.10 * k), Vector3(s * 0.5 * k, -0.05 * k, 0.10 * k), 0.008 * k, STEEL, 4)
			rod(Vector3((s - 0.012) * k, -0.16 * k, 0.10 * k), Vector3((s + 0.012) * k, -0.16 * k, 0.10 * k), 0.035 * k, BLACK, 7))


func _ap_headsets() -> void:
	box(0, _w, _h - 0.07, _h, 0, 0.03, PLANK)
	var n := int(_w / 0.22)
	for q in n:
		var x := _w * (q + 0.5) / n
		rod(Vector3(x, _h - 0.05, 0.03), Vector3(x, _h - 0.03, 0.14), 0.008, BRASS, 5)
		if rng.randf() < 0.3:
			continue
		var c := _mat([Color(0.20, 0.42, 0.28), Color(0.12, 0.12, 0.13), Color(0.40, 0.42, 0.44)][q % 3], K.PLASTIC)
		thing("headphones")
		var pts := []
		for k in 7:
			var a := PI * k / 6.0
			pts.append(Vector3(x + cos(a) * 0.075, _h - 0.13 + sin(a) * 0.09, 0.10))
		bar(pts, 0.008, BLACK, 5)
		for s: float in [-1.0, 1.0]:
			soft(x + s * 0.075 - 0.02, x + s * 0.075 + 0.02, _h - 0.21, _h - 0.11, 0.065, 0.135, 0.015, c)
		bar([Vector3(x - 0.075, _h - 0.19, 0.13), Vector3(x - 0.05, _h - 0.24, 0.18), Vector3(x, _h - 0.25, 0.19)], 0.005, BLACK, 4)
		done()


func _ap_keys() -> void:
	box(0, _w, 0, _h, 0, 0.018, PLANK)
	_word("Keys", _w * 0.5, _h - 0.10, 0.055, 0.020, LETTER_WHITE, _w * 0.6)
	for q in 12:
		var x := _w * (q % 4 + 0.5) / 4.0
		var y := _h - 0.19 - (q / 4) * 0.15
		_ball(Vector3(x, y, 0.026), 0.007, BRASS)
		if rng.randf() < 0.5:
			thing("room_key")
			box(x - 0.004, x + 0.004, y - 0.055, y - 0.01, 0.022, 0.026, BRASS)
			soft(x - 0.02, x + 0.02, y - 0.10, y - 0.05, 0.022, 0.028, 0.004, [RED, SAFE_YELLOW, WHITE, BLUE][q % 4])
			done()


## Half a cockpit before three screens. The front is where one gets in.
func _ap_sim() -> void:
	var m := _w * 0.5
	soft(0.04, _w - 0.04, 0.0, 0.10, 0.0, _dp, 0.02, BLACK)
	soft(0.10, _w - 0.10, 0.60, 1.02, 0.34, 0.62, 0.03, _mat(Color(0.24, 0.26, 0.29), K.PLASTIC))
	box(0.14, _w - 0.14, 0.10, 0.60, 0.36, 0.44, BLACK)
	print_front(m - 0.52, m + 0.02, 0.64, 0.99, 0.624, _pic("AP_PANEL"))
	print_front(m + 0.05, m + 0.52, 0.66, 0.97, 0.624, _pic("AP_RADAR"))
	for k in 3:
		inside(Transform3D(Basis(Vector3.UP, [0.62, 0.0, -0.62][k]), Vector3(m + (k - 1) * 0.60, 1.04, 0.16 + absf(k - 1) * 0.14)), func():
			soft(-0.32, 0.32, 0.0, 0.52, -0.03, 0.03, 0.01, BLACK)
			box(-0.30, 0.30, 0.02, 0.22, 0.03, 0.032, Color(0.24, 0.40, 0.20, K.AM_LAMP / 255.0), FRONT)
			box(-0.30, 0.30, 0.22, 0.50, 0.03, 0.032, Color(0.42, 0.62, 0.86, K.AM_LAMP / 255.0), FRONT)
			if k == 1:
				quad(Vector3(-0.03, 0.02, 0.034), Vector3(0.03, 0.02, 0.034), Vector3(0.006, 0.21, 0.034), Vector3(-0.006, 0.21, 0.034), Vector3.BACK, Color(0.30, 0.30, 0.32, K.AM_LAMP / 255.0), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)))
	for s: float in ([-1.0, 1.0] if _w > 1.75 else [-1.0]):
		var x := m + s * 0.30
		rod(Vector3(x, 0.78, 0.62), Vector3(x, 0.80, 0.80), 0.020, STEEL, 5)
		bar([Vector3(x - 0.13, 0.90, 0.80), Vector3(x - 0.12, 0.78, 0.82), Vector3(x + 0.12, 0.78, 0.82), Vector3(x + 0.13, 0.90, 0.80)], 0.018, BLACK, 5)
	for s: float in [-1.0, 1.0]:
		var x := m + s * 0.34
		soft(x - 0.24, x + 0.24, 0.34, 0.46, 1.05, 1.52, 0.04, SEAT)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.42, 1.50)), func(): soft(x - 0.23, x + 0.23, 0.0, 0.66, 0.0, 0.10, 0.04, SEAT))
		box(x - 0.18, x + 0.18, 0.10, 0.34, 1.12, 1.46, BLACK, SIDES)


func _ap_plantable() -> void:
	var c := _mat(Color(0.56, 0.40, 0.26), K.OAK)
	for x: float in [0.06, _w - 0.06]:
		for z: float in [0.07, _dp - 0.07]:
			box(x - 0.035, x + 0.035, 0, 0.88, z - 0.035, z + 0.035, c, SIDES)
	box(0.06, _w - 0.06, 0.24, 0.27, 0.07, _dp - 0.07, c)
	soft(0, _w, 0.88, _h, 0, _dp, 0.01, c)
	detail(true)
	var keep := shift
	shift = Vector2.ZERO
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, _h + 0.003, _dp)), func(): print_front(_w * 0.10, _w * 0.10 + _dp * 0.86, _dp * 0.07, _dp * 0.93, 0.0, _pic("AP_CHART")))
	shift = keep
	bar([Vector3(_w * 0.72, _h + 0.01, _dp * 0.3), Vector3(_w * 0.95, _h + 0.01, _dp * 0.42)], 0.010, SAFE_YELLOW, 4)
	thing("pen_cup")
	turned(_w * 0.90, _dp * 0.16, [Vector2(0.035, _h), Vector2(0.04, _h + 0.10), Vector2(0.03, _h + 0.10), Vector2(0.03, _h + 0.02)], 9, BLACK)
	done()
	thing("notepad")
	box(_w * 0.80, _w * 0.80 + 0.14, _h, _h + 0.012, _dp * 0.62, _dp * 0.62 + 0.20, PAPER)
	done()
	detail(false)
	for q in 5:
		rod(Vector3(0.18 + q * 0.09, 0.31, 0.12), Vector3(0.18 + q * 0.09, 0.31, _dp - 0.14), 0.034, PAPER, 7)


func _ap_console() -> void:
	var c := _mat(Color(0.36, 0.40, 0.42), K.PAINT)
	soft(0, _w, 0.0, 0.72, 0.0, _dp - 0.34, 0.012, c)
	soft(-0.01, _w + 0.01, 0.72, 0.76, 0.0, _dp, 0.008, LAMINATE)
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0.0, 0.72, _dp - 0.34, _dp - 0.04, c)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.76, _dp - 0.42)), func():
		soft(0, _w, 0.0, 0.66, -0.30, 0.0, 0.02, c)
		var n := 2 if _w < 1.8 else 3
		for q in n:
			var x := _w * (q + 0.5) / n
			var h := minf(_w / n * 0.42, 0.27)
			print_front(x - h, x + h, 0.08, 0.08 + 2.0 * h, 0.004, _pic(["AP_RADAR", "AP_WEATHER", "AP_PANEL"][(q + _theme()) % 3])))
	detail(true)
	for q in 2:
		soft(_w * (0.3 + q * 0.4) - 0.2, _w * (0.3 + q * 0.4) + 0.2, 0.76, 0.78, _dp - 0.26, _dp - 0.10, 0.006, BLACK)
	bar([Vector3(0.12, 0.76, _dp - 0.30), Vector3(0.12, 0.98, _dp - 0.26), Vector3(0.14, 1.04, _dp - 0.14)], 0.008, BLACK, 5)
	detail(false)
	thing("shortwave_radio")
	soft(_w - 0.30, _w - 0.06, 0.76, 0.88, _dp - 0.36, _dp - 0.14, 0.01, BLACK)
	done()


func _ap_model() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	soft(m - 0.22, m + 0.22, 0.0, 0.05, z - 0.22, z + 0.22, 0.01, PLANK)
	soft(m - 0.16, m + 0.16, 0.05, 0.86, z - 0.16, z + 0.16, 0.01, PLANK)
	soft(m - 0.20, m + 0.20, 0.86, 0.90, z - 0.20, z + 0.20, 0.01, PLANK)
	rod(Vector3(m, 0.90, z), Vector3(m, 1.12, z), 0.010, BRASS, 5)
	_toy_plane(Vector3(m, 1.15, z), minf(_w, _dp) * 0.48, 0.6)


# ------------------------------------------------------------------ the museum

func _ap_case() -> void:
	soft(0, _w, 0.0, 0.80, 0.0, _dp, 0.012, PLANK)
	box(0.03, _w - 0.03, 0.80, 0.81, 0.03, _dp - 0.03, _mat(Color(0.24, 0.30, 0.42), K.VELVET))
	for x: float in [0.0, _w - 0.02]:
		for z: float in [0.0, _dp - 0.02]:
			box(x, x + 0.02, 0.80, _h - 0.03, z, z + 0.02, BRASS, SIDES)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.006, BRASS)
	var n := int(_w / 0.46)
	for q in n:
		var x := _w * (q + 0.5) / n
		match (q + _theme()) % 4:
			0:
				_toy_plane(Vector3(x, 1.02, _dp * 0.5), 0.20, 0.7)
				rod(Vector3(x, 0.81, _dp * 0.5), Vector3(x, 1.0, _dp * 0.5), 0.006, BRASS, 4)
			1:
				# A leather cap with goggles.
				turned(x, _dp * 0.5, [Vector2(0.10, 0.82), Vector2(0.115, 0.92), Vector2(0.09, 1.01), Vector2(0.0, 1.05)], 10, _mat(Color(0.38, 0.23, 0.13), K.LEATHER))
				for s: float in [-0.045, 0.045]:
					turned_out(x + s, 0.94, _dp * 0.5 + 0.10, [Vector2(0.038, 0.0), Vector2(0.038, 0.02), Vector2(0.0, 0.022)], 9, GLASSY)
			2:
				# Medals.
				box(x - 0.15, x + 0.15, 0.82, 0.835, _dp * 0.5 - 0.10, _dp * 0.5 + 0.10, _mat(Color(0.12, 0.13, 0.15), K.VELVET))
				for k in 4:
					_ball(Vector3(x - 0.10 + k * 0.067, 0.845, _dp * 0.5 + 0.03), 0.020, GILDED)
			_:
				# Instruments.
				for k in 3:
					inside(Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(x - 0.13 + k * 0.13, 0.86, _dp * 0.5)), func():
						turned_out(0, 0, 0, [Vector2(0.055, 0.0), Vector2(0.055, 0.06), Vector2(0.045, 0.062), Vector2(0.0, 0.055)], 12, BLACK)
						box(-0.003, 0.003, 0.0, 0.036, 0.06, 0.063, LETTER_WHITE, FRONT))
	detail(true)
	box(_w * 0.5 - 0.16, _w * 0.5 + 0.16, 0.66, 0.74, _dp, _dp + 0.004, BRASS, FRONT)
	detail(false)


func _ap_touch() -> void:
	var m := _w * 0.5
	turned(m, _dp * 0.5, [Vector2(0.17, 0.0), Vector2(0.17, 0.02), Vector2(0.02, 0.04), Vector2(0.02, 0.92), Vector2(0.0, 0.92)], 10, STEEL)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.90, _dp * 0.5)), func():
		soft(0.0, _w, 0.0, 0.32, -0.012, 0.012, 0.006, SIGN_BLACK)
		var k := (_theme() + rng.randi()) % 3
		_word(["Do not touch", "Flew once", "Do not climb"][k], m, 0.20, 0.050, 0.014, LETTER_WHITE, _w * 0.86)
		_word(["It touches back", "Landed twice", "Yes, you"][k], m, 0.09, 0.038, 0.014, SIGN_YELLOW, _w * 0.8))


# ------------------------------------------------------------------ signs and pictures

func _ap_screen() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.004, 0.012, BLACK)
	print_front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, _pic(_d.which[0]))


func _ap_poster() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.004, SIGN_BLACK)
	var q := int(_d.part)
	patch(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, _pic("AP_POSTERS"), (q % 2) * 0.5, (q % 2) * 0.5 + 0.5, 0.5 - (q / 2) * 0.5, 1.0 - (q / 2) * 0.5)


## White on black with a yellow arrow, as the signs of all airports.
func _ap_way() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.004, 0.012, SIGN_BLACK)
	box(0.0, _w, 0.0, 0.03, _dp - 0.004, _dp, SIGN_YELLOW, FRONT)
	var text := String(_l.get("text", "Gates"))
	var y := _h * 0.5
	soft(0.06, 0.06 + _h * 0.66, y - _h * 0.30, y + _h * 0.36, _dp - 0.004, _dp, 0.01, SIGN_YELLOW)
	var c := Vector2(0.06 + _h * 0.33, y + _h * 0.03)
	var left := rng.randf() < 0.5
	var k := -1.0 if left else 1.0
	_lines_of(c + Vector2(-k, 0) * _h * 0.20, c + Vector2(k, 0) * _h * 0.20, 0.03, _dp + 0.002, 0.0, SIGN_BLACK)
	_lines_of(c + Vector2(k * 0.02, 0.15) * _h, c + Vector2(k * 0.20, 0.0) * _h, 0.03, _dp + 0.002, 0.0, SIGN_BLACK)
	_lines_of(c + Vector2(k * 0.02, -0.15) * _h, c + Vector2(k * 0.20, 0.0) * _h, 0.03, _dp + 0.002, 0.0, SIGN_BLACK)
	_word(text, _w * 0.5 + _h * 0.38, _h * 0.36, _h * 0.32, _dp + 0.001, LETTER_WHITE, _w - _h * 0.9 - 0.12)


func _ap_name() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.012, 0.012, _hue(K.PAINT))
	box(0.0, _w, 0.06, 0.09, _dp - 0.012, _dp - 0.006, LETTER_WHITE, FRONT)
	_word("Welcome to", _w * 0.5, _h * 0.72, _h * 0.14, _dp - 0.004, LETTER_WHITE, _w * 0.6)
	_word(String((_l.get("site", {}) as Dictionary).get("a", "Michigan")), _w * 0.5, _h * 0.28, _h * 0.30, _dp - 0.004, LETTER_WHITE, _w * 0.92)
