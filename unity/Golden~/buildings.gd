extends SceneTree
## The buildings of some tiles, from near and from afar, for the tests of the C# versions (BuildingTests.cs). See golden.ps1.
## Only what the Unity version has too: nothing is made of the map's buildings for chains, malls, hospitals, stadiums, trailer parks and
## so on (their prepare(), level() and uncover()), so all of them are ordinary ones here. A self storage place is a warehouse.

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467)]


func _color(c: Variant) -> Array:
	if c == null:
		return [-1.0, 0.0, 0.0, 0.0]
	return [roundi(c.a * 255.0), c.r, c.g, c.b]


## One row for each building.
func _rows(plans: Array, looks: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for bi in looks.size():
		var row := []
		var f: Dictionary = looks[bi]
		var p: Dictionary = plans[bi]
		if f.is_empty():
			row.resize(44)
			row.fill(0.0)
			out.append_array(row)
			continue
		row = [1.0, f.id, BuildingKinds.RANK.find(f.kind), f.floor, f.floors, f.storey, int(f.rnd) % 65536, int(f.rnd) / 65536, 1.0 if f.masonry else 0.0, f.top]
		row.append_array(_color(f.finish.wall))
		row.append_array(_color(f.finish.roof))
		row.append_array(_color(f.finish.gable))
		row.append_array(_color(f.finish.base if f.finish.base_h != 0.0 else null))
		row.append(f.finish.base_h)
		var sum := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		for q in f.walls.size():
			var w: Dictionary = f.walls[q]
			sum[0] += w.n
			sum[1] += w.bw * (q + 1)
			sum[2] += int(w.g) * (q + 1)
			sum[3] += int(w.u) * (q + 1)
			sum[4] += w.from
			sum[5] += w.seg
		row.append_array(sum)
		if p.is_empty():
			row.append_array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		else:
			row.append_array([1.0, p.extra.size(), p.units.size(), p.get("terraces", []).size(), p.q, p.s, p.c.x, p.c.y, p.ground, p.get("aside", -1), BuildingKinds.RANK.find(p.kind)])
		out.append_array(row)
	return out


## For each mesh: corners, triangles * 3, the averages of what the corners carry, how the triangles lie, and its bounds.
func _sums(meshes: Array) -> PackedFloat32Array:
	var list := PackedFloat32Array()
	for m: ArrayMesh in meshes:
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var more: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var s := []
		s.resize(20)
		s.fill(0.0)
		var lo := v[0]
		var up := v[0]
		for q in v.size():
			lo = lo.min(v[q])
			up = up.max(v[q])
			var all := [v[q].x, v[q].y, v[q].z, n[q].x, n[q].y, n[q].z, c[q].r, c[q].g, c[q].b, c[q].a, uv[q].x, uv[q].y, uv2[q].x, uv2[q].y,
				more[q * 4], more[q * 4 + 1] / 65536.0, more[q * 4 + 2] / 65536.0, more[q * 4 + 3] / 65536.0]
			for e in 18:
				s[e] += all[e]
		for q in range(0, idx.size(), 3):
			var x := (v[idx[q + 2]] - v[idx[q]]).cross(v[idx[q + 1]] - v[idx[q]])
			s[18] += x.y
			s[19] += x.x
		list.append_array([v.size(), idx.size()])
		for e in 18:
			list.append(s[e] / v.size())
		list.append_array([s[18] / idx.size(), s[19] / idx.size(), lo.x, lo.y, lo.z, up.x, up.y, up.z])
	return list


func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
	for k: Vector2i in TILES:
		var out := PackedByteArray()
		for lod in [MapTileBuilder.LOD_NEAR, MapTileBuilder.LOD_FAR]:
			var near: bool = lod == MapTileBuilder.LOD_NEAR
			var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, near)
			if near:
				t["around"] = cat.around(k)
			tools.bridges(t)
			var buildings: Array = t.vec.get("buildings", [])
			for b: Dictionary in buildings:
				if b.c == "storage":
					b.c = "warehouse"
			# As in MapTileBuilder.build().
			var grid := InteriorBuilder.road_grid(t.vec.get("roads", []))
			var listings := MapTileBuilder._listings_by_building(buildings, t.vec.get("places", []))
			var occ := InteriorBuilder.building_grid(buildings)
			var plans := []
			for bi in buildings.size():
				plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
			var looks := []
			for bi in buildings.size():
				looks.append(Facade.plan(buildings[bi], t, plans[bi], bi, occ))
			if not near:
				for plan: Dictionary in plans:
					plan.erase("terraces")
					plan.erase("inside")
			tools.put(out, _rows(plans, looks))
			var bld := MapTileBuilder._building_mesh(t, buildings, plans, looks, near, occ)
			tools.put(out, _sums(bld[0]))
			var solid := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
			if bld[1] != null:
				# (cut_up() cuts large faces: their area and middle stay the same.)
				var faces: PackedVector3Array = bld[1].get_faces()
				var area := 0.0
				var sum := [0.0, 0.0, 0.0]
				for q in range(0, faces.size(), 3):
					var a := (faces[q + 1] - faces[q]).cross(faces[q + 2] - faces[q]).length() * 0.5
					area += a
					var mid := (faces[q] + faces[q + 1] + faces[q + 2]) / 3.0
					sum[0] += mid.x * a
					sum[1] += mid.y * a
					sum[2] += mid.z * a
				solid = PackedFloat32Array([area, sum[0] / area, sum[1] / area, sum[2] / area])
			tools.put(out, solid)
			var leaves := PackedFloat32Array()
			for p: Dictionary in plans:
				for d: Dictionary in InteriorBuilder.leaves(p):
					var x := InteriorBuilder.door_xform(d, 0.0)
					var paint := InteriorBuilder.leaf_look(d, p)
					leaves.append_array([x.origin.x, x.origin.y, x.origin.z, x.basis.x.x, x.basis.x.z, x.basis.y.y, paint.r, paint.g, paint.b, paint.a])
			tools.put(out, leaves)
			print("%d_%d %s: %d buildings, %d doors, %d meshes" % [k.x, k.y, "near" if near else "far", buildings.size(), leaves.size() / 10, bld[0].size()])
		tools.save(out, "buildings_%d_%d.bytes" % [k.x, k.y])
	# And the numbers that all of it hangs on.
	var hashes := {"text": [], "real": [], "three": [], "list": [], "str": []}
	for s: String in ["", "a", "123.45-0.02house", "Müller"]:
		hashes.text.append([s, hash(s)])
	for v: Vector2 in [Vector2(1.5, -2.25), Vector2(0.0, 1000.01), Vector2(-0.0, 3.14159)]:
		hashes.real.append([v.x, v.y, hash(v)])
	for v: Vector3i in [Vector3i(1, -2, 53), Vector3i(2648123, 2341999, 0)]:
		hashes.three.append([v.x, v.y, v.z, hash(v)])
	for v: Array in [[7, 3, 4, 5], [-12345, 16, 14, 99999]]:
		hashes.list.append(v + [hash([v[0], Vector2i(v[1], v[2]), v[3]])])
	for v: float in [123.45, 12.0, -0.02, 1003.1, 0.0, -7.0, 999.99]:
		hashes.str.append([v, str(v)])
	var file := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("hashes.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(hashes, "", false, true))
	file.close()
	cat.free()
	print("GOLDEN buildings ok")
	quit()
