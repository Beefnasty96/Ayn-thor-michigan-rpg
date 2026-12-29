class_name Mender
extends CanvasLayer
## The work on clothes, which takes a while, shown at the bottom of the screen: washing them, sewing them, and cutting things up for cloth.
## CarePage asks here what can be done with a piece and what is missing for it; the rules are in Sewing and ClothesCare.
##   B (Esc)   stop

const NEAR_WATER := 2.0              ## meters to a lake or a river to wash in it
const REACH := 1.9                   ## and to a washing machine
const WASHERS := ["washer_top", "washer_front", "washer_stack", "hp_washer"]
const DRYERS := ["dryer", "washer_stack"]
const WASHER_WATTS := 500.0
const DRYER_WATTS := 1800.0
const MACHINE_OZ := 256.0            ## water the machine takes: nothing comes out of the pipes any more
const OZ_LB := 64.0                  ## by hand, for a pound of clothes ...
const OZ_LEAST := 24.0
const OZ_MOST := 192.0
const SOAPS := {"detergent": 1.0, "dish_soap": 0.7, "shampoo": 1.0}      ## fluid ounces for a pound
const BAR := 6.0                     ## percent of a bar of soap for a pound
const SOUNDS := {"wash": ["paddle", 1.1], "machine": ["paddle", 1.6], "dry": ["rustle", 1.2], "sew": ["gauze", 1.3], "cut": ["rustle", 0.6], "tape": ["gauze", 1.0]}

signal done(what: String)

var survivor: Survivor
var player: Player
var doing := {}                      ## {"what", "left", "whole", "from": the page or lists it was begun in, "then": what it does}, or {}
var _box: PanelContainer
var _says: Label
var _bar: ProgressBar
var _next := 0.0


func setup(survivor_: Survivor) -> void:
	survivor = survivor_
	player = survivor.player
	layer = 9
	_box = PanelContainer.new()
	var style := CharacterScreen.box(Color(0.07, 0.075, 0.08, 0.95), 8)
	style.border_color = CharacterScreen.GOLD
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


func begin(what: String, says: String, seconds: float, from: Control, then: Callable) -> void:
	if not doing.is_empty():
		return
	seconds /= clampf(player.able.arms(), 0.4, 1.0)
	doing = {"what": what, "left": seconds, "whole": seconds, "from": from, "then": then}
	_says.text = says + " ..."
	_bar.value = 0.0
	_box.visible = true
	_next = 0.0


func _process(delta: float) -> void:
	if doing.is_empty():
		return
	if player.health.dead or not is_instance_valid(doing.from) or not (doing.from as Control).is_visible_in_tree():
		stop()
		return
	doing.left -= delta
	_bar.value = 100.0 * (1.0 - float(doing.left) / float(doing.whole))
	_next -= delta
	if _next <= 0.0:
		_next = SOUNDS[doing.what][1]
		survivor.main.bullets.noise(SOUNDS[doing.what][0], player.eyes(), -13.0)
	if doing.left <= 0.0:
		var was := doing
		stop()
		(was.then as Callable).call()
		survivor.main.carry.tell()
		done.emit(was.what)


## While they work no other button does anything.
func _input(event: InputEvent) -> void:
	if doing.is_empty():
		return
	if event.is_action_pressed("menu_no") or event.is_action_pressed("interact") or event.is_action_pressed("character") or event.is_action_pressed("things"):
		stop()
	if not (event is InputEventMouseMotion):
		get_viewport().set_input_as_handled()


func level() -> int:
	return player.skills.level("sewing")


func _have() -> Array:
	return survivor.main.carry.every()


func _learn(what: String, times := 1) -> void:
	player.skills.gain("sewing", float(Sewing.TEACHES[what]) * times)


# ------------------------------------------------------------------ washing

## Is there a lake or a river at their feet?
func water_here() -> bool:
	var world: WorldStreamer = survivor.main.streamer
	var at := world.to_world(player.global_position)
	for k in 9:
		var p := at if k == 0 else at + Vector2.from_angle(TAU * k / 8.0) * NEAR_WATER
		var w := world.water_at(p)
		if not w.is_empty() and absf(float(w[0]) - player.global_position.y) < 1.3:
			return true
	return false


## Where a machine of these designs is within reach, or Vector3.INF.
func machine(designs: Array) -> Vector3:
	for e: Array in survivor.main.streamer.containers_near(player.global_position + Vector3.UP * 0.9, REACH):
		if e[0].get("design", "") in designs:
			return (e[1] as Transform3D).origin
	return Vector3.INF


## Fluid ounces of water they carry.
func water() -> float:
	return _have().reduce(func(sum, it): return sum + (float(Items.liquid(it).oz) if Items.liquid(it).k == "water" else 0.0), 0.0)


func _pour(oz: float) -> void:
	var from := _have().filter(func(it): return Items.liquid(it).k == "water")
	from.sort_custom(func(a, b): return Items.liquid(a).oz < Items.liquid(b).oz)
	for it: Dictionary in from:
		if oz <= 0.0:
			return
		oz -= Items.pour_out(it, oz)


## Soap they carry that is enough for so many pounds of clothes, or {}.
func soap(lb: float) -> Dictionary:
	for it: Dictionary in _have():
		if it.id == "soap_bar" and Sewing.left(it) >= minf(BAR * lb, 30.0):
			return it
		if SOAPS.has(it.id) and Items.liquid(it).k == it.id and float(Items.liquid(it).oz) >= SOAPS[it.id] * lb:
			return it
	return {}


func _lather(it: Dictionary, lb: float) -> void:
	if it.is_empty():
		return
	if it.id != "soap_bar":
		Items.pour_out(it, SOAPS[it.id] * lb)
		return
	it["cond"] = Sewing.left(it) - minf(BAR * lb, 30.0)
	if float(it.cond) < 0.5:
		survivor.main.carry.take_out(it)


static func _pounds(ids: Array) -> float:
	return ids.reduce(func(sum, id): return sum + float(Wardrobe.items[id].lb), 0.0)


static func _oz(lb: float) -> float:
	return clampf(OZ_LB * lb, OZ_LEAST, OZ_MOST)


## The ways to wash and dry a piece here: [{"text", "note", "why": why not or "", "do": Callable(from)}, ...]
func washes(id: String) -> Array:
	var out := []
	var all := ClothesCare.worn(player.body.outfit)
	var lake := water_here()
	var hand := func(ids: Array, text: String, in_lake: bool) -> Dictionary:
		var lb := _pounds(ids)
		var with := soap(lb)
		var oz := 0.0 if in_lake else _oz(lb)
		var secs := (6.0 + 5.0 * lb) * (0.6 if ids.size() > 1 else 1.0)
		var why := ""
		if water() < oz - 0.5:
			why = "needs %s of water" % _say_oz(oz)
		elif not ids.any(func(i): return player.care.needs_wash(i, not with.is_empty())):
			why = "clean" if not ids.any(func(i): return player.care.needs_wash(i)) else "the rest needs soap"
		return {"text": text + (" with soap" if not with.is_empty() else ", no soap"), "note": "%s%d s" % ["%s, " % _say_oz(oz) if oz > 0.0 else "", ceili(secs)], "why": why, "do": func(from: Control):
			begin("wash", "Washing the clothes" if ids.size() > 1 else "Washing the %s" % Items.low(Wardrobe.items[id].name), secs, from, func():
				_pour(oz)
				_lather(with, lb)
				for i: String in ids:
					player.care.wash(i, not with.is_empty()))}
	if lake:
		out.append(hand.call([id], "Wash it in the water here", true))
		if all.size() > 1:
			out.append(hand.call(all, "Wash all you wear here", true))
	else:
		out.append(hand.call([id], "Wash it by hand", false))
	var washer := machine(WASHERS)
	if washer != Vector3.INF:
		var with := soap(_pounds(all) * 0.5)
		var why := _power(washer, WASHER_WATTS)
		if why == "" and water() < MACHINE_OZ - 0.5:
			why = "needs %s of water" % _say_oz(MACHINE_OZ)
		out.append({"text": "Wash all you wear in the machine%s" % (" with soap" if not with.is_empty() else ", no soap"), "note": "%s, 30 s" % _say_oz(MACHINE_OZ), "why": why, "do": func(from: Control):
			begin("machine", "The washing machine is running", 30.0, from, func():
				_pour(MACHINE_OZ)
				_lather(with, _pounds(all) * 0.5)
				for i: String in all:
					player.care.wash(i, not with.is_empty(), 0.4))})
	var dryer := machine(DRYERS)
	if dryer != Vector3.INF:
		var why := _power(dryer, DRYER_WATTS)
		if why == "" and not all.any(func(i): return float(player.care.peek(i).wet) > 0.05):
			why = "dry"
		out.append({"text": "Dry all you wear in the dryer", "note": "20 s", "why": why, "do": func(from: Control):
			begin("dry", "The dryer is running", 20.0, from, func():
				for i: String in all:
					player.care.dry(i))})
	return out


static func _say_oz(oz: float) -> String:
	return "%d oz" % roundi(oz) if oz < Items.OZ - 1.0 else "%s gal" % String.num(oz / Items.OZ, 1).trim_suffix(".0")


func _power(at: Vector3, watts: float) -> String:
	var spare: float = survivor.main.searcher.stash.hearths.spare(at)
	return "no power, needs a generator" if spare < 0.0 else "too much for the generator" if spare < watts else ""


# ------------------------------------------------------------------ sewing

## What can be done about one part of a piece: the same as washes().
func mends(id: String, part: String) -> Array:
	var care := player.care
	var s := care.peek(id)
	var out := []
	var made: String = Wardrobe.items[id].made
	var n := int(s.holes.get(part, 0))
	var name_ := Items.low(Wardrobe.items[id].name)
	if not Sewing.can_sew(made):
		if n > 0:
			out.append({"text": "Close it with duct tape", "note": "%d s" % ceili(Sewing.TAPES_IN), "why": "" if survivor.main.carry.count(Sewing.TAPE) > 0 else "needs duct tape", "do": func(from: Control):
				begin("tape", "Taping the %s" % name_, Sewing.TAPES_IN, from, func():
					var q: int = survivor.main.carry.use_best(Sewing.TAPE)
					if q >= 0:
						care.tape(id, part, q))})
		return out
	var lv := level()
	if n > 0:
		var secs := Sewing.SHUTS_IN * (0.6 + 0.4 * n) / Sewing.pace(lv)
		out.append({"text": "Sew the hole shut" if n == 1 else "Sew the holes shut", "note": "%d s" % ceili(secs), "why": _no_thread(Sewing.SHUT_THREAD * n), "do": func(from: Control):
			begin("sew", "Mending the %s" % name_, secs, from, func():
				if _spend(Sewing.SHUT_THREAD * n):
					care.shut(id, part, level(), Sewing.seams(_with))
					_learn("shut", n))})
	for inside: bool in [false, true]:
		var on: Dictionary = s.lining if inside else s.patch
		if on.has(part):
			var cloth: String = on[part][0]
			out.append({"text": "Take off the %s %s" % [Sewing.CLOTH[cloth].n, "lining" if inside else "patch"], "note": "%d s, %s" % [ceili(Sewing.OFF_IN), Sewing.worth(cloth, on[part][1])], "why": "", "do": func(from: Control):
				begin("sew", "Taking the stitches out", Sewing.OFF_IN / Sewing.pace(lv), from, func():
					var q: int = int(on[part][2]) if (on[part] as Array).size() > 2 else Stars.MID
					_give(care.take_off(id, part, inside), q)
					_learn("off"))})
			continue
		for cloth: String in Sewing.CLOTH:
			var secs := Sewing.PATCHES_IN / Sewing.pace(lv)
			var why := "you have none" if survivor.main.carry.count(cloth) == 0 else _no_thread(Sewing.PATCH_THREAD)
			out.append({"text": ("Line it with %s" if inside else "Patch it with %s" if n > 0 else "Sew %s over it") % Sewing.CLOTH[cloth].n, "note": Sewing.worth(cloth, Sewing.quality(lv)), "why": why, "do": func(from: Control):
				begin("sew", "Sewing %s %s the %s" % [Sewing.CLOTH[cloth].n, "into" if inside else "on", name_], secs, from, func():
					var q: int = survivor.main.carry.use_best(cloth) if survivor.main.carry.count(cloth) > 0 and _spend(Sewing.PATCH_THREAD) else -1
					if q >= 0:
						care.sew_on(id, part, cloth, level(), inside, Sewing.seams(_with + [{"id": cloth, "q": q}]), q)
						_learn("line" if inside else "patch"))})
	return out


## Why nothing can be sewn, or "".
func _no_thread(much: float) -> String:
	if survivor.main.carry.count(Sewing.NEEDLE) == 0:
		return "needs a needle"
	return "needs thread" if Sewing.spool(_have(), Sewing.thread(much, level())).is_empty() else ""


func _spend(much: float) -> bool:
	var of := Sewing.spool(_have(), Sewing.thread(much, level()))
	if of.is_empty() or survivor.main.carry.count(Sewing.NEEDLE) == 0:
		return false
	_with = [of.duplicate(), survivor.main.carry.best([Sewing.NEEDLE])]
	_unwind(of, Sewing.thread(much, level()))
	survivor.main.carry.wear_tool(_with[1])
	return true


var _with := []                      ## the thread and the needle they sewed with last


func _unwind(spool: Dictionary, much: float) -> void:
	spool["cond"] = Sewing.left(spool) - much * Stars.by(spool, Sewing.TAKES_THREAD)
	if float(spool.cond) < 0.5:
		survivor.main.carry.take_out(spool)


## What a wound was stitched with, see Sewing.for_wound().
func use_up(with: Array, much: float) -> void:
	if with[0].id == Sewing.SUTURES:
		survivor.main.carry.take_out(with[0])
	else:
		_unwind(with[1], Sewing.thread(much, level()))
		survivor.main.carry.wear_tool(with[0])
	survivor.main.carry.tell()


# ------------------------------------------------------------------ cutting things up

## Begins to cut one of the things in the lists up into cloth. Returns why not, or "".
func cut(it: Dictionary, place: ItemPlace, lists: Control) -> String:
	if not doing.is_empty():
		return ""
	var with := Sewing.blade(_have())
	if with.is_empty():
		return "You need scissors or a knife to cut it up."
	var p := Sewing.pieces(it)
	begin("cut", "Cutting up the %s with your %s" % [Items.title(it).to_lower(), Items.title(with).to_lower()], Sewing.CUTS_IN * int(p[1]) * (1.0 if with.id == Sewing.SCISSORS else 1.6) / Stars.good(with), lists, func():
		if not place.items().any(func(o): return is_same(o, it)) or place.give(it).is_empty():
			return
		for _k in int(p[1]):
			_give(p[0], Stars.of(it))
		survivor.main.carry.wear_tool(with)
		_learn("cut", p[1])
		lists._after())
	return ""


## Cloth into the hands, or at the feet if it is too much.
func _give(cloth: String, q := Stars.MID) -> void:
	var it := Items.make(cloth, {"q": q})
	if not survivor.main.carry.take(it):
		survivor.main.searcher.stash.put_down(it, player.global_position)
