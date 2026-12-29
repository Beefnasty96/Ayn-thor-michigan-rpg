class_name TrailerKit
extends RefCounted
## What hangs on the homes of a trailer park and stands around them (TrailerYards puts it there): the hitch, awnings, carports, sheds,
## bottles of gas, and everything people keep outside because there is no room inside. These are more kinds of YardKit, drawn with it.
## They look towards +z; what hangs on a wall has the wall at z = 0.

enum {HITCH = 40, AWNING, CARPORT, SHED, SHED_BARN, BOTTLES, AC, PEDESTAL, DISH, ROOF_TIRE, VENT, GRILL, LAWN_CHAIR, POOL, WASHER, SOFA, LINE, BAGS, TIRES, BEER,
	BARREL, WIN_AWNING, SLIDE, SPOOL, OIL_TANK, TV}
const KINDS := 26
## As in YardKit, from HITCH on.
const VIEW := [110.0, 230.0, 260.0, 280.0, 280.0, 100.0, 90.0, 80.0, 90.0, 120.0, 130.0, 70.0, 65.0, 80.0, 90.0, 100.0, 90.0, 65.0, 65.0, 40.0, 70.0, 140.0, 90.0, 70.0, 100.0, 60.0]
const SHADOW := [AWNING, CARPORT, SHED, SHED_BARN, SOFA, WASHER, OIL_TANK, SLIDE, BOTTLES]
const SOLID := {SHED: Vector3(1.22, 2.1, 1.52), SHED_BARN: Vector3(1.25, 2.4, 1.55), BOTTLES: Vector3(0.42, 1.2, 0.20), GRILL: Vector3(0.45, 0.9, 0.28), WASHER: Vector3(0.34, 0.92, 0.33),
	SOFA: Vector3(0.95, 0.44, 0.42), BARREL: Vector3(0.29, 0.86, 0.29), SPOOL: Vector3(0.42, 0.62, 0.42), OIL_TANK: Vector3(0.75, 1.5, 0.34), PEDESTAL: Vector3(0.14, 1.3, 0.12), SLIDE: Vector3(0.35, 0.9, 0.35),
	TV: Vector3(0.42, 0.75, 0.3)}
const AWNING_DEEP := 1.95
const AWNING_WIDE := 3.2
const CARPORT_WIDE := 3.1
const CARPORT_LONG := 5.4


static func make(kind: int) -> ArrayMesh:
	var m := YardKit.Maker.new()
	match kind:
		HITCH:
			# The frame's two beams meet in the coupler, on a jack that nobody has turned in thirty years.
			m.paint(0.17, 0.16, 0.16)
			for x: float in [-1.0, 1.0]:
				var a := Vector3(x * 0.95, 0.44, 0.0)
				var b := Vector3(x * 0.05, 0.44, 1.32)
				var d := (b - a).normalized()
				m.box(Vector3(-0.045, -0.09, 0.0), Vector3(0.045, 0.09, a.distance_to(b)), 1.0, Basis(Vector3.UP.cross(d), Vector3.UP, d), a)
			m.box(Vector3(-0.07, 0.38, 1.26), Vector3(0.07, 0.56, 1.56))
			m.paint(0.42, 0.26, 0.18)
			m.tube(Vector3(0, 0.02, 1.12), Vector3(0, 0.78, 1.12), 0.035, 0.035, 6)
			m.box(Vector3(-0.10, -0.05, 1.02), Vector3(0.10, 0.03, 1.22))
			m.paint(0.60, 0.59, 0.56)
			m.box(Vector3(-0.20, -0.15, 0.55), Vector3(0.20, 0.05, 0.75))
			m.box(Vector3(-0.10, 0.05, 0.55), Vector3(0.10, 0.35, 0.75))
		AWNING, CARPORT:
			_roof_on_posts(m, kind)
		SHED:
			# The kind that comes in a flat box: ribbed steel and two doors that slide.
			m.tint()
			m.box(Vector3(-1.2, 0.0, -1.5), Vector3(1.2, 1.75, 1.5))
			m.tint(0.88)
			for s: float in [-1.0, 1.0]:
				for k in 6:
					m.box(Vector3(s * 1.2 - 0.015, 0.05, -1.25 + k * 0.48), Vector3(s * 1.2 + 0.015, 1.72, -1.19 + k * 0.48))
			m.paint(0.82, 0.81, 0.77)
			var mid := Vector3(0, 1.6, 0)
			for s: float in [-1.0, 1.0]:
				m.face([Vector3(s * 1.3, 1.73, -1.58), Vector3(s * 1.3, 1.73, 1.58), Vector3(0, 2.12, 1.58), Vector3(0, 2.12, -1.58)], mid)
				m.tint(0.96)
				m.face([Vector3(-1.2, 1.75, s * 1.5), Vector3(1.2, 1.75, s * 1.5), Vector3(0, 2.11, s * 1.5)], mid)
				m.paint(0.82, 0.81, 0.77)
				m.box(Vector3(s * 0.38 - 0.36, 0.06, 1.5), Vector3(s * 0.38 + 0.36, 1.68, 1.53))
				m.paint(0.20, 0.20, 0.21)
				m.box(Vector3(s * 0.08 - 0.02, 0.80, 1.53), Vector3(s * 0.08 + 0.02, 0.96, 1.55))
				m.paint(0.82, 0.81, 0.77)
		SHED_BARN:
			# Like a tiny barn, on skids.
			m.tint()
			m.box(Vector3(-1.2, 0.12, -1.5), Vector3(1.2, 1.62, 1.5))
			var mid := Vector3(0, 1.5, 0)
			var line := [Vector2(-1.32, 1.55), Vector2(-0.88, 2.18), Vector2(0.0, 2.52), Vector2(0.88, 2.18), Vector2(1.32, 1.55)]
			for s: float in [-1.0, 1.0]:
				m.face([Vector3(-1.2, 1.62, s * 1.5), Vector3(1.2, 1.62, s * 1.5), Vector3(0.86, 2.15, s * 1.5), Vector3(0, 2.49, s * 1.5), Vector3(-0.86, 2.15, s * 1.5)], mid)
			m.paint(0.30, 0.29, 0.29)
			for q in 4:
				var a: Vector2 = line[q]
				var b: Vector2 = line[q + 1]
				m.sheet([Vector3(a.x, a.y, -1.6), Vector3(a.x, a.y, 1.6), Vector3(b.x, b.y, 1.6), Vector3(b.x, b.y, -1.6)])
			m.paint(0.90, 0.89, 0.85)
			for e: Array in [[-0.62, 0.62, 1.78, 1.86], [-0.66, -0.58, 0.16, 1.80], [0.58, 0.66, 0.16, 1.80], [-0.03, 0.03, 0.16, 1.80], [-1.21, -1.12, 0.12, 1.62], [1.12, 1.21, 0.12, 1.62]]:
				m.box(Vector3(e[0], e[2], 1.5), Vector3(e[1], e[3], 1.525))
			for s: float in [-1.0, 1.0]:
				m.box(Vector3(-0.05, -0.80, 0.0), Vector3(0.05, 0.80, 0.02), 1.0, Basis(Vector3.BACK, 0.36 * s), Vector3(s * 0.305, 0.97, 1.5))
			m.paint(0.36, 0.28, 0.21)
			for x: float in [-0.9, 0.9]:
				m.box(Vector3(x - 0.06, -0.12, -1.5), Vector3(x + 0.06, 0.12, 1.5))
		BOTTLES:
			# Two of a hundred pounds.
			for x: float in [-0.21, 0.21]:
				m.paint(0.86, 0.86, 0.84)
				m.turned(Vector3(x, 0, 0), [Vector2(0.17, 0.0), Vector2(0.185, 0.06), Vector2(0.185, 0.98), Vector2(0.13, 1.10), Vector2(0.04, 1.15)], 8)
				m.paint(0.74, 0.74, 0.72)
				m.tube(Vector3(x, 1.12, 0), Vector3(x, 1.26, 0), 0.085, 0.085, 6)
				m.paint(0.62, 0.50, 0.24)
				m.tube(Vector3(x, 1.22, 0), Vector3(0, 1.30, -0.12), 0.012, 0.012, 4, false)
			m.paint(0.55, 0.55, 0.53)
			m.box(Vector3(-0.06, 1.24, -0.20), Vector3(0.06, 1.38, -0.10))
			m.paint(0.60, 0.59, 0.56)
			m.box(Vector3(-0.44, -0.15, -0.22), Vector3(0.44, 0.02, 0.22))
		AC:
			# In a window, on a bracket.
			m.paint(0.84, 0.83, 0.78)
			m.box(Vector3(-0.29, 0.0, 0.0), Vector3(0.29, 0.40, 0.36))
			m.paint(0.52, 0.52, 0.50)
			for k in 5:
				m.box(Vector3(-0.25, 0.05 + k * 0.065, 0.36), Vector3(0.25, 0.085 + k * 0.065, 0.368))
			m.paint(0.70, 0.69, 0.64)
			m.box(Vector3(-0.5, 0.0, 0.005), Vector3(-0.29, 0.40, 0.03))
			m.box(Vector3(0.29, 0.0, 0.005), Vector3(0.5, 0.40, 0.03))
			m.paint(0.35, 0.35, 0.35)
			m.box(Vector3(-0.22, -0.20, 0.0), Vector3(-0.19, 0.0, 0.30), 1.0)
		PEDESTAL:
			# A post with the meter, at every lot.
			m.paint(0.46, 0.38, 0.29)
			m.box(Vector3(-0.07, -0.2, -0.07), Vector3(0.07, 1.45, 0.07))
			m.paint(0.62, 0.64, 0.65)
			m.box(Vector3(-0.15, 0.80, 0.07), Vector3(0.15, 1.35, 0.20))
			m.paint(0.80, 0.86, 0.88)
			m.tube(Vector3(0, 1.17, 0.20), Vector3(0, 1.17, 0.29), 0.085, 0.075, 8)
			m.paint(0.55, 0.57, 0.58)
			m.tube(Vector3(0.0, -0.1, 0.12), Vector3(0.0, 0.82, 0.12), 0.025, 0.025, 5, false)
		DISH:
			m.paint(0.40, 0.41, 0.42)
			m.tube(Vector3(0, -0.05, 0), Vector3(0, 0.42, 0.04), 0.022, 0.022, 5)
			m.paint(0.70, 0.71, 0.72)
			var at := Vector3(0, 0.50, 0.12)
			var tilt := Basis(Vector3.RIGHT, -0.55)
			var ring := []
			for k in 9:
				var w := TAU * k / 9.0
				ring.append(at + tilt * Vector3(cos(w) * 0.27, sin(w) * 0.30, 0.07))
			for k in 9:
				m.sheet([at, ring[k], ring[(k + 1) % 9]])
			m.paint(0.35, 0.36, 0.37)
			m.tube(at + tilt * Vector3(0, -0.28, 0.06), at + tilt * Vector3(0, -0.10, 0.38), 0.012, 0.012, 4)
			m.box(at + tilt * Vector3(0, -0.08, 0.36) - Vector3.ONE * 0.035, at + tilt * Vector3(0, -0.08, 0.36) + Vector3.ONE * 0.035)
		ROOF_TIRE:
			# So that the roof doesn't rattle.
			m.paint(0.10, 0.10, 0.105)
			m.turned(Vector3.ZERO, [Vector2(0.19, 0.03), Vector2(0.30, 0.0), Vector2(0.33, 0.05), Vector2(0.33, 0.14), Vector2(0.30, 0.19), Vector2(0.19, 0.17), Vector2(0.19, 0.03)], 10)
		VENT:
			m.paint(0.68, 0.69, 0.69)
			m.tube(Vector3(0, -0.12, 0), Vector3(0, 0.34, 0), 0.075, 0.075, 7, false)
			m.paint(0.58, 0.59, 0.59)
			m.tube(Vector3(0, 0.33, 0), Vector3(0, 0.43, 0), 0.13, 0.05, 7)
		GRILL:
			m.paint(0.12, 0.12, 0.13)
			m.box(Vector3(-0.30, 0.55, -0.22), Vector3(0.30, 0.76, 0.22))
			m.tint()
			m.box(Vector3(-0.30, 0.76, -0.22), Vector3(0.30, 0.98, 0.22), 0.72)
			m.paint(0.60, 0.61, 0.62)
			m.tube(Vector3(-0.20, 0.84, 0.235), Vector3(0.20, 0.84, 0.235), 0.014, 0.014, 5)
			m.paint(0.42, 0.33, 0.24)
			for x: float in [-0.62, 0.32]:
				m.box(Vector3(x, 0.70, -0.18), Vector3(x + 0.30, 0.73, 0.18))
			m.paint(0.16, 0.16, 0.17)
			for x: float in [-0.26, 0.22]:
				for z: float in [-0.18, 0.14]:
					m.box(Vector3(x, 0.0, z), Vector3(x + 0.04, 0.55, z + 0.04))
			m.paint(0.86, 0.86, 0.84)
			m.turned(Vector3(0, 0.10, 0), [Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.155, 0.08), Vector2(0.155, 0.24), Vector2(0.08, 0.34), Vector2(0.0, 0.36)], 7)
		LAWN_CHAIR:
			# Aluminum tubes and woven plastic.
			m.paint(0.80, 0.81, 0.82)
			for x: float in [-0.27, 0.27]:
				m.tube(Vector3(x, 0.0, 0.24), Vector3(x, 0.58, -0.12), 0.012, 0.012, 4, false)
				m.tube(Vector3(x, 0.0, -0.26), Vector3(x, 0.58, 0.20), 0.012, 0.012, 4, false)
				m.tube(Vector3(x, 0.36, -0.20), Vector3(x, 0.88, -0.36), 0.012, 0.012, 4, false)
				m.box(Vector3(x - 0.025, 0.575, -0.22), Vector3(x + 0.025, 0.60, 0.24))
			for k in 5:
				if k % 2 == 0:
					m.tint()
				else:
					m.paint(0.92, 0.91, 0.87)
				var x0 := -0.25 + k * 0.10
				m.sheet([Vector3(x0, 0.37, 0.22), Vector3(x0 + 0.10, 0.37, 0.22), Vector3(x0 + 0.10, 0.34, -0.20), Vector3(x0, 0.34, -0.20)])
				m.sheet([Vector3(x0, 0.36, -0.20), Vector3(x0 + 0.10, 0.36, -0.20), Vector3(x0 + 0.10, 0.88, -0.36), Vector3(x0, 0.88, -0.36)])
		POOL:
			m.tint()
			m.turned(Vector3.ZERO, [Vector2(0.72, 0.0), Vector2(0.80, 0.24), Vector2(0.84, 0.25), Vector2(0.76, 0.25), Vector2(0.70, 0.10)], 12)
			m.paint(0.42, 0.60, 0.62)
			m.turned(Vector3.ZERO, [Vector2(0.735, 0.13), Vector2(0.0, 0.13)], 12)
			m.paint(0.95, 0.80, 0.16)
			m.ball(Vector3(0.28, 0.17, 0.12), Vector3(0.07, 0.05, 0.09), 4, 6)
			m.ball(Vector3(0.28, 0.24, 0.17), Vector3.ONE * 0.04, 4, 6)
		WASHER:
			m.paint(0.88, 0.87, 0.82)
			m.box(Vector3(-0.34, 0.03, -0.32), Vector3(0.34, 0.90, 0.32))
			m.box(Vector3(-0.34, 0.90, -0.32), Vector3(0.34, 1.08, -0.20))
			m.paint(0.76, 0.75, 0.70)
			m.box(Vector3(-0.28, 0.90, -0.17), Vector3(0.28, 0.92, 0.28))
			m.paint(0.52, 0.33, 0.20)                # rust
			m.box(Vector3(-0.342, 0.03, -0.32), Vector3(0.20, 0.13, 0.323))
			m.box(Vector3(0.18, 0.55, 0.0), Vector3(0.344, 0.74, 0.323))
			m.paint(0.22, 0.22, 0.23)
			for x: float in [-0.2, 0.0, 0.2]:
				m.tube(Vector3(x, 1.0, -0.20), Vector3(x, 1.0, -0.165), 0.035, 0.03, 6)
		SOFA:
			m.tint()
			m.box(Vector3(-0.95, 0.10, -0.42), Vector3(0.95, 0.40, 0.42))
			m.box(Vector3(-0.95, 0.40, -0.44), Vector3(0.95, 0.86, -0.18), 0.97)
			m.tint(0.86)
			for x: float in [-0.97, 0.75]:
				m.box(Vector3(x, 0.10, -0.42), Vector3(x + 0.22, 0.62, 0.44))
			m.tint(1.12)
			for k in 3:
				if k != 1:                           # (one has gone missing)
					m.box(Vector3(-0.74 + k * 0.50, 0.40, -0.16), Vector3(-0.26 + k * 0.50, 0.53, 0.42), 0.94)
			m.paint(0.72, 0.68, 0.56)
			m.box(Vector3(-0.22, 0.405, -0.14), Vector3(0.24, 0.415, 0.40))
			m.box(Vector3(0.40, 0.55, -0.175), Vector3(0.58, 0.72, -0.165))
		LINE:
			# Two posts and the wash of a week.
			m.paint(0.62, 0.63, 0.62)
			for x: float in [-2.1, 2.1]:
				m.tube(Vector3(x, -0.2, 0), Vector3(x, 1.95, 0), 0.03, 0.03, 5)
				m.box(Vector3(x - 0.02, 1.88, -0.5), Vector3(x + 0.02, 1.93, 0.5))
			m.paint(0.88, 0.88, 0.85)
			for z: float in [-0.42, 0.42]:
				m.tube(Vector3(-2.1, 1.90, z), Vector3(2.1, 1.84, z), 0.006, 0.006, 3, false)
			var x := -1.8
			for e: Array in [[0.75, 0.95, 1], [0.42, 0.62, 0], [0.38, 0.85, 2], [0.95, 1.05, 3], [0.40, 0.58, 4]]:
				m.sway = 0.03
				match int(e[2]):
					0: m.paint(0.90, 0.89, 0.85)
					1: m.tint()
					2: m.paint(0.24, 0.32, 0.46)
					3: m.paint(0.84, 0.72, 0.68)
					4: m.paint(0.62, 0.18, 0.18)
				m.sheet([Vector3(x, 1.88, 0.42), Vector3(x + e[0], 1.88, 0.42), Vector3(x + e[0], 1.88 - e[1], 0.45), Vector3(x, 1.88 - e[1], 0.40)])
				x += float(e[0]) + 0.14
			m.sway = 0.0
		BAGS:
			for e: Array in [[-0.30, 0.0, 0.34, 0.10], [0.28, 0.06, 0.30, 0.12], [0.02, 0.34, 0.28, 0.105], [0.0, -0.05, 0.25, 0.14]]:
				m.paint(e[3], e[3], e[3] + 0.01)
				var y := 0.24 if e[0] != 0.0 else 0.48
				m.ball(Vector3(e[0], y, e[1]), Vector3(e[2], 0.28, e[2] * 0.95), 5, 7, 0.10, int(e[2] * 100.0))
				m.tube(Vector3(e[0], y + 0.24, e[1]), Vector3(e[0] + 0.03, y + 0.38, e[1]), 0.03, 0.09, 5)
			m.paint(0.60, 0.46, 0.30)
			m.box(Vector3(0.45, 0.0, -0.30), Vector3(0.85, 0.32, 0.05), 1.0, Basis(Vector3.UP, 0.2))
		TIRES:
			m.paint(0.11, 0.11, 0.115)
			for k in 3:
				m.turned(Vector3(0.03 * (k % 2), 0.20 * k, 0.02 * k), [Vector2(0.19, 0.02), Vector2(0.31, 0.0), Vector2(0.335, 0.05), Vector2(0.335, 0.15), Vector2(0.31, 0.195), Vector2(0.19, 0.18), Vector2(0.19, 0.02)], 10)
			m.box(Vector3(-0.10, -0.33, -0.33), Vector3(0.10, 0.33, 0.33), 0.8, Basis(Vector3.BACK, 0.35), Vector3(-0.52, 0.32, 0.0))
		BEER:
			m.tint()
			m.box(Vector3(-0.27, 0.0, -0.17), Vector3(0.27, 0.30, 0.17))
			m.paint(0.92, 0.91, 0.88)
			m.box(Vector3(-0.29, 0.30, -0.19), Vector3(0.29, 0.38, 0.19))
			m.paint(0.76, 0.77, 0.78)
			for e: Array in [[0.42, 0.10], [0.38, -0.14], [0.52, -0.02]]:
				m.tube(Vector3(e[0], 0.0, e[1]), Vector3(e[0], 0.12, e[1]), 0.033, 0.033, 6)
		BARREL:
			m.paint(0.42, 0.24, 0.15)
			m.turned(Vector3.ZERO, [Vector2(0.28, 0.0), Vector2(0.28, 0.28), Vector2(0.295, 0.30), Vector2(0.28, 0.32), Vector2(0.28, 0.58), Vector2(0.295, 0.60), Vector2(0.28, 0.62), Vector2(0.285, 0.86), Vector2(0.25, 0.86), Vector2(0.25, 0.66)], 9)
			m.paint(0.10, 0.09, 0.09)
			m.turned(Vector3.ZERO, [Vector2(0.26, 0.68), Vector2(0.0, 0.70)], 9)
			for k in 4:
				m.box(Vector3(-0.045, 0.14, 0.262), Vector3(0.045, 0.23, 0.29), 1.0, Basis(Vector3.UP, TAU * k / 4.0 + 0.3))
			m.paint(0.40, 0.31, 0.22)
			m.box(Vector3(-0.04, 0.55, -0.02), Vector3(0.03, 1.12, 0.05), 1.0, Basis(Vector3.BACK, 0.25))
		WIN_AWNING:
			# Aluminum slats over a window.
			for k in 7:
				if k % 2 == 0:
					m.tint()
				else:
					m.paint(0.92, 0.91, 0.87)
				var x0 := -0.63 + k * 0.18
				m.sheet([Vector3(x0, 0.0, 0.01), Vector3(x0 + 0.18, 0.0, 0.01), Vector3(x0 + 0.18, -0.36, 0.58), Vector3(x0, -0.36, 0.58)])
				m.sheet([Vector3(x0, -0.36, 0.58), Vector3(x0 + 0.18, -0.36, 0.58), Vector3(x0 + 0.18, -0.46, 0.58), Vector3(x0 + 0.02, -0.46, 0.58)])
			m.paint(0.80, 0.80, 0.78)
			for x: float in [-0.62, 0.62]:
				m.tube(Vector3(x, -0.62, 0.01), Vector3(x, -0.36, 0.56), 0.01, 0.01, 4, false)
		SLIDE:
			m.paint(0.84, 0.22, 0.18)
			for x: float in [-0.30, 0.26]:
				m.box(Vector3(x, 0.0, -0.42), Vector3(x + 0.05, 1.15, -0.30))
				m.box(Vector3(x, 0.72, -0.36), Vector3(x + 0.05, 0.80, 0.10))
			for k in 3:
				m.box(Vector3(-0.27, 0.18 + k * 0.22, -0.40), Vector3(0.27, 0.23 + k * 0.22, -0.30))
			m.paint(0.94, 0.78, 0.20)
			m.sheet([Vector3(-0.24, 0.80, -0.30), Vector3(0.24, 0.80, -0.30), Vector3(0.24, 0.72, 0.05), Vector3(-0.24, 0.72, 0.05)])
			m.sheet([Vector3(-0.24, 0.72, 0.05), Vector3(0.24, 0.72, 0.05), Vector3(0.24, 0.12, 0.95), Vector3(-0.24, 0.12, 0.95)])
			m.sheet([Vector3(-0.24, 0.12, 0.95), Vector3(0.24, 0.12, 0.95), Vector3(0.24, 0.10, 1.20), Vector3(-0.24, 0.10, 1.20)])
			for x: float in [-0.24, 0.24]:
				m.sheet([Vector3(x, 0.72, 0.05), Vector3(x, 0.84, 0.05), Vector3(x, 0.24, 0.97), Vector3(x, 0.12, 0.95)])
		SPOOL:
			# From the power company, for cards.
			m.paint(0.56, 0.44, 0.31)
			m.tube(Vector3(0, 0.0, 0), Vector3(0, 0.06, 0), 0.45, 0.45, 10)
			m.tube(Vector3(0, 0.06, 0), Vector3(0, 0.58, 0), 0.20, 0.20, 8, false)
			m.paint(0.62, 0.50, 0.36)
			m.tube(Vector3(0, 0.58, 0), Vector3(0, 0.64, 0), 0.45, 0.45, 10)
			m.paint(0.76, 0.77, 0.78)
			m.tube(Vector3(0.15, 0.64, 0.1), Vector3(0.15, 0.76, 0.1), 0.033, 0.033, 6)
			m.tube(Vector3(-0.2, 0.64, -0.12), Vector3(-0.2, 0.76, -0.12), 0.033, 0.033, 6)
			m.paint(0.30, 0.42, 0.52)
			m.tube(Vector3(-0.08, 0.64, 0.18), Vector3(-0.08, 0.67, 0.18), 0.07, 0.08, 7)
		OIL_TANK:
			m.tint()
			var ends := []
			for k in 10:
				var w := TAU * (k + 0.5) / 10.0
				ends.append(Vector3(0, 0.95 + sin(w) * (0.52 if absf(sin(w)) > 0.5 else 0.44), cos(w) * 0.32))
			for k in 10:
				var a: Vector3 = ends[k]
				var b: Vector3 = ends[(k + 1) % 10]
				m.face([a - Vector3(0.72, 0, 0), b - Vector3(0.72, 0, 0), b + Vector3(0.72, 0, 0), a + Vector3(0.72, 0, 0)], Vector3(0, 0.95, 0))
			for s: float in [-0.72, 0.72]:
				m.face(ends.map(func(p): return p + Vector3(s, 0, 0)), Vector3(0, 0.95, 0))
			m.paint(0.30, 0.30, 0.31)
			for x: float in [-0.55, 0.50]:
				for z: float in [-0.20, 0.15]:
					m.box(Vector3(x, -0.15, z), Vector3(x + 0.05, 0.62, z + 0.05))
			m.tube(Vector3(0.4, 1.40, 0), Vector3(0.4, 1.68, 0), 0.03, 0.03, 5)
			m.tube(Vector3(-0.4, 1.40, 0), Vector3(-0.4, 1.56, 0), 0.04, 0.05, 5)
		TV:
			# The big old one. It was too heavy to carry any farther.
			m.paint(0.17, 0.17, 0.18)
			m.box(Vector3(-0.42, 0.0, -0.05), Vector3(0.42, 0.72, 0.18))
			m.box(Vector3(-0.32, 0.06, -0.36), Vector3(0.32, 0.62, -0.05), 1.0)
			m.paint(0.30, 0.35, 0.36)
			m.box(Vector3(-0.35, 0.12, 0.18), Vector3(0.35, 0.66, 0.195))
			m.paint(0.08, 0.08, 0.09)
			m.sheet([Vector3(-0.05, 0.30, 0.198), Vector3(0.16, 0.42, 0.198), Vector3(0.05, 0.52, 0.198)])
	return m.mesh()


## A flat roof of aluminum on thin posts. The awning hangs on the wall and its height is that of the wall end; the carport stands alone.
static func _roof_on_posts(m: YardKit.Maker, kind: int) -> void:
	var own := kind == CARPORT
	var x := (CARPORT_WIDE if own else AWNING_WIDE) * 0.5
	var z0 := -CARPORT_LONG * 0.5 if own else 0.0
	var z1 := CARPORT_LONG * 0.5 if own else AWNING_DEEP
	var y0 := 2.45 if own else 0.0
	var y1 := 2.32 if own else -0.16
	var low := 0.0 if own else -4.0
	# Pans of sheet metal with ribs between them.
	m.paint(0.88, 0.88, 0.85)
	m.sheet([Vector3(-x, y0, z0), Vector3(x, y0, z0), Vector3(x, y1, z1), Vector3(-x, y1, z1)])
	m.paint(0.78, 0.78, 0.76)
	for k in 5:
		var at := -x + (k + 0.5) * x * 2.0 / 5.0
		m.sheet([Vector3(at, y0, z0), Vector3(at, y0 + 0.05, z0), Vector3(at, y1 + 0.05, z1), Vector3(at, y1, z1)])
	# The edge has the colour.
	m.tint()
	m.box(Vector3(-x - 0.03, y1 - 0.13, z1), Vector3(x + 0.03, y1 + 0.07, z1 + 0.04))
	for s: float in [-1.0, 1.0]:
		m.sheet([Vector3(s * (x + 0.02), y0 + 0.06, z0), Vector3(s * (x + 0.02), y0 - 0.11, z0), Vector3(s * (x + 0.02), y1 - 0.13, z1), Vector3(s * (x + 0.02), y1 + 0.07, z1)])
	if own:
		m.box(Vector3(-x - 0.03, y0 - 0.11, z0 - 0.04), Vector3(x + 0.03, y0 + 0.06, z0))
	m.paint(0.86, 0.86, 0.84)
	for s: float in [-1.0, 1.0]:
		for z: float in ([z0 + 0.25, 0.0, z1 - 0.25] if own else [z1 - 0.08]):
			m.box(Vector3(s * (x - 0.08) - 0.03, low - 0.1, z - 0.03), Vector3(s * (x - 0.08) + 0.03, lerpf(y0, y1, (z - z0) / (z1 - z0)), z + 0.03))
