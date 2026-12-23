class_name PistolModel
extends Node3D
## The 1911 as drawn (res://weapons/m1911.glb, made by tools/weapons/m1911.py), with its moving parts.
## Forward is -Z and the origin is where the web of the hand sits.

const MUZZLE := Vector3(0, 0.0414, -0.194)     ## the end of the barrel
const PORT := Vector3(0.012, 0.046, -0.105)    ## where the empty case flies out
const SIGHTS := 0.0569                         ## the line over the sights, above the origin
const TRAVEL := 0.048                          ## how far the slide goes back

var flash: MeshInstance3D
var _slide: Node3D
var _hammer: Node3D
var _trigger: Node3D
var _magazine: Node3D
var _slide_at: Vector3
var _hammer_at: Basis
var _trigger_at: Vector3
static var _materials := {}


static func create(in_hand: bool) -> PistolModel:
	var p := PistolModel.new()
	p._load(in_hand)
	return p


static func material(in_hand: bool) -> ShaderMaterial:
	if not _materials.has(in_hand):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/gun.gdshader")
		m.set_shader_parameter("paint", preload("res://weapons/m1911_color.jpg"))
		m.set_shader_parameter("relief", preload("res://weapons/m1911_relief.png"))
		m.set_shader_parameter("in_hand", in_hand)
		_materials[in_hand] = m
	return _materials[in_hand]


## One mesh of the model by name, such as the empty case.
static func piece(which: String) -> Mesh:
	var scene: Node = preload("res://weapons/m1911.glb").instantiate()
	var mesh: Mesh = (scene.find_child(which) as MeshInstance3D).mesh
	scene.free()
	return mesh


func _load(in_hand: bool) -> void:
	var scene: Node3D = preload("res://weapons/m1911.glb").instantiate()
	add_child(scene)
	for g: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		g.material_override = material(in_hand)
		if in_hand:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.find_child("casing").visible = false
	_slide = scene.find_child("slide")
	_hammer = scene.find_child("hammer")
	_trigger = scene.find_child("trigger")
	_magazine = scene.find_child("magazine")
	_slide_at = _slide.position
	_hammer_at = _hammer.basis
	_trigger_at = _trigger.position
	flash = MeshInstance3D.new()
	flash.mesh = _flash_mesh()
	flash.position = MUZZLE
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)


## slide: 0 closed, 1 all the way back. hammer: 0 cocked, 1 fallen. trigger: 0 to 1.
func pose(slide: float, hammer: float, trigger: float, magazine: Vector3) -> void:
	_slide.position = _slide_at + Vector3(0, 0, slide * TRAVEL)
	_hammer.basis = _hammer_at * Basis(Vector3.RIGHT, -hammer * 0.75)
	_trigger.position = _trigger_at + Vector3(0, 0, trigger * 0.004)
	_magazine.position = magazine
	_magazine.visible = magazine.length() < 1.2


static func _flash_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hot := Color(1.0, 0.86, 0.55, 0.95)
	var edge := Color(1.0, 0.35, 0.05, 0.0)
	# Three crossed tongues forward, and a star around the muzzle.
	for i in 3:
		var side := Vector3(cos(i * PI / 3.0), sin(i * PI / 3.0), 0) * 0.026
		var tip := Vector3(0, 0, -0.15)
		var mid := Vector3(0, 0, -0.045)
		for s: float in [1.0, -1.0]:
			for v: Array in [[Vector3.ZERO, hot], [mid + side * s, edge], [tip, edge]]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	for i in 10:
		var a := i * TAU / 10.0
		var r := 0.055 if i % 2 == 0 else 0.03
		for v: Array in [[Vector3.ZERO, hot], [Vector3(cos(a), sin(a), -0.2) * r, edge], [Vector3(cos(a + 0.5), sin(a + 0.5), -0.2) * r * 0.5, edge]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	st.set_material(m)
	return st.commit()
