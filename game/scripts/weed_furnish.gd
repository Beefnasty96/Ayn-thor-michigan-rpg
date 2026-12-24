class_name WeedFurnish
extends McFatFurnish
## Decides what stands where in a 420 Blaze It or a Pothead Express, from the designs of FurnitureWeed:
## the check-in desk by the door, glass cases and jars behind the counter, the lounge, the packing room,
## the vault with the cash no bank will take, and the plants under their pink lamps. The crew's room,
## the office and the restrooms are like a McFatface's.


func _taste(e: Dictionary) -> Dictionary:
	_store = e.mcf
	_line = {"till": "wd_till", "other": "wd_case", "menu": "wd_menu", "kiosk": "wd_kiosk", "behind": ["wd_backbar", "wd_backbar", "wd_backbar", "wd_backbar"]}
	var h := company(e.home, "restaurant")
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(_store.seed), "taste"])
	for group: String in ["wd_till", "wd_couch", "mf_stall", "mf_washstand"]:
		h.same[group] = Cat.choose(r, group).id
	return h


func _fixed(group: String) -> bool:
	return super(group) or group in ["wd_till", "wd_case", "wd_checkin", "wd_safe", "wd_growbed"]


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).begins_with("wd_"):
		return super(d, own)
	var l := Cat.look(rng, d, home.style)
	l["theme"] = int(_store.style)
	return l


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"wd_sales": _sales_floor()
		"wd_lounge": _smoke_lounge()
		"wd_back": _packing()
		"wd_vault": _vault()
		"wd_grow": _grow_room()
		"wd_dry": _drying_room()
		"wd_stock": _stock()
		"wd_crew": _crew_room()
		"wd_restroom": _restroom()
		_: _manager()


func _express() -> bool:
	return int(_store.style) >= WeedShop.DEPOT


# ------------------------------------------------------------------ for customers

func _sales_floor() -> void:
	var back := (int(_store.front) + 2) % 4
	var behind := _on_side(back)
	var counter := {}
	if not behind.is_empty():
		counter = _counter(behind[0])
	var others := s.walls.filter(func(w): return int(w.side) != back).map(_inside)
	var sides := others.filter(func(w): return int(w.side) != int(_store.front))
	if sides.is_empty():
		sides = others
	# Show your card first.
	var front := others.filter(func(w): return int(w.side) == int(_store.front))
	if _add("wd_checkin", 1.0, "any", front.map(_bare)) < 0:
		_need("wd_checkin", others)
	_need("wd_atm", sides)
	if _express():
		_need("wd_lockers", sides)
		if s.area > 40.0:
			_kiosks(counter)
	elif s.area > 60.0:
		_add("wd_lockers", 0.5, "any", sides)
	_need("wd_cooler", sides)
	if s.area > 55.0:
		_add("wd_mascot", 0.85, "corner")
	# Shelves along the walls.
	for _n in clampi(int(s.area / 14.0), 2, 9):
		_add("wd_shelf", 0.95, "any", sides if rng.randf() < 0.6 else others)
	# Tables in the middle, with room to walk all round them.
	for _n in clampi(int((s.area - 30.0) / 16.0), 0, 8):
		if _standing("wd_island", 1.05) < 0:
			break
	if s.area > 50.0:
		_standing("wd_rope", 0.8)
	_add_all([["wd_pot", 0.9], ["wd_seat", 0.7], ["wd_pot", 0.5], ["wd_couch", 0.4], ["mf_bin", 0.7], ["wd_shelf", 0.5], ["mf_wetfloor", 0.15]])
	_hang("wd_name", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wd_neon", 1, false)
	_hang("wd_mural", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wd_license", 1, false)
	_hang("wd_face", 1, false)
	_hang("wd_poster", rng.randi_range(2, 5))
	_hang("wd_hours", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.7 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.4 else 0, false)


## A piece away from all walls, along or across the room, `room` meters free around it.
func _standing(group: String, room: float) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var look := _look(d)
	var spots := _anywhere()
	var mid := s.box.get_center()
	for c: Vector2 in spots.slice(0, 60):
		var side := (int(_store.front) + (0 if rng.randf() < 0.75 else 1)) % 4
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		if (c - mid).abs().x > s.box.size.x * 0.36 or (c - mid).abs().y > s.box.size.y * 0.36:
			continue
		var r := Rect2(c - sz * 0.5, sz)
		if _clear(r.grow(room)) and _way_past(r, true):
			return _put(d, size, look, r, side)
	return -1


func _smoke_lounge() -> void:
	for _n in clampi(int(s.area / 16.0), 1, 4):
		var n := _add("wd_couch", 1.0, "middle", s.walls.map(_bare), {}, 0.4)
		if n < 0:
			break
		_before(n)
	_need("wd_munchies", s.walls)
	for _n in clampi(int(s.area / 14.0), 0, 7):
		if not _circle():
			break
	_add_all([["wd_seat", 0.9], ["wd_pot", 0.9], ["mf_bin", 0.9], ["wd_seat", 0.7], ["wd_pot", 0.7], ["wd_cooler", 0.5], ["wd_seat", 0.6], ["mf_games", 0.5], ["wd_shelf", 0.4]])
	_hang("wd_loungesign", 1, false)
	_hang("wd_neon", 1, false)
	_hang("wd_mural", 1, false)
	_hang("wd_poster", rng.randi_range(2, 5))
	_hang("wd_face", 1 if rng.randf() < 0.6 else 0, false)


## A low table before a couch, and beanbags across from it.
func _before(n: int) -> void:
	var p: Dictionary = pieces[n]
	if p.d.has("lb"):
		_zones.pop_back()            # (what's between its cushions can be reached over the table)
	var mid := float(p.t) + float(p.s.x) * 0.5
	var d := _choose("wd_lowtable")
	var size := Cat.size(rng, d)
	var z := float(p.s.z) + rng.randf_range(0.40, 0.50)
	var r := S.strip(p.wall, mid - size.x * 0.5, mid + size.x * 0.5, z, z + size.z)
	if not _room_for(r):
		return
	_put(d, size, _look(d), r, (int(p.wall.side) + 2) % 4)
	z += size.z + rng.randf_range(0.35, 0.5)
	for e: float in [-0.5, 0.5]:
		var c := _choose("wd_bean")
		var cs := Cat.size(rng, c)
		var t := mid + e * (cs.x + 0.35)
		if rng.randf() < 0.8:
			_seat(c, cs, _look(c), S.strip(p.wall, t - cs.x * 0.5, t + cs.x * 0.5, z, z + cs.z), (int(p.wall.side) + 2) % 4, rng.randf_range(-0.3, 0.3))


## Beanbags round a low table, anywhere in the room.
func _circle() -> bool:
	var d := _choose("wd_lowtable")
	var size := Cat.size(rng, d)
	for c: Vector2 in _anywhere().slice(0, 50):
		var r := Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
		if not _clear(r.grow(1.35)) or not _way_past(r):
			continue
		_put(d, size, _look(d), r, 0)
		for side in 4:
			if rng.randf() < 0.15:
				continue
			var b := _choose("wd_bean")
			var bs := Cat.size(rng, b)
			var a := 0 if side in [0, 2] else 1
			var w := {"side": side, "at": (r.position[1 - a] - bs.z - 0.32 if side in [0, 3] else r.end[1 - a] + bs.z + 0.32)}
			_seat(b, bs, _look(b), S.strip(w, c[a] - bs.x * 0.5, c[a] + bs.x * 0.5, 0.0, bs.z), side, rng.randf_range(-0.25, 0.25))
		return true
	return false


# ------------------------------------------------------------------ behind the scenes

func _packing() -> void:
	var lane: Vector2 = _store.lane
	if lane != Vector2.ZERO:
		var at_lane := _on_side(FloorPlanner.side_of(-lane)).slice(0, 1)
		_add("mf_drivetill", 1.0, "any", at_lane)
		_add("mf_bags", 0.8, "any", at_lane)
	_add("wd_work", 1.0)
	_add("wd_work", 1.0 if s.area > 14.0 else 0.5)
	_add("wd_rack", 1.0)
	if s.area > 30.0:
		_add("wd_work", 1.0)
		_add("wd_work", 0.7)
		for _n in clampi(int(s.area / 24.0), 1, 4):
			_standing("wd_work", 1.0)
	_add("mf_handsink", 0.8)
	_add_all([["wd_rack", 1.0], ["wd_boxes", 1.0], ["mf_restbin", 0.8], ["wd_rack", 0.8], ["mf_handtruck", 0.5], ["wd_boxes", 0.7], ["ocoats", 0.4], ["wd_rack", 0.6], ["mf_mop", 0.3]])
	_hang("wd_keepout", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wd_poster", 1 if rng.randf() < 0.4 else 0)
	_hang("paperwall", 1 if rng.randf() < 0.6 else 0, false)
	_hang("firstaid", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.6 else 0, false)


func _vault() -> void:
	_need("wd_safe", s.walls)
	if s.area > 7.0:
		_add("wd_count", 1.0)
	_add("wd_cash", 1.0)
	_add("wd_vaultrack", 1.0)
	if s.area > 12.0:
		_add("wd_safe", 0.8, "corner")
	_add_all([["wd_vaultrack", 1.0], ["wd_cash", 0.6], ["wd_vaultrack", 0.9], ["wd_boxes", 0.6]])
	_hang("wd_keepout", 1, false)


func _grow_room() -> void:
	if s.area > 16.0:
		_beds()
	if not pieces.any(func(p): return p.d.g[0] == "wd_growbed"):
		_add("wd_growbed", 1.0, "any", s.walls.map(_bare))
		_add("wd_tent", 0.8, "corner")
	_add("wd_feed", 1.0)
	_add("wd_tank", 0.9, "corner")
	_add("wd_fan", 0.9, "corner")
	_add_all([["wd_clones", 0.9], ["wd_machine", 0.8], ["wd_mother", 0.7], ["wd_soil", 0.9], ["wd_tent", 0.5], ["wd_mother", 0.5], ["wd_fan", 0.6], ["wd_soil", 0.4], ["wd_clones", 0.4], ["mf_restbin", 0.4]])
	_hang("wd_keepout", 1 if rng.randf() < 0.5 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.5 else 0, false)


## Tables of plants in rows, an aisle at each side of every row.
func _beds() -> void:
	const AISLE := 1.0
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var d := _choose("wd_growbed")
	var size := Cat.size(rng, d)
	var from := s.box.position[1 - a] + 1.15
	var to := s.box.end[1 - a] - 1.15
	var rows := int((to - from + AISLE) / (size.z + AISLE))
	if rows < 1:
		return
	rows = mini(rows, 5)
	var step := size.z + AISLE if rows < 2 else minf((to - from - size.z) / (rows - 1), size.z + 1.7)
	var start := (from + to - step * (rows - 1) - size.z) * 0.5
	for q in rows:
		var t := s.box.position[a] + 1.15
		while t + size.x < s.box.end[a] - 1.1:
			var w := {"side": 0 if a == 0 else 3, "at": start + q * step}
			var r := S.strip(w, t, t + size.x, 0.0, size.z)
			# What is planted together flowers together, a row or two behind.
			var kind := d if rng.randf() < 0.85 else _choose("wd_growbed")
			if _clear(r) and _way_past(r, true):
				_put(kind, size, _look(kind), r, w.side)
				_zones.append(r.grow(0.35))
				t += size.x + (0.02 if rng.randf() < 0.6 else 0.9)
			else:
				t += 0.4


func _drying_room() -> void:
	for _n in clampi(int(s.area / 5.0), 1, 4):
		_add("wd_drying", 1.0)
	if s.area > 24.0:
		_standing("wd_drying", 0.95)
	_add("wd_machine", 1.0)
	_add("wd_fan", 0.9, "corner")
	_add_all([["wd_rack", 0.8], ["wd_work", 0.6], ["wd_drying", 0.8], ["wd_boxes", 0.4]])


func _stock() -> void:
	for _n in clampi(int(s.area / 4.0), 1, 6):
		_add("wd_stockrack", 1.0)
	_add_all([["wd_boxes", 1.0], ["mf_handtruck", 0.7], ["wd_rack", 0.9], ["wd_boxes", 0.9], ["wd_soil", 0.7], ["mf_mop", 0.7], ["wd_boxes", 0.6], ["wd_feed", 0.4]])
	_hang("extinguisher", 1 if rng.randf() < 0.5 else 0, false)
