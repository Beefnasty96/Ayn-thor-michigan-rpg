class_name ApartmentExterior
extends HospitalExterior
## The outside of the apartment buildings on a tile (Apartments): balconies one can walk out on, fire escapes, awnings, what tenants put
## in their windows and on their balconies, dumpsters, and the sign with the name of the complex. A shabby one has rust and plywood, a
## normal one white railings and grills, a fancy one glass, planters and a lit name. Drawn like HospitalExterior. Safe on
## worker threads.

const RAIL := 1.06
const RUSTED := Color(0.42, 0.26, 0.18, K.RUSTY / 255.0)
const BLACK_IRON := Color(0.16, 0.16, 0.17, K.PAINT / 255.0)
const WHITE_RAIL := Color(0.90, 0.90, 0.87, K.PAINT / 255.0)
const LUMBER := Color(0.56, 0.42, 0.28, K.PLANKS / 255.0)
const PALE_GLASS := Color(0.60, 0.72, 0.74, K.PLASTIC / 255.0)
const PLYWOOD := Color(0.66, 0.52, 0.34, K.CHIPBOARD / 255.0)
const OLD_CONCRETE := Color(0.52, 0.50, 0.47, K.TERRAZZO / 255.0)
const LEAF := Color(0.26, 0.42, 0.20, K.CLOTH / 255.0)
const RAILS := [[RUSTED, BLACK_IRON], [WHITE_RAIL, LUMBER, BLACK_IRON], [BLACK_IRON]]
const AWNINGS := [Color(0.34, 0.16, 0.14), Color(0.18, 0.28, 0.22), Color(0.20, 0.24, 0.34), Color(0.40, 0.34, 0.22)]
const CELL := 125.0                 ## how big the squares are that are drawn as one
const SEEN := 420.0                 ## from their middles
const FINE_SEEN := 130.0
const SEATS := [Color(0.88, 0.88, 0.85), Color(0.24, 0.40, 0.30), Color(0.52, 0.20, 0.18), Color(0.26, 0.34, 0.48)]

var _apt: Dictionary
var _look_: Dictionary
var _plan: Dictionary
var _bi := -1


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	if t.get("open_water", false):
		return {}
	var o := ApartmentExterior.new()
	o._land = t
	o._occ = occ
	# How far away something is counts from its middle: so what stands close together is one mesh each.
	var by := {}
	for bi in plans.size():
		var plan: Dictionary = plans[bi]
		if plan.has("apt") and plan.has("facade") and plan.apt.own and plan.get("kind", "") == "apartment":
			var k := Vector2i((plan.c as Vector2) / CELL)
			by[k] = by.get(k, []) + [bi]
	if by.is_empty():
		return {}
	var parts := []                    # [mesh, seen from, throws shadows]
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for k: Vector2i in by:
		o.main = Buf.new()
		o.fine = Buf.new()
		o._b = o.main
		for bi: int in by[k]:
			o._building(bi, plans[bi])
		o.at = Transform3D.IDENTITY
		if not o.main.idx.is_empty():
			parts.append([o.main.mesh(), SEEN, true])
			for i in o.main.idx:
				idx.append(i + v.size())
			v.append_array(o.main.v)
		if not o.fine.idx.is_empty():
			parts.append([o.fine.mesh(), FINE_SEEN, false])
	if parts.is_empty():
		return {}
	var out := {"near": null, "fine": null, "tall": null, "parts": parts, "labels": o.labels, "tris": [v, idx], "walls": o.solid}
	if not o.solid.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(o.solid)
		FenceKit.cut_up(shape, o.solid)
		out["shape"] = shape
	return out


func _building(bi: int, plan: Dictionary) -> void:
	_bi = bi
	_plan = plan
	_apt = plan.apt
	_look_ = plan.facade
	_floor = _look_.floor
	rng.seed = hash([_apt.seed, plan.c])
	var ring := InteriorBuilder._ring(_land.vec.buildings[bi])
	var turn := 1.0 if InteriorBuilder._signed_area(ring) > 0.0 else -1.0
	var walls := []                     # [from, along, out, length]
	for q in ring.size():
		var e := ring[(q + 1) % ring.size()] - ring[q]
		var seg := e.length()
		e = e / maxf(seg, 0.001)
		walls.append([ring[q], e, Vector2(e.y, -e.x) * turn, seg])
	var taken := {}                     # wall -> [[from, to] of balconies]
	for l: Dictionary in plan.get("terraces", []):
		_terraces(l, walls[int(l.q)])
		taken[int(l.q)] = taken.get(int(l.q), []) + [[l.x - l.wide * 0.5, l.x + l.wide * 0.5]]
	if _apt.level == Apartments.SHABBY and taken.is_empty() and int(_look_.floors) in [3, 4, 5, 6]:
		_fire_escape(walls)
	_windows(walls, taken)
	_way_in()
	if _apt.level < Apartments.FANCY and int(_look_.floors) > 1:
		_dumpster(walls)
	if int(_apt.no) == 0:
		_sign()


# ------------------------------------------------------------------ balconies

func _terraces(l: Dictionary, w: Array) -> void:
	var level: int = _apt.level
	var deep: float = Apartments.TERRACE_DEEP[level]
	var half: float = float(l.wide) * 0.5
	var storey: float = _look_.storey
	var kind := int(_apt.seed) / 7
	var rail: Color = RAILS[level][kind % RAILS[level].size()]
	var solid_wall: bool = level == Apartments.NORMAL and kind / 3 % 5 == 0 or level == Apartments.SHABBY and kind / 3 % 4 == 0
	var wood := rail == LUMBER
	var slab: Color = [OLD_CONCRETE if kind % 2 else RUSTED, LUMBER if wood else CONCRETE, CONCRETE][level]
	var c: Vector2 = w[0] + w[1] * float(l.x)
	var low := _ground(c + w[2] * deep) - _floor - 0.1
	var top := int(l.k) + int(l.n) - 1
	for k in range(int(l.k), top + 1):
		_face(c, _floor + k * storey, w[2])
		box(-half, half, -0.20, -0.02, 0.0, deep, slab, ALL & ~BACK)
		bump(-half, half, -0.20, -0.02, 0.0, deep)
		for side: Array in [[-half, half, deep - 0.05, deep], [-half, -half + 0.05, 0.0, deep], [half - 0.05, half, 0.0, deep]]:
			bump(side[0], side[1], 0.0, RAIL, side[2], side[3])
		if solid_wall:
			var c2 := Color(_look_.finish.wall as Color, K.PAINT / 255.0).darkened(0.12) if level == Apartments.NORMAL else OLD_CONCRETE.lightened(0.05)
			c2.a = K.PAINT / 255.0
			box(-half, half, -0.02, RAIL, deep - 0.08, deep, c2, FRONT | BACK | TOP)
			box(-half, -half + 0.08, -0.02, RAIL, 0.0, deep - 0.08, c2, LEFT | RIGHT | TOP)
			box(half - 0.08, half, -0.02, RAIL, 0.0, deep - 0.08, c2, LEFT | RIGHT | TOP)
		elif level == Apartments.FANCY and kind % 3 < 2:
			_glass_rail(half, deep, rail)
		else:
			_bars(half, deep, rail, level == Apartments.FANCY)
		if rng.randf() < [0.75, 0.6, 0.6][level]:
			_belongings(half, deep, level)
	# What holds them up: posts to the ground, or a shaft of steel.
	if wood or level == Apartments.NORMAL and kind % 4 == 1 and top <= 3:
		_face(c, _floor, w[2])
		for x: float in [-half + 0.07, half - 0.07]:
			box(x - 0.07, x + 0.07, low, top * storey + RAIL, deep - 0.16, deep - 0.02, LUMBER if wood else WHITE_RAIL, SIDES)
			bump(x - 0.07, x + 0.07, low, storey, deep - 0.16, deep - 0.02)
	elif level == Apartments.SHABBY:
		for k in range(int(l.k), top + 1):
			_face(c, _floor + k * storey, w[2])
			for x: float in [-half + 0.1, half - 0.1]:
				rod(Vector3(x, -0.75, 0.0), Vector3(x, -0.18, deep * 0.8), 0.03, RUSTED, 4)


## A railing of thin bars round a balcony. level_bars: they lie.
func _bars(half: float, deep: float, col: Color, level_bars: bool) -> void:
	var thick := 0.045
	box(-half, half, RAIL - 0.06, RAIL, deep - thick, deep, col)
	for x: float in [-half, half - thick]:
		box(x, x + thick, RAIL - 0.06, RAIL, 0.0, deep - thick, col, LEFT | RIGHT | TOP | BOTTOM)
		box(x, x + thick, 0.0, RAIL - 0.06, deep - thick, deep, col, SIDES)
	if level_bars:
		for y: float in [0.16, 0.36, 0.56, 0.76]:
			box(-half, half, y, y + 0.02, deep - 0.03, deep - 0.01, col, FRONT | BACK)
			for x: float in [-half + 0.01, half - 0.01]:
				box(x, x, y, y + 0.02, 0.0, deep, col, LEFT | RIGHT)
		return
	box(-half, half, 0.08, 0.13, deep - thick, deep, col, FRONT | BACK | TOP)
	for x: float in [-half + 0.02, half - 0.02]:
		box(x, x, 0.08, 0.13, 0.0, deep, col, LEFT | RIGHT)
	detail(true)
	var n := int(half * 2.0 / 0.17)
	for q in range(1, n):
		var x := -half + half * 2.0 * q / n
		box(x - 0.012, x + 0.012, 0.13, RAIL - 0.06, deep - 0.03, deep - 0.02, col, FRONT | BACK)
	n = int(deep / 0.17)
	for q in range(1, n):
		var z := deep * q / n
		for x: float in [-half + 0.02, half - 0.02]:
			box(x, x, 0.13, RAIL - 0.06, z - 0.012, z + 0.012, col, LEFT | RIGHT)
	detail(false)


func _glass_rail(half: float, deep: float, col: Color) -> void:
	box(-half + 0.03, half - 0.03, 0.05, RAIL - 0.06, deep - 0.04, deep - 0.02, PALE_GLASS, FRONT | BACK)
	for x: float in [-half + 0.03, half - 0.03]:
		box(x, x, 0.05, RAIL - 0.06, 0.04, deep - 0.04, PALE_GLASS, LEFT | RIGHT)
	box(-half, half, RAIL - 0.06, RAIL, deep - 0.06, deep, col)
	for x: float in [-half, half - 0.06]:
		box(x, x + 0.06, RAIL - 0.06, RAIL, 0.0, deep - 0.06, col, LEFT | RIGHT | TOP | BOTTOM)
	for x: float in [-half, -0.03, half - 0.06]:
		box(x, x + 0.06, 0.0, RAIL - 0.06, deep - 0.06, deep, col, SIDES)


## What people keep out there. It stands at the ends, off the way out of the door, and close to the railing.
func _belongings(half: float, deep: float, level: int) -> void:
	detail(true)
	var left := rng.randf() < 0.5
	var x := (-half + 0.45) if left else (half - 0.45)
	match [rng.randi() % 6, rng.randi() % 5, rng.randi() % 4][level]:
		0:
			_porch_chair(x, deep - 0.45, SEATS[rng.randi() % SEATS.size()], level)
			if rng.randf() < 0.5:
				_porch_chair(-x * 0.55, deep - 0.45, SEATS[rng.randi() % SEATS.size()], level)
		1:
			for k in 2 + rng.randi() % 3:
				_pot(x + (0.34 * k if left else -0.34 * k), deep - 0.25, rng.randf_range(0.3, 0.7))
		2:
			if level == Apartments.SHABBY:
				# Boxes and a bag of trash.
				box(x - 0.25, x + 0.25, 0.0, 0.40, deep - 0.62, deep - 0.12, Color(0.62, 0.48, 0.32, K.CARDBOARD / 255.0), ALL & ~BOTTOM)
				turned(-x * 0.7, deep - 0.4, [Vector2(0.24, 0.0), Vector2(0.28, 0.2), Vector2(0.05, 0.5)], 7, Color(0.10, 0.10, 0.11, K.PLASTIC / 255.0))
			else:
				_grill(x, deep - 0.38)
		3:
			if level == Apartments.SHABBY:
				_dish(x, RAIL, deep - 0.02)
			elif level == Apartments.FANCY:
				# A table with a chair at each side.
				turned(0.0, deep - 0.5, [Vector2(0.20, 0.0), Vector2(0.03, 0.04), Vector2(0.03, 0.70), Vector2(0.32, 0.71), Vector2(0.32, 0.74), Vector2(0.0, 0.74)], 10, BLACK_IRON)
				_porch_chair(-0.72, deep - 0.5, SEATS[0], level)
				_porch_chair(0.72, deep - 0.5, SEATS[0], level)
			else:
				_parked_bike(x, deep)
		4:
			if level == Apartments.SHABBY:
				_parked_bike(x, deep)
			else:
				_dish(x, RAIL, deep - 0.02)
		_:
			# A blanket hung out to dry.
			var c: Color = [Color(0.56, 0.24, 0.24), Color(0.30, 0.38, 0.56), Color(0.66, 0.58, 0.36)][rng.randi() % 3]
			box(x - 0.4, x + 0.4, 0.25, RAIL + 0.015, deep - 0.055, deep + 0.012, Color(c, K.PLAID / 255.0), FRONT | BACK | TOP)
	detail(false)


func _porch_chair(x: float, z: float, c: Color, level: int) -> void:
	var col := Color(c, (K.PLASTIC if level < 2 else K.WICKER) / 255.0)
	box(x - 0.24, x + 0.24, 0.36, 0.42, z - 0.24, z + 0.22, col)
	box(x - 0.24, x + 0.24, 0.42, 0.84, z + 0.16, z + 0.22, col, ALL & ~BOTTOM)
	for u: float in [-0.21, 0.21]:
		for v: float in [-0.21, 0.18]:
			box(x + u - 0.02, x + u + 0.02, 0.0, 0.36, z + v - 0.02, z + v + 0.02, col, SIDES)


func _pot(x: float, z: float, high: float) -> void:
	turned(x, z, [Vector2(0.09, 0.0), Vector2(0.14, 0.24), Vector2(0.0, 0.24)], 7, Color(0.62, 0.36, 0.24, K.PAINT / 255.0))
	turned(x, z, [Vector2(0.05, 0.22), Vector2(0.18, 0.22 + high * 0.45), Vector2(0.02, 0.22 + high)], 6, LEAF)


func _grill(x: float, z: float) -> void:
	var c := Color(0.12, 0.12, 0.13, K.ENAMEL / 255.0)
	for u: float in [-0.18, 0.18]:
		rod(Vector3(x + u, 0.0, z), Vector3(x + u * 0.6, 0.6, z), 0.015, GREY_METAL, 4)
	turned(x, z, [Vector2(0.08, 0.52), Vector2(0.26, 0.70), Vector2(0.27, 0.76), Vector2(0.18, 0.94), Vector2(0.0, 0.98)], 9, c)


func _dish(x: float, y: float, z: float) -> void:
	rod(Vector3(x, y - 0.1, z), Vector3(x, y + 0.28, z), 0.018, GREY_METAL, 4)
	inside(Transform3D(Basis(Vector3.RIGHT, 1.0) * Basis(Vector3.BACK, 0.4), Vector3(x, y + 0.34, z + 0.05)), func():
		turned(0.0, 0.0, [Vector2(0.04, 0.0), Vector2(0.24, 0.05), Vector2(0.27, 0.11), Vector2(0.0, 0.03)], 9, Color(0.72, 0.73, 0.73, K.ENAMEL / 255.0)))


func _parked_bike(x: float, deep: float) -> void:
	var c: Color = Color([Color(0.60, 0.14, 0.12), Color(0.14, 0.30, 0.52), Color(0.20, 0.44, 0.30)][rng.randi() % 3], K.ENAMEL / 255.0)
	var z := deep - 0.18
	var s0 := -signf(x)
	for k in 2:
		var cx := x + s0 * 1.02 * k
		var ring := []
		for q in 9:
			ring.append(Vector3(cx + cos(TAU * q / 8.0) * 0.31, 0.32 + sin(TAU * q / 8.0) * 0.31, z))
		bar(ring, 0.018, BLACK_IRON, 4)
	var a := Vector3(x, 0.32, z)
	var b := Vector3(x + s0 * 0.42, 0.30, z)
	var h := Vector3(x + s0 * 0.86, 0.82, z)
	var s1 := Vector3(x + s0 * 0.30, 0.80, z)
	bar([a, s1, h, b, a], 0.017, c, 4)
	bar([b, s1], 0.017, c, 4)
	bar([Vector3(x + s0 * 1.02, 0.32, z), h], 0.017, c, 4)
	box(s1.x - 0.11, s1.x + 0.11, 0.82, 0.87, z - 0.06, z + 0.06, BLACK_IRON)


# ------------------------------------------------------------------ fire escapes

## Iron landings with ladders between them, zigzag down the back of an old building. One can climb around on them only from the roof.
func _fire_escape(walls: Array) -> void:
	var best := -1
	var most := 0.0
	for q in walls.size():
		var w: Dictionary = _look_.walls[q]
		var seg: float = walls[q][3]
		if int(w.n) < 2 or int(w.from) > 0 or seg < 9.0:
			continue
		var score := minf(seg, 20.0) + (0.0 if int(_plan.q) == q else 12.0) - 8.0 * maxf((walls[q][2] as Vector2).dot(-(_plan["in"] as Vector2)), 0.0)
		if score > most and _clear_out(walls[q], seg * 0.5, 3.2):
			most = score
			best = q
	if best < 0:
		return
	var w: Array = walls[best]
	var storey: float = _look_.storey
	var look: Dictionary = _look_.walls[best]
	var x := Facade.MARGIN + (int(look.n) / 2 + 0.0) * float(look.bw)      # between two windows
	if InteriorBuilder.all_doors(_plan).any(func(d): return int(d.q) == best and absf(float(d.s) + 0.5 - x) < 2.6):
		return
	var c: Vector2 = w[0] + w[1] * x
	var iron: Color = BLACK_IRON if int(_apt.seed) % 2 else RUSTED
	for k in range(1, int(_look_.floors)):
		_face(c, _floor + k * storey, w[2])
		box(-2.2, 2.2, -0.07, -0.02, 0.05, 1.15, Color(iron, K.TREAD / 255.0), ALL & ~BACK)
		bump(-2.2, 2.2, -0.07, -0.02, 0.0, 1.15)
		_bars(2.2, 1.15, iron, false)
		for u: float in [-1.9, 1.9]:
			rod(Vector3(u, -0.8, 0.0), Vector3(u, -0.06, 1.0), 0.02, iron, 4)
		if k < int(_look_.floors) - 1:
			var way := 1.0 if k % 2 else -1.0
			for z: float in [0.55, 0.95]:
				rod(Vector3(-1.7 * way, 0.0, z), Vector3(1.5 * way, storey, z), 0.025, iron, 4)
			detail(true)
			for q in range(1, 11):
				var f := q / 11.0
				var u := lerpf(-1.7, 1.5, f) * way
				box(u - 0.1, u + 0.1, storey * f, storey * f + 0.02, 0.55, 0.95, iron, TOP | BOTTOM | LEFT | RIGHT)
			detail(false)
	# The last ladder hangs too high to reach.
	_face(c, _floor + storey, w[2])
	for u: float in [1.55, 1.95]:
		rod(Vector3(u, -0.9, 1.05), Vector3(u, 0.9, 1.05), 0.02, iron, 4)
	for q in 6:
		rod(Vector3(1.55, -0.8 + 0.3 * q, 1.05), Vector3(1.95, -0.8 + 0.3 * q, 1.05), 0.014, iron, 4)


func _clear_out(w: Array, x: float, half: float) -> bool:
	for u: float in [-half, 0.0, half]:
		for far: float in [0.4, 1.6]:
			if InteriorBuilder.neighbour_top(_occ, w[0] + w[1] * (x + u) + w[2] * far, _bi) > _floor + 0.5:
				return false
	return true


# ------------------------------------------------------------------ windows

## Air conditioners in the lower half of windows, plywood, foil and flower boxes.
func _windows(walls: Array, taken: Dictionary) -> void:
	var level: int = _apt.level
	if level == Apartments.FANCY:
		return
	var storey: float = _look_.storey
	var share: float = [0.24, 0.10][level]
	var boards: float = 0.0 if level > 0 else [0.0, 0.03, 0.12][int(_apt.seed) / 5 % 3]
	var left := 60
	for q in walls.size():
		for r: Rect2 in Facade.openings(_look_, _look_.walls[q]):
			var up := r.position.y > storey
			var mid := r.position.x + r.size.x * 0.5
			var roll := rng.randf()
			if left <= 0 or r.position.y > storey * 9.0 or roll > share + boards:
				continue
			if not up and (roll < boards or level > 0) or up and taken.get(q, []).any(func(o): return mid > o[0] - 0.3 and mid < o[1] + 0.3):
				continue
			left -= 1
			_face(walls[q][0] + walls[q][1] * mid, _floor + r.position.y, walls[q][2])
			var half := r.size.x * 0.5
			if roll < boards:
				box(-half - 0.06, half + 0.06, -0.06, r.size.y + 0.06, 0.02, 0.05, PLYWOOD.darkened(rng.randf() * 0.25), ALL & ~BACK)
				detail(true)
				for y: float in [0.2, r.size.y - 0.2]:
					box(-half - 0.04, half + 0.04, y - 0.05, y + 0.05, 0.05, 0.075, LUMBER.darkened(0.2), ALL & ~BACK)
				detail(false)
				continue
			var x := clampf(half * (0.45 if rng.randf() < 0.5 else -0.45), -half + 0.32, half - 0.32)
			var c := Color(0.80, 0.79, 0.74, K.ENAMEL / 255.0) if level > 0 else Color(0.70, 0.67, 0.58, K.ENAMEL / 255.0)
			box(x - 0.30, x + 0.30, 0.02, 0.42, 0.0, 0.34, c, ALL & ~BACK)
			detail(true)
			for k in 4:
				box(x - 0.26, x + 0.26, 0.08 + 0.08 * k, 0.11 + 0.08 * k, 0.34, 0.345, c.darkened(0.5), FRONT)
			detail(false)


# ------------------------------------------------------------------ at the door

func _way_in() -> void:
	if _plan.has("inner"):
		return
	var out: Vector2 = -(_plan["in"] as Vector2)
	_face(_plan.c, _floor, out)
	var level: int = _apt.level
	var seed_ := int(_apt.seed) / 23
	var name_: String = _apt.name
	var low := float(_plan.ground) - _floor - 0.1
	match level:
		Apartments.SHABBY:
			if seed_ % 2 == 0:
				# An awning that has seen better days.
				var c := Color(AWNINGS[seed_ / 2 % AWNINGS.size()], K.CLOTH / 255.0)
				var sag := 0.12
				_plain(Vector3(-0.95, 2.72, 0.02), Vector3(0.95, 2.72, 0.02), Vector3(0.95, 2.36 - sag, 1.05), Vector3(-0.95, 2.36, 1.05), Vector3(0, 0.9, 0.4), c)
				_plain(Vector3(-0.95, 2.71, 0.02), Vector3(0.95, 2.71, 0.02), Vector3(0.95, 2.35 - sag, 1.05), Vector3(-0.95, 2.35, 1.05), Vector3(0, -0.9, -0.4), c.darkened(0.4))
				_plain(Vector3(-0.95, 2.36, 1.05), Vector3(0.95, 2.36 - sag, 1.05), Vector3(0.95, 2.18 - sag, 1.06), Vector3(-0.95, 2.18, 1.06), Vector3(0, 0, 1), c.darkened(0.15))
				for x: float in [-0.93, 0.93]:
					rod(Vector3(x, 1.95, 0.02), Vector3(x, 2.32 - (sag if x > 0.0 else 0.0), 1.03), 0.014, RUSTED, 4)
			else:
				box(-0.85, 0.85, 2.34, 2.44, 0.0, 0.75, OLD_CONCRETE, ALL & ~BACK)
				box(-0.10, 0.10, 2.20, 2.34, 0.05, 0.22, Color(0.92, 0.80, 0.52, GLOWS))
			_letters(name_, 0.0, 2.58 if seed_ % 2 else 2.92, 0.05, 0.19, Color(0.18, 0.17, 0.16) if (_look_.finish.wall as Color).get_luminance() > 0.35 else Color(0.80, 0.78, 0.70), 3.2)
		Apartments.NORMAL:
			# A little roof on two posts.
			var roof := Color(0.34, 0.33, 0.33, K.PAINT / 255.0)
			var post_ := WHITE_RAIL
			for x: float in [-1.25, 1.25]:
				box(x - 0.07, x + 0.07, low, 2.42, 1.42, 1.56, post_, SIDES)
				bump(x - 0.07, x + 0.07, low, 2.42, 1.42, 1.56)
			box(-1.42, 1.42, 2.42, 2.60, 0.0, 1.66, post_, ALL & ~BACK)
			for s0: float in [-1.0, 1.0]:
				_plain(Vector3(1.52 * s0, 2.58, 0.0), Vector3(1.52 * s0, 2.58, 1.74), Vector3(0.0, 3.12, 1.74), Vector3(0.0, 3.12, 0.0), Vector3(0.35 * s0, 0.93, 0), roof)
			var i := _b.v.size()
			for p: Vector3 in [Vector3(-1.42, 2.60, 1.66), Vector3(1.42, 2.60, 1.66), Vector3(0.0, 3.10, 1.66)]:
				_vert(p, Vector3.BACK, post_, Vector2(p.x, p.y))
			_b.idx.append_array([i, i + 2, i + 1])
			box(-0.09, 0.09, 2.22, 2.42, 0.7, 0.88, Color(0.98, 0.92, 0.74, GLOWS))
			_letters(name_, 0.0, 2.51, 1.68, 0.15, Color(0.20, 0.22, 0.24), 2.6)
		_:
			# A slab with light under its edge, and boxes with grasses.
			var c := Color(0.20, 0.20, 0.21, K.STEEL / 255.0)
			var half := 1.9
			box(-half, half, 2.52, 2.76, 0.0, 1.9, c, ALL & ~BACK)
			box(-half + 0.1, half - 0.1, 2.49, 2.52, 1.70, 1.80, Color(1.0, 0.94, 0.80, GLOWS), ALL & ~TOP)
			box(-0.5, 0.5, 2.50, 2.52, 0.5, 1.1, Color(1.0, 0.94, 0.80, GLOWS), BOTTOM)
			_letters(name_, 0.0, 2.95, 1.86, 0.27, Color(0.96, 0.94, 0.88) if (_look_.finish.base as Color if float(_look_.finish.base_h) != 0.0 else _look_.finish.wall as Color).get_luminance() < 0.45 else Color(0.16, 0.16, 0.17), 5.6)
			for x: float in [-1.55, 1.55]:
				var g := maxf(_ground(_plan.c + out * 0.5 + Vector2(out.y, -out.x) * x) - _floor, -1.6)
				if g < -0.5 and not _plan.has("stoop"):
					continue
				if _plan.has("stoop"):
					g = -0.02 if g > -0.12 else g
				box(x - 0.24, x + 0.24, g - 0.05, g + 0.55, 0.16, 0.76, CONCRETE.darkened(0.3), ALL & ~BOTTOM)
				bump(x - 0.24, x + 0.24, g - 0.05, g + 0.55, 0.16, 0.76)
				for k in 5:
					turned(x + [-0.12, 0.12, 0.0, -0.1, 0.12][k], 0.30 + 0.08 * k, [Vector2(0.03, g + 0.5), Vector2(0.10, g + 0.9), Vector2(0.01, g + 1.25)], 5, LEAF.lightened(0.05 * k))


# ------------------------------------------------------------------ round the building

func _place_free(p: Vector2, margin: float) -> bool:
	if p.x < 2.0 or p.y < 2.0 or p.x > 998.0 or p.y > 998.0 or _on_road(_land, p, margin):
		return false
	for d: Vector2 in [Vector2.ZERO, Vector2(margin, 0), Vector2(-margin, 0), Vector2(0, margin), Vector2(0, -margin)]:
		if InteriorBuilder._inside_other(_occ, p + d, -1):
			return false
	return true


## Behind the building, and beside a shabby one what somebody left there.
func _dumpster(walls: Array) -> void:
	var back := -1
	var score := 0.0
	for q in walls.size():
		var s0: float = minf(walls[q][3], 14.0) * (1.4 + (walls[q][2] as Vector2).dot(_plan["in"]))
		if float(walls[q][3]) > 5.0 and s0 > score:
			score = s0
			back = q
	if back < 0:
		return
	var w: Array = walls[back]
	for f: float in [0.2, 0.8, 0.5]:
		var p: Vector2 = w[0] + w[1] * float(w[3]) * f + w[2] * 3.6
		if not _place_free(p, 1.3) or not _place_free(p + w[1] * 2.4, 0.9):
			continue
		var g := _ground(p)
		if absf(g - _ground(p + w[1])) > 0.5 or absf(g - _ground(p - w[1])) > 0.5:
			continue
		_face(p, g, w[2])
		var c := Color([Color(0.20, 0.34, 0.26), Color(0.24, 0.30, 0.42), Color(0.36, 0.30, 0.24)][int(_apt.seed) % 3], (K.CHIPPED if _apt.level > 0 else K.RUSTY) / 255.0)
		box(-0.95, 0.95, 0.12, 1.15, -0.65, 0.55, c, SIDES | BOTTOM)
		_plain(Vector3(-0.95, 1.40, -0.65), Vector3(0.0, 1.40, -0.65), Vector3(0.0, 1.17, 0.58), Vector3(-0.95, 1.17, 0.58), Vector3(0, 0.98, 0.2), Color(0.13, 0.13, 0.14, K.PLASTIC / 255.0))
		_plain(Vector3(0.02, 1.40, -0.65), Vector3(0.95, 1.40, -0.65), Vector3(0.95, 1.17, 0.58), Vector3(0.02, 1.17, 0.58), Vector3(0, 0.98, 0.2), Color(0.13, 0.13, 0.14, K.PLASTIC / 255.0))
		box(-0.95, 0.95, 1.15, 1.40, -0.65, -0.60, c, ALL)
		for x: float in [-0.95, 0.95]:
			box(x - 0.06, x + 0.06, 0.62, 0.76, -0.4, 0.4, c.darkened(0.2))
			for z: float in [-0.5, 0.4]:
				box(x * 0.85 - 0.05, x * 0.85 + 0.05, 0.0, 0.12, z - 0.05, z + 0.05, BLACK_IRON, SIDES)
		bump(-1.0, 1.0, 0.0, 1.35, -0.65, 0.58)
		if _apt.level == Apartments.SHABBY:
			var tilt := rng.randf_range(-0.4, 0.4)
			var side_ := w[1] * 2.4 as Vector2
			_face(p + side_, _ground(p + side_), (w[2] as Vector2).rotated(tilt))
			if rng.randf() < 0.55:
				var cloth := Color([Color(0.46, 0.36, 0.26), Color(0.36, 0.42, 0.34), Color(0.52, 0.28, 0.26)][rng.randi() % 3], K.PLAID / 255.0)
				box(-0.85, 0.85, 0.08, 0.42, -0.35, 0.40, cloth, ALL & ~BOTTOM)
				box(-0.85, 0.85, 0.42, 0.80, -0.35, -0.12, cloth, ALL & ~BOTTOM)
				for x: float in [-0.85, 0.65]:
					box(x, x + 0.2, 0.42, 0.60, -0.12, 0.40, cloth.darkened(0.1), ALL & ~BOTTOM)
				bump(-0.85, 0.85, 0.0, 0.6, -0.35, 0.40)
			else:
				# A mattress against nothing in particular.
				soft(-0.7, 0.7, 0.02, 0.24, -0.9, 0.95, 0.06, Color(0.78, 0.74, 0.66, K.STRIPED / 255.0))
			for q in 3:
				turned(-0.9 + 0.75 * q, 0.9, [Vector2(0.24, 0.0), Vector2(0.30, 0.18), Vector2(0.05, 0.48)], 7, Color(0.11, 0.11, 0.12, K.PLASTIC / 255.0))
		return


## The name of the complex, between its first building's door and the street.
func _sign() -> void:
	var out: Vector2 = -(_plan["in"] as Vector2)
	var right := Vector2(out.y, -out.x)
	var spot := Vector2.INF
	for far: float in [9.0, 7.0, 5.5, 12.0, 4.2]:
		for x: float in [5.0, -5.0, 7.5, -7.5]:
			var p: Vector2 = _plan.c + out * far + right * x
			if spot == Vector2.INF and _place_free(p, 1.9) and _place_free(p + right * 1.5, 0.6) and _place_free(p - right * 1.5, 0.6):
				spot = p
	if spot == Vector2.INF:
		return
	var g := minf(_ground(spot + right * 1.5), _ground(spot - right * 1.5))
	if absf(g - _ground(spot)) > 0.7:
		return
	_face(spot, g, out)
	var seed_ := int(_apt.seed) / 29
	var lines := _lines(_apt.name) if String(_apt.name).length() > 15 else [_apt.name]
	var ink := Color(0.93, 0.91, 0.84)
	var y := 0.0
	var size := 0.21
	var z := 0.12
	match int(_apt.level):
		Apartments.SHABBY:
			# A board on two posts, one of them no longer straight.
			var c: Color = Color(AWNINGS[seed_ % AWNINGS.size()], K.CHIPPED / 255.0).lightened(0.1)
			inside(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)), Vector3.ZERO), func():
				for x: float in [-1.05, 1.05]:
					box(x - 0.05, x + 0.05, -0.3, 1.72, -0.05, 0.05, LUMBER.darkened(0.25), SIDES | TOP)
				box(-1.35, 1.35, 0.72, 1.62, 0.05, 0.10, c))
			y = 1.24
			_letters("NO VACANCY" if seed_ % 3 == 0 else "ROOMS AVAILABLE - CASH" if seed_ % 3 == 1 else "OFFICE CLOSED", 0.0, 0.84, z, 0.11, ink.darkened(0.15), 2.3)
			bump(-1.35, 1.35, 0.0, 1.62, -0.05, 0.10)
		Apartments.NORMAL:
			# On brick piers, with a bed of flowers.
			var brick := Color((_look_.finish.wall as Color) if (_look_.finish.wall as Color).get_luminance() < 0.4 else Color(0.52, 0.32, 0.26), K.PAINT / 255.0)
			for x: float in [-1.45, 1.45]:
				box(x - 0.20, x + 0.20, -0.3, 1.40, -0.2, 0.2, brick, SIDES)
				box(x - 0.25, x + 0.25, 1.40, 1.48, -0.25, 0.25, CONCRETE)
			var c: Color = Color([Color(0.16, 0.30, 0.24), Color(0.18, 0.24, 0.38), Color(0.40, 0.18, 0.16)][seed_ % 3], K.PAINT / 255.0)
			box(-1.25, 1.25, 0.42, 1.28, -0.08, 0.08, c)
			box(-1.25, 1.25, 1.28, 1.34, -0.1, 0.1, CREAMY)
			y = 0.94
			z = 0.09
			_letters("NOW LEASING" if seed_ % 2 else "1 & 2 BEDROOMS", 0.0, 0.54, z, 0.11, ink, 2.2)
			detail(true)
			for q in 8:
				turned(-1.05 + 0.3 * q, 0.42, [Vector2(0.05, -0.05), Vector2(0.17, 0.12), Vector2(0.03, 0.30)], 6, LEAF if q % 2 else Color([Color(0.80, 0.30, 0.34), Color(0.90, 0.74, 0.28), Color(0.62, 0.40, 0.66)][seed_ % 3], K.CLOTH / 255.0))
			detail(false)
			bump(-1.65, 1.65, 0.0, 1.48, -0.2, 0.2)
		_:
			# A dark slab on a low pale wall, letters that glow.
			box(-1.9, 1.9, -0.3, 0.42, -0.22, 0.32, Color(0.72, 0.70, 0.66, K.TERRAZZO / 255.0), ALL & ~BOTTOM)
			box(-1.6, 1.7, 0.42, 1.55, -0.10, 0.08, Color(0.17, 0.18, 0.20, K.STEEL / 255.0))
			box(-1.75, -1.6, 0.42, 1.90, -0.14, 0.12, Color(0.60, 0.44, 0.30, K.WALNUT / 255.0))
			box(-1.55, 1.65, 0.44, 0.47, 0.08, 0.10, Color(1.0, 0.92, 0.74, GLOWS))
			y = 1.08
			z = 0.09
			size = 0.25
			ink = Color(1.0, 0.95, 0.82)
			_letters("LUXURY RESIDENCES" if seed_ % 2 else "BY APPOINTMENT ONLY", 0.05, 0.62, z, 0.10, ink.darkened(0.15), 2.8)
			bump(-1.9, 1.9, 0.0, 1.55, -0.22, 0.32)
	for k in lines.size():
		_letters(String(lines[k]).to_upper(), 0.0, y + ((lines.size() - 1) * 0.5 - k) * size * 1.45, z, size, ink, 2.4 if int(_apt.level) < 2 else 3.0, 120.0)
