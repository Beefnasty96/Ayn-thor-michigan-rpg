class_name WorldAssets
extends RefCounted
## Shared materials and procedural meshes. Built once on the main thread.

var terrain_material: ShaderMaterial
var road_material: ShaderMaterial
var building_material: ShaderMaterial
var building_far_material: ShaderMaterial
var water_material: ShaderMaterial
var tree_material: StandardMaterial3D
var interior_material: ShaderMaterial
var glass_material: ShaderMaterial
## Passed to MapTileBuilder.build() on worker threads (read-only there).
var shared := {}


func _init(tree_density: float) -> void:
	var detail := NoiseTexture2D.new()
	detail.seamless = true
	detail.width = 256
	detail.height = 256
	detail.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 4
	detail.noise = fn

	var waves := NoiseTexture2D.new()
	waves.seamless = true
	waves.as_normal_map = true
	waves.bump_strength = 4.0
	waves.width = 256
	waves.height = 256
	waves.generate_mipmaps = true
	var wn := FastNoiseLite.new()
	wn.frequency = 0.03
	wn.fractal_octaves = 3
	waves.noise = wn

	terrain_material = ShaderMaterial.new()
	terrain_material.shader = load("res://shaders/terrain.gdshader")
	terrain_material.set_shader_parameter("detail_noise", detail)

	road_material = ShaderMaterial.new()
	road_material.shader = load("res://shaders/road.gdshader")
	road_material.set_shader_parameter("detail_noise", detail)

	building_material = ShaderMaterial.new()
	building_material.shader = load("res://shaders/building.gdshader")
	var solid := Shader.new()
	solid.code = building_material.shader.code.replace("render_mode cull_back;", "render_mode cull_back;\n#define SOLID")
	building_far_material = ShaderMaterial.new()
	building_far_material.shader = solid

	water_material = ShaderMaterial.new()
	water_material.shader = load("res://shaders/water.gdshader")
	water_material.set_shader_parameter("wave_normals", waves)

	tree_material = StandardMaterial3D.new()
	tree_material.vertex_color_use_as_albedo = true
	tree_material.vertex_color_is_srgb = true
	tree_material.roughness = 1.0

	interior_material = ShaderMaterial.new()
	interior_material.shader = load("res://shaders/interior.gdshader")

	glass_material = ShaderMaterial.new()
	glass_material.shader = load("res://shaders/window_glass.gdshader")
	set_open_buildings(PackedVector2Array())

	var door_material := ShaderMaterial.new()
	door_material.shader = load("res://shaders/door.gdshader")
	for m: ShaderMaterial in [building_material, building_far_material, interior_material, door_material]:
		m.set_shader_parameter("surface_color", preload("res://textures/surfaces_color.jpg"))
		m.set_shader_parameter("surface_relief", preload("res://textures/surfaces_relief.jpg"))

	var door := BoxMesh.new()
	door.size = Vector3(InteriorBuilder.DOOR_W - 0.04, InteriorBuilder.DOOR_H - 0.02, 0.05)
	door.material = door_material

	shared = {
		"door": door,
		"conifer": _conifer(),
		"broadleaf": _broadleaf(),
		"bush": _bush(),
		"tree_density": tree_density,
	}


## Buildings with an inside to look into: (Facade.building_id, floors built), at most 16.
func set_open_buildings(ids: PackedVector2Array) -> void:
	ids.resize(16)
	building_material.set_shader_parameter("open_ids", ids)


func terrain_material_for(landcover: Texture2D) -> ShaderMaterial:
	var m: ShaderMaterial = terrain_material.duplicate()
	m.set_shader_parameter("landcover", landcover)
	return m


# ------------------------------------------------------------ procedural plants

static func _add_cone(st: SurfaceTool, y0: float, y1: float, r: float, sides: int, col: Color) -> void:
	st.set_color(col)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
		var tip := Vector3(0, y1, 0)
		# Godot front faces are clockwise as seen from outside.
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(tip)
		# Underside so the cone looks solid from below.
		st.add_vertex(p1)
		st.add_vertex(p0)
		st.add_vertex(Vector3(0, y0, 0))


static func _add_prism(st: SurfaceTool, y0: float, y1: float, r: float, sides: int, col: Color) -> void:
	st.set_color(col)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var b0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
		var b1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
		var t0 := b0 + Vector3(0, y1 - y0, 0)
		var t1 := b1 + Vector3(0, y1 - y0, 0)
		st.add_vertex(b0)
		st.add_vertex(b1)
		st.add_vertex(t0)
		st.add_vertex(b1)
		st.add_vertex(t1)
		st.add_vertex(t0)


static func _add_blob(st: SurfaceTool, center: Vector3, radius: Vector3, col: Color, seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var rings := 4
	var segs := 6
	var pts := []
	for ri in rings + 1:
		var lat := PI * ri / rings
		var row := []
		for si in segs:
			var lon := TAU * si / segs
			var j := rng.randf_range(0.85, 1.15) if ri > 0 and ri < rings else 1.0
			row.append(center + Vector3(sin(lat) * cos(lon) * radius.x, cos(lat) * radius.y, sin(lat) * sin(lon) * radius.z) * j)
		pts.append(row)
	for ri in rings:
		for si in segs:
			var sn := (si + 1) % segs
			var shade := lerpf(1.1, 0.75, float(ri) / rings)
			st.set_color(Color(col.r * shade, col.g * shade, col.b * shade))
			st.add_vertex(pts[ri][si])
			st.add_vertex(pts[ri + 1][si])
			st.add_vertex(pts[ri][sn])
			st.add_vertex(pts[ri][sn])
			st.add_vertex(pts[ri + 1][si])
			st.add_vertex(pts[ri + 1][sn])


func _finish(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.set_material(tree_material)
	return st.commit()


func _conifer() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.30, 0.22, 0.15)
	var needles := Color(0.10, 0.20, 0.12)
	_add_prism(st, 0.0, 3.0, 0.25, 5, bark)
	_add_cone(st, 2.0, 10.0, 2.8, 7, needles)
	_add_cone(st, 6.0, 13.0, 2.1, 7, needles * 1.1)
	_add_cone(st, 9.5, 16.0, 1.4, 7, needles * 1.2)
	return _finish(st)


func _broadleaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_prism(st, 0.0, 6.0, 0.3, 5, Color(0.33, 0.26, 0.19))
	_add_blob(st, Vector3(0, 9.5, 0), Vector3(4.2, 4.5, 4.2), Color(0.16, 0.27, 0.11), 7)
	_add_blob(st, Vector3(1.5, 11.5, 0.8), Vector3(2.8, 2.8, 2.8), Color(0.19, 0.31, 0.13), 11)
	return _finish(st)


func _bush() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_blob(st, Vector3(0, 0.8, 0), Vector3(1.4, 1.1, 1.4), Color(0.22, 0.28, 0.13), 3)
	return _finish(st)
