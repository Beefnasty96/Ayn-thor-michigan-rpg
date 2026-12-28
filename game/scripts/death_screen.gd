class_name DeathScreen
extends CanvasLayer
## The player died: the view sinks to the ground, it gets dark, and then it says of what and how long they lasted.
## A (or Enter, or a tap) begins with someone new.

signal again

const SINKS := 1.5                   ## seconds
const DARK := 1.4                    ## and until it is dark after that

var on := false
var _survivor: Survivor
var _at := 0.0
var _shade: ColorRect
var _text: VBoxContainer
var _cause: Label
var _numbers: Label
var _hint: Label
var _from := Vector3.ZERO
var _tilt := Vector3.ZERO


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	layer = 9
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.05, 0.0, 0.0, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_text = VBoxContainer.new()
	_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_text.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_text.grow_vertical = Control.GROW_DIRECTION_BOTH
	_text.add_theme_constant_override("separation", 14)
	add_child(_text)
	_line(84, Color(0.80, 0.12, 0.09)).text = "You died"
	_cause = _line(36, Color(0.93, 0.91, 0.86))
	_numbers = _line(30, Color(0.75, 0.73, 0.68))
	_line(20, Color.WHITE)
	_hint = _line(32, Color(0.86, 0.72, 0.46))
	visible = false


func _line(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_text.add_child(l)
	return l


func is_open() -> bool:
	return on


func show_end() -> void:
	on = true
	visible = true
	_at = 0.0
	_text.modulate.a = 0.0
	_from = _survivor.player.camera.position
	_tilt = _survivor.player.camera.rotation
	_cause.text = "Cause: %s" % _survivor.player.health.cause
	_numbers.text = "You survived %s and killed %s." % [Survivor.say_time(_survivor.lived), "1 zombie" if _survivor.kills == 1 else "%d zombies" % _survivor.kills]
	_hint.text = "%s   A new survivor" % ("A" if not Input.get_connected_joypads().is_empty() else "Enter")


## Everything is there to read.
func ready_for_more() -> bool:
	return on and _at > SINKS + DARK


func _process(delta: float) -> void:
	if not on:
		return
	_at += delta
	var cam := _survivor.player.camera
	var f := ease(clampf(_at / SINKS, 0.0, 1.0), 2.6) if not _survivor.player.third_person else 0.0      # (seen from behind, they fall themselves)
	if f > 0.0:
		cam.position = _from.lerp(Vector3(0.15, 0.24, 0.0), f)
		cam.rotation = Vector3(lerpf(_tilt.x, 0.12, f), 0.0, lerpf(_tilt.z, 1.25, f))
	_shade.color.a = smoothstep(SINKS * 0.6, SINKS + DARK, _at) * 0.90
	_text.modulate.a = smoothstep(SINKS + DARK * 0.5, SINKS + DARK, _at)


## A menu that was open gives the player back a moment later: not now.
func _physics_process(_delta: float) -> void:
	if on:
		_survivor.player.process_mode = Node.PROCESS_MODE_DISABLED


func _input(event: InputEvent) -> void:
	if not on:
		return
	get_viewport().set_input_as_handled()
	var tapped: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	if ready_for_more() and (tapped or event.is_action_pressed("menu_yes")):
		on = false
		visible = false
		again.emit()
