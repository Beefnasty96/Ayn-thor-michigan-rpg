class_name JusticeFurnish
extends HospitalFurnish
## Decides what stands where in a police station, a jail or a prison, from the designs of FurnitureJustice: who is booked
## stands before the height chart, dispatchers look at five screens each, evidence stands in rows, and every cell has a bunk, a
## toilet of steel and a desk that is bolted down. The rooms are JusticeRooms' and CellBlock's.

## Paint on steel things, by the number of the site; prisons have that of their cell blocks.
const PAINTS_ := [Color(0.20, 0.28, 0.44), Color(0.34, 0.40, 0.46), Color(0.30, 0.42, 0.42), Color(0.44, 0.38, 0.30), Color(0.26, 0.34, 0.30)]
## The badge a kind of place has.
const BADGES := {"p": "PD_BADGE", "b": "PD_BADGE", "m": "PD_TROOPER", "h": "PD_TROOPER", "a": "PD_TROOPER", "l": "PD_TROOPER", "s": "PD_STAR", "j": "PD_STAR", "c": "PD_STAR", "y": "PD_SEAL", "x": "PD_SEAL"}
## What a kind of room is there for: if nothing else fits, this does.
const HAS := {"pd_booking": "pd_bookdesk", "pd_desk": "wdeskwall", "pd_armory": "pd_rifles", "pd_evidence": "pd_evidence", "pd_dispatch": "pd_console", "pd_control": "pd_control", "pd_cell": "pd_combi",
	"pd_holding": "pd_combi", "pd_interview": "pd_inttable", "pd_day": "pd_daytable", "pd_chow": "pd_chowtable", "pd_dorm": "pd_bunk", "pd_visit": "pd_visitbooth", "pd_laundry": "hp_washer",
	"pd_factory": "pd_press", "pd_shower": "pd_shower", "pd_restroom": "toilet", "pd_gear": "pd_gearlocker", "pd_council": "pd_dais", "pd_ballistics": "pd_watertank", "pd_dentist": "pd_dentchair",
	"pd_simulator": "pd_sim", "pd_mats": "pd_mats", "pd_kitchen": "mf_grill", "pd_clinic": "hp_examtable", "pd_infirmary": "hp_bed", "pd_library": "obook", "pd_lawbooks": "lawbook", "pd_keys": "pd_keyboard",
	"pd_squad": "wdeskwall", "pd_shop": "workbench", "pd_weights": "pd_powerrack", "pd_locker": "olocker", "pd_case": "pd_case", "pd_counter": "frontdesk", "pd_visitroom": "breaktable", "pd_lab": "hp_labbench"}
const NARROW := 0.66              ## a way past things in a hall

var _kind := "p"
var _paint_ := Color(0.3, 0.4, 0.5)
var _badge := "PD_BADGE"
var _e: Dictionary


func furnish(e: Dictionary) -> Array:
	if not e.use in ["pd_cells", "pd_dayroom"]:
		return super(e)
	s = e.room
	rng.seed = e.seed
	_e = e
	home = _taste(e)
	if e.use == "pd_cells":
		for c: Dictionary in e.cells:
			_one_cell(c)
	else:
		_hall_of_cells()
	return pieces


func _taste(e: Dictionary) -> Dictionary:
	var h: Dictionary = e.hosp
	_hosp = int(h.i)
	_kind = h.k if h.k != Hospital.SHUT else "x"
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	_paint_ = PAINTS_[_hosp % PAINTS_.size()] if not h.k in Justice.JAILS else CellBlock.PAINTS[_hosp % CellBlock.PAINTS.size()][2]
	_badge = BADGES.get(_kind, "PD_BADGE")
	_color = Color(0.30, 0.46, 0.54)
	var out := company(hash([_hosp, "police"]), "police")
	var r := RandomNumberGenerator.new()
	r.seed = _hosp
	for group: String in ["beam", "breaktable", "stackchair", "guest", "taskchair"]:
		out.same[group] = Cat.choose(r, group).id
	out.cloth = Color(_paint_.darkened(0.1), (K.LEATHER if r.randf() < 0.6 else K.TWEED) / 255.0)
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).begins_with("pd_"):
		return super(d, own)
	return {"title": "", "hue": _paint_, "emblem": _badge, "theme": _hosp, "style": "corporate"}


func _stays(d: Dictionary) -> bool:
	return super(d) or HAS.values().has(d.g[0])


func _fixed(group: String) -> bool:
	return super(group) or group in ["pd_bookdesk", "pd_front", "pd_console", "pd_control", "pd_dais", "pd_daytable", "pd_chowtable", "pd_booth", "pd_inttable", "pd_belt", "pd_combi", "pd_visitbooth"]


func _fill(e: Dictionary) -> void:
	match String(e.use).trim_prefix("pd_"):
		"lobby": _station_lobby()
		"desk": _front_office()
		"sally": _sally_port()
		"hall": _station_hall()
		"restroom": _toilets_of_steel()
		"report": _report_room()
		"records": _records_room()
		"squad": _squad()
		"briefing": _briefing()
		"armory": _armory()
		"locker": _locker_room()
		"break": _break_room()
		"interview": _interview()
		"detective": _detectives()
		"watch": _watch()
		"case": _case_room()
		"booking": _booking()
		"holding": _holding()
		"property": _property()
		"evidence": _evidence_room()
		"lab": _crime_lab()
		"ballistics": _ballistics()
		"storage": _stores()
		"chief": _chief()
		"meeting": _meeting()
		"dispatch": _dispatch()
		"server": _server_room()
		"class": _class()
		"simulator": _simulator()
		"mats": _mats()
		"weights": _weight_room()
		"shower": _showers()
		"bunk": _bunk_room()
		"chow": _chow_hall()
		"kitchen": _jail_kitchen()
		"pantry": _pantry_room()
		"visit": _visiting()
		"visitroom": _visiting_room()
		"search": _search()
		"clinic": _exam()
		"meds": _pharmacy()
		"dentist": _dentist()
		"infirmary": _patient("hp_bed", false)
		"laundry": _jail_laundry()
		"library": _library()
		"lawbooks": _law_books()
		"computers": _computers()
		"shop": _shop_class()
		"group": _circle()
		"control": _control_room()
		"day": _day()
		"cell": _room_cell()
		"counter": _town_counter()
		"council": _council()
		"gear": _fire_gear()
		"keys": _key_room()
		"gym": _gymnasium()
		"dorm": _dormitory()
		"factory": _factory()
		"store": _warehouse()
		"chapel": _chapel()
		_: _cupboard("storage")
	if HAS.has(e.use) and not pieces.any(func(p): return HAS[e.use] in p.d.g or p.d.g[0] == "mf_stall"):
		if _add(HAS[e.use], 1.0, "any", [], {}, 0.3) < 0:
			_middle(HAS[e.use], 0.3)
	if not e.use in ["pd_hall", "pd_restroom", "pd_shower", "pd_chapel", "pd_cell"]:
		_hang("pd_camera", 1 if rng.randf() < (0.8 if _kind in Justice.JAILS else 0.35) else 0, false)


# ------------------------------------------------------------------ coming in

func _station_lobby() -> void:
	var prison := _kind == "x"
	if s.area > 12.0:
		var n := _desk_before(["pd_front"], rng.randf_range(1.0, 1.15))
		if n >= 0 and pieces[n].has("wall"):
			_over(pieces[n].wall, float(pieces[n].t) + float(pieces[n].s.x) * 0.5, "pd_emblem", 0.25)
	if _kind in Justice.JAILS and s.area > 16.0:
		_detector()
		if prison or s.area > 26.0:
			_add("pd_belt", 1.0, "middle", [], {}, 0.4)
	_seats(0.35)
	_add("pd_flag", 0.95, "corner")
	_add("pd_flagmi", 0.85, "corner")
	_add_all([["pd_history", 0.9 if not prison else 0.4], ["litrack", 0.9], ["odropbox", 0.7], ["vending", 0.6], ["otrash", 1.0], ["olocker", 0.9 if _kind in Justice.JAILS else 0.1], ["oplant", 0.6]])
	_hang("pd_emblem", 1 if not pieces.any(func(p): return p.d.id == "pd_emblem") else 0, false)
	_hang("pd_wanted", 1, false)
	_hang("pd_visithours", 1 if _kind in Justice.JAILS else 0, false)
	_hang("pd_signs", 1, false)
	_hang("opicture", rng.randi_range(1, 2))
	_hang("wallclock", 1, false)
	_hang("extinguisher", 1, false)


## A frame to walk through, out in the room.
func _detector() -> void:
	var d := _choose("pd_detector")
	var size := Cat.size(rng, d)
	for c: Vector2 in _anywhere().slice(0, 60):
		var side: int = [0, 1, 2, 3][rng.randi() % 4]
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		var r := Rect2(c - sz * 0.5, sz)
		if not _clear(r.grow(0.5)) or not _way_past(r):
			continue
		var n := _put(d, size, _look(d), r, side)
		pieces[n].solid = true
		var along := Vector2(1, 0) if side in [0, 2] else Vector2(0, 1)
		pieces[n]["solids"] = [Rect2(r.position, Vector2(0.12, r.size.y) if along.x > 0.0 else Vector2(r.size.x, 0.12)),
			Rect2(r.end - (Vector2(0.12, r.size.y) if along.x > 0.0 else Vector2(r.size.x, 0.12)), Vector2(0.12, r.size.y) if along.x > 0.0 else Vector2(r.size.x, 0.12))]
		_solids.append_array(pieces[n].solids)
		_zones.append(r.grow(0.4))
		return


## Behind the glass of the lobby.
func _front_office() -> void:
	var n := _add("wdeskwall", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n)
	var m := _add("wdeskwall", 0.8 if s.area > 12.0 else 0.0)
	_seat_at(m, "taskchair")
	_things_on(m)
	_add_all([["vfile", 1.0], ["lateral", 0.8], ["copier", 0.7], ["otrash", 0.9], ["ostore", 0.5], ["pd_history", 0.2]])
	_hang("pd_radios", 1, false)
	_hang("pd_wallscreens" if s.area > 14.0 else "pd_roster", 1, false)
	_hang("wallclock", 1, false)


func _sally_port() -> void:
	_add("pd_cuffbench", 1.0)
	_hang("pd_gunbox", 1, false)
	_add_all([["pd_barricades", 0.8], ["vv_floor", 0.7], ["pd_kennel", 0.35], ["bigbin", 0.7], ["shelving", 0.8], ["pd_breath", 0.4], ["hp_wheelchair", 0.3], ["pd_restraint", 0.35], ["pd_vests", 0.4]])
	_hang("pd_signs", 1, false)
	_hang("extinguisher", 1, false)


func _station_hall() -> void:
	var n := clampi(int(s.area / 16.0), 1, 10)
	for q in n:
		match rng.randi() % 7:
			0, 1: _add("pd_cuffbench" if _kind in Justice.JAILS else "beam", 1.0, "any", [], {}, 0.7)
			2: _add("olocker")
			3: _add("ocooler")
			4: _add("pd_history" if not _kind in Justice.JAILS else "mf_mop")
			5: _add("vfile")
			_: _add("oplant" if not _kind in Justice.JAILS else "bigbin")
	_hang("pd_wanted" if not _kind in Justice.JAILS else "pd_rules", 1, false)
	_hang("pd_emblem", 1 if n > 2 else 0, false)
	_hang("opicture", clampi(n / 2, 0, 4), false)
	_hang("pd_signs", clampi(n / 3, 0, 2), false)
	_hang("pd_roster", 1 if rng.randf() < 0.3 else 0, false)
	_hang("extinguisher", 1, false)
	_hang("pd_camera", clampi(n / 2, 1, 4), false)


func _toilets_of_steel() -> void:
	if s.area > 11.0 and not (_kind in Justice.JAILS and rng.randf() < 0.3):
		# A big one: stalls in a row.
		var n := clampi(int(s.area / 5.5), 2, 9)
		var done := 0
		for _n in n:
			done += int(_add("mf_stall", 1.0) >= 0)
		if done > 0:
			for _n in n / 2:
				_add("mf_urinal")
			for _n in maxi(1, n / 3):
				_add("hp_sink")
			_add_all([["bigbin", 0.8]])
			_hang("mf_mirror", 2)
			_hang("mf_dryer", 1, false)
			return
	if not _kind in Justice.JAILS or rng.randf() < 0.4:
		_toilets()
		return
	_add("pd_combi", 1.0, "corner")
	_add("pd_combi", 0.6 if s.area > 6.0 else 0.0)
	_add("hp_sink", 0.7)
	_add_all([["otrash", 0.9]])
	_hang("pd_mirror", 1)


# ------------------------------------------------------------------ the police

func _report_room() -> void:
	var n := _add("smalldesk", 1.0)
	_seat_at(n, "guest")
	_things_on(n)
	_add_all([["guest", 1.0], ["guest", 0.7], ["litrack", 0.8], ["vfile", 0.6], ["otrash", 0.9], ["oplant", 0.6]])
	_hang("pd_rights", 1, false)
	_hang("pd_wanted", 1 if rng.randf() < 0.6 else 0, false)


func _records_room() -> void:
	_file_room()
	_hang("pd_signs", 1 if rng.randf() < 0.4 else 0, false)


## Desks to write reports at, two by two or along the walls.
func _squad() -> void:
	for _n in clampi(int(s.area / 6.5), 2, 9):
		var n := _add("wdeskwall", 1.0, "any", [], {}, 0.75)
		if n < 0:
			break
		_seat_at(n, "taskchair")
		_things_on(n)
	if s.area > 34.0:
		for _n in clampi(int(s.area / 26.0), 1, 4):
			_table(["conf", "confsmall"], "stackchair", 0.6, "tableset", _anywhere())
	_add_all([["vfile", 1.0], ["olocker", 0.7], ["copier", 0.8], ["pd_vests", 0.7], ["ocooler", 0.6], ["lateral", 0.7], ["otrash", 1.0], ["osafe", 0.4], ["pd_kennel", 0.25]])
	_hang("pd_radios", 1, false)
	_hang("pd_roster", 1, false)
	_hang("pd_wanted", 1, false)
	_hang("pd_gunbox", 1 if rng.randf() < 0.5 else 0, false)
	_hang("wallclock", 1, false)
	_hang("opicture", 1)


## Rows of chairs before a lectern, who is on tonight on the wall.
func _briefing() -> void:
	var w := _far_wall()
	if not w.is_empty():
		_hang_on(w, "pd_roster")
		_hang_on(w, "pd_wanted")
		_rows_before(w, "stackchair", 2.2, 0.95)
	_add_all([["lectern", 1.0], ["pd_flag", 0.7], ["ocooler", 0.5], ["pd_vests", 0.5], ["olocker", 0.5], ["otrash", 0.9]])
	_hang("pd_radios", 1, false)
	_hang("wallscreen", 1 if rng.randf() < 0.7 else 0, false)
	_hang("wallclock", 1, false)


## The wall farthest from the door.
func _far_wall() -> Dictionary:
	var best := {}
	var most := -INF
	for w: Dictionary in s.walls:
		var x := _from_door(w) + minf(float(w.t1) - float(w.t0), 6.0) * 0.5
		if x > most:
			most = x
			best = w
	return best


func _hang_on(w: Dictionary, group: String) -> int:
	return _hang_at(w, group)


## Chairs in rows that look at wall w, the first `from` meters before it.
func _rows_before(w: Dictionary, group: String, from: float, deep: float, share := 0.92) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var look := _look(d)
	var long := float(w.t1) - float(w.t0)
	var n := int((long - 1.5) / (size.x + 0.09))
	if n < 1:
		return 0
	var done := 0
	var aisle := n > 7
	var z := from
	while z < 30.0:
		var any := false
		for q in n:
			if aisle and q == n / 2 or rng.randf() > share:
				continue
			var t := (float(w.t0) + float(w.t1)) * 0.5 + (q - (n - 1) * 0.5) * (size.x + 0.09) - size.x * 0.5
			var r := S.strip(w, t, t + size.x, z, z + size.z)
			if not s.holds(S.strip(w, t, t + size.x, z, z + size.z + 0.5)):
				continue
			any = true
			if _seat(d, size, look, r, (int(w.side) + 2) % 4, rng.randf_range(-0.06, 0.06)) >= 0:
				done += 1
		if not any:
			break
		z += deep
	return done


func _armory() -> void:
	for _n in clampi(int(s.area / 4.0), 1, 6):
		if _add("pd_rifles") < 0:
			break
	_add("pd_ammo", 1.0)
	_add_all([["pd_riot", 0.9], ["pd_vests", 0.9], ["pd_ammo", 0.7], ["bk_ammo", 0.8], ["osafe", 0.6]])
	if s.area > 13.0:
		_add("workbench", 0.8)
	_hang("pd_gunbox", 2, false)
	_hang("pd_radios", 1 if rng.randf() < 0.6 else 0, false)
	_hang("pd_signs", 1 if rng.randf() < 0.6 else 0, false)


func _locker_room() -> void:
	_double_rows("olocker", 1.0)
	for _n in clampi(int(s.area / 3.4), 2, 9):
		if _add("olocker") < 0:
			break
	_add_all([["sideseat", 0.8], ["pd_vests", 0.7], ["hp_hamper", 0.8], ["mf_washstand", 0.5], ["otrash", 1.0], ["stackchair", 0.5]])
	_hang("mf_mirror", 1)
	_hang("pd_gunbox", 1 if rng.randf() < 0.6 else 0, false)


## A table with a bar for the handcuffs, two against one, somebody behind the mirror.
func _interview() -> void:
	var n := _middle("pd_inttable", 0.42)
	if n < 0:
		n = _add("pd_inttable", 1.0, "middle", [], {}, 0.5)
	if n >= 0:
		var p: Dictionary = pieces[n]
		var half := float(p.s.z) * 0.5 + 0.18
		_by(n, "pd_chair", 0.0, half, 2, rng.randf_range(-0.3, 0.3))
		_by(n, "pd_chair", -0.28, -half, 0, rng.randf_range(-0.3, 0.3))
		_by(n, "pd_chair", 0.32, -half, 0, rng.randf_range(-0.3, 0.3))
	_hang("pd_oneway", 1, false)
	_hang("pd_rights", 1, false)
	_hang("pd_camera", 1, false)
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)
	_add_all([["otrash", 0.5], ["guest", 0.3]])


func _detectives() -> void:
	for _n in clampi(int(s.area / 8.0), 1, 6):
		var n := _add("wdeskwall", 1.0, "any", [], {}, 0.75)
		if n < 0:
			break
		_seat_at(n, "taskchair")
		_things_on(n)
		_beside(n, "guest", 0.4)
	_hang("pd_case", 2 if s.area > 24.0 else 1, false)
	_add_all([["vfile", 1.0], ["vfile", 0.8], ["archive", 0.8], ["ocoats", 0.8], ["ocooler", 0.4], ["osofasmall", 0.35], ["otrash", 1.0], ["pd_vests", 0.4]])
	_hang("pd_wanted", 1 if rng.randf() < 0.5 else 0, false)
	_hang("wallclock", 1, false)


## On the dark side of the mirror.
func _watch() -> void:
	var n := _add("smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_hang("pd_oneway", 1, false)
	_hang("pd_wallscreens", 1 if s.area > 9.0 else 0, false)
	_add_all([["guest", 0.9], ["guest", 0.6], ["itfloor", 0.7], ["vfile", 0.6], ["otrash", 0.7]])


func _case_room() -> void:
	_hang("pd_case", 2, false)
	_table(["conf", "confsmall"], "stackchair", 0.45)
	_add_all([["archive", 1.0], ["archive", 1.0], ["vfile", 0.9], ["easel", 0.7], ["pd_bags", 0.4], ["otrash", 0.9]])
	_hang("wallscreen", 1 if rng.randf() < 0.5 else 0, false)


# ------------------------------------------------------------------ behind bars

func _booking() -> void:
	_desk_before(["pd_bookdesk"], 1.05)
	_hang("pd_height", 1, false)
	var n := -1
	for m in pieces.size():
		if pieces[m].d.id == "pd_height":
			n = m
	if n >= 0:
		# The camera looks at it from two meters away.
		var w: Dictionary = pieces[n].wall
		var d := _choose("pd_mugcam")
		var size := Cat.size(rng, d)
		var t := float(pieces[n].t) + float(pieces[n].s.x) * 0.5 - size.x * 0.5
		_zones.append(S.strip(w, t, t + size.x, 0.0, 1.0))
		var r := S.strip(w, t, t + size.x, 1.7, 1.7 + size.z)
		if s.holds(r) and _clear(r) and _way_past(r):
			_put(d, size, _look(d), r, (int(w.side) + 2) % 4)
	_add("pd_livescan", 1.0)
	_add("pd_cuffbench", 1.0)
	_add_all([["pd_breath", 0.9], ["pd_cuffbench", 0.7], ["pd_proplockers", 0.8], ["pd_restraint", 0.5 if _kind in Justice.JAILS else 0.2], ["vfile", 0.6], ["otrash", 1.0], ["pd_suits", 0.5 if _kind in Justice.JAILS else 0.0]])
	_hang("pd_rights", 1, false)
	_hang("pd_signs", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wallclock", 1, false)
	_hang("pd_phones", 1 if s.area > 16.0 else 0, false)


func _holding() -> void:
	_add("pd_combi", 1.0, "corner")
	_add("pd_cot" if s.area < 9.0 or rng.randf() < 0.4 else "pd_cuffbench", 1.0, "any", [], {}, 0.4)
	if s.area > 9.0:
		_add("pd_cuffbench", 0.9, "any", [], {}, 0.4)
	_hang("pd_tally", 1 if rng.randf() < 0.35 else 0, false)
	_hang("pd_phones", 1 if rng.randf() < 0.25 else 0, false)


func _property() -> void:
	_add("pd_bagrail", 1.0)
	_add("pd_proplockers", 1.0)
	_add_all([["pd_bags", 0.9], ["pd_bagrail", 0.7], ["pd_proplockers", 0.6], ["pd_suits", 0.6 if _kind in Justice.JAILS else 0.1], ["osafe", 0.8], ["smalldesk", 0.5]])


func _evidence_room() -> void:
	_double_rows("pd_evidence", 0.95)
	for _n in clampi(int(s.area / 3.4), 2, 10):
		if _add("pd_evidence") < 0:
			break
	_add("pd_evlockers", 1.0)
	_add_all([["pd_bags", 1.0], ["osafe", 0.7], ["hp_labfridge", 0.5], ["pd_rifles", 0.3], ["smalldesk", 0.5], ["pd_evlockers", 0.4]])
	_hang("pd_signs", 1 if rng.randf() < 0.5 else 0, false)


func _crime_lab() -> void:
	_laboratory()
	_add_all([["pd_bags", 0.8], ["pd_evlockers", 0.5], ["obook", 0.4]])
	_hang("wallscreen", 1 if rng.randf() < 0.4 else 0, false)


func _ballistics() -> void:
	_add("pd_watertank", 1.0, "any", [], {}, 0.6)
	_add("pd_rifles", 1.0)
	var n := _add("hp_labbench", 0.9)
	if n >= 0:
		_by(n, "hp_stool", 0.0, float(pieces[n].s.z) * 0.5 + 0.30)
	_add_all([["pd_rifles", 0.8], ["pd_ammo", 0.9], ["pd_evlockers", 0.7], ["workbench", 0.6]])
	_hang("pd_target", 2, false)


func _stores() -> void:
	_add_all([["shelving", 1.0], ["oshelf", 0.8], ["pd_barricades", 0.5], ["vv_floor", 0.4], ["mf_mop", 0.5], ["archive", 0.6], ["pd_suits", 0.7 if _kind in Justice.JAILS else 0.0], ["mf_boxes", 0.6], ["pd_kennel", 0.12]])
	if s.area > 14.0:
		_add_all([["shelving", 1.0], ["shelving", 0.8], ["mf_boxes", 0.7], ["pd_barricades", 0.5], ["oshelf", 0.7], ["pd_vests", 0.3]])


func _chief() -> void:
	_private(true)
	_add_all([["pd_flag", 1.0], ["pd_flagmi", 0.9], ["pd_history", 0.6]])
	_hang("pd_emblem", 1, false)
	_hang("opicture", 1)


func _dispatch() -> void:
	var w := _far_wall()
	if not w.is_empty():
		_hang_on(w, "pd_wallscreens")
	for _n in clampi(int(s.area / 11.0), 1, 7):
		var n := _add("pd_console", 1.0, "any", [], {}, 0.9) if s.area < 26.0 or _n % 2 == 1 else _island_desk("pd_console")
		if n < 0:
			n = _add("pd_console", 1.0, "any", [], {}, 0.9)
		if n < 0:
			break
		_seat_at(n, "taskchair", 0.1)
	_hang("pd_wallscreens", 1 if s.area > 20.0 else 0, false)
	_add_all([["ocooler", 0.7], ["minifridge", 0.6], ["itfloor", 0.6], ["otrash", 1.0], ["vfile", 0.5], ["oplant", 0.6], ["comfort", 0.6]])
	_hang("wallclock", 1, false)


## A desk out in the room, with space behind it for a chair.
func _island_desk(group: String) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	for c: Vector2 in _anywhere().slice(0, 50):
		var side := rng.randi() % 4
		var into := S.inward(side)
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		var r := Rect2(c - sz * 0.5, sz)
		var seat := Rect2(r.position - into * size.z, sz)
		if _clear(r.grow(0.7)) and _clear(seat) and _way_past(r, true):
			var n := _put(d, size, _look(d), r, side)
			_zones.append(seat)
			return n
	return -1


# ------------------------------------------------------------------ learning

func _class() -> void:
	var w := _far_wall()
	if w.is_empty():
		return
	_hang_on(w, "whiteboard")
	_hang_on(w, "wallscreen")
	var d := _choose("traintable")
	var size := Cat.size(rng, d)
	var look := _look(d)
	var c := _choose("stackchair")
	var cs := Cat.size(rng, c)
	var clook := _look(c)
	var long := float(w.t1) - float(w.t0)
	var n := int((long - 1.4) / (size.x + 0.5))
	var z := 2.3
	while z < 24.0 and n > 0:
		var any := false
		for q in n:
			var t := (float(w.t0) + float(w.t1)) * 0.5 + (q - (n - 1) * 0.5) * (size.x + 0.5) - size.x * 0.5
			var r := S.strip(w, t, t + size.x, z, z + size.z)
			if not s.holds(S.strip(w, t, t + size.x, z, z + size.z + 1.0)):
				continue
			any = true
			if not _clear(r) or not _way_past(r):
				continue
			_put(d, size, look, r, (int(w.side) + 2) % 4)
			for e in (2 if size.x > 1.1 else 1):
				var m := t + size.x * (0.27 + 0.46 * e if size.x > 1.1 else 0.5)
				_seat(c, cs, clook, S.strip(w, m - cs.x * 0.5, m + cs.x * 0.5, z + size.z - 0.12, z + size.z - 0.12 + cs.z), (int(w.side) + 2) % 4, rng.randf_range(-0.2, 0.2), r)
		if not any:
			break
		z += size.z + 1.05
	_add_all([["lectern", 0.9], ["obook", 0.7], ["pd_flag", 0.7], ["ostore", 0.6], ["otrash", 0.8]])
	_hang("opicture", 1)
	_hang("wallclock", 1, false)


func _simulator() -> void:
	var w := _far_wall()
	if not w.is_empty() and _hang_on(w, "pd_sim") >= 0:
		_zones.append(S.strip(w, w.t0, w.t1, 0.0, 2.6))
	var n := _add("smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n)
	_add_all([["pd_rifles", 0.7], ["itfloor", 0.7], ["pd_dummy", 0.6], ["stackchair", 0.8], ["ostore", 0.5]])
	_hang("pd_target", 2, false)


func _mats() -> void:
	var d := _choose("pd_mats")
	var size := Vector3(clampf(s.box.size.x - 1.4, 1.2, 6.0), 0.05, clampf(s.box.size.y - 1.4, 1.2, 6.0))
	var r := Rect2(s.box.get_center() - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
	if s.holds(r):
		_put(d, size, _look(d), r, 0)
	_add("pd_dummy", 1.0, "corner")
	_add("pd_dummy", 0.7, "corner")
	_piece(Cat.design("cl_bag"))
	_add_all([["olocker", 0.6], ["sideseat", 0.7], ["pd_riot", 0.4], ["ocooler", 0.5]])
	_hang("mf_mirror", 1)
	_hang("pd_target", 1, false)


func _weight_room() -> void:
	_add("pd_powerrack", 1.0, "middle", [], {}, 0.6)
	_add("pd_dumbbells", 1.0, "any", [], {}, 0.8)
	for id: String in ["cl_treadmill", "cl_weights", "cl_treadmill", "cl_bag"]:
		if rng.randf() < 0.85:
			_piece(Cat.design(id))
	if s.area > 40.0:
		_add("pd_powerrack", 1.0, "any", [], {}, 0.6)
		_piece(Cat.design("cl_weights"))
	_add_all([["pd_dumbbells", 0.4], ["ocooler", 0.8], ["olocker", 0.5], ["hp_ballrack", 0.6], ["otrash", 0.9]])
	_hang("mf_mirror", 2)
	_hang("wallscreen", 1 if rng.randf() < 0.5 else 0, false)


func _library() -> void:
	_double_rows("obook", 1.05)
	for _n in clampi(int(s.area / 4.0), 2, 8):
		_add("obook")
	_add("lawbook", 0.8)
	for _n in clampi(int(s.area / 16.0), 1, 3):
		_table(["breaktable"], "stackchair", 0.4, "tableset", _anywhere())
	_add_all([["ocart", 0.8], ["litrack", 0.8], ["smalldesk", 0.8]])
	_hang("pd_rules", 1 if _kind in Justice.JAILS else 0, false)


func _law_books() -> void:
	for _n in clampi(int(s.area / 2.6), 2, 7):
		_add("lawbook")
	_table(["confsmall", "breaktable"], "stackchair", 0.4)
	_add_all([["smalldesk", 0.9], ["copier", 0.5]])


func _computers() -> void:
	for _n in clampi(int(s.area / 3.2), 2, 12):
		var n := _add("smalldesk", 1.0, "any", [], {}, 0.7)
		if n < 0:
			break
		_seat_at(n, "stackchair")
		_things_on(n)
	_add_all([["ostore", 0.7], ["otrash", 0.9]])
	_hang("whiteboard", 1, false)


func _shop_class() -> void:
	_add("workbench", 1.0, "middle")
	_add("workbench", 1.0)
	_hang("pd_shadowboard", 2 if s.area > 20.0 else 1, false)
	_add_all([["vv_machine", 1.0], ["toolchest", 0.8], ["shelving", 1.0], ["vv_machine", 0.8], ["workbench", 0.6], ["shelving", 0.6], ["garagecab", 0.6]])
	if s.area > 26.0:
		_table(["foldtable"], "stackchair", 0.5, "tableset", _anywhere())
	_hang("pd_rules", 1, false)


# ------------------------------------------------------------------ living there

func _showers() -> void:
	for _n in clampi(int(s.area / 2.6), 1, 8):
		if _add("pd_shower", 1.0, "any", [], {}, 0.5) < 0:
			break
	_add_all([["sideseat", 0.8], ["hp_hamper", 0.9], ["pd_combi", 0.5], ["mf_washstand", 0.5]])
	_hang("pd_mirror", 1)


## Where officers of the State Police and firefighters sleep on a long shift.
func _bunk_room() -> void:
	for _n in clampi(int(s.area / 5.5), 1, 4):
		if _add("bk_bunk" if _kind in Justice.JAILS or rng.randf() < 0.5 else "pd_cot", 1.0, "any", [], {}, 0.5) < 0:
			break
	_add_all([["olocker", 1.0], ["bk_locker", 0.8], ["stackchair", 0.8], ["smalldesk", 0.5], ["otrash", 0.7]])
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)


func _chow_hall() -> void:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return _from_door(a) > _from_door(b))
	for _n in clampi(int(s.area / 40.0), 1, 3):
		_add("hp_serving", 1.0, "any", walls.slice(0, 2))
	if _tables("pd_chowtable", 0.75, clampi(int(s.area / 8.0), 1, 40)) == 0 and _tables("pd_daytable", 0.6, clampi(int(s.area / 8.0), 1, 8)) == 0:
		_add("breaktable", 1.0)
	_add_all([["pd_jugs", 1.0], ["bigbin", 1.0], ["pd_jugs", 0.7], ["bigbin", 0.6], ["hp_foodcart", 0.6], ["vending", 0.3]])
	_hang("pd_rules", 1, false)
	_hang("wallclock", 1, false)
	_hang("pd_tvbox", 1 if rng.randf() < 0.6 else 0, false)


## Tables of one kind in rows, as many as there is room for. Returns how many.
func _tables(group: String, gap: float, most: int) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var long_x := s.box.size.x >= s.box.size.y
	var sz := Vector2(size.x, size.z) if long_x else Vector2(size.z, size.x)
	var area := s.box.grow(-gap)
	var nx := int((area.size.x + gap) / (sz.x + gap))
	var ny := int((area.size.y + gap) / (sz.y + gap))
	var done := 0
	var look := _look(d)
	var spots := []
	for j in ny:
		for i in nx:
			spots.append(area.position + Vector2((i + 0.5) * area.size.x / nx, (j + 0.5) * area.size.y / ny))
	if spots.is_empty():
		spots.append(s.box.get_center())
	for c: Vector2 in spots:
		if done >= most:
			break
		var r := Rect2(c - sz * 0.5, sz)
		if _clear(r.grow(0.12)) and _way_past(r):
			_put(d, size, look, r, 0 if long_x else 3)
			done += 1
	return done


func _jail_kitchen() -> void:
	_hospital_kitchen()
	_add_all([["pd_jugs", 0.9]])
	_hang("pd_shadowboard", 1 if rng.randf() < 0.5 else 0, false)
	_hang("pd_rules", 1 if rng.randf() < 0.5 else 0, false)


func _jail_laundry() -> void:
	for _n in clampi(int(s.area / 9.0), 1, 8):
		if _add("hp_washer") < 0:
			break
	for _n in clampi(int(s.area / 30.0), 1, 4):
		_middle("pd_foldtable", 0.6)
		_add("pd_foldtable", 0.6)
	_add_all([["hp_laundrycart", 1.0], ["pd_suits", 1.0], ["pd_suits", 0.9], ["hp_laundrycart", 0.9], ["pd_suits", 0.7], ["hp_linencart", 0.6]])
	if s.area > 60.0:
		_add_all([["hp_laundrycart", 1.0], ["pd_suits", 1.0], ["hp_laundrycart", 0.9], ["pd_suits", 0.7]])
	_hang("pd_rules", 1, false)


func _visiting() -> void:
	# A row of booths along the longest wall.
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	var d := _choose("pd_visitbooth")
	var size := Cat.size(rng, d)
	var look := _look(d)
	var n := 0
	for w: Dictionary in walls:
		for x: Array in _spans(w, size.z, 0.0, size.y, 0.5):
			var many := int((float(x[1]) - float(x[0])) / size.x)
			var t := (float(x[0]) + float(x[1]) - many * size.x) * 0.5
			for q in many:
				var r := S.strip(w, t + q * size.x, t + (q + 1) * size.x, 0.01, size.z)
				if _room_for(r.grow(-0.01)):
					_against(w, t + q * size.x, d, size, look, 0.0, 0.01)
					n += 1
		if n >= 3 or n > 0 and s.area < 20.0:
			break
	_chair_row("stackchair", 5)
	_add_all([["pd_cuffbench", 0.3], ["otrash", 0.8]])
	_hang("pd_visithours", 1, false)
	_hang("pd_rules", 1, false)


## Low tables, a guard, machines with snacks, a corner for the children.
func _visiting_room() -> void:
	_seat_at(_add("smalldesk", 1.0), "taskchair")
	for _n in clampi(int(s.area / 8.0), 2, 18):
		if _table(["breaktable"], "stackchair", 0.5, "tableset", _anywhere()) < 0:
			break
	_add_all([["vending", 1.0], ["vending", 0.9], ["kidshelf", 0.7], ["kidfloor", 0.8], ["hp_playtable", 0.5], ["bigbin", 0.9], ["ocooler", 0.6]])
	_hang("pd_visithours", 1, false)
	_hang("hp_mural", 1 if rng.randf() < 0.6 else 0, false)
	_hang("pd_rules", 1, false)
	_hang("wallclock", 1, false)
	_hang("pd_camera", 2, false)


func _search() -> void:
	_detector()
	_add("pd_belt", 1.0, "middle", [], {}, 0.4)
	_add_all([["pd_proplockers", 0.9], ["foldtable", 0.6], ["pd_cuffbench", 0.7], ["hp_wheelchair", 0.3], ["otrash", 0.9], ["stackchair", 0.7]])
	_hang("pd_signs", 1, false)
	_hang("pd_gunbox", 1 if rng.randf() < 0.6 else 0, false)


func _dentist() -> void:
	if _middle("pd_dentchair", 0.45) < 0:
		_add("pd_dentchair", 1.0, "any", [], {}, 0.4)
	_add_all([["hp_sink", 1.0], ["hp_treatcart", 1.0], ["hp_stool", 1.0], ["hp_supplyshelf", 0.7], ["hp_biobin", 0.8], ["guest", 0.4]])
	_hang("hp_lightbox", 1, false)
	_hang("hp_sharps", 1, false)


func _control_room() -> void:
	var n := _add("pd_control", 1.0, "middle", [], {}, 0.9)
	_seat_at(n, "taskchair", 0.1)
	if s.area > 16.0:
		var m := _add("pd_control", 0.7, "any", [], {}, 0.9)
		_seat_at(m, "taskchair", 0.1)
	_hang("pd_wallscreens", 1, false)
	_hang("pd_keyboard", 1, false)
	_hang("pd_radios", 1, false)
	_add_all([["pd_rifles", 0.35], ["pd_riot", 0.5], ["vfile", 0.8], ["minifridge", 0.5], ["otrash", 0.9], ["osafe", 0.4]])
	_hang("wallclock", 1, false)


func _key_room() -> void:
	_hang("pd_keyboard", 3, false)
	_add_all([["osafe", 0.9], ["smalldesk", 0.8], ["pd_proplockers", 0.7], ["workbench", 0.4]])
	_hang("pd_signs", 1, false)


## The common room of a pod.
func _day() -> void:
	if s.area > 26.0:
		var n := _middle("pd_booth", 0.7) if rng.randf() < 0.4 else _add("pd_booth", 0.5, "corner", [], {}, 0.5)
		if n >= 0:
			_seat_at(n, "taskchair", 1.45)
	_tables("pd_daytable", 0.6, clampi(int(s.area / 8.5), 1, 12))
	_hang("pd_phones", 1, false)
	_hang("pd_tvbox", 1, false)
	_hang("pd_rules", 1, false)
	_hang("wallclock", 1, false)
	_add_all([["pd_jugs", 0.7], ["bigbin", 0.9], ["obook", 0.4], ["mf_mop", 0.4], ["pd_shower", 0.6]])


## A cell that is a room of its own (in a pod).
func _room_cell() -> void:
	_add("pd_combi", 1.0, "corner")
	_add("pd_bunk" if s.height > 2.3 and rng.randf() < 0.6 and _kind != "y" else "pd_cot", 1.0, "corner", [], {}, 0.4)
	_add("pd_celldesk", 1.0, "any", [], {}, 0.3)
	if s.area > 14.0:
		_add("pd_bunk", 1.0, "any", [], {}, 0.4)
		_add("pd_combi", 0.4)
	_add("pd_tote", 0.8, "any", [], {}, 0.4)
	_hang("pd_cellshelf", 1, false)
	_hang("pd_mirror", 1, false)
	_hang("pd_photos", 1 if rng.randf() < 0.55 else 0, false)
	_hang("pd_tally", 1 if rng.randf() < 0.2 else 0, false)


func _dormitory() -> void:
	# Bunks in rows back to back, footlockers at their ends.
	var d := _choose("pd_bunk")
	var size := Cat.size(rng, d)
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var cross := s.box.size[1 - a]
	var aisle := 1.35
	var rows := int((cross - 2.0 * (size.x + aisle)) / (2.0 * size.x + aisle)) if cross > 7.0 else 0
	var starts := []
	for w: Dictionary in s.walls:
		if (int(w.side) in [0, 2]) == (a == 0):
			starts.append([w, float(w.t0) + 0.5, float(w.t1) - 0.5])
	var gap := (cross - 2.0 * size.x - rows * 2.0 * size.x) / (rows + 1)
	for q in maxi(rows, 0):
		var c := s.box.position[1 - a] + size.x * (2 * q + 2) + gap * (q + 1)
		for side: int in ([0, 2] if a == 0 else [3, 1]):
			starts.append([{"side": side, "at": c + (0.02 if side in [0, 3] else -0.02), "t0": s.box.position[a], "t1": s.box.end[a]}, s.box.position[a] + 1.3, s.box.end[a] - 1.3])
	var look := _look(d)
	for row: Array in starts:
		var w: Dictionary = row[0]
		var t: float = row[1]
		var n := 0
		while t + size.z < float(row[2]):
			# Its head to the wall: the long side out into the room.
			var r := S.strip(w, t, t + size.z, 0.03, size.x + 0.03)
			if s.holds(r) and _clear(r) and _way_past(r):
				_put(d, size, look, r, (int(w.side) + (1 if n % 2 == 0 else 3)) % 4)
				if n % 2 == 0:
					var b := _choose("pd_tote")
					var bs := Cat.size(rng, b)
					var f := S.strip(w, t + size.z + 0.10, t + size.z + 0.10 + bs.x, 0.05, 0.05 + bs.z)
					if s.holds(f) and _clear(f):
						_put(b, bs, _look(b), f, w.side)
			t += size.z + 0.95
			n += 1
	# (Too narrow or too full of doors for rows.)
	if not pieces.any(func(p): return p.d.g[0] == "pd_bunk"):
		for _n in clampi(int(s.area / 7.0), 1, 6):
			if _add("pd_bunk", 1.0, "any", [], {}, 0.4) < 0 and _add("pd_cot", 1.0, "any", [], {}, 0.4) < 0:
				break
	_add_all([["olocker", 1.0], ["pd_jugs", 0.8], ["pd_booth", 0.6], ["bigbin", 1.0], ["olocker", 0.9]])
	_hang("pd_phones", 2, false)
	_hang("pd_tvbox", 1, false)
	_hang("pd_rules", 2, false)
	_hang("pd_photos", clampi(int(s.area / 40.0), 1, 6), false)


func _gymnasium() -> void:
	# A hoop at each end.
	var ends := [3, 1] if s.box.size.x >= s.box.size.y else [0, 2]
	for w: Dictionary in s.walls:
		if int(w.side) in ends and s.height > 4.05:
			_hang_on(w, "pd_hoop")
	var long := s.walls.filter(func(w): return not int(w.side) in ends)
	for w: Dictionary in long.slice(0, 2):
		for _n in clampi(int((float(w.t1) - float(w.t0)) / 7.0), 1, 5):
			_add("pd_bleachers", 0.8, "any", [w], {}, 0.5)
	_add("hp_ballrack", 1.0)
	if s.area > 120.0 or s.height < 4.05:
		_add("pd_powerrack", 1.0, "corner", [], {}, 0.5)
		_add("pd_dumbbells", 1.0)
		_piece(Cat.design("cl_weights"))
		_piece(Cat.design("cl_weights"))
	_add_all([["ocooler", 1.0], ["bigbin", 1.0], ["hp_ballrack", 0.6]])
	_hang("pd_rules", 1 if _kind in Justice.JAILS else 0, false)
	_hang("wallclock", 1, false)


## License plates, uniforms, or furniture for the state's offices: what Michigan's prisoners make.
func _factory() -> void:
	match _hosp % 3:
		0:
			for _n in clampi(int(s.area / 45.0), 1, 6):
				if _middle("pd_press", 1.0) < 0 and _add("pd_press", 1.0, "any", [], {}, 0.8) < 0:
					break
				_spread("pd_press", 1, 1.0)
			_spread("pd_plates", clampi(int(s.area / 30.0), 2, 14), 0.6)
			_spread("mf_pallet", clampi(int(s.area / 60.0), 1, 8), 0.6)
		1:
			_spread("pd_sewing", clampi(int(s.area / 9.0), 3, 40), 0.75, "stackchair")
			_spread("pd_foldtable", clampi(int(s.area / 40.0), 1, 8), 0.75)
			_add("pd_suits")
			_add("pd_suits")
		_:
			_spread("foldtable", clampi(int(s.area / 24.0), 2, 12), 0.8)
			_spread("vv_machine", clampi(int(s.area / 30.0), 2, 10), 0.8)
			_spread("mf_pallet", clampi(int(s.area / 40.0), 1, 10), 0.7)
	for _n in clampi(int(s.area / 30.0), 1, 6):
		_add("workbench")
		_add("shelving")
	_add_all([["toolchest", 1.0], ["bigbin", 1.0], ["mf_handtruck", 0.8], ["pd_booth", 0.6]])
	_hang("pd_shadowboard", 2, false)
	_hang("pd_rules", 1, false)
	_hang("wallclock", 1, false)
	_hang("extinguisher", 2, false)


## Pieces of a group out in a big room, anywhere they leave a way round them.
func _spread(group: String, many: int, gap: float, seat := "") -> void:
	var spots := _anywhere()
	var at := 0
	for q in many:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var side := (0 if s.box.size.x >= s.box.size.y else 3) if q % 2 == 0 else (2 if s.box.size.x >= s.box.size.y else 1)
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		while at < mini(spots.size(), 400):
			var r := Rect2(spots[at] - sz * 0.5, sz)
			at += 1
			if _clear(r.grow(gap)) and _way_past(r, d.has("lb")):
				var n := _put(d, size, _look(d), r, side)
				if seat != "":
					_seat_at(n, seat, 0.1)
				break


func _warehouse() -> void:
	_double_rows("shelving", 1.5)
	for _n in clampi(int(s.area / 9.0), 1, 14):
		if _add("shelving" if rng.randf() < 0.7 else "pd_suits") < 0:
			break
	_spread("mf_pallet", clampi(int(s.area / 40.0), 1, 14), 0.8)
	_spread("mf_boxes", clampi(int(s.area / 40.0), 1, 10), 0.6)
	_add_all([["mf_handtruck", 1.0], ["pd_foldtable", 0.7], ["pd_barricades", 0.5], ["bigbin", 0.8]])
	_hang("extinguisher", 1, false)


# ------------------------------------------------------------------ what towns have in the same building

func _town_counter() -> void:
	_desk_before(["frontdesk", "frontsmall"], 1.05)
	_seats(0.35)
	_add_all([["litrack", 1.0], ["odropbox", 0.7], ["vfile", 0.6], ["oplant", 0.8], ["otrash", 0.9], ["pd_flagmi", 0.6]])
	_hang("opicture", 2)
	_hang("wallclock", 1, false)


func _council() -> void:
	var w := _far_wall()
	if w.is_empty():
		return
	var d := _choose("pd_dais")
	var size := Cat.size(rng, d)
	size.x = clampf(float(w.t1) - float(w.t0) - 1.8, 2.4, 6.4)
	var t := (float(w.t0) + float(w.t1) - size.x) * 0.5
	var r := S.strip(w, t, t + size.x, 1.1, 1.1 + size.z)
	if _clear(r) and _way_past(r, true):
		_put(d, size, _look(d), r, w.side)
		var many := maxi(3, roundi(size.x / 0.85))
		var c := _choose("taskchair")
		var cs := Cat.size(rng, c)
		var look := _look(c)
		for q in many:
			var m := t + size.x * (q + 0.5) / many
			_seat(c, cs, look, S.strip(w, m - cs.x * 0.5, m + cs.x * 0.5, 0.35, 0.35 + cs.z), w.side, rng.randf_range(-0.3, 0.3))
	_hang_on(w, "opicture")
	_add("pd_flag", 1.0, "corner")
	_add("pd_flagmi", 1.0, "corner")
	_rows_before(w, "stackchair", 4.0, 0.95)
	_add_all([["lectern", 1.0], ["litrack", 0.6], ["ocooler", 0.4]])
	_hang("wallscreen", 1, false)
	_hang("opicture", 2)


func _fire_gear() -> void:
	for _n in clampi(int(s.area / 7.0), 1, 6):
		if _add("pd_gearlocker") < 0:
			break
	_add_all([["vv_compressor", 0.7], ["hp_oxygen", 0.8], ["shelving", 0.8], ["sideseat", 0.6], ["vv_reel", 0.6], ["pd_barricades", 0.4]])
	_hang("extinguisher", 1, false)


# ------------------------------------------------------------------ the cell blocks

static func _side_of(d: Vector2) -> int:
	if absf(d.y) > absf(d.x):
		return 0 if d.y > 0.0 else 2
	return 3 if d.x > 0.0 else 1


## One cell. u goes from the wall on the door's side to the other one, v from the back to the bars.
func _one_cell(c: Dictionary) -> void:
	var r: Rect2 = c.r
	var n: Vector2 = c.n
	var a: Vector2 = c.a
	var mid := r.get_center()
	var u := a if (c.at as Vector2 - mid).dot(a) < 0.0 else -a
	var wide := absf(r.size.dot(u))
	var deep := absf(r.size.dot(n))
	var o := mid - u * wide * 0.5 - n * deep * 0.5
	var single: bool = _e.part == "S" or _kind == "y" or rng.randf() < 0.35
	var bunk := Cat.design("pd_cot" if single else "pd_bunk")
	_stand(bunk, o, u, n, wide - 0.77, 0.02, -u, true)
	_stand(Cat.design("pd_combi"), o, u, n, 0.08, 0.0, n)
	if deep > 2.3:
		_stand(Cat.design("pd_celldesk"), o, u, n, 0.0, 0.74, u, true)
	if rng.randf() < 0.85:
		_stand(Cat.design("pd_cellshelf"), o, u, n, 0.0, 0.80, u, true, 1.52)
	_stand(Cat.design("pd_mirror"), o, u, n, 0.14, 0.0, n, false, 1.36)
	if rng.randf() < 0.6 and _e.part != "S":
		_stand(Cat.design("pd_photos"), o, u, n, wide - 0.012, 0.5, -u, true, 0.62 if not single else 0.95)
	elif rng.randf() < 0.25:
		_stand(Cat.design("pd_tally"), o, u, n, wide - 0.008, 0.6, -u, true, 0.55 if not single else 0.8)
	if deep > 2.6 and rng.randf() < 0.75:
		_stand(Cat.design("pd_tote"), o, u, n, wide - 0.44, 2.04, -u, true)


## Its near corner at (x, y) in the cell's own directions. turned: its width goes along v.
func _stand(d: Dictionary, o: Vector2, u: Vector2, v: Vector2, x: float, y: float, facing: Vector2, turned_ := false, high := 0.0) -> void:
	var size := Cat.size(rng, d)
	var sz := Vector2(size.x, size.z) if not turned_ else Vector2(size.z, size.x)
	var p := o + u * x + v * y
	var at := Rect2(p, Vector2.ZERO).expand(p + u * sz.x + v * sz.y)
	pieces.append({"d": d, "s": size, "l": _look(d), "at": at, "side": _side_of(facing), "y": high, "seed": rng.randi(), "turn": 0.0, "on": -1, "place": "Cell"})


## A piece of the hall between the cells: tables where there is room, things along bare walls.
func _hall_of_cells() -> void:
	var r: Rect2 = s.box
	var keep: Array = _e.keep.duplicate()
	var ring: PackedVector2Array = _e.ring
	var free := func(x: Rect2) -> bool:
		for p: Vector2 in [x.position, x.end, Vector2(x.position.x, x.end.y), Vector2(x.end.x, x.position.y), x.get_center()]:
			if not Geometry2D.is_point_in_polygon(p, ring):
				return false
		return not keep.any(func(k): return k.intersects(x))
	var put := func(d: Dictionary, c: Vector2, side: int, grow: float) -> bool:
		var size := Cat.size(rng, d)
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		var at := Rect2(c - sz * 0.5, sz)
		if not r.grow(0.01).encloses(at) or not free.call(at.grow(grow)):
			return false
		pieces.append({"d": d, "s": size, "l": _look(d), "at": at, "side": side, "y": 0.0, "seed": rng.randi(), "turn": 0.0, "on": -1, "place": "Cell block"})
		keep.append(at.grow(NARROW))
		return true
	var spots := []
	for j in int(r.size.y / 0.45):
		for i in int(r.size.x / 0.45):
			spots.append(r.position + Vector2(i + 0.5, j + 0.5) * 0.45)
	# (From the middle outwards.)
	var mid := r.get_center()
	spots.sort_custom(func(x, y): return x.distance_squared_to(mid) < y.distance_squared_to(mid))
	# Along the walls of the building where there are no cells.
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var way := (c - a).normalized()
		if minf(absf(way.x), absf(way.y)) > 0.02:
			continue
		var n := way.orthogonal()
		if not Geometry2D.is_point_in_polygon((a + c) * 0.5 + n * 0.5, ring):
			n = -n
		var t := 0.4
		var things := ["pd_phones", "pd_rules", "pd_tvbox", "bigbin", "pd_jugs", "pd_cuffbench", "mf_mop", "obook"]
		_shuffle(things)
		var k := 0
		while t < a.distance_to(c) - 1.0 and k < things.size():
			var d := Cat.choose(rng, things[k])
			var size := Cat.size(rng, d)
			var p := a + way * (t + size.x * 0.5) + n * (size.z * 0.5 + 0.02)
			var side := _side_of(n)
			var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
			var at := Rect2(p - sz * 0.5, sz)
			if r.has_point(p) and free.call(at) and t + size.x < a.distance_to(c) - 0.3 and not _near_window(ring, q, t, size.x, float(d.get("hang", 0.0)), size.y):
				pieces.append({"d": d, "s": size, "l": _look(d), "at": at, "side": side, "y": float(d.get("hang", 0.0)), "seed": rng.randi(), "turn": 0.0, "on": -1, "place": "Cell block"})
				keep.append(at.grow(0.3))
				t += size.x + rng.randf_range(0.5, 1.6)
				k += 1
			else:
				t += 0.6
	if _e.first:
		var d := Cat.design("pd_booth")
		for c: Vector2 in spots:
			if put.call(d, c, 0 if r.size.x > r.size.y else 3, 0.3):
				break
	if _e.part in ["S"]:
		for c: Vector2 in spots:
			if put.call(Cat.design("pd_restraint" if rng.randf() < 0.5 else "hp_medcart"), c, rng.randi() % 4, 0.2):
				break
		return
	var table := Cat.design("pd_daytable")
	var n := 0
	for c: Vector2 in spots:
		if n >= 5:
			break
		if put.call(table, c, 0, 0.05):
			n += 1


## (Windows in the hall's walls: things hang beside them.)
func _near_window(_ring: PackedVector2Array, _q: int, _t: float, _w: float, y: float, h: float) -> bool:
	return y + h > float(s.height) - 0.1
