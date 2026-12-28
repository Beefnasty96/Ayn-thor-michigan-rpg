class_name CropPlants
extends RefCounted
## The plants of the fields near the player (GroundCover): corn, sunflowers, sorghum, beans, sugar beets, potatoes,
## pumpkins, cabbage, alfalfa, blueberries, grapes and Christmas trees. Their colours are in the meshes; what
## GroundCover gives each plant only makes it a little lighter or darker. The alpha of a colour is how far that
## corner sways in the wind.

const LEAF := Color(0.36, 0.51, 0.20)
const BLADE := Color(0.29, 0.44, 0.16)
const STALK := Color(0.47, 0.55, 0.27)

static var _tool: SurfaceTool


## Kind -> mesh.
static func all() -> Dictionary:
	return {"corn": _corn(), "sunflower": _sunflower(), "sorghum": _sorghum(), "soy": _soy(Color(0.42, 0.56, 0.23)), "bean": _soy(Color(0.50, 0.58, 0.25)), "beet": _beet(),
		"potato": _potato(), "vine": _vine(), "pumpkin": _pumpkin(), "cabbage": _cabbage(), "alfalfa": _alfalfa(), "blueberry": _blueberry(),
		"grape": _grape(), "fir": _fir()}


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


## A leaf that rises from its root, bends and hangs down to a tip.
static func _leaf(root: Vector3, a: float, length: float, rise: float, droop: float, width: float, color: Color, light: float) -> void:
	var way := _way(a)
	var side := Vector3(-way.z, 0, way.x) * width
	var mid := root + way * length * 0.5 + Vector3.UP * rise
	var tip := root + way * length + Vector3.UP * (rise - droop)
	_tri(root, mid + side, mid - side, color, [light * 0.7, light, light], [root.y * 0.4, mid.y * 0.5, mid.y * 0.5])
	_tri(mid - side, mid + side, tip, color, [light, light, light * 1.12], [mid.y * 0.5, mid.y * 0.5, mid.y * 0.6])


static func _stem(low: Vector3, high: Vector3, r: float, color: Color) -> void:
	for q in 3:
		_tri(low + _way(TAU * q / 3.0) * r, low + _way(TAU * (q + 1) / 3.0) * r, high, color, [0.6, 0.6, 1.0], [low.y * 0.35, low.y * 0.35, high.y * 0.35])


static func _corn() -> ArrayMesh:
	_begin()
	_stem(Vector3.ZERO, Vector3(0, 2.1, 0), 0.02, STALK)
	for q in 9:
		_leaf(Vector3(0, 0.35 + q * 0.19, 0), q * 2.75, 0.66 - 0.03 * absf(q - 4), 0.24, 0.30, 0.052, BLADE, 0.72 + 0.05 * q)
	# An ear with its silk, and the tassel.
	_tri(Vector3(0.02, 0.92, -0.03), Vector3(0.02, 0.92, 0.03), Vector3(0.10, 1.20, 0), Color(0.55, 0.64, 0.30), [0.8, 0.8, 1.0], [0.3, 0.3, 0.4])
	_tri(Vector3(0.085, 1.17, -0.018), Vector3(0.085, 1.17, 0.018), Vector3(0.15, 1.23, 0), Color(0.62, 0.38, 0.20), [0.9, 0.9, 1.0], [0.4, 0.4, 0.4])
	for q in 4:
		var way := _way(TAU * q / 4.0)
		_tri(Vector3(-way.z * 0.010, 2.04, way.x * 0.010), Vector3(way.z * 0.010, 2.04, -way.x * 0.010), way * (0.05 + 0.04 * (q % 3)) + Vector3.UP * (2.40 - 0.04 * q), Color(0.70, 0.60, 0.36), [0.8, 0.8, 1.0], [0.7, 0.7, 0.9])
	return _tool.commit()


## They all look east.
static func _sunflower() -> ArrayMesh:
	_begin()
	_stem(Vector3.ZERO, Vector3(0, 1.66, 0), 0.022, STALK)
	for q in 8:
		_leaf(Vector3(0, 0.40 + q * 0.14, 0), q * 2.4, 0.42 - 0.02 * q, 0.10, 0.14, 0.12, LEAF, 0.72 + 0.04 * q)
	var c := Vector3(0.10, 1.66, 0)
	var out := Vector3(0.96, -0.26, 0).normalized()
	var up := Vector3(0.26, 0.96, 0).normalized()
	var side := Vector3(0, 0, 1)
	for q in 9:
		var a := TAU * q / 9.0
		var b := TAU * (q + 1) / 9.0
		var m := (a + b) * 0.5
		var p := c + (up * cos(a) + side * sin(a)) * 0.085
		var r := c + (up * cos(b) + side * sin(b)) * 0.085
		_tri(c + out * 0.02, p, r, Color(0.30, 0.19, 0.09), [1.0, 0.8, 0.8], [0.6, 0.6, 0.6])
		_tri(p, r, c + (up * cos(m) + side * sin(m)) * 0.20 + out * 0.02, Color(0.97, 0.75, 0.12), [0.85, 0.85, 1.0], [0.6, 0.6, 0.6])
	return _tool.commit()


static func _sorghum() -> ArrayMesh:
	_begin()
	_stem(Vector3.ZERO, Vector3(0, 1.05, 0), 0.016, STALK)
	for q in 6:
		_leaf(Vector3(0, 0.22 + q * 0.12, 0), q * 2.75, 0.50, 0.18, 0.24, 0.036, BLADE, 0.75 + 0.05 * q)
	for q in 3:
		var a := _way(TAU * q / 3.0) * 0.045
		var b := _way(TAU * (q + 1) / 3.0) * 0.045
		_tri(Vector3(0, 0.98, 0), a + Vector3.UP * 1.12, b + Vector3.UP * 1.12, Color(0.58, 0.30, 0.16), [0.7, 0.9, 0.9], [0.4, 0.4, 0.4])
		_tri(a + Vector3.UP * 1.12, b + Vector3.UP * 1.12, Vector3(0, 1.32, 0), Color(0.62, 0.34, 0.18), [0.9, 0.9, 1.05], [0.4, 0.4, 0.5])
	return _tool.commit()


static func _soy(color: Color) -> ArrayMesh:
	_begin()
	for q in 10:
		_leaf(Vector3(0, 0.08 + 0.05 * q, 0), q * 2.4, 0.36 - 0.012 * q, 0.10, 0.05, 0.085, color, 0.75 + 0.04 * q)
	return _tool.commit()


static func _beet() -> ArrayMesh:
	_begin()
	for q in 9:
		_leaf(Vector3.ZERO, q * 2.4, 0.42 - 0.02 * q, 0.24 + 0.02 * q, 0.10, 0.075, Color(0.22, 0.37, 0.15), 0.8 + 0.03 * q)
	return _tool.commit()


static func _potato() -> ArrayMesh:
	_begin()
	for q in 13:
		_leaf(Vector3(0, 0.05 + 0.032 * q, 0), q * 2.4, 0.40 - 0.018 * q, 0.10, 0.07, 0.065, Color(0.29, 0.43, 0.18), 0.72 + 0.03 * q)
	for q in 3:
		var p := _way(q * 2.1 + 0.4) * 0.12 + Vector3.UP * (0.56 + 0.03 * q)
		for k in 3:
			_tri(p, p + _way(TAU * k / 3.0) * 0.035 + Vector3.UP * 0.012, p + _way(TAU * k / 3.0 + 1.3) * 0.035 + Vector3.UP * 0.012, Color(0.94, 0.92, 0.96), [0.85, 1.0, 1.0], [0.3, 0.3, 0.3])
	return _tool.commit()


static func _vine() -> ArrayMesh:
	_begin()
	for q in 9:
		var a := q * 2.4
		var p := _way(a) * (0.10 + 0.065 * q)
		var h := 0.20 + 0.03 * (q % 4)
		var r := 0.15 + 0.02 * (q % 3)
		var c := p + Vector3.UP * h
		_tri(p + _way(a + 1.5) * 0.008, p - _way(a + 1.5) * 0.008, c, STALK, [0.6, 0.6, 0.8], [0.0, 0.0, 0.1])
		var tilt := _way(a) * 0.05
		for k in 5:
			var e := c + _way(a + TAU * k / 5.0) * r - Vector3.UP * (0.035 + tilt.dot(_way(a + TAU * k / 5.0)))
			var f := c + _way(a + TAU * (k + 1) / 5.0) * r - Vector3.UP * (0.035 + tilt.dot(_way(a + TAU * (k + 1) / 5.0)))
			_tri(c, e, f, Color(0.32, 0.47, 0.19), [0.8 + 0.03 * q, 0.95, 1.0], [0.1, 0.14, 0.14])
	var p := Vector3(0.28, 0.26, -0.22)
	for k in 5:
		_tri(p, p + _way(TAU * k / 5.0) * 0.055 + Vector3.UP * 0.05, p + _way(TAU * (k + 0.8) / 5.0) * 0.055 + Vector3.UP * 0.05, Color(0.97, 0.76, 0.17), [0.8, 1.0, 1.0], [0.1, 0.1, 0.1])
	return _tool.commit()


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


static func _cabbage() -> ArrayMesh:
	_begin()
	for q in 9:
		_leaf(Vector3.ZERO, q * 2.4, 0.30 - 0.008 * q, 0.07 + 0.012 * q, 0.0, 0.11, Color(0.36, 0.50, 0.36), 0.75 + 0.03 * q)
	for q in 6:
		var a := _way(TAU * q / 6.0) * 0.115 + Vector3.UP * 0.13
		var b := _way(TAU * (q + 1) / 6.0) * 0.115 + Vector3.UP * 0.13
		_tri(a, b, Vector3(0, 0.25, 0), Color(0.60, 0.70, 0.52), [0.8, 0.8, 1.05])
		_tri(Vector3(0, 0.02, 0), b, a, Color(0.50, 0.62, 0.44), [0.6, 0.8, 0.8])
	return _tool.commit()


static func _alfalfa() -> ArrayMesh:
	_begin()
	for q in 7:
		var a := q * 2.4
		var root := _way(a) * 0.05 * (q % 3)
		var top := root + _way(a) * 0.14 + Vector3.UP * (0.44 + 0.04 * (q % 4))
		var side := _way(a + PI * 0.5)
		for k in 3:
			var p := root.lerp(top, 0.35 + 0.28 * k)
			var s := side.rotated(Vector3.UP, k * 1.1) * 0.06
			_tri(p - s, p + s, p + Vector3.UP * 0.11, Color(0.31, 0.47, 0.21), [0.62 + 0.13 * k, 0.62 + 0.13 * k, 0.8 + 0.12 * k], [0.2, 0.2, 0.4])
		if q % 2 == 0:
			_tri(top - side * 0.017, top + side * 0.017, top + Vector3.UP * 0.055, Color(0.52, 0.38, 0.72), [0.9, 0.9, 1.0], [0.5, 0.5, 0.5])
	return _tool.commit()


## Leaves on the shell of a bush: a flat diamond each, tilted outwards.
static func _foliage(center: Vector3, half: Vector3, count: int, size: float, color: Color, rng: RandomNumberGenerator) -> void:
	for q in count:
		var h := 1.0 - 2.0 * (q + 0.5) / count
		var a := q * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - h * h), h, sin(a) * sqrt(1.0 - h * h))
		var p := center + d * half * rng.randf_range(0.72, 1.0)
		var way := (d + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.2, 0.7), rng.randf_range(-0.7, 0.7))).normalized()
		var side := way.cross(Vector3.UP).normalized() * size * 0.45
		var light := clampf(0.74 + 0.24 * d.y + rng.randf_range(-0.10, 0.10), 0.4, 1.0)
		var sway := p.y * 0.12
		_tri(p - way * size * 0.5, p + side, p - side, color, [light * 0.8, light, light], [sway, sway, sway])
		_tri(p - side, p + side, p + way * size * 0.6, color, [light, light, light], [sway, sway, sway])


static func _blueberry() -> ArrayMesh:
	_begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for q in 5:
		_stem(_way(q * 1.26) * 0.05, _way(q * 1.26) * 0.38 + Vector3.UP * 0.95, 0.014, Color(0.45, 0.33, 0.24))
	_foliage(Vector3(0, 0.82, 0), Vector3(0.62, 0.62, 0.62), 62, 0.26, Color(0.28, 0.44, 0.20), rng)
	for q in 16:
		var p := Vector3(0, 0.82, 0) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.7), rng.randf_range(-1, 1)).normalized() * 0.60
		var s := 0.032
		for k in 3:
			_tri(p + _way(TAU * k / 3.0) * s, p + _way(TAU * (k + 1) / 3.0) * s, p + Vector3.UP * s * 1.3, Color(0.27, 0.32, 0.58), [0.8, 0.8, 1.1], [0.1, 0.1, 0.1])
			_tri(p + _way(TAU * k / 3.0) * s, p + _way(TAU * (k + 1) / 3.0) * s, p - Vector3.UP * s * 1.3, Color(0.20, 0.24, 0.46), [0.8, 0.8, 0.7], [0.1, 0.1, 0.1])
	return _tool.commit()


## 2.4 m of a row of vines along z: a post, wires, leaves and grapes.
static func _grape() -> ArrayMesh:
	_begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var wood := Color(0.50, 0.42, 0.33)
	for q in 4:
		var a := _way(TAU * q / 4.0) * 0.045
		var b := _way(TAU * (q + 1) / 4.0) * 0.045
		var up := Vector3.UP * 1.95
		_tri(a, b, b + up, wood, [0.6, 0.6, 0.9])
		_tri(a, b + up, a + up, wood, [0.6, 0.9, 0.9])
	for h: float in [1.0, 1.75]:
		for s: float in [-0.006, 0.006]:
			_tri(Vector3(s, h, -1.2), Vector3(-s, h + 0.006, -1.2), Vector3(s, h, 1.2), Color(0.55, 0.55, 0.55), [0.8, 0.8, 0.8])
	for z: float in [-0.7, 0.5]:
		_stem(Vector3(0, 0, z), Vector3(0.03, 1.1, z + 0.1), 0.028, Color(0.36, 0.27, 0.20))
	for z: float in [-0.8, 0.0, 0.8]:
		_foliage(Vector3(0, 1.36, z), Vector3(0.30, 0.56, 0.56), 36, 0.27, Color(0.35, 0.49, 0.19), rng)
	for q in 9:
		var p := Vector3(rng.randf_range(-0.26, 0.26), rng.randf_range(0.85, 1.15), rng.randf_range(-1.1, 1.1))
		for k in 4:
			var a := p + _way(TAU * k / 4.0) * 0.05
			var b := p + _way(TAU * (k + 1) / 4.0) * 0.05
			_tri(a, b, p + Vector3.UP * 0.05, Color(0.35, 0.22, 0.46), [0.9, 0.9, 1.0], [0.1, 0.1, 0.1])
			_tri(a, b, p - Vector3.UP * 0.16, Color(0.30, 0.18, 0.42), [0.9, 0.9, 0.6], [0.1, 0.1, 0.1])
	return _tool.commit()


## A Christmas tree, sheared into shape.
static func _fir() -> ArrayMesh:
	_begin()
	_stem(Vector3.ZERO, Vector3(0, 0.6, 0), 0.045, Color(0.36, 0.28, 0.21))
	var green := Color(0.22, 0.36, 0.20)
	for tier in 5:
		var low := 0.16 + tier * 0.31
		var r := 0.62 * (1.0 - tier * 0.19)
		var top := Vector3(0, low + 0.62 - tier * 0.03, 0)
		for q in 11:
			var a := TAU * (q + 0.5 * (tier % 2)) / 11.0
			var b := TAU * (q + 1.0 + 0.5 * (tier % 2)) / 11.0
			var out := _way((a + b) * 0.5) * r * (1.0 + 0.10 * ((q * 7 + tier * 3) % 3)) + Vector3.UP * (low - 0.03)
			_tri(_way(a) * r * 0.62 + Vector3.UP * (low + 0.10), out, top, green, [0.62, 0.95, 0.75], [0.03, 0.05, 0.05])
			_tri(out, _way(b) * r * 0.62 + Vector3.UP * (low + 0.10), top, green, [1.0, 0.66, 0.80], [0.05, 0.03, 0.05])
	return _tool.commit()
