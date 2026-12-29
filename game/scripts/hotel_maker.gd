class_name HotelMaker
extends SchoolMaker
## Builds the designs of FurnitureHotel: the beds with their spreads and boards on the wall, the front desk, the breakfast
## counter, slot machines and card tables, the pools with their slide. Knows everything the makers before it do.
## The look has "hue" and "hue2", the hotel's colors, "site", its line in the data (Hotels), and "theme": see bedding().

const LINEN := Color(0.93, 0.92, 0.88, K.CLOTH / 255.0)
const FELT := Color(0.10, 0.38, 0.24, K.VELVET / 255.0)
const REDDISH := Color(0.72, 0.12, 0.12, K.ENAMEL / 255.0)
const HO_STONE := Color(0.62, 0.58, 0.51, K.GRANITE / 255.0)
const POOL_TILE := Color(0.56, 0.76, 0.82, K.TILES / 255.0)
const FLUME := [Color(0.92, 0.72, 0.12), Color(0.86, 0.26, 0.16), Color(0.16, 0.46, 0.80), Color(0.22, 0.64, 0.38)]


## What a hotel is furnished like: {"wood", "spread": color, "skin": of the spread, "head": board behind the bed}.
static func taste(h: Dictionary) -> Dictionary:
	var c := Hotels.colors(h)
	var n := absi(hash([h.x, h.y0, "taste"]))
	var woods := [Color(0.36, 0.23, 0.15, K.WALNUT / 255.0), Color(0.52, 0.31, 0.18, K.CHERRY / 255.0), Color(0.62, 0.43, 0.26, K.OAK / 255.0), Color(0.24, 0.19, 0.16, K.WALNUT / 255.0), Color(0.72, 0.60, 0.44, K.MAPLE / 255.0)]
	var out := {"wood": woods[n % 5], "white": false}
	match String(h.k):
		"m":
			# Spreads from the eighties, one kind for the whole motel.
			out["skin"] = [K.FLOWERS, K.DAMASK, K.STRIPED, K.PLAID, K.QUILT][n / 5 % 5]
			out["spread"] = [Color(0.56, 0.30, 0.28), Color(0.30, 0.44, 0.46), Color(0.66, 0.50, 0.28), Color(0.32, 0.38, 0.56), Color(0.50, 0.34, 0.46), Color(0.36, 0.46, 0.32)][n / 25 % 6]
			out.wood = woods[[1, 2, 2, 0, 4][n % 5]]
		"i":
			out["skin"] = [K.QUILT, K.FLOWERS, K.DAMASK, K.QUILT][n / 5 % 4]
			out["spread"] = [Color(0.62, 0.36, 0.34), Color(0.40, 0.52, 0.62), Color(0.78, 0.74, 0.64), Color(0.46, 0.54, 0.40)][n / 25 % 4]
		_:
			out["skin"] = K.QUILT if n / 5 % 2 else K.CLOTH
			out["spread"] = Color(0.92, 0.91, 0.87)
			out.white = true
	if h.l in ["log", "knotty", "alpine"]:
		out["skin"] = K.PLAID if n % 2 else K.QUILT
		out["spread"] = [Color(0.60, 0.20, 0.17), Color(0.24, 0.38, 0.28), Color(0.52, 0.38, 0.26)][n / 3 % 3]
		out.white = false
		out.wood = Color(0.66, 0.46, 0.28, K.PINE / 255.0)
	out["runner"] = c[2] if absf((c[2] as Color).get_luminance() - 0.9) > 0.15 else c[0]
	return out


## On the stage's front: the hotel's first letter on a disc, where a school has its team's animal.
func _emblem(x: float, y: float, r: float, z: float, skin := K.PAINT) -> void:
	if not _l.site.has("br"):
		super(x, y, r, z, skin)
		return
	_disc(x, y, r, z, _second(skin))
	_disc(x, y, r * 0.90, z + 0.0015, _team(skin))
	_word(String(_l.site.n).left(1), x, y - r * 0.52, r * 1.04, z + 0.003, _tone(_l.ink, skin))


func _taste() -> Dictionary:
	return _l.get("taste", {"wood": OAKEN, "spread": Color(0.5, 0.3, 0.3), "skin": K.FLOWERS, "white": false, "runner": Color(0.2, 0.3, 0.5)})


func _wood() -> Color:
	return _taste().wood


# ------------------------------------------------------------------ guest rooms

func _ho_bed() -> void:
	var t := _taste()
	var c: Color = t.wood
	# A box on the carpet, a board on the wall behind.
	box(0.04, _w - 0.04, 0.0, 0.26, 0.05, _dp - 0.05, c.darkened(0.35))
	soft(0.0, _w, 0.24, 0.42, 0.04, _dp - 0.02, 0.03, LINEN.darkened(0.06))
	soft(0.0, _w, 0.40, 0.62, 0.04, _dp - 0.02, 0.06, LINEN)
	var skin: int = t.skin
	soft(-0.02, _w + 0.02, 0.22, 0.655, 0.62, _dp, 0.05, _tone(t.spread, skin))
	if t.white:
		soft(-0.025, _w + 0.025, 0.30, 0.67, _dp - 0.78, _dp - 0.26, 0.05, _tone(t.runner, K.DAMASK))
	else:
		soft(-0.022, _w + 0.022, 0.60, 0.675, 0.60, 0.86, 0.03, LINEN.lightened(0.02))
	var n := 2 if _w > 1.3 else 1
	for row in (2 if t.white else 1):
		for q in n:
			var a := lerpf(0.05, _w - 0.05, float(q) / n) + 0.02
			var b := lerpf(0.05, _w - 0.05, float(q + 1) / n) - 0.02
			inside(Transform3D(Basis(Vector3.RIGHT, 0.42 + 0.12 * row), Vector3(0, 0.62, 0.10 + 0.17 * row)), func(): soft(a, b, 0.0, 0.17, 0.0, 0.42, 0.07, LINEN.lightened(0.03)))
	if t.white and _w > 1.3:
		inside(Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(_w * 0.5, 0.68, 0.62)), func(): soft(-0.32, 0.32, 0.0, 0.13, -0.17, 0.17, 0.05, _tone(t.runner, K.VELVET)))
	match int(_l.theme) % 3:
		0:
			soft(-0.12, _w + 0.12, 0.42, _h, 0.0, 0.06, 0.015, c)
			for q in 3:
				box(lerpf(-0.12, _w + 0.12, q / 3.0) + 0.05, lerpf(-0.12, _w + 0.12, (q + 1) / 3.0) - 0.05, 0.68, _h - 0.07, 0.06, 0.07, c.lightened(0.07), FRONT)
		1:
			for q in 4:
				soft(lerpf(-0.10, _w + 0.10, q / 4.0) + 0.006, lerpf(-0.10, _w + 0.10, (q + 1) / 4.0) - 0.006, 0.42, _h, 0.0, 0.09, 0.03, _tone(Color(t.runner).lerp(Color(0.45, 0.42, 0.38), 0.45), K.VELVET))
		_:
			soft(-0.12, _w + 0.12, _h - 0.16, _h, 0.0, 0.05, 0.012, c)
			soft(-0.12, _w + 0.12, _h - 0.42, _h - 0.24, 0.0, 0.05, 0.012, c)
			for x: float in [-0.12, _w + 0.05]:
				box(x, x + 0.07, 0.0, _h + 0.03, 0.0, 0.06, c)


func _ho_stand() -> void:
	var c := _wood()
	box(0, _w, 0.06, _h - 0.02, 0, _dp - 0.02, c)
	box(0.03, _w - 0.03, 0.0, 0.06, 0.03, _dp - 0.06, c.darkened(0.4), SIDES)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.006, c.lightened(0.05))
	box(0.03, _w - 0.03, _h - 0.22, _h - 0.05, _dp - 0.02, _dp - 0.004, c.lightened(0.06), FRONT | SIDES)
	front(0.05, _w - 0.05, 0.10, _h - 0.26, _dp - 0.018, c.darkened(0.5))
	detail(true)
	_ball(Vector3(_w * 0.5, _h - 0.135, _dp + 0.008), 0.014, BRASS)
	thing("table_lamp")
	turned(_w * 0.32, 0.17, [Vector2(0.0, _h), Vector2(0.085, _h), Vector2(0.08, _h + 0.02), Vector2(0.03, _h + 0.04), Vector2(0.055, _h + 0.14), Vector2(0.03, _h + 0.25), Vector2(0.012, _h + 0.34)], 9, _tone(_taste().runner, K.ENAMEL))
	turned(_w * 0.32, 0.17, [Vector2(0.15, _h + 0.30), Vector2(0.10, _h + 0.52)], 10, Color(0.93, 0.88, 0.76, K.CLOTH / 255.0))
	done()
	if rng.randf() < 0.8:
		thing("alarm_clock")
		soft(_w * 0.62, _w * 0.62 + 0.15, _h, _h + 0.065, _dp - 0.17, _dp - 0.07, 0.008, BLACK)
		_word("%d:%02d" % [rng.randi_range(1, 12), rng.randi() % 60], _w * 0.62 + 0.075, _h + 0.018, 0.028, _dp - 0.069, Color(1.0, 0.25, 0.18, K.AM_LAMP / 255.0), 0.12)
		done()
	if rng.randf() < 0.6:
		thing("desk_phone")
		soft(_w * 0.60, _w * 0.60 + 0.17, _h, _h + 0.035, 0.05, 0.24, 0.01, Color(0.80, 0.77, 0.69, K.PLASTIC / 255.0))
		soft(_w * 0.61, _w * 0.61 + 0.045, _h + 0.03, _h + 0.07, 0.055, 0.235, 0.012, Color(0.76, 0.73, 0.65, K.PLASTIC / 255.0))
		done()
	if rng.randf() < 0.5:
		thing("bedside_bible")
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(_w * 0.5, 0.10, _dp * 0.5)), func(): soft(-0.07, 0.07, 0.0, 0.035, -0.10, 0.10, 0.004, Color(0.32, 0.09, 0.09, K.LEATHER / 255.0)))
		done()
	detail(false)


## Drawers, a small fridge in the right end, the television on top.
func _ho_dresser() -> void:
	var c := _wood()
	var k := _w - 0.56
	box(0, _w, 0.05, _h - 0.02, 0, _dp - 0.02, c)
	soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.006, c.lightened(0.05))
	for q in 2:
		for r in 3:
			var x0 := lerpf(0.02, k, q / 2.0)
			var y0 := lerpf(0.08, _h - 0.05, r / 3.0)
			box(x0 + 0.01, x0 + (k - 0.02) / 2.0 - 0.01, y0 + 0.01, y0 + (_h - 0.13) / 3.0 - 0.01, _dp - 0.02, _dp - 0.004, c.lightened(0.06), FRONT | SIDES)
			detail(true)
			_ball(Vector3(x0 + (k - 0.02) / 4.0, y0 + (_h - 0.13) / 6.0, _dp + 0.008), 0.013, BRASS)
			detail(false)
	soft(k + 0.04, _w - 0.04, 0.07, _h - 0.07, _dp - 0.03, _dp + 0.012, 0.01, BLACK)
	box(k + 0.06, k + 0.08, 0.30, 0.55, _dp + 0.012, _dp + 0.03, STEEL)
	_container("mini fridge", 0.4, AABB(Vector3(k + 0.02, 0.05, 0.05), Vector3(0.52, _h - 0.1, _dp)))
	# The television.
	thing("new_tv")
	var w := 0.98
	var m := k * 0.5 + 0.05
	soft(m - 0.22, m + 0.22, _h, _h + 0.02, _dp * 0.5 - 0.11, _dp * 0.5 + 0.11, 0.006, BLACK)
	box(m - 0.04, m + 0.04, _h + 0.02, _h + 0.10, _dp * 0.5 - 0.03, _dp * 0.5, BLACK)
	soft(m - w * 0.5, m + w * 0.5, _h + 0.09, _h + 0.09 + w * 0.58, _dp * 0.5 - 0.03, _dp * 0.5 + 0.03, 0.008, BLACK)
	front(m - w * 0.5 + 0.02, m + w * 0.5 - 0.02, _h + 0.115, _h + 0.07 + w * 0.58, _dp * 0.5 + 0.031, Color(0.06, 0.07, 0.09, K.ENAMEL / 255.0))
	done()
	detail(true)
	if rng.randf() < 0.7:
		thing("microwave")
		soft(k + 0.06, _w - 0.04, _h, _h + 0.26, 0.06, _dp - 0.10, 0.01, WHITE if rng.randf() < 0.5 else BLACK)
		front(k + 0.09, _w - 0.18, _h + 0.04, _h + 0.22, _dp - 0.098, Color(0.10, 0.11, 0.12, K.ENAMEL / 255.0))
		done()
	elif rng.randf() < 0.7:
		_ice_bucket(k + 0.30, _h, _dp * 0.5)
	if rng.randf() < 0.6:
		thing("flyer")
		box(k * 0.80, k * 0.80 + 0.12, _h, _h + 0.006, _dp - 0.24, _dp - 0.05, _team(K.PAINT))
		done()
	detail(false)


func _ice_bucket(x: float, y: float, z: float) -> void:
	thing("ice_bucket")
	turned(x, z, [Vector2(0.0, y), Vector2(0.085, y), Vector2(0.10, y + 0.16), Vector2(0.095, y + 0.18), Vector2(0.03, y + 0.20), Vector2(0.0, y + 0.21)], 10, _tone(Color(0.30, 0.22, 0.17), K.LEATHER))
	done()
	for q in 2:
		thing("paper_cup")
		turned(x - 0.17 - q * 0.09, z + 0.04, [Vector2(0.0, y), Vector2(0.028, y), Vector2(0.036, y + 0.09)], 8, PAPER)
		done()


## A folding stand for a suitcase, sometimes with one that was left.
func _ho_luggage() -> void:
	for z: float in [0.05, _dp - 0.05]:
		rod(Vector3(0.05, 0.0, z), Vector3(_w - 0.05, 0.50, z), 0.014, St.CHROME, 5)
		rod(Vector3(_w - 0.05, 0.0, z), Vector3(0.05, 0.50, z), 0.014, St.CHROME, 5)
	for x: float in [0.05, _w - 0.05]:
		rod(Vector3(x, 0.50, 0.03), Vector3(x, 0.50, _dp - 0.03), 0.014, St.CHROME, 5)
	for q in 3:
		var z := lerpf(0.10, _dp - 0.14, q / 2.0)
		box(0.05, _w - 0.05, 0.495, 0.505, z, z + 0.04, BLACK, TOP | BOTTOM)
	if _d.has("lb"):
		var col: Color = _tone(St.pick(rng, [Color(0.16, 0.18, 0.24), Color(0.50, 0.12, 0.14), Color(0.20, 0.34, 0.36), Color(0.36, 0.25, 0.17), Color(0.62, 0.30, 0.46)]), K.PEBBLED)
		soft(0.02, _w - 0.02, 0.51, 0.75, 0.0, _dp, 0.03, col)
		detail(true)
		box(0.02, _w - 0.02, 0.625, 0.635, -0.002, _dp + 0.003, BLACK, SIDES)
		bar([Vector3(_w * 0.4, 0.64, _dp), Vector3(_w * 0.4, 0.66, _dp + 0.04), Vector3(_w * 0.6, 0.66, _dp + 0.04), Vector3(_w * 0.6, 0.64, _dp)], 0.010, BLACK, 5)
		detail(false)


## A shelf with a rail where the closet would be: hangers, an iron, a spare blanket.
func _ho_rail() -> void:
	var c := _wood()
	box(0, _w, _h - 0.03, _h, 0, _dp, c)
	for x: float in [0.0, _w - 0.025]:
		box(x, x + 0.025, _h - 0.32, _h - 0.03, 0, _dp * 0.8, c)
	rod(Vector3(0.02, _h - 0.14, _dp * 0.5), Vector3(_w - 0.02, _h - 0.14, _dp * 0.5), 0.012, St.CHROME, 6)
	detail(true)
	for q in rng.randi_range(3, 7):
		var x := rng.randf_range(0.08, _w - 0.08)
		bar([Vector3(x, _h - 0.13, _dp * 0.5), Vector3(x, _h - 0.20, _dp * 0.5), Vector3(x + 0.01, _h - 0.27, _dp * 0.5 - 0.19), Vector3(x, _h - 0.27, _dp * 0.5 + 0.19), Vector3(x, _h - 0.20, _dp * 0.5)], 0.007, BIRCH if q % 2 else BLACK, 4)
	thing("comforter")
	soft(0.06, 0.06 + minf(0.46, _w * 0.5), _h, _h + 0.15, 0.03, _dp - 0.03, 0.05, _tone(_taste().spread, _taste().skin) if not _taste().white else _tone(_taste().runner, K.KNIT))
	done()
	if rng.randf() < 0.7:
		thing("iron")
		soft(_w * 0.70, _w * 0.70 + 0.11, _h, _h + 0.05, 0.06, 0.30, 0.02, Color(0.80, 0.82, 0.84, K.STEEL / 255.0))
		bar([Vector3(_w * 0.70 + 0.055, _h + 0.05, 0.10), Vector3(_w * 0.70 + 0.055, _h + 0.12, 0.10), Vector3(_w * 0.70 + 0.055, _h + 0.12, 0.23), Vector3(_w * 0.70 + 0.055, _h + 0.05, 0.26)], 0.013, NAVY, 5)
		done()
	detail(false)


## The machine under the window that heats, cools and rattles.
func _ho_ptac() -> void:
	var c := Color(0.80, 0.77, 0.69, K.PLASTIC / 255.0)
	soft(0, _w, 0.05, _h, 0, _dp, 0.02, c)
	detail(true)
	for q in 9:
		var y := 0.09 + q * 0.024
		box(0.05, _w - 0.05, y, y + 0.010, _dp, _dp + 0.004, c.darkened(0.45), FRONT)
	for q in 14:
		var x := lerpf(0.05, _w * 0.68, q / 13.0)
		box(x, x + 0.022, _h, _h + 0.002, _dp * 0.30, _dp * 0.8, c.darkened(0.6), TOP)
	box(_w * 0.76, _w - 0.05, _h, _h + 0.003, _dp * 0.30, _dp * 0.8, c.darkened(0.3), TOP)
	for q in 2:
		turned(_w * 0.82 + q * 0.09, _dp * 0.55, [Vector2(0.024, _h), Vector2(0.022, _h + 0.02), Vector2(0.0, _h + 0.022)], 8, BLACK)
	detail(false)


func _ho_desk() -> void:
	var c := _wood()
	soft(0, _w, _h - 0.03, _h, 0, _dp, 0.006, c.lightened(0.05))
	box(_w - 0.40, _w - 0.02, 0.04, _h - 0.03, 0.02, _dp - 0.03, c)
	box(0.0, 0.03, 0, _h - 0.03, 0.02, _dp - 0.03, c)
	box(0.03, _w - 0.40, _h - 0.30, _h - 0.03, 0.02, 0.04, c.darkened(0.1))
	for q in 3:
		var y := lerpf(0.06, _h - 0.05, q / 3.0)
		box(_w - 0.38, _w - 0.04, y + 0.01, y + (_h - 0.11) / 3.0 - 0.01, _dp - 0.03, _dp - 0.014, c.lightened(0.06), FRONT | SIDES)
	detail(true)
	for q in 3:
		_ball(Vector3(_w - 0.21, lerpf(0.06, _h - 0.05, q / 3.0) + (_h - 0.11) / 6.0, _dp - 0.004), 0.013, BRASS)
	thing("desk_lamp")
	turned(0.16, 0.15, [Vector2(0.0, _h), Vector2(0.075, _h), Vector2(0.07, _h + 0.015), Vector2(0.012, _h + 0.02), Vector2(0.012, _h + 0.34)], 8, BRASS)
	turned(0.16, 0.15, [Vector2(0.12, _h + 0.30), Vector2(0.09, _h + 0.46)], 9, Color(0.93, 0.88, 0.76, K.CLOTH / 255.0))
	done()
	thing("notepad")
	box(_w * 0.48, _w * 0.48 + 0.11, _h, _h + 0.008, _dp - 0.26, _dp - 0.10, PAPER)
	done()
	if rng.randf() < 0.35:
		thing("coffee_maker")
		soft(_w - 0.30, _w - 0.12, _h, _h + 0.03, 0.06, 0.28, 0.008, BLACK)
		soft(_w - 0.30, _w - 0.12, _h + 0.03, _h + 0.27, 0.06, 0.14, 0.01, BLACK)
		soft(_w - 0.30, _w - 0.12, _h + 0.20, _h + 0.28, 0.06, 0.27, 0.01, BLACK)
		turned(_w - 0.21, 0.205, [Vector2(0.05, _h + 0.03), Vector2(0.062, _h + 0.09), Vector2(0.045, _h + 0.15)], 9, GLASS)
		done()
	detail(false)


# ------------------------------------------------------------------ the lobby

## The front desk: guests stand before its front, the clerk behind it.
func _ho_counter() -> void:
	var c := _wood()
	box(0, _w, 0.0, _h - 0.04, _dp - 0.12, _dp - 0.05, c)
	box(0, 0.05, 0.0, _h - 0.04, 0.0, _dp - 0.05, c)
	box(_w - 0.05, _w, 0.0, _h - 0.04, 0.0, _dp - 0.05, c)
	soft(-0.03, _w + 0.03, _h - 0.05, _h, _dp - 0.40, _dp + 0.02, 0.012, HO_STONE)
	soft(0.03, _w - 0.03, _h - 0.34, _h - 0.30, 0.04, _dp - 0.10, 0.006, c.lightened(0.06))
	box(0.05, _w - 0.05, 0.05, _h - 0.34, 0.06, _dp - 0.30, c.darkened(0.12), BACK | TOP)
	match int(_l.theme) % 3:
		0:
			for q in int(_w / 0.14):
				box(0.03 + q * 0.14, 0.12 + q * 0.14, 0.12, _h - 0.09, _dp - 0.05, _dp - 0.03, c.lightened(0.08), FRONT | SIDES)
		1:
			box(0.05, _w - 0.05, 0.14, _h - 0.12, _dp - 0.05, _dp - 0.03, HO_STONE.darkened(0.15), FRONT | SIDES | TOP)
		_:
			for q in maxi(2, roundi(_w / 0.8)):
				var n := maxi(2, roundi(_w / 0.8))
				box(_w * q / n + 0.06, _w * (q + 1) / n - 0.06, 0.14, _h - 0.14, _dp - 0.05, _dp - 0.03, _team(K.PAINT), FRONT | SIDES)
	box(0.0, _w, 0.0, 0.09, _dp - 0.05, _dp - 0.03, _team(K.ENAMEL), FRONT | TOP)
	var text := String(_l.site.n)
	_word(text, _w * 0.5, _h * 0.52, 0.13, _dp - 0.018, BRASS if Color(c).get_luminance() < 0.4 else _team(K.ENAMEL), _w * 0.8, 0.008)
	detail(true)
	for x: float in ([_w * 0.27, _w * 0.73] if _w > 2.3 else [_w * 0.32]):
		thing("monitor")
		soft(x - 0.25, x + 0.25, _h - 0.21, _h + 0.09, 0.32, 0.35, 0.006, BLACK)
		box(x - 0.03, x + 0.03, _h - 0.30, _h - 0.2, 0.34, 0.37, BLACK)
		done()
		thing("keyboard")
		soft(x - 0.21, x + 0.21, _h - 0.30, _h - 0.28, 0.10, 0.24, 0.004, BLACK)
		done()
	thing("desk_bell")
	turned(_w * 0.5, _dp - 0.15, [Vector2(0.055, _h), Vector2(0.05, _h + 0.02), Vector2(0.04, _h + 0.045), Vector2(0.0, _h + 0.06)], 10, BRASS)
	_ball(Vector3(_w * 0.5, _h + 0.066, _dp - 0.15), 0.009, BRASS)
	done()
	for q in rng.randi_range(1, 3):
		thing("room_key")
		inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(_w * (0.36 + 0.05 * q), _h, _dp - 0.24)), func(): _key_flat())
		done()
	thing("bowl")
	turned(_w * 0.88, _dp - 0.2, [Vector2(0.05, _h), Vector2(0.10, _h + 0.06), Vector2(0.09, _h + 0.055)], 10, WHITE)
	for q in 5:
		_ball(Vector3(_w * 0.88 + cos(q * 1.3) * 0.05, _h + 0.055, _dp - 0.2 + sin(q * 1.3) * 0.05), 0.016, _tone(BRIGHT[q % BRIGHT.size()], K.PLASTIC))
	done()
	thing("old_register")
	soft(_w * 0.08, _w * 0.08 + 0.26, _h, _h + 0.02, _dp - 0.33, _dp - 0.12, 0.004, Color(0.34, 0.12, 0.12, K.LEATHER / 255.0))
	box(_w * 0.08 + 0.01, _w * 0.08 + 0.25, _h + 0.02, _h + 0.026, _dp - 0.32, _dp - 0.13, PAPER, TOP | SIDES)
	done()
	detail(false)


## A room key on a plastic tag, lying down.
func _key_flat() -> void:
	box(-0.035, 0.035, 0.0, 0.006, -0.02, 0.05, _team(K.PLASTIC))
	box(-0.006, 0.006, 0.0, 0.005, 0.05, 0.10, BRASS)
	turned(0.0, 0.06, [Vector2(0.014, 0.0), Vector2(0.014, 0.005), Vector2(0.0, 0.005)], 7, BRASS)


## Hooks with the keys of the rooms, behind the desk.
func _ho_keys() -> void:
	var c := _wood()
	soft(0, _w, 0, _h, 0, 0.025, 0.006, c)
	var cols := int(_w / 0.11)
	var rows := int((_h - 0.10) / 0.14)
	_word("ROOM KEYS", _w * 0.5, _h - 0.075, 0.045, 0.028, BRASS, _w * 0.8)
	detail(true)
	var left_ := 14
	for r in rows:
		for q in cols:
			var x := _w * (q + 0.5) / cols
			var y := _h - 0.13 - r * 0.14
			rod(Vector3(x, y, 0.02), Vector3(x, y, 0.045), 0.004, BRASS, 4)
			if rng.randf() < 0.55:
				var one := left_ > 0
				left_ -= 1
				if one:
					thing("room_key")
				box(x - 0.022, x + 0.022, y - 0.10, y - 0.035, 0.030, 0.037, _team(K.PLASTIC))
				box(x - 0.005, x + 0.005, y - 0.05, y, 0.036, 0.041, BRASS)
				if one:
					done()
	detail(false)


func _ho_name() -> void:
	_word(String(_l.site.n), _w * 0.5, 0.0, _h, _dp, BRASS if int(_l.theme) % 3 == 0 else _team(K.ENAMEL), _w, _dp - 0.005)


## Leaflets of all the sights nearby.
func _ho_leaflets() -> void:
	var c := _wood()
	box(0, 0.025, 0, _h, 0, _dp, c)
	box(_w - 0.025, _w, 0, _h, 0, _dp, c)
	box(0.025, _w - 0.025, 0.05, _h, 0, 0.02, c)
	_word("SEE MICHIGAN", _w * 0.5, _h - 0.09, 0.055, 0.025, _tone(Color(0.94, 0.92, 0.86), K.ENAMEL), _w - 0.10)
	var rows := 5
	var cols := int((_w - 0.06) / 0.115)
	var left_ := 16
	for r in rows:
		var y := 0.10 + r * (_h - 0.36) / (rows - 1) * 0.94
		var z := lerpf(_dp - 0.10, 0.06, float(r) / (rows - 1))
		box(0.025, _w - 0.025, y, y + 0.02, 0.02, z + 0.06, c)
		box(0.025, _w - 0.025, y, y + 0.07, z + 0.05, z + 0.06, c.lightened(0.05))
		detail(true)
		for q in cols:
			if rng.randf() < 0.85:
				var x := 0.035 + q * (_w - 0.07) / cols
				var one := left_ > 0
				left_ -= 1
				if one:
					thing("flyer")
				var col: Color = _tone(Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.8), rng.randf_range(0.5, 0.95)), K.PAINT)
				inside(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(x, y + 0.022, z + 0.02)), func():
					box(0, 0.10, 0, 0.21, 0, 0.018, col)
					box(0.012, 0.088, 0.145, 0.165, 0.018, 0.019, PAPER, FRONT)
					box(0.012, 0.070, 0.12, 0.13, 0.018, 0.019, PAPER, FRONT))
				if one:
					done()
		detail(false)


## A fireplace of field stone up to the ceiling.
func _ho_fire() -> void:
	var s := Color(0.55, 0.52, 0.47, K.PEBBLED / 255.0)
	box(0, _w, 0, 0.26, 0, _dp, s.darkened(0.12))
	bump(0, _w, 0, 0.26, 0, _dp)
	var a := _w * 0.5 - 0.55
	var b := _w * 0.5 + 0.55
	var z := _dp - 0.42
	box(0.10, a, 0.26, _h, 0, z, s)
	box(b, _w - 0.10, 0.26, _h, 0, z, s)
	box(a, b, 1.05, _h, 0, z, s)
	bump(0.10, _w - 0.10, 0.26, minf(_h, 2.3), 0, z)
	front(a, b, 0.26, 1.05, 0.03, Color(0.05, 0.05, 0.05, K.PAINT / 255.0))
	# Stones stick out here and there.
	for q in 26:
		var x := rng.randf_range(0.14, _w - 0.42)
		var y := rng.randf_range(0.30, _h - 0.25)
		var w := rng.randf_range(0.16, 0.30)
		if y < 1.10 and x + w > a - 0.02 and x < b + 0.02:
			continue
		soft(x, x + w, y, y + rng.randf_range(0.10, 0.18), z - 0.02, z + rng.randf_range(0.015, 0.035), 0.012, s.lightened(rng.randf_range(-0.10, 0.12)))
	soft(0.02, _w - 0.02, 1.28, 1.38, z - 0.05, z + 0.22, 0.015, Color(0.34, 0.22, 0.14, K.OLD_WOOD / 255.0))
	for q in 3:
		rod(Vector3(a + 0.18, 0.36 + (0.10 if q == 1 else 0.0), z * 0.45 + (q - 1) * 0.10), Vector3(b - 0.18, 0.36 + (0.10 if q == 1 else 0.0), z * 0.45 + (1 - q) * 0.04), 0.055, Color(0.30, 0.20, 0.13, K.OLD_WOOD / 255.0), 7)
	detail(true)
	for q in 5:
		rod(Vector3(a + 0.14 + q * 0.20, 0.27, z - 0.10), Vector3(a + 0.14 + q * 0.20, 0.44, z - 0.10), 0.010, BLACK, 5)
	for x: float in [_w * 0.18, _w * 0.82]:
		thing("candlestick")
		turned(x, z + 0.08, [Vector2(0.05, 1.38), Vector2(0.02, 1.40), Vector2(0.02, 1.52), Vector2(0.035, 1.53)], 8, BRASS)
		turned(x, z + 0.08, [Vector2(0.014, 1.53), Vector2(0.014, 1.68), Vector2(0.0, 1.69)], 6, PAPER)
		done()
	detail(false)
	# A pair of old skis and a paddle over the mantel.
	for q in 2:
		inside(Transform3D(Basis(Vector3.BACK, 0.5 - q * 1.0), Vector3(_w * 0.5, 1.95, z + 0.03 + q * 0.02)), func(): soft(-0.05, 0.05, -0.62, 0.62, 0, 0.015, 0.006, Color(0.66, 0.44, 0.24, K.PINE / 255.0) if q else REDDISH))


## Signs in capital letters: what the design's "text" says, one of them.
func _ho_sign() -> void:
	var lines: Array = St.pick(rng, _d.text)
	soft(0, _w, 0, _h, 0, _dp, 0.004, _team(K.ENAMEL) if not _d.has("plate") else PAPER)
	var ink := _tone(_l.get("ink", Color.WHITE), K.PAINT) if not _d.has("plate") else _tone(Color(0.12, 0.12, 0.14), K.PAINT)
	var n := lines.size()
	var high := (_h - 0.05) / n
	for q in n:
		_word(lines[q], _w * 0.5, _h - 0.025 - (q + 0.82) * high, high * 0.60, _dp + 0.002, ink, _w - 0.05)


# ------------------------------------------------------------------ breakfast

func _ho_buffet() -> void:
	var c := _wood()
	_cabinet(0, _w, _h - 0.04, _dp - 0.03, c, maxi(2, roundi(_w / 0.55)))
	soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp, 0.008, HO_STONE)
	box(0, _w, _h, _h + 0.45, 0, 0.012, POOL_TILE.lerp(Color(0.85, 0.82, 0.74), 0.8), FRONT | TOP)
	detail(true)
	# Coffee, juice, cereal in tall cylinders, the iron that beeps, fruit, muffins under glass.
	for q in 2:
		thing("coffee_urn")
		turned(0.20 + q * 0.27, 0.24, [Vector2(0.10, _h), Vector2(0.11, _h + 0.05), Vector2(0.11, _h + 0.36), Vector2(0.05, _h + 0.43), Vector2(0.0, _h + 0.44)], 12, STEEL)
		box(0.185 + q * 0.27, 0.215 + q * 0.27, _h + 0.08, _h + 0.12, 0.34, 0.40, BLACK)
		done()
	for q in 3:
		thing("cereal")
		var x := 0.76 + q * 0.21
		turned(x, 0.20, [Vector2(0.07, _h), Vector2(0.07, _h + 0.03), Vector2(0.03, _h + 0.10), Vector2(0.03, _h + 0.13)], 9, BLACK)
		turned(x, 0.20, [Vector2(0.075, _h + 0.14), Vector2(0.075, _h + 0.42), Vector2(0.0, _h + 0.44)], 10, _tone([Color(0.86, 0.60, 0.26), Color(0.90, 0.42, 0.50), Color(0.66, 0.42, 0.22)][q], K.CONFETTI))
		done()
	var x := 1.52
	thing("waffle_iron")
	turned(x, 0.27, [Vector2(0.0, _h), Vector2(0.14, _h), Vector2(0.14, _h + 0.02), Vector2(0.03, _h + 0.04), Vector2(0.03, _h + 0.12)], 10, BLACK)
	turned(x, 0.27, [Vector2(0.0, _h + 0.12), Vector2(0.12, _h + 0.12), Vector2(0.13, _h + 0.16), Vector2(0.12, _h + 0.20), Vector2(0.0, _h + 0.20)], 12, STEEL)
	rod(Vector3(x, _h + 0.17, 0.38), Vector3(x, _h + 0.17, 0.50), 0.016, BLACK, 6)
	done()
	thing("toaster")
	soft(x + 0.24, x + 0.52, _h, _h + 0.20, 0.12, 0.34, 0.03, STEEL)
	for q in 2:
		box(x + 0.28, x + 0.48, _h + 0.20, _h + 0.202, 0.17 + q * 0.08, 0.20 + q * 0.08, BLACK, TOP)
	done()
	if _w > 2.5:
		thing("bowl")
		turned(2.28, 0.28, [Vector2(0.06, _h), Vector2(0.15, _h + 0.08), Vector2(0.14, _h + 0.07)], 12, WHITE)
		done()
		for q in 6:
			thing(["apple", "orange", "banana"][q % 3] if q % 3 < 2 else "apple")
			_ball(Vector3(2.28 + cos(q * 1.05) * 0.075, _h + 0.085 + (q % 2) * 0.03, 0.28 + sin(q * 1.05) * 0.075), 0.038, _tone([Color(0.76, 0.16, 0.12), Color(0.94, 0.55, 0.12), Color(0.54, 0.70, 0.22)][q % 3], K.ENAMEL))
			done()
	if _w > 2.8:
		for q in 6:
			thing("muffin")
			var p := Vector2(2.58 + (q % 3) * 0.09, 0.22 + (q / 3) * 0.10)
			turned(p.x, p.y, [Vector2(0.026, _h), Vector2(0.034, _h + 0.04), Vector2(0.042, _h + 0.055), Vector2(0.02, _h + 0.08), Vector2(0.0, _h + 0.082)], 8, _tone([Color(0.62, 0.40, 0.20), Color(0.40, 0.26, 0.16)][q % 2], K.CORK))
			done()
	detail(false)


## A table for four, with a cloth in better places.
func _ho_table() -> void:
	var c := _wood()
	if _d.has("cloth"):
		soft(0, _w, _h - 0.24, _h, 0, _dp, 0.02, LINEN if int(_l.theme) % 2 else _tone(_taste().runner, K.CLOTH))
		box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.03, _h - 0.2, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, BLACK, SIDES)
	else:
		soft(0, _w, _h - 0.035, _h, 0, _dp, 0.012, c)
		rod(Vector3(_w * 0.5, 0.03, _dp * 0.5), Vector3(_w * 0.5, _h - 0.03, _dp * 0.5), 0.04, BLACK, 8)
	for s: float in [-1.0, 1.0]:
		box(_w * 0.5 - 0.30, _w * 0.5 + 0.30, 0.0, 0.035, _dp * 0.5 - 0.035, _dp * 0.5 + 0.035, BLACK)
		box(_w * 0.5 - 0.035, _w * 0.5 + 0.035, 0.0, 0.034, _dp * 0.5 - 0.30, _dp * 0.5 + 0.30, BLACK)
	detail(true)
	if _d.has("cloth"):
		thing("candlestick")
		turned(_w * 0.5, _dp * 0.5, [Vector2(0.04, _h), Vector2(0.045, _h + 0.07), Vector2(0.03, _h + 0.08)], 8, GLASS)
		turned(_w * 0.5, _dp * 0.5, [Vector2(0.02, _h + 0.005), Vector2(0.02, _h + 0.05), Vector2(0.0, _h + 0.055)], 6, PAPER)
		done()
		for q in 4:
			if rng.randf() < 0.7:
				var a := TAU * q / 4.0
				thing("plate")
				turned(_w * 0.5 + cos(a) * _w * 0.33, _dp * 0.5 + sin(a) * _dp * 0.33, [Vector2(0.06, _h), Vector2(0.115, _h + 0.014), Vector2(0.0, _h + 0.006)], 12, WHITE)
				done()
	else:
		thing("napkins")
		box(_w * 0.5 - 0.06, _w * 0.5 + 0.06, _h, _h + 0.11, _dp * 0.5 - 0.03, _dp * 0.5 + 0.03, STEEL)
		box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h + 0.02, _h + 0.10, _dp * 0.5 - 0.031, _dp * 0.5 + 0.031, PAPER, FRONT | BACK)
		done()
	detail(false)


## The bar, its shelves on the wall behind it.
func _ho_bar() -> void:
	var c := _wood()
	_cabinet(0, _w, 0.92, 0.42, c, maxi(2, roundi(_w / 0.6)))
	soft(0, _w, 0.92, 0.95, 0, 0.45, 0.006, HO_STONE)
	front(0.05, _w - 0.05, 1.0, _h, 0.012, Color(0.34, 0.40, 0.42, K.ENAMEL / 255.0))
	box(0, 0.05, 0.95, _h, 0, 0.24, c)
	box(_w - 0.05, _w, 0.95, _h, 0, 0.24, c)
	soft(-0.02, _w + 0.02, _h - 0.05, _h, 0, 0.28, 0.01, c.lightened(0.05))
	for y: float in [1.30, 1.62]:
		box(0.05, _w - 0.05, y, y + 0.025, 0.012, 0.20, c)
	# The counter, its rail for the feet.
	var z0 := _dp - 0.62
	box(0, _w, 0, _h * 0.5, z0 + 0.14, z0 + 0.20, c)
	bump(0, _w, 0, 1.09, z0, _dp - 0.02)
	bump(0, _w, 0, _h, 0, 0.45)
	box(0, _w, _h * 0.5 - 0.02, 1.05, z0 + 0.14, z0 + 0.20, c)
	soft(-0.02, _w + 0.02, 1.05, 1.10, z0, _dp, 0.015, c.darkened(0.25))
	for q in maxi(2, roundi(_w / 0.7)):
		var n := maxi(2, roundi(_w / 0.7))
		box(_w * q / n + 0.06, _w * (q + 1) / n - 0.06, 0.16, 0.96, z0 + 0.20, z0 + 0.22, c.lightened(0.07), FRONT | SIDES)
	rod(Vector3(0.05, 0.16, z0 + 0.38), Vector3(_w - 0.05, 0.16, z0 + 0.38), 0.022, BRASS, 6)
	detail(true)
	var tints := [Color(0.40, 0.22, 0.08), Color(0.16, 0.32, 0.16), Color(0.80, 0.82, 0.80), Color(0.60, 0.36, 0.10), Color(0.42, 0.08, 0.10), Color(0.16, 0.26, 0.46)]
	var left_ := 16
	for y: float in [0.95, 1.325, 1.645]:
		var x := 0.12
		while x < _w - 0.12:
			if rng.randf() < 0.74:
				var one := left_ > 0 and rng.randf() < 0.6
				if one:
					left_ -= 1
					thing("liquor")
				var h := rng.randf_range(0.20, 0.26)
				turned(x, 0.11, [Vector2(0.0, y), Vector2(0.036, y), Vector2(0.036, y + h * 0.6), Vector2(0.013, y + h * 0.78), Vector2(0.014, y + h)], 7, _tone(tints[rng.randi() % tints.size()], K.ENAMEL))
				if one:
					done()
			x += rng.randf_range(0.09, 0.13)
	for q in 3:
		thing("glass_tumbler")
		turned(_w * (0.3 + 0.2 * q), _dp - 0.25, [Vector2(0.03, 1.10), Vector2(0.036, 1.19), Vector2(0.032, 1.185)], 8, GLASS)
		done()
	# Taps.
	soft(_w * 0.5 - 0.16, _w * 0.5 + 0.16, 1.34, 1.40, z0 + 0.10, z0 + 0.17, 0.01, STEEL)
	rod(Vector3(_w * 0.5, 1.10, z0 + 0.135), Vector3(_w * 0.5, 1.35, z0 + 0.135), 0.03, STEEL, 8)
	for q in 3:
		box(_w * 0.5 - 0.115 + q * 0.10, _w * 0.5 - 0.085 + q * 0.10, 1.40, 1.55, z0 + 0.12, z0 + 0.15, _tone(BRIGHT[q], K.ENAMEL))
	detail(false)


# ------------------------------------------------------------------ housekeeping

func _ho_ice() -> void:
	var c := Color(0.78, 0.80, 0.81, K.STEEL / 255.0)
	soft(0, _w, 0.08, _h, 0, _dp - 0.02, 0.015, c)
	box(0.03, _w - 0.03, 0, 0.08, 0.05, _dp - 0.08, BLACK, SIDES)
	box(0.10, _w - 0.10, 0.66, 1.10, _dp - 0.021, _dp - 0.018, BLACK, FRONT)
	box(0.14, _w - 0.14, 0.62, 0.66, _dp - 0.10, _dp + 0.02, STEEL)
	soft(_w * 0.5 - 0.09, _w * 0.5 + 0.09, 0.98, 1.10, _dp - 0.08, _dp, 0.01, BLACK)
	box(0.06, _w - 0.06, 1.18, _h - 0.08, _dp - 0.02, _dp - 0.012, _tone(Color(0.16, 0.40, 0.70), K.ENAMEL), FRONT | SIDES)
	_word("ICE", _w * 0.5, 1.18 + (_h - 1.26) * 0.28, (_h - 1.26) * 0.5, _dp - 0.008, WHITE, _w - 0.24, 0.006)


## The cart of whoever makes the rooms: towels, paper, little soaps, a sack for the laundry.
func _ho_cart() -> void:
	_casters(0.10, 0.07)
	var c := Color(0.60, 0.55, 0.47, K.PLASTIC / 255.0)
	for y: float in [0.16, 0.52, _h - 0.03]:
		box(0.30, _w - 0.02, y, y + 0.03, 0.02, _dp - 0.02, c)
	for x: float in [0.30, _w - 0.05]:
		box(x, x + 0.03, 0.16, _h, 0.02, _dp - 0.02, c)
	box(0.33, _w - 0.05, 0.16, _h, 0.02, 0.04, c)
	soft(0.0, 0.29, 0.22, _h - 0.04, 0.05, _dp - 0.05, 0.04, _tone(Color(0.28, 0.34, 0.46), K.CLOTH))
	detail(true)
	for r in 2:
		for q in 3:
			thing("towels")
			var x := 0.36 + q * (_w - 0.44) / 3.0
			for k in 4:
				soft(x, x + (_w - 0.50) / 3.0, 0.19 + r * 0.36 + k * 0.06, 0.245 + r * 0.36 + k * 0.06, 0.06, _dp - 0.06, 0.02, LINEN.darkened(0.03 * (k % 2)))
			done()
	for q in 4:
		thing("toilet_paper")
		turned(0.42 + q * 0.12, 0.16, [Vector2(0.05, _h), Vector2(0.05, _h + 0.10), Vector2(0.018, _h + 0.10)], 9, PAPER)
		done()
	thing("soap_box")
	soft(0.42, 0.66, _h, _h + 0.07, _dp - 0.22, _dp - 0.06, 0.008, _team(K.PLASTIC))
	for q in 5:
		box(0.435 + q * 0.043, 0.47 + q * 0.043, _h + 0.07, _h + 0.085, _dp - 0.20, _dp - 0.08, PAPER)
	done()
	thing("spray_cleaner")
	turned(_w - 0.14, _dp - 0.14, [Vector2(0.0, _h), Vector2(0.04, _h), Vector2(0.04, _h + 0.14), Vector2(0.015, _h + 0.19)], 8, _tone(Color(0.24, 0.56, 0.72), K.PLASTIC))
	box(_w - 0.155, _w - 0.125, _h + 0.19, _h + 0.225, _dp - 0.18, _dp - 0.10, REDDISH)
	done()
	detail(false)
	bar([Vector3(_w - 0.02, _h - 0.12, 0.08), Vector3(_w + 0.05, _h - 0.05, 0.08), Vector3(_w + 0.05, _h - 0.05, _dp - 0.08), Vector3(_w - 0.02, _h - 0.12, _dp - 0.08)], 0.014, STEEL, 6)


## Shelves in the bathroom, or over the toilet, with towels rolled up.
func _ho_towels() -> void:
	for y: float in [0.0, _h - 0.02]:
		for z: float in [0.03, _dp - 0.02]:
			rod(Vector3(0, y + 0.01, z), Vector3(_w, y + 0.01, z), 0.009, St.CHROME, 5)
	for x: float in [0.0, _w]:
		box(x - 0.008, x + 0.008, -0.03, _h + 0.02, 0, _dp, St.CHROME)
	detail(true)
	for q in 3:
		thing("towels")
		var x := _w * (q + 0.5) / 3.0
		soft(x - _w * 0.15, x + _w * 0.15, 0.02, 0.15, 0.02, _dp - 0.01, 0.05, LINEN)
		done()
	detail(false)


# ------------------------------------------------------------------ pools

func _ho_lounger() -> void:
	var c := WHITE
	for x: float in [0.03, _w - 0.03]:
		bar([Vector3(x, 0.0, 0.30), Vector3(x, 0.30, 0.34), Vector3(x, 0.30, _dp - 0.20), Vector3(x, 0.0, _dp - 0.14)], 0.018, c, 5)
	box(0.03, _w - 0.03, 0.30, 0.33, 0.62, _dp - 0.06, _team(K.STRIPED))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, 0.32, 0.64)), func(): box(0.03, _w - 0.03, -0.015, 0.015, -0.74, 0.0, _team(K.STRIPED)))
	if rng.randf() < 0.4:
		detail(true)
		thing("towels")
		soft(0.10, _w - 0.10, 0.33, 0.39, _dp - 0.48, _dp - 0.20, 0.02, LINEN)
		done()
		detail(false)


## A pool behind a raised edge of tiles, with steps out of it.
func _ho_pool() -> void:
	const RIM := 0.36
	for e: Array in [[0.0, _w, 0.0, RIM], [0.0, _w, _dp - RIM, _dp], [0.0, RIM, RIM, _dp - RIM], [_w - RIM, _w, RIM, _dp - RIM]]:
		box(e[0], e[1], 0, _h - 0.04, e[2], e[3], POOL_TILE, SIDES)
		box(e[0], e[1], _h - 0.04, _h, e[2], e[3], Color(0.86, 0.84, 0.78, K.TERRAZZO / 255.0), SIDES | TOP)
		bump(e[0], e[1], 0, _h, e[2], e[3])
	flat(RIM, _w - RIM, RIM, _dp - RIM, _h - 0.09, WATER)
	bump(RIM, _w - RIM, 0, 0.06, RIM, _dp - RIM)
	# Steps in one corner, with rails.
	for q in 3:
		box(_w - RIM - 0.32 * (q + 1), _w - RIM - 0.32 * q, 0.0, _h - 0.10 - 0.10 * q, RIM, RIM + 1.1, POOL_TILE.lightened(0.2), SIDES | TOP)
	for z: float in [RIM + 0.06, RIM + 1.06]:
		bar([Vector3(_w - 0.12, _h, z), Vector3(_w - 0.14, _h + 0.72, z), Vector3(_w - 0.50, _h + 0.76, z), Vector3(_w - 1.15, _h + 0.30, z), Vector3(_w - 1.20, 0.05, z)], 0.02, St.CHROME, 6)
	# Outside, too, where the edge is high.
	if _h > 0.3:
		box(_w, _w + 0.30, 0, _h * 0.5, RIM, RIM + 1.1, POOL_TILE, SIDES | TOP)
		bump(_w, _w + 0.30, 0, _h * 0.5, RIM, RIM + 1.1)
	detail(true)
	# Depth marks nobody reads.
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.3, 0, _dp)), func(): _word("4 FT", 0.0, _h * 0.30, _h * 0.34, 0.004, NAVY, 0.6))
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.7, 0, _dp)), func(): _word("NO DIVING", 0.0, _h * 0.30, _h * 0.34, 0.004, REDDISH, 1.4))
	# Somebody's swim ring.
	thing("swim_ring")
	var p := Vector3(_w * rng.randf_range(0.35, 0.6), _h - 0.05, _dp * rng.randf_range(0.4, 0.65))
	var pts := []
	for q in 13:
		pts.append(p + Vector3(cos(TAU * q / 12.0), 0, sin(TAU * q / 12.0)) * 0.30)
	bar(pts, 0.09, _tone(BRIGHT[rng.randi() % BRIGHT.size()], K.PLASTIC), 7)
	done()
	detail(false)


func _ho_tub() -> void:
	var c := Vector2(_w * 0.5, _dp * 0.5)
	turned(c.x, c.y, [Vector2(_w * 0.5, 0.0), Vector2(_w * 0.5, _h - 0.05)], 12, POOL_TILE)
	turned(c.x, c.y, [Vector2(_w * 0.5 + 0.01, _h - 0.05), Vector2(_w * 0.5 + 0.01, _h), Vector2(_w * 0.5 - 0.30, _h), Vector2(_w * 0.5 - 0.30, _h - 0.35)], 12, Color(0.86, 0.84, 0.78, K.TERRAZZO / 255.0))
	turned(c.x, c.y, [Vector2(_w * 0.5 - 0.29, _h - 0.10), Vector2(0.0, _h - 0.10)], 12, WATER.lightened(0.1))
	bump(0.15, _w - 0.15, 0, _h, 0.15, _dp - 0.15)
	detail(true)
	for q in 22:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (_w * 0.5 - 0.36)
		_ball(Vector3(c.x + cos(a) * r, _h - 0.10, c.y + sin(a) * r), rng.randf_range(0.02, 0.05), PAPER)
	detail(false)


## A tower with stairs and a flume that goes round and down into its own basin.
func _ho_slide() -> void:
	var top := _h - 1.3
	var a := 1.7
	var col: Color = _tone(FLUME[int(_l.theme) % 4], K.PLASTIC)
	var frame := _tone(Color(0.30, 0.42, 0.52), K.STEEL)
	# The platform over the back left corner.
	box(0, a, top - 0.12, top, 0, a, Color(0.62, 0.48, 0.32, K.PLANKS / 255.0))
	bump(0, a, top - 0.12, top, 0, a)
	for p: Vector2 in [Vector2(0.08, 0.08), Vector2(a - 0.08, 0.08), Vector2(0.08, a - 0.08), Vector2(a - 0.08, a - 0.08)]:
		rod(Vector3(p.x, 0, p.y), Vector3(p.x, _h - 0.15, p.y), 0.07, frame, 8)
		bump(p.x - 0.07, p.x + 0.07, 0, _h - 0.2, p.y - 0.07, p.y + 0.07)
	# A roof like a tent.
	for q in 4:
		var c: Array = [Vector3(-0.15, _h - 0.35, -0.15), Vector3(a + 0.15, _h - 0.35, -0.15), Vector3(a + 0.15, _h - 0.35, a + 0.15), Vector3(-0.15, _h - 0.35, a + 0.15)]
		var m := Vector3(a * 0.5, _h, a * 0.5)
		var p0: Vector3 = c[(q + 1) % 4]
		var p1: Vector3 = c[q]
		var n := (p1 - p0).cross(m - p0).normalized()
		var tint := _team(K.STRIPED) if q % 2 else _second(K.STRIPED)
		quad(p0, p1, m, m, n if n.y > 0.0 else -n, tint, Vector2(0, 0), Vector2(a, 0), Vector2(a * 0.5, a), Vector2(a * 0.5, a))
		quad(p1, p0, m, m, -n if n.y > 0.0 else n, tint, Vector2(0, 0), Vector2(a, 0), Vector2(a * 0.5, a), Vector2(a * 0.5, a))
	# Stairs along the left side, from the front to the platform.
	var steps := maxi(4, ceili(top / 0.21))
	var run := minf(_dp - a - 0.4, steps * 0.30)
	for q in steps:
		var z := a + run * (1.0 - float(q + 1) / steps)
		box(0.12, 1.02, top * (q + 0.0) / steps, top * (q + 1.0) / steps - 0.0, z, z + run / steps + 0.03, frame.lightened(0.2), TOP | FRONT)
	for x: float in [0.10, 1.04]:
		bar([Vector3(x, 0.95, a + run), Vector3(x, top + 0.95, a)], 0.022, frame, 5)
		for q in 5:
			var f := q / 4.0
			rod(Vector3(x, top * (1.0 - f), a + run * f), Vector3(x, top * (1.0 - f) + 0.95, a + run * f), 0.018, frame, 5)
		for v: Vector3 in [Vector3(x, 0, a + run), Vector3(x, top, a), Vector3(x, top + 0.95, a), Vector3(x, 0, a + run), Vector3(x, top + 0.95, a), Vector3(x, 0.95, a + run)]:
			solid.append(at * v)
	for v: Vector3 in [Vector3(0.12, 0, a + run), Vector3(1.02, 0, a + run), Vector3(1.02, top, a), Vector3(0.12, 0, a + run), Vector3(1.02, top, a), Vector3(0.12, top, a)]:
		solid.append(at * v)
	# Rails round the platform.
	for e: Array in [[Vector3(0.05, 0, 0.05), Vector3(a - 0.05, 0, 0.05)], [Vector3(0.05, 0, 0.05), Vector3(0.05, 0, a - 0.05)], [Vector3(1.05, 0, a - 0.05), Vector3(a - 0.05, 0, a - 0.05)]]:
		for y: float in [0.5, 0.95]:
			rod(e[0] + Vector3(0, top + y, 0), e[1] + Vector3(0, top + y, 0), 0.02, frame, 5)
		bump(minf(e[0].x, e[1].x) - 0.02, maxf(e[0].x, e[1].x) + 0.02, top, top + 0.95, minf(e[0].z, e[1].z) - 0.02, maxf(e[0].z, e[1].z) + 0.02)
	# The flume: out to the right, round, and into the basin at the front.
	var r := 0.42
	var line := [Vector3(a - 0.1, top + 0.02, a * 0.5)]
	var far := _w - 0.65
	var wide := minf(1.5, (_dp - 3.0) * 0.32)
	line.append(Vector3(far - wide, top * 0.80, a * 0.5))
	for q in 7:
		var g := -PI * 0.5 + PI * 0.5 * q / 6.0
		line.append(Vector3(far - wide + cos(g) * wide, top * (0.78 - 0.045 * q), a * 0.5 + wide + sin(g) * wide))
	line.append(Vector3(far, 0.62, _dp - 2.0))
	line.append(Vector3(far, 0.46, _dp - 1.45))
	for q in line.size() - 1:
		_flume(line[maxi(q - 1, 0)], line[q], line[q + 1], line[mini(q + 2, line.size() - 1)], r, col)
	for q in [1, 4, 7, 9]:
		if q < line.size():
			var p: Vector3 = line[q]
			if p.y > 0.7:
				rod(Vector3(p.x, 0, p.z), Vector3(p.x, p.y - r * 0.4, p.z), 0.06, frame, 7)
	# The basin.
	var x0 := maxf(far - 1.5, 1.3)
	for e: Array in [[x0, _w, _dp - 0.25, _dp], [x0, x0 + 0.25, _dp - 1.9, _dp - 0.25], [_w - 0.25, _w, _dp - 1.9, _dp - 0.25], [x0, _w, _dp - 2.1, _dp - 1.9]]:
		box(e[0], e[1], 0, 0.36, e[2], e[3], POOL_TILE, SIDES | TOP)
		bump(e[0], e[1], 0, 0.36, e[2], e[3])
	flat(x0 + 0.25, _w - 0.25, _dp - 1.9, _dp - 0.25, 0.28, WATER)


## One piece of a flume: half a pipe from a to b, open at the top. before and after: for its bends.
func _flume(before: Vector3, a: Vector3, b: Vector3, after: Vector3, r: float, col: Color) -> void:
	var side_at := func(p: Vector3, q: Vector3, s: Vector3) -> Vector3:
		var d := (q - p) + (s - q)
		return Vector3(-d.z, 0, d.x).normalized()
	var ra: Vector3 = side_at.call(before if before != a else a - (b - a), a, b)
	var rb: Vector3 = side_at.call(a, b, after if after != b else b + (b - a))
	const N := 6
	for q in N:
		var g0 := PI * q / N
		var g1 := PI * (q + 1) / N
		var p := []
		for g: float in [g0, g1]:
			p.append([a + ra * cos(g) * r + Vector3(0, r * 0.9 - sin(g) * r, 0), b + rb * cos(g) * r + Vector3(0, r * 0.9 - sin(g) * r, 0)])
		var n: Vector3 = (((p[1][0] as Vector3) - p[0][0]).cross((p[0][1] as Vector3) - p[0][0])).normalized()
		var up := ra * -cos((g0 + g1) * 0.5) + Vector3(0, sin((g0 + g1) * 0.5), 0)
		if n.dot(up) < 0.0:
			n = -n
		# Both sides of it.
		for way: float in [1.0, -1.0]:
			var c: Array = [p[0][0], p[0][1], p[1][1], p[1][0]]
			if ((c[1] - c[0]) as Vector3).cross(c[2] - c[0]).dot(n * way) < 0.0:
				c.reverse()
			quad(c[0], c[1], c[2], c[3], n * way, col if way > 0.0 else col.darkened(0.12), Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
		for v: Vector3 in [p[0][0], p[0][1], p[1][1], p[0][0], p[1][1], p[1][0]]:
			solid.append(at * v)


# ------------------------------------------------------------------ the casino

const REELS := [["7", Color(0.86, 0.12, 0.10)], ["BAR", Color(0.12, 0.12, 0.14)], ["$", Color(0.16, 0.52, 0.22)], ["X", Color(0.60, 0.20, 0.62)], ["O", Color(0.92, 0.50, 0.10)]]
const GAMES := ["LUCKY MOOSE", "MITTEN MILLIONS", "PASTY PAYDAY", "TRIPLE 7S", "YOOPER GOLD", "DEER CAMP CASH", "LAKE EFFECT", "CHERRY BOMB", "BIG FISH", "POTHOLE JACKPOT"]

## A row of slot machines, each with its stool.
func _ho_slots() -> void:
	var n := maxi(1, int(_w / 0.74))
	var w := _w / n
	var z := 0.62
	for q in n:
		var x0 := q * w + 0.02
		var x1 := (q + 1) * w - 0.02
		var m := (x0 + x1) * 0.5
		var hue: Color = _tone(Color.from_hsv(fposmod(float(_l.theme) * 0.13 + q * 0.37, 1.0), 0.72, 0.62), K.ENAMEL)
		box(x0, x1, 0.0, 0.76, 0.0, z, BLACK, FRONT | SIDES)
		soft(x0, x1, 0.74, 0.86, 0.0, z + 0.14, 0.02, hue)
		box(x0, x1, 0.86, _h - 0.38, 0.0, z - 0.14, hue.darkened(0.15), FRONT | SIDES)
		soft(x0 - 0.01, x1 + 0.01, _h - 0.40, _h, 0.0, z - 0.06, 0.03, hue)
		front(x0 + 0.04, x1 - 0.04, 0.92, _h - 0.44, z - 0.138, Color(0.96, 0.92, 0.78, K.PAINT / 255.0))
		front(x0 + 0.03, x1 - 0.03, _h - 0.35, _h - 0.05, z - 0.058, Color(0.10, 0.08, 0.16, K.ENAMEL / 255.0))
		front(x0 + 0.08, x1 - 0.08, 0.10, 0.66, z + 0.002, hue.darkened(0.3))
		bump(x0, x1, 0, _h, 0, z + 0.10)
		detail(true)
		var words := String(GAMES[(int(_l.theme) * 3 + q) % GAMES.size()]).split(" ")
		for k in words.size():
			_word(words[k], m, _h - 0.05 - (k + 1) * 0.30 / words.size() + 0.05 / words.size(), 0.20 / words.size(), z - 0.055, Color(1.0, 0.86, 0.36, K.AM_LAMP / 255.0), w - 0.14)
		for k in 3:
			var s: Array = REELS[rng.randi() % REELS.size()]
			var x := m + (k - 1) * (w - 0.14) / 3.0
			box(x - (w - 0.18) / 6.0, x + (w - 0.18) / 6.0, 0.98, _h - 0.52, z - 0.138, z - 0.134, PAPER, FRONT | SIDES)
			_word(s[0], x, 1.06, 0.15, z - 0.131, _tone(s[1], K.PAINT), (w - 0.24) / 3.0)
		for k in 5:
			var bx := lerpf(x0 + 0.08, x1 - 0.08, k / 4.0)
			box(bx - 0.03, bx + 0.03, 0.86, 0.878, z + 0.035, z + 0.085, _tone(BRIGHT[k], K.PLASTIC), FRONT | SIDES | TOP)
		if (int(_l.theme) + q) % 3 == 0:
			rod(Vector3(x1 + 0.0, 0.90, z * 0.6), Vector3(x1 + 0.0, 1.28, z * 0.6 + 0.10), 0.012, St.CHROME, 5)
			_ball(Vector3(x1, 1.30, z * 0.6 + 0.10), 0.030, REDDISH)
		detail(false)
		# The stool.
		var c := Vector2(m + rng.randf_range(-0.05, 0.05), z + 0.50)
		turned(c.x, c.y, [Vector2(0.20, 0.0), Vector2(0.18, 0.03), Vector2(0.03, 0.05), Vector2(0.03, 0.52)], 7, St.CHROME)
		turned(c.x, c.y, [Vector2(0.10, 0.52), Vector2(0.19, 0.55), Vector2(0.18, 0.62), Vector2(0.0, 0.63)], 8, _tone(Color(0.42, 0.10, 0.13), K.LEATHER))
		bump(c.x - 0.17, c.x + 0.17, 0, 0.62, c.y - 0.17, c.y + 0.17)


func _chips(x: float, z: float, n := 4) -> void:
	thing("poker_chips")
	for q in n:
		var h := 0.012 * rng.randi_range(2, 7)
		turned(x + (q % 2) * 0.045, z + (q / 2) * 0.045, [Vector2(0.02, _h), Vector2(0.02, _h + h), Vector2(0.0, _h + h)], 8, _tone([Color(0.76, 0.12, 0.12), Color(0.12, 0.30, 0.62), Color(0.12, 0.12, 0.13), Color(0.14, 0.46, 0.24)][q % 4], K.PLASTIC))
	done()


func _cards(x: float, z: float, n: int) -> void:
	thing("playing_cards")
	for q in n:
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3(x + q * 0.035, _h + 0.001 + q * 0.001, z)), func():
			box(-0.03, 0.03, 0, 0.001, -0.044, 0.044, PAPER, TOP)
			box(-0.012, 0.012, 0.0012, 0.0014, -0.014, 0.014, REDDISH if rng.randf() < 0.5 else BLACK, TOP))
	done()


## A half round table for blackjack: the dealer stands at the straight side in the back.
func _ho_cards() -> void:
	var c := Vector2(_w * 0.5, 0.30)
	var rim := _tone(Color(0.26, 0.15, 0.10), K.LEATHER)
	const N := 12
	var out_ := []
	var in_ := []
	for q in N + 1:
		var a := PI * q / N
		out_.append(Vector3(c.x + cos(a) * _w * 0.5, _h, c.y + sin(a) * 0.86))
		in_.append(Vector3(c.x + cos(a) * (_w * 0.5 - 0.09), _h, c.y + sin(a) * 0.77))
	for q in N:
		var m: Vector3 = ((out_[q] + out_[q + 1]) * 0.5 - Vector3(c.x, _h, c.y)).normalized()
		quad(in_[q + 1], in_[q], out_[q], out_[q + 1], Vector3.UP, rim, Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
		quad(out_[q + 1] - Vector3(0, 0.12, 0), out_[q] - Vector3(0, 0.12, 0), out_[q], out_[q + 1], m, rim.darkened(0.2), Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1))
		quad(Vector3(c.x, _h - 0.004, c.y), in_[q] - Vector3(0, 0.004, 0), in_[q + 1] - Vector3(0, 0.004, 0), in_[q + 1] - Vector3(0, 0.004, 0), Vector3.UP, FELT, Vector2(c.x, c.y), Vector2(in_[q].x, in_[q].z), Vector2(in_[q + 1].x, in_[q + 1].z), Vector2(in_[q + 1].x, in_[q + 1].z))
	box(c.x - _w * 0.5, c.x + _w * 0.5, _h - 0.12, _h, c.y - 0.06, c.y, rim)
	box(c.x - 0.22, c.x + 0.22, 0.0, _h - 0.10, c.y + 0.12, c.y + 0.46, _wood(), SIDES)
	bump(0.05, _w - 0.05, 0, _h, c.y - 0.06, c.y + 0.62)
	detail(true)
	box(c.x - 0.36, c.x + 0.36, _h, _h + 0.02, c.y + 0.02, c.y + 0.13, BLACK)
	for q in 6:
		_chips(c.x - 0.32 + q * 0.11, c.y + 0.05, 2)
	for q in 5:
		var a := PI * (0.14 + 0.18 * q)
		var p := Vector2(c.x + cos(a) * _w * 0.33, c.y + sin(a) * 0.54)
		turned(p.x, p.y, [Vector2(0.075, _h - 0.002), Vector2(0.068, _h - 0.0015)], 12, _tone(Color(0.90, 0.84, 0.56), K.PAINT))
		if rng.randf() < 0.6:
			_cards(p.x - 0.02, p.y - 0.10, 2)
		if rng.randf() < 0.5:
			_chips(p.x, p.y, rng.randi_range(1, 4))
	_cards(c.x - 0.08, c.y + 0.24, 4)
	detail(false)
	for q in 5:
		var a := PI * (0.12 + 0.19 * q)
		var p := Vector2(c.x + cos(a) * (_w * 0.5 + 0.18), c.y + sin(a) * 1.08)
		if p.y < 0.35 or p.x < 0.05 or p.x > _w - 0.05:
			p.x = clampf(p.x, 0.20, _w - 0.20)
		turned(p.x, p.y, [Vector2(0.19, 0.0), Vector2(0.17, 0.03), Vector2(0.03, 0.05), Vector2(0.03, 0.60)], 8, St.CHROME)
		turned(p.x, p.y, [Vector2(0.10, 0.60), Vector2(0.18, 0.63), Vector2(0.17, 0.70), Vector2(0.0, 0.71)], 9, _tone(Color(0.42, 0.10, 0.13), K.LEATHER))
		bump(p.x - 0.15, p.x + 0.15, 0, 0.70, p.y - 0.15, p.y + 0.15)


func _ho_roulette() -> void:
	var c := _wood()
	box(0, _w, _h - 0.16, _h - 0.03, 0, _dp, c)
	for e: Array in [[0.0, _w, 0.0, 0.09], [0.0, _w, _dp - 0.09, _dp], [0.0, 0.09, 0.09, _dp - 0.09], [_w - 0.09, _w, 0.09, _dp - 0.09]]:
		box(e[0], e[1], _h - 0.03, _h + 0.02, e[2], e[3], _tone(Color(0.26, 0.15, 0.10), K.LEATHER), SIDES | TOP)
	flat(0.09, _w - 0.09, 0.09, _dp - 0.09, _h - 0.028, FELT)
	for x: float in [0.16, _w - 0.30]:
		for z: float in [0.12, _dp - 0.26]:
			box(x, x + 0.14, 0, _h - 0.16, z, z + 0.14, c.darkened(0.1), SIDES)
	# The wheel.
	var o := Vector2(0.56, _dp * 0.5)
	turned(o.x, o.y, [Vector2(0.42, _h - 0.03), Vector2(0.43, _h + 0.06), Vector2(0.38, _h + 0.07), Vector2(0.30, _h + 0.01)], 18, c.lightened(0.06))
	for q in 18:
		var a := TAU * q / 18.0
		var b := TAU * (q + 1) / 18.0
		var col: Color = _tone([Color(0.72, 0.10, 0.10), Color(0.07, 0.07, 0.08)][q % 2] if q > 0 else Color(0.12, 0.50, 0.24), K.ENAMEL)
		quad(Vector3(o.x + cos(b) * 0.18, _h + 0.014, o.y + sin(b) * 0.18), Vector3(o.x + cos(a) * 0.18, _h + 0.014, o.y + sin(a) * 0.18), Vector3(o.x + cos(a) * 0.31, _h + 0.024, o.y + sin(a) * 0.31), Vector3(o.x + cos(b) * 0.31, _h + 0.024, o.y + sin(b) * 0.31), Vector3.UP, col, Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1))
	turned(o.x, o.y, [Vector2(0.18, _h + 0.012), Vector2(0.05, _h + 0.05), Vector2(0.02, _h + 0.13), Vector2(0.0, _h + 0.14)], 12, BRASS)
	detail(true)
	# The numbers' squares.
	var x0 := 1.12
	var s := minf((_w - x0 - 0.20) / 12.0, (_dp - 0.36) / 4.2)
	for q in 12:
		for r in 3:
			var x := x0 + q * s
			var z := _dp * 0.5 - s * 1.7 + r * s
			box(x + 0.006, x + s - 0.006, _h - 0.028, _h - 0.026, z + 0.006, z + s - 0.006, _tone(Color(0.72, 0.10, 0.10) if (q + r) % 2 else Color(0.07, 0.07, 0.08), K.VELVET), TOP)
	for q in 5:
		_chips(x0 + rng.randf() * 12.0 * s, _dp * 0.5 - s * 1.6 + rng.randf() * s * 3.0, rng.randi_range(1, 4))
	detail(false)


## Where chips turn back into money.
func _ho_cage() -> void:
	var c := _wood()
	box(0, _w, 0, 1.05, _dp - 0.16, _dp - 0.10, c)
	bump(0, _w, 0, _h, _dp - 0.42, _dp - 0.08)
	soft(-0.02, _w + 0.02, 1.05, 1.10, _dp - 0.48, _dp + 0.04, 0.012, HO_STONE)
	box(0, _w, _h - 0.36, _h, _dp - 0.18, _dp - 0.08, c)
	_word("CASHIER", _w * 0.5, _h - 0.28, 0.20, _dp - 0.076, BRASS, _w - 0.4, 0.006)
	for x: float in [0.0, _w * 0.5 - 0.05, _w - 0.10]:
		box(x, x + 0.10, 1.10, _h - 0.36, _dp - 0.18, _dp - 0.08, c)
	var n := int(_w / 0.10)
	for q in n:
		var x := _w * (q + 0.5) / n
		rod(Vector3(x, 1.32, _dp - 0.13), Vector3(x, _h - 0.36, _dp - 0.13), 0.009, BRASS, 5)
	rod(Vector3(0, 1.32, _dp - 0.13), Vector3(_w, 1.32, _dp - 0.13), 0.014, BRASS, 5)
	box(0, _w, 0.12, 0.98, _dp - 0.10, _dp - 0.09, _team(K.VELVET), FRONT)
	box(0, 0.05, 0, _h, 0, _dp - 0.16, c)
	box(_w - 0.05, _w, 0, _h, 0, _dp - 0.16, c)
	bump(0, 0.05, 0, _h, 0, _dp - 0.16)
	detail(true)
	for q in 6:
		thing("cash_bundle")
		soft(_w * (0.2 + 0.1 * q), _w * (0.2 + 0.1 * q) + 0.15, 1.10, 1.13, _dp - 0.42, _dp - 0.35, 0.003, _tone(Color(0.46, 0.60, 0.44), K.PAPER_EDGES))
		done()
	detail(false)


# ------------------------------------------------------------------ the ballroom

## A round table with a cloth to the floor and eight chairs.
func _ho_round() -> void:
	var c := Vector2(_w * 0.5, _dp * 0.5)
	var r := _w * 0.5 - 0.58
	var cloth := LINEN if int(_l.theme) % 3 else _tone(_taste().runner, K.CLOTH)
	turned(c.x, c.y, [Vector2(r + 0.05, 0.06), Vector2(r + 0.01, 0.50), Vector2(r, _h - 0.01), Vector2(r - 0.02, _h), Vector2(0.0, _h)], 16, cloth)
	bump(c.x - r * 0.85, c.x + r * 0.85, 0, _h, c.y - r * 0.85, c.y + r * 0.85)
	turned(c.x, c.y, [Vector2(0.24, _h + 0.004), Vector2(0.0, _h + 0.005)], 12, _tone(_taste().runner, K.DAMASK))
	for q in 8:
		var a := TAU * (q + 0.5) / 8.0
		if rng.randf() < 0.07:
			continue
		var d := Vector2(cos(a), sin(a))
		inside(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y) + rng.randf_range(-0.12, 0.12)), Vector3(c.x + d.x * (r + 0.27), 0, c.y + d.y * (r + 0.27))), func():
			soft(-0.20, 0.20, 0.42, 0.48, -0.20, 0.20, 0.02, _team(K.VELVET))
			inside(Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.46, 0.19)), func(): soft(-0.19, 0.19, 0.06, 0.46, -0.015, 0.015, 0.02, _team(K.VELVET)))
			for s: float in [-1.0, 1.0]:
				bar([Vector3(s * 0.19, 0, -0.18), Vector3(s * 0.19, 0.43, -0.18), Vector3(s * 0.19, 0.43, 0.19), Vector3(s * 0.19, 0, 0.21)], 0.012, BRASS, 4)
				rod(Vector3(s * 0.19, 0.43, 0.19), Vector3(s * 0.19, 0.90, 0.24), 0.012, BRASS, 4))
		bump(c.x + d.x * (r + 0.3) - 0.16, c.x + d.x * (r + 0.3) + 0.16, 0, 0.48, c.y + d.y * (r + 0.3) - 0.16, c.y + d.y * (r + 0.3) + 0.16)
	detail(true)
	thing("bouquet")
	turned(c.x, c.y, [Vector2(0.05, _h), Vector2(0.03, _h + 0.10), Vector2(0.05, _h + 0.22)], 8, GLASS)
	for q in 7:
		_ball(Vector3(c.x + cos(q * 0.9) * 0.08 * (q % 3), _h + 0.27 + 0.03 * (q % 2), c.y + sin(q * 0.9) * 0.08 * (q % 3)), 0.045, _tone([Color(0.90, 0.88, 0.84), Color(0.84, 0.50, 0.56), Color(0.40, 0.52, 0.30)][q % 3], K.CLOTH))
	done()
	for q in 8:
		if rng.randf() < 0.45:
			var a := TAU * (q + 0.5) / 8.0
			thing("plate")
			turned(c.x + cos(a) * (r - 0.18), c.y + sin(a) * (r - 0.18), [Vector2(0.06, _h), Vector2(0.115, _h + 0.014), Vector2(0.0, _h + 0.006)], 12, WHITE)
			done()
	detail(false)


## Squares of wood to dance on.
func _ho_dance() -> void:
	var n := maxi(3, roundi(_w / 0.92))
	var m := maxi(3, roundi(_dp / 0.92))
	box(0, _w, 0, 0.015, 0, _dp, _tone(Color(0.55, 0.45, 0.30), K.ENAMEL), SIDES)
	for q in n:
		for r in m:
			flat(_w * q / n, _w * (q + 1) / n, _dp * r / m, _dp * (r + 1) / m, 0.016, _wood().lightened(0.16) if (q + r) % 2 else _wood().darkened(0.10))


# ------------------------------------------------------------------ generators

## A generator somebody can carry or wheel: a small quiet one in a case, or an engine and a dynamo in a frame of pipes, the tank on top.
func _genset() -> void:
	var c: Color = _l.body
	var dark := Color(0.12, 0.12, 0.13, K.PLASTIC / 255.0)
	var steel := Color(0.56, 0.57, 0.58, K.BRUSHED / 255.0)
	if _opt("case", false):
		soft(0.0, _w, 0.02, _h - 0.05, 0.0, _dp, 0.030, c)
		for x: float in [0.06, _w - 0.06]:
			box(x - 0.03, x + 0.03, 0.0, 0.03, 0.03, _dp - 0.03, dark)
		bar([Vector3(0.09, _h - 0.06, _dp * 0.5), Vector3(0.12, _h - 0.015, _dp * 0.5), Vector3(_w - 0.12, _h - 0.015, _dp * 0.5), Vector3(_w - 0.09, _h - 0.06, _dp * 0.5)], 0.014, dark, 7)
		turned(_w * 0.78, _dp * 0.5, [Vector2(0.034, _h - 0.052), Vector2(0.034, _h - 0.028), Vector2(0, _h - 0.026)], 10, dark)
		front(0.05, _w - 0.05, 0.08, _h * 0.66, _dp + 0.0008, dark)
		_outlets(0.10, _h * 0.24, 2)
		turned_out(_w * 0.72, _h * 0.36, _dp, [Vector2(0.035, 0.0), Vector2(0.032, 0.022), Vector2(0, 0.024)], 10, steel)
		_word(_l.get("name", "HANDY"), _w * 0.5, _h * 0.72, 0.030, _dp + 0.0012, Color(0.95, 0.94, 0.90, K.PAINT / 255.0), _w * 0.7)
		detail(true)
		for q in 5:
			box(_w, _w + 0.002, _h * 0.22 + q * 0.030, _h * 0.22 + q * 0.030 + 0.012, 0.05, _dp - 0.05, dark, RIGHT)
		detail(false)
		bump(0, _w, 0, _h, 0, _dp)
		return
	var r := 0.016
	# The frame.
	for z: float in [r, _dp - r]:
		bar([Vector3(r, 0.05, z), Vector3(r, _h - 0.05, z), Vector3(0.06, _h - r, z), Vector3(_w - 0.06, _h - r, z), Vector3(_w - r, _h - 0.05, z), Vector3(_w - r, 0.05, z), Vector3(r, 0.05, z)], r, dark, 7)
	for p: Vector2 in [Vector2(r, 0.05), Vector2(_w - r, 0.05), Vector2(0.06, _h - r), Vector2(_w - 0.06, _h - r)]:
		rod(Vector3(p.x, p.y, r), Vector3(p.x, p.y, _dp - r), r, dark, 7)
	# The tank with its cap.
	soft(0.06, _w - 0.06, _h * 0.70, _h - 0.045, 0.05, _dp - 0.05, 0.03, c)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.036, _h - 0.047), Vector2(0.036, _h - 0.026), Vector2(0, _h - 0.024)], 10, dark)
	# The engine: block, cooling fins, the cord to pull.
	box(_w * 0.10, _w * 0.48, 0.07, _h * 0.40, _dp * 0.20, _dp * 0.80, Color(0.22, 0.22, 0.23, K.STEEL / 255.0))
	for q in 5:
		box(_w * 0.14, _w * 0.44, _h * 0.42 + q * _h * 0.045, _h * 0.44 + q * _h * 0.045, _dp * 0.26, _dp * 0.74, steel)
	box(_w * 0.17, _w * 0.41, _h * 0.40, _h * 0.66, _dp * 0.30, _dp * 0.70, steel.darkened(0.3))
	turned_out(_w * 0.29, _h * 0.27, _dp * 0.80, [Vector2(_h * 0.17, 0.0), Vector2(_h * 0.17, 0.03), Vector2(_h * 0.06, 0.045), Vector2(0, 0.046)], 14, c)
	box(_w * 0.29 - 0.03, _w * 0.29 + 0.03, _h * 0.27 + _h * 0.12, _h * 0.27 + _h * 0.12 + 0.016, _dp * 0.80 + 0.03, _dp * 0.80 + 0.050, dark)
	# The dynamo, and the muffler behind.
	rod(Vector3(_w * 0.48, _h * 0.27, _dp * 0.46), Vector3(_w - 0.07, _h * 0.27, _dp * 0.46), minf(_h, _dp) * 0.19, steel, 12)
	rod(Vector3(_w * 0.50, _h * 0.54, _dp * 0.26), Vector3(_w - 0.06, _h * 0.54, _dp * 0.26), 0.055, Color(0.40, 0.34, 0.28, K.STEEL / 255.0), 10)
	# The panel with its outlets.
	box(_w * 0.54, _w - 0.05, _h * 0.12, _h * 0.62, _dp - 0.08, _dp - 0.03, dark)
	_outlets(_w * 0.58, _h * 0.20, 2 if _w < 0.75 else 3, _dp - 0.03)
	front(_w * 0.58, _w - 0.09, _h * 0.48, _h * 0.58, _dp - 0.0292, Color(0.95, 0.80, 0.10, K.PAINT / 255.0))
	_word(_l.get("name", "WATTSON"), _w * 0.5, _h * 0.78, _h * 0.085, _dp - 0.0485, Color(0.95, 0.94, 0.90, K.PAINT / 255.0), _w * 0.62)
	if _opt("wheels", false):
		for z: float in [-0.005, _dp - 0.045]:
			inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_w - 0.10, 0.11, z)), func(): turned(0, 0, [Vector2(0.11, 0), Vector2(0.11, 0.05), Vector2(0.05, 0.05), Vector2(0, 0.045)], 14, Color(0.08, 0.08, 0.085, K.PLASTIC / 255.0)))
		bar([Vector3(0.02, _h * 0.62, 0.10), Vector3(-0.0, _h * 0.66, 0.10), Vector3(-0.0, _h * 0.66, _dp - 0.10), Vector3(0.02, _h * 0.62, _dp - 0.10)], 0.012, dark, 6)
	bump(0, _w, 0, _h, 0, _dp)


## Outlets for plugs, one over the other.
func _outlets(x: float, y: float, n: int, z := NAN) -> void:
	z = _dp + 0.0008 if is_nan(z) else z
	detail(true)
	for q in n:
		for k in 2:
			front(x + q * 0.060, x + q * 0.060 + 0.042, y + k * 0.052, y + k * 0.052 + 0.040, z + 0.0010, Color(0.80, 0.79, 0.74, K.PLASTIC / 255.0))
			for s: float in [0.012, 0.026]:
				front(x + q * 0.060 + s, x + q * 0.060 + s + 0.004, y + k * 0.052 + 0.014, y + k * 0.052 + 0.028, z + 0.0018, Color(0.06, 0.06, 0.06, K.PLASTIC / 255.0))
	detail(false)
