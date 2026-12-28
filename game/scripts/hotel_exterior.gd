class_name HotelExterior
extends HospitalExterior
## The outside of the hotels on a tile: names in the chains' colors on the walls, the roof over the drive at the main door, the
## walkway along a motel's doors with their numbers, lamps and chairs, the gallery and stairs of its upper floor, air
## conditioners under the windows, and the sign by the road, which for a motel still says whether there is a room.
## Drawn like HospitalExterior. Safe on worker threads.

const WALK := 1.55                 ## how far a motel's walkway and galleries come out
const STAIR := 1.15                ## width of the stairs up to a gallery
const RISE := 0.185
const TREAD := 0.28
const EGGSHELL := Color(0.90, 0.89, 0.85, K.PAINT / 255.0)
const GREY_POLE := Color(0.52, 0.54, 0.55, K.STEEL / 255.0)
const NEON := Color(1.0, 0.22, 0.16)
const BOARDS_ := Color(0.42, 0.29, 0.18, K.PAINT / 255.0)
const WALL_NAMES := {"m": 1, "i": 1}
const FAR := 26.0                  ## the numbers on the doors are read from this far

static var flights = null          ## HotelTest: an Array to note the stairs of motels in, [tile, foot, top, floor of the top] on the map

var _reach_out := WALK                  ## of the walkway being made: deeper where the wall stands back from the rooms beside it
var _lanes := []                   ## where flights of stairs are already: [which floor they come from, from, to]
var _main: Color
var _ink: Color
var _other: Color


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	return _build_set(t, plans, occ, Hospital.near(Vector2i(t.i, t.j), 420.0, Hotels.KIND), HotelExterior.new(), HotelExterior.new())


func _site_tall(h: Dictionary, wings: Array, plans: Array) -> void:
	_wall_names(h, wings, plans)
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if not b.has("g") and not Hotels.has_over(b):
			_roof(h, b)
	if h.k == "h" and int(h.br) < 0:
		_roof_letters(h, wings)
	if h.n == "Grand Hotel" and h.main is Array and not wings.is_empty():
		_grand_porch(h, wings)
	_road_sign(h)


func _site_near(h: Dictionary, wings: Array, plans: Array) -> void:
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if plans[bi].is_empty():
			continue
		_ways_in(h, b, plans[bi])
		if Hotels.is_motel(b):
			for row: Array in b.hosp.w.m:
				_walkway(h, b, bi, plans[bi], row)
		elif int(h.br) >= 0 and not b.has("g") and not h.k in ["i", "c", "r"]:
			_bands(b, bi)
		_coolers(h, b, plans[bi])


func _paint_of(h: Dictionary) -> Color:
	var c := Hotels.colors(h)
	_main = c[0]
	_ink = c[1]
	_other = c[2]
	return _main


# ------------------------------------------------------------------ names

func _name_walls() -> int:
	return 2


func _letter_height(wall: float) -> float:
	return clampf(wall * 0.10, 0.42, 2.1)


## Not on the side with a motel's doors.
func _taken(plan: Dictionary, q: int) -> Array[Rect2]:
	if plan.get("hosp", {}).get("w", {}).has("m") and InteriorBuilder.all_doors(plan).any(func(d): return int(d.q) == q):
		return [Rect2(-100.0, -10.0, 1000.0, 100.0)]
	return super(plan, q)


func _name_on_wall(h: Dictionary, f: Array, _shut: bool) -> void:
	var half: float = f[4] * LETTER * f[6] * 0.5 + f[4] * 0.6
	var high: float = f[7] * 0.5
	var n: int = f[5].size()
	var old: bool = int(h.br) < 0 and (h.l in ["brick", "stone", "log", "tudor", "victorian", "shingle"])
	if old:
		# A dark board with a gold edge.
		box(-half - 0.06, half + 0.06, -high - 0.06, high + 0.06, 0.02, 0.10, Color(0.70, 0.56, 0.28, K.PAINT / 255.0))
		box(-half, half, -high, high, 0.10, 0.14, _of(_main.darkened(0.35), K.PAINT), ALL & ~BACK)
	else:
		box(-half, half, -high, high, 0.02, 0.18, _of(_main, K.STEEL))
		box(-half, half, -high - f[4] * 0.22, -high, 0.02, 0.20, _of(_other, K.PAINT))
	for k in n:
		_letters(f[5][k], 0.0, (float(n - 1) * 0.5 - k) * f[4] * 1.55, 0.15 if old else 0.19, f[4], Color(0.93, 0.80, 0.48) if old else _ink, half * 2.0 - f[4] * 0.5)


## An old city hotel has its name in tall red letters on the roof.
## The porch of the Grand Hotel on Mackinac Island, the longest in the world: white columns over three floors along its whole front.
func _grand_porch(h: Dictionary, wings: Array) -> void:
	const HIGH := 10.6
	const EVERY := 4.4
	var out := Hospital._way(h.main[2])
	var right := Vector2(out.y, -out.x)
	var fronts := []                           # [from, to, how far out]
	var fl := INF
	for bi: int in wings:
		var ring := InteriorBuilder._ring(_land.vec.buildings[bi])
		var turn := 1.0 if InteriorBuilder._signed_area(ring) > 0.0 else -1.0
		for q in ring.size():
			var a := ring[q]
			var b := ring[(q + 1) % ring.size()]
			if a.distance_to(b) > 4.0 and (Vector2(b.y - a.y, a.x - b.x).normalized() * turn).dot(out) > 0.96:
				fronts.append([minf(a.dot(right), b.dot(right)), maxf(a.dot(right), b.dot(right)), (a + b).dot(out) * 0.5, bi])
	var far: float = fronts.map(func(f): return f[2]).max()
	fronts = fronts.filter(func(f): return f[2] > far - 6.5)
	for f: Array in fronts:
		fl = minf(fl, float(_land.vec.buildings[f[3]].hosp.z))
	var x0: float = fronts.map(func(f): return f[0]).min()
	var x1: float = fronts.map(func(f): return f[1]).max()
	var deep := 3.8
	var mid := right * (x0 + x1) * 0.5 + out * far
	var half := (x1 - x0) * 0.5
	while deep > 2.2 and range(9).any(func(k): return _on_road(_land, mid + right * half * (k / 4.0 - 1.0) + out * deep, 0.2)):
		deep -= 0.4
	_face(mid, fl, out)
	var white := Color(0.95, 0.95, 0.92, K.PAINT / 255.0)
	var gold := Color(0.93, 0.72, 0.22, K.PAINT / 255.0)
	for f: Array in fronts:
		# Its floor and its roof, as deep as the wall there stands back.
		var a: float = f[0] - (x0 + x1) * 0.5
		var b: float = f[1] - (x0 + x1) * 0.5
		var z0: float = f[2] - far
		var low := 0.0
		for k in 7:
			low = minf(low, _ground(mid + right * lerpf(a, b, k / 6.0) + out * deep) - fl - 0.2)
		box(a, b, maxf(low, -5.0), -0.04, z0, deep, Color(0.55, 0.56, 0.54, K.PAINT / 255.0), ALL & ~BACK & ~BOTTOM)
		bump(a, b, maxf(low, -5.0), -0.04, z0, deep)
		box(a, b, HIGH, HIGH + 0.55, z0, deep + 0.35, white, ALL & ~BACK)
		bump(a, b, HIGH, HIGH + 0.55, z0, deep + 0.35)
	box(-half - 0.05, half + 0.05, HIGH - 0.18, HIGH + 0.02, deep + 0.05, deep + 0.38, gold, ALL)
	var n := maxi(2, roundi(half * 2.0 / EVERY))
	var door := (_door_at(h) - mid).dot(right)
	for k in n + 1:
		var x := lerpf(-half + 0.35, half - 0.35, float(k) / n)
		var z := deep - 0.40
		turned(x, z, [Vector2(0.42, -0.04), Vector2(0.42, 0.24), Vector2(0.30, 0.34), Vector2(0.26, HIGH - 0.5), Vector2(0.44, HIGH - 0.16), Vector2(0.44, HIGH)], 10, white)
		bump(x - 0.28, x + 0.28, -0.04, HIGH, z - 0.28, z + 0.28)
		if k == n:
			break
		var to := lerpf(-half + 0.35, half - 0.35, (k + 1.0) / n)
		if door > x - 0.5 and door < to + 0.5 or k % 9 == 4:
			# A way down to the street.
			var drop := -0.04 - (_ground(mid + right * (x + to) * 0.5 + out * (deep + 0.8)) - fl)
			if drop > 0.2 and drop < 3.5:
				var m := ceili(drop / RISE)
				for i in range(1, m):
					box(x + 0.5, to - 0.5, -0.04 - drop - 0.2, -0.04 - drop * i / m, deep + TREAD * (i - 1), deep + TREAD * i, CONCRETE, ALL & ~BACK & ~BOTTOM)
				_ramp(x + 0.5, to - 0.5, Vector2(deep, -0.04), Vector2(deep + TREAD * m, -0.04 - drop))
			continue
		_guard(Vector3(x + 0.28, 0, z), Vector3(to - 0.28, 0, z), white)


## Where on this tile its main door is.
func _door_at(h: Dictionary) -> Vector2:
	return Vector2(float(h.x) + float(h.main[0]) - _land.i * Hospital.TILE, (_land.j + 1) * Hospital.TILE - float(h.y0) - float(h.main[1]))


func _roof_letters(h: Dictionary, wings: Array) -> void:
	var best := []
	var to := Hospital._way(h.main[2]) if h.main is Array else Vector2.DOWN
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if int(b.hosp.w.f) < 6 or b.has("g"):
			continue
		var ring := InteriorBuilder._ring(b)
		var area := InteriorBuilder._signed_area(ring)
		for q in ring.size():
			var a := ring[q]
			var e := ring[(q + 1) % ring.size()] - a
			var seg := e.length()
			if seg < 9.0:
				continue
			e /= seg
			var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			var score := float(b.t) * 0.5 + out.dot(to) * 14.0 + minf(seg, 30.0) * 0.4
			if best.is_empty() or score > best[0]:
				best = [score, a + e * seg * 0.5 - out * 1.3, out, seg, float(b.t), b]
	if best.is_empty():
		return
	var text := String(h.n).to_upper()
	var room: float = best[3] - 1.6
	var size := minf(2.6, room / (LETTER * text.length()))
	if size < 0.7:
		return
	var half := size * LETTER * text.length() * 0.5
	_face(best[1], best[4], best[2])
	var y := 1.0
	for x: float in [-half, -half * 0.5, 0.0, half * 0.5, half]:
		rod(Vector3(x, 0, 0), Vector3(x, y + size, 0), 0.05, DARK_STEEL, 5)
		rod(Vector3(x, y + size * 0.8, 0), Vector3(x, 0, -1.4), 0.04, DARK_STEEL, 5)
	for yy: float in [y, y + size]:
		rod(Vector3(-half, yy, 0), Vector3(half, yy, 0), 0.05, DARK_STEEL, 5)
	bump(-half, half, y, y + size, -0.05, 0.05)
	_letters(text, 0.0, y + size * 0.5, 0.10, size, NEON, half * 2.0, 1500.0)
	_letters_back(text, y + size * 0.5, size, half * 2.0)


func _letters_back(text: String, y: float, size: float, w: float) -> void:
	var keep := at
	at = at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_letters(text, 0.0, y, 0.10, size, NEON.darkened(0.45), w, 900.0)
	at = keep


## A band in the chain's color under the edge of the roof.
func _bands(b: Dictionary, bi: int) -> void:
	var ring := InteriorBuilder._ring(b)
	var area := InteriorBuilder._signed_area(ring)
	var y: float = float(b.t)
	for q in ring.size():
		var a := ring[q]
		var e := ring[(q + 1) % ring.size()] - a
		var seg := e.length()
		if seg < 1.0:
			continue
		e /= seg
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		if InteriorBuilder.neighbour_top(_occ, a + e * seg * 0.5 + out * 0.4, bi) > y - 0.8:
			continue
		_face(a + e * seg * 0.5, y, out)
		box(-seg * 0.5 - 0.06, seg * 0.5 + 0.06, -0.34, 0.03, 0.0, 0.07, _of(_main, K.PAINT), ALL & ~BACK)
		box(-seg * 0.5 - 0.06, seg * 0.5 + 0.06, -0.44, -0.34, 0.0, 0.05, _of(_other, K.PAINT), ALL & ~(BACK | TOP))


## Under the windows of guest rooms: the grille of the machine that heats and cools them.
func _coolers(h: Dictionary, b: Dictionary, plan: Dictionary) -> void:
	if h.k in ["i", "c"] or h.n == "Grand Hotel" or Hotels.hall_of(b) != "" or int(b.hosp.w.f) > 9:
		return
	var look: Dictionary = plan.get("facade", {})
	if look.is_empty():
		return
	var ring := InteriorBuilder._ring(b)
	var area := InteriorBuilder._signed_area(ring)
	var c := Color(0.60, 0.59, 0.55, K.PAINT / 255.0) if int(h.i) % 2 else Color(0.34, 0.33, 0.32, K.PAINT / 255.0)
	detail(true)
	for q in ring.size():
		var a := ring[q]
		var e := (ring[(q + 1) % ring.size()] - a).normalized()
		var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
		for r: Rect2 in Facade.openings(look, look.walls[q]):
			var low := fposmod(r.position.y, float(look.storey))
			if low < 0.5 or low > 1.3 or r.position.y < look.storey and not Hotels.is_motel(b) and int(b.hosp.main) == 1:
				continue
			_face(a + e * (r.position.x + r.size.x * 0.5), float(look.floor) + r.position.y - 0.06, out)
			var high := minf(0.40, low - 0.12)
			box(-0.52, 0.52, -high, 0.0, 0.0, 0.10 if Hotels.is_motel(b) else 0.03, c, ALL & ~BACK)
			for k in 3:
				box(-0.48, 0.48, -high * (0.3 + 0.25 * k) - 0.02, -high * (0.3 + 0.25 * k), 0.0, 0.11 if Hotels.is_motel(b) else 0.036, c.darkened(0.4), FRONT)
	detail(false)


# ------------------------------------------------------------------ a motel's walkway

## From where to where along a wall there is room before it.
func _open(a: Vector2, e: Vector2, seg: float, out: Vector2, bi: int) -> Vector2:
	var best := Vector2.ZERO
	var from := -1.0
	var n := maxi(2, ceili(seg / 0.8))
	for k in n + 1:
		var p := a + e * clampf(seg * k / n, 0.1, seg - 0.1)
		var ok := not InteriorBuilder._inside_other(_occ, p + out * 0.5, bi) and not InteriorBuilder._inside_other(_occ, p + out * WALK, bi)
		if ok and from < 0.0:
			from = seg * k / n
		if from >= 0.0 and (not ok or k == n):
			var to := seg * (k if ok else k - 1) / n
			if to - from > best.y - best.x:
				best = Vector2(from, to)
			from = -1.0
	return best


## How a row of rooms goes on in the same wing where the wall steps back or forth: "back", how much deeper its walkway is so that
## all have one edge; "low", "high", whether another one joins at its left and right end; "longest", whether it is the one of them
## that gets the stairs.
func _beside(b: Dictionary, ring: PackedVector2Array, q: int, out: Vector2) -> Dictionary:
	var right := Vector2(out.y, -out.x)
	var rows := []                            # [from, to, how far out, which wall]
	for row: Array in b.hosp.w.m:
		var k := int(row[0])
		if k >= ring.size():
			continue
		var p := ring[k]
		var e := ring[(k + 1) % ring.size()]
		var n := Vector2(e.y - p.y, p.x - e.x).normalized() * (1.0 if InteriorBuilder._signed_area(ring) > 0.0 else -1.0)
		if n.dot(out) > 0.98:
			rows.append([minf(p.dot(right), e.dot(right)), maxf(p.dot(right), e.dot(right)), (p + e).dot(out) * 0.5, k])
	rows.sort_custom(func(x, y): return x[0] < y[0])
	var me := rows.find_custom(func(r): return r[3] == q)
	if me < 0:
		return {"back": 0.0, "low": false, "high": false, "longest": true}
	var joins := func(i: int) -> bool: return i >= 0 and i + 1 < rows.size() and absf(rows[i + 1][0] - rows[i][1]) < 0.4 and absf(rows[i + 1][2] - rows[i][2]) < 3.2
	var i0 := me
	while joins.call(i0 - 1):
		i0 -= 1
	var i1 := me
	while joins.call(i1):
		i1 += 1
	var group := rows.slice(i0, i1 + 1)
	var most: float = group.map(func(r): return r[2]).max()
	var long: float = group.map(func(r): return r[1] - r[0]).max()
	var first: int = group.find_custom(func(r): return r[1] - r[0] > long - 0.01)
	return {"back": clampf(most - rows[me][2], 0.0, 6.0), "low": me > i0, "high": me < i1, "longest": i0 + first == me}


func _walkway(h: Dictionary, b: Dictionary, bi: int, plan: Dictionary, row: Array) -> void:
	var ring := InteriorBuilder._ring(b)
	var q := int(row[0])
	if q >= ring.size():
		return
	var a := ring[q]
	var e := ring[(q + 1) % ring.size()] - a
	var seg := e.length()
	e /= seg
	var out := Vector2(e.y, -e.x) if InteriorBuilder._signed_area(ring) > 0.0 else Vector2(-e.y, e.x)
	var free := _open(a, e, seg, out, bi)
	if free.y - free.x < 2.0:
		return
	var right := Vector2(out.y, -out.x)
	var way := e.dot(right)
	var mid := a + e * (free.x + free.y) * 0.5
	var half := (free.y - free.x) * 0.5
	var up := Hotels.up(b)
	var fl: float = b.hosp.z
	var beside := _beside(b, ring, q, out)
	_reach_out = WALK + beside.back
	_court = {}
	_floor = fl
	_face(mid, fl, out)
	var slab := Color(0.60, 0.59, 0.56, K.TERRAZZO / 255.0)
	var trim := _of(_main, K.PAINT) if int(h.i) % 3 else EGGSHELL
	var lowest := -0.35
	if up == 0:
		for k in 9:
			lowest = minf(lowest, _ground(mid + right * half * (k / 4.0 - 1.0) + out * _reach_out) - fl - 0.15)
		lowest = maxf(lowest, -4.0)
	# What one walks on.
	var under := lowest if up == 0 else -0.26
	box(-half, half, under, -0.03, 0.0, _reach_out, slab, ALL & ~BACK & ~(BOTTOM if up == 0 else 0))
	bump(-half, half, under, -0.03, 0.0, _reach_out)
	if up > 0:
		box(-half, half, -0.28, 0.0, _reach_out, _reach_out + 0.03, trim, ALL & ~BACK)
	elif lowest < -0.5:
		_steps_down(mid, right, out, half, fl)
	# Posts, one for every two rooms.
	var n := maxi(1, roundi(half * 2.0 / 7.6))
	var over := Hotels.has_over(b)
	var top := 2.45 if not over else Hotels.MOTEL_HIGH - 0.26
	var thick := [0.05, 0.09, 0.07][int(h.i) % 3] as float
	for k in n + 1:
		var x := lerpf(-half + 0.12, half - 0.12, float(k) / n)
		if thick < 0.06:
			rod(Vector3(x, -0.03, _reach_out - 0.12), Vector3(x, top, _reach_out - 0.12), thick, trim, 7)
		else:
			box(x - thick, x + thick, -0.03, top, _reach_out - 0.12 - thick, _reach_out - 0.12 + thick, trim, SIDES)
		bump(x - 0.07, x + 0.07, 0.0, top, _reach_out - 0.19, _reach_out - 0.05)
	if not over:
		# Its roof.
		box(-half, half, top, top + 0.20, 0.0, _reach_out + 0.22, EGGSHELL, ALL & ~BACK)
		box(-half - 0.02, half + 0.02, top - 0.02, top + 0.22, _reach_out + 0.22, _reach_out + 0.26, trim, ALL & ~BACK)
		bump(-half, half, top, top + 0.20, 0.0, _reach_out + 0.22)
	# Stairs, and the railing between them.
	var gaps := []
	if up > 0:
		for s: Array in _stairs(b, bi, mid, right, out, half, n) if beside.longest else []:
			gaps.append(_stair(s[0], s[1], up, trim, slab))
			if over:
				# What comes down here from two floors up lands on a piece of its own beside this gallery.
				var foot: float = s[0] + s[1] * (STAIR + ceili(Hotels.MOTEL_HIGH / RISE) * TREAD)
				gaps.append(Vector2(minf(foot, foot + s[1] * STAIR), maxf(foot, foot + s[1] * STAIR)))
		_railing(h, half, gaps, trim, beside.low, beside.high)
	_doors(h, b, plan, q, mid, right, out)
	_chairs(h, b, plan, q, a, e, mid, right, half, way)


## Where the ground falls away before a motel: steps at every post would look odd, so a flight in the middle and at both ends.
func _steps_down(mid: Vector2, right: Vector2, out: Vector2, half: float, fl: float) -> void:
	for x: float in ([-half + 1.2, 0.0, half - 1.2] if half > 6.0 else [0.0]):
		var drop := fl - 0.03 - _ground(mid + right * x + out * (_reach_out + 0.6))
		if drop < 0.3 or drop > 3.0:
			continue
		var n := ceili(drop / RISE)
		for k in range(1, n):
			box(x - 0.9, x + 0.9, -0.03 - drop - 0.2, -0.03 - drop * k / n, _reach_out + TREAD * (k - 1), _reach_out + TREAD * k, CONCRETE, ALL & ~BACK & ~BOTTOM)
		_ramp(x - 0.9, x + 0.9, Vector2(_reach_out, -0.03), Vector2(_reach_out + TREAD * n, -0.03 - drop))


## A slope one walks on, over x0 .. x1, from [z, y] to [z, y].
func _ramp(x0: float, x1: float, a: Vector2, b: Vector2) -> void:
	for p: Vector3 in [Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x)]:
		solid.append(at * p)


## Where stairs go down from a gallery: [[x they start at, which way they go down], ...]. At its ends, or halfway where something
## stands there.
func _stairs(b: Dictionary, bi: int, mid: Vector2, right: Vector2, out: Vector2, half: float, n: int) -> Array:
	var run := Hotels.MOTEL_HIGH / RISE * TREAD + STAIR
	var walks := _other_walks(b)
	var up := Hotels.up(b)
	var found := []
	for f: Array in [[-1.0, 1.0], [1.0, -1.0], [-0.4, 1.0], [0.4, -1.0], [0.1, 1.0], [-0.1, -1.0], [-0.4, -1.0], [0.4, 1.0]]:
		var bad := 0.0 if absf(f[0]) == 1.0 else 1.5
		var far := 0.0
		while far < run + 1.6:
			var p: Vector2 = mid + right * (f[0] * half + f[1] * far) + out * (_reach_out + STAIR * 0.6)
			if InteriorBuilder._inside_other(_occ, p, bi) or InteriorBuilder._inside_other(_occ, p + out * 0.6, bi):
				bad += 4.0
			elif _lanes.any(func(l): return l[0] == up and Geometry2D.get_closest_point_to_segment(p, l[1], l[2]).distance_to(p) < STAIR + 0.4):
				bad += 4.0
			elif walks.any(func(w): return Geometry2D.get_closest_point_to_segment(p, w[0], w[1]).distance_to(p) < WALK + STAIR * 0.5 + 0.5):
				bad += 3.0
			elif _on_road(_land, p, 0.3):
				bad += 1.0
			far += 1.2
		if absf(f[0]) == 1.0 and half * 2.0 < run + 1.5:
			bad += 2.0
		found.append([bad, f[0] * half, f[1]])
	var second: Array = found[1] if found[0][0] <= found[1][0] else found[0]
	found.sort_custom(func(p, q): return p[0] < q[0])
	var out_ := [[found[0][1], found[0][2]]]
	if n >= 5 and half * 2.0 > run * 2.0 + 4.0 and second[0] == 0.0 and absf(found[0][1]) == half and found[0][1] != second[1]:
		out_.append([second[1], second[2]])
	for f: Array in out_:
		var from: Vector2 = mid + right * f[0] + out * (_reach_out + STAIR * 0.6)
		_lanes.append([up, from, from + right * f[1] * (run + 1.0)])
	return out_


## The walls of the other motel wings around that have a walkway or a gallery before them.
func _other_walks(b: Dictionary) -> Array:
	var list := []
	for o: Dictionary in _land.vec.buildings:
		if Hotels.is_motel(o) and Hotels.up(o) == 0 and o.hosp.w.o != b.hosp.w.o:
			var ring := InteriorBuilder._ring(o)
			for row: Array in o.hosp.w.m:
				if int(row[0]) < ring.size():
					list.append([ring[int(row[0])], ring[(int(row[0]) + 1) % ring.size()]])
	return list


## One flight along the outer edge of a gallery, from its end at x down to the floor below. Returns the gap it needs in the railing.
func _stair(x: float, way: float, up: int, trim: Color, slab: Color) -> Vector2:
	var z0 := _reach_out
	var z1 := _reach_out + STAIR
	var x1 := x + way * STAIR
	box(minf(x, x1), maxf(x, x1), -0.26, -0.03, z0, z1, slab, ALL & ~BACK)
	bump(minf(x, x1), maxf(x, x1), -0.26, -0.03, z0, z1)
	# Down to the ground, or to the gallery below.
	var drop := Hotels.MOTEL_HIGH
	if up == 1:
		for _k in 3:
			var p := at * Vector3(x1 + way * drop / RISE * TREAD, 0, (z0 + z1) * 0.5)
			drop = clampf(_floor - 0.03 - MapTileBuilder.height_at(_land, p.x, p.z), 1.6, 5.5)
	var n := ceili(drop / RISE)
	var run := n * TREAD
	var foot := x1 + way * run
	for k in range(1, n):
		var xa := x1 + way * TREAD * (k - 1)
		var xb := x1 + way * (TREAD * k + 0.02)
		var y := -0.03 - drop * k / n
		box(minf(xa, xb), maxf(xa, xb), y - 0.05, y, z0 + 0.04, z1 - 0.04, slab, ALL)
	for z: float in [z0 + 0.02, z1 - 0.02]:
		var hand := 1.0
		_slope(Vector3(x1, -0.03, z), Vector3(foot, -0.03 - drop, z), 0.26, 0.05, trim)
		bar([Vector3(x1, hand, z), Vector3(foot - way * TREAD, hand - drop + 0.1, z)], 0.025, trim, 6)
		bar([Vector3(x1, hand * 0.5, z), Vector3(foot - way * TREAD, hand * 0.5 - drop + 0.1, z)], 0.018, trim, 5)
		for k in 5:
			var f := lerpf(0.02, 0.96, k / 4.0)
			var p := Vector3(lerpf(x1, foot, f), -0.03 - drop * f, z)
			rod(p, p + Vector3(0, hand, 0), 0.02, trim, 5)
		for p: Vector3 in [Vector3(x1, -0.2, z), Vector3(foot, -0.2 - drop, z), Vector3(foot, hand - drop, z), Vector3(x1, -0.2, z), Vector3(foot, hand - drop, z), Vector3(x1, hand, z)]:
			solid.append(at * p)
	for p: Vector3 in [Vector3(x1, -0.03, z0), Vector3(foot, -0.03 - drop, z0), Vector3(foot, -0.03 - drop, z1), Vector3(x1, -0.03, z0), Vector3(foot, -0.03 - drop, z1), Vector3(x1, -0.03, z1)]:
		solid.append(at * p)
	# Round the landing.
	_guard(Vector3(x, 0, z0), Vector3(x, 0, z1), trim)
	_guard(Vector3(x, 0, z1), Vector3(x1, 0, z1), trim)
	for c: float in [x, x1]:
		var foot_y := -0.03 - Hotels.MOTEL_HIGH if up > 1 else -drop - 0.3
		rod(Vector3(c, foot_y, z1 - 0.06), Vector3(c, -0.26, z1 - 0.06), 0.05, trim, 6)
	if up > 1:
		# It ends beside the gallery below, on a piece added to that.
		var y := -0.03 - drop
		var e := foot + way * STAIR
		box(minf(foot, e), maxf(foot, e), y - 0.23, y, z0, z1, slab, ALL)
		bump(minf(foot, e), maxf(foot, e), y - 0.23, y, z0, z1)
		at.origin.y -= drop + 0.0
		_guard(Vector3(foot, 0, z1), Vector3(e, 0, z1), trim)
		_guard(Vector3(e, 0, z0), Vector3(e, 0, z1), trim)
		at.origin.y += drop
	if flights is Array:
		var low := at * Vector3(foot, -drop, (z0 + z1) * 0.5)
		var high := at * Vector3(x1 - way * 0.3, 0.0, (z0 + z1) * 0.5)
		var door := at * Vector3(x1 - way * 0.3, 0.0, _reach_out * 0.5)
		flights.append([Vector2i(_land.i, _land.j), Vector2(low.x, low.z), Vector2(high.x, high.z), Vector2(door.x, door.z), _floor - drop, _floor])
	return Vector2(minf(x, x1), maxf(x, x1))


## A board from a to b on edge, `high` tall.
func _slope(a: Vector3, b: Vector3, high: float, thick: float, col: Color) -> void:
	var d := Vector3(0, high, 0)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(0, 0, s * thick * 0.5)
		if (b.x > a.x) == (s > 0.0):
			_plain(a + o - d, b + o - d, b + o, a + o, Vector3(0, 0, s), col)
		else:
			_plain(b + o - d, a + o - d, a + o, b + o, Vector3(0, 0, s), col)


## Railing from a to b (along x or z) round what is up high, with something to stop at.
func _guard(a: Vector3, b: Vector3, col: Color) -> void:
	var l := a.distance_to(b)
	if l < 0.1:
		return
	var d := (b - a) / l
	for y: float in [0.10, 0.55, 1.05]:
		rod(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.025 if y > 1.0 else 0.016, col, 5)
	for k in maxi(1, ceili(l / 1.6)) + 1:
		var p := a + d * l * k / maxi(1, ceili(l / 1.6))
		rod(p + Vector3(0, -0.05, 0), p + Vector3(0, 1.05, 0), 0.022, col, 5)
	detail(true)
	for k in int(l / 0.16):
		var p := a + d * 0.16 * (k + 0.5)
		box(p.x - 0.008, p.x + 0.008, 0.10, 1.03, p.z - 0.008, p.z + 0.008, col, SIDES)
	detail(false)
	bump(minf(a.x, b.x) - 0.02, maxf(a.x, b.x) + 0.02, -0.03, 1.08, minf(a.z, b.z) - 0.02, maxf(a.z, b.z) + 0.02)


func _railing(h: Dictionary, half: float, gaps: Array, trim: Color, low: bool, high: bool) -> void:
	var pieces := [[-half, half]]
	for g: Vector2 in gaps:
		pieces = InteriorBuilder._cut(pieces, g.x, g.y)
	for p: Array in pieces:
		_guard(Vector3(p[0], 0, _reach_out - 0.03), Vector3(p[1], 0, _reach_out - 0.03), trim)
		if int(h.i) % 4 == 1 and p[1] - p[0] > 3.0:
			# Boards in the second color between the posts.
			var n := roundi((p[1] - p[0]) / 3.8)
			for k in n:
				var x0 := lerpf(p[0], p[1], (k + 0.12) / n)
				var x1 := lerpf(p[0], p[1], (k + 0.88) / n)
				box(x0, x1, 0.16, 0.98, _reach_out - 0.06, _reach_out - 0.01, _of(_other, K.PAINT), ALL)
	for s: float in [-1.0, 1.0]:
		if low if s < 0.0 else high:
			continue                       # the gallery goes on
		_guard(Vector3(s * (half - 0.02), 0, 0.0), Vector3(s * (half - 0.02), 0, _reach_out - 0.03), trim)


func _doors(h: Dictionary, b: Dictionary, plan: Dictionary, q: int, mid: Vector2, right: Vector2, out: Vector2) -> void:
	var lamp := Color(1.0, 0.92, 0.72, GLOWS)
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if int(d.q) != q or not d.has("room"):
			continue
		var x: float = (d.c - mid).dot(right)
		var side_ := 1.0 if absf(x + 0.8) > absf(x - 0.8) else -1.0
		detail(true)
		box(x - 0.09, x + 0.09, 2.18, 2.34, 0.0, 0.10, DARK_STEEL, ALL & ~BACK)
		box(x - 0.07, x + 0.07, 2.13, 2.18, 0.01, 0.09, lamp, ALL & ~BACK)
		var office: bool = d.use == "main"
		if not office:
			var nx := x + side_ * (InteriorBuilder.DOOR_W * 0.5 + 0.24)
			box(nx - 0.15, nx + 0.15, 1.52, 1.74, 0.0, 0.025, _of(_main, K.PAINT), ALL & ~BACK)
			_letters(str(Hotels.number(b, d)), nx, 1.63, 0.034, 0.12, _ink, 0.26, FAR)
		detail(false)
		if office and Hotels.up(b) == 0:
			box(x - 0.95, x + 0.95, 2.05 + 0.38, 2.05 + 0.40, _reach_out - 0.4, _reach_out - 0.3, DARK_STEEL, ALL)
			box(x - 0.85, x + 0.85, 2.70, 3.14, _reach_out + 0.10, _reach_out + 0.22, _of(_other, K.STEEL), ALL)
			_letters("OFFICE", x, 2.92, _reach_out + 0.23, 0.30, Color(1, 0.98, 0.92) if _other.get_luminance() < 0.6 else Color(0.12, 0.12, 0.14), 1.5, 160.0)


## A chair of bent steel by some of the doors, and buckets of sand for the smokers.
func _chairs(h: Dictionary, b: Dictionary, plan: Dictionary, q: int, a: Vector2, e: Vector2, mid: Vector2, right: Vector2, half: float, _way: float) -> void:
	var look: Dictionary = plan.get("facade", {})
	if look.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([b.hosp.id, q])
	for w: Rect2 in Facade.openings(look, look.walls[q]):
		var x := (a + e * (w.position.x + w.size.x * 0.5) - mid).dot(right)
		if absf(x) > half - 0.5 or r.randf() > 0.42:
			continue
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, r.randf_range(-0.25, 0.25)), Vector3(x + r.randf_range(-0.2, 0.2), -0.03, 0.50))
		detail(true)
		_shell_chair(_of([_main, _other, EGGSHELL][r.randi() % 3], K.ENAMEL))
		detail(false)
		at = keep


func _shell_chair(c: Color) -> void:
	box(-0.24, 0.24, 0.40, 0.44, -0.20, 0.26, c, ALL)
	_plain(Vector3(-0.27, 0.42, -0.18), Vector3(0.27, 0.42, -0.18), Vector3(0.22, 0.92, -0.32), Vector3(-0.22, 0.92, -0.32), Vector3(0, 0.27, 0.96), c)
	_plain(Vector3(0.27, 0.42, -0.19), Vector3(-0.27, 0.42, -0.19), Vector3(-0.22, 0.92, -0.33), Vector3(0.22, 0.92, -0.33), Vector3(0, -0.27, -0.96), c)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(s * 0.27, 0.0, -0.26), Vector3(s * 0.27, 0.02, 0.24), Vector3(s * 0.29, 0.62, 0.22), Vector3(s * 0.27, 0.64, -0.24)], 0.016, EGGSHELL, 5)


# ------------------------------------------------------------------ ways in

func _ways_in(h: Dictionary, b: Dictionary, plan: Dictionary) -> void:
	var by := {}
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") in ["main", "side"]:
			if not by.has(d.use):
				by[d.use] = []
			by[d.use].append(d)
	if Hotels.is_motel(b):
		if Hotels.up(b) == 0 and by.has("main") and absi(hash([h.x, "drive"])) % 100 < 55:
			_office_roof(h, b, bi_of(b), by.main[0])
		return
	for use: String in by:
		var doors: Array = by[use]
		var c := Vector2.ZERO
		for d: Dictionary in doors:
			c += d.c / doors.size()
		var out: Vector2 = -(doors[0]["in"] as Vector2)
		_floor = b.hosp.z
		_face(c, _floor, out)
		var ring := InteriorBuilder._ring(b)
		var q: int = doors[0].q
		var right := Vector2(out.y, -out.x)
		var a := (ring[q] - c).dot(right)
		var e := (ring[(q + 1) % ring.size()] - c).dot(right)
		var half := minf(maxf(-a, -e), maxf(a, e))
		_court = doors[0].get("court", {})
		if not _court.is_empty():
			_build_court()
		if use == "side" or half < 1.0:
			detail(true)
			soft(-0.75, 0.75, 2.44, 2.54, 0.0, 0.85, 0.02, _of(_main, K.STEEL))
			detail(false)
			var name := String(b.hosp.name)
			if name != String(h.n):
				_name_plate(name, 2.92, half * 2.0 - 0.3)
			continue
		if h.k == "i":
			_porch(h, c, out, right, minf(half, 3.2))
		elif h.k == "h" and int(h.br) < 0 and int(h.y) > 0 and int(h.y) < 1950:
			_marquee(h, c, out, right, minf(half, 3.4))
		else:
			_drive(h, c, out, right, minf(half, 5.6), 9.5 if h.k in ["c", "r", "w"] else 8.2)


func bi_of(b: Dictionary) -> int:
	return _land.vec.buildings.find(b)


## The roof over the drive at the main door, on piers of stone.
func _drive(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float, most: float, y := 3.0) -> void:
	var deep := _depth(c, out, right, half, most)
	var top := y + 0.70
	box(-half, half, y, y + 0.10, 0.0, deep, EGGSHELL, BOTTOM)
	box(-half, half, y, top, 0.0, deep, _of(_main, K.STEEL), SIDES & ~BACK | TOP)
	box(-half - 0.04, half + 0.04, y, y + 0.12, 0.0, deep + 0.04, _of(_other, K.PAINT), SIDES & ~BACK)
	bump(-half, half, y, top, 0.0, deep)
	if deep > 2.6:
		var spots := [Vector2(-half + 0.5, deep - 0.55), Vector2(half - 0.5, deep - 0.55)]
		if deep > 6.0:
			spots.append_array([Vector2(-half + 0.5, 1.9), Vector2(half - 0.5, 1.9)])
		_posts(c, out, right, spots, y, _stone(h))
	var text := String(h.n) if int(h.br) >= 0 else "WELCOME"
	_letters(text, 0.0, y + 0.41, deep + 0.05, minf(0.42, (half * 2.0 - 0.6) / (LETTER * text.length())), _ink, half * 2.0 - 0.4, 220.0)
	detail(true)
	for x: float in [-half * 0.55, 0.0, half * 0.55]:
		for z: float in ([deep * 0.3, deep * 0.72] if deep > 2.6 else [deep * 0.5]):
			box(x - 0.16, x + 0.16, y - 0.012, y, z - 0.16, z + 0.16, Color(1.0, 0.95, 0.84, GLOWS), BOTTOM)
	if h.k == "c":
		# Bulbs round the edge.
		for k in int(half * 2.0 / 0.4):
			var x := -half + 0.2 + k * 0.4
			box(x - 0.05, x + 0.05, top - 0.10, top, deep, deep + 0.06, Color(1.0, 0.84, 0.40, GLOWS), ALL & ~BACK)
	detail(false)
	# A cart for the luggage, and a bench.
	if half > 3.2 and deep > 2.0:
		for s: float in [-1.0, 1.0]:
			var p := c + right * s * (half - 1.0) + out * 0.7
			if absf(_ground(p) - _floor) > 0.4:
				continue
			var keep := at
			at = at * Transform3D(Basis.IDENTITY, Vector3(s * (half - 1.15), _ground(p) - _floor, 0.55))
			if s > 0.0:
				_cart()
			else:
				for k: float in [-0.62, 0.62]:
					box(k - 0.05, k + 0.05, 0.0, 0.42, -0.20, 0.20, DARK_STEEL, SIDES)
				box(-0.75, 0.75, 0.42, 0.47, -0.22, 0.22, BOARDS_, ALL)
				box(-0.75, 0.75, 0.58, 0.88, -0.24, -0.20, BOARDS_, ALL)
				bump(-0.75, 0.75, 0.0, 0.85, -0.24, 0.22)
			at = keep


## A brass luggage cart.
func _cart() -> void:
	var brass := Color(0.80, 0.62, 0.28, K.STEEL / 255.0)
	box(-0.52, 0.52, 0.16, 0.22, -0.30, 0.30, Color(0.42, 0.10, 0.12, K.CLOTH / 255.0), ALL)
	for s: float in [-1.0, 1.0]:
		bar([Vector3(s * 0.50, 0.2, -0.28), Vector3(s * 0.50, 1.45, -0.28), Vector3(s * 0.40, 1.72, 0.0), Vector3(s * 0.50, 1.45, 0.28), Vector3(s * 0.50, 0.2, 0.28)], 0.022, brass, 6)
		for z: float in [-0.24, 0.24]:
			box(s * 0.42 - 0.03, s * 0.42 + 0.03, 0.0, 0.16, z - 0.07, z + 0.07, DARK_STEEL, ALL)
	rod(Vector3(-0.40, 1.72, 0.0), Vector3(0.40, 1.72, 0.0), 0.022, brass, 6)
	bump(-0.52, 0.52, 0.0, 0.9, -0.30, 0.30)


## Over the walk of an old city hotel: hung from the wall by chains, lamps in its edge.
func _marquee(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float) -> void:
	var deep := _depth(c, out, right, half, 2.6)
	var y := 3.05
	box(-half, half, y, y + 0.55, 0.0, deep, _of(_main.darkened(0.2), K.STEEL), ALL & ~BACK)
	box(-half - 0.05, half + 0.05, y + 0.47, y + 0.58, 0.0, deep + 0.05, Color(0.78, 0.62, 0.30, K.STEEL / 255.0), ALL & ~BACK)
	box(-half - 0.05, half + 0.05, y - 0.02, y + 0.06, 0.0, deep + 0.05, Color(0.78, 0.62, 0.30, K.STEEL / 255.0), ALL & ~BACK)
	bump(-half, half, y, y + 0.55, 0.0, deep)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(s * (half - 0.3), y + 0.55, deep - 0.3), Vector3(s * (half - 0.3), y + 1.9, 0.0), 0.022, DARK_STEEL, 5)
	var text := String(h.n).to_upper()
	_letters(text, 0.0, y + 0.27, deep + 0.03, minf(0.30, (half * 2.0 - 0.4) / (LETTER * text.length())), Color(0.96, 0.84, 0.52), half * 2.0 - 0.3, 220.0)
	detail(true)
	for k in int(half * 2.0 / 0.5):
		var x := -half + 0.25 + k * 0.5
		box(x - 0.05, x + 0.05, y - 0.05, y - 0.02, deep - 0.16, deep - 0.06, Color(1.0, 0.90, 0.66, GLOWS), ALL)
	detail(false)


## An inn has a porch.
func _porch(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float) -> void:
	var deep := _depth(c, out, right, half, 2.4)
	var y := 2.52
	var col := BOARDS_ if h.l in ["log", "knotty", "alpine", "tudor"] else EGGSHELL
	box(-half, half, y, y + 0.16, 0.0, deep, col, ALL & ~BACK)
	bump(-half, half, y, y + 0.16, 0.0, deep)
	for x: float in [-half + 0.12, half - 0.12]:
		var p := c + right * x + out * (deep - 0.15)
		if _on_road(_land, p, 0.2) or InteriorBuilder._inside_other(_occ, p, -1):
			continue
		var foot := _ground(p) - _floor - 0.2
		box(x - 0.09, x + 0.09, foot, y, deep - 0.24, deep - 0.06, col, SIDES)
		bump(x - 0.09, x + 0.09, foot, y, deep - 0.24, deep - 0.06)
	var text := String(h.n)
	var size := minf(0.20, (half * 2.0 - 0.6) / (LETTER * text.length()))
	var w := size * LETTER * text.length() * 0.5 + 0.2
	for s: float in [-1.0, 1.0]:
		rod(Vector3(s * (w - 0.1), y, deep - 0.12), Vector3(s * (w - 0.1), y - 0.10, deep - 0.12), 0.012, DARK_STEEL, 4)
	box(-w, w, y + 0.16, y + 0.60, deep - 0.10, deep - 0.05, _of(_main, K.PAINT), ALL)
	_letters(text, 0.0, y + 0.38, deep - 0.04, size, _ink, w * 2.0 - 0.15, 120.0)


## Cars stop under it before a motel's office.
func _office_roof(h: Dictionary, b: Dictionary, bi: int, d: Dictionary) -> void:
	var out: Vector2 = -(d["in"] as Vector2)
	var right := Vector2(out.y, -out.x)
	_floor = b.hosp.z
	_court = {}
	var c: Vector2 = d.c + out * (WALK + 0.28)
	if InteriorBuilder._inside_other(_occ, c + out * 5.0, bi) or _on_road(_land, c + out * 5.2, 0.5):
		return
	_face(c, _floor, out)
	var half := 2.7
	var deep := _depth(c, out, right, half, 5.4)
	if deep < 3.5:
		return
	var y := 2.62
	var tilt := 0.55 if int(h.i) % 2 else 0.0
	var a := [Vector3(-half, y, 0), Vector3(half, y, 0), Vector3(half, y + tilt, deep), Vector3(-half, y + tilt, deep)]
	var lift := Vector3(0, 0.26, 0)
	_plain(a[3], a[2], a[1], a[0], Vector3.DOWN, EGGSHELL)
	_plain(a[3] + lift, a[2] + lift, a[1] + lift, a[0] + lift, Vector3.UP, EGGSHELL)
	_plain(a[3], a[2], a[2] + lift, a[3] + lift, Vector3.BACK, _of(_main, K.PAINT))
	_plain(a[1], a[2], a[2] + lift, a[1] + lift, Vector3.RIGHT, _of(_main, K.PAINT))
	_plain(a[0], a[3], a[3] + lift, a[0] + lift, Vector3.LEFT, _of(_main, K.PAINT))
	for k: int in [0, 1, 2, 0, 2, 3]:
		solid.append(at * (a[k] as Vector3))
	for s: float in [-1.0, 1.0]:
		var x := s * (half - 0.35)
		var p := c + right * x + out * (deep - 0.5)
		if _on_road(_land, p, 0.2):
			continue
		var foot := _ground(p) - _floor - 0.25
		rod(Vector3(x, foot, deep - 0.5), Vector3(x + s * 0.0, y + tilt, deep - 0.5), 0.07, _of(_other, K.PAINT), 8)
		bump(x - 0.08, x + 0.08, foot, y, deep - 0.58, deep - 0.42)


# ------------------------------------------------------------------ by the road

func _road_sign(h: Dictionary) -> void:
	if not h.sign is Array:
		return
	var p := Hospital._local(_land, h, Vector2(h.sign[0], h.sign[1]))
	if not Rect2(2, 2, McFatface.TILE - 4, McFatface.TILE - 4).has_point(p) or InteriorBuilder._inside_other(_occ, p, -1):
		return
	_face(p, _low(_land, p, 1.4), Hospital._way(h.sign[2]))
	var tall := int(h.sign[3]) == 1
	if h.k == "m":
		_motel_sign(h, tall)
	elif h.k == "i":
		_inn_sign(h)
	elif tall:
		_pylon(h)
	else:
		_low_sign(h)


## The name in up to three lines, the letters as big as they can be in w by high.
func _fit(text: String, x: float, y: float, z: float, w: float, high: float, col: Color, far := 0.0) -> void:
	var best := []
	var words := text.split(" ", false)
	for n in range(1, mini(words.size(), 3) + 1):
		var lines := _in_lines(words, n)
		var most := 0
		for l: String in lines:
			most = maxi(most, l.length())
		var size := minf(w / (LETTER * most), high / (n * 1.4))
		if best.is_empty() or size > best[0] * 1.05:
			best = [size, lines]
	var n: int = best[1].size()
	for k in n:
		_letters(best[1][k], x, y + ((n - 1) * 0.5 - k) * best[0] * 1.4, z, best[0], col, w, far)


static func _in_lines(words: PackedStringArray, n: int) -> Array:
	var all := " ".join(words)
	var out := []
	var line := ""
	for w in words:
		if line != "" and out.size() < n - 1 and (line + " " + w).length() > all.length() / float(n) + 2.0:
			out.append(line)
			line = w
		else:
			line = w if line == "" else line + " " + w
	out.append(line)
	return out


func _two_sided(draw: Callable) -> void:
	var keep := at
	for turn in 2:
		at = keep * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		draw.call()
	at = keep


## A motel's sign: the name on a big board, an arrow, VACANCY in red, and what the owner has to say in loose letters.
func _motel_sign(h: Dictionary, tall: bool) -> void:
	var foot := 4.6 if tall else 2.4
	var w := 2.1
	var style := absi(hash([h.x, "sign"])) % 3 if int(h.br) < 0 else 3
	for x: float in ([-1.3, 1.3] if style != 1 else [-1.5]):
		rod(Vector3(x, -0.6, 0), Vector3(x, foot + (3.6 if style == 1 else 0.6), 0), 0.12, GREY_POLE, 8)
		bump(x - 0.12, x + 0.12, 0.0, foot, -0.12, 0.12)
	box(-1.7, 1.7, -0.5, 0.35, -0.5, 0.5, _stone(h), ALL & ~BOTTOM)
	bump(-1.7, 1.7, -0.3, 0.35, -0.5, 0.5)
	var body := _of(_main, K.STEEL)
	var second := _of(_other, K.STEEL)
	box(-w, w, foot + 1.12, foot + 2.9, -0.22, 0.22, body, ALL)
	box(-w - 0.06, w + 0.06, foot + 1.04, foot + 1.12, -0.26, 0.26, second, ALL)
	box(-w - 0.06, w + 0.06, foot + 2.9, foot + 2.98, -0.26, 0.26, second, ALL)
	bump(-w, w, foot + 1.0, foot + 3.0, -0.22, 0.22)
	# VACANCY.
	box(-1.25, 1.25, foot + 0.55, foot + 1.0, -0.14, 0.14, Color(0.10, 0.10, 0.12, K.PAINT / 255.0), ALL)
	# The board under it.
	box(-1.7, 1.7, foot - 0.65, foot + 0.45, -0.12, 0.12, Color(0.93, 0.92, 0.86, K.PLASTIC / 255.0), ALL)
	bump(-1.7, 1.7, foot - 0.65, foot + 1.0, -0.12, 0.12)
	match style:
		0:
			# A star on a stick over it.
			rod(Vector3(0, foot + 2.9, 0), Vector3(0, foot + 3.9, 0), 0.06, GREY_POLE, 6)
			for k in 6:
				var v := Vector3(cos(PI * k / 6.0), sin(PI * k / 6.0), 0) * 0.62
				var o := Vector3(0, foot + 4.0, 0)
				rod(o - v, o + v, 0.045, Color(1.0, 0.86, 0.42, GLOWS), 5)
		1:
			# An arrow that comes over the top and points in.
			var y := foot + 3.5
			box(-1.9, 1.6, y, y + 0.34, -0.12, 0.12, second, ALL)
			for z: float in [-0.13, 0.13]:
				var tip := [Vector3(1.5, y - 0.30, z), Vector3(2.35, y + 0.17, z), Vector3(1.5, y + 0.64, z)]
				if z > 0.0:
					_plain(tip[0], tip[1], tip[2], tip[2], Vector3.BACK, second)
				else:
					_plain(tip[2], tip[1], tip[0], tip[0], Vector3.FORWARD, second)
			for k in 8:
				var x := -1.7 + k * 0.42
				box(x - 0.06, x + 0.06, y + 0.11, y + 0.23, -0.17, 0.17, Color(1.0, 0.86, 0.42, GLOWS), ALL)
		2:
			# Three boards stepping up.
			for k in 3:
				box(-w + 0.3 + k * 1.35, -w + 1.4 + k * 1.35, foot + 2.98, foot + 3.35 + k * 0.28, -0.16, 0.16, [second, body, second][k], ALL)
	var lines := [Hotels.BOARDS[absi(hash([h.x, h.y0, 1])) % Hotels.BOARDS.size()], Hotels.slogan(h)]
	if lines[0] == lines[1]:
		lines.pop_back()
	var no := absi(hash([h.x, "full"])) % 5 == 0
	_two_sided(func():
		_fit(String(h.n), 0.0, foot + 2.01, 0.24, w * 2.0 - 0.4, 1.6, _ink, 420.0)
		_letters("VACANCY", 0.28, foot + 0.78, 0.155, 0.30, NEON, 1.7, 220.0)
		_letters("NO", -0.96, foot + 0.78, 0.155, 0.30, NEON if no else Color(0.26, 0.13, 0.13), 0.45, 220.0)
		for k in lines.size():
			_letters(lines[k], 0.0, foot - 0.10 + ((lines.size() - 1) * 0.5 - k) * 0.46, 0.135, 0.30, Color(0.10, 0.10, 0.12), 3.15, 120.0))


## A tall one that is seen from the freeway.
func _pylon(h: Dictionary) -> void:
	var foot := 5.6
	var w := 2.5
	for x: float in [-0.9, 0.9]:
		box(x - 0.16, x + 0.16, -0.6, foot, -0.16, 0.16, GREY_POLE, SIDES)
		bump(x - 0.16, x + 0.16, 0.0, foot, -0.16, 0.16)
	box(-1.7, 1.7, -0.5, 0.75, -0.55, 0.55, _stone(h), ALL & ~BOTTOM)
	bump(-1.7, 1.7, -0.3, 0.75, -0.55, 0.55)
	box(-w, w, foot + 0.75, foot + 3.3, -0.28, 0.28, _of(_main, K.STEEL), ALL)
	box(-w, w, foot, foot + 0.70, -0.24, 0.24, _of(_other, K.STEEL), ALL)
	box(-w - 0.07, w + 0.07, foot + 3.3, foot + 3.42, -0.33, 0.33, EGGSHELL, ALL)
	bump(-w, w, foot, foot + 3.4, -0.28, 0.28)
	var text := Hotels.slogan(h)
	if text == "":
		text = Hotels.KINDS[h.k]
	_two_sided(func():
		_fit(String(h.n), 0.0, foot + 2.03, 0.30, w * 2.0 - 0.5, 2.2, _ink, 700.0)
		_letters(text, 0.0, foot + 0.35, 0.26, 0.34, Color(1, 0.99, 0.95) if _other.get_luminance() < 0.6 else Color(0.12, 0.12, 0.14), w * 2.0 - 0.5, 220.0))


func _low_sign(h: Dictionary) -> void:
	var w := 2.0 if h.k in ["l", "s"] else 2.7
	box(-w - 0.25, w + 0.25, -0.6, 0.6, -0.42, 0.42, _stone(h), ALL & ~BOTTOM)
	box(-w - 0.32, w + 0.32, 0.6, 0.70, -0.49, 0.49, CREAMY, ALL)
	for s: float in [-1.0, 1.0]:
		box(s * (w + 0.02) - 0.23, s * (w + 0.02) + 0.23, 0.70, 2.35, -0.30, 0.30, _stone(h), SIDES)
		box(s * (w + 0.02) - 0.30, s * (w + 0.02) + 0.30, 2.35, 2.45, -0.37, 0.37, CREAMY, ALL)
	box(-w + 0.2, w - 0.2, 1.18, 2.30, -0.16, 0.16, _of(_main, K.STEEL), ALL)
	box(-w + 0.2, w - 0.2, 0.74, 1.14, -0.13, 0.13, _of(_other, K.STEEL), ALL)
	bump(-w - 0.25, w + 0.25, -0.3, 0.70, -0.42, 0.42)
	bump(-w - 0.25, w + 0.25, 0.70, 2.45, -0.30, 0.30)
	if h.k == "c":
		detail(true)
		for k in int(w * 2.0 / 0.3):
			for y: float in [2.38, 1.16]:
				box(-w + 0.3 + k * 0.3 - 0.04, -w + 0.3 + k * 0.3 + 0.04, y - 0.04, y + 0.04, -0.19, 0.19, Color(1.0, 0.84, 0.40, GLOWS), ALL)
		detail(false)
	var text := Hotels.slogan(h)
	if text == "":
		text = Hotels.KINDS[h.k]
	_two_sided(func():
		_fit(String(h.n), 0.0, 1.74, 0.17, w * 2.0 - 0.7, 0.98, _ink, 260.0)
		_letters(text, 0.0, 0.94, 0.14, 0.24, Color(1, 0.99, 0.95) if _other.get_luminance() < 0.6 else Color(0.12, 0.12, 0.14), w * 2.0 - 0.7, 120.0))


## A painted board that hangs from an arm.
func _inn_sign(h: Dictionary) -> void:
	var col := BOARDS_ if h.l in ["log", "knotty", "alpine", "tudor"] else EGGSHELL
	for x: float in [-1.2, 1.2]:
		box(x - 0.09, x + 0.09, -0.6, 2.45, -0.09, 0.09, col, SIDES)
		box(x - 0.13, x + 0.13, 2.45, 2.53, -0.13, 0.13, col, ALL)
		bump(x - 0.09, x + 0.09, 0.0, 2.5, -0.09, 0.09)
	box(-1.2, 1.2, 2.20, 2.32, -0.06, 0.06, col, ALL)
	for x: float in [-0.8, 0.8]:
		rod(Vector3(x, 2.20, 0), Vector3(x, 2.02, 0), 0.012, DARK_STEEL, 4)
	box(-1.02, 1.02, 0.88, 2.02, -0.05, 0.05, Color(0.78, 0.62, 0.30, K.PAINT / 255.0), ALL)
	box(-0.96, 0.96, 0.94, 1.96, -0.06, 0.06, _of(_main.darkened(0.1), K.PAINT), ALL)
	bump(-1.02, 1.02, 0.88, 2.3, -0.06, 0.06)
	var text := "SINCE %d" % int(h.y) if int(h.y) > 0 else ("ROOMS" if int(h.i) % 2 else "BED & BREAKFAST")
	_two_sided(func():
		_fit(String(h.n), 0.0, 1.55, 0.07, 1.76, 0.70, _ink, 160.0)
		_letters(text, 0.0, 1.08, 0.07, 0.13, _other.lightened(0.35), 1.7, 80.0))
