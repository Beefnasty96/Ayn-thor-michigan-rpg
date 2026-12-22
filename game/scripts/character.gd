class_name Character
extends Node3D
## A person or a zombie: loads the model from res://characters (made by tools/characters/build.py)
## and plays its moves. All of them share one skeleton, so a move made for one fits the others.
## Like everything in the game it faces -Z; its feet are at the node's origin.

const PEOPLE := ["man", "woman"]
const ZOMBIES := ["zombie_man", "zombie_woman", "zombie_big"]
## Moves that repeat. The others play once and hold their last frame.
const LOOPS := ["idle", "walk", "run", "fall"]
## Meters per second at which the feet of the walk and the run don't slide, for a
## person 1.75 m tall. Shorter legs take shorter steps.
const PACE := {"person": {"walk": 1.12, "run": 3.61}, "zombie": {"walk": 0.48, "run": 2.47}}
const VIEW := 160.0                  ## not drawn farther away than this, meters

var kind := ""
var skeleton: Skeleton3D
var moves: AnimationPlayer
var _hips := 1.0
static var _materials := {}          ## texture -> material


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
