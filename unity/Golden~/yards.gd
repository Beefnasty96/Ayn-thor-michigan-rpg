extends SceneTree
## Driveways, aprons, front yards, the paint of parking lots and boulders of some tiles, for YardTests.cs. See golden.ps1.
## Only what the Unity version has too (see outside.gd): also no caves, cabins and camps.

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(528, 467), Vector2i(530, 467), Vector2i(532, 470), Vector2i(527, 470), Vector2i(528, 465), Vector2i(532, 469)]

const WILD := preload("wild.gd").NAMES

var tools: GDScript


func _ring(ring: PackedVector2Array) -> Array:
	var out := [ring.size()]
	for p in ring:
		out.append_array([p.x, p.y])
	return out


func _tint(c: Color) -> Array:
	return [c.r, c.g, c.b, c.a]


## As Wilds.plan().
func _boulders(t: Dictionary) -> void:
	var out := {"stones": [], "keep": {"items": PackedFloat32Array(), "grid": {}}, "cabin": null}
	t["wilds"] = out
	var lc: PackedByteArray = t.lc
	if lc.count(GroundPaint.TREE) / float(lc.size()) < 0.02 and lc.count(GroundPaint.SHRUB) + lc.count(GroundPaint.SCRUB) + lc.count(GroundPaint.MEADOW) + lc.count(GroundPaint.ROCK) == 0:
		return
	Wilds._boulders(t, out, Wilds.Around.new(t), Woods.regions_at(t.i * 1000.0 + 500.0, (t.j + 1) * 1000.0 - 500.0))


func _init() -> void:
	tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	Wilds.prepare()
	YardKit._meshes.resize(200)
	FenceKit.meshes()
	TreeModels.load_all()
	var cat: MapCatalog = tools.catalog()
	for k: Vector2i in TILES:
		var t := MapTileBuilder.decode_tile(cat.read_tile(k), k.x, k.y, true)
		t["around"] = cat.around(k)
		tools.bridges(t)
		_boulders(t)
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
		var normals := PackedVector3Array()
		MapTileBuilder._terrain_mesh(t, 1, normals)
		var cars := CarSpots.new(t, occ, plans)
		cars.drives()
		var front := FrontYards.new(t, occ, plans, cars)
		front.drives()
		var edges := StreetEdges.plan(t, occ)
		var ground := GroundDrape.new(t, normals)
		var out := PackedByteArray()

		var list := PackedFloat32Array(Array(t.homes))
		tools.put(out, list)
		for some: Array in [cars.lanes, cars.on_map]:
			list = PackedFloat32Array()
			for l: Dictionary in some:
				var dw: Dictionary = l.road.dw
				list.append_array([l.bi, l.garage, l.road.w, 1.0 if l.road.c == "track" else 0.0, dw.kind, dw.look, dw.age, dw.half, dw.number])
				list.append_array(_ring(l.line))
			tools.put(out, list)
		list = PackedFloat32Array()
		for some: Array in [cars.lanes, cars.on_map]:
			for l: Dictionary in some:
				list.append(l.road.dw.cuts.size())
				for c: Dictionary in l.road.dw.cuts:
					list.append_array([c.s, c.half, c.cot, c.p.x, c.p.y, c.n.x, c.n.y, c.lift, c.walk, c.to, c.deep, 1.0 if c.hard else 0.0])
		tools.put(out, list)
		tools.put(out, edges.seg)
		var roads := MapTileBuilder._road_mesh(t.vec.get("roads", []), ground, edges)
		var drawn := StreetEdges.draw(edges, ground)
		for some: Array in [roads, drawn.curbs, drawn.walks, drawn.aprons, drawn.verges]:
			tools.put(out, tools.sums(some))
		StreetEdges.paint(edges, t)

		var lots := ParkingLots.plan(t, occ, plans, edges, cars)
		list = PackedFloat32Array()
		for s: Dictionary in lots.stalls:
			list.append_array([s.at.x, s.at.y, s.o.x, s.o.y, s.e.x, s.e.y, s.kind, 1.0 if s.paint else 0.0, s.row])
		tools.put(out, list)
		list = PackedFloat32Array()
		for m: Dictionary in lots.marks:
			match String(m.what):
				"tip":
					list.append_array([0.0, m.at.x, m.at.y] + _ring(m.box))
				"arrow":
					list.append_array([1.0, m.at.x, m.at.y, m.way.x, m.way.y])
				"bar":
					list.append_array([2.0, m.a.x, m.a.y, m.b.x, m.b.y])
		tools.put(out, list)
		tools.put(out, tools.sums(ParkingLots.draw(lots, ground)))

		var decks := YardDecks.plan(t, plans)
		var stoops := FrontSteps.plan(t, plans, looks, occ)
		t["decks"] = (decks + stoops).map(func(d): return d.way)
		YardDecks.clear(t, decks + stoops)
		var yards := YardFences.plan(t, occ, plans, edges)
		FenceKit.build(yards.runs, yards.gates, t)
		var lines := PowerLines.plan(t, occ, edges)
		front.plan(edges, yards, stoops, lines)
		var made := front.draw(ground)
		tools.put(out, front.keep.items)
		list = PackedFloat32Array()
		for w: Dictionary in front.ways:
			list.append_array([w.half, w.kind, w.look, w.age, w.get("h0", 0.0), w.h1, w.get("level", 0.0)])
			list.append_array(_ring(w.pts))
		tools.put(out, list)
		list = PackedFloat32Array()
		for b: Array in front.beds:
			list.append_array(_tint(b[1]))
			list.append_array(_ring(b[0]))
		tools.put(out, list)
		list = PackedFloat32Array()
		for a: Array in front.trees:
			list.append_array([TreeModels.by_key.get(a[0], -1), a[1].x, a[1].y, a[2], a[3], a[4]])
		tools.put(out, list)
		tools.put(out, PackedFloat32Array(Array(t.layers)))
		tools.put(out, PackedFloat32Array(Array(t.lc)))
		var keys := front.parts.list.keys()
		keys.sort_custom(func(a, b): return a.x < b.x or a.x == b.x and a.y < b.y)
		for key: Vector2i in keys:
			var b: PackedFloat32Array = front.parts.list[key]
			var all := PackedFloat32Array([44 + key.x, key.y])
			for q in range(0, b.size(), 16):
				all.append_array([b[q], b[q + 4], b[q + 8], b[q + 1], b[q + 5], b[q + 9], b[q + 2], b[q + 6], b[q + 10], b[q + 3], b[q + 7], b[q + 11], 0.0, 0.0, 0.0, 0.0,
					b[q + 12], b[q + 13], b[q + 14], b[q + 15]])
			tools.put(out, all)
		tools.put(out, PackedFloat32Array([-1.0]))
		list = PackedFloat32Array()
		for p in front.parts.solid:
			list.append_array([p.x, p.y, p.z])
		tools.put(out, list)
		for some: Array in [[made.drives], made.ways, made.paths]:
			tools.put(out, tools.sums(some))

		list = PackedFloat32Array()
		for s: Array in t.wilds.stones:
			var x: Transform3D = s[0]
			list.append_array([x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z, s[1]])
			list.append_array(_tint(s[2]) + [s[3]])
		tools.put(out, list)
		# Every corner of the meshes: places, normals, light.
		var stones := Wilds.build(t)
		list = PackedFloat32Array()
		for m: ArrayMesh in stones.get("meshes", []):
			var a := m.surface_get_arrays(0)
			for q in a[Mesh.ARRAY_VERTEX].size():
				var v: Vector3 = a[Mesh.ARRAY_VERTEX][q]
				var n: Vector3 = a[Mesh.ARRAY_NORMAL][q]
				list.append_array([v.x, v.y, v.z, n.x, n.y, n.z, a[Mesh.ARRAY_TEX_UV][q].x])
		tools.put(out, list)
		list = PackedFloat32Array()
		if stones.get("shape") != null:
			for p: Vector3 in stones.shape.get_faces():
				list.append_array([p.x, p.y, p.z])
		tools.put(out, list)
		# What grows on 25 pieces of 20 m, and tall crops from afar.
		t["yard_keep"] = front.keep
		var many := 0
		for a in 25:
			var c := Vector2i(k.x * 50 + 3 + (a % 5) * 10, k.y * 50 + 4 + (a / 5) * 10)
			var grown := GroundCover.grow(t, c, {})
			list = PackedFloat32Array()
			for kind in WILD.size():
				if not grown.has(WILD[kind]):
					continue
				var b: PackedFloat32Array = grown[WILD[kind]].buffer
				list.append_array([kind, b.size() / 16])
				many += b.size() / 16
				for q in range(0, b.size(), 16):
					list.append_array([b[q], b[q + 2], b[q + 5], b[q + 3], b[q + 7], b[q + 11], b[q + 12], b[q + 13], b[q + 14], b[q + 15]])
			tools.put(out, list)
		var tops := FieldTops.build(t)
		tools.put(out, tools.sums([tops] if tops != null else []))
		print("   %d plants, %s" % [many, "fields" if tops != null else "no fields"])
		tools.save(out, "yards_%d_%d.bytes" % [k.x, k.y])
		print("%d_%d: %d new driveways, %d on the map, %d spaces, %d walks, %d beds, %d trees, %d things, %d boulders" % [k.x, k.y, cars.lanes.size(), cars.on_map.size(), lots.stalls.size(),
			front.ways.size(), front.beds.size(), front.trees.size(), front.parts.count, t.wilds.stones.size()])
	cat.free()
	print("GOLDEN yards ok")
	quit()
