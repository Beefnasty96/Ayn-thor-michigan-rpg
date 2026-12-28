class_name AirportKit
extends AirfieldKit
## Control towers, as models (CampModels), named "air_tower_HEIGHT_WIDTH", both in tenths of a meter: a square shaft with a room full of
## radios at its foot, stairs up inside it, and on top the cab with glass all round, a balcony, and chairs for those who aren't
## coming back. One walks up all the way. The door is in the front.

const SHAFT := Color(0.76, 0.75, 0.71, K.PAINT / 255.0)
const RIB := Color(0.58, 0.57, 0.54, K.PAINT / 255.0)
const INNER := Color(0.70, 0.72, 0.70, K.PAINT / 255.0)
const ROOFING := Color(0.30, 0.31, 0.33, K.PEBBLED / 255.0)
const RAIL := Color(0.86, 0.70, 0.14, PAINTS)
const DESK := Color(0.30, 0.33, 0.36, K.PAINT / 255.0)
const STEP := Color(0.46, 0.48, 0.49, K.TREAD / 255.0)
const FLOORING := Color(0.26, 0.29, 0.33, K.CLOTH / 255.0)
const SMOKED := Color(0.12, 0.17, 0.20, K.ENAMEL / 255.0)

const WALL := 0.25
const GROUND := 0.15
const LANDING := 1.15
const LANE := 1.2
const CAB := 4.2                         ## from the cab's floor to the top of what the scan saw
const SILL := 0.78
const HEAD := 2.95
const LEAN := 0.42                       ## the glass leans out, so that nothing is mirrored in it


func build(name_: String) -> void:
	var p := name_.split("_")
	if p[1] != "tower":
		super(name_)
		return
	_tower(float(p[2]) * 0.1, float(p[3]) * 0.1)


func _tower(high: float, wide: float) -> void:
	var r := wide * 0.5
	var a := r - WALL
	var cab := high - CAB
	# From afar.
	if plain:
		box(-r, r, -1.0, cab - 1.7, -r, r, SHAFT, SIDES)
		for s: float in [-1.0, 1.0]:
			box(r * 0.45 * s - 0.35, r * 0.45 * s + 0.35, 0.0, cab - 1.7, -r - 0.12, r + 0.12, RIB, FRONT | BACK)
			box(-r - 0.12, r + 0.12, 0.0, cab - 1.7, r * 0.45 * s - 0.35, r * 0.45 * s + 0.35, RIB, LEFT | RIGHT)
		post(Vector3(0, cab - 1.7, 0), Vector2(r, r), Vector3(0, cab - 0.2, 0), Vector2(r + 1.25, r + 1.25), SHAFT)
		box(-r - 1.25, r + 1.25, cab - 0.2, cab + 0.02, -r - 1.25, r + 1.25, RIB, SIDES | TOP)
		box(-r, r, cab, cab + SILL, -r, r, SHAFT, SIDES)
		post(Vector3(0, cab + SILL, 0), Vector2(r, r), Vector3(0, cab + HEAD, 0), Vector2(r + LEAN, r + LEAN), SMOKED)
		box(-r - 0.9, r + 0.9, cab + HEAD, cab + HEAD + 0.38, -r - 0.9, r + 0.9, ROOFING)
		return
	_shaft(r, a, cab)
	_stairs_up(a, cab)
	_foot(r, a, cab)
	_cab(r, a, cab)
	_on_roof(r, cab + HEAD + 0.38)


func _shaft(r: float, a: float, cab: float) -> void:
	var top := cab - 0.2
	var door := {"x0": -0.5, "x1": 0.5, "y0": GROUND, "y1": GROUND + 2.1, "door": "steel"}
	turn(0, 0, r, 0.0, func(): wall(oblong(-r, r, -1.0, 3.4), [door], WALL, SHAFT, INNER, RIB))
	box(-r, r, 3.4, top, a, r, SHAFT, FRONT | BACK)
	bump(-r, r, 3.4, top, a, r)
	box(-r, r, -1.0, top, -r, -a, SHAFT, BACK)
	front(-a, a, GROUND, top, -a, INNER)
	bump(-r, r, -1.0, top, -r, -a)
	for s: float in [-1.0, 1.0]:
		var x := [minf(a * s, r * s), maxf(a * s, r * s)]
		box(x[0], x[1], -1.0, top, -r, r, SHAFT, LEFT | RIGHT)
		bump(x[0], x[1], -1.0, top, -r, r)
		# Ribs up the shaft and between them, in front, small windows.
		box(r * 0.45 * s - 0.35, r * 0.45 * s + 0.35, 0.0, cab - 1.7, r, r + 0.12, RIB, FRONT | LEFT | RIGHT)
		box(r * 0.45 * s - 0.35, r * 0.45 * s + 0.35, 0.0, cab - 1.7, -r - 0.12, -r, RIB, BACK | LEFT | RIGHT)
		box(minf(r * s, (r + 0.12) * s), maxf(r * s, (r + 0.12) * s), 0.0, cab - 1.7, r * 0.45 - 0.35, r * 0.45 + 0.35, RIB, SIDES)
		box(minf(r * s, (r + 0.12) * s), maxf(r * s, (r + 0.12) * s), 0.0, cab - 1.7, -r * 0.45 - 0.35, -r * 0.45 + 0.35, RIB, SIDES)
	var y := 5.2
	while y < cab - 4.0:
		front(-0.45, 0.45, y, y + 1.2, r + 0.012, SMOKED)
		box(-0.52, 0.52, y - 0.08, y, r, r + 0.06, RIB, FRONT | TOP | BOTTOM | LEFT | RIGHT)
		y += 3.6
	# It gets wider under the cab.
	post(Vector3(0, cab - 1.7, 0), Vector2(r + 0.13, r + 0.13), Vector3(0, top, 0), Vector2(r + 1.25, r + 1.25), SHAFT)
	soft(-0.62, 0.62, GROUND + 2.35, GROUND + 2.5, r, r + 0.9, 0.03, RIB)
	box(-1.0, 1.0, -0.6, GROUND - 0.01, r, r + 1.3, CEMENT, FRONT | TOP | LEFT | RIGHT)
	bump(-1.0, 1.0, -0.6, GROUND - 0.01, r, r + 1.3)
	turn(0, 0, 0, 0.0, func(): stairs(-1.0, 1.0, GROUND - 0.02, r + 1.3, CEMENT, 0.35))
	letters(Vector3(0, GROUND + 2.72, r + 0.02), "CONTROL TOWER", 0.20, minf(2.6, r), Color(0.16, 0.20, 0.26))
	letters(Vector3(1.05, GROUND + 1.6, r + 0.02), "NO ADMITTANCE", 0.06, 0.8, Color(0.60, 0.12, 0.10))


static func _flights(a: float, cab: float) -> int:
	var total := cab - GROUND
	return clampi(roundi(total / (a - LANDING)), 1, maxi(1, floori(total / 2.3)))


## The way from the step before the door up into the cab, for tests.
static func route(high: float, wide: float) -> PackedVector3Array:
	var r := wide * 0.5
	var a := r - WALL
	var cab := high - CAB
	var total := cab - GROUND
	var n := _flights(a, cab)
	var side := -1.0 if (n - 1) % 2 == 0 else 1.0
	var zw := -a + 2.0 * LANE + 0.1
	var out := PackedVector3Array([Vector3(0, GROUND, r + 0.7), Vector3(0, GROUND, a - 0.9), Vector3(side * (a - 0.55), GROUND, zw + 0.75), Vector3(side * (a - 0.55), GROUND, zw - 0.5)])
	for q in n:
		var at_wall := (n - 1 - q) % 2 == 0
		var dir := 1.0 if at_wall else -1.0
		var z := (-a if at_wall else -a + LANE + 0.1) + LANE * 0.5
		out.append(Vector3(-dir * (a - 0.5), GROUND + total * q / n, z))
		out.append(Vector3(dir * (a - 0.5), GROUND + total * (q + 1) / n, z))
	out.append(Vector3(a - 0.6, cab, -a + LANE + 0.75))
	out.append(Vector3(0.6, cab, 0.4))
	return out


## Flights that go back and forth along the back wall. The last one ends in the cab.
func _stairs_up(a: float, cab: float) -> void:
	var run := 2.0 * (a - LANDING)
	var total := cab - GROUND
	var n := _flights(a, cab)
	var rise := total / n
	var x := a - LANDING
	for q in n:
		var at_wall := (n - 1 - q) % 2 == 0
		var dir := 1.0 if at_wall else -1.0
		var z0 := -a if at_wall else -a + LANE + 0.1
		var z1 := z0 + LANE
		var y0 := GROUND + q * rise
		var y1 := y0 + rise
		var steps := ceili(rise / 0.2)
		for k in steps:
			var xa := lerpf(-x, x, float(k) / steps) * dir
			var xb := lerpf(-x, x, float(k + 1) / steps) * dir
			var y := y0 + rise * (k + 1) / steps
			box(minf(xa, xb), maxf(xa, xb) + 0.02, y - 0.05, y, z0 + 0.04, z1 - 0.04, STEP, (LEFT if dir > 0.0 else RIGHT) | TOP | BOTTOM)
		for z: float in [z0 + 0.03, z1 - 0.03]:
			quad(Vector3(-x * dir, y0 - 0.12, z), Vector3(x * dir, y1 - 0.12, z), Vector3(x * dir, y1 + 0.10, z), Vector3(-x * dir, y0 + 0.10, z), Vector3(0, 0, 1), GALVANIZED, Vector2.ZERO, Vector2(4, 0), Vector2(4, 0.2), Vector2(0, 0.2))
		# A rail on the side of the other flight.
		var zr := z1 - 0.05 if at_wall else z0 + 0.05
		rod(Vector3(-x * dir, y0 + 0.95, zr), Vector3(x * dir, y1 + 0.95, zr), 0.022, RAIL, 5)
		for k in 4:
			var f := (k + 0.5) / 4.0
			rod(Vector3(lerpf(-x, x, f) * dir, lerpf(y0, y1, f), zr), Vector3(lerpf(-x, x, f) * dir, lerpf(y0, y1, f) + 0.95, zr), 0.016, RAIL, 4)
		var p := [at * Vector3(-(x + 0.06) * dir, y0 + 0.005, z0), at * Vector3(-(x + 0.06) * dir, y0 + 0.005, z1), at * Vector3((x + 0.02) * dir, y1 + 0.005, z1), at * Vector3((x + 0.02) * dir, y1 + 0.005, z0)]
		solid.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
		if q < n - 1:
			var xs := [minf(x * dir, a * dir), maxf(x * dir, a * dir)]
			box(xs[0], xs[1], y1 - 0.12, y1, -a, -a + 2.0 * LANE + 0.1, STEP, ALL)
			bump(xs[0], xs[1], y1 - 0.12, y1, -a, -a + 2.0 * LANE + 0.1)
			front(xs[0] + 0.35, xs[1] - 0.35, y1 + 1.55, y1 + 1.72, -a + 0.02, Color(0.92, 0.88, 0.62, K.PAINT / 255.0))
	# Nobody falls from one flight onto the other.
	bump(-x, x, GROUND, cab - 0.25, -a + LANE + 0.03, -a + LANE + 0.07)
	# The wall between the stairs and the rest of the shaft, with the way in at the foot.
	var from := -1.0 if (n - 1) % 2 == 0 else 1.0
	var zw := -a + 2.0 * LANE + 0.1
	var gap := {"x0": minf(from * (a - 0.05), from * (a - 1.05)), "x1": maxf(from * (a - 0.05), from * (a - 1.05)), "y0": GROUND, "y1": GROUND + 2.1, "open": true}
	for side_: Array in [[-a, gap.x0], [gap.x1, a]]:
		if side_[1] - side_[0] > 0.02:
			box(side_[0], side_[1], GROUND, cab - 0.2, zw, zw + 0.12, INNER, FRONT | BACK | LEFT | RIGHT)
			bump(side_[0], side_[1], GROUND, cab - 0.2, zw, zw + 0.12)
	box(gap.x0, gap.x1, gap.y1, cab - 0.2, zw, zw + 0.12, INNER, FRONT | BACK | BOTTOM)
	bump(gap.x0, gap.x1, gap.y1, cab - 0.2, zw, zw + 0.12)


## The room at the foot: radios, batteries, the lockers of the controllers.
func _foot(r: float, a: float, cab: float) -> void:
	box(-r, r, -1.0, GROUND, -r, r, Color(0.52, 0.53, 0.52, K.PAINT / 255.0), TOP)
	bump(-r, r, -0.6, GROUND, -r, r)
	var zw := -a + 2.0 * LANE + 0.22
	flat(-a, a, zw, a, 3.1, INNER, false)
	bump(-a, a, 3.1, 3.2, zw, a)
	front(-0.6, 0.6, 3.085, 3.09, 0.0, LAMP)
	var deep := a - zw
	# (On the side where the stairs don't begin.)
	var s := 1.0 if _flights(a, cab) % 2 == 1 else -1.0
	for q in 3:
		piece("o_rack_cabinet" if q != 1 else "o_rack_open", (a - 0.02) * s, GROUND, zw + 0.45 + q * 0.72, -90.0 * s)
	if deep > 3.4:
		piece("o_locker_staff", (-a + 0.02) * s, GROUND, zw + deep * 0.62, 90.0 * s)
	piece("o_ups", 0.25, GROUND, zw + 0.02, 0.0)
	piece("o_print_map", 0.3, GROUND, zw + 0.02, 0.0)
	piece("o_extinguisher", (-a + 0.01) * s, GROUND, a - 0.4, 90.0 * s)


func _cab(r: float, a: float, cab: float) -> void:
	var x := a - LANDING
	var hole := [-x, x, -a, -a + LANE + 0.06]
	# The floor, but for where the stairs come up.
	for f: Array in [[-r, r, hole[3], r], [-r, hole[0], -r, hole[3]], [hole[1], r, -r, hole[3]], [hole[0], hole[1], -r, hole[2]]]:
		box(f[0], f[1], cab - 0.2, cab, f[2], f[3], FLOORING, TOP | BOTTOM)
		bump(f[0], f[1], cab - 0.2, cab, f[2], f[3])
	# (Its edges in the hole.)
	box(hole[0], hole[1], cab - 0.2, cab, hole[3] - 0.01, hole[3], INNER, BACK)
	front(hole[0], hole[1], cab - 0.21, cab, -a, INNER)
	for s: float in [hole[0], hole[1]]:
		side(s, cab - 0.2, cab, -a, hole[3], INNER, s < 0.0)
	var o := r + 1.25
	# The balcony.
	for f: Array in [[-o, o, r, o], [-o, o, -o, -r], [-o, -r, -r, r], [r, o, -r, r]]:
		box(f[0], f[1], cab - 0.2, cab - 0.02, f[2], f[3], STEP, TOP | BOTTOM)
		bump(f[0], f[1], cab - 0.2, cab - 0.02, f[2], f[3])
	for q in 4:
		turn(0, 0, 0, q * 90.0, func():
			box(-o, o, cab - 0.2, cab - 0.02, o - 0.02, o, RIB, FRONT)
			for y: float in [0.38, 0.72, 1.08]:
				rod(Vector3(-o, cab + y, o - 0.05), Vector3(o, cab + y, o - 0.05), 0.024, RAIL, 5)
			for k in 7:
				rod(Vector3(lerpf(-o, o, k / 6.0), cab, o - 0.05), Vector3(lerpf(-o, o, k / 6.0), cab + 1.08, o - 0.05), 0.024, RAIL, 5)
			bump(-o, o, cab, cab + 1.12, o - 0.08, o - 0.02)
			# The wall under the glass, and the frames that hold it.
			var gap: Array = [] if q != 1 else [a * 0.38, a * 0.38 + 1.0]                 # the door to the balcony, on one side
			for part: Array in ([[-r, r]] if gap.is_empty() else [[-r, gap[0]], [gap[1], r]]):
				box(part[0], part[1], cab, cab + SILL, a, r, SHAFT, FRONT | BACK | TOP | LEFT | RIGHT)
				bump(part[0], part[1], cab, cab + SILL, a, r)
				bump(part[0], part[1], cab + SILL, cab + HEAD, a + 0.12, r + 0.12)
			var n := maxi(4, roundi(r / 0.8))
			for k in n + 1:
				var u := lerpf(-1.0, 1.0, float(k) / n)
				var from := cab + SILL
				if not gap.is_empty() and u * r > gap[0] - 0.12 and u * r < gap[1] + 0.12:
					continue
				var thick := 0.075 if k in [0, n] else 0.032
				post(Vector3(u * (r - thick), from, r - 0.1), Vector2(thick, 0.06), Vector3(u * (r + LEAN - thick), cab + HEAD, r - 0.1 + LEAN), Vector2(thick, 0.06), DARK)
			if not gap.is_empty():
				for x_: float in gap:
					box(x_ - 0.05, x_ + 0.05, cab, cab + HEAD, r - 0.12, r, DARK)
				box(gap[0], gap[1], cab + 2.1, cab + 2.2, r - 0.12, r, DARK)
				bump(gap[0], gap[1], cab + 2.1, cab + HEAD, r - 0.12, r)
				_hang_door({"x0": gap[0], "x1": gap[1], "y0": cab, "y1": cab + 2.1, "door": "steel"}, 0.12))
	# Under the roof it is dark, against the glare.
	var e := r + 0.9
	box(-e, e, cab + HEAD, cab + HEAD + 0.38, -e, e, ROOFING, SIDES | TOP)
	flat(-e, e, -e, e, cab + HEAD, Color(0.36, 0.37, 0.39, K.PAINT / 255.0), false)
	bump(-e, e, cab + HEAD, cab + HEAD + 0.38, -e, e)
	# Round the hole of the stairs.
	for bars: Array in [[Vector3(-x, 0, hole[3] + 0.04), Vector3(x, 0, hole[3] + 0.04)], [Vector3(-x, 0, -a), Vector3(-x, 0, hole[3] + 0.04)]]:
		for y: float in [0.5, 0.98]:
			rod(bars[0] + Vector3(0, cab + y, 0), bars[1] + Vector3(0, cab + y, 0), 0.022, RAIL, 5)
		for k in 4:
			var p: Vector3 = (bars[0] as Vector3).lerp(bars[1], k / 3.0)
			rod(p + Vector3(0, cab, 0), p + Vector3(0, cab + 0.98, 0), 0.022, RAIL, 5)
	bump(-x, x, cab, cab + 1.0, hole[3] + 0.02, hole[3] + 0.06)
	bump(-x - 0.02, -x + 0.02, cab, cab + 1.0, -a, hole[3] + 0.06)
	# Desks to the front and to both sides.
	_console(a, cab, 0.0, a - 0.62, 5)
	_console(a, cab, 90.0, a * 0.24, 2)
	_console(a, cab, -90.0, a - 1.3, 3)
	for s: float in [-1.0, 1.0]:
		piece("o_chair_drafting", s * a * 0.36, cab, a - 2.0 + 0.2 * s, 180.0 + s * 25.0)
	piece("o_chair_drafting", -a + 1.75, cab, 0.4, -70.0)
	piece("o_cab_small", -0.7, cab, hole[3] + 0.09, 0.0)
	piece("coffee_maker", -0.7, cab + 0.72, hole[3] + 0.19, 0.0)
	piece("o_waste", -0.05, cab, hole[3] + 0.12, 0.0)
	# The lamp that says yes and no to planes whose radio is broken hangs from the ceiling.
	rod(Vector3(0.5, cab + HEAD, a - 1.3), Vector3(0.5, cab + 2.15, a - 1.3), 0.012, IRON, 4)
	pipe_z(0.5, cab + 2.05, a - 1.5, a - 1.15, 0.09, COWL)


## A row of screens on a desk that looks out through the glass, seen from the middle of the cab. Its front is away from us.
func _console(a: float, cab: float, degrees: float, half: float, n: int) -> void:
	turn(0, cab, 0, degrees, func():
		box(-half, half, 0.0, 0.74, a - 0.72, a - 0.05, DESK, BACK | LEFT | RIGHT)
		box(-half - 0.02, half + 0.02, 0.74, 0.78, a - 0.86, a - 0.02, Color(0.52, 0.42, 0.32, K.OAK / 255.0))
		bump(-half - 0.02, half + 0.02, 0.0, 0.80, a - 0.84, a - 0.02)
		var wide := 2.0 * half / n
		turn(0, 0, 0, 180.0, func():
			for q in n:
				var x := -half + (q + 0.5) * wide
				inside(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(x, 0.78, -a + 0.30)), func():
					box(-wide * 0.46, wide * 0.46, 0.0, 0.40, -0.05, 0.0, DARK, ALL)
					var w := minf(wide * 0.42, 0.36)
					print_front(-w, w, 0.03, 0.37, 0.004, print_of([K.AP_PANEL, K.AP_RADAR, K.AP_WEATHER, K.AP_RADAR][(q + n) % 4])))
				if q % 2 == 0:
					box(x - wide * 0.4, x + wide * 0.4, 0.45, 0.68, -a + 0.72, -a + 0.735, _dim(DESK, 1.25), FRONT)
					hold("controller's drawer", 20, x - wide * 0.42, x + wide * 0.42, 0.42, 0.72, -a + 0.3, -a + 0.75, "o_desk_single")
			for q in n * 2:
				if q % 3 != 2:
					var x := -half + (q + 0.5) * wide * 0.5
					soft(x - 0.09, x + 0.07, 0.78, 0.81, -a + 0.58, -a + 0.80, 0.006, [WHITE_, Color(0.16, 0.16, 0.17, K.PLASTIC / 255.0), Color(0.90, 0.84, 0.50, K.PAINT / 255.0)][q % 3])))


func _on_roof(r: float, y: float) -> void:
	for q in 5:
		var u := TAU * q / 5.0 + 0.4
		var p := Vector3(cos(u) * r * 0.75, y, sin(u) * r * 0.75)
		var h := 1.0 + (q * 7 % 5) * 0.35
		rod(p, p + Vector3(0, h, 0), 0.022, WHITE_, 5)
		if q % 2 == 0:
			turned(p.x, p.z, [Vector2(0.10, y), Vector2(0.10, y + 0.3), Vector2(0.0, y + 0.36)], 8, WHITE_)
	turned(0.0, 0.0, [Vector2(0.35, y), Vector2(0.35, y + 0.25), Vector2(0.24, y + 0.3), Vector2(0.24, y + 0.75), Vector2(0.0, y + 0.85)], 10, Color(0.72, 0.16, 0.10, PAINTS))
	box(-r * 0.7, -r * 0.7 + 1.1, y, y + 0.8, -0.6, 0.6, SILVER, SIDES | TOP)
