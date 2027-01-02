extends SceneTree
## What stands on and in every ordinary design of furniture after others have been there: the rows of goods of each container and the
## loose things, three times each (spared, picked through, looted) and once untouched, for LootTests.cs. The pieces are those of pieces.gd.

func _init() -> void:
	var kinds: Array = (load(get_script().resource_path.get_base_dir().path_join("pieces.gd")) as GDScript).get_script_constant_map().KINDS
	var out := PackedStringArray()
	var r := RandomNumberGenerator.new()
	for d: Dictionary in FurnitureCatalog.all():
		if not d.k in kinds or String(d.id).begins_with("c_") or String(d.id).begins_with("bq_") or String(d.id).begins_with("ts_") or String(d.id).begins_with("s_"):
			continue
		for q in 4:
			r.seed = hash([d.id, q])
			var style: String = FurnitureStyles.pick(r, FurnitureStyles.HOUSEHOLDS if q < 2 and not String(d.id).begins_with("o_") else FurnitureStyles.OFFICES)
			var size := FurnitureCatalog.size(r, d)
			var l := FurnitureCatalog.look(r, d, style)
			if String(d.k).begins_with("ho_"):
				l["site"] = {"n": "Pine Lodge 7"}
				l["theme"] = q
			var m := StorageMaker.new()
			if q < 3:
				m.sack = Ransack.with(q + 1)
			m.make(d, size, l, Transform3D(Basis(Vector3.UP, 0.7 * q), Vector3(10 + q, 2, 5)), 1000 + q)
			var boxes := PackedStringArray()
			for c: Dictionary in m.containers:
				var rows := PackedStringArray()
				for g: Dictionary in c.get("goods", []):
					if not g.get("also", false):
						rows.append("%s*%d" % [g.k, g.n])
				boxes.append(",".join(rows))
			var loose := PackedStringArray()
			for t: Dictionary in m.things:
				loose.append("%s#%d" % [t.id, t.n])
			out.append("%s|%d|%s|%s" % [d.id, q, ";".join(boxes), ",".join(loose)])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0] + "/stock.bytes", FileAccess.WRITE)
	f.store_buffer("\n".join(out).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print(out.size(), " pieces, ", out[40], " ", out[41])
	quit()
