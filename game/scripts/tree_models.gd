class_name TreeModels
extends RefCounted
## The trees and shrubs of Michigan: 155 species with several models each, made by tools/trees. On disk a model is
## its trunk, its limbs and its branch tips; the triangles are worked out when somebody comes near. Farther
## away a tree is a picture on a single strip (Woods, tree_far.gdshader).
## Safe on worker threads once load_all() has run.

const FAR_COLUMNS := 16
const FAR_ROWS := 10
const BARK_METERS := 1.6256             ## what a bark texture shows
const ROWS := [0.0, 0.45, 1.0]          ## the edges of a branch tip, see tools/trees/solid.py
const KEEP := 260                       ## meshes that stay ready

static var species: Array = []          ## as in game/data/trees.json, with "stand", "open": their models by kind
static var by_key := {}                 ## key -> number of the species
static var communities: Array = []
static var regions: Array = []
static var count := 0
## Per model.
static var of := PackedInt32Array()             ## species
static var stands := PackedByteArray()          ## 1: grew up between other trees
static var height := PackedFloat32Array()
static var half := PackedFloat32Array()         ## half the width of its far picture, in meters
static var low := PackedFloat32Array()          ## and where that begins and ends
static var top := PackedFloat32Array()
static var strips := PackedVector2Array()       ## how wide the strip is at four heights, packed for tree_far.gdshader
static var _raw: PackedByteArray
static var _at := PackedInt32Array()
static var _meshes := {}                        ## model -> ArrayMesh, the last used one last
static var _mutex := Mutex.new()

static var leaf_material: ShaderMaterial
static var bark_material: ShaderMaterial
static var far_material: ShaderMaterial


static func load_all() -> void:
	if count > 0:
		return
	_raw = FileAccess.get_file_as_bytes("res://data/trees.bin")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trees.json"))
	species = info.species
	communities = info.communities
	regions = info.regions
	for n in species.size():
		by_key[species[n].key] = n
		species[n]["stand"] = PackedInt32Array()
		species[n]["open"] = PackedInt32Array()
	count = _raw.decode_u32(4)
	for k in count:
		var p := _raw.decode_u32(8 + 4 * k)
		_at.append(p)
		of.append(_raw[p])
		stands.append(_raw[p + 1])
		height.append(_raw.decode_float(p + 6))
		half.append(_raw.decode_float(p + 26))
		low.append(_raw.decode_float(p + 30))
		top.append(_raw.decode_float(p + 34))
		# Two widths of four bits each per number: exact also where the renderer keeps 16 bit numbers.
		var w := []
		for q in 4:
			w.append(mini(15, ceili(_raw[p + 38 + q] / 17.0)))
		strips.append(Vector2(w[0] * 16 + w[1], w[2] * 16 + w[3]))
		species[_raw[p]]["stand" if _raw[p + 1] == 1 else "open"].append(k)
	leaf_material = ShaderMaterial.new()
	leaf_material.shader = load("res://shaders/tree_leaves.gdshader")
	leaf_material.set_shader_parameter("leaves", load("res://textures/tree_leaves.webp"))
	bark_material = ShaderMaterial.new()
	bark_material.shader = load("res://shaders/tree_bark.gdshader")
	bark_material.set_shader_parameter("bark", load("res://textures/tree_bark.jpg"))
	far_material = ShaderMaterial.new()
	far_material.shader = load("res://shaders/tree_far.gdshader")
	far_material.set_shader_parameter("pictures", load("res://textures/tree_far.webp"))


## The strip every far tree is drawn on: x -1 to 1, y 0 to 1. The shader makes it as wide as the tree.
static func far_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for q in 4:
		v.append(Vector3(-1, q / 3.0, 0))
		v.append(Vector3(1, q / 3.0, 0))
	for q in 3:
		idx.append_array([q * 2, q * 2 + 2, q * 2 + 1, q * 2 + 1, q * 2 + 2, q * 2 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1, 2))      # it turns to the camera
	m.surface_set_material(0, far_material)
	return m


## The mesh of a model if it is ready.
static func ready_mesh(k: int) -> ArrayMesh:
	_mutex.lock()
	var m: ArrayMesh = _meshes.get(k)
	if m != null:
		_meshes.erase(k)
		_meshes[k] = m
	_mutex.unlock()
	return m


static func mesh(k: int) -> ArrayMesh:
	var m := ready_mesh(k)
	if m == null:
		m = _build(k)
		_mutex.lock()
		_meshes[k] = m
		if _meshes.size() > KEEP:
			_meshes.erase(_meshes.keys()[0])
		_mutex.unlock()
	return m


static func _build(k: int) -> ArrayMesh:
	var raw := _raw
	var p := _at[k]
	var sp: Dictionary = species[raw[p]]
	var tubes := raw.decode_u16(p + 2)
	var cards := raw.decode_u16(p + 4)
	var tall := raw.decode_float(p + 6)
	var middle := raw.decode_float(p + 14)
	var round_ := raw.decode_float(p + 18)
	var up := raw.decode_float(p + 22)
	p += 42
	var out := ArrayMesh.new()
	# Wood. COLOR = the tint of the bark, UV2.x = which bark.
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for _t in tubes:
		var sides := raw[p]
		var rings := raw[p + 1]
		p += 2
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for _r in rings:
			pts.append(Vector3(raw.decode_s16(p), raw.decode_s16(p + 2), raw.decode_s16(p + 4)) / 800.0)
			rad.append(raw.decode_u16(p + 6) / 20000.0)
			p += 8
		# Half repeats around it, so that the seam is hardly seen.
		var turns := maxf(1.0, roundf(2.0 * TAU * rad[0] / BARK_METERS)) / 2.0
		var first := pts[1] - pts[0]
		var ref := Vector3.RIGHT if absf(first.normalized().x) < 0.8 else Vector3.BACK
		var along := 0.0
		for q in rings:
			var d := (pts[mini(q + 1, rings - 1)] - pts[maxi(q - 1, 0)]).normalized()
			var a := d.cross(ref).normalized()
			var b := d.cross(a)
			if q > 0:
				along += pts[q].distance_to(pts[q - 1]) / BARK_METERS
			for s in sides + 1:
				var ang := TAU * s / sides
				var nn := a * cos(ang) + b * sin(ang)
				if q < rings - 1:
					var i := v.size()
					idx.append_array([i, i + 1, i + sides + 1, i + 1, i + sides + 2, i + sides + 1])
					if s == sides:
						idx.resize(idx.size() - 6)
				v.append(pts[q] + nn * rad[q])
				n.append(nn)
				uv.append(Vector2(turns * s / sides, -along))
	var c := PackedColorArray()
	c.resize(v.size())
	c.fill(Color(sp.tint[0] * 0.5, sp.tint[1] * 0.5, sp.tint[2] * 0.5, 1.0))
	var uv2 := PackedVector2Array()
	uv2.resize(v.size())
	uv2.fill(Vector2(sp.bark, 0))
	_surface(out, v, n, uv, uv2, c, idx, bark_material)
	if cards == 0:
		return out
	# Branch tips. COLOR.r = how light it is there, .g = how far it moves in the wind, .b = when; UV2.x = which picture.
	v = PackedVector3Array()
	n = PackedVector3Array()
	uv = PackedVector2Array()
	uv2 = PackedVector2Array()
	c = PackedColorArray()
	idx = PackedInt32Array()
	var layer := raw[_at[k]] * 2
	for _c in cards:
		var foot := Vector3(raw.decode_s16(p), raw.decode_s16(p + 2), raw.decode_s16(p + 4)) / 800.0
		var way := Vector3(raw.decode_s8(p + 6), raw.decode_s8(p + 7), raw.decode_s8(p + 8)) / 127.0
		var across := Vector3(raw.decode_s8(p + 9), raw.decode_s8(p + 10), raw.decode_s8(p + 11)) / 127.0
		var length := raw[p + 12] / 40.0
		var wide := raw[p + 13] / 200.0 * length
		var shade := raw[p + 14] / 200.0
		var bend := across.cross(way) * (raw.decode_s8(p + 15) / 400.0 * length)
		var pic := raw[p + 16]
		p += 17
		var shape: Array = sp.shapes[pic]
		var i := v.size()
		var sway := (0.35 + 0.65 * foot.y / tall) * minf(length, 2.0)
		var when := fposmod(foot.x * 0.37 + foot.z * 0.53, 1.0)
		for q in 3:
			var mid: Vector3 = foot + way * (length * ROWS[q]) + (bend if q == 1 else Vector3.ZERO)
			var w: float = shape[q]
			var tone := Color(shade, sway * ROWS[q] * 0.5, when, 1.0)
			for s: float in [-w, w]:
				var at: Vector3 = mid + across * (s * wide)
				var o := Vector3(at.x, (at.y - middle) * round_, at.z).normalized()
				o.y += up
				v.append(at)
				n.append(o.normalized())
				uv.append(Vector2(0.5 + s, 1.0 - ROWS[q]))
				uv2.append(Vector2(layer + pic, 0))
				c.append(tone)
		idx.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2, i + 2, i + 3, i + 4, i + 3, i + 5, i + 4])
	_surface(out, v, n, uv, uv2, c, idx, leaf_material)
	return out


static func _surface(out: ArrayMesh, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array,
		c: PackedColorArray, idx: PackedInt32Array, material: ShaderMaterial) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(out.get_surface_count() - 1, material)
