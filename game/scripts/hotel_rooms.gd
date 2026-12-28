class_name HotelRooms
extends RefCounted
## What is where inside a hotel's wing (see Hotels): the lobby at the main door with breakfast, pool and the rest near it, then one
## guest room after the other along the corridors, each with its bathroom by the door; and the rooms of a motel, whose doors lead
## outside. The ways to the other wings are HospitalRooms'.

## Rooms from the data, by their name there: [role, best size in square meters, smallest, shorter side at least].
const ROOMS := {
	"lobby": ["ho_lobby", 60.0, 14.0, 3.0], "parlor": ["ho_parlor", 36.0, 11.0, 2.8], "breakfast": ["ho_breakfast", 70.0, 14.0, 3.0], "restaurant": ["ho_restaurant", 120.0, 30.0, 4.0], "bar": ["ho_bar", 64.0, 18.0, 3.4],
	"kitchen": ["ho_kitchen", 48.0, 9.0, 2.6], "office": ["ho_office", 20.0, 7.0, 2.2], "rest": ["ho_rest", 24.0, 6.0, 2.2], "pool": ["ho_pool", 170.0, 58.0, 5.6], "gym": ["ho_gym", 40.0, 12.0, 3.0],
	"laundry": ["ho_laundry", 24.0, 6.0, 2.0], "business": ["ho_business", 20.0, 7.0, 2.3], "linen": ["ho_linen", 22.0, 4.0, 1.6], "meeting": ["ho_meeting", 64.0, 18.0, 3.6], "market": ["ho_market", 18.0, 6.0, 2.2],
	"gift": ["ho_market", 30.0, 9.0, 2.6], "luggage": ["ho_luggage", 20.0, 5.0, 2.0], "arcade": ["ho_arcade", 70.0, 20.0, 3.6], "security": ["ho_security", 24.0, 8.0, 2.4],
}
const GUEST := "ho_guest"
const BATH := Vector2(2.1, 2.5)
const LOBBY_REACH := 5.6
const THROUGH := ["ho_lobby", "ho_parlor", "ho_breakfast", "ho_bar", "ho_restaurant", "ho_hall"]


# ------------------------------------------------------------------ a motel

## One cell for each room of a motel's floor, from its door to the back or to the middle, with a bathroom at the far end.
static func motel(b: Dictionary, planner: FloorPlanner, region: Rect2) -> Array:
	var ring := InteriorBuilder._ring(b)
	var fr := HospitalRooms.frame(ring, b)
	var turn := InteriorBuilder._signed_area(ring) > 0.0
	var sides := {0: [], 2: []}
	for row: Array in b.hosp.w.m:
		var q := int(row[0])
		if q >= ring.size():
			continue
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var e := (p1 - p0).normalized()
		var into := fr.dir_f(Vector2(-e.y, e.x) if turn else Vector2(e.y, -e.x))
		var a := fr.to_f(p0)
		var z := fr.to_f(p1)
		var n := int(row[1])
		var seg := p0.distance_to(p1)
		var step := (seg - 2.0 * Facade.MARGIN) / n
		for i in n:
			var t0 := 0.0 if i == 0 else Facade.MARGIN + i * step
			var t1 := seg if i == n - 1 else Facade.MARGIN + (i + 1) * step
			var x0 := lerpf(a.x, z.x, t0 / seg)
			var x1 := lerpf(a.x, z.x, t1 / seg)
			sides[0 if into.y > 0.0 else 2].append({"x0": minf(x0, x1), "x1": maxf(x0, x1), "office": i == int(row[2]), "flip": i % 2 == (0 if x1 > x0 else 1)})
	var both: bool = not sides[0].is_empty() and not sides[2].is_empty()
	var mid := region.get_center().y
	var out := []
	var unit := 1
	for side: int in sides:
		var list: Array = sides[side]
		if list.is_empty():
			continue
		list.sort_custom(func(m, n): return m.x0 < n.x0)
		var y0 := region.position.y if side == 0 or not both else mid
		var y1 := region.end.y if side == 2 or not both else mid
		var x := region.position.x
		for i in list.size():
			var one: Dictionary = list[i]
			var end: float = list[i + 1].x0 if i + 1 < list.size() else region.end.x
			if i == 0 and one.x0 - x > 2.2:
				out.append(FloorPlanner.cell(Rect2(x, y0, one.x0 - x, y1 - y0), "ho_nook", side, {"unit": unit}))
			elif i == 0:
				one.x0 = x
			var more: float = end - one.x1
			if more <= 2.2:
				one.x1 = end
			var r := Rect2(one.x0, y0, one.x1 - one.x0, y1 - y0)
			out.append(FloorPlanner.cell(r, "ho_front" if one.office else "ho_motel", side, {"unit": unit, "hub": true}))
			var of := out.size() - 1
			var size := BATH if r.size.y > 6.0 else Vector2(1.9, 1.9)
			if r.size.x > size.x + 1.3 and r.size.y > size.y + 2.6:
				var bx := r.position.x if one.flip else r.end.x - size.x
				out.append(FloorPlanner.cell(Rect2(Vector2(bx, r.end.y - size.y if side == 0 else r.position.y), size), "ho_bath", side, {"unit": unit, "of": of}))
			if more > 2.2:
				out.append(FloorPlanner.cell(Rect2(one.x1, y0, more, y1 - y0), "ho_nook", side, {"unit": unit}))
			unit += 1
	return out


# ------------------------------------------------------------------ with corridors

## Cells of a corridor layout on floor k (1: every floor above the first).
static func cells(layout: Dictionary, k: int, b: Dictionary, planner: FloorPlanner) -> Array:
	var out := []
	for c: Dictionary in layout.cells:
		c = c.duplicate()
		if int(c.get("n", -1)) >= 0:
			c.role = GUEST
		elif String(c.role).begins_with("corridor"):
			c.role = "corridor_hotel"
		out.append(c)
	var corridors: Array = out.filter(func(c): return c.fixed and not c.has("cross")).map(func(c): return c.rect)
	var more := []
	var here := Array(Hotels.rooms_on(b.hosp.w, 0)) if k == 0 else []
	if k == 0:
		var door: Vector2 = planner.doors[0].c
		for d: Dictionary in planner.doors:
			if d.get("use", "") == "main":
				door = d.c
				var first: String = here[0] if not here.is_empty() and here[0] in ["lobby", "parlor"] else "lobby"
				var hall := HospitalRooms._hall_at(out, d, layout.stair, LOBBY_REACH if b.hosp.h.k != "i" else 3.0)
				if hall.size != Vector2.ZERO:
					more.append(FloorPlanner.cell(hall, ROOMS[first][0], FloorPlanner.side_of(d.in), {"hub": true, "big": true}))
					here.erase(first)
		for what: String in here:
			_place(out, what, door)
	# Each guest room has its bathroom in the corner by the corridor.
	for n in out.size():
		var c: Dictionary = out[n]
		var r: Rect2 = c.rect
		if c.role != GUEST or r.size.x < 3.5 or r.size.y < 4.6:
			continue
		var size := BATH if r.size.y > 5.4 else Vector2(2.0, 2.3)
		if not planner.rect_inside(r.grow(-0.3)) or more.any(func(m): return (m.rect as Rect2).intersects(r)):
			continue
		var x := r.position.x if int(c.n) % 2 == 0 else r.end.x - size.x
		var y := r.position.y if int(c.front) == 0 else r.end.y - size.y
		out.append(FloorPlanner.cell(Rect2(Vector2(x, y), size), "ho_bath", c.front, {"of": n}))
	for d: Dictionary in planner.doors:
		if d.has("link") and (d.low == 0 if k == 0 else d.high > 0):
			var way := HospitalRooms._way_from(d, corridors)
			if way.size != Vector2.ZERO and not more.any(func(c): return (c.rect as Rect2).encloses(way)):
				out.append(FloorPlanner.cell(way, HospitalRooms.corridor_role(out), 0, {"hub": true, "as": 0, "fixed": true, "cross": true}))
	return out + more


## Gives the rooms nearest to the door to `what`: as many side by side as it needs.
static func _place(out: Array, what: String, door: Vector2) -> void:
	var want: Array = ROOMS[what]
	var free: Array = out.filter(func(c): return int(c.get("n", -1)) >= 0 and c.role == GUEST)
	if free.is_empty():
		return
	free.sort_custom(func(m, n): return (m.rect as Rect2).get_center().distance_to(door) < (n.rect as Rect2).get_center().distance_to(door))
	var best := []
	var least := INF
	for i in mini(free.size(), 10):
		var run := [free[i]]
		var one: Rect2 = free[i].rect
		var grown := true
		while grown and one.get_area() < float(want[1]) * 0.8:
			grown = false
			for c: Dictionary in free:
				var r: Rect2 = c.rect
				if c in run or absf(r.position.y - one.position.y) > 0.05 or absf(r.end.y - one.end.y) > 0.05:
					continue
				if absf(r.position.x - one.end.x) < 0.05 or absf(r.end.x - one.position.x) < 0.05:
					one = one.merge(r)
					run.append(c)
					grown = true
					break
		var cost := absf(one.get_area() - float(want[1])) / float(want[1]) * 20.0 + i * 1.5
		if one.get_area() < float(want[2]) or minf(one.size.x, one.size.y) < float(want[3]):
			cost += 1000.0
		if cost < least:
			least = cost
			best = run
	if least >= 1000.0:
		return
	var all: Rect2 = best[0].rect
	for c: Dictionary in best:
		all = all.merge(c.rect)
	best[0].rect = all
	best[0].role = want[0]
	best[0]["big"] = true
	for c: Dictionary in best.slice(1):
		c.rect = Rect2(all.get_center(), Vector2.ZERO)
	for c: Dictionary in best.slice(1):
		out.erase(c)


# ------------------------------------------------------------------ names

## Gives the rooms of a storey just solved their use on floor k: it is in "role".
static func name_rooms(rooms: Dictionary, planner: FloorPlanner, b: Dictionary, k: int) -> void:
	if Hotels.is_motel(b) or Hotels.hall_of(b) != "":
		return
	var hosp: Dictionary = b.hosp
	var here := Array(Hotels.rooms_on(hosp.w, k)) if k < hosp.w.u.size() else []
	var list := []
	for r: int in rooms:
		var m: Dictionary = rooms[r]
		if m.has("was"):
			m.role = m.was                     # as solved: the floors share their rooms
		else:
			m["was"] = m.role
		if m.role in ["stair", "ho_bath"]:
			continue
		if String(m.role).begins_with("corridor"):
			m.role = "ho_hall"
		elif planner._cells[m.cell].has("big"):
			for what: String in here:
				if ROOMS[what][0] == m.role:
					here.erase(what)
					break
		elif m.start and k == 0 and hosp.use.has("main"):
			var first: String = here[0] if not here.is_empty() and here[0] in ["lobby", "parlor"] else "lobby"
			m.role = ROOMS[first][0]
			here.erase(first)
		else:
			list.append(m)
	if list.is_empty():
		return
	list.sort_custom(func(m, n): return HospitalRooms._order(m, planner) < HospitalRooms._order(n, planner))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([hosp.id, k])
	var door: Vector2 = planner.doors[0].c
	var given := {}
	var baths := {}
	for r: int in rooms:
		if rooms[r].role == "ho_bath" and int(rooms[r].of) >= 0:
			baths[int(rooms[r].of)] = true
	for i in list.size():
		if HospitalRooms._passed(list[i], planner, k) and not baths.has(int(list[i].cell)):
			given[i] = "ho_hall" if float(list[i].area) < 40.0 or here.is_empty() else ""
	if k > 0 and list.size() > 6:
		here = ["linen", "ice"]
	for what: String in here:
		var want: Array = ROOMS.get(what, ["ho_ice", 8.0, 3.0, 1.4])
		var best := -1
		var most := -INF
		for i in list.size():
			var m: Dictionary = list[i]
			var box: Rect2 = m.box
			if given.has(i) and (given[i] != "" or not want[0] in THROUGH) or float(m.area) < float(want[2]) or minf(box.size.x, box.size.y) < float(want[3]):
				continue
			if k > 0 and (baths.has(int(m.cell)) or float(m.area) > 26.0):
				continue
			var score := -absf(float(m.area) - float(want[1])) * 0.4 - box.get_center().distance_to(door) * (0.5 if k == 0 else 0.02)
			if score > most:
				most = score
				best = i
		if best >= 0 and (given.size() < list.size() - 1 or list.size() == 1 or k == 0 and hosp.w.f > 1):
			given[best] = want[0]
	var kind: String = hosp.h.k
	var odd := 0
	for i in list.size():
		var m: Dictionary = list[i]
		var size := minf(m.box.size.x, m.box.size.y)
		if given.get(i, "") != "":
			m.role = given[i]
		elif given.has(i):
			m.role = "ho_hall"
		elif float(m.area) < 9.0 or size < 2.3:
			# Too small to sleep in.
			m.role = "ho_bath" if not baths.has(int(m.cell)) and odd % 3 == 0 and size > 1.3 else ("ho_linen" if odd % 3 == 1 else "ho_ice")
			odd += 1
		elif kind == "i":
			m.role = "ho_innroom"
		elif float(m.area) > 40.0 and size > 4.0 or kind == "s" or kind == "w" and i % 3 == 0:
			m.role = "ho_suite"
		else:
			m.role = "ho_king" if absi(hash([hosp.id, k, i])) % 100 < 45 or size < 3.4 else "ho_queens"
