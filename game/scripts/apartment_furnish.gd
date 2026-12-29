class_name ApartmentFurnish
extends HotelFurnish
## Decides what stands where in the rooms of an apartment building that everybody uses (ApartmentRooms): mailboxes, laundry, lobby,
## office, gym, club room, and the room where a shabby one keeps its junk. The flats are HomeFurnish's.

const AX_MUST := {"ax_mail": "mailboxes", "ax_laundry": "washer", "ax_gym": "sc_dumbbells", "ax_office": "smalldesk"}

var _level := 1


func _taste(e: Dictionary) -> Dictionary:
	_level = e.get("apt", 1)
	var seed_: int = e.get("look", 0)
	var site := {"i": seed_ % 40, "x": seed_ % 9999, "y0": 1, "k": "h", "br": -1, "l": ["old", "tan", "brick"][_level], "y": 0, "n": e.get("name", "")}
	return super({"hosp": site, "home": e.home, "seed": e.seed})


func _fixed(group: String) -> bool:
	return super(group) or group == "mailboxes"


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"ax_mail": _mail()
		"ax_lobby": _front_room()
		"ax_laundry": _wash()
		"ax_office": _rent_office()
		"ax_gym": _fitness()
		"ax_club": _club()
		_: _junk()
	var must: String = AX_MUST.get(e.use, "")
	if must == "" or pieces.any(func(p): return must in p.d.g):
		return
	if must == "mailboxes":
		_hang(must, 1, false)
	elif _add(must, 1.0, "any", [], {}, 0.3) < 0:
		_loose(must)


func _boxes(n: int) -> void:
	for _n in n:
		_add("mailboxes", 1.0, "any", [], {}, 0.5)


func _mail() -> void:
	_boxes(2)
	_add_all([["vending", 0.4], ["otrash", 1.0], ["box", 0.8], ["box", 0.6], ["guest", 0.5]])
	_hang("pinboard", 1, false)
	_hang("extinguisher", 1 if rng.randf() < 0.4 else 0, false)


func _front_room() -> void:
	_boxes(1 if s.area < 24.0 else 2)
	if _level == Apartments.FANCY:
		var n := _desk_before(["ho_countersmall"], 1.1) if s.area > 26.0 else -1
		if n >= 0:
			var w := _wall_behind(n)
			if not w.is_empty():
				_mount(w, float(S.seen_from(w, Rect2((pieces[n].at as Rect2).get_center(), Vector2.ZERO))[0]), "picture", 1.4)
		if s.area > 40.0:
			_add("ho_fire", 0.6 if s.height > 2.45 else 0.0, "middle", [], {}, 0.8)
		_seat_groups(clampi(int(s.area / 20.0), 1, 3))
		for _n in 3:
			_add("oplant", 0.9, "corner")
		_add_all([["ocoffee", 0.9], ["entry", 0.6]])
		_hang("picture", 3)
		return
	_add_all([["osofa", 0.8], ["guest", 0.8], ["guest", 0.6], ["endtable", 0.6], ["vending", 0.4], ["otrash", 1.0]])
	_add("oplant", 0.8, "corner")
	_hang("pinboard", 1, false)
	_hang("picture", 2)
	_hang("wallclock", 1, false)
	_hang("extinguisher", 1, false)


func _wash() -> void:
	for _n in clampi(int(s.area / 5.0), 2, 6):
		_add("washer", 1.0, "any", [], {}, 0.5)
	for _n in clampi(int(s.area / 6.0), 1, 5):
		_piece(Cat.design("dryer"))
	_add_all([["hp_laundrycart", 0.8 if _level > 0 else 0.4], ["guest", 0.8], ["guest", 0.5], ["vending", 0.3], ["otrash", 1.0], ["shelving", 0.4]])
	_hang("pinboard", 1, false)


func _rent_office() -> void:
	_back_office(false)
	_chair_row("guest", 2)
	_add("oplant", 0.8, "corner")
	_hang("picture", 2)


## Where the tenants of the fancy ones have parties, it says in the lease.
func _club() -> void:
	if s.area > 26.0:
		_bar_at()
	_seat_groups(clampi(int(s.area / 18.0), 1, 3))
	_tables("ho_table", "chair", clampi(int(s.area / 16.0), 1, 3), 0.55)
	_add_all([["mf_games", 0.4], ["bookcase", 0.6]])
	_hang("wallscreen", 1)
	_hang("picture", 2)
	for _n in 2:
		_add("oplant", 0.8, "corner")


func _junk() -> void:
	_add_all([["shelving", 1.0], ["shelving", 0.8], ["workbench", 0.6], ["washer", 0.6], ["fridge", 0.5], ["mattress", 0.4], ["janitor", 0.8], ["gp_bikes", 0.4]])
	for _n in clampi(int(s.area / 4.0), 2, 8):
		_add("box", 0.8)
	_add("otrash", 1.0)
