extends SceneTree
## What stands in the rooms of ordinary buildings, for FurnishTests.cs. See golden.ps1.
## The Godot game's own code furnishes them, but for this: each room throws dice of its own (the Godot game throws those of the whole building on, which
## the rooms upstairs then get), and nobody was there before to take and spill things.
##
## And furnish_shared.bytes: the rooms that apartment buildings have for everybody (ApartmentFurnish), with every building of four tiles made shabby, normal and
## fancy in turn: level and tile, then for each room its building, what it is, and the pieces.
##
## For every building: its number, how many rooms are furnished piece by piece and how many with blocks. For each of the first: what it is, its walls, its
## rectangles, where one can stand, and the pieces. For each of the others: what it is, and its blocks.

const TILES := [Vector2i(529, 467), Vector2i(528, 468)]
const MORE := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467)]
const LOOKS := ["body", "front", "top", "metal", "cloth", "bedding", "sheet", "steel", "panel", "frame"]


class Blocks extends Furnish:
	static var LOG: Array
	static var KEY := 0
	var list: PackedFloat32Array

	func room(m: Dictionary) -> void:
		var at := roundi((_z - float(planner.look.floor)) / float(planner.look.storey))
		rng = RandomNumberGenerator.new()
		rng.seed = hash([KEY, at, m.id, "blocks"])
		list = PackedFloat32Array()
		super.room(m)
		LOG.append([PackedFloat32Array([m.id, hash(m.role) % 65536, at, 1.0 if home else 0.0]), list])

	func put(u0: float, v0: float, u1: float, v1: float, h0: float, h1: float, col: Color, collide := true) -> bool:
		var ok := super.put(u0, v0, u1, v1, h0, h1, col, collide)
		if ok and not _trial:
			var r := _rect(minf(u0, u1), minf(v0, v1), maxf(u0, u1), maxf(v0, v1))
			list.append_array([r.position.x, r.position.y, r.size.x, r.size.y, _z + h0, _z + minf(h1, _h - 0.05), col.r, col.g, col.b, roundi(col.a * 255.0), 1.0 if collide else 0.0])
		return ok


static func _replace(s: String, a: String, b: String) -> String:
	if not s.contains(a):
		push_error("SCRIPT ERROR: not there any more: " + a)
	return s.replace(a, b)


static func _word(s: String, word: String, by: String) -> String:
	return RegEx.create_from_string("(?<![A-Za-z_.])%s(?![A-Za-z_])" % word).sub(s, by, true)


## The builder's code, changed. more: further changes, [from, to].
static func _builder(more := []) -> GDScript:
	var s := FileAccess.get_file_as_string("res://scripts/interior_builder.gd").replace("\r", "")
	s = _replace(s, "class_name InteriorBuilder\n", "")
	var from := s.find("\nclass Geo:")
	s = s.substr(0, from) + "\nstatic var BLOCKS\n" + s.substr(s.find("\nstatic func _cut("))
	s = _word(_word(s, "Geo", "InteriorBuilder.Geo"), "Frame", "InteriorBuilder.Frame")
	s = _replace(s, "\tvar furn := Furnish.new(", "\tBLOCKS.KEY = hash([plan.c, \"homes\"])\n\tvar furn: Furnish = BLOCKS.new(")
	s = _replace(s, "\t\tfurn.sack = Ransack.with(fate)\n", "\t\tpass\n")
	s = _replace(s, "\t\tvar key := rng.randi()\n", "\t\tvar key: int = BLOCKS.KEY\n")
	for e: Array in more:
		s = _replace(s, e[0], e[1])
	var g := GDScript.new()
	g.source_code = s
	if g.reload() != OK:
		push_error("SCRIPT ERROR: the changed builder doesn't compile")
	g.BLOCKS = Blocks
	return g


static func _rects(a: Array) -> Array:
	var out := [a.size()]
	for r: Rect2 in a:
		out.append_array([r.position.x, r.position.y, r.size.x, r.size.y])
	return out


static func _name(x: Variant) -> int:
	return 0 if x == null else hash(x) % 65536


static func _job(out: PackedByteArray, tools: GDScript, e: Dictionary) -> int:
	var s: RoomSurvey = e.room
	var shared := String(e.get("use", "")).begins_with("ax_")
	tools.put(out, PackedFloat32Array([_name(s.role), s.id, s.flat, s.level, e.k, e.z, s.area, s.height, 1.0 if s.whole else 0.0, _name(e.get("use")), _name(e.get("of")), _name(e.get("under")), _name(e.get("bedroom")), _name(e.get("spare")),
		e.get("apt", -1), 1.0 if e.get("laundry", false) else 0.0, 1.0 if e.get("utility", false) else 0.0, int(e.seed) % 65536, int(e.home) % 65536]))
	var l := PackedFloat32Array()
	for w: Dictionary in s.walls:
		l.append_array([w.side, w.at, w.t0, w.t1, 1.0 if w.outside else 0.0, w.windows.size()])
		for x: Array in w.windows:
			l.append_array([x[0], x[1], x[2], x[3]])
	tools.put(out, l)
	tools.put(out, PackedFloat32Array(_rects([s.box, s.flight, s.landings]) + _rects(s.blocked) + _rects(s.ways) + _rects(s.solid) + [s.outline.size()]))
	l = PackedFloat32Array([s.reach._mask.count(1), s._inside.count(1)])
	for p: Vector2 in s.reach.points:
		l.append_array([p.x, p.y])
	tools.put(out, l)
	l = PackedFloat32Array()
	var list: Array = HomeFurnish.furnisher(e).furnish(e)
	for q: Dictionary in list:
		var at := HomeFurnish.place(s.frame, q, e.z)
		var look := 0.0
		for n in LOOKS.size():
			if q.l.has(LOOKS[n]):
				var c: Color = q.l[LOOKS[n]]
				look += (n + 1) * (c.r + 2.0 * c.g + 3.0 * c.b + 5.0 * c.a)
		l.append_array([_name(q.d.id), q.s.x, q.s.y, q.s.z, q.at.position.x, q.at.position.y, q.at.size.x, q.at.size.y, q.side, q.y, q.turn, q.on, int(q.seed) % 65536, look, at.origin.x, at.origin.y, at.origin.z])
	tools.put(out, PackedFloat32Array([1.0 if shared else 0.0]))
	tools.put(out, l)
	return list.size()


func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
	var builder := _builder()
	for k: Vector2i in TILES:
		var out := PackedByteArray()
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		t["around"] = cat.around(k)
		tools.bridges(t)
		var buildings: Array = t.vec.get("buildings", [])
		for b: Dictionary in buildings:
			if b.c == "storage":
				b.c = "warehouse"
		var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
		var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
		var occ := InteriorBuilder.building_grid(buildings)
		var plans := []
		for bi in buildings.size():
			plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
		for bi in buildings.size():
			Facade.plan(buildings[bi], t, plans[bi], bi, occ)
		var many := 0
		var rooms := 0
		var pieces := 0
		for bi in buildings.size():
			var p: Dictionary = plans[bi]
			if bi % 4 != 0 and not p.has("apt"):
				continue             # enough to tell, and a file of 3 MB instead of 11 (all were compared once)
			if p.is_empty() or p.kind in ["mechanic", "allmart", "mcfatface"] or p.units.any(func(u): return u.kind in ["mechanic", "allmart", "mcfatface"]):
				continue
			p.erase("roof")
			if p.has("cellar"):
				p.cellar.erase("drain")
			Blocks.LOG = []
			var r: Dictionary = builder.build(buildings[bi], t, p)
			if r.is_empty():
				continue
			many += 1
			var homes: Array = r.get("homes", [])
			tools.put(out, PackedFloat32Array([bi, homes.size(), Blocks.LOG.size()]))
			for e: Dictionary in homes:
				pieces += _job(out, tools, e)
				rooms += 1
			for e: Array in Blocks.LOG:
				tools.put(out, e[0])
				tools.put(out, e[1])
		print("%d_%d: %d buildings, %d rooms, %d pieces" % [k.x, k.y, many, rooms, pieces])
		tools.save(out, "furnish_%d_%d.bytes" % [k.x, k.y])
	var shared := PackedByteArray()
	var found := 0
	for k: Vector2i in MORE:
		for level in 3:
			Apartments.force = level
			var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
			t["around"] = cat.around(k)
			tools.bridges(t)
			var buildings: Array = t.vec.get("buildings", [])
			var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
			var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
			var occ := InteriorBuilder.building_grid(buildings)
			var plans := []
			for bi in buildings.size():
				plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
			for bi in buildings.size():
				Facade.plan(buildings[bi], t, plans[bi], bi, occ)
			for bi in buildings.size():
				var p: Dictionary = plans[bi]
				if not p.has("apt") or not p.apt.get("own", false):
					continue
				p.erase("roof")
				if p.has("cellar"):
					p.cellar.erase("drain")
				Blocks.LOG = []
				for e: Dictionary in builder.build(buildings[bi], t, p).get("homes", []):
					if String(e.get("use", "")).begins_with("ax_"):
						tools.put(shared, PackedFloat32Array([k.x, k.y, level, bi]))
						_job(shared, tools, e)
						found += 1
	Apartments.force = -1
	tools.save(shared, "furnish_shared.bytes")
	print("shared: %d rooms" % found)
	cat.free()
	print("GOLDEN furnish ok")
	quit()
