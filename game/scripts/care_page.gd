class_name CarePage
extends PanelContainer
## One piece of clothing, opened with A on the Clothes page (ClothesMenu): how dirty and torn it is, the ways to wash it here, and every part
## of the body it is over with its holes, patches and linings. A on a part shows what can be sewn there. What it takes is asked of Mender.
##   D-pad or left stick   up and down      A (E)   do it      B (Esc)   back

const LINES := 13
const PLAIN := CharacterScreen.PLAIN
const DIM := CharacterScreen.DIM
const BAD := CharacterScreen.BAD

var survivor: Survivor
var id := ""                         ## the piece
var part := ""                       ## whose choices are shown, or ""
var picked := 0
var _was := 0                        ## the line that was picked before going into a part
var _rows := []                      ## [{"text", "note", "color", "on": Callable or null}, ...]
var _title: Label
var _state: Label
var _head: Label
var _list: VBoxContainer
var _have: Label
var _hint: Label


func setup(survivor_: Survivor) -> void:
	survivor = survivor_
	survivor.mender.done.connect(func(_what: String):
		if visible:
			paint())
	_build()


func open(which: String) -> void:
	id = which
	part = ""
	picked = 0
	visible = true
	paint()


func close() -> void:
	visible = false
	survivor.mender.stop()


## B: true if there was something to go back from.
func back() -> bool:
	if part == "":
		return false
	part = ""
	picked = _was
	paint()
	return true


func step(by: int) -> void:
	picked = posmod(picked + by, maxi(_rows.size(), 1))
	paint()


func choose() -> void:
	if picked < _rows.size():
		(_rows[picked].on as Callable).call()
	paint()


func tap(at: Vector2) -> void:
	for line: Control in _list.get_children():
		if line.visible and line.get_global_rect().has_point(at):
			picked = line.get_meta("n")
			choose()
			return


func _look_into(p: String) -> void:
	_was = picked
	part = p
	picked = 0


# ------------------------------------------------------------------ how it looks

func paint() -> void:
	var care := survivor.player.care
	var i: Dictionary = Wardrobe.items[id]
	var says := care.say(id)
	_title.text = "%s  %s" % [Stars.SIGNS[ClothesCare.q(id)], i.name]
	_state.text = "%s, %s.%s" % [Wardrobe.catalog().materials[i.made], says if says != "" else "clean and whole", "" if Sewing.can_sew(i.made) else "  No needle goes through that."]
	_rows = []
	if part == "":
		_head.text = "Washing, and what it covers"
		for w: Dictionary in survivor.mender.washes(id):
			_choice(w)
		for p: String in ClothesCare.parts_of(id):
			var torn: bool = care.peek(id).holes.has(p)
			_rows.append({"text": BodyHealth.PARTS[p].name, "note": "%s   bites %d %%, scratches %d %%, R %.1f" % [care.say_part(id, p), roundi(100.0 * (1.0 - care.through(id, p, true))), roundi(100.0 * (1.0 - care.through(id, p, false))), care.warmth(id, p)],
				"color": BAD if torn else PLAIN, "on": _look_into.bind(p)})
	else:
		_head.text = "%s: %s" % [BodyHealth.PARTS[part].name, care.say_part(id, part) if care.say_part(id, part) != "" else "whole"]
		for m: Dictionary in survivor.mender.mends(id, part):
			_choice(m)
		if _rows.is_empty():
			_rows.append({"text": "Nothing can be sewn on this.", "note": "", "color": DIM, "on": back})
	picked = clampi(picked, 0, _rows.size() - 1)
	var top := clampi(picked - LINES / 2, 0, maxi(_rows.size() - LINES, 0))
	for k in LINES:
		var line := _list.get_child(k) as PanelContainer
		line.visible = top + k < _rows.size()
		if not line.visible:
			continue
		var r: Dictionary = _rows[top + k]
		var on := top + k == picked
		line.set_meta("n", top + k)
		(line.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = CharacterScreen.GOLD if on else Color(1, 1, 1, 0.05)
		var l := line.get_child(0).get_children()
		(l[0] as Label).text = r.text
		(l[1] as Label).text = r.note
		(l[0] as Label).add_theme_color_override("font_color", CharacterScreen.PICKED if on else r.color)
		(l[1] as Label).add_theme_color_override("font_color", CharacterScreen.PICKED if on else DIM)
	_have.text = _supplies()
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = "%s   Choose      %s   Back" % (["A", "B"] if pad else ["E", "Esc"])


func _choice(c: Dictionary) -> void:
	_rows.append({"text": c.text, "note": c.why if c.why != "" else c.note, "color": DIM if c.why != "" else PLAIN, "on": func():
		if c.why == "":
			(c.do as Callable).call(self)})


## "You have a needle, thread 80 %, 3 cotton, 1 leather, 64 oz of water, soap"
func _supplies() -> String:
	var carry: Carry = survivor.main.carry
	var out := []
	if carry.count(Sewing.NEEDLE) > 0:
		out.append("a needle")
	var thread := 0.0
	for it: Dictionary in carry.every():
		thread += Sewing.left(it) if it.id == Sewing.THREAD else 0.0
	if thread > 0.0:
		out.append("thread (%d %% of a spool)" % roundi(thread))
	for cloth: String in Sewing.CLOTH:
		if carry.count(cloth) > 0:
			out.append("%d %s" % [carry.count(cloth), Sewing.CLOTH[cloth].n])
	if carry.count(Sewing.TAPE) > 0:
		out.append("duct tape")
	if survivor.mender.water() > 0.5:
		out.append("%s of water" % Mender._say_oz(survivor.mender.water()))
	if not survivor.mender.soap(0.5).is_empty():
		out.append("soap")
	return "Sewing %d.  You have: %s." % [survivor.mender.level(), ", ".join(out) if not out.is_empty() else "nothing to sew or wash with"]


func _build() -> void:
	visible = false
	var style := CharacterScreen.box(Color(0.07, 0.075, 0.08, 0.90), 8)
	style.border_color = Color(0.42, 0.40, 0.35)
	style.set_border_width_all(2)
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)
	custom_minimum_size = Vector2(980, 0)
	anchor_left = 0.985
	anchor_right = 0.985
	anchor_top = 0.5
	anchor_bottom = 0.5
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	_title = CharacterScreen.label(col, "", 30)
	_state = CharacterScreen.label(col, "", 24, Color(0.86, 0.72, 0.46))
	_head = CharacterScreen.label(col, "", 24, DIM)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.custom_minimum_size.y = LINES * 44
	col.add_child(_list)
	for _k in LINES:
		var line := PanelContainer.new()
		var box := CharacterScreen.box(Color.TRANSPARENT)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		line.add_theme_stylebox_override("panel", box)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		line.add_child(row)
		CharacterScreen.label(row, "", 25)
		var note := CharacterScreen.label(row, "", 21, DIM)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.clip_text = true
		note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_list.add_child(line)
	_have = CharacterScreen.label(col, "", 21, DIM)
	_have.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = CharacterScreen.label(col, "", 20, Color(0.75, 0.73, 0.68))
