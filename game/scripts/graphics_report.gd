extends CanvasLayer
## Bottom left on the screen: which version this is and on what graphics chip it runs, and in red what the chip or
## Godot's renderer refused (a shader that is refused is drawn white). Phones have limits a PC doesn't, and a picture
## of the screen is all we get to see of them. An autoload, so that it listens before the first shader is loaded.

const SHOWN := 3            ## different errors on screen
const LONG := 170           ## letters of each

var _ears := Ears.new()
var _label := Label.new()
var _errors := Label.new()
var _seen := -1


class Ears extends Logger:
	var lock := Mutex.new()
	var found := {}         ## message -> how often
	var heard := 0

	## Comes from any thread, and must not cause errors itself.
	func _log_error(_function: String, file: String, _line: int, code: String, rationale: String, _editor: bool,
			type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_WARNING or type == ERROR_TYPE_SCRIPT:
			return
		if type != ERROR_TYPE_SHADER and not (file.contains("rendering") or file.contains("vulkan") or file.contains("shader")):
			return
		var text := (rationale if rationale != "" else code).strip_edges().replace("\n", " ")
		if type == ERROR_TYPE_SHADER:
			text = file.get_file() + ": " + text
		lock.lock()
		if found.has(text) or found.size() < 20:
			found[text] = int(found.get(text, 0)) + 1
			heard += 1
		lock.unlock()


func _init() -> void:
	OS.add_logger(_ears)


func _ready() -> void:
	layer = 20
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	for l: Label in [_errors, _label]:
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 5)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
	_errors.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_errors.hide()
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	_label.text = "%s  %s  Vulkan %s" % ["v" + version if version != "" else "test version",
		RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()]
	_label.modulate.a = 0.7
	# Test pictures stay clean.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hud=0"):
			hide()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_show_errors)
	add_child(timer)


func _show_errors() -> void:
	if _ears.heard == _seen:
		return
	_ears.lock.lock()
	_seen = _ears.heard
	var found := _ears.found.duplicate()
	_ears.lock.unlock()
	if found.is_empty():
		return
	var lines := PackedStringArray()
	for text: String in found.keys().slice(0, SHOWN):
		lines.append("%s (%d x)" % [text.left(LONG), found[text]])
	if found.size() > SHOWN:
		lines.append("and %d more" % (found.size() - SHOWN))
	_errors.text = "\n".join(lines)
	_errors.show()


func _exit_tree() -> void:
	OS.remove_logger(_ears)
