extends SceneTree
## Where Woods plants which tree, and what the models of the trees are like, for the tests of the C# versions (TreeTests.cs). See golden.ps1.
## Tree houses, camps and bunkers are left out, as the Unity version has none yet: where they stand, trees make room for them.

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467)]
## The same ground put elsewhere: in the south, in the eastern and in the western Upper Peninsula.
const ELSEWHERE := [Vector2i(640, 200), Vector2i(690, 640), Vector2i(330, 650)]


func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
	var assets := WorldAssets.new()
	_models(tools)
	# The four tiles above, and those with the most woods, the most orchards and the most wet land.
	var most := {GroundPaint.TREE: [0, Vector2i.ZERO], GroundPaint.ORCHARD: [0, Vector2i.ZERO], GroundPaint.WETLAND: [0, Vector2i.ZERO]}
	for k: Vector2i in cat._builtin:
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		if t.is_empty():
			continue
		for g: int in most:
			var n: int = t.lc.count(g)
			if n > most[g][0]:
				most[g] = [n, k]
	print("most: ", most)
	var tiles := TILES.duplicate()
	for g: int in most:
		if most[g][0] > 0 and not tiles.has(most[g][1]):
			tiles.append(most[g][1])
	var out := PackedByteArray()
	for k: Vector2i in tiles:
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		t["around"] = cat.around(k)
		var made := MapTileBuilder.build(t, MapTileBuilder.LOD_NEAR, assets.shared)
		for what: String in ["camps", "tree_houses", "bunkers"]:
			t.erase(what)
		var ways := []
		for plan: Dictionary in made.doors:
			for d: Dictionary in InteriorBuilder.all_doors(plan):
				var wide := InteriorBuilder.door_w(d) * 0.5
				ways.append([d.c - d["in"] * (wide + 0.5), wide + 0.9])
				ways.append([d.c - d["in"] * (wide + 2.0), wide + 0.7])
		_tile(tools, out, t, made.occ, ways)
		if k == TILES[0]:
			for e: Vector2i in ELSEWHERE:
				t.i = e.x
				t.j = e.y
				_tile(tools, out, t, made.occ, ways)
	tools.save(out, "trees.bytes")
	cat.free()
	print("GOLDEN trees ok")
	quit()


func _tile(tools: GDScript, out: PackedByteArray, t: Dictionary, occ: Dictionary, ways: Array) -> void:
	tools.put(out, PackedFloat32Array([t.i, t.j, t.rows.x, t.rows.y, t.rows.z, t.rows.w] if t.rows is Vector4 else [t.i, t.j, t.rows.r, t.rows.g, t.rows.b, t.rows.a]))
	tools.put(out, t.h)
	tools.put(out, PackedFloat32Array(Array(t.lc)))
	tools.put(out, PackedFloat32Array(Array(t.crops)))
	var rings := PackedFloat32Array()
	for q in occ.rings.size():
		var ring: PackedVector2Array = occ.rings[q]
		if ring.size() >= 3 and not occ.buildings[q].has("sky"):
			rings.append(ring.size())
			for p in ring:
				rings.append_array([p.x, p.y])
	tools.put(out, rings)
	var cells := PackedFloat32Array()
	for c: Vector2i in t.get("fence_cells", {}):
		cells.append_array([c.x, c.y])
	tools.put(out, cells)
	for keep: Dictionary in [t.get("yard_keep", {}), t.get("walks", {}).get("keep", {}), t.get("wilds", {}).get("keep", {})]:
		tools.put(out, keep.get("items", PackedFloat32Array()))
	var planted := PackedFloat32Array()
	for a: Array in t.get("planted", []):
		planted.append_array([TreeModels.by_key[a[0]], a[1].x, a[1].y, a[2], a[3], a[4]])
	tools.put(out, planted)
	var list := PackedFloat32Array()
	for w: Array in ways:
		list.append_array([w[0].x, w[0].y, w[1]])
	tools.put(out, list)
	var trunks := {}
	var woods := Woods.plant(t, trunks, occ, Woods.ways(ways))
	var trees := PackedFloat32Array()
	for n in woods.at.size():
		trees.append_array([woods.at[n].x, woods.at[n].y, woods.at[n].z, woods.model[n], woods.size[n], woods.own[n], 1.0 if woods.by_wall.has(n) else 0.0])
	tools.put(out, trees)
	var pictures := PackedFloat32Array()
	for q in Woods.CHUNKS * Woods.CHUNKS:
		pass
	for mm: MultiMesh in woods.far:
		pictures.append_array(mm.buffer)
	tools.put(out, pictures)
	var solid := 0
	for c: Vector2i in trunks:
		solid += trunks[c].size()
	print("%d_%d: %d trees, %d of them trunks, %d planted by people, %d fence cells" % [t.i, t.j, woods.at.size(), solid, planted.size() / 6, cells.size() / 2])


## Every model's numbers, and the corners of every 23rd one.
func _models(tools: GDScript) -> void:
	TreeModels.load_all()
	var out := PackedByteArray()
	var all := PackedFloat32Array()
	for k in TreeModels.count:
		all.append_array([TreeModels.of[k], TreeModels.stands[k], TreeModels.height[k], TreeModels.half[k], TreeModels.low[k], TreeModels.top[k], TreeModels.strips[k].x, TreeModels.strips[k].y, 1.0 if TreeModels.is_tree(k) else 0.0])
	tools.put(out, all)
	for k in range(0, TreeModels.count, 23):
		var mesh := TreeModels._build(k)
		tools.put(out, PackedFloat32Array([k, mesh.get_surface_count()]))
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			var list := PackedFloat32Array()
			for q in a[Mesh.ARRAY_VERTEX].size():
				var v: Vector3 = a[Mesh.ARRAY_VERTEX][q]
				var n: Vector3 = a[Mesh.ARRAY_NORMAL][q]
				var c: Color = a[Mesh.ARRAY_COLOR][q]
				list.append_array([v.x, v.y, v.z, n.x, n.y, n.z, a[Mesh.ARRAY_TEX_UV][q].x, a[Mesh.ARRAY_TEX_UV][q].y, a[Mesh.ARRAY_TEX_UV2][q].x, c.r, c.g, c.b])
			tools.put(out, list)
			tools.put(out, PackedFloat32Array(Array(a[Mesh.ARRAY_INDEX])))
		var wood := TreeModels.wood(k)
		var trunk := PackedFloat32Array()
		for piece: PackedVector3Array in wood[0]:
			for p in piece:
				trunk.append_array([p.x, p.y, p.z])
		tools.put(out, trunk)
		var limbs := PackedFloat32Array()
		for p: Vector3 in wood[1]:
			limbs.append_array([p.x, p.y, p.z])
		tools.put(out, limbs)
	tools.save(out, "tree_models.bytes")
	print("%d models" % TreeModels.count)
