extends RefCounted
## What the tools here share. A golden file is compressed (gzip) and holds lists of floats, each with its length (int32) before it.


static func put(out: PackedByteArray, list: PackedFloat32Array) -> void:
	out.append_array(PackedInt32Array([list.size()]).to_byte_array())
	out.append_array(list.to_byte_array())


static func save(out: PackedByteArray, name: String) -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0].path_join(name), FileAccess.WRITE)
	file.store_buffer(out.compress(FileAccess.COMPRESSION_GZIP))
	file.close()


## The tiles that come with the game. (Not in the scene: it would look for downloads.)
static func catalog() -> MapCatalog:
	var cat := MapCatalog.new()
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")).tiles:
		cat._builtin[Vector2i(int(p[0]), int(p[1]))] = true
	return cat


## BridgeEnds.prepare() without Boardwalks.
static func bridges(t: Dictionary) -> void:
	var ways := BridgeEnds._ways(t)
	if ways.is_empty() or not ways.any(func(w): return w.br):
		return
	var at := {}
	for w in ways.size():
		var pts: PackedVector2Array = ways[w].pts
		for q in pts.size():
			var key := BridgeEnds._key(pts[q])
			if not at.has(key):
				at[key] = PackedInt32Array()
			at[key].append_array([w, q])
	BridgeEnds._join_walks(ways)
	var joints := BridgeEnds._joints(ways, at)
	var up := {}
	for j: Dictionary in joints:
		BridgeEnds._aim(j)
		if j.up > 0.0:
			var deck: Dictionary = j.deck
			var long: float = deck.s[deck.s.size() - 1] if deck.met else BridgeEnds.ALONG
			for q in deck.s.size():
				var key := BridgeEnds._key(deck.pts[q])
				up[key] = float(up.get(key, 0.0)) + float(j.up) * maxf(1.0 - deck.s[q] / maxf(long, 1.0), 0.0)
	for w: Dictionary in ways:
		if w.br and not up.is_empty():
			for q in w.pts.size():
				w.z[q] += float(up.get(BridgeEnds._key(w.pts[q]), 0.0))
	for j: Dictionary in joints:
		BridgeEnds._curve(j, up)
	BridgeEnds._shape(t, ways, joints)
	BridgeEnds._slabs(t, joints)
	BridgeEnds._write(t, ways, joints)


## For each mesh of a list: corners, triangles * 3, and the averages of what the corners carry. All 0 where there is none.
static func sums(meshes: Array) -> PackedFloat32Array:
	var list := PackedFloat32Array()
	for m: ArrayMesh in meshes:
		if m == null:
			for e in 15:
				list.append(0.0)
			continue
		var a := m.surface_get_arrays(0)
		if a[Mesh.ARRAY_INDEX] == null:
			a[Mesh.ARRAY_INDEX] = PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
		if a[Mesh.ARRAY_TEX_UV2] == null:
			var none := PackedVector2Array()
			none.resize(a[Mesh.ARRAY_VERTEX].size())
			a[Mesh.ARRAY_TEX_UV2] = none
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var s := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		for q in v.size():
			s[0] += v[q].x
			s[1] += v[q].y
			s[2] += v[q].z
			s[3] += uv[q].x
			s[4] += uv[q].y
			s[5] += uv2[q].x
			s[6] += uv2[q].y
			s[7] += c[q].r
			s[8] += c[q].g
			s[9] += c[q].b
			s[10] += c[q].a
		# Which corners are joined, and which way round.
		for q in range(0, idx.size(), 3):
			var e := (v[idx[q + 2]] - v[idx[q]]).cross(v[idx[q + 1]] - v[idx[q]])
			s[11] += e.y
			s[12] += e.x
		list.append_array([v.size(), idx.size()])
		for e in 11:
			list.append(s[e] / v.size())
		list.append(s[11] / idx.size())
		list.append(s[12] / idx.size())
	return list
