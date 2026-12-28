class_name LootLists
extends HBoxContainer
## Two lists side by side: what is in the furniture (or trunk, or lies around) and what the player carries. The stick or D-pad picks,
## A puts one on the other side, Y goes to put it down somewhere in the room, RT moves everything. A part of Searcher's menu and of
## the character screen. Things that are alike are one line.

signal moved                         ## something changed hands
signal refused(why: String)
signal placing(it: Dictionary)       ## the player wants to put this down: it is on them now

const ROWS := 8                      ## lines to see at once
const PLAIN := Color(0.93, 0.91, 0.86)
const FAINT := Color(0.62, 0.60, 0.56)
const PICKED := Color(0.13, 0.11, 0.08)

var carry: Carry
var place: ItemPlace
var there: Array:                    ## what is in it
	get: return place.items() if place != null else []
var side := 0                        ## 0 what is there, 1 what is carried
var at := [0, 0]
var rows := ROWS
var _groups := [[], []]              ## of each side: [{"title", "note", "all": [items]}, ...]
var _cols := []                      ## [head, list] of each side
var _stick := Vector2i.ZERO
var _pulled := false                 ## RT is down
var _held := Vector2i.ZERO           ## the direction that is held, and how long until it goes on
var _again := 0.0


func _init() -> void:
	Player._bind("item_place", [Player._key(KEY_P), Player._btn(JOY_BUTTON_Y)])
	Player._bind("item_all", [Player._key(KEY_R), Player._axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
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
		list.custom_minimum_size = Vector2(430, rows * 46)
		col.add_child(list)
		_cols.append([head, list])
		if k == 0:
			add_child(VSeparator.new())


## More lines, for a bigger window.
func set_rows(n: int) -> void:
	rows = n
	for k in 2:
		(_cols[k][1] as Control).custom_minimum_size.y = rows * 46


## What to press for what.
static func hint(pad: bool) -> String:
	return "A   Take or put back      Y   Put down in the room      RT   Move all" if pad else "Enter   Take or put back      P   Put down in the room      R   Move all"


func show_things(place_: ItemPlace) -> void:
	place = place_
	place.look()
	side = 0 if not there.is_empty() or carry.list.is_empty() else 1
	at = [0, 0]
	_pulled = true                       # (whatever is held while it opens)
	paint()


func _list(k: int) -> Array:
	return there if k == 0 else carry.list


func _group(list: Array) -> Array:
	var out := []
	var by := {}
	for it: Dictionary in list:
		var title := Items.title(it)
		var note := Items.note(it)
		var key := title + "|" + (note if not note.begins_with("x ") else "")
		if not by.has(key):
			by[key] = {"title": title, "note": note, "all": []}
			out.append(by[key])
		by[key].all.append(it)
	for g: Dictionary in out:
		var n := 0
		for it: Dictionary in g.all:
			n += int(it.get("n", 1))
		if n > 1:
			g.note = ("%s   x %d" % [g.note, n]) if g.note != "" and not String(g.note).begins_with("x ") else "x %d" % n
	return out


func paint() -> void:
	carry.sync()
	for k in 2:
		_groups[k] = _group(_list(k))
		var list: Array = _groups[k]
		at[k] = clampi(at[k], 0, maxi(list.size() - 1, 0))
		(_cols[k][0] as Label).text = place.title if k == 0 else "You carry   %.0f / %.0f lb" % [carry.weight(), carry.limit()]
		var box: VBoxContainer = _cols[k][1]
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
		if list.is_empty():
			_row(box, "Empty" if k == 0 and not place.c.is_empty() else "Nothing", "", false, FAINT)
		var from := _from(k)
		for i in range(from, mini(from + rows, list.size())):
			_row(box, list[i].title, list[i].note, k == side and i == at[k], PLAIN)


func _from(k: int) -> int:
	return clampi(at[k] - rows / 2, 0, maxi(_groups[k].size() - rows, 0))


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
	for q in 2:
		var l := Label.new()
		l.text = [text, note][q]
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", PICKED if picked else color)
		row.add_child(l)
		if q == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
	to.add_child(line)


## Holding up or down goes on through the list.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or place == null:
		_held = Vector2i.ZERO
		return
	var y := 1 if Input.is_action_pressed("menu_down") else -1 if Input.is_action_pressed("menu_up") else 0
	if y == 0 and absf(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) > 0.6:
		y = int(signf(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)))
	if _held.y != y:
		_held.y = y
		_again = 0.4
	elif y != 0:
		_again -= delta
		if _again <= 0.0:
			_again = 0.09
			_go(Vector2i(0, y))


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
		if event.axis == JOY_AXIS_TRIGGER_RIGHT:
			var pulled: bool = event.axis_value > 0.5
			if pulled and not _pulled:
				move_all()
			_pulled = pulled
			return true
		return false
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			tap(event.position)
		return true
	if event.is_action_pressed("menu_up"):
		_go(Vector2i(0, -1))
	elif event.is_action_pressed("menu_down"):
		_go(Vector2i(0, 1))
	elif event.is_action_pressed("menu_left"):
		_go(Vector2i(-1, 0))
	elif event.is_action_pressed("menu_right"):
		_go(Vector2i(1, 0))
	elif event.is_action_pressed("item_place"):
		put_down()
	elif event.is_action_pressed("item_all"):
		move_all()
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		move()
	else:
		return false
	return true


func _go(d: Vector2i) -> void:
	if d.x != 0:
		side = clampi(side + d.x, 0, 1)
	else:
		var n: int = _groups[side].size()
		if n > 0:
			at[side] = posmod(at[side] + d.y, n)
	paint()


func tap(where: Vector2) -> void:
	for k in 2:
		var box: VBoxContainer = _cols[k][1]
		var from := _from(k)
		for i in box.get_child_count():
			if (box.get_child(i) as Control).get_global_rect().has_point(where) and from + i < _groups[k].size():
				var again: bool = side == k and at[k] == from + i
				side = k
				at[k] = from + i
				if again:
					move()                       # the second tap on a line
				else:
					paint()
				return


## What is picked: {"title", "note", "all"} or {}.
func picked() -> Dictionary:
	return _groups[side][at[side]] if not _groups[side].is_empty() else {}


## One of the picked things changes sides. Returns whether it did.
func move() -> bool:
	var g := picked()
	if g.is_empty() or not _pass(g.all[-1]):
		return false
	paint()
	moved.emit()
	return true


## One thing to the other side. Of several that lie as one it is only one, too.
func _pass(it: Dictionary, whole := false) -> bool:
	var one := it
	if int(it.get("n", 1)) > 1 and not whole:
		one = it.duplicate()
		one["n"] = 1
	if side == 0:
		if not carry.room_for(one):
			refused.emit("That is too heavy to carry with all the rest.")
			return false
		if is_same(one, it):
			place.give(it)
		else:
			it.n = int(it.n) - 1
			place.fewer()
		carry.take(one)
	else:
		var why := place.put(one)
		if why != "":
			refused.emit(why)
			return false
		if is_same(one, it):
			carry.drop(it)
		else:
			it.n = int(it.n) - 1
			carry.tell()
	return true


## Everything to the other side, as far as it fits. What hangs on the belt stays there.
func move_all() -> void:
	var some := false
	for it: Dictionary in _list(side).duplicate():
		if side == 1 and it.id in Carry.BELT:
			continue
		if not _pass(it, true):
			if side == 1:
				continue                         # something smaller may still fit
			break
		some = true
	paint()
	if some:
		moved.emit()


## Off to put the picked thing somewhere in the room.
func put_down() -> void:
	var g := picked()
	if g.is_empty():
		return
	var it: Dictionary = g.all[-1]
	if side == 0:
		if not move():
			return
		it = carry.list[-1]
		if it.id != g.all[-1].id:
			for have: Dictionary in carry.list:
				if have.id == g.all[-1].id:
					it = have
	placing.emit(it)
