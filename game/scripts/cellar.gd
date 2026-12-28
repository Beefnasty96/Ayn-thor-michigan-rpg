class_name Cellar
extends RefCounted
## Basements. choose() decides which buildings have one; build() makes its rooms: concrete, block or
## fieldstone walls, joists with ducts under them, steel posts and a beam, or a finished family room.
## The stairs run right under those of the house (or down from a closet of their own in houses with one
## storey). Digs takes the ground away inside the outline.
##
## It is dark down there. The lamps are not lights of the engine: cellar.gdshaderinc works out from
## their places which walls and furniture they reach, room by room, so they cost next to nothing and
## don't shine through walls.

const S = preload("res://scripts/surfaces.gd")
const Rooms = preload("res://scripts/room_survey.gd")

## How many buildings of a kind have a basement in Michigan. Not listed: none.
const CHANCE := {"house": 0.78, "church": 0.7, "bar": 0.5, "bank": 0.5, "police": 0.5, "apartment": 0.5, "library": 0.45,
	"restaurant": 0.35, "school": 0.35, "museum": 0.35, "cafe": 0.3, "office": 0.3, "hotel": 0.3, "store": 0.25, "commercial": 0.2}
## Houses that stand on blocks or on the water, or seldom have one.
const CLASSES := {"static_caravan": 0.0, "houseboat": 0.0, "cabin": 0.25}
const DEEP := 2.7                ## floor to floor
const DEEPER := 3.0              ## ... in what is not a house
const SMALLEST := 45.0           ## m²
const SMALLEST_FLAT := 62.0      ## with one storey, the stairs down take room from the house
const LARGEST := 900.0
const BOARDS := 0.03             ## the subfloor is this thick: the joists hang below it
const JOIST := 0.41              ## from one to the next (16 inches)
const MOST := 12                 ## rooms, as in cellar.gdshaderinc
const LAMPS := 16                ## ... and lamps
const WIDTH := {"cl_utility": 3.1, "cl_storage": 2.8, "cl_workshop": 3.6, "cl_fruit": 2.1, "bathroom": 2.3, "bedroom": 3.5, "office": 3.0}
## Rooms with bare walls and joists.
const BARE := ["cl_main", "cl_utility", "cl_storage", "cl_workshop", "cl_fruit", "cl_stock"]
const GALVANIZED := Color(0.62, 0.64, 0.66, S.GALVANIZED / 255.0)
const JOISTS := Color(0.50, 0.38, 0.26, S.F_WOOD / 255.0)
const IRON := Color(0.33, 0.17, 0.13, S.F_METAL / 255.0)      ## red lead


# ------------------------------------------------------------------ which buildings

## Give a building's plan its "cellar": {"depth"}, if it has one.
static func choose(plan: Dictionary, b: Dictionary, ring: PackedVector2Array, area: float, one_storey: bool) -> void:
	var kind: String = plan.kind
	if not CHANCE.has(kind) or b.has("mcf") or b.has("amt") or b.has("vv") or not (plan.units as Array).is_empty():
		return
	if area < (SMALLEST_FLAT if one_storey else SMALLEST) or area > LARGEST:
		return
	var chance: float = CLASSES.get(String(b.c), CHANCE[kind])
	if float(absi(hash([ring[0], "cellar"])) % 1000) < chance * 1000.0:
		plan["cellar"] = {"depth": DEEP if kind == "house" else DEEPER}


# ------------------------------------------------------------------ rooms

## The rooms of a basement for FloorPlanner.solve(): one big one round the stairs, and smaller ones
## along the walls away from them.
static func _cells(planner: FloorPlanner, stair: Dictionary, main: String, roles: Array, rng: RandomNumberGenerator) -> Array:
	var rest := Rect2(planner.lo, planner.up - planner.lo)
	var well: Rect2 = stair.room
	var out := [FloorPlanner.cell(rest, main, 0, {"hub": true})]
	var roomy := clampf(sqrt(rest.get_area() / 95.0), 1.0, 1.4)
	for _turn in 4:
		if roles.is_empty():
			break
		var walls := []
		for side in 4:
			var a := 1 if side in [0, 2] else 0
			var d := well.position[a] - rest.position[a] if side in [0, 3] else rest.end[a] - well.end[a]
			if d >= 2.4 and rest.size[a] >= 6.0:
				walls.append([rng.randf() + minf(d, 5.0) * 0.25, side, d])
		if walls.is_empty():
			break
		walls.sort_custom(func(m, n): return m[0] > n[0])
		var side: int = walls[0][1]
		var a := 1 if side in [0, 2] else 0
		var room: float = walls[0][2]
		var deep := minf(room if room < 4.2 else rng.randf_range(2.8, 4.2) * roomy, minf(room, rest.size[a] - 3.4))
		var length := rest.size[1 - a]
		var row := []
		var used := 0.0
		while not roles.is_empty() and (row.is_empty() or used + float(WIDTH[roles[0]]) * roomy <= length + 0.3):
			row.append(roles.pop_front())
			used += float(WIDTH[row[-1]]) * roomy
		# What is left over makes the rooms wider, or stays part of the big one.
		var wider := length / used if length / used < 1.45 else 1.15
		var from_end := rng.randf() < 0.5
		var t := 0.0
		for role: String in row:
			var w := float(WIDTH[role]) * roomy * wider
			var r := Rect2()
			r.position[a] = rest.position[a] if side in [0, 3] else rest.end[a] - deep
			r.size[a] = deep
			r.position[1 - a] = rest.end[1 - a] - t - w if from_end else rest.position[1 - a] + t
			r.size[1 - a] = w
			out.append(FloorPlanner.cell(r, role, side))
			t += w
		if side in [0, 3]:
			rest.position[a] += deep
		rest.size[a] -= deep
	return out


## What the rooms are for: [the big one, [the others, most needed first]].
static func _uses(kind: String, area: float, rng: RandomNumberGenerator) -> Array:
	var n := clampi(roundi((area - 40.0) / 21.0) + rng.randi_range(0, 1), 0, 7)
	if kind != "house":
		var out := []
		for q in clampi(roundi(area / 80.0) + 1, 1, 6):
			out.append("cl_utility" if q == 0 else ("cl_workshop" if q == 3 else "cl_storage"))
		return ["cl_stock", out]
	var roll := rng.randf()
	var more := []
	if roll < 0.42 or area < 60.0:
		more = ["cl_storage", "cl_workshop", "cl_fruit"]
	elif roll < 0.68:
		more = ["cl_workshop", "bathroom", "cl_storage", "cl_fruit", "office"]
	else:
		more = ["bathroom", "bedroom", "office", "cl_storage", "cl_workshop", "bedroom"]
	for q in range(more.size() - 1, 0, -1):
		var o := rng.randi() % (q + 1)
		var keep: String = more[q]
		more[q] = more[o]
		more[o] = keep
	return ["cl_main" if roll < 0.42 or area < 60.0 else "cl_rec", (["cl_utility"] + more).slice(0, n)]


## Walls, floor and ceiling of a room, as RoomFinish.room(); "outer": the outside walls, if they differ.
static func _finish(role: String, house: bool, ground: Dictionary, finish: RoomFinish, rng: RandomNumberGenerator) -> Dictionary:
	if role in BARE:
		var f := ground.duplicate()
		if role == "cl_fruit" and rng.randf() < 0.5:
			f.floor = Surfaces.tint(S.DIRT_FLOOR, Color(0.42, 0.34, 0.25))
		elif role == "cl_workshop" and rng.randf() < 0.4:
			f.outer = Surfaces.tint(S.GROOVE_PANEL, Color(0.62, 0.48, 0.33))
		return f
	var f: Dictionary = finish.room(role, "house" if house else "office").duplicate() if role != "cl_rec" else {}
	if role == "cl_rec":
		var wood: Color = finish.pick(RoomFinish.WOODS)
		f = {"wall": Surfaces.tint(S.PAINT, finish.pick(RoomFinish.PALE)), "low": Color.WHITE, "low_h": 0.0, "skirt": RoomFinish.SKIRT_WHITE}
		match rng.randi() % 5:
			0, 1: f.wall = Surfaces.tint(S.WOOD_PANEL, wood.lightened(0.08))          # as in 1974
			2: f.wall = Surfaces.tint(S.KNOTTY_PINE, Color(0.74, 0.54, 0.33))
			3: RoomFinish._low(f, S.BEADBOARD, RoomFinish.WHITE, 0.95)
		if rng.randi() % 5 < 3:
			f.skirt = RoomFinish.SKIRT_WOOD
		f.floor = finish.pick([Surfaces.tint(finish.carpet, finish.carpet_color), Surfaces.tint(S.CARPET_LOOP, finish.pick(RoomFinish.CARPETS)),
			Surfaces.tint(S.CARPET, Color(0.44, 0.40, 0.24)), Surfaces.tint(S.CHECKER, RoomFinish.WHITE), Surfaces.tint(S.VCT, finish.pick(RoomFinish.VCT)),
			Surfaces.tint(S.LAMINATE, wood)])
	f.ceiling = Surfaces.tint(S.CEILING_2X4 if rng.randf() < 0.6 else S.CEILING_2X2, RoomFinish.WHITE)
	return f


## The bare parts of a basement: what the foundation is made of, partitions, floor and ceiling.
static func _foundation(house: bool, finish: RoomFinish, rng: RandomNumberGenerator) -> Dictionary:
	var gray := Color(0.60, 0.60, 0.57)
	var outer: Color = finish.pick([Surfaces.tint(S.CONCRETE_OLD, gray), Surfaces.tint(S.CMU, gray), Surfaces.tint(S.CMU, Color(0.66, 0.65, 0.62)),
		Surfaces.tint(S.CMU_PAINTED, Color(0.84, 0.84, 0.80)), Surfaces.tint(S.CMU_PAINTED, Color(0.62, 0.70, 0.68)), Surfaces.tint(S.CONCRETE_BOARDS, gray)] if finish.modern or not house else \
		[Surfaces.tint(S.FIELDSTONE, Color(0.58, 0.55, 0.50)), Surfaces.tint(S.FIELDSTONE, Color(0.72, 0.71, 0.67)), Surfaces.tint(S.CMU, gray),
		Surfaces.tint(S.CMU_PAINTED, Color(0.82, 0.82, 0.77)), Surfaces.tint(S.BRICK_COMMON, Color(0.52, 0.32, 0.25)), Surfaces.tint(S.CONCRETE_OLD, gray)])
	var inner: Color = finish.pick([Surfaces.tint(S.PAINT, Color(0.78, 0.76, 0.71)), Surfaces.tint(S.CMU, gray), Surfaces.tint(S.BARN_BOARD, Color(0.56, 0.46, 0.35)),
		Surfaces.tint(S.GROOVE_PANEL, Color(0.66, 0.54, 0.39))]) if house else Surfaces.tint(S.CMU_PAINTED, Color(0.78, 0.78, 0.74))
	var floor_: Color = finish.pick([Surfaces.tint(S.CONCRETE_FLOOR, Color(0.55, 0.54, 0.52)), Surfaces.tint(S.CONCRETE_FLOOR, Color(0.49, 0.48, 0.46)), Surfaces.tint(S.CONCRETE_CRACKED, Color(0.52, 0.51, 0.49)),
		Surfaces.tint(S.CONCRETE_CRACKED, Color(0.57, 0.55, 0.52)), Surfaces.tint(S.EPOXY, Color(0.46, 0.49, 0.50))])
	return {"wall": inner, "outer": outer, "low": outer, "low_h": 0.0, "floor": floor_, "skirt": RoomFinish.SKIRT_NONE,
		"ceiling": Surfaces.tint(S.CEILING_BOARDS, Color(0.44, 0.33, 0.23)) if house else Surfaces.tint(S.CONCRETE_PANEL, Color(0.56, 0.56, 0.54))}


# ------------------------------------------------------------------ building it

## The basement of a building that InteriorBuilder has just laid out (its planner is used again).
## Adds its rooms to `homes`, as storey -1. Returns {"mesh", "shape", "z": its floor, "light": see
## uniforms()}.
static func build(plan: Dictionary, planner: FloorPlanner, furn: Furnish, ring: PackedVector2Array, area: float, stair: Dictionary, homes: Array) -> Dictionary:
	var fr := furn.fr
	var depth: float = plan.cellar.depth
	var floor0: float = plan.floor
	var z := floor0 - depth
	var house: bool = plan.kind == "house"
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([ring[0], "rooms"]))
	var before := planner.rng
	planner.rng = rng
	var uses := _uses(plan.kind, absf(area), rng)
	var cells := _cells(planner, stair, uses[0], (uses[1] as Array).duplicate(), rng)
	if cells.size() == 1 and uses[0] == "cl_rec":
		cells[0].role = "cl_main"          # the furnace has to go somewhere
	var a := 0 if stair.along_x else 1
	var flight: Rect2 = stair.flight
	var way := _way_down(plan.cellar, fr, planner, stair, cells)
	var solved := planner.solve(cells, stair, [InteriorBuilder._stair_end(stair, flight.position[a] - 0.45)], -1)
	planner.rng = before
	var rooms: Dictionary = solved.rooms
	var finish := RoomFinish.new("house" if house else "office", rng)
	var ground := _foundation(house, finish, rng)
	var fins := {}
	for r: int in rooms:
		fins[r] = _finish(rooms[r].role, house, ground, finish, rng)
	var main: int = solved.first
	if not way.is_empty():
		planner.keep = {"room": planner.room_at(way.stand), "keep": way.keep, "stand": way.stand}

	var g := InteriorBuilder.Geo.new(fr)
	for part: PackedVector2Array in ([ring] if way.is_empty() else SewerKit.around_hole(ring, way.drain.p)):
		g.flat(part, z, true, Color.WHITE, true, false)
	var top := func(r: int) -> float: return floor0 - (BOARDS if rooms.has(r) and rooms[r].role in BARE and house else InteriorBuilder.SLAB)
	for up: bool in [true, false]:
		var parts := planner.pieces(not up)
		for r: int in parts:
			for part: Variant in parts[r]:
				var poly := PackedVector2Array()
				for p: Vector2 in (part if part is PackedVector2Array else [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]):
					poly.append(p)
				if not up and house and rooms[r].role in BARE:
					_joists(g, fr, poly, planner, floor0)
				for q in poly.size():
					poly[q] = fr.to_uv(poly[q])
				for bit: PackedVector2Array in ([poly] if way.is_empty() or not up or not _near(poly, way.drain.p) else SewerKit.around_hole(poly, way.drain.p)):
					g.flat(bit, z if up else top.call(r), up, fins[r].floor if up else fins[r].ceiling, false)
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var e := (p1 - p0).normalized()
		var inward := Vector3(-e.y, 0, e.x) if area > 0 else Vector3(e.y, 0, -e.x)
		var stretches := planner.behind(q)
		if stretches.is_empty():
			stretches = [[0.0, p0.distance_to(p1), main]]
		for s: Array in stretches:
			var f: Dictionary = fins.get(s[2], ground)
			if f.has("outer"):
				f = f.duplicate()
				f.wall = f.outer
			g.partition(p0 + e * float(s[0]), p0 + e * float(s[1]), s[0], z, floor0 if not rooms.has(s[2]) else top.call(s[2]), z, inward, f, true)
	for w: Dictionary in solved.walls:
		InteriorBuilder._partition(g, planner, solved.walls, w, fins, finish, z, maxf(top.call(w.ra), top.call(w.rb)))
	InteriorBuilder._flight(g, fr, stair, z, depth)
	_handrail(g, fr, stair, z, depth)

	furn.start(solved, z, depth - InteriorBuilder.SLAB)
	var first := homes.size()
	var order := [main] + rooms.keys().filter(func(r): return r != main)
	for r: int in order:
		var m: Dictionary = rooms.get(r, {})
		if m.is_empty() or int(m.depth) < 0:
			continue
		var survey := furn.survey(m, ring, plan.facade, -1)
		if survey != null:
			homes.append({"room": survey, "k": -1, "z": z, "c": fr.to_uv((m.box as Rect2).get_center()), "under": plan.kind})
			if m.role == "cl_utility" or (r == main and not rooms.values().any(func(o): return o.role == "cl_utility" and int(o.depth) >= 0)):
				homes[-1]["utility"] = true
	var spot := _beam(g, fr, planner, rooms, main, stair, homes[first].room if homes.size() > first else null, z, floor0, house)
	var lamps := _lamps(g, fr, planner, solved, order.slice(0, MOST), stair, z, floor0, house, spot, rng)
	var res := g.result()
	var middle := flight.get_center()
	middle[a] = flight.end[a] + 0.7
	planner.keep = {}
	var light := uniforms(fr, rooms, order.slice(0, MOST), lamps)
	var out := {}
	if not way.is_empty():
		var p: Vector2 = way.drain.p
		# It opens to where there is most room.
		var side := Vector2.RIGHT
		var best := -INF
		for d: Vector2 in [fr.ex, fr.ey, -fr.ex, -fr.ey]:
			var room := 0.0
			while room < 2.5 and planner.room_at(fr.to_f(p + d * (room + 0.3))) == planner.room_at(way.stand):
				room += 0.3
			room -= 1.5 * absf(d.dot(((way.drain.land as Vector2) - p).normalized()))
			if room > best:
				best = room
				side = d
		out["drain"] = {"kind": way.drain.get("kind", "grate"), "p": p, "z": z, "side": side, "dim": clampf(light_at(light, Vector3(p.x, z + 0.1, p.y)), 0.16, 1.0)}
		if way.drain.has("id"):
			out.drain["id"] = way.drain.id
			out.drain["rug"] = Bunkers.rug(p, side, z, absi(hash(p)))
	out.merge({"mesh": res.mesh, "shape": res.shape, "z": z, "light": light,
		"top": fr.to_uv(middle), "dir": -(fr.ex if stair.along_x else fr.ey), "length": flight.size[a], "floor": floor0})
	return out


## The hole and the place where one climbs out of it. Empty without a hatch.
static func hatch_area(cellar: Dictionary, fr: InteriorBuilder.Frame) -> Rect2:
	if not cellar.has("drain"):
		return Rect2()
	return Rect2(fr.to_f(cellar.drain.p), Vector2.ZERO).grow(0.60).merge(Rect2(fr.to_f(cellar.drain.land), Vector2.ZERO).grow(0.42))


## A hatch in the floor: to the sewers (Sewers) or to a bunker (Bunkers). {} if there is none, or the stairs come
## down right there. Adds a cell round it, so that no wall is built across.
static func _way_down(cellar: Dictionary, fr: InteriorBuilder.Frame, planner: FloorPlanner, stair: Dictionary, cells: Array) -> Dictionary:
	if not cellar.has("drain"):
		return {}
	var hole := fr.to_f(cellar.drain.p)
	var stand := fr.to_f(cellar.drain.land)
	var keep := hatch_area(cellar, fr)
	var a := 0 if stair.along_x else 1
	var steps: Rect2 = (stair.flight as Rect2).grow(0.12)
	steps.position[a] -= 0.8
	steps.size[a] += 0.8
	if steps.intersects(keep):
		return {}
	var inside := 0
	for n in cells.size():
		if (cells[n].rect as Rect2).has_point(hole):
			inside = n
	cells.append(FloorPlanner.cell(keep.intersection(Rect2(planner.lo, planner.up - planner.lo)), cells[inside].role, 0, {"hub": true, "fixed": true, "as": inside}))
	return {"drain": cellar.drain, "stand": stand, "keep": keep}


static func _near(poly: PackedVector2Array, p: Vector2) -> bool:
	var box := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box = box.expand(q)
	return box.grow(Sewers.SHAFT).has_point(p)


## The joists under a piece of the floor above, across the building.
static func _joists(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, poly: PackedVector2Array, planner: FloorPlanner, floor0: float) -> void:
	var lo := Vector2(INF, INF)
	var up := Vector2(-INF, -INF)
	for p in poly:
		lo = lo.min(p)
		up = up.max(p)
	var x := planner.lo.x + ceilf((lo.x - planner.lo.x) / JOIST) * JOIST
	while x < up.x - 0.02:
		for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, lo.y - 0.1), Vector2(x, up.y + 0.1)]), poly):
			var p0 := fr.to_uv(part[0])
			var p1 := fr.to_uv(part[part.size() - 1])
			bar(g, Vector3(p0.x, floor0 - 0.14, p0.y), Vector3(p1.x, floor0 - 0.14, p1.y), 0.045, 0.22, JOISTS)
		x += JOIST


## A long thin box from a to b: joists, beams, ducts, pipes. Without ends.
static func bar(g: InteriorBuilder.Geo, a: Vector3, b: Vector3, wide: float, high: float, color: Color) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.02:
		return
	d /= length
	var right := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := right.cross(d)
	var r := right * wide * 0.5
	var u := up * high * 0.5
	for e: Array in [[r, u, right, high], [-r, u, -right, high], [u, r, up, wide], [-u, r, -up, wide]]:
		var o: Vector3 = e[0]
		var s: Vector3 = e[1]
		g.quad(a + o - s, b + o - s, b + o + s, a + o + s, e[2], color, false, InteriorBuilder.Geo._uvs(0.0, length, 0.0, e[3]))


static func _handrail(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, stair: Dictionary, z: float, depth: float) -> void:
	var a := 0 if stair.along_x else 1
	var f: Rect2 = stair.flight
	var room: Rect2 = stair.room
	var open_low := f.position[1 - a] - room.position[1 - a] > room.end[1 - a] - f.end[1 - a]
	var side := f.position[1 - a] + 0.05 if open_low else f.end[1 - a] - 0.05
	var at := func(t: float, y: float) -> Vector3:
		var p := Vector2()
		p[a] = lerpf(f.position[a], f.end[a], t)
		p[1 - a] = side
		p = fr.to_uv(p)
		return Vector3(p.x, z + depth * t + y, p.y)
	bar(g, at.call(0.0, 0.92), at.call(0.72, 0.92), 0.05, 0.05, JOISTS)
	for t: float in [0.03, 0.36, 0.70]:
		bar(g, at.call(t, 0.05), at.call(t, 0.92), 0.05, 0.05, JOISTS)


## A steel beam down the middle on posts, and the duct beside it. Returns the line it follows, across the
## building, in the frame.
static func _beam(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, planner: FloorPlanner, rooms: Dictionary, main: int, stair: Dictionary, survey: RoomSurvey,
		z: float, floor0: float, house: bool) -> float:
	var lo := planner.lo
	var up := planner.up
	var y := (lo.y + up.y) * 0.5
	var well := (stair.flight as Rect2).grow(0.2)
	if y > well.position.y - 0.15 and y < well.end.y + 0.15:
		y = well.position.y - 0.2 if well.position.y - lo.y > up.y - well.end.y else well.end.y + 0.2
	if up.y - lo.y < 5.0:
		return y
	var under := floor0 - InteriorBuilder.SLAB
	# Where there are bare rooms on the line.
	var runs := []
	var x := lo.x + 0.1
	while x < up.x:
		var r := planner.room_at(Vector2(x, y))
		var bare: bool = rooms.has(r) and rooms[r].role in BARE and not well.has_point(Vector2(x, y))
		if bare:
			if runs.is_empty() or x - float(runs[-1][1]) > 0.25:
				runs.append([x, x])
			runs[-1][1] = x
		x += 0.2
	for run: Array in runs:
		if float(run[1]) - float(run[0]) < 1.0:
			continue
		var line := func(t: float, off: float, h: float) -> Vector3:
			var p := fr.to_uv(Vector2(t, y + off))
			return Vector3(p.x, h, p.y)
		bar(g, line.call(run[0], 0.0, under - 0.005), line.call(run[1], 0.0, under - 0.005), 0.12, 0.012, IRON)
		bar(g, line.call(run[0], 0.0, under - 0.09), line.call(run[1], 0.0, under - 0.09), 0.018, 0.16, IRON)
		bar(g, line.call(run[0], 0.0, under - 0.175), line.call(run[1], 0.0, under - 0.175), 0.12, 0.012, IRON)
		var side := 0.42 if y < (lo.y + up.y) * 0.5 + 0.01 else -0.42
		if house:
			bar(g, line.call(run[0], side, under - 0.10), line.call(run[1], side, under - 0.10), 0.42, 0.20, GALVANIZED)
			for off: float in [0.62, 0.70]:
				bar(g, line.call(run[0], off * signf(side) + side * 0.2, under - 0.03), line.call(run[1], off * signf(side) + side * 0.2, under - 0.03), 0.022, 0.022, Color(0.60, 0.36, 0.24, S.F_METAL / 255.0))
		else:
			for e: Array in [[side, 0.14, Color(0.72, 0.71, 0.67, S.F_PAINTED / 255.0)], [side * 1.6, 0.08, Color(0.52, 0.16, 0.12, S.F_METAL / 255.0)]]:
				bar(g, line.call(run[0], e[0], under - 0.12), line.call(run[1], e[0], under - 0.12), e[1], e[1], e[2])
	# Posts in the big room, where nobody walks.
	if survey == null or not rooms[main].role in BARE:
		return y
	var n := maxi(1, roundi((up.x - lo.x) / 2.9))
	for q in range(1, n):
		for off: float in [0.0, 0.45, -0.45, 0.9, -0.9]:
			var c := Vector2(lerpf(lo.x, up.x, float(q) / n) + off, y)
			var r := Rect2(c - Vector2(0.07, 0.07), Vector2(0.14, 0.14))
			if planner.room_at(c) != main or not survey.holds(r.grow(0.3)) or (survey.blocked + survey.ways).any(func(o): return o.grow(0.05).intersects(r)):
				continue
			_post(g, fr.to_uv(c), z, under - 0.18)
			survey.solid.append(r)
			break
	return y


static func _post(g: InteriorBuilder.Geo, c: Vector2, z0: float, z1: float) -> void:
	for q in 8:
		var a := TAU * q / 8.0
		var b := TAU * (q + 1) / 8.0
		var p0 := c + Vector2(cos(a), sin(a)) * 0.048
		var p1 := c + Vector2(cos(b), sin(b)) * 0.048
		var n := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		g.quad(Vector3(p0.x, z0, p0.y), Vector3(p1.x, z0, p1.y), Vector3(p1.x, z1, p1.y), Vector3(p0.x, z1, p0.y), n, IRON, true,
			InteriorBuilder.Geo._uvs(q * 0.037, (q + 1) * 0.037, 0.0, z1 - z0))
	for y: float in [z0, z1 - 0.012]:
		var h := 0.09
		g.block(PackedVector2Array([c + Vector2(-h, -h), c + Vector2(h, -h), c + Vector2(h, h), c + Vector2(-h, h)]), y, y + 0.012, IRON)


# ------------------------------------------------------------------ light

## The lamps, drawn and as a list: [{"p": place in the frame (y up), "room": its number in `order`, "power"}].
## One that flickers has a power below 0. The first is the daylight on the stairs.
static func _lamps(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, planner: FloorPlanner, solved: Dictionary, order: Array, stair: Dictionary, z: float, floor0: float,
		house: bool, beam: float, rng: RandomNumberGenerator) -> Array:
	var rooms: Dictionary = solved.rooms
	var a := 0 if stair.along_x else 1
	var flight: Rect2 = stair.flight
	var c := flight.get_center()
	c[a] = lerpf(flight.position[a], flight.end[a], 0.93)
	var out := [{"p": Vector3(c.x, floor0 + 0.7, c.y), "room": 0, "power": 0.9}]
	var power_cut := rng.randf() < 0.15
	for n in order.size():
		var m: Dictionary = rooms.get(order[n], {})
		if m.is_empty() or int(m.depth) < 0:
			continue
		var box: Rect2 = m.box
		var many := clampi(roundi(float(m.area) / 26.0), 1, 4) if n == 0 else 1
		var k := 0 if box.size.x > box.size.y else 1
		for q in many:
			var p := box.get_center()
			p[k] = box.position[k] + box.size[k] * (q + 0.5) / many
			if absf(p.y - beam) < 0.7:
				p.y = beam + (0.75 if box.end.y - beam > beam - box.position.y else -0.75)
			for off: Vector2 in [Vector2.ZERO, Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2), Vector2(2.4, 0), Vector2(-2.4, 0)]:
				if out.size() >= LAMPS - 4 or planner.room_at(p + off) != int(m.id) or flight.grow(0.4).has_point(p + off):
					continue
				var on := 0.0 if power_cut or rng.randf() > (0.85 if n == 0 and q == 0 else 0.62) else (1.0 if rng.randf() > 0.12 else -1.0)
				var bare: bool = m.role in BARE and house
				var y := floor0 - InteriorBuilder.SLAB - (0.10 if bare else 0.02)
				_lamp(g, fr, p + off, floor0 - InteriorBuilder.SLAB, bare, out.size())
				out.append({"p": Vector3(p.x + off.x, y, p.y + off.y), "room": n, "power": on * (1.0 if bare else 1.25)})
				break
	_through_doors(out, solved.walls, order, z)
	return out


## What falls in through the doorways from a room with light.
static func _through_doors(out: Array, walls: Array, order: Array, z: float) -> void:
	for w: Dictionary in walls:
		for gap: Dictionary in w.gaps:
			var ends := [order.find(w.ra), order.find(w.rb)]
			for q in 2:
				var here: int = ends[q]
				var there: int = ends[1 - q]
				var light := 0.0
				var at := FloorPlanner.wall_point(w, gap.t, 0.0)
				for l: Dictionary in out:
					if int(l.room) == there and not l.has("door"):
						light = maxf(light, float(l.power) / (1.0 + Vector2(l.p.x, l.p.z).distance_squared_to(at) * 0.12))
				if here >= 0 and there >= 0 and light > 0.1 and out.size() < LAMPS:
					out.append({"p": Vector3(at.x, z + 1.5, at.y), "room": here, "power": light * 0.5 * minf(float(gap.w), 2.0), "door": true})


## A bare bulb on a joist, or a light panel in the ceiling. number: which lamp it is, for the shader.
static func _lamp(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, at: Vector2, under: float, bulb: bool, number: int) -> void:
	var glow := Vector2(2.0 + number, 0.0)
	var c := fr.to_uv(at)
	if not bulb:
		var h := Vector2(0.30, 0.60)
		var p := []
		for o: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
			var q := fr.to_uv(at + o)
			p.append(Vector3(q.x, under - 0.012, q.y))
		g.quad(p[0], p[1], p[2], p[3], Vector3.DOWN, Color(0.95, 0.96, 0.92, S.F_PAINTED / 255.0), false, InteriorBuilder.Geo._uvs(0.0, 0.6, 0.0, 1.2), glow)
		for q in 4:
			bar(g, p[q], p[(q + 1) % 4], 0.03, 0.03, Color(0.88, 0.88, 0.86, S.F_PAINTED / 255.0))
		return
	var h := 0.05
	g.block(PackedVector2Array([c + Vector2(-h, -h), c + Vector2(h, -h), c + Vector2(h, h), c + Vector2(-h, h)]), under - 0.035, under, Color(0.86, 0.85, 0.80, S.F_PLASTIC / 255.0))
	# The bulb: two rings of a ball.
	var rings := [[under - 0.035, 0.014], [under - 0.075, 0.030], [under - 0.105, 0.026], [under - 0.128, 0.0]]
	for k in 3:
		for q in 6:
			var a := TAU * q / 6.0
			var b := TAU * (q + 1) / 6.0
			var n := Vector3(cos((a + b) * 0.5), 0.6 - 0.8 * k, sin((a + b) * 0.5)).normalized()
			var pts := []
			for e: Array in [[k, a], [k, b], [k + 1, b], [k + 1, a]]:
				pts.append(Vector3(c.x + cos(e[1]) * float(rings[e[0]][1]), rings[e[0]][0], c.y + sin(e[1]) * float(rings[e[0]][1])))
			g.quad(pts[0], pts[1], pts[2], pts[3], n, Color(1.0, 0.96, 0.86, S.F_PLASTIC / 255.0), false, PackedVector2Array(), glow)


## For cellar.gdshaderinc: where the rooms are and which lamps burn.
static func uniforms(fr: InteriorBuilder.Frame, rooms: Dictionary, order: Array, lamps: Array) -> Dictionary:
	var boxes := PackedVector4Array()
	for r: int in order:
		var box: Rect2 = rooms[r].box if rooms.has(r) else Rect2()
		boxes.append(Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
	var at := PackedVector4Array()
	var power := PackedFloat32Array()
	for l: Dictionary in lamps:
		at.append(Vector4(l.p.x, l.p.y, l.p.z, l.room))
		power.append(l.power)
	var out := {"cl_frame": Vector4(fr.o.x, fr.o.y, fr.ex.x, fr.ex.y), "cl_rooms": boxes.size(), "cl_lamps": at.size()}
	boxes.resize(MOST)
	at.resize(LAMPS)
	power.resize(LAMPS)
	out.merge({"cl_room": boxes, "cl_lamp": at, "cl_power": power})
	return out


## How bright it is at a place (tile-local) in the light of uniforms(), about as the shader has it.
static func light_at(light: Dictionary, p: Vector3) -> float:
	var f: Vector4 = light.cl_frame
	var d := Vector2(p.x - f.x, p.z - f.y)
	var at := Vector3(d.x * f.z + d.y * f.w, p.y, -d.x * f.w + d.y * f.z)
	var room := 0
	for q in range(1, int(light.cl_rooms)):
		var r: Vector4 = light.cl_room[q]
		if at.x > r.x and at.z > r.y and at.x < r.z and at.z < r.w:
			room = q
	var sum := 0.0
	for q in int(light.cl_lamps):
		var l: Vector4 = light.cl_lamp[q]
		if roundi(l.w) == room:
			sum += absf(light.cl_power[q]) * 0.6 / (1.0 + at.distance_squared_to(Vector3(l.x, l.y, l.z)) * 0.16)
	return 1.0 - exp(-1.25 * sum)


# ------------------------------------------------------------------ the way down

## What keeps you from falling into the stairs on the ground floor: walls up to the ceiling with a
## doorway at the top of the steps, or boards under the flight that goes on up from here.
static func enclose(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, stair: Dictionary, floor0: float, storey: float, up: bool, wall: Color, trim: Color) -> void:
	var f: Rect2 = stair.flight
	var room: Rect2 = stair.room
	var a := 0 if stair.along_x else 1
	var at := func(along: float, across: float) -> Vector2:
		var p := Vector2()
		p[a] = along
		p[1 - a] = across
		return fr.to_uv(p)
	var s0 := f.position[a]
	var s1 := f.end[a]
	var top := floor0 + storey - InteriorBuilder.SLAB
	if not up:
		top = floor0 + storey - 0.01
	for side in 2:
		var x := f.position[1 - a] if side == 0 else f.end[1 - a]
		if absf(x - (room.position[1 - a] if side == 0 else room.end[1 - a])) < 0.2:
			continue            # against a wall of the house
		if not up:
			g.wall(at.call(s0, x), at.call(s1, x), floor0, top, 0.08, wall, true)
			continue
		var p0: Vector2 = at.call(s0, x)
		var p1: Vector2 = at.call(s1, x)
		var out: Vector2 = (at.call(s0, x + 1.0) - p0) * (-1.0 if side == 0 else 1.0)
		for face: float in [1.0, -1.0]:
			var o := out * 0.03 * face
			var q0 := Vector3(p0.x + o.x, floor0, p0.y + o.y)
			var q1 := Vector3(p1.x + o.x, floor0, p1.y + o.y)
			g.quad(q0, q1, q1 + Vector3.UP * (storey - 0.3), q0 + Vector3.UP * 0.01, Vector3(out.x, 0, out.y) * face, wall, true, InteriorBuilder.Geo._uvs(0.0, s1 - s0, 0.0, storey - 0.3))
	if not up:
		g.wall(at.call(s0, f.position[1 - a]), at.call(s0, f.end[1 - a]), floor0, top, 0.08, wall, true)
	# The door frame.
	var c0 := f.position[1 - a]
	var c1 := f.end[1 - a]
	g.wall(at.call(s1, c0), at.call(s1, c1), floor0 + 2.1, top if not up else floor0 + storey - 0.3, 0.08, wall, false)
	for c: float in [c0 + 0.02, c1 - 0.02]:
		g.wall(at.call(s1 - 0.06, c), at.call(s1 + 0.06, c), floor0, floor0 + 2.12, 0.05, trim, false)
	g.wall(at.call(s1, c0), at.call(s1, c1), floor0 + 2.06, floor0 + 2.14, 0.12, trim, false)
