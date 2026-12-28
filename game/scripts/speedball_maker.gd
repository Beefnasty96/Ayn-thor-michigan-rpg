class_name SpeedballMaker
extends WeijerMaker
## Builds the designs of FurnitureSpeedball, and AllMartMaker's in Speedball's colors: with `brand` 2 blue,
## navy and yellow come out as orange, near black and lemon, and every All-Mart sign as Speedball's.

const FLAME := Color(0.925, 0.36, 0.086, K.ENAMEL / 255.0)
const TAR := Color(0.133, 0.133, 0.157, K.ENAMEL / 255.0)
const LEMON := Color(0.99, 0.80, 0.19, K.ENAMEL / 255.0)
const FOAM := Color(0.96, 0.94, 0.90, K.ENAMEL / 255.0)
const FRESH := [Color(0.16, 0.50, 0.24), Color(0.80, 0.18, 0.16), Color(0.18, 0.36, 0.68), Color(0.94, 0.78, 0.20), Color(0.14, 0.14, 0.16), Color(0.72, 0.36, 0.62)]

const OURS := {K.AM_NAME_A: K.SB_NAME_A, K.AM_NAME_B: K.SB_NAME_B, K.AM_CART: K.SB_BALL, K.AM_DIGITS: K.SB_PRICE, K.AM_DEAL_A: K.SB_DEAL_A, K.AM_DEAL_B: K.SB_DEAL_B,
	K.AM_DEAL_C: K.SB_DEAL_C, K.AM_DEAL_D: K.SB_DEAL_D, K.AM_TILL: K.SB_TILL, K.AM_CARTON: K.SB_CARTON}
const PAINTS := [[AM_BLUE, FLAME], [AM_NAVY, TAR], [AM_SUN, LEMON], [RACK_BLUE, TAR], [WINE, FLAME]]

var _ours := {}                 ## colors looked up so far


func dye(col: Color) -> Color:
	if brand != Speedball.BRAND:
		return super(col)
	if _ours.has(col):
		return _ours[col]
	var out := col
	var layer := roundi(col.a * 255.0)
	if OURS.has(layer):
		out.a = OURS[layer] / 255.0
	else:
		for d: Array in PAINTS:
			var from: Color = d[0]
			var k := maxf(col.r, maxf(col.g, col.b)) / maxf(from.r, maxf(from.g, from.b))
			if absf(from.r * k - col.r) + absf(from.g * k - col.g) + absf(from.b * k - col.b) < 0.02 * k:
				out = Color(clampf(d[1].r * k, 0, 1), clampf(d[1].g * k, 0, 1), clampf(d[1].b * k, 0, 1), col.a)
				break
	_ours[col] = out
	return out


func make(design: Dictionary, size: Vector3, look: Dictionary, where: Transform3D, seed_: int) -> void:
	if not look.has("brand") and String(design.id).begins_with("s_"):
		look = look.duplicate()
		look["brand"] = Speedball.BRAND
	super(design, size, look, where, seed_)


func strip(x0: float, x1: float, y0: float, y1: float, z: float, skin: int, row: int) -> void:
	if brand == Speedball.BRAND and skin == K.AM_DEPT_G:           # "EMPLOYEES ONLY"
		skin = K.SB_DEPT_B
		row = 3
	super(x0, x1, y0, y1, z, skin, row)


# ------------------------------------------------------------------ the counter

## A cabinet with a worktop, as most things here stand on: orange front, dark foot.
func _bar(c := FOAM) -> void:
	box(0.0, _w, 0, 0.10, 0.02, _dp - 0.06, TAR, SIDES)
	box(0.0, _w, 0.10, _h - 0.04, 0, _dp - 0.03, c, SIDES)
	soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp, 0.012, Color(0.34, 0.34, 0.36, K.TERRAZZO / 255.0))
	var n := maxi(1, roundi(_w / 0.55))
	detail(true)
	for q in n:
		var x := _w * (q + 0.5) / n
		var half := _w / n * 0.5 - 0.02
		box(x - half, x + half, 0.14, _h - 0.09, _dp - 0.03, _dp - 0.018, c.darkened(0.06), FRONT | TOP)
		bar([Vector3(x + half - 0.05, _h - 0.28, _dp - 0.02), Vector3(x + half - 0.05, _h - 0.28, _dp + 0.01), Vector3(x + half - 0.05, _h - 0.14, _dp + 0.01), Vector3(x + half - 0.05, _h - 0.14, _dp - 0.02)], 0.007, St.CHROME, 4)
	detail(false)


## A box with a print on its front.
func _panel(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, skin: int, c := TAR) -> void:
	box(x0, x1, y0, y1, z0, z1, c)
	print_front(x0 + 0.01, x1 - 0.01, y0 + 0.01, y1 - 0.01, z1 + 0.002, print_of(skin))


func _sb_counter() -> void:
	box(0, _w, 0, 0.10, 0.05, _dp - 0.05, TAR, SIDES)
	box(0, _w, 0.10, _h - 0.05, 0.03, _dp - 0.03, FLAME, SIDES)
	box(0, _w, 0.62, 0.70, _dp - 0.03, _dp - 0.024, LEMON, FRONT)
	box(0, _w, 0.56, 0.60, _dp - 0.03, _dp - 0.024, FOAM, FRONT)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, Color(0.34, 0.34, 0.36, K.TERRAZZO / 255.0))
	# Shelves on the side of the clerk.
	detail(true)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w, 0, _dp)), func():
		front(0.05, _w - 0.05, 0.16, 0.50, _dp - 0.028, BLACK)
		front(0.05, _w - 0.05, 0.54, 0.90, _dp - 0.028, BLACK)
		row_of(0.10, _w - 0.10, 0.56, 0.80, _dp - 0.026, K.G_MEDS))
	detail(false)
	match String(_opt("top", "till")):
		"till":
			var x := _w * 0.42
			# The till looks at the clerk, a small display at you.
			inside(Transform3D(Basis(Vector3.UP, PI), Vector3(x, _h, 0.22)), func():
				soft(-0.20, 0.20, 0.0, 0.10, -0.20, 0.18, 0.015, BLACK)
				box(-0.03, 0.03, 0.10, 0.20, -0.02, 0.02, BLACK, SIDES)
				_panel(-0.19, 0.19, 0.16, 0.42, -0.03, 0.01, K.AM_TILL, BLACK))
			box(x - 0.07, x + 0.07, _h, _h + 0.13, 0.42, 0.46, BLACK)
			front(x - 0.06, x + 0.06, _h + 0.04, _h + 0.12, 0.461, SCREEN)
			# A card reader that has given up, a cup of pens, a tray of pennies.
			soft(x + 0.28, x + 0.38, _h, _h + 0.06, 0.40, 0.58, 0.012, DARK_STEEL)
			detail(true)
			turned(x + 0.52, 0.48, [Vector2(0.05, _h), Vector2(0.055, _h + 0.02), Vector2(0.0, _h + 0.012)], 9, Color(0.62, 0.36, 0.20, K.HAMMERED / 255.0))
			detail(false)
			print_front(_w - 0.42, _w - 0.10, 0.14, 0.50, _dp - 0.026, print_of(K.SB_BALL))
		"scratch":
			box(0.05, _w - 0.05, _h, _h + 0.02, 0.24, 0.62, BLACK)
			quad(Vector3(0.06, _h + 0.02, 0.61), Vector3(_w - 0.06, _h + 0.02, 0.61), Vector3(_w - 0.06, _h + 0.38, 0.40), Vector3(0.06, _h + 0.38, 0.40), Vector3(0, 0.5, 0.86), print_of(K.SB_SCRATCH),
				-shift, Vector2(2, 0) - shift, Vector2(2, 1) - shift, Vector2(0, 1) - shift)
			box(0.05, _w - 0.05, _h + 0.02, _h + 0.39, 0.24, 0.40, BLACK, BACK | TOP | LEFT | RIGHT)
		_:
			var x := 0.08
			while x < _w - 0.22:
				var w := rng.randf_range(0.20, 0.32)
				w = minf(w, _w - 0.06 - x)
				var z := rng.randf_range(0.36, 0.44)
				var h := rng.randf_range(0.12, 0.24)
				match rng.randi() % 4:
					0:      # a jar of eggs, or something that was eggs
						thing("egg_jar")
						turned(x + w * 0.5, z, [Vector2(0.09, _h), Vector2(0.10, _h + 0.02), Vector2(0.10, _h + 0.18), Vector2(0.07, _h + 0.21), Vector2(0.075, _h + 0.24), Vector2(0.0, _h + 0.245)], 10, Color(0.80, 0.78, 0.60, K.CONFETTI / 255.0))
						done()
					1:
						box(x, x + w, _h, _h + 0.06, z - 0.12, z + 0.14, FLAME)
						row_of(x + 0.01, x + w - 0.01, _h + 0.04, _h + 0.04 + h, z + 0.10, K.G_CANDY)
						row_of(x + 0.01, x + w - 0.01, _h + 0.08, _h + 0.08 + h, z + 0.0, K.G_CANDY)
					2:
						box(x, x + w, _h, _h + h, z - 0.10, z + 0.12, [LEMON, FOAM, TAR][rng.randi() % 3])
						print_front(x + 0.01, x + w - 0.01, _h + 0.005, _h + h - 0.005, z + 0.122, print_of(DEALS[rng.randi() % 4]))
					_:
						box(x, x + w, _h, _h + 0.10, z - 0.10, z + 0.10, BLACK, SIDES)
						for k in 5:
							thing("lighter")
							rod(Vector3(x + w * (k + 0.5) / 5.0, _h + 0.02, z), Vector3(x + w * (k + 0.5) / 5.0, _h + 0.17, z), 0.013, Color(TOYS[rng.randi() % TOYS.size()], K.PLASTIC / 255.0), 6)
							done()
						flat(x, x + w, z - 0.1, z + 0.1, _h + 0.09, BLACK)
				x += w + rng.randf_range(0.03, 0.16)


func _sb_smokes() -> void:
	box(0, _w, 0, 0.80, 0, _dp, TAR, SIDES | TOP)
	box(0, _w, 0.80, _h, 0, 0.05, TAR)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.80, _h, 0, _dp - 0.14, TAR)
	box(0, _w, _h - 0.26, _h, 0, _dp - 0.08, FLAME)
	print_front(_w * 0.5 - 0.13, _w * 0.5 + 0.13, _h - 0.26, _h, _dp - 0.078, print_of(K.SB_BALL))
	var since := _b.v.size()
	patch(0.03, _w - 0.03, 0.84, _h - 0.28, _dp - 0.18, print_of(K.SB_SMOKES), 0.0, (_w - 0.06) / 0.9, 0.0, 1.0)
	goods("smokes", since, 0.03, _w - 0.03, 60, 1.0 / 0.9)
	detail(true)
	for q in 3:
		var x := _w * (q + 0.5) / 3.0
		box(x - _w / 6.0 + 0.02, x + _w / 6.0 - 0.02, 0.10, 0.76, _dp, _dp + 0.012, TAR.lightened(0.10), FRONT | TOP)
	detail(false)


func _sb_safe() -> void:
	soft(0, _w, 0.0, _h, 0, _dp, 0.02, Color(0.24, 0.27, 0.26, K.HAMMERED / 255.0))
	box(0.05, _w - 0.05, 0.08, _h * 0.62, _dp, _dp + 0.015, Color(0.28, 0.31, 0.30, K.HAMMERED / 255.0))
	box(0.10, _w - 0.10, _h * 0.74, _h * 0.76, _dp, _dp + 0.004, BLACK, FRONT)
	detail(true)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, _h * 0.38, _dp + 0.015)), func(): turned(0, 0, [Vector2(0.05, 0.0), Vector2(0.045, 0.03), Vector2(0.0, 0.032)], 12, St.CHROME))
	detail(false)


# ------------------------------------------------------------------ hot-ish food

func _sb_coffeebar() -> void:
	_bar()
	# Urns in a row, with cups between them.
	var n := 4
	for q in n:
		var x := 0.26 + q * 0.34
		soft(x - 0.12, x + 0.12, _h, _h + 0.06, 0.12, 0.50, 0.012, BLACK)
		turned(x, 0.27, [Vector2(0.105, _h + 0.10), Vector2(0.115, _h + 0.16), Vector2(0.115, _h + 0.42), Vector2(0.09, _h + 0.47), Vector2(0.03, _h + 0.48), Vector2(0.0, _h + 0.50)], 12, St.CHROME if q != 2 else BLACK)
		box(x - 0.09, x + 0.09, _h + 0.06, _h + 0.10, 0.18, 0.36, BLACK, SIDES)
		detail(true)
		rod(Vector3(x, _h + 0.17, 0.38), Vector3(x, _h + 0.17, 0.44), 0.014, BLACK, 5)
		box(x - 0.045, x + 0.045, _h + 0.26, _h + 0.34, 0.386, 0.388, Color([Color(0.36, 0.20, 0.12), Color(0.18, 0.10, 0.08), Color(0.72, 0.44, 0.24), Color(0.50, 0.14, 0.12)][q], K.ENAMEL / 255.0), FRONT)
		detail(false)
	for q in 5:
		var x := 1.62 + (q % 3) * 0.12
		var tall := rng.randf_range(0.18, 0.42)
		if x < _w - 0.08:
			thing("cup_stack")
			turned(x, 0.22 + 0.14 * (q / 3), [Vector2(0.035, _h), Vector2(0.046, _h + tall), Vector2(0.0, _h + tall)], 9, [FOAM, FLAME, FOAM][q % 3])
			done()
	box(1.55, _w - 0.06, _h, _h + 0.14, 0.44, 0.60, TAR, SIDES)
	flat(1.55, _w - 0.06, 0.44, 0.60, _h + 0.10, Color(0.94, 0.93, 0.90, K.CONFETTI / 255.0))
	# The board behind.
	box(0.0, _w, _h, 1.62, 0.0, 0.03, Color(0.92, 0.90, 0.86, K.TILES / 255.0))
	_panel(_w * 0.5 - 0.42, _w * 0.5 + 0.42, 1.60, 2.44, 0.0, 0.05, K.SB_COFFEE)


func _sb_slush() -> void:
	_bar()
	var y := _h
	soft(0.06, _w - 0.06, y, y + 0.92, 0.10, 0.52, 0.02, TAR)
	print_front(0.08, _w - 0.08, y + 0.02, y + 0.90, 0.522, print_of(K.SB_SLUSH))
	box(0.08, _w - 0.08, y, y + 0.04, 0.52, 0.66, DARK_STEEL)
	detail(true)
	for q in 4:
		var x := 0.08 + (_w - 0.16) * (q + 0.5) / 4.0
		rod(Vector3(x, y + 0.14, 0.53), Vector3(x, y + 0.24, 0.57), 0.016, St.CHROME, 5)
	detail(false)
	flat(0.0, 0.05, 0.1, 0.5, y + 0.3, FOAM)
	for q in 2:
		turned(_w - 0.02 - 0.02, 0.6 - q * 0.1, [Vector2(0.03, y), Vector2(0.04, y + 0.2), Vector2(0.0, y + 0.2)], 8, FLAME)


func _sb_roller() -> void:
	_bar(FLAME)
	var y := _h
	soft(0.10, _w - 0.10, y, y + 0.10, 0.08, 0.62, 0.02, STEEL)
	var z := 0.13
	quad(Vector3(0.14, y + 0.11, 0.60), Vector3(_w - 0.14, y + 0.11, 0.60), Vector3(_w - 0.14, y + 0.19, 0.12), Vector3(0.14, y + 0.19, 0.12), Vector3(0, 1, 0.16).normalized(), print_of(K.SB_ROLLER), Vector2.ZERO, Vector2(0.9, 0), Vector2(0.9, 0.5), Vector2(0, 0.5))
	if not far:
		for k in 5:
			for q in int((_w - 0.35) / 0.17):
				if rng.randf() < 0.5:
					var x := 0.24 + q * 0.17
					var h := y + 0.205 - k * 0.0165
					thing("hot_dog")
					rod(Vector3(x - 0.065, h, z + 0.02 + k * 0.095), Vector3(x + 0.065, h, z + 0.02 + k * 0.095), 0.016, [Color(0.60, 0.24, 0.14, K.PLASTIC / 255.0), Color(0.42, 0.16, 0.10, K.PLASTIC / 255.0), Color(0.24, 0.12, 0.09, K.PLASTIC / 255.0)][rng.randi() % 3], 6)
					done()
	# A roof of glass over it, and buns in a drawer under a sign.
	for x: float in [0.11, _w - 0.125]:
		box(x, x + 0.015, y + 0.08, y + 0.44, 0.10, 0.58, Color(0.62, 0.74, 0.77, K.ENAMEL / 255.0), FRONT | TOP)
		box(x, x + 0.015, y + 0.08, y + 0.44, 0.10, 0.13, STEEL)
	box(0.10, _w - 0.10, y + 0.44, y + 0.47, 0.08, 0.50, STEEL)
	_panel(_w * 0.5 - 0.17, _w * 0.5 + 0.17, y + 0.47, y + 0.81, 0.10, 0.13, K.SB_DEAL_A)


func _sb_hotcase() -> void:
	_bar(FLAME)
	var y := _h
	box(0.05, _w - 0.05, y, y + 0.06, 0.06, 0.60, STEEL)
	box(0.05, _w - 0.05, y + 0.70, y + 0.78, 0.06, 0.60, TAR)
	box(0.05, _w - 0.05, y + 0.06, y + 0.70, 0.06, 0.09, STEEL)
	print_front(0.08, _w - 0.08, y + 0.06, y + 0.70, 0.50, print_of(K.SB_HOTCASE))
	for x: float in [0.05, _w - 0.08]:
		box(x, x + 0.03, y + 0.06, y + 0.70, 0.06, 0.60, STEEL, SIDES)
	strip(0.05, _w - 0.05, y + 0.78, y + 0.78 + (_w - 0.1) * 0.25, 0.34, K.SB_DEPT_A, 3)
	box(0.05, _w - 0.05, y + 0.78, y + 0.78 + (_w - 0.1) * 0.25, 0.30, 0.338, FLAME)


func _sb_donuts() -> void:
	box(0, _w, 0, 0.42, 0, _dp, FLAME, SIDES | TOP)
	box(0, _w, 0.42, _h, 0, 0.03, FOAM)
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, 0.42, _h, 0.03, _dp, FOAM, SIDES)
	box(0, _w, _h - 0.10, _h, 0, _dp, FLAME)
	for k in 4:
		var y := 0.46 + k * (_h - 0.60) / 4.0
		box(0.025, _w - 0.025, y - 0.015, y, 0.03, _dp - 0.03, WHITE, FRONT | TOP)
		var n := int((_w - 0.08) / 0.13)
		for q in n:
			for z: float in ([_dp - 0.12, _dp - 0.27] if not far else [_dp - 0.12]):
				if rng.randf() < 0.62:
					var c: Color = [BUN, MANE, Color(0.92, 0.62, 0.72, K.CONFETTI / 255.0), Color(0.96, 0.92, 0.84, K.PLASTIC / 255.0)][rng.randi() % 4]
					thing("donut")
					turned(0.09 + q * 0.13, z, [Vector2(0.045, y), Vector2(0.056, y + 0.02), Vector2(0.035, y + 0.042), Vector2(0.012, y + 0.022)], 8, c)
					done()
	detail(true)
	box(_w * 0.5 - 0.01, _w * 0.5 + 0.01, 0.42, _h - 0.10, _dp - 0.02, _dp, STEEL, FRONT)
	detail(false)


func _sb_nachos() -> void:
	_bar()
	var y := _h
	# Cheese from a machine.
	soft(0.08, 0.40, y, y + 0.46, 0.10, 0.46, 0.03, LEMON)
	print_front(0.11, 0.37, y + 0.18, y + 0.44, 0.462, print_of(K.SB_BALL))
	box(0.10, 0.38, y, y + 0.03, 0.44, 0.60, DARK_STEEL)
	detail(true)
	rod(Vector3(0.24, y + 0.14, 0.46), Vector3(0.24, y + 0.10, 0.52), 0.014, BLACK, 5)
	detail(false)
	# Tubs of things in a row, and bottles.
	box(0.48, _w - 0.05, y, y + 0.12, 0.34, 0.62, STEEL)
	for q in 4:
		var x0 := 0.50 + q * (_w - 0.59) / 4.0
		flat(x0, x0 + (_w - 0.59) / 4.0 - 0.015, 0.36, 0.60, y + 0.122, [Color(0.30, 0.50, 0.18, K.CONFETTI / 255.0), Color(0.88, 0.84, 0.76, K.CONFETTI / 255.0), Color(0.62, 0.68, 0.24, K.CONFETTI / 255.0), Color(0.66, 0.16, 0.12, K.CONFETTI / 255.0)][q])
	for q in 5:
		var x := 0.54 + q * 0.115
		if x < _w - 0.08:
			turned(x, 0.20, [Vector2(0.032, y), Vector2(0.035, y + 0.14), Vector2(0.012, y + 0.19), Vector2(0.0, y + 0.23)], 8, [RED, LEMON, FOAM, Color(0.28, 0.12, 0.08, K.PLASTIC / 255.0), RED][q])
	box(0.0, _w, y, y + 0.05, 0.0, 0.04, FOAM)


func _sb_fountain() -> void:
	_bar()
	var y := _h
	var x0 := 0.05
	var x1 := _w - 0.42
	soft(x0, x1, y, y + 0.72, 0.04, 0.36, 0.015, STEEL)
	soft(x0, x1, y + 0.42, y + 0.76, 0.04, 0.50, 0.025, TAR)
	box(x0 + 0.03, x1 - 0.03, y, y + 0.05, 0.36, 0.66, DARK_STEEL)
	var n := int((x1 - x0) / 0.15)
	for q in n:
		var x := lerpf(x0, x1, (q + 0.5) / n)
		var c: Color = [Color(0.72, 0.12, 0.10), Color(0.16, 0.40, 0.74), Color(0.24, 0.60, 0.26), Color(0.94, 0.50, 0.12), Color(0.52, 0.26, 0.12), Color(0.90, 0.80, 0.24)][q % 6]
		box(x - 0.055, x + 0.055, y + 0.50, y + 0.72, 0.50, 0.512, Color(c, K.PLASTIC / 255.0))
		detail(true)
		box(x - 0.018, x + 0.018, y + 0.30, y + 0.42, 0.40, 0.45, BLACK, SIDES | BOTTOM)
		detail(false)
	for q in 4:
		var x := x1 + 0.10 + (q % 2) * 0.17
		var r := 0.05 + 0.012 * q
		turned(x, 0.20 + 0.24 * (q / 2), [Vector2(r * 0.8, y), Vector2(r, y + 0.30 + 0.05 * q), Vector2(0.0, y + 0.30 + 0.05 * q)], 10, FLAME if q % 2 == 0 else FOAM)
	_panel(0.10, 0.44, y + 0.78, y + 1.12, 0.06, 0.09, K.SB_DEAL_D)


func _sb_microwave() -> void:
	_bar(FLAME)
	soft(0.08, _w - 0.10, _h, _h + 0.32, 0.10, 0.52, 0.015, BLACK)
	front(0.11, _w - 0.27, _h + 0.04, _h + 0.28, 0.522, Color(0.16, 0.14, 0.12, K.MESH / 255.0))
	detail(true)
	front(_w - 0.24, _w - 0.13, _h + 0.20, _h + 0.27, 0.523, Color(0.20, 0.55, 0.34, K.ENAMEL / 255.0))
	for k in 6:
		box(_w - 0.235 + (k % 3) * 0.036, _w - 0.21 + (k % 3) * 0.036, _h + 0.06 + (k / 3) * 0.05, _h + 0.09 + (k / 3) * 0.05, 0.522, 0.528, STEEL, FRONT)
	detail(false)
	_panel(_w * 0.5 - 0.16, _w * 0.5 + 0.16, _h + 0.32, _h + 0.64, 0.14, 0.17, K.SB_DEAL_B)


# ------------------------------------------------------------------ cold

func _sb_icecream() -> void:
	holds("ice_cream_bars", 18, int(_w / 0.14))
	soft(0, _w, 0.05, _h, 0, _dp, 0.04, WHITE)
	box(0.04, _w - 0.04, 0, 0.06, 0.05, _dp - 0.05, TAR, SIDES)
	box(0.06, _w - 0.06, _h - 0.02, _h + 0.004, 0.06, _dp - 0.06, STEEL, TOP | SIDES)
	print_front(_w * 0.5 - 0.26, _w * 0.5 + 0.26, 0.18, 0.70, _dp + 0.003, print_of(K.SB_BALL))
	# Two lids to slide, frost on them.
	for q in 2:
		flat(0.08 + q * (_w - 0.16) * 0.5, 0.08 + (q + 1) * (_w - 0.16) * 0.5 - 0.01, 0.08, _dp - 0.08, _h + 0.008 + q * 0.006, Color(0.72, 0.82, 0.88, K.ENAMEL / 255.0))
	detail(true)
	for q in int(_w / 0.14):
		if not still("ice_cream_bars", 1000 + q):
			continue
		flat(0.11 + q * 0.13, 0.20 + q * 0.13, 0.14, _dp - 0.16, _h + 0.016, Color([Color(0.86, 0.60, 0.70), Color(0.56, 0.36, 0.24), Color(0.60, 0.78, 0.86)][q % 3], K.ENAMEL / 255.0))
	detail(false)


func _sb_barrel() -> void:
	var c := _w * 0.5
	turned(c, c, [Vector2(c * 0.72, 0.0), Vector2(c * 0.92, 0.10), Vector2(c * 0.98, _h - 0.10), Vector2(c, _h - 0.08), Vector2(c, _h - 0.02), Vector2(c * 0.9, _h - 0.02), Vector2(c * 0.88, _h - 0.08), Vector2(0.0, _h - 0.07)], 14, FLAME)
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, turn * PI), Vector3(c, 0, c)), func(): print_front(-c * 0.55, c * 0.55, 0.24, 0.24 + c * 1.1, c * 0.99, print_of(K.SB_BALL)))
	for k in (12 if not far else 4):
		var a := k * 2.4
		var r := c * 0.75 * sqrt((k + 0.5) / 12.0)
		thing("soda_bottle")
		turned(c + cos(a) * r, c + sin(a) * r, [Vector2(0.032, _h - 0.09), Vector2(0.034, _h + 0.03), Vector2(0.012, _h + 0.07), Vector2(0.0, _h + 0.09)], 7, Color(FRESH[rng.randi() % 6], K.ENAMEL / 255.0))
		done()


# ------------------------------------------------------------------ racks

func _sb_jerky() -> void:
	box(0, _w, 0, 0.12, 0, _dp, TAR, SIDES | TOP)
	box(0, _w, 0.12, _h, 0, 0.03, DARK_WOOD)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.12, _h, 0.03, _dp * 0.8, DARK_WOOD)
	for k in 4:
		var y := 0.16 + k * (_h - 0.42) / 4.0
		var z := _dp * 0.8 - 0.03 - k * 0.035
		box(0.03, _w - 0.03, y - 0.02, y, 0.03, z + 0.02, DARK_WOOD, FRONT | TOP)
		row_of(0.035, _w - 0.035, y, y + 0.27, z, K.G_JERKY)
	box(0, _w, _h - 0.20, _h, 0, _dp * 0.6, DARK_WOOD)
	_deal(_w * 0.5, _h - 0.20, _dp * 0.6 + 0.002, 0.20)


## A turning rack: a post, a foot, four sides.
func _spinner(y0: float, draw: Callable) -> void:
	var c := _w * 0.5
	turned(c, c, [Vector2(c * 0.8, 0.0), Vector2(c * 0.8, 0.03), Vector2(0.04, 0.05), Vector2(0.025, 0.08), Vector2(0.025, y0)], 10, DARK_STEEL)
	box(c - 0.11, c + 0.11, y0, _h - 0.16, c - 0.11, c + 0.11, FOAM, SIDES)
	box(c - 0.16, c + 0.16, _h - 0.18, _h, c - 0.16, c + 0.16, FLAME)
	for turn in 4:
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(c, 0, c)), func():
			print_front(-0.09, 0.09, _h - 0.18, _h, 0.162, print_of(K.SB_BALL))
			draw.call())


func _sb_shades() -> void:
	_spinner(0.35, func():
		var n := int((_h - 0.60) / 0.11)
		for k in n:
			var y := 0.42 + k * 0.11
			if rng.randf() < 0.18:
				continue
			var c := Color([Color(0.08, 0.08, 0.09), Color(0.40, 0.18, 0.08), Color(0.86, 0.14, 0.20), Color(0.14, 0.34, 0.66), Color(0.94, 0.60, 0.14)][rng.randi() % 5], K.ENAMEL / 255.0)
			thing("sunglasses")
			for s: float in [-1.0, 1.0]:
				soft(s * 0.042 - 0.032, s * 0.042 + 0.032, y, y + 0.05, 0.125, 0.15, 0.012, c)
			detail(true)
			rod(Vector3(-0.012, y + 0.035, 0.145), Vector3(0.012, y + 0.035, 0.145), 0.005, c, 4)
			detail(false)
			done())


func _sb_trees() -> void:
	_spinner(0.40, func():
		for k in int((_h - 0.66) / 0.17):
			for q in 2:
				if rng.randf() < 0.15:
					continue
				var x := -0.055 + q * 0.11
				var y := 0.46 + k * 0.17
				var c := Color(FRESH[rng.randi() % 6], K.PAPER_EDGES / 255.0)
				thing("air_freshener")
				for e: Array in [[0.0, 0.045, 0.055], [0.04, 0.038, 0.05], [0.08, 0.028, 0.05]]:
					quad(Vector3(x - e[1], y + e[0], 0.135), Vector3(x + e[1], y + e[0], 0.135), Vector3(x, y + e[0] + e[2], 0.135), Vector3(x, y + e[0] + e[2], 0.135), Vector3.BACK, c, Vector2.ZERO, Vector2(1, 0), Vector2(0.5, 1), Vector2(0.5, 1))
				done())


func _sb_papers() -> void:
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, 0, _h, 0, _dp * 0.7, DARK_STEEL, SIDES | TOP)
	box(0, _w, 0, _h, 0, 0.02, DARK_STEEL)
	for k in 3:
		var y := 0.10 + k * 0.28
		var z := _dp - 0.03 - k * 0.09
		box(0.02, _w - 0.02, y - 0.02, y, 0.02, z, DARK_STEEL, FRONT | TOP)
		for q in 2:
			var x0 := 0.04 + q * (_w - 0.06) * 0.5
			_pile(x0, x0 + (_w - 0.10) * 0.5, y, 0.06, z - 0.02, rng.randf_range(0.03, 0.15))
	box(0, _w, _h, _h + 0.16, 0, 0.03, FLAME)
	strip(_w * 0.5 - 0.30, _w * 0.5 + 0.30, _h + 0.005, _h + 0.155, 0.032, K.SB_OUT, 1)


func _sb_caps() -> void:
	box(0, _w, 0, 0.06, 0, _dp, TAR)
	box(0, _w, 0.06, _h, 0, 0.03, WIRE, FRONT | BACK)
	for x: float in [0.0, _w - 0.02]:
		box(x, x + 0.02, 0.06, _h, 0, 0.03, DARK_STEEL)
	for k in 4:
		for q in 2:
			if rng.randf() < 0.15:
				continue
			var x := _w * (0.25 + q * 0.5)
			var y := 0.16 + k * 0.37
			var c := Color([Color(0.90, 0.36, 0.10), Color(0.14, 0.14, 0.16), Color(0.30, 0.36, 0.22), Color(0.80, 0.76, 0.66)][rng.randi() % 4], K.CLOTH / 255.0)
			thing("ball_cap")
			turned(x, 0.17, [Vector2(0.095, y), Vector2(0.097, y + 0.06), Vector2(0.065, y + 0.12), Vector2(0.0, y + 0.14)], 10, c)
			soft(x - 0.075, x + 0.075, y - 0.012, y + 0.012, 0.24, 0.35, 0.011, c.darkened(0.1))
			detail(true)
			print_front(x - 0.035, x + 0.035, y + 0.02, y + 0.09, 0.272, print_of(K.SB_BALL))
			detail(false)
			done()


# ------------------------------------------------------------------ machines

func _sb_lottery() -> void:
	soft(0, _w, 0.03, _h, 0, _dp - 0.03, 0.03, FLAME)
	print_front(0.06, _w - 0.06, 0.95, 0.95 + _w - 0.12, _dp - 0.027, print_of(K.SB_SCRATCH))
	box(0.05, _w - 0.05, 0.36, 0.58, _dp - 0.04, _dp - 0.01, TAR)
	front(0.09, _w - 0.09, 0.40, 0.52, _dp - 0.008, BLACK)
	box(_w * 0.60, _w * 0.88, 0.68, 0.88, _dp - 0.04, _dp - 0.02, TAR)
	detail(true)
	box(_w * 0.65, _w * 0.83, 0.78, 0.795, _dp - 0.02, _dp - 0.012, Color(0.24, 0.70, 0.34, K.ENAMEL / 255.0), FRONT)
	detail(false)
	box(0.0, _w, _h - 0.10, _h, 0, _dp, TAR)


func _sb_atm() -> void:
	soft(0, _w, 0.0, _h * 0.68, 0, _dp, 0.03, Color(0.28, 0.29, 0.31, K.PEBBLED / 255.0))
	soft(0, _w, _h * 0.68, _h, 0, _dp * 0.72, 0.03, Color(0.28, 0.29, 0.31, K.PEBBLED / 255.0))
	quad(Vector3(0.06, _h * 0.69, _dp - 0.04), Vector3(_w - 0.06, _h * 0.69, _dp - 0.04), Vector3(_w - 0.06, _h * 0.74, _dp * 0.73), Vector3(0.06, _h * 0.74, _dp * 0.73), Vector3(0, 0.9, 0.4).normalized(), Color(0.62, 0.63, 0.64, K.KEYBOARD / 255.0), Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.2), Vector2(0, 0.2))
	front(0.09, _w - 0.09, _h * 0.76, _h * 0.92, _dp * 0.72 + 0.004, Color(0.10, 0.24, 0.42, K.ENAMEL / 255.0))
	box(0.12, _w - 0.12, _h * 0.44, _h * 0.48, _dp, _dp + 0.02, BLACK)
	box(0.02, _w - 0.02, _h, _h + 0.20, 0.05, 0.12, FLAME)
	strip(0.03, _w - 0.03, _h + 0.04, _h + 0.04 + (_w - 0.06) * 0.25, 0.122, K.SB_DEPT_B, 1)
	detail(true)
	box(_w - 0.16, _w - 0.09, _h * 0.52, _h * 0.55, _dp, _dp + 0.015, Color(0.24, 0.70, 0.34, K.ENAMEL / 255.0))
	detail(false)


func _sb_slots() -> void:
	soft(0, _w, 0.0, 0.80, 0, _dp, 0.02, TAR)
	soft(0.02, _w - 0.02, 0.80, _h - 0.28, 0, _dp * 0.62, 0.02, TAR)
	soft(0, _w, _h - 0.30, _h, 0, _dp * 0.72, 0.03, FLAME)
	print_front(_w * 0.5 - 0.14, _w * 0.5 + 0.14, _h - 0.29, _h - 0.01, _dp * 0.72 + 0.003, print_of(K.SB_BALL))
	quad(Vector3(0.02, 0.80, _dp - 0.01), Vector3(_w - 0.02, 0.80, _dp - 0.01), Vector3(_w - 0.02, 0.88, _dp * 0.62), Vector3(0.02, 0.88, _dp * 0.62), Vector3(0, 0.95, 0.3), DARK_STEEL, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	box(0.06, _w - 0.06, 0.94, _h - 0.36, _dp * 0.62, _dp * 0.62 + 0.01, LEMON)
	for q in 3:
		var x := 0.09 + q * (_w - 0.18) / 3.0
		var w := (_w - 0.18) / 3.0 - 0.01
		digit([7, 7, 6, 3, 8][rng.randi() % 5], x, x + w, 1.02, 1.02 + w * 1.3, _dp * 0.62 + 0.013)
	detail(true)
	for q in 4:
		turned(0.14 + q * 0.11, _dp - 0.13, [Vector2(0.026, 0.82), Vector2(0.024, 0.87), Vector2(0.0, 0.875)], 8, [RED, LEMON, FOAM, RED][q])
	detail(false)


# ------------------------------------------------------------------ outside

func _sb_firewood() -> void:
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0, _h, 0.05, 0.10, DARK_STEEL)
		box(x, x + 0.05, 0, _h, _dp - 0.10, _dp - 0.05, DARK_STEEL)
	box(0, _w, 0.06, 0.12, 0.02, _dp - 0.02, DARK_STEEL)
	var rows := 5
	for k in rows:
		var n := int((_w - 0.12) / 0.34)
		for q in n:
			if k == rows - 1 and rng.randf() < 0.4:
				continue
			var x := 0.06 + (_w - 0.12) * (q + 0.5) / n
			var y := 0.13 + k * 0.23
			# A bundle: seven logs and a wrap.
			thing("firewood")
			for e: Array in ([[-0.10, 0.05], [0.0, 0.05], [0.10, 0.05], [-0.05, 0.12], [0.05, 0.12], [-0.09, 0.18], [0.02, 0.19]] if not far else [[-0.07, 0.10], [0.07, 0.10]]):
				var r := (rng.randf_range(0.038, 0.055) if not far else 0.09)
				rod(Vector3(x + e[0], y + e[1], 0.07), Vector3(x + e[0], y + e[1], _dp - 0.07 + rng.randf_range(-0.03, 0.03)), r, Color(0.42, 0.31, 0.22, K.OAK / 255.0).darkened(rng.randf() * 0.25), 6)
				detail(true)
				inside(Transform3D(Basis.IDENTITY, Vector3(x + e[0], y + e[1], _dp - 0.035)), func(): front(-r * 0.7, r * 0.7, -r * 0.7, r * 0.7, 0.0, Color(0.80, 0.64, 0.42, K.PINE / 255.0)))
				detail(false)
			done()
	box(0, _w, _h - 0.03, _h + 0.02, 0, _dp, FLAME)


func _sb_propane() -> void:
	var c := Color(0.80, 0.81, 0.80, K.ENAMEL / 255.0)
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0, _h, z, z + 0.04, c)
	box(0, _w, _h - 0.28, _h, 0, _dp, FLAME)
	strip(_w * 0.5 - 0.50, _w * 0.5 + 0.50, _h - 0.27, _h - 0.02, _dp + 0.002, K.SB_OUT, 0)
	var n := int((_w - 0.10) / 0.36)
	for k in 2:
		var y := 0.08 + k * 0.66
		box(0, _w, y - 0.03, y, 0, _dp, c)
		for q in n:
			var x := (_w - n * 0.36) * 0.5 + (q + 0.5) * 0.36
			if rng.randf() < 0.75:
				thing("propane_tank")
				turned(x, _dp * 0.55, [Vector2(0.11, y), Vector2(0.155, y + 0.06), Vector2(0.155, y + 0.27), Vector2(0.10, y + 0.35), Vector2(0.03, y + 0.37)], 12, WHITE if rng.randf() < 0.7 else LEMON)
				turned(x, _dp * 0.55, [Vector2(0.09, y + 0.36), Vector2(0.09, y + 0.46), Vector2(0.075, y + 0.46), Vector2(0.075, y + 0.36)], 10, WHITE)
				done()
	# Bars instead of a net, so that you can see the tanks.
	var bars := int(_w / 0.12)
	for q in range(1, bars):
		var x := _w * q / bars
		box(x - 0.006, x + 0.006, 0.05, _h - 0.28, _dp - 0.012, _dp, c, SIDES)
	for q in range(1, 5):
		for x: float in [0.0, _w - 0.012]:
			box(x, x + 0.012, 0.05, _h - 0.28, _dp * q / 5.0 - 0.006, _dp * q / 5.0 + 0.006, c, SIDES)
	detail(true)
	box(_w * 0.5 - 0.03, _w * 0.5 + 0.03, 0.68, 0.78, _dp - 0.01, _dp + 0.03, Color(0.72, 0.60, 0.24, K.HAMMERED / 255.0))
	detail(false)


func _sb_icebox() -> void:
	holds("ice", 16)
	soft(0, _w, 0.05, _h, 0, _dp, 0.04, WHITE)
	box(0.04, _w - 0.04, 0, 0.06, 0.05, _dp - 0.05, TAR, SIDES)
	var h := _w * 0.25
	box(0.0, _w, _h - 0.06 - h, _h - 0.05, _dp, _dp + 0.012, TAR)
	strip(0.0, _w, _h - 0.055 - h, _h - 0.055, _dp + 0.014, K.SB_OUT, 2)
	for q in 2:
		var x := q * _w * 0.5
		var y1 := _h - h - 0.14
		box(x + 0.05, x + _w * 0.5 - 0.05, 0.16, y1, _dp, _dp + 0.02, STEEL)
		front(x + 0.10, x + _w * 0.5 - 0.10, 0.24, y1 - 0.08, _dp + 0.022, Color(0.50, 0.64, 0.74, K.ENAMEL / 255.0))
		for k in 3:           # bags behind frosted glass
			var y := 0.27 + k * (y1 - 0.38) / 3.0
			front(x + 0.13, x + _w * 0.5 - 0.13, y, y + (y1 - 0.38) / 3.0 - 0.05, _dp + 0.024, Color(0.86, 0.92, 0.96, K.TUFTED / 255.0))
		detail(true)
		var hx := x + (_w * 0.5 - 0.10 if q == 0 else 0.10)
		bar([Vector3(hx, 0.6, _dp), Vector3(hx, 0.6, _dp + 0.06), Vector3(hx, 0.9, _dp + 0.06), Vector3(hx, 0.9, _dp)], 0.012, St.CHROME, 5)
		detail(false)


func _sb_air() -> void:
	box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0, 0.50, _dp * 0.3, _dp * 0.7, DARK_STEEL, SIDES)
	soft(0, _w, 0.50, _h, 0.03, _dp - 0.03, 0.03, LEMON)
	print_front(0.03, _w - 0.03, _h - _w + 0.02, _h - 0.04, _dp - 0.026, print_of(K.SB_AIR))
	# The hose, coiled on the side.
	for k in 4:
		var last := Vector3.ZERO
		for q in 13:
			var a := TAU * q / 12.0
			var p := Vector3(_w + 0.03 + k * 0.012, 0.80 + sin(a) * (0.17 - k * 0.006), _dp * 0.5 + cos(a) * (0.17 - k * 0.006))
			if q > 0:
				rod(last, p, 0.012, BLACK, 5)
			last = p


func _sb_trash() -> void:
	soft(0, _w, 0.0, 0.92, 0, _dp, 0.03, TAR)
	soft(-0.02, _w + 0.02, 0.92, _h, -0.02, _dp + 0.02, 0.05, FLAME)
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, turn * PI), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			var z := _dp * 0.5
			front(-0.16, 0.16, 0.96, _h - 0.05, z + 0.022, BLACK)
			print_front(-0.17, 0.17, 0.36, 0.70, z + 0.002, print_of(K.SB_BALL))
			# A bucket of gray water with a squeegee in it.
			soft(-0.13, 0.13, 0.74, 0.90, z, z + 0.14, 0.02, LEMON)
			detail(true)
			rod(Vector3(0.03, 0.80, z + 0.07), Vector3(0.10, 1.20, z + 0.10), 0.010, WHITE, 5)
			box(0.01, 0.19, 1.18, 1.22, z + 0.08, z + 0.12, BLACK)
			detail(false))


## A pump for two sides.
func _sb_pump() -> void:
	soft(0.04, _w - 0.04, 0.0, 1.62, 0.03, _dp - 0.03, 0.02, Color(0.80, 0.81, 0.81, K.ENAMEL / 255.0))
	box(0.0, _w, 0.0, 0.14, 0.0, _dp, TAR)
	for x: float in [0.0, _w - 0.08]:
		soft(x, x + 0.08, 0.14, 1.70, 0.01, _dp - 0.01, 0.02, FLAME)
	box(0.0, _w, 1.62, 1.72, 0.0, _dp, TAR)
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, turn * PI), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			var z := _dp * 0.5
			print_front(-0.36, 0.36, 0.86, 1.58, z - 0.024, print_of(K.SB_PUMP))
			front(-0.35, 0.35, 0.20, 0.62, z - 0.026, DARK_STEEL)
			print_front(-0.215, 0.215, 1.72, 2.15, z - 0.11, print_of(K.SB_PUMPTOP))
			# Three nozzles and their hoses.
			for q in 3:
				var x := -0.24 + q * 0.24
				box(x - 0.05, x + 0.05, 0.66, 0.84, z - 0.03, z + 0.02, BLACK)
				if rng.randf() < 0.12:
					continue
				soft(x - 0.022, x + 0.022, 0.70, 0.86, z + 0.01, z + 0.07, 0.015, [Color(0.16, 0.34, 0.66, K.PLASTIC / 255.0), Color(0.20, 0.50, 0.26, K.PLASTIC / 255.0), Color(0.76, 0.14, 0.12, K.PLASTIC / 255.0)][q])
				detail(true)
				bar([Vector3(x, 0.72, z + 0.05), Vector3(x + 0.03, 0.40, z + 0.12), Vector3(x + 0.05, 0.24, z + 0.10), Vector3(x + 0.07, 0.36, z + 0.04), Vector3(x + 0.07, 0.62, z)], 0.014, BLACK, 5)
				detail(false))
	box(_w * 0.5 - 0.225, _w * 0.5 + 0.225, 1.72, 2.16, 0.12, _dp - 0.12, FLAME)
