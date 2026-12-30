extends SceneTree
## The models that the Godot game makes from code once and always the same way, with all their corners, for KitModels.cs: what stands in
## yards (YardKit), garden plants and hedges (PlantKit). Only needed again when one of them has changed. See golden.ps1.
## For each: [number, is it a plant, corners, corners of triangles], the corners, the triangles.

const PER := 17                    ## place, normal, colour, UV, UV2, and for hedges how far off its stretched place a corner is, and if it is an end


func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var to := OS.get_cmdline_user_args()[0].path_join("../../Michigan/Models").simplify_path()
	DirAccess.make_dir_recursive_absolute(to)
	var out := PackedByteArray()
	var all := YardKit.meshes().slice(0, YardKit.KINDS)
	all.append(PlantKit.hedge_panel())
	var plants := [YardKit.BUSH, YardKit.BOX, YardKit.CONE, YardKit.HOSTA, YardKit.FLOWERS, YardKit.TALL_GRASS, YardKit.WEED, YardKit.DANDELION, YardKit.KINDS]
	var corners := 0
	for kind in all.size():
		var a: Array = (all[kind] as ArrayMesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var list := PackedFloat32Array()
		var uv2: Variant = a[Mesh.ARRAY_TEX_UV2]
		var off: Variant = a[Mesh.ARRAY_CUSTOM0]
		for q in v.size():
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][q]
			var c: Color = a[Mesh.ARRAY_COLOR][q]
			var uv: Vector2 = a[Mesh.ARRAY_TEX_UV][q]
			list.append_array([v[q].x, v[q].y, v[q].z, n.x, n.y, n.z, c.r, c.g, c.b, c.a, uv.x, uv.y])
			list.append_array([uv2[q].x, uv2[q].y] if uv2 != null else [0.0, 0.0])
			var per: int = off.size() / v.size() if off != null else 0
			list.append_array([off[q * per], off[q * per + 1], off[q * per + 2]] if per > 0 else [0.0, 0.0, 0.0])
		var idx := PackedFloat32Array(range(v.size()))
		if a[Mesh.ARRAY_INDEX] != null and a[Mesh.ARRAY_INDEX].size() > 0:
			idx = PackedFloat32Array(Array(a[Mesh.ARRAY_INDEX]))
		tools.put(out, PackedFloat32Array([kind, 1.0 if kind in plants else 0.0, v.size(), idx.size()]))
		tools.put(out, list)
		tools.put(out, idx)
		corners += v.size()
	tools.save(out, "../../Michigan/Models/yard.bytes")
	print("GOLDEN models ok: %d models, %d corners" % [all.size(), corners])
	quit()
