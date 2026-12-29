class_name MapReader
extends CanvasLayer
## An unfolded paper map (PaperMaps) over the whole screen, from the lists of the inventory. With a pen, a pencil, crayons or markers
## among one's things one can draw on it, put signs on it and write words; all of it stays on that map. The world goes on.
##   Left stick   the hand over the map       Right stick   move the map        LT, RT   smaller, larger
##   A            do it (hold it for a line)   D-pad left, right   what to do    D-pad up, down   which pen
##   X            take back the last mark      B             fold it up
## Mouse: left button does it, right button moves the map, the wheel zooms. Fingers: one does it (or moves the map), two zoom.

const TOOLS := ["move", "line", "x", "circle", "check", "arrow", "house", "skull", "question", "star", "word", "rub"]
const NAMES := {"move": "Look", "line": "Draw", "word": "Write", "rub": "Rub out"}
const SPEED := 620.0                 ## pixels of the screen a second, for the hand and the map
const MOST_ZOOM := 2.4
const STEP := 2.5                    ## pixels of the map between two points of a line
const BAR := 118.0                   ## height of the row of tools
const LONGEST := 28                  ## letters
const KEYS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?'-"

var survivor: Survivor
var player: Player
var item := {}                       ## the map that is open, or {}
var tool := "move"
var ink := 0                         ## which of `inks`
var inks := []
var hand := Vector2.ZERO             ## where the hand is on the screen
var zoom := 1.0
var _lists: Control
var _root: Control
var _sheet: Control                  ## in pixels of the map; moved and scaled
var _picture: TextureRect
var _ink: Control                    ## the marks
var _bar: HBoxContainer
var _pen: Label
var _hint: Label
var _where: Label
var _cursor: Control
var _pts := PackedVector2Array()     ## the line that is being drawn
var _line: Line2D
var _held := false                   ## A or the left button is down
var _drag := false                   ## the right button is down
var _fingers := {}                   ## index -> where
var _two := false                    ## two fingers were down: what one does until it is lifted doesn't count
var _touch := false                  ## fingers were used last: no hand to be seen
var _mouse := Input.MOUSE_MODE_VISIBLE
var _typing := false
var _text := ""
var _key := 0
var _board: Control                  ## the letters
var _typed: Label
var _grid: GridContainer
var _word_at := Vector2.ZERO
var _tilt := Vector2i.ZERO


func setup(survivor_: Survivor) -> void:
	survivor = survivor_
	player = survivor.player
	layer = 21                       # (over everything, also what is written in the corners of the screen)
	_build()
	player.health.hurt_now.connect(func(_part: String, _kind: String, _much: float): close())


func is_open() -> bool:
	return not item.is_empty()


## Unfolds it. Returns why not, or "". lists: what is drawn anew after it.
func open(it: Dictionary, lists: Control) -> String:
	if player.vehicle != null and player.vehicle.linear_velocity.length() > 1.0:
		return "Not while you are driving."
	item = it
	_lists = lists
	inks = PaperMaps.inks(survivor.main.carry.every())
	ink = clampi(ink, 0, maxi(inks.size() - 1, 0))
	tool = "move" if inks.is_empty() else tool
	_picture.texture = PaperMaps.image(PaperMaps.key_of(it))
	var i := PaperMaps.info(it)
	var size := Vector2(i.w, i.h)
	_picture.size = size
	_sheet.size = size
	for c in _ink.get_children():
		_ink.remove_child(c)
		c.queue_free()
	for mark: Array in it.get("marks", []):
		_ink.add_child(PaperMaps.drawn(mark))
	_root.visible = true
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var room := _room()
	zoom = minf(room.x / size.x, room.y / size.y)
	_sheet.scale = Vector2.ONE * zoom
	_sheet.position = (room - size * zoom) * 0.5
	hand = room * 0.5
	_held = false
	_drag = false
	_fingers = {}
	_two = false
	_typing = false
	_board.visible = false
	survivor.main.bullets.noise("rustle", player.eyes(), -20.0)
	_paint()
	return ""


func close() -> void:
	if item.is_empty():
		return
	_end_line()
	item = {}
	_picture.texture = null
	_root.visible = false
	Input.mouse_mode = _mouse
	if is_instance_valid(_lists) and _lists.is_visible_in_tree():
		_lists.paint()


func _room() -> Vector2:
	return _root.size - Vector2(0, BAR)


## From the screen to the map.
func on_map(p: Vector2) -> Vector2:
	return (p - _sheet.position) / zoom


func to_screen(p: Vector2) -> Vector2:
	return p * zoom + _sheet.position


# ------------------------------------------------------------------ writing

func _can_write() -> bool:
	return not inks.is_empty() and (item.get("marks", []) as Array).size() < PaperMaps.MOST


func add(mark: Array) -> void:
	if not item.has("marks"):
		item["marks"] = []
	item.marks.append(mark)
	_ink.add_child(PaperMaps.drawn(mark))


func undo() -> void:
	var marks: Array = item.get("marks", [])
	if marks.is_empty():
		return
	_forget(marks.size() - 1)


func _forget(k: int) -> void:
	item.marks.remove_at(k)
	var c := _ink.get_child(k)
	_ink.remove_child(c)
	c.queue_free()
	if item.marks.is_empty():
		item.erase("marks")


## The hand comes down at a point of the screen.
func press(p: Vector2) -> void:
	_held = true
	var at := on_map(p)
	if tool == "move" or not Rect2(Vector2.ZERO, _sheet.size).has_point(at):
		return
	if tool == "rub":
		_rub(at)
		return
	if not _can_write():
		return
	var with: Array = inks[ink]
	if tool == "line":
		_pts = PackedVector2Array([at])
		_line = PaperMaps.line(with[0], Color(PaperMaps.INKS[with[0]].colors[with[1]][0], PaperMaps.INKS[with[0]].alpha), _pts)
		_sheet.add_child(_line)
	elif tool == "word":
		_word_at = at
		_held = false
		_type_on()
	else:
		add([with[0], with[1], at, tool])


## It moves over the paper. by: how far on the screen.
func drag(p: Vector2, by: Vector2) -> void:
	if not _held:
		return
	if tool == "move":
		_shift(by)
	elif tool == "rub":
		_rub(on_map(p))
	elif _line != null:
		var at := on_map(p).clamp(Vector2.ZERO, _sheet.size)
		if at.distance_to(_pts[-1]) >= maxf(STEP, 2.0 / zoom):
			_pts.append(at)
			_line.points = _pts


func lift() -> void:
	_held = false
	_end_line()


func _end_line() -> void:
	if _line == null:
		return
	_line.queue_free()
	_line = null
	add([inks[ink][0], inks[ink][1], _smooth(_pts)])


## A stick or a finger goes in steps: round them off, and leave out what makes no difference.
static func _smooth(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 4:
		return pts
	var out := PackedVector2Array([pts[0]])
	for k in range(1, pts.size() - 1):
		var p := (pts[k - 1] + pts[k] * 2.0 + pts[k + 1]) * 0.25
		var next := (pts[k] + pts[k + 1] * 2.0 + pts[mini(k + 2, pts.size() - 1)]) * 0.25
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, out[-1], next)) > 0.35 or p.distance_to(out[-1]) > 60.0:
			out.append(p)
	out.append(pts[-1])
	return out


## Pencil comes off again. Nothing else does.
func _rub(at: Vector2) -> void:
	var marks: Array = item.get("marks", [])
	for k in range(marks.size() - 1, -1, -1):
		if marks[k][0] == "pencil" and PaperMaps.away(marks[k], at) < 14.0 / zoom:
			_forget(k)
			return


# ------------------------------------------------------------------ moving

func _shift(by: Vector2) -> void:
	_sheet.position += by
	var room := _room()
	var size := _sheet.size * zoom
	for a in 2:
		# At least half the screen stays paper; a map smaller than the screen stays on it.
		var most: float = maxf(room[a] - size[a], room[a] * 0.5) if size[a] > room[a] * 0.5 else room[a] - size[a]
		_sheet.position[a] = clampf(_sheet.position[a], minf(room[a] * 0.5 - size[a], 0.0), most)


## around: the point of the screen that stays where it is.
func zoom_by(f: float, around: Vector2) -> void:
	var size := _sheet.size
	var room := _room()
	var was := on_map(around)
	zoom = clampf(zoom * f, minf(room.x / size.x, room.y / size.y) * 0.95, MOST_ZOOM)
	_sheet.scale = Vector2.ONE * zoom
	_sheet.position = around - was * zoom
	_shift(Vector2.ZERO)


func _tools() -> Array:
	var out := TOOLS.duplicate()
	if inks.is_empty():
		return ["move"]
	if not (item.get("marks", []) as Array).any(func(m): return m[0] == "pencil") and not inks.any(func(i): return i[0] == "pencil"):
		out.erase("rub")
	return out


func next_tool(by: int) -> void:
	var list := _tools()
	_end_line()
	tool = list[posmod(maxi(list.find(tool), 0) + by, list.size())]
	_paint()


func next_ink(by: int) -> void:
	if inks.is_empty():
		return
	_end_line()
	ink = posmod(ink + by, inks.size())
	if tool == "move":
		tool = "line"
	_paint()


# ------------------------------------------------------------------ letters

func _type_on() -> void:
	_typing = true
	_text = ""
	_key = 0
	_board.visible = true
	_letters()


func _type_off(keep: bool) -> void:
	_typing = false
	_board.visible = false
	if keep and _text.strip_edges() != "":
		add([inks[ink][0], inks[ink][1], _word_at, "=" + _text.strip_edges()])


func _letter(what: String) -> void:
	match what:
		"Space": _text += " "
		"Delete": _text = _text.left(-1)
		"Done":
			_type_off(true)
			return
		_: _text += what
	_text = _text.left(LONGEST)
	_letters()


func _letters() -> void:
	_typed.text = _text + "|"
	for k in _grid.get_child_count():
		var l: Label = _grid.get_child(k)
		l.add_theme_stylebox_override("normal", _chip(CharacterScreen.GOLD if k == _key else Color(1, 1, 1, 0.09)))
		l.add_theme_color_override("font_color", Color(0.10, 0.09, 0.07) if k == _key else CharacterScreen.PLAIN)


func _step_key(d: Vector2i) -> void:
	var n := _grid.get_child_count()
	_key = posmod(_key + d.x, n) if d.x != 0 else clampi(_key + d.y * _grid.columns, 0, n - 1)
	_letters()


# ------------------------------------------------------------------ buttons, mouse, fingers

func _process(delta: float) -> void:
	if item.is_empty():
		return
	if player.health.dead or not is_instance_valid(_lists) or not _lists.is_visible_in_tree():
		close()
		return
	if _typing:
		return
	var left := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var right := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var by := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	steer(left, right, by, delta)


func steer(left: Vector2, right: Vector2, by: float, delta: float) -> void:
	if right.length() > 0.15:
		_shift(-right * right.length() * SPEED * 1.5 * delta)
		_touch = false
	if absf(by) > 0.12:
		zoom_by(exp(by * 1.6 * delta), hand)
		_touch = false
	if left.length() > 0.12:
		_touch = false
		var room := _room()
		var to := hand + left * left.length() * SPEED * (0.55 if _held and tool == "line" else 1.0) * delta
		if _held and tool == "move":
			_shift(to - hand)
		# At the edge of the screen the map moves on under the hand.
		var edge := Rect2(Vector2.ZERO, room).grow(-90.0)
		var inside := to.clamp(edge.position, edge.end)
		if to != inside:
			_shift(inside - to)
			to = inside
		hand = to
		if tool != "move":
			drag(hand, Vector2.ZERO)
	_place_hand()


func _place_hand() -> void:
	_cursor.position = hand
	_cursor.visible = not _touch and not _typing
	var i := PaperMaps.info(item)
	var p := (on_map(hand) - Vector2(46, 46)) / (Vector2(i.w, i.h) - Vector2(92, 92))
	if p.x >= 0.0 and p.y >= 0.0 and p.x < 1.0 and p.y < 1.0:
		_where.text = "%s%d" % ["ABCDEFGHIJKLMNOP"[int(p.x * maxi(4, roundi((float(i.w) - 92.0) / 330.0)))], int(p.y * maxi(4, roundi((float(i.h) - 92.0) / 330.0))) + 1]
	else:
		_where.text = ""


## While a map is open no other button does anything.
func _input(event: InputEvent) -> void:
	if item.is_empty():
		return
	if event is InputEventScreenTouch:
		_finger(event)
	elif event is InputEventScreenDrag:
		_finger_moves(event)
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		pass                                 # (a finger, once more)
	elif event is InputEventMouseButton:
		_button_of_mouse(event)
	elif event is InputEventMouseMotion:
		_touch = false
		if _drag:
			_shift(event.relative)
		hand = event.position.clamp(Vector2.ZERO, _room())
		drag(event.position, event.relative)
	elif _typing:
		_type(event)
	elif event.is_action_pressed("menu_no") or event.is_action_pressed("character") or event.is_action_pressed("things"):
		close()
	elif event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A or event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		_touch = false
		if event.pressed:
			press(hand)
		else:
			lift()
	elif event.is_action_pressed("menu_left"):
		next_tool(-1)
	elif event.is_action_pressed("menu_right"):
		next_tool(1)
	elif event.is_action_pressed("menu_up"):
		next_ink(-1)
	elif event.is_action_pressed("menu_down"):
		next_ink(1)
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X or event is InputEventKey and event.pressed and event.keycode in [KEY_Z, KEY_BACKSPACE]:
		undo()
	get_viewport().set_input_as_handled()


func _button_of_mouse(event: InputEventMouseButton) -> void:
	_touch = false
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed and not _typing:
				zoom_by(1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15, event.position)
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			_drag = event.pressed
		MOUSE_BUTTON_LEFT:
			if not event.pressed:
				lift()
			elif not _tap(event.position):
				press(event.position)


func _finger(event: InputEventScreenTouch) -> void:
	_touch = true
	if event.pressed:
		_fingers[event.index] = event.position
		if _fingers.size() == 1:
			_two = false
			if not _tap(event.position):
				press(event.position)
		elif not _typing:
			# The second finger: it was no line after all.
			_two = true
			_held = false
			if _line != null:
				_line.queue_free()
				_line = null
	else:
		_fingers.erase(event.index)
		if _fingers.is_empty():
			lift()


func _finger_moves(event: InputEventScreenDrag) -> void:
	if not _fingers.has(event.index):
		return
	var was: Array = _fingers.values()
	_fingers[event.index] = event.position
	if _fingers.size() == 1:
		if not _two:
			drag(event.position, event.relative)
		return
	var now: Array = _fingers.values()
	var mid: Vector2 = (now[0] + now[1]) * 0.5
	_shift(mid - (was[0] + was[1]) * 0.5)
	zoom_by(maxf((now[0] as Vector2).distance_to(now[1]), 20.0) / maxf((was[0] as Vector2).distance_to(was[1]), 20.0), mid)


## Something of the menus under a finger or the mouse? True if there was.
func _tap(p: Vector2) -> bool:
	if _typing:
		for k in _grid.get_child_count():
			var l: Label = _grid.get_child(k)
			if l.get_global_rect().has_point(p):
				_key = k
				_letter(l.text)
				return true
		if not _board.get_global_rect().has_point(p):
			_type_off(true)
		return true
	for c: Control in _bar.get_children():
		if c.has_meta("tool") and c.get_global_rect().grow(4).has_point(p):
			_end_line()
			var what: String = c.get_meta("tool")
			match what:
				"close": close()
				"undo": undo()
				"ink": next_ink(1)
				_:
					tool = what
					_paint()
			return true
	return p.y > _room().y


func _type(event: InputEvent) -> void:
	if event is InputEventKey:
		if not event.pressed:
			return
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER: _letter("Done")
			KEY_ESCAPE: _type_off(false)
			KEY_BACKSPACE: _letter("Delete")
			_:
				if event.unicode >= 32:
					_letter(char(event.unicode))
		return
	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var a := 0 if event.axis == JOY_AXIS_LEFT_X else 1
			if absf(event.axis_value) < 0.35:
				_tilt[a] = 0
			elif absf(event.axis_value) > 0.6 and _tilt[a] == 0:
				_tilt[a] = int(signf(event.axis_value))
				_step_key(Vector2i(_tilt.x, 0) if a == 0 else Vector2i(0, _tilt.y))
		return
	for way: Array in [["menu_left", Vector2i.LEFT], ["menu_right", Vector2i.RIGHT], ["menu_up", Vector2i.UP], ["menu_down", Vector2i.DOWN]]:
		if event.is_action_pressed(way[0]):
			_step_key(way[1])
			return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A: _letter((_grid.get_child(_key) as Label).text)
			JOY_BUTTON_X: _letter("Delete")
			JOY_BUTTON_Y: _letter("Space")
			JOY_BUTTON_START: _letter("Done")
			JOY_BUTTON_B: _type_off(false)


# ------------------------------------------------------------------ to look at

static func _chip(c: Color) -> StyleBoxFlat:
	var s := CharacterScreen.box(c, 8)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


## One of the signs of the row of tools, drawn as on the map.
class Sign extends Control:
	var what := ""
	var color := Color.WHITE

	func _draw() -> void:
		var mid := size * 0.5
		match what:
			"move":
				for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					draw_line(mid, mid + d * 18.0, color, 3.0)
					draw_colored_polygon(PackedVector2Array([mid + d * 25.0, mid + d * 15.0 + d.orthogonal() * 7.0, mid + d * 15.0 - d.orthogonal() * 7.0]), color)
			"line":
				draw_polyline(PackedVector2Array([mid + Vector2(-22, 10), mid + Vector2(-12, -6), mid + Vector2(-3, 8), mid + Vector2(8, -10), mid + Vector2(22, 4)]), color, 4.0, true)
			"word":
				draw_string(preload("res://fonts/PatrickHand-Regular.ttf"), mid + Vector2(-22, 13), "Abc", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, color)
			"rub":
				draw_colored_polygon(PackedVector2Array([mid + Vector2(-20, 8), mid + Vector2(-4, -14), mid + Vector2(20, -8), mid + Vector2(4, 14)]), Color(0.92, 0.56, 0.60))
			"undo":
				draw_arc(mid + Vector2(2, 3), 15.0, -PI * 0.9, PI * 0.45, 16, color, 4.0, true)
				draw_colored_polygon(PackedVector2Array([mid + Vector2(-22, 4), mid + Vector2(-4, 3), mid + Vector2(-14, -11)]), color)
			"close":
				draw_line(mid - Vector2(14, 14), mid + Vector2(14, 14), color, 5.0, true)
				draw_line(mid - Vector2(-14, 14), mid + Vector2(-14, 14), color, 5.0, true)
			_:
				for pts: PackedVector2Array in PaperMaps.strokes(["pen", 0, mid / PaperMaps.BIG * 0.0, what]):
					var at := PackedVector2Array()
					for p in pts:
						at.append(mid + p * 0.68 + (Vector2(-14, 13) if what == "arrow" else Vector2.ZERO))
					draw_polyline(at, color, 3.5, true)


func _paint() -> void:
	for c in _bar.get_children():
		_bar.remove_child(c)
		c.queue_free()
	var color := CharacterScreen.PLAIN
	if not inks.is_empty():
		color = PaperMaps.INKS[inks[ink][0]].colors[inks[ink][1]][0]
	for what: String in _tools():
		_tool(what, what == tool)
	if not inks.is_empty():
		var pot := PanelContainer.new()
		pot.add_theme_stylebox_override("panel", _chip(Color(0.95, 0.92, 0.84)))
		pot.set_meta("tool", "ink")
		var dot := ColorRect.new()
		dot.color = color
		dot.custom_minimum_size = Vector2(46, 46)
		pot.add_child(dot)
		_bar.add_child(pot)
		_tool("undo", false)
	_tool("close", false)
	var pad := not Input.get_connected_joypads().is_empty()
	_pen.text = "You have nothing to write with. A pen, a pencil, a crayon or a marker will do." if inks.is_empty() else "%s   %s" % [NAMES.get(tool, PaperMaps.SAY.get(tool, "")), PaperMaps.say_ink(inks[ink]) if not tool in ["move", "rub"] else ""]
	_hint.text = ("Sticks  Move     LT RT  Zoom     " if pad else "Right button  Move     Wheel  Zoom     ") + ("" if inks.is_empty() else "A  %s     D-pad  Tool, pen     X  Take back     " % ("Hold to draw" if tool == "line" else "Do it") if pad else "Left button  Do it     Arrows  Tool, pen     Z  Take back     ") \
		+ ("B  Fold it up" if pad else "Esc  Fold it up")
	_place_hand()
	_cursor.queue_redraw()


func _tool(what: String, on: bool) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _chip(CharacterScreen.GOLD if on else Color(1, 1, 1, 0.09)))
	p.set_meta("tool", what)
	var s := Sign.new()
	s.what = what
	s.color = Color(0.12, 0.10, 0.08) if on else CharacterScreen.PLAIN
	s.custom_minimum_size = Vector2(54, 46)
	p.add_child(s)
	_bar.add_child(p)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	_root.clip_contents = true
	add_child(_root)
	var table := ColorRect.new()
	table.color = Color(0.13, 0.10, 0.08)
	table.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(table)
	_sheet = Control.new()
	_root.add_child(_sheet)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sheet.add_child(_picture)
	_ink = Control.new()
	_sheet.add_child(_ink)
	_cursor = Control.new()
	_cursor.draw.connect(_draw_hand)
	_root.add_child(_cursor)
	var low := ColorRect.new()
	low.color = Color(0.07, 0.065, 0.06)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.offset_top = -BAR
	_root.add_child(low)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 8)
	_bar.position = Vector2(20, 10)
	low.add_child(_bar)
	_hint = CharacterScreen.label(low, "", 22, CharacterScreen.DIM)
	_hint.position = Vector2(22, 80)
	_pen = CharacterScreen.label(low, "", 28, CharacterScreen.GOLD)
	_pen.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pen.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_pen.offset_top = 18
	_pen.offset_right = -24
	_where = CharacterScreen.label(low, "", 28, CharacterScreen.PLAIN)
	_where.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_where.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_where.offset_top = 66
	_where.offset_right = -24
	_board = PanelContainer.new()
	_board.add_theme_stylebox_override("panel", _chip(Color(0.085, 0.08, 0.075, 0.97)))
	_board.visible = false
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_board.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_board)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_board.add_child(col)
	_typed = CharacterScreen.label(col, "", 46)
	_typed.add_theme_font_override("font", preload("res://fonts/PatrickHand-Regular.ttf"))
	_grid = GridContainer.new()
	_grid.columns = 9
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	col.add_child(_grid)
	for k in KEYS.length() + 3:
		var l := CharacterScreen.label(_grid, KEYS[k] if k < KEYS.length() else ["Space", "Delete", "Done"][k - KEYS.length()], 34)
		l.custom_minimum_size = Vector2(96, 58)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## Where the hand is: a ring, or the point of what is in it.
func _draw_hand() -> void:
	var c := Color(0.10, 0.09, 0.08)
	if tool in ["move", "rub"] or inks.is_empty():
		_cursor.draw_arc(Vector2.ZERO, 15.0, 0, TAU, 24, Color.WHITE, 5.0, true)
		_cursor.draw_arc(Vector2.ZERO, 15.0, 0, TAU, 24, c, 2.0, true)
		return
	var with: Array = inks[ink]
	var color: Color = PaperMaps.INKS[with[0]].colors[with[1]][0]
	var w := {"pen": 9.0, "pencil": 9.0, "crayon": 14.0, "marker": 17.0, "highlighter": 18.0}[with[0]] as float
	var d := Vector2(0.62, -0.78)
	var n := d.orthogonal() * w * 0.5
	var body := color if with[0] in ["crayon", "marker", "highlighter"] else Color(0.93, 0.76, 0.24) if with[0] == "pencil" else Color(0.90, 0.90, 0.88)
	_cursor.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, d * 22.0 + n, d * 22.0 - n]), color if with[0] != "pencil" else Color(0.86, 0.72, 0.52))
	_cursor.draw_colored_polygon(PackedVector2Array([d * 22.0 + n, d * 120.0 + n, d * 120.0 - n, d * 22.0 - n]), body)
	_cursor.draw_polyline(PackedVector2Array([Vector2.ZERO, d * 22.0 + n, d * 120.0 + n, d * 120.0 - n, d * 22.0 - n, Vector2.ZERO]), c, 2.0, true)
