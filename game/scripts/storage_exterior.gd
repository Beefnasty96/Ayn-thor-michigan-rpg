class_name StorageExterior
extends HotelExterior
## The outside of the self storage places on a tile (SelfStorage): the name on halls and offices, a number over every roll-up door,
## the letter of each row, lamps, the roof over where people load, the keypad at the gate, and the sign by the road with whatever
## the owner found funny that month. A U-Howl has a wolf that howls at the moon and orange doors high up in its walls that lead
## nowhere. The signs and trailers of the shops that only rent out trucks are made here too. Safe on worker threads, but for the
## padlocks at the end.

const POST := Color(0.50, 0.52, 0.53, K.STEEL / 255.0)
const BLACK_ := Color(0.12, 0.12, 0.13, K.STEEL / 255.0)
const WHITE_ := Color(0.93, 0.92, 0.89, K.PAINT / 255.0)
const LAMP_ON := Color(1.0, 0.95, 0.80, K.AM_LAMP / 255.0)
const TYRE := Color(0.13, 0.13, 0.14, K.PEBBLED / 255.0)
const HOWL := Color(0.86, 0.36, 0.06)
const FENCE_HIGH := 1.95
const GALV := Color(0.62, 0.65, 0.66)
## On the board under the name. Two lines each.
const BOARDS := [["FIRST MONTH $1", "THE REST: YOUR SOUL"], ["CLIMATE CONTROLLED", "BY MICHIGAN"], ["WE KNOW ABOUT", "UNIT 113"], ["NO LIVING IN UNITS", "THIS MEANS YOU GARY"], ["YOUR EX LEFT", "A FORWARDING ADDRESS"],
	["AUCTION SATURDAY", "BRING A SHOVEL"], ["IF IT TICKS", "WE DON'T STORE IT"], ["NOW WITH", "FEWER RATS"], ["U-STORE IT", "U-FORGET IT"], ["SPACE FOR EVERYTHING", "BUT YOUR FEELINGS"], ["ASK ABOUT OUR", "SMELL WAIVER"],
	["10X10 FROM $49", "10X10 BY 10: MATH"], ["24 HOUR ACCESS", "FROM 9 TO 5"], ["YOU HAVE", "TOO MUCH STUFF"], ["GUARD DOG ON DUTY", "HE IS VERY OLD"], ["PAY RENT", "OR WE KEEP THE BOAT"]]
const HOWLS := [["RENT A TRUCK", "HOWL ALL THE WAY"], ["FULL MOON SPECIAL", "$19.95 PLUS FLEAS"], ["RETURN IT FULL", "OR ELSE"], ["TRUCKS TRAILERS", "TERRIBLE BRAKES"], ["LAST LOAD FREE", "IT IS ALWAYS THE LAST"]]
const DOORS := [["NO COPS", "WITHOUT A WARRANT"], ["BELL IS BROKEN", "SO IS JIM"], ["OPEN 9 TO 5", "MOSTLY"], ["NO REFUNDS", "NO BODIES"], ["PULL HARDER", ""], ["BACK IN 10 MIN", "SINCE 2019"]]
## A wolf that howls, in a box of 1 by 1.
const WOLF := [0.90, 1.0, 0.80, 0.84, 0.68, 0.74, 0.72, 0.52, 0.69, 0.28, 0.77, 0.0, 0.59, 0.0, 0.57, 0.26, 0.46, 0.22, 0.52, 0.0, 0.16, 0.0, 0.10, 0.10, -0.10, 0.02, -0.06, 0.12, 0.08, 0.26, 0.20, 0.48, 0.36, 0.68, 0.44, 0.80, 0.38, 0.97, 0.53, 0.90, 0.64, 0.91]

static var _lock_mesh: ArrayMesh
static var _steel: StandardMaterial3D

var wolves := PackedVector2Array()     ## where they sit
var _sto: Dictionary                 ## the building being drawn


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	var k := Vector2i(t.i, t.j)
	var sites: Array = t.get("sto", [])
	var dealers := SelfStorage.dealers_on(k)
	if t.get("open_water", false) or sites.is_empty() and dealers.is_empty():
		return {}
	var near := StorageExterior.new()
	var tall := StorageExterior.new()
	for o: StorageExterior in [near, tall]:
		o._land = t
		o._occ = occ
	for s: Dictionary in sites:
		for o: StorageExterior in [near, tall]:
			o._colors_of(s)
		for q in (s.bis as Array).size():
			var bi: int = s.bis[q]
			var b: Dictionary = t.vec.buildings[bi]
			tall._all_names(s, b, bi)
			if not plans[bi].is_empty():
				near._doors_of(s, b, bi, plans[bi])
			near._trims(s, b, bi, q)
		tall._sign_of(s)
		near._gates_of(s)
		if int(s.brand) == SelfStorage.U_HOWL:
			near._wolf_at(s)
	for d: Array in dealers:
		tall._dealer(d)
	near.at = Transform3D.IDENTITY
	var solid_ := near.solid
	solid_.append_array(tall.solid)
	near.labels.append_array(tall.labels)
	if near.main.v.is_empty() and tall.main.v.is_empty():
		return {}
	var idx: PackedInt32Array = near.main.idx.duplicate()
	for q: int in tall.main.idx:
		idx.append(q + near.main.v.size())
	var out := {"near": near.main.mesh(), "fine": near.fine.mesh(), "tall": tall.main.mesh(), "labels": near.labels, "wolves": near.wolves, "tris": [near.main.v + tall.main.v, idx], "walls": solid_}
	if not solid_.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid_)
		out["shape"] = shape
	return out


func _colors_of(s: Dictionary) -> void:
	var b: Array = SelfStorage.BRANDS[s.brand]
	_main = b[2]
	_other = b[3]
	_ink = b[4]
	_paint_ = _main
	rng.seed = s.seed


## [middle of the wall, its way out, its length] of a side of a building.
static func _side_(sto: Dictionary, side_: int) -> Array:
	var ex: Vector2 = sto.ex
	var ey: Vector2 = sto.ey
	var o: Vector2 = sto.o
	match side_:
		0:
			return [o + ex * sto.long * 0.5, -ey, sto.long]
		1:
			return [o + ex * sto.long + ey * sto.wide * 0.5, ex, sto.wide]
		2:
			return [o + ex * sto.long * 0.5 + ey * sto.wide, ey, sto.long]
	return [o + ey * sto.wide * 0.5, -ex, sto.wide]


## Draw on that side: its middle at the floor. Returns [x of a place along the side (see SelfStorage), half its length].
func _on(sto: Dictionary, side_: int, y := 0.0) -> float:
	var f := _side_(sto, side_)
	_face(f[0], float(sto.z) + y, f[1])
	_floor = sto.z
	return float(f[2]) * 0.5


## x in the drawing frame of a place `mid` along a side. (Sides 0 and 3 are seen from the other way round.)
static func _spot(sto: Dictionary, side_: int, mid: float) -> float:
	var half: float = float(sto.long if side_ in [0, 2] else sto.wide) * 0.5
	var f := _side_(sto, side_)
	var p: Vector2 = sto.o + (sto.ex * mid if side_ in [0, 2] else sto.ey * mid)
	var from: Vector2 = sto.o + (sto.ex * half if side_ in [0, 2] else sto.ey * half)
	return (p - from).dot(Vector2(f[1].y, -f[1].x))


func _free(sto: Dictionary, bi: int, side_: int, y: float) -> bool:
	var f := _side_(sto, side_)
	return InteriorBuilder.neighbour_top(_occ, f[0] + f[1] * 0.5, bi) < float(sto.z) + y


# ------------------------------------------------------------------ flat things

func _cut_out(pts: PackedVector2Array, z: float, col: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(pts)
	var i := _b.v.size()
	for p in pts:
		_vert(Vector3(p.x, p.y, z), Vector3.BACK, col, p)
	for q in range(0, tri.size(), 3):
		var a := pts[tri[q]]
		var turn := (pts[tri[q + 1]] - a).cross(pts[tri[q + 2]] - a) > 0.0
		_b.idx.append_array([i + tri[q], i + tri[q + (2 if turn else 1)], i + tri[q + (1 if turn else 2)]])


func _round(x: float, y: float, r: float, z: float, col: Color, sides := 20) -> void:
	var pts := PackedVector2Array()
	for q in sides:
		pts.append(Vector2(x, y) + Vector2.from_angle(TAU * q / sides) * r)
	_cut_out(pts, z, col)


## Numbers and letters as geometry (SchoolMaker.GLYPHS), for what there are hundreds of: from y up to y + h, their middle at x.
func _print(text: String, x: float, y: float, h: float, z: float, col: Color, most := INF) -> void:
	for l: PackedVector2Array in strokes(text, h, most):
		front_quad(Vector2(x, y), l, z, col)


func front_quad(o: Vector2, l: PackedVector2Array, z: float, col: Color) -> void:
	quad(Vector3(o.x + l[0].x, o.y + l[0].y, z), Vector3(o.x + l[1].x, o.y + l[1].y, z), Vector3(o.x + l[2].x, o.y + l[2].y, z), Vector3(o.x + l[3].x, o.y + l[3].y, z), Vector3.BACK, col, l[0], l[1], l[2], l[3])


## The strokes of a word h high, each as four corners. Its middle is at 0.
static func strokes(text: String, h: float, most := INF) -> Array:
	const WIDE := 0.62
	const GAP := 0.28
	var out := []
	var long := (text.length() * (WIDE + GAP) - GAP) * h
	var f := minf(1.0, most / maxf(long, 0.01))
	var x := -long * f * 0.5
	var half := h * 0.085
	for c in text:
		for line: Array in SchoolMaker.GLYPHS.get(c, []):
			for q in range(0, line.size() - 2, 2):
				var a := Vector2(x + line[q] * WIDE * h * f, line[q + 1] * h)
				var b := Vector2(x + line[q + 2] * WIDE * h * f, line[q + 3] * h)
				var e := (b - a).normalized() * half
				var n := Vector2(-e.y, e.x)
				out.append(PackedVector2Array([a - e - n, b + e - n, b + e + n, a - e + n]))
		x += (WIDE + GAP) * h * f
	return out


# ------------------------------------------------------------------ names on walls

func _all_names(s: Dictionary, b: Dictionary, bi: int) -> void:
	var sto: Dictionary = b.sto
	var kind: int = sto.kind
	var high: float = sto.high
	var howl: bool = int(s.brand) == SelfStorage.U_HOWL
	if kind == SelfStorage.ROW:
		return
	if kind >= SelfStorage.HALL:
		_bands_of(sto, bi, minf(0.9, high * 0.13) if howl or kind == SelfStorage.STORE else 0.42)
	for side_: int in ([3] if kind == SelfStorage.ROW_OFFICE else [3, 0, 2, 1]):
		if not _free(sto, bi, side_, high * 0.5):
			continue
		var f := _side_(sto, side_)
		var wide: float = f[2]
		if wide < 5.0:
			continue
		if side_ != 3 and (wide < 14.0 or high < 4.6):
			continue
		# Between the doors and the eaves.
		var low := 2.75
		if side_ != 3:
			for u: Dictionary in sto.units:
				if not u["in"] and u.ways.any(func(w): return w[0] == side_):
					low = maxf(low, float(u.ways[0][3]) + 0.62)
		var top := high - (0.12 if kind == SelfStorage.ROW_OFFICE else 0.62)
		if kind == SelfStorage.ROW_OFFICE or top - low < 0.55:
			# On a board that stands up over the roof's edge.
			low = high - 0.36
			top = low + minf(1.35, wide * 0.16)
		var room := minf(top - low, 3.4)
		var half := minf(wide * 0.5 - 0.5, room * 5.2)
		_on(sto, side_, (low + top) * 0.5)
		_name_board(s, half, room * 0.5, howl and kind != SelfStorage.ROW_OFFICE and room > 1.2)
		if howl and high > 5.6 and kind != SelfStorage.ROW_OFFICE:
			_nowhere(sto, side_, half + 0.6, low, top)


## The name, on a board or in letters straight on the wall; a U-Howl has the moon and the wolf before it.
func _name_board(s: Dictionary, half: float, high: float, moon: bool) -> void:
	var name := SelfStorage.name_of(s.brand)
	var tag: String = SelfStorage.BRANDS[s.brand][1]
	box(-half, half, -high, high, 0.02, 0.16, _of(_main if moon or int(s.brand) != SelfStorage.U_HOWL else HOWL, K.STEEL))
	box(-half - 0.05, half + 0.05, high, high + 0.07, 0.0, 0.20, _of(_other, K.PAINT), ALL & ~BACK)
	box(-half - 0.05, half + 0.05, -high - 0.07, -high, 0.0, 0.20, _of(_other, K.PAINT), ALL & ~BACK)
	var x0 := -half + 0.15
	if moon:
		var r := high * 0.86
		_moon(-half + r + 0.2, 0.0, r, 0.17)
		x0 += r * 2.0 + 0.3
	var w := half - 0.15 - x0
	var ink := _ink if _ink.get_luminance() > 0.4 or _main.get_luminance() > 0.45 else Color(0.95, 0.94, 0.9)
	var x := (x0 + half - 0.15) * 0.5
	if high > 0.45:
		_fit(name, x, high * 0.22, 0.18, w, high * 1.25, ink, 700.0)
		_fit(tag, x, -high * 0.68, 0.18, w, high * 0.42, _other if absf(_other.get_luminance() - _main.get_luminance()) > 0.25 else ink, 220.0)
	else:
		_fit(name, x, 0.0, 0.18, w, high * 1.6, ink, 500.0)


## The full moon with a wolf before it.
func _moon(x: float, y: float, r: float, z: float) -> void:
	_round(x, y, r, z, Color(0.96, 0.93, 0.80, K.PAINT / 255.0), 22)
	for o: Array in [[-0.4, 0.45, 0.13], [0.52, -0.1, 0.10], [-0.55, -0.12, 0.08], [0.1, 0.68, 0.07]]:
		_round(x + r * o[0], y + r * o[1], r * o[2], z + 0.006, Color(0.84, 0.80, 0.66, K.PAINT / 255.0), 9)
	_wolf(x - r * 0.52, y - r * 0.92, r * 1.42, z + 0.014, BLACK_)


func _wolf(x: float, y: float, size: float, z: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for q in range(0, WOLF.size(), 2):
		pts.append(Vector2(x + WOLF[q] * size, y + WOLF[q + 1] * size))
	_cut_out(pts, z, col)


## Orange doors behind glass, high up, as if there were more units there. There are not.
func _nowhere(sto: Dictionary, side_: int, name_half: float, low: float, top: float) -> void:
	var half := _on(sto, side_, 0.0)
	var h := minf(2.5, top - low + 0.4)
	var y0 := (low + top) * 0.5 - h * 0.5
	var n := int((half - name_half - 0.4) / 3.6)
	for s: float in [-1.0, 1.0]:
		for k in mini(n, 6):
			var x := s * (name_half + 1.9 + 3.6 * k)
			box(x - 1.55, x + 1.55, y0, y0 + h, 0.0, 0.05, WHITE_, ALL & ~BACK)
			box(x - 1.38, x + 1.38, y0 + 0.14, y0 + h - 0.14, 0.05, 0.075, _of(HOWL, K.RIBBED), FRONT)
			box(x - 0.16, x + 0.16, y0 + 0.24, y0 + 0.30, 0.075, 0.11, BLACK_, ALL & ~BACK)


## A band in the owner's colors under the edge of the roof, all round.
func _bands_of(sto: Dictionary, bi: int, thick: float) -> void:
	for side_ in 4:
		if not _free(sto, bi, side_, float(sto.high) - 0.8):
			continue
		var half := _on(sto, side_, sto.high)
		box(-half - 0.06, half + 0.06, -thick, 0.10, 0.0, 0.07, _of(_main, K.STEEL), ALL & ~BACK)
		box(-half - 0.06, half + 0.06, -thick - 0.12, -thick, 0.0, 0.05, _of(_other, K.PAINT), ALL & ~(BACK | TOP))


# ------------------------------------------------------------------ doors

func _doors_of(s: Dictionary, b: Dictionary, bi: int, plan: Dictionary) -> void:
	var sto: Dictionary = b.sto
	var plate := _other if _other.get_luminance() > 0.55 else Color(0.93, 0.92, 0.88)
	for side_ in 4:
		_on(sto, side_)
		for u: Dictionary in sto.units:
			if u["in"]:
				continue
			for w: Array in u.ways:
				if int(w[0]) != side_:
					continue
				# Its number.
				var x := _spot(sto, side_, w[1])
				var y: float = minf(float(w[3]) + 0.25, float(sto.high) - 0.13)
				detail(true)
				box(x - 0.27, x + 0.27, y - 0.10, y + 0.10, 0.0, 0.018, _of(plate, K.PAINT), ALL & ~BACK)
				_print(str(u.n), x, y - 0.065, 0.13, 0.022, Color(0.10, 0.10, 0.12, K.PAINT / 255.0), 0.46)
				# Guards of steel at the corners, yellow once.
				if int(u.seed) % 3 == 0:
					for e: float in [-1.0, 1.0]:
						box(x + e * (float(w[2]) * 0.5 + 0.12) - 0.05, x + e * (float(w[2]) * 0.5 + 0.12) + 0.05, 0.0, 0.9, 0.0, 0.05, Color(0.82, 0.66, 0.14, K.CHIPPED / 255.0), ALL & ~BACK)
				detail(false)
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.has("unit"):
			continue
		var out: Vector2 = -(d["in"] as Vector2)
		_floor = plan.floor
		_face(d.c, plan.floor, out)
		match String(d.get("use", "")):
			"main":
				_front_door(s, sto)
			"load":
				_load_door(s, sto, d)
			"exit":
				detail(true)
				box(-0.10, 0.10, 2.34, 2.50, 0.0, 0.12, BLACK_, ALL & ~BACK)
				box(-0.08, 0.08, 2.30, 2.34, 0.01, 0.10, LAMP_ON, ALL & ~BACK)
				detail(false)
	if int(sto.kind) == SelfStorage.STORE:
		_carts(sto, bi)


## The awning over the office door and what is stuck to the wall beside it.
func _front_door(s: Dictionary, sto: Dictionary) -> void:
	var w := 1.5 if int(sto.kind) != SelfStorage.STORE else 2.6
	var c := _of(_main, K.CLOTH)
	# A sloping awning.
	_plain(Vector3(-w, 2.44, 1.10), Vector3(w, 2.44, 1.10), Vector3(w, 2.80, 0.02), Vector3(-w, 2.80, 0.02), Vector3(0, 0.95, 0.32), c)
	_plain(Vector3(-w, 2.43, 1.10), Vector3(w, 2.43, 1.10), Vector3(w, 2.79, 0.02), Vector3(-w, 2.79, 0.02), Vector3(0, -0.95, -0.32), c.darkened(0.3))
	box(-w, w, 2.22, 2.44, 1.08, 1.11, _of(_other, K.CLOTH), ALL)
	_letters("OFFICE", 0.0, 2.33, 1.125, 0.15, Color(0.10, 0.10, 0.12) if _other.get_luminance() > 0.4 else Color(0.95, 0.94, 0.9), 1.6, 90.0)
	for e: float in [-1.0, 1.0]:
		_plain(Vector3(e * w, 2.22, 1.10), Vector3(e * w, 2.80, 0.02), Vector3(e * w, 2.44, 0.02), Vector3(e * w, 2.22, 1.0), Vector3(e, 0, 0), c)
	var side_ := 1.0 if int(s.seed) % 2 else -1.0
	var note: Array = DOORS[int(s.seed) / 3 % DOORS.size()]
	detail(true)
	var x := side_ * 0.88
	box(x - 0.24, x + 0.24, 1.36, 1.72, 0.0, 0.012, WHITE_, ALL & ~BACK)
	detail(false)
	_letters(note[0], x, 1.61, 0.016, 0.055, Color(0.70, 0.10, 0.10), 0.44, 14.0)
	if note[1] != "":
		_letters(note[1], x, 1.47, 0.016, 0.055, Color(0.12, 0.12, 0.14), 0.44, 14.0)


## Where people load: a flat roof on two posts if there is room, a lamp, posts nobody hits twice.
func _load_door(_s: Dictionary, sto: Dictionary, d: Dictionary) -> void:
	var half: float = float(d.w) * 0.5 + 0.7
	var top := float(d.h) + 0.35
	if float(sto.high) > top + 0.4:
		box(-half, half, top, top + 0.22, 0.0, 2.4, WHITE_, ALL & ~BACK)
		box(-half - 0.02, half + 0.02, top - 0.03, top + 0.26, 2.4, 2.45, _of(_main, K.STEEL), ALL)
		bump(-half, half, top, top + 0.24, 0.0, 2.44)
		for e: float in [-1.0, 1.0]:
			rod(Vector3(e * (half - 0.1), top + 0.1, 2.3), Vector3(e * (half - 0.1), top + 1.2, 0.0) if float(sto.high) > top + 1.4 else Vector3(e * (half - 0.1), top + 0.12, 0.02), 0.03, BLACK_, 5)
	for e: float in [-1.0, 1.0]:
		var x := e * (float(d.w) * 0.5 + 0.35)
		rod(Vector3(x, -0.6, 0.45), Vector3(x, 1.0, 0.45), 0.085, Color(0.86, 0.70, 0.12, K.CHIPPED / 255.0), 8)
		bump(x - 0.08, x + 0.08, 0.0, 1.0, 0.37, 0.53)
	_letters("LOADING", 0.0, top + 0.10 if float(sto.high) > top + 0.4 else top - 0.08, 2.47 if float(sto.high) > top + 0.4 else 0.03, 0.17, Color(0.95, 0.94, 0.9) if _main.get_luminance() < 0.6 else Color(0.1, 0.1, 0.12), 2.2, 120.0)


## Moving carts that nobody brought back in.
func _carts(sto: Dictionary, _bi: int) -> void:
	var half := _on(sto, 3)
	for k in 3:
		var x := half - 1.6 - k * 0.9
		var z := 1.2 + rng.randf() * 0.4
		if absf(x) < 3.0:
			break
		var y := _under({}, x, z)
		box(x - 0.34, x + 0.34, y + 0.18, y + 0.23, z - 0.55, z + 0.55, _of(HOWL, K.STEEL), ALL)
		for e: float in [-1.0, 1.0]:
			bar([Vector3(x + e * 0.32, y + 0.2, z - 0.53), Vector3(x + e * 0.32, y + 1.05, z - 0.53)], 0.018, POST, 5)
			for w: float in [-0.42, 0.42]:
				box(x + e * 0.27 - 0.025, x + e * 0.27 + 0.025, y, y + 0.17, z + w - 0.08, z + w + 0.08, TYRE, ALL)
		rod(Vector3(x - 0.32, y + 1.05, z - 0.53), Vector3(x + 0.32, y + 1.05, z - 0.53), 0.018, POST, 5)
		bump(x - 0.34, x + 0.34, y, y + 0.3, z - 0.55, z + 0.55)


## The edge of the roof, lamps, and on the ends of a row its letter.
func _trims(_s: Dictionary, b: Dictionary, bi: int, q: int) -> void:
	var sto: Dictionary = b.sto
	var row: bool = int(sto.kind) <= SelfStorage.ROW_OFFICE
	for side_ in 4:
		if not _free(sto, bi, side_, 2.0):
			continue
		var half := _on(sto, side_, sto.high)
		if row:
			if side_ in [0, 2]:
				box(-half - 0.03, half + 0.03, -0.05, 0.05, 0.0, 0.14, _of(_main.darkened(0.1), K.STEEL), ALL & ~BACK)
			for e: float in [-1.0, 1.0]:
				box(e * half - 0.07, e * half + 0.07, -float(sto.high), -0.04, 0.0, 0.03, _of(_main.darkened(0.1), K.STEEL), ALL & ~BACK)
			if side_ in [1, 3] and half > 1.6 and not (side_ == 3 and int(sto.kind) == SelfStorage.ROW_OFFICE):
				var y := -float(sto.high) + minf(float(sto.high) - 0.75, 2.5)
				box(-0.42, 0.42, y - 0.40, y + 0.40, 0.0, 0.03, _of(_main, K.PAINT), ALL & ~BACK)
				_print(char(65 + q % 26), 0.0, y - 0.25, 0.5, 0.036, _of(_ink if absf(_ink.get_luminance() - _main.get_luminance()) > 0.25 else Color(0.95, 0.94, 0.9), K.PAINT))
		# Lamps, one for every 14 m or so.
		var n := maxi(1, roundi(half * 2.0 / 14.0))
		var y1 := -0.28 if row else -float(sto.high) + minf(float(sto.high) - 0.9, 4.6)
		detail(true)
		for k in n:
			var x := lerpf(-half, half, (k + 0.5) / n) + (0.0 if side_ in [0, 2] else 1.0)
			if row and side_ in [0, 2]:
				x = _between_doors(sto, side_, x)
			if absf(x) > half - 0.2:
				x = 0.0
			box(x - 0.14, x + 0.14, y1 - 0.02, y1 + 0.16, 0.0, 0.17, BLACK_, ALL & ~BACK)
			box(x - 0.12, x + 0.12, y1 - 0.04, y1 - 0.02, 0.03, 0.16, LAMP_ON, ALL & ~BACK)
		detail(false)


## The place between two doors that is nearest to x, so that a lamp hides no number.
func _between_doors(sto: Dictionary, side_: int, x: float) -> float:
	var best := x
	var far := INF
	for u: Dictionary in sto.units:
		for w: Array in u.ways:
			if int(w[0]) == side_:
				for e: float in [-0.5, 0.5]:
					var p := _spot(sto, side_, float(w[1])) + e * (u.r as Rect2).size.x
					if absf(p - x) < far and absf(p) < float(sto.long) * 0.5 - 0.3:
						far = absf(p - x)
						best = p
	return best


# ------------------------------------------------------------------ in the yard

## A keypad on a post for whoever sits in a car, at each gate.
func _gates_of(s: Dictionary) -> void:
	for g: Array in gates_on(_land, s):
		var a: Vector2 = g[0]
		var b: Vector2 = g[1]
		var wide := a.distance_to(b)
		if wide < 2.5:
			continue
		var e := (b - a) / wide
		var out := Vector2(-e.y, e.x)
		# (Outside is where the buildings are not.)
		if out.dot((a + b) * 0.5 - g[2]) < 0.0:
			out = -out
		var right := Vector2(out.y, -out.x)
		var mid := (a + b) * 0.5
		var x := -wide * 0.5 - 0.55
		var p := mid + right * x + out * 1.8
		if not Rect2(1, 1, SelfStorage.TILE - 2, SelfStorage.TILE - 2).has_point(p) or InteriorBuilder._inside_other(_occ, p, -1) or _on_road(_land, p, 0.2):
			continue
		_face(p, _low(_land, p, 0.2), out)
		bar([Vector3(0, -0.5, 0), Vector3(0, 0.95, 0), Vector3(0.12, 1.12, 0.0), Vector3(0.30, 1.14, 0.0)], 0.035, BLACK_, 6)
		box(0.26, 0.40, 1.0, 1.32, -0.13, 0.13, _of(_main, K.STEEL), ALL)
		detail(true)
		for r in 4:
			for c in 3:
				box(0.40, 0.408, 1.04 + r * 0.05, 1.075 + r * 0.05, -0.08 + c * 0.055, -0.045 + c * 0.055, WHITE_, RIGHT | TOP)
		detail(false)
		bump(-0.05, 0.4, 0.0, 1.32, -0.13, 0.13)
		# And what is written there for everyone.
		box(-0.50, 0.18, 1.45, 1.95, 0.03, 0.05, WHITE_, ALL)
		rod(Vector3(-0.16, -0.4, 0.0), Vector3(-0.16, 1.95, 0.0), 0.025, POST, 6)
		_letters("GATE CODE", -0.16, 1.83, 0.056, 0.09, Color(0.70, 0.10, 0.10), 0.60, 26.0)
		_letters("IS 1234", -0.16, 1.70, 0.056, 0.09, Color(0.70, 0.10, 0.10), 0.60, 26.0)
		_letters("PLEASE DON'T TELL", -0.16, 1.55, 0.056, 0.05, Color(0.12, 0.12, 0.14), 0.60, 18.0)


## The gates of a place on this tile: [one post, the other, middle of the place].
static func gates_on(t: Dictionary, s: Dictionary) -> Array:
	var out := []
	var line: Dictionary = SelfStorage._sites[s.n]
	var mid := Vector2.ZERO
	for b: Array in line.b:
		mid += Vector2(b[0], b[1]) / line.b.size()
	for g: Array in line.g:
		var a := SelfStorage._local(t, line, g[0], g[1])
		var b := SelfStorage._local(t, line, g[2], g[3])
		if Rect2(0, 0, SelfStorage.TILE, SelfStorage.TILE).has_point((a + b) * 0.5):
			out.append([a, b, SelfStorage._local(t, line, mid.x, mid.y)])
	return out


## The fence round each place, with its gates: some stand open. Called before FenceKit builds them.
static func enclose(t: Dictionary, yards: Dictionary) -> void:
	var tile := PackedVector2Array([Vector2.ZERO, Vector2(SelfStorage.TILE, 0), Vector2(SelfStorage.TILE, SelfStorage.TILE), Vector2(0, SelfStorage.TILE)])
	for s: Dictionary in t.get("sto", []):
		var line: Dictionary = SelfStorage._sites[s.n]
		var lines := []
		for f: Array in line.f:
			var pts := PackedVector2Array()
			for q in range(0, f.size() - 1, 2):
				pts.append(SelfStorage._local(t, line, f[q], f[q + 1]))
			lines.append(pts)
		if lines.is_empty():
			continue
		JusticeGrounds._no_doubles(yards, lines)        # the map may have them too
		for pts: PackedVector2Array in lines:
			for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(pts, tile):
				if piece.size() > 1:
					yards.runs.append({"kind": FenceKit.CHAIN, "high": FENCE_HIGH, "tint": GALV, "pts": piece})
		var n := 0
		for g: Array in gates_on(t, s):
			var a: Vector2 = g[0]
			var b: Vector2 = g[1]
			var e := (b - a).normalized()
			var leaves := [[a + e * 0.04, a.lerp(b, 0.5) - e * 0.03, 1], [b - e * 0.04, a.lerp(b, 0.5) + e * 0.03, -1]] if a.distance_to(b) > 2.0 else [[a + e * 0.04, b - e * 0.04, 1]]
			for k in leaves.size():
				yards.gates.append({"kind": FenceKit.CHAIN, "high": FENCE_HIGH - 0.12, "tint": GALV, "a": leaves[k][0], "b": leaves[k][1], "side": leaves[k][2], "id": hash([s.seed, n, k, "gate"])})
			n += 1


## Where one of the wolves sits: on a block of concrete beside the front door, its nose to the sky.
func _wolf_at(s: Dictionary) -> void:
	for bi: int in s.bis:
		var sto: Dictionary = _land.vec.buildings[bi].sto
		if not (sto.office as Rect2).has_area():
			continue
		_on(sto, 3)
		var f := _side_(sto, 3)
		var right := Vector2(f[1].y, -f[1].x)
		for x: float in [-3.4, 3.4, -5.5, 5.5]:
			var mid: float = _spot(sto, 3, sto.office.get_center().y) + x
			var p: Vector2 = f[0] + right * mid + f[1] * 2.6
			if absf(mid) > float(sto.wide) * 0.5 - 0.6 or InteriorBuilder._inside_other(_occ, p, -1) or _on_road(_land, p, 1.0) or not Rect2(2, 2, 996, 996).has_point(p):
				continue
			_face(p, _low(_land, p, 0.8), f[1])
			_big_wolf()
			wolves.append(p)
			return


func _big_wolf() -> void:
	var fur := Color(0.42, 0.43, 0.46, K.CORDUROY / 255.0)
	var pale := Color(0.72, 0.71, 0.68, K.CORDUROY / 255.0)
	var vest := _of(HOWL, K.PAINT)
	box(-0.85, 0.85, -0.6, 0.55, -0.75, 0.75, CONCRETE, ALL & ~BOTTOM)
	bump(-0.85, 0.85, -0.4, 0.55, -0.75, 0.75)
	bump(-0.42, 0.42, 0.55, 2.6, -0.5, 0.45)
	# Haunches, body, chest, front legs.
	soft(-0.46, 0.46, 0.55, 1.12, -0.58, 0.16, 0.18, fur)
	inside(Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, 0.75, -0.26)), func(): soft(-0.34, 0.34, 0.0, 1.35, -0.24, 0.30, 0.16, vest))
	inside(Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, 0.80, 0.02)), func(): soft(-0.24, 0.24, 0.0, 1.1, 0.0, 0.20, 0.10, pale))
	for e: float in [-1.0, 1.0]:
		soft(e * 0.22 - 0.10, e * 0.22 + 0.10, 0.55, 1.45, 0.16, 0.38, 0.07, fur)
		soft(e * 0.22 - 0.12, e * 0.22 + 0.12, 0.55, 0.67, 0.18, 0.56, 0.05, fur)
		soft(e * 0.38 - 0.14, e * 0.38 + 0.14, 0.55, 0.70, -0.20, 0.42, 0.06, fur)
	# The head, thrown back.
	inside(Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(0, 2.18, 0.14)), func():
		soft(-0.28, 0.28, -0.22, 0.26, -0.18, 0.30, 0.12, fur)
		soft(-0.13, 0.13, -0.16, 0.06, 0.26, 0.72, 0.06, pale)
		soft(-0.10, 0.10, -0.30, -0.20, 0.20, 0.60, 0.04, pale)
		soft(-0.06, 0.06, -0.02, 0.09, 0.68, 0.77, 0.03, BLACK_)
		for e: float in [-1.0, 1.0]:
			box(e * 0.16 - 0.07, e * 0.16 + 0.07, 0.22, 0.48, -0.10, -0.02, fur, ALL)
			box(e * 0.13 - 0.035, e * 0.13 + 0.035, 0.08, 0.13, 0.295, 0.31, BLACK_, ALL))
	# And the tail.
	bar([Vector3(0.2, 0.66, -0.55), Vector3(0.52, 0.62, -0.50), Vector3(0.66, 0.66, -0.10), Vector3(0.62, 0.70, 0.12)], 0.10, fur, 6)
	_letters("HOWDY", 0.0, 0.28, 0.76, 0.26, Color(0.80, 0.32, 0.06), 1.5, 60.0)


# ------------------------------------------------------------------ by the road

func _sign_of(s: Dictionary) -> void:
	if (s.sign as Dictionary).is_empty():
		return
	var p: Vector2 = s.sign.at
	if not Rect2(2, 2, SelfStorage.TILE - 4, SelfStorage.TILE - 4).has_point(p) or InteriorBuilder._inside_other(_occ, p, -1):
		return
	_face(p, _low(_land, p, 1.2), s.sign.dir)
	var howl: bool = int(s.brand) == SelfStorage.U_HOWL
	if howl:
		_howl_sign(bool(s.sign.tall), HOWLS[int(s.seed) % HOWLS.size()])
		return
	var tall_: bool = s.sign.tall
	var w := 2.1 if tall_ else 1.75
	var foot := 4.2 if tall_ else 1.0
	var body := _of(_main, K.STEEL)
	var second := _of(_other, K.STEEL)
	var style := int(s.seed) / 5 % 3
	if tall_:
		for x: float in ([-1.2, 1.2] if style != 1 else [0.0]):
			rod(Vector3(x, -0.6, 0), Vector3(x, foot + 0.4 if style != 1 else foot - 0.1, 0), 0.13 if style != 1 else 0.2, POST, 8)
			bump(x - 0.14, x + 0.14, 0.0, foot, -0.14, 0.14)
	else:
		box(-w - 0.15, w + 0.15, -0.5, foot - 0.1, -0.35, 0.35, Color(0.62, 0.56, 0.48, K.GRANITE / 255.0) if style else CONCRETE, ALL & ~BOTTOM)
		bump(-w - 0.15, w + 0.15, -0.4, foot - 0.1, -0.35, 0.35)
	box(-w, w, foot + 0.95, foot + 2.55, -0.2, 0.2, body, ALL)
	box(-w - 0.06, w + 0.06, foot + 2.55, foot + 2.65, -0.25, 0.25, second, ALL)
	# The board that can say anything.
	box(-w, w, foot - 0.1, foot + 0.9, -0.15, 0.15, Color(0.94, 0.93, 0.88, K.PLASTIC / 255.0), ALL)
	box(-w - 0.05, w + 0.05, foot + 0.88, foot + 0.97, -0.22, 0.22, second, ALL)
	bump(-w, w, foot - 0.1, foot + 2.65, -0.2, 0.2)
	if style == 2:
		# A little roll-up door on top, half open.
		box(-0.7, 0.7, foot + 2.65, foot + 3.75, -0.12, 0.12, second, ALL)
		box(-0.55, 0.55, foot + 2.70, foot + 3.62, -0.125, 0.125, BLACK_, ALL)
		box(-0.55, 0.55, foot + 3.10, foot + 3.62, -0.135, 0.135, _of(_main, K.RIBBED), ALL)
	var say: Array = BOARDS[int(s.seed) % BOARDS.size()]
	var name := SelfStorage.name_of(s.brand)
	var ink := _ink if absf(_ink.get_luminance() - _main.get_luminance()) > 0.22 else (Color(0.95, 0.94, 0.9) if _main.get_luminance() < 0.5 else Color(0.1, 0.1, 0.12))
	for turn in 2:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		_fit(name, 0.0, foot + 1.88, 0.215, w * 2.0 - 0.3, 1.12, ink, 400.0)
		_fit(SelfStorage.BRANDS[s.brand][1], 0.0, foot + 1.15, 0.215, w * 2.0 - 0.4, 0.30, ink, 120.0)
		for k in 2:
			_letters(say[k], 0.0, foot + 0.63 - 0.42 * k, 0.16, 0.24, Color(0.10, 0.10, 0.12), w * 2.0 - 0.3, 150.0)
		at = keep


func _howl_sign(tall_: bool, say: Array) -> void:
	var foot := 4.6 if tall_ else 0.9
	for x: float in [-1.25, 1.25]:
		rod(Vector3(x, -0.6, 0), Vector3(x, foot + 0.5, 0), 0.12, POST, 8)
		bump(x - 0.13, x + 0.13, 0.0, foot, -0.13, 0.13)
	box(-2.2, 2.2, foot + 0.9, foot + 2.5, -0.2, 0.2, _of(HOWL, K.STEEL), ALL)
	box(-1.9, 1.9, foot, foot + 0.85, -0.14, 0.14, Color(0.94, 0.93, 0.88, K.PLASTIC / 255.0), ALL)
	box(-2.26, 2.26, foot + 2.5, foot + 2.58, -0.24, 0.24, WHITE_, ALL)
	bump(-2.2, 2.2, foot, foot + 2.58, -0.2, 0.2)
	rod(Vector3(1.35, foot + 2.5, 0), Vector3(1.35, foot + 3.0, 0), 0.07, POST, 6)
	for turn in 2:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		_moon(1.35 if turn == 0 else -1.35, foot + 3.35, 0.82, 0.05)
		_letters("U-HOWL", 0.0, foot + 1.85, 0.215, 0.80, Color(0.97, 0.96, 0.93), 4.1, 600.0)
		_letters("MOVING & HOWLING", 0.0, foot + 1.17, 0.215, 0.26, Color(0.10, 0.10, 0.11), 4.0, 200.0)
		for k in 2:
			_letters(say[k], 0.0, foot + 0.61 - 0.37 * k, 0.15, 0.21, Color(0.10, 0.10, 0.12), 3.5, 150.0)
		at = keep


# ------------------------------------------------------------------ shops that rent out trucks

## A sign on one pole at a shop that does it on the side, and a trailer or two that came back.
func _dealer(d: Array) -> void:
	var p := McFatface._local(_land, d[0], d[1])
	if not Rect2(2, 2, SelfStorage.TILE - 4, SelfStorage.TILE - 4).has_point(p) or InteriorBuilder._inside_other(_occ, p, -1):
		return
	rng.seed = hash([d[0], d[1]])
	var out := SelfStorage._way(d[2])
	_face(p, _low(_land, p, 0.6), out)
	rod(Vector3(0, -0.6, 0), Vector3(0, 2.4, 0), 0.07, POST, 7)
	bump(-0.07, 0.07, 0.0, 2.4, -0.07, 0.07)
	box(-0.95, 0.95, 2.3, 3.3, -0.07, 0.07, _of(HOWL, K.STEEL), ALL)
	bump(-0.95, 0.95, 2.3, 3.3, -0.07, 0.07)
	for turn in 2:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		_letters("U-HOWL", 0.0, 2.95, 0.08, 0.36, Color(0.97, 0.96, 0.93), 1.8, 260.0)
		_letters(["TRUCKS & TRAILERS", "NEIGHBORHOOD HOWLER", "RENT ME. FEED ME."][rng.randi() % 3], 0.0, 2.50, 0.08, 0.14, Color(0.10, 0.10, 0.11), 1.8, 80.0)
		at = keep
	var right := Vector2(out.y, -out.x)
	var many := 1 + rng.randi() % 2
	for f: Array in [[-2.4, -2.0], [2.4, -2.0], [-4.9, -2.0], [4.9, -2.0], [-2.4, 2.0]]:
		if many == 0:
			break
		var c: Vector2 = p + right * f[0] + out * f[1]
		var bad := false
		for o: Vector2 in [Vector2.ZERO, right * 0.9 + out * 2.0, right * 0.9 - out * 2.0, -right * 0.9 + out * 2.0, -right * 0.9 - out * 2.0]:
			bad = bad or InteriorBuilder._inside_other(_occ, c + o, -1) or _on_road(_land, c + o, 0.3) or not Rect2(1, 1, 998, 998).has_point(c + o)
		var y := _low(_land, c, 0.9)
		if bad or absf(y - _low(_land, p, 0.6)) > 0.7:
			continue
		_face(c, y, out)
		_trailer(rng.randi() % 2 == 0)
		many -= 1


## A trailer, its tongue to the front: closed, or open with sides of steel mesh.
func _trailer(closed: bool) -> void:
	var w := 0.78
	var c := _of(HOWL, K.STEEL)
	for e: float in [-1.0, 1.0]:
		inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(e * (w + 0.10), 0.31, -0.25)), func(): turned(0, 0, [Vector2(0.0, -0.09), Vector2(0.31, -0.09), Vector2(0.31, 0.09), Vector2(0.0, 0.09)], 12, TYRE))
		box(e * (w + 0.10) - 0.12, e * (w + 0.10) + 0.12, 0.66, 0.70, -0.66, 0.16, WHITE_, ALL)
		bar([Vector3(e * w * 0.8, 0.42, 1.25), Vector3(0, 0.42, 2.15)], 0.04, BLACK_, 5)
	box(-w, w, 0.42, 0.50, -1.4, 1.3, BLACK_, ALL)
	if closed:
		soft(-w, w, 0.50, 1.95, -1.4, 1.3, 0.06, c)
		box(-w + 0.08, w - 0.08, 0.6, 1.85, -1.42, -1.39, WHITE_, ALL)
		rod(Vector3(0, 0.62, -1.44), Vector3(0, 1.83, -1.44), 0.02, POST, 5)
		bump(-w, w, 0.0, 1.95, -1.4, 1.3)
		for turn: float in [-1.0, 1.0]:
			var keep := at
			at = at * Transform3D(Basis(Vector3.UP, PI * 0.5 * turn), Vector3(turn * w, 0, 0))
			_letters("U-HOWL", 0.0, 1.45, 0.02, 0.36, Color(0.97, 0.96, 0.93), 2.3, 160.0)
			_letters(["SMELLS LIKE WET DOG", "$14.95 A DAY PLUS REGRET"][int(shift.x * 7.0) % 2], 0.0, 1.05, 0.02, 0.13, Color(0.10, 0.10, 0.11), 2.3, 50.0)
			at = keep
	else:
		for e: float in [-1.0, 1.0]:
			box(e * w - 0.02, e * w + 0.02, 0.5, 1.05, -1.4, 1.3, c, ALL)
		box(-w, w, 0.5, 1.05, 1.27, 1.31, c, ALL)
		box(-w, w, 0.5, 1.25, -1.42, -1.38, _of(POST, K.MESH), ALL)
		bump(-w, w, 0.0, 1.05, -1.4, 1.3)
	rod(Vector3(0, 0.05, 1.9), Vector3(0, 0.55, 1.9), 0.03, POST, 6)
	rod(Vector3(0, 0.42, 2.10), Vector3(0, 0.42, 2.32), 0.05, POST, 6)


# ------------------------------------------------------------------ padlocks (main thread)

## Hangs a padlock on every unit that has one. it: the interior of WorldStreamer; sealed: whether door n still has it.
static func hang_padlocks(it: Dictionary, doors: Array, sealed: Callable) -> void:
	var list := []
	for n in doors.size():
		if doors[n].has("padlock") and sealed.call(n):
			list.append(n)
	it["padlocks"] = {}
	if list.is_empty():
		return
	if _lock_mesh == null:
		_make_lock()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _lock_mesh
	mm.instance_count = list.size()
	var at_ := {}
	for k in list.size():
		var d: Dictionary = doors[list[k]]
		mm.set_instance_transform(k, lock_place(d))
		at_[list[k]] = k
	var mi := MultiMeshInstance3D.new()
	mi.name = "Padlocks"
	mi.multimesh = mm
	mi.material_override = _steel
	mi.visibility_range_end = 45.0 if list.size() < 60 else 90.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.node.add_child(mi)
	it.padlocks = {"mm": mm, "at": at_}


## Where the padlock of a door hangs: on the side people come from, at its right edge.
static func lock_place(d: Dictionary) -> Transform3D:
	var out: Vector2 = -(d["in"] as Vector2)
	var right := Vector2(out.y, -out.x)
	var p: Vector2 = d.c + right * (InteriorBuilder.door_w(d) * 0.5 - 0.10) + out * 0.05
	return Transform3D(Basis(Vector3(right.x, 0, right.y), Vector3.UP, Vector3(out.x, 0, out.y)), Vector3(p.x, float(d.floor) + 0.92, p.y))


## It is off.
static func drop_padlock(it: Dictionary, n: int) -> void:
	var locks: Dictionary = it.get("padlocks", {})
	if locks.is_empty() or not (locks["at"] as Dictionary).has(n):
		return
	(locks.mm as MultiMesh).set_instance_transform(locks["at"][n], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	locks["at"].erase(n)


static func _make_lock() -> void:
	var m := FurnitureKit.new()
	var steel := Color(0.70, 0.71, 0.72)
	var brass := Color(0.80, 0.62, 0.24)
	m.box(-0.12, 0.11, -0.022, 0.022, -0.02, 0.012, steel)           # the bolt through the door's edge
	m.box(0.02, 0.05, -0.05, 0.05, -0.02, 0.022, steel)
	m.box(-0.045, -0.015, -0.03, 0.03, 0.0, 0.03, steel)
	m.bar([Vector3(-0.055, -0.07, 0.03), Vector3(-0.055, -0.01, 0.03), Vector3(-0.03, 0.02, 0.03), Vector3(-0.005, -0.01, 0.03), Vector3(-0.005, -0.07, 0.03)], 0.006, Color(0.82, 0.83, 0.84), 5)
	m.soft(-0.07, 0.01, -0.145, -0.065, 0.012, 0.048, 0.008, brass)
	_lock_mesh = m.main.mesh()
	_steel = StandardMaterial3D.new()
	_steel.vertex_color_use_as_albedo = true
	_steel.vertex_color_is_srgb = true
	_steel.metallic = 0.3
	_steel.roughness = 0.5
