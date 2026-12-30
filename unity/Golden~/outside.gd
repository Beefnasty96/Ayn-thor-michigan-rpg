extends SceneTree
## Fences, decks, steps, gutters and power lines of some tiles, and the meshes of their parts, for OutsideTests.cs. See golden.ps1.
## Only what the Unity version has too (see buildings.gd): no malls, gas stations, farm yards, stadiums, lighthouses or trailers.

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467), Vector2i(532, 470)]

var tools: GDScript


func _ring(ring: PackedVector2Array) -> Array:
	var out := [ring.size()]
	for p in ring:
		out.append_array([p.x, p.y])
	return out


func _tint(c: Color) -> Array:
	return [c.r, c.g, c.b, c.a]


## How far away the numbers of a list of parts are from nothing: every one of them, sorted by kind and piece.
func _parts(out: PackedByteArray, list: Dictionary) -> void:
	var keys := list.keys()
	keys.sort_custom(func(a, b): return a.x < b.x or a.x == b.x and a.y < b.y)
	for key: Vector2i in keys:
		var l: Array = list[key]
		var all := PackedFloat32Array([key.x, key.y])
		for k in l[0].size():
			var x: Transform3D = l[0][k]
			var c: Color = l[1][k]
			var m: Color = l[2][k]
			all.append_array([x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z,
				x.origin.x, x.origin.y, x.origin.z, m.r, m.g, m.b, m.a, c.r, c.g, c.b, c.a])
		tools.put(out, all)
	tools.put(out, PackedFloat32Array([-1.0]))


func _faces(out: PackedByteArray, faces: PackedVector3Array) -> void:
	var all := PackedFloat32Array()
	for p in faces:
		all.append_array([p.x, p.y, p.z])
	tools.put(out, all)


## As FenceKit.build(), which gives the panels to the graphics chip, where they can't be read here.
func _panels(yards: Dictionary, t: Dictionary) -> Dictionary:
	var parts := {}
	for run: Dictionary in yards.runs:
		var kind: int = run.kind
		var pts: PackedVector2Array = run.pts
		var start := 0.0
		var thick: float = {FenceKit.HEDGE: 0.32, FenceKit.STONE: 0.2, FenceKit.RAMPART: 0.30}.get(kind, 0.0)
		for q in pts.size() - 1:
			var a := pts[q]
			var b := pts[q + 1]
			var long := a.distance_to(b)
			if long < 0.12:
				continue
			if thick > 0.0:
				var d := (b - a) / long * thick
				if q > 0:
					a -= d
				if q < pts.size() - 2:
					b += d
				long = a.distance_to(b)
			var n := maxi(1, roundi(long / FenceKit.LENGTH[kind]))
			var z0 := MapTileBuilder.height_at(t, a.x, a.y)
			for k in n:
				var p := a.lerp(b, float(k) / n)
				var p1 := a.lerp(b, float(k + 1) / n)
				var z1 := MapTileBuilder.height_at(t, p1.x, p1.y)
				FenceKit._put(parts, kind, p, p1, z0, z1, run.high, run.tint, start + long * k / n, k == n - 1 and (thick > 0.0 or q == pts.size() - 2))
				z0 = z1
			start += long
	for g: Dictionary in yards.gates:
		var key := Vector2i(int(FenceKit.GATE_OF[g.kind]) + 14, FenceKit._piece(g.a))
		if not parts.has(key):
			parts[key] = [[], [], []]
		parts[key][0].append(FenceKit.gate_place(g, 0.0))
		parts[key][1].append(g.tint)
		parts[key][2].append(Color(g.a.distance_to(g.b), g.high, 0.0, 0.0))
	return parts


func _mesh(out: PackedByteArray, mesh: Mesh) -> void:
	tools.put(out, PackedFloat32Array([mesh.get_surface_count()]))
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var all := PackedFloat32Array()
		for q in a[Mesh.ARRAY_VERTEX].size():
			var v: Vector3 = a[Mesh.ARRAY_VERTEX][q]
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][q]
			var uv: Vector2 = a[Mesh.ARRAY_TEX_UV][q]
			var off: Vector2 = a[Mesh.ARRAY_TEX_UV2][q]
			all.append_array([v.x, v.y, v.z, n.x, n.y, n.z, uv.x, uv.y, off.x, off.y])
		tools.put(out, all)
		tools.put(out, PackedFloat32Array(Array(a[Mesh.ARRAY_INDEX])))


func _init() -> void:
	tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var kit := PackedByteArray()
	var trim := TrimKit.meshes()
	for kind in trim.size():
		tools.put(kit, PackedFloat32Array([28 + kind]))
		_mesh(kit, trim[kind])
	for kind in 14:
		if kind == FenceKit.HEDGE:
			continue
		tools.put(kit, PackedFloat32Array([kind]))
		_mesh(kit, FenceKit.meshes()[kind])
		if FenceKit.GATE_OF[kind] == kind and FenceKit.gate_mesh(kind) != null:
			tools.put(kit, PackedFloat32Array([14 + kind]))
			_mesh(kit, FenceKit.gate_mesh(kind))
	tools.save(kit, "kit.bytes")
	var cat: MapCatalog = tools.catalog()
	for k: Vector2i in TILES:
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		t["around"] = cat.around(k)
		tools.bridges(t)
		t["layers"] = GroundPaint.layers(t, 1)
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
		var looks := []
		for bi in buildings.size():
			looks.append(Facade.plan(buildings[bi], t, plans[bi], bi, occ))
		var edges := StreetEdges.plan(t, occ)
		StreetEdges.paint(edges, t)
		var out := PackedByteArray()
		var decks := YardDecks.plan(t, plans)
		var stoops := FrontSteps.plan(t, plans, looks, occ)
		var list := PackedFloat32Array()
		for d: Dictionary in decks:
			list.append_array([d.bi, d.lo, d.up, d.deep, d.z, d.high, d.stair, d.low, d.steps, 1.0 if d.rail else 0.0])
			list.append_array(_ring(d.way))
		tools.put(out, list)
		list = PackedFloat32Array()
		for s: Dictionary in stoops:
			list.append_array(_ring(s.poly))
			list.append_array(_ring(s.way))
		tools.put(out, list)
		t["decks"] = (decks + stoops).map(func(d): return d.way)
		YardDecks.clear(t, decks + stoops)
		var yards := YardFences.plan(t, occ, plans, edges)
		list = PackedFloat32Array()
		for r: Dictionary in yards.runs:
			list.append_array([r.kind, r.high] + _tint(r.tint) + _ring(r.pts))
		tools.put(out, list)
		list = PackedFloat32Array()
		for g: Dictionary in yards.gates:
			list.append_array([g.kind, g.high] + _tint(g.tint) + [g.a.x, g.a.y, g.b.x, g.b.y, g.side])
		tools.put(out, list)
		tools.put(out, PackedFloat32Array(Array(t.layers)))
		tools.put(out, PackedFloat32Array(Array(t.lc)))
		var fences := FenceKit.build(yards.runs, yards.gates, t)
		_parts(out, _panels(yards, t))
		for part: String in ["solid", "boards", "open"]:
			_faces(out, fences[part].get_faces() if fences[part] != null else PackedVector3Array())
		var parts := TrimKit.Parts.new()
		Gutters.add(parts, t, plans, looks, occ, decks)
		YardDecks.add(parts, t, decks)
		FrontSteps.add(parts, stoops)
		var lines := PowerLines.plan(t, occ, edges)
		var wires := PowerLines.add(parts, lines, t, looks, plans, occ)
		var by_kind := {}
		for key: Vector2i in parts.list:
			by_kind[key + Vector2i(28, 0)] = parts.list[key]
		_parts(out, by_kind)
		_faces(out, parts.solid)
		_faces(out, parts.open)
		list = PackedFloat32Array()
		for p: Dictionary in lines.poles:
			list.append_array([p.at.x, p.at.y, p.z, 1.0 if p.arm else 0.0, 1.0 if p.can else 0.0])
		tools.put(out, list)
		list = PackedFloat32Array()
		for s: Array in lines.spans:
			list.append_array([s[0], s[1]])
		tools.put(out, list)
		tools.put(out, PackedFloat32Array([wires.size()]))
		for w: ArrayMesh in wires:
			var a := w.surface_get_arrays(0)
			list = PackedFloat32Array()
			for q in a[Mesh.ARRAY_VERTEX].size():
				var v: Vector3 = a[Mesh.ARRAY_VERTEX][q]
				var n: Vector3 = a[Mesh.ARRAY_NORMAL][q]
				var uv: Vector2 = a[Mesh.ARRAY_TEX_UV][q]
				list.append_array([v.x, v.y, v.z, n.x, n.y, n.z, uv.x, uv.y])
			tools.put(out, list)
		var cells: Dictionary = t.fence_cells
		list = PackedFloat32Array()
		for c: Vector2i in cells:
			list.append_array([c.x, c.y])
		tools.put(out, list)
		tools.save(out, "outside_%d_%d.bytes" % [k.x, k.y])
		print("%d_%d: %d decks, %d steps, %d runs, %d gates, %d poles" % [k.x, k.y, decks.size(), stoops.size(), yards.runs.size(), yards.gates.size(), lines.poles.size()])
	cat.free()
	print("GOLDEN outside ok")
	quit()
