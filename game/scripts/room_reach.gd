class_name RoomReach
extends RefCounted
## Can you get everywhere in a room with the furniture standing in it? A grid of the room, 1 where
## a person can stand, flooded from the doorways.

const CELL := 0.25               ## size of the grid
const POCKET := 0.8              ## smaller spots don't matter (m²)
const NEAR := 0.95               ## how close somebody has to get to a thing to search it
const REACH := 0.37              ## how close to things a person gets (their radius and a bit)

var box: Rect2
var room := REACH                ## how close to furniture people walk; more is more comfortable
var points: Array = []           ## where people come in
var _mask: PackedByteArray
var _grid: PackedByteArray       ## as the last cut_off() or successful is_open() left it: 3 where people get to
var _nx := 0
var _ny := 0


## free: is this spot (well) inside the room? flight: stairs in it.
func setup(room: Rect2, whole: bool, inside: Callable, flight := Rect2()) -> void:
	box = room
	_nx = maxi(1, int(box.size.x / CELL))
	_ny = maxi(1, int(box.size.y / CELL))
	_mask = PackedByteArray()
	_mask.resize(_nx * _ny)
	if flight.size.x > 0.0:
		flight = flight.grow(REACH)
	for j in _ny:
		for i in _nx:
			var p := box.position + Vector2(i + 0.5, j + 0.5) * CELL
			var ok := p.x > box.position.x + REACH + 0.05 and p.y > box.position.y + REACH + 0.05 \
				and p.x < box.end.x - REACH - 0.05 and p.y < box.end.y - REACH - 0.05
			if ok and not whole:
				ok = inside.call(p + Vector2(0.3, 0.3)) and inside.call(p - Vector2(0.3, 0.3)) \
					and inside.call(p + Vector2(0.3, -0.3)) and inside.call(p + Vector2(-0.3, 0.3))
			if ok and flight.size.x > 0.0:
				ok = not flight.has_point(p)
			_mask[j * _nx + i] = 1 if ok else 0


## Keep farther from the walls round the corners of a room that doesn't fill its box: they are
## 6 cm thick on either side of the line, and somebody has to fit past.
func tighten(inside: Callable) -> void:
	const AWAY := 0.42
	for q in _mask.size():
		if _mask[q] == 1:
			var p := box.position + Vector2(q % _nx + 0.5, q / _nx + 0.5) * CELL
			for a in 8:
				if not inside.call(p + Vector2.from_angle(a * PI * 0.25) * AWAY):
					_mask[q] = 0
					break


## The grid with these rects in the way: 1 free, 2 furniture.
func _with(solid: Array) -> PackedByteArray:
	var g := _mask.duplicate()
	for r: Rect2 in solid:
		var a := ((r.position - box.position - Vector2(room, room)) / CELL - Vector2(0.5, 0.5)).ceil()
		var b := ((r.end - box.position + Vector2(room, room)) / CELL - Vector2(0.5, 0.5)).floor()
		for j in range(maxi(0, int(a.y)), mini(_ny - 1, int(b.y)) + 1):
			for i in range(maxi(0, int(a.x)), mini(_nx - 1, int(b.x)) + 1):
				if g[j * _nx + i] == 1:
					g[j * _nx + i] = 2
	return g


## The cell where somebody coming in at p stands, or -1.
func _cell_at(g: PackedByteArray, p: Vector2) -> int:
	var c := Vector2i(((p - box.position) / CELL).floor())
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1),
			Vector2i(1, -1), Vector2i(-1, 1)]:
		var o := c + d
		if o.x >= 0 and o.y >= 0 and o.x < _nx and o.y < _ny and g[o.y * _nx + o.x] in [1, 3]:
			return o.y * _nx + o.x
	return -1


## With these rects in the way, can you get close to every one of `must`? And, if `strict`, from
## every door to all others and everywhere else?
func is_open(solid: Array, must: Array = [], strict := true) -> bool:
	var g := _with(solid)
	for n in points.size():
		var c := _cell_at(g, points[n])
		if c >= 0 and g[c] != 3 and (n == 0 or not strict):
			_flood(g, c, 1, 3)
		elif strict and (c < 0 or g[c] != 3):
			return false
	for r: Rect2 in must:
		if not _near(g, r, NEAR):
			return false
	if strict:
		for q in g.size():
			if g[q] == 1 and _flood(g, q, 1, 4).size() * CELL * CELL > POCKET:
				return false
	_grid = g
	return true


## Is there a spot people get to this close to r?
func _near(g: PackedByteArray, r: Rect2, near: float) -> bool:
	var a := ((r.position - box.position - Vector2(near, near)) / CELL - Vector2(0.5, 0.5)).ceil()
	var b := ((r.end - box.position + Vector2(near, near)) / CELL - Vector2(0.5, 0.5)).floor()
	for j in range(maxi(0, int(a.y)), mini(_ny - 1, int(b.y)) + 1):
		for i in range(maxi(0, int(a.x)), mini(_nx - 1, int(b.x)) + 1):
			if g[j * _nx + i] == 3:
				var p := box.position + Vector2(i + 0.5, j + 0.5) * CELL
				if p.distance_squared_to(p.clamp(r.position, r.end)) < near * near:
					return true
	return false


## [area nobody can get to with these rects in the way, strips that would open it up]
func cut_off(solid: Array) -> Array:
	var g := _with(solid)
	# 3: reached
	for p: Vector2 in points:
		var from := _cell_at(g, p)
		if from >= 0 and g[from] == 1:
			_flood(g, from, 1, 3)
		elif from < 0:
			var c := Vector2i(((p - box.position) / CELL).floor())
			g[clampi(c.y, 0, _ny - 1) * _nx + clampi(c.x, 0, _nx - 1)] = 3   # walled in: open it up too
	var area := 0.0
	var strips := []
	for q in g.size():
		if g[q] == 1:
			var part := _flood(g, q, 1, 4)
			if part.size() * CELL * CELL > POCKET:
				area += part.size() * CELL * CELL
				var way := _way_out(g, part)
				if not way.is_empty():
					strips.append_array(way)
	_grid = g
	return [area, strips]


## Where people can stand, by that grid.
func spots() -> Array:
	var out := []
	for q in _grid.size():
		if _grid[q] == 3:
			out.append(box.position + Vector2(q % _nx + 0.5, q / _nx + 0.5) * CELL)
	return out


## Can somebody get this close to r, as of the last cut_off() or successful is_open()?
func can_get_to(r: Rect2, near := NEAR) -> bool:
	return _near(_grid, r, near)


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
				out.append(Rect2(box.position + Vector2(q % _nx + 0.5, q / _nx + 0.5) * CELL, Vector2.ZERO).grow(0.42))
				q = from[q]
			return out
		var x := q % _nx
		for o: int in [q - 1 if x > 0 else -1, q + 1 if x < _nx - 1 else -1, q - _nx, q + _nx]:
			if o >= 0 and o < grid.size() and grid[o] >= 2 and not from.has(o):
				from[o] = q
				queue.append(o)
	return []
