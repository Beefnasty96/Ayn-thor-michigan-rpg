class_name HealthPage
extends HBoxContainer
## The first page of the character screen: the body with every part in the color of its damage, how the player is as a
## whole, and the list of parts that are hurt, the most urgent first. A on one of them shows what can be done for it.

const LINES := 8                     ## parts that are seen at once
const KIND := {"bandage": "Bandaging", "unwrap": "Taking off the bandage", "clean": "Cleaning the wound", "redo": "Cleaning it and changing the bandage", "stitch": "Stitching", "pull": "Taking it out", "splint": "Putting on a splint",
	"unsplint": "Taking off the splint", "pills": "Taking painkillers", "antibiotics": "Taking antibiotics", "sleep": "Taking a sleeping pill",
	"rag": "Tying cloth around it", "rinse": "Rinsing the wound"}
const SWALLOWS := {"pills": "Take painkillers", "antibiotics": "Take antibiotics", "sleep": "Take a sleeping pill"}
const PLAIN := CharacterScreen.PLAIN
const DIM := CharacterScreen.DIM
const BAD := CharacterScreen.BAD
const GOOD := Color(0.62, 0.86, 0.55)

var picked := 0                      ## line of the list
var choosing := ""                   ## the part whose treatments are shown, or ""
var choice := 0
var doing := {}                      ## {"id", "what", "left", "whole", "with": what it uses up, "cloth"}, or {}
var _survivor: Survivor
var _health: BodyHealth
var _figure: BodyFigure
var _state: Label
var _bar: ProgressBar
var _facts: Label
var _food: Label
var _mood := []                      ## of boredom and of sadness: [label, bar]
var _title: Label
var _list: VBoxContainer
var _more: Label
var _progress: ProgressBar
var _says: Label
var _hint: Label
var _rows := []                      ## what each line stands for: id of a part, "pills" "antibiotics" or "sleep"
var _choices := []                    ## see Medicine.options()
var _why := ""                       ## why something can't be done
var _told := 0.0
var _top := 0
var _timer := 0.0


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	_health = survivor.player.health
	_health.changed.connect(func(): _timer = 0.0)
	_build()


## The page is turned to.
func start() -> void:
	picked = 0
	choosing = ""
	_figure.kind = "woman" if Wardrobe.is_woman(_survivor.player.body.kind) else "man"
	_figure.queue_redraw()
	paint()


## It is turned away from, or closed: whatever is being done stops.
func stop() -> void:
	doing = {}
	choosing = ""
	_told = 0.0


## B: true if there was something to go back from.
func back() -> bool:
	if not doing.is_empty():
		doing = {}
	elif choosing != "":
		choosing = ""
	else:
		return false
	paint()
	return true


func step(by: int) -> void:
	if not doing.is_empty():
		return
	if choosing != "":
		choice = posmod(choice + by, maxi(_choices.size(), 1))
	else:
		picked = posmod(picked + by, maxi(_rows.size(), 1))
	paint()


func choose() -> void:
	if not doing.is_empty() or _rows.is_empty():
		return
	if choosing != "":
		if choice < _choices.size():
			if _choices[choice][3]:
				_begin(choosing, _choices[choice][0])
			else:
				_tell(_choices[choice][0])
	elif SWALLOWS.has(_rows[picked]):
		_begin("", _rows[picked])
	else:
		choosing = _rows[picked]
		_to_first()
	paint()


func tap(at: Vector2) -> void:
	for k in _list.get_child_count():
		var line := _list.get_child(k) as Control
		if line.visible and line.get_global_rect().has_point(at) and line.has_meta("n"):
			var n: int = line.get_meta("n")
			if choosing != "":
				if n < 0:
					back()
					return
				choice = n
			else:
				picked = n
			choose()
			return


## What the player has for a treatment, as Medicine.supplies(). Needle and thread are Sewing's.
func _has_for(id: String, what: String) -> Dictionary:
	var have: Array = _survivor.main.carry.every()
	if what == "stitch":
		var with := Sewing.for_wound(have, _survivor.player.skills.level("sewing"))
		return {} if with.is_empty() else {"with": with, "slow": 1.0, "cloth": Stars.by(with[0], [1.0, 1.0, 1.15]) if with[0].id == Sewing.SUTURES else 0.0}
	return Medicine.supplies(what, have, id != "" and _health.bleeding_of(id) > 2.5)


## Says what is missing for something.
func _tell(what: String) -> void:
	_why = {"splint": "You need a splint.", "stitch": "You need a needle and thread, or a suture pack.", "clean": "You need antiseptic wipes, disinfectant, or a bottle of water.", "redo": "You need a bandage, and wipes or disinfectant."}.get(what,
		"You don't have any.") + " Look for a med kit."
	_told = 4.0


func _begin(id: String, what: String) -> void:
	var s := _has_for(id, what)
	if s.is_empty():
		_tell(what)
		return
	_told = 0.0
	var takes := _takes(what) * float(s.slow)
	doing = {"id": id, "what": what, "left": takes, "whole": takes, "with": s.with, "cloth": s.cloth}
	if what in ["bandage", "unwrap", "redo", "rag"]:
		_survivor.main.bullets.noise("gauze", _survivor.player.eyes(), -10.0)


## Seconds. Who can sew is quicker with stitches, too.
func _takes(what: String) -> float:
	return BodyHealth.TAKES[what] / _survivor.player.able.treat_rate() / (1.0 + 0.05 * _survivor.player.skills.level("sewing") if what == "stitch" else 1.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not doing.is_empty():
		doing.left -= delta
		if doing.left <= 0.0:
			_done()
		else:
			_progress.value = 100.0 * (1.0 - float(doing.left) / float(doing.whole))
			_says.text = "%s ..." % KIND[doing.what]
	_told -= delta
	_timer -= delta
	if _timer <= 0.0:
		paint()


func _done() -> void:
	var was := doing
	doing = {}
	_survivor.player.skills.gain("first_aid", _health.treat(was.id, was.what, was.cloth))
	if was.what == "stitch":
		_survivor.mender.use_up(was.with, Sewing.WOUND_THREAD)
		_survivor.player.skills.gain("sewing", Sewing.TEACHES.stitch)
	else:
		Medicine.use_up(was.what, was.with, _survivor.main.carry)
		var tweezers: Dictionary = _survivor.main.carry.best(["tweezers"]) if was.what == "pull" else {}
		if not tweezers.is_empty():
			_survivor.main.carry.wear_tool(tweezers)
	if choosing != "":
		# What comes next for this part is picked already; when nothing is left to do, on to the others.
		_to_first()
		if _health.todo(choosing).is_empty():
			choosing = ""
			picked = 0
	paint()


## Picks the first treatment there is everything for.
func _to_first() -> void:
	choice = maxi(0, Medicine.options(_health, choosing, _survivor.main.carry.every()).find_custom(func(c): return c[3]))


# ------------------------------------------------------------------ how it looks

static func say_blood(flow: float) -> String:
	return "a little" if flow < 2.5 else "badly" if flow < 6.0 else "very badly"


## What is wrong with a part, in a few words.
func _say_part(id: String) -> String:
	var p: BodyHealth.Part = _health.parts[id]
	var words := PackedStringArray()
	for w in p.wounds:
		var text: String = BodyHealth.KINDS[w.kind].name
		if w.kind == "bullet" and not w.lodged:
			text = "Bullet out"
		elif w.kind == "glass" and not w.lodged:
			text = "Deep wound"
		if w.stitched:
			text += ", stitched"
		if w.splinted:
			text += ", splinted"
		if w.germs > 0.0:
			text += ", badly infected" if w.germs > 0.5 else ", infected"
		elif w.needs_cleaning():
			text += ", dirty"
		words.append(text)
	var sore := BodyHealth._step(p.strain, BodyHealth.STRAINS.map(func(s): return s[0]))
	if sore > 0:
		words.append(BodyHealth.STRAINS[sore - 1][1])
	if words.is_empty():
		words.append("Sore" if p.left < 80.0 else "Almost healed")
	if _health.bleeding_of(id) > BodyHealth.SEEPS:
		words.append("bleeding")
	if p.bandaged:
		words.append("dirty bandage" if p.dirty() else "bandaged")
	return "  ·  ".join(words)


func paint() -> void:
	_timer = 0.3
	var player := _survivor.player
	_survivor.look_for_needle()
	var h := _health.health()
	_state.text = BodyHealth.state_of(h)
	_state.add_theme_color_override("font_color", BodyFigure.color_of(h).lightened(0.25))
	_bar.value = h
	(_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = BodyFigure.color_of(h)
	var facts := PackedStringArray()
	if _health.bleeding() > BodyHealth.SEEPS:
		facts.append("Bleeding %s" % say_blood(_health.bleeding()))
	if _health.lost > 3.0:
		facts.append("%d %% of the blood lost" % roundi(_health.lost))
	var pain := SurvivorHud._level(_health.pain(), SurvivorHud.PAINS)
	if pain > 0:
		facts.append(SurvivorHud.PAINS[pain - 1][1])
	var sore := BodyHealth._step(_health.strain(), BodyHealth.STRAINS.map(func(s): return s[0]))
	if sore > 0:
		facts.append(BodyHealth.STRAINS[sore - 1][1])
	if _health.soiled() > 1:
		facts.append(SurvivorHud.GERMS[_health.soiled() - 1])
	if _health.sickness() > 0:
		facts.append(SurvivorHud.SICK[_health.sickness() - 1])
	if player.stamina.step() > 0:
		facts.append(Stamina.STEPS[player.stamina.step() - 1][1])
	if _health.pills > 0.0:
		facts.append("Painkillers for %d min" % ceili(_health.pills))
	if _health.antibiotics > 0.0:
		facts.append("Antibiotics for %d min" % ceili(_health.antibiotics))
	if _health.drowsy > 0.0:
		facts.append("Sleepy for %d min" % ceili(_health.drowsy))
	facts.append("Carrying %d of %d lb" % [roundi(player.stamina.carried()), roundi(player.stamina.carry_limit())])
	# (Lines break between them, not within.)
	_facts.text = "   ·   ".join(Array(facts).map(func(f): return f.replace(" ", "\u00a0")))

	var food := player.food
	_food.text = "   ·   ".join([food.say_hunger(), "%d calories left to use" % roundi(food.fuel), "In 24 h eaten %d, used %d" % [roundi(food.ate_today()), roundi(food.used_today())]])
	_food.text += "\n%d lb, %s%s" % [roundi(food.pounds()), food.say_weight().to_lower(), ["", ", gaining", ", losing"][food.trend()]]
	_food.add_theme_color_override("font_color", BAD if food.step() > 2 else DIM)

	for k in 2:
		var much: float = [player.mood.boredom, player.mood.sadness][k]
		var step := [player.mood.bored(), player.mood.sad()][k] as int
		(_mood[k][0] as Label).text = [player.mood.say_bored(), player.mood.say_sad()][k]
		(_mood[k][0] as Label).add_theme_color_override("font_color", BAD if step > 2 else DIM)
		(_mood[k][1] as ProgressBar).value = much

	var hurt := _health.hurt_parts()
	var was: String = _rows[picked] if picked < _rows.size() else ""
	_rows = hurt.map(func(p): return p.id)
	if _health.pain() > 1.0 and _health.pills <= 0.0:
		_rows.append("pills")
	if (_health.infected() or _health.blood > 0.05) and _health.antibiotics <= 0.0:
		_rows.append("antibiotics")
	var have: Array = _survivor.main.carry.every()
	if _health.drowsy <= 0.0 and not Medicine.supplies("sleep", have).is_empty():
		_rows.append("sleep")
	if was in _rows and (choosing != "" or not doing.is_empty()):
		picked = _rows.find(was)             # the order changes while somebody is being treated
	picked = clampi(picked, 0, maxi(_rows.size() - 1, 0))
	if choosing != "" and not choosing in _rows:
		choosing = ""
	_figure.picked = choosing if choosing != "" else _rows[picked] if not _rows.is_empty() and _health.parts.has(_rows[picked]) else ""
	_figure.update()

	var n := 0
	if choosing != "":
		_choices = Medicine.options(_health, choosing, have)
		choice = clampi(choice, 0, maxi(_choices.size() - 1, 0))
		var needed := _health.todo(choosing).map(func(t): return t[0])
		if "bandage" in needed:
			needed.append("rag")
		if "clean" in needed:
			needed.append("rinse")
		_title.text = BodyHealth.PARTS[choosing].name
		_line(n, -1, _say_part(choosing), "", false, DIM)
		n += 1
		for k in _choices.size():
			var c: Array = _choices[k]
			var secs := "%d s" % ceili(_takes(c[0]) * (Medicine.FINGERS if c[2] == Medicine.BY_HAND else 1.0))
			_line(n, k, c[1], c[2] if not c[3] else secs if c[2] == "" else "%s   ·   %s" % [c[2], secs], k == choice, (PLAIN if c[3] else BAD) if c[0] in needed else DIM)
			n += 1
		if "clean" in needed or "redo" in needed:
			_line(n, -1, "Clean a wound before you bandage it, or it can get infected.", "", false, DIM)
			n += 1
		if _choices.is_empty():
			_line(n, -1, "Nothing more to do: it needs time." if _health.parts[choosing].strain < float(BodyHealth.STRAINS[0][0]) or _health.parts[choosing].left < 99.5 else "Sore muscles need rest: stop fighting for a while.", "", false, PLAIN)
			n += 1
		_more.text = ""
	else:
		_title.text = "What hurts" if not _rows.is_empty() else "You are unhurt."
		_top = clampi(_top, maxi(picked - LINES + 1, 0), picked)
		for k in range(_top, mini(_top + LINES, _rows.size())):
			var id: String = _rows[k]
			if SWALLOWS.has(id):
				var s := Medicine.supplies(id, have)
				_line(n, k, SWALLOWS[id], Medicine.LACKS[id] if s.is_empty() else Medicine.note(s.with[0]), k == picked, DIM if s.is_empty() else PLAIN)
			else:
				var urgent := not _health.todo(id).is_empty()
				_line(n, k, BodyHealth.PARTS[id].name, _say_part(id), k == picked, BAD if urgent else PLAIN)
			n += 1
		_more.text = "%d of %d" % [picked + 1, _rows.size()] if _rows.size() > LINES else ""
	for k in range(n, _list.get_child_count()):
		(_list.get_child(k) as Control).visible = false
	_progress.modulate.a = 1.0 if not doing.is_empty() else 0.0
	_says.modulate.a = 1.0 if not doing.is_empty() or _told > 0.0 else 0.0
	_says.add_theme_color_override("font_color", BAD if doing.is_empty() else GOOD)
	if doing.is_empty() and _told > 0.0:
		_says.text = _why
	var pad := not Input.get_connected_joypads().is_empty()
	var yes := "A" if pad else "E"
	var no := "B" if pad else "Esc"
	_hint.text = "%s   Stop" % no if not doing.is_empty() else "%s   Do it      %s   Back" % [yes, no] if choosing != "" else "%s   Treat      %s   Close" % [yes, no] if not _rows.is_empty() else "%s   Close" % no


## Writes a line of the list. `n`: what it stands for, -1 for nothing.
func _line(at: int, n: int, left: String, right: String, on: bool, color: Color) -> void:
	while _list.get_child_count() <= at:
		var made := PanelContainer.new()
		var style := CharacterScreen.box(Color.TRANSPARENT)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		made.add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		made.add_child(row)
		CharacterScreen.label(row, "", 28)
		var says := CharacterScreen.label(row, "", 24)
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		says.clip_text = true
		says.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_list.add_child(made)
	var line := _list.get_child(at) as PanelContainer
	line.visible = true
	line.set_meta("n", n)
	(line.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = CharacterScreen.GOLD if on else Color(1, 1, 1, 0.05) if n >= 0 else Color.TRANSPARENT
	var parts := line.get_child(0).get_children()
	(parts[0] as Label).text = left
	(parts[1] as Label).text = right
	(parts[0] as Label).add_theme_color_override("font_color", CharacterScreen.PICKED if on else color)
	(parts[1] as Label).add_theme_color_override("font_color", CharacterScreen.PICKED if on else DIM if color == PLAIN else color)


func _build() -> void:
	add_theme_constant_override("separation", 36)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 430
	add_child(left)
	_figure = BodyFigure.new()
	_figure.health = _health
	_figure.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_figure)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	add_child(right)
	_state = CharacterScreen.label(right, "", 44)
	_bar = SurvivorHud.bar(Color.WHITE)
	_bar.custom_minimum_size.y = 20
	right.add_child(_bar)
	_facts = CharacterScreen.label(right, "", 24, DIM)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.custom_minimum_size.y = 68
	_food = CharacterScreen.label(right, "", 24, DIM)
	_food.custom_minimum_size.y = 68
	var moods := HBoxContainer.new()
	moods.add_theme_constant_override("separation", 14)
	right.add_child(moods)
	for k in 2:
		CharacterScreen.label(moods, ["Boredom", "Sadness"][k], 24, DIM)
		var bar := SurvivorHud.bar(BookReader.COLORS[k])
		bar.custom_minimum_size = Vector2(150, 16)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		moods.add_child(bar)
		var says := CharacterScreen.label(moods, "", 24, DIM)
		says.custom_minimum_size.x = 210
		_mood.append([says, bar])
	var head := HBoxContainer.new()
	right.add_child(head)
	_title = CharacterScreen.label(head, "", 32, Color(0.86, 0.72, 0.46))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more = CharacterScreen.label(head, "", 24, DIM)
	_list = VBoxContainer.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 5)
	right.add_child(_list)
	_says = CharacterScreen.label(right, " ", 26, GOOD)
	_progress = SurvivorHud.bar(GOOD)
	_progress.custom_minimum_size.y = 16
	right.add_child(_progress)
	_hint = CharacterScreen.label(right, "", 24, DIM)
