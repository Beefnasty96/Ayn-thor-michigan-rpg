class_name CarWindow
extends PanelContainer
## The mechanics window: every part of a car with how well it was made and how much of it is left, a picture of the car from
## above in the same colors, and what can be done to the picked part, with which tools and how likely that works out.
## Tools count that somebody carries, that lie in the trunk, or on the ground beside the car (CarTools).
##   D-pad or stick   pick a part      A / E   take it off, or put one in      Y / F   swap it, or the other thing
##   X                mend a flat tire
##   L1 R1 / Q Tab    which of the parts at hand goes in                       B / Esc   close

const ROWS := 16
## What is done with tools, and whether something comes off or goes on: see CarTools.plan().
const WAYS := {"off": "off", "on": "on", "swap": "both", "mend": "on", "salvage": "off", "oil": "off"}
const GROUPS := [["Engine bay", ["engine", "battery", "hood", "head_l", "head_r", "windshield"]],
	["Left side", ["door_fl", "win_fl", "door_rl", "win_rl", "tire_fl", "brake_fl", "susp_fl", "tire_rl", "brake_rl", "susp_rl"]],
	["Right side", ["door_fr", "win_fr", "door_rr", "win_rr", "tire_fr", "brake_fr", "susp_fr", "tire_rr", "brake_rr", "susp_rr"]],
	["Rear", ["trunk", "back_glass", "tail_l", "tail_r", "gas_tank", "muffler"]]]

var menu: CarMenu
var car: Node3D                      ## a Car or a MotorBoat
var order: Array[String] = []        ## the parts this car can have
var picked := 0
var which := 0                       ## of the parts at hand that fit there, the best first
var _title: Label
var _sub: Label
var _rows: VBoxContainer
var _top: Control
var _what: Label
var _made: Label
var _says: Label
var _needs: Label
var _with: Label                     ## the tools at hand
var _act: Label
var _hint: Label
var _stick := Vector2i.ZERO


func _ready() -> void:
	add_theme_stylebox_override("panel", CarMenu.panel())
	custom_minimum_size = Vector2(1300, 860)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	_title = CarMenu.label(col, 34, Color(0.97, 0.95, 0.90))
	_sub = CarMenu.label(col, 22, Color(0.75, 0.73, 0.68))
	col.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	_rows.custom_minimum_size = Vector2(630, ROWS * 38)
	row.add_child(_rows)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	_top = Control.new()
	_top.custom_minimum_size = Vector2(560, 360)
	_top.draw.connect(_draw_car)
	right.add_child(_top)
	_what = CarMenu.label(right, 28, Color(0.97, 0.95, 0.90))
	_made = CarMenu.label(right, 26, Color.WHITE)
	_says = CarMenu.label(right, 22, Color(0.75, 0.73, 0.68))
	_needs = CarMenu.label(right, 22, Color(0.75, 0.73, 0.68))
	_needs.autowrap_mode = TextServer.AUTOWRAP_WORD
	_needs.custom_minimum_size.x = 560
	_with = CarMenu.label(right, 20, Color(0.62, 0.74, 0.60))
	_with.autowrap_mode = TextServer.AUTOWRAP_WORD
	_with.custom_minimum_size.x = 560
	_act = CarMenu.label(right, 24, CarMenu.NOTE)
	_act.autowrap_mode = TextServer.AUTOWRAP_WORD
	_act.custom_minimum_size.x = 560
	_hint = CarMenu.label(col, 20, Color(0.75, 0.73, 0.68))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func open(c: Node3D) -> void:
	car = c
	order = []
	for g: Array in car.state.groups():
		for p: String in g[1]:
			if c.state.parts.has(p):
				order.append(p)
	picked = 0
	which = 0
	visible = true
	if c is Car and not c.state.locked:
		c.swing("hood", true)
	paint()


func part() -> String:
	return order[picked]


# ------------------------------------------------------------------ what can be done

## What can be done to the picked part, two things, with a flat tire three: [{"id", "text", "why": what is in the way or "", "level", "secs",
## "plan": what the tools at hand do for it, "odds": how likely it works out}, ...]
func acts() -> Array:
	var have := tools()
	var out := _acts(have)
	for a: Dictionary in out:
		if a.id in WAYS:
			a["plan"] = CarTools.plan(part(), car.state.rule(part()).tools, WAYS[a.id], have)
			a.secs = float(a.secs) * float(a.plan.time)
			a["odds"] = CarTools.chance(menu.level(), a.level, a.plan.odds)
		else:
			a["odds"] = CarState.chance(menu.level(), a.level)
	return out


func _acts(have: Array) -> Array:
	var p := part()
	var s: CarState = car.state
	var rule: Dictionary = car.state.rule(p)
	var carry := menu.carry
	var need := s.level_for(p)
	var out := []
	if p == "engine":
		var spare := carry.count("engine_parts")
		var why := s.in_the_way(p, true, have)
		if s.locked and s.has("hood"):
			why = "The hood opens from inside, and the car is locked."
		out.append({"id": "mend", "text": "Mend it with a spare part (you have %d)" % spare, "level": need, "secs": 4.0,
			"why": why if why != "" else "It is as good as new." if s.good(p) >= 99.5 else "You need spare engine parts." if spare == 0 else ""})
		var lv := s.salvage_level()
		out.append({"id": "salvage", "text": "Take it apart for spare parts", "level": lv, "secs": 14.0,
			"why": why if why != "" else "There is nothing left of it to use." if s.good(p) < 10.0 else "You need mechanics level %d." % lv if menu.level() < lv else ""})
		return out
	if p == "oil":
		out.append({"id": "oil", "text": "Change the oil (a quart)", "level": 0, "secs": rule.secs, "sure": true,
			"why": s.in_the_way(p, true, have) if s.in_the_way(p, true, have) != "" else "It is clean." if s.good(p) >= 95.0 else "You need a quart of motor oil." if _oil().is_empty() else ""})
		return out
	if p == "hull":
		var wet: bool = car.afloat > 0.3
		out.append({"id": "patch", "text": "Patch the hull", "level": need, "secs": rule.secs,
			"why": "It is as good as new." if s.good(p) >= 99.5 else "You need a hull patch kit." if not carry.has("hull_patch") else "Get it out of the water first, on a trailer or on shore." if wet else ""})
		out.append({"id": "tape", "text": "Patch it with duct tape", "level": 0, "secs": 4.0, "sure": true,
			"why": "Duct tape makes it no better than it is." if s.good(p) >= CarState.TAPE_BEST else "You need duct tape." if not carry.has("duct_tape") else ""})
		return out
	if s.has(p):
		out.append({"id": "off", "text": "Take it off" if p.begins_with("tire") or p.begins_with("door") or p in ["hood", "trunk"] else "Take it out", "level": need, "secs": rule.secs, "why": s.in_the_way(p, true, have)})
		var it := chosen(p)
		if not it.is_empty() and (not p in CarState.TAPED or CarState.worth(it.get("cond", 100.0), CarState.made_of(it)) > CarState.worth(s.good(p), s.made(p))):
			out.append({"id": "swap", "text": "Swap it", "new": it, "level": need, "secs": float(rule.secs) * 1.7, "why": s.in_the_way(p, true, have)})
		elif not p in CarState.TAPED:
			out.append({"id": "swap", "text": "Swap it for another", "level": need, "secs": 0.0, "why": "You have no other %s at hand." % _item_name(p)})
		else:
			out.append({"id": "tape", "text": "Patch it with duct tape", "level": 0, "secs": 4.0,
				"why": "Duct tape makes it no better than it is." if s.good(p) >= CarState.TAPE_BEST else "You need duct tape." if not carry.has("duct_tape") else ""})
		if p.begins_with("tire") and s.good(p) <= 0.0:
			out.append({"id": "plug", "text": "Plug the hole and pump it up", "level": 0, "secs": 9.0, "sure": true,
				"why": "You need a tire plug kit." if CarTools.best("tire_plugs", have) == "" else "You need a tire pump." if CarTools.best("tire_pump", have) == "" else ""})
	else:
		var it := chosen(p)
		out.append({"id": "on", "text": "Put it in" if not it.is_empty() else "Put one in", "new": it, "level": need, "secs": rule.secs,
			"why": "You have no %s that fits." % _item_name(p) if it.is_empty() else s.in_the_way(p, false, have)})
	return out


## A bottle with enough motor oil in it, or {}.
func _oil() -> Dictionary:
	for it: Dictionary in menu.carry.every():
		var in_it := Items.liquid(it)
		if in_it.k == "motor_oil" and float(in_it.oz) >= BoatState.QUART - 0.5:
			return it
	return {}


func _item_name(p: String) -> String:
	var id: String = car.state.rule(p).item
	var n := String(Items.ALL[id].n).to_lower()
	if Items.fits_a_class(id):
		n = "%s %s" % [car.state.class_called(), n]
	return n


## How much of a part is left, in words.
static func left(cond: float) -> String:
	return "missing" if cond < 0.0 else "%d%% left" % roundi(cond)


## All the parts at hand that fit there, the best first: what the player carries, what lies in the trunk or beside the car. Those that
## are the same are there once.
func at_hand(p: String) -> Array:
	var out := []
	var seen := {}
	for list: Array in _lists():
		for it: Dictionary in list:
			var same := [CarState.made_of(it), roundi(it.get("cond", 100.0))]
			if car.state.fits(it, p) and not seen.has(same):
				seen[same] = true
				out.append(it)
	out.sort_custom(func(a, b): return CarState.worth(a.get("cond", 100.0), CarState.made_of(a)) > CarState.worth(b.get("cond", 100.0), CarState.made_of(b)))
	return out


## The one of them that goes in, or {}.
func chosen(p: String) -> Dictionary:
	var all := at_hand(p)
	return {} if all.is_empty() else all[posmod(which, all.size())]


## Everything tools may be in: what the player carries, the trunk, the ground beside the car, and the bags and boxes there.
func tools() -> Array:
	return Items.all_in(_lists().reduce(func(all, l): return all + l, []))


## Uses up one of a thing that stacks, wherever it is.
func _use_up(id: String) -> bool:
	if menu.carry.use(id):
		return true
	for list: Array in [] if car.state.locked else [car.state.trunk]:
		if Items.use(list, id) or Items.all_in(list).any(func(it): return it.has("holds") and Items.use(it.holds, id)):
			return true
	for e: Array in _beside():
		var it: Dictionary = e[0].it
		if it.id == id:
			if int(it.get("n", 1)) > 1:
				it.n = int(it.n) - 1
			else:
				menu.searcher.stash.laid.take(e[0])
			return true
		if it.has("holds") and Items.use(it.holds, id):
			return true
	return false


## A tool was used, wherever it is. What breaks is gone.
func _wear(it: Dictionary) -> void:
	if it.is_empty() or menu.carry.every().any(func(o): return is_same(o, it)):
		menu.carry.wear_tool(it)
	elif Stars.use(it):
		if not _take_from_lists(it):
			for o: Dictionary in tools():        # in a tool case in the trunk or on the ground
				if o.has("holds"):
					for k in range(o.holds.size() - 1, -1, -1):
						if is_same(o.holds[k], it):
							o.holds.remove_at(k)
		menu.say("Your %s broke." % Items.low(Items.title(it)))


func _lists() -> Array:
	var lists := [menu.carry.list]
	if not car.state.locked:
		lists.append(car.state.trunk)
	lists.append(_beside().map(func(e): return e[0].it))
	return lists


## What lies on the ground around the car.
func _beside() -> Array:
	return menu.searcher.stash.laid.near(car.global_position, car.long * 0.5 + 2.5) if menu.searcher.stash != null else []


## Out of the hands, the trunk or off the ground. False if it is no longer there.
func _take_from_lists(it: Dictionary) -> bool:
	for e: Array in _beside():
		if is_same(e[0].it, it):
			menu.searcher.stash.laid.take(e[0])
			return true
	for list: Array in _lists():
		for k in list.size():
			if is_same(list[k], it):
				if int(it.get("n", 1)) > 1:
					it.n = int(it.n) - 1
				else:
					list.remove_at(k)
				menu.carry.tell()
				return true
	return false


func act(n: int) -> void:
	var list := acts()
	if n >= list.size():
		return
	var a: Dictionary = list[n]
	if a.why != "":
		menu.say(a.why)
		return
	var p := part()
	var s: CarState = car.state
	var c := car
	var level := menu.level()
	var odds: float = a.odds
	var name_: String = car.state.called(p)
	if n == 0 or a.id == "salvage":
		menu.player.exert(float(a.secs) * 0.6, float(a.secs) * 0.5, float(a.secs) * 0.3)
	var points := 8.0 + 5.0 * float(a.level)
	var new := chosen(p) if a.id in ["swap", "on"] else {}
	# (Good tools make it quicker, and less goes wrong with them: that is in a.secs and a.odds already, see CarTools.plan().)
	var used: Array = a.plan.items if a.has("plan") else [CarTools.pick("tire_pump", tools())] if a.id == "plug" else []
	menu.labor(name_, float(a.secs) * lerpf(1.0, 0.55, level / 10.0), func():
		for it: Dictionary in used:
			_wear(it)
		var good := randf() < odds
		match a.id:
			"mend":
				var spare := menu.carry.use_best("engine_parts")
				if good:
					var more := s.mend_engine(level, Stars.GOOD[maxi(spare, 0)])
					menu.say("The engine is %d%% better." % roundi(more))
					menu.learn(3.0 + a.level)
				else:
					menu.say("That spare part is ruined.")
					menu.learn(1.0)
			"salvage":
				var got := s.salvage(level) if good else maxi(s.salvage(level) / 3, 1)
				_hand(c, Items.make("engine_parts", {"n": got}))
				menu.say("%d spare engine parts." % got)
				menu.learn(menu._worth(s, "salvage", 30.0))
			"oil":
				var bottle := _oil()
				if bottle.is_empty():
					return
				Items.pour_out(bottle, BoatState.QUART)
				menu.carry.tell()
				s.parts[p] = 100.0
				s.touched = true
				menu.say("Fresh oil.")
				menu.learn(menu._worth(s, "oil", 10.0) + 2.0)
			"patch":
				var kit := menu.carry.use_best("hull_patch")
				if good:
					s.parts[p] = minf(s.good(p) + BoatState.PATCH * float(Stars.GOOD[maxi(kit, 0)]), 100.0)
					menu.say("The hull is tighter now.")
				else:
					menu.say("The patch doesn't hold.")
				s.touched = true
				menu.learn(4.0 if good else 1.0)
			"plug":
				if _use_up("tire_plugs"):
					s.plug(p, level)
					menu.say("It holds air again. %d%% left of it." % roundi(s.good(p)))
					menu.learn(menu._worth(s, "plug " + p, 8.0))
			"tape":
				var tape := menu.carry.use_best("duct_tape")
				s.parts[p] = minf(s.good(p) + CarState.TAPE * float(Stars.GOOD[maxi(tape, 0)]), CarState.TAPE_BEST)
				s.touched = true
				menu.learn(1.0)
			"off":
				if not good:
					s.parts[p] = maxf(s.good(p) - randf_range(4.0, 16.0), 1.0)
					s.touched = true
					menu.say("It won't come off. The %s got worse." % name_.to_lower())
					menu.learn(menu._worth(s, "try " + p, points * 0.15))
				else:
					if c is Car:
						c._drop_leaf(p)
					var it := s.take_out(p)
					menu.learn(menu._worth(s, "off " + p, points))
					_hand(c, it)
			"swap":
				if not good:
					s.parts[p] = maxf(s.good(p) - randf_range(4.0, 16.0), 1.0)
					s.touched = true
					menu.say("It won't come off. The %s got worse." % name_.to_lower())
					menu.learn(menu._worth(s, "try " + p, points * 0.15))
				elif _take_from_lists(new):
					if c is Car:
						c._drop_leaf(p)
					var old := s.take_out(p)
					s.put_in(p, new)
					menu.learn(menu._worth(s, "off " + p, points) + menu._worth(s, "on " + p, points))
					bullet_noise("latch", c)
					_hand(c, old)
					which = 0
			"on":
				var it := new
				if it.is_empty():
					return
				if not good:
					if it.has("cond"):
						it.cond = maxf(float(it.cond) - randi_range(4, 14), 1.0)
					menu.say("It doesn't fit yet. Try again.")
					menu.learn(menu._worth(s, "try " + p, points * 0.15))
				else:
					if not _take_from_lists(it):
						return
					s.put_in(p, it)
					which = 0
					menu.learn(menu._worth(s, "on " + p, points))
					bullet_noise("latch", c)
		if s is BoatState:
			c.refresh()
		else:
			menu.cars.changed(s.id))


func bullet_noise(which: String, c: Node3D) -> void:
	menu.bullets.noise(which, c.global_position + Vector3.UP * 0.7, -6.0)


## Into the hands if it isn't too heavy, or else on the ground beside the car.
func _hand(c: Node3D, it: Dictionary) -> void:
	if menu.carry.take(it):
		menu.say("You have the %s." % Items.title(it).to_lower())
	elif c is MotorBoat and (c.afloat > 0.1 or c.trailer != null):
		Items.add(c.state.trunk, it)         # or it would lie on the bottom of the lake
		menu.say("Too heavy to carry. It lies in the boat.")
	elif menu.searcher.stash != null:
		menu.searcher.stash.put_down(it, menu.player.global_position + menu.player.global_basis.x * 0.7)
		menu.say("Too heavy to carry. You put it on the ground.")


# ------------------------------------------------------------------ how it looks

func paint() -> void:
	if car == null or not is_instance_valid(car):
		return
	var s: CarState = car.state
	_title.text = car.title
	_sub.text = s.headline(menu.level())
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var from := clampi(picked - ROWS / 2, 0, maxi(order.size() - ROWS, 0))
	for i in range(from, mini(from + ROWS, order.size())):
		var on := i == picked
		var line := PanelContainer.new()
		line.add_theme_stylebox_override("panel", CarMenu.line_box(on, 12, 2))
		line.set_meta("i", i)
		var row := HBoxContainer.new()
		line.add_child(row)
		var name_ := CarMenu.label(row, 24, CarMenu.PICKED if on else CarMenu.PLAIN)
		name_.text = car.state.called(order[i])
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v: float = s.parts[order[i]]
		var q := s.made(order[i])
		var made := CarMenu.label(row, 24, CarMenu.PICKED if on else CarState.TINTS[q])
		made.text = Stars.SIGNS[q] if v >= 0.0 else ""
		made.custom_minimum_size.x = 84
		if v >= 0.0:
			row.add_child(_gauge(v, on))
		var how := CarMenu.label(row, 24, CarMenu.PICKED if on else CarState.color_of(v))
		how.text = "missing" if v < 0.0 else "flat" if v == 0.0 and order[i].begins_with("tire") else "%d%%" % roundi(v)
		how.custom_minimum_size.x = 76
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.add_child(line)
	var p := part()
	var rule: Dictionary = car.state.rule(p)
	var its := s.made(p)
	_what.text = rule.n
	_made.text = "Missing" if not s.has(p) else "%s %s, %s" % [Stars.SIGNS[its], Stars.NAMES[its], left(s.good(p))]
	_made.add_theme_color_override("font_color", CarState.TINTS[its] if s.has(p) else CarState.color_of(-1.0))
	_says.text = s.tells(p) if s.has(p) else ""
	var need := s.level_for(p)
	_needs.text = "Needs: %s.%s" % ["no tools" if rule.tools.is_empty() else ", ".join(rule.tools.map(CarTools.called)),
		"" if need == 0 else "   Best from level %d." % need]
	var lines := []
	var pad := EntryMenu._pad()
	var list := acts()
	_with.text = _tools_say(list)
	_with.visible = _with.text != ""
	for n in list.size():
		var a: Dictionary = list[n]
		var button: String = [["A", "Y", "X"], ["E", "F", "X"]][0 if pad else 1][n]
		lines.append("%s   %s%s" % [button, a.text, "   (%d%% chance)" % roundi(float(a.odds) * 100.0) if a.why == "" and a.id != "tape" and not a.has("sure") else ""])
		if not (a.get("new", {}) as Dictionary).is_empty():
			lines.append("      %s %s, %s" % [Stars.sign(a.new), Items.title(a.new), left(a.new.get("cond", 100.0))])
		if a.why != "":
			lines.append("      " + String(a.why))
	var some := at_hand(p).size() if rule.item != "" else 0
	if some > 1:
		lines.append("%s   Another one you have (%d of %d)" % ["L1  R1" if pad else "Q  Tab", posmod(which, some) + 1, some])
	_act.text = "\n".join(lines)
	_hint.text = "%s   Close" % ("B" if pad else "Esc")
	_top.queue_redraw()


## Which tools at hand are used for the picked part and what they do for it, and which others would help.
func _tools_say(list: Array) -> String:
	for a: Dictionary in list:
		if not a.has("plan"):
			continue
		var plan: Dictionary = a.plan
		var out := []
		if not (plan.with as Array).is_empty():
			var does := CarTools.says(plan)
			out.append("With: %s%s." % [", ".join(plan.with.map(CarTools.called)), "" if does == "" else "  (%s)" % does])
		if not (plan.wants as Array).is_empty():
			var more: Array = plan.wants
			out.append("Would help: %s%s." % [", ".join(more.slice(0, 4).map(CarTools.called)), " and more" if more.size() > 4 else ""])
		return "\n".join(out)
	return ""


## How much of a part is left, as a bar.
func _gauge(v: float, on: bool) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(104, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func():
		bar.draw_rect(Rect2(0, 0, 100, 12), Color(0, 0, 0, 0.30 if on else 0.45))
		bar.draw_rect(Rect2(0, 0, clampf(v, 0.0, 100.0), 12), CarMenu.PICKED if on else CarState.color_of(v)))
	return bar


## The car from above, its nose to the left.
func _draw_car() -> void:
	if car == null or not is_instance_valid(car):
		return
	var s: CarState = car.state
	if s is BoatState:
		_draw_motor()
		return
	var sh := CarCatalog.shape(s.kind)
	var size_ := _top.size
	var k := minf((size_.x - 40.0) / float(sh.long), (size_.y - 90.0) / float(sh.wide)) * 0.92
	var o := Vector2((size_.x - float(sh.long) * k) * 0.5, (size_.y - 30.0) * 0.5)
	var half := float(sh.wide) * 0.5
	# A piece from s0 to s1 along the car and x0 to x1 across it (left is down).
	var piece := func(name_: String, s0: float, s1: float, x0: float, x1: float) -> void:
		if not s.parts.has(name_):
			return
		var r := Rect2(o + Vector2(s0, -x1) * k, Vector2(s1 - s0, x1 - x0) * k).abs().grow(-1.5)
		var v: float = s.parts[name_]
		if v < 0.0:
			_top.draw_rect(r, Color(0.5, 0.5, 0.5, 0.35), false, 1.5)
		else:
			_top.draw_rect(r, CarState.color_of(v))
			if s.made(name_) != CarState.FACTORY:
				_top.draw_rect(r.grow(-1.0), CarState.TINTS[s.made(name_)] if s.made(name_) == CarState.PREMIUM else Color(0.42, 0.28, 0.18), false, 3.0)
		if name_ == part():
			_top.draw_rect(r.grow(4.0), Color.WHITE, false, 3.0)
	if sh.has("cab"):
		_top.draw_rect(Rect2(o + Vector2(0, -float(sh.cab_wide) * 0.5) * k, Vector2(sh.cab, sh.cab_wide) * k), Color(0.16, 0.165, 0.17))
		_top.draw_rect(Rect2(o + Vector2(sh.box.from, -half) * k, Vector2(float(sh.long) - float(sh.box.from), half * 2.0) * k), Color(0.16, 0.165, 0.17))
	else:
		_top.draw_rect(Rect2(o + Vector2(0, -half) * k, Vector2(float(sh.long), half * 2.0) * k), Color(0.16, 0.165, 0.17))
	var c0: float = sh.s_cowl
	var c1: float = sh.s_roof
	var b0: float = sh.s_back
	var b1: float = sh.s_glass
	piece.call("hood", 0.28, c0 - 0.05, -half + 0.22, half - 0.22)
	piece.call("engine", c0 * 0.36, c0 * 0.72, -0.24, 0.24)
	piece.call("battery", c0 * 0.66, c0 * 0.90, 0.36, 0.60)
	piece.call("windshield", c0, maxf(c1, c0 + 0.3) - 0.03, -half + 0.22, half - 0.22)
	piece.call("back_glass", minf(b0 + 0.03, float(sh.long) - 0.40), maxf(b1, b0 + 0.25), -half + 0.24, half - 0.24)
	if sh.has("camper"):
		var g: Rect2 = sh.camper.gate
		piece.call("trunk", g.position.x, g.end.x, half - 0.16, half)
	else:
		piece.call("trunk", maxf(b1, b0 + 0.25) + 0.05 if not sh.has("cargo") else float(sh.long) - 0.50, float(sh.long) - 0.24, -half + 0.22, half - 0.22)
	piece.call("gas_tank", b0 - 0.75, b0 - 0.15, -0.42, 0.10)
	piece.call("muffler", b0 - 0.75, b0 - 0.15, 0.20, 0.42)
	piece.call("head_l", 0.03, 0.22, -half + 0.04, -half + 0.42)
	piece.call("head_r", 0.03, 0.22, half - 0.42, half - 0.04)
	piece.call("tail_l", float(sh.long) - 0.20, float(sh.long) - 0.03, -half + 0.04, -half + 0.42)
	piece.call("tail_r", float(sh.long) - 0.20, float(sh.long) - 0.03, half - 0.42, half - 0.04)
	var d: Array = sh.s_door
	for n in d.size() - 1:
		for side: String in ["l", "r"]:
			var w := ("f" if n == 0 else "r") + side
			var sg := -1.0 if side == "l" else 1.0
			piece.call("door_" + w, d[n], float(d[n + 1]), sg * half, sg * (half - 0.13))
			piece.call("win_" + w, float(d[n]) + 0.08, float(d[n + 1]) - 0.08, sg * (half - 0.15), sg * (half - 0.24))
	for w: String in CarState.WHEELS:
		var at := float(sh.axle) + (0.0 if w[0] == "f" else float(sh.base))
		var sg := -1.0 if w[1] == "l" else 1.0
		var r: float = sh.r
		piece.call("tire_" + w, at - r, at + r, sg * (half + 0.03), sg * (half + 0.20))
		piece.call("brake_" + w, at - r, at - 0.03, sg * (half + 0.24), sg * (half + 0.36))
		piece.call("susp_" + w, at + 0.03, at + r, sg * (half + 0.24), sg * (half + 0.36))


	_legend()


## What the colors mean.
func _legend() -> void:
	var size_ := _top.size
	var font := _top.get_theme_default_font()
	var x := 8.0
	var y := size_.y - 8.0
	for e: Array in [["worn", CarState.color_of(8.0), true], ["good", CarState.color_of(95.0), true], ["quality", CarState.TINTS[2], false], ["cheap", Color(0.42, 0.28, 0.18), false]]:
		_top.draw_rect(Rect2(x, y - 15.0, 16, 16), e[1], e[2], -1.0 if e[2] else 3.0)
		_top.draw_string(font, Vector2(x + 24.0, y), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75, 0.73, 0.68))
		x += 54.0 + font.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x


## A motor from the side, and the boat above it.
func _draw_motor() -> void:
	var s: CarState = car.state
	var o := Vector2(_top.size.x * 0.5 - 40.0, 18.0)
	var dark := Color(0.16, 0.165, 0.17)
	var piece := func(name_: String, pts: Array) -> void:
		if not s.parts.has(name_):
			return
		var line := PackedVector2Array(pts.map(func(p): return o + Vector2(p[0], p[1])))
		var ring := line + PackedVector2Array([line[0]])
		var v: float = s.parts[name_]
		if v < 0.0:
			_top.draw_polyline(ring, Color(0.5, 0.5, 0.5, 0.45), 1.5)
		else:
			_top.draw_colored_polygon(line, CarState.color_of(v))
			if s.made(name_) != CarState.FACTORY:
				_top.draw_polyline(ring, CarState.TINTS[2] if s.made(name_) == CarState.PREMIUM else Color(0.42, 0.28, 0.18), 3.0)
		if name_ == part():
			_top.draw_polyline(ring, Color.WHITE, 4.0)
	# The boat, its bow to the left, and the hood of the motor.
	piece.call("hull", [[-215, 80], [-40, 80], [-40, 196], [-170, 196], [-205, 150]])
	piece.call("battery", [[-108, 128], [-64, 128], [-64, 164], [-108, 164]])
	piece.call("bilge_pump", [[-160, 164], [-124, 164], [-124, 188], [-160, 188]])
	piece.call("light", [[-196, 62], [-172, 62], [-172, 78], [-196, 78]])
	_top.draw_colored_polygon(PackedVector2Array([o + Vector2(-30, 20), o + Vector2(0, 0), o + Vector2(120, 0), o + Vector2(140, 26), o + Vector2(140, 118), o + Vector2(-22, 118)]), dark)
	piece.call("engine", [[-8, 16], [84, 16], [84, 74], [-8, 74]])
	piece.call("plugs", [[92, 16], [128, 16], [128, 44], [92, 44]])
	piece.call("filter", [[92, 50], [128, 50], [128, 74], [92, 74]])
	piece.call("oil", [[-8, 82], [128, 82], [128, 108], [-8, 108]])
	_top.draw_colored_polygon(PackedVector2Array([o + Vector2(24, 118), o + Vector2(98, 118), o + Vector2(88, 206), o + Vector2(34, 206)]), dark)
	piece.call("impeller", [[42, 176], [80, 176], [80, 202], [42, 202]])
	piece.call("lower", [[34, 210], [88, 210], [84, 236], [100, 240], [100, 262], [10, 262], [2, 250], [36, 238]])
	piece.call("prop", [[106, 216], [120, 210], [124, 246], [122, 290], [108, 284], [112, 252]])
	_legend()


# ------------------------------------------------------------------ buttons

func hear(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_LEFT_Y:
			if absf(event.axis_value) < 0.35:
				_stick.y = 0
			elif absf(event.axis_value) > 0.6 and _stick.y == 0:
				_stick.y = 1
				_go(1 if event.axis_value > 0.0 else -1)
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed:
			for line in _rows.get_children():
				if (line as Control).get_global_rect().has_point(event.position):
					if picked == int(line.get_meta("i")):
						act(0)
					else:
						picked = line.get_meta("i")
						which = 0
						paint()
					return
			if not get_global_rect().has_point(event.position):
				menu.close()
	elif event.is_action_pressed("menu_no"):
		menu.close()
	elif event.is_action_pressed("menu_other"):
		act(1)
	elif event.is_action_pressed("menu_any") and acts().size() > 2:
		act(2)                               # (X does what A does, unless there is a third thing)
	elif event.is_action_pressed("page_after"):
		_other(1)
	elif event.is_action_pressed("page_before"):
		_other(-1)
	elif event.is_action_pressed("menu_yes"):
		act(0)
	elif event.is_action_pressed("menu_down"):
		_go(1)
	elif event.is_action_pressed("menu_up"):
		_go(-1)
	elif event.is_action_pressed("menu_right"):
		_jump(1)
	elif event.is_action_pressed("menu_left"):
		_jump(-1)


func _go(by: int) -> void:
	picked = posmod(picked + by, order.size())
	which = 0
	_show_place()
	paint()


## Another one of the parts at hand.
func _other(by: int) -> void:
	which += by
	paint()


## To the next side of the car.
func _jump(by: int) -> void:
	var firsts := []
	for g: Array in car.state.groups():
		for p: String in g[1]:
			if p in order:
				firsts.append(order.find(p))
				break
	var now := 0
	for k in firsts.size():
		if picked >= firsts[k]:
			now = k
	picked = firsts[posmod(now + by, firsts.size())]
	which = 0
	_show_place()
	paint()


## Opens what one has to look into.
func _show_place() -> void:
	var p := part()
	if car is Car and not car.state.locked:
		car.swing("hood", p in ["engine", "battery", "hood"])
		car.swing("trunk", p in ["trunk"] and CarCatalog.shape(car.state.kind).form != "pickup" and not car.roomy)
