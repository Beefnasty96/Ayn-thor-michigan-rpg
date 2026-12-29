class_name ThingsPage
extends VBoxContainer
## The third page of the character screen, the inventory: on the right what the player carries and their bags, on the left what
## lies around them and every piece of furniture, box and bag within reach (LootLists). A moves a thing over, Y goes to put it
## where they want it.

const WARN := 3.0                    ## seconds

var lists: LootLists
var stash: Stash
var _player: Player
var _searcher: Searcher
var _why: Label
var _hint: Label
var _left := 0.0


func setup(survivor: Survivor) -> void:
	_player = survivor.player
	_searcher = survivor.main.searcher
	stash = _searcher.stash
	add_theme_constant_override("separation", 14)
	lists = LootLists.new()
	lists.carry = stash.carry
	lists.set_rows(14)
	add_child(lists)
	_why = CharacterScreen.label(self, "", 24, CharacterScreen.BAD)
	_why.custom_minimum_size.y = 66            # the stars, and what else there is to say
	_hint = CharacterScreen.label(self, "", 22, CharacterScreen.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_why.clip_text = true
	lists.refused.connect(func(why: String):
		_why.text = why
		_why.add_theme_color_override("font_color", CharacterScreen.BAD)
		_left = WARN)
	lists.looked.connect(_about)


func start() -> void:
	_left = 0.0
	lists.show_around(stash, _searcher.looked_at())


func hear(event: InputEvent) -> bool:
	return lists.hear(event)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_about()


## What to know about the picked food, where the warnings are else, and what the buttons do with it.
func _about() -> void:
	_hint.text = lists.hint(not Input.get_connected_joypads().is_empty())
	if _left <= 0.0:
		_why.text = lists.about()
		_why.add_theme_color_override("font_color", CharacterScreen.DIM)
