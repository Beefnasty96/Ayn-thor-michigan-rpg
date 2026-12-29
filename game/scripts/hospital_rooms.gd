class_name HospitalRooms
extends RefCounted
## What is where inside a hospital's wing (see Hospital): ways from the openings to other wings to the corridor, one
## big room where people come in, and for every floor the rooms of its departments.

## Departments, "u" in the data: rooms it has once, then the ones that are repeated to fill its share of the floor.
const UNITS := {
	"lobby": [["hp_gift", "hp_security", "hp_restroom", "hp_wait"], ["office", "hp_wait", "office"]],
	"er": [["hp_trauma", "hp_nurse", "hp_restroom", "hp_supply"], ["hp_bay", "hp_bay", "hp_bay", "hp_nurse", "hp_bay", "hp_trauma"]],
	"imaging": [["hp_ct", "hp_mri", "hp_wait", "hp_xray", "hp_ultra", "hp_restroom"], ["hp_xray", "hp_ultra", "office", "hp_ct"]],
	"surgery": [["hp_or", "hp_scrub", "hp_or", "hp_recovery", "hp_locker"], ["hp_or", "hp_scrub", "hp_or", "hp_recovery", "hp_wait"]],
	"icu": [["hp_nurse", "hp_supply"], ["hp_icu", "hp_icu", "hp_icu", "hp_icu", "hp_nurse", "hp_icu", "hp_icu", "office"]],
	"ward": [["hp_nurse", "hp_supply", "hp_linen", "hp_lounge"], ["hp_ward", "hp_ward", "hp_ward", "hp_ward", "hp_ward", "hp_ward", "hp_nurse", "hp_wait"]],
	"birth": [["hp_nurse", "hp_nursery", "hp_supply", "hp_wait"], ["hp_delivery", "hp_delivery", "hp_ward", "hp_delivery"]],
	"nicu": [["hp_nurse", "hp_supply", "hp_wait"], ["hp_nicu", "hp_nicu", "hp_nicu", "hp_nurse"]],
	"peds": [["hp_play", "hp_nurse", "hp_supply"], ["hp_kid", "hp_kid", "hp_kid", "hp_kid", "hp_play", "hp_kid"]],
	"psych": [["hp_nurse", "hp_day", "hp_pharmacy"], ["hp_cell", "hp_cell", "hp_cell", "hp_cell", "hp_group", "hp_cell", "office"]],
	"cafeteria": [["hp_cafe", "hp_kitchen", "hp_pantry"], ["hp_cafe", "hp_lounge", "hp_pantry"]],
	"lab": [["hp_lab", "hp_draw", "hp_blood"], ["hp_lab", "office", "hp_draw", "hp_lab"]],
	"pharmacy": [["hp_pharmacy", "hp_pharmacy"], ["hp_pharmacy", "hp_supply", "office"]],
	"rehab": [["hp_gym", "hp_pool"], ["hp_gym", "hp_exam", "hp_gym", "office"]],
	"chapel": [["hp_chapel"], ["hp_wait", "office"]],
	"offices": [["hp_lounge", "hp_records", "hp_restroom"], ["office"]],
	"clinic": [["hp_wait", "hp_nurse", "hp_restroom"], ["hp_exam", "hp_exam", "hp_exam", "office", "hp_exam", "hp_wait"]],
	"cancer": [["hp_linac", "hp_infusion", "hp_wait"], ["hp_infusion", "hp_exam", "hp_infusion", "office", "hp_pharmacy"]],
	"heart": [["hp_cath", "hp_nurse", "hp_stress"], ["hp_icu", "hp_ward", "hp_exam", "hp_ward", "hp_cath"]],
	"neuro": [["hp_nurse", "hp_eeg"], ["hp_icu", "hp_ward", "hp_ward", "hp_exam", "hp_eeg"]],
	"burn": [["hp_tub", "hp_nurse", "hp_supply"], ["hp_icu", "hp_icu", "hp_tub", "hp_icu"]],
	"ortho": [["hp_cast", "hp_nurse", "hp_gym"], ["hp_ward", "hp_ward", "hp_cast", "hp_exam"]],
	"transplant": [["hp_nurse", "hp_blood", "hp_supply"], ["hp_icu", "hp_ward", "hp_ward"]],
	"dialysis": [["hp_dialysis", "hp_nurse"], ["hp_dialysis", "hp_supply", "hp_dialysis"]],
	"endoscopy": [["hp_endo", "hp_scrub", "hp_recovery"], ["hp_endo", "hp_recovery", "hp_wait"]],
	"sleep": [["hp_eeg", "hp_lounge"], ["hp_ward", "hp_ward", "hp_eeg"]],
	"wound": [["hp_hyper", "hp_nurse"], ["hp_exam", "hp_hyper", "hp_exam"]],
	"eye": [["hp_eye", "hp_wait", "hp_or"], ["hp_eye", "hp_eye", "office"]],
	"gym": [["hp_ball", "hp_locker"], ["hp_gym", "hp_group"]],
	"wellness": [["hp_gym", "hp_locker", "hp_pool"], ["hp_gym", "hp_exam", "office"]],
	"supply": [["hp_morgue", "hp_laundry", "hp_supply", "hp_shop"], ["hp_supply", "hp_linen", "hp_supply", "hp_shop", "hp_records"]],
}
## What a role needs to fit: [area, shorter side].
const LEAST := {"hp_mri": [18.0, 4.2], "hp_ct": [17.0, 4.05], "hp_linac": [18.0, 4.15], "hp_cath": [16.0, 3.4], "hp_or": [16.0, 3.4], "hp_trauma": [14.0, 3.2], "hp_tub": [10.0, 2.6],
	"hp_hyper": [13.0, 2.8], "hp_pool": [22.0, 4.0], "hp_icu": [11.0, 2.8], "hp_ward": [9.5, 2.7], "hp_kid": [9.5, 2.7], "hp_delivery": [11.0, 2.9], "hp_cell": [7.0, 2.2], "hp_xray": [11.0, 2.8],
	"hp_gym": [14.0, 3.0], "hp_ball": [24.0, 4.2], "hp_cafe": [14.0, 3.0], "hp_kitchen": [12.0, 2.8], "hp_chapel": [14.0, 3.0], "hp_nursery": [11.0, 2.8], "hp_nicu": [11.0, 2.8], "hp_morgue": [11.0, 2.7],
	"hp_dialysis": [11.0, 2.7], "hp_infusion": [11.0, 2.7], "hp_lab": [9.0, 2.4], "hp_exam": [7.0, 2.2], "hp_bay": [8.0, 2.4], "hp_nurse": [8.0, 2.4], "hp_recovery": [11.0, 2.8], "hp_endo": [12.0, 2.9],
	"hp_shop": [9.0, 2.4], "hp_laundry": [9.0, 2.5], "hp_play": [9.0, 2.5], "hp_day": [12.0, 2.8], "hp_group": [10.0, 2.6], "hp_eye": [8.0, 2.4], "hp_cast": [9.0, 2.5], "hp_eeg": [9.5, 2.6], "hp_stress": [10.0, 2.6]}
const SMALL := ["hp_supply", "hp_restroom", "hp_linen", "hp_restroom"]
## Rooms you can walk through on the way to another wing.
const THROUGH := ["hp_wait", "hp_lobby", "hp_erwait", "hp_gym", "hp_lounge", "hp_cafe", "hp_day"]
## What the others with a way through them are.
const PASSED := ["hp_hall", "hp_wait", "hp_hall", "hp_lounge", "hp_nurse", "hp_hall", "hp_day"]
## Rooms bigger than the others where they are on the lowest floor: [how many rooms of a row].
const WIDE := {"cafeteria": ["hp_cafe", 3], "rehab": ["hp_gym", 2], "chapel": ["hp_chapel", 2], "gym": ["hp_ball", 3], "surgery": ["hp_or", 2], "lab": ["hp_lab", 2]}
## All of that in one: another set of buildings has its own (JusticeRooms.BOOK). "in": the rooms behind the ways in, "start": that behind a side door,
## "hall": corridors, "else": the unit and the room for want of a better one.
const BOOK := {"units": UNITS, "least": LEAST, "small": SMALL, "passed": PASSED, "wide": WIDE, "in": {"main": "hp_lobby", "er": "hp_erwait"}, "start": "hp_wait", "hall": "hp_hall",
	"else": ["offices", "office"]}


## Like InteriorBuilder.Frame along the corridors.
static func frame(ring: PackedVector2Array, b: Dictionary) -> InteriorBuilder.Frame:
	var fr := InteriorBuilder.Frame.new(ring)
	fr.ex = b.hosp.dir
	fr.ey = Vector2(-fr.ex.y, fr.ex.x)
	return fr


## Tell the planner about the openings, so that no wall ends in one and nothing stands in front of it.
static func add_links(planner: FloorPlanner, fr: InteriorBuilder.Frame, plan: Dictionary) -> void:
	for l: Dictionary in plan.links:
		planner.add_door(fr.to_f(l.c), fr.dir_f(l.in).normalized(), true, 0.0, l.k, l.k + l.n - 1)
		planner.doors[-1]["link"] = true


## Cells of a corridor layout on floor k (1: every floor above the first), with the ways to the openings and the big rooms.
static func cells(layout: Dictionary, k: int, b: Dictionary, planner: FloorPlanner, book := BOOK) -> Array:
	var out := []
	for c: Dictionary in layout.cells:
		c = c.duplicate()
		if int(c.get("n", -1)) >= 0:
			c.role = "patient"
		out.append(c)
	var corridors: Array = out.filter(func(c): return c.fixed and not c.has("cross")).map(func(c): return c.rect)
	var more := []
	if k == 0:
		for d: Dictionary in planner.doors:
			if d.has("use") and book["in"].has(d.use):
				var hall := _hall_at(out, d, layout.stair, book.get("reach", 7.5))
				if hall.size != Vector2.ZERO and not more.any(func(c): return c.rect == hall):
					more.append(FloorPlanner.cell(hall, book["in"][d.use], FloorPlanner.side_of(d.in), {"hub": true, "big": true}))
		var units := String(b.hosp.w.u[0]).split(",")
		for u in units:
			if book.wide.has(u):
				_widen(out, book.wide[u][0], book.wide[u][1], more)
	for d: Dictionary in planner.doors:
		if d.has("link") and (d.low == 0 if k == 0 else d.high > 0):
			var way := _way_from(d, corridors)
			if way.size != Vector2.ZERO and not more.any(func(c): return (c.rect as Rect2).encloses(way)):
				out.append(FloorPlanner.cell(way, corridor_role(out), 0, {"hub": true, "as": 0, "fixed": true, "cross": true}))
	return out + more


static func corridor_role(cells_: Array) -> String:
	return cells_[0].role


## From an opening straight to the nearest corridor, or along the end wall to it.
static func _way_from(d: Dictionary, corridors: Array) -> Rect2:
	var c: Vector2 = d.c
	var into: Vector2 = d.in
	const HALF := 1.05
	if absf(into.y) > 0.7:
		var best := Rect2()
		var far := 16.0
		for r: Rect2 in corridors:
			var edge := r.position.y if into.y > 0.0 else r.end.y
			var away := (edge - c.y) * signf(into.y)
			if away > -r.size.y and away < far:
				far = away
				best = Rect2(Vector2(c.x - HALF, minf(c.y, edge)), Vector2(2.0 * HALF, absf(edge - c.y))) if away > 0.05 else Rect2()
		return best
	var x := c.x if into.x > 0.0 else c.x - 2.1
	var best := Rect2()
	var far := INF
	for r: Rect2 in corridors:
		if c.y > r.position.y + 0.5 and c.y < r.end.y - 0.5:
			return Rect2()
		var y0 := minf(c.y - HALF, r.position.y)
		var y1 := maxf(c.y + HALF, r.end.y)
		if y1 - y0 < far:
			far = y1 - y0
			best = Rect2(Vector2(x, y0), Vector2(2.1, y1 - y0))
	return best if far < 14.0 else Rect2()


## The rooms round the door people come in by, taken together. They are no rooms of their own any more.
static func _hall_at(out: Array, d: Dictionary, stair: Dictionary, reach := 7.5) -> Rect2:
	var at: Vector2 = d.c + (d.in as Vector2) * 1.6
	var a := 0 if absf(d.in.y) > 0.7 else 1          # the axis along the wall
	var hall := Rect2()
	var taken := []
	for c: Dictionary in out:
		var r: Rect2 = c.rect
		if int(c.get("n", -1)) < 0 or at[1 - a] < r.position[1 - a] - 0.1 or at[1 - a] > r.end[1 - a] + 0.1 or absf(r.get_center()[a] - at[a]) > reach:
			continue
		if not stair.is_empty() and (stair.room as Rect2).get_center()[a] > minf(at[a], r.get_center()[a]) and (stair.room as Rect2).get_center()[a] < maxf(at[a], r.get_center()[a]):
			continue
		hall = r if taken.is_empty() else hall.merge(r)
		taken.append(c)
	if taken.is_empty():
		return Rect2()
	hall = hall.expand(d.c)
	for c: Dictionary in taken:
		out.erase(c)
	return hall


## Make one room of up to `count` in a row.
static func _widen(out: Array, role: String, count: int, others: Array) -> void:
	var rooms: Array = out.filter(func(c): return int(c.get("n", -1)) >= 0)
	for want in range(count, 1, -1):
		for i in rooms.size() - want + 1:
			var run := rooms.slice(i, i + want)
			var one: Rect2 = run[0].rect
			var ok := true
			for q in range(1, want):
				var r: Rect2 = run[q].rect
				ok = ok and absf(r.position.y - one.position.y) < 0.05 and absf(r.position.x - one.end.x) < 0.05
				one = one.merge(r)
			if not ok or others.any(func(c): return (c.rect as Rect2).intersects(one)):
				continue
			for c: Dictionary in run:
				out.erase(c)
			var big := FloorPlanner.cell(one, role, run[0].front, {"big": true, "n": run[0].n})
			out.append(big)
			others.append(big)
			out.erase(big)
			return


## Gives the rooms of a storey just solved their use on floor k: it is in "role".
static func name_rooms(rooms: Dictionary, planner: FloorPlanner, b: Dictionary, k: int, book := BOOK) -> void:
	var hosp: Dictionary = b.hosp
	var list := []
	for r: int in rooms:
		var m: Dictionary = rooms[r]
		if m.has("was"):
			m.role = m.was                     # as solved: the floors share their rooms
		else:
			m["was"] = m.role
		if m.role == "stair":
			continue
		if String(m.role).begins_with("corridor"):
			m.role = book.hall
		elif planner._cells[m.cell].has("big"):
			pass
		elif m.start and k == 0:
			m.role = book["in"].er if hosp.use.has("er") and not hosp.use.has("main") else (book["in"].main if hosp.use.has("main") else book.start)
		else:
			list.append(m)
	if list.is_empty():
		return
	list.sort_custom(func(m, n): return _order(m, planner) < _order(n, planner))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(hosp.id).trim_prefix("hospital_"), k])
	var units := String(hosp.w.u[mini(k, hosp.w.u.size() - 1)]).split(",")
	var small_: Array = book.small
	var ways: Array = book.passed
	for ui in units.size():
		var unit: Array = book.units.get(units[ui], book.units[book["else"][0]])
		var part := list.slice(list.size() * ui / units.size(), list.size() * (ui + 1) / units.size())
		var big: Array = rooms.values().filter(func(m): return planner._cells[m.cell].has("big")).map(func(m): return m.role)
		var once: Array = unit[0].filter(func(u): return not u in big)
		var n := 0
		var small := rng.randi() % small_.size()
		var passed := rng.randi() % ways.size()
		# The biggest rooms are for what needs most.
		var given := {}
		for role: String in once:
			var best := -1
			var best_score := -INF
			for i in part.size():
				var m: Dictionary = part[i]
				if given.has(i) or not _fits(m, role, book) or _passed(m, planner, k) or float(m.area) < 5.5 and not role in small_:
					continue
				var score := -absf(float(m.area) - (float(book.least[role][0]) * 1.5 if book.least.has(role) else 14.0)) - (float(i) * 0.4)
				if score > best_score:
					best_score = score
					best = i
			if best >= 0 and given.size() < part.size() - 1 or best >= 0 and part.size() == 1 or best >= 0 and unit[0].size() > 0 and given.is_empty():
				given[best] = role
		for i in part.size():
			var m: Dictionary = part[i]
			if given.has(i):
				m.role = given[i]
			elif _passed(m, planner, k):
				m.role = ways[passed % ways.size()]
				passed += 1
			elif float(m.area) < 6.5:
				m.role = small_[small % small_.size()]
				small += 1
			else:
				m.role = book["else"][1]
				for _try in unit[1].size():
					var role: String = unit[1][n % unit[1].size()]
					n += 1
					if _fits(m, role, book):
						m.role = role
						break


static func _order(m: Dictionary, planner: FloorPlanner) -> float:
	var c := (m.box as Rect2).get_center()
	return c.x + (0.0 if c.y < (planner.lo.y + planner.up.y) * 0.5 else 0.01)


static func _fits(m: Dictionary, role: String, book := BOOK) -> bool:
	var least: Array = book.least.get(role, [0.0, 0.0])
	var box: Rect2 = m.box
	return float(m.area) >= float(least[0]) and minf(box.size.x, box.size.y) >= float(least[1])


## Is an opening to another wing in this room, or the only way to another room?
static func _passed(m: Dictionary, planner: FloorPlanner, k: int) -> bool:
	if int(m.links) > 1:
		return true
	for d: Dictionary in planner.doors:
		if d.has("link") and k >= d.low and k <= d.high and planner.room_at(d.c + (d.in as Vector2) * 0.7) == int(m.id):
			return true
	return false


## Floors of a wing without room for stairs that can still be walked to.
static func floors_without_stairs(plan: Dictionary, floors: int) -> int:
	var n := 1
	while n < floors and plan.links.any(func(l): return n >= l.k and n < l.k + l.n):
		n += 1
	return n


static func starts_above(planner: FloorPlanner) -> Array:
	return planner.doors.filter(func(d): return d.has("link") and d.high > 0).map(func(d): return d.c + (d.in as Vector2) * 0.6)


## The frames of the openings to other wings. One side of each draws it for both.
static func portals(g: InteriorBuilder.Geo, plan: Dictionary, floor0: float, floors: int, col: Color) -> void:
	const DEEP := 0.2
	for l: Dictionary in plan.links:
		var half: float = float(l.w) * 0.5
		var out: Vector2 = -(l.in as Vector2) * (DEEP if l.first else 0.0)
		var into: Vector2 = (l.in as Vector2) * (DEEP if l.first else 0.13)
		for k in range(l.k, mini(l.k + l.n, floors)):
			var z := floor0 + k * Hospital.step(plan)
			if not l.first:
				continue
			# A sill over the gap between two buildings, posts and a lintel.
			g.block(PackedVector2Array([l.c - l.e * half + out, l.c + l.e * half + out, l.c + l.e * half + into, l.c - l.e * half + into]), z - 0.2, z + 0.004, col)
			for s: float in [-1.0, 1.0]:
				var p: Vector2 = l.c + l.e * (half * s)
				g.block(PackedVector2Array([p + out, p + l.e * (s * 0.1) + out, p + l.e * (s * 0.1) + into, p + into]), z, z + Hospital.LINK_H + 0.1, col)
			g.block(PackedVector2Array([l.c - l.e * half + out, l.c + l.e * half + out, l.c + l.e * half + into, l.c - l.e * half + into]),
				z + Hospital.LINK_H, z + Hospital.LINK_H + 0.1, col)
			g.flat(PackedVector2Array([l.c - l.e * half + out, l.c + l.e * half + out, l.c + l.e * half + into, l.c - l.e * half + into]), z + Hospital.LINK_H, false, col, false)
