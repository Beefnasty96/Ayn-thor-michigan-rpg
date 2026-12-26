class_name Ripples
extends MultiMeshInstance3D
## Rings that spread on the water where a paddle goes in: flat squares just above it, all drawn at once (ripple.gdshader).
## `wake` draws the waves behind a boat.

const MOST := 72

var wake := Wake.new()
var _next := 0
var _now := 0.0
var _ends := 0.0                     ## when the last one is gone
var _mat: ShaderMaterial


func _ready() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	for k in MOST:
		multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -900, 0)))
		multimesh.set_instance_custom_data(k, Color(-100, 1, 0, 1))
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/ripple.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 2000, 6000))
	visible = false


## `noise`: the texture the water uses too.
func setup(noise: Texture2D) -> void:
	wake.setup(noise)
	wake.name = "Wake"
	add_sibling(wake)


## A ring at a point of the scene: how large it is at first, how fast it grows (m/s), how long it lasts, how strong it is,
## and the current that takes it along.
func add(at: Vector3, size: float, grow: float, life: float, strong: float, current := Vector3.ZERO) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.014))
	multimesh.set_instance_custom_data(_next, Color(_now, life, size, grow))
	multimesh.set_instance_color(_next, Color(current.x / 8.0 + 0.5, current.z / 8.0 + 0.5, 0.0, clampf(strong, 0.0, 1.0)))
	_next = (_next + 1) % MOST
	_ends = maxf(_ends, _now + life)
	visible = true


func shift(by: Vector3) -> void:
	wake.shift(by)
	for k in MOST:
		var t := multimesh.get_instance_transform(k)
		t.origin -= by
		multimesh.set_instance_transform(k, t)


## The same as in the water: nothing is drawn inside of boats. See Boats._keep_dry().
func keep_dry(count: int, at: PackedVector4Array, form: PackedVector4Array) -> void:
	for m: ShaderMaterial in [_mat, wake.material_override]:
		m.set_shader_parameter("boats", count)
		m.set_shader_parameter("boat_at", at)
		m.set_shader_parameter("boat_form", form)


func _process(delta: float) -> void:
	_now += delta
	if visible:
		_mat.set_shader_parameter("now", _now)
		if _now > _ends:
			visible = false
			_now = 0.0                       # (the numbers stay small)
			_ends = 0.0
			for k in MOST:
				multimesh.set_instance_custom_data(k, Color(-100, 1, 0, 1))
