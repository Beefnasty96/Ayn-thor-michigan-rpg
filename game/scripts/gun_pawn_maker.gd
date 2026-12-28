class_name GunPawnMaker
extends HospitalMaker
## Builds the designs of FurnitureGunPawn, and the parts GunPawnExterior is made of: guns, all that people
## pawn, and the eight characters on the signs. A look's "theme" says whose shop it is (GunPawn.FIRST +
## the chain). Knows everything the makers of the other chains do.

const PRINTS_EACH := 12               ## prints of each chain: W.GA_FACE and so on are the first chain's
const GUNMETAL := Color(0.13, 0.13, 0.145, K.STEEL / 255.0)
const POLYMER := Color(0.10, 0.10, 0.105, K.PLASTIC / 255.0)
const FUR := Color(0.42, 0.26, 0.15, K.VELVET / 255.0)
const FUR_LIGHT := Color(0.76, 0.56, 0.36, K.VELVET / 255.0)
const HUNTER := Color(0.96, 0.42, 0.06, K.CLOTH / 255.0)
const PEACH := Color(0.93, 0.70, 0.55, K.PLASTIC / 255.0)
const SILVER_HAIR := Color(0.80, 0.80, 0.84, K.PEBBLED / 255.0)
const FROCK := Color(0.90, 0.46, 0.62, K.CLOTH / 255.0)
const LACE := Color(0.96, 0.93, 0.94, K.CLOTH / 255.0)
const CANDY_RED := Color(0.82, 0.07, 0.12, K.ENAMEL / 255.0)
const CANDY_WHITE := Color(0.96, 0.95, 0.93, K.ENAMEL / 255.0)
const MINTY := Color(0.60, 0.90, 0.76, K.ENAMEL / 255.0)
const CONTINENTAL := Color(0.12, 0.20, 0.42, K.CLOTH / 255.0)
const SHINY := Color(0.84, 0.86, 0.89, K.ENAMEL / 255.0)
const SHRIMP := Color(0.97, 0.52, 0.34, K.PLASTIC / 255.0)
const SHRIMP_DARK := Color(0.86, 0.36, 0.22, K.PLASTIC / 255.0)
const LAGOON := Color(0.08, 0.46, 0.54, K.ENAMEL / 255.0)
const ROTTEN := Color(0.40, 0.70, 0.22, K.PLASTIC / 255.0)
const NAIL := Color(0.30, 0.34, 0.14, K.PLASTIC / 255.0)
const DIRT := Color(0.30, 0.21, 0.14, K.PEBBLED / 255.0)
const GRAVE := Color(0.54, 0.54, 0.58, K.GRANITE / 255.0)
const IVORY_PAWN := Color(0.95, 0.92, 0.84, K.ENAMEL / 255.0)
const HOT_PINK := Color(0.96, 0.16, 0.52, K.ENAMEL / 255.0)
const WINE_RED := Color(0.46, 0.04, 0.14, K.VELVET / 255.0)
const SLIME := Color(0.46, 0.78, 0.18, K.ENAMEL / 255.0)
const SLIME_DARK := Color(0.30, 0.56, 0.12, K.ENAMEL / 255.0)
const HAT_LEATHER := Color(0.44, 0.27, 0.14, K.LEATHER / 255.0)
const REAL_GOLD := Color(0.96, 0.74, 0.22, K.ENAMEL / 255.0)
const LODGE_WOOD := Color(0.40, 0.26, 0.15, K.PINE / 255.0)
const COFFIN_WOOD := Color(0.28, 0.16, 0.11, K.MAHOGANY / 255.0)
const GUN_WOODS := [Color(0.36, 0.20, 0.10, K.WALNUT / 255.0), Color(0.46, 0.28, 0.14, K.OAK / 255.0), Color(0.30, 0.17, 0.10, K.WALNUT / 255.0), Color(0.52, 0.30, 0.15, K.CHERRY / 255.0)]

## As WeedMaker.WEED_LOOKS, one for each chain.
const GP_LOOKS := [
	# Right to Bare Arms: logs, antlers, orange vests.
	{"main": Color(0.46, 0.29, 0.17, K.PINE / 255.0), "second": Color(0.94, 0.44, 0.08, K.PLASTIC / 255.0), "seat": Color(0.40, 0.24, 0.14, K.LEATHER_WORN / 255.0),
		"seat2": Color(0.62, 0.20, 0.14, K.PLAID / 255.0), "table": Color(0.62, 0.41, 0.22, K.PINE / 255.0), "wood": Color(0.50, 0.32, 0.18, K.PINE / 255.0), "metal": Color(0.15, 0.13, 0.12, K.STEEL / 255.0),
		"line": Color(0.95, 0.47, 0.08, K.ENAMEL / 255.0)},
	# Granny Get Your Gun: her own living room.
	{"main": Color(0.92, 0.64, 0.74, K.BEAD / 255.0), "second": Color(0.62, 0.40, 0.66, K.PLASTIC / 255.0), "seat": Color(0.90, 0.72, 0.78, K.FLOWERS / 255.0),
		"seat2": Color(0.74, 0.62, 0.84, K.QUILT / 255.0), "table": Color(0.95, 0.93, 0.90, K.PAINT / 255.0), "wood": Color(0.94, 0.90, 0.86, K.PAINT / 255.0), "metal": Color(0.88, 0.84, 0.82, K.ENAMEL / 255.0),
		"line": Color(0.80, 0.24, 0.46, K.ENAMEL / 255.0)},
	# The Second Amendmint: a candy store of 1776.
	{"main": Color(0.56, 0.86, 0.72, K.PLASTIC / 255.0), "second": Color(0.82, 0.08, 0.13, K.PLASTIC / 255.0), "seat": Color(0.80, 0.10, 0.14, K.TUFTED / 255.0),
		"seat2": Color(0.92, 0.93, 0.90, K.PEBBLED / 255.0), "table": Color(0.95, 0.96, 0.94, K.FORMICA / 255.0), "wood": Color(0.92, 0.95, 0.92, K.PAINT / 255.0), "metal": Color(0.12, 0.40, 0.32, K.STEEL / 255.0),
		"line": Color(0.84, 0.08, 0.13, K.ENAMEL / 255.0)},
	# The Compensator: a truck show.
	{"main": Color(0.11, 0.11, 0.12, K.TREAD / 255.0), "second": Color(0.86, 0.12, 0.08, K.PLASTIC / 255.0), "seat": Color(0.12, 0.12, 0.13, K.TUFTED / 255.0),
		"seat2": Color(0.80, 0.12, 0.08, K.TUFTED / 255.0), "table": Color(0.18, 0.18, 0.19, K.TREAD / 255.0), "wood": Color(0.16, 0.16, 0.17, K.PLASTIC / 255.0), "metal": Color(0.80, 0.82, 0.85, K.ENAMEL / 255.0),
		"line": Color(0.98, 0.50, 0.08, K.ENAMEL / 255.0)},
	# The Prawn Shop: a boat shed.
	{"main": Color(0.10, 0.44, 0.52, K.BEAD / 255.0), "second": Color(0.96, 0.52, 0.34, K.PLASTIC / 255.0), "seat": Color(0.94, 0.94, 0.90, K.STRIPED / 255.0),
		"seat2": Color(0.96, 0.54, 0.38, K.PEBBLED / 255.0), "table": Color(0.70, 0.62, 0.50, K.OLD_WOOD / 255.0), "wood": Color(0.68, 0.64, 0.56, K.OLD_WOOD / 255.0), "metal": Color(0.88, 0.70, 0.34, K.BRUSHED / 255.0),
		"line": Color(0.97, 0.54, 0.36, K.ENAMEL / 255.0)},
	# Pawn of the Dead: a crypt.
	{"main": Color(0.24, 0.17, 0.32, K.OLD_WOOD / 255.0), "second": Color(0.46, 0.76, 0.24, K.PLASTIC / 255.0), "seat": Color(0.26, 0.14, 0.34, K.VELVET / 255.0),
		"seat2": Color(0.36, 0.50, 0.28, K.LEATHER_WORN / 255.0), "table": Color(0.42, 0.41, 0.44, K.GRANITE / 255.0), "wood": Color(0.24, 0.18, 0.18, K.OLD_WOOD / 255.0), "metal": Color(0.17, 0.18, 0.18, K.HAMMERED / 255.0),
		"line": Color(0.50, 0.82, 0.26, K.ENAMEL / 255.0)},
	# Pawnography: a theater nobody admits to going to, for a leaf blower.
	{"main": Color(0.15, 0.10, 0.14, K.PLASTIC / 255.0), "second": Color(0.94, 0.16, 0.50, K.PLASTIC / 255.0), "seat": Color(0.62, 0.05, 0.18, K.TUFTED / 255.0),
		"seat2": Color(0.86, 0.12, 0.46, K.VELVET / 255.0), "table": Color(0.12, 0.09, 0.11, K.FORMICA / 255.0), "wood": Color(0.24, 0.10, 0.13, K.MAHOGANY / 255.0), "metal": Color(0.94, 0.74, 0.28, K.ENAMEL / 255.0),
		"line": Color(0.98, 0.22, 0.58, K.ENAMEL / 255.0)},
	# Hock-a-Loogie: a saloon.
	{"main": Color(0.52, 0.34, 0.20, K.PLANKS / 255.0), "second": Color(0.46, 0.68, 0.20, K.PLASTIC / 255.0), "seat": Color(0.48, 0.28, 0.15, K.LEATHER / 255.0),
		"seat2": Color(0.66, 0.16, 0.12, K.CLOTH / 255.0), "table": Color(0.46, 0.28, 0.16, K.OLD_WOOD / 255.0), "wood": Color(0.56, 0.36, 0.21, K.OLD_WOOD / 255.0), "metal": Color(0.72, 0.55, 0.26, K.BRUSHED / 255.0),
		"line": Color(0.86, 0.62, 0.22, K.ENAMEL / 255.0)},
]


func _t(key: String) -> Color:
	var n := int(_l.get("theme", 0)) - GunPawn.FIRST
	return GP_LOOKS[n % GP_LOOKS.size()][key] if n >= 0 else super(key)


## Which of the eight chains this is for. (Pieces shown on their own have no shop: then any that suits.)
func _chain() -> int:
	var n := int(_l.get("theme", 0))
	return (n - GunPawn.FIRST) % GunPawn.NAMES.size() if n >= GunPawn.FIRST else n % GunPawn.NAMES.size()


## A print every chain has one of: given Right to Bare Arms', the right one.
func _mine(layer: int, bright := 1.0) -> Color:
	return W.of(layer + PRINTS_EACH * _chain(), bright)


## The name of the shop, five times as wide as high.
func gp_name(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	for q in 3:
		print_front(lerpf(x0, x1, q / 3.0), lerpf(x0, x1, (q + 1) / 3.0), y0, y1, z, _mine(W.GA_NAME_A + q))


## A sign of a department, eight times as wide as high. Gun stores: long guns, handguns, ammo, range, gunsmith,
## checkout, outdoors, classes; pawn shops: jewelry, loans, electronics, tools, music, checkout, oddities, gold.
func gp_dept(n: int, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	patch(x0, x1, y0, y1, z, _mine(W.GA_DEPT), 0.0, 1.0, 1.0 - (n + 1) * 0.125, 1.0 - n * 0.125)


## A sheet over and over, each time `size` high and wide.
func gp_sheet(x0: float, x1: float, y0: float, y1: float, z: float, layer: int, size: Vector2, u := 0.0, v := 0.0) -> void:
	patch(x0, x1, y0, y1, z, W.of(layer), u, u + (x1 - x0) / size.x, v, v + (y1 - y0) / size.y)


# ------------------------------------------------------------------ round things

## An egg of any proportions.
func orb(c: Vector3, r: Vector3, col: Color, sides := 12, rings := 7) -> void:
	var profile := []
	for q in rings + 1:
		var a := PI * q / rings - PI * 0.5
		profile.append(Vector2(cos(a) * r.x, c.y + sin(a) * r.y))
	turned(c.x, c.z, profile, sides, col, 1.0, r.z / r.x)


## The part of a sphere above (or below) a height, as a share of its radius.
func dome(c: Vector3, r: float, from: float, col: Color, sides := 14, sz := 1.0) -> void:
	var profile := []
	for q in 6:
		var a := lerpf(asin(clampf(from, -1.0, 1.0)), PI * 0.5, q / 5.0)
		profile.append(Vector2(cos(a) * r, c.y + sin(a) * r))
	turned(c.x, c.z, profile, sides, col, 1.0, sz)


## Something round from a to b, r0 thick at one end and r1 at the other, both ends rounded.
func limb(a: Vector3, b: Vector3, r0: float, r1: float, col: Color, sides := 9) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		return
	inside(_space_along(a, d / l), func():
		turned(0.0, 0.0, [Vector2(0.0, -r0 * 0.9), Vector2(r0 * 0.7, -r0 * 0.6), Vector2(r0, 0.0), Vector2(r1, l), Vector2(r1 * 0.7, l + r1 * 0.6), Vector2(0.0, l + r1 * 0.9)], sides, col))


## A space whose y goes along d from a point.
static func _space_along(a: Vector3, d: Vector3) -> Transform3D:
	var side_ := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side_, d, side_.cross(d)), a)


## A disc or a wheel standing up and facing you, its middle at c, from z to z + deep.
func disc(c: Vector3, r: float, deep: float, col: Color, sides := 20) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c), func():
		turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, deep), Vector2(0.0, deep)], sides, col))


## A ring standing up and facing you.
func hoop(c: Vector3, r: float, thick: float, col: Color, sides := 14, round_ := 5) -> void:
	var pts := []
	for q in sides + 1:
		var a := TAU * q / sides
		pts.append(c + Vector3(cos(a) * r, sin(a) * r, 0))
	bar(pts, thick, col, round_)


# ------------------------------------------------------------------ guns

## A long gun lying along x with its butt at 0 and its muzzle at `l`, the barrel's middle at y 0.
## kind: 0 hunting rifle, 1 shotgun, 2 black rifle, 3 lever gun, 4 musket.
func long_gun(l: float, kind: int, stock: Color, scope := false, sides := 6) -> void:
	var k := l / 1.1
	var t := 0.017 * k
	var steel := GUNMETAL
	if kind == 2:
		# Stock, receiver, handguard, magazine and grip.
		box(0.0, 0.05 * k, -0.075 * k, 0.03 * k, -t, t, stock)
		box(0.05 * k, 0.19 * k, -0.045 * k, 0.02 * k, -t * 0.8, t * 0.8, stock)
		box(0.19 * k, 0.29 * k, -0.02 * k, 0.012 * k, -t * 0.7, t * 0.7, steel)
		box(0.29 * k, 0.52 * k, -0.05 * k, 0.034 * k, -t, t, steel)
		box(0.52 * k, 0.84 * k, -0.026 * k, 0.034 * k, -t * 1.2, t * 1.2, stock)
		post(Vector3(0.44 * k, -0.045 * k, 0), Vector2(0.032 * k, t * 0.75), Vector3(0.48 * k, -0.20 * k, 0), Vector2(0.032 * k, t * 0.75), steel)
		post(Vector3(0.34 * k, -0.045 * k, 0), Vector2(0.022 * k, t * 0.9), Vector3(0.30 * k, -0.15 * k, 0), Vector2(0.024 * k, t * 0.9), stock)
		rod(Vector3(0.84 * k, 0, 0), Vector3(l, 0, 0), 0.010 * k, steel, sides)
		box(0.98 * k, l, -0.013 * k, 0.013 * k, -0.013 * k, 0.013 * k, steel)
	else:
		var drop := -0.055 * k
		post(Vector3(0.0, drop, 0), Vector2(0.004, t), Vector3(0.001, drop, 0), Vector2(0.004, t), stock)
		quad_stock(k, t, drop, stock)
		box(0.34 * k, 0.54 * k, -0.028 * k, 0.020 * k, -t, t, steel)
		var fore := (0.80 if kind != 4 else 1.02) * k
		box(0.54 * k, fore, -0.034 * k, -0.002 * k, -t * 0.95, t * 0.95, stock)
		rod(Vector3(0.52 * k, 0.004 * k, 0), Vector3(l, 0.004 * k, 0), (0.0115 if kind != 1 else 0.014) * k, steel, sides)
		if kind == 1:
			rod(Vector3(0.78 * k, -0.024 * k, 0), Vector3(l * 0.96, -0.024 * k, 0), 0.012 * k, steel, sides)
			soft(0.62 * k, 0.80 * k, -0.045 * k, -0.004 * k, -t * 1.3, t * 1.3, 0.010 * k, stock)
		elif kind == 4:
			for x: float in [0.66, 0.84, 1.0]:
				box(x * k, (x + 0.02) * k, -0.036 * k, 0.019 * k, -t * 1.1, t * 1.1, St.BRASS)
	detail(true)
	var g := 0.36 * k
	bar([Vector3(g, -0.03 * k, 0), Vector3(g + 0.015 * k, -0.075 * k, 0), Vector3(g + 0.075 * k, -0.075 * k, 0), Vector3(g + 0.09 * k, -0.03 * k, 0)], 0.004 * k, steel, 4)
	if kind == 3:
		bar([Vector3(g - 0.08 * k, -0.05 * k, 0), Vector3(g - 0.07 * k, -0.10 * k, 0), Vector3(g + 0.01 * k, -0.095 * k, 0), Vector3(g + 0.02 * k, -0.07 * k, 0)], 0.005 * k, steel, 4)
	detail(false)
	if scope:
		rod(Vector3(0.36 * k, 0.058 * k, 0), Vector3(0.62 * k, 0.058 * k, 0), 0.013 * k, POLYMER, 8)
		for x: float in [0.35, 0.58]:
			rod(Vector3(x * k, 0.058 * k, 0), Vector3((x + 0.07) * k, 0.058 * k, 0), 0.021 * k, POLYMER, 8)


## The wooden stock of a long gun, thin at the wrist.
func quad_stock(k: float, t: float, drop: float, stock: Color) -> void:
	for e: Array in [[0.0, drop - 0.010 * k, 0.062 * k, 0.26 * k, -0.026 * k, 0.026 * k], [0.26 * k, -0.026 * k, 0.026 * k, 0.36 * k, -0.012 * k, 0.026 * k]]:
		var x0: float = e[0]
		var x1: float = e[3]
		var y0: float = e[1]
		var h0: float = e[2]
		var y1: float = e[4]
		var h1: float = e[5]
		for s: float in [-1.0, 1.0]:
			quad(Vector3(x0, y0 - h0, s * t), Vector3(x1, y1 - h1, s * t), Vector3(x1, y1 + h1, s * t), Vector3(x0, y0 + h0, s * t), Vector3(0, 0, s), stock,
				Vector2(x0, y0 - h0), Vector2(x1, y1 - h1), Vector2(x1, y1 + h1), Vector2(x0, y0 + h0))
		quad(Vector3(x0, y0 + h0, -t), Vector3(x1, y1 + h1, -t), Vector3(x1, y1 + h1, t), Vector3(x0, y0 + h0, t), Vector3(-0.2, 1, 0).normalized(), stock, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, t * 2), Vector2(x0, t * 2))
		quad(Vector3(x0, y0 - h0, -t), Vector3(x1, y1 - h1, -t), Vector3(x1, y1 - h1, t), Vector3(x0, y0 - h0, t), Vector3(0.3, -1, 0).normalized(), stock, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, t * 2), Vector2(x0, t * 2))
	quad(Vector3(0, drop - 0.072 * k, -t), Vector3(0, drop - 0.072 * k, t), Vector3(0, drop + 0.052 * k, t), Vector3(0, drop + 0.052 * k, -t), Vector3.LEFT, POLYMER, Vector2.ZERO, Vector2(0.03, 0), Vector2(0.03, 0.12), Vector2(0, 0.12))


## A long gun of whatever kind this chain likes, pretty or plain as they come.
func any_gun(l: float, sides := 6) -> void:
	var c := _chain()
	var kind: int = [0, 1, 2, 3, 0][rng.randi() % 5]
	var stock: Color = POLYMER if kind == 2 else St.pick(rng, GUN_WOODS)
	if c == GunPawn.GRANNY and rng.randf() < 0.45:
		stock = St.pick(rng, [Color(0.94, 0.52, 0.68, K.PLASTIC / 255.0), Color(0.72, 0.56, 0.86, K.PLASTIC / 255.0), Color(0.95, 0.80, 0.86, K.FLOWERS / 255.0)])
	elif c == GunPawn.MINT and rng.randf() < 0.45:
		kind = [4, kind][rng.randi() % 2]
		stock = St.pick(rng, [MINTY, CANDY_WHITE, CANDY_RED])
	elif c == GunPawn.COMPENSATOR and rng.randf() < 0.5:
		stock = St.pick(rng, [SHINY, Color(0.80, 0.10, 0.07, K.ENAMEL / 255.0), REAL_GOLD])
	thing(["hunting_rifle", "shotgun", "black_rifle", "lever_rifle", "musket"][kind])
	long_gun(l, kind, stock, kind in [0, 2] and rng.randf() < 0.6, sides)
	done()


## A revolver with its muzzle towards +x: from the back of the frame at 0 to the muzzle at l, the
## barrel's middle at y 0.
func revolver(l: float, metal: Color, grip: Color, sides := 10) -> void:
	var t := l * 0.035
	rod(Vector3(l * 0.40, 0, 0), Vector3(l, 0, 0), l * 0.046, metal, sides)
	inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(l * 0.985, 0, 0)), func():
		disc(Vector3.ZERO, l * 0.030, l * 0.017, SOOT, sides))
	box(l * 0.40, l * 0.97, -l * 0.085, -l * 0.03, -t * 0.7, t * 0.7, metal)
	box(l * 0.40, l * 0.99, l * 0.03, l * 0.058, -t * 0.4, t * 0.4, metal)
	box(l * 0.95, l * 0.985, l * 0.058, l * 0.095, -t * 0.25, t * 0.25, SOOT)
	box(l * 0.10, l * 0.42, l * 0.045, l * 0.085, -t, t, metal)
	box(l * 0.06, l * 0.17, -l * 0.13, l * 0.085, -t, t, metal)
	box(l * 0.10, l * 0.42, -l * 0.13, -l * 0.10, -t, t, metal)
	# The drum with its flutes, the hammer, the trigger.
	rod(Vector3(l * 0.175, -l * 0.020, 0), Vector3(l * 0.39, -l * 0.020, 0), l * 0.082, metal.darkened(0.12), sides)
	for q in 6:
		var a := TAU * q / 6.0
		rod(Vector3(l * 0.26, -l * 0.020 + sin(a) * l * 0.076, cos(a) * l * 0.076), Vector3(l * 0.395, -l * 0.020 + sin(a) * l * 0.076, cos(a) * l * 0.076), l * 0.014, SOOT, 5)
	post(Vector3(l * 0.055, l * 0.03, 0), Vector2(l * 0.02, t * 0.5), Vector3(l * 0.005, l * 0.13, 0), Vector2(l * 0.022, t * 0.5), metal)
	bar([Vector3(l * 0.17, -l * 0.12, 0), Vector3(l * 0.19, -l * 0.21, 0), Vector3(l * 0.32, -l * 0.21, 0), Vector3(l * 0.36, -l * 0.12, 0)], l * 0.010, metal, 5)
	post(Vector3(l * 0.24, -l * 0.12, 0), Vector2(l * 0.012, t * 0.3), Vector3(l * 0.27, -l * 0.19, 0), Vector2(l * 0.008, t * 0.3), metal)
	post(Vector3(l * 0.11, -l * 0.10, 0), Vector2(l * 0.055, t * 1.15), Vector3(l * 0.03, -l * 0.27, 0), Vector2(l * 0.055, t * 1.35), grip)
	post(Vector3(l * 0.03, -l * 0.27, 0), Vector2(l * 0.055, t * 1.35), Vector3(-l * 0.03, -l * 0.42, 0), Vector2(l * 0.080, t * 1.45), grip)


# ------------------------------------------------------------------ the eight of them

## The character of a chain, its feet at (x, z), h tall with whatever it holds up.
func gp_mascot(x: float, z: float, h: float, who := -1) -> void:
	who = _chain() if who < 0 else who
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * h / 2.0), Vector3(x, 0, z)), _one_of_them.bind(who))


func _one_of_them(who: int) -> void:
	match who:
		GunPawn.BARE_ARMS: _strong_bear()
		GunPawn.GRANNY: _granny()
		GunPawn.MINT: _minuteman()
		GunPawn.COMPENSATOR: _little_man()
		GunPawn.PRAWN: _prawn()
		GunPawn.DEAD: _hand()
		GunPawn.PAWNO: _pawn()
		_: _loogie()


func _eyes(c: Vector3, apart: float, r: float, white := WHITE, turn := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		orb(c + Vector3(s * apart, 0, 0), Vector3(r, r * 1.1, r * 0.8), white, 9, 6)
		orb(c + Vector3(s * apart * 0.94 + turn * r * 0.4, 0, r * 0.62), Vector3(r * 0.48, r * 0.52, r * 0.42), SOOT, 7, 5)


## A bear, but his arms are a bodybuilder's.
func _strong_bear() -> void:
	for s: float in [-1.0, 1.0]:
		limb(Vector3(s * 0.17, 0.50, 0), Vector3(s * 0.19, 0.14, 0.0), 0.15, 0.13, FUR)
		orb(Vector3(s * 0.20, 0.09, 0.08), Vector3(0.14, 0.09, 0.20), FUR.darkened(0.15), 10, 5)
		# Shoulder, upper arm, a muscle, and the fist beside his ear.
		var elbow := Vector3(s * 0.66, 1.06, 0.03)
		var fist := Vector3(s * 0.58, 1.52, 0.10)
		limb(Vector3(s * 0.32, 1.10, 0.0), elbow, 0.135, 0.115, PEACH, 10)
		orb(Vector3(s * 0.50, 1.18, 0.02), Vector3(0.155, 0.125, 0.125), PEACH, 11, 6)
		limb(elbow, fist, 0.112, 0.070, PEACH, 10)
		orb(fist + Vector3(0, 0.07, 0), Vector3(0.095, 0.10, 0.10), PEACH, 9, 6)
		for q in 4:
			orb(fist + Vector3(s * -0.055, 0.115 - q * 0.036, 0.075), Vector3(0.05, 0.022, 0.035), PEACH.darkened(0.08), 6, 4)
		orb(Vector3(s * 0.185, 1.90, -0.02), Vector3(0.075, 0.08, 0.05), FUR, 9, 5)
		orb(Vector3(s * 0.185, 1.89, 0.022), Vector3(0.045, 0.05, 0.03), FUR_LIGHT, 8, 5)
	orb(Vector3(0, 0.80, 0), Vector3(0.36, 0.46, 0.29), FUR, 16, 9)
	# The vest, open over the belly.
	turned(0.0, 0.0, [Vector2(0.345, 0.56), Vector2(0.385, 0.76), Vector2(0.375, 0.98), Vector2(0.26, 1.20)], 18, HUNTER, 1.0, 0.82)
	orb(Vector3(0, 0.84, 0.13), Vector3(0.17, 0.32, 0.215), FUR_LIGHT, 12, 7)
	for s: float in [-1.0, 1.0]:
		box(s * 0.25 - 0.06, s * 0.25 + 0.06, 0.70, 0.80, 0.235, 0.285, HUNTER.darkened(0.16), ALL & ~BACK)
	orb(Vector3(0, 1.58, 0.0), Vector3(0.27, 0.27, 0.25), FUR, 16, 9)
	orb(Vector3(0, 1.49, 0.19), Vector3(0.135, 0.105, 0.13), FUR_LIGHT, 12, 6)
	orb(Vector3(0, 1.545, 0.305), Vector3(0.052, 0.038, 0.034), SOOT, 8, 5)
	soft(-0.075, 0.075, 1.425, 1.445, 0.26, 0.318, 0.008, Color(0.30, 0.10, 0.08, K.PLASTIC / 255.0))
	_eyes(Vector3(0, 1.635, 0.205), 0.095, 0.042)
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, s * -0.30), Vector3(s * 0.10, 1.70, 0.235)), func(): box(-0.055, 0.055, -0.012, 0.014, -0.02, 0.02, FUR.darkened(0.5)))
	# His cap.
	dome(Vector3(0, 1.67, 0.0), 0.262, 0.15, HUNTER, 16)
	turned(0.0, 0.17, [Vector2(0.21, 1.712), Vector2(0.215, 1.735), Vector2(0.0, 1.745)], 14, HUNTER, 1.0, 1.0)
	# MOM, or MUM; a heart on the one arm.
	heart(Vector3(-0.52, 1.18, 0.142), 0.055, 0.012, CANDY_RED)


## Somebody's grandmother and her shotgun.
func _granny() -> void:
	turned(0.0, 0.0, [Vector2(0.46, 0.06), Vector2(0.44, 0.10), Vector2(0.40, 0.40), Vector2(0.27, 0.86), Vector2(0.25, 1.06), Vector2(0.20, 1.24), Vector2(0.09, 1.31)], 18, FROCK, 1.0, 0.86)
	turned(0.0, 0.0, [Vector2(0.475, 0.045), Vector2(0.485, 0.10), Vector2(0.44, 0.125)], 18, LACE, 1.0, 0.86)
	# An apron with a pocket.
	inside(Transform3D(Basis(Vector3.RIGHT, -0.27), Vector3(0, 0.22, 0.375)), func():
		soft(-0.21, 0.21, 0.0, 0.64, -0.03, 0.012, 0.012, LACE)
		soft(-0.10, 0.10, 0.24, 0.40, 0.010, 0.035, 0.012, FROCK.lightened(0.3)))
	turned(0.0, 0.0, [Vector2(0.235, 1.18), Vector2(0.24, 1.21), Vector2(0.10, 1.30)], 16, LACE, 1.0, 0.86)
	for s: float in [-1.0, 1.0]:
		orb(Vector3(s * 0.15, 0.05, 0.32), Vector3(0.09, 0.06, 0.14), Color(0.62, 0.40, 0.66, K.VELVET / 255.0), 9, 5)
	# Pearls.
	for q in 9:
		var a := PI * (q + 0.5) / 9.0
		orb(Vector3(cos(a) * 0.125, 1.255 - sin(a) * 0.05, 0.10 + sin(a) * 0.10), Vector3(0.020, 0.020, 0.020), IVORY_PAWN, 6, 4)
	orb(Vector3(0, 1.53, 0.0), Vector3(0.225, 0.255, 0.22), PEACH, 16, 9)
	# Curls all round, and a bun with a needle through it.
	for q in 13:
		var a := PI * (q - 6) / 7.6
		for r in 2:
			var up := 1.60 + 0.15 * cos(a) * (1.0 - r * 0.2) + 0.06 * (1 - r)
			orb(Vector3(sin(a) * (0.245 - 0.02 * r), up, 0.10 * cos(a * 0.8) - 0.11 * r), Vector3(0.076, 0.076, 0.076), SILVER_HAIR.darkened(0.06 * ((q + r) % 2)), 7, 5)
	dome(Vector3(0, 1.56, -0.02), 0.25, 0.25, SILVER_HAIR, 14)
	orb(Vector3(0, 1.87, -0.03), Vector3(0.115, 0.095, 0.115), SILVER_HAIR, 10, 6)
	rod(Vector3(-0.20, 1.95, 0.0), Vector3(0.18, 1.80, -0.03), 0.010, St.BRASS, 5)
	_eyes(Vector3(0, 1.555, 0.185), 0.090, 0.046)
	for s: float in [-1.0, 1.0]:
		hoop(Vector3(s * 0.092, 1.553, 0.235), 0.072, 0.011, CANDY_RED, 12, 4)
		rod(Vector3(s * 0.165, 1.56, 0.225), Vector3(s * 0.225, 1.57, 0.02), 0.008, CANDY_RED, 4)
		orb(Vector3(s * 0.115, 1.445, 0.165), Vector3(0.05, 0.036, 0.04), Color(0.95, 0.52, 0.52, K.PLASTIC / 255.0), 7, 5)
	rod(Vector3(-0.022, 1.565, 0.24), Vector3(0.022, 1.565, 0.24), 0.008, CANDY_RED, 4)
	orb(Vector3(0, 1.49, 0.225), Vector3(0.030, 0.034, 0.034), PEACH.darkened(0.06), 7, 5)
	lips(Vector3(0, 1.395, 0.200), 0.11)
	# The gun over her shoulder, the other hand on her hip.
	limb(Vector3(0.20, 1.13, 0.02), Vector3(0.36, 0.90, 0.16), 0.082, 0.070, FROCK)
	limb(Vector3(0.36, 0.90, 0.16), Vector3(0.29, 1.02, 0.34), 0.052, 0.042, PEACH)
	orb(Vector3(0.285, 1.03, 0.36), Vector3(0.055, 0.055, 0.055), PEACH, 8, 5)
	limb(Vector3(-0.20, 1.13, 0.02), Vector3(-0.43, 0.93, 0.03), 0.082, 0.070, FROCK)
	limb(Vector3(-0.43, 0.93, 0.03), Vector3(-0.27, 0.78, 0.14), 0.052, 0.042, PEACH)
	inside(Transform3D(Basis(Vector3.UP, -0.35) * Basis(Vector3.BACK, 1.18), Vector3(0.20, 0.72, 0.36)), long_gun.bind(1.30, 1, GUN_WOODS[0], false, 7))


## A peppermint with its face at the front, r wide, the middle at c.
func peppermint(c: Vector3, r: float, deep: float) -> void:
	var n := 12
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * turn), c), func():
			for q in n:
				var col := CANDY_RED if q % 2 == 0 else CANDY_WHITE
				# Each stripe bends as it goes out; the disc bulges a little.
				for s in 3:
					var a0 := TAU * q / n + s * 0.24
					var a1 := a0 + TAU / n
					var b0 := a0 + 0.24
					var b1 := b0 + TAU / n
					var r0: float = r * [0.0, 0.42, 0.76][s]
					var r1: float = r * [0.42, 0.76, 1.0][s]
					var z0: float = deep * [0.62, 0.58, 0.42][s]
					var z1: float = deep * [0.58, 0.42, 0.10][s]
					quad(Vector3(cos(a0) * r0, sin(a0) * r0, z0), Vector3(cos(a1) * r0, sin(a1) * r0, z0), Vector3(cos(b1) * r1, sin(b1) * r1, z1), Vector3(cos(b0) * r1, sin(b0) * r1, z1),
						Vector3(cos(b0) * 0.35 * s, sin(b0) * 0.35 * s, 1).normalized(), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
				var a := TAU * q / n + 0.72
				var e := a + TAU / n
				quad(Vector3(cos(a) * r, sin(a) * r, deep * 0.10), Vector3(cos(e) * r, sin(e) * r, deep * 0.10), Vector3(cos(e) * r, sin(e) * r, -deep * 0.10), Vector3(cos(a) * r, sin(a) * r, -deep * 0.10),
					Vector3(cos((a + e) * 0.5), sin((a + e) * 0.5), 0), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)))


## The same for heaps of them: one side, straight stripes.
func small_mint(c: Vector3, r: float, deep: float) -> void:
	const N := 10
	var ring := []
	for q in N + 1:
		var a := TAU * q / N
		ring.append(Vector3(cos(a), sin(a), 0))
	for q in N:
		var col := CANDY_RED if q % 2 == 0 else CANDY_WHITE
		var a: Vector3 = ring[q]
		var b: Vector3 = ring[q + 1]
		quad(c + Vector3(0, 0, deep), c + a * r, c + b * r, c + Vector3(0, 0, deep), ((a + b) * 0.35 + Vector3.BACK).normalized(), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


## A hat with three corners. r: of the head, c: where the head's top is.
func tricorn(c: Vector3, r: float, col: Color, trim: Color) -> void:
	dome(c - Vector3(0, r * 0.35, 0), r, 0.1, col, 12)
	for q in 3:
		var a := TAU * q / 3.0 + PI * 0.5
		var b := a + TAU / 3.0
		var p := c + Vector3(cos(a) * r * 1.75, r * 0.30, sin(a) * r * 1.75)
		var o := c + Vector3(cos(b) * r * 1.75, r * 0.30, sin(b) * r * 1.75)
		var m := (a + b) * 0.5
		var low := Vector3(cos(m), 0, sin(m)) * r * 0.98 + c - Vector3(0, r * 0.28, 0)
		var top := Vector3(cos(m), 0, sin(m)) * r * 1.14 + c + Vector3(0, r * 0.52, 0)
		var n := Vector3(cos(m), 0.2, sin(m)).normalized()
		quad(p, low, low, top, n, col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0.2, 0.3))
		quad(o, low, low, top, n, col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0.2, 0.3))
		quad(p, low, low, top, -n, col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0.2, 0.3))
		quad(o, low, low, top, -n, col, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0.2, 0.3))
		bar([p, top, o], r * 0.05, trim, 4)


## The second amendmint himself.
func _minuteman() -> void:
	for s: float in [-1.0, 1.0]:
		limb(Vector3(s * 0.17, 0.46, 0), Vector3(s * 0.19, 0.12, 0.0), 0.060, 0.050, CANDY_WHITE)
		turned(s * 0.19, 0.0, [Vector2(0.075, 0.02), Vector2(0.075, 0.24), Vector2(0.09, 0.26), Vector2(0.09, 0.30)], 9, SOOT)
		orb(Vector3(s * 0.19, 0.05, 0.08), Vector3(0.08, 0.055, 0.15), SOOT, 8, 5)
	peppermint(Vector3(0, 0.95, 0.0), 0.56, 0.42)
	_eyes(Vector3(0, 1.06, 0.235), 0.135, 0.085)
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, s * 0.35), Vector3(s * 0.145, 1.215, 0.27)), func(): soft(-0.095, 0.095, -0.018, 0.018, -0.03, 0.03, 0.010, SOOT))
	bar([Vector3(-0.13, 0.80, 0.265), Vector3(-0.05, 0.765, 0.285), Vector3(0.05, 0.765, 0.285), Vector3(0.13, 0.80, 0.265)], 0.018, SOOT, 5)
	tricorn(Vector3(0, 1.58, 0.0), 0.29, CONTINENTAL, REAL_GOLD)
	disc(Vector3(-0.20, 1.72, 0.235), 0.05, 0.02, CANDY_RED, 10)
	# The musket at his side, a fist on the other hip.
	limb(Vector3(0.52, 0.98, 0.0), Vector3(0.74, 0.84, 0.12), 0.050, 0.045, CANDY_WHITE)
	orb(Vector3(0.75, 0.86, 0.15), Vector3(0.07, 0.07, 0.07), CANDY_WHITE, 8, 5)
	limb(Vector3(-0.52, 0.98, 0.0), Vector3(-0.76, 0.80, 0.02), 0.050, 0.045, CANDY_WHITE)
	limb(Vector3(-0.76, 0.80, 0.02), Vector3(-0.54, 0.70, 0.10), 0.045, 0.045, CANDY_WHITE)
	inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.80, 0.03, 0.14)), long_gun.bind(1.75, 4, GUN_WOODS[1], false, 7))


## A very small man with a very big gun.
func _little_man() -> void:
	var jeans := Color(0.20, 0.30, 0.48, K.CLOTH / 255.0)
	var shirt := Color(0.94, 0.92, 0.88, K.CLOTH / 255.0)
	for s: float in [-1.0, 1.0]:
		limb(Vector3(s * 0.085, 0.44, 0), Vector3(s * 0.12, 0.12, 0.0), 0.082, 0.070, jeans)
		orb(Vector3(s * 0.125, 0.055, 0.05), Vector3(0.075, 0.06, 0.125), Color(0.40, 0.24, 0.12, K.LEATHER / 255.0), 8, 5)
		limb(Vector3(s * 0.17, 0.76, 0), Vector3(s * 0.27, 1.02, 0.02), 0.058, 0.046, shirt)
		limb(Vector3(s * 0.27, 1.02, 0.02), Vector3(s * 0.24, 1.30, 0.03), 0.042, 0.036, PEACH)
		orb(Vector3(s * 0.24, 1.35, 0.03), Vector3(0.055, 0.055, 0.06), PEACH, 8, 5)
	turned(0.0, 0.0, [Vector2(0.15, 0.38), Vector2(0.17, 0.50), Vector2(0.20, 0.72), Vector2(0.14, 0.84), Vector2(0.06, 0.88)], 14, shirt, 1.0, 0.75)
	turned(0.0, 0.0, [Vector2(0.158, 0.42), Vector2(0.168, 0.46)], 14, SOOT, 1.0, 0.76)
	soft(-0.045, 0.045, 0.41, 0.475, 0.11, 0.145, 0.010, SHINY)
	orb(Vector3(0, 1.02, 0.01), Vector3(0.155, 0.165, 0.15), PEACH, 13, 7)
	# A cap the wrong way round, a goatee, no patience.
	dome(Vector3(0, 1.05, 0.0), 0.168, 0.12, CANDY_RED, 13)
	soft(-0.09, 0.09, 1.065, 1.09, -0.27, -0.12, 0.012, CANDY_RED)
	_eyes(Vector3(0, 1.035, 0.135), 0.058, 0.030)
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, s * 0.32), Vector3(s * 0.06, 1.085, 0.150)), func(): box(-0.040, 0.040, -0.008, 0.010, -0.01, 0.012, SOOT))
	soft(-0.045, 0.045, 0.875, 0.925, 0.115, 0.155, 0.016, Color(0.30, 0.18, 0.10, K.PLASTIC / 255.0))
	soft(-0.055, 0.055, 0.952, 0.966, 0.13, 0.157, 0.005, Color(0.36, 0.10, 0.08, K.PLASTIC / 255.0))
	orb(Vector3(0, 0.995, 0.165), Vector3(0.022, 0.024, 0.024), PEACH.darkened(0.05), 6, 4)
	inside(Transform3D(Basis(Vector3.BACK, 0.10), Vector3(-0.72, 1.60, 0.03)), revolver.bind(1.75, SHINY, GUN_WOODS[3], 14))


## His Prawnness.
func _prawn() -> void:
	# The body from under the head down and round to the tail, as an arc.
	var c := Vector3(0.05, 0.98, 0.0)
	var n := 9
	for q in n:
		var u := q / float(n - 1)
		var a := lerpf(2.05, -1.75, u)              # from upper left over the right side to below
		var r := lerpf(0.50, 0.54, u)
		var p := c + Vector3(cos(a) * r * 0.86, sin(a) * r * 1.08, 0)
		var w := lerpf(0.285, 0.115, u)
		inside(Transform3D(Basis(Vector3.BACK, a - PI * 0.5), p), func():
			orb(Vector3.ZERO, Vector3(0.150 - 0.02 * u, w, w * 0.92), SHRIMP if q % 2 == 0 else SHRIMP.lightened(0.14), 12, 7))
		if q > 0 and q < n - 1:
			# Legs on the inner side.
			for s: float in [-1.0, 1.0]:
				var from := c + Vector3(cos(a) * (r * 0.86 - w * 0.8), sin(a) * (r * 1.08 - w * 0.8), s * w * 0.4)
				rod(from, from + Vector3(-cos(a) * 0.17 - 0.03, -sin(a) * 0.15 - 0.03, s * 0.05), 0.016, SHRIMP_DARK, 5)
	# The tail is a fan he stands on.
	for k in 5:
		var a := -PI * 0.5 + (k - 2) * 0.42 - 0.5
		inside(Transform3D(Basis(Vector3.BACK, a + PI * 0.5), Vector3(-0.08, 0.40, 0.0)), func(): orb(Vector3(0, -0.20, 0.0), Vector3(0.075, 0.21, 0.035), SHRIMP_DARK if k % 2 == 0 else SHRIMP, 9, 6))
	turned(-0.06, 0.0, [Vector2(0.30, 0.0), Vector2(0.28, 0.05), Vector2(0.10, 0.10), Vector2(0.07, 0.26)], 14, LAGOON)
	# The head, long nosed, with whiskers.
	var h := Vector3(-0.25, 1.40, 0.0)
	orb(h, Vector3(0.30, 0.235, 0.225), SHRIMP, 15, 8)
	limb(h + Vector3(-0.20, 0.02, 0), h + Vector3(-0.56, -0.06, 0), 0.095, 0.020, SHRIMP_DARK, 8)
	for s: float in [-1.0, 1.0]:
		orb(h + Vector3(-0.10, 0.10, s * 0.185), Vector3(0.085, 0.09, 0.065), WHITE, 10, 6)
		orb(h + Vector3(-0.115, 0.10, s * 0.235), Vector3(0.040, 0.045, 0.032), SOOT, 8, 5)
		bar([h + Vector3(-0.32, -0.02, s * 0.06), h + Vector3(-0.60, 0.22, s * 0.14), h + Vector3(-0.55, 0.52, s * 0.22), h + Vector3(-0.28, 0.66, s * 0.30)], 0.014, SHRIMP_DARK, 5)
		bar([h + Vector3(-0.30, -0.10, s * 0.06), h + Vector3(-0.56, -0.26, s * 0.12), h + Vector3(-0.62, -0.50, s * 0.16)], 0.012, SHRIMP_DARK, 5)
	# A monocle on its chain, a hat, and what he made with it all.
	hoop(h + Vector3(-0.10, 0.10, 0.262), 0.095, 0.012, REAL_GOLD, 14, 4)
	bar([h + Vector3(-0.01, 0.06, 0.262), h + Vector3(0.08, -0.12, 0.25), h + Vector3(0.10, -0.24, 0.20)], 0.006, REAL_GOLD, 4)
	inside(Transform3D(Basis(Vector3.BACK, 0.14), h + Vector3(0.0, 0.20, 0.0)), func():
		turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.235, 0.0), Vector2(0.235, 0.022), Vector2(0.155, 0.026), Vector2(0.165, 0.34), Vector2(0.0, 0.34)], 16, SOOT)
		turned(0.0, 0.0, [Vector2(0.160, 0.03), Vector2(0.162, 0.09)], 16, SHRIMP_DARK))
	var pts := []
	for q in 9:
		var a := PI * q / 8.0
		pts.append(Vector3(-0.32 + 0.44 * q / 8.0, 1.22 - sin(a) * 0.24, 0.22 + sin(a) * 0.05))
	bar(pts, 0.022, REAL_GOLD, 6)
	disc(Vector3(-0.10, 0.90, 0.265), 0.095, 0.03, REAL_GOLD, 16)
	bar([Vector3(-0.06, 0.935, 0.30), Vector3(-0.10, 0.95, 0.30), Vector3(-0.135, 0.925, 0.30), Vector3(-0.065, 0.875, 0.30), Vector3(-0.10, 0.85, 0.30), Vector3(-0.14, 0.865, 0.30)], 0.010, SHRIMP_DARK, 4)
	rod(Vector3(-0.10, 0.835, 0.30), Vector3(-0.10, 0.965, 0.30), 0.007, SHRIMP_DARK, 4)


## A gravestone facing you, w wide and h high, with a line or two.
func gravestone(x: float, z: float, w: float, h: float, lean := 0.0) -> void:
	inside(Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, -lean * 0.6), Vector3(x, 0, z)), func():
		box(-w * 0.62, w * 0.62, -0.3, h * 0.10, -w * 0.24, w * 0.24, GRAVE.darkened(0.12))
		box(-w * 0.5, w * 0.5, h * 0.10, h - w * 0.5, -w * 0.15, w * 0.15, GRAVE, SIDES | FRONT | BACK)
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, h - w * 0.5, -w * 0.15)), func(): turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.5, w * 0.30), Vector2(0.0, w * 0.30)], 20, GRAVE))
		detail(true)
		box(-w * 0.06, w * 0.06, h * 0.62, h * 0.88, w * 0.15, w * 0.165, GRAVE.darkened(0.45), FRONT)
		box(-w * 0.17, w * 0.17, h * 0.74, h * 0.80, w * 0.15, w * 0.166, GRAVE.darkened(0.45), FRONT)
		for q in 3:
			var half: float = w * [0.34, 0.26, 0.30][q]
			box(-half, half, h * (0.50 - 0.09 * q), h * (0.525 - 0.09 * q), w * 0.15, w * 0.165, GRAVE.darkened(0.40), FRONT)
		detail(false))


## Somebody has come back for his ring.
func _hand() -> void:
	orb(Vector3(0, 0.02, 0), Vector3(0.62, 0.24, 0.50), DIRT, 14, 7)
	for q in 9:
		var a := q * 2.4
		orb(Vector3(cos(a) * 0.52, 0.08, sin(a) * 0.42), Vector3(0.10, 0.08, 0.09), DIRT.darkened(0.12 * (q % 3)), 7, 5)
	gravestone(0.44, -0.42, 0.62, 1.25, -0.10)
	var sleeve := Color(0.22, 0.20, 0.24, K.CLOTH / 255.0)
	limb(Vector3(-0.10, 0.10, 0.05), Vector3(-0.14, 0.92, 0.05), 0.150, 0.110, ROTTEN, 12)
	turned(-0.105, 0.05, [Vector2(0.20, 0.12), Vector2(0.185, 0.46), Vector2(0.215, 0.54)], 11, sleeve)
	orb(Vector3(-0.14, 1.14, 0.05), Vector3(0.215, 0.235, 0.105), ROTTEN, 12, 7)
	orb(Vector3(-0.14, 0.93, 0.05), Vector3(0.125, 0.10, 0.10), IVORY_PAWN, 9, 5)
	# Three fingers up, thumb and first finger hold the ring.
	for e: Array in [[-0.30, 1.28, -0.46, 1.52, -0.44, 1.76], [-0.20, 1.34, -0.26, 1.64, -0.20, 1.92], [-0.08, 1.35, -0.04, 1.68, 0.04, 1.94]]:
		limb(Vector3(e[0], e[1], 0.05), Vector3(e[2], e[3], 0.03), 0.062, 0.055, ROTTEN, 9)
		limb(Vector3(e[2], e[3], 0.03), Vector3(e[4], e[5], 0.09), 0.054, 0.042, ROTTEN.lightened(0.05), 9)
		orb(Vector3(e[4], e[5], 0.125), Vector3(0.034, 0.045, 0.02), NAIL, 7, 4)
	limb(Vector3(0.02, 1.28, 0.06), Vector3(0.24, 1.46, 0.10), 0.060, 0.052, ROTTEN, 9)
	limb(Vector3(0.24, 1.46, 0.10), Vector3(0.38, 1.36, 0.15), 0.050, 0.040, ROTTEN, 9)
	limb(Vector3(0.02, 1.05, 0.09), Vector3(0.24, 1.06, 0.18), 0.068, 0.056, ROTTEN, 9)
	limb(Vector3(0.24, 1.06, 0.18), Vector3(0.40, 1.22, 0.17), 0.054, 0.044, ROTTEN, 9)
	hoop(Vector3(0.42, 1.42, 0.16), 0.125, 0.026, REAL_GOLD, 18, 6)
	turned(0.42, 0.16, [Vector2(0.0, 1.52), Vector2(0.10, 1.63), Vector2(0.075, 1.68), Vector2(0.0, 1.68)], 8, Color(0.72, 0.92, 1.0, K.ENAMEL / 255.0))


## A pawn with a past.
func _pawn() -> void:
	var c := IVORY_PAWN
	turned(0.0, 0.0, [Vector2(0.52, 0.0), Vector2(0.52, 0.10), Vector2(0.47, 0.15), Vector2(0.47, 0.20), Vector2(0.39, 0.30), Vector2(0.38, 0.34), Vector2(0.27, 0.46), Vector2(0.215, 0.70), Vector2(0.20, 0.95),
		Vector2(0.22, 1.06), Vector2(0.33, 1.10), Vector2(0.33, 1.15), Vector2(0.21, 1.20), Vector2(0.18, 1.24)], 26, c)
	orb(Vector3(0, 1.55, 0), Vector3(0.375, 0.375, 0.375), c, 22, 12)
	# Gold rims, dark glasses, the mustache of 1976.
	for s: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.UP, s * 0.38), Vector3(s * 0.145, 1.62, 0.345)), func():
			orb(Vector3.ZERO, Vector3(0.135, 0.095, 0.035), Color(0.34, 0.16, 0.22, K.ENAMEL / 255.0), 14, 6)
			inside(Transform3D(Basis.from_scale(Vector3(1.0, 0.72, 1.0)), Vector3(0, 0, 0.004)), func(): hoop(Vector3.ZERO, 0.135, 0.015, REAL_GOLD, 16, 5)))
		rod(Vector3(s * 0.26, 1.65, 0.30), Vector3(s * 0.375, 1.65, 0.03), 0.014, REAL_GOLD, 5)
		limb(Vector3(s * 0.02, 1.455, 0.385), Vector3(s * 0.17, 1.42, 0.345), 0.052, 0.040, SOOT, 8)
		limb(Vector3(s * 0.17, 1.42, 0.345), Vector3(s * 0.235, 1.32, 0.315), 0.040, 0.016, SOOT, 8)
	rod(Vector3(-0.03, 1.645, 0.375), Vector3(0.03, 1.645, 0.375), 0.014, REAL_GOLD, 5)
	# A headband, and a chain with a star.
	turned(0.0, 0.0, [Vector2(0.345, 1.725), Vector2(0.325, 1.80)], 22, HOT_PINK)
	var pts := []
	for q in 11:
		var a := PI * q / 10.0
		pts.append(Vector3(cos(a) * 0.30, 1.11 - sin(a) * 0.30, 0.10 + sin(a) * 0.17))
	bar(pts, 0.026, REAL_GOLD, 6)
	disc(Vector3(0, 0.74, 0.255), 0.11, 0.035, REAL_GOLD, 18)
	star(Vector3(0, 0.74, 0.295), 0.085, 0.012, HOT_PINK)


## A star of five points facing you.
func star(c: Vector3, r: float, thick: float, col: Color) -> void:
	for q in 5:
		var a := PI * 0.5 + TAU * q / 5.0
		var p := c + Vector3(cos(a) * r, sin(a) * r, 0)
		var l := c + Vector3(cos(a + TAU / 10.0) * r * 0.42, sin(a + TAU / 10.0) * r * 0.42, 0)
		var o := c + Vector3(cos(a - TAU / 10.0) * r * 0.42, sin(a - TAU / 10.0) * r * 0.42, 0)
		quad(c + Vector3(0, 0, thick), o, p, l, Vector3.BACK, col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


## A hat for a cowboy with a head r wide, its brim at c.
func cowboy_hat(c: Vector3, r: float, col: Color) -> void:
	var n := 18
	for q in n:
		var a0 := TAU * q / n
		var a1 := TAU * (q + 1) / n
		var at_ := func(a: float, k: float) -> Vector3: return c + Vector3(cos(a) * r * k, (absf(cos(a)) ** 2.2) * r * 0.42 * maxf(k - 1.0, 0.0), sin(a) * r * k * 0.92)
		var p: Vector3 = at_.call(a0, 0.9)
		var o: Vector3 = at_.call(a1, 0.9)
		var p1: Vector3 = at_.call(a0, 1.85)
		var o1: Vector3 = at_.call(a1, 1.85)
		for s: float in [1.0, -1.0]:
			quad(p, o, o1, p1, Vector3(0, s, 0), col.darkened(0.0 if s > 0.0 else 0.2), Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.3), Vector2(0, 0.3))
	turned(c.x, c.z, [Vector2(r * 1.02, c.y), Vector2(r * 0.96, c.y + r * 0.45), Vector2(r * 0.80, c.y + r * 1.0), Vector2(r * 0.55, c.y + r * 1.10), Vector2(0.0, c.y + r * 0.98)], 16, col, 1.0, 0.86)
	turned(c.x, c.z, [Vector2(r * 1.035, c.y + r * 0.02), Vector2(r * 1.0, c.y + r * 0.26)], 16, SOOT, 1.0, 0.87)


## Loogie. He was coughed up around here.
func _loogie() -> void:
	# He's mostly head, melting into a puddle.
	turned(0.0, 0.0, [Vector2(0.62, 0.0), Vector2(0.60, 0.035), Vector2(0.44, 0.07), Vector2(0.38, 0.13), Vector2(0.44, 0.30), Vector2(0.50, 0.58), Vector2(0.49, 0.90), Vector2(0.42, 1.16), Vector2(0.28, 1.34), Vector2(0.0, 1.40)], 20, SLIME, 1.0, 0.86)
	for e: Array in [[0.40, 0.62, 0.16], [-0.36, 0.44, 0.22], [0.20, 0.30, 0.36], [-0.44, 0.88, 0.02], [0.30, 1.02, -0.18]]:
		orb(Vector3(e[0], e[1], e[2]), Vector3(0.08, 0.11, 0.08), SLIME_DARK, 9, 6)
	for s: float in [-1.0, 1.0]:
		orb(Vector3(s * 0.18, 1.00, 0.335), Vector3(0.115, 0.105, 0.075), Color(0.96, 0.94, 0.74, K.PLASTIC / 255.0), 12, 6)
		orb(Vector3(s * 0.165, 0.985, 0.40), Vector3(0.045, 0.050, 0.03), SOOT, 8, 5)
		# Lids half down: he's seen things.
		inside(Transform3D(Basis(Vector3.BACK, s * -0.14), Vector3(s * 0.18, 1.055, 0.345)), func(): soft(-0.135, 0.135, -0.005, 0.085, -0.06, 0.092, 0.03, SLIME_DARK))
	soft(-0.25, 0.25, 0.56, 0.76, 0.26, 0.425, 0.05, Color(0.20, 0.08, 0.06, K.PLASTIC / 255.0))
	for q in 6:
		var x := -0.20 + q * 0.080
		for up in 2:
			soft(x - 0.032, x + 0.032, 0.665 if up == 1 else 0.565, 0.755 if up == 1 else 0.645, 0.395, 0.437, 0.010, REAL_GOLD if q == 4 and up == 1 else Color(0.93, 0.90, 0.72, K.ENAMEL / 255.0))
	# The bandana.
	turned(0.0, 0.0, [Vector2(0.455, 0.32), Vector2(0.505, 0.40), Vector2(0.485, 0.47)], 18, Color(0.80, 0.12, 0.10, K.CLOTH / 255.0), 1.0, 0.87)
	quad(Vector3(-0.26, 0.42, 0.375), Vector3(0.0, 0.10, 0.445), Vector3(0.0, 0.10, 0.445), Vector3(0.26, 0.42, 0.375), Vector3(0, 0.2, 1).normalized(), Color(0.80, 0.12, 0.10, K.CLOTH / 255.0), Vector2.ZERO, Vector2(0.2, 0.3), Vector2(0.2, 0.3), Vector2(0.4, 0))
	cowboy_hat(Vector3(0, 1.24, 0.0), 0.40, HAT_LEATHER)
	star(Vector3(0, 1.50, 0.355), 0.09, 0.012, REAL_GOLD)


## A brass pot nobody should look into.
func _spittoon(x: float, z: float, r: float, h: float, y := 0.0) -> void:
	turned(x, z, [Vector2(r * 0.70, y), Vector2(r * 0.78, y + h * 0.10), Vector2(r * 0.98, y + h * 0.34), Vector2(r * 0.86, y + h * 0.58), Vector2(r * 0.42, y + h * 0.74), Vector2(r * 0.46, y + h * 0.82),
		Vector2(r * 0.98, y + h), Vector2(r * 0.40, y + h * 0.86), Vector2(0.0, y + h * 0.80)], 14, St.BRASS)
	turned(x, z, [Vector2(r * 0.40, y + h * 0.865), Vector2(0.0, y + h * 0.88)], 10, SLIME)


## A barrel of staves with three hoops.
func barrel(x: float, z: float, r: float, h: float, col: Color, y := 0.0) -> void:
	turned(x, z, [Vector2(r * 0.82, y), Vector2(r * 0.95, y + h * 0.25), Vector2(r, y + h * 0.5), Vector2(r * 0.95, y + h * 0.75), Vector2(r * 0.82, y + h), Vector2(0.0, y + h * 0.985)], 14, col)
	for e: Array in [[0.12, 0.90], [0.46, 1.01], [0.80, 0.93]]:
		turned(x, z, [Vector2(r * float(e[1]), y + h * float(e[0])), Vector2(r * (float(e[1]) + 0.012), y + h * (float(e[0]) + 0.03)), Vector2(r * float(e[1]), y + h * (float(e[0]) + 0.06))], 14, DARK_STEEL)


# ------------------------------------------------------------------ what people buy, and what they sell

func _guns_sold() -> bool:
	return GunPawn.sells_guns(GunPawn.FIRST + _chain())


## A pistol lying in the plane of x and y, its muzzle towards +x, l long, the middle at c.
func pistol(c: Vector3, l: float, turn := 0.0) -> void:
	var flashy := _chain() in [GunPawn.COMPENSATOR, GunPawn.GRANNY, GunPawn.MINT] and rng.randf() < 0.5
	var metal: Color = GUNMETAL if not flashy else St.pick(rng, [SHINY, REAL_GOLD, Color(0.92, 0.52, 0.68, K.ENAMEL / 255.0), MINTY])
	var grip: Color = POLYMER if rng.randf() < 0.6 else St.pick(rng, GUN_WOODS)
	var t := l * 0.055
	thing("handgun")
	inside(Transform3D(Basis(Vector3.BACK, turn), c), func():
		if rng.randf() < 0.35:
			inside(Transform3D(Basis.IDENTITY, Vector3(-l * 0.5, l * 0.1, 0)), revolver.bind(l, metal, grip, 6))
			return
		box(-l * 0.5, l * 0.5, l * 0.05, l * 0.21, -t, t, metal)
		box(-l * 0.44, l * 0.42, -l * 0.02, l * 0.05, -t * 0.9, t * 0.9, grip if rng.randf() < 0.3 else metal.darkened(0.15))
		post(Vector3(-l * 0.28, 0.0, 0), Vector2(l * 0.115, t), Vector3(-l * 0.38, -l * 0.46, 0), Vector2(l * 0.115, t), grip)
		bar([Vector3(-l * 0.14, -l * 0.02, 0), Vector3(-l * 0.10, -l * 0.16, 0), Vector3(l * 0.06, -l * 0.15, 0), Vector3(l * 0.09, -l * 0.02, 0)], l * 0.016, metal, 4))
	done()


## Something somebody needed money more than. On a shelf at (x, y, z), no wider than w and no higher than h.
func oddity(x: float, y: float, z: float, w: float, h: float, which := -1) -> void:
	which = rng.randi() % 13 if which < 0 else which
	var s := minf(w, h)
	inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)), Vector3(x, y, z)), _one_thing.bind(which, s, w, h))


func _one_thing(which: int, s: float, w: float, h: float) -> void:
	var c := _tone(TOYS[rng.randi() % TOYS.size()], K.PLASTIC)
	match which:
		0: # a toaster
			thing("toaster")
			soft(-s * 0.42, s * 0.42, 0.01, s * 0.52, -s * 0.24, s * 0.24, s * 0.09, SHINY)
			for q in 2:
				box(-s * 0.28, s * 0.28, s * 0.515, s * 0.53, -s * 0.13 + s * 0.17 * q, -s * 0.05 + s * 0.17 * q, SOOT, TOP)
			box(s * 0.42, s * 0.48, s * 0.28, s * 0.36, -s * 0.05, s * 0.05, SOOT)
			done()
		1: # a trumpet standing on its bell
			thing("trumpet")
			turned(0.0, 0.0, [Vector2(s * 0.24, 0.0), Vector2(s * 0.12, s * 0.10), Vector2(s * 0.045, s * 0.30), Vector2(s * 0.035, s * 0.96), Vector2(s * 0.06, s * 1.0)], 10, REAL_GOLD)
			bar([Vector3(s * 0.04, s * 0.36, 0), Vector3(s * 0.19, s * 0.40, 0), Vector3(s * 0.19, s * 0.80, 0), Vector3(s * 0.04, s * 0.84, 0)], s * 0.03, REAL_GOLD, 5)
			for q in 3:
				rod(Vector3(s * 0.05, s * (0.48 + 0.10 * q), 0), Vector3(s * 0.26, s * (0.48 + 0.10 * q), 0), s * 0.022, St.BRASS, 5)
			done()
		2: # a lamp, once grand
			thing("old_lamp")
			turned(0.0, 0.0, [Vector2(s * 0.18, 0.0), Vector2(s * 0.16, s * 0.06), Vector2(s * 0.05, s * 0.14), Vector2(s * 0.13, s * 0.28), Vector2(s * 0.04, s * 0.50)], 10, REAL_GOLD.darkened(0.15))
			turned(0.0, 0.0, [Vector2(s * 0.32, s * 0.50), Vector2(s * 0.18, s * 0.92), Vector2(0.0, s * 0.92)], 12, Color(0.92, 0.84, 0.66, K.CLOTH / 255.0))
			done()
		3: # a stereo
			thing("stereo")
			soft(-s * 0.48, s * 0.48, 0.0, s * 0.46, -s * 0.18, s * 0.18, s * 0.03, SOOT)
			for e: float in [-1.0, 1.0]:
				disc(Vector3(e * s * 0.28, s * 0.22, s * 0.18), s * 0.15, 0.006, DARK_STEEL, 12)
			bar([Vector3(-s * 0.36, s * 0.46, 0), Vector3(-s * 0.34, s * 0.60, 0), Vector3(s * 0.34, s * 0.60, 0), Vector3(s * 0.36, s * 0.46, 0)], s * 0.02, SHINY, 4)
			done()
		4: # a bowling ball in its bag, or without
			thing("bowling_ball")
			orb(Vector3(0, s * 0.33, 0), Vector3.ONE * s * 0.33, _tone(TOYS[rng.randi() % TOYS.size()], K.ENAMEL), 14, 8)
			for q in 3:
				orb(Vector3(-0.05 * s + 0.05 * s * q, s * 0.60, s * 0.14 + 0.04 * s * (q % 2)), Vector3.ONE * s * 0.026, SOOT, 5, 4)
			done()
		5: # a trophy for second place
			thing("trophy_cup")
			box(-s * 0.18, s * 0.18, 0.0, s * 0.18, -s * 0.18, s * 0.18, SOOT)
			turned(0.0, 0.0, [Vector2(s * 0.07, s * 0.18), Vector2(s * 0.03, s * 0.40), Vector2(s * 0.10, s * 0.50), Vector2(s * 0.20, s * 0.68), Vector2(s * 0.22, s * 0.88), Vector2(s * 0.17, s * 0.86)], 12, REAL_GOLD)
			for e: float in [-1.0, 1.0]:
				bar([Vector3(e * s * 0.20, s * 0.82, 0), Vector3(e * s * 0.34, s * 0.78, 0), Vector3(e * s * 0.30, s * 0.62, 0), Vector3(e * s * 0.15, s * 0.58, 0)], s * 0.02, REAL_GOLD, 4)
			done()
		6: # a drill
			thing("power_drill")
			soft(-s * 0.36, s * 0.24, s * 0.52, s * 0.80, -s * 0.11, s * 0.11, s * 0.05, c)
			rod(Vector3(s * 0.24, s * 0.66, 0), Vector3(s * 0.52, s * 0.66, 0), s * 0.035, SHINY, 6)
			post(Vector3(-s * 0.16, s * 0.14, 0), Vector2(s * 0.09, s * 0.08), Vector3(-s * 0.12, s * 0.54, 0), Vector2(s * 0.09, s * 0.08), SOOT)
			soft(-s * 0.32, s * 0.06, 0.0, s * 0.18, -s * 0.12, s * 0.12, s * 0.03, SOOT)
			done()
		7: # a gnome
			thing("garden_gnome")
			turned(0.0, 0.0, [Vector2(s * 0.20, 0.0), Vector2(s * 0.22, s * 0.20), Vector2(s * 0.14, s * 0.44)], 10, Color(0.20, 0.36, 0.66, K.PLASTIC / 255.0))
			orb(Vector3(0, s * 0.50, 0), Vector3.ONE * s * 0.13, PEACH, 9, 6)
			orb(Vector3(0, s * 0.40, s * 0.08), Vector3(s * 0.13, s * 0.15, s * 0.08), WHITE, 9, 6)
			turned(0.0, 0.0, [Vector2(s * 0.15, s * 0.56), Vector2(s * 0.07, s * 0.82), Vector2(0.0, s * 1.0)], 10, CANDY_RED)
			done()
		8: # books
			_goods("books", -w * 0.42, w * 0.42, 0.0, h, -0.12, 0.10)
		9: # a skull. Plastic, probably
			thing("plastic_skull")
			orb(Vector3(0, s * 0.46, 0), Vector3(s * 0.26, s * 0.28, s * 0.32), IVORY_PAWN, 12, 8)
			soft(-s * 0.14, s * 0.14, s * 0.04, s * 0.26, -s * 0.05, s * 0.24, s * 0.04, IVORY_PAWN)
			for e: float in [-1.0, 1.0]:
				orb(Vector3(e * s * 0.11, s * 0.45, s * 0.25), Vector3.ONE * s * 0.075, SOOT, 7, 5)
			box(-s * 0.11, s * 0.11, s * 0.14, s * 0.155, s * 0.24, s * 0.243, SOOT, FRONT)
			done()
		10: # a radio of the forties
			thing("old_radio")
			soft(-s * 0.40, s * 0.40, 0.0, s * 0.56, -s * 0.18, s * 0.18, s * 0.10, Color(0.40, 0.24, 0.13, K.WALNUT / 255.0))
			box(-s * 0.30, s * 0.04, s * 0.12, s * 0.44, s * 0.18, s * 0.185, Color(0.76, 0.64, 0.42, K.TWEED / 255.0), FRONT)
			disc(Vector3(s * 0.20, s * 0.32, s * 0.18), s * 0.11, 0.008, IVORY_PAWN, 12)
			done()
		11: # a helmet for a motorcycle somebody else pawned
			thing("motorcycle_helmet")
			orb(Vector3(0, s * 0.34, 0), Vector3(s * 0.32, s * 0.34, s * 0.36), _tone(TOYS[rng.randi() % TOYS.size()], K.ENAMEL), 14, 8)
			orb(Vector3(0, s * 0.36, s * 0.14), Vector3(s * 0.24, s * 0.13, s * 0.24), SOOT, 12, 6)
			done()
		_: # a box with the rest
			_carton_of(s)


func _carton_of(s: float) -> void:
	thing("carton")
	box(-s * 0.45, s * 0.45, 0.0, s * 0.55, -s * 0.30, s * 0.30, Color(0.72, 0.56, 0.38, K.CARTON / 255.0))
	print_front(-s * 0.20, s * 0.20, s * 0.08, s * 0.48, s * 0.302, W.of(W.GP_TICKET))
	done()


## Something behind glass, or on a shelf at y0 with room up to y1.
func gp_show(what: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var lean := func(layer: int, tile: float, count: float) -> void:
		# A tray that leans back, so that whoever stands before it can read the prices.
		var deep := z1 - z0
		var rise := minf(y1 - y0, deep * 0.45)
		var n := Vector3(0, deep, rise).normalized()
		var since := _b.v.size()
		quad(Vector3(x0, y0 + 0.01, z1), Vector3(x1, y0 + 0.01, z1), Vector3(x1, y0 + 0.01 + rise, z0), Vector3(x0, y0 + 0.01 + rise, z0), n, W.of(layer),
			Vector2(0, 0), Vector2((x1 - x0) / tile, 0), Vector2((x1 - x0) / tile, count), Vector2(0, count))
		goods({W.GP_RINGS: "gp_rings", W.GP_WATCHES: "gp_watches", W.GP_COINS: "gp_coins", W.GP_PHONES: "gp_phones", W.GP_KNIVES: "gp_knives"}[layer], since, x0, x1, 0, 1.0 / tile)
	match what:
		"rings": lean.call(W.GP_RINGS, 0.50, 1.0)
		"watches": lean.call(W.GP_WATCHES, 0.50, 1.0)
		"coins": lean.call(W.GP_COINS, 0.50, 1.0)
		"phones": lean.call(W.GP_PHONES, 0.62, 1.0)
		"knives":
			lean.call(W.GP_KNIVES, 0.60, 1.0)
		"pistols":
			flat(x0, x1, z0, z1, y0 + 0.008, Color(0.14, 0.18, 0.28, K.VELVET / 255.0))
			detail(true)
			var n := maxi(2, int((x1 - x0) / 0.24))
			for q in n:
				for r in 2:
					if rng.randf() < 0.12:
						continue
					var x := lerpf(x0, x1, (q + 0.5) / n)
					inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.35), Vector3(x, y0 + 0.05 + 0.03 * (1 - r), lerpf(z0, z1, 0.32 + 0.42 * r))), func(): pistol(Vector3.ZERO, 0.19, rng.randf_range(-0.08, 0.08)))
					box(x - 0.03, x + 0.03, y0 + 0.012, y0 + 0.030, lerpf(z0, z1, 0.32 + 0.42 * r) + 0.10, lerpf(z0, z1, 0.32 + 0.42 * r) + 0.103, YELLOW)
			detail(false)
		"optics": stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_OPTICS)
		"ammo": stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_AMMO_A if rng.randf() < 0.5 else W.GP_AMMO_B)
		"hunt": stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_HUNT)
		"used": stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_USED)
		"pledges": stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_PLEDGES)
		"games":
			var since := _b.v.size()
			patch(x0, x1, y0, y0 + minf(y1 - y0, 0.30), z1, print_of(K.G_GAMES), 0.0, maxf(0.5, roundf((x1 - x0) / 0.6) * 0.5), 0.0, 0.5)
			goods("g_games", since, x0, x1, 0, maxf(0.5, roundf((x1 - x0) / 0.6) * 0.5) / (x1 - x0))
		"cans":
			var n := maxi(2, int((x1 - x0) / 0.20))
			for q in n:
				if rng.randf() < 0.1:
					continue
				var a := lerpf(x0, x1, float(q) / n) + 0.01
				var b := lerpf(x0, x1, float(q + 1) / n) - 0.01
				var c := Color(0.27, 0.31, 0.19, K.ENAMEL / 255.0).lightened(rng.randf() * 0.08)
				thing("ammo_can")
				box(a, b, y0, y0 + 0.17, z0, z1, c, ALL & ~BOTTOM)
				box(a - 0.004, b + 0.004, y0 + 0.155, y0 + 0.185, z0 - 0.004, z1 + 0.004, c.darkened(0.12))
				detail(true)
				box(a + 0.03, b - 0.03, y0 + 0.05, y0 + 0.07, z1, z1 + 0.002, YELLOW, FRONT)
				detail(false)
				done()
		_:
			var x := x0
			while x < x1 - 0.12:
				var w := minf(rng.randf_range(0.20, 0.36), x1 - x)
				if rng.randf() < 0.92:
					oddity(x + w * 0.5, y0, (z0 + z1) * 0.5, w, minf(y1 - y0 - 0.02, 0.36))
				x += w + 0.02


# ------------------------------------------------------------------ the sales floor

## The counter: glass in front with things to buy behind it, or closed with a till on it.
func _gp_counter() -> void:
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
		gp_show(String(_d.goods), 0.03, _w - 0.03, 0.42, y - 0.03, 0.05, z1 - 0.05)
		gp_show(String(_d.goods), 0.03, _w - 0.03, y, _h - 0.05, 0.05, z1 - 0.12)
		box(0.02, _w - 0.02, _h - 0.045, _h - 0.03, z1 - 0.03, z1 - 0.01, LAMP, FRONT | BOTTOM)
		box(0, _w, _h - 0.03, _h, 0, z1, GLASS)
		box(0, _w, _h - 0.03, _h, z1, _dp, _t("line"))
		box(0, _w, _h - 0.03, _h + 0.002, 0, 0.16, _t("table"))
	else:
		soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, _t("table"))
		if _w > 0.8:
			print_front(_w * 0.5 - 0.20, _w * 0.5 + 0.20, 0.45, 0.85, z1 + 0.003, _mine(W.GA_FACE))
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.5), AABB(Vector3(0, 0.42, 0), Vector3(_w, _h - 0.42, _dp)))
		_container(parts[1], 1.0 - float(_opt("share", 0.5)), AABB(Vector3.ZERO, Vector3(_w, 0.42, _dp)))
	if _opt("till", false):
		var x := _w * 0.5
		soft(x - 0.17, x + 0.17, _h, _h + 0.07, 0.12, 0.44, 0.012, SOOT)
		inside(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.35), Vector3(x, _h + 0.07, 0.24)), func():
			soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, SOOT)
			print_front(-0.155, 0.155, 0.015, 0.255, 0.002, W.of(W.GP_GUN_TILL if _guns_sold() else W.GP_PAWN_TILL)))
		detail(true)
		soft(x + 0.24, x + 0.33, _h, _h + 0.05, 0.40, 0.54, 0.010, DARK_STEEL)
		_impulse(x - 0.36, _h, 0.38)
		detail(false)
		return
	detail(true)
	match rng.randi() % 5:
		0: # sign here
			print_top(_w * 0.5 - 0.11, _w * 0.5 + 0.11, 0.26, 0.48, _h + 0.003, W.of(W.GP_FORM if _guns_sold() else W.GP_TICKET))
			rod(Vector3(_w * 0.5 + 0.12, _h + 0.006, 0.28), Vector3(_w * 0.5 + 0.17, _h + 0.006, 0.42), 0.005, SOOT, 4)
		1: _impulse(_w * 0.35, _h, 0.36)
		2: # scales for gold; or a gun on a mat
			if _guns_sold():
				soft(_w * 0.5 - 0.30, _w * 0.5 + 0.30, _h, _h + 0.006, 0.14, 0.50, 0.003, Color(0.20, 0.34, 0.24, K.CLOTH / 255.0))
				inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.5, _h + 0.02, 0.34)), func(): pistol(Vector3.ZERO, 0.22, 0.2))
			else:
				soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h, _h + 0.05, 0.24, 0.46, 0.010, SHINY)
				turned(_w * 0.5, 0.33, [Vector2(0.03, _h + 0.05), Vector2(0.075, _h + 0.065), Vector2(0.0, _h + 0.062)], 12, SHINY)
				box(_w * 0.5 - 0.06, _w * 0.5 + 0.06, _h + 0.015, _h + 0.04, 0.46, 0.463, W.of(W.GLOW_GREEN), FRONT)
				orb(Vector3(_w * 0.5, _h + 0.075, 0.33), Vector3(0.03, 0.012, 0.03), REAL_GOLD, 8, 4)
	detail(false)


## What lies next to the till for people who can't stop. Each chain has its own.
func _impulse(x: float, y: float, z: float) -> void:
	match _chain():
		GunPawn.GRANNY:
			# Cookies on a plate.
			turned(x, z, [Vector2(0.05, y), Vector2(0.12, y + 0.012), Vector2(0.0, y + 0.010)], 12, WHITE)
			for q in 6:
				var a := q * 1.25
				turned(x + cos(a) * 0.05 * minf(q, 1), z + sin(a) * 0.05 * minf(q, 1), [Vector2(0.038, y + 0.012 + 0.006 * (q % 2)), Vector2(0.036, y + 0.026 + 0.006 * (q % 2)), Vector2(0.0, y + 0.028 + 0.006 * (q % 2))], 8, BUN)
		GunPawn.MINT:
			turned(x, z, [Vector2(0.09, y), Vector2(0.10, y + 0.16), Vector2(0.08, y + 0.19)], 12, CLEAR)
			for q in 7:
				inside(Transform3D(Basis(Vector3.UP, q * 1.1) * Basis(Vector3.RIGHT, 0.9), Vector3(x + 0.045 * cos(q * 2.1), y + 0.18 + 0.012 * (q % 3), z + 0.045 * sin(q * 2.1))), func(): peppermint(Vector3.ZERO, 0.032, 0.022))
		GunPawn.LOOGIE:
			_spittoon(x, z, 0.09, 0.14, y)
		GunPawn.DEAD:
			oddity(x, y, z, 0.20, 0.18, 9)
		GunPawn.PAWNO:
			oddity(x, y, z, 0.22, 0.22, 6)
		GunPawn.PRAWN:
			turned(x, z, [Vector2(0.09, y), Vector2(0.10, y + 0.05), Vector2(0.0, y + 0.045)], 12, WHITE)
			for q in 5:
				bar([Vector3(x + 0.05 * cos(q * 1.26), y + 0.06, z + 0.05 * sin(q * 1.26)), Vector3(x + 0.09 * cos(q * 1.26 + 0.4), y + 0.08, z + 0.09 * sin(q * 1.26 + 0.4)), Vector3(x + 0.09 * cos(q * 1.26 + 0.8), y + 0.05, z + 0.09 * sin(q * 1.26 + 0.8))], 0.013, SHRIMP, 5)
		_:
			# A box of single shells.
			thing("ammo_shells")
			box(x - 0.09, x + 0.09, y, y + 0.07, z - 0.07, z + 0.07, _t("line"))
			print_top(x - 0.082, x + 0.082, z - 0.062, z + 0.062, y + 0.071, W.of(W.GP_BRASS))
			done()


## The boards over the counter, side by side.
func _gp_board() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, _t("main"))
	var page := int(_l.get("page", 0)) % 5
	var in_ := 0.03
	match page:
		1:
			gp_name(in_, _w - in_, _h * 0.5 - (_w - in_ * 2) * 0.1 + 0.18, _h * 0.5 + (_w - in_ * 2) * 0.1 + 0.18, _dp)
			gp_dept(5, _w * 0.12, _w * 0.88, 0.10, 0.10 + _w * 0.095, _dp)
		0, 3:
			for q in 3:
				var y := _h - 0.06 - (q + 1) * 0.225
				var n: int = [[0, 1, 2], [3, 4, 7]][page / 3][q]
				box(0.10, _w - 0.10, y - 0.012, y + 0.142, _dp - 0.01, _dp - 0.004, _t("line"), FRONT)
				gp_dept(n, 0.11, _w - 0.11, y, y + (_w - 0.22) * 0.125, _dp)
		_:
			var prints: Array = [_mine(W.GA_STACK), W.of(W.GP_RULES) if _guns_sold() else W.of(W.GP_RATES)] if page == 2 else [_mine(W.GA_POSTER_A), _mine(W.GA_POSTER_B)]
			var s := minf(_h - 0.06, _w * 0.5 - 0.03)
			for q in 2:
				var x := _w * (0.25 + 0.5 * q)
				print_front(x - s * 0.5, x + s * 0.5, _h * 0.5 - s * 0.5, _h * 0.5 + s * 0.5, _dp, prints[q])


## Long guns side by side, muzzles up; under them a cupboard, or none in the vault.
func _gp_gunrack() -> void:
	var bare: bool = _opt("bare", false)
	var y0 := 0.12 if bare else 0.72
	box(0, _w, 0, y0, 0, _dp, _t("main") if not bare else DARK_STEEL, ALL)
	if not bare:
		soft(-0.01, _w + 0.01, y0, y0 + 0.035, 0, _dp + 0.01, 0.008, _t("table"))
		_cupboard_doors(y0)
		_container(_d.parts[0], _d.share, AABB(Vector3(0, y0, 0), Vector3(_w, _h - y0, _dp)))
		_container(_d.parts[1], 1.0 - float(_d.share), AABB(Vector3.ZERO, Vector3(_w, y0, _dp)))
		y0 += 0.035
	var back := _t("wood") if not bare else DARK_STEEL.darkened(0.2)
	box(0, _w, y0, _h, 0, 0.025, back)
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, y0, _h, 0.025, _dp * 0.55, back, ALL & ~BACK)
	var long := minf(_h - y0 - 0.06, 1.18)
	box(0.03, _w - 0.03, y0 + long * 0.70, y0 + long * 0.70 + 0.035, 0.025, 0.12, _t("line") if not bare else SOOT)
	box(0.03, _w - 0.03, _h - 0.03, _h, 0.025, _dp * 0.55, back)
	var n := int((_w - 0.10) / 0.115)
	for q in n:
		if rng.randf() < 0.14:
			continue
		var x := 0.06 + (_w - 0.12) * (q + 0.5) / n
		# The butt stands out, the barrel leans on the rail.
		inside(Transform3D(Basis(Vector3.RIGHT, -0.10) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y0 + 0.012, _dp * 0.55 - 0.03)), func(): any_gun(long * rng.randf_range(0.90, 1.0), 5))
		detail(true)
		if rng.randf() < 0.7:
			box(x - 0.022, x + 0.022, y0 + long * 0.33, y0 + long * 0.33 + 0.06, _dp * 0.55 + 0.02, _dp * 0.55 + 0.022, [YELLOW, WHITE][rng.randi() % 2], FRONT | BACK)
		detail(false)


func _cupboard_doors(y1: float) -> void:
	var n := maxi(2, int(_w / 0.55))
	for q in n:
		var a := _w * q / n + 0.008
		var b := _w * (q + 1) / n - 0.008
		soft(a, b, 0.09, y1 - 0.02, _dp, _dp + 0.018, 0.006, _t("main"))
		detail(true)
		box(b - 0.06 if q % 2 == 0 else a + 0.05, b - 0.05 if q % 2 == 0 else a + 0.06, y1 * 0.60, y1 * 0.60 + 0.14, _dp + 0.018, _dp + 0.035, _t("line"))
		detail(false)


## Long guns across a wall one over the other, handguns between them.
func _gp_gunboard() -> void:
	var y0 := 0.72
	box(0, _w, 0, y0, 0, _dp, _t("main"))
	soft(-0.01, _w + 0.01, y0, y0 + 0.035, 0, _dp + 0.01, 0.008, _t("table"))
	_cupboard_doors(y0)
	_container(_d.parts[0], _d.share, AABB(Vector3(0, y0, 0), Vector3(_w, _h - y0, _dp)))
	_container(_d.parts[1], 1.0 - float(_d.share), AABB(Vector3.ZERO, Vector3(_w, y0, _dp)))
	y0 += 0.035
	box(0, _w, y0, _h, 0, 0.03, Color(0.44, 0.45, 0.47, K.SLATS / 255.0) if _chain() != GunPawn.BARE_ARMS else Color(0.70, 0.50, 0.32, K.SLATS / 255.0))
	box(0, _w, _h - 0.05, _h, 0.03, 0.06, _t("line"))
	var rows := int((_h - y0 - 0.10) / 0.21)
	for q in rows:
		var y := y0 + 0.14 + q * 0.21
		if _w > 1.9 and q % 2 == 1:
			for k in 2:
				inside(Transform3D(Basis.IDENTITY, Vector3(_w * (0.03 + 0.49 * k), y, 0.075)), func(): any_gun(minf(_w * 0.45, 0.95), 5))
			continue
		var long := minf(_w * 0.90, 1.16)
		if _w - long > 0.42:
			pistol(Vector3(long + 0.10 + (_w - long - 0.10) * 0.5, y, 0.065), 0.22)
		inside(Transform3D(Basis.IDENTITY, Vector3(0.04, y, 0.075)), func(): any_gun(long * rng.randf_range(0.9, 1.0), 5))
	detail(true)
	for q in rows:
		for k in 2:
			box(_w * (0.22 + 0.34 * k), _w * (0.22 + 0.34 * k) + 0.012, y0 + 0.095 + q * 0.21, y0 + 0.12 + q * 0.21, 0.03, 0.10, DARK_STEEL)
	detail(false)


## Behind the counter of a pawn shop.
func _gp_backbar() -> void:
	box(0, _w, 0, 0.86, 0, _dp, _t("main"), ALL & ~TOP)
	soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, _t("table"))
	_container(_d.parts[0], 0.45, AABB(Vector3(0, 0.90, 0), Vector3(_w, _h - 0.90, _dp)))
	_container(_d.parts[1], 0.55, AABB(Vector3.ZERO, Vector3(_w, 0.90, _dp)))
	_cupboard_doors(0.86)
	box(0, _w, 0.90, _h, 0, 0.02, _t("wood"))
	if _opt("chains", false):
		box(0.02, _w - 0.02, 0.96, _h - 0.03, 0.02, 0.06, _t("line"))
		var n := maxf(1.0, roundf((_w - 0.08) / (_h - 1.05)))
		patch(0.04, _w - 0.04, 0.98, _h - 0.05, 0.065, W.of(W.GP_CHAINS), 0.0, n, 0.0, 1.0)
		detail(true)
		# More of them on two busts on the board.
		for q in 2:
			var x := _w * (0.28 + 0.44 * q)
			turned(x, _dp - 0.14, [Vector2(0.075, 0.90), Vector2(0.08, 1.02), Vector2(0.045, 1.08), Vector2(0.04, 1.14), Vector2(0.0, 1.15)], 10, SOOT)
			for k in 2:
				hoop(Vector3(x, 1.045 - 0.02 * k, _dp - 0.075), 0.045 + 0.012 * k, 0.005, REAL_GOLD, 10, 4)
		detail(false)
		return
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.90, _h, 0, _dp * 0.72, _t("wood"), ALL & ~BACK, true)
	for q in 3:
		var y := lerpf(0.90, _h - 0.03, q / 3.0)
		if q > 0:
			box(0.03, _w - 0.03, y - 0.025, y, 0.02, _dp * 0.72, _t("wood"))
			box(0.03, _w - 0.03, y - 0.024, y - 0.010, _dp * 0.72, _dp * 0.72 + 0.004, _t("line"), FRONT)
		gp_show(["junk", "pledges", "junk"][(q + rng.randi()) % 3], 0.05, _w - 0.05, y, y + (_h - 0.93) / 3.0 - 0.04, 0.04, _dp * 0.66)


## Shelves along a wall, the name of the department over them.
func _gp_shelf() -> void:
	var what: String = _d.goods
	var no: int = {"ammo": 2, "hunt": 6, "optics": 0, "camo": 6, "used": 3, "games": 2, "junk": 6}[what]
	box(0, _w, 0, 0.12, 0, _dp, _t("main"))
	box(0, _w, 0.12, _h, 0, 0.03, _t("wood"))
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.12, _h - 0.02, 0.0, _dp - 0.06, _t("wood"), SIDES, true)
	var top := _h - 0.30
	if what == "camo":
		_camouflage(top)
	else:
		var levels := 4
		for q in levels:
			var y := lerpf(0.12, top, float(q) / levels)
			var room := (top - 0.12) / levels
			if q > 0:
				box(0.03, _w - 0.03, y - 0.02, y, 0.03, _dp - 0.06, _t("wood"))
			box(0.03, _w - 0.03, y - 0.03, y + 0.012, _dp - 0.06, _dp - 0.05, _t("line"), FRONT | TOP)
			gp_show(what, 0.05, _w - 0.05, y, y + room - 0.05, 0.05, _dp - 0.10)
	box(0, _w, top, _h, 0, _dp - 0.04, _t("main"))
	var half := minf(_w * 0.5 - 0.03, 0.74)
	gp_dept(no, _w * 0.5 - half, _w * 0.5 + half, top + 0.15 - half * 0.125, top + 0.15 + half * 0.125, _dp - 0.037)


## Jackets nobody can see on a rail nobody can find.
func _camouflage(top: float) -> void:
	var y := top - 0.06
	rod(Vector3(0.03, y, _dp * 0.5), Vector3(_w - 0.03, y, _dp * 0.5), 0.014, SHINY, 6)
	var n := int((_w - 0.10) / 0.085)
	for q in n:
		var x := 0.07 + (_w - 0.14) * (q + 0.5) / n
		var long := rng.randf_range(0.62, 0.82)
		var orange := rng.randf() < 0.14
		var c: Color = HUNTER if orange else W.of(W.GP_CAMO, rng.randf_range(0.75, 1.0))
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), Vector3(x, y - 0.05, _dp * 0.5)), func():
			for e: float in [-0.028, 0.028]:
				quad(Vector3(e, -long, -0.17), Vector3(e, -long, 0.17), Vector3(e * 0.4, 0.0, 0.11), Vector3(e * 0.4, 0.0, -0.11), Vector3(signf(e), 0, 0), c, Vector2(0, 0), Vector2(0.7, 0), Vector2(0.62, 1.4), Vector2(0.08, 1.4))
			quad(Vector3(-0.028, -long, 0.17), Vector3(0.028, -long, 0.17), Vector3(0.011, 0, 0.11), Vector3(-0.011, 0, 0.11), Vector3.BACK, c, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 1.4), Vector2(0, 1.4)))
	for q in 3:
		box(_w * (0.06 + 0.31 * q), _w * (0.06 + 0.31 * q) + 0.27, 0.12, 0.30, 0.06, _dp - 0.10, Color(0.34, 0.24, 0.15, K.LEATHER_WORN / 255.0) if q == 1 else W.of(W.GP_CAMO, 0.9))


## A board with holes and hooks.
func _gp_pegwall() -> void:
	box(0, _w, 0, 0.42, 0, _dp, _t("main"))
	soft(0, _w, 0.42, 0.45, 0, _dp, 0.006, _t("table"))
	gp_show("ammo" if _d.goods == "pistols" else "used", 0.03, _w - 0.03, 0.45, 0.80, 0.05, _dp - 0.05)
	box(0, _w, 0.45, _h, 0, 0.03, _t("wood"))
	var top := _h - 0.26
	var y0 := 0.86
	if _d.goods == "pistols":
		var n := maxf(1.0, roundf((_w - 0.06) / (top - y0)))
		patch(0.03, _w - 0.03, y0, top, 0.035, W.of(W.GP_PISTOLS), 0.0, n, 0.0, 1.0)
		var cols := int(_w / 0.30)
		for q in cols:
			for r in 2:
				if rng.randf() < 0.8:
					pistol(Vector3(_w * (q + 0.5) / cols, y0 + 0.22 + r * 0.46, 0.075), 0.23)
	else:
		box(0.03, _w - 0.03, y0, top, 0.03, 0.036, Color(0.72, 0.58, 0.42, K.PERFORATED / 255.0), FRONT)
		var cols := int(_w / 0.24)
		for q in cols:
			for r in 3:
				if rng.randf() < 0.85:
					_hand_tool(_w * (q + 0.5) / cols, y0 + 0.20 + r * (top - y0 - 0.14) / 3.0, 0.06)
	box(0, _w, top, _h, 0, _dp - 0.08, _t("main"))
	var half := minf(_w * 0.5 - 0.03, 0.74)
	gp_dept(1 if _d.goods == "pistols" else 3, _w * 0.5 - half, _w * 0.5 + half, top + 0.13 - half * 0.125, top + 0.13 + half * 0.125, _dp - 0.077)


## A tool on its hook, its middle at x, y.
func _hand_tool(x: float, y: float, z: float) -> void:
	var c: Color = St.pick(rng, [Color(0.80, 0.14, 0.10, K.PLASTIC / 255.0), Color(0.92, 0.68, 0.12, K.PLASTIC / 255.0), Color(0.14, 0.36, 0.62, K.PLASTIC / 255.0), Color(0.52, 0.34, 0.20, K.OAK / 255.0)])
	match rng.randi() % 5:
		0: # hammer
			thing("hammer")
			rod(Vector3(x, y - 0.14, z), Vector3(x, y + 0.12, z), 0.013, c, 5)
			box(x - 0.055, x + 0.055, y + 0.10, y + 0.135, z - 0.016, z + 0.016, STEEL)
			done()
		1: # wrench
			thing("wrench")
			box(x - 0.012, x + 0.012, y - 0.11, y + 0.09, z - 0.006, z + 0.006, SHINY)
			hoop(Vector3(x, y + 0.11, z), 0.024, 0.008, SHINY, 8, 4)
			hoop(Vector3(x, y - 0.13, z), 0.020, 0.008, SHINY, 8, 4)
			done()
		2: # saw
			thing("handsaw")
			quad(Vector3(x - 0.02, y - 0.17, z), Vector3(x + 0.03, y - 0.17, z), Vector3(x + 0.06, y + 0.08, z), Vector3(x - 0.05, y + 0.08, z), Vector3.BACK, STEEL, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.3), Vector2(0, 0.3))
			soft(x - 0.055, x + 0.065, y + 0.07, y + 0.17, z - 0.012, z + 0.012, 0.01, c)
			done()
		3: # pliers
			thing("pliers")
			for s: float in [-1.0, 1.0]:
				rod(Vector3(x + s * 0.035, y - 0.11, z), Vector3(x - s * 0.004, y + 0.04, z), 0.011, c, 5)
				rod(Vector3(x - s * 0.004, y + 0.04, z), Vector3(x + s * 0.010, y + 0.11, z), 0.011, STEEL, 5)
			done()
		_: # a drill with its cord
			thing("power_drill")
			soft(x - 0.08, x + 0.05, y + 0.02, y + 0.09, z - 0.028, z + 0.028, 0.014, c)
			rod(Vector3(x + 0.05, y + 0.055, z), Vector3(x + 0.12, y + 0.055, z), 0.008, STEEL, 5)
			box(x - 0.055, x - 0.015, y - 0.09, y + 0.03, z - 0.02, z + 0.02, SOOT)
			done()


## Televisions of every age, all on.
func _gp_tvwall() -> void:
	box(0, _w, 0, 0.16, 0, _dp, _t("main"))
	box(0, _w, 0.16, _h, 0, 0.03, _t("wood"))
	for y: float in [0.90, 1.55]:
		box(0, _w, y - 0.03, y, 0.03, _dp - 0.08, _t("wood"))
		box(0, _w, y - 0.03, y, _dp - 0.08, _dp - 0.07, _t("line"), FRONT)
	# Parts of the print that show one screen each: u0, u1, v0, v1.
	const SCREENS := [[0.03, 0.57, 0.66, 0.97], [0.64, 0.95, 0.79, 0.96], [0.64, 0.95, 0.47, 0.71], [0.04, 0.38, 0.39, 0.59], [0.03, 0.45, 0.03, 0.33], [0.53, 0.95, 0.05, 0.40]]
	var no := rng.randi()
	for r in 3:
		var y: float = [0.16, 0.90, 1.55][r]
		var high: float = [0.62, 0.55, minf(_h - 1.60, 0.52)][r]
		var x := 0.04
		while x < _w - 0.35:
			var w := minf(rng.randf_range(0.55, 0.95), _w - 0.04 - x)
			var h := minf(high, w * 0.66)
			var old := rng.randf() < 0.45 and r < 2
			var e: Array = SCREENS[no % 6]
			no += 1
			var z := _dp - 0.12
			if old:
				soft(x, x + w, y, y + h, 0.05, z, 0.03, Color(0.36, 0.24, 0.15, K.WALNUT / 255.0) if rng.randf() < 0.5 else SOOT)
				soft(x + w * 0.06, x + w * 0.76, y + h * 0.08, y + h * 0.92, z - 0.01, z + 0.012, 0.012, SOOT)
				patch(x + w * 0.09, x + w * 0.73, y + h * 0.12, y + h * 0.88, z + 0.014, W.of(W.GP_TVS), e[0], e[1], e[2], e[3])
				for q in 2:
					disc(Vector3(x + w * 0.87, y + h * (0.74 - 0.26 * q), z), w * 0.045, 0.02, SHINY, 8)
				if rng.randf() < 0.6:
					for s: float in [-1.0, 1.0]:
						rod(Vector3(x + w * 0.4, y + h, 0.2), Vector3(x + w * 0.4 + s * 0.14, minf(y + h + 0.13, y + high + 0.08), 0.2), 0.004, SHINY, 4)
			else:
				soft(x, x + w, y + 0.04, y + h, z - 0.10, z - 0.05, 0.008, SOOT)
				box(x + w * 0.4, x + w * 0.6, y, y + 0.05, z - 0.16, z, SOOT)
				patch(x + 0.012, x + w - 0.012, y + 0.055, y + h - 0.012, z - 0.048, W.of(W.GP_TVS), e[0], e[1], e[2], e[3])
			detail(true)
			box(x + w * 0.70, x + w * 0.86, y - 0.045, y - 0.005, _dp - 0.07, _dp - 0.066, YELLOW, FRONT)
			detail(false)
			x += w + 0.05


## A table in the middle, things on show all round.
func _gp_island() -> void:
	var top := String(_d.top)
	if top == "ammo":
		# Boxes stacked on a pallet, some gone.
		_pallet_under()
		var rows := int((_h - 0.13) / 0.23)
		var nx := maxi(2, roundi(_w / 0.36))
		var nz := maxi(2, roundi(_dp / 0.32))
		for r in rows:
			for q in nx:
				for k in nz:
					if r == rows - 1 and rng.randf() < 0.45 or r == rows - 2 and rng.randf() < 0.1:
						continue
					var a := _w * q / nx + 0.006
					var b := _w * (q + 1) / nx - 0.006
					var c := _dp * k / nz + 0.006
					var e := _dp * (k + 1) / nz - 0.006
					var y := 0.13 + r * 0.23
					box(a, b, y, y + 0.224, c, e, Color(0.72, 0.56, 0.38, K.CARDBOARD / 255.0), (LEFT if q == 0 else 0) | (RIGHT if q == nx - 1 else 0) | (BACK if k == 0 else 0) | TOP | (FRONT if k == nz - 1 else 0))
					if k == nz - 1 or k == 0:
						inside(Transform3D(Basis(Vector3.UP, 0.0 if k > 0 else PI), Vector3((a + b) * 0.5, y, e if k > 0 else c)), func(): patch(-(b - a) * 0.42, (b - a) * 0.42, 0.02, 0.17, 0.003, W.of(W.GP_AMMO_B), 0.25 * ((q + r) % 4), 0.25 * ((q + r) % 4) + 0.5, 0.0, 1.0))
		_sale_sign(_w * 0.5, _h - 0.10, _dp * 0.5)
		return
	box(0.05, _w - 0.05, 0.0, 0.10, 0.05, _dp - 0.05, SOOT, SIDES)
	box(0, _w, 0.10, _h - 0.04, 0, _dp, _t("main"), SIDES)
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3(_w * turn, 0, _dp * turn)), func(): print_front(_w * 0.5 - 0.22, _w * 0.5 + 0.22, _h * 0.5 - 0.20, _h * 0.5 + 0.24, _dp + 0.003, _mine(W.GA_FACE)))
	soft(-0.02, _w + 0.02, _h - 0.04, _h, -0.02, _dp + 0.02, 0.012, _t("table"))
	match top:
		"guns":
			# On a stand like a tent, guns on both sides.
			for x: float in [0.10, _w - 0.14]:
				post(Vector3(x + 0.02, _h, 0.14), Vector2(0.02, 0.02), Vector3(x + 0.02, _h + 0.62, _dp * 0.5), Vector2(0.02, 0.02), _t("line"))
				post(Vector3(x + 0.02, _h, _dp - 0.14), Vector2(0.02, 0.02), Vector3(x + 0.02, _h + 0.62, _dp * 0.5), Vector2(0.02, 0.02), _t("line"))
			for turn in 2:
				for q in 3:
					inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3(_w * turn, _h, _dp * turn)) * Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(_w * 0.5, 0.13 + 0.17 * q, _dp - 0.10 - 0.105 * q)), func(): inside(Transform3D(Basis.IDENTITY, Vector3(-minf(_w * 0.46, 0.56), 0, 0)), func(): any_gun(minf(_w * 0.92, 1.12), 6)))
		"junk":
			gp_show("junk", 0.08, _w - 0.08, _h, _h + 0.42, 0.08, _dp * 0.5)
			gp_show("junk", 0.08, _w - 0.08, _h, _h + 0.32, _dp * 0.5, _dp - 0.06)
			_sale_sign(_w * 0.5, _h, _dp * 0.5)
		"rings":
			for turn in 2:
				inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3(_w * turn, 0, _dp * turn)), func(): gp_show(["rings", "watches"][turn], 0.06, _w - 0.06, _h, _h + 0.20, _dp * 0.5, _dp - 0.05))
			for e: Array in [[0.02, _w - 0.02, _h + 0.24, _h + 0.255, 0.02, _dp - 0.02]]:
				box(e[0], e[1], e[2], e[3], e[4], e[5], GLASS)
			for p in _corners(0.03):
				box(p.x - 0.008, p.x + 0.008, _h, _h + 0.24, p.y - 0.008, p.y + 0.008, _t("line"), SIDES)
		_:
			for turn in 2:
				inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3(_w * turn, 0, _dp * turn)), func(): gp_show(top, 0.06, _w - 0.06, _h, _h + 0.30, _dp * 0.5 + 0.02, _dp - 0.08))
			box(0.05, _w - 0.05, _h, _h + 0.20, _dp * 0.5 - 0.01, _dp * 0.5 + 0.01, _t("wood"))


func _pallet_under() -> void:
	for x: float in [0.0, _w * 0.5 - 0.05, _w - 0.10]:
		box(x, x + 0.10, 0.0, 0.09, 0.0, _dp, PALLET)
	for q in 5:
		box(0, _w, 0.09, 0.115, _dp * q / 5.0 + 0.01, _dp * (q + 1) / 5.0 - 0.03, PALLET)


## A card on a stick.
func _sale_sign(x: float, y: float, z: float) -> void:
	rod(Vector3(x, y, z), Vector3(x, y + 0.42, z), 0.007, SHINY, 5)
	for turn in 2:
		inside(Transform3D(Basis(Vector3.UP, PI * turn), Vector3(x, y + 0.40, z)), func(): print_front(-0.15, 0.15, 0.0, 0.30, 0.004, _mine(W.GA_POSTER_A + turn)))


## A deer's head on a board; the dead have a skull, the granny a doily.
func _gp_trophy() -> void:
	var x := _w * 0.5
	var y := _h * 0.30
	turned_out(x, y, 0.0, [Vector2(0.20, 0.0), Vector2(0.21, 0.02), Vector2(0.17, 0.035), Vector2(0.0, 0.035)], 14, _t("wood"))
	var dead := _chain() == GunPawn.DEAD
	var hide := Color(0.52, 0.36, 0.22, K.VELVET / 255.0) if not dead else IVORY_PAWN
	if _chain() == GunPawn.GRANNY:
		hoop(Vector3(x, y, 0.03), 0.24, 0.03, LACE, 16, 5)
	if not dead:
		limb(Vector3(x, y - 0.05, 0.03), Vector3(x, y + 0.13, 0.24), 0.135, 0.090, hide, 10)
	limb(Vector3(x, y + 0.15, 0.20), Vector3(x, y + 0.05, 0.46), 0.085, 0.045, hide, 10)
	orb(Vector3(x, y + 0.03, 0.49), Vector3(0.042, 0.034, 0.030), SOOT, 8, 5)
	for s: float in [-1.0, 1.0]:
		orb(Vector3(x + s * 0.070, y + 0.16, 0.29), Vector3(0.018, 0.020, 0.018), SOOT, 6, 5)
		if not dead:
			limb(Vector3(x + s * 0.07, y + 0.21, 0.17), Vector3(x + s * 0.21, y + 0.25, 0.14), 0.030, 0.014, hide, 6)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(x, y + 0.22, 0.20)), func(): antlers(minf(_w * 0.62, 0.56)))
	if _chain() == GunPawn.COMPENSATOR:
		# Somebody gave him sunglasses.
		for s: float in [-1.0, 1.0]:
			soft(x + s * 0.045 - 0.036, x + s * 0.045 + 0.036, y + 0.145, y + 0.19, 0.31, 0.345, 0.008, SOOT)
	elif _chain() == GunPawn.MINT:
		peppermint(Vector3(x, y - 0.02, 0.50), 0.05, 0.03)


## The antlers of a deer, about r wide on each side.
func antlers(r: float) -> void:
	var c := Color(0.86, 0.78, 0.62, K.PLASTIC / 255.0)
	for s: float in [-1.0, 1.0]:
		var pts := [Vector3(s * 0.12, 0, 0) * r, Vector3(s * 0.40, 0.16, 0.02) * r, Vector3(s * 0.66, 0.42, 0.04) * r, Vector3(s * 0.70, 0.75, 0.08) * r, Vector3(s * 0.55, 1.02, 0.14) * r]
		for q in 4:
			limb(pts[q], pts[q + 1], r * (0.055 - 0.009 * q), r * (0.046 - 0.009 * q), c, 6)
		for e: Array in [[1, 0.30, 0.55], [2, 0.50, 0.86], [3, 0.92, 0.98], [2, 0.92, 0.55]]:
			limb(pts[e[0]], Vector3(s * float(e[1]), e[2], 0.12) * r, r * 0.032, r * 0.010, c, 5)


## The bear before he met a gym, on a rock among fir trees.
func _gp_diorama() -> void:
	var rock := Color(0.46, 0.45, 0.42, K.GRANITE / 255.0)
	for e: Array in [[0.5, 0.5, 1.0, 0.85], [0.26, 0.42, 0.62, 1.15], [0.74, 0.38, 0.70, 1.0], [0.5, 0.30, 0.55, 1.5], [0.62, 0.72, 0.5, 0.45]]:
		turned(_w * float(e[0]), _dp * float(e[1]), [Vector2(minf(_w, _dp) * 0.48 * float(e[2]), 0.0), Vector2(minf(_w, _dp) * 0.40 * float(e[2]), float(e[3]) * 0.55), Vector2(minf(_w, _dp) * 0.22 * float(e[2]), e[3]), Vector2(0.0, e[3])], 7, rock.lightened(rng.randf_range(-0.05, 0.08)))
	bump(0.1, _w - 0.1, 0.0, 1.2, 0.1, _dp - 0.1)
	inside(Transform3D(Basis(Vector3.UP, 0.3), Vector3(_w * 0.26, 1.10, _dp * 0.42)), func():
		inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.85), Vector3.ZERO), _wild_bear))
	for e: Array in [[0.80, 0.30, 1.0], [0.55, 0.22, 1.35], [0.92, 0.62, 0.35]]:
		var x := _w * float(e[0])
		var z := _dp * float(e[1])
		var y: float = e[2]
		var h := _h - y
		rod(Vector3(x, y - 0.3, z), Vector3(x, y + h * 0.3, z), 0.05, LODGE_WOOD, 6)
		for q in 4:
			turned(x, z, [Vector2(h * (0.26 - 0.055 * q), y + h * (0.16 + 0.19 * q)), Vector2(h * 0.03, y + h * (0.42 + 0.19 * q)), Vector2(0.0, y + h * (0.43 + 0.19 * q))], 8, LEAF_DARK.lightened(0.04 * q))
	inside(Transform3D(Basis(Vector3.UP, -0.5), Vector3(_w * 0.72, 0.42, _dp * 0.74)), func(): _goose())


## On his hind legs, as they never stand.
func _wild_bear() -> void:
	orb(Vector3(0, 0.95, 0), Vector3(0.42, 0.62, 0.36), FUR, 14, 9)
	for s: float in [-1.0, 1.0]:
		limb(Vector3(s * 0.20, 0.50, 0.02), Vector3(s * 0.24, 0.10, 0.05), 0.19, 0.15, FUR)
		limb(Vector3(s * 0.34, 1.30, 0.05), Vector3(s * 0.52, 1.62, 0.32), 0.15, 0.11, FUR)
		for q in 4:
			limb(Vector3(s * 0.52 - 0.06 + 0.04 * q, 1.70, 0.38), Vector3(s * 0.52 - 0.06 + 0.04 * q, 1.70, 0.50), 0.016, 0.006, SOOT, 4)
		orb(Vector3(s * 0.17, 1.93, 0.0), Vector3(0.075, 0.08, 0.05), FUR, 8, 5)
		orb(Vector3(s * 0.10, 1.78, 0.22), Vector3(0.028, 0.03, 0.025), SOOT, 6, 5)
	orb(Vector3(0, 1.72, 0.02), Vector3(0.24, 0.24, 0.24), FUR, 14, 8)
	limb(Vector3(0, 1.68, 0.18), Vector3(0, 1.65, 0.38), 0.12, 0.085, FUR_LIGHT, 9)
	orb(Vector3(0, 1.69, 0.47), Vector3(0.04, 0.032, 0.028), SOOT, 7, 5)
	soft(-0.06, 0.06, 1.54, 1.60, 0.24, 0.43, 0.02, Color(0.52, 0.12, 0.10, K.PLASTIC / 255.0))


func _goose() -> void:
	orb(Vector3(0, 0.34, 0), Vector3(0.16, 0.15, 0.30), Color(0.52, 0.44, 0.36, K.CLOTH / 255.0), 10, 7)
	limb(Vector3(0, 0.40, 0.22), Vector3(0, 0.74, 0.28), 0.050, 0.040, SOOT, 7)
	orb(Vector3(0, 0.78, 0.31), Vector3(0.05, 0.05, 0.075), SOOT, 8, 5)
	limb(Vector3(0, 0.77, 0.36), Vector3(0, 0.765, 0.44), 0.022, 0.012, SOOT, 5)
	for s: float in [-1.0, 1.0]:
		orb(Vector3(s * 0.040, 0.765, 0.30), Vector3(0.018, 0.028, 0.03), WHITE, 5, 4)
		rod(Vector3(s * 0.06, 0.0, 0.02), Vector3(s * 0.05, 0.24, 0.0), 0.012, SOOT, 4)


func _gp_tent() -> void:
	var c := W.of(W.GP_CAMO)
	flat(0, _w, 0, _dp, 0.02, Color(0.30, 0.44, 0.24, K.PEBBLED / 255.0))
	var r := Vector3(_w * 0.5, _h, 0)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(_w * 0.5 + s * _w * 0.46, 0.02, 0.10)
		var b := Vector3(_w * 0.5 + s * _w * 0.46, 0.02, _dp - 0.20)
		for f: float in [1.0, -1.0]:
			quad(a, b, Vector3(r.x, r.y, _dp - 0.20), Vector3(r.x, r.y, 0.10), Vector3(s * _h, _w * 0.46, 0).normalized() * f, c, Vector2.ZERO, Vector2(2, 0), Vector2(2, 2), Vector2(0, 2))
		# One flap of the door open.
		quad(b, Vector3(r.x, r.y, _dp - 0.20), Vector3(b.x - s * 0.25, 0.02, _dp - 0.02), Vector3(b.x - s * 0.25, 0.02, _dp - 0.02), Vector3(0, 0.2, 1).normalized(), W.of(W.GP_CAMO, 0.8), Vector2.ZERO, Vector2(1, 2), Vector2(0.4, 0), Vector2(0.4, 0))
	quad(Vector3(_w * 0.04, 0.02, 0.10), Vector3(_w * 0.96, 0.02, 0.10), Vector3(r.x, r.y, 0.10), Vector3(r.x, r.y, 0.10), Vector3.FORWARD, c, Vector2.ZERO, Vector2(2, 0), Vector2(1, 2), Vector2(1, 2))
	for z: float in [0.10, _dp - 0.20]:
		rod(Vector3(r.x, 0.02, z), Vector3(r.x, _h + 0.04, z), 0.014, SHINY, 5)
	# A sleeping bag, and a lantern.
	soft(_w * 0.30, _w * 0.62, 0.03, 0.16, 0.30, _dp - 0.35, 0.05, HUNTER)
	turned(_w * 0.74, _dp - 0.45, [Vector2(0.06, 0.03), Vector2(0.06, 0.08), Vector2(0.045, 0.09), Vector2(0.045, 0.20), Vector2(0.06, 0.21), Vector2(0.0, 0.26)], 9, CANDY_RED)


## A flat boat for people who hide from ducks.
func _gp_boat() -> void:
	var c := W.of(W.GP_CAMO)
	for z: float in [_dp * 0.2, _dp * 0.75]:
		box(0.15, _w - 0.15, 0.0, 0.38, z, z + 0.08, PALLET)
	var y0 := 0.38
	var y1 := _h - 0.08
	for s in 2:
		var x := 0.0 if s == 0 else _w
		var i := 0.16 if s == 0 else -0.16
		quad(Vector3(x + i, y0, 0.0), Vector3(x + i, y0, _dp * 0.82), Vector3(x, y1, _dp * 0.88), Vector3(x, y1, 0.0), Vector3(-1.0 if s == 0 else 1.0, -0.3, 0).normalized(), c, Vector2.ZERO, Vector2(4, 0), Vector2(4, 1), Vector2(0, 1))
		quad(Vector3(x + i, y0 + 0.03, 0.0), Vector3(x + i, y0 + 0.03, _dp * 0.82), Vector3(x + i * 0.3, y1, _dp * 0.88), Vector3(x + i * 0.3, y1, 0.0), Vector3(1.0 if s == 0 else -1.0, 0.3, 0).normalized(), Color(0.34, 0.36, 0.26, K.ENAMEL / 255.0), Vector2.ZERO, Vector2(3, 0), Vector2(3, 0.5), Vector2(0, 0.5))
		quad(Vector3(x, y1, 0.0), Vector3(x, y1, _dp * 0.88), Vector3(x + i * 0.3, y1, _dp * 0.88), Vector3(x + i * 0.3, y1, 0.0), Vector3.UP, DARK_STEEL, Vector2.ZERO, Vector2(3, 0), Vector2(3, 0.1), Vector2(0, 0.1))
	flat(0.16, _w - 0.16, 0.0, _dp * 0.82, y0 + 0.04, Color(0.34, 0.36, 0.26, K.ENAMEL / 255.0))
	quad(Vector3(0.16, y0, _dp * 0.82), Vector3(_w - 0.16, y0, _dp * 0.82), Vector3(_w - 0.25, y1, _dp), Vector3(0.25, y1, _dp), Vector3(0, -0.4, 1).normalized(), c, Vector2.ZERO, Vector2(1.4, 0), Vector2(1.4, 1), Vector2(0, 1))
	quad(Vector3(0.0, y1, _dp * 0.88), Vector3(_w, y1, _dp * 0.88), Vector3(_w - 0.25, y1, _dp), Vector3(0.25, y1, _dp), Vector3.UP, c, Vector2.ZERO, Vector2(1.4, 0), Vector2(1.4, 0.4), Vector2(0, 0.4))
	box(0.16, _w - 0.16, y0, y1, 0.0, 0.03, c)
	for z: float in [_dp * 0.22, _dp * 0.55]:
		box(0.10, _w - 0.10, y1 - 0.16, y1 - 0.12, z, z + 0.24, DARK_STEEL)
	soft(_w * 0.5 - 0.13, _w * 0.5 + 0.13, y1 - 0.06, y1 + 0.16, 0.0, 0.26, 0.04, SOOT)


func _gp_gunsafe() -> void:
	var c: Color = [Color(0.16, 0.26, 0.20), Color(0.86, 0.50, 0.64), Color(0.52, 0.84, 0.70), Color(0.13, 0.13, 0.14)][_chain() % 4]
	c = Color(c, K.ENAMEL / 255.0)
	var open := rng.randf() < 0.45
	var z1 := _dp - 0.08
	box(0, 0.06, 0, _h, 0, z1, c)
	box(_w - 0.06, _w, 0, _h, 0, z1, c)
	box(0.06, _w - 0.06, 0, 0.08, 0, z1, c)
	box(0.06, _w - 0.06, _h - 0.06, _h, 0, z1, c)
	box(0.06, _w - 0.06, 0.08, _h - 0.06, 0, 0.05, Color(0.44, 0.10, 0.12, K.VELVET / 255.0))
	var door := func() -> void:
		soft(0.0, _w - 0.05, 0.03, _h - 0.03, 0.0, 0.07, 0.012, c.lightened(0.05))
		box(0.03, _w - 0.08, _h - 0.16, _h - 0.145, 0.07, 0.073, REAL_GOLD, FRONT)
		print_front(_w * 0.5 - 0.15, _w * 0.5 + 0.10, _h * 0.66, _h * 0.66 + 0.25, 0.073, _mine(W.GA_FACE))
		disc(Vector3(_w * 0.5 - 0.025, _h * 0.50, 0.07), 0.05, 0.03, SHINY, 14)
		for q in 5:
			var a := TAU * q / 5.0
			rod(Vector3(_w * 0.5 - 0.025, _h * 0.34, 0.11), Vector3(_w * 0.5 - 0.025 + cos(a) * 0.11, _h * 0.34 + sin(a) * 0.11, 0.11), 0.010, SHINY, 5)
	if open:
		inside(Transform3D(Basis(Vector3.UP, -1.9), Vector3(0.03, 0, z1)), door)
		for q in int((_w - 0.16) / 0.10):
			if rng.randf() < 0.75:
				inside(Transform3D(Basis(Vector3.RIGHT, -0.10) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.12 + 0.10 * q, 0.085, z1 - 0.10)), func(): any_gun(minf(_h - 0.32, 1.12), 5))
	else:
		inside(Transform3D(Basis.IDENTITY, Vector3(0.025, 0, z1)), door)


func _gp_mascot_stand() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(minf(_w, _dp) * 0.48, 0.0), Vector2(minf(_w, _dp) * 0.48, 0.12), Vector2(minf(_w, _dp) * 0.44, 0.16), Vector2(0.0, 0.16)], 18, _t("main"))
	turned(_w * 0.5, _dp * 0.5, [Vector2(minf(_w, _dp) * 0.485, 0.05), Vector2(minf(_w, _dp) * 0.485, 0.09)], 18, _t("line"))
	inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.16, 0)), func(): gp_mascot(_w * 0.5, _dp * 0.5, _h - 0.18))


## A bicycle along z, its front wheel at the front, r the wheels' radius.
func bicycle(r: float, c: Color) -> void:
	thing("bicycle")
	var back := Vector3(0, r, r)
	var front_ := Vector3(0, r, r * 4.1)
	for p: Vector3 in [back, front_]:
		_tire(p, r - 0.02, 0.018, SOOT)
		_tire(p, r - 0.045, 0.007, SHINY)
		detail(true)
		for q in 4:
			var a := PI * q / 4.0
			rod(p + Vector3(0, cos(a), sin(a)) * (r - 0.05), p - Vector3(0, cos(a), sin(a)) * (r - 0.05), 0.002, SHINY, 3)
		detail(false)
	var crank := Vector3(0, r * 0.92, r * 2.25)
	var seat := Vector3(0, r * 2.35, r * 1.75)
	var head := Vector3(0, r * 2.45, r * 3.45)
	for e: Array in [[back, crank], [back, seat], [crank, seat], [crank, head - Vector3(0, r * 0.35, -0.03)], [seat - Vector3(0, r * 0.15, 0), head]]:
		rod(e[0], e[1], 0.016, c, 6)
	rod(head + Vector3(0, r * 0.25, -0.04), front_, 0.016, c, 6)
	rod(Vector3(-0.26, r * 2.85, r * 3.35), Vector3(0.26, r * 2.85, r * 3.35), 0.012, SHINY, 5)
	rod(head, Vector3(0, r * 2.85, r * 3.35), 0.013, SHINY, 5)
	soft(-0.06, 0.06, r * 2.48, r * 2.60, r * 1.45, r * 2.10, 0.02, SOOT)
	rod(seat, seat + Vector3(0, r * 0.18, 0), 0.012, SHINY, 5)
	disc_side(crank, r * 0.28, DARK_STEEL)
	done()


## A thin wheel seen from the side.
func disc_side(c: Vector3, r: float, col: Color) -> void:
	inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), c), func(): turned(0.0, 0.0, [Vector2(0.0, -0.012), Vector2(r, -0.012), Vector2(r, 0.012), Vector2(0.0, 0.012)], 12, col))


func _gp_bikes() -> void:
	var n := maxi(3, int(_w / 0.48))
	for z: float in [0.16, 0.44]:
		rod(Vector3(0, 0.05, z), Vector3(_w, 0.05, z), 0.02, SHINY, 6)
	for q in n:
		if q > 0 and rng.randf() < 0.12:
			continue
		var r := rng.randf_range(0.26, 0.33)
		inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.10, 0.10)), Vector3(_w * (q + 0.5) / n, 0, rng.randf_range(0.02, 0.10))), func(): bicycle(r, _tone(TOYS[rng.randi() % TOYS.size()], K.ENAMEL)))
		detail(true)
		box(_w * (q + 0.5) / n + 0.02, _w * (q + 0.5) / n + 0.10, 0.62, 0.70, 1.10, 1.102, YELLOW, FRONT | BACK)
		detail(false)


func _gp_mower() -> void:
	var c := _tone(TOYS[rng.randi() % 4], K.ENAMEL)
	for x: float in [0.03, _w - 0.03]:
		for z: float in [_dp - 0.62, _dp - 0.12]:
			disc_side(Vector3(x, 0.10, z), 0.10, SOOT)
	soft(0.04, _w - 0.04, 0.10, 0.26, _dp - 0.72, _dp - 0.02, 0.05, c)
	turned(_w * 0.5, _dp - 0.36, [Vector2(0.17, 0.26), Vector2(0.17, 0.36), Vector2(0.13, 0.42), Vector2(0.0, 0.43)], 12, SOOT)
	soft(_w * 0.5 - 0.18, _w * 0.5 - 0.05, 0.30, 0.40, _dp - 0.62, _dp - 0.50, 0.02, SHINY)
	for x: float in [0.09, _w - 0.09]:
		rod(Vector3(x, 0.22, _dp - 0.68), Vector3(x, _h, 0.06), 0.013, SHINY, 6)
	rod(Vector3(0.09, _h, 0.06), Vector3(_w - 0.09, _h, 0.06), 0.017, SOOT, 6)
	soft(0.12, _w - 0.12, 0.34, 0.74, 0.28, _dp - 0.86, 0.06, Color(0.16, 0.16, 0.17, K.CLOTH / 255.0))
	print_front(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.80, 1.00, 0.10, W.of(W.GP_TICKET))


## In the best light the house has.
func _gp_leafblower() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(_w * 0.42, 0.0), Vector2(_w * 0.42, 0.06), Vector2(_w * 0.30, 0.12), Vector2(_w * 0.28, _h - 0.52), Vector2(_w * 0.38, _h - 0.46), Vector2(_w * 0.38, _h - 0.42), Vector2(0.0, _h - 0.42)], 16, _t("main"))
	turned(x, z, [Vector2(_w * 0.385, _h - 0.455), Vector2(_w * 0.385, _h - 0.425)], 16, _t("line"))
	leaf_blower(Vector3(x, _h - 0.42, z), 0.40)


func leaf_blower(c: Vector3, s: float) -> void:
	thing("leaf_blower")
	inside(Transform3D(Basis(Vector3.UP, 0.5), c), func():
		soft(-s * 0.42, s * 0.12, 0.0, s * 0.50, -s * 0.20, s * 0.20, s * 0.10, HUNTER)
		disc(Vector3(-s * 0.15, s * 0.25, s * 0.19), s * 0.17, s * 0.04, SOOT, 14)
		limb(Vector3(s * 0.10, s * 0.20, 0), Vector3(s * 0.85, s * 0.10, 0), s * 0.095, s * 0.075, SOOT, 9)
		bar([Vector3(-s * 0.36, s * 0.48, 0), Vector3(-s * 0.26, s * 0.68, 0), Vector3(s * 0.02, s * 0.66, 0), Vector3(s * 0.10, s * 0.46, 0)], s * 0.045, SOOT, 6))
	done()


func _gp_spittoon() -> void:
	_spittoon(_w * 0.5, _dp * 0.5, _w * 0.48, _h)


# ------------------------------------------------------------------ one of a kind

## Where the bear got his arms.
func _gp_sp_gym() -> void:
	var z := _dp * 0.5
	soft(_w * 0.5 - 0.15, _w * 0.5 + 0.15, 0.40, 0.48, 0.45, _dp - 0.10, 0.03, _t("seat"))
	for x: float in [_w * 0.5 - 0.12, _w * 0.5 + 0.12]:
		box(x - 0.025, x + 0.025, 0, 0.40, _dp - 0.30, _dp - 0.25, SHINY, SIDES)
		box(x - 0.025, x + 0.025, 0, 0.40, 0.60, 0.65, SHINY, SIDES)
	for s: float in [-1.0, 1.0]:
		box(_w * 0.5 + s * 0.46 - 0.03, _w * 0.5 + s * 0.46 + 0.03, 0, 1.02, 0.40, 0.46, _t("line"), SIDES)
		box(_w * 0.5 + s * 0.46 - 0.03, _w * 0.5 + s * 0.46 + 0.03, 0, 0.05, 0.15, 0.85, _t("line"))
		# Plates, more than anybody needs.
		for q in 4:
			var x := _w * 0.5 + s * (0.60 + 0.075 * q)
			var r: float = [0.27, 0.27, 0.22, 0.16][q]
			inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 1.03, 0.45)), func(): turned(0.0, 0.0, [Vector2(0.03, -0.03), Vector2(r, -0.03), Vector2(r, 0.03), Vector2(0.03, 0.03)], 16, SOOT if q % 2 == 0 else CANDY_RED))
	rod(Vector3(_w * 0.5 - 0.95, 1.03, 0.45), Vector3(_w * 0.5 + 0.95, 1.03, 0.45), 0.016, SHINY, 8)
	# A jar of honey, for protein.
	turned(_w * 0.5 + 0.42, z + 0.30, [Vector2(0.09, 0.0), Vector2(0.11, 0.05), Vector2(0.11, 0.20), Vector2(0.075, 0.25), Vector2(0.085, 0.30), Vector2(0.0, 0.31)], 10, REAL_GOLD)
	for q in 3:
		var x := 0.16 + 0.17 * q
		rod(Vector3(x, 0.08, _dp - 0.40), Vector3(x, 0.08, _dp - 0.16), 0.018, SHINY, 6)
		for zz: float in [_dp - 0.42, _dp - 0.14]:
			orb(Vector3(x, 0.08, zz), Vector3(0.075, 0.075, 0.065), SOOT, 8, 5)


## A chair that rocks, a table with cookies, and what she's knitting: a holster.
func _gp_sp_parlor() -> void:
	inside(Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.62, 0, 0.62)), func():
		var c := _t("wood")
		for s: float in [-1.0, 1.0]:
			bar([Vector3(s * 0.27, 0.12, -0.52), Vector3(s * 0.27, 0.03, -0.18), Vector3(s * 0.27, 0.03, 0.22), Vector3(s * 0.27, 0.11, 0.52)], 0.022, c, 5)
			rod(Vector3(s * 0.27, 0.04, 0.24), Vector3(s * 0.27, 0.66, 0.28), 0.022, c, 6)
			rod(Vector3(s * 0.25, 0.04, -0.2), Vector3(s * 0.25, 1.22, -0.42), 0.024, c, 6)
			soft(s * 0.27 - 0.045, s * 0.27 + 0.045, 0.64, 0.68, -0.30, 0.36, 0.012, c)
		soft(-0.30, 0.30, 0.36, 0.41, -0.26, 0.32, 0.015, c)
		soft(-0.27, 0.27, 0.41, 0.51, -0.22, 0.30, 0.04, _t("seat"))
		inside(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.50, -0.27)), func(): soft(-0.25, 0.25, 0.0, 0.66, -0.03, 0.05, 0.035, _t("seat2")))
		soft(-0.27, 0.27, 1.16, 1.30, -0.46, -0.40, 0.025, c)
		inside(Transform3D(Basis(Vector3.BACK, 0.08) * Basis(Vector3.UP, -0.5), Vector3(-0.42, 0.72, 0.18)), func(): long_gun(1.05, 1, GUN_WOODS[1], false, 6)))
	var x := _w - 0.42
	turned(x, 0.50, [Vector2(0.20, 0.0), Vector2(0.18, 0.03), Vector2(0.03, 0.08), Vector2(0.03, 0.60), Vector2(0.32, 0.62), Vector2(0.32, 0.65), Vector2(0.0, 0.65)], 16, _t("wood"))
	turned(x, 0.50, [Vector2(0.35, 0.56), Vector2(0.33, 0.655), Vector2(0.0, 0.66)], 16, LACE)
	_impulse(x - 0.08, 0.66, 0.56)
	turned(x + 0.14, 0.40, [Vector2(0.03, 0.66), Vector2(0.05, 0.69), Vector2(0.055, 0.75), Vector2(0.035, 0.78), Vector2(0.0, 0.80)], 9, WHITE)
	# A basket of yarn on the floor.
	turned(x - 0.10, _dp - 0.30, [Vector2(0.17, 0.0), Vector2(0.21, 0.20), Vector2(0.19, 0.20), Vector2(0.0, 0.10)], 12, Color(0.72, 0.54, 0.34, K.WICKER / 255.0))
	for q in 4:
		orb(Vector3(x - 0.10 + 0.09 * cos(q * 1.6), 0.21, _dp - 0.30 + 0.09 * sin(q * 1.6)), Vector3.ONE * 0.085, _tone(PARTY[q], K.KNIT), 9, 6)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(x - 0.10, 0.20, _dp - 0.30), Vector3(x - 0.10 + s * 0.14, 0.46, _dp - 0.24), 0.006, St.BRASS, 4)


## Fresh breath by the pound.
func _gp_sp_jar() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	var r := minf(_w, _dp) * 0.48
	turned(x, z, [Vector2(r, 0.0), Vector2(r, 0.18), Vector2(r * 0.92, 0.22)], 20, _t("metal"))
	turned(x, z, [Vector2(r * 1.01, 0.06), Vector2(r * 1.01, 0.12)], 20, _t("line"))
	# (Full to the brim: the glass is what you see of the mints.)
	turned(x, z, [Vector2(r * 0.90, 0.22), Vector2(r * 0.94, 0.40), Vector2(r * 0.94, _h * 0.66), Vector2(r * 0.66, _h * 0.80)], 22, Color(0.92, 0.97, 0.95, K.ENAMEL / 255.0))
	var rows := 5
	for q in rows:
		var n := 11
		for k in n:
			var a := TAU * (k + 0.5 * (q % 2)) / n
			inside(Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.BACK, q * 1.3 + k), Vector3(x + cos(a) * r * 0.925, 0.36 + q * (_h * 0.66 - 0.40) / (rows - 1.0), z + sin(a) * r * 0.925)), func(): small_mint(Vector3.ZERO, 0.125, 0.06))
	turned(x, z, [Vector2(r * 0.72, _h * 0.79), Vector2(r * 0.74, _h * 0.86), Vector2(r * 0.40, _h * 0.93), Vector2(0.0, _h * 0.94)], 20, _t("line"))
	orb(Vector3(x, _h * 0.965, z), Vector3.ONE * _h * 0.040, _t("line"), 10, 6)
	print_front(x - r * 0.36, x + r * 0.36, _h * 0.30, _h * 0.30 + r * 0.72, _dp * 0.5 + r * 0.99, _mine(W.GA_FACE))
	box(x - r * 0.38, x + r * 0.38, _h * 0.30 - 0.02, _h * 0.30 + r * 0.72 + 0.02, _dp * 0.5 + r * 0.92, _dp * 0.5 + r * 0.985, _t("line"))


## He'd rather not talk about it.
func _gp_sp_big() -> void:
	for x: float in [_w * 0.30, _w * 0.66]:
		box(x - 0.10, x + 0.10, 0, 0.10, 0.10, _dp - 0.10, SHINY)
		post(Vector3(x, 0.10, _dp * 0.5), Vector2(0.07, 0.07), Vector3(x, _h * 0.60, _dp * 0.5), Vector2(0.04, 0.05), SHINY)
	inside(Transform3D(Basis(Vector3.BACK, 0.06), Vector3(_w * 0.09, _h * 0.68, _dp * 0.5)), revolver.bind(_w * 0.88, SHINY, GUN_WOODS[3], 18))
	box(_w * 0.32, _w * 0.64, 0.30, 0.62, _dp * 0.5 + 0.08, _dp * 0.5 + 0.10, SOOT)
	print_front(_w * 0.5 - 0.17, _w * 0.5 + 0.13, 0.31, 0.61, _dp * 0.5 + 0.102, _mine(W.GA_POSTER_B))
	# Steps, so that he can reach the trigger.
	for q in 2:
		box(0.05, 0.50, 0.20 * q, 0.20 * (q + 1), _dp - 0.46, _dp - 0.02 - 0.20 * q, _t("table"))


## Bait, or family.
func _gp_sp_tank() -> void:
	var y0 := 0.74
	box(0, _w, 0, y0, 0, _dp, _t("main"))
	_cupboard_doors(y0)
	box(0, _w, y0, y0 + 0.05, -0.0, _dp + 0.01, _t("line"))
	var y1 := _h - 0.10
	box(0, _w, y1, _h, 0, _dp + 0.01, _t("line"))
	box(0.01, _w - 0.01, y0 + 0.05, y1, 0.02, 0.04, Color(0.16, 0.56, 0.72, K.AM_LAMP / 255.0), FRONT | BACK)
	for p in _corners(0.02):
		box(p.x - 0.015, p.x + 0.015, y0 + 0.05, y1, p.y - 0.015, p.y + 0.015, _t("line"), SIDES)
	turned(_w * 0.5, _dp * 0.5, [Vector2(_dp * 0.46, y0 + 0.05), Vector2(_dp * 0.46, y0 + 0.11), Vector2(0.0, y0 + 0.13)], 14, Color(0.88, 0.78, 0.56, K.PEBBLED / 255.0), _w / _dp, 1.0, 6.0)
	# Weed of the wet kind, a chest, and the residents.
	for q in 6:
		var x := _w * (0.10 + 0.15 * q) + rng.randf_range(-0.04, 0.04)
		var h := rng.randf_range(0.25, 0.55)
		bar([Vector3(x, y0 + 0.10, 0.14), Vector3(x + 0.04, y0 + 0.10 + h * 0.4, 0.16), Vector3(x - 0.03, y0 + 0.10 + h * 0.7, 0.14), Vector3(x + 0.02, y0 + 0.10 + h, 0.15)], 0.016, LEAF_GREEN, 5)
	soft(_w * 0.62, _w * 0.82, y0 + 0.11, y0 + 0.24, 0.30, 0.48, 0.02, Color(0.40, 0.25, 0.14, K.OLD_WOOD / 255.0))
	print_top(_w * 0.63, _w * 0.81, 0.31, 0.47, y0 + 0.245, W.of(W.GP_COINS))
	for q in 5:
		var p := Vector3(_w * (0.14 + 0.17 * q), y0 + 0.26 + 0.12 * ((q * 2) % 3), _dp * (0.45 + 0.1 * (q % 3)))
		inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * rng.randf_range(0.16, 0.22)), p), _shrimp)
	for q in 8:
		orb(Vector3(_w * 0.2 + 0.03 * sin(q * 2.0), y0 + 0.2 + q * 0.07, 0.3), Vector3.ONE * 0.010, WHITE, 5, 4)
	box(0, _w, y0 + 0.05, y1, _dp - 0.012, _dp - 0.008, CLEAR, 0)


## A small one without hat or money, about 1.6 long.
func _shrimp() -> void:
	for q in 6:
		var u := q / 5.0
		var a := lerpf(2.3, -0.6, u)
		orb(Vector3(cos(a) * 0.6, sin(a) * 0.5, 0), Vector3(0.24 - 0.10 * u, 0.24 - 0.11 * u, 0.20 - 0.09 * u), SHRIMP if q % 2 == 0 else SHRIMP.lightened(0.14), 8, 5)
	for s: float in [-1.0, 1.0]:
		orb(Vector3(-0.58, 0.44, s * 0.16), Vector3.ONE * 0.05, SOOT, 5, 4)
		rod(Vector3(-0.6, 0.35, s * 0.05), Vector3(-1.15, 0.75, s * 0.2), 0.018, SHRIMP_DARK, 4)
	orb(Vector3(0.62, -0.42, 0), Vector3(0.12, 0.17, 0.05), SHRIMP_DARK, 6, 4)


## He's having a sale.
func _gp_sp_coffin() -> void:
	for x: float in [0.35, _w - 0.35]:
		post(Vector3(x, 0, 0.18), Vector2(0.03, 0.03), Vector3(x, 0.50, _dp - 0.18), Vector2(0.03, 0.03), COFFIN_WOOD)
		post(Vector3(x, 0, _dp - 0.18), Vector2(0.03, 0.03), Vector3(x, 0.50, 0.18), Vector2(0.03, 0.03), COFFIN_WOOD)
	# Six sides, wide at the shoulders.
	var y0 := 0.50
	var y1 := 0.92
	var pts := [Vector2(0.02, _dp * 0.32), Vector2(_w * 0.30, 0.06), Vector2(_w - 0.02, _dp * 0.30), Vector2(_w - 0.02, _dp * 0.70), Vector2(_w * 0.30, _dp - 0.06), Vector2(0.02, _dp * 0.68)]
	var mid := Vector2(_w * 0.45, _dp * 0.5)
	for q in 6:
		var a: Vector2 = pts[q]
		var b: Vector2 = pts[(q + 1) % 6]
		var n := Vector2(b.y - a.y, a.x - b.x).normalized()
		if n.dot((a + b) * 0.5 - mid) < 0.0:
			n = -n
		quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), Vector3(n.x, 0, n.y), COFFIN_WOOD, Vector2.ZERO, Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), 0.42), Vector2(0, 0.42))
		var a1 := a.lerp(mid, 0.06)
		var b1 := b.lerp(mid, 0.06)
		quad(Vector3(a1.x, y0, a1.y), Vector3(b1.x, y0, b1.y), Vector3(b1.x, y1, b1.y), Vector3(a1.x, y1, a1.y), Vector3(-n.x, 0, -n.y), Color(0.52, 0.12, 0.44, K.TUFTED / 255.0), Vector2.ZERO, Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), 0.42), Vector2(0, 0.42))
		quad(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(b1.x, y1, b1.y), Vector3(a1.x, y1, a1.y), Vector3.UP, COFFIN_WOOD, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.05), Vector2(0, 0.05))
		quad(Vector3(mid.x, y0 + 0.14, mid.y), Vector3(a1.x, y0 + 0.14, a1.y), Vector3(b1.x, y0 + 0.14, b1.y), Vector3(b1.x, y0 + 0.14, b1.y), Vector3.UP, Color(0.52, 0.12, 0.44, K.TUFTED / 255.0), mid, a1, b1, b1)
	# The lid leans behind it.
	inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, y1 - 0.10, 0.04)), func():
		soft(_w * 0.06, _w * 0.94, 0.0, _h - y1 + 0.08, -0.05, 0.0, 0.01, COFFIN_WOOD)
		print_front(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.12, 0.60, 0.002, _mine(W.GA_POSTER_B)))
	oddity(_w * 0.20, y0 + 0.14, _dp * 0.5, 0.30, 0.30, 9)
	oddity(_w * 0.42, y0 + 0.14, _dp * 0.42, 0.30, 0.34, 0)
	oddity(_w * 0.60, y0 + 0.14, _dp * 0.58, 0.30, 0.34, 2)
	oddity(_w * 0.80, y0 + 0.14, _dp * 0.5, 0.26, 0.30, 5)


## Behind the curtain: garden tools. What did you expect?
func _gp_sp_booth() -> void:
	box(0, _w, 0, 0.10, 0, _dp, _t("main"))
	box(0, _w, 0.10, _h, 0, 0.04, WINE_RED)
	for x: float in [0.0, _w - 0.06]:
		box(x, x + 0.06, 0.10, _h, 0.04, _dp - 0.04, _t("main"))
	box(0, _w, _h - 0.34, _h, _dp - 0.10, _dp, _t("main"))
	gp_dept(1, _w * 0.5 - 0.72, _w * 0.5 + 0.72, _h - 0.26, _h - 0.08, _dp + 0.003)
	var n := int(_w / 0.13)
	for q in n:
		orb(Vector3(_w * (q + 0.5) / n, _h - 0.34, _dp - 0.02), Vector3.ONE * 0.022, Color(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 5, 4)
	# Red velvet to both sides, gathered.
	for s in 2:
		for q in 5:
			var x := (0.07 + 0.075 * q) if s == 0 else (_w - 0.07 - 0.075 * q)
			limb(Vector3(x, 0.12, _dp - 0.09), Vector3(x + (0.05 if s == 0 else -0.05) * q * 0.4, _h - 0.32, _dp - 0.09), 0.040, 0.046, WINE_RED.darkened(0.10 * (q % 2)), 7)
	turned(_w * 0.5, _dp * 0.42, [Vector2(0.26, 0.10), Vector2(0.24, 0.14), Vector2(0.18, 0.60), Vector2(0.27, 0.66), Vector2(0.27, 0.70), Vector2(0.0, 0.70)], 16, _t("metal"))
	leaf_blower(Vector3(_w * 0.5, 0.70, _dp * 0.42), 0.46)
	box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.05, _h - 0.01, _dp * 0.42 - 0.10, _dp * 0.42 + 0.10, W.of(W.GLOW_PINK))


## No drinks: the license was pawned.
func _gp_sp_bar() -> void:
	box(0.04, _w - 0.04, 0, 0.12, 0.05, _dp - 0.16, SOOT)
	box(0, _w, 0.12, _h - 0.06, 0.03, _dp - 0.14, _t("main"))
	for q in 4:
		var a := _w * q / 4.0 + 0.05
		var b := _w * (q + 1) / 4.0 - 0.05
		soft(a, b, 0.24, _h - 0.20, _dp - 0.14, _dp - 0.115, 0.012, _t("wood"))
	soft(-0.03, _w + 0.03, _h - 0.06, _h, 0, _dp, 0.020, _t("table"))
	rod(Vector3(0.02, 0.18, _dp - 0.06), Vector3(_w - 0.02, 0.18, _dp - 0.06), 0.022, St.BRASS, 8)
	for x: float in [0.10, _w * 0.5, _w - 0.10]:
		rod(Vector3(x, 0.18, _dp - 0.14), Vector3(x, 0.18, _dp - 0.06), 0.014, St.BRASS, 6)
	detail(true)
	for q in 5:
		var x := _w * (0.10 + 0.075 * q)
		var h := rng.randf_range(0.24, 0.33)
		turned(x, 0.16, [Vector2(0.036, _h), Vector2(0.038, _h + h * 0.6), Vector2(0.013, _h + h * 0.76), Vector2(0.013, _h + h), Vector2(0.0, _h + h)], 8, [Color(0.46, 0.24, 0.08, K.ENAMEL / 255.0), Color(0.16, 0.34, 0.16, K.ENAMEL / 255.0), Color(0.78, 0.80, 0.76, K.ENAMEL / 255.0)][q % 3])
	for q in 3:
		turned(_w * (0.58 + 0.09 * q), 0.40 + 0.08 * (q % 2), [Vector2(0.024, _h), Vector2(0.032, _h + 0.075), Vector2(0.026, _h + 0.074), Vector2(0.0, _h + 0.02)], 8, CLEAR)
	detail(false)
	_spittoon(_w * 0.88, 0.30, 0.10, 0.18, _h)
	cowboy_hat(Vector3(_w * 0.47, _h + 0.02, 0.34), 0.11, HAT_LEATHER)


# ------------------------------------------------------------------ on the walls

func _gp_poster() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.01, _t("metal"))
	print_front(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, _mine(W.GA_POSTER_A + rng.randi() % 2))


func _gp_mural() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.005, _t("wood"))
	patch(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, _mine(W.GA_MURAL), 0.0, maxf(1.0, roundf(_w / _h)), 0.0, 1.0)


func _gp_sign() -> void:
	var what := String(_d.sign)
	if what == "name":
		box(0, _w, 0, _h, 0, _dp - 0.005, _t("line"))
		gp_name(0, _w, 0, _h, _dp)
		return
	if what in ["neon", "cams"]:
		box(0, _w, 0, _h, 0, _dp - 0.02, SOOT)
	else:
		box(0, _w, 0, _h, 0, _dp - 0.004, _t("line") if what in ["face", "stack"] else _t("metal"))
	var target := W.GP_ZOMBIE if rng.randf() < 0.4 else W.GP_BULLSEYE
	var print_: Color = {"face": _mine(W.GA_FACE), "stack": _mine(W.GA_STACK), "neon": _mine(W.GA_NEON), "hours": _mine(W.GA_HOURS), "rules": W.of(W.GP_RULES), "form": W.of(W.GP_FORM),
		"rates": W.of(W.GP_RATES), "ticket": W.of(W.GP_TICKET), "cams": W.of(W.GP_CAMS), "keepout": W.of(W.KEEP_OUT), "target": W.of(target)}[what]
	print_front(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, print_)


# ------------------------------------------------------------------ the range

## A stall to shoot from: a wall at each side, a shelf in front. It is open at both ends; the back
## (z 0) looks down the range.
func _gp_booth() -> void:
	var wall_ := Color(0.24, 0.25, 0.26, K.STEEL / 255.0)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.0, _h, 0, _dp, wall_)
		for s in 2:
			var inner := x == 0.0
			var f := x + 0.053 if inner else x - 0.003
			if s == 0:
				side(f, 0.5, _h - 0.04, 0.04, _dp - 0.04, W.of(W.GP_FOAM), inner)
		bump(x, x + 0.05, 0, _h, 0, _dp)
	soft(0.05, _w - 0.05, 0.98, 1.02, 0.02, 0.42, 0.010, _t("table"))
	box(0.05, _w - 0.05, 0.55, 0.98, 0.02, 0.06, wall_)
	bump(0.05, _w - 0.05, 0, 1.02, 0.02, 0.42)
	box(0.05, _w - 0.05, _h - 0.26, _h, 0.02, 0.07, _t("line"))
	gp_dept(3, _w * 0.5 - 0.48, _w * 0.5 + 0.48, _h - 0.19, _h - 0.07, 0.073)
	box(0.10, _w - 0.10, _h - 0.05, _h - 0.02, 0.10, 0.20, LAMP, BOTTOM | FRONT)
	detail(true)
	# Somebody left in a hurry.
	if rng.randf() < 0.6:
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(1.2, 2.0)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.4, 1.035, 0.22)), func(): pistol(Vector3.ZERO, 0.20))
	if rng.randf() < 0.7:
		_muffs(_w * 0.74, 1.02, 0.24)
	for q in 5:
		rod(Vector3(_w * 0.5 + 0.03 * q, 1.025, 0.33 + 0.01 * (q % 3)), Vector3(_w * 0.5 + 0.03 * q + 0.012, 1.025, 0.35 + 0.01 * (q % 3)), 0.005, REAL_GOLD, 5)
	soft(_w - 0.13, _w - 0.05, 1.18, 1.32, 0.30, 0.36, 0.01, SOOT)
	print_front(_w - 0.12, _w - 0.06, 1.24, 1.30, 0.362, W.of(W.GLOW_GREEN))
	detail(false)


func _muffs(x: float, y: float, z: float) -> void:
	thing("ear_muffs")
	var c := _tone(TOYS[rng.randi() % TOYS.size()], K.PLASTIC)
	for s: float in [-1.0, 1.0]:
		orb(Vector3(x + s * 0.075, y + 0.045, z), Vector3(0.032, 0.045, 0.040), c, 8, 6)
	bar([Vector3(x - 0.075, y + 0.07, z), Vector3(x - 0.055, y + 0.15, z), Vector3(x, y + 0.175, z), Vector3(x + 0.055, y + 0.15, z), Vector3(x + 0.075, y + 0.07, z)], 0.009, SOOT, 5)
	done()


## Paper on a frame; the light behind it comes through where it was hit.
func _gp_target() -> void:
	var z := _dp * 0.5
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, 0.04, z), Vector3(x, _h, z), 0.013, PALLET, 4)
		box(x - 0.03, x + 0.03, 0, 0.04, 0.0, _dp, DARK_STEEL)
	rod(Vector3(0.03, _h - 0.04, z), Vector3(_w - 0.03, _h - 0.04, z), 0.012, PALLET, 4)
	var side_ := minf(_w - 0.08, 0.76)
	var layer := W.GP_ZOMBIE if rng.randf() < 0.5 else W.GP_BULLSEYE
	inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)), Vector3(_w * 0.5, _h - 0.08 - side_ * 0.5, z + 0.015)), func():
		print_front(-side_ * 0.5, side_ * 0.5, -side_ * 0.5, side_ * 0.5, 0.0, W.of(layer))
		box(-side_ * 0.5, side_ * 0.5, -side_ * 0.5, side_ * 0.5, -0.003, -0.001, PAPER, BACK))


## Slats of rubber that swallow bullets, and what they couldn't.
func _gp_trap() -> void:
	box(0, _w, 0, _h, 0, 0.06, DARK_STEEL)
	var n := 7
	for q in n:
		var y := 0.20 + (_h - 0.30) * q / n
		var h := (_h - 0.30) / n
		quad(Vector3(0.03, y, _dp - 0.10), Vector3(_w - 0.03, y, _dp - 0.10), Vector3(_w - 0.03, y + h * 1.25, 0.12), Vector3(0.03, y + h * 1.25, 0.12), Vector3(0, 0.7, 0.7), Color(0.16, 0.16, 0.17, K.PEBBLED / 255.0), Vector2.ZERO, Vector2(_w, 0), Vector2(_w, 0.6), Vector2(0, 0.6))
		box(0.03, _w - 0.03, y - 0.02, y + 0.01, _dp - 0.12, _dp - 0.09, SOOT)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0, _h, 0.06, _dp, DARK_STEEL)
	box(0, _w, 0, 0.18, 0.06, _dp, DARK_STEEL)
	patch_top(0.06, _w - 0.06, 0.10, _dp - 0.03, 0.182, W.of(W.GP_BRASS, 0.7), 3.0, 0.8)
	detail(true)
	for q in 16:
		orb(Vector3(rng.randf_range(0.15, _w - 0.15), rng.randf_range(0.6, 2.0), _dp - 0.085), Vector3(0.012, 0.012, 0.006), SHINY, 5, 3)
	detail(false)


func _gp_brass() -> void:
	var c := W.of(W.GP_BRASS)
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.5, 0.004), Vector2(_w * 0.36, _h * 0.35), Vector2(_w * 0.18, _h * 0.8), Vector2(0.0, _h)], 11, c, 1.0, _dp / _w)
	detail(true)
	for q in 14:
		var a := q * 2.4
		var p := Vector3(_w * 0.5 + cos(a) * _w * rng.randf_range(0.42, 0.62), 0.007, _dp * 0.5 + sin(a) * _dp * rng.randf_range(0.42, 0.62))
		rod(p, p + Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * 0.022, 0.006, REAL_GOLD if q % 5 > 0 else CANDY_RED, 5)
	detail(false)


## Ears and eyes to borrow. They've been on everybody.
func _gp_rentals() -> void:
	box(0, _w, 0, _h, 0, 0.03, _t("wood"))
	box(0, _w, 0, 0.45, 0, _dp, _t("main"))
	for r in 3:
		var y := 0.62 + r * (_h - 0.70) / 3.0
		box(0.03, _w - 0.03, y - 0.03, y, 0.03, _dp - 0.06, _t("wood"))
		var n := int(_w / 0.24)
		for q in n:
			if rng.randf() < 0.8:
				_muffs(_w * (q + 0.5) / n, y, _dp * 0.45)
	soft(-0.01, _w + 0.01, 0.45, 0.48, 0, _dp, 0.008, _t("table"))


# ------------------------------------------------------------------ behind the scenes

func _gp_bench() -> void:
	var guns: bool = _d.work == "guns"
	soft(0, _w, _h - 0.07, _h, 0, _dp, 0.010, Color(0.70, 0.52, 0.34, K.BUTCHER / 255.0))
	for p in _corners(0.06):
		box(p.x - 0.04, p.x + 0.04, 0, _h - 0.07, p.y - 0.04, p.y + 0.04, DARK_STEEL, SIDES)
	box(0.06, _w - 0.06, 0.18, 0.21, 0.06, _dp - 0.06, PALLET)
	# Drawers under one side.
	var x0 := _w - 0.62
	box(x0, _w - 0.11, 0.30, _h - 0.07, 0.06, _dp - 0.05, CANDY_RED)
	for q in 3:
		soft(x0 + 0.01, _w - 0.12, 0.31 + q * 0.18, 0.31 + (q + 1) * 0.18 - 0.01, _dp - 0.05, _dp - 0.03, 0.006, CANDY_RED.lightened(0.05))
		detail(true)
		box(x0 + 0.12, _w - 0.23, 0.44 + q * 0.18, 0.455 + q * 0.18, _dp - 0.03, _dp - 0.015, SHINY)
		detail(false)
	_container(_d.parts[0], _d.share, AABB(Vector3(0, _h - 0.1, 0), Vector3(_w, 0.9, _dp)))
	_container(_d.parts[1], 1.0 - float(_d.share), AABB(Vector3(x0, 0.2, 0), Vector3(0.62, _h - 0.3, _dp)))
	# A board of tools behind.
	box(0.03, _w - 0.03, _h + 0.06, _h + 0.80, 0.0, 0.025, Color(0.74, 0.60, 0.44, K.PERFORATED / 255.0))
	for q in int(_w / 0.22):
		if rng.randf() < 0.85:
			_hand_tool(0.12 + 0.22 * q, _h + 0.32 + 0.24 * (q % 2), 0.045)
	# The lamp, a vise and today's patient.
	bar([Vector3(0.10, _h, 0.12), Vector3(0.12, _h + 0.40, 0.14), Vector3(0.36, _h + 0.58, 0.34)], 0.012, SOOT, 5)
	inside(Transform3D(Basis(Vector3.BACK, -0.9), Vector3(0.36, _h + 0.58, 0.34)), func(): turned(0.0, 0.0, [Vector2(0.09, -0.12), Vector2(0.03, 0.0), Vector2(0.0, 0.01)], 10, SOOT))
	soft(0.12, 0.30, _h, _h + 0.10, _dp - 0.24, _dp - 0.06, 0.012, Color(0.18, 0.34, 0.52, K.ENAMEL / 255.0))
	for z: float in [_dp - 0.20, _dp - 0.10]:
		box(0.10, 0.32, _h + 0.08, _h + 0.17, z - 0.018, z + 0.018, STEEL)
	rod(Vector3(0.21, _h + 0.06, _dp - 0.08), Vector3(0.21, _h + 0.06, _dp + 0.06), 0.012, SHINY, 6)
	if guns:
		soft(_w * 0.36, _w * 0.36 + 0.95, _h, _h + 0.008, 0.18, 0.62, 0.004, Color(0.22, 0.34, 0.26, K.CLOTH / 255.0))
		for x: float in [0.16, 0.66]:
			box(_w * 0.36 + x, _w * 0.36 + x + 0.03, _h, _h + 0.10, 0.33, 0.43, SOOT)
		inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.36 + 0.02, _h + 0.14, 0.38)), func(): any_gun(minf(1.0, _w * 0.6), 6))
		detail(true)
		for q in 9:
			var a := _w * 0.40 + 0.085 * q
			match q % 3:
				0: rod(Vector3(a, _h + 0.014, 0.52), Vector3(a + 0.05, _h + 0.014, 0.55), 0.005, STEEL, 5)
				1: box(a, a + 0.04, _h + 0.008, _h + 0.016, 0.50, 0.53, GUNMETAL)
				_: hoop(Vector3(a, _h + 0.012, 0.0) + Vector3(0, 0, 0.54), 0.010, 0.003, SHINY, 6, 3)
		detail(false)
	else:
		oddity(_w * 0.36, _h, 0.32, 0.34, 0.34, 10)
		oddity(_w * 0.60, _h, 0.36, 0.34, 0.34, [0, 3, 6][rng.randi() % 3])
		detail(true)
		# Its inside lies next to it.
		box(_w * 0.72, _w * 0.72 + 0.14, _h, _h + 0.012, 0.42, 0.52, Color(0.12, 0.40, 0.22, K.PATCH_PANEL / 255.0))
		for q in 5:
			orb(Vector3(_w * 0.50 + 0.03 * q, _h + 0.006, 0.60 + 0.01 * (q % 2)), Vector3.ONE * 0.006, SHINY, 5, 3)
		detail(false)


func _gp_drillpress() -> void:
	var x := _w * 0.5
	box(x - 0.20, x + 0.20, 0, 0.05, 0.06, _dp - 0.06, DARK_STEEL)
	rod(Vector3(x, 0.05, 0.20), Vector3(x, _h - 0.05, 0.20), 0.035, SHINY, 9)
	soft(x - 0.13, x + 0.13, _h - 0.42, _h, 0.08, _dp - 0.08, 0.04, Color(0.16, 0.42, 0.34, K.ENAMEL / 255.0))
	rod(Vector3(x, _h - 0.62, _dp - 0.22), Vector3(x, _h - 0.42, _dp - 0.22), 0.028, SHINY, 8)
	rod(Vector3(x, _h - 0.74, _dp - 0.22), Vector3(x, _h - 0.62, _dp - 0.22), 0.007, STEEL, 5)
	box(x - 0.18, x + 0.18, _h - 0.84, _h - 0.80, 0.16, _dp - 0.06, STEEL)
	for q in 3:
		var a := TAU * q / 3.0
		rod(Vector3(x + 0.14, _h - 0.30, _dp - 0.28), Vector3(x + 0.18, _h - 0.30 + sin(a) * 0.15, _dp - 0.28 + cos(a) * 0.15), 0.009, SHINY, 5)
		orb(Vector3(x + 0.18, _h - 0.30 + sin(a) * 0.15, _dp - 0.28 + cos(a) * 0.15), Vector3.ONE * 0.020, SOOT, 6, 5)


func _gp_lathe() -> void:
	var c := Color(0.32, 0.42, 0.38, K.ENAMEL / 255.0)
	for x: float in [0.06, _w - 0.44]:
		box(x, x + 0.38, 0, 0.68, 0.08, _dp - 0.08, c)
	box(0.02, _w - 0.02, 0.68, 0.74, 0.04, _dp - 0.02, STEEL)
	soft(0.04, 0.46, 0.74, _h, 0.12, _dp - 0.14, 0.03, c)
	for z: float in [0.26, 0.46]:
		rod(Vector3(0.46, 0.84, z), Vector3(_w - 0.06, 0.84, z), 0.030, SHINY, 6)
	inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.46, _h - 0.22, 0.36)), func():
		turned(0.0, 0.0, [Vector2(0.10, 0.0), Vector2(0.10, 0.08), Vector2(0.0, 0.08)], 14, STEEL)
		rod(Vector3(0, 0.08, 0), Vector3(0, _w - 0.72, 0), 0.016, GUNMETAL, 8))
	soft(_w - 0.26, _w - 0.06, 0.84, _h - 0.10, 0.22, 0.50, 0.03, c)
	soft(_w * 0.52, _w * 0.52 + 0.16, 0.84, 0.98, 0.20, _dp - 0.10, 0.02, c.lightened(0.1))
	hoop(Vector3(_w * 0.52 + 0.08, 0.80, _dp - 0.06), 0.07, 0.010, SHINY, 12, 5)
	patch_top(0.10, _w - 0.10, 0.10, _dp - 0.10, 0.742, W.of(W.GP_BRASS, 0.8), 3.0, 1.0)


func _gp_toolchest() -> void:
	var c: Color = St.pick(rng, [CANDY_RED, SOOT, Color(0.14, 0.32, 0.60, K.ENAMEL / 255.0)])
	_casters(0.07, 0.055)
	var rows := 6
	var y0 := 0.12
	box(0, _w, y0, _h, 0, _dp - 0.02, c)
	for q in rows:
		var a := y0 + 0.02 + (_h - y0 - 0.12) * q / rows
		var b := y0 + 0.02 + (_h - y0 - 0.12) * (q + 1) / rows - 0.012
		soft(0.015, _w - 0.015, a, b, _dp - 0.02, _dp, 0.004, c.lightened(0.06))
		detail(true)
		box(0.05, _w - 0.05, b - 0.030, b - 0.014, _dp, _dp + 0.014, SHINY)
		detail(false)
	box(0.0, _w, _h - 0.09, _h, _dp - 0.02, _dp - 0.012, c)
	print_front(_w * 0.5 - 0.045, _w * 0.5 + 0.045, _h - 0.09, _h, _dp - 0.010, _mine(W.GA_FACE))
	detail(true)
	oddity(_w * 0.32, _h, _dp * 0.45, 0.28, 0.24, 6)
	detail(false)


## Shelves of steel for the back rooms.
func _gp_rack() -> void:
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.016, SHEET_STEEL, 5)
	var what: String = _d.goods
	var levels := 5 if what in ["ammo", "cans", "pledges"] else 4
	for q in levels:
		var y := 0.10 + (_h - 0.36) * q / (levels - 1.0)
		var room := (_h - 0.36) / (levels - 1.0) - 0.06
		if q == levels - 1:
			room = 0.30
		box(0, _w, y - 0.03, y, 0, _dp, PALLET if what != "pledges" else SHEET_STEEL)
		match what:
			"ammo":
				if rng.randf() < 0.3:
					gp_show("cans", 0.03, _w - 0.03, y, y + room, 0.06, _dp - 0.10)
				else:
					gp_show("ammo", 0.03, _w - 0.03, y, y + room, 0.05, _dp - 0.05)
			"junk": gp_show("junk", 0.03, _w - 0.03, y, y + room, 0.05, _dp - 0.05)
			_: gp_show(what, 0.03, _w - 0.03, y, y + room, 0.05, _dp - 0.06)


## Crates with rope handles, stencilled.
func _gp_crates() -> void:
	var y := 0.0
	var row := 0
	while y + 0.26 <= _h + 0.02:
		var x := 0.0
		while x < _w - 0.4:
			var w := minf(rng.randf_range(0.72, 0.95), _w - x)
			if row == 0 or rng.randf() < 0.75:
				var c := Color(0.42, 0.40, 0.24, K.PLANKS / 255.0) if rng.randf() < 0.6 else Color(0.62, 0.48, 0.32, K.PLANKS / 255.0)
				var i := rng.randf_range(0.0, 0.03)
				thing("ammo_crate")
				box(x + 0.01 + i, x + w - 0.01 - i, y, y + 0.27, 0.02, _dp - 0.03, c)
				for e: float in [x + 0.05 + i, x + w - 0.11 - i]:
					box(e, e + 0.06, y, y + 0.275, 0.015, _dp - 0.022, c.darkened(0.2))
				detail(true)
				patch(x + w * 0.28, x + w * 0.28 + 0.36, y + 0.06, y + 0.21, _dp - 0.027, W.of(W.GP_AMMO_B, 0.8), 0.0, 0.6, 0.0, 1.0)
				detail(false)
				done()
			x += w
		y += 0.28
		row += 1


## What came in on Tuesday.
func _gp_heap() -> void:
	# Boxes at the bottom, a tuba, somebody's skis, a mannequin's leg.
	for q in int(_w / 0.45):
		var x := 0.03 + 0.45 * q
		var h := rng.randf_range(0.28, 0.48)
		box(x, minf(x + 0.42, _w), 0, h, 0.05, _dp * 0.55, Color(0.72, 0.56, 0.38, K.CARTON / 255.0).darkened(rng.randf() * 0.15))
		oddity(x + 0.2, h, _dp * 0.30, 0.34, 0.42)
	for q in int(_w / 0.36):
		oddity(0.20 + 0.36 * q, 0.0, _dp * 0.76, 0.34, 0.40)
	inside(Transform3D(Basis(Vector3.BACK, 0.22), Vector3(_w * 0.24, 0.0, 0.10)), func():
		for s in 2:
			soft(0.09 * s, 0.09 * s + 0.07, 0.0, _h * 1.0, 0.0, 0.015, 0.006, CANDY_RED if s == 0 else BLUE))
	# The tuba. It's dented; see the ticket.
	inside(Transform3D(Basis(Vector3.BACK, -0.12), Vector3(_w * 0.70, 0.42, _dp * 0.40)), func():
		turned(0.0, 0.0, [Vector2(0.10, 0.0), Vector2(0.12, 0.25), Vector2(0.15, 0.50), Vector2(0.27, 0.68), Vector2(0.25, 0.68), Vector2(0.0, 0.45)], 14, REAL_GOLD)
		bar([Vector3(0.10, 0.04, 0.06), Vector3(0.26, 0.02, 0.06), Vector3(0.30, 0.30, 0.06), Vector3(0.14, 0.42, 0.08), Vector3(0.02, 0.30, 0.14), Vector3(0.05, 0.10, 0.14), Vector3(0.20, 0.12, 0.12)], 0.028, REAL_GOLD, 6))
	limb(Vector3(_w * 0.48, 0.45, _dp * 0.62), Vector3(_w * 0.50, 0.90, _dp * 0.50), 0.065, 0.048, PEACH, 9)
	limb(Vector3(_w * 0.50, 0.92, _dp * 0.50), Vector3(_w * 0.52, 0.97, _dp * 0.66), 0.045, 0.030, PEACH, 7)


## Where they tell you what it's worth to them.
func _gp_window() -> void:
	soft(-0.01, _w + 0.01, 1.02, 1.07, 0, _dp, 0.010, _t("table"))
	box(0, _w, 0, 1.02, 0.02, _dp - 0.10, _t("main"))
	box(0, _w, 1.80, _h, 0.10, 0.22, _t("main"))
	for x: float in [0.0, _w - 0.10]:
		box(x, x + 0.10, 1.07, 1.80, 0.10, 0.22, _t("main"))
	gp_dept(1, _w * 0.5 - 0.70, _w * 0.5 + 0.70, 1.90, 2.075, 0.223)
	var n := int((_w - 0.2) / 0.11)
	for q in n:
		if absi(q - n / 2) < 2:
			rod(Vector3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.32, 0.16), Vector3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.80, 0.16), 0.009, REAL_GOLD, 5)
		else:
			rod(Vector3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.07, 0.16), Vector3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.80, 0.16), 0.009, REAL_GOLD, 5)
	rod(Vector3(0.10, 1.32, 0.16), Vector3(_w - 0.10, 1.32, 0.16), 0.010, REAL_GOLD, 5)
	detail(true)
	print_top(_w * 0.5 - 0.09, _w * 0.5 + 0.09, 0.28, 0.46, 1.073, W.of(W.GP_TICKET))
	turned(_w * 0.78, 0.38, [Vector2(0.045, 1.07), Vector2(0.045, 1.085), Vector2(0.03, 1.11), Vector2(0.0, 1.12)], 10, REAL_GOLD)
	print_front(_w * 0.5 - 0.30, _w * 0.5 + 0.30, 0.25, 0.85, _dp - 0.097, W.of(W.GP_RATES))
	detail(false)
