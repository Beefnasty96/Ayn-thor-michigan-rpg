class_name CellBlock
extends RefCounted
## The inside of a wing that is one block of cells from the floor to the roof (Justice.is_block): rows of cells on up to five tiers,
## galleries with rails and steel stairs in front of the upper ones, and the hall between them. Two forms:
##   the common one: a cell behind every window, along the outside walls (a wide wing also has them along its ends, or a double
##   row in the middle), the dayroom between them;
##   "island", in the prisons from before the war: the cells stand back to back in the middle, far from the windows.
## The cells of the old ones have bars, the others steel doors with a slot. What stands in them is JusticeFurnish's work: the
## entries of "homes" are "pd_cells" (up to GROUP cells side by side on one tier) and "pd_dayroom" (a piece of the hall).
## All in the building's frame, x along the wing. Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")
const Geo = InteriorBuilder.Geo
const DEEP := 2.95                ## a cell with its walls
const WIDE := 2.4                 ## one without a window
const GALLERY := 1.3
const SLAB := 0.2
const WALL := 0.15
const DOOR := Vector2(0.86, 2.06)
const HALL := 3.4                 ## at least this much between two rows, more with galleries
const RUN := 0.27                 ## a step
const RISE := 0.19
const STAIR := 1.0                ## how wide the stairs are
const LANDING := 1.15
const RAIL := 1.05
const BAR := 0.13                 ## from bar to bar
const GROUP := 4
const PASSAGE := 2.46             ## how high the way in under the first gallery is
const CHUNK := 9.0                ## a piece of the dayroom
const STEEL := Color(0.50, 0.52, 0.54, S.F_METAL / 255.0)
const TREAD := Color(0.36, 0.37, 0.39, S.F_METAL / 255.0)
## Paint: [walls, the band below, doors and rails]. By the number of the site.
const PAINTS := [[Color(0.86, 0.84, 0.76), Color(0.56, 0.64, 0.62), Color(0.28, 0.40, 0.46)], [Color(0.88, 0.87, 0.83), Color(0.62, 0.60, 0.54), Color(0.44, 0.30, 0.22)],
	[Color(0.84, 0.86, 0.84), Color(0.50, 0.60, 0.70), Color(0.24, 0.32, 0.48)], [Color(0.87, 0.83, 0.72), Color(0.68, 0.56, 0.42), Color(0.52, 0.42, 0.22)],
	[Color(0.80, 0.84, 0.76), Color(0.46, 0.56, 0.44), Color(0.26, 0.36, 0.28)]]

var b: Dictionary
var plan: Dictionary
var fr: InteriorBuilder.Frame
var g: Geo
var ring: PackedVector2Array          ## the outline in the tile
var fring := PackedVector2Array()     ## and in the frame
var region: Rect2
var floor0: float
var high: float                       ## floor to ceiling
var tiers: int
var step: float                       ## from tier to tier
var barred := false
var paint: Array
var rng := RandomNumberGenerator.new()
var rows: Array = []                  ## {"o": where it starts, at the back of its cells, "a": along it, "n": to the hall, "cells": [...], "from", "to", "shared": back to back}
var taken: Array = []                 ## Rect2 of the cells
var fronts: Array = []                ## and of the floor in front of them
var decks: Array = []                 ## Rect2 of the galleries and landings on each tier above the first
var stairs: Array = []
var homes: Array = []


static func build(b_: Dictionary, _t: Dictionary, plan_: Dictionary) -> Dictionary:
	var it := CellBlock.new()
	it.b = b_
	it.plan = plan_
	return it._build()


func _build() -> Dictionary:
	ring = InteriorBuilder._ring(b)
	fr = HospitalRooms.frame(ring, b)
	for p in ring:
		fring.append(fr.to_f(p))
	region = Rect2(fring[0], Vector2.ZERO)
	for p in fring:
		region = region.expand(p)
	g = Geo.new(fr)
	floor0 = plan.floor
	high = float(plan.facade.top) - 0.08
	var n := Justice.tiers(b)
	tiers = n[0]
	step = n[1]
	barred = Justice.has_bars(b)
	paint = PAINTS[int(b.hosp.h.i) % PAINTS.size()]
	rng.seed = hash([b.hosp.id, "cells"])
	_place_rows()
	if tiers > 1:
		_place_stairs()
	_shell()
	for r: Dictionary in rows:
		_row(r)
	_rails()
	for s: Dictionary in stairs:
		_stairs(s)
	_dayroom()
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		InteriorBuilder._front_steps(g, d, floor0)
	HospitalRooms.portals(g, plan, floor0, 1, Color(paint[2].r, paint[2].g, paint[2].b, STEEL.a))
	var res := g.result()
	if res.is_empty():
		return {}
	res["floors"] = int(plan.facade.floors)
	res["closed"] = 0
	res["homes"] = homes
	res["windows"] = []                # (nobody gets through these)
	# [foot, head, floor at the foot, step] of every flight of stairs (for JusticeTest)
	res["flights"] = []
	for s: Dictionary in stairs:
		for k in tiers - 1:
			var at := func(x: float) -> Vector2: return fr.to_uv((s.row.o as Vector2) + s.row.a * (float(s.s0) + x) + s.row.n * (DEEP + GALLERY + STAIR * 0.5))
			res.flights.append([at.call(-LANDING * 0.5), at.call(float(s.run) + LANDING * 0.5), floor0 + k * step, step])
	if plan.has("roof"):
		res["ladder"] = plan.roof.instead
	return res


# ------------------------------------------------------------------ where the cells are

func _place_rows() -> void:
	if Justice.is_island(b):
		_island(region.get_center().y, 5.0)
		if not rows.is_empty():
			return
	var edges := []
	for q in fring.size():
		var a := fring[q]
		var c := fring[(q + 1) % fring.size()]
		var way := (c - a).normalized()
		var long := a.distance_to(c)
		var flat := absf(way.y) < 0.09
		if long < 4.6 or not flat and (absf(way.x) > 0.09 or region.size.y < 22.0):
			continue
		edges.append([long + (1000.0 if flat else 0.0), q])
	edges.sort_custom(func(x, y): return x[0] > y[0])
	for e: Array in edges:
		_along_wall(e[1])
	if region.size.y > 27.0:
		_island(region.get_center().y, 6.0)


## A cell behind every window of a wall.
func _along_wall(q: int) -> void:
	var a := fring[q]
	var c := fring[(q + 1) % fring.size()]
	var long := a.distance_to(c)
	var way := (c - a) / long
	way = Vector2(signf(way.x), 0.0) if absf(way.x) > 0.7 else Vector2(0.0, signf(way.y))
	var n := way.orthogonal()
	if not Geometry2D.is_point_in_polygon((a + c) * 0.5 + n * 0.6, fring):
		n = -n
	# (A wall that isn't quite along the frame: from where it is farthest in.)
	var o := a if (a - c).dot(n) > 0.0 else a + n * (c - a).dot(n)
	var w: Dictionary = plan.facade.walls[q]
	var bays: int = w.n
	var bw: float = w.bw
	var from := Facade.MARGIN
	if bays == 0:
		bays = maxi(int((long - 0.4) / WIDE), 1)
		bw = (long - 0.4) / bays
		from = 0.2
	# Broad bays (the arched windows of the old ones) are two cells.
	var parts := maxi(1, roundi(bw / WIDE))
	var spans := []
	for i in bays * parts:
		spans.append([from + bw / parts * i, from + bw / parts * (i + 1)])
	_add_row(o, way, n, spans, q)


## Cells back to back in the middle.
func _island(y: float, ends: float) -> void:
	var x0 := region.position.x + ends
	var x1 := region.end.x - ends
	var count := int((x1 - x0) / WIDE)
	if count < 3:
		return
	var spans := []
	for i in count:
		spans.append([(x1 - x0) / count * i, (x1 - x0) / count * (i + 1)])
	_add_row(Vector2(x0, y), Vector2.RIGHT, Vector2.UP, spans, -1)
	_add_row(Vector2(x0, y), Vector2.RIGHT, Vector2.DOWN, spans, -1)


func _add_row(o: Vector2, a: Vector2, n: Vector2, spans: Array, q: int) -> void:
	var cells := []
	var need := HALL if tiers == 1 else HALL + 0.9
	for s: Array in spans:
		var r := _rect(o, a, n, s[0], s[1], 0.0, DEEP)
		var front := _rect(o, a, n, s[0], s[1], DEEP, DEEP + need)
		if taken.any(func(x): return x.grow(-0.02).intersects(r) or x.grow(-0.02).intersects(front)) or fronts.any(func(x): return x.grow(-0.02).intersects(r)) or not _inside(r.grow(-0.12)) or not _inside(front.grow(-0.12)):
			cells.append(null)
			continue
		var way := false
		for d: Dictionary in plan.get("links", []) + InteriorBuilder.all_doors(plan):
			if q >= 0 and int(d.q) == q:
				var at := (fr.to_f(d.c) - o).dot(a)
				var half := InteriorBuilder.door_w(d) * 0.5 if not d.has("w") else float(d.w) * 0.5
				way = way or at + half > float(s[0]) - 0.1 and at - half < float(s[1]) + 0.1
		cells.append({"s0": s[0], "s1": s[1], "r": r, "way": way, "flip": cells.size() % 2 == 1})
	# Runs without a gap, each with something behind bars in it.
	var run := []
	for c: Variant in cells + [null]:
		if c != null:
			run.append(c)
			continue
		if run.any(func(x): return not x.way) and run.size() > 1:
			var row := {"o": o, "a": a, "n": n, "cells": run, "from": run[0].s0, "to": run[-1].s1, "q": q}
			row["deck"] = _rect(o, a, n, row.from, row.to, DEEP, DEEP + GALLERY)
			rows.append(row)
			for x: Dictionary in run:
				taken.append(x.r)
				fronts.append(_rect(o, a, n, x.s0, x.s1, DEEP, DEEP + need))
			decks.append(row.deck)
		run = []


func _rect(o: Vector2, a: Vector2, n: Vector2, s0: float, s1: float, d0: float, d1: float) -> Rect2:
	var p := o + a * s0 + n * d0
	return Rect2(p, Vector2.ZERO).expand(o + a * s1 + n * d1)


func _inside(r: Rect2) -> bool:
	for p: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center()]:
		if not Geometry2D.is_point_in_polygon(p, fring):
			return false
	return true


# ------------------------------------------------------------------ the stairs

## One flight above the other in front of every row, two where it is long. A row without room for them keeps its upper tiers shut.
func _place_stairs() -> void:
	var steps := ceili(step / RISE)
	var run := steps * RUN
	# The floor behind every door.
	var clear := []
	for d: Dictionary in plan.get("links", []) + InteriorBuilder.all_doors(plan):
		var p := fr.to_f(d.c)
		clear.append(Rect2(p, Vector2.ZERO).expand(p + (fr.to_f((d.c as Vector2) + (d["in"] as Vector2) * 1.8) - p)).grow(0.7))
	for r: Dictionary in rows:
		var long: float = float(r.to) - float(r.from)
		var spots := [0.6, 1.8, 3.0, 5.0, 8.0, 12.0, long * 0.4]
		if tiers == 2:
			spots.append(long - run - LANDING * 2.0 - 0.2)
		r["stairs"] = 0
		for end in (2 if long > 46.0 else 1):
			for x: float in spots:
				var s0: float = float(r.from) + x if end == 0 else float(r.to) - x - run - LANDING * 2.0
				if s0 < float(r.from) or s0 + run + LANDING * 2.0 > float(r.to) + 0.01:
					continue
				var all := _rect(r.o, r.a, r.n, s0, s0 + run + LANDING * 2.0, DEEP + GALLERY, DEEP + GALLERY + STAIR)
				var free := _rect(r.o, r.a, r.n, s0 - 0.9, s0 + run + LANDING * 2.0 + 0.9, DEEP + GALLERY, DEEP + GALLERY + STAIR + 0.95)
				if not _inside(all) or taken.any(func(o): return o.intersects(free)) or decks.any(func(o): return not is_same(o, r.deck) and o != r.deck and o.intersects(all.grow(0.05))) \
						or stairs.any(func(o): return o.all.grow(0.9).intersects(all)) or clear.any(func(o): return o.intersects(all)):
					continue
				# Nobody has to climb over them on the way in.
				if r.cells.any(func(c): return c.way and float(c.s1) > s0 - 0.2 and float(c.s0) < s0 + run + LANDING * 2.0 + 0.2):
					continue
				stairs.append({"row": r, "s0": s0 + LANDING, "run": run, "steps": steps, "all": all})
				r.stairs += 1
				break
	for s: Dictionary in stairs:
		var r: Dictionary = s.row
		for k in range(1, tiers):
			# At the top of the flight below, and at the foot of the next one.
			decks.append([k, _rect(r.o, r.a, r.n, s.s0 + s.run, s.s0 + s.run + LANDING, DEEP + GALLERY, DEEP + GALLERY + STAIR)])
			if k < tiers - 1:
				decks.append([k, _rect(r.o, r.a, r.n, s.s0 - LANDING, s.s0, DEEP + GALLERY, DEEP + GALLERY + STAIR)])


func _decks(k: int) -> Array:
	return decks.filter(func(d): return d is Rect2 or int(d[0]) == k).map(func(d): return d if d is Rect2 else d[1])


func _stairs(s: Dictionary) -> void:
	var r: Dictionary = s.row
	var a3 := _dir(r.a)
	var col := Color(paint[2].r, paint[2].g, paint[2].b, STEEL.a)
	for k in tiers - 1:
		var z := floor0 + k * step
		var at := func(x: float, y: float, h: float) -> Vector3:
			var p := fr.to_uv((r.o as Vector2) + r.a * (float(s.s0) + x) + r.n * (DEEP + GALLERY + y))
			return Vector3(p.x, z + h, p.y)
		var rise: float = step / float(s.steps)
		for n in int(s.steps):
			var top := (n + 1) * rise
			var x := n * RUN
			g.quad(at.call(x - 0.02, 0.04, top), at.call(x + RUN, 0.04, top), at.call(x + RUN, STAIR - 0.04, top), at.call(x - 0.02, STAIR - 0.04, top), Vector3.UP, TREAD, false, Geo._uvs(0.0, RUN, 0.0, STAIR))
			g.quad(at.call(x - 0.02, 0.04, top - 0.05), at.call(x - 0.02, STAIR - 0.04, top - 0.05), at.call(x - 0.02, STAIR - 0.04, top), at.call(x - 0.02, 0.04, top), -a3, col, false, Geo._uvs(0.0, STAIR, 0.0, 0.05))
			g.quad(at.call(x - 0.02, 0.04, top - 0.05), at.call(x + RUN, 0.04, top - 0.05), at.call(x + RUN, STAIR - 0.04, top - 0.05), at.call(x - 0.02, STAIR - 0.04, top - 0.05), Vector3.DOWN, TREAD, false, Geo._uvs(0.0, RUN, 0.0, STAIR))
		var last: float = s.run
		for y: float in [0.02, STAIR - 0.02]:
			Cellar.bar(g, at.call(-0.1, y, 0.02), at.call(last, y, step - 0.06), 0.04, 0.24, col)
			# The rail, on the side of the gallery only where that is not beside it.
			Cellar.bar(g, at.call(0.0, y, 0.95), at.call(last, y, step + 0.95), 0.045, 0.045, col)
			Cellar.bar(g, at.call(0.0, y, 0.5), at.call(last, y, step + 0.5), 0.03, 0.03, col)
			for m in 4:
				var x := last * (m + 0.3) / 3.6
				Cellar.bar(g, at.call(x, y, x / last * step), at.call(x, y, x / last * step + 0.95), 0.035, 0.035, col)
			var p := [at.call(0.0, y, 0.0), at.call(last, y, step), at.call(last, y, step + RAIL), at.call(0.0, y, RAIL)]
			g.col.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
		# Walked up as a slope.
		var c := [at.call(-RUN, 0.0, 0.01), at.call(last - RUN, 0.0, step), at.call(last - RUN, STAIR, step), at.call(-RUN, STAIR, 0.01), at.call(last, 0.0, step), at.call(last, STAIR, step)]
		g.col.append_array([c[0], c[1], c[2], c[0], c[2], c[3], c[1], c[4], c[5], c[1], c[5], c[2]])


func _dir(d: Vector2) -> Vector3:
	var u := fr.ex * d.x + fr.ey * d.y
	return Vector3(u.x, 0.0, u.y)


# ------------------------------------------------------------------ building it

func _shell() -> void:
	g.flat(ring, floor0, true, S.tint(S.EPOXY if int(b.hosp.h.i) % 2 == 0 and not barred else S.CONCRETE_FLOOR, Color(0.62, 0.63, 0.61) if not barred else Color(0.52, 0.51, 0.48)), true)
	g.flat(ring, floor0 + high, false, S.tint(S.METAL_DECK if not barred else S.CONCRETE_PANEL, Color(0.80, 0.81, 0.80)), false)
	var look: Dictionary = plan.facade
	var area := InteriorBuilder._signed_area(ring)
	var fin := {"wall": _wall(), "low": _low(), "low_h": 1.35, "skirt": RoomFinish.SKIRT_NONE}
	var n: int = look.floors
	for q in ring.size():
		var w: Dictionary = look.walls[q]
		var p0 := ring[q]
		var e := (ring[(q + 1) % ring.size()] - p0).normalized()
		var inward := Vector2(-e.y, e.x) if area > 0.0 else Vector2(e.y, -e.x)
		for k in n:
			var z := floor0 + k * float(look.storey)
			var gaps := InteriorBuilder.door_gaps(InteriorBuilder.all_doors(plan), q) if k == 0 else []
			var pieces := Facade.pieces(w, gaps, z, floor0, look.storey, z + float(look.storey) if k < n - 1 else floor0 + high)
			for pc: Array in Hospital.open_links(pieces, plan, q, floor0) if k == 0 else pieces:
				g.outer_wall(look, w, p0 + e * float(pc[0]), p0 + e * float(pc[1]), pc, z, Vector3(inward.x, 0.0, inward.y), fin)


func _wall() -> Color:
	return S.tint(S.CMU_PAINTED if not barred else S.PLASTER_CRACKED if String(b.hosp.h.k) == Hospital.SHUT else S.BRICK_PAINTED, paint[0])


func _low() -> Color:
	return S.tint(S.CMU_PAINTED if not barred else S.BRICK_PAINTED, paint[1])


## An upright face between two places of the frame, seen from `nrm`, in two paints.
func _face(a: Vector2, c: Vector2, z0: float, z1: float, base: float, nrm: Vector2, collide: bool) -> void:
	if a.distance_to(c) < 0.01 or z1 - z0 < 0.01:
		return
	var p := fr.to_uv(a)
	var q := fr.to_uv(c)
	var split := clampf(base + 1.35, z0, z1)
	for part: Array in [[z0, split, _low()], [split, z1, _wall()]]:
		if part[1] - part[0] > 0.005:
			g.quad(Vector3(p.x, part[0], p.y), Vector3(q.x, part[0], q.y), Vector3(q.x, part[1], q.y), Vector3(p.x, part[1], p.y), _dir(nrm), part[2], collide,
				Geo._uvs(0.0, a.distance_to(c), part[0] - base, part[1] - base), Vector2(1.0, RoomFinish.SKIRT_NONE))


func _row(r: Dictionary) -> void:
	var o: Vector2 = r.o
	var a: Vector2 = r.a
	var n: Vector2 = r.n
	var cells: Array = r.cells
	var at := func(s: float, d: float) -> Vector2: return o + a * s + n * d
	var top := floor0 + high
	var slab := S.tint(S.CONCRETE_PANEL, Color(0.66, 0.65, 0.62))
	var edge := Color(paint[2].r, paint[2].g, paint[2].b, STEEL.a)
	for k in tiers:
		var z := floor0 + k * step
		var roof := z + step - SLAB
		# The floor of the tier above, with the gallery on it; the last one only over the cells.
		var deep := DEEP + GALLERY if k < tiers - 1 else DEEP
		var over := fr.rect_uv(_rect(o, a, n, r.from, r.to, 0.0, deep))
		g.flat(over, roof, false, slab, k < tiers - 1)
		if k < tiers - 1:
			g.flat(over, z + step, true, slab, true)
			for e: Array in [[r.from, r.to, deep, deep, n], [r.from, r.from, 0.0, deep, -a], [r.to, r.to, 0.0, deep, a]]:
				var p := fr.to_uv(at.call(e[0], e[2]))
				var q := fr.to_uv(at.call(e[1], e[3]))
				g.quad(Vector3(p.x, roof, p.y), Vector3(q.x, roof, q.y), Vector3(q.x, z + step, q.y), Vector3(p.x, z + step, p.y), _dir(e[4]), edge, true, Geo._uvs(0.0, p.distance_to(q), 0.0, SLAB))
		else:
			_face(at.call(r.from, DEEP), at.call(r.to, DEEP), roof, top, z, n, true)
			_face(at.call(r.from, 0.0), at.call(r.from, DEEP), roof, top, z, -a, true)
			_face(at.call(r.to, 0.0), at.call(r.to, DEEP), roof, top, z, a, true)
		if int(r.q) < 0:
			_face(at.call(r.from, WALL * 0.5), at.call(r.to, WALL * 0.5), z, roof, z, n, true)          # the wall between the two rows
		# Walls between the cells, and at both ends.
		for i in cells.size() + 1:
			var here: Dictionary = cells[mini(i, cells.size() - 1)]
			var s: float = here.s0 if i < cells.size() else here.s1
			var ends := i == 0 or i == cells.size()
			var way_a: bool = i > 0 and cells[i - 1].way
			var way_b: bool = i < cells.size() and cells[i].way
			if ends and (way_a or way_b) or way_a and way_b:
				if k > 0 and ends:
					_wall_across(at, s, z, roof)
				continue
			_wall_across(at, s, z, roof)
		var group := []
		for i in cells.size():
			var c: Dictionary = cells[i]
			if c.way:
				if k == 0:
					# The way in: under the first gallery.
					if roof > floor0 + PASSAGE:
						pass
					continue
				if k == 1 and step - SLAB < PASSAGE:
					_face(at.call(c.s0, DEEP), at.call(c.s1, DEEP), z, roof, z, n, true)
					continue
			var one := _cell(r, c, k, z, roof)
			if one.is_empty():
				continue
			group.append(one)
			if group.size() == GROUP or i == cells.size() - 1 or cells[i + 1].way:
				_home(k, z, group)
				group = []
		if not group.is_empty():
			_home(k, z, group)


func _wall_across(at: Callable, s: float, z: float, roof: float) -> void:
	var w := fr.to_uv(at.call(s, 0.0))
	var q := fr.to_uv(at.call(s, DEEP))
	g.wall(w, q, z, z + 1.35, WALL, _low(), true)
	g.wall(w, q, z + 1.35, roof, WALL, _wall(), true)


## The front of a cell. {"r": its floor inside the walls, "open", "door": middle of the door, "n", "a"}
func _cell(r: Dictionary, c: Dictionary, k: int, z: float, roof: float) -> Dictionary:
	var o: Vector2 = r.o
	var a: Vector2 = r.a
	var n: Vector2 = r.n
	var s0: float = c.s0
	var s1: float = c.s1
	var d0: float = s0 + 0.28 if not c.flip else s1 - 0.28 - DOOR.x
	var d1 := d0 + DOOR.x
	var open := rng.randf() < 0.72
	if int(r.get("stairs", 0)) == 0 and k > 0:
		open = false
	var line := DEEP
	var head := minf(z + DOOR.y, roof - 0.05)
	var at := func(s: float, d: float) -> Vector2: return o + a * s + n * d
	if barred:
		_bars(at, s0 + WALL * 0.5, d0, z, roof, line, r)
		_bars(at, d1, s1 - WALL * 0.5, z, roof, line, r)
		_bars(at, d0, d1, head, roof, line, r)
	else:
		for side: Array in [[line, n], [line - WALL, -n]]:
			_face(at.call(s0, side[0]), at.call(d0, side[0]), z, roof, z, side[1], true)
			_face(at.call(d1, side[0]), at.call(s1, side[0]), z, roof, z, side[1], true)
			_face(at.call(d0, side[0]), at.call(d1, side[0]), head, roof, z, side[1], false)
		for side: Array in [[d0, a], [d1, -a]]:
			_face(at.call(side[0], line - WALL), at.call(side[0], line), z, head, z, side[1], false)
		var p := fr.rect_uv(_rect(o, a, n, d0, d1, line - WALL, line))
		g.flat(p, head, false, _wall(), false)
	# The door slides along the front.
	var shift := (DOOR.x + 0.04) * (1.0 if not c.flip else -1.0) if open else 0.0
	_door(at, d0 + shift, d1 + shift, z, head, line + 0.05, r, open)
	var inner := _rect(o, a, n, s0 + WALL * 0.5, s1 - WALL * 0.5, 0.02 if int(r.q) >= 0 else WALL * 0.5, DEEP - (WALL if not barred else 0.04))
	return {"r": inner, "open": open, "door": (d0 + d1) * 0.5, "at": at.call((d0 + d1) * 0.5, DEEP), "n": n, "a": a, "flip": c.flip}


## Upright bars between two places along the front of a row, both faces.
func _bars(at: Callable, s0: float, s1: float, z: float, top: float, line: float, r: Dictionary) -> void:
	if s1 - s0 < 0.08:
		return
	var many := maxi(1, roundi((s1 - s0) / BAR))
	var col := Color(paint[2].r, paint[2].g, paint[2].b, STEEL.a)
	for i in many:
		var s := s0 + (s1 - s0) * (i + 0.5) / many
		for f: float in [1.0, -1.0]:
			var p := fr.to_uv(at.call(s - 0.013, line + 0.008 * f))
			var q := fr.to_uv(at.call(s + 0.013, line + 0.008 * f))
			g.quad(Vector3(p.x, z, p.y), Vector3(q.x, z, q.y), Vector3(q.x, top, q.y), Vector3(p.x, top, p.y), _dir(r.n) * f, col, false, Geo._uvs(0.0, 0.026, 0.0, top - z))
	for h: float in [z + 0.06, z + 0.95, z + 1.9, top - 0.05]:
		if h < top and h > z:
			var p := fr.to_uv(at.call(s0, line))
			var q := fr.to_uv(at.call(s1, line))
			Cellar.bar(g, Vector3(p.x, h, p.y), Vector3(q.x, h, q.y), 0.03, 0.06, col)
	var p := fr.to_uv(at.call(s0, line))
	var q := fr.to_uv(at.call(s1, line))
	g.col.append_array([Vector3(p.x, z, p.y), Vector3(q.x, z, q.y), Vector3(q.x, top, q.y), Vector3(p.x, z, p.y), Vector3(q.x, top, q.y), Vector3(p.x, top, p.y)])


func _door(at: Callable, s0: float, s1: float, z: float, head: float, line: float, r: Dictionary, open: bool) -> void:
	var col := Color(paint[2].r, paint[2].g, paint[2].b, STEEL.a)
	if barred:
		_bars(at, s0, s1, z + 0.03, head, line, r)
		for s: float in [s0, s1]:
			var p := fr.to_uv(at.call(s, line))
			Cellar.bar(g, Vector3(p.x, z + 0.03, p.y), Vector3(p.x, head, p.y), 0.05, 0.05, col)
		var m := fr.to_uv(at.call(s0 + 0.12 if open else s1 - 0.12, line))
		Cellar.bar(g, Vector3(m.x, z + 0.95, m.y), Vector3(m.x, z + 1.2, m.y), 0.2, 0.09, STEEL)       # the lock
		return
	var box := fr.rect_uv(_rect2(at.call(s0, line - 0.025), at.call(s1, line + 0.025)))
	g.block(box, z + 0.02, head, col)
	# The window and the slot, on both sides; the rail it slides on.
	for f: Array in [[line + 0.029, 1.0], [line - 0.029, -1.0]]:
		for w: Array in [[0.30, 0.52, 1.30, 1.80, Color(0.10, 0.13, 0.15, S.F_METAL / 255.0)], [0.22, 0.60, 0.92, 1.04, STEEL], [0.24, 0.58, 0.975, 0.985, Color(0.08, 0.08, 0.09, S.F_METAL / 255.0)]]:
			var p := fr.to_uv(at.call(s0 + float(w[0]), f[0]))
			var q := fr.to_uv(at.call(s0 + float(w[1]), f[0]))
			var up := 0.001 if w[2] > 0.95 else 0.0
			g.quad(Vector3(p.x, z + w[2], p.y), Vector3(q.x, z + w[2], q.y), Vector3(q.x, z + w[3] + up, q.y), Vector3(p.x, z + w[3] + up, p.y), _dir(r.n) * float(f[1]), w[4], false, Geo._uvs(0.0, w[1] - w[0], 0.0, w[3] - w[2]))
	if not open:
		var p := fr.to_uv(at.call(s0, line))
		var q := fr.to_uv(at.call(s1, line))
		g.col.append_array([Vector3(p.x, z, p.y), Vector3(q.x, z, q.y), Vector3(q.x, head, q.y), Vector3(p.x, z, p.y), Vector3(q.x, head, q.y), Vector3(p.x, head, p.y)])


static func _rect2(a: Vector2, c: Vector2) -> Rect2:
	return Rect2(a, Vector2.ZERO).expand(c)


## Rails along every free edge of the galleries and landings.
func _rails() -> void:
	for k in range(1, tiers):
		var z := floor0 + k * step
		var list := _decks(k)
		var flights := []
		for s: Dictionary in stairs:
			var r: Dictionary = s.row
			flights.append(_rect(r.o, r.a, r.n, s.s0, s.s0 + s.run, DEEP + GALLERY, DEEP + GALLERY + STAIR))
		for d: Rect2 in list:
			if not rows.any(func(r): return r.deck == d):
				var p := fr.rect_uv(d)
				g.flat(p, z, true, TREAD, true)
				g.flat(p, z - 0.12, false, TREAD, false)
			var c := [d.position, Vector2(d.end.x, d.position.y), d.end, Vector2(d.position.x, d.end.y)]
			for q in 4:
				var p: Vector2 = c[q]
				var e: Vector2 = c[(q + 1) % 4]
				var out := ((p + e) * 0.5 - d.get_center()).normalized()
				out = Vector2(signf(out.x), 0.0) if absf((e - p).normalized().y) > 0.5 else Vector2(0.0, signf(out.y))
				var parts := maxi(1, roundi(p.distance_to(e) / 0.57))
				var from := -1
				for i in parts + 1:
					var free := false
					if i < parts:
						var m := p.lerp(e, (i + 0.5) / parts) + out * 0.12
						free = _inside(Rect2(m, Vector2.ZERO)) and not list.any(func(x): return x.has_point(m)) and not taken.any(func(x): return x.has_point(m))
						# A flight comes up or goes down at the end of a landing, and has its own rail beside the gallery.
						if free and flights.any(func(x): return x.grow(0.01).has_point(m)):
							free = rows.any(func(r): return r.deck == d)
					if free and from < 0:
						from = i
					elif not free and from >= 0:
						_rail(p.lerp(e, float(from) / parts) - out * 0.04, p.lerp(e, float(i) / parts) - out * 0.04, z)
						from = -1


func _rail(p: Vector2, e: Vector2, z: float) -> void:
	var a := fr.to_uv(p)
	var c := fr.to_uv(e)
	var col := Color(paint[2].r, paint[2].g, paint[2].b, STEEL.a)
	for h: float in [0.12, 0.42, 0.72, RAIL]:
		Cellar.bar(g, Vector3(a.x, z + h, a.y), Vector3(c.x, z + h, c.y), 0.04 if h == RAIL else 0.022, 0.04 if h == RAIL else 0.022, col)
	var posts := maxi(1, roundi(a.distance_to(c) / 1.9))
	for i in posts + 1:
		var m := a.lerp(c, float(i) / posts)
		Cellar.bar(g, Vector3(m.x, z, m.y), Vector3(m.x, z + RAIL, m.y), 0.035, 0.035, col)
	g.col.append_array([Vector3(a.x, z, a.y), Vector3(c.x, z, c.y), Vector3(c.x, z + RAIL, c.y), Vector3(a.x, z, a.y), Vector3(c.x, z + RAIL, c.y), Vector3(a.x, z + RAIL, a.y)])


# ------------------------------------------------------------------ for the furniture

func _entry(k: int, z: float, box: Rect2, use: String, more: Dictionary) -> void:
	var s := RoomSurvey.new()
	s.id = 1000 + homes.size()
	s.role = use
	s.frame = fr
	s.box = box
	s.height = step - SLAB if use == "pd_cells" else high
	s.level = k
	var e := {"room": s, "k": k, "z": z, "c": fr.to_uv(box.get_center()), "of": "police", "use": use, "hosp": b.hosp.h, "home": hash(b.hosp.id), "seed": hash([b.hosp.id, use, homes.size()]), "barred": barred,
		"part": Justice.part(b)}
	e.merge(more, true)
	homes.append(e)


func _home(k: int, z: float, cells: Array) -> void:
	var box: Rect2 = cells[0].r
	for c: Dictionary in cells:
		box = box.merge(c.r)
	_entry(k, z, box, "pd_cells", {"cells": cells.duplicate()})


## What is left of the hall, cut into pieces: {"free": where things may stand}.
func _dayroom() -> void:
	var keep := []
	for t: Rect2 in taken:
		keep.append(t.grow(0.78))
	for s: Dictionary in stairs:
		keep.append(s.all.grow(0.7))
	for d: Dictionary in plan.get("links", []) + InteriorBuilder.all_doors(plan):
		var c := fr.to_f(d.c)
		var into := fr.dir_f(d["in"])
		keep.append(Rect2(c, Vector2.ZERO).expand(c + into * (DEEP + 1.8)).grow(1.1))
	var nx := maxi(1, roundi(region.size.x / CHUNK))
	var ny := maxi(1, roundi(region.size.y / CHUNK))
	var first := true
	for j in ny:
		for i in nx:
			var r := Rect2(region.position + region.size * Vector2(float(i) / nx, float(j) / ny), region.size / Vector2(nx, ny))
			var mine := keep.filter(func(o): return o.intersects(r))
			# (A piece that is all cells and the way along them has room for nothing.)
			var free := 0
			for y in int(r.size.y / 0.6):
				for x in int(r.size.x / 0.6):
					var p := r.position + Vector2(x + 0.5, y + 0.5) * 0.6
					free += int(not mine.any(func(o): return o.has_point(p)) and Geometry2D.is_point_in_polygon(p, fring))
			if free < 6:
				continue
			_entry(0, floor0, r, "pd_dayroom", {"keep": mine, "ring": fring, "first": first, "n": j * nx + i})
			first = false
