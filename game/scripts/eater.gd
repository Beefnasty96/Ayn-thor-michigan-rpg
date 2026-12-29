class_name Eater
extends CanvasLayer
## Eating, drinking and opening cans, from the lists of the inventory (LootLists): takes some seconds, shown at the bottom of the screen.
## A can needs a can opener, or a knife that may slip and cut the hand. One press of the button is one portion.
##   R3 (F)   open, eat, drink      B (Esc)   stop

const DARES := 4.0                   ## seconds in which the second press on something rotten counts

signal done(it: Dictionary, what: String)

var survivor: Survivor
var player: Player
var doing := {}                      ## {"it", "place", "lists", "what": "open", "cut", "unpack", "pill" or "eat", "tool", "left", "whole"}, or {}
var _dared := {}                     ## what they were warned of
var _dares := 0.0
var _box: PanelContainer
var _says: Label
var _bar: ProgressBar
var _bites := 0.0
var _rng := RandomNumberGenerator.new()


func setup(survivor_: Survivor) -> void:
	survivor = survivor_
	player = survivor.player
	layer = 9
	_rng.randomize()
	_box = PanelContainer.new()
	var style := CharacterScreen.box(Color(0.07, 0.075, 0.08, 0.95), 8)
	style.border_color = Color(0.86, 0.70, 0.36)
	style.set_border_width_all(2)
	style.set_content_margin_all(16)
	_box.add_theme_stylebox_override("panel", style)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_bottom = -40
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_box.add_child(col)
	_says = CharacterScreen.label(col, "", 28)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = SurvivorHud.bar(CharacterScreen.GOLD)
	_bar.custom_minimum_size = Vector2(620, 18)
	col.add_child(_bar)
	_box.visible = false
	player.health.hurt_now.connect(func(_part: String, _kind: String, _much: float): stop())


func stop() -> void:
	doing = {}
	_box.visible = false


## What a line about the picked thing says.
func about(it: Dictionary) -> String:
	return Foods.about(it, String(Foods.opener(survivor.main.carry.every()).get("id", "")))


## Begins with what comes next for this: to open it, or to eat a portion. Returns why not, or "".
## lists: what is drawn anew after it, the lists or the menu of a stove.
func use(it: Dictionary, place: ItemPlace, lists: Control) -> String:
	if not doing.is_empty():
		return ""
	if Medicine.swallows(it.id):
		var no := Medicine.why_not(it.id, player.health)
		if no == "":
			_start({"it": it, "place": place, "lists": lists, "what": "pill", "tool": "", "whole": float(BodyHealth.TAKES.pills)}, HealthPage.KIND[Medicine.SWALLOW[it.id]] + " ...")
		return no
	var why := Foods.why_not(it)
	if why != "":
		return why
	var name_ := Items.title(it).to_lower()
	var able := maxf(player.able.arms(), 0.4) * player.mood.spry()
	if Fish.cuts(it):
		var knife := Stars.best(survivor.main.carry.every(), Foods.KNIVES)
		if knife.is_empty():
			return "You need a knife to cut it into fillets."
		_start({"it": it, "place": place, "lists": lists, "what": "cut", "tool": knife.id, "with": knife, "whole": Fish.cut_secs(it) / able / Stars.good(knife) * (0.7 if knife.id == "fillet_knife" else 1.0)}, "Cutting the %s into fillets ..." % name_)
		return ""
	if Foods.pack(it):
		_start({"it": it, "place": place, "lists": lists, "what": "unpack", "tool": "", "whole": 2.0 / able}, "Opening the %s ..." % name_)
		return ""
	if Foods.shut(it):
		var tool := Foods.opener(survivor.main.carry.every())
		if tool.is_empty():
			return "You need a can opener or a knife to open it."
		_start({"it": it, "place": place, "lists": lists, "what": "open", "tool": tool.id, "with": tool, "whole": (Foods.OPENS_IN if tool.id == Foods.OPENER else Foods.STABS_IN) / able / Stars.good(tool)},
			"Opening the %s with your %s ..." % [name_, Items.title(tool).to_lower()])
		return ""
	var b := Foods.bite(it)
	if not player.food.room_for(b.lb):
		return "You are too full."
	if float(b.bad) >= 0.5 and not (is_same(_dared, it) and _dares > 0.0):
		_dared = it
		_dares = DARES
		return "It is %s and can make you sick. Press again to %s it anyway." % ["rotten" if Foods.stage(it) == 2 else "raw", Foods.verb(it).to_lower()]
	_start({"it": it, "place": place, "lists": lists, "what": "eat", "tool": "", "whole": b.secs}, "%s the %s ..." % ["Drinking" if Foods.drink(it) else "Eating", name_])
	return ""


func _start(what: Dictionary, says: String) -> void:
	doing = what
	doing["left"] = doing.whole
	_says.text = says
	_bar.value = 0.0
	_box.visible = true
	_bites = 0.0


func _process(delta: float) -> void:
	_dares = maxf(_dares - delta, 0.0)
	if doing.is_empty():
		return
	if player.health.dead or not is_instance_valid(doing.lists) or not (doing.lists as Control).is_visible_in_tree():
		stop()
		return
	doing.left -= delta
	_bar.value = 100.0 * (1.0 - float(doing.left) / float(doing.whole))
	_bites -= delta
	if _bites <= 0.0:
		_bites = 0.55 if doing.what != "eat" else 0.75
		survivor.main.bullets.noise("can" if doing.what == "open" else "rustle" if doing.what in ["unpack", "pill", "cut"] else "gulp" if Foods.drink(doing.it) else "munch", player.eyes(), -14.0)
	if doing.left <= 0.0:
		_finish()


func _finish() -> void:
	var was := doing
	stop()
	var it: Dictionary = was.it
	if was.what == "open":
		it["open"] = Foods.clock
		_changed(was.place)
		if was.tool in Foods.KNIVES and _rng.randf() < Foods.SLIPS / Stars.good(was.get("with", {})):
			slip(was.tool)
		survivor.main.carry.wear_tool(was.get("with", {}))
	elif was.what == "pill":
		player.health.treat("", Medicine.SWALLOW[it.id], Stars.by(it, Medicine.WORKS))
		Medicine.spend(it, (was.place as ItemPlace).give)
		_changed(was.place)
	elif was.what == "cut":
		var place: ItemPlace = was.place
		it = place.give(it)
		for f: Dictionary in Fish.fillets(it):
			place.add(f)
		survivor.main.carry.wear_tool(was.with)
	elif was.what == "unpack":
		var place: ItemPlace = was.place
		it = place.give(it)
		for p: Dictionary in Foods.parts(it):
			place.add(p)
	else:
		var b := Foods.bite(it)
		player.food.eat(b.kcal, b.lb)
		player.health.eat_spoiled(b.bad)
		player.mood.ate(it, b.kcal, b.bad)
		_dares = DARES if is_same(_dared, it) else 0.0           # (they know what they eat)
		if Foods.take_bite(it):
			(was.place as ItemPlace).give(it)
		else:
			_changed(was.place)
	was.lists._after()
	done.emit(it, was.what)


## The knife slips off the lid.
func slip(tool: String) -> void:
	if _rng.randf() < ClothesGuard.stops(player.body.outfit, "hand_l", false, player.care):
		survivor.hud.toast("The knife slipped, but your glove stopped it")
		return
	survivor.hud.toast("The knife slipped", SurvivorHud.BAD)
	survivor.main.bullets.noise("flesh", player.eyes(), -10.0)
	player.health.hurt("hand_l", 0.0, "cut", "a slip with the %s" % String(Items.info(tool).n).to_lower())


## Food in a cupboard or a bag is less now: whoever keeps it wants to know.
static func _changed(place: ItemPlace) -> void:
	match place.kind:
		ItemPlace.FURNITURE:
			place.stash.changed(place.c)
		ItemPlace.THING:
			place.stash.thing_changed(place.house, place.thing)


## While they eat no other button does anything.
func _input(event: InputEvent) -> void:
	if doing.is_empty():
		return
	if event.is_action_pressed("menu_no") or event.is_action_pressed("interact") or event.is_action_pressed("character") or event.is_action_pressed("things"):
		stop()
	if not (event is InputEventMouseMotion):
		get_viewport().set_input_as_handled()
