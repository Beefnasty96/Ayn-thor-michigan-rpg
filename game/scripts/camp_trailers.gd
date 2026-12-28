class_name CampTrailers
extends CampKit
## The campers of a campground, all of them to be towed: a teardrop, a pop-up, an old "canned ham", travel trailers, a fifth
## wheel, and the trailers of people who come with horses. x runs along them to the hitch, the door is on the front.
## One can go into all but the teardrop and the horse trailer, and search them.

const SHELL := Color(0.88, 0.88, 0.86, K.PAINT / 255.0)
const TRIM := Color(0.76, 0.77, 0.78, K.BRUSHED / 255.0)
const LINING := Color(0.80, 0.76, 0.68, K.PAINT / 255.0)
const FLOORING := Color(0.52, 0.40, 0.28, K.LINOLEUM / 255.0)
const CHASSIS := Color(0.12, 0.12, 0.12, K.PEBBLED / 255.0)
const CABINET := Color(0.58, 0.42, 0.27, K.OAK / 255.0)
const LIGHT := Color(0.86, 0.85, 0.82, K.PAINT / 255.0)
const T_WALL := 0.05


static func _mirrored(shape: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in range(shape.size() - 1, -1, -1):
		out.append(Vector2(-shape[q].x, shape[q].y))
	return out


## The shell of a camper: `line` is its outline from the side (x, y; against the clock), `half` half its width. Holes in the
## sides as in wall(), all with x as in the camper. ends: holes in upright ends, by the x of that end: {x: [holes]}.
func shell(line: PackedVector2Array, half: float, holes: Array, back_holes: Array, ends: Dictionary, c: Color, lining: Color, hollow := true) -> void:
	var one := func(shape: PackedVector2Array, list: Array):
		if hollow:
			wall(shape, list, T_WALL, c, lining, TRIM, false, 0.035)
		else:
			panel(shape, [], 0.0, true, c)
	turn(0, 0, half, 0.0, func(): one.call(line, holes))
	var other := back_holes.map(func(h: Dictionary) -> Dictionary:
		var o := h.duplicate()
		o.x0 = -float(h.x1)
		o.x1 = -float(h.x0)
		return o)
	turn(0, 0, -half, 180.0, func(): one.call(_mirrored(line), other))
	var run := 0.0
	for q in line.size():
		var a := line[q]
		var b := line[(q + 1) % line.size()]
		var d := (b - a).normalized()
		var n := Vector3(d.y, -d.x, 0.0)
		var long := a.distance_to(b)
		if absf(b.x - a.x) < 0.01 and hollow:
			var s := signf(d.y)
			var list: Array = ends.get(a.x, [])
			if not list.is_empty() or not ends.has(a.x):
				turn(a.x, 0, 0, 90.0 * s, func(): wall(oblong(-half, half, minf(a.y, b.y), maxf(a.y, b.y)), list, T_WALL, c, lining, TRIM, false, 0.035))
			run += long
			continue
		quad(Vector3(a.x, a.y, half), Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half), Vector3(b.x, b.y, half), n, c, Vector2(0, run), Vector2(half * 2.0, run), Vector2(half * 2.0, run + long), Vector2(0, run + long))
		run += long
		if hollow and d.x < 0.5:
			var o := Vector3(-n.x, -n.y, 0.0) * T_WALL
			indoor(func(): quad(Vector3(a.x, a.y, half) + o, Vector3(a.x, a.y, -half) + o, Vector3(b.x, b.y, -half) + o, Vector3(b.x, b.y, half) + o, -n, lining, Vector2(0, run), Vector2(half * 2.0, run), Vector2(half * 2.0, run + long), Vector2(0, run + long)))
			var p := [at * Vector3(a.x, a.y, half), at * Vector3(a.x, a.y, -half), at * Vector3(b.x, b.y, -half), at * Vector3(b.x, b.y, half)]
			solid.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])


## Wheels on an axle, with a fender over them.
func _axle(x: float, half: float, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		if plain:
			for e: Array in [[r, half + 0.002, RUBBER], [r * 0.5, half + 0.012, ALUMINUM]]:
				var points := range(6).map(func(q: int) -> Vector3: return Vector3(x + cos(q * TAU / 6.0) * float(e[0]), r + sin(q * TAU / 6.0) * float(e[0]), s * float(e[1])))
				fan(points, Vector3(0, 0, s), e[2], points.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))
			continue
		inside(Transform3D(Basis(Vector3.RIGHT, s * PI * 0.5), Vector3(x, r, s * (half - 0.12))), func():
			turned(0, 0, [Vector2(r, -0.10), Vector2(r, 0.09), Vector2(r * 0.86, 0.12), Vector2(r * 0.60, 0.12)], 14, RUBBER)
			turned(0, 0, [Vector2(r * 0.60, 0.115), Vector2(r * 0.42, 0.085), Vector2(0.06, 0.13), Vector2(0.0, 0.13)], 10, ALUMINUM))


## What it is towed by: a frame, a jack and gas bottles.
func _hitch_of(x: float, half: float, long: float, bottles := 2) -> void:
	for s: float in [-1.0, 1.0]:
		beam(Vector3(x - 0.3, 0.44, s * half * 0.6), Vector3(x + long, 0.46, s * 0.04), 0.07, 0.11, CHASSIS)
	soft(x + long - 0.12, x + long + 0.14, 0.42, 0.54, -0.06, 0.06, 0.03, GALVANIZED)
	rod(Vector3(x + long * 0.80, 0.0, 0), Vector3(x + long * 0.80, 0.95, 0), 0.032, GALVANIZED, 7)
	turned(x + long * 0.80, 0, [Vector2(0.10, 0.0), Vector2(0.10, 0.03), Vector2(0.0, 0.03)], 8, IRON)
	for q in bottles:
		var z := (q - (bottles - 1) * 0.5) * 0.34
		turned(x + 0.26, z, [Vector2(0.14, 0.50), Vector2(0.155, 0.56), Vector2(0.155, 0.90), Vector2(0.10, 0.99), Vector2(0.05, 1.0), Vector2(0.05, 1.06), Vector2(0.0, 1.06)], 10, Color(0.80, 0.80, 0.77, K.ENAMEL / 255.0))
	bump(x, x + 0.45, 0.35, 1.0, -0.36, 0.36)
	bump(x + 0.45, x + long + 0.1, 0.0, 0.52, -0.10, 0.10)


## Cupboards built in: from x0 to x1, y0 to y1, z0 (wall) to z1 (front), with so many doors.
func _built_in(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, doors_: int, what: String, lb: int, c := CABINET) -> void:
	box(x0, x1, y0, y1, z0, z1, c, ALL, true)
	var w := (x1 - x0) / doors_
	for q in doors_:
		box(x0 + q * w + 0.015, x0 + (q + 1) * w - 0.015, y0 + 0.02, y1 - 0.02, z1, z1 + 0.014, _dim(c, 1.10), FRONT | SIDES, true)
		soft(x0 + (q + 1) * w - 0.055, x0 + (q + 1) * w - 0.035, (y0 + y1) * 0.5 - 0.05, (y0 + y1) * 0.5 + 0.05, z1 + 0.014, z1 + 0.035, 0.006, TRIM)
	bump(x0, x1, y0, y1, z0, z1)
	if what != "":
		hold(what, lb, x0, x1, y0, y1, z0, z1 + 0.03, "base_1")


## A seat with something under it, its back at z0.
func _seat(x0: float, x1: float, f: float, z0: float, z1: float, cloth: Color, what: String, rest := true) -> void:
	box(x0, x1, f, f + 0.30, z0, z1 - 0.02, CABINET, ALL & ~BOTTOM)
	soft(x0, x1, f + 0.29, f + 0.43, z0, z1, 0.05, cloth)
	if rest:
		soft(x0, x1, f + 0.40, f + 0.88, z0, z0 + 0.15, 0.05, cloth)
	bump(x0, x1, f, f + 0.42, z0, z1)
	hold(what, 60, x0, x1, f, f + 0.44, z0, z1, "storage_ottoman")


## Two seats across from each other with a table: along x from x0 to x1, against the wall at z0.
func _dinette(x0: float, x1: float, f: float, z0: float, z1: float, cloth: Color) -> void:
	var w := 0.44
	for e: Array in [[x0, 90.0], [x1, -90.0]]:
		turn(e[0], 0, (z0 + z1) * 0.5, e[1], func(): _seat(-(z1 - z0) * 0.5, (z1 - z0) * 0.5, f, 0.0, w, cloth, "storage under the bench"))
	soft(x0 + w + 0.03, x1 - w - 0.03, f + 0.70, f + 0.74, z0, z1 - 0.05, 0.015, LIGHT)
	rod(Vector3((x0 + x1) * 0.5, f, z1 - 0.35), Vector3((x0 + x1) * 0.5, f + 0.70, z1 - 0.35), 0.035, TRIM, 8)
	bump(x0 + w + 0.03, x1 - w - 0.03, f, f + 0.74, z0, z1 - 0.05)


func _mattress(x0: float, x1: float, y: float, z0: float, z1: float, heads: int, along_x: bool, cover: Color) -> void:
	soft(x0, x1, y, y + 0.16, z0, z1, 0.05, Color(0.84, 0.82, 0.77, K.CLOTH / 255.0))
	if along_x:
		soft(x0 - 0.01, x1 - 0.45, y + 0.06, y + 0.20, z0 - 0.01, z1 + 0.01, 0.05, cover)
		for q in heads:
			var z := lerpf(z0, z1, (q + 0.5) / heads)
			soft(x1 - 0.42, x1 - 0.06, y + 0.14, y + 0.27, z - 0.27, z + 0.27, 0.06, Color(0.88, 0.87, 0.83, K.CLOTH / 255.0))
	else:
		soft(x0 - 0.01, x1 + 0.01, y + 0.06, y + 0.20, z0 + 0.45, z1 + 0.01, 0.05, cover)
		for q in heads:
			var x := lerpf(x0, x1, (q + 0.5) / heads)
			soft(x - 0.27, x + 0.27, y + 0.14, y + 0.27, z0 + 0.06, z0 + 0.42, 0.06, Color(0.88, 0.87, 0.83, K.CLOTH / 255.0))


## The kitchen along the back wall: stove, sink, cupboards over and under it.
func _galley(x0: float, x1: float, f: float, z0: float, top: float) -> void:
	_built_in(x0, x1, f, f + 0.88, z0, z0 + 0.54, maxi(2, roundi((x1 - x0) / 0.45)), "camper kitchen cupboard", 90)
	soft(x0 - 0.01, x1 + 0.01, f + 0.88, f + 0.92, z0, z0 + 0.57, 0.012, Color(0.62, 0.60, 0.56, K.GRANITE / 255.0))
	print_top(x0 + 0.08, x0 + 0.58, z0 + 0.06, z0 + 0.50, f + 0.924, print_of(K.STOVETOP))
	var s := x1 - 0.32
	box(s - 0.20, s + 0.20, f + 0.921, f + 0.923, z0 + 0.12, z0 + 0.46, Color(0.32, 0.33, 0.34, K.BRUSHED / 255.0), TOP)
	bar([Vector3(s, f + 0.92, z0 + 0.07), Vector3(s, f + 1.12, z0 + 0.07), Vector3(s, f + 1.14, z0 + 0.20), Vector3(s, f + 1.08, z0 + 0.22)], 0.012, St.CHROME, 6)
	_built_in(x0, x1, top - 0.52, top - 0.04, z0, z0 + 0.30, maxi(2, roundi((x1 - x0) / 0.50)), "camper wall cabinet", 40)
	box(x0 + 0.05, x0 + 0.62, top - 0.66, top - 0.52, z0, z0 + 0.36, TRIM)


func _icebox(x0: float, x1: float, f: float, z0: float, high: float) -> void:
	box(x0, x1, f, f + high, z0, z0 + 0.56, CABINET)
	soft(x0 + 0.02, x1 - 0.02, f + 0.12, f + high * 0.64, z0 + 0.5, z0 + 0.60, 0.015, Color(0.22, 0.22, 0.23, K.BRUSHED / 255.0))
	soft(x0 + 0.02, x1 - 0.02, f + high * 0.65, f + high - 0.06, z0 + 0.5, z0 + 0.60, 0.015, Color(0.22, 0.22, 0.23, K.BRUSHED / 255.0))
	bump(x0, x1, f, f + high, z0, z0 + 0.60)
	hold("camper refrigerator", 80, x0, x1, f + 0.1, f + high, z0, z0 + 0.62, "fridge_mini")


## Toilet, sink and shower at the back end: from x0 to x1 over the width of the camper.
func _bath_corner(x0: float, x1: float, f: float, half: float, top: float, door0: float, door1: float) -> void:
	turn(x1, 0, 0, 90.0, func():
		# Its wall towards the room, and seen from in here.
		wall(oblong(-half, half, f, top), [{"x0": -door1, "x1": -door0, "y0": f, "y1": f + 1.95, "open": true}], 0.04, LINING, LINING, CABINET, false, 0.0))
	turn((x0 + x1) * 0.5 - 0.12, f, -half, 0.0, func():
		turned(0, 0.30, [Vector2(0.14, 0.0), Vector2(0.13, 0.18), Vector2(0.21, 0.40), Vector2(0.21, 0.43), Vector2(0.0, 0.43)], 12, St.PORCELAIN)
		soft(-0.20, 0.20, 0.38, 0.72, 0.01, 0.16, 0.03, St.PORCELAIN)
		bump(-0.2, 0.2, 0.0, 0.43, 0.0, 0.5))
	turn(x0, 0, -0.02, 90.0, func():
		_built_in(-0.24, 0.24, f, f + 0.82, 0.0, 0.34, 1, "bathroom cupboard", 25, LIGHT)
		soft(-0.26, 0.26, f + 0.82, f + 0.86, 0.0, 0.37, 0.012, LIGHT)
		turned(0, 0.20, [Vector2(0.14, f + 0.861), Vector2(0.0, f + 0.855)], 10, St.PORCELAIN.darkened(0.2))
		front(-0.20, 0.20, f + 1.15, f + 1.65, 0.01, MIRROR))
	var c := Color(0.78, 0.78, 0.75, K.PLASTIC / 255.0)
	box(x0, x0 + 0.72, f, f + 0.10, half - 0.78, half, c, ALL & ~BOTTOM)
	box(x0, x0 + 0.72, f, top, half - 0.03, half, c, BACK)
	box(x0, x0 + 0.02, f, top, half - 0.78, half, c, RIGHT)
	quad(Vector3(x0 + 0.72, f + 0.2, half - 0.76), Vector3(x0 + 0.72, f + 0.2, half - 0.42), Vector3(x0 + 0.72, f + 1.9, half - 0.42), Vector3(x0 + 0.72, f + 1.9, half - 0.76), Vector3.RIGHT, Color(0.60, 0.68, 0.70, K.CLOTH / 255.0), Vector2.ZERO, Vector2(0.4, 0), Vector2(0.4, 1.7), Vector2(0, 1.7))
	bar([Vector3(x0 + 0.05, f + 1.0, half - 0.35), Vector3(x0 + 0.05, f + 1.85, half - 0.35), Vector3(x0 + 0.22, f + 1.88, half - 0.35)], 0.012, St.CHROME, 5)


func _stripe(x0: float, x1: float, y0: float, y1: float, half: float, c: Color) -> void:
	front(x0, x1, y0, y1, half + 0.004, c)
	quad(Vector3(x0, y0, -half - 0.004), Vector3(x1, y0, -half - 0.004), Vector3(x1, y1, -half - 0.004), Vector3(x0, y1, -half - 0.004), Vector3.FORWARD, c, Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))


## Lamps, a bumper and a plate at the back, cool air on the roof.
func _back_end(x: float, half: float, top: float, cooler_x: float, hatch := 1.1) -> void:
	box(x - 0.12, x, 0.40, 0.52, -half + 0.1, half - 0.1, CHASSIS)
	detail(true)
	for s: float in [-1.0, 1.0]:
		box(x - 0.02, x, 0.85, 1.05, s * (half - 0.16) - 0.07, s * (half - 0.16) + 0.07, Color(0.60, 0.08, 0.06, K.ENAMEL / 255.0))
	box(x - 0.015, x, 0.62, 0.75, -0.15, 0.15, Color(0.70, 0.74, 0.78, K.ENAMEL / 255.0))
	detail(false)
	soft(cooler_x - 0.40, cooler_x + 0.40, top, top + 0.26, -0.33, 0.33, 0.07, LIGHT)
	soft(cooler_x + hatch, cooler_x + hatch + 0.3, top, top + 0.10, -0.2, 0.2, 0.03, LIGHT)


## A roof of cloth rolled out over the door.
func _awning(x0: float, x1: float, y: float, half: float, c: Color) -> void:
	var z := half + 2.3
	var low := y - 0.25
	quad(Vector3(x0, y, half), Vector3(x1, y, half), Vector3(x1, low, z), Vector3(x0, low, z), Vector3(0, 1, 0.11), c, Vector2(0, 0), Vector2(x1 - x0, 0), Vector2(x1 - x0, 2.3), Vector2(0, 2.3))
	quad(Vector3(x0, y - 0.01, half), Vector3(x1, y - 0.01, half), Vector3(x1, low - 0.01, z), Vector3(x0, low - 0.01, z), Vector3(0, -1, -0.11), _dim(c, 0.75), Vector2(0, 0), Vector2(x1 - x0, 0), Vector2(x1 - x0, 2.3), Vector2(0, 2.3))
	rod(Vector3(x0 - 0.05, low, z), Vector3(x1 + 0.05, low, z), 0.045, TRIM, 7)
	for x: float in [x0, x1]:
		beam(Vector3(x, 0.75, half + 0.02), Vector3(x, low, z), 0.03, 0.04, TRIM)


# ------------------------------------------------------------------ travel trailers

func _travel(stripes: Array, cloth: Color, cover: Color, out: bool) -> void:
	var half := 1.20
	var f := 0.62
	var top := 2.76
	var line := PackedVector2Array([Vector2(-3.50, 0.50), Vector2(3.15, 0.50), Vector2(3.50, 0.95), Vector2(3.50, 2.05), Vector2(3.00, top), Vector2(-3.30, top), Vector2(-3.50, 2.55)])
	shell(line, half,
		[{"x0": 0.35, "x1": 1.13, "y0": f, "y1": f + 1.98, "door": "camper", "right": true}, {"x0": -1.50, "x1": -0.20, "y0": 1.50, "y1": 2.15, "bars": 3}, {"x0": 2.05, "x1": 2.75, "y0": 1.50, "y1": 2.05, "bars": 2}],
		[{"x0": -1.95, "x1": -0.75, "y0": 1.50, "y1": 2.15, "bars": 3}, {"x0": 0.0, "x1": 0.60, "y0": 1.65, "y1": 2.05, "bars": 2}, {"x0": 2.05, "x1": 2.75, "y0": 1.50, "y1": 2.05, "bars": 2}, {"x0": -3.20, "x1": -2.85, "y0": 1.95, "y1": 2.25}],
		{3.50: [{"x0": -0.75, "x1": 0.75, "y0": 1.42, "y1": 1.98, "bars": 3}]}, SHELL, LINING)
	for s: Array in stripes:
		_stripe(s[0], s[1], s[2], s[3], half, _skin(s[4], K.PAINT))
	box(-3.3, 3.0, 0.36, 0.50, -half + 0.12, half - 0.12, CHASSIS)
	bump(-3.5, 3.4, 0.05, f, -half, half)
	_axle(-0.42, half, 0.34)
	_axle(-1.20, half, 0.34)
	box(-1.62, 0.0, 0.62, 0.72, half, half + 0.07, TRIM)
	_hitch_of(3.35, half, 1.15)
	_back_end(-3.5, half, top, -0.6)
	turn(0.74, 0, half, 0.0, func(): stairs(-0.36, 0.36, f, 0.0, Color(0.32, 0.33, 0.34, K.TREAD / 255.0), 0.26))
	if out:
		_awning(-2.6, 2.4, 2.70, half, _skin(stripes[0][4], K.STRIPED))
	else:
		rod(Vector3(-2.6, 2.60, half + 0.06), Vector3(2.4, 2.60, half + 0.06), 0.06, _dim(LIGHT, 0.9), 7)
	indoor(func():
		var z := -half + T_WALL
		flat(-3.45, 3.22, -half, half, f, FLOORING)
		_built_in(1.86, 3.20, f, f + 0.46, -1.10, 1.10, 1, "", 0)
		hold("storage under the bed", 160, 1.80, 3.4, f, f + 0.45, -1.1, 1.1, "bed_twin_drawers")
		_mattress(1.88, 3.40, f + 0.46, -0.95, 0.95, 2, true, cover)
		_icebox(1.20, 1.80, f, z, 1.62)
		_galley(-0.42, 1.18, f, z, 2.70)
		_dinette(-2.20, -0.50, f, z, z + 1.02, cloth)
		turn(-0.82, 0, half - T_WALL, 180.0, func(): _seat(-0.92, 0.92, f, 0.0, 0.66, cloth, "storage under the couch"))
		turn(1.55, 0, half - T_WALL, 180.0, func(): _built_in(-0.28, 0.28, f, 2.62, 0.0, 0.50, 1, "camper wardrobe", 90))
		_bath_corner(-3.45, -2.32, f, half - T_WALL, 2.70, -0.08, 0.72)
		detail(true)
		for x: float in [-1.2, 0.8, 2.4]:
			turned(x, 0, [Vector2(0.0, 2.66), Vector2(0.10, 2.67), Vector2(0.12, 2.71)], 10, Color(0.90, 0.88, 0.80, K.PLASTIC / 255.0)))


func _c_travel_red() -> void:
	_travel([[-3.4, 3.3, 1.18, 1.30, Color(0.52, 0.14, 0.12)], [-3.4, 3.2, 1.08, 1.13, Color(0.30, 0.29, 0.28)]], Color(0.52, 0.26, 0.20, K.TWEED / 255.0), Color(0.46, 0.20, 0.18, K.QUILT / 255.0), true)


func _c_travel_teal() -> void:
	_travel([[-3.4, 3.3, 0.98, 1.26, Color(0.16, 0.34, 0.38)], [-3.4, 1.5, 1.30, 1.36, Color(0.62, 0.52, 0.32)], [-3.35, -1.9, 1.40, 2.45, Color(0.16, 0.34, 0.38)]], Color(0.36, 0.42, 0.42, K.CLOTH / 255.0), Color(0.24, 0.36, 0.44, K.PLAID / 255.0), false)


# ------------------------------------------------------------------ the big one

func _c_fifth() -> void:
	var half := 1.23
	var f := 0.86
	var top := 3.36
	var c := Color(0.80, 0.77, 0.70, K.PAINT / 255.0)
	var dark := Color(0.30, 0.25, 0.21, K.PAINT / 255.0)
	shell(PackedVector2Array([Vector2(-4.80, 0.70), Vector2(2.40, 0.70), Vector2(2.40, top), Vector2(-4.60, top), Vector2(-4.80, 3.15)]), half,
		[{"x0": 0.95, "x1": 1.75, "y0": f, "y1": f + 1.98, "door": "camper", "right": true}, {"x0": -3.0, "x1": -1.6, "y0": 1.80, "y1": 2.60, "bars": 3}, {"x0": -0.5, "x1": 0.5, "y0": 1.85, "y1": 2.55, "bars": 2}],
		[{"x0": -2.90, "x1": -0.60, "y0": f, "y1": f + 2.0, "open": true}, {"x0": 0.4, "x1": 1.0, "y0": 2.05, "y1": 2.45, "bars": 2}],
		{2.40: [{"x0": -1.12, "x1": 1.12, "y0": 1.66, "y1": 3.26, "open": true}], -4.80: [{"x0": -0.9, "x1": 0.9, "y0": 1.80, "y1": 2.70, "bars": 3}]}, c, LINING)
	shell(PackedVector2Array([Vector2(2.40, 1.55), Vector2(4.25, 1.55), Vector2(4.85, 2.05), Vector2(4.85, 2.60), Vector2(4.20, top), Vector2(2.40, top)]), half,
		[{"x0": 2.9, "x1": 3.7, "y0": 2.35, "y1": 2.90, "bars": 2}], [{"x0": 2.9, "x1": 3.7, "y0": 2.35, "y1": 2.90, "bars": 2}], {2.40: []}, c, LINING)
	for s: Array in [[-4.75, 2.35, 1.15, 1.45, dark], [-4.75, 2.35, 1.50, 1.56, Color(0.62, 0.40, 0.20)], [2.45, 4.55, 1.72, 2.02, dark], [2.45, 4.7, 2.08, 2.14, Color(0.62, 0.40, 0.20)]]:
		_stripe(s[0], s[1], s[2], s[3], half, _skin(s[4], K.PAINT))
	# The room that slides out.
	turn(-1.75, 0, -half, 180.0, func():
		for e: Array in [[1.15, 90.0], [-1.15, -90.0]]:
			turn(e[0], 0, 0.27, e[1], func(): wall(oblong(-0.27, 0.27, f, f + 2.0), [], T_WALL, c, LINING, TRIM, false, 0.0))
		turn(0, 0, 0.54, 0.0, func(): wall(oblong(-1.15, 1.15, f, f + 2.0), [{"x0": -0.75, "x1": 0.75, "y0": 1.85, "y1": 2.55, "bars": 3}], T_WALL, c, LINING, TRIM, false, 0.035))
		box(-1.15, 1.15, f + 2.0, f + 2.05, -0.02, 0.56, c)
		box(-1.15, 1.15, f - 0.06, f, -0.02, 0.54, CHASSIS)
		indoor(func():
			flat(-1.12, 1.12, 0.0, 0.52, f + 1.995, LINING, false)
			flat(-1.12, 1.12, -0.05, 0.52, f + 0.003, FLOORING)))
	bump(-2.9, -0.6, 0.6, f, -half - 0.54, -half)
	box(-4.6, 2.3, 0.52, 0.70, -half + 0.12, half - 0.12, CHASSIS)
	bump(-4.8, 2.4, 0.05, f, -half, half)
	_axle(-0.75, half, 0.38)
	_axle(-1.65, half, 0.38)
	box(-2.12, -0.28, 0.72, 0.82, half, half + 0.07, TRIM)
	for s: float in [-0.9, 0.9]:
		box(2.05, 2.17, 0.0, 0.75, s - 0.06, s + 0.06, CHASSIS, SIDES)
		box(2.0, 2.22, 0.0, 0.03, s - 0.11, s + 0.11, CHASSIS)
	rod(Vector3(3.6, 1.05, 0), Vector3(3.6, 1.56, 0), 0.05, CHASSIS, 8)
	beam(Vector3(2.4, 1.42, 0), Vector3(3.9, 1.42, 0), 0.5, 0.14, CHASSIS)
	_back_end(-4.8, half, top, -1.2)
	turn(1.35, 0, half, 0.0, func(): stairs(-0.38, 0.38, f, 0.0, Color(0.32, 0.33, 0.34, K.TREAD / 255.0), 0.27))
	rod(Vector3(-3.6, 3.12, half + 0.07), Vector3(1.9, 3.12, half + 0.07), 0.07, _dim(c, 0.8), 7)
	var cloth := Color(0.40, 0.33, 0.26, K.LEATHER / 255.0)
	indoor(func():
		var z := -half + T_WALL
		flat(-4.75, 2.40, -half, half, f, FLOORING)
		_galley(-0.45, 1.45, f, z, 3.0)
		_icebox(1.50, 2.12, f, z, 1.80)
		turn(-1.75, 0, -half - 0.50, 0.0, func(): _seat(-1.05, 1.05, f, 0.0, 0.80, cloth, "storage under the couch"))
		turn(-1.95, 0, half - T_WALL, 180.0, func():
			_built_in(-0.85, 0.85, f, f + 0.62, 0.0, 0.42, 3, "camper TV cabinet", 90)
			box(-0.50, 0.50, f + 0.72, f + 1.30, 0.06, 0.10, IRON)
			front(-0.47, 0.47, f + 0.75, f + 1.27, 0.101, PANE))
		turn(0.15, 0, half - T_WALL, 180.0, func(): _built_in(-0.45, 0.45, f, 2.95, 0.0, 0.48, 2, "camper wardrobe", 120))
		_bath_corner(-4.75, -3.45, f, half - T_WALL, 3.30, -0.10, 0.74)
		# The bed in the nose, two steps up.
		flat(2.40, 4.35, -half, half, 1.66, FLOORING)
		bump(2.40, 4.8, 1.55, 1.66, -half, half)
		_built_in(2.95, 4.32, 1.66, 1.95, -0.95, 0.95, 1, "", 0)
		_mattress(2.62, 4.55, 1.95, -0.85, 0.85, 2, true, Color(0.42, 0.34, 0.26, K.QUILT / 255.0))
		hold("storage under the bed", 160, 2.4, 4.5, 1.66, 2.1, -0.95, 0.95, "bed_twin_drawers")
		for q in 2:
			box(2.40 - 0.30 * (2 - q), 2.40, f + 0.27 * q, f + 0.27 * (q + 1), -0.4, 0.4, CABINET, ALL & ~BOTTOM))


# ------------------------------------------------------------------ small ones

func _c_retro() -> void:
	var half := 1.04
	var f := 0.60
	var line := PackedVector2Array([Vector2(-2.00, 0.50), Vector2(1.90, 0.50), Vector2(2.18, 1.00), Vector2(2.12, 1.70), Vector2(1.62, 2.34), Vector2(0.70, 2.70), Vector2(-0.80, 2.70), Vector2(-1.70, 2.32), Vector2(-2.14, 1.62), Vector2(-2.18, 0.95)])
	shell(line, half,
		[{"x0": -0.34, "x1": 0.42, "y0": f, "y1": f + 1.98, "door": "camper", "right": true}, {"x0": 0.80, "x1": 1.45, "y0": 1.40, "y1": 1.90, "bars": 2}, {"x0": -1.55, "x1": -0.75, "y0": 1.40, "y1": 1.90, "bars": 2}],
		[{"x0": -1.55, "x1": -0.65, "y0": 1.40, "y1": 1.90, "bars": 2}, {"x0": 0.15, "x1": 0.65, "y0": 1.62, "y1": 1.98}], {}, Color(0.90, 0.88, 0.82, K.PAINT / 255.0), Color(0.72, 0.54, 0.34, K.OAK / 255.0))
	# Two colours, with a zigzag of chrome between them.
	var paint := Color(0.36, 0.64, 0.62, K.PAINT / 255.0)
	for s: Array in [[-2.05, -0.40, 0.56, 1.22], [0.48, 2.10, 0.56, 1.22]]:
		_stripe(s[0], s[1], s[2], s[3], half, paint)
		_stripe(s[0], s[1], s[3], s[3] + 0.05, half + 0.002, TRIM)
	quad(Vector3(2.05, 1.80, -0.6), Vector3(2.05, 1.80, 0.6), Vector3(1.70, 2.248, 0.6), Vector3(1.70, 2.248, -0.6), Vector3(0.79, 0.61, 0), PANE, Vector2.ZERO, Vector2(1.2, 0), Vector2(1.2, 0.5), Vector2(0, 0.5))
	box(-1.9, 1.8, 0.36, 0.50, -half + 0.12, half - 0.12, CHASSIS)
	bump(-2.1, 2.1, 0.05, f, -half, half)
	_axle(-0.95, half, 0.32)
	_hitch_of(1.95, half, 0.95, 1)
	_back_end(-2.0, half - 0.1, 2.68, -0.3, 0.6)
	turn(0.04, 0, half, 0.0, func(): stairs(-0.36, 0.36, f, 0.0, Color(0.32, 0.33, 0.34, K.TREAD / 255.0), 0.26))
	indoor(func():
		var z := -half + T_WALL
		flat(-2.02, 1.94, -half, half, f, Color(0.70, 0.30, 0.24, K.TILES / 255.0))
		_built_in(-2.02, -0.85, f, f + 0.42, z, half - T_WALL, 1, "", 0)
		hold("storage under the bed", 110, -2.08, -0.80, f, f + 0.42, -1.0, 1.0, "bed_twin_drawers")
		_mattress(-2.02, -0.86, f + 0.42, z + 0.02, half - 0.08, 2, false, Color(0.62, 0.24, 0.20, K.PLAID / 255.0))
		_galley(-0.55, 0.62, f, z, 2.45)
		_icebox(0.66, 1.18, f, z, 0.95)
		turn(1.95, 0, 0.30, -90.0, func(): _seat(-0.64, 0.66, f, 0.10, 0.70, Color(0.36, 0.60, 0.58, K.LEATHER / 255.0), "storage under the bench")))


func _c_popup() -> void:
	var half := 1.06
	var f := 0.56
	var cloth := Color(0.72, 0.67, 0.56, K.CLOTH / 255.0)
	var within := _dim(cloth, 0.94)
	var body := Color(0.86, 0.85, 0.80, K.PAINT / 255.0)
	# The box, and the cloth between it and the roof.
	var door := {"x0": -0.40, "x1": 0.44, "y0": f, "y1": f + 1.98, "door": "camper", "right": true}
	turn(0, 0, half, 0.0, func():
		wall(oblong(-1.80, 1.80, 0.46, 1.12), [door], T_WALL, body, LINING, TRIM, false, 0.0)
		doors.pop_back()
		wall(oblong(-1.80, 1.80, 1.12, 2.62), [door, {"x0": -1.65, "x1": -0.60, "y0": 1.40, "y1": 2.25}, {"x0": 0.62, "x1": 1.65, "y0": 1.40, "y1": 2.25}], 0.02, cloth, within, _dim(cloth, 0.7), false, 0.03))
	turn(0, 0, -half, 180.0, func():
		wall(oblong(-1.80, 1.80, 0.46, 1.12), [], T_WALL, body, LINING, TRIM)
		wall(oblong(-1.80, 1.80, 1.12, 2.62), [{"x0": -1.60, "x1": -0.25, "y0": 1.40, "y1": 2.25}, {"x0": 0.25, "x1": 1.60, "y0": 1.40, "y1": 2.25}], 0.02, cloth, within, _dim(cloth, 0.7), false, 0.03))
	_stripe(-1.78, -0.45, 0.72, 0.84, half, Color(0.24, 0.36, 0.52, K.PAINT / 255.0))
	_stripe(0.50, 1.78, 0.72, 0.84, half, Color(0.24, 0.36, 0.52, K.PAINT / 255.0))
	for s: float in [-1.0, 1.0]:
		turn(s * 1.80, 0, 0, s * 90.0, func(): wall(oblong(-half, half, 0.46, 1.12), [], T_WALL, body, LINING, TRIM))
		# The beds pulled out at both ends, under slopes of cloth.
		box(minf(s * 1.80, s * 3.15), maxf(s * 1.80, s * 3.15), 1.06, 1.12, -half + 0.04, half - 0.04, TRIM)
		bump(minf(s * 1.80, s * 3.15), maxf(s * 1.80, s * 3.15), 1.02, 1.12, -half, half)
		var outline := [Vector2(1.72, 1.12), Vector2(3.15, 1.12), Vector2(2.98, 1.78), Vector2(1.72, 2.66)]
		for z: float in [half - 0.03, -half + 0.03]:
			var points := outline.map(func(p): return Vector3(p.x * s, p.y, z))
			var uv := outline.map(func(p): return p)
			fan(points, Vector3(0, 0, signf(z)), cloth, uv)
			var o := points.map(func(p): return p - Vector3(0, 0, signf(z) * 0.01))
			indoor(func(): fan(o, Vector3(0, 0, -signf(z)), within, uv))
		for q in range(1, 3):
			var a: Vector2 = outline[q]
			var b: Vector2 = outline[q + 1]
			var n := Vector3((b.y - a.y) * s, -(b.x - a.x), 0).normalized()
			var p := [Vector3(a.x * s, a.y, half - 0.03), Vector3(a.x * s, a.y, -half + 0.03), Vector3(b.x * s, b.y, -half + 0.03), Vector3(b.x * s, b.y, half - 0.03)]
			var long := a.distance_to(b)
			quad(p[0], p[1], p[2], p[3], n, _dim(cloth, 1.08), Vector2.ZERO, Vector2(2, 0), Vector2(2, long), Vector2(0, long))
			indoor(func(): quad(p[0] - n * 0.01, p[1] - n * 0.01, p[2] - n * 0.01, p[3] - n * 0.01, -n, within, Vector2.ZERO, Vector2(2, 0), Vector2(2, long), Vector2(0, long)))
		for z: float in [-half + 0.1, half - 0.1]:
			rod(Vector3(s * 3.1, 1.06, z), Vector3(s * 1.85, 0.50, z), 0.018, TRIM, 5)
	soft(-1.88, 1.88, 2.60, 2.76, -half - 0.06, half + 0.06, 0.05, body)
	bump(-1.88, 1.88, 2.62, 2.76, -half, half)
	box(-1.7, 1.7, 0.34, 0.46, -half + 0.12, half - 0.12, CHASSIS)
	bump(-1.8, 1.8, 0.05, f, -half, half)
	_axle(-0.95, half, 0.30)
	_hitch_of(1.85, half, 1.05, 1)
	turn(0.02, 0, half, 0.0, func(): stairs(-0.38, 0.38, f, 0.0, Color(0.32, 0.33, 0.34, K.TREAD / 255.0), 0.26))
	indoor(func():
		var z := -half + T_WALL
		flat(-1.78, 1.78, -half, half, f, FLOORING)
		flat(-1.8, 1.8, -half, half, 2.59, LINING, false)
		for s: float in [-1.0, 1.0]:
			flat(-1.8, 1.8, minf(s * half, s * (half - T_WALL)), maxf(s * half, s * (half - T_WALL)), 1.12, TRIM)
		for s: float in [-1.0, 1.0]:
			_mattress(minf(s * 1.74, s * 3.05), maxf(s * 1.74, s * 3.05), 1.12, -half + 0.08, half - 0.08, 2, false, _skin(FABRICS[1] if s > 0.0 else FABRICS[2], K.QUILT))
		_built_in(-0.45, 1.00, f, f + 0.84, z, z + 0.50, 3, "camper kitchen cupboard", 80)
		soft(-0.46, 1.01, f + 0.84, f + 0.88, z, z + 0.52, 0.012, LIGHT)
		print_top(-0.38, 0.08, z + 0.05, z + 0.46, f + 0.884, print_of(K.STOVETOP))
		_icebox(1.05, 1.60, f, z, 0.86)
		_dinette(-1.74, -0.50, f, z, z + 0.92, Color(0.34, 0.42, 0.50, K.TWEED / 255.0))
		turn(1.12, 0, half - T_WALL, 180.0, func(): _seat(-0.62, 0.62, f, 0.0, 0.50, Color(0.34, 0.42, 0.50, K.TWEED / 255.0), "storage under the bench", false)))


func _c_teardrop() -> void:
	var half := 0.80
	var line := PackedVector2Array([Vector2(-1.30, 0.42), Vector2(1.32, 0.42), Vector2(1.50, 0.80), Vector2(1.30, 1.32), Vector2(0.72, 1.62), Vector2(-0.20, 1.64), Vector2(-0.95, 1.32), Vector2(-1.40, 0.78)])
	shell(line, half, [], [], {}, Color(0.66, 0.67, 0.67, K.BRUSHED / 255.0), LINING, false)
	_stripe(-1.25, 1.28, 0.46, 0.62, half, Color(0.62, 0.20, 0.14, K.PAINT / 255.0))
	detail(true)
	for s: float in [1.0, -1.0]:
		turn(0, 0, s * half, 0.0 if s > 0.0 else 180.0, func():
			var x := 0.10 * s
			box(x - 0.36, x + 0.36, 0.58, 1.46, 0.0, 0.016, Color(0.72, 0.73, 0.73, K.BRUSHED / 255.0), FRONT | SIDES)
			front(x - 0.24, x + 0.24, 1.04, 1.36, 0.018, PANE)
			soft(x + 0.26, x + 0.32, 0.88, 0.96, 0.016, 0.05, 0.01, IRON))
	detail(false)
	_axle(-0.15, half + 0.16, 0.30)
	for s: float in [-1.0, 1.0]:
		for q in 5:
			var a := PI * q / 5.0
			var b := PI * (q + 1) / 5.0
			var p := func(e: float, z: float) -> Vector3: return Vector3(-0.15 + cos(e) * 0.40, 0.32 + sin(e) * 0.40, z)
			quad(p.call(a, s * half), p.call(b, s * half), p.call(b, s * (half + 0.22)), p.call(a, s * (half + 0.22)), Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5), 0), Color(0.62, 0.20, 0.14, K.PAINT / 255.0), Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2))
	box(-1.2, 1.2, 0.32, 0.42, -half + 0.1, half - 0.1, CHASSIS)
	_hitch_of(1.35, half, 0.95, 1)
	bump(-1.25, 1.35, 0.0, 1.3, -half, half)
	bump(-0.8, 0.9, 1.3, 1.62, -half, half)
	hold("bed of the teardrop camper", 120, -0.4, 1.3, 0.5, 1.5, -half, half, "bed_twin_drawers")
	hold("kitchen of the teardrop camper", 90, -1.4, -0.5, 0.5, 1.4, -half, half, "base_1")


## For two or three horses, with a room for the tack in front.
func _c_horse_trailer() -> void:
	var half := 1.02
	var c := Color(0.74, 0.75, 0.76, K.BRUSHED / 255.0)
	shell(PackedVector2Array([Vector2(-2.60, 0.50), Vector2(2.30, 0.50), Vector2(2.75, 0.90), Vector2(2.75, 1.90), Vector2(2.35, 2.60), Vector2(-2.60, 2.60)]), half, [], [], {}, c, LINING, false)
	for s: float in [1.0, -1.0]:
		turn(0, 0, s * half, 0.0 if s > 0.0 else 180.0, func():
			for q in 2:
				var x := (-1.9 + q * 1.35) * s
				front(minf(x, x + 0.95 * s), maxf(x, x + 0.95 * s), 1.75, 2.25, 0.004, DARK)
			detail(true)
			for q in 2:
				var x := (-1.9 + q * 1.35) * s
				for b in 5:
					rod(Vector3(x + (0.05 + b * 0.21) * s, 1.75, 0.03), Vector3(x + (0.05 + b * 0.21) * s, 2.25, 0.03), 0.012, GALVANIZED, 4)
			detail(false))
	front(1.10, 1.78, 0.62, 2.40, half + 0.012, _dim(c, 1.08))
	front(1.24, 1.64, 1.60, 2.15, half + 0.015, PANE)
	quad(Vector3(-2.605, 0.55, -0.92), Vector3(-2.605, 0.55, 0.92), Vector3(-2.605, 1.55, 0.92), Vector3(-2.605, 1.55, -0.92), Vector3.LEFT, _dim(c, 1.1), Vector2.ZERO, Vector2(1.8, 0), Vector2(1.8, 1), Vector2(0, 1))
	quad(Vector3(-2.605, 1.62, -0.92), Vector3(-2.605, 1.62, 0.92), Vector3(-2.605, 2.45, 0.92), Vector3(-2.605, 2.45, -0.92), Vector3.LEFT, DARK, Vector2.ZERO, Vector2(1.8, 0), Vector2(1.8, 1), Vector2(0, 1))
	_stripe(-2.55, 2.45, 0.95, 1.12, half, Color(0.42, 0.14, 0.13, K.PAINT / 255.0))
	box(-2.5, 2.2, 0.36, 0.50, -half + 0.1, half - 0.1, CHASSIS)
	_axle(-0.30, half + 0.14, 0.34)
	_axle(-1.08, half + 0.14, 0.34)
	for s: float in [-1.0, 1.0]:
		box(-1.50, 0.12, 0.72, 0.78, minf(s * half, s * (half + 0.24)), maxf(s * half, s * (half + 0.24)), _dim(c, 0.9))
	_hitch_of(2.55, half, 1.15, 0)
	bump(-2.6, 2.7, 0.0, 2.6, -half, half)
	hold("tack room of the horse trailer", 180, 1.0, 2.7, 0.5, 2.4, -half, half, "locker_3")
	hold("horse trailer", 60, -2.62, -1.6, 0.5, 2.4, -half, half, "crate_wood")
