class_name ToolModels
extends RefCounted
## Models of the tools in CarTools, for whatever draws them: lists and floors (ItemMaker), tool boards, benches and carts (VulvaleanMaker).
## Each lies on its flat side around (0, 0, 0), what is long along x, few faces and plain colors.

const K = preload("res://scripts/skins.gd")
const St = preload("res://scripts/furniture_styles.gd")
const STEEL := St.NICKEL
const SHINY := St.CHROME
const DARK := Color(0.12, 0.12, 0.13, K.PLASTIC / 255.0)
const IRON := Color(0.24, 0.24, 0.26, K.STEEL / 255.0)
const RED := Color(0.72, 0.11, 0.08, K.ENAMEL / 255.0)
const YELLOW := Color(0.92, 0.72, 0.10, K.PLASTIC / 255.0)
const WOOD := Color(0.60, 0.42, 0.24, K.PLASTIC / 255.0)
const SCREEN := Color(0.42, 0.56, 0.44, K.ENAMEL / 255.0)
const COLORS := [Color(0.72, 0.11, 0.08), Color(0.92, 0.66, 0.10), Color(0.14, 0.32, 0.62), Color(0.16, 0.44, 0.26), Color(0.88, 0.42, 0.10)]

## Those that hang on boards, and how far they reach up and down there, in meters.
const HANG := {"adjustable_wrench": 0.26, "breaker_bar": 0.60, "torque_wrench": 0.48, "rubber_mallet": 0.34, "hacksaw": 0.44, "caliper_tool": 0.24, "spring_compressor": 0.36, "pipe_cutter": 0.34,
	"glass_cups": 0.32, "slim_jim": 0.60, "trim_tool": 0.24, "wrench": 0.26, "pliers": 0.20, "hammer": 0.32, "screwdriver": 0.24, "jumper_cables": 0.36}


static func color(v: int, skin := K.PLASTIC) -> Color:
	return Color(COLORS[posmod(v, COLORS.size())], skin / 255.0)


## Draws a tool. c: the color of its handle.
static func draw(m: FurnitureKit, id: String, c: Color) -> void:
	match id:
		"wrench": _wrench(m, 0.24, 0.0)
		"pliers":
			for s: float in [-1.0, 1.0]:
				m.rod(Vector3(-0.10, 0.012, s * 0.032), Vector3(0.03, 0.012, -s * 0.004), 0.010, c, 5)
				m.rod(Vector3(0.03, 0.012, -s * 0.004), Vector3(0.09, 0.012, s * 0.007), 0.010, STEEL, 5)
		"hammer":
			m.rod(Vector3(-0.15, 0.016, 0), Vector3(0.12, 0.016, 0), 0.013, c, 6)
			m.box(0.11, 0.145, 0.002, 0.032, -0.05, 0.055, IRON)
		"screwdriver":
			m.rod(Vector3(-0.12, 0.014, 0), Vector3(-0.02, 0.014, 0), 0.014, c, 6)
			m.rod(Vector3(-0.02, 0.014, 0), Vector3(0.12, 0.014, 0), 0.0045, SHINY, 5)
		"adjustable_wrench":
			m.soft(-0.125, 0.07, 0, 0.012, -0.011, 0.011, 0.003, c)
			m.soft(0.06, 0.105, 0, 0.016, -0.026, 0.026, 0.004, STEEL)
			m.box(0.10, 0.135, 0, 0.014, 0.010, 0.026, STEEL)
			m.box(0.10, 0.130, 0, 0.012, -0.018, -0.004, SHINY)
			m.rod(Vector3(0.082, 0.017, -0.012), Vector3(0.082, 0.017, 0.010), 0.005, SHINY, 6)
		"wrench_set":
			# A roll of cloth laid open.
			m.soft(-0.17, 0.17, 0, 0.006, -0.15, 0.15, 0.002, Color(c, K.CLOTH / 255.0))
			m.box(-0.17, 0.17, 0.006, 0.010, 0.03, 0.15, Color(c.darkened(0.25), K.CLOTH / 255.0))
			for k in 7:
				var l := 0.13 + 0.021 * k
				m.inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.14 + k * 0.046, 0.007, 0.13 - l * 0.5)), func(): _wrench(m, l - 0.03, 0.0))
		"screwdriver_set":
			m.box(-0.15, 0.15, 0, 0.018, -0.125, 0.125, DARK)
			for k in 6:
				var x := -0.12 + k * 0.048
				m.rod(Vector3(x, 0.026, 0.115), Vector3(x, 0.026, 0.02), 0.013 if k % 2 == 0 else 0.010, c if k < 4 else YELLOW, 6)
				m.rod(Vector3(x, 0.024, 0.02), Vector3(x, 0.024, -0.11 + 0.012 * k), 0.004, SHINY, 5)
		"breaker_bar":
			m.rod(Vector3(-0.29, 0.016, 0), Vector3(-0.15, 0.016, 0), 0.015, c, 7)
			m.rod(Vector3(-0.15, 0.016, 0), Vector3(0.25, 0.016, 0), 0.010, SHINY, 7)
			m.box(0.24, 0.295, 0.003, 0.029, -0.015, 0.015, SHINY)
			m.box(0.262, 0.286, 0.026, 0.046, -0.010, 0.010, SHINY)
		"torque_wrench":
			m.rod(Vector3(-0.235, 0.018, 0), Vector3(-0.09, 0.018, 0), 0.017, DARK, 8)
			m.rod(Vector3(-0.09, 0.018, 0), Vector3(-0.07, 0.018, 0), 0.018, c, 8)
			m.rod(Vector3(-0.07, 0.018, 0), Vector3(0.18, 0.018, 0), 0.012, SHINY, 8)
			m.turned(0.205, 0, [Vector2(0.026, 0.004), Vector2(0.030, 0.010), Vector2(0.030, 0.026), Vector2(0.024, 0.032), Vector2(0, 0.032)], 10, SHINY)
			m.box(0.195, 0.215, 0.030, 0.048, -0.010, 0.010, SHINY)
		"rubber_mallet":
			m.rod(Vector3(-0.17, 0.034, 0), Vector3(0.12, 0.034, 0), 0.014, WOOD, 7)
			m.rod(Vector3(0.13, 0.034, -0.055), Vector3(0.13, 0.034, 0.055), 0.034, DARK, 10)
		"hacksaw":
			m.bar([Vector3(-0.09, 0.012, -0.005), Vector3(-0.09, 0.012, -0.085), Vector3(0.20, 0.012, -0.085), Vector3(0.21, 0.012, -0.005)], 0.008, SHINY, 6)
			m.box(-0.10, 0.215, 0.011, 0.013, -0.008, 0.008, STEEL)
			m.bar([Vector3(-0.09, 0.014, 0.01), Vector3(-0.19, 0.014, 0.025), Vector3(-0.21, 0.014, -0.055), Vector3(-0.09, 0.014, -0.075)], 0.013, c, 6)
		"pipe_cutter":
			m.rod(Vector3(-0.17, 0.014, 0.015), Vector3(0.03, 0.014, 0.012), 0.013, c, 6)
			m.rod(Vector3(-0.17, 0.014, -0.035), Vector3(0.03, 0.014, -0.012), 0.013, c, 6)
			m.box(0.02, 0.07, 0.002, 0.028, -0.024, 0.024, IRON)
			var ring := []
			for k in 11:
				var t := -2.5 + 5.0 * k / 10.0
				ring.append(Vector3(0.115 + cos(t) * 0.05, 0.014, sin(t) * 0.05))
			m.bar(ring, 0.010, STEEL, 5)
		"bottle_jack":
			m.soft(-0.065, 0.065, 0, 0.022, -0.055, 0.055, 0.004, IRON)
			m.turned(-0.012, 0, [Vector2(0.044, 0.022), Vector2(0.046, 0.030), Vector2(0.046, 0.150), Vector2(0.036, 0.165), Vector2(0.022, 0.166)], 10, Color(c, K.ENAMEL / 255.0))
			m.turned(-0.012, 0, [Vector2(0.018, 0.160), Vector2(0.018, 0.192), Vector2(0.026, 0.194), Vector2(0.026, 0.206), Vector2(0, 0.206)], 9, SHINY)
			m.rod(Vector3(0.047, 0.022, 0), Vector3(0.047, 0.100, 0), 0.012, Color(c, K.ENAMEL / 255.0), 7)
			m.rod(Vector3(0.040, 0.095, 0), Vector3(0.115, 0.125, 0), 0.008, STEEL, 6)
		"floor_jack":
			var paint := Color(c, K.ENAMEL / 255.0)
			for s: float in [-1.0, 1.0]:
				m.box(-0.27, 0.27, 0.045, 0.125, s * 0.105 - 0.012, s * 0.105 + 0.012, paint)
				for x: float in [-0.23, 0.23]:
					m.rod(Vector3(x, 0.045, s * 0.118), Vector3(x, 0.045, s * 0.152), 0.045 if x > 0.0 else 0.036, IRON, 10)
			m.box(-0.24, 0.05, 0.065, 0.135, -0.055, 0.055, IRON)
			m.post(Vector3(0.0, 0.10, 0), Vector2(0.04, 0.05), Vector3(0.21, 0.145, 0), Vector2(0.035, 0.04), paint)
			m.turned(0.21, 0, [Vector2(0.050, 0.140), Vector2(0.056, 0.170), Vector2(0.046, 0.172), Vector2(0, 0.160)], 10, DARK)
			m.rod(Vector3(-0.24, 0.12, 0), Vector3(-0.66, 0.30, 0), 0.015, SHINY, 7)
			m.rod(Vector3(-0.54, 0.249, 0), Vector3(-0.68, 0.309, 0), 0.020, DARK, 7)
		"caliper_tool":
			m.bar([Vector3(0.105, 0.014, 0.05), Vector3(0.105, 0.014, -0.05), Vector3(-0.03, 0.014, -0.05), Vector3(-0.03, 0.014, 0.05)], 0.012, Color(c, K.ENAMEL / 255.0), 6)
			m.rod(Vector3(-0.115, 0.014, 0.05), Vector3(0.06, 0.014, 0.05), 0.008, SHINY, 6)
			m.rod(Vector3(0.055, 0.014, 0.05), Vector3(0.067, 0.014, 0.05), 0.024, SHINY, 10)
			m.rod(Vector3(-0.115, 0.014, 0.005), Vector3(-0.115, 0.014, 0.095), 0.006, SHINY, 6)
		"spring_compressor":
			for s: float in [-1.0, 1.0]:
				m.rod(Vector3(-0.18, 0.018, s * 0.05), Vector3(0.17, 0.018, s * 0.05), 0.010, SHINY, 6)
				m.rod(Vector3(-0.185, 0.018, s * 0.05), Vector3(-0.165, 0.018, s * 0.05), 0.017, SHINY, 6)
				for x: float in [-0.10, 0.12]:
					m.box(x - 0.02, x + 0.02, 0.002, 0.034, s * 0.05 - 0.018, s * 0.05 + 0.018, Color(c, K.ENAMEL / 255.0))
					m.bar([Vector3(x, 0.03, s * 0.05), Vector3(x, 0.062, s * 0.056), Vector3(x + (0.022 if x < 0.0 else -0.022), 0.060, s * 0.060)], 0.009, IRON, 5)
		"glass_cups":
			for x: float in [-0.10, 0.10]:
				m.turned(x, 0, [Vector2(0.058, 0), Vector2(0.060, 0.008), Vector2(0.034, 0.022), Vector2(0.030, 0.045), Vector2(0, 0.047)], 12, DARK)
			m.bar([Vector3(-0.10, 0.045, 0), Vector3(-0.075, 0.072, 0), Vector3(0.075, 0.072, 0), Vector3(0.10, 0.045, 0)], 0.013, c, 7)
			for s: float in [-1.0, 1.0]:
				m.box(s * 0.10 - 0.012, s * 0.10 + 0.012, 0.045, 0.056, -0.006, 0.042, c)
		"trim_tool":
			for k in 3:
				var z := -0.032 + k * 0.032
				m.box(-0.11, 0.06, 0, 0.007, z - 0.011, z + 0.011, c)
				m.post(Vector3(0.06, 0, z), Vector2(0.001, 0.011), Vector3(0.105, 0.012, z), Vector2(0.001, 0.007 + 0.003 * k), c.lightened(0.08))
				m.post(Vector3(0.075, 0.001, z), Vector2(0.018, 0.011), Vector3(0.075, 0.007, z), Vector2(0.016, 0.009), c)
		"multimeter":
			m.soft(-0.085, 0.085, 0, 0.034, -0.044, 0.044, 0.008, YELLOW)
			m.soft(-0.074, 0.074, 0.030, 0.038, -0.036, 0.036, 0.004, DARK)
			m.flat(0.026, 0.066, -0.028, 0.028, 0.0392, SCREEN)
			m.turned(-0.012, 0, [Vector2(0.019, 0.037), Vector2(0.018, 0.046), Vector2(0, 0.046)], 10, IRON)
			m.box(-0.026, 0.0, 0.046, 0.048, -0.002, 0.002, Color(0.9, 0.9, 0.88, K.PLASTIC / 255.0))
			for s: float in [-1.0, 1.0]:
				var w := RED if s > 0.0 else DARK
				m.bar([Vector3(-0.060, 0.038, s * 0.016), Vector3(-0.095, 0.030, s * 0.020), Vector3(-0.12, 0.005, s * 0.045), Vector3(-0.05, 0.005, s * 0.075)], 0.003, w, 4)
				m.rod(Vector3(-0.05, 0.007, s * 0.075), Vector3(0.04, 0.007, s * 0.066), 0.007, w, 6)
				m.rod(Vector3(0.04, 0.007, s * 0.066), Vector3(0.07, 0.007, s * 0.063), 0.0018, SHINY, 4)
		"scan_tool":
			m.soft(-0.10, 0.10, 0, 0.030, -0.052, 0.052, 0.010, c)
			m.soft(-0.055, 0.082, 0.026, 0.034, -0.042, 0.042, 0.004, DARK)
			m.flat(-0.012, 0.072, -0.034, 0.034, 0.0352, SCREEN)
			for k in 4:
				m.box(-0.046 + (k / 2) * 0.016, -0.034 + (k / 2) * 0.016, 0.034, 0.038, -0.022 + (k % 2) * 0.026, -0.006 + (k % 2) * 0.026, [RED, SCREEN, YELLOW, IRON][k])
			m.bar([Vector3(0.10, 0.014, 0), Vector3(0.14, 0.008, 0.01), Vector3(0.13, 0.008, 0.075), Vector3(0.0, 0.008, 0.085), Vector3(-0.05, 0.008, 0.085)], 0.005, DARK, 5)
			m.box(-0.095, -0.05, 0, 0.018, 0.068, 0.102, DARK)
		"jumper_cables":
			for q in 2:
				var w := RED if q == 0 else DARK
				var loop := []
				for k in 25:
					var t := TAU * k / 12.0
					loop.append(Vector3(cos(t) * (0.125 - 0.012 * q), 0.010 + 0.0085 * (k / 12) * 1.6 + 0.010 * q, sin(t) * (0.115 - 0.012 * q)))
				m.bar(loop, 0.0075, w, 5)
				for s: float in [-1.0, 1.0]:
					var z := (0.035 if q == 0 else -0.035)
					var x := s * 0.14
					m.rod(Vector3(s * 0.112, 0.024, z * 0.6), Vector3(x + s * 0.012, 0.014, z), 0.0075, w, 5)
					m.post(Vector3(x + s * 0.012, 0.004, z), Vector2(0.004, 0.009), Vector3(x + s * 0.075, 0.004, z + 0.010), Vector2(0.008, 0.006), w)
					m.box(minf(x + s * 0.01, x + s * 0.07), maxf(x + s * 0.01, x + s * 0.07), 0.0, 0.018, z - 0.012, z + 0.012, w)
					m.box(minf(x + s * 0.07, x + s * 0.105), maxf(x + s * 0.07, x + s * 0.105), 0.002, 0.014, z - 0.009, z + 0.009, Color(0.72, 0.42, 0.22, K.BRUSHED / 255.0))
		"jump_pack":
			m.soft(-0.11, 0.11, 0, 0.15, -0.05, 0.05, 0.012, c)
			m.box(-0.095, 0.095, 0.035, 0.115, 0.050, 0.053, DARK)
			m.front(-0.06, -0.01, 0.06, 0.09, 0.0540, SCREEN)
			m.rod(Vector3(0.045, 0.075, 0.050), Vector3(0.045, 0.075, 0.064), 0.015, RED, 9)
			m.bar([Vector3(-0.07, 0.148, 0), Vector3(-0.06, 0.182, 0), Vector3(0.06, 0.182, 0), Vector3(0.07, 0.148, 0)], 0.011, DARK, 6)
			for s: float in [-1.0, 1.0]:
				var w := RED if s > 0.0 else DARK
				m.box(minf(s * 0.110, s * 0.130), maxf(s * 0.110, s * 0.130), 0.045, 0.125, -0.012, 0.012, w)
				m.bar([Vector3(s * 0.12, 0.045, 0), Vector3(s * 0.135, 0.015, 0), Vector3(s * 0.105, 0.010, 0)], 0.006, w, 5)
		"slim_jim":
			m.box(-0.29, 0.29, 0, 0.0025, -0.013, 0.013, SHINY)
			m.box(-0.29, -0.235, 0, 0.0028, 0.011, 0.024, SHINY)
			m.box(0.20, 0.30, 0, 0.010, -0.017, 0.017, c)
		"tire_pump":
			m.box(-0.115, 0.115, 0, 0.010, -0.045, 0.045, IRON)
			m.turned(0, 0, [Vector2(0.024, 0.010), Vector2(0.022, 0.016), Vector2(0.022, 0.400), Vector2(0.026, 0.402), Vector2(0.026, 0.420), Vector2(0, 0.420)], 9, Color(c, K.ENAMEL / 255.0))
			m.rod(Vector3(0, 0.42, 0), Vector3(0, 0.475, 0), 0.006, SHINY, 6)
			m.rod(Vector3(-0.10, 0.485, 0), Vector3(0.10, 0.485, 0), 0.014, DARK, 7)
			m.bar([Vector3(0.022, 0.03, 0), Vector3(0.07, 0.05, 0.02), Vector3(0.075, 0.22, 0.02), Vector3(0.05, 0.34, 0.01), Vector3(0.026, 0.36, 0)], 0.006, DARK, 5)
		"tire_plugs":
			m.soft(-0.085, 0.085, 0, 0.028, -0.055, 0.055, 0.006, c)
			m.box(-0.076, 0.076, 0.028, 0.031, -0.046, 0.046, DARK)
			for k in 4:
				m.rod(Vector3(-0.066, 0.034, -0.036 + k * 0.011), Vector3(0.004, 0.034, -0.036 + k * 0.011), 0.004, Color(0.34, 0.20, 0.12, K.PLASTIC / 255.0), 5)
			for x: float in [0.026, 0.058]:
				m.rod(Vector3(x, 0.036, 0.040), Vector3(x, 0.036, -0.030), 0.003, SHINY, 5)
				m.rod(Vector3(x - 0.014, 0.038, 0.036), Vector3(x + 0.014, 0.038, 0.036), 0.007, RED, 6)


## A wrench with an open and a ring end, w long.
static func _wrench(m: FurnitureKit, l: float, y: float) -> void:
	var k := l / 0.24
	m.box(-l * 0.5, l * 0.42, y, y + 0.007 * k, -0.009 * k, 0.009 * k, STEEL)
	for s: float in [-1.0, 1.0]:
		m.box(-l * 0.5 - 0.024 * k, -l * 0.5 + 0.004 * k, y, y + 0.009 * k, s * 0.014 * k - 0.007 * k, s * 0.014 * k + 0.007 * k, STEEL)
	m.turned(l * 0.5, 0, [Vector2(0.010 * k, y), Vector2(0.020 * k, y), Vector2(0.020 * k, y + 0.010 * k), Vector2(0.010 * k, y + 0.010 * k), Vector2(0.010 * k, y)], 8, STEEL)


## On a board at x, y (its middle), z in front of it, its head up.
static func hung(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Vector3(x, y, z))
