class_name StadiumFurnish
extends MallFurnish
## Sets out what stands in the rooms of stadiums and arenas when somebody comes near (see StadiumBuilder, which makes the
## entries). x runs along a room's front, y from the front inwards; the door is round x = 0.


func furnish(e: Dictionary) -> Array:
	s = e.room
	_e = e
	_poly = e.poly
	rng.seed = e.seed
	pieces = []
	_taken = (e.get("keep", []) as Array).duplicate()
	var back: Color = e.team
	var ink: Color = e.other
	if back.get_luminance() > 0.7 and ink.get_luminance() < 0.7:
		back = e.other
		ink = e.team
	if absf(back.get_luminance() - ink.get_luminance()) < 0.12:
		ink = Color(0.93, 0.93, 0.91)
	_view = {"theme": absi(int(e.home)) % 3, "brand": 0, "back": back, "ink": ink, "sport": e.sport, "fur": absi(int(e.home)) % 28}
	match String(e.use):
		"st_front": _front()
		"st_entry": _entry()
		"st_press": _press()
		"st_concession": _concession()
		"st_tickets": _tickets()
		"st_restroom": _restroom_()
		"st_store": _store()
		"st_bar": _bar_()
		"st_locker": _locker()
		"st_zamboni": _garage_()
		"st_media": _media()
		"st_weights": _weights()
		"st_mascot": _mascot()
		_: _plain(String(e.use).trim_prefix("st_"))
	return pieces


func _look_of(d: Dictionary) -> Dictionary:
	if not String(d.id).begins_with("st_"):
		return super(d)
	var l := _view.duplicate()
	l["what"] = rng.randi()
	return l


## Rooms with things along the walls: [at the back, at the left, at the right, in the middle].
const PLAIN := {
	"equipment": [["st_gear", "st_sticks", "st_gear"], ["st_gear", "st_skates", "st_ballrack"], ["st_gear", "washer_front", "dryer", "o_shelf_steel"], ["st_ballrack", "st_bench"]],
	"janitor": [["m_shelf_wire", "o_store_steel"], ["o_cleaning_cart", "m_mop", "garbage_plastic"], ["m_mop", "cl_sink", "wheelie_trash"], []],
	"office": [["o_file_4", "o_book_mid", "o_lateral_3"], ["st_trophies", "o_sofa_office"], ["o_file_4", "o_board_white", "o_store_wood"], ["desk"]],
	"trainer": [["hp_supplyshelf", "m_ice", "hp_medfridge"], ["st_table"], ["st_icebath", "hp_tub", "hp_treatcart"], ["st_table"]],
	"firstaid": [["hp_supplyshelf", "hp_medfridge", "hp_oxygen"], ["hp_examtable", "hp_wheelchair"], ["hp_treatcart", "hp_crash", "o_defib"], ["hp_gurney"]],
	"officials": [["st_stalls"], ["st_bench", "o_locker_staff"], ["hp_eyechart", "o_locker_staff", "m_washstand"], ["st_bench"]],
	"laundry": [["hp_washer", "hp_washer"], ["dryer", "washer_front", "hp_laundrytub"], ["hp_linenshelf", "hp_linencart"], ["hp_laundrytub"]],
	"security": [["ml_monitors"], ["o_locker_staff", "o_key_cabinet"], ["o_file_4", "o_safe_tall"], ["desk"]],
}


func _plain(kind: String) -> void:
	_format = {"goods": [K.G_SPORTS]}
	var l: Array = PLAIN.get(kind, PLAIN.janitor)
	var box := _box_of()
	_along(l[0], FRONT, box.position.x + 0.15, box.end.x - 0.15, 0.8, 0.05)
	_along(l[1], FROM_LEFT, 0.5, box.end.y - 0.2, 0.8, 0.08)
	_along(l[2], FROM_RIGHT, 0.5, box.end.y - 0.2, 0.8, 0.08)
	if (l[3] as Array).is_empty():
		return
	var mid := _middle()
	if l[3][0] == "desk":
		if _stand("o_desk_tanker", Vector2(mid.x, box.end.y * 0.52), FRONT, 0.5):
			_angled("o_chair_task", Vector2(mid.x, box.end.y * 0.52 + 0.85), 0.3)
			_stand("o_stack_chair", Vector2(mid.x - 0.35, box.end.y * 0.52 - 1.05), BACK)
		return
	_rows(l[3], box.grow(-0.9), 1.8, 2.3, 2.9, 0.75)


## In the hallway beside a door.
func _front() -> void:
	var ids: Array = {"concession": ["ml_trash", "s_nachos", "ml_trash"], "restroom": ["ml_trash", "o_vending_drinks"], "store": ["st_fingers", "st_mug", "st_trophies"], "bar": ["cl_keg_2", "ml_trash"], "tickets": ["st_barrier", "s_atm"],
		"locker": ["st_cooler", "st_bench", "st_trophies"], "equipment": ["hp_laundrytub", "st_ballrack"], "zamboni": ["m_gas", "v_cones"], "mascot": ["ml_trash"], "security": ["o_extinguisher", "ml_bench"], "laundry": ["hp_laundrytub"],
		"officials": ["ml_bench", "o_vending_snacks"], "office": ["st_trophies", "plant_big"], "media": ["st_camera", "ml_bench"], "firstaid": ["hp_wheelchair", "o_defib"], "trainer": ["st_cooler", "hp_gurney"], "weights": ["st_cooler", "st_ballrack"]}.get(_e.kind, ["ml_trash"])
	var half: float = float(_e.wide) * 0.5
	for x: float in [-1.0, 1.0]:
		if rng.randf() < 0.3:
			continue
		var id: String = ids[rng.randi() % ids.size()]
		var d := _design(id)
		var size := Cat.size(rng, d)
		if d.has("hang"):
			continue
		_stand(id, Vector2(x * (half - size.x * 0.5 - 0.08), -0.02 - size.z * 0.5), FRONT, 0.0, size)


func _entry() -> void:
	for x: float in [-0.62, 0.62]:
		_stand("st_detector", Vector2(x, 2.3), FRONT)
	_stand("st_bagcheck", Vector2(-2.0, 1.5), FROM_LEFT, 0.0, Vector3(1.6, 0.9, 0.62))
	_stand("st_barrier", Vector2(1.85, 2.3), FRONT, 0.0, Vector3(0.95, 1.05, 0.4))
	_stand("st_barrier", Vector2(-1.85, 2.3), FRONT, 0.0, Vector3(0.95, 1.05, 0.4))
	_stand("ml_trash", Vector2(2.0, 0.6), FRONT)
	if rng.randf() < 0.5:
		_stand("st_fingers", Vector2(1.7, 4.2), FRONT)


func _press() -> void:
	var box := _box_of()
	var y := 0.95
	var x := box.position.x + 0.3
	# Desks along the window; one of the pieces has the announcer.
	while x + 2.3 < box.end.x - 0.1:
		var id := "st_mixer" if _e.last and int(_e.level) == 0 and x + 4.7 > box.end.x else "st_desk"
		if _stand(id, Vector2(x + 1.15, y - 0.2), BACK):
			for q: float in ([-0.55, 0.6] if id == "st_desk" else [0.0]):
				if rng.randf() < 0.9:
					_angled("o_chair_task", Vector2(x + 1.15 + q, y + 0.62 + rng.randf() * 0.15), PI + rng.randf_range(-0.5, 0.5))
			_taken.append(Rect2(x, y, 2.3, 1.15))
			x += 2.36
		else:
			x += 0.4
	if box.end.y > 6.5:
		x = box.position.x + 0.6
		while x + 2.3 < box.end.x - 0.4:
			if _stand("st_desk", Vector2(x + 1.15, 3.0), BACK):
				_angled("o_chair_task", Vector2(x + 1.15, 3.75), PI + rng.randf_range(-0.4, 0.4))
				_taken.append(Rect2(x, 3.3, 2.3, 1.0))
			x += 2.7
	_along(["s_coffeebar", "o_vending_drinks", "m_fridge", "o_sofa_office", "o_cred_buffet", "st_trophies", "o_copier"], FRONT, box.position.x + 0.3, box.end.x - 0.3, 0.9, 0.35)
	_stand("st_camera", Vector2(box.get_center().x + 0.5, minf(box.end.y - 0.9, 2.4)), BACK)


## A counter across the open front, with a gap at one end.
func _concession() -> void:
	_format = {"goods": [K.SNACKS]}
	var box := _box_of()
	var half: float = _e.door
	var flip := -1.0 if rng.randf() < 0.5 else 1.0
	var n := maxi(1, floori((half * 2.0 - 0.85) / 1.82))
	var x := flip * (-half + 0.93)
	for q in n:
		_stand("st_counter", Vector2(x, 0.42), FRONT, 0.0, Vector3.ZERO, {"what": 2 if q == n / 2 else [0, 1, 3][(q + rng.randi()) % 3]})
		var d := _design("st_menu")
		var c := Vector2(x, 1.75)
		pieces.append({"d": d, "s": Vector3(1.8, 0.62, 0.08), "l": _look_of(d), "at": Rect2(c - Vector2(0.9, 0.04), Vector2(1.8, 0.08)), "side": FRONT, "y": 1.72, "seed": rng.randi(), "turn": 0.0, "on": -1, "place": _e.place})
		x += flip * 1.82
	_taken.append(Rect2(-half, 0.0, half * 2.0, 1.9))
	_along(["m_fryer_wide", "st_popcorn", "s_fountain", "m_grill_flat", "m_sink3", "m_prep", "s_slush"], FRONT, box.position.x + 0.2, box.end.x - 0.2, 0.9, 0.0)
	_along(["st_popcorn", "m_fridge_double", "s_hotcase", "m_shelf_cups"], FROM_LEFT, 1.2, box.end.y - 0.9, 0.7)
	_along(["s_roller", "m_ice", "m_shelf_wire", "s_nachos"], FROM_RIGHT, 1.2, box.end.y - 0.9, 0.7)


func _tickets() -> void:
	var box := _box_of()
	var half: float = _e.door
	var n := maxi(1, floori((half * 2.0 - 0.8) / 1.52))
	var x := -half + 0.78
	for q in n:
		if _stand("st_tickets", Vector2(x, 0.36), FRONT):
			_angled("o_stool_high", Vector2(x, 1.15), rng.randf() * 0.5)
		x += 1.52
	_taken.append(Rect2(-half, 0.0, half * 2.0, 1.6))
	_along(["o_safe_tall", "o_file_4", "o_store_steel", "o_cashbox"], FRONT, box.position.x + 0.2, box.end.x - 0.2, 0.7)
	_along(["o_locker_staff", "o_cooler"], FROM_LEFT, 1.8, box.end.y - 0.6, 0.7)
	_along(["o_shelf_supply", "o_time_clock"], FROM_RIGHT, 1.8, box.end.y - 0.6, 0.7)


func _store() -> void:
	_format = {"goods": [K.G_SPORTS, K.G_TOYS]}
	var box := _box_of()
	var mid := _middle()
	_taken.append(Rect2(-1.0, -0.5, 2.0, 2.0))
	_checkout(Vector2(box.position.x + 1.6, minf(box.end.y * 0.4, 3.0)), FROM_LEFT)
	_along(["st_jerseys", "ml_hatwall", "st_jerseys"], FRONT, box.position.x + 0.2, box.end.x - 0.2, 0.8, 0.0)
	_along(["ml_hatwall", "st_jerseys"], FROM_LEFT, 0.4, box.end.y - 0.4, 0.8, 0.0)
	_along(["st_jerseys", "ml_shelfwall"], FROM_RIGHT, 0.4, box.end.y - 0.4, 0.8, 0.0)
	for x: float in [-1.0, 1.0]:
		_stand("st_fingers" if x > 0.0 else "a_mannequin", Vector2(x * (float(_e.door) + 0.6), 0.85), FRONT)
	_rows(["a_roundrack", "a_foldtable", "s_caps", "a_fourway"], Rect2(mid.x - box.size.x * 0.5 + 1.4, 0.0, box.size.x - 2.8, box.end.y - 0.7), 1.9, 2.3, 2.4, 0.9)


func _bar_() -> void:
	_format = {"goods": [K.G_BEER, K.G_WINE]}
	var box := _box_of()
	var y := box.end.y - 1.75
	_taken.append(Rect2(-0.9, -0.5, 1.8, 2.0))
	_along(["ml_shelfwall", "w_beercooler", "ml_shelfwall"], FRONT, box.position.x + 0.2, box.end.x - 0.2, 0.9, 0.0)
	var n := floori((box.size.x - 1.3) / 2.22)
	for q in n:
		var x := box.position.x + 0.2 + 1.1 + q * 2.22
		if _stand("st_taps", Vector2(x, y), FRONT):
			for k: float in [-0.6, 0.1, 0.75]:
				if rng.randf() < 0.85:
					_angled("o_stool_high", Vector2(x + k, y - 0.72), rng.randf() * 6.0)
			_taken.append(Rect2(x - 1.1, y - 1.05, 2.2, 0.8))
	var row := 1.5
	while row < y - 1.9:
		var x := box.position.x + 1.1
		while x < box.end.x - 0.8:
			_cinema_seats(Vector2(x, row), 3, rng.randf(), "o_break_round", "o_stack_chair")
			x += 2.4
		row += 2.3
	_along(["cl_darts", "a_tvwall"], FROM_LEFT, 1.0, y - 1.2, 0.0)
	_along(["m_arcade", "cl_keg_2"], FROM_RIGHT, 1.0, y - 1.2, 0.6)


func _locker() -> void:
	var box := _box_of()
	_taken.append(Rect2(-0.6, -0.3, 1.2, 1.7))
	_along(["st_stalls"], FRONT, box.position.x + 0.15, box.end.x - 0.15, 0.7, 0.0)
	_along(["st_stalls"], FROM_LEFT, 0.8, box.end.y - 0.75, 0.7, 0.0)
	_along(["st_stalls"], FROM_RIGHT, 0.8, box.end.y - 0.75, 0.7, 0.0)
	# The board hangs by the door, the drinks stand under it.
	for x: float in [-1.0, 1.0]:
		var c := Vector2(x * (float(_e.wide) * 0.25 + 0.5), 0.05)
		if absf(c.x) > 1.6:
			_stand("st_playboard" if x > 0.0 else "o_screen_tv", c, BACK)
	_stand("st_cooler", Vector2(-1.2, 0.35), BACK)
	_stand("hp_laundrytub", Vector2(1.5, 0.75), BACK)
	_rows(["st_bench"], box.grow(-1.3), 1.7, 1.7, 2.6, 0.85)


func _garage_() -> void:
	_format = {"goods": [K.G_TOOLS]}
	var box := _box_of()
	var mid := _middle()
	if not _stand("st_zamboni", Vector2(mid.x - 0.4, minf(box.end.y * 0.5 + 0.3, box.end.y - 2.3)), FRONT):
		_stand("st_zamboni", Vector2(mid.x, box.end.y - 2.2), FRONT)
	_taken.append(Rect2(-1.7, -0.3, 3.4, 1.6))
	_along(["v_bench", "tool_tower", "steel_shelves"], FRONT, box.position.x + 0.2, box.end.x - 0.2, 0.3)
	_along(["st_skates", "m_gas", "v_drums"], FROM_LEFT, 0.6, box.end.y - 0.4, 0.3)
	_along(["tool_bench", "bucket", "m_mop", "steel_shelves"], FROM_RIGHT, 0.6, box.end.y - 0.4, 0.3)


func _media() -> void:
	var box := _box_of()
	var mid := _middle()
	_stand("st_backdrop", Vector2(mid.x, box.end.y - 0.12), FRONT)
	if _stand("st_podium", Vector2(mid.x, box.end.y - 1.55), FRONT, 0.6):
		for x: float in [-0.75, 0.0, 0.75]:
			_angled("o_stack_chair", Vector2(mid.x + x, box.end.y - 0.85), 0.0)
	_stand("st_camera", Vector2(mid.x + 1.5, 2.3), BACK)
	_stand("st_camera", Vector2(mid.x - 1.9, 2.0), BACK)
	var y := box.end.y - 3.2
	while y > 2.6:
		var x := box.position.x + 0.9
		while x < box.end.x - 0.6:
			if rng.randf() < 0.85:
				_stand("o_fold_chair", Vector2(x, y), BACK)
			x += 0.62
		y -= 1.0
	_along(["o_copier", "st_desk"], FROM_LEFT, 0.6, 3.2, 0.5)


func _weights() -> void:
	var box := _box_of()
	_along(["a_weights", "st_ballrack", "hp_ballrack"], FRONT, box.position.x + 0.2, box.end.x - 0.2, 0.7, 0.0)
	_along(["cl_treadmill"], FROM_LEFT, 0.9, box.end.y - 1.0, 0.5, 0.0)
	_along(["mirror", "st_cooler", "a_weights"], FROM_RIGHT, 0.6, box.end.y - 1.0, 0.6)
	_rows(["cl_weights", "cl_bag"], box.grow(-1.4), 2.0, 2.2, 2.4, 0.9)


func _mascot() -> void:
	var box := _box_of()
	_stand("st_costume", Vector2(_middle().x, box.end.y - 0.6), FRONT, 0.8)
	_along(["st_heads"], FRONT, box.position.x + 0.1, box.end.x - 0.1, 0.6, 0.0)
	_along(["st_heads", "wardrobe_open", "garment_rack"], FROM_LEFT, 0.6, box.end.y - 0.9, 0.6)
	_along(["vanity_table", "o_fan", "sofa_2"], FROM_RIGHT, 0.6, box.end.y - 0.9, 0.6)
	_stand("st_fingers", Vector2(1.4, 1.0), FRONT)
