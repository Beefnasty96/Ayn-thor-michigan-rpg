class_name FloorPlanner
extends RefCounted
## Divides a storey into rooms and makes sure every room can be walked to.
##
## A layout is a list of rectangles ("cells": rooms, corridors, the stairwell) that cover the
## building's outline; later ones win where they overlap. solve() then does the rest:
##   1. moves room edges off the front door and away from the middle of windows;
##   2. cuts the cells to the footprint and merges leftovers too small to be a room;
##   3. puts a wall wherever two different rooms meet, so a wall never crosses a room;
##   4. walks out from the entrance (or the stairs) and gives every room a doorway, placed
##      only where there is standing room on both sides. A room with no such place is opened
##      up to its neighbour instead.
## Everything is in the building's frame (see InteriorBuilder.Frame), in meters.

const DOOR := 0.96            ## width of an inner doorway
const WIDE := 2.2             ## width of an opening without a door
const MIN_ROOM := 1.8         ## smaller leftovers (m²) join the room next to them
const WALK := 1.15            ## walkway beside a flight of stairs
const STAIR_W := 1.1
## Stairs: [step height, step depth, landing at both ends], roomy first. The last ones are for small houses.
const STAIRS := [[0.19, 0.27, 1.1], [0.20, 0.25, 0.95], [0.213, 0.24, 0.85]]
const ROOM_SIZE := {"house": 4.8, "office": 6.0, "commercial": 6.5, "clinic": 4.5, "police": 5.0, "hotel": 5.0, "school": 8.5}
const CORRIDOR_W := {"school": 3.0, "hospital": 2.6, "hotel": 1.9, "apartment": 1.8, "office": 1.9}
const CORRIDOR_DEPTH := {"school": 8.0, "hospital": 5.5, "hotel": 6.0, "apartment": 7.5, "office": 6.0, "clinic": 4.6,
	"police": 5.0}
const CORRIDOR_ROOM := {"school": 8.0, "hospital": 4.6, "hotel": 4.2, "apartment": 6.5, "office": 5.0, "clinic": 3.6,
	"police": 4.5}
## Up to this width there are rooms on one side of the corridor only.
const ONE_SIDE := {"school": 14.2}
## Kinds split into rooms that get a corridor once they are big enough.
const CORRIDOR_WHEN_BIG := ["office", "commercial", "clinic", "police"]
const PRIVATE := ["bathroom", "restroom", "closet", "vault", "locker", "exam", "cells", "mf_restroom", "mf_cooler", "mf_office", "am_restroom", "am_cooler", "am_office", "am_crew",
	"vv_restroom", "vv_office", "wd_restroom", "wd_vault", "wd_office", "wd_crew", "gp_restroom", "gp_armory", "gp_office", "gp_crew", "gp_loans", "gp_range", "ap_rest", "ap_store", "dl_restroom", "dl_office", "dl_finance", "cl_utility", "cl_storage", "cl_fruit", "cl_workshop", "ax_mail", "ax_laundry", "ax_junk", "ax_office", "ax_gym", "ax_club"]
## The sales floor of a big store comes in pieces like these, with nothing between them.
const ONE_HALL := ["gp_sales", "gp_hall"]
## Rooms joined by an opening instead of a door.
const OPEN_ROLES := ["living", "kitchen", "dining", "stair", "foyer", "lobby", "reception", "waiting", "hall",
	"corridor_hospital", "hp_lobby", "hp_erwait", "hp_cafe",
	"corridor_school", "sc_lobby", "sc_cafe",
	"ap_ticket", "ap_land", "ap_whole", "ap_claim", "ap_court", "ap_gates", "ap_waiting", "ap_security", "ap_shop", "ap_food", "ap_bar"]

const OPEN_PLAN := ["house"]       ## where a wall may go that would end in a window

const STEP_DEEP := 0.95        ## how far from the outside wall a wall steps aside for a window
const STUB := 0.5
const OWN_ROOMS := ["mcfatface", "mechanic", "allmart", "weed", "gunpawn", "dealer", "mall", "capitol", "stadium", "storage"]

var ring: PackedVector2Array   ## footprint
var lo := Vector2(INF, INF)
var up := Vector2(-INF, -INF)
var look: Dictionary           ## Facade.plan of the building
var doors: Array = []          ## front doors: {"c", "in", "zone", "back": not for customers}
var no_stairs: Array[Rect2] = []   ## where stairs would be in the way
var hatch := Rect2()               ## a hatch in the basement floor: no stairs on it, if there is any other place
var keep := {}                 ## the ladder to the roof on the storey just solved, see RoofAccess.choose_inside()
var rng: RandomNumberGenerator
var apt := {}                  ## what kind of apartments, see Apartments and ApartmentRooms.measure()
var room_w := 0.0              ## width of the rooms along a corridor and of the corridor (0: as usual)
var hall_w := 0.0

# The storey being solved.
var _cells: Array
var _barred: Array = []        # and those that would shut a room off
var _steps: Array = []         # corners given to the room next door: {"rect", "to"}
var _stair: Dictionary
var _xs: PackedFloat64Array
var _ys: PackedFloat64Array
var _nx := 0
var _ny := 0
var _state: PackedByteArray    # per grid cell: 0 outside, 1 whole, 2 cut by the outline
var _first: PackedInt32Array   # per grid cell: its first node
var _polys := {}               # cut grid cells: their pieces
var _parent: PackedInt32Array  # nodes, joined into rooms (union-find)
var _label: PackedInt32Array   # per node
var _area: PackedFloat32Array
var _box: Array


func _init(ring_f: PackedVector2Array, facade: Dictionary, random: RandomNumberGenerator) -> void:
	ring = ring_f
	look = facade
	rng = random
	for p in ring:
		lo = lo.min(p)
		up = up.max(p)


## bay: the width of a door for cars, 0 for others. low, high: the storeys it is on.
func add_door(c: Vector2, inward: Vector2, back := false, bay := 0.0, low := 0, high := 0) -> void:
	var side := Vector2(-inward.y, inward.x) * (0.95 if bay == 0.0 else bay * 0.5 + 0.1)
	var zone := Rect2(c - side, Vector2.ZERO)
	for p: Vector2 in [c + side, c + side + inward * 1.5, c - side + inward * 1.5]:
		zone = zone.expand(p)
	doors.append({"c": c, "in": inward, "zone": zone, "back": back, "bay": bay, "low": low, "high": high})


## Side of a frame rect a direction comes from: 0 = low y, 1 = high x, 2 = high y, 3 = low x.
static func side_of(inward: Vector2) -> int:
	if absf(inward.x) > absf(inward.y):
		return 3 if inward.x > 0 else 1
	return 0 if inward.y > 0 else 2


static func cell(rect: Rect2, role: String, front := 0, more := {}) -> Dictionary:
	var c := {"rect": rect, "role": role, "front": front, "hub": false, "as": -1, "unit": 0, "of": -1, "fixed": false}
	c.merge(more, true)
	return c


# ------------------------------------------------------------------ stairs

func rect_inside(r: Rect2) -> bool:
	var e := r.end
	var p := r.position
	for c: Vector2 in [p, Vector2(e.x, p.y), e, Vector2(p.x, e.y), r.get_center()]:
		if not Geometry2D.is_point_in_polygon(c, ring):
			return false
	for q in ring.size():
		if _crosses(ring[q], ring[(q + 1) % ring.size()], r):
			return false
	return true


## Does the segment from a to b pass through rect r?
static func _crosses(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for k in 2:
		if absf(d[k]) < 1e-6:
			if a[k] <= r.position[k] or a[k] >= r.end[k]:
				return false
		else:
			var x := (r.position[k] - a[k]) / d[k]
			var y := (r.end[k] - a[k]) / d[k]
			t0 = maxf(t0, minf(x, y))
			t1 = minf(t1, maxf(x, y))
	return t1 - t0 > 1e-5


## How far the outside wall comes in over the line at `line` that a room has on this side (see side_of()),
## between t0 and t1 along it: rooms are laid out as if walls that are nearly straight were straight.
func intrusion(side: int, line: float, t0: float, t1: float) -> float:
	var a := 0 if side in [0, 2] else 1
	var sgn := 1.0 if side in [0, 3] else -1.0
	var most := 0.0
	for q in ring.size():
		var p := ring[q]
		var d := ring[(q + 1) % ring.size()] - p
		if absf(d[a]) < absf(d[1 - a]) * 3.0:
			continue
		var f0 := clampf((t0 - p[a]) / d[a], 0.0, 1.0)
		var f1 := clampf((t1 - p[a]) / d[a], 0.0, 1.0)
		if absf(f1 - f0) * absf(d[a]) < 0.001:
			continue
		for f: float in [f0, f1]:
			var x := (p[1 - a] + d[1 - a] * f - line) * sgn
			if x < 0.3:
				most = maxf(most, x)
	return most


## The part of rect r inside the outline, as polygons; [] if that is all of it. (Rooms count as whole when
## the outline cuts off less than 3 cm.)
func trimmed(r: Rect2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for q in ring.size():
		if _crosses(ring[q], ring[(q + 1) % ring.size()], r.grow(-0.001)):
			for poly in Geometry2D.intersect_polygons(ring, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])):
				if absf(InteriorBuilder._signed_area(poly)) > 0.001:
					out.append(poly)
			break
	return out


## The part from t0 to t1 along wall w (its face `off` to the side) that is inside the outline: [from, to].
## Nothing (to = from) if all but a bit of it is outside.
func wall_inside(w: Dictionary, t0: float, t1: float, off: float) -> Array:
	var a := wall_point(w, t0, off)
	var b := wall_point(w, t1, off)
	var length := a.distance_to(b)
	if length < 0.001:
		return [t0, t1]
	var best := [t0, t1]
	var most := 0.0
	for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), ring):
		var x0 := (part[0] as Vector2).distance_to(a)
		var x1 := (part[part.size() - 1] as Vector2).distance_to(a)
		if absf(x1 - x0) > most:
			most = absf(x1 - x0)
			best = [t0 + minf(x0, x1), t0 + maxf(x0, x1)]
	# A face that runs along the outside of the outline has nobody to see it.
	if most < length * 0.25 and not Geometry2D.is_point_in_polygon((a + b) * 0.5, ring):
		return [t0, t0]
	# Otherwise only what sticks out a little.
	return [best[0] if best[0] - t0 < 0.25 else t0, best[1] if t1 - best[1] < 0.25 else t1]


static func flight_length(size: Array, storey: float) -> float:
	return ceili(storey / float(size[0])) * float(size[1])


## The stairwell for a flight in `room`: the flight hugs the side away from `open_side` (a side
## number), with a landing at both ends and a walkway beside it.
func _stairwell(room: Rect2, size: Array, storey: float, along_x: bool, open_low: bool) -> Dictionary:
	var ls := flight_length(size, storey)
	var a := 0 if along_x else 1
	var p := Vector2()
	p[a] = room.position[a] + (room.size[a] - ls) * 0.5
	p[1 - a] = room.end[1 - a] - STAIR_W if open_low else room.position[1 - a]
	var s := Vector2()
	s[a] = ls
	s[1 - a] = STAIR_W
	# Its side and its railing stay behind the outside wall, also where that isn't quite straight.
	var side := (2 if open_low else 0) if along_x else (1 if open_low else 3)
	var off := intrusion(side, room.end[1 - a] if open_low else room.position[1 - a], p[a] - 0.05, p[a] + ls + 0.05) + 0.05
	p[1 - a] += -off if open_low else off
	return {"room": room, "flight": Rect2(p, s), "along_x": along_x, "steps": ceili(storey / float(size[0])),
		"run": float(size[1]), "landing": float(size[2])}


func _on_hatch(room: Rect2) -> float:
	return 100.0 if hatch.has_area() and hatch.intersects(room) else 0.0


## A place for the stairs in a storey split into rooms: against a wall, clear of the front
## doors and of the party walls at `bounds` (frame x). {} if there is none.
func find_stairs(storey: float, bounds: Array, ideal: float) -> Dictionary:
	for size: Array in STAIRS:
		var ls := flight_length(size, storey) + 2.0 * float(size[2])
		var found := []
		for along_x: bool in [true, false]:
			var sz := Vector2(ls, STAIR_W + WALK) if along_x else Vector2(STAIR_W + WALK, ls)
			var room := up - lo - sz
			if room.x < 0.0 or room.y < 0.0:
				continue
			var pos := [[], []]
			for k in 2:
				var vals := [lo[k], up[k] - sz[k]]
				for p in ring:
					vals.append(p[k])
					vals.append(p[k] - sz[k])
				if ring.size() > 12 or room[k] > 6.0:
					for f in [0.25, 0.5, 0.75]:
						vals.append(lo[k] + room[k] * f)
				vals.sort()
				for v: float in vals:
					if v >= lo[k] - 0.001 and v <= up[k] - sz[k] + 0.001 and pos[k].size() < 26:
						if pos[k].is_empty() or v - float(pos[k][-1]) > 0.3:
							pos[k].append(v)
				# In small buildings also where its walls end between two windows.
				if ring.size() <= 12 and room[k] < 9.0:
					for q in ring.size():
						if int(look.walls[q].n) > 0 and absf(ring[(q + 1) % ring.size()][k] - ring[q][k]) > 0.8:
							for v: float in _between_windows(q, lo[k], k, 1e5):
								for x: float in [v, v - sz[k]]:
									if x >= lo[k] and x <= up[k] - sz[k] and pos[k].size() < 40 and not pos[k].any(func(o): return absf(o - x) < 0.1):
										pos[k].append(x)
			for x: float in pos[0]:
				for y: float in pos[1]:
					var r := Rect2(Vector2(x, y), sz)
					var ok := true
					for d: Dictionary in doors:
						if (d.zone as Rect2).grow(0.15).intersects(r):
							ok = false
							break
					for b: float in bounds:
						if b > r.position.x + 0.05 and b < r.end.x - 0.05:
							ok = false
					for o: Rect2 in no_stairs:
						if o.intersects(r):
							ok = false
					if not ok:
						continue
					var dist := INF
					for d: Dictionary in doors:
						dist = minf(dist, r.get_center().distance_to(d.c))
					# Best in a corner, next best flat against a wall.
					var k := 1 if along_x else 0
					var low := r.position[k] - lo[k] < 0.05
					var high := up[k] - r.end[k] < 0.05
					var ends := int(r.position[1 - k] - lo[1 - k] < 0.05) + int(up[1 - k] - r.end[1 - k] < 0.05)
					var score := absf(dist - ideal) * 0.25 - (2.5 if low or high else 0.0) - ends * 0.7 + _on_hatch(r)
					found.append([score, r, along_x, high])
		found.sort_custom(func(m, n): return m[0] < n[0])
		# Of the best places, one whose walls don't end in a window.
		var best := {}
		var best_score := INF
		var tried := 0
		for f in found:
			if tried >= 30 or float(f[0]) >= best_score:
				break
			var r: Rect2 = f[1]
			if not rect_inside(r.grow(-0.06)):
				continue
			tried += 1
			# Take in a strip too narrow to use between the stairs and the outline.
			var wide := r
			for k in 2:
				if wide.position[k] - lo[k] < 1.4:
					var e := wide.end
					wide.position[k] = lo[k]
					wide.size[k] = e[k] - lo[k]
				if up[k] - wide.end[k] < 1.4:
					wide.size[k] = up[k] - wide.position[k]
			var well := _stairwell(r, size, storey, f[2], f[3])
			var hits := 0
			for side in 4:
				# (A wall right behind the flight stays there.)
				var a := 1 if side in [0, 2] else 0
				var high := side in [1, 2]
				var behind: bool = a == (1 if f[2] else 0) and high == bool(f[3])
				hits += _widen(well, wide, a, high, 0.0 if behind else 1.3, bounds)
				wide = well.room
			var score := float(f[0]) + hits * 1.2
			if score < best_score:
				best_score = score
				best = well
		if not best.is_empty():
			return best
	return {}


## Move one side of the stairwell's room outwards, `most` meters at most, until its wall ends in no window. Gives
## `well` its room, returns how many windows are still in the way.
func _widen(well: Dictionary, room: Rect2, a: int, high: bool, most: float, bounds: Array) -> int:
	well.room = room
	var x := room.end[a] if high else room.position[a]
	if absf(x - (up[a] if high else lo[a])) < 0.05:
		return 0
	# (Right through the building: the walls of other rooms often go on along the same line.)
	var list := [[lo[1 - a], up[1 - a]]]
	var now := _windows_at(x, a, list, 0) + _windows_at(x, a, list, 1)
	if now == 0:
		return 0
	for step in range(1, int(most / 0.05) + 1):
		var to := x + step * 0.05 * (1.0 if high else -1.0)
		var left := up[a] - to if high else to - lo[a]
		var e := room.end
		var wide := room
		if left < 1.4:
			to = up[a] if high else lo[a]        # nothing useful would be left beside it
		elif _windows_at(to, a, list, 0) + _windows_at(to, a, list, 1) > 0 or _by_door(to, a, [[room.position[1 - a], room.end[1 - a]]]):
			continue
		if high:
			wide.size[a] = to - room.position[a]
		else:
			wide.position[a] = to
			wide.size[a] = e[a] - to
		if a == 0 and bounds.any(func(b): return b > wide.position.x + 0.05 and b < wide.end.x - 0.05):
			break
		if no_stairs.any(func(o): return o.intersects(wide)) or doors.any(func(d): return (d.zone as Rect2).grow(0.15).intersects(wide)):
			break
		well.room = wide
		return 0
	return now


# ------------------------------------------------------------------ layouts

## Rooms made by halving the region again and again. The stairwell (if any) is one of them.
func rooms_layout(kind: String, region: Rect2, front: int, stair: Dictionary, unit := 0) -> Array:
	var max_room: float = ROOM_SIZE.get(kind, 6.0)
	if kind == "house" and region.get_area() > 400.0:
		max_room = 6.0
	var out := []
	var todo := [region]
	while not todo.is_empty() and out.size() + todo.size() < 160:
		var r: Rect2 = todo.pop_back()
		var cut := []   # [axis, position]
		if not stair.is_empty() and (stair.room as Rect2).grow(-0.1).intersects(r):
			# Cut along the stairwell's sides until it stands alone.
			var s: Rect2 = stair.room
			var best := -INF
			for a in 2:
				for at: float in [s.position[a], s.end[a]]:
					if at - r.position[a] < 0.75 or r.end[a] - at < 0.75:
						continue
					var rest := at - r.position[a] if at <= s.position[a] + 0.01 else r.end[a] - at
					var score := minf(rest, 5.0) + (minf(r.size[1 - a], 6.0) if rest > 2.0 else 0.0)
					if _by_door(at, a, [[r.position[1 - a], r.end[1 - a]]]):
						score -= 50.0
					if score > best:
						best = score
						cut = [a, at]
			if cut.is_empty():
				continue   # it is the stairwell: added by the caller
		else:
			var a := 0 if r.size.x >= r.size.y else 1
			if r.size[a] > max_room and r.size[a] >= 5.0:
				cut = [a, r.position[a] + r.size[a] * rng.randf_range(0.40, 0.60)]
		if cut.is_empty():
			out.append(cell(r, "", front, {"unit": unit, "auto": kind}))
			continue
		var k: int = cut[0]
		var one := r
		one.size[k] = float(cut[1]) - r.position[k]
		var two := r
		two.position[k] = cut[1]
		two.size[k] = r.end[k] - float(cut[1])
		todo.append(two)
		todo.append(one)
	for r: Rect2 in todo:
		out.append(cell(r, "", front, {"unit": unit, "auto": kind}))
	return out


## Upstairs in a house or above a shop: a hall past the stairs with rooms along it.
func landing_layout(kind: String, stair: Dictionary) -> Array:
	var region := Rect2(lo, up - lo)
	var s: Rect2 = stair.room
	var a := 0 if stair.along_x else 1
	var c := 1 - a
	var max_room: float = minf(ROOM_SIZE.get(kind, 6.0), 5.0)
	var sides := []
	if s.position[c] - lo[c] > 1.6:
		sides.append([lo[c], s.position[c]])
	if up[c] - s.end[c] > 1.6:
		sides.append([s.end[c], up[c]])
	for sd in sides:
		if float(sd[1]) - float(sd[0]) > 2.0 * max_room:
			return rooms_layout(kind, region, 0, stair)   # too deep for one row of rooms
	var out := []
	var h0 := s.position[a]
	var h1 := s.end[a]
	for sd in sides:
		var length := region.size[a]
		var n := maxi(1, roundi(length / max_room))
		for i in n:
			var r := Rect2()
			r.position[a] = lo[a] + length * i / n
			r.size[a] = length / n
			r.position[c] = sd[0]
			r.size[c] = float(sd[1]) - float(sd[0])
			out.append(cell(r, "", 0, {"auto": kind}))
		if n > 1:
			# The hall reaches the first and the last room.
			h0 = minf(h0, lo[a] + length / n - 1.4)
			h1 = maxf(h1, up[a] - length / n + 1.4)
	h0 = maxf(h0, lo[a])
	h1 = minf(h1, up[a])
	if h0 - lo[a] < 1.7:
		h0 = lo[a]
	if up[a] - h1 < 1.7:
		h1 = up[a]
	# The walls at its ends: not in a window either.
	var across := [[s.position[c], s.end[c]]]
	for step in range(1, 27):
		if h0 > lo[a] and _windows_at(h0, a, across, 1) > 0:
			h0 = h0 - 0.05 if h0 - lo[a] >= 1.75 else lo[a]
		if h1 < up[a] and _windows_at(h1, a, across, 1) > 0:
			h1 = h1 + 0.05 if up[a] - h1 >= 1.75 else up[a]
	for e in [[lo[a], h0], [h1, up[a]]]:
		if float(e[1]) - float(e[0]) > 0.1:
			var r := s
			r.position[a] = e[0]
			r.size[a] = float(e[1]) - float(e[0])
			out.append(cell(r, "", 0, {"auto": kind}))
	var hall := s
	hall.position[a] = h0
	hall.size[a] = h1 - h0
	stair["hall"] = hall
	return out


## One big room, with a row of back rooms behind it when it is deep enough.
func hall_layout(role: String, backs: Array, region: Rect2, front: int, door: Vector2, stair: Dictionary, unit := 0) -> Array:
	var out := [cell(region, role, front, {"unit": unit, "hub": true})]
	var a := 1 if front in [0, 2] else 0        # axis from the entrance to the back
	var depth := region.size[a]
	var width := region.size[1 - a]
	# Room left in front of the entrance (the door may sit in a notch, not on the outline's edge).
	var from_low := front == 0 or front == 3
	var ahead := region.end[a] - door[a] if from_low else door[a] - region.position[a]
	if backs.is_empty() or ahead < 13.0 or width < 6.0:
		return out
	var bd := clampf(depth * 0.22, 3.0, 6.0)
	if not stair.is_empty() and (stair.room as Rect2).intersects(region):
		# Line the back rooms up with the stairwell when that is close.
		var s: Rect2 = stair.room
		var sd := region.end[a] - s.position[a] if from_low else s.end[a] - region.position[a]
		if sd > 2.8 and sd < 7.5:
			bd = sd
	var n := clampi(int(width / 4.5), 1, backs.size())
	for i in n:
		var r := Rect2()
		r.position[a] = region.end[a] - bd if from_low else region.position[a]
		r.size[a] = bd
		r.position[1 - a] = region.position[1 - a] + width * i / n
		r.size[1 - a] = width / n
		out.append(cell(r, backs[i], front, {"unit": unit}))
	return out


static func corridor_fits(size: Vector2) -> bool:
	return size.y >= 8.5 and size.x >= 11.0


## Rooms on both sides of corridors along the building, joined by a cross corridor from the
## entrance. With storey > 0 a stairwell takes the place of one of the rooms; {} if none fits.
func corridor_layout(kind: String, front: int, door: Vector2, storey: float, bounds: Array) -> Dictionary:
	var region := Rect2(lo, up - lo)
	var wide: float = room_w if room_w > 0.0 else float(CORRIDOR_ROOM.get(kind, 5.0))
	var room_d: float = CORRIDOR_DEPTH.get(kind, 6.0)
	var cw: float = hall_w if hall_w > 0.0 else float(CORRIDOR_W.get(kind, 1.9))
	var nb := maxi(1, roundi(region.size.y / (2.0 * room_d + cw)))
	var band_h := region.size.y / nb
	var out := [cell(region, "corridor_" + kind, front, {"hub": true})]
	# Corridors: one per band, level with the entrance when that is at the end of the building.
	var mids := []
	for bi in nb:
		var y0 := region.position.y + bi * band_h
		var c0 := y0 + (band_h - cw) * 0.5
		var one_side := nb == 1 and band_h < float(ONE_SIDE.get(kind, 0.0))
		if one_side:
			c0 = y0 if _lean() >= 0.0 else y0 + band_h - cw
		elif front in [1, 3] and door.y >= y0 and door.y <= y0 + band_h:
			c0 = clampf(door.y - cw * 0.5, y0, y0 + band_h - cw)
			if c0 - y0 < 1.7:
				c0 = y0
			elif y0 + band_h - cw - c0 < 1.7:
				c0 = y0 + band_h - cw
		mids.append([y0, c0, c0 + cw, y0 + band_h])
	var end_hall := front in [1, 3] and nb == 1 and band_h < float(ONE_SIDE.get(kind, 0.0)) and (door.y < float(mids[0][1]) + 0.7 or door.y > float(mids[0][2]) - 0.7)
	if front in [1, 3] and not end_hall:
		for m in mids:
			# A corner door: widen the corridor to take it in.
			if door.y >= float(m[0]) and door.y <= float(m[3]):
				if float(m[1]) == float(m[0]) and door.y + 0.9 > float(m[2]):
					m[2] = door.y + 0.9
				if float(m[2]) == float(m[3]) and door.y - 0.9 < float(m[1]):
					m[1] = door.y - 0.9
	var cross := Rect2()
	if front in [0, 2] or nb > 1:
		var cx := door.x if front in [0, 2] else region.get_center().x
		var half := maxf(cw * 0.5, 1.05)
		var x0 := cx - half
		var x1 := cx + half
		if x0 - region.position.x < 2.4:
			x0 = region.position.x
		if region.end.x - x1 < 2.4:
			x1 = region.end.x
		var y0: float = mids[0][1]
		var y1: float = mids[nb - 1][2]
		if front == 0:
			y0 = region.position.y
		elif front == 2:
			y1 = region.end.y
		cross = Rect2(Vector2(x0, y0), Vector2(x1 - x0, y1 - y0))
	if end_hall:
		# The door is at the end but not on the corridor's side: a hall across the building leads to it.
		cross = Rect2(region.position.x if front == 3 else region.end.x - cw, region.position.y, cw, region.size.y)
	# Rows of rooms: [x0, x1, y0, y1, side the corridor is on (0 low y, 2 high y)]
	var rows := []
	for bi in nb:
		var m: Array = mids[bi]
		for side in 2:
			var ry0: float = m[0] if side == 0 else m[2]
			var ry1: float = m[1] if side == 0 else m[3]
			if ry1 - ry0 < 1.3:
				continue
			var crossed := cross.size.x > 0.0 and cross.position.y < ry1 - 0.1 and cross.end.y > ry0 + 0.1
			if crossed:
				rows.append([region.position.x, cross.position.x, ry0, ry1, 2 if side == 0 else 0])
				rows.append([cross.end.x, region.end.x, ry0, ry1, 2 if side == 0 else 0])
			else:
				rows.append([region.position.x, region.end.x, ry0, ry1, 2 if side == 0 else 0])
	rows = rows.filter(func(w): return float(w[1]) - float(w[0]) > 1.3)
	var stair := {}
	if storey > 0.0:
		stair = _corridor_stairs(rows, storey, door, bounds)
		if stair.is_empty():
			return {}
	var count := 0
	for row in rows:
		var spans := [[row[0], row[1]]]
		if not stair.is_empty():
			var s: Rect2 = stair.room
			if s.position.y < float(row[3]) - 0.1 and s.end.y > float(row[2]) + 0.1:
				spans = InteriorBuilder._cut(spans, s.position.x, s.end.x)
		for sp in spans:
			var length := float(sp[1]) - float(sp[0])
			var n := maxi(1, roundi(length / wide))
			for i in n:
				var r := Rect2(Vector2(float(sp[0]) + length * i / n, row[2]), Vector2(length / n, float(row[3]) - float(row[2])))
				out.append(cell(r, "", row[4], {"n": count}))
				count += 1
	for bi in nb:
		var m: Array = mids[bi]
		out.append(cell(Rect2(Vector2(region.position.x, m[1]), Vector2(region.size.x, float(m[2]) - float(m[1]))),
			"corridor_" + kind, 0, {"hub": true, "as": 0, "fixed": true}))
	if cross.size.x > 0.0:
		out.append(cell(cross, "corridor_" + kind, front, {"hub": true, "as": 0, "fixed": true, "cross": true}))
	return {"cells": out, "stair": stair, "count": count}


## On which side most ways in are: more than 0 for the one with low y.
func _lean() -> float:
	var out := 0.0
	for d: Dictionary in doors:
		if absf(d.in.y) > 0.7:
			out += signf(d.in.y) * (1.0 if d.has("link") else 2.5)
	return out


## The stairwell among the rooms of a corridor: across the row when that is deep enough.
func _corridor_stairs(rows: Array, storey: float, door: Vector2, bounds: Array) -> Dictionary:
	for size: Array in STAIRS:
		var ls := flight_length(size, storey) + 2.0 * float(size[2])
		var found := []
		for row in rows:
			var depth := float(row[3]) - float(row[2])
			for along_x: bool in [false, true]:
				var w := ls if along_x else STAIR_W + WALK
				if depth < (STAIR_W + WALK if along_x else ls) or float(row[1]) - float(row[0]) < w:
					continue
				var x0 := float(row[0])
				var x1 := float(row[1]) - w
				var xs := [x0, x1]
				for k in range(1, 20):
					var x := x0 + 2.5 * k
					if x > x1 - 2.0:
						break
					xs.append(x)
				for b: float in bounds:
					xs.append(b)
					xs.append(b - w)
				# And with either side between two windows.
				var over := [[row[2], row[3]]]
				for x: float in xs.duplicate():
					for side: float in [0.0, w]:
						if _windows_at(x + side, 0, over, 0) > 0:
							for q: int in _walls_near(x + side, 0):
								for v: float in _between_windows(q, x + side, 0, 2.0):
									xs.append(v - side)
				for x: float in xs:
					if x < x0 or x > x1:
						continue
					var r := Rect2(Vector2(x, row[2]), Vector2(w, depth))
					var ok := true
					for d: Dictionary in doors:
						if d.get("use", "") != "balcony" and (d.zone as Rect2).grow(0.1).intersects(r):
							ok = false
					for b: float in bounds:
						if b > x + 0.05 and b < x + w - 0.05:
							ok = false
					if ok:
						var score := r.get_center().distance_to(door) * 0.15 + (3.0 if along_x else 0.0)
						score += (0.0 if x == x0 or x == x1 else 1.0) + _on_hatch(r)
						score += 2.5 * (_windows_at(x, 0, over, 0) + _windows_at(x + w, 0, over, 0))
						# Rather not where a balcony is: that would be nobody's.
						for d: Dictionary in doors:
							if d.get("use", "") == "balcony" and (d.zone as Rect2).intersects(r):
								score += 8.0
						found.append([score, r, along_x, int(row[4])])
		found.sort_custom(func(m, n): return m[0] < n[0])
		for f in found:
			if rect_inside((f[1] as Rect2).grow(-0.06)):
				# The flight stays off the corridor, or on the side wall when it runs across.
				var open_low: bool = int(f[3]) == 0
				return _stairwell(f[1], size, storey, f[2], open_low if f[2] else false)
	return {}


# ------------------------------------------------------------------ solving a storey

## Turn `cells` into rooms, walls and doorways. `starts`: points people come in from.
## level: 0 on the ground floor, -1 in a basement.
## Returns {"rooms": [...], "walls": [...]} (see _rooms and _walls); room_at() then tells
## which room a point is in, until the next solve().
func solve(cells: Array, stair: Dictionary, starts: Array, level: int) -> Dictionary:
	_cells = cells.duplicate()
	_stair = stair
	if not stair.is_empty():
		var hall: Rect2 = stair.hall if level > 0 and stair.has("hall") else stair.room
		var unit := 0
		for c in cells:
			if (c.rect as Rect2).has_point((stair.flight as Rect2).get_center()):
				unit = c.unit
		if level < 0:
			# In a basement the stairs come down in the big room (the first cell).
			_cells.append(cell(stair.room, cells[0].role, 0, {"hub": true, "fixed": true, "as": 0}))
		elif hall != stair.room:
			_cells.append(cell(hall, "stair", 0, {"hub": true, "fixed": true, "unit": unit}))
			_cells.append(cell(stair.room, "stair", 0, {"hub": true, "fixed": true, "as": _cells.size() - 1, "unit": unit}))
		else:
			_cells.append(cell(stair.room, "stair", 0, {"hub": true, "fixed": true, "unit": unit}))
	_settle(0, level)
	_settle(1, level)
	_steps = []
	var dice := rng.state if rng != null else 0
	var out := _divide(starts, level)
	if level < 0 or String(look.get("kind", "")) in OWN_ROOMS:
		return out
	# Walls that still end in a window step aside to the post beside it.
	var closed := _shut(out)
	_barred = []
	for turn in 10:
		var before := _steps.duplicate()
		if not _step_aside(out.walls, level):
			break
		# A step that shuts a room off is left out, and the wall tries the other side.
		var todo := [_steps.slice(before.size())]
		_steps = before
		while not todo.is_empty():
			var some: Array = todo.pop_front()
			_steps = before + some
			rng.state = dice
			out = _divide(starts, level)
			if _shut(out) <= closed + 0.3:
				before = _steps
			elif some.size() == 1:
				_barred.append(some[0].rect)
			else:
				todo.push_front(some.slice(some.size() / 2))
				todo.push_front(some.slice(0, some.size() / 2))
		if _steps.size() != before.size():
			_steps = before
			rng.state = dice
			out = _divide(starts, level)
	# A stub of a wall in a corner of the outline, with a window beside it: left out, nobody fits through there.
	for w: Dictionary in out.walls:
		if float(w.t1) - float(w.t0) < STUB and w.gaps.is_empty() \
				and (_window_wall(wall_point(w, w.t0, 0.0), level) >= 0 or _window_wall(wall_point(w, w.t1, 0.0), level) >= 0):
			w.gaps.append({"t": (float(w.t0) + float(w.t1)) * 0.5, "w": float(w.t1) - float(w.t0), "kind": "none"})
	return out


func _divide(starts: Array, level: int) -> Dictionary:
	_grid()
	var lines := _join()
	var given := {}
	for step: Dictionary in _steps:
		var to := room_at(step.to)
		for k in _state.size():
			if to >= 0 and _state[k] != 0 and (step.rect as Rect2).has_point(_rect(k % _nx, k / _nx).get_center()):
				given[k] = to
	for k: int in given:
		for n in (1 if _state[k] == 1 else (_polys[k] as Array).size()):
			_union(given[k], _first[k] + n)
	_absorb(lines)
	if level >= 0 and String(look.get("kind", "")) in OPEN_PLAN and not look.finish.has("trailer"):
		_free_windows(lines, level)
	return _connect(_runs(lines), starts, level)


## How many square meters of a storey nobody can get to (without slivers along the outline).
static func _shut(solved: Dictionary) -> float:
	var out := 0.0
	for m: Dictionary in solved.rooms.values():
		var long := maxf(m.box.size.x, m.box.size.y)
		out += float(m.area) if int(m.depth) < 0 and float(m.area) > 0.4 * long else 0.0
	return out


## For every wall that ends in a window: its last meter goes to the nearest place between two windows, by giving
## the corner there to the room on the other side. True if there was one.
func _step_aside(walls: Array, level: int) -> bool:
	var found := false
	for w: Dictionary in walls:
		var long := float(w.t1) - float(w.t0)
		if w.gaps.any(func(g): return g.kind == "none") or long < STUB:
			continue
		for high: bool in [false, true]:
			var t: float = w.t1 if high else w.t0
			var p := wall_point(w, t, 0.0)
			var q := _window_wall(p, level)
			if q < 0:
				continue
			var a: int = w.axis
			var e := (ring[(q + 1) % ring.size()] - ring[q]).normalized()
			if absf(e[a]) < 0.5:
				continue
			var tries := []       # [to where, how deep]
			var corners := [minf(ring[q][a], ring[(q + 1) % ring.size()][a]), maxf(ring[q][a], ring[(q + 1) % ring.size()][a])]
			for x: float in _between_windows(q, p[a], a, float(look.walls[q].bw) + 0.1):
				var corner: float = corners[1] if x > p[a] else corners[0]
				if absf(corner - x) < 0.9:
					# Too little left there: all the way round the corner, where the other wall has no window yet.
					tries.append([corner, Facade.MARGIN - 0.09])
				else:
					tries.append([x, STEP_DEEP])
			tries.sort_custom(func(m, n): return absf(m[0] - p[a]) < absf(n[0] - p[a]))
			for k in tries.size() * 3:             # beside other steps, then over them, then right at the window
				var x: float = tries[k % tries.size()][0]
				var deep := minf(tries[k % tries.size()][1] if k < tries.size() * 2 else 0.3, float(w.t1) - float(w.t0))
				var past := absf((x - p[a]) * e[1 - a] / e[a]) + 0.02       # the outline may be slanted
				var r := Rect2()
				r.position[a] = minf(x, p[a])
				r.size[a] = absf(x - p[a])
				r.position[1 - a] = t - deep if high else t - past
				r.size[1 - a] = deep + past
				if r.size[a] < 0.01 or _barred.any(func(o): return (o as Rect2).is_equal_approx(r)) or k < tries.size() and _steps.any(func(o): return (o.rect as Rect2).intersects(r)):
					continue
				if not _stair.is_empty() and (_stair.flight as Rect2).grow(0.02).intersects(r):
					continue
				if doors.any(func(d): return (level == 0 or int(d.high) > 0) and (d.zone as Rect2).intersects(r)) and level >= 0:
					continue
				# To the room on the side the wall moves away from.
				var to := wall_point(w, t - deep - 0.1 if high else t + deep + 0.1, -0.1 if x > p[a] else 0.1)
				if room_at(to) != int(w.ra if x > p[a] else w.rb):
					to = wall_point(w, t - deep * 0.5 if high else t + deep * 0.5, -0.1 if x > p[a] else 0.1)
				if room_at(to) < 0:
					continue
				_steps.append({"rect": r, "to": to})
				var of: Dictionary = _cells[_label[room_at(to)]]
				_cells.append(cell(r, of.role, 0, {"unit": of.unit, "flat": of.get("flat", -1), "entry": of.get("entry", false)}))
				found = true
				break
	return found


## Move room edges along one axis: onto a corridor, stair or outline close by, else off the
## front doors and window openings.
func _settle(a: int, level: int) -> void:
	var fixed := [[lo[a], -INF, INF], [up[a], -INF, INF]]   # [coordinate, from, to]
	for c in _cells:
		if c.fixed:
			var r: Rect2 = c.rect
			for v: float in [r.position[a], r.end[a]]:
				fixed.append([v, r.position[1 - a] - 0.1, r.end[1 - a] + 0.1])
	var spans := {}
	for c in _cells:
		var r: Rect2 = c.rect
		for v: float in [r.position[a], r.end[a]]:
			var key := snappedf(v, 0.001)
			if not spans.has(key):
				spans[key] = []
			spans[key].append([r.position[1 - a], r.end[1 - a]])
	var to := {}
	var placed := fixed.duplicate()
	var keys := spans.keys()
	keys.sort()
	for key: float in keys:
		var near := INF
		for f in fixed:
			if absf(float(f[0]) - key) < absf(near - key) and _overlaps(spans[key], f[1], f[2]):
				near = f[0]
		if absf(near - key) < 0.8 and not (level >= 0 and _by_door(near, a, spans[key], level)):
			to[key] = near
			continue
		var best := key
		var best_cost := INF
		var walls := _walls_near(key, a)
		var close := placed.filter(func(f): return absf(float(f[0]) - key) < 2.6 and _overlaps(spans[key], f[1], f[2]))
		var tries := []
		for step in 25:
			tries.append(key + (step + 1) / 2 * 0.15 * (1.0 if step % 2 == 0 else -1.0))
		for q: int in walls:
			tries.append_array(_between_windows(q, key, a, 1.8))
		# Or give up the narrow room there.
		var give_up := close.map(func(f): return float(f[0])).filter(func(v): return absf(v - key) < 1.5)
		tries.append_array(give_up)
		tries.sort_custom(func(m, n): return absf(m - key) < absf(n - key))
		for x: float in tries:
			var cost := absf(x - key)
			if cost >= best_cost:
				break
			var same := x in give_up
			if same:
				cost += 2.5
			for f in close:
				if not same and absf(x - float(f[0])) < minf(1.3, absf(key - float(f[0])) - 0.01):
					cost += 20.0
			if level >= 0 and _by_door(x, a, spans[key], level):
				cost += 50.0
			for q: int in walls:
				if _hits_window(q, x, a, spans[key], level):
					cost += 6.0
			if cost < best_cost:
				best_cost = cost
				best = x
		to[key] = best
		for sp in spans[key]:
			placed.append([best, float(sp[0]) - 0.1, float(sp[1]) + 0.1])
	for c in _cells:
		var r: Rect2 = c.rect
		var p: float = to[snappedf(r.position[a], 0.001)]
		var e: float = to[snappedf(r.end[a], 0.001)]
		r.position[a] = p
		r.size[a] = maxf(e - p, 0.0)
		c.rect = r


## Would a wall at coordinate x (axis a, along the stretches in `list`) end at a front door?
func _by_door(x: float, a: int, list: Array, level := 0) -> bool:
	for d: Dictionary in doors:
		if (int(d.low) > 0) if level == 0 else (int(d.high) == 0):      # (1 stands for every floor above the first)
			continue
		var z: Rect2 = d.zone
		if x > z.position[a] - 0.05 and x < z.end[a] + 0.05 and _overlaps(list, z.position[1 - a], z.end[1 - a]):
			return true
	return false


static func _overlaps(list: Array, a: float, b: float) -> bool:
	for s in list:
		if float(s[0]) < b and float(s[1]) > a:
			return true
	return false


func _walls_near(x: float, a: int) -> Array:
	var out := []
	for q in ring.size():
		var p := ring[q][a]
		var n := ring[(q + 1) % ring.size()][a]
		if absf(n - p) > 0.8 and minf(p, n) < x + 1.3 and maxf(p, n) > x - 1.3 and int(look.walls[q].n) > 0:
			out.append(q)
	return out


## Would a wall at coordinate x (axis a) end in the middle of a window of outside wall q?
func _hits_window(q: int, x: float, a: int, list: Array, level: int) -> bool:
	var p := ring[q]
	var n := ring[(q + 1) % ring.size()]
	var t := (x - p[a]) / (n[a] - p[a])
	if t <= 0.0 or t >= 1.0 or not _overlaps(list, lerpf(p[1 - a], n[1 - a], t) - 0.3, lerpf(p[1 - a], n[1 - a], t) + 0.3):
		return false
	var w: Dictionary = look.walls[q]
	var style: int = w.g if level == 0 else w.u
	var bay := (t * float(w.seg) - Facade.MARGIN) / float(w.bw)
	if style == Facade.NONE or bay < 0.0 or bay >= float(w.n) or (0 if level == 0 else int(look.floors) - 1) < int(w.from):
		return false
	# (Between shop windows there is hardly more room than a wall is wide.)
	var width := Facade.window_width(style, w.bw)
	return absf(bay - floorf(bay) - 0.5) * float(w.bw) < width * 0.5 + minf(0.08, (float(w.bw) - width) * 0.5 - 0.01)


## How many windows a wall at coordinate x (axis a) along the stretches in `list` ends in.
func _windows_at(x: float, a: int, list: Array, level: int) -> int:
	if level > int(look.floors) - 1:
		return 0
	return _walls_near(x, a).filter(func(q): return _hits_window(q, x, a, list, level)).size()


## Coordinates on axis a, up to `most` meters from x, that are right in the middle between two windows of outside wall q.
func _between_windows(q: int, x: float, a: int, most: float) -> Array:
	var p := ring[q][a]
	var d := ring[(q + 1) % ring.size()][a] - p
	var w: Dictionary = look.walls[q]
	var out := []
	for k in int(w.n) + 1:
		var v := p + d * (Facade.MARGIN + k * float(w.bw)) / float(w.seg)
		if absf(v - x) < most:
			out.append(v)
	return out


static func _lines(vals: Array) -> PackedFloat64Array:
	vals.sort()
	var out := PackedFloat64Array()
	for v: float in vals:
		if out.is_empty() or v - out[out.size() - 1] > 0.004:
			out.append(v)
	return out


static func _index(list: PackedFloat64Array, v: float) -> int:
	return clampi(list.bsearch(v - 0.005), 0, list.size() - 1)


func _grid() -> void:
	var vx := []
	var vy := []
	for c in _cells:
		var r: Rect2 = c.rect
		vx.append_array([r.position.x, r.end.x])
		vy.append_array([r.position.y, r.end.y])
	if not _stair.is_empty():
		var f: Rect2 = _stair.flight
		vx.append_array([f.position.x, f.end.x])
		vy.append_array([f.position.y, f.end.y])
	_xs = _lines(vx)
	_ys = _lines(vy)
	_nx = _xs.size() - 1
	_ny = _ys.size() - 1
	var lab := PackedInt32Array()
	lab.resize(_nx * _ny)
	for ci in _cells.size():
		var r: Rect2 = _cells[ci].rect
		if r.size.x < 0.01 or r.size.y < 0.01:
			continue
		var id: int = _cells[ci]["as"] if int(_cells[ci]["as"]) >= 0 else ci
		var i1 := _index(_xs, r.end.x)
		for j in range(_index(_ys, r.position.y), _index(_ys, r.end.y)):
			for i in range(_index(_xs, r.position.x), i1):
				lab[j * _nx + i] = id
	# Which grid cells does the outline cut?
	var cut := {}
	for q in ring.size():
		var a := ring[q]
		var b := ring[(q + 1) % ring.size()]
		var p := a.min(b)
		var e := a.max(b)
		for j in range(maxi(0, _index(_ys, p.y) - 1), mini(_ny, _index(_ys, e.y) + 1)):
			for i in range(maxi(0, _index(_xs, p.x) - 1), mini(_nx, _index(_xs, e.x) + 1)):
				if not cut.has(j * _nx + i) and _crosses(a, b, _rect(i, j).grow(-0.03)):
					cut[j * _nx + i] = true
	_state = PackedByteArray()
	_state.resize(_nx * _ny)
	_first = PackedInt32Array()
	_first.resize(_nx * _ny)
	_polys = {}
	_parent = PackedInt32Array()
	_label = PackedInt32Array()
	_area = PackedFloat32Array()
	_box = []
	for j in _ny:
		for i in _nx:
			var k := j * _nx + i
			var r := _rect(i, j)
			_first[k] = _parent.size()
			if not cut.has(k):
				if Geometry2D.is_point_in_polygon(r.get_center(), ring):
					_state[k] = 1
					_node(lab[k], r.get_area(), r)
				continue
			var parts := []
			for poly in Geometry2D.intersect_polygons(ring, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y),
					r.end, Vector2(r.position.x, r.end.y)])):
				var area := absf(InteriorBuilder._signed_area(poly))
				if area > minf(0.02, 0.4 * minf(r.size.x, r.size.y)):       # (a strip a finger wide still joins the rooms beside it)
					parts.append(poly)
					var box := Rect2(poly[0], Vector2.ZERO)
					for p in poly:
						box = box.expand(p)
					_node(lab[k], area, box)
			if not parts.is_empty():
				_state[k] = 2
				_polys[k] = parts


func _rect(i: int, j: int) -> Rect2:
	return Rect2(_xs[i], _ys[j], _xs[i + 1] - _xs[i], _ys[j + 1] - _ys[j])


func _node(label: int, area: float, box: Rect2) -> void:
	_parent.append(_parent.size())
	_label.append(label)
	_area.append(area)
	_box.append(box)


func _find(n: int) -> int:
	while _parent[n] != n:
		_parent[n] = _parent[_parent[n]]
		n = _parent[n]
	return n


## Put node b's room into node a's.
func _union(a: int, b: int) -> void:
	a = _find(a)
	b = _find(b)
	if a == b:
		return
	_parent[b] = a
	_area[a] += _area[b]
	_box[a] = (_box[a] as Rect2).merge(_box[b])


func _node_at(k: int, p: Vector2) -> int:
	if _state[k] == 1:
		return _first[k]
	if _state[k] == 2:
		var parts: Array = _polys[k]
		for n in parts.size():
			if Geometry2D.is_point_in_polygon(p, parts[n]):
				return _first[k] + n
	return -1


## The room (a node number) at a point, or -1.
func room_at(p: Vector2) -> int:
	var i := _xs.bsearch(p.x) - 1
	var j := _ys.bsearch(p.y) - 1
	if i < 0 or j < 0 or i >= _nx or j >= _ny:
		return -1
	var n := _node_at(j * _nx + i, p)
	return -1 if n < 0 else _find(n)


## The lines rooms are divided along on axis a, from x0 to x1.
func lines(a: int, x0: float, x1: float) -> Array:
	return Array(_xs if a == 0 else _ys).filter(func(v): return v > x0 - 0.001 and v < x1 + 0.001)


## Every stretch where two grid cells meet, line by line: [axis, line, from, to, node, node].
## Pieces of the same cell that meet over a walkable width become one room.
func _join() -> Array:
	var out := []
	for a in 2:
		var lines := _xs if a == 0 else _ys
		var steps := _ys if a == 0 else _xs
		for l in range(1, lines.size() - 1):
			var x := lines[l]
			var row := []
			var near_ := minf(0.03, (x - lines[l - 1]) * 0.5)
			var far_ := minf(0.03, (lines[l + 1] - x) * 0.5)
			for s in steps.size() - 1:
				var k0 := (s * _nx + l - 1) if a == 0 else ((l - 1) * _nx + s)
				var k1 := (s * _nx + l) if a == 0 else (l * _nx + s)
				if _state[k0] == 0 or _state[k1] == 0:
					continue
				if _state[k0] == 1 and _state[k1] == 1:
					row.append([a, x, steps[s], steps[s + 1], _first[k0], _first[k1]])
					continue
				var p0 := Vector2(x, steps[s]) if a == 0 else Vector2(steps[s], x)
				var p1 := Vector2(x, steps[s + 1]) if a == 0 else Vector2(steps[s + 1], x)
				var found := []
				for pc in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p0, p1]), ring):
					var t0 := pc[0][1 - a]
					var t1 := pc[pc.size() - 1][1 - a]
					if absf(t1 - t0) < 0.02:
						continue
					var mid := (pc[0] + pc[pc.size() - 1]) * 0.5
					var way := Vector2.RIGHT if a == 0 else Vector2.DOWN
					var n0 := _node_at(k0, mid - way * near_)
					var n1 := _node_at(k1, mid + way * far_)
					if n0 >= 0 and n1 >= 0:
						found.append([a, x, minf(t0, t1), maxf(t0, t1), n0, n1])
				found.sort_custom(func(m, n): return m[2] < n[2])
				row.append_array(found)
			# Same label on both sides: one room where the stretch is wide enough to walk through.
			var q := 0
			while q < row.size():
				var e := q
				var same := _label[row[q][4]] == _label[row[q][5]]
				while same and e + 1 < row.size() and absf(float(row[e + 1][2]) - float(row[e][3])) < 0.02 \
						and _label[row[e + 1][4]] == _label[row[e + 1][5]] and _label[row[e + 1][4]] == _label[row[q][4]]:
					e += 1
				if same and float(row[e][3]) - float(row[q][2]) >= 0.85:
					for n in range(q, e + 1):
						_union(row[n][4], row[n][5])
				q = e + 1
			out.append_array(row)
	return out


## Leftovers too small or too narrow for a room join the neighbour they share most wall with.
func _absorb(lines: Array) -> void:
	for turn in 4:
		var small := {}
		for n in _parent.size():
			if _parent[n] == n and _cells[_label[n]].role != "stair":
				var size: Vector2 = (_box[n] as Rect2).size
				if _area[n] < MIN_ROOM or minf(size.x, size.y) < 1.25 or _area[n] / maxf(size.x, size.y) < 0.8:
					small[n] = {}
		if small.is_empty():
			return
		for l in lines:
			var ra := _find(l[4])
			var rb := _find(l[5])
			if ra != rb:
				for pair in [[ra, rb], [rb, ra]]:
					if small.has(pair[0]):
						var d: Dictionary = small[pair[0]]
						d[pair[1]] = d.get(pair[1], 0.0) + float(l[3]) - float(l[2])
		var order := small.keys()
		order.sort_custom(func(m, n): return _area[m] < _area[n])
		var changed := false
		for n: int in order:
			if _find(n) != n:
				continue
			var best := -1
			var best_len := 0.0
			for m: int in small[n]:
				var r := _find(m)
				if r == n:
					continue
				var length: float = small[n][m]
				if _cells[_label[r]].role == "stair":
					length *= 0.6
				if _cells[_label[r]].unit != _cells[_label[n]].unit or _cells[_label[r]].get("flat", -1) != _cells[_label[n]].get("flat", -1):
					length *= 0.1
				if length > best_len:
					best_len = length
					best = r
			if best >= 0:
				_union(best, n)
				changed = true
		if not changed:
			return


## A wall that still ends in a window goes: the two rooms become one, as in many homes.
func _free_windows(lines: Array, level: int) -> void:
	for turn in 8:
		var changed := false
		for w: Dictionary in _runs(lines):
			var a := _find(w.ra)
			var b := _find(w.rb)
			if a == b or _cells[_label[a]].unit != _cells[_label[b]].unit \
					or not (_ends_in_window(wall_point(w, w.t0, 0.0), level) or _ends_in_window(wall_point(w, w.t1, 0.0), level)):
				continue
			var stairs_a: bool = _cells[_label[a]].role == "stair"
			var stairs_b: bool = _cells[_label[b]].role == "stair"
			if stairs_b and not stairs_a or stairs_a == stairs_b and _area[b] > _area[a]:
				_union(b, a)
			else:
				_union(a, b)
			changed = true
		if not changed:
			return


## Is this point of the outline in a window (or its frame)?
func _ends_in_window(p: Vector2, level: int) -> bool:
	return _window_wall(p, level) >= 0


## The outside wall that has a window (or its frame) at this point of the outline, or -1.
func _window_wall(p: Vector2, level: int) -> int:
	for q in ring.size():
		var w: Dictionary = look.walls[q]
		var style: int = w.g if level == 0 else w.u
		if int(w.n) == 0 or not Facade.is_glass(style) or (0 if level == 0 else int(look.floors) - 1) < int(w.from):
			continue
		var a := ring[q]
		var e := (ring[(q + 1) % ring.size()] - a).normalized()
		var bay := ((p - a).dot(e) - Facade.MARGIN) / float(w.bw)
		if absf((p - a).cross(e)) < 0.2 and bay > 0.0 and bay < float(w.n) \
				and absf(bay - floorf(bay) - 0.5) * float(w.bw) < minf(Facade.window_width(style, w.bw) + InteriorBuilder.PARTITION, float(w.bw) - 0.01) * 0.5:
			return q
	return -1


## Walls: stretches between two different rooms.
func _runs(lines: Array) -> Array:
	var out := []
	for l in lines:
		var ra := _find(l[4])
		var rb := _find(l[5])
		if ra == rb:
			continue
		if not out.is_empty():
			var w: Dictionary = out[-1]
			if w.axis == l[0] and w.at == l[1] and w.ra == ra and w.rb == rb and absf(float(l[2]) - float(w.t1)) < 0.02:
				w.t1 = l[3]
				continue
		out.append({"axis": l[0], "at": l[1], "t0": l[2], "t1": l[3], "ra": ra, "rb": rb, "gaps": []})
	return out


## Point at t along a wall, `off` meters to its high side.
static func wall_point(w: Dictionary, t: float, off: float) -> Vector2:
	return Vector2(float(w.at) + off, t) if int(w.axis) == 0 else Vector2(t, float(w.at) + off)


## Can people stand on both sides of a wall from t - half to t + half?
func _clear(w: Dictionary, t: float, half: float) -> bool:
	for off: float in [0.4, 0.8]:
		for s: float in [-half, 0.0, half]:
			var p := wall_point(w, t + s, off)
			var m := wall_point(w, t + s, -off)
			if room_at(p) != int(w.rb) or room_at(m) != int(w.ra):
				return false
			if not _stair.is_empty():
				var f := (_stair.flight as Rect2).grow(0.25)
				if f.has_point(p) or f.has_point(m):
					return false
	return true


## Where a doorway `width` meters wide fits in a wall, nearest to fraction `want`; NAN if nowhere.
func _spot(w: Dictionary, width: float, want: float) -> float:
	var a := float(w.t0) + width * 0.5 + 0.14
	var b := float(w.t1) - width * 0.5 - 0.14
	if b < a:
		return NAN
	var c := lerpf(a, b, want)
	var step := maxf(0.25, (b - a) / 24.0)
	for k in 49:
		var t := c + (k + 1) / 2 * step * (1.0 if k % 2 == 0 else -1.0)
		if t >= a - 0.001 and t <= b + 0.001 and _clear(w, t, width * 0.5 - 0.06):
			return t
	return NAN


## Doorways: walk from the starts to every room, through corridors and halls where possible.
func _connect(runs: Array, starts: Array, level: int) -> Dictionary:
	var rooms := {}
	for n in _parent.size():
		var r := _find(n)
		if not rooms.has(r):
			var c: Dictionary = _cells[_label[r]]
			rooms[r] = {"id": r, "role": c.role, "front": c.front, "rect": (c.rect as Rect2).intersection(_box[r]), "box": _box[r],
				"cell": _label[r], "area": _area[r], "hub": c.hub, "doors": [], "depth": -1, "start": false, "unit": c.unit, "of": c.of,
				"auto": c.get("auto", ""), "n": c.get("n", -1), "links": 0, "flat": c.get("flat", -1), "entry": c.get("entry", false)}
	var by_room := {}
	for wi in runs.size():
		var w: Dictionary = runs[wi]
		w["want"] = 0.5 if int(rooms[w.ra].n) >= 0 or int(rooms[w.rb].n) >= 0 else rng.randf_range(0.15, 0.85)
		for r: int in [w.ra, w.rb]:
			if not by_room.has(r):
				by_room[r] = []
			by_room[r].append(wi)
	# Shortest way in, by whole-number cost.
	var queue := {}
	var top := 0
	var cost := {}
	var via := {}
	var first := -1
	for p: Vector2 in starts:
		var r := room_at(p)
		if r < 0 and starts.size() == 1:
			# A door in a nook too small for a room: into the one next to it.
			var near := INF
			for o: int in rooms:
				var far := p.distance_to(p.clamp((rooms[o].box as Rect2).position, (rooms[o].box as Rect2).end))
				if far < near and float(rooms[o].area) > 2.0:
					near = far
					r = o
		if r >= 0 and not cost.has(r):
			cost[r] = 0
			via[r] = -1
			rooms[r].start = true
			if first < 0:
				first = r
			queue[0] = queue.get(0, []) + [r]
	var done := {}
	var at := 0
	while at <= top:
		for r: int in queue.get(at, []):
			if done.has(r) or int(cost[r]) != at:
				continue
			done[r] = true
			var room: Dictionary = rooms[r]
			room.depth = at
			var through := 2 if room.hub else (45 if room.role in PRIVATE or float(room.area) < 7.0 else 7)
			for wi: int in by_room.get(r, []):
				var w: Dictionary = runs[wi]
				var o: int = w.rb if int(w.ra) == r else w.ra
				if done.has(o):
					continue
				var length := float(w.t1) - float(w.t0)
				if length < 0.8:
					continue
				if not w.has("spot"):
					w["spot"] = _spot(w, DOOR, w.want)
				var c := at + through + (60 if is_nan(w.spot) else 0) + (0 if length > 2.0 else 1)
				if int(room.unit) != int(rooms[o].unit) or _strangers(room, rooms[o]):
					c += 1000   # only when there is no other way at all
				if not cost.has(o) or c < int(cost[o]):
					cost[o] = c
					via[o] = wi
					if not queue.has(c):
						queue[c] = []
					queue[c].append(o)
					top = maxi(top, c)
		at += 1
	for r: int in via:
		var wi: int = via[r]
		if wi >= 0:
			var w: Dictionary = runs[wi]
			rooms[w.ra].links += 1
			rooms[w.rb].links += 1
	_name_rooms(rooms, level)
	for r: int in via:
		if int(via[r]) >= 0:
			_open(runs[via[r]], rooms, r)
	# A few second doors, so floors aren't only dead ends.
	for w in runs:
		if not (w.gaps as Array).is_empty() or float(w.t1) - float(w.t0) < 1.6:
			continue
		var a: Dictionary = rooms[w.ra]
		var b: Dictionary = rooms[w.rb]
		if a.unit != b.unit or _strangers(a, b) or a.depth < 0 or b.depth < 0 or a.role in PRIVATE or b.role in PRIVATE:
			continue
		var chance := 0.0
		if a.hub and b.hub:
			chance = 1.0
		elif a.role in OPEN_ROLES and b.role in OPEN_ROLES:
			chance = 0.6
		elif (a.hub or b.hub) and minf(a.area, b.area) > 45.0:
			chance = 0.5
		if chance > 0.0 and rng.randf() < chance:
			w["spot"] = _spot(w, DOOR, w.want)
			if not is_nan(w.spot):
				_open(w, rooms, -1)
	return {"rooms": rooms, "walls": runs, "first": first}


## A flat's bathroom opens into that flat only.
static func _strangers(a: Dictionary, b: Dictionary) -> bool:
	if int(a.flat) != int(b.flat):
		# From the corridor there is one way into a flat, and between two there is none.
		return not (int(a.flat) < 0 and a.hub and String(a.role).begins_with("corridor") and b.entry or int(b.flat) < 0 and b.hub and String(b.role).begins_with("corridor") and a.entry)
	return (int(a.of) >= 0 and int(a.of) != int(b.cell)) or (int(b.of) >= 0 and int(b.of) != int(a.cell))


## Give wall w its doorway (or a wide opening between living spaces). `into`: the room it leads to.
func _open(w: Dictionary, rooms: Dictionary, into: int) -> void:
	var a: Dictionary = rooms[w.ra]
	var b: Dictionary = rooms[w.rb]
	var gap := {}
	var one_hall: bool = a.role in ONE_HALL and b.role in ONE_HALL
	if is_nan(w.spot) or one_hall:
		gap = {"t": (float(w.t0) + float(w.t1)) * 0.5, "w": float(w.t1) - float(w.t0), "kind": "none"}
	else:
		gap = {"t": w.spot, "w": DOOR, "kind": "door"}
		if a.role in OPEN_ROLES and b.role in OPEN_ROLES or "ax_lobby" in [a.role, b.role] and "corridor_apartment" in [a.role, b.role]:
			for width: float in [WIDE, 1.5]:
				var t := _spot(w, width, w.want)
				if not is_nan(t):
					gap = {"t": t, "w": width, "kind": "opening"}
					break
	w.gaps.append(gap)
	a.doors.append({"p": wall_point(w, gap.t, -0.06), "side": 1 if int(w.axis) == 0 else 2, "w": gap.w, "no_wall": one_hall})
	b.doors.append({"p": wall_point(w, gap.t, 0.06), "side": 3 if int(w.axis) == 0 else 0, "w": gap.w, "no_wall": one_hall})
	if into >= 0:
		var r: Dictionary = rooms[into]
		if int(r.cell) >= 0 and not r.hub:
			r.front = (r.doors[-1] as Dictionary).side   # rooms face their door


# ------------------------------------------------------------------ what each room is

## Uses for the rooms of a "rooms" layout, by size and by how they connect: bathrooms and
## bedrooms are never the way to somewhere else if that can be helped.
func _name_rooms(rooms: Dictionary, level: int) -> void:
	var by_unit := {}
	for r: int in rooms:
		var m: Dictionary = rooms[r]
		if m.auto != "":
			if not by_unit.has(m.unit):
				by_unit[m.unit] = []
			by_unit[m.unit].append(m)
	for u: int in by_unit:
		var list: Array = by_unit[u]
		list.sort_custom(func(m, n): return m.area > n.area)
		_name_unit(list, String(list[0].auto), level)


static func _take(list: Array, ok: Callable) -> Dictionary:
	for n in list.size():
		if ok.call(list[n]):
			return list.pop_at(n)
	return {}


func _name_unit(list: Array, kind: String, level: int) -> void:
	var leaf := func(m): return int(m.links) <= 1 and not m.start
	var left := list.duplicate()
	var small := list.duplicate()
	small.reverse()
	var bath := "bathroom" if kind in ["house", "apartment"] else "restroom"
	if level == 0:
		var hall := _take(left, func(m): return m.start)
		if not hall.is_empty():
			hall.role = {"house": "living", "apartment": "living", "clinic": "waiting", "police": "reception", "hotel": "lobby",
				"hospital": "waiting"}.get(kind, "reception" if float(hall.area) > 24.0 else "office")
			hall.hub = true
			if float(hall.area) < 9.0:
				hall.role = "foyer"
	if list.size() >= 3 or (level > 0 and list.size() >= 2):
		var b := _take(small, func(m): return leaf.call(m) and m in left and float(m.area) < 16.0)
		if not b.is_empty():
			b.role = bath
			left.erase(b)
	var used := []
	if kind == "house" or kind == "apartment":
		if level == 0:
			used = ["kitchen", "dining", "bedroom", "bedroom", "office", "bedroom"]
			if not left.is_empty() and list.any(func(m): return m.role == "foyer"):
				var l := _take(left, func(m): return not leaf.call(m) or float(m.area) > 12.0)
				if not l.is_empty():
					l.role = "living"
		elif kind == "apartment":
			used = ["living", "bedroom", "kitchen", "bedroom", "bedroom"]
		else:
			used = ["bedroom", "bedroom", "bedroom", "office"]
	elif kind == "police":
		used = ["cells", "office", "office"]
	elif kind == "clinic":
		used = ["exam", "exam", "exam", "office"]
	elif kind == "hotel":
		used = ["hotel_room"]
	elif kind == "school":
		used = ["classroom"]
	elif kind == "hospital":
		used = ["patient", "exam"]
	else:
		used = ["office"]
	var n := 0
	# Rooms on the way to others first: they become the kitchen, dining room or office.
	left.sort_custom(func(m, o): return float(m.area) + (0.0 if leaf.call(m) else 30.0) > float(o.area) + (0.0 if leaf.call(o) else 30.0))
	for m: Dictionary in left:
		if float(m.area) < 5.0:
			m.role = "closet"
			continue
		m.role = used[n] if n < used.size() else used[n % used.size()]
		if level == 0 and kind == "house" and n >= used.size():
			m.role = "bedroom"
		if m.role in ["bedroom", "exam", "cells"] and not leaf.call(m) and level == 0:
			m.role = "office" if kind != "house" else ("dining" if n < 3 else "office")
		n += 1


# ------------------------------------------------------------------ results for the builder

## Floor pieces of each room: {room: [Rect2 or polygon]}; `skip_flight` leaves out the stair opening.
func pieces(skip_flight: bool) -> Dictionary:
	var out := {}
	var hole := Rect2()
	if skip_flight and not _stair.is_empty():
		hole = _stair.flight
	var open := {}    # runs of whole cells from the row above, to extend downwards
	for j in _ny:
		var row := {}
		var i := 0
		while i < _nx:
			var k := j * _nx + i
			var skipped := hole.size.x > 0.0 and hole.has_point(_rect(i, j).get_center())
			if _state[k] == 0 or skipped:
				i += 1
				continue
			if _state[k] == 2:
				var parts: Array = _polys[k]
				for n in parts.size():
					var r := _find(_first[k] + n)
					if not out.has(r):
						out[r] = []
					out[r].append(parts[n])
				i += 1
				continue
			var r := _find(_first[k])
			var e := i + 1
			while e < _nx and _state[j * _nx + e] == 1 and _find(_first[j * _nx + e]) == r \
					and not (hole.size.x > 0.0 and hole.has_point(_rect(e, j).get_center())):
				e += 1
			var key := Vector3i(i, e, r)
			var box := Rect2(_xs[i], _ys[j], _xs[e] - _xs[i], _ys[j + 1] - _ys[j])
			if not out.has(r):
				out[r] = []
			if open.has(key):
				var n: int = open[key]
				out[r][n] = (out[r][n] as Rect2).merge(box)
				row[key] = n
			else:
				out[r].append(box)
				row[key] = out[r].size() - 1
			i = e
		open = row
	return out


## Which room lies behind each stretch of outside wall q: [[from, to, room], ...] in meters.
func behind(q: int) -> Array:
	var p := ring[q]
	var n := ring[(q + 1) % ring.size()]
	var seg := p.distance_to(n)
	if seg < 0.01:
		return []
	var cuts := [0.0, seg]
	for a in 2:
		if absf(n[a] - p[a]) < 0.05:
			continue
		for v in (_xs if a == 0 else _ys):
			var t := (v - p[a]) / (n[a] - p[a])
			if t > 0.0 and t < 1.0:
				cuts.append(t * seg)
	cuts.sort()
	var e := (n - p) / seg
	var inward := Vector2(-e.y, e.x)
	if not Geometry2D.is_point_in_polygon(p + e * (seg * 0.5) + inward * 0.01, ring):
		inward = -inward
	var out := []
	for k in cuts.size() - 1:
		var s0: float = cuts[k]
		var s1: float = cuts[k + 1]
		if s1 - s0 < 0.01:
			# Too little to ask for: it goes with its neighbor.
			if k < cuts.size() - 2:
				cuts[k + 1] = s0
			elif not out.is_empty():
				out[-1][1] = s1
			continue
		var mid := p + e * ((s0 + s1) * 0.5)
		var r := room_at(mid + inward * 0.05)
		if r < 0:
			r = room_at(mid + inward * 0.2)
		if not out.is_empty() and (int(out[-1][2]) == r or r < 0):
			out[-1][1] = s1
		elif not out.is_empty() and int(out[-1][2]) < 0:
			out[-1] = [out[-1][0], s1, r]
		else:
			out.append([s0, s1, r])
	return out


## The stretches of corridor that make up room r (without the cross corridor).
func corridor_rects(r: int) -> Array:
	return _cells.filter(func(c): return c.fixed and int(c["as"]) == _label[r] and not c.has("cross"))


func stair() -> Dictionary:
	return _stair


# ------------------------------------------------------------------ ways through a room

## Strips to keep free of furniture, so that all of `points` in room r stay connected.
func paths(r: int, points: Array) -> Array:
	var out := []
	if points.size() < 2:
		return out
	var joined := [points[0]]
	var left := points.slice(1)
	while not left.is_empty():
		var bi := 0
		var bj := 0
		var best := INF
		for i in left.size():
			for j in joined.size():
				var d: Vector2 = (left[i] - joined[j]).abs()
				if d.x + d.y < best:
					best = d.x + d.y
					bi = i
					bj = j
		var a: Vector2 = joined[bj]
		var b: Vector2 = left[bi]
		var way := _elbow(r, a, b)
		if way.is_empty():
			way = _search(r, a, b)
		for k in way.size() - 1:
			var p: Vector2 = way[k]
			out.append(Rect2(p, Vector2.ZERO).expand(way[k + 1]).grow(0.45))
			if k > 0:
				joined.append(p)
		joined.append(b)
		left.remove_at(bi)
	return out


func _free(r: int, p: Vector2, margin: float) -> bool:
	for o: Vector2 in [Vector2(margin, margin), Vector2(-margin, margin), Vector2(margin, -margin), Vector2(-margin, -margin)]:
		if room_at(p + o) != r:
			return false
	return _stair.is_empty() or not (_stair.flight as Rect2).grow(margin).has_point(p)


func _way_free(r: int, a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.4)
	for k in range(1, n):
		if not _free(r, a.lerp(b, float(k) / n), 0.4):
			return false
	return true


func _elbow(r: int, a: Vector2, b: Vector2) -> Array:
	for c: Vector2 in [Vector2(a.x, b.y), Vector2(b.x, a.y)]:
		if _free(r, c, 0.36) and _way_free(r, a, c) and _way_free(r, c, b):
			return [a, c, b]
	return []


## Breadth-first search for a way around corners; [] if there is none.
func _search(r: int, a: Vector2, b: Vector2) -> Array:
	var box: Rect2 = _box[r]
	var s := maxf(0.4, maxf(box.size.x, box.size.y) / 48.0)
	var w := ceili(box.size.x / s) + 1
	var h := ceili(box.size.y / s) + 1
	var from := {}
	var start := Vector2i(((a - box.position) / s).round())
	var goal := Vector2i(((b - box.position) / s).round())
	from[start] = start
	var queue := [start]
	var n := 0
	while n < queue.size() and not from.has(goal):
		var c: Vector2i = queue[n]
		n += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var o := c + d
			if o.x < 0 or o.y < 0 or o.x > w or o.y > h or from.has(o):
				continue
			if o != goal and not _free(r, box.position + Vector2(o) * s, 0.36):
				continue
			from[o] = c
			queue.append(o)
	if not from.has(goal):
		return []
	var way := [b]
	var c := goal
	var last := Vector2i.ZERO
	while c != start:
		var o: Vector2i = from[c]
		if o - c != last and c != goal:
			way.append(box.position + Vector2(c) * s)
		last = o - c
		c = o
	way.append(a)
	return way
