class_name WorldAssets
extends RefCounted
## Shared materials and procedural meshes. Built once on the main thread.

var terrain_material: ShaderMaterial
var road_material: ShaderMaterial
var building_material: ShaderMaterial
var building_far_material: ShaderMaterial
var water_material: ShaderMaterial
var water_far_material: ShaderMaterial
var tree_material: ShaderMaterial
var sign_material: ShaderMaterial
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
	terrain_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))
	terrain_material.set_shader_parameter("layer_info", _layer_info())

	road_material = ShaderMaterial.new()
	road_material.shader = load("res://shaders/road.gdshader")
	road_material.set_shader_parameter("detail_noise", detail)
	road_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))

	building_material = ShaderMaterial.new()
	building_material.shader = load("res://shaders/building.gdshader")
	var solid := Shader.new()
	solid.code = building_material.shader.code.replace("render_mode cull_back;", "render_mode cull_back;\n#define SOLID")
	building_far_material = ShaderMaterial.new()
	building_far_material.shader = solid

	water_material = ShaderMaterial.new()
	water_material.shader = load("res://shaders/water.gdshader")
	var far := Shader.new()
	far.code = water_material.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define FAR")
	water_far_material = ShaderMaterial.new()
	water_far_material.shader = far
	for m: ShaderMaterial in [water_material, water_far_material]:
		m.set_shader_parameter("wave_normals", waves)
		m.set_shader_parameter("detail_noise", detail)

	tree_material = ShaderMaterial.new()
	tree_material.shader = load("res://shaders/tree.gdshader")
	tree_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))

	sign_material = ShaderMaterial.new()
	sign_material.shader = load("res://shaders/sign.gdshader")
	sign_material.set_shader_parameter("letters", preload("res://textures/signs.png"))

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

	FenceKit.meshes()
	RoofKit.meshes()
	shared = {
		"door": door,
		"conifer": _conifer(),
		"broadleaf": _broadleaf(),
		"bush": _bush(),
		"bale": _bale(),
		"tree_density": tree_density,
	}


var _dug: Shader
static var _dark: Array[Shader] = []
static var _furniture: ShaderMaterial
static var _furniture_shadow: ShaderMaterial
static var _mall_sign: ShaderMaterial
static var _mall_pane: ShaderMaterial
static var _mcfatface: ShaderMaterial


static func furniture_material() -> ShaderMaterial:
	if _furniture == null:
		_furniture = ShaderMaterial.new()
		_furniture.shader = load("res://shaders/furniture.gdshader")
		_furniture.set_shader_parameter("skin_color", preload("res://textures/furniture_color.jpg"))
		_furniture.set_shader_parameter("skin_relief", preload("res://textures/furniture_relief.jpg"))
		_furniture.set_shader_parameter("weed_color", preload("res://textures/weed_color.jpg"))
	return _furniture


static func mcfatface_material() -> ShaderMaterial:
	if _mcfatface == null:
		_mcfatface = ShaderMaterial.new()
		_mcfatface.shader = load("res://shaders/mcfatface.gdshader")
		_mcfatface.set_shader_parameter("skin_color", preload("res://textures/furniture_color.jpg"))
		_mcfatface.set_shader_parameter("weed_color", preload("res://textures/weed_color.jpg"))
	return _mcfatface


## The names over the stores of a mall, see MallBuilder.Quads.
static func mall_sign_material() -> ShaderMaterial:
	if _mall_sign == null:
		_mall_sign = ShaderMaterial.new()
		_mall_sign.shader = load("res://shaders/mall_sign.gdshader")
		_mall_sign.set_shader_parameter("signs", load("res://textures/mall_signs.jpg"))
	return _mall_sign


## The glass inside a mall: shop windows, railings.
static func mall_pane_material() -> ShaderMaterial:
	if _mall_pane == null:
		_mall_pane = ShaderMaterial.new()
		_mall_pane.shader = load("res://shaders/mall_pane.gdshader")
	return _mall_pane


static func furniture_shadow_material() -> ShaderMaterial:
	if _furniture_shadow == null:
		_furniture_shadow = ShaderMaterial.new()
		_furniture_shadow.shader = load("res://shaders/furniture_shadow.gdshader")
	return _furniture_shadow


## Buildings with an inside to look into or something done to their windows: (Facade.building_id,
## floors built), at most 16.
func set_open_buildings(ids: PackedVector2Array) -> void:
	ids.resize(16)
	for m: ShaderMaterial in [building_material, interior_material, glass_material]:
		m.set_shader_parameter("open_ids", ids)


## What was done to their windows, see Openings.
func set_window_states(states: Texture2D) -> void:
	for m: ShaderMaterial in [building_material, interior_material, glass_material]:
		m.set_shader_parameter("window_states", states)


func terrain_material_for(layers: Texture2D) -> ShaderMaterial:
	var m: ShaderMaterial = terrain_material.duplicate()
	m.set_shader_parameter("layers", layers)
	return m


## Have the shaders of dug ground and basements ready before they are needed: no hitch at the first shovelful.
func compile_ahead() -> void:
	dug_material_for(terrain_material)
	cellar_materials({})


## The same ground where somebody dug (see Digs).
func dug_material_for(terrain: ShaderMaterial) -> ShaderMaterial:
	if _dug == null:
		_dug = Shader.new()
		_dug.code = terrain_material.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define DUG")
	var m: ShaderMaterial = terrain.duplicate()
	m.shader = _dug
	return m


## The materials of a basement and of the furniture in it, with the lamps in Cellar.uniforms().
func cellar_materials(light: Dictionary) -> Array:
	var from := [interior_material, furniture_material()]
	if _dark.is_empty():
		for m: ShaderMaterial in from:
			var shader := Shader.new()
			shader.code = m.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define CELLAR")
			_dark.append(shader)
	var out := []
	for q in 2:
		var m: ShaderMaterial = from[q].duplicate()
		m.shader = _dark[q]
		for key: String in light:
			m.set_shader_parameter(key, light[key])
		out.append(m)
	return out


## GroundLayers.INFO as a texture: (1 / meters after which it repeats, mean lightness, has a direction,
## the share of the layer that a repeat takes).
static func _layer_info() -> ImageTexture:
	var info: Array = GroundLayers.INFO
	var im := Image.create_empty(info.size(), 1, false, Image.FORMAT_RGBAF)
	for k in info.size():
		im.set_pixel(k, 0, Color(1.0 / info[k][0], info[k][1], info[k][2], info[k][3]))
	return ImageTexture.create_from_image(im)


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
			st.set_color(Color(col.r * shade, col.g * shade, col.b * shade, col.a))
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
	var bark := Color(0.34, 0.26, 0.19, 0.5)
	var needles := Color(0.17, 0.30, 0.18)
	_add_prism(st, 0.0, 3.0, 0.25, 5, bark)
	_add_cone(st, 2.0, 10.0, 2.8, 7, needles)
	_add_cone(st, 6.0, 13.0, 2.1, 7, needles.lightened(0.04))
	_add_cone(st, 9.5, 16.0, 1.4, 7, needles.lightened(0.08))
	return _finish(st)


func _broadleaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_prism(st, 0.0, 6.0, 0.3, 5, Color(0.37, 0.31, 0.25, 0.5))
	_add_blob(st, Vector3(0, 9.5, 0), Vector3(4.2, 4.5, 4.2), Color(0.26, 0.40, 0.17), 7)
	_add_blob(st, Vector3(1.5, 11.5, 0.8), Vector3(2.8, 2.8, 2.8), Color(0.30, 0.45, 0.19), 11)
	return _finish(st)


func _bush() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_blob(st, Vector3(0, 0.8, 0), Vector3(1.4, 1.1, 1.4), Color(0.31, 0.41, 0.19), 3)
	return _finish(st)


## A round hay bale lying on its side.
func _bale() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var straw := Color(0.70, 0.58, 0.33, 0.2)
	for q in 12:
		var a := TAU * q / 12.0
		var b := TAU * (q + 1) / 12.0
		var p0 := Vector3(-0.75, 0.95 + sin(a) * 0.8, cos(a) * 0.8)
		var p1 := Vector3(-0.75, 0.95 + sin(b) * 0.8, cos(b) * 0.8)
		var over := Vector3(1.5, 0, 0)
		st.set_color(straw)
		for v: Vector3 in [p0, p0 + over, p1, p1, p0 + over, p1 + over]:
			st.add_vertex(v)
		st.set_color(Color(0.60, 0.50, 0.29, 0.2))
		for v: Vector3 in [Vector3(-0.75, 0.95, 0), p0, p1, Vector3(0.75, 0.95, 0), p1 + over, p0 + over]:
			st.add_vertex(v)
	return _finish(st)
