class_name TackleModels
extends RefCounted
## Models of what is in Tackle, for ItemMaker (lists, floors, shelves) and, of the rods, for the hands (PlayerRod).
## Small things stand or lie around (0, 0, 0). A rod runs along +y: the hand holds it at the origin, its reel and rings are at -z.

const K = preload("res://scripts/skins.gd")
const CORK := Color(0.74, 0.56, 0.36, K.CORK / 255.0)
const FOAM := Color(0.10, 0.10, 0.11, K.PEBBLED / 255.0)
const METAL := Color(0.70, 0.71, 0.73, K.BRUSHED / 255.0)
const DARK := Color(0.13, 0.13, 0.14, K.PLASTIC / 255.0)
const LEAD := Color(0.36, 0.37, 0.39, K.STEEL / 255.0)
const BRASS := Color(0.78, 0.60, 0.24, K.BRUSHED / 255.0)
const LURES := [Color(0.84, 0.14, 0.10), Color(0.92, 0.78, 0.14), Color(0.20, 0.62, 0.28), Color(0.16, 0.38, 0.76), Color(0.94, 0.46, 0.10), Color(0.62, 0.26, 0.66), Color(0.90, 0.36, 0.56), Color(0.86, 0.88, 0.90)]
const BLANKS := {"cane_pole": [Color(0.78, 0.62, 0.32)], "kids_rod": [Color(0.90, 0.30, 0.56), Color(0.16, 0.46, 0.84), Color(0.95, 0.72, 0.12)], "fishing_rod": [Color(0.12, 0.16, 0.24), Color(0.38, 0.08, 0.08), Color(0.12, 0.28, 0.18), Color(0.20, 0.20, 0.22)],
	"casting_rod": [Color(0.10, 0.10, 0.11), Color(0.44, 0.10, 0.08), Color(0.10, 0.20, 0.36)], "fly_rod": [Color(0.24, 0.34, 0.22), Color(0.42, 0.22, 0.12)], "lake_rod": [Color(0.14, 0.18, 0.26), Color(0.92, 0.92, 0.88)]}
const PARTS := 9                     ## pieces of the blank, so that it can bend


static func paint(v: int, skin := K.ENAMEL) -> Color:
	return Color(LURES[posmod(v, LURES.size())], skin / 255.0)


static func draw(m: FurnitureKit, id: String, v: int) -> void:
	var c := paint(v)
	match id:
		"cane_pole", "kids_rod", "fishing_rod", "casting_rod", "fly_rod", "lake_rod":
			# (A long one is in two halves, side by side.)
			var far: float = Tackle.ROD[id][3]
			m.inside(Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(-far * 0.25, 0.05, 0)), func():
				rod(m, id, v, 0.55 if far > 1.6 else 1.0)
				if far > 1.6:
					_tube(m, [Vector3(0.022, -0.2, 0), Vector3(0.022, far * 0.27, 0)], [0.0045, 0.0018], Color(BLANKS[id][posmod(v, BLANKS[id].size())], K.ENAMEL / 255.0), 5))
		"fish_hooks":
			m.box(-0.035, 0.035, 0, 0.004, -0.025, 0.025, Color(0.92, 0.90, 0.84, K.PAINT / 255.0))
			for k in 3:
				_hook(m, Vector3(-0.022 + 0.02 * k, 0.006, -0.012), 0.022, METAL)
		"sinkers":
			m.box(-0.04, 0.04, 0, 0.008, -0.03, 0.03, DARK)
			for k in 6:
				m.turned(-0.024 + 0.024 * (k % 3), -0.012 + 0.024 * (k / 3), [Vector2(0.003, 0.008), Vector2(0.009, 0.014), Vector2(0.007, 0.022), Vector2(0, 0.026)], 7, LEAD)
		"bobber":
			_ball(m, Vector3(0, 0.022, 0), 0.022, Color(0.84, 0.10, 0.08, K.ENAMEL / 255.0), Color(0.95, 0.94, 0.90, K.ENAMEL / 255.0))
			m.rod(Vector3(0, 0.040, 0), Vector3(0, 0.054, 0), 0.003, METAL, 5)
		"nightcrawlers":
			_tub(m, Color(0.90, 0.88, 0.80, K.PLASTIC / 255.0), Color(0.16, 0.10, 0.07, K.PEBBLED / 255.0))
			for k in 4:
				var a := k * 1.7
				_worm(m, Vector3(cos(a) * 0.014, 0.057, sin(a) * 0.014), 0.034, a * 2.0, Color(0.62, 0.32, 0.28, K.ENAMEL / 255.0))
		"bait_minnows":
			_tub(m, Color(0.95, 0.80, 0.16, K.PLASTIC / 255.0), Color(0.30, 0.44, 0.50, K.ENAMEL / 255.0))
			for k in 3:
				m.inside(Transform3D(Basis(Vector3.UP, k * 2.2) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.010 * (k - 1), 0.057 + 0.002 * k, 0.012 * (k % 2))), func(): FishModel.draw(m, "emerald_shiner", 2.2))
		"crickets":
			_tub(m, Color(0.42, 0.58, 0.30, K.PLASTIC / 255.0), Color(0.72, 0.60, 0.38, K.PEBBLED / 255.0))
			for k in 4:
				var a := k * 1.7
				m.soft(cos(a) * 0.018 - 0.008, cos(a) * 0.018 + 0.008, 0.055, 0.062, sin(a) * 0.018 - 0.004, sin(a) * 0.018 + 0.004, 0.003, Color(0.22, 0.14, 0.08, K.ENAMEL / 255.0))
		"spinner":
			m.rod(Vector3(-0.035, 0.008, 0), Vector3(0.035, 0.008, 0), 0.0012, METAL, 4)
			m.soft(0.0, 0.028, 0.006, 0.013, -0.010, 0.010, 0.003, [METAL, BRASS][posmod(v, 2)])
			m.soft(-0.022, -0.006, 0.003, 0.012, -0.0045, 0.0045, 0.003, c)
			_hook(m, Vector3(-0.036, 0.007, 0), 0.020, METAL)
		"fishing_spoon":
			_leaf(m, 0.075, 0.024, c)
			_leaf(m, 0.055, 0.010, Color(0.93, 0.92, 0.88, K.ENAMEL / 255.0), 0.0012)
			_hook(m, Vector3(-0.036, 0.004, 0), 0.022, METAL)
		"crankbait":
			_plug(m, 0.070, c, 1.0)
			m.flat(0.030, 0.052, -0.008, 0.008, 0.007, Color(0.80, 0.86, 0.88, K.ENAMEL / 255.0))
			_hook(m, Vector3(-0.004, 0.003, 0), 0.018, METAL)
			_hook(m, Vector3(-0.034, 0.006, 0), 0.018, METAL)
		"jig":
			_ball(m, Vector3(0.018, 0.008, 0), 0.008, c, c)
			_hook(m, Vector3(0.012, 0.008, 0), 0.030, METAL)
			for k in 7:
				m.rod(Vector3(0.011, 0.008, 0), Vector3(-0.026, 0.004 + 0.002 * (k % 3), -0.012 + 0.004 * k), 0.0010, Color(paint(v + 3), K.CLOTH / 255.0), 3)
		"rubber_worm":
			_worm(m, Vector3(-0.055, 0.006, 0), 0.125, 0.2, Color(c.darkened(0.25), K.PLASTIC / 255.0), 0.0052)
			_hook(m, Vector3(0.035, 0.007, 0), 0.028, METAL)
		"topwater_frog":
			_plug(m, 0.055, Color(0.30, 0.52, 0.16, K.PLASTIC / 255.0) if posmod(v, 2) == 0 else Color(0.18, 0.17, 0.15, K.PLASTIC / 255.0), 1.5)
			for z: float in [-1.0, 1.0]:
				for k in 4:
					m.rod(Vector3(-0.024, 0.008, z * 0.008), Vector3(-0.065, 0.002, z * (0.008 + 0.006 * k)), 0.0011, Color(0.86, 0.80, 0.24, K.PLASTIC / 255.0), 3)
				_ball(m, Vector3(0.016, 0.022, z * 0.010), 0.005, Color(0.92, 0.80, 0.20, K.ENAMEL / 255.0), DARK)
		"trout_fly":
			_hook(m, Vector3(0.012, 0.007, 0), 0.026, METAL)
			for k in 9:
				var a := TAU * k / 9.0
				m.rod(Vector3(0.010, 0.007, 0), Vector3(0.004, 0.007 + maxf(cos(a), -0.6) * 0.010, sin(a) * 0.012), 0.0007, Color(c, K.CLOTH / 255.0), 3)
			for z: float in [-1.0, 1.0]:
				m.rod(Vector3(0.008, 0.008, 0), Vector3(-0.012, 0.020, z * 0.006), 0.0016, Color(0.72, 0.58, 0.40, K.CLOTH / 255.0), 3)
		"landing_net":
			var hoop := []
			for k in 13:
				var a := -2.7 + 5.4 * k / 12.0
				hoop.append(Vector3(0.24 + cos(a) * 0.22, 0.02, sin(a) * 0.20))
			hoop.push_front(Vector3(-0.02, 0.02, 0))
			hoop.append(Vector3(-0.02, 0.02, 0))
			m.bar(hoop, 0.008, METAL, 5)
			m.rod(Vector3(0.04, 0.02, 0), Vector3(-0.42, 0.02, 0), 0.012, [Color(0.50, 0.32, 0.18, K.PLASTIC / 255.0), METAL][posmod(v, 2)], 7)
			m.rod(Vector3(-0.42, 0.02, 0), Vector3(-0.28, 0.02, 0), 0.016, FOAM, 7)
			var mesh := Color(0.16, 0.30, 0.20, K.CLOTH / 255.0)
			for k in 5:
				var z := -0.13 + 0.065 * k
				var w := 0.22 * sqrt(1.0 - pow(z / 0.20, 2.0))
				m.bar([Vector3(0.24 - w, 0.02, z), Vector3(0.24, 0.006, z * 0.6), Vector3(0.24 + w, 0.02, z)], 0.002, mesh, 3)
				var x := 0.10 + 0.07 * k
				var d := 0.20 * sqrt(1.0 - pow((x - 0.24) / 0.22, 2.0))
				m.bar([Vector3(x, 0.02, -d), Vector3(0.24 + (x - 0.24) * 0.6, 0.006, 0), Vector3(x, 0.02, d)], 0.002, mesh, 3)
		"tackle_tray":
			m.soft(-0.11, 0.11, 0, 0.034, -0.07, 0.07, 0.006, Color(0.62, 0.72, 0.76, K.ENAMEL / 255.0))
			for x: float in [-0.055, 0.0, 0.055]:
				m.box(x - 0.001, x + 0.001, 0.034, 0.0348, -0.062, 0.062, DARK)
			m.box(-0.10, 0.10, 0.034, 0.0346, -0.001, 0.001, DARK)
			for k in 6:
				m.soft(-0.092 + 0.056 * (k % 3), -0.066 + 0.056 * (k % 3), 0.034, 0.0375, -0.044 + 0.062 * (k / 3), -0.030 + 0.062 * (k / 3), 0.003, paint(v + k))
			for x: float in [-0.06, 0.06]:
				m.box(x - 0.012, x + 0.012, 0.008, 0.028, 0.069, 0.075, c)
		"tackle_bag":
			var cloth := Color([Color(0.30, 0.34, 0.24), Color(0.20, 0.26, 0.36), Color(0.46, 0.38, 0.26)][posmod(v, 3)], K.CLOTH / 255.0)
			m.soft(-0.18, 0.18, 0, 0.22, -0.10, 0.10, 0.03, cloth)
			m.soft(-0.185, 0.185, 0.185, 0.235, -0.105, 0.105, 0.02, Color(cloth.darkened(0.25), cloth.a))
			for x: float in [-0.085, 0.085]:
				m.soft(x - 0.075, x + 0.075, 0.03, 0.15, 0.09, 0.13, 0.012, Color(cloth.lightened(0.10), cloth.a))
			m.bar([Vector3(-0.17, 0.20, 0), Vector3(-0.09, 0.31, 0), Vector3(0.09, 0.31, 0), Vector3(0.17, 0.20, 0)], 0.010, DARK, 5)
		"big_tackle_box":
			var hue := Color([Color(0.16, 0.30, 0.22), Color(0.46, 0.12, 0.10), Color(0.18, 0.24, 0.36)][posmod(v, 3)], K.PLASTIC / 255.0)
			m.soft(-0.26, 0.26, 0, 0.11, -0.13, 0.13, 0.012, hue)
			for k in 3:                      # drawers one can look into
				m.box(-0.235 + 0.16 * k, -0.085 + 0.16 * k, 0.018, 0.092, 0.129, 0.134, Color(0.62, 0.72, 0.76, K.ENAMEL / 255.0))
				m.box(-0.18 + 0.16 * k, -0.14 + 0.16 * k, 0.046, 0.060, 0.134, 0.142, DARK)
			m.soft(-0.262, 0.262, 0.108, 0.25, -0.132, 0.132, 0.03, Color(hue.lightened(0.12), hue.a))
			m.bar([Vector3(-0.10, 0.245, 0), Vector3(-0.085, 0.285, 0), Vector3(0.085, 0.285, 0), Vector3(0.10, 0.245, 0)], 0.011, DARK, 6)
			for x: float in [-0.17, 0.17]:
				m.box(x - 0.02, x + 0.02, 0.085, 0.145, 0.131, 0.140, METAL)


# ------------------------------------------------------------------ rods

static func reach(id: String) -> float:
	return float(Tackle.ROD[id][3]) - butt(id)


static func butt(id: String) -> float:
	return {"cane_pole": 0.35, "kids_rod": 0.16, "fly_rod": 0.12, "lake_rod": 0.42}.get(id, 0.26)


## The whole rod, or its lower part.
static func rod(m: FurnitureKit, id: String, v: int, share := 1.0) -> void:
	var up := reach(id) * share
	var down := butt(id)
	var c := Color(BLANKS[id][posmod(v, BLANKS[id].size())], K.ENAMEL / 255.0)
	var fat: float = {"cane_pole": 0.013, "lake_rod": 0.008, "casting_rod": 0.007}.get(id, 0.006)
	var pts := []
	var thick := []
	for q in PARTS + 1:
		var t := float(q) / PARTS
		pts.append(Vector3(0, lerpf(0.0 if id != "cane_pole" else -down, up, t), 0))
		thick.append(lerpf(fat, fat * 0.24, t * share))
	_tube(m, pts, thick, c, 5)
	if id == "cane_pole":
		for q in range(1, 9):
			var y := lerpf(-down, up, q / 9.0)
			var r := lerpf(fat, fat * 0.24, q / 9.0 * share) * 1.18
			_tube(m, [Vector3(0, y - 0.005, 0), Vector3(0, y + 0.005, 0)], [r, r], Color(c.darkened(0.35), c.a), 5)
		_tube(m, [Vector3(0, -0.10, 0), Vector3(0, 0.08, 0)], [0.0155, 0.015], Color(0.24, 0.17, 0.11, K.LEATHER / 255.0), 6)
		return
	var grip: Color = {"kids_rod": Color(0.96, 0.92, 0.30, K.PLASTIC / 255.0), "casting_rod": FOAM, "lake_rod": FOAM}.get(id, CORK)
	_tube(m, [Vector3(0, -down, 0), Vector3(0, -down + 0.02, 0), Vector3(0, -0.05, 0)], [0.013, 0.015, 0.011], grip, 7)
	_tube(m, [Vector3(0, -0.05, 0), Vector3(0, 0.05, 0)], [0.010, 0.010], DARK, 6)
	_tube(m, [Vector3(0, 0.05, 0), Vector3(0, 0.12, 0), Vector3(0, 0.17 if id != "lake_rod" else 0.30, 0)], [0.012, 0.012, 0.007], grip, 7)
	_reel(m, id, v)
	var rings := 6 if up > 1.0 else 4
	for q in rings:
		var t := (q + 1.0) / rings
		var r := lerpf(0.011, 0.0035, t)
		var y := lerpf(0.30, reach(id), pow(t, 0.8))
		if y > up + 0.001:
			break
		_ring(m, Vector3(0, y - 0.002, -r - 0.004), r, METAL)


static func _reel(m: FurnitureKit, id: String, v: int) -> void:
	match id:
		"fly_rod":
			m.rod(Vector3(-0.012, -0.03, -0.045), Vector3(0.012, -0.03, -0.045), 0.036, METAL, 10)
			m.rod(Vector3(0.012, -0.03, -0.045), Vector3(0.016, -0.03, -0.045), 0.026, Color(0.88, 0.62, 0.20, K.CLOTH / 255.0), 9)
			m.rod(Vector3(0, -0.03, 0), Vector3(0, -0.03, -0.02), 0.005, DARK, 5)
			m.rod(Vector3(0.016, -0.05, -0.045), Vector3(0.032, -0.05, -0.045), 0.005, DARK, 5)
		"casting_rod", "lake_rod":
			var s := 1.0 if id == "casting_rod" else 1.6
			m.rod(Vector3(-0.030 * s, 0, -0.026 * s), Vector3(0.030 * s, 0, -0.026 * s), 0.013 * s, Color(0.28, 0.48, 0.30, K.CLOTH / 255.0), 8)
			for x: float in [-1.0, 1.0]:
				m.rod(Vector3(x * 0.026 * s, 0, -0.026 * s), Vector3(x * 0.034 * s, 0, -0.026 * s), 0.022 * s, Color(paint(v + 1), K.ENAMEL / 255.0) if x > 0.0 else DARK, 9)
			m.rod(Vector3(0.036 * s, -0.030 * s, -0.026 * s), Vector3(0.036 * s, 0.030 * s, -0.026 * s), 0.004 * s, METAL, 4)
			for y: float in [-0.030, 0.030]:
				m.rod(Vector3(0.036 * s, y * s, -0.026 * s), Vector3(0.054 * s, y * s, -0.026 * s), 0.007 * s, DARK, 6)
		_:
			# A spinning reel hangs under the rod.
			m.rod(Vector3(0, 0.0, 0), Vector3(0, -0.01, -0.052), 0.006, DARK, 5)
			m.soft(-0.016, 0.016, -0.035, 0.012, -0.076, -0.044, 0.008, DARK if id != "kids_rod" else paint(v + 2, K.PLASTIC))
			_tube(m, [Vector3(0, 0.012, -0.060), Vector3(0, 0.020, -0.060), Vector3(0, 0.044, -0.060), Vector3(0, 0.050, -0.060), Vector3(0, 0.052, -0.060)], [0.022, 0.017, 0.017, 0.021, 0.0], METAL, 9)
			m.rod(Vector3(-0.016, -0.012, -0.060), Vector3(-0.038, -0.012, -0.060), 0.004, METAL, 5)
			m.rod(Vector3(-0.038, -0.012, -0.060), Vector3(-0.042, -0.050, -0.060), 0.004, METAL, 5)
			m.rod(Vector3(-0.042, -0.050, -0.060), Vector3(-0.066, -0.050, -0.060), 0.008, DARK, 6)


# ------------------------------------------------------------------ pieces

## A tube through points that lie one above the other, thinner or thicker at each.
static func _tube(m: FurnitureKit, pts: Array, r: Array, c: Color, sides: int) -> void:
	for q in pts.size() - 1:
		var i := m._b.v.size()
		for k in sides + 1:
			var a := TAU * k / sides
			var n := Vector3(cos(a), 0, sin(a))
			m._vert(pts[q] + n * float(r[q]), n, c, Vector2(k * 0.01, pts[q].y))
			m._vert(pts[q + 1] + n * float(r[q + 1]), n, c, Vector2(k * 0.01, pts[q + 1].y))
		for k in sides:
			var a := i + k * 2
			m._b.idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])


static func _ring(m: FurnitureKit, p: Vector3, r: float, c: Color) -> void:
	var pts := []
	for k in 7:
		pts.append(p + Vector3(cos(TAU * k / 6.0) * r, 0, sin(TAU * k / 6.0) * r))
	m.bar(pts, 0.0011, c, 3)


static func _hook(m: FurnitureKit, p: Vector3, l: float, c: Color) -> void:
	m.bar([p, p + Vector3(-l * 0.65, 0, 0), p + Vector3(-l * 0.92, 0, l * 0.16), p + Vector3(-l * 0.90, 0, l * 0.36), p + Vector3(-l * 0.62, 0, l * 0.42), p + Vector3(-l * 0.45, 0, l * 0.36)], l * 0.032, c, 3)


static func _ball(m: FurnitureKit, p: Vector3, r: float, top: Color, low: Color) -> void:
	m.turned(p.x, p.z, [Vector2(r * 0.35, p.y - r * 0.94), Vector2(r * 0.86, p.y - r * 0.5), Vector2(r, p.y)], 8, low)
	m.turned(p.x, p.z, [Vector2(r, p.y), Vector2(r * 0.86, p.y + r * 0.5), Vector2(r * 0.4, p.y + r * 0.92), Vector2(0, p.y + r)], 8, top)


static func _tub(m: FurnitureKit, c: Color, inside_: Color) -> void:
	m.turned(0, 0, [Vector2(0.034, 0), Vector2(0.044, 0.060), Vector2(0.047, 0.060), Vector2(0.047, 0.064), Vector2(0.042, 0.064), Vector2(0.041, 0.054)], 10, c)
	m.turned(0, 0, [Vector2(0.041, 0.054), Vector2(0, 0.055)], 10, inside_)
	m.turned(0, 0, [Vector2(0.0375, 0.018), Vector2(0.0415, 0.042)], 10, Color(c.darkened(0.4), c.a))


static func _worm(m: FurnitureKit, p: Vector3, l: float, turn: float, c: Color, r := 0.0024) -> void:
	var pts := []
	for k in 6:
		var t := k / 5.0
		pts.append(p + Basis(Vector3.UP, turn) * Vector3(l * t, 0, sin(t * 7.0) * l * 0.10))
	m.bar(pts, r, c, 5)


static func _leaf(m: FurnitureKit, l: float, w: float, c: Color, y := 0.0) -> void:
	m.turned(0, 0, [Vector2(0.92, y), Vector2(1.0, y + 0.0015), Vector2(0.92, y + 0.0035), Vector2(0, y + 0.0048)], 10, c, l * 0.5, w * 0.5)


static func _plug(m: FurnitureKit, l: float, c: Color, fat: float) -> void:
	var r := l * 0.14 * fat
	m.turned(0, 0, [Vector2(0.4, 0.002), Vector2(0.85, 0.002 + r * 0.45), Vector2(1.0, 0.002 + r)], 9, Color(0.93, 0.92, 0.86, c.a), l * 0.5, r)
	m.turned(0, 0, [Vector2(1.0, 0.002 + r), Vector2(0.8, 0.002 + r * 1.6), Vector2(0.4, 0.002 + r * 1.95), Vector2(0, 0.002 + r * 2.0)], 9, c, l * 0.5, r)
	for z: float in [-1.0, 1.0]:
		m.rod(Vector3(l * 0.32, 0.002 + r * 1.2, z * r * 0.55), Vector3(l * 0.32, 0.002 + r * 1.2, z * r * 0.86), r * 0.26, Color(0.03, 0.03, 0.03, c.a), 6)
