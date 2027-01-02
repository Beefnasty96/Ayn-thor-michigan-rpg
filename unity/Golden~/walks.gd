extends SceneTree
## Wooden walkways of some tiles and their meshes, for WalkTests.cs. See golden.ps1. -- folder "all": only says how many each tile has.

const TILES := [Vector2i(529, 467), Vector2i(529, 468), Vector2i(530, 467), Vector2i(527, 466), Vector2i(528, 470), Vector2i(530, 465)]

var tools: GDScript


func _faces(out: PackedByteArray, faces: PackedVector3Array) -> void:
	var all := PackedFloat32Array()
	for p in faces:
		all.append_array([p.x, p.y, p.z])
	tools.put(out, all)


func _init() -> void:
	tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
	BoardwalkKit.prepare()
	var all := OS.get_cmdline_user_args().has("all")
	for k: Vector2i in cat._builtin.keys() if all else TILES:
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		t["around"] = cat.around(k)
		tools.bridges(t)
		if not t.has("walks"):
			print("%d_%d: none" % [k.x, k.y])
			continue
		var walks: Dictionary = t.walks
		print("%d_%d: %d lines, %d of them stairs, %d made to get down, %d bays" % [k.x, k.y, walks.lines.size(), walks.lines.filter(func(l): return l.stairs).size(),
			walks.lines.filter(func(l): return l.has("down")).size(), walks.bays.size()])
		if all:
			continue
		var out := PackedByteArray()
		tools.put(out, t.h)
		var list := PackedFloat32Array()
		for l: Dictionary in walks.lines:
			list.append_array([l.half, 1.0 if l.own else 0.0, 1.0 if l.stairs else 0.0, 1.0 if l.stone else 0.0, 1.0 if l.ends[0] else 0.0, 1.0 if l.ends[1] else 0.0, l.joints.size(), l.pts.size()])
			for q in l.pts.size():
				list.append_array([l.pts[q].x, l.pts[q].y, l.z[q]])
		tools.put(out, list)
		list = PackedFloat32Array()
		for b: Dictionary in walks.bays:
			list.append_array([b.p.x, b.p.y, b.way.x, b.way.y, b.out.x, b.out.y, b.z, b.size.x, b.size.y, b.slope])
		tools.put(out, list)
		list = PackedFloat32Array()
		for rd: Dictionary in t.vec.roads:
			var p: Array = rd.p
			list.append_array([rd.w, 1.0 if rd.has("br") else 0.0, 1.0 if rd.has("bw") else 0.0, p.size() / 3])
			for e in p:
				list.append(e)
		tools.put(out, list)
		for near: bool in [true, false]:
			var made := BoardwalkKit.build(t, near)
			tools.put(out, tools.sums(made.decks))
			tools.put(out, tools.sums(made.rails))
			if near:
				_faces(out, made.walk)
				_faces(out, made.open.get_faces() if made.open != null else PackedVector3Array())
		tools.put(out, tools.sums([BridgeBuilder.build(t, true).get("mesh")]))
		tools.save(out, "walks_%d_%d.bytes" % [k.x, k.y])
	cat.free()
	print("GOLDEN walks ok")
	quit()
