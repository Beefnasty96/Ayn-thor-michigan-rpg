class_name Furnish
extends RefCounted
## Furniture and fittings for a room of a given role ("kitchen", "classroom", "grocery" ...),
## made of simple textured blocks. Items are placed in room-local coordinates: u along the
## room's front wall (its entrance side), v from the front wall towards the back. Whatever
## would stand in a doorway, on the way between two doors, on the stairs or in another room
## is left out; smaller rooms are first tried turned and mirrored, and the arrangement that
## loses least is built. Big items get collision; small ones don't.

const S = preload("res://scripts/surfaces.gd")
const WOOD_DARK := Color(0.46, 0.33, 0.23, S.F_WOOD_DARK / 255.0)
const WOOD := Color(0.60, 0.45, 0.30, S.F_WOOD / 255.0)
const WOOD_LIGHT := Color(0.74, 0.62, 0.46, S.F_WOOD / 255.0)
const WHITE := Color(0.92, 0.92, 0.90, S.F_PAINTED / 255.0)
const OFFWHITE := Color(0.84, 0.83, 0.79, S.F_PAINTED / 255.0)
const PORCELAIN := Color(0.94, 0.94, 0.93, S.F_PLASTIC / 255.0)
const STEEL := Color(0.66, 0.68, 0.70, S.F_METAL / 255.0)
const DARK := Color(0.29, 0.29, 0.30, S.F_PLASTIC / 255.0)
const BLACK := Color(0.19, 0.19, 0.20, S.F_PLASTIC / 255.0)
const GLASS := Color(0.55, 0.72, 0.80, S.F_PLASTIC / 255.0)
const CARDBOARD := Color(0.66, 0.50, 0.32, S.F_CARDBOARD / 255.0)
const RACK_ORANGE := Color(0.80, 0.48, 0.22, S.F_METAL / 255.0)
const RACK_BLUE := Color(0.27, 0.38, 0.58, S.F_METAL / 255.0)
const BOARD_GREEN := Color(0.12, 0.26, 0.19, S.F_PLASTIC / 255.0)
const TRUCK_RED := Color(0.74, 0.07, 0.05, S.F_METAL / 255.0)
const HAY := Color(0.82, 0.70, 0.36, S.DIRT_FLOOR / 255.0)
const PLANT := Color(0.31, 0.45, 0.26, S.F_FABRIC / 255.0)
const SHELF_GOODS := Color(1.0, 1.0, 1.0, S.F_PRODUCTS / 255.0)   ## drawn in the texture's own colours
const SHELF_BOOKS := Color(1.0, 1.0, 1.0, S.F_BOOKS / 255.0)
const FABRICS := [Color(0.34, 0.42, 0.56, S.F_FABRIC / 255.0), Color(0.56, 0.34, 0.30, S.F_FABRIC / 255.0),
	Color(0.40, 0.50, 0.38, S.F_STRIPE / 255.0), Color(0.58, 0.54, 0.46, S.F_FABRIC / 255.0),
	Color(0.30, 0.30, 0.34, S.F_TUFTED / 255.0), Color(0.62, 0.48, 0.32, S.F_LEATHER / 255.0),
	Color(0.36, 0.22, 0.15, S.F_LEATHER / 255.0), Color(0.70, 0.66, 0.58, S.F_FABRIC / 255.0),
	Color(0.22, 0.36, 0.36, S.F_TUFTED / 255.0), Color(0.62, 0.52, 0.42, S.F_STRIPE / 255.0)]
const SHEETS := [Color(0.92, 0.92, 0.90, S.F_FABRIC / 255.0), Color(0.70, 0.78, 0.86, S.F_STRIPE / 255.0),
	Color(0.86, 0.80, 0.70, S.F_FABRIC / 255.0), Color(0.62, 0.70, 0.60, S.WP_PLAID / 255.0),
	Color(0.74, 0.62, 0.64, S.WP_FLORAL / 255.0), Color(0.46, 0.54, 0.66, S.WP_PLAID / 255.0)]
const RUGS := [Color(0.60, 0.30, 0.26, S.CARPET_HOTEL / 255.0), Color(0.46, 0.50, 0.58, S.CARPET_GEO / 255.0),
	Color(0.66, 0.60, 0.50, S.CARPET_BERBER / 255.0), Color(0.36, 0.42, 0.38, S.CARPET_HOTEL / 255.0),
	Color(0.62, 0.56, 0.46, S.CARPET_GEO / 255.0)]
const COUNTERS := [Color(0.80, 0.79, 0.76, S.F_COUNTER / 255.0), Color(0.24, 0.24, 0.25, S.F_COUNTER / 255.0),
	Color(0.70, 0.56, 0.38, S.F_WOOD / 255.0), Color(0.55, 0.50, 0.44, S.F_COUNTER / 255.0), Color(0.90, 0.90, 0.88, S.MARBLE / 255.0)]
const CABINETS := [WHITE, WOOD, Color(0.35, 0.42, 0.48, S.F_PAINTED / 255.0), WOOD_DARK, Color(0.44, 0.52, 0.44, S.F_PAINTED / 255.0),
	Color(0.74, 0.62, 0.46, S.F_WOOD / 255.0)]
const PRODUCTS := [Color(0.74, 0.30, 0.27, S.F_PLASTIC / 255.0), Color(0.95, 0.76, 0.20, S.F_PLASTIC / 255.0),
	Color(0.34, 0.49, 0.70, S.F_PLASTIC / 255.0), Color(0.40, 0.58, 0.40, S.F_PLASTIC / 255.0), Color(0.95, 0.95, 0.92, S.F_PLASTIC / 255.0),
	Color(0.92, 0.52, 0.16, S.F_PLASTIC / 255.0), Color(0.58, 0.30, 0.68, S.F_PLASTIC / 255.0), Color(0.20, 0.20, 0.22, S.F_PLASTIC / 255.0),
	Color(0.62, 0.28, 0.40, S.F_PLASTIC / 255.0)]
const CARS := [Color(0.70, 0.08, 0.08, S.F_METAL / 255.0), Color(0.12, 0.20, 0.45, S.F_METAL / 255.0), Color(0.85, 0.85, 0.85, S.F_METAL / 255.0),
	Color(0.15, 0.15, 0.16, S.F_METAL / 255.0), Color(0.55, 0.57, 0.60, S.F_METAL / 255.0), Color(0.30, 0.38, 0.28, S.F_METAL / 255.0)]
const TURN_AREA := 75.0          ## rooms up to this size (m²) are tried in every orientation
const CHECK_AREA := 1500.0        ## ... and up to this one checked for corners nobody can get to
const CELL := 0.25               ## grid of that check
const REACH := 0.37              ## how close to things a person gets (their radius and a bit)

static var off := false          ## (for tests of the bare rooms)

var g: InteriorBuilder.Geo
var fr: InteriorBuilder.Frame
var planner: FloorPlanner
var rng: RandomNumberGenerator
var budget := 1800               ## max blocks per building
var focus := Vector2(INF, INF)   ## main door (frame coords): huge rooms are furnished only near it

# The storey being furnished.
var _z := 0.0
var _h := 3.0   ## floor to ceiling
# The room being furnished.
var _id := -1
var _blocked: Array = []         # frame rects to keep free
var _box: Rect2                  # the whole room
var _r: Rect2                    # the part being used
var _front := 0
var _flip := false
var _trial := false              # only measuring what fits
var _lost := 0.0                 # floor area of items that didn't fit
var _solid: Array = []           # what you bump into, while trying
var _points: Array = []          # where people come in
var _mask: PackedByteArray       # grid of the room: 1 where a person can stand
var _nx := 0
var _ny := 0
var W := 0.0
var D := 0.0


func _init(geo: InteriorBuilder.Geo, frame: InteriorBuilder.Frame, plan: FloorPlanner, random: RandomNumberGenerator) -> void:
	g = geo
	fr = frame
	planner = plan
	rng = random


## Begin a storey just solved by the planner, `height` meters from floor to ceiling.
func start(_solved: Dictionary, z: float, height: float) -> void:
	_z = z
	_h = height


## Room-local (u, v) rect to a frame rect.
func _rect(u0: float, v0: float, u1: float, v1: float) -> Rect2:
	var p := _r.position
	var e := _r.end
	if _flip:
		var t := W - u0
		u0 = W - u1
		u1 = t
	match _front:
		0:
			return Rect2(Vector2(p.x + u0, p.y + v0), Vector2(u1 - u0, v1 - v0))
		2:
			return Rect2(Vector2(p.x + u0, e.y - v1), Vector2(u1 - u0, v1 - v0))
		3:
			return Rect2(Vector2(p.x + v0, p.y + u0), Vector2(v1 - v0, u1 - u0))
	return Rect2(Vector2(e.x - v1, p.y + u0), Vector2(v1 - v0, u1 - u0))


## Is a frame rect inside this room and out of everybody's way?
func _free(r: Rect2) -> bool:
	for zone: Rect2 in _blocked:
		if zone.intersects(r):
			return false
	var p := r.position
	var e := r.end
	for c: Vector2 in [p, Vector2(e.x, p.y), e, Vector2(p.x, e.y)]:
		if planner.room_at(c) != _id:
			return false
	if maxf(r.size.x, r.size.y) > 1.5:
		var m := r.get_center()
		for c: Vector2 in [Vector2(m.x, p.y), Vector2(e.x, m.y), Vector2(m.x, e.y), Vector2(p.x, m.y), m]:
			if planner.room_at(c) != _id:
				return false
	return true


## Room for a whole piece of furniture made of several blocks? Ask first, then put() them all.
func fits(u0: float, v0: float, u1: float, v1: float) -> bool:
	if u1 <= u0 or v1 <= v0:
		return false
	if u0 < -0.001 or v0 < -0.001 or u1 > W + 0.001 or v1 > D + 0.001 or not _free(_rect(u0, v0, u1, v1)):
		_lost += (u1 - u0) * (v1 - v0) * 1.5
		return false
	return true


## Like put, but a long item (counter, pew, shelf run) is cut into the pieces that fit,
## around doorways, stairs and the building outline, instead of being left out whole.
func put_run(u0: float, v0: float, u1: float, v1: float, h0: float, h1: float, col: Color, collide := true) -> void:
	if u1 - u0 < 0.02 or v1 - v0 < 0.02:
		return
	var along_u := (u1 - u0) >= (v1 - v0)
	var a := u0 if along_u else v0
	var b := u1 if along_u else v1
	var step := 0.25
	var start_at := -1.0
	var x := a
	while x < b - 1e-4:
		var x1 := minf(x + step, b)
		var ok := _free(_rect(x, v0, x1, v1) if along_u else _rect(u0, x, u1, x1))
		if ok and start_at < 0.0:
			start_at = x
		if (not ok or x1 >= b - 1e-4) and start_at >= 0.0:
			var e := x1 if ok else x
			if e - start_at >= 0.6:
				if along_u:
					put(start_at, v0, e, v1, h0, h1, col, collide)
				else:
					put(u0, start_at, u1, e, h0, h1, col, collide)
			start_at = -1.0
		x = x1


## A block from (u0, v0) to (u1, v1), heights h0..h1 above this floor.
func put(u0: float, v0: float, u1: float, v1: float, h0: float, h1: float, col: Color, collide := true) -> bool:
	if budget <= 0 or absf(u1 - u0) < 0.01 or absf(v1 - v0) < 0.01 or h0 > _h - 0.15:
		return false
	var r := _rect(minf(u0, u1), minf(v0, v1), maxf(u0, u1), maxf(v0, v1))
	if not _free(r):   # also props, so nothing floats where its shelf or counter was left out
		if collide:
			_lost += r.get_area()
		return false
	if _trial:
		if collide and h0 < 1.7 and h1 > 0.2:
			_solid.append(r)
		return true
	budget -= 1
	var c := fr.rect_uv(r)
	var z0 := _z + h0
	var z1 := _z + minf(h1, _h - 0.05)   # never through the ceiling
	g.quad(Vector3(c[0].x, z1, c[0].y), Vector3(c[1].x, z1, c[1].y), Vector3(c[2].x, z1, c[2].y),
		Vector3(c[3].x, z1, c[3].y), Vector3.UP, col, collide,
		InteriorBuilder.Geo._uvs(r.position.x, r.end.x, r.position.y, r.end.y))
	var center := (c[0] + c[2]) * 0.5
	var shade := col.darkened(0.12)
	for q in 4:
		var a := c[q]
		var b := c[(q + 1) % 4]
		var m := (a + b) * 0.5 - center
		var nrm := Vector3(m.x, 0, m.y).normalized()
		var x := r.position.x + r.position.y
		g.quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y),
			nrm, shade, collide, InteriorBuilder.Geo._uvs(x, x + a.distance_to(b), 0.0, z1 - z0))
	return true


func pick(a: Array) -> Color:
	return a[rng.randi() % a.size()]


## Furnish one room (from FloorPlanner.solve).
func room(m: Dictionary) -> void:
	_box = m.box
	if off or _box.size.x < 1.2 or _box.size.y < 1.2 or budget <= 0:
		return
	_id = m.id
	_keep_free(m)
	_trial = false
	_flip = false
	var role: String = m.role
	if role.begins_with("corridor"):
		if role == "corridor_school":
			for c: Dictionary in planner.corridor_rects(_id):
				_use(c.rect, 0 if (c.rect as Rect2).size.x > (c.rect as Rect2).size.y else 3)
				_hall_lockers()
		return
	if role == "stair":
		return
	var rect := _box.grow(-0.08)
	if rect.get_area() > 3600.0 and focus.x < INF:
		# A factory or big-box hall: fill the part around the entrance, not 100,000 m² of it.
		var win := Rect2(focus - Vector2(32, 32), Vector2(64, 64))
		if rect.intersects(win):
			rect = rect.intersection(win)
	var front: int = m.front
	if rect.get_area() > CHECK_AREA:
		_use(rect, front)
		_fill(role)
		return
	var ways := [[front, false]]
	if rect.get_area() <= TURN_AREA:
		ways = [[front, false], [front, true], [(front + 2) % 4, false], [(front + 2) % 4, true],
			[(front + 1) % 4, false], [(front + 1) % 4, true], [(front + 3) % 4, false], [(front + 3) % 4, true]]
	var state := rng.state
	var best := INF
	var choice: Array = ways[0]
	var strips := []
	_make_mask(m)
	_trial = true
	for way: Array in ways:
		var lost := _try(rect, way, role, state) + (0.0 if int(way[0]) == front else 0.05)
		if lost >= best - 0.001:
			continue
		var cut := _cut_off()
		lost += 2.0 * float(cut[0])
		if lost < best - 0.001:
			best = lost
			choice = way
			strips = cut[1]
		if best < 0.001:
			break
	# Still a corner nobody can reach? Clear a way to it.
	for turn in 4:
		if strips.is_empty():
			break
		_blocked.append_array(strips)
		_try(rect, choice, role, state)
		strips = _cut_off()[1]
	_trial = false
	rng.state = state
	_use(rect, choice[0])
	_flip = choice[1]
	_fill(role)


## Go through the motions of furnishing; returns the floor area of what doesn't fit.
func _try(rect: Rect2, way: Array, role: String, state: int) -> float:
	_use(rect, way[0])
	_flip = way[1]
	_lost = 0.0
	_solid = []
	rng.state = state
	_fill(role)
	return _lost


func _make_mask(m: Dictionary) -> void:
	_nx = maxi(1, int(_box.size.x / CELL))
	_ny = maxi(1, int(_box.size.y / CELL))
	_mask = PackedByteArray()
	_mask.resize(_nx * _ny)
	var whole := float(m.area) > _box.get_area() - 0.05
	var stair := planner.stair()
	var flight := Rect2() if stair.is_empty() else (stair.flight as Rect2).grow(REACH)
	for j in _ny:
		for i in _nx:
			var p := _box.position + Vector2(i + 0.5, j + 0.5) * CELL
			var ok := p.x > _box.position.x + REACH + 0.05 and p.y > _box.position.y + REACH + 0.05 \
				and p.x < _box.end.x - REACH - 0.05 and p.y < _box.end.y - REACH - 0.05
			if ok and not whole:
				ok = planner.room_at(p + Vector2(0.3, 0.3)) == _id and planner.room_at(p - Vector2(0.3, 0.3)) == _id \
					and planner.room_at(p + Vector2(0.3, -0.3)) == _id and planner.room_at(p + Vector2(-0.3, 0.3)) == _id
			if ok and flight.size.x > 0.0:
				ok = not flight.has_point(p)
			_mask[j * _nx + i] = 1 if ok else 0


## [area nobody can get to with the furniture just tried, strips that would open it up]
func _cut_off() -> Array:
	var g2 := _mask.duplicate()
	for r: Rect2 in _solid:
		var a := ((r.position - _box.position - Vector2(REACH, REACH)) / CELL - Vector2(0.5, 0.5)).ceil()
		var b := ((r.end - _box.position + Vector2(REACH, REACH)) / CELL - Vector2(0.5, 0.5)).floor()
		for j in range(maxi(0, int(a.y)), mini(_ny - 1, int(b.y)) + 1):
			for i in range(maxi(0, int(a.x)), mini(_nx - 1, int(b.x)) + 1):
				if g2[j * _nx + i] == 1:
					g2[j * _nx + i] = 2
	# 1 free, 2 furniture, 3 reached
	for p: Vector2 in _points:
		var c := Vector2i(((p - _box.position) / CELL).floor())
		var from := -1
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1),
				Vector2i(1, -1), Vector2i(-1, 1)]:
			var o := c + d
			if o.x >= 0 and o.y >= 0 and o.x < _nx and o.y < _ny and g2[o.y * _nx + o.x] in [1, 3]:
				from = o.y * _nx + o.x
				break
		if from >= 0 and g2[from] == 1:
			_flood(g2, from, 1, 3)
		elif from < 0:
			g2[clampi(c.y, 0, _ny - 1) * _nx + clampi(c.x, 0, _nx - 1)] = 3   # walled in: open it up too
	var area := 0.0
	var strips := []
	for q in g2.size():
		if g2[q] == 1:
			var part := _flood(g2, q, 1, 4)
			if part.size() * CELL * CELL > 0.8:
				area += part.size() * CELL * CELL
				var way := _way_out(g2, part)
				if not way.is_empty():
					strips.append_array(way)
	return [area, strips]


func _flood(grid: PackedByteArray, from: int, was: int, becomes: int) -> PackedInt32Array:
	var cells := PackedInt32Array([from])
	grid[from] = becomes
	var n := 0
	while n < cells.size():
		var q := cells[n]
		n += 1
		var x := q % _nx
		for o: int in [q - 1 if x > 0 else -1, q + 1 if x < _nx - 1 else -1, q - _nx, q + _nx]:
			if o >= 0 and o < grid.size() and grid[o] == was:
				grid[o] = becomes
				cells.append(o)
	return cells


## Shortest way from a closed-off part of the grid through furniture (2) to where people get to (3).
func _way_out(grid: PackedByteArray, part: PackedInt32Array) -> Array:
	var from := {}
	var queue := part.duplicate()
	for q in part:
		from[q] = -1
	var n := 0
	while n < queue.size():
		var q := queue[n]
		n += 1
		if grid[q] == 3:
			var out := []
			while q >= 0:
				out.append(Rect2(_box.position + Vector2(q % _nx + 0.5, q / _nx + 0.5) * CELL, Vector2.ZERO).grow(0.42))
				q = from[q]
			return out
		var x := q % _nx
		for o: int in [q - 1 if x > 0 else -1, q + 1 if x < _nx - 1 else -1, q - _nx, q + _nx]:
			if o >= 0 and o < grid.size() and grid[o] >= 2 and not from.has(o):
				from[o] = q
				queue.append(o)
	return []


func _use(rect: Rect2, front: int) -> void:
	_r = rect
	_front = front
	_flip = false
	W = _r.size.x if front in [0, 2] else _r.size.y
	D = _r.size.y if front in [0, 2] else _r.size.x


## Doorways, the entrance, the stairs, and the ways between them stay clear.
func _keep_free(m: Dictionary) -> void:
	_blocked = []
	var points := []
	for d: Dictionary in m.doors:
		var inward: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][int(d.side)]
		var side := Vector2(inward.y, inward.x).abs() * (float(d.w) * 0.5 + 0.2)
		var p: Vector2 = d.p
		_blocked.append(Rect2(p - side, Vector2.ZERO).expand(p + side).expand(p + side + inward * 0.95))
		points.append(p + inward * 0.5)
	if m.start and _z < float(planner.look.floor) + 0.1:
		for d: Dictionary in planner.doors:
			var c: Vector2 = d.c
			var inward: Vector2 = d.in
			if planner.room_at(c + inward * 0.6) != _id:
				continue
			# A clear walkway straight in from the front door.
			var side := Vector2(-inward.y, inward.x) * 0.9
			var depth := clampf(minf(_box.size.x, _box.size.y) * 0.4, 1.4, 4.5)
			_blocked.append(Rect2(c - side, Vector2.ZERO).expand(c + side).expand(c + side + inward * depth).expand(c - side + inward * depth))
			points.append(c + inward * 0.6)
	var stair := planner.stair()
	if not stair.is_empty():
		var f: Rect2 = stair.flight
		if planner.room_at(f.get_center()) == _id:
			var a := 0 if stair.along_x else 1
			var ends := Vector2()
			ends[a] = float(stair.landing)
			_blocked.append(f.grow_individual(ends.x + 0.05, ends.y + 0.05, ends.x + 0.05, ends.y + 0.05))
			for x: float in [f.position[a] - 0.48, f.end[a] + 0.48]:
				points.append(InteriorBuilder._stair_end(stair, x))
	_points = points
	_blocked.append_array(planner.paths(_id, points))


func _fill(role: String) -> void:
	match role:
		"living": _living()
		"foyer": _foyer()
		"kitchen": _kitchen()
		"dining": _dining_room()
		"bedroom": _bedroom()
		"bathroom": _bathroom()
		"closet": _closet()
		"office": _office()
		"reception": _reception()
		"waiting": _waiting()
		"exam": _exam()
		"patient": _patient()
		"nurse": _nurse()
		"classroom": _classroom()
		"hotel_room": _hotel_room()
		"apartment": _apartment()
		"cells": _cells()
		"store": _store(false, false)
		"grocery": _store(true, false)
		"convenience": _store(false, true)
		"restaurant": _dining()
		"cafe": _cafe()
		"bar": _bar()
		"kitchen_pro": _kitchen_pro()
		"restroom": _restroom()
		"storage": _storage()
		"locker": _locker()
		"vault": _vault()
		"church": _seats(WOOD_DARK, true)
		"theater": _seats(Color(0.55, 0.10, 0.12, S.F_FABRIC / 255.0), false)
		"gym": _gym()
		"library": _library()
		"museum": _museum()
		"warehouse": _warehouse()
		"barn": _barn()
		"greenhouse": _greenhouse()
		"garage": _garage()
		"shed": _closet()
		"fire_bay": _fire_bay()
		"auto_bay": _auto_bay()
		"lobby": _lobby()
		"bank": _bank()
		"salon": _salon()


# ------------------------------------------------------------------ homes

func _sofa(u: float, v: float, length: float, facing_back: bool, col: Color) -> void:
	# Seat towards +v (into the room) when the sofa stands against the front wall.
	var d := 0.9
	if not fits(u, v, u + length, v + d):
		return
	put(u, v, u + length, v + d, 0.0, 0.45, col)
	var bv := v if facing_back else v + d - 0.22
	put(u, bv, u + length, bv + 0.22, 0.45, 0.85, col.darkened(0.1), false)
	put(u, v, u + 0.2, v + d, 0.45, 0.62, col.darkened(0.05), false)
	put(u + length - 0.2, v, u + length, v + d, 0.45, 0.62, col.darkened(0.05), false)


func _table_chairs(cu: float, cv: float, tw: float, td: float, chairs: int, top: Color, chair: Color) -> void:
	if not fits(cu - tw / 2 - (0.53 if chairs > 2 else 0.0), cv - td / 2 - 0.53, cu + tw / 2 + (0.53 if chairs > 2 else 0.0), cv + td / 2 + 0.53):
		return
	put(cu - tw / 2, cv - td / 2, cu + tw / 2, cv + td / 2, 0.70, 0.76, top)
	put(cu - tw / 2 + 0.05, cv - td / 2 + 0.05, cu - tw / 2 + 0.11, cv - td / 2 + 0.11, 0.0, 0.70, top.darkened(0.2), false)
	put(cu + tw / 2 - 0.11, cv + td / 2 - 0.11, cu + tw / 2 - 0.05, cv + td / 2 - 0.05, 0.0, 0.70, top.darkened(0.2), false)
	put(cu - tw / 2 + 0.05, cv + td / 2 - 0.11, cu - tw / 2 + 0.11, cv + td / 2 - 0.05, 0.0, 0.70, top.darkened(0.2), false)
	put(cu + tw / 2 - 0.11, cv - td / 2 + 0.05, cu + tw / 2 - 0.05, cv - td / 2 + 0.11, 0.0, 0.70, top.darkened(0.2), false)
	var spots := [[cu, cv - td / 2 - 0.3], [cu, cv + td / 2 + 0.3], [cu - tw / 2 - 0.3, cv], [cu + tw / 2 + 0.3, cv]]
	for n in mini(chairs, 4):
		var s: Array = spots[n]
		var su: float = s[0]
		var sv: float = s[1]
		put(su - 0.22, sv - 0.22, su + 0.22, sv + 0.22, 0.0, 0.46, chair, false)
		# Backrest on the side away from the table.
		match n:
			0: put(su - 0.22, sv - 0.22, su + 0.22, sv - 0.17, 0.46, 0.95, chair, false)
			1: put(su - 0.22, sv + 0.17, su + 0.22, sv + 0.22, 0.46, 0.95, chair, false)
			2: put(su - 0.22, sv - 0.22, su - 0.17, sv + 0.22, 0.46, 0.95, chair, false)
			3: put(su + 0.17, sv - 0.22, su + 0.22, sv + 0.22, 0.46, 0.95, chair, false)


func _living() -> void:
	var fab := pick(FABRICS)
	var sl := minf(2.2, W - 1.0)
	var rug := pick(RUGS)
	if sl > 1.2:
		_sofa((W - sl) / 2, D - 1.0, sl, false, fab)
		# Seat faces the front: backrest at the back wall side.
	if D > 3.6:
		put(W / 2 - 0.55, D - 2.25, W / 2 + 0.55, D - 1.75, 0.0, 0.42, WOOD)                  # coffee table
	if fits(W / 2 - 0.8, 0.02, W / 2 + 0.8, 0.5):
		put(W / 2 - 0.8, 0.02, W / 2 + 0.8, 0.45, 0.0, 0.5, WOOD_DARK)                        # TV stand
		put(W / 2 - 0.65, 0.2, W / 2 + 0.65, 0.26, 0.52, 1.25, BLACK, false)                  # TV
	put(W / 2 - 1.3, D - 3.2, W / 2 + 1.3, D - 0.9, 0.0, 0.012, rug, false)
	if W > 4.0 and fits(0.05, D / 2 - 0.45, 0.95, D / 2 + 0.45):
		put(0.05, D / 2 - 0.45, 0.95, D / 2 + 0.45, 0.0, 0.45, fab.darkened(0.15))            # armchair
		put(0.05, D / 2 - 0.45, 0.25, D / 2 + 0.45, 0.45, 0.9, fab.darkened(0.25), false)
	if W * D > 20.0 and fits(W - 0.36, D * 0.25, W, D * 0.25 + 1.2):
		put(W - 0.32, D * 0.25, W, D * 0.25 + 1.2, 0.0, 1.95, WOOD_DARK)                      # bookcase
		put(W - 0.34, D * 0.25 + 0.05, W - 0.05, D * 0.25 + 1.15, 0.15, 1.75, SHELF_BOOKS, false)
	put(W - 0.5, 0.1, W - 0.1, 0.5, 0.0, 1.1, PLANT, false)


func _foyer() -> void:
	put(W / 2 - 0.5, D - 0.4, W / 2 + 0.5, D - 0.05, 0.0, 0.85, WOOD_DARK)                      # console table
	put(0.1, 0.1, 0.5, 0.5, 0.0, 1.0, PLANT, false)


func _kitchen() -> void:
	var top := pick(COUNTERS)
	var cab := pick(CABINETS)
	# Counter run along the back wall with a stove and sink, fridge at the end.
	var run := minf(W - 0.95, 4.2)
	if run > 1.0:
		put_run(0.05, D - 0.62, run, D - 0.02, 0.0, 0.86, cab)
		put_run(0.05, D - 0.65, run, D - 0.02, 0.86, 0.91, top, false)
		put(run * 0.6 - 0.35, D - 0.62, run * 0.6 + 0.35, D - 0.08, 0.91, 0.925, BLACK, false)  # stove top
		put(run * 0.2 - 0.3, D - 0.6, run * 0.2 + 0.3, D - 0.15, 0.86, 0.918, STEEL, false)     # sink
		put_run(0.05, D - 0.38, run, D - 0.02, 1.45, 2.15, cab, false)                          # upper cabinets
		put(run + 0.05, D - 0.75, run + 0.85, D - 0.02, 0.0, 1.85, STEEL if rng.randf() < 0.5 else WHITE)  # fridge
	if D > 3.2 and W > 2.6:
		_table_chairs(W / 2, (D - 0.7) / 2, 1.2, 0.8, 4 if W > 3.4 else 2, WOOD, WOOD_DARK)


func _dining_room() -> void:
	_table_chairs(W / 2, D / 2, minf(1.8, W - 1.4), 0.9, 4, WOOD_DARK, WOOD_DARK)
	if W > 3.6:
		put(0.02, D / 2 - 0.7, 0.42, D / 2 + 0.7, 0.0, 0.9, WOOD_DARK)                        # sideboard


func _bed(u0: float, v1: float, bw: float) -> bool:
	# Headboard at v1.
	var bl := 2.05
	if not fits(u0, v1 - bl, u0 + bw, v1):
		return false
	var sheet := pick(SHEETS)
	put(u0, v1 - bl, u0 + bw, v1, 0.0, 0.32, WOOD_DARK)
	put(u0 + 0.03, v1 - bl + 0.03, u0 + bw - 0.03, v1 - 0.03, 0.32, 0.55, sheet, false)
	put(u0 + 0.12, v1 - 0.5, u0 + bw - 0.12, v1 - 0.1, 0.55, 0.68, WHITE, false)             # pillows
	put(u0, v1 - 0.07, u0 + bw, v1, 0.32, 1.05, WOOD_DARK, false)                             # headboard
	return true


func _bedroom() -> void:
	var bw := 1.6 if W > 3.0 else 1.0
	var u0 := (W - bw) / 2 if W > 2.9 else 0.02
	if _bed(u0, D - 0.02, bw):
		if u0 > 0.6:
			put(u0 - 0.5, D - 0.45, u0 - 0.05, D - 0.02, 0.0, 0.55, WOOD)                      # nightstands
		if W - u0 - bw > 0.6:
			put(u0 + bw + 0.05, D - 0.45, u0 + bw + 0.5, D - 0.02, 0.0, 0.55, WOOD)
	put(W / 2 - 1.2, D - 2.5, W / 2 + 1.2, D - 0.7, 0.0, 0.012, pick(RUGS), false)
	if D > 3.5:
		put(W - 1.25, 0.02, W - 0.05, 0.5, 0.0, 0.95, WOOD)                                   # dresser
	put(0.02, 0.02, 1.1, 0.55, 0.0, 2.0, pick([WOOD_LIGHT, WHITE, WOOD_DARK]))              # wardrobe


func _bathroom() -> void:
	if W > 1.7 and fits(0.02, D - 1.62, 0.77, D - 0.02):
		put(0.02, D - 1.62, 0.77, D - 0.02, 0.0, 0.55, PORCELAIN)                             # tub
		put(0.09, D - 1.55, 0.70, D - 0.09, 0.52, 0.56, GLASS, false)
	if fits(W - 0.5, D - 0.7, W - 0.1, D - 0.02):
		put(W - 0.5, D - 0.7, W - 0.1, D - 0.02, 0.0, 0.42, PORCELAIN)                        # toilet
		put(W - 0.45, D - 0.22, W - 0.15, D - 0.02, 0.42, 0.8, PORCELAIN, false)
	if fits(W - 0.52, 0.1, W - 0.02, 0.75):
		put(W - 0.52, 0.1, W - 0.02, 0.75, 0.0, 0.85, pick(CABINETS))                         # vanity
		put(W - 0.47, 0.2, W - 0.07, 0.65, 0.85, 0.9, PORCELAIN, false)
		put(W - 0.05, 0.15, W - 0.02, 0.7, 1.15, 1.8, GLASS, false)                            # mirror


func _closet() -> void:
	put_run(0.02, D - 0.45, W - 0.02, D - 0.02, 0.0, 0.05, WOOD_LIGHT)
	put_run(0.02, D - 0.45, W - 0.02, D - 0.02, 0.95, 1.0, WOOD_LIGHT, false)
	put_run(0.02, D - 0.45, W - 0.02, D - 0.02, 1.75, 1.8, WOOD_LIGHT, false)
	var u := 0.12
	while u + 0.42 < W:
		put(u, D - 0.42, u + 0.36, D - 0.06, 0.05, 0.05 + rng.randf_range(0.25, 0.6), CARDBOARD, false)
		put(u, D - 0.42, u + 0.36, D - 0.06, 1.0, 1.0 + rng.randf_range(0.2, 0.5), pick(PRODUCTS), false)
		u += 0.5


func _apartment() -> void:
	if W * D < 12.0:
		_bathroom()
		return
	# Bed at the back, a small kitchen along one side, a sofa in the middle.
	_bed(W - 1.65, D - 0.02, 1.6)
	var cab := pick(CABINETS)
	var v0 := maxf(0.1, D * 0.3)
	put_run(0.02, v0, 0.62, v0 + 2.0, 0.0, 0.88, cab)
	put_run(0.02, v0, 0.65, v0 + 2.0, 0.88, 0.92, pick(COUNTERS), false)
	put_run(0.02, v0, 0.38, v0 + 2.0, 1.45, 2.15, cab, false)
	put(0.02, v0 + 2.05, 0.75, v0 + 2.8, 0.0, 1.8, STEEL)
	if W > 3.6 and D > 6.0:
		_sofa(W - 2.0, D - 3.4, 1.8, true, pick(FABRICS))
		put(W - 2.0, D - 2.45, W - 0.2, D - 2.4, 0.0, 0.012, pick(RUGS), false)
	if W > 4.2:
		_table_chairs(W * 0.45, D * 0.45, 0.8, 0.8, 2, WOOD, WOOD_DARK)


func _hotel_room() -> void:
	var bw := 1.5
	_bed(W / 2 - bw / 2, D - 0.02, bw)
	if W > 3.0:
		put(W / 2 - bw / 2 - 0.5, D - 0.42, W / 2 - bw / 2 - 0.05, D - 0.02, 0.0, 0.55, WOOD_DARK)
		put(W / 2 + bw / 2 + 0.05, D - 0.42, W / 2 + bw / 2 + 0.5, D - 0.02, 0.0, 0.55, WOOD_DARK)
	put(0.02, D * 0.4, 0.55, D * 0.4 + 1.2, 0.0, 0.75, WOOD_DARK)                              # desk
	if fits(W - 0.5, D * 0.4, W - 0.02, D * 0.4 + 1.2):
		put(W - 0.5, D * 0.4, W - 0.02, D * 0.4 + 1.2, 0.0, 0.6, WOOD_DARK)                    # TV stand
		put(W - 0.3, D * 0.4 + 0.1, W - 0.24, D * 0.4 + 1.1, 0.62, 1.2, BLACK, false)


# ------------------------------------------------------------------ work

func _desk(u: float, v: float, col: Color) -> void:
	if not fits(u, v, u + 1.4, v + 1.3):
		return
	put(u, v, u + 1.4, v + 0.7, 0.70, 0.75, col)
	put(u + 0.05, v + 0.05, u + 0.45, v + 0.65, 0.0, 0.70, col.darkened(0.15))               # drawers
	put(u + 0.55, v + 0.25, u + 1.0, v + 0.3, 0.75, 1.15, BLACK, false)                      # monitor
	put(u + 0.5, v + 0.85, u + 0.95, v + 1.3, 0.0, 0.48, DARK, false)                       # chair
	put(u + 0.5, v + 1.25, u + 0.95, v + 1.3, 0.48, 1.05, DARK, false)


func _office() -> void:
	var col := pick([WOOD, WHITE, WOOD_LIGHT, WOOD_DARK, Color(0.5, 0.5, 0.52, S.F_METAL / 255.0)])
	if W * D < 14.0:
		_desk(W / 2 - 0.7, D / 2 - 0.6, col)
		return
	var u := 0.9
	while u + 1.5 < W:
		var v := 0.9
		while v + 1.6 < D:
			_desk(u, v, col)
			v += 2.4
		u += 2.35
	put(W - 0.55, D - 0.6, W - 0.1, D - 0.1, 0.0, 1.3, STEEL)                               # filing cabinet
	put(0.1, D - 0.5, 0.55, D - 0.1, 0.0, 1.2, PLANT, false)


func _reception() -> void:
	var half := minf(1.5, W / 2 - 0.9)
	if half > 0.5 and fits(W / 2 - half, D * 0.5, W / 2 + half, D * 0.5 + 1.5):
		put(W / 2 - half, D * 0.5, W / 2 + half, D * 0.5 + 0.7, 0.0, 1.0, WOOD_DARK)          # front desk
		put(W / 2 - half - 0.04, D * 0.5 - 0.04, W / 2 + half + 0.04, D * 0.5 + 0.7, 1.0, 1.05, pick(COUNTERS), false)
		put(W / 2 - 0.4, D * 0.5 + 0.95, W / 2 + 0.1, D * 0.5 + 1.45, 0.0, 0.48, DARK, false)
	for n in int(W / 1.6):
		put(0.3 + n * 1.6, 0.15, 0.8 + n * 1.6, 0.65, 0.0, 0.45, pick(FABRICS), false)      # chairs
	put(0.1, D - 0.6, 0.6, D - 0.1, 0.0, 1.4, PLANT, false)


func _waiting() -> void:
	_reception()
	put(W / 2 - 0.5, 1.2, W / 2 + 0.5, 1.7, 0.0, 0.42, WOOD_LIGHT)                         # magazines


func _exam() -> void:
	if fits(W / 2 - 0.35, D - 1.95, W / 2 + 0.35, D - 0.05):
		put(W / 2 - 0.35, D - 1.95, W / 2 + 0.35, D - 0.05, 0.0, 0.75, OFFWHITE)              # exam table
		put(W / 2 - 0.33, D - 1.92, W / 2 + 0.33, D - 0.08, 0.75, 0.82, Color(0.55, 0.72, 0.82, S.F_LEATHER / 255.0), false)
	put(0.1, D - 2.0, 0.65, D - 0.1, 0.0, 0.9, WHITE)                                      # counter + sink
	put(0.12, D - 1.4, 0.6, D - 1.0, 0.9, 0.95, STEEL, false)
	put(W - 0.6, 0.3, W - 0.15, 0.75, 0.0, 0.5, DARK, false)                               # chair
	put(W - 0.8, 0.3, W - 0.15, 0.9, 0.0, 0.75, WOOD_LIGHT)                                # desk


func _patient() -> void:
	var beds := 2 if W > 4.2 else 1
	for n in beds:
		var cu := W * (n + 0.5) / beds
		if not fits(cu - 0.5, D - 2.25, cu + 0.5, D - 0.05):
			continue
		put(cu - 0.5, D - 2.25, cu + 0.5, D - 0.15, 0.0, 0.62, STEEL)                      # hospital bed
		put(cu - 0.46, D - 2.2, cu + 0.46, D - 0.2, 0.62, 0.72, WHITE, false)
		put(cu - 0.5, D - 0.2, cu + 0.5, D - 0.15, 0.62, 1.15, STEEL, false)
		put(cu + 0.6, D - 0.6, cu + 1.0, D - 0.15, 0.0, 0.8, OFFWHITE)                     # bedside
		put(cu - 0.9, D - 0.5, cu - 0.75, D - 0.35, 0.0, 1.7, STEEL, false)                 # IV pole
		put(cu - 0.55, D - 2.6, cu - 0.1, D - 2.3, 0.0, 0.45, Color(0.40, 0.55, 0.62, S.F_LEATHER / 255.0), false)  # visitor chair
	put(0.1, 0.2, 0.6, 1.0, 0.0, 0.9, WHITE)


func _nurse() -> void:
	put(0.5, D * 0.3, W - 0.5, D * 0.3 + 0.7, 0.0, 1.05, OFFWHITE)
	put(0.5, D * 0.3 + 0.7, 1.2, D - 0.6, 0.0, 1.05, OFFWHITE)
	for n in int((W - 1.0) / 1.5):
		put(0.8 + n * 1.5, D * 0.3 + 0.2, 1.2 + n * 1.5, D * 0.3 + 0.25, 1.05, 1.4, BLACK, false)
	put(W - 0.7, D - 0.7, W - 0.1, D - 0.1, 0.0, 1.8, STEEL)


func _classroom() -> void:
	# Board on the back wall, teacher's desk before it, rows of student desks facing it.
	put(W / 2 - 1.8, D - 0.08, W / 2 + 1.8, D - 0.03, 0.9, 2.1, BOARD_GREEN, false)
	put(W / 2 - 0.8, D - 1.6, W / 2 + 0.8, D - 0.9, 0.0, 0.76, WOOD)
	var u := 0.95
	while u + 0.65 < W - 0.9:
		var v := 0.95
		while v + 0.6 < D - 2.4:
			put(u, v + 0.25, u + 0.65, v + 0.75, 0.0, 0.74, WOOD_LIGHT)
			put(u + 0.1, v - 0.25, u + 0.55, v + 0.15, 0.0, 0.44, Color(0.2, 0.35, 0.6, S.F_PLASTIC / 255.0), false)
			v += 1.3
		u += 1.2
	put_run(0.8, 0.02, W - 0.8, 0.34, 0.0, 1.0, WOOD_LIGHT)                                 # cubbies


func _cells() -> void:
	var n := maxi(1, int(W / 2.4))
	for i in n:
		var u0 := i * W / n
		put(u0, D * 0.45, u0 + 0.06, D, 0.0, 2.4, STEEL)                                    # cell wall
		var u := u0 + 1.15                                                                  # (door left open)
		while u < u0 + W / n - 0.1:
			put(u, D * 0.45, u + 0.04, D * 0.45 + 0.04, 0.0, 2.4, DARK)                     # bars
			u += 0.15
		put(u0 + 0.2, D - 0.8, u0 + 1.9, D - 0.1, 0.0, 0.45, STEEL)                          # bunk


func _restroom() -> void:
	var n := maxi(1, int((W - 0.4) / 0.95))
	for i in mini(n, 4):
		var u0 := 0.2 + i * 0.95
		put(u0, D - 1.5, u0 + 0.05, D - 0.05, 0.1, 2.0, OFFWHITE, false)                     # stall walls
		put(u0 + 0.3, D - 0.7, u0 + 0.65, D - 0.02, 0.0, 0.42, PORCELAIN)                     # toilet
	if D > 3.0:
		put_run(0.02, 0.02, minf(W - 0.02, 2.4), 0.55, 0.0, 0.86, pick(COUNTERS))              # sinks
		put_run(0.02, 0.0, minf(W - 0.02, 2.4), 0.03, 1.0, 1.9, GLASS, false)                  # mirror


func _storage() -> void:
	for side in [0.1, W - 0.7]:
		var v := 0.8
		while v + 1.8 < D:
			if not fits(side, v, side + 0.6, v + 1.8):
				v += 0.6
				continue
			for lvl in 4:
				put(side, v, side + 0.6, v + 1.8, 0.12 + lvl * 0.7, 0.16 + lvl * 0.7, STEEL.darkened(0.1), lvl == 1)
			for lvl in 3:
				put(side + 0.05, v + 0.1, side + 0.55, v + 0.8, 0.2 + lvl * 0.7, 0.55 + lvl * 0.7, CARDBOARD, false)
				put(side + 0.05, v + 0.95, side + 0.55, v + 1.7, 0.2 + lvl * 0.7, 0.5 + lvl * 0.7, CARDBOARD.darkened(0.1), false)
			v += 2.0
	if W > 3.4 and fits(W / 2 - 0.5, D - 1.05, W / 2 + 0.5, D - 0.05):
		put(W / 2 - 0.5, D - 1.05, W / 2 + 0.5, D - 0.05, 0.0, 0.15, WOOD_LIGHT)               # pallet
		put(W / 2 - 0.45, D - 1.0, W / 2 + 0.45, D - 0.1, 0.15, 1.0, CARDBOARD)


func _locker() -> void:
	var u := 0.1
	while u + 0.4 < W:
		put(u, D - 0.5, u + 0.38, D - 0.05, 0.0, 1.8, Color(0.30, 0.42, 0.62, S.F_METAL / 255.0))
		u += 0.4
	if W > 3.0 and D > 3.0:
		put_run(0.9, D / 2 - 0.2, W - 0.9, D / 2 + 0.2, 0.0, 0.45, WOOD_LIGHT)


func _vault() -> void:
	put(0.1, D - 0.6, W - 0.1, D - 0.05, 0.0, 2.2, STEEL)
	put(W / 2 - 0.5, 0.05, W / 2 + 0.5, 0.15, 0.0, 2.0, STEEL.darkened(0.2), false)


# ------------------------------------------------------------------ shops and food

## Shelving stocked on all sides: `goods` is SHELF_GOODS or SHELF_BOOKS.
func _shelf(u0: float, v0: float, u1: float, v1: float, h: float, base: Color, goods: Color) -> void:
	put_run(u0, v0, u1, v1, 0.0, h, base)
	var row := 0.9 if goods == SHELF_GOODS else 0.32        # height of the drawn shelves
	var n := maxi(1, int((h - 0.2) / row))
	put_run(u0 - 0.03, v0 + 0.03, u1 + 0.03, v1 - 0.03, 0.14, 0.14 + n * row, goods, false)


func _hall_lockers() -> void:
	# School lockers along both walls of a corridor (cut around classroom doors and crossings).
	if W < D:
		return
	var col := pick([Color(0.20, 0.36, 0.62, S.F_METAL / 255.0), Color(0.62, 0.16, 0.14, S.F_METAL / 255.0), Color(0.30, 0.48, 0.32, S.F_METAL / 255.0)])
	put_run(0.2, 0.0, W - 0.2, 0.32, 0.0, 1.85, col)
	put_run(0.2, D - 0.32, W - 0.2, D, 0.0, 1.85, col)


func _store(grocery: bool, small: bool) -> void:
	# Checkouts by the entrance, aisles of shelving front to back, coolers on the back wall.
	var front_zone := 2.8 if small else 4.2
	var n_check := clampi(int(W / 4.0), 1, 2 if small else 8)
	for n in n_check:
		var cu := W * (n + 0.5) / n_check
		if fits(cu - 0.45, 1.0, cu + 0.45, 2.8):
			put(cu - 0.45, 1.0, cu + 0.45, 2.8, 0.0, 0.92, DARK if grocery else WOOD_DARK)
			put(cu - 0.2, 1.3, cu + 0.2, 1.6, 0.92, 1.25, BLACK, false)                         # register
	var back := 1.0
	if grocery or small:
		var u := 0.2
		while u + 1.2 < W - 0.2:
			if fits(u, D - 0.88, u + 1.2, D - 0.05):
				put(u, D - 0.85, u + 1.2, D - 0.05, 0.0, 2.1, WHITE)                           # cooler
				put(u + 0.06, D - 0.87, u + 1.14, D - 0.1, 0.18, 1.98, SHELF_GOODS, false)
			u += 1.25
		back = 1.9
	var pitch := 2.6
	var u2 := 1.0
	while u2 + 1.0 < W - 0.8:
		_shelf(u2, front_zone, u2 + 0.95, D - back - 1.4, 1.3 if small else 2.1, STEEL, SHELF_GOODS)
		u2 += pitch
	if grocery and W > 8.0:
		for n in 3:
			var cu := W * 0.2 + n * 1.8
			put(cu - 0.6, front_zone - 1.2, cu + 0.6, front_zone - 0.3, 0.0, 0.8, WOOD)       # produce
			put(cu - 0.55, front_zone - 1.15, cu + 0.55, front_zone - 0.35, 0.8, 0.95,
				pick([Color(0.3, 0.62, 0.22, S.COBBLE / 255.0), Color(0.85, 0.20, 0.15, S.COBBLE / 255.0), Color(0.95, 0.65, 0.15, S.COBBLE / 255.0)]), false)


func _dining() -> void:
	put_run(0.02, D - 1.9, W - 1.3, D - 1.3, 0.0, 1.05, WOOD_DARK)                               # counter
	put_run(0.02, D - 1.95, W - 1.3, D - 1.25, 1.05, 1.09, pick(COUNTERS), false)
	var u := 1.0
	while u < W - 0.8:
		var v := 1.4
		while v < D - 3.1:
			_table_chairs(u, v, 0.8, 0.8, 4 if rng.randf() < 0.6 else 2, WOOD, WOOD_DARK)
			v += 2.5
		u += 2.5


func _cafe() -> void:
	put(0.4, D - 1.8, W * 0.6, D - 1.15, 0.0, 1.05, WOOD)                                      # counter
	put(W * 0.6 + 0.1, D - 1.8, W * 0.6 + 1.2, D - 1.15, 0.0, 1.2, GLASS)                     # pastry case
	put(0.6, D - 1.6, 1.0, D - 1.3, 1.05, 1.45, STEEL, false)                                  # espresso machine
	put(0.2, D - 0.5, W - 0.2, D - 0.1, 1.2, 1.25, WOOD_DARK, false)                           # menu shelf
	var u := 0.9
	while u < W - 0.6:
		var v := 1.0
		while v < D - 3.0:
			_table_chairs(u, v, 0.6, 0.6, 2, WOOD_LIGHT, DARK)
			v += 1.7
		u += 1.7


func _bar() -> void:
	put_run(0.02, D - 2.05, W - 1.2, D - 1.45, 0.0, 1.05, WOOD_DARK)                           # bar
	put_run(0.02, D - 2.1, W - 1.2, D - 1.4, 1.05, 1.1, pick(COUNTERS), false)
	put_run(0.02, D - 0.42, W - 0.3, D - 0.05, 0.0, 0.9, WOOD_DARK)                            # back bar
	for n in int((W - 1.0) / 0.35):
		put(0.6 + n * 0.35, D - 0.4, 0.68 + n * 0.35, D - 0.32, 0.9, 1.2,
			pick([Color(0.3, 0.5, 0.2, S.F_PLASTIC / 255.0), Color(0.5, 0.3, 0.1, S.F_PLASTIC / 255.0), Color(0.8, 0.8, 0.7, S.F_PLASTIC / 255.0)]), false)  # bottles
	var u := 0.8
	while u < W - 1.4:
		put(u - 0.18, D - 2.6, u + 0.18, D - 2.25, 0.0, 0.75, BLACK, false)                    # stools
		u += 0.75
	u = 1.0
	while u < W - 0.8:
		var v := 1.0
		while v < D - 3.6:
			_table_chairs(u, v, 0.7, 0.7, 2, WOOD_DARK, BLACK)
			v += 1.9
		u += 2.0


func _kitchen_pro() -> void:
	put_run(0.02, D - 0.75, W - 0.02, D - 0.02, 0.0, 0.9, STEEL)                              # line
	var u := 0.3
	while u + 0.9 < W:
		put(u, D - 0.75, u + 0.8, D - 0.1, 0.9, 0.95, BLACK, false)                            # burners
		u += 1.8
	put(0.1, 0.3, 0.8, minf(D - 1.2, 3.0), 0.0, 0.9, STEEL)                                   # prep table
	put(W - 0.95, 0.2, W - 0.1, 1.1, 0.0, 2.0, STEEL)                                         # walk-in fridge door


func _seats(col: Color, altar: bool) -> void:
	# Rows facing the back wall (altar / stage), with a centre aisle.
	put(0.02, D - 3.0, W - 0.02, D - 0.02, 0.0, 0.32 if altar else 0.8, WOOD if altar else DARK)   # platform
	if altar:
		put(W / 2 - 1.0, D - 2.2, W / 2 + 1.0, D - 1.4, 0.35, 1.3, WHITE)                    # altar
		put(W / 2 - 0.06, D - 0.3, W / 2 + 0.06, D - 0.18, 1.8, 3.4, WOOD_DARK, false)       # cross
		put(W / 2 - 0.5, D - 0.3, W / 2 + 0.5, D - 0.18, 2.8, 2.92, WOOD_DARK, false)
	var aisle := 1.4
	var v := 1.6
	while v < D - 4.0:
		for side in 2:
			var u0 := 0.4 if side == 0 else W / 2 + aisle / 2
			var u1 := W / 2 - aisle / 2 if side == 0 else W - 0.4
			if u1 - u0 > 0.8:
				put_run(u0, v, u1, v + 0.45, 0.0, 0.45, col)                                 # seat
				put_run(u0, v - 0.08, u1, v, 0.0, 0.95, col.darkened(0.15), false)           # back
		v += 1.3


func _gym() -> void:
	var u := 0.5
	while u + 0.9 < W:
		put(u, D - 2.2, u + 0.8, D - 0.3, 0.0, 0.25, BLACK)                                    # treadmills
		put(u, D - 0.5, u + 0.8, D - 0.3, 0.25, 1.4, DARK, false)
		u += 1.2
	var v := 1.5
	while v < D - 3.5:
		put(0.4, v, 0.75, v + 1.2, 0.0, 0.45, Color(0.6, 0.1, 0.1, S.F_LEATHER / 255.0))         # bench
		put(1.4, v, 2.4, v + 0.3, 0.0, 1.7, STEEL)                                             # rack
		v += 2.5
	put(W * 0.5, 1.0, W - 0.5, D * 0.5, 0.0, 0.04, Color(0.2, 0.35, 0.6, S.F_LEATHER / 255.0), false)   # mats


func _library() -> void:
	var u := 0.6
	while u + 0.6 < W * 0.65:
		_shelf(u, 2.0, u + 0.5, D - 1.2, 2.1, WOOD_DARK, SHELF_BOOKS)
		u += 1.9
	var v := 1.5
	while v < D - 2.0:
		_table_chairs(W * 0.82, v, 1.4, 0.8, 4, WOOD, WOOD_DARK)
		v += 2.6
	put(0.8, 0.4, 3.0, 1.1, 0.0, 1.05, WOOD_DARK)                                            # circulation desk


func _museum() -> void:
	var u := 1.5
	while u < W - 1.0:
		var v := 2.0
		while v < D - 1.5:
			put(u - 0.4, v - 0.4, u + 0.4, v + 0.4, 0.0, 1.0, WHITE)                            # plinth
			put(u - 0.3, v - 0.3, u + 0.3, v + 0.3, 1.0, 1.6, GLASS, false)                     # case
			v += 3.0
		u += 3.0
	for n in int(W / 3.0):
		put(0.4 + n * 3.0, D - 0.1, 1.8 + n * 3.0, D - 0.05, 1.0, 2.0, pick([Color(0.70, 0.60, 0.44, S.WP_BRANCHES / 255.0), Color(0.40, 0.50, 0.64, S.MARBLE / 255.0), Color(0.62, 0.36, 0.30, S.WP_DECO / 255.0)]), false)  # paintings


func _warehouse() -> void:
	# Pallet racking rows along the depth, forklift aisles between them.
	var u := 2.0
	var h := minf(minf(6.0, _h - 0.6), maxf(2.5, (D + W) * 0.04 + 2.0))
	while u + 1.1 < W - 0.5:
		# A gap every five bays, so no aisle is a dead end.
		var v0 := 2.5
		while v0 + 2.0 < D - 1.0:
			var v1 := minf(v0 + 13.5, D - 1.0)
			put_run(u, v0, u + 1.1, v1, 0.0, 0.08, RACK_BLUE, false)
			var v := v0
			while v < v1 - 0.1:
				put(u, v, u + 0.08, v + 0.08, 0.0, h, RACK_BLUE)                                     # uprights
				put(u + 1.02, v, u + 1.1, v + 0.08, 0.0, h, RACK_BLUE)
				v += 2.7
			for lvl in int(h / 1.5):
				var z := 0.1 + lvl * 1.5
				put_run(u, v0, u + 1.1, v1, z, z + 0.1, RACK_ORANGE, lvl > 0)                           # beams
				var vv := v0 + 0.1
				while vv + 1.0 < v1:
					if rng.randf() < 0.8:
						put(u + 0.1, vv, u + 1.0, vv + 1.1, z + 0.1, z + 1.2, CARDBOARD.darkened(rng.randf() * 0.2), false)
					vv += 1.3
			v0 = v1 + 2.4
		u += 4.2
	put(1.0, 0.6, 2.2, 1.8, 0.0, 0.15, WOOD_LIGHT)                                             # pallets
	put(1.05, 0.65, 2.15, 1.75, 0.15, 1.2, CARDBOARD)
	put(W - 2.4, 0.8, W - 1.2, 3.0, 0.0, 1.0, Color(0.95, 0.75, 0.1, S.F_METAL / 255.0))         # forklift
	put(W - 2.3, 1.6, W - 1.3, 2.6, 1.0, 2.1, DARK, false)


func _barn() -> void:
	var v := 1.0
	while v + 1.2 < D:
		put(0.3, v, 1.5, v + 1.0, 0.0, 0.6, HAY)
		put(0.3, v, 1.5, v + 1.0, 0.6, 1.2, HAY.darkened(0.1))
		v += 1.6
	var u := W * 0.45
	while u + 3.0 < W:
		put(u, D - 3.0, u + 0.06, D - 0.1, 0.0, 1.3, WOOD_DARK)                                 # stalls
		u += 3.0


func _greenhouse() -> void:
	var u := 0.5
	while u + 1.0 < W:
		put(u, 1.0, u + 1.0, D - 1.0, 0.0, 0.8, WOOD_LIGHT)
		put(u + 0.05, 1.05, u + 0.95, D - 1.05, 0.8, 1.0, PLANT, false)
		u += 1.8


func _car(u: float, v: float, col: Color) -> void:
	if not fits(u - 0.02, v, u + 1.82, v + 4.5):
		return
	put(u, v, u + 1.8, v + 4.5, 0.25, 0.95, col)
	put(u + 0.12, v + 1.2, u + 1.68, v + 3.3, 0.95, 1.4, col.darkened(0.3), false)
	for c in [[u - 0.02, v + 0.6], [u + 1.62, v + 0.6], [u - 0.02, v + 3.4], [u + 1.62, v + 3.4]]:
		put(c[0], c[1], c[0] + 0.2, c[1] + 0.6, 0.0, 0.6, BLACK, false)


func _garage() -> void:
	# The car to one side, so there is a way past it.
	if W > 3.0 and D > 5.2:
		_car(0.25 if W < 5.5 else W / 2 - 0.9, 0.4, pick(CARS))
	if D > 6.6 or W > 5.5:
		put_run(0.02, D - 0.6, minf(W - 0.9, 2.4), D - 0.02, 0.0, 0.9, WOOD)                    # workbench
		put_run(0.02, D - 0.35, minf(W - 0.9, 2.4), D - 0.02, 1.3, 2.0, STEEL.darkened(0.2), false)   # shelves
	put(W - 0.45, D * 0.5, W - 0.02, D * 0.5 + 0.9, 0.0, 1.7, STEEL.darkened(0.1))


func _fire_bay() -> void:
	var u := 0.8
	while u + 2.6 < W - 2.0:
		put(u, 1.0, u + 2.5, minf(D - 1.0, 10.0), 0.3, 2.6, TRUCK_RED)                          # fire engine
		put(u + 0.1, 1.0, u + 2.4, 2.8, 2.6, 3.0, TRUCK_RED.darkened(0.2), false)
		put(u + 0.1, 2.9, u + 2.4, minf(D - 1.0, 10.0) - 0.2, 2.6, 2.75, STEEL, false)          # ladder
		u += 4.5
	var v := 0.5
	while v + 0.6 < D:
		put(W - 0.7, v, W - 0.1, v + 0.55, 0.0, 1.9, Color(0.85, 0.75, 0.2, S.F_FABRIC / 255.0))                  # gear lockers
		v += 0.6


func _auto_bay() -> void:
	var u := 0.8
	while u + 2.2 < W - 0.5:
		put(u - 0.2, 1.5, u + 0.0, 6.5, 0.0, 1.6, STEEL)                                          # lift post
		_car(u + 0.2, 1.5, pick(CARS))
		u += 3.6
	put(0.1, D - 0.7, W - 0.1, D - 0.1, 0.0, 0.9, Color(0.7, 0.1, 0.1, S.F_METAL / 255.0))                         # tool chests
	for n in 3:
		put(W - 1.0, 0.3 + n * 0.8, W - 0.3, 1.0 + n * 0.8, 0.0, 0.9, BLACK, false)             # tire stacks


func _lobby() -> void:
	put(W / 2 - 2.0, D - 2.0, W / 2 + 2.0, D - 1.3, 0.0, 1.1, WOOD_DARK)                       # ticket counter
	var v := 2.0
	while v < D - 3.0:
		put_run(1.0, v, W - 1.0, v + 0.5, 0.0, 0.45, WOOD)                                     # benches
		v += 2.0


func _bank() -> void:
	put_run(0.02, D - 2.4, W - 1.2, D - 1.7, 0.0, 1.05, WOOD_DARK)                              # teller line
	put_run(0.02, D - 2.44, W - 1.2, D - 1.66, 1.05, 1.1, pick(COUNTERS), false)
	put_run(0.02, D - 2.42, W - 1.2, D - 2.36, 1.1, 2.0, GLASS, false)
	_desk(0.4, 1.0, WOOD)
	if W > 5.0:
		_desk(W - 1.8, 1.0, WOOD)
	put(W / 2 - 0.6, 1.0, W / 2 + 0.6, 1.5, 0.0, 1.0, WOOD_LIGHT)                              # deposit slip table


func _salon() -> void:
	var u := 0.4
	while u + 0.9 < W:
		if not fits(u, D - 1.4, u + 0.9, D - 0.02):
			u += 0.5
			continue
		put(u, D - 0.12, u + 0.9, D - 0.05, 0.85, 1.9, GLASS, false)                            # mirror
		put(u, D - 0.55, u + 0.9, D - 0.1, 0.0, 0.8, WHITE)                                    # station
		put(u + 0.2, D - 1.4, u + 0.7, D - 0.9, 0.0, 0.55, BLACK)                              # chair
		u += 1.3
	put(0.4, 0.5, 2.0, 1.1, 0.0, 1.05, WHITE)                                                  # reception
	for n in mini(3, int(W / 1.0)):
		put(W - 0.8 - n * 0.9, 0.3, W - 0.2 - n * 0.9, 0.8, 0.0, 0.45, pick(FABRICS), false)
