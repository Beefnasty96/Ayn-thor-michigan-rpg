class_name CarMenu
extends CanvasLayer
## What can be done with a car. X (E on a keyboard) beside one opens the first menu, B (R) in the driver's seat the other;
## from there it goes on to the trunk, the glove box and the mechanics window (CarWindow).
## In the driver's seat: Y / N starts and stops the engine, R1 / L the lights, L1 / Q the horn, X / E gets out.

const PLAIN := Color(0.93, 0.91, 0.86)
const PICKED := Color(0.13, 0.11, 0.08)
const NOTE := Color(0.86, 0.72, 0.46)
const HOTWIRE_LEVEL := 2
const SLIM_LEVEL := 1

## They broke a window with nothing in their hands. Survivor decides what that does.
signal broke_by_hand

var player: Player
var world: WorldStreamer
var bullets: Bullets
var searcher: Searcher
var cars: Cars
var carry: Carry
var pumps: GasPumps
var car: Vehicle                     ## the one the menu is about, or null: a Car, a MotorBoat or a Trailer
var chores := BoatChores.new()       ## what there is to do with boats and trailers
var choices := []                    ## [id, text] of each line
var picked := 0
var busy := {}                       ## {"what", "left", "whole", "each": Callable or null, "done": Callable}, or {}
var window: CarWindow
var _menu: PanelContainer
var _title: Label
var _note: Label
var _finds: Label
var _list: VBoxContainer
var _hint: Label
var _message: Label
var _message_left := 0.0
var _progress: ProgressBar
var _stick := false
var _asleep := 0
var _tool: AudioStreamPlayer
var _in_trunk := false


func setup(player_: Player, world_: WorldStreamer, bullets_: Bullets, searcher_: Searcher, cars_: Cars, carry_: Carry) -> void:
	player = player_
	world = world_
	bullets = bullets_
	searcher = searcher_
	cars = cars_
	carry = carry_
	cars.menu = self
	chores.menu = self
	layer = 5
	searcher.closed.connect(_searched)


func _ready() -> void:
	Player._bind("car_engine", [Player._key(KEY_N), Player._btn(JOY_BUTTON_Y)])
	Player._bind("car_lights", [Player._key(KEY_L), Player._btn(JOY_BUTTON_RIGHT_SHOULDER)])
	Player._bind("car_horn", [Player._key(KEY_Q), Player._btn(JOY_BUTTON_LEFT_SHOULDER)])
	Player._bind("car_menu", [Player._key(KEY_R), Player._btn(JOY_BUTTON_B)])
	Player._bind("menu_other", [Player._key(KEY_F), Player._btn(JOY_BUTTON_Y)])
	_build()
	window = CarWindow.new()
	window.menu = self
	window.visible = false
	add_child(window)


func is_open() -> bool:
	return _menu.visible or window.visible


# ------------------------------------------------------------------ the skill

func level() -> int:
	return player.skills.level("mechanics")


func learn(points: float) -> void:
	player.skills.gain("mechanics", points)


# ------------------------------------------------------------------ the choices

func inside() -> bool:
	return car != null and car.rider == player


## Can one get in, or at least reach in?
func _way_in(s: CarState) -> bool:
	if not s.locked or carry.key_for(s.id):
		return true
	for w: String in ["fl", "fr", "rl", "rr"]:
		if s.could_have("win_" + w) and (not s.has("win_" + w) or not s.has("door_" + w)):
			return true
	return not s.has("windshield")


func offers() -> Array:
	if not car is Car:
		return chores.offers(car)
	var s: CarState = car.state
	var list := []
	var note := ""
	if inside():
		if car.running:
			list.append(["engine", "Turn the engine off"])
		elif s.key_in or s.wired or carry.key_for(s.id):
			list.append(["engine", "Start the engine"])
		else:
			note = "You have no key." + (" It may be somewhere in the %s it stands at." % _home(s) if s.key_at == "house" and cars.records[s.id].home != "" else "")
			list.append(["hotwire", "Hotwire it   %d%%" % roundi(wire_chance() * 100.0)])
		list.append(["glove", "Look in the glove box"])
		list.append(["lights", "Lights off" if car.lights else "Lights on"])
		if car.has_hatch():
			list.append(["back", "Go in the back"])
		list.append_array(chores.behind(car))
		list.append(["out", "Get out"])
		return [list, note]
	var move := ["shut", "Shut the back" if s.has("trunk") else "Pull the ramp in"] if s.open else ["raise", "Open the back" if s.has("trunk") else "Put the ramp out"]
	if car.aboard(player.global_position + Vector3.UP * 0.3):
		list.append(move)
		if car.has_hatch():
			list.append(["in", "Sit at the wheel"])
		list.append(["trunk", "Look through the cargo"])
		list.append(["lights", "Lights off" if car.lights else "Lights on"])
		return [list, note]
	var open_ := _way_in(s)
	if open_:
		list.append(["in", "Get in"])
	else:
		note = "Locked. The key may be in the %s." % _home(s) if s.key_at == "house" and cars.records[s.id].home != "" else "Locked, and no key in sight."
		if carry.has("slim_jim"):
			list.append(["slim", "Open it with the slim jim   %d%%" % roundi(_slim_chance() * 100.0)])
		list.append(["smash", "Smash the driver's window"])
	var bed: bool = CarCatalog.shape(s.kind).form == "pickup"
	if car.roomy:
		if open_ or car.gapes():
			list.append(move)
		if car.gapes():
			list.append(["trunk", "Look through the cargo"])
	elif open_ or bed or not s.has("trunk"):
		list.append(["trunk", "Look at the bed" if bed else "Open the trunk" if CarCatalog.shape(s.kind).form == "sedan" else "Open the back"])
	list.append(["work", "Mechanics"])
	if _may_jump(s):
		if carry.has("jumper_cables"):
			var from := _donor(car)
			list.append(["cables", "Jump it from the %s" % _short(from.title.get_slice(" (", 0)) if from != null else "Jump it with the cables"])
		if not _jump_pack().is_empty():
			list.append(["pack", "Jump it with the jump pack"])
	list.append_array(chores.behind(car))
	if pumps != null and s.has("gas_tank") and s.fuel < tank() - 0.1:
		var p := pumps.near(car.global_position, car.long * 0.5 + 4.0)
		if not p.is_empty():
			list.append(["pump", "Fill up at the pump"])
	if s.has("gas_tank"):
		if s.fuel < tank() - 0.1 and not carry.can(true).is_empty():
			list.append(["pour", "Pour in gas from the can"])
		if s.fuel > 0.05 and not carry.can(false).is_empty():
			list.append(["siphon", "Siphon the gas out"])
	if carry.key_for(s.id):
		list.append(["lock", "Unlock" if s.locked else "Lock"])
	return [list, note]


func tank() -> float:
	return car.state.tank()


func open(c: Vehicle, note := "") -> void:
	if not busy.is_empty() or window.visible:
		return
	car = c
	if inside() and absf(c.speed) > 1.0:
		say("Stop first.")
		car = null
		return
	var o := offers()
	choices = o[0]
	picked = 0
	_title.text = c.title
	_note.text = note if note != "" else o[1]
	_note.visible = _note.text != ""
	var finds: String = c.state.finds() if not inside() and c is Car else ""
	_finds.text = "Quality parts worth taking:\n" + finds
	_finds.visible = finds != ""
	if not inside() and c is Car:
		_note.text = String(Traction.DRIVES[c.state.drive()].n) + ("\n" + _note.text if _note.text != "" else "")
		_note.visible = true
	for l in _list.get_children():
		_list.remove_child(l)
		l.queue_free()
	for e: Array in choices:
		var line := PanelContainer.new()
		var l := Label.new()
		l.text = e[1]
		l.add_theme_font_size_override("font_size", 34)
		line.add_child(l)
		_list.add_child(line)
	_hint.text = "A   Select      B   Close" if EntryMenu._pad() else "E   Select      Esc   Close"
	_paint()
	_menu.visible = true
	_menu.reset_size()
	_hold_still()


func _hold_still() -> void:
	_asleep = 0
	player.process_mode = Node.PROCESS_MODE_DISABLED
	if player.vehicle != null:
		player.vehicle.gas = 0.0
		player.vehicle.steer_input = 0.0
		player.vehicle.brake = 0.0
		player.vehicle.handbrake = true


func close() -> void:
	_menu.visible = false
	window.visible = false
	if is_instance_valid(car) and car is Car and not _in_trunk:
		car.shut_all()
	if not _in_trunk:
		car = null
	_asleep = 3           # or the button that chose something would make them jump, too


## Whatever they were doing, it isn't finished.
func stop() -> void:
	busy = {}
	_tool.stop()
	_progress.visible = false
	_message_left = 0.0
	close()


func _physics_process(_delta: float) -> void:
	if _asleep > 0:
		_asleep -= 1
		if _asleep == 0 and not searcher.is_open() and not is_open() and busy.is_empty():
			player.process_mode = Node.PROCESS_MODE_INHERIT


func pick(id: String) -> void:
	var c := car
	close()
	if chores.pick(c, id):
		return
	var s: CarState = c.state
	match id:
		"in":
			if s.locked:
				s.locked = false
				bullets.noise("latch", c.global_position + Vector3.UP, -6.0)
			s.touched = true
			player.get_on(c)
		"out":
			player.get_off()
		"back":
			c.settle()
			player.get_off(c.standing_room())
		"raise":
			if s.locked and not c.aboard(player.global_position + Vector3.UP * 0.3):
				s.locked = false
				bullets.noise("latch", c.global_position + Vector3.UP, -6.0)
			c.open_back(true)
		"shut":
			var why: String = c.why_open()
			if why != "":
				say(why)
			else:
				c.open_back(false)
		"smash":
			# With what is in the hands, or else a fist.
			var swung: bool = player.axe != null and player.axe.out and player.axe.swing("axe_swing")
			if not (swung or player.gun.out or player.axe.out or player.shovel.out or player.pry_bar.out or player.pickaxe.out or player.rod.out):
				broke_by_hand.emit()
			_work(c, "", 0.35, func():
				for w in s.hurt("win_fl", 500.0):
					bullets.noise("glass", c.to_global(Vector3(-c.half, 1.0, c.seat.z)), 0.0)
					bullets.puff(c.to_global(Vector3(-c.half, 1.0, c.seat.z)), c.global_basis.x, Color(0.75, 0.82, 0.85), 18, 2.5)
				s.locked = false
				cars.changed(s.id))
		"slim":
			var odds := _slim_chance()
			var jim := carry.best(["slim_jim"])
			_work(c, "Feeling for the lock", 5.0, func():
				carry.wear_tool(jim)
				if randf() < odds:
					s.locked = false
					s.touched = true
					bullets.noise("latch", c.global_position + Vector3.UP, -6.0)
					learn(_worth(s, "slim", 12.0))
					cars.changed(s.id)
					say("It is open.")
				else:
					learn(1.0)
					say("It slips off. Try again."))
		"cables":
			_jump(c, true)
		"pack":
			_jump(c, false)
		"trunk":
			var boxy := CarCatalog.shape(s.kind).form as String
			if not c.roomy:
				c.swing("trunk", true)
			_in_trunk = true
			car = c
			_search("%s of the %s" % ["Cargo" if c.roomy else "Bed" if boxy == "pickup" else "Trunk" if boxy == "sedan" else "Back", _short(c.title)], s.info().trunk, "trunk", s.trunk)
		"glove":
			car = c
			_in_trunk = true
			_search("Glove box", s.info().glove, "glove", s.glove)
		"work":
			car = c
			_hold_still()
			window.open(c)
		"engine":
			c.toggle_engine_with(carry)
		"lights":
			c.toggle_lights()
		"hotwire":
			if CarTools.best("screwdriver", carry.every()) == "":
				say("You need a screwdriver to get at the wires.")
				return
			var odds := wire_chance()
			var plan := CarTools.plan("wires", ["screwdriver"], "off", carry.every())
			_work(c, "Hotwiring", 6.0 * float(plan.time), func():
				for it: Dictionary in plan["items"]:
					carry.wear_tool(it)
				if randf() < odds:
					s.wired = true
					learn(_worth(s, "hotwire", 20.0))
					c.start()
				else:
					learn(2.0)
					say("No spark. Try again."))
		"pour":
			var can := carry.can(true)
			var step := func(dt: float) -> bool:
				var g := Items.pour_out(can, minf(dt * 0.45, tank_of(s) - s.fuel) * Items.OZ) / Items.OZ
				s.fuel += g
				return g > 0.0001
			s.touched = true
			_work(c, "Pouring in gas", minf(Items.gas(can), tank_of(s) - s.fuel) / 0.45, _tanked.bind(c), step, "pour")
		"siphon":
			var can := carry.can(false)
			var step := func(dt: float) -> bool:
				var g := Items.pour_in(can, "gas", minf(dt * 0.35, s.fuel) * Items.OZ) / Items.OZ
				s.fuel -= g
				return g > 0.0001
			s.touched = true
			_work(c, "Siphoning gas", minf(s.fuel, Items.room(can, "gas") / Items.OZ) / 0.35, func():
				carry.tell()
				say(_in_the_can(can)), step, "pour")
		"pump":
			var p := pumps.near(c.global_position, c.long * 0.5 + 4.0)
			if p.is_empty():
				return
			if pumps.left(p) <= 0.05:
				say("The pump is dry.")
				return
			s.touched = true
			var step := func(dt: float) -> bool:
				var g := pumps.draw_off(p, minf(dt * 1.6, tank_of(s) - s.fuel))
				s.fuel += g
				return g > 0.0001
			_work(c, "Filling up", (tank_of(s) - s.fuel) / 1.6, _tanked.bind(c), step, "pour")
		"lock":
			s.locked = not s.locked
			s.touched = true
			bullets.noise("latch", c.global_position + Vector3.UP, -6.0)
			say("Locked." if s.locked else "Unlocked.")


## How much gas is in what somebody carries it in.
static func _in_the_can(can: Dictionary) -> String:
	if can.id == "gas_can":
		return "%.1f gallons in the can." % Items.gas(can)
	return "%s of gasoline in the %s." % [Items.amount(Items.liquid(can).oz, ItemKinds.VESSELS[can.id][0]), Items.title(can).to_lower()]


## The pump one stands at with a gas can, or anything else that gas goes into, that has room, or {}.
func _pump_here() -> Dictionary:
	if pumps == null or player.vehicle != null or player.flying or player.hauling != null or carry.can(false).is_empty() or player.vehicle_in_reach() != null:
		return {}
	return pumps.near(player.global_position, 1.7)


## For the bottom of the screen.
func prompt(pad: bool) -> String:
	if _pump_here().is_empty():
		return ""
	return "%s   Fill the %s" % ["X" if pad else "E", Items.title(carry.can(false)).to_lower()]


func _fill_can() -> void:
	var p := _pump_here()
	if pumps.left(p) <= 0.05:
		say("The pump is dry.")
		return
	var can := carry.can(false)
	var step := func(dt: float) -> bool:
		var g := pumps.draw_off(p, minf(dt * 1.0, Items.room(can, "gas") / Items.OZ))
		Items.pour_in(can, "gas", g * Items.OZ)
		return g > 0.0001
	_work(null, "Filling the %s" % Items.title(can).to_lower(), Items.room(can, "gas") / Items.OZ, func():
		carry.tell()
		say(_in_the_can(can)), step, "pour")


static func tank_of(s: CarState) -> float:
	return s.tank()


func _tanked(c: Vehicle) -> void:
	carry.tell()
	c.refresh()
	say("%.1f of %d gallons in the tank." % [c.state.fuel, roundi(tank_of(c.state))])


func _slim_chance() -> float:
	return CarState.chance(level(), SLIM_LEVEL) * lerpf(1.0, Stars.good(carry.best(["slim_jim"])), 0.5)


## How likely hotwiring works out, with what is at hand for it.
func wire_chance() -> float:
	var have := carry.every()
	return CarTools.chance(level(), HOTWIRE_LEVEL, CarTools.plan("wires", ["screwdriver"] if CarTools.best("screwdriver", have) != "" else [], "off", have).odds)


# ------------------------------------------------------------------ dead batteries

func _may_jump(s: CarState) -> bool:
	return s.has("battery") and s.charge < CarTools.JUMPS_FROM


## The jump pack with something left in it, or {}.
func _jump_pack() -> Dictionary:
	for it: Dictionary in carry.every():
		if it.id == "jump_pack" and float(it.get("cond", 100.0)) >= CarTools.JUMP_COSTS - 2.0:
			return it
	return {}


## The car close by with the most in its battery, for jumper cables, or null.
func _donor(c: Car) -> Car:
	var best: Car = null
	for o: Car in cars.live.values():
		if o != c and o.state.has("battery") and o.state.charge > 0.35 and o.global_position.distance_to(c.global_position) < CarTools.CABLE + (o.long - 4.7) * 0.5 \
				and (best == null or o.state.charge > best.state.charge):
			best = o
	return best


## Why the cables or the pack can't be put on, or "".
func _no_jump(c: Car, from: Car, cables: bool) -> String:
	if c.state.locked and c.state.has("hood"):
		return "The hood opens from inside, and the car is locked."
	if not cables:
		return ""
	if from == null:
		return "The cables need another car with a good battery parked close to this one."
	if from.state.locked and from.state.has("hood"):
		return "The other car is locked, and its hood opens from inside."
	return ""


func _jump(c: Car, cables: bool) -> void:
	var from := _donor(c) if cables else null
	var why := _no_jump(c, from, cables)
	if why != "":
		say(why, 4.0)
		return
	var s := c.state
	c.swing("hood", true)
	if from != null:
		from.swing("hood", true)
	_work(c, "Connecting the jumper cables" if cables else "Connecting the jump pack", 7.0, func():
		var more := CarTools.JUMP
		if cables:
			if not is_instance_valid(from):
				return
			var with := carry.best(["jumper_cables"])
			more = minf(more * Stars.good(with), from.state.charge * 0.6)
			carry.wear_tool(with)
			if not from.running:
				from.state.charge = maxf(from.state.charge - more * 0.5, 0.0)
			from.state.touched = true
			from.shut_all()
		else:
			var pack := _jump_pack()
			if pack.is_empty():
				return
			more *= Stars.by(pack, [0.82, 1.0, 1.22])
			pack["cond"] = maxf(float(pack.get("cond", 100.0)) - CarTools.JUMP_COSTS, 0.0)
			carry.tell()
		s.charge = minf(s.charge + more, 1.0)
		s.touched = true
		c.shut_all()
		bullets.noise("latch", c.global_position + Vector3.UP * 0.7, -6.0)
		learn(_worth(s, "jump", 10.0))
		say("The battery is at %d%%. Try to start it." % roundi(s.charge * 100.0)))


## What there is to learn from a part: the first time all of it, later little.
func _worth(s: CarState, what: String, points: float) -> float:
	if s.learned.has(what):
		return points * 0.1
	s.learned[what] = true
	return points


static func _short(title: String) -> String:
	return " ".join(title.split(" ").slice(-2))


func _search(name_: String, lb: float, what: String, list: Array) -> void:
	searcher.open({"name": name_, "lb": lb, "key": "car:%s:%s" % [car.state.id, what], "room": "", "items": list})
	car.state.touched = true


func _searched() -> void:
	if not _in_trunk:
		return
	_in_trunk = false
	if car != null and is_instance_valid(car):
		if car is Car:
			car.shut_all()
		car.refresh()
	car = null


## Something that takes a while. each(dt) is called all along and may stop it by returning false.
func _work(c: Vehicle, what: String, seconds: float, done: Callable, each := Callable(), sound := "") -> void:
	car = c
	busy = {"what": what, "left": seconds, "whole": maxf(seconds, 0.01), "done": done, "each": each}
	_hold_still()
	_progress.visible = what != ""
	_progress.value = 0.0
	if what != "":
		say(what, seconds + 0.2)
	if sound != "":
		_tool.stream = CarSound.get_sound(sound)
		_tool.play()


func _process(delta: float) -> void:
	_message_left -= delta
	_message.modulate.a = clampf(_message_left * 2.0, 0.0, 1.0)
	var mine: Vehicle = player.vehicle if player != null and (player.vehicle is Car or player.vehicle is MotorBoat) else null
	if mine != null:
		mine.honking = Input.is_action_pressed("car_horn") and not is_open() and busy.is_empty() and not searcher.is_open()
	if busy.is_empty():
		return
	busy.left -= delta
	_progress.value = 1.0 - busy.left / busy.whole
	var go_on := true
	if (busy.each as Callable).is_valid():
		go_on = busy.each.call(delta)
	if busy.left <= 0.0 or not go_on:
		var done: Callable = busy.done
		busy = {}
		_tool.stop()
		_progress.visible = false
		_message_left = minf(_message_left, 0.1)
		var c := car
		if not window.visible:
			car = null
			_asleep = 2
		done.call()
		if window.visible and is_instance_valid(c):
			window.paint()


## The hands are needed for longer: work on a part (from the window).
func labor(what: String, seconds: float, done: Callable) -> void:
	_work(car, what, seconds, done, Callable(), "ratchet")


func say(text: String, seconds := 3.0) -> void:
	_message.text = text
	_message_left = seconds


# ------------------------------------------------------------------ buttons

func _input(event: InputEvent) -> void:
	if not busy.is_empty():
		if busy.what != "" and event.is_action_pressed("menu_no") and (busy.each as Callable).is_valid():
			busy.left = 0.0            # enough gas
		get_viewport().set_input_as_handled()
		return
	if window.visible:
		window.hear(event)
		get_viewport().set_input_as_handled()
		return
	if not _menu.visible:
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
		if not event.pressed:
			_tap(event.position)
	elif event.is_action_pressed("menu_no"):
		close()
	elif event.is_action_pressed("menu_yes"):
		pick(choices[picked][0])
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
			pick(choices[i][0])
			return
	if not _menu.get_global_rect().has_point(at):
		close()


## In the driver's seat. (Children of main.gd that come later hear the buttons first, so before Player.)
func _unhandled_input(event: InputEvent) -> void:
	var mine: Vehicle = player.vehicle if player.vehicle is Car or player.vehicle is MotorBoat else null
	if searcher.is_open():
		return
	if mine == null:
		if event.is_action_pressed("interact") and not _pump_here().is_empty():
			_fill_can()
			get_viewport().set_input_as_handled()
		return
	var did := true
	if event.is_action_pressed("car_engine"):
		mine.toggle_engine_with(carry)
	elif event.is_action_pressed("car_lights"):
		mine.toggle_lights()
	elif event.is_action_pressed("car_menu"):
		open(mine)
	elif event.is_action_pressed("car_horn"):
		mine._sound_on()
	else:
		did = false
	if did:
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ how it looks

func _paint() -> void:
	for i in _list.get_child_count():
		var line: PanelContainer = _list.get_child(i)
		line.add_theme_stylebox_override("panel", line_box(i == picked, 18, 8))
		(line.get_child(0) as Label).add_theme_color_override("font_color", PICKED if i == picked else PLAIN)


static func line_box(on: bool, wide: int, high: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.86, 0.70, 0.36) if on else Color(1, 1, 1, 0.05)
	box.set_corner_radius_all(5)
	box.content_margin_left = wide
	box.content_margin_right = wide
	box.content_margin_top = high
	box.content_margin_bottom = high
	return box


static func panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.075, 0.08, 0.92)
	style.border_color = Color(0.42, 0.40, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(20)
	return style


static func label(to: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	return l


func _build() -> void:
	_menu = PanelContainer.new()
	_menu.visible = false
	_menu.add_theme_stylebox_override("panel", panel())
	_menu.custom_minimum_size = Vector2(440, 0)
	_menu.anchor_left = 0.56
	_menu.anchor_right = 0.56
	_menu.anchor_top = 0.5
	_menu.anchor_bottom = 0.5
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_menu)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_menu.add_child(col)
	_title = label(col, 30, Color(0.97, 0.95, 0.90))
	_note = label(col, 22, NOTE)
	_finds = label(col, 22, CarState.TINTS[CarState.PREMIUM])
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	col.add_child(_list)
	_hint = label(col, 20, Color(0.75, 0.73, 0.68))
	_message = label(self, 30, Color.WHITE)
	_message.add_theme_color_override("font_outline_color", Color.BLACK)
	_message.add_theme_constant_override("outline_size", 8)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_message.offset_top = -210
	_message.offset_bottom = -210
	_message.z_index = 2
	_progress = ProgressBar.new()
	_progress.visible = false
	_progress.show_percentage = false
	_progress.max_value = 1.0
	_progress.step = 0.0
	_progress.z_index = 2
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
	_tool = AudioStreamPlayer.new()
	_tool.volume_db = -12.0
	add_child(_tool)


## What its key's building is called: people's cars stand at houses, trucks at stores, post offices, warehouses.
func _home(s: CarState) -> String:
	return "building" if cars.records[s.id].how == "fleet" else "house"
