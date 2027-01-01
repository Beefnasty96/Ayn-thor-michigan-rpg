extends SceneTree
## What lies on the floors of ransacked homes and offices (litter.gd) and which chairs were knocked over, for FurnishTests.cs: for each room of every 12th building
## who was there, how many corners the trash has (main, fine), the things on the floor (what, which look, where) and the chairs that lie (which piece, where).
## Built like furnish.gd.

const TILES := [Vector2i(529, 467), Vector2i(528, 468)]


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


func _replace(s: String, a: String, b: String) -> String:
	if not s.contains(a):
		push_error("SCRIPT ERROR: not there any more: " + a)
	return s.replace(a, b)


func _word(s: String, word: String, by: String) -> String:
	return RegEx.create_from_string("(?<![A-Za-z_.])%s(?![A-Za-z_])" % word).sub(s, by, true)


func _builder() -> GDScript:
	var s := FileAccess.get_file_as_string("res://scripts/interior_builder.gd").replace("\r", "")
	s = _replace(s, "class_name InteriorBuilder\n", "")
	var from := s.find("\nclass Geo:")
	s = s.substr(0, from) + "\nstatic var BLOCKS\n" + s.substr(s.find("\nstatic func _cut("))
	s = _word(_word(s, "Geo", "InteriorBuilder.Geo"), "Frame", "InteriorBuilder.Frame")
	s = _replace(s, "\tvar furn := Furnish.new(", "\tBLOCKS.KEY = hash([plan.c, \"homes\"])\n\tvar furn: Furnish = BLOCKS.new(")
	s = _replace(s, "\t\tfurn.sack = Ransack.with(fate)\n", "\t\tpass\n")
	s = _replace(s, "\t\tvar key := rng.randi()\n", "\t\tvar key: int = BLOCKS.KEY\n")
	var g := GDScript.new()
	g.source_code = s
	if g.reload() != OK:
		push_error("SCRIPT ERROR: the changed builder doesn't compile")
	g.BLOCKS = Blocks
	return g


func _name(x: Variant) -> int:
	return 0 if x == null else hash(x) % 65536


func _job(out: PackedByteArray, tools: GDScript, e: Dictionary) -> int:
	var maker := StorageMaker.new()
	var h := HomeFurnish.furnisher(e)
	maker.sack = Ransack.of(e)
	var list := h.furnish(e)
	var lie := PackedFloat32Array()
	for q in list.size():
		var p: Dictionary = list[q]
		var was := HomeFurnish.place(h.s.frame, p, float(e.z))
		var there := was if maker.sack == null else Litter.tipped(h, maker.sack, list, q, was)
		if there != was:
			lie.append_array([q, there.origin.x, there.origin.y, there.origin.z])
		var one := maker.containers.size()
		var ends := [maker.main.v.size(), maker.fine.v.size(), maker.shadow.v.size(), maker.solid.size()]
		var loose := maker.things.size()
		maker.make(p.d, p.s, p.l, there, int(p.seed))
		HomeFurnish._push_in(maker, h.s, ends, one, loose)
	var many := maker.things.size()
	var main := maker.main.v.size()
	var fine := maker.fine.v.size()
	if maker.sack != null:
		Litter.strew(maker, maker.sack, e, h.s, list, 0)
	var things := PackedFloat32Array()
	for q in range(many, maker.things.size()):
		var t: Dictionary = maker.things[q]
		var v := int(t.more.v)
		var m := Litter._model(t.id, v)
		if (m.box as AABB).size.length() < 0.45:
			fine += (m.buf as FurnitureKit.Buf).v.size()
		else:
			main += (m.buf as FurnitureKit.Buf).v.size()
		things.append_array([_name(t.id), v, t.at.origin.x, t.at.origin.y, t.at.origin.z])
	tools.put(out, PackedFloat32Array([-1 if maker.sack == null else maker.sack.fate, maker.main.v.size() - main, maker.fine.v.size() - fine]))
	tools.put(out, things)
	tools.put(out, lie)
	return things.size() / 5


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
			if bi % 12 != 0:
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
			tools.put(out, PackedFloat32Array([bi, homes.size()]))
			for e: Dictionary in homes:
				pieces += _job(out, tools, e)
				rooms += 1
		print("%d_%d: %d buildings, %d rooms, %d things" % [k.x, k.y, many, rooms, pieces])
		tools.save(out, "litter_%d_%d.bytes" % [k.x, k.y])
	cat.free()
	print("GOLDEN litter ok")
	quit()
