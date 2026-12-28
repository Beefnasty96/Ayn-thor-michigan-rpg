class_name WorldAssets
extends RefCounted
## Shared materials and procedural meshes. Built once on the main thread.

var terrain_material: ShaderMaterial
var road_material: ShaderMaterial
var building_material: ShaderMaterial
var building_far_material: ShaderMaterial
var water_material: ShaderMaterial
var water_far_material: ShaderMaterial
var bale_material: ShaderMaterial
var sign_material: ShaderMaterial
var interior_material: ShaderMaterial
var glass_material: ShaderMaterial
## Passed to MapTileBuilder.build() on worker threads (read-only there).
var shared := {}


func _init() -> void:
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

	bale_material = ShaderMaterial.new()
	bale_material.shader = load("res://shaders/bale.gdshader")
	bale_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))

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
	door.size = InteriorBuilder.LEAF
	door.material = door_material

	FenceKit.meshes()
	RoofKit.meshes()
	TrimKit.meshes()
	Woods.prepare()
	shared = {
		"door": door,
		"bale": _bale(),
	}


var _dug: Shader
static var _dark: Array[Shader] = []
static var _furniture: ShaderMaterial
static var _furniture_shadow: ShaderMaterial
static var _mall_sign: ShaderMaterial
static var _mall_pane: ShaderMaterial
static var _stadium: Array[ShaderMaterial] = []
static var _stadium_shaders := {}
static var _stadium_sign: ShaderMaterial
static var _net: ShaderMaterial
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


## Stadiums: walls and seats, in the sun or by their own lamps.
static func stadium_material(indoor: bool) -> ShaderMaterial:
	if _stadium.is_empty():
		for inside in [false, true]:
			var m := ShaderMaterial.new()
			m.shader = _stadium_shader("stadium", inside)
			m.set_shader_parameter("surface_color", preload("res://textures/surfaces_color.jpg"))
			m.set_shader_parameter("surface_relief", preload("res://textures/surfaces_relief.jpg"))
			_stadium.append(m)
	return _stadium[1 if indoor else 0]


static func _stadium_shader(name_: String, indoor: bool) -> Shader:
	var key := name_ + ("_in" if indoor else "")
	if not _stadium_shaders.has(key):
		var shader: Shader = load("res://shaders/%s.gdshader" % name_)
		if indoor:
			var other := Shader.new()
			other.code = shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define INDOOR")
			shader = other
		_stadium_shaders[key] = shader
	return _stadium_shaders[key]


## What they play on: `look` holds the uniforms of field.gdshader.
static func field_material(look: Dictionary, indoor: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _stadium_shader("field", indoor)
	m.set_shader_parameter("surface_color", preload("res://textures/surfaces_color.jpg"))
	m.set_shader_parameter("surface_relief", preload("res://textures/surfaces_relief.jpg"))
	m.set_shader_parameter("signs", load("res://textures/stadium_signs.jpg"))
	for key: String in look:
		m.set_shader_parameter(key, look[key])
	return m


static func stadium_sign_material() -> ShaderMaterial:
	if _stadium_sign == null:
		_stadium_sign = ShaderMaterial.new()
		_stadium_sign.shader = load("res://shaders/mall_sign.gdshader")
		_stadium_sign.set_shader_parameter("signs", load("res://textures/stadium_signs.jpg"))
	return _stadium_sign


static func net_material() -> ShaderMaterial:
	if _net == null:
		_net = ShaderMaterial.new()
		_net.shader = load("res://shaders/net.gdshader")
	return _net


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
	st.generate_normals()
	st.set_material(bale_material)
	return st.commit()
