class_name ClothesMenu
extends CanvasLayer
## What the player wears, the third page of the character screen (CharacterScreen, START or K): shows them from the front,
## with a list of what is on each part of the body. All clothes are there to try until they can be found in the world.
## Below the list: what the picked piece is made of, how warm it is and what it keeps out, and what all of them do together.
##   D-pad or left stick   up and down: which part, left and right: the next piece (hold to go on)
##   LT / RT   the next kind of piece      X   something at random      A   wash and sew it (CarePage)      B or START   close

const ROWS := [["hair", "Hair"], ["hair_color", "Hair color"], ["hat", "Hat"], ["face", "Face"], ["neck", "Neck"], ["top", "Shirt"], ["outer", "Jacket"], ["under", "Underwear"],
	["arms", "Arm guards"], ["hands", "Gloves"], ["bottom", "Pants"], ["legs", "Leg guards"], ["feet", "Shoes"], ["back", "Bag"]]
## The table of the body: heading, parts.
const BODY := [["Head", ["head"]], ["Neck", ["neck"]], ["Chest", ["chest"]], ["Belly", ["belly"]], ["Groin", ["groin"]], ["Arm", ["upper_arm_l", "upper_arm_r"]], ["Forearm", ["forearm_l", "forearm_r"]],
	["Hand", ["hand_l", "hand_r"]], ["Thigh", ["thigh_l", "thigh_r"]], ["Shin", ["lower_leg_l", "lower_leg_r"]], ["Foot", ["foot_l", "foot_r"]]]
const BARE := Color(0.80, 0.42, 0.34)
const SAFE := Color(0.55, 0.80, 0.46)
const PLAIN := Color(0.93, 0.91, 0.86)
const PICKED := Color(0.13, 0.11, 0.08)
const AWAY := 2.35                   ## the camera, from the player, meters

var player: Player
var rivals := []                     ## other menus: while one is open, this one stays shut
var picked := 5
var _choices := {}                   ## row -> ids, "" for nothing
var _was_third := false
var _camera: Camera3D
var _turn := 0.0
var _menu: PanelContainer
var _care: CarePage                  ## in place of the list while a piece is looked after
var _list: VBoxContainer
var _piece: Label                    ## about the picked piece
var _sum: Label                      ## about all of them
var _table := []                     ## [warm, bites, scratches], each a label for every column of BODY
var _held := ""                      ## the direction that is held, and how long until it goes on
var _again := 0.0
var _asleep := 0


func setup(player_: Player, others: Array) -> void:
	player = player_
	rivals = others
	layer = 6
	Player._bind("menu_left", [Player._key(KEY_LEFT), Player._key(KEY_A), Player._btn(JOY_BUTTON_DPAD_LEFT), Player._axis(JOY_AXIS_LEFT_X, -1)])
	Player._bind("menu_right", [Player._key(KEY_RIGHT), Player._key(KEY_D), Player._btn(JOY_BUTTON_DPAD_RIGHT), Player._axis(JOY_AXIS_LEFT_X, 1)])
	Player._bind("menu_before", [Player._key(KEY_PAGEUP), Player._axis(JOY_AXIS_TRIGGER_LEFT, 1)])
	Player._bind("menu_after", [Player._key(KEY_PAGEDOWN), Player._axis(JOY_AXIS_TRIGGER_RIGHT, 1)])
	Player._bind("menu_any", [Player._key(KEY_X), Player._btn(JOY_BUTTON_X)])


func _ready() -> void:
	_build()
	_camera = Camera3D.new()
	_camera.fov = 48.0
	_camera.near = 0.1
	_camera.far = 6000.0
	add_child(_camera)


func set_care(survivor: Survivor) -> void:
	_care = CarePage.new()
	_care.setup(survivor)
	add_child(_care)


func is_open() -> bool:
	return _menu.visible or caring()


## Is a piece being looked after?
func caring() -> bool:
	return _care != null and _care.visible


## Washing and sewing the picked piece.
func look_after() -> void:
	var piece: String = player.body.outfit.get(ROWS[picked][0], "")
	if _care == null or not Wardrobe.items.has(piece):
		return
	_care.open(piece)
	_menu.visible = false


func _leave_care() -> void:
	_care.close()
	_menu.visible = true
	_paint()


func can_open() -> bool:
	return player.vehicle == null and not player.flying and not player.climbing() and not player.swimming() and not rivals.any(func(r): return r.is_open())


func open() -> void:
	if is_open() or not can_open():
		return
	_was_third = player.third_person
	player.set_third_person(true)
	player.body.visible = true
	for tool in [player.gun, player.axe, player.shovel, player.pry_bar, player.pickaxe, player.rod]:
		if tool != null:
			tool.arms.visible = false
	player.body.play("idle", 0.0)
	_sort_choices()
	_turn = 0.0
	_place_camera()
	_camera.make_current()
	_menu.visible = true
	_paint()
	_asleep = 0
	player.velocity = Vector3.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.body.process_mode = Node.PROCESS_MODE_ALWAYS


## `stays`: another page comes next, so the player keeps standing there.
func close(stays := false) -> void:
	if not is_open():
		return
	_menu.visible = false
	if _care != null:
		_care.close()
	_held = ""
	player.body.process_mode = Node.PROCESS_MODE_INHERIT
	player.set_third_person(_was_third)
	player.body.visible = _was_third     # (another page may come next: the player stands still and sees to nothing)
	player.camera.make_current()
	player.dress_arms()
	_asleep = 0 if stays else 3          # or the button that closed it would do something else, too


## In front of the player, closer if there is a wall.
func _place_camera() -> void:
	var middle := player.global_position + Vector3.UP * 0.92
	var way := Basis(Vector3.UP, player.rotation.y + _turn) * Vector3(0.0, 0.10, -1.0).normalized()
	var q := PhysicsRayQueryParameters3D.create(middle, middle + way * (AWAY + 0.2), 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var far := AWAY if hit.is_empty() else maxf(middle.distance_to(hit.position) - 0.2, 0.6)
	# The list is on the right, so the player stands left of the middle.
	_camera.global_position = middle + way * far
	_camera.look_at(middle)
	_camera.h_offset = 0.23 * far


func _sort_choices() -> void:
	var woman := Wardrobe.is_woman(player.body.kind)
	var c := Wardrobe.catalog()
	for r: Array in ROWS:
		match r[0]:
			"hair":
				_choices.hair = [""] + c.hair.keys()
			"hair_color":
				_choices.hair_color = c.hair_colors.keys()
			_:
				_choices[r[0]] = [""] + Wardrobe.pieces(r[0], woman).map(func(i): return i.id)


func _now(row: String) -> int:
	return maxi(_choices[row].find(player.body.outfit.get(row, "")), 0)


func _put(row: String, id: String) -> void:
	var o: Dictionary = player.body.outfit.duplicate()
	if id == "":
		o.erase(row)
	else:
		o[row] = id
	if row == "hair" and id != "" and not o.has("hair_color"):
		o.hair_color = "brown"
	# A dress is worn alone.
	if row == "top" and id != "" and Wardrobe.items[id].get("whole", false):
		o.erase("bottom")
	if row == "bottom" and id != "" and o.has("top") and Wardrobe.items[o.top].get("whole", false):
		o.erase("top")
	player.wear(o)
	_paint()


## The next piece, or with `kind` the first one that is cut another way.
func step(by: int, kind := false) -> void:
	var row: String = ROWS[picked][0]
	var all: Array = _choices[row]
	var at := _now(row)
	var to := posmod(at + by, all.size())
	if kind and row in Wardrobe.SLOTS:
		var shape := func(k: int) -> String: return Wardrobe.items[all[k]].shape if all[k] != "" else ""
		while to != at and shape.call(to) == shape.call(at):
			to = posmod(to + by, all.size())
	_put(row, all[to])


func surprise() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var o := Wardrobe.random_outfit(player.body.kind, rng)
	for k in ["hair", "hair_color"]:         # that stays theirs
		o.erase(k)
		if player.body.outfit.has(k):
			o[k] = player.body.outfit[k]
	player.wear(o)
	_paint()


func _physics_process(_delta: float) -> void:
	if _asleep > 0:
		_asleep -= 1
		if _asleep == 0:
			player.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	if not is_open():
		return
	_turn += Input.get_axis("look_left", "look_right") * delta * 2.5
	_place_camera()
	if caring():
		pass
	elif Input.is_action_just_pressed("menu_before"):
		step(-1, true)
	elif Input.is_action_just_pressed("menu_after"):
		step(1, true)
	var dir := ""
	for d in ["menu_up", "menu_down", "menu_left", "menu_right"]:
		if Input.is_action_pressed(d, true) and (not d in ["menu_left", "menu_right"] or Input.get_action_strength(d) > 0.6):
			dir = d
	var y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if dir == "" and absf(y) > 0.6:
		dir = "menu_down" if y > 0.0 else "menu_up"
	if dir != _held:
		_held = dir
		_again = 0.4
		_go(dir)
	elif dir != "":
		_again -= delta
		if _again <= 0.0:
			_again = 0.11
			_go(dir)


func _go(dir: String) -> void:
	if caring():
		if dir in ["menu_up", "menu_down"]:
			_care.step(1 if dir == "menu_down" else -1)
		return
	match dir:
		"menu_up", "menu_down":
			picked = posmod(picked + (1 if dir == "menu_down" else -1), ROWS.size())
			_paint()
		"menu_left", "menu_right":
			step(1 if dir == "menu_right" else -1)


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	get_viewport().set_input_as_handled()
	if caring():
		if event is InputEventScreenTouch or event is InputEventMouseButton:
			if not event.pressed:
				if _care.get_global_rect().has_point(event.position):
					_care.tap(event.position)
				elif not _care.back():
					_leave_care()
		elif event.is_action_pressed("menu_no"):
			if not _care.back():
				_leave_care()
		elif event.is_action_pressed("menu_yes"):
			_care.choose()
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed:
			_tap(event.position)
	elif event.is_action_pressed("menu_no"):
		close()
	elif event.is_action_pressed("menu_any"):
		surprise()
	elif event.is_action_pressed("menu_yes"):
		look_after()


## On the touch screen: a line's left half goes back, its right half on. The words about the picked piece lead to washing and sewing it.
func _tap(at: Vector2) -> void:
	if _piece.get_global_rect().has_point(at):
		look_after()
		return
	for i in _list.get_child_count():
		var r := (_list.get_child(i) as Control).get_global_rect()
		if r.has_point(at):
			picked = i
			step(1 if at.x > r.get_center().x else -1)
			return
	if not _menu.get_global_rect().has_point(at):
		close()


# ------------------------------------------------------------------ how it looks

func _paint() -> void:
	for i in ROWS.size():
		var row: String = ROWS[i][0]
		var id: String = player.body.outfit.get(row, "")
		var line: PanelContainer = _list.get_child(i)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.86, 0.70, 0.36) if i == picked else Color(1, 1, 1, 0.05)
		box.set_corner_radius_all(5)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		line.add_theme_stylebox_override("panel", box)
		var parts := line.get_child(0).get_children()
		var text := "None"
		if id != "":
			text = "%s  %s" % [Stars.SIGNS[ClothesCare.q(id)], Wardrobe.items[id].name] if row in Wardrobe.SLOTS else id.replace("_", " ").capitalize()
		(parts[0] as Label).text = ROWS[i][1]
		(parts[1] as Label).text = ("<  %s  >" % text) if i == picked else text
		(parts[2] as Label).text = "%d / %d" % [_now(row) + 1, _choices[row].size()] if i == picked else player.care.say(id) if row in Wardrobe.SLOTS and id != "" else ""
		for p: Label in parts:
			p.add_theme_color_override("font_color", PICKED if i == picked else PLAIN)
		(parts[1] as Label).modulate.a = 1.0 if id != "" or i == picked else 0.45
	_paint_numbers()


func _paint_numbers() -> void:
	var o: Dictionary = player.body.outfit
	var row: String = ROWS[picked][0]
	_piece.text = " \n "
	if row in Wardrobe.SLOTS:
		_piece.text = "Nothing there\n "
		if o.has(row):
			var i: Dictionary = Wardrobe.items[o[row]]
			_piece.text = "%s, %.1f lb     R %.2f     stops %d %% of bites, %d %% of scratches" % [Wardrobe.catalog().materials[i.made], i.lb, ClothesCare.r(i.id), roundi(ClothesCare.stops(i.id, true)), roundi(ClothesCare.stops(i.id, false))]
			var says := player.care.say(i.id)
			_piece.text += "\n%s.   %s: wash and sew it" % [says.left(1).to_upper() + says.substr(1) if says != "" else "Clean and whole", "E" if Input.get_connected_joypads().is_empty() else "A"]
	_sum.text = "All together: %.1f lb,  R %.1f,  warm enough down to %d °F" % [Wardrobe.pounds(o) + player.care.pounds(o), ClothesGuard.insulation(o, "", player.care), roundi(ClothesGuard.warm_to(o, player.care))]
	for k in BODY.size():
		var parts: Array = BODY[k][1]
		var mean := func(f: Callable) -> float: return parts.reduce(func(sum, p): return sum + float(f.call(p)), 0.0) / parts.size()
		var r: float = mean.call(func(p): return ClothesGuard.insulation(o, p, player.care))
		var bites: float = mean.call(func(p): return ClothesGuard.stops(o, p, true, player.care))
		var claws: float = mean.call(func(p): return ClothesGuard.stops(o, p, false, player.care))
		for n in 3:
			var l: Label = _table[n][k]
			l.text = "%.1f" % r if n == 0 else "%d" % roundi(100.0 * [r, bites, claws][n])
			l.add_theme_color_override("font_color", BARE.lerp(SAFE, clampf([r / 2.5, bites / 0.6, claws / 0.8][n], 0.0, 1.0)))


func _build() -> void:
	_menu = PanelContainer.new()
	_menu.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.075, 0.08, 0.90)
	style.border_color = Color(0.42, 0.40, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.custom_minimum_size = Vector2(860, 0)
	_menu.anchor_left = 0.985
	_menu.anchor_right = 0.985
	_menu.anchor_top = 0.5
	_menu.anchor_bottom = 0.5
	_menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_menu)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_menu.add_child(col)
	_label(col, 30, Color(0.97, 0.95, 0.90)).text = "Clothes"
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	col.add_child(_list)
	for r in ROWS:
		var line := PanelContainer.new()
		var row := HBoxContainer.new()
		line.add_child(row)
		_label(row, 26, PLAIN).custom_minimum_size.x = 170
		var what := _label(row, 26, PLAIN)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.clip_text = true
		_label(row, 20, PLAIN)
		_list.add_child(line)
	_piece = _label(col, 22, Color(0.97, 0.95, 0.90))
	_sum = _label(col, 22, Color(0.86, 0.72, 0.46))
	var grid := GridContainer.new()
	grid.columns = BODY.size() + 1
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	col.add_child(grid)
	var cell := func(text: String, size: int, wide: float, side: HorizontalAlignment) -> Label:
		var l := _label(grid, size, Color(0.75, 0.73, 0.68))
		l.text = text
		l.custom_minimum_size.x = wide
		l.horizontal_alignment = side
		return l
	cell.call("", 18, 116.0, HORIZONTAL_ALIGNMENT_LEFT)
	for b: Array in BODY:
		cell.call(b[0], 17, 64.0, HORIZONTAL_ALIGNMENT_CENTER)
	for text: String in ["R-value", "Bites %", "Scratches %"]:
		cell.call(text, 18, 116.0, HORIZONTAL_ALIGNMENT_LEFT)
		_table.append(BODY.map(func(_b): return cell.call("", 20, 64.0, HORIZONTAL_ALIGNMENT_CENTER)))
	var pad := not Input.get_connected_joypads().is_empty()
	_label(col, 20, Color(0.75, 0.73, 0.68)).text = "LT / RT   Next kind      X   Surprise me      A   Wash, sew      B   Close" if pad else "PgUp / PgDn   Next kind      X   Surprise me      E   Wash, sew      Esc   Close"


func _label(to: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	return l
