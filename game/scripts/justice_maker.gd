class_name JusticeMaker
extends CapitolMaker
## Builds the designs of FurnitureJustice: everything is of steel and screwed down, or full of screens. Knows everything the
## makers before it do. The look has "hue", the paint of the building, and "emblem", the picture of its badge.

const BARE := Color(0.62, 0.64, 0.66, K.BRUSHED / 255.0)          ## stainless steel
const PAD := Color(0.24, 0.34, 0.30, K.LEATHER / 255.0)
const FOAM_PAD := Color(0.16, 0.28, 0.46, K.LEATHER / 255.0)
const WOOL := Color(0.46, 0.45, 0.42, K.KNIT / 255.0)
const PRISON := Color(0.86, 0.36, 0.08, K.CLOTH / 255.0)
const GUN_BLACK := Color(0.13, 0.135, 0.145, K.PLASTIC / 255.0)
const KEVLAR := Color(0.09, 0.10, 0.13, K.CLOTH / 255.0)
const SHELL := Color(0.09, 0.10, 0.12, K.ENAMEL / 255.0)
const HIVIS := Color(0.80, 0.86, 0.16, K.CLOTH / 255.0)
const BUNKER_TAN := Color(0.72, 0.60, 0.38, K.CLOTH / 255.0)
const MURKY := Color(0.09, 0.12, 0.14, K.ENAMEL / 255.0)


## A plain face with its corners in the order quad() takes.
func _flat(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, c: Color) -> void:
	var w := p0.distance_to(p1)
	var h := p1.distance_to(p2)
	quad(p0, p1, p2, p3, n, c, Vector2(0, h), Vector2(w, h), Vector2(w, 0), Vector2.ZERO)


func _enamel(skin := K.ENAMEL) -> Color:
	return _tone(_l.get("hue", Color(0.34, 0.42, 0.48)), skin)


## A plate of steel with rounded corners on a leg that is bolted to the floor.
func _bolted(x: float, z: float, h: float, r := 0.045, col := BARE) -> void:
	box(x - r * 2.2, x + r * 2.2, 0.0, 0.012, z - r * 2.2, z + r * 2.2, col, SIDES | TOP)
	rod(Vector3(x, 0.01, z), Vector3(x, h, z), r, col, 8)


## A round stool on an arm.
func _stool_at(x: float, z: float, h: float, from: Vector3) -> void:
	turned(x, z, [Vector2(0.0, h - 0.035), Vector2(0.15, h - 0.03), Vector2(0.16, h - 0.01), Vector2(0.15, h), Vector2(0.0, h)], 10, BARE)
	bar([from, Vector3(x, from.y, z), Vector3(x, h - 0.03, z)], 0.024, BARE, 6)


## A telephone with a steel cord.
func _handset(x: float, y: float, z: float) -> void:
	soft(x - 0.10, x + 0.10, y, y + 0.28, z, z + 0.07, 0.012, BARE)
	detail(true)
	soft(x - 0.085, x - 0.035, y + 0.05, y + 0.25, z + 0.07, z + 0.115, 0.02, BLACK)
	box(x - 0.005, x + 0.075, y + 0.06, y + 0.17, z + 0.07, z + 0.078, DARK_STEEL, FRONT)
	bar([Vector3(x - 0.06, y + 0.05, z + 0.09), Vector3(x - 0.05, y - 0.16, z + 0.10), Vector3(x + 0.03, y - 0.13, z + 0.08), Vector3(x + 0.03, y, z + 0.05)], 0.007, BARE, 4)
	detail(false)


## Handcuffs that hang from p.
func _cuffs(p: Vector3) -> void:
	thing("handcuffs")
	detail(true)
	for s: float in [-0.5, 0.5]:
		var c := p + Vector3(s * 0.07, -0.13 - s * 0.06, 0.012)
		var pts := []
		for q in 9:
			pts.append(c + Vector3(cos(TAU * q / 8.0) * 0.036, sin(TAU * q / 8.0) * 0.042, 0.0))
		bar(pts, 0.006, St.CHROME, 4)
		rod(p, c + Vector3(0, 0.042, 0), 0.004, St.CHROME, 4)
	detail(false)
	done()


# ------------------------------------------------------------------ a cell

func _pd_bunk() -> void:
	var one: bool = _opt("one", false)
	var col := _enamel(K.STEEL)
	for y: float in ([0.42] if one else [0.42, 1.32]):
		box(0, _w, y - 0.05, y - 0.03, 0, _dp, col)
		box(0, _w, y - 0.05, y + 0.04, _dp - 0.02, _dp, col, FRONT | BACK | TOP)
		if y < 1.0 or rng.randf() < 0.75:
			var pad: Color = PAD if hash(int(_l.get("theme", 0))) % 2 == 0 else FOAM_PAD
			soft(0.03, _w - 0.03, y - 0.03, y + 0.07, 0.02, _dp - 0.04, 0.03, pad)
			var from := rng.randf_range(0.30, 0.62)
			if rng.randf() < 0.72:
				soft(_w * from, _w - 0.02, y + 0.01, y + 0.095, 0.01, _dp - 0.02, 0.03, WOOL if rng.randf() < 0.7 else _tone(Color(0.80, 0.80, 0.76), K.CLOTH))
			if rng.randf() < 0.75:
				soft(0.06, 0.42, y + 0.06, y + 0.15, 0.10, _dp - 0.14, 0.045, PILLOW)
			if rng.randf() < 0.3:
				soft(_w * 0.35, _w * 0.35 + 0.3, y + 0.09, y + 0.14, 0.15, 0.5, 0.02, PRISON)
	if one:
		for x: float in [0.12, _w - 0.12]:
			box(x - 0.03, x + 0.03, 0.0, 0.37, 0.05, _dp - 0.05, col, LEFT | RIGHT | FRONT)
		return
	for p: Vector2 in [Vector2(0.025, _dp - 0.025), Vector2(_w - 0.025, _dp - 0.025), Vector2(0.025, 0.025), Vector2(_w - 0.025, 0.025)]:
		box(p.x - 0.022, p.x + 0.022, 0.0, _h, p.y - 0.022, p.y + 0.022, col, SIDES | TOP)
	for y: float in [0.72, 1.02]:
		rod(Vector3(_w - 0.40, y, _dp - 0.02), Vector3(_w - 0.02, y, _dp - 0.02), 0.012, col, 5)
	rod(Vector3(_w - 0.40, 0.40, _dp - 0.02), Vector3(_w - 0.40, 1.30, _dp - 0.02), 0.012, col, 5)
	bump(0, _w, 0, 0.5, 0, _dp)
	bump(0, _w, 1.26, 1.44, 0, _dp)


## The toilet and the sink of a cell, from one piece of steel.
func _pd_combi() -> void:
	soft(0, _w, 0.0, _h - 0.10, 0, 0.24, 0.01, BARE)
	turned(_w * 0.5, 0.42, [Vector2(0.11, 0.0), Vector2(0.12, 0.16), Vector2(0.17, 0.34), Vector2(0.19, 0.42), Vector2(0.15, 0.425), Vector2(0.10, 0.30), Vector2(0.0, 0.27)], 10, BARE, 1.0, 1.15)
	box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.02, 0.30, 0.2, 0.40, BARE, LEFT | RIGHT)
	soft(0, _w, _h - 0.14, _h - 0.02, 0, 0.34, 0.012, BARE)
	turned(_w * 0.5, 0.19, [Vector2(0.13, _h - 0.018), Vector2(0.10, _h - 0.07), Vector2(0.0, _h - 0.08)], 10, DARK_STEEL)
	soft(0, _w, _h - 0.02, _h + 0.10, 0, 0.035, 0.008, BARE)
	detail(true)
	rod(Vector3(_w * 0.5, _h + 0.02, 0.03), Vector3(_w * 0.5, _h + 0.03, 0.12), 0.012, St.CHROME, 6)
	for s: float in [-1.0, 1.0]:
		_ball(Vector3(_w * 0.5 + s * 0.10, _h + 0.03, 0.045), 0.016, St.CHROME)
	_ball(Vector3(_w * 0.5 + 0.12, _h - 0.30, 0.245), 0.018, St.CHROME)
	rod(Vector3(0.10, 0.62, 0.27), Vector3(0.20, 0.62, 0.27), 0.05, PAPER, 8)
	detail(false)


func _pd_celldesk() -> void:
	var col := _enamel(K.STEEL)
	soft(0, _w, _h - 0.03, _h, 0, 0.46, 0.008, col)
	for x: float in [0.04, _w - 0.04]:
		_flat(Vector3(x, _h - 0.03, 0.40), Vector3(x, _h - 0.34, 0.01), Vector3(x, _h - 0.03, 0.01), Vector3(x, _h - 0.03, 0.40), Vector3.RIGHT if x > 0.3 else Vector3.LEFT, col)
	box(0.06, _w - 0.06, _h - 0.20, _h - 0.18, 0, 0.36, col, TOP | BOTTOM | FRONT)
	_bolted(_w * 0.5, 0.02 + 0.05, 0.36, 0.03, col)
	_stool_at(_w * 0.5, 0.64, 0.45, Vector3(_w * 0.5, 0.34, 0.07))
	detail(true)
	if rng.randf() < 0.7:
		_pad(0.18, 0.12)
	_things(0.38, _w - 0.05, _h, 0.05, 0.40, 3)
	detail(false)


## Small things of somebody who has little: books, a cup, noodles, soap, letters.
func _things(x0: float, x1: float, y: float, z0: float, z1: float, n: int) -> void:
	for q in n:
		var x := lerpf(x0, x1, (q + 0.5) / n) + rng.randf_range(-0.02, 0.02)
		var z := rng.randf_range(z0 + 0.06, z1 - 0.06)
		var what := rng.randi() % 6
		thing(["few_books", "paper_cup", "soap_bar", "soap_bar", "papers", "shampoo"][what])
		match what:
			0:
				for k in rng.randi_range(1, 4):
					soft(x - 0.055, x + 0.055, y + k * 0.028, y + k * 0.028 + 0.025, z - 0.08, z + 0.08, 0.004, _tone(St.pick(rng, TOYS), K.PLASTIC).darkened(0.25))
			1: turned(x, z, [Vector2(0.032, y), Vector2(0.040, y + 0.11), Vector2(0.034, y + 0.11), Vector2(0.0, y + 0.03)], 8, _tone(St.pick(rng, [Color(0.86, 0.86, 0.84), Color(0.30, 0.50, 0.72), Color(0.84, 0.46, 0.20)]), K.PLASTIC))
			2: soft(x - 0.05, x + 0.05, y, y + 0.035, z - 0.05, z + 0.05, 0.01, _tone(Color(0.90, 0.52, 0.16), K.PLASTIC))              # noodles
			3: soft(x - 0.045, x + 0.045, y, y + 0.03, z - 0.03, z + 0.03, 0.012, _tone(Color(0.92, 0.92, 0.86), K.PLASTIC))
			4: box(x - 0.08, x + 0.08, y, y + 0.008, z - 0.05, z + 0.05, PAPER, TOP | SIDES)
			_: soft(x - 0.05, x + 0.05, y, y + 0.09, z - 0.03, z + 0.03, 0.008, _tone(St.pick(rng, TOYS), K.PLASTIC))
		done()


func _pd_cellshelf() -> void:
	var col := _enamel(K.STEEL)
	soft(0, _w, 0.0, 0.02, 0, _dp, 0.006, col)
	box(0, _w, 0.02, 0.05, _dp - 0.01, _dp, col, FRONT | BACK | TOP)
	for x: float in [0.0, _w - 0.012]:
		box(x, x + 0.012, 0.0, 0.16, 0, _dp * 0.8, col, LEFT | RIGHT | FRONT | TOP)
	detail(true)
	_things(0.04, _w - 0.04, 0.02, 0.01, _dp - 0.02, 5)
	# A towel on one of the hooks.
	for q in 3:
		_ball(Vector3(_w * (q + 0.5) / 3.0, -0.05, 0.03), 0.014, BARE)
	if rng.randf() < 0.7:
		soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, -0.52, -0.04, 0.012, 0.05, 0.012, _tone(Color(0.84, 0.82, 0.76), K.CLOTH))
	detail(false)


func _pd_tote() -> void:
	var c := _tone(St.pick(rng, [Color(0.50, 0.52, 0.55), Color(0.56, 0.50, 0.40), Color(0.32, 0.40, 0.52)]), K.PLASTIC)
	soft(0.02, _w - 0.02, 0.0, _h - 0.05, 0.02, _dp - 0.02, 0.02, c)
	soft(0, _w, _h - 0.07, _h, 0, _dp, 0.015, c.darkened(0.15))
	detail(true)
	box(_w * 0.5 - 0.09, _w * 0.5 + 0.09, _h * 0.4, _h * 0.4 + 0.06, _dp - 0.021, _dp - 0.018, PAPER, FRONT)
	detail(false)


func _pd_mirror() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.004, 0.004, BARE)
	front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, Color(0.50, 0.56, 0.59, K.ENAMEL / 255.0))


# ------------------------------------------------------------------ where prisoners are together

func _pd_daytable() -> void:
	var m := _w * 0.5
	turned(m, m, [Vector2(0.0, _h - 0.04), Vector2(0.44, _h - 0.035), Vector2(0.46, _h - 0.015), Vector2(0.45, _h), Vector2(0.0, _h)], 8, BARE)
	_bolted(m, m, _h - 0.03, 0.06, _enamel(K.STEEL))
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		_stool_at(m + d.x * 0.62, m + d.z * 0.62, 0.45, Vector3(m, 0.20, m))
	detail(true)
	print_top(m - 0.16, m + 0.16, m - 0.16, m + 0.16, _h + 0.002, Color(0.44, 0.46, 0.48, K.PLAID / 255.0))           # a chessboard etched into it
	if rng.randf() < 0.7:
		for q in rng.randi_range(2, 7):
			var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.10, 0.34)
			box(m + p.x - 0.03, m + p.x + 0.03, _h, _h + 0.003, m + p.y - 0.044, m + p.y + 0.044, PAPER if q % 2 else RED, TOP)     # cards
	if rng.randf() < 0.5:
		turned(m + 0.26, m - 0.12, [Vector2(0.036, _h), Vector2(0.042, _h + 0.10), Vector2(0.0, _h + 0.02)], 8, _tone(Color(0.84, 0.46, 0.20), K.PLASTIC))
	detail(false)
	bump(m - 0.42, m + 0.42, 0, _h, m - 0.42, m + 0.42)
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		bump(m + cos(a) * 0.62 - 0.14, m + cos(a) * 0.62 + 0.14, 0, 0.45, m + sin(a) * 0.62 - 0.14, m + sin(a) * 0.62 + 0.14)


func _pd_chowtable() -> void:
	var m := _dp * 0.5
	soft(0, _w, _h - 0.04, _h, m - 0.38, m + 0.38, 0.012, BARE)
	var legs := maxi(2, roundi(_w / 1.4))
	for q in legs:
		_bolted(_w * (q + 0.5) / legs, m, _h - 0.03, 0.045, _enamel(K.STEEL))
	var n := maxi(2, roundi(_w / 0.60))
	for q in n:
		var x := _w * (q + 0.5) / n
		for s: float in [-1.0, 1.0]:
			_stool_at(x, m + s * 0.66, 0.45, Vector3(x, 0.24, m + s * 0.06))
	rod(Vector3(0.1, 0.24, m), Vector3(_w - 0.1, 0.24, m), 0.035, _enamel(K.STEEL), 6)
	detail(true)
	for q in rng.randi_range(0, n):
		var x := rng.randf_range(0.25, _w - 0.25)
		var z := m + (0.18 if rng.randf() < 0.5 else -0.18)
		soft(x - 0.17, x + 0.17, _h, _h + 0.02, z - 0.11, z + 0.11, 0.008, _tone(Color(0.66, 0.60, 0.46), K.PLASTIC))
		if rng.randf() < 0.6:
			_ball(Vector3(x - 0.06, _h + 0.025, z), 0.035, _tone(St.pick(rng, [Color(0.80, 0.66, 0.36), Color(0.50, 0.30, 0.18), Color(0.44, 0.56, 0.26)]), K.PEBBLED))
	detail(false)
	bump(0, _w, 0, _h, m - 0.38, m + 0.38)
	for s: float in [-1.0, 1.0]:
		bump(0.05, _w - 0.05, 0, 0.45, m + s * 0.66 - 0.14, m + s * 0.66 + 0.14)


func _pd_phones() -> void:
	var n := maxi(2, roundi(_w / 0.7))
	box(0, _w, 0.05, 0.75, 0, 0.012, _enamel(K.STEEL))
	for q in n:
		var x := _w * (q + 0.5) / n
		_handset(x, 0.22, 0.012)
	for q in n + 1:
		var x := clampf(_w * q / n, 0.01, _w - 0.01)
		soft(x - 0.01, x + 0.01, 0.0, 0.80, 0, _dp, 0.006, BARE)
	detail(true)
	box(0.05, _w - 0.05, 0.62, 0.73, 0.012, 0.016, PAPER, FRONT)
	detail(false)


## Where the officer of a block sits: a ring of counters with screens, higher than the floor of the others.
func _pd_booth() -> void:
	var c := _enamel(K.ENAMEL)
	var top := _tone(Color(0.30, 0.31, 0.33), K.FORMICA)
	for r: Array in [[0.0, _w, _dp - 0.55, _dp], [0.0, 0.52, 0.0, _dp - 0.55], [_w - 0.52, _w, 0.0, _dp - 0.55]]:
		box(r[0] + 0.02, r[1] - 0.02, 0.0, _h - 0.04, r[2] + 0.02, r[3] - 0.02, c, SIDES)
		soft(r[0], r[1], _h - 0.04, _h, r[2], r[3], 0.01, top)
		bump(r[0], r[1], 0, _h, r[2], r[3])
	for q in 2:
		_display(Vector3(_w * (0.32 + 0.36 * q), _h + 0.19, _dp - 0.34), 0.46, 0.30, "PD_DOORS" if q == 0 else "PD_CCTV", 0.08, BLACK, PI)
	detail(true)
	box(0.03, _w - 0.03, _h * 0.55, _h * 0.62, _dp - 0.018, _dp - 0.014, YELLOW, FRONT)
	_phone(0.15, 0.4)
	_handset(_w - 0.18, _h - 0.02, 0.3)
	box(_w - 0.40, _w - 0.14, _h, _h + 0.04, 0.55, 0.90, _tone(Color(0.14, 0.26, 0.50), K.PLASTIC), TOP | SIDES)                    # the log
	for q in 3:
		rod(Vector3(0.12 + q * 0.07, _h, _dp - 0.70), Vector3(0.12 + q * 0.07, _h + 0.15, _dp - 0.70), 0.022, BLACK, 6)                   # radios
	detail(false)


func _pd_tvbox() -> void:
	box(0, _w, 0, _h, 0, 0.02, DARK_STEEL)
	soft(0.03, _w - 0.03, 0.03, _h - 0.03, 0.03, _dp - 0.06, 0.012, BLACK)
	front(0.05, _w - 0.05, 0.06, _h - 0.05, _dp - 0.058, SCREEN)
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, 0, _h, 0.0, _dp, DARK_STEEL)
	for y: float in [0.0, _h - 0.02]:
		box(0, _w, y, y + 0.02, 0.0, _dp, DARK_STEEL)
	detail(true)
	for q in range(1, 9):
		rod(Vector3(_w * q / 9.0, 0.0, _dp - 0.012), Vector3(_w * q / 9.0, _h, _dp - 0.012), 0.006, DARK_STEEL, 4)
	detail(false)


## Coolers with something orange to drink, on a cart.
func _pd_jugs() -> void:
	for y: float in [0.16, 0.76]:
		soft(0, _w, y, y + 0.03, 0, _dp, 0.01, BARE)
	for p: Vector2 in _corners(0.03):
		rod(Vector3(p.x, 0.08, p.y), Vector3(p.x, 0.82, p.y), 0.014, BARE, 6)
	_casters(0.05, 0.045)
	for q in 2:
		var x := _w * (0.27 + 0.46 * q)
		thing("drink_cooler")
		turned(x, _dp * 0.5, [Vector2(0.15, 0.79), Vector2(0.17, 0.85), Vector2(0.17, 1.15)], 10, Color(0.90, 0.42, 0.12, K.PLASTIC / 255.0))
		turned(x, _dp * 0.5, [Vector2(0.175, 1.15), Vector2(0.175, 1.22), Vector2(0.06, 1.25), Vector2(0.0, 1.25)], 10, WHITE)
		detail(true)
		box(x - 0.02, x + 0.02, 0.84, 0.88, _dp * 0.5 + 0.16, _dp * 0.5 + 0.20, WHITE)
		detail(false)
		done()
	for q in 4:
		thing("cup_stack")
		turned(0.12 + q * 0.23, _dp * 0.5, [Vector2(0.04, 0.19), Vector2(0.05, 0.42), Vector2(0.0, 0.42)], 7, _tone(Color(0.80, 0.80, 0.76), K.PLASTIC))
		done()


func _pd_shower() -> void:
	var c := _enamel(K.ENAMEL).lightened(0.25)
	box(0, _w, 0, _h, 0, 0.03, c, FRONT | TOP | BACK)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.12, _h, 0.0, _dp, c)
		box(x, x + 0.03, 0.0, 0.12, _dp - 0.05, _dp, BARE, SIDES)
	soft(0, _w, 0.0, 0.10, _dp - 0.10, _dp, 0.01, CINDER_)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.06, 0.012), Vector2(0.0, 0.014)], 8, DARK_STEEL)
	turned(_w * 0.5, 0.15, [Vector2(0.05, _h - 0.16), Vector2(0.035, _h - 0.10), Vector2(0.0, _h - 0.10)], 8, BARE)
	rod(Vector3(_w * 0.5, _h - 0.11, 0.03), Vector3(_w * 0.5, _h - 0.12, 0.15), 0.014, BARE, 6)
	rod(Vector3(0.03, _h - 0.12, _dp - 0.06), Vector3(_w - 0.03, _h - 0.12, _dp - 0.06), 0.012, BARE, 5)
	var part := rng.randf_range(0.25, 0.55)
	soft(0.04, 0.04 + (_w - 0.08) * part, 0.55, _h - 0.13, _dp - 0.075, _dp - 0.045, 0.012, _tone(Color(0.76, 0.80, 0.80), K.CLOTH))
	detail(true)
	_ball(Vector3(_w * 0.5, 1.15, 0.04), 0.03, BARE)
	detail(false)


const CINDER_ := Color(0.60, 0.60, 0.57, K.TERRAZZO / 255.0)


# ------------------------------------------------------------------ booking

## (The side towards whoever sits behind it is z = 0.)
func _pd_bookdesk() -> void:
	var c := _enamel(K.ENAMEL)
	box(0.02, _w - 0.02, 0.08, 0.86, 0.10, _dp - 0.14, _tone(Color(0.70, 0.68, 0.62), K.FORMICA), SIDES)
	box(0.05, _w - 0.05, 0.0, 0.08, 0.14, _dp - 0.18, BLACK, SIDES)
	soft(0, _w, 0.74, 0.78, 0, _dp - 0.24, 0.01, _tone(Color(0.36, 0.37, 0.39), K.FORMICA))
	box(0, _w, 0.0, _h - 0.04, _dp - 0.14, _dp - 0.08, c, SIDES)
	soft(0, _w, _h - 0.04, _h, _dp - 0.32, _dp, 0.012, BARE)
	var n := 2 if _w > 2.4 else 1
	for q in n:
		var x := _w * (q + 0.5) / n
		_display(Vector3(x - 0.2, 1.02, 0.34), 0.46, 0.30, "HP_RECORD" if q else "PD_CAD", 0.06, BLACK, PI)
		detail(true)
		_keys_at(x - 0.2, 0.78, 0.14)
		detail(false)
	detail(true)
	box(0.04, _w - 0.04, 0.56, 0.66, _dp - 0.08, _dp - 0.076, _hue_dark(), FRONT)
	print_front(_w * 0.5 - 0.17, _w * 0.5 + 0.17, 0.28, 0.62, _dp - 0.074, _pic(_l.get("emblem", "PD_BADGE")))
	soft(_w - 0.42, _w - 0.18, _h, _h + 0.012, _dp - 0.26, _dp - 0.06, 0.004, _tone(Color(0.52, 0.36, 0.22), K.CHIPBOARD))        # a clipboard
	box(_w - 0.40, _w - 0.20, _h + 0.012, _h + 0.014, _dp - 0.25, _dp - 0.08, PAPER, TOP)
	soft(0.16, 0.40, _h, _h + 0.10, _dp - 0.28, _dp - 0.10, 0.01, _tone(Color(0.60, 0.62, 0.64), K.PLASTIC))                        # a tray for pockets
	_phone_at(_w * 0.5 + 0.3, 0.78, 0.3)
	detail(false)


func _hue_dark() -> Color:
	return _enamel(K.ENAMEL).darkened(0.4)


func _keys_at(x: float, y: float, z: float) -> void:
	soft(x - 0.21, x + 0.21, y, y + 0.022, z - 0.07, z + 0.07, 0.006, BLACK)


func _phone_at(x: float, y: float, z: float) -> void:
	thing("desk_phone")
	soft(x - 0.09, x + 0.09, y, y + 0.05, z - 0.10, z + 0.10, 0.012, BLACK)
	soft(x - 0.085, x - 0.035, y + 0.045, y + 0.085, z - 0.10, z + 0.10, 0.018, BLACK)
	done()


func _pd_livescan() -> void:
	var c := _tone(Color(0.76, 0.78, 0.79), K.ENAMEL)
	soft(0.03, _w - 0.03, 0.05, 1.02, 0.04, _dp - 0.10, 0.02, c)
	box(0.06, _w - 0.06, 0.0, 0.05, 0.08, _dp - 0.14, BLACK, SIDES)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0, 1.02, _dp - 0.42)), func():
		soft(0, _w, -0.02, 0.04, 0.0, 0.42, 0.012, DEEP)
		box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.04, 0.05, 0.14, 0.30, Color(0.30, 0.72, 0.42, K.ENAMEL / 255.0), TOP | SIDES))
	_display(Vector3(_w * 0.5, 1.40, 0.24), 0.56, 0.42, "PD_PRINTS", 0.16)
	rod(Vector3(_w * 0.5, 1.0, 0.14), Vector3(_w * 0.5, 1.35, 0.18), 0.03, DARK_STEEL, 7)
	detail(true)
	box(0.10, _w - 0.10, 0.30, 0.86, _dp - 0.10, _dp - 0.097, _hue_dark(), FRONT)
	detail(false)


func _pd_mugcam() -> void:
	var m := _w * 0.5
	for q in 3:
		var a := TAU * q / 3.0 + 0.5
		rod(Vector3(m, 0.75, m), Vector3(m + cos(a) * 0.24, 0.01, m + sin(a) * 0.24), 0.013, BLACK, 5)
	rod(Vector3(m, 0.65, m), Vector3(m, 1.40, m), 0.018, DARK_STEEL, 6)
	soft(m - 0.08, m + 0.08, 1.38, 1.50, m - 0.06, m + 0.04, 0.012, BLACK)
	rod(Vector3(m, 1.44, m + 0.04), Vector3(m, 1.44, m + 0.13), 0.042, GUN_BLACK, 9)
	rod(Vector3(m, 1.44, m + 0.13), Vector3(m, 1.44, m + 0.132), 0.034, MURKY, 9)
	soft(m - 0.16, m + 0.16, 1.54, 1.62, m - 0.03, m + 0.02, 0.01, LIT)


func _pd_cuffbench() -> void:
	soft(0, _w, _h - 0.05, _h, 0.02, _dp, 0.012, BARE)
	for x: float in [0.18, _w - 0.18]:
		_bolted(x, _dp * 0.55, _h - 0.04, 0.035)
	rod(Vector3(0.06, 0.82, 0.07), Vector3(_w - 0.06, 0.82, 0.07), 0.019, BARE, 7)
	for x: float in [0.10, _w * 0.5, _w - 0.10]:
		rod(Vector3(x, 0.82, 0.0), Vector3(x, 0.82, 0.07), 0.016, BARE, 6)
	for q in rng.randi_range(1, 3):
		_cuffs(Vector3(rng.randf_range(0.2, _w - 0.2), 0.80, 0.07))


func _pd_breath() -> void:
	soft(0, _w, 0.70, 0.73, 0, _dp, 0.01, _tone(Color(0.52, 0.42, 0.30), K.FORMICA))
	for p: Vector2 in _corners(0.04):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, 0.70, p.y), 0.016, DARK_STEEL, 6)
	box(0.03, _w - 0.03, 0.22, 0.24, 0.03, _dp - 0.03, DARK_STEEL)
	soft(0.05, _w - 0.05, 0.73, 1.02, 0.05, _dp - 0.08, 0.02, IVORY)
	print_front(0.10, 0.34, 0.86, 0.98, _dp - 0.078, _pic("HP_PUMP"))
	bar([Vector3(_w - 0.10, 0.92, 0.2), Vector3(_w - 0.02, 1.08, 0.22), Vector3(_w - 0.06, 1.14, 0.40), Vector3(_w - 0.12, 0.98, _dp - 0.02)], 0.012, BLACK, 6)
	rod(Vector3(_w - 0.12, 0.98, _dp - 0.03), Vector3(_w - 0.13, 0.96, _dp + 0.03), 0.010, WHITE, 6)
	detail(true)
	for q in 4:
		soft(0.08 + q * 0.12, 0.17 + q * 0.12, 0.24, 0.34, 0.08, _dp - 0.10, 0.01, WHITE)
	detail(false)


func _pd_restraint() -> void:
	var c := BLACK
	inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.32, 0.28)), func():
		soft(0.10, _w - 0.10, 0.0, 1.0, -0.05, 0.05, 0.03, c)
		for y: float in [0.45, 0.78]:
			soft(0.09, _w - 0.09, y, y + 0.06, 0.04, 0.062, 0.006, _tone(Color(0.72, 0.16, 0.12), K.CLOTH)))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.36, 0.26)), func(): soft(0.10, _w - 0.10, -0.05, 0.05, 0.0, 0.52, 0.03, c))
	for s: float in [0.04, _w - 0.12]:
		soft(s, s + 0.08, 0.56, 0.62, 0.24, 0.74, 0.02, c)
		box(s + 0.02, s + 0.06, 0.08, 0.56, 0.30, 0.34, DARK_STEEL, SIDES)
		soft(s - 0.01, s + 0.09, 0.60, 0.635, 0.56, 0.62, 0.006, _tone(Color(0.72, 0.16, 0.12), K.CLOTH))
	soft(0.12, _w - 0.12, 0.08, 0.13, 0.70, 0.98, 0.012, DARK_STEEL)
	for x: float in [0.10, _w - 0.10]:
		rod(Vector3(x - 0.02, 0.10, 0.22), Vector3(x + 0.02, 0.10, 0.22), 0.10, BLACK, 10)
		box(x - 0.015, x + 0.015, 0.08, 0.12, 0.2, 0.95, DARK_STEEL, SIDES | TOP)


## Rows of small steel doors, each with its number and lock. "grid": how many across and up.
func _pd_lockers() -> void:
	var grid: Array = _d.grid
	var c := _enamel(K.STEEL) if String(_d.id) != "pd_gunbox" else GUN_BLACK
	var foot := 0.08 if not _d.has("hang") else 0.0
	box(0, _w, foot, _h, 0, _dp - 0.02, c, ALL & ~FRONT)
	if foot > 0.0:
		box(0.03, _w - 0.03, 0.0, foot, 0.03, _dp - 0.06, BLACK, SIDES)
	front(0, _w, foot, _h, _dp - 0.02, SHELL)
	var dx := _w / float(grid[0])
	var dy := (_h - foot) / float(grid[1])
	for i in int(grid[0]):
		for j in int(grid[1]):
			var x := i * dx
			var y := foot + j * dy
			var open := rng.randf() < 0.16
			if open:
				inside(Transform3D(Basis(Vector3.UP, -rng.randf_range(0.7, 1.7)), Vector3(x + 0.008, 0, _dp - 0.02)), func(): box(0.0, dx - 0.016, y + 0.008, y + dy - 0.008, 0.0, 0.016, c))
				continue
			box(x + 0.008, x + dx - 0.008, y + 0.008, y + dy - 0.008, _dp - 0.02, _dp, c, FRONT | TOP | LEFT | RIGHT)
			detail(true)
			box(x + dx - 0.06, x + dx - 0.035, y + dy * 0.45, y + dy * 0.62, _dp, _dp + 0.012, BARE)
			box(x + 0.03, x + 0.09, y + dy - 0.06, y + dy - 0.03, _dp, _dp + 0.002, PAPER, FRONT)
			detail(false)


## Bags with what people had with them, on a rail that turns.
func _pd_bagrail() -> void:
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, 0.0, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.02, BARE, 7)
		box(x - 0.025, x + 0.025, 0.0, 0.04, 0.02, _dp - 0.02, BARE)
	for y: float in [_h - 0.03, _h * 0.52]:
		rod(Vector3(0.03, y, _dp * 0.5), Vector3(_w - 0.03, y, _dp * 0.5), 0.016, BARE, 6)
		var n := int(_w / 0.13)
		for q in n:
			if rng.randf() < 0.18:
				continue
			var x := 0.10 + (_w - 0.2) * (q + 0.5) / n
			var c: Color = _tone(St.pick(rng, [Color(0.30, 0.34, 0.42), Color(0.52, 0.46, 0.36), Color(0.28, 0.40, 0.34), Color(0.62, 0.62, 0.60)]), K.CLOTH)
			var deep := rng.randf_range(0.14, 0.22)
			thing("property_bag")
			soft(x - 0.045, x + 0.045, y - rng.randf_range(0.62, 0.78), y - 0.06, _dp * 0.5 - deep, _dp * 0.5 + deep, 0.03, c)
			detail(true)
			box(x - 0.03, x + 0.03, y - 0.26, y - 0.16, _dp * 0.5 + deep, _dp * 0.5 + deep + 0.002, PAPER, FRONT)
			detail(false)
			done()


## Shelves whose goods are a picture: uniforms, evidence bags.
func _pd_printshelf() -> void:
	holds("pd_uniforms" if _d.which[0] == "PD_SUITS" else "pd_evidence", 24)
	var c := _tone(Color(0.46, 0.48, 0.50), K.STEEL)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, _h, 0.0, _dp, c)
	box(0, _w, 0, _h, 0, 0.01, c, FRONT | BACK)
	var n := 2
	var y0 := 0.12
	var each := (_h - 0.06 - y0) / n
	for k in n:
		var y := y0 + k * each
		box(0.03, _w - 0.03, y, y + each - 0.02, 0.02, _dp - 0.06, _tone(Color(0.40, 0.42, 0.44), K.STEEL), TOP | LEFT | RIGHT)
		print_front(0.03, _w - 0.03, y, y + each - 0.02, _dp - 0.055, _pic(_d.which[0]))
		for q in 4:
			box(0.02, _w - 0.02, y + each * q / 3.0 - 0.025, y + each * q / 3.0, _dp - 0.058, _dp, c, FRONT | TOP | BOTTOM)


# ------------------------------------------------------------------ questions

func _pd_inttable() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.012, _tone(Color(0.42, 0.44, 0.46), K.FORMICA))
	for x: float in [0.14, _w - 0.14]:
		_bolted(x, _dp * 0.5, _h - 0.03, 0.04, DARK_STEEL)
	rod(Vector3(_w * 0.5 - 0.16, _h + 0.05, _dp * 0.68), Vector3(_w * 0.5 + 0.16, _h + 0.05, _dp * 0.68), 0.012, BARE, 6)
	for s: float in [-0.16, 0.16]:
		rod(Vector3(_w * 0.5 + s, _h, _dp * 0.68), Vector3(_w * 0.5 + s, _h + 0.05, _dp * 0.68), 0.012, BARE, 6)
	detail(true)
	soft(_w - 0.30, _w - 0.12, _h, _h + 0.05, 0.14, 0.26, 0.01, BLACK)                                         # a recorder
	box(_w - 0.285, _w - 0.135, _h + 0.05, _h + 0.052, 0.16, 0.24, _tone(Color(0.50, 0.52, 0.54), K.PLASTIC), TOP)
	inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(_w * 0.32, _h, 0.24)), func():
		soft(-0.12, 0.12, 0.0, 0.012, -0.16, 0.16, 0.004, _tone(Color(0.80, 0.68, 0.44), K.CARDBOARD))
		box(-0.10, 0.10, 0.012, 0.014, -0.14, 0.14, PAPER, TOP))
	turned(_w * 0.72, _dp * 0.36, [Vector2(0.032, _h), Vector2(0.042, _h + 0.10), Vector2(0.036, _h + 0.10), Vector2(0.0, _h + 0.07)], 8, WHITE)
	if rng.randf() < 0.4:
		_cuffs(Vector3(_w * 0.5, _h + 0.16, _dp * 0.68))
	detail(false)
	bump(0, _w, 0, _h, 0, _dp)


func _pd_chair() -> void:
	var c := _tone(St.pick(rng, [Color(0.36, 0.38, 0.40), Color(0.50, 0.48, 0.42)]), K.STEEL)
	soft(0.03, _w - 0.03, 0.43, 0.455, 0.06, _dp - 0.02, 0.01, c)
	for p: Vector2 in _corners(0.05):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, 0.44 if p.y > 0.2 else _h, p.y if p.y > 0.2 else 0.05), 0.012, c.darkened(0.2), 5)
	soft(0.05, _w - 0.05, 0.60, _h, 0.035, 0.06, 0.01, c)
	bump(0.03, _w - 0.03, 0, 0.45, 0.05, _dp - 0.02)


## Dark: the room behind it is, too.
func _pd_oneway() -> void:
	box(0, _w, 0, _h, 0, _dp, BLACK)
	front(0.05, _w - 0.05, 0.05, _h - 0.05, _dp + 0.001, MURKY)
	detail(true)
	for q in 3:
		var x := _w * (0.2 + 0.26 * q)
		_flat(Vector3(x, 0.05, _dp + 0.002), Vector3(x + 0.05, 0.05, _dp + 0.002), Vector3(x + 0.30, _h - 0.05, _dp + 0.002), Vector3(x + 0.25, _h - 0.05, _dp + 0.002), Vector3.BACK, Color(0.15, 0.19, 0.21, K.ENAMEL / 255.0))
	detail(false)


func _pd_camera() -> void:
	box(_w * 0.5 - 0.03, _w * 0.5 + 0.03, 0.10, 0.18, 0, 0.02, WHITE)
	rod(Vector3(_w * 0.5, 0.14, 0.02), Vector3(_w * 0.5, 0.12, 0.10), 0.012, WHITE, 5)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(_w * 0.5, 0.10, 0.10)), func():
		soft(-0.035, 0.035, -0.035, 0.035, -0.04, 0.14, 0.012, WHITE)
		rod(Vector3(0, 0, 0.13), Vector3(0, 0, 0.15), 0.022, BLACK, 8))
	detail(true)
	_ball(Vector3(_w * 0.5 + 0.025, 0.115, 0.215), 0.006, ALARM)
	detail(false)


# ------------------------------------------------------------------ weapons and gear

## A long gun that stands at x, its butt at y. kind: 0 a patrol rifle, 1 a shotgun, 2 one with a scope.
func _long_gun(x: float, y: float, z: float, kind: int) -> void:
	var g := GUN_BLACK
	thing("shotgun" if kind == 1 else "black_rifle")
	if kind == 1:
		var wood := _tone(Color(0.36, 0.22, 0.13), K.WALNUT) if rng.randf() < 0.5 else g
		soft(x - 0.022, x + 0.022, y, y + 0.30, z - 0.05, z + 0.055, 0.015, wood)
		soft(x - 0.02, x + 0.02, y + 0.28, y + 0.52, z - 0.03, z + 0.035, 0.012, g)
		rod(Vector3(x, y + 0.5, z - 0.012), Vector3(x, y + 1.05, z - 0.012), 0.012, g, 6)
		rod(Vector3(x, y + 0.5, z + 0.018), Vector3(x, y + 0.98, z + 0.018), 0.012, g, 6)
		soft(x - 0.023, x + 0.023, y + 0.60, y + 0.80, z - 0.005, z + 0.045, 0.014, wood)
		done()
		return
	soft(x - 0.018, x + 0.018, y, y + 0.20, z - 0.06, z + 0.05, 0.012, g)
	rod(Vector3(x, y + 0.18, z - 0.01), Vector3(x, y + 0.30, z - 0.01), 0.018, g, 6)
	soft(x - 0.018, x + 0.018, y + 0.26, y + 0.50, z - 0.04, z + 0.035, 0.008, g)
	soft(x - 0.012, x + 0.012, y + 0.38, y + 0.45, z + 0.03, z + 0.20, 0.006, g)                          # the magazine
	soft(x - 0.014, x + 0.014, y + 0.27, y + 0.32, z + 0.03, z + 0.12, 0.006, g)
	soft(x - 0.024, x + 0.024, y + 0.50, y + 0.76, z - 0.03, z + 0.025, 0.010, g)
	rod(Vector3(x, y + 0.75, z), Vector3(x, y + 0.98, z), 0.009, g, 6)
	if kind == 2:
		rod(Vector3(x, y + 0.34, z - 0.065), Vector3(x, y + 0.60, z - 0.065), 0.019, g, 7)
	else:
		soft(x - 0.014, x + 0.014, y + 0.40, y + 0.45, z - 0.075, z - 0.035, 0.006, g)
	done()


## A steel rack with long guns upright in it, pistols on pegs over them, mesh doors that stand open.
func _pd_rifles() -> void:
	var c := _tone(Color(0.30, 0.32, 0.34), K.STEEL)
	box(0, _w, 0, _h, 0, 0.02, c, FRONT | BACK)
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, 0, _h, 0.0, _dp, c)
	box(0, _w, _h - 0.03, _h, 0, _dp, c)
	box(0.025, _w - 0.025, 0.0, 0.14, 0.02, _dp - 0.02, c, FRONT | TOP)
	box(0.025, _w - 0.025, 1.00, 1.05, 0.02, 0.13, BLACK, FRONT | TOP | BOTTOM)
	box(0.025, _w - 0.025, 1.36, 1.38, 0.02, _dp - 0.04, c, FRONT | TOP | BOTTOM)
	var n := int((_w - 0.08) / 0.105)
	for q in n:
		if rng.randf() < 0.24:
			continue                                    # somebody took it
		_long_gun(0.04 + (_w - 0.08) * (q + 0.5) / n, 0.145, 0.19, [0, 0, 1, 1, 2][rng.randi() % 5])
	detail(true)
	for q in int((_w - 0.1) / 0.22):
		if rng.randf() < 0.35:
			continue
		var x := 0.12 + q * 0.22
		thing("handgun")
		soft(x - 0.09, x + 0.09, 1.70, 1.735, 0.03, 0.055, 0.006, GUN_BLACK)
		soft(x + 0.035, x + 0.08, 1.60, 1.71, 0.03, 0.055, 0.008, GUN_BLACK)
		done()
	for q in int((_w - 0.1) / 0.16):
		if rng.randf() < 0.7:
			thing("ammo_9mm")
			soft(0.05 + q * 0.16, 0.18 + q * 0.16, 1.38, 1.46, 0.08, _dp - 0.10, 0.008, _tone(St.pick(rng, [Color(0.60, 0.20, 0.14), Color(0.20, 0.30, 0.50), Color(0.62, 0.52, 0.32)]), K.CARDBOARD))
			done()
	detail(false)
	for s: float in [-1.0, 1.0]:
		var x := 0.0 if s < 0.0 else _w
		inside(Transform3D(Basis(Vector3.UP, s * rng.randf_range(1.5, 1.7)), Vector3(x, 0, _dp)), func():
			var a := 0.0 if s < 0.0 else -_w * 0.5
			for f: Array in [[a, a + 0.03, 0.04, _h - 0.04], [a + _w * 0.5 - 0.03, a + _w * 0.5, 0.04, _h - 0.04], [a, a + _w * 0.5, 0.04, 0.08], [a, a + _w * 0.5, _h - 0.08, _h - 0.04], [a, a + _w * 0.5, 0.95, 0.99]]:
				box(f[0], f[1], f[2], f[3], -0.012, 0.012, c)
			detail(true)
			for q in range(1, 6):
				rod(Vector3(a + _w * 0.5 * q / 6.0, 0.05, 0), Vector3(a + _w * 0.5 * q / 6.0, _h - 0.05, 0), 0.004, c, 4)
			detail(false))


func _pd_ammoshelf() -> void:
	var c := _tone(Color(0.34, 0.36, 0.38), K.STEEL)
	for x: float in [0.0, _w - 0.03]:
		for z: float in [0.0, _dp - 0.03]:
			box(x, x + 0.03, 0, _h, z, z + 0.03, c, SIDES | TOP)
	for k in 5:
		var y := 0.08 + k * 0.42
		box(0, _w, y - 0.03, y, 0, _dp, c)
		if k == 4:
			break
		if k == 0:
			for q in int(_w / 0.19):                                  # cans
				var x := 0.05 + q * 0.19
				var g := _tone(Color(0.30, 0.34, 0.22), K.STEEL)
				thing("ammo_can")
				soft(x, x + 0.15, y, y + 0.19, 0.06, _dp - 0.06, 0.01, g)
				if rng.randf() < 0.5:
					soft(x, x + 0.15, y + 0.195, y + 0.37, 0.06, _dp - 0.06, 0.01, g)
				box(x + 0.02, x + 0.13, y + 0.06, y + 0.12, _dp - 0.06, _dp - 0.058, _tone(YELLOW, K.PAINT), FRONT)
				done()
			continue
		var x := 0.05
		while x < _w - 0.17:
			var wide := rng.randf_range(0.11, 0.17)
			var col := _tone(St.pick(rng, [Color(0.66, 0.16, 0.12), Color(0.18, 0.30, 0.54), Color(0.70, 0.60, 0.34), Color(0.18, 0.20, 0.22), Color(0.30, 0.46, 0.30)]), K.CARDBOARD)
			for q in rng.randi_range(0, 5):
				thing(["ammo_9mm", "ammo_45", "ammo_rifle", "ammo_shells"][q % 4])
				soft(x, x + wide - 0.01, y + q * 0.06, y + q * 0.06 + 0.056, 0.06, _dp - 0.05, 0.004, col)
				done()
			x += wide


## Shields, helmets on top, long sticks between.
func _pd_riot() -> void:
	var c := _tone(Color(0.34, 0.36, 0.38), K.STEEL)
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0, _h - 0.30, 0.0, _dp, c)
	box(0, _w, _h - 0.33, _h - 0.30, 0, _dp, c)
	box(0, _w, 0.10, 0.13, 0, _dp, c)
	var n := int((_w - 0.1) / 0.36)
	for q in n:
		var x := 0.06 + (_w - 0.12) * (q + 0.5) / n
		if rng.randf() < 0.85:
			thing("riot_shield")
			inside(Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(x, 0.14, _dp - 0.06)), func():
				soft(-0.17, 0.17, 0.0, 1.25, -0.03, 0.0, 0.014, _tone(Color(0.52, 0.62, 0.68), K.ENAMEL) if q % 3 else GUN_BLACK)
				box(-0.15, 0.15, 0.66, 0.80, 0.0, 0.003, GUN_BLACK, FRONT)
				box(-0.12, 0.12, 0.70, 0.76, 0.003, 0.005, PAPER, FRONT)
				box(-0.15, 0.15, 0.95, 1.05, 0.0, 0.003, MURKY, FRONT))
			done()
		if rng.randf() < 0.85:
			_helmet(Vector3(x, _h - 0.30, _dp * 0.5), SHELL)
	for q in 4:
		thing("baton")
		rod(Vector3(_w - 0.10, 0.14, 0.08 + q * 0.06), Vector3(_w - 0.12, 1.05, 0.08 + q * 0.06), 0.016, _tone(Color(0.40, 0.26, 0.16), K.OAK), 6)
		done()


func _helmet(p: Vector3, c: Color) -> void:
	thing("riot_helmet")
	turned(p.x, p.z, [Vector2(0.125, p.y), Vector2(0.135, p.y + 0.10), Vector2(0.115, p.y + 0.19), Vector2(0.06, p.y + 0.245), Vector2(0.0, p.y + 0.255)], 10, c, 1.0, 1.15)
	soft(p.x - 0.115, p.x + 0.115, p.y + 0.015, p.y + 0.15, p.z + 0.11, p.z + 0.165, 0.02, CLEAR)
	done()


## Bulletproof ones on wide hangers.
func _pd_vests() -> void:
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, 0.0, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.018, DARK_STEEL, 7)
		box(x - 0.02, x + 0.02, 0.0, 0.04, 0.02, _dp - 0.02, DARK_STEEL)
	rod(Vector3(0.03, _h - 0.02, _dp * 0.5), Vector3(_w - 0.03, _h - 0.02, _dp * 0.5), 0.016, DARK_STEEL, 6)
	box(0.03, _w - 0.03, 0.22, 0.24, 0.05, _dp - 0.05, DARK_STEEL)
	var n := int((_w - 0.1) / 0.16)
	for q in n:
		if rng.randf() < 0.2:
			continue
		var x := 0.08 + (_w - 0.16) * (q + 0.5) / n
		var c := KEVLAR if q % 4 else HIVIS
		thing("bulletproof_vest")
		soft(x - 0.055, x + 0.055, _h - 0.62, _h - 0.10, 0.04, _dp - 0.04, 0.04, c)
		detail(true)
		for y: float in [_h - 0.54, _h - 0.42]:
			soft(x + 0.05, x + 0.085, y, y + 0.09, 0.10, 0.22, 0.01, c.darkened(0.2))
			soft(x + 0.05, x + 0.085, y, y + 0.09, 0.27, 0.40, 0.01, c.darkened(0.2))
		detail(false)
		done()
	for q in 3:
		if rng.randf() < 0.8:
			_helmet(Vector3(_w * (q + 0.5) / 3.0, 0.24, _dp * 0.45), SHELL)


func _pd_radios() -> void:
	soft(0, _w, 0.0, 0.03, 0, _dp, 0.008, BARE)
	for x: float in [0.02, _w - 0.03]:
		box(x, x + 0.01, -0.14, 0.0, 0, _dp * 0.8, BARE, LEFT | RIGHT)
	soft(0.03, _w - 0.03, 0.03, 0.12, 0.04, _dp - 0.04, 0.012, BLACK)
	var n := int((_w - 0.08) / 0.10)
	for q in n:
		var x := 0.05 + (_w - 0.10) * (q + 0.5) / n
		var gone := rng.randf() < 0.3
		detail(true)
		_ball(Vector3(x, 0.06, _dp - 0.038), 0.007, GREEN if not gone else ALARM)
		detail(false)
		if gone:
			continue
		thing("police_radio")
		soft(x - 0.03, x + 0.03, 0.10, 0.27, 0.08, 0.13, 0.008, GUN_BLACK)
		rod(Vector3(x - 0.018, 0.27, 0.105), Vector3(x - 0.018, 0.44, 0.105), 0.007, BLACK, 5)
		done()


func _pd_gearlocker() -> void:
	var c := Color(0.62, 0.10, 0.08, K.STEEL / 255.0)
	var n := maxi(3, roundi(_w / 0.6))
	box(0, _w, 0, _h, 0, 0.012, c, FRONT | BACK)
	box(0, _w, _h - 0.36, _h - 0.34, 0, _dp, c)
	box(0, _w, 0.08, 0.10, 0, _dp, c)
	for q in n + 1:
		var x := clampf(_w * q / n, 0.012, _w - 0.012)
		box(x - 0.012, x + 0.012, 0, _h, 0, _dp, c)
	for q in n:
		var x := _w * (q + 0.5) / n
		if rng.randf() < 0.15:
			continue
		# The coat, pants over the boots, the helmet on top.
		thing("fire_coat")
		soft(x - 0.19, x + 0.19, 0.78, 1.52, 0.08, 0.30, 0.05, BUNKER_TAN)
		for y: float in [0.86, 1.18]:
			soft(x - 0.195, x + 0.195, y, y + 0.06, 0.075, 0.306, 0.02, HIVIS)
		done()
		thing("fire_boots")
		for s: float in [-0.09, 0.09]:
			soft(x + s - 0.065, x + s + 0.065, 0.10, 0.42, 0.16, 0.32, 0.03, BLACK)
			soft(x + s - 0.065, x + s + 0.065, 0.10, 0.19, 0.18, 0.44, 0.03, BLACK)
			soft(x + s - 0.085, x + s + 0.085, 0.36, 0.56, 0.12, 0.36, 0.04, BUNKER_TAN)
		done()
		var hat := YELLOW if q % 3 else RED
		thing("fire_helmet")
		turned(x, _dp * 0.5, [Vector2(0.19, _h - 0.34), Vector2(0.18, _h - 0.31), Vector2(0.125, _h - 0.29), Vector2(0.11, _h - 0.18), Vector2(0.0, _h - 0.13)], 10, hat, 0.95, 1.2)
		done()


# ------------------------------------------------------------------ evidence

func _pd_evshelf() -> void:
	var c := _tone(Color(0.40, 0.44, 0.50), K.STEEL)
	for x: float in [0.0, _w - 0.035]:
		for z: float in [0.0, _dp - 0.035]:
			box(x, x + 0.035, 0, _h, z, z + 0.035, c, SIDES | TOP)
	for k in 5:
		var y := 0.10 + k * 0.47
		box(0, _w, y - 0.035, y, 0, _dp, c)
		if k == 4:
			break
		var x := 0.045
		while x < _w - 0.30:
			var wide := minf(rng.randf_range(0.34, 0.44), _w - 0.045 - x)
			var roll := rng.randf()
			if roll < 0.62:
				var z := _dp - rng.randf_range(0.03, 0.09)
				var carton := _tone(Color(0.72, 0.58, 0.40), K.CARDBOARD)
				thing("evidence_box")
				box(x, x + wide - 0.02, y, y + 0.30, 0.04, z, carton, SIDES | TOP)
				# One of the nine boxes of the picture.
				var u := rng.randi() % 3
				var v := rng.randi() % 3
				var s := shift
				shift = Vector2.ZERO
				quad(Vector3(x, y, z + 0.002), Vector3(x + wide - 0.02, y, z + 0.002), Vector3(x + wide - 0.02, y + 0.30, z + 0.002), Vector3(x, y + 0.30, z + 0.002), Vector3.BACK, _pic("PD_BOXES"),
					Vector2(u / 3.0 + 0.012, v / 3.0 + 0.03), Vector2((u + 1) / 3.0 - 0.004, v / 3.0 + 0.03), Vector2((u + 1) / 3.0 - 0.004, (v + 1) / 3.0 - 0.02), Vector2(u / 3.0 + 0.012, (v + 1) / 3.0 - 0.02))
				shift = s
				done()
			elif roll < 0.76:
				_tagged(x, y, wide)
			x += wide


## Something too big for a box, with a tag on it.
func _tagged(x: float, y: float, wide: float) -> void:
	thing("evidence_item")
	match rng.randi() % 4:
		0: soft(x + 0.03, x + wide - 0.06, y, y + 0.26, 0.10, _dp - 0.12, 0.05, _tone(Color(0.20, 0.24, 0.22), K.CLOTH))            # a bag of who knows what
		1:
			for q in 2:
				_ball(Vector3(x + 0.10 + q * 0.15, y + 0.085, _dp * 0.55), 0.08, _tone(St.pick(rng, TOYS), K.PLASTIC))
		2: soft(x + 0.02, x + wide - 0.05, y, y + 0.22, 0.14, _dp - 0.12, 0.01, BLACK)                                              # somebody's stereo
		_:
			rod(Vector3(x + 0.05, y + 0.03, 0.12), Vector3(x + wide - 0.08, y + 0.03, _dp - 0.12), 0.028, _tone(Color(0.70, 0.52, 0.32), K.MAPLE), 7)      # a bat
	detail(true)
	box(x + wide * 0.4, x + wide * 0.4 + 0.07, y + 0.02, y + 0.12, _dp - 0.05, _dp - 0.048, _tone(Color(0.92, 0.80, 0.44), K.PAINT), FRONT)
	detail(false)
	done()


## They shoot into the water, and pick the bullet out of it.
func _pd_watertank() -> void:
	soft(0, _w, 0.12, _h - 0.10, 0, _dp, 0.02, BARE)
	for x: float in [0.15, _w * 0.5, _w - 0.15]:
		box(x - 0.05, x + 0.05, 0.0, 0.12, 0.05, _dp - 0.05, DARK_STEEL, SIDES)
	flat(0.05, _w - 0.05, 0.05, _dp - 0.05, _h - 0.095, WATER)
	for q in 3:
		if q == 1:
			continue
		var a := 0.06 + (_w - 0.12) * q / 3.0
		inside(Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(a, _h - 0.09, 0.02)), func(): soft(0.0, (_w - 0.12) / 3.0 - 0.02, 0.0, 0.03, 0.0, _dp - 0.04, 0.01, BARE))
	rod(Vector3(0.0, _h - 0.25, _dp * 0.5), Vector3(-0.22, _h - 0.14, _dp * 0.5), 0.06, BLACK, 9)
	detail(true)
	print_front(_w * 0.5 - 0.17, _w * 0.5 + 0.17, 0.42, 0.76, _dp + 0.002, _pic("PD_SIGNS"))
	detail(false)


# ------------------------------------------------------------------ desks

## Behind glass that stops bullets, with a hole to talk through and a tray for papers. (z = 0: who sits there.)
func _pd_front() -> void:
	var c := _enamel(K.ENAMEL)
	var wood := _tone(Color(0.52, 0.36, 0.22), K.OAK)
	box(0, _w, 0.0, _h - 0.04, _dp - 0.10, _dp - 0.04, wood, SIDES)
	box(0, _w, 0.0, 0.10, _dp - 0.04, _dp - 0.03, BLACK, FRONT)
	box(0.0, 0.03, 0.0, _h - 0.04, 0.0, _dp - 0.10, wood)
	box(_w - 0.03, _w, 0.0, _h - 0.04, 0.0, _dp - 0.10, wood)
	soft(0, _w, 0.74, 0.78, 0, _dp - 0.10, 0.01, _tone(Color(0.62, 0.60, 0.56), K.FORMICA))
	soft(-0.02, _w + 0.02, _h - 0.04, _h, _dp - 0.24, _dp, 0.012, _tone(Color(0.26, 0.27, 0.29), K.GRANITE))
	var n := maxi(2, roundi(_w / 1.05))
	for q in n + 1:
		var x := clampf(_w * q / n, 0.02, _w - 0.02)
		box(x - 0.02, x + 0.02, _h, 2.05, _dp - 0.14, _dp - 0.10, c, SIDES)
	box(0, _w, 2.01, 2.05, _dp - 0.14, _dp - 0.10, c)
	detail(true)
	for q in n:
		var x := _w * (q + 0.5) / n
		# Glass is only seen by what shines on it.
		for s: float in [-0.30, 0.10]:
			_flat(Vector3(x + s, _h + 0.02, _dp - 0.119), Vector3(x + s + 0.035, _h + 0.02, _dp - 0.119), Vector3(x + s + 0.235, 2.0, _dp - 0.119), Vector3(x + s + 0.20, 2.0, _dp - 0.119), Vector3.BACK, CLEAR)
		var ring := []
		for a in 13:
			ring.append(Vector3(x + cos(TAU * a / 12.0) * 0.07, 1.50 + sin(TAU * a / 12.0) * 0.07, _dp - 0.12))
		bar(ring, 0.009, BARE, 4)
		soft(x - 0.15, x + 0.15, _h - 0.005, _h + 0.012, _dp - 0.20, _dp - 0.02, 0.005, BARE)
	print_front(_w * 0.5 - 0.27, _w * 0.5 + 0.27, 0.32, 0.86, _dp - 0.038, _pic(_l.get("emblem", "PD_BADGE")))
	_keys_at(_w * 0.3, 0.78, 0.12)
	_phone_at(_w * 0.62, 0.78, 0.3)
	detail(false)
	_display(Vector3(_w * 0.3, 1.00, 0.36), 0.46, 0.30, "PD_CAD", 0.06, BLACK, PI)


## A desk with screens in a half circle round whoever takes the calls.
func _pd_console() -> void:
	var c := _enamel(K.PLASTIC)
	soft(0, _w, _h - 0.04, _h, 0.20, _dp, 0.012, _tone(Color(0.42, 0.42, 0.42), K.FORMICA))
	soft(0, _w, _h - 0.04, _h + 0.02, 0, 0.24, 0.012, BLACK)
	for x: float in [0.0, _w - 0.05]:
		soft(x, x + 0.05, 0.0, _h - 0.03, 0.08, _dp - 0.10, 0.01, c)
	box(0.05, _w - 0.05, 0.30, _h - 0.04, 0.06, 0.09, DEEP, FRONT | BACK)
	var pics := ["PD_CAD", "PD_MAP", "PD_CCTV", "HP_RECORD", "PD_CAD"]
	for q in 5:
		var t := (q - 2) / 2.0
		_display(Vector3(_w * 0.5 + t * (_w * 0.5 - 0.20), _h + 0.30 - absf(t) * 0.01, 0.22 + absf(t) * absf(t) * 0.24), _w * 0.205, 0.30, pics[(q + int(_l.get("theme", 0))) % 5], 0.06, BLACK, -t * 0.62)
	rod(Vector3(0.12, _h + 0.10, 0.12), Vector3(_w - 0.12, _h + 0.10, 0.12), 0.016, DARK_STEEL, 6)
	for x: float in [_w * 0.25, _w * 0.75]:
		rod(Vector3(x, _h, 0.12), Vector3(x, _h + 0.28, 0.12), 0.016, DARK_STEEL, 6)
	detail(true)
	_keys_at(_w * 0.5, _h, _dp - 0.22)
	_keys_at(_w * 0.26, _h, _dp - 0.30)
	_phone_at(_w * 0.80, _h, _dp - 0.28)
	bar([Vector3(_w * 0.62, _h, _dp - 0.34), Vector3(_w * 0.62, _h + 0.20, _dp - 0.34), Vector3(_w * 0.60, _h + 0.25, _dp - 0.20)], 0.006, BLACK, 5)          # the microphone
	_ball(Vector3(_w * 0.60, _h + 0.25, _dp - 0.18), 0.018, BLACK)
	turned(_w * 0.92, _dp - 0.22, [Vector2(0.036, _h), Vector2(0.042, _h + 0.12), Vector2(0.0, _h + 0.12)], 8, _tone(St.pick(rng, TOYS), K.PLASTIC))
	detail(false)


## Every door of the block on a sloping board, the cameras over it.
func _pd_control() -> void:
	var c := _enamel(K.STEEL)
	box(0.03, _w - 0.03, 0.0, _h - 0.05, 0.05, _dp - 0.34, c, SIDES)
	soft(0, _w, _h - 0.05, _h, 0.0, _dp, 0.012, _tone(Color(0.34, 0.35, 0.37), K.FORMICA))
	for x: float in [0.04, _w - 0.08]:
		box(x, x + 0.04, 0.0, _h - 0.05, _dp - 0.34, _dp - 0.06, c, SIDES)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(_w * 0.5, _h + 0.02, 0.62)), func():
		soft(-_w * 0.36, _w * 0.36, -0.03, 0.42, -0.03, 0.0, 0.01, DARK_STEEL)
		for q in 2:
			print_front(-_w * 0.35 + q * _w * 0.35, -_w * 0.35 + (q + 1) * _w * 0.35 - 0.01, 0.0, 0.40, 0.003, _pic("PD_DOORS")))
	var n := 4 if _w > 2.3 else 3
	for q in n:
		_display(Vector3(_w * (q + 0.5) / n, 1.42, 0.24), _w / n - 0.05, 0.42, "PD_CCTV", 0.14)
	for x: float in [0.10, _w - 0.10]:
		rod(Vector3(x, _h, 0.12), Vector3(x, 1.55, 0.12), 0.02, DARK_STEEL, 6)
	rod(Vector3(0.10, 1.42, 0.12), Vector3(_w - 0.10, 1.42, 0.12), 0.02, DARK_STEEL, 6)
	detail(true)
	_phone_at(0.18, _h, _dp - 0.20)
	soft(_w - 0.36, _w - 0.10, _h, _h + 0.03, _dp - 0.36, _dp - 0.06, 0.006, _tone(Color(0.14, 0.26, 0.50), K.PLASTIC))
	for q in 2:
		rod(Vector3(_w - 0.14 - q * 0.07, _h, 0.30), Vector3(_w - 0.14 - q * 0.07, _h + 0.16, 0.30), 0.020, BLACK, 6)
	detail(false)


func _pd_wallscreens() -> void:
	var n := maxi(2, roundi(_w / _h))
	var pics := ["PD_MAP", "PD_CCTV", "PD_CAD"]
	for q in n:
		var a := _w * q / n
		var b := _w * (q + 1) / n
		soft(a + 0.004, b - 0.004, 0, _h, 0, _dp - 0.005, 0.01, BLACK)
		print_front(a + 0.02, b - 0.02, 0.02, _h - 0.02, _dp, _pic(pics[(q + int(_l.get("theme", 0))) % 3]))


## The bench of a city's council: a microphone and a name for each.
func _pd_dais() -> void:
	var wood := _tone(Color(0.46, 0.30, 0.18), K.WALNUT)
	box(0, _w, 0.0, _h - 0.03, _dp - 0.08, _dp - 0.02, wood, SIDES)
	soft(-0.02, _w + 0.02, _h - 0.03, _h, _dp - 0.22, _dp, 0.012, wood.darkened(0.2))
	soft(0, _w, 0.72, 0.76, 0, _dp - 0.08, 0.01, _tone(Color(0.34, 0.33, 0.32), K.FORMICA))
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0.0, _h - 0.03, 0.0, _dp - 0.08, wood)
	var n := maxi(3, roundi(_w / 0.85))
	detail(true)
	for q in n:
		var x := _w * (q + 0.5) / n
		soft(x - _w / n * 0.42, x + _w / n * 0.42, 0.14, _h - 0.14, _dp - 0.02, _dp - 0.008, 0.005, wood.lightened(0.10))
		box(x - 0.14, x + 0.14, _h, _h + 0.06, _dp - 0.12, _dp - 0.10, _tone(Color(0.80, 0.64, 0.30), K.HAMMERED))
		bar([Vector3(x + 0.12, 0.76, 0.40), Vector3(x + 0.12, 1.02, 0.42), Vector3(x + 0.08, 1.10, 0.34)], 0.006, BLACK, 5)
		_ball(Vector3(x + 0.08, 1.10, 0.33), 0.017, BLACK)
		if rng.randf() < 0.6:
			box(x - 0.14, x + 0.07, 0.76, 0.77 + rng.randf() * 0.03, 0.20, 0.48, PAPER, TOP | SIDES)
	detail(false)


# ------------------------------------------------------------------ on the walls

## The badge as a round shield on the wall.
func _pd_emblem() -> void:
	var m := _w * 0.5
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(m, _h * 0.5, 0.0)), func():
		turned(0, 0, [Vector2(m, 0.0), Vector2(m, _dp - 0.012), Vector2(m * 0.94, _dp), Vector2(m * 0.90, _dp), Vector2(0.0, _dp)], 24, _tone(Color(0.44, 0.30, 0.18), K.WALNUT)))
	var s := shift
	shift = Vector2.ZERO
	var pic := _pic(_l.get("emblem", "PD_BADGE"))
	var r := m * 0.88
	for q in 24:
		var a := TAU * q / 24.0
		var b := TAU * (q + 1) / 24.0
		var c := Vector3(m, _h * 0.5, _dp + 0.003)
		quad(c, c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, c, Vector3.BACK, pic,
			Vector2(0.5, 0.5), Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5), Vector2(0.5 + cos(b) * 0.5, 0.5 + sin(b) * 0.5), Vector2(0.5, 0.5))
	shift = s


## On a pole with a gilded foot and a ball, the cloth falls in folds.
func _pd_flag() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(0.17, 0.0), Vector2(0.16, 0.04), Vector2(0.05, 0.08), Vector2(0.03, 0.14)], 12, GILDED)
	rod(Vector3(x, 0.1, z), Vector3(x, _h - 0.05, z), 0.014, _tone(Color(0.50, 0.32, 0.18), K.OAK), 7)
	_ball(Vector3(x, _h - 0.03, z), 0.035, GILDED)
	var pic := _pic(_d.which[0])
	var s := shift
	shift = Vector2.ZERO
	var n := 7
	for side: float in [1.0, -1.0]:
		for q in n:
			var a := float(q) / n
			var b := float(q + 1) / n
			var pa := Vector3(x + 0.01 + a * 0.30, 0, z + (0.055 if q % 2 else -0.03) * (0.3 + a) + side * 0.004)
			var pb := Vector3(x + 0.01 + b * 0.30, 0, z + (-0.03 if q % 2 else 0.055) * (0.3 + b) + side * 0.004)
			var top := _h - 0.12
			var nrm := (Vector3(pb.z - pa.z, 0, pa.x - pb.x) * -side).normalized()
			quad(pa + Vector3.UP * (top - 1.35 - a * 0.10), pb + Vector3.UP * (top - 1.35 - b * 0.10), pb + Vector3.UP * (top - b * 0.22), pa + Vector3.UP * (top - a * 0.22), nrm, pic,
				Vector2(0.0, 1.0 - a), Vector2(0.0, 1.0 - b), Vector2(1.0, 1.0 - b), Vector2(1.0, 1.0 - a))
	shift = s


## What a department is proud of: hats, badges, a trophy, an old revolver.
func _pd_history() -> void:
	var wood := _tone(Color(0.42, 0.28, 0.17), K.OAK)
	box(0, _w, 0.0, 0.62, 0, _dp, wood, SIDES)
	box(0, _w, 0.60, 0.64, 0, _dp, wood)
	box(0, _w, _h - 0.08, _h, 0, _dp, wood)
	box(0, _w, 0.64, _h - 0.08, 0, 0.015, _tone(Color(0.16, 0.20, 0.34), K.VELVET), FRONT | BACK)
	for x: float in [0.0, _w - 0.025]:
		for z: float in [0.0, _dp - 0.025]:
			box(x, x + 0.025, 0.64, _h - 0.08, z, z + 0.025, wood, SIDES)
	for y: float in [1.02, 1.42]:
		box(0.02, _w - 0.02, y, y + 0.012, 0.02, _dp - 0.03, GLASS)
	for k in 3:
		var y: float = [0.64, 1.032, 1.432][k]
		var n := int(_w / 0.36)
		for q in n:
			var x := _w * (q + 0.5) / n
			match (k + q + int(_l.get("theme", 0))) % 4:
				0:      # a cap
					turned(x, _dp * 0.5, [Vector2(0.10, y), Vector2(0.105, y + 0.05), Vector2(0.14, y + 0.09), Vector2(0.0, y + 0.11)], 10, _tone(Color(0.10, 0.13, 0.24), K.CLOTH), 1.0, 1.1)
					soft(x - 0.09, x + 0.09, y, y + 0.012, _dp * 0.5 + 0.08, _dp * 0.5 + 0.17, 0.005, BLACK)
				1:      # a cup
					turned(x, _dp * 0.5, [Vector2(0.05, y), Vector2(0.05, y + 0.05), Vector2(0.015, y + 0.07), Vector2(0.015, y + 0.12), Vector2(0.06, y + 0.17), Vector2(0.07, y + 0.26), Vector2(0.0, y + 0.18)], 9, GILDED)
				2: print_front(x - 0.12, x + 0.12, y + 0.04, y + 0.28, 0.03, _pic(_l.get("emblem", "PD_BADGE")))
				_:
					soft(x - 0.12, x + 0.12, y + 0.10, y + 0.13, 0.10, 0.13, 0.008, GUN_BLACK)
					soft(x + 0.05, x + 0.10, y + 0.01, y + 0.11, 0.10, 0.13, 0.010, _tone(Color(0.40, 0.24, 0.14), K.WALNUT))
	detail(true)
	print_front(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.10, 0.54, _dp + 0.002, _pic(_l.get("emblem", "PD_BADGE")))
	detail(false)


# ------------------------------------------------------------------ learning and lifting

func _pd_simscreen() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, BLACK)
	print_front(0.05, _w - 0.05, 0.05, _h - 0.05, _dp, _pic("PD_SIM"))


func _pd_mats() -> void:
	var nx := maxi(1, roundi(_w / 1.2))
	var nz := maxi(1, roundi(_dp / 1.2))
	for i in nx:
		for j in nz:
			soft(_w * i / nx + 0.004, _w * (i + 1) / nx - 0.004, 0.0, _h, _dp * j / nz + 0.004, _dp * (j + 1) / nz - 0.004, 0.012, FOAM_PAD if (i + j) % 2 else _tone(Color(0.20, 0.22, 0.25), K.LEATHER))


func _pd_dummy() -> void:
	var m := _w * 0.5
	turned(m, m, [Vector2(0.28, 0.0), Vector2(0.29, 0.22), Vector2(0.20, 0.32), Vector2(0.0, 0.33)], 12, BLACK)
	rod(Vector3(m, 0.3, m), Vector3(m, 0.95, m), 0.05, DARK_STEEL, 8)
	var c := _tone(Color(0.74, 0.52, 0.38), K.PLASTIC)
	turned(m, m, [Vector2(0.10, 0.90), Vector2(0.17, 0.98), Vector2(0.16, 1.16), Vector2(0.22, 1.40), Vector2(0.18, 1.48), Vector2(0.07, 1.52), Vector2(0.06, 1.56)], 10, c, 1.0, 0.66)
	_ball(Vector3(m, 1.65, m), 0.105, c)
	if rng.randf() < 0.5:
		turned(m, m, [Vector2(0.18, 1.0), Vector2(0.235, 1.40), Vector2(0.20, 1.46)], 10, _tone(Color(0.24, 0.36, 0.60), K.CLOTH), 1.02, 0.70)


func _pd_powerrack() -> void:
	var c := _enamel(K.STEEL)
	var x0 := 0.42
	var x1 := _w - 0.42
	for x: float in [x0, x1]:
		for z: float in [0.12, _dp - 0.32]:
			box(x - 0.03, x + 0.03, 0.0, _h, z - 0.03, z + 0.03, c, SIDES | TOP)
		for y: float in [0.0, _h - 0.06]:
			box(x - 0.03, x + 0.03, y, y + 0.06, 0.12, _dp - 0.02 if y < 0.1 else _dp - 0.32, c)
	for z: float in [0.12, _dp - 0.32]:
		box(x0, x1, _h - 0.06, _h, z - 0.03, z + 0.03, c)
	var z := _dp - 0.24
	rod(Vector3(0.0, 1.35, z), Vector3(_w, 1.35, z), 0.014, BARE, 7)
	for s: float in [-1.0, 1.0]:
		for q in rng.randi_range(1, 3):
			var x := _w * 0.5 + s * (_w * 0.5 - 0.30 + q * 0.055)
			rod(Vector3(x - 0.02, 1.35, z), Vector3(x + 0.02, 1.35, z), 0.225 if q < 3 else 0.15, BLACK, 14)
	for x: float in [x0, x1]:
		box(x - 0.02, x + 0.02, 1.28, 1.34, z - 0.06, z + 0.06, DARK_STEEL)


func _pd_dumbbells() -> void:
	var c := DARK_STEEL
	for x: float in [0.05, _w - 0.05]:
		box(x - 0.03, x + 0.03, 0.0, _h, 0.06, 0.12, c, SIDES | TOP)
		box(x - 0.03, x + 0.03, 0.0, 0.05, 0.0, _dp, c)
	for k in 2:
		var y := 0.30 + k * 0.42
		inside(Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, y, 0.08)), func():
			box(0, _w, -0.02, 0.0, 0.0, 0.36, c)
			var n := int((_w - 0.1) / 0.20)
			for q in n:
				var x := 0.05 + (_w - 0.1) * (q + 0.5) / n
				if rng.randf() < 0.12:
					continue
				var r := lerpf(0.045, 0.085, float(q) / n) * (1.0 if k == 0 else 0.85)
				for z: float in [0.06, 0.24]:
					rod(Vector3(x, r, z), Vector3(x, r, z + 0.07), r, BLACK, 6)
				rod(Vector3(x, r, 0.12), Vector3(x, r, 0.25), 0.014, BARE, 6))


func _pd_hoop() -> void:
	box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.25, 0.85, 0, 0.16, DARK_STEEL)
	soft(0, _w, 0.14, _h, 0.16, 0.20, 0.01, WHITE)
	detail(true)
	for r: Array in [[0.0, _w, 0.14, 0.18], [0.0, _w, _h - 0.04, _h], [0.0, 0.04, 0.14, _h], [_w - 0.04, _w, 0.14, _h], [_w * 0.5 - 0.30, _w * 0.5 + 0.30, 0.30, 0.34], [_w * 0.5 - 0.30, _w * 0.5 + 0.30, 0.71, 0.75],
			[_w * 0.5 - 0.30, _w * 0.5 - 0.26, 0.30, 0.75], [_w * 0.5 + 0.26, _w * 0.5 + 0.30, 0.30, 0.75]]:
		front(r[0], r[1], r[2], r[3], 0.202, Color(0.80, 0.16, 0.08, K.ENAMEL / 255.0))
	detail(false)
	var ring := []
	for a in 15:
		ring.append(Vector3(_w * 0.5 + cos(TAU * a / 14.0) * 0.23, 0.29, 0.20 + 0.15 + 0.23 + sin(TAU * a / 14.0) * 0.23))
	bar(ring, 0.012, Color(0.88, 0.30, 0.06, K.ENAMEL / 255.0), 5)
	rod(Vector3(_w * 0.5, 0.29, 0.19), Vector3(_w * 0.5, 0.29, 0.36), 0.03, Color(0.88, 0.30, 0.06, K.ENAMEL / 255.0), 5)
	detail(true)
	for q in 10:
		var a := TAU * q / 10.0
		var b := a + 0.32
		for s: float in [a, b]:
			var e := b if s == a else a
			rod(Vector3(_w * 0.5 + cos(s) * 0.23, 0.29, 0.58 + sin(s) * 0.23), Vector3(_w * 0.5 + cos(e) * 0.14, -0.10, 0.58 + sin(e) * 0.14), 0.005, PAPER, 3)
	detail(false)


func _pd_bleachers() -> void:
	for k in 4:
		var y := 0.36 + k * 0.31
		var z := _dp - 0.30 - k * 0.46
		soft(0, _w, y - 0.04, y, z, z + 0.28, 0.01, BARE)
		if k > 0:
			box(0, _w, y - 0.33, y - 0.31, z + 0.24, z + 0.46, BARE, FRONT | TOP | BOTTOM)
		bump(0, _w, y - 0.31 if k > 0 else 0.0, y, z, z + 0.30)
	var n := maxi(2, roundi(_w / 1.7))
	for q in n + 1:
		var x := clampf(_w * q / n, 0.03, _w - 0.03)
		post(Vector3(x, 0, _dp - 0.14), Vector2(0.02, 0.02), Vector3(x, 1.26, 0.06), Vector2(0.02, 0.02), DARK_STEEL)
		rod(Vector3(x, 0, 0.06), Vector3(x, 1.26, 0.06), 0.022, DARK_STEEL, 5)
		rod(Vector3(x, 0.02, 0.06), Vector3(x, 0.02, _dp - 0.1), 0.02, DARK_STEEL, 5)


# ------------------------------------------------------------------ visitors

## One of a row: glass to the other side, where nobody comes any more, a phone, a stool.
func _pd_visitbooth() -> void:
	var c := _enamel(K.STEEL)
	box(0, _w, 0, 0.80, 0, 0.05, c, FRONT | BACK)
	box(0, _w, 1.62, _h, 0, 0.05, c, FRONT | TOP | BACK | BOTTOM)
	front(0.03, _w - 0.03, 0.80, 1.62, 0.02, MURKY)
	detail(true)
	for q in 2:
		var x := _w * (0.30 + 0.26 * q)
		_flat(Vector3(x, 0.82, 0.024), Vector3(x + 0.05, 0.82, 0.024), Vector3(x + 0.25, 1.60, 0.024), Vector3(x + 0.20, 1.60, 0.024), Vector3.BACK, Color(0.17, 0.21, 0.23, K.ENAMEL / 255.0))
	# A hand that was pressed against it.
	if rng.randf() < 0.35:
		for q in 5:
			rod(Vector3(_w * 0.42 + q * 0.018, 1.16, 0.026), Vector3(_w * 0.42 + (q - 2) * 0.012 + q * 0.018, 1.25 - absf(q - 2) * 0.012, 0.026), 0.007, Color(0.40, 0.08, 0.07, K.PAINT / 255.0), 4)
		box(_w * 0.42 - 0.008, _w * 0.42 + 0.08, 1.09, 1.17, 0.024, 0.027, Color(0.40, 0.08, 0.07, K.PAINT / 255.0), FRONT)
	detail(false)
	soft(0.02, _w - 0.02, 0.76, 0.80, 0.03, 0.40, 0.01, BARE)
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, 0.55, _h - 0.1, 0.0, 0.62, c)
		bump(x, x + 0.025, 0.0, _h - 0.1, 0.0, 0.62)
	_handset(_w - 0.14, 1.02, 0.03)
	_bolted(_w * 0.5, 0.74, 0.44, 0.035)
	turned(_w * 0.5, 0.74, [Vector2(0.0, 0.42), Vector2(0.15, 0.425), Vector2(0.16, 0.445), Vector2(0.0, 0.46)], 10, BARE)
	bump(0, _w, 0, 0.80, 0, 0.40)
	bump(0, _w, 0.80, _h, 0, 0.05)
	bump(_w * 0.5 - 0.14, _w * 0.5 + 0.14, 0, 0.45, 0.60, 0.88)


func _pd_detector() -> void:
	var c := _tone(Color(0.58, 0.60, 0.62), K.PLASTIC)
	for x: float in [0.0, _w - 0.12]:
		soft(x, x + 0.12, 0.0, 2.10, 0.0, _dp, 0.02, c)
		bump(x, x + 0.12, 0.0, 2.10, 0.0, _dp)
		detail(true)
		for q in 6:
			box(x + 0.045, x + 0.075, 0.30 + q * 0.28, 0.44 + q * 0.28, _dp, _dp + 0.003, ALARM if q == 2 else GREEN, FRONT)
		detail(false)
	soft(0, _w, 2.02, _h, 0.0, _dp, 0.02, DEEP)
	print_front(_w * 0.5 - 0.18, _w * 0.5 + 0.18, 2.05, _h - 0.03, _dp + 0.002, _pic("HP_PUMP"))
	shade(0, 0.12, 0, _dp)
	shade(_w - 0.12, _w, 0, _dp)


func _pd_belt() -> void:
	var a := _w * 0.32
	var b := _w * 0.68
	soft(a, b, 0.10, _h, 0, _dp, 0.02, _tone(Color(0.72, 0.74, 0.76), K.ENAMEL))
	box(0, _w, 0.62, 0.68, 0.12, _dp - 0.12, BLACK)
	for x: float in [0.08, a - 0.05, b + 0.05, _w - 0.08]:
		box(x - 0.02, x + 0.02, 0.0, 0.62, 0.14, _dp - 0.14, DARK_STEEL, SIDES)
	for x: float in [a, b]:
		var s := -1.0 if x == a else 1.0
		box(minf(x, x + s * 0.004), maxf(x, x + s * 0.004), 0.68, 1.08, 0.16, _dp - 0.16, DEEP, LEFT if s < 0.0 else RIGHT)
	_display(Vector3(lerpf(a, b, 0.5), _h + 0.20, _dp * 0.6), 0.48, 0.34, "HP_CHEST" if rng.randf() < 0.3 else "PD_CCTV", 0.0)
	rod(Vector3(lerpf(a, b, 0.5), _h - 0.02, _dp * 0.5), Vector3(lerpf(a, b, 0.5), _h + 0.1, _dp * 0.5), 0.03, DARK_STEEL, 6)
	detail(true)
	soft(b + 0.10, b + 0.46, 0.68, 0.78, 0.20, _dp - 0.20, 0.02, _tone(Color(0.50, 0.52, 0.54), K.PLASTIC))
	soft(0.12, 0.44, 0.68, 0.92, 0.22, _dp - 0.24, 0.06, _tone(Color(0.46, 0.26, 0.16), K.LEATHER))
	print_front(a + 0.06, a + 0.34, 0.20, 0.48, _dp + 0.002, _pic("PD_SIGNS"))
	detail(false)


# ------------------------------------------------------------------ work

## What prisoners in Michigan really make.
func _pd_press() -> void:
	var c := Color(0.20, 0.36, 0.28, K.STEEL / 255.0)
	soft(0.05, _w - 0.05, 0.0, 0.78, 0.10, _dp - 0.10, 0.03, c)
	for x: float in [0.10, _w - 0.28]:
		soft(x, x + 0.18, 0.70, _h - 0.30, 0.24, _dp - 0.40, 0.03, c)
	soft(0.05, _w - 0.05, _h - 0.52, _h - 0.06, 0.16, _dp - 0.30, 0.04, c)
	soft(_w * 0.5 - 0.26, _w * 0.5 + 0.26, 1.10, 1.24, 0.34, _dp - 0.36, 0.02, BARE)
	for s: float in [-0.14, 0.14]:
		rod(Vector3(_w * 0.5 + s, 1.24, _dp * 0.42), Vector3(_w * 0.5 + s, _h - 0.50, _dp * 0.42), 0.045, BARE, 9)
	soft(_w * 0.5 - 0.34, _w * 0.5 + 0.34, 0.78, 0.86, 0.30, _dp - 0.12, 0.012, DARK_STEEL)
	rod(Vector3(_w - 0.02, 1.30, 0.40), Vector3(_w + 0.02, 1.30, 0.40), 0.36, c.darkened(0.2), 18)
	var s := shift
	shift = Vector2.ZERO
	quad(Vector3(_w * 0.5 - 0.16, 0.865, _dp - 0.34), Vector3(_w * 0.5 + 0.16, 0.865, _dp - 0.34), Vector3(_w * 0.5 + 0.16, 0.865, _dp - 0.50), Vector3(_w * 0.5 - 0.16, 0.865, _dp - 0.50), Vector3.UP, _pic("PD_PLATES"), Vector2(0.01, 0.76), Vector2(0.49, 0.76), Vector2(0.49, 0.99), Vector2(0.01, 0.99))
	shift = s
	detail(true)
	for q in 2:
		turned(_w * 0.5 - 0.42 + q * 0.84, _dp - 0.14, [Vector2(0.05, 0.86), Vector2(0.04, 0.92), Vector2(0.0, 0.93)], 9, GREEN if q else ALARM)
	box(0.16, _w - 0.16, _h - 0.40, _h - 0.20, _dp - 0.30, _dp - 0.297, YELLOW, FRONT)
	detail(false)


## On a pallet, what the press made.
func _pd_plates() -> void:
	box(0, _w, 0.0, 0.12, 0, _dp, Color(0.62, 0.48, 0.32, K.PINE / 255.0))
	var n := 3
	for i in n:
		for j in 2:
			var x := 0.03 + (_w - 0.06) * i / n
			var z := 0.04 + (_dp - 0.08) * j / 2.0
			var h := rng.randf_range(0.5, 1.0) * (_h - 0.14)
			box(x, x + (_w - 0.06) / n - 0.03, 0.12, 0.12 + h, z, z + 0.17, _tone(Color(0.70, 0.72, 0.74), K.PAPER_EDGES), SIDES)
			var s := shift
			shift = Vector2.ZERO
			var u := rng.randi() % 2
			var v := rng.randi() % 4
			quad(Vector3(x, 0.121 + h, z + 0.17), Vector3(x + (_w - 0.06) / n - 0.03, 0.121 + h, z + 0.17), Vector3(x + (_w - 0.06) / n - 0.03, 0.121 + h, z), Vector3(x, 0.121 + h, z), Vector3.UP, _pic("PD_PLATES"),
				Vector2(u * 0.5 + 0.01, v * 0.25 + 0.01), Vector2(u * 0.5 + 0.49, v * 0.25 + 0.01), Vector2(u * 0.5 + 0.49, v * 0.25 + 0.24), Vector2(u * 0.5 + 0.01, v * 0.25 + 0.24))
			shift = s


func _pd_sewing() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.012, _tone(Color(0.70, 0.66, 0.56), K.FORMICA))
	for x: float in [0.08, _w - 0.08]:
		box(x - 0.025, x + 0.025, 0.0, _h - 0.04, 0.10, 0.16, DARK_STEEL, SIDES)
		box(x - 0.025, x + 0.025, 0.0, 0.05, 0.02, _dp - 0.02, DARK_STEEL)
	soft(0.30, 0.78, _h, _h + 0.05, 0.18, 0.36, 0.012, _tone(Color(0.80, 0.82, 0.78), K.ENAMEL))
	soft(0.66, 0.78, _h + 0.04, _h + 0.30, 0.20, 0.34, 0.02, _tone(Color(0.80, 0.82, 0.78), K.ENAMEL))
	soft(0.30, 0.78, _h + 0.22, _h + 0.33, 0.21, 0.33, 0.03, _tone(Color(0.80, 0.82, 0.78), K.ENAMEL))
	rod(Vector3(0.35, _h + 0.06, 0.27), Vector3(0.35, _h + 0.24, 0.27), 0.012, BARE, 6)
	rod(Vector3(0.80, _h + 0.26, 0.27), Vector3(0.83, _h + 0.26, 0.27), 0.07, BLACK, 10)
	soft(0.40, 0.70, 0.24, 0.42, 0.12, 0.34, 0.02, DARK_STEEL)
	soft(0.05, 0.55, _h, _h + 0.035, 0.30, _dp + 0.02, 0.015, PRISON)
	soft(0.08, 0.40, _h - 0.42, _h - 0.02, _dp - 0.01, _dp + 0.03, 0.015, PRISON)
	detail(true)
	for q in 3:
		turned(0.95 + q * 0.08, 0.14, [Vector2(0.03, _h), Vector2(0.018, _h + 0.10), Vector2(0.0, _h + 0.10)], 7, _tone(St.pick(rng, TOYS), K.CLOTH))
	detail(false)


func _pd_foldtable() -> void:
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.012, BARE)
	for p: Vector2 in _corners(0.06):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h - 0.03, p.y), 0.022, BARE, 6)
	box(0.06, _w - 0.06, 0.24, 0.26, 0.06, _dp - 0.06, BARE)
	var n := int(_w / 0.36)
	for q in n:
		for j in 2:
			if rng.randf() < 0.25:
				continue
			var x := 0.06 + (_w - 0.12) * (q + 0.5) / n
			var z := _dp * (0.27 + 0.46 * j)
			var c := PRISON if rng.randf() < 0.6 else _tone(St.pick(rng, [Color(0.22, 0.30, 0.44), Color(0.84, 0.83, 0.78)]), K.CLOTH)
			for k in rng.randi_range(1, 6):
				soft(x - 0.14, x + 0.14 - rng.randf() * 0.02, _h + k * 0.042 - 0.042, _h + k * 0.042, z - 0.15, z + 0.15, 0.015, c)
	for q in 2:
		soft(0.2 + q * 0.8, 0.8 + q * 0.8, 0.26, 0.52, 0.12, _dp - 0.12, 0.08, PRISON if q else _tone(Color(0.80, 0.80, 0.76), K.CLOTH))


func _pd_dentchair() -> void:
	var c := _hue(K.LEATHER)
	var x := 0.42
	soft(x - 0.24, x + 0.24, 0.0, 0.10, 0.60, 1.20, 0.03, IVORY)
	soft(x - 0.10, x + 0.10, 0.08, 0.42, 0.75, 1.00, 0.03, IVORY)
	soft(x - 0.27, x + 0.27, 0.42, 0.54, 0.62, 1.12, 0.05, c)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(x, 0.50, 0.66)), func():
		soft(-0.25, 0.25, -0.05, 0.06, -0.72, 0.04, 0.05, c)
		soft(-0.12, 0.12, 0.0, 0.10, -0.92, -0.70, 0.04, c))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(x, 0.48, 1.10)), func(): soft(-0.24, 0.24, -0.05, 0.05, -0.02, 0.62, 0.05, c))
	for s: float in [-0.30, 0.30]:
		soft(x + s - 0.03, x + s + 0.03, 0.66, 0.71, 0.56, 0.96, 0.02, IVORY)
	# The lamp, the tray with its drills.
	bar([Vector3(0.94, 0.0, 0.70), Vector3(0.94, 1.32, 0.70), Vector3(0.60, 1.38, 0.62)], 0.024, IVORY, 7)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.56, 1.30, 0.62)), func():
		soft(-0.16, 0.16, -0.05, 0.04, -0.09, 0.09, 0.03, IVORY)
		box(-0.12, 0.12, -0.052, -0.05, -0.06, 0.06, LIT, BOTTOM))
	soft(0.74, 1.08, 0.86, 0.90, 0.80, 1.16, 0.012, IVORY)
	rod(Vector3(0.94, 0.86, 0.70), Vector3(0.92, 0.86, 0.90), 0.02, IVORY, 6)
	detail(true)
	print_top(0.77, 1.05, 0.83, 1.13, 0.902, _pic("HP_TOOLS"))
	for q in 4:
		_cable(Vector3(0.78 + q * 0.07, 0.88, 1.16), Vector3(0.80 + q * 0.06, 0.50, 0.80), 0.18, 0.006, GREY)
	turned(0.16, 0.56, [Vector2(0.10, 0.70), Vector2(0.11, 0.76), Vector2(0.06, 0.73), Vector2(0.0, 0.72)], 9, WHITE)
	detail(false)


func _pd_barricades() -> void:
	for q in 3:
		var z := 0.06 + q * (_dp - 0.16) / 2.0
		for x: float in [0.10, _w - 0.10]:
			post(Vector3(x, 0, z - 0.05), Vector2(0.02, 0.01), Vector3(x, _h, z), Vector2(0.02, 0.01), WHITE)
			post(Vector3(x, 0, z + 0.06), Vector2(0.02, 0.01), Vector3(x, _h, z), Vector2(0.02, 0.01), WHITE)
		for y: float in [_h - 0.24, _h - 0.56]:
			box(0, _w, y, y + 0.20, z - 0.012, z + 0.012, WHITE)
			var n := 6
			for k in n:
				if k % 2 == 0:
					var a := _w * k / n
					_flat(Vector3(a, y, z + 0.014), Vector3(a + _w / n, y, z + 0.014), Vector3(minf(a + _w / n + 0.08, _w), y + 0.20, z + 0.014), Vector3(a + 0.08, y + 0.20, z + 0.014), Vector3.BACK, _tone(Color(0.90, 0.38, 0.08), K.ENAMEL))
		_ball(Vector3(_w * 0.5, _h + 0.02, z), 0.05, YELLOW)


func _pd_kennel() -> void:
	var c := DARK_STEEL
	for p: Vector2 in _corners(0.02):
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h, p.y), 0.018, c, 6)
	for y: float in [0.05, _h - 0.02]:
		for x: float in [0.02, _w - 0.02]:
			rod(Vector3(x, y, 0.02), Vector3(x, y, _dp - 0.02), 0.014, c, 5)
		for z: float in [0.02, _dp - 0.02]:
			rod(Vector3(0.02, y, z), Vector3(_w - 0.02, y, z), 0.014, c, 5)
	detail(true)
	for q in range(1, 10):
		for z: float in [0.02, _dp - 0.02]:
			rod(Vector3(_w * q / 10.0, 0.05, z), Vector3(_w * q / 10.0, _h - 0.02, z), 0.006, c, 4)
	for q in range(1, 13):
		for x: float in [0.02, _w - 0.02]:
			rod(Vector3(x, 0.05, _dp * q / 13.0), Vector3(x, _h - 0.02, _dp * q / 13.0), 0.006, c, 4)
	detail(false)
	box(0, _w, _h - 0.02, _h, 0, _dp, _tone(Color(0.50, 0.52, 0.54), K.STEEL))
	soft(0.12, _w - 0.12, 0.0, 0.12, 0.10, _dp * 0.62, 0.05, _tone(Color(0.46, 0.34, 0.24), K.QUILT))
	for q in 2:
		turned(0.28 + q * 0.30, _dp - 0.26, [Vector2(0.11, 0.0), Vector2(0.10, 0.07), Vector2(0.07, 0.03), Vector2(0.0, 0.03)], 10, BARE)
	_ball(Vector3(_w - 0.26, 0.05, _dp - 0.40), 0.05, _tone(Color(0.70, 0.80, 0.20), K.CLOTH))
	detail(true)
	box(_w * 0.5 - 0.20, _w * 0.5 + 0.20, _h * 0.62, _h * 0.80, _dp, _dp + 0.006, _tone(Color(0.10, 0.16, 0.32), K.ENAMEL), FRONT)
	print_front(_w * 0.5 - 0.09, _w * 0.5 + 0.09, _h * 0.62, _h * 0.80, _dp + 0.008, _pic(_l.get("emblem", "PD_BADGE")))
	detail(false)
