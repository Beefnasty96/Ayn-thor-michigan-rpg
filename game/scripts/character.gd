class_name Character
extends Node3D
## A person or a zombie: loads the model from res://characters (made by tools/characters/build.py)
## and plays its moves. All of them share one skeleton, so a move made for one fits the others.
## Like everything in the game it faces -Z; its feet are at the node's origin.

const PEOPLE := ["man", "woman"]
const ZOMBIES := ["zombie_man", "zombie_woman", "zombie_big"]
## Moves that repeat. The others play once and hold their last frame.
const LOOPS := ["idle", "walk", "run", "fall", "pistol_ready", "pistol_aim", "axe_ready", "shovel_ready",
	"limp_l", "limp_r", "crawl", "lie"]
## Meters per second at which the feet of the walk and the run don't slide, for a
## person 1.75 m tall. Shorter legs take shorter steps.
const PACE := {"person": {"walk": 1.12, "run": 3.61}, "zombie": {"walk": 0.48, "run": 2.47}}
const VIEW := 160.0                  ## not drawn farther away than this, meters

var kind := ""
var skeleton: Skeleton3D
var moves: AnimationPlayer
var limp: LimpLayer                  ## once a joint is destroyed
var brain := Vector3(0, 0.09, 0.02)  ## its middle, from the head bone
var cuts := []                       ## where limbs were cut off, see LimbCut
var _hips := 1.0
var _own: ShaderMaterial             ## this body's own material, once it has wounds
static var _materials := {}          ## texture -> material
static var _arms := {}               ## kind -> its arms alone


static func create(which: String) -> Character:
	var c := Character.new()
	c._load(which)
	return c


func is_zombie() -> bool:
	return kind in ZOMBIES


func _load(which: String) -> void:
	kind = which
	name = which.to_pascal_case()
	var scene: PackedScene = load("res://characters/%s.glb" % which)
	var model: Node3D = scene.instantiate()
	model.rotation.y = PI                # the file faces +Z
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	moves = model.find_children("*", "AnimationPlayer", true, false)[0]
	_hips = skeleton.get_bone_global_rest(skeleton.find_bone("thigh_l")).origin.y
	for m in moves.get_animation_list():
		moves.get_animation(m).loop_mode = Animation.LOOP_LINEAR if m in LOOPS else Animation.LOOP_NONE
	for g: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			g.set_surface_override_material(i, _material(g.mesh.surface_get_material(i)))
		g.visibility_range_end = VIEW
		g.visibility_range_end_margin = 5.0
	play("idle", 0.0)


## The game's own shader with the model's texture. One for everyone who looks the same.
static func _material(from: BaseMaterial3D) -> ShaderMaterial:
	var tex := from.albedo_texture
	if not _materials.has(tex):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/character.gdshader")
		m.set_shader_parameter("skin", tex)
		_materials[tex] = m
	return _materials[tex]


## A bone as it is drawn, in the skeleton's space. (Godot itself forgets what modifiers like LimpLayer did.)
func bone_pose(bone: int) -> Transform3D:
	return limp.places[bone] if limp != null and not limp.places.is_empty() else skeleton.get_bone_global_pose(bone)


## And in the world.
func bone_place(bone: String) -> Transform3D:
	return skeleton.global_transform * bone_pose(skeleton.find_bone(bone))


## Is this bone still on? With `at`, a point in the mesh at rest: is that point?
func has_bone(bone: int, at := Vector3.INF) -> bool:
	for c: Dictionary in cuts:
		if c.below.has(bone) and ((at - c.p).dot(c.n) > 0.0 if at != Vector3.INF else bone != c.bone):
			return false
	return true


## Size against someone 1.75 m tall.
func tall() -> float:
	return _hips / 0.942


## The skin, without the hair.
func body_mesh() -> MeshInstance3D:
	for g: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if "body" in g.name.to_lower():
			return g
	return null


## Bullet holes, as the shader wants them. From the first one on, this body has a material of its own.
func show_wounds(wounds: Array[Vector4]) -> void:
	var g := body_mesh()
	if _own == null:
		_own = g.get_surface_override_material(0).duplicate()
		g.set_surface_override_material(0, _own)
	var all := wounds.duplicate()
	all.resize(12)
	_own.set_shader_parameter("wounds", PackedVector4Array(all))
	_own.set_shader_parameter("wound_count", wounds.size())


## What the player sees of their own body in first person: the arms alone, always in front of the world.
func only_arms() -> void:
	moves.active = false
	for g: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if g != body_mesh():
			g.queue_free()
	var g := body_mesh()
	if not _arms.has(kind):
		_arms[kind] = _cut_arms(g)
	var mat: ShaderMaterial = g.get_surface_override_material(0).duplicate()
	mat.set_shader_parameter("in_hand", true)
	g.mesh = _arms[kind]
	g.set_surface_override_material(0, mat)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.extra_cull_margin = 4.0            # it moves with the camera


func _cut_arms(g: MeshInstance3D) -> ArrayMesh:
	var a := g.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var count: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / count
	var arm := []
	for i in g.skin.get_bind_count():
		var n: String = g.skin.get_bind_name(i)
		if n == "":
			n = skeleton.get_bone_name(g.skin.get_bind_bone(i))
		arm.append(BodyHits.part_of(n) in ["arm", "hand"])
	var keep := PackedByteArray()
	keep.resize(count)
	for v in count:
		var w := 0.0
		for k in per:
			if arm[bones[v * per + k]]:
				w += weights[v * per + k]
		keep[v] = 1 if w > 0.5 else 0
	var out := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if keep[index[t]] and keep[index[t + 1]] and keep[index[t + 2]]:
			out.append_array([index[t], index[t + 1], index[t + 2]])
	a[Mesh.ARRAY_INDEX] = out
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return m


func play(move: String, blend := 0.2, speed := 1.0) -> void:
	if moves.assigned_animation != move:
		moves.play(move, blend)
	elif not moves.is_playing() and move in LOOPS:
		moves.play(move)
	moves.speed_scale = speed


## Play a move from its start, also when it is the one that just ended.
func act(move: String, blend := 0.12) -> void:
	if moves.assigned_animation == move:
		moves.stop()
	moves.speed_scale = 1.0
	moves.play(move, blend)


## Stand, walk or run to match how fast it is going. Going backward plays the steps in reverse.
func go(speed: float, backward := false) -> void:
	if speed < 0.15:
		play("idle", 0.25)
		return
	var pace: Dictionary = PACE.zombie if is_zombie() else PACE.person
	var tall := _hips / 0.942
	var walk: float = pace.walk * tall
	var run: float = pace.run * tall
	var move := "walk" if speed < sqrt(walk * run) else "run"
	var rate := clampf(speed / (walk if move == "walk" else run), 0.5, 2.3)
	play(move, 0.2, -rate if backward else rate)
