class_name PerformancePage
extends VBoxContainer
## The last page of the character screen: sliders for how far and how sharp the world is drawn (PerformanceSettings). Every
## track has a mark where the default is, and catches there.
##   up and down   which slider      left and right   move it      X   this one back to its default      or a finger on a track

const PLAIN := CharacterScreen.PLAIN
const DIM := CharacterScreen.DIM
const DARK := CharacterScreen.PICKED

var picked := 0
var settings: PerformanceSettings
var readout: PerformanceReadout
var _lines := {}                     ## id -> [line, name, slider, number]
var _does: Label
var _now: Label
var _dragged := ""
var _unsaved := false


## A track with its handle and the mark of the default under it.
class Track extends Control:
	const EDGE := 16.0               ## the handle needs room at both ends
	const TRACK_Y := 20.0
	var at := 0.0                    ## 0 to 1
	var default := 0.0
	var on := false

	func _init() -> void:
		custom_minimum_size = Vector2(780, 60)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func x_of(part: float) -> float:
		return EDGE + part * (size.x - EDGE * 2.0)

	func part_at(x: float) -> float:
		return clampf((x - EDGE) / (size.x - EDGE * 2.0), 0.0, 1.0)

	func _draw() -> void:
		var ink := DARK if on else PLAIN
		var here := x_of(at)
		var mark := x_of(default)
		draw_rect(Rect2(EDGE, TRACK_Y - 4, size.x - EDGE * 2.0, 8), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(EDGE, TRACK_Y - 4, here - EDGE, 8), Color(0.36, 0.27, 0.10) if on else CharacterScreen.GOLD)
		draw_rect(Rect2(mark - 1.5, TRACK_Y - 11, 3, 25), ink)
		var font := ThemeDB.fallback_font
		var wide := font.get_string_size("default", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, Vector2(clampf(mark - wide * 0.5, 0.0, size.x - wide), TRACK_Y + 32), "default", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink if on else DIM)
		draw_circle(Vector2(here, TRACK_Y), 13.0, ink)
		draw_circle(Vector2(here, TRACK_Y), 9.0, CharacterScreen.GOLD if not on else PLAIN)


func setup(settings_: PerformanceSettings) -> void:
	settings = settings_
	Player._bind("copy_report", [Player._key(KEY_C), Player._btn(JOY_BUTTON_Y)])
	add_theme_constant_override("separation", 4)
	for id: String in PerformanceSettings.LIST:
		var s: Dictionary = PerformanceSettings.LIST[id]
		var line := PanelContainer.new()
		var style := CharacterScreen.box(Color.TRANSPARENT)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 10
		style.content_margin_bottom = 6
		line.add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		line.add_child(row)
		var name_ := CharacterScreen.label(row, s.name, 30)
		name_.custom_minimum_size.x = 260
		var slider := Track.new()
		slider.default = _part(id, s.default)
		row.add_child(slider)
		var number := CharacterScreen.label(row, "", 30)
		number.custom_minimum_size.x = 250
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for l: Label in [name_, number]:
			l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		add_child(line)
		_lines[id] = [line, name_, slider, number]
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(gap)
	_does = CharacterScreen.label(self, "", 26)
	_does.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_does.custom_minimum_size.y = 76
	_now = CharacterScreen.label(self, "", 24, Color(0.86, 0.72, 0.46))
	var pad := not Input.get_connected_joypads().is_empty()
	CharacterScreen.label(self, "Left and right: move the slider      %s: back to default" % ("X" if pad else "R"), 22, DIM)


static func _part(id: String, value: float) -> float:
	var s: Dictionary = PerformanceSettings.LIST[id]
	return inverse_lerp(s.low, s.high, value)


func step(by: int) -> void:
	picked = posmod(picked + by, _lines.size())
	paint()


## One notch to the left or right.
func nudge(by: int) -> void:
	var id: String = _lines.keys()[picked]
	_put(id, float(settings.values[id]) + by * float(PerformanceSettings.LIST[id].step))


func reset() -> void:
	var id: String = _lines.keys()[picked]
	_put(id, PerformanceSettings.LIST[id].default)


## A finger or the mouse: down on a line, along it, up again.
func hear(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragged = ""
		if event.pressed:
			for id: String in _lines:
				if (_lines[id][0] as Control).get_global_rect().has_point(event.position):
					picked = _lines.keys().find(id)
					paint()
					if (_lines[id][2] as Control).get_global_rect().has_point(event.position):
						_dragged = id
						_drag(event.position)
	elif event.is_action_pressed("copy_report"):
		_copy()
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _dragged != "":
		_drag(event.position)


func _copy() -> void:
	var text := readout.report() if readout != null and readout.mode != PerformanceReadout.OFF else ""
	if text != "":
		DisplayServer.clipboard_set(text)
	_does.text = "Copied. Paste it to Claude in the chat." if text != "" else "Turn the readout on first and play for a little while."


func _drag(at: Vector2) -> void:
	var slider: Track = _lines[_dragged][2]
	var s: Dictionary = PerformanceSettings.LIST[_dragged]
	var part := slider.part_at(at.x - slider.global_position.x)
	if absf(slider.x_of(part) - slider.x_of(slider.default)) < 9.0:
		part = slider.default
	_put(_dragged, lerpf(s.low, s.high, part))


func _put(id: String, value: float) -> void:
	settings.put(id, value)
	_unsaved = true
	paint()


## The page is left: now it goes to the disk.
func stop() -> void:
	_dragged = ""
	if _unsaved:
		settings.save()
		_unsaved = false


func paint() -> void:
	var k := 0
	for id: String in _lines:
		var on := k == picked
		var l: Array = _lines[id]
		((l[0] as Control).get_theme_stylebox("panel") as StyleBoxFlat).bg_color = CharacterScreen.GOLD if on else Color(1, 1, 1, 0.05)
		for part: Label in [l[1], l[3]]:
			part.add_theme_color_override("font_color", DARK if on else PLAIN)
		l[2].at = _part(id, settings.values[id])
		l[2].on = on
		l[2].queue_redraw()
		l[3].text = _say(id)
		k += 1
	var picked_id: String = _lines.keys()[picked]
	var text: String = PerformanceSettings.LIST[picked_id].does
	var v := settings.values
	if picked_id == "trees" and v.trees > v.detail + 0.05:
		text += " That ends at %s now, so move Full detail up too." % _miles(v.detail)
	elif picked_id == "fog" and settings.fog_begin() < settings.meters("fog") - 1.0:
		text += " With this render distance it begins at %s." % _miles(settings.fog_begin() / PerformanceSettings.MILE)
	elif picked_id == "readout" and v.readout > 0.0:
		text += " Play for a minute where it is slow, then come back here and press %s: that copies a report for Claude." % ("Y" if not Input.get_connected_joypads().is_empty() else "C")
	elif picked_id == "detail" and v.detail > v.render:
		text += " The render distance ends it at %s now." % _miles(v.render)
	_does.text = text
	_count()


static func _miles(v: float) -> String:
	return ("%.2f" % v).rstrip("0").trim_suffix(".") + (" mile" if is_equal_approx(v, 1.0) else " miles")


func _say(id: String) -> String:
	var v: float = settings.values[id]
	if id == "zombies":
		return "%d" % roundi(v) if v > 0.0 else "none"
	if id == "readout":
		return ["off", "small", "full"][roundi(v)]
	if id == "frames":
		return "%d" % roundi(v) if v > 0.0 else "by itself"
	if id != "resolution":
		return _miles(v)
	var full: Vector2i = get_window().size if is_inside_tree() else Vector2i(1920, 1080)
	return "%d x %d" % [roundi(full.x * v), roundi(full.y * v)]


func _count() -> void:
	_now.text = "Now: %d frames per second" % roundi(Engine.get_frames_per_second())


func _process(_delta: float) -> void:
	if is_visible_in_tree() and Engine.get_process_frames() % 30 == 0:
		_count()
