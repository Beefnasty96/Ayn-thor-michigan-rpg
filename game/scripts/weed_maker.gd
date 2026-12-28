class_name WeedMaker
extends VulvaleanMaker
## Builds the designs of FurnitureWeed, and the parts WeedExterior is made of. Knows everything the
## makers of the other chains do. A look's "theme" says whose shop it is and in which style (WeedShop.NIGHT
## to RAILCAR); restroom stalls and the like of McFatface's come out in its colours too.
##
## The prints (WeedSkins) are on a sheet of their own: W.of(layer) gives the colour that shows one.

const W = preload("res://scripts/weed_skins.gd")

const TERRACOTTA := Color(0.78, 0.40, 0.22, K.PLASTIC / 255.0)
const LEAF_GREEN := Color(0.26, 0.60, 0.24, K.PLASTIC / 255.0)
const LEAF_DARK := Color(0.12, 0.36, 0.18, K.PLASTIC / 255.0)
const LEAF_LIGHT := Color(0.46, 0.74, 0.28, K.PLASTIC / 255.0)
const SOOT := Color(0.12, 0.12, 0.13, K.ENAMEL / 255.0)
const JAR := Color(0.74, 0.82, 0.82, K.ENAMEL / 255.0)
const CASH := Color(0.44, 0.60, 0.40, K.CLOTH / 255.0)
const SHEET_STEEL := Color(0.72, 0.73, 0.74, K.BRUSHED / 255.0)
const HOSE := Color(0.10, 0.12, 0.13, K.PLASTIC / 255.0)
const PIPES := [Color(0.24, 0.62, 0.86), Color(0.36, 0.78, 0.44), Color(0.90, 0.44, 0.66), Color(0.96, 0.66, 0.22), Color(0.60, 0.42, 0.84), Color(0.86, 0.26, 0.24), Color(0.80, 0.88, 0.90)]
const PRODUCTS := [W.G_FLOWER, W.G_EDIBLE, W.G_PREROLL, W.G_VAPE, W.G_WAX, W.G_DRINK, W.G_GEAR]
## What the prints of packages are made of: a name in ItemKinds.GOODS.
const PACKS := {W.G_FLOWER: "w_flower", W.G_EDIBLE: "w_edibles", W.G_PREROLL: "w_prerolls", W.G_VAPE: "w_vapes", W.G_WAX: "w_wax", W.G_DRINK: "w_drinks", W.G_GEAR: "w_gear",
	W.G_FEED: "w_feed", W.GP_OPTICS: "gp_optics", W.GP_AMMO_A: "gp_ammo", W.GP_AMMO_B: "gp_ammo", W.GP_HUNT: "gp_hunt", W.GP_USED: "gp_used", W.GP_PLEDGES: "gp_used"}

## As McFatMaker.THEMES, for the four looks. "line" is the bright colour of edges and letters.
const WEED_LOOKS := [
	{"main": Color(0.20, 0.13, 0.28, K.PLASTIC / 255.0), "second": Color(0.96, 0.46, 0.10, K.PLASTIC / 255.0), "seat": Color(0.44, 0.18, 0.52, K.VELVET / 255.0),
		"seat2": Color(0.92, 0.42, 0.12, K.PEBBLED / 255.0), "table": Color(0.30, 0.22, 0.19, K.WALNUT / 255.0), "wood": Color(0.34, 0.24, 0.20, K.WALNUT / 255.0), "metal": Color(0.12, 0.12, 0.13, K.STEEL / 255.0),
		"line": Color(0.98, 0.52, 0.12, K.ENAMEL / 255.0)},
	{"main": Color(0.62, 0.20, 0.18, K.PLASTIC / 255.0), "second": Color(0.98, 0.72, 0.20, K.PLASTIC / 255.0), "seat": Color(0.90, 0.46, 0.16, K.CORDUROY / 255.0),
		"seat2": Color(0.52, 0.18, 0.42, K.PEBBLED / 255.0), "table": Color(0.74, 0.50, 0.28, K.OAK / 255.0), "wood": Color(0.62, 0.40, 0.24, K.OAK / 255.0), "metal": Color(0.30, 0.20, 0.16, K.STEEL / 255.0),
		"line": Color(0.98, 0.76, 0.24, K.ENAMEL / 255.0)},
	{"main": Color(0.16, 0.38, 0.24, K.BEAD / 255.0), "second": Color(0.90, 0.66, 0.20, K.PLASTIC / 255.0), "seat": Color(0.44, 0.24, 0.15, K.LEATHER / 255.0),
		"seat2": Color(0.20, 0.42, 0.28, K.PEBBLED / 255.0), "table": Color(0.58, 0.38, 0.22, K.OAK / 255.0), "wood": Color(0.48, 0.31, 0.19, K.OAK / 255.0), "metal": Color(0.14, 0.15, 0.14, K.STEEL / 255.0),
		"line": Color(0.94, 0.72, 0.24, K.ENAMEL / 255.0)},
	{"main": Color(0.70, 0.72, 0.72, K.RIBBED / 255.0), "second": Color(0.18, 0.46, 0.28, K.PLASTIC / 255.0), "seat": Color(0.18, 0.44, 0.28, K.TUFTED / 255.0),
		"seat2": Color(0.92, 0.72, 0.26, K.PEBBLED / 255.0), "table": Color(0.88, 0.88, 0.84, K.FORMICA / 255.0), "wood": Color(0.28, 0.48, 0.34, K.PLASTIC / 255.0), "metal": Color(0.74, 0.75, 0.76, K.ENAMEL / 255.0),
		"line": Color(0.94, 0.72, 0.24, K.ENAMEL / 255.0)},
]


func _t(key: String) -> Color:
	var n := int(_l.get("theme", 0))
	if n < WeedShop.NIGHT:
		return super(key) if key != "line" else YELLOW
	return WEED_LOOKS[(n - WeedShop.NIGHT) % WEED_LOOKS.size()][key]


## WeedShop.BLAZE or EXPRESS. (Pieces shown on their own have no shop: then any.)
func _brand() -> int:
	return clampi((int(_l.get("theme", 0)) - WeedShop.NIGHT) / 2, 0, 1) if int(_l.get("theme", 0)) >= WeedShop.NIGHT else int(_l.get("theme", 0)) % 2


## A print both chains have one of: given 420 Blaze It's, the right one.
func _own(layer: int) -> Color:
	return W.of(layer + (W.PX_FACE - W.BZ_FACE) * _brand())


# ------------------------------------------------------------------ signs, goods, leaves

## The name of the shop, five times as wide as high.
func shop_name(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	for q in 3:
		print_front(lerpf(x0, x1, q / 3.0), lerpf(x0, x1, (q + 1) / 3.0), y0, y1, z, _own(W.BZ_NAME_A + q))


## One of the four lines of a print of signs, four times as wide as high.
func line_sign(x0: float, x1: float, y0: float, y1: float, z: float, print_: Color, row: int) -> void:
	patch(x0, x1, y0, y1, z, print_, 0.0, 1.0, 1.0 - (row + 1) * 0.25, 1.0 - row * 0.25)


## The signs of departments: FLOWER, EDIBLES, PRE-ROLLS, VAPES, DABS & WAX, DRINKS, GEAR, CHECK IN,
## PICKUP, PAY HERE, LOUNGE, MERCH.
func dept(n: int, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	line_sign(x0, x1, y0, y1, z, W.of((W.BZ_DEPT_A if _brand() == 0 else W.PX_DEPT_A) + n / 4), n % 4)


## A shelf's worth of packages, y1 the top of the tallest. The print shows them four times as wide as high.
func packs(x0: float, x1: float, y0: float, y1: float, z: float, layer: int, bright := 1.0) -> void:
	var u := rng.randf()
	var since := _b.v.size()
	patch(x0, x1, y0, y1, z, W.of(layer, bright), u, u + (x1 - x0) / (y1 - y0) * 0.25, 0.0, 1.0)
	goods(PACKS.get(layer, "wares"), since, minf(x0, x1), maxf(x0, x1), 0, 0.25 / (y1 - y0))


## Packages with a body behind them, so that they are not flat from the side.
func stock(x0: float, x1: float, y: float, room: float, z0: float, z1: float, layer: int) -> void:
	var h := minf(room, 0.34)
	packs(x0, x1, y, y + h, z1, layer)
	flat(x0, x1, z0, z1 - 0.01, y + h * 0.55, SOOT)


## Jars of buds in a row: real ones, for where you get close.
func jar(x: float, y: float, z: float, r: float, h: float, lid := SOOT) -> void:
	thing("bud_jar")
	turned(x, z, [Vector2(r, y), Vector2(r, y + h * 0.80)], 8, W.of(W.BUDS))
	turned(x, z, [Vector2(r * 1.04, y + h * 0.80), Vector2(r * 1.0, y + h), Vector2(0.0, y + h)], 8, lid)
	done()


## A flat leaf of seven fingers lying in the plane of x and y, its stem at (x, y), r long. back: also seen from behind.
func leaf(x: float, y: float, z: float, r: float, c: Color, fingers := 7, wide := 0.13) -> void:
	for k in fingers:
		var e := k - (fingers - 1) / 2
		var a := e * 0.62
		var l: float = r * [1.0, 0.86, 0.62, 0.36][absi(e)]
		var d := Vector3(sin(a), cos(a), 0.0)
		var w: Vector3 = Vector3(cos(a), -sin(a), 0.0) * l * wide
		var p := Vector3(x, y, z)
		quad(p, p + d * l * 0.45 + w, p + d * l, p + d * l * 0.45 - w, Vector3.BACK, c.lightened(0.06 * (k % 2)), Vector2(0.5, 0), Vector2(1, 0.4), Vector2(0.5, 1), Vector2(0, 0.4))


## One leaf of a plant, hanging outwards from p in the direction a.
func _fan(p: Vector3, a: float, r: float, droop: float, c: Color, fingers: int) -> void:
	inside(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, droop), p), leaf.bind(0.0, 0.0, 0.0, r, c, fingers))


## A cannabis plant, its foot at (x, y, z): h tall, r wide. flower: how much of it is buds, 0..1.
func weed_plant(x: float, y: float, z: float, h: float, r: float, flower := 1.0, light := false) -> void:
	var foliage := W.of(W.LEAVES, rng.randf_range(0.80, 1.0))
	rod(Vector3(x, y, z), Vector3(x, y + h * 0.4, z), minf(0.02, h * 0.02), Color(0.42, 0.48, 0.24, K.PLASTIC / 255.0), 4)
	turned(x, z, [Vector2(r * 0.18, y + h * 0.16), Vector2(r * 0.74, y + h * 0.32), Vector2(r * 0.62, y + h * 0.55), Vector2(r * 0.28, y + h * 0.80), Vector2(0.0, y + h * 0.92)], 7, foliage)
	if flower > 0.0:
		var buds := W.of(W.COLA)
		turned(x, z, [Vector2(0.0, y + h * 0.60), Vector2(r * 0.17, y + h * 0.72), Vector2(r * 0.15, y + h * 0.88), Vector2(0.0, y + h)], 6, buds)
		if not light:
			for q in 4:
				var a := TAU * q / 4.0 + x * 3.0
				var p := Vector2(x + cos(a) * r * 0.48, z + sin(a) * r * 0.48)
				turned(p.x, p.y, [Vector2(0.0, y + h * 0.42), Vector2(r * 0.12, y + h * 0.52), Vector2(r * 0.10, y + h * 0.66), Vector2(0.0, y + h * 0.76)], 5, buds)
	detail(true)
	var n := 5 if light else 11
	for q in n:
		var a := q * 2.4 + z * 5.0
		var u := (q + 0.5) / n
		var c := LEAF_GREEN.lerp(LEAF_LIGHT, u * 0.6)
		_fan(Vector3(x + sin(a) * r * 0.40, y + h * lerpf(0.24, 0.78, u), z + cos(a) * r * 0.40), a, r * lerpf(0.90, 0.62, u), lerpf(1.45, 0.75, u), c, 5 if light else 7)
	detail(false)


## The man of Pothead Express: a flower pot with a face, and what grows out of his head. h: to the
## top of the leaves. wheels: ready to go.
func pothead_man(x: float, z: float, h: float, wheels := false) -> void:
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * h / 2.0), Vector3(x, 0, z)), func():
		var up := 0.22 if wheels else 0.0
		var ink := Color(0.09, 0.07, 0.08, K.PLASTIC / 255.0)
		if wheels:
			for q in 4:
				var p := Vector3(-0.34 if q < 2 else 0.34, 0.17, 0.24 if q % 2 == 0 else -0.24)
				inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), p), func(): turned(0.0, 0.0, [Vector2(0.0, -0.07), Vector2(0.17, -0.07), Vector2(0.17, 0.07), Vector2(0.0, 0.07)], 14, ink))
				inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), p), func(): turned(0.0, 0.0, [Vector2(0.0, -0.08), Vector2(0.07, -0.08), Vector2(0.07, 0.08), Vector2(0.0, 0.08)], 10, YELLOW))
		turned(0.0, 0.0, [Vector2(0.0, up), Vector2(0.36, up), Vector2(0.52, up + 0.86), Vector2(0.60, up + 0.86), Vector2(0.62, up + 1.08), Vector2(0.54, up + 1.08), Vector2(0.52, up + 0.98), Vector2(0.0, up + 0.98)], 22, TERRACOTTA)
		# Eyes half shut, and red.
		for sx: float in [-1.0, 1.0]:
			_ball(Vector3(sx * 0.18, up + 0.60, 0.385), 0.115, Color(0.96, 0.84, 0.80, K.PLASTIC / 255.0))
			_ball(Vector3(sx * 0.17, up + 0.575, 0.475), 0.045, ink)
			inside(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(sx * 0.18, up + 0.63, 0.40)), func():
				soft(-0.13, 0.13, 0.0, 0.10, -0.10, 0.125, 0.045, TERRACOTTA.lightened(0.08)))
		soft(-0.20, 0.20, up + 0.27, up + 0.36, 0.30, 0.455, 0.035, Color(0.40, 0.09, 0.09, K.PLASTIC / 255.0))
		soft(-0.05, 0.02, up + 0.325, up + 0.365, 0.40, 0.466, 0.010, WHITE)
		# Leaves for hair.
		for ring in 3:
			for q in 7 - ring * 2:
				var a := TAU * q / (7 - ring * 2) + ring * 0.5
				_fan(Vector3(sin(a) * 0.10, up + 0.98, cos(a) * 0.10), a, 0.80 - ring * 0.02, 0.95 - ring * 0.38, [LEAF_DARK, LEAF_GREEN, LEAF_LIGHT][ring], 7))


## The face of 420 Blaze It: a leaf as tall as a man, in sunglasses, on fire. h: to the tips of the flames.
func blazer_man(x: float, z: float, h: float) -> void:
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * h / 2.0), Vector3(x, 0, z)), func():
		var ink := Color(0.08, 0.07, 0.09, K.ENAMEL / 255.0)
		for turn in 2:
			inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3(0, 0, 0)), func():
				for q in 7:
					var a := (q - 3) * 0.36
					var l: float = [1.28, 1.05, 0.95, 0.72][absi(q - 3)]
					var c: Color = [Color(0.92, 0.26, 0.08), Color(0.98, 0.54, 0.10), Color(1.0, 0.80, 0.22)][q % 3]
					var p := Vector3(sin(a) * 0.3, 0.62, -0.05 + 0.004 * q)
					var d := Vector3(sin(a * 1.2), cos(a * 1.2), 0) * l
					var w := Vector3(cos(a), -sin(a), 0) * 0.24
					quad(p - w * 0.7, p + w * 0.7, p + d, p + d * 0.5 - w, Vector3.BACK, Color(c, K.PLASTIC / 255.0), Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 1), Vector2(0, 0.5))
				leaf(0.0, 0.60, 0.03, 1.22, LEAF_GREEN, 7, 0.21))
		soft(-0.045, 0.045, -0.05, 0.72, -0.04, 0.04, 0.02, LEAF_DARK)
		turned(0.0, 0.0, [Vector2(0.0, 0.40), Vector2(0.30, 0.50), Vector2(0.40, 0.72), Vector2(0.36, 0.96), Vector2(0.20, 1.10), Vector2(0.0, 1.14)], 18, LEAF_GREEN, 1.0, 0.62)
		# Shades, a grin, and what the smoke comes from.
		for sx: float in [-1.0, 1.0]:
			soft(sx * 0.17 - 0.135, sx * 0.17 + 0.135, 0.76, 0.93, 0.18, 0.30, 0.035, ink)
			rod(Vector3(sx * 0.29, 0.89, 0.24), Vector3(sx * 0.36, 0.91, 0.0), 0.016, ink, 5)
			box(sx * 0.17 - 0.09, sx * 0.17 - 0.02, 0.84, 0.90, 0.30, 0.303, Color(0.72, 0.76, 0.84, K.ENAMEL / 255.0), FRONT)
		soft(-0.05, 0.05, 0.87, 0.91, 0.24, 0.30, 0.015, ink)
		soft(-0.17, 0.17, 0.57, 0.625, 0.16, 0.262, 0.024, Color(0.12, 0.22, 0.10, K.PLASTIC / 255.0))
		rod(Vector3(0.08, 0.60, 0.24), Vector3(0.36, 0.64, 0.50), 0.030, PAPER, 8)
		_ball(Vector3(0.37, 0.642, 0.51), 0.040, W.of(W.GLOW_FIRE)))


## Whichever of the two belongs here.
func shop_mascot(x: float, z: float, h: float) -> void:
	if _brand() == WeedShop.BLAZE:
		blazer_man(x, z, h)
	else:
		pothead_man(x, z, h, rng.randf() < 0.5)


## A water pipe of blown glass.
func _pipe(x: float, y: float, z: float, h: float) -> void:
	thing("water_pipe")
	var c := _tone(St.pick(rng, PIPES), K.ENAMEL)
	var r := h * 0.17
	match rng.randi() % 3:
		0: turned(x, z, [Vector2(r, y), Vector2(r * 1.05, y + h * 0.06), Vector2(r * 1.15, y + h * 0.22), Vector2(r * 0.45, y + h * 0.40), Vector2(r * 0.42, y + h * 0.95), Vector2(r * 0.55, y + h)], 7, c)
		1: turned(x, z, [Vector2(r * 1.3, y), Vector2(r * 0.42, y + h * 0.36), Vector2(r * 0.42, y + h)], 7, c)
		_: turned(x, z, [Vector2(r, y), Vector2(r * 0.55, y + h * 0.05), Vector2(r * 0.55, y + h * 0.45), Vector2(r * 0.85, y + h * 0.52), Vector2(r * 0.55, y + h * 0.60), Vector2(r * 0.55, y + h)], 7, c)
	rod(Vector3(x, y + h * 0.14, z + r * 0.4), Vector3(x, y + h * 0.34, z + r * 1.9), r * 0.16, c.darkened(0.2), 4)
	turned(x, z + r * 1.9, [Vector2(r * 0.12, y + h * 0.32), Vector2(r * 0.42, y + h * 0.42)], 5, c.lightened(0.2))
	done()


## A pink lamp over plants, y its underside.
func _grow_lamp(x0: float, x1: float, y: float, z0: float, z1: float) -> void:
	box(x0, x1, y + 0.02, y + 0.07, z0, z1, SHEET_STEEL)
	var n := maxi(2, roundi((x1 - x0) / 0.3))
	for q in n:
		var x := lerpf(x0, x1, (q + 0.5) / n)
		box(x - 0.045, x + 0.045, y, y + 0.02, z0 + 0.03, z1 - 0.03, W.of(W.GLOW_PINK), BOTTOM | FRONT | BACK | LEFT | RIGHT)


# ------------------------------------------------------------------ the sales floor

func _till(x: float, y: float) -> void:
	soft(x - 0.17, x + 0.17, y, y + 0.07, 0.12, 0.44, 0.012, SOOT)
	inside(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.35), Vector3(x, y + 0.07, 0.24)), func():
		soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, SOOT)
		print_front(-0.155, 0.155, 0.015, 0.255, 0.002, W.of(W.TILL)))
	detail(true)
	soft(x + 0.24, x + 0.33, y, y + 0.05, 0.40, 0.54, 0.010, DARK_STEEL)
	# A jar for tips.
	turned(x - 0.28, 0.42, [Vector2(0.045, y), Vector2(0.05, y + 0.13)], 9, JAR)
	turned(x - 0.28, 0.42, [Vector2(0.044, y + 0.05), Vector2(0.0, y + 0.06)], 9, Color(0.46, 0.60, 0.42, K.CLOTH / 255.0))
	detail(false)


## The counter: glass in front with things to buy behind it, or closed with a till on it.
func _wd_counter() -> void:
	var z1 := _dp - 0.04
	var glass: bool = _d.has("goods")
	box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, SOOT, SIDES)
	box(0, _w, 0.10, 0.42 if glass else _h - 0.04, 0, z1, _t("main"), ALL & ~TOP)
	box(0, _w, 0.34, 0.39, z1, z1 + 0.006, _t("line"), FRONT | TOP | BOTTOM)
	if glass:
		flat(0, _w, 0, z1, 0.42, WHITE)
		box(0, _w, 0.42, _h, 0, 0.02, _t("wood"))
		for x: float in [0.0, _w - 0.02]:
			for z: float in [0.02, z1 - 0.02]:
				box(x, x + 0.02, 0.42, _h - 0.03, z, z + 0.02, _t("metal"), SIDES)
		var y := 0.42 + (_h - 0.45) * 0.5
		box(0.02, _w - 0.02, y - 0.008, y, 0.02, z1 - 0.06, GLASS)
		_show(String(_d.goods), 0.03, _w - 0.03, 0.42, y - 0.03, 0.05, z1 - 0.05)
		_show(String(_d.goods), 0.03, _w - 0.03, y, _h - 0.05, 0.05, z1 - 0.12)
		# A lamp under the edge of the top.
		box(0.02, _w - 0.02, _h - 0.045, _h - 0.03, z1 - 0.03, z1 - 0.01, LAMP, FRONT | BOTTOM)
		box(0, _w, _h - 0.03, _h, 0, z1, GLASS)
		box(0, _w, _h - 0.03, _h, z1, _dp, _t("line"))
		box(0, _w, _h - 0.03, _h + 0.002, 0, 0.16, _t("table"))
	else:
		soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, _t("table"))
		if _w > 0.8:
			print_front(_w * 0.5 - 0.20, _w * 0.5 + 0.20, 0.45, 0.85, z1 + 0.003, _own(W.BZ_FACE))
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.5), AABB(Vector3(0, 0.42, 0), Vector3(_w, _h - 0.42, _dp)))
		_container(parts[1], 1.0 - float(_opt("share", 0.5)), AABB(Vector3.ZERO, Vector3(_w, 0.42, _dp)))
	if _opt("till", false):
		_till(_w * 0.5, _h)
	elif not glass:
		detail(true)
		for k in 2:
			if rng.randf() < 0.7:
				soft(_w * (0.28 + 0.4 * k) - 0.10, _w * (0.28 + 0.4 * k) + 0.10, _h, _h + 0.26, 0.20, 0.32, 0.004, Color(0.80, 0.66, 0.46, K.CARDBOARD / 255.0) if _brand() == 1 else SOOT)
				print_front(_w * (0.28 + 0.4 * k) - 0.09, _w * (0.28 + 0.4 * k) + 0.09, _h + 0.03, _h + 0.22, 0.322, _own(W.BZ_BAG))
		detail(false)
	else:
		detail(true)
		if rng.randf() < 0.6:
			# Smell this one.
			jar(_w * rng.randf_range(0.25, 0.7), _h, 0.32, 0.05, 0.13, WHITE)
		if rng.randf() < 0.5:
			print_front(_w * 0.5 - 0.16, _w * 0.5 + 0.16, _h + 0.002, _h + 0.17, 0.14, W.of(W.CARDS))
		detail(false)


## Something behind glass, on a shelf at y0 with room up to y1.
func _show(what: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var high := y1 - y0
	match what:
		"jars":
			detail(true)
			var n := maxi(2, int((x1 - x0) / 0.15))
			for q in n:
				for r in 2:
					var x := lerpf(x0, x1, (q + 0.5) / n)
					jar(x, y0, lerpf(z0, z1, 0.30 + 0.48 * r), 0.052, minf(high, 0.17) * (1.0 if r == 0 else 0.72), WHITE if (q + r) % 3 == 0 else SOOT)
			# The cards at their feet.
			patch(x0, x1, y0, y0 + 0.06, z1 + 0.002, W.of(W.CARDS), 0.0, maxf(1.0, roundf((x1 - x0) / 0.6)), 0.74, 0.98)
			detail(false)
		"pipes":
			detail(true)
			var x := x0 + 0.08
			while x < x1 - 0.05:
				_pipe(x, y0, (z0 + z1) * 0.5, minf(high, rng.randf_range(0.16, 0.30)))
				x += rng.randf_range(0.12, 0.18)
			detail(false)
		_:
			var layer: int = {"edibles": W.G_EDIBLE, "vapes": W.G_VAPE, "prerolls": W.G_PREROLL, "wax": W.G_WAX, "gear": W.G_GEAR, "flower": W.G_FLOWER, "drinks": W.G_DRINK}[what]
			stock(x0, x1, y0, high, z0, z1 - 0.05, layer)
			if what in ["edibles", "vapes", "wax", "prerolls"]:
				packs(x0, x1, y0, y0 + high * 0.55, z1, layer)


func _wd_menu() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, SOOT)
	print_front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, _own(W.BZ_MENU_A + int(_l.get("page", rng.randi())) % 3))


## Where they look at your card and tell you to sit down.
func _wd_checkin() -> void:
	var z1 := _dp - 0.05
	box(0, _w, 0.0, 0.08, 0.03, z1 - 0.04, SOOT, SIDES)
	box(0, _w, 0.08, _h - 0.04, 0, z1, _t("main"), ALL & ~TOP)
	front(0.05, _w - 0.05, 0.14, _h - 0.12, z1 + 0.003, _t("wood"), true)
	dept(7, _w * 0.5 - 0.42, _w * 0.5 + 0.42, _h - 0.40, _h - 0.19, z1 + 0.008)
	soft(-0.02, _w + 0.02, _h - 0.04, _h, 0, _dp, 0.012, _t("table"))
	soft(_w * 0.30 - 0.2, _w * 0.30 + 0.2, _h + 0.10, _h + 0.38, 0.22, 0.25, 0.01, SOOT)
	box(_w * 0.30 - 0.03, _w * 0.30 + 0.03, _h, _h + 0.12, 0.22, 0.25, SOOT, SIDES)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(_w * 0.30, 0, 0.22)), func(): print_front(-0.18, 0.18, _h + 0.12, _h + 0.36, 0.002, W.of(W.TILL)))
	detail(true)
	_pile(_w * 0.62, _w * 0.62 + 0.22, _h, 0.12, 0.42, 0.03)
	# The scanner that says whether you are 21.
	soft(_w * 0.50, _w * 0.50 + 0.10, _h, _h + 0.12, _dp - 0.24, _dp - 0.12, 0.015, SOOT)
	box(_w * 0.50 + 0.01, _w * 0.50 + 0.09, _h + 0.05, _h + 0.10, _dp - 0.12, _dp - 0.117, W.of(W.GLOW_GREEN), FRONT)
	box(_w - 0.32, _w - 0.06, _h, _h + 0.26, _dp - 0.17, _dp - 0.15, _t("metal"))
	print_front(_w - 0.31, _w - 0.07, _h + 0.01, _h + 0.25, _dp - 0.148, _own(W.BZ_HOURS))
	detail(false)


## Shelves against the wall behind the counter.
func _wd_backbar() -> void:
	var jars: bool = _opt("jars", true)
	box(0, _w, 0, 0.86, 0, _dp, _t("main"), ALL & ~TOP)
	soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, _t("table"))
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], 0.45, AABB(Vector3(0, 0.90, 0), Vector3(_w, _h - 0.90, _dp)))
		_container(parts[1], 0.55, AABB(Vector3.ZERO, Vector3(_w, 0.90, _dp)))
	for q in maxi(2, int(_w / 0.55)):
		var n := maxi(2, int(_w / 0.55))
		var a := _w * q / n + 0.008
		var b := _w * (q + 1) / n - 0.008
		soft(a, b, 0.09, 0.84, _dp, _dp + 0.018, 0.006, _t("main"))
		detail(true)
		box(b - 0.06 if q % 2 == 0 else a + 0.05, b - 0.05 if q % 2 == 0 else a + 0.06, 0.56, 0.72, _dp + 0.018, _dp + 0.035, _t("line"))
		detail(false)
	box(0, _w, 0.90, _h, 0, 0.02, _t("wood"))
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.90, _h, 0, _dp * 0.62, _t("wood"), ALL & ~BACK, true)
	var levels := maxi(2, int((_h - 0.95) / 0.36))
	for q in levels:
		var y := lerpf(0.90, _h - 0.03, float(q) / levels)
		var room := (_h - 0.93) / levels - 0.03
		if q > 0:
			box(0.03, _w - 0.03, y - 0.025, y, 0.02, _dp * 0.62, _t("wood"))
			box(0.03, _w - 0.03, y - 0.024, y - 0.010, _dp * 0.62, _dp * 0.62 + 0.004, _t("line"), FRONT)
		if jars:
			var n := maxi(2, int((_w - 0.06) / 0.17))
			for k in n:
				if rng.randf() < 0.93:
					jar(lerpf(0.05, _w - 0.05, (k + 0.5) / n), y, _dp * 0.34, 0.066, minf(room, 0.25), WHITE if rng.randf() < 0.3 else SOOT)
		else:
			_show(St.pick(rng, ["pipes", "vapes", "edibles", "prerolls"]), 0.04, _w - 0.04, y, y + room, 0.04, _dp * 0.55)
	box(0, _w, _h - 0.03, _h, 0, _dp * 0.62, _t("wood"))


## Shelves for customers, with the department over them.
func _wd_shelf() -> void:
	var what: String = _d.goods
	var no: int = {"edibles": 1, "prerolls": 2, "vapes": 3, "wax": 4, "drinks": 5, "gear": 6, "flower": 0, "shirts": 11, "pipes": 6}[what]
	box(0, _w, 0, 0.12, 0, _dp, _t("main"))
	box(0, _w, 0.12, _h, 0, 0.03, _t("wood"))
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.12, _h - 0.02, 0.0, _dp - 0.06, _t("wood"), SIDES, true)
	var top := _h - 0.30
	if what == "shirts":
		patch(0.03, _w - 0.03, 0.12, top, _dp - 0.10, W.of(W.SHIRTS), 0.0, maxf(0.5, roundf(_w) * 0.5 + 0.5), 0.0, 1.0)
		box(0.03, _w - 0.03, top - 0.02, top, 0.03, _dp - 0.08, _t("wood"))
	else:
		var levels := 4
		for q in levels:
			var y := lerpf(0.12, top, float(q) / levels)
			var room := (top - 0.12) / levels
			if q > 0:
				box(0.03, _w - 0.03, y - 0.02, y, 0.03, _dp - 0.06, _t("wood"))
			box(0.03, _w - 0.03, y - 0.03, y + 0.012, _dp - 0.06, _dp - 0.05, _t("line"), FRONT | TOP)
			_show(what, 0.05, _w - 0.05, y, y + room - 0.05, 0.05, _dp - 0.10)
	box(0, _w, top, _h, 0, _dp - 0.04, _t("main"))
	var half := minf(_w * 0.5 - 0.04, 0.56)
	dept(no, _w * 0.5 - half, _w * 0.5 + half, top + 0.15 - half * 0.25, top + 0.15 + half * 0.25, _dp - 0.037)


## A table in the middle, things on show all round.
func _wd_island() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	box(0.06, _w - 0.06, 0.0, 0.08, 0.06, _dp - 0.06, SOOT, SIDES)
	box(0, _w, 0.08, _h - 0.05, 0, _dp, _t("wood"), ALL & ~TOP, true)
	soft(-0.02, _w + 0.02, _h - 0.05, _h, -0.02, _dp + 0.02, 0.012, _t("table"))
	for q in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * q), Vector3(x, 0, z)), func():
			box(-x + 0.04, x - 0.04, 0.16, _h - 0.12, z, z + 0.004, SOOT, FRONT)
			packs(-x + 0.06, x - 0.06, 0.18, _h - 0.16, z + 0.006, St.pick(rng, PRODUCTS)))
	match String(_opt("top", "jars")):
		"jars":
			for q in 6:
				jar(_w * (0.2 + 0.3 * (q % 3)), _h, _dp * (0.3 + 0.4 * (q / 3)), 0.075, rng.randf_range(0.20, 0.28), WHITE)
		"tower":
			for q in 3:
				var r := 0.34 - 0.09 * q
				turned(x, z, [Vector2(r, _h + 0.24 * q), Vector2(r, _h + 0.24 * q + 0.02), Vector2(0.0, _h + 0.24 * q + 0.02)], 14, _t("line"))
				rod(Vector3(x, _h + 0.24 * q, z), Vector3(x, _h + 0.24 * (q + 1), z), 0.02, _t("metal"), 6)
				for k in 7 - q * 2:
					var a := TAU * k / (7 - q * 2)
					_pipe(x + cos(a) * r * 0.75, _h + 0.24 * q + 0.02, z + sin(a) * r * 0.75, rng.randf_range(0.13, 0.19))
		_:
			thing("weed_plant")
			weed_plant(x, _h + 0.16, z, 0.62, 0.30)
			done()
			turned(x, z, [Vector2(0.13, _h), Vector2(0.18, _h + 0.20), Vector2(0.0, _h + 0.18)], 14, TERRACOTTA)
			# Under glass, they say. It is a rope.
			for q in 4:
				var p := Vector2(0.12 if q % 2 == 0 else _w - 0.12, 0.12 if q < 2 else _dp - 0.12)
				rod(Vector3(p.x, _h, p.y), Vector3(p.x, _h + 0.28, p.y), 0.012, _t("line"), 6)
			for y: float in [0.14, 0.26]:
				box(0.12, _w - 0.12, _h + y, _h + y + 0.012, 0.114, 0.126, RED)
				box(0.12, _w - 0.12, _h + y, _h + y + 0.012, _dp - 0.126, _dp - 0.114, RED)


func _wd_kiosk() -> void:
	var x := _w * 0.5
	soft(0.03, _w - 0.03, 0.0, 0.03, 0.02, _dp - 0.02, 0.012, DARK_STEEL)
	soft(x - 0.12, x + 0.12, 0.03, _h - 0.80, _dp * 0.35, _dp * 0.55, 0.03, _t("line"))
	soft(0, _w, _h - 0.86, _h, _dp * 0.40, _dp * 0.62, 0.02, SOOT)
	print_front(0.03, _w - 0.03, _h - 0.74, _h - 0.05, _dp * 0.62 + 0.003, _own(W.BZ_KIOSK))


func _wd_atm() -> void:
	soft(0, _w, 0, _h, 0, _dp * 0.72, 0.02, _t("main"))
	box(0.04, _w - 0.04, 0.78, 0.98, _dp * 0.72, _dp, DARK_STEEL)
	print_front(0.06, _w - 0.06, 1.02, 1.02 + (_w - 0.12) * 0.86, _dp * 0.72 + 0.003, W.of(W.ATM))
	box(0, _w, _h - 0.20, _h, 0, _dp * 0.80, W.of(W.GLOW_GREEN))
	detail(true)
	print_front(0.10, _w - 0.10, 0.20, 0.20 + _w - 0.20, _dp * 0.72 + 0.003, _own(W.BZ_FACE))
	for q in 9:
		box(_w * 0.5 - 0.07 + q % 3 * 0.05, _w * 0.5 - 0.03 + q % 3 * 0.05, 0.98, 0.99, _dp * 0.80 + q / 3 * 0.035, _dp * 0.80 + q / 3 * 0.035 + 0.025, WHITE, TOP | FRONT)
	detail(false)


## Ordered online, waiting behind little doors.
func _wd_lockers() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.02, _t("main"))
	var cols := maxi(2, int(_w / 0.36))
	var top := _h - 0.26
	for c in cols:
		for r in 4:
			var a := _w * c / cols + 0.01
			var b := _w * (c + 1) / cols - 0.01
			var y0 := 0.08 + (top - 0.08) * r / 4.0 + 0.008
			var y1 := 0.08 + (top - 0.08) * (r + 1) / 4.0 - 0.008
			soft(a, b, y0, y1, _dp - 0.02, _dp, 0.006, _t("second") if (c + r) % 3 == 0 else WHITE)
			detail(true)
			box(b - 0.06, b - 0.03, (y0 + y1) * 0.5 - 0.03, (y0 + y1) * 0.5 + 0.03, _dp, _dp + 0.012, SOOT)
			box(a + 0.03, a + 0.05, y1 - 0.05, y1 - 0.03, _dp, _dp + 0.004, W.of(W.GLOW_GREEN if rng.randf() < 0.6 else W.GLOW_FIRE), FRONT)
			detail(false)
	dept(8, _w * 0.5 - 0.44, _w * 0.5 + 0.44, _h - 0.24, _h - 0.02, _dp - 0.016)


## Drinks, chilled.
func _wd_cooler() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.02, SOOT, ALL & ~FRONT)
	box(0, _w, 0, 0.16, _dp - 0.03, _dp, SOOT, FRONT)
	box(0, _w, _h - 0.26, _h, _dp - 0.03, _dp, _t("main"), FRONT)
	dept(5, _w * 0.5 - minf(_w * 0.46, 0.44), _w * 0.5 + minf(_w * 0.46, 0.44), _h - 0.13 - minf(_w * 0.115, 0.11), _h - 0.13 + minf(_w * 0.115, 0.11), _dp + 0.003)
	front(0.03, _w - 0.03, 0.16, _h - 0.26, 0.04, WHITE)
	for q in 5:
		var y := 0.16 + (_h - 0.42) * q / 5.0
		box(0.03, _w - 0.03, y - 0.01, y, 0.04, _dp - 0.08, SHEET_STEEL)
		packs(0.04, _w - 0.04, y, y + (_h - 0.42) / 5.0 - 0.04, _dp - 0.10, W.G_DRINK, 1.0)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.16, _h - 0.26, _dp - 0.05, _dp, SOOT)
	box(0.03, 0.045, 0.2, _h - 0.3, _dp - 0.09, _dp - 0.07, LAMP)
	rod(Vector3(_w - 0.07, 0.80, _dp + 0.03), Vector3(_w - 0.07, 1.30, _dp + 0.03), 0.012, SHEET_STEEL, 6)


## Posts with a rope: stand here.
func _wd_rope() -> void:
	var n := maxi(2, roundi(_w / 0.9) + 1)
	for q in n:
		var x := lerpf(0.09, _w - 0.09, float(q) / (n - 1))
		turned(x, _dp * 0.5, [Vector2(0.14, 0.0), Vector2(0.13, 0.025), Vector2(0.025, 0.04), Vector2(0.025, 0.90), Vector2(0.04, 0.93), Vector2(0.0, 0.97)], 10, _t("line"))
		if q > 0:
			var a := lerpf(0.09, _w - 0.09, float(q - 1) / (n - 1))
			bar([Vector3(a, 0.88, _dp * 0.5), Vector3(lerpf(a, x, 0.25), 0.74, _dp * 0.5), Vector3((a + x) * 0.5, 0.69, _dp * 0.5), Vector3(lerpf(a, x, 0.75), 0.74, _dp * 0.5), Vector3(x, 0.88, _dp * 0.5)], 0.018, Color(_t("seat"), K.VELVET / 255.0), 6)


func _wd_mascot() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.44, 0.0), Vector2(0.44, 0.10), Vector2(0.0, 0.10)], 18, _t("line"))
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.10, 0)), func(): shop_mascot(_w * 0.5, _dp * 0.5, _h - 0.10))


func _wd_pot() -> void:
	var r := minf(_w, _dp) * 0.32
	var c := TERRACOTTA if _brand() == 1 else _t("line")
	turned(_w * 0.5, _dp * 0.5, [Vector2(r * 0.72, 0.0), Vector2(r, _h * 0.26), Vector2(r * 1.10, _h * 0.26), Vector2(r * 1.10, _h * 0.31), Vector2(r * 0.9, _h * 0.31), Vector2(r * 0.9, _h * 0.29), Vector2(0.0, _h * 0.29)], 14, c)
	weed_plant(_w * 0.5, _h * 0.29, _dp * 0.5, _h * 0.71, minf(_w, _dp) * 0.48, float(_opt("flower", 1.0)))


func _wd_poster() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, _t("metal"))
	print_front(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, _own(W.BZ_POSTER_A + rng.randi() % 3))


func _wd_mural() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.005, _t("wood"))
	patch(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, _own(W.BZ_MURAL), 0.0, maxf(1.0, roundf(_w / _h)), 0.0, 1.0)


func _wd_name() -> void:
	match String(_opt("type", "name")):
		"face":
			box(0, _w, 0, _h, 0, _dp - 0.005, _t("line"))
			print_front(0, _w, 0, _h, _dp, _own(W.BZ_FACE))
		"stack":
			box(0, _w, 0, _h, 0, _dp - 0.005, _t("line"))
			print_front(0, _w, 0, _h, _dp, _own(W.BZ_STACK))
		"neon":
			box(0, _w, 0, _h, 0, _dp - 0.02, SOOT)
			print_front(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, _own(W.BZ_NEON))
		_:
			box(0, _w, 0, _h, 0, _dp - 0.005, _t("line"))
			shop_name(0, _w, 0, _h, _dp)


## Small signs on the wall. print: their layer; row: one line of a print of four.
func _wd_sign() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.004, _t("metal"))
	var layer: int = {"license": W.LICENSE, "keepout": W.KEEP_OUT, "hours": -1, "staff": W.STAFF, "vault": W.STAFF, "grow": W.STAFF, "pay": -2, "lounge": -3}[_d.sign]
	match String(_d.sign):
		"hours": print_front(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, _own(W.BZ_HOURS))
		"pay": dept(9, 0.005, _w - 0.005, 0.005, _h - 0.005, _dp)
		"lounge": dept(10, 0.005, _w - 0.005, 0.005, _h - 0.005, _dp)
		"staff", "vault", "grow": line_sign(0.005, _w - 0.005, 0.005, _h - 0.005, _dp, W.of(layer), ["staff", "vault", "grow"].find(_d.sign))
		_: print_front(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, W.of(layer))


# ------------------------------------------------------------------ the lounge

func _wd_couch() -> void:
	var c := _t("seat")
	var a := 0.17
	soft(0, _w, 0.08, 0.26, 0.02, _dp - 0.04, 0.05, c)
	soft(0, _w, 0.10, _h, 0.0, 0.24, 0.09, c)
	for x: float in [0.0, _w - a]:
		soft(x, x + a, 0.08, 0.62, 0.0, _dp - 0.02, 0.07, c)
	var n := maxi(1, roundi((_w - 2 * a) / 0.68))
	for q in n:
		var x0 := lerpf(a, _w - a, float(q) / n)
		var x1 := lerpf(a, _w - a, float(q + 1) / n)
		soft(x0 + 0.005, x1 - 0.005, 0.24, 0.43, 0.20, _dp, 0.06, c.lightened(0.05))
		soft(x0 + 0.02, x1 - 0.02, 0.40, _h - 0.04, 0.16, 0.34, 0.07, c.lightened(0.08))
	detail(true)
	if rng.randf() < 0.7:
		inside(Transform3D(Basis(Vector3.BACK, 0.3), Vector3(a + 0.10, 0.44, 0.34)), func(): soft(0.0, 0.38, 0.0, 0.36, 0.0, 0.12, 0.05, _t("line")))
	detail(false)


func _wd_beanbag() -> void:
	var c := Color(_t("seat2") if rng.randf() < 0.5 else _t("seat"), K.CORDUROY / 255.0)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.72, 0.0), Vector2(1.0, 0.10), Vector2(0.98, 0.26), Vector2(0.74, _h * 0.55), Vector2(0.0, _h * 0.52)], 14, c, _w * 0.5, _dp * 0.5)
	turned(_w * 0.5, _dp * 0.26, [Vector2(0.75, 0.10), Vector2(0.78, _h * 0.55), Vector2(0.50, _h * 0.88), Vector2(0.0, _h)], 12, c, _w * 0.46, _dp * 0.26)


func _wd_lowtable() -> void:
	if _opt("spool", false):
		# A cable drum, as it has to be.
		turned(_w * 0.5, _dp * 0.5, [Vector2(1.0, 0.0), Vector2(1.0, 0.05), Vector2(0.46, 0.05), Vector2(0.46, _h - 0.06), Vector2(1.0, _h - 0.06), Vector2(1.0, _h), Vector2(0.0, _h)], 20, Color(0.66, 0.48, 0.30, K.PINE / 255.0), _w * 0.5, _dp * 0.5)
	else:
		soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, _t("table"))
		box(0.05, _w - 0.05, 0.12, 0.15, 0.05, _dp - 0.05, _t("wood"))
		for p in _corners(0.05):
			box(p.x - 0.025, p.x + 0.025, 0.0, _h - 0.05, p.y - 0.025, p.y + 0.025, _t("metal"), SIDES)
	detail(true)
	inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(_w * 0.42, _h, _dp * 0.5)), func():
		soft(-0.17, 0.17, 0.0, 0.018, -0.12, 0.12, 0.008, _t("line"))
		print_top(-0.155, 0.155, -0.105, 0.105, 0.0195, W.of(W.TRAY)))
	if rng.randf() < 0.7:
		_pipe(_w * 0.78, _h, _dp * 0.42, 0.30)
	turned(_w * 0.72, _dp * 0.74, [Vector2(0.06, _h), Vector2(0.065, _h + 0.03), Vector2(0.05, _h + 0.03), Vector2(0.045, _h + 0.01), Vector2(0.0, _h + 0.01)], 10, JAR)
	detail(false)


## Snacks. They sell a great many.
func _wd_munchies() -> void:
	soft(0, _w, 0, _h, 0, _dp - 0.03, 0.02, _t("main"))
	box(0.05, _w * 0.74, 0.44, _h - 0.30, _dp - 0.03, _dp - 0.026, SOOT, FRONT)
	for q in 4:
		var y := lerpf(0.46, _h - 0.30, q / 4.0)
		packs(0.07, _w * 0.72, y, y + (_h - 0.76) / 4.0 - 0.03, _dp - 0.024, St.pick(rng, [W.G_EDIBLE, W.G_DRINK, W.G_EDIBLE]))
		box(0.06, _w * 0.73, y - 0.015, y, _dp - 0.03, _dp - 0.018, _t("line"), FRONT | TOP)
	box(0.10, _w * 0.70, 0.18, 0.34, _dp - 0.03, _dp - 0.022, SOOT, FRONT)
	print_front(_w * 0.77, _w - 0.03, 1.05, 1.05 + _w * 0.20, _dp - 0.027, W.of(W.ATM))
	dept(1, 0.06, _w - 0.06, _h - 0.27, _h - 0.27 + (_w - 0.12) * 0.25, _dp - 0.026)


# ------------------------------------------------------------------ the packing room

## A steel table with work on it.
func _wd_bench() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.008, SHEET_STEEL)
	box(0.04, _w - 0.04, 0.22, 0.25, 0.04, _dp - 0.04, SHEET_STEEL)
	for p in _corners(0.04):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h - 0.04, p.y), 0.022, SHEET_STEEL, 7)
	# Tubs underneath.
	var x := 0.10
	while x < _w - 0.45:
		_tub_of(x, x + 0.40, 0.25, 0.25 + rng.randf_range(0.22, 0.32), 0.10, _dp - 0.10, rng.randf() < 0.5)
		x += 0.45
	detail(true)
	match String(_opt("work", "trim")):
		"trim":
			# Trays of buds, scissors, branches still to do.
			for q in 2:
				var a := _w * (0.10 + 0.46 * q)
				soft(a, a + _w * 0.34, _h, _h + 0.05, _dp * 0.42, _dp - 0.06, 0.012, SOOT)
				patch_top(a + 0.02, a + _w * 0.34 - 0.02, _dp * 0.42 + 0.02, _dp - 0.08, _h + 0.051, W.of(W.BUDS), (_w * 0.34) * 2.0, _dp)
				for k in 3:
					turned(a + _w * (0.06 + 0.11 * k), _dp * 0.24, [Vector2(0.0, _h + 0.02), Vector2(0.05, _h + 0.05), Vector2(0.03, _h + 0.10), Vector2(0.0, _h + 0.13)], 6, W.of(W.COLA), 1.7, 1.0)
		"scale":
			soft(_w * 0.5 - 0.16, _w * 0.5 + 0.16, _h, _h + 0.07, _dp * 0.30, _dp * 0.30 + 0.32, 0.012, SOOT)
			print_top(_w * 0.5 - 0.15, _w * 0.5 + 0.15, _dp * 0.30 + 0.01, _dp * 0.30 + 0.31, _h + 0.072, W.of(W.SCALE))
			for q in 5:
				jar(_w * (0.08 + 0.055 * q), _h, _dp * 0.3, 0.05, 0.16)
			packs(_w * 0.72, _w - 0.05, _h, _h + 0.22, _dp * 0.6, W.G_FLOWER)
			flat(_w * 0.72, _w - 0.05, _dp * 0.4, _dp * 0.6, _h + 0.12, SOOT)
		_:
			for q in 4:
				var a := _w * (0.12 + 0.22 * q)
				thing("shopping_bag")
				soft(a - 0.09, a + 0.09, _h, _h + 0.24, _dp * 0.45, _dp * 0.45 + 0.10, 0.004, Color(0.80, 0.66, 0.46, K.CARDBOARD / 255.0) if _brand() == 1 else SOOT)
				print_front(a - 0.08, a + 0.08, _h + 0.03, _h + 0.20, _dp * 0.45 + 0.102, _own(W.BZ_BAG))
				done()
			_pile(_w * 0.08, _w * 0.08 + 0.2, _h, 0.08, 0.30, 0.05)
	detail(false)


## A flat piece of a repeating print: u, v how many times it fits.
func patch_top(x0: float, x1: float, z0: float, z1: float, y: float, col: Color, u: float, v: float) -> void:
	var s := shift
	shift = Vector2.ZERO
	quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, col, Vector2(0, v), Vector2(u, v), Vector2(u, 0), Vector2.ZERO)
	shift = s


## A plastic tub, open and full of buds, or shut.
func _tub_of(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, full: bool) -> void:
	thing("bud_tub")
	box(x0, x1, y0, y1, z0, z1, Color(0.24, 0.26, 0.28, K.PLASTIC / 255.0), SIDES)
	if full:
		patch_top(x0, x1, z0, z1, y1 - 0.03, W.of(W.BUDS), (x1 - x0) * 1.6, (z1 - z0) * 1.6)
	else:
		soft(x0 - 0.01, x1 + 0.01, y1 - 0.02, y1 + 0.02, z0 - 0.01, z1 + 0.01, 0.01, _t("line"))
	done()


## Racks: of tubs, jars, boxes, or bottles of plant food.
func _wd_rack() -> void:
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.014, SHEET_STEEL, 6)
	var what: String = _d.goods
	var levels := 4
	for q in levels:
		var y := 0.14 + (_h - 0.30) * q / (levels - 1.0)
		var room := (_h - 0.30) / (levels - 1.0) - 0.07
		if q == levels - 1:
			room = 0.30
		flat(0, _w, 0, _dp, y, WIRE)
		box(0, _w, y - 0.03, y, _dp - 0.008, _dp, SHEET_STEEL, FRONT | BACK)
		match what:
			"tubs":
				var n := maxi(1, int(_w / 0.48))
				for k in n:
					if rng.randf() < 0.88:
						_tub_of(_w * k / n + 0.03, _w * (k + 1) / n - 0.03, y + 0.002, y + minf(room, rng.randf_range(0.24, 0.34)), 0.05, _dp - 0.04, rng.randf() < 0.55)
			"curing":
				var n := maxi(2, int(_w / 0.20))
				for k in n:
					if rng.randf() < 0.92:
						jar(_w * (k + 0.5) / n, y, _dp * 0.55, 0.082, minf(room, 0.27), _t("line") if rng.randf() < 0.3 else SOOT)
			"feed":
				stock(0.03, _w - 0.03, y, room, 0.06, _dp - 0.08, W.G_FEED)
			"cash":
				# Banks won't take it, so here it lies.
				var x := 0.06
				while x < _w - 0.16:
					if rng.randf() < 0.85:
						for r in rng.randi_range(2, 6):
							thing("cash_bundle")
							soft(x, x + 0.16, y + 0.022 * r, y + 0.022 * r + 0.020, _dp * 0.42, _dp * 0.42 + 0.075, 0.004, CASH)
							done()
					x += 0.19
			_:
				var x := 0.03
				while x < _w - 0.24:
					var w := minf(rng.randf_range(0.28, 0.44), _w - 0.03 - x)
					if rng.randf() < 0.86:
						_shop_box(x, x + w, y + 0.002, y + minf(room, rng.randf_range(0.20, 0.34)), 0.04, _dp - 0.03)
					x += w + 0.02


## A carton with the shop's name.
func _shop_box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	thing("carton")
	box(x0, x1, y0, y1, z0, z1, Color(0.72, 0.57, 0.39, K.CARDBOARD / 255.0), ALL & ~BOTTOM)
	var s := minf(x1 - x0, y1 - y0) * 0.38
	print_front((x0 + x1) * 0.5 - s, (x0 + x1) * 0.5 + s, (y0 + y1) * 0.5 - s, (y0 + y1) * 0.5 + s, z1 + 0.002, _own(W.BZ_BAG))
	done()


func _wd_boxes() -> void:
	var n := maxi(1, roundi(_w / 0.5))
	for q in n:
		var y := 0.0
		while y < _h - 0.14:
			var h := minf(rng.randf_range(0.24, 0.36), _h - y)
			var o := rng.randf_range(-0.015, 0.015)
			_shop_box(_w * q / n + 0.018 + o, _w * (q + 1) / n - 0.018 + o, y, y + h - 0.004, 0.02, _dp - 0.02 + o)
			y += h


# ------------------------------------------------------------------ the vault

func _wd_safe() -> void:
	var c := Color(0.20, 0.24, 0.23, K.STEEL / 255.0)
	soft(0, _w, 0, _h, 0, _dp - 0.10, 0.02, c)
	soft(0.05, _w - 0.05, 0.08, _h - 0.06, _dp - 0.10, _dp - 0.02, 0.015, c.lightened(0.10))
	box(0.05, _w - 0.05, _h - 0.20, _h - 0.17, _dp - 0.02, _dp - 0.017, _t("line"), FRONT)
	print_front(_w * 0.5 - 0.13, _w * 0.5 + 0.13, _h - 0.52, _h - 0.26, _dp - 0.017, _own(W.BZ_FACE))
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, _h * 0.48, _dp - 0.02)), func():
		turned(0.0, 0.0, [Vector2(0.06, 0.0), Vector2(0.05, 0.05), Vector2(0.0, 0.06)], 12, SHEET_STEEL)
		for q in 5:
			var a := TAU * q / 5.0
			rod(Vector3(0, 0.04, 0), Vector3(cos(a) * 0.19, 0.05, sin(a) * 0.19), 0.013, SHEET_STEEL, 6)
			_ball(Vector3(cos(a) * 0.19, 0.05, sin(a) * 0.19), 0.022, SOOT))
	for y: float in [0.28, _h - 0.30]:
		rod(Vector3(0.03, y - 0.09, _dp - 0.05), Vector3(0.03, y + 0.09, _dp - 0.05), 0.03, SHEET_STEEL, 8)


## The table where they count.
func _wd_count() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, _t("table"))
	for p in _corners(0.05):
		box(p.x - 0.03, p.x + 0.03, 0, _h - 0.04, p.y - 0.03, p.y + 0.03, _t("metal"), SIDES)
	box(0.05, _w - 0.05, _h - 0.18, _h - 0.05, 0.06, _dp - 0.04, _t("wood"))
	detail(true)
	soft(_w * 0.5 - 0.15, _w * 0.5 + 0.15, _h, _h + 0.24, 0.16, 0.42, 0.03, WHITE)
	box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, _h + 0.16, _h + 0.21, 0.42, 0.424, W.of(W.GLOW_GREEN), FRONT)
	for q in 12:
		var x := _w * (0.10 + 0.075 * (q % 3)) + (_w * 0.60 if q > 5 else 0.0)
		thing("cash_bundle")
		soft(x, x + 0.15, _h + 0.02 * (q % 4), _h + 0.02 * (q % 4) + 0.018, 0.14 + 0.10 * (q % 4), 0.215 + 0.10 * (q % 4), 0.004, CASH)
		done()
	detail(false)


# ------------------------------------------------------------------ growing

## A table of plants with a lamp over it.
func _wd_growbed() -> void:
	var y := 0.62
	box(0, _w, y - 0.16, y, 0, _dp, WHITE, SIDES | BOTTOM)
	patch_top(0.02, _w - 0.02, 0.02, _dp - 0.02, y - 0.03, W.of(W.SOIL), _w * 2.0, _dp * 2.0)
	for p in _corners(0.05):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, y - 0.16, p.y), 0.022, SHEET_STEEL, 7)
	var tall := _h - y - 0.42
	var nx := maxi(2, roundi(_w / 0.52))
	var nz := maxi(1, roundi(_dp / 0.55))
	for q in nx:
		for r in nz:
			var h := tall * rng.randf_range(0.80, 1.0)
			thing("weed_plant")
			weed_plant(_w * (q + 0.5) / nx, y - 0.03, _dp * (r + 0.5) / nz, h, 0.29, float(_opt("flower", 1.0)), true)
			done()
	for x: float in [0.06, _w - 0.06]:
		rod(Vector3(x, y, 0.04), Vector3(x, _h, 0.04), 0.014, SHEET_STEEL, 6)
		rod(Vector3(x, _h - 0.02, 0.04), Vector3(x, _h - 0.02, _dp * 0.8), 0.012, SHEET_STEEL, 5)
	_grow_lamp(0.10, _w - 0.10, _h - 0.14, _dp * 0.22, _dp * 0.78)
	detail(true)
	rod(Vector3(0.0, y + 0.02, _dp - 0.03), Vector3(_w, y + 0.02, _dp - 0.03), 0.010, HOSE, 5)
	rod(Vector3(0.03, 0.0, 0.03), Vector3(0.03, y + 0.02, 0.03), 0.012, HOSE, 5)
	detail(false)


## Three shelves of cuttings, each with its own light.
func _wd_clones() -> void:
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.014, SHEET_STEEL, 6)
	for q in 3:
		var y := 0.24 + (_h - 0.30) * q / 3.0
		box(0, _w, y - 0.05, y, 0, _dp, SOOT)
		patch_top(0.02, _w - 0.02, 0.02, _dp - 0.02, y + 0.004, W.of(W.SOIL), _w * 2.0, _dp * 2.0)
		_grow_lamp(0.05, _w - 0.05, y + (_h - 0.30) / 3.0 - 0.13, _dp * 0.25, _dp * 0.75)
		var n := int(_w / 0.17)
		for k in n:
			for r in 2:
				var p := Vector3(_w * (k + 0.5) / n, y + 0.01, _dp * (0.30 + 0.42 * r))
				turned(p.x, p.z, [Vector2(0.0, p.y + 0.02), Vector2(0.055, p.y + 0.07), Vector2(0.0, p.y + 0.15)], 5, W.of(W.LEAVES))
				detail(true)
				_fan(p + Vector3(0, 0.08, 0), k * 1.9 + r * PI, 0.11, 0.9, LEAF_LIGHT, 5)
				detail(false)


## A tent of black cloth, zipped open.
func _wd_tent() -> void:
	var c := Color(0.13, 0.13, 0.15, K.CLOTH / 255.0)
	box(0, _w, 0, _h, 0, _dp, c, ALL & ~FRONT)
	box(0.0, _w * 0.16, 0, _h, _dp - 0.01, _dp, c, FRONT)
	box(_w * 0.84, _w, 0, _h, _dp - 0.01, _dp, c, FRONT)
	box(0, _w, _h - 0.22, _h, _dp - 0.01, _dp, c, FRONT)
	box(_w * 0.16, _w * 0.84, 0, 0.10, _dp - 0.01, _dp, c, FRONT)
	# Silver inside.
	front(0.02, _w - 0.02, 0.0, _h - 0.02, 0.02, SHEET_STEEL)
	flat(0.02, _w - 0.02, 0.02, _dp - 0.02, 0.05, SHEET_STEEL)
	_grow_lamp(_w * 0.2, _w * 0.8, _h - 0.45, _dp * 0.25, _dp * 0.75)
	for q in 2:
		var x := _w * (0.33 + 0.34 * q)
		turned(x, _dp * 0.5, [Vector2(0.13, 0.05), Vector2(0.16, 0.34), Vector2(0.0, 0.33)], 10, SOOT)
		thing("weed_plant")
		weed_plant(x, 0.33, _dp * 0.5, _h - 0.95, _w * 0.22, 1.0, true)
		done()
	rod(Vector3(_w * 0.17, 0.15, _dp + 0.005), Vector3(_w * 0.17, _h - 0.24, _dp + 0.005), 0.02, c.lightened(0.10), 6)


func _wd_tank() -> void:
	var r := minf(_w, _dp) * 0.5
	turned(_w * 0.5, _dp * 0.5, [Vector2(r, 0.0), Vector2(r, _h * 0.88), Vector2(r * 0.5, _h * 0.97), Vector2(r * 0.42, _h), Vector2(0.0, _h)], 18, Color(0.24, 0.44, 0.60, K.PLASTIC / 255.0))
	turned(_w * 0.5, _dp * 0.5, [Vector2(r * 1.012, _h * 0.40), Vector2(r * 1.012, _h * 0.44)], 18, SHEET_STEEL)
	detail(true)
	bar([Vector3(_w * 0.5, 0.12, _dp * 0.5 + r), Vector3(_w * 0.5, 0.12, _dp * 0.5 + r + 0.05), Vector3(_w * 0.9, 0.03, _dp * 0.5 + r + 0.05)], 0.016, HOSE, 6)
	detail(false)


func _wd_fan() -> void:
	var y := _h - _w * 0.5
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.20, 0.0), Vector2(0.19, 0.03), Vector2(0.022, 0.05), Vector2(0.022, y)], 12, SOOT)
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, y, _dp * 0.42)), func():
		turned(0.0, 0.0, [Vector2(_w * 0.48, 0.0), Vector2(_w * 0.50, 0.05), Vector2(_w * 0.48, 0.12)], 16, SOOT)
		turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(_w * 0.47, 0.01)], 16, WIRE)
		turned(0.0, 0.0, [Vector2(0.07, -0.10), Vector2(0.07, 0.10), Vector2(0.0, 0.13)], 10, _t("line"))
		for q in 4:
			var a := TAU * q / 4.0
			var d := Vector3(cos(a), 0, sin(a))
			var w := Vector3(-sin(a), 0.35, cos(a)) * 0.07
			quad(Vector3(0, 0.07, 0) - w * 0.4, d * _w * 0.42 + Vector3(0, 0.07, 0) - w, d * _w * 0.42 + Vector3(0, 0.07, 0) + w, Vector3(0, 0.07, 0) + w * 0.4, Vector3.UP, SHEET_STEEL, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1)))


## Branches hung up on wires.
func _wd_drying() -> void:
	for p in _corners(0.03):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.018, SHEET_STEEL, 6)
	var rows := 2 if _dp > 0.55 else 1
	for q in 2:
		var y1 := _h * (0.52 + 0.46 * q)
		for r in rows:
			var z := _dp * (r + 0.6) / (rows + 0.2)
			rod(Vector3(0.0, y1, z), Vector3(_w, y1, z), 0.008, SHEET_STEEL, 4)
			var x := 0.10 + 0.05 * r
			while x < _w - 0.06:
				var l := rng.randf_range(0.34, _h * 0.42)
				thing("drying_branch")
				turned(x, z, [Vector2(0.0, y1 - l), Vector2(0.045, y1 - l * 0.85), Vector2(0.075, y1 - l * 0.55), Vector2(0.05, y1 - l * 0.18), Vector2(0.008, y1)], 6, W.of(W.COLA, rng.randf_range(0.55, 0.85)))
				done()
				x += rng.randf_range(0.13, 0.19)
	# A cloth with more of them at the back.
	patch(0.02, _w - 0.02, 0.10, _h - 0.02, 0.012, W.of(W.DRYING, 0.9), 0.0, maxf(1.0, _w / _h), 0.0, 1.0)


## Dehumidifier, feed mixer: a box with a hose.
func _wd_machine() -> void:
	soft(0, _w, 0.05, _h, 0, _dp, 0.03, WHITE)
	box(0.05, _w - 0.05, 0.0, 0.06, 0.04, _dp - 0.04, SOOT, SIDES)
	for q in 6:
		box(0.06, _w - 0.06, _h * 0.35 + 0.05 * q, _h * 0.35 + 0.05 * q + 0.022, _dp, _dp + 0.004, SOOT, FRONT)
	box(_w * 0.5 - 0.07, _w * 0.5 + 0.07, _h - 0.14, _h - 0.07, _dp, _dp + 0.004, W.of(W.GLOW_GREEN), FRONT)
	detail(true)
	bar([Vector3(_w, 0.16, _dp * 0.4), Vector3(_w + 0.05, 0.06, _dp * 0.4), Vector3(_w + 0.05, 0.02, _dp * 0.9)], 0.014, HOSE, 5)
	detail(false)


## Sacks of soil.
func _wd_soil() -> void:
	var y := 0.0
	var n := 0
	while y < _h - 0.08:
		var o := rng.randf_range(-0.02, 0.02)
		thing("soil_bag")
		soft(0.03 + o, _w - 0.03 + o, y, y + 0.13, 0.02, _dp - 0.02, 0.05, Color(0.30, 0.24, 0.20, K.PLASTIC / 255.0) if n % 2 == 0 else Color(0.22, 0.42, 0.24, K.PLASTIC / 255.0))
		front(0.14 + o, _w - 0.14 + o, y + 0.04, y + 0.09, _dp - 0.018, _t("line"))
		done()
		y += 0.125
		n += 1
