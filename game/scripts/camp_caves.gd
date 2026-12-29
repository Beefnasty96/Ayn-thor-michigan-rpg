class_name CampCaves
extends CampWilds
## What is in caves (Caves): dripstone, crystals, bones, what people have left there, and the timber, rails and carts of old mines.
## Fronts look along z, as everywhere in CampKit; what stands at a wall has it behind it. There is no simple version of these.

const DRIP := Color(0.68, 0.62, 0.51, K.PEBBLED / 255.0)
const QUARTZ := Color(0.74, 0.66, 0.84, K.ENAMEL / 255.0)
const STONE := Color(0.50, 0.48, 0.45, K.PEBBLED / 255.0)
const ORE := Color(0.36, 0.33, 0.31, K.PEBBLED / 255.0)
const GREEN_COPPER := Color(0.32, 0.55, 0.46, K.HAMMERED / 255.0)
const TIMBER := Color(0.36, 0.29, 0.22, K.OLD_WOOD / 255.0)
const BRASS := Color(0.72, 0.56, 0.26, K.ENAMEL / 255.0)
const OLIVE := Color(0.30, 0.33, 0.20, K.PAINT / 255.0)
const GLOWING := Color(0.45, 1.0, 0.62, K.ENAMEL / 255.0)


# ------------------------------------------------------------------ stone

## From y0 up (or down, if high < 0), thinner and thinner, with rings where it grew faster.
func _drop(x: float, z: float, y0: float, high: float, r: float, lean := 0.0) -> void:
	var line := []
	var n := 6
	for q in n + 1:
		var t := float(q) / n
		line.append(Vector2(r * pow(1.0 - t, 0.75) * (1.0 + 0.16 * sin(q * 2.3 + x * 5.0)) if q < n else 0.0, y0 + high * t))
	if high < 0.0:
		line.reverse()
	inside(Transform3D(Basis(Vector3.BACK, lean), Vector3(x, 0, z)), func(): turned(0, 0, line, 7, _dim(DRIP, rng.randf_range(0.88, 1.10))))


func _c_cave_spike_a() -> void:
	_drop(0, 0, -0.1, 1.05, 0.21)
	_drop(0.26, 0.12, -0.1, 0.50, 0.13, -0.05)
	bump(-0.13, 0.13, 0, 0.9, -0.13, 0.13)


func _c_cave_spike_b() -> void:
	_drop(0, 0, -0.1, 0.62, 0.20)
	_drop(-0.24, 0.10, -0.1, 0.38, 0.14, 0.08)
	_drop(0.08, -0.25, -0.1, 0.28, 0.12)
	bump(-0.13, 0.13, 0, 0.5, -0.13, 0.13)


func _c_cave_spike_c() -> void:
	_drop(0, 0, -0.1, 1.75, 0.27, 0.02)
	_drop(0.30, -0.12, -0.1, 0.85, 0.16, -0.04)
	_drop(-0.22, 0.24, -0.1, 0.45, 0.14)
	bump(-0.17, 0.17, 0, 1.5, -0.17, 0.17)


func _c_cave_drip_a() -> void:
	_drop(0, 0, 0.1, -0.62, 0.12)
	_drop(0.20, 0.06, 0.1, -0.36, 0.08)
	_drop(-0.13, 0.15, 0.1, -0.28, 0.07)


func _c_cave_drip_b() -> void:
	_drop(0, 0, 0.1, -1.25, 0.19)
	_drop(0.27, -0.08, 0.1, -0.70, 0.12)
	_drop(-0.18, 0.22, 0.1, -0.48, 0.10)
	_drop(-0.24, -0.16, 0.1, -0.33, 0.08)


func _c_cave_drip_c() -> void:
	_drop(0, 0, 0.1, -2.0, 0.26)
	_drop(0.34, 0.10, 0.1, -1.15, 0.16)
	_drop(-0.25, -0.22, 0.1, -0.75, 0.13)
	_drop(0.05, 0.36, 0.1, -0.50, 0.10)


## Grown together from both ends. One meter high here: it is stretched to its room.
func _c_cave_column() -> void:
	var line := []
	for q in 10:
		var t := q / 9.0
		line.append(Vector2(0.27 + 0.34 * pow(absf(t * 2.0 - 1.1), 2.2) + 0.035 * sin(q * 2.6), -0.06 + 1.12 * t))
	turned(0, 0, line, 9, DRIP)
	for q in 5:
		var a := TAU * q / 5.0 + 0.4
		turned(cos(a) * 0.38, sin(a) * 0.38, [Vector2(0.17, -0.06), Vector2(0.10, 0.10 + 0.05 * (q % 3)), Vector2(0.0, 0.20 + 0.07 * (q % 3))], 6, _dim(DRIP, 0.94))
	bump(-0.28, 0.28, 0.0, 1.0, -0.28, 0.28)


func _rock(x: float, z: float, r: float, c := STONE) -> void:
	# (One of the boulders of the woods: flat pieces, with nothing under it.)
	var form: Array = Wilds._small[rng.randi() % Wilds.SHAPES]
	var k := Vector3(r * 1.1, r * rng.randf_range(0.8, 1.05), r * rng.randf_range(0.8, 1.1))
	c = _dim(c, rng.randf_range(0.8, 1.15))
	inside(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x, r * 0.42, z)), func():
		for q in form[0].size():
			var p: Vector3 = form[0][q]
			var n: Vector3 = (form[1][q] / k).normalized()
			_b.idx.append(_b.v.size())
			_vert(p * k, n, c, Vector2(p.x + p.z * 0.4, p.y + p.z * 0.6) * r))


func _c_cave_rubble_a() -> void:
	_rock(0, 0, 0.34)
	_rock(0.42, 0.18, 0.18)
	_rock(-0.30, 0.30, 0.14)
	bump(-0.24, 0.24, 0, 0.36, -0.22, 0.22)


func _c_cave_rubble_b() -> void:
	for q in 7:
		_rock(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4), rng.randf_range(0.07, 0.17))


func _c_cave_rubble_c() -> void:
	_rock(-0.1, 0, 0.44)
	_rock(0.42, -0.10, 0.27)
	_rock(0.20, 0.42, 0.20)
	_rock(-0.50, 0.25, 0.16)
	bump(-0.40, 0.55, 0, 0.42, -0.30, 0.28)


## A shaft of quartz with a point, leaning.
func _crystal(x: float, z: float, long: float, r: float, a: float, lean: float, c := QUARTZ) -> void:
	inside(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean), Vector3(x, 0, z)), func():
		turned(0, 0, [Vector2(r * 0.85, -0.1), Vector2(r, long * 0.72), Vector2(0.0, long)], 6, _dim(c, rng.randf_range(0.8, 1.15))))


func _cluster(many: int, long: float) -> void:
	_rock(0, -0.05, 0.26, _dim(STONE, 0.8))
	for q in many:
		var a := TAU * q / many + rng.randf_range(-0.3, 0.3)
		_crystal(sin(a) * 0.09, cos(a) * 0.09, long * rng.randf_range(0.45, 1.0), rng.randf_range(0.025, 0.06), a, rng.randf_range(0.2, 0.9))
	_crystal(0, 0, long * 1.1, 0.065, 0.0, 0.1)


func _c_cave_crystal_a() -> void:
	_cluster(7, 0.42)


func _c_cave_crystal_b() -> void:
	_cluster(10, 0.62)
	bump(-0.14, 0.14, 0, 0.5, -0.14, 0.14)


func _c_cave_crystal_c() -> void:
	_cluster(5, 0.30)
	_crystal(0.32, 0.12, 0.20, 0.035, 0.6, 0.4)


## Native copper, as it stood out of the rock in the old mines: green, and red where somebody has scraped it.
func _c_cave_copper() -> void:
	_rock(0, 0, 0.27, ORE)
	for q in 6:
		var a := TAU * q / 6.0
		inside(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(0.3, 1.0)), Vector3(0, 0.10, 0)), func():
			soft(-0.035, 0.035, 0.0, rng.randf_range(0.20, 0.36), -0.012, 0.02, 0.01, COPPER if q % 3 == 0 else GREEN_COPPER))


# ------------------------------------------------------------------ bones

func _bone(a: Vector3, b: Vector3, r := 0.014) -> void:
	rod(a, b, r, BONE, 5)
	for p: Vector3 in [a, b]:
		inside(Transform3D(Basis.IDENTITY, p), func(): soft(-r * 1.7, r * 1.7, -r * 1.4, r * 1.4, -r * 1.7, r * 1.7, r, BONE))


func _ribs(z0: float, many: int, r: float) -> void:
	rod(Vector3(0, r * 1.5, z0 - 0.06), Vector3(0, r * 1.45, z0 + many * 0.075), 0.020, BONE, 5)
	for q in many:
		for s: float in [-1.0, 1.0]:
			var z := z0 + q * 0.075
			var k := r * (1.0 - 0.25 * absf(q * 2.0 / many - 0.8))
			bar([Vector3(0, r * 1.5, z), Vector3(s * k * 0.85, r * 1.25, z + 0.02), Vector3(s * k, k * 0.55, z + 0.03), Vector3(s * k * 0.55, 0.03, z + 0.03)], 0.009, BONE, 4)


func _skull_deer(x: float, y: float, z: float, horns: bool) -> void:
	inside(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.15), Vector3(x, y, z)), func():
		soft(-0.065, 0.065, 0.0, 0.12, -0.10, 0.08, 0.04, BONE)
		soft(-0.035, 0.035, 0.0, 0.07, 0.04, 0.26, 0.02, BONE)
		for s: float in [-1.0, 1.0]:
			soft(s * 0.055 - 0.018, s * 0.055 + 0.018, 0.045, 0.085, 0.005, 0.05, 0.01, DARK)
			if horns:
				var stem := [Vector3(s * 0.04, 0.11, -0.04), Vector3(s * 0.17, 0.24, -0.10), Vector3(s * 0.27, 0.40, -0.02), Vector3(s * 0.24, 0.50, 0.10)]
				bar(stem, 0.013, _dim(BONE, 0.8), 5)
				rod(stem[1], stem[1] + Vector3(s * 0.01, 0.15, 0.05), 0.009, _dim(BONE, 0.8), 4)
				rod(stem[2], stem[2] + Vector3(s * 0.02, 0.15, 0.04), 0.009, _dim(BONE, 0.8), 4))


func _c_cave_bones() -> void:
	for q in 9:
		var a := rng.randf() * TAU
		var p := Vector3(rng.randf_range(-0.5, 0.5), 0.018, rng.randf_range(-0.4, 0.4))
		var d := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.10, 0.17)
		_bone(p - d, p + d + Vector3.UP * 0.01, rng.randf_range(0.009, 0.016))
	_skull_deer(0.18, 0.0, 0.10, false)


## A whole buck, or what is left of it.
func _c_cave_bones_big() -> void:
	inside(Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0, 0.02, 0)), func(): _ribs(-0.35, 9, 0.17))
	_skull_deer(-0.18, 0.0, 0.60, true)
	for q: Array in [[-0.30, -0.30, 0.4], [0.32, 0.30, 2.0], [0.40, -0.35, 1.1], [-0.42, 0.18, 2.7]]:
		var d := Vector3(cos(q[2]), 0, sin(q[2])) * 0.17
		_bone(Vector3(q[0], 0.02, q[1]) - d, Vector3(q[0], 0.02, q[1]) + d, 0.017)


func _skull(x: float, y: float, z: float, turned_: float) -> void:
	inside(Transform3D(Basis(Vector3.UP, turned_) * Basis(Vector3.RIGHT, 0.25), Vector3(x, y, z)), func():
		soft(-0.072, 0.072, 0.04, 0.20, -0.10, 0.075, 0.055, BONE)
		soft(-0.048, 0.048, 0.0, 0.07, 0.0, 0.085, 0.02, _dim(BONE, 0.94))
		for s: float in [-1.0, 1.0]:
			soft(s * 0.032 - 0.018, s * 0.032 + 0.018, 0.085, 0.120, 0.060, 0.079, 0.006, DARK)
		soft(-0.010, 0.010, 0.055, 0.080, 0.065, 0.080, 0.003, DARK))


## Somebody who sat down at the wall and stayed: in clothes, with the bones of the hands and the skull out of them.
func _seated(shirt: Color, trousers: Color) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.05, 0.12)), func():
		soft(-0.17, 0.17, 0.05, 0.52, -0.09, 0.09, 0.06, shirt)
		soft(-0.21, 0.21, 0.42, 0.54, -0.08, 0.08, 0.05, shirt))
	_skull(0.03, 0.56, 0.04, 0.35)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(s * 0.09, 0.09, 0.14), Vector3(s * 0.15, 0.11 + (0.30 if s > 0 else 0.0), 0.56), 0.065, trousers, 7)
		rod(Vector3(s * 0.15, 0.11 + (0.30 if s > 0 else 0.0), 0.56), Vector3(s * 0.17, 0.09, 0.92), 0.052, trousers, 7)
		soft(s * 0.17 - 0.05, s * 0.17 + 0.05, 0.0, 0.24, 0.88, 0.99, 0.03, Color(0.25, 0.18, 0.12, K.LEATHER_WORN / 255.0))
		rod(Vector3(s * 0.21, 0.49, 0.02), Vector3(s * 0.29, 0.22, 0.12), 0.045, shirt, 6)
		rod(Vector3(s * 0.29, 0.22, 0.12), Vector3(s * 0.22, 0.05, 0.34), 0.036, shirt, 6)
		for f in 4:
			rod(Vector3(s * 0.22 + (f - 1.5) * 0.014, 0.04, 0.34), Vector3(s * 0.21 + (f - 1.5) * 0.020, 0.015, 0.43), 0.006, BONE, 4)
	bump(-0.22, 0.22, 0.0, 0.6, 0.0, 0.3)


func _c_cave_hiker() -> void:
	_seated(Color(0.62, 0.24, 0.15, K.QUILT / 255.0), Color(0.36, 0.35, 0.28, K.CLOTH / 255.0))
	_backpack(0.50, 0.20, -20.0, Color(0.20, 0.36, 0.45))
	# The lamp went out first.
	rod(Vector3(-0.42, 0.028, 0.42), Vector3(-0.36, 0.028, 0.60), 0.022, Color(0.85, 0.65, 0.12, K.PLASTIC / 255.0), 8)
	rod(Vector3(-0.36, 0.028, 0.60), Vector3(-0.35, 0.028, 0.63), 0.032, IRON, 8)


func _c_cave_miner() -> void:
	_seated(Color(0.34, 0.33, 0.30, K.CORDUROY / 255.0), Color(0.24, 0.24, 0.26, K.CORDUROY / 255.0))
	inside(Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.03, 0.73, 0.04)), func():
		turned(0, 0, [Vector2(0.13, 0.0), Vector2(0.10, 0.015), Vector2(0.085, 0.07), Vector2(0.0, 0.10)], 10, Color(0.30, 0.22, 0.14, K.LEATHER_WORN / 255.0))
		rod(Vector3(0, 0.05, 0.09), Vector3(0, 0.05, 0.13), 0.024, BRASS, 8))
	turn(0.52, 0.0, 0.22, -10.0, func():
		soft(-0.15, 0.15, 0.0, 0.20, -0.10, 0.10, 0.03, _dim(GALVANIZED, 0.8))
		bar([Vector3(-0.09, 0.20, 0), Vector3(-0.07, 0.27, 0), Vector3(0.07, 0.27, 0), Vector3(0.09, 0.20, 0)], 0.008, IRON, 4)
		hold("lunch pail", 20, -0.16, 0.16, 0.0, 0.28, -0.12, 0.12, "toolbox"))
	_pick(-0.55, 0.10, 0.0)


# ------------------------------------------------------------------ who was here

func _c_cave_nest() -> void:
	turned(0, 0, [Vector2(1.15, -0.02), Vector2(0.95, 0.16), Vector2(0.70, 0.13), Vector2(0.35, 0.05), Vector2(0.0, 0.04)], 12, Color(0.42, 0.31, 0.18, K.TWEED / 255.0), 1.0, 0.85)
	for q in 26:
		var a := TAU * q / 26.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(0.70, 1.10)
		var d := Vector3(-sin(a), rng.randf_range(-0.1, 0.25), cos(a) * 0.85) * rng.randf_range(0.15, 0.35)
		var p := Vector3(cos(a) * r, 0.14, sin(a) * r * 0.85)
		rod(p - d, p + d, rng.randf_range(0.006, 0.014), _dim(BARK, rng.randf_range(0.8, 1.3)), 4)
	for q in 12:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.2, 1.0)
		turn(cos(a) * r, 0.10 + 0.05 * r, sin(a) * r * 0.85, rng.randf() * 360.0, func(): soft(-0.10, 0.10, -0.02, 0.03, -0.08, 0.08, 0.01, _dim(BOUGH, rng.randf_range(0.7, 1.4))))


func _c_cave_torn_pack() -> void:
	turn(0, 0, 0, 0.0, func():
		inside(Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(0, 0.12, -0.2)), func(): _backpack(0.0, 0.0, 0.0, Color(0.55, 0.32, 0.12))))
	for q in 6:
		turn(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(0.2, 0.6), rng.randf() * 360.0, func(): soft(-0.09, 0.09, 0.0, 0.02, -0.06, 0.06, 0.008, Color(0.50, 0.29, 0.12, K.CLOTH / 255.0)))


func _c_cave_guano() -> void:
	turned(0, 0, [Vector2(1.0, -0.03), Vector2(0.62, 0.05), Vector2(0.25, 0.11), Vector2(0.0, 0.13)], 11, Color(0.19, 0.15, 0.12, K.PEBBLED / 255.0))


func _c_cave_fire() -> void:
	for q in 9:
		var a := TAU * q / 9.0
		turn(cos(a) * 0.42, 0.0, sin(a) * 0.42, -rad_to_deg(a) + q * 9.0, func(): soft(-0.10, 0.10, -0.05, 0.12 + 0.04 * (q * 3 % 3), -0.13, 0.13, 0.05, _dim(STONE, 0.62 + 0.12 * (q * 5 % 4))))
	turned(0, 0, [Vector2(0.40, 0.01), Vector2(0.2, 0.04), Vector2(0.0, 0.06)], 9, ASH)
	inside(Transform3D(Basis.IDENTITY.scaled(Vector3(0.85, 0.85, 0.85)), Vector3.ZERO), func(): _logs_in_fire(true))


func _c_cave_fire_warm() -> void:
	_c_cave_fire()
	for q in 7:
		var a := q * 2.4
		turn(cos(a) * 0.05 * q * 0.6, 0.05, sin(a) * 0.05 * q * 0.6, a * 57.0, func(): soft(-0.035, 0.035, 0.0, 0.05, -0.05, 0.05, 0.01, Color(1.0, 0.42, 0.12, K.AM_LAMP / 255.0)))


func _c_cave_bed() -> void:
	soft(-0.95, 0.95, 0.0, 0.05, 0.15, 0.80, 0.02, Color(0.30, 0.38, 0.30, K.CLOTH / 255.0))
	soft(-0.90, 0.55, 0.05, 0.17, 0.18, 0.77, 0.06, Color(0.24, 0.30, 0.42, K.QUILT / 255.0))
	soft(0.52, 0.88, 0.05, 0.16, 0.22, 0.70, 0.05, Color(0.56, 0.50, 0.40, K.CLOTH / 255.0))


func _c_cave_pack() -> void:
	_backpack(0.0, 0.16, 8.0, Color(0.42, 0.40, 0.24))
	_gas_lamp(0.36, 0.0, 0.24)


func _c_cave_cans() -> void:
	for q in 6:
		var x := rng.randf_range(-0.32, 0.32)
		var z := rng.randf_range(-0.28, 0.28)
		var c: Color = [Color(0.62, 0.20, 0.15), Color(0.68, 0.66, 0.60), Color(0.24, 0.40, 0.26)][q % 3]
		if q % 2 == 0:
			turned(x, z, [Vector2(0.036, 0.0), Vector2(0.036, 0.10), Vector2(0.031, 0.10), Vector2(0.031, 0.01), Vector2(0.0, 0.01)], 9, _skin(c, K.PAINT))
		else:
			var a := rng.randf() * TAU
			rod(Vector3(x, 0.036, z), Vector3(x + cos(a) * 0.10, 0.036, z + sin(a) * 0.10), 0.036, _skin(c, K.PAINT), 9)


func _c_cave_crate() -> void:
	piece("crate_wood", 0.0, 0.0, 0.02, 4.0)


func _c_cave_rope() -> void:
	for q in 4:
		var r := 0.17 - 0.012 * q
		var line := []
		for k in 13:
			line.append(Vector3(cos(TAU * k / 12.0) * r, 0.015 + q * 0.026, sin(TAU * k / 12.0) * r))
		bar(line, 0.014, Color(0.72, 0.50, 0.24, K.CLOTH / 255.0), 5)
	bar([Vector3(0.17, 0.02, 0), Vector3(0.40, 0.014, 0.12), Vector3(0.55, 0.014, 0.02), Vector3(0.75, 0.014, 0.15)], 0.014, Color(0.72, 0.50, 0.24, K.CLOTH / 255.0), 5)


func _c_cave_trunk() -> void:
	piece("footlocker", 0.0, 0.0, 0.04, -3.0)
	# A tarp half over it.
	soft(-0.50, 0.10, 0.36, 0.42, -0.02, 0.52, 0.02, Color(0.24, 0.32, 0.26, K.CLOTH / 255.0))
	soft(-0.52, -0.46, 0.0, 0.41, 0.0, 0.52, 0.02, Color(0.22, 0.30, 0.24, K.CLOTH / 255.0))


func _ammo_can(x: float, y: float, z: float, degrees: float) -> void:
	turn(x, y, z, degrees, func():
		soft(-0.14, 0.14, 0.0, 0.17, -0.078, 0.078, 0.012, OLIVE)
		soft(-0.147, 0.147, 0.165, 0.19, -0.083, 0.083, 0.01, _dim(OLIVE, 0.9))
		bar([Vector3(-0.07, 0.19, 0), Vector3(-0.05, 0.215, 0), Vector3(0.05, 0.215, 0), Vector3(0.07, 0.19, 0)], 0.007, IRON, 4)
		hold("ammo can", 30, -0.15, 0.15, 0.0, 0.22, -0.09, 0.09, "ammo_can"))


func _c_cave_ammo() -> void:
	_ammo_can(-0.17, 0.0, 0.14, 4.0)
	_ammo_can(0.17, 0.0, 0.13, -7.0)
	_ammo_can(-0.02, 0.192, 0.13, 12.0)
	bump(-0.32, 0.32, 0.0, 0.2, 0.04, 0.23)


func _c_cave_rifles() -> void:
	soft(-0.62, 0.62, 0.0, 0.30, 0.03, 0.42, 0.015, _skin(OLIVE, K.PLANKS))
	for x: float in [-0.42, 0.42]:
		box(x - 0.04, x + 0.04, -0.005, 0.31, 0.02, 0.43, _dim(OLIVE, 0.7), ALL & ~BOTTOM)
		soft(x - 0.03, x + 0.03, 0.17, 0.23, 0.425, 0.445, 0.006, IRON)
	bump(-0.62, 0.62, 0.0, 0.3, 0.03, 0.42)
	hold("gun crate", 70, -0.63, 0.63, 0.0, 0.32, 0.02, 0.45, "safe_gun")


# ------------------------------------------------------------------ mines

const HALF := 1.02                   ## from the middle of a drift to its posts
const CAP := 2.02                    ## under the beam

func _c_cave_timber() -> void:
	for s: float in [-1.0, 1.0]:
		rod(Vector3(s * (HALF + 0.06), -0.2, 0), Vector3(s * (HALF - 0.02), CAP + 0.04, 0), 0.095, _dim(TIMBER, 1.0 + s * 0.08), 7)
		bump(s * HALF - 0.09, s * HALF + 0.09, 0.0, CAP, -0.09, 0.09)
		detail(true)
		for q in 3:
			box(minf(s * 1.10, s * 1.18), maxf(s * 1.10, s * 1.18), 0.35 + q * 0.62, 0.55 + q * 0.62, -0.9, 0.9, _dim(TIMBER, 0.75 + 0.12 * q))
		detail(false)
	rod(Vector3(-HALF - 0.28, CAP + 0.13, 0), Vector3(HALF + 0.28, CAP + 0.12, 0), 0.11, TIMBER, 8)
	for q in 4:
		box(-0.95 + q * 0.5, -0.60 + q * 0.5, CAP + 0.23, CAP + 0.27, -1.25, 1.25, _dim(TIMBER, 0.72 + 0.1 * (q % 3)), ALL, true)


## The beam has come down on one side.
func _c_cave_timber_old() -> void:
	rod(Vector3(-HALF - 0.06, -0.2, 0), Vector3(-HALF, CAP + 0.04, 0), 0.095, TIMBER, 7)
	bump(-HALF - 0.09, -HALF + 0.09, 0.0, CAP, -0.09, 0.09)
	rod(Vector3(HALF + 0.02, -0.2, 0.05), Vector3(HALF - 0.10, 0.75, 0.10), 0.095, _dim(TIMBER, 0.9), 7)
	rod(Vector3(-HALF - 0.1, CAP + 0.12, 0), Vector3(HALF + 0.10, 1.30, 0.12), 0.11, TIMBER, 8)
	rod(Vector3(HALF - 0.2, 0.09, 0.9), Vector3(HALF - 0.35, 0.09, -0.4), 0.09, _dim(TIMBER, 0.85), 7)
	for q in 5:
		_rock(0.55 + rng.randf_range(-0.1, 0.4), rng.randf_range(-0.6, 0.6), rng.randf_range(0.09, 0.2), ORE)


## Fungus on a post, faint and green.
func _c_cave_foxfire() -> void:
	for q in 8:
		turn(-HALF + 0.09, 0.45 + q * 0.13, rng.randf_range(-0.05, 0.06), 90.0 + rng.randf_range(-35.0, 35.0), func():
			inside(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), func(): turned(0, 0.02, [Vector2(0.01, -0.012), Vector2(rng.randf_range(0.035, 0.07), 0.0), Vector2(0.0, 0.014)], 8, _skin(GLOWING, K.AM_LAMP), 1.0, 0.7)))


## Two meters of track, z along it, from 0 on.
func _c_cave_rails() -> void:
	for s: float in [-0.30, 0.30]:
		box(s - 0.018, s + 0.018, 0.07, 0.13, 0.0, 2.0, RUST, TOP | LEFT | RIGHT)
	for q in 3:
		box(-0.46, 0.46, 0.0, 0.07, 0.2 + q * 0.67, 0.36 + q * 0.67, _dim(TIMBER, 0.85 + 0.1 * q), ALL & ~BOTTOM)


func _c_cave_cart() -> void:
	for s: float in [-0.30, 0.30]:
		for z: float in [-0.36, 0.36]:
			rod(Vector3(s - 0.03, 0.27, z), Vector3(s + 0.03, 0.27, z), 0.15, IRON, 10)
		box(s - 0.03, s + 0.03, 0.36, 0.44, -0.62, 0.62, _dim(TIMBER, 0.8))
	box(-0.40, 0.40, 0.42, 0.48, -0.60, 0.60, RUST)
	for s: float in [-1.0, 1.0]:
		box(minf(s * 0.40, s * 0.44), maxf(s * 0.40, s * 0.44), 0.44, 1.02, -0.60, 0.60, RUST)
		box(-0.44, 0.44, 0.44, 1.02, minf(s * 0.60, s * 0.64), maxf(s * 0.60, s * 0.64), _dim(RUST, 0.9))
	box(-0.47, 0.47, 0.98, 1.04, 0.60, 0.67, IRON)
	box(-0.47, 0.47, 0.98, 1.04, -0.67, -0.60, IRON)
	for q in 13:
		inside(Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0)), func(): _rock(rng.randf_range(-0.26, 0.26), rng.randf_range(-0.45, 0.45), rng.randf_range(0.11, 0.19), COPPER if q == 4 else ORE))
	bump(-0.44, 0.44, 0.1, 1.05, -0.64, 0.64)
	hold("ore cart", 200, -0.45, 0.45, 0.4, 1.10, -0.66, 0.66, "toolbox")


func _c_cave_ore() -> void:
	for q in 20:
		var a := q * 2.4
		var r := 0.17 * sqrt(q)
		inside(Transform3D(Basis.IDENTITY, Vector3(0, maxf(0.42 - r * 0.6, 0.0), 0)), func(): _rock(cos(a) * r, sin(a) * r, rng.randf_range(0.12, 0.22), ORE if q % 6 else GREEN_COPPER))
	bump(-0.45, 0.45, 0.0, 0.45, -0.45, 0.45)


## A pickaxe that leans at the wall.
func _pick(x: float, z: float, degrees: float) -> void:
	turn(x, 0.0, z, degrees, func():
		inside(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0, 0.16)), func():
			rod(Vector3(0, 0.0, 0), Vector3(0, 0.90, 0), 0.018, CUT, 6)
			bar([Vector3(-0.30, 0.78, 0), Vector3(-0.15, 0.86, 0), Vector3(0, 0.88, 0), Vector3(0.15, 0.86, 0), Vector3(0.30, 0.78, 0)], 0.020, RUST, 5)))


func _c_cave_tools() -> void:
	_pick(-0.42, 0.02, 0.0)
	turn(-0.66, 0, 0.02, 0.0, func():
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0, 0.16)), func():
			rod(Vector3(0, 0.25, 0), Vector3(0, 1.25, 0), 0.017, CUT, 6)
			soft(-0.10, 0.10, 0.0, 0.28, -0.012, 0.012, 0.008, RUST)))
	turn(0.18, 0, 0.18, -6.0, func():
		box(-0.42, 0.42, 0.0, 0.36, -0.20, 0.20, TIMBER, ALL & ~BOTTOM)
		box(-0.44, 0.44, 0.36, 0.40, -0.22, 0.22, _dim(TIMBER, 1.15))
		bump(-0.42, 0.42, 0.0, 0.40, -0.20, 0.20)
		hold("miner's tool chest", 90, -0.44, 0.44, 0.0, 0.42, -0.22, 0.23, "toolbox"))


func _c_cave_powder() -> void:
	for q: Array in [[-0.28, 0.0, 0.18, 3.0], [0.26, 0.0, 0.17, -5.0], [-0.03, 0.27, 0.17, 10.0]]:
		turn(q[0], q[1], q[2], q[3], func():
			box(-0.24, 0.24, 0.0, 0.26, -0.15, 0.15, Color(0.62, 0.46, 0.28, K.PLANKS / 255.0), ALL & ~BOTTOM)
			box(-0.17, 0.17, 0.08, 0.18, 0.15, 0.153, Color(0.60, 0.14, 0.10, K.PAINT / 255.0), FRONT)
			hold("powder box", 40, -0.24, 0.24, 0.0, 0.27, -0.15, 0.16, "crate_wood"))
	bump(-0.52, 0.52, 0.0, 0.27, 0.02, 0.33)


## The timber around the way into a mine, and boards that somebody has nailed over it and somebody else has torn off.
func _c_cave_portal() -> void:
	for s: float in [-1.0, 1.0]:
		box(s * 1.18 - 0.13, s * 1.18 + 0.13, -0.5, 2.22, -0.14, 0.14, _dim(TIMBER, 1.1 + s * 0.06), ALL, true)
		bump(s * 1.18 - 0.13, s * 1.18 + 0.13, -0.5, 2.22, -0.14, 0.14)
	box(-1.62, 1.62, 2.22, 2.50, -0.16, 0.16, TIMBER)
	inside(Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-1.05, 1.25, 0.17)), func(): box(-0.30, 0.75, -0.09, 0.09, 0.0, 0.03, WEATHERED))
	inside(Transform3D(Basis(Vector3.BACK, -0.10), Vector3(0, 0, 0)), func(): box(0.80, 1.45, 0.55, 0.73, 0.15, 0.18, WEATHERED))
	turn(0.4, 0.0, 0.9, 25.0, func(): box(-0.9, 0.9, 0.0, 0.03, -0.09, 0.09, WEATHERED))
	inside(Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0.1, 2.36, 0.17)), func():
		box(-0.62, 0.62, -0.19, 0.19, 0.0, 0.03, _dim(WEATHERED, 1.25))
		pass)                            # (CaveKit writes on it)
