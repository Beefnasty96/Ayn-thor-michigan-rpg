class_name Searcher
extends CanvasLayer
## Searching furniture: look at something that can hold things from close by, and X (E on a
## keyboard) opens its menu. Nothing has to swing open. For now the menu shows what it is and how
## much weight it holds; what is in it comes with the inventory.

signal opened(container: Dictionary)
signal closed

const FAR := 2.3                 ## from the eyes to the thing, in meters
const PAD := 0.10                ## how much bigger than it is a thing is to the aim ...
const SMALLEST := 0.34           ## ... and at least this big, so that small bins are easy to hit
const ROOMS := {"living": "Living room", "foyer": "Entry", "stair": "Hallway", "dining": "Dining room", "office": "Spare room",
	# Offices (OfficeFurnish):
	"private": "Office", "boss": "Corner office", "shared": "Shared office", "bench": "Open office", "meeting": "Meeting room", "huddle": "Small meeting room",
	"break": "Break room", "copy": "Copy room", "files": "File room", "server": "Server room", "supply": "Supply room", "training": "Training room",
	"design": "Design studio", "law": "Law library", "evidence": "Evidence room", "manager": "Back office", "entry": "Entrance", "coats": "Coat closet",
	"janitor": "Janitor's closet", "storage": "Storage closet",
	# Weed shops (WeedFurnish):
	"wd_sales": "Sales floor", "wd_lounge": "Lounge", "wd_back": "Packing room", "wd_vault": "Vault", "wd_grow": "Grow room", "wd_dry": "Drying room",
	"wd_stock": "Stock room", "wd_crew": "Crew room", "wd_office": "Manager's office", "wd_restroom": "Restroom",
	# Gun stores and pawn shops (GunPawnFurnish):
	"gp_sales": "Sales floor", "gp_hall": "Sales floor", "gp_smith": "Gunsmith's workshop", "gp_armory": "Gun vault", "gp_ammo": "Ammo storage", "gp_range": "Shooting range",
	"gp_class": "Classroom", "gp_bench": "Repair room", "gp_pledges": "Pledge vault", "gp_odd": "Storeroom of oddities", "gp_loans": "Loan office", "gp_crew": "Crew room",
	"gp_office": "Manager's office", "gp_restroom": "Restroom",
	# Basements (Cellar):
	"cl_main": "Basement", "cl_rec": "Basement family room", "cl_utility": "Furnace room", "cl_storage": "Basement storage", "cl_workshop": "Workshop",
	"cl_fruit": "Fruit cellar", "cl_stock": "Basement", "bk_main": "Bunker", "bk_bunks": "Bunk room",
	"bk_stores": "Bunker stores", "bk_armory": "Armory", "bk_power": "Generator room"}

var player: Player
var world: WorldStreamer
var target := {}                 ## the container looked at, or {}
var current := {}                ## the one whose menu is open, or {}
var rival: EntryMenu             ## doors and windows use the same button
var _menu: PanelContainer
var _title: Label
var _where: Label
var _weight: Label
var _bar: ProgressBar
var _hint: Label
var _timer := 0.0
var stash: Stash                 ## what is in all of them; without it they are all empty
var lists: LootLists
var _empty: Label
var _refused_left := 0.0


func setup(player_: Player, world_: WorldStreamer) -> void:
	player = player_
	world = world_
	layer = 5
	# While a menu is open the player stands still, but is still there.
	player.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE


func _ready() -> void:
	_build_menu()


## What to write at the bottom of the screen, "" for nothing.
func prompt(pad: bool) -> String:
	if target.is_empty() or not current.is_empty() or (rival != null and rival.wins(distance())):
		return ""
	var what: String = target.name
	if what.substr(1, 1) == what.substr(1, 1).to_lower():
		what = what[0].to_lower() + what.substr(1)
	return "%s   Search %s" % ["X" if pad else "E", what]


## How far away what is looked at is, INF for nothing.
func distance() -> float:
	return INF if target.is_empty() else player.eyes().distance_to(target.hit)


func is_open() -> bool:
	return not current.is_empty()


## What is in the furniture can be taken from here on.
func use_stash(s: Stash) -> void:
	stash = s
	lists = LootLists.new()
	lists.carry = s.carry
	_empty.add_sibling(lists)
	_empty.queue_free()
	_menu.custom_minimum_size = Vector2(1010, 600)
	lists.moved.connect(_weigh)
	lists.refused.connect(func(why: String):
		_where.text = why
		_refused_left = 2.5)


func _process(delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	if _refused_left > 0.0:
		_refused_left -= delta
		if _refused_left <= 0.0:
			_where.text = _place(current)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.08
	if is_open():
		return
	target = {} if player.vehicle != null or player.flying or player.climbing() else find(player.eyes(), -player.camera.global_transform.basis.z)


## The container somebody at `eye` looking along `dir` means, or {}.
func find(eye: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var best_at := FAR
	for e: Array in world.containers_near(eye, FAR) + (stash.near(eye, FAR) if stash != null else []):
		var c: Dictionary = e[0]
		var there: Transform3D = e[1]
		var back := there.affine_inverse()
		var box: AABB = c.box
		for a in 3:
			var more := maxf(PAD, (SMALLEST - box.size[a]) * 0.5)
			box.position[a] -= more
			box.size[a] += more * 2.0
		var from := back * eye
		var to := back * (eye + dir * FAR)
		var hit: Variant = from if box.has_point(from) else box.intersects_segment(from, to)
		if hit == null:
			continue
		var at := from.distance_to(hit)
		# Something small on or in front of something big is what you mean.
		at += minf(c.box.get_volume(), 1.0) * 0.12
		if at < best_at:
			best_at = at
			best = c.merged({"there": there, "hit": there * (hit as Vector3)}, true)
	if best.is_empty() or _wall_between(eye, best):
		return {}
	return best


## Walls hide things. Other furniture in between does too, unless it is right at the thing.
func _wall_between(eye: Vector3, c: Dictionary) -> bool:
	var to: Vector3 = c.hit
	if eye.distance_to(to) < 0.05:
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, to, 1, [player.get_rid()])
	q.hit_back_faces = true
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return false
	return not (r.collider as Node).is_in_group("furniture") or (r.position as Vector3).distance_to(to) > 0.30


# ------------------------------------------------------------------ the menu

## With a menu open, nothing else hears the buttons.
func _input(event: InputEvent) -> void:
	if is_open():
		if event.is_action_pressed("interact") or event.is_action_pressed("menu_no"):
			close()
		elif lists != null:
			lists.hear(event)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not target.is_empty() and not (rival != null and rival.wins(distance())):
		open(target)
		get_viewport().set_input_as_handled()


func open(c: Dictionary) -> void:
	current = c
	_title.text = String(c.name)[0].to_upper() + String(c.name).substr(1)
	_where.text = _place(c)
	_bar.max_value = int(c.lb)
	if lists != null:
		lists.show_things(stash.of(c), c.lb)
	_weigh()
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = "%s%s   Close" % ["" if lists == null else "A   Take or put back      " if pad else "Enter   Take or put back      ", "X or B" if pad else "E or Esc"]
	_menu.visible = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	opened.emit(c)


func _place(c: Dictionary) -> String:
	return ROOMS.get(c.get("room", ""), AllMartFloor.PLACES.get(c.get("room", ""), String(c.get("room", "")).capitalize()))


func _weigh() -> void:
	var lb := Items.weight_of(lists.there) if lists != null else 0.0
	_weight.text = "%d / %d lb" % [roundi(lb), int(current.lb)]
	_bar.value = lb


func close() -> void:
	if stash != null:
		stash.tidy()
	current = {}
	_menu.visible = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	closed.emit()


func _build_menu() -> void:
	_menu = PanelContainer.new()
	_menu.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.075, 0.08, 0.90)
	style.border_color = Color(0.42, 0.40, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.custom_minimum_size = Vector2(620, 460)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_menu)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_menu.add_child(col)
	_title = _label(col, 38, Color(0.97, 0.95, 0.90))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	_where = _label(col, 22, Color(0.68, 0.66, 0.60))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.custom_minimum_size.y = 14
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.20, 0.20, 0.20)
	back.set_corner_radius_all(4)
	var fill := back.duplicate() as StyleBoxFlat
	fill.bg_color = Color(0.80, 0.62, 0.28)
	_bar.add_theme_stylebox_override("background", back)
	_bar.add_theme_stylebox_override("fill", fill)
	row.add_child(_bar)
	_weight = _label(row, 28, Color(0.95, 0.85, 0.60))
	col.add_child(HSeparator.new())
	var empty := _label(col, 28, Color(0.62, 0.60, 0.56))
	_empty = empty
	empty.text = "Empty"
	empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _label(col, 22, Color(0.75, 0.73, 0.68))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _label(to: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	return l
