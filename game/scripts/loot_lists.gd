class_name LootLists
extends HBoxContainer
## Two lists side by side: what is in the furniture (or trunk, or lies around) and what the player carries. The stick or D-pad picks,
## A puts one on the other side, Y goes to put it down somewhere in the room, RT moves everything. A part of Searcher's menu and of
## the character screen. Things that are alike are one line.
## As in Project Zomboid each side can be one of several places: on the left what lies around and every piece of furniture, box and
## bag within reach, on the right what the player carries and each bag among it. LT goes to the next place of the side one is on.
## R3 puts the picked thing on: a pack on the back, a long weapon across the back, a small one on the belt (Carry.put_on()), or takes
## it off again. A lamp it switches on, a tent, a cot or a sleeping bag goes into the arms to be set up (Gear). What is worn is at the top of what they carry. With food it opens, eats or drinks it (Eater), with a book it reads (BookReader), a map it unfolds (MapReader).

signal moved                         ## something changed hands
signal refused(why: String)
signal placing(it: Dictionary)       ## the player wants to put this down: it is on them now
signal setting(it: Dictionary)       ## ... or set this up: a tent, a sleeping bag
signal turned                        ## another place is shown
signal looked                        ## the lists were drawn anew: about() and hints() may say something else

const ROWS := 8                      ## lines to see at once
const PLAIN := Color(0.93, 0.91, 0.86)
const FAINT := Color(0.62, 0.60, 0.56)
const PICKED := Color(0.13, 0.11, 0.08)

const CHIP := 20                     ## the size of the names of the places ...
const CHIPS_WIDE := 430.0            ## ... and how much room they have in a row at least

var carry: Carry
var spots := [[], []]                ## the places of each side
var on := [0, 0]                     ## which of them is shown
var place: ItemPlace:                ## the one on the left
	get: return spots[0][on[0]] if on[0] < spots[0].size() else null
var mine: ItemPlace:                 ## the one on the right
	get: return spots[1][on[1]] if on[1] < spots[1].size() else null
var there: Array:                    ## what is in the one on the left
	get: return place.items() if place != null else []
var _all_around := false             ## the left side is everything within reach, not one place
var _squeezed := true                ## LT is down
var _asked: ItemPlace                ## the piece of furniture somebody opened: it is there even if it is a little out of reach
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
	Player._bind("item_next", [Player._key(KEY_C), Player._axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	Player._bind("item_wear", [Player._key(KEY_F), Player._btn(JOY_BUTTON_RIGHT_STICK)])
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
		var chips := HBoxContainer.new()
		chips.add_theme_constant_override("separation", 6)
		chips.custom_minimum_size.y = 34
		col.add_child(chips)
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 4)
		list.custom_minimum_size = Vector2(430, rows * 46)
		col.add_child(list)
		_cols.append([head, list, chips])
		list.resized.connect(func():
			if _spot(k) != null:
				_chips(k))
		if k == 0:
			add_child(VSeparator.new())


## More lines, for a bigger window.
func set_rows(n: int) -> void:
	rows = n
	for k in 2:
		(_cols[k][1] as Control).custom_minimum_size.y = rows * 46


## What to press for what. With food picked R3 is for that.
func hint(pad: bool) -> String:
	var g := picked()
	var food := "" if g.is_empty() or g.all.is_empty() else "Read" if Books.is_a(g.all[-1]) else "Go through them" if Books.pile(g.all[-1]) else "Unfold it" if PaperMaps.is_a(g.all[-1]) else Foods.verb(g.all[-1])
	if food == "" and not g.is_empty() and not g.all.is_empty():
		food = "Take one" if Medicine.swallows(g.all[-1].id) else Lighters.does(g.all[-1], carry.every())
		if food == "":
			food = Gear.does(g.all[-1])
		if food == "":
			food = Sewing.does(g.all[-1])
		if food == "" and Tackle.SPOOLS.has(g.all[-1].id):
			food = "Wind it onto a rod"
	return ("A   Move it over      Y   Put down in the room      RT   Move all      LT   Next container      R3   %s" if pad
		else "Enter   Move it over      P   Put down in the room      R   Move all      C   Next container      F   %s") % (food if food != "" else "Put on, take off")


## A line about the picked thing: of food its calories, how fresh it is, what it needs, of a pot what it is for, of gear what it is good for.
## Before it how good the thing is and what that does.
func about() -> String:
	var g := picked()
	if g.is_empty() or g.all.is_empty():
		return ""
	var more := _about()
	return Stars.about(g.all[-1]) + (".\n" + more if more != "" else ".")


func _about() -> String:
	var g := picked()
	var opens: Dictionary = g.all[-1] if not g.is_empty() and not g.all.is_empty() else {}
	if (opens.has("door") or opens.has("car")) and place != null and place.stash.pockets != null:
		return place.stash.pockets.says(opens)
	if not g.is_empty() and not g.all.is_empty() and Cooking.is_pot(g.all[-1].id):
		return ItemKinds.about_pot(g.all[-1].id) + ("  In it: %s." % Cooking.says(g.all[-1]) if not Cooking.empty(g.all[-1]) else "")
	if not g.is_empty() and not g.all.is_empty() and Books.is_a(g.all[-1]):
		return Books.about(g.all[-1])
	if not g.is_empty() and not g.all.is_empty() and PaperMaps.is_a(g.all[-1]):
		return PaperMaps.about(g.all[-1], carry.every())
	if not g.is_empty() and not g.all.is_empty() and PaperMaps.writes(g.all[-1].id):
		return "%s: for writing on maps." % Items.title(g.all[-1])
	if not g.is_empty() and not g.all.is_empty() and Tackle.about(g.all[-1]) != "":
		return "%s: %s" % [Items.title(g.all[-1]), Tackle.about(g.all[-1])]
	if not g.is_empty() and not g.all.is_empty() and ItemKinds.ABOUT.has(g.all[-1].id):
		return "%s: %s" % [Items.title(g.all[-1]), ItemKinds.ABOUT[g.all[-1].id]]
	if not g.is_empty() and not g.all.is_empty() and Medicine.is_supply(g.all[-1].id):
		return Medicine.about(g.all[-1])
	if not g.is_empty() and not g.all.is_empty() and Sewing.about(g.all[-1]) != "":
		return "%s: %s" % [Items.title(g.all[-1]), Sewing.about(g.all[-1])]
	if not g.is_empty() and not g.all.is_empty() and CarTools.about(g.all[-1]) != "":
		return "%s: %s" % [Items.title(g.all[-1]), CarTools.about(g.all[-1])]
	if not g.is_empty() and not g.all.is_empty() and not Foods.edible(g.all[-1]):
		return Gear.about(g.all[-1])
	return carry.eater.about(g.all[-1]) if carry.eater != null and not g.is_empty() and not g.all.is_empty() and Foods.edible(g.all[-1]) else ""


## One place on the left: a trunk, a single piece of furniture.
func show_things(place_: ItemPlace) -> void:
	_all_around = false
	_asked = null
	spots = [[place_], []]
	_begin()


## On the left everything within reach of the player. first: the piece of furniture, or the box or bag (an item, or a thing of
## Props with "key"), to show first.
func show_around(stash: Stash, first := {}) -> void:
	_all_around = true
	_asked = ItemPlace.inside(stash, first) if first.has("lb") and first.has("key") else null
	spots = [[ItemPlace.around(stash)], []]
	_begin()
	for k in spots[0].size():
		var p: ItemPlace = spots[0][k]
		if not first.is_empty() and ((p.kind == ItemPlace.FURNITURE and p.c.get("key", "") == first.get("key", "-")) or (p.kind == ItemPlace.BAG and is_same(p.bag, first))
				or (p.kind == ItemPlace.THING and is_same(p.thing, first))):
			on[0] = k
			paint()
			if not _list(0).is_empty():
				side = 0                 # what is in there is what they came for
				paint()
			turned.emit()
			return


func _begin() -> void:
	on = [0, 0]
	at = [0, 0]
	_places()
	side = 0 if not there.is_empty() or carry.list.is_empty() else 1
	_pulled = true                       # (whatever is held while it opens)
	_squeezed = true
	paint()
	turned.emit()


## Looks again at which places there are. The ones that are shown stay shown, if they are still there.
func _places() -> void:
	var was := [place, mine]
	var stash := (spots[0][0] as ItemPlace).stash
	var left: Array = [spots[0][0]]
	if _all_around:
		var around: ItemPlace = spots[0][0]
		around.look()
		var pieces := _furniture(stash)
		if _asked != null and not pieces.any(func(p): return _asked.same(p)):
			left.append(_asked)
		left.append_array(pieces)
		left.append_array(around.bags())
	else:
		left[0].look()
	# The bags somebody carries are on both sides: to put into them what is around, and what is in the hands.
	var right: Array = [ItemPlace.hands(stash)]
	for it: Dictionary in carry.list:
		if Items.opens(it):
			right.append(ItemPlace.in_bag(stash, it))
			left.append(ItemPlace.in_bag(stash, it))
	spots = [left, right]
	for k in 2:
		on[k] = 0
		for q in spots[k].size():
			if (spots[k][q] as ItemPlace).same(was[k]):
				on[k] = q


## The furniture within reach that somebody standing here could open, the nearest first.
func _furniture(stash: Stash) -> Array:
	var player := carry.player
	if player.vehicle != null:
		return []
	var out := []
	var at_ := player.global_position + Vector3.UP * 0.9
	for e: Array in stash.world.containers_near(at_, Searcher.AROUND):
		var there_: Transform3D = e[1]
		var local := there_.affine_inverse() * player.eyes()
		var box: AABB = e[0].box
		var near := there_ * local.clamp(box.position, box.end)
		if Searcher.clear(player, near):
			out.append([near.distance_squared_to(at_), ItemPlace.inside(stash, e[0])])
	if stash.pockets != null:
		for z in stash.pockets.near(at_, Searcher.AROUND):
			out.append([z.middle_of("pelvis").distance_squared_to(at_), ItemPlace.inside(stash, stash.pockets.container(z))])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(e): return e[1])


func _spot(k: int) -> ItemPlace:
	return place if k == 0 else mine


func _list(k: int) -> Array:
	var p := _spot(k)
	return p.items() if p != null else []


## The next place of the side one is on.
func next_place(step := 1) -> void:
	var n: int = spots[side].size()
	if n < 2:
		return
	on[side] = posmod(on[side] + step, n)
	at[side] = 0
	paint()
	turned.emit()


func _group(list: Array) -> Array:
	var out := []
	var by := {}
	for it: Dictionary in list:
		var title := Items.title(it)
		var note := Items.note(it)
		var key := title + "|%d|" % Stars.of(it) + ("%d|" % it.marks.hash() if it.has("marks") else "") + (note if not note.begins_with("x ") else "") + "|" + String(it.get("on", ""))
		if not by.has(key):
			by[key] = {"title": title, "note": note, "all": [], "q": Stars.of(it)}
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
		if _spot(k).kind == ItemPlace.CARRY:
			# What is worn first, then which places are still free.
			_groups[k] = _group(carry.in_order())
			if carry.free_places() != "":
				_groups[k].insert(carry.list.reduce(func(n, it): return n + int(it.has("on")), 0), {"title": "Free: " + carry.free_places(), "note": "", "all": []})
		var list: Array = _groups[k]
		at[k] = clampi(at[k], 0, maxi(list.size() - 1, 0))
		var load := _spot(k).load()
		(_cols[k][0] as Label).text = _spot(k).title if load.is_empty() else "%s   %.0f / %.0f lb" % [_spot(k).title, load[0], load[1]]
		_chips(k)
		var box: VBoxContainer = _cols[k][1]
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
		if list.is_empty():
			_row(box, "Nothing" if _spot(k).kind in [ItemPlace.AROUND, ItemPlace.CARRY] else "Empty", "", false, FAINT)
		var from := _from(k)
		for i in range(from, mini(from + rows, list.size())):
			_row(box, list[i].title, list[i].note, k == side and i == at[k], FAINT if list[i].all.is_empty() else PLAIN, -1 if list[i].all.is_empty() else int(list[i].q))
	looked.emit()


## The names of the places of a side in a row, the one that is shown marked: as many as there is room for, those around it.
func _chips(k: int) -> void:
	var row: HBoxContainer = _cols[k][2]
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	var n: int = spots[k].size()
	if n < 2 or on[k] >= n:
		return
	var names := []
	var wide := []
	for q in n:
		var name_: String = (spots[k][q] as ItemPlace).title
		names.append(name_ if name_.length() <= 18 else name_.left(17) + "…")
		wide.append(get_theme_default_font().get_string_size(names[q], HORIZONTAL_ALIGNMENT_LEFT, -1, CHIP).x + 20.0)
	var from: int = on[k]
	var to: int = on[k]
	var room: float = maxf((_cols[k][1] as Control).size.x, CHIPS_WIDE) - 2.0 * 44.0 - float(wide[on[k]])
	while true:
		if to + 1 < n and float(wide[to + 1]) <= room:
			to += 1
			room -= float(wide[to])
		elif from > 0 and float(wide[from - 1]) <= room:
			from -= 1
			room -= float(wide[from])
		else:
			break
	if from > 0:
		_chip(row, "‹ %d" % from, false, -1)
	for q in range(from, to + 1):
		_chip(row, names[q], q == on[k], q)
	if to + 1 < n:
		_chip(row, "%d ›" % (n - to - 1), false, -1)


func _chip(to: Control, text: String, shown: bool, which: int) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", CHIP)
	l.add_theme_color_override("font_color", PICKED if shown else FAINT)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.95, 0.85, 0.60) if shown else Color(1, 1, 1, 0.07 if which >= 0 else 0.0)
	box.set_corner_radius_all(4)
	box.content_margin_left = 7
	box.content_margin_right = 7
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", box)
	l.set_meta("which", which)
	to.add_child(l)


func _from(k: int) -> int:
	return clampi(at[k] - rows / 2, 0, maxi(_groups[k].size() - rows, 0))


## stars: 0 to 2 (Stars), -1 for none.
func _row(to: Control, text: String, note: String, picked: bool, color: Color, stars := -1) -> void:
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
	if stars >= 0:
		row.add_theme_constant_override("separation", 9)
		var s := Label.new()
		s.text = Stars.SIGNS[stars]
		s.add_theme_font_size_override("font_size", 19)
		s.add_theme_color_override("font_color", PICKED if picked else Stars.TINTS[stars])
		row.add_child(s)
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
		if event.axis == JOY_AXIS_TRIGGER_LEFT:
			var squeezed: bool = event.axis_value > 0.5
			if squeezed and not _squeezed:
				next_place()
			_squeezed = squeezed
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
	elif event.is_action_pressed("item_next"):
		next_place()
	elif event.is_action_pressed("item_wear"):
		wear()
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
		for chip: Control in (_cols[k][2] as Control).get_children():
			if chip.get_global_rect().grow(6).has_point(where) and int(chip.get_meta("which")) >= 0:
				side = k
				on[k] = int(chip.get_meta("which"))
				at[k] = 0
				paint()
				turned.emit()
				return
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
	if _nothing(g) or _pass(g.all[-1]).is_empty():
		return false
	_after()
	return true


## Is this no thing, but the line that says what is free?
func _nothing(g: Dictionary) -> bool:
	if not g.is_empty() and g.all.is_empty():
		refused.emit("%s puts the thing you pick on your back or your belt." % ("R3" if not Input.get_connected_joypads().is_empty() else "F"))
	return g.is_empty() or g.all.is_empty()


## The picked thing goes on the back or the belt, or comes off. What is not in the hands yet is taken first.
func wear() -> void:
	var g := picked()
	if _nothing(g):
		return
	var it: Dictionary = g.all[-1]
	if carry.eater != null and (Foods.edible(it) or Medicine.swallows(it.id)):
		_eat(it)
		return
	if Medicine.is_supply(it.id):
		refused.emit("Treat wounds on the health page: %s." % ("START" if not Input.get_connected_joypads().is_empty() else "K"))
		return
	if carry.reader != null and Books.is_a(it):
		var why_not := carry.reader.read(it, self)
		if why_not != "":
			refused.emit(why_not)
		return
	if Books.pile(it):
		_go_through(it)
		return
	if carry.maps != null and PaperMaps.is_a(it):
		_unfold(it)
		return
	if Lighters.is_lighter(it.id) or Lighters.does(it, carry.every()) != "":
		var said := Lighters.use(it, carry.every())
		_after()
		if said != "":
			refused.emit(said)
		return
	if Gear.lights(it.id):
		var no := Gear.switch(it)
		if no != "":
			refused.emit(no)
		_after()
		return
	if Gear.sets_up(it.id):
		_set_up(it)
		return
	if Tackle.SPOOLS.has(it.id):
		var rod := Tackle.rod_in(carry.list)
		if rod.is_empty():
			refused.emit("You have no fishing rod on you.")
			return
		it = _spot(side).give(it)
		Tackle.wind(rod, it)
		_after()
		refused.emit("New line on your %s: it holds %d lb." % [Items.low(Items.title(rod)), roundi(Tackle.holds(rod))])
		return
	if carry.mender != null and Sewing.cuts(it):
		var no := carry.mender.cut(it, _spot(side), self)
		if no != "":
			refused.emit(no)
		return
	if _spot(side).kind == ItemPlace.CARRY and it.has("on"):
		carry.take_off(it)
		_after()
		return
	if carry.no_place(it.id) != "":
		refused.emit(carry.no_place(it.id))
		return
	if _spot(side).kind != ItemPlace.CARRY:
		# (What is too heavy to carry with the rest can still be set up where it lies.)
		it = _pass(it, spots[1][0]) if carry.room_for(it) else _spot(side).give(it)
		if it.is_empty():
			return
	var why := carry.put_on(it)
	if why != "":
		refused.emit(why)
	_after()


## A packed tent, a rolled up bag: into the arms with it, to be set up in the room or on the ground. It has to be carried first.
func _set_up(it: Dictionary) -> void:
	if _spot(side).kind != ItemPlace.CARRY:
		# (What is too heavy to carry with the rest can still be set up where it lies.)
		it = _pass(it, spots[1][0]) if carry.room_for(it) else _spot(side).give(it)
		if it.is_empty():
			return
	_after()
	setting.emit(it)


## A portion of the picked food. What only lies around is taken into the hands first; out of a cupboard or a bag one can eat.
func _eat(it: Dictionary) -> void:
	var from := _spot(side)
	var pill := Medicine.swallows(it.id)
	var why := "" if pill else Foods.why_not(it)
	if why == "" and from.kind == ItemPlace.AROUND:
		if not pill and Foods.shut(it) and Foods.opener(carry.every()).is_empty():
			refused.emit("You need a can opener or a knife to open it.")
			return
		it = _pass(it, spots[1][0])
		if it.is_empty():
			return
		from = spots[1][0]
		_after()
		_pick(it)
	if why == "":
		why = carry.eater.use(it, from, self)
	if why != "":
		refused.emit(why)


## A map is opened in the hands: what somebody writes on it goes where they go.
func _unfold(it: Dictionary) -> void:
	var from := _spot(side)
	if not carry.every().any(func(o): return is_same(o, it)):
		it = _pass(it, spots[1][0]) if not from.same(spots[1][0]) else it
		if it.is_empty():
			return
		_after()
		_pick(it)
	var why := carry.maps.open(it, self)
	if why != "":
		refused.emit(why)


## A handful of books becomes the single ones, where it is.
func _go_through(it: Dictionary) -> void:
	var from := _spot(side)
	for b: Dictionary in Books.open_pile(from.give(it)):
		from.add(b)
	_after()


## Marks a thing the player carries.
func _pick(it: Dictionary) -> void:
	on[1] = 0
	paint()
	for q in _groups[1].size():
		if (_groups[1][q].all as Array).any(func(o): return is_same(o, it)):
			side = 1
			at[1] = q
			paint()
			return


## One thing to the place on the other side. (A handful that is one thing, like spare parts, goes as one.) Returns it as it is
## there, or {}.
func _pass(it: Dictionary, to: ItemPlace = null) -> Dictionary:
	var from := _spot(side)
	if to == null:
		to = _spot(1 - side)
	if from.same(to):
		refused.emit("It is in there already. LT shows another place." if not Input.get_connected_joypads().is_empty() else "It is in there already. C shows another place.")
		return {}
	var why := to.why_not(it, from)
	if why != "":
		refused.emit(why)
		return {}
	it = from.give(it)
	if it.is_empty():
		return {}
	to.add(it)
	return it


## Something changed places: weights, and which bags are where.
func _after() -> void:
	carry.tell()
	_places()
	paint()
	moved.emit()


## Everything to the other side, as far as it fits. What is worn stays on, and the tools for the hands stay with the player.
func move_all() -> void:
	var some := false
	for it: Dictionary in _list(side).duplicate():
		if _spot(side).kind == ItemPlace.CARRY and (it.has("on") or it.id in Carry.TOOLS):
			continue
		if _pass(it).is_empty():
			continue                             # something smaller may still fit
		some = true
	if some:
		_after()
	else:
		paint()


## Off to put the picked thing somewhere in the room.
func put_down() -> void:
	var g := picked()
	if _nothing(g):
		return
	var it: Dictionary = g.all[-1]
	if _spot(side).kind != ItemPlace.CARRY:
		# Into the hands first.
		var hands: ItemPlace = spots[1][0]
		it = _pass(it, hands)
		if it.is_empty():
			return
		if not carry.list.any(func(o): return is_same(o, it)):
			for have: Dictionary in carry.list:
				if have.id == it.id:
					it = have                    # (it went to others of its kind)
					if Stars.of(have) == Stars.of(it):
						break
		_after()
	placing.emit(it)
