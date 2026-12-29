class_name FishingHud
extends CanvasLayer
## What one sees of fishing beside the rod itself: how far the cast goes, how much the line has to hold, what to press, and the card of the
## fish that was caught.

const CALM := Color(0.45, 0.80, 0.45)
const TIGHT := Color(0.95, 0.78, 0.25)
const BREAKS := Color(0.95, 0.28, 0.20)
const NEW := Color(0.55, 0.85, 0.50)

var rod: PlayerRod
var _box: PanelContainer
var _says: Label
var _bar: ProgressBar
var _fill: StyleBoxFlat
var _far: Label
var _card: PanelContainer
var _title: Label
var _stars: Label
var _size: Label
var _more: Label
var _keys: Label
var _shown := {}


func setup(rod_: PlayerRod) -> void:
	rod = rod_
	layer = 3
	_box = _panel(Color(0.07, 0.075, 0.08, 0.80), 14)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_bottom = -110
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_box.add_child(col)
	_says = CharacterScreen.label(col, "", 28)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = SurvivorHud.bar(CALM)
	_fill = (_bar.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	_bar.add_theme_stylebox_override("fill", _fill)
	_bar.custom_minimum_size = Vector2(520, 20)
	col.add_child(_bar)
	_far = CharacterScreen.label(col, "", 22, CharacterScreen.DIM)
	_far.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card = _panel(Color(0.07, 0.075, 0.08, 0.92), 20)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.offset_right = -60
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side.custom_minimum_size.x = 440
	_card.add_child(side)
	_stars = CharacterScreen.label(side, "", 40, CharacterScreen.GOLD)
	_title = CharacterScreen.label(side, "", 38)
	_size = CharacterScreen.label(side, "", 32)
	_more = CharacterScreen.label(side, "", 24, CharacterScreen.DIM)
	_more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_more.custom_minimum_size.x = 440
	_keys = CharacterScreen.label(side, "", 24, CharacterScreen.GOLD)
	rod.caught.connect(_on_caught)


func _panel(c: Color, margin: int) -> PanelContainer:
	var p := PanelContainer.new()
	var style := CharacterScreen.box(c, 8)
	style.border_color = Color(0.86, 0.70, 0.36)
	style.set_border_width_all(2)
	style.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	add_child(p)
	return p


## The card. new: nobody of that kind before; best: none was heavier.
func _on_caught(it: Dictionary, new: bool, best: bool) -> void:
	var sp: String = it.sp
	var q := int(it.q)
	_stars.text = "%s  %s" % [Stars.SIGNS[q], Fish.CALLED[q]]
	_stars.add_theme_color_override("font_color", Stars.TINTS[q])
	_title.text = Fish.name_of(sp)
	_size.text = "%s in     %s" % [String.num(float(it["in"]), 1).trim_suffix(".0"), Fish.weigh(it.lb)]
	var lines := []
	if Fish.legend(sp):
		lines.append(Fish.row(sp)[13])
	elif Fish.record(sp) > 0.0:
		lines.append("NEW MICHIGAN RECORD! It was %s." % Fish.weigh(Fish.record(sp)) if float(it.lb) > Fish.record(sp) else "Michigan record: %s" % Fish.weigh(Fish.record(sp)))
	if new:
		lines.append("Your first one. You have caught %d of %d kinds." % [rod.kinds(), FishList.ALL.size()] if not Fish.legend(sp) else "Nobody will believe you.")
	elif best:
		lines.append("Your biggest yet, of %d." % int(rod.log[sp].n))
	else:
		lines.append("Your biggest: %s, of %d." % [Fish.weigh(rod.log[sp].lb), int(rod.log[sp].n)])
	_more.text = "\n".join(lines)


func _process(_delta: float) -> void:
	if rod == null:
		return
	var on := rod.out and rod.usable() and rod.player.process_mode != Node.PROCESS_MODE_DISABLED
	var s := rod.state
	_card.visible = on and s == PlayerRod.SHOW
	_box.visible = on and s in [PlayerRod.CHARGE, PlayerRod.WAIT, PlayerRod.BITE, PlayerRod.FIGHT]
	if _card.visible:
		_keys.text = "%s   Keep it          %s   Let it go" % [PlayerRod._key("RT", "Left click"), PlayerRod._key("B", "R")]
	if not _box.visible:
		return
	_bar.visible = s in [PlayerRod.CHARGE, PlayerRod.FIGHT]
	_far.visible = s != PlayerRod.CHARGE
	var feet := PlayerRod._flat(rod.end - rod._tip()).length() / Fish.FOOT
	_says.add_theme_color_override("font_color", BREAKS if s == PlayerRod.BITE else CharacterScreen.PLAIN)
	match s:
		PlayerRod.CHARGE:
			_says.text = "Let go to cast"
			_bar.value = rod.power * 100.0
			_fill.bg_color = CharacterScreen.GOLD
		PlayerRod.WAIT:
			var lure := Tackle.is_lure(rod.bait.get("id", ""))
			_says.text = ("Hold %s to reel" if not rod.bait.get("id", "") in ["jig", "rubber_worm"] else "Pull with %s, wait, pull again") % PlayerRod._key("RT", "left click") if lure else "Wait for a bite ..."
			_far.text = "%s   ·   %d ft out, water %d ft deep   ·   %s   Bring it in" % [rod.bait_says(), roundi(feet), roundi(rod._at.get("ft", 0.0)), PlayerRod._key("LT", "Right click")]
		PlayerRod.BITE:
			_says.text = "A BITE!   %s" % PlayerRod._key("RT", "Left click")
			_far.text = "Set the hook"
		PlayerRod.FIGHT:
			_says.text = "It runs! Let it, or give line" if rod.running and rod.tension > 0.75 else "It runs" if rod.running else "Reel!" if rod.tension < 0.8 else "Careful ..."
			_bar.value = clampf(rod.tension, 0.0, 1.0) * 100.0
			_fill.bg_color = CALM.lerp(TIGHT, clampf(rod.tension / 0.65, 0.0, 1.0)) if rod.tension < 0.65 else TIGHT.lerp(BREAKS, clampf((rod.tension - 0.65) / 0.3, 0.0, 1.0))
			_far.text = "%d ft   ·   %s   Reel   ·   %s   Give line   ·   %s" % [roundi(feet), PlayerRod._key("RT", "Left click"), PlayerRod._key("LT", "Right click"), "fresh" if rod.tired < 0.3 else "getting tired" if rod.tired < 0.75 else "worn out"]
