class_name FireFurnish
extends HotelFurnish
## Decides what stands where in a fire station, from the designs of FurnitureFire: turnout gear, hoses and air bottles along the
## walls of the hall with the engines, the long table and the row of recliners where the crew lives, bunks upstairs. The rooms are
## FireRooms'; how a room is filled and checked is HomeFurnish's. Police stations with engines get the same hall.

const FIRE_SAME := ["guest", "stackchair", "taskchair", "breaktable", "mf_stall", "mf_washstand", "toilet", "smalldesk", "olocker"]
const FIRE_MUST := {"fs_bay": "fs_gear", "fs_gear": "fs_gear", "fs_kitchen": "breaktable", "fs_day": "fs_recliner", "fs_bunk": "fs_bunk", "fs_shower": "pd_shower", "fs_rest": "mf_stall", "fs_watch": "smalldesk",
	"fs_gym": "sc_dumbbells", "fs_air": "fs_fill", "fs_hose": "fs_drying", "fs_laundry": "washer", "fs_shop": "workbench", "fs_class": "stackchair"}
const FIRE_SET := ["fs_gear", "fs_packs", "fs_fill", "fs_hoses", "fs_rolls", "fs_drying", "fs_pole", "fs_table", "fs_tableshort", "fs_bunk", "fs_recliner", "fs_handcart", "fs_bell", "fs_extractor"]


var _folding := {}                  ## how its folding chairs look: all alike


func _taste(e: Dictionary) -> Dictionary:
	_site = e.hosp
	_hosp = int(_site.i)
	var c: Color = CarCatalog.COLORS[Firehouse.paint(_site)]
	_colors = [c, Color(0.90, 0.88, 0.82), Color(0.90, 0.88, 0.82)]
	_color = c
	_ink = Color(0.92, 0.90, 0.84)
	_low = false
	_old = false
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	var out := company(hash([_site.x, "fire"]), "office")
	var r := RandomNumberGenerator.new()
	r.seed = hash([_site.x, _site.y0])
	for group: String in FIRE_SAME:
		out.same[group] = Cat.choose(r, group).id
	out.cloth = Color([Color(0.30, 0.20, 0.14), Color(0.16, 0.16, 0.17), Color(0.40, 0.13, 0.11)][_hosp % 3], K.LEATHER / 255.0)
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	var id := String(d.id)
	if id.begins_with("fs_") or id.begins_with("sc_") or id.begins_with("ho_"):
		return {"title": "", "hue": _color, "hue2": _colors[1], "ink": _ink, "theme": _hosp, "site": _site, "room": s.height}
	if id.begins_with("pd_"):
		return {"title": "", "hue": _color, "theme": _hosp, "emblem": "FD_BADGE", "site": _site, "room": s.height}
	if (d.g as Array).has("stackchair"):
		if not _folding.has(id):
			_folding[id] = super(d, own).merged({"shells": [["blue_plastic", "grey_plastic", "black_plastic", "red_plastic", "beige_plastic"][absi(_hosp) % 5]]}, true)
		return _folding[id]
	return super(d, own)


func _fixed(group: String) -> bool:
	return super(group) or group in FIRE_SET


func _stays(d: Dictionary) -> bool:
	return super(d) or FIRE_MUST.values().has(d.g[0]) or d.g[0] in FIRE_SET


func _fill(e: Dictionary) -> void:
	match String(e.use).trim_prefix("fs_"):
		"bay": _bay(e)
		"lobby": _station_lobby()
		"hall": _station_hall()
		"watch": _watch_room()
		"rest": _crew_restroom()
		"office": _chief()
		"kitchen": _crew_kitchen()
		"day": _day_room()
		"laundry": _station_laundry()
		"gear": _gear_room()
		"air": _air_room()
		"shop": _station_shop()
		"bunk": _bunks()
		"shower": _showers()
		"gym": _station_gym()
		"class": _classroom_()
		"meeting": _station_meeting()
		"hose": _hose_tower()
		"store": _station_store()
		_: _chief()
	var must: String = FIRE_MUST.get(e.use, "")
	if must == "mf_stall" and pieces.any(func(p): return "toilet" in p.d.g):
		return
	if must != "" and not pieces.any(func(p): return must in p.d.g or p.d.k == must or (must == "breaktable" and p.d.k == "fs_table")):
		if _add(must, 1.0, "any", [], {}, 0.3) < 0 and _loose(must) < 0:
			_middle(must, 0.3)


# ------------------------------------------------------------------ the hall

## Nothing stands where an engine drives. Gear along the walls, best on the one they back up to.
func _bay(e: Dictionary) -> void:
	_blocked = _blocked + e.get("lanes", [])
	if e.get("over", false) and s.height > 3.0:
		_pole()
	var walls := _shuffle(s.walls.duplicate())
	walls.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	var racks := clampi(int(s.area / 45.0), 2, 8)
	for _n in racks:
		if _add("fs_gear", 1.0, "any", walls, {}, 0.5) < 0:
			break
	var big := s.area > 170.0
	_add_all([["fs_packs", 1.0], ["fs_hoses", 1.0], ["fs_irons", 0.0], ["workbench", 0.9], ["fs_bottles", 0.7], ["fs_extinguishers", 0.7], ["fs_rolls", 0.8], ["fs_medbags", 0.7], ["toolchest", 0.6], ["vv_compressor", 0.6],
		["fs_extractor", 0.5], ["fs_foam", 0.6], ["fs_cones", 0.7], ["vv_reel", 0.6], ["bigbin", 0.9], ["shelving", 0.8], ["sc_mopsink", 0.4], ["fs_dryer", 0.4 if big else 0.1], ["fs_hoses", 0.6 if big else 0.0],
		["shelving", 0.7 if big else 0.0], ["fs_packs", 0.5 if big else 0.0], ["fs_handcart", 0.15 if big else 0.0], ["fs_dogbed", 0.12], ["ocooler", 0.4]])
	_hang("fs_irons", 2 if big else 1, false)
	_hang("fs_ladders", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_callscreen", 1, false)
	_hang("fs_district", 1, false)
	_hang("fs_board", 1, false)
	_hang("fs_toolboard", 1 if rng.randf() < 0.7 else 0, false)
	_hang("fs_days", 1 if rng.randf() < 0.7 else 0, false)
	_hang("fs_emblem", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 2, false)
	_hang("wallclock", 1, false)
	_hang("fs_poster", 1 if rng.randf() < 0.5 else 0, false)


## Where it lands there must be room all round.
func _pole() -> void:
	var d := _choose("fs_pole")
	var size := Cat.size(rng, d)
	for c: Vector2 in _anywhere():
		var r := Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
		if _clear(r.grow(0.25)) and _way_past(r):
			_put(d, size, _look(d), r, 0)
			return


func _gear_room() -> void:
	for _n in clampi(int(s.area / 5.5), 1, 7):
		if _add("fs_gear", 1.0, "any", [], {}, 0.55) < 0 and _add("fs_gearshort", 1.0, "any", [], {}, 0.4) < 0:
			break
	_add_all([["fs_packs", 0.7], ["fs_extractor", 0.6], ["fs_dryer", 0.5], ["sideseat", 0.8], ["fs_bottles", 0.3], ["bigbin", 0.5]])
	_hang("fs_board", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_poster", 1 if rng.randf() < 0.4 else 0, false)


func _air_room() -> void:
	_add("fs_fill", 1.0, "any", [], {}, 0.6)
	_add_all([["fs_bottles", 1.0], ["fs_packs", 1.0], ["fs_bottles", 0.7], ["fs_packs", 0.5], ["workbench", 0.5], ["fs_extinguishers", 0.4]])
	_hang("fs_placards", 0)
	_hang("wallclock", 1 if rng.randf() < 0.4 else 0, false)


func _station_shop() -> void:
	_add("workbench", 1.0)
	_add_all([["toolchest", 1.0], ["shelving", 1.0], ["fs_hoses", 0.8], ["fs_extinguishers", 0.8], ["vv_compressor", 0.6], ["workbench", 0.5], ["fs_foam", 0.6], ["shelving", 0.6], ["fs_cones", 0.6], ["bigbin", 0.7]])
	_hang("fs_toolboard", 1, false)
	_hang("fs_irons", 1, false)
	_hang("extinguisher", 1, false)


func _hose_tower() -> void:
	for _n in clampi(int(s.area / 5.0), 1, 4):
		_add("fs_drying", 1.0, "any", [], {}, 0.4)
	_add_all([["fs_rolls", 1.0], ["fs_hoses", 1.0], ["fs_rolls", 0.5]])


func _station_store() -> void:
	match rng.randi() % 4:
		0: _add_all([["fs_medbags", 1.0], ["shelving", 1.0], ["fs_medbags", 0.6], ["hp_oxygen", 0.8]])
		1: _add_all([["fs_hoses", 1.0], ["fs_foam", 0.9], ["fs_rolls", 0.7], ["fs_cones", 0.8]])
		2: _add_all([["janitor", 1.0], ["shelving", 1.0], ["mf_mop", 0.9], ["sc_mopsink", 0.7], ["supplyshelf", 0.6]])
		_: _add_all([["shelving", 1.0], ["supplyshelf", 1.0], ["vfile", 0.7], ["shelving", 0.8]])
	_add("shelving", 0.5)


# ------------------------------------------------------------------ for visitors

## The antique in the middle, the bell, what children take home.
func _station_lobby() -> void:
	if s.area > 24.0 and rng.randf() < 0.55:
		_add("fs_handcart", 1.0, "any", [], {}, 0.7)
	_add("fs_bell", 0.5, "corner")
	_add("pd_front" if s.area > 15.0 and rng.randf() < 0.45 else "entry", 0.7, "any", [], {}, 0.8)
	_chair_row("guest", 3)
	_add_all([["pd_history", 0.7], ["fs_chili", 0.45], ["fs_hydrant", 0.45], ["ho_leaflets", 0.5], ["oplant", 0.6]])
	_hang("fs_name", 1, false)
	_hang("fs_emblem", 1, false)
	_hang("fs_photos", 1, false)
	_hang("fs_hats", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_callbox", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_patches", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_public", clampi(int(s.area / 8.0), 1, 3), false)
	_hang("wallclock", 1, false)
	_hang("extinguisher", 1, false)


func _station_hall() -> void:
	var wide := minf(s.box.size.x, s.box.size.y)
	if wide > 2.2:
		_add_all([["olocker", 0.5], ["pd_history", 0.5], ["sideseat", 0.4], ["ocooler", 0.5]])
	_hang("fs_photos", clampi(int(s.area / 22.0), 1, 3), false)
	_hang("fs_callbox", 1 if rng.randf() < 0.4 else 0, false)
	_hang("fs_emblem", 1 if rng.randf() < 0.5 else 0, false)
	_hang("fs_patches", 1 if rng.randf() < 0.35 else 0, false)
	_hang("fs_poster", clampi(int(s.area / 14.0), 1, 4), false)
	_hang("extinguisher", 1, false)


## Where the calls come in.
func _watch_room() -> void:
	var n := -1
	if s.area > 11.0 and rng.randf() < 0.6:
		n = _add("pd_console", 1.0, "any", [], {}, 0.8)
	if n < 0:
		n = _add("smalldesk", 1.0)
		_things_on(n)
	_seat_at(n, "taskchair")
	_add_all([["vfile", 0.8], ["printstand", 0.6], ["guest", 0.6], ["otrash", 0.9]])
	_hang("pd_radios", 1, false)
	_hang("fs_district", 1, false)
	_hang("fs_callscreen", 1, false)
	_hang("fs_runs", 1 if rng.randf() < 0.8 else 0, false)
	_hang("wallclock", 1, false)


func _chief() -> void:
	var n := _add("desk" if s.area > 11.0 and Cat.in_group("desk").size() > 0 and rng.randf() < 0.0 else "smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n)
	_add_all([["guest", 0.8], ["vfile", 0.9], ["obook", 0.8], ["lateral", 0.5], ["fs_chili", 0.12], ["otrash", 0.9]])
	_add("oplant", 0.4, "corner")
	_hang("fs_emblem", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_photos", 1 if rng.randf() < 0.7 else 0, false)
	_hang("fs_hats", 1 if rng.randf() < 0.35 else 0, false)
	_hang("fs_runs", 1 if rng.randf() < 0.4 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)


# ------------------------------------------------------------------ where the crew lives

func _crew_kitchen() -> void:
	_fitted(clampf(s.area * 0.26, 2.6, 6.0))
	var n := 0
	if s.area > 20.0:
		n = _tables("fs_table", "stackchair", clampi(int(s.area / 26.0), 1, 3), 0.55)
	if n == 0:
		n = _tables("fs_tableshort", "stackchair", 1, 0.5)
	if n == 0:
		_tables("breaktable", "stackchair", 1, 0.45)
	_add_all([["fridge", 0.8], ["pantry", 0.7], ["trash", 1.0], ["vending", 0.25], ["ocoffee", 0.5], ["fs_dogbed", 0.2]])
	_hang("fs_chores", 1, false)
	_hang("fs_notes", 1, false)
	_hang("fs_callscreen", 1 if rng.randf() < 0.5 else 0, false)
	_hang("fs_spot", 1 if rng.randf() < 0.35 else 0, false)
	_hang("wallclock", 1, false)


## Recliners side by side, all looking at the same television.
func _day_room() -> void:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	var screen := {}
	for w: Dictionary in walls:
		var other := (int(w.side) + 2) % 4
		var deep: float = s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
		if deep < 2.9 or not (w.windows as Array).is_empty():
			continue
		var d := _choose("fs_recliner")
		var size := Cat.size(rng, d)
		var n := clampi(int((float(w.t1) - float(w.t0) - 0.9) / (size.x + 0.10)), 0, 4)
		if n == 0:
			continue
		var mid := (float(w.t0) + float(w.t1)) * 0.5
		var had := 0
		for row in (2 if deep > 5.6 else 1):
			var z := clampf(deep - 0.12 - size.z - row * 1.75, 1.3, 4.6 - row * 1.75)
			for q in n:
				var t := mid + (q - n * 0.5) * (size.x + 0.10) + 0.05
				var r := S.strip(w, t, t + size.x, z, z + size.z)
				if s.holds(r) and _clear(r) and _way_past(r):
					_put(d, size, _look(d), r, other)
					had += 1
		if had > 0:
			screen = w
			if _mount(w, mid, "wallscreen", 1.15) < 0:
				_add("tv", 1.0, "middle", [w], {}, 0.4)
			break
	if screen.is_empty():
		_add("fs_recliner", 1.0, "corner")
		_add("fs_recliner", 1.0, "any")
		_hang("wallscreen", 1)
	_add_all([["obook", 0.6], ["endtable", 0.7], ["cl_foosball", 0.0], ["fs_dogbed", 0.5], ["fs_chili", 0.5], ["fs_tableshort", 0.0], ["vending", 0.3], ["otrash", 0.7]])
	_hang("fs_photos", 1, false)
	_hang("fs_patches", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_spot", 1 if rng.randf() < 0.5 else 0, false)
	_hang("fs_callscreen", 1 if rng.randf() < 0.4 else 0, false)
	_hang("wallclock", 1, false)


func _bunks() -> void:
	var n := clampi(int(s.area / 5.2), 1, 8)
	for _q in n:
		if _add("fs_bunk", 1.0, "any", [], {}, 0.4) < 0:
			break
	for p: Dictionary in pieces.duplicate():
		if p.d.k == "fs_bunk":
			_next_to(pieces.find(p), "nightstand", 0.05, 0.02, 0.75)
	_add_all([["fs_lockers", 1.0], ["fs_lockers", 0.7 if s.area > 16.0 else 0.2], ["stackchair", 0.6], ["otrash", 0.5]])
	_hang("fs_callscreen", 1 if rng.randf() < 0.25 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.6 else 0, false)
	_hang("fs_poster", 1 if rng.randf() < 0.35 else 0, false)


## Where no stall fits there is a toilet in the open, as at home.
func _crew_restroom() -> void:
	if s.area < 6.5 or minf(s.box.size.x, s.box.size.y) < 1.9:
		_add("toilet", 1.0, "corner")
		_add("mf_washstand", 1.0)
		_add_all([["mf_restbin", 0.9]])
		return
	_guests_restroom()
	if not pieces.any(func(p): return p.d.g[0] == "mf_stall"):
		_add("toilet", 1.0, "corner")


func _showers() -> void:
	for _n in clampi(int(s.area / 6.0), 1, 4):
		_add("pd_shower", 1.0, "corner")
	var stall := _look(_choose("mf_stall"))          # all of them alike
	for _n in clampi(int(s.area / 9.0), 1, 3):
		_add("mf_stall", 1.0, "corner", [], stall)
	for _n in clampi(int(s.area / 8.0), 1, 3):
		var k := _add("mf_washstand", 1.0)
		if k < 0:
			k = _add("mf_handsink", 1.0)
		if k >= 0 and pieces[k].has("wall"):
			_over(pieces[k].wall, float(pieces[k].t) + float(pieces[k].s.x) * 0.5, "mf_mirror", 0.0)
	_add_all([["fs_lockers", 0.8 if s.area > 12.0 else 0.0], ["sideseat", 0.6], ["mf_restbin", 0.9], ["hp_hamper", 0.6]])


func _station_gym() -> void:
	_fitness()
	if s.area > 22.0:
		_add("pd_powerrack", 1.0, "any", [], {}, 0.5)
	_piece(Cat.design("cl_bag"))
	_hang("fs_poster", 1 if rng.randf() < 0.5 else 0, false)


func _station_laundry() -> void:
	_add("washer", 1.0)
	_add("washer", 0.8)
	_add_all([["fs_extractor", 0.7], ["fs_dryer", 0.4], ["hp_linenshelf", 0.8], ["hp_hamper", 0.7], ["mf_mop", 0.5]])


## Chairs in rows before a screen: classes for the crew on Mondays, for the town at other times.
func _classroom_() -> void:
	var walls := s.walls.filter(func(w): return (w.windows as Array).is_empty())
	if walls.is_empty():
		walls = s.walls.duplicate()
	walls.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	for w: Dictionary in walls:
		if _rows(w, "stackchair", 2.3, 0.55, 0.9, 3 if s.area > 30.0 else 2, 0.8, 8, 0.7, 0.06) == 0:
			continue
		var m := (float(w.t0) + float(w.t1)) * 0.5
		_mount(w, m, "wallscreen", 1.15)
		_mount(w, m - 1.7, "fs_lesson", 1.15)
		_mount(w, m + 1.7, "fs_lesson", 1.15)
		break
	_add_all([["pd_dummy", 0.7], ["pd_dummy", 0.4], ["fs_extinguishers", 0.6], ["ocoffee", 0.6], ["obook", 0.5], ["pd_flag", 0.7], ["fs_packs", 0.4], ["otrash", 0.7]])
	_hang("fs_knots", 1, false)
	_hang("fs_lesson", 2, false)
	_hang("fs_scope", 1 if rng.randf() < 0.5 else 0, false)
	_hang("wallclock", 1, false)


func _station_meeting() -> void:
	_meeting()
	_add("pd_flag", 0.6, "corner")
	_hang("fs_emblem", 1, false)
	_hang("fs_photos", 1, false)
	_hang("fs_runs", 1 if rng.randf() < 0.4 else 0, false)
