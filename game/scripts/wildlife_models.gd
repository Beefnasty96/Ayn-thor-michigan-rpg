class_name WildlifeModels
extends RefCounted
## The animals as made by tools/wildlife: their meshes, their moves, and where their bones are at any moment.

const FILE := "res://data/wildlife"
const FULL := AABB(Vector3(-3000, -500, -3000), Vector3(6000, 1500, 6000))

static var all: Array = []               ## as in wildlife.json
static var by_key := {}                  ## "doe" -> its number
static var _raw: PackedByteArray
static var _meshes: Array = []
static var _materials: Array = []


## Before anything else; takes some 15 ms.
static func load_all() -> void:
	if not all.is_empty():
		return
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json"))
	_raw = FileAccess.get_file_as_bytes(FILE + ".bin").decompress(int(info.bytes), FileAccess.COMPRESSION_DEFLATE)
	for n in info.animals.size():
		var a: Dictionary = info.animals[n]
		for key: String in ["bones", "verts", "tris", "rows", "at", "size"]:
			a[key] = int(a[key])
		a["n"] = n
		a["box"] = _box(a.box)
		a["lies"] = _box(a.lies)
		for h: Array in a.hits:
			h[0] = int(h[0])
		a["moves"] = int(a.at) + a.verts * (12 + 12 + 16 + 16) + a.tris * 12
		by_key[a.key] = n
	_meshes.resize(info.animals.size())
	_materials.resize(info.animals.size())
	all = info.animals


static func _box(b: Array) -> AABB:
	return AABB(Vector3(b[0], b[1], b[2]), Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2]))


static func mesh(n: int) -> ArrayMesh:
	if _meshes[n] == null:
		var a: Dictionary = all[n]
		var p: int = a.at
		var v: int = a.verts
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _raw.slice(p, p + v * 12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = _raw.slice(p + v * 12, p + v * 24).to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = _raw.slice(p + v * 24, p + v * 40).to_color_array()
		arrays[Mesh.ARRAY_CUSTOM0] = _raw.slice(p + v * 40, p + v * 56).to_float32_array()
		arrays[Mesh.ARRAY_INDEX] = _raw.slice(p + v * 56, p + v * 56 + a.tris * 12).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_meshes[n] = m
	return _meshes[n]


static func material(n: int) -> ShaderMaterial:
	if _materials[n] == null:
		var a: Dictionary = all[n]
		var wide: int = a.bones * 3
		var im := Image.create_from_data(wide, a.rows, false, Image.FORMAT_RGBAH, _raw.slice(a.moves, a.moves + wide * a.rows * 8))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/wildlife.gdshader")
		m.set_shader_parameter("moves", ImageTexture.create_from_image(im))
		_materials[n] = m
	return _materials[n]


## Draws up to `most` of one kind. Its instances are places in the world (scaled by "scale") with the numbers of the shader.
static func crowd(n: int, most: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh(n)
	mm.instance_count = most
	mm.visible_instance_count = 0
	mm.custom_aabb = FULL
	var g := MultiMeshInstance3D.new()
	g.name = String(all[n].key).capitalize().replace(" ", "")
	g.multimesh = mm
	g.material_override = material(n)
	g.visible = false
	return g


## Where a bone is in one row of the moves (without what lies between two frames): from the body as modeled to how it is now.
static func bone(a: Dictionary, row: int, b: int) -> Transform3D:
	var p: int = a.moves + (row * a.bones * 3 + b * 3) * 8
	var x := Vector4(_raw.decode_half(p), _raw.decode_half(p + 2), _raw.decode_half(p + 4), _raw.decode_half(p + 6))
	var y := Vector4(_raw.decode_half(p + 8), _raw.decode_half(p + 10), _raw.decode_half(p + 12), _raw.decode_half(p + 14))
	var z := Vector4(_raw.decode_half(p + 16), _raw.decode_half(p + 18), _raw.decode_half(p + 20), _raw.decode_half(p + 22))
	return Transform3D(Vector3(x.x, y.x, z.x), Vector3(x.y, y.y, z.y), Vector3(x.z, y.z, z.z), Vector3(x.w, y.w, z.w))
