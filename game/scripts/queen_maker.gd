class_name QueenMaker
extends TacoMaker
## Builds the designs of FurnitureQueen, and McFatMaker's in Burger Queen's colors: with `brand` QUEEN red
## and yellow come out as purple and gold, and every McFatface sign as Burger Queen's. Velvet, marble, bulbs
## round every mirror, and Her Majesty herself, who wears her hair up in a bun with sesame on it.

const ROYAL := Color(0.46, 0.17, 0.56, K.ENAMEL / 255.0)
const GILT := Color(0.93, 0.72, 0.28, K.ENAMEL / 255.0)
const ROUGE := Color(0.80, 0.07, 0.19, K.ENAMEL / 255.0)
const SATIN := Color(0.97, 0.92, 0.85, K.ENAMEL / 255.0)
const DUSK := Color(0.26, 0.13, 0.30, K.ENAMEL / 255.0)
const BLUSH := Color(0.94, 0.62, 0.71, K.ENAMEL / 255.0)
const BORDEAUX := Color(0.58, 0.10, 0.22, K.VELVET / 255.0)
const LOCKS := Color(0.57, 0.19, 0.12, K.PLASTIC / 255.0)
const FAIR := Color(0.91, 0.69, 0.525, K.PLASTIC / 255.0)
const STONE := Color(0.91, 0.89, 0.86, K.MARBLE / 255.0)
const RING := Color(0.89, 0.62, 0.27, K.PEBBLED / 255.0)
const GEMS := [Color(0.80, 0.07, 0.19), Color(0.16, 0.50, 0.32), Color(0.22, 0.32, 0.76), Color(0.60, 0.24, 0.72), Color(0.94, 0.96, 1.0)]
## What she puts on: ketchup, mustard, mayonnaise, relish.
const SCENTS := [Color(0.78, 0.13, 0.05), Color(0.94, 0.72, 0.16), Color(0.97, 0.92, 0.82), Color(0.42, 0.56, 0.18)]

static var ERMINE := K.of(K.BQ_ERMINE, WHITE)
static var CROWNS := K.of(K.BQ_CROWNS, WHITE)
static var KISSES := K.of(K.BQ_KISSES, WHITE)
static var CURTAIN := K.of(K.BQ_CURTAIN, WHITE)

## McFatface's textures and what Burger Queen has instead.
const QUEEN_SIGNS := {K.MF_FACE: K.BQ_FACE, K.MF_NAME_A: K.BQ_NAME_A, K.MF_NAME_B: K.BQ_NAME_B, K.MF_MENU_A: K.BQ_MENU_A, K.MF_MENU_B: K.BQ_MENU_B, K.MF_MENU_C: K.BQ_MENU_C,
	K.MF_MENU_D: K.BQ_MENU_D, K.MF_KIOSK: K.BQ_KIOSK, K.MF_DRIVE: K.BQ_DRIVE, K.MF_THRU: K.BQ_THRU, K.MF_BOARD: K.BQ_BOARD, K.MF_POSTER_A: K.BQ_POSTER_A,
	K.MF_POSTER_B: K.BQ_POSTER_B, K.MF_POSTER_C: K.BQ_POSTER_C, K.MF_GRILL: K.BQ_GRILL, K.MF_BURGERS: K.BQ_BURGERS, K.MF_FOUNTAIN: K.BQ_FOUNTAIN, K.MF_TILL: K.BQ_TILL,
	K.MF_TRAY: K.BQ_TRAY, K.MF_THANKS: K.BQ_THANKS, K.MF_MURAL: K.BQ_MURAL, K.MF_CUPS: K.BQ_CUPS, K.MF_BOXES: K.BQ_BOXES}
const QUEEN_COATS := [[RED, ROYAL], [YELLOW, GILT]]

## Colours of a restaurant, as in McFatMaker.THEMES, per style of QueenExterior.
const QUEEN_LOOKS := [
	{"main": Color(0.44, 0.19, 0.54, K.PLASTIC / 255.0), "second": Color(0.88, 0.68, 0.30, K.PLASTIC / 255.0), "seat": Color(0.62, 0.13, 0.24, K.TUFTED / 255.0),
		"seat2": Color(0.48, 0.22, 0.58, K.VELVET / 255.0), "table": Color(0.42, 0.27, 0.18, K.WALNUT / 255.0), "wood": Color(0.40, 0.22, 0.15, K.MAHOGANY / 255.0), "metal": Color(0.82, 0.62, 0.26, K.BRUSHED / 255.0)},
	{"main": Color(0.94, 0.89, 0.81, K.ENAMEL / 255.0), "second": Color(0.90, 0.70, 0.30, K.ENAMEL / 255.0), "seat": Color(0.82, 0.45, 0.55, K.TUFTED / 255.0),
		"seat2": Color(0.56, 0.28, 0.58, K.VELVET / 255.0), "table": Color(0.91, 0.89, 0.86, K.MARBLE / 255.0), "wood": Color(0.94, 0.89, 0.81, K.ENAMEL / 255.0), "metal": Color(0.86, 0.66, 0.30, K.BRUSHED / 255.0)},
	{"main": Color(0.62, 0.10, 0.18, K.PLASTIC / 255.0), "second": Color(0.92, 0.72, 0.30, K.PLASTIC / 255.0), "seat": Color(0.68, 0.07, 0.15, K.TUFTED / 255.0),
		"seat2": Color(0.62, 0.08, 0.16, K.VELVET / 255.0), "table": Color(0.34, 0.28, 0.33, K.MARBLE / 255.0), "wood": Color(0.33, 0.15, 0.11, K.MAHOGANY / 255.0), "metal": Color(0.84, 0.64, 0.26, K.BRUSHED / 255.0)},
	{"main": Color(0.35, 0.18, 0.41, K.PLASTIC / 255.0), "second": Color(0.82, 0.12, 0.30, K.PLASTIC / 255.0), "seat": Color(0.86, 0.22, 0.44, K.TUFTED / 255.0),
		"seat2": Color(0.96, 0.86, 0.82, K.LEATHER / 255.0), "table": Color(0.93, 0.90, 0.89, K.MARBLE / 255.0), "wood": Color(0.35, 0.18, 0.41, K.ENAMEL / 255.0), "metal": Color(0.88, 0.70, 0.42, K.BRUSHED / 255.0)},
]

var _gilded := {}               ## colors looked up so far


func dye(col: Color) -> Color:
	if brand != McFatface.QUEEN:
		return super(col)
	if _gilded.has(col):
		return _gilded[col]
	var out := col
	var layer := roundi(col.a * 255.0)
	if QUEEN_SIGNS.has(layer):
		out = print_of(QUEEN_SIGNS[layer])
	else:
		for d: Array in QUEEN_COATS:
			var from: Color = d[0]
			var k := maxf(col.r, maxf(col.g, col.b)) / maxf(from.r, maxf(from.g, from.b))
			if absf(from.r * k - col.r) + absf(from.g * k - col.g) + absf(from.b * k - col.b) < 0.02 * k:
				out = Color(clampf(d[1].r * k, 0, 1), clampf(d[1].g * k, 0, 1), clampf(d[1].b * k, 0, 1), col.a)
				break
	_gilded[col] = out
	return out


func make(design: Dictionary, size: Vector3, look: Dictionary, where: Transform3D, seed_: int) -> void:
	if not look.has("brand") and String(design.id).begins_with("bq_"):
		look = look.duplicate()
		look["brand"] = McFatface.QUEEN
	super(design, size, look, where, seed_)


func _t(key: String) -> Color:
	return QUEEN_LOOKS[int(_l.get("theme", 0)) % QUEEN_LOOKS.size()][key] if brand == McFatface.QUEEN else super(key)


## Bulbs, pearls and gems by the hundred: they have to be simple.
func _ball(p: Vector3, r: float, c: Color) -> void:
	if brand != McFatface.QUEEN:
		super(p, r, c)
		return
	turned(p.x, p.z, [Vector2(0.0, p.y - r), Vector2(r * 0.87, p.y - r * 0.5), Vector2(r * 0.87, p.y + r * 0.5), Vector2(0.0, p.y + r)], 5 if r < 0.06 else 8, c)


# ------------------------------------------------------------------ crowns, gems, lips, hearts

func _gem(q: int) -> Color:
	return Color(GEMS[q % GEMS.size()], K.ENAMEL / 255.0)


## A crown whose band stands on c. n: how many points. paper: without pearls and gems.
func crown(c: Vector3, r: float, h: float, n := 8, col := GILT, paper := false) -> void:
	var y := c.y + h * 0.36
	turned(c.x, c.z, [Vector2(r, c.y), Vector2(r * 1.04, y)], n * 2, col)
	if not paper:
		turned(c.x, c.z, [Vector2(r * 1.05, c.y - h * 0.02), Vector2(r * 1.10, c.y + h * 0.04), Vector2(r * 1.05, c.y + h * 0.10)], n * 2, col)
	for q in n:
		var a0 := TAU * q / n
		var a1 := TAU * (q + 1) / n
		var a := (a0 + a1) * 0.5
		var out := Vector3(cos(a), 0.0, sin(a))
		var tip := Vector3(c.x, c.y + h * (1.0 if q % 2 else 0.86), c.z) + out * r * 1.24
		var p := Vector3(c.x + cos(a0) * r * 1.03, y - h * 0.02, c.z + sin(a0) * r * 1.03)
		var o := Vector3(c.x + cos(a1) * r * 1.03, y - h * 0.02, c.z + sin(a1) * r * 1.03)
		quad(p, o, tip, tip, (out + Vector3.UP * -0.1).normalized(), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.05, 0.1), Vector2(0.05, 0.1))
		if paper:
			continue
		_ball(tip, h * 0.085, SATIN)
		if r > 0.07:
			_ball(Vector3(c.x, c.y + h * 0.20, c.z) + out * r * 1.03, h * 0.075, _gem(q * 2))


## A round mouth on something that faces you, w wide. Its middle at c.
func lips(c: Vector3, w: float, col := ROUGE) -> void:
	var n := 14
	var out := w * 0.10
	for q in n:
		var e := []
		for t: float in [lerpf(-1.0, 1.0, float(q) / n), lerpf(-1.0, 1.0, float(q + 1) / n)]:
			var full := 1.0 - pow(absf(t), 1.9)
			var top := 0.30 * full - 0.10 * exp(-pow(t / 0.16, 2.0))
			var low := -0.38 * pow(1.0 - pow(absf(t), 2.2), 0.9)
			e.append([c + Vector3(t * w * 0.5, top * w * 0.5, 0.0), c + Vector3(t * w * 0.5, top * w * 0.22, out * full), c + Vector3(t * w * 0.5, 0.0, out * 0.35 * full), c + Vector3(t * w * 0.5, low * w * 0.25, out * 1.1 * full), c + Vector3(t * w * 0.5, low * w * 0.5, 0.0)])
		var tilt := [Vector3(0, 0.7, 0.7), Vector3(0, -0.45, 0.9), Vector3(0, 0.45, 0.9), Vector3(0, -0.7, 0.7)]
		for k in 4:
			quad(e[0][k], e[1][k], e[1][k + 1], e[0][k + 1], tilt[k], col.darkened(0.14) if k < 2 else col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))


## A heart standing on its point, facing you, `thick` deep.
func heart(c: Vector3, r: float, thick: float, col: Color) -> void:
	var ring := []
	for k in 17:
		var a := TAU * k / 16.0
		ring.append(Vector3(pow(sin(a), 3.0) * 1.0, (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 15.0, 0.0) * r)
	for k in 16:
		var p: Vector3 = ring[k]
		var o: Vector3 = ring[k + 1]
		for z: float in [thick * 0.5, -thick * 0.5]:
			quad(c + Vector3(0, 0, z * 1.4), c + p + Vector3(0, 0, z), c + o + Vector3(0, 0, z), c + o + Vector3(0, 0, z), Vector3(0, 0, signf(z)), col, Vector2(0.3, 0.3), Vector2(p.x + 0.3, p.y + 0.3), Vector2(o.x + 0.3, o.y + 0.3), Vector2(o.x + 0.3, o.y + 0.3))
		quad(c + p + Vector3(0, 0, thick * 0.5), c + o + Vector3(0, 0, thick * 0.5), c + o - Vector3(0, 0, thick * 0.5), c + p - Vector3(0, 0, thick * 0.5), (p + o).normalized(), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.05), Vector2(0, 0.05))


## A ring of onion, lying down.
func _onion(c: Vector3, r: float, thick := 0.3, n := 10) -> void:
	var t := r * thick
	turned(c.x, c.z, [Vector2(r - t, c.y + t * 0.5), Vector2(r - t * 0.3, c.y + t), Vector2(r, c.y + t * 0.5), Vector2(r - t * 0.3, c.y), Vector2(r - t, c.y + t * 0.5)], n, RING)


## A glass with a stem and something pink in it.
func _coupe(x: float, y: float, z: float, h: float, col := BLUSH, n := 7) -> void:
	thing("coupe_glass")
	turned(x, z, [Vector2(h * 0.22, y), Vector2(h * 0.03, y + h * 0.05), Vector2(h * 0.03, y + h * 0.42), Vector2(h * 0.34, y + h * 0.62), Vector2(h * 0.36, y + h * 0.80)], n, GLASS)
	turned(x, z, [Vector2(h * 0.34, y + h * 0.78), Vector2(h * 0.24, y + h * 0.92), Vector2(0.0, y + h)], n, col)
	done()


## A bottle of scent with a bulb to squeeze. It is sauce.
func _scent(x: float, y: float, z: float, h: float, q: int) -> void:
	thing("sauce_scent")
	var c := Color(SCENTS[q % 4], K.ENAMEL / 255.0)
	if q % 2:
		soft(x - h * 0.26, x + h * 0.26, y, y + h * 0.60, z - h * 0.13, z + h * 0.13, h * 0.08, c)
	else:
		turned(x, z, [Vector2(h * 0.14, y), Vector2(h * 0.28, y + h * 0.14), Vector2(h * 0.28, y + h * 0.40), Vector2(h * 0.08, y + h * 0.62)], 9, c)
	turned(x, z, [Vector2(h * 0.09, y + h * 0.58), Vector2(h * 0.09, y + h * 0.72), Vector2(h * 0.05, y + h * 0.76), Vector2(h * 0.05, y + h * 0.90), Vector2(0.0, y + h * 0.94)], 7, GILT)
	detail(true)
	bar([Vector3(x, y + h * 0.82, z), Vector3(x + h * 0.26, y + h * 0.76, z + h * 0.10), Vector3(x + h * 0.36, y + h * 0.58, z + h * 0.16)], h * 0.018, BORDEAUX, 4)
	_ball(Vector3(x + h * 0.37, y + h * 0.50, z + h * 0.16), h * 0.09, BORDEAUX)
	detail(false)
	done()


## A lipstick, standing. col: what is in it.
func _lipstick(x: float, y: float, z: float, h: float, col := ROUGE, n := 9) -> void:
	thing("lipstick")
	var r := h * 0.15
	turned(x, z, [Vector2(r, y), Vector2(r, y + h * 0.46), Vector2(r * 0.84, y + h * 0.46), Vector2(r * 0.84, y + h * 0.60), Vector2(r * 0.68, y + h * 0.60)], n, GILT)
	turned(x, z, [Vector2(r * 0.66, y + h * 0.58), Vector2(r * 0.66, y + h * 0.80)], n, col)
	# Cut at a slant.
	var s := []
	for q in n + 1:
		var a := TAU * (q + 0.5) / n
		s.append(Vector3(x + cos(a) * r * 0.66, y + h * 0.80 + (cos(a) * 0.5 + 0.5) * h * 0.20, z + sin(a) * r * 0.66))
	for q in n:
		var p: Vector3 = s[q]
		var o: Vector3 = s[q + 1]
		quad(Vector3(p.x, y + h * 0.80, p.z), Vector3(o.x, y + h * 0.80, o.z), o, p, Vector3(p.x + o.x - 2.0 * x, 0.0, p.z + o.z - 2.0 * z).normalized(), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
		quad(Vector3(x, y + h * 0.90, z), p, o, o, Vector3(-0.7, 0.7, 0.0), col.lightened(0.08), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0.1, 0.1))
	done()


## A frame of gold round a picture, with knobs at its corners. The picture is the caller's.
func _gold_frame(x0: float, x1: float, y0: float, y1: float, w: float, d: float) -> void:
	for e: Array in [[x0, x1, y0, y0 + w], [x0, x1, y1 - w, y1], [x0, x0 + w, y0 + w, y1 - w], [x1 - w, x1, y0 + w, y1 - w]]:
		soft(e[0], e[1], e[2], e[3], 0.0, d, d * 0.45, GILT)
	detail(true)
	for x: float in [x0 + w * 0.5, x1 - w * 0.5]:
		for y: float in [y0 + w * 0.5, y1 - w * 0.5]:
			_ball(Vector3(x, y, d), w * 0.55, GILT)
	detail(false)


# ------------------------------------------------------------------ Her Majesty

## Her face: half an egg with the painted face on it, a little over 1.4 r wide and 2 r high.
func _face_of(c: Vector3, r: float) -> void:
	var rows := 9
	var cols := 8
	var s := shift
	shift = Vector2.ZERO
	var i := _b.v.size()
	var skin := print_of(K.BQ_MASK)
	for q in rows + 1:
		var b := PI * q / rows
		var y := cos(b)
		var w := 0.70 * sin(b) * (1.0 - 0.40 * pow(maxf(0.0, -y), 2.0))
		for k in cols + 1:
			var a := PI * k / cols
			var p := Vector3(cos(a) * w, y * 0.98, sin(a) * w * 0.92)
			_vert(c + p * r, Vector3(cos(a) * sin(b), y * 0.8, sin(a) * sin(b) + 0.02).normalized(), skin, Vector2(p.x * 0.5 + 0.5, p.y * 0.5 + 0.5))
	for q in rows:
		for k in cols:
			var a := i + q * (cols + 1) + k
			_b.idx.append_array([a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2])
	shift = s


## Her head: waves to the shoulders, a bun with sesame, a crown. r: half the height of her face.
func queen_head(c: Vector3, r: float) -> void:
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r), c), func():
		_face_of(Vector3(0, 0, 0.04), 1.0)
		# The hair at the back stays well behind her jaw: any further to the front, it looks like a beard.
		turned(0.0, -0.36, [Vector2(0.46, -1.00), Vector2(0.60, -0.40), Vector2(0.66, 0.10), Vector2(0.60, 0.50)], 10, LOCKS, 1.0, 0.80)
		turned(0.0, -0.10, [Vector2(0.50, -0.04), Vector2(0.80, 0.02), Vector2(0.84, 0.25), Vector2(0.74, 0.66), Vector2(0.44, 0.98), Vector2(0.0, 1.04)], 12, LOCKS, 1.0, 0.86)
		# Parted at one side, and over the ears.
		bar([Vector3(-0.70, 0.02, 0.20), Vector3(-0.60, 0.42, 0.42), Vector3(-0.28, 0.74, 0.52), Vector3(0.16, 0.86, 0.46)], 0.17, LOCKS, 7)
		bar([Vector3(0.70, 0.02, 0.20), Vector3(0.62, 0.48, 0.38), Vector3(0.40, 0.76, 0.44), Vector3(0.10, 0.88, 0.44)], 0.15, LOCKS, 7)
		for s: float in [-1.0, 1.0]:
			bar([Vector3(s * 0.68, 0.30, 0.02), Vector3(s * 0.86, -0.12, 0.10), Vector3(s * 0.76, -0.58, 0.06), Vector3(s * 0.94, -1.00, 0.16), Vector3(s * 0.84, -1.34, 0.20)], 0.22, LOCKS, 7)
			bar([Vector3(s * 0.58, 0.10, -0.34), Vector3(s * 0.74, -0.42, -0.30), Vector3(s * 0.62, -0.92, -0.28), Vector3(s * 0.72, -1.36, -0.22)], 0.25, LOCKS.darkened(0.12), 6)
			_ball(Vector3(s * 0.84, -1.38, 0.20), 0.20, LOCKS)
			_ball(Vector3(s * 0.69, -0.44, 0.40), 0.07, GILT)
			turned(s * 0.69, 0.40, [Vector2(0.0, -0.82), Vector2(0.09, -0.66), Vector2(0.0, -0.50)], 5, ROUGE)
		# The bun, on its lettuce.
		turned(0.0, -0.08, [Vector2(0.52, 0.88), Vector2(0.66, 0.98), Vector2(0.60, 1.08), Vector2(0.50, 1.10)], 12, Color(0.42, 0.64, 0.22, K.QUILT / 255.0))
		turned(0.0, -0.08, [Vector2(0.60, 1.05), Vector2(0.60, 1.22), Vector2(0.50, 1.46), Vector2(0.28, 1.64), Vector2(0.0, 1.69)], 14, BUN)
		detail(true)
		for q in 13:
			var a := 2.4 * q
			var e := 0.10 + 0.45 * sqrt(q / 13.0)
			_ball(Vector3(cos(a) * e, 1.16 + 0.53 * sqrt(maxf(0.0, 1.0 - pow(e / 0.62, 2.0))), -0.08 + sin(a) * e), 0.035, Color(0.98, 0.90, 0.72, K.PLASTIC / 255.0))
		detail(false)
		crown(Vector3(0.0, 0.84, -0.06), 0.60, 0.50, 9))


## Her Majesty: a gown down to the floor, a cape with fur, one hand on her hip and the scepter in the other. h: up to the top of her bun.
func mascot(x: float, z: float, h: float, sitting := false) -> void:
	if brand != McFatface.QUEEN:
		super(x, z, h, sitting)
		return
	var gown: Color = [Color(0.50, 0.19, 0.61, K.VELVET / 255.0), Color(0.80, 0.24, 0.44, K.VELVET / 255.0), Color(0.72, 0.07, 0.18, K.VELVET / 255.0), Color(0.30, 0.14, 0.37, K.VELVET / 255.0)][int(_l.get("theme", 0)) % 4]
	var cape := BORDEAUX if int(_l.get("theme", 0)) % 4 != 2 else Color(0.46, 0.18, 0.56, K.VELVET / 255.0)
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (h / 1.94)), Vector3(x, 0.0, z)), func():
		var up := -0.42 if sitting else 0.0
		if sitting:
			# Over her knees and down.
			turned(0.0, 0.42, [Vector2(0.27, 0.0), Vector2(0.24, 0.20), Vector2(0.20, 0.48), Vector2(0.12, 0.56), Vector2(0.0, 0.57)], 16, gown, 1.0, 0.72)
			soft(-0.19, 0.19, 0.40, 0.60, -0.14, 0.46, 0.09, gown)
		else:
			turned(0.0, 0.0, [Vector2(0.37, 0.0), Vector2(0.34, 0.06), Vector2(0.245, 0.28), Vector2(0.190, 0.50), Vector2(0.182, 0.70), Vector2(0.186, 0.80), Vector2(0.155, 0.94), Vector2(0.126, 1.02)], 18, gown, 1.0, 0.92)
			turned(0.0, 0.0, [Vector2(0.373, 0.0), Vector2(0.378, 0.03), Vector2(0.366, 0.07)], 18, GILT, 1.0, 0.92)
			# Folds.
			for q in 9:
				var a := PI * (0.06 + 0.88 * q / 8.0)
				bar([Vector3(cos(a) * 0.355, 0.06, sin(a) * 0.327), Vector3(cos(a) * 0.243, 0.29, sin(a) * 0.224), Vector3(cos(a) * 0.184, 0.56, sin(a) * 0.168)], 0.016, gown.lightened(0.06), 4)
		# Buttoned up to the throat.
		turned(0.0, 0.0, [Vector2(0.128, 1.01 + up), Vector2(0.150, 1.12 + up), Vector2(0.168, 1.24 + up), Vector2(0.155, 1.33 + up), Vector2(0.075, 1.39 + up), Vector2(0.050, 1.41 + up)], 16, gown, 1.0, 0.76)
		turned(0.0, 0.0, [Vector2(0.134, 0.99 + up), Vector2(0.140, 1.02 + up), Vector2(0.134, 1.05 + up)], 16, GILT, 1.0, 0.80)
		turned(0.0, 0.0, [Vector2(0.050, 1.39 + up), Vector2(0.047, 1.50 + up)], 10, FAIR)
		turned(0.0, 0.0, [Vector2(0.056, 1.40 + up), Vector2(0.060, 1.42 + up), Vector2(0.054, 1.44 + up)], 10, GILT)
		_ball(Vector3(0.0, 1.30 + up, 0.122), 0.026, ROUGE)
		# Cape and fur.
		var foot := 0.0 if not sitting else 0.36
		var deep := 1.0 if not sitting else 0.36
		var a0 := PI * 1.02
		for q in 8:
			var e := [a0 - 0.16 + (PI - 0.04 + 0.32) * q / 8.0, a0 - 0.16 + (PI - 0.04 + 0.32) * (q + 1) / 8.0]
			var p := []
			for a: float in e:
				p.append([Vector3(cos(a) * 0.19, 1.35 + up, sin(a) * 0.13), Vector3(cos(a) * 0.30, 0.90 + up * 0.8, sin(a) * 0.27 * deep), Vector3(cos(a) * 0.47, foot + 0.02, sin(a) * 0.48 * deep)])
			var m := (float(e[0]) + float(e[1])) * 0.5
			for k in 2:
				quad(p[0][k], p[1][k], p[1][k + 1], p[0][k + 1], Vector3(cos(m), 0.25, sin(m)).normalized(), cape, Vector2(q * 0.1, k * 0.5), Vector2(q * 0.1 + 0.1, k * 0.5), Vector2(q * 0.1 + 0.1, k * 0.5 + 0.5), Vector2(q * 0.1, k * 0.5 + 0.5))
			rod(p[0][2], p[1][2], 0.035, ERMINE, 5)
			if q in [0, 7]:
				bar(p[0] if q == 0 else p[1], 0.032, ERMINE, 5)
		turned(0.0, -0.005, [Vector2(0.10, 1.41 + up), Vector2(0.17, 1.415 + up), Vector2(0.225, 1.36 + up), Vector2(0.235, 1.29 + up), Vector2(0.19, 1.27 + up)], 14, ERMINE, 1.0, 0.74)
		# Arms in long gloves.
		var hip := Vector3(-0.165, 1.02 + up, 0.07)
		bar([Vector3(-0.17, 1.31 + up, 0.0), Vector3(-0.345, 1.13 + up, -0.02), hip], 0.036, SATIN, 7)
		_ball(hip, 0.045, SATIN)
		var hand := Vector3(0.36, 1.20 + up, 0.17)
		bar([Vector3(0.17, 1.31 + up, 0.0), Vector3(0.31, 1.10 + up, 0.05), hand], 0.036, SATIN, 7)
		_ball(hand, 0.048, SATIN)
		rod(Vector3(0.36, 0.62 + up, 0.17), Vector3(0.36, 1.58 + up, 0.17), 0.013, GILT, 6)
		_burger(0.36, 1.58 + up, 0.17, 0.052)
		queen_head(Vector3(0.0, 1.615 + up, 0.0), 0.135))


## What comes on a tray wears a crown.
func _burger(x: float, y: float, z: float, r := 0.05) -> void:
	thing("burger")
	super(x, y, z, r)
	if brand == McFatface.QUEEN:
		crown(Vector3(x, y + r * 1.22, z), r * 0.42, r * 0.62, 5)
	done()


# ------------------------------------------------------------------ the counter

## The front of a counter: her cloth, panels in gold frames, a curtain, or quilted leather.
func _dressed(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	match int(_l.get("theme", 0)) % 4:
		0: front(x0, x1, y0, y1, z, CROWNS)
		1:
			var n := maxi(1, roundi((x1 - x0) / 0.55))
			for q in n:
				var a := lerpf(x0, x1, float(q) / n) + 0.05
				var b := lerpf(x0, x1, float(q + 1) / n) - 0.05
				front(a, b, y0 + 0.06, y1 - 0.06, z, GILT)
				front(a + 0.02, b - 0.02, y0 + 0.08, y1 - 0.08, z + 0.002, Color(0.86, 0.62, 0.68, K.DAMASK / 255.0))
		2: front(x0, x1, y0, y1, z, CURTAIN)
		_: front(x0, x1, y0, y1, z, _t("seat"))
	for y: float in [y0, y1 - 0.03]:
		box(x0, x1, y, y + 0.03, z - 0.005, z + 0.012, GILT, FRONT | TOP | BOTTOM)


func _bq_counter() -> void:
	var z1 := _dp - 0.05
	box(0, _w, 0.10, _h - 0.04, 0, z1, _t("main"), ALL & ~TOP)
	box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES)
	_dressed(0.0, _w, 0.11, _h - 0.05, z1 + 0.003)
	soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, STONE)
	var parts: Array = _opt("parts", [])
	if not parts.is_empty():
		_container(parts[0], _opt("share", 0.5), AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
		_container(parts[1], 1.0 - float(_opt("share", 0.5)), AABB(Vector3(0.06, _h, 0.06), Vector3(_w - 0.12, 0.40, _dp - 0.12)))
	var x := _w * 0.5
	if _opt("till", false):
		# A register like a jewel box.
		soft(x - 0.21, x + 0.21, _h, _h + 0.10, 0.08, 0.46, 0.02, GILT)
		inside(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.35), Vector3(x, _h + 0.09, 0.26)), func():
			soft(-0.18, 0.18, 0.0, 0.27, -0.03, 0.0, 0.012, GILT)
			print_front(-0.16, 0.16, 0.02, 0.255, 0.002, print_of(K.BQ_TILL))
			inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -0.032)), func(): print_front(-0.12, 0.12, 0.02, 0.26, 0.0, print_of(K.BQ_FACE))))
		detail(true)
		for q in 5:
			_ball(Vector3(x - 0.15 + 0.075 * q, _h + 0.05, 0.462), 0.018, _gem(q))
		# Ring for service. Once.
		turned(_w - 0.13, 0.44, [Vector2(0.055, _h), Vector2(0.055, _h + 0.012), Vector2(0.045, _h + 0.035), Vector2(0.0, _h + 0.055)], 10, GILT)
		_ball(Vector3(_w - 0.13, _h + 0.06, 0.44), 0.010, DUSK)
		detail(false)
		return
	match String(_opt("top", "")):
		"rings":
			for q in 3:
				_ring_post(_w * (0.2 + 0.3 * q), _h, _dp * 0.46, 0.34, 0.082 - 0.01 * (q % 2))
		"crowns":
			# Paper ones, for guests who behaved.
			for q in 4:
				var a := _w * (0.14 + 0.24 * q)
				turned(a, _dp * 0.45, [Vector2(0.06, _h), Vector2(0.05, _h + 0.02), Vector2(0.012, _h + 0.03), Vector2(0.012, _h + 0.10 + 0.07 * (q % 2)), Vector2(0.07, _h + 0.13 + 0.07 * (q % 2)), Vector2(0.0, _h + 0.17 + 0.07 * (q % 2))], 8, DUSK)
				crown(Vector3(a, _h + 0.11 + 0.07 * (q % 2), _dp * 0.45), 0.082, 0.13, 7, [GILT, BLUSH, Color(0.62, 0.36, 0.72, K.ENAMEL / 255.0), GILT][q], true)
		"pillow":
			_cushion(x, _h, _dp * 0.46, 0.21)
			_burger(x, _h + 0.10, _dp * 0.46, 0.088)
		_:
			for k in rng.randi_range(0, 2):
				_tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.randf_range(-0.3, 0.3))


## A velvet cushion with a tassel at each corner.
func _cushion(x: float, y: float, z: float, r: float) -> void:
	thing("velvet_cushion")
	soft(x - r, x + r, y, y + 0.11, z - r * 0.8, z + r * 0.8, 0.05, BORDEAUX)
	detail(true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_ball(Vector3(x + sx * r, y + 0.055, z + sz * r * 0.8), 0.022, GILT)
			rod(Vector3(x + sx * r, y + 0.05, z + sz * r * 0.8), Vector3(x + sx * (r + 0.02), y + 0.005, z + sz * (r * 0.8 + 0.02)), 0.012, GILT, 4)
	detail(false)
	done()


## Onion rings on a post, like bracelets.
func _ring_post(x: float, y: float, z: float, h: float, r: float) -> void:
	thing("onion_rings")
	turned(x, z, [Vector2(r * 1.15, y), Vector2(r * 1.1, y + 0.02), Vector2(0.014, y + 0.03), Vector2(0.012, y + h - 0.03)], 9, GILT)
	_ball(Vector3(x, y + h - 0.02, z), 0.022, GILT)
	var n := int((h - 0.08) / (r * 0.31))
	for q in n:
		_onion(Vector3(x + rng.randf_range(-0.008, 0.008), y + 0.022 + r * 0.31 * q, z + rng.randf_range(-0.008, 0.008)), r, 0.30, 8)
	done()


# ------------------------------------------------------------------ behind it

## Shakes, stacked the way it is done at weddings.
func _bq_tower() -> void:
	_cabinet(0, _w, 0.88, _dp, _t("main"), 2)
	_dressed(0.0, _w, 0.14, 0.84, _dp + 0.002)
	soft(0, _w, 0.88, 0.92, 0, _dp, 0.010, STONE)
	var h := (_h - 0.92) / 3.2
	for q in 3:
		var n := 4 - q
		for k in n:
			for m in (2 if q < 2 else 1):
				_coupe(_w * 0.5 + (k - (n - 1) * 0.5) * h * 0.80, 0.92 + h * 0.86 * q, _dp * 0.46 + (m - 0.5) * h * 0.76 * (1.0 if q < 2 else 0.0), h, [BLUSH, SATIN, Color(0.42, 0.24, 0.17, K.PLASTIC / 255.0)][(q + k) % 3], 6)
	_coupe(_w * 0.5, 0.92 + h * 2.2, _dp * 0.46, h, ROUGE, 7)


## Burgers wait before a mirror with bulbs, like everybody here.
func _bq_warmer() -> void:
	_container("warmer", 0.6, AABB(Vector3(0, 0.82, 0), Vector3(_w, _h - 0.82, _dp)))
	_container("cupboard", 0.4, AABB(Vector3.ZERO, Vector3(_w, 0.80, _dp)))
	_cabinet(0, _w, 0.80, _dp, _t("main"), 2)
	soft(0, _w, 0.80, _h, 0, _dp - 0.04, 0.02, GILT)
	print_front(0.08, _w - 0.08, 0.88, _h - 0.08, _dp - 0.036, print_of(K.BQ_BURGERS))
	_bulbs(0.04, _w - 0.04, 0.84, _h - 0.04, _dp - 0.03, 0.020)


func _bq_ringstand() -> void:
	_cabinet(0, _w, _h - 0.04, _dp, _t("main"), 2)
	_dressed(0.0, _w, 0.14, _h - 0.08, _dp + 0.002)
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, STONE)
	for q in 3:
		_ring_post(_w * (0.19 + 0.31 * q), _h, _dp * 0.44, 0.40 + 0.08 * (q % 2), 0.10)
	flat(0.05, _w - 0.05, 0.05, _dp - 0.06, _h + 0.003, K.of(K.BQ_KISSES, WHITE))


# ------------------------------------------------------------------ for customers

## Eau de Ketchup, Mustard No. 5, Mayo by Night and L'Eau de Relish.
func _bq_perfume() -> void:
	_cabinet(0, _w, _h - 0.05, _dp, _t("main"), maxi(2, int(_w / 0.55)))
	_dressed(0.0, _w, 0.14, _h - 0.09, _dp + 0.002)
	soft(-0.01, _w + 0.01, _h - 0.05, _h, 0, _dp + 0.01, 0.012, STONE)
	for q in 4:
		_scent(_w * (0.14 + 0.24 * q), _h, _dp * 0.50, 0.26 + 0.05 * (q % 2), q)
	box(0.02, _w - 0.02, _h, _h + 0.50, 0.0, 0.03, GILT)
	front(0.06, _w - 0.06, _h + 0.04, _h + 0.46, 0.032, MIRROR)
	_bulbs(0.04, _w - 0.04, _h + 0.02, _h + 0.48, 0.036, 0.015)
	detail(true)
	for q in 3:
		_ball(Vector3(_w * (0.26 + 0.24 * q), _h + 0.02, _dp - 0.08), 0.020, [SATIN, BLUSH, SATIN][q])
	detail(false)


## You are dismissed.
func _bq_bin() -> void:
	var n: int = _opt("doors", 1)
	box(0, _w, 0.06, _h - 0.07, 0, _dp - 0.02, _t("main"), ALL & ~TOP)
	box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES)
	soft(-0.01, _w + 0.01, _h - 0.07, _h - 0.03, 0, _dp, 0.012, STONE)
	for x: float in [0.0, _w - 0.03]:
		rod(Vector3(x + 0.015, 0.06, _dp - 0.02), Vector3(x + 0.015, _h - 0.07, _dp - 0.02), 0.018, GILT, 6)
	for q in n:
		var a := _w * q / n + 0.05
		var b := _w * (q + 1) / n - 0.05
		var s := b - a
		print_front(a, b, _h - 0.62 - s, _h - 0.62, _dp - 0.016, print_of(K.BQ_THANKS))
		soft(a, b, _h - 0.44, _h - 0.16, _dp - 0.02, _dp - 0.005, 0.006, DUSK)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, _h - 0.18, _dp - 0.004)), func(): soft(a + 0.02, b - 0.02, -0.24, 0.0, 0.0, 0.012, 0.005, GILT))
		detail(true)
		lips(Vector3((a + b) * 0.5, _h - 0.52, _dp - 0.016), s * 0.26)
		detail(false)
	for k in rng.randi_range(0, 2):
		_tray(_w * 0.5, _h - 0.03 + 0.025 * k, _dp * 0.46, PI * 0.5 + rng.randf_range(-0.1, 0.1))
	for q in (_opt("parts", []) as Array).size():
		_container(_d.parts[q], 0.5, AABB(Vector3(_w * q * 0.5, 0, 0), Vector3(_w * 0.5, _h, _dp)))


func _bq_booth() -> void:
	var type: String = _opt("type", "velvet")
	var bench := 0.52
	for s in 2:
		inside(Transform3D.IDENTITY if s == 0 else Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3(_w, 0, _dp)), _grand_bench.bind(type, 0.45, bench))
	var x0 := bench + 0.06
	var x1 := _w - bench - 0.06
	soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, STONE if type != "throne" else _t("table"))
	turned(_w * 0.5, _dp * 0.45, [Vector2(0.21, 0.0), Vector2(0.20, 0.02), Vector2(0.06, 0.10), Vector2(0.035, 0.30), Vector2(0.05, 0.60), Vector2(0.14, 0.715)], 12, GILT)
	for q in 2:
		if rng.randf() < 0.42:
			_tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), PI * 0.5 * (1.0 if q == 0 else -1.0) + rng.randf_range(-0.3, 0.3))
	if rng.randf() < 0.4:
		detail(true)
		_lipstick(_w * 0.5, 0.745, 0.10, 0.16)
		detail(false)


## One bench, its back at x = 0.
func _grand_bench(type: String, y: float, bench: float) -> void:
	match type:
		"lips":
			# The lower one to sit on, the upper one to lean on.
			box(0.10, bench - 0.10, 0.0, 0.16, 0.12, _dp - 0.12, BLACK, SIDES)
			var red := Color(0.80, 0.06, 0.17, K.LEATHER / 255.0)
			_lip(0.08, bench, 0.13, y + 0.02, false, red)
			_lip(0.0, 0.24, y - 0.06, _h, true, red.darkened(0.10))
		"throne":
			box(0.0, bench - 0.02, 0.0, y - 0.10, 0.02, _dp - 0.02, _t("wood"), SIDES, true)
			soft(0.06, bench, y - 0.11, y + 0.02, 0.05, _dp - 0.05, 0.045, _t("seat"))
			box(0.0, 0.06, y - 0.10, _h - 0.16, 0.04, _dp - 0.04, _t("wood"), ALL, true)
			soft(0.05, 0.12, y + 0.02, _h - 0.22, 0.10, _dp - 0.10, 0.03, _t("seat"))
			for z: float in [0.03, _dp - 0.03]:
				rod(Vector3(0.03, 0.0, z), Vector3(0.03, _h - 0.08, z), 0.026, GILT, 7)
				_ball(Vector3(0.03, _h - 0.05, z), 0.042, GILT)
				bar([Vector3(0.05, y + 0.20, z), Vector3(bench - 0.08, y + 0.20, z), Vector3(bench - 0.06, 0.0, z)], 0.022, GILT, 6)
			rod(Vector3(0.03, _h - 0.16, 0.03), Vector3(0.03, _h - 0.16, _dp - 0.03), 0.026, GILT, 7)
			crown(Vector3(0.035, _h - 0.15, _dp * 0.5), 0.030 + 0.045, 0.14, 7)
		_:
			box(0.0, bench - 0.02, 0.0, 0.10, 0.05, _dp - 0.04, GILT, SIDES)
			box(0.0, bench - 0.01, 0.10, y - 0.10, 0.02, _dp - 0.02, _t("seat"), SIDES)
			soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.045, _t("seat"))
			soft(0.0, 0.15, y - 0.10, _h - 0.09, 0.01, _dp - 0.01, 0.045, _t("seat"))
			# The top goes in waves.
			for q in 3:
				var a := lerpf(0.01, _dp - 0.01, q / 3.0)
				var b := lerpf(0.01, _dp - 0.01, (q + 1) / 3.0)
				soft(0.005, 0.145, _h - 0.17, _h if q == 1 else _h - 0.04, a, b, 0.055, _t("seat"))


## One lip as wide as the bench, from x0 to x1 and y0 to y1, thin at its ends. The upper one dips in the middle.
func _lip(x0: float, x1: float, y0: float, y1: float, upper: bool, col: Color) -> void:
	var n := 14
	var m := 8
	var rings := []
	for q in n + 1:
		var t := -1.0 + 2.0 * q / n
		var full := sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.6))) * 0.90 + 0.10
		var top := lerpf(y0, y1, full * (1.0 - (0.16 * exp(-pow(t / 0.16, 2.0)) if upper else 0.0)))
		var low := y0 if upper else lerpf(y1, y0, full) * 0.6 + y0 * 0.4
		var deep := (x1 - x0) * 0.5 * (0.45 + 0.55 * full)
		var ring := []
		for k in m:
			var a := TAU * (k + 0.5) / m
			var c := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.7), signf(sin(a)) * pow(absf(sin(a)), 0.7))
			ring.append(Vector3((x1 if not upper else x0 + deep * 2.0) - deep + c.x * deep, (top + low) * 0.5 + c.y * (top - low) * 0.5, lerpf(0.01, _dp - 0.01, float(q) / n)))
		rings.append(ring)
	for q in n:
		for k in m:
			var a := TAU * (k + 1.0) / m
			var o := (k + 1) % m
			quad(rings[q][k], rings[q + 1][k], rings[q + 1][o], rings[q][o], Vector3(cos(a), sin(a), 0.0), col, Vector2(rings[q][k].z, k * 0.1), Vector2(rings[q + 1][k].z, k * 0.1), Vector2(rings[q + 1][k].z, k * 0.1 + 0.1), Vector2(rings[q][k].z, k * 0.1 + 0.1))
	for q: int in [0, n]:
		for k in range(1, m - 1):
			quad(rings[q][0], rings[q][k], rings[q][k + 1], rings[q][k + 1], Vector3(0, 0, -1.0 if q == 0 else 1.0), col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0.1, 0.1))


func _bq_table() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	match String(_opt("type", "round")):
		"crown":
			# Stands on a crown as large as she would like it.
			crown(Vector3(x, 0.03, z), _w * 0.27, _h - 0.12, 8)
			turned(x, z, [Vector2(_w * 0.27, 0.0), Vector2(_w * 0.27, 0.05)], 16, GILT)
			turned(x, z, [Vector2(0.03, 0.02), Vector2(0.03, _h - 0.03)], 8, GILT)
			turned(x, z, [Vector2(0.0, _h - 0.03), Vector2(_w * 0.485, _h - 0.03), Vector2(_w * 0.495, _h - 0.015), Vector2(_w * 0.485, _h), Vector2(0.0, _h)], 22, STONE)
		"banquet":
			# Under a cloth.
			soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, KISSES)
			for e: Array in [[0.0, _w, _dp - 0.002, 0], [0.0, _w, 0.002, 0]]:
				front(e[0], e[1], _h - 0.30, _h - 0.01, e[2], KISSES)
			for a: float in [0.002, _w - 0.002]:
				side(a, _h - 0.30, _h - 0.01, 0.0, _dp, KISSES, a > 0.1)
			for q in 2:
				turned(_w * (0.22 + 0.56 * q), z, [Vector2(0.22, 0.0), Vector2(0.20, 0.03), Vector2(0.05, 0.10), Vector2(0.04, 0.40), Vector2(0.10, _h - 0.03)], 10, GILT)
			detail(true)
			_candles(x, _h, z, 0.36, 3)
			detail(false)
		"square":
			soft(0, _w, _h - 0.035, _h, 0, _dp, 0.012, _t("table"))
			box(0.01, _w - 0.01, _h - 0.055, _h - 0.035, 0.01, _dp - 0.01, GILT, SIDES)
			for p in _corners(0.05):
				bar([Vector3(p.x, _h - 0.05, p.y), Vector3(lerpf(p.x, x, 0.18), 0.36, lerpf(p.y, z, 0.18)), Vector3(p.x, 0.0, p.y)], 0.018, GILT, 6)
		_:
			turned(x, z, [Vector2(0.24, 0.0), Vector2(0.23, 0.02), Vector2(0.07, 0.08), Vector2(0.035, 0.30), Vector2(0.05, 0.55), Vector2(0.16, _h - 0.03)], 14, GILT)
			turned(x, z, [Vector2(0.0, _h - 0.03), Vector2(_w * 0.485, _h - 0.03), Vector2(_w * 0.495, _h - 0.015), Vector2(_w * 0.485, _h), Vector2(0.0, _h)], 22, STONE)


## A candlestick with arms. What burns are fries.
func _candles(x: float, y: float, z: float, h: float, n: int) -> void:
	thing("candlestick")
	turned(x, z, [Vector2(h * 0.22, y), Vector2(h * 0.20, y + h * 0.04), Vector2(h * 0.035, y + h * 0.10), Vector2(h * 0.025, y + h * 0.62)], 8, GILT)
	for q in n:
		var s := (q - (n - 1) * 0.5) / maxf(1.0, (n - 1) * 0.5)
		var top := y + h * (0.74 - 0.10 * absf(s))
		var a := x + s * h * 0.32
		bar([Vector3(x, y + h * 0.46, z), Vector3(lerpf(x, a, 0.75), y + h * 0.42, z), Vector3(a, top - h * 0.10, z), Vector3(a, top, z)], h * 0.016, GILT, 5)
		turned(a, z, [Vector2(h * 0.02, top - h * 0.02), Vector2(h * 0.05, top)], 7, GILT)
		box(a - h * 0.016, a + h * 0.016, top, top + h * 0.17, z - h * 0.016, z + h * 0.016, Color(0.96, 0.78, 0.30, K.PLASTIC / 255.0), SIDES | TOP)
		turned(a, z, [Vector2(0.0, top + h * 0.16), Vector2(h * 0.020, top + h * 0.20), Vector2(0.0, top + h * 0.26)], 5, Color(1.0, 0.78, 0.34, K.AM_LAMP / 255.0))
	done()


func _bq_chair() -> void:
	var y := 0.45
	var gold := _t("metal")
	match String(_opt("type", "")):
		"heart":
			for p in _corners(0.05):
				rod(Vector3(p.x, 0.0, p.y), Vector3(lerpf(p.x, _w * 0.5, 0.2), y - 0.04, lerpf(p.y, _dp * 0.5, 0.2)), 0.012, gold, 6)
			turned(_w * 0.5, _dp * 0.54, [Vector2(0.18, y - 0.05), Vector2(0.21, y - 0.02), Vector2(0.20, y + 0.03), Vector2(0.0, y + 0.045)], 14, _t("seat2"))
			for s: float in [-0.07, 0.07]:
				rod(Vector3(_w * 0.5 + s, y - 0.02, 0.07), Vector3(_w * 0.5 + s, y + 0.18, 0.045), 0.010, gold, 5)
			heart(Vector3(_w * 0.5, y + 0.245, 0.045), minf(_w * 0.47, (_h - y - 0.02) * 0.47), 0.05, _t("seat2"))
		"pouf":
			turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.44, 0.02), Vector2(_w * 0.49, 0.10), Vector2(_w * 0.49, _h - 0.12), Vector2(_w * 0.42, _h - 0.02), Vector2(0.0, _h)], 16, _t("seat"))
			turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.46, 0.0), Vector2(_w * 0.46, 0.05)], 16, GILT)
			detail(true)
			_ball(Vector3(_w * 0.5, _h, _dp * 0.5), 0.022, GILT)
			detail(false)
		"throne":
			for p in _corners(0.03):
				rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, y if p.y > _dp * 0.5 else _h - 0.07, p.y), 0.018, GILT, 6)
			soft(0.0, _w, y - 0.07, y + 0.03, 0.02, _dp, 0.035, _t("seat"))
			soft(0.02, _w - 0.02, y + 0.10, _h - 0.10, 0.01, 0.065, 0.025, _t("seat"))
			rod(Vector3(0.03, _h - 0.09, 0.03), Vector3(_w - 0.03, _h - 0.09, 0.03), 0.018, GILT, 6)
			crown(Vector3(_w * 0.5, _h - 0.09, 0.055), 0.045, 0.085, 6)
		_:
			# Slim and gold, with a cushion.
			for p in _corners(0.03):
				rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, y if p.y > _dp * 0.5 else _h, p.y), 0.012, gold, 6)
			box(0.015, _w - 0.015, y - 0.03, y - 0.005, 0.02, _dp - 0.015, gold)
			soft(0.02, _w - 0.02, y - 0.01, y + 0.035, 0.04, _dp - 0.01, 0.02, _t("seat2"))
			for h: float in [_h - 0.015, y + 0.16]:
				rod(Vector3(0.03, h, 0.03), Vector3(_w - 0.03, h, 0.03), 0.012, gold, 6)
			detail(true)
			for q in 4:
				var x := 0.03 + (_w - 0.06) * (q + 1) / 5.0
				rod(Vector3(x, y + 0.16, 0.03), Vector3(x, _h - 0.015, 0.03), 0.007, gold, 4)
			detail(false)


## Sit. She will allow a photo. One.
func _bq_throne() -> void:
	for q in 2:
		var i := 0.0 if q == 0 else 0.12
		soft(i, _w - i, 0.13 * q, 0.13 * q + 0.13, 0.0, _dp - 0.26 * q, 0.02, STONE)
	flat(_w * 0.28, _w * 0.72, 0.1, _dp - 0.26, 0.262, Color(0.70, 0.06, 0.16, K.VELVET / 255.0))
	front(_w * 0.28, _w * 0.72, 0.13, 0.26, _dp - 0.258, Color(0.70, 0.06, 0.16, K.VELVET / 255.0))
	var c := _w * 0.5
	var w := _w * 0.30
	var y := 0.70
	var z1 := _dp - 0.42
	for s: float in [-1.0, 1.0]:
		var x := c + s * w
		turned(x, 0.12, [Vector2(0.050, 0.26), Vector2(0.045, _h - 0.42), Vector2(0.060, _h - 0.40), Vector2(0.060, _h - 0.36), Vector2(0.0, _h - 0.35)], 9, GILT)
		_ball(Vector3(x, _h - 0.30, 0.12), 0.066, _gem(0))
		turned(x, z1 - 0.05, [Vector2(0.055, 0.26), Vector2(0.040, 0.40), Vector2(0.050, 0.92)], 9, GILT)
		soft(x - 0.055, x + 0.055, 0.90, 0.97, 0.10, z1, 0.03, _t("seat"))
		_ball(Vector3(x, 0.94, z1 + 0.01), 0.065, GILT)
	box(c - w, c + w, 0.34, y - 0.10, 0.08, z1 - 0.04, GILT, SIDES)
	soft(c - w + 0.02, c + w - 0.02, y - 0.12, y, 0.10, z1, 0.05, _t("seat"))
	box(c - w, c + w, y, _h - 0.40, 0.06, 0.12, GILT)
	soft(c - w + 0.06, c + w - 0.06, y + 0.02, _h - 0.46, 0.10, 0.20, 0.04, _t("seat"))
	# Fur over one arm, and the crown over it all.
	soft(c + w - 0.10, c + w + 0.09, 0.62, 1.00, 0.24, z1 - 0.10, 0.06, ERMINE)
	crown(Vector3(c, _h - 0.38, 0.13), 0.125, 0.36, 8)
	bump(c - w, c + w, 0.26, _h - 0.4, 0.06, z1)


func _bq_statue() -> void:
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.47, 0.0), Vector2(0.47, 0.05), Vector2(0.43, 0.07), Vector2(0.43, 0.15), Vector2(0.46, 0.17), Vector2(0.0, 0.18)], 20, STONE)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.435, 0.08), Vector2(0.435, 0.14)], 20, GILT)
	inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), Vector3(_w * 0.5, 0.18, _dp * 0.5 - 0.02)), func(): mascot(0.0, 0.0, _h - 0.24))


## Her, on a sofa, with room for you at a decent distance.
func _bq_sofa() -> void:
	for x: float in [0.08, _w - 0.08]:
		for z: float in [0.08, _dp - 0.34]:
			_ball(Vector3(x, 0.05, z), 0.05, GILT)
	# Not deep: her knees come over the edge.
	soft(0.0, _w, 0.08, 0.32, 0.02, _dp - 0.28, 0.05, _t("seat"))
	soft(0.10, _w - 0.10, 0.28, 0.45, 0.14, _dp - 0.25, 0.06, _t("seat"))
	soft(0.0, _w, 0.28, 0.82, 0.0, 0.16, 0.06, _t("seat"))
	for x: float in [0.0, _w - 0.14]:
		soft(x, x + 0.14, 0.28, 0.62, 0.04, _dp - 0.27, 0.06, _t("seat"))
	rod(Vector3(0.05, 0.82, 0.08), Vector3(_w - 0.05, 0.82, 0.08), 0.022, GILT, 6)
	soft(_w * 0.72, _w * 0.72 + 0.34, 0.44, 0.74, 0.15, 0.27, 0.05, KISSES)
	inside(Transform3D(Basis(Vector3.UP, 0.12), Vector3(_w * 0.30, 0.0, _dp - 0.61)), func(): mascot(0.0, 0.0, 1.72, true))


func _bq_rope() -> void:
	for x: float in [0.15, _w - 0.15]:
		turned(x, _dp * 0.5, [Vector2(0.14, 0.0), Vector2(0.13, 0.025), Vector2(0.03, 0.05), Vector2(0.025, _h - 0.09)], 12, GILT)
		crown(Vector3(x, _h - 0.09, _dp * 0.5), 0.04, 0.085, 6)
	var pts := []
	for q in 9:
		var a := q / 8.0
		pts.append(Vector3(lerpf(0.15, _w - 0.15, a), _h - 0.14 - 0.22 * (1.0 - pow(a * 2.0 - 1.0, 2.0)), _dp * 0.5))
	bar(pts, 0.022, BORDEAUX, 6)


## Runs up to the counter.
func _bq_carpet() -> void:
	box(0.0, _w, 0.0, 0.012, 0.0, _dp, GILT, ALL & ~BOTTOM)
	flat(0.05, _w - 0.05, 0.03, _dp - 0.03, 0.014, Color(0.70, 0.06, 0.16, K.VELVET / 255.0))


## A mirror with bulbs, and what it takes.
func _bq_vanity() -> void:
	soft(0, _w, _h - 0.04, _h, 0, _dp, 0.012, STONE)
	for x: float in [0.0, _w - 0.34]:
		box(x + 0.01, x + 0.33, 0.10, _h - 0.04, 0.02, _dp - 0.03, _t("main"))
		box(x + 0.04, x + 0.30, 0.0, 0.10, 0.05, _dp - 0.07, GILT, SIDES)
		for q in 3:
			var y := 0.13 + 0.19 * q
			soft(x + 0.03, x + 0.31, y, y + 0.17, _dp - 0.03, _dp - 0.012, 0.006, BLUSH)
			detail(true)
			_ball(Vector3(x + 0.17, y + 0.085, _dp), 0.015, GILT)
			detail(false)
	box(0.08, _w - 0.08, _h + 0.06, 1.62, 0, 0.03, GILT)
	front(0.13, _w - 0.13, _h + 0.11, 1.57, 0.032, MIRROR)
	_bulbs(0.105, _w - 0.105, _h + 0.085, 1.595, 0.04, 0.020)
	crown(Vector3(_w * 0.5, 1.60, 0.10), 0.075, 0.13, 7)
	var x := 0.12
	while x < _w - 0.10:
		var z := rng.randf_range(0.16, _dp - 0.12)
		match rng.randi() % 4:
			0: _scent(x, _h, z, 0.15, rng.randi() % 4)
			1: _lipstick(x, _h, z, 0.11, _gem(0) if rng.randf() < 0.6 else BLUSH, 6)
			2:
				# A puff on its box.
				thing("powder_puff")
				turned(x, z, [Vector2(0.05, _h), Vector2(0.05, _h + 0.04), Vector2(0.0, _h + 0.04)], 9, GILT)
				_ball(Vector3(x, _h + 0.055, z), 0.035, BLUSH)
				done()
			_:
				thing("rouge_tin")
				turned(x, z, [Vector2(0.045, _h), Vector2(0.040, _h + 0.02), Vector2(0.0, _h + 0.02)], 9, ROUGE)
				done()
		x += rng.randf_range(0.11, 0.18)


## Four pictures of you, one of her.
func _bq_photo() -> void:
	var a := _w * 0.56
	box(0.0, _w, 0.0, 0.10, 0.0, _dp, DUSK)
	box(0.0, 0.04, 0.10, _h, 0.0, _dp, ROYAL)
	box(_w - 0.04, _w, 0.10, _h, 0.0, _dp, ROYAL)
	box(0.0, _w, 0.10, _h, 0.0, 0.03, ROYAL)
	box(0.0, _w, _h - 0.34, _h, 0.03, _dp, ROYAL)
	name_sign(0.06, _w - 0.06, _h - 0.17 - (_w - 0.12) * 0.1, _h - 0.17 + (_w - 0.12) * 0.1, _dp + 0.002)
	# The cabin, behind half a curtain.
	box(0.04, a, 0.10, _h - 0.34, 0.03, 0.05, DUSK)
	turned(a * 0.5, _dp * 0.42, [Vector2(0.10, 0.10), Vector2(0.03, 0.13), Vector2(0.03, 0.46), Vector2(0.17, 0.48), Vector2(0.17, 0.54), Vector2(0.0, 0.55)], 12, _t("seat"))
	for q in 5:
		var x := 0.05 + a * 0.13 * q
		soft(x, x + a * 0.15, 0.62, _h - 0.35, _dp - 0.07, _dp - 0.015, 0.025, CURTAIN)
	rod(Vector3(0.03, _h - 0.36, _dp - 0.04), Vector3(a, _h - 0.36, _dp - 0.04), 0.012, GILT, 5)
	# Screen, slot, samples.
	box(a, _w - 0.04, 0.10, _h - 0.34, 0.03, _dp - 0.02, ROYAL)
	var s := _w - 0.04 - a
	for q in 4:
		quarter(a + s * 0.12 + s * 0.40 * (q % 2), a + s * 0.48 + s * 0.40 * (q % 2), 1.06 - s * 0.40 * (q / 2), 1.06 + s * 0.36 - s * 0.40 * (q / 2), _dp - 0.017, K.BQ_PORTRAITS, q)
	box(a + s * 0.2, a + s * 0.8, 0.42, 0.50, _dp - 0.02, _dp - 0.016, BLACK, FRONT)
	_bulbs(0.03, _w - 0.03, _h - 0.31, _h - 0.03, _dp + 0.004, 0.018)


## Ketchup by the lipstick.
func _bq_vending() -> void:
	box(0, _w, 0.06, _h, 0, _dp - 0.03, ROUGE)
	box(0.04, _w - 0.04, 0.0, 0.06, 0.04, _dp - 0.08, GILT, SIDES)
	var b := _w * 0.72
	soft(0.02, _w - 0.02, 0.10, _h - 0.02, _dp - 0.03, _dp - 0.005, 0.01, _t("main"))
	print_front(0.05, b, _h - 0.30 - (b - 0.05) * 1.35, _h - 0.30, _dp - 0.003, print_of(K.BQ_LIPSTICKS))
	name_sign(0.06, _w - 0.06, _h - 0.06 - (_w - 0.12) * 0.2, _h - 0.06, _dp - 0.003)
	box(0.08, b - 0.03, 0.20, 0.36, _dp - 0.005, _dp, BLACK)
	detail(true)
	lips(Vector3((b + 0.05) * 0.5, 0.46, _dp - 0.003), 0.18)
	for q in 6:
		var x := b + 0.05 + 0.055 * (q % 2)
		_ball(Vector3(x + 0.02, 1.04 + 0.055 * (q / 2), _dp - 0.004), 0.020, GILT)
	box(b + 0.05, b + 0.14, 0.86, 0.88, _dp - 0.005, _dp, BLACK)
	detail(false)


func _bq_candelabra() -> void:
	_candles(_w * 0.5, 0.0, _dp * 0.5, _h / 1.01, 5)


func _bq_magrack() -> void:
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, _h, 0.0, _dp * 0.5, GILT, ALL)
	for q in 3:
		var y := 0.12 + (_h - 0.16) * q / 3.0
		var h := (_h - 0.16) / 3.0 - 0.04
		var z := _dp - 0.10 - 0.09 * q
		box(0.03, _w - 0.03, y - 0.02, y, 0.0, z + 0.02, _t("main"))
		var n := 2
		var s := minf(h, (_w - 0.08) / n - 0.02)
		for k in n:
			var x := _w * (k + 0.5) / n
			inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(x, y, z - 0.01)), func():
				thing("magazine")
				box(-s * 0.5, s * 0.5, 0.0, s, -0.03, 0.0, SATIN, ALL & ~FRONT)
				quarter(-s * 0.5, s * 0.5, 0.0, s, 0.001, K.BQ_MAGS, (q + k * 3) % 4)
				done())
		rod(Vector3(0.02, y + 0.06, z + 0.03), Vector3(_w - 0.02, y + 0.06, z + 0.03), 0.007, GILT, 5)
	box(0.0, _w, _h - 0.03, _h, 0.0, _dp * 0.5, GILT)


## White, and in tune. She plays it once a night: everybody has to clap.
func _bq_piano() -> void:
	var c := Color(0.95, 0.92, 0.88, K.ENAMEL / 255.0)
	var body := [Vector2(0.0, 0.62), Vector2(0.0, 0.10), Vector2(0.12, 0.0), Vector2(0.44, 0.0), Vector2(0.66, 0.12), Vector2(0.84, 0.36), Vector2(1.0, 0.50), Vector2(1.0, 0.62)]
	var pts := []
	for p: Vector2 in body:
		pts.append(Vector2(p.x * _w, p.y * _dp))
	plate(pts, 0.58, 0.86, c)
	plate(pts.map(func(p: Vector2): return Vector2(lerpf(_w * 0.5, p.x, 0.92), lerpf(_dp * 0.32, p.y, 0.92))), 0.86, 0.865, GILT)
	box(0.0, _w, 0.58, 0.68, _dp * 0.62, _dp * 0.80, c)
	for x: float in [0.0, _w - 0.05]:
		soft(x, x + 0.05, 0.66, 0.84, _dp * 0.60, _dp * 0.80, 0.015, c)
	flat(0.05, _w - 0.05, _dp * 0.65, _dp * 0.79, 0.71, SATIN)
	box(0.05, _w - 0.05, 0.68, 0.71, _dp * 0.62, _dp * 0.79, SATIN, FRONT)
	detail(true)
	var n := 42
	for q in n:
		if q % 7 in [1, 2, 4, 5, 6]:
			var x := lerpf(0.05, _w - 0.05, float(q) / n)
			box(x - 0.007, x + 0.007, 0.71, 0.722, _dp * 0.65, _dp * 0.72, BLACK, FRONT | TOP)
	detail(false)
	for p: Vector2 in [Vector2(0.10, 0.70), Vector2(0.90, 0.70), Vector2(0.30, 0.10)]:
		turned(p.x * _w, p.y * _dp, [Vector2(0.03, 0.0), Vector2(0.045, 0.06), Vector2(0.03, 0.10), Vector2(0.055, 0.46), Vector2(0.055, 0.58)], 8, GILT)
	# The lid stands open on its left hinge.
	inside(Transform3D(Basis(Vector3.BACK, 0.62), Vector3(0.0, 0.865, 0.0)), func():
		plate(pts, 0.0, 0.02, c))
	rod(Vector3(_w * 0.62, 0.86, _dp * 0.34), Vector3(_w * 0.55, 1.26, _dp * 0.34), 0.012, GILT, 5)
	soft(_w * 0.28, _w * 0.72, 0.40, 0.48, _dp * 0.86, _dp, 0.02, _t("seat"))
	for x: float in [_w * 0.32, _w * 0.68]:
		for z: float in [_dp * 0.88, _dp * 0.98]:
			rod(Vector3(x, 0.0, z), Vector3(x, 0.42, z), 0.014, GILT, 5)


## Where she sings about lunch.
func _bq_stage() -> void:
	var c := Vector2(_w * 0.5, 0.0)
	var m := 12
	for q in m:
		var a0 := PI * q / m
		var a1 := PI * (q + 1) / m
		var p := Vector2(c.x + cos(a0) * _w * 0.5, sin(a0) * _dp)
		var o := Vector2(c.x + cos(a1) * _w * 0.5, sin(a1) * _dp)
		quad(Vector3(c.x, 0.20, 0.0), Vector3(p.x, 0.20, p.y), Vector3(o.x, 0.20, o.y), Vector3(o.x, 0.20, o.y), Vector3.UP, _t("table"), c, p, o, o)
		var out := Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
		quad(Vector3(p.x, 0.0, p.y), Vector3(o.x, 0.0, o.y), Vector3(o.x, 0.20, o.y), Vector3(p.x, 0.20, p.y), out, GILT if q % 2 else ROYAL, Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))
		_ball(Vector3(p.x, 0.17, p.y) + Vector3(0.0, 0.0, -0.02), 0.028, BULB)
	# Curtain in folds, drawn back.
	for s: float in [-1.0, 1.0]:
		for q in 7:
			# [how far in, how high]: tied at a height you can reach.
			var p := []
			for e: Array in [[0.36, 0.20], [0.26, 1.10], [0.34, 1.60], [0.46, _h - 0.14]]:
				for k in 2:
					p.append(Vector3(c.x + s * _w * (0.495 - float(e[0]) * (q + k) / 7.0), e[1], 0.05 + 0.10 * ((q + k) % 2)))
			for k in 3:
				quad(p[k * 2], p[k * 2 + 1], p[k * 2 + 3], p[k * 2 + 2], Vector3(0.5 * (1.0 if q % 2 else -1.0) * s, 0.0, 0.85), CURTAIN, Vector2(q * 0.17, p[k * 2].y), Vector2(q * 0.17 + 0.17, p[k * 2].y), Vector2(q * 0.17 + 0.17, p[k * 2 + 2].y), Vector2(q * 0.17, p[k * 2 + 2].y))
		soft(c.x + s * _w * 0.365 - _w * 0.135, c.x + s * _w * 0.365 + _w * 0.135, 1.06, 1.14, 0.02, 0.18, 0.03, GILT)
	box(0.02, _w - 0.02, 0.20, _h - 0.10, 0.0, 0.012, DUSK, FRONT)
	for q in 6:
		var x0 := _w * q / 6.0
		soft(x0, x0 + _w / 6.0, _h - 0.34 + 0.05 * (q % 2), _h, 0.0, 0.20, 0.06, CURTAIN)
	print_front(c.x - 0.30, c.x + 0.30, 1.30, 1.90, 0.016, print_of(K.BQ_FACE))
	# The microphone.
	turned(c.x, _dp * 0.50, [Vector2(0.14, 0.20), Vector2(0.13, 0.225), Vector2(0.012, 0.24), Vector2(0.012, 1.46)], 10, GILT)
	soft(c.x - 0.045, c.x + 0.045, 1.44, 1.60, _dp * 0.50 - 0.035, _dp * 0.50 + 0.035, 0.03, St.CHROME)


# ------------------------------------------------------------------ on the walls, and over your head

func _bq_portrait() -> void:
	var w := _w * 0.085
	quarter(w * 0.8, _w - w * 0.8, w * 0.8, _w - w * 0.8, 0.008, K.BQ_PORTRAITS, _opt("which", 0))
	_gold_frame(0.0, _w, 0.0, _w, w, _dp * 0.8)
	crown(Vector3(_w * 0.5, _w - 0.01, _dp * 0.5), _dp * 0.42, _h - _w, 6)


func _bq_glass() -> void:
	print_front(0.03, _w - 0.03, 0.03, _h - 0.03, 0.03, Color(print_of(K.BQ_GLASS)))
	for e: Array in [[0.0, _w, 0.0, 0.05], [0.0, _w, _h - 0.05, _h], [0.0, 0.05, 0.05, _h - 0.05], [_w - 0.05, _w, 0.05, _h - 0.05]]:
		box(e[0], e[1], e[2], e[3], 0.0, _dp, _t("wood"), ALL & ~BACK)


## A mouth in red neon, a crown in yellow.
func _bq_neon() -> void:
	box(0, _w, 0, _h, 0, 0.025, DUSK)
	var red := Color(1.0, 0.22, 0.36, K.AM_LAMP / 255.0)
	var gold := Color(1.0, 0.80, 0.34, K.AM_LAMP / 255.0)
	var c := Vector3(_w * 0.5, _h * 0.30, 0.05)
	var r := _w * 0.42
	var top := []
	var mid := []
	var low := []
	for q in 15:
		var t := -1.0 + q / 7.0
		var full := 1.0 - pow(absf(t), 1.9)
		top.append(c + Vector3(t * r, (0.34 * full - 0.12 * exp(-pow(t / 0.18, 2.0))) * r, 0.0))
		mid.append(c + Vector3(t * r, -0.03 * full * r, 0.0))
		low.append(c + Vector3(t * r, -0.42 * pow(1.0 - pow(absf(t), 2.2), 0.9) * r, 0.0))
	for line_: Array in [top, mid, low]:
		bar(line_, 0.012, red, 5)
	var y := _h * 0.60
	var k := _h * 0.32
	bar([Vector3(c.x - k, y, 0.05), Vector3(c.x - k * 1.15, y + k * 0.8, 0.05), Vector3(c.x - k * 0.5, y + k * 0.42, 0.05), Vector3(c.x, y + k * 1.1, 0.05), Vector3(c.x + k * 0.5, y + k * 0.42, 0.05), Vector3(c.x + k * 1.15, y + k * 0.8, 0.05), Vector3(c.x + k, y, 0.05), Vector3(c.x - k, y, 0.05)], 0.011, gold, 5)


## It answers, always the same.
func _bq_mirror() -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, _h * 0.46, 0.0)), func():
		turned(0.0, 0.0, [Vector2(_w * 0.36, 0.022), Vector2(_w * 0.42, _dp), Vector2(_w * 0.49, _dp * 0.6), Vector2(_w * 0.49, 0.0)], 24, GILT, 1.0, _h * 0.92 / _w)
		turned(0.0, 0.0, [Vector2(_w * 0.37, 0.020), Vector2(0.0, 0.021)], 24, MIRROR, 1.0, _h * 0.92 / _w))
	crown(Vector3(_w * 0.5, _h * 0.90, _dp * 0.5), _dp * 0.5, _h * 0.10, 6)


func _bq_rule() -> void:
	box(0, _w, 0, _h, 0, _dp - 0.003, GILT)
	quarter(0.012, _w - 0.012, 0.012, _h - 0.012, _dp, K.BQ_RULES, _opt("which", 0))


## Her colors, on a pole.
func _bq_banner() -> void:
	rod(Vector3(0.0, _h - 0.03, _dp * 0.5), Vector3(_w, _h - 0.03, _dp * 0.5), 0.016, GILT, 6)
	for x: float in [0.0, _w]:
		_ball(Vector3(x, _h - 0.03, _dp * 0.5), 0.03, GILT)
	var a := 0.05
	var b := _w - 0.05
	var y := _w * 0.34
	front(a, b, y, _h - 0.03, _dp * 0.5, CROWNS)
	quad(Vector3(a, y, _dp * 0.5), Vector3(b, y, _dp * 0.5), Vector3(_w * 0.5, 0.03, _dp * 0.5), Vector3(_w * 0.5, 0.03, _dp * 0.5), Vector3.BACK, CROWNS, Vector2(a, y), Vector2(b, y), Vector2(_w * 0.5, 0.03), Vector2(_w * 0.5, 0.03))
	bar([Vector3(a, _h - 0.03, _dp * 0.5), Vector3(a, y, _dp * 0.5), Vector3(_w * 0.5, 0.03, _dp * 0.5), Vector3(b, y, _dp * 0.5), Vector3(b, _h - 0.03, _dp * 0.5)], 0.010, GILT, 5)
	print_front(_w * 0.5 - _w * 0.30, _w * 0.5 + _w * 0.30, _h * 0.52, _h * 0.52 + _w * 0.60, _dp * 0.5 + 0.004, print_of(K.BQ_FACE))


## She looks down on you from the wall.
func _bq_bust() -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w * 0.5, _h * 0.44, 0.0)), func():
		turned(0.0, 0.0, [Vector2(_w * 0.49, 0.0), Vector2(_w * 0.49, 0.03), Vector2(_w * 0.44, 0.05), Vector2(0.0, 0.04)], 24, GILT))
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, _h * 0.44, 0.0)), func(): _bulb_ring(_w * 0.465, 0.05))
	queen_head(Vector3(_w * 0.5, _h * 0.46, _w * 0.16), _w * 0.245)


func _bulb_ring(r: float, z: float) -> void:
	detail(true)
	var n := maxi(10, int(r * TAU / 0.11))
	for q in n:
		_ball(Vector3(cos(TAU * q / n) * r, sin(TAU * q / n) * r, z), 0.016, BULB)
	detail(false)


## Hangs from the ceiling.
func _bq_chandelier() -> void:
	var x := _w * 0.5
	var z := _dp * 0.5
	turned(x, z, [Vector2(0.07, _h), Vector2(0.06, _h - 0.03), Vector2(0.010, _h - 0.05), Vector2(0.010, _h * 0.72), Vector2(0.05, _h * 0.66), Vector2(0.02, _h * 0.52), Vector2(0.06, _h * 0.36), Vector2(0.0, _h * 0.28)], 9, GILT)
	var lamp := Color(1.0, 0.86, 0.60, K.AM_LAMP / 255.0)
	for ring: Array in [[_w * 0.45, _h * 0.42, 8], [_w * 0.24, _h * 0.64, 5]]:
		var n: int = ring[2]
		for q in n:
			var a := TAU * (q + 0.25 * (n % 2)) / n
			var o := Vector3(cos(a), 0.0, sin(a))
			var c := Vector3(x, 0.0, z)
			var tip: Vector3 = c + o * float(ring[0]) + Vector3.UP * float(ring[1])
			bar([c + Vector3.UP * (float(ring[1]) + 0.04), c + o * float(ring[0]) * 0.6 + Vector3.UP * (float(ring[1]) - 0.10), tip], 0.008, GILT, 4)
			turned(tip.x, tip.z, [Vector2(0.012, tip.y - 0.01), Vector2(0.034, tip.y + 0.01)], 6, GILT)
			turned(tip.x, tip.z, [Vector2(0.012, tip.y), Vector2(0.018, tip.y + 0.05), Vector2(0.0, tip.y + 0.10)], 5, lamp)
			detail(true)
			_ball(tip - Vector3.UP * 0.05, 0.016, _gem(4))
			_ball(tip - Vector3.UP * 0.09, 0.011, _gem(4))
			detail(false)
	_ball(Vector3(x, _h * 0.20, z), 0.045, _gem(0))


# ------------------------------------------------------------------ the kitchen

## Over open fire, on a chain that never stops.
func _bq_broiler() -> void:
	_container("broiler", 0.4, AABB(Vector3(0, 0.80, 0), Vector3(_w, _h - 0.80, _dp)))
	_container("cupboard", 0.6, AABB(Vector3.ZERO, Vector3(_w, 0.78, _dp)))
	_cabinet(0, _w, 0.78, _dp, STEEL, 2)
	var c := Color(0.80, 0.62, 0.30, K.BRUSHED / 255.0)
	box(0, _w, 0.78, _h - 0.34, 0, _dp - 0.26, STEEL)
	soft(0, _w, _h - 0.34, _h, 0, _dp - 0.12, 0.03, c)
	box(0, _w, 0.78, 0.90, 0, _dp, STEEL)
	print_top(0.05, _w - 0.05, _dp - 0.36, _dp - 0.02, 0.905, print_of(K.BQ_GRILL))
	# The mouth of it.
	front(0.06, _w - 0.06, 0.92, _h - 0.36, _dp - 0.258, print_of(K.BQ_GRILL))
	for q in 7:
		var x := _w * (0.10 + 0.8 * q / 6.0)
		var h := 0.10 + 0.05 * (q * 3 % 4)
		quad(Vector3(x - 0.05, 0.91, _dp - 0.245), Vector3(x + 0.05, 0.91, _dp - 0.245), Vector3(x + 0.01, 0.91 + h, _dp - 0.245), Vector3(x - 0.01, 0.91 + h, _dp - 0.245), Vector3.BACK, Color(1.0, 0.62 if q % 2 else 0.42, 0.14, K.AM_LAMP / 255.0), Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
	crown(Vector3(_w * 0.5, _h - 0.01, (_dp - 0.12) * 0.5), 0.11, 0.18, 8)
	turned(_w * 0.14, (_dp - 0.12) * 0.5, [Vector2(0.06, _h - 0.02), Vector2(0.06, _h + 0.16), Vector2(0.09, _h + 0.18), Vector2(0.0, _h + 0.20)], 9, STEEL)
	detail(true)
	for q in 4:
		_ball(Vector3(_w * (0.3 + 0.13 * q), _h - 0.17, _dp - 0.115), 0.022, _gem(q))
	detail(false)


## Bun, patty, lettuce, crown.
func _bq_line() -> void:
	_container("refrigerated drawers", 0.75, AABB(Vector3.ZERO, Vector3(_w, _h, _dp)))
	_container("topping pans", 0.25, AABB(Vector3(0, _h, 0), Vector3(_w, 0.30, _dp * 0.6)))
	_cabinet(0, _w, _h - 0.03, _dp, STEEL, 0, 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STONE)
	var fill := [LETTUCE, TOMATO, CHEESE, K.of(K.BQ_RINGS, WHITE), Color(0.60, 0.70, 0.30, K.PLASTIC / 255.0), SATIN]
	var n := maxi(4, int(_w / 0.28))
	box(0.02, _w - 0.02, _h, _h + 0.07, 0.04, _dp * 0.50, GILT)
	for q in n:
		var a := lerpf(0.04, _w - 0.04, float(q) / n) + 0.012
		var b := lerpf(0.04, _w - 0.04, float(q + 1) / n) - 0.012
		soft(a, b, _h + 0.04, _h + rng.randf_range(0.080, 0.11), 0.06, _dp * 0.50 - 0.02, 0.025, fill[q % fill.size()])
	for q in int((_w - 0.2) / 0.20):
		var x := 0.14 + 0.20 * q
		match (q + rng.randi()) % 3:
			0: _burger(x, _h, _dp * 0.76, 0.06)
			1: turned(x, _dp * 0.76, [Vector2(0.055, _h), Vector2(0.06, _h + 0.02), Vector2(0.0, _h + 0.025)], 9, BUN)
			_: crown(Vector3(x, _h + 0.004, _dp * 0.76), 0.04, 0.06, 6)
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, _h, 0.03), Vector3(x, _h + 0.46, 0.03), 0.014, GILT, 6)
	box(0, _w, _h + 0.44, _h + 0.46, 0.0, 0.26, STEEL)
	print_front(_w * 0.5 - 0.11, _w * 0.5 + 0.11, _h + 0.20, _h + 0.42, 0.035, print_of(K.BQ_POSTER_B))


func _bq_ringfryer() -> void:
	_cabinet(0, _w, _h - 0.10, _dp, STEEL, 2)
	box(0, _w, _h - 0.10, _h, 0, _dp, STEEL, SIDES)
	flat(0, _w, 0.0, _dp, _h - 0.045, Color(0.62, 0.42, 0.14, K.GLASS_TOP / 255.0))
	for e: Array in [[0.0, _w, 0.0, 0.10], [0.0, _w, _dp - 0.10, _dp], [0.0, 0.05, 0.0, _dp], [_w - 0.05, _w, 0.0, _dp], [_w * 0.48, _w * 0.52, 0.0, _dp]]:
		box(e[0], e[1], _h - 0.05, _h, e[2], e[3], STEEL, TOP | SIDES)
	for q in 2:
		var x0 := _w * 0.5 * q + 0.07
		var x1 := _w * 0.5 * (q + 1) - 0.07
		var y := _h - 0.02 if q == 0 else _h + 0.08
		box(x0, x1, y, y + 0.10, 0.14, _dp - 0.16, Color(0.62, 0.60, 0.56, K.MESH / 255.0), SIDES)
		flat(x0, x1, 0.14, _dp - 0.16, y + 0.06, K.of(K.BQ_RINGS, WHITE))
		for k in 5:
			_onion(Vector3(lerpf(x0 + 0.06, x1 - 0.06, rng.randf()), y + 0.06, lerpf(0.22, _dp - 0.24, rng.randf())), 0.055, 0.32, 8)
		rod(Vector3((x0 + x1) * 0.5, y + 0.08, _dp - 0.16), Vector3((x0 + x1) * 0.5, y + 0.14, _dp + 0.04), 0.012, GILT, 6)
	box(0, _w, _h, _h + 0.30, 0.0, 0.03, STEEL)
	detail(true)
	for q in 4:
		_ball(Vector3(_w * (0.2 + 0.2 * q), _h + 0.20, 0.03), 0.02, _gem(q))
	detail(false)


## Somebody has to try it first.
func _bq_tasting() -> void:
	_cabinet(0, _w, _h - 0.03, _dp, _t("wood"), 0, 2)
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STONE)
	flat(_w * 0.30, _w * 0.70, 0.0, _dp, _h + 0.002, KISSES)
	var n := maxi(3, int(_w / 0.42))
	for q in n:
		var x := _w * (q + 0.5) / n
		thing("plate")
		turned(x, _dp * 0.5, [Vector2(0.15, _h), Vector2(0.17, _h + 0.015), Vector2(0.0, _h + 0.012)], 14, SATIN)
		done()
		if q == n / 2:
			_burger(x, _h + 0.014, _dp * 0.5, 0.075)
			continue
		thing("serving_cover")
		turned(x, _dp * 0.5, [Vector2(0.135, _h + 0.015), Vector2(0.13, _h + 0.08), Vector2(0.09, _h + 0.14), Vector2(0.0, _h + 0.165)], 14, St.CHROME)
		_ball(Vector3(x, _h + 0.18, _dp * 0.5), 0.018, GILT)
		done()


# ------------------------------------------------------------------ the crew

func _bq_lockers() -> void:
	var n: int = _opt("doors", 3)
	box(0, _w, 0.08, _h, 0, _dp - 0.02, DUSK)
	box(0.02, _w - 0.02, 0, 0.08, 0.03, _dp - 0.06, BLACK, SIDES)
	for q in n:
		var a := _w * q / n + 0.008
		var b := _w * (q + 1) / n - 0.008
		box(a, b, 0.10, _h - 0.02, _dp - 0.02, _dp, [ROYAL, BLUSH, BORDEAUX][q % 3], ALL & ~BACK)
		detail(true)
		# Everybody has a star on the door. One has a crown.
		var c := Vector3((a + b) * 0.5, _h - 0.42, _dp + 0.003)
		if q == n / 2:
			quarter(a + 0.03, b - 0.03, _h - 0.32 - (b - a - 0.06), _h - 0.32, _dp + 0.003, K.BQ_PORTRAITS, 0)
		else:
			for k in 5:
				var u := TAU * k / 5.0 + PI * 0.5
				var tip := Vector3(cos(u), sin(u), 0.0) * 0.10
				var l := Vector3(cos(u + 0.63), sin(u + 0.63), 0.0) * 0.042
				var r := Vector3(cos(u - 0.63), sin(u - 0.63), 0.0) * 0.042
				quad(c, c + l, c + tip, c + r, Vector3.BACK, GILT, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
		for k in 3:
			box(a + 0.07, b - 0.07, _h - 0.10 - 0.04 * k, _h - 0.085 - 0.04 * k, _dp, _dp + 0.004, DUSK)
		_ball(Vector3(b - 0.05, 1.02, _dp + 0.012), 0.020, GILT)
		detail(false)


func _bq_gowns() -> void:
	for x: float in [0.03, _w - 0.03]:
		rod(Vector3(x, 0.05, _dp * 0.5), Vector3(x, _h, _dp * 0.5), 0.016, GILT, 7)
		rod(Vector3(x, 0.07, 0.04), Vector3(x, 0.07, _dp - 0.04), 0.016, GILT, 7)
		for z: float in [0.04, _dp - 0.04]:
			_ball(Vector3(x, 0.035, z), 0.035, BLACK)
	rod(Vector3(0.0, _h - 0.02, _dp * 0.5), Vector3(_w, _h - 0.02, _dp * 0.5), 0.016, GILT, 7)
	var col := K.of(K.BQ_GOWNS, WHITE)
	var y0 := _h - 1.42
	for z: float in [_dp * 0.18, _dp * 0.82]:
		quad(Vector3(0.08, y0, z), Vector3(_w - 0.08, y0, z), Vector3(_w - 0.08, _h - 0.06, z), Vector3(0.08, _h - 0.06, z), Vector3.BACK * signf(z - _dp * 0.5), col, Vector2(0, 0), Vector2(_w - 0.16, 0), Vector2(_w - 0.16, 1.0), Vector2(0, 1.0))
	for x: float in [0.08, _w - 0.08]:
		side(x, y0, _h - 0.08, _dp * 0.18, _dp * 0.82, BORDEAUX, x > 0.2)
	flat(0.08, _w - 0.08, _dp * 0.18, _dp * 0.82, _h - 0.08, SATIN)


## Wigs: every one of them a bun.
func _bq_wigs() -> void:
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, 0.0, _h, 0.0, _dp, _t("wood"), ALL, true)
	box(0.025, _w - 0.025, 0.0, _h, 0.0, 0.015, DUSK)
	var n := 4
	for q in n + 1:
		var y := 0.06 + (_h - 0.09) * q / n
		box(0.025, _w - 0.025, y, y + 0.025, 0.0, _dp - 0.01, _t("wood"))
		if q == n:
			break
		var m := int((_w - 0.1) / 0.26)
		for k in m:
			if rng.randf() < 0.12:
				continue
			var x := _w * (k + 0.5) / m
			var z := _dp * 0.5
			thing("bun_wig")
			turned(x, z, [Vector2(0.03, y + 0.025), Vector2(0.03, y + 0.07), Vector2(0.055, y + 0.10), Vector2(0.065, y + 0.17), Vector2(0.0, y + 0.22)], 8, BLUSH)
			var c: Color = [LOCKS, Color(0.90, 0.72, 0.36, K.PLASTIC / 255.0), Color(0.16, 0.12, 0.14, K.PLASTIC / 255.0), Color(0.86, 0.36, 0.60, K.PLASTIC / 255.0)][rng.randi() % 4]
			turned(x, z - 0.012, [Vector2(0.076, y + 0.09), Vector2(0.082, y + 0.17), Vector2(0.05, y + 0.225)], 8, c)
			turned(x, z - 0.012, [Vector2(0.050, y + 0.215), Vector2(0.066, y + 0.240), Vector2(0.050, y + 0.285), Vector2(0.0, y + 0.305)], 8, BUN if k % 2 == 0 else c)
			done()


## Heels. None of them is for work.
func _bq_shoes() -> void:
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, _h, 0.0, _dp - 0.04, _t("wood"), ALL, true)
	var n := 4
	for q in n:
		var y := 0.05 + (_h - 0.25) * q / (n - 1.0)
		box(0.03, _w - 0.03, y, y + 0.02, 0.0, _dp - 0.05, _t("wood"))
		var m := int((_w - 0.08) / 0.26)
		for k in m:
			if rng.randf() < 0.1:
				continue
			var c: Color = [ROUGE, GILT, DUSK, BLUSH, ROYAL][rng.randi() % 5]
			for s: float in [-0.055, 0.055]:
				_heel(_w * (k + 0.5) / m + s, y + 0.02, _dp * 0.46, c)


## A shoe with a high heel, pointing at you.
func _heel(x: float, y: float, z: float, c: Color) -> void:
	thing("high_heel")
	var a := [Vector3(0, 0.0, 0.11), Vector3(0, 0.004, 0.045), Vector3(0, 0.075, -0.05), Vector3(0, 0.090, -0.085)]
	var wide := [0.012, 0.034, 0.024, 0.024]
	for q in 3:
		var p: Vector3 = Vector3(x, y, z) + a[q]
		var o: Vector3 = Vector3(x, y, z) + a[q + 1]
		var i := Vector3(wide[q], 0, 0)
		var j := Vector3(wide[q + 1], 0, 0)
		quad(p - i, p + i, o + j, o - j, Vector3(0, 0.8, 0.6), c, Vector2.ZERO, Vector2(0.05, 0), Vector2(0.05, 0.1), Vector2(0, 0.1))
	# The toe cap, the back, the heel.
	turned(x, z + 0.075, [Vector2(0.034, y + 0.002), Vector2(0.030, y + 0.028), Vector2(0.0, y + 0.034)], 7, c, 0.95, 1.2)
	soft(x - 0.026, x + 0.026, y + 0.070, y + 0.135, z - 0.095, z - 0.060, 0.012, c)
	rod(Vector3(x, y + 0.085, z - 0.080), Vector3(x, y, z - 0.075), 0.008, c, 5)
	done()


# ------------------------------------------------------------------ the stock room, the cooler, the office

func _bq_shelf() -> void:
	var goods: String = _opt("goods", "crowns")
	for p in _corners(0.02):
		rod(Vector3(p.x, 0.0, p.y), Vector3(p.x, _h, p.y), 0.013, GILT, 6)
	for q in 4:
		var y := 0.16 + (_h - 0.34) * q / 3.0
		var room := (_h - 0.34) / 3.0 - 0.08 if q < 3 else 0.16
		flat(0, _w, 0, _dp, y, Color(0.62, 0.64, 0.65, K.MESH / 255.0))
		box(0, _w, y - 0.03, y, _dp - 0.008, _dp, GILT, FRONT | BACK)
		match goods:
			"crowns":
				# Paper crowns, flat and folded.
				var x := 0.12
				while x < _w - 0.10:
					if rng.randf() < 0.88:
						var n := rng.randi_range(1, 3) if q < 3 else 1
						for k in n:
							thing("paper_crown")
							crown(Vector3(x, y + 0.05 * k, _dp * 0.5), 0.085, 0.12, 6, [GILT, BLUSH, ROYAL][(q + int(x * 5.0)) % 3], true)
							done()
					x += 0.225
			"rings":
				var n := maxi(2, int((_w - 0.04) / 0.36))
				for k in n:
					var a := lerpf(0.02, _w - 0.02, float(k) / n) + 0.01
					var b := lerpf(0.02, _w - 0.02, float(k + 1) / n) - 0.01
					var h := minf(room, 0.22)
					thing("ring_box")
					box(a, b, y, y + h, 0.04, _dp - 0.04, ROYAL if k % 2 else BLUSH, SIDES)
					flat(a + 0.008, b - 0.008, 0.05, _dp - 0.05, y + h - 0.02, K.of(K.BQ_RINGS, WHITE))
					done()
			"scents":
				var x := 0.12
				while x < _w - 0.08:
					for z: float in [_dp * 0.30, _dp * 0.68]:
						if rng.randf() < 0.85:
							_scent(x, y, z, minf(room, 0.22), (q + int(x * 7.0)) % 4)
					x += 0.19
			_:
				var n := maxi(2, int((_w - 0.04) / 0.34))
				for k in n:
					if rng.randf() < 0.88:
						_patty_box(lerpf(0.02, _w - 0.02, float(k) / n) + 0.01, lerpf(0.02, _w - 0.02, float(k + 1) / n) - 0.01, y, y + minf(room, 0.28), 0.04, _dp - 0.04)


## A round box with a bow.
func _hatbox(x: float, y: float, z: float, r: float, h: float, c: Color) -> void:
	thing("hat_box")
	turned(x, z, [Vector2(r, y), Vector2(r, y + h - 0.05)], 16, c)
	turned(x, z, [Vector2(r * 1.04, y + h - 0.06), Vector2(r * 1.04, y + h - 0.004), Vector2(0.0, y + h)], 16, GILT)
	detail(true)
	for s: float in [-1.0, 1.0]:
		soft(x + minf(s * 0.01, s * 0.09), x + maxf(s * 0.01, s * 0.09), y + h, y + h + 0.03, z - 0.03, z + 0.03, 0.012, ROUGE)
	detail(false)
	done()


func _bq_hatboxes() -> void:
	var y := 0.0
	var n := 4
	for q in n:
		var h := (_h - 0.04) / n
		var r := _w * 0.47 * (1.0 - 0.09 * q)
		_hatbox(_w * 0.5 + rng.randf_range(-0.015, 0.015), y, _dp * 0.5 + rng.randf_range(-0.015, 0.015), r, h, [CROWNS, KISSES, BLUSH, SATIN][(q + rng.randi() % 2) % 4])
		y += h


## She travels light: this one is for gloves.
func _bq_trunk() -> void:
	soft(0, _w, 0.0, _h * 0.62, 0, _dp, 0.02, BORDEAUX)
	soft(0, _w, _h * 0.63, _h, 0, _dp, 0.05, CROWNS)
	for x: float in [_w * 0.16, _w * 0.80]:
		box(x, x + 0.05, 0.0, _h + 0.003, -0.002, _dp + 0.004, Color(0.44, 0.24, 0.14, K.LEATHER / 255.0), FRONT | TOP)
	detail(true)
	for x: float in [0.0, _w]:
		for y: float in [0.02, _h - 0.02]:
			for z: float in [0.02, _dp - 0.02]:
				_ball(Vector3(x, y, z), 0.03, GILT)
	soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h * 0.54, _h * 0.72, _dp, _dp + 0.015, 0.006, GILT)
	print_front(_w * 0.36, _w * 0.36 + 0.13, _h * 0.22, _h * 0.22 + 0.13, _dp + 0.003, print_of(K.BQ_FACE))
	detail(false)


func _bq_pallet() -> void:
	for q in 5:
		var x := (_w - 0.12) * q / 4.0
		box(x, x + 0.12, 0.10, 0.12, 0.0, _dp, GILT)
	for z: float in [0.0, _dp * 0.5 - 0.04, _dp - 0.08]:
		box(0.0, _w, 0.0, 0.10, z, z + 0.08, GILT.darkened(0.12))
	var cols := maxi(2, roundi(_w / 0.42))
	var high := _h - 0.12
	for q in cols:
		for k in 3:
			if k == 2 and q == cols - 1:
				continue
			_patty_box(_w * q / cols + 0.012, _w * (q + 1) / cols - 0.012, 0.12 + high * k / 3.0, 0.12 + high * (k + 1) / 3.0 - 0.004, 0.04, _dp - 0.03)


## Somebody left it open.
func _bq_safe() -> void:
	var z := _dp * 0.62
	for e: Array in [[0.0, _w, 0.0, 0.07], [0.0, _w, _h - 0.07, _h], [0.0, 0.07, 0.07, _h - 0.07], [_w - 0.07, _w, 0.07, _h - 0.07]]:
		box(e[0], e[1], e[2], e[3], 0.0, z, ROYAL)
	box(0.0, _w, 0.0, _h, 0.0, 0.02, ROYAL)
	box(0.07, _w - 0.07, 0.07, _h - 0.07, 0.02, 0.03, BORDEAUX, FRONT)
	for q in 2:
		var y := 0.07 if q == 0 else _h * 0.52
		box(0.07, _w - 0.07, y, y + 0.02, 0.03, z - 0.03, GILT)
		turned(_w * 0.5, z * 0.5, [Vector2(_w * 0.36, y + 0.02), Vector2(_w * 0.22, y + 0.10), Vector2(0.0, y + 0.14)], 10, K.of(K.BQ_JEWELS, WHITE), 1.0, minf(1.0, z * 0.42 / (_w * 0.36)))
		crown(Vector3(_w * (0.36 + 0.26 * q), y + 0.11, z * 0.56), 0.075, 0.12, 7)
	# The door, a third open.
	inside(Transform3D(Basis(Vector3.UP, -0.62), Vector3(0.0, 0.0, z)), func():
		var w := minf(_w, (_dp - z) / sin(0.62) - 0.04)
		soft(0.0, w, 0.01, _h - 0.01, 0.0, 0.06, 0.012, ROYAL)
		_gold_frame(0.03, w - 0.03, 0.05, _h - 0.05, 0.025, 0.07)
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(w * 0.5, _h * 0.5, 0.06)), func(): turned(0.0, 0.0, [Vector2(0.07, 0.0), Vector2(0.06, 0.025), Vector2(0.0, 0.03)], 12, GILT)))


# ------------------------------------------------------------------ the powder room

## The other throne.
func _bq_stall() -> void:
	var c: Color = [ROYAL, SATIN, Color(0.56, 0.07, 0.15, K.ENAMEL / 255.0), DUSK][int(_l.get("theme", 0)) % 4]
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.28, _h - 0.05, 0.0, _dp - 0.03, c)
	for x: float in [0.0, _w - 0.14]:
		box(x, x + 0.14, 0.0, _h, _dp - 0.04, _dp - 0.01, c)
	box(0.145, _w - 0.145, 0.28, _h - 0.05, _dp - 0.035, _dp - 0.015, c)
	box(0.0, _w, _h - 0.03, _h, _dp - 0.05, _dp, GILT)
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5 - 0.21, 0.0, 0.0)), func():
		var w := _w
		var d := _dp
		_w = 0.42
		_dp = 0.68
		_toilet()
		_w = w
		_dp = d)
	var m := _w * 0.5
	soft(m - 0.24, m + 0.24, 0.80, 1.42, 0.0, 0.07, 0.03, _t("seat"))
	for s: float in [-1.0, 1.0]:
		rod(Vector3(m + s * 0.25, 0.0, 0.05), Vector3(m + s * 0.25, 1.46, 0.05), 0.022, GILT, 6)
		_ball(Vector3(m + s * 0.25, 1.49, 0.05), 0.036, GILT)
		bar([Vector3(m + s * 0.25, 0.68, 0.06), Vector3(m + s * 0.27, 0.68, 0.46), Vector3(m + s * 0.27, 0.0, 0.48)], 0.018, GILT, 5)
	crown(Vector3(m, 1.42, 0.10), 0.09, 0.17, 7)
	detail(true)
	soft(_w - 0.25, _w - 0.18, 1.0, 1.05, _dp - 0.015, _dp, 0.008, GILT)
	turned(0.09, 0.62, [Vector2(0.0, 0.60), Vector2(0.055, 0.60), Vector2(0.055, 0.70), Vector2(0.0, 0.70)], 10, WHITE)
	quarter(m - 0.14, m + 0.14, 1.30, 1.58, _dp - 0.012, K.BQ_RULES, 0 if rng.randf() < 0.4 else 3)
	detail(false)


## A basin like a shell, a swan for a tap.
func _bq_washstand() -> void:
	_cabinet(0, _w, _h - 0.05, _dp, _t("main"), 2)
	soft(-0.005, _w + 0.005, _h - 0.05, _h, 0, _dp + 0.005, 0.012, STONE)
	var x := _w * 0.5
	var z := _dp * 0.54
	turned(x, z, [Vector2(0.175, _h), Vector2(0.185, _h + 0.018), Vector2(0.165, _h + 0.020), Vector2(0.10, _h + 0.006), Vector2(0.0, _h + 0.003)], 16, SATIN, 1.0, 0.86)
	detail(true)
	bar([Vector3(x, _h, 0.07), Vector3(x, _h + 0.13, 0.05), Vector3(x, _h + 0.19, 0.09), Vector3(x, _h + 0.17, 0.14), Vector3(x, _h + 0.12, 0.17)], 0.013, GILT, 6)
	for s: float in [-0.10, 0.10]:
		_ball(Vector3(x + s, _h + 0.03, 0.08), 0.024, GILT)
	_scent(_w - 0.11, _h, 0.13, 0.15, 2)
	detail(false)
