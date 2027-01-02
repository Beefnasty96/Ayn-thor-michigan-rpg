extends SceneTree
## Camping gear as it stands set up (Gear.SETS), named like its piece of furniture, and lamps and lighters that are lit, named "ID on": for Resources/gear.bytes, written as looks.bytes is
## (see looks.gd). Each stands on (0, 0, 0), its front along z. And gear.json: what the rules know of gear (Gear), and the designs. And golden data: gear_rules.bytes, how well one sleeps on what.
func _init() -> void:
	var to := String(OS.get_cmdline_user_args()[0])
	var b := StreamPeerBuffer.new()
	var body := StreamPeerBuffer.new()
	var kinds := {}
	var seen := {}
	var designs := {}
	Foods.clock = 100.0
	var todo := []
	for id: String in Gear.SETS:
		if id != Gear.FIRE:
			todo.append([Gear.design_of(id), id])
	for id: String in Gear.LIGHTS:
		todo.append([id + " on", id])
	for t: Array in todo:
		var mine := []
		for v in 8:
			var it := Items.make(t[1], {"v": v})
			if Lighters.has(t[1]):
				it["flame"] = 1.0
			if String(t[0]).ends_with(" on"):
				it["shines"] = 100.0
			else:
				it = Gear.set_up(it, "x")
				var d := FurnitureCatalog.design(it.made.d)
				designs[d.id] = {"n": d.n, "k": d.k, "pack": Gear.packs_into(d), "s": [it.made.s.x, it.made.s.y, it.made.s.z], "bump": d.get("bump", true), "round": d.get("round", false)}
			var look := ItemLooks.of(it)
			var m: FurnitureKit.Buf = look.buf
			var turn: Transform3D = look.turn
			var p := PackedVector3Array()
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for q in m.v.size():
				p.append(turn * m.v[q])
				lo = lo.min(p[q])
				hi = hi.max(p[q])
			var h := var_to_bytes([p, m.c, m.uv, m.idx]).hex_encode().sha1_text()
			if not seen.has(h):
				seen[h] = seen.size()
				body.put_utf8_string(t[0])
				body.put_32(p.size())
				body.put_32(m.idx.size())
				for x in [lo.x, lo.y, lo.z, hi.x, hi.y, hi.z]:
					body.put_float(x)
				for q in p.size():
					for a in 3:
						body.put_u16(roundi(clampf((p[q][a] - lo[a]) / maxf(hi[a] - lo[a], 0.000001), 0.0, 1.0) * 65535.0))
					var n := turn.basis * m.n[q]
					for a in 3:
						body.put_8(roundi(clampf(n[a], -1.0, 1.0) * 127.0))
					for a in 4:
						body.put_u8(roundi(clampf(m.c[q][a], 0.0, 1.0) * 255.0))
					body.put_float(m.uv[q].x)
					body.put_float(m.uv[q].y)
				for i in m.idx:
					body.put_u16(i)
			mine.append(seen[h])
		kinds[t[0]] = mine
	b.put_data("LOOK".to_ascii_buffer())
	b.put_32(seen.size())
	b.put_data(body.data_array)
	b.put_32(kinds.size())
	for id: String in kinds:
		b.put_utf8_string(id)
		for n: int in kinds[id]:
			b.put_32(n)
	FileAccess.open(to.path_join("gear.bytes"), FileAccess.WRITE).store_buffer(b.data_array.compress(FileAccess.COMPRESSION_GZIP))
	var lights := {}
	for id: String in Gear.LIGHTS:
		var l: Array = Gear.LIGHTS[id]
		lights[id] = [l[0], l[1], l[2].r, l[2].g, l[2].b, l[3], l[4]]
	FileAccess.open(to.path_join("gear.json"), FileAccess.WRITE).store_string(JSON.stringify({"sets": Gear.SETS, "sleep": Gear.SLEEP, "lights": lights, "walk_in": Gear.WALK_IN, "tents": Gear.TENTS, "designs": designs}))
	# What one lies on, what is near, how good it is.
	var lines := PackedStringArray()
	var ids := Gear.SLEEP.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for id: String in Gear.SETS:
		if id == Gear.FIRE or id in ["camp_chair", "camp_stool", "camp_table"]:
			continue
		for k in 12:
			var near := []
			var made := {}
			for n in rng.randi() % 4:
				near.append(ids[rng.randi() % ids.size()])
			for one: String in near + [id]:
				if Gear.SLEEP.has(one) and rng.randf() < 0.6:
					made[one] = {"id": one, "q": rng.randi() % 3, "cond": rng.randi_range(0, 100)}
			var say := PackedStringArray()
			for one: String in made:
				say.append("%s:%d:%d" % [one, made[one].q, made[one].cond])
			lines.append("%s|%s|%s|%.6f" % [id, ",".join(near), ",".join(say), Gear.comfort(FurnitureCatalog.design(Gear.design_of(id)), near, made)])
	FileAccess.open(to.path_join("gear_rules.bytes"), FileAccess.WRITE).store_string("\n".join(lines))
	print("GOLDEN gear ok: ", seen.size(), " models of ", kinds.size(), " kinds, ", b.data_array.size(), " bytes, ", lines.size(), " beds")
	quit()
