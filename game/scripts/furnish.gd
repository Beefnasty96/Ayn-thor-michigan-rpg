class_name Furnish
extends RefCounted
## Furniture and fittings for a room of a given role ("kitchen", "classroom", "grocery" ...),
## made of simple blocks. Rooms are frame-aligned rects (see InteriorBuilder.Frame); items
## are placed in room-local coordinates: u along the room's front wall (its entrance side),
## v from the front wall towards the back. Items that would poke outside the building, or
## block a door or the stairs, are skipped. Big items get collision; small ones don't.

const WOOD_DARK := Color(0.38, 0.26, 0.17)
const WOOD := Color(0.60, 0.45, 0.30)
const WOOD_LIGHT := Color(0.74, 0.62, 0.46)
const WHITE := Color(0.92, 0.92, 0.90)
const OFFWHITE := Color(0.84, 0.83, 0.79)
const STEEL := Color(0.66, 0.68, 0.70)
const DARK := Color(0.16, 0.16, 0.17)
const BLACK := Color(0.08, 0.08, 0.09)
const GLASS := Color(0.55, 0.72, 0.80)
const CARDBOARD := Color(0.66, 0.50, 0.32)
const RACK_ORANGE := Color(0.86, 0.46, 0.10)
const RACK_BLUE := Color(0.14, 0.30, 0.62)
const BOARD_GREEN := Color(0.12, 0.26, 0.19)
const TRUCK_RED := Color(0.74, 0.07, 0.05)
const HAY := Color(0.82, 0.70, 0.36)
const PLANT := Color(0.22, 0.48, 0.20)
const FABRICS := [Color(0.34, 0.42, 0.56), Color(0.56, 0.34, 0.30), Color(0.40, 0.50, 0.38),
	Color(0.58, 0.54, 0.46), Color(0.30, 0.30, 0.34), Color(0.62, 0.48, 0.32)]
const PRODUCTS := [Color(0.86, 0.20, 0.18), Color(0.95, 0.76, 0.20), Color(0.20, 0.48, 0.84),
	Color(0.28, 0.66, 0.30), Color(0.95, 0.95, 0.92), Color(0.92, 0.52, 0.16), Color(0.58, 0.30, 0.68),
	Color(0.20, 0.20, 0.22), Color(0.70, 0.12, 0.34)]
const CARS := [Color(0.70, 0.08, 0.08), Color(0.12, 0.20, 0.45), Color(0.85, 0.85, 0.85),
	Color(0.15, 0.15, 0.16), Color(0.55, 0.57, 0.60), Color(0.30, 0.38, 0.28)]

var g: InteriorBuilder.Geo
var fr: InteriorBuilder.Frame
var fring: PackedVector2Array
var rng: RandomNumberGenerator
var blocked: Array = []          ## frame rects to keep free (doorways, stairs)
var budget := 1800               ## max blocks per building
var focus := Vector2(INF, INF)   ## main door (frame coords): huge rooms are furnished only near it

# The room being furnished.
var _r: Rect2
var _front := 0
var _z := 0.0
var _h := 3.0   ## floor to ceiling
var W := 0.0
var D := 0.0


func _init(geo: InteriorBuilder.Geo, frame: InteriorBuilder.Frame, ring_f: PackedVector2Array,
		random: RandomNumberGenerator) -> void:
	g = geo
	fr = frame
	fring = ring_f
	rng = random


## Room-local (u, v) rect to a frame rect.
func _rect(u0: float, v0: float, u1: float, v1: float) -> Rect2:
	var p := _r.position
	var e := _r.end
	match _front:
		0:
			return Rect2(Vector2(p.x + u0, p.y + v0), Vector2(u1 - u0, v1 - v0))
		2:
			return Rect2(Vector2(p.x + u0, e.y - v1), Vector2(u1 - u0, v1 - v0))
		3:
			return Rect2(Vector2(p.x + v0, p.y + u0), Vector2(v1 - v0, u1 - u0))
	return Rect2(Vector2(e.x - v1, p.y + u0), Vector2(v1 - v0, u1 - u0))


## Like put, but a long item (counter, pew, shelf run) is cut into the pieces that fit,
## around doorways, stairs and the building outline, instead of being left out whole.
func put_run(u0: float, v0: float, u1: float, v1: float, h0: float, h1: float, col: Color, collide := true) -> void:
	var along_u := (u1 - u0) >= (v1 - v0)
	var a := u0 if along_u else v0
	var b := u1 if along_u else v1
	var step := 0.25
	var start := -1.0
	var x := a
	while x < b - 1e-4:
		var x1 := minf(x + step, b)
		var ok := _fits(x, x1, along_u, u0, v0, u1, v1)
		if ok and start < 0.0:
			start = x
		if (not ok or x1 >= b - 1e-4) and start >= 0.0:
			var e := x1 if ok else x
			if e - start >= 0.6:
				if along_u:
					put(start, v0, e, v1, h0, h1, col, collide)
				else:
					put(u0, start, u1, e, h0, h1, col, collide)
			start = -1.0
		x = x1


func _fits(x0: float, x1: float, along_u: bool, u0: float, v0: float, u1: float, v1: float) -> bool:
	var r := _rect(x0, v0, x1, v1) if along_u else _rect(u0, x0, u1, x1)
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		if not Geometry2D.is_point_in_polygon(c, fring):
			return false
	for zone: Rect2 in blocked:
		if zone.intersects(r):
			return false
	return true


## A block from (u0, v0) to (u1, v1), heights h0..h1 above this floor.
func put(u0: float, v0: float, u1: float, v1: float, h0: float, h1: float, col: Color, collide := true) -> bool:
	if budget <= 0 or u1 - u0 < 0.01 or v1 - v0 < 0.01:
		return false
	var r := _rect(minf(u0, u1), minf(v0, v1), maxf(u0, u1), maxf(v0, v1))
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		if not Geometry2D.is_point_in_polygon(c, fring):
			return false
	if true:  # also props, so nothing floats where its shelf or counter was left out
		for zone: Rect2 in blocked:
			if zone.intersects(r):
				return false
	if h0 > _h - 0.15:
		return false
	budget -= 1
	var c := fr.rect_uv(r)
	var z0 := _z + h0
	var z1 := _z + minf(h1, _h - 0.05)   # never through the ceiling
	g.quad(Vector3(c[0].x, z1, c[0].y), Vector3(c[1].x, z1, c[1].y), Vector3(c[2].x, z1, c[2].y),
		Vector3(c[3].x, z1, c[3].y), Vector3.UP, col, collide)
	var center := (c[0] + c[2]) * 0.5
	for q in 4:
		var a := c[q]
		var b := c[(q + 1) % 4]
		var m := (a + b) * 0.5 - center
		var nrm := Vector3(m.x, 0, m.y).normalized()
		g.quad(Vector3(a.x, z0, a.y), Vector3(b.x, z0, b.y), Vector3(b.x, z1, b.y), Vector3(a.x, z1, a.y),
			nrm, col.darkened(0.12), collide)
	return true


func pick(a: Array) -> Color:
	return a[rng.randi() % a.size()]


## Furnish one room.
func room(role: String, rect: Rect2, z: float, front: int, height: float) -> void:
	if rect.size.x < 1.2 or rect.size.y < 1.2:
		return
	_r = rect.grow(-0.08)
	if _r.get_area() > 3600.0 and focus.x < INF:
		# A factory or big-box hall: fill the part around the entrance, not 100,000 m² of it.
		var win := Rect2(focus - Vector2(32, 32), Vector2(64, 64))
		if _r.intersects(win):
			_r = _r.intersection(win)
	_front = front
	_z = z
	_h = height
	W = _r.size.x if front in [0, 2] else _r.size.y
	D = _r.size.y if front in [0, 2] else _r.size.x
	match role:
		"living": _living()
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
		"theater": _seats(Color(0.55, 0.10, 0.12), false)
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
		"corridor_school": _hall_lockers()
		_:
			pass


# ------------------------------------------------------------------ homes

func _sofa(u: float, v: float, length: float, facing_back: bool, col: Color) -> void:
	# Seat towards +v (into the room) when the sofa stands against the front wall.
	var d := 0.9
	put(u, v, u + length, v + d, 0.0, 0.45, col)
	var bv := v if facing_back else v + d - 0.22
	put(u, bv, u + length, bv + 0.22, 0.45, 0.85, col.darkened(0.1), false)
	put(u, v, u + 0.2, v + d, 0.45, 0.62, col.darkened(0.05), false)
	put(u + length - 0.2, v, u + length, v + d, 0.45, 0.62, col.darkened(0.05), false)


func _table_chairs(cu: float, cv: float, tw: float, td: float, chairs: int, top: Color, chair: Color) -> void:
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
	if sl > 1.2:
		_sofa((W - sl) / 2, D - 1.0, sl, false, fab)
		# Seat faces the front: backrest at the back wall side.
	put(W / 2 - 0.6, D - 2.3, W / 2 + 0.6, D - 1.7, 0.0, 0.42, WOOD)                      # coffee table
	put(W / 2 - 0.8, 0.1, W / 2 + 0.8, 0.55, 0.0, 0.5, WOOD_DARK)                         # TV stand
	put(W / 2 - 0.65, 0.28, W / 2 + 0.65, 0.34, 0.5, 1.25, BLACK, false)                  # TV
	put(W / 2 - 1.3, D - 3.2, W / 2 + 1.3, D - 0.9, 0.0, 0.01, pick(FABRICS).lightened(0.2), false)  # rug
	if W > 4.0:
		put(0.2, D / 2 - 0.45, 1.1, D / 2 + 0.45, 0.0, 0.45, fab.darkened(0.15))          # armchair
		put(0.2, D / 2 - 0.45, 0.4, D / 2 + 0.45, 0.45, 0.9, fab.darkened(0.25), false)
	put(W - 0.5, 0.1, W - 0.1, 0.5, 0.0, 1.1, PLANT, false)                               # plant


func _kitchen() -> void:
	var top: Color = [WHITE, WOOD_LIGHT, DARK][rng.randi() % 3]
	var cab: Color = [WHITE, WOOD, Color(0.35, 0.42, 0.48)][rng.randi() % 3]
	# Counter run along the back wall with a stove and sink, fridge at the end.
	var run := minf(W - 0.9, 4.2)
	put(0.1, D - 0.65, run, D - 0.05, 0.0, 0.86, cab)
	put(0.1, D - 0.68, run, D - 0.05, 0.86, 0.91, top, false)
	put(run * 0.5 - 0.35, D - 0.62, run * 0.5 + 0.35, D - 0.08, 0.91, 0.93, BLACK, false)   # stove top
	put(run * 0.2 - 0.3, D - 0.6, run * 0.2 + 0.3, D - 0.15, 0.86, 0.92, STEEL, false)      # sink
	put(0.1, D - 0.4, run, D - 0.05, 1.45, 2.15, cab, false)                               # upper cabinets
	put(run + 0.05, D - 0.75, run + 0.85, D - 0.05, 0.0, 1.85, STEEL)                      # fridge
	if D > 3.2 and W > 2.6:
		_table_chairs(W / 2, (D - 0.7) / 2, 1.2, 0.8, 4, WOOD, WOOD_DARK)


func _dining_room() -> void:
	_table_chairs(W / 2, D / 2, minf(1.8, W - 1.4), 0.9, 4, WOOD_DARK, WOOD_DARK)
	put(0.1, D / 2 - 0.7, 0.55, D / 2 + 0.7, 0.0, 0.9, WOOD_DARK)                          # sideboard


func _bedroom() -> void:
	var sheet := pick([WHITE, Color(0.70, 0.78, 0.86), Color(0.86, 0.80, 0.70), Color(0.62, 0.70, 0.60)])
	var bw := 1.6 if W > 3.0 else 1.0
	var bl := 2.05
	var u0 := (W - bw) / 2
	# Headboard against the back wall.
	put(u0, D - bl - 0.05, u0 + bw, D - 0.05, 0.0, 0.32, WOOD_DARK)
	put(u0 + 0.03, D - bl - 0.02, u0 + bw - 0.03, D - 0.08, 0.32, 0.55, sheet, false)
	put(u0 + 0.15, D - 0.55, u0 + bw - 0.15, D - 0.15, 0.55, 0.68, WHITE, false)         # pillows
	put(u0, D - 0.12, u0 + bw, D - 0.05, 0.32, 1.05, WOOD_DARK, false)                   # headboard
	if u0 > 0.6:
		put(u0 - 0.55, D - 0.5, u0 - 0.1, D - 0.05, 0.0, 0.55, WOOD)                      # nightstands
	if W - u0 - bw > 0.6:
		put(u0 + bw + 0.1, D - 0.5, u0 + bw + 0.55, D - 0.05, 0.0, 0.55, WOOD)
	if D > bl + 1.4:
		put(W - 1.3, 0.1, W - 0.1, 0.6, 0.0, 0.95, WOOD)                                  # dresser
	put(0.1, 0.1, 1.2, 0.65, 0.0, 2.0, WOOD_LIGHT)                                       # wardrobe


func _bathroom() -> void:
	put(0.05, D - 1.65, 0.8, D - 0.05, 0.0, 0.55, WHITE)                                  # tub
	put(0.12, D - 1.58, 0.73, D - 0.12, 0.52, 0.56, GLASS, false)
	put(W - 0.5, D - 0.7, W - 0.1, D - 0.05, 0.0, 0.42, WHITE)                           # toilet
	put(W - 0.45, D - 0.25, W - 0.15, D - 0.05, 0.42, 0.8, WHITE, false)
	put(W - 0.6, 0.15, W - 0.1, 0.75, 0.0, 0.85, WOOD_LIGHT)                              # vanity
	put(W - 0.55, 0.25, W - 0.15, 0.65, 0.85, 0.9, WHITE, false)


func _closet() -> void:
	put(0.05, D - 0.5, W - 0.05, D - 0.05, 0.0, 1.8, WOOD_LIGHT)
	for n in 3:
		put(0.2 + n * 0.5, D - 0.45, 0.6 + n * 0.5, D - 0.1, 1.0, 1.3, pick(PRODUCTS), false)


func _apartment() -> void:
	if W * D < 12.0:
		_bathroom()
		return
	var saved := _r
	# Bed at the back, a small kitchen along one side, a sofa near the front.
	_bedroom_simple(W / 2, D - 2.2)
	put(0.1, 0.8, 0.7, minf(D - 2.6, 3.4), 0.0, 0.9, WHITE)
	put(0.1, minf(D - 2.6, 3.4) + 0.05, 0.85, minf(D - 2.6, 3.4) + 0.8, 0.0, 1.8, STEEL)
	if W > 3.2:
		_sofa(W - 2.2, 0.8, 1.8, true, pick(FABRICS))
	_r = saved


func _bedroom_simple(cu: float, v0: float) -> void:
	put(cu - 0.75, v0, cu + 0.75, v0 + 2.0, 0.0, 0.55, pick([WHITE, Color(0.70, 0.78, 0.86), Color(0.86, 0.80, 0.70)]))
	put(cu - 0.75, v0 + 1.93, cu + 0.75, v0 + 2.0, 0.55, 1.0, WOOD_DARK, false)


func _hotel_room() -> void:
	_bedroom_simple(W / 2, D - 2.1)
	put(0.1, 0.9, 0.6, 2.1, 0.0, 0.75, WOOD_DARK)                                           # desk
	put(W - 0.6, 0.9, W - 0.1, 2.1, 0.0, 0.6, WOOD_DARK)                                    # TV stand
	put(W - 0.4, 1.0, W - 0.34, 2.0, 0.6, 1.2, BLACK, false)
	put(0.1, 0.1, 1.6, 0.7, 0.0, 2.1, WHITE)                                                # bathroom pod


# ------------------------------------------------------------------ work

func _desk(u: float, v: float, col: Color) -> void:
	put(u, v, u + 1.4, v + 0.7, 0.70, 0.75, col)
	put(u + 0.05, v + 0.05, u + 0.45, v + 0.65, 0.0, 0.70, col.darkened(0.15))               # drawers
	put(u + 0.55, v + 0.25, u + 1.0, v + 0.3, 0.75, 1.15, BLACK, false)                      # monitor
	put(u + 0.5, v + 0.85, u + 0.95, v + 1.3, 0.0, 0.48, DARK, false)                       # chair
	put(u + 0.5, v + 1.25, u + 0.95, v + 1.3, 0.48, 1.05, DARK, false)


func _office() -> void:
	var col := pick([WOOD, WHITE, WOOD_LIGHT, Color(0.5, 0.5, 0.52)])
	if W * D < 14.0:
		_desk(W / 2 - 0.7, D / 2 - 0.6, col)
		return
	var u := 0.4
	while u + 1.5 < W:
		var v := 0.6
		while v + 1.6 < D:
			_desk(u, v, col)
			v += 2.3
		u += 2.0
	put(W - 0.55, D - 0.6, W - 0.1, D - 0.1, 0.0, 1.3, STEEL)                               # filing cabinet
	put(0.1, D - 0.5, 0.55, D - 0.1, 0.0, 1.2, PLANT, false)


func _reception() -> void:
	put(W / 2 - 1.5, D * 0.45, W / 2 + 1.5, D * 0.45 + 0.7, 0.0, 1.05, WOOD_DARK)          # front desk
	put(W / 2 - 0.4, D * 0.45 + 1.0, W / 2 + 0.1, D * 0.45 + 1.5, 0.0, 0.48, DARK, false)
	for n in int(W / 1.6):
		put(0.3 + n * 1.6, 0.15, 0.8 + n * 1.6, 0.65, 0.0, 0.45, pick(FABRICS), false)      # chairs
	put(0.1, D - 0.6, 0.6, D - 0.1, 0.0, 1.4, PLANT, false)


func _waiting() -> void:
	_reception()
	put(W / 2 - 0.5, 1.2, W / 2 + 0.5, 1.7, 0.0, 0.42, WOOD_LIGHT)                         # magazines


func _exam() -> void:
	put(W / 2 - 0.35, D - 2.1, W / 2 + 0.35, D - 0.2, 0.0, 0.75, OFFWHITE)                 # exam table
	put(W / 2 - 0.33, D - 2.05, W / 2 + 0.33, D - 0.25, 0.75, 0.82, Color(0.55, 0.72, 0.82), false)
	put(0.1, D - 2.0, 0.65, D - 0.1, 0.0, 0.9, WHITE)                                      # counter + sink
	put(0.12, D - 1.4, 0.6, D - 1.0, 0.9, 0.95, STEEL, false)
	put(W - 0.6, 0.3, W - 0.15, 0.75, 0.0, 0.5, DARK, false)                               # chair
	put(W - 0.8, 0.3, W - 0.15, 0.9, 0.0, 0.75, WOOD_LIGHT)                                # desk


func _patient() -> void:
	var beds := 2 if W > 4.2 else 1
	for n in beds:
		var cu := W * (n + 0.5) / beds
		put(cu - 0.5, D - 2.25, cu + 0.5, D - 0.15, 0.0, 0.62, STEEL)                      # hospital bed
		put(cu - 0.46, D - 2.2, cu + 0.46, D - 0.2, 0.62, 0.72, WHITE, false)
		put(cu - 0.5, D - 0.2, cu + 0.5, D - 0.15, 0.62, 1.15, STEEL, false)
		put(cu + 0.6, D - 0.6, cu + 1.0, D - 0.15, 0.0, 0.8, OFFWHITE)                     # bedside
		put(cu - 0.9, D - 0.5, cu - 0.75, D - 0.35, 0.0, 1.7, STEEL, false)                 # IV pole
		put(cu - 0.55, D - 2.6, cu - 0.1, D - 2.3, 0.0, 0.45, Color(0.40, 0.55, 0.62), false)  # visitor chair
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
	var u := 0.6
	while u + 0.7 < W - 0.3:
		var v := 0.7
		while v + 0.6 < D - 2.4:
			put(u, v + 0.25, u + 0.65, v + 0.75, 0.0, 0.74, WOOD_LIGHT)
			put(u + 0.1, v - 0.25, u + 0.55, v + 0.15, 0.0, 0.44, Color(0.2, 0.35, 0.6), false)
			v += 1.3
		u += 1.2
	put(0.1, 0.1, 0.5, D * 0.5, 0.0, 1.0, WOOD_LIGHT)                                       # cubbies


func _cells() -> void:
	var n := maxi(1, int(W / 2.4))
	for i in n:
		var u0 := i * W / n
		put(u0, D * 0.45, u0 + 0.06, D, 0.0, 2.4, STEEL)                                    # cell wall
		var u := u0 + 0.2
		while u < u0 + W / n - 0.1:
			put(u, D * 0.45, u + 0.04, D * 0.45 + 0.04, 0.0, 2.4, DARK)                     # bars
			u += 0.15
		put(u0 + 0.2, D - 0.8, u0 + 1.9, D - 0.1, 0.0, 0.45, STEEL)                          # bunk


func _restroom() -> void:
	var n := maxi(1, int((W - 0.4) / 0.95))
	for i in mini(n, 4):
		var u0 := 0.2 + i * 0.95
		put(u0, D - 1.5, u0 + 0.05, D - 0.05, 0.1, 2.0, OFFWHITE, false)                     # stall walls
		put(u0 + 0.3, D - 0.7, u0 + 0.65, D - 0.1, 0.0, 0.42, WHITE)                         # toilet
	put(0.1, 0.2, minf(W - 0.2, 2.4), 0.75, 0.0, 0.86, OFFWHITE)                              # sinks
	put(0.1, 0.05, minf(W - 0.2, 2.4), 0.1, 1.0, 1.9, GLASS, false)                           # mirror


func _storage() -> void:
	for side in [0.1, W - 0.7]:
		var v := 0.8
		while v + 1.8 < D:
			put(side, v, side + 0.6, v + 1.8, 0.0, 0.05, RACK_BLUE, false)
			put(side, v, side + 0.6, v + 1.8, 0.0, 2.2, STEEL.darkened(0.1))
			for lvl in 3:
				put(side + 0.05, v + 0.1, side + 0.55, v + 0.8, 0.2 + lvl * 0.7, 0.55 + lvl * 0.7, CARDBOARD, false)
				put(side + 0.05, v + 0.95, side + 0.55, v + 1.7, 0.2 + lvl * 0.7, 0.5 + lvl * 0.7, CARDBOARD.darkened(0.1), false)
			v += 2.0
	put(W / 2 - 0.5, D - 1.3, W / 2 + 0.5, D - 0.3, 0.0, 0.15, WOOD_LIGHT)                   # pallet
	put(W / 2 - 0.45, D - 1.25, W / 2 + 0.45, D - 0.35, 0.15, 1.0, CARDBOARD)


func _locker() -> void:
	var u := 0.1
	while u + 0.4 < W:
		put(u, D - 0.5, u + 0.38, D - 0.05, 0.0, 1.8, Color(0.30, 0.42, 0.62))
		u += 0.4
	put(0.6, D / 2 - 0.2, W - 0.6, D / 2 + 0.2, 0.0, 0.45, WOOD_LIGHT)


func _vault() -> void:
	put(0.1, D - 0.6, W - 0.1, D - 0.05, 0.0, 2.2, STEEL)
	put(W / 2 - 0.5, 0.05, W / 2 + 0.5, 0.15, 0.0, 2.0, STEEL.darkened(0.2), false)


# ------------------------------------------------------------------ shops and food

func _shelf(u0: float, v0: float, u1: float, v1: float, h: float, base: Color) -> void:
	put_run(u0, v0, u1, v1, 0.0, h, base)
	var along_u := (u1 - u0) > (v1 - v0)
	var length := (u1 - u0) if along_u else (v1 - v0)
	var segs := maxi(1, int(length / 1.25))
	for lvl in 3:
		var h0 := 0.25 + lvl * (h - 0.4) / 3.0
		for sgi in segs:
			var f0 := float(sgi) / segs
			var f1 := float(sgi + 1) / segs
			var col := pick(PRODUCTS)
			if along_u:
				put(lerpf(u0, u1, f0) + 0.03, v0 - 0.04, lerpf(u0, u1, f1) - 0.03, v1 + 0.04, h0, h0 + 0.24, col, false)
			else:
				put(u0 - 0.04, lerpf(v0, v1, f0) + 0.03, u1 + 0.04, lerpf(v0, v1, f1) - 0.03, h0, h0 + 0.24, col, false)


func _hall_lockers() -> void:
	# School lockers along both walls of a corridor (cut around classroom doors and crossings).
	if W < D:
		return
	var col := pick([Color(0.20, 0.36, 0.62), Color(0.62, 0.16, 0.14), Color(0.30, 0.48, 0.32)])
	put_run(0.2, 0.0, W - 0.2, 0.32, 0.0, 1.85, col)
	put_run(0.2, D - 0.32, W - 0.2, D, 0.0, 1.85, col)


func _store(grocery: bool, small: bool) -> void:
	# Checkouts by the entrance, aisles of shelving front to back, coolers on the back wall.
	var front_zone := 2.8 if small else 4.2
	var n_check := clampi(int(W / 4.0), 1, 2 if small else 8)
	for n in n_check:
		var cu := W * (n + 0.5) / n_check
		put(cu - 0.45, 1.0, cu + 0.45, 2.8, 0.0, 0.92, DARK if grocery else WOOD_DARK)
		put(cu - 0.2, 1.3, cu + 0.2, 1.6, 0.92, 1.25, BLACK, false)                           # register
	var back := 1.0
	if grocery or small:
		var u := 0.2
		while u + 1.2 < W - 0.2:
			put(u, D - 0.85, u + 1.2, D - 0.05, 0.0, 2.0, WHITE)                             # cooler
			put(u + 0.05, D - 0.88, u + 1.15, D - 0.83, 0.3, 1.9, GLASS, false)
			for lvl in 4:
				put(u + 0.1, D - 0.8, u + 1.1, D - 0.3, 0.35 + lvl * 0.4, 0.55 + lvl * 0.4, pick(PRODUCTS), false)
			u += 1.25
		back = 1.9
	var pitch := 2.6
	var u2 := 1.0
	while u2 + 1.0 < W - 0.8:
		_shelf(u2, front_zone, u2 + 0.95, D - back - 1.4, 1.5 if small else 1.75, STEEL)
		u2 += pitch
	if grocery and W > 8.0:
		for n in 3:
			var cu := W * 0.2 + n * 1.8
			put(cu - 0.6, front_zone - 1.2, cu + 0.6, front_zone - 0.3, 0.0, 0.8, WOOD)       # produce
			put(cu - 0.55, front_zone - 1.15, cu + 0.55, front_zone - 0.35, 0.8, 0.95,
				pick([Color(0.3, 0.62, 0.22), Color(0.85, 0.20, 0.15), Color(0.95, 0.65, 0.15)]), false)


func _dining() -> void:
	put_run(0.3, D - 1.6, W - 0.3, D - 1.0, 0.0, 1.05, WOOD_DARK)                                # counter
	var u := 1.0
	while u < W - 0.8:
		var v := 1.4
		while v < D - 2.6:
			_table_chairs(u, v, 0.8, 0.8, 4 if rng.randf() < 0.6 else 2, WOOD, WOOD_DARK)
			v += 2.1
		u += 2.1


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
	put(0.5, D - 2.0, W - 0.5, D - 1.4, 0.0, 1.08, WOOD_DARK)                                  # bar
	put(0.3, D - 0.45, W - 0.3, D - 0.08, 0.0, 0.9, WOOD_DARK)                                 # back bar
	for n in int((W - 1.0) / 0.35):
		put(0.6 + n * 0.35, D - 0.4, 0.68 + n * 0.35, D - 0.32, 0.9, 1.2,
			pick([Color(0.3, 0.5, 0.2), Color(0.5, 0.3, 0.1), Color(0.8, 0.8, 0.7)]), false)  # bottles
	var u := 0.8
	while u < W - 0.6:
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
	put(0.1, D - 0.8, W - 0.1, D - 0.05, 0.0, 0.9, STEEL)                                     # line
	var u := 0.3
	while u + 0.9 < W:
		put(u, D - 0.75, u + 0.8, D - 0.1, 0.9, 0.95, BLACK, false)                            # burners
		u += 1.8
	put(0.1, 0.3, 0.8, minf(D - 1.2, 3.0), 0.0, 0.9, STEEL)                                   # prep table
	put(W - 0.95, 0.2, W - 0.1, 1.1, 0.0, 2.0, STEEL)                                         # walk-in fridge door


func _seats(col: Color, altar: bool) -> void:
	# Rows facing the back wall (altar / stage), with a centre aisle.
	put(0.5, D - 3.0, W - 0.5, D - 0.1, 0.0, 0.35 if altar else 0.8, WOOD if altar else DARK)   # platform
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
		v += 1.0


func _gym() -> void:
	var u := 0.5
	while u + 0.9 < W:
		put(u, D - 2.2, u + 0.8, D - 0.3, 0.0, 0.25, BLACK)                                    # treadmills
		put(u, D - 0.5, u + 0.8, D - 0.3, 0.25, 1.4, DARK, false)
		u += 1.2
	var v := 1.5
	while v < D - 3.5:
		put(0.4, v, 0.75, v + 1.2, 0.0, 0.45, Color(0.6, 0.1, 0.1))                             # bench
		put(1.4, v, 2.4, v + 0.3, 0.0, 1.7, STEEL)                                             # rack
		v += 2.5
	put(W * 0.5, 1.0, W - 0.5, D * 0.5, 0.0, 0.04, Color(0.2, 0.35, 0.6), false)              # mats


func _library() -> void:
	var u := 0.6
	while u + 0.6 < W * 0.65:
		_shelf(u, 2.0, u + 0.5, D - 1.2, 2.0, WOOD_DARK)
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
		put(0.4 + n * 3.0, D - 0.1, 1.8 + n * 3.0, D - 0.05, 1.0, 2.0, pick(PRODUCTS), false)  # paintings


func _warehouse() -> void:
	# Pallet racking rows along the depth, forklift aisles between them.
	var u := 1.0
	var h := minf(minf(6.0, _h - 0.6), maxf(2.5, (D + W) * 0.04 + 2.0))
	while u + 1.1 < W - 0.5:
		var v0 := 2.5
		var v1 := D - 1.0
		if v1 - v0 > 2.0:
			put_run(u, v0, u + 1.1, v1, 0.0, 0.08, RACK_BLUE, false)
			var v := v0
			while v < v1 - 0.1:
				put(u, v, u + 0.08, v + 0.08, 0.0, h, RACK_BLUE)                                 # uprights
				put(u + 1.02, v, u + 1.1, v + 0.08, 0.0, h, RACK_BLUE)
				v += 2.7
			for lvl in int(h / 1.5):
				var z := 0.1 + lvl * 1.5
				put_run(u, v0, u + 1.1, v1, z, z + 0.1, RACK_ORANGE, lvl > 0)                       # beams
				var vv := v0 + 0.1
				while vv + 1.0 < v1:
					if rng.randf() < 0.8:
						put(u + 0.1, vv, u + 1.0, vv + 1.1, z + 0.1, z + 1.2, CARDBOARD.darkened(rng.randf() * 0.2), false)
					vv += 1.3
		u += 4.2
	put(1.0, 0.6, 2.2, 1.8, 0.0, 0.15, WOOD_LIGHT)                                             # pallets
	put(1.05, 0.65, 2.15, 1.75, 0.15, 1.2, CARDBOARD)
	put(W - 2.4, 0.8, W - 1.2, 3.0, 0.0, 1.0, Color(0.95, 0.75, 0.1))                          # forklift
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
	put(u, v, u + 1.8, v + 4.5, 0.25, 0.95, col)
	put(u + 0.12, v + 1.2, u + 1.68, v + 3.3, 0.95, 1.4, col.darkened(0.3), false)
	for c in [[u - 0.02, v + 0.6], [u + 1.62, v + 0.6], [u - 0.02, v + 3.4], [u + 1.62, v + 3.4]]:
		put(c[0], c[1], c[0] + 0.2, c[1] + 0.6, 0.0, 0.6, BLACK, false)


func _garage() -> void:
	if W > 2.6 and D > 5.0:
		_car(W / 2 - 0.9, 0.6, pick(CARS))
	put(0.1, D - 0.7, minf(W - 0.1, 2.4), D - 0.1, 0.0, 0.9, WOOD)                              # workbench
	put(0.1, D - 0.4, minf(W - 0.1, 2.4), D - 0.1, 1.3, 2.0, STEEL.darkened(0.2), false)       # shelves


func _fire_bay() -> void:
	var u := 0.8
	while u + 2.6 < W - 2.0:
		put(u, 1.0, u + 2.5, minf(D - 1.0, 10.0), 0.3, 2.6, TRUCK_RED)                          # fire engine
		put(u + 0.1, 1.0, u + 2.4, 2.8, 2.6, 3.0, TRUCK_RED.darkened(0.2), false)
		put(u + 0.1, 2.9, u + 2.4, minf(D - 1.0, 10.0) - 0.2, 2.6, 2.75, STEEL, false)          # ladder
		u += 4.5
	var v := 0.5
	while v + 0.6 < D:
		put(W - 0.7, v, W - 0.1, v + 0.55, 0.0, 1.9, Color(0.85, 0.75, 0.2))                  # gear lockers
		v += 0.6


func _auto_bay() -> void:
	var u := 0.8
	while u + 2.2 < W - 0.5:
		put(u - 0.2, 1.5, u + 0.0, 6.5, 0.0, 1.6, STEEL)                                          # lift post
		_car(u + 0.2, 1.5, pick(CARS))
		u += 3.6
	put(0.1, D - 0.7, W - 0.1, D - 0.1, 0.0, 0.9, Color(0.7, 0.1, 0.1))                         # tool chests
	for n in 3:
		put(W - 1.0, 0.3 + n * 0.8, W - 0.3, 1.0 + n * 0.8, 0.0, 0.9, BLACK, false)             # tire stacks


func _lobby() -> void:
	put(W / 2 - 2.0, D - 2.0, W / 2 + 2.0, D - 1.3, 0.0, 1.1, WOOD_DARK)                       # ticket counter
	var v := 2.0
	while v < D - 3.0:
		put(0.8, v, W - 0.8, v + 0.5, 0.0, 0.45, WOOD)                                         # benches
		v += 2.0


func _bank() -> void:
	put(0.5, D - 2.4, W - 0.5, D - 1.7, 0.0, 1.1, WOOD_DARK)                                    # teller line
	put(0.5, D - 2.42, W - 0.5, D - 2.36, 1.1, 2.0, GLASS, false)
	_desk(0.4, 1.0, WOOD)
	if W > 5.0:
		_desk(W - 1.8, 1.0, WOOD)
	put(W / 2 - 0.6, 1.0, W / 2 + 0.6, 1.5, 0.0, 1.0, WOOD_LIGHT)                              # deposit slip table


func _salon() -> void:
	var u := 0.4
	while u + 0.9 < W:
		put(u, D - 0.25, u + 0.9, D - 0.05, 0.8, 1.9, GLASS, false)                             # mirror
		put(u, D - 0.55, u + 0.9, D - 0.1, 0.0, 0.8, WHITE)                                    # station
		put(u + 0.2, D - 1.4, u + 0.7, D - 0.9, 0.0, 0.55, BLACK)                              # chair
		u += 1.3
	put(0.4, 0.5, 2.0, 1.1, 0.0, 1.05, WHITE)                                                  # reception
	for n in mini(3, int(W / 1.0)):
		put(W - 0.8 - n * 0.9, 0.3, W - 0.2 - n * 0.9, 0.8, 0.0, 0.45, pick(FABRICS), false)
