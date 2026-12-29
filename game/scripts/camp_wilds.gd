class_name CampWilds
extends CampHuts
## What Wilds puts far from the roads: five kinds of cabin that are on no map, what stands around them, and what one comes upon
## in the woods: trees the wind has thrown, the chimney of a house that is gone, a shelter of branches, a still, a cold fire.
## Fronts look along z, as everywhere in CampKit.

const TARPAPER := Color(0.20, 0.20, 0.215, K.PAINT / 255.0)
const SOD := Color(0.35, 0.43, 0.21, K.PEBBLED / 255.0)
const MOSS := Color(0.36, 0.46, 0.20, K.PEBBLED / 255.0)
const SOIL := Color(0.31, 0.23, 0.16, K.PEBBLED / 255.0)
const FIELDSTONE := Color(0.52, 0.50, 0.46, K.PEBBLED / 255.0)
const RUSTED := Color(0.47, 0.30, 0.20, K.RIBBED / 255.0)
const WEATHERED := Color(0.47, 0.43, 0.37, K.PLANKS / 255.0)
const BONE := Color(0.80, 0.75, 0.62, K.PLASTIC / 255.0)
const COPPER := Color(0.66, 0.37, 0.22, K.HAMMERED / 255.0)
const BOUGH := Color(0.25, 0.37, 0.19, K.CORDUROY / 255.0)


# ------------------------------------------------------------------ tools

## The antlers of a buck on a board, on a wall whose front is at z.
func _antlers(x: float, y: float, z: float, size := 1.0) -> void:
	detail(true)
	soft(x - 0.10 * size, x + 0.10 * size, y - 0.13 * size, y + 0.10 * size, z, z + 0.03, 0.01, OLD)
	for s: float in [-1.0, 1.0]:
		var stem := [Vector3(x + s * 0.04, y, z + 0.03), Vector3(x + s * 0.20 * size, y + 0.14 * size, z + 0.12), Vector3(x + s * 0.30 * size, y + 0.34 * size, z + 0.20), Vector3(x + s * 0.24 * size, y + 0.52 * size, z + 0.26)]
		bar(stem, 0.016 * size, BONE, 5)
		for q: Array in [[1, 0.16], [2, 0.19]]:
			rod(stem[q[0]], stem[q[0]] + Vector3(-s * 0.02, float(q[1]) * size, 0.10 * size), 0.011 * size, BONE, 4)
	detail(false)


## A bed of timber for one, x along it.
func _cot(x: float, z: float, degrees: float, y: float, cover: Color) -> void:
	turn(x, y, z, degrees, func():
		for a: float in [-0.97, 0.97]:
			for b: float in [0.05, 0.80]:
				rod(Vector3(a, 0.0, b), Vector3(a, 0.62, b), 0.05, BARK, 6)
		for b: float in [0.05, 0.80]:
			rod(Vector3(-0.97, 0.34, b), Vector3(0.97, 0.34, b), 0.045, BARK, 6)
		soft(-0.94, 0.94, 0.36, 0.50, 0.04, 0.81, 0.05, Color(0.70, 0.64, 0.52, K.STRIPED / 255.0))
		soft(-0.95, 0.42, 0.47, 0.55, 0.02, 0.83, 0.03, cover)
		soft(0.55, 0.90, 0.49, 0.60, 0.14, 0.70, 0.05, Color(0.80, 0.77, 0.68, K.CLOTH / 255.0))
		bump(-1.0, 1.0, 0.0, 0.52, 0.0, 0.85)
		hold("bed", 60, -0.95, 0.95, 0.0, 0.55, 0.0, 0.85, "bed_twin_drawers"))


## A board of the floor that somebody has lifted before.
func _loose_board(x: float, z: float, y: float, long := 0.8) -> void:
	box(x - long * 0.5, x + long * 0.5, y, y + 0.018, z - 0.11, z + 0.11, _dim(WOOD_FLOOR, 1.18), ALL & ~BOTTOM)
	detail(true)
	box(x - long * 0.5 - 0.012, x - long * 0.5, y, y + 0.004, z - 0.12, z + 0.12, DARK, TOP)
	detail(false)
	hold("loose floorboard", 40, x - long * 0.5, x + long * 0.5, y - 0.02, y + 0.05, z - 0.12, z + 0.12, "footlocker")


## Stones stacked to a block, its sides uneven.
func _masonry(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, c := FIELDSTONE) -> void:
	box(x0, x1, y0, y1, z0, z1, c, ALL & ~BOTTOM)
	bump(x0, x1, y0, y1, z0, z1)
	detail(true)
	var n := int((y1 - y0) / 0.34)
	for q in n:
		var y := y0 + (q + 0.5) * (y1 - y0) / n
		for s: float in [-1.0, 1.0]:
			for a: float in [0.0, 1.0]:
				if rng.randf() < 0.6:
					var x := lerpf(x0, x1, rng.randf_range(0.12, 0.88))
					var z := z1 if s > 0.0 else z0
					var w := rng.randf_range(0.10, 0.19)
					soft(x - w, x + w, y - 0.11, y + 0.11, z - 0.05, z + 0.05, 0.04, _dim(c, rng.randf_range(0.78, 1.18)))
				if rng.randf() < 0.5:
					var z := lerpf(z0, z1, rng.randf_range(0.2, 0.8))
					var x := x1 if s > 0.0 else x0
					soft(x - 0.05, x + 0.05, y - 0.11, y + 0.11, z - 0.14, z + 0.14, 0.04, _dim(c, rng.randf_range(0.78, 1.18)))
	detail(false)


## Moss on a gable roof (see gable()), t: how far up, s: on which side, `on`: over the walls' line.
func _patch(x: float, t: float, s: float, y: float, rise: float, z0: float, z1: float, on: float, c: Color) -> void:
	var half := (z1 - z0) * 0.5
	var p := Vector3(x, y + rise * t + on, (z0 + z1) * 0.5 + s * half * (1.0 - t))
	inside(Transform3D(Basis(Vector3.RIGHT, s * atan2(rise, half)), p), func(): soft(-0.38, 0.38, 0.0, 0.09, -0.27, 0.27, 0.03, c))


func _pipe(x: float, z: float, y0: float, y1: float) -> void:
	rod(Vector3(x, y0, z), Vector3(x, y1, z), 0.09, GALVANIZED, 8)
	turned(x, z, [Vector2(0.15, y1), Vector2(0.0, y1 + 0.12)], 8, RUST)


## The end of a log that somebody has sawn off, or that broke. way: along x, 1 or -1.
func _end(x: float, y: float, z: float, r: float, way: float, c: Color) -> void:
	inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * way), Vector3(x, y, z)), func(): turned(0, 0, [Vector2(r, 0.002), Vector2(0.0, 0.002)], 8, c))


# ------------------------------------------------------------------ cabins

## A trapper's: low, of round logs, moss on the roof.
func _c_wild_trapper() -> void:
	var f := 0.28
	var high := 2.05
	var top := f + high
	var x := 2.35
	var z0 := -2.05
	var z1 := 1.95
	var holes := {"front": [{"x0": -1.55, "x1": -0.67, "y0": f, "y1": f + 1.96, "door": "boards", "in": true}, {"x0": 0.60, "x1": 1.35, "y0": 1.10, "y1": 1.75, "bars": 2}],
		"right": [{"x0": -0.35, "x1": 0.35, "y0": 1.10, "y1": 1.70, "bars": 2}]}
	hut(-x, x, z0, z1, f, high, 1.30, "x", holes, _dim(LOG, 0.5), Color(0.52, 0.38, 0.25, K.BARN / 255.0), OLD, WOOD_FLOOR, 0.14)
	var c := _dim(LOG, 0.82)
	turn(0, 0, z1, 0.0, func(): logs(-x, x, f, top, holes.front, c))
	turn(0, 0, z0, 180.0, func(): logs(-x, x, f, top, [], c))
	turn(x, 0, 0, 90.0, func(): logs(-z1, -z0, f + 0.06, top, holes.right, c))
	turn(-x, 0, 0, -90.0, func(): logs(z0, z1, f + 0.06, top, [], c))
	gable(-x, x, z0, z1, top, 1.30, 0.50, SOD, OLD, 0.45, 0.20)
	# Tufts on it, and poles that hold the moss.
	detail(true)
	for s: float in [-1.0, 1.0]:
		var low := Vector3(0, top - 1.30 / 2.0 * 0.50 + 0.22, (z0 + z1) * 0.5 + s * 2.48)
		rod(Vector3(-x - 0.45, low.y, low.z), Vector3(x + 0.45, low.y, low.z), 0.07, BARK, 6)
	detail(false)
	for q in 9:
		var s := 1.0 if q % 2 == 0 else -1.0
		var t := rng.randf_range(0.1, 0.85)
		var u := rng.randf_range(-x, x)
		_patch(u, t, s, top, 1.30, z0, z1, 0.17, _dim(SOD, rng.randf_range(0.8, 1.2)))
	turn(-1.11, 0, z1 + 0.13, 0.0, func(): stairs(-0.55, 0.55, f - 0.01, 0.0, FIELDSTONE, 0.32))
	_antlers(-1.11, f + 2.22, z1 + 0.14, 0.9)
	_bench_log(0.95, z1 + 0.42, 0.0, 0.0, 1.3)
	_pipe(1.55, -1.30, top + 0.5, top + 1.75)
	indoor(func():
		box(0.95, 2.18, f, f + 0.05, z0 + 0.15, -0.75, FIELDSTONE, ALL & ~BOTTOM)
		_stove_wood(1.55, f + 0.05, -1.30, 0.0, 0.66)
		rod(Vector3(1.55, f + 1.7, -1.46), Vector3(1.55, top + 0.9, -1.46), 0.07, IRON, 8)
		_cot(-1.20, z0 + 0.17, 0.0, f, Color(0.45, 0.17, 0.14, K.PLAID / 255.0))
		turn(2.20, f, 0.55, -90.0, func():
			soft(-0.55, 0.55, 0.70, 0.75, 0.02, 0.60, 0.012, CUT)
			for a: float in [-0.48, 0.48]:
				rod(Vector3(a, 0.0, 0.52), Vector3(a, 0.70, 0.52), 0.04, BARK, 6)
			bump(-0.55, 0.55, 0.0, 0.75, 0.0, 0.62)
			_gas_lamp(0.30, 0.75, 0.30)
			turned(-0.15, 0.35, [Vector2(0.09, 0.751), Vector2(0.13, 0.80), Vector2(0.11, 0.80), Vector2(0.0, 0.77)], 10, Color(0.80, 0.80, 0.76, K.ENAMEL / 255.0)))
		_loose_board(-0.15, 0.35, f)
		# Pelts drying on the wall.
		for q: Array in [[-0.45, Color(0.45, 0.32, 0.22)], [0.35, Color(0.55, 0.50, 0.44)]]:
			turn(-x + 0.15, f, float(q[0]) - 0.1, 90.0, func():
				soft(-0.24, 0.24, 1.05, 1.70, 0.0, 0.03, 0.015, _skin(q[1], K.VELVET))
				soft(-0.07, 0.07, 1.68, 1.82, 0.0, 0.03, 0.015, _skin(q[1], K.VELVET))))
	indoor(func(): piece("crate_wood", -2.20, f, 0.75, 90.0))
	indoor(func(): piece("wall_shelf", 0.15, f, z1 - 0.15, 180.0))
	indoor(func(): piece("chair", 1.05, f, 0.55, 90.0))


## Where the same four friends came every November: tar paper and laths, a tin roof.
func _c_wild_deercamp() -> void:
	var f := 0.36
	var high := 2.30
	var top := f + high
	var x := 3.30
	var z0 := -2.90
	var z1 := 2.10
	var holes := {"front": [{"x0": -0.46, "x1": 0.46, "y0": f, "y1": f + 2.0, "door": "boards", "in": true}, {"x0": 1.35, "x1": 2.35, "y0": 1.20, "y1": 2.05, "bars": 2}, {"x0": -2.35, "x1": -1.35, "y0": 1.20, "y1": 2.05, "bars": 2}],
		"left": [{"x0": -0.1, "x1": 0.8, "y0": 1.20, "y1": 2.0, "bars": 2}]}
	hut(-x, x, z0, z1, f, high, 1.35, "x", holes, TARPAPER, BOARDS_IN, WEATHERED, WOOD_FLOOR, 0.12)
	detail(true)
	for w: Array in [[0.0, 0.0, z1, 0.0, x, holes.front], [0.0, 0.0, z0, 180.0, x, []]]:
		turn(w[0], 0, w[2], w[3], func():
			for q in 12:
				var u := lerpf(-x + 0.05, x - 0.05, q / 11.0)
				if not (w[5] as Array).any(func(h): return u > float(h.x0) - 0.08 and u < float(h.x1) + 0.08):
					box(u - 0.022, u + 0.022, f, top, 0.0, 0.018, WEATHERED, FRONT | LEFT | RIGHT, true)
			box(-x, x, top - 0.10, top, 0.0, 0.02, WEATHERED, FRONT | BOTTOM))
	detail(false)
	gable(-x, x, z0, z1, top, 1.35, 0.60, RUSTED, WEATHERED, 0.45)
	_porch(-1.5, 1.5, z1, z1 + 1.35, f, f + 0.9, 0.0, false)
	_antlers(0.0, top + 0.18, z1 + 0.02, 1.4)
	for s: float in [-1.0, 1.0]:
		_antlers(s * 1.85, top - 0.42, z1 + 0.02, 0.7)
	letters(Vector3(0, f + 2.20, z1 + 0.03), "CAMP RUNAMUCK", 0.13, 2.2, Color(0.42, 0.12, 0.09))
	_pipe(-2.65, -1.0, top + 1.04, top + 2.1)
	# Cans that somebody has shot at.
	turn(2.6, 0.0, z1 + 0.5, 12.0, func():
		_bench_log(0, 0, 0.0, 0.0, 1.1)
		for q in 4:
			turned(-0.4 + q * 0.26, 0.0, [Vector2(0.033, 0.45), Vector2(0.033, 0.57), Vector2(0.0, 0.57)], 7, _skin(FABRICS[q], K.BRUSHED)))
	indoor(func():
		box(-3.15, -2.05, f, f + 0.05, -1.75, -0.35, FIELDSTONE, ALL & ~BOTTOM)
		_stove_wood(-2.65, f + 0.05, -1.00, 90.0)
		rod(Vector3(-2.83, f + 1.9, -1.00), Vector3(-2.83, top + 0.9, -1.00), 0.075, IRON, 8)
		_bunks(-0.95, z0 + 0.13, 0.0, f, 0.95, Color(0.62, 0.20, 0.13, K.PLAID / 255.0))
		_bunks(1.45, z0 + 0.13, 0.0, f, 0.95, Color(0.70, 0.36, 0.12, K.PLAID / 255.0))
		_table_in(1.25, 0.15, f)
		_gas_lamp(1.05, f + 0.76, 0.10)
		# The cards lie where they were left.
		for q in 7:
			turn(1.4 + 0.10 * (q % 4), f + 0.762, 0.0 + 0.13 * (q / 4), q * 37.0, func(): box(-0.03, 0.03, 0.0, 0.002, -0.045, 0.045, LIGHT, TOP))
		print_front(2.30, 2.90, 1.45, 2.15, z0 + 0.13, print_of(K.CALENDAR)))
	indoor(func(): piece("gun_cabinet", 2.95, f, -1.45, -90.0))
	indoor(func(): piece("base_2", -2.45, f, z1 - 0.13, 180.0))
	indoor(func(): piece("cooler", 2.75, f, z1 - 0.16, 180.0))
	indoor(func(): piece("footlocker", -3.15, f, 0.70, 90.0))


## The dream of somebody in the seventies: all roof.
func _c_wild_aframe() -> void:
	var f := 0.36
	var x := 3.05
	var z0 := -3.10
	var z1 := 2.60
	var rise := 5.0
	var shape := PackedVector2Array([Vector2(-x, f), Vector2(x, f), Vector2(0, f + rise)])
	var front_ := [{"x0": -0.46, "x1": 0.46, "y0": f, "y1": f + 2.0, "door": "boards", "in": true}, {"x0": 0.72, "x1": 1.45, "y0": 0.95, "y1": 2.05, "bars": 1}, {"x0": -1.45, "x1": -0.72, "y0": 0.95, "y1": 2.05, "bars": 1},
		{"x0": -0.62, "x1": 0.62, "y0": 2.75, "y1": 3.55, "bars": 2}]
	var back_ := [{"x0": -0.5, "x1": 0.5, "y0": 2.35, "y1": 3.2, "bars": 2}]
	var c := Color(0.45, 0.30, 0.19, K.PLANKS / 255.0)
	turn(0, 0, z1, 0.0, func(): wall(shape, front_, 0.11, c, BOARDS_IN, TAN, true))
	turn(0, 0, z0, 180.0, func(): wall(shape, back_, 0.11, c, BOARDS_IN, TAN, true))
	box(-x + 0.1, x - 0.1, -DEEP, f, z0 + 0.03, z1 - 0.03, CEMENT, SIDES)
	bump(-x, x, -DEEP * 0.5, f, z0, z1)
	turn(0, 0, 0, 90.0, func(): gable(-z1, -z0, -x, x, f, rise, 0.30, SHINGLES, PINE, 0.75))
	box(-1.75, 1.75, f - 0.10, f - 0.01, z1, z1 + 1.6, WOOD_FLOOR, ALL & ~BOTTOM)
	bump(-1.75, 1.75, -0.3, f - 0.01, z1, z1 + 1.6)
	for a: float in [-1.65, 1.65]:
		box(a - 0.06, a + 0.06, -0.4, f - 0.10, z1 + 1.45, z1 + 1.57, OLD, SIDES, true)
	turn(0, 0, z1 + 1.6, 0.0, func(): stairs(-0.6, 0.6, f - 0.01, 0.0, OLD, 0.30))
	_bench_log(-1.15, z1 + 0.5, 90.0, f - 0.01, 0.9)
	_pipe(-1.55, -0.4, f + 2.50, f + 5.1)
	indoor(func():
		flat(-x, x, z0, z1, f, WOOD_FLOOR)
		turn(0, 0, 0, 90.0, func(): ceiling(-z1, -z0, -x, x, f, rise, BOARDS_IN))
		# Beams across, high enough to walk under.
		for z: float in [-1.7, 0.1, 1.7]:
			beam(Vector3(-1.62, f + 2.32, z), Vector3(1.62, f + 2.32, z), 0.10, 0.16, PINE)
		box(-2.15, -0.95, f, f + 0.05, -1.05, 0.25, Color(0.42, 0.25, 0.20, K.TILES / 255.0), ALL & ~BOTTOM)
		_stove_wood(-1.55, f + 0.05, -0.4, 90.0, 0.66)
		_bunks(0.0, z0 + 0.12, 0.0, f, 1.10, Color(0.22, 0.34, 0.26, K.PLAID / 255.0))
		_table_in(1.35, 0.55, f, 90.0)
		_gas_lamp(1.35, f + 0.76, 0.75)
		# A rug that has seen better days.
		turned(0.0, 0.6, [Vector2(0.62, f + 0.012), Vector2(0.0, f + 0.014)], 14, Color(0.55, 0.27, 0.18, K.KNIT / 255.0)))
	indoor(func(): piece("footlocker", 2.55, f, -1.3, -90.0))
	indoor(func(): piece("bookcase_low", -2.30, f, 1.55, 90.0, 0.9))
	indoor(func(): piece("tackle_box", -2.35, f, -1.75, 90.0))


## Fieldstone, a fireplace, a real bed: somebody meant to stay.
func _c_wild_stone() -> void:
	var f := 0.32
	var high := 2.35
	var top := f + high
	var x := 3.05
	var z0 := -2.45
	var z1 := 2.25
	var holes := {"front": [{"x0": 0.55, "x1": 1.47, "y0": f, "y1": f + 2.0, "door": "boards", "right": true, "in": true}, {"x0": -1.65, "x1": -0.75, "y0": 1.10, "y1": 1.95, "bars": 2}],
		"back": [{"x0": -0.45, "x1": 0.45, "y0": 1.25, "y1": 1.95, "bars": 2}], "right": [{"x0": -0.5, "x1": 0.4, "y0": 1.15, "y1": 1.95, "bars": 2}]}
	hut(-x, x, z0, z1, f, high, 1.75, "x", holes, FIELDSTONE, Color(0.76, 0.72, 0.62, K.CRACKLE / 255.0), OLD, WOOD_FLOOR, 0.32)
	detail(true)
	for w: Array in [[0.0, z1, 0.0, -x, x, holes.front], [0.0, z0, 180.0, -x, x, holes.back], [x, 0.0, 90.0, -z1, -z0, holes.right]]:
		turn(w[0], 0, w[1], w[2], func():
			for q in 34:
				var a := rng.randf_range(float(w[3]) + 0.15, float(w[4]) - 0.15)
				var y := rng.randf_range(0.1, top - 0.1)
				var r := rng.randf_range(0.09, 0.19)
				if not (w[5] as Array).any(func(h): return a > float(h.x0) - 0.27 and a < float(h.x1) + 0.27 and y > float(h.y0) - 0.25 and y < float(h.y1) + 0.25):
					soft(a - r * 1.2, a + r * 1.2, y - r * 0.8, y + r * 0.8, -0.05, 0.05, 0.04, _dim(FIELDSTONE, rng.randf_range(0.74, 1.20))))
	detail(false)
	gable(-x, x, z0, z1, top, 1.75, 0.45, SHINGLES, OLD, 0.40)
	for q in 7:
		var u := rng.randf_range(-x, x)
		var t := rng.randf_range(0.05, 0.7)
		_patch(u, t, -1.0, top, 1.75, z0, z1, 0.06, _dim(MOSS, rng.randf_range(0.8, 1.15)))
	_masonry(-x - 0.62, -x, -0.6, 2.2, -0.95, 0.75)
	_masonry(-x - 0.55, -x + 0.02, 2.2, top + 2.55, -0.55, 0.35)
	turn(1.01, 0, z1, 0.0, func(): stairs(-0.65, 0.65, f - 0.01, 0.0, FIELDSTONE, 0.36))
	_bench_log(-1.2, z1 + 0.36, 0.0, 0.0, 1.5)
	indoor(func():
		# The fireplace.
		turn(-x + 0.32, f, -0.10, 90.0, func():
			for s: float in [-1.0, 1.0]:
				box(minf(s * 0.42, s * 0.85), maxf(s * 0.42, s * 0.85), 0.0, 1.05, 0.0, 0.42, FIELDSTONE, FRONT | LEFT | RIGHT | TOP)
			box(-0.85, 0.85, 0.85, 1.12, 0.0, 0.42, _dim(FIELDSTONE, 0.92), FRONT | LEFT | RIGHT | BOTTOM | TOP)
			box(-0.98, 0.98, 1.12, 1.20, 0.0, 0.50, OLD)
			front(-0.42, 0.42, 0.0, 0.85, 0.01, CHAR)
			flat(-0.42, 0.42, 0.0, 0.42, 0.012, ASH)
			flat(-0.95, 0.95, 0.42, 0.95, 0.014, _dim(FIELDSTONE, 0.8))
			for q in 3:
				rod(Vector3(-0.24, 0.07 + 0.06 * q, 0.14 + 0.07 * (q % 2)), Vector3(0.26, 0.08 + 0.06 * q, 0.18 + 0.05 * (q % 2)), 0.045, CHAR, 6)
			turned(-0.65, 0.25, [Vector2(0.05, 1.201), Vector2(0.05, 1.34), Vector2(0.0, 1.34)], 8, Color(0.86, 0.80, 0.60, K.PLASTIC / 255.0))
			turned(0.55, 0.25, [Vector2(0.09, 1.201), Vector2(0.10, 1.30), Vector2(0.06, 1.38), Vector2(0.0, 1.38)], 10, Color(0.30, 0.40, 0.48, K.ENAMEL / 255.0))
			bump(-0.98, 0.98, 0.0, 1.20, 0.0, 0.46)))
	indoor(func():
		_table_in(-0.85, 0.75, f)
		_gas_lamp(-1.10, f + 0.76, 0.75)
		_loose_board(0.35, -0.55, f, 0.9))
	indoor(func(): piece("bed_twin", 2.00, f, z0 + 0.33, 0.0))
	indoor(func(): piece("steamer_trunk", 0.70, f, z0 + 0.34, 0.0))
	indoor(func(): piece("bookcase_narrow", -0.95, f, z0 + 0.34, 0.0))
	indoor(func(): piece("cl_canning_narrow", 2.71, f, 1.55, -90.0))


## Boards from wherever, tin from wherever, and a radio. Somebody waited here for the end.
func _c_wild_hermit() -> void:
	var f := 0.24
	var high := 2.15
	var top := f + high
	var x := 2.60
	var z0 := -2.0
	var z1 := 1.90
	var holes := {"front": [{"x0": -0.30, "x1": 0.60, "y0": f, "y1": f + 1.96, "door": "boards", "in": true}, {"x0": 1.20, "x1": 2.0, "y0": 1.15, "y1": 1.85, "bars": 1}],
		"left": [{"x0": -0.4, "x1": 0.4, "y0": 1.2, "y1": 1.8, "bars": 1}]}
	hut(-x, x, z0, z1, f, high, 0.62, "x", holes, WEATHERED, Color(0.52, 0.44, 0.34, K.PLANKS / 255.0), OLD, WOOD_FLOOR, 0.10, true)
	gable(-x, x, z0, z1, top, 0.62, 0.40, RUSTED, OLD, 0.35)
	# Patches: tin, a door that was a table, a road sign.
	for w: Array in [[-1.9, 0.55, 1.10, 1.35, 0.0, RUSTED], [-1.15, 1.55, 0.90, 0.65, 0.0, _skin(Color(0.30, 0.38, 0.42), K.CHIPPED)], [1.55, 0.35, 1.25, 0.62, 0.0, RUSTED]]:
		box(float(w[0]) - float(w[2]) * 0.5, float(w[0]) + float(w[2]) * 0.5, float(w[1]), float(w[1]) + float(w[3]), z1, z1 + 0.025, w[5], ALL & ~BACK, true)
	turn(x, 0, 0, 90.0, func():
		box(-1.2, 0.6, 0.5, 1.7, 0.0, 0.025, RUSTED, ALL & ~BACK, true)
		box(0.8, 1.6, 0.9, 1.7, 0.0, 0.025, _skin(Color(0.52, 0.42, 0.24), K.CHIPPED), ALL & ~BACK))
	# Boards over the windows.
	for q in 3:
		turn(1.60, 1.26 + q * 0.24, z1 + 0.03, 0.0, func(): inside(Transform3D(Basis(Vector3.BACK, 0.06 * (q - 1)), Vector3.ZERO), func(): box(-0.58, 0.58, -0.075, 0.075, 0.0, 0.025, OLD)))
	turn(-x, 0, 0, -90.0, func():
		for q in 2:
			box(-0.55, 0.55, 1.28 + q * 0.28, 1.43 + q * 0.28, 0.03, 0.055, OLD))
	letters(Vector3(-1.12, f + 1.72, z1 + 0.03), "KEEP OUT", 0.12, 0.9, Color(0.50, 0.10, 0.08))
	letters(Vector3(1.60, 0.80, z1 + 0.03), "NO CENSUS", 0.09, 1.0, Color(0.50, 0.10, 0.08))
	turn(0.15, 0, z1, 0.0, func(): stairs(-0.55, 0.55, f - 0.01, 0.0, OLD, 0.30))
	# The aerial.
	rod(Vector3(-x - 0.10, 0.0, -1.2), Vector3(-x - 0.10, 6.4, -1.2), 0.036, GALVANIZED, 6)
	detail(true)
	for q in 4:
		rod(Vector3(-x - 0.10 - 0.5 + 0.08 * q, 6.3 - q * 0.22, -1.2), Vector3(-x - 0.10 + 0.5 - 0.08 * q, 6.3 - q * 0.22, -1.2), 0.012, ALUMINUM, 4)
	detail(false)
	_pipe(2.05, -1.45, top + 0.2, top + 1.3)
	turn(-1.75, 0.0, z1 + 0.35, 0.0, func(): turned(0, 0, [Vector2(0.27, 0.0), Vector2(0.29, 0.30), Vector2(0.27, 0.85), Vector2(0.0, 0.85)], 11, _skin(Color(0.20, 0.34, 0.46), K.PLASTIC)))
	bump(-2.05, -1.45, 0.0, 0.87, z1 + 0.05, z1 + 0.65)
	indoor(func():
		_stove_wood(2.05, f, -1.45, -90.0, 0.55)
		rod(Vector3(2.18, f + 1.4, -1.45), Vector3(2.18, top + 0.5, -1.45), 0.055, IRON, 8)
		turn(-1.55, f, z0 + 0.13, 0.0, func(): _cot(0.0, 0.0, 0.0, 0.0, Color(0.33, 0.35, 0.24, K.QUILT / 255.0)))
		_loose_board(-0.55, 0.60, f, 0.75)
		turn(-x + 0.105, f, -0.95, 90.0, func(): print_front(-0.42, 0.42, 1.05, 1.75, 0.0, print_of(K.MAP)))
		# What he had worked out.
		print_front(0.10, 1.15, 1.10, 2.05, z0 + 0.105, print_of(K.PINBOARD))
		for q: Array in [[0.3, 1.9, 1.0, 1.4], [0.5, 1.3, 0.95, 1.85]]:
			rod(Vector3(q[0], q[1], z0 + 0.12), Vector3(q[2], q[3], z0 + 0.12), 0.006, Color(0.7, 0.1, 0.1, K.CLOTH / 255.0), 3))
	indoor(func(): piece("bk_radio", -2.49, f, 0.95, 90.0, 1.35))
	indoor(func(): piece("chair", -1.35, f, 0.95, -90.0))
	indoor(func(): piece("bk_rations", 2.49, f, 0.75, -90.0, 1.1))
	indoor(func(): piece("bk_ammo_crate", 0.55, f, z0 + 0.12, 0.0))


# ------------------------------------------------------------------ around them

func _c_wild_outhouse() -> void:
	var f := 0.10
	var c := WEATHERED
	hut(-0.68, 0.68, -1.02, 0.70, f, 2.05, 0.0, "", {"front": [{"x0": -0.38, "x1": 0.38, "y0": f, "y1": f + 1.88, "door": "boards"}]}, c, _dim(c, 0.9), OLD, WOOD_FLOOR, 0.05, true)
	# The roof slopes to the back.
	for n: float in [1.0, -1.0]:
		var o := Vector3(0, 0.03 if n > 0.0 else 0.0, 0)
		quad(Vector3(-0.90, f + 2.34, 1.0) + o, Vector3(0.90, f + 2.34, 1.0) + o, Vector3(0.90, f + 2.02, -1.27) + o, Vector3(-0.90, f + 2.02, -1.27) + o, Vector3(0, 1, -0.16).normalized() * n, RUSTED if n > 0.0 else OLD, Vector2(0, 0), Vector2(0, 1.8), Vector2(2.3, 1.8), Vector2(2.3, 0))
	box(-0.68, 0.68, f + 2.03, f + 2.28, 0.64, 0.70, c, FRONT | LEFT | RIGHT, true)
	bump(-0.9, 0.9, f + 2.1, f + 2.3, -1.27, 1.0)
	indoor(func():
		box(-0.63, 0.63, f, f + 0.45, -0.97, -0.46, OLD, FRONT | TOP)
		turned(0, -0.71, [Vector2(0.15, f + 0.453), Vector2(0.0, f + 0.453)], 12, DARK)
		bump(-0.63, 0.63, f, f + 0.45, -0.97, -0.46)
		turned(0.45, -0.68, [Vector2(0.055, f + 0.451), Vector2(0.055, f + 0.56), Vector2(0.0, f + 0.56)], 9, LIGHT)
		hold("magazine rack", 6, 0.30, 0.62, f + 0.44, f + 0.60, -0.85, -0.48, "end_magazine"))


## Split wood between posts, under a strip of tin.
func _c_wild_woodrack() -> void:
	for x: float in [-1.25, 1.25]:
		for z: float in [-0.30, 0.30]:
			box(x - 0.045, x + 0.045, -0.3, 1.62 - z * 0.4, z - 0.045, z + 0.045, OLD, SIDES, true)
	if plain:
		box(-1.2, 1.2, 0.08, 1.2, -0.24, 0.24, BARK)
	else:
		for row in 7:
			for q in 15:
				if row == 6 and (q < 4 or q > 10):
					continue
				var x := -1.12 + q * 0.16 + (0.04 if row % 2 else 0.0)
				var y := 0.16 + row * 0.15
				rod(Vector3(x, y, -0.24), Vector3(x + rng.randf_range(-0.02, 0.02), y, 0.24), 0.078, _dim(BARK, rng.randf_range(0.8, 1.2)), 5)
				inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, 0.242)), func(): turned(0, 0, [Vector2(0.074, 0.0), Vector2(0.0, 0.0)], 5, _dim(CUT, rng.randf_range(0.82, 1.05))))
	for n: float in [1.0, -1.0]:
		var o := Vector3(0, 0.02 if n > 0.0 else 0.0, 0)
		quad(Vector3(-1.5, 1.46, 0.55) + o, Vector3(1.5, 1.46, 0.55) + o, Vector3(1.5, 1.80, -0.55) + o, Vector3(-1.5, 1.80, -0.55) + o, Vector3(0, 1, 0.3).normalized() * n, RUSTED, Vector2(0, 0), Vector2(0, 3.0), Vector2(1.1, 3.0), Vector2(1.1, 0))
	bump(-1.3, 1.3, 0.0, 1.3, -0.32, 0.32)


## Where the wood is split.
func _c_wild_block() -> void:
	turned(0, 0, [Vector2(0.31, -0.1), Vector2(0.27, 0.10), Vector2(0.26, 0.46)], 10, BARK)
	turned(0, 0, [Vector2(0.26, 0.46), Vector2(0.0, 0.465)], 10, CUT)
	bump(-0.24, 0.24, 0.0, 0.46, -0.24, 0.24)
	for q in 9:
		var a := q * 2.1
		var r := 0.55 + 0.09 * (q % 5)
		turn(cos(a) * r, 0.0, sin(a) * r, q * 71.0, func():
			fan([Vector3(-0.2, 0.0, 0.07), Vector3(0.2, 0.0, 0.07), Vector3(0.2, 0.11, 0.0), Vector3(-0.2, 0.11, 0.0)], Vector3(0, 0.5, 0.85), CUT, [Vector2(0, 0), Vector2(0, 0.4), Vector2(0.14, 0.4), Vector2(0.14, 0)])
			fan([Vector3(-0.2, 0.0, -0.07), Vector3(0.2, 0.0, -0.07), Vector3(0.2, 0.11, 0.0), Vector3(-0.2, 0.11, 0.0)], Vector3(0, 0.5, -0.85), BARK, [Vector2(0, 0), Vector2(0, 0.4), Vector2(0.14, 0.4), Vector2(0.14, 0)]))


## Stones, ashes, and logs to sit on.
func _c_wild_fire() -> void:
	for q in 11:
		var a := TAU * q / 11.0
		var c := _dim(FIELDSTONE, 0.70 + 0.13 * (q * 5 % 4))
		turn(cos(a) * 0.56, 0.0, sin(a) * 0.56, -rad_to_deg(a) + q * 9.0, func(): soft(-0.12, 0.12, -0.05, 0.13 + 0.05 * (q * 3 % 3), -0.16, 0.16, 0.06, c))
	turned(0, 0, [Vector2(0.54, 0.02), Vector2(0.25, 0.05), Vector2(0.0, 0.07)], 10, ASH)
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, 1.1, 1.2)), Vector3.ZERO), func(): _logs_in_fire(true))
	bump(-0.5, 0.5, 0.0, 0.16, -0.5, 0.5)
	for q: Array in [[205.0, 1.7, 0.20], [330.0, 1.8, 0.17], [90.0, 1.65, 0.22]]:
		turn(0, 0, 0, q[0], func():
			var r: float = q[2]
			rod(Vector3(-0.85, r, q[1]), Vector3(0.85, r * 0.95, q[1]), r, BARK, 8)
			_end(-0.85, r, q[1], r, -1.0, CUT)
			_end(0.85, r * 0.95, q[1], r, 1.0, CUT)
			bump(-0.85, 0.85, 0.0, r * 1.9, float(q[1]) - r * 0.8, float(q[1]) + r * 0.8))


# ------------------------------------------------------------------ what lies in the woods

## A trunk along x from one place to another, thinner and thinner.
func _trunk(a: Vector3, b: Vector3, r0: float, r1: float, c: Color, moss: bool) -> void:
	var n := 3
	for q in n:
		var p := a.lerp(b, q / float(n))
		var e := a.lerp(b, (q + 1) / float(n))
		var r := lerpf(r0, r1, q / float(n - 1))
		rod(p, e, r, c, 9)
		if moss:
			var up := Vector3(0, r * 0.22, 0)
			rod(p.lerp(e, 0.03) + up, p.lerp(e, 0.93) + up, r * 0.86, _dim(MOSS, 0.9 + 0.1 * q), 9)
		var way := e - p
		var long := way.length()
		inside(Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)) * Basis(Vector3.BACK, asin(way.y / long)), p), func(): bump(0.0, long, -r * 0.9, r * 0.9, -r * 0.75, r * 0.75))


## Blown over, with the plate of its roots standing up.
func _c_wild_thrown() -> void:
	_trunk(Vector3(-4.6, 0.72, 0.0), Vector3(6.2, 0.26, 0.5), 0.40, 0.21, BARK, false)
	_end(6.2, 0.26, 0.5, 0.21, 1.0, CUT)
	turn(-4.6, 0.72, 0.0, 0.0, func():
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.5 + 0.12), Vector3.ZERO), func():
			turned(0, 0, [Vector2(0.45, -0.25), Vector2(1.25, 0.02), Vector2(1.45, 0.22), Vector2(1.10, 0.44), Vector2(0.0, 0.52)], 10, SOIL)
			for q in 11:
				var a := TAU * q / 11.0 + 0.2 * (q % 3)
				var r := 1.55 + 0.35 * (q * 7 % 4)
				rod(Vector3(cos(a) * 0.5, 0.05, sin(a) * 0.5), Vector3(cos(a) * r, 0.22 + 0.10 * (q % 3), sin(a) * r), 0.065 if q % 2 else 0.045, _dim(BARK, 0.8), 5)))
	bump(-5.1, -4.4, 0.0, 1.9, -1.2, 1.2)
	for q: Array in [[1.2, 0.42, 1.0, 1.5], [2.6, 0.38, -0.8, 1.2], [3.8, 0.32, 0.5, 1.7], [4.9, 0.30, -1.1, 0.8]]:
		rod(Vector3(q[0], q[1], 0.30), Vector3(float(q[0]) + 0.7, float(q[1]) + float(q[3]), 0.30 + float(q[2])), 0.055, BARK, 5)


## Down for many years: moss, half sunk in.
func _c_wild_thrown_old() -> void:
	_trunk(Vector3(-4.0, 0.20, 0.3), Vector3(4.2, 0.12, -0.3), 0.38, 0.27, _dim(BARK, 0.85), true)
	_end(-4.0, 0.20, 0.3, 0.37, -1.0, _dim(CUT, 0.6))
	_end(4.2, 0.12, -0.3, 0.26, 1.0, _dim(CUT, 0.6))
	turned(-5.0, 0.4, [Vector2(0.55, -0.15), Vector2(0.42, 0.25), Vector2(0.38, 0.62), Vector2(0.20, 0.50), Vector2(0.0, 0.42)], 9, _dim(BARK, 0.85))
	turned(-5.0, 0.4, [Vector2(0.60, -0.1), Vector2(0.50, 0.12), Vector2(0.40, 0.20)], 9, MOSS)
	bump(-5.35, -4.65, 0.0, 0.6, 0.05, 0.75)
	# Shelf fungus.
	detail(true)
	for q in 6:
		var x := -3.4 + q * 1.15
		turned(x, 0.42 - q * 0.05, [Vector2(0.02, 0.24), Vector2(0.13, 0.30), Vector2(0.0, 0.33)], 8, _dim(BONE, 0.85 + 0.08 * (q % 3)))
	detail(false)


## Broken off at the height of a man, the top still hanging on.
func _c_wild_snapped() -> void:
	turned(-3.2, 0.0, [Vector2(0.52, -0.2), Vector2(0.38, 0.25), Vector2(0.34, 1.2), Vector2(0.32, 2.3)], 9, BARK)
	for q in 7:
		var a := TAU * q / 7.0
		var c := Vector3(-3.2 + cos(a) * 0.20, 2.25, sin(a) * 0.20)
		beam(c, c + Vector3(cos(a) * 0.05, 0.25 + 0.22 * (q * 3 % 4), sin(a) * 0.05), 0.12, 0.07, CUT)
	bump(-3.5, -2.9, 0.0, 2.6, -0.3, 0.3)
	_trunk(Vector3(-3.05, 2.25, 0.05), Vector3(5.6, 0.18, 0.5), 0.31, 0.16, BARK, false)
	_end(5.6, 0.18, 0.5, 0.16, 1.0, CUT)
	for q: Array in [[0.4, 1.35, 1.1, 0.9], [1.9, 1.0, -1.0, 1.1], [3.2, 0.7, 0.9, 1.2], [4.3, 0.45, -0.7, 1.0]]:
		rod(Vector3(q[0], q[1], 0.25), Vector3(float(q[0]) + 0.8, float(q[1]) + float(q[3]) * 0.7, 0.25 + float(q[2])), 0.05, BARK, 5)


## All that is left of a farm: the chimney and the first stones of the walls.
func _c_wild_ruin() -> void:
	_masonry(-0.95, -0.42, -0.4, 1.55, -3.0, -2.2)
	_masonry(0.42, 0.95, -0.4, 1.55, -3.0, -2.2)
	_masonry(-0.95, 0.95, 1.15, 1.75, -3.0, -2.2)
	box(-0.42, 0.42, -0.1, 1.15, -3.0, -2.85, CHAR, FRONT | BACK)
	_masonry(-0.62, 0.62, 1.75, 4.3, -2.95, -2.30)
	_masonry(-0.50, 0.30, 4.3, 4.65, -2.92, -2.35)
	flat(-0.42, 0.42, -2.85, -2.2, 0.03, ASH)
	for w: Array in [[-3.3, -1.0, -2.85, -2.45, 0.45], [1.0, 3.3, -2.85, -2.45, 0.30], [-3.3, -2.9, -2.45, 0.6, 0.55], [-3.3, -2.9, 1.3, 2.6, 0.25], [2.9, 3.3, -2.45, 2.6, 0.38], [-3.3, -0.7, 2.6, 3.0, 0.32], [0.7, 3.3, 2.6, 3.0, 0.50]]:
		_masonry(w[0], w[1], -0.4, w[4], w[2], w[3], _dim(FIELDSTONE, 0.92))
		soft(float(w[0]) + 0.05, float(w[1]) - 0.05, float(w[4]) - 0.03, float(w[4]) + 0.05, float(w[2]) + 0.04, float(w[3]) - 0.04, 0.04, _dim(MOSS, 0.95))
	for q: Array in [[Vector3(-2.6, 0.12, -1.8), Vector3(1.4, 0.22, 0.4)], [Vector3(-1.8, 0.10, 1.6), Vector3(2.3, 0.45, 2.7)], [Vector3(0.4, 0.10, -1.6), Vector3(2.4, 0.12, 1.6)]]:
		beam(q[0], q[1], 0.16, 0.20, CHAR)
	turn(1.9, 0.0, -1.5, 25.0, func():
		soft(-0.42, 0.42, 0.0, 0.40, -0.28, 0.28, 0.05, RUST)
		bump(-0.42, 0.42, 0.0, 0.40, -0.28, 0.28)
		hold("rusty strongbox", 60, -0.42, 0.42, 0.0, 0.42, -0.28, 0.30, "footlocker"))
	turn(-2.2, 0.0, 1.9, -20.0, func(): turned(0, 0, [Vector2(0.26, 0.0), Vector2(0.30, 0.50), Vector2(0.28, 0.50), Vector2(0.24, 0.06), Vector2(0.0, 0.06)], 10, RUST))


## Branches leaned on a pole, leaves to lie on.
func _c_wild_shelter() -> void:
	var y := 1.45
	for x: float in [-1.35, 1.35]:
		rod(Vector3(x, -0.2, 0.75), Vector3(x, y + 0.18, 0.70), 0.05, BARK, 6)
		rod(Vector3(x, y - 0.1, 0.70), Vector3(x + 0.12, y + 0.22, 0.82), 0.035, BARK, 5)
	rod(Vector3(-1.6, y, 0.72), Vector3(1.6, y + 0.04, 0.72), 0.055, BARK, 6)
	for n: float in [1.0, -1.0]:
		quad(Vector3(-1.45, 0.0, -1.05), Vector3(1.45, 0.0, -1.05), Vector3(1.45, y, 0.68), Vector3(-1.45, y, 0.68), Vector3(0, 0.77, -0.64) * n, BOUGH if n > 0.0 else _dim(BARK, 0.7), Vector2(0, 0), Vector2(0, 2.9), Vector2(2.3, 2.9), Vector2(2.3, 0))
	for q in 17:
		var x := -1.45 + q * 0.18
		var o := rng.randf_range(-0.05, 0.05)
		rod(Vector3(x, -0.05, -1.12 + o), Vector3(x + o, y + 0.12 + absf(o) * 3.0, 0.78 + absf(o) * 2.0), 0.04, _dim(BARK, rng.randf_range(0.8, 1.15)), 5)
	for q in 14:
		var t := rng.randf_range(0.05, 0.85)
		var x := rng.randf_range(-1.35, 1.35)
		var p := Vector3(x, y * t + 0.08, lerpf(-1.08, 0.68, t) - 0.06)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.70), p), func(): soft(-0.32, 0.32, -0.03, 0.05, -0.30, 0.30, 0.03, _dim(BOUGH, rng.randf_range(0.8, 1.3))))
	soft(-1.15, 1.15, 0.0, 0.13, -0.55, 0.45, 0.06, Color(0.50, 0.36, 0.20, K.TWEED / 255.0))
	var a := at * Vector3(-1.45, 0.0, -1.05)
	var b := at * Vector3(1.45, 0.0, -1.05)
	var c := at * Vector3(1.45, y, 0.70)
	var d := at * Vector3(-1.45, y, 0.70)
	solid.append_array([a, b, c, a, c, d])
	turn(0.85, 0.12, -0.1, 0.0, func(): _backpack(0.0, 0.0, 15.0, Color(0.42, 0.40, 0.24)))
	turn(-0.35, 0.10, -0.05, 90.0, func(): soft(-0.30, 0.30, 0.0, 0.10, -0.8, 0.8, 0.05, Color(0.34, 0.36, 0.26, K.QUILT / 255.0)))


## Copper, a barrel, and jars with something clear in them.
func _c_wild_still() -> void:
	for q in 9:
		var a := TAU * q / 9.0
		turn(cos(a) * 0.48 - 0.9, 0.0, sin(a) * 0.48, -rad_to_deg(a), func(): soft(-0.14, 0.14, -0.05, 0.36, -0.17, 0.17, 0.06, _dim(FIELDSTONE, 0.7 + 0.12 * (q % 3))))
	turned(-0.9, 0, [Vector2(0.44, 0.02), Vector2(0.0, 0.05)], 10, ASH)
	turned(-0.9, 0, [Vector2(0.40, 0.34), Vector2(0.52, 0.60), Vector2(0.50, 0.95), Vector2(0.26, 1.18), Vector2(0.16, 1.40), Vector2(0.0, 1.46)], 14, COPPER)
	bar([Vector3(-0.9, 1.40, 0), Vector3(-0.75, 1.62, 0), Vector3(-0.35, 1.62, 0), Vector3(0.35, 1.05, 0)], 0.045, COPPER, 7)
	turned(0.55, 0, [Vector2(0.27, 0.0), Vector2(0.32, 0.42), Vector2(0.27, 0.84), Vector2(0.25, 0.84), Vector2(0.24, 0.72), Vector2(0.0, 0.72)], 12, OLD)
	for y: float in [0.16, 0.68]:
		turned(0.55, 0, [Vector2(0.315, y - 0.02), Vector2(0.315, y + 0.02)], 12, RUST)
	rod(Vector3(0.55, 0.20, 0.30), Vector3(0.55, 0.16, 0.48), 0.018, COPPER, 5)
	bump(-1.45, -0.35, 0.0, 1.4, -0.5, 0.5)
	bump(0.25, 0.85, 0.0, 0.84, -0.3, 0.3)
	turned(0.55, 0.62, [Vector2(0.09, 0.0), Vector2(0.11, 0.14), Vector2(0.10, 0.14), Vector2(0.0, 0.02)], 9, GALVANIZED)
	turn(1.55, 0.0, 0.15, -15.0, func():
		box(-0.42, 0.42, 0.0, 0.34, -0.24, 0.24, OLD, ALL & ~BOTTOM)
		detail(true)
		for q in 8:
			turned(-0.30 + 0.20 * (q % 4), -0.10 + 0.20 * (q / 4), [Vector2(0.055, 0.341), Vector2(0.055, 0.47), Vector2(0.040, 0.50), Vector2(0.040, 0.53), Vector2(0.0, 0.53)], 8, Color(0.78, 0.84, 0.84, K.ENAMEL / 255.0))
		detail(false)
		bump(-0.42, 0.42, 0.0, 0.50, -0.24, 0.24)
		hold("crate of jars", 60, -0.42, 0.42, 0.0, 0.54, -0.24, 0.26, "bar_cabinet"))
	turn(-0.4, 0.0, -1.15, 10.0, func(): _c_woodpile())
	# A cloth over it, against rain and airplanes.
	for p: Vector3 in [Vector3(-1.9, 2.05, -1.1), Vector3(1.5, 2.15, -1.1), Vector3(-1.9, 2.3, 1.1), Vector3(1.5, 2.35, 1.1)]:
		rod(Vector3(p.x, -0.2, p.z), p, 0.038, BARK, 5)
	for n: float in [1.0, -1.0]:
		quad(Vector3(-2.0, 2.3, 1.2), Vector3(1.6, 2.35, 1.2), Vector3(1.6, 2.15, -1.2), Vector3(-2.0, 2.05, -1.2), Vector3(0, 1, -0.1).normalized() * n, Color(0.33, 0.36, 0.24, K.CLOTH / 255.0), Vector2(0, 0), Vector2(0, 3.6), Vector2(2.4, 3.6), Vector2(2.4, 0))
