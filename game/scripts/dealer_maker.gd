class_name DealerMaker
extends AirportMaker
## Builds what stands in the car dealerships (Dealer): counters, prices on easels, rims, prize wheels, a gong, the mascots.
## The chain is look.theme (Dealer.FIRST + its number); its colors, letters and emblem come from DealerArt. No pictures at all.

const DL_BLACK := Color(0.08, 0.08, 0.09, K.PLASTIC / 255.0)
const DL_PAPER := Color(0.94, 0.93, 0.88, K.PAINT / 255.0)
const DL_INK := Color(0.10, 0.10, 0.13, K.PAINT / 255.0)
const DL_FLOORING := Color(0.86, 0.87, 0.88, K.ENAMEL / 255.0)
const DL_BALLOONS := [Color(0.86, 0.12, 0.12, K.ENAMEL / 255.0), Color(0.98, 0.82, 0.14, K.ENAMEL / 255.0), Color(0.14, 0.40, 0.80, K.ENAMEL / 255.0), Color(0.94, 0.94, 0.94, K.ENAMEL / 255.0)]
const DL_BOARDS := [["TOP SELLERS", ["CHAD", 9], ["BRAD", 7], ["THAD", 4], ["DAD", 1]], ["CUSTOMERS", ["CRIED", 8], ["RAN", 6], ["SIGNED", 2]], ["DAYS SINCE", ["A LIE", 0], ["A SALE", 9], ["LUNCH", 1]],
	["GOALS", ["MORE FEES", 7], ["NEW FEES", 5], ["FEE FEES", 3]]]
const DL_WHEEL := ["NOTHING", "FEE", "PEN", "FEE", "NOTHING", "MINT", "FEE", "DEBT"]
const DL_LABELS := ["STICKER", "SHOCK", "SAD BEIGE", "RUST", "REGRET", "MOLD", "BRUISE", "OLD SNOW", "GRAVY", "CONE", "BILE", "SOOT"]
const DL_PAINTS := ["red", "yellow", "beige", "orange", "navy", "teal", "plum", "white", "brown", "taxi", "green", "black"]


func _dl() -> int:
	return clampi(int(_l.get("theme", Dealer.FIRST)) - Dealer.FIRST, 0, Dealer.NAMES.size() - 1)


## Which of several texts this one shows.
func _dl_pick(list: Array) -> Variant:
	return list[int(_l.get("n", rng.randi() % 1000)) % list.size()]


## Where customers stand in line. Whoever works there sits behind it, at the back.
func _dl_counter() -> void:
	var who := _dl()
	var c := DealerArt.first(who, K.ENAMEL)
	var top := Color(0.90, 0.90, 0.89, K.MARBLE / 255.0) if who < Dealer.MAKES else Color(0.52, 0.38, 0.24, K.OAK / 255.0)
	box(0.03, _w - 0.03, 0.0, 0.09, 0.10, _dp - 0.10, DL_BLACK, SIDES)
	box(0.0, _w, 0.09, _h - 0.05, _dp - 0.16, _dp - 0.05, c)
	for x: float in [0.0, _w - 0.05]:
		box(x, x + 0.05, 0.09, _h - 0.05, 0.04, _dp - 0.16, c)
	soft(-0.02, _w + 0.02, _h - 0.05, _h, _dp - 0.40, _dp + 0.0, 0.012, top)
	box(0.05, _w - 0.05, _h - 0.38, _h - 0.35, 0.0, _dp - 0.16, top)
	box(0.0, _w, 0.16, 0.19, _dp - 0.05, _dp - 0.04, DealerArt.extra(who))
	# Drawers for whoever sits there.
	for q in 3:
		box(0.06, 0.46, 0.12 + q * 0.19, 0.29 + q * 0.19, 0.06, _dp - 0.17, DL_FLOORING, SIDES | TOP)
		rod(Vector3(0.18, 0.21 + q * 0.19, 0.05), Vector3(0.34, 0.21 + q * 0.19, 0.05), 0.008, SHINY, 5)
	DealerArt.emblem(self, who, _w * 0.5, _h * 0.53, minf(_h * 0.27, _w * 0.2), _dp - 0.05, 0.035)
	if _w > 1.9:
		for s: float in [0.18, 0.82]:
			DealerArt.lines(self, _dl_pick(["NO|REFUNDS", "PLEASE|OVERPAY", "TAKE A|NUMBER", "SMILE|COSTS $5"]) if s < 0.5 else "THANK YOU|FOR SMOKING", _w * s, _h * 0.38, _h * 0.68, _dp - 0.046, DealerArt.ink(who), _w * 0.24)
	detail(true)
	# A bell nobody answers, pens on chains, a screen.
	turned(_w * 0.72, _dp - 0.20, [Vector2(0.045, _h), Vector2(0.045, _h + 0.012), Vector2(0.036, _h + 0.035), Vector2(0.0, _h + 0.045)], 12, REAL_GOLD)
	orb(Vector3(_w * 0.72, _h + 0.052, _dp - 0.20), Vector3(0.008, 0.008, 0.008), SHINY, 6, 4)
	box(_w * 0.30 - 0.22, _w * 0.30 + 0.22, _h - 0.25, _h + 0.06, 0.24, 0.27, DL_BLACK)
	box(_w * 0.30 - 0.20, _w * 0.30 + 0.20, _h - 0.23, _h + 0.04, 0.236, 0.24, Color(0.16, 0.24, 0.34, K.PLASTIC / 255.0))
	for q in 3:
		box(_w * 0.52, _w * 0.52 + 0.21, _h + q * 0.004, _h + q * 0.004 + 0.003, _dp - 0.36 + q * 0.01, _dp - 0.10, DL_PAPER)


## The badge, as large as it gets.
func _dl_emblem() -> void:
	DealerArt.emblem(self, _dl(), _w * 0.5, _h * 0.5, minf(_w, _h) * 0.5, 0.0, _dp)


func _dl_name() -> void:
	var who := _dl()
	var c := DealerArt.first(who, K.ENAMEL)
	if c.get_luminance() > 0.7:
		c = DealerArt.ink(who)
	DealerArt.word(self, Dealer.SIGNS[who], _w * 0.5, 0.0, _h, _dp, c, _w, _dp * 0.8)


func _dl_frame(c: Color, paper: Color) -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp * 0.7, c)
	front(0.03, _w - 0.03, 0.03, _h - 0.03, _dp * 0.7 + 0.002, paper)


func _dl_poster() -> void:
	var who := _dl()
	var n: int = int(_l.get("n", rng.randi() % 1000))
	var kind := n % 3
	var paper := [DealerArt.first(who), DL_PAPER, Color(0.98, 0.84, 0.16, K.PAINT / 255.0)][kind] as Color
	_dl_frame(DL_BLACK if kind != 1 else SHINY, paper)
	var z := _dp * 0.7 + 0.005
	var text: String = Dealer.SLOGANS[who].replace(": ", "|").replace(" ", "|") if n % 7 == 6 else Dealer.POSTERS[n % Dealer.POSTERS.size()]
	DealerArt.lines(self, text, _w * 0.5, _h * 0.30, _h * 0.93, z, DealerArt.ink(who) if kind == 0 else DL_INK if kind == 1 else Color(0.76, 0.08, 0.08, K.PAINT / 255.0), _w - 0.14)
	# The car they mean, with stripes for speed.
	var c := [DealerArt.extra(who), DealerArt.first(who) if who != Dealer.CHEVROLAME else Color(0.74, 0.12, 0.10, K.PAINT / 255.0), Color(0.14, 0.14, 0.16, K.PAINT / 255.0)][kind] as Color
	_dl_car(_w * 0.54, _h * 0.09, _w * 0.62, z, c)
	for q in 3:
		box(_w * 0.07, _w * (0.17 + 0.02 * q), _h * (0.12 + 0.045 * q), _h * (0.128 + 0.045 * q), z - 0.002, z, c)


## A car seen from the side, flat, l long.
func _dl_car(x: float, y: float, l: float, z: float, c: Color) -> void:
	var p := PackedVector2Array()
	for e: Array in [[-0.50, 0.05], [0.50, 0.05], [0.50, 0.15], [0.30, 0.19], [0.17, 0.30], [-0.16, 0.30], [-0.31, 0.19], [-0.49, 0.17]]:
		p.append(Vector2(x + e[0] * l, y + e[1] * l))
	DealerArt.plate(self, p, z, 0.0, c)
	var g := PackedVector2Array()
	for e: Array in [[-0.24, 0.195], [0.23, 0.195], [0.145, 0.275], [-0.14, 0.275]]:
		g.append(Vector2(x + e[0] * l, y + e[1] * l))
	DealerArt.plate(self, g, z + 0.001, 0.0, Color(0.60, 0.70, 0.76, K.PAINT / 255.0))
	for s: float in [-0.29, 0.29]:
		DealerArt.plate(self, DealerArt.oval(x + s * l, y + 0.055 * l, 0.082 * l, 0.082 * l, 14), z + 0.002, 0.0, DL_INK)
		DealerArt.plate(self, DealerArt.oval(x + s * l, y + 0.055 * l, 0.045 * l, 0.045 * l, 10), z + 0.003, 0.0, SHINY)


## A price that wants to be read standing up.
func _dl_price() -> void:
	DealerArt.price_sign(self, _dl(), _w, _h, _dp, int(_l.get("n", rng.randi() % 1000)))


## Wheels nobody can afford, on a wall of their own.
func _dl_rims() -> void:
	var who := _dl()
	box(0.0, _w, 0.0, _h, 0.0, 0.05, Color(0.20, 0.20, 0.22, K.PLASTIC / 255.0))
	box(0.0, _w, _h - 0.20, _h, 0.05, 0.065, DealerArt.first(who))
	DealerArt.word(self, _dl_pick(["RIMS", "ROUND THINGS", "WHEELS SOLD SEPARATELY", "THEY SPIN"]), _w * 0.5, _h - 0.155, 0.11, 0.068, DealerArt.ink(who), _w - 0.16)
	var cols := maxi(2, int(_w / 0.62))
	var rows := maxi(1, int((_h - 0.24) / 0.60))
	for r in rows:
		for c in cols:
			var o := Vector3(_w * (c + 0.5) / cols, (_h - 0.22) * (r + 0.5) / rows, 0.05)
			_dl_rim(o, 0.245, (r * cols + c + int(_l.get("n", 0))) % 5)


func _dl_rim(o: Vector3, r: float, kind: int) -> void:
	var c := [SHINY, REAL_GOLD, DARK_STEEL, SHINY, HOT_PINK][kind] as Color
	hoop(o + Vector3(0, 0, 0.05), r * 0.92, r * 0.09, c, 18, 5)
	disc(o, r * 0.86, 0.012, SOOT, 16)
	if kind == 3:
		star(o + Vector3(0, 0, 0.03), r * 0.86, 0.04, c)
	else:
		var n := [5, 8, 6, 5, 4][kind] as int
		for q in n:
			var a := TAU * q / n + 0.3
			rod(o + Vector3(0, 0, 0.05), o + Vector3(cos(a) * r * 0.86, sin(a) * r * 0.86, 0.05), r * (0.085 if n < 7 else 0.05), c, 5)
	disc(o + Vector3(0, 0, 0.05), r * 0.17, 0.035, c, 10)


## Every color there is, and what they call it.
func _dl_paints() -> void:
	_dl_frame(SHINY, DL_PAPER)
	DealerArt.word(self, "PICK A COLOR", _w * 0.5, _h - 0.14, 0.085, _dp * 0.7 + 0.004, DL_INK, _w - 0.12)
	var cols := 4
	for q in 12:
		var x := _w * 0.06 + _w * 0.88 * (q % cols + 0.5) / cols
		var y := (_h - 0.18) * (1.0 - (q / cols + 0.5) / 3.0) + 0.02
		var c: Color = CarCatalog.COLORS.get(DL_PAINTS[q], Color.WHITE)
		c.a = K.ENAMEL / 255.0
		var r := _w * 0.092
		dome_plate(Vector3(x, y + 0.025, _dp * 0.7), r, c)
		DealerArt.word(self, DL_LABELS[(q + int(_l.get("n", 0))) % DL_LABELS.size()], x, y - r * 0.66 - 0.022, 0.026, _dp * 0.7 + 0.004, DL_INK, _w * 0.20)


## A little pillow of paint, like a small hood.
func dome_plate(c: Vector3, r: float, col: Color) -> void:
	soft(c.x - r, c.x + r, c.y - r * 0.6, c.y + r * 0.6, c.z, c.z + 0.022, 0.018, col)


## Balloons: half of them have given up.
func _dl_balloons() -> void:
	var foot := Vector3(_w * 0.5, 0.0, _dp * 0.5)
	turned(foot.x, foot.z, [Vector2(0.07, 0.0), Vector2(0.075, 0.05), Vector2(0.03, 0.09), Vector2(0.0, 0.09)], 9, _dl_balloon(0))
	for q in 6:
		var a := TAU * q / 6.0 + rng.randf()
		var tired := q % 2 == 1
		var o := foot + Vector3(cos(a) * _w * (0.18 if not tired else 0.32), _h - 0.18 - 0.13 * (q / 2) if not tired else _h * rng.randf_range(0.12, 0.34), sin(a) * _dp * (0.18 if not tired else 0.32))
		var r := 0.135 if not tired else 0.09
		bar([foot + Vector3(0, 0.09, 0), foot.lerp(o, 0.5) + Vector3(0, 0.06 if not tired else 0.22, 0), o - Vector3(0, r, 0)], 0.003, DL_PAPER, 3)
		orb(o, Vector3(r, r * (1.18 if not tired else 0.8), r), _dl_balloon(q + 1), 11, 8)
		turned(o.x, o.z, [Vector2(0.0, o.y - r * 1.1 + (0.0 if not tired else r * 0.36)), Vector2(0.016, o.y - r * 1.24 + (0.0 if not tired else r * 0.36))], 6, _dl_balloon(q + 1))


func _dl_balloon(q: int) -> Color:
	var who := _dl()
	return DealerArt.first(who, K.ENAMEL) if q % 3 == 0 else DealerArt.extra(who) if q % 3 == 1 else DL_BALLOONS[q % DL_BALLOONS.size()]


## A velvet rope between two posts.
func _dl_rope() -> void:
	for x: float in [0.15, _w - 0.15]:
		turned(x, _dp * 0.5, [Vector2(0.15, 0.0), Vector2(0.15, 0.015), Vector2(0.03, 0.045), Vector2(0.022, 0.06), Vector2(0.022, _h - 0.07), Vector2(0.034, _h - 0.06), Vector2(0.034, _h - 0.02), Vector2(0.0, _h)], 12, REAL_GOLD)
	var way := []
	for q in 9:
		var f := q / 8.0
		way.append(Vector3(lerpf(0.17, _w - 0.17, f), _h - 0.09 - 0.24 * sin(PI * f), _dp * 0.5))
	bar(way, 0.020, WINE_RED, 6)


## Round and round it goes, and where it stops is "FEE".
func _dl_wheel() -> void:
	var r := _w * 0.5 - 0.02
	var c := Vector3(_w * 0.5, _h - r - 0.06, _dp * 0.5)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(c.x + s * _w * 0.34, 0.03, _dp * 0.5), Vector3(c.x, c.y, _dp * 0.5 - 0.06), 0.028, DL_BLACK, 7)
		box(c.x + s * _w * 0.34 - 0.04, c.x + s * _w * 0.34 + 0.04, 0.0, 0.05, 0.0, _dp, DL_BLACK)
	disc(c - Vector3(0, 0, 0.02), r, 0.04, DL_BLACK, 24)
	var turn := rng.randf() * TAU
	var cols := [DealerArt.first(_dl()), DealerArt.extra(_dl()), Color(0.84, 0.14, 0.12, K.PAINT / 255.0), DL_PAPER]
	for q in 8:
		inside(Transform3D(Basis(Vector3.BACK, turn + TAU * q / 8.0), c + Vector3(0, 0, 0.022)), func():
			var p := PackedVector2Array([Vector2.ZERO])
			for e in 4:
				p.append(Vector2.from_angle((e / 3.0 - 0.5) * TAU / 8.0) * r * 0.95)
			var col: Color = cols[q % 4]
			DealerArt.plate(self, p, 0.0, 0.0, col)
			DealerArt.word(self, DL_WHEEL[q], r * 0.60, -0.035, 0.07, 0.003, DL_INK if col.get_luminance() > 0.42 else CANDY_WHITE, r * 0.55)
			rod(Vector3(r * 0.9, r * 0.36, 0.0), Vector3(r * 0.9, r * 0.36, 0.05), 0.009, SHINY, 5))
	disc(c + Vector3(0, 0, 0.02), r * 0.13, 0.04, REAL_GOLD, 14)
	DealerArt.plate(self, PackedVector2Array([Vector2(c.x - 0.05, _h), Vector2(c.x + 0.05, _h), Vector2(c.x, _h - 0.15)]), c.z + 0.08, 0.02, CANDY_RED)


## For every sale. There is dust on it.
func _dl_gong() -> void:
	var wood := Color(0.36, 0.14, 0.10, K.CHERRY / 255.0)
	for x: float in [0.06, _w - 0.06]:
		box(x - 0.04, x + 0.04, 0.0, _h - 0.04, _dp * 0.5 - 0.04, _dp * 0.5 + 0.04, wood)
		box(x - 0.05, x + 0.05, 0.0, 0.07, 0.0, _dp, wood)
	soft(-0.02, _w + 0.02, _h - 0.09, _h, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, 0.02, wood)
	var r := _w * 0.36
	var c := Vector3(_w * 0.5, _h - 0.16 - r, _dp * 0.5)
	disc(c - Vector3(0, 0, 0.02), r, 0.04, REAL_GOLD, 24)
	hoop(c, r, 0.02, REAL_GOLD.darkened(0.2), 24, 5)
	disc(c + Vector3(0, 0, 0.02), r * 0.26, 0.03, REAL_GOLD.darkened(0.15), 16)
	for s: float in [-0.5, 0.5]:
		rod(c + Vector3(s * r, r * 0.8, 0), Vector3(c.x + s * r, _h - 0.08, c.z), 0.008, DL_BLACK, 4)
	DealerArt.word(self, "SOLD", c.x, c.y + r * 0.42, r * 0.28, c.z + 0.023, Color(0.44, 0.10, 0.08, K.PAINT / 255.0), r * 1.4)
	DealerArt.word(self, "0 TODAY", c.x, c.y - r * 0.66, r * 0.17, c.z + 0.023, Color(0.44, 0.10, 0.08, K.PAINT / 255.0), r * 1.3)


## What they have won, all of it from themselves.
func _dl_awards() -> void:
	var c := DealerArt.first(_dl(), K.ENAMEL)
	box(0.0, _w, 0.0, _h, 0.0, 0.02, Color(0.24, 0.17, 0.12, K.WALNUT / 255.0))
	for x: float in [0.0, _w - 0.03]:
		box(x, x + 0.03, 0.0, _h, 0.02, _dp, Color(0.24, 0.17, 0.12, K.WALNUT / 255.0))
	var many := 4
	for q in many + 1:
		var y := 0.06 + (_h - 0.09) * q / many
		box(0.03, _w - 0.03, y, y + 0.025, 0.02, _dp - 0.01, Color(0.24, 0.17, 0.12, K.WALNUT / 255.0))
	box(0.0, _w, 0.0, 0.06, 0.02, _dp, c)
	detail(true)
	var each := (_h - 0.09) / many
	for q in many:
		var y := 0.085 + each * q
		var n := maxi(2, int(_w / 0.26))
		for k in n:
			var x := 0.03 + (_w - 0.06) * (k + 0.5) / n
			match (q * 3 + k + int(_l.get("n", 0))) % 4:
				0: _dl_cup(x, y, _dp * 0.5, each * 0.62)
				1:
					box(x - 0.09, x + 0.09, y, y + each * 0.62, _dp * 0.42, _dp * 0.50, Color(0.40, 0.22, 0.12, K.WALNUT / 255.0))
					DealerArt.lines(self, _dl_pick(["NO 1|IN FEES", "BEST|SMILE", "MOST|OK"]), x, y + 0.02, y + each * 0.58, _dp * 0.50 + 0.003, REAL_GOLD, 0.15)
				2:
					box(x - 0.045, x + 0.045, y, y + 0.05, _dp * 0.35, _dp * 0.65, DL_BLACK)
					_dl_small_car(Vector3(x, y + 0.05, _dp * 0.5), 0.17, REAL_GOLD)
				_:
					star(Vector3(x, y + each * 0.38, _dp * 0.5), each * 0.26, 0.03, SHINY)
					box(x - 0.05, x + 0.05, y, y + each * 0.16, _dp * 0.35, _dp * 0.65, DL_BLACK)


func _dl_cup(x: float, y: float, z: float, h: float) -> void:
	box(x - 0.04, x + 0.04, y, y + h * 0.2, z - 0.04, z + 0.04, DL_BLACK)
	turned(x, z, [Vector2(0.026, y + h * 0.2), Vector2(0.010, y + h * 0.32), Vector2(0.010, y + h * 0.44), Vector2(0.050, y + h * 0.60), Vector2(0.060, y + h), Vector2(0.050, y + h), Vector2(0.0, y + h * 0.7)], 10, REAL_GOLD)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(x + s * 0.055, y + h * 0.92, z), Vector3(x + s * 0.095, y + h * 0.84, z), Vector3(x + s * 0.045, y + h * 0.6, z)], 0.006, REAL_GOLD, 5)


## A toy of a car, standing at o, l long, seen from its side.
func _dl_small_car(o: Vector3, l: float, c: Color) -> void:
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * l), o), func():
		soft(-0.5, 0.5, 0.07, 0.21, -0.19, 0.19, 0.04, c)
		soft(-0.24, 0.20, 0.19, 0.33, -0.16, 0.16, 0.05, c)
		for s: float in [-1.0, 1.0]:
			box(-0.20, 0.16, 0.215, 0.295, s * 0.161 - 0.004, s * 0.161 + 0.004, Color(0.10, 0.12, 0.15, K.PLASTIC / 255.0))
			for x: float in [-0.30, 0.30]:
				rod(Vector3(x, 0.08, s * 0.15), Vector3(x, 0.08, s * 0.21), 0.08, DL_BLACK, 10))


## What you sign. All of it.
func _dl_print() -> void:
	var y := 0.0
	var n := int(_h / 0.055)
	for q in n:
		var o := Vector2(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02))
		inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.13, 0.13)), Vector3(_w * 0.5 + o.x, y, _dp * 0.5 + o.y)), func():
			box(-_w * 0.40, _w * 0.40, 0.0, 0.050, -_dp * 0.42, _dp * 0.42, DL_PAPER if q % 2 == 0 else DL_PAPER.darkened(0.08)))
		y += 0.053
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.5, y, _dp * 0.5)), func():
		DealerArt.lines(self, "FINE PRINT|PAGE 1|SIGN HERE", 0.0, -0.08, 0.11, 0.004, DL_INK, _w * 0.62))


func _dl_popcorn() -> void:
	var red := CANDY_RED
	for x: float in [0.09, _w - 0.09]:
		for z: float in [0.09, _dp - 0.09]:
			rod(Vector3(x, 0.10, z), Vector3(x, 0.78, z), 0.016, red, 6)
	for x: float in [0.10, _w - 0.10]:
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.20, _dp * 0.5)), func(): hoop(Vector3.ZERO, 0.18, 0.014, REAL_GOLD, 16, 5))
	box(0.0, _w, 0.76, 0.88, 0.0, _dp, red)
	box(0.0, _w, _h - 0.20, _h - 0.04, 0.0, _dp, red)
	soft(-0.02, _w + 0.02, _h - 0.05, _h, -0.02, _dp + 0.02, 0.02, CANDY_WHITE)
	for x: float in [0.02, _w - 0.02]:
		for z: float in [0.02, _dp - 0.02]:
			box(x - 0.015, x + 0.015, 0.88, _h - 0.20, z - 0.015, z + 0.015, REAL_GOLD)
	DealerArt.word(self, "POPCORN", _w * 0.5, _h - 0.165, 0.09, _dp + 0.003, REAL_GOLD, _w - 0.08)
	DealerArt.word(self, "$14", _w * 0.5, 0.785, 0.07, _dp + 0.003, CANDY_WHITE)
	# From before.
	var corn := Color(0.86, 0.78, 0.50, K.PEBBLED / 255.0)
	turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.46, 0.88), Vector2(_w * 0.43, 0.99), Vector2(_w * 0.22, 1.12), Vector2(0.0, 1.16)], 8, corn, 1.0, _dp / _w, 4.0)
	turned(_w * 0.5, _dp * 0.5, [Vector2(0.06, _h - 0.42), Vector2(0.10, _h - 0.30), Vector2(0.10, _h - 0.20)], 10, SHINY)


## Where they look up what it costs, sigh, and go in the back.
func _dl_partscounter() -> void:
	var who := _dl()
	box(0.0, _w, 0.0, _h - 0.05, 0.10, _dp - 0.05, Color(0.62, 0.64, 0.66, K.BRUSHED / 255.0))
	box(0.0, _w, _h * 0.62, _h * 0.80, _dp - 0.05, _dp - 0.04, DealerArt.first(who))
	DealerArt.word(self, _dl_pick(["PARTS AND LABOR AND TEARS", "NOT IN STOCK", "SPECIAL ORDER ONLY"]), _w * 0.5, _h * 0.66, _h * 0.10, _dp - 0.036, DealerArt.ink(who), _w - 0.14)
	soft(-0.02, _w + 0.02, _h - 0.05, _h, 0.0, _dp, 0.012, Color(0.22, 0.22, 0.24, K.PLASTIC / 255.0))
	detail(true)
	# Catalogs as thick as a door, a register, a belt on trial.
	for q in 5:
		box(_w * 0.12 + q * 0.065, _w * 0.12 + q * 0.065 + 0.055, _h, _h + 0.29, 0.14, 0.38, [DealerArt.first(who), Color(0.72, 0.60, 0.20, K.PAINT / 255.0), Color(0.28, 0.34, 0.30, K.PAINT / 255.0)][q % 3])
	box(_w * 0.60, _w * 0.60 + 0.34, _h, _h + 0.10, 0.12, 0.46, DL_BLACK)
	box(_w * 0.60 + 0.03, _w * 0.60 + 0.31, _h + 0.10, _h + 0.24, 0.14, 0.18, DL_BLACK)
	inside(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(_w * 0.45, _h + 0.008, _dp - 0.24)), func(): hoop(Vector3.ZERO, 0.11, 0.008, DL_BLACK, 16, 4))


## The keys of every car on the lot.
func _dl_keys() -> void:
	box(0.0, _w, 0.0, _h, 0.0, 0.03, Color(0.26, 0.27, 0.29, K.STEEL / 255.0))
	for e: Array in [[0.0, _w, 0.0, 0.03], [0.0, _w, _h - 0.10, _h], [0.0, 0.03, 0.03, _h - 0.10], [_w - 0.03, _w, 0.03, _h - 0.10]]:
		box(e[0], e[1], e[2], e[3], 0.03, _dp, DealerArt.first(_dl()))
	DealerArt.word(self, "KEYS", _w * 0.5, _h - 0.082, 0.062, _dp + 0.003, DealerArt.ink(_dl()))
	detail(true)
	var cols := int((_w - 0.10) / 0.075)
	for r in 4:
		for c in cols:
			var x := 0.05 + (_w - 0.10) * (c + 0.5) / cols
			var y := (_h - 0.14) * (r + 0.95) / 4.0 + 0.02
			rod(Vector3(x, y, 0.03), Vector3(x, y + 0.004, 0.05), 0.003, SHINY, 4)
			if rng.randf() < 0.55:
				box(x - 0.012, x + 0.012, y - 0.055, y - 0.012, 0.040, 0.048, [DL_PAPER, DL_BLACK, DealerArt.first(_dl())][rng.randi() % 3])
				box(x - 0.004, x + 0.004, y - 0.095, y - 0.050, 0.043, 0.046, SHINY)


## He used to dance on the roof.
func _dl_tube() -> void:
	inside(Transform3D(Basis.IDENTITY, Vector3(_w * 0.5, 0.0, _dp * 0.5)), func(): DealerArt.tube_man(self, _h - 0.18, _dl_balloon(int(_l.get("n", 1)) % 3), int(_l.get("n", 1))))


## The mascot, on a pedestal with a plate.
func _dl_mascot() -> void:
	var who := _dl()
	var foot := 0.24
	soft(0.0, _w, 0.0, foot, 0.0, _dp, 0.02, DealerArt.first(who, K.ENAMEL))
	box(_w * 0.18, _w * 0.82, 0.06, foot - 0.05, _dp, _dp + 0.012, REAL_GOLD)
	DealerArt.word(self, ["ROLF", "THE ROCK", "OUR FOUNDER", "FAMILY SIZE", "GENTLY", "UPS AND DOWNS", "NO", "MISSAN", "HERE LIES", "HAMMY", "OOPS", "BLEH", "OUR ENGINEER", "ME", "LEMMY", "HONEST CARL", "MR. FINN", "3 FOR 1"][who],
		_w * 0.5, 0.085, foot - 0.16, _dp + 0.015, DL_INK, _w * 0.58)
	inside(Transform3D(Basis.IDENTITY, Vector3(0, foot, 0)), func(): DealerArt.mascot(self, who, _w * 0.5, _dp * 0.5, _h - foot))


## For children, a quarter a ride. It still hums.
func _dl_ride() -> void:
	var c := DealerArt.first(_dl(), K.ENAMEL)
	if _dl() == Dealer.CHEVROLAME:
		c = CANDY_RED
	soft(_w * 0.12, _w * 0.88, 0.0, 0.20, _dp * 0.12, _dp * 0.88, 0.03, DL_BLACK)
	rod(Vector3(_w * 0.5, 0.18, _dp * 0.5), Vector3(_w * 0.5, 0.34, _dp * 0.5), 0.07, DARK_STEEL, 10)
	inside(Transform3D(Basis(Vector3.BACK, 0.07), Vector3(_w * 0.5, 0.32, _dp * 0.5)), func():
		var l := _w * 0.5
		var z := _dp * 0.42
		soft(-l, l * 0.95, 0.06, 0.30, -z, z, 0.06, c)
		box(-l * 0.34, l * 0.18, 0.302, 0.306, -z * 0.70, z * 0.70, DL_BLACK, TOP)
		soft(-l * 0.62, -l * 0.36, 0.28, 0.58, -z * 0.8, z * 0.8, 0.05, DL_BLACK)
		box(l * 0.20, l * 0.25, 0.30, 0.48, -z * 0.8, z * 0.8, Color(0.62, 0.72, 0.78, K.PLASTIC / 255.0))
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(l * 0.10, 0.40, 0)), func(): hoop(Vector3.ZERO, 0.11, 0.013, DL_BLACK, 12, 5))
		for s: float in [-1.0, 1.0]:
			for x: float in [-0.60, 0.58]:
				rod(Vector3(x * l, 0.08, s * (z - 0.03)), Vector3(x * l, 0.08, s * (z + 0.05)), 0.115, DL_BLACK, 12)
				rod(Vector3(x * l, 0.08, s * (z + 0.05)), Vector3(x * l, 0.08, s * (z + 0.055)), 0.06, SHINY, 10)
			orb(Vector3(l * 0.93, 0.21, s * z * 0.55), Vector3(0.04, 0.06, 0.06), CANDY_WHITE, 9, 6)
			orb(Vector3(l * 0.965, 0.21, s * z * 0.50), Vector3(0.015, 0.025, 0.025), DL_BLACK, 7, 5)
		box(l * 0.90, l * 0.97, 0.10, 0.13, -z * 0.5, z * 0.5, CANDY_WHITE))
	box(_w * 0.02, _w * 0.14, 0.0, 0.72, _dp * 0.80, _dp * 0.98, REAL_GOLD)
	DealerArt.word(self, "$25", _w * 0.08, 0.58, 0.07, _dp * 0.98 + 0.003, DL_INK, _w * 0.11)


## How the month is going.
func _dl_board() -> void:
	box(0.0, _w, 0.0, _h, 0.0, _dp * 0.6, SHINY)
	front(0.03, _w - 0.03, 0.03, _h - 0.03, _dp * 0.6 + 0.002, Color(0.96, 0.96, 0.95, K.ENAMEL / 255.0))
	var z := _dp * 0.6 + 0.005
	var what: Array = _dl_pick(DL_BOARDS)
	DealerArt.word(self, what[0], _w * 0.5, _h - 0.20, 0.11, z, Color(0.76, 0.10, 0.10, K.PAINT / 255.0), _w - 0.16)
	box(0.08, _w - 0.08, _h - 0.245, _h - 0.238, z - 0.002, z, Color(0.76, 0.10, 0.10, K.PAINT / 255.0))
	var n := what.size() - 1
	for q in n:
		var y := (_h - 0.28) * (1.0 - (q + 0.5) / n)
		var wide := DealerArt.width_of(what[q + 1][0]) * 0.075
		wide = minf(wide, _w * 0.46)
		DealerArt.word(self, what[q + 1][0], 0.08 + wide * 0.5, y, 0.075, z, Color(0.10, 0.20, 0.52, K.PAINT / 255.0), wide)
		for k in int(what[q + 1][1]):
			var x := _w * 0.56 + k * minf(0.035, _w * 0.04)
			DealerArt._stroke(self, Vector2(x, y), Vector2(x + (0.008 if k % 5 != 4 else -0.11), y + 0.075), 0.010, z, 0.0, Color(0.12, 0.42, 0.20, K.PAINT / 255.0))


## Which way, or whose room.
func _dl_sign() -> void:
	var who := _dl()
	box(0.0, _w, 0.0, _h, 0.0, _dp, DealerArt.first(who, K.ENAMEL))
	var text: Variant = _l.get("say", "")
	DealerArt.lines(self, String(text) if String(text) != "" else _dl_pick(["SERVICE|SOMEDAY", "THE BOSS|IS WATCHING", "PLEASE|DO NOT KICK|THE CARS", "NO TEST|DRIVES|INSIDE"]), _w * 0.5, _h * 0.08, _h * 0.92, _dp + 0.003, DealerArt.ink(who), _w - 0.08)


## Part of the payment plan.
func _dl_organs() -> void:
	var white := Color(0.94, 0.94, 0.93, K.PLASTIC / 255.0)
	soft(0.0, _w, 0.02, _h * 0.72, 0.0, _dp, 0.03, white)
	soft(-0.01, _w + 0.01, _h * 0.70, _h, -0.01, _dp + 0.01, 0.03, CANDY_RED)
	DealerArt.word(self, "KIDNEYS", _w * 0.5, _h * 0.38, _h * 0.17, _dp + 0.004, CANDY_RED, _w - 0.08)
	DealerArt.word(self, "PAID IN FULL", _w * 0.5, _h * 0.17, _h * 0.10, _dp + 0.004, DL_INK, _w - 0.10)
	bar([Vector3(_w * 0.2, _h * 0.98, _dp * 0.5), Vector3(_w * 0.25, _h + 0.07, _dp * 0.5), Vector3(_w * 0.75, _h + 0.07, _dp * 0.5), Vector3(_w * 0.8, _h * 0.98, _dp * 0.5)], 0.012, white, 6)
