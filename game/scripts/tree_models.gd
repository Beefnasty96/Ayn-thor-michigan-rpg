class_name TreeModels
extends RefCounted
## The trees and shrubs of Michigan: 155 species with several models each, made by tools/trees. On disk a model is
## its trunk, its limbs and its branch tips (trees.bin), and the solid lumps that stand for those (crowns.bin); the triangles
## are worked out when somebody comes near. Farther away a tree is a trunk and five rings (far_mesh(), Woods, tree_far.gdshader).
## Safe on worker threads once load_all() has run.

const RINGS := 5                        ## of a crown seen from afar, see tools/trees/crowns.py
const AROUND := 5                       ## its corners
const THIN := 0.22                      ## limbs thinner than this share of the trunk are lost in the leaves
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
static var half := PackedFloat32Array()         ## how far it reaches to the side, in meters
static var low := PackedFloat32Array()          ## where it begins and ends
static var top := PackedFloat32Array()
static var _raw: PackedByteArray
static var _tops: PackedByteArray               ## crowns.bin
static var _top_at := PackedInt32Array()
static var _at := PackedInt32Array()
static var _meshes := {}                        ## model -> ArrayMesh, the last used one last
static var _mutex := Mutex.new()

static var near_material: ShaderMaterial
static var host_material: ShaderMaterial        ## of a tree that never gives way to its far shape
static var far_material: ShaderMaterial


static func load_all() -> void:
	if count > 0:
		return
	_raw = FileAccess.get_file_as_bytes("res://data/trees.bin")
	_tops = FileAccess.get_file_as_bytes("res://data/crowns.bin")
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
		_top_at.append(_tops.decode_u32(8 + 4 * k))
		species[_raw[p]]["stand" if _raw[p + 1] == 1 else "open"].append(k)
	near_material = ShaderMaterial.new()
	near_material.shader = load("res://shaders/tree.gdshader")
	var stays := Shader.new()
	stays.code = near_material.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define STAYS")
	host_material = ShaderMaterial.new()
	host_material.shader = stays
	far_material = ShaderMaterial.new()
	far_material.shader = load("res://shaders/tree_far.gdshader")
	far_material.set_shader_parameter("crowns", _crowns())


## What tree_far.gdshader needs to know: a row per model.
static func _crowns() -> ImageTexture:
	var rows := PackedFloat32Array()
	for k in count:
		var p := _top_at[k]
		for q in RINGS * 4:
			rows.append(_tops.decode_s16(p + q * 2) / 800.0)
		p += RINGS * 8
		var sp: Dictionary = species[of[k]]
		rows.append_array([sp.leaf[0], sp.leaf[1], sp.leaf[2], _tops.decode_u16(p) / 20000.0,
			sp.wood[0], sp.wood[1], sp.wood[2], _tops.decode_s16(p + 2) / 800.0])
	return ImageTexture.create_from_image(Image.create_from_data(RINGS + 2, count, false, Image.FORMAT_RGBAF, rows.to_byte_array()))


## Every far tree: a crown (its lowest and highest ring are the points it ends in) and a trunk of three sides. The shader
## puts the corners in place: UV = ring, share of a turn, UV2.x = 0 on the axis.
static func far_mesh() -> ArrayMesh:
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(RINGS - 1, 0)])
	var uv2 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	var idx := PackedInt32Array()
	for ring in range(1, RINGS - 1):
		for q in AROUND:
			uv.append(Vector2(ring, float(q) / AROUND))
			uv2.append(Vector2.ONE)
	for q in AROUND:
		var a := 2 + q
		var b := 2 + (q + 1) % AROUND
		var last := (RINGS - 3) * AROUND
		idx.append_array([0, a, b, 1, b + last, a + last])
		for ring in RINGS - 3:
			var o := ring * AROUND
			idx.append_array([a + o, a + o + AROUND, b + o, b + o, a + o + AROUND, b + o + AROUND])
	var foot := uv.size()
	for q in 3:
		uv.append_array([Vector2(RINGS, q / 3.0), Vector2(RINGS + 1, q / 3.0)])
		uv2.append_array([Vector2.ONE, Vector2.ONE])
		var a := foot + q * 2
		var b := foot + (q + 1) % 3 * 2
		idx.append_array([a, a + 1, b, b, a + 1, b + 1])
	var v := PackedVector3Array()
	v.resize(uv.size())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1, 2))      # Woods stretches it to the size of the tree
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


## One tree that carries something (TreeHouses): without the limbs and lumps of leaves that are in the way of it, nor what grew on
## those (in_the_way()). It never turns into its far shape.
static func trimmed(k: int, without: Dictionary) -> ArrayMesh:
	return _build(k, without)


## The trunk (0) or a limb of a model: [[Vector3, radius], ...] from its foot up.
static func limb(k: int, which := 0) -> Array:
	var p := _at[k] + 42
	for _t in which:
		p += 2 + _raw[p + 1] * 8
	return _tube(p)


static func limbs(k: int) -> Array:
	var out := []
	var p := _at[k] + 42
	for _t in _raw.decode_u16(_at[k] + 2):
		out.append(_tube(p))
		p += 2 + _raw[p + 1] * 8
	return out


static func _tube(p: int) -> Array:
	var out := []
	for r in _raw[p + 1]:
		var q := p + 2 + r * 8
		out.append([Vector3(_raw.decode_s16(q), _raw.decode_s16(q + 2), _raw.decode_s16(q + 4)) / 800.0, _raw.decode_u16(q + 6) / 20000.0])
	return out


## The middle of a trunk, as limb() has it, at a height, and how thick it is there: [Vector3, radius].
static func trunk_at(trunk: Array, y: float) -> Array:
	for q in trunk.size() - 1:
		var a: Vector3 = trunk[q][0]
		var b: Vector3 = trunk[q + 1][0]
		if y <= b.y or q == trunk.size() - 2:
			var f := clampf((y - a.y) / maxf(b.y - a.y, 0.001), 0.0, 1.0)
			return [a.lerp(b, f), lerpf(trunk[q][1], trunk[q + 1][1], f)]
	return trunk[0]


## What to leave out for trimmed(): {"limbs": {number: true}, "tips": {number: true}}. `clear`: [[Transform3D from the model's
## space, AABB there], ...].
static func in_the_way(k: int, clear: Array) -> Dictionary:
	var all := limbs(k)
	var gone := {}
	for n in range(1, all.size()):
		var tube: Array = all[n]
		# What grew on a limb that is gone. (They come after what they grow on.)
		var on := 0
		var best := INF
		for o in n:
			var d := _away(all[o], tube[0][0])
			if d < best:
				best = d
				on = o
		var cut: bool = gone.has(on)
		for q in tube.size() - 1:
			for step in 4:
				cut = cut or _is_in(clear, (tube[q][0] as Vector3).lerp(tube[q + 1][0], step / 3.0), tube[q][1])
		if cut:
			gone[n] = true
	var tips := {}
	var p := _at[k] + 42
	for tube: Array in all:
		p += 2 + tube.size() * 8
	for c in _raw.decode_u16(_at[k] + 4):
		var foot := Vector3(_raw.decode_s16(p), _raw.decode_s16(p + 2), _raw.decode_s16(p + 4)) / 800.0
		var way := Vector3(_raw.decode_s8(p + 6), _raw.decode_s8(p + 7), _raw.decode_s8(p + 8)) / 127.0 * _raw[p + 12] / 40.0
		var side := Vector3(_raw.decode_s8(p + 9), _raw.decode_s8(p + 10), _raw.decode_s8(p + 11)) / 127.0 * way.length() * _raw[p + 13] / 200.0 * 0.45
		p += 17
		var cut := false
		for q in 5:
			for s: float in [-1.0, 0.0, 1.0]:
				cut = cut or _is_in(clear, foot + way * (q * 0.25) + side * s, 0.06)
		if not cut and not gone.is_empty():
			# It goes with the limb it grew on, or it would hang in the air.
			var near := INF
			var there := INF
			for n in all.size():
				if gone.has(n):
					near = minf(near, _away(all[n], foot))
				else:
					there = minf(there, _away(all[n], foot))
			cut = near < there
		if cut:
			tips[c] = true
	return {"limbs": gone, "tips": tips}


static func _away(tube: Array, p: Vector3) -> float:
	var best := INF
	for q in tube.size() - 1:
		best = minf(best, Geometry3D.get_closest_point_to_segment(p, tube[q][0], tube[q + 1][0]).distance_squared_to(p))
	return sqrt(best)


static func _is_in(clear: Array, p: Vector3, r: float) -> bool:
	for c: Array in clear:
		if (c[1] as AABB).grow(r).has_point((c[0] as Transform3D) * p):
			return true
	return false


## COLOR = the colour, alpha: how far it moves in the wind; UV = how light it is there, when it moves. Facets come from the shader.
static func _build(k: int, without := {}) -> ArrayMesh:
	var raw := _raw
	var p := _at[k]
	var sp: Dictionary = species[raw[p]]
	var tubes := raw.decode_u16(p + 2)
	var cards := raw.decode_u16(p + 4)
	var tall := raw.decode_float(p + 6)
	p += 42
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var wood := Color(sp.wood[0], sp.wood[1], sp.wood[2], 0.0)
	var thick := raw.decode_u16(p + 8) / 20000.0
	for t in tubes:
		var tube := _tube(p)
		var sides := mini(raw[p], 6)
		p += 2 + tube.size() * 8
		if t > 0 and tube[0][1] < maxf(thick * (THIN if cards > 0 else 0.12), 0.012):
			continue
		if not without.is_empty() and without.limbs.has(t):
			continue
		if t > 0:
			sides = mini(sides, 4)
			if tube.size() > 3:
				tube = [tube[0], tube[tube.size() / 2], tube[-1]]
		var rings := tube.size()
		var ref := Vector3.RIGHT if absf((tube[1][0] - tube[0][0]).normalized().x) < 0.8 else Vector3.BACK
		for q in rings:
			var d: Vector3 = (tube[mini(q + 1, rings - 1)][0] - tube[maxi(q - 1, 0)][0]).normalized()
			var a := d.cross(ref).normalized()
			var b := d.cross(a)
			for s in sides:
				var i := v.size()
				if q < rings - 1:
					var j := i - s + (s + 1) % sides
					idx.append_array([i, j, i + sides, j, j + sides, i + sides])
				var ang := TAU * s / sides
				v.append(tube[q][0] + (a * cos(ang) + b * sin(ang)) * tube[q][1])
				uv.append(Vector2(0.66 + 0.12 * tube[q][0].y / tall, 0.0))
				c.append(wood)
	# The lumps. Those that lost too many of their branch tips go.
	var o := _top_at[k] + RINGS * 8 + 4
	var lumps := _tops[o]
	var cone := _tops[o + 1] == 1
	o += 2
	var all := PackedInt32Array()
	var gone := PackedInt32Array()
	all.resize(lumps)
	gone.resize(lumps)
	if not without.is_empty():
		for n in cards:
			var on := _tops[o + lumps * 11 + n]
			all[on] += 1
			if without.tips.has(n):
				gone[on] += 1
	for n in lumps:
		var q := o + n * 11
		if gone[n] * 4 > all[n]:
			continue
		var at := Vector3(_tops.decode_s16(q), _tops.decode_s16(q + 2), _tops.decode_s16(q + 4)) / 800.0
		var r := _tops.decode_s16(q + 6) / 800.0
		var h := _tops.decode_s16(q + 8) / 800.0
		var light := _tops[q + 10] / 200.0
		var tone := 0.94 + 0.12 * _dice(k, n, 1)
		var paint := Color(sp.leaf[0] * tone, sp.leaf[1] * tone, sp.leaf[2] * tone, (0.3 + 0.7 * at.y / tall) * minf(r, 1.5))
		var when := fposmod(at.x * 0.37 + at.z * 0.53, 1.0)
		var i := v.size()
		if cone:
			const SIDES := 7
			v.append(at + Vector3(0, h, 0))
			uv.append(Vector2(light, when))
			v.append(at + Vector3(0, h * 0.18, 0))
			uv.append(Vector2(light * 0.55, when))
			for s in SIDES:
				var ang := TAU * (s + _dice(k, n, 2)) / SIDES
				var out := r * (0.88 + 0.24 * _dice(k, n, 10 + s))
				v.append(at + Vector3(cos(ang) * out, -h * 0.10 * _dice(k, n, 20 + s), sin(ang) * out))
				uv.append(Vector2(light * 0.90, when))
				var a := i + 2 + s
				var b := i + 2 + (s + 1) % SIDES
				idx.append_array([i, a, b, i + 1, b, a])
			for s in SIDES + 2:
				c.append(paint)
		else:
			var turn := Basis(Vector3.UP, TAU * _dice(k, n, 2))
			for s in 12:
				var way: Vector3 = turn * _BALL[s]
				v.append(at + Vector3(way.x * r, way.y * h, way.z * r) * (0.86 + 0.30 * _dice(k, n, 10 + s)))
				uv.append(Vector2(light * (0.88 + 0.12 * way.y), when))
				c.append(paint)
			for s: int in _FACES:
				idx.append(i + s)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, near_material if without.is_empty() else host_material)
	return out


static func _dice(k: int, n: int, salt: int) -> float:
	return (hash(Vector3i(k, n, salt)) & 0xffff) / 65536.0


## A ball of 20 triangles: a corner on top, five around, five below them, one at the bottom.
static var _BALL := _ball()
const _FACES := [
	0, 2, 1, 0, 3, 2, 0, 4, 3, 0, 5, 4, 0, 1, 5,
	1, 2, 6, 2, 7, 6, 2, 3, 7, 3, 8, 7, 3, 4, 8, 4, 9, 8, 4, 5, 9, 5, 10, 9, 5, 1, 10, 1, 6, 10,
	11, 6, 7, 11, 7, 8, 11, 8, 9, 11, 9, 10, 11, 10, 6]


static func _ball() -> PackedVector3Array:
	var out := PackedVector3Array([Vector3.UP])
	for row in 2:
		for q in 5:
			var a := TAU * (q + 0.5 * row) / 5.0
			out.append(Vector3(cos(a) * 0.894, 0.447 - 0.894 * row, sin(a) * 0.894))
	out.append(Vector3.DOWN)
	return out
