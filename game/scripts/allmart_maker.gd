class_name AllMartMaker
extends McFatMaker
## Builds the designs of FurnitureAllMart. Knows everything McFatMaker does. With `far` set the shelves
## come out as flat pictures of themselves: that is how the aisles look from the other end of the store.

const AM_BLUE := Color(0.08, 0.32, 0.64, K.ENAMEL / 255.0)
const AM_NAVY := Color(0.05, 0.16, 0.36, K.ENAMEL / 255.0)
const AM_SUN := Color(0.96, 0.70, 0.13, K.ENAMEL / 255.0)
const RACK_WHITE := Color(0.84, 0.84, 0.82, K.ENAMEL / 255.0)
const PEG := Color(0.78, 0.77, 0.73, K.PERFORATED / 255.0)
const DEEP := Color(0.17, 0.18, 0.20, K.PLASTIC / 255.0)
const CASE_WHITE := Color(0.88, 0.89, 0.89, K.ENAMEL / 255.0)
const RACK_ORANGE := Color(0.86, 0.36, 0.09, K.STEEL / 255.0)
const RACK_BLUE := Color(0.12, 0.26, 0.48, K.STEEL / 255.0)
const WOOD := Color(0.72, 0.56, 0.36, K.PINE / 255.0)
const DARK_WOOD := Color(0.40, 0.27, 0.18, K.OAK / 255.0)
const WIRE := Color(0.72, 0.73, 0.74, K.MESH / 255.0)
const FRUIT := [K.P_APPLES, K.P_ORANGES, K.P_LEMONS, K.P_POTATOES, K.P_GREENS, K.P_BANANAS, K.P_TOMATOES, K.P_CARROTS, K.P_PEPPERS, K.P_CUCUMBERS, K.P_CORN, K.P_SQUASH, K.P_ROOTS,
	K.P_PEARS, K.P_PEACHES, K.P_BERRIES, K.P_GRAPES, K.P_MELONS]
const DEALS := [K.AM_DEAL_A, K.AM_DEAL_B, K.AM_DEAL_C, K.AM_DEAL_D]
const COLOURS := [Color(0.80, 0.16, 0.14), Color(0.14, 0.36, 0.72), Color(0.92, 0.68, 0.14), Color(0.20, 0.52, 0.28), Color(0.12, 0.13, 0.15), Color(0.86, 0.42, 0.12)]

var far := false


# From afar round things have fewer sides.

func turned(x: float, z: float, profile: Array, sides: int, col: Color, sx := 1.0, sz := 1.0, square := 2.0) -> void:
	super(x, z, profile, mini(sides, 6) if far else sides, col, sx, sz, square)


func rod(a: Vector3, b: Vector3, r: float, col: Color, sides := 6) -> void:
	super(a, b, r, col, 3 if far else sides)


func _ball(p: Vector3, r: float, c: Color) -> void:
	if far:
		soft(p.x - r, p.x + r, p.y - r, p.y + r, p.z - r, p.z + r, r * 0.6, c)
	else:
		super(p, r, c)


# ------------------------------------------------------------------ signs and goods

## An upright quad with its own piece of a texture: u0..u1, v0..v1 in the texture's meters (1 = a whole print).
func patch(x0: float, x1: float, y0: float, y1: float, z: float, col: Color, u0: float, u1: float, v0: float, v1: float) -> void:
	var s := shift
	shift = Vector2.ZERO
	quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3.BACK, col, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	shift = s


## One of the four lines of a sign texture, four times as wide as high.
func strip(x0: float, x1: float, y0: float, y1: float, z: float, skin: int, row: int) -> void:
	patch(x0, x1, y0, y1, z, print_of(skin), 0.0, 1.0, 1.0 - (row + 1) * 0.25, 1.0 - row * 0.25)


## A number on a blue ground.
func digit(n: int, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var text := str(n)
	var w := (x1 - x0) / text.length()
	for k in text.length():
		var d := int(text[k])
		var squeeze := 0.06 if text.length() > 1 else 0.0
		patch(x0 + k * w, x0 + (k + 1) * w, y0, y1, z, print_of(K.AM_DIGITS), d % 4 * 0.25 + squeeze, (d % 4 + 1) * 0.25 - squeeze, 1.0 - (d / 4 + 1) * 0.25, 1.0 - (d / 4) * 0.25)


## The name, five times as wide as high.
func store_sign(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var c := (x0 + x1) * 0.5
	print_front(x0, c, y0, y1, z, print_of(K.AM_NAME_A))
	print_front(c, x1, y0, y1, z, print_of(K.AM_NAME_B))


## A row of goods standing on a shelf.
func row_of(x0: float, x1: float, y0: float, y1: float, z: float, skin: int) -> void:
	var u := rng.randf() * 1.2
	var since := _b.v.size()
	patch(x0, x1, y0, y1, z, print_of(skin), u, u + (x1 - x0), 0.0, 0.30)
	var kind := ItemKinds.of_skin(skin)
	goods(kind, since, x0, x1, ItemKinds.count(kind, x1 - x0))


## A heap seen from the front and above, higher at the back.
func heap(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, skin: int) -> void:
	var u := rng.randf()
	var col := print_of(skin)
	var since := _b.v.size()
	quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(0, z1 - z0, y1 - y0).normalized(), col,
		Vector2(u, 0), Vector2(u + x1 - x0, 0), Vector2(u + x1 - x0, z1 - z0), Vector2(u, z1 - z0))
	var kind := ItemKinds.of_skin(skin)
	goods(kind, since, x0, x1, ItemKinds.count(kind, x1 - x0, z1 - z0))


func _goods_list(other: Array) -> Array:
	var g: Array = _l.get("goods", [])
	return g if not g.is_empty() else other


## Goods on a shelf at height y with `room` over it, in two or three lots, some further forward than others.
func _fill_shelf(x0: float, x1: float, y: float, room: float, z0: float, z1: float, skins: Array, gaps := 0.07) -> void:
	if far:
		row_of(x0, x1, y, y + room, z1 - 0.05, skins[rng.randi() % skins.size()])
		return
	var n := clampi(roundi((x1 - x0) / 0.95), 1, 4)
	var x := x0
	for k in n:
		var w := (x1 - x) if k == n - 1 else (x1 - x0) / n * rng.randf_range(0.8, 1.2)
		var skin: int = skins[mini(k * skins.size() / n, skins.size() - 1)] if rng.randf() < 0.8 else skins[rng.randi() % skins.size()]
		if rng.randf() >= gaps:
			var z := z1 - rng.randf_range(0.02, 0.11)
			row_of(x + 0.005, x + w - 0.005, y, y + room, z, skin)
			detail(true)
			var since := _b.v.size()
			for s: float in [x + 0.005, x + w - 0.005]:
				side(s, y, y + room, z0, z, DEEP, s > x + 0.1)
			goods("", since, x + 0.005, x + w - 0.005, 0, 1.0, true)
			detail(false)
		x += w


## A board with price tags along its edge.
func _ledge(x0: float, x1: float, y: float, z0: float, z1: float, c := RACK_WHITE) -> void:
	if not far:
		flat(x0, x1, z0, z1, y, c)
		flat(x0, x1, z0, z1, y - 0.035, c.darkened(0.2), false)
	patch(x0, x1, y - 0.045, y + 0.012, z1, print_of(K.AM_PRICE), 0.0, x1 - x0, 0.0, 0.05)


func _deal(x: float, y: float, z: float, size := 0.30) -> void:
	print_front(x - size * 0.5, x + size * 0.5, y, y + size, z, print_of(DEALS[rng.randi() % DEALS.size()]))


# ------------------------------------------------------------------ shelves

func _am_shelf() -> void:
	var goods := _goods_list([K.G_CEREAL, K.G_CANS])
	var ends: int = _l.get("ends", 3)
	var step: float = _opt("step", 0.0)
	var room := _h - 0.18
	if step == 0.0:
		step = room / maxi(2, roundi(room / (0.36 if not goods[0] in [K.G_PETS, K.G_PAPER, K.G_KITCHEN, K.G_BABY] else 0.46)))
	box(0, _w, 0, 0.14, 0, _dp - 0.02, DEEP, FRONT)
	if not far:
		front(0, _w, 0.14, _h, 0.03, PEG)
	var n := int(room / step + 0.01)
	for k in n:
		var y := 0.18 + k * step
		# The lowest shelf is the deepest.
		var z := _dp if k == 0 else _dp - 0.05 - 0.02 * k / n
		_ledge(0, _w, y, 0.03, z)
		_fill_shelf(0.01, _w - 0.01, y + 0.012, step - 0.055, 0.03, z - 0.01, goods)
	flat(0, _w, 0, _dp - 0.10 if far else 0.05, _h, RACK_WHITE)
	for e: int in [1, 2]:
		if ends & e:
			var x := 0.0 if e == 1 else _w
			side(x, 0.0, _h, 0.0, _dp, RACK_WHITE, e == 2)
			if not far:
				side(x, 0.0, _h, 0.0, _dp, RACK_WHITE, e == 1)
	if not far and rng.randf() < 0.18:
		_deal(rng.randf_range(0.3, _w - 0.3), 0.18 + step * rng.randi_range(1, n - 1) - 0.12, _dp + 0.012, 0.22)


## Blister packs on hooks.
func _am_peg() -> void:
	var goods := _goods_list([K.G_TOOLS, K.G_GADGETS])
	var ends: int = _l.get("ends", 3)
	box(0, _w, 0, 0.16, 0, _dp - 0.02, DEEP, FRONT)
	_ledge(0, _w, 0.18, 0.03, _dp)
	_fill_shelf(0.01, _w - 0.01, 0.192, 0.30, 0.03, _dp - 0.01, goods)
	if not far:
		front(0, _w, 0.16, _h, 0.03, PEG)
	var y := 0.60
	while y + 0.32 < _h:
		var x := 0.02
		while x < _w - 0.2:
			var w := minf(rng.randf_range(0.5, 0.9), _w - 0.02 - x)
			if far:
				w = _w - 0.04
			if far or rng.randf() > 0.08:
				var z := _dp - 0.16 - rng.randf() * 0.06
				row_of(x, x + w - 0.02, y, y + 0.30, z, goods[rng.randi() % goods.size()])
				detail(true)
				var h := x + 0.08
				while h < x + w - 0.05:
					rod(Vector3(h, y + 0.29, 0.03), Vector3(h, y + 0.31, z + 0.03), 0.004, St.CHROME, 4)
					h += 0.17
				detail(false)
			x += w
		y += 0.34
	flat(0, _w, 0, 0.05 if not far else _dp - 0.16, _h, RACK_WHITE)
	for e: int in [1, 2]:
		if ends & e:
			for right: bool in [false, true]:
				side(0.0 if e == 1 else _w, 0.0, _h, 0.0, _dp - 0.1, RACK_WHITE, right)


func _am_endcap() -> void:
	var goods := _goods_list([K.G_SODA])
	var skin: int = goods[rng.randi() % goods.size()]
	box(0, _w, 0, _h, 0, 0.05, RACK_WHITE)
	for x: float in [0.0, _w]:
		side(x, 0.0, _h - 0.30, 0.0, _dp - 0.04, AM_BLUE, x > 0.0)
		side(x, 0.0, _h - 0.30, 0.0, _dp - 0.04, AM_BLUE, x == 0.0)
	box(0.0, _w, 0.0, 0.14, 0.0, _dp - 0.03, AM_NAVY, FRONT)
	var n := maxi(2, roundi((_h - 0.55) / 0.37))
	var step := (_h - 0.50) / n
	for k in n:
		_ledge(0, _w, 0.17 + k * step, 0.05, _dp - 0.02 * k)
		_fill_shelf(0.01, _w - 0.01, 0.182 + k * step, step - 0.05, 0.05, _dp - 0.02 * k - 0.01, [skin], 0.03)
	# A sign on top.
	box(0, _w, _h - 0.30, _h, 0.05, 0.10, AM_SUN)
	patch(_w * 0.5 - 0.15, _w * 0.5 + 0.15, _h - 0.30, _h, 0.102, print_of(DEALS[rng.randi() % DEALS.size()]), 0, 1, 0, 1)


func _am_lampshelf() -> void:
	for y: float in [0.12, 0.78]:
		box(0, _w, y - 0.04, y, 0, _dp, DARK_WOOD)
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0, 0.8, 0, _dp, DARK_WOOD, SIDES)
	_fill_shelf(0.05, _w - 0.05, 0.12, 0.55, 0.0, _dp - 0.05, [K.G_KITCHEN])
	for k in 4:
		var x := _w * (k + 0.5) / 4.0
		var c := Color(COLOURS[rng.randi() % COLOURS.size()], K.ENAMEL / 255.0)
		var h := rng.randf_range(0.18, 0.30)
		thing("table_lamp")
		turned(x, _dp * 0.5, [Vector2(0.07, 0.78), Vector2(0.03, 0.80), Vector2(0.06, 0.78 + h * 0.5), Vector2(0.015, 0.78 + h)], 8, c)
		turned(x, _dp * 0.5, [Vector2(0.15, 0.80 + h), Vector2(0.09, 1.02 + h)], 10, Color(0.95, 0.90, 0.76, K.AM_LAMP / 255.0) if k % 2 == 0 else Color(0.90, 0.86, 0.76, K.CLOTH / 255.0))
		done()


func _am_bedding() -> void:
	box(0, _w, 0, 0.12, 0, _dp - 0.03, DEEP, FRONT)
	box(0, _w, 0, _h, 0, 0.03, RACK_WHITE)
	var n := 4
	var cols := 4
	for k in n + 1:
		_ledge(0, _w, 0.13 + k * (_h - 0.15) / n, 0.0, _dp)
	for k in cols + 1:
		box(maxf(0.0, _w * k / cols - 0.01), minf(_w, _w * k / cols + 0.01), 0.12, _h, 0.0, _dp - 0.01, RACK_WHITE, LEFT | RIGHT | FRONT)
	if far:
		for k in n:
			var y := 0.14 + k * (_h - 0.15) / n
			var c := Color(COLOURS[rng.randi() % COLOURS.size()].lerp(Color(0.8, 0.8, 0.78), rng.randf_range(0.2, 0.8)), K.QUILT / 255.0)
			front(0.03, _w - 0.03, y, y + (_h - 0.15) / n * 0.86, _dp - 0.05, c)
		return
	for k in n:
		for q in cols:
			if rng.randf() < 0.07:
				continue
			var x := _w * q / cols
			var y := 0.14 + k * (_h - 0.15) / n
			var c := Color(COLOURS[rng.randi() % COLOURS.size()].lerp(Color(0.8, 0.8, 0.78), rng.randf_range(0.2, 0.8)), (K.QUILT if rng.randf() < 0.5 else K.CLOTH) / 255.0)
			for j in 2:
				var h := (_h - 0.15) / n * 0.86 / 2.0
				thing("comforter")
				soft(x + 0.03, x + _w / cols - 0.03, y + j * h, y + (j + 1) * h - 0.005, 0.04, _dp - 0.05, 0.05, c)
				done()


# ------------------------------------------------------------------ cold

func _am_opencooler() -> void:
	var goods := _goods_list([K.G_DAIRY])
	box(0, _w, 0, 0.42, 0, _dp, CASE_WHITE, FRONT | LEFT | RIGHT)
	box(0, _w, 0.06, 0.14, _dp, _dp + 0.01, AM_BLUE, FRONT)
	box(0, _w, 0, _h, 0, 0.08, CASE_WHITE)
	for x: float in [0.0, _w]:
		for right: bool in [true, false]:
			quad(Vector3(x, 0, 0), Vector3(x, 0, _dp), Vector3(x, 0.42, _dp), Vector3(x, _h, 0), Vector3.RIGHT if right else Vector3.LEFT, CASE_WHITE, Vector2(0, 0), Vector2(_dp, 0), Vector2(_dp, 0.42), Vector2(0, _h))
	box(0, _w, _h - 0.20, _h, 0.0, _dp * 0.72, CASE_WHITE)
	box(0.02, _w - 0.02, _h - 0.215, _h - 0.20, _dp * 0.3, _dp * 0.68, Color(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM)
	var fruit: bool = goods[0] in FRUIT
	for k in 4:
		var y := 0.42 + k * 0.36
		var z := _dp - 0.05 - k * 0.14
		_ledge(0, _w, y, 0.08, z)
		if fruit:
			for q in 3:
				heap(_w * q / 3.0 + 0.01, _w * (q + 1) / 3.0 - 0.01, y + 0.03, y + 0.24, 0.10, z - 0.02, [K.P_GREENS, K.P_GREENS, K.P_CARROTS, K.P_ROOTS, K.P_PEPPERS, K.P_CUCUMBERS, K.P_BERRIES, K.P_GRAPES][rng.randi() % 8])
		else:
			_fill_shelf(0.01, _w - 0.01, y + 0.012, 0.30, 0.08, z - 0.01, goods + [K.G_DELI, K.G_DAIRY])


## Coolers and freezers with glass doors.
func _am_glasscase() -> void:
	var goods := _goods_list([K.G_FROZEN] if _opt("cold", false) else ([K.G_SODA] if _opt("narrow", false) else [K.G_MILK, K.G_DAIRY]))
	box(0, _w, 0, 0.16, 0, _dp - 0.02, DEEP, FRONT)
	box(0, _w, 0, _h - 0.01, 0, 0.05, CASE_WHITE, ALL & ~FRONT)
	box(0, _w, _h - 0.16, _h, 0.0, _dp, AM_BLUE if not _opt("cold", false) else CASE_WHITE)
	for x: float in [0.0, _w]:
		side(x, 0.0, _h, 0.0, _dp - 0.02, CASE_WHITE, x > 0.0)
	var n: int = 1 if _opt("narrow", false) else _l.get("doors", 3)
	var w := _w / n
	var step := (_h - 0.36) / 5.0
	for k in 5:
		var y := 0.19 + k * step
		patch(0.02, _w - 0.02, y - 0.03, y, _dp - 0.10, print_of(K.AM_PRICE), 0.0, _w, 0.0, 0.05)
		for q in n:
			if far or rng.randf() > 0.04:
				row_of(q * w + 0.04, (q + 1) * w - 0.04, y, y + step - 0.035, _dp - 0.11, goods[mini(q * goods.size() / n, goods.size() - 1)])
	if not far:
		front(0.0, _w, 0.16, _h - 0.16, _dp - 0.14, Color(0.80, 0.84, 0.86, K.ENAMEL / 255.0))
	if far:
		for q in n + 1:
			front(maxf(0.0, q * w - 0.045), minf(_w, q * w + 0.045), 0.16, _h - 0.16, _dp, DARK_STEEL)
		return
	for q in n:
		var x := q * w
		for e: Array in [[x + 0.004, x + 0.045], [x + w - 0.045, x + w - 0.004]]:
			box(e[0], e[1], 0.17, _h - 0.17, _dp - 0.03, _dp, DARK_STEEL, SIDES)
		box(x + 0.004, x + w - 0.004, 0.17, 0.21, _dp - 0.03, _dp, DARK_STEEL, FRONT | TOP)
		box(x + 0.004, x + w - 0.004, _h - 0.21, _h - 0.17, _dp - 0.03, _dp, DARK_STEEL, FRONT | BOTTOM)
		detail(true)
		var hx := x + w - 0.07 if q % 2 == 0 else x + 0.07
		bar([Vector3(hx, 0.85, _dp), Vector3(hx, 0.85, _dp + 0.035), Vector3(hx, 1.35, _dp + 0.035), Vector3(hx, 1.35, _dp)], 0.009, St.CHROME, 5)
		detail(false)


func _am_meatcase() -> void:
	var goods := _goods_list([K.G_MEAT])
	box(0, _w, 0, 0.50, 0, _dp, CASE_WHITE, FRONT | LEFT | RIGHT)
	box(0, _w, 0.42, 0.50, _dp, _dp + 0.02, STEEL, FRONT | TOP | BOTTOM)
	box(0, _w, 0, _h, 0, 0.10, CASE_WHITE)
	for x: float in [0.0, _w]:
		side(x, 0.0, 0.62, 0.0, _dp, CASE_WHITE, x > 0.0)
	# Trays on a slope, a second shelf behind.
	var meat := ItemKinds.of_skin(goods[0])
	quad(Vector3(0, 0.50, _dp - 0.02), Vector3(_w, 0.50, _dp - 0.02), Vector3(_w, 0.72, 0.11), Vector3(0, 0.72, 0.11), Vector3(0, 1, 0.25).normalized(), STEEL, Vector2.ZERO, Vector2(_w, 0), Vector2(_w, 0.8), Vector2(0, 0.8))
	for q in 4:
		var x0 := _w * q / 4.0 + 0.01
		var u := rng.randf()
		if not still(meat, 1000 + q):
			continue
		quad(Vector3(x0, 0.52, _dp - 0.03), Vector3(x0 + _w / 4.0 - 0.02, 0.52, _dp - 0.03), Vector3(x0 + _w / 4.0 - 0.02, 0.74, 0.12), Vector3(x0, 0.74, 0.12), Vector3(0, 1, 0.25).normalized(), print_of(goods[0]),
			Vector2(u, 0), Vector2(u + 0.6, 0), Vector2(u + 0.6, 0.60), Vector2(u, 0.60))
	holds(meat, 16, 4)
	_ledge(0, _w, 1.05, 0.10, 0.52)
	_fill_shelf(0.01, _w - 0.01, 1.062, 0.28, 0.10, 0.50, [goods[0], K.G_DELI])
	box(0, _w, _h - 0.08, _h, 0.0, 0.60, RED)
	box(0.03, _w - 0.03, _h - 0.09, _h - 0.08, 0.15, 0.55, Color(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM)


func _am_coffin() -> void:
	soft(0, _w, 0.06, _h - 0.06, 0, _dp, 0.04, CASE_WHITE)
	box(0.03, _w - 0.03, 0, 0.07, 0.04, _dp - 0.04, DEEP, SIDES)
	box(0, _w, 0.30, 0.44, _dp, _dp + 0.004, AM_BLUE, FRONT)
	for z: float in [0.0, _dp - 0.05]:
		box(0, _w, _h - 0.06, _h, z, z + 0.05, STEEL)
	for x: float in [0.0, _w * 0.5 - 0.025, _w - 0.05]:
		box(x, x + 0.05, _h - 0.06, _h, 0.05, _dp - 0.05, STEEL)
	for q in 2:
		var x := q * _w * 0.5
		if sack != null:
			box(x + 0.05, x + _w * 0.5 - 0.025, _h - 0.057, _h - 0.056, 0.05, _dp - 0.05, DEEP, TOP)
		for k in 3:
			if still("g_frozen", 1000 + q * 3 + k):
				var z := 0.05 + (_dp - 0.10) * k / 3.0
				var z1 := z + (_dp - 0.10) / 3.0
				quad(Vector3(x + 0.05, _h - 0.055, z), Vector3(x + _w * 0.5 - 0.025, _h - 0.055, z), Vector3(x + _w * 0.5 - 0.025, _h - 0.055, z1), Vector3(x + 0.05, _h - 0.055, z1), Vector3.UP, print_of(K.G_FROZEN),
					Vector2(0, 1.0 - k / 3.0) - shift, Vector2(1, 1.0 - k / 3.0) - shift, Vector2(1, (2 - k) / 3.0) - shift, Vector2(0, (2 - k) / 3.0) - shift)
	holds("g_frozen", 30, 6)


func _am_icechest() -> void:
	holds("ice", 14)
	soft(0, _w, 0.05, _h, 0, _dp, 0.04, CASE_WHITE)
	box(0.04, _w - 0.04, 0, 0.06, 0.05, _dp - 0.05, DEEP, SIDES)
	box(0, _w, _h * 0.70, _h * 0.92, _dp, _dp + 0.004, AM_BLUE, FRONT)
	for q in 2:
		var x := q * _w * 0.5
		box(x + 0.04, x + _w * 0.5 - 0.04, 0.16, _h * 0.66, _dp, _dp + 0.012, GLASS)
		detail(true)
		bar([Vector3(x + _w * 0.5 - 0.10, 0.6, _dp), Vector3(x + _w * 0.5 - 0.10, 0.6, _dp + 0.05), Vector3(x + _w * 0.5 - 0.10, 0.9, _dp + 0.05), Vector3(x + _w * 0.5 - 0.10, 0.9, _dp)], 0.01, St.CHROME, 5)
		detail(false)


# ------------------------------------------------------------------ fresh

func _am_produce() -> void:
	# Two slopes back to back over crates.
	box(0.05, _w - 0.05, 0, 0.55, 0.12, _dp - 0.12, DARK_WOOD, SIDES)
	box(0, _w, 0.52, 0.62, 0, _dp, WOOD, SIDES | BOTTOM)
	var mid := _dp * 0.5
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, mid)), func():
			var last := -1
			for q in 3:
				var s: int = FRUIT[rng.randi() % FRUIT.size()]
				if s == last:
					s = FRUIT[(FRUIT.find(s) + 1) % FRUIT.size()]
				last = s
				var x0 := -_w * 0.5 + _w * q / 3.0
				heap(x0 + 0.03, x0 + _w / 3.0 - 0.03, 0.62, _h, 0.0, mid - 0.03, s)
				box(x0, x0 + 0.03, 0.60, 0.70, 0.0, mid, WOOD, ALL & ~BOTTOM)
			box(_w * 0.5 - 0.03, _w * 0.5, 0.60, 0.70, 0.0, mid, WOOD, ALL & ~BOTTOM)
			for sx: float in [-1.0, 1.0]:
				quad(Vector3(sx * (_w * 0.5 - 0.03), 0.62, mid - 0.03), Vector3(sx * (_w * 0.5 - 0.03), 0.62, 0), Vector3(sx * (_w * 0.5 - 0.03), _h, 0), Vector3(sx * (_w * 0.5 - 0.03), _h, 0), Vector3(sx, 0, 0), DARK_WOOD, Vector2.ZERO, Vector2(mid, 0), Vector2(mid, 0.4), Vector2(mid, 0.4))
			patch(-_w * 0.5, _w * 0.5, 0.53, 0.61, mid + 0.004, print_of(K.AM_PRICE), 0.0, _w * 0.5, 0.0, 0.05))
	if rng.randf() < 0.5:
		detail(true)
		rod(Vector3(_w * 0.5, _h, mid), Vector3(_w * 0.5, _h + 0.45, mid), 0.008, St.CHROME, 5)
		detail(false)
		_deal(_w * 0.5, _h + 0.35, mid + 0.01, 0.28)


func _am_produce_round() -> void:
	var c := Vector2(_w, _dp) * 0.5
	turned(c.x, c.y, [Vector2(_w * 0.42, 0.0), Vector2(_w * 0.46, 0.55), Vector2(_w * 0.5, 0.56), Vector2(_w * 0.5, 0.68)], 14, DARK_WOOD)
	var fruit: int = FRUIT[rng.randi() % FRUIT.size()]
	var much := heaped(ItemKinds.of_skin(fruit), 40)
	if much < 1.0:
		turned(c.x, c.y, [Vector2(_w * 0.48, 0.66), Vector2(0.0, 0.67)], 14, WOOD)
	if much > 0.0:
		var r := _w * sqrt(much)
		turned(c.x, c.y, [Vector2(r * 0.48, 0.66), Vector2(r * 0.36, lerpf(0.68, 0.84, much)), Vector2(r * 0.18, lerpf(0.72, 0.97, much)), Vector2(0.0, lerpf(0.73, _h, much))], 14, print_of(fruit))
	holds(ItemKinds.of_skin(fruit), 40)


func _am_produce_tier() -> void:
	for k in 3:
		var y := 0.42 + k * 0.36
		var z0 := _dp - (k + 1) * _dp / 3.0
		box(0, _w, (0.0 if k == 0 else y - 0.36), y, 0.0, z0 + _dp / 3.0, WOOD if k % 2 == 0 else DARK_WOOD, FRONT | LEFT | RIGHT)
		for q in 3:
			heap(_w * q / 3.0 + 0.02, _w * (q + 1) / 3.0 - 0.02, y, y + 0.17, z0, z0 + _dp / 3.0 - 0.02, FRUIT[rng.randi() % FRUIT.size()])
			box(_w * q / 3.0, _w * q / 3.0 + 0.02, y, y + 0.12, z0, z0 + _dp / 3.0, WOOD, ALL & ~BOTTOM)
	box(0, _w, 0, 1.36, 0, 0.02, DARK_WOOD)


func _am_breadrack() -> void:
	for x: float in [0.0, _w - 0.04]:
		for z: float in [0.0, _dp - 0.04]:
			box(x, x + 0.04, 0, _h, z, z + 0.04, WOOD, SIDES | TOP)
	for k in 4:
		var y := 0.22 + k * 0.36
		box(0, _w, y - 0.03, y, 0, _dp, WOOD)
		_fill_shelf(0.05, _w - 0.05, y, 0.29, 0.05, _dp - 0.03, [K.G_BREAD], 0.12)
	box(0, _w, 0.1, _h, 0.0, 0.02, WOOD)


func _am_caketable() -> void:
	box(0, _w, 0, _h - 0.03, 0.02, _dp - 0.02, Color(0.88, 0.86, 0.80, K.CLOTH / 255.0), SIDES)
	soft(-0.02, _w + 0.02, _h - 0.03, _h, 0, _dp, 0.01, Color(0.90, 0.88, 0.84, K.CLOTH / 255.0))
	for i in 3:
		for j in 2:
			var x := _w * (i + 0.5) / 3.0
			var z := _dp * (j + 0.5) / 2.0
			if rng.randf() < 0.15:
				continue
			if rng.randf() < 0.45:
				row_of(x - 0.18, x + 0.18, _h, _h + 0.26, z + 0.1, K.G_BREAD)
				box(x - 0.18, x + 0.18, _h, _h + 0.15, z - 0.10, z + 0.09, Color(0.80, 0.62, 0.38, K.PLASTIC / 255.0), ALL & ~BOTTOM)
				continue
			var c := Color([Color(0.95, 0.92, 0.86), Color(0.36, 0.20, 0.13), Color(0.94, 0.62, 0.70), Color(0.62, 0.80, 0.92)][rng.randi() % 4], K.PLASTIC / 255.0)
			thing("cake")
			turned(x, z, [Vector2(0.17, _h), Vector2(0.17, _h + 0.015), Vector2(0.13, _h + 0.016), Vector2(0.13, _h + 0.11), Vector2(0.0, _h + 0.115)], 12, c)
			detail(true)
			for q in 6:
				_ball(Vector3(x + cos(q * TAU / 6) * 0.10, _h + 0.125, z + sin(q * TAU / 6) * 0.10), 0.018, RED if q % 2 == 0 else AM_SUN)
			detail(false)
			done()


func _am_bakerycase() -> void:
	box(0, _w, 0, 0.45, 0, _dp, DARK_WOOD, SIDES)
	box(0, _w, 0.0, _h, 0, 0.05, CASE_WHITE)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.45, _h, 0.05, _dp, CASE_WHITE)
	box(0, _w, _h - 0.04, _h, 0, _dp - 0.10, STEEL)
	for k in 3:
		var y := 0.46 + k * 0.28
		flat(0.03, _w - 0.03, 0.05, _dp - 0.06 - k * 0.12, y, CASE_WHITE)
		for q in 5:
			var x := 0.05 + (_w - 0.1) * q / 5.0
			var c := Color([Color(0.80, 0.52, 0.26), Color(0.92, 0.70, 0.78), Color(0.38, 0.22, 0.14), Color(0.94, 0.88, 0.72)][rng.randi() % 4], K.PLASTIC / 255.0)
			for j in (3 if not far else 1):
				var z := _dp - 0.16 - k * 0.12 - j * 0.15
				thing("muffin")
				turned(x + (_w - 0.1) / 10.0, z, [Vector2(0.10 if far else 0.055, y), Vector2(0.12 if far else 0.062, y + 0.03), Vector2(0.03, y + 0.055)], 8, c)
				done()
	detail(true)
	for x: float in [0.03, _w * 0.5, _w - 0.04]:
		box(x, x + 0.012, 0.45, _h - 0.04, _dp - 0.02, _dp, STEEL)
	box(0, _w, 0.45, 0.47, _dp - 0.02, _dp, STEEL)
	detail(false)
	bump(0, _w, 0, _h, 0, _dp)


func _am_flowers() -> void:
	for k in 3:
		var y := 0.22 + k * 0.24
		var z := _dp - (k + 0.5) * _dp / 3.0
		box(0, _w, 0, y, z - _dp / 6.0, z + _dp / 6.0, Color(0.30, 0.42, 0.32, K.ENAMEL / 255.0), FRONT | LEFT | RIGHT | TOP)
		for q in 5:
			var x := _w * (q + 0.5) / 5.0
			thing("bouquet")
			turned(x, z, [Vector2(0.07, y), Vector2(0.09, y + 0.20)], 8, Color(0.16, 0.17, 0.18, K.PLASTIC / 255.0))
			# Wrapped in paper, with leaves between the flowers.
			turned(x, z, [Vector2(0.03, y + 0.12), Vector2(0.10, y + 0.29)], 8, Color(St.pick(rng, [Color(0.94, 0.92, 0.86), Color(0.92, 0.76, 0.80), Color(0.66, 0.54, 0.38)]), K.PAINT / 255.0))
			IndoorPlants.bunch(self, rng, Vector3(x, y + 0.14, z), 0.115, 0.27, 4 if far else 9, Color(0, 0, 0, 0) if rng.randf() < 0.4 else IndoorPlants.PETALS[rng.randi() % IndoorPlants.PETALS.size()], true)
			for a in 5:
				IndoorPlants.leaf(self, Vector3(x, y + 0.22, z), a * 1.257 + q, 0.15, 0.06, 1.0, 0.5, IndoorPlants.LANCE, Color(0.28, 0.48, 0.22), Color(0, 0, 0, 0), 0.3, true)
			done()


# ------------------------------------------------------------------ the front

func _am_checkout() -> void:
	# The belt runs along x towards the bags; the cashier stands behind (at the back).
	var z0 := 0.28
	box(0, _w, 0, 0.84, z0, _dp, AM_BLUE, SIDES)
	box(0, _w, 0.0, 0.10, z0 - 0.0, _dp + 0.004, DEEP, FRONT)
	soft(-0.01, _w + 0.01, 0.84, 0.90, z0 - 0.01, _dp + 0.01, 0.015, STEEL)
	box(0.10, _w * 0.52, 0.90, 0.906, z0 + 0.10, _dp - 0.10, Color(0.12, 0.12, 0.13, K.PEBBLED / 255.0), TOP)
	print_top(_w * 0.545, _w * 0.545 + 0.24, z0 + 0.22, z0 + 0.50, 0.905, SCREEN)
	# Bags on a carousel.
	for q in 3:
		var x := _w * 0.68 + q * 0.38
		box(x, x + 0.02, 0.90, 1.18, z0 + 0.08, z0 + 0.10, STEEL)
		if rng.randf() < 0.75:
			thing("shopping_bag")
			soft(x + 0.03, x + 0.34, 0.90, 1.13, z0 + 0.12, z0 + 0.42, 0.07, Color(0.78, 0.80, 0.82, K.PLASTIC / 255.0) if rng.randf() < 0.6 else AM_BLUE)
			done()
	# Till, card reader, and what somebody left on the belt.
	box(_w * 0.60, _w * 0.60 + 0.03, 0.9, 1.10, z0 + 0.02, z0 + 0.05, DEEP, SIDES)
	soft(_w * 0.55, _w * 0.55 + 0.34, 1.08, 1.34, z0 + 0.0, z0 + 0.05, 0.01, BLACK)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.55 + 0.17, 0, z0)), func(): print_front(-0.15, 0.15, 1.10, 1.32, 0.002, print_of(K.AM_TILL)))
	soft(_w * 0.60, _w * 0.60 + 0.10, 0.98, 1.16, _dp - 0.10, _dp - 0.05, 0.01, BLACK)
	detail(true)
	for q in rng.randi_range(0, 4):
		var x := rng.randf_range(0.2, _w * 0.48)
		var s := rng.randf_range(0.05, 0.10)
		thing("packaged_goods")
		box(x, x + s * 1.6, 0.906, 0.906 + s * 2.2, z0 + 0.3, z0 + 0.3 + s, Color(COLOURS[rng.randi() % COLOURS.size()], K.PLASTIC / 255.0), ALL & ~BOTTOM)
		done()
	detail(false)
	# The number of the lane, lit when it is open.
	var px := _w * 0.60
	box(px - 0.02, px + 0.02, 0.90, 2.45, z0 - 0.02, z0 + 0.02, STEEL, SIDES)
	soft(px - 0.17, px + 0.17, 2.40, 2.74, z0 - 0.17, z0 + 0.17, 0.02, AM_BLUE)
	for turn in 4:
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(px, 0, z0)), func(): digit(_l.get("no", 7), -0.15, 0.15, 2.42, 2.72, 0.172))
	soft(px - 0.06, px + 0.06, 2.74, 2.84, z0 - 0.06, z0 + 0.06, 0.02, Color(1, 1, 1, K.AM_LAMP / 255.0) if _l.get("open", true) else DEEP)
	_deal(_w * 0.25, 0.30, _dp + 0.004, 0.42)


func _am_selfcheckout() -> void:
	box(0, _w, 0, 0.82, 0.05, _dp, CASE_WHITE, SIDES)
	soft(0, _w, 0.82, 0.88, 0.02, _dp, 0.012, STEEL)
	box(0, _w, 0.0, 0.10, 0.05, _dp + 0.003, DEEP, FRONT)
	box(0.02, _w * 0.36, 0.88, 1.52, 0.04, 0.22, AM_BLUE)
	print_front(0.04, _w * 0.36 - 0.02, 1.12, 1.48, 0.222, print_of(K.AM_TILL))
	print_top(0.06, 0.30, 0.26, _dp - 0.06, 0.882, SCREEN)
	for q in 2:
		var x := _w * 0.45 + q * _w * 0.27
		box(x, x + 0.015, 0.88, 1.15, 0.10, 0.12, STEEL)
		if rng.randf() < 0.7:
			thing("shopping_bag")
			soft(x + 0.02, x + _w * 0.25, 0.88, 1.10, 0.14, 0.42, 0.06, Color(0.78, 0.80, 0.82, K.PLASTIC / 255.0))
			done()
	detail(true)
	box(_w * 0.36 - 0.10, _w * 0.36, 0.92, 1.06, 0.22, 0.26, BLACK)
	rod(Vector3(0.05, 1.52, 0.1), Vector3(0.05, 1.80, 0.1), 0.012, STEEL, 5)
	detail(false)
	soft(0.0, 0.10, 1.78, 1.88, 0.05, 0.15, 0.03, Color(1, 1, 1, K.AM_LAMP / 255.0))


func _am_service() -> void:
	box(0, _w, 0, 1.02, 0, _dp - 0.06, AM_BLUE, SIDES)
	box(0, _w, 0.0, 0.10, 0.0, _dp - 0.05, DEEP, FRONT)
	box(0, _w, 0.62, 0.70, 0.0, _dp - 0.05, AM_SUN, FRONT)
	soft(0, _w, 1.02, _h, 0, _dp, 0.015, RACK_WHITE)
	for x: float in [_w * 0.3]:
		soft(x - 0.18, x + 0.18, _h + 0.12, _h + 0.38, 0.22, 0.27, 0.01, BLACK)
		box(x - 0.03, x + 0.03, _h, _h + 0.13, 0.23, 0.26, DEEP, SIDES)
		inside(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, 0.22)), func(): print_front(-0.16, 0.16, _h + 0.14, _h + 0.36, 0.002, print_of(K.AM_TILL)))
	detail(true)
	_pile(_w * 0.62, _w * 0.62 + 0.25, _h, 0.3, 0.6, 0.06)
	soft(_w * 0.85, _w * 0.85 + 0.09, _h, _h + 0.16, _dp - 0.2, _dp - 0.12, 0.01, BLACK)
	detail(false)
	print_front(_w * 0.5 - 0.2, _w * 0.5 + 0.2, 0.16, 0.56, _dp - 0.055, print_of(K.AM_CART))


## One shopping cart: x across, z forwards. Its handle is at z = 0.
static func cart(kit: FurnitureKit, blue: Color) -> void:
	var steel := Color(0.70, 0.71, 0.72, K.STEEL / 255.0)
	var wire := WIRE
	# The basket: narrower and higher at the front.
	var b := [Vector3(-0.27, 0.52, 0.04), Vector3(0.27, 0.52, 0.04), Vector3(0.21, 0.60, 0.86), Vector3(-0.21, 0.60, 0.86)]
	var t := [Vector3(-0.28, 0.98, 0.0), Vector3(0.28, 0.98, 0.0), Vector3(0.23, 0.92, 0.92), Vector3(-0.23, 0.92, 0.92)]
	for q in 4:
		var n := (q + 1) % 4
		var out: Vector3 = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][q]
		var l: float = (b[q] as Vector3).distance_to(b[n])
		kit.quad(b[q], b[n], t[n], t[q], out, wire, Vector2(0, 0), Vector2(l, 0), Vector2(l, 0.4), Vector2(0, 0.4))
	kit.quad(b[0], b[1], b[2], b[3], Vector3.DOWN, wire, Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.8), Vector2(0, 0.8))
	kit.box(-0.29, 0.29, 0.99, 1.02, -0.03, 0.01, blue)
	for sx: float in [-1.0, 1.0]:
		kit.bar([Vector3(sx * 0.27, 1.0, 0.0), Vector3(sx * 0.25, 0.18, 0.10), Vector3(sx * 0.20, 0.16, 0.80)], 0.011, steel, 4)
		for z: float in [0.10, 0.80]:
			kit.box(sx * 0.23 - 0.018, sx * 0.23 + 0.018, 0.0, 0.13, z - 0.06, z + 0.06, Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0), FurnitureKit.SIDES)


func _am_cartrow() -> void:
	var n := int((_w - 0.95) / 0.26) + 1
	if far:
		box(0, _w, 0.52, 0.96, 0.06, _dp - 0.06, WIRE, ALL & ~BOTTOM)
		return
	for k in n:
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(k * 0.26 + 0.02, 0, _dp * 0.5)), func(): cart(self, AM_BLUE if k % 5 != 4 else AM_SUN))


func _am_baskets() -> void:
	var c := Color(AM_BLUE, K.PLASTIC / 255.0)
	var n := int((_h - 0.1) / 0.07)
	box(0.02, _w - 0.02, 0, 0.08, 0.02, _dp - 0.02, DEEP)
	for k in n:
		box(0, _w, 0.08 + k * 0.07, 0.13 + k * 0.07, 0, _dp, c, SIDES | (TOP if k == n - 1 else 0))
	box(0, _w, _h - 0.02, _h, 0, _dp, AM_SUN, SIDES)


func _am_wipes() -> void:
	box(0.03, _w - 0.03, 0, 0.75, 0.03, _dp - 0.03, CASE_WHITE)
	soft(0.05, _w - 0.05, 0.75, 1.0, 0.05, _dp - 0.05, 0.03, Color(0.30, 0.62, 0.36, K.PLASTIC / 255.0))
	_deal(_w * 0.5, 1.03, _dp * 0.5, 0.30)


func _am_moviebox() -> void:
	soft(0, _w, 0.05, _h, 0, _dp - 0.06, 0.05, Color(0.20, 0.50, 0.26, K.ENAMEL / 255.0))
	print_front(0.08, _w * 0.56, 0.95, _h - 0.35, _dp - 0.055, print_of(K.CASES))
	print_front(_w * 0.60, _w - 0.08, 1.15, 1.55, _dp - 0.055, print_of(K.AM_TILL))
	box(_w * 0.60, _w - 0.08, 0.92, 1.06, _dp - 0.06, _dp, BLACK)
	box(0.0, _w, _h - 0.28, _h - 0.08, _dp - 0.06, _dp - 0.02, AM_SUN, ALL & ~BACK)
	row_of(0.06, _w - 0.06, 0.20, 0.80, _dp - 0.055, K.G_GAMES)


func _am_coinbox() -> void:
	soft(0, _w, 0.0, _h, 0, _dp * 0.7, 0.04, Color(0.16, 0.44, 0.30, K.ENAMEL / 255.0))
	soft(0.04, _w - 0.04, 0.0, 0.95, _dp * 0.6, _dp, 0.04, Color(0.16, 0.44, 0.30, K.ENAMEL / 255.0))
	box(0.12, _w - 0.12, 0.95, 0.99, _dp * 0.72, _dp - 0.03, STEEL)
	print_front(0.16, _w - 0.16, 1.08, _h - 0.25, _dp * 0.7 + 0.004, print_of(K.AM_TILL))
	box(0.05, _w - 0.05, _h - 0.20, _h - 0.05, _dp * 0.7, _dp * 0.7 + 0.02, AM_SUN)


func _am_watercooler() -> void:
	box(0, _w, 0, 0.10, 0, _dp, DEEP)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.1, _h, 0, _dp, AM_BLUE)
	box(0, _w, 0.1, _h, 0, 0.03, AM_BLUE)
	box(0, _w, _h - 0.25, _h, 0.03, _dp, AM_BLUE)
	for k in 3:
		var y := 0.12 + k * 0.48
		box(0.03, _w - 0.03, y - 0.02, y, 0.03, _dp - 0.02, STEEL)
		for q in int(_w / 0.32):
			if rng.randf() < 0.85:
				var x := 0.19 + q * 0.32
				thing("water_jug")
				turned(x, _dp * 0.55, [Vector2(0.13, y), Vector2(0.135, y + 0.28), Vector2(0.04, y + 0.36), Vector2(0.04, y + 0.41), Vector2(0.0, y + 0.41)], 9, Color(0.55, 0.74, 0.88, K.PLASTIC / 255.0))
				done()


func _am_bench() -> void:
	for q in 4:
		soft(0, _w, _h - 0.04, _h, q * _dp / 4.0 + 0.008, (q + 1) * _dp / 4.0 - 0.008, 0.008, AM_BLUE)
	for x: float in [0.15, _w - 0.19]:
		box(x, x + 0.04, 0, _h - 0.04, 0.05, _dp - 0.05, DARK_STEEL, SIDES)


func _am_shoebench() -> void:
	soft(0, _w, _h - 0.12, _h, 0, _dp, 0.03, Color(0.24, 0.28, 0.36, K.LEATHER / 255.0))
	box(0.05, _w - 0.05, 0, _h - 0.12, 0.05, _dp - 0.05, RACK_WHITE, SIDES)


func _am_giftcards() -> void:
	box(0.04, _w - 0.04, 0, 0.12, 0, _dp, DEEP)
	box(0, _w, 0.12, _h, 0.10, 0.16, AM_BLUE)
	for k in 5:
		for z: float in [0.162]:
			row_of(0.03, _w - 0.03, 0.25 + k * 0.28, 0.25 + k * 0.28 + 0.24, z + 0.02 * (k % 2), K.G_GAMES)
	_deal(_w * 0.5, _h - 0.02, 0.13, 0.26)


func _am_photo() -> void:
	box(0, _w, 0, _h - 0.04, 0, _dp, RACK_WHITE, SIDES)
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.01, AM_NAVY)
	soft(_w * 0.5 - 0.27, _w * 0.5 + 0.27, _h + 0.10, _h + 0.48, 0.18, 0.24, 0.012, BLACK)
	print_front(_w * 0.5 - 0.24, _w * 0.5 + 0.24, _h + 0.13, _h + 0.45, 0.242, print_of(K.AM_TV))
	print_front(0.1, _w - 0.1, 0.20, 0.80, _dp + 0.003, print_of(K.FAMILY))


func _am_keymaker() -> void:
	soft(0, _w, 0, _h, 0, _dp, 0.04, Color(0.86, 0.44, 0.10, K.ENAMEL / 255.0))
	print_front(0.1, _w - 0.1, 1.15, 1.55, _dp + 0.003, print_of(K.AM_TILL))
	box(0.12, _w - 0.12, 0.80, 1.02, _dp, _dp + 0.03, BLACK)
	detail(true)
	for q in 5:
		turned_out(0.16 + q * (_w - 0.32) / 4.0, 0.62, _dp, [Vector2(0.03, 0), Vector2(0.03, 0.01), Vector2(0, 0.012)], 8, St.CHROME)
	detail(false)


func _am_dumpbin() -> void:
	var movies: bool = _opt("movies", false)
	var c := AM_SUN if movies else (AM_BLUE if rng.randf() < 0.6 else RED)
	for turn in 4:
		var wide := _w if turn % 2 == 0 else _dp
		var out := (_dp if turn % 2 == 0 else _w) * 0.5
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
			front(-wide * 0.5, wide * 0.5, 0.06, _h, out, c)
			front(-wide * 0.5, wide * 0.5, _h - 0.2, _h, out - 0.02, c.darkened(0.3))
			print_front(-0.26, 0.26, 0.18, 0.70, out + 0.004, print_of(DEALS[(turn + 2) % 4])))
	flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h - 0.12, DEEP)
	for q in (14 if not far else 7):
		var x := rng.randf_range(0.15, _w - 0.15)
		var z := rng.randf_range(0.15, _dp - 0.15)
		thing("movie" if movies else "plush_toy")
		inside(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), Vector3(x, _h - 0.08 + rng.randf() * 0.05, z)), func():
			var col := Color(COLOURS[rng.randi() % COLOURS.size()], K.PLASTIC / 255.0)
			if movies:
				box(-0.07, 0.07, -0.008, 0.008, -0.095, 0.095, col, ALL & ~BOTTOM)
				var u := (rng.randi() % 13) * 0.0925
				quad(Vector3(-0.07, 0.009, 0.095), Vector3(0.07, 0.009, 0.095), Vector3(0.07, 0.009, -0.095), Vector3(-0.07, 0.009, -0.095), Vector3.UP, print_of(K.G_GAMES), Vector2(u, 0), Vector2(u + 0.0925, 0), Vector2(u + 0.0925, 0.2), Vector2(u, 0.2))
			else:
				soft(-0.11, 0.11, -0.05, 0.05, -0.08, 0.08, 0.04, col))
		done()


func _am_stack() -> void:
	var goods := _goods_list([K.G_SODA])
	_pallet_wood(0, _w, 0, _dp)
	var n := maxi(2, int((_h - 0.13) / 0.32))
	for k in n:
		var y := 0.13 + k * 0.32
		var in_ := 0.0 if k < n - 1 else rng.randf_range(0.0, 0.18)
		for turn in 4:
			var wide := (_w if turn % 2 == 0 else _dp) - in_ * 2.0
			var out := (_dp if turn % 2 == 0 else _w) * 0.5 - in_ - 0.01
			inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
				row_of(-wide * 0.5, wide * 0.5, y, y + 0.30, out, goods[0])
				front(-wide * 0.5, wide * 0.5, y + 0.30, y + 0.32, out, Color(0.70, 0.56, 0.38, K.CARDBOARD / 255.0)))
		if k == n - 1 or k == n - 2:
			flat(in_, _w - in_, in_, _dp - in_, y + 0.32, Color(0.70, 0.56, 0.38, K.CARDBOARD / 255.0))
	if rng.randf() < 0.6:
		var y := 0.13 + n * 0.32
		rod(Vector3(_w * 0.5, y, _dp * 0.5), Vector3(_w * 0.5, y + 0.3, _dp * 0.5), 0.01, STEEL, 5)
		for turn: float in [0.0, PI]:
			inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, _dp * 0.5)), func(): _deal(0.0, y + 0.25, 0.01, 0.40))


func _am_promo() -> void:
	var c := Color(COLOURS[rng.randi() % COLOURS.size()], K.CARDBOARD / 255.0)
	box(0, _w, 0, _h - 0.35, 0, _dp - 0.03, c, SIDES)
	box(0, _w, _h - 0.35, _h, 0, 0.03, c)
	_deal(_w * 0.5, _h - 0.35, 0.032, minf(_w, 0.35))
	for k in 3:
		var y := 0.15 + k * 0.36
		row_of(0.04, _w - 0.04, y, y + 0.30, _dp - 0.02 + k * 0.001, _goods_list([K.G_CANDY])[0])
		box(0.0, _w, y - 0.03, y, _dp - 0.03, _dp, c, ALL & ~BACK)


# ------------------------------------------------------------------ clothes

func _hung(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var u := rng.randf()
	var since := _b.v.size()
	patch(x0, x1, y0, y1, z, print_of(K.AM_CLOTHES), u, u + (x1 - x0), 0.0, 0.95)
	goods("hung_clothes", since, x0, x1)


func _am_roundrack() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var r := _w * 0.5
	var n := 10
	var u := rng.randf()
	var s := shift
	shift = Vector2.ZERO
	for k in n:
		if not still("hung_clothes", 1000 + k):
			continue
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var p := Vector3(c.x + cos(a) * r, 0, c.y + sin(a) * r)
		var q := Vector3(c.x + cos(b) * r, 0, c.y + sin(b) * r)
		var l := p.distance_to(q)
		var low := 0.34 + 0.08 * (k % 2)
		quad(p + Vector3(0, low, 0), q + Vector3(0, low, 0), q + Vector3(0, _h - 0.10, 0), p + Vector3(0, _h - 0.10, 0), Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5)), print_of(K.AM_CLOTHES), Vector2(u + k * l, 0), Vector2(u + (k + 1) * l, 0), Vector2(u + (k + 1) * l, 0.95), Vector2(u + k * l, 0.95))
		quad(p + Vector3(0, _h - 0.10, 0), q + Vector3(0, _h - 0.10, 0), Vector3(c.x + cos(b) * r * 0.5, _h - 0.05, c.y + sin(b) * r * 0.5), Vector3(c.x + cos(a) * r * 0.5, _h - 0.05, c.y + sin(a) * r * 0.5), Vector3.UP, print_of(K.AM_CLOTHES), Vector2(u + k * l, 0.3), Vector2(u + (k + 1) * l, 0.3), Vector2(u + (k + 1) * l, 0.6), Vector2(u + k * l, 0.6))
	shift = s
	turned(c.x, c.y, [Vector2(0.22, 0.0), Vector2(0.22, 0.03), Vector2(0.025, 0.04), Vector2(0.025, _h), Vector2(0.0, _h)], 8, STEEL)
	if sack != null:
		turned(c.x, c.y, [Vector2(r - 0.02, _h - 0.09), Vector2(r, _h - 0.08), Vector2(r - 0.02, _h - 0.07), Vector2(r - 0.04, _h - 0.08), Vector2(r - 0.02, _h - 0.09)], 14, STEEL)
		for k in 2:
			inside(Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3(c.x, _h - 0.08, c.y)), func(): box(0.02 - r, r - 0.02, -0.01, 0.01, -0.01, 0.01, STEEL, SIDES | TOP | BOTTOM))
	holds("hung_clothes", 24, n)
	_deal(c.x, _h, c.y, 0.26)


func _am_fourway() -> void:
	var c := Vector2(_w, _dp) * 0.5
	box(c.x - 0.03, c.x + 0.03, 0, _h, c.y - 0.03, c.y + 0.03, STEEL)
	for turn in 4:
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3(c.x, 0, c.y)), func():
			box(-0.22, 0.22, 0.0, 0.05, 0.0, 0.40, DARK_STEEL, ALL & ~BOTTOM)
			var top := _h - 0.10 - 0.12 * (turn % 2)
			box(-0.012, 0.012, top, top + 0.02, 0.0, _w * 0.5, STEEL)
			var low := top - rng.randf_range(0.65, 0.90)
			for z: float in [_w * 0.5 - 0.02]:
				var col := Color(COLOURS[rng.randi() % COLOURS.size()].lerp(Color(0.75, 0.75, 0.75), rng.randf() * 0.6), K.CLOTH / 255.0)
				# The first garment faces you.
				thing("hung_shirt")
				box(-0.20, 0.20, low, top - 0.08, z - 0.05, z, col)
				box(-0.29, 0.29, top - 0.30, top - 0.08, z - 0.05, z - 0.01, col)
				box(-0.07, 0.07, top - 0.09, top - 0.04, z - 0.045, z - 0.01, col.darkened(0.2))
				done()
			inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.20, 0, 0)), func(): _hung(-_w * 0.5 + 0.08, -0.06, low, top - 0.03, 0.0))
			inside(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.20, 0, 0)), func(): _hung(0.06, _w * 0.5 - 0.08, low, top - 0.03, 0.0)))


func _am_rail() -> void:
	for x: float in [0.02, _w - 0.05]:
		box(x, x + 0.03, 0.04, _h, _dp * 0.5 - 0.015, _dp * 0.5 + 0.015, STEEL)
		box(x - 0.01, x + 0.04, 0, 0.05, 0.02, _dp - 0.02, DARK_STEEL)
	box(0.02, _w - 0.02, _h - 0.03, _h, _dp * 0.5 - 0.015, _dp * 0.5 + 0.015, STEEL)
	var low := rng.randf_range(0.35, 0.65)
	for turn: float in [0.0, PI]:
		inside(Transform3D(Basis(Vector3.UP, turn), Vector3(_w * 0.5, 0, _dp * 0.5)), func(): _hung(-_w * 0.5 + 0.08, _w * 0.5 - 0.08, low, _h - 0.05, 0.24))
	flat(0.08, _w - 0.08, _dp * 0.5 - 0.24, _dp * 0.5 + 0.24, _h - 0.055, Color(0.35, 0.36, 0.40, K.CLOTH / 255.0))
	for x: float in [0.08, _w - 0.08]:
		side(x, low, _h - 0.05, _dp * 0.5 - 0.24, _dp * 0.5 + 0.24, Color(COLOURS[rng.randi() % COLOURS.size()], K.CLOTH / 255.0), x > 0.5)


func _am_foldtable() -> void:
	box(0.08, _w - 0.08, 0, _h - 0.04, 0.08, _dp - 0.08, RACK_WHITE, SIDES)
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.01, WOOD)
	for i in 4:
		for j in 2:
			if rng.randf() < 0.1:
				continue
			var x := 0.05 + (_w - 0.1) * i / 4.0
			var z := 0.05 + (_dp - 0.1) * j / 2.0
			var n := rng.randi_range(2, 5)
			var c := Color(COLOURS[rng.randi() % COLOURS.size()].lerp(Color(0.8, 0.8, 0.8), rng.randf() * 0.7), K.CLOTH / 255.0)
			for k in (n if not far else 1):
				var h := 0.035 if not far else 0.035 * n
				thing("folded_clothes")
				soft(x + 0.02, x + (_w - 0.1) / 4.0 - 0.02, _h + k * h, _h + (k + 1) * h - 0.002, z + 0.03, z + (_dp - 0.1) / 2.0 - 0.03, 0.012, c.lightened(0.06 * (k % 2)))
				done()


func _am_mannequin() -> void:
	box(0, _w, 0, 0.18, 0, _dp, RACK_WHITE)
	var skin := Color(0.86, 0.84, 0.80, K.PLASTIC / 255.0)
	for q in 2:
		var x := _w * (0.28 + 0.44 * q)
		var z := _dp * 0.5
		var top := Color(COLOURS[rng.randi() % COLOURS.size()], K.CLOTH / 255.0)
		var low := Color(COLOURS[rng.randi() % COLOURS.size()].darkened(0.3), K.CORDUROY / 255.0)
		var s := (_h - 0.18) / 1.78
		inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), Vector3(x, 0.18, z)), func():
			for sx: float in [-1.0, 1.0]:
				turned(sx * 0.09, 0.0, [Vector2(0.05, 0.0), Vector2(0.065, 0.45), Vector2(0.09, 0.85)], 7, low)
				bar([Vector3(sx * 0.19, 1.38, 0), Vector3(sx * 0.27, 1.10, 0.02), Vector3(sx * (0.24 if q == 0 else 0.16), 0.86, 0.10)], 0.04, top if q == 0 else skin, 6)
			turned(0.0, 0.0, [Vector2(0.17, 0.80), Vector2(0.14, 1.05), Vector2(0.20, 1.34), Vector2(0.17, 1.44), Vector2(0.05, 1.49)], 10, top, 1.0, 0.62)
			turned(0.0, 0.0, [Vector2(0.045, 1.47), Vector2(0.05, 1.54), Vector2(0.085, 1.60), Vector2(0.09, 1.69), Vector2(0.06, 1.76), Vector2(0.0, 1.78)], 9, skin, 0.9, 1.05))


func _am_fitting() -> void:
	var c := Color(0.80, 0.78, 0.73, K.PLASTIC / 255.0)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.05, _h, 0, _dp, c)
	box(0, _w, 0, _h, 0, 0.03, c)
	box(0, _w, _h - 0.12, _h, _dp - 0.03, _dp, AM_BLUE)
	front(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.45, 1.75, 0.032, GLASS)
	box(0.03, _w - 0.03, 0.42, 0.46, 0.03, 0.34, WOOD)
	# A curtain, half open.
	for q in 5:
		var x := 0.04 + q * 0.10
		box(x, x + 0.09, 0.25, _h - 0.13, _dp - 0.06 + 0.02 * (q % 2), _dp - 0.02 + 0.02 * (q % 2), Color(0.12, 0.30, 0.56, K.CLOTH / 255.0))


# ------------------------------------------------------------------ departments

func _am_rxcounter() -> void:
	box(0, _w, 0, 1.04, 0.10, _dp - 0.05, RACK_WHITE, SIDES)
	box(0, _w, 0.0, 0.10, 0.10, _dp - 0.04, DEEP, FRONT)
	box(0, _w, 0.40, 0.75, _dp - 0.05, _dp - 0.04, Color(0.16, 0.50, 0.36, K.ENAMEL / 255.0), FRONT)
	soft(0, _w, 1.04, _h, 0, _dp, 0.012, Color(0.80, 0.80, 0.78, K.FORMICA / 255.0))
	soft(0.25, 0.60, _h + 0.10, _h + 0.35, 0.16, 0.21, 0.01, BLACK)
	box(0.40, 0.45, _h, _h + 0.1, 0.17, 0.20, DEEP, SIDES)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0.425, 0, 0.16)), func(): print_front(-0.16, 0.16, _h + 0.11, _h + 0.34, 0.002, print_of(K.AM_TILL)))
	row_of(_w * 0.5, _w - 0.1, _h, _h + 0.28, 0.42, K.G_MEDS)
	box(_w * 0.5, _w - 0.1, _h, _h + 0.13, 0.25, 0.41, RACK_WHITE)


func _am_glasscounter() -> void:
	box(0, _w, 0, 0.42, 0, _dp, AM_NAVY, SIDES)
	box(0, _w, 0.42, 0.44, 0, _dp, RACK_WHITE, TOP)
	box(0, _w, 0.42, _h, 0, 0.03, RACK_WHITE)
	for x: float in [0.0, _w * 0.5 - 0.01, _w - 0.02]:
		box(x, x + 0.02, 0.42, _h, _dp - 0.02, _dp, STEEL, SIDES)
		box(x, x + 0.02, 0.42, _h, 0.03, 0.05, STEEL, SIDES)
	for z: float in [0.0, _dp - 0.03]:
		box(0, _w, _h - 0.03, _h, z, z + 0.03, STEEL)
	flat(0.02, _w - 0.02, 0.03, _dp - 0.10, 0.70, GLASS)
	for k in 2:
		for q in 5:
			var x := 0.10 + (_w - 0.2) * q / 5.0
			row_of(x, x + 0.34, 0.44 + k * 0.265, 0.44 + k * 0.265 + 0.16, _dp - 0.12 - 0.02 * (q % 2), K.G_GADGETS)
	flat(0.0, _w, 0.0, 0.18, _h, RACK_WHITE)
	soft(_w * 0.7, _w * 0.7 + 0.3, _h, _h + 0.10, 0.02, 0.2, 0.01, BLACK)


func _am_tvwall() -> void:
	box(0, _w, 0, _h, 0, 0.06, AM_NAVY)
	box(0, _w, 0, 0.55, 0.06, _dp, RACK_WHITE)
	row_of(0.03, _w - 0.03, 0.08, 0.50, _dp + 0.002, K.G_GADGETS)
	for q in 2:
		for k in 2:
			var w := rng.randf_range(0.95, 1.12)
			var x := _w * (q + 0.5) / 2.0
			var y := 0.68 + k * 0.80
			thing("new_tv")
			soft(x - w * 0.5, x + w * 0.5, y, y + w * 0.58, 0.08, 0.13, 0.008, BLACK)
			print_front(x - w * 0.5 + 0.015, x + w * 0.5 - 0.015, y + 0.02, y + w * 0.58 - 0.015, 0.132, print_of(K.AM_TV))
			done()
	patch(0, _w, 0.56, 0.61, _dp + 0.003, print_of(K.AM_PRICE), 0, _w * 0.5, 0, 0.05)


func _boxes(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, layers: int, c := Color(0.72, 0.57, 0.39, K.AM_CARTON / 255.0)) -> void:
	for k in layers:
		var a := lerpf(y0, y1, float(k) / layers)
		var b := lerpf(y0, y1, float(k + 1) / layers)
		var n := maxi(1, roundi((x1 - x0) / rng.randf_range(0.45, 0.75)))
		for q in n:
			var j := rng.randf_range(0.0, 0.03)
			var u0 := lerpf(x0, x1, float(q) / n) + 0.004
			var u1 := lerpf(x0, x1, float(q + 1) / n) - 0.004
			var tone := Color(0.72, 0.57, 0.39, K.CARDBOARD / 255.0).darkened(rng.randf() * 0.12)
			thing("carton")
			box(u0, u1, a + 0.003, b, z0 + j, z1 - j, tone, ALL & ~BOTTOM & ~FRONT)
			print_front(u0, u1, a + 0.003, b, z1 - j, c)
			done()


func _pallet_wood(x0: float, x1: float, z0: float, z1: float) -> void:
	for q in 3:
		var z := lerpf(z0, z1 - 0.09, q / 2.0)
		box(x0, x1, 0.02, 0.10, z, z + 0.09, WOOD.darkened(0.1), SIDES)
	box(x0, x1, 0.10, 0.125, z0, z1, WOOD)


func _am_furnbox() -> void:
	# Flat boxes with the thing itself on them, leaning in a pile.
	var y := 0.0
	while y < _h - 0.12:
		var h := rng.randf_range(0.14, 0.26)
		var j := rng.randf_range(0.0, 0.06)
		thing("flat_pack")
		box(j, _w - 0.06 + j, y, y + h - 0.004, 0.02, _dp - j, Color(0.74, 0.62, 0.46, K.CARDBOARD / 255.0), ALL & ~BOTTOM)
		patch(j + 0.05, j + _w * 0.45, y + 0.02, y + h - 0.02, _dp - j + 0.002, print_of(K.G_KITCHEN), 0.0, 1.2, 0.0, 0.3)
		strip(j + _w * 0.52, j + _w * 0.88, y + 0.03, y + h - 0.03, _dp - j + 0.002, K.AM_DEPT_E, 1)
		done()
		y += h
	_deal(_w * 0.5, y, _dp * 0.5, 0.36)


func _am_rugs() -> void:
	box(0, _w, 0, 0.12, 0, _dp, DARK_STEEL)
	box(0, _w, 0.12, 1.0, 0, 0.04, DARK_STEEL)
	box(0, _w, 0.70, 0.74, _dp - 0.04, _dp, DARK_STEEL)
	for q in int(_w / 0.2):
		var x := 0.10 + q * 0.2
		var c := Color(COLOURS[rng.randi() % COLOURS.size()].lerp(Color(0.6, 0.55, 0.48), rng.randf()), [K.TWEED, K.DAMASK, K.STRIPED, K.KNIT][rng.randi() % 4] / 255.0)
		var h := rng.randf_range(_h * 0.8, _h)
		thing("rolled_rug")
		turned(x, _dp * 0.45, [Vector2(0.09, 0.12), Vector2(0.09, h), Vector2(0.0, h)], 8, c)
		done()


## A bicycle standing along x, its wheels on the floor.
func _bicycle(s: float, c: Color) -> void:
	var tire := Color(0.09, 0.09, 0.10, K.PLASTIC / 255.0)
	for x: float in [-0.52, 0.52]:
		var last := Vector3(x + 0.33, 0.34, 0)
		for k in range(1, 13):
			var a := TAU * k / 12.0
			var p := Vector3(x + cos(a) * 0.33, 0.34 + sin(a) * 0.33, 0)
			rod(last * s, p * s, 0.02 * s, tire, 4)
			last = p
		for k in 3:
			var a := PI * k / 3.0
			rod(Vector3(x + cos(a) * 0.32, 0.34 + sin(a) * 0.32, 0) * s, Vector3(x - cos(a) * 0.32, 0.34 - sin(a) * 0.32, 0) * s, 0.004, STEEL, 3)
	for e: Array in [[Vector3(-0.52, 0.34, 0), Vector3(-0.08, 0.32, 0)], [Vector3(-0.08, 0.32, 0), Vector3(-0.20, 0.82, 0)], [Vector3(-0.52, 0.34, 0), Vector3(-0.18, 0.76, 0)], [Vector3(-0.18, 0.76, 0), Vector3(0.36, 0.80, 0)],
			[Vector3(-0.08, 0.32, 0), Vector3(0.38, 0.70, 0)], [Vector3(0.52, 0.34, 0), Vector3(0.34, 0.96, 0)]]:
		rod(e[0] * s, e[1] * s, 0.018 * s, c, 5)
	rod(Vector3(0.34, 0.96, -0.24) * s, Vector3(0.34, 0.96, 0.24) * s, 0.014, BLACK, 5)
	soft(-0.32 * s, -0.10 * s, 0.82 * s, 0.88 * s, -0.06, 0.06, 0.02, BLACK)


func _am_bikes() -> void:
	box(0, _w, 0, 0.04, _dp * 0.5 - 0.2, _dp * 0.5 + 0.2, DARK_STEEL)
	for q in 4:
		thing("bicycle")
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(_w * (q + 0.5) / 4.0, 0.0, _dp * 0.5)), func():
			_bicycle([0.95, 0.78, 0.62, 0.9][(q + rng.randi()) % 4], Color(TOYS[rng.randi() % TOYS.size()], K.ENAMEL / 255.0)))
		done()


func _am_ballcage() -> void:
	var c := Color(0.55, 0.56, 0.57, K.STEEL / 255.0)
	for x: float in [0.0, _w - 0.025]:
		for z: float in [0.0, _dp - 0.025]:
			box(x, x + 0.025, 0, _h, z, z + 0.025, c, SIDES)
	for y: float in [0.12, _h * 0.55, _h - 0.03]:
		for z: float in [0.0, _dp - 0.02]:
			box(0, _w, y, y + 0.02, z, z + 0.02, c)
		for x: float in [0.0, _w - 0.02]:
			box(x, x + 0.02, y, y + 0.02, 0, _dp, c)
	for k in 5:
		for q in 4:
			for j in 2:
				if (far and j == 0) or rng.randf() < 0.08:
					continue
				var col := Color(TOYS[rng.randi() % TOYS.size()], K.PEBBLED / 255.0)
				thing("play_ball")
				_ball(Vector3(0.15 + q * (_w - 0.3) / 3.0, 0.27 + k * (_h - 0.45) / 4.6, 0.17 + j * (_dp - 0.34)), 0.125, col)
				done()


func _am_kayaks() -> void:
	for x: float in [0.4, _w - 0.45]:
		box(x, x + 0.05, 0, _h, 0, 0.05, DARK_STEEL)
		for k in 3:
			box(x, x + 0.05, 0.25 + k * 0.55, 0.29 + k * 0.55, 0, _dp - 0.05, DARK_STEEL)
	for k in 3:
		var c := Color(TOYS[rng.randi() % TOYS.size()], K.PLASTIC / 255.0)
		inside(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.42 + k * 0.55, _dp * 0.52)), func():
			turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.16, _w * 0.18), Vector2(0.30, _w * 0.45), Vector2(0.27, _w * 0.62), Vector2(0.13, _w * 0.86), Vector2(0.0, _w)], 10, c, 0.42, 1.0))


func _am_weights() -> void:
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0, _h, _dp * 0.3, _dp * 0.3 + 0.05, DARK_STEEL)
		box(x, x + 0.05, 0, 0.05, 0, _dp, DARK_STEEL)
	for k in 3:
		var y := 0.25 + k * 0.36
		var z := _dp - 0.20 - k * 0.10
		box(0, _w, y - 0.03, y, z - 0.13, z + 0.13, DARK_STEEL)
		if far:
			box(0.05, _w - 0.05, y, y + 0.15, z - 0.10, z + 0.10, BLACK, ALL & ~BOTTOM)
			continue
		for q in int(_w / 0.24):
			var x := 0.14 + q * 0.24
			var r := 0.05 + 0.012 * (3 - k) + 0.003 * q
			thing("dumbbell")
			for e: float in [-0.10, 0.07]:
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y + r, z + e)), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.05), Vector2(0.0, 0.05)], 6, BLACK))
			rod(Vector3(x, y + r, z - 0.08), Vector3(x, y + r, z + 0.08), 0.015, STEEL, 5)
			done()


func _am_paintdesk() -> void:
	box(0, _w, 0, _h - 0.05, 0.05, _dp - 0.05, RACK_WHITE, SIDES)
	soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, AM_BLUE)
	print_front(0.2, 0.7, 0.2, 0.7, _dp - 0.045, print_of(DEALS[1]))
	# The shaker, the tints and a rack of colour cards.
	soft(_w - 0.75, _w - 0.10, _h, _h + 0.60, 0.10, 0.65, 0.03, STEEL)
	front(_w - 0.65, _w - 0.20, _h + 0.10, _h + 0.50, 0.652, DEEP)
	turned(_w * 0.5, 0.35, [Vector2(0.22, _h), Vector2(0.22, _h + 0.30), Vector2(0.05, _h + 0.33)], 12, CASE_WHITE)
	for q in 10:
		var a := TAU * q / 10.0
		thing("paint_tint")
		turned(_w * 0.5 + cos(a) * 0.18, 0.35 + sin(a) * 0.18, [Vector2(0.035, _h + 0.30), Vector2(0.035, _h + 0.44), Vector2(0.0, _h + 0.44)], 6, Color(TOYS[q % TOYS.size()], K.PLASTIC / 255.0))
		done()
	row_of(0.15, _w * 0.36, _h, _h + 0.30, 0.45, K.G_PAINT)
	box(0.15, _w * 0.36, _h, _h + 0.28, 0.20, 0.44, DEEP, ALL & ~BOTTOM & ~FRONT)


func _am_tires() -> void:
	for x: float in [0.0, _w - 0.05]:
		for z: float in [0.05, _dp - 0.10]:
			box(x, x + 0.05, 0, _h, z, z + 0.05, RACK_BLUE, SIDES)
	for k in 3:
		var y := 0.10 + k * 0.70
		for z: float in [0.16, _dp - 0.24]:
			box(0, _w, y, y + 0.05, z, z + 0.06, RACK_ORANGE)
		if far:
			box(0.06, _w - 0.06, y + 0.05, y + 0.68, 0.07, _dp - 0.05, print_of(K.AM_TIRE), ALL & ~BOTTOM)
			continue
		var n := int((_w - 0.1) / 0.24)
		for q in n:
			if rng.randf() < 0.1:
				continue
			var x := 0.06 + (_w - 0.12) * q / n
			thing("tire", {"class": q % 3, "cond": 100, "q": [0, 1, 0, 1, 2][(q / 3 + int(y * 3.0)) % 5]})
			inside(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x, y + 0.36, _dp * 0.5)), func():
				turned(0, 0, [Vector2(0.19, 0.01), Vector2(0.30, 0.0), Vector2(0.325, 0.03), Vector2(0.325, 0.17), Vector2(0.30, 0.20), Vector2(0.19, 0.19)], 12 if not far else 8, print_of(K.AM_TIRE))
				if not far:
					turned(0, 0, [Vector2(0.19, 0.19), Vector2(0.19, 0.01)], 10, DEEP))
			done()


func _am_batteries() -> void:
	box(0, _w, 0, 0.1, 0, _dp, DEEP)
	box(0, _w, 0, _h, 0, 0.04, RED)
	for k in 3:
		var y := 0.12 + k * 0.42
		_ledge(0, _w, y, 0.04, _dp - 0.04 * k)
		for q in int(_w / 0.30):
			if rng.randf() < 0.08:
				continue
			var x := 0.04 + q * 0.30
			thing("battery", {"class": q % 3, "cond": 100, "q": [0, 1, 2][k]})
			box(x, x + 0.25, y + 0.01, y + 0.20, 0.10, _dp - 0.05 - 0.04 * k, BLACK, ALL & ~BOTTOM)
			front(x + 0.02, x + 0.23, y + 0.04, y + 0.15, _dp - 0.048 - 0.04 * k, AM_SUN if q % 3 != 1 else RED)
			detail(true)
			for e: float in [0.05, 0.20]:
				turned(x + e, _dp - 0.15 - 0.04 * k, [Vector2(0.014, y + 0.20), Vector2(0.012, y + 0.22), Vector2(0.0, y + 0.22)], 6, STEEL)
			detail(false)
			done()


func _am_soil() -> void:
	_pallet_wood(0, _w, 0, _dp)
	var n := maxi(2, int((_h - 0.13) / 0.13))
	for k in n:
		for q in 2:
			var a := q * 0.5
			var c := Color([Color(0.22, 0.44, 0.24), Color(0.80, 0.66, 0.22), Color(0.36, 0.24, 0.17)][k / 3 % 3], K.PLASTIC / 255.0)
			thing("soil_bag")
			soft(_w * a + 0.02, _w * (a + 0.5) - 0.01, 0.125 + k * 0.13, 0.27 + k * 0.13, 0.02 + 0.02 * (k % 2), _dp - 0.02 * (k % 2), 0.055, c.darkened(rng.randf() * 0.12))
			if k % 2 == 0:
				patch(_w * a + 0.08, _w * (a + 0.5) - 0.07, 0.15 + k * 0.13, 0.245 + k * 0.13, _dp + 0.002, print_of(K.G_GARDEN), 0.1, 0.5, 0.12, 0.28)
			done()


func _am_plants() -> void:
	for x: float in [0.05, _w - 0.10]:
		box(x, x + 0.05, 0, _h - 0.05, 0.05, _dp - 0.05, WOOD, SIDES)
	box(0, _w, _h - 0.05, _h, 0, _dp, WOOD)
	for i in 6:
		for j in 3:
			if rng.randf() < 0.12 or (far and j == 1):
				continue
			var x := 0.17 + (_w - 0.34) * i / 5.0
			var z := 0.17 + (_dp - 0.34) * j / 2.0
			thing("potted_flower")
			turned(x, z, [Vector2(0.055, _h), Vector2(0.075, _h + 0.11)], 6, Color(0.60, 0.32, 0.22, K.PLASTIC / 255.0))
			turned(x, z, [Vector2(0.072, _h + 0.10), Vector2(0.0, _h + 0.10)], 6, Color(0.17, 0.12, 0.09, K.CARDBOARD / 255.0))
			IndoorPlants.grow(self, rng, "flowers" if rng.randf() < 0.7 else St.pick(rng, ["pothos", "spider", "aloe", "lily"]), Vector3(x, _h + 0.10, z), 0.14, rng.randf_range(0.20, 0.28), true)
			done()


func _am_grill() -> void:
	var c := BLACK if rng.randf() < 0.6 else STEEL
	box(_w * 0.2, _w * 0.8, 0.12, 0.72, 0.06, _dp - 0.06, c, SIDES)
	for x: float in [_w * 0.2, _w * 0.8 - 0.05]:
		box(x, x + 0.05, 0, 0.12, 0.08, _dp - 0.08, BLACK, SIDES)
	box(0, _w, 0.80, 0.84, 0.08, _dp - 0.08, STEEL)
	box(_w * 0.18, _w * 0.82, 0.70, 0.90, 0.03, _dp, c)
	inside(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(_w * 0.18, 0.90, _dp * 0.5)), func():
		turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.27, _w * 0.64), Vector2(0.0, _w * 0.64)], 14, c, 1.0, 1.0))
	detail(true)
	for q in 4:
		turned_out(_w * (0.28 + 0.147 * q), 0.80, _dp, [Vector2(0.03, 0), Vector2(0.025, 0.03), Vector2(0, 0.032)], 8, STEEL)
	rod(Vector3(_w * 0.28, 1.02, _dp * 0.5 + 0.28), Vector3(_w * 0.72, 1.02, _dp * 0.5 + 0.28), 0.012, STEEL, 6)
	detail(false)


func _am_patio() -> void:
	var c := Vector2(_w, _dp) * 0.5
	var frame := Color(0.25, 0.26, 0.24, K.STEEL / 255.0)
	turned(c.x, c.y, [Vector2(0.55, 0.70), Vector2(0.57, 0.72), Vector2(0.55, 0.74), Vector2(0.0, 0.74)], 14, GLASS)
	turned(c.x, c.y, [Vector2(0.24, 0.0), Vector2(0.22, 0.04), Vector2(0.03, 0.06), Vector2(0.03, 2.05)], 8, frame)
	turned(c.x, c.y, [Vector2(1.0, 1.85), Vector2(0.5, 2.10), Vector2(0.0, 2.25)], 8, Color(TOYS[rng.randi() % TOYS.size()].darkened(0.15), K.STRIPED / 255.0))
	var cloth := Color(0.70, 0.62, 0.46, K.CLOTH / 255.0)
	for turn in 4:
		inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5 + 0.4), Vector3(c.x, 0, c.y)), func():
			soft(-0.22, 0.22, 0.38, 0.43, 0.52, 0.92, 0.02, cloth)
			quad(Vector3(-0.22, 0.42, 0.90), Vector3(0.22, 0.42, 0.90), Vector3(0.22, 0.88, 0.98), Vector3(-0.22, 0.88, 0.98), Vector3.FORWARD, cloth, Vector2(0, 0), Vector2(0.44, 0), Vector2(0.44, 0.46), Vector2(0, 0.46))
			for x: float in [-0.22, 0.22]:
				rod(Vector3(x, 0, 0.55), Vector3(x, 0.60, 0.55), 0.012, frame, 4)
				rod(Vector3(x, 0, 0.95), Vector3(x, 0.88, 0.98), 0.012, frame, 4)
				rod(Vector3(x, 0.60, 0.55), Vector3(x, 0.62, 0.95), 0.014, frame, 4))
	bump(c.x - 0.45, c.x + 0.45, 0, 0.74, c.y - 0.45, c.y + 0.45)


func _am_mower() -> void:
	var c := Color(TOYS[[0, 3, 5][rng.randi() % 3]], K.ENAMEL / 255.0)
	soft(0.05, 0.75, 0.14, 0.30, 0.03, _dp - 0.03, 0.05, c)
	soft(0.25, 0.58, 0.30, 0.48, 0.15, _dp - 0.15, 0.06, BLACK)
	for x: float in [0.10, 0.70]:
		for z: float in [0.0, _dp - 0.05]:
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.10, z)), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.10, 0.05), Vector2(0.0, 0.05)], 10, DEEP))
	soft(0.72, 1.02, 0.18, 0.44, 0.10, _dp - 0.10, 0.06, Color(0.14, 0.14, 0.15, K.CLOTH / 255.0))
	for z: float in [0.08, _dp - 0.08]:
		rod(Vector3(0.66, 0.26, z), Vector3(_w, _h, z), 0.013, BLACK, 5)
	rod(Vector3(_w, _h, 0.08), Vector3(_w, _h, _dp - 0.08), 0.014, BLACK, 5)


# ------------------------------------------------------------------ the stock room

func _am_rack() -> void:
	for x: float in [0.0, _w - 0.08]:
		for z: float in [0.0, _dp - 0.08]:
			box(x, x + 0.08, 0, _h, z, z + 0.08, RACK_BLUE, SIDES)
		if not far:
			for k in 4:
				rod(Vector3(x + 0.04, 0.2 + k * 1.0, 0.04 if k % 2 == 0 else _dp - 0.04), Vector3(x + 0.04, 1.2 + k * 1.0, _dp - 0.04 if k % 2 == 0 else 0.04), 0.015, RACK_BLUE, 4)
	for k in 3:
		var y := 0.0 if k == 0 else 0.15 + k * 1.42
		if k > 0:
			for z: float in [0.0, _dp - 0.06]:
				box(0, _w, y - 0.12, y, z, z + 0.06, RACK_ORANGE)
		for q in 2:
			if rng.randf() < 0.14:
				continue
			var x := 0.12 + q * (_w - 0.2) * 0.5
			inside(Transform3D(Basis.IDENTITY, Vector3(x, y, 0.03)), func():
				_pallet_wood(0, 1.12, 0, _dp - 0.08)
				_boxes(0.02, 1.10, 0.125, rng.randf_range(0.75, 1.20), 0.02, _dp - 0.10, rng.randi_range(2, 3)))


func _am_pallet() -> void:
	_pallet_wood(0, _w, 0, _dp)
	_boxes(0.02, _w - 0.02, 0.125, _h, 0.02, _dp - 0.02, clampi(int(_h / 0.4), 2, 4))


func _am_uboat() -> void:
	box(0, _w, 0.16, 0.22, 0, _dp, AM_BLUE)
	for x: float in [0.0, _w - 0.04]:
		bar([Vector3(x + 0.02, 0.2, 0.06), Vector3(x + 0.02, _h, 0.06), Vector3(x + 0.02, _h, _dp - 0.06), Vector3(x + 0.02, 0.2, _dp - 0.06)], 0.016, AM_BLUE, 5)
		for z: float in [0.06, _dp - 0.10]:
			box(x, x + 0.04, 0, 0.16, z, z + 0.12, BLACK, SIDES)
	_boxes(0.06, _w - 0.06, 0.22, rng.randf_range(0.7, _h - 0.1), 0.04, _dp - 0.04, 3)


func _am_rolltainer() -> void:
	box(0, _w, 0.14, 0.18, 0, _dp, DARK_STEEL)
	for x: float in [0.05, _w - 0.12]:
		for z: float in [0.05, _dp - 0.12]:
			box(x, x + 0.05, 0, 0.14, z, z + 0.08, BLACK, SIDES)
	for x: float in [0.0, _w]:
		side(x, 0.18, _h, 0, _dp, WIRE, x > 0.0)
	front(0, _w, 0.18, _h, 0.0, WIRE)
	_boxes(0.04, _w - 0.04, 0.18, rng.randf_range(0.8, _h - 0.15), 0.04, _dp - 0.04, 3)


func _am_palletjack() -> void:
	var c := Color(0.86, 0.60, 0.10, K.ENAMEL / 255.0)
	for x: float in [0.04, _w - 0.20]:
		box(x, x + 0.16, 0.05, 0.11, 0.35, _dp, c)
	soft(0.08, _w - 0.08, 0.05, 0.55, 0.18, 0.40, 0.03, c)
	rod(Vector3(_w * 0.5, 0.45, 0.24), Vector3(_w * 0.5, 1.10, 0.06), 0.02, BLACK, 6)
	rod(Vector3(_w * 0.5 - 0.15, _h - 0.05, 0.04), Vector3(_w * 0.5 + 0.15, _h - 0.05, 0.04), 0.018, BLACK, 6)


func _am_baler() -> void:
	var c := Color(0.24, 0.42, 0.34, K.ENAMEL / 255.0)
	box(0, _w, 0, _h, 0, _dp - 0.06, c)
	box(0.12, _w - 0.12, 0.10, 1.0, _dp - 0.06, _dp, c.darkened(0.2))
	front(0.15, _w - 0.15, 1.05, _h * 0.82, _dp - 0.055, DEEP)
	_boxes(0.18, _w - 0.18, 1.05, 1.35, _dp - 0.40, _dp - 0.05, 1)
	box(_w - 0.10, _w, 1.1, 1.5, _dp - 0.06, _dp - 0.01, AM_SUN)
	turned(_w * 0.5, _dp * 0.4, [Vector2(0.12, _h), Vector2(0.12, _h + 0.4), Vector2(0.0, _h + 0.4)], 10, STEEL)


func _am_dockdoor() -> void:
	var n := 6
	for k in n:
		var y := _h * k / n
		soft(0.10, _w - 0.10, y + 0.005, y + _h / n - 0.005, 0.0, 0.07, 0.015, CASE_WHITE)
	for x: float in [0.0, _w - 0.10]:
		box(x, x + 0.10, 0, _h, 0, _dp, AM_SUN)
		for k in 6:
			box(x - 0.001, x + 0.101, 0.1 + k * 0.5, 0.33 + k * 0.5, 0, _dp + 0.001, BLACK, FRONT | LEFT | RIGHT)


func _am_coolerrack() -> void:
	for x: float in [0.0, _w - 0.03]:
		for z: float in [0.0, _dp - 0.03]:
			box(x, x + 0.03, 0, _h, z, z + 0.03, STEEL, SIDES)
	for k in 4:
		var y := 0.15 + k * 0.45
		box(0, _w, y - 0.03, y, 0, _dp, STEEL)
		_fill_shelf(0.04, _w - 0.04, y, 0.36, 0.02, _dp - 0.02, [[K.G_MILK], [K.G_DAIRY], [K.G_DELI], [K.G_MEAT]][rng.randi() % 4], 0.15)
