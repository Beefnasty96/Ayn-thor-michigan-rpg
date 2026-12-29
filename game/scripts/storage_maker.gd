class_name StorageMaker
extends StorageOddMaker
## Builds the designs of FurnitureStorage: what lies in storage units, from moving boxes with writing on them to a shrine to a
## toaster, and what a U-Howl store sells. Knows everything the makers before it do.
## The look has "hue" and "hue2", the colors of the place.

const CARD := Color(0.70, 0.53, 0.34, K.CARDBOARD / 255.0)
const INK := Color(0.13, 0.12, 0.12, K.PAINT / 255.0)
const HOWL_ORANGE := Color(0.86, 0.36, 0.06, K.STEEL / 255.0)
const TRASH_BAGS := [Color(0.08, 0.08, 0.09), Color(0.08, 0.08, 0.09), Color(0.08, 0.08, 0.09), Color(0.80, 0.80, 0.78), Color(0.18, 0.26, 0.20)]
const RAGS := [Color(0.24, 0.32, 0.50), Color(0.62, 0.20, 0.20), Color(0.30, 0.42, 0.30), Color(0.78, 0.74, 0.66), Color(0.20, 0.20, 0.23), Color(0.72, 0.52, 0.22), Color(0.50, 0.34, 0.52), Color(0.44, 0.52, 0.58), Color(0.80, 0.50, 0.54)]
const BEDSHEET := Color(0.86, 0.85, 0.80, K.CLOTH / 255.0)
const COPPER := Color(0.72, 0.40, 0.24, K.HAMMERED / 255.0)
const BOARDS_OLD := Color(0.56, 0.42, 0.28, K.PINE / 255.0)
const BEARFUR := Color(0.30, 0.20, 0.13, K.CORDUROY / 255.0)
const DUCK := Color(0.96, 0.78, 0.12, K.PLASTIC / 255.0)
const BEAK := Color(0.92, 0.42, 0.10, K.PLASTIC / 255.0)
const SKIN_WAX := Color(0.86, 0.68, 0.56, K.PLASTIC / 255.0)
const GLOW := Color(0.42, 0.95, 0.52, K.AM_LAMP / 255.0)
const WARM := Color(1.0, 0.86, 0.52, K.AM_LAMP / 255.0)


# ------------------------------------------------------------------ boxes and bags

## A closed box of cardboard with tape on top and a word on the front. say: "" for none; howl: with the U-Howl stripe.
func _box_of(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, say: String, howl: bool, col := CARD) -> void:
	box(x0, x1, y0, y1, z0, z1, col, ALL & ~BOTTOM)
	detail(true)
	var m := (x0 + x1) * 0.5
	box(m - 0.03, m + 0.03, y1 - 0.09, y1 + 0.002, z0 - 0.001, z1 + 0.002, Color(0.80, 0.70, 0.50, K.PLASTIC / 255.0), TOP | FRONT)
	if howl:
		box(x0 + 0.01, x1 - 0.01, y0 + 0.03, y0 + 0.09, z1, z1 + 0.002, _tone(HOWL_ORANGE, K.PAINT), FRONT)
	if say != "":
		var h := minf(0.10, (y1 - y0) * 0.30)
		_word(say, m, y0 + (y1 - y0) * 0.36, h, z1 + 0.004, INK, (x1 - x0) * 0.86)
	detail(false)


## What a box holds, by what is written on it.
static func in_box(say: String) -> String:
	if say.begins_with("KITCHEN") or say in ["LIDS", "BATHROOM", "SOUP"]:
		return "g_kitchen" if say != "SOUP" else "su_prep"
	if say in ["BOOKS", "TAXES 1994", "PHOTOS", "HEAVY"]:
		return "books"
	if say in ["MOM'S", "EX HUSBAND", "LEFT SHOES", "GRANDPA"]:
		return "su_clothes"
	if say in ["BEANIE THINGS", "GRANDPA'S TOYS", "KEEP?"]:
		return "g_toys"
	if say in ["GARAGE", "SPARE PARTS", "CABLES", "WIRES"]:
		return "su_tools"
	if say == "VHS":
		return "cases"
	return "su_home" if say.begins_with("MISC") or say in ["OPEN FIRST", "SELL", "LAMP", "FRAGILE"] else "su_weird"


func _su_boxes() -> void:
	var n := maxi(1, roundi(_w / 0.48))
	var what := {}
	for q in n:
		var x0 := _w * q / n
		var wide := _w / n
		var most := _h * (1.0 if n == 1 or q == rng.randi() % n else rng.randf_range(0.45, 1.0))
		var y := 0.0
		while y < most - 0.16:
			var h := minf(rng.randf_range(0.26, 0.46), most - y)
			if most - y - h < 0.16:
				h = most - y
			var a := rng.randf_range(0.0, 0.05) * minf(1.0, y * 4.0 + 0.3)
			var say: String = St.pick(rng, FurnitureStorage.BOXES) if rng.randf() < 0.45 else label(rng)
			_box_of(x0 + 0.01 + a, x0 + wide - 0.01 - rng.randf() * 0.03, y, y + h, rng.randf_range(0.0, 0.04), _dp - rng.randf_range(0.0, 0.05), say if rng.randf() < 0.72 else "", rng.randf() < 0.45, CARD.lerp(Color(0.80, 0.66, 0.48, CARD.a), rng.randf()))
			var kind := in_box(say)
			what[kind] = int(what.get(kind, 0)) + rng.randi_range(1, 4)
			y += h
	for kind: String in what:
		holds(kind, what[kind])


func _su_wardrobe() -> void:
	_box_of(0, _w, 0, _h, 0, _dp, ["COATS", "MOM'S FURS", "SUITS", "HALLOWEEN"][rng.randi() % 4], true)
	holds("su_clothes", rng.randi_range(4, 9))


func _trash_bag(x: float, z: float, y: float, r: float, h: float, col: Color) -> void:
	turned(x, z, [Vector2(r * 0.7, y), Vector2(r, y + h * 0.28), Vector2(r * 0.88, y + h * 0.62), Vector2(r * 0.22, y + h * 0.86), Vector2(r * 0.10, y + h * 0.90), Vector2(r * 0.24, y + h)], 8, col, 1.0, rng.randf_range(0.8, 1.0))


func _su_bags() -> void:
	var n := maxi(2, roundi(_w / 0.45))
	for layer in maxi(1, roundi(_h / 0.45)):
		for q in n - layer:
			var x := _w * (q + 0.5 + layer * 0.5) / n + rng.randf_range(-0.05, 0.05)
			_trash_bag(clampf(x, 0.26, _w - 0.26), clampf(_dp * rng.randf_range(0.35, 0.65), 0.26, _dp - 0.24), layer * 0.36, rng.randf_range(0.24, 0.30), rng.randf_range(0.46, 0.58), _tone(St.pick(rng, TRASH_BAGS), K.PLASTIC))
	holds("su_clothes", rng.randi_range(5, 12))
	holds("su_home", rng.randi_range(0, 3))


func _su_clothes() -> void:
	# A heap: rags lying over each other, a sleeve here and there.
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.46, 0.0), Vector2(_w * 0.38, _h * 0.35), Vector2(_w * 0.22, _h * 0.72), Vector2(0.0, _h * 0.86)], 10, _tone(RAGS[rng.randi() % RAGS.size()], K.CLOTH), 1.0, _dp / _w)
	for q in 16:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.40
		var x := _w * (0.5 + cos(a) * r)
		var z := _dp * (0.5 + sin(a) * r)
		var y := _h * (0.86 - r * 0.64 if r < 0.22 else 0.72 - (r - 0.22) * 2.3) - 0.02
		var c := _tone(St.pick(rng, RAGS), [K.CLOTH, K.KNIT, K.PLAID, K.CORDUROY][rng.randi() % 4])
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)), Vector3(x, maxf(y, 0.02), z)), func():
			soft(-0.22, 0.22, 0.0, 0.07, -0.16, 0.16, 0.03, c)
			if rng.randf() < 0.5:
				soft(0.18, 0.42, 0.0, 0.05, -0.05, 0.06, 0.02, c))
	holds("su_clothes", rng.randi_range(10, 20))


# ------------------------------------------------------------------ furniture as it is stored

func _su_mattress() -> void:
	var c := _tone([Color(0.84, 0.83, 0.80), Color(0.72, 0.76, 0.80), Color(0.80, 0.74, 0.62)][rng.randi() % 3], K.DAMASK)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0, 0.0, 0.10)), func():
		soft(0, _w, 0.02, _h, 0.0, 0.22, 0.05, c)
		detail(true)
		for y: float in [0.06, _h - 0.04]:
			bar([Vector3(0.03, y, 0.215), Vector3(_w - 0.03, y, 0.215)], 0.012, c.darkened(0.25), 4)
		if rng.randf() < 0.4:
			_word(["PEED ON", "GUEST BED", "FREE"][rng.randi() % 3], _w * 0.5, _h * 0.4, 0.14, 0.222, INK, _w * 0.6)
		detail(false))


func _su_rugs() -> void:
	var n := maxi(2, roundi(_w / 0.22))
	for q in n:
		var x := _w * (q + 0.5) / n
		var h := _h * rng.randf_range(0.80, 1.0)
		var c := _tone(St.pick(rng, [Color(0.52, 0.18, 0.17), Color(0.26, 0.34, 0.46), Color(0.70, 0.60, 0.44), Color(0.34, 0.42, 0.32), Color(0.50, 0.38, 0.28)]), K.CORDUROY)
		thing("rolled_rug")
		inside(Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(x, 0.0, _dp - 0.10)), func():
			rod(Vector3.ZERO, Vector3(0, h, 0), 0.09, c, 9)
			_disc_top(0.0, 0.0, 0.088, h, c.darkened(0.25))
			detail(true)
			for y: float in [0.3, 0.72]:
				rod(Vector3(0, h * y, 0), Vector3(0, h * y + 0.02, 0), 0.094, PAPER, 9)
			detail(false))
		done()


func _su_frames() -> void:
	var prints := [K.LANDSCAPE, K.LIGHTHOUSE, K.ABSTRACT, K.FAMILY]
	var n := 5
	for q in n:
		var front_one := q == n - 1
		var w := _w * (rng.randf_range(0.62, 0.95) if not front_one else 0.80)
		var h := _h * (rng.randf_range(0.70, 1.0) if not front_one else 0.86)
		var x := rng.randf_range(0.0, _w - w)
		var c: Color = [BRASS, OAKEN, _tone(Color(0.16, 0.15, 0.15), K.PAINT)][rng.randi() % 3]
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(x, 0.0, 0.10 + q * 0.055)), func():
			box(0, w, 0, h, 0.0, 0.035, c, ALL)
			print_front(0.05, w - 0.05, 0.05, h - 0.05, 0.037, Color(1, 1, 1, prints[rng.randi() % 4] / 255.0)))


func _su_chairs() -> void:
	var c := _tone([Color(0.55, 0.40, 0.26), Color(0.20, 0.30, 0.46), Color(0.62, 0.18, 0.16)][rng.randi() % 3], K.PLASTIC)
	for q in 5:
		var y := 0.44 + q * (_h - 0.92) / 4.0
		var z := q * 0.012
		soft(0.03, _w - 0.03, y, y + 0.03, 0.08 + z, _dp - 0.05, 0.012, c)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0, y, 0.08 + z)), func(): soft(0.04, _w - 0.04, 0.14, 0.44, -0.012, 0.014, 0.012, c))
		detail(true)
		for x: float in [0.05, _w - 0.05]:
			rod(Vector3(x, y, 0.09 + z), Vector3(x, y - 0.44 if q == 0 else y - 0.10, 0.05 + z), 0.011, St.CHROME, 5)
			rod(Vector3(x, y, _dp - 0.08), Vector3(x, y - 0.44 if q == 0 else y - 0.10, _dp - 0.03), 0.011, St.CHROME, 5)
			rod(Vector3(x, y, 0.09 + z), Vector3(x, y + 0.42, 0.02 + z), 0.011, St.CHROME, 5)
		detail(false)


func _su_tabletop() -> void:
	var c := [OAKEN, BIRCH, _tone(Color(0.34, 0.22, 0.15), K.WALNUT)][rng.randi() % 3] as Color
	soft(0, _w, 0, _h, 0.02, 0.06, 0.008, c)
	for x: float in [0.08, _w - 0.08]:
		for y: float in [0.08, _h - 0.08]:
			box(x - 0.035, x + 0.035, y - 0.035, y + 0.035, 0.06, _dp, c.darkened(0.12), ALL & ~BACK)
	box(0.08, _w - 0.08, _h * 0.45, _h * 0.55, 0.06, 0.10, c.darkened(0.2), ALL & ~BACK)


func _su_oldtv() -> void:
	var y := 0.0
	for q in 2:
		var w := _w * (1.0 if q == 0 else 0.78)
		var h := (_h * 0.56) if q == 0 else _h * 0.44
		var x := (_w - w) * 0.5
		var c := _tone(Color(0.36, 0.25, 0.17), K.WALNUT) if q == 0 else BLACK
		soft(x, x + w, y, y + h, 0.02, _dp - 0.05, 0.02, c)
		soft(x + 0.05, x + w * 0.76, y + 0.06, y + h - 0.05, _dp - 0.09, _dp - 0.02, 0.05, Color(0.20, 0.24, 0.23, K.ENAMEL / 255.0))
		detail(true)
		for k in 2:
			box(x + w * 0.82, x + w * 0.92, y + h * (0.70 - k * 0.22), y + h * (0.70 - k * 0.22) + 0.06, _dp - 0.05, _dp - 0.02, STEEL, ALL & ~BACK)
		for k in 5:
			box(x + w * 0.80, x + w * 0.94, y + 0.05 + k * 0.022, y + 0.06 + k * 0.022, _dp - 0.05, _dp - 0.046, INK, FRONT)
		detail(false)
		y += h
	for e: float in [-1.0, 1.0]:
		rod(Vector3(_w * 0.5, y, _dp * 0.4), Vector3(_w * 0.5 + e * 0.24, y + 0.34, _dp * 0.34), 0.005, St.CHROME, 4)


## Things nobody sorted: a lamp, a crate, a tire, a bicycle wheel, planks, a sink.
func _su_junk() -> void:
	soft(0.0, _w * 0.45, 0.0, _h * 0.45, 0.05, _dp * 0.6, 0.01, BOARDS_OLD)
	_box_of(_w * 0.48, _w * 0.92, 0.0, _h * 0.5, 0.05, _dp * 0.62, "JUNK", false)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.42), Vector3(_w * 0.30, 0.34, _dp * 0.84)), func(): _flat_tire(0.0, 0.0, 0.32, 0.18, 0.18, RUBBER))
	turned(_w * 0.78, _dp * 0.80, [Vector2(0.15, 0.0), Vector2(0.17, 0.36), Vector2(0.15, 0.36), Vector2(0.13, 0.06), Vector2(0.0, 0.05)], 10, _tone(Color(0.62, 0.64, 0.64), K.GALVANIZED))
	thing("old_lamp")
	turned(_w * 0.22, _dp * 0.28, [Vector2(0.10, _h * 0.45), Vector2(0.03, _h * 0.45 + 0.06), Vector2(0.02, _h * 0.45 + 0.30), Vector2(0.17, _h * 0.45 + 0.30), Vector2(0.10, _h * 0.45 + 0.52)], 9, _tone(Color(0.80, 0.70, 0.52), K.CLOTH))
	done()
	for q in 4:
		var x := _w * (0.50 + q * 0.09)
		inside(Transform3D(Basis(Vector3.BACK, 0.10 - q * 0.07) * Basis(Vector3.RIGHT, -0.12), Vector3(x, 0.0, 0.18)), func(): box(-0.04, 0.04, 0.0, _h * (1.0 + 0.10 * q), 0.0, 0.025, BOARDS_OLD.darkened(q * 0.08), ALL))
	thing("bowling_ball")
	turned(_w * 0.66, _dp * 0.30, [Vector2(0.0, _h * 0.5), Vector2(0.085, _h * 0.5 + 0.035), Vector2(0.108, _h * 0.5 + 0.108), Vector2(0.085, _h * 0.5 + 0.18), Vector2(0.0, _h * 0.5 + 0.216)], 10, _tone(Color(0.16, 0.22, 0.50), K.ENAMEL))
	done()
	holds("su_weird", rng.randi_range(2, 6))
	holds("su_home", rng.randi_range(1, 4))


## A tire or a wheel lying flat: outer and inner radius, how thick.
func _flat_tire(x: float, z: float, r: float, r2: float, h: float, col: Color, y := 0.0) -> void:
	turned(x, z, [Vector2(r2, y), Vector2(r * 0.96, y), Vector2(r, y + h * 0.25), Vector2(r, y + h * 0.75), Vector2(r * 0.96, y + h), Vector2(r2, y + h), Vector2(r2, y)], 14, col)


func _su_papers() -> void:
	var n := maxi(2, roundi(_w / 0.40))
	for r in 2:
		for q in n:
			var h := _h * rng.randf_range(0.55, 1.0) * (1.0 if r == 0 else 0.62)
			var x := _w * q / n
			var z := r * _dp * 0.5
			var y := 0.0
			while y < h - 0.05:
				var d := minf(rng.randf_range(0.18, 0.42), h - y)
				var o := rng.randf_range(0.0, 0.05)
				var p := rng.randf_range(0.0, 0.04)
				box(x + 0.01 + o, x + _w / n - 0.05 + o, y, y + d - 0.004, z + p, z + _dp * 0.5 - 0.05 + p, Color(0.78, 0.74, 0.64, K.PAPER_EDGES / 255.0).darkened(rng.randf() * 0.2), ALL & ~BOTTOM)
				y += d
	holds("magazines", rng.randi_range(8, 20))


## A sheet over something. What it is one can guess, mostly.
func _su_sheet() -> void:
	var c := BEDSHEET.darkened(rng.randf() * 0.12)
	match String(_d.form):
		"sofa":
			soft(0.02, _w - 0.02, 0.0, 0.46, 0.04, _dp, 0.06, c)
			soft(0.0, _w, 0.10, _h, 0.0, 0.32, 0.10, c)
			for x: float in [0.0, _w - 0.24]:
				soft(x, x + 0.24, 0.0, 0.64, 0.05, _dp - 0.04, 0.08, c)
		"chair":
			soft(0.04, _w - 0.04, 0.0, 0.48, 0.10, _dp, 0.08, c)
			soft(0.06, _w - 0.06, 0.10, _h, 0.02, 0.30, 0.10, c)
		"tall":
			soft(0.0, _w, 0.0, _h * 0.94, 0.0, _dp, 0.07, c)
			turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.36, _h * 0.90), Vector2(_w * 0.26, _h * 0.97), Vector2(0.0, _h)], 8, c, 1.0, 0.8)
		"ghost":
			turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.50, 0.0), Vector2(_w * 0.42, _h * 0.40), Vector2(_w * 0.38, _h * 0.72), Vector2(_w * 0.20, _h * 0.82), Vector2(_w * 0.21, _h * 0.91), Vector2(_w * 0.13, _h * 0.985), Vector2(0.0, _h)], 9, c, 1.0, 0.84)
			detail(true)
			for x: float in [-0.055, 0.055]:
				inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5 + x, _h * 0.905, _dp * 0.5 + _w * 0.172)), func(): _disc(0, 0, 0.026, 0.0, INK, 8))
			detail(false)
			return
	# Folds along the floor.
	detail(true)
	for q in int(_w / 0.16):
		var x := 0.06 + q * 0.16
		bar([Vector3(x, 0.0, _dp + 0.012), Vector3(x + 0.02, 0.30, _dp - 0.004)], 0.014, c, 4)
	detail(false)


func _su_pallet() -> void:
	var c := BOARDS_OLD
	for z: float in [0.0, _dp * 0.5 - 0.05, _dp - 0.10]:
		box(0, _w, 0.0, 0.09, z, z + 0.10, c.darkened(0.2), ALL & ~BOTTOM)
	box(0, _w, 0.09, 0.115, 0, _dp, c)
	var what: Array = St.pick(rng, [["FIDGET", "SPINNERS", "g_toys"], ["VHS", "REWINDERS", "su_home"], ["Y2K KITS", "UNUSED", "su_prep"], ["PET ROCKS", "BATCH 4", "su_weird"], ["DIET WATER", "24 CT", "g_water"], ["LEFT", "GLOVES", "su_clothes"],
		["CLOWN", "NOSES XL", "su_weird"], ["CANDLES", "BACON", "su_home"], ["CDS:", "POLKA HITS", "cases"], ["SALAD", "SHOOTERS", "g_kitchen"]])
	var rows := maxi(2, roundi((_h - 0.12) / 0.36))
	for r in rows:
		var y := 0.115 + r * (_h - 0.115) / rows
		for i in 2:
			for k in 2:
				if r == rows - 1 and rng.randf() < 0.4:
					continue
				var x := 0.02 + i * (_w - 0.04) * 0.5
				var z := 0.02 + k * (_dp - 0.04) * 0.5
				_box_of(x + 0.004, x + (_w - 0.04) * 0.5 - 0.004, y, y + (_h - 0.115) / rows - 0.005, z + 0.004, z + (_dp - 0.04) * 0.5 - 0.004, "", false)
				if k == 1:
					detail(true)
					var m := x + (_w - 0.04) * 0.25
					_word(what[0], m, y + 0.17, 0.075, _dp - 0.018, INK, _w * 0.42)
					_word(what[1], m, y + 0.07, 0.06, _dp - 0.018, _tone(Color(0.72, 0.14, 0.12), K.PAINT), _w * 0.42)
					detail(false)
	holds(what[2], rng.randi_range(14, 30))


func _su_broom() -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(_w * 0.5, 0.0, _dp - 0.05)), func():
		rod(Vector3(0, 0.22, 0), Vector3(0, _h, 0), 0.012, _tone(Color(0.80, 0.24, 0.16), K.PAINT), 6)
		box(-_w * 0.40, _w * 0.40, 0.18, 0.24, -0.03, 0.03, BIRCH, ALL)
		box(-_w * 0.46, _w * 0.46, 0.0, 0.18, -0.035, 0.035, Color(0.78, 0.66, 0.34, K.CANE / 255.0), ALL))


# ------------------------------------------------------------------ ready for the end of the world

func _bucket(x: float, z: float, y: float, col: Color, say: String) -> void:
	turned(x, z, [Vector2(0.125, y), Vector2(0.150, y + 0.34), Vector2(0.158, y + 0.34), Vector2(0.158, y + 0.375), Vector2(0.0, y + 0.38)], 11, col)
	detail(true)
	box(x - 0.09, x + 0.09, y + 0.09, y + 0.25, z + 0.10, z + 0.148, PAPER, FRONT | SIDES)
	_word(say, x, y + 0.145, 0.045, z + 0.151, INK, 0.16)
	detail(false)


func _su_buckets() -> void:
	var n := maxi(2, int(_w / 0.32))
	var rows := maxi(1, int(_h / 0.39))
	for r in rows:
		for q in n:
			if r == rows - 1 and r > 0 and rng.randf() < 0.45:
				continue
			_bucket(_w * (q + 0.5) / n, _dp * 0.5, r * 0.385, [Color(0.90, 0.89, 0.85, K.PLASTIC / 255.0), HOWL_ORANGE, Color(0.22, 0.32, 0.22, K.PLASTIC / 255.0)][rng.randi() % 3], ["CHILI", "BEANS", "RICE", "OATS", "GRAVY", "TP", "SEEDS", "EGG?"][rng.randi() % 8])
	holds("su_prep", rng.randi_range(14, 26))


# ------------------------------------------------------------------ racks

func _su_rack() -> void:
	var steel := _tone([Color(0.60, 0.62, 0.63), Color(0.30, 0.31, 0.33), Color(0.30, 0.38, 0.46)][rng.randi() % 3], K.STEEL)
	if _d.stock in ["dolls", "jars"]:
		steel = OAKEN
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0, _h, z, z + 0.04, steel, SIDES | TOP)
	var levels := 5
	for r in levels:
		var y := 0.10 + r * (_h - 0.12) / (levels - 1)
		if r == levels - 1:
			y = _h - 0.03
		box(0.01, _w - 0.01, y, y + 0.025, 0.01, _dp - 0.01, steel, ALL)
		if r < levels - 1:
			call("_on_" + String(_d.stock), y + 0.025, (_h - 0.12) / (levels - 1) - 0.06)


func _on_boxes(y: float, high: float) -> void:
	var n := int(_w / 0.40)
	for q in n:
		if rng.randf() < 0.15:
			continue
		var say: String = St.pick(rng, FurnitureStorage.BOXES) if rng.randf() < 0.45 else label(rng)
		_box_of(0.05 + (_w - 0.1) * q / n + 0.01, 0.05 + (_w - 0.1) * (q + 1) / n - 0.02, y, y + high * rng.randf_range(0.6, 0.95), 0.05, _dp - 0.04, say, rng.randf() < 0.3)
		holds(in_box(say), rng.randi_range(1, 3))


## Cans, water, batteries, everything in rows; the tins are pictures like those in a pantry.
func _on_prep(y: float, high: float) -> void:
	var x := 0.06
	while x < _w - 0.30:
		var pick := rng.randi() % 5
		if pick < 2:
			var w := minf(rng.randf_range(0.34, 0.6), _w - 0.06 - x)
			var from := _b.v.size()
			box(x, x + w, y, y + minf(0.24, high), 0.06, _dp - 0.05, Color(1, 1, 1, K.G_CANS / 255.0), FRONT | SIDES | TOP)
			goods("g_cans", from, x, x + w)
			x += w + 0.03
		elif pick == 2:
			for k in 2:
				thing("water_gallon")
				turned(x + 0.09, _dp * (0.30 + 0.38 * k), [Vector2(0.075, y), Vector2(0.080, y + 0.17), Vector2(0.028, y + 0.25), Vector2(0.028, y + 0.28), Vector2(0.0, y + 0.28)], 8, Color(0.62, 0.78, 0.88, K.PLASTIC / 255.0))
				done()
			x += 0.20
		elif pick == 3:
			_box_of(x, x + 0.30, y, y + minf(0.26, high), 0.05, _dp - 0.06, ["AMMO?", "GAUZE", "SALT", "GOLD?", "RADIO", "SOCKS"][rng.randi() % 6], false, _tone(Color(0.34, 0.38, 0.26), K.PAINT))
			holds("su_prep", 4)
			x += 0.33
		else:
			thing("lantern")
			turned(x + 0.10, _dp * 0.6, [Vector2(0.075, y), Vector2(0.075, y + 0.05), Vector2(0.05, y + 0.07), Vector2(0.065, y + 0.13), Vector2(0.05, y + 0.20), Vector2(0.03, y + 0.24), Vector2(0.0, y + 0.25)], 9, _tone(Color(0.62, 0.14, 0.12), K.ENAMEL))
			done()
			x += 0.24


func _on_junk(y: float, high: float) -> void:
	var x := 0.10
	while x < _w - 0.22:
		match rng.randi() % 8:
			0:
				thing("vase")
				turned(x + 0.06, _dp * 0.5, [Vector2(0.04, y), Vector2(0.075, y + 0.09), Vector2(0.03, y + 0.20), Vector2(0.045, y + 0.24)], 9, _tone(St.pick(rng, RAGS), K.ENAMEL))
				done()
			1:
				thing("old_radio")
				soft(x, x + 0.26, y, y + 0.17, _dp * 0.3, _dp * 0.3 + 0.13, 0.02, OAKEN)
				box(x + 0.02, x + 0.14, y + 0.03, y + 0.14, _dp * 0.3 + 0.13, _dp * 0.3 + 0.134, _tone(Color(0.80, 0.72, 0.52), K.CLOTH), FRONT)
				done()
				x += 0.12
			2:
				thing("plastic_skull")
				turned(x + 0.08, _dp * 0.5, [Vector2(0.045, y), Vector2(0.055, y + 0.06), Vector2(0.085, y + 0.11), Vector2(0.075, y + 0.18), Vector2(0.0, y + 0.21)], 9, Color(0.90, 0.87, 0.78, K.PLASTIC / 255.0))
				for e: float in [-0.032, 0.032]:
					box(x + 0.08 + e - 0.016, x + 0.08 + e + 0.016, y + 0.095, y + 0.13, _dp * 0.5 + 0.06, _dp * 0.5 + 0.086, INK, FRONT)
				done()
			3:
				thing("trophy_cup")
				turned(x + 0.06, _dp * 0.5, [Vector2(0.05, y), Vector2(0.05, y + 0.04), Vector2(0.012, y + 0.07), Vector2(0.02, y + 0.13), Vector2(0.06, y + 0.24), Vector2(0.055, y + 0.24)], 9, TROPHY_GOLD)
				done()
			4:
				thing("toaster")
				soft(x, x + 0.24, y, y + 0.17, _dp * 0.35, _dp * 0.35 + 0.15, 0.03, St.CHROME)
				done()
				x += 0.10
			5:
				_gnome(x + 0.08, _dp * 0.5, y, minf(high, 0.32))
			6:
				_box_of(x, x + 0.28, y, y + high * 0.7, 0.05, _dp - 0.06, St.pick(rng, FurnitureStorage.BOXES), false)
				holds("su_weird", 2)
				x += 0.14
			7:
				_rubber_duck(x + 0.07, _dp * 0.55, y, 0.10, rng.randf() * TAU)
		x += rng.randf_range(0.20, 0.32)


func _on_tools(y: float, high: float) -> void:
	var x := 0.08
	while x < _w - 0.24:
		if rng.randf() < 0.5:
			var w := minf(rng.randf_range(0.30, 0.55), _w - 0.06 - x)
			var from := _b.v.size()
			box(x, x + w, y, y + minf(0.26, high), 0.06, _dp - 0.06, Color(1, 1, 1, [K.G_TOOLS, K.G_PAINT, K.G_OIL][rng.randi() % 3] / 255.0), FRONT | SIDES | TOP)
			goods("g_tools", from, x, x + w)
			x += w + 0.04
		else:
			thing("tool_case", ToolLoot.in_case(rng.randi()))
			var c := _tone([Color(0.72, 0.12, 0.10), Color(0.90, 0.72, 0.10), Color(0.12, 0.13, 0.14)][rng.randi() % 3], K.STEEL)
			soft(x, x + 0.36, y, y + 0.18, _dp * 0.28, _dp * 0.28 + 0.18, 0.015, c)
			bar([Vector3(x + 0.10, y + 0.18, _dp * 0.28 + 0.09), Vector3(x + 0.10, y + 0.22, _dp * 0.28 + 0.09), Vector3(x + 0.26, y + 0.22, _dp * 0.28 + 0.09), Vector3(x + 0.26, y + 0.18, _dp * 0.28 + 0.09)], 0.010, BLACK, 5)
			done()
			x += 0.42


## Dolls: pale faces, all turned to whoever opens the door.
func _on_dolls(y: float, high: float) -> void:
	var n := int(_w / 0.17)
	for q in n:
		var x := _w * (q + 0.5) / n
		if rng.randf() < 0.06:
			continue
		var h := minf(high, 0.36) * rng.randf_range(0.8, 1.0)
		var z := _dp * 0.5
		var c := _tone(St.pick(rng, RAGS), K.VELVET)
		thing("doll")
		turned(x, z, [Vector2(0.066, y), Vector2(0.050, y + h * 0.38), Vector2(0.028, y + h * 0.62), Vector2(0.0, y + h * 0.64)], 8, c)
		turned(x, z, [Vector2(0.0, y + h * 0.60), Vector2(0.040, y + h * 0.70), Vector2(0.046, y + h * 0.82), Vector2(0.030, y + h * 0.96), Vector2(0.0, y + h)], 8, Color(0.94, 0.86, 0.80, K.ENAMEL / 255.0))
		turned(x, z - 0.012, [Vector2(0.050, y + h * 0.74), Vector2(0.053, y + h * 0.88), Vector2(0.030, y + h * 1.01), Vector2(0.0, y + h * 1.02)], 8, _tone([Color(0.24, 0.15, 0.10), Color(0.78, 0.60, 0.26), Color(0.50, 0.18, 0.10)][rng.randi() % 3], K.KNIT))
		detail(true)
		for e: float in [-0.017, 0.017]:
			box(x + e - 0.007, x + e + 0.007, y + h * 0.79, y + h * 0.79 + 0.013, z + 0.036, z + 0.0465, INK, FRONT | SIDES)
		if rng.randf() < 0.12:
			box(x - 0.012, x + 0.012, y + h * 0.71, y + h * 0.73, z + 0.03, z + 0.044, _tone(Color(0.7, 0.1, 0.1), K.PAINT), FRONT)
		detail(false)
		done()


func _on_jars(y: float, high: float) -> void:
	var n := int(_w / 0.18)
	for q in n:
		var x := _w * (q + 0.5) / n
		var h := minf(high, 0.30) * rng.randf_range(0.6, 1.0)
		thing("canned_jar")
		var c := Color(St.pick(rng, [Color(0.52, 0.62, 0.30), Color(0.74, 0.60, 0.26), Color(0.50, 0.24, 0.20), Color(0.36, 0.56, 0.50)]), K.ENAMEL / 255.0)
		turned(x, _dp * 0.5, [Vector2(0.062, y), Vector2(0.066, y + h * 0.75), Vector2(0.045, y + h * 0.86), Vector2(0.048, y + h * 0.86), Vector2(0.048, y + h), Vector2(0.0, y + h)], 9, c)
		detail(true)
		box(x - 0.035, x + 0.035, y + h * 0.2, y + h * 0.5, _dp * 0.5 + 0.05, _dp * 0.5 + 0.0665, PAPER, FRONT)
		_word(["TOES", "EYES?", "JAM", "STEVE", "1987", "HAM"][rng.randi() % 6], x, y + h * 0.30, 0.018, _dp * 0.5 + 0.068, INK, 0.06)
		detail(false)
		done()


func _on_pack(y: float, high: float) -> void:
	if rng.randf() < 0.5:
		# Rolls of tape.
		for q in int(_w / 0.15):
			thing("duct_tape")
			for k in 2:
				_flat_tire(0.10 + q * 0.145, _dp * 0.6, 0.055, 0.035, 0.05, _tone(Color(0.78, 0.64, 0.40), K.PLASTIC), y + k * 0.052)
			done()
	else:
		var from := _b.v.size()
		box(0.06, _w - 0.06, y, y + minf(0.22, high), 0.06, _dp - 0.05, HOWL_ORANGE if rng.randf() < 0.5 else CARD, FRONT | SIDES | TOP)
		goods("wares", from, 0.06, _w - 0.06)
		# (On the shelf, not on the boxes: those may be gone.)
		detail(true)
		box(_w * 0.14, _w * 0.86, y - 0.075, y + 0.005, _dp, _dp + 0.006, WHITE, ALL & ~BACK)
		_word(["BUBBLE WRAP", "FURNITURE PADS", "PACKING NUTS", "MOVING TEARS"][rng.randi() % 4], _w * 0.5, y - 0.062, 0.055, _dp + 0.008, INK, _w * 0.68)
		detail(false)


# ------------------------------------------------------------------ gnomes, ducks and worse

func _gnome(x: float, z: float, y: float, h: float, turn := 0.0) -> void:
	var c := _tone(St.pick(rng, [Color(0.22, 0.36, 0.62), Color(0.26, 0.46, 0.26), Color(0.52, 0.20, 0.44), Color(0.72, 0.46, 0.14)]), K.ENAMEL)
	var hat := _tone(Color(0.76, 0.12, 0.10), K.ENAMEL)
	thing("garden_gnome")
	inside(Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z)), func():
		turned(0, 0, [Vector2(0.20 * h, 0.0), Vector2(0.24 * h, 0.12 * h), Vector2(0.20 * h, 0.34 * h), Vector2(0.10 * h, 0.44 * h)], 8, c)
		turned(0, 0.01 * h, [Vector2(0.08 * h, 0.40 * h), Vector2(0.13 * h, 0.50 * h), Vector2(0.10 * h, 0.60 * h)], 8, Color(0.90, 0.70, 0.56, K.ENAMEL / 255.0))
		turned(0, 0.05 * h, [Vector2(0.0, 0.22 * h), Vector2(0.11 * h, 0.40 * h), Vector2(0.12 * h, 0.50 * h), Vector2(0.0, 0.52 * h)], 7, WHITE)
		turned(0, 0, [Vector2(0.16 * h, 0.58 * h), Vector2(0.11 * h, 0.72 * h), Vector2(0.0, h)], 8, hat)
		detail(true)
		for e: float in [-0.045, 0.045]:
			box((e - 0.014) * h, (e + 0.014) * h, 0.535 * h, 0.565 * h, 0.10 * h, 0.137 * h, INK, FRONT | SIDES)
		detail(false))
	done()


## In rank and file. One of them has gone over to the other side.
func _su_gnomes() -> void:
	var cols := int(_w / 0.24)
	var rows := int(_dp / 0.27)
	var odd := rng.randi() % (cols * rows)
	for r in rows:
		for q in cols:
			var k := r * cols + q
			_gnome(_w * (q + 0.5) / cols, _dp * (r + 0.5) / rows, 0.0, 0.40 + 0.05 * (k % 3) + (0.16 if r == rows - 1 and q == cols / 2 else 0.0), PI if k == odd else rng.randf_range(-0.12, 0.12))


func _rubber_duck(x: float, z: float, y: float, size: float, turn: float) -> void:
	thing("rubber_duck")
	inside(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, y, z)), func(): _duck_shape(7))
	done()


## One meter long, more or less; looks to the front.
func _duck_shape(sides: int) -> void:
	turned(0, 0, [Vector2(0.20, 0.0), Vector2(0.38, 0.10), Vector2(0.42, 0.26), Vector2(0.34, 0.42), Vector2(0.0, 0.50)], sides + 2, DUCK, 0.84, 1.15)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.34, -0.40)), func(): turned(0, 0, [Vector2(0.16, 0.0), Vector2(0.10, 0.14), Vector2(0.0, 0.24)], sides, DUCK, 1.1, 0.5))
	turned(0, 0.20, [Vector2(0.12, 0.40), Vector2(0.23, 0.56), Vector2(0.25, 0.70), Vector2(0.18, 0.86), Vector2(0.0, 0.93)], sides + 2, DUCK)
	soft(-0.13, 0.13, 0.60, 0.67, 0.38, 0.60, 0.03, BEAK)
	detail(true)
	for e: float in [-0.11, 0.11]:
		box(e - 0.03, e + 0.03, 0.72, 0.80, 0.36, 0.425, INK, FRONT | SIDES)
	detail(false)


func _su_duck() -> void:
	var f := _h / 0.93
	inside(Transform3D(Basis.from_scale(Vector3(_w / 0.90, f, _dp / 1.15)), Vector3(_w * 0.5, 0.0, _dp * 0.46)), func(): _duck_shape(14))


func _su_ducks() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.46, 0.0), Vector2(_w * 0.32, _h * 0.42), Vector2(_w * 0.12, _h * 0.80), Vector2(0.0, _h * 0.84)], 12, DUCK.darkened(0.10), 1.0, _dp / _w)
	for q in 46:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.47
		var y := _h * (0.84 - r * 0.33 if r < 0.12 else (0.80 - (r - 0.12) * 1.9 if r < 0.32 else maxf(0.0, 0.42 - (r - 0.32) * 3.0))) + rng.randf_range(-0.03, 0.02)
		_rubber_duck(_w * (0.5 + cos(a) * r), _dp * (0.5 + sin(a) * r), maxf(y, 0.0), rng.randf_range(0.11, 0.16), rng.randf() * TAU)


## The toaster has a halo. Around it is what people brought.
func _su_shrine() -> void:
	var cloth := _tone(Color(0.44, 0.10, 0.14), K.VELVET)
	soft(0, _w, 0, 0.74, 0.04, _dp, 0.02, cloth)
	box(-0.01, _w + 0.01, 0.62, 0.755, 0.03, _dp + 0.012, _tone(Color(0.86, 0.66, 0.24), K.DAMASK), ALL & ~BOTTOM)
	soft(_w * 0.5 - 0.30, _w * 0.5 + 0.30, 0.75, 1.02, 0.08, 0.44, 0.02, cloth.lightened(0.05))
	thing("toaster")
	soft(_w * 0.5 - 0.17, _w * 0.5 + 0.17, 1.03, 1.24, 0.14, 0.34, 0.04, St.CHROME)
	box(_w * 0.5 - 0.11, _w * 0.5 + 0.11, 1.238, 1.245, 0.19, 0.22, INK, TOP)
	for x: float in [-0.05, 0.05]:
		box(_w * 0.5 + x - 0.045, _w * 0.5 + x + 0.045, 1.20, 1.31, 0.265, 0.285, Color(0.78, 0.56, 0.30, K.CORK / 255.0), ALL)
	done()
	# Rays, and the halo.
	for q in 13:
		var a := lerpf(-0.15, PI + 0.15, q / 12.0)
		var d := Vector3(cos(a), sin(a), 0)
		var l := 0.62 if q % 2 == 0 else 0.48
		bar([Vector3(_w * 0.5, 1.22, 0.05) + d * 0.32, Vector3(_w * 0.5, 1.22, 0.05) + d * l], 0.016, REAL_GOLD, 4)
	for q in 18:
		var a := TAU * q / 18.0
		var b := TAU * (q + 1) / 18.0
		rod(Vector3(_w * 0.5 + cos(a) * 0.32, 1.22 + sin(a) * 0.32, 0.05), Vector3(_w * 0.5 + cos(b) * 0.32, 1.22 + sin(b) * 0.32, 0.05), 0.020, REAL_GOLD, 5)
	for e: float in [-1.0, 1.0]:
		for q in 3:
			var x := _w * 0.5 + e * (0.42 + q * 0.13)
			var h := 0.26 - q * 0.05
			thing("candle_jar")
			turned(x, 0.30 + q * 0.12, [Vector2(0.032, 0.755), Vector2(0.030, 0.755 + h), Vector2(0.0, 0.755 + h)], 7, Color(0.92, 0.88, 0.78, K.PLASTIC / 255.0))
			turned(x, 0.30 + q * 0.12, [Vector2(0.0, 0.76 + h), Vector2(0.010, 0.78 + h), Vector2(0.0, 0.82 + h)], 5, WARM)
			done()
	thing("bread")
	soft(_w * 0.5 - 0.13, _w * 0.5 + 0.13, 0.757, 0.87, 0.50, 0.63, 0.04, Color(0.72, 0.50, 0.26, K.CORK / 255.0))
	done()
	detail(true)
	_word("ALL HAIL", _w * 0.5, 0.44, 0.13, _dp + 0.004, REAL_GOLD, _w * 0.7)
	_word("GIVE US THIS DAY OUR DAILY TOAST", _w * 0.5, 0.30, 0.055, _dp + 0.004, REAL_GOLD, _w * 0.86)
	detail(false)


func _su_cushion() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.05, _tone(Color(0.44, 0.10, 0.14), K.VELVET))


## Shoulders wide, feet narrow. y0 .. y1 along the box, drawn lying with the head at the back.
func _coffin_shape(high: float, c: Color, sides_only := false) -> void:
	var pts := PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.76, 0.0), Vector2(1.0, 0.30), Vector2(0.72, 1.0), Vector2(0.28, 1.0), Vector2(0.0, 0.30)])
	var out := PackedVector3Array()
	for p in pts:
		out.append(Vector3(p.x * _w, 0.0, p.y * _dp))
	for q in 6:
		var a := out[q]
		var b := out[(q + 1) % 6]
		var n := Vector3(b.z - a.z, 0, a.x - b.x).normalized()
		quad(a, b, b + Vector3(0, high, 0), a + Vector3(0, high, 0), n, c, Vector2(0, 0), Vector2(0, a.distance_to(b)), Vector2(high, a.distance_to(b)), Vector2(high, 0))
	if sides_only:
		return
	var lid := func(y: float, grow: float, col: Color) -> void:
		var i := _b.v.size()
		for p in out:
			var o := (p - Vector3(_w * 0.5, 0, _dp * 0.42)) * grow + Vector3(_w * 0.5, 0, _dp * 0.42)
			_vert(Vector3(o.x, y, o.z), Vector3.UP, col, Vector2(o.z, o.x))
		for q in range(1, 5):
			_b.idx.append_array([i, i + q, i + q + 1])
			_b.idx.append_array([i, i + q + 1, i + q])
	lid.call(high, 1.0, c)
	lid.call(high + 0.045, 0.86, c.lightened(0.06))


func _su_coffin() -> void:
	var c := [_tone(Color(0.42, 0.26, 0.16), K.MAHOGANY), _tone(Color(0.20, 0.15, 0.13), K.WALNUT), BOARDS_OLD][rng.randi() % 3] as Color
	_coffin_shape(_h - 0.045, c)
	detail(true)
	for e: float in [0.0, 1.0]:
		for q in 2:
			var z := _dp * (0.42 + q * 0.26)
			var x := lerpf(0.0, _w * 0.18, (z / _dp - 0.3) / 0.7) if e == 0.0 else _w - lerpf(0.0, _w * 0.18, (z / _dp - 0.3) / 0.7)
			var o := -0.04 if e == 0.0 else 0.04
			bar([Vector3(x, _h * 0.6, z - 0.10), Vector3(x + o, _h * 0.52, z - 0.10), Vector3(x + o, _h * 0.52, z + 0.10), Vector3(x, _h * 0.6, z + 0.10)], 0.012, BRASS, 5)
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.5, _h + 0.004, _dp * 0.40)), func(): _word(["R.I.P.", "KEVIN", "FLOOR MODEL", "OCCUPIED"][rng.randi() % 4], 0.0, 0.0, 0.10, 0.0, BRASS, _w * 0.5))
	detail(false)
	holds("su_weird", rng.randi_range(1, 5))


## It stands, and its lid is ajar.
func _su_coffin_up() -> void:
	var c := _tone(Color(0.36, 0.22, 0.14), K.MAHOGANY)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, _h, 0.0)), func():
		var keep := _dp
		_dp = _h
		_coffin_shape(keep - 0.10, c)
		_dp = keep)
	inside(Transform3D(Basis(Vector3.UP, -0.30) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.05, _h, _dp - 0.10)), func():
		var keep := _dp
		_dp = _h
		_coffin_shape(0.05, c.lightened(0.05))
		_dp = keep)
	detail(true)
	for q in 4:
		box(_w * (0.62 + q * 0.045), _w * (0.62 + q * 0.045) + 0.018, 1.02, 1.10, _dp - 0.09, _dp - 0.015, Color(0.86, 0.83, 0.74, K.PLASTIC / 255.0), ALL)
	detail(false)
	holds("su_weird", 2)


## Copper pot on a burner, the arm, the worm in its barrel, jugs.
func _su_still() -> void:
	var r := minf(0.40, _dp * 0.44)
	var x := r + 0.05
	var z := _dp * 0.5
	for q in 3:
		var a := TAU * q / 3.0 + 0.4
		rod(Vector3(x + cos(a) * r * 0.8, 0, z + sin(a) * r * 0.8), Vector3(x + cos(a) * r * 0.8, 0.34, z + sin(a) * r * 0.8), 0.018, DARK_IRON, 5)
	turned(x, z, [Vector2(0.12, 0.10), Vector2(0.14, 0.24), Vector2(0.0, 0.25)], 8, DARK_IRON)
	turned(x, z, [Vector2(r * 0.86, 0.32), Vector2(r, 0.42), Vector2(r, 0.86), Vector2(r * 0.72, 1.06), Vector2(r * 0.30, 1.18), Vector2(r * 0.40, 1.34), Vector2(r * 0.34, 1.48), Vector2(0.0, 1.56)], 14, COPPER)
	var x2 := _w - 0.42
	bar([Vector3(x, 1.52, z), Vector3(x + 0.12, 1.60, z), Vector3(x2 - 0.20, 1.24, z), Vector3(x2, 1.12, z), Vector3(x2, 0.95, z)], 0.032, COPPER, 7)
	turned(x2, z, [Vector2(0.30, 0.0), Vector2(0.35, 0.40), Vector2(0.31, 0.80), Vector2(0.28, 0.80), Vector2(0.28, 0.74), Vector2(0.0, 0.74)], 12, OAKEN)
	for y: float in [0.14, 0.62]:
		turned(x2, z, [Vector2(0.345, y), Vector2(0.352, y), Vector2(0.352, y + 0.05), Vector2(0.345, y + 0.05)], 12, DARK_IRON)
	detail(true)
	for q in 14:
		var a := q * 0.9
		var b := (q + 1) * 0.9
		rod(Vector3(x2 + cos(a) * 0.20, 0.96 - q * 0.02, z + sin(a) * 0.20), Vector3(x2 + cos(b) * 0.20, 0.94 - q * 0.02, z + sin(b) * 0.20), 0.014, COPPER, 5)
	_word("XXX", x2, 0.36, 0.13, z + 0.355, INK, 0.3)
	detail(false)
	for q in 4:
		thing("flask")
		var jx := x + r + 0.12 + q * 0.13
		if jx < x2 - 0.38:
			turned(jx, _dp * 0.80, [Vector2(0.055, 0.0), Vector2(0.060, 0.14), Vector2(0.022, 0.22), Vector2(0.024, 0.27), Vector2(0.0, 0.27)], 8, Color(0.62, 0.48, 0.32, K.ENAMEL / 255.0))
		done()
	holds("g_wine", rng.randi_range(2, 6))


func _su_barrels() -> void:
	for q in 2:
		var x := _w * (0.25 + 0.5 * q)
		var r := minf(_w * 0.245, _dp * 0.48)
		turned(x, _dp * 0.5, [Vector2(r * 0.84, 0.0), Vector2(r, _h * 0.5), Vector2(r * 0.84, _h), Vector2(r * 0.78, _h), Vector2(r * 0.78, _h - 0.03), Vector2(0.0, _h - 0.03)], 12, OAKEN)
		for y: float in [0.12, 0.30, 0.70, 0.88]:
			var rr := lerpf(r * 0.84, r, 1.0 - absf(y - 0.5) * 2.0) + 0.006
			turned(x, _dp * 0.5, [Vector2(rr - 0.01, _h * y - 0.02), Vector2(rr, _h * y - 0.02), Vector2(rr, _h * y + 0.02), Vector2(rr - 0.01, _h * y + 0.02)], 12, DARK_IRON)
	holds("g_wine", rng.randi_range(1, 4))


# ------------------------------------------------------------------ stuffed

## On its hind legs, arms up, in a party hat now and then.
func _su_bear() -> void:
	var m := _w * 0.5
	var z := _dp * 0.46
	var f := (_h - 0.14) / 2.1
	soft(0.05, _w - 0.05, 0.0, 0.14, 0.02, _dp - 0.02, 0.01, OAKEN)
	inside(Transform3D(Basis.from_scale(Vector3.ONE * f), Vector3(m, 0.14, z)), func():
		for e: float in [-1.0, 1.0]:
			soft(e * 0.20 - 0.14, e * 0.20 + 0.14, 0.0, 0.70, -0.17, 0.15, 0.08, BEARFUR)
			soft(e * 0.20 - 0.14, e * 0.20 + 0.14, 0.0, 0.12, -0.10, 0.34, 0.05, BEARFUR)
			# Arms.
			inside(Transform3D(Basis(Vector3.BACK, e * 0.30) * Basis(Vector3.RIGHT, 0.62), Vector3(e * 0.32, 1.32, 0.02)), func():
				soft(-0.11, 0.11, -0.10, 0.52, -0.11, 0.11, 0.07, BEARFUR)
				soft(-0.12, 0.12, 0.44, 0.66, -0.09, 0.13, 0.06, BEARFUR.darkened(0.15))
				for q in 4:
					bar([Vector3(-0.08 + q * 0.053, 0.62, 0.10), Vector3(-0.08 + q * 0.053, 0.70, 0.17)], 0.012, Color(0.86, 0.82, 0.70, K.ENAMEL / 255.0), 4))
		turned(0, 0, [Vector2(0.30, 0.46), Vector2(0.38, 0.72), Vector2(0.36, 1.10), Vector2(0.26, 1.46), Vector2(0.0, 1.56)], 11, BEARFUR, 1.0, 0.82)
		turned(0, 0.17, [Vector2(0.10, 0.62), Vector2(0.20, 0.86), Vector2(0.15, 1.20), Vector2(0.0, 1.30)], 9, BEARFUR.lightened(0.10), 1.0, 0.86)
		soft(-0.19, 0.19, 1.50, 1.86, -0.16, 0.20, 0.12, BEARFUR)
		soft(-0.10, 0.10, 1.62, 1.72, 0.14, 0.40, 0.05, BEARFUR.lightened(0.16))
		soft(-0.08, 0.08, 1.53, 1.58, 0.12, 0.34, 0.02, BEARFUR.darkened(0.2))
		box(-0.06, 0.06, 1.575, 1.625, 0.14, 0.33, _tone(Color(0.52, 0.12, 0.12), K.PLASTIC), ALL)
		soft(-0.04, 0.04, 1.685, 1.735, 0.37, 0.42, 0.02, INK)
		for e: float in [-1.0, 1.0]:
			soft(e * 0.15 - 0.06, e * 0.15 + 0.06, 1.80, 1.93, -0.04, 0.02, 0.03, BEARFUR.darkened(0.1))
			soft(e * 0.085 - 0.018, e * 0.085 + 0.018, 1.735, 1.77, 0.185, 0.21, 0.01, INK)
		if rng.randf() < 0.6:
			var hat := _tone(St.pick(rng, BRIGHT), K.PAINT)
			turned(0, 0.02, [Vector2(0.13, 1.84), Vector2(0.0, 2.10)], 10, hat)
			soft(-0.03, 0.03, 2.07, 2.13, -0.01, 0.05, 0.02, WHITE))


func _su_beaver() -> void:
	var c := Color(0.42, 0.28, 0.17, K.CORDUROY / 255.0)
	soft(0, _w, 0, 0.04, 0, _dp, 0.008, OAKEN)
	var m := _w * 0.5
	turned(m, _dp * 0.44, [Vector2(_w * 0.36, 0.04), Vector2(_w * 0.40, _h * 0.26), Vector2(_w * 0.28, _h * 0.55), Vector2(0.0, _h * 0.62)], 9, c)
	turned(m, _dp * 0.50, [Vector2(_w * 0.16, _h * 0.48), Vector2(_w * 0.27, _h * 0.60), Vector2(_w * 0.22, _h * 0.74), Vector2(0.0, _h * 0.79)], 9, c)
	soft(m - 0.05, m + 0.05, _h * 0.56, _h * 0.66, _dp * 0.62, _dp * 0.80, 0.02, c.lightened(0.15))
	box(m - 0.018, m + 0.018, _h * 0.48, _h * 0.57, _dp * 0.76, _dp * 0.785, Color(0.92, 0.74, 0.36, K.ENAMEL / 255.0), ALL)
	soft(m - _w * 0.22, m + _w * 0.22, 0.05, 0.075, 0.0, _dp * 0.26, 0.01, DARK_IRON)
	# A tall hat.
	turned(m, _dp * 0.48, [Vector2(_w * 0.32, _h * 0.76), Vector2(_w * 0.32, _h * 0.775), Vector2(_w * 0.19, _h * 0.78), Vector2(_w * 0.20, _h), Vector2(0.0, _h)], 10, _tone(Color(0.09, 0.09, 0.10), K.VELVET))
	detail(true)
	for e: float in [-0.05, 0.05]:
		box(m + e - 0.010, m + e + 0.010, _h * 0.66, _h * 0.695, _dp * 0.68, _dp * 0.72, INK, FRONT | SIDES)
	detail(false)


func _su_jackalope() -> void:
	var c := Color(0.62, 0.50, 0.36, K.CORDUROY / 255.0)
	soft(0, _w, 0, 0.04, 0, _dp, 0.008, OAKEN)
	var m := _w * 0.5
	turned(m, _dp * 0.42, [Vector2(_w * 0.32, 0.04), Vector2(_w * 0.36, _h * 0.20), Vector2(_w * 0.22, _h * 0.40), Vector2(0.0, _h * 0.44)], 8, c, 1.0, 1.15)
	turned(m, _dp * 0.58, [Vector2(_w * 0.10, _h * 0.34), Vector2(_w * 0.21, _h * 0.44), Vector2(_w * 0.16, _h * 0.56), Vector2(0.0, _h * 0.59)], 8, c)
	for e: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, -e * 0.14), Vector3(m + e * 0.035, _h * 0.55, _dp * 0.50)), func(): soft(-0.022, 0.022, 0.0, _h * 0.40, -0.012, 0.012, 0.01, c.lightened(0.1)))
		var bone := Color(0.80, 0.72, 0.56, K.ENAMEL / 255.0)
		bar([Vector3(m + e * 0.03, _h * 0.56, _dp * 0.62), Vector3(m + e * 0.10, _h * 0.72, _dp * 0.62), Vector3(m + e * 0.09, _h * 0.90, _dp * 0.66)], 0.008, bone, 5)
		bar([Vector3(m + e * 0.10, _h * 0.72, _dp * 0.62), Vector3(m + e * 0.16, _h * 0.84, _dp * 0.62)], 0.007, bone, 5)
		detail(true)
		box(m + e * 0.045 - 0.009, m + e * 0.045 + 0.009, _h * 0.48, _h * 0.51, _dp * 0.70, _dp * 0.735, INK, FRONT | SIDES)
		detail(false)


# ------------------------------------------------------------------ nobody asks

## Bars as thick as a thumb, some of them bent apart from the inside.
func _su_cage() -> void:
	var c := DARK_IRON
	box(0, _w, 0.0, 0.10, 0, _dp, c, ALL & ~BOTTOM)
	box(0, _w, _h - 0.06, _h, 0, _dp, c)
	for x: float in [0.03, _w - 0.03]:
		for z: float in [0.03, _dp - 0.03]:
			rod(Vector3(x, 0.1, z), Vector3(x, _h - 0.05, z), 0.030, c, 6)
	var bars := func(a: Vector3, b: Vector3, bent: bool) -> void:
		var n := int(a.distance_to(b) / 0.14)
		for q in range(1, n):
			var p := a.lerp(b, float(q) / n)
			var t := float(q) / n - 0.5
			if bent and absf(t) < 0.22:
				var d := (b - a).normalized() * signf(t if t != 0.0 else 1.0) * 0.17 + Vector3(0, 0, 0.12)
				bar([p, p + Vector3(0, _h * 0.28, 0) + d * 0.8, p + Vector3(0, _h * 0.48, 0) + d * 1.25, p + Vector3(0, _h * 0.70, 0) + d * 0.6, p + Vector3(0, _h - 0.15, 0)], 0.014, c, 5)
			else:
				rod(p, p + Vector3(0, _h - 0.15, 0), 0.014, c, 5)
	bars.call(Vector3(0.03, 0.1, _dp - 0.03), Vector3(_w - 0.03, 0.1, _dp - 0.03), true)
	bars.call(Vector3(0.03, 0.1, 0.03), Vector3(_w - 0.03, 0.1, 0.03), false)
	bars.call(Vector3(0.03, 0.1, 0.03), Vector3(0.03, 0.1, _dp - 0.03), false)
	bars.call(Vector3(_w - 0.03, 0.1, 0.03), Vector3(_w - 0.03, 0.1, _dp - 0.03), false)
	turned(_w * 0.28, _dp * 0.5, [Vector2(0.12, 0.10), Vector2(0.17, 0.19), Vector2(0.15, 0.19), Vector2(0.10, 0.13), Vector2(0.0, 0.13)], 10, STEEL)
	detail(true)
	for q in 9:
		var p := Vector3(rng.randf_range(0.4, _w - 0.3), 0.115, rng.randf_range(0.3, _dp - 0.3))
		var a := rng.randf() * TAU
		bar([p, p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.12, 0.26)], 0.015, Color(0.88, 0.84, 0.72, K.PLASTIC / 255.0), 5)
	box(_w * 0.10, _w * 0.42, 1.18, 1.44, _dp + 0.005, _dp + 0.015, Color(0.92, 0.80, 0.20, K.PAINT / 255.0), ALL)
	_word("DO NOT", _w * 0.26, 1.325, 0.07, _dp + 0.018, INK, _w * 0.28)
	_word(["FEED", "WAKE", "NAME IT"][rng.randi() % 3], _w * 0.26, 1.215, 0.08, _dp + 0.018, _tone(Color(0.72, 0.10, 0.10), K.PAINT), _w * 0.28)
	detail(false)


## Photos, notes, a map, and red string from everything to everything.
func _su_board() -> void:
	soft(0, _w, 0, _h, 0, 0.03, 0.008, CORKY)
	print_front(_w * 0.36, _w * 0.66, _h * 0.20, _h * 0.80, 0.032, Color(1, 1, 1, K.MAP / 255.0))
	var pins := []
	detail(true)
	for q in 22:
		var p := Vector2(rng.randf_range(0.10, _w - 0.10), rng.randf_range(0.10, _h - 0.10))
		if absf(p.x - _w * 0.51) < _w * 0.16 and rng.randf() < 0.6:
			continue
		var s := Vector2(rng.randf_range(0.09, 0.15), rng.randf_range(0.09, 0.14))
		inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.16, 0.16)), Vector3(p.x, p.y, 0.034 + q * 0.0004)), func():
			var kind := rng.randi() % 3
			box(-s.x * 0.5, s.x * 0.5, -s.y * 0.5, s.y * 0.5, 0.0, 0.002, [PAPER, Color(0.94, 0.86, 0.36, K.PAINT / 255.0), Color(0.30, 0.32, 0.34, K.PAINT / 255.0)][kind], FRONT)
			if kind == 2:
				_disc(0, s.y * 0.1, s.y * 0.22, 0.003, Color(0.66, 0.62, 0.58, K.PAINT / 255.0), 8)
				box(-s.x * 0.28, s.x * 0.28, -s.y * 0.42, -s.y * 0.12, 0.002, 0.003, Color(0.60, 0.56, 0.52, K.PAINT / 255.0), FRONT)
			elif rng.randf() < 0.55:
				_word(["WHO?", "6 PM", "BIRDS", "LIES", "HIM", "WHY", "13", "MILK", "GARY"][rng.randi() % 9], 0, -0.018, 0.036, 0.003, INK, s.x * 0.86))
		pins.append(p + Vector2(0, s.y * 0.4))
	var string := _tone(Color(0.78, 0.08, 0.08), K.KNIT)
	for q in pins.size() - 1:
		for to: int in [q + 1, (q * 7 + 3) % pins.size()]:
			var a: Vector2 = pins[q]
			var b: Vector2 = pins[to]
			if a.distance_to(b) > 0.05:
				rod(Vector3(a.x, a.y, 0.050), Vector3(b.x, b.y, 0.050), 0.0035, string, 3)
	_word("IT WAS THE GEESE", _w * 0.5, _h - 0.10, 0.075, 0.052, string, _w * 0.7)
	detail(false)


## A ring one can walk through, wires, a car battery, a dial, and a button nobody should press.
func _su_machine() -> void:
	var r := _h * 0.5 - 0.06
	var m := Vector3(_w * 0.5, _h * 0.5 + 0.03, _dp * 0.42)
	var c := _tone(Color(0.62, 0.64, 0.66), K.GALVANIZED)
	for q in 20:
		var a := TAU * q / 20.0
		var b := TAU * (q + 1) / 20.0
		var p := m + Vector3(cos(a), sin(a), 0) * r
		var o := m + Vector3(cos(b), sin(b), 0) * r
		rod(p, o, 0.085, c, 7)
		if q % 2 == 0:
			var n := Vector3(cos(a), sin(a), 0)
			rod(p - n * 0.10, p + n * 0.13, 0.05, COPPER, 6)
			rod(p + n * 0.13 * -1.0, p - n * 0.17, 0.035, GLOW if q % 4 == 0 else WARM, 6)
	box(0.10, _w - 0.10, 0.0, 0.14, 0.06, _dp * 0.78, DARK_STEEL, ALL & ~BOTTOM)
	# The desk beside it.
	var x0 := _w - 0.52
	inside(Transform3D(Basis(Vector3.UP, -0.35), Vector3(x0, 0, _dp - 0.36)), func():
		box(0, 0.44, 0, 0.92, 0, 0.30, _tone(Color(0.34, 0.42, 0.36), K.STEEL), ALL & ~BOTTOM)
		_plain_top(0.0, 0.44, 0.92, 1.06, 0.30, _tone(Color(0.30, 0.38, 0.32), K.STEEL))
		detail(true)
		_disc(0.12, 0.70, 0.075, 0.304, PAPER, 14)
		rod(Vector3(0.12, 0.70, 0.31), Vector3(0.17, 0.735, 0.31), 0.004, REDDISH, 4)
		_word("1885", 0.30, 0.67, 0.06, 0.305, REDDISH, 0.2)
		soft(0.27, 0.35, 0.44, 0.52, 0.30, 0.34, 0.015, REDDISH)
		_word("NO", 0.31, 0.55, 0.05, 0.305, PAPER, 0.1)
		_word("BACK BY 5", 0.22, 0.24, 0.05, 0.305, PAPER, 0.36)
		detail(false))
	thing("battery")
	soft(0.16, 0.44, 0.14, 0.34, _dp * 0.80 - 0.18, _dp * 0.80, 0.015, BLACK)
	done()
	for q in 3:
		bar([Vector3(0.22 + q * 0.07, 0.34, _dp * 0.72), Vector3(0.10 + q * 0.05, 0.55 + q * 0.1, _dp * 0.66), m + Vector3(-r * (0.99 - q * 0.02), -0.2 + q * 0.25, 0.05)], 0.012, _tone([Color(0.76, 0.12, 0.10), Color(0.12, 0.12, 0.13), Color(0.90, 0.72, 0.12)][q], K.PLASTIC), 5)
	bump(0.10, 0.32, 0, _h, 0.1, _dp * 0.7)
	bump(_w - 0.32, _w - 0.10, 0, _h, 0.1, _dp * 0.7)
	bump(x0, _w, 0, 1.0, _dp - 0.45, _dp)


func _plain_top(x0: float, x1: float, y0: float, y1: float, z1: float, col: Color) -> void:
	quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, 0), Vector3(x0, y1, 0), Vector3(0, 0.9, 0.42), col, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, z1), Vector2(x0, z1))
	quad(Vector3(x1, y0, 0), Vector3(x0, y0, 0), Vector3(x0, y1, 0), Vector3(x1, y1, 0), Vector3.FORWARD, col, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 0.1), Vector2(x0, 0.1))


## Something small and gray floats in there.
func _su_tank() -> void:
	var m := _w * 0.5
	turned(m, m, [Vector2(m, 0.0), Vector2(m, 0.36), Vector2(m * 0.9, 0.42), Vector2(0.0, 0.42)], 16, DARK_STEEL)
	turned(m, m, [Vector2(m * 0.9, _h - 0.30), Vector2(m, _h - 0.24), Vector2(m * 0.86, _h - 0.05), Vector2(0.0, _h)], 16, DARK_STEEL)
	for q in 4:
		var a := TAU * (q + 0.5) / 4.0
		rod(Vector3(m + cos(a) * m * 0.86, 0.4, m + sin(a) * m * 0.86), Vector3(m + cos(a) * m * 0.86, _h - 0.28, m + sin(a) * m * 0.86), 0.022, STEEL, 6)
	# (The glass can't be looked through: the back of the tank shines, and what is in it stands before that.)
	turned(m, m * 0.72, [Vector2(m * 0.62, 0.42), Vector2(m * 0.62, _h - 0.28)], 14, GLOW, 1.0, 0.6)
	var g := Color(0.60, 0.66, 0.62, K.PLASTIC / 255.0)
	var y := 0.62
	turned(m, m * 1.26, [Vector2(0.05, y), Vector2(0.10, y + 0.24), Vector2(0.12, y + 0.50), Vector2(0.04, y + 0.60)], 8, g)
	for e: float in [-1.0, 1.0]:
		bar([Vector3(m + e * 0.11, y + 0.50, m * 1.26), Vector3(m + e * 0.22, y + 0.28, m * 1.30), Vector3(m + e * 0.14, y + 0.08, m * 1.44)], 0.022, g, 5)
		bar([Vector3(m + e * 0.05, y + 0.04, m * 1.26), Vector3(m + e * 0.10, y - 0.10, m * 1.38), Vector3(m + e * 0.06, y - 0.17, m * 1.26)], 0.028, g, 5)
	turned(m, m * 1.28, [Vector2(0.0, y + 0.56), Vector2(0.08, y + 0.66), Vector2(0.17, y + 0.84), Vector2(0.13, y + 0.98), Vector2(0.0, y + 1.03)], 10, g)
	for e: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, e * 0.45), Vector3(m + e * 0.075, y + 0.79, m * 1.28 + 0.135)), func(): soft(-0.055, 0.055, -0.03, 0.03, -0.03, 0.025, 0.025, INK))
	detail(true)
	box(m - 0.22, m + 0.22, 0.10, 0.28, m * 2.0 - 0.03, m * 2.0 + 0.005, PAPER, ALL)
	_word(["OSCODA 1953", "BRAD", "RETURN TO OHIO"][rng.randi() % 3], m, 0.155, 0.07, m * 2.0 + 0.008, INK, 0.38)
	detail(false)
	shade(0, _w, 0, _dp)


func _su_console() -> void:
	var c := _tone(Color(0.52, 0.56, 0.54), K.STEEL)
	box(0, _w, 0, 0.78, 0.02, _dp, c, ALL & ~BOTTOM)
	box(0, _w, 0.78, _h, 0.02, 0.24, c.darkened(0.1), ALL & ~BOTTOM)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.24)), func(): _plain_top(0, _w, 0.80, 0.95, _dp - 0.24, c.lightened(0.08)))
	soft(_w * 0.10, _w * 0.48, 0.98, _h - 0.05, 0.23, 0.26, 0.02, GLOW.darkened(0.45))
	detail(true)
	bar([Vector3(_w * 0.13, 1.10, 0.265), Vector3(_w * 0.22, 1.10, 0.265), Vector3(_w * 0.25, 1.22, 0.265), Vector3(_w * 0.29, 1.02, 0.265), Vector3(_w * 0.32, 1.10, 0.265), Vector3(_w * 0.45, 1.10, 0.265)], 0.006, GLOW, 4)
	for q in 12:
		var x := _w * (0.56 + (q % 4) * 0.10)
		soft(x, x + 0.05, 1.02 + (q / 4) * 0.09, 1.06 + (q / 4) * 0.09, 0.235, 0.255, 0.01, [REDDISH, WARM, GLOW, BLACK][rng.randi() % 4])
	for q in 7:
		var x := _w * (0.08 + q * 0.13)
		rod(Vector3(x, 0.87, _dp - 0.22), Vector3(x, 0.96, _dp - 0.20), 0.008, STEEL, 5)
		soft(x - 0.015, x + 0.015, 0.95, 0.98, _dp - 0.215, _dp - 0.185, 0.012, [REDDISH, BLACK][q % 2])
	detail(false)
	holds("su_weird", 1)


## A person, more or less. pose: 0 arms down, 1 one arm up, 2 both forward.
func _figure(h: float, skin: Color, clothes: Color, legs: Color, pose: int, melt := 0.0) -> void:
	for e: float in [-1.0, 1.0]:
		bar([Vector3(e * 0.09, 0.02, 0.0), Vector3(e * 0.095, h * 0.27, 0.01), Vector3(e * 0.085, h * 0.50, 0.0)], 0.062, legs, 7)
		soft(e * 0.09 - 0.05, e * 0.09 + 0.05, 0.0, 0.07, -0.07, 0.16, 0.03, legs.darkened(0.4))
	turned(0, 0, [Vector2(0.155, h * 0.46), Vector2(0.140, h * 0.60), Vector2(0.195, h * 0.76), Vector2(0.150, h * 0.82), Vector2(0.05, h * 0.845)], 10, clothes, 1.0, 0.62)
	turned(0, 0, [Vector2(0.048, h * 0.83), Vector2(0.046, h * 0.875)], 7, skin)
	turned(0, 0.01 + melt * 0.04, [Vector2(0.02, h * 0.855 - melt * 0.06), Vector2(0.066, h * 0.89), Vector2(0.080, h * 0.94), Vector2(0.060, h * 0.985), Vector2(0.0, h)], 9, skin, 0.92, 1.05)
	for e: float in [-1.0, 1.0]:
		var hand := Vector3(e * 0.25, h * 0.47, 0.05)
		var elbow := Vector3(e * 0.24, h * 0.62, -0.02)
		if pose == 1 and e > 0.0:
			elbow = Vector3(0.36, h * 0.78, 0.04)
			hand = Vector3(0.34, h * 0.94, 0.10)
		elif pose == 2:
			elbow = Vector3(e * 0.22, h * 0.64, 0.06)
			hand = Vector3(e * 0.16, h * 0.70, 0.28)
		bar([Vector3(e * 0.18, h * 0.795, 0.0), elbow], 0.048, clothes, 6)
		bar([elbow, hand], 0.036, skin, 6)
		soft(hand.x - 0.032, hand.x + 0.032, hand.y - 0.05, hand.y + 0.03, hand.z - 0.02, hand.z + 0.025, 0.015, skin)


func _su_dummy() -> void:
	var skin := Color(0.90, 0.88, 0.84, K.PLASTIC / 255.0) if rng.randf() < 0.75 else Color(0.20, 0.20, 0.21, K.PLASTIC / 255.0)
	var bare := rng.randf() < 0.55
	var c := skin if bare else _tone(St.pick(rng, RAGS), K.CLOTH)
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, 0.0, _dp * 0.45)), func():
		_figure(_h, skin, c, skin if bare else _tone(St.pick(rng, RAGS), K.CORDUROY), rng.randi() % 3))
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.20, 0.0), Vector2(0.20, 0.015), Vector2(0.0, 0.02)], 12, St.CHROME)


## They stood in a museum until the air conditioning broke.
func _su_wax() -> void:
	var say: String = St.pick(rng, _d.say)
	var c: Color = {"THE KING": Color(0.90, 0.89, 0.85), "OLD ABE": Color(0.12, 0.12, 0.13), "A PIRATE": Color(0.50, 0.12, 0.12), "ELVIN": Color(0.92, 0.90, 0.84), "JUDGE JOYCE": Color(0.10, 0.10, 0.11), "BIGFOOT'S LAWYER": Color(0.30, 0.20, 0.13)}.get(say, St.pick(rng, RAGS))
	var skin := SKIN_WAX if say != "BIGFOOT'S LAWYER" else BEARFUR
	var h := _h - 0.12
	soft(0, _w, 0, 0.12, 0, _dp, 0.01, OAKEN)
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, 0.12, _dp * 0.45)), func():
		_figure(h, skin, _tone(c, K.VELVET), _tone(c.darkened(0.2), K.CORDUROY), rng.randi() % 3, 1.0)
		if say == "OLD ABE":
			turned(0, 0, [Vector2(0.14, h * 0.965), Vector2(0.14, h * 0.972), Vector2(0.085, h * 0.975), Vector2(0.085, h * 1.10), Vector2(0.0, h * 1.10)], 10, INK)
			turned(0, 0.03, [Vector2(0.03, h * 0.835), Vector2(0.075, h * 0.89), Vector2(0.07, h * 0.905)], 8, INK)
		elif say == "A PIRATE":
			box(-0.17, 0.17, h * 0.965, h * 1.02, -0.05, 0.07, INK, ALL)
			box(0.0, 0.06, h * 0.925, h * 0.95, 0.075, 0.095, INK, ALL)
		elif say in ["THE KING", "ELVIN"]:
			soft(-0.085, 0.085, h * 0.95, h * 1.02, -0.09, 0.11, 0.035, INK)
			for e: float in [-1.0, 1.0]:
				box(e * 0.078 - 0.006, e * 0.078 + 0.006, h * 0.885, h * 0.95, 0.0, 0.05, INK, ALL)
		detail(true)
		for e: float in [-0.028, 0.028]:
			box(e - 0.010, e + 0.010, h * (0.930 if e < 0.0 else 0.918), h * (0.930 if e < 0.0 else 0.918) + 0.014, 0.08, 0.098, INK, FRONT | SIDES)
		# It ran down the chest.
		for q in 5:
			var x := -0.05 + q * 0.025
			bar([Vector3(x, h * 0.87, 0.07), Vector3(x * 1.4, h * (0.80 - (q % 3) * 0.04), 0.13)], 0.012, skin, 4)
		detail(false))
	detail(true)
	box(_w * 0.08, _w * 0.92, 0.02, 0.10, _dp, _dp + 0.006, BRASS, ALL)
	_word(say, _w * 0.5, 0.038, 0.045, _dp + 0.008, INK, _w * 0.76)
	detail(false)


func _su_money() -> void:
	var c := _tone(Color(0.46, 0.47, 0.48), K.STEEL)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.006, BIRCH)
	for x: float in [0.05, _w - 0.05]:
		for z: float in [0.05, _dp - 0.05]:
			rod(Vector3(x, 0, z), Vector3(x, _h - 0.03, z), 0.018, c, 6)
	for q in 16:
		var x := 0.12 + (q % 8) * (_w - 0.62) / 8.0
		var z := 0.14 + (q / 8) * 0.18
		if x > _w - 0.5:
			continue
		thing("cash_bundle")
		for k in 2 + rng.randi() % 3:
			box(x, x + 0.085, _h + k * 0.022, _h + 0.020 + k * 0.022, z, z + 0.15, Color(0.52, 0.64, 0.48, K.PAPER_EDGES / 255.0), ALL & ~BOTTOM)
		box(x - 0.001, x + 0.086, _h, _h + 0.045, z + 0.06, z + 0.09, PAPER, ALL & ~BOTTOM)
		done()
	# The machine that counts.
	soft(_w - 0.44, _w - 0.12, _h, _h + 0.20, 0.14, 0.42, 0.02, DARK_STEEL)
	box(_w - 0.40, _w - 0.16, _h + 0.20, _h + 0.24, 0.18, 0.30, STEEL, ALL)
	detail(true)
	_word("9999", _w - 0.28, _h + 0.08, 0.05, 0.422, GLOW, 0.2)
	detail(false)
	holds("su_money", rng.randi_range(4, 12))


func _su_duffels() -> void:
	var n := maxi(2, roundi(_w / 0.55))
	for q in n:
		var x := _w * (q + 0.5) / n
		var c := _tone([Color(0.14, 0.15, 0.17), Color(0.28, 0.32, 0.22), Color(0.20, 0.24, 0.34)][rng.randi() % 3], K.CLOTH)
		soft(x - _w * 0.46 / n, x + _w * 0.46 / n, 0.0, _h * 0.78, 0.04, _dp - 0.04, 0.10, c)
		detail(true)
		for z: float in [_dp * 0.32, _dp * 0.68]:
			bar([Vector3(x - 0.10, _h * 0.72, z), Vector3(x - 0.07, _h, _dp * 0.5), Vector3(x + 0.07, _h, _dp * 0.5), Vector3(x + 0.10, _h * 0.72, z)], 0.012, BLACK, 5)
		if q == 0:
			for k in 3:
				box(x - 0.10 + k * 0.07, x - 0.04 + k * 0.07, _h * 0.76, _h * 0.76 + 0.05, _dp * 0.40, _dp * 0.55, Color(0.52, 0.64, 0.48, K.PAPER_EDGES / 255.0), ALL)
		detail(false)
	holds("su_money", rng.randi_range(8, 20))


## Crates with wire in front, straw, and what is left of the residents.
func _su_coops() -> void:
	var cols := 2
	var rows := maxi(2, roundi(_h / 0.44))
	for r in rows:
		for q in cols:
			var x0 := _w * q / cols + 0.01
			var x1 := _w * (q + 1) / cols - 0.01
			var y0 := _h * r / rows
			var y1 := _h * (r + 1) / rows - 0.012
			for w: Array in [[x0, x0 + 0.02, y0, y1], [x1 - 0.02, x1, y0, y1], [x0, x1, y0, y0 + 0.02], [x0, x1, y1 - 0.02, y1]]:
				box(w[0], w[1], w[2], w[3], 0.0, _dp, BOARDS_OLD, ALL)
			box(x0, x1, y0, y1, 0.0, 0.015, BOARDS_OLD.darkened(0.3), FRONT | BACK)
			soft(x0 + 0.03, x1 - 0.03, y0 + 0.02, y0 + 0.07, 0.04, _dp - 0.03, 0.02, Color(0.80, 0.68, 0.38, K.WICKER / 255.0))
			detail(true)
			for k in 7:
				var x := lerpf(x0 + 0.03, x1 - 0.03, k / 6.0)
				rod(Vector3(x, y0 + 0.02, _dp - 0.01), Vector3(x, y1 - 0.02, _dp - 0.01), 0.004, St.CHROME, 4)
			detail(false)
			if rng.randf() < 0.45:
				# One is still there.
				var c := _tone(Color(0.46, 0.48, 0.54), K.CORDUROY)
				var m := lerpf(x0, x1, rng.randf_range(0.35, 0.65))
				inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.8, 0.8)), Vector3(m, y0 + 0.07, _dp * 0.55)), func():
					turned(0, 0, [Vector2(0.03, 0.0), Vector2(0.06, 0.05), Vector2(0.04, 0.12), Vector2(0.0, 0.14)], 7, c, 0.9, 1.4)
					turned(0, 0.05, [Vector2(0.02, 0.10), Vector2(0.032, 0.16), Vector2(0.0, 0.20)], 6, c.darkened(0.2))
					bar([Vector3(0, 0.155, 0.07), Vector3(0, 0.15, 0.10)], 0.006, BEAK, 4))
	detail(true)
	_word("RACING TEAM", _w * 0.5, _h - 0.055, 0.035, _dp + 0.003, INK, _w * 0.6)
	detail(false)


func _su_growlamp() -> void:
	soft(0, _w, 0.04, _h, 0, _dp, 0.02, WHITE)
	box(0.04, _w - 0.04, 0.03, 0.05, 0.04, _dp - 0.04, Color(0.92, 0.62, 1.0, K.AM_LAMP / 255.0), BOTTOM | SIDES)
	for x: float in [0.12, _w - 0.12]:
		rod(Vector3(x, _h, _dp * 0.5), Vector3(x, _h + 0.6, _dp * 0.5), 0.006, STEEL, 4)


func _su_bigfish() -> void:
	var c := Color(0.52, 0.50, 0.22, K.ENAMEL / 255.0)
	var m := _dp * 0.5
	for x: float in [_w * 0.35, _w * 0.62]:
		rod(Vector3(x, 0, m), Vector3(x, _h * 0.4, m), 0.05, STEEL, 7)
		box(x - 0.2, x + 0.2, 0, 0.04, m - 0.3, m + 0.3, DARK_STEEL, ALL)
	inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(_w * 0.84, _h * 0.56, m)), func():
		turned(0, 0, [Vector2(0.05, -_w * 0.10), Vector2(_h * 0.17, 0.02), Vector2(_h * 0.27, _w * 0.22), Vector2(_h * 0.27, _w * 0.40), Vector2(_h * 0.13, _w * 0.66), Vector2(_h * 0.07, _w * 0.72), Vector2(0.0, _w * 0.73)], 12, c, 1.0, 0.62))
	var fin := func(pts: PackedVector2Array) -> void:
		_flat_shape(pts, m + 0.015, c.darkened(0.2))
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w, 0, _dp)), func():
			var back := PackedVector2Array()
			for p in pts:
				back.append(Vector2(_w - p.x, p.y))
			_flat_shape(back, m + 0.015, c.darkened(0.2)))
	fin.call(PackedVector2Array([Vector2(_w * 0.14, _h * 0.56), Vector2(0.0, _h * 0.92), Vector2(_w * 0.05, _h * 0.56), Vector2(0.0, _h * 0.24)]))
	fin.call(PackedVector2Array([Vector2(_w * 0.62, _h * 0.80), Vector2(_w * 0.58, _h), Vector2(_w * 0.40, _h * 0.92), Vector2(_w * 0.38, _h * 0.78)]))
	for z: float in [-1.0, 1.0]:
		soft(_w * 0.80, _w * 0.80 + 0.14, _h * 0.60, _h * 0.60 + 0.14, m + z * 0.17 - 0.05, m + z * 0.17 + 0.05, 0.05, Color(0.92, 0.90, 0.80, K.ENAMEL / 255.0))
		soft(_w * 0.80 + 0.04, _w * 0.80 + 0.10, _h * 0.60 + 0.04, _h * 0.60 + 0.10, m + z * 0.20 - 0.05, m + z * 0.20 + 0.05, 0.03, INK)


func _su_bigburger() -> void:
	var m := _w * 0.5
	var bun := Color(0.82, 0.54, 0.24, K.ENAMEL / 255.0)
	var s := _dp / _w
	turned(m, _dp * 0.5, [Vector2(m * 0.90, 0.0), Vector2(m * 0.98, _h * 0.10), Vector2(m * 0.96, _h * 0.24), Vector2(0.0, _h * 0.26)], 18, bun, 1.0, s)
	turned(m, _dp * 0.5, [Vector2(m * 0.96, _h * 0.25), Vector2(m, _h * 0.32), Vector2(m * 0.96, _h * 0.42), Vector2(0.0, _h * 0.43)], 18, Color(0.34, 0.18, 0.11, K.PEBBLED / 255.0), 1.0, s)
	inside(Transform3D(Basis(Vector3.UP, 0.5), Vector3(m, 0, _dp * 0.5)), func(): box(-m * 0.74, m * 0.74, _h * 0.42, _h * 0.46, -m * 0.74 * s, m * 0.74 * s, Color(0.96, 0.72, 0.14, K.ENAMEL / 255.0), ALL))
	turned(m, _dp * 0.5, [Vector2(m * 0.94, _h * 0.46), Vector2(m, _h * 0.48), Vector2(m * 0.92, _h * 0.52), Vector2(0.0, _h * 0.52)], 13, Color(0.36, 0.62, 0.22, K.ENAMEL / 255.0), 1.0, s)
	turned(m, _dp * 0.5, [Vector2(m * 0.95, _h * 0.52), Vector2(m * 0.97, _h * 0.62), Vector2(m * 0.76, _h * 0.86), Vector2(m * 0.40, _h * 0.98), Vector2(0.0, _h)], 18, bun, 1.0, s)
	detail(true)
	for q in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.1, 0.72)
		var y := _h * lerpf(1.0, 0.86, clampf((r - 0.40) / 0.36, 0.0, 1.0)) - _h * (0.02 * r / 0.40 if r < 0.4 else 0.02)
		soft(m + cos(a) * r * m - 0.03, m + cos(a) * r * m + 0.03, y - 0.01, y + 0.02, (_dp * 0.5) + sin(a) * r * m * s - 0.02, _dp * 0.5 + sin(a) * r * m * s + 0.02, 0.01, Color(0.94, 0.88, 0.70, K.ENAMEL / 255.0))
	detail(false)


func _su_bigtooth() -> void:
	var c := Color(0.95, 0.94, 0.89, K.ENAMEL / 255.0)
	for x: float in [0.24, 0.76]:
		for z: float in [0.28, 0.72]:
			turned(_w * x, _dp * z, [Vector2(0.05, 0.0), Vector2(_w * 0.17, _h * 0.38), Vector2(_w * 0.20, _h * 0.52)], 8, c)
	soft(0, _w, _h * 0.40, _h * 0.94, 0, _dp, _w * 0.20, c)
	for x: float in [0.27, 0.73]:
		for z: float in [0.28, 0.72]:
			turned(_w * x, _dp * z, [Vector2(_w * 0.22, _h * 0.86), Vector2(_w * 0.14, _h * 0.97), Vector2(0.0, _h)], 9, c)
	detail(true)
	for e: float in [-1.0, 1.0]:
		soft(_w * 0.5 + e * 0.16 - 0.05, _w * 0.5 + e * 0.16 + 0.05, _h * 0.70, _h * 0.80, _dp - 0.02, _dp + 0.02, 0.04, INK)
	bar([Vector3(_w * 0.30, _h * 0.62, _dp + 0.005), Vector3(_w * 0.40, _h * 0.56, _dp + 0.01), Vector3(_w * 0.60, _h * 0.56, _dp + 0.01), Vector3(_w * 0.70, _h * 0.62, _dp + 0.005)], 0.018, INK, 5)
	detail(false)


# ------------------------------------------------------------------ holidays and hobbies

func _su_amp() -> void:
	var y := 0.0
	for q in 2:
		var h := _h * (0.62 if q == 0 else 0.38)
		soft(0, _w, y, y + h - 0.01, 0, _dp - 0.02, 0.02, _tone(Color(0.10, 0.10, 0.11), K.PEBBLED))
		box(0.04, _w - 0.04, y + 0.05, y + h - (0.05 if q == 0 else 0.13), _dp - 0.02, _dp - 0.012, _tone(Color(0.26, 0.25, 0.24), K.CLOTH), FRONT | SIDES)
		detail(true)
		if q == 0:
			for i in 2:
				_disc(_w * (0.28 + 0.44 * i), y + h * 0.48, minf(_w * 0.19, h * 0.36), _dp - 0.010, INK, 14)
				_disc(_w * (0.28 + 0.44 * i), y + h * 0.48, minf(_w * 0.07, h * 0.12), _dp - 0.008, GREY, 10)
		else:
			box(0.04, _w - 0.04, y + h - 0.11, y + h - 0.05, _dp - 0.02, _dp - 0.010, BRASS, FRONT)
			for i in 7:
				rod(Vector3(0.09 + i * (_w - 0.18) / 6.0, y + h - 0.08, _dp - 0.01), Vector3(0.09 + i * (_w - 0.18) / 6.0, y + h - 0.08, _dp + 0.012), 0.013, BLACK, 6)
			_word("LOUD", _w * 0.5, y + 0.09, 0.08, _dp - 0.008, WHITE, _w * 0.5)
		detail(false)
		y += h


func _su_blowmold() -> void:
	var m := _w * 0.5
	var z := _dp * 0.5
	var red := _tone(Color(0.80, 0.12, 0.10), K.PLASTIC)
	var white := _tone(Color(0.96, 0.94, 0.88), K.PLASTIC)
	match String(_d.form):
		"santa":
			turned(m, z, [Vector2(m * 0.70, 0.0), Vector2(m * 0.86, _h * 0.22), Vector2(m * 0.80, _h * 0.48), Vector2(m * 0.46, _h * 0.62)], 11, red)
			turned(m, z, [Vector2(m * 0.86, _h * 0.27), Vector2(m * 0.88, _h * 0.27), Vector2(m * 0.88, _h * 0.32), Vector2(m * 0.86, _h * 0.32)], 11, INK)
			turned(m, z + 0.02, [Vector2(m * 0.34, _h * 0.58), Vector2(m * 0.52, _h * 0.68), Vector2(m * 0.46, _h * 0.79)], 10, Color(0.94, 0.72, 0.60, K.PLASTIC / 255.0))
			turned(m, z + 0.05, [Vector2(0.0, _h * 0.48), Vector2(m * 0.46, _h * 0.60), Vector2(m * 0.48, _h * 0.69), Vector2(0.0, _h * 0.70)], 9, white)
			turned(m, z, [Vector2(m * 0.54, _h * 0.78), Vector2(m * 0.56, _h * 0.83), Vector2(m * 0.44, _h * 0.84), Vector2(0.0, _h)], 10, red)
			turned(m, z, [Vector2(m * 0.54, _h * 0.77), Vector2(m * 0.60, _h * 0.80), Vector2(m * 0.54, _h * 0.835)], 10, white)
		"snowman":
			turned(m, z, [Vector2(m * 0.60, 0.0), Vector2(m * 0.96, _h * 0.18), Vector2(m * 0.72, _h * 0.38), Vector2(m * 0.76, _h * 0.48), Vector2(m * 0.44, _h * 0.62), Vector2(m * 0.52, _h * 0.72), Vector2(m * 0.36, _h * 0.83)], 12, white)
			turned(m, z, [Vector2(m * 0.62, _h * 0.82), Vector2(m * 0.62, _h * 0.84), Vector2(m * 0.40, _h * 0.84), Vector2(m * 0.40, _h), Vector2(0.0, _h)], 11, INK)
			turned(m, z, [Vector2(m * 0.50, _h * 0.59), Vector2(m * 0.54, _h * 0.62), Vector2(m * 0.48, _h * 0.65)], 11, red)
			bar([Vector3(m, _h * 0.72, z + m * 0.46), Vector3(m, _h * 0.71, z + m * 0.84)], 0.018, BEAK, 5)
		"pumpkin":
			for q in 7:
				var a := TAU * q / 7.0
				turned(m + cos(a) * m * 0.34, z + sin(a) * m * 0.34, [Vector2(m * 0.30, 0.02), Vector2(m * 0.60, _h * 0.30), Vector2(m * 0.56, _h * 0.62), Vector2(m * 0.12, _h * 0.88)], 8, BEAK)
			bar([Vector3(m, _h * 0.80, z), Vector3(m + 0.03, _h, z)], 0.035, _tone(Color(0.30, 0.42, 0.18), K.PLASTIC), 6)
			for e: float in [-1.0, 1.0]:
				_flat_shape(PackedVector2Array([Vector2(m + e * 0.05, _h * 0.52), Vector2(m + e * 0.17, _h * 0.52), Vector2(m + e * 0.11, _h * 0.70)]), z + m * 0.92, INK)
			_flat_shape(PackedVector2Array([Vector2(m - 0.17, _h * 0.38), Vector2(m - 0.08, _h * 0.22), Vector2(m + 0.08, _h * 0.22), Vector2(m + 0.17, _h * 0.38), Vector2(m, _h * 0.31)]), z + m * 0.93, INK)
			return
	detail(true)
	for e: float in [-1.0, 1.0]:
		soft(m + e * m * 0.20 - 0.013, m + e * m * 0.20 + 0.013, _h * 0.735, _h * 0.765, z + m * 0.42, z + m * 0.52, 0.01, INK)
	detail(false)


func _su_tree() -> void:
	var c := Color(0.12, 0.32, 0.18, K.WICKER / 255.0)
	var m := _w * 0.5
	rod(Vector3(m, 0.0, m), Vector3(m, _h, m), 0.03, OAKEN, 6)
	for q in 5:
		var r := m * (1.0 - q * 0.18)
		var y := _h * (0.12 + q * 0.165)
		turned(m, m, [Vector2(r, y), Vector2(r * 0.45, y + _h * 0.14), Vector2(0.05, y + _h * 0.25)], 10, c.lightened(q * 0.03))
	detail(true)
	for q in 26:
		var t := rng.randf()
		var a := rng.randf() * TAU
		var r := m * (1.0 - t * 0.80) * 0.92
		var y := _h * (0.15 + t * 0.70)
		soft(m + cos(a) * r - 0.03, m + cos(a) * r + 0.03, y - 0.03, y + 0.03, m + sin(a) * r - 0.03, m + sin(a) * r + 0.03, 0.028, _tone(St.pick(rng, BRIGHT), K.ENAMEL))
	for q in 5:
		var a := TAU * q / 5.0 + PI * 0.5
		bar([Vector3(m, _h + 0.02, m), Vector3(m + cos(a) * 0.11, _h + 0.02 + sin(a) * 0.11, m)], 0.018, REAL_GOLD, 4)
	detail(false)


func _su_horse() -> void:
	var m := _w * 0.5
	var c := Color(0.86, 0.80, 0.70, K.ENAMEL / 255.0)
	for x: float in [0.05, _w - 0.05]:
		var pts := []
		for q in 9:
			var t := q / 8.0
			pts.append(Vector3(x, 0.02 + pow(absf(t - 0.5) * 2.0, 2.0) * 0.12, _dp * t))
		bar(pts, 0.018, REDDISH, 5)
		for z: float in [0.30, 0.70]:
			rod(Vector3(x, 0.04, _dp * z), Vector3(m + (x - m) * 0.5, _h * 0.48, _dp * lerpf(z, 0.5, 0.3)), 0.028, c, 6)
	soft(m - 0.10, m + 0.10, _h * 0.42, _h * 0.66, _dp * 0.20, _dp * 0.76, 0.08, c)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(m, _h * 0.52, _dp * 0.68)), func(): soft(-0.065, 0.065, 0.0, _h * 0.44, -0.08, 0.08, 0.05, c))
	soft(m - 0.055, m + 0.055, _h * 0.80, _h * 0.96, _dp * 0.80, _dp, 0.04, c)
	soft(m - 0.09, m + 0.09, _h * 0.64, _h * 0.69, _dp * 0.34, _dp * 0.60, 0.02, REDDISH)
	bar([Vector3(m, _h * 0.98, _dp * 0.80), Vector3(m, _h * 0.84, _dp * 0.70), Vector3(m, _h * 0.66, _dp * 0.62)], 0.030, _tone(Color(0.24, 0.16, 0.11), K.KNIT), 5)
	bar([Vector3(m, _h * 0.60, _dp * 0.22), Vector3(m, _h * 0.50, _dp * 0.08), Vector3(m, _h * 0.32, _dp * 0.05)], 0.026, _tone(Color(0.24, 0.16, 0.11), K.KNIT), 5)
	rod(Vector3(m - 0.14, _h * 0.84, _dp * 0.78), Vector3(m + 0.14, _h * 0.84, _dp * 0.78), 0.012, OAKEN, 5)


## On its side against the wall, its inside to the room.
func _su_canoe() -> void:
	var c := _tone([Color(0.62, 0.14, 0.12), Color(0.16, 0.36, 0.24), Color(0.20, 0.32, 0.50)][rng.randi() % 3], K.ENAMEL)
	var n := 12
	for q in n:
		var t0 := float(q) / n
		var t1 := float(q + 1) / n
		var f := func(t: float) -> float: return pow(maxf(sin(PI * clampf(t, 0.0, 1.0)), 0.0), 0.55)
		var a: float = f.call(t0)
		var b: float = f.call(t1)
		var x0 := _w * t0
		var x1 := _w * t1
		# Three strips round the hull, seen from both sides.
		var ring := func(x: float, k: float) -> Array: return [Vector3(x, _h * (0.5 - 0.46 * k), _dp - 0.02), Vector3(x, _h * (0.5 - 0.34 * k), _dp - 0.02 - (_dp - 0.06) * k), Vector3(x, _h * (0.5 + 0.34 * k), _dp - 0.02 - (_dp - 0.06) * k), Vector3(x, _h * (0.5 + 0.46 * k), _dp - 0.02)]
		var p: Array = ring.call(x0, a)
		var o: Array = ring.call(x1, b)
		for k in 3:
			var nn: Vector3 = [Vector3(0, -0.96, -0.28), Vector3(0, 0, -1), Vector3(0, 0.96, -0.28)][k]
			quad(p[k], o[k], o[k + 1], p[k + 1], nn, c, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 0.3), Vector2(x0, 0.3))
			quad(p[k], o[k], o[k + 1], p[k + 1], -nn, OAKEN, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 0.3), Vector2(x0, 0.3))
		rod(p[3], o[3], 0.016, OAKEN, 5)
		rod(p[0], o[0], 0.016, OAKEN, 5)
	for t: float in [0.24, 0.70]:
		var k := pow(sin(PI * t), 0.55)
		box(_w * t - 0.10, _w * t + 0.10, _h * (0.5 - 0.42 * k), _h * (0.5 + 0.42 * k), _dp - 0.12, _dp - 0.095, OAKEN, ALL)


# ------------------------------------------------------------------ somebody lives here

func _su_nest() -> void:
	var c := _tone([Color(0.22, 0.34, 0.26), Color(0.26, 0.28, 0.46), Color(0.52, 0.20, 0.16)][rng.randi() % 3], K.QUILT)
	soft(0, _w, 0, 0.05, 0, _dp, 0.02, _tone(Color(0.36, 0.48, 0.60), K.PLASTIC))
	soft(0.06, _w - 0.06, 0.04, _h * 0.80, 0.34, _dp - 0.04, 0.07, c)
	soft(0.14, _w - 0.14, 0.05, _h, 0.05, 0.36, 0.06, LINEN)
	soft(_w * 0.42, _w - 0.03, _h * 0.72, _h * 0.90, 0.36, 0.82, 0.03, c.lightened(0.25))


func _su_hotplate() -> void:
	soft(0, _w * 0.48, 0, _h * 0.5, 0, _dp, 0.01, BOARDS_OLD)
	soft(_w * 0.52, _w, 0, _h * 0.5, 0, _dp, 0.01, BOARDS_OLD)
	box(0, _w, _h * 0.5, _h * 0.5 + 0.03, 0, _dp, BOARDS_OLD.lightened(0.1))
	var y := _h * 0.5 + 0.03
	soft(0.04, 0.38, y, y + 0.08, 0.08, 0.36, 0.01, STEEL)
	turned(0.21, 0.22, [Vector2(0.09, y + 0.08), Vector2(0.09, y + 0.095), Vector2(0.0, y + 0.096)], 10, REDDISH)
	thing("pot")
	turned(0.21, 0.22, [Vector2(0.085, y + 0.10), Vector2(0.095, y + 0.22), Vector2(0.088, y + 0.22), Vector2(0.080, y + 0.12), Vector2(0.0, y + 0.12)], 10, STEEL)
	done()
	thing("mug")
	turned(0.50, 0.30, [Vector2(0.035, y), Vector2(0.04, y + 0.10), Vector2(0.034, y + 0.10), Vector2(0.03, y + 0.02), Vector2(0.0, y + 0.02)], 8, WHITE)
	done()
	for q in 3:
		thing("canned_beans")
		turned(_w - 0.10 - q * 0.10, 0.14, [Vector2(0.036, y), Vector2(0.036, y + 0.11), Vector2(0.0, y + 0.11)], 8, _tone([Color(0.72, 0.16, 0.12), Color(0.18, 0.42, 0.22)][q % 2], K.PAINT))
		done()
	holds("su_prep", rng.randi_range(2, 6))


func _su_lights() -> void:
	var pts := []
	var n := 14
	for q in n + 1:
		var t := float(q) / n
		pts.append(Vector3(_w * t, _h - 0.10 - 0.14 * sin(PI * fposmod(t * 3.0, 1.0)), 0.015))
	bar(pts, 0.004, _tone(Color(0.12, 0.28, 0.16), K.PLASTIC), 4)
	for q in range(1, n):
		var p: Vector3 = pts[q]
		var c := St.pick(rng, [WARM, Color(1.0, 0.36, 0.28, K.AM_LAMP / 255.0), Color(0.40, 0.90, 0.50, K.AM_LAMP / 255.0), Color(0.46, 0.62, 1.0, K.AM_LAMP / 255.0)]) as Color
		soft(p.x - 0.014, p.x + 0.014, p.y - 0.055, p.y - 0.008, 0.002, 0.030, 0.012, c)


func _su_sign() -> void:
	var lines: Array = St.pick(rng, _d.say)
	var home_made: bool = _d.g[0] in ["su_doomsign", "su_homesign"]
	soft(0, _w, 0, _h, 0, _dp, 0.004, BOARDS_OLD.lightened(0.15) if home_made else _team(K.ENAMEL))
	var ink := INK if home_made else _tone(Color.WHITE if _team().get_luminance() < 0.55 else Color(0.12, 0.12, 0.14), K.PAINT)
	var n := lines.size()
	var high := (_h - 0.05) / n
	for q in n:
		_word(lines[q], _w * 0.5 + (rng.randf_range(-0.02, 0.02) if home_made else 0.0), _h - 0.025 - (q + 0.82) * high, high * 0.62, _dp + 0.002, ink, _w - 0.08)


# ------------------------------------------------------------------ the store and the office

func _su_counter() -> void:
	var c := _team(K.STEEL)
	box(0, _w, 0.08, _h - 0.05, 0.10, _dp - 0.06, WHITE, ALL & ~TOP)
	box(0.02, _w - 0.02, 0.0, 0.08, 0.14, _dp - 0.10, BLACK, SIDES)
	box(-0.005, _w + 0.005, 0.62, _h - 0.10, _dp - 0.06, _dp - 0.045, c, ALL)
	soft(-0.03, _w + 0.03, _h - 0.05, _h, 0.02, _dp, 0.01, _tone(Color(0.30, 0.31, 0.33), K.FORMICA))
	detail(true)
	_word("U-HOWL" if _l.get("howl", false) else "PAY HERE", _w * 0.5, 0.70, 0.17, _dp - 0.043, WHITE, _w * 0.7)
	_word("WE HOWL. YOU HAUL." if _l.get("howl", false) else "CASH, CARD OR BOAT", _w * 0.5, 0.40, 0.08, _dp - 0.058, INK, _w * 0.8)
	detail(false)
	for q in maxi(1, int(_w / 1.6)):
		var x := 0.45 + q * 1.5
		thing("monitor")
		soft(x - 0.22, x + 0.22, _h + 0.10, _h + 0.38, 0.24, 0.27, 0.01, BLACK)
		rod(Vector3(x, _h, 0.27), Vector3(x, _h + 0.12, 0.27), 0.02, BLACK, 6)
		soft(x - 0.10, x + 0.10, _h, _h + 0.012, 0.18, 0.36, 0.005, BLACK)
		done()
		detail(true)
		soft(x - 0.20, x + 0.20, _h, _h + 0.02, 0.05, 0.18, 0.006, GREY)
		detail(false)
	thing("pen_cup")
	turned(_w - 0.18, _dp - 0.16, [Vector2(0.035, _h), Vector2(0.04, _h + 0.10)], 8, _team(K.PLASTIC))
	for q in 3:
		rod(Vector3(_w - 0.18, _h + 0.03, _dp - 0.16), Vector3(_w - 0.20 + q * 0.03, _h + 0.17, _dp - 0.17), 0.004, INK, 4)
	done()
	# A bell.
	turned(_w - 0.38, _dp - 0.14, [Vector2(0.045, _h), Vector2(0.045, _h + 0.01), Vector2(0.038, _h + 0.03), Vector2(0.0, _h + 0.05)], 9, St.CHROME)


## Boxes one could buy, folded and as a tower.
func _su_boxwall() -> void:
	var steel := _tone(Color(0.86, 0.86, 0.84), K.STEEL)
	box(0, _w, 0, 0.10, 0, _dp, steel, ALL & ~BOTTOM)
	box(0, _w, 0, _h, 0, 0.02, steel)
	var names := [["SMALL", "$1.29"], ["MEDIUM", "$2.19"], ["LARGE", "$3.29"], ["CASKET", "ASK"]]
	for q in 4:
		var x0 := _w * q / 4.0 + 0.03
		var x1 := _w * (q + 1) / 4.0 - 0.03
		var h := 0.40 + q * 0.12
		var y := 0.10
		box(x0 - 0.03, x0 - 0.018, 0.10, _h, 0.0, _dp - 0.10, steel, ALL)
		for k in 9:
			var z := 0.05 + k * 0.045
			if z > _dp - 0.14:
				break
			thing("flat_pack")
			box(x0, x1, y, y + h * 1.3, z, z + 0.030, CARD.lightened(0.02 * (k % 2)), ALL & ~BOTTOM)
			done()
		_box_of(x0, x1, _h - 0.42, _h - 0.42 + 0.20 + q * 0.06, 0.04, _dp - 0.12, "", true)
		detail(true)
		box(x0 - 0.03, x1 + 0.03, _h - 0.52, _h - 0.42, 0.02, _dp - 0.08, HOWL_ORANGE, ALL)
		_word(names[q][0], (x0 + x1) * 0.5, _h - 0.495, 0.05, _dp - 0.076, WHITE, 0.4)
		_word(names[q][1], (x0 + x1) * 0.5, 0.025, 0.055, _dp + 0.003, INK, 0.4)
		detail(false)
	holds("wares", 8)


func _su_dollies() -> void:
	var n := maxi(2, int(_w / 0.5))
	for q in n:
		var x := _w * (q + 0.5) / n
		var c := HOWL_ORANGE if q % 2 == 0 else _tone(Color(0.62, 0.64, 0.65), K.STEEL)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(x, 0.0, 0.16)), func():
			for e: float in [-1.0, 1.0]:
				bar([Vector3(e * 0.17, 0.05, 0.0), Vector3(e * 0.17, _h - 0.12, 0.0), Vector3(e * 0.10, _h, -0.05)], 0.016, c, 6)
				inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(e * 0.21, 0.12, -0.05)), func(): turned(0, 0, [Vector2(0.0, -0.025), Vector2(0.11, -0.025), Vector2(0.11, 0.025), Vector2(0.0, 0.025)], 10, RUBBER))
			for y: float in [0.25, 0.55, 0.85, 1.10]:
				rod(Vector3(-0.17, y, 0.0), Vector3(0.17, y, 0.0), 0.012, c, 5)
			box(-0.20, 0.20, 0.02, 0.035, 0.0, 0.24, c, ALL))


## Hitches, balls and chains on hooks. Nobody knows which one fits.
func _su_hitches() -> void:
	soft(0, _w, 0, _h, 0, 0.03, 0.006, _tone(Color(0.86, 0.85, 0.82), K.PERFORATED))
	detail(true)
	var cols := int(_w / 0.30)
	var rows := int((_h - 0.24) / 0.30)
	for r in rows:
		for q in cols:
			var x := _w * (q + 0.5) / cols
			var y := _h - 0.38 - r * 0.30
			match (q + r * 3) % 3:
				0:
					rod(Vector3(x, y, 0.09), Vector3(x, y + 0.08, 0.09), 0.018, St.CHROME, 7)
					turned(x, 0.09, [Vector2(0.0, y + 0.07), Vector2(0.032, y + 0.09), Vector2(0.036, y + 0.115), Vector2(0.022, y + 0.145), Vector2(0.0, y + 0.15)], 9, St.CHROME)
					box(x - 0.03, x + 0.03, y - 0.05, y, 0.03, 0.13, GUNMETAL, ALL)
				1:
					box(x - 0.025, x + 0.025, y - 0.06, y + 0.14, 0.03, 0.08, GUNMETAL, ALL)
					box(x - 0.025, x + 0.025, y - 0.06, y - 0.01, 0.03, 0.16, GUNMETAL, ALL)
				2:
					for k in 5:
						rod(Vector3(x - 0.04 + k * 0.02, y + 0.13 - absf(k - 2) * -0.01 - 0.03 * k, 0.05), Vector3(x - 0.02 + k * 0.02, y + 0.10 - 0.03 * k, 0.05), 0.010, St.CHROME, 4)
			box(x - 0.05, x + 0.05, y - 0.115, y - 0.075, 0.03, 0.034, PAPER, FRONT)
	_word("NICE BALLS", _w * 0.5, _h - 0.16, 0.10, 0.034, HOWL_ORANGE, _w * 0.8)
	detail(false)


func _su_moon() -> void:
	soft(0, _w, 0, _h, 0, 0.03, 0.006, _tone(Color(0.10, 0.12, 0.24), K.PAINT))
	var r := minf(_w, _h) * 0.40
	_disc(_w * 0.5, _h * 0.54, r, 0.032, Color(0.97, 0.94, 0.80, K.PAINT / 255.0), 24)
	var pts := PackedVector2Array()
	for q in range(0, StorageExterior.WOLF.size(), 2):
		pts.append(Vector2(_w * 0.5 + (StorageExterior.WOLF[q] - 0.48) * r * 1.6, _h * 0.10 + StorageExterior.WOLF[q + 1] * r * 1.7))
	_flat_shape(pts, 0.036, INK)
	detail(true)
	_word(["AWOOOO", "HOWL MUCH?", "NIGHT MOVES"][rng.randi() % 3], _w * 0.5, 0.03, _h * 0.07, 0.038, HOWL_ORANGE, _w * 0.8)
	detail(false)


func _su_locks() -> void:
	soft(0, _w, 0, _h, 0, 0.02, 0.006, _tone(Color(0.86, 0.85, 0.82), K.PERFORATED))
	detail(true)
	var cols := int(_w / 0.13)
	var rows := int((_h - 0.18) / 0.17)
	for r in rows:
		for q in cols:
			if rng.randf() < 0.2:
				continue
			var x := _w * (q + 0.5) / cols
			var y := _h - 0.31 - r * 0.17
			thing("padlock")
			box(x - 0.045, x + 0.045, y - 0.02, y + 0.13, 0.03, 0.034, PAPER, ALL)
			soft(x - 0.028, x + 0.028, y, y + 0.05, 0.034, 0.056, 0.006, BRASS if (q + r) % 3 else STEEL)
			bar([Vector3(x - 0.018, y + 0.05, 0.045), Vector3(x - 0.014, y + 0.085, 0.045), Vector3(x + 0.014, y + 0.085, 0.045), Vector3(x + 0.018, y + 0.05, 0.045)], 0.005, St.CHROME, 5)
			done()
	_word("LOCK IT UP", _w * 0.5, _h - 0.12, 0.075, 0.024, _team(K.PAINT), _w * 0.85)
	detail(false)
	holds("su_locks", rng.randi_range(2, 5))


## Rows of little squares; some are crossed out.
func _su_plan() -> void:
	soft(0, _w, 0, _h, 0, 0.02, 0.006, PAPER)
	detail(true)
	var rows := 4
	for r in rows:
		var n := 14
		var y := 0.07 + r * (_h - 0.24) / rows
		var h := (_h - 0.24) / rows * 0.62
		for q in n:
			var x := 0.05 + (_w - 0.10) * q / n
			box(x, x + (_w - 0.10) / n - 0.006, y, y + h, 0.02, 0.022, [_team(K.PAINT), _team(K.PAINT), GREY, REDDISH][rng.randi() % 4], FRONT)
	_word("YOU ARE HERE", _w * 0.5, _h - 0.11, 0.06, 0.024, INK, _w * 0.8)
	detail(false)


func _su_cart() -> void:
	var c := _team(K.STEEL)
	box(0, _w, 0.17, 0.22, 0, _dp, c, ALL)
	box(0.02, _w - 0.02, 0.22, 0.226, 0.02, _dp - 0.02, _tone(Color(0.30, 0.31, 0.32), K.CORDUROY), TOP)
	for e: float in [0.04, _w - 0.04]:
		bar([Vector3(e, 0.2, 0.02), Vector3(e, _h, 0.02)], 0.018, STEEL, 6)
	rod(Vector3(0.04, _h, 0.02), Vector3(_w - 0.04, _h, 0.02), 0.018, STEEL, 6)
	rod(Vector3(0.04, _h * 0.6, 0.02), Vector3(_w - 0.04, _h * 0.6, 0.02), 0.012, STEEL, 5)
	for x: float in [0.09, _w - 0.09]:
		for z: float in [0.12, _dp - 0.12]:
			box(x - 0.025, x + 0.025, 0.0, 0.16, z - 0.075, z + 0.075, RUBBER, ALL)
	detail(true)
	box(_w * 0.25, _w * 0.75, _h * 0.68, _h * 0.88, 0.02, 0.026, PAPER, ALL)
	_word("BRING BACK", _w * 0.5, _h * 0.75, 0.05, 0.028, INK, _w * 0.46)
	detail(false)
