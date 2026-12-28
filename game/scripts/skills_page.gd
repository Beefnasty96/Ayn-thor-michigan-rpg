class_name SkillsPage
extends VBoxContainer
## The second page of the character screen: ten skills with ten steps each, what each does and how one gets better.

const PLAIN := CharacterScreen.PLAIN
const DIM := CharacterScreen.DIM

var picked := 0
var _survivor: Survivor
var _lines := {}                     ## id -> [line, name, steps, number, points on the way]
var _does: Label
var _by: Label
var _sum: Label


## The ten little boxes, filled up to the level and in part for what is on the way.
class Steps extends Control:
	var level := 0
	var part := 0.0
	var on := false

	func _init() -> void:
		custom_minimum_size = Vector2(10 * 38, 26)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for k in 10:
			var r := Rect2(k * 38, 2, 32, 22)
			draw_rect(r, Color(0, 0, 0, 0.45) if not on else Color(0, 0, 0, 0.30))
			var full := 1.0 if k < level else part if k == level else 0.0
			var color := Color(0.36, 0.27, 0.10) if on else CharacterScreen.GOLD
			if full > 0.0:
				draw_rect(Rect2(r.position, Vector2(r.size.x * full, r.size.y)), color if k < level else Color(color, 0.55))


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	add_theme_constant_override("separation", 6)
	var group := ""
	for id: String in Skills.LIST:
		var s: Dictionary = Skills.LIST[id]
		if s.group != group:
			group = s.group
			var head := CharacterScreen.label(self, group, 22, Color(0.86, 0.72, 0.46))
			head.custom_minimum_size.y = 32
			head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		var line := PanelContainer.new()
		var style := CharacterScreen.box(Color.TRANSPARENT)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		line.add_theme_stylebox_override("panel", style)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		line.add_child(row)
		var name_ := CharacterScreen.label(row, s.name, 28)
		name_.custom_minimum_size.x = 250
		var steps := Steps.new()
		row.add_child(steps)
		var number := CharacterScreen.label(row, "", 28)
		number.custom_minimum_size.x = 60
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var way := CharacterScreen.label(row, "", 22, DIM)
		way.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		way.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		way.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(line)
		_lines[id] = [line, name_, steps, number, way]
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(gap)
	_does = CharacterScreen.label(self, "", 26)
	_by = CharacterScreen.label(self, "", 24, DIM)
	_sum = CharacterScreen.label(self, "", 24, Color(0.86, 0.72, 0.46))


func step(by: int) -> void:
	picked = posmod(picked + by, Skills.LIST.size())
	paint()


func tap(at: Vector2) -> void:
	for id: String in _lines:
		if (_lines[id][0] as Control).get_global_rect().has_point(at):
			picked = _lines.keys().find(id)
			paint()


func paint() -> void:
	var skills := _survivor.player.skills
	var k := 0
	for id: String in _lines:
		var on := k == picked
		var l: Array = _lines[id]
		var level := skills.level(id)
		var way := skills.progress(id)
		((l[0] as Control).get_theme_stylebox("panel") as StyleBoxFlat).bg_color = CharacterScreen.GOLD if on else Color(1, 1, 1, 0.05)
		for part: Label in [l[1], l[3], l[4]]:
			part.add_theme_color_override("font_color", CharacterScreen.PICKED if on else DIM if part == l[4] else PLAIN)
		l[2].level = level
		l[2].part = float(way[0]) / float(way[1]) if float(way[1]) > 0.0 else 0.0
		l[2].on = on
		l[2].queue_redraw()
		l[3].text = str(level)
		l[4].text = "%d / %d" % [int(way[0]), int(way[1])] if float(way[1]) > 0.0 else "highest"
		k += 1
	var s: Dictionary = Skills.LIST[_lines.keys()[picked]]
	_does.text = "%s." % s.does
	_by.text = "You get better by: %s." % (String(s.by).left(1).to_lower() + String(s.by).substr(1))
	var stamina := _survivor.player.stamina
	_sum.text = "Alive for %s      Zombies killed: %d      Carrying %d of %d lb" % [Survivor.say_time(_survivor.lived), _survivor.kills, roundi(stamina.carried()), roundi(stamina.carry_limit())]


func _process(_delta: float) -> void:
	if is_visible_in_tree() and Engine.get_process_frames() % 30 == 0:
		paint()
