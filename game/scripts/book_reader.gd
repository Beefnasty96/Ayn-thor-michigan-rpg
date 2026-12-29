class_name BookReader
extends CanvasLayer
## Reading, from the lists of the inventory (LootLists): the cover, what it is about, the page they are on, and how boredom and
## sadness change meanwhile. The world goes on. Whoever stops finds the page again later (Mood.at).
##   R3 (F) on a book   read      B (Esc)   put it away

const COLORS := [Color(0.80, 0.66, 0.26), Color(0.36, 0.56, 0.82)]      ## of boredom and of sadness, here and on the health page
const PAGE := 9.0                    ## seconds between two sounds of paper
const LESS := Color(0.62, 0.86, 0.55)

signal finished(id: String)

var survivor: Survivor
var player: Player
var id := ""                         ## what is being read, or ""
var _teaches := false                ## they will know more at the end of it
var over := false                    ## they are through and look at the back
var faster := 1.0                    ## (tests)
var _lists: Control
var _from := [0.0, 0.0]              ## boredom and sadness when they began
var _root: Control
var _cover: TextureRect
var _title: Label
var _by: Label
var _about: Label
var _page: Label
var _bar: ProgressBar
var _moods := []                     ## [bar, label] of boredom and of sadness
var _says: Label
var _hint: Label
var _paper := 0.0


func setup(survivor_: Survivor) -> void:
	survivor = survivor_
	player = survivor.player
	layer = 9
	_build()
	player.health.hurt_now.connect(func(_part: String, _kind: String, _much: float): stop())


func is_open() -> bool:
	return id != ""


## Opens it. Returns why not, or "". lists: what is drawn anew after it.
func read(it: Dictionary, lists: Control) -> String:
	if player.vehicle != null and player.vehicle.linear_velocity.length() > 1.0:
		return "Not while you are driving."
	var hard := Books.too_hard(Books.id_of(it), player.skills)
	if hard != "":
		return hard
	id = Books.id_of(it)
	_teaches = Books.teaches(id, player.skills)
	_lists = lists
	over = false
	_paper = 0.0
	_from = [player.mood.boredom, player.mood.sadness]
	var b := Books.get_book(id)
	_cover.texture = Books.cover(id)
	var news: bool = b.f == "newspaper"
	_title.text = b.n if news else Books.full_title(b)
	_title.add_theme_font_size_override("font_size", 38 if news else 52 if _title.text.length() < 40 else 42)
	_by.text = "%s, %s" % [b.by, b.day] if news else "%s\n%s, about %s" % [b.by, Books.kind(b), Books.say_secs(Books.secs(id))]
	_about.text = b.x if not news else "\n".join([b.x, "", "%s: %s" % b.more[0], "%s: %s" % b.more[1], "", b.ad])
	_about.add_theme_font_size_override("font_size", 25 if news else 34)
	_says.text = "" if not player.mood.read.has(id) else "You have read this before. It does less for you now."
	if b.f == "manual":
		_says.text = Books.say_skill(b) if _teaches or player.mood.read.has(id) else "You know all of this already."
	_root.visible = true
	_paint()
	return ""


func stop() -> void:
	if id == "":
		return
	id = ""
	_root.visible = false
	if is_instance_valid(_lists) and _lists.is_visible_in_tree():
		_lists.paint()


func _process(delta: float) -> void:
	if id == "":
		return
	if player.health.dead or not is_instance_valid(_lists) or not _lists.is_visible_in_tree():
		stop()
		return
	if not over:
		_paper -= delta
		if _paper <= 0.0:
			_paper = PAGE * randf_range(0.7, 1.3)
			survivor.main.bullets.noise("rustle", player.eyes(), -22.0)
		if player.mood.reads(id, delta * faster / Books.secs(id)):
			over = true
			_says.text = "The end." if Books.get_book(id).f != "newspaper" else "That was all the news there will ever be."
			if _teaches:
				var skill: String = Books.get_book(id).skill
				player.skills.learn(skill)
				_says.text = "%s is now level %d." % [Skills.LIST[skill].name, player.skills.level(skill)]
				_teaches = false
			finished.emit(id)
	_paint()


func _paint() -> void:
	var share: float = 1.0 if over else player.mood.at.get(id, 0.0)
	_page.text = "Page %d of %d" % [Books.page(id, share), int(Books.get_book(id).p)]
	_bar.value = share * 100.0
	var now := [player.mood.boredom, player.mood.sadness]
	for k in 2:
		(_moods[k][0] as ProgressBar).value = now[k]
		var by := roundi(now[k] - float(_from[k]))
		(_moods[k][1] as Label).text = "" if by == 0 else ("%+d" % by)
		(_moods[k][1] as Label).add_theme_color_override("font_color", LESS if by < 0 else CharacterScreen.BAD)
	_hint.text = "%s   %s" % ["B" if not Input.get_connected_joypads().is_empty() else "Esc", "Put it away" if over else "Stop reading"]


## While they read no other button does anything.
func _input(event: InputEvent) -> void:
	if id == "":
		return
	if event.is_action_pressed("menu_no") or event.is_action_pressed("interact") or event.is_action_pressed("character") or event.is_action_pressed("things"):
		stop()
	if not (event is InputEventMouseMotion):
		get_viewport().set_input_as_handled()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dark := ColorRect.new()
	dark.color = Color(0.0, 0.0, 0.0, 0.55)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dark)
	var box := PanelContainer.new()
	var style := CharacterScreen.box(Color(0.085, 0.08, 0.075), 10)
	style.border_color = CharacterScreen.GOLD
	style.set_border_width_all(2)
	style.set_content_margin_all(34)
	box.add_theme_stylebox_override("panel", style)
	box.custom_minimum_size = Vector2(1480, 860)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	box.add_child(row)
	_cover = TextureRect.new()
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cover.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cover.custom_minimum_size = Vector2(520, 780)
	row.add_child(_cover)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 18)
	row.add_child(col)
	_title = CharacterScreen.label(col, "", 52)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_by = CharacterScreen.label(col, "", 28, CharacterScreen.DIM)
	_about = CharacterScreen.label(col, "", 34, Color(0.90, 0.84, 0.70))
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_says = CharacterScreen.label(col, "", 28, CharacterScreen.GOLD)
	_page = CharacterScreen.label(col, "", 30)
	_bar = SurvivorHud.bar(CharacterScreen.GOLD)
	_bar.custom_minimum_size.y = 18
	col.add_child(_bar)
	for k in 2:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 18)
		col.add_child(line)
		CharacterScreen.label(line, ["Boredom", "Sadness"][k], 28, CharacterScreen.DIM).custom_minimum_size.x = 130
		var bar := SurvivorHud.bar(COLORS[k])
		bar.custom_minimum_size.y = 22
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		var by := CharacterScreen.label(line, "", 28)
		by.custom_minimum_size.x = 70
		by.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_moods.append([bar, by])
	_hint = CharacterScreen.label(col, "", 26, CharacterScreen.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
