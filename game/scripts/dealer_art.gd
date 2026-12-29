class_name DealerArt
extends RefCounted
## What the car dealerships look like: the colors, letters, emblems and mascots of Dealer's 18 chains, all of it modeled, no
## pictures. Drawn by whoever is given as k: DealerMaker inside, DealerExterior outside. x to the right, y up, facing +z.

const K = preload("res://scripts/skins.gd")
const PAINT := K.PAINT / 255.0
const GLOSS := K.ENAMEL / 255.0
const FLESH := Color(0.90, 0.66, 0.52, K.PLASTIC / 255.0)
const SOOT := Color(0.07, 0.07, 0.08, K.PLASTIC / 255.0)
const WHITE := Color(0.95, 0.95, 0.93, K.ENAMEL / 255.0)
const CHROME := Color(0.82, 0.84, 0.87, K.ENAMEL / 255.0)
const GOLD := Color(0.94, 0.72, 0.22, K.ENAMEL / 255.0)
const LEMON_YELLOW := Color(0.97, 0.84, 0.13, K.ENAMEL / 255.0)
const SHARK_GRAY := Color(0.42, 0.50, 0.58, K.ENAMEL / 255.0)
const STONE := Color(0.50, 0.49, 0.47, K.GRANITE / 255.0)
const SICK := Color(0.55, 0.78, 0.22, K.ENAMEL / 255.0)
const FUR := Color(0.80, 0.56, 0.30, K.VELVET / 255.0)
const PLAID := Color(0.84, 0.62, 0.16, K.PLAID / 255.0)

## Of each chain: the portal and the big sign, the letters on it, the band round the roof, the slogans.
const COLORS := [
	[Color(0.06, 0.16, 0.42), Color(0.95, 0.95, 0.95), Color(0.78, 0.80, 0.83), Color(0.62, 0.72, 0.90)],
	[Color(0.93, 0.93, 0.93), Color(0.12, 0.12, 0.13), Color(0.90, 0.68, 0.16), Color(0.90, 0.68, 0.16)],
	[Color(0.16, 0.17, 0.20), Color(0.95, 0.95, 0.95), Color(0.70, 0.10, 0.12), Color(0.60, 0.82, 0.26)],
	[Color(0.08, 0.07, 0.09), Color(0.90, 0.72, 0.30), Color(0.42, 0.10, 0.18), Color(0.80, 0.80, 0.82)],
	[Color(0.10, 0.20, 0.40), Color(0.95, 0.95, 0.95), Color(0.74, 0.12, 0.10), Color(0.95, 0.80, 0.30)],
	[Color(0.80, 0.06, 0.10), Color(0.97, 0.97, 0.97), Color(0.90, 0.90, 0.90), Color(0.98, 0.86, 0.80)],
	[Color(0.10, 0.34, 0.66), Color(0.97, 0.97, 0.97), Color(0.88, 0.89, 0.90), Color(0.98, 0.42, 0.34)],
	[Color(0.74, 0.08, 0.14), Color(0.96, 0.96, 0.96), Color(0.28, 0.28, 0.30), Color(0.88, 0.88, 0.90)],
	[Color(0.10, 0.22, 0.40), Color(0.86, 0.90, 0.94), Color(0.58, 0.52, 0.42), Color(0.62, 0.90, 0.92)],
	[Color(0.62, 0.05, 0.09), Color(0.96, 0.95, 0.92), Color(0.12, 0.12, 0.13), Color(0.98, 0.78, 0.24)],
	[Color(0.10, 0.34, 0.60), Color(0.96, 0.97, 0.98), Color(0.94, 0.94, 0.94), Color(0.96, 0.82, 0.24)],
	[Color(0.12, 0.22, 0.56), Color(0.96, 0.96, 0.96), Color(0.20, 0.42, 0.30), Color(0.98, 0.84, 0.30)],
	[Color(0.14, 0.14, 0.16), Color(0.94, 0.94, 0.95), Color(0.66, 0.10, 0.12), Color(0.96, 0.62, 0.20)],
	[Color(0.12, 0.10, 0.10), Color(0.94, 0.76, 0.34), Color(0.36, 0.28, 0.20), Color(0.94, 0.90, 0.80)],
	[Color(0.96, 0.80, 0.12), Color(0.10, 0.36, 0.16), Color(0.18, 0.52, 0.22), Color(0.12, 0.36, 0.16)],
	[Color(0.84, 0.16, 0.10), Color(0.99, 0.88, 0.22), Color(0.98, 0.86, 0.20), Color(0.98, 0.97, 0.92)],
	[Color(0.08, 0.34, 0.46), Color(0.97, 0.97, 0.95), Color(0.24, 0.30, 0.36), Color(0.60, 0.90, 0.50)],
	[Color(0.10, 0.26, 0.54), Color(0.99, 0.86, 0.12), Color(0.98, 0.80, 0.08), Color(0.98, 0.98, 0.96)]]

## Letters SchoolMaker doesn't have, drawn like its GLYPHS.
const MORE := {
	"%": [[0, 0, 1, 1], [0.05, 0.75, 0.3, 0.75], [0.05, 0.95, 0.3, 0.95], [0.7, 0.05, 0.95, 0.05], [0.7, 0.25, 0.95, 0.25]],
	"$": [[0, 0.24, 0.24, 0.1, 0.76, 0.1, 1, 0.26, 1, 0.4, 0.76, 0.5, 0.24, 0.5, 0, 0.62, 0, 0.76, 0.24, 0.9, 0.76, 0.9, 1, 0.78], [0.5, 0, 0.5, 1]],
	"?": [[0, 0.8, 0.24, 1, 0.76, 1, 1, 0.8, 1, 0.64, 0.5, 0.42, 0.5, 0.28], [0.4, 0.04, 0.6, 0.04]],
	"!": [[0.5, 1, 0.5, 0.3], [0.4, 0.04, 0.6, 0.04]], ",": [[0.5, 0.12, 0.36, -0.12]], "*": [[0.5, 0.95, 0.5, 0.45], [0.2, 0.85, 0.8, 0.55], [0.8, 0.85, 0.2, 0.55]],
	":": [[0.4, 0.2, 0.6, 0.2], [0.4, 0.75, 0.6, 0.75]], "+": [[0.5, 0.2, 0.5, 0.8], [0.15, 0.5, 0.85, 0.5]]}
const PRICES := ["$49,999|OR BOTH|KIDNEYS", "ONLY $899|PER WEEK|FOREVER", "$0 DOWN|$0 VALUE", "MSRP|HA HA HA", "WAS $9,000|NOW $42,000", "FREE|WITH FEES|OF $38,000", "ONE OWNER|HE MISSES IT",
	"AS IS|WHERE IS|IF IT IS", "LOW MILES|HIGH HOPES", "$1|PER BOLT"]
const SLIM := ["I", "!", "'", ",", ".", ":", "1"]


static func first(brand: int, skin := K.PAINT) -> Color:
	return Color(COLORS[brand][0], skin / 255.0)


## The letters on first().
static func ink(brand: int, skin := K.ENAMEL) -> Color:
	return Color(COLORS[brand][1], skin / 255.0)


static func band(brand: int, skin := K.STEEL) -> Color:
	return Color(COLORS[brand][2], skin / 255.0)


## The letters of slogans on first().
static func extra(brand: int, skin := K.ENAMEL) -> Color:
	return Color(COLORS[brand][3], skin / 255.0)


# ------------------------------------------------------------------ letters

static func _glyph(c: String) -> Array:
	return SchoolMaker.GLYPHS[c] if SchoolMaker.GLYPHS.has(c) else MORE.get(c, [])


static func _step(c: String) -> float:
	return 0.44 if c == " " else 0.62 if c in SLIM else 0.96


## How wide a word is for each meter of its height.
static func width_of(text: String) -> float:
	var out := -0.30
	for c in text:
		out += _step(c)
	return maxf(out, 0.1)


## A word h high from y up, its middle at x, its face at z, `deep` thick. No wider than `most`: rather lower than squeezed. Returns its width.
static func word(k: GunPawnMaker, text: String, x: float, y: float, h: float, z: float, col: Color, most := INF, deep := 0.0) -> float:
	var full := width_of(text) * h
	if full > most:
		var s := most / full
		y += h * (1.0 - s) * 0.5
		h *= s
		full = most
	var from := x - full * 0.5
	var thick := h * 0.185
	for c in text:
		var in_ := (0.66 - _step(c) + 0.30) * 0.5 * h if c != " " else 0.0
		for line: Array in _glyph(c):
			for q in range(0, line.size() - 2, 2):
				_stroke(k, Vector2(from - in_ + float(line[q]) * 0.66 * h, y + thick * 0.5 + float(line[q + 1]) * (h - thick)),
					Vector2(from - in_ + float(line[q + 2]) * 0.66 * h, y + thick * 0.5 + float(line[q + 3]) * (h - thick)), thick, z, deep, col)
		from += _step(c) * h
	return full


static func _stroke(k: GunPawnMaker, a: Vector2, b: Vector2, thick: float, z: float, deep: float, col: Color) -> void:
	var e := (b - a).normalized() * thick * 0.5
	var n := Vector2(-e.y, e.x)
	var p := [a - e - n, b + e - n, b + e + n, a - e + n]
	k.quad(Vector3(p[0].x, p[0].y, z), Vector3(p[1].x, p[1].y, z), Vector3(p[2].x, p[2].y, z), Vector3(p[3].x, p[3].y, z), Vector3.BACK, col, p[0], p[1], p[2], p[3])
	if deep > 0.0:
		var side := col.darkened(0.3)
		for q in 4:
			var o: Vector2 = p[q]
			var i: Vector2 = p[(q + 1) % 4]
			k.quad(Vector3(o.x, o.y, z - deep), Vector3(i.x, i.y, z - deep), Vector3(i.x, i.y, z), Vector3(o.x, o.y, z), Vector3(i.y - o.y, o.x - i.x, 0).normalized(), side,
				Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)


## Several lines ("|" between them) in a rectangle, each as large as it can be, but none much larger than the others.
static func lines(k: GunPawnMaker, text: String, x: float, y0: float, y1: float, z: float, col: Color, most: float, deep := 0.0) -> void:
	var list := text.split("|")
	var each := (y1 - y0) / list.size()
	var h := each * 0.74
	var least := INF
	for l in list:
		least = minf(least, minf(h, most / width_of(l)))
	for n in list.size():
		var mine := minf(minf(h, most / width_of(list[n])), least * 1.7)
		word(k, list[n], x, y1 - each * (n + 0.5) - mine * 0.5, mine, z, col, most, deep)


# ------------------------------------------------------------------ flat shapes

## A plate of any outline (counterclockwise or not), its face at z and `deep` thick.
static func plate(k: GunPawnMaker, pts: PackedVector2Array, z: float, deep: float, col: Color) -> void:
	var area := 0.0
	for q in pts.size():
		area += pts[q].cross(pts[(q + 1) % pts.size()])
	var tri := Geometry2D.triangulate_polygon(pts)
	for q in range(0, tri.size(), 3):
		var a := pts[tri[q]]
		var b := pts[tri[q + 1]]
		var c := pts[tri[q + 2]]
		k.quad(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), Vector3(c.x, c.y, z), Vector3.BACK, col, a, b, c, c)
	if deep <= 0.0:
		return
	for q in pts.size():
		var a := pts[q]
		var b := pts[(q + 1) % pts.size()]
		var n := Vector2(b.y - a.y, a.x - b.x).normalized() * signf(area)
		k.quad(Vector3(a.x, a.y, z - deep), Vector3(b.x, b.y, z - deep), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z), Vector3(n.x, n.y, 0), col.darkened(0.2),
			Vector2.ZERO, Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), deep), Vector2(0, deep))


static func oval(x: float, y: float, rx: float, ry: float, sides := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in sides:
		var a := TAU * q / sides
		out.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	return out


static func _at(list: Array, x: float, y: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in range(0, list.size(), 2):
		out.append(Vector2(x + float(list[q]) * r, y + float(list[q + 1]) * r))
	return out


static func _stripe(k: GunPawnMaker, a: Vector2, b: Vector2, thick: float, z: float, deep: float, col: Color) -> void:
	_stroke(k, a, b, thick, z, deep, col)


# ------------------------------------------------------------------ emblems

## The badge of a chain on a wall or a sign: r from its middle to its edge at most, about `deep` thick, its back at z.
static func emblem(k: GunPawnMaker, brand: int, x: float, y: float, r: float, z: float, deep := 0.08) -> void:
	var d := z + deep
	var e := maxf(deep * 0.35, 0.012)              # what stands out
	match brand:
		Dealer.FJORD:
			plate(k, oval(x, y, r, r * 0.62), d, deep, CHROME)
			plate(k, oval(x, y, r * 0.94, r * 0.56), d + e, e, first(brand, K.ENAMEL))
			# Mountains, and the water between them.
			plate(k, _at([-0.78, -0.12, -0.44, 0.40, -0.12, -0.12], x, y, r), d + e * 1.5, 0.0, Color(0.55, 0.62, 0.72, PAINT))
			plate(k, _at([0.14, -0.12, 0.42, 0.36, 0.76, -0.12], x, y, r), d + e * 1.5, 0.0, Color(0.55, 0.62, 0.72, PAINT))
			plate(k, _at([-0.53, 0.20, -0.44, 0.40, -0.35, 0.20], x, y, r), d + e * 1.7, 0.0, WHITE)
			plate(k, _at([0.33, 0.18, 0.42, 0.36, 0.53, 0.18], x, y, r), d + e * 1.7, 0.0, WHITE)
			word(k, "FJORD", x, y - r * 0.44, r * 0.30, d + e * 2.0, WHITE, r * 1.25)
		Dealer.CHEVROLAME:
			# The bow tie has come undone: one half hangs down, taped on.
			plate(k, _at([-1.0, -0.26, -0.80, 0.30, -0.30, 0.30, -0.24, 0.44, 0.06, 0.44, 0.02, -0.40, -0.28, -0.40, -0.34, -0.26], x, y, r), d, deep, GOLD)
			k.inside(Transform3D(Basis(Vector3.BACK, -0.30), Vector3(x + r * 0.10, y - r * 0.06, 0.0)), func():
				plate(k, _at([0.0, -0.40, 0.04, 0.44, 0.24, 0.44, 0.32, 0.28, 0.96, 0.28, 0.80, -0.26, 0.30, -0.26, 0.26, -0.40], 0.0, 0.0, r), d, deep, GOLD))
			for q in 2:
				k.inside(Transform3D(Basis(Vector3.BACK, 0.5 if q == 0 else -0.35), Vector3(x + r * 0.06, y + r * (0.18 if q == 0 else -0.20), 0.0)), func():
					plate(k, _at([-0.26, -0.07, 0.26, -0.07, 0.26, 0.07, -0.26, 0.07], 0.0, 0.0, r), d + e * (1 + q * 0.4), e, Color(0.86, 0.74, 0.58, PAINT)))
		Dealer.PUICK:
			k.hoop(Vector3(x, y, z + deep * 0.5), r * 0.94, maxf(deep * 0.5, r * 0.05), CHROME, 24, 5)
			for q in 3:
				var c: Color = [Color(0.70, 0.10, 0.12, GLOSS), CHROME, Color(0.14, 0.26, 0.58, GLOSS)][q]
				var o: float = (q - 1) * 0.40
				plate(k, _at([o - 0.24, 0.42 - o * 0.4, o + 0.18, 0.50 - o * 0.4, o + 0.16, -0.10 - o * 0.4, o - 0.05, -0.50 - o * 0.4, o - 0.22, -0.16 - o * 0.4], x, y, r), d + e * q * 0.4, deep, c)
			# What they had for lunch.
			plate(k, _at([-0.62, 0.34, 0.50, 0.30, 0.56, 0.06, 0.44, -0.10, 0.36, 0.04, 0.22, -0.02, 0.16, -0.62, 0.04, -0.70, -0.04, -0.10, -0.18, 0.06, -0.26, -0.30, -0.36, -0.36, -0.44, 0.04, -0.58, 0.08], x, y, r), d + e * 2.4, e, SICK)
			k._eyes(Vector3(x, y + r * 0.22, d + e * 2.6), r * 0.17, r * 0.10)
		Dealer.CADAVERLAC:
			# A coat of arms for whoever has none left.
			plate(k, _at([-0.40, 0.98, 0.40, 0.98, 0.68, 0.42, 0.36, -0.98, -0.36, -0.98, -0.68, 0.42], x, y, r), d, deep, GOLD)
			plate(k, _at([-0.33, 0.88, 0.33, 0.88, 0.57, 0.40, 0.29, -0.88, -0.29, -0.88, -0.57, 0.40], x, y, r), d + e, e, SOOT)
			for q in 3:
				var o := 0.56 - q * 0.44
				plate(k, _at([-0.40 + q * 0.06, o, 0.0, o, 0.0, o - 0.30, -0.36 + q * 0.06, o - 0.30], x, y, r), d + e * 1.4, 0.0, [Color(0.60, 0.10, 0.14, GLOSS), CHROME, Color(0.14, 0.20, 0.44, GLOSS)][q])
				plate(k, _at([0.0, o, 0.40 - q * 0.06, o, 0.36 - q * 0.06, o - 0.30, 0.0, o - 0.30], x, y, r), d + e * 1.4, 0.0, [CHROME, GOLD, Color(0.60, 0.10, 0.14, GLOSS)][q])
			_stripe(k, Vector2(x, y + r * 0.64), Vector2(x, y - r * 0.70), r * 0.09, d + e * 2.0, e, GOLD)
			_stripe(k, Vector2(x - r * 0.26, y + r * 0.34), Vector2(x + r * 0.26, y + r * 0.34), r * 0.09, d + e * 2.0, e, GOLD)
		Dealer.CRISISLER:
			plate(k, oval(x, y, r * 0.96, r * 0.96, 5), d, deep, CHROME)
			plate(k, oval(x, y, r * 0.86, r * 0.86, 5), d + e, e, first(brand, K.ENAMEL))
			# Shares since last week.
			var way := [[-0.62, 0.34], [-0.34, 0.44], [-0.20, 0.08], [0.02, 0.24], [0.26, -0.36], [0.40, -0.24], [0.54, -0.56]]
			for q in way.size() - 1:
				_stripe(k, Vector2(x + way[q][0] * r, y + way[q][1] * r), Vector2(x + way[q + 1][0] * r, y + way[q + 1][1] * r), r * 0.11, d + e * 2.0, e, Color(0.92, 0.18, 0.12, GLOSS))
			plate(k, _at([0.34, -0.50, 0.72, -0.40, 0.64, -0.78], x, y, r), d + e * 2.0, e, Color(0.92, 0.18, 0.12, GLOSS))
		Dealer.TOYOYO:
			plate(k, oval(x, y - r * 0.12, r * 0.84, r * 0.84), d, deep, Color(0.80, 0.06, 0.10, GLOSS))
			plate(k, oval(x, y - r * 0.12, r * 0.70, r * 0.70), d + e, e, WHITE)
			plate(k, oval(x, y - r * 0.12, r * 0.58, r * 0.58), d + e * 2.0, e, Color(0.80, 0.06, 0.10, GLOSS))
			k.hoop(Vector3(x, y - r * 0.12, d + e * 2.4), r * 0.36, r * 0.045, WHITE, 18, 4)
			k.hoop(Vector3(x, y + r * 0.06, d + e * 2.4), r * 0.18, r * 0.045, WHITE, 14, 4)
			_stripe(k, Vector2(x + r * 0.62, y + r * 0.30), Vector2(x + r * 0.62, y + r * 0.98), r * 0.05, d, deep * 0.5, WHITE)
			k.hoop(Vector3(x + r * 0.62, y + r * 1.02, z + deep * 0.5), r * 0.10, r * 0.03, WHITE, 10, 4)
		Dealer.HONDONT:
			plate(k, _at([-0.62, 0.60, 0.62, 0.60, 0.46, -0.60, -0.46, -0.60], x, y, r), d, deep, CHROME)
			plate(k, _at([-0.53, 0.52, 0.53, 0.52, 0.39, -0.52, -0.39, -0.52], x, y, r), d + e, e, first(brand, K.ENAMEL))
			for s: float in [-1.0, 1.0]:
				_stripe(k, Vector2(x + s * r * 0.30, y + r * 0.36), Vector2(x + s * r * 0.22, y - r * 0.34), r * 0.14, d + e * 2.0, e, WHITE)
			_stripe(k, Vector2(x - r * 0.24, y), Vector2(x + r * 0.24, y), r * 0.12, d + e * 2.0, e, WHITE)
			k.hoop(Vector3(x, y, d + e * 2.0), r * 0.90, r * 0.085, Color(0.88, 0.10, 0.08, GLOSS), 24, 5)
			_stripe(k, Vector2(x - r * 0.60, y + r * 0.60), Vector2(x + r * 0.60, y - r * 0.60), r * 0.15, d + e * 3.4, e, Color(0.88, 0.10, 0.08, GLOSS))
		Dealer.MISSAN:
			# A piece of the ring is.
			for q in 24:
				if q in [3, 4, 5, 6]:
					continue
				var a := TAU * q / 24.0
				var b := TAU * (q + 1) / 24.0
				_stripe(k, Vector2(x + cos(a) * r * 0.86, y + sin(a) * r * 0.86), Vector2(x + cos(b) * r * 0.86, y + sin(b) * r * 0.86), r * 0.17, d, deep, CHROME)
			plate(k, _at([-1.0, -0.20, 1.0, -0.20, 1.0, 0.20, -1.0, 0.20], x, y, r), d + e, deep, first(brand, K.ENAMEL))
			word(k, "MIS  AN", x, y - r * 0.12, r * 0.24, d + e * 1.8, WHITE, r * 1.7)
			k.inside(Transform3D(Basis(Vector3.BACK, -0.5), Vector3(x + r * 0.22, y - r * 0.56, 0.0)), func(): word(k, "S", 0.0, -r * 0.12, r * 0.24, d, WHITE, INF, e))
		Dealer.HYUNDIE:
			plate(k, oval(x, y, r, r * 0.64), d, deep, CHROME)
			plate(k, oval(x, y, r * 0.90, r * 0.55), d + e, e, first(brand, K.ENAMEL))
			# The two who used to shake hands. One let go.
			for s: float in [-1.0, 1.0]:
				_stripe(k, Vector2(x + s * r * 0.40 - r * 0.10, y - r * 0.36), Vector2(x + s * r * 0.34 + r * 0.10, y + r * 0.36), r * 0.13, d + e * 2.0, e, WHITE)
				for t: float in [-1.0, 1.0]:
					_stripe(k, Vector2(x + s * r * 0.40 + r * 0.08 - r * 0.07, y + r * 0.30 - t * r * 0.07), Vector2(x + s * r * 0.40 + r * 0.08 + r * 0.07, y + r * 0.30 + t * r * 0.07), r * 0.04, d + e * 2.4, 0.0, Color(0.80, 0.10, 0.10, GLOSS))
			_stripe(k, Vector2(x - r * 0.38, y - r * 0.02), Vector2(x - r * 0.08, y + r * 0.10), r * 0.11, d + e * 2.0, e, WHITE)
			_stripe(k, Vector2(x + r * 0.38, y + r * 0.02), Vector2(x + r * 0.16, y - r * 0.20), r * 0.11, d + e * 2.0, e, WHITE)
		Dealer.KILLA:
			plate(k, oval(x, y, r, r * 0.60), d, deep, SOOT)
			plate(k, oval(x, y, r * 0.92, r * 0.52), d + e, e, first(brand, K.ENAMEL))
			word(k, "KILLA", x, y - r * 0.21, r * 0.42, d + e * 2.0, WHITE, r * 1.4)
			for q in 4:
				var o: float = [-0.52, -0.16, 0.22, 0.56][q]
				var l: float = [0.30, 0.52, 0.22, 0.40][q]
				var top := y - r * 0.52 * sqrt(1.0 - o * o / 0.85)
				k.limb(Vector3(x + o * r, top + r * 0.05, d + e), Vector3(x + o * r, top - r * l, d + e), r * 0.045, r * 0.075, Color(0.72, 0.03, 0.05, GLOSS), 7)
		Dealer.VOLKSWRECK:
			# Something ran into it from the right.
			for q in 24:
				var a := TAU * q / 24.0
				var b := TAU * (q + 1) / 24.0
				var f := func(t: float) -> Vector2: return Vector2(x + cos(t) * r * 0.88 * (1.0 - 0.34 * maxf(0.0, cos(t - 0.3) - 0.72) / 0.28), y + sin(t) * r * 0.88)
				_stripe(k, f.call(a), f.call(b), r * 0.12, d, deep, WHITE)
			plate(k, oval(x - r * 0.06, y, r * 0.74, r * 0.80), d - e, deep * 0.5, first(brand, K.ENAMEL))
			for s: Array in [[-0.34, 0.66, -0.06, 0.12], [-0.06, 0.12, 0.22, 0.62]]:
				_stripe(k, Vector2(x + s[0] * r, y + s[1] * r), Vector2(x + s[2] * r, y + s[3] * r), r * 0.12, d + e, e, WHITE)
			k.inside(Transform3D(Basis(Vector3.BACK, -0.32), Vector3(x + r * 0.04, y - r * 0.38, 0.0)), func():
				for s: Array in [[-0.56, 0.32, -0.28, -0.32], [-0.28, -0.32, 0.0, 0.22], [0.0, 0.22, 0.28, -0.32], [0.28, -0.32, 0.50, 0.22]]:
					_stripe(k, Vector2(s[0], s[1]) * r, Vector2(s[2], s[3]) * r, r * 0.12, d + e * 1.6, e, WHITE))
		Dealer.SUBARUDE:
			plate(k, oval(x, y, r, r * 0.66), d, deep, CHROME)
			plate(k, oval(x, y, r * 0.92, r * 0.58), d + e, e, first(brand, K.ENAMEL))
			# Two stars for eyes, and what it thinks of you.
			k.star(Vector3(x - r * 0.36, y + r * 0.20, d + e), r * 0.22, e * 2.0, WHITE)
			k.star(Vector3(x + r * 0.36, y + r * 0.20, d + e), r * 0.22, e * 2.0, WHITE)
			plate(k, _at([-0.44, -0.04, 0.44, -0.04, 0.34, -0.22, -0.34, -0.22], x, y, r), d + e * 1.6, 0.0, SOOT)
			plate(k, _at([-0.16, -0.10, 0.20, -0.10, 0.24, -0.52, 0.12, -0.68, -0.06, -0.68, -0.14, -0.52], x, y, r), d + e * 3.0, e * 1.5, Color(0.92, 0.34, 0.40, GLOSS))
			_stripe(k, Vector2(x + r * 0.03, y - r * 0.16), Vector2(x + r * 0.05, y - r * 0.50), r * 0.03, d + e * 3.4, 0.0, Color(0.66, 0.16, 0.24, GLOSS))
		Dealer.MAZDUMB:
			k.hoop(Vector3(x, y - r * 0.20, z + deep * 0.5), r * 0.72, maxf(deep * 0.5, r * 0.06), CHROME, 24, 5)
			for s: Array in [[-0.66, 0.02, -0.24, -0.02], [-0.24, -0.02, 0.0, -0.44], [0.0, -0.44, 0.24, -0.02], [0.24, -0.02, 0.66, 0.02]]:
				_stripe(k, Vector2(x + s[0] * r, y + s[1] * r), Vector2(x + s[2] * r, y + s[3] * r), r * 0.13, d, deep, CHROME)
			# The best of his class.
			plate(k, _at([-0.32, 0.38, 0.32, 0.38, 0.04, 1.10, -0.04, 1.10], x, y, r), d + e, deep, WHITE)
			word(k, "D", x, y + r * 0.48, r * 0.26, d + e * 1.5, Color(0.80, 0.10, 0.10, GLOSS))
		Dealer.SNOBWORTH:
			plate(k, _at([-0.74, -0.44, 0.74, -0.44, 0.92, 0.42, 0.44, 0.06, 0.0, 0.66, -0.44, 0.06, -0.92, 0.42], x, y, r), d, deep, GOLD)
			plate(k, _at([-0.76, -0.70, 0.76, -0.70, 0.76, -0.50, -0.76, -0.50], x, y, r), d + e, deep, GOLD)
			for e2: Array in [[-0.92, 0.46], [0.0, 0.72], [0.92, 0.46]]:
				k.orb(Vector3(x + e2[0] * r, y + e2[1] * r, z + deep * 0.6), Vector3(0.11, 0.11, 0.08) * r, Color(0.74, 0.08, 0.14, GLOSS), 9, 6)
			k.hoop(Vector3(x + r * 0.24, y - r * 0.14, d + e), r * 0.20, r * 0.035, SOOT, 16, 4)
			word(k, "$", x - r * 0.26, y - r * 0.32, r * 0.36, d + e, SOOT)
		Dealer.LEMON:
			k.inside(Transform3D(Basis(Vector3.BACK, 0.45), Vector3(x, y, z + deep * 0.5)), func(): _lemon(k, r * 0.78, deep / maxf(r, 0.05)))
		Dealer.CARL:
			k.inside(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, minf(1.0, deep * 3.0 / r))), Vector3(x, y - r * 0.30, z + deep * 0.4)), func(): _carl_head(k, r * 0.62))
		Dealer.SHARK:
			plate(k, oval(x, y, r * 0.96, r * 0.96), d, deep, Color(0.55, 0.80, 0.88, GLOSS))
			plate(k, _at([-0.30, -0.24, 0.44, -0.24, 0.34, 0.20, 0.42, 0.66, 0.02, 0.44, -0.20, 0.10], x, y, r), d + e * 1.5, e, SHARK_GRAY)
			for q in 6:
				var a := -0.92 + q * 0.307
				plate(k, _at([a, -0.52, a + 0.307, -0.52, a + 0.307, -0.26, a + 0.15, -0.14, a, -0.26], x, y, r), d + e * 2.0, 0.0, Color(0.10, 0.34, 0.50, GLOSS))
			word(k, "$", x + r * 0.16, y - r * 0.10, r * 0.38, d + e * 2.2, Color(0.60, 0.90, 0.40, GLOSS))
		_:
			# A price tag that has seen things.
			k.inside(Transform3D(Basis(Vector3.BACK, 0.22), Vector3(x, y, 0.0)), func():
				plate(k, _at([-0.92, 0.0, -0.52, 0.52, 0.92, 0.52, 0.84, 0.10, 0.94, -0.06, 0.88, -0.52, -0.52, -0.52], 0.0, 0.0, r), d, deep, Color(0.98, 0.80, 0.08, GLOSS))
				k.hoop(Vector3(-r * 0.60, 0.0, d), r * 0.11, r * 0.035, SOOT, 12, 4)
				word(k, "CAR", r * 0.18, r * 0.04, r * 0.34, d + e, first(brand, K.ENAMEL))
				word(k, "MESS", r * 0.18, -r * 0.42, r * 0.34, d + e, first(brand, K.ENAMEL), r * 1.2))


## A lemon lying along x, r from its middle to its tips.
static func _lemon(k: GunPawnMaker, r: float, flat := 1.0) -> void:
	k.inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5) * Basis.IDENTITY.scaled(Vector3(1.0, 1.0, clampf(flat * 1.4, 0.10, 1.0))), Vector3.ZERO), func():
		k.turned(0.0, 0.0, [Vector2(0.0, -r), Vector2(r * 0.13, -r * 0.96), Vector2(r * 0.17, -r * 0.84), Vector2(r * 0.42, -r * 0.66), Vector2(r * 0.62, -r * 0.32), Vector2(r * 0.67, 0.0), Vector2(r * 0.62, r * 0.32),
			Vector2(r * 0.42, r * 0.66), Vector2(r * 0.15, r * 0.84), Vector2(r * 0.09, r * 0.98), Vector2(0.0, r * 1.02)], 14, LEMON_YELLOW)
		k.rod(Vector3(0, r * 0.98, 0), Vector3(r * 0.03, r * 1.16, 0), r * 0.05, Color(0.34, 0.24, 0.12, PAINT), 6))
	# A leaf.
	k.inside(Transform3D(Basis(Vector3.BACK, 2.3), Vector3(r * 1.08, 0, 0)), func():
		plate(k, _at([0.0, 0.0, 0.16, 0.13, 0.42, 0.14, 0.66, 0.0, 0.42, -0.12, 0.16, -0.10], 0.0, 0.0, r), 0.012 * r, 0.024 * r, Color(0.22, 0.56, 0.20, GLOSS)))


# ------------------------------------------------------------------ whoever stands on the roof

## The thing each chain puts on a pedestal (or on its roof), h high, on the floor at (x, z).
static func mascot(k: GunPawnMaker, brand: int, x: float, z: float, h: float) -> void:
	k.inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * h), Vector3(x, 0, z)), func(): _figure(k, brand))


## All of these are 1 high and stand at the origin.
static func _figure(k: GunPawnMaker, brand: int) -> void:
	match brand:
		Dealer.FJORD: _viking(k)
		Dealer.CHEVROLAME: _rock(k)
		Dealer.PUICK: _sick_face(k)
		Dealer.CADAVERLAC: _coffin(k)
		Dealer.CRISISLER: _ram(k)
		Dealer.TOYOYO: _yoyo(k)
		Dealer.HONDONT: _hand(k)
		Dealer.MISSAN: _nothing(k)
		Dealer.HYUNDIE: _grave(k)
		Dealer.KILLA: _hamster(k)
		Dealer.VOLKSWRECK: _wrecking_ball(k)
		Dealer.SUBARUDE: _rude_face(k)
		Dealer.MAZDUMB: _dunce(k)
		Dealer.SNOBWORTH: _snob(k)
		Dealer.LEMON: _lemon_man(k)
		Dealer.CARL: _carl(k)
		Dealer.SHARK: _shark(k)
		_: _cube_of_cars(k)


static func _legs(k: GunPawnMaker, col: Color, shoe: Color, top := 0.30, apart := 0.07, r := 0.055) -> void:
	for s: float in [-1.0, 1.0]:
		k.limb(Vector3(s * apart, 0.06, 0), Vector3(s * apart * 0.9, top, 0), r * 0.8, r, col, 8)
		k.orb(Vector3(s * apart * 1.1, 0.03, 0.035), Vector3(r * 0.85, 0.035, 0.085), shoe, 9, 5)


static func _carl_head(k: GunPawnMaker, r: float) -> void:
	k.orb(Vector3(0, r * 0.55, 0), Vector3(r * 0.72, r * 0.88, r * 0.70), FLESH, 14, 9)
	# Slicked back.
	k.dome(Vector3(0, r * 0.62, -r * 0.06), r * 0.84, 0.36, Color(0.16, 0.10, 0.07, GLOSS), 14, 0.94)
	k._eyes(Vector3(0, r * 0.74, r * 0.52), r * 0.27, r * 0.17)
	for s: float in [-1.0, 1.0]:
		k.limb(Vector3(s * r * 0.12, r * 0.96, r * 0.62), Vector3(s * r * 0.44, r * (1.10 if s > 0.0 else 0.94), r * 0.52), r * 0.05, r * 0.04, SOOT, 6)
		k.orb(Vector3(s * r * 0.72, r * 0.56, 0), Vector3(r * 0.10, r * 0.18, r * 0.10), FLESH, 7, 5)
		k.limb(Vector3(s * r * 0.03, r * 0.38, r * 0.72), Vector3(s * r * 0.38, r * 0.32, r * 0.60), r * 0.07, r * 0.03, SOOT, 6)
	k.orb(Vector3(0, r * 0.54, r * 0.72), Vector3(r * 0.13, r * 0.15, r * 0.16), FLESH.darkened(0.08), 8, 5)
	# The smile, with a tooth of gold.
	k.soft(-r * 0.36, r * 0.36, r * 0.06, r * 0.27, r * 0.40, r * 0.65, r * 0.05, SOOT)
	for q in 6:
		k.box(r * (-0.32 + q * 0.108), r * (-0.225 + q * 0.108), r * 0.10, r * 0.24, r * 0.62, r * 0.675, GOLD if q == 4 else WHITE)


static func _carl(k: GunPawnMaker) -> void:
	_legs(k, Color(0.90, 0.88, 0.80, K.CLOTH / 255.0), WHITE, 0.40, 0.075, 0.06)
	k.turned(0.0, 0.0, [Vector2(0.15, 0.36), Vector2(0.18, 0.42), Vector2(0.175, 0.56), Vector2(0.15, 0.68), Vector2(0.06, 0.72)], 14, PLAID, 1.0, 0.72)
	# A shirt with a wide collar, and a tie that is wider.
	plate(k, PackedVector2Array([Vector2(-0.07, 0.70), Vector2(0.07, 0.70), Vector2(0.0, 0.52)]), 0.128, 0.03, Color(0.96, 0.60, 0.66, K.CLOTH / 255.0))
	plate(k, PackedVector2Array([Vector2(-0.018, 0.69), Vector2(0.018, 0.69), Vector2(0.05, 0.50), Vector2(0.0, 0.45), Vector2(-0.05, 0.50)]), 0.142, 0.012, Color(0.10, 0.46, 0.34, K.STRIPED / 255.0))
	# One arm waves, the other is behind his back. The fingers are crossed.
	k.limb(Vector3(0.16, 0.65, 0), Vector3(0.29, 0.62, 0.05), 0.050, 0.045, PLAID, 8)
	k.limb(Vector3(0.29, 0.62, 0.05), Vector3(0.31, 0.84, 0.07), 0.045, 0.040, PLAID, 8)
	k.orb(Vector3(0.315, 0.90, 0.075), Vector3(0.040, 0.05, 0.03), FLESH, 8, 6)
	for q in 4:
		k.limb(Vector3(0.29 + q * 0.018, 0.93, 0.075), Vector3(0.28 + q * 0.026, 0.985, 0.075), 0.010, 0.009, FLESH, 5)
	k.limb(Vector3(-0.16, 0.65, 0), Vector3(-0.27, 0.52, -0.06), 0.050, 0.045, PLAID, 8)
	k.limb(Vector3(-0.27, 0.52, -0.06), Vector3(-0.10, 0.46, -0.17), 0.045, 0.040, PLAID, 8)
	k.orb(Vector3(-0.05, 0.47, -0.18), Vector3(0.035, 0.035, 0.03), FLESH, 7, 5)
	for s: float in [-1.0, 1.0]:
		k.limb(Vector3(-0.04 - s * 0.012, 0.49, -0.19 - s * 0.006), Vector3(-0.04 + s * 0.016, 0.56, -0.19 - s * 0.006), 0.010, 0.009, FLESH, 5)
	k.inside(Transform3D(Basis(Vector3.BACK, -0.08), Vector3(0, 0.735, 0.01)), func(): _carl_head(k, 0.175))


static func _lemon_man(k: GunPawnMaker) -> void:
	_legs(k, SOOT, Color(0.80, 0.12, 0.10, GLOSS), 0.24, 0.09, 0.035)
	k.inside(Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0, 0.56, 0)), func():
		_lemon(k, 0.42))
	k._eyes(Vector3(0.0, 0.66, 0.235), 0.085, 0.060)
	for s: float in [-1.0, 1.0]:
		k.limb(Vector3(s * 0.03, 0.76, 0.27), Vector3(s * 0.15, 0.71, 0.25), 0.014, 0.012, SOOT, 5)
		k.limb(Vector3(s * 0.30, 0.52, 0.06), Vector3(s * 0.42, 0.36 if s < 0.0 else 0.72, 0.12), 0.022, 0.020, SOOT, 6)
		k.orb(Vector3(s * 0.43, 0.33 if s < 0.0 else 0.76, 0.13), Vector3(0.045, 0.045, 0.045), WHITE, 8, 6)
	# He knows what he is.
	for q in 6:
		var a := PI * (0.18 + 0.64 * q / 6.0)
		var b := PI * (0.18 + 0.64 * (q + 1) / 6.0)
		k.rod(Vector3(cos(a) * 0.11, 0.42 + sin(a) * 0.07, 0.272), Vector3(cos(b) * 0.11, 0.42 + sin(b) * 0.07, 0.272), 0.013, SOOT, 5)


static func _shark(k: GunPawnMaker) -> void:
	var suit := Color(0.12, 0.13, 0.20, K.CLOTH / 255.0)
	_legs(k, suit, SOOT, 0.34, 0.08, 0.06)
	k.turned(0.0, 0.0, [Vector2(0.15, 0.30), Vector2(0.18, 0.40), Vector2(0.19, 0.56), Vector2(0.14, 0.66), Vector2(0.08, 0.68)], 14, suit, 1.0, 0.72)
	plate(k, PackedVector2Array([Vector2(-0.08, 0.66), Vector2(0.08, 0.66), Vector2(0.0, 0.42)]), 0.140, 0.03, WHITE)
	plate(k, PackedVector2Array([Vector2(-0.018, 0.65), Vector2(0.018, 0.65), Vector2(0.03, 0.47), Vector2(0.0, 0.43), Vector2(-0.03, 0.47)]), 0.150, 0.01, Color(0.76, 0.10, 0.12, GLOSS))
	for s: float in [-1.0, 1.0]:
		k.limb(Vector3(s * 0.17, 0.60, 0), Vector3(s * 0.27, 0.46, 0.08), 0.052, 0.045, suit, 8)
		k.limb(Vector3(s * 0.27, 0.46, 0.08), Vector3(s * 0.15, 0.42, 0.22), 0.045, 0.040, suit, 8)
		k.orb(Vector3(s * 0.12, 0.42, 0.25), Vector3(0.05, 0.04, 0.045), SHARK_GRAY, 8, 5)
	# A handful of somebody's money.
	k.box(-0.09, 0.09, 0.40, 0.46, 0.25, 0.30, Color(0.36, 0.60, 0.34, PAINT))
	k.box(-0.02, 0.02, 0.399, 0.461, 0.249, 0.301, WHITE)
	# The head looks up, all teeth.
	k.inside(Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(0, 0.76, 0.0)), func():
		k.orb(Vector3(0, 0.08, 0.05), Vector3(0.135, 0.125, 0.24), SHARK_GRAY, 14, 9)
		k.orb(Vector3(0, 0.02, 0.05), Vector3(0.125, 0.09, 0.20), WHITE, 12, 7)
		plate(k, PackedVector2Array([Vector2(-0.10, 0.0), Vector2(0.10, 0.0), Vector2(0.075, 0.055), Vector2(-0.075, 0.055)]), 0.262, 0.05, Color(0.44, 0.06, 0.10, GLOSS))
		for q in 6:
			var a := -0.085 + q * 0.034
			plate(k, PackedVector2Array([Vector2(a - 0.015, 0.055), Vector2(a + 0.015, 0.055), Vector2(a, 0.022)]), 0.270, 0.006, WHITE)
			plate(k, PackedVector2Array([Vector2(a - 0.015, 0.0), Vector2(a + 0.015, 0.0), Vector2(a, 0.030)]), 0.268, 0.006, WHITE)
		k._eyes(Vector3(0, 0.13, 0.18), 0.095, 0.032)
		k.inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.17, 0.0)), func():
			plate(k, PackedVector2Array([Vector2(-0.10, 0.0), Vector2(0.10, 0.0), Vector2(0.12, 0.13), Vector2(0.05, 0.10)]), 0.012, 0.024, SHARK_GRAY)
			k.inside(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), func():
				plate(k, PackedVector2Array([Vector2(0.10, 0.0), Vector2(-0.10, 0.0), Vector2(-0.12, 0.13), Vector2(-0.05, 0.10)]), 0.012, 0.0, SHARK_GRAY))))


## Pressed, stacked and for sale.
static func _cube_of_cars(k: GunPawnMaker) -> void:
	var cols := [Color(0.66, 0.14, 0.12, GLOSS), Color(0.16, 0.30, 0.56, GLOSS), Color(0.84, 0.68, 0.18, GLOSS), Color(0.80, 0.80, 0.78, GLOSS), Color(0.18, 0.42, 0.26, GLOSS)]
	for q in 5:
		var y := q * 0.20
		var w := 0.40 - 0.03 * q
		k.inside(Transform3D(Basis(Vector3.UP, [0.05, -0.12, 0.20, -0.06, 0.32][q]) * Basis(Vector3.BACK, [0.0, 0.03, -0.04, 0.05, -0.10][q]), Vector3([0.0, 0.02, -0.03, 0.02, 0.0][q], y, 0)), func():
			k.soft(-w, w, 0.01, 0.125, -0.21, 0.21, 0.03, cols[q])
			k.soft(-w * 0.52, w * 0.42, 0.11, 0.20, -0.18, 0.18, 0.03, cols[q])
			for s: float in [-1.0, 1.0]:
				k.box(-w * 0.46, w * 0.36, 0.128, 0.182, s * 0.185 - 0.003, s * 0.185 + 0.003, SOOT)
				for t: float in [-0.62, 0.60]:
					k.inside(Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, 0, s * 0.19)), func(): k.disc(Vector3(t * w * s, 0.045, 0.0), 0.058, 0.04, SOOT, 10))
			for t: float in [-0.13, 0.13]:
				k.box(w - 0.005, w + 0.008, 0.055, 0.095, t - 0.04, t + 0.04, Color(0.96, 0.92, 0.74, GLOSS)))


static func _viking(k: GunPawnMaker) -> void:
	_legs(k, Color(0.34, 0.26, 0.18, K.LEATHER / 255.0), Color(0.24, 0.17, 0.11, K.LEATHER / 255.0), 0.28, 0.08, 0.06)
	k.turned(0.0, 0.0, [Vector2(0.17, 0.24), Vector2(0.21, 0.36), Vector2(0.20, 0.50), Vector2(0.10, 0.60)], 14, Color(0.10, 0.22, 0.50, K.CLOTH / 255.0), 1.0, 0.78)
	k.turned(0.0, 0.0, [Vector2(0.212, 0.35), Vector2(0.216, 0.39)], 14, GOLD, 1.0, 0.79)
	k.orb(Vector3(0, 0.68, 0.02), Vector3(0.12, 0.13, 0.12), FLESH, 12, 8)
	k.turned(0.0, 0.05, [Vector2(0.0, 0.44), Vector2(0.07, 0.50), Vector2(0.125, 0.60), Vector2(0.125, 0.66)], 12, Color(0.80, 0.42, 0.14, K.VELVET / 255.0), 1.0, 0.85)
	k._eyes(Vector3(0, 0.71, 0.115), 0.045, 0.026)
	k.orb(Vector3(0, 0.675, 0.145), Vector3(0.025, 0.028, 0.03), FLESH.darkened(0.1), 7, 5)
	k.dome(Vector3(0, 0.72, 0.01), 0.145, 0.10, CHROME, 14)
	k.turned(0.0, 0.01, [Vector2(0.150, 0.725), Vector2(0.153, 0.755)], 14, GOLD)
	for s: float in [-1.0, 1.0]:
		k.bar([Vector3(s * 0.13, 0.79, 0), Vector3(s * 0.21, 0.82, 0), Vector3(s * 0.245, 0.89, 0)], 0.026, Color(0.93, 0.90, 0.80, GLOSS), 7)
		k.limb(Vector3(s * 0.245, 0.88, 0), Vector3(s * 0.235, 0.985, 0), 0.022, 0.005, Color(0.93, 0.90, 0.80, GLOSS), 7)
		k.limb(Vector3(s * 0.19, 0.52, 0), Vector3(s * 0.28, 0.38, 0.08), 0.05, 0.045, Color(0.10, 0.22, 0.50, K.CLOTH / 255.0), 8)
		k.orb(Vector3(s * 0.29, 0.35, 0.10), Vector3(0.04, 0.04, 0.04), FLESH, 7, 5)
	# He holds a steering wheel. It came off.
	k.hoop(Vector3(0.0, 0.36, 0.26), 0.13, 0.014, SOOT, 16, 5)
	k.rod(Vector3(-0.12, 0.36, 0.26), Vector3(0.12, 0.36, 0.26), 0.012, SOOT, 5)
	for s: float in [-1.0, 1.0]:
		k.limb(Vector3(s * 0.28, 0.36, 0.10), Vector3(s * 0.13, 0.36, 0.25), 0.036, 0.03, FLESH, 7)


## Like a rock. It has wheels, but it won't move.
static func _rock(k: GunPawnMaker) -> void:
	k.turned(0.0, 0.0, [Vector2(0.30, 0.12), Vector2(0.42, 0.24), Vector2(0.44, 0.46), Vector2(0.36, 0.72), Vector2(0.22, 0.92), Vector2(0.0, 1.0)], 7, STONE, 1.05, 0.80)
	k.turned(0.24, 0.10, [Vector2(0.18, 0.10), Vector2(0.24, 0.28), Vector2(0.20, 0.50), Vector2(0.0, 0.62)], 6, STONE.darkened(0.12), 1.0, 0.9)
	for s: float in [-1.0, 1.0]:
		k.disc(Vector3(s * 0.28, 0.13, 0.30), 0.13, 0.08, SOOT, 14)
		k.disc(Vector3(s * 0.28, 0.13, 0.375), 0.07, 0.012, CHROME, 10)
		k.box(s * 0.22 - 0.06, s * 0.22 + 0.06, 0.34, 0.41, 0.34, 0.40, Color(0.97, 0.93, 0.76, GLOSS))
	emblem(k, Dealer.CHEVROLAME, 0.0, 0.42, 0.13, 0.355, 0.03)


static func _sick_face(k: GunPawnMaker) -> void:
	k.orb(Vector3(0, 0.66, 0), Vector3(0.34, 0.34, 0.32), SICK.lightened(0.15), 18, 11)
	for s: float in [-1.0, 1.0]:
		k.orb(Vector3(s * 0.13, 0.76, 0.26), Vector3(0.07, 0.07, 0.05), WHITE, 9, 6)
		k.orb(Vector3(s * 0.11, 0.74, 0.30), Vector3(0.03, 0.03, 0.02), SOOT, 7, 5)
		k.limb(Vector3(s * 0.06, 0.88, 0.25), Vector3(s * 0.20, 0.82, 0.24), 0.016, 0.014, SICK.darkened(0.5), 5)
		k.orb(Vector3(s * 0.24, 0.62, 0.22), Vector3(0.07, 0.06, 0.03), Color(0.90, 0.50, 0.44, K.PLASTIC / 255.0), 8, 5)
	k.orb(Vector3(0, 0.58, 0.28), Vector3(0.10, 0.07, 0.05), SOOT, 10, 6)
	k.limb(Vector3(0, 0.56, 0.31), Vector3(0, 0.22, 0.36), 0.06, 0.085, SICK, 9)
	# Into a bucket. Somebody had the presence of mind.
	k.turned(0.0, 0.34, [Vector2(0.11, 0.0), Vector2(0.17, 0.24), Vector2(0.15, 0.24), Vector2(0.14, 0.18)], 14, CHROME)
	k.turned(0.0, 0.34, [Vector2(0.15, 0.20), Vector2(0.08, 0.23), Vector2(0.0, 0.24)], 12, SICK)
	k.turned(0.0, 0.0, [Vector2(0.24, 0.0), Vector2(0.20, 0.10), Vector2(0.09, 0.16), Vector2(0.09, 0.36)], 14, CHROME)


static func _coffin(k: GunPawnMaker) -> void:
	var side := PackedVector2Array([Vector2(-0.14, 0.98), Vector2(0.14, 0.98), Vector2(0.25, 0.74), Vector2(0.14, 0.04), Vector2(-0.14, 0.04), Vector2(-0.25, 0.74)])
	plate(k, side, 0.12, 0.24, SOOT)
	k.inside(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), func(): plate(k, side, 0.12, 0.0, SOOT))
	plate(k, PackedVector2Array([Vector2(-0.12, 0.95), Vector2(0.12, 0.95), Vector2(0.22, 0.73), Vector2(0.12, 0.07), Vector2(-0.12, 0.07), Vector2(-0.22, 0.73)]), 0.135, 0.015, Color(0.16, 0.13, 0.15, GLOSS))
	emblem(k, Dealer.CADAVERLAC, 0.0, 0.70, 0.13, 0.135, 0.025)
	# Whitewalls, tail fins and a grille.
	for s: float in [-1.0, 1.0]:
		for y: float in [0.20, 0.52]:
			k.disc(Vector3(s * 0.25, y, 0.03), 0.075, 0.06, SOOT, 14)
			k.disc(Vector3(s * 0.25, y, 0.088), 0.058, 0.004, WHITE, 14)
			k.disc(Vector3(s * 0.25, y, 0.091), 0.036, 0.006, CHROME, 10)
	for q in 4:
		k.box(-0.10, 0.10, 0.12 + q * 0.035, 0.14 + q * 0.035, 0.135, 0.150, CHROME)
	k.box(-0.32, 0.32, 0.0, 0.05, -0.16, 0.16, GOLD)


static func _ram(k: GunPawnMaker) -> void:
	var wood := Color(0.42, 0.28, 0.17, K.OLD_WOOD / 255.0)
	# A battering ram on its frame. Ram it.
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.30, 0.18]:
			k.rod(Vector3(s * 0.26, 0.0, z), Vector3(s * 0.06, 0.92, z), 0.025, wood, 6)
	k.rod(Vector3(0, 0.90, -0.34), Vector3(0, 0.90, 0.24), 0.03, wood, 6)
	for z: float in [-0.22, 0.10]:
		k.rod(Vector3(0, 0.90, z), Vector3(0, 0.58, z), 0.012, SOOT, 5)
	k.inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.50, -0.36)), func(): k.turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.09, 0.62), Vector2(0.0, 0.62)], 12, wood))
	k.orb(Vector3(0, 0.52, 0.32), Vector3(0.12, 0.13, 0.16), CHROME, 12, 8)
	k.orb(Vector3(0, 0.45, 0.44), Vector3(0.075, 0.07, 0.07), CHROME, 10, 6)
	k._eyes(Vector3(0, 0.57, 0.43), 0.06, 0.025)
	for s: float in [-1.0, 1.0]:
		var curl := []
		for q in 9:
			var a := PI * 0.5 + q * 0.62
			var r := 0.13 - q * 0.010
			curl.append(Vector3(s * (0.12 + q * 0.010), 0.54 + sin(a) * r, 0.28 - cos(a) * r))
		k.bar(curl, 0.030, GOLD, 6)


static func _yoyo(k: GunPawnMaker) -> void:
	for s: float in [-1.0, 1.0]:
		k.inside(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, 0.40, 0)), func():
			k.disc(Vector3(0, 0, 0.02), 0.38, 0.09, Color(0.80, 0.06, 0.10, GLOSS), 24)
			k.disc(Vector3(0, 0, 0.11), 0.29, 0.02, WHITE, 22)
			k.disc(Vector3(0, 0, 0.13), 0.22, 0.02, Color(0.80, 0.06, 0.10, GLOSS), 20)
			k.disc(Vector3(0, 0, -0.03), 0.10, 0.06, SOOT, 12)
			word(k, "TOYOYO", 0.0, -0.035, 0.07, 0.153, WHITE, 0.36))
	k.bar([Vector3(0.0, 0.50, 0), Vector3(0.10, 0.80, 0.02), Vector3(0.05, 0.92, 0)], 0.009, WHITE, 5)
	k.hoop(Vector3(0.05, 0.955, 0), 0.04, 0.009, WHITE, 10, 4)
	for s: float in [-1.0, 1.0]:
		k.box(s * 0.13 - 0.03, s * 0.13 + 0.03, 0.0, 0.10, -0.14, 0.14, SOOT)


static func _hand(k: GunPawnMaker) -> void:
	var glove := Color(0.94, 0.94, 0.92, K.PLASTIC / 255.0)
	k.turned(0.0, 0.0, [Vector2(0.15, 0.0), Vector2(0.15, 0.22), Vector2(0.17, 0.22), Vector2(0.17, 0.29), Vector2(0.10, 0.30)], 14, Color(0.10, 0.34, 0.66, K.CLOTH / 255.0), 1.0, 0.7)
	k.soft(-0.19, 0.19, 0.28, 0.62, -0.07, 0.08, 0.05, glove)
	for q in 4:
		k.limb(Vector3(-0.145 + q * 0.097, 0.58, 0.005), Vector3(-0.165 + q * 0.11, [0.86, 0.95, 0.93, 0.82][q], 0.0), 0.047, 0.040, glove, 8)
	k.limb(Vector3(0.16, 0.38, 0.02), Vector3(0.32, 0.56, 0.04), 0.052, 0.042, glove, 8)
	k.hoop(Vector3(0, 0.44, 0.10), 0.135, 0.018, Color(0.88, 0.10, 0.08, GLOSS), 18, 5)
	_stripe(k, Vector2(-0.09, 0.53), Vector2(0.09, 0.35), 0.03, 0.105, 0.02, Color(0.88, 0.10, 0.08, GLOSS))
	word(k, "NO", 0.0, 0.40, 0.08, 0.092, Color(0.10, 0.34, 0.66, GLOSS))


## The statue is missan.
static func _nothing(k: GunPawnMaker) -> void:
	for s: float in [-1.0, 1.0]:
		k.orb(Vector3(s * 0.10, 0.03, 0.02), Vector3(0.05, 0.035, 0.10), CHROME, 9, 5)
		k.turned(s * 0.10, 0.0, [Vector2(0.045, 0.02), Vector2(0.045, 0.13), Vector2(0.0, 0.11)], 9, CHROME)
	k.rod(Vector3(0.30, 0.0, 0.0), Vector3(0.30, 0.62, 0.0), 0.014, SOOT, 6)
	k.box(-0.02, 0.58, 0.58, 0.98, -0.012, 0.012, WHITE)
	word(k, "MISSAN", 0.28, 0.84, 0.10, 0.014, Color(0.80, 0.10, 0.10, GLOSS), 0.52)
	word(k, "HAVE YOU", 0.28, 0.74, 0.055, 0.014, SOOT, 0.50)
	word(k, "SEEN THIS", 0.28, 0.67, 0.055, 0.014, SOOT, 0.50)
	word(k, "STATUE?", 0.28, 0.60, 0.055, 0.014, SOOT, 0.50)


static func _grave(k: GunPawnMaker) -> void:
	k.soft(-0.32, 0.32, 0.0, 0.10, -0.10, 0.40, 0.04, Color(0.30, 0.21, 0.14, K.PEBBLED / 255.0))
	k.box(-0.27, 0.27, 0.0, 0.70, -0.10, 0.02, STONE)
	k.disc(Vector3(0, 0.70, -0.10), 0.27, 0.12, STONE, 20)
	for e: Array in [["RIP", 0.74, 0.12], ["YOUR", 0.60, 0.07], ["WARRANTY", 0.50, 0.07], ["DAY 1 - DAY 2", 0.40, 0.055]]:
		word(k, e[0], 0.0, e[1], e[2], 0.024, SOOT, 0.46)
	for q in 5:
		var a := -0.20 + q * 0.10
		k.rod(Vector3(a, 0.08, 0.24), Vector3(a + 0.02, 0.22, 0.26), 0.008, Color(0.22, 0.46, 0.20, PAINT), 4)
		k.orb(Vector3(a + 0.02, 0.24, 0.26), Vector3(0.03, 0.025, 0.03), [Color(0.86, 0.20, 0.24, PAINT), Color(0.94, 0.80, 0.24, PAINT)][q % 2], 7, 4)


static func _hamster(k: GunPawnMaker) -> void:
	k.orb(Vector3(0, 0.33, 0), Vector3(0.28, 0.32, 0.25), FUR, 16, 10)
	k.orb(Vector3(0, 0.30, 0.07), Vector3(0.20, 0.25, 0.20), Color(0.96, 0.90, 0.78, K.VELVET / 255.0), 14, 8)
	k.orb(Vector3(0, 0.72, 0.03), Vector3(0.25, 0.22, 0.22), FUR, 16, 10)
	for s: float in [-1.0, 1.0]:
		k.orb(Vector3(s * 0.17, 0.90, 0.0), Vector3(0.075, 0.085, 0.035), FUR.darkened(0.15), 10, 6)
		k.orb(Vector3(s * 0.13, 0.66, 0.16), Vector3(0.12, 0.10, 0.10), Color(0.96, 0.90, 0.78, K.VELVET / 255.0), 10, 6)
		k.orb(Vector3(s * 0.095, 0.79, 0.21), Vector3(0.045, 0.045, 0.03), Color(0.86, 0.06, 0.05, GLOSS), 9, 6)
		k.limb(Vector3(s * 0.04, 0.83, 0.235), Vector3(s * 0.15, 0.88, 0.20), 0.014, 0.012, SOOT, 5)
		k.orb(Vector3(s * 0.14, 0.03, 0.12), Vector3(0.08, 0.04, 0.12), Color(0.90, 0.62, 0.56, K.PLASTIC / 255.0), 9, 5)
		k.limb(Vector3(s * 0.24, 0.46, 0.08), Vector3(s * 0.18, 0.46, 0.27), 0.055, 0.04, FUR, 8)
		plate(k, PackedVector2Array([Vector2(s * 0.045 - 0.024, 0.645), Vector2(s * 0.045 + 0.024, 0.645), Vector2(s * 0.045, 0.53)]), 0.262, 0.02, WHITE)
		k.limb(Vector3(s * 0.035, 0.55, 0.27), Vector3(s * 0.04, 0.50, 0.265), 0.010, 0.014, Color(0.72, 0.03, 0.05, GLOSS), 5)
	k.orb(Vector3(0, 0.70, 0.265), Vector3(0.03, 0.022, 0.02), Color(0.80, 0.36, 0.38, GLOSS), 7, 5)
	# A steak knife, as large as he is.
	k.limb(Vector3(0.16, 0.42, 0.30), Vector3(0.21, 0.52, 0.30), 0.022, 0.022, SOOT, 7)
	k.inside(Transform3D(Basis(Vector3.BACK, -0.45), Vector3(0.21, 0.52, 0.30)), func(): plate(k, PackedVector2Array([Vector2(-0.028, 0.0), Vector2(0.028, 0.0), Vector2(0.028, 0.30), Vector2(-0.028, 0.42)]), 0.006, 0.012, CHROME))


static func _wrecking_ball(k: GunPawnMaker) -> void:
	k.orb(Vector3(0.05, 0.58, 0), Vector3(0.23, 0.23, 0.23), Color(0.17, 0.17, 0.19, K.STEEL / 255.0), 16, 10)
	for q in 5:
		k.hoop(Vector3(0.05, 0.83 + q * 0.036, 0), 0.022, 0.007, CHROME, 8, 4)
	# What is under it was a nice little round car.
	var car := Color(0.92, 0.84, 0.36, GLOSS)
	k.soft(-0.44, 0.44, 0.07, 0.26, -0.19, 0.19, 0.06, car)
	k.orb(Vector3(-0.22, 0.27, 0), Vector3(0.16, 0.13, 0.17), car, 12, 7)
	k.orb(Vector3(0.30, 0.26, 0), Vector3(0.12, 0.10, 0.17), car, 12, 7)
	for s: float in [-1.0, 1.0]:
		for e: Array in [[-0.28, 0.08, 0.3], [0.28, 0.08, -0.4]]:
			k.inside(Transform3D(Basis(Vector3.UP, (0.0 if s > 0.0 else PI) + e[2] * 0.6), Vector3(e[0], e[1], s * 0.17)), func():
				k.disc(Vector3.ZERO, 0.085, 0.05, SOOT, 12)
				k.disc(Vector3(0, 0, 0.05), 0.05, 0.006, CHROME, 10))
		k.orb(Vector3(0.43, 0.19, s * 0.12), Vector3(0.03, 0.045, 0.045), WHITE, 8, 5)


static func _rude_face(k: GunPawnMaker) -> void:
	var blue := Color(0.16, 0.30, 0.70, GLOSS)
	k.turned(0.0, 0.0, [Vector2(0.24, 0.0), Vector2(0.20, 0.08), Vector2(0.06, 0.12), Vector2(0.06, 0.30)], 14, CHROME)
	k.orb(Vector3(0, 0.62, 0), Vector3(0.38, 0.36, 0.32), blue, 18, 11)
	for s: float in [-1.0, 1.0]:
		k.star(Vector3(s * 0.15, 0.74, 0.265), 0.12, 0.05, WHITE)
		k.limb(Vector3(s * 0.38, 0.62, 0.0), Vector3(s * 0.42, 0.72, 0.10), 0.04, 0.035, blue, 7)
		for q in 4:
			k.limb(Vector3(s * 0.42, 0.72, 0.10), Vector3(s * (0.36 + q * 0.055), 0.86 - absf(q - 1.5) * 0.02, 0.12), 0.018, 0.014, WHITE, 5)
	k.orb(Vector3(0, 0.53, 0.28), Vector3(0.17, 0.07, 0.05), SOOT, 12, 6)
	k.limb(Vector3(0.02, 0.52, 0.31), Vector3(0.04, 0.34, 0.37), 0.075, 0.08, Color(0.92, 0.34, 0.40, GLOSS), 9)


static func _dunce(k: GunPawnMaker) -> void:
	var wood := Color(0.62, 0.42, 0.24, K.OAK / 255.0)
	for q in 4:
		var a := PI * 0.25 + PI * 0.5 * q
		k.rod(Vector3(cos(a) * 0.17, 0.0, sin(a) * 0.17), Vector3(cos(a) * 0.12, 0.28, sin(a) * 0.12), 0.016, wood, 6)
	k.turned(0.0, 0.0, [Vector2(0.0, 0.27), Vector2(0.17, 0.27), Vector2(0.17, 0.31), Vector2(0.0, 0.31)], 14, wood)
	# A piston sits on it and thinks hard.
	k.turned(0.0, 0.0, [Vector2(0.15, 0.31), Vector2(0.15, 0.50), Vector2(0.142, 0.505), Vector2(0.142, 0.52), Vector2(0.15, 0.525), Vector2(0.15, 0.545), Vector2(0.142, 0.55), Vector2(0.142, 0.565), Vector2(0.15, 0.57), Vector2(0.15, 0.60), Vector2(0.0, 0.60)], 18, CHROME)
	k._eyes(Vector3(0, 0.45, 0.135), 0.052, 0.034, WHITE, -0.6)
	k.limb(Vector3(-0.04, 0.36, 0.150), Vector3(0.05, 0.375, 0.150), 0.010, 0.010, SOOT, 5)
	for s: float in [-1.0, 1.0]:
		k.limb(Vector3(s * 0.15, 0.44, 0.02), Vector3(s * 0.21, 0.35, 0.06), 0.014, 0.014, SOOT, 5)
		k.limb(Vector3(s * 0.06, 0.32, 0.14), Vector3(s * 0.07, 0.17, 0.18), 0.014, 0.014, SOOT, 5)
		k.orb(Vector3(s * 0.075, 0.15, 0.20), Vector3(0.03, 0.022, 0.05), Color(0.76, 0.12, 0.10, GLOSS), 7, 5)
	k.turned(0.0, 0.0, [Vector2(0.13, 0.60), Vector2(0.008, 1.0), Vector2(0.0, 1.0)], 14, WHITE)
	k.inside(Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(0, 0.66, 0.116)), func(): word(k, "DUNCE", 0.0, 0.0, 0.05, 0.004, Color(0.80, 0.10, 0.10, GLOSS), 0.13))


static func _snob(k: GunPawnMaker) -> void:
	k.turned(0.0, 0.0, [Vector2(0.18, 0.0), Vector2(0.18, 0.06), Vector2(0.11, 0.10), Vector2(0.09, 0.22), Vector2(0.14, 0.27)], 16, Color(0.90, 0.89, 0.86, K.MARBLE / 255.0))
	k.turned(0.0, 0.0, [Vector2(0.14, 0.27), Vector2(0.27, 0.34), Vector2(0.26, 0.42), Vector2(0.10, 0.50), Vector2(0.085, 0.56)], 16, GOLD, 1.0, 0.6)
	k.inside(Transform3D(Basis(Vector3.RIGHT, -0.28), Vector3(0, 0.66, 0)), func():
		k.orb(Vector3(0, 0.05, 0), Vector3(0.135, 0.165, 0.14), GOLD, 14, 9)
		k.orb(Vector3(0, 0.06, 0.15), Vector3(0.028, 0.040, 0.05), GOLD, 8, 6)
		k.limb(Vector3(0.0, -0.005, 0.145), Vector3(0.10, 0.02, 0.11), 0.018, 0.006, GOLD.darkened(0.35), 6)
		k.limb(Vector3(0.0, -0.005, 0.145), Vector3(-0.10, 0.02, 0.11), 0.018, 0.006, GOLD.darkened(0.35), 6)
		k.limb(Vector3(-0.035, -0.055, 0.128), Vector3(0.035, -0.055, 0.128), 0.010, 0.010, GOLD.darkened(0.5), 5)
		for s: float in [-1.0, 1.0]:
			k.box(s * 0.055 - 0.030, s * 0.055 + 0.030, 0.085, 0.095, 0.125, 0.142, SOOT)
		k.hoop(Vector3(0.055, 0.09, 0.145), 0.042, 0.007, CHROME, 14, 4)
		k.bar([Vector3(0.095, 0.08, 0.14), Vector3(0.12, -0.05, 0.12), Vector3(0.10, -0.20, 0.10)], 0.004, CHROME, 4)
		k.turned(0.0, 0.0, [Vector2(0.20, 0.17), Vector2(0.20, 0.185), Vector2(0.125, 0.19), Vector2(0.135, 0.33), Vector2(0.0, 0.33)], 16, SOOT))
	word(k, "ME", 0.0, 0.13, 0.05, 0.105, GOLD, 0.12, 0.005)


## A man of cloth in the wind. Nobody turned off the fan; or he lies there (see DealerMaker).
static func tube_man(k: GunPawnMaker, h: float, col: Color, seed_: int) -> void:
	k.box(-0.32, 0.32, 0.0, 0.42, -0.30, 0.30, SOOT)
	k.disc(Vector3(0, 0.21, 0.30), 0.17, 0.01, CHROME, 14)
	var r := 0.20
	var lean := 0.9 + seed_ % 5 * 0.18
	var way := 1.0 if seed_ % 2 == 0 else -1.0
	var pts := []
	for q in 9:
		var t := q / 8.0
		pts.append(Vector3(way * sin(t * PI * lean) * h * 0.13, 0.42 + (h - 0.42) * t * (1.0 - 0.06 * t), cos(t * 4.0 + seed_ % 7) * h * 0.03))
	for q in 8:
		k.limb(pts[q], pts[q + 1], r, r, col, 9)
	var arm: Vector3 = pts[5]
	for s: float in [-1.0, 1.0]:
		var bend := arm + Vector3(s * h * 0.17, h * (0.09 if s * way > 0.0 else -0.02), 0.0)
		k.limb(arm, bend, r * 0.55, r * 0.5, col, 7)
		k.limb(bend, bend + Vector3(s * h * 0.07, h * (0.16 if s * way > 0.0 else 0.12), 0.05), r * 0.5, r * 0.42, col, 7)
	var head: Vector3 = pts[7].lerp(pts[8], 0.35)
	k._eyes(head + Vector3(0, r * 0.5, r * 0.85), r * 0.42, r * 0.24)
	k.orb(head + Vector3(0, -r * 0.45, r * 0.85), Vector3(r * 0.5, r * 0.26, r * 0.22), SOOT, 9, 5)
	for q in 5:
		k.limb(pts[8] + Vector3((q - 2) * r * 0.4, r * 0.5, 0), pts[8] + Vector3((q - 2) * r * 0.8, r * 2.0, 0.03 * (q - 2)), 0.03, 0.015, col, 5)


## A price on an easel, its left back corner at the origin.
static func price_sign(k: GunPawnMaker, brand: int, w: float, h: float, dp: float, n: int) -> void:
	for s: float in [0.10, 0.90]:
		k.rod(Vector3(w * s, 0.0, dp * 0.76 + h * 0.064 - 0.045), Vector3(w * (0.5 + (s - 0.5) * 0.35), h, dp * 0.76 - h * 0.096 - 0.045), 0.014, SOOT, 6)
	k.rod(Vector3(w * 0.5, 0.0, 0.03), Vector3(w * 0.5, h - 0.05, dp * 0.5), 0.014, SOOT, 6)
	k.inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, h * 0.40, dp * 0.76)), func():
		var top := h * 0.56
		k.box(0.0, w, 0.0, top, -0.02, 0.0, first(brand))
		k.front(0.03, w - 0.03, 0.03, top - 0.13, 0.002, Color(0.94, 0.93, 0.88, PAINT))
		word(k, "TODAY ONLY", w * 0.5, top - 0.105, 0.075, 0.003, ink(brand), w - 0.10)
		lines(k, PRICES[n % PRICES.size()], w * 0.5, 0.05, top - 0.15, 0.004, Color(0.76, 0.08, 0.08, PAINT), w - 0.12))
	k.box(0.02, w - 0.02, h * 0.385, h * 0.40, dp * 0.70, dp * 0.86, SOOT)
