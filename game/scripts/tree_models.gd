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
const BENDS := 0.025                    ## wood thinner than this radius (meters) gives way: nobody gets stuck on twigs
const STURDY := 8.0                     ## up to this height trunks are solid through and through, for whatever drives into them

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
static var _woods := {}                         ## model -> wood() of it, as long as its mesh is kept
static var _shapes := {}                        ## model -> shapes() of it. Only for the main thread
static var _mutex := Mutex.new()

static var leaf_material: ShaderMaterial
static var host_material: ShaderMaterial        ## leaves that never give way to the picture of their tree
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
	var stays := Shader.new()
	stays.code = leaf_material.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define STAYS")
	host_material = leaf_material.duplicate()
	host_material.shader = stays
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
		var solid := wood(k)
		_mutex.lock()
		_meshes[k] = m
		_woods[k] = solid
		if _meshes.size() > KEEP:
			var oldest: int = _meshes.keys()[0]
			_meshes.erase(oldest)
			_woods.erase(oldest)
		_mutex.unlock()
	return m


## One tree that carries something (TreeHouses): without the limbs and branch tips that are in the way of it, nor what grew on
## those (in_the_way()). It never turns into a picture.
static func trimmed(k: int, without: Dictionary) -> ArrayMesh:
	return _build(k, without)


## What of a model is solid: [[the corners of each piece of its trunks up to STURDY], the triangles of what is above and of the limbs].
## Leaves and thin twigs aren't, nor are bushes. `without`: as for trimmed().
## TRAP: only numbers, see shapes(). Shapes made and freed on worker threads crash the physics engine now and then.
static func wood(k: int, without := {}) -> Array:
	var trunks := []
	var faces := PackedVector3Array()
	if not is_tree(k):
		return [trunks, faces]
	var all := limbs(k)
	for n in all.size():
		if not without.is_empty() and without.limbs.has(n):
			continue
		var tube: Array = all[n]
		var stem: bool = (tube[0][0] as Vector3).y < -0.3
		var sides := 7 if stem else 4
		for q in tube.size() - 1:
			var a: Vector3 = tube[q][0]
			var b: Vector3 = tube[q + 1][0]
			var ra: float = tube[q][1]
			var rb: float = tube[q + 1][1]
			if ra <= BENDS:
				break
			if rb < BENDS:
				b = a.lerp(b, (ra - BENDS) / (ra - rb))
				rb = BENDS
			if a.distance_to(b) < 0.02:
				continue
			var low := _ring(a, b - a, ra, sides)
			var high := _ring(b, b - a, rb, sides)
			if stem and a.y < STURDY:
				trunks.append(low + high)
				continue
			for s in sides:
				var t := (s + 1) % sides
				faces.append_array([low[s], high[s], low[t], low[t], high[s], high[t]])
	return [trunks, faces]


## The same as shapes: [[ConvexPolygonShape3D, ...], ConcavePolygonShape3D or null]. Main thread only.
static func shapes(solid: Array) -> Array:
	var trunks := []
	for corners: PackedVector3Array in solid[0]:
		var piece := ConvexPolygonShape3D.new()
		piece.points = corners
		trunks.append(piece)
	if solid[1].is_empty():
		return [trunks, null]
	var rest := ConcavePolygonShape3D.new()
	rest.backface_collision = true
	rest.set_faces(solid[1])
	return [trunks, rest]


static func _ring(at: Vector3, along: Vector3, r: float, sides: int) -> PackedVector3Array:
	var d := along.normalized()
	var a := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK).normalized()
	var b := d.cross(a)
	var out := PackedVector3Array()
	for s in sides:
		var ang := TAU * s / sides
		out.append(at + (a * cos(ang) + b * sin(ang)) * r)
	return out


## The shapes of a model whose mesh is ready. Main thread only.
static func ready_shapes(k: int) -> Array:
	var found: Array = _shapes.get(k, [])
	if found.is_empty():
		_mutex.lock()
		var w: Array = _woods.get(k, [[], PackedVector3Array()])
		_mutex.unlock()
		found = shapes(w)
		if _shapes.size() >= KEEP:
			_shapes.erase(_shapes.keys()[0])
	else:
		_shapes.erase(k)
	_shapes[k] = found                   # the last used one last
	return found


## A body of those shapes, or null if nothing of it is solid.
static func solid_body(of_what: Array, limbs_too := true) -> StaticBody3D:
	if of_what[0].is_empty():
		return null
	var body := StaticBody3D.new()
	body.name = "Wood"
	body.collision_layer = FenceKit.SOLID_LAYER
	body.collision_mask = 0
	for shape: Shape3D in of_what[0] + ([of_what[1]] if limbs_too and of_what[1] != null else []):
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	return body


## Has it a trunk, or is it a bush?
static func is_tree(k: int) -> bool:
	var info: Dictionary = species[of[k]]
	return not info.shrub and (int(info.count) == 8 or info.key == "snag")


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


static func _build(k: int, without := {}) -> ArrayMesh:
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
	for t in tubes:
		var sides := raw[p]
		var rings := raw[p + 1]
		p += 2
		if not without.is_empty() and without.limbs.has(t):
			p += rings * 8
			continue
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
	if cards == 0 or (not without.is_empty() and without.tips.size() == cards):
		return out
	# Branch tips. COLOR.r = how light it is there, .g = how far it moves in the wind, .b = when; UV2.x = which picture.
	v = PackedVector3Array()
	n = PackedVector3Array()
	uv = PackedVector2Array()
	uv2 = PackedVector2Array()
	c = PackedColorArray()
	idx = PackedInt32Array()
	var layer := raw[_at[k]] * 2
	for card in cards:
		if not without.is_empty() and without.tips.has(card):
			p += 17
			continue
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
	_surface(out, v, n, uv, uv2, c, idx, leaf_material if without.is_empty() else host_material)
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
