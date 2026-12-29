class_name CharacterScreen
extends CanvasLayer
## START (K on a keyboard): everything about the player on five pages, health, skills, things, guns and clothes, and a sixth with the performance settings. L1 and R1 turn them.
## The world goes on meanwhile, as in Project Zomboid: whoever bleeds had better be quick.
##   D-pad or left stick   up and down      A   choose      B   back      START   close
## The clothes are ClothesMenu, which works as it did, only that this opens it and turns its page.

const PAGES := ["Health", "Skills", "Things", "Guns", "Clothes", "Performance"]
const HEALTH := 0
const SKILLS := 1
const THINGS := 2
const GUNS := 3
const CLOTHES := 4
const PERFORMANCE := 5
const PLAIN := Color(0.93, 0.91, 0.86)
const DIM := Color(0.70, 0.68, 0.63)
const GOLD := Color(0.86, 0.70, 0.36)
const PICKED := Color(0.13, 0.11, 0.08)
const BAD := Color(1.0, 0.52, 0.42)

var player: Player
var survivor: Survivor
var clothes: ClothesMenu
var page := HEALTH
var health_page: HealthPage
var skills_page: SkillsPage
var things_page: ThingsPage
var guns_page: GunsPage
var performance_page: PerformancePage
var _root: Control
var _tabs: Array[PanelContainer] = []
var _panel: PanelContainer
var _open := false
var _asleep := 0                     ## physics steps until the player moves again
var _held := ""                      ## the direction that is held, and how long until it goes on
var _again := 0.0


func setup(survivor_: Survivor, clothes_: ClothesMenu) -> void:
	survivor = survivor_
	player = survivor.player
	clothes = clothes_
	layer = 7
	Player._bind("character", [Player._key(KEY_K), Player._btn(JOY_BUTTON_START)])
	Player._bind("things", [Player._key(KEY_I)])
	Player._bind("setting_default", [Player._key(KEY_R), Player._btn(JOY_BUTTON_X)])
	Player._bind("page_before", [Player._key(KEY_Q), Player._btn(JOY_BUTTON_LEFT_SHOULDER)])
	Player._bind("page_after", [Player._key(KEY_TAB), Player._btn(JOY_BUTTON_RIGHT_SHOULDER)])
	_build()


func is_open() -> bool:
	return _open


func can_open() -> bool:
	return not player.health.dead and not player.climbing() and not clothes.rivals.any(func(r): return r.is_open()) and survivor.main.entry.busy.is_empty()


## Shows a page, or the last one looked at. With blood running that is health.
func open(which := -1) -> void:
	if _open or not can_open():
		return
	_open = true
	_asleep = 0
	_held = "wait"                       # what is held while it opens moves nothing
	_root.visible = true
	if player.vehicle != null:
		player.hands_off = true
	else:
		player.velocity = Vector3.ZERO
		player.process_mode = Node.PROCESS_MODE_DISABLED
	turn_to(which if which >= 0 else HEALTH if player.health.bleeding() > BodyHealth.SEEPS else page)


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	health_page.stop()
	performance_page.stop()
	guns_page.stop()
	if clothes.is_open():
		clothes.close()
	player.hands_off = false
	_asleep = 3                          # or the button that closed it would do something else, too


func turn_to(which: int) -> void:
	if which == CLOTHES and not clothes.is_open() and not clothes.can_open():
		which = HEALTH
	if page == HEALTH and which != HEALTH:
		health_page.stop()
	if page == PERFORMANCE and which != PERFORMANCE:
		performance_page.stop()
	page = which
	if which == CLOTHES:
		clothes.open()
	elif clothes.is_open():
		clothes.close(true)
	_panel.visible = which != CLOTHES
	health_page.visible = which == HEALTH
	skills_page.visible = which == SKILLS
	things_page.visible = which == THINGS
	guns_page.visible = which == GUNS
	if which != GUNS:
		guns_page.stop()
	performance_page.visible = which == PERFORMANCE
	for k in PAGES.size():
		var on := k == page
		(_tabs[k].get_theme_stylebox("panel") as StyleBoxFlat).bg_color = GOLD if on else Color(0.07, 0.075, 0.08, 0.90)
		(_tabs[k].get_child(0) as Label).add_theme_color_override("font_color", PICKED if on else PLAIN)
		_tabs[k].modulate.a = 1.0 if k != CLOTHES or on or clothes.can_open() else 0.4
	if which == HEALTH:
		health_page.start()
	elif which == SKILLS:
		skills_page.paint()
	elif which == THINGS:
		things_page.start()
	elif which == GUNS:
		guns_page.start()
	elif which == PERFORMANCE:
		performance_page.paint()


func _turn(by: int) -> void:
	var to := posmod(page + by, PAGES.size())
	if to == CLOTHES and not clothes.can_open():
		to = posmod(to + by, PAGES.size())
	turn_to(to)


func _physics_process(_delta: float) -> void:
	if _asleep > 0:
		_asleep -= 1
		if _asleep == 0 and not player.health.dead:
			player.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	if not _open:
		return
	if player.vehicle == null and player.hands_off:
		close()                              # thrown off
		return
	if page == CLOTHES:
		if not clothes.is_open():
			close()
		return
	if page == THINGS:
		return                               # its lists look after that
	var dir := ""
	for d in ["menu_up", "menu_down", "menu_left", "menu_right"]:
		if Input.is_action_pressed(d, true) and (not d in ["menu_left", "menu_right"] or Input.get_action_strength(d) > 0.6):
			dir = d
	var y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if dir == "" and absf(y) > 0.6:
		dir = "menu_down" if y > 0.0 else "menu_up"
	if _held == "wait" and dir != "":
		return
	if dir != _held:
		_held = dir
		_again = 0.4
		_go(dir)
	elif dir != "":
		_again -= delta
		if _again <= 0.0:
			_again = 0.11 if page != PERFORMANCE or dir in ["menu_up", "menu_down"] else 0.06
			_go(dir)


func _go(dir: String) -> void:
	var by := 1 if dir == "menu_down" else -1 if dir == "menu_up" else 0
	if by != 0:
		(health_page if page == HEALTH else performance_page if page == PERFORMANCE else guns_page if page == GUNS else skills_page).step(by)
	elif page == GUNS and dir != "":
		guns_page.change(1 if dir == "menu_right" else -1)
	elif page == PERFORMANCE and dir != "":
		performance_page.nudge(1 if dir == "menu_right" else -1)


func _input(event: InputEvent) -> void:
	if not _open:
		return
	var touched: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	if touched:
		for k in _tabs.size():
			if _tabs[k].get_global_rect().has_point(event.position):
				get_viewport().set_input_as_handled()
				turn_to(k)
				return
	if event.is_action_pressed("character") or event.is_action_pressed("things"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("things") and page != THINGS:
			turn_to(THINGS)
		else:
			close()
	elif event.is_action_pressed("page_before") or event.is_action_pressed("page_after"):
		get_viewport().set_input_as_handled()
		_turn(1 if event.is_action_pressed("page_after") else -1)
	elif page != CLOTHES:
		get_viewport().set_input_as_handled()
		if touched:
			if not _panel.get_global_rect().has_point(event.position):
				close()
			elif page == HEALTH:
				health_page.tap(event.position)
			elif page == THINGS:
				things_page.hear(event)
			elif page == PERFORMANCE:
				performance_page.hear(event)
			elif page == GUNS:
				guns_page.tap(event.position)
			else:
				skills_page.tap(event.position)
		elif event.is_action_pressed("menu_no"):
			if page != HEALTH or not health_page.back():
				close()
		elif event.is_action_pressed("menu_yes") and page == HEALTH:
			health_page.choose()
		elif event.is_action_pressed("menu_yes") and page == GUNS:
			guns_page.choose()
		elif page == THINGS:
			things_page.hear(event)
		elif page == PERFORMANCE:
			if event.is_action_pressed("setting_default"):
				performance_page.reset()
			else:
				performance_page.hear(event)


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("character") or event.is_action_pressed("things")) and _asleep == 0 and can_open():
		get_viewport().set_input_as_handled()
		open(THINGS if event.is_action_pressed("things") else -1)


# ------------------------------------------------------------------ how it looks

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	var pad := not Input.get_connected_joypads().is_empty()
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.offset_top = 26
	row.add_theme_constant_override("separation", 10)
	_root.add_child(row)
	hint(row, "L1" if pad else "Q")
	for text: String in PAGES:
		var tab := PanelContainer.new()
		var style := box(Color(0.07, 0.075, 0.08, 0.90), 8)
		style.border_color = Color(0.42, 0.40, 0.35)
		style.set_border_width_all(2)
		style.content_margin_left = 26
		style.content_margin_right = 26
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		tab.add_theme_stylebox_override("panel", style)
		label(tab, text, 30, PLAIN)
		row.add_child(tab)
		_tabs.append(tab)
	hint(row, "R1" if pad else "Tab")
	_panel = PanelContainer.new()
	var back := box(Color(0.07, 0.075, 0.08, 0.93), 8)
	back.border_color = Color(0.42, 0.40, 0.35)
	back.set_border_width_all(2)
	back.set_content_margin_all(24)
	_panel.add_theme_stylebox_override("panel", back)
	_panel.custom_minimum_size = Vector2(1500, 880)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = 44
	_panel.offset_bottom = 44
	_root.add_child(_panel)
	health_page = HealthPage.new()
	health_page.setup(survivor)
	_panel.add_child(health_page)
	skills_page = SkillsPage.new()
	skills_page.setup(survivor)
	_panel.add_child(skills_page)
	things_page = ThingsPage.new()
	things_page.setup(survivor)
	_panel.add_child(things_page)
	guns_page = GunsPage.new()
	guns_page.setup(survivor)
	_panel.add_child(guns_page)
	performance_page = PerformancePage.new()
	performance_page.setup(survivor.main.performance)
	_panel.add_child(performance_page)
	things_page.lists.placing.connect(func(it: Dictionary):
		close()
		survivor.main.placer.begin(it))
	things_page.lists.setting.connect(func(it: Dictionary):
		close()
		survivor.main.placer.unpack(it))


static func box(color: Color, round_ := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(round_)
	return s


static func label(to: Node, text: String, size: int, color := PLAIN) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)
	return l


## A button's name beside the tabs, readable on whatever is behind.
static func hint(to: Node, text: String) -> void:
	var l := label(to, text, 26, DIM)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
