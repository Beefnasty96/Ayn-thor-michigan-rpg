class_name EntryMenu
extends CanvasLayer
## Doors and windows: look at one from close by, and X (E on a keyboard) opens a menu with what can be done to
## it. Nothing opens by itself. What there is to know about doors and windows is in Openings.
##   D-pad or left stick / arrows, W S   choose       A or X / Enter, E   do it       B / Esc   close
##   Or tap a line on the touch screen.

const FAR := 2.3                     ## from the eyes, meters
const CLEAR_TIME := 1.8              ## seconds to pick the glass out of a frame
const OPEN_TIME := 0.45
const PRY_TIME := 4.5                ## seconds for one of Openings.PRYING steps with a steel shutter, for somebody of middling strength
const ALARM_AT := 4                  ## the step that sets off the alarm
const PLAIN := Color(0.93, 0.91, 0.86)
const PICKED := Color(0.13, 0.11, 0.08)

## The player went through a window with glass still in it. Survivor decides what that does.
signal cut_by_glass
## They broke one with nothing in their hands.
signal broke_by_hand
## An alarm went off at a gun store. at: in the scene.
signal alarmed(at: Vector3)

var player: Player
var world: WorldStreamer
var bullets: Bullets
var searcher: Searcher
var openings: Openings
var target := {}                     ## the door or window looked at (see Openings.find), or {}
var current := {}                    ## the one whose menu is open, or {}
var choices := []                    ## ids of the lines in the menu
var picked := 0
var busy := {}                       ## what the hands are doing: {"what", "left", "whole", "done"}, or {}
var _stopped := false                ## they let go of the pry bar
var _way := {}                       ## how to climb through `current`
var _menu: PanelContainer
var _title: Label
var _note: Label
var _list: VBoxContainer
var _hint: Label
var _message: Label
var _message_left := 0.0
var _progress: ProgressBar
var _timer := 0.0
var _asleep := 0                     ## physics steps until the player moves again
var _stick := false                  ## pushed over, waiting to come back


func setup(player_: Player, world_: WorldStreamer, bullets_: Bullets, searcher_: Searcher) -> void:
	player = player_
	world = world_
	bullets = bullets_
	searcher = searcher_
	openings = world.openings
	searcher.rival = self
	layer = 5


func _ready() -> void:
	_build()


func is_open() -> bool:
	return not current.is_empty()


## Is a door or window what the player means, rather than the furniture `other` meters away?
func wins(other: float) -> bool:
	if is_open() or not busy.is_empty():
		return true
	if target.is_empty():
		return false
	if target.weak:
		return other == INF and player.vehicle_in_reach() == null
	return float(target.far) < other


## What to write at the bottom of the screen, "" for nothing.
func prompt(pad: bool) -> String:
	if is_open() or not busy.is_empty() or player.climbing() or not wins(searcher.distance()):
		return ""
	return "%s   %s" % ["X" if pad else "E", _name(target)]


func _name(t: Dictionary) -> String:
	if t.type == "door":
		var bay := openings.is_bay(t.key, t.n)
		if t.door.has("no"):
			return ("Padlocked unit %d" if openings.is_sealed(t.key, t.n) else "Unit %d") % int(t.door.no)
		if openings.is_sealed(t.key, t.n):
			return "Steel shutter"
		if openings.is_locked(t.key, t.n) and openings.is_tried(t.key, t.n) and not openings.is_open(t.key, t.n):
			return "Locked garage door" if bay else "Locked door"
		return "Garage door" if bay else "Door"
	return "Broken window" if openings.state(t) >= Openings.BROKEN else "Window"


func look() -> Dictionary:
	if player.vehicle != null or player.flying or player.climbing():
		return {}
	var t := openings.find(player.eyes(), -player.camera.global_basis.z, FAR, [player.get_rid()])
	if not t.is_empty() and not t.has("weak"):
		t.weak = false
	return t


func _process(delta: float) -> void:
	_message_left -= delta
	_message.modulate.a = clampf(_message_left * 2.0, 0.0, 1.0)
	if player == null or not player.is_inside_tree():
		return
	if not busy.is_empty():
		busy.left -= delta
		_progress.value = 1.0 - busy.left / busy.whole
		if busy.left <= 0.0:
			var done: Callable = busy.done
			_free()
			done.call()
	_timer -= delta
	if _timer > 0.0 or is_open():
		return
	_timer = 0.08
	target = look()


# ------------------------------------------------------------------ the choices

## What can be done to a door or window from here: [[id, text], ...], and a line about it.
func offers(t: Dictionary) -> Array:
	var list := []
	var note := ""
	_way = {}
	if t.type == "door":
		var locked := openings.is_locked(t.key, t.n)
		if openings.is_sealed(t.key, t.n):
			if t.inside:
				return [[["open_door", "Unlock the shutter"]], ""]
			var done: int = openings.pried.get("%s:%d" % [t.key, t.n], 0)
			if openings.has_padlock(t.key, t.n):
				if not _has_pry_bar():
					return [[], "A padlock. It takes a pry bar."]
				return [[["pry", "Pry off the padlock" if done == 0 else "Keep prying (%d %%)" % (done * 100 / SelfStorage.STEPS)]], "Somebody paid to keep this shut. It is loud."]
			if not _has_pry_bar():
				return [[], "A steel shutter with padlocks. It takes a pry bar."]
			return [[["pry", "Pry it open" if done == 0 else "Keep prying (%d %%)" % (done * 100 / Openings.PRYING)]], "Nobody got in here. It is hard work, and loud."]
		if openings.is_open(t.key, t.n):
			return [[["close_door", "Close door"]], ""]
		list.append(["open_door", "Open door"])
		if t.inside:
			list.append(["unlock", "Unlock door"] if locked else ["lock", "Lock door"])
			note = "Locked. It opens from this side." if locked else ""
		elif _has_key(t.key):
			list.append(["unlock", "Unlock door"] if locked else ["lock", "Lock door"])
			note = "You have the key."
		elif locked and openings.is_tried(t.key, t.n):
			note = "You need a key, or another way in."
		return [list, note]
	var now := openings.state(t)
	if now != Openings.SHUT:
		_way = openings.way_through(t, now, not t.inside, t.x, [player.get_rid()])
		var high := not _way.is_empty() and float(_way.low) - player.global_position.y > Openings.CLIMB
		if not _way.is_empty() and not high:
			var drop := float(_way.drop)
			list.append(["climb", "Climb through" if drop < 2.0 else "Climb out (%d ft down)" % roundi(drop * 3.281)])
		else:
			note = "Too high to climb through." if high else "There is no room to get through."
	match now:
		Openings.SHUT:
			if openings.opens(t):
				list.append(["open", "Open window"])
				if openings.is_latched(t) and t.get("tried", false):
					note = "Locked from the inside."
			else:
				note = "This window doesn't open."
			list.append(["break", "Break window"])
		Openings.OPEN:
			list.append(["shut", "Close window"])
		Openings.BROKEN:
			list.push_front(["clear", "Clear glass"])
			if not _way.is_empty() and note == "":
				note = "Broken glass sticks out of the frame."
	return [list, note]


func open(t: Dictionary, note := "") -> void:
	var o := offers(t)
	if (o[0] as Array).is_empty():
		say(o[1])
		return
	current = t
	picked = 0
	choices = (o[0] as Array).map(func(c): return c[0])
	_title.text = _name(t)
	_note.text = note if note != "" else o[1]
	_note.visible = _note.text != ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for c: Array in o[0]:
		var line := PanelContainer.new()
		var l := Label.new()
		l.text = c[1]
		l.add_theme_font_size_override("font_size", 34)
		line.add_child(l)
		_list.add_child(line)
	_hint.text = "A   Select      B   Close" if _pad() else "E   Select      Esc   Close"
	_paint()
	_menu.visible = true
	_menu.reset_size()
	_asleep = 0
	player.process_mode = Node.PROCESS_MODE_DISABLED


func close() -> void:
	current = {}
	_menu.visible = false
	_asleep = 3           # or the button that chose something would make them jump, too
	target = {}
	_timer = 0.0


func _physics_process(_delta: float) -> void:
	if _asleep > 0:
		_asleep -= 1
		if _asleep == 0:
			player.process_mode = Node.PROCESS_MODE_INHERIT


static func _pad() -> bool:
	return not Input.get_connected_joypads().is_empty()


func pick(id: String) -> void:
	var t := current
	var way := _way
	close()
	match id:
		"open_door":
			if not t.inside and openings.is_locked(t.key, t.n) and not openings.is_sealed(t.key, t.n) and _has_key(t.key):
				openings.set_locked(t.key, t.n, false)
				bullets.noise("latch", _door_middle(t), -8.0)
				say("The key fits.")
			if openings.try_door(t.key, t.n, t.inside):
				bullets.forget_marks(_door_middle(t), 1.4)
				bullets.noise("door", _door_middle(t), -6.0)
			else:
				bullets.noise("rattle", _door_middle(t), -4.0)
				say("It's bolted from the inside." if t.door.has("bolted") else "It's locked. You need a key, or another way in.")
		"close_door":
			if openings.is_burst(t.key, t.n):
				say("They broke it down. It won't close any more.")
			elif openings.doorway_taken(t.key, t.n):
				say("Something is in the doorway.")
			else:
				openings.set_door(t.key, t.n, false)
				bullets.noise("door", _door_middle(t), -6.0)
		"pry":
			_stopped = false
			_pry(t)
		"lock", "unlock":
			openings.set_locked(t.key, t.n, id == "lock")
			bullets.noise("latch", _door_middle(t), -8.0)
			say("Door locked." if id == "lock" else "Door unlocked.")
		"open":
			if openings.is_latched(t) and not t.inside:
				bullets.noise("rattle", t.hit, -8.0)
				t.tried = true
				open(t, "Locked from the inside.")
				picked = choices.find("break")
				_paint()
				return
			bullets.noise("sash", t.hit, -8.0)
			_do("Opening the window", OPEN_TIME, func(): openings.try_window(t, t.inside))
		"shut":
			bullets.noise("sash", t.hit, -8.0)
			_do("Closing the window", OPEN_TIME, func(): openings.set_state(t, Openings.SHUT))
		"break":
			# With the axe if it is in the hands, or else with whatever is, or an elbow.
			var swung: bool = player.axe != null and player.axe.out and player.axe.swing("axe_swing")
			var bare := not (swung or player.gun.out or player.axe.out or player.shovel.out or player.pry_bar.out or player.pickaxe.out or player.rod.out)
			_do("", 0.5 if swung else 0.2, func():
				bullets.smash(t, t.hit, player.camera.global_basis.z * -3.0)
				if bare:
					broke_by_hand.emit())
		"clear":
			bullets.noise("bits", t.hit, -6.0)
			_do("Clearing the glass", CLEAR_TIME, func(): openings.set_state(t, Openings.CLEARED))
		"climb":
			_climb(t, way)


## Is there a key to this building among what they carry?
func _has_key(key: String) -> bool:
	return searcher.stash != null and searcher.stash.carry.door_key(key)


func _has_pry_bar() -> bool:
	var carry: Carry = searcher.stash.carry if searcher.stash != null else null
	return player.pry_bar != null and (player.pry_bar.out or carry == null or carry.has("pry_bar"))


## One step after the other, until it gives way or they let go: B, a wound, or no breath left.
func _pry(t: Dictionary) -> void:
	if player.stamina.left < 12.0:
		say("You are out of breath. Rest a moment.")
		return
	if not player.pry_bar.out:
		player.take(player.pry_bar)
	var at := _door_middle(t)
	var health := player.health.health()
	bullets.noise("pry", at, -2.0)
	_do("Prying the %s   %d %%   %s   Let go" % ["padlock off" if openings.has_padlock(t.key, t.n) else "shutter open", int(openings.pried.get("%s:%d" % [t.key, t.n], 0)) * 100 / openings.steps(t.key, t.n), "B" if _pad() else "Esc"], PRY_TIME / player.pry_bar.pace(), func():
		if _stopped or player.health.dead:
			return
		player.pry_bar._wear(0.25)
		player.exert(7.0, 40.0, 25.0)
		player.strain(3.0, {"upper_arm_r": 1.0, "upper_arm_l": 0.8, "forearm_r": 0.6, "forearm_l": 0.5})
		get_tree().call_group("ears", "hear", at, 0.45)
		bullets.noise("clang", at, -5.0)
		var open_now := openings.pry(t.key, t.n)
		if int(openings.pried["%s:%d" % [t.key, t.n]]) == ALARM_AT and openings.is_store_sealed(t.key):
			StoreAlarm.start(world._loaded[t.k].node, at + Vector3.UP * 1.75)
			alarmed.emit(at)
		if open_now:
			bullets.noise("shutter", at, 0.0)
			openings.set_door(t.key, t.n, true)
			say("It gives way.")
		elif player.health.health() < health:
			say("You let go.")
		else:
			_pry(t))


func _door_middle(t: Dictionary) -> Vector3:
	var c: Vector2 = t.door.c
	return (world._loaded[t.k].node as Node3D).position + Vector3(c.x, float(t.door.floor) + 1.05, c.y)


func _climb(t: Dictionary, way: Dictionary) -> void:
	if openings.state(t) == Openings.BROKEN:
		player.climbed.connect(func():
			bullets.noise("bits", player.global_position + Vector3.UP, -10.0)
			cut_by_glass.emit(), CONNECT_ONE_SHOT)
	player.climb(way)


## Something that takes a moment. The player stands still meanwhile.
func _do(what: String, seconds: float, done: Callable) -> void:
	busy = {"what": what, "left": seconds, "whole": seconds, "done": done}
	if what != "":
		_asleep = 0
		player.process_mode = Node.PROCESS_MODE_DISABLED
		_progress.visible = true
		_progress.value = 0.0
		say(what, seconds + 0.2)


func _free() -> void:
	busy = {}
	_progress.visible = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_timer = 0.0


func say(text: String, seconds := 3.0) -> void:
	_message.text = text
	_message_left = seconds


# ------------------------------------------------------------------ buttons

## With the menu open, nothing else hears the buttons.
func _input(event: InputEvent) -> void:
	if not busy.is_empty() and busy.what != "":
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("menu_no") and String(busy.what).begins_with("Prying"):
			_stopped = true
			_free()
			say("You let go.", 1.5)
		return
	if not is_open():
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_LEFT_Y:
			if absf(event.axis_value) < 0.35:
				_stick = false
			elif absf(event.axis_value) > 0.6 and not _stick:
				_stick = true
				_step(1 if event.axis_value > 0.0 else -1)
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed:            # when the finger lifts, or the pistol would go off
			_tap(event.position)
	elif event.is_action_pressed("menu_no"):
		close()
	elif event.is_action_pressed("menu_yes"):
		pick(choices[picked])
	elif event.is_action_pressed("menu_down"):
		_step(1)
	elif event.is_action_pressed("menu_up"):
		_step(-1)


func _step(by: int) -> void:
	picked = posmod(picked + by, choices.size())
	_paint()


func _tap(at: Vector2) -> void:
	for i in _list.get_child_count():
		if (_list.get_child(i) as Control).get_global_rect().grow(4).has_point(at):
			pick(choices[i])
			return
	if not _menu.get_global_rect().has_point(at):
		close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and busy.is_empty() and not target.is_empty() and wins(searcher.distance()):
		open(target)
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ how it looks

func _paint() -> void:
	for i in _list.get_child_count():
		var line: PanelContainer = _list.get_child(i)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.86, 0.70, 0.36) if i == picked else Color(1, 1, 1, 0.05)
		box.set_corner_radius_all(5)
		box.content_margin_left = 18
		box.content_margin_right = 18
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		line.add_theme_stylebox_override("panel", box)
		(line.get_child(0) as Label).add_theme_color_override("font_color", PICKED if i == picked else PLAIN)


func _build() -> void:
	_menu = PanelContainer.new()
	_menu.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.075, 0.08, 0.90)
	style.border_color = Color(0.42, 0.40, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(20)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.custom_minimum_size = Vector2(440, 0)
	# Beside the crosshair, so that what it is about stays in view.
	_menu.anchor_left = 0.56
	_menu.anchor_right = 0.56
	_menu.anchor_top = 0.5
	_menu.anchor_bottom = 0.5
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_menu)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_menu.add_child(col)
	_title = _label(col, 30, Color(0.97, 0.95, 0.90))
	_note = _label(col, 22, Color(0.86, 0.72, 0.46))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	col.add_child(_list)
	_hint = _label(col, 20, Color(0.75, 0.73, 0.68))
	_message = _label(self, 30, Color(1, 1, 1))
	_message.add_theme_color_override("font_outline_color", Color.BLACK)
	_message.add_theme_constant_override("outline_size", 8)
	_message.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_message.offset_left = 0             # (or it stays at the left edge of the screen)
	_message.offset_right = 0
	_message.offset_top = -210
	_message.offset_bottom = -210
	_progress = ProgressBar.new()
	_progress.visible = false
	_progress.show_percentage = false
	_progress.max_value = 1.0
	_progress.step = 0.0
	_progress.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_progress.offset_left = -160
	_progress.offset_right = 160
	_progress.offset_top = -196
	_progress.offset_bottom = -182
	for part: Array in [["background", Color(0.1, 0.1, 0.1, 0.8)], ["fill", Color(0.86, 0.70, 0.36)]]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = part[1]
		bar.set_corner_radius_all(4)
		_progress.add_theme_stylebox_override(part[0], bar)
	add_child(_progress)


func _label(to: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	return l
