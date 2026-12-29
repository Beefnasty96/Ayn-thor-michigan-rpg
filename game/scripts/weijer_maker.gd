class_name WeijerMaker
extends AllMartMaker
## Builds the designs of FurnitureWeijer, and all of AllMartMaker's in Weijer's colors: with `brand` set
## (from "brand" in a piece's look) blue, navy and yellow come out as red, pine green and cream, and
## every All-Mart sign as Weijer's.

const WINE := Color(0.62, 0.095, 0.13, K.ENAMEL / 255.0)
const PINE := Color(0.10, 0.29, 0.20, K.ENAMEL / 255.0)
const CREAM := Color(0.93, 0.86, 0.70, K.ENAMEL / 255.0)
const BIN := Color(0.55, 0.40, 0.26, K.CARDBOARD / 255.0)
const ICE := Color(0.84, 0.90, 0.94, K.TERRAZZO / 255.0)
const PONY := Color(0.74, 0.50, 0.28, K.PLASTIC / 255.0)
const MANE := Color(0.30, 0.17, 0.11, K.PLASTIC / 255.0)
const LAMP := Color(1, 1, 1, K.AM_LAMP / 255.0)

## All-Mart's textures and what Weijer has instead.
const PRINTS := {K.AM_NAME_A: K.WJ_NAME_A, K.AM_NAME_B: K.WJ_NAME_B, K.AM_CART: K.WJ_PONY, K.AM_OUT_A: K.WJ_OUT_A, K.AM_OUT_B: K.WJ_OUT_B, K.AM_DIGITS: K.WJ_DIGITS,
	K.AM_DEAL_A: K.WJ_DEAL_A, K.AM_DEAL_B: K.WJ_DEAL_B, K.AM_DEAL_C: K.WJ_DEAL_C, K.AM_DEAL_D: K.WJ_DEAL_D, K.AM_TILL: K.WJ_TILL, K.AM_CARTON: K.WJ_CARTON, K.AM_DEPT_G: K.WJ_DEPT_H}       # (H: only for "EMPLOYEES ONLY")
const DYES := [[AM_BLUE, WINE], [AM_NAVY, PINE], [AM_SUN, CREAM], [RACK_BLUE, PINE]]

var brand := 0
var _dyed := {}                 ## colors looked up so far


func _vert(p: Vector3, nrm: Vector3, col: Color, uv: Vector2) -> void:
	_b.v.append(at * p)
	_b.n.append(at.basis * nrm)
	_b.c.append(col if brand == 0 else dye(col))
	_b.uv.append(uv + shift)


## A color of All-Mart's as Weijer has it, also when it is a shade of it.
func dye(col: Color) -> Color:
	if _dyed.has(col):
		return _dyed[col]
	var out := col
	var layer := roundi(col.a * 255.0)
	if PRINTS.has(layer):
		out.a = PRINTS[layer] / 255.0
	else:
		for d: Array in DYES:
			var from: Color = d[0]
			var k := maxf(col.r, maxf(col.g, col.b)) / maxf(from.r, maxf(from.g, from.b))
			if absf(from.r * k - col.r) + absf(from.g * k - col.g) + absf(from.b * k - col.b) < 0.02 * k:
				out = Color(clampf(d[1].r * k, 0, 1), clampf(d[1].g * k, 0, 1), clampf(d[1].b * k, 0, 1), col.a)
				break
	_dyed[col] = out
	return out


func make(design: Dictionary, size: Vector3, look: Dictionary, where: Transform3D, seed_: int) -> void:
	brand = look.get("brand", 1 if String(design.id).begins_with("w_") else 0)
	super(design, size, look, where, seed_)


# ------------------------------------------------------------------ the front

## Wandy. One cent, and she has seen it all.
func _wj_pony() -> void:
	var z := _dp * 0.5
	soft(0.05, _w - 0.05, 0, 0.24, 0.04, _dp - 0.04, 0.05, WINE)
	soft(0.10, _w - 0.10, 0.24, 0.27, 0.09, _dp - 0.09, 0.01, DARK_STEEL)
	print_front(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.02, 0.22, _dp - 0.036, print_of(K.WJ_PONY))
	turned(_w * 0.46, z, [Vector2(0.05, 0.26), Vector2(0.05, 0.62)], 8, STEEL)
	# Legs, in full gallop as always.
	for e: Array in [[0.46, 0.30, -0.10], [0.50, 0.34, 0.10], [1.02, 1.24, -0.10], [0.98, 1.16, 0.10]]:
		var knee := Vector3(lerpf(float(e[0]), float(e[1]), 0.6), 0.50, z + float(e[2]))
		rod(Vector3(e[0], 0.72, z + float(e[2])), knee, 0.055, PONY, 7)
		rod(knee, Vector3(e[1], 0.36, z + float(e[2])), 0.042, PONY, 7)
		rod(Vector3(e[1], 0.37, z + float(e[2])), Vector3(float(e[1]) + 0.01, 0.31, z + float(e[2])), 0.052, MANE, 7)
	soft(0.36, 1.12, 0.62, 0.98, z - 0.17, z + 0.17, 0.15, PONY)
	# Neck and head, a little low.
	rod(Vector3(1.02, 0.84, z), Vector3(1.27, 1.22, z), 0.115, PONY, 9)
	soft(1.16, 1.40, 1.12, 1.36, z - 0.095, z + 0.095, 0.08, PONY)
	soft(1.32, 1.53, 1.06, 1.24, z - 0.075, z + 0.075, 0.07, Color(0.90, 0.76, 0.60, K.PLASTIC / 255.0))
	rod(Vector3(0.96, 1.02, z), Vector3(1.20, 1.36, z), 0.06, MANE, 6)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(1.20, 1.34, z + s * 0.06), Vector3(1.17, 1.46, z + s * 0.08), 0.026, PONY, 5)
		detail(true)
		_ball(Vector3(1.32, 1.28, z + s * 0.092), 0.020, BLACK)
		detail(false)
	rod(Vector3(0.40, 0.90, z), Vector3(0.24, 0.62, z), 0.045, MANE, 6)
	# Saddle, reins, stirrups.
	soft(0.62, 0.92, 0.94, 1.03, z - 0.19, z + 0.19, 0.05, Color(0.42, 0.13, 0.10, K.LEATHER / 255.0))
	soft(0.60, 0.68, 0.98, 1.12, z - 0.14, z + 0.14, 0.04, Color(0.42, 0.13, 0.10, K.LEATHER / 255.0))
	rod(Vector3(0.90, 1.0, z), Vector3(0.90, 1.14, z), 0.02, St.CHROME, 5)
	detail(true)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(0.90, 1.05, z + s * 0.03), Vector3(1.40, 1.16, z + s * 0.085), 0.008, Color(0.30, 0.10, 0.08, K.LEATHER / 255.0), 4)
		rod(Vector3(0.78, 0.95, z + s * 0.19), Vector3(0.78, 0.62, z + s * 0.20), 0.009, STEEL, 4)
	detail(false)
	# The box for the penny.
	box(0.06, 0.10, 0.24, 0.80, z - 0.02, z + 0.02, STEEL, SIDES)
	soft(0.0, 0.17, 0.80, 1.12, z - 0.09, z + 0.10, 0.02, WINE)
	print_front(0.01, 0.16, 0.92, 1.07, z + 0.102, print_of(K.WJ_DEAL_B))


func _wj_bottles() -> void:
	soft(0, _w, 0.02, _h, 0, _dp - 0.04, 0.03, PINE)
	box(0.03, _w - 0.03, 0, 0.10, 0.02, _dp - 0.02, DEEP, SIDES)
	print_front(_w * 0.5 - 0.40, _w * 0.5 + 0.40, 0.98, 1.78, _dp - 0.038, print_of(K.WJ_BOTTLES))
	box(0.10, _w - 0.10, 0.88, 0.95, _dp - 0.05, _dp, STEEL)
	front(0.08, _w - 0.08, 0.14, 0.84, _dp - 0.036, CREAM)
	detail(true)
	for k in 3:           # what somebody spilled
		box(_w * 0.2 + k * 0.17, _w * 0.2 + k * 0.17 + 0.05, 0.20, 0.55 + 0.1 * (k % 2), _dp - 0.035, _dp - 0.034, Color(0.35, 0.20, 0.12, K.ENAMEL / 255.0), FRONT)
	detail(false)


func _wj_bottlebin() -> void:
	soft(0, _w, 0.03, _h - 0.10, 0, _dp, 0.05, Color(0.26, 0.30, 0.32, K.PEBBLED / 255.0))
	box(-0.01, _w + 0.01, _h - 0.16, _h - 0.08, -0.01, _dp + 0.01, WINE, SIDES | TOP)
	for k in (9 if not far else 3):
		var x := rng.randf_range(0.12, _w - 0.12)
		var z := rng.randf_range(0.12, _dp - 0.12)
		var tip := Vector3(x + rng.randf_range(-0.1, 0.1), _h + rng.randf_range(0.0, 0.10), z + rng.randf_range(-0.1, 0.1))
		thing("empty_bottle")
		rod(Vector3(x, _h - 0.12, z), tip, 0.035, Color([Color(0.20, 0.42, 0.22), Color(0.42, 0.24, 0.12), Color(0.80, 0.82, 0.84), Color(0.76, 0.16, 0.14)][k % 4], K.PLASTIC / 255.0), 7)
		done()


func _wj_coffeebar() -> void:
	var top := _h
	box(0, _w, 0, top - 0.04, 0, _dp - 0.06, DARK_WOOD, SIDES)
	soft(-0.02, _w + 0.02, top - 0.04, top, 0, _dp, 0.012, Color(0.80, 0.74, 0.64, K.BUTCHER / 255.0))
	# Two machines and a glass case with yesterday's donuts.
	for x: float in [0.12, 0.72]:
		soft(x, x + 0.46, top, top + 0.42, 0.10, 0.52, 0.02, St.CHROME)
		box(x + 0.05, x + 0.41, top + 0.24, top + 0.28, 0.52, 0.58, BLACK)
		box(x + 0.05, x + 0.41, top, top + 0.02, 0.50, 0.66, DARK_STEEL)
		detail(true)
		for q in 2:
			turned(x + 0.14 + q * 0.18, 0.58, [Vector2(0.030, top + 0.02), Vector2(0.040, top + 0.12), Vector2(0.0, top + 0.121)], 8, CREAM)
		detail(false)
	var x0 := 1.36
	box(x0, _w - 0.08, top, top + 0.02, 0.10, 0.60, STEEL)
	box(x0, _w - 0.08, top + 0.36, top + 0.39, 0.10, 0.60, STEEL)
	for x: float in [x0, _w - 0.11]:
		box(x, x + 0.03, top + 0.02, top + 0.36, 0.10, 0.60, STEEL)
	for y: float in [top + 0.02, top + 0.19]:
		box(x0 + 0.03, _w - 0.11, y - 0.01, y, 0.10, 0.58, WHITE)
		for q in int((_w - x0 - 0.2) / 0.15):
			for z: float in [0.24, 0.44]:
				if rng.randf() < 0.8:
					turned(x0 + 0.12 + q * 0.15, z, [Vector2(0.055, y), Vector2(0.06, y + 0.025), Vector2(0.02, y + 0.045)], 8, [BUN, MANE, Color(0.92, 0.66, 0.74, K.PLASTIC / 255.0)][rng.randi() % 3])
	# The board hangs from two poles.
	for x: float in [0.10, 1.24]:
		box(x - 0.015, x + 0.015, top, 2.42, 0.02, 0.05, DARK_STEEL, SIDES)
	box(0.06, 1.28, 1.62, 2.44, 0.05, 0.08, DARK_WOOD)
	print_front(0.28, 1.06, 1.64, 2.42, 0.082, print_of(K.WJ_COFFEE))


func _wj_beans() -> void:
	holds("g_coffee", 12, 2 * int(_w / 0.24))
	box(0, _w, 0, 0.62, 0, _dp, DARK_WOOD, SIDES | TOP)
	box(0, _w, 0.62, _h, 0, 0.04, DARK_WOOD)
	var n := int(_w / 0.24)
	for row in 2:
		var y := 0.66 + row * 0.44
		box(0, _w, y - 0.03, y, 0.04, _dp - 0.04 - row * 0.14, DARK_WOOD)
		for q in n:
			var x := (_w - n * 0.24) * 0.5 + q * 0.24
			var z := _dp - 0.10 - row * 0.14
			box(x + 0.02, x + 0.22, y + 0.02, y + 0.34, 0.06, z, Color(Color(0.26, 0.15, 0.09).lerp(Color(0.44, 0.28, 0.16), rng.randf()), K.CONFETTI / 255.0) if still("g_coffee", 1000 + row * n + q) else Color(0.62, 0.66, 0.66, K.PLASTIC / 255.0), ALL & ~BOTTOM)
			box(x + 0.02, x + 0.22, y + 0.34, y + 0.38, 0.05, z + 0.01, BLACK)
			detail(true)
			box(x + 0.07, x + 0.17, y + 0.03, y + 0.08, z, z + 0.04, BLACK)
			box(x + 0.05, x + 0.19, y + 0.14, y + 0.24, z, z + 0.004, CREAM, FRONT)
			detail(false)


func _wj_kidcart() -> void:
	# A cart whose front is a small plastic car.
	var c := Color([Color(0.80, 0.12, 0.12), Color(0.94, 0.72, 0.12), Color(0.16, 0.42, 0.72)][rng.randi() % 3], K.PLASTIC / 255.0)
	var z := _dp * 0.5
	soft(0.85, _w, 0.14, 0.46, 0.04, _dp - 0.04, 0.09, c)
	soft(0.92, 1.36, 0.80, 0.88, 0.07, _dp - 0.07, 0.04, c)
	for x: float in [0.94, 1.32]:
		for s: float in [0.09, _dp - 0.12]:
			box(x, x + 0.03, 0.44, 0.82, s, s + 0.03, c, SIDES)
	soft(0.95, 1.20, 0.40, 0.48, 0.10, _dp - 0.10, 0.03, BLACK)
	for x: float in [1.02, 1.55]:
		for s: float in [0.02, _dp - 0.10]:
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.14, s)), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.14, -0.08), Vector2(0.0, -0.08)], 12, BLACK))
	inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.02, 0, z)), func(): cart(self, WINE))


func _wj_cards() -> void:
	box(0, _w, 0, 0.42, 0, _dp, CREAM, SIDES | TOP)
	box(0, _w, 0.42, _h, 0, 0.04, CREAM)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.42, _h, 0.0, 0.22, CREAM)
	for k in 6:
		var y := 0.46 + k * (_h - 0.55) / 6.0
		var z := _dp - 0.06 - k * 0.065
		box(0.03, _w - 0.03, y - 0.02, y, 0.04, z, CREAM, FRONT | TOP)
		var u := rng.randf()
		var since := _b.v.size()
		patch(0.04, _w - 0.04, y, y + 0.17, z - 0.03, print_of(K.MAGAZINES if k % 3 == 2 else K.G_GAMES), u, u + _w, 0.0, 0.17)
		goods("cards", since, 0.04, _w - 0.04, 0, _w / (_w - 0.08))
	box(0, _w, _h - 0.02, _h + 0.02, 0, 0.24, PINE)


func _wj_magazines() -> void:
	box(0, _w, 0, 0.14, 0, _dp, DEEP, SIDES)
	box(0, _w, 0.14, _h, 0, 0.03, WHITE)
	for x: float in [0.0, _w]:
		for right: bool in [true, false]:
			quad(Vector3(x, 0.14, 0), Vector3(x, 0.14, _dp), Vector3(x, 0.4, _dp), Vector3(x, _h, 0.06), Vector3.RIGHT if right else Vector3.LEFT, WHITE, Vector2(0, 0), Vector2(_dp, 0), Vector2(_dp, 0.3), Vector2(0, _h))
	for k in 5:
		var y := 0.18 + k * (_h - 0.2) / 5.0
		var z := _dp - 0.04 - k * 0.07
		box(0.01, _w - 0.01, y - 0.02, y + 0.03, z, z + 0.02, WINE, FRONT | TOP)
		var u := rng.randf()
		var since := _b.v.size()
		patch(0.02, _w - 0.02, y, y + 0.26, z - 0.01, print_of(K.MAGAZINES), u, u + _w, 0.0, 0.30)
		goods("magazines", since, 0.02, _w - 0.02, 0, _w / (_w - 0.04))


func _wj_balloons() -> void:
	box(0, _w, 0, _h - 0.03, 0.03, _dp - 0.03, WINE, SIDES)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.012, WHITE)
	print_front(_w * 0.5 - 0.28, _w * 0.5 + 0.28, 0.25, 0.81, _dp - 0.026, print_of(K.WJ_PONY))
	turned(_w * 0.8, _dp * 0.4, [Vector2(0.11, _h), Vector2(0.11, _h + 0.55), Vector2(0.05, _h + 0.64), Vector2(0.0, _h + 0.70)], 10, Color(0.24, 0.52, 0.34, K.ENAMEL / 255.0))
	for k in (9 if not far else 4):
		var a := k * 2.4
		var p := Vector3(_w * 0.4 + cos(a) * (0.12 + 0.05 * k), 2.05 + (k * 37 % 9) * 0.06, _dp * 0.5 + sin(a) * (0.08 + 0.04 * k))
		var c := Color(TOYS[k % TOYS.size()], K.ENAMEL / 255.0)
		thing("balloon")
		turned(p.x, p.z, [Vector2(0.01, p.y - 0.17), Vector2(0.10, p.y - 0.08), Vector2(0.14, p.y + 0.03), Vector2(0.10, p.y + 0.13), Vector2(0.0, p.y + 0.17)], 9, c)
		detail(true)
		rod(Vector3(_w * 0.4, _h, _dp * 0.5), Vector3(p.x, p.y - 0.17, p.z), 0.003, WHITE, 3)
		detail(false)
		done()


# ------------------------------------------------------------------ the fresh market

## An open crate of slats with something in it.
func _slats(x0: float, x1: float, y: float, z0: float, z1: float, skin: int, tilt := 0.0) -> void:
	for z: float in [z0, z1 - 0.015]:
		box(x0, x1, y, y + 0.09, z, z + 0.015, WOOD)
		box(x0, x1, y + 0.12, y + 0.20, z, z + 0.015, WOOD)
	for x: float in [x0, x1 - 0.015]:
		box(x, x + 0.015, y, y + 0.20, z0, z1, WOOD)
	heap(x0 + 0.02, x1 - 0.02, y + 0.17, y + 0.20 + tilt, z0 + 0.02, z1 - 0.02, skin)


func _wj_crates() -> void:
	var mid := _dp * 0.5
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, mid)), func():
			var skins := [FRUIT[rng.randi() % FRUIT.size()], FRUIT[rng.randi() % FRUIT.size()], FRUIT[rng.randi() % FRUIT.size()]]
			for q in 3:
				var x0 := -_w * 0.5 + _w * q / 3.0
				var x1 := x0 + _w / 3.0 - 0.01
				_slats(x0, x1, 0.22, mid * 0.45, mid - 0.01, skins[q], 0.05)
				box(x0, x1, 0.0, 0.22, mid * 0.45, mid - 0.03, DARK_WOOD, FRONT | (RIGHT if q == 2 else 0) | (LEFT if q == 0 else 0))
				if q != 1 or turn == 0.0:
					_slats(x0, x1, 0.64, 0.02, mid * 0.78, skins[(q + 1) % 3], 0.07))
	box(0.02, _w - 0.02, 0.22, 0.64, mid - 0.14, mid + 0.14, DARK_WOOD, SIDES)
	box(_w * 0.5 - 0.015, _w * 0.5 + 0.015, 0.84, _h + 0.18, mid - 0.015, mid + 0.015, DARK_WOOD, SIDES)
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, mid)), func(): _deal(0.0, _h + 0.10, 0.02, 0.32))


func _wj_pumpkins() -> void:
	_pallet_wood(0, _w, 0, _dp)
	for turn in 4:
		var wide := _w if turn % 2 == 0 else _dp
		var out := (_dp if turn % 2 == 0 else _w) * 0.5
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			front(-wide * 0.5, wide * 0.5, 0.13, _h - 0.15, out, BIN)
			front(-wide * 0.5, wide * 0.5, 0.13, _h - 0.15, out - 0.02, BIN.darkened(0.3))
			print_front(-0.22, 0.22, 0.22, 0.66, out + 0.003, print_of(DEALS[(turn + 1) % 4])))
	var corn := rng.randf() < 0.35
	flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h - 0.22, Color(0.40, 0.24, 0.12, K.CARDBOARD / 255.0) if not corn else print_of(K.P_GREENS))
	for k in (16 if not far else 6):
		var x := _w * (0.16 + 0.68 * (k % 4) / 3.0) + rng.randf_range(-0.03, 0.03)
		var z := _dp * (0.16 + 0.68 * (k / 4) / 3.0) + rng.randf_range(-0.03, 0.03)
		if corn:
			thing("corn_cob")
			rod(Vector3(x - 0.10, _h - 0.16, z), Vector3(x + 0.10, _h - 0.10, z + rng.randf_range(-0.1, 0.1)), 0.035, Color(0.52, 0.66, 0.28, K.PLASTIC / 255.0) if k % 3 != 0 else YELLOW, 6)
			done()
			continue
		var y := _h - 0.27 + rng.randf_range(0.0, 0.05)
		var r := rng.randf_range(0.115, 0.145)
		thing("pumpkin")
		turned(x, z, [Vector2(r * 0.5, y), Vector2(r, y + r * 0.6), Vector2(r * 0.95, y + r * 1.1), Vector2(r * 0.4, y + r * 1.45), Vector2(0.02, y + r * 1.38)], 9, Color(0.88, rng.randf_range(0.38, 0.50), 0.10, K.PLASTIC / 255.0))
		turned(x, z, [Vector2(0.018, y + r * 1.35), Vector2(0.012, y + r * 1.8), Vector2(0.0, y + r * 1.8)], 5, Color(0.34, 0.40, 0.18, K.PLASTIC / 255.0))
		done()


func _wj_cheese() -> void:
	box(0, _w, 0, 0.60, 0, _dp, DARK_WOOD, SIDES)
	box(-0.02, _w + 0.02, 0.60, 0.68, -0.02, _dp + 0.02, STEEL, SIDES | TOP)
	var mid := _dp * 0.5
	flat(0.03, _w - 0.03, 0.03, _dp - 0.03, 0.685, WHITE)
	box(0.05, _w - 0.05, 0.68, _h, mid - 0.16, mid + 0.16, DARK_WOOD, SIDES | TOP)
	var kinds := [Color(0.94, 0.72, 0.26), Color(0.96, 0.88, 0.62), Color(0.84, 0.50, 0.18), Color(0.94, 0.92, 0.84), Color(0.70, 0.14, 0.12)]
	for tier in 2:
		for s: float in ([-1.0, 1.0] if tier == 0 else [0.0]):
			var x := 0.18
			while x < _w - 0.15:
				var c := Color(kinds[rng.randi() % 5], K.PLASTIC / 255.0)
				var y := 0.685 if tier == 0 else _h
				var z := mid + s * (mid * 0.62)
				if rng.randf() < 0.55:
					var r := rng.randf_range(0.09, 0.13)
					thing("cheese_wheel")
					turned(x, z, [Vector2(r, y), Vector2(r, y + 0.09), Vector2(0.0, y + 0.092)], 12, c)
					if rng.randf() < 0.5:
						turned(x, z, [Vector2(r * 0.9, y + 0.09), Vector2(r * 0.9, y + 0.17), Vector2(0.0, y + 0.172)], 12, c.darkened(0.1))
					done()
				else:
					for q in 3:
						thing("cheese")
						box(x - 0.10, x + 0.10, y + q * 0.055, y + q * 0.055 + 0.05, z - 0.06, z + 0.06, Color(kinds[(q + rng.randi()) % 5], K.PLASTIC / 255.0), ALL & ~BOTTOM)
						done()
				detail(true)
				box(x - 0.05, x + 0.05, y + 0.18, y + 0.25, z - 0.002, z + 0.002, WHITE)
				detail(false)
				x += rng.randf_range(0.26, 0.34)
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, mid)), func(): print_front(-0.24, 0.24, 0.08, 0.56, mid + 0.003, print_of(K.WJ_PONY)))


func _wj_saladbar() -> void:
	box(0.10, _w - 0.10, 0, 0.72, 0.15, _dp - 0.15, PINE, SIDES)
	soft(0, _w, 0.74, 0.80, 0, _dp, 0.02, STEEL)
	box(0.12, _w - 0.12, 0.72, _h - 0.02, 0.24, _dp - 0.24, STEEL, SIDES)
	var n := int((_w - 0.3) / 0.27)
	for q in n:
		for r in 2:
			var x := 0.15 + q * (_w - 0.3) / n
			var z := 0.27 + r * (_dp - 0.54) * 0.5
			var what := rng.randi() % 7
			var c: Color = print_of([K.P_GREENS, K.P_GREENS, K.P_LEMONS, K.P_APPLES, K.CONFETTI, K.P_POTATOES, K.CONFETTI][what])
			if what in [4, 6]:
				c = Color([Color(0.92, 0.86, 0.60), Color(0.70, 0.18, 0.20), Color(0.86, 0.50, 0.16)][rng.randi() % 3], K.CONFETTI / 255.0)
			flat(x + 0.012, x + (_w - 0.3) / n - 0.012, z + 0.01, z + (_dp - 0.54) * 0.5 - 0.01, _h - 0.015, c)
			detail(true)
			rod(Vector3(x + 0.14, _h - 0.01, z + 0.14), Vector3(x + 0.18, _h + 0.09, z + 0.02 + r * 0.24), 0.008, St.CHROME, 4)
			detail(false)
	flat(0.12, _w - 0.12, 0.24, _dp - 0.24, _h - 0.02, STEEL)
	# The roof against sneezing.
	for x: float in [0.12, _w - 0.15]:
		box(x, x + 0.03, 0.8, 1.42, _dp * 0.5 - 0.015, _dp * 0.5 + 0.015, STEEL, SIDES)
	soft(0.05, _w - 0.05, 1.42, 1.48, 0.18, _dp - 0.18, 0.015, WHITE)
	box(0.15, _w - 0.15, 1.41, 1.42, _dp * 0.5 - 0.08, _dp * 0.5 + 0.08, LAMP, BOTTOM)


func _wj_samples() -> void:
	box(0.02, _w - 0.02, 0, _h - 0.03, 0.02, _dp - 0.02, WINE, SIDES)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.012, WHITE)
	_deal(_w * 0.5, 0.35, _dp - 0.016, 0.45)
	for q in 8:
		if rng.randf() < 0.6:
			turned(0.14 + (q % 4) * 0.13, _dp * (0.35 + 0.3 * (q / 4)), [Vector2(0.022, _h), Vector2(0.032, _h + 0.045), Vector2(0.0, _h + 0.04)], 7, WHITE if q % 3 else BUN)
	soft(_w - 0.26, _w - 0.05, _h, _h + 0.17, 0.10, 0.34, 0.03, DARK_STEEL)
	for x: float in [0.03, _w - 0.05]:
		box(x, x + 0.02, _h, 1.95, 0.03, 0.05, STEEL, SIDES)
	box(0, _w, 1.95, 2.20, 0.02, 0.06, CREAM)
	quad(Vector3(-0.05, 1.98, _dp + 0.05), Vector3(_w + 0.05, 1.98, _dp + 0.05), Vector3(_w + 0.05, 2.22, 0.02), Vector3(-0.05, 2.22, 0.02), Vector3(0, 1, 0.5).normalized(), WINE, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.6), Vector2(0, 0.6))


func _wj_bulk() -> void:
	holds("g_candy", 24, 12)
	box(0, _w, 0, 0.36, 0, _dp, DARK_WOOD, SIDES | TOP)
	box(0, _w, 0.36, _h, 0, 0.05, DARK_WOOD, ALL)
	for x: float in [0.0, _w]:
		for right: bool in [true, false]:
			quad(Vector3(x, 0.36, 0), Vector3(x, 0.36, _dp - 0.02), Vector3(x, _h, 0.22), Vector3(x, _h, 0), Vector3.RIGHT if right else Vector3.LEFT, DARK_WOOD, Vector2(0, 0), Vector2(_dp, 0), Vector2(0.2, _h), Vector2(0, _h))
	# Three rows of bins, leaning back.
	for k in 3:
		var y0 := 0.38 + k * (_h - 0.46) / 3.0
		var y1 := 0.38 + (k + 1) * (_h - 0.46) / 3.0 - 0.03
		var z0 := _dp - 0.05 - k * 0.11
		var u := 0.3 * rng.randi_range(0, 3)
		var v := 0.4 * (k % 2)
		var c := print_of(K.WJ_BULK)
		for q in 4:
			var x0 := lerpf(0.02, _w - 0.02, q / 4.0)
			var x1 := lerpf(0.02, _w - 0.02, (q + 1) / 4.0)
			var full := still("g_candy", 1000 + k * 4 + q)
			quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0 - 0.05), Vector3(x0, y1, z0 - 0.05), Vector3(0, 0.1, 1).normalized(), c if full else Color(0.60, 0.64, 0.64, K.PLASTIC / 255.0),
				Vector2(u + q * 0.6, v) - shift, Vector2(u + q * 0.6 + 0.6, v) - shift, Vector2(u + q * 0.6 + 0.6, v + 0.4) - shift, Vector2(u + q * 0.6, v + 0.4) - shift)
		box(0.0, _w, y1, y1 + 0.03, 0.05, z0, DARK_WOOD, FRONT | TOP | BOTTOM)
	box(0, _w, _h - 0.06, _h, 0, 0.24, PINE)


func _wj_popcorn() -> void:
	soft(0.05, _w - 0.05, 0.22, 0.80, 0.04, _dp - 0.04, 0.02, WINE)
	for x: float in [0.12, _w - 0.12]:
		for z: float in [0.02, _dp - 0.05]:
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.17, z)), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.17, -0.03), Vector2(0.0, -0.03)], 12, CREAM))
	for x: float in [0.08, _w - 0.11]:
		for z: float in [0.07, _dp - 0.10]:
			box(x, x + 0.03, 0.80, _h - 0.15, z, z + 0.03, CREAM, SIDES)
	for turn in 4:
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			var wide := (_w if turn % 2 == 0 else _dp) * 0.5 - 0.11
			var out := (_dp if turn % 2 == 0 else _w) * 0.5 - 0.12
			front(-wide, wide, 0.80, 1.08, out, Color(0.96, 0.90, 0.68, K.CONFETTI / 255.0)))
	flat(0.11, _w - 0.11, 0.1, _dp - 0.1, 1.08, Color(0.96, 0.90, 0.68, K.CONFETTI / 255.0))
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.10, 1.30), Vector2(0.12, 1.42), Vector2(0.0, 1.43)], 10, STEEL)
	soft(0.03, _w - 0.03, _h - 0.17, _h, 0.02, _dp - 0.02, 0.03, WINE)
	box(0.15, _w - 0.15, _h - 0.18, _h - 0.17, 0.15, _dp - 0.15, LAMP, BOTTOM)


func _wj_wine() -> void:
	for x: float in [0.0, _w - 0.035]:
		box(x, x + 0.035, 0, _h, 0, _dp, DARK_WOOD, SIDES | TOP)
	box(0, _w, 0.0, 0.08, 0, _dp - 0.03, DARK_WOOD, FRONT)
	box(0, _w, _h - 0.04, _h, 0, _dp - 0.08, DARK_WOOD)
	box(0.03, _w - 0.03, 0.08, _h - 0.04, 0, 0.02, DARK_WOOD, FRONT | BACK)
	for k in 4:
		var y := 0.10 + k * (_h - 0.16) / 4.0
		var z := _dp - 0.02 - k * 0.03
		box(0.035, _w - 0.035, y - 0.03, y, 0.02, z, WOOD, FRONT | TOP)
		patch(0.035, _w - 0.035, y - 0.028, y + 0.012, z + 0.002, print_of(K.AM_PRICE), 0.0, _w, 0.0, 0.05)
		row_of(0.045, _w - 0.045, y, y + 0.31, z - 0.03, K.G_WINE)
		if not far:
			row_of(0.045, _w - 0.045, y, y + 0.31, z - 0.16, K.G_WINE)


func _wj_barrel() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(0.27, 0.0), Vector2(0.34, 0.25), Vector2(0.35, 0.42), Vector2(0.34, 0.60), Vector2(0.27, 0.84), Vector2(0.0, 0.84)], 14, Color(0.52, 0.34, 0.20, K.OAK / 255.0))
	for y: float in [0.10, 0.24, 0.60, 0.74]:
		var r := 0.355 - 0.27 * absf(y - 0.42) * absf(y - 0.42) * 2.0
		turned(c.x, c.y, [Vector2(r, y), Vector2(r, y + 0.045)], 14, DARK_STEEL)
	turned(c.x, c.y, [Vector2(_w * 0.5, 0.84), Vector2(_w * 0.5, 0.87), Vector2(0.0, 0.875)], 16, DARK_WOOD)
	for k in (11 if not far else 4):
		var a := k * TAU / (11 if not far else 4)
		var g := Color([Color(0.12, 0.22, 0.14), Color(0.30, 0.06, 0.10), Color(0.74, 0.70, 0.46), Color(0.12, 0.12, 0.10)][rng.randi() % 4], K.PLASTIC / 255.0)
		thing("wine")
		turned(c.x + cos(a) * _w * 0.38, c.y + sin(a) * _w * 0.38, [Vector2(0.038, 0.87), Vector2(0.038, 1.05), Vector2(0.014, 1.11), Vector2(0.014, 1.17), Vector2(0.0, 1.17)], 7, g)
		done()
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(c.x, 0, c.y)), func(): _deal(0.0, 0.88, 0.02, 0.30))


func _wj_oven() -> void:
	soft(0, _w, 0.02, _h, 0, _dp - 0.10, 0.02, STEEL)
	for q in 2:
		var x := _w * (0.05 + q * 0.47)
		for k in 3:
			var y := 0.35 + k * 0.50
			box(x, x + _w * 0.42, y, y + 0.40, _dp - 0.10, _dp - 0.06, DARK_STEEL)
			front(x + 0.08, x + _w * 0.42 - 0.08, y + 0.09, y + 0.30, _dp - 0.058, Color(0.98, 0.62, 0.22, K.AM_LAMP / 255.0) if rng.randf() < 0.35 else BLACK)
			detail(true)
			bar([Vector3(x + 0.08, y + 0.35, _dp - 0.06), Vector3(x + 0.08, y + 0.35, _dp - 0.02), Vector3(x + _w * 0.42 - 0.08, y + 0.35, _dp - 0.02), Vector3(x + _w * 0.42 - 0.08, y + 0.35, _dp - 0.06)], 0.011, St.CHROME, 5)
			detail(false)
	box(0, _w, _h, _h + 0.35, 0, _dp * 0.8, STEEL, ALL & ~BOTTOM)


func _wj_fishcase() -> void:
	box(0, _w, 0, 0.62, 0, _dp - 0.03, Color(0.30, 0.46, 0.56, K.TILES / 255.0), SIDES)
	box(0, _w, 0.62, 0.72, 0, _dp, STEEL, SIDES)
	box(0, _w, 0.0, _h, 0, 0.06, CASE_WHITE)
	quad(Vector3(0.02, 0.73, _dp - 0.02), Vector3(_w - 0.02, 0.73, _dp - 0.02), Vector3(_w - 0.02, 0.98, 0.06), Vector3(0.02, 0.98, 0.06), Vector3(0, 1, 0.25).normalized(), ICE, Vector2.ZERO, Vector2(_w, 0), Vector2(_w, 1), Vector2(0, 1))
	for row in 3:
		var x := 0.18 + 0.08 * row
		while x < _w - 0.2:
			var z := _dp - 0.20 - row * 0.28
			var y := 0.745 + 0.07 + row * 0.07
			if rng.randf() < 0.7:
				var c := Color([Color(0.56, 0.62, 0.68), Color(0.80, 0.42, 0.34), Color(0.46, 0.52, 0.40), Color(0.72, 0.68, 0.62)][rng.randi() % 4], K.HAMMERED / 255.0)
				thing("fresh_fish")
				soft(x - 0.12, x + 0.12, y - 0.03, y + 0.03, z - 0.045, z + 0.045, 0.03, c)
				box(x + 0.11, x + 0.19, y - 0.005, y + 0.01, z - 0.06, z + 0.06, c.darkened(0.2), ALL & ~BOTTOM)
				done()
			else:
				thing("fish_fillet")
				soft(x - 0.13, x + 0.13, y - 0.02, y + 0.03, z - 0.07, z + 0.07, 0.02, Color(0.95, 0.52, 0.36, K.PLASTIC / 255.0))     # a fillet
				done()
			x += rng.randf_range(0.34, 0.42)
	box(0, _w, _h - 0.07, _h, 0.0, 0.50, STEEL)
	box(0.03, _w - 0.03, _h - 0.08, _h - 0.07, 0.10, 0.46, LAMP, BOTTOM)


func _wj_lobsters() -> void:
	box(0, _w, 0, 0.70, 0, _dp, Color(0.30, 0.46, 0.56, K.TILES / 255.0), SIDES)
	var u := rng.randf()
	box(0, _w, 0.70, 0.76, 0, _dp, STEEL)
	patch(0.04, _w - 0.04, 0.76, _h - 0.08, _dp - 0.03, print_of(K.WJ_FISH), u, u + 0.12, 0.30, 0.55)
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0.76, _h - 0.08, 0, _dp, STEEL, SIDES)
	box(0, _w, _h - 0.08, _h, 0, _dp, STEEL)
	box(0, _w, 0.76, _h - 0.08, 0, 0.02, STEEL, BACK)
	for k in (7 if not far else 3):
		var x := _w * (k + 0.7) / 7.5
		var y := rng.randf_range(0.80, 0.98)
		var c := Color(0.34, 0.14, 0.10, K.PLASTIC / 255.0) if rng.randf() < 0.8 else Color(0.18, 0.30, 0.52, K.PLASTIC / 255.0)
		soft(x - 0.07, x + 0.07, y, y + 0.055, _dp - 0.035, _dp - 0.005, 0.014, c)
		detail(true)
		for s: float in [-1.0, 1.0]:
			rod(Vector3(x + 0.07, y + 0.03, _dp - 0.02), Vector3(x + 0.12, y + 0.03 + s * 0.035, _dp - 0.015), 0.008, c, 4)
			soft(x + 0.11, x + 0.16, y + 0.012 + s * 0.035, y + 0.045 + s * 0.035, _dp - 0.03, _dp - 0.006, 0.01, c)
		detail(false)


# ------------------------------------------------------------------ the rest of the store

func _wj_fishtanks() -> void:
	box(0, _w, 0, 0.30, 0, _dp, BLACK, SIDES | TOP)
	box(0, _w, 0.30, _h, 0, 0.04, BLACK, ALL)
	for k in 3:
		var y := 0.32 + k * 0.57
		for q in 3:
			var x := _w * q / 3.0
			var u := 0.9 * rng.randf()
			patch(x + 0.02, x + _w / 3.0 - 0.02, y + 0.03, y + 0.44, _dp - 0.03, print_of(K.WJ_FISH), u, u + 0.72, 0.0, 0.42)
			box(x, x + 0.02, y, y + 0.47, 0.04, _dp, BLACK, FRONT | LEFT | RIGHT)
			box(x + _w / 3.0 - 0.02, x + _w / 3.0, y, y + 0.47, 0.04, _dp, BLACK, FRONT | LEFT | RIGHT)
		box(0, _w, y, y + 0.03, 0.04, _dp, BLACK, FRONT | TOP)
		box(0, _w, y + 0.44, y + 0.57, 0.04, _dp - 0.01, DARK_STEEL, FRONT | TOP | BOTTOM)
		patch(0.05, _w - 0.05, y + 0.47, y + 0.53, _dp - 0.007, print_of(K.AM_PRICE), 0.0, _w, 0.0, 0.05)


func _wj_sleds() -> void:
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0, _h, 0, 0.04, STEEL, SIDES | TOP)
		box(x, x + 0.04, 0, 0.05, 0, _dp, STEEL)
	box(0, _w, _h - 0.05, _h, 0, 0.04, STEEL)
	var n := int((_w - 0.12) / 0.17)
	for q in n:
		var x := 0.10 + q * 0.17
		var c := Color(TOYS[rng.randi() % TOYS.size()], K.PLASTIC / 255.0)
		if q % 3 == 2:
			thing("saucer_sled")
			inside(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x, 0.40, _dp * 0.5)), func(): turned(0, 0, [Vector2(0.0, 0.03), Vector2(0.24, 0.02), Vector2(0.33, 0.07), Vector2(0.33, 0.09), Vector2(0.0, 0.05)], 14, c))
			done()
			continue
		thing("sled")
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(x, 0.03, _dp * 0.62)), func():
			soft(-0.02, 0.02, 0.0, 1.20, -0.21, 0.21, 0.018, c)
			soft(-0.02, 0.06, 1.14, 1.32, -0.20, 0.20, 0.018, c))
		done()


func _wj_tent() -> void:
	box(0, _w, 0, 0.10, 0, _dp, Color(0.28, 0.46, 0.24, K.CLOTH / 255.0), SIDES | TOP)
	var c := Color([Color(0.86, 0.46, 0.14), Color(0.20, 0.42, 0.62), Color(0.62, 0.16, 0.16)][rng.randi() % 3], K.CLOTH / 255.0)
	var x0 := 0.10
	var x1 := 1.55
	var z0 := 0.12
	var z1 := _dp - 0.35
	var m := (x0 + x1) * 0.5
	for e: Array in [[x0, -1.0], [x1, 1.0]]:
		quad(Vector3(e[0], 0.1, z0), Vector3(e[0], 0.1, z1), Vector3(m, _h, z1 - 0.1), Vector3(m, _h, z0 + 0.1), Vector3(e[1], 0.5, 0).normalized(), c, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1.3), Vector2(0, 1.3))
	quad(Vector3(x0, 0.1, z0), Vector3(x1, 0.1, z0), Vector3(m, _h, z0 + 0.1), Vector3(m, _h, z0 + 0.1), Vector3.FORWARD, c, Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1), Vector2(0.5, 1))
	quad(Vector3(x0, 0.1, z1), Vector3(x1, 0.1, z1), Vector3(m, _h, z1 - 0.1), Vector3(m, _h, z1 - 0.1), Vector3.BACK, c.darkened(0.15), Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1), Vector2(0.5, 1))
	quad(Vector3(m - 0.30, 0.1, z1 + 0.005), Vector3(m + 0.30, 0.1, z1 + 0.005), Vector3(m, _h - 0.35, z1 - 0.06), Vector3(m, _h - 0.35, z1 - 0.06), Vector3.BACK, BLACK, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	# A cooler, a lantern and a fire of paper.
	soft(1.72, 2.16, 0.10, 0.42, z0 + 0.1, z0 + 0.45, 0.03, Color(0.78, 0.14, 0.14, K.PLASTIC / 255.0))
	soft(1.71, 2.17, 0.42, 0.50, z0 + 0.09, z0 + 0.46, 0.03, WHITE)
	turned(1.94, z0 + 0.27, [Vector2(0.06, 0.50), Vector2(0.05, 0.56), Vector2(0.05, 0.68), Vector2(0.07, 0.70), Vector2(0.0, 0.74)], 8, Color(0.98, 0.88, 0.60, K.AM_LAMP / 255.0))
	for k in 5:
		var a := k * TAU / 5.0
		rod(Vector3(1.94 + cos(a) * 0.20, 0.12, z1 - 0.1 + sin(a) * 0.20), Vector3(1.94, 0.30, z1 - 0.1), 0.03, DARK_WOOD, 6)
