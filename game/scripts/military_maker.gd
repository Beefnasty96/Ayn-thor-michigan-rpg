class_name MilitaryMaker
extends FireMaker
## Builds the designs of FurnitureMilitary: bunks, field gear, crates with stenciled letters, radios, and whole aircraft for the hangars
## (MilitaryThings). Knows everything the makers before it do. The look has "hue", "hue2" and "ink", the colors of the branch, "site" (its
## line in the data, Military) and "room", how high the room is.

const DRAB := Color(0.31, 0.33, 0.21, K.CLOTH / 255.0)
const DRAB_PAINT := Color(0.30, 0.32, 0.20, K.PAINT / 255.0)
const SAND := Color(0.62, 0.54, 0.40, K.CLOTH / 255.0)
const BLANKET := Color(0.30, 0.33, 0.22, K.KNIT / 255.0)
const BUNK_STEEL := Color(0.42, 0.40, 0.33, K.PAINT / 255.0)
const PLY := Color(0.66, 0.52, 0.34, K.PINE / 255.0)
const STENCIL := Color(0.92, 0.82, 0.36, K.PAINT / 255.0)
const NYLON := Color(0.90, 0.36, 0.10, K.CLOTH / 255.0)
const SLOGANS := [["POLICE YOUR AREA"], ["HURRY UP AND WAIT"], ["LOOK SHARP", "DOOR OPENS OUT"], ["SAFETY IS NO ACCIDENT"], ["DID YOU SIGN FOR IT?"], ["IF IT MOVES SALUTE IT", "IF NOT PAINT IT"], ["LOOSE LIPS", "BITE QUICK"], ["CLEAN IT AGAIN"], ["ONE TEAM ONE BATHROOM"]]
const WARNINGS := [["AUTHORIZED", "PERSONNEL ONLY"], ["CONTROLLED", "AREA"], ["NO HATS", "INDOORS"], ["EAR PROTECTION", "REQUIRED"], ["DO NOT TOUCH", "THIS MEANS YOU"], ["CLEAR ALL", "WEAPONS HERE"], ["NO SALUTE", "AREA"]]
const LEADERS := ["COMMANDER", "DEPUTY", "SGT MAJOR", "SUPPLY", "THE COOK"]


# ------------------------------------------------------------------ beds

func _army_mattress(y: float, made: bool) -> void:
	soft(0.04, _w - 0.04, y, y + 0.14, 0.07, _dp - 0.06, 0.05, LINEN)
	soft(0.16, _w - 0.16, y + 0.12, y + 0.22, 0.10, 0.44, 0.05, LINEN.lightened(0.03))
	if made:
		soft(0.025, _w - 0.025, y - 0.03, y + 0.155, 0.56, _dp - 0.05, 0.04, BLANKET)
		soft(0.024, _w - 0.024, y + 0.05, y + 0.160, 0.56, 0.74, 0.03, LINEN)
	else:
		soft(0.06, _w * 0.80, y + 0.05, y + 0.20, _dp * 0.55, _dp - 0.05, 0.06, BLANKET)


func _bed_frame(y: float, high: float) -> void:
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0, high, z, z + 0.04, BUNK_STEEL, SIDES | TOP)
		box(x + 0.005, x + 0.035, y - 0.05, y, 0.04, _dp - 0.04, BUNK_STEEL)
	for z: float in [0.02, _dp - 0.02]:
		rod(Vector3(0.02, high - 0.03, z), Vector3(_w - 0.02, high - 0.03, z), 0.018, BUNK_STEEL, 6)
		detail(true)
		for q in range(1, 5):
			rod(Vector3(_w * q / 5.0, y, z), Vector3(_w * q / 5.0, high - 0.03, z), 0.009, BUNK_STEEL, 5)
		detail(false)
	flat(0.03, _w - 0.03, 0.04, _dp - 0.04, y - 0.01, _tone(Color(0.60, 0.60, 0.57), K.MESH))
	flat(0.03, _w - 0.03, 0.04, _dp - 0.04, y - 0.012, _tone(Color(0.60, 0.60, 0.57), K.MESH), false)


func _mb_bunk() -> void:
	_bed_frame(0.42, 0.80)
	_army_mattress(0.42, rng.randf() < 0.7)
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0.8, _h, z, z + 0.04, BUNK_STEEL, SIDES | TOP)
	_bed_frame(1.26, _h)
	_army_mattress(1.26, rng.randf() < 0.8)


func _mb_rack() -> void:
	_bed_frame(0.42, _h)
	_army_mattress(0.42, rng.randf() < 0.7)


func _mb_cot() -> void:
	soft(0.0, _w, _h - 0.05, _h - 0.01, 0.0, _dp, 0.015, DRAB)
	for x: float in [0.02, _w - 0.02]:
		rod(Vector3(x, _h - 0.03, 0), Vector3(x, _h - 0.03, _dp), 0.018, STEEL, 6)
	for q in 3:
		var z := 0.18 + (_dp - 0.36) * q / 2.0
		rod(Vector3(0.03, _h - 0.04, z), Vector3(_w - 0.10, 0.02, z), 0.014, STEEL, 5)
		rod(Vector3(_w - 0.03, _h - 0.04, z), Vector3(0.10, 0.02, z), 0.014, STEEL, 5)
	if rng.randf() < 0.7 and not _l.get("own", false):         # (not on one that somebody unfolded)
		thing("blanket")
		soft(0.10, _w - 0.10, _h - 0.01, _h + 0.09, _dp - 0.42, _dp - 0.10, 0.04, BLANKET)
		done()


func _mb_footlocker() -> void:
	var c := DRAB_PAINT if int(_l.get("theme", 0)) % 3 else PLY
	soft(0, _w, 0.0, _h - 0.09, 0, _dp - 0.01, 0.012, c)
	soft(-0.004, _w + 0.004, _h - 0.09, _h, -0.0, _dp, 0.012, c.lightened(0.05))
	detail(true)
	for x: float in [0.0, _w - 0.05]:
		for y: float in [0.0, _h - 0.05]:
			box(x - 0.005, x + 0.055, y, y + 0.05, _dp - 0.05, _dp + 0.004, BRASS)
	box(_w * 0.5 - 0.035, _w * 0.5 + 0.035, _h - 0.16, _h - 0.05, _dp, _dp + 0.012, BRASS)
	_word(["KOWALSKI", "NOWAK", "DEBOER", "MAKI", "SMITH J", "HOEKSTRA", "LABELLE"][rng.randi() % 7], _w * 0.5, 0.10, 0.055, _dp - 0.006, STENCIL, _w * 0.7)
	detail(false)


## Two doors of tan steel; one may stand open.
func _mb_wallocker() -> void:
	var c := _tone(Color(0.62, 0.57, 0.44), K.STEEL) if int(_l.get("theme", 0)) % 2 else _tone(Color(0.46, 0.49, 0.47), K.STEEL)
	soft(0, _w, 0.0, _h, 0, _dp - 0.02, 0.008, c)
	for q in 2:
		var a := _w * q / 2.0
		var b := _w * (q + 1) / 2.0
		soft(a + 0.006, b - 0.006, 0.08, _h - 0.02, _dp - 0.02, _dp, 0.006, c.lightened(0.05))
		detail(true)
		for k in 4:
			box(a + 0.10, b - 0.10, _h - 0.16 - k * 0.035, _h - 0.145 - k * 0.035, _dp, _dp + 0.003, BLACK)
		box(a + 0.12, b - 0.12, _h - 0.42, _h - 0.35, _dp, _dp + 0.003, WHITE)
		detail(false)
	box(_w * 0.5 - 0.055, _w * 0.5 - 0.03, 0.90, 1.08, _dp, _dp + 0.025, BARE)


# ------------------------------------------------------------------ gear

func _open_rack(levels: Array, c: Color) -> void:
	for x: float in [0.0, _w - 0.035]:
		for z: float in [0.0, _dp - 0.035]:
			box(x, x + 0.035, 0, _h, z, z + 0.035, c, SIDES | TOP)
	for y: float in levels:
		box(0, _w, y - 0.03, y, 0, _dp, c)


func _rucksack(p: Vector3, c: Color) -> void:
	thing("backpack")
	soft(p.x - 0.20, p.x + 0.20, p.y, p.y + 0.58, p.z - 0.15, p.z + 0.13, 0.07, c)
	soft(p.x - 0.17, p.x + 0.17, p.y + 0.50, p.y + 0.66, p.z - 0.13, p.z + 0.14, 0.06, c.darkened(0.06))
	soft(p.x - 0.13, p.x + 0.13, p.y + 0.06, p.y + 0.30, p.z + 0.11, p.z + 0.21, 0.04, c.darkened(0.10))
	for x: float in [-0.10, 0.10]:
		box(p.x + x - 0.012, p.x + x + 0.012, p.y + 0.30, p.y + 0.56, p.z + 0.13, p.z + 0.147, BLACK)
	done()


func _mb_rucks() -> void:
	_open_rack([0.12, 0.98, _h - 0.02], _tone(Color(0.36, 0.38, 0.30), K.STEEL))
	var c := DRAB if int(_l.get("theme", 0)) % 2 else SAND
	var n := int((_w - 0.06) / 0.46)
	for q in n:
		var x := 0.03 + (_w - 0.06) * (q + 0.5) / n
		if rng.randf() < 0.75:
			_rucksack(Vector3(x, 0.12, _dp * 0.45), c)
		if rng.randf() < 0.55:
			_rucksack(Vector3(x, 0.98, _dp * 0.45), c)
		elif rng.randf() < 0.6:
			thing("blanket")
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 1.12, _dp * 0.5)), func(): turned(0, 0, [Vector2(0.0, -0.20), Vector2(0.13, -0.19), Vector2(0.13, 0.19), Vector2(0.0, 0.20)], 9, DRAB.darkened(0.08)))
			done()


func _army_helmet(p: Vector3, c: Color) -> void:
	thing("army_helmet")
	turned(p.x, p.z, [Vector2(0.140, p.y), Vector2(0.145, p.y + 0.05), Vector2(0.128, p.y + 0.13), Vector2(0.075, p.y + 0.185), Vector2(0.0, p.y + 0.20)], 10, c, 1.0, 1.18)
	soft(p.x - 0.03, p.x + 0.03, p.y + 0.07, p.y + 0.13, p.z + 0.135, p.z + 0.165, 0.008, BLACK)
	done()


func _mb_helmets() -> void:
	_open_rack([0.12, _h - 0.42, _h - 0.02], _tone(Color(0.36, 0.38, 0.30), K.STEEL))
	rod(Vector3(0.03, _h - 0.52, _dp * 0.5), Vector3(_w - 0.03, _h - 0.52, _dp * 0.5), 0.015, STEEL, 6)
	var c := DRAB if int(_l.get("theme", 0)) % 2 else SAND
	var n := int((_w - 0.06) / 0.33)
	for q in n:
		if rng.randf() < 0.8:
			_army_helmet(Vector3(0.03 + (_w - 0.06) * (q + 0.5) / n, _h - 0.42, _dp * 0.5), c)
	var many := int((_w - 0.12) / 0.20)
	for q in many:
		if rng.randf() < 0.3:
			continue
		var x := 0.10 + (_w - 0.20) * (q + 0.5) / many
		thing("bulletproof_vest")
		soft(x - 0.065, x + 0.065, _h - 1.14, _h - 0.56, 0.05, _dp - 0.05, 0.05, c)
		detail(true)
		for z: float in [0.12, 0.28]:
			soft(x + 0.05, x + 0.095, _h - 1.08, _h - 0.92, z, z + 0.12, 0.012, c.darkened(0.12))
		detail(false)
		done()


func _mb_rifles() -> void:
	var c := DRAB_PAINT
	box(0, _w, 0, _h, 0, 0.02, c, FRONT | BACK)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0, _h, 0.0, _dp, c)
	box(0, _w, 0.0, 0.10, 0.02, _dp, c, FRONT | TOP)
	box(0.03, _w - 0.03, 0.80, 0.85, 0.02, 0.14, BLACK, FRONT | TOP | BOTTOM)
	box(0, _w, _h - 0.03, _h, 0, _dp, c)
	var n := int((_w - 0.10) / 0.12)
	for q in n:
		if rng.randf() < 0.45:
			continue                                    # issued, and never handed back
		_long_gun(0.05 + (_w - 0.10) * (q + 0.5) / n, 0.10, 0.19, 0)
	detail(true)
	rod(Vector3(0.03, 0.72, _dp - 0.02), Vector3(_w - 0.03, 0.72, _dp - 0.02), 0.012, STEEL, 6)
	_word("COUNT THEM", _w * 0.5, _h - 0.10, 0.05, _dp - 0.36, STENCIL, _w * 0.6)
	detail(false)


## A box of planks or green steel with letters on it.
func _army_crate(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, kind: int) -> void:
	var c: Color = [DRAB_PAINT, PLY, DRAB_PAINT.lightened(0.04), _tone(Color(0.16, 0.17, 0.17), K.PLASTIC)][kind % 4]
	thing("ammo_crate")
	soft(x0, x1, y0, y1, z0, z1, 0.012, c)
	detail(true)
	if kind % 4 == 3:
		for x: float in [x0 + (x1 - x0) * 0.2, x0 + (x1 - x0) * 0.8]:
			box(x - 0.03, x + 0.03, y0 + (y1 - y0) * 0.55, y0 + (y1 - y0) * 0.8, z1, z1 + 0.012, BLACK)
	else:
		for x: float in [x0 + 0.04, x1 - 0.09]:
			box(x, x + 0.05, y0, y1, z1, z1 + 0.012, c.darkened(0.14))
		_word(["AMMO", "FIELD GEAR", "TENT PEGS", "SPARE PARTS", "FORMS", "SOCKS"][kind % 6], (x0 + x1) * 0.5, y0 + (y1 - y0) * 0.42, minf(0.075, (y1 - y0) * 0.28), z1 + 0.003, STENCIL if c != PLY else BLACK, (x1 - x0) * 0.62)
	detail(false)
	done()


func _mb_crates() -> void:
	for z: float in [0.04, _dp - 0.14]:
		box(0.0, _w, 0, 0.09, z, z + 0.10, PLY)
	box(0, _w, 0.09, 0.12, 0, _dp, PLY)
	var y := 0.12
	while y < _h - 0.28:
		var h := minf(rng.randf_range(0.30, 0.42), _h - y)
		var two := rng.randf() < 0.6
		var i := rng.randf_range(0.0, 0.05)
		var k := rng.randi() % 12
		if two:
			_army_crate(i, _w * 0.5 - 0.01, y, y + h, 0.02, _dp - 0.03 - i, k)
			if rng.randf() < 0.85:
				_army_crate(_w * 0.5 + 0.01, _w - i, y, y + h, 0.02, _dp - 0.02, k + 1 + rng.randi() % 4)
		else:
			_army_crate(i, _w - 0.04, y, y + h, 0.02, _dp - 0.03, k)
		y += h + 0.004
		if not two and rng.randf() < 0.3:
			break


func _mb_pallet() -> void:
	for z: float in [0.0, _dp * 0.5 - 0.05, _dp - 0.10]:
		box(0, _w, 0, 0.10, z, z + 0.10, PLY)
	box(0, _w, 0.10, 0.13, 0, _dp, PLY)
	var c := _tone(Color(0.62, 0.50, 0.34), K.CARDBOARD)
	var rows := int((_h - 0.13) / 0.24)
	for r in rows:
		for a in 3:
			for b in 2:
				if r == rows - 1 and rng.randf() < 0.4 or r == rows - 2 and rng.randf() < 0.08:
					continue
				var x0 := _w * a / 3.0
				var z0 := _dp * b / 2.0
				thing("ration_carton")
				soft(x0 + 0.004, x0 + _w / 3.0 - 0.004, 0.13 + r * 0.24, 0.13 + r * 0.24 + 0.234, z0 + 0.004, z0 + _dp * 0.5 - 0.004, 0.006, c.darkened(rng.randf() * 0.06))
				if b == 1:
					detail(true)
					_word("MEAL", x0 + _w / 6.0, 0.13 + r * 0.24 + 0.12, 0.05, _dp - 0.001, BLACK, 0.26)
					_word("RARELY EDIBLE", x0 + _w / 6.0, 0.13 + r * 0.24 + 0.07, 0.03, _dp - 0.001, BLACK, 0.28)
					detail(false)
				done()


func _mb_cans() -> void:
	_open_rack([0.10, 0.70, _h - 0.02], DRAB_PAINT)
	var n := int((_w - 0.06) / 0.22)
	for y: float in [0.10, 0.70]:
		for q in n:
			if rng.randf() < 0.3:
				continue
			var x := 0.03 + (_w - 0.06) * (q + 0.5) / n
			var c := DRAB_PAINT if rng.randf() < 0.7 else _tone(Color(0.62, 0.54, 0.40), K.PLASTIC)
			thing("gas_can")
			soft(x - 0.085, x + 0.085, y, y + 0.44, 0.04, _dp - 0.05, 0.03, c)
			for z: float in [0.12, 0.20, 0.28]:
				box(x - 0.015 + (z - 0.20) * 0.6, x + 0.015 + (z - 0.20) * 0.6, y + 0.43, y + 0.48, z - 0.01, z + 0.03, c.darkened(0.1))
			detail(true)
			box(x - 0.05, x + 0.05, y + 0.10, y + 0.32, _dp - 0.05, _dp - 0.045, c.darkened(0.12))
			detail(false)
			done()


func _mb_tents() -> void:
	_open_rack([0.12, 0.74, _h - 0.02], _tone(Color(0.36, 0.38, 0.30), K.STEEL))
	for y: float in [0.12, 0.74]:
		var x := 0.05
		while x < _w - 0.40:
			var w := rng.randf_range(0.36, 0.62)
			w = minf(w, _w - 0.05 - x)
			var c := DRAB.darkened(rng.randf() * 0.12) if rng.randf() < 0.75 else SAND
			soft(x, x + w, y, y + rng.randf_range(0.32, 0.50), 0.03, _dp - 0.03, 0.10, c)
			detail(true)
			for q in 2:
				box(x + w * (0.25 + 0.5 * q) - 0.015, x + w * (0.25 + 0.5 * q) + 0.015, y + 0.03, y + 0.30, _dp - 0.03, _dp - 0.022, SAND.darkened(0.3))
			detail(false)
			x += w + 0.03
	for q in 5:
		rod(Vector3(0.06 + q * 0.05, _h - 0.02, 0.10), Vector3(0.10 + q * 0.05, _h + 0.01, _dp - 0.05), 0.018, _tone(Color(0.60, 0.46, 0.28), K.PINE), 6)


func _mb_ammobox() -> void:
	_open_rack([0.12, 0.58, 1.04, 1.50, _h - 0.02], _tone(Color(0.36, 0.38, 0.30), K.STEEL))
	for y: float in [0.12, 0.58, 1.04, 1.50]:
		var x := 0.05
		while x < _w - 0.20:
			if rng.randf() < 0.25:
				x += 0.18
				continue
			if y > 1.0 and rng.randf() < 0.4:
				thing(["ammo_rifle", "ammo_9mm", "ammo_rifle", "ammo_45"][rng.randi() % 4])
				soft(x, x + 0.15, y, y + 0.09, _dp - 0.26, _dp - 0.06, 0.006, _tone(Color(0.58, 0.48, 0.32), K.CARDBOARD))
				done()
			else:
				thing("ammo_can")
				soft(x, x + 0.15, y, y + 0.19, 0.12, _dp - 0.06, 0.010, DRAB_PAINT)
				soft(x - 0.003, x + 0.153, y + 0.17, y + 0.20, 0.11, _dp - 0.055, 0.008, DRAB_PAINT.lightened(0.05))
				box(x + 0.03, x + 0.12, y + 0.06, y + 0.11, _dp - 0.06, _dp - 0.057, STENCIL, FRONT)
				done()
			x += 0.175


## Blue ones: filled with concrete, for practice. Mostly.
func _mb_bombs() -> void:
	for z: float in [0.18, _dp - 0.28]:
		box(0, _w, 0.10, 0.16, z, z + 0.10, YELLOW)
		for x: float in [0.12, _w - 0.12]:
			_wheel_at(Vector3(x, 0.09, z + 0.05), 0.09)
		for x: float in [0.0, _w - 0.05]:
			box(x, x + 0.05, 0.16, _h - 0.35, z, z + 0.05, YELLOW)
	for y: float in [0.16, 0.66]:
		for q in 4 if y < 0.5 else 3:
			var x := 0.32 + (_w - 0.64) * (q + (0.0 if y < 0.5 else 0.5)) / 3.0
			var c := _tone([Color(0.22, 0.40, 0.62), DRAB_PAINT, Color(0.22, 0.40, 0.62)][(q + int(y)) % 3], K.PAINT)
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y + 0.19, 0.0)), func():
				turned(0, 0, [Vector2(0.05, 0.02), Vector2(0.10, 0.10), Vector2(0.17, 0.34), Vector2(0.18, 0.60), Vector2(0.14, _dp - 0.16), Vector2(0.05, _dp - 0.02), Vector2(0.0, _dp)], 9, c)
				turned(0, 0, [Vector2(0.183, 0.52), Vector2(0.183, 0.57)], 9, YELLOW))
			for a in 4:
				inside(Transform3D(Basis(Vector3.BACK, PI * 0.25 + a * PI * 0.5), Vector3(x, y + 0.19, 0.0)), func(): box(-0.006, 0.006, 0.04, 0.19, 0.01, 0.18, c.darkened(0.15)))
		box(0.05, _w - 0.05, y + 0.42, y + 0.46, 0.20, 0.26, YELLOW)


func _wheel_at(p: Vector3, r: float) -> void:
	rod(p - Vector3(0.025, 0, 0), p + Vector3(0.025, 0, 0), r, BLACK, 9)


func _mb_jackets() -> void:
	_open_rack([0.12, _h - 0.40, _h - 0.02], _tone(Color(0.70, 0.71, 0.71), K.STEEL))
	rod(Vector3(0.03, _h - 0.48, _dp * 0.5), Vector3(_w - 0.03, _h - 0.48, _dp * 0.5), 0.015, STEEL, 6)
	var many := int((_w - 0.12) / 0.17)
	for q in many:
		if rng.randf() < 0.2:
			continue
		var x := 0.09 + (_w - 0.18) * (q + 0.5) / many
		soft(x - 0.06, x + 0.06, _h - 1.14, _h - 0.52, 0.05, _dp - 0.05, 0.05, NYLON)
		detail(true)
		box(x + 0.055, x + 0.064, _h - 0.95, _h - 0.90, 0.10, _dp - 0.10, HIVIS)
		detail(false)
	for q in int(_w / 0.36):
		thing("gear_bag")
		soft(0.04 + q * 0.36, 0.36 + q * 0.36, _h - 0.40, _h - 0.12, 0.05, _dp - 0.05, 0.07, NAVY if q % 2 else NYLON)
		done()
	for q in 2:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.42), Vector3(_w * (0.3 + 0.4 * q), 0.38, _dp * 0.5)), func():
			var ring := []
			for k in 11:
				ring.append(Vector3(cos(TAU * k / 10.0) * 0.25, 0, sin(TAU * k / 10.0) * 0.25))
			bar(ring, 0.055, NYLON if q else WHITE, 6))


func _mb_buoy() -> void:
	var c := _tone(Color(0.72, 0.10, 0.09), K.PAINT) if int(_l.get("theme", 0)) % 2 else _tone(Color(0.10, 0.40, 0.22), K.PAINT)
	var m := _w * 0.5
	turned(m, m, [Vector2(0.0, 0.0), Vector2(m * 0.7, 0.04), Vector2(m, 0.30), Vector2(m, 0.72), Vector2(m * 0.6, 0.86), Vector2(0.0, 0.90)], 10, c)
	for q in 3:
		var a := TAU * q / 3.0
		rod(Vector3(m + cos(a) * m * 0.55, 0.85, m + sin(a) * m * 0.55), Vector3(m + cos(a) * 0.10, _h - 0.35, m + sin(a) * 0.10), 0.03, c, 6)
	turned(m, m, [Vector2(0.24, 1.55), Vector2(0.24, 1.95), Vector2(0.0, 1.96)], 6, c.lightened(0.05))
	turned(m, m, [Vector2(0.14, _h - 0.37), Vector2(0.14, _h - 0.30), Vector2(0.09, _h - 0.28), Vector2(0.09, _h - 0.08), Vector2(0.0, _h)], 9, _tone(Color(0.80, 0.20, 0.16), K.ENAMEL) if int(_l.get("theme", 0)) % 2 else GREEN)
	detail(true)
	_word(str(1 + rng.randi() % 24), m, 0.42, 0.24, _w + 0.004, WHITE)
	detail(false)


# ------------------------------------------------------------------ where they work

## A map under a sheet of plastic, with little blocks for whoever is where. The red ones are everywhere.
func _mb_maptable() -> void:
	for x: float in [0.06, _w - 0.14]:
		for z: float in [0.06, _dp - 0.14]:
			box(x, x + 0.08, 0, _h - 0.06, z, z + 0.08, DRAB_PAINT, SIDES)
	soft(0, _w, _h - 0.07, _h - 0.01, 0, _dp, 0.012, PLY)
	print_top(0.06, _w - 0.06, 0.06, _dp - 0.06, _h - 0.008, _pic("FD_DISTRICT"))
	detail(true)
	for q in 22:
		var x := rng.randf_range(0.15, _w - 0.20)
		var z := rng.randf_range(0.15, _dp - 0.18)
		var c := RED if q < 16 else BLUE
		soft(x, x + 0.045, _h - 0.007, _h + 0.018, z, z + 0.03, 0.004, c)
	rod(Vector3(_w * 0.2, _h + 0.004, _dp * 0.3), Vector3(_w * 0.62, _h + 0.004, _dp * 0.75), 0.008, PLY, 5)
	thing("mug")
	turned(_w - 0.20, 0.20, [Vector2(0.036, _h), Vector2(0.04, _h + 0.09), Vector2(0.032, _h + 0.09), Vector2(0.030, _h + 0.02)], 9, DRAB_PAINT)
	done()
	detail(false)


## Hills of papier-mache, a river, a village of blocks.
func _mb_sandtable() -> void:
	for x: float in [0.05, _w - 0.12]:
		for z: float in [0.05, _dp - 0.12]:
			box(x, x + 0.07, 0, _h - 0.22, z, z + 0.07, PLY, SIDES)
	var y := _h - 0.10
	soft(0, _w, y - 0.14, y, 0, _dp, 0.01, PLY)
	var nx := 8
	var nz := 5
	var top := []
	for i in nx + 1:
		var row := []
		for k in nz + 1:
			var rim := minf(minf(i, nx - i), minf(k, nz - k))
			row.append(Vector3(0.05 + (_w - 0.10) * i / nx, y + (0.0 if rim < 1 else rng.randf() * rng.randf() * 0.19 + 0.01), 0.05 + (_dp - 0.10) * k / nz))
		top.append(row)
	for i in nx:
		for k in nz:
			var p: Array = [top[i][k], top[i + 1][k], top[i + 1][k + 1], top[i][k + 1]]
			var high: float = (p[0].y + p[1].y + p[2].y + p[3].y) * 0.25 - y
			var n: Vector3 = (p[1] - p[3]).cross(p[2] - p[0]).normalized()
			quad(p[0], p[1], p[2], p[3], n if n.y > 0.0 else -n, _tone(Color(0.36, 0.46, 0.24) if high < 0.05 else Color(0.52, 0.46, 0.30), K.CLOTH) if k != 2 or high > 0.05 else _tone(Color(0.24, 0.42, 0.56), K.ENAMEL), Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))
	detail(true)
	for q in 9:
		var x := rng.randf_range(0.25, _w - 0.3)
		box(x, x + 0.05, y, y + 0.07, _dp * 0.70 + (q % 3) * 0.08, _dp * 0.70 + (q % 3) * 0.08 + 0.05, WHITE if q % 2 else RED)
	detail(false)


## Green sets one on the other, a handset, a chair is yours to bring.
func _mb_radioset() -> void:
	for x: float in [0.0, _w - 0.05]:
		for z: float in [0.02, _dp - 0.07]:
			box(x, x + 0.05, 0, 0.70, z, z + 0.05, DRAB_PAINT, SIDES)
	soft(0, _w, 0.70, 0.74, 0, _dp, 0.01, PLY)
	var x0 := 0.06
	for q in 2:
		var w := (_w - 0.16) * (0.55 if q == 0 else 0.45)
		var y := 0.74
		for r in 3 if q == 0 else 2:
			var h := rng.randf_range(0.20, 0.27)
			thing("shortwave_radio")
			soft(x0, x0 + w - 0.03, y, y + h - 0.01, 0.05, 0.44, 0.012, DRAB_PAINT.lightened(rng.randf() * 0.04))
			detail(true)
			box(x0 + 0.03, x0 + w * 0.45, y + h * 0.45, y + h * 0.8, 0.44, 0.443, _tone(Color(0.30, 0.62, 0.36), K.ENAMEL), FRONT)
			for k in 4:
				_disc(x0 + w * 0.55 + k * (w * 0.10), y + h * (0.6 if k % 2 else 0.35), 0.017, 0.446, BLACK, 7)
			detail(false)
			done()
			y += h
		x0 += w
	bar([Vector3(_w * 0.4, 0.76, 0.55), Vector3(_w * 0.46, 0.80, 0.60), Vector3(_w * 0.52, 0.76, 0.55)], 0.022, BLACK, 5)
	rod(Vector3(_w - 0.12, 0.74, 0.10), Vector3(_w - 0.10, _h, 0.12), 0.006, BLACK, 4)
	thing("notepad")
	box(0.12, 0.28, 0.74, 0.752, _dp - 0.24, _dp - 0.05, PAPER)
	done()


## A jacket and a cap on a stand, all that is left of the general.
func _mb_uniform() -> void:
	var c := _hue(K.CLOTH).lightened(0.05)
	var m := _w * 0.5
	var z := _dp * 0.5
	turned(m, z, [Vector2(0.22, 0.0), Vector2(0.20, 0.03), Vector2(0.03, 0.05), Vector2(0.025, 0.95)], 12, DARK_STEEL)
	soft(m - 0.20, m + 0.20, 0.86, 1.50, z - 0.11, z + 0.11, 0.06, c)
	soft(m - 0.17, m + 0.17, 0.72, 0.92, z - 0.10, z + 0.12, 0.05, c)
	for e: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, e * 0.08), Vector3(m + e * 0.23, 1.47, z)), func(): soft(-0.055, 0.055, -0.62, 0.0, -0.07, 0.07, 0.04, c))
	turned(m, z, [Vector2(0.055, 1.48), Vector2(0.055, 1.56), Vector2(0.10, 1.62), Vector2(0.10, 1.74), Vector2(0.0, 1.80)], 9, _tone(Color(0.80, 0.70, 0.56), K.PAINT))
	turned(m, z, [Vector2(0.105, 1.71), Vector2(0.11, 1.76), Vector2(0.16, 1.82), Vector2(0.14, 1.86), Vector2(0.0, 1.88)], 11, c)
	soft(m - 0.09, m + 0.09, 1.715, 1.73, z + 0.08, z + 0.18, 0.005, BLACK)
	detail(true)
	box(m - 0.035, m + 0.035, 1.28, 1.49, z + 0.108, z + 0.114, WHITE)
	box(m - 0.014, m + 0.014, 1.20, 1.46, z + 0.113, z + 0.118, BLACK)
	for r in 4:
		for q in 3:
			box(m + 0.05 + q * 0.036, m + 0.082 + q * 0.036, 1.26 + r * 0.022, 1.278 + r * 0.022, z + 0.110, z + 0.116, [RED, YELLOW, BLUE, GREEN, WHITE][rng.randi() % 5])
	for q in 4:
		_disc(m, 0.90 + q * 0.09, 0.012, z + 0.118, BRASS, 7)
	detail(false)


func _mb_colors() -> void:
	soft(0, _w, 0, 0.10, 0.06, _dp - 0.06, 0.02, OAKEN)
	var n := maxi(3, int(_w / 0.55))
	for q in n:
		var x := _w * (q + 0.5) / n
		rod(Vector3(x, 0.10, _dp * 0.4), Vector3(x, _h - 0.12, _dp * 0.4), 0.014, BRASS, 6)
		_ball(Vector3(x, _h - 0.08, _dp * 0.4), 0.04, BRASS)
		var c: Color = _tone([Color(0.60, 0.12, 0.13), Color(0.12, 0.24, 0.50), Color(0.20, 0.28, 0.17), Color(0.80, 0.66, 0.26)][q % 4], K.CLOTH)
		post(Vector3(x, 0.72, _dp * 0.42), Vector2(0.17, 0.07), Vector3(x, _h - 0.16, _dp * 0.40), Vector2(0.035, 0.025), c)
		post(Vector3(x + 0.03, 0.68, _dp * 0.46), Vector2(0.06, 0.05), Vector3(x + 0.01, _h - 0.2, _dp * 0.42), Vector2(0.02, 0.02), WHITE if q % 4 == 0 else c.lightened(0.15))


## Stairs on wheels with a platform, for whoever has to reach an engine.
func _mb_stand() -> void:
	var c := YELLOW
	var y := 1.50
	for x: float in [0.0, _w - 0.05]:
		for z: float in [0.0, 1.0]:
			box(x, x + 0.05, 0.10, y, z, z + 0.05, c, SIDES)
			_wheel_at(Vector3(x + 0.025, 0.08, z + 0.03), 0.08)
		rod(Vector3(x + 0.025, y, 1.03), Vector3(x + 0.025, 0.10, _dp - 0.05), 0.03, c, 6)
		rod(Vector3(x + 0.025, y + 0.95, 1.03), Vector3(x + 0.025, 0.95, _dp - 0.10), 0.022, c, 6)
		rod(Vector3(x + 0.025, 0.10, _dp - 0.05), Vector3(x + 0.025, 0.96, _dp - 0.10), 0.022, c, 6)
		for z: float in [0.03, 1.03]:
			rod(Vector3(x + 0.025, y, z), Vector3(x + 0.025, _h - 0.10, z), 0.022, c, 6)
		rod(Vector3(x + 0.025, _h - 0.12, 0.03), Vector3(x + 0.025, _h - 0.12, 1.03), 0.022, c, 6)
	rod(Vector3(0.02, _h - 0.12, 0.03), Vector3(_w - 0.02, _h - 0.12, 0.03), 0.022, c, 6)
	box(0, _w, y - 0.05, y, 0, 1.06, _tone(Color(0.52, 0.53, 0.53), K.TREAD))
	for q in 5:
		var f := (q + 1) / 6.0
		box(0.05, _w - 0.05, y * (1.0 - f) - 0.02, y * (1.0 - f) + 0.02, lerpf(1.06, _dp - 0.10, f) - 0.10, lerpf(1.06, _dp - 0.10, f) + 0.12, _tone(Color(0.52, 0.53, 0.53), K.TREAD))


func _mb_jet() -> void:
	for x: float in [0.10, _w - 0.16]:
		box(x, x + 0.06, 0.18, 0.26, 0.15, _dp - 0.15, YELLOW)
		for z: float in [0.35, _dp - 0.35]:
			_wheel_at(Vector3(x + 0.03, 0.12, z), 0.12)
			box(x, x + 0.06, 0.26, 0.72, z - 0.05, z + 0.05, YELLOW)
	var m := _w * 0.5
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(m, 1.0, 0.0)), func():
		turned(0, 0, [Vector2(0.24, 0.02), Vector2(0.34, 0.45), Vector2(0.40, 0.50), Vector2(0.40, 1.1), Vector2(0.46, 1.2), Vector2(0.46, _dp - 0.95), Vector2(0.62, _dp - 0.80), Vector2(0.62, _dp - 0.05), Vector2(0.55, _dp - 0.02), Vector2(0.53, _dp - 0.22), Vector2(0.0, _dp - 0.22)], 14, STEEL)
		turned(0, 0, [Vector2(0.30, _dp - 0.20), Vector2(0.14, _dp - 0.10), Vector2(0.0, _dp - 0.02)], 10, DARK_STEEL))
	for q in 12:
		inside(Transform3D(Basis(Vector3.BACK, TAU * q / 12.0), Vector3(m, 1.0, _dp - 0.15)), func(): box(-0.03, 0.03, 0.12, 0.53, -0.012, 0.012, DARK_STEEL, FRONT | BACK))
	detail(true)
	for q in 7:
		var a := TAU * q / 7.0
		rod(Vector3(m + cos(a) * 0.43, 1.0 + sin(a) * 0.43, 0.6), Vector3(m + cos(a + 0.3) * 0.48, 1.0 + sin(a + 0.3) * 0.48, _dp - 1.0), 0.018, _tone(Color(0.62, 0.44, 0.22), K.BRUSHED), 5)
	detail(false)


# ------------------------------------------------------------------ on the walls

## A shield with what its branch is proud of: a star, wings, an anchor.
func _mb_emblem() -> void:
	var c := _hue(K.PAINT)
	var gold := _tone(_l.get("hue2", Color(0.86, 0.68, 0.18)), K.PAINT)
	var m := _w * 0.5
	var y := _h * 0.5
	_disc(m, y, m, _dp - 0.012, OAKEN, 20)
	_disc(m, y, m * 0.93, _dp - 0.006, gold, 20)
	_disc(m, y, m * 0.87, _dp - 0.003, c, 20)
	match String((_l.get("site", {}) as Dictionary).get("a", "a")):
		"f":
			for e: float in [-1.0, 1.0]:
				for q in 3:
					var a := Vector2(m + e * m * 0.10, y - m * 0.05 + q * m * 0.12)
					var b := Vector2(m + e * m * (0.72 - q * 0.05), y + m * (0.10 + q * 0.16))
					_lines_of(a, b, m * 0.10, _dp, 0.0, gold)
			_disc(m, y + m * 0.02, m * 0.17, _dp + 0.002, _tone(Color(0.92, 0.91, 0.86), K.PAINT), 10)
		"c", "n":
			var w := _tone(Color(0.92, 0.91, 0.86), K.PAINT)
			_lines_of(Vector2(m, y - m * 0.55), Vector2(m, y + m * 0.42), m * 0.11, _dp, 0.0, w)
			_lines_of(Vector2(m - m * 0.26, y + m * 0.28), Vector2(m + m * 0.26, y + m * 0.28), m * 0.09, _dp, 0.0, w)
			_disc(m, y + m * 0.52, m * 0.13, _dp, w, 10)
			for q in 6:
				var a := PI + PI * q / 6.0
				var b := PI + PI * (q + 1) / 6.0
				_lines_of(Vector2(m + cos(a) * m * 0.50, y - m * 0.08 + sin(a) * m * 0.46), Vector2(m + cos(b) * m * 0.50, y - m * 0.08 + sin(b) * m * 0.46), m * 0.10, _dp, 0.0, w)
		_:
			for q in 5:
				var a := PI * 0.5 + TAU * q / 5.0
				var p := func(t: float, r: float) -> Vector3: return Vector3(m + cos(t) * r, y + sin(t) * r, _dp)
				quad(Vector3(m, y, _dp), p.call(a - TAU / 10.0, m * 0.27), p.call(a, m * 0.66), p.call(a + TAU / 10.0, m * 0.27), Vector3.BACK, gold, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


func _mb_name() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.015, 0.012, OAKEN)
	soft(0.03, _w - 0.03, 0.03, _h - 0.03, _dp - 0.02, _dp - 0.008, 0.006, _hue(K.PAINT))
	var gold := _tone(_l.get("hue2", Color(0.90, 0.76, 0.42)), K.PAINT)
	var site: Dictionary = _l.get("site", {})
	_word(String(site.get("n", "Armory")).replace("&", "AND"), _w * 0.5, _h * 0.46, _h * 0.30, _dp - 0.006, gold, _w * 0.86)
	_word(String(site.get("base", "")) if String(site.get("base", "")) != "" else Military.branch(site), _w * 0.5, _h * 0.17, _h * 0.15, _dp - 0.006, _tone(_l.get("ink", Color(0.94, 0.92, 0.84)), K.PAINT), _w * 0.80)


func _text_board(lines_: Array, back: Color, ink: Color) -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.004, 0.006, back)
	detail(true)
	var n := lines_.size()
	var h := _h * (0.40 if n == 1 else 0.27)
	for q in n:
		_word(lines_[q], _w * 0.5, _h * ((0.30 if n == 1 else 0.58 - 0.42 * q)), h, _dp, ink, _w * 0.88)
	detail(false)


func _mb_slogan() -> void:
	_text_board(SLOGANS[rng.randi() % SLOGANS.size()], _hue(K.PAINT), _tone(_l.get("hue2", Color(0.86, 0.68, 0.18)), K.PAINT))


func _mb_warning() -> void:
	_text_board(WARNINGS[rng.randi() % WARNINGS.size()], _tone(Color(0.92, 0.90, 0.84), K.PAINT), _tone(Color(0.66, 0.10, 0.08), K.PAINT))


## Faces in a row, from the top down. One frame is always empty.
func _mb_command() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.008, 0.008, _hue(K.PAINT))
	detail(true)
	_word("CHAIN OF COMMAND", _w * 0.5, _h - 0.15, 0.08, _dp - 0.006, _tone(_l.get("hue2", Color(0.86, 0.68, 0.18)), K.PAINT), _w * 0.9)
	var none := rng.randi() % 5
	for q in 5:
		var x := _w * (q + 0.5) / 5.0
		var w := _w * 0.075
		box(x - w, x + w, 0.30, 0.30 + w * 2.6, _dp - 0.008, _dp, BRASS)
		box(x - w + 0.012, x + w - 0.012, 0.312, 0.288 + w * 2.6, _dp, _dp + 0.002, _tone(Color(0.40, 0.48, 0.58), K.PAINT), FRONT)
		if q != none:
			_disc(x, 0.30 + w * 1.55, w * 0.42, _dp + 0.004, _tone([Color(0.86, 0.68, 0.54), Color(0.52, 0.36, 0.26), Color(0.76, 0.58, 0.44)][rng.randi() % 3], K.PAINT), 9)
			box(x - w * 0.62, x + w * 0.62, 0.32, 0.30 + w * 1.05, _dp + 0.002, _dp + 0.004, _hue(K.PAINT).darkened(0.3), FRONT)
			box(x - w * 0.46, x + w * 0.46, 0.30 + w * 1.85, 0.30 + w * 2.05, _dp + 0.004, _dp + 0.006, _hue(K.PAINT).darkened(0.3), FRONT)
		_word(LEADERS[q], x, 0.20, 0.045, _dp - 0.006, WHITE, _w * 0.17)
	detail(false)


# ------------------------------------------------------------------ whole aircraft

func _mb_big() -> void:
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, 0.0, _dp * 0.5)), func(): MilitaryThings.draw(self, _d.thing))
