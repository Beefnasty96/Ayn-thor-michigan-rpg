extends SceneTree
## Some tiles with their bridges and curbs, and what one stands on at 5000 places of each, for the tests of BridgeEnds.cs,
## StreetEdges.cs, StreetParking.cs and RideSurface.cs. See golden.ps1.
## Only what the Unity version has too: no Boardwalks, no big buildings that level their ground, no aprons of driveways.
## A file is compressed (gzip) and holds lists of floats, each with its length (int32) before it.

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467)]
const NOTHING := -1000.0

var out := PackedByteArray()


func _put(list: PackedFloat32Array) -> void:
	var head := PackedInt32Array([list.size()])
	out.append_array(head.to_byte_array())
	out.append_array(list.to_byte_array())


## For each mesh of a list: corners, triangles * 3, and the averages of what the corners carry. All 0 where there is none.
func _sums(meshes: Array) -> PackedFloat32Array:
	var list := PackedFloat32Array()
	for m: ArrayMesh in meshes:
		if m == null:
			for e in 15:
				list.append(0.0)
			continue
		var a := m.surface_get_arrays(0)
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


## BridgeEnds.prepare() without Boardwalks.
func _bridges(t: Dictionary) -> void:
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


func _init() -> void:
	# (Not in the tree: it would look for downloads.)
	var cat := MapCatalog.new()
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")).tiles:
		cat._builtin[Vector2i(int(p[0]), int(p[1]))] = true
	for k: Vector2i in TILES:
		out = PackedByteArray()
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		t["around"] = cat.around(k)
		_bridges(t)
		var edges := StreetEdges.plan(t, InteriorBuilder.building_grid(t.vec.get("buildings", [])))
		var ride := RideSurface.build(t, edges)
		_put(t.h)
		_put(ride.seg)
		_put(edges.seg)
		var some := PackedFloat32Array([edges.lines.size(), edges.blocks.size(), edges.runs.size(), edges.patches.size(), edges.islands.size(), edges.medians.size(),
			edges.squares.size(), edges.bays.size(), edges.parking.size()])
		_put(some)
		var spots := PackedFloat32Array()
		for s: Dictionary in edges.parking:
			spots.append_array([s.at.x, s.at.y, s.yaw, s.long, s.wide])
		_put(spots)
		var rings := PackedFloat32Array()
		for s: Dictionary in edges.squares:
			rings.append_array([absf(InteriorBuilder._signed_area(s.ring)), s.lift, s.skirt.size()])
		_put(rings)
		# A third anywhere, a third at the curbs, a third at roads and bridges.
		var r := RandomNumberGenerator.new()
		r.seed = k.x * 1000 + k.y
		var places := PackedFloat32Array()
		for i in 5000:
			var p := Vector2(r.randf_range(1.0, 999.0), r.randf_range(1.0, 999.0))
			var from: Array = [[], [edges.seg, StreetEdges.STRIDE, 6.0], [ride.seg, RideSurface.STRIDE, 9.0]][i % 3]
			if not from.is_empty() and not from[0].is_empty():
				var o: int = r.randi_range(0, from[0].size() / from[1] - 1) * int(from[1])
				var a := Vector2(from[0][o], from[0][o + 1])
				var b := Vector2(from[0][o + 2], from[0][o + 3])
				p = a.lerp(b, r.randf()) + (b - a).normalized().orthogonal() * r.randf_range(-from[2], from[2])
				p = p.clamp(Vector2(1, 1), Vector2(999, 999))
			var from_z := 10000.0 if r.randf() < 0.5 else MapTileBuilder.raw_height_at(t, p.x, p.y) + 0.5
			var s := RideSurface.sample_script(t, ride, p.x, p.y, from_z)
			var w := RideSurface.water_at(ride, p.x, p.y)
			places.append_array([p.x, p.y, from_z, s[0], s[1].x, s[1].z, 1.0 if s[2] else 0.0])
			places.append_array(w if not w.is_empty() else PackedFloat32Array([NOTHING, 0.0, 0.0, 0.0]))
		_put(places)
		var outlines := PackedFloat32Array()
		for s: Dictionary in edges.squares:
			outlines.append(s.ring.size())
			for p: Vector2 in s.ring:
				outlines.append_array([p.x, p.y])
		_put(outlines)
		# What is drawn of it. (After the places, as paint() changes the land cover.)
		var normals := PackedVector3Array()
		MapTileBuilder._terrain_mesh(t, 1, normals)
		var ground := GroundDrape.new(t, normals)
		var roads := MapTileBuilder._road_mesh(t.vec.get("roads", []), ground, edges)
		var drawn := StreetEdges.draw(edges, ground)
		var near := BridgeBuilder.build(t, true)
		_put(_sums(roads))
		_put(_sums(drawn.curbs))
		_put(_sums(drawn.walks))
		_put(_sums(drawn.verges))
		_put(_sums([near.get("mesh")]))
		var wet: Array = t.vec.get("water", [])
		_put(_sums([MapTileBuilder._water_mesh(t, wet, t.vec.get("roads", []), MapTileBuilder.LOD_NEAR, normals)]))
		_put(_sums([MapTileBuilder._water_mesh(t, wet, t.vec.get("roads", []), MapTileBuilder.LOD_NEAR + 1, normals)]))
		_put(_sums([BridgeBuilder.build(t, false).get("mesh")]))
		var solid := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		if near.has("shape"):
			var sum := [0.0, 0.0, 0.0]
			var faces: PackedVector3Array = near.shape.get_faces()
			for p in faces:
				for e in 3:
					sum[e] += p[e]
			solid = PackedFloat32Array([faces.size(), sum[0] / faces.size(), sum[1] / faces.size(), sum[2] / faces.size()])
		_put(solid)
		var none := PackedByteArray()
		none.resize(int(t.m) * int(t.m))
		none.fill(GroundLayers.ASPHALT)
		t["layers"] = none
		StreetEdges.paint(edges, t)
		var cells := PackedFloat32Array()
		for q in none.size():
			if t.layers[q] != GroundLayers.ASPHALT:
				cells.append_array([q, t.layers[q]])
		_put(cells)
		var file := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("ride_%d_%d.bytes" % [k.x, k.y]), FileAccess.WRITE)
		file.store_buffer(out.compress(FileAccess.COMPRESSION_GZIP))
		file.close()
		print("%d_%d: %s" % [k.x, k.y, some])
	cat.free()
	print("GOLDEN ride ok")
	quit()
