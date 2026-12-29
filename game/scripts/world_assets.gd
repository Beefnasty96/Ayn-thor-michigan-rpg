class_name WorldAssets
extends RefCounted
## Shared materials and procedural meshes. Built once on the main thread.

var terrain_material: ShaderMaterial
var terrain_far_material: ShaderMaterial
var road_material: ShaderMaterial
var yard_material: ShaderMaterial        ## driveways, sidewalks, walks and beds
var building_material: ShaderMaterial
var building_far_material: ShaderMaterial
var water_material: ShaderMaterial
var water_far_material: ShaderMaterial
var bale_material: ShaderMaterial
var field_material: ShaderMaterial
var sign_material: ShaderMaterial
var interior_material: ShaderMaterial
var glass_material: ShaderMaterial
var detail_noise: NoiseTexture2D         ## for boats and what they leave on the water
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
	detail_noise = detail

	terrain_material = ShaderMaterial.new()
	terrain_material.shader = load("res://shaders/terrain.gdshader")
	terrain_material.set_shader_parameter("detail_noise", detail)
	terrain_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))

	var distant := Shader.new()
	distant.code = terrain_material.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define DISTANT")
	terrain_far_material = terrain_material.duplicate()
	terrain_far_material.shader = distant

	road_material = ShaderMaterial.new()
	road_material.shader = load("res://shaders/road.gdshader")
	road_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))
	yard_material = ShaderMaterial.new()
	yard_material.shader = load("res://shaders/yard_ground.gdshader")
	yard_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))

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

	bale_material = ShaderMaterial.new()
	bale_material.shader = load("res://shaders/bale.gdshader")

	field_material = ShaderMaterial.new()
	field_material.shader = load("res://shaders/field_tops.gdshader")
	field_material.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))
	field_material.set_shader_parameter("detail_noise", detail)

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
		m.set_shader_parameter("surface_color", preload("res://textures/surfaces_color.webp"))

	var door := BoxMesh.new()
	door.size = InteriorBuilder.LEAF
	door.material = door_material

	FenceKit.meshes()
	RoofKit.meshes()
	TrimKit.meshes()
	BoardwalkKit.prepare()
	_boulder = ShaderMaterial.new()
	_boulder.shader = load("res://shaders/boulder.gdshader")
	_boulder.set_shader_parameter("ground_color", preload("res://textures/ground.jpg"))
	_boulder.set_shader_parameter("detail_noise", detail)
	Wilds.prepare()
	Caves.prepare()
	_cave_look = [preload("res://textures/ground.jpg"), detail]
	YardKit.meshes()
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
static var _loose: ShaderMaterial
static var _camp: ShaderMaterial
static var _boulder: ShaderMaterial
static var _camp_room: ShaderMaterial
static var _cave_look := []
static var _cave_things: Shader
static var _capitol: Array[ShaderMaterial] = []
static var _roofed: ShaderMaterial


static func furniture_material() -> ShaderMaterial:
	if _furniture == null:
		_furniture = ShaderMaterial.new()
		_furniture.shader = load("res://shaders/furniture.gdshader")
		_furniture.set_shader_parameter("skin_color", preload("res://textures/furniture_color.webp"))
		_furniture.set_shader_parameter("weed_color", preload("res://textures/weed_color.jpg"))
	return _furniture


## The same for small things out in the open, see Laid.
static func loose_material() -> ShaderMaterial:
	if _loose == null:
		_loose = furniture_material().duplicate()
		_loose.shader = Shader.new()
		_loose.shader.code = furniture_material().shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define LOOSE")
	return _loose


static func mcfatface_material() -> ShaderMaterial:
	if _mcfatface == null:
		_mcfatface = ShaderMaterial.new()
		_mcfatface.shader = load("res://shaders/mcfatface.gdshader")
		_mcfatface.set_shader_parameter("skin_color", preload("res://textures/furniture_color.webp"))
		_mcfatface.set_shader_parameter("weed_color", preload("res://textures/weed_color.jpg"))
	return _mcfatface


## The same for what stands on campgrounds: every face shows only from its front. So window panes that are drawn from
## outside only are dark glass from there and clear from inside (CampKit.wall).
static func camp_material() -> ShaderMaterial:
	if _camp == null:
		_camp = mcfatface_material().duplicate()
		_camp.shader = Shader.new()
		_camp.shader.code = mcfatface_material().shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define ONE_SIDED")
	return _camp


static func boulder_material() -> ShaderMaterial:
	return _boulder


## And for the inside of campers, tents and cabins.
static func camp_room_material() -> ShaderMaterial:
	if _camp_room == null:
		_camp_room = mcfatface_material().duplicate()
		_camp_room.shader = Shader.new()
		_camp_room.shader.code = mcfatface_material().shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define CAMP_ROOM")
	return _camp_room


## A cave's walls, what stands in it and its pool, each lit by what comes in through its mouth and what glows in it.
static func cave_materials(c: Dictionary) -> Array[ShaderMaterial]:
	if _cave_things == null:
		_cave_things = Shader.new()
		_cave_things.code = mcfatface_material().shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define CAVE")
	var walls := ShaderMaterial.new()
	walls.shader = load("res://shaders/cave.gdshader")
	walls.set_shader_parameter("ground_color", _cave_look[0])
	walls.set_shader_parameter("detail_noise", _cave_look[1])
	var things: ShaderMaterial = mcfatface_material().duplicate()
	things.shader = _cave_things
	var pool := ShaderMaterial.new()
	pool.shader = load("res://shaders/cave_pool.gdshader")
	var glow := PackedVector4Array()
	var color := PackedVector3Array()
	glow.resize(4)
	color.resize(4)
	for q in mini(c.glow.size(), 4):
		var p: Vector3 = c.glow[q][0]
		var paint: Color = c.glow[q][1]
		glow[q] = Vector4(p.x, p.y, p.z, paint.a)
		color[q] = Vector3(paint.r, paint.g, paint.b)
	for m: ShaderMaterial in [walls, things, pool]:
		m.set_shader_parameter("cave_mouth", Vector3(c.p.x, float(c.z) + 1.6, c.p.y))
		m.set_shader_parameter("cave_glow", glow)
		m.set_shader_parameter("cave_color", color)
	if c.pool != null:
		pool.set_shader_parameter("day", Caves.day_at(Caves.from_mouth(c, Vector3(c.pool[0].x, float(c.pool[2]) + 0.5, c.pool[0].y))))
	return [walls, things, pool]


## The same under the roof of a barn, where the sky doesn't shine.
static func roofed_material() -> ShaderMaterial:
	if _roofed == null:
		_roofed = mcfatface_material().duplicate()
		_roofed.shader = Shader.new()
		_roofed.shader.code = mcfatface_material().shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define ROOFED")
	return _roofed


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


## The State Capitol: from outside, inside, and its windows.
static func capitol_materials() -> Array[ShaderMaterial]:
	if _capitol.is_empty():
		var outside := ShaderMaterial.new()
		outside.shader = load("res://shaders/capitol.gdshader")
		var shader := Shader.new()
		shader.code = outside.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define CAPITOL_INSIDE")
		var inside := ShaderMaterial.new()
		inside.shader = shader
		for m: ShaderMaterial in [outside, inside]:
			m.set_shader_parameter("surface_color", load("res://textures/surfaces_color.webp"))
			m.set_shader_parameter("pictures", load("res://textures/capitol.jpg"))
		var glass := ShaderMaterial.new()
		glass.shader = load("res://shaders/capitol_glass.gdshader")
		_capitol = [outside, inside, glass]
	return _capitol


## Stadiums: walls and seats, in the sun or by their own lamps.
static func stadium_material(indoor: bool) -> ShaderMaterial:
	if _stadium.is_empty():
		for inside in [false, true]:
			var m := ShaderMaterial.new()
			m.shader = _stadium_shader("stadium", inside)
			m.set_shader_parameter("surface_color", preload("res://textures/surfaces_color.webp"))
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
static func pitch_material(look: Dictionary, indoor: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _stadium_shader("field", indoor)
	m.set_shader_parameter("surface_color", preload("res://textures/surfaces_color.webp"))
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


## `rows`: which way the fields of the tile lie, see FarmData.across().
func terrain_material_for(layers: Texture2D, rows: Vector4, near := true) -> ShaderMaterial:
	var m: ShaderMaterial = (terrain_material if near else terrain_far_material).duplicate()
	m.set_shader_parameter("layers", layers)
	m.set_shader_parameter("rows", rows)
	return m


## Have the shaders of dug ground and basements ready before they are needed: no hitch at the first shovelful.
func compile_ahead() -> void:
	dug_material_for(terrain_material)
	cellar_materials({})
	roofed_material()
	loose_material()
	camp_material()
	camp_room_material()
	furniture_shadow_material()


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
