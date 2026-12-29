class_name RoomSurvey
extends RefCounted
## What HomeFurnish has to know about a room, noted down while FloorPlanner still has it: its
## walls with the windows in them, the ways to keep clear, and which parts are really inside.
## Homes are furnished later and piece by piece from this, when the player comes near.
## All in the building's frame, in meters. Sides are numbered as in FloorPlanner.side_of().

const GRID := 0.125
const OWN_FLAT := 1000           ## rooms of a flat with several, see ApartmentRooms
## Window sizes per Facade style, as in facade.gdshaderinc: [sill, head]. Garage doors have no sill. Others: Facade.window_size().
const WINDOWS := {Facade.HOUSE: [0.85, 2.15], Facade.SHUTTERS: [0.85, 2.15], Facade.APARTMENT: [0.75, 2.2], Facade.OFFICE: [0.85, 2.55],
	Facade.PUNCHED: [0.75, 2.45], Facade.GARAGE: [0.0, 2.15], Facade.CURTAIN: [0.25, 3.0], Facade.SHOP: [0.4, 2.6], Facade.FRONT: [0.65, 2.5], Facade.SLIT: [1.0, 2.0]}

var id := -1
var role := ""
var flat := 0                    ## rooms with the same number belong to one home
var box: Rect2
var area := 0.0
var height := 3.0                ## floor to ceiling
var whole := true                ## fills its box
var walls: Array = []            ## {"side", "at" (its face), "t0", "t1", "windows": [[t0, t1, sill, head]]}
var blocked: Array = []          ## Rect2: doorways, the way in, the stairs
var flight := Rect2()             ## the stairs up or down, if they are in this room
var landings := Rect2()          ## ... with where people get on and off
var ways: Array = []             ## Rect2: the straight ways between the doors
var solid: Array = []            ## Rect2: what already stands there
var reach: RoomReach
var frame: InteriorBuilder.Frame
var level := 0                   ## 0: ground floor
var outline: Array = []          ## the outside walls around it: [from, to, into the building], in the tile
var _inside: PackedByteArray
var _nx := 0


## The room m of a storey just solved, after `furn` has worked out its ways.
static func take(furn: Furnish, m: Dictionary, ring: PackedVector2Array, look: Dictionary, level_: int, height_: float) -> RoomSurvey:
	var s := RoomSurvey.new()
	var planner := furn.planner
	s.id = m.id
	s.role = m.role
	s.flat = int(m.of) if int(m.of) >= 0 else int(m.cell)
	if int(m.get("flat", -1)) >= 0:
		s.flat = OWN_FLAT + int(m.flat)
	s.box = m.box
	s.area = m.area
	s.height = height_
	s.level = level_
	s.frame = furn.fr
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		if a.distance_to(b) > 0.05 and FloorPlanner._crosses(planner.ring[q], planner.ring[(q + 1) % ring.size()], s.box.grow(0.3)):
			var n := (b - a).normalized().orthogonal()
			s.outline.append([a, b, n if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 0.01, ring) else -n])
	s.whole = s.area > s.box.get_area() - 0.05
	s.ways = furn.ways
	s.blocked = furn._blocked.slice(0, furn._blocked.size() - s.ways.size())
	var stair := planner.stair()
	if not stair.is_empty() and planner.room_at((stair.flight as Rect2).get_center()) == s.id:
		s.flight = stair.flight
		s.landings = s.flight.grow_individual(0.7 if stair.along_x else 0.0, 0.0 if stair.along_x else 0.7, 0.7 if stair.along_x else 0.0, 0.0 if stair.along_x else 0.7)
	s.solid = furn.placed.duplicate()
	s.reach = furn.reach
	if s.whole:
		for side in 4:
			var a := 0 if side in [0, 2] else 1
			s._add_wall(planner, side, s.box.position[1 - a] if side in [0, 3] else s.box.end[1 - a], s.box.position[a], s.box.end[a])
	else:
		s._sample(planner)
		s._find_walls(planner)
	for d: Dictionary in m.doors:
		if d.get("no_wall", false):
			s._open_up(d)
	s._find_windows(ring, look)
	if level_ == 0:
		s._find_garage_doors(planner)
	return s


## Which direction is into the room from a wall on this side.
static func inward(side: int) -> Vector2:
	return [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][side]


## The strip t0..t1 along a wall, d0..d1 away from it.
static func strip(w: Dictionary, t0: float, t1: float, d0: float, d1: float) -> Rect2:
	var at: float = w.at
	match int(w.side):
		0: return Rect2(t0, at + d0, t1 - t0, d1 - d0)
		1: return Rect2(at - d1, t0, d1 - d0, t1 - t0)
		2: return Rect2(t0, at - d1, t1 - t0, d1 - d0)
	return Rect2(at + d0, t0, d1 - d0, t1 - t0)


## Where a rect is, seen from a wall: [t0, t1, nearest, farthest].
static func seen_from(w: Dictionary, r: Rect2) -> Array:
	var at: float = w.at
	match int(w.side):
		0: return [r.position.x, r.end.x, r.position.y - at, r.end.y - at]
		1: return [r.position.y, r.end.y, at - r.end.x, at - r.position.x]
		2: return [r.position.x, r.end.x, at - r.end.y, at - r.position.y]
	return [r.position.y, r.end.y, r.position.x - at, r.end.x - at]


## How far things have to move so that none of these points (in the tile, y up; from number `from` on) is outside the
## building or in its wall. Leaves, doors that stand open and the like reach a little past the place of a piece.
func push(points: PackedVector3Array, from: int) -> Vector2:
	var out := Vector2.ZERO
	for w: Array in outline:
		var a: Vector2 = w[0]
		var n: Vector2 = w[2]
		var way: Vector2 = (w[1] as Vector2) - a
		var long := way.length()
		way /= long
		var most := 0.0
		for q in range(from, points.size()):
			var rel := Vector2(points[q].x, points[q].z) - a
			var x := 0.006 - rel.dot(n)
			if x > most and x < 0.3:
				var t := rel.dot(way)
				if t > 0.0 and t < long:
					most = x
		out += n * most
	return out


## Is a rect inside the room?
func holds(r: Rect2) -> bool:
	if not box.grow(0.005).encloses(r):
		return false
	if whole:
		return true
	var nx := maxi(1, ceili(r.size.x / 0.2))
	var ny := maxi(1, ceili(r.size.y / 0.2))
	for j in ny + 1:
		for i in nx + 1:
			if not has_point(r.position + r.size * Vector2(float(i) / nx, float(j) / ny)):
				return false
	return true


func has_point(p: Vector2) -> bool:
	if whole:
		return box.has_point(p)
	var c := Vector2i(((p - box.position) / GRID).floor())
	c = c.clamp(Vector2i.ZERO, Vector2i(_nx - 1, _inside.size() / _nx - 1))
	return _inside[c.y * _nx + c.x] == 1


func _sample(planner: FloorPlanner) -> void:
	_nx = maxi(1, ceili(box.size.x / GRID))
	var ny := maxi(1, ceili(box.size.y / GRID))
	_inside.resize(_nx * ny)
	for j in ny:
		for i in _nx:
			_inside[j * _nx + i] = 1 if planner.room_at(box.position + Vector2(i + 0.5, j + 0.5) * GRID) == id else 0


## Straight walls of a room with corners cut out of it: along the planner's lines, where the room
## is on one side only.
func _find_walls(planner: FloorPlanner) -> void:
	for a in 2:
		# Walls at `line` on the other axis, running along axis a.
		var lines := planner.lines(1 - a, box.position[1 - a], box.end[1 - a])
		for line: float in lines:
			for side: int in ([0, 2] if a == 0 else [3, 1]):
				var off := 0.09 if side in [0, 3] else -0.09
				var from := NAN
				var t := box.position[a] + GRID * 0.5
				while t <= box.end[a] + GRID:
					var ok := false
					if t < box.end[a]:
						var p := Vector2()
						p[a] = t
						p[1 - a] = line + off
						var q := p
						q[1 - a] = line - off
						ok = planner.room_at(p) == id and planner.room_at(q) != id
					if ok and is_nan(from):
						from = t - GRID * 0.5
					elif not ok and not is_nan(from):
						if t - from > 0.5:
							_add_wall(planner, side, line, from, minf(t - GRID * 0.5, box.end[a]))
						from = NAN
					t += GRID


func _add_wall(planner: FloorPlanner, side: int, line: float, t0: float, t1: float) -> void:
	# Walls between rooms are 12 cm thick, with skirting; the outline is the face of an outside wall.
	var a := 0 if side in [0, 2] else 1
	var p := Vector2()
	p[a] = (t0 + t1) * 0.5
	p[1 - a] = line
	var outside := planner.room_at(p - inward(side) * 0.15) < 0
	# (An outside wall that isn't quite straight may stand a little inside the room.)
	var face := 0.02 + planner.intrusion(side, line, t0, t1) if outside else 0.078
	walls.append({"side": side, "at": line + (face if side in [0, 3] else -face), "t0": t0 + 0.08, "t1": t1 - 0.08, "windows": [], "outside": outside})


## Two parts of one big hall: nothing stands or hangs along a wall that isn't there.
func _open_up(d: Dictionary) -> void:
	var a := 0 if int(d.side) in [0, 2] else 1
	var p: Vector2 = d.p
	var from := p[a] - float(d.w) * 0.5
	var to := p[a] + float(d.w) * 0.5
	var out := []
	for w: Dictionary in walls:
		if int(w.side) != int(d.side) or absf(float(w.at) - p[1 - a]) > 0.3 or float(w.t1) < from or float(w.t0) > to:
			out.append(w)
			continue
		for part: Array in [[w.t0, from - 0.08], [to + 0.08, w.t1]]:
			if float(part[1]) - float(part[0]) > 0.5:
				var rest := w.duplicate()
				rest.t0 = part[0]
				rest.t1 = part[1]
				out.append(rest)
	walls = out


## Nothing hangs where a door for cars rolls up.
func _find_garage_doors(planner: FloorPlanner) -> void:
	for d: Dictionary in planner.doors:
		if d.get("use", "") != "garage":
			continue
		var side := FloorPlanner.side_of(d.in)
		var a := 0 if side in [0, 2] else 1
		var half := float(d.bay) * 0.5
		for wall: Dictionary in walls:
			if int(wall.side) == side and absf(float(wall.at) - d.c[1 - a]) < 0.4 and d.c[a] + half > float(wall.t0) and d.c[a] - half < float(wall.t1):
				wall.windows.append([d.c[a] - half, d.c[a] + half, 0.0, minf(d.h, height)])


func _find_windows(ring: PackedVector2Array, look: Dictionary) -> void:
	for q in ring.size():
		var w: Dictionary = look.walls[q]
		var n: int = w.n
		var style: int = w.g if level == 0 else w.u
		if n == 0 or style == Facade.NONE or level < int(w.from):
			continue
		var p0 := frame.to_f(ring[q])
		var p1 := frame.to_f(ring[(q + 1) % ring.size()])
		var e := (p1 - p0).normalized()
		if absf(e.x) < 0.98 and absf(e.y) < 0.98:
			continue
		var a := 0 if absf(e.x) > 0.7 else 1
		var bw: float = w.bw
		var real := Facade.window_size(style, bw, float(look.get("storey", Facade.STOREY)))
		var size: Array = WINDOWS.get(style, [real.y, real.z])
		var half := Facade.window_width(style, bw) * 0.5
		for wall: Dictionary in walls:
			var is_a := 0 if int(wall.side) in [0, 2] else 1
			if is_a != a:
				continue
			# (The outside wall can be a little crooked: `at` is where it reaches in farthest.)
			var off := 0.2 + absf(e[1 - a]) * (float(wall.t1) - float(wall.t0))
			for k in n:
				var c := p0 + e * (Facade.MARGIN + (k + 0.5) * bw)
				if absf(float(wall.at) - c[1 - a]) < off and c[a] + half > float(wall.t0) and c[a] - half < float(wall.t1):
					wall.windows.append([c[a] - half, c[a] + half, size[0], minf(size[1], height)])
