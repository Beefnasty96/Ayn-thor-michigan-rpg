class_name AirfieldKit
extends PlaneKit
## What stands on an airfield besides planes, as models (CampModels): windsocks, approach lights, antennas, a weather station, the
## rotating beacon, the white cones along a strip of grass. Named "air_KIND_LOOK" like the planes. The front is the way of the angle
## in the data: for lights and signs, who looks at them from there.

const ORANGE := Color(0.90, 0.36, 0.08, K.ENAMEL / 255.0)
const LAMP := Color(0.95, 0.93, 0.80, K.ENAMEL / 255.0)
const SOCK := Color(0.92, 0.42, 0.10, K.CLOTH / 255.0)
const THINGS := ["sock", "papi", "bar", "localizer", "glide", "weather", "beacon", "cone", "guard"]


func build(name_: String) -> void:
	var p := name_.split("_")
	if not p[1] in THINGS:
		super(name_)
		return
	look = int(p[2]) if p.size() > 2 else 0
	call("_t_" + p[1])


## look 1: with a ring of white segments round it.
func _t_sock() -> void:
	rod(Vector3.ZERO, Vector3(0, 5.2 if look else 3.6, 0), 0.05, GALVANIZED if look == 0 else ORANGE, 6)
	var y := 5.1 if look else 3.5
	# It hangs half full: a light wind.
	var lean := [Vector3(0, y, 0.10), Vector3(0.0, y - 0.10, 1.0), Vector3(0.0, y - 0.36, 1.9), Vector3(0.0, y - 0.80, 2.6)]
	var radii := [0.36, 0.31, 0.25, 0.18]
	for q in 3:
		var c := SOCK if q != 1 else Color(0.90, 0.89, 0.86, K.CLOTH / 255.0)
		for k in 6:
			var u := TAU * k / 6.0
			var v := TAU * (k + 1) / 6.0
			var p := [lean[q] + Vector3(cos(u), sin(u), 0) * radii[q], lean[q] + Vector3(cos(v), sin(v), 0) * radii[q], lean[q + 1] + Vector3(cos(v), sin(v), 0) * radii[q + 1], lean[q + 1] + Vector3(cos(u), sin(u), 0) * radii[q + 1]]
			var n := Vector3(cos((u + v) * 0.5), sin((u + v) * 0.5), 0.05).normalized()
			for s: float in [1.0, -1.0]:
				quad(p[0], p[1], p[2], p[3], n * s, c if s > 0 else _dim(c, 0.6), Vector2(0, 0), Vector2(0.3, 0), Vector2(0.3, 1), Vector2(0, 1))
	bump(-0.08, 0.08, 0.0, 3.0, -0.08, 0.08)
	if look:
		box(-0.45, 0.45, -0.2, 0.12, -0.45, 0.45, CEMENT, ALL & ~BOTTOM)
		for q in 16:
			turn(0, 0, 0, q * 22.5, func(): box(-1.25, 1.25, -0.15, 0.07, 7.4, 8.1, Color(0.88, 0.88, 0.85, K.CHIPPED / 255.0), ALL & ~BOTTOM))


## Two lamps in a box low over the grass: red below, white above.
func _t_papi() -> void:
	for x: float in [-0.35, 0.35]:
		rod(Vector3(x, -0.1, 0), Vector3(x, 0.42, 0), 0.035, ORANGE, 5)
	soft(-0.55, 0.55, 0.38, 0.72, -0.45, 0.45, 0.04, ORANGE)
	for x: float in [-0.26, 0.26]:
		box(x - 0.18, x + 0.18, 0.45, 0.66, 0.45, 0.47, Color(0.12, 0.12, 0.13, K.ENAMEL / 255.0), FRONT)
		box(x - 0.13, x + 0.13, 0.56, 0.63, 0.47, 0.475, LAMP, FRONT)
		box(x - 0.13, x + 0.13, 0.48, 0.55, 0.47, 0.475, Color(0.75, 0.08, 0.06, K.ENAMEL / 255.0), FRONT)
	bump(-0.55, 0.55, 0.0, 0.72, -0.45, 0.45)


## A bar of approach lights across the way in: 5 lamps, or with look 1 just one, or with look 2 a wide one of 15.
func _t_bar() -> void:
	var n: int = [5, 1, 15][look]
	var high := 1.25
	var half := (n - 1) * 0.5
	if n > 1:
		rod(Vector3(-half, high, 0), Vector3(half, high, 0), 0.04, ORANGE, 5)
	for x: float in ([0.0] if n == 1 else [-half + 0.5, half - 0.5] if n < 6 else [-6.5, -2.2, 2.2, 6.5]):
		rod(Vector3(x, -0.3, 0), Vector3(x, high, 0), 0.045, ORANGE, 5)
		bump(x - 0.05, x + 0.05, 0.0, high, -0.05, 0.05)
	for q in n:
		var x := q - half
		pipe_z(x, high + 0.13, -0.10, 0.12, 0.10, ORANGE)
		front(x - 0.07, x + 0.07, high + 0.06, high + 0.20, 0.125, LAMP)


func pipe_z(x: float, y: float, z0: float, z1: float, r: float, c: Color) -> void:
	inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, z0)), func(): turned(0, 0, [Vector2(0.0, 0.0), Vector2(r, 0.02), Vector2(r, z1 - z0), Vector2(0.0, z1 - z0)], 7, c))


## Fourteen antennas in a row across the end of the runway.
func _t_localizer() -> void:
	for q in 14:
		var x := (q - 6.5) * 1.7
		rod(Vector3(x, -0.2, 0), Vector3(x, 1.95, 0), 0.05, ORANGE if q % 2 == 0 else WHITE_, 5)
		box(x - 0.05, x + 0.05, 1.80, 1.90, -0.2, 2.0, ORANGE if q % 2 == 0 else WHITE_)
		detail(true)
		for k in 5:
			rod(Vector3(x - 0.42 + k * 0.04, 1.85, 0.1 + k * 0.42), Vector3(x + 0.42 - k * 0.04, 1.85, 0.1 + k * 0.42), 0.015, SILVER, 4)
		detail(false)
		bump(x - 0.06, x + 0.06, 0.0, 1.9, -0.06, 0.06)
	rod(Vector3(-11.05, 0.5, 0), Vector3(11.05, 0.5, 0), 0.03, GALVANIZED, 5)
	_hut(13.5, -2.0, 2.4, 2.0)


func _hut(x: float, z: float, w: float, d: float) -> void:
	inside(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), func():
		box(-w * 0.5 - 0.2, w * 0.5 + 0.2, -0.3, 0.12, -d * 0.5 - 0.2, d * 0.5 + 0.2, CEMENT, ALL & ~BOTTOM)
		box(-w * 0.5, w * 0.5, 0.12, 2.5, -d * 0.5, d * 0.5, Color(0.84, 0.84, 0.81, K.RIBBED / 255.0), SIDES, true)
		box(-w * 0.5 - 0.1, w * 0.5 + 0.1, 2.5, 2.62, -d * 0.5 - 0.1, d * 0.5 + 0.1, WHITE_)
		box(-0.45, 0.45, 0.14, 2.15, d * 0.5, d * 0.5 + 0.03, Color(0.45, 0.47, 0.49, K.ENAMEL / 255.0), FRONT | SIDES | TOP)
		soft(0.28, 0.36, 1.05, 1.15, d * 0.5 + 0.03, d * 0.5 + 0.08, 0.01, IRON)
		box(-w * 0.5 - 0.35, -w * 0.5, 0.5, 1.3, -0.4, 0.4, Color(0.70, 0.71, 0.70, K.LOUVER / 255.0))
		bump(-w * 0.5 - 0.35, w * 0.5, 0.0, 2.6, -d * 0.5, d * 0.5)
		hold("equipment cabinet", 90, -0.5, 0.5, 0.2, 2.2, d * 0.5 - 0.6, d * 0.5 + 0.05, "utility_cabinet"))


## The mast that sends the glide path, beside where planes touch down.
func _t_glide() -> void:
	var y := 12.0
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.3, 0.3]:
			rod(Vector3(x, 0.0, z), Vector3(x * 0.6, y, z * 0.6), 0.04, ORANGE, 4)
	var n := 8
	for q in n:
		var a := y * q / n
		var b := y * (q + 1) / n
		var c := ORANGE if q % 2 == 0 else WHITE_
		for k in 4:
			var u: Vector2 = [Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(0.3, 0.3), Vector2(-0.3, 0.3)][k]
			var v: Vector2 = [Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(0.3, 0.3), Vector2(-0.3, 0.3)][(k + 1) % 4]
			var f := 1.0 - 0.4 * q / n
			var g := 1.0 - 0.4 * (q + 1) / n
			rod(Vector3(u.x * f, a, u.y * f), Vector3(v.x * g, b, v.y * g), 0.022, c, 3)
			detail(true)
			rod(Vector3(u.x * g, b, u.y * g), Vector3(v.x * g, b, v.y * g), 0.018, c, 3)
			detail(false)
	for h: float in [4.2, 8.2, 11.8]:
		box(-0.9, 0.9, h - 0.25, h + 0.25, 0.32, 0.55, WHITE_)
	box(-0.8, 0.8, -0.3, 0.15, -0.8, 0.8, CEMENT, ALL & ~BOTTOM)
	bump(-0.32, 0.32, 0.0, y, -0.32, 0.32)
	_hut(2.8, -0.5, 2.6, 2.2)


## Wind, rain, clouds: what a small airport tells pilots by radio.
func _t_weather() -> void:
	box(-2.2, 2.2, -0.2, 0.08, -0.9, 0.9, CEMENT, ALL & ~BOTTOM)
	rod(Vector3(-1.6, 0, 0), Vector3(-1.6, 9.5, 0), 0.06, WHITE_, 6)
	for q in 3:
		rod(Vector3(-1.6, 3.0 * q + 1.5, 0), Vector3(-1.6, 3.0 * q + 2.9, 0), 0.066, ORANGE, 6)
	rod(Vector3(-2.0, 9.3, 0), Vector3(-1.2, 9.3, 0), 0.025, SILVER, 4)
	box(-2.05, -1.95, 9.3, 9.6, -0.2, 0.2, IRON)
	box(-0.4, 0.3, 0.6, 1.7, -0.25, 0.25, Color(0.80, 0.81, 0.80, K.ENAMEL / 255.0))
	rod(Vector3(-0.05, 0, 0), Vector3(-0.05, 0.6, 0), 0.07, GALVANIZED, 5)
	turned(0.9, 0.0, [Vector2(0.14, 0.6), Vector2(0.14, 1.3), Vector2(0.10, 1.3)], 9, SILVER)
	rod(Vector3(0.9, 0, 0), Vector3(0.9, 0.6, 0), 0.05, GALVANIZED, 5)
	rod(Vector3(1.8, 0, 0), Vector3(1.8, 1.9, 0), 0.05, GALVANIZED, 5)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(1.8, 1.85, 0), Vector3(1.8, 1.65, 0.75 * s), 0.035, WHITE_, 5)
		box(1.7, 1.9, 1.45, 1.7, 0.7 * s - 0.12, 0.7 * s + 0.12, WHITE_)
	bump(-1.7, -1.5, 0.0, 4.0, -0.1, 0.1)
	bump(-0.4, 0.3, 0.0, 1.7, -0.25, 0.25)
	bump(0.76, 1.04, 0.0, 1.3, -0.14, 0.14)
	bump(1.7, 1.9, 0.0, 1.9, -0.8, 0.8)


## The light that turns, green and white, on its tower.
func _t_beacon() -> void:
	var y := 14.0
	for q in 7:
		var a := y * q / 7.0
		var b := y * (q + 1) / 7.0
		var c := ORANGE if q % 2 == 0 else WHITE_
		for k in 4:
			var u: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k]
			var v: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][(k + 1) % 4]
			var f := lerpf(1.1, 0.35, q / 7.0)
			var g := lerpf(1.1, 0.35, (q + 1) / 7.0)
			rod(Vector3(u.x * f, a, u.y * f), Vector3(u.x * g, b, u.y * g), 0.05, c, 4)
			rod(Vector3(u.x * f, a, u.y * f), Vector3(v.x * g, b, v.y * g), 0.028, c, 3)
			rod(Vector3(u.x * g, b, u.y * g), Vector3(v.x * g, b, v.y * g), 0.028, c, 3)
	box(-0.7, 0.7, y, y + 0.08, -0.7, 0.7, Color(0.5, 0.5, 0.5, K.TREAD / 255.0))
	rod(Vector3(0, y, 0), Vector3(0, y + 0.45, 0), 0.10, COWL, 6)
	inside(Transform3D(Basis(Vector3.UP, 0.6), Vector3(0, y + 0.75, 0)), func():
		pipe_z(0, 0, -0.5, 0.5, 0.32, WHITE_)
		front(-0.2, 0.2, -0.2, 0.2, 0.505, LAMP)
		turn(0, 0, 0, 180.0, func(): front(-0.2, 0.2, -0.2, 0.2, 0.505, Color(0.10, 0.60, 0.28, K.ENAMEL / 255.0))))
	for k in 4:
		var u: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k]
		box(u.x * 1.1 - 0.25, u.x * 1.1 + 0.25, -0.3, 0.1, u.y * 1.1 - 0.25, u.y * 1.1 + 0.25, CEMENT, ALL & ~BOTTOM)
		bump(u.x * 1.1 - 0.2, u.x * 1.1 + 0.2, 0.0, 2.6, u.y * 1.1 - 0.2, u.y * 1.1 + 0.2)


## A white cone at the edge of a strip of grass; look 1: a taller one in two colors at its ends.
func _t_cone() -> void:
	if look:
		turned(0, 0, [Vector2(0.36, -0.05), Vector2(0.20, 0.45)], 7, ORANGE)
		turned(0, 0, [Vector2(0.20, 0.45), Vector2(0.05, 0.85), Vector2(0.0, 0.86)], 7, WHITE_)
	else:
		turned(0, 0, [Vector2(0.32, -0.05), Vector2(0.05, 0.55), Vector2(0.0, 0.56)], 7, WHITE_)
	bump(-0.2, 0.2, 0.0, 0.5, -0.2, 0.2)


## Two yellow lamps that blink where a taxiway meets a runway.
func _t_guard() -> void:
	rod(Vector3(0, -0.1, 0), Vector3(0, 0.35, 0), 0.04, ORANGE, 5)
	soft(-0.36, 0.36, 0.33, 0.68, -0.09, 0.09, 0.03, Color(0.12, 0.12, 0.13, K.ENAMEL / 255.0))
	for x: float in [-0.17, 0.17]:
		inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.505, 0.09)), func(): turned(0, 0, [Vector2(0.11, 0.0), Vector2(0.11, 0.02), Vector2(0.0, 0.02)], 8, Color(0.95, 0.72, 0.10, K.ENAMEL / 255.0)))
