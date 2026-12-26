class_name LimbCut
extends RefCounted
## Cuts a character's body in two across a bone. The body keeps one side; the other is returned as a mesh of its own,
## frozen in the pose it had. Both sides get a stump.


## One surface being put together, with the corners of the old one at the same numbers.
class Sheet:
	var v: PackedVector3Array
	var n: PackedVector3Array
	var uv: PackedVector2Array
	var uv2: PackedVector2Array          ## and what clothes need, see Wardrobe
	var color: PackedColorArray
	var b: PackedInt32Array
	var w: PackedFloat32Array
	var stay: PackedInt32Array           ## triangles that stay on the body
	var gone: PackedInt32Array           ## and the ones that come off
	var per := 4

	func add(p: Vector3, normal: Vector3, at: Vector2, like: int, from: Sheet) -> int:
		v.append(p)
		n.append(normal)
		uv.append(at)
		uv2.append(from.uv2[like])
		color.append(from.color[like])
		for k in per:
			b.append(from.b[like * per + k])
			w.append(from.w[like * per + k])
		return v.size() - 1


## `along`: 0 at the bone's own joint, 1 at the next one. Returns {mesh, at (world), tip (world), materials}.
static func cut(c: Character, bone: String, next: String, along: float) -> Dictionary:
	var g := c.body_mesh()
	var sk := c.skeleton
	var binds := []                      # the mesh's bone numbers -> the skeleton's
	for i in g.skin.get_bind_count():
		var b := g.skin.get_bind_bone(i)
		binds.append(b if b >= 0 else sk.find_bone(g.skin.get_bind_name(i)))
	var top := sk.find_bone(bone)
	var below := {}                      # the bone and everything on it
	for b in sk.get_bone_count():
		var up := b
		while up >= 0 and up != top:
			up = sk.get_bone_parent(up)
		if up == top:
			below[b] = true
	var rest := func(n: String) -> Vector3: return g.skin.get_bind_pose(binds.find(sk.find_bone(n))).affine_inverse().origin
	var a: Vector3 = rest.call(bone)
	var plane_n := ((rest.call(next) as Vector3) - a).normalized()
	var p: Vector3 = a.lerp(rest.call(next), along)

	var sheets: Array[Sheet] = []
	for s in g.mesh.get_surface_count():
		sheets.append(_sheet(g.mesh.surface_get_arrays(s)))
	if sheets.size() == 1:               # the first cut: a second surface for the stumps
		var empty := Sheet.new()
		empty.per = sheets[0].per
		sheets.append(empty)
	for s in g.mesh.get_surface_count():
		_split(sheets[s], g.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX], binds, below, p, plane_n, PackedInt32Array())
	# The stump is where the bare body would be cut: under clothes there may be no skin.
	var skin_sheet := _sheet(c.bare().surface_get_arrays(0))
	var edge := PackedInt32Array()       # pairs of corners on the cut, in skin_sheet
	_split(skin_sheet, c.bare().surface_get_arrays(0)[Mesh.ARRAY_INDEX], binds, below, p, plane_n, edge)
	if edge.size() >= 6:
		_stump(skin_sheet, sheets[1], edge, plane_n)

	var stump := ShaderMaterial.new()
	stump.shader = preload("res://shaders/stump.gdshader")
	var skin := g.get_surface_override_material(0)
	var poses: Array[Transform3D] = []
	for i in binds.size():
		poses.append(sk.global_transform * c.bone_pose(binds[i]) * g.skin.get_bind_pose(i))
	var at := poses[binds.find(top)] * p
	var off := ArrayMesh.new()
	var materials := []
	var tip := at
	for s in 2:
		tip = _frozen(off, sheets[s], sheets[s].gone, poses, at, tip)
		if off.get_surface_count() > materials.size():
			materials.append(skin if s == 0 else stump)
	var body := ArrayMesh.new()
	for s in 2:
		if not sheets[s].stay.is_empty():
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(sheets[s], sheets[s].stay), [], {},
				Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if sheets[s].per == 8 else 0)
	g.mesh = body
	g.set_surface_override_material(0, skin)
	if body.get_surface_count() > 1:
		g.set_surface_override_material(1, stump)
	c.cuts.append({"below": below, "p": p, "n": plane_n, "bone": top, "along": along})
	return {"mesh": off, "at": at, "tip": tip, "materials": materials}


static func _sheet(a: Array) -> Sheet:
	var s := Sheet.new()
	s.v = a[Mesh.ARRAY_VERTEX]
	s.n = a[Mesh.ARRAY_NORMAL]
	s.uv = a[Mesh.ARRAY_TEX_UV]
	if a[Mesh.ARRAY_TEX_UV2] != null and a[Mesh.ARRAY_COLOR] != null:
		s.uv2 = a[Mesh.ARRAY_TEX_UV2]
		s.color = a[Mesh.ARRAY_COLOR]
	else:
		s.uv2.resize(s.v.size())
		s.color.resize(s.v.size())
	s.b = a[Mesh.ARRAY_BONES]
	s.w = a[Mesh.ARRAY_WEIGHTS]
	s.per = s.b.size() / s.v.size()
	return s


static func _split(s: Sheet, index: PackedInt32Array, binds: Array, below: Dictionary, p: Vector3, n: Vector3, edge: PackedInt32Array) -> void:
	# How far past the cut each corner is. Corners that hang on other bones never are.
	var past := PackedFloat32Array()
	past.resize(s.v.size())
	for i in past.size():
		var best := 0
		for k in range(1, s.per):
			if s.w[i * s.per + k] > s.w[i * s.per + best]:
				best = k
		var d := (s.v[i] - p).dot(n)
		past[i] = d if below.has(binds[s.b[i * s.per + best]]) else minf(d, -0.0001)
	var between := {}                    # new corners, so neighbors share them
	for t in range(0, index.size(), 3):
		var i := [index[t], index[t + 1], index[t + 2]]
		var out := i.filter(func(k): return past[k] > 0.0).size()
		if out == 0:
			s.stay.append_array(i)
			continue
		if out == 3:
			s.gone.append_array(i)
			continue
		# One corner is alone on its side of the cut.
		var lone := 0
		for k in 3:
			if (past[i[k]] > 0.0) == (out == 1):
				lone = k
		var a: int = i[lone]
		var b: int = i[(lone + 1) % 3]
		var c: int = i[(lone + 2) % 3]
		var ab := _corner(s, a, b, past, between)
		var ac := _corner(s, a, c, past, between)
		(s.gone if out == 1 else s.stay).append_array([a, ab, ac])
		(s.stay if out == 1 else s.gone).append_array([ab, b, c, ab, c, ac])
		edge.append_array([ab, ac])


static func _corner(s: Sheet, a: int, b: int, past: PackedFloat32Array, between: Dictionary) -> int:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if not between.has(key):
		var t := past[a] / (past[a] - past[b])
		between[key] = s.add(s.v[a].lerp(s.v[b], t), s.n[a].lerp(s.n[b], t).normalized(), s.uv[a].lerp(s.uv[b], t), a if t < 0.5 else b, s)
		s.uv2[between[key]] = s.uv2[a].lerp(s.uv2[b], t)
	return between[key]


## Closes the cut on both sides, with a fan around its middle.
static func _stump(from: Sheet, s: Sheet, edge: PackedInt32Array, n: Vector3) -> void:
	var mid := Vector3.ZERO
	for i in edge:
		mid += from.v[i] / edge.size()
	var wide := 0.001
	for i in edge:
		wide = maxf(wide, from.v[i].distance_to(mid))
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := n.cross(x)
	for side in 2:
		var normal := n if side == 0 else -n
		var center := s.add(mid, normal, Vector2(0.5, 0.5), edge[0], from)
		for k in range(0, edge.size(), 2):
			var tri := [center]
			for i: int in [edge[k], edge[k + 1]]:
				var d := (from.v[i] - mid) / wide * 0.5
				tri.append(s.add(from.v[i], normal, Vector2(0.5 + d.dot(x), 0.5 + d.dot(y)), i, from))
			(s.stay if side == 0 else s.gone).append_array(tri)


static func _arrays(s: Sheet, index: PackedInt32Array) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = s.v
	a[Mesh.ARRAY_NORMAL] = s.n
	a[Mesh.ARRAY_TEX_UV] = s.uv
	a[Mesh.ARRAY_TEX_UV2] = s.uv2
	a[Mesh.ARRAY_COLOR] = s.color
	a[Mesh.ARRAY_BONES] = s.b
	a[Mesh.ARRAY_WEIGHTS] = s.w
	a[Mesh.ARRAY_INDEX] = index
	return a


## Adds triangles to `mesh` as they stand in the world now, measured from `at`. Returns the point farthest from there.
static func _frozen(mesh: ArrayMesh, s: Sheet, index: PackedInt32Array, poses: Array[Transform3D], at: Vector3, tip: Vector3) -> Vector3:
	if index.is_empty():
		return tip
	var number := {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var color := PackedColorArray()
	var out := PackedInt32Array()
	for i in index:
		if not number.has(i):
			number[i] = v.size()
			var p := Vector3.ZERO
			var q := Vector3.ZERO
			for k in s.per:
				var w := s.w[i * s.per + k]
				if w > 0.0:
					var pose := poses[s.b[i * s.per + k]]
					p += pose * s.v[i] * w
					q += pose.basis * s.n[i] * w
			v.append(p - at)
			n.append(q.normalized())
			uv.append(s.uv[i])
			uv2.append(s.uv2[i])
			color.append(s.color[i])
			if p.distance_to(at) > tip.distance_to(at):
				tip = p
		out.append(number[i])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = color
	a[Mesh.ARRAY_INDEX] = out
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return tip
