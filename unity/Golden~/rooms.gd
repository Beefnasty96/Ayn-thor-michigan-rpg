extends SceneTree
## The rooms of every ordinary building of some tiles, for RoomTests.cs. See golden.ps1.
## The Godot game's builder is used as it is, but for this: what it works out is written down on the way, and no room is furnished (the furniture
## throws the same dice as the rooms upstairs, which in the Unity version don't depend on it).

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467)]
const KINDS := ["door", "opening", "none"]


func _replace(s: String, a: String, b: String) -> String:
	assert(s.contains(a), "not there any more: " + a)
	if not s.contains(a):
		push_error("SCRIPT ERROR: not there any more: " + a)
	return s.replace(a, b)


func _word(s: String, word: String, by: String) -> String:
	var r := RegEx.create_from_string("(?<![A-Za-z_.])%s(?![A-Za-z_])" % word)
	return r.sub(s, by, true)


func _make(s: String) -> GDScript:
	var g := GDScript.new()
	g.source_code = s
	var e := g.reload()
	if e != OK:
		push_error("SCRIPT ERROR: the changed builder doesn't compile")
	return g


func _builders(log: Array) -> GDScript:
	var s := FileAccess.get_file_as_string("res://scripts/interior_builder.gd").replace("\r", "")
	s = _replace(s, "class_name InteriorBuilder\n", "")
	var from := s.find("\nclass Geo:")
	var to := s.find("\nstatic func _cut(")
	s = s.substr(0, from) + "\nstatic var LOG: Array\nstatic var CELLAR\n" + s.substr(to)
	s = _word(_word(s, "Geo", "InteriorBuilder.Geo"), "Frame", "InteriorBuilder.Frame")
	s = _replace(s, "Cellar.build(", "CELLAR.build(")
	s = _replace(s, "\t\tsolved[\"surveys\"] = {}\n", "\t\tsolved[\"surveys\"] = {}\n\t\tLOG.append([k, solved])\n")
	s = _replace(s, "\tvar plain: Dictionary = fins.values()[0]\n", "\tvar plain: Dictionary = fins.values()[0]\n\tsolved[\"fins\"] = fins\n\tvar began := g.idx.size()\n")
	s = _replace(s, "\tfor w: Dictionary in solved.walls:\n\t\t_partition(", "\tif not solved.has(\"sums\"):\n\t\tsolved[\"sums\"] = [g, began, g.idx.size()]\n\tfor w: Dictionary in solved.walls:\n\t\t_partition(")
	s = _replace(s, "\t\t\tg.partition(fr.to_uv(FloorPlanner.wall_point(w, e[0], fc[0])), fr.to_uv(FloorPlanner.wall_point(w, e[1], fc[0])), e[0], z, z_top, z,",
		"\t\t\tif not [e[0], e[1], fc[0]] in w.get_or_add(\"faces\", []):\n\t\t\t\tw.faces.append([e[0], e[1], fc[0]])\n\t\t\tg.partition(fr.to_uv(FloorPlanner.wall_point(w, e[0], fc[0])), fr.to_uv(FloorPlanner.wall_point(w, e[1], fc[0])), e[0], z, z_top, z,")
	s = _replace(s, "furn.survey(m, ring, look, k)", "null")
	s = _replace(s, "\t\t\tfurn.room(m)\n", "\t\t\tpass\n")
	var c := FileAccess.get_file_as_string("res://scripts/cellar.gd").replace("\r", "")
	c = _replace(c, "class_name Cellar\n", "")
	c = _replace(c, "\nconst DEEP :=", "\nstatic var LOG: Array\nstatic var BUILDER\nconst DEEP :=")
	c = _replace(c, "InteriorBuilder._partition(", "BUILDER._partition(")
	c = _replace(c, "\tvar main: int = solved.first\n", "\tvar main: int = solved.first\n\tsolved[\"fins\"] = fins\n\tLOG.append([-1, solved])\n")
	c = _replace(c, "var survey := furn.survey(m, ring, plan.facade, -1)", "var survey: RoomSurvey = null")
	var builder := _make(s)
	var cellar := _make(c)
	builder.LOG = log
	cellar.LOG = log
	builder.CELLAR = cellar
	cellar.BUILDER = builder
	return builder


func _color(c: Color) -> Array:
	return [roundi(c.a * 255.0), c.r, c.g, c.b]


func _storey(out: PackedByteArray, tools: GDScript, k: int, solved: Dictionary) -> void:
	var ids: Array = solved.rooms.keys()
	var list := PackedFloat32Array([k, ids.size(), ids.find(solved.first)])
	for r: int in ids:
		var m: Dictionary = solved.rooms[r]
		list.append_array([hash(m.role) % 65536, m.box.position.x, m.box.position.y, m.box.size.x, m.box.size.y, m.area, m.depth, m.doors.size(), m.unit, int(m.flat) % 1000])
	tools.put(out, list)
	list = PackedFloat32Array()
	for w: Dictionary in solved.walls:
		list.append_array([w.axis, w.at, w.t0, w.t1, ids.find(w.ra), ids.find(w.rb), w.gaps.size()])
		for g: Dictionary in w.gaps:
			list.append_array([KINDS.find(g.kind), g.t, g.w])
	tools.put(out, list)
	list = PackedFloat32Array()
	for r: int in ids:
		var f: Dictionary = solved.fins[r]
		list.append_array(_color(f.wall) + _color(f.low if f.low_h > 0.0 else Color.BLACK) + _color(f.floor) + _color(f.ceiling) + [f.low_h, f.skirt])
	tools.put(out, list)
	list = PackedFloat32Array()
	for n in solved.walls.size():
		for e: Array in solved.walls[n].get("faces", []):
			list.append_array([n, e[0], e[1], e[2]])
	tools.put(out, list)
	# How much there is of floors, ceilings and outside walls, and where its middle is.
	var sum := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if solved.has("sums"):
		var g: InteriorBuilder.Geo = solved.sums[0]
		for q in range(solved.sums[1], solved.sums[2], 3):
			var a := g.v[g.idx[q]]
			var b := g.v[g.idx[q + 1]]
			var c := g.v[g.idx[q + 2]]
			var n := g.n[g.idx[q]]
			var area := (b - a).cross(c - a).length() * 0.5
			var at := 0 if n.y > 0.5 else (2 if n.y < -0.5 else 4)
			sum[at] += area
			sum[at + 1] += area * (a.x + b.x + c.x + a.z + b.z + c.z) / 3000.0
			sum[6] += area * (a.y + b.y + c.y) / 3000.0
	tools.put(out, PackedFloat32Array(sum))


func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
	var log := []
	var builder := _builders(log)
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
		var took := Time.get_ticks_msec()
		for bi in buildings.size():
			var p: Dictionary = plans[bi]
			if p.is_empty() or p.kind in ["mechanic", "allmart", "mcfatface"] or p.units.any(func(u): return u.kind in ["mechanic", "allmart", "mcfatface"]):
				continue
			log.clear()
			p.erase("roof")
			if p.has("cellar"):
				p.cellar.erase("drain")
			var r: Dictionary = builder.build(buildings[bi], t, p)
			if r.is_empty():
				continue
			many += 1
			var head := PackedFloat32Array([bi, r.floors, r.closed, log.size(), 1.0 if r.has("cellar") else 0.0, p.cellar.depth if p.has("cellar") else 0.0])
			var s: Dictionary = r.get("stair", {})
			head.append_array([s.start.x, s.start.y, s.dir.x, s.dir.y, s.length] if not s.is_empty() else [0, 0, 0, 0, 0])
			for w: Dictionary in r.windows:
				head.append_array([w.q, w.x, w.y, w.unit])
			tools.put(out, head)
			for e: Array in log:
				_storey(out, tools, e[0], e[1])
			var lamps := PackedFloat32Array()
			if r.has("cellar"):
				var l: Dictionary = r.cellar.light
				for n in int(l.cl_lamps):
					lamps.append_array([l.cl_lamp[n].x, l.cl_lamp[n].y, l.cl_lamp[n].z, l.cl_lamp[n].w, l.cl_power[n]])
			tools.put(out, lamps)
		print("%d_%d: %d buildings, %d ms" % [k.x, k.y, many, Time.get_ticks_msec() - took])
		tools.save(out, "rooms_%d_%d.bytes" % [k.x, k.y])
	cat.free()
	print("GOLDEN rooms ok")
	quit()
