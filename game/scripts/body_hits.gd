class_name BodyHits
extends RefCounted
## Finds exactly where a bullet goes in and out of a character, on the triangles of its skin and in the pose
## they are in. It goes by the bare body: clothes stop nothing. Only the few body parts near the bullet's path are worked out, so a shot costs little.

const PARTS := {"head": "head", "neck": "neck", "pelvis": "torso", "spine": "torso", "clavicle": "torso", "upperarm": "arm",
	"lowerarm": "arm", "thigh": "leg", "calf": "leg", "foot": "foot", "ball": "foot"}

var _verts: PackedVector3Array
var _uvs: PackedVector2Array
var _bones: PackedInt32Array
var _weights: PackedFloat32Array
var _index: PackedInt32Array
var _per := 4
var _bind_bone: PackedInt32Array      ## the mesh's bone numbers -> the skeleton's
var _bind_pose: Array[Transform3D] = []
var _groups := {}                    ## mesh bone -> {tris: PackedInt32Array, box: AABB in the bone's space}
var brain := Vector3.ZERO            ## the middle of the skull, from the head bone
static var _made := {}               ## kind -> BodyHits


static func of(c: Character) -> BodyHits:
	if not _made.has(c.kind):
		var h := BodyHits.new()
		h._setup(c)
		_made[c.kind] = h
	return _made[c.kind]


func _setup(c: Character) -> void:
	var g := c.body_mesh()
	var a := c.bare().surface_get_arrays(0)
	_verts = a[Mesh.ARRAY_VERTEX]
	_uvs = a[Mesh.ARRAY_TEX_UV]
	_bones = a[Mesh.ARRAY_BONES]
	_weights = a[Mesh.ARRAY_WEIGHTS]
	_index = a[Mesh.ARRAY_INDEX]
	_per = _bones.size() / _verts.size()
	for i in g.skin.get_bind_count():
		var b := g.skin.get_bind_bone(i)
		_bind_bone.append(b if b >= 0 else c.skeleton.find_bone(g.skin.get_bind_name(i)))
		_bind_pose.append(g.skin.get_bind_pose(i))
	for t in _index.size() / 3:
		var v := _index[t * 3]
		var b := _main_bone(v)
		if not _groups.has(b):
			_groups[b] = {"tris": PackedInt32Array(), "box": AABB(_bind_pose[b] * _verts[v], Vector3.ZERO)}
		var group: Dictionary = _groups[b]
		group.tris.append(t)
		for k in 3:
			group.box = group.box.expand(_bind_pose[b] * _verts[_index[t * 3 + k]])
	for b in _groups:
		_groups[b].box = _groups[b].box.grow(0.05)   # skin stretches at the joints
	_find_brain(c)


## Behind the eyes and under the top of the skull, wherever this head has them.
func _find_brain(c: Character) -> void:
	var head := c.skeleton.find_bone("head")
	var b := _bind_bone.find(head)
	var top := -INF
	var points := PackedVector3Array()
	for t: int in _groups[b].tris:
		for k in 3:
			var p := c.skeleton.get_bone_global_rest(head) * (_bind_pose[b] * _verts[_index[t * 3 + k]])
			points.append(p)
			top = maxf(top, p.y)
	var front := -INF
	var rear := INF
	for p in points:
		if p.y > top - 0.09 * c.tall():
			front = maxf(front, p.z)
			rear = minf(rear, p.z)
	brain = c.skeleton.get_bone_global_rest(head).affine_inverse() * Vector3(0, top - 0.080 * c.tall(), (front + rear) * 0.5)


func _main_bone(v: int) -> int:
	var best := 0
	for k in _per:
		if _weights[v * _per + k] > _weights[v * _per + best]:
			best = k
	return _bones[v * _per + best]


static func part_of(bone: String) -> String:
	return PARTS.get(bone.split("_")[0], "hand")


## Every stretch of flesh between two points in the world, in order:
## [{enter, exit, normal (points out), part, uv, uv_out, uv_scale (texture per meter)}].
func trace(c: Character, from: Vector3, to: Vector3) -> Array:
	var sk := c.skeleton
	var world := sk.global_transform
	var back := world.affine_inverse()
	var a := back * from
	var b := back * to
	var poses: Array[Transform3D] = []
	for i in _bind_bone.size():
		poses.append(c.bone_pose(_bind_bone[i]))
	var skinned := {}
	var hits := []
	for bone: int in _groups:
		var inv := poses[bone].affine_inverse()
		var group: Dictionary = _groups[bone]
		if not (group.box as AABB).intersects_segment(inv * a, inv * b):
			continue
		for t: int in group.tris:
			var p: Array[Vector3] = []
			for k in 3:
				var v := _index[t * 3 + k]
				if not skinned.has(v):
					var sum := Vector3.ZERO
					for w in _per:
						var weight := _weights[v * _per + w]
						if weight > 0.0:
							var i := _bones[v * _per + w]
							sum += poses[i] * (_bind_pose[i] * _verts[v]) * weight
					skinned[v] = sum
				p.append(skinned[v])
			var at = Geometry3D.segment_intersects_triangle(a, b, p[0], p[1], p[2])
			if at == null:
				continue
			if not c.cuts.is_empty():
				var w := Geometry3D.get_triangle_barycentric_coords(at, p[0], p[1], p[2])
				if not c.has_bone(_bind_bone[bone], _verts[_index[t * 3]] * w.x + _verts[_index[t * 3 + 1]] * w.y + _verts[_index[t * 3 + 2]] * w.z):
					continue
			# Front faces are wound clockwise.
			var n := (p[2] - p[0]).cross(p[1] - p[0])
			hits.append({"d": a.distance_to(at), "at": at, "n": n.normalized(), "in": n.dot(b - a) < 0.0, "tri": t, "p": p,
				"bone": sk.get_bone_name(_bind_bone[bone])})
	hits.sort_custom(func(x, y): return x.d < y.d)
	var out := []
	var open := {}
	for h: Dictionary in hits:
		if h.in and open.is_empty():
			open = h
		elif not h.in and not open.is_empty() and h.d - open.d > 0.004:
			out.append(_pass(open, h, world))
			open = {}
	if not open.is_empty() and out.is_empty() and hits.size() > 1:
		out.append(_pass(open, hits[-1], world))
	return out


func _pass(i: Dictionary, o: Dictionary, world: Transform3D) -> Dictionary:
	var uv := _uv_at(i)
	return {"enter": world * (i.at as Vector3), "exit": world * (o.at as Vector3), "normal": (world.basis * (i.n as Vector3)).normalized(),
		"bone": i.bone, "part": part_of(i.bone), "uv": uv[0], "uv_scale": uv[1], "uv_out": _uv_at(o)[0]}


func _uv_at(h: Dictionary) -> Array:
	var p: Array[Vector3] = h.p
	var w := Geometry3D.get_triangle_barycentric_coords(h.at, p[0], p[1], p[2])
	var t: int = h.tri * 3
	var u0 := _uvs[_index[t]]
	var u1 := _uvs[_index[t + 1]]
	var u2 := _uvs[_index[t + 2]]
	var area := (p[1] - p[0]).cross(p[2] - p[0]).length()
	var scale := sqrt(absf((u1 - u0).cross(u2 - u0)) / maxf(area, 1e-9))
	return [u0 * w.x + u1 * w.y + u2 * w.z, scale]
