class_name ScopeView
extends ColorRect
## The picture in a rifle scope, over the whole screen while the player looks through one. The camera itself zooms, see PlayerGun.

const MARKS := {"duplex": 0, "mil": 1, "chevron": 2, "circle": 3}

var gun: PlayerGun


static func on(layer: CanvasLayer, gun_: PlayerGun) -> ScopeView:
	var s := ScopeView.new()
	s.gun = gun_
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/scope.gdshader")
	s.material = m
	s.visible = false
	layer.add_child(s)
	layer.move_child(s, 0)
	return s


func _process(_delta: float) -> void:
	visible = gun.scoped()
	if not visible:
		return
	var m: ShaderMaterial = material
	var per := size.y * 0.5 / tan(deg_to_rad(gun.player.camera.fov) * 0.5)      # pixels in a radian
	var w := gun.wander()
	var far := size.y * 0.46
	m.set_shader_parameter("mark", MARKS.get(gun.near.optic.get("mark", ""), 0))
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("at", (Vector2(-tan(w.x), -tan(w.y)) * per).limit_length(far * 0.8))
	var mark: String = gun.near.optic.get("mark", "")
	m.set_shader_parameter("mil", per * 0.001 * (2.4 if mark in ["chevron", "circle"] else 1.0))      # (these are drawn bigger than they are, to be seen on a small screen)
	m.set_shader_parameter("radius", far)
