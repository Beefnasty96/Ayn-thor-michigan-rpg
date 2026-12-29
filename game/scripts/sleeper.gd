class_name Sleeper
extends CanvasLayer
## Sleeping in a bed, on a couch or on a mattress in the back of a truck. The world outside keeps its own time (one second is one
## second); it is only the body that gets hours of rest in half a minute: wounds heal, germs grow, breath and muscles come back, by
## the same rules as awake (BodyHealth.pass_time). How long somebody can sleep goes by how long they have been up.
## In a sleeping bag on the ground nobody sleeps as long as in a bed (Gear.comfort): a pad or a cot under it, a bag or blanket on that, all that
## lies close by or is carried counts. In a tent zombies don't notice them so soon.
## A sleeping pill lets them sleep though they aren't tired, and however hard the floor is; but then zombies get much closer before they wake.
##   B on a bed   lie down       any button   get up

signal woke(hours: float)

const PACE := 960.0                  ## seconds of rest in a second: eight hours in half a minute
const LONGEST := 8.0                 ## hours
const LEAST := 0.5                   ## who could sleep less than this isn't tired
const EARNS := 4.0                   ## hours of sleep for each hour awake
const RESTED := 2.0                  ## hours a new survivor has been up
const STEP := 5.0                    ## seconds the body moves on at a time
const DANGER := 12.0                 ## no sleep with zombies this close, meters
const SHUT := 3.0                    ## ... but behind the shut door of a truck only when they are right at it
const PILL := 7.0                    ## hours that a sleeping pill gives ...
const DEAF := 4.0                    ## ... and how close zombies get then before they wake, meters
const NEAR := 2.2                    ## meters: gear this close is slept in
const FALLS := 1.2                   ## seconds until it is dark

var survivor: Survivor
var player: Player
var on := false
var awake := RESTED * 3600.0         ## seconds since they last slept
var comfort := 1.0                   ## of what they lie on: so much of a night they get out of it
var _hidden := false                 ## in a tent
var _tent := {}                      ## which one, as it is packed
var _gear := []                      ## what they lie in and on, and the tent: that wears out
var _pill := false                   ## they took a sleeping pill
var slept := 0.0                     ## seconds, this time
var most := 0.0
var _at := 0.0
var _shade: ColorRect
var _text: Label
var _hint: Label
var _was_ill := 0.0
var _was_well := 100.0
var _was_fed := 0
var _hurt := false
var _stands := Vector3.ZERO


func setup(survivor_: Survivor) -> void:
	survivor = survivor_
	player = survivor.player
	layer = 8
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.0, 0.0, 0.02, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.add_theme_constant_override("separation", 18)
	add_child(col)
	_text = _line(col, 52, Color(0.90, 0.90, 0.95))
	_hint = _line(col, 28, Color(0.62, 0.62, 0.70))
	visible = false
	player.health.hurt_now.connect(func(_part: String, _kind: String, _much: float): _hurt = true)


static func _line(to: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	return l


func is_open() -> bool:
	return on


## Hours they could sleep now.
func hours() -> float:
	return maxf(clampf(awake / 3600.0 * EARNS, 0.0, LONGEST), PILL if player.health.drowsy > 0.0 else 0.0)


## Why they can't sleep now, or "".
func why_not() -> String:
	if hours() < LEAST:
		return "You aren't tired. You could sleep again in %s." % Survivor.say_time(maxf((LEAST / EARNS) * 3600.0 - awake, 60.0))
	if _zombie_near():
		return "Not with zombies this close."
	if player.health.bleeding() > BodyHealth.SEEPS:
		return "You are bleeding. Bandage that first."
	return ""


func _zombie_near() -> bool:
	var truck := Car.shut_in(player)
	var close := Gear.HIDDEN * Stars.by(_tent, Gear.HIDES) / Stars.fit(_tent if not _tent.is_empty() else {"id": "solo_tent"}) if _hidden else DANGER
	if on and _pill:
		close = DEAF
	return get_tree().get_nodes_in_group("zombies").any(func(z): return (z.global_position.distance_to(player.global_position) < close if truck == null else truck.beside(z.global_position) < SHUT) and not z.get("dead"))


## bed: the design of what they lie on. it: the piece itself, with how good it is.
func lie_down(bed := {}, it := {}) -> void:
	comfort = 1.0
	_hidden = false
	_tent = {}
	_gear = []
	if bed.has("k"):
		var near := _gear_near()
		var made := {"bed": it}
		if it.has("made") and Gear.packs_into(bed) != "":
			near.append(it)
		var ids := []
		for one: Dictionary in near:
			var as_: Dictionary = Gear.as_packed(one) if one.has("made") else one
			ids.append(as_.id)
			if Gear.SLEEP.has(as_.id) and (not made.has(as_.id) or Stars.good(as_) > Stars.good(made[as_.id])):
				made[as_.id] = as_
		comfort = Gear.comfort(bed, ids, made)
		_hidden = Gear.tent(bed) or _in_tent()
		for id: String in made:
			if id != "bed":
				_gear.append_array(near.filter(func(o): return is_same(o, made[id]) or (o.has("made") and Gear.as_packed(o) == made[id])).slice(0, 1))
		if Gear.tent(bed) and it.has("made"):
			_tent = it
		if not _tent.is_empty():
			if not _gear.any(func(o): return is_same(o, _tent)):
				_gear.append(_tent)
			_tent = Gear.as_packed(_tent)
	var no := why_not()
	if no != "":
		player.said.emit(no)
		return
	on = true
	visible = true
	slept = 0.0
	_pill = player.health.drowsy > 0.0
	most = minf(hours(), maxf(LONGEST * comfort, PILL if _pill else 1.0)) * 3600.0
	_at = 0.0
	_was_ill = player.health.ill
	_was_well = player.health.health()
	_was_fed = player.food.step()
	_hurt = false
	player.velocity = Vector3.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_stands = player.global_position
	_hint.text = "Any button   Get up"


## What there is to sleep in and on: carried, or lying within reach. What is set up has "made".
func _gear_near() -> Array:
	var carry: Carry = survivor.main.carry
	var out := carry.every()
	var laid: Laid = survivor.main.streamer.laid
	for e: Array in laid.pieces_near(player.global_position, NEAR):
		out.append(e[0].it)
	for e: Array in laid.near(player.global_position, NEAR):
		out.append(e[0].it)
	return out


## Is there a tent around them?
func _in_tent() -> bool:
	var laid: Laid = survivor.main.streamer.laid
	for e: Array in laid.pieces_near(player.global_position, 0.3):
		if Gear.tent(FurnitureCatalog.design(e[0].it.made.d)):
			_tent = e[0].it
			return true
	return false


## A night in it wears out what they lay in. nights: of eight hours.
func _wear(nights: float) -> void:
	for it: Dictionary in _gear:
		if not it.has("made"):
			Stars.use(it, nights)
			continue
		var as_ := Gear.as_packed(it)
		Stars.use(as_, nights)
		if as_.has("cond"):
			it["cond"] = as_.cond
	_gear = []


func wake(why := "") -> void:
	if not on:
		return
	on = false
	visible = false
	awake = maxf(awake - slept / EARNS, 0.0)
	_wear(slept / 28800.0)
	player.health.drowsy = 0.0
	player.stamina._wait = 0.0
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.said.emit((why + " " if why != "" else "") + "You slept %s." % Survivor.say_time(slept))
	woke.emit(slept / 3600.0)


func _process(delta: float) -> void:
	if not on:
		if player != null and not player.health.dead:
			awake += delta
		return
	if player.health.dead:
		on = false
		visible = false
		return
	_at += delta
	_shade.color.a = clampf(_at / FALLS, 0.0, 1.0) * 0.97
	_text.text = "Sleeping   %s" % Survivor.say_time(slept)
	if _hurt or _zombie_near():
		wake("Something is here!")
		return
	if _at < FALLS:
		return
	var left := minf(delta * PACE, most - slept)
	slept += left
	while left > 0.001 and not player.health.dead:
		var some := minf(left, STEP)
		player.health.pass_time(some)
		survivor.feed(some, Nourishment.SLEEP)
		player.mood.sleep(some)
		survivor.lived += some
		left -= some
	if player.health.dead:
		return
	player.stamina.left = minf(player.stamina.left + delta * 14.0, 100.0)
	if player.stamina.left > 40.0:
		player.stamina.winded = false
	# Nobody sleeps through dying: they wake up while something can still be done.
	var well := player.health.health()
	if well < 45.0 and well < _was_well - 8.0:
		wake("You wake up feeling terrible.")
	elif player.food.step() == 4 and _was_fed < 4:
		wake("You wake up starving.")
	elif player.health.ill > 0.85 and _was_ill <= 0.85:
		wake("You wake up burning with fever.")
	elif slept >= most - 1.0:
		wake("You are rested." if comfort > 0.85 else "Your back hurts." if comfort < 0.5 else "That will do.")


func _input(event: InputEvent) -> void:
	if not on:
		return
	var pressed: bool = (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed() and not event.is_echo()
	if pressed and _at > 0.4:
		wake()
	get_viewport().set_input_as_handled()
