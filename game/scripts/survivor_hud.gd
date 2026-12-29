class_name SurvivorHud
extends CanvasLayer
## What the player has to know about their body without opening anything: a small figure with health and breath at the
## bottom left, warnings at the top right as in Project Zomboid (they say what they mean for a moment when they change),
## short notes, and red around the edges when it gets serious.

const GOOD := Color(0.55, 0.85, 0.50)
const BAD := Color(1.0, 0.50, 0.40)
const PLAIN := Color(0.93, 0.91, 0.86)
## Color behind a warning, from mild to worst.
const LEVELS := [Color(0.55, 0.50, 0.18), Color(0.70, 0.42, 0.10), Color(0.72, 0.22, 0.08), Color(0.62, 0.05, 0.05)]
const SAYS := 5.0                    ## seconds a warning keeps its words
const STAYS := 5.0                   ## seconds a note stays
const PAINS := [[10.0, "Minor pain"], [25.0, "Pain"], [50.0, "Severe pain"], [75.0, "Agony"]]
const BLEEDS := [[BodyHealth.SEEPS, "Minor bleeding"], [2.5, "Bleeding"], [6.0, "Severe bleeding"], [12.0, "Massive bleeding"]]
const HURTS := [[80.0, "Minor injuries"], [60.0, "Injured"], [40.0, "Severe injuries"], [20.0, "Critical"]]
const SICK := ["Queasy", "Nauseous", "Sick", "Fever"]
const GERMS := ["Dirty wound", "Infected wound", "Badly infected wound", "Blood poisoning"]
const WARNINGS := ["blood", "hurt", "pain", "strain", "germs", "sick", "hunger", "bored", "sad", "breath", "load"]

var player: Player
var _survivor: Survivor
var _root: Control
var _figure: BodyFigure
var _health: ProgressBar
var _breath: ProgressBar
var _corner: Control
var _column: VBoxContainer
var _notes: VBoxContainer
var _signs := {}                     ## name -> {"box", "text", "level", "left"}
var _edge: TextureRect
var _flash := 0.0
var _hits := []                      ## what hurt since the last frame: [part, kind, much]
var _timer := 0.0
var _heart := 0.0
var _pant := 0.0
var _ears: AudioStreamPlayer
var _mouth: AudioStreamPlayer
var _shown := 0.0                    ## how clearly the corner is seen


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	player = survivor.player
	layer = 2
	visible = survivor.live and not OS.get_cmdline_user_args().has("--hud=0")
	_build()
	player.health.hurt_now.connect(func(part: String, kind: String, much: float):
		_hits.append([part, kind, much]))
	player.health.changed.connect(func(): _timer = 0.0)


## A short note over the bars.
func toast(what: String, color := PLAIN) -> void:
	if not visible:
		return
	for l: Label in _notes.get_children():
		if l.text == what and not l.is_queued_for_deletion():
			l.set_meta("left", STAYS)
			return
	var l := _label(_notes, 26, color)
	l.text = what
	l.set_meta("left", STAYS)
	if _notes.get_child_count() > 6:
		_notes.get_child(0).queue_free()


## Nothing of the last survivor stays.
func fresh() -> void:
	_hits.clear()
	_flash = 0.0
	for l in _notes.get_children():
		l.queue_free()
	_timer = 0.0


func _process(delta: float) -> void:
	if player == null or not visible:
		return
	var h := player.health
	_root.visible = not h.dead and not _survivor.main.travel.is_open()
	if not _hits.is_empty():
		_tell_hits()
	_flash = maxf(_flash - delta * 0.9, 0.0)
	var low := clampf((45.0 - h.health()) / 45.0, 0.0, 1.0)
	var red := maxf(_flash, low * (0.95 + 0.15 * sin(_heart * TAU)))
	_edge.modulate.a = red
	_edge.visible = red > 0.01
	for l: Label in _notes.get_children():
		var left := float(l.get_meta("left")) - delta
		l.set_meta("left", left)
		l.modulate.a = clampf(left, 0.0, 1.0)
		if left <= 0.0:
			l.queue_free()
	_listen(delta, low)
	_health.value = lerpf(_health.value, h.health(), 1.0 - exp(-delta * 8.0))
	_breath.value = lerpf(_breath.value, player.stamina.left, 1.0 - exp(-delta * 8.0))
	var matters := h.health() < 99.5 or player.stamina.left < 97.0
	_shown = move_toward(_shown, 1.0 if matters else 0.0, delta * 1.5)
	_corner.modulate.a = lerpf(0.42, 1.0, _shown)
	# The character screen says it all better.
	var reading := _survivor.screen.is_open()
	_corner.visible = not reading
	_notes.visible = not reading
	_column.visible = not reading or _survivor.screen.page != CharacterScreen.CLOTHES
	for s: Dictionary in _signs.values():
		s.left -= delta
		s.text.modulate.a = clampf(s.left * 2.0, 0.0, 1.0) if not reading else 0.0
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.25
	_figure.update()
	_warn("blood", _level(h.bleeding(), BLEEDS), BLEEDS)
	_warn("hurt", HURTS.filter(func(s): return h.health() < float(s[0])).size(), HURTS)
	_warn("pain", _level(h.pain(), PAINS), PAINS)
	_warn("strain", BodyHealth._step(h.strain(), BodyHealth.STRAINS.map(func(s): return s[0])), BodyHealth.STRAINS)
	_warn("germs", h.soiled(), GERMS.map(func(s): return [0.0, s]))
	_warn("sick", h.sickness(), SICK.map(func(s): return [0.0, s]))
	_warn("hunger", player.food.step(), Nourishment.STEPS)
	_warn("bored", player.mood.bored(), Mood.BOREDOM)
	_warn("sad", player.mood.sad(), Mood.SADNESS)
	_warn("breath", player.stamina.step(), Stamina.STEPS)
	_warn("load", player.stamina.burden(), Stamina.LOADS)


static func _level(x: float, steps: Array) -> int:
	return steps.filter(func(s): return x > float(s[0])).size()


func _warn(which: String, level: int, steps: Array) -> void:
	var s: Dictionary = _signs[which]
	if s.level == level:
		return
	var worse: bool = level > s.level
	s.level = level
	s.line.visible = level > 0
	if level == 0:
		return
	(s.box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(LEVELS[level - 1], 0.88)
	s.text.text = steps[level - 1][1]
	if worse or s.left > 0.0:
		s.left = SAYS


## The worst of what just happened in one or two lines.
func _tell_hits() -> void:
	var worst := {}                      # part -> its worst wound
	for hit: Array in _hits:
		_flash = clampf(_flash + 0.25 + float(hit[2]) / 50.0, 0.0, 1.0)
		if not worst.has(hit[0]) or BodyHealth.KINDS[hit[1]].order < BodyHealth.KINDS[worst[hit[0]]].order:
			worst[hit[0]] = hit[1]
	_hits.clear()
	var order := worst.keys()
	order.sort_custom(func(a, b): return BodyHealth.KINDS[worst[a]].order < BodyHealth.KINDS[worst[b]].order)
	for part: String in order.slice(0, 3):
		toast("%s: %s" % [BodyHealth.PARTS[part].name, String(BodyHealth.KINDS[worst[part]].name).to_lower()], BAD)
	if order.size() > 3:
		toast("and %d more" % (order.size() - 3), BAD)


## Heartbeat when it gets serious, and gasping without breath.
func _listen(delta: float, low: float) -> void:
	_heart += delta * lerpf(0.9, 1.7, low)
	if _heart >= 1.0:
		_heart = fmod(_heart, 1.0)
		if low > 0.2:
			_ears.volume_db = lerpf(-16.0, -4.0, low)
			_ears.play()
	var tired := clampf((60.0 - player.stamina.left) / 60.0, 0.0, 1.0)
	if tired <= 0.0:
		_pant = 0.8
		return
	_pant += delta * lerpf(0.55, 1.0, tired)
	if _pant >= 1.0:
		_pant = fmod(_pant, 1.0)
		_mouth.volume_db = lerpf(-26.0, -11.0, tired)
		_mouth.pitch_scale = randf_range(0.94, 1.06) * (1.18 if Wardrobe.is_woman(player.body.kind) else 1.0)
		_mouth.play()


# ------------------------------------------------------------------ how it looks

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_edge = TextureRect.new()
	_edge.texture = _red_edge()
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edge.stretch_mode = TextureRect.STRETCH_SCALE
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.visible = false
	_root.add_child(_edge)
	# Over the line with the version.
	_corner = Control.new()
	_corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_corner)
	_figure = BodyFigure.new()
	_figure.health = player.health
	_figure.position = Vector2(12, -290)
	_figure.size = Vector2(112, 236)
	_corner.add_child(_figure)
	_health = _bar("heart", Color(0.80, 0.16, 0.12), -118)
	_breath = _bar("lungs", Color(0.36, 0.64, 0.86), -84)
	_notes = VBoxContainer.new()
	_notes.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_notes.offset_left = 132
	_notes.offset_top = -136
	_notes.offset_bottom = -136
	_notes.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_notes.add_theme_constant_override("separation", 0)
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_notes)
	var column := VBoxContainer.new()
	_column = column
	column.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	column.offset_left = -20
	column.offset_right = -20
	column.offset_top = 20
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	for which: String in WARNINGS:
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_END
		line.add_theme_constant_override("separation", 12)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.visible = false
		column.add_child(line)
		var text := _label(line, 28, PLAIN)
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var box := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.set_content_margin_all(7)
		style.border_color = Color(0, 0, 0, 0.55)
		style.set_border_width_all(2)
		box.add_theme_stylebox_override("panel", style)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.texture = HudIcons.get_icon(which)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size = Vector2(46, 46)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(picture)
		line.add_child(box)
		_signs[which] = {"line": line, "box": box, "text": text, "level": 0, "left": 0.0}
	_ears = AudioStreamPlayer.new()
	_ears.stream = GunSound.get_sound("heart")
	add_child(_ears)
	_mouth = AudioStreamPlayer.new()
	_mouth.stream = GunSound.get_sound("breath")
	add_child(_mouth)


func _bar(icon: String, color: Color, y: float) -> ProgressBar:
	var picture := TextureRect.new()
	picture.texture = HudIcons.get_icon(icon)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2(132, y)
	picture.size = Vector2(26, 26)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner.add_child(picture)
	var b := bar(color)
	b.position = Vector2(166, y + 5)
	b.size = Vector2(210, 16)
	_corner.add_child(b)
	return b


static func bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.step = 0.0
	b.value = 100.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [["background", Color(0, 0, 0, 0.55)], ["fill", color]]:
		var s := StyleBoxFlat.new()
		s.bg_color = part[1]
		s.set_corner_radius_all(4)
		b.add_theme_stylebox_override(part[0], s)
	return b


func _label(to: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)
	return l


static func _red_edge() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.45, 0.0, 0.0, 0.0))
	g.set_color(1, Color(0.38, 0.0, 0.0, 0.92))
	g.add_point(0.55, Color(0.45, 0.0, 0.0, 0.05))
	g.add_point(0.80, Color(0.45, 0.0, 0.0, 0.38))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.08, 0.5)
	t.width = 256
	t.height = 144
	return t
