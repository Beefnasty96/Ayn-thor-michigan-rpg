class_name Searcher
extends CanvasLayer
## Searching furniture: look at something that can hold things from close by, and X (E on a keyboard) opens its menu. Nothing has
## to swing open. Holding the button instead takes the whole piece of furniture into the arms (Placer.lift), and B on a bed is sleep. Small things that lie about (Props, Laid) are picked up with the same button. The menu also has everything
## else within reach in it, see LootLists.

signal opened(container: Dictionary)
signal closed
signal took(it: Dictionary)          ## picked up from where it lay

const AROUND := 2.1              ## what the character screen calls "around you", meters from the player's waist
const THIN := 0.075              ## small things are at least this big to the aim
const FAR := 2.3                 ## from the eyes to the thing, in meters
const HOLD := 0.40               ## seconds on the button until it moves the furniture instead of searching it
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
	# Car dealerships (DealerFurnish):
	"dl_show": "Showroom", "dl_sales": "Sales office", "dl_service": "Service department", "dl_lounge": "Customer lounge", "dl_finance": "Finance office", "dl_office": "Manager's office",
	"dl_parts": "Parts department", "dl_store": "Storeroom", "dl_restroom": "Restroom",
	# Self storage (StorageFurnish):
	"su_unit": "Storage unit", "su_office": "Storage office", "su_store": "U-Howl store", "su_load": "Loading area", "su_hall": "Storage corridor",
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
var _turn := false                   ## what it looks for this time: things to search, or furniture to take up
var fresh := false                   ## something else is looked at than before: the prompt wants to know now
var stash: Stash                 ## what is in all of them, and what lies about; without it they are all empty
var lists: LootLists
var placer: Placer
var sleeper: Sleeper
var cook := {}                   ## the stove, fire or generator looked at, see Hearths.meant()
var cook_menu: CookMenu
var piece := {}                  ## the piece of furniture looked at, see WorldStreamer.furniture_at(), or {}
var _down := -1.0                ## seconds the button has been down on a piece of furniture, or -1
var _frame: MeshInstance3D       ## the corners round the thing looked at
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
	if (target.is_empty() and piece.is_empty() and cook.is_empty()) or not current.is_empty() or (rival != null and rival.wins(distance())):
		return ""
	var move := ""
	if not piece.is_empty() and not target.has("it"):
		var name_ := "it" if not target.is_empty() else "the " + _piece_name().to_lower()
		move = "%sHold %s   %s" % ["      " if not target.is_empty() else "", "X" if pad else "E", ("Pack %s up" if _packs() else "Move %s") % name_ + "  " + Stars.sign(_whole())]
		if _sleeps():
			move += "      %s   Sleep" % ("B" if pad else "R")
	var heat := "" if cook.is_empty() else "%s%s   %s" % ["" if target.is_empty() and piece.is_empty() else "      ", "B" if pad else "R", cook.verb]
	if target.is_empty():
		return move + heat
	var what: String = target.name
	if what.substr(1, 1) == what.substr(1, 1).to_lower() and Items.low(what) != what:
		what = what[0].to_lower() + what.substr(1)
	if target.has("it"):
		what = "%s  %s" % [Stars.sign(target.it), what]
	var more := "" if not target.has("it") or not Items.opens(target.it) else "      %s   Look inside" % ("Y" if pad else "I")
	if target.has("it") and Gear.lights(target.it.id):
		more = "      %s   %s" % ["B" if pad else "R", Gear.does(target.it)]
	return "%s   %s %s%s%s" % ["X" if pad else "E", "Take" if target.has("it") else "Search", what, more, move + heat]


## Is it something that folds up small: a tent, a sleeping bag?
func _packs() -> bool:
	return Gear.packs_into(FurnitureCatalog.design(_made().d)) != ""


func _made() -> Dictionary:
	return piece.laid.it.made if piece.has("laid") else (piece.props as Props).made[piece.piece]


## The piece itself, for its stars.
func _whole() -> Dictionary:
	return piece.laid.it if piece.has("laid") else {"id": _made().d, "q": Stash.stars_of_piece(piece.house, _made())}


func _piece_name() -> String:
	return String(FurnitureCatalog.design(_made().d).n)


## Is it a bed one could lie down on?
func _sleeps() -> bool:
	return sleeper != null and FurnitureCatalog.sleeps(FurnitureCatalog.design(_made().d)) and not (_made().l as Dictionary).has("bare")


## The piece of furniture in the middle of the view, if somebody could move it.
func _find_piece(eye: Vector3, dir: Vector3) -> Dictionary:
	if stash == null or placer == null:
		return {}
	var hit := world.furniture_at(eye, eye + dir * FAR)
	if hit.is_empty() or not (hit.has("laid") or hit.has("home")):
		return {}
	var m: Dictionary = hit.laid.it.made if hit.has("laid") else (hit.props as Props).made[hit.piece]
	var d := FurnitureCatalog.design(m.d)
	if d.has("item") or (FurnitureCatalog.fixed(d, m.s) != "" and not FurnitureCatalog.sleeps(d) and not d.has("pack")) or not clear(player, hit.position, eye):
		return {}
	return hit


## What is looked at, as LootLists.show_around() wants to know it: a piece of furniture, a box or a bag. {} for anything else.
func looked_at() -> Dictionary:
	if target.is_empty() or (target.has("it") and not Items.opens(target.it)):
		return {}
	return target.it if target.has("laid") else target.thing if target.has("thing") else target


## How far away what is looked at is, INF for nothing.
func distance() -> float:
	if target.is_empty():
		return INF if piece.is_empty() else player.eyes().distance_to(piece.position)
	return player.eyes().distance_to(target.hit)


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
	lists.turned.connect(_shown)
	lists.placing.connect(func(it: Dictionary):
		close()
		placer.begin(it))
	lists.setting.connect(func(it: Dictionary):
		close()
		placer.unpack(it))
	lists.looked.connect(func():
		_hints()
		if _refused_left <= 0.0:
			_tell())
	lists.refused.connect(func(why: String):
		_where.text = why
		_refused_left = 2.5)


func _process(delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	if _refused_left > 0.0:
		_refused_left -= delta
		if _refused_left <= 0.0:
			_shown()
	if _down >= 0.0:
		_press(delta)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.06
	if is_open():
		return
	var busy := player.vehicle != null or player.flying or player.climbing() or player.placing
	# (In turns: both at once made every third frame longer than the others.)
	_turn = not _turn
	var was := _meant()
	if _turn or busy:
		target = {} if busy else find(player.eyes(), -player.camera.global_transform.basis.z)
		if target.has("it"):
			piece = {}
		elif _meant() != was:
			_turn = false                # something else now: what it stands on or in at once, too
	if not _turn or busy:
		piece = {} if busy or target.has("it") else _find_piece(player.eyes(), -player.camera.global_transform.basis.z)
	if _meant() != was:
		fresh = true
	cook = {} if busy or cook_menu == null else stash.hearths.meant(target, piece, player.eyes(), -player.camera.global_transform.basis.z)
	_show_frame()


## What is looked at, as a few words: to see when it becomes something else.
func _meant() -> String:
	return "%s|%s|%s" % [target.get("key", target.get("name", "")), piece.get("house", ""), piece.get("piece", "")]


## The button is down on furniture: a tap searches it, holding it takes the furniture up.
func _press(delta: float) -> void:
	if is_open() or player.process_mode == Node.PROCESS_MODE_DISABLED:
		_down = -1.0
		return
	_down += delta
	if not Input.is_action_pressed("interact"):
		_down = -1.0
		if not target.is_empty() and not target.has("it"):
			open(target)
	elif _down >= HOLD:
		_down = -1.0
		if not piece.is_empty():
			var hit := piece
			piece = {}
			target = {}
			if Gear.packs_into(FurnitureCatalog.design((hit.laid.it.made if hit.has("laid") else (hit.props as Props).made[hit.piece]).d)) != "":
				placer.pack_up(hit)
			else:
				placer.lift(hit)


## The container or thing somebody at `eye` looking along `dir` means, or {}. A thing has "it", what it is in the hands.
func find(eye: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var best_at := FAR
	for e: Array in world.containers_near(eye, FAR):
		var c: Dictionary = e[0]
		var there: Transform3D = e[1]
		var hit := _met(eye, dir, there, c.box, PAD, SMALLEST)
		if hit.is_empty():
			continue
		# Something small on or in front of something big is what you mean.
		var at: float = hit.at + minf(c.box.get_volume(), 1.0) * 0.12
		if at < best_at:
			best_at = at
			best = c.merged({"there": there, "hit": hit.p}, true)
	if stash != null and stash.pockets != null:
		var body := stash.pockets.meant(eye, dir, FAR)
		if not body.is_empty() and float(body.at) + 0.15 < best_at:
			best_at = body.at
			best = stash.pockets.container(body.z).merged({"there": (body.z as Node3D).global_transform, "hit": body.p}, true)
	var behind := best
	var loose := {}
	var loose_at := FAR
	for e: Array in (world.things_near(eye, FAR) if stash != null else []) + (stash.laid.near(eye, FAR) if stash != null else []):
		var box: AABB = e[0].box if e[0].has("box") else ItemLooks.of(e[0].it).box
		var hit := _met(eye, dir, e[1], box, 0.004, THIN)
		if hit.is_empty():
			continue
		var at: float = hit.at + (0.04 if hit.beside else 0.0) + minf(box.get_volume(), 0.5) * 0.12
		if at < loose_at and at < best_at + 0.45:
			loose_at = at
			loose = {"e": e, "hit": hit.p, "box": box}
	if not loose.is_empty():
		var e: Array = loose.e
		var out := {"there": e[1], "hit": loose.hit, "box": loose.box}
		if e.size() > 2:
			var it := stash.seen(e[0], e[2])
			if not it.is_empty():
				out.merge({"it": it, "thing": e[0], "house": e[2]})
		else:
			out.merge({"it": e[0].it, "laid": e[0]})
		if out.has("it") and clear(player, loose.hit, eye):
			out["name"] = Items.title(out.it)
			return out
	if behind.is_empty() or _wall_between(eye, behind):
		return {}
	return behind


## Where the line from the eye meets a box: {"at": how far, "p": where, "beside": only the room round it} or {}.
static func _met(eye: Vector3, dir: Vector3, there: Transform3D, box: AABB, pad: float, least: float) -> Dictionary:
	var back := there.affine_inverse()
	var from := back * eye
	var to := back * (eye + dir * FAR)
	var beside := box.intersects_segment(from, to) == null
	for a in 3:
		var more := maxf(pad, (least - box.size[a]) * 0.5)
		box.position[a] -= more
		box.size[a] += more * 2.0
	var hit: Variant = from if box.has_point(from) else box.intersects_segment(from, to)
	if hit == null:
		return {}
	return {"at": from.distance_to(hit), "p": there * (hit as Vector3), "beside": beside}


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


## Can somebody reach for a small thing from here? What one bumps into at furniture is a box round all of it, shelves and all, so
## only what is far behind that counts.
static func clear(player_: Player, to: Vector3, eye := Vector3.INF) -> bool:
	if eye == Vector3.INF:
		eye = player_.eyes()
	var q := PhysicsRayQueryParameters3D.create(eye, to.move_toward(eye, 0.03), 1, [player_.get_rid()])
	q.hit_back_faces = true
	for _k in 3:
		var r := player_.get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			return true
		if not (r.collider as Node).is_in_group("furniture"):
			return (r.position as Vector3).distance_to(to) < 0.05
		if (r.position as Vector3).distance_to(to) > 0.75:
			return false
		q.exclude = q.exclude + [r.rid]
	return true


## The corners of a box round the thing looked at.
func _show_frame() -> void:
	if _frame == null:
		_frame = MeshInstance3D.new()
		_frame.mesh = ImmediateMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1.0, 0.95, 0.78, 0.85)
		_frame.material_override = m
		_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_frame)
	_frame.visible = target.has("it") and not (rival != null and rival.wins(distance()))
	if not _frame.visible:
		return
	_frame.global_transform = target.there
	var mesh: ImmediateMesh = _frame.mesh
	var box := (target.box as AABB).grow(0.008)
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for q in 8:
		var p := box.get_endpoint(q)
		for a in 3:
			var o := p
			o[a] = move_toward(p[a], box.get_center()[a], minf(box.size[a] * 0.3, 0.06))
			mesh.surface_add_vertex(p)
			mesh.surface_add_vertex(o)
	mesh.surface_end()


## A lamp that stands there goes on or off. One that still stands where the furniture was made is put down there by this.
func switch() -> void:
	var it: Dictionary = target.it
	if target.has("thing"):
		var there: Transform3D = target.there
		it = stash.take_thing(target.thing, target.house)
		if it.is_empty():
			return
		var box: AABB = target.box
		var foot := there * Vector3(box.get_center().x, box.position.y, box.get_center().z)
		stash.laid.put(it, Transform3D(there.basis.orthonormalized(), foot))
	var no := Gear.switch(it)
	if no != "":
		player.said.emit(no)
	stash.laid.relight(it)
	target = {}
	_timer = 0.0


## Picks up what is looked at.
func pick_up() -> void:
	var it: Dictionary = target.it
	if it.id == "campfire":
		player.said.emit("Nobody carries a campfire about.")
		return
	if not stash.carry.room_for(it):
		player.said.emit("The %s is too heavy to carry with all the rest." % Items.low(Items.title(it)))
		return
	if target.has("laid"):
		it = stash.laid.take(target.laid)
	else:
		it = stash.take_thing(target.thing, target.house)
	target = {}
	_timer = 0.0
	if it.is_empty():
		return
	stash.carry.take(it)
	took.emit(it)
	player.said.emit("You have the %s." % Items.low(Items.title(it)))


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
	if rival != null and rival.wins(distance()):
		return
	if event.is_action_pressed("interact") and not (target.is_empty() and piece.is_empty()):
		if target.has("it"):
			pick_up()
		elif piece.is_empty():
			open(target)
		else:
			_down = 0.0
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reload") and target.has("it") and Gear.lights(target.it.id):
		switch()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reload") and not piece.is_empty() and _sleeps():
		sleeper.lie_down(FurnitureCatalog.design(_made().d), _whole())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reload") and not cook.is_empty():
		cook_menu.use(cook)
		get_viewport().set_input_as_handled()


func open(c: Dictionary) -> void:
	current = c
	_title.text = String(c.name)[0].to_upper() + String(c.name).substr(1)
	_where.text = _place(c)
	_bar.max_value = int(c.lb)
	if lists == null:
		pass
	elif c.has("items") and not c.has("body"):
		lists.show_things(ItemPlace.inside(stash, c))        # the trunk of a car
	else:
		lists.show_around(stash, c)
	_weigh()
	_hints()
	_menu.visible = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	opened.emit(c)


func _hints() -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	_hint.text = "%s%s   Close" % ["" if lists == null else lists.hint(pad) + "      ", "X or B" if pad else "E or Esc"]


func _place(c: Dictionary) -> String:
	if c.has("body"):
		return "What they had on them"
	return ROOMS.get(c.get("room", ""), AllMartFloor.PLACES.get(c.get("room", ""), String(c.get("room", "")).capitalize()))


## The place on the left is another one: its name at the top.
func _shown() -> void:
	if current.is_empty() or lists.place == null:
		return
	var p := lists.place
	_title.text = p.title
	_tell()
	_weigh()


## Under the name: which room it is in, or, with food picked, what to know about that.
func _tell() -> void:
	if current.is_empty() or lists.place == null:
		return
	var p := lists.place
	var food := lists.about()            # (or gear: what it is good for)
	_where.text = food if food != "" else _place(p.c) if p.kind == ItemPlace.FURNITURE else "What lies within reach" if p.kind == ItemPlace.AROUND else ""


func _weigh() -> void:
	var load: Array = lists.place.load() if lists != null and lists.place != null else [0.0, float(current.lb)]
	_bar.visible = not load.is_empty()
	_weight.visible = not load.is_empty()
	if not load.is_empty():
		_weight.text = "%d / %d lb" % [roundi(load[0]), int(load[1])]
		_bar.max_value = int(load[1])
		_bar.value = load[0]


func close() -> void:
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
	_where.custom_minimum_size.y = 64    # two lines, so that nothing jumps from one thing to the next
	_where.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
