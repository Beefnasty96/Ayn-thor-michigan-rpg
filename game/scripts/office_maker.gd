class_name OfficeMaker
extends FurnitureMaker
## Builds the office designs of FurnitureOffice: desks, cubicles, conference tables, front desks,
## copiers, vending machines, equipment racks, boards and so on. Knows everything FurnitureMaker does.

const BLACK := Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0)
const SCREEN := Color(0.05, 0.06, 0.08, K.ENAMEL / 255.0)
const PAPER := Color(0.92, 0.92, 0.89, K.PAINT / 255.0)
const PRINT := Color(0.8, 0.8, 0.8)


static func print_of(skin: int) -> Color:
	return K.of(skin, PRINT)


## A flat board of any convex shape, points (x, z) in order round it. smooth: rounded edges.
func plate(points: Array, y0: float, y1: float, col: Color, smooth := false) -> void:
	var n := points.size()
	var mid := Vector2.ZERO
	for p: Vector2 in points:
		mid += p / n
	for up: bool in [true, false]:
		var i := _b.v.size()
		var y := y1 if up else y0
		for p: Vector2 in points:
			_vert(Vector3(p.x, y, p.y), Vector3.UP if up else Vector3.DOWN, col, p)
		var turn: bool = ((points[1] as Vector2) - (points[0] as Vector2)).cross((points[2] as Vector2) - (points[0] as Vector2)) > 0.0
		for q in range(1, n - 1):
			_b.idx.append_array([i, i + q, i + q + 1] if turn == up else [i, i + q + 1, i + q])
	var along := 0.0
	for q in n:
		var a: Vector2 = points[q]
		var b: Vector2 = points[(q + 1) % n]
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		var na := out
		var nb := out
		if smooth:
			na = (a - mid).normalized().lerp(out, 0.5).normalized()
			nb = (b - mid).normalized().lerp(out, 0.5).normalized()
		var i := _b.v.size()
		var l := a.distance_to(b)
		_vert(Vector3(a.x, y0, a.y), Vector3(na.x, 0, na.y), col, Vector2(along, y0))
		_vert(Vector3(b.x, y0, b.y), Vector3(nb.x, 0, nb.y), col, Vector2(along + l, y0))
		_vert(Vector3(b.x, y1, b.y), Vector3(nb.x, 0, nb.y), col, Vector2(along + l, y1))
		_vert(Vector3(a.x, y1, a.y), Vector3(na.x, 0, na.y), col, Vector2(along, y1))
		var d := Vector3(b.x - a.x, 0, b.y - a.y)
		_b.idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2] if d.cross(Vector3(d.x, y1 - y0, d.z)).dot(Vector3(out.x, 0, out.y)) > 0.0 else [i, i + 1, i + 2, i, i + 2, i + 3])
		along += l


## Points of a table top: "rect", "boat" (sides bulge), "race" (round ends), "bow" (one side bulges).
func _outline(shape: String, x0: float, x1: float, z0: float, z1: float) -> Array:
	var out := []
	var w := x1 - x0
	var d := z1 - z0
	match shape:
		"boat":
			var k := d * 0.16
			for q in 7:
				var a := q / 6.0
				out.append(Vector2(x0 + w * a, z0 + k * pow(absf(a * 2.0 - 1.0), 2.0)))
			for q in 7:
				var a := 1.0 - q / 6.0
				out.append(Vector2(x0 + w * a, z1 - k * pow(absf(a * 2.0 - 1.0), 2.0)))
		"race":
			var r := minf(d, w) * 0.5
			for q in 9:
				var a := -PI * 0.5 + PI * q / 8.0
				out.append(Vector2(x1 - r + cos(a) * r, (z0 + z1) * 0.5 + sin(a) * d * 0.5))
			for q in 9:
				var a := PI * 0.5 + PI * q / 8.0
				out.append(Vector2(x0 + r + cos(a) * r, (z0 + z1) * 0.5 + sin(a) * d * 0.5))
		"bow":
			for q in 9:
				var a := q / 8.0
				out.append(Vector2(x0 + w * a, z0 + d * 0.18 * pow(absf(a * 2.0 - 1.0), 2.0)))
			out.append(Vector2(x1, z1))
			out.append(Vector2(x0, z1))
		"half":
			# One end round: a peninsula.
			var r := d * 0.5
			out = [Vector2(x0, z1), Vector2(x0, z0)]
			for q in 9:
				var a := -PI * 0.5 + PI * q / 8.0
				out.append(Vector2(x1 - r + cos(a) * r, (z0 + z1) * 0.5 + sin(a) * r))
		_:
			out = [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]
	return out


# ------------------------------------------------------------------ desks

## What a desk or table stands on, under a top from x0 to x1 and z0 to z1 at height y.
func _stand(kind: String, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	var m: Color = St.CHROME if kind == "chrome" else (_l.metal if _l.metal.a * 255.0 < K.LEATHER - 0.5 or _l.metal.a * 255.0 > K.LEATHER + 0.5 else St.BLACK_METAL)
	if _l.style in ["startup", "loft"]:
		m = St.BLACK_METAL if _l.style == "loft" or _w * 100.0 > 150.0 else St.colour("white_steel")
	var c: Color = _l.body
	var zm := (z0 + z1) * 0.5
	match kind:
		"panel":
			for x: float in [x0 + 0.02, x1 - 0.05]:
				box(x, x + 0.03, 0, y, z0 + 0.02, z1 - 0.02, c, ALL & ~TOP, true)
		"t":
			for x: float in [x0 + 0.10, x1 - 0.10]:
				box(x - 0.035, x + 0.035, 0.04, y, zm - 0.03, zm + 0.03, m, SIDES)
				soft(x - 0.03, x + 0.03, 0, 0.045, z0 + 0.04, z1 - 0.04, 0.012, m)
				box(x - 0.025, x + 0.025, y - 0.03, y, z0 + 0.08, z1 - 0.08, m, SIDES | BOTTOM)
			box(x0 + 0.12, x1 - 0.12, y - 0.10, y - 0.04, zm - 0.012, zm + 0.012, m, FRONT | BACK | BOTTOM)
		"lift":
			for x: float in [x0 + 0.16, x1 - 0.16]:
				box(x - 0.045, x + 0.045, 0.03, y * 0.55, zm - 0.032, zm + 0.032, m, SIDES | TOP)
				box(x - 0.036, x + 0.036, y * 0.55, y, zm - 0.024, zm + 0.024, m.lightened(0.06), SIDES)
				soft(x - 0.04, x + 0.04, 0, 0.032, z0 + 0.03, z1 - 0.03, 0.010, m)
			box(x0 + 0.18, x1 - 0.18, y - 0.06, y - 0.01, zm - 0.05, zm + 0.05, m, FRONT | BACK | BOTTOM)
			detail(true)
			soft(x1 - 0.32, x1 - 0.18, y - 0.028, y, z1 - 0.05, z1 - 0.006, 0.004, BLACK)
			detail(false)
		"loop", "chrome":
			for x: float in [x0 + 0.05, x1 - 0.05]:
				for z: float in [z0 + 0.05, z1 - 0.05]:
					box(x - 0.02, x + 0.02, 0.0, y, z - 0.02, z + 0.02, m, SIDES)
				box(x - 0.02, x + 0.02, 0, 0.035, z0 + 0.05, z1 - 0.05, m, ALL)
				box(x - 0.02, x + 0.02, y - 0.035, y, z0 + 0.05, z1 - 0.05, m, SIDES | BOTTOM)
		"a":
			for x: float in [x0 + 0.10, x1 - 0.10]:
				var wood := St.colour("birch") if _l.style in ["startup", "nordic"] else m
				for e: float in [-1.0, 1.0]:
					post(Vector3(x, 0, zm + e * (z1 - z0) * 0.44), Vector2(0.018, 0.022), Vector3(x, y, zm + e * (z1 - z0) * 0.26), Vector2(0.018, 0.026), wood)
				box(x - 0.014, x + 0.014, y * 0.42, y * 0.42 + 0.03, zm - (z1 - z0) * 0.34, zm + (z1 - z0) * 0.34, wood)
			box(x0 + 0.10, x1 - 0.10, y - 0.06, y - 0.02, zm - 0.012, zm + 0.012, m, FRONT | BACK | BOTTOM)
		"wood":
			for x: float in [x0 + 0.08, x1 - 0.08]:
				for z: float in [z0 + 0.08, z1 - 0.08]:
					var out := Vector2(signf(x - (x0 + x1) * 0.5), signf(z - zm)) * 0.035
					post(Vector3(x + out.x, 0, z + out.y), Vector2(0.014, 0.014), Vector3(x, y, z), Vector2(0.026, 0.026), c)
			box(x0 + 0.10, x1 - 0.10, y - 0.07, y, z0 + 0.09, z1 - 0.09, c, SIDES | BOTTOM)
		"turned":
			for x: float in [x0 + 0.06, x1 - 0.06]:
				for z: float in [z0 + 0.06, z1 - 0.06]:
					turned(x, z, [Vector2(0.022, 0), Vector2(0.030, y * 0.07), Vector2(0.020, y * 0.14), Vector2(0.036, y * 0.42), Vector2(0.024, y * 0.70), Vector2(0.036, y * 0.77), Vector2(0.036, y)], 8, c)
			box(x0 + 0.05, x1 - 0.05, y - 0.09, y, z0 + 0.05, z1 - 0.05, c, SIDES | BOTTOM)
		"pipe":
			for x: float in [x0 + 0.08, x1 - 0.08]:
				for z: float in [z0 + 0.08, z1 - 0.08]:
					rod(Vector3(x, 0.01, z), Vector3(x, y, z), 0.017, m, 8)
					turned(x, z, [Vector2(0.04, 0), Vector2(0.04, 0.012), Vector2(0.02, 0.02)], 10, m)
				rod(Vector3(x, 0.16, z0 + 0.08), Vector3(x, 0.16, z1 - 0.08), 0.015, m, 6)
			rod(Vector3(x0 + 0.08, 0.16, zm), Vector3(x1 - 0.08, 0.16, zm), 0.015, m, 6)
		"fold":
			for x: float in [x0 + 0.14, x1 - 0.14]:
				for z: float in [z0 + 0.09, z1 - 0.09]:
					rod(Vector3(x, 0.01, z), Vector3(x, y, z), 0.013, St.colour("grey_steel"), 6)
				rod(Vector3(x, 0.10, z0 + 0.09), Vector3(x, 0.10, z1 - 0.09), 0.010, St.colour("grey_steel"), 6)
				rod(Vector3(x, 0.40, zm), Vector3(lerpf(x, (x0 + x1) * 0.5, 0.45), y - 0.01, zm), 0.009, St.colour("grey_steel"), 5)
		"columns":
			for x: float in [x0 + (x1 - x0) * 0.24, x0 + (x1 - x0) * 0.76]:
				turned(x, zm, [Vector2(0.24, 0), Vector2(0.24, 0.015), Vector2(0.05, 0.04), Vector2(0.045, y - 0.02), Vector2(0.18, y)], 16, m)
		"drums":
			for x: float in [x0 + (x1 - x0) * 0.24, x0 + (x1 - x0) * 0.76]:
				turned(x, zm, [Vector2(0.24, 0), Vector2(0.24, y)], 18, c)
		"slabs":
			for x: float in [x0 + (x1 - x0) * 0.20, x0 + (x1 - x0) * 0.80]:
				box(x - 0.045, x + 0.045, 0, y, z0 + (z1 - z0) * 0.18, z1 - (z1 - z0) * 0.18, c, SIDES, true)
			box(x0 + (x1 - x0) * 0.20, x1 - (x1 - x0) * 0.20, y - 0.34, y, zm - 0.012, zm + 0.012, c, FRONT | BACK | BOTTOM)
		"pedestal":
			var r := minf(x1 - x0, z1 - z0) * 0.33
			turned((x0 + x1) * 0.5, zm, [Vector2(r, 0), Vector2(r, 0.012), Vector2(0.05, 0.04), Vector2(0.035, 0.07), Vector2(0.035, y - 0.03), Vector2(0.14, y)], 16, m)
		"star":
			var o := Vector3((x0 + x1) * 0.5, 0, zm)
			for q in 4:
				var a := TAU * (q + 0.5) / 4.0
				var e := o + Vector3(cos(a), 0, sin(a)) * minf(x1 - x0, z1 - z0) * 0.36
				rod(o + Vector3.UP * 0.07, e + Vector3.UP * 0.025, 0.022, m, 6)
			rod(o + Vector3.UP * 0.05, o + Vector3.UP * y, 0.032, m, 10)
		"none":
			pass
		_:
			for x: float in [x0 + 0.03, x1 - 0.03]:
				for z: float in [z0 + 0.03, z1 - 0.03]:
					box(x - 0.022, x + 0.022, 0, y, z - 0.022, z + 0.022, m, SIDES)
			box(x0 + 0.03, x1 - 0.03, y - 0.05, y, z0 + 0.02, z0 + 0.04, m, FRONT | BACK | BOTTOM)
			box(x0 + 0.03, x1 - 0.03, y - 0.05, y, z1 - 0.04, z1 - 0.02, m, FRONT | BACK | BOTTOM)


## Office desks: z = 0 is the side visitors see, z = depth where one sits.
func _workdesk() -> void:
	var th: float = _opt("thick", 0.028)
	var c: Color = _l.body
	var top := _h - th
	var shape: String = _opt("shape", "rect")
	var l: String = _opt("left", "")
	var r: String = _opt("right", "")
	var ped: float = minf(_opt("ped", 0.40), _w * 0.44)
	var tank: bool = _opt("tank", false)
	var fine_: bool = _opt("fine", false)
	var foot: float = _opt("foot", 0.05)
	var back := 0.0          # where the cabinets begin
	if shape == "bow":
		back = _dp * 0.20
	elif fine_ or tank:
		back = 0.04
	# The top.
	if shape in ["bow", "half"]:
		plate(_outline(shape, 0, _w, 0, _dp), top, _h, _l.top)
	elif tank:
		# Linoleum in a metal rim.
		soft(-0.005, _w + 0.005, top - 0.01, _h - 0.002, -0.005, _dp + 0.005, 0.016, St.CHROME if rng.randf() < 0.5 else c)
		flat(0.012, _w - 0.012, 0.012, _dp - 0.012, _h, _l.top)
	elif fine_:
		soft(-0.02, _w + 0.02, top + 0.008, _h, -0.02, _dp + 0.02, 0.008, _l.top)
		soft(-0.006, _w + 0.006, top - 0.014, top + 0.010, -0.006, _dp + 0.006, 0.008, c)
		if _opt("leather", rng.randf() < 0.4):
			flat(0.12, _w - 0.12, 0.10, _dp - 0.10, _h + 0.0008, Color(St.pick(rng, [Color(0.16, 0.26, 0.20), Color(0.34, 0.14, 0.12), Color(0.24, 0.15, 0.10)]), K.LEATHER / 255.0))
	else:
		soft(0, _w, top, _h, 0, _dp, 0.006 if th < 0.05 else 0.003, _l.top)
	# Cabinets with drawers, or legs.
	var legs: String = _opt("legs", _l.get("legs", "panel"))
	var hung: bool = _opt("hung", false)
	for q in 2:
		var lay := l if q == 0 else r
		if lay == "":
			continue
		var x0 := (0.0 if q == 0 else _w - ped) if not hung else (0.05 if q == 0 else _w - ped - 0.05)
		if fine_:
			box(x0 + 0.004, x0 + ped - 0.004, 0, 0.08, back + 0.004, _dp - 0.012, c.darkened(0.12), SIDES)
			_carcass(x0 + 0.01, x0 + ped - 0.01, 0.08, top - 0.014, back + 0.01, _dp - T - 0.012, lay)
			for side_: bool in [false, true]:
				# Raised panels on the outer side.
				if (q == 0) != side_:
					var x := x0 + 0.01 if not side_ else x0 + ped - 0.01
					_side_panel(x, back + 0.06, _dp - 0.06, 0.14, top - 0.07, side_, c)
		elif hung:
			_carcass(x0, x0 + ped, top - float(_opt("hung", 0.3)), top, maxf(back, _dp - 0.52), _dp - T - 0.01, lay)
		else:
			if foot > 0.0:
				box(x0 + 0.02, x0 + ped - 0.02, 0, foot, back + 0.03, _dp - 0.06, c.darkened(0.35), SIDES)
			_carcass(x0, x0 + ped, foot, top, back, _dp - T - 0.01, lay)
	var both := l != "" and r != "" and not hung
	var a := ped if l != "" and not hung else 0.0
	var b := _w - (ped if r != "" and not hung else 0.0)
	if not both:
		if a == 0.0 and b == _w:
			_stand(legs, 0, _w, back * 0.6, _dp, top)
		elif legs in ["panel", "turned", "fold", "a"] or fine_ or tank:
			var x := 0.0 if a == 0.0 else _w - 0.03
			if tank or legs == "a":
				box(x if x == 0.0 else _w - 0.05, 0.05 if x == 0.0 else _w, 0, top, back, back + 0.05, c, SIDES)
				box(x if x == 0.0 else _w - 0.05, 0.05 if x == 0.0 else _w, 0, top, _dp - 0.06, _dp - 0.01, c, SIDES)
			else:
				box(x, x + 0.03, 0, top, back, _dp - 0.03, c, ALL & ~TOP, true)
		else:
			var x := 0.05 if a == 0.0 else _w - 0.05
			var m: Color = St.BLACK_METAL if legs != "chrome" else St.CHROME
			for z: float in [back + 0.05, _dp - 0.05]:
				box(x - 0.022, x + 0.022, 0, top, z - 0.022, z + 0.022, m, SIDES)
			box(x - 0.022, x + 0.022, 0, 0.03, back + 0.05, _dp - 0.05, m)
	# The panel in front of one's knees.
	var modesty: float = _opt("modesty", 0.0 if legs in ["lift", "loop", "a", "wood", "square", "pipe", "chrome", "fold"] and not both else 0.55)
	if modesty > 0.0:
		var y0 := top * (1.0 - modesty) if modesty < 1.0 else 0.03
		var x0 := 0.03 if fine_ else 0.0
		box(maxf(a - 0.001, x0), minf(b + 0.001, _w - x0), y0, top, back + 0.012, back + 0.03, c, FRONT | BACK | BOTTOM, true)
		if fine_:
			box(0.02, _w - 0.02, 0.0, 0.08, back + 0.004, back + 0.05, c.darkened(0.12), BACK | FRONT | TOP)
			var n := 3
			for q in n:
				_back_panel(lerpf(0.05, _w - 0.05, float(q) / n) + 0.02, lerpf(0.05, _w - 0.05, (q + 1.0) / n) - 0.02, 0.14, top - 0.07, back + 0.0095, c)
	if fine_ and shape != "bow":
		pass
	elif shape == "bow":
		# The curved apron behind the bulge.
		box(0.03, _w - 0.03, top * 0.35, top, back - 0.012, back, c, BACK | FRONT | LEFT | RIGHT | BOTTOM, true)
	if _d.has("mid"):
		var m0 := a if a > 0.0 else 0.08
		var m1 := b if b < _w else _w - 0.08
		_table_drawers(m0, m1, top - float(_opt("mid_h", 0.09)), top - (0.014 if fine_ else 0.0), back + 0.05, _dp - T - 0.02, String(_d.mid))
	if _d.has("up"):
		var up: Dictionary = _d.up
		var z1: float = _dp * float(up.get("d", 0.42))
		var y1 := _h + float(up.get("gap", 0.0))
		var h2: float = up.h
		if y1 > _h:
			for x: float in [0.0, _w - T]:
				box(x, x + T, _h, y1, 0, z1, c, ALL, true)
			front(T, _w - T, _h, y1, 0.012, _l.panel if _l.has("panel") else c)
		_carcass(0, _w, y1, _h + h2, 0, z1 - T, String(up.lay))
		_cornice(0, _w, _h + h2, z1)
	if _opt("carrel", false):
		for x: float in [0.0, _w - 0.022]:
			box(x, x + 0.022, _h, 1.32, 0, _dp * 0.9, c, ALL, true)
		box(0.022, _w - 0.022, _h, 1.32, 0, 0.02, c, ALL, true)
		_shelf_with(0.022, _w - 0.022, 1.05, 0.02, 0.26, 0.26)


func _shelf_with(x0: float, x1: float, y: float, z0: float, z1: float, room: float) -> void:
	box(x0, x1, y, y + 0.018, z0, z1, _l.body)
	var x := x0 + 0.02
	while x < x1 - 0.14:
		var kind: String = St.pick(rng, _opt("fill", ["books", "binders", ""]))
		var w := minf(rng.randf_range(0.14, 0.4), x1 - 0.02 - x)
		if kind != "":
			_goods(kind, x, x + w, y + 0.018, room - 0.02, z0, z1)
		x += w + rng.randf_range(0.01, 0.15)


## A raised panel on the side of something, at x.
func _side_panel(x: float, z0: float, z1: float, y0: float, y1: float, right: bool, c: Color) -> void:
	var turn := Basis(Vector3.UP, PI * 0.5) if right else Basis(Vector3.UP, -PI * 0.5)
	inside(Transform3D(turn, Vector3(x, 0, z1 if right else z0)), func():
		_ring(0.0, z1 - z0, y0, y1, 0.0005, 0.018, 0.008, c)
		front(0.018, z1 - z0 - 0.018, y0 + 0.018, y1 - 0.018, 0.008, c, true))


## The same on its back, at depth z looking away from you.
func _back_panel(x0: float, x1: float, y0: float, y1: float, z: float, c: Color) -> void:
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, z)), func():
		_ring(0.0, x1 - x0, y0, y1, 0.0005, 0.018, 0.008, c)
		front(0.018, x1 - x0 - 0.018, y0 + 0.018, y1 - 0.018, 0.008, c, true))


## Conference, meeting, training and break room tables.
func _meeting_table() -> void:
	var th: float = _opt("thick", 0.035)
	var y := _h - th
	var shape: String = _opt("shape", "rect")
	var stand: String = St.pick(rng, _d.stand) if _d.has("stand") else String(_l.get("legs", "panel"))
	if stand in ["lift"]:
		stand = "t"
	if shape == "round":
		turned(_w * 0.5, _dp * 0.5, [Vector2(0.985, y), Vector2(1.0, y + 0.006), Vector2(1.0, _h - 0.005), Vector2(0.99, _h), Vector2(0.0, _h)], 28, _l.top, _w * 0.5, _dp * 0.5)
	elif shape == "rect":
		soft(0, _w, y, _h, 0, _dp, 0.006, _l.top)
	else:
		plate(_outline(shape, 0, _w, 0, _dp), y, _h, _l.top, shape == "race")
		if _opt("rim", rng.randf() < 0.5):
			plate(_outline(shape, 0.03, _w - 0.03, 0.03, _dp - 0.03), y - 0.012, y + 0.001, _l.body, shape == "race")
	var i := 0.0 if shape == "rect" else _dp * 0.08
	_stand(stand, i, _w - i, i, _dp - i, y)
	if _opt("cross", false):
		return
	if _opt("power", false):
		# Outlets and cable lids down the middle.
		detail(true)
		var n := maxi(1, int(_w / 1.4))
		for q in n:
			var x := _w * (q + 0.5) / n
			soft(x - 0.12, x + 0.12, _h - 0.001, _h + 0.004, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, 0.002, BLACK if rng.randf() < 0.6 else St.NICKEL)
		detail(false)
	if _opt("inlay", false):
		flat(_w * 0.18, _w * 0.82, _dp * 0.34, _dp * 0.66, _h + 0.0008, Color(_l.top).darkened(0.25))


## The desk one is received at. z = 0 is the side visitors come to: it is higher and dressed up.
func _frontdesk() -> void:
	var c: Color = _l.body
	var high: float = _opt("ledge", 1.10)
	var desk := 0.74
	var kind: String = St.pick(rng, _opt("face", ["plain", "slats", "band", "panels", "stone", "cloth", "perf"]))
	var cap: Color = _l.top
	if kind == "stone" or rng.randf() < 0.3:
		cap = St.pick(rng, [Color(0.36, 0.34, 0.33, K.GRANITE / 255.0), Color(0.88, 0.87, 0.85, K.MARBLE / 255.0), Color(0.56, 0.52, 0.47, K.GRANITE / 255.0), Color(0.80, 0.78, 0.74, K.TERRAZZO / 255.0)])
	var face := c
	match kind:
		"slats": face = Color(c if c.v < 0.85 else Color(0.62, 0.45, 0.28), K.SLATS / 255.0)
		"stone": face = Color(cap)
		"cloth": face = _l.panel
		"perf": face = Color(_l.steel, K.PERFORATED / 255.0)
	var ledge := 0.30
	var bow := _dp * 0.16 if _opt("shape", "rect") == "bow" else 0.0
	var wall := 0.05
	if bow > 0.0:
		# A front that bulges towards visitors.
		var n := 10
		for q in n:
			var a := float(q) / n
			var b := float(q + 1) / n
			var za := bow * pow(a * 2.0 - 1.0, 2.0)
			var zb := bow * pow(b * 2.0 - 1.0, 2.0)
			var nrm := Vector3(zb - za, 0, -_w / n).normalized()
			quad(Vector3(_w * a, 0.06, za), Vector3(_w * b, 0.06, zb), Vector3(_w * b, high, zb), Vector3(_w * a, high, za), nrm, face,
				Vector2(_w * a, 0.06), Vector2(_w * b, 0.06), Vector2(_w * b, high), Vector2(_w * a, high))
		var points := []
		for q in n + 1:
			var a := float(q) / n
			points.append(Vector2(-0.03 + (_w + 0.06) * a, bow * pow(a * 2.0 - 1.0, 2.0) - 0.03))
		points.append(Vector2(_w + 0.03, bow + ledge))
		points.append(Vector2(-0.03, bow + ledge))
		plate(points, high, high + 0.035, cap)
		front(0.0, _w, desk, high, bow + wall, c)
	else:
		box(0, _w, 0.06, high, 0, wall, face, ALL & ~FRONT)
		front(0, _w, desk, high, wall, c)
		soft(-0.02, _w + 0.02, high, high + 0.035, -0.04, ledge, 0.006, cap)
		match kind:
			"band":
				box(-0.004, _w + 0.004, high * 0.52, high * 0.62, -0.006, wall, _l.front if _l.front != c else St.NICKEL, SIDES)
			"panels":
				var n := maxi(2, int(_w / 0.6))
				for q in n:
					_back_panel(lerpf(0.03, _w - 0.03, float(q) / n) + 0.02, lerpf(0.03, _w - 0.03, (q + 1.0) / n) - 0.02, 0.14, high - 0.10, 0.0, c)
	var z0 := bow + wall
	box(0.02, _w - 0.02, 0, 0.06, bow + 0.02, _dp - 0.05, c.darkened(0.5), SIDES)
	# Sides, and the desk behind it.
	for x: float in [0.0, _w - 0.04]:
		box(x, x + 0.04, 0.0, high if _opt("wings", true) else desk, bow * 0.9, _dp * 0.62, face if kind != "stone" else c, ALL, true)
		if _opt("wings", true):
			soft(x - 0.012, x + 0.052, high, high + 0.035, bow + ledge - 0.02, _dp * 0.62 + 0.01, 0.004, cap)
	soft(0.04, _w - 0.04, desk - 0.03, desk, z0, _dp, 0.004, _l.top)
	var ped := minf(0.42, _w * 0.28)
	for q in 2:
		var lay: String = _opt("left" if q == 0 else "right", "")
		if lay != "":
			var x0 := 0.04 if q == 0 else _w - 0.04 - ped
			_carcass(x0, x0 + ped, 0.06, desk - 0.03, z0, _dp - T - 0.01, lay)
	# Pigeonholes under the ledge.
	if _opt("holes", rng.randf() < 0.6):
		var n := maxi(3, int(_w / 0.36))
		for q in n + 1:
			var x := lerpf(0.05, _w - 0.05, float(q) / n)
			box(x - 0.007, x + 0.007, high - 0.20, high, z0, ledge + bow * 0.5, c, SIDES)
		box(0.05, _w - 0.05, high - 0.21, high - 0.195, z0, ledge + bow * 0.5, c)
		for q in n:
			if rng.randf() < 0.6:
				var x := lerpf(0.05, _w - 0.05, float(q) / n)
				_pile(x + 0.03, x + 0.27, high - 0.195, z0 + 0.02, ledge - 0.02, rng.randf_range(0.01, 0.07))


## A pile of paper.
func _pile(x0: float, x1: float, y: float, z0: float, z1: float, h: float, col := PAPER) -> void:
	thing("paper_pile")
	box(x0, x1, y, y + h, z0, z1, Color(col, K.PAPER_EDGES / 255.0) if h > 0.012 else col, SIDES)
	flat(x0, x1, z0, z1, y + h, col)
	done()


# ------------------------------------------------------------------ partitions

## Office partitions, seen from both sides. `tiles` from the top down: f cloth, g glass, w whiteboard,
## m metal, l laminate, s slats, p pinned papers; as in a cabinet's rows: "g/2:f".
func _partition() -> void:
	var c: Color = _l.panel
	var m: Color = _l.get("frame", St.colour("grey_steel"))
	var z0 := 0.012
	var z1 := _dp - 0.012
	var y0: float = _opt("clear", 0.0)
	if y0 > 0.0:
		for x: float in [0.05, _w - 0.05]:
			box(x - 0.015, x + 0.015, 0, y0, 0.01, _dp - 0.01, m, SIDES)
			soft(x - 0.02, x + 0.02, 0, 0.02, -0.12, _dp + 0.12, 0.006, m)
	else:
		box(0, _w, 0, 0.10, z0 - 0.004, z1 + 0.004, m, ALL)
		y0 = 0.10
	var top := _h - 0.025
	soft(0, _w, top, _h, 0, _dp, 0.006, m)
	for x: float in [0.0, _w - 0.022]:
		box(x, x + 0.022, y0, top, 0.004, _dp - 0.004, m, SIDES)
	var rows := _parse(String(_opt("tiles", "f")))
	var total := 0.0
	for r: Array in rows:
		total += float(r[0])
	var y := top
	for r: Array in rows:
		var h: float = (top - y0) * float(r[0]) / total
		var a := 0.022
		var b := _w - 0.022
		for cell: Array in r[1]:
			var x1: float = a + (_w - 0.044) * float(cell[0]) / _wide(r[1])
			_tile(cell[1], a, x1, y - h, y, z0, z1, c, m)
			a = x1
		if y < top - 0.01:
			box(0.022, b, y - 0.006, y + 0.006, z0 - 0.003, z1 + 0.003, m, FRONT | BACK | TOP | BOTTOM)
		y -= h


static func _wide(cells: Array) -> float:
	var sum := 0.0
	for c: Array in cells:
		sum += float(c[0])
	return sum


func _tile(kind: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, c: Color, m: Color) -> void:
	var col := c
	match kind:
		"g":
			# Glass: two thin bars across an open pane.
			for x: float in [x0, x1 - 0.012]:
				box(x, x + 0.012, y0, y1, z0 + 0.008, z1 - 0.008, m, SIDES)
			return
		"m": col = Color(m, K.PERFORATED / 255.0)
		"l": col = _l.body
		"s": col = Color(_l.body if _l.body.v < 0.8 else Color(0.62, 0.45, 0.28), K.SLATS / 255.0)
		"w": col = Color(0.91, 0.92, 0.93, K.ENAMEL / 255.0)
		"r": col = Color(0.70, 0.80, 0.80, K.ENAMEL / 255.0)     # frosted
	box(x0, x1, y0, y1, z0, z1, col, FRONT | BACK)
	if kind == "p" and x1 - x0 > 0.4:
		detail(true)
		var x := x0 + 0.08
		while x < x1 - 0.30:
			var s := rng.randf_range(0.16, 0.24)
			var y := lerpf(y0 + 0.02, maxf(y1 - s * 1.3 - 0.02, y0 + 0.02), rng.randf())
			if rng.randf() < 0.65:
				print_front(x, x + s, y, y + s * 1.25, z1 + 0.002, print_of(St.pick(rng, [K.CALENDAR, K.CHARTS, K.NOTICE, K.DRAWING, K.FAMILY, K.PINBOARD])))
			x += s + rng.randf_range(0.04, 0.2)
		detail(false)


## The cupboard or shelf over a cubicle's desk.
func _overhead() -> void:
	var c: Color = _l.body
	match String(_opt("type", "flip")):
		"shelf":
			for x: float in [0.0, _w - 0.02]:
				box(x, x + 0.02, 0, _h, 0, _dp, c)
			front(0, _w, 0, _h * 0.4, 0.012, c)
			_shelf_with(0.02, _w - 0.02, 0.0, 0.0, _dp, _h)
		"slide":
			_carcass(0, _w, 0, _h, 0, _dp - T, "s")
		"metal":
			box(0, _w, 0, _h, 0, _dp - 0.02, _l.steel, ALL)
			soft(0.006, _w - 0.006, 0.012, _h - 0.02, _dp - 0.022, _dp, 0.008, Color(_l.steel).lightened(0.03))
			box(_w * 0.3, _w * 0.7, 0.012, 0.03, _dp, _dp + 0.008, St.CHROME, ALL)
		_:
			# A door with a curved upper edge that flips up.
			box(0, _w, 0, _h, 0, _dp * 0.80, c, ALL)
			for x: float in [0.0, _w - 0.02]:
				box(x, x + 0.02, 0, _h * 0.7, 0, _dp, c)
			var f: Color = _l.panel if _opt("cloth_door", rng.randf() < 0.35) else _l.front
			var n := 4
			var last := Vector2(_dp, _h * 0.60)
			front(0.012, _w - 0.012, 0.008, last.y, _dp, f)
			for q in range(1, n + 1):
				var a := PI * 0.5 * q / n
				var p := Vector2(_dp * (0.72 + 0.28 * cos(a)), _h * (0.60 + 0.40 * sin(a)))
				var nrm := Vector3(0, last.x - p.x, p.y - last.y).normalized()
				quad(Vector3(0.012, last.y, last.x), Vector3(_w - 0.012, last.y, last.x), Vector3(_w - 0.012, p.y, p.x), Vector3(0.012, p.y, p.x), nrm, f,
					Vector2(0, last.y), Vector2(_w, last.y), Vector2(_w, p.y + 0.05), Vector2(0, p.y + 0.05))
				last = p
			detail(true)
			soft(_w * 0.5 - 0.07, _w * 0.5 + 0.07, 0.02, 0.04, _dp, _dp + 0.010, 0.004, _l.metal)
			turned_out(_w - 0.08, 0.05, _dp, [Vector2(0.010, 0), Vector2(0.010, 0.004), Vector2(0, 0.005)], 8, St.CHROME)
			detail(false)
	detail(true)
	box(_w * 0.25, _w * 0.75, -0.03, 0, _dp * 0.3, _dp * 0.5, Color(0.86, 0.86, 0.82, K.PLASTIC / 255.0))   # the lamp under it
	detail(false)


# ------------------------------------------------------------------ chairs

func _swivel_base(m: Color, seat: float, r: float, arms := 5) -> void:
	var o := Vector3(_w * 0.5, 0, _dp * 0.5)
	for q in arms:
		var a := TAU * (q + 0.25) / arms
		var d := Vector3(cos(a), 0, sin(a))
		post(o + d * r * 0.96 + Vector3.UP * 0.045, Vector2(0.014, 0.014), o + d * 0.03 + Vector3.UP * 0.10, Vector2(0.022, 0.022), m)
		rod(o + d * r * 0.55 + Vector3.UP * 0.075, o + d * r * 0.95 + Vector3.UP * 0.055, 0.016, m, 5)
		if _opt("casters", true):
			var e := o + d * r * 0.95
			box(e.x - 0.022, e.x + 0.022, 0, 0.052, e.z - 0.022, e.z + 0.022, BLACK, SIDES)
	rod(o + Vector3.UP * 0.07, o + Vector3.UP * (seat - 0.05), 0.026, m, 8)
	soft(o.x - 0.10, o.x + 0.10, seat - 0.06, seat - 0.03, o.z - 0.11, o.z + 0.11, 0.008, BLACK)


## Chairs on a swivel. z = 0 is its back.
func _swivel() -> void:
	var type: String = _opt("type", "task")
	var c: Color = _l.cloth
	var m: Color = St.BLACK_METAL if rng.randf() < 0.65 else St.CHROME
	var seat: float = _opt("seat", 0.48)
	var arm_h := seat + 0.21
	var r := minf(_w, _dp) * 0.47
	var x := _w * 0.5
	match type:
		"exec":
			# High, padded, buttoned.
			var hide := c if int(roundf(c.a * 255.0)) in [K.LEATHER, K.LEATHER_WORN, K.TUFTED] else Color(c, K.LEATHER / 255.0)
			var wood: bool = _l.style in ["executive", "lawfirm", "schoolhouse"]
			var arm: Color = _l.body if wood else BLACK
			_swivel_base(arm if wood else m, seat, r)
			soft(_w * 0.10, _w * 0.90, seat - 0.05, seat + 0.07, _dp * 0.16, _dp * 0.94, 0.05, hide)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.13), Vector3(0, seat + 0.03, _dp * 0.17)), func():
				var top := _h - seat - 0.03
				soft(_w * 0.10, _w * 0.90, 0.0, top * 0.36, -0.02, 0.10, 0.045, hide)
				soft(_w * 0.09, _w * 0.91, top * 0.35, top * 0.74, -0.03, 0.09, 0.045, hide)
				soft(_w * 0.14, _w * 0.86, top * 0.73, top, -0.03, 0.10, 0.045, hide))
			for s: float in [0.02, _w - 0.09]:
				soft(s, s + 0.07, arm_h - 0.02, arm_h + 0.03, _dp * 0.22, _dp * 0.74, 0.018, hide if not wood else arm)
				post(Vector3(s + 0.035, seat - 0.02, _dp * 0.62), Vector2(0.018, 0.03), Vector3(s + 0.035, arm_h - 0.01, _dp * 0.66), Vector2(0.018, 0.03), arm)
		"mesh":
			var net := Color(0.16, 0.16, 0.17, K.CHAIR_MESH / 255.0) if rng.randf() < 0.7 else Color(c, K.CHAIR_MESH / 255.0)
			_swivel_base(m, seat, r)
			soft(_w * 0.12, _w * 0.88, seat - 0.03, seat + 0.035, _dp * 0.18, _dp * 0.93, 0.03, Color(c, K.CLOTH / 255.0) if rng.randf() < 0.6 else net)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0, seat + 0.09, _dp * 0.16)), func():
				var top := _h - seat - 0.09
				_ring(_w * 0.14, _w * 0.86, 0.0, top, 0.022, 0.022, 0.024, BLACK)
				_ring(_w * 0.14, _w * 0.86, 0.0, top, 0.002, 0.0, 0.022, BLACK)
				front(_w * 0.16, _w * 0.84, 0.02, top - 0.02, 0.014, net)
				soft(_w * 0.22, _w * 0.78, top * 0.22, top * 0.38, -0.008, 0.010, 0.006, BLACK))
			bar([Vector3(x, seat - 0.04, _dp * 0.30), Vector3(x, seat - 0.03, _dp * 0.08), Vector3(x, seat + 0.30, _dp * 0.06)], 0.022, m, 6)
			_t_arms(arm_h, seat)
		"stool":
			_swivel_base(m, seat, r)
			turned(x, _dp * 0.5, [Vector2(0.0, seat - 0.04), Vector2(0.165, seat - 0.035), Vector2(0.18, seat), Vector2(0.17, seat + 0.03), Vector2(0.0, seat + 0.04)], 16, c)
			if seat > 0.55:
				_foot_ring(m, 0.24)
		"drafting":
			_swivel_base(m, seat, r)
			_foot_ring(m, 0.24)
			soft(_w * 0.12, _w * 0.88, seat - 0.03, seat + 0.045, _dp * 0.14, _dp * 0.88, 0.03, c)
			bar([Vector3(x, seat - 0.03, _dp * 0.25), Vector3(x, seat - 0.02, _dp * 0.08), Vector3(x, seat + 0.24, _dp * 0.08)], 0.016, m, 6)
			soft(_w * 0.16, _w * 0.84, seat + 0.16, minf(_h, seat + 0.50), _dp * 0.08, _dp * 0.17, 0.03, c)
		"wood":
			# A banker's chair: all oak, on a cast iron screw.
			var w: Color = _l.body if St.wooden(_l.finish) else St.colour("golden_oak")
			_swivel_base(w, seat, r, 4)
			soft(_w * 0.08, _w * 0.92, seat - 0.02, seat + 0.02, _dp * 0.12, _dp * 0.94, 0.015, w)
			for q in 6:
				var a := lerpf(_w * 0.16, _w * 0.84, q / 5.0)
				rod(Vector3(a, seat, _dp * 0.17), Vector3(lerpf(_w * 0.10, _w * 0.90, q / 5.0), _h - 0.08, _dp * 0.05), 0.010, w, 5)
			soft(_w * 0.06, _w * 0.94, _h - 0.11, _h, _dp * 0.02, _dp * 0.07, 0.012, w)
			for s: float in [0.03, _w - 0.08]:
				bar([Vector3(s + 0.025, _h - 0.22, _dp * 0.09), Vector3(s + 0.025, arm_h, _dp * 0.30), Vector3(s + 0.025, arm_h, _dp * 0.74), Vector3(s + 0.03, seat, _dp * 0.70)], 0.018, w, 6)
		"shell":
			# A plastic or plywood bucket.
			var s := St.colour(St.pick(rng, ["orange_plastic", "white_plastic", "teal_plastic", "yellow_plastic", "black_plastic", "red_plastic"])) if _l.style != "nordic" else St.colour("birch")
			_swivel_base(m, seat, r)
			_shell(_w * 0.10, _w * 0.90, seat, _h, _dp * 0.12, _dp * 0.92, s)
		"conference":
			_swivel_base(m, seat, r)
			soft(_w * 0.10, _w * 0.90, seat - 0.04, seat + 0.045, _dp * 0.16, _dp * 0.93, 0.035, c)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, seat + 0.05, _dp * 0.15)), func(): soft(_w * 0.10, _w * 0.90, 0.0, _h - seat - 0.05, -0.02, 0.055, 0.03, c))
			for s: float in [0.0, _w - 0.05]:
				bar([Vector3(s + 0.025, seat + 0.32, _dp * 0.13), Vector3(s + 0.025, arm_h, _dp * 0.22), Vector3(s + 0.025, arm_h, _dp * 0.66), Vector3(s + 0.025, seat - 0.02, _dp * 0.74)], 0.014, m, 6)
		_:
			_swivel_base(m, seat, r)
			soft(_w * 0.09, _w * 0.91, seat - 0.035, seat + 0.05, _dp * 0.16, _dp * 0.94, 0.035, c)
			bar([Vector3(x, seat - 0.04, _dp * 0.30), Vector3(x, seat - 0.03, _dp * 0.08), Vector3(x, seat + 0.22, _dp * 0.07)], 0.018, m, 6)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, seat + 0.13, _dp * 0.12)), func(): soft(_w * 0.13, _w * 0.87, 0.0, _h - seat - 0.13, -0.035, 0.04, 0.035, c))
			if _opt("arms", rng.randf() < 0.7):
				_t_arms(arm_h, seat)


func _t_arms(y: float, seat: float) -> void:
	for s: float in [0.0, _w - 0.07]:
		soft(s, s + 0.07, y, y + 0.03, _dp * 0.28, _dp * 0.72, 0.012, BLACK)
		box(s + 0.022, s + 0.048, seat - 0.02, y, _dp * 0.44, _dp * 0.54, BLACK, SIDES)


func _foot_ring(m: Color, y: float) -> void:
	var pts := []
	for q in 13:
		var a := TAU * q / 12.0
		pts.append(Vector3(_w * 0.5 + cos(a) * _w * 0.30, y, _dp * 0.5 + sin(a) * _w * 0.30))
	bar(pts, 0.009, m, 5)
	for q in 3:
		var a := TAU * q / 3.0
		rod(Vector3(_w * 0.5, y, _dp * 0.5), Vector3(_w * 0.5 + cos(a) * _w * 0.30, y, _dp * 0.5 + sin(a) * _w * 0.30), 0.006, m, 4)


## A seat moulded in one piece, in strips from the front edge up the back.
func _shell(x0: float, x1: float, seat: float, top: float, z0: float, z1: float, c: Color) -> void:
	var line := [Vector2(z1, seat - 0.02), Vector2(z1 - 0.06, seat + 0.012), Vector2(lerpf(z0, z1, 0.40), seat - 0.005), Vector2(z0 + 0.09, seat + 0.03), Vector2(z0 + 0.03, seat + 0.13), Vector2(z0 - 0.02, top - 0.03), Vector2(z0 - 0.035, top)]
	var pinch := [0.02, 0.0, 0.0, 0.01, 0.02, 0.03, 0.07]
	for q in line.size() - 1:
		var a: Vector2 = line[q]
		var b: Vector2 = line[q + 1]
		var ia: float = pinch[q]
		var ib: float = pinch[q + 1]
		var d := b - a
		var nrm := Vector3(0, -d.x, d.y).normalized()
		quad(Vector3(x0 + ia, a.y, a.x), Vector3(x1 - ia, a.y, a.x), Vector3(x1 - ib, b.y, b.x), Vector3(x0 + ib, b.y, b.x), nrm, c, Vector2(0, q * 0.1), Vector2(x1 - x0, q * 0.1), Vector2(x1 - x0, q * 0.1 + 0.1), Vector2(0, q * 0.1 + 0.1))
		quad(Vector3(x0 + ia, a.y - 0.012, a.x - 0.004), Vector3(x1 - ia, a.y - 0.012, a.x - 0.004), Vector3(x1 - ib, b.y - 0.012, b.x - 0.012), Vector3(x0 + ib, b.y - 0.012, b.x - 0.012), -nrm, c.darkened(0.1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.1), Vector2(0, 0.1))


## Chairs that stand on legs, for visitors, meetings and break rooms.
func _guest_chair() -> void:
	var type: String = _opt("type", "sled")
	var c: Color = _l.cloth
	var m: Color = St.CHROME if rng.randf() < 0.45 else St.BLACK_METAL
	if _l.has("shells"):                  # all alike in a row
		m = St.CHROME
	var seat := 0.45
	match type:
		"sled":
			for x: float in [0.02, _w - 0.02]:
				bar([Vector3(x, seat + 0.20, _dp * 0.12), Vector3(x, seat + 0.20, _dp * 0.80), Vector3(x, 0.012, _dp * 0.95), Vector3(x, 0.012, _dp * 0.05), Vector3(x, seat - 0.03, _dp * 0.16)], 0.012, m, 6)
			soft(0.04, _w - 0.04, seat - 0.04, seat + 0.03, _dp * 0.10, _dp * 0.95, 0.025, c)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0, seat + 0.05, _dp * 0.10)), func(): soft(0.04, _w - 0.04, 0.0, _h - seat - 0.05, -0.03, 0.03, 0.025, c))
		"stack":
			var s := St.colour(St.pick(rng, _l.get("shells", _opt("shells", ["blue_plastic", "orange_plastic", "grey_plastic", "black_plastic", "teal_plastic", "red_plastic", "beige_plastic"]))))
			for x: float in [0.03, _w - 0.03]:
				rod(Vector3(x, 0, _dp * 0.92), Vector3(x + signf(_w * 0.5 - x) * 0.03, seat - 0.01, _dp * 0.78), 0.010, m, 6)
				rod(Vector3(x, 0, _dp * 0.04), Vector3(x + signf(_w * 0.5 - x) * 0.03, seat - 0.01, _dp * 0.24), 0.010, m, 6)
			_shell(0.03, _w - 0.03, seat, _h, _dp * 0.10, _dp * 0.94, s)
			if _opt("pad", false):
				soft(0.05, _w - 0.05, seat + 0.0, seat + 0.03, _dp * 0.25, _dp * 0.88, 0.012, c)
		"fold":
			var s: Color = St.colour(St.pick(rng, ["beige_steel", "grey_steel", "black_steel", "walnut_steel"]))
			for x: float in [0.02, _w - 0.02]:
				rod(Vector3(x, 0, _dp * 0.95), Vector3(x, _h, _dp * 0.04), 0.011, s, 6)
				rod(Vector3(x, 0, _dp * 0.08), Vector3(x, seat, _dp * 0.80), 0.010, s, 6)
			soft(0.03, _w - 0.03, seat - 0.012, seat + 0.012, _dp * 0.22, _dp * 0.88, 0.010, s if rng.randf() < 0.6 else c)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, _h - 0.24, _dp * 0.15)), func(): soft(0.02, _w - 0.02, 0.0, 0.20, 0.0, 0.016, 0.007, s))
		"arm":
			# A wooden frame with a padded seat and back.
			var w: Color = _l.body if St.wooden(_l.finish) else St.colour("walnut_lam")
			for x: float in [0.0, _w - 0.045]:
				box(x, x + 0.045, 0, seat + 0.20, _dp - 0.09, _dp - 0.045, w, ALL, true)
				post(Vector3(x + 0.0225, 0, 0.05), Vector2(0.0225, 0.022), Vector3(x + 0.0225, _h - 0.05, 0.02), Vector2(0.0225, 0.018), w)
				soft(x - 0.005, x + 0.05, seat + 0.20, seat + 0.235, 0.03, _dp - 0.03, 0.010, w)
			box(0.04, _w - 0.04, seat - 0.09, seat - 0.04, 0.05, _dp - 0.05, w, SIDES | BOTTOM)
			soft(0.05, _w - 0.05, seat - 0.045, seat + 0.035, 0.06, _dp - 0.02, 0.028, c)
			soft(0.05, _w - 0.05, seat + 0.09, _h, 0.015, 0.085, 0.028, c)
		"tub":
			for p in _corners(0.09):
				post(Vector3(p.x, 0, p.y), Vector2(0.014, 0.014), Vector3(p.x, 0.17, p.y), Vector2(0.020, 0.020), _l.body)
			var n := 9
			for q in n:
				var a0 := PI + PI * q / n
				var a1 := PI + PI * (q + 1) / n
				var k0 := Vector2(_w * 0.5 + cos(a0) * _w * 0.5, _dp * 0.56 + sin(a0) * _dp * 0.55)
				var k1 := Vector2(_w * 0.5 + cos(a1) * _w * 0.5, _dp * 0.56 + sin(a1) * _dp * 0.55)
				var i0 := Vector2(_w * 0.5 + cos(a0) * _w * 0.37, _dp * 0.56 + sin(a0) * _dp * 0.40)
				var i1 := Vector2(_w * 0.5 + cos(a1) * _w * 0.37, _dp * 0.56 + sin(a1) * _dp * 0.40)
				var am := (a0 + a1) * 0.5
				var out := Vector3(cos(am), 0, sin(am))
				quad(Vector3(k0.x, 0.16, k0.y), Vector3(k1.x, 0.16, k1.y), Vector3(k1.x, _h - 0.03, k1.y), Vector3(k0.x, _h - 0.03, k0.y), out, c, Vector2(q * 0.1, 0), Vector2(q * 0.1 + 0.1, 0), Vector2(q * 0.1 + 0.1, 0.5), Vector2(q * 0.1, 0.5))
				quad(Vector3(i0.x, seat - 0.02, i0.y), Vector3(i1.x, seat - 0.02, i1.y), Vector3(i1.x, _h - 0.03, i1.y), Vector3(i0.x, _h - 0.03, i0.y), -out, c, Vector2(q * 0.1, 0), Vector2(q * 0.1 + 0.1, 0), Vector2(q * 0.1 + 0.1, 0.5), Vector2(q * 0.1, 0.5))
				quad(Vector3(k0.x, _h - 0.03, k0.y), Vector3(k1.x, _h - 0.03, k1.y), Vector3(i1.x, _h - 0.03, i1.y), Vector3(i0.x, _h - 0.03, i0.y), Vector3.UP, c, k0, k1, i1, i0)
			for x: float in [0.0, _w * 0.87]:
				soft(x, x + _w * 0.13, 0.16, _h - 0.03, _dp * 0.54, _dp * 0.96, 0.03, c)
			soft(_w * 0.10, _w * 0.90, 0.17, seat + 0.02, _dp * 0.16, _dp * 0.99, 0.04, c.lightened(0.02))
		"tablet":
			# For training rooms: with a little table on its arm.
			for x: float in [0.04, _w * 0.80]:
				bar([Vector3(x, 0.0, _dp * 0.90), Vector3(x, seat - 0.01, _dp * 0.78), Vector3(x, seat - 0.01, _dp * 0.20), Vector3(x, 0.0, _dp * 0.06)], 0.011, m, 6)
			var s := St.colour(St.pick(rng, ["blue_plastic", "grey_plastic", "black_plastic", "red_plastic", "beige_plastic"]))
			_shell(0.02, _w * 0.82, seat, _h, _dp * 0.08, _dp * 0.86, s)
			bar([Vector3(_w * 0.80, seat - 0.01, _dp * 0.30), Vector3(_w * 0.88, 0.60, _dp * 0.34), Vector3(_w * 0.88, 0.69, _dp * 0.40)], 0.011, m, 6)
			plate([Vector2(_w * 0.70, _dp * 0.98), Vector2(_w * 0.52, _dp * 0.86), Vector2(_w * 0.60, _dp * 0.66), Vector2(_w * 0.80, _dp * 0.30), Vector2(_w, _dp * 0.30), Vector2(_w, _dp * 0.92)], 0.69, 0.71, St.colour("oak_lam"))
		_:
			_legs("square", seat - 0.02, _l.body, 0.04)
			soft(0, _w, seat - 0.03, seat + 0.04, 0, _dp, 0.02, c)
			soft(0, _w, seat + 0.08, _h, 0, 0.06, 0.02, c)
			for x: float in [0.05, _w - 0.09]:
				box(x, x + 0.04, seat, seat + 0.12, 0.012, 0.045, _l.body, SIDES)


## Seats on a beam, as in waiting rooms, some with a little table between them.
func _beam_seat() -> void:
	var n: int = _opt("seats", 3)
	var c: Color = _l.cloth
	var m: Color = St.CHROME if rng.randf() < 0.5 else St.BLACK_METAL
	var type: int = rng.randi() % 3
	var s := Color(St.colour("perf_steel")) if type == 0 else (St.colour(St.pick(rng, ["blue_plastic", "grey_plastic", "orange_plastic", "black_plastic", "teal_plastic"])) if type == 1 else c)
	box(0.06, _w - 0.06, 0.32, 0.37, _dp * 0.42, _dp * 0.50, m)
	for x: float in [_w * 0.14, _w * 0.86]:
		box(x - 0.025, x + 0.025, 0.02, 0.34, _dp * 0.42, _dp * 0.50, m, SIDES)
		soft(x - 0.03, x + 0.03, 0, 0.03, _dp * 0.06, _dp * 0.94, 0.008, m)
	var w := _w / n
	var table := n - 2 if _opt("table", false) and n >= 3 else -1
	for q in n:
		if q == table:
			soft(w * q + 0.03, w * (q + 1) - 0.03, 0.40, 0.43, _dp * 0.15, _dp * 0.90, 0.008, _l.top)
			continue
		if type == 2:
			soft(w * q + 0.02, w * (q + 1) - 0.02, 0.38, 0.46, _dp * 0.12, _dp * 0.96, 0.028, s)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.47, _dp * 0.14)), func(): soft(w * q + 0.02, w * (q + 1) - 0.02, 0, _h - 0.48, -0.03, 0.035, 0.028, s))
		else:
			_shell(w * q + 0.02, w * (q + 1) - 0.02, 0.44, _h, _dp * 0.12, _dp * 0.95, s)
	for q in n + 1:
		var x := clampf(w * q, 0.02, _w - 0.02)
		bar([Vector3(x, 0.37, _dp * 0.46), Vector3(x, 0.62, _dp * 0.40), Vector3(x, 0.62, _dp * 0.78)], 0.012, m, 5)


# ------------------------------------------------------------------ boards on the wall and on wheels

func _board() -> void:
	var type: String = _opt("type", "white")
	var skin: int = {"white": K.WHITEBOARD, "sticky": K.STICKY_BOARD, "chalk": K.CHALKBOARD, "pin": K.PINBOARD}.get(type, 0)
	var frame: Color = St.NICKEL if type in ["white", "sticky", "blank", "glass"] and rng.randf() < 0.75 else (_l.body if St.wooden(_l.finish) else St.colour("honey_oak"))
	if _d.has("doors"):
		# A cabinet in the wall: the board inside shows between its open doors.
		var c: Color = _l.body
		_carcass(0, _w, 0, _h, 0, _dp - T, "C")
		return
	if type == "screen":
		# A roll-down screen in its case.
		soft(0, _w, _h - 0.09, _h, 0, 0.09, 0.02, St.colour(St.pick(rng, ["white_steel", "black_steel", "beige_steel"])))
		if _opt("down", rng.randf() < 0.55):
			front(0.05, _w - 0.05, 0.03, _h - 0.09, 0.045, Color(0.08, 0.08, 0.08, K.PAINT / 255.0))
			front(0.09, _w - 0.09, 0.09, _h - 0.13, 0.046, Color(0.90, 0.90, 0.88, K.PAINT / 255.0))
			rod(Vector3(0.03, 0.03, 0.045), Vector3(_w - 0.03, 0.03, 0.045), 0.014, BLACK, 6)
		return
	var f := 0.022
	if type == "glass":
		f = 0.0
		soft(0, _w, 0, _h, 0.018, 0.026, 0.002, Color(0.80, 0.88, 0.87, K.ENAMEL / 255.0))
		detail(true)
		for p: Vector2 in [Vector2(0.06, 0.06), Vector2(_w - 0.06, 0.06), Vector2(0.06, _h - 0.06), Vector2(_w - 0.06, _h - 0.06)]:
			turned_out(p.x, p.y, 0.0, [Vector2(0.012, 0), Vector2(0.012, 0.032), Vector2(0, 0.033)], 8, St.CHROME)
		detail(false)
	else:
		box(0, _w, 0, _h, 0, 0.014, frame, LEFT | RIGHT | TOP | BOTTOM)
		_ring(0, _w, 0, _h, 0.014, f, 0.018, frame)
		if skin > 0:
			# The print is square: wide boards show it twice.
			var n := maxi(1, roundi((_w - 2 * f) / (_h - 2 * f)))
			for q in n:
				var a := lerpf(f, _w - f, float(q) / n)
				var b := lerpf(f, _w - f, (q + 1.0) / n)
				if n > 1 and rng.randf() < 0.45 and type != "pin":
					front(a, b, f, _h - f, 0.012, Color(0.93, 0.94, 0.945, K.ENAMEL / 255.0) if type != "chalk" else Color(0.18, 0.30, 0.24, K.PAINT / 255.0))
				else:
					print_front(a, b, f, _h - f, 0.012, print_of(skin))
		elif type == "cork":
			front(f, _w - f, f, _h - f, 0.012, Color(0.70, 0.53, 0.35, K.CORK / 255.0))
		else:
			front(f, _w - f, f, _h - f, 0.012, Color(0.93, 0.94, 0.945, K.ENAMEL / 255.0))
	if type in ["white", "sticky", "blank", "glass", "chalk"]:
		detail(true)
		box(_w * 0.2, _w * 0.8, -0.012, 0.0, 0.0, 0.07, frame)
		for q in 4:
			var x := lerpf(_w * 0.25, _w * 0.62, q / 3.0)
			rod(Vector3(x, 0.008, 0.045), Vector3(x + 0.12, 0.008, 0.045), 0.008, St.colour(St.pick(rng, ["blue_plastic", "red_plastic", "black_plastic", "green_plastic"])) if type != "chalk" else PAPER, 5)
		soft(_w * 0.72, _w * 0.72 + 0.12, 0.0, 0.035, 0.02, 0.065, 0.006, BLACK)
		detail(false)


## Flip charts, and whiteboards on wheels.
func _easel() -> void:
	var m := St.NICKEL if rng.randf() < 0.6 else St.BLACK_METAL
	if _opt("wheels", false):
		for x: float in [0.03, _w - 0.03]:
			box(x - 0.018, x + 0.018, 0.09, _h, _dp * 0.5 - 0.018, _dp * 0.5 + 0.018, m, SIDES | TOP)
			box(x - 0.018, x + 0.018, 0.07, 0.10, 0.02, _dp - 0.02, m)
			for z: float in [0.04, _dp - 0.04]:
				box(x - 0.014, x + 0.014, 0, 0.07, z - 0.028, z + 0.028, BLACK, SIDES)
		var y0 := _h * 0.40
		box(0.05, _w - 0.05, y0, _h - 0.02, _dp * 0.5 - 0.014, _dp * 0.5 + 0.014, m, LEFT | RIGHT | TOP | BOTTOM | BACK)
		print_front(0.06, _w - 0.06, y0 + 0.01, _h - 0.03, _dp * 0.5 + 0.015, print_of(St.pick(rng, [K.WHITEBOARD, K.STICKY_BOARD, K.CHALKBOARD])))
		box(0.05, _w - 0.05, y0 - 0.012, y0, _dp * 0.5, _dp * 0.5 + 0.07, m)
		return
	# Three legs and a pad of paper.
	var back := _dp * 0.42
	for x: float in [0.06, _w - 0.06]:
		rod(Vector3(x, 0, _dp - 0.03), Vector3(lerpf(x, _w * 0.5, 0.25), _h, back), 0.012, m, 6)
	rod(Vector3(_w * 0.5, 0, 0.02), Vector3(_w * 0.5, _h * 0.92, back), 0.012, m, 6)
	inside(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, _h * 0.44, _dp * 0.80)), func():
		var top := _h * 0.56
		box(0.02, _w - 0.02, 0, top, -0.02, 0.0, St.colour("grey_steel"))
		front(0.05, _w - 0.05, 0.03, top - 0.02, 0.012, PAPER)
		box(0.05, _w - 0.05, 0.03, top - 0.02, 0.0, 0.012, PAPER, LEFT | RIGHT | BOTTOM)
		print_front(0.09, _w - 0.09, top * 0.30, top * 0.88, 0.013, print_of(St.pick(rng, [K.WHITEBOARD, K.CHARTS, K.WHITEBOARD])))
		box(0.04, _w - 0.04, top - 0.03, top, 0.0, 0.022, BLACK)
		box(0.05, _w - 0.05, -0.01, 0.0, 0, 0.06, m))


func _lectern() -> void:
	var c: Color = _l.body
	if _opt("slim", false):
		box(_w * 0.42, _w * 0.58, 0.02, _h - 0.18, _dp * 0.4, _dp * 0.55, c, SIDES)
		soft(_w * 0.1, _w * 0.9, 0, 0.03, 0.05, _dp - 0.05, 0.008, c)
	else:
		_carcass(0.02, _w - 0.02, 0.06, _h - 0.20, 0.06, _dp - T, "o" if rng.randf() < 0.6 else "o/2:c")
		box(0.0, _w, 0, 0.06, 0.03, _dp, c.darkened(0.15))
		_back_panel(0.07, _w - 0.07, 0.14, _h - 0.30, 0.06, c)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, _h - 0.05, 0.0)), func():
		soft(-0.02, _w + 0.02, -0.03, 0.0, 0.0, _dp * 1.02, 0.006, _l.top)
		box(0.04, _w - 0.04, 0.0, 0.02, _dp * 0.96, _dp * 0.99, _l.top)
		print_top(_w * 0.3, _w * 0.7, _dp * 0.3, _dp * 0.9, 0.002, PAPER))
	detail(true)
	bar([Vector3(_w * 0.5, _h - 0.05, 0.04), Vector3(_w * 0.5, _h + 0.12, 0.10), Vector3(_w * 0.5, _h + 0.18, 0.22)], 0.006, BLACK, 5)
	turned_out(_w * 0.5, _h + 0.18, 0.21, [Vector2(0.010, 0), Vector2(0.016, 0.02), Vector2(0.012, 0.045), Vector2(0, 0.05)], 8, BLACK)
	detail(false)


# ------------------------------------------------------------------ machines

## Copiers on the floor: paper drawers, a slot where copies come out, a lid, a panel.
func _copier() -> void:
	var c := St.colour(St.pick(rng, ["white_plastic", "beige_plastic", "gloss_white", "putty_lam"]))
	var dark := St.colour(St.pick(rng, ["charcoal", "grey_plastic", "slate_blue", "black_plastic"]))
	var main_w := minf(_w, 0.62)
	var x0 := _w - main_w
	var n: int = _opt("trays", 3)
	box(x0 + 0.02, _w - 0.02, 0, 0.05, 0.03, _dp - 0.05, BLACK, SIDES)
	var y_slot := _h * 0.60
	soft(x0, _w, 0.05, y_slot, 0, _dp - 0.02, 0.010, c)
	for q in n:
		var a := lerpf(0.07, y_slot - 0.10, float(q) / n)
		var b := lerpf(0.07, y_slot - 0.10, (q + 1.0) / n)
		soft(x0 + 0.012, _w - 0.012, a + 0.004, b - 0.004, _dp - 0.03, _dp, 0.008, c if q % 2 == 0 else c.darkened(0.04))
		box(x0 + main_w * 0.34, x0 + main_w * 0.66, b - 0.045, b - 0.02, _dp, _dp + 0.001, dark, FRONT)
	# Where copies come out.
	var y_scan := _h - 0.20
	box(x0, _w, y_slot, y_scan, 0, _dp * 0.30, c)
	box(_w - 0.08, _w, y_slot, y_scan, 0, _dp - 0.03, c)
	box(x0 + 0.03, _w - 0.09, y_slot + 0.001, y_slot + 0.010, _dp * 0.3, _dp * 0.9, dark, TOP | SIDES)
	if rng.randf() < 0.5:
		_pile(x0 + 0.10, x0 + 0.38, y_slot + 0.010, _dp * 0.42, _dp * 0.42 + 0.21, rng.randf_range(0.004, 0.03))
	soft(x0, _w, y_scan, y_scan + 0.08, 0, _dp - 0.02, 0.010, c)
	soft(x0 + 0.01, _w - 0.03, y_scan + 0.082, _h, 0.01, _dp - 0.10, 0.018, dark)
	soft(x0 + 0.05, x0 + 0.30, _h, _h + 0.03, 0.06, _dp - 0.18, 0.010, dark.lightened(0.05))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, y_scan + 0.03, _dp - 0.02)), func():
		soft(x0 + main_w * 0.18, _w - 0.02, 0.0, 0.17, -0.02, 0.018, 0.008, dark)
		print_front(x0 + main_w * 0.21, _w - 0.03, 0.012, 0.158, 0.0185, print_of(K.COPIER_PANEL)))
	if x0 > 0.1:
		# A sorter at its side.
		soft(0.0, x0 - 0.004, 0.12, _h - 0.14, 0.04, _dp - 0.08, 0.012, c)
		for q in 3:
			var y := lerpf(_h * 0.35, _h - 0.22, q / 2.0)
			box(-0.0, x0 * 0.7, y, y + 0.012, 0.10, _dp - 0.16, dark, ALL)


## Printers for a desk or cabinet.
func _printer() -> void:
	var c := St.colour(St.pick(rng, ["white_plastic", "beige_plastic", "black_plastic", "grey_plastic"]))
	var dark := St.colour("charcoal") if c.v > 0.3 else c.lightened(0.10)
	match String(_opt("type", "laser")):
		"dot":
			# With the paper that has holes down its sides.
			soft(0, _w, 0, _h * 0.72, 0, _dp, 0.02, c)
			soft(_w * 0.06, _w * 0.94, _h * 0.60, _h * 0.80, _dp * 0.25, _dp * 0.6, 0.02, dark)
			inside(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, _h * 0.72, _dp * 0.30)), func(): box(_w * 0.14, _w * 0.86, 0.0, _h * 0.7, 0.0, 0.002, Color(0.86, 0.92, 0.86, K.PAPER_EDGES / 255.0), FRONT | BACK))
		"fax":
			soft(0, _w, 0, _h * 0.6, 0, _dp, 0.02, c)
			soft(_w * 0.30, _w, _h * 0.55, _h * 0.72, _dp * 0.35, _dp * 0.95, 0.012, dark)
			print_top(_w * 0.36, _w * 0.94, _dp * 0.42, _dp * 0.90, _h * 0.7205, print_of(K.COPIER_PANEL))
			soft(_w * 0.03, _w * 0.24, _h * 0.55, _h * 0.85, _dp * 0.10, _dp * 0.92, 0.02, dark)
			inside(Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0, _h * 0.6, _dp * 0.22)), func(): box(_w * 0.35, _w * 0.85, 0.0, _h * 0.7, 0.0, 0.002, PAPER, FRONT | BACK))
		_:
			soft(0, _w, 0, _h * 0.86, 0, _dp * 0.94, 0.018, c)
			soft(0.012, _w - 0.012, _h * 0.05, _h * 0.32, _dp * 0.93, _dp, 0.008, c.darkened(0.05))
			box(_w * 0.30, _w * 0.70, _h * 0.20, _h * 0.27, _dp, _dp + 0.001, dark, FRONT)
			soft(0.0, _w, _h * 0.86, _h, 0, _dp * 0.42, 0.012, c)
			flat(_w * 0.12, _w * 0.88, _dp * 0.42, _dp * 0.80, _h * 0.861, dark)
			if rng.randf() < 0.5:
				_pile(_w * 0.2, _w * 0.8, _h * 0.862, _dp * 0.45, _dp * 0.85, 0.008)
			print_top(_w * 0.60, _w * 0.94, _dp * 0.82, _dp * 0.93, _h * 0.8615, print_of(K.COPIER_PANEL))


## Wide printers for plans, on legs, with a roll and a bin of cloth.
func _plotter() -> void:
	var c := St.colour(St.pick(rng, ["white_plastic", "grey_plastic", "beige_plastic"]))
	for x: float in [0.10, _w - 0.10]:
		box(x - 0.03, x + 0.03, 0.06, _h * 0.72, _dp * 0.42, _dp * 0.58, BLACK, SIDES)
		soft(x - 0.03, x + 0.03, 0.03, 0.07, 0.02, _dp - 0.02, 0.010, BLACK)
		for z: float in [0.05, _dp - 0.05]:
			box(x - 0.014, x + 0.014, 0, 0.035, z - 0.02, z + 0.02, BLACK, SIDES)
	soft(0, _w, _h * 0.72, _h, _dp * 0.12, _dp * 0.82, 0.03, c)
	soft(_w * 0.10, _w * 0.80, _h * 0.88, _h + 0.004, _dp * 0.30, _dp * 0.76, 0.02, St.colour("charcoal"))
	print_top(_w * 0.83, _w * 0.98, _dp * 0.40, _dp * 0.75, _h + 0.003, print_of(K.COPIER_PANEL))
	rod(Vector3(0.12, _h * 0.66, _dp * 0.20), Vector3(_w - 0.12, _h * 0.66, _dp * 0.20), 0.05, PAPER, 12)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(0, _h * 0.40, _dp * 0.84)), func(): print_front(_w * 0.16, _w * 0.80, 0.0, _h * 0.40, 0.0, print_of(K.BLUEPRINT)))
	bar([Vector3(0.10, _h * 0.42, _dp * 0.5), Vector3(0.12, _h * 0.20, _dp * 0.9), Vector3(_w - 0.12, _h * 0.20, _dp * 0.9), Vector3(_w - 0.10, _h * 0.42, _dp * 0.5)], 0.007, BLACK, 5)


func _vending() -> void:
	var type: String = _opt("type", "snacks")
	var c := St.colour(St.pick(rng, ["black_steel", "charcoal_steel", "blue_steel", "red_steel", "light_steel"] if type != "coffee" else ["walnut_steel", "black_steel", "burgundy_steel"]))
	var z := _dp - 0.05
	box(0.02, _w - 0.02, 0, 0.07, 0.03, z - 0.04, BLACK, SIDES)
	box(0, _w, 0.07, _h, 0, z, c, ALL & ~FRONT)
	soft(0, _w, 0.07, _h, z, _dp, 0.012, c)
	var px := _w * 0.76          # the column with the coin slot
	if type in ["drinks", "combo"]:
		holds("soda", 30 if type == "drinks" else 16)
	match type:
		"snacks", "combo":
			var y0 := _h * (0.28 if type == "snacks" else 0.44)
			front(0.05, px, y0 - 0.012, _h - 0.08, _dp + 0.001, BLACK)
			printed("snacks", 36 if type == "snacks" else 20, 0.062, px - 0.012, y0, _h - 0.092, _dp + 0.0016, print_of(K.SNACKS))
			if type == "combo":
				print_front(0.05, px, 0.34, y0 - 0.03, _dp + 0.0012, print_of(K.COLD_DRINKS))
			soft(0.08, px - 0.03, 0.13, 0.13 + _h * 0.10, _dp - 0.01, _dp + 0.008, 0.006, BLACK)
		"drinks":
			print_front(0.04, px, _h * 0.22, _h - 0.05, _dp + 0.001, print_of(K.COLD_DRINKS))
			soft(0.10, px - 0.05, 0.14, 0.14 + _h * 0.10, _dp - 0.01, _dp + 0.010, 0.008, BLACK)
			for q in 8:
				box(px + 0.03, _w - 0.05, _h * 0.52 + q * 0.055, _h * 0.52 + q * 0.055 + 0.04, _dp, _dp + 0.006, St.colour(St.pick(rng, ["red_plastic", "white_plastic", "green_plastic", "orange_plastic", "blue_plastic", "purple_plastic"])), SIDES | TOP | BOTTOM)
		"coffee":
			front(0.08, _w - 0.08, _h * 0.70, _h - 0.08, _dp + 0.001, Color(0.30, 0.17, 0.10, K.ENAMEL / 255.0))
			for q in 5:
				turned_out(lerpf(0.18, _w - 0.18, q / 4.0), _h * 0.62, _dp, [Vector2(0.022, 0), Vector2(0.018, 0.012), Vector2(0, 0.013)], 10, St.CHROME)
			box(_w * 0.30, _w * 0.70, _h * 0.36, _h * 0.54, _dp, _dp + 0.0015, BLACK, FRONT)
			turned(_w * 0.5, _dp + 0.004, [Vector2(0.026, _h * 0.362), Vector2(0.034, _h * 0.362 + 0.09)], 10, PAPER)
	if type != "coffee":
		# Display, keys, coins.
		var y := _h * 0.66
		box(px + 0.03, _w - 0.04, y + 0.30, y + 0.36, _dp, _dp + 0.002, Color(0.10, 0.30, 0.22, K.ENAMEL / 255.0), FRONT)
		if type != "drinks":
			for q in 12:
				var kx := px + 0.045 + q % 3 * (_w - px - 0.09) / 2.6
				box(kx, kx + 0.022, y + 0.08 + q / 3 * 0.045, y + 0.11 + q / 3 * 0.045, _dp, _dp + 0.004, St.NICKEL, SIDES | TOP | BOTTOM)
	detail(true)
	var cx := (px + _w) * 0.5 if type != "coffee" else _w - 0.12
	box(cx - 0.012, cx + 0.012, _h * 0.46, _h * 0.50, _dp, _dp + 0.006, St.CHROME)
	box(cx - 0.035, cx + 0.035, _h * 0.24, _h * 0.29, _dp, _dp + 0.010, St.CHROME)
	turned_out(_w - 0.035, _h * 0.40, _dp, [Vector2(0.014, 0), Vector2(0.014, 0.010), Vector2(0, 0.012)], 10, St.CHROME)
	detail(false)


## Water coolers, with a bottle on top or without.
func _cooler() -> void:
	var c := St.colour(St.pick(rng, ["white_plastic", "gloss_white", "black_plastic", "stainless", "beige_plastic"]))
	var y1 := _h if not _opt("bottle", true) else _h - 0.40
	soft(0, _w, 0.02, y1, 0, _dp, 0.02, c)
	if _opt("door", true):
		_slab(0.03, _w - 0.03, 0.06, y1 * 0.50, _dp - T + 0.006, c)
	soft(0.03, _w - 0.03, y1 * 0.60, y1 * 0.94, _dp - 0.004, _dp + 0.004, 0.003, c.darkened(0.2) if c.v > 0.3 else c.lightened(0.1))
	box(0.05, _w - 0.05, y1 * 0.60, y1 * 0.615, _dp, _dp + 0.05, BLACK)
	for q in 2:
		var x := _w * (0.34 + 0.32 * q)
		box(x - 0.014, x + 0.014, y1 * 0.80, y1 * 0.86, _dp, _dp + 0.045, St.colour("blue_plastic") if q == 0 else St.colour("red_plastic"))
	if _opt("bottle", true):
		var b := Color(0.46, 0.66, 0.82, K.ENAMEL / 255.0)
		thing("water_bottle")
		turned(_w * 0.5, _dp * 0.5, [Vector2(0.05, y1 - 0.01), Vector2(0.055, y1 + 0.03), Vector2(0.125, y1 + 0.09), Vector2(0.135, y1 + 0.12), Vector2(0.128, y1 + 0.16), Vector2(0.135, y1 + 0.20), Vector2(0.135, _h - 0.03), Vector2(0.11, _h), Vector2(0, _h)], 16, b)
		done()


## Racks of computer equipment.
func _server_rack() -> void:
	var type: String = _opt("type", "cabinet")
	var c := St.colour(St.pick(rng, ["black_steel", "black_steel", "charcoal_steel", "putty_steel"]))
	var gear: Array = _opt("gear", ["servers", "patch"])
	if type == "open":
		# Two posts, or four, with the equipment between them.
		for x: float in [0.02, _w - 0.05]:
			box(x, x + 0.03, 0.02, _h, _dp * 0.45, _dp * 0.52, St.NICKEL, SIDES | TOP)
		for z: float in [0.0, _dp - 0.06]:
			box(0, _w, 0, 0.05, z, z + 0.06, St.NICKEL)
		for x: float in [0.0, _w - 0.06]:
			box(x, x + 0.06, 0, 0.05, 0, _dp, St.NICKEL)
		_gear(0.05, _w - 0.05, 0.30, _h - 0.06, _dp * 0.53, gear)
		box(0.05, _w - 0.05, 0.30, _h - 0.06, _dp * 0.20, _dp * 0.53 - 0.002, BLACK, SIDES | TOP | BOTTOM)
		return
	var y0 := 0.0 if _d.has("hang") else 0.06
	if y0 > 0.0:
		for p in _corners(0.06):
			box(p.x - 0.025, p.x + 0.025, 0, y0, p.y - 0.025, p.y + 0.025, BLACK, SIDES)
	box(0, _w, y0, _h, 0, _dp - 0.03, c, ALL & ~FRONT)
	var z := _dp - 0.03
	for x: float in [0.0, _w - 0.04]:
		front(x, x + 0.04, y0, _h, z, c, true)
	front(0.04, _w - 0.04, y0, y0 + 0.05, z, c)
	front(0.04, _w - 0.04, _h - 0.05, _h, z, c)
	_gear(0.04, _w - 0.04, y0 + 0.05, _h - 0.05, z - 0.04, gear)
	match String(St.pick(rng, _opt("doors", ["mesh", "glass", "none"]))):
		"mesh":
			front(0.03, _w - 0.03, y0 + 0.04, _h - 0.04, _dp, Color(0.20, 0.20, 0.21, K.PERFORATED / 255.0))
			_ring(0.0, _w, y0, _h, z, 0.03, _dp, c)
			detail(true)
			box(_w - 0.07, _w - 0.045, (y0 + _h) * 0.5 - 0.07, (y0 + _h) * 0.5 + 0.07, _dp, _dp + 0.012, St.NICKEL)
			detail(false)
		"glass":
			_ring(0.0, _w, y0, _h, z, 0.03, _dp, c)
			_ring(0.03, _w - 0.03, y0 + 0.03, _h - 0.03, _dp, 0.02, _dp - 0.012, c)
			detail(true)
			box(_w - 0.07, _w - 0.045, (y0 + _h) * 0.5 - 0.05, (y0 + _h) * 0.5 + 0.05, _dp, _dp + 0.012, St.NICKEL)
			detail(false)


func _gear(x0: float, x1: float, y0: float, y1: float, z: float, kinds: Array) -> void:
	var y := y0
	while y < y1 - 0.05:
		var kind: String = St.pick(rng, kinds)
		var h := minf({"servers": 0.62, "patch": 0.36, "blank": 0.18, "drawer": 0.18}[kind], y1 - y)
		match kind:
			"servers", "patch":
				var skin := K.SERVERS if kind == "servers" else K.PATCH_PANEL
				var full := 0.62 if kind == "servers" else 0.50
				var s := shift
				shift = Vector2.ZERO
				quad(Vector3(x0, y, z), Vector3(x1, y, z), Vector3(x1, y + h, z), Vector3(x0, y + h, z), Vector3.BACK, print_of(skin),
					Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, minf(h, full)), Vector2(0, minf(h, full)))
				shift = s
			"drawer":
				front(x0, x1, y, y + h, z, St.colour("black_steel"))
				box(x0 + 0.03, x1 - 0.03, y + 0.01, y + h - 0.01, z, z + 0.012, St.colour("charcoal_steel"), ALL)
				turned_out((x0 + x1) * 0.5, y + h * 0.5, z + 0.012, [Vector2(0.012, 0), Vector2(0.012, 0.012), Vector2(0, 0.013)], 8, St.NICKEL)
			_:
				front(x0, x1, y, y + h, z, St.colour("black_steel"))
		y += h


## Shredders, and the locked bins papers wait in for one.
func _shredder() -> void:
	var c := St.colour(St.pick(rng, ["black_plastic", "grey_plastic", "beige_plastic"]))
	if _opt("console", false):
		var b: Color = _l.body if rng.randf() < 0.6 else St.colour("putty_lam")
		box(0, _w, 0.0, _h - 0.03, 0, _dp - T, b, ALL)
		_slab(0.012, _w - 0.012, 0.03, _h * 0.78, _dp - T, b)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, _h, 0)), func(): soft(-0.01, _w + 0.01, -0.03, 0, 0.0, _dp * 1.03, 0.006, b))
		box(_w * 0.16, _w * 0.84, _h * 0.84, _h * 0.855, _dp - T, _dp - T + 0.002, BLACK, FRONT)
		detail(true)
		turned_out(_w * 0.82, _h * 0.68, _dp, [Vector2(0.014, 0), Vector2(0.014, 0.010), Vector2(0, 0.011)], 10, St.CHROME)
		detail(false)
		return
	soft(0, _w, 0.02, _h * 0.80, 0, _dp, 0.02, c)
	front(_w * 0.18, _w * 0.82, _h * 0.20, _h * 0.62, _dp + 0.001, Color(0.12, 0.13, 0.14, K.ENAMEL / 255.0))
	soft(-0.005, _w + 0.005, _h * 0.80, _h, -0.005, _dp + 0.005, 0.025, c.lightened(0.06))
	flat(_w * 0.15, _w * 0.85, _dp * 0.46, _dp * 0.52, _h + 0.0008, Color(0.02, 0.02, 0.02, K.PAINT / 255.0))
	detail(true)
	box(_w * 0.80, _w * 0.90, _h - 0.0005, _h + 0.006, _dp * 0.66, _dp * 0.80, St.colour("green_plastic"))
	detail(false)


## Bins side by side for paper, cans and the rest, each with its own hole.
func _recycler() -> void:
	var names: Array = _d.parts
	var n := names.size()
	var c: Color = _l.body if _opt("cabinet", false) else St.colour("grey_plastic")
	for q in n:
		var a := _w * q / n + 0.004
		var b := _w * (q + 1) / n - 0.004
		_container(names[q], 1.0 / n, AABB(Vector3(a, 0, 0), Vector3(b - a, _h, _dp)))
		var hue: Color = St.colour({"paper": "blue_plastic", "cans": "green_plastic", "trash": "black_plastic", "bottles": "yellow_plastic"}.get(names[q], "grey_plastic"))
		if _opt("cabinet", false):
			box(a, b, 0.0, _h, 0, _dp - T, c, ALL)
			_slab(a + 0.01, b - 0.01, 0.05, _h * 0.72, _dp - T, _l.front)
			box(a + 0.05, b - 0.05, _h * 0.80, _h * 0.90, _dp - T, _dp - T + 0.002, BLACK, FRONT)
			detail(true)
			box(a + 0.05, b - 0.05, _h * 0.735, _h * 0.775, _dp - T, _dp - T + 0.002, hue, FRONT)
			detail(false)
		else:
			soft(a, b, 0, _h - 0.08, 0, _dp, 0.025, hue if q > 0 or rng.randf() < 0.7 else c)
			soft(a - 0.002, b + 0.002, _h - 0.08, _h, -0.004, _dp + 0.004, 0.02, hue.darkened(0.12))
			var hole := Color(0.02, 0.02, 0.02, K.PAINT / 255.0)
			if names[q] == "paper":
				flat(a + 0.05, b - 0.05, _dp * 0.42, _dp * 0.56, _h + 0.0008, hole)
			else:
				turned((a + b) * 0.5, _dp * 0.5, [Vector2(0.08, _h + 0.0008), Vector2(0.0, _h + 0.0010)], 14, hole)
			print_front(a + (b - a) * 0.28, b - (b - a) * 0.28, _h * 0.45, _h * 0.45 + (b - a) * 0.44, _dp + 0.0012, Color(0.93, 0.93, 0.91, K.PLASTIC / 255.0))


# ------------------------------------------------------------------ paper, plans, mail

## Paper on the wall, without a frame.
func _poster() -> void:
	var y1 := _h
	print_front(0, _w, 0, _h, 0.006, print_of(St.pick(rng, _d.prints)))
	box(0, _w, 0, _h, 0, 0.0055, PAPER, LEFT | RIGHT | TOP | BOTTOM)
	detail(true)
	for x: float in [0.02, _w - 0.02]:
		turned_out(x, y1 - 0.02, 0.006, [Vector2(0.006, 0), Vector2(0.005, 0.004), Vector2(0, 0.006)], 6, St.colour("red_plastic"))
	detail(false)


## Racks for leaflets and magazines: rows of covers, leaning back.
func _litrack() -> void:
	var n: int = _opt("tiers", 4)
	var c: Color = _l.body if _opt("wood", rng.randf() < 0.5) else St.colour(St.pick(rng, ["black_steel", "clear_plastic", "grey_steel"]))
	var skins := K.MAGAZINES
	if _opt("spin", false):
		# One that turns, with pockets on four sides.
		turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.42, 0), Vector2(_w * 0.42, 0.02), Vector2(0.03, 0.04), Vector2(0.025, _h)], 16, c)
		for q in 4:
			inside(Transform3D(Basis(Vector3.UP, PI * 0.5 * q), Vector3(_w * 0.5, 0, _dp * 0.5)), func():
				for k in n:
					var y := lerpf(0.30, _h - 0.32, float(k) / maxi(n - 1, 1))
					inside(Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, y, _w * 0.30)), func():
						box(-_w * 0.26, _w * 0.26, -0.01, 0.10, 0.0, 0.03, c, ALL & ~TOP)
						_covers(-_w * 0.25, _w * 0.25, 0.0, 0.26, 0.012)))
		return
	var hang := _d.has("hang")
	var y0 := 0.0 if hang else 0.10
	for x: float in [0.0, _w - 0.02]:
		if hang:
			box(x, x + 0.02, 0, _h, 0, _dp, c, ALL, true)
		else:
			box(x, x + 0.02, 0, _h, 0, _dp * 0.5, c, ALL, true)
			post(Vector3(x + 0.01, 0, _dp * 0.55), Vector2(0.01, _dp * 0.42), Vector3(x + 0.01, _h, _dp * 0.25), Vector2(0.01, _dp * 0.16), c)
	front(0.02, _w - 0.02, y0, _h, 0.010, c.darkened(0.1))
	for k in n:
		var a := float(k) / n
		var y := lerpf(y0 + 0.02, _h, a)
		var z := lerpf(_dp * 0.80, _dp * 0.30, a) if not hang else _dp * 0.55
		var h := minf((_h - y0) / n * 0.98, 0.32)
		inside(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, y, z)), func():
			box(0.02, _w - 0.02, -0.012, h * 0.30, 0.0, 0.035, c, ALL & ~TOP)
			_covers(0.03, _w - 0.03, 0.0, h, 0.014))


## A row of magazine covers from x0 to x1 on a slope.
func _covers(x0: float, x1: float, y: float, h: float, z: float) -> void:
	var x := x0
	while x < x1 - 0.10:
		var n := mini(maxi(int((x1 - x) / 0.215), 1), rng.randi_range(1, 3))
		var w := minf(0.215 * n, x1 - x)
		if rng.randf() < 0.88:
			var from := 0.225 * (rng.randi() % 4)
			var since := _b.v.size()
			var s := shift
			shift = Vector2.ZERO
			quad(Vector3(x, y, z), Vector3(x + w - 0.01, y, z), Vector3(x + w - 0.01, y + h, z), Vector3(x, y + h, z), Vector3.BACK, print_of(K.MAGAZINES),
				Vector2(from, 0), Vector2(from + 0.225 * n, 0), Vector2(from + 0.225 * n, 0.299), Vector2(from, 0.299))
			shift = s
			goods("magazines", since, x, x + w - 0.01, n * 3, 0.225 * n / (w - 0.01))
		x += w


## Tables that tilt, for drawing plans.
func _drafting() -> void:
	var c: Color = _l.body
	var steel: bool = _opt("steel_legs", rng.randf() < 0.5)
	var m: Color = _l.steel if steel else c
	for x: float in [0.06, _w - 0.06]:
		post(Vector3(x, 0, 0.06), Vector2(0.022, 0.022), Vector3(x, _h * 0.72, _dp * 0.30), Vector2(0.022, 0.022), m)
		post(Vector3(x, 0, _dp - 0.06), Vector2(0.022, 0.022), Vector3(x, _h * 0.72, _dp * 0.70), Vector2(0.022, 0.022), m)
		box(x - 0.02, x + 0.02, _h * 0.20, _h * 0.24, 0.12, _dp - 0.12, m)
	box(0.06, _w - 0.06, _h * 0.20, _h * 0.24, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, m)
	_table_drawers(0.05, _w - 0.05, _h * 0.72 - 0.10, _h * 0.72, _dp * 0.22, _dp * 0.80, _opt("lay", "dd"))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, _h, 0.0)), func():
		soft(0, _w, -0.025, 0.0, 0.0, _dp * 1.02, 0.004, _l.top)
		flat(0.02, _w - 0.02, 0.02, _dp * 0.98, 0.0008, Color(0.62, 0.72, 0.64, K.PLASTIC / 255.0))
		print_top(_w * 0.14, _w * 0.74, _dp * 0.12, _dp * 0.86, 0.0016, print_of(K.BLUEPRINT))
		box(0.02, _w - 0.02, 0.0, 0.018, _dp * 0.98, _dp * 1.01, _l.top)
		box(0.0, _w, 0.004, 0.012, _dp * 0.66, _dp * 0.70, Color(0.82, 0.68, 0.40, K.PLASTIC / 255.0)))
	detail(true)
	bar([Vector3(_w - 0.06, _h - 0.02, 0.04), Vector3(_w - 0.02, _h + 0.34, 0.02), Vector3(_w * 0.72, _h + 0.52, _dp * 0.28)], 0.007, St.BLACK_METAL, 5)
	turned(_w * 0.72, _dp * 0.30, [Vector2(0.075, _h + 0.44), Vector2(0.03, _h + 0.53), Vector2(0.0, _h + 0.54)], 12, St.colour(St.pick(rng, ["black_steel", "red_steel", "white_steel"])))
	detail(false)


## White cardboard boxes with lids, for old files.
func _filebox() -> void:
	var n: int = _opt("stack", 1)
	var across: int = _opt("across", 1)
	var h := _h / n
	var w := _w / across
	for k in across:
		for q in n:
			if q == n - 1 and across > 1 and k > 0 and rng.randf() < 0.35:
				continue
			var o := rng.randf_range(-0.008, 0.008) if q > 0 else 0.0
			var a := w * k + 0.006 + o
			var b := w * (k + 1) - 0.006 + o
			var y := h * q
			var tint := Color(0.86, 0.85, 0.80, K.CARDBOARD / 255.0) if rng.randf() < 0.8 else Color(0.66, 0.51, 0.34, K.CARDBOARD / 255.0)
			box(a, b, y, y + h - 0.004, 0.006, _dp - 0.006, tint, LEFT | RIGHT | BACK)
			print_front(a, b, y, y + h - 0.004, _dp - 0.006, print_of(K.ARCHIVE_BOX))
			box(a - 0.005, b + 0.005, y + h - 0.055, y + h - 0.002, 0.0, _dp, tint.darkened(0.03), SIDES | TOP)


# ------------------------------------------------------------------ small things on the wall

## A steel box behind a pane, with a fire extinguisher in it; or a white one with a cross.
func _wallbox() -> void:
	if String(_d.type) == "aid":
		var c := St.colour(St.pick(rng, ["white_steel", "white_steel", "light_steel"]))
		box(0, _w, 0, _h, 0, _dp - T, c)
		_slab(0.004, _w - 0.004, 0.004, _h - 0.004, _dp - T, c)
		var x := _w * 0.5
		var y := _h * 0.56
		var s := minf(_w, _h) * 0.26
		var col := St.colour(St.pick(rng, ["red_steel", "green_plastic"]))
		front(x - s, x + s, y - s * 0.34, y + s * 0.34, _dp + 0.0012, col)
		front(x - s * 0.34, x + s * 0.34, y - s, y + s, _dp + 0.0013, col)
		return
	var c := St.colour(St.pick(rng, ["white_steel", "red_steel", "stainless", "light_steel"]))
	box(0, _w, 0, _h, 0, _dp - 0.02, c, ALL & ~FRONT)
	_ring(0, _w, 0, _h, _dp - 0.02, 0.035, _dp - 0.018, c)
	_ring(0.035, _w - 0.035, 0.035, _h - 0.035, _dp - 0.018, 0.0, 0.02, c)
	front(0.035, _w - 0.035, 0.035, _h - 0.035, 0.012, c.darkened(0.4))
	var r := minf(_w * 0.27, 0.07)
	var red := Color(0.68, 0.07, 0.06, K.ENAMEL / 255.0)
	turned(_w * 0.48, _dp * 0.45, [Vector2(0.0, 0.05), Vector2(r, 0.05), Vector2(r, _h * 0.66), Vector2(r * 0.5, _h * 0.74), Vector2(r * 0.32, _h * 0.78)], 14, red, 1.0, 0.8)
	box(_w * 0.36, _w * 0.62, _h * 0.78, _h * 0.84, _dp * 0.32, _dp * 0.5, BLACK)
	detail(true)
	bar([Vector3(_w * 0.60, _h * 0.80, _dp * 0.45), Vector3(_w * 0.78, _h * 0.66, _dp * 0.5), Vector3(_w * 0.74, _h * 0.34, _dp * 0.5)], 0.010, BLACK, 6)
	front(_w * 0.36, _w * 0.60, _h * 0.32, _h * 0.52, _dp * 0.45 + r * 0.81, PAPER)
	box(_w - 0.03, _w - 0.012, _h * 0.42, _h * 0.56, _dp - 0.018, _dp - 0.004, St.CHROME)
	detail(false)


## A clock that stamps cards, and the cards.
func _time_clock() -> void:
	var c := St.colour(St.pick(rng, ["grey_steel", "beige_steel", "black_steel"]))
	soft(0, _w * 0.42, _h * 0.35, _h, 0, _dp, 0.015, c)
	print_front(_w * 0.06, _w * 0.36, _h * 0.58, _h * 0.58 + _w * 0.30, _dp + 0.001, print_of(K.CLOCK))
	box(_w * 0.10, _w * 0.32, _h * 0.36, _h * 0.42, _dp, _dp + 0.03, BLACK)
	var x0 := _w * 0.52
	box(x0, _w, 0, _h, 0, 0.03, c)
	var n := 9
	for q in n:
		var y := lerpf(0.02, _h - 0.09, float(q) / (n - 1))
		for k in 2:
			var a := lerpf(x0 + 0.015, _w - 0.01, k / 2.0)
			var b := lerpf(x0 + 0.015, _w - 0.01, (k + 1) / 2.0) - 0.008
			box(a, b, y, y + 0.04, 0.03, 0.045, c.lightened(0.05), ALL)
			if rng.randf() < 0.75:
				box(a + 0.004, b - 0.004, y + 0.03, y + 0.075, 0.034, 0.037, Color(0.90, 0.85, 0.66, K.PAINT / 255.0), FRONT | TOP)


## Coats on a stand, or on hooks on the wall.
func _coats() -> void:
	var c: Color = _l.body if _opt("wood", rng.randf() < 0.5) else St.BLACK_METAL
	if _d.has("hang"):
		soft(0, _w, _h - 0.10, _h, 0, 0.022, 0.006, c)
		var n := maxi(3, int(_w / 0.18))
		for q in n:
			var x := _w * (q + 0.5) / n
			bar([Vector3(x, _h - 0.05, 0.02), Vector3(x, _h - 0.07, 0.07), Vector3(x, _h - 0.03, 0.09)], 0.006, _l.metal, 5)
			if rng.randf() < 0.45:
				_coat(x - 0.12, _h - 0.03)
		return
	var o := Vector3(_w * 0.5, 0, _dp * 0.5)
	turned(o.x, o.z, [Vector2(0.17, 0), Vector2(0.17, 0.025), Vector2(0.03, 0.05), Vector2(0.02, _h - 0.04), Vector2(0.03, _h), Vector2(0, _h + 0.01)], 14, c)
	for q in 6:
		var a := TAU * q / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		bar([o + Vector3.UP * (_h - 0.20), o + d * 0.12 + Vector3.UP * (_h - 0.16), o + d * 0.17 + Vector3.UP * (_h - 0.07)], 0.009, c, 5)
	for q in 3:
		if rng.randf() < 0.65:
			var turn := TAU * (q + rng.randf() * 0.5) / 3.0
			inside(Transform3D(Basis(Vector3.UP, turn), o + Vector3(sin(turn), 0, cos(turn)) * 0.02), func(): _coat(-0.12, _h - 0.14))


# ------------------------------------------------------------------ on the desk

## Everything that lies about on a desk and holds nothing, over its whole top.
func _deskset() -> void:
	var kind: String = _opt("type", "work")
	var spots := []                 # taken along x
	var z1 := _dp
	var mid := clampf(_l.get("knee", _w * rng.randf_range(0.42, 0.58)), minf(0.30, _w * 0.5), maxf(_w - 0.34, _w * 0.5))
	var old: bool = _l.style in ["tanker", "disco", "schoolhouse"] or (_l.style in ["nineties", "government"] and rng.randf() < 0.6)
	match kind:
		"meeting":
			# A phone for the whole table, and what people left.
			var o := Vector2(_w * 0.5, _dp * 0.5)
			thing("conference_phone")
			for q in 3:
				inside(Transform3D(Basis(Vector3.UP, TAU * q / 3.0), Vector3(o.x, 0, o.y)), func():
					soft(-0.045, 0.045, 0.004, 0.035, -0.01, 0.14, 0.012, BLACK))
			done()
			for q in rng.randi_range(2, 5):
				var x := rng.randf_range(0.15, _w - 0.15)
				var z := _dp * (0.20 if q % 2 == 0 else 0.80)
				if absf(x - o.x) > 0.25:
					match rng.randi() % 3:
						0: _mug(x, z)
						1: _sheet(x, z, rng.randf_range(-0.5, 0.5))
						_: _pad(x, z)
			return
		"front":
			_phone(_w * 0.30, _dp * 0.45)
			_monitor(_w * 0.60, 0.05, minf(0.48, _w * 0.4), false)
			_sheet(_w * 0.14, _dp * 0.65, 0.1)
			_pens(_w * 0.86, _dp * 0.3)
			return
		"table":
			for q in rng.randi_range(1, 3):
				var x := rng.randf_range(0.12, _w - 0.12)
				var z := rng.randf_range(0.12, _dp - 0.12)
				match rng.randi() % 3:
					0: _mug(x, z)
					1: _sheet(x, z, rng.randf_range(-1.5, 1.5))
					_:
						thing("paper_cup")
						turned(x, z, [Vector2(0.028, 0), Vector2(0.034, 0.10), Vector2(0.030, 0.10), Vector2(0.0, 0.03)], 10, PAPER)
						done()
			return
		"exec":
			thing("desk_blotter")
			print_top(mid - 0.28, mid + 0.28, z1 - 0.46, z1 - 0.06, 0.003, print_of(K.PAPERS)) if rng.randf() < 0.5 else flat(mid - 0.28, mid + 0.28, z1 - 0.46, z1 - 0.06, 0.003, Color(0.16, 0.24, 0.19, K.LEATHER / 255.0))
			done()
			spots.append([mid - 0.28, mid + 0.28])
			if _w > 1.1:
				_banker_lamp(mid - 0.45, 0.16)
				spots.append([mid - 0.58, mid - 0.30])
			_pens(mid + 0.10, 0.10)
			thing("name_plate")
			box(mid - 0.14, mid + 0.06, 0, 0.045, 0.05, 0.075, St.BRASS)
			done()
		_:
			var typed := old and rng.randf() < 0.35
			if typed:
				_typewriter(mid, z1 - 0.42)
				spots.append([mid - 0.22, mid + 0.22])
			elif old and rng.randf() < 0.7:
				_tube_screen(mid, 0.03)
				_keys(mid, z1 - 0.20)
				spots.append([mid - 0.24, mid + 0.24])
			elif rng.randf() < 0.22:
				_laptop(mid, z1 - 0.34)
				spots.append([mid - 0.19, mid + 0.30])
			else:
				var two := _w > 1.25 and rng.randf() < 0.35
				var sw := rng.randf_range(0.44, 0.56)
				if two:
					_monitor(mid - sw * 0.52, 0.05, sw, true, 0.12)
					_monitor(mid + sw * 0.52, 0.05, sw, true, -0.12)
				else:
					_monitor(mid, 0.05, sw, false)
				_keys(mid, z1 - 0.20)
				spots.append([mid - sw * (1.05 if two else 0.5), mid + sw * (1.05 if two else 0.62)])
	# The rest goes where there is room, from the edges in.
	var things := ["phone", "pens", "mug", "sheet", "books", "photo", "calculator", "pad", "stapler", "plant", "lamp", "files", "notes", "clips"]
	for _n in int(3 + _w * 3.0 * rng.randf()):
		var what: String = things.pop_at(rng.randi() % things.size())
		var need: float = {"phone": 0.22, "sheet": 0.26, "books": 0.20, "files": 0.27, "lamp": 0.20, "calculator": 0.16, "pad": 0.18, "photo": 0.18}.get(what, 0.10)
		for _try in 5:
			var x := rng.randf_range(need * 0.5, _w - need * 0.5)
			if spots.any(func(s): return x + need * 0.5 > float(s[0]) and x - need * 0.5 < float(s[1])):
				continue
			spots.append([x - need * 0.5, x + need * 0.5])
			var z := rng.randf_range(0.14, maxf(z1 - 0.18, 0.15))
			match what:
				"phone": _phone(x, z)
				"pens": _pens(x, minf(z, 0.2))
				"mug": _mug(x, z)
				"sheet": _sheet(x, maxf(z, 0.18), rng.randf_range(-0.4, 0.4))
				"books":
					var bound := "books" if rng.randf() < 0.5 else "binders"
					thing("few_" + bound)
					_goods(bound, x - 0.09, x + 0.09, 0.0, 0.3, 0.0, 0.26)
					done()
				"photo":
					thing("framed_photo")
					inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)) * Basis(Vector3.RIGHT, -0.25), Vector3(x, 0.004, 0.14)), func():
						box(-0.075, 0.075, 0, 0.19, -0.01, 0.0, _l.metal)
						print_front(-0.062, 0.062, 0.013, 0.177, 0.001, print_of(St.pick(rng, [K.FAMILY, K.FAMILY, K.DRAWING, K.LANDSCAPE]))))
					done()
				"calculator":
					thing("calculator")
					inside(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(x, 0.022, z - 0.05)), func():
						soft(-0.055, 0.055, -0.016, 0.004, 0, 0.16, 0.004, St.colour("grey_plastic"))
						print_top(-0.048, 0.048, 0.05, 0.155, 0.0046, Color(0.4, 0.4, 0.4, K.KEYBOARD / 255.0))
						flat(-0.048, 0.048, 0.01, 0.04, 0.0046, Color(0.52, 0.60, 0.46, K.PLASTIC / 255.0)))
					done()
				"pad": _pad(x, z)
				"stapler":
					thing("stapler")
					soft(x - 0.02, x + 0.02, 0, 0.05, z - 0.07, z + 0.07, 0.012, St.colour(St.pick(rng, ["black_plastic", "red_plastic", "grey_plastic"])))
					done()
				"plant":
					thing("small_plant")
					turned(x, 0.12, [Vector2(0.035, 0), Vector2(0.05, 0.08), Vector2(0.045, 0.08)], 10, St.colour(St.pick(rng, ["coral", "white", "charcoal"])))
					turned(x, 0.12, [Vector2(0.046, 0.074), Vector2(0, 0.074)], 8, Color(0.17, 0.12, 0.09, K.CARDBOARD / 255.0))
					IndoorPlants.grow(self, rng, St.pick(rng, ["succulent", "cactus", "aloe", "pothos"]), Vector3(x, 0.072, 0.12), 0.075, 0.12, true)
					done()
				"lamp": _arm_lamp(x, 0.10)
				"files":
					thing("file_folders")
					for q in rng.randi_range(2, 5):
						box(x - 0.13 + 0.004 * (q % 3), x + 0.12 + 0.004 * (q % 2), q * 0.012, q * 0.012 + 0.011, z - 0.10, z + 0.09, Color(0.84, 0.74, 0.52, K.PAINT / 255.0))
					done()
				"notes":
					var y: Color = St.pick(rng, [Color(0.96, 0.88, 0.40), Color(0.95, 0.62, 0.68), Color(0.60, 0.82, 0.90)])
					thing("sticky_notes")
					box(x - 0.038, x + 0.038, 0, 0.014, z - 0.038, z + 0.038, Color(y, K.PAINT / 255.0))
					done()
				"clips":
					thing("paper_clips")
					turned(x, z, [Vector2(0.03, 0), Vector2(0.036, 0.03), Vector2(0.03, 0.03), Vector2(0, 0.015)], 10, BLACK)
					done()
			break


func _monitor(x: float, z: float, w: float, slim: bool, turn := 0.0) -> void:
	thing("monitor")
	var h := w * 0.60
	inside(Transform3D(Basis(Vector3.UP, turn), Vector3(x, 0, z + 0.04)), func():
		soft(-0.11, 0.11, 0, 0.012, -0.04, 0.12, 0.004, BLACK)
		box(-0.022, 0.022, 0.01, 0.16, 0.0, 0.025, BLACK, SIDES)
		soft(-w * 0.5, w * 0.5, 0.11, 0.11 + h, 0.025, 0.055 if slim else 0.065, 0.005, BLACK)
		front(-w * 0.5 + 0.012, w * 0.5 - 0.012, 0.126, 0.11 + h - 0.012, 0.056 if slim else 0.066, SCREEN))
	done()


func _tube_screen(x: float, z: float) -> void:
	thing("old_computer")
	var c := St.colour("beige_plastic")
	inside(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), func():
		if rng.randf() < 0.6:
			soft(-0.20, 0.20, 0, 0.12, 0.0, 0.36, 0.008, c)          # the computer, lying under it
			box(0.02, 0.16, 0.06, 0.075, 0.36, 0.362, BLACK, FRONT)
			box(-0.16, -0.06, 0.03, 0.09, 0.36, 0.363, c.darkened(0.15), FRONT)
		else:
			turned(0, 0.18, [Vector2(0.11, 0.0), Vector2(0.09, 0.03), Vector2(0.05, 0.12)], 12, c)
		soft(-0.19, 0.19, 0.125, 0.45, 0.20, 0.38, 0.018, c)
		soft(-0.14, 0.14, 0.15, 0.40, 0.0, 0.21, 0.05, c.darkened(0.08))
		soft(-0.155, 0.155, 0.165, 0.415, 0.372, 0.388, 0.03, Color(0.10, 0.13, 0.12, K.ENAMEL / 255.0)))
	done()


func _keys(x: float, z: float) -> void:
	var c := St.colour(St.pick(rng, ["black_plastic", "black_plastic", "beige_plastic", "grey_plastic"]))
	thing("keyboard")
	inside(Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(x, 0.012, z)), func():
		soft(-0.22, 0.22, -0.010, 0.010, 0.0, 0.15, 0.004, c)
		print_top(-0.212, 0.212, 0.008, 0.142, 0.0106, Color(c.lightened(0.05), K.KEYBOARD / 255.0)))
	done()
	thing("mouse")
	soft(x + 0.27, x + 0.33, 0, 0.03, z + 0.02, z + 0.12, 0.014, c)
	done()


func _laptop(x: float, z: float) -> void:
	thing("laptop")
	var c := St.colour(St.pick(rng, ["silver_steel", "black_plastic", "grey_plastic"]))
	soft(x - 0.17, x + 0.17, 0, 0.018, z, z + 0.24, 0.004, c)
	print_top(x - 0.15, x + 0.15, z + 0.02, z + 0.13, 0.0186, Color(0.15, 0.15, 0.16, K.KEYBOARD / 255.0))
	inside(Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(x, 0.014, z + 0.006)), func():
		box(-0.17, 0.17, 0, 0.23, -0.010, 0.0, c)
		front(-0.16, 0.16, 0.012, 0.22, 0.0008, SCREEN))
	done()


func _typewriter(x: float, z: float) -> void:
	thing("typewriter")
	var c := St.colour(St.pick(rng, ["black_steel", "mist_steel", "beige_plastic", "blue_plastic", "red_plastic"]))
	inside(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), func():
		soft(-0.19, 0.19, 0.01, 0.10, 0.0, 0.34, 0.02, c)
		soft(-0.17, 0.17, 0.09, 0.16, 0.0, 0.16, 0.025, c)
		rod(Vector3(-0.22, 0.17, 0.05), Vector3(0.22, 0.17, 0.05), 0.02, BLACK, 8)
		inside(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.125, 0.18)), func(): print_top(-0.14, 0.14, 0.0, 0.15, 0.0, Color(0.55, 0.55, 0.52, K.KEYBOARD / 255.0)))
		inside(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 0.17, 0.045)), func(): front(-0.105, 0.105, 0.0, 0.15, 0.0, PAPER)))
	done()


func _phone(x: float, z: float) -> void:
	thing("desk_phone")
	var c := St.colour(St.pick(rng, ["black_plastic", "black_plastic", "beige_plastic", "red_plastic" if _l.get("style", "") == "disco" else "grey_plastic"]))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(x, 0.045, z - 0.09)), func():
		soft(-0.10, 0.10, -0.035, 0.0, 0, 0.19, 0.010, c)
		print_top(-0.02, 0.085, 0.06, 0.17, 0.0008, Color(c.lightened(0.25), K.KEYBOARD / 255.0))
		soft(-0.095, -0.045, 0.004, 0.04, -0.005, 0.195, 0.016, c.lightened(0.03)))
	done()


func _pens(x: float, z: float) -> void:
	thing("pen_cup")
	turned(x, z, [Vector2(0.036, 0), Vector2(0.038, 0.10), Vector2(0.032, 0.10), Vector2(0.03, 0.03)], 10, St.colour(St.pick(rng, ["black_plastic", "stainless", "white", "teal", "wicker"])))
	for q in 4:
		var a := TAU * q / 4.0 + 0.4
		rod(Vector3(x + cos(a) * 0.01, 0.02, z + sin(a) * 0.01), Vector3(x + cos(a) * 0.035, 0.155, z + sin(a) * 0.035), 0.004, St.colour(St.pick(rng, ["blue_plastic", "yellow_plastic", "red_plastic", "black_plastic"])), 5)
	done()


func _mug(x: float, z: float) -> void:
	thing("mug")
	var c := St.colour(St.pick(rng, ["white", "app_red", "navy", "teal", "mustard", "black"]))
	turned(x, z, [Vector2(0.036, 0), Vector2(0.040, 0.01), Vector2(0.040, 0.09), Vector2(0.035, 0.09), Vector2(0.034, 0.07), Vector2(0, 0.068)], 12, c)
	bar([Vector3(x + 0.038, 0.074, z), Vector3(x + 0.064, 0.062, z), Vector3(x + 0.062, 0.030, z), Vector3(x + 0.038, 0.020, z)], 0.005, c, 5)
	done()


func _sheet(x: float, z: float, turn: float) -> void:
	thing("papers")
	inside(Transform3D(Basis(Vector3.UP, turn), Vector3(x, 0, z)), func():
		var n := rng.randf_range(0.002, 0.03)
		_pile(-0.105, 0.105, 0, -0.14, 0.14, n)
		var s := shift
		shift = Vector2.ZERO
		# One page of the print with a page on it.
		quad(Vector3(-0.10, n + 0.0008, -0.135), Vector3(0.10, n + 0.0008, -0.135), Vector3(0.10, n + 0.0008, 0.135), Vector3(-0.10, n + 0.0008, 0.135), Vector3.UP, print_of(K.PAPERS),
			Vector2(0.18, 0.66), Vector2(0.52, 0.60), Vector2(0.50, 0.16), Vector2(0.16, 0.20))
		shift = s)
	done()


func _pad(x: float, z: float) -> void:
	thing("notepad")
	inside(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(x, 0, z)), func():
		box(-0.075, 0.075, 0, 0.012, -0.10, 0.10, Color(St.pick(rng, [Color(0.94, 0.88, 0.50), Color(0.20, 0.20, 0.22), Color(0.55, 0.16, 0.15), Color(0.92, 0.92, 0.90)]), K.PAINT / 255.0))
		rod(Vector3(-0.03, 0.017, -0.06), Vector3(0.05, 0.017, 0.05), 0.004, BLACK, 5))
	done()


func _banker_lamp(x: float, z: float) -> void:
	thing("banker_lamp")
	turned(x, z, [Vector2(0.085, 0), Vector2(0.085, 0.015), Vector2(0.03, 0.03), Vector2(0.012, 0.05), Vector2(0.010, 0.32)], 12, St.BRASS)
	var green := Color(0.08, 0.34, 0.20, K.ENAMEL / 255.0)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(x, 0.34, z + 0.02)), func():
		soft(-0.13, 0.13, 0, 0.055, -0.06, 0.07, 0.026, green))
	done()


func _arm_lamp(x: float, z: float) -> void:
	thing("desk_lamp")
	var c := St.colour(St.pick(rng, ["black_steel", "red_steel", "white_steel", "stainless", "teal_steel"]))
	turned(x, z, [Vector2(0.08, 0), Vector2(0.08, 0.02), Vector2(0.02, 0.03)], 12, c)
	bar([Vector3(x, 0.02, z), Vector3(x - 0.02, 0.24, z - 0.04), Vector3(x + 0.01, 0.40, z + 0.12)], 0.006, c, 5)
	turned(x + 0.01, z + 0.14, [Vector2(0.065, 0.33), Vector2(0.028, 0.41), Vector2(0.0, 0.42)], 12, c)
	done()


## Trays, sorters and little drawers that stand on a desk and hold something.
func _desktray() -> void:
	var c: Color = St.colour(St.pick(rng, ["black_steel", "stainless", "clear_plastic", "black_plastic", "honey_oak", "dark_walnut"]))
	match String(_d.type):
		"trays":
			var n: int = _opt("tiers", 3)
			for q in n:
				var y := _h * q / n
				box(0, _w, y, y + 0.006, 0, _dp, c, ALL)
				for x: float in [0.0, _w - 0.006]:
					box(x, x + 0.006, y, y + 0.045, 0, _dp, c)
				box(0, _w, y, y + 0.045, 0, 0.006, c)
				if rng.randf() < 0.8:
					_pile(0.015, _w - 0.02, y + 0.006, 0.015, _dp - 0.01, rng.randf_range(0.004, _h / n * 0.6))
			for p in _corners(0.008):
				box(p.x - 0.004, p.x + 0.004, 0, _h, p.y - 0.004, p.y + 0.004, c, SIDES)
		"sorter":
			box(0, _w, 0, 0.012, 0, _dp, c)
			var n := maxi(4, int(_w / 0.055))
			for q in n + 1:
				var x := lerpf(0.0, _w - 0.004, float(q) / n)
				box(x, x + 0.004, 0.012, _h * (0.72 + 0.28 * float(q % 2)), 0, _dp, c)
				if q < n and rng.randf() < 0.75:
					thing("file_folders")
					box(x + 0.012, x + 0.012 + _w / n * 0.5, 0.012, minf(_h + 0.05, 0.27), 0.01, _dp - 0.01, Color(St.pick(rng, [Color(0.84, 0.74, 0.52), Color(0.90, 0.90, 0.87), Color(0.40, 0.56, 0.46), Color(0.72, 0.36, 0.32)]), K.PAINT / 255.0))
					done()
		"magazine":
			var n := maxi(1, int(_w / 0.10))
			for q in n:
				var a := _w * q / n
				var b := _w * (q + 1) / n - 0.006
				var h := St.colour(St.pick(rng, ["black_plastic", "white_plastic", "grey_plastic", "blue_plastic", "burgundy_steel"]))
				box(a, b, 0, _h, 0, 0.004, h)
				box(a, b, 0, _h * 0.45, _dp - 0.004, _dp, h)
				for x: float in [a, b - 0.004]:
					quad(Vector3(x, 0, 0), Vector3(x, 0, _dp), Vector3(x, _h * 0.45, _dp), Vector3(x, _h, 0), Vector3.LEFT if x == a else Vector3.RIGHT, h, Vector2.ZERO, Vector2(_dp, 0), Vector2(_dp, 0.12), Vector2(0, 0.3))
				_goods("paperbacks", a + 0.006, b - 0.006, 0.004, _h * 0.9, 0.0, _dp * 0.9)
		"riser":
			# A shelf the screen stands on, with drawers in it.
			_carcass(0, _w, 0, _h - 0.012, 0, _dp - T, String(_opt("lay", "dd")))
			soft(-0.005, _w + 0.005, _h - 0.012, _h, 0, _dp, 0.004, _l.top)
			_monitor(_w * 0.5, 0.02, minf(0.50, _w), false)
			# (the monitor stands on it)
		"cashbox":
			var b := St.colour(St.pick(rng, ["grey_steel", "black_steel", "red_steel", "blue_steel"]))
			soft(0, _w, 0, _h, 0, _dp, 0.008, b)
			box(-0.001, _w + 0.001, _h * 0.68, _h * 0.70, -0.001, _dp + 0.001, b.darkened(0.4), SIDES)
			detail(true)
			turned_out(_w * 0.5, _h * 0.45, _dp, [Vector2(0.012, 0), Vector2(0.012, 0.004), Vector2(0, 0.005)], 10, St.CHROME)
			bar([Vector3(_w * 0.36, _h, _dp * 0.5), Vector3(_w * 0.38, _h + 0.025, _dp * 0.5), Vector3(_w * 0.62, _h + 0.025, _dp * 0.5), Vector3(_w * 0.64, _h, _dp * 0.5)], 0.005, St.CHROME, 5)
			detail(false)
		"cards":
			var b := St.colour(St.pick(rng, ["honey_oak", "black_plastic", "grey_steel", "dark_walnut"]))
			box(0, _w, 0, _h * 0.55, 0, _dp, b)
			for q in 9:
				var z := lerpf(0.02, _dp - 0.03, q / 8.0)
				box(0.008, _w - 0.008, _h * 0.4, _h * (0.86 + 0.14 * float(q % 3 == 0)), z, z + 0.008, Color(St.pick(rng, [Color(0.94, 0.92, 0.84), Color(0.90, 0.80, 0.56), Color(0.70, 0.82, 0.88)]), K.PAINT / 255.0))


## Briefcases, laptop and messenger bags left standing by a desk.
func _briefcase() -> void:
	var hide := Color(St.pick(rng, [Color(0.36, 0.21, 0.13), Color(0.13, 0.12, 0.12), Color(0.28, 0.12, 0.10), Color(0.50, 0.33, 0.20)]), K.LEATHER / 255.0)
	match String(_opt("type", "case")):
		"metal":
			hide = St.colour("silver_steel")
			soft(0, _w, 0, _h, 0, _dp, 0.012, hide)
			box(-0.002, _w + 0.002, 0, _h, _dp * 0.48, _dp * 0.52, BLACK, LEFT | RIGHT | TOP)
		"soft":
			hide = Color(St.pick(rng, [Color(0.15, 0.15, 0.17), Color(0.30, 0.32, 0.27), Color(0.24, 0.28, 0.38)]), K.CLOTH / 255.0)
			soft(0, _w, 0, _h, 0, _dp, 0.04, hide)
			soft(_w * 0.10, _w * 0.90, _h * 0.08, _h * 0.66, _dp - 0.02, _dp + 0.012, 0.02, hide.darkened(0.08))
		"back":
			hide = Color(St.pick(rng, [Color(0.20, 0.28, 0.42), Color(0.16, 0.16, 0.17), Color(0.44, 0.18, 0.16), Color(0.30, 0.36, 0.26)]), K.CLOTH / 255.0)
			soft(0, _w, 0, _h, 0, _dp * 0.75, 0.07, hide)
			soft(_w * 0.12, _w * 0.88, _h * 0.04, _h * 0.52, _dp * 0.6, _dp, 0.05, hide.lightened(0.05))
		_:
			soft(0, _w, 0, _h, 0, _dp, 0.012, hide)
			box(-0.002, _w + 0.002, 0, _h, _dp * 0.47, _dp * 0.53, St.BRASS, LEFT | RIGHT | TOP)
			for x: float in [_w * 0.2, _w * 0.8]:
				box(x - 0.025, x + 0.025, _h - 0.05, _h + 0.003, _dp * 0.3, _dp + 0.003, St.BRASS)
	detail(true)
	bar([Vector3(_w * 0.36, _h - 0.005, _dp * 0.5), Vector3(_w * 0.38, _h + 0.045, _dp * 0.5), Vector3(_w * 0.62, _h + 0.045, _dp * 0.5), Vector3(_w * 0.64, _h - 0.005, _dp * 0.5)], 0.010, hide.darkened(0.2), 6)
	detail(false)


# ------------------------------------------------------------------ carts, booths and the rest

func _office_cart() -> void:
	var c := St.colour(St.pick(rng, ["grey_steel", "black_steel", "beige_steel", "stainless"]))
	match String(_d.type):
		"mail":
			# A wire basket on wheels with files hanging in it.
			var y0 := _feet("caster", 0.10)
			for p in _corners(0.02):
				rod(Vector3(p.x, y0, p.y), Vector3(p.x, _h - 0.12, p.y), 0.012, c, 6)
			box(0, _w, y0 + 0.02, y0 + 0.05, 0, _dp, Color(c, K.MESH / 255.0))
			box(0, _w, _h * 0.52, _h - 0.12, 0, _dp, Color(c, K.MESH / 255.0), SIDES | BOTTOM)
			box(-0.006, _w + 0.006, _h - 0.14, _h - 0.12, -0.006, _dp + 0.006, c, SIDES)
			_goods("folders", 0.03, _w - 0.03, _h * 0.60, 0.27, _dp * 0.3, _dp * 0.9)
			_goods("archive", 0.05, minf(_w - 0.05, 0.40), y0 + 0.05, 0.3, 0.02, _dp)
			bar([Vector3(0, _h - 0.14, 0.02), Vector3(-0.08, _h, 0.02), Vector3(-0.08, _h, _dp - 0.02), Vector3(0, _h - 0.14, _dp - 0.02)], 0.012, c, 6)
		"cleaning":
			var p: Color = St.colour(St.pick(rng, ["grey_plastic", "black_plastic", "blue_plastic"]))
			var y0 := _feet("caster", 0.12)
			soft(0, _w, y0, y0 + 0.06, 0, _dp, 0.02, p)
			for x: float in [_w * 0.42, _w * 0.94]:
				box(x, x + 0.04, y0 + 0.05, _h - 0.05, 0.02, _dp - 0.02, p)
			for y: float in [_h * 0.42, _h * 0.68, _h - 0.07]:
				soft(_w * 0.42, _w * 0.98, y, y + 0.03, 0.01, _dp - 0.01, 0.01, p)
			_goods("pantry", _w * 0.47, _w * 0.92, _h * 0.42 + 0.03, 0.22, 0.05, _dp - 0.04)
			thing("towels")
			soft(_w * 0.50, _w * 0.90, _h * 0.68 + 0.03, _h * 0.68 + 0.15, 0.05, _dp - 0.05, 0.03, PAPER)
			done()
			soft(0.02, _w * 0.40, y0 + 0.10, _h - 0.05, 0.04, _dp - 0.04, 0.05, St.colour("yellow_plastic"))
			thing("broom")
			rod(Vector3(_w * 0.36, y0 + 0.05, -0.0), Vector3(_w * 0.30, _h + 0.35, 0.03), 0.012, St.colour("honey_oak"), 6)
			done()
		"mop":
			var p := St.colour("yellow_plastic")
			var y0 := _feet("caster", 0.07)
			turned(_w * 0.5, _dp * 0.5, [Vector2(0.0, y0), Vector2(0.8, y0), Vector2(1.0, _h * 0.72), Vector2(0.94, _h * 0.72), Vector2(0.7, y0 + 0.1), Vector2(0.0, y0 + 0.1)], 16, p, _w * 0.5, _dp * 0.42, 4.0)
			soft(_w * 0.1, _w * 0.9, _h * 0.62, _h, _dp * 0.02, _dp * 0.38, 0.02, p.darkened(0.06))
			thing("mop")
			rod(Vector3(_w * 0.5, y0 + 0.15, _dp * 0.55), Vector3(_w * 0.72, _h + 0.75, _dp * 0.30), 0.013, St.colour("honey_oak"), 6)
			turned(_w * 0.5, _dp * 0.56, [Vector2(0.09, _h * 0.45), Vector2(0.10, _h * 0.66), Vector2(0.03, _h * 0.86)], 10, Color(0.80, 0.78, 0.72, K.KNIT / 255.0))
			done()
		"av":
			# A television, or an overhead projector, on a tall cart.
			var y0 := _feet("caster", 0.09)
			for p in _corners(0.02):
				box(p.x - 0.014, p.x + 0.014, y0, _h, p.y - 0.014, p.y + 0.014, c, SIDES)
			for q in 3:
				var y := lerpf(y0 + 0.03, _h - 0.012, q / 2.0)
				box(0, _w, y, y + 0.012, 0, _dp, c)
			thing("video_recorder")
			soft(_w * 0.12, _w * 0.88, lerpf(y0, _h, 0.5) + 0.02, lerpf(y0, _h, 0.5) + 0.13, 0.05, _dp - 0.06, 0.008, BLACK)
			done()
			if _h > 1.0:
				thing("cart_tv")
				soft(_w * 0.04, _w * 0.96, _h, _h + 0.52, _dp * 0.30, _dp * 0.95, 0.02, BLACK)
				soft(_w * 0.14, _w * 0.86, _h + 0.04, _h + 0.44, 0.02, _dp * 0.34, 0.05, BLACK)
				soft(_w * 0.09, _w * 0.91, _h + 0.06, _h + 0.46, _dp * 0.94, _dp * 0.965, 0.03, Color(0.13, 0.16, 0.16, K.ENAMEL / 255.0))
				done()
			else:
				thing("overhead_projector")
				soft(_w * 0.18, _w * 0.82, _h, _h + 0.20, _dp * 0.2, _dp * 0.8, 0.012, St.colour("beige_plastic"))
				flat(_w * 0.24, _w * 0.76, _dp * 0.26, _dp * 0.74, _h + 0.2006, Color(0.86, 0.92, 0.94, K.ENAMEL / 255.0))
				bar([Vector3(_w * 0.20, _h + 0.18, _dp * 0.22), Vector3(_w * 0.20, _h + 0.58, _dp * 0.22), Vector3(_w * 0.5, _h + 0.60, _dp * 0.5)], 0.010, BLACK, 6)
				soft(_w * 0.5 - 0.06, _w * 0.5 + 0.06, _h + 0.55, _h + 0.66, _dp * 0.5 - 0.05, _dp * 0.5 + 0.06, 0.012, BLACK)
				done()
		_:
			# Books, on shelves that slope to the middle.
			var y0 := _feet("caster", 0.10)
			for x: float in [0.0, _w - 0.025]:
				box(x, x + 0.025, y0, _h, 0, _dp, c)
			for q in 3:
				var y := lerpf(y0 + 0.03, _h - 0.30, q / 2.0)
				box(0.025, _w - 0.025, y, y + 0.015, 0.02, _dp - 0.02, c)
				_goods(St.pick(rng, ["books", "binders", "books"]), 0.04, _w * rng.randf_range(0.6, 0.95), y + 0.015, 0.30, 0.0, _dp)


## A box to make calls in.
func _booth() -> void:
	var c: Color = St.pick(rng, [_l.body, _l.panel, St.colour("white_lam"), St.colour("charcoal")])
	var wall := 0.06
	box(0, wall, 0, _h, 0, _dp, c, ALL, true)
	box(_w - wall, _w, 0, _h, 0, _dp, c, ALL, true)
	box(wall, _w - wall, 0, _h, 0, wall, c, ALL, true)
	soft(-0.01, _w + 0.01, _h - 0.09, _h, -0.01, _dp + 0.01, 0.02, c)
	box(wall, _w - wall, 0, 0.07, wall, _dp, c.darkened(0.2))
	front(wall, _w - wall, 0.07, _h - 0.09, wall + 0.002, Color(_l.panel, K.PANEL_WEAVE / 255.0))
	soft(wall, _w - wall, 0.98, 1.01, wall, wall + 0.32, 0.006, _l.top)
	turned(_w * 0.5, _dp * 0.55, [Vector2(0.14, 0.07), Vector2(0.03, 0.10), Vector2(0.03, 0.62), Vector2(0.16, 0.64), Vector2(0.17, 0.69), Vector2(0, 0.70)], 14, _l.cloth)
	# A glass door: its frame.
	_ring(wall, _w - wall, 0.07, _h - 0.09, _dp - 0.01, 0.0, _dp - 0.05, BLACK)
	for x: float in [wall, _w - wall - 0.03]:
		box(x, x + 0.03, 0.07, _h - 0.09, _dp - 0.045, _dp - 0.012, BLACK, SIDES)
	box(_w - wall - 0.10, _w - wall - 0.08, 0.90, 1.30, _dp - 0.012, _dp + 0.03, St.NICKEL)


## Fans, heaters, dehumidifiers, stools to stand on: things that only stand about.
func _floorthing() -> void:
	match String(_d.type):
		"stool":
			var c := St.colour(St.pick(rng, ["grey_plastic", "beige_plastic", "red_plastic", "black_plastic"]))
			turned(_w * 0.5, _dp * 0.5, [Vector2(0.0, 0.01), Vector2(_w * 0.5, 0.01), Vector2(_w * 0.47, _h * 0.45), Vector2(_w * 0.42, _h * 0.47), Vector2(_w * 0.36, _h - 0.02), Vector2(_w * 0.33, _h), Vector2(0, _h)], 18, c)
		"fan":
			var m := St.colour(St.pick(rng, ["black_plastic", "white_plastic", "stainless"]))
			turned(_w * 0.5, _dp * 0.5, [Vector2(_w * 0.42, 0), Vector2(_w * 0.42, 0.02), Vector2(0.03, 0.05), Vector2(0.018, 0.08), Vector2(0.018, _h - _w * 0.5)], 14, m)
			turned_out(_w * 0.5, _h - _w * 0.5, _dp * 0.42, [Vector2(0.0, 0.0), Vector2(_w * 0.46, 0.02), Vector2(_w * 0.5, 0.07), Vector2(_w * 0.46, 0.12), Vector2(0.05, 0.14), Vector2(0, 0.14)], 20, Color(m, K.MESH / 255.0))
		"heater":
			var c := St.colour(St.pick(rng, ["white_steel", "beige_steel", "black_steel"]))
			for q in 7:
				var x := lerpf(0.03, _w - 0.03, q / 6.0)
				soft(x - 0.022, x + 0.022, 0.07, _h, 0.02, _dp - 0.02, 0.018, c)
			soft(_w - 0.02, _w + 0.05, 0.10, _h * 0.92, 0.03, _dp - 0.03, 0.012, c.darkened(0.15))
			box(0.02, 0.05, 0, 0.09, 0, _dp, BLACK)
			box(_w - 0.05, _w - 0.02, 0, 0.09, 0, _dp, BLACK)
		_:
			# A wet floor sign.
			var y := St.colour("yellow_plastic")
			for e: float in [-1.0, 1.0]:
				inside(Transform3D(Basis(Vector3.RIGHT, 0.22 * e), Vector3(0, 0, _dp * 0.5 + e * _dp * 0.46)), func():
					box(0, _w, 0, _h * 1.02, -0.006, 0.006, y)
					front(_w * 0.2, _w * 0.8, _h * 0.55, _h * 0.72, 0.007, BLACK))
