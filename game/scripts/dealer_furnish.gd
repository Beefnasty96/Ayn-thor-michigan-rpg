class_name DealerFurnish
extends VulvaleanFurnish
## Decides what stands where in a car dealership (Dealer), from the designs of FurnitureDealer: the reception desk, the salespeople's
## desks round the cars, prices, posters and the mascot in the showroom; hoists as in a Vulvalean in the service department.
## The cars in the showroom are real ones (see CarSpots): here only their places are kept free.

var _who := 0                ## which chain, from 0
var _next := 0               ## so that no two posters say the same


func _taste(e: Dictionary) -> Dictionary:
	_store = e.mcf
	_who = clampi(int(_store.style) - Dealer.FIRST, 0, Dealer.NAMES.size() - 1)
	_next = absi(int(e.seed)) % 97
	_cars = int(_store.raised)
	_shop = _store.service
	if _shop.is_empty():
		_shop = {"brand": 0, "type": Vulvalean.REPAIR, "seed": _store.seed, "front": _store.front, "line": 0.0, "small": false, "booth": -1, "bays": []}
	if String(e.use) == "dl_show" and not s.has_meta("cars"):
		s.set_meta("cars", true)
		s.solid = s.solid.duplicate()
		s.blocked = s.blocked.duplicate()
		for r: Rect2 in _store.cars:
			s.solid.append(r)
		if (_store.keep as Rect2).has_area():
			s.blocked.append(_store.keep)
	var h := company(e.home, "auto_service")
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(_store.seed), "taste"])
	for group: String in ["mf_stall", "mf_washstand"]:
		h.same[group] = Cat.choose(r, group).id
	return h


func _fixed(group: String) -> bool:
	return super(group) or group in ["dl_counter", "dl_countersmall", "dl_partscounter"]


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).begins_with("dl_"):
		return super(d, own)
	var l := Cat.look(rng, d, home.style)
	l["theme"] = int(_store.style)
	_next += 1
	l["n"] = _next
	return l


## A Vulvalean's name, prices and prizes have no business here.
func _hang(group: String, count: int, over := true) -> void:
	if group in ["vv_prices", "vv_trophies", "vv_sign"]:
		return
	super({"vv_name": "dl_name", "vv_emblem": "dl_emblem", "vv_decor": "dl_poster", "vv_poster": "dl_poster"}.get(group, group), count, over)


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"dl_show": _showroom()
		"dl_sales": _sales_shack()
		"dl_service": _service()
		"dl_lounge": _lounge_of_regret()
		"dl_finance": _finance()
		"dl_parts": _parts()
		"dl_store": _back_room()
		"dl_restroom":
			_restroom()
			_hang("dl_poster", 1)
		_: _boss_of_it()


func _road() -> int:
	return int(_store.front)


## The walls away from the road first.
func _inner_walls() -> Array:
	var back := (_road() + 2) % 4
	return _on_side(back) + _on_side((back + 1) % 4) + _on_side((back + 3) % 4)


## Free on the floor with `room` round it, as near the middle as it goes. The front of it looks at the road.
func _free(group: String, room: float, side := (_road() + 2) % 4) -> int:
	for _try in 5:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		if size.y > s.height - 0.06 or group == "dl_fun" and pieces.any(func(p): return p.d.id == d.id):
			continue
		var tries := 0
		for c: Vector2 in _anywhere():
			tries += 1
			if tries > 70:
				break
			var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
			var r := Rect2(c - sz * 0.5, sz)
			if _clear(r.grow(room)) and _way_past(r, d.has("lb")):
				return _put(d, size, _look(d), r, side)
	return -1


# ------------------------------------------------------------------ customers

func _showroom() -> void:
	var walls := _inner_walls()
	var desk := _desk(walls, ["dl_counter"])
	if desk.is_empty():
		desk = _desk(walls, ["dl_countersmall"])
	if desk.is_empty():
		_need("dl_countersmall", walls)
	else:
		_hang_at(desk, "dl_name")
	_hang("dl_emblem", 1, false)
	# What people come to see, if not the cars.
	if _free("dl_mascot" if s.area > 70.0 and s.height > 2.6 else "dl_mascotsmall", 0.7) < 0:
		_add("dl_mascotsmall", 1.0, "corner")
	# Salespeople, each with two chairs for the couple that is about to argue.
	for _n in clampi(int(s.area / 42.0), 1, 8):
		var n := _floating("smalldesk", rng.randf_range(0.95, 1.15), 1.25) if s.area < 130.0 else _free("smalldesk", 1.15, _road())
		if n < 0:
			break
		_seat_at(n, "taskchair", 0.1)
		_things_on(n, "deskset", 0.5)
		_guests(n, 2)
	for _n in clampi(int(s.area / 55.0), 1, 5):
		_free("dl_price", 0.35)
	for _n in clampi(int(s.area / 140.0) + 1, 1, 4):
		_free("dl_fun", 0.6)
	if _store.cars.size() > 0:
		_free("dl_rope", 0.45)
	_chair_row("waitchair", 3 if s.area < 90.0 else 5)
	_add("vv_coffee", 0.9)
	_add_all([["dl_awards", 0.9], ["litrack", 0.8], ["vv_tireshow", 0.5], ["dl_print", 0.8], ["ocooler", 0.7], ["otrash", 0.9], ["dl_organs", 0.35], ["vending", 0.4], ["dl_price", 0.6]])
	for _n in clampi(int(s.area / 50.0), 1, 4):
		_add("dl_balloons", 0.8, "corner")
		_add("oplant", 0.7, "corner")
	_hang("dl_rims", 1 if s.area < 120.0 else 2, false)
	_hang("dl_paints", 1, false)
	_hang("dl_poster", clampi(int(s.area / 26.0), 2, 8))
	_hang("dl_sign", 1, false)
	_hang("dl_board", 1 if rng.randf() < 0.5 else 0, false)
	_hang("wallscreen", 1 if rng.randf() < 0.7 else 0, false)
	_hang("wallclock", 1, false)
	_hang("extinguisher", 1, false)


## The whole office of a lot full of old cars.
func _sales_shack() -> void:
	var walls := _inner_walls()
	var desk := {}
	if s.area > 24.0:
		desk = _desk(walls, ["dl_countersmall"])
	if desk.is_empty():
		_need("dl_countersmall", walls)
	else:
		_hang_at(desk, "dl_name")
	_hang("dl_keys", 1, false)
	_add("dl_mascotsmall", 1.0, "corner")
	var n := _add("smalldesk", 1.0, "middle") if s.area > 16.0 else -1
	if n >= 0:
		_seat_at(n, "taskchair")
		_things_on(n, "deskset", 0.6)
	_chair_row("waitchair", 2 if s.area < 20.0 else 4)
	_add("vv_coffee", 0.9)
	if s.area > 40.0:
		_free("dl_price", 0.35)
		_free("dl_fun", 0.5)
	_add_all([["dl_print", 0.8], ["files", 0.8], ["dl_organs", 0.6], ["dl_awards", 0.6], ["dl_price", 0.7], ["ocooler", 0.6], ["otrash", 0.9], ["vv_tires", 0.6], ["osafe", 0.4], ["litrack", 0.4]])
	_add("dl_balloons", 0.8, "corner")
	_hang("dl_poster", clampi(int(s.area / 9.0), 1, 5))
	_hang("dl_emblem", 1, false)
	_hang("dl_board", 1 if rng.randf() < 0.6 else 0, false)
	_hang("dl_sign", 1, false)
	_hang("wallclock", 1 if rng.randf() < 0.6 else 0, false)


func _lounge_of_regret() -> void:
	_chair_row("waitchair", 6)
	if s.area > 20.0:
		_chair_row("waitchair", 4)
	_need("vv_coffee", s.walls)
	_add_all([["vending", 0.9], ["litrack", 0.8], ["dl_fun", 0.6], ["ocooler", 0.7], ["otrash", 0.9], ["dl_print", 0.4]])
	_add("oplant", 0.8, "corner")
	_hang("wallscreen", 1, false)
	_say_it("YOUR CAR|IS ALMOST|READY")
	_hang("dl_poster", 2)
	_hang("wallclock", 1, false)


func _say_it(text: String) -> void:
	var n := pieces.size()
	_hang("dl_sign", 1, false)
	if pieces.size() > n:
		pieces[-1].l["say"] = text


# ------------------------------------------------------------------ whoever works there

## Where the price goes up.
func _finance() -> void:
	var n := -1
	if s.area > 8.5:
		n = _floating("smalldesk", rng.randf_range(0.95, 1.1), 1.2)
	if n >= 0:
		_seat_at(n, "taskchair", 0.1)
		_guests(n, 2)
	else:
		n = _add("smalldesk", 1.0, "middle")
		_seat_at(n, "taskchair")
	_things_on(n, "deskset", 0.7)
	_say_it(["FINANCE|ABANDON HOPE", "SIGN HERE|AND HERE|AND HERE", "LOANS|WE KNOW WHERE|YOU LIVE"][rng.randi() % 3])
	_add("dl_print", 1.0)
	_add("dl_print", 0.7)
	_add("dl_organs", 0.6 if _who != Dealer.SHARK else 1.0)
	_add("osafe", 0.6, "corner")
	_add_all([["files", 1.0], ["dl_awards", 0.6], ["otrash", 0.8], ["oplant", 0.4]])
	_hang("dl_poster", 1 + rng.randi() % 2)


func _boss_of_it() -> void:
	_manager()
	_hang("dl_keys", 1 if rng.randf() < 0.7 else 0, false)
	_hang("dl_board", 1, false)
	_hang("dl_poster", 1)
	_add("dl_awards", 0.6)


# ------------------------------------------------------------------ in the back

func _jobs(k: int, row: int) -> Array:
	if row > 0:
		return []
	return ["vv_lift", "vv_lowlift"] if k == 0 or _cars > 0 or rng.randf() < 0.72 else []


func _service() -> void:
	if not _shop.bays.is_empty():
		_bay_room()
		# A hall that is far bigger than its hoists need: parts and tires in rows.
		if s.area > 260.0:
			for bay: Array in _shop.bays:             # Not where the cars stand and drive in.
				var a := 1 if int(_shop.front) in [0, 2] else 0
				var lane := s.box
				var from := float(bay[2]) - 0.5 if int(_shop.front) in [0, 3] else float(bay[2]) - 9.5
				lane.position[a] = from
				lane.size[a] = 10.0
				_zones.append(lane)
			_racks("vv_tirerack" if rng.randf() < 0.5 else "vv_shelf", clampi(int(s.area / 16.0), 16, 44))
			for _n in clampi(int(s.area / 90.0), 2, 8):
				_loose(["vv_tires", "vv_engine", "vv_floor", "vv_cart"][rng.randi() % 4])
		_hang("dl_keys", 1 if rng.randf() < 0.5 else 0, false)
	else:
		_back_room()
	_hang("dl_poster", 1 + rng.randi() % 2)
	_say_it(["WARRANTY|WORK|OUT BACK", "IF IT RATTLES|TURN UP|THE RADIO", "2 HOURS|MEANS|2 WEEKS"][rng.randi() % 3])


func _parts() -> void:
	var walls := _inner_walls()
	if s.area > 12.0:
		var desk := _desk(walls, ["dl_partscounter"])
		if desk.is_empty():
			_need("dl_partscounter", walls)
	_shelves_and_tires()
	_hang("dl_sign", 1, false)


func _back_room() -> void:
	_shelves_and_tires()


func _shelves_and_tires() -> void:
	if s.area > 45.0:
		_racks("vv_shelf" if rng.randf() < 0.6 else "vv_tirerack", 24)
	for _n in clampi(int(s.area / 6.0), 1, 9):
		_add("vv_tirerack" if rng.randf() < 0.35 else "vv_shelf")
	for _n in clampi(int(s.area / 30.0), 1, 3):
		_add_all([["vv_store", 0.9], ["vv_tires", 0.9], ["vv_engine", 0.7], ["vv_oil", 0.6], ["vv_bins", 0.8], ["vv_floor", 0.5]])
	_hang("vv_wallcab", 1)
	_hang("vv_wall", 1 + rng.randi() % 2)
