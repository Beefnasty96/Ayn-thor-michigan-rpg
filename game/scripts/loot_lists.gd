class_name LootLists
extends HBoxContainer
## Two lists side by side: what is in the furniture (or trunk, or box) and what the player carries. The stick or D-pad picks,
## A puts it on the other side. A part of Searcher's menu.

signal moved                         ## something changed hands
signal refused(why: String)

const ROWS := 8                      ## lines to see at once
const PLAIN := Color(0.93, 0.91, 0.86)
const FAINT := Color(0.62, 0.60, 0.56)
const PICKED := Color(0.13, 0.11, 0.08)

var carry: Carry
var there: Array = []                ## what is in it
var most := 0.0                      ## pounds it holds
var side := 0                        ## 0 what is there, 1 what is carried
var at := [0, 0]
var _cols := []                      ## [head, list] of each side
var _stick := Vector2i.ZERO


func _init() -> void:
	add_theme_constant_override("separation", 26)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		add_child(col)
		var head := Label.new()
		head.add_theme_font_size_override("font_size", 24)
		head.add_theme_color_override("font_color", Color(0.95, 0.85, 0.60))
		col.add_child(head)
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 4)
		list.custom_minimum_size = Vector2(430, ROWS * 46)
		col.add_child(list)
		_cols.append([head, list])
		if k == 0:
			add_child(VSeparator.new())


func show_things(there_: Array, most_: float) -> void:
	there = there_
	most = most_
	side = 0 if not there.is_empty() or carry.list.is_empty() else 1
	at = [0, 0]
	paint()


func _list(k: int) -> Array:
	return there if k == 0 else carry.list


func paint() -> void:
	for k in 2:
		var list := _list(k)
		at[k] = clampi(at[k], 0, maxi(list.size() - 1, 0))
		(_cols[k][0] as Label).text = "In here" if k == 0 else "You carry   %.0f / %.0f lb" % [carry.weight(), carry.limit()]
		var box: VBoxContainer = _cols[k][1]
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
		if list.is_empty():
			_row(box, "Empty" if k == 0 else "Nothing", "", false, FAINT)
		var from := clampi(at[k] - ROWS / 2, 0, maxi(list.size() - ROWS, 0))
		for i in range(from, mini(from + ROWS, list.size())):
			var it: Dictionary = list[i]
			_row(box, Items.title(it), Items.note(it), k == side and i == at[k], PLAIN)


func _row(to: Control, text: String, note: String, picked: bool, color: Color) -> void:
	var line := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.86, 0.70, 0.36) if picked else Color(1, 1, 1, 0.05)
	box.set_corner_radius_all(4)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	line.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	line.add_child(row)
	for t: String in [text, note]:
		var l := Label.new()
		l.text = t
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", PICKED if picked else color)
		row.add_child(l)
		if t == text:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
	to.add_child(line)


## True if it did something with the button.
func hear(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var k := 0 if event.axis == JOY_AXIS_LEFT_X else 1
			if absf(event.axis_value) < 0.35:
				_stick[k] = 0
			elif absf(event.axis_value) > 0.6 and _stick[k] == 0:
				_stick[k] = 1
				_go(Vector2i(int(signf(event.axis_value)), 0) if k == 0 else Vector2i(0, int(signf(event.axis_value))))
			return true
		return false
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed:
			_tap(event.position)
		return true
	if event.is_action_pressed("menu_up"):
		_go(Vector2i(0, -1))
	elif event.is_action_pressed("menu_down"):
		_go(Vector2i(0, 1))
	elif event.is_action_pressed("menu_left"):
		_go(Vector2i(-1, 0))
	elif event.is_action_pressed("menu_right"):
		_go(Vector2i(1, 0))
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		move()
	else:
		return false
	return true


func _go(d: Vector2i) -> void:
	if d.x != 0:
		side = clampi(side + d.x, 0, 1)
	else:
		var n := _list(side).size()
		if n > 0:
			at[side] = posmod(at[side] + d.y, n)
	paint()


func _tap(where: Vector2) -> void:
	for k in 2:
		var rows: VBoxContainer = _cols[k][1]
		var list := _list(k)
		var from := clampi(at[k] - ROWS / 2, 0, maxi(list.size() - ROWS, 0))
		for i in rows.get_child_count():
			if (rows.get_child(i) as Control).get_global_rect().has_point(where) and from + i < list.size():
				side = k
				at[k] = from + i
				move()
				return


## The picked thing changes sides.
func move() -> void:
	var list := _list(side)
	if list.is_empty():
		return
	var it: Dictionary = list[at[side]]
	if side == 0:
		if not carry.take(it):
			refused.emit("That is too heavy to carry with all the rest.")
			return
		there.erase(it)
	else:
		if Items.weight_of(there) + Items.weight(it) > most:
			refused.emit("There is no room for it in here.")
			return
		carry.drop(it)
		Items.add(there, it)
	paint()
	moved.emit()
