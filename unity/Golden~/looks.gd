extends SceneTree
## The model of everything that can be carried (but guns and the tools in the hands), as ItemMaker draws it, for Resources/looks.bytes:
## up to eight of each kind, those that are the same only once. Standing on (0, 0, 0), front along z, as ItemLooks has them.
## File (little endian), packed: "LOOK", models; for each: name, corners, indices, low xyz, high xyz (float), then per corner x y z
## (uint16 between low and high), normal xyz (int8), colour rgba (uint8, as drawn), uv (float); then the indices (uint16).
## After them the kinds: name, 8 numbers of models.

func _init() -> void:
	var ids := {}
	for row: String in ItemKinds.GOODS:
		for e in (ItemKinds.GOODS[row] as Array).slice(1):
			ids[e[0]] = true
	for t: Dictionary in [Items.ALL, ItemKinds.ALL, Gear.ALL, Medicine.ALL, Foods.FOOD, Foods.MORE, Books.KINDS, Tackle.ALL, CarTools.ALL, Lighters.ALL]:
		for id: String in t:
			ids[id] = true
	var b := StreamPeerBuffer.new()
	b.big_endian = false
	var kinds := {}
	var seen := {}
	var many := 0
	var body := StreamPeerBuffer.new()
	var left_out := []
	for id: String in ids:
		if not Items.known(id) or Guns.known(id) and not Guns.is_ammo(id) or id in ["fire_axe", "shovel", "pry_bar", "pickaxe"]:
			left_out.append(id)
			continue
		var mine := []
		for v in 8:
			var look := ItemLooks.of(Items.make(id, {"v": v}))
			var m: FurnitureKit.Buf = look.buf
			if m == null or m.v.is_empty() or m.v.size() > 65535:
				left_out.append(id)
				break
			var h := var_to_bytes([m.v, m.n, m.c, m.uv, m.idx]).hex_encode().sha1_text()
			if not seen.has(h):
				seen[h] = many
				many += 1
				var lo := (look.box as AABB).position
				var hi := (look.box as AABB).end
				body.put_utf8_string(id)
				body.put_32(m.v.size())
				body.put_32(m.idx.size())
				for x in [lo.x, lo.y, lo.z, hi.x, hi.y, hi.z]:
					body.put_float(x)
				for q in m.v.size():
					for a in 3:
						body.put_u16(roundi(clampf((m.v[q][a] - lo[a]) / maxf(hi[a] - lo[a], 0.000001), 0.0, 1.0) * 65535.0))
					for a in 3:
						body.put_8(roundi(clampf(m.n[q][a], -1.0, 1.0) * 127.0))
					for a in 4:
						body.put_u8(roundi(clampf(m.c[q][a], 0.0, 1.0) * 255.0))
					body.put_float(m.uv[q].x)
					body.put_float(m.uv[q].y)
				for i in m.idx:
					body.put_u16(i)
			mine.append(seen[h])
		if mine.size() == 8:
			kinds[id] = mine
	b.put_data("LOOK".to_ascii_buffer())
	b.put_32(many)
	b.put_data(body.data_array)
	b.put_32(kinds.size())
	for id: String in kinds:
		b.put_utf8_string(id)
		for n: int in kinds[id]:
			b.put_32(n)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0] + "/looks.bytes", FileAccess.WRITE)
	f.store_buffer(b.data_array.compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print("looks: ", many, " models of ", kinds.size(), " kinds, ", b.data_array.size(), " bytes; left out ", left_out.size(), ": ", left_out.slice(0, 150))
	quit()
