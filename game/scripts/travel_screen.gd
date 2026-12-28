class_name TravelScreen
extends CanvasLayer
## Where to? Type an address and go there, or pick one of the towns. Select on the Thor, T on a keyboard.
## The letters are on the screen: D-pad or left stick and A, or tap them; a real keyboard works, too.
##   A press the key / go   X delete   Y space   R1, L1 to the list and back   Start go to the first one   B close

signal picked(place: Dictionary)     ## one of AddressBook.find
signal town_picked(index: int)

const KEYS := ["1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,-/"]
const WIDE := [["Space", 4], ["Delete", 3], ["Clear", 3]]
const LINES := 8                     ## of the list that are seen at once
const WAIT := 0.22                   ## seconds after the last letter before looking
const PLAIN := Color(0.93, 0.91, 0.86)
const DIM := Color(0.68, 0.66, 0.61)
const PICKED := Color(0.13, 0.11, 0.08)
const GOLD := Color(0.86, 0.70, 0.36)

var player: Player
var towns := []                      ## names, for when nothing is typed
var here := Callable()               ## () -> where the player is, world meters
var text := ""
var results := []
var busy := false                    ## looking
var _root: Control
var _field: Label
var _status: Label
var _keys := []                      ## [{"x", "y", "w" (in keys), "say", "box"}]
var _rows: Array[PanelContainer] = []
var _key := 0
var _line := -1                      ## picked line of the list, -1: the letters have it
var _top := 0
var _due := -1.0
var _asked := 0
var _task := -1
var _answer := []
var _mutex := Mutex.new()
var _stick := Vector2i.ZERO
var _held := Vector2i.ZERO
var _repeat := 0.0
var _asleep := 0
var _mouse := Input.MOUSE_MODE_VISIBLE
var _styles := {}


func setup(player_: Player, towns_: Array, here_: Callable) -> void:
	player = player_
	towns = towns_
	here = here_
	layer = 8


func _ready() -> void:
	_build()
	visible = false


func _exit_tree() -> void:
	_asked += 1
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	_asleep = 0
	_line = -1
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player.vehicle != null:       # it would go on as it was last told to
		player.vehicle.gas = 0.0
		player.vehicle.brake = 0.0
		player.vehicle.steer_input = 0.0
		player.vehicle.handbrake = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	WorkerThreadPool.add_task(AddressBook.load_list)      # so it is ready when the first letters are
	_changed(0.0)


func close() -> void:
	visible = false
	_asked += 1
	_asleep = 3                      # or the button that chose something would make them jump, too
	Input.mouse_mode = _mouse


func _physics_process(_delta: float) -> void:
	if _asleep > 0:
		_asleep -= 1
		if _asleep == 0:
			player.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_mutex.lock()
		var a := _answer
		_mutex.unlock()
		if not a.is_empty() and a[0] == _asked:
			_show(a[1])
	if not visible:
		return
	if _due >= 0.0:
		_due -= delta
		if _due < 0.0:
			if _task >= 0:
				_due = 0.05          # the one before is still stopping
			else:
				_look()
	# A direction that is held goes on.
	var way := _held if _held != Vector2i.ZERO else _stick
	if way == Vector2i.ZERO:
		return
	_repeat -= delta
	if _repeat <= 0.0:
		_repeat = 0.11
		_move(way)


# ------------------------------------------------------------------ looking

func _changed(wait := WAIT) -> void:
	_asked += 1
	_field.text = text.to_upper() + "|" if text != "" else "|"
	_top = 0
	if _line > 0:
		_line = 0
	if text.strip_edges() == "":
		_due = -1.0
		busy = false
		results = []
		for k in towns.size():
			results.append({"title": towns[k], "place": "", "note": "", "flags": 0, "town": k})
		_status.text = "Type an address, like 415 E Front St, or a state campground"
	else:
		busy = true
		_due = wait
	_paint()


func _look() -> void:
	var what := text
	var at: Vector2 = here.call()
	var n := _asked
	_task = WorkerThreadPool.add_task(func():
		var found := AddressBook.find(what, at, func(): return n != _asked)
		_mutex.lock()
		_answer = [n, found]
		_mutex.unlock())


func _show(found: Array) -> void:
	busy = false
	results = found
	_line = mini(_line, results.size() - 1)
	_status.text = "Nothing found. Check the spelling, or leave out the city." if found.is_empty() else ("1 found" if found.size() == 1 else "%d found, nearest first" % found.size())
	_paint()


func _go(k: int) -> void:
	if k < 0 or k >= results.size() or busy:
		return
	var r: Dictionary = results[k]
	close()
	if r.has("town"):
		town_picked.emit(int(r.town))
	else:
		picked.emit(r)


# ------------------------------------------------------------------ buttons, keys and fingers

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_tap(event.position)
	elif event is InputEventMouseButton:
		if event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_tap(event.position)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_scroll(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif event is InputEventKey:
		if event.pressed:
			_type(event)
	elif event is InputEventJoypadButton:
		_button(event)
	elif event is InputEventJoypadMotion:
		var s := _stick
		if event.axis == JOY_AXIS_LEFT_X:
			s = Vector2i(_push(event.axis_value, s.x), s.y)
		elif event.axis == JOY_AXIS_LEFT_Y:
			s = Vector2i(s.x, _push(event.axis_value, s.y))
		if s != _stick:
			_stick = s
			_repeat = 0.38
			if s != Vector2i.ZERO:
				_move(s)
	get_viewport().set_input_as_handled()


static func _push(v: float, now: int) -> int:
	return int(signf(v)) if absf(v) > (0.35 if now != 0 else 0.6) else 0


func _button(event: InputEventJoypadButton) -> void:
	var ways := {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}
	if ways.has(event.button_index):
		_held = ways[event.button_index] if event.pressed else Vector2i.ZERO
		_repeat = 0.38
		if event.pressed:
			_move(_held)
		return
	if not event.pressed:
		return
	match event.button_index:
		JOY_BUTTON_A:
			if _line >= 0:
				_go(_line)
			else:
				_press(_keys[_key].say)
		JOY_BUTTON_B, JOY_BUTTON_BACK:
			close()
		JOY_BUTTON_X:
			_press("Delete")
		JOY_BUTTON_Y:
			_press("Space")
		JOY_BUTTON_START:
			_go(maxi(_line, 0))
		JOY_BUTTON_RIGHT_SHOULDER:
			_line = maxi(_line, 0) if not results.is_empty() else -1
			_paint()
		JOY_BUTTON_LEFT_SHOULDER:
			_line = -1
			_paint()


func _type(event: InputEventKey) -> void:
	match event.keycode:
		KEY_ESCAPE:
			close()
		KEY_ENTER, KEY_KP_ENTER:
			_go(maxi(_line, 0))
		KEY_BACKSPACE:
			_press("Delete")
		KEY_DOWN:
			_line = mini(_line + 1, results.size() - 1)
			_paint()
		KEY_UP:
			_line = maxi(_line - 1, -1)
			_paint()
		_:
			if event.unicode >= 32 and event.unicode < 127:
				_press(char(event.unicode))


func _press(key: String) -> void:
	match key:
		"Space":
			if text != "" and not text.ends_with(" "):
				text += " "
		"Delete":
			text = text.left(-1)
		"Clear":
			text = ""
		_:
			if text.length() < 60:
				text += key.to_lower()
	_changed()


func _move(way: Vector2i) -> void:
	if _line >= 0:
		if way.x < 0:
			_line = -1
		elif way.y != 0:
			_line = clampi(_line + way.y, 0, results.size() - 1)
		_paint()
		return
	var k: Dictionary = _keys[_key]
	var middle := float(k.x) + float(k.w) * 0.5
	var best := -1
	var near := INF
	for q in _keys.size():
		var o: Dictionary = _keys[q]
		var c := float(o.x) + float(o.w) * 0.5
		var off := INF
		if way.y != 0 and o.y == k.y + way.y:
			off = absf(c - middle)
		elif way.x != 0 and o.y == k.y and (c - middle) * way.x > 0.0:
			off = absf(c - middle)
		if off < near:
			near = off
			best = q
	if best >= 0:
		_key = best
	elif way.x > 0 and not results.is_empty():
		_line = _top
	_paint()


func _tap(at: Vector2) -> void:
	for q in _keys.size():
		if (_keys[q].box as Control).get_global_rect().has_point(at):
			_key = q
			_line = -1
			_press(_keys[q].say)
			return
	for q in _rows.size():
		if _rows[q].visible and _rows[q].get_global_rect().has_point(at):
			_go(_top + q)
			return
	for part: String in ["Close", "More", "Back"]:
		var c: Control = _root.find_child(part, true, false)
		if c != null and c.visible and c.get_global_rect().has_point(at):
			if part == "Close":
				close()
			else:
				_scroll(LINES if part == "More" else -LINES)


func _scroll(by: int) -> void:
	_top = clampi(_top + by, 0, maxi(results.size() - LINES, 0))
	if _line >= 0:
		_line = clampi(_line, _top, _top + LINES - 1)
	_paint()


# ------------------------------------------------------------------ what it looks like

func _paint() -> void:
	for q in _keys.size():
		var on := _line < 0 and q == _key
		var box: PanelContainer = _keys[q].box
		box.add_theme_stylebox_override("panel", _styles.on if on else _styles.key)
		(box.get_child(0) as Label).add_theme_color_override("font_color", PICKED if on else PLAIN)
	if busy:
		_status.text = "Looking..."
	if _line >= 0:
		_top = clampi(_top, _line - LINES + 1, _line)
	for q in _rows.size():
		var n := _top + q
		var row := _rows[q]
		row.visible = n < results.size()
		if not row.visible:
			continue
		var r: Dictionary = results[n]
		var on := n == _line
		row.add_theme_stylebox_override("panel", _styles.on if on else _styles.row)
		row.modulate.a = 0.45 if busy else 1.0
		var title: Label = row.get_child(0).get_child(0)
		var place: Label = row.get_child(0).get_child(1)
		title.text = r.title
		var notes := [r.place, r.note, "estimated number" if int(r.flags) & AddressBook.ESTIMATED and r.note != "street" else "",
			"no building on the map" if int(r.flags) & AddressBook.NO_BUILDING and not r.note in ["street", "campground"] else ""].filter(func(s): return s != "")
		place.text = "   ".join(notes)
		place.visible = place.text != ""
		title.add_theme_color_override("font_color", PICKED if on else PLAIN)
		place.add_theme_color_override("font_color", PICKED if on else DIM)
	(_root.find_child("Back", true, false) as Control).visible = _top > 0
	(_root.find_child("More", true, false) as Control).visible = _top + LINES < results.size()


func _build() -> void:
	for s: Array in [["key", Color(0.17, 0.18, 0.19)], ["on", GOLD], ["row", Color(0.11, 0.115, 0.12)], ["field", Color(0.02, 0.02, 0.025)]]:
		var b := StyleBoxFlat.new()
		b.bg_color = s[1]
		b.set_corner_radius_all(8)
		b.content_margin_left = 16
		b.content_margin_right = 16
		b.content_margin_top = 6
		b.content_margin_bottom = 6
		_styles[s[0]] = b
	_root = ColorRect.new()
	(_root as ColorRect).color = Color(0.05, 0.055, 0.06, 0.97)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var edge := MarginContainer.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 44)
	_root.add_child(edge)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 22)
	edge.add_child(page)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	page.add_child(head)
	_label(head, "Where to?", 44, PLAIN)
	var field := PanelContainer.new()
	field.add_theme_stylebox_override("panel", _styles.field)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(field)
	_field = _label(field, "|", 44, GOLD)
	_field.clip_text = true
	_field.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_small(head, "Close")
	var both := HBoxContainer.new()
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	both.add_theme_constant_override("separation", 36)
	page.add_child(both)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.25
	left.add_theme_constant_override("separation", 10)
	both.add_child(left)
	for y in KEYS.size() + 1:
		var line := HBoxContainer.new()
		line.size_flags_vertical = Control.SIZE_EXPAND_FILL
		line.add_theme_constant_override("separation", 10)
		left.add_child(line)
		var x := 0
		var row: Array = WIDE if y == KEYS.size() else Array((KEYS[y] as String).split("")).map(func(c): return [c, 1])
		for c: Array in row:
			var box := PanelContainer.new()
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.size_flags_vertical = Control.SIZE_EXPAND_FILL
			box.size_flags_stretch_ratio = c[1]
			box.custom_minimum_size.x = 60
			line.add_child(box)
			var l := _label(box, String(c[0]).to_upper() if c[1] == 1 else c[0], 42 if c[1] == 1 else 32, PLAIN)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_keys.append({"x": x, "y": y, "w": c[1], "say": c[0], "box": box})
			x += c[1]
	_key = 0
	_label(left, "A  Press     X  Delete     Y  Space     R1  To the list     Start  Go     B  Close", 24, DIM)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	both.add_child(right)
	_status = _label(right, "", 26, DIM)
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for q in LINES:
		var row := PanelContainer.new()
		row.custom_minimum_size.y = 90
		row.clip_contents = true
		var two := VBoxContainer.new()
		two.alignment = BoxContainer.ALIGNMENT_CENTER
		two.add_theme_constant_override("separation", -4)
		row.add_child(two)
		_label(two, "", 32, PLAIN).clip_text = true
		_label(two, "", 32, PLAIN).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_label(two, "", 23, DIM).clip_text = true
		_label(two, "", 23, DIM).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		right.add_child(row)
		_rows.append(row)
	var pages := HBoxContainer.new()
	pages.custom_minimum_size.y = 44
	pages.add_theme_constant_override("separation", 12)
	right.add_child(pages)
	_small(pages, "Back")
	_small(pages, "More")


func _small(to: Node, what: String) -> void:
	var box := PanelContainer.new()
	box.name = what
	box.add_theme_stylebox_override("panel", _styles.key)
	to.add_child(box)
	_label(box, what, 28, PLAIN)


func _label(to: Node, what: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = what
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	to.add_child(l)
	return l
