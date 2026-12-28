class_name CropPlants
extends RefCounted
## The plants of the fields near the player (GroundCover): corn, sunflowers, sorghum, beans, sugar beets, potatoes,
## pumpkins, cabbage, alfalfa, blueberries, grapes and Christmas trees. Leaves, flowers and fruit are pictures of
## tools/plants on cards and bent strips (PlantKit); what GroundCover gives each plant only makes it a little lighter
## or darker. `far`: the same plant with fewer leaves, for those farther away than GroundCover.CLOSE.

const P = preload("res://scripts/plant_pics.gd")
const LEAF := Color(0.36, 0.51, 0.20)
const BLADE := Color(0.30, 0.46, 0.16)
const STALK := Color(0.47, 0.55, 0.27)
## Kinds that have a simpler mesh for farther away.
const SIMPLER := ["corn", "sunflower", "sorghum", "beet", "cabbage", "blueberry", "grape", "fir", "vine"]

static var _tool: SurfaceTool


## Kind -> mesh.
static func all() -> Dictionary:
	return {"corn": _corn(), "sunflower": _sunflower(), "sorghum": _sorghum(), "soy": _soy(Color(0.36, 0.53, 0.26)), "bean": _soy(Color(0.42, 0.56, 0.29)), "beet": _beet(),
		"potato": _potato(), "vine": _vine(), "pumpkin": _pumpkin(), "cabbage": _cabbage(), "alfalfa": _alfalfa(), "blueberry": _blueberry(),
		"grape": _grape(), "fir": _fir()}


## Kind -> the mesh for farther away.
static func simple() -> Dictionary:
	return {"corn": _corn(true), "sunflower": _sunflower(true), "sorghum": _sorghum(true), "beet": _beet(true), "vine": _vine(true), "cabbage": _cabbage(true),
		"blueberry": _blueberry(true), "grape": _grape(true), "fir": _fir(true)}


## A plant that is lit from above, darker towards the ground.
static func _plant(seed_: int, high: float, foot := 0.5, wind := 0.12) -> PlantKit.Maker:
	var m := PlantKit.Maker.new(seed_)
	m.middle = Vector3(0, high * 0.3, 0)
	m.up = 0.8
	m.clear = high * 0.75
	m.foot = foot
	m.wind = wind
	return m


static func _corn(far := false) -> ArrayMesh:
	var m := _plant(41, 2.2, 0.45, 0.16)
	m.paint(STALK).stem(Vector3(0, -0.02, 0), Vector3(0, 2.12, 0), 0.020)
	m.paint(BLADE).use(P.LONG_LEAF)
	var n := 5 if far else 8
	for q in n:
		var t := (q + 0.5) / n
		var long := (0.86 - 0.50 * absf(t - 0.45)) * m.rng.randf_range(0.92, 1.08)
		m.leaf(Vector3(0, 0.25 + 1.65 * t, 0), q * 2.85 + m.rng.randf_range(-0.3, 0.3), long, 0.34, 0.50, 0.155 if not far else 0.20, m.rng.randf_range(0.90, 1.10), 1 if far else 3)
	m.use(P.TASSEL)
	for q in (1 if far else 2):
		m.card(Vector3(0, 2.02, 0), Vector3.UP, PlantKit.way(q * PI * 0.5 + 0.4), 0.40, 0.34, 0.85)
	if not far:
		m.use(P.EAR).card(Vector3(0.01, 0.92, 0), Vector3(0.38, 1, 0), Vector3(0, 0, 1), 0.30, 0.20, 1.1)
	return m.mesh()


## They all look east.
static func _sunflower(far := false) -> ArrayMesh:
	var m := _plant(42, 1.7, 0.5, 0.12)
	m.paint(STALK).stem(Vector3(0, -0.02, 0), Vector3(0, 1.66, 0), 0.020)
	m.paint(LEAF).use(P.LEAF)
	var n := 4 if far else 8
	for q in n:
		var t := (q + 0.5) / n
		m.leaf(Vector3(0, 0.30 + 1.15 * t, 0), q * 2.4, 0.42 - 0.14 * t, 0.10, 0.20, 0.33 - 0.08 * t, m.rng.randf_range(0.9, 1.1), 1 if far else 2)
	var out := Vector3(0.94, -0.34, 0).normalized()
	var c := Vector3(0.07, 1.68, 0)
	var top := Vector3(0.34, 0.94, 0).normalized()
	if not far:
		# Its green back.
		m.paint(Color(0.34, 0.47, 0.20)).use(P.LEAF).card(c - top * 0.15 - out * 0.02, top, Vector3(0, 0, 1), 0.30, 0.30, 0.8)
	m.use(P.SUNFLOWER).card(c - top * 0.20 + out * 0.012, top, Vector3(0, 0, 1), 0.40, 0.40, 1.15)
	return m.mesh()


static func _sorghum(far := false) -> ArrayMesh:
	var m := _plant(43, 1.2, 0.5, 0.14)
	m.paint(STALK).stem(Vector3(0, -0.02, 0), Vector3(0, 1.05, 0), 0.015)
	m.paint(BLADE).use(P.LONG_LEAF)
	var n := 4 if far else 6
	for q in n:
		var t := (q + 0.5) / n
		m.leaf(Vector3(0, 0.12 + 0.75 * t, 0), q * 2.75, 0.56, 0.22, 0.32, 0.115, m.rng.randf_range(0.9, 1.1), 1 if far else 3)
	m.use(P.SORGHUM)
	for q in (1 if far else 2):
		m.card(Vector3(0, 0.93, 0), Vector3.UP, PlantKit.way(q * PI * 0.5), 0.34, 0.30)
	return m.mesh()


static func _soy(color: Color) -> ArrayMesh:
	var m := _plant(44, 0.65, 0.5, 0.10)
	m.paint(color).use(P.SOY)
	PlantKit.clump(m, Vector3(0, -0.02, 0), 0.66, 0.68, 3, 0)
	PlantKit.clump(m, Vector3(0, 0.10, 0), 0.48, 0.60, 0, 4, 0.04, 0.95)
	return m.mesh()


static func _beet(far := false) -> ArrayMesh:
	var m := _plant(45, 0.36, 0.5, 0.10)
	m.paint(Color(0.24, 0.40, 0.15)).use(P.LEAF_BEET)
	var n := 5 if far else 9
	for q in n:
		m.leaf(Vector3.ZERO, q * 2.4, 0.44 - 0.02 * q, 0.24 + 0.025 * q, 0.14, 0.30 if far else 0.25, m.rng.randf_range(0.88, 1.10), 2)
	return m.mesh()


static func _potato() -> ArrayMesh:
	var m := _plant(46, 0.55, 0.5, 0.08)
	m.paint(Color(0.29, 0.44, 0.17)).use(P.POTATO)
	PlantKit.clump(m, Vector3(0, -0.02, 0), 0.60, 0.66, 2, 0)
	PlantKit.clump(m, Vector3(0, 0.04, 0), 0.50, 0.62, 0, 5, 0.03, 0.85)
	return m.mesh()


## Pumpkins and melons: big leaves on stalks, all along the ground.
static func _vine(far := false) -> ArrayMesh:
	var m := _plant(47, 0.30, 0.55, 0.12)
	m.paint(Color(0.30, 0.47, 0.23)).use(P.LEAF_LOBED)
	var n := 7 if far else 12
	for q in n:
		var a := q * 2.4
		var p := PlantKit.way(a) * (0.08 + 0.60 * q / n) + Vector3.UP * (0.17 + 0.03 * (q % 4))
		var tilt := PlantKit.way(a + m.rng.randf_range(-0.8, 0.8))
		var size := m.rng.randf_range(0.34, 0.44) * (1.25 if far else 1.0)
		m.card(p - tilt * size * 0.4 + Vector3.UP * 0.05, tilt - Vector3.UP * m.rng.randf_range(0.0, 0.35), Vector3(-tilt.z, m.rng.randf_range(-0.2, 0.2), tilt.x), size, size, m.rng.randf_range(0.88, 1.10))
		if not far and q % 3 == 0:
			m.stem(p * Vector3(0.7, 0, 0.7), p, 0.007)
	if not far:
		m.paint(Color(0.97, 0.72, 0.13)).use(P.CABBAGE)
		for k in 3:
			var a := TAU * k / 3.0
			m.card(Vector3(0.28, 0.23, -0.22), PlantKit.way(a) + Vector3.UP * 0.9, PlantKit.way(a + PI * 0.5), 0.09, 0.09, 1.1)
	return m.mesh()


static func _pumpkin() -> ArrayMesh:
	_begin()
	var orange := Color(0.88, 0.46, 0.11)
	var ring := func(h: float, r: float) -> Array:
		return range(10).map(func(q): return Vector3(0, h, 0) + _way(TAU * q / 10.0) * r * (1.0 if q % 2 else 0.90))
	var rows := [ring.call(-0.02, 0.10), ring.call(0.09, 0.20), ring.call(0.20, 0.18), ring.call(0.265, 0.07)]
	for k in 3:
		for q in 10:
			var n := (q + 1) % 10
			var light := 0.62 + 0.18 * k
			_tri(rows[k][q], rows[k][n], rows[k + 1][q], orange, [light, light, light + 0.18])
			_tri(rows[k][n], rows[k + 1][n], rows[k + 1][q], orange, [light, light + 0.18, light + 0.18])
	for q in 10:
		_tri(rows[3][q], rows[3][(q + 1) % 10], Vector3(0, 0.245, 0), orange, [0.95, 0.95, 0.6])
	_stem(Vector3(0, 0.24, 0), Vector3(0.03, 0.34, 0.01), 0.022, Color(0.42, 0.44, 0.24))
	return _tool.commit()


static func _cabbage(far := false) -> ArrayMesh:
	var m := _plant(48, 0.24, 0.5, 0.02)
	m.use(P.CABBAGE).paint(Color(0.38, 0.54, 0.40))
	var n := 5 if far else 8
	for q in n:
		m.leaf(Vector3(0, 0.01, 0), q * 2.4, 0.33 - 0.010 * q, 0.10 + 0.014 * q, 0.03, 0.33, m.rng.randf_range(0.86, 1.06), 2)
	# The head: leaves that close over it.
	m.paint(Color(0.60, 0.74, 0.50)).body([Vector2(0.06, 0.03), Vector2(0.115, 0.12), Vector2(0.085, 0.215), Vector2(0.0, 0.245)], 6, 1.0, 0.5)
	if not far:
		m.paint(Color(0.52, 0.68, 0.46))
		for q in 4:
			var d := PlantKit.way(TAU * q / 4.0 + 0.3)
			m.card(d * 0.115 + Vector3.UP * 0.03, Vector3.UP * 1.0 - d * 0.30, Vector3(-d.z, 0, d.x), 0.22, 0.22, 1.04, -0.12, 2)
	return m.mesh()


static func _alfalfa() -> ArrayMesh:
	var m := _plant(49, 0.55, 0.5, 0.14)
	m.paint(Color(0.38, 0.55, 0.26)).use(P.ALFALFA)
	PlantKit.clump(m, Vector3(0, -0.02, 0), 0.62, 0.62, 3, 0)
	PlantKit.clump(m, Vector3(0, -0.02, 0), 0.56, 0.55, 0, 3, 0.05, 0.45)
	return m.mesh()


static func _blueberry(far := false) -> ArrayMesh:
	var m := _plant(50, 1.4, 0.45, 0.05)
	m.middle = Vector3(0, 0.6, 0)
	if not far:
		m.paint(Color(0.45, 0.33, 0.24))
		for q in 4:
			m.stem(PlantKit.way(q * 1.57) * 0.05, PlantKit.way(q * 1.57) * 0.36 + Vector3.UP * 0.85, 0.014)
	m.paint(Color(0.28, 0.44, 0.19)).use(P.SPIREA_IN).body([Vector2(0.20, 0.30), Vector2(0.44, 0.62), Vector2(0.40, 1.02), Vector2(0.0, 1.26)], 7, 0.6, 0.9, 0.08)
	m.paint(Color(0.31, 0.48, 0.20)).use(P.BLUEBERRY)
	PlantKit.twigs(m, Vector3(0, 0.82, 0), Vector3(0.64, 0.62, 0.64), 22 if far else 46, 0.62 if far else 0.44, -0.75)
	return m.mesh()


## 2.4 m of a row of vines along z: a post, wires, leaves and grapes.
static func _grape(far := false) -> ArrayMesh:
	var m := _plant(51, 1.8, 0.55, 0.03)
	m.middle = Vector3(0, 1.0, 0)
	m.paint(Color(0.50, 0.42, 0.33)).stem(Vector3(0, -0.05, 0), Vector3(0, 1.95, 0), 0.05, 4)
	if not far:
		m.paint(Color(0.55, 0.55, 0.55))
		for h: float in [1.0, 1.75]:
			m.stem(Vector3(0, h, -1.2), Vector3(0, h, 1.2), 0.005)
	m.paint(Color(0.38, 0.29, 0.22))
	for z: float in [-0.7, 0.5]:
		m.stem(Vector3(0, -0.02, z), Vector3(0.03, 1.15, z + 0.1), 0.030)
	m.paint(Color(0.33, 0.47, 0.18)).use(P.GRAPES)
	var n := 16 if far else 38
	for q in n:
		var side := 1.0 if q % 2 else -1.0
		var z := -1.2 + 2.4 * (q + 0.5) / n
		var y := 0.78 + 0.85 * fposmod(q * 0.618, 1.0)
		var long := m.rng.randf_range(0.50, 0.64) * (1.25 if far else 1.0)
		# They hang over the wires: up and out, some down.
		var along := Vector3(side * m.rng.randf_range(0.15, 0.45), m.rng.randf_range(-0.2, 1.0), m.rng.randf_range(-0.9, 0.9))
		m.card(Vector3(side * 0.06, y - 0.06, z), along, Vector3(m.rng.randf_range(-0.3, 0.3), 0, 1), long, long, m.rng.randf_range(0.82, 1.08), 0.08 * side)
	return m.mesh()


## A Christmas tree, sheared into shape.
static func _fir(far := false) -> ArrayMesh:
	var m := _plant(52, 1.7, 0.6, 0.02)
	m.middle = Vector3(0, 0.7, 0)
	m.up = 0.35
	var green := Color(0.33, 0.51, 0.31)
	m.paint(Color(0.36, 0.28, 0.21)).stem(Vector3(0, -0.02, 0), Vector3(0, 0.4, 0), 0.045)
	m.paint(green.darkened(0.25)).use(P.YEW_IN).body([Vector2(0.24, 0.16), Vector2(0.54, 0.20), Vector2(0.30, 0.86), Vector2(0.0, 1.62)], 7, 0.75, 0.9, 0.05)
	m.paint(green).use(P.SPRUCE)
	var n := 30 if far else 72
	for q in n:
		var t := pow((q + 0.5) / n, 1.3)
		var d := PlantKit.way(q * PlantKit.GOLDEN)
		var along := (d * (1.0 if q % 3 == 0 else 0.5) + Vector3.UP * lerpf(0.10, 1.2, t) + Vector3(-d.z, 0, d.x) * m.rng.randf_range(-0.4, 0.4)).normalized()
		var long := lerpf(0.46, 0.26, t) * (1.35 if far else 1.0)
		var tip := Vector3(0, 0.20 + 1.38 * t, 0) + d * (0.74 * (1.0 - t) + 0.03)
		m.card(tip - along * long * 0.9, along, Vector3(-d.z, 0, d.x).rotated(along, m.rng.randf_range(-0.6, 0.6)), long, long, m.rng.randf_range(0.82, 1.08))
	for q in 2:
		m.card(Vector3(0, 1.40, 0), Vector3.UP, PlantKit.way(PI * 0.5 * q), 0.42, 0.20, 1.05)
	return m.mesh()


# ------------------------------------------------------------------ the pumpkin itself (ground_cover.gdshader)

static func _begin() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## A triangle, seen from both sides; how light its corners are and how far they sway.
static func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color, light: Array, sway := [0.0, 0.0, 0.0]) -> void:
	_tool.set_normal((c - a).cross(b - a).normalized())
	for q in 3:
		_tool.set_color(Color(color.r * light[q], color.g * light[q], color.b * light[q], sway[q]))
		_tool.add_vertex([a, b, c][q])


static func _way(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


static func _stem(low: Vector3, high: Vector3, r: float, color: Color) -> void:
	for q in 3:
		_tri(low + _way(TAU * q / 3.0) * r, low + _way(TAU * (q + 1) / 3.0) * r, high, color, [0.6, 0.6, 1.0], [low.y * 0.35, low.y * 0.35, high.y * 0.35])
