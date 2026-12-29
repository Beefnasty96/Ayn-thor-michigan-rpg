class_name FireMaker
extends HotelMaker
## Builds the designs of FurnitureFire: what hangs, dries and waits in the hall with the engines, and where the crew eats and sleeps.
## Knows everything the makers before it do. The look has "hue" (the color of the station's engines), "hue2" (of the lettering),
## "site" (its line in the data, Firehouse) and "room", how high the room is.

const FIRE_RED := Color(0.66, 0.11, 0.08, K.STEEL / 255.0)
const HOSES := [Color(0.80, 0.72, 0.48), Color(0.82, 0.80, 0.74), Color(0.70, 0.20, 0.15), Color(0.76, 0.80, 0.24)]
const LADDER := Color(0.76, 0.77, 0.78, K.BRUSHED / 255.0)
const COMPOSITE := Color(0.86, 0.76, 0.22, K.ENAMEL / 255.0)
const PLANK := Color(0.52, 0.34, 0.19, K.OAK / 255.0)


## Something round that lies on its side with its axis along z: rings of [radius, z].
func _wheel(x: float, y: float, rings: Array, col: Color, sides := 14) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, 0.0)), func(): turned(0, 0, rings, sides, col))


func _hose_tone(n: int) -> Color:
	return _tone(HOSES[absi(n) % 4], K.CLOTH)


# ------------------------------------------------------------------ gear

## An open steel rack with a place for each of the crew, the name over it. Some went out and never hung theirs back.
func _fs_gear() -> void:
	var n := maxi(2, roundi(_w / 0.62))
	var c := _hue(K.STEEL)
	for x: float in range(n + 1).map(func(q): return clampf(_w * q / n, 0.015, _w - 0.015)):
		for z: float in [0.02, _dp - 0.03]:
			box(x - 0.015, x + 0.015, 0, _h, z - 0.01, z + 0.02, c)
		for y: float in [0.10, _h - 0.38, _h - 0.02]:
			box(x - 0.012, x + 0.012, y, y + 0.02, 0.02, _dp - 0.02, c)
	for y: float in [0.10, _h - 0.38]:
		box(0, _w, y, y + 0.02, 0.01, _dp - 0.01, _tone(Color(0.70, 0.71, 0.72), K.MESH))
	box(0, _w, _h - 0.07, _h, _dp - 0.03, _dp, c)
	var names := ["KOWALSKI", "RON", "LIL RON", "VANDERVEEN", "PROBIE", "CAP", "MAKI", "DEBOER", "TINY", "SMITTY", "BRONSON", "NOWAK"]
	for q in n:
		var x := _w * (q + 0.5) / n
		detail(true)
		box(x - 0.16, x + 0.16, _h - 0.06, _h - 0.012, _dp, _dp + 0.003, WHITE)
		_word(names[(int(_l.get("theme", 0)) * 3 + q) % 12], x, _h - 0.053, 0.034, _dp + 0.005, BLACK, 0.28)
		detail(false)
		if rng.randf() < 0.24:
			continue
		var s := shift
		thing("fire_coat")
		var coat := _pic("FD_COATS") if rng.randf() < 0.8 else BLACK
		soft(x - 0.20, x + 0.20, 0.80, 1.50, 0.10, 0.32, 0.05, BUNKER_TAN)
		if coat != BLACK:
			print_front(x - 0.185, x + 0.185, 0.84, 1.45, 0.323, coat)
		for side: float in [-1.0, 1.0]:
			inside(Transform3D(Basis(Vector3.BACK, side * 0.10), Vector3(x + side * 0.21, 1.46, 0.20)), func():
				soft(-0.055, 0.055, -0.60, 0.0, -0.07, 0.07, 0.035, BUNKER_TAN)
				soft(-0.058, 0.058, -0.52, -0.45, -0.073, 0.073, 0.02, HIVIS))
		done()
		thing("fire_boots")
		for side: float in [-0.09, 0.09]:
			soft(x + side - 0.06, x + side + 0.06, 0.12, 0.42, 0.18, 0.33, 0.03, BLACK)
			soft(x + side - 0.06, x + side + 0.06, 0.12, 0.20, 0.20, 0.46, 0.03, BLACK)
			soft(x + side - 0.085, x + side + 0.085, 0.36, 0.58, 0.14, 0.37, 0.04, BUNKER_TAN)
		done()
		shift = s
		_leather_hat(Vector3(x, _h - 0.36, _dp * 0.5), RED if q == 0 else (YELLOW if q % 3 else BLACK))


## A helmet with its long brim behind and the shield on the front.
func _leather_hat(p: Vector3, c: Color) -> void:
	thing("fire_helmet")
	turned(p.x, p.z, [Vector2(0.185, p.y), Vector2(0.18, p.y + 0.025), Vector2(0.12, p.y + 0.045), Vector2(0.115, p.y + 0.12), Vector2(0.06, p.y + 0.19), Vector2(0.0, p.y + 0.20)], 12, c, 0.86, 1.12)
	soft(p.x - 0.045, p.x + 0.045, p.y + 0.045, p.y + 0.185, p.z + 0.12, p.z + 0.14, 0.012, _tone(Color(0.88, 0.84, 0.72), K.LEATHER))
	done()


## Packs with a bottle on the back, straps and mask, each in its bracket.
func _fs_packs() -> void:
	var n := maxi(3, roundi(_w / 0.44))
	for y: float in [0.62, 1.45]:
		box(0, _w, y, y + 0.05, 0.02, 0.05, STEEL)
	for x: float in [0.03, _w - 0.07]:
		box(x, x + 0.04, 0, _h, 0, 0.05, STEEL)
	soft(0, _w, 0.10, 0.14, 0, _dp, 0.01, STEEL)
	for x: float in [0.03, _w - 0.07]:
		box(x, x + 0.04, 0, 0.11, _dp - 0.06, _dp - 0.02, STEEL)
	for q in n:
		if rng.randf() < 0.25:
			continue
		var x := _w * (q + 0.5) / n
		thing("air_pack")
		soft(x - 0.13, x + 0.13, 0.70, 1.36, 0.05, 0.09, 0.015, BLACK)
		_bottle(Vector3(x, 0.70, 0.17), 0.075, 0.58)
		for side: float in [-1.0, 1.0]:
			bar([Vector3(x + side * 0.10, 1.34, 0.10), Vector3(x + side * 0.14, 1.20, 0.27), Vector3(x + side * 0.13, 0.95, 0.27), Vector3(x + side * 0.11, 0.76, 0.10)], 0.016, BLACK, 4)
		soft(x - 0.075, x + 0.075, 0.42, 0.60, 0.08, 0.20, 0.04, BLACK)
		soft(x - 0.062, x + 0.062, 0.47, 0.585, 0.17, 0.212, 0.02, _tone(Color(0.35, 0.42, 0.46), K.ENAMEL))
		done()


## A bottle of air standing on its valve's end.
func _bottle(p: Vector3, r: float, h: float) -> void:
	turned(p.x, p.z, [Vector2(0.0, p.y), Vector2(r * 0.7, p.y + 0.02), Vector2(r, p.y + 0.06), Vector2(r, p.y + h - 0.12), Vector2(r * 0.55, p.y + h - 0.05), Vector2(0.025, p.y + h - 0.03), Vector2(0.025, p.y + h)], 10, COMPOSITE)
	turned(p.x, p.z, [Vector2(r + 0.002, p.y + h * 0.40), Vector2(r + 0.002, p.y + h * 0.58)], 10, BLACK)


func _fs_bottles() -> void:
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0, _h, 0, 0.04, FIRE_RED)
		box(x, x + 0.04, 0, 0.62, _dp - 0.04, _dp, FIRE_RED)
		box(x, x + 0.04, 0.02, 0.06, 0, _dp, FIRE_RED)
	var cols := int((_w - 0.10) / 0.20)
	for row in 3:
		var y := 0.18 + row * 0.36
		var z := _dp - 0.02 - row * 0.035
		box(0, _w, y - 0.04, y - 0.015, 0.02, z, STEEL)
		for q in cols:
			if rng.randf() < 0.22:
				continue
			var x := 0.05 + (_w - 0.10) * (q + 0.5) / cols
			thing("air_bottle")
			_wheel(x, y + 0.085, [Vector2(0.0, z - 0.52), Vector2(0.06, z - 0.50), Vector2(0.083, z - 0.45), Vector2(0.083, z - 0.10), Vector2(0.045, z - 0.03), Vector2(0.0, z - 0.02)], COMPOSITE, 9)
			_wheel(x, y + 0.085, [Vector2(0.024, z - 0.03), Vector2(0.024, z + 0.02), Vector2(0.0, z + 0.02)], BLACK, 6)
			done()


## Where bottles are filled: behind a thick door, the gauges over it.
func _fs_fill() -> void:
	var c := _tone(Color(0.24, 0.36, 0.56), K.ENAMEL)
	soft(0, _w, 0.0, 1.02, 0, _dp, 0.02, c)
	soft(0, _w, 1.02, _h, 0, _dp * 0.62, 0.02, c)
	print_front(0.12, _w - 0.12, 1.06, _h - 0.06, _dp * 0.62 + 0.004, _pic("FD_PANEL"))
	soft(0.10, _w * 0.62, 0.22, 0.92, _dp, _dp + 0.03, 0.012, _tone(Color(0.62, 0.64, 0.66), K.BRUSHED))
	detail(true)
	for q in 3:
		_disc(0.10 + (_w * 0.62 - 0.10) * (q + 0.5) / 3.0, 0.57, 0.075, _dp + 0.032, _tone(Color(0.10, 0.12, 0.14), K.ENAMEL), 12)
	box(_w * 0.62 - 0.05, _w * 0.62 - 0.02, 0.45, 0.70, _dp + 0.03, _dp + 0.06, BLACK)
	_word("Air", _w * 0.81, 0.62, 0.16, _dp + 0.003, WHITE, _w * 0.30)
	for q in 5:
		box(_w * 0.68, _w * 0.94, 0.20 + q * 0.06, 0.225 + q * 0.06, _dp, _dp + 0.004, BLACK)
	detail(false)
	bar([Vector3(_w - 0.12, 1.02, _dp - 0.10), Vector3(_w - 0.10, 1.22, _dp - 0.04), Vector3(_w - 0.22, 1.12, _dp + 0.02), Vector3(_w - 0.26, 1.03, _dp - 0.06)], 0.014, BLACK, 5)


# ------------------------------------------------------------------ hoses

## Folded on shelves, the ends to the front.
func _fs_hoses() -> void:
	var c := _tone(Color(0.42, 0.44, 0.48), K.STEEL)
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0, _h, z, z + 0.04, c)
	for k in 4:
		var y := 0.12 + k * 0.46
		box(0, _w, y - 0.04, y, 0, _dp, c)
		if k == 3:
			break
		var n := maxi(3, roundi(_w / 0.46))
		for q in n:
			var gone := rng.randf() < 0.2
			var a := 0.05 + (_w - 0.10) * q / n
			var b := 0.05 + (_w - 0.10) * (q + 1) / n - 0.03
			if gone:
				continue
			var h := rng.randf_range(0.20, 0.36)
			var col := (k + q + int(_l.get("theme", 0))) % 4
			thing("fire_hose")
			soft(a, b, y, y + h, 0.04, _dp - 0.05, 0.03, _hose_tone(col))
			patch(a + 0.015, b - 0.015, y + 0.01, y + h - 0.01, _dp - 0.048, _pic("FD_FOLDS"), 0.02 + col * 0.246, 0.24 + col * 0.246, 0.0, minf(1.0, h * 2.2))
			done()


## Rolled up and standing side by side.
func _fs_rolls() -> void:
	var c := FIRE_RED
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0, _h, 0, 0.04, c)
		box(x, x + 0.04, 0, _h, _dp - 0.04, _dp, c)
	var n := int((_w - 0.10) / 0.11)
	for k in 3:
		var y := 0.12 + k * 0.62
		for z: float in [0.08, _dp - 0.12]:
			box(0, _w, y - 0.03, y, z, z + 0.04, c)
		for q in n:
			if rng.randf() < 0.3:
				continue
			var x := 0.05 + (_w - 0.10) * (q + 0.5) / n
			var r := rng.randf_range(0.185, 0.215)
			thing("fire_hose")
			inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, y + r, _dp * 0.5)), func():
				_wheel(0, 0, [Vector2(0.03, -0.034), Vector2(r, -0.034), Vector2(r, 0.034), Vector2(0.03, 0.034)], _hose_tone(q / 2 + k), 10))
			done()
			detail(true)
			soft(x - 0.03, x + 0.03, y + 0.02, y + 0.09, _dp * 0.5 + r - 0.05, _dp * 0.5 + r + 0.02, 0.01, BRASS)
			detail(false)


## From a rail near the ceiling, the wet ends down.
func _fs_drying() -> void:
	for x: float in [0.02, _w - 0.06]:
		box(x, x + 0.04, 0, _h, 0, 0.04, STEEL)
		box(x, x + 0.04, 0, 0.04, 0, _dp, STEEL)
		box(x, x + 0.04, _h - 0.04, _h, 0, _dp * 0.6, STEEL)
	rod(Vector3(0.02, _h - 0.06, _dp * 0.5), Vector3(_w - 0.02, _h - 0.06, _dp * 0.5), 0.03, STEEL, 8)
	var n := int(_w / 0.20)
	for q in n:
		if rng.randf() < 0.15:
			continue
		var x := 0.10 + (_w - 0.20) * (q + 0.5) / n
		var low := rng.randf_range(0.12, 0.5)
		var c := _hose_tone(q / 2)
		for z: float in [_dp * 0.5 - 0.055, _dp * 0.5 + 0.04]:
			soft(x - 0.055, x + 0.055, low if z > _dp * 0.5 else low + 0.25, _h - 0.05, z, z + 0.016, 0.006, c)
		soft(x - 0.055, x + 0.055, _h - 0.05, _h - 0.02, _dp * 0.5 - 0.055, _dp * 0.5 + 0.056, 0.012, c)
		rod(Vector3(x, low - 0.07, _dp * 0.5 + 0.048), Vector3(x, low + 0.02, _dp * 0.5 + 0.048), 0.034, BRASS, 8)


# ------------------------------------------------------------------ machines

func _fs_extractor() -> void:
	soft(0, _w, 0.0, _h, 0, _dp, 0.03, BARE)
	var m := _w * 0.5
	_wheel(m, 0.76, [Vector2(0.34, _dp - 0.01), Vector2(0.34, _dp + 0.03), Vector2(0.25, _dp + 0.05), Vector2(0.24, _dp + 0.02)], _tone(Color(0.44, 0.46, 0.48), K.BRUSHED), 18)
	_disc(m, 0.76, 0.245, _dp + 0.024, _tone(Color(0.10, 0.13, 0.15), K.ENAMEL), 18)
	detail(true)
	soft(m - 0.12, m + 0.10, 0.62, 0.78, _dp + 0.024, _dp + 0.034, 0.03, BUNKER_TAN)
	soft(m - 0.10, m + 0.12, 0.68, 0.71, _dp + 0.034, _dp + 0.038, 0.004, HIVIS)
	box(m + 0.29, m + 0.33, 0.66, 0.86, _dp + 0.03, _dp + 0.06, BLACK)
	box(0.08, _w - 0.08, _h - 0.28, _h - 0.08, _dp, _dp + 0.006, BLACK)
	for q in 4:
		_disc(0.18 + q * 0.09, _h - 0.18, 0.022, _dp + 0.008, [GREEN, YELLOW, ALARM, WHITE][q], 8)
	_word("Not for chili", m, 0.20, 0.055, _dp + 0.003, _tone(Color(0.66, 0.12, 0.10), K.PAINT), _w * 0.8)
	detail(false)


## Warm air blows through the coats that hang on it.
func _fs_dryer() -> void:
	soft(0.05, _w - 0.05, 0.0, 0.42, 0.05, _dp - 0.05, 0.02, FIRE_RED)
	detail(true)
	for q in 5:
		box(0.14, _w * 0.45, 0.10 + q * 0.05, 0.12 + q * 0.05, _dp - 0.05, _dp - 0.046, BLACK)
	_disc(_w * 0.72, 0.22, 0.05, _dp - 0.045, WHITE, 12)
	detail(false)
	for q in 3:
		var x := _w * (q + 0.5) / 3.0
		rod(Vector3(x, 0.40, _dp * 0.5), Vector3(x, _h - 0.16, _dp * 0.5), 0.022, BARE, 7)
		bar([Vector3(x - 0.17, 1.38, _dp * 0.5), Vector3(x, 1.50, _dp * 0.5), Vector3(x + 0.17, 1.38, _dp * 0.5)], 0.018, BARE, 6)
		if rng.randf() < 0.75:
			thing("fire_coat")
			soft(x - 0.19, x + 0.19, 0.72, 1.46, _dp * 0.5 - 0.10, _dp * 0.5 + 0.10, 0.06, BUNKER_TAN)
			for y: float in [0.80, 1.14]:
				soft(x - 0.195, x + 0.195, y, y + 0.06, _dp * 0.5 - 0.105, _dp * 0.5 + 0.105, 0.03, HIVIS)
			done()
		_leather_hat(Vector3(x, _h - 0.20, _dp * 0.5), YELLOW)


# ------------------------------------------------------------------ tools

## Axes, bars that open any door, long hooks. The most useful wall in the state.
func _fs_irons() -> void:
	box(0, _w, 0, _h, 0, 0.02, _tone(Color(0.62, 0.48, 0.32), K.PINE))
	for y: float in [0.22, 0.86]:
		box(0, _w, y, y + 0.04, 0.02, 0.06, FIRE_RED)
	var n := maxi(5, roundi(_w / 0.22))
	for q in n:
		var x := _w * (q + 0.5) / n
		if rng.randf() < 0.20:
			detail(true)
			box(x - 0.012, x + 0.012, 0.10, _h - 0.12, 0.021, 0.023, BLACK, FRONT)          # its painted shape
			detail(false)
			continue
		match q % 3:
			0:
				thing("fire_axe")
				rod(Vector3(x, 0.08, 0.075), Vector3(x, 0.98, 0.075), 0.017, YELLOW, 6)
				soft(x - 0.03, x + 0.05, 0.90, 1.00, 0.055, 0.095, 0.008, RED)
				soft(x + 0.045, x + 0.105, 0.86, 1.04, 0.065, 0.085, 0.004, STEEL)
				soft(x - 0.09, x - 0.025, 0.93, 0.965, 0.065, 0.085, 0.004, STEEL)
				done()
			1:
				thing("pry_bar")
				rod(Vector3(x, 0.12, 0.075), Vector3(x, 0.96, 0.075), 0.014, STEEL, 6)
				soft(x - 0.02, x + 0.10, 0.94, 0.97, 0.06, 0.09, 0.004, STEEL)
				rod(Vector3(x, 0.92, 0.075), Vector3(x - 0.09, 0.95, 0.075), 0.010, STEEL, 5)
				soft(x - 0.035, x + 0.035, 0.06, 0.15, 0.065, 0.085, 0.004, STEEL)
				done()
			_:
				rod(Vector3(x, 0.02, 0.075), Vector3(x, 1.08, 0.075), 0.016, _tone(Color(0.80, 0.70, 0.40), K.PLASTIC), 6)
				rod(Vector3(x, 1.06, 0.075), Vector3(x, 1.15, 0.075), 0.010, STEEL, 5)
				rod(Vector3(x, 1.06, 0.075), Vector3(x + 0.05, 1.10, 0.075), 0.009, STEEL, 5)


func _fs_ladders() -> void:
	for x: float in [_w * 0.18, _w * 0.80]:
		box(x, x + 0.05, 0.0, _h, 0, 0.03, STEEL)
		for y: float in [0.0, 0.50]:
			box(x, x + 0.05, y, y + 0.03, 0.03, _dp, STEEL)
			box(x, x + 0.05, y, y + 0.09, _dp - 0.02, _dp, STEEL)
	for k in 2:
		var y := 0.03 + k * 0.50
		var from := 0.0 if k == 0 else _w * 0.10
		var to := _w if k == 0 else _w * 0.92
		for z: float in [y, y + 0.36]:
			soft(from, to, z, z + 0.055, 0.05, _dp - 0.04, 0.008, LADDER)
		var n := int((to - from) / 0.35)
		for q in n:
			var x := from + (to - from) * (q + 0.5) / n
			rod(Vector3(x, y + 0.05, _dp * 0.5), Vector3(x, y + 0.37, _dp * 0.5), 0.016, LADDER, 6)
		for x: float in [from, to - 0.16]:
			soft(x, x + 0.16, y - 0.002, y + 0.417, 0.048, _dp - 0.038, 0.01, _hue(K.PAINT))


func _fs_medbags() -> void:
	var c := _tone(Color(0.62, 0.63, 0.65), K.STEEL)
	for x: float in [0.0, _w - 0.035]:
		for z: float in [0.0, _dp - 0.035]:
			box(x, x + 0.035, 0, _h, z, z + 0.035, c)
	for k in 4:
		var y := 0.10 + k * 0.58
		box(0, _w, y - 0.03, y, 0, _dp, c)
		if k == 3:
			break
		var n := 2 if _w < 1.25 else 3
		for q in n:
			if rng.randf() < 0.25:
				continue
			var x := 0.05 + (_w - 0.10) * (q + 0.5) / n
			var r := (_w - 0.14) / n * 0.44
			var h := rng.randf_range(0.26, 0.34)
			var col: Color = [Color(0.82, 0.32, 0.10), Color(0.70, 0.13, 0.11), Color(0.16, 0.34, 0.60), Color(0.14, 0.15, 0.17)][(k + q) % 4]
			thing("trauma_bag")
			soft(x - r, x + r, y, y + h, 0.06, _dp - 0.05, 0.04, _tone(col, K.CLOTH))
			soft(x - r - 0.003, x + r + 0.003, y + h * 0.46, y + h * 0.56, 0.055, _dp - 0.045, 0.01, _tone(Color(0.80, 0.82, 0.82), K.CLOTH))
			bar([Vector3(x - r * 0.4, y + h, _dp * 0.5), Vector3(x - r * 0.3, y + h + 0.07, _dp * 0.5), Vector3(x + r * 0.3, y + h + 0.07, _dp * 0.5), Vector3(x + r * 0.4, y + h, _dp * 0.5)], 0.011, BLACK, 5)
			box(x - 0.018, x + 0.018, y + h * 0.10, y + h * 0.42, _dp - 0.05, _dp - 0.042, WHITE)
			box(x - 0.055, x + 0.055, y + h * 0.21, y + h * 0.32, _dp - 0.05, _dp - 0.041, WHITE)
			done()


func _fs_foam() -> void:
	for q in 4:
		box(0.0, _w, 0.10, 0.125, q * (_dp - 0.12) / 3.0, q * (_dp - 0.12) / 3.0 + 0.12, _tone(Color(0.66, 0.52, 0.34), K.PINE))
	for q in 3:
		box(q * (_w - 0.10) / 2.0, q * (_w - 0.10) / 2.0 + 0.10, 0.0, 0.10, 0, _dp, _tone(Color(0.60, 0.46, 0.30), K.PINE))
	for k in 2:
		for q in 6:
			if k == 1 and rng.randf() < 0.45:
				continue
			var x := _w * (q % 3 + 0.5) / 3.0
			var z := _dp * (q / 3 + 0.5) / 2.0
			var y := 0.125 + k * 0.40
			var c := _tone(Color(0.20, 0.42, 0.66) if (q + k) % 4 else Color(0.86, 0.86, 0.82), K.PLASTIC)
			turned(x, z, [Vector2(0.14, y), Vector2(0.158, y + 0.34), Vector2(0.168, y + 0.34), Vector2(0.168, y + 0.385), Vector2(0.0, y + 0.385)], 12, c)
			detail(true)
			soft(x - 0.07, x + 0.07, y + 0.12, y + 0.26, z + 0.13, z + 0.158, 0.01, WHITE)
			detail(false)


func _fs_cones() -> void:
	for k in 2:
		var x := 0.20 + k * 0.42
		soft(x - 0.19, x + 0.19, 0.0, 0.03, _dp * 0.5 - 0.19, _dp * 0.5 + 0.19, 0.01, BLACK)
		for q in (5 if k == 0 else 3):
			var y := 0.03 + q * 0.08
			turned(x, _dp * 0.5, [Vector2(0.15, y), Vector2(0.03, y + 0.66), Vector2(0.0, y + 0.66)], 10, _tone(Color(0.90, 0.34, 0.08), K.PLASTIC))
			if q == (4 if k == 0 else 2):
				turned(x, _dp * 0.5, [Vector2(0.105, y + 0.26), Vector2(0.075, y + 0.42)], 10, WHITE)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(_w - 0.36, 0.0, _dp * 0.62)), func():
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0, 0.62, 0)), func(): soft(-0.25, 0.25, -0.25, 0.25, -0.008, 0.008, 0.004, _tone(Color(0.92, 0.38, 0.46), K.PAINT)))
		_word("Fire", 0.0, 0.62, 0.10, 0.012, BLACK, 0.40)
		_word("no, really", 0.0, 0.52, 0.05, 0.012, BLACK, 0.40))


func _fs_extinguishers() -> void:
	box(0, _w, 0.0, 0.05, 0.02, _dp - 0.02, STEEL)
	box(0, _w, 0.34, 0.37, _dp - 0.05, _dp - 0.02, STEEL)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, 0.37, 0.02, _dp - 0.02, STEEL)
	var n := int(_w / 0.21)
	for q in n:
		if rng.randf() < 0.3:
			continue
		var x := _w * (q + 0.5) / n
		var c := RED if q % 4 else BARE
		thing("extinguisher")
		turned(x, _dp * 0.45, [Vector2(0.07, 0.05), Vector2(0.075, 0.08), Vector2(0.075, 0.42), Vector2(0.05, 0.48), Vector2(0.02, 0.50), Vector2(0.02, 0.54), Vector2(0.0, 0.54)], 10, c)
		soft(x - 0.02, x + 0.09, 0.545, 0.565, _dp * 0.45 - 0.015, _dp * 0.45 + 0.015, 0.005, BLACK)
		bar([Vector3(x - 0.02, 0.53, _dp * 0.45), Vector3(x - 0.09, 0.46, _dp * 0.45 + 0.03), Vector3(x - 0.085, 0.20, _dp * 0.45 + 0.04)], 0.011, BLACK, 5)
		done()


## From the hole in the ceiling to the mat.
func _fs_pole() -> void:
	var top := maxf(float(_l.get("room", _h)), _h)
	var m := _w * 0.5
	turned(m, _dp * 0.5, [Vector2(0.62, 0.0), Vector2(0.64, 0.05), Vector2(0.58, 0.12), Vector2(0.0, 0.12)], 16, _tone(Color(0.14, 0.16, 0.20), K.LEATHER))
	turned(m, _dp * 0.5, [Vector2(0.30, 0.122), Vector2(0.0, 0.122)], 16, _hue(K.LEATHER))
	rod(Vector3(m, 0.1, _dp * 0.5), Vector3(m, top - 0.005, _dp * 0.5), 0.042, _tone(Color(0.82, 0.64, 0.28), K.BRUSHED), 10)
	turned(m, _dp * 0.5, [Vector2(0.50, top - 0.012), Vector2(0.60, top - 0.10), Vector2(0.62, top - 0.012)], 18, _tone(Color(0.82, 0.64, 0.28), K.BRUSHED))
	turned(m, _dp * 0.5, [Vector2(0.0, top - 0.010), Vector2(0.52, top - 0.011)], 18, BLACK)
	rod(Vector3(m, 0.12, _dp * 0.5), Vector3(m, 0.18, _dp * 0.5), 0.07, BRASS, 10)
	bump(m - 0.06, m + 0.06, 0, minf(top, 2.4), _dp * 0.5 - 0.06, _dp * 0.5 + 0.06)


## Who is in and who is out: a tag for each on two rows of hooks.
func _fs_board() -> void:
	box(0, _w, 0, _h, 0, 0.018, PLANK)
	_word("In", _w * 0.25, _h - 0.13, 0.07, 0.020, WHITE)
	_word("Out", _w * 0.75, _h - 0.13, 0.07, 0.020, WHITE)
	detail(true)
	box(_w * 0.5 - 0.004, _w * 0.5 + 0.004, 0.05, _h - 0.05, 0.018, 0.021, WHITE)
	for side in 2:
		for q in 12:
			var x := _w * 0.5 * side + _w * 0.5 * (q % 4 + 0.5) / 4.0
			var y := _h - 0.20 - (q / 4) * 0.17
			_ball(Vector3(x, y, 0.024), 0.008, BRASS)
			if rng.randf() < (0.15 if side == 0 else 0.7):
				soft(x - 0.028, x + 0.028, y - 0.09, y - 0.01, 0.02, 0.026, 0.004, [RED, WHITE, YELLOW][q % 3])
	detail(false)


# ------------------------------------------------------------------ where the crew lives

## Built by somebody of the crew: thick planks, the badge in the middle, initials along the edge.
func _fs_table() -> void:
	soft(0, _w, _h - 0.07, _h, 0, _dp, 0.02, PLANK)
	for x: float in [_w * 0.14, _w * 0.86]:
		soft(x - 0.06, x + 0.06, 0.0, 0.07, 0.08, _dp - 0.08, 0.01, PLANK.darkened(0.25))
		soft(x - 0.05, x + 0.05, 0.07, _h - 0.07, _dp * 0.5 - 0.16, _dp * 0.5 + 0.16, 0.012, PLANK.darkened(0.15))
	box(_w * 0.14, _w * 0.86, 0.24, 0.32, _dp * 0.5 - 0.025, _dp * 0.5 + 0.025, PLANK.darkened(0.25))
	var r := minf(_dp * 0.36, 0.38)
	detail(true)
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.5, _h + 0.003, _dp * 0.5)), func(): _round_print(r, _pic("FD_BADGE")))
	detail(false)
	bump(0, _w, 0, _h, 0, _dp)
	for q in maxi(1, int(_w / 0.8)):
		if rng.randf() < 0.55:
			var x := _w * (q + rng.randf_range(0.3, 0.7)) / maxi(1, int(_w / 0.8))
			var z: float = _dp * [0.2, 0.8][rng.randi() % 2]
			thing("mug")
			turned(x, z, [Vector2(0.036, _h), Vector2(0.04, _h + 0.09), Vector2(0.034, _h + 0.09), Vector2(0.032, _h + 0.02)], 9, [RED, WHITE, BLACK][rng.randi() % 3])
			done()


## The middle of a picture, cut out as a disc of radius r round the origin that looks to the front.
func _round_print(r: float, pic: Color) -> void:
	var keep := shift
	shift = Vector2.ZERO
	for q in 20:
		var a := Vector2.from_angle(TAU * q / 20.0)
		var b := Vector2.from_angle(TAU * (q + 1) / 20.0)
		quad(Vector3.ZERO, Vector3(a.x, a.y, 0) * r, Vector3(b.x, b.y, 0) * r, Vector3.ZERO, Vector3.BACK, pic, Vector2(0.5, 0.5), Vector2(0.5, 0.5) + a * 0.5, Vector2(0.5, 0.5) + b * 0.5, Vector2(0.5, 0.5))
	shift = keep


## Big, brown, and nobody but the captain may sit in the middle one.
func _fs_recliner() -> void:
	var c := _tone([Color(0.30, 0.19, 0.13), Color(0.16, 0.15, 0.15), Color(0.42, 0.12, 0.10)][int(_l.get("theme", 0)) % 3], K.LEATHER)
	soft(0.02, _w - 0.02, 0.06, 0.34, 0.12, _dp - 0.06, 0.04, c.darkened(0.15))
	soft(0.0, 0.19, 0.10, 0.62, 0.10, _dp - 0.03, 0.07, c)
	soft(_w - 0.19, _w, 0.10, 0.62, 0.10, _dp - 0.03, 0.07, c)
	soft(0.18, _w - 0.18, 0.30, 0.48, 0.24, _dp, 0.07, c.lightened(0.04))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0.0, 0.42, 0.30)), func():
		soft(0.15, _w - 0.15, 0.0, 0.34, -0.18, 0.04, 0.08, c)
		soft(0.15, _w - 0.15, 0.32, 0.64, -0.18, 0.06, 0.08, c.lightened(0.03)))
	soft(0.20, _w - 0.20, 0.10, 0.30, _dp - 0.07, _dp - 0.01, 0.03, c)
	detail(true)
	box(_w - 0.004, _w + 0.02, 0.30, 0.42, _dp * 0.6, _dp * 0.6 + 0.03, PLANK)
	if _w > 0.4 and rng.randf() < 0.4:
		_disc(_w * 0.5, 0.86, 0.075, 0.21, _hue(K.CLOTH), 12)
	detail(false)


## One bed with drawers under it. Whoever leaves for a fire doesn't make it.
func _fs_bunk() -> void:
	var c := _tone(Color(0.50, 0.33, 0.20), K.OAK)
	soft(0, _w, 0.05, 0.36, 0.03, _dp, 0.01, c)
	soft(0, _w, 0.0, 1.05, 0.0, 0.04, 0.01, c)
	detail(true)
	for q in 2:
		var a := 0.05 + (_w - 0.10) * q / 2.0
		box(a + 0.01, a + (_w - 0.10) / 2.0 - 0.01, 0.09, 0.32, _dp, _dp + 0.012, c.lightened(0.06))
		_ball(Vector3(a + (_w - 0.10) / 4.0, 0.21, _dp + 0.02), 0.014, BRASS)
	detail(false)
	soft(0.02, _w - 0.02, 0.36, 0.56, 0.05, _dp - 0.02, 0.05, LINEN)
	soft(0.14, _w - 0.14, 0.54, 0.66, 0.10, 0.48, 0.05, LINEN.lightened(0.03))
	var w := _tone([Color(0.44, 0.13, 0.11), Color(0.18, 0.24, 0.38), Color(0.40, 0.41, 0.40)][int(_l.get("theme", 0)) % 3], K.KNIT)
	if rng.randf() < 0.5:
		soft(0.0, _w, 0.30, 0.585, 0.62, _dp + 0.004, 0.05, w)
		soft(-0.002, _w + 0.002, 0.40, 0.592, 0.62, 0.80, 0.04, LINEN)
	else:
		soft(0.0, _w * 0.75, 0.42, 0.60, _dp * 0.55, _dp + 0.01, 0.05, w)                # thrown back
		soft(_w * 0.10, _w * 0.95, 0.54, 0.70, _dp * 0.42, _dp * 0.62, 0.07, w.lightened(0.04))


func _fs_lockers() -> void:
	var n := maxi(2, roundi(_w / 0.6))
	var c := _hue(K.STEEL).darkened(0.12)
	soft(0, _w, 0.0, _h, 0, _dp - 0.02, 0.008, c)
	for q in n:
		var a := _w * q / n
		var b := _w * (q + 1) / n
		soft(a + 0.008, b - 0.008, 0.09, _h - 0.02, _dp - 0.02, _dp, 0.006, c.lightened(0.07))
		detail(true)
		for k in 4:
			box(a + 0.12, b - 0.12, _h - 0.16 - k * 0.035, _h - 0.145 - k * 0.035, _dp, _dp + 0.003, BLACK)
		box(b - 0.09, b - 0.06, 0.92, 1.08, _dp, _dp + 0.02, BARE)
		box(a + 0.17, b - 0.17, _h - 0.40, _h - 0.33, _dp, _dp + 0.004, WHITE)
		if rng.randf() < 0.35:
			_disc((a + b) * 0.5, 1.28, 0.09, _dp + 0.004, [YELLOW, WHITE, HIVIS][rng.randi() % 3], 10)
		detail(false)


func _fs_dogbed() -> void:
	var c := _hue(K.CLOTH)
	soft(0.0, _w * 0.74, 0.0, 0.22, 0.0, _dp, 0.09, c)
	soft(0.12, _w * 0.74 - 0.12, 0.10, 0.225, 0.14, _dp - 0.02, 0.05, LINEN.darkened(0.12))
	for z: float in [0.16, 0.46]:
		turned(_w - 0.13, z, [Vector2(0.12, 0.0), Vector2(0.10, 0.07), Vector2(0.085, 0.07), Vector2(0.07, 0.02), Vector2(0.0, 0.02)], 12, BARE)
	detail(true)
	soft(_w * 0.40, _w * 0.56, 0.225, 0.255, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, 0.012, WHITE)
	for x: float in [_w * 0.40, _w * 0.56]:
		for z: float in [-0.02, 0.02]:
			_ball(Vector3(x, 0.24, _dp * 0.5 + z), 0.022, WHITE)
	detail(false)


## First place, eleven years in a row, on a column of its own.
func _fs_chili() -> void:
	var m := _w * 0.5
	soft(0.04, _w - 0.04, 0.0, 0.90, 0.04, _dp - 0.04, 0.012, PLANK)
	soft(0.0, _w, 0.90, 0.95, 0.0, _dp, 0.012, PLANK.darkened(0.2))
	detail(true)
	_word("Chili", m, 0.62, 0.09, _dp - 0.037, _tone(Color(0.84, 0.68, 0.32), K.BRUSHED), _w * 0.7)
	_word("Champions", m, 0.50, 0.06, _dp - 0.037, _tone(Color(0.84, 0.68, 0.32), K.BRUSHED), _w * 0.7)
	detail(false)
	thing("trophy_cup")
	turned(m, _dp * 0.5, [Vector2(0.10, 0.95), Vector2(0.10, 1.01), Vector2(0.03, 1.05), Vector2(0.025, 1.14), Vector2(0.11, 1.20), Vector2(0.15, 1.30), Vector2(0.14, 1.40), Vector2(0.12, 1.40), Vector2(0.11, 1.32), Vector2(0.0, 1.30)], 12, GILDED)
	for side: float in [-1.0, 1.0]:
		bar([Vector3(m + side * 0.14, 1.36, _dp * 0.5), Vector3(m + side * 0.21, 1.33, _dp * 0.5), Vector3(m + side * 0.19, 1.24, _dp * 0.5), Vector3(m + side * 0.10, 1.20, _dp * 0.5)], 0.012, GILDED, 5)
	done()


# ------------------------------------------------------------------ for visitors

func _fs_bell() -> void:
	var m := _w * 0.5
	soft(0.0, _w, 0.0, 0.12, 0.04, _dp - 0.04, 0.02, PLANK)
	for x: float in [0.06, _w - 0.06]:
		soft(x - 0.035, x + 0.035, 0.12, _h - 0.10, _dp * 0.5 - 0.04, _dp * 0.5 + 0.04, 0.01, PLANK)
	rod(Vector3(0.03, _h - 0.16, _dp * 0.5), Vector3(_w - 0.03, _h - 0.16, _dp * 0.5), 0.022, STEEL, 7)
	turned(m, _dp * 0.5, [Vector2(0.0, _h - 0.17), Vector2(0.08, _h - 0.19), Vector2(0.13, _h - 0.27), Vector2(0.155, _h - 0.42), Vector2(0.21, _h - 0.54), Vector2(0.19, _h - 0.54), Vector2(0.0, _h - 0.34)], 14, GILDED)
	_ball(Vector3(m, _h - 0.54, _dp * 0.5), 0.035, STEEL)
	rod(Vector3(m, _h - 0.52, _dp * 0.5), Vector3(m, _h - 0.80, _dp * 0.5), 0.010, _hose_tone(0), 5)


## Two tall wheels and a drum of leather hose between them, pulled by people.
func _fs_handcart() -> void:
	var y := 0.62
	var x := _w * 0.60
	var red := _hue(K.ENAMEL)
	for z: float in [0.08, _dp - 0.12]:
		_wheel(x, y, [Vector2(0.62, z), Vector2(0.62, z + 0.045), Vector2(0.56, z + 0.045), Vector2(0.56, z), Vector2(0.62, z)], red, 20)
		for q in 10:
			var a := TAU * q / 10.0
			rod(Vector3(x, y, z + 0.022), Vector3(x + cos(a) * 0.57, y + sin(a) * 0.57, z + 0.022), 0.016, red, 5)
		_wheel(x, y, [Vector2(0.0, z - 0.03), Vector2(0.07, z - 0.03), Vector2(0.07, z + 0.07), Vector2(0.0, z + 0.07)], GILDED, 10)
	_wheel(x, y, [Vector2(0.0, 0.17), Vector2(0.40, 0.17), Vector2(0.40, 0.20), Vector2(0.30, 0.21), Vector2(0.30, _dp - 0.25), Vector2(0.40, _dp - 0.24), Vector2(0.40, _dp - 0.21), Vector2(0.0, _dp - 0.21)], _tone(Color(0.46, 0.30, 0.18), K.LEATHER), 16)
	for z: float in [0.24, _dp - 0.28]:
		bar([Vector3(x + 0.2, y, z), Vector3(_w * 0.25, y - 0.04, z), Vector3(0.05, 0.30, lerpf(z, _dp * 0.5, 0.5))], 0.026, red, 6)
	rod(Vector3(0.05, 0.30, _dp * 0.5 - 0.30), Vector3(0.05, 0.30, _dp * 0.5 + 0.30), 0.024, PLANK, 7)
	rod(Vector3(0.12, 0.0, _dp * 0.5), Vector3(0.16, 0.36, _dp * 0.5), 0.018, STEEL, 6)
	for z: float in [0.30, _dp - 0.34]:
		rod(Vector3(x + 0.30, y + 0.34, z), Vector3(x + 0.62, y + 0.60, z), 0.022, BRASS, 7)


## Every child in town has a picture with it. Spots, because of the dog.
func _fs_hydrant() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	turned(m, z, [Vector2(0.17, 0.0), Vector2(0.17, 0.05), Vector2(0.115, 0.06), Vector2(0.115, 0.52), Vector2(0.15, 0.53), Vector2(0.15, 0.58), Vector2(0.12, 0.66), Vector2(0.06, 0.74), Vector2(0.035, 0.76), Vector2(0.035, 0.82), Vector2(0.0, 0.82)], 12, WHITE)
	for side: float in [-1.0, 1.0]:
		rod(Vector3(m + side * 0.10, 0.44, z), Vector3(m + side * 0.20, 0.44, z), 0.055, WHITE, 8)
		rod(Vector3(m + side * 0.19, 0.44, z), Vector3(m + side * 0.215, 0.44, z), 0.066, RED, 6)
	rod(Vector3(m, 0.38, z + 0.10), Vector3(m, 0.38, z + 0.19), 0.075, WHITE, 8)
	rod(Vector3(m, 0.38, z + 0.18), Vector3(m, 0.38, z + 0.21), 0.088, RED, 6)
	detail(true)
	for q in 9:
		var a := q * 2.4
		_ball(Vector3(m + cos(a) * 0.102, 0.12 + q * 0.045, z + sin(a) * 0.102), 0.026, BLACK)
	detail(false)


func _fs_hats() -> void:
	for y: float in [0.0, 0.36]:
		soft(0, _w, y, y + 0.03, 0, _dp, 0.008, PLANK)
	for x: float in [0.04, _w - 0.07]:
		box(x, x + 0.03, 0.0, _h, 0, 0.03, PLANK)
	var n := maxi(3, int(_w / 0.36))
	for k in 2:
		for q in n:
			if rng.randf() < 0.15:
				continue
			_leather_hat(Vector3(_w * (q + 0.5) / n, 0.03 + k * 0.36, _dp * 0.48), [BLACK, RED, _tone(Color(0.40, 0.26, 0.16), K.LEATHER), WHITE, YELLOW][rng.randi() % 5])


func _fs_callbox() -> void:
	var m := _w * 0.5
	soft(0.0, _w, 0.0, _h - 0.12, 0, _dp - 0.02, 0.012, RED)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func(): plate([Vector2(0.0, -(_h - 0.12)), Vector2(_w, -(_h - 0.12)), Vector2(m, -_h)], 0.0, _dp - 0.02, RED))
	soft(0.05, _w - 0.05, 0.06, _h - 0.17, _dp - 0.02, _dp, 0.008, RED.lightened(0.08))
	detail(true)
	_word("Fire", m, _h - 0.25, 0.055, _dp + 0.002, WHITE, _w * 0.6)
	box(m - 0.05, m + 0.05, 0.13, 0.16, _dp, _dp + 0.03, WHITE)
	_word("Pull", m, 0.19, 0.032, _dp + 0.002, WHITE, _w * 0.5)
	detail(false)


## "Station 5" in letters of brass on a board in the color of the engines.
func _fs_name() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.015, 0.012, PLANK.darkened(0.2))
	soft(0.03, _w - 0.03, 0.03, _h - 0.03, _dp - 0.02, _dp - 0.008, 0.006, _hue(K.PAINT))
	var gold := _tone(Color(0.90, 0.76, 0.42), K.PAINT)
	var site: Dictionary = _l.get("site", {})
	var lines_ := FireExterior.lettering(site)
	_word(lines_[0], _w * 0.5, _h * 0.46, _h * 0.34, _dp - 0.006, gold, _w * 0.86)
	_word(lines_[1], _w * 0.5, _h * 0.17, _h * 0.17, _dp - 0.006, gold, _w * 0.80)


# ------------------------------------------------------------------ pictures

func _fs_callscreen() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.004, 0.012, BLACK)
	print_front(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, _pic((_d.get("which", ["FD_TURNOUT"]) as Array)[0]))


## Cut round, on a disc of wood.
func _fs_emblem() -> void:
	var before: Variant = _l.get("emblem", "")
	_l["emblem"] = _d.which[0]
	_pd_emblem()
	if before == "":
		_l.erase("emblem")
	else:
		_l["emblem"] = before
