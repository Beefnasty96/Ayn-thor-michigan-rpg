extends SceneTree
## Road signs, traffic lights, exit signs, house numbers and the names over shop doors of some tiles, for SignTests.cs. See golden.ps1.
## On the way to them only what the Unity version has too (see outside.gd).

const TILES := [Vector2i(529, 467), Vector2i(528, 468), Vector2i(530, 467), Vector2i(528, 466), Vector2i(532, 470)]
const FLAT := [Vector2i(743, 203), Vector2i(741, 202)]                 ## tiles that don't come with the game: their signs on level ground, for the exits of freeways

var tools: GDScript


func _normals(meshes: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for m: ArrayMesh in meshes:
		var s := [0.0, 0.0, 0.0, 0.0]
		for n: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
			s[0] += n.x
			s[1] += n.y
			s[2] += n.z
			s[3] += absf(n.x) + 2.0 * absf(n.z)
		for e in 4:
			out.append(s[e] / m.surface_get_array_len(0))
	return out


func _street(out: PackedByteArray, t: Dictionary, occ: Dictionary) -> void:
	var made := StreetSigns.build(t, occ)
	for some: Array in [made.get("signs", []), made.get("plates", [])]:
		tools.put(out, tools.sums(some))
		tools.put(out, _normals(some))
	var list := PackedFloat32Array()
	if made.has("shape"):
		for p: Vector3 in made.shape.get_faces():
			list.append_array([p.x, p.y, p.z])
	tools.put(out, list)


## The boxes of the letters of a name, as Label3D._shape() and _generate_glyph_surfaces() lay them: left, top, width, height in meters.
func _letters(text: String) -> PackedFloat32Array:
	const PIXEL := 0.00635
	var ts := TextServerManager.get_primary_interface()
	var line := ts.create_shaped_text()
	ts.shaped_text_add_string(line, text, ThemeDB.fallback_font.get_rids(), 40, ThemeDB.fallback_font.get_opentype_features())
	ts.shaped_text_shape(line)
	var big := ts.shaped_text_get_size(line)
	var out := PackedFloat32Array()
	for outline: int in [9, 0]:
		var pen := Vector2(-ts.shaped_text_get_width(line) * 0.5, big.y * 0.5 - ts.shaped_text_get_ascent(line))
		for g: Dictionary in ts.shaped_text_get_glyphs(line):
			var size := Vector2i(40, outline)
			ts.font_render_glyph(g.font_rid, size, g.index)
			var off := ts.font_get_glyph_offset(g.font_rid, size, g.index)
			var box := ts.font_get_glyph_size(g.font_rid, size, g.index)
			if box.x >= 1.0 and ts.font_get_glyph_texture_idx(g.font_rid, size, g.index) >= 0:
				out.append_array([(pen.x + off.x + g.offset.x) * PIXEL, (pen.y - off.y - g.offset.y) * PIXEL, box.x * PIXEL, box.y * PIXEL])
			pen.x += g.advance
	ts.free_rid(line)
	return out


func _init() -> void:
	tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var cat: MapCatalog = tools.catalog()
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
		var looks := []
		for bi in buildings.size():
			looks.append(Facade.plan(buildings[bi], t, plans[bi], bi, occ))
		var out := PackedByteArray()
		_street(out, t, occ)
		var numbers := AddressPlates.build(t, plans, looks, occ, grid)
		tools.put(out, tools.sums(numbers))
		tools.put(out, _normals(numbers))
		var names := MapTileBuilder._signs(plans)
		var many := 0
		for s: Dictionary in names:
			# As WorldStreamer._add_sign().
			var text := String(s.text).strip_edges()
			if text == "":
				continue
			if text.length() > 28:
				text = text.substr(0, 27) + "…"
			var d: Dictionary = s.door
			var away := Vector3(-d.in.x, 0, -d.in.y)
			var at := Vector3(d.c.x, float(d.floor) + InteriorBuilder.DOOR_H + 0.42, d.c.y) + away * 0.06
			var list := PackedFloat32Array([at.x, at.y, at.z, away.x, away.z])
			list.append_array(_letters(text))
			tools.put(out, list)
			many += 1
		tools.put(out, PackedFloat32Array([-1.0]))
		tools.save(out, "signs_%d_%d.bytes" % [k.x, k.y])
		var data := StreetSigns.read(k.x, k.y)
		print("%d_%d: %d posts, %d junctions with lights, %d exits, numbers on %d buildings, %d names" % [k.x, k.y, data.posts.size(), data.lights.size(), data.exits.size(), AddressPlates.by_building(t, occ).size(), many])
	for k: Vector2i in FLAT:
		var out := PackedByteArray()
		_street(out, MapTileBuilder.water_tile(k.x, k.y, 200.0), InteriorBuilder.building_grid([]))
		tools.save(out, "signs_%d_%d.bytes" % [k.x, k.y])
		print("%d_%d: %d exits" % [k.x, k.y, StreetSigns.read(k.x, k.y).exits.size()])
	cat.free()
	print("GOLDEN signs ok")
	quit()
