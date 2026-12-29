class_name MapTileBuilder
extends RefCounted
## Turns one 1 km tile on disk (see tools/build_tiles.py) into meshes and collision.
## Safe to run on a worker thread: it only creates resources, never touches the scene tree.

const TILE := 1000.0
const LOD_NEAR := 0   # full detail: 7.8 m terrain, roads, trees, collision
const LOD_FAR := 1    # distant: coarse terrain, buildings, water

const NO_VEG := 128

const RAMP_LIFT := 0.0205
## What chains and other big places add to their buildings: name -> how far away [its "near" part, its "fine" part] is seen. Each may have
## "tall" (seen from far away), "labels" (letters, see WorldStreamer._letters), "shape", and "tris" and "walls" for RoofAccess.
const FITTINGS := {"mcfatface": [900.0, 90.0], "allmart": [1500.0, 220.0], "weed": [900.0, 90.0], "gunpawn": [1200.0, 90.0], "dealer": [1200.0, 90.0], "vulvalean": [700.0, 80.0], "hospital": [700.0, 90.0], "fire": [700.0, 90.0], "base": [1500.0, 90.0], "airport": [1100.0, 120.0], "justice": [700.0, 90.0], "school": [700.0, 90.0], "hotel": [700.0, 70.0],
	"mall": [1500.0, 220.0], "storage": [900.0, 60.0], "apartments": [520.0, 60.0], "trailer_parks": [700.0, 70.0]}
## Kinds of buildings whose signs are made of more than letters.
const REAL_SIGNS := ["mcfatface", "allmart", "weed", "gunpawn", "dealer", "mechanic", Mall.KIND, Stadium.KIND, SelfStorage.KIND, "apartment"]

# Road look per class: [color, draws a centre line, height above the ground]. The heights
# also give the drawing order where roads cross (see road.gdshader).
const ROAD_STYLE := {
	"motorway": [Color(0.20, 0.20, 0.21), 1.0, 0.029],
	"trunk": [Color(0.21, 0.21, 0.22), 1.0, 0.027],
	"primary": [Color(0.22, 0.22, 0.23), 1.0, 0.025],
	"secondary": [Color(0.23, 0.23, 0.24), 1.0, 0.023],
	"tertiary": [Color(0.24, 0.24, 0.25), 1.0, 0.021],
	"residential": [Color(0.27, 0.27, 0.28), 0.0, 0.019],
	"unclassified": [Color(0.27, 0.27, 0.28), 0.0, 0.019],
	"living_street": [Color(0.28, 0.28, 0.29), 0.0, 0.019],
	"service": [Color(0.30, 0.30, 0.31), 0.0, 0.017],
	"pedestrian": [Color(0.55, 0.53, 0.50), 0.0, 0.015],
	"track": [Color(0.42, 0.35, 0.26), 0.0, 0.011],
	"footway": [Color(0.62, 0.60, 0.57), 0.0, 0.013],
	"sidewalk": [Color(0.62, 0.60, 0.57), 0.0, 0.013],
	"crosswalk": [Color(0.70, 0.70, 0.70), 0.0, 0.033],
	"cycleway": [Color(0.45, 0.30, 0.28), 0.0, 0.013],
	"path": [Color(0.45, 0.38, 0.28), 0.0, 0.010],
	"steps": [Color(0.55, 0.55, 0.55), 0.0, 0.013],
	"bridleway": [Color(0.45, 0.38, 0.28), 0.0, 0.010],
	"rail": [Color(0.30, 0.26, 0.22), 2.0, 0.031],
}


## Decode a tile from its raw bytes (see MapCatalog.read_tile). Returns {} if invalid.
## With `beds`, the ground under water gets its real depth (see LakeBeds).
static func decode_tile(raw: Dictionary, i: int, j: int, beds := false) -> Dictionary:
	if raw.is_empty():
		return {}
	var buf: PackedByteArray = raw.bin
	if buf.size() < 16 or buf.slice(0, 4).get_string_from_ascii() != "MIT1":
		push_error("Bad tile %d_%d" % [i, j])
		return {}
	var n := buf.decode_u16(4)
	var m := buf.decode_u16(6)      # land cover cells per edge (0 in old tiles: the same grid)
	if m == 0:
		m = n
	var count := (n + 1) * (n + 1)
	var heights := PackedFloat32Array()
	heights.resize(count)
	var sum := 0
	for k in count:
		var cm := buf.decode_u16(16 + k * 2)
		sum += cm
		heights[k] = cm * 0.01
	var lc := buf.slice(16 + count * 2, 16 + count * 2 + m * m)
	var vec := {}
	var parsed = JSON.parse_string(raw.json)
	if parsed is Dictionary:
		vec = parsed
	var t := {"i": i, "j": j, "n": n, "s": TILE / n, "h": heights, "m": m, "lc": lc, "vec": vec}
	if beds:
		LakeBeds.apply(t, sum)
	return t


## An open-water tile (Great Lakes).
static func water_tile(i: int, j: int, level: float) -> Dictionary:
	var n := 8
	var heights := LakeBeds.open_bed(Vector2i(i, j), level)
	if heights.is_empty():
		heights.resize((n + 1) * (n + 1))
		heights.fill(level - 3.0)
	var lc := PackedByteArray()
	lc.resize(n * n)
	lc.fill(8 | NO_VEG)
	var tri := [0.0, 0.0, TILE, 0.0, 0.0, TILE, TILE, 0.0, TILE, TILE, 0.0, TILE]
	return {"i": i, "j": j, "n": n, "s": TILE / n, "h": heights, "m": n, "lc": lc,
		"vec": {"water": [{"z": level, "t": tri, "k": "g"}]}, "open_water": true}


## Height of what one stands on at tile-local (u, v) meters: the terrain, or a stadium's floor where that was taken out.
static func height_at(t: Dictionary, u: float, v: float) -> float:
	if t.has("holes"):
		var z := Stadium.floor_at(t, u, v)
		if not is_nan(z):
			return z
	return raw_height_at(t, u, v)


## Bilinear terrain height at tile-local (u, v) meters.
static func raw_height_at(t: Dictionary, u: float, v: float) -> float:
	# Interpolates on the same two triangles per cell that the terrain mesh draws
	# (split along the NE-SW diagonal), so objects sit exactly on the visible ground.
	var n: int = t.n
	var s: float = t.s
	var h: PackedFloat32Array = t.h
	var c := clampf(u / s, 0.0, n - 0.0001)
	var r := clampf(v / s, 0.0, n - 0.0001)
	var c0 := int(c)
	var r0 := int(r)
	var fc := c - c0
	var fr := r - r0
	var w := n + 1
	var ha := h[r0 * w + c0]
	var hb := h[r0 * w + c0 + 1]
	var hd := h[(r0 + 1) * w + c0]
	if fc + fr <= 1.0:
		return ha + (hb - ha) * fc + (hd - ha) * fr
	var he := h[(r0 + 1) * w + c0 + 1]
	return he + (hd - he) * (1.0 - fc) + (hb - he) * (1.0 - fr)

## Build everything for a decoded tile. `assets` holds shared meshes made on the main thread.
static func build(t: Dictionary, lod: int, assets: Dictionary) -> Dictionary:
	SelfStorage.prepare(t)                # these five first: they take buildings away, and the others remember numbers
	TrailerParks.prepare(t)
	Piers.prepare(t)
	Lighthouses.plan(t)
	Stadium.prepare(t)
	Skywalks.prepare(t)
	AllMart.level(t)
	Hospital.level(t)
	AllMart.pave(t)
	Mall.level(t)
	Mall.pave(t)
	Schools.pave(t)
	Airfields.plan(t, lod == LOD_NEAR)
	Campgrounds.plan(t, lod == LOD_NEAR)
	Capitol.level(t)
	Stadium.level(t)
	Stadium.cut(t, 1 if lod == LOD_NEAR else 4)
	Stadium.clear_roads(t)
	BridgeEnds.prepare(t)
	Stadium.sink(t)
	Wilds.plan(t, lod == LOD_NEAR)
	var out := {"i": t.i, "j": t.j, "lod": lod, "data": t}
	t["layers"] = GroundPaint.layers(t, 1 if lod == LOD_NEAR or t.m < 64 else 2)
	var open_water: bool = t.get("open_water", false)
	# The normals are kept for the roads. (Never read a mesh back here: that waits for the
	# render thread, and this runs on worker threads.)
	var normals := PackedVector3Array()
	out["terrain"] = _terrain_mesh(t, 1 if lod == LOD_NEAR or open_water else 4, normals)
	var vec: Dictionary = t.vec
	out["water"] = _water_mesh(t, vec.get("water", []), vec.get("roads", []), lod, normals)
	AllMart.uncover(t)
	Hospital.uncover(t)
	Airports.clear(t)
	Mall.uncover(t)
	Capitol.uncover(t)
	GasStations.clear(t)             # first: the others keep the numbers of buildings
	McFatface.prepare(t)
	AllMart.prepare(t)
	Mall.prepare(t)
	WeedShop.prepare(t)
	GunPawn.prepare(t)
	Dealer.prepare(t)
	Hospital.prepare(t)
	Capitol.prepare(t)
	Justice.prepare(t)
	var buildings: Array = vec.get("buildings", [])
	var grid := InteriorBuilder.road_grid(vec.get("roads", []))
	var listings := _listings_by_building(buildings, vec.get("places", []))
	McFatface.rename(buildings, listings)
	AllMart.rename(buildings, listings)
	WeedShop.rename(buildings, listings)
	GunPawn.rename(buildings, listings)
	Dealer.rename(buildings, listings)
	Hospital.rename(buildings, listings)
	Mall.rename(buildings, listings)
	Capitol.rename(buildings, listings)
	Stadium.rename(buildings, listings)
	SelfStorage.number(t)
	SelfStorage.rename(buildings, listings)
	Vulvalean.open_shops(t, grid, listings)
	var occ := InteriorBuilder.building_grid(buildings)
	Farmyards.prepare(t, listings, occ)
	var plans := []
	for bi in buildings.size():
		plans.append(InteriorBuilder.plan_building(buildings[bi], t, grid, listings.get(bi, []), occ, bi))
	var looks := []
	for bi in buildings.size():
		looks.append(Facade.plan(buildings[bi], t, plans[bi], bi, occ))
	if lod != LOD_NEAR:
		for plan: Dictionary in plans:         # from far away the doors to balconies are part of the wall
			if plan.has("terraces"):
				plan.erase("terraces")
				plan.erase("inside")
	var bld := _building_mesh(t, buildings, plans, looks, lod == LOD_NEAR, occ)
	out["buildings"] = bld[0]
	out["doors"] = plans
	if t.has("cap"):
		out["capitol"] = CapitolExterior.build(t, lod == LOD_NEAR)
	out["door_mm"] = InteriorBuilder.door_multimeshes(plans, assets.get("door"))
	if lod == LOD_NEAR:
		out["signs"] = _signs(plans)
	if lod != LOD_NEAR:
		out["farms"] = FarmMachines.shells(t.farms, t, true)
		out["airfield"] = AirfieldExterior.build(t, false, null, {})
		out["lighthouses"] = Lighthouses.build(t, false, {})
		out["piers"] = Piers.make_of(t, false)
	var br := BridgeBuilder.build(t, lod == LOD_NEAR)
	out["bridges"] = br.get("mesh")
	out["walks"] = BoardwalkKit.build(t, lod == LOD_NEAR)
	out["stadium"] = StadiumExterior.build(t, occ, lod == LOD_NEAR)
	if lod == LOD_NEAR:
		out["bridge_shape"] = br.get("shape")
		if out.walks.has("walk"):
			out.walks["shape"] = FenceKit._shape(out.walks.walk)
			out.walks.erase("walk")
		GasStations.settle(t, occ, plans)
		var cars := CarSpots.new(t, occ, plans)
		cars.drives()
		var front := FrontYards.new(t, occ, plans, cars)
		front.drives()
		var edges := StreetEdges.plan(t, occ)
		var ground := GroundDrape.new(t, normals)
		ground.leave_out_cellars(occ, plans)
		out["sewers"] = Sewers.plan(t, occ, plans)
		out["bunkers"] = Bunkers.plan(t, occ, plans, out.sewers)
		t["bunkers"] = out.bunkers
		ground.leave_out(out.sewers.covers.map(func(c): return c.ring))
		for m: Dictionary in Mall.near(Vector2i(t.i, t.j)):
			if m.has("base"):
				ground.leave_out((m.base.cut as Array).map(func(r): return Mall.local(m, Vector2i(t.i, t.j), r)))
		ground.leave_out_large(Stadium.cuts(t).map(func(c): return c[0]))
		out["roads"] = _road_mesh(vec.get("roads", []), ground, edges)
		out["edges"] = StreetEdges.draw(edges, ground)
		StreetEdges.paint(edges, t)
		var lots := ParkingLots.plan(t, occ, plans, edges, cars)
		out["lots"] = ParkingLots.draw(lots, ground)
		out["lot_plan"] = lots
		var decks := YardDecks.plan(t, plans)
		var stoops := FrontSteps.plan(t, plans, looks, occ)
		t["decks"] = (decks + stoops).map(func(d): return d.way)
		t["planks"] = (decks + stoops.filter(func(s): return s.wood)).map(func(d): return d.way)
		YardDecks.clear(t, decks + stoops)
		var yards := YardFences.plan(t, occ, plans, edges)
		JusticeGrounds.enclose(t, yards)
		StorageExterior.enclose(t, yards)
		Farmyards.furnish(t, yards, occ)
		out["farms"] = FarmMachines.shells(t.farms, t, false)
		out["school"] = SchoolExterior.build(t, plans, occ, ground)
		yards.runs.append_array(out.school.get("runs", []))              # round their courts and diamonds
		Airfields.enclose(t, yards)
		out["fences"] = FenceKit.build(yards.runs, yards.gates, t)
		out["camps"] = Campgrounds.build(t, ground, out.fences.gate_cells)
		out["airfield"] = AirfieldExterior.build(t, true, ground, out.fences.gate_cells)
		out["lighthouses"] = Lighthouses.build(t, true, out.fences.gate_cells)
		out["piers"] = Piers.make_of(t, true)
		out["wilds"] = Wilds.build(t)
		if t.has("cave"):
			out["cave"] = CaveKit.outside(t, t.cave)
		var trim := TrimKit.Parts.new()
		Gutters.add(trim, t, plans, looks, occ, decks)
		YardDecks.add(trim, t, decks)
		FrontSteps.add(trim, stoops)
		var lines := PowerLines.plan(t, occ, edges)
		var wires := PowerLines.add(trim, lines, t, looks, plans, occ)
		out["trim"] = trim.done()
		out.trim["wires"] = wires
		front.plan(edges, yards, stoops, lines)
		out["front"] = front.draw(ground)
		out["mcfatface"] = McFatExterior.build(t, plans, occ)
		out["allmart"] = AllMartExterior.build(t, plans, occ)         # Weijers too
		out["weed"] = WeedExterior.build(t, plans, occ)
		out["gunpawn"] = GunPawnExterior.build(t, plans, occ)
		out["dealer"] = DealerExterior.build(t, plans, occ)
		out["vulvalean"] = VulvaleanExterior.build(t, plans, occ)
		out["hospital"] = HospitalExterior.build(t, plans, occ)
		out["justice"] = JusticeExterior.build(t, plans, occ)
		out["hotel"] = HotelExterior.build(t, plans, occ)
		out["fire"] = FireExterior.build(t, plans, occ)
		out["base"] = MilitaryExterior.build(t, plans, occ)
		out["airport"] = AirportExterior.build(t, plans, occ)
		out["storage"] = StorageExterior.build(t, plans, occ)
		out["trailer_parks"] = TrailerExterior.build(t, plans, occ)
		out["mall"] = MallExterior.build(t, plans, occ)
		out["apartments"] = ApartmentExterior.build(t, plans, occ)
		out["gas"] = GasStations.plan(t, occ)
		var fittings := []
		for chain: String in FITTINGS.keys() + ["stadium"]:
			if out[chain].has("tris"):
				fittings.append(out[chain].tris)
				fittings.append([out[chain].walls, PackedInt32Array(range(out[chain].walls.size()))])
				out[chain].erase("tris")
				out[chain].erase("walls")
		out["ladders"] = RoofKit.build(RoofAccess.plan(t, plans, looks, listings, occ, grid, fittings) + out.justice.get("ladders", []))
		if not open_water:
			out["trunks"] = {}
			var taken: Array = (out.sewers.get("covers", []) as Array).map(func(c): return c.p)
			for b: Dictionary in out.bunkers:
				taken.append(b.p)
			for l: Dictionary in t.get("lighthouses", []):
				taken.append(Vector2(l.at.origin.x, l.at.origin.z))
			out["tree_houses"] = TreeHouses.plan(t, yards, occ, taken)
			t["tree_houses"] = out.tree_houses
			# Trunks are solid: none before a door, a gate, a ladder or steps.
			var ways := Lighthouses.ways(t)
			for plan: Dictionary in plans:
				for d: Dictionary in InteriorBuilder.all_doors(plan):
					var wide := InteriorBuilder.door_w(d) * 0.5
					ways.append([d.c - d["in"] * (wide + 0.5), wide + 0.9])
					ways.append([d.c - d["in"] * (wide + 2.0), wide + 0.7])
			for g: Dictionary in yards.gates:
				ways.append([(g.a + g.b) * 0.5, g.a.distance_to(g.b) * 0.5 + 0.9])
			for list: Array in out.ladders.get("cells", {}).values():
				for l: Dictionary in list:
					ways.append([l.p, 1.3])
					ways.append([l.body - l["in"] * 0.8, 1.3])
			for d: Dictionary in decks + stoops:
				var mid := Vector2.ZERO
				for p: Vector2 in d.way:
					mid += p / d.way.size()
				var far := 0.0
				for p: Vector2 in d.way:
					far = maxf(far, p.distance_to(mid))
				ways.append([mid, far + 0.6])
			out["woods"] = Woods.plant(t, out.trunks, occ, Woods.ways(ways))
			for h: Dictionary in out.tree_houses:
				TreeHouseKit.build(h, t)
				for p: Vector2 in [h.p] + Array(h.roots):
					var cell := Vector2i((p / float(t.s)).floor())
					out.trunks[cell] = out.trunks.get(cell, []) + [p]
			out["bales"] = _bales(t, assets)
			out["field_tops"] = FieldTops.build(t)
		out["occ"] = occ
		out["building_shape"] = bld[1]
		out["street"] = StreetSigns.build(t, occ)
		out["numbers"] = AddressPlates.build(t, plans, looks, occ, grid)
		out["ground_shape"] = _heightmap_shape(t)
		out["ground_rest"] = Stadium.rest_shape(t)
		out["ride"] = RideSurface.build(t, edges)
		out["parking"] = edges.parking
		out["boats"] = BoatSpots.plan(t, occ, plans, out.ride, yards.runs, out.get("trunks", {}))
		out["cars"] = cars.park(out, yards.runs, lots)
		Stadium.add_insides(t, plans)
		out["people"] = PeopleData.plan(t, out.ride, occ, plans)
	out["ground"] = ImageTexture.create_from_image(GroundPaint.picture(t.layers, t.m))
	return out


# ------------------------------------------------------------------ terrain

static func _terrain_mesh(t: Dictionary, step: int, normals: PackedVector3Array) -> ArrayMesh:
	var n: int = t.n
	var s: float = t.s
	var h: PackedFloat32Array = t.h
	var w := n + 1
	var cols := n / step + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	verts.resize(cols * cols)
	norms.resize(cols * cols)
	uvs.resize(cols * cols)
	var k := 0
	for r in range(0, n + 1, step):
		for c in range(0, n + 1, step):
			var hc := h[r * w + c]
			var cl := maxi(c - step, 0)
			var cr := mini(c + step, n)
			var ru := maxi(r - step, 0)
			var rd := mini(r + step, n)
			var dx := (h[r * w + cr] - h[r * w + cl]) / ((cr - cl) * s)
			var dz := (h[rd * w + c] - h[ru * w + c]) / ((rd - ru) * s)
			verts[k] = Vector3(c * s, hc, r * s)
			norms[k] = Vector3(-dx, 1.0, -dz).normalized()
			uvs[k] = Vector2(float(c) / n, float(r) / n)
			k += 1
	for r in cols - 1:
		for c in cols - 1:
			var a := r * cols + c
			var b := a + 1
			var d := a + cols
			var e := d + 1
			idx.append_array([a, b, d, b, e, d])
	normals.append_array(norms)
	t["steep"] = false
	for up in norms:
		if up.y < SHADES:
			t.steep = true
			break
	var holes: Dictionary = t.get("big_holes" if step > 1 else "holes", {})
	for g: Vector2i in holes:
		for q in 6:
			idx[(g.y * (cols - 1) + g.x) * 6 + q] = 0
	# Skirts hide cracks between tiles of different detail.
	var skirt := 6.0 * step
	var edges := [
		[0, 1, Vector3(0, 0, -1)],                      # north row, left->right
		[(cols - 1) * cols, 1, Vector3(0, 0, 1)],       # south row
		[0, cols, Vector3(-1, 0, 0)],                   # west column, top->bottom
		[cols - 1, cols, Vector3(1, 0, 0)],             # east column
	]
	for e in edges:
		var start: int = e[0]
		var stride: int = e[1]
		var outward: Vector3 = e[2]
		var inner := Vector2i(int(-outward.x), int(-outward.z))
		var base := verts.size()
		for q in cols:
			var src := start + q * stride
			verts.append(verts[src] - Vector3(0, skirt, 0))
			norms.append(norms[src])
			uvs.append(uvs[src])
		for q in cols - 1:
			var a := start + q * stride
			var b := start + (q + 1) * stride
			if not holes.is_empty() and holes.has(Vector2i(q if inner.x == 0 else (0 if inner.x > 0 else cols - 2), q if inner.y == 0 else (0 if inner.y > 0 else cols - 2))):
				continue
			_add_tri(idx, verts, a, b, base + q, outward)
			_add_tri(idx, verts, b, base + q + 1, base + q, outward)
	if t.has("rest"):
		# What is left of the ground round a stadium.
		var from := verts.size()
		for p: Vector3 in t.rest.v:
			verts.append(p)
			uvs.append(Vector2(p.x, p.z) / TILE)
		norms.append_array(t.rest.n)
		for q: int in t.rest.idx:
			idx.append(from + q)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Append triangle (a, b, c) wound so its front face points along `want`.
## Godot treats clockwise triangles as front faces, whose normal is (c-a)x(b-a).
static func _add_tri(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int, want: Vector3) -> void:
	var nrm := (verts[c] - verts[a]).cross(verts[b] - verts[a])
	if nrm.dot(want) >= 0.0:
		idx.append_array([a, b, c])
	else:
		idx.append_array([a, c, b])


static func _heightmap_shape(t: Dictionary) -> HeightMapShape3D:
	# HeightMapShape3D has 1 m spacing; the tile node scales it uniformly by s.
	var n: int = t.n
	var s: float = t.s
	var h: PackedFloat32Array = t.h
	var data := PackedFloat32Array()
	data.resize(h.size())
	for k in h.size():
		data[k] = h[k] / s
	Stadium.open_shape(t, data)
	var shape := HeightMapShape3D.new()
	shape.map_width = n + 1
	shape.map_depth = n + 1
	shape.map_data = data
	return shape


# ------------------------------------------------------------------ roads

## Collects geometry for one mesh. A class so every helper appends to the same arrays.
class Acc:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func add(p: Vector3, nrm: Vector3, col: Color, tex: Vector2, tex2: Vector2) -> void:
		v.append(p)
		n.append(nrm)
		c.append(col)
		uv.append(tex)
		uv2.append(tex2)

	## The triangles whose surface (UV2.y / 100, see below) is under `limit`, and the others: [Acc, Acc].
	func split(limit: float) -> Array:
		var parts := [Acc.new(), Acc.new()]
		var to := [PackedInt32Array(), PackedInt32Array()]
		for part in 2:
			to[part].resize(v.size())
			to[part].fill(-1)
		for q in range(0, idx.size(), 3):
			var part := 0 if uv2[idx[q]].y < limit else 1
			var acc: Acc = parts[part]
			var map: PackedInt32Array = to[part]
			for e in 3:
				var i := idx[q + e]
				if map[i] < 0:
					map[i] = acc.v.size()
					acc.add(v[i], n[i], c[i], uv[i], uv2[i])
				acc.idx.append(map[i])
			to[part] = map
		return parts

	func mesh() -> ArrayMesh:
		if idx.is_empty():
			return null
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays())
		return m

	## In several meshes, see MapTileBuilder.pieces().
	func pieces() -> Array[ArrayMesh]:
		if idx.is_empty():
			return []
		return MapTileBuilder.pieces(_arrays())

	func _arrays() -> Array:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		return arr


const PIECE := 250.0         ## meters
const SHED := 45.0           ## m²: smaller buildings are left out of tiles without detail
const SHADES := 0.77         ## ground steeper than this (up part of its normal) can throw a shadow, the sun being 42 degrees high

## Cuts a mesh of a whole tile into one for each PIECE of it, every triangle by its middle. So the chip only gets what is in
## view, and not all the streets and houses of a square kilometer for the one house at its edge.
static func pieces(arr: Array, flags := 0) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	const PER := 4
	var own: Array[PackedInt32Array] = []            # the triangles of each piece
	for _n in PER * PER:
		own.append(PackedInt32Array())
	for q in range(0, idx.size(), 3):
		var p := v[idx[q]] + v[idx[q + 1]] + v[idx[q + 2]]
		own[clampi(int(p.z / (PIECE * 3.0)), 0, PER - 1) * PER + clampi(int(p.x / (PIECE * 3.0)), 0, PER - 1)].append(q)
	var to := PackedInt32Array()                      # corner -> which one it is in the piece
	to.resize(v.size())
	var by := PackedInt32Array()                      # corner -> the piece it was put in last, + 1
	by.resize(v.size())
	for n in own.size():
		if own[n].is_empty():
			continue
		var from := PackedInt32Array()
		var tris := PackedInt32Array()
		for q in own[n]:
			for e in 3:
				var i := idx[q + e]
				if by[i] != n + 1:
					by[i] = n + 1
					to[i] = from.size()
					from.append(i)
				tris.append(to[i])
		var part := []
		part.resize(Mesh.ARRAY_MAX)
		part[Mesh.ARRAY_INDEX] = tris
		for kind in Mesh.ARRAY_INDEX:
			if arr[kind] == null:
				continue
			var all: Variant = arr[kind]
			var few: Variant = all.duplicate()
			var per: int = all.size() / v.size()
			few.resize(from.size() * per)
			if per == 1:
				for i in from.size():
					few[i] = all[from[i]]
			else:
				for i in from.size():
					for e in per:
						few[i * per + e] = all[from[i] * per + e]
			part[kind] = few
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part, [], {}, flags)
		out.append(m)
	return out


const SIDEWALK_W := 1.8      ## on bridges; for the others see StreetEdges
const CURB_H := 0.13
const SHOULDER_W := 1.2
## Surfaces in road.gdshader (up to PAINT) and yard_ground.gdshader (from DRIVE on): UV2.y = 100 * surface + half width.
const ASPHALT := 0.0
const CONCRETE := 100.0
const DIRT := 200.0
const PAINT := 300.0         ## crosswalks
const DRIVE := 400.0         ## poured driveways
const PAVERS := 500.0
const BED := 600.0
const BLACKTOP := 700.0      ## asphalt driveways
const CRUSHED := 800.0       ## gravel and dirt driveways
const CONCRETE_CLASSES := ["footway", "sidewalk", "pedestrian", "steps"]
const DIRT_CLASSES := ["track", "path", "bridleway"]
const SHOULDER_COLOR := Color(0.44, 0.40, 0.33)


## Densify a polyline [u,v,z, ...] to points at most `step` meters apart.
static func _densify(p: Array, step: float) -> Array:
	var pts := PackedVector2Array()
	var zs := PackedFloat32Array()
	var cnt := p.size() / 3
	for q in cnt - 1:
		var a := Vector2(p[q * 3], p[q * 3 + 1])
		var b := Vector2(p[q * 3 + 3], p[q * 3 + 4])
		var za: float = p[q * 3 + 2]
		var zb: float = p[q * 3 + 5]
		var k_n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for k in k_n:
			var f := float(k) / k_n
			pts.append(a.lerp(b, f))
			zs.append(lerpf(za, zb, f))
	pts.append(Vector2(p[(cnt - 1) * 3], p[(cnt - 1) * 3 + 1]))
	zs.append(p[(cnt - 1) * 3 + 2])
	return [pts, zs]


## Unit vectors pointing left of travel, and distance along the line, per point.
static func _frame(pts: PackedVector2Array) -> Array:
	var cnt := pts.size()
	var sides := PackedVector2Array()
	var along := PackedFloat32Array()
	sides.resize(cnt)
	along.resize(cnt)
	for q in cnt:
		if q > 0:
			along[q] = along[q - 1] + pts[q].distance_to(pts[q - 1])
		var d := pts[mini(q + 1, cnt - 1)] - pts[maxi(q - 1, 0)]
		d = d.normalized() if d.length_squared() > 1e-8 else Vector2(1, 0)
		sides[q] = Vector2(-d.y, d.x)
	return [sides, along]


## Height of the paint above the ground, which is also the drawing order where roads meet. Ramps
## go under the highway they join, so its lines run on.
static func road_lift(rd: Dictionary, style: Array) -> float:
	return minf(style[2], RAMP_LIFT) if rd.has("lk") else style[2]


## Which lines are painted on a road (COLOR.a, see road.gdshader).
static func road_marks(rd: Dictionary, style: Array) -> float:
	if style[1] != 1.0 or not rd.has("ow"):
		return style[1] / 2.0
	if not (rd.c in ["motorway", "trunk"]):
		return 0.3
	return 0.1 if rd.ow > 0 else 0.2


static func _centre_line(p: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in range(0, p.size(), 3):
		pts.append(Vector2(p[q], p[q + 1]))
	return GroundDrape.simplify(pts, 0.06)


## Roads, paths and shoulders lie on the actual terrain triangles (GroundDrape), so they can't float or
## get buried. Curbs, sidewalks and corners come from StreetEdges. Bridges are drawn by BridgeBuilder.
static func _road_mesh(roads: Array, ground: GroundDrape, edges: Dictionary) -> Array[ArrayMesh]:
	var acc := Acc.new()
	for rd in roads:
		var cls: String = rd.c
		if cls.begins_with("water_") or rd.has("br") or rd.has("dw"):          # (driveways: FrontYards)
			continue
		var p: Array = rd.p
		if p.size() < 6:
			continue
		var style: Array = ROAD_STYLE.get(cls, [Color(0.28, 0.28, 0.29), 0.0, 0.017])
		var half: float = rd.w * 0.5
		var lift := road_lift(rd, style)
		var col: Color = style[0]
		col.a = road_marks(rd, style)
		var pts := _centre_line(p)
		var fr := _frame(pts)
		var sides: PackedVector2Array = fr[0]
		var along: PackedFloat32Array = fr[1]
		var total: float = along[along.size() - 1]
		if total < 0.05:
			continue
		var layer := roundf((lift - 0.008) / 0.002)
		var surface := CONCRETE if cls in CONCRETE_CLASSES else (DIRT if cls in DIRT_CLASSES else ASPHALT)
		var tex := Vector2(layer, surface + half)
		if cls in StreetEdges.PATHS:
			var raised := StreetEdges.path_lines(edges, pts, half, lift)
			var tone := Color(StreetEdges.WALK_COLOR, col.a) if surface == CONCRETE and cls != "crosswalk" and not raised.is_empty() else col
			for part: Dictionary in raised:
				if not part.is_empty():
					ground.ribbon(acc, part, -half, half, StreetEdges.PATH_TOP, StreetEdges.PATH_TOP, lift, tone, Vector2(16.0, tex.y))
			if not raised.is_empty():
				continue
		var ln := GroundDrape.line(pts, sides, along)
		ground.ribbon(acc, ln, -half, half, lift, lift, lift, col, tex)
		if rd.has("sh") and not StreetEdges.is_town(edges, pts, cls):
			for sgn: float in [-1.0, 1.0]:
				ground.ribbon(acc, ln, sgn * half, sgn * (half + SHOULDER_W), lift - 0.002, -0.01, lift, Color(SHOULDER_COLOR, 0.0),
					Vector2(layer - 0.5, DIRT + SHOULDER_W), sgn * half)
	for c: Dictionary in edges.patches:
		ground.corner(acc, c.c, c.bend, c.lift, Color(c.color, 0.0), Vector2(roundf((float(c.lift) - 0.008) / 0.002) - 1.0, ASPHALT + 50.0))
	for c: Dictionary in StreetEdges.crossings(edges):
		var fr := _frame(c.pts)
		ground.ribbon(acc, GroundDrape.line(c.pts, fr[0], fr[1]), -c.half, c.half, c.lift, c.lift, c.lift, Color(0.86, 0.86, 0.83, 0.2 if c.bars else 0.6), Vector2(18.0, PAINT + c.half))
	return acc.pieces()


# ------------------------------------------------------------------ water

## Colours in water.gdshader (COLOR.r = index / 4).
const WATER_KIND := {"g": 0.0, "l": 0.25, "p": 0.5, "r": 0.75}
const STREAM_LIFT := 0.005     ## below every road, so a road always wins where they cross
const STREAM_BANK := 0.7       ## wet ground beside a small stream

## One mesh for all the water of a tile, see water.gdshader for what the vertices carry:
## UV = the current (m/s, east and south), COLOR = (kind, how steep the water is),
## UV2 = (meters from the middle, half width) on small streams, (0, 0) elsewhere.
static func _water_mesh(t: Dictionary, water: Array, roads: Array, lod: int, normals: PackedVector3Array) -> ArrayMesh:
	var acc := Acc.new()
	for wb in water:
		var kind: float = WATER_KIND.get(wb.get("k", "l"), 0.25)
		if wb.has("v"):
			_river_mesh(acc, wb.v, wb.i, kind)
			continue
		if wb.has("t3"):
			# Rivers in packs from before the current was known.
			var t3: Array = wb.t3
			for q in range(0, t3.size(), 9):
				var b3 := acc.v.size()
				for e in range(q, q + 9, 3):
					acc.add(Vector3(t3[e], t3[e + 2], t3[e + 1]), Vector3.UP, Color(0.75, 0.0, 0.0), Vector2.ZERO, Vector2.ZERO)
				_add_tri(acc.idx, acc.v, b3, b3 + 1, b3 + 2, Vector3.UP)
			continue
		var z: float = wb.z
		var tri: Array = wb.t
		for q in range(0, tri.size(), 6):
			var base := acc.v.size()
			for e in range(q, q + 6, 2):
				acc.add(Vector3(tri[e], z, tri[e + 1]), Vector3.UP, Color(kind, 0.0, 0.0), Vector2.ZERO, Vector2.ZERO)
			_add_tri(acc.idx, acc.v, base, base + 1, base + 2, Vector3.UP)
	if lod == LOD_NEAR:
		var ground := GroundDrape.new(t, normals)
		for rd in roads:
			var cls: String = rd.c
			if not cls.begins_with("water_"):
				continue
			var p: Array = rd.p
			if p.size() < 6:
				continue
			var cnt := p.size() / 3
			var pts := PackedVector2Array()
			var half := PackedFloat32Array()
			var ws: Array = rd.get("ws", [])
			for q in cnt:
				pts.append(Vector2(p[q * 3], p[q * 3 + 1]))
				half.append((ws[q] if q < ws.size() else rd.w) * 0.5)
			var speed: float = rd.get("v", 0.4)
			var drop := PackedFloat32Array()
			for q in cnt:
				var a := maxi(q - 1, 0)
				var b := mini(q + 1, cnt - 1)
				var run := maxf(pts[a].distance_to(pts[b]), 1.0)
				drop.append(clampf((p[a * 3 + 2] - p[b * 3 + 2]) / run * 4.0, 0.0, 1.0))
			ground.stream(acc, pts, half, STREAM_BANK, STREAM_LIFT, speed, drop, 0.75)
	return acc.mesh()


## A river: [u, v, z, current east, current south] per vertex, and triangles.
static func _river_mesh(acc: Acc, v: Array, tris: Array, kind: float) -> void:
	var base := acc.v.size()
	var cnt := v.size() / 5
	var steep := PackedFloat32Array()
	steep.resize(cnt)
	for q in range(0, tris.size(), 3):
		var a: int = tris[q]
		var b: int = tris[q + 1]
		var c: int = tris[q + 2]
		var pa := Vector3(v[a * 5], v[a * 5 + 2], v[a * 5 + 1])
		var n := (Vector3(v[b * 5], v[b * 5 + 2], v[b * 5 + 1]) - pa).cross(Vector3(v[c * 5], v[c * 5 + 2], v[c * 5 + 1]) - pa)
		var k := clampf(Vector2(n.x, n.z).length() / maxf(absf(n.y), 1e-4) * 4.0, 0.0, 1.0)
		for e in [a, b, c]:
			steep[e] = maxf(steep[e], k)
	for q in cnt:
		var o := q * 5
		acc.add(Vector3(v[o], v[o + 2], v[o + 1]), Vector3.UP, Color(kind, steep[q], 0.0), Vector2(v[o + 3], v[o + 4]), Vector2.ZERO)
	for q in range(0, tris.size(), 3):
		_add_tri(acc.idx, acc.v, base + int(tris[q]), base + int(tris[q + 1]), base + int(tris[q + 2]), Vector3.UP)


# ------------------------------------------------------------------ buildings

static func _ring_area(ring: Array) -> float:
	var a := 0.0
	var cnt := ring.size() / 2
	for q in cnt:
		var nq := (q + 1) % cnt
		a += ring[q * 2] * ring[nq * 2 + 1] - ring[nq * 2] * ring[q * 2 + 1]
	return a * 0.5


## Which building each listed place (shop, school, clinic ...) is in: the building whose
## footprint contains it, else the nearest within 8 m (listings often sit on the street side).
static func _listings_by_building(buildings: Array, places: Array) -> Dictionary:
	var out := {}
	if places.is_empty():
		return out
	var cells := {}
	var rings := []
	for bi in buildings.size():
		var o: Array = buildings[bi].o
		var ring := PackedVector2Array()
		var lo := Vector2(INF, INF)
		var up := Vector2(-INF, -INF)
		for q in o.size() / 2:
			var p := Vector2(o[q * 2], o[q * 2 + 1])
			ring.append(p)
			lo = lo.min(p)
			up = up.max(p)
		rings.append(ring)
		for cy in range(floori((lo.y - 8.0) / 32.0), floori((up.y + 8.0) / 32.0) + 1):
			for cx in range(floori((lo.x - 8.0) / 32.0), floori((up.x + 8.0) / 32.0) + 1):
				var key := Vector2i(cx, cy)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(bi)
	for pl in places:
		var pp: Array = pl.p
		var u := Vector2(pp[0], pp[1])
		var cand: Array = cells.get(Vector2i(floori(u.x / 32.0), floori(u.y / 32.0)), [])
		var best := -1
		var best_d := 8.0
		for bi: int in cand:
			var ring: PackedVector2Array = rings[bi]
			if ring.size() < 3:
				continue
			if Geometry2D.is_point_in_polygon(u, ring):
				best = bi
				break
			for q in ring.size():
				var c := Geometry2D.get_closest_point_to_segment(u, ring[q], ring[(q + 1) % ring.size()])
				var d := c.distance_to(u)
				if d < best_d:
					best_d = d
					best = bi
		if best >= 0:
			if not out.has(best):
				out[best] = []
			out[best].append({"n": pl.get("n", ""), "k": pl.get("k", ""), "u": u})
	return out


## Name signs over the doors of businesses and public buildings: [{text, pos, out}].
static func _signs(plans: Array) -> Array:
	var out := []
	for plan in plans:
		if plan.is_empty():
			continue
		var units: Array = plan.get("units", [])
		var doors := InteriorBuilder.all_doors(plan)
		if units.is_empty():
			if String(plan.get("name", "")) != "" and not plan.get("kind", "") in REAL_SIGNS and not plan.has("hosp") and not plan.has("inner"):    # (hospitals have real signs)
				out.append({"text": plan.name, "door": plan})
		else:
			for u in units:
				if not u.kind in REAL_SIGNS:
					out.append({"text": u.name, "door": doors[int(u.door)]})
	return out


## Returns [ArrayMesh, ConcavePolygonShape3D or null]. `plans` holds, per building, its
## plan from InteriorBuilder.plan_building ({} for none): its doors get doorways. `looks`
## holds the windows (Facade.plan).
static func _building_mesh(t: Dictionary, buildings: Array, plans: Array, looks: Array, with_collision: bool, occ := {}) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var custom := PackedFloat32Array()
	var idx := PackedInt32Array()
	var hidden := PackedVector3Array()          # collision only
	for bi in buildings.size():
		var b: Dictionary = buildings[bi]
		var look: Dictionary = looks[bi]
		if look.is_empty() or b.has("cap"):      # (CapitolExterior draws the Capitol)
			continue
		var base: float = b.b
		var top: float = b.t
		if not with_collision and top - base < 6.0 and absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))) < SHED:
			continue                             # half a mile away nobody sees a garage
		var doors := InteriorBuilder.all_doors(plans[bi])
		var gable: bool = b.has("g")
		var wall_top: float = b.e if gable else top
		var floor0: float = look.floor
		var finish: Dictionary = look.finish
		var wall: Color = finish.wall
		var roof: Color = finish.roof
		# Where the lowest material of the walls (brick, stone ...) ends.
		var split: float = floor0 + (look.storey if finish.base_h < 0.0 else finish.base_h) if finish.base_h != 0.0 else -INF
		if not with_collision and split - floor0 < 1.5:
			split = -INF                         # nor the foundation
		var rings: Array = [InteriorBuilder._ring(b)]
		for hole: Array in b.i:
			rings.append(InteriorBuilder._ring({"o": hole}))
		for ri in rings.size():
			var ring: PackedVector2Array = rings[ri]
			var cnt := ring.size()
			if cnt < 3:
				continue
			var area := InteriorBuilder._signed_area(ring)
			var walls: Array = look.walls if ri == 0 else \
				Facade.layout(ring, area, look.kind, look.masonry, look.floors, look.storey, floor0, [], look.rnd, {}, bi)
			for q in cnt:
				var p0 := ring[q]
				var p1 := ring[(q + 1) % cnt]
				var e := (p1 - p0).normalized()
				# Left of travel is inside the ring when its signed area is positive.
				var outward := Vector3(e.y, 0, -e.x) if (area > 0) == (ri == 0) else Vector3(-e.y, 0, e.x)
				var gaps := InteriorBuilder.door_gaps(doors, q) if ri == 0 else []
				var spans := [[0.0, p0.distance_to(p1), -INF]]
				if ri == 0 and gaps.is_empty() and not occ.is_empty():
					# Party walls: no need to draw them where the neighbour covers them (and drawn,
					# they would show through into the neighbour's rooms).
					spans = InteriorBuilder.party_spans(occ, p0, p1, Vector2(outward.x, outward.z), bi)
				var w: Dictionary = walls[q]
				if b.has("mall"):
					# Every department store has walls of its own.
					wall_top = Mall.top(b, q)
					finish = Mall.finish(b.mall, b.mall.who[q])
					wall = finish.wall
					split = floor0 + float(finish.base_h) if with_collision else -INF
				var heights := Facade.packed_heights(wall_top - floor0, Facade.skirt(t, p0, p1, floor0) if not b.has("sky") else 0.0)
				var pieces := Facade.pieces(w, gaps, base, floor0, look.storey, wall_top)
				if ri == 0 and plans[bi].has("terraces"):
					pieces = Apartments.open_terraces(pieces, plans[bi], q, floor0)
				if Hospital.is_wing(b):
					pieces = Facade.below_roof(Hospital.open_links(pieces, plans[bi], q, floor0), look)
				if (b.has("amt") or b.has("vv") or b.has("sto") or b.has("mall") or Hospital.is_wing(b)) and spans != [[0.0, p0.distance_to(p1), -INF]]:
					# The neighbor leaves its side out too: what isn't drawn still has to stop people.
					for pc: Array in pieces:
						var a := p0 + e * float(pc[0])
						var c := p0 + e * float(pc[1])
						hidden.append_array([Vector3(a.x, pc[2], a.y), Vector3(c.x, pc[2], c.y), Vector3(c.x, pc[3], c.y),
							Vector3(a.x, pc[2], a.y), Vector3(c.x, pc[3], c.y), Vector3(a.x, pc[3], a.y)])
				for pc: Array in _visible(pieces, spans):
					var a := p0 + e * float(pc[0])
					var c := p0 + e * float(pc[1])
					var cut := clampf(split, pc[2], pc[3])
					for band in [[pc[2], cut, finish.base], [cut, pc[3], wall]] if not finish.has("bands") else TrailerParks.bands(finish.bands, pc[2], pc[3], floor0, with_collision):
						var z0: float = band[0]
						var z1: float = band[1]
						if z1 - z0 < 0.005:
							continue
						var i0 := verts.size()
						verts.append_array([Vector3(a.x, z0, a.y), Vector3(c.x, z0, c.y), Vector3(c.x, z1, c.y), Vector3(a.x, z1, a.y)])
						norms.append_array([outward, outward, outward, outward])
						cols.append_array([band[2], band[2], band[2], band[2]])
						uvs.append_array([Vector2(pc[0], z0 - floor0), Vector2(pc[1], z0 - floor0), Vector2(pc[1], z1 - floor0), Vector2(pc[0], z1 - floor0)])
						Facade.attributes(look, w, pc[4], heights, uv2s, custom)
						_add_tri(idx, verts, i0, i0 + 1, i0 + 2, outward)
						_add_tri(idx, verts, i0, i0 + 2, i0 + 3, outward)
				for cover: Array in InteriorBuilder.slot_covers(occ, p0, p1, Vector2(outward.x, outward.z), bi, spans, base, wall_top) \
						if spans.size() > 1 or spans[0][2] != -INF else []:
					var i0 := verts.size()
					var paint: Color = roof if cover[4] == Vector3.UP and not gable else wall
					for k in 4:
						verts.append(cover[k])
						norms.append(cover[4])
						cols.append(paint)
						uvs.append(Vector2(cover[k].distance_to(cover[0]) if cover[4] == Vector3.UP else (0.0 if k in [0, 3] else 0.3), cover[k].y - floor0))
						uv2s.append(Vector2(0.0, -1000.0))
						custom.append_array([look.storey, 0.0, look.id, Facade.packed_heights(800.0, 0.0)])
					_add_tri(idx, verts, i0, i0 + 1, i0 + 2, cover[4])
					_add_tri(idx, verts, i0, i0 + 2, i0 + 3, cover[4])
		if gable:
			var from := verts.size()
			if TrailerParks.is_bowed(b):
				TrailerParks.bowed_roof(b, floor0, finish.gable, roof, verts, norms, cols, uvs, uv2s, idx, with_collision)
			else:
				_gable_roof(b, floor0, finish.gable, roof, verts, norms, cols, uvs, uv2s, idx, rings if with_collision else [])
			for n in verts.size() - from:
				custom.append_array([look.storey, 0.0, look.id, Facade.packed_heights(800.0, 0.0)])
			continue
		var r: Array = b.r
		var fr := InteriorBuilder.Frame.new(rings[0])   # roofing runs along the building
		for q in range(0, r.size(), 6):
			var i0 := verts.size()
			verts.append_array([Vector3(r[q], top, r[q + 1]), Vector3(r[q + 2], top, r[q + 3]), Vector3(r[q + 4], top, r[q + 5])])
			norms.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
			cols.append_array([roof, roof, roof])
			for k in 3:
				uvs.append(fr.to_f(Vector2(r[q + k * 2], r[q + k * 2 + 1])))
			_add_tri(idx, verts, i0, i0 + 1, i0 + 2, Vector3.UP)
			if b.has("sky"):
				# Seen from the street.
				verts.append_array([Vector3(r[q], base, r[q + 1]), Vector3(r[q + 2], base, r[q + 3]), Vector3(r[q + 4], base, r[q + 5])])
				norms.append_array([Vector3.DOWN, Vector3.DOWN, Vector3.DOWN])
				cols.append_array([wall, wall, wall])
				uvs.append_array(uvs.slice(i0, i0 + 3))
				_add_tri(idx, verts, i0 + 3, i0 + 4, i0 + 5, Vector3.DOWN)
		for over: Dictionary in Mall.above(b, Vector2i(t.i, t.j)) if b.has("mall") else []:
			for w: Array in over.walls:
				var i0 := verts.size()
				var a: Vector2 = w[0]
				var c: Vector2 = w[1]
				var nrm := Vector3(w[2].x, 0, w[2].y)
				var long := a.distance_to(c)
				verts.append_array([Vector3(a.x, w[3], a.y), Vector3(c.x, w[3], c.y), Vector3(c.x, w[4], c.y), Vector3(a.x, w[4], a.y)])
				norms.append_array([nrm, nrm, nrm, nrm])
				cols.append_array([w[5], w[5], w[5], w[5]])
				uvs.append_array([Vector2(0, float(w[3]) - floor0), Vector2(long, float(w[3]) - floor0), Vector2(long, float(w[4]) - floor0), Vector2(0, float(w[4]) - floor0)])
				uv2s.append_array([Vector2(0, -long), Vector2(0, -long), Vector2(0, -long), Vector2(0, -long)])
				for n in 4:
					custom.append_array([look.storey, 0.0, look.id, Facade.packed_heights(float(w[4]) - floor0, 0.0)])
				_add_tri(idx, verts, i0, i0 + 1, i0 + 2, nrm)
				_add_tri(idx, verts, i0, i0 + 2, i0 + 3, nrm)
			for q in range(0, over.r.size(), 6):
				var i0 := verts.size()
				for n in 3:
					var p := Vector2(over.r[q + n * 2], over.r[q + n * 2 + 1])
					verts.append(Vector3(p.x, over.z, p.y))
					norms.append(Vector3.UP)
					cols.append(roof)
					uvs.append(fr.to_f(p))
				_add_tri(idx, verts, i0, i0 + 1, i0 + 2, Vector3.UP)
			uv2s.resize(verts.size())
			custom.resize(verts.size() * 4)
		uv2s.resize(verts.size())
		custom.resize(verts.size() * 4)
	if idx.is_empty():
		return [[], null]
	var solid := idx.size()
	if with_collision:
		for bi in buildings.size():
			if not looks[bi].is_empty():
				_door_frames(plans[bi], looks[bi], verts, norms, cols, uvs, uv2s, custom, idx)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_CUSTOM0] = custom
	arr[Mesh.ARRAY_INDEX] = idx
	var meshes: Array[ArrayMesh] = []
	if with_collision:
		meshes = pieces(arr, Facade.VERTEX_FLAGS)
	else:
		meshes.append(ArrayMesh.new())
		meshes[0].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Facade.VERTEX_FLAGS)
	var shape: ConcavePolygonShape3D = null
	if with_collision:
		var faces := PackedVector3Array()
		faces.resize(solid)                       # not the door frames: nobody should get caught on them
		for q in solid:
			faces[q] = verts[idx[q]]
		faces.append_array(hidden)
		shape = ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		FenceKit.cut_up(shape, faces)
	return [meshes, shape]


## The frames of a building's outside doors (InteriorBuilder.door_frame).
static func _door_frames(plan: Dictionary, look: Dictionary, verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray,
		uvs: PackedVector2Array, uv2s: PackedVector2Array, custom: PackedFloat32Array, idx: PackedInt32Array) -> void:
	var doors := InteriorBuilder.all_doors(plan)
	if plan.has("terraces"):
		doors = InteriorBuilder.leaves(plan)
	for d: Dictionary in doors:
		# Beside another door the two frames share the wall between them.
		var ends := [InteriorBuilder.CASING, InteriorBuilder.CASING]
		for o: Dictionary in doors:
			if int(o.q) == int(d.q) and not is_same(o, d) and o.floor == d.floor:
				if float(o.s) < float(d.s):
					ends[0] = clampf((float(d.s) - float(o.s) - InteriorBuilder.door_w(o)) * 0.5, 0.0, ends[0])
				else:
					ends[1] = clampf((float(o.s) - float(d.s) - InteriorBuilder.door_w(d)) * 0.5, 0.0, ends[1])
		var e := Vector3(d.e.x, 0, d.e.y)
		var inward := Vector3(d.in.x, 0, d.in.y)
		var from := Vector3(d.a.x, d.floor, d.a.y)
		var paint := InteriorBuilder.frame_paint(d, plan)
		for box: Array in InteriorBuilder.door_frame(d, ends):
			var size := Vector3(box[1] - box[0], box[3] - box[2], 0.105)
			var at := from + e * float(box[0]) + Vector3.UP * float(box[2]) - inward * 0.025
			var x := e * size.x
			var y := Vector3.UP * size.y
			var z := inward * size.z
			for side: Array in [[at, x, y, -inward], [at + z, x, y, inward], [at, z, y, -e], [at + x, z, y, e], [at, x, z, Vector3.DOWN], [at + y, x, z, Vector3.UP]]:
				var i0 := verts.size()
				var o: Vector3 = side[0]
				var a: Vector3 = side[1]
				var b: Vector3 = side[2]
				verts.append_array([o, o + a, o + a + b, o + b])
				# (Far from the corners of a wall without windows, for building.gdshader.)
				var up := float(box[2]) + 0.05
				for k in 4:
					norms.append(side[3])
					cols.append(paint)
					uvs.append(Vector2(500.0 + (a.length() if k in [1, 2] else 0.0), up + (b.length() if k > 1 else 0.0)))
					uv2s.append(Vector2(0.0, -1000.0))
					custom.append_array([look.storey, 0.0, look.id, Facade.packed_heights(800.0, 0.0)])
				_add_tri(idx, verts, i0, i0 + 1, i0 + 2, side[3])
				_add_tri(idx, verts, i0, i0 + 2, i0 + 3, side[3])


## Pieces of a wall (Facade.pieces) without what is hidden behind neighbours (party_spans).
static func _visible(pieces: Array, spans: Array) -> Array:
	if spans.size() == 1 and spans[0][2] == -INF:
		return pieces
	var out := []
	for pc: Array in pieces:
		for sp: Array in spans:
			var x0 := maxf(pc[0], sp[0])
			var x1 := minf(pc[1], sp[1])
			var z0 := maxf(pc[2], sp[2])
			if x1 - x0 > 0.005 and float(pc[3]) - z0 > 0.05:
				out.append([x0, x1, z0, pc[3], pc[4]])
	return out


const SOFFIT := Color(0.74, 0.73, 0.69, 0.0)


## Pitched roof over the footprint's bounding rectangle: two slopes along the long
## side, triangular gable walls at the short ends, and a small overhang. `rings` are the walls
## below (empty from afar): where they don't fill the rectangle, a flat ceiling closes the attic.
static func _gable_roof(b: Dictionary, base: float, wall: Color, roof: Color, verts: PackedVector3Array,
		norms: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array,
		idx: PackedInt32Array, rings: Array) -> void:
	var g: Array = b.g
	var c: Array = []
	for k in 4:
		c.append(Vector2(g[k * 2], g[k * 2 + 1]))
	if c[0].distance_to(c[1]) < c[1].distance_to(c[2]):
		c = [c[1], c[2], c[3], c[0]]
	# Now edge 0-1 (and 2-3) is a long side; 1-2 and 3-0 are the gable ends.
	var center: Vector2 = (c[0] + c[1] + c[2] + c[3]) / 4.0
	var eave: float = b.e
	var ridge: float = b.t
	var m12: Vector2 = (c[1] + c[2]) / 2.0
	var m30: Vector2 = (c[3] + c[0]) / 2.0
	# The slopes pass exactly over the top of the long walls: higher there would be a gap, lower the walls would stick out.
	var along2: Vector2 = (c[1] - c[0]).normalized()
	var across: Vector2 = (c[2] - c[1]).normalized()
	var pitch := (ridge - eave) / maxf(c[1].distance_to(c[2]) * 0.5, 0.1)
	var beyond := minf(0.32, 0.35 / maxf(pitch, 0.01))
	var over := [c[0] - along2 * 0.32 - across * beyond, c[1] + along2 * 0.32 - across * beyond,
		c[2] + along2 * 0.32 + across * beyond, c[3] - along2 * 0.32 + across * beyond]
	var om12: Vector2 = (over[1] + over[2]) / 2.0
	var om30: Vector2 = (over[3] + over[0]) / 2.0
	var low := eave - pitch * beyond
	# Gable end walls (unscaled so they meet the walls below).
	for tri in [[c[1], c[2], m12], [c[3], c[0], m30]]:
		var mid: Vector2 = (tri[0] + tri[1]) / 2.0
		var out_dir := Vector3(mid.x - center.x, 0, mid.y - center.y).normalized()
		var i0 := verts.size()
		verts.append_array([Vector3(tri[0].x, eave, tri[0].y), Vector3(tri[1].x, eave, tri[1].y), Vector3(tri[2].x, ridge, tri[2].y)])
		norms.append_array([out_dir, out_dir, out_dir])
		cols.append_array([wall, wall, wall])
		var w: float = tri[0].distance_to(tri[1])
		uvs.append_array([Vector2(0, eave - base), Vector2(w, eave - base), Vector2(w / 2, ridge - base)])
		uv2s.resize(i0)
		uv2s.append_array([Vector2(0, -w), Vector2(0, -w), Vector2(0, -w)])
		_add_tri(idx, verts, i0, i0 + 1, i0 + 2, out_dir)
	# Roof slopes.
	for quad in [[over[0], over[1], om12, om30], [over[2], over[3], om30, om12]]:
		var p0 := Vector3(quad[0].x, low, quad[0].y)
		var p1 := Vector3(quad[1].x, low, quad[1].y)
		var p2 := Vector3(quad[2].x, ridge, quad[2].y)
		var p3 := Vector3(quad[3].x, ridge, quad[3].y)
		var nrm := (p1 - p0).cross(p3 - p0).normalized()
		if nrm.y < 0:
			nrm = -nrm
		var i0 := verts.size()
		verts.append_array([p0, p1, p2, p3])
		norms.append_array([nrm, nrm, nrm, nrm])
		cols.append_array([roof, roof, roof, roof])
		var along := (p1 - p0).normalized()
		var rise := (p3 - p0) - along * (p3 - p0).dot(along)
		for p: Vector3 in [p0, p1, p2, p3]:
			uvs.append(Vector2((p - p0).dot(along), (p - p0).dot(rise.normalized())))
		_add_tri(idx, verts, i0, i0 + 1, i0 + 2, nrm)
		_add_tri(idx, verts, i0, i0 + 2, i0 + 3, nrm)
		# Underside, so the overhang isn't see-through from below.
		var j0 := verts.size()
		verts.append_array([p0, p1, p2, p3])
		norms.append_array([-nrm, -nrm, -nrm, -nrm])
		cols.append_array([SOFFIT, SOFFIT, SOFFIT, SOFFIT])
		uvs.append_array([Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1)])
		_add_tri(idx, verts, j0, j0 + 1, j0 + 2, -nrm)
		_add_tri(idx, verts, j0, j0 + 2, j0 + 3, -nrm)
	for part: PackedVector2Array in _beside_walls(c, rings):
		var tris := InteriorBuilder.triangles(part)
		for q in range(0, tris.size(), 3):
			var i0 := verts.size()
			for k in 3:
				var p := part[tris[q + k]]
				verts.append(Vector3(p.x, eave, p.y))
				norms.append(Vector3.DOWN)
				cols.append(SOFFIT)
				uvs.append(Vector2(-1, -1))
			_add_tri(idx, verts, i0, i0 + 1, i0 + 2, Vector3.DOWN)
	uv2s.resize(verts.size())


## The parts of a roof's rectangle that lie outside the walls below it, for example over a porch.
static func _beside_walls(rect: Array, rings: Array) -> Array:
	var out := []
	if rings.is_empty():
		return out
	# In two halves that meet in the middle of the walls, so no part has a hole in it.
	var walls: PackedVector2Array = rings[0]
	var along: Vector2 = (rect[1] - rect[0]).normalized()
	var least := INF
	var most := -INF
	for p in walls:
		least = minf(least, (p - rect[0]).dot(along))
		most = maxf(most, (p - rect[0]).dot(along))
	var mid := along * (least + most) * 0.5
	for half: Array in [[rect[0], rect[0] + mid, rect[3] + mid, rect[3]], [rect[0] + mid, rect[1], rect[2], rect[3] + mid]]:
		out.append_array(Geometry2D.clip_polygons(PackedVector2Array(half), walls))
	out.append_array(rings.slice(1))
	return out.filter(func(part: PackedVector2Array) -> bool: return absf(InteriorBuilder._signed_area(part)) > 0.02)


# ------------------------------------------------------------------ hay

const BALE_ROWS := 24.0         ## meters between the lines of bales, and between two in a line
const BALE_GAP := 46.0

## Round bales on fields of hay and straw, in the lines in which the baler dropped them. The trees are in Woods.
static func _bales(t: Dictionary, assets: Dictionary) -> MultiMesh:
	var n: int = t.m
	var s := TILE / n
	var lc: PackedByteArray = t.lc
	var crops: PackedByteArray = t.crops
	var kinds := [FarmData.STRAW, FarmData.BALED, FarmData.STRAW + FarmData.TURNED, FarmData.BALED + FarmData.TURNED].filter(func(k): return crops.has(k))
	if kinds.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(t.i, t.j))
	var mid := FarmData.across(t.rows, Vector2(500.0, 500.0))
	var xf := []
	for turned in 2:
		for row in range(floori((mid.x if not turned else mid.y) / BALE_ROWS) - 22, floori((mid.x if not turned else mid.y) / BALE_ROWS) + 23):
			var along := (mid.y if not turned else mid.x) - 530.0 + rng.randf() * BALE_GAP
			while along < (mid.y if not turned else mid.x) + 530.0:
				var a := (row + 0.5) * BALE_ROWS + rng.randf_range(-1.0, 1.0)
				var p := FarmData.place(t.rows, Vector2(along, a) if turned else Vector2(a, along))
				along += BALE_GAP * rng.randf_range(0.75, 1.3)
				if p.x < 1.0 or p.y < 1.0 or p.x >= TILE - 1.0 or p.y >= TILE - 1.0:
					continue
				var q := int(p.y / s) * n + int(p.x / s)
				if not crops[q] in kinds or int(crops[q] >= FarmData.TURNED) != turned or lc[q] != GroundPaint.CROP:
					continue
				var yaw := (0.0 if turned else PI * 0.5) + rng.randf_range(-0.25, 0.25)
				xf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * rng.randf_range(0.82, 1.0)), Vector3(p.x, height_at(t, p.x, p.y) - 0.12, p.y)))
	if xf.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = assets.bale
	mm.instance_count = xf.size()
	for q in xf.size():
		mm.set_instance_transform(q, xf[q])
	return mm
