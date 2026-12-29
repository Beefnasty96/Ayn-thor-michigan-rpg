class_name Bunkers
extends RefCounted
## Hidden bunkers: under the basements of a few houses, with a hatch below a rug, and out in the woods and fields,
## where only a green hatch in the grass and an air pipe give them away. plan() finds the places with the tile, build()
## makes the rooms when somebody comes near (Underground). They lie deeper than anybody can dig.
##
## A bunker: {"id", "kind": "shelter" (1961), "prepper" or "army", "p": the hatch, "top": height there, "n": normal of the ground,
## "side": the way it opens, "in": the wall the ladder is on, "ring": outline, "bb", "z": floor, "high", "seed", "cellar": building under
## whose basement it is, "pipe": the air pipe outdoors}.
## Safe on worker threads.

const S = preload("res://scripts/surfaces.gd")

const HOUSES := 0.02             ## of the houses with a basement in towns ...
const FARMS := 0.10              ## ... and in the country have one
const WOODS := 0.25              ## of the tiles in the country have one outdoors
const COUNTRY := 0.30            ## town number up to which it is the country
const COVER := 6.6               ## this much earth over the ceiling: a shovel gets to 6 m
const AWAY := 70.0               ## meters from roads and houses
const EDGE := 0.56               ## from the hatch to the wall of its ladder

## By kind: size, height, rooms as [x0, y0, x1, y1, role], the first is the main one with the hatch at its high wall.
const PLANS := {
	"shelter": {"size": Vector2(7.6, 5.2), "high": 2.30, "rooms": [[0.0, 0.0, 7.6, 5.2, "bk_main"], [4.8, 0.0, 7.6, 3.1, "bk_stores"], [4.8, 3.1, 7.6, 5.2, "bathroom"]]},
	"prepper": {"size": Vector2(10.4, 8.0), "high": 2.45, "rooms": [[0.0, 0.0, 10.4, 8.0, "bk_main"], [0.0, 0.0, 3.3, 4.8, "bk_bunks"], [0.0, 4.8, 3.3, 8.0, "bathroom"], [7.3, 0.0, 10.4, 4.5, "bk_stores"],
		[7.3, 4.5, 10.4, 8.0, "bk_armory"]]},
	"army": {"size": Vector2(17.0, 11.0), "high": 2.75, "rooms": [[0.0, 0.0, 17.0, 11.0, "bk_main"], [0.0, 0.0, 4.8, 7.0, "bk_bunks"], [0.0, 7.0, 4.8, 11.0, "bathroom"], [12.0, 0.0, 17.0, 5.6, "bk_stores"],
		[12.0, 5.6, 17.0, 11.0, "bk_power"], [4.8, 0.0, 12.0, 3.4, "bk_armory"]]},
}


# ------------------------------------------------------------------ where

static func plan(t: Dictionary, occ: Dictionary, plans: Array, sewers: Dictionary) -> Array:
	var out := []
	if t.get("open_water", false):
		return out
	var town := StreetData.town(t.i, t.j)
	for bi in plans.size():
		var p: Dictionary = plans[bi]
		if not p.has("cellar") or p.cellar.has("drain") or String(p.kind) != "house":
			continue
		var ring: PackedVector2Array = occ.rings[bi]
		var share := HOUSES if town.at(p.c) > COUNTRY else FARMS
		if float(absi(hash([ring[0], "bunker"])) % 10000) < share * 10000.0:
			var b := _below(t, ring, p, bi, sewers)
			if not b.is_empty():
				out.append(b)
	if float(absi(hash([t.i, t.j, "bunker"])) % 1000) < WOODS * 1000.0:
		var b := _outdoors(t, occ, town)
		if not b.is_empty():
			out.append(b)
	return out


## One under the basement of a house, as large as fits.
static func _below(t: Dictionary, ring: PackedVector2Array, p: Dictionary, bi: int, sewers: Dictionary) -> Dictionary:
	var fr := InteriorBuilder.Frame.new(ring)
	var fring := PackedVector2Array()
	for q in ring:
		fring.append(fr.to_f(q))
	var planner := FloorPlanner.new(fring, {}, null)
	var dice := absi(hash([ring[0], "which"]))
	for kind: String in (["prepper", "shelter"] if dice % 5 < 3 else ["shelter"]):
		var size: Vector2 = PLANS[kind].size
		for turned: bool in [false, true]:
			var sz := Vector2(size.y, size.x) if turned else size
			var free := planner.up - planner.lo - sz
			if free.x < 0.2 or free.y < 0.2:
				continue
			for q in 9:
				var o := planner.lo + free * Vector2(0.5 + 0.42 * [0, 1, -1][q % 3], 0.5 + 0.42 * [0, 1, -1][q / 3])
				if not planner.rect_inside(Rect2(o, sz)):
					continue
				var c := [Vector2(0, 0), Vector2(sz.x, 0), sz, Vector2(0, sz.y)]
				var first := (1 if turned else 0) + (2 if dice % 2 == 0 else 0)       # the first side is a long one
				var out := PackedVector2Array()
				for k in 4:
					out.append(fr.to_uv(o + c[(first + k) % 4]))
				var cellar: float = float(p.floor) - float(p.cellar.depth)
				var b := _bunker(t, "h_%d_%d_%d" % [t.i, t.j, bi], kind, out, cellar, cellar - 0.8)
				if _hits_sewer(b, sewers):
					continue
				b["cellar"] = bi
				p.cellar["drain"] = {"kind": "trap", "id": b.id, "p": b.p, "land": b.p - (b["in"] as Vector2) * 0.98}
				return b
	return {}


static func _bunker(t: Dictionary, id: String, kind: String, ring: PackedVector2Array, top: float, below: float) -> Dictionary:
	var fr := InteriorBuilder.Frame.new(ring)
	var size: Vector2 = PLANS[kind].size
	var main := _main(kind)
	var hole := fr.to_uv(Vector2(main.get_center().x, size.y - EDGE))
	var low := below
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		low = minf(low, MapTileBuilder.height_at(t, p.x, p.y) - COVER)
		box = box.expand(p)
	var high: float = PLANS[kind].high
	return {"id": id, "kind": kind, "p": hole, "top": top, "n": Vector3.UP, "side": fr.ex, "in": fr.ey, "ring": ring, "bb": box, "z": low - high, "high": high,
		"seed": absi(hash([ring[0], kind]))}


## The part of the main room that no other room takes, between those on both sides.
static func _main(kind: String) -> Rect2:
	var size: Vector2 = PLANS[kind].size
	var x0 := 0.0
	var x1 := size.x
	for r: Array in (PLANS[kind].rooms as Array).slice(1):
		if float(r[3]) >= size.y - 0.01:
			if r[0] == 0.0:
				x0 = r[2]
			else:
				x1 = r[0]
	return Rect2(x0, 0.0, x1 - x0, size.y)


static func _hits_sewer(b: Dictionary, sewers: Dictionary) -> bool:
	if sewers.is_empty() or sewers.cells.is_empty():
		return false
	var ring: PackedVector2Array = b.ring
	for x in 6:
		for y in 6:
			var p := ring[0].lerp(ring[1], x / 5.0) + (ring[3] - ring[0]) * (y / 5.0)
			for z: float in [-0.5, 1.2, float(b.high) + 0.3]:
				if Sewers.holds(sewers, Vector3(p.x, float(b.z) + z, p.y), 0.8):
					return true
	return false


## One in the woods or in a meadow, far from everything.
static func _outdoors(t: Dictionary, occ: Dictionary, town: StreetData.Town) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([t.i, t.j, "place"])
	var roads: Array = t.vec.get("roads", [])
	for _try in 60:
		var p := Vector2(rng.randf_range(60.0, 940.0), rng.randf_range(60.0, 940.0))
		var on := _cover_at(t, p)
		if not (on in [GroundPaint.TREE, GroundPaint.SHRUB, GroundPaint.SCRUB] or (on == GroundPaint.MEADOW and _try > 30)) or town.at(p) > COUNTRY:
			continue
		var ok := Sewers._normal(t, p).y > 0.97
		for q in 24:
			var o := p + Vector2.from_angle(TAU * q / 12.0) * (12.0 if q < 12 else 25.0)
			ok = ok and not _cover_at(t, o) in [GroundPaint.WATER, GroundPaint.WETLAND, GroundPaint.ASPHALT]
		for q in 40:
			if ok and InteriorBuilder._inside_other(occ, p + Vector2.from_angle(TAU * q / 8.0) * (AWAY * (q / 8 + 1) / 5.0), -1):
				ok = false
		if not ok or _road_near(roads, p, AWAY) or Wilds.taken(t, p, 2.4) or (t.has("cave") and (t.cave.bb as AABB).grow(25.0).has_point(Vector3(p.x, t.cave.z, p.y))):
			continue
		var a := rng.randf() * TAU
		var ex := Vector2.from_angle(a)
		var ey := Vector2(-ex.y, ex.x)
		var kind := "army" if rng.randf() < 0.6 else "prepper"
		var size: Vector2 = PLANS[kind].size
		var o := p - ex * _main(kind).get_center().x - ey * (size.y - EDGE)
		var b := _bunker(t, "o_%d_%d_0" % [t.i, t.j], kind, PackedVector2Array([o, o + ex * size.x, o + ex * size.x + ey * size.y, o + ey * size.y]), MapTileBuilder.height_at(t, p.x, p.y), INF)
		b.p = p
		b.n = Sewers._normal(t, p)
		b["pipe"] = p - ey * rng.randf_range(4.0, 6.5) + ex * rng.randf_range(-2.0, 2.0)
		return b
	return {}


static func _cover_at(t: Dictionary, p: Vector2) -> int:
	var m: int = t.m
	return t.lc[clampi(int(p.y / Sewers.TILE * m), 0, m - 1) * m + clampi(int(p.x / Sewers.TILE * m), 0, m - 1)] & 127


static func _road_near(roads: Array, p: Vector2, far: float) -> bool:
	for rd: Dictionary in roads:
		var l: Array = rd.p
		for q in range(0, l.size() - 3, 3):
			if Geometry2D.get_closest_point_to_segment(p, Vector2(l[q], l[q + 1]), Vector2(l[q + 3], l[q + 4])).distance_to(p) < far:
				return true
	return false


## Is a point (tile-local) in a bunker or its shaft?
static func holds(b: Dictionary, p: Vector3, more := 0.0) -> bool:
	var at := Vector2(p.x, p.z)
	if p.y < float(b.z) - 0.4 - more or p.y > float(b.top) + 0.1:
		return false
	if at.distance_to(b.p) < Sewers.SHAFT + more:
		return true
	if p.y > float(b.z) + float(b.high) + more:
		return false
	var ring: PackedVector2Array = b.ring
	var x := (ring[1] - ring[0]).normalized()
	var y := (ring[3] - ring[0]).normalized()
	var d := at - ring[0]
	return d.dot(x) > -more and d.dot(y) > -more and d.dot(x) < ring[0].distance_to(ring[1]) + more and d.dot(y) < ring[0].distance_to(ring[3]) + more


# ------------------------------------------------------------------ the rooms

## {"mesh", "shape", "light": Cellar.uniforms(), "homes": rooms for HomeFurnish, "ladder"}
static func build(b: Dictionary) -> Dictionary:
	var ring: PackedVector2Array = b.ring
	var fr := InteriorBuilder.Frame.new(ring)
	var size: Vector2 = PLANS[b.kind].size
	var fring := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	var rng := RandomNumberGenerator.new()
	rng.seed = b.seed
	var bare := []
	for q in 4:
		bare.append({"n": 0, "g": Facade.NONE, "u": Facade.NONE, "from": 0, "bw": 1.0})
	var look := {"walls": bare, "floors": 1, "storey": float(b.high), "floor": float(b.z) + float(b.high)}      # (one storey down)
	var planner := FloorPlanner.new(fring, look, rng)
	var cells := []
	for r: Array in PLANS[b.kind].rooms:
		cells.append(FloorPlanner.cell(Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), r[4], 0, {"hub": r[4] == "bk_main"}))
	var hole := fr.to_f(b.p)
	var stand := hole - Vector2(0, 0.95)
	var solved := planner.solve(cells, {}, [stand], -1)
	var rooms: Dictionary = solved.rooms
	var main: int = planner.room_at(stand)
	planner.keep = {"room": main, "keep": Rect2(hole, Vector2.ZERO).grow(0.55).merge(Rect2(stand, Vector2.ZERO).grow(0.5)), "stand": stand}
	var finish := RoomFinish.new("house", rng)
	finish.trim = Color(0.34, 0.36, 0.34, S.F_METAL / 255.0)
	var f := _finish(b.kind, finish, rng)
	var fins := {}
	for r: int in rooms:
		fins[r] = f
		if rooms[r].role == "bathroom":
			fins[r] = f.duplicate()
			fins[r].low = Surfaces.tint(S.CMU_PAINTED, Color(0.72, 0.76, 0.72))
			fins[r].low_h = 1.4
	var z: float = b.z
	var high: float = b.high
	var g := InteriorBuilder.Geo.new(fr)
	g.flat(ring, z, true, Color.WHITE, true, false)
	for part: PackedVector2Array in SewerKit.around_hole(ring, b.p):
		g.flat(part, z + high, false, f.ceiling, true)
	var parts := planner.pieces(false)
	for r: int in parts:
		for part: Variant in parts[r]:
			var poly := PackedVector2Array()
			for p: Vector2 in (part if part is PackedVector2Array else [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]):
				poly.append(fr.to_uv(p))
			g.flat(poly, z, true, fins[r].floor, false)
	for q in 4:
		var e := (ring[(q + 1) % 4] - ring[q]).normalized()
		var stretches := planner.behind(q)
		if stretches.is_empty():
			stretches = [[0.0, ring[q].distance_to(ring[(q + 1) % 4]), main]]
		for s: Array in stretches:
			g.partition(ring[q] + e * float(s[0]), ring[q] + e * float(s[1]), s[0], z, z + high, z, Vector3(-e.y, 0, e.x), fins.get(s[2], f), true)
	for w: Dictionary in solved.walls:
		InteriorBuilder._partition(g, planner, solved.walls, w, fins, finish, z, z + high)
	_shaft(g, b, f)
	_pipes(g, fr, b, planner, main)
	var furn := Furnish.new(g, fr, planner, rng)
	furn.start(solved, z, high)
	var homes := []
	var order := [main] + rooms.keys().filter(func(r): return r != main)
	for r: int in order:
		var m: Dictionary = rooms.get(r, {})
		if m.is_empty() or int(m.depth) < 0:
			continue
		var survey := furn.survey(m, ring, look, -1)
		if survey != null:
			homes.append({"room": survey, "k": -1, "z": z, "c": fr.to_uv((m.box as Rect2).get_center()), "under": b.kind})
	HomeFurnish.assign(homes, "house", b.seed)
	for h: Dictionary in homes:
		h.erase("laundry")
		h["bunker"] = b.kind
	var res := g.result()
	var dir: Vector2 = b["in"]
	var top: float = b.top
	var land: Vector2 = b.p - dir * 0.98
	return {"mesh": res.mesh, "shape": res.shape, "homes": homes, "light": Cellar.uniforms(fr, rooms, order.slice(0, Cellar.MOST), _lamps(g, fr, planner, solved, order, b, hole, rng)),
		"ladder": Sewers._ladder(b.p, dir, z, top, Vector3(land.x, top + (0.02 if not b.has("cellar") else 0.0), land.y), z + high, -1)}


static func _finish(kind: String, finish: RoomFinish, rng: RandomNumberGenerator) -> Dictionary:
	var gray := Color(0.60, 0.60, 0.57)
	var f := {"low_h": 0.0, "skirt": RoomFinish.SKIRT_NONE, "ceiling": Surfaces.tint(S.CONCRETE_PANEL, Color(0.56, 0.56, 0.54)), "floor": Surfaces.tint(S.CONCRETE_FLOOR, Color(0.50, 0.49, 0.47))}
	match kind:
		"shelter":
			# As the government's booklet showed it.
			f["wall"] = Surfaces.tint(S.CMU_PAINTED, finish.pick([Color(0.70, 0.78, 0.68), Color(0.80, 0.78, 0.66), Color(0.68, 0.76, 0.78)]))
			f.floor = Surfaces.tint(S.CHECKER, RoomFinish.WHITE) if rng.randf() < 0.4 else f.floor
		"prepper":
			f["wall"] = finish.pick([Surfaces.tint(S.CONCRETE_BOARDS, gray), Surfaces.tint(S.CONCRETE_PANEL, gray), Surfaces.tint(S.CMU, gray)])
			f.floor = Surfaces.tint(S.EPOXY, Color(0.44, 0.47, 0.48)) if rng.randf() < 0.5 else f.floor
		_:
			f["wall"] = Surfaces.tint(S.CONCRETE_BOARDS, Color(0.62, 0.62, 0.58))
			f["low"] = Surfaces.tint(S.CMU_PAINTED, Color(0.36, 0.43, 0.34))
			f.low_h = 1.25
	if not f.has("low"):
		f["low"] = f.wall
	return f


static func _shaft(g: InteriorBuilder.Geo, b: Dictionary, f: Dictionary) -> void:
	var ring := Sewers.circle(b.p, Sewers.SHAFT)
	var z0: float = float(b.z) + float(b.high)
	for q in ring.size():
		var p0 := ring[q]
		var p1 := ring[(q + 1) % ring.size()]
		var n: Vector2 = ((b.p as Vector2) - (p0 + p1) * 0.5).normalized()
		var x := q * p0.distance_to(p1)
		g.partition(p0, p1, x, z0, b.top, z0, Vector3(n.x, 0, n.y), {"low_h": 0.0, "low": f.ceiling, "wall": f.ceiling, "skirt": RoomFinish.SKIRT_NONE}, true)


## Air ducts and cables under the ceiling.
static func _pipes(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, b: Dictionary, planner: FloorPlanner, main: int) -> void:
	var under: float = float(b.z) + float(b.high)
	for e: Array in [[0.34, 0.24, 0.20, Cellar.GALVANIZED], [0.62, 0.05, 0.05, Color(0.52, 0.16, 0.12, S.F_METAL / 255.0)], [0.70, 0.05, 0.05, Color(0.62, 0.61, 0.57, S.F_PAINTED / 255.0)]]:
		var y := planner.up.y * 0.5 + float(e[0])
		var x0 := INF
		var x1 := -INF
		var x := 0.1
		while x < planner.up.x:
			if planner.room_at(Vector2(x, y)) == main:
				x0 = minf(x0, x)
				x1 = maxf(x1, x)
			x += 0.1
		if x1 > x0:
			var p0 := fr.to_uv(Vector2(x0 - 0.05, y))
			var p1 := fr.to_uv(Vector2(x1 + 0.05, y))
			Cellar.bar(g, Vector3(p0.x, under - float(e[2]) * 0.5 - 0.02, p0.y), Vector3(p1.x, under - float(e[2]) * 0.5 - 0.02, p1.y), e[1], e[2], e[3])


## The first is what comes down through the hatch: Underground turns it on. In some the batteries still last.
static func _lamps(g: InteriorBuilder.Geo, fr: InteriorBuilder.Frame, planner: FloorPlanner, solved: Dictionary, order: Array, b: Dictionary, hole: Vector2, rng: RandomNumberGenerator) -> Array:
	var under: float = float(b.z) + float(b.high)
	var out := [{"p": Vector3(hole.x, under - 0.3, hole.y), "room": 0, "power": 0.0}]
	var life := rng.randf()
	for n in mini(order.size(), Cellar.MOST):
		var m: Dictionary = solved.rooms.get(order[n], {})
		if m.is_empty():
			continue
		var box: Rect2 = m.box
		var many := 2 if n == 0 and box.get_area() > 40.0 else 1
		for q in many:
			var p := box.get_center()
			if n == 0:
				p = Vector2(hole.x + (0.0 if many == 1 else 1.6 * (q * 2 - 1)), p.y - 0.4)
			if planner.room_at(p) != int(m.id):
				continue
			var on := 0.0 if life < 0.34 or rng.randf() < 0.22 else (1.0 if rng.randf() > 0.2 else -1.0)
			Cellar._lamp(g, fr, p, under, b.kind != "prepper", out.size())
			out.append({"p": Vector3(p.x, under - 0.10, p.y), "room": n, "power": on * 1.1})
	Cellar._through_doors(out, solved.walls, order, b.z)
	return out


# ------------------------------------------------------------------ a rug with something under it

## A rug of 1.5 by 1.3 m around p that lies over a hatch, for furniture materials.
static func rug(p: Vector2, side: Vector2, z: float, seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var kit := FurnitureKit.new()
	var other := side.orthogonal()
	kit.at = Transform3D(Basis(Vector3(side.x, 0, side.y), Vector3.UP, Vector3(side.x, 0, side.y).cross(Vector3.UP)), Vector3(p.x, z, p.y))
	var c: Color = [Color(0.42, 0.14, 0.12), Color(0.20, 0.26, 0.36), Color(0.36, 0.30, 0.18), Color(0.24, 0.32, 0.22)][rng.randi() % 4]
	var skin: float = HomeFurnish.K.DAMASK / 255.0
	var half := Vector2(0.76, 0.66)
	var n := 14
	var high := func(x: float, y: float) -> float:
		var d := maxf(absf(x), absf(y))
		var up := 0.085 * smoothstep(0.64, 0.46, d)
		if absf(x + 0.345) < 0.09 and absf(y) < 0.16:
			up += 0.035                       # the handle
		return 0.010 + up + 0.004 * sin(x * 9.0 + y * 5.0)
	for i in n:
		for j in n:
			var q := []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var at := Vector2(lerpf(-half.x, half.x, float(i + o.x) / n), lerpf(-half.y, half.y, float(j + o.y) / n))
				q.append(Vector3(at.x, high.call(at.x, at.y), at.y))
			var nrm := ((q[3] - q[0]) as Vector3).cross(q[1] - q[0]).normalized()
			var edge := i == 0 or j == 0 or i == n - 1 or j == n - 1
			kit.quad(q[0], q[1], q[2], q[3], nrm if nrm.y > 0.0 else -nrm, Color(c.darkened(0.35) if edge else c, skin), Vector2(q[0].x, q[0].z), Vector2(q[1].x, q[1].z), Vector2(q[2].x, q[2].z), Vector2(q[3].x, q[3].z))
	return kit.main.mesh() if other != Vector2.ZERO else null
