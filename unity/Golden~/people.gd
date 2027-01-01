extends SceneTree
## Everybody in some tiles, where they stand or which building they are in, for PeopleTests.cs. See golden.ps1.
## Only with the buildings that the Unity version has too (see buildings.gd).

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467)]


func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
	var out := PackedByteArray()
	for k: Vector2i in TILES:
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
		var ride := RideSurface.build(t, StreetEdges.plan(t, occ))
		var all := PeopleData.plan(t, ride, occ, plans)
		var list := PackedFloat32Array([all.count])
		for id: int in all.at:
			list.append_array([id >> 16, id & 0xffff, all.at[id].x, all.at[id].y])
		tools.put(out, list)
		list = PackedFloat32Array()
		for bi: int in all["in"]:
			for id: int in all["in"][bi]:
				list.append_array([bi, id >> 16, id & 0xffff])
		tools.put(out, list)
		# ... and what sort they are, and how the ground sounds at 2000 places.
		list = PackedFloat32Array()
		for id: int in all.at:
			list.append(Character.ZOMBIES.find(Residents.kind_of(Vector3i(k.x, k.y, id))))
		tools.put(out, list)
		t["layers"] = GroundPaint.layers(t, 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		list = PackedFloat32Array()
		for q in 2000:
			var p := Vector2(rng.randf_range(1, 999), rng.randf_range(1, 999))
			list.append_array([p.x, p.y, Footing.LOUD[Footing.outdoors(t, ride, p, MapTileBuilder.height_at(t, p.x, p.y) + 0.5)]])
		tools.put(out, list)
		print("%d_%d: %d people, %d outside" % [k.x, k.y, all.count, all.at.size()])
	tools.save(out, "people.bytes")
	cat.free()
	print("GOLDEN people ok")
	quit()
