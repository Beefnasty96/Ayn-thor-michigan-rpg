class_name MilitaryFurnish
extends FireFurnish
## Decides what stands where in a building of the armed forces, from the designs of FurnitureMilitary: bunks in rows with a footlocker each,
## racks of gear, the map table, aircraft in the middle of the hangars. The rooms are Military's and MilitaryRooms'; gyms, kitchens, clinics
## and chapels are furnished like those of schools and hospitals.

const ARMY_SAME := ["guest", "stackchair", "taskchair", "breaktable", "mf_stall", "mf_washstand", "toilet", "smalldesk", "olocker", "mb_wallocker"]
const ARMY_MUST := {"mb_office": "smalldesk", "mb_rest": "mf_stall", "mb_brief": "stackchair", "mb_supply": "shelving", "mb_arms": "mb_rifles", "mb_class": "stackchair", "mb_locker": "mb_wallocker", "mb_shower": "pd_shower",
	"mb_kitchen": "mf_grill", "mb_galley": "breaktable", "mb_day": "fs_recliner", "mb_ops": "pd_console", "mb_radio": "mb_radioset", "mb_gear": "mb_rucks", "mb_shop": "workbench", "mb_bunk": "mb_bunk", "mb_laundry": "washer",
	"mb_weights": "sc_dumbbells", "mb_medic": "hp_examtable", "mb_lab": "workbench", "mb_guard": "smalldesk", "mb_openbay": "mb_bunk", "mb_warehouse": "mb_crates", "mb_storage": "mb_crates", "mb_ammo": "mb_ammobox",
	"mb_messhall": "sc_lunch", "mb_exchange": "am_shelf", "mb_clubhall": "ho_bar", "mb_drill": "mb_colors", "mb_motor": "workbench"}
const ARMY_SET := ["mb_bunk", "mb_rack", "mb_cot", "mb_footlocker", "mb_wallocker", "mb_warthog", "mb_hawk", "mb_rescue", "mb_boat", "mb_maptable", "mb_sandtable", "mb_crates", "mb_pallet", "mb_bombs", "mb_jet", "mb_stand"]

const NOT_FIRE := {"fs_photos": "mb_command", "fs_patches": "mb_emblem", "fs_spot": "mb_slogan", "fs_hats": "mb_emblem", "fs_emblem": "mb_emblem", "fs_poster": "mb_slogan", "fs_callscreen": "mb_warning", "fs_lesson": "mb_slogan",
	"fs_runs": "mb_warning", "fs_notes": "mb_slogan", "sc_mascot": "mb_emblem", "sc_mascotsmall": "mb_emblem", "sc_posterteens": "mb_slogan", "sc_slogan": "mb_slogan"}

var _pupils := {}                  ## _site as the furniture of schools reads it


func _taste(e: Dictionary) -> Dictionary:
	_site = e.hosp
	_hosp = absi(int(_site.i))
	_colors = Military.colors(_site)
	_color = _colors[0]
	_ink = _colors[2]
	_low = false
	_old = false
	_pupils = _site.merged({"t": {"f": "Warthogs", "c": "Lifesavers", "n": "Anchors"}.get(String(_site.a), "Wolverines"), "tc": 0, "k": "h", "g": [9, 12]}, true)
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	var out := company(hash([_site.base, _site.x, "army"]), "office")
	var r := RandomNumberGenerator.new()
	r.seed = hash([_site.x, _site.y0])
	for group: String in ARMY_SAME:
		out.same[group] = Cat.choose(r, group).id
	out.cloth = Color([Color(0.22, 0.21, 0.18), Color(0.16, 0.16, 0.17), Color(0.28, 0.27, 0.20)][_hosp % 3], K.LEATHER / 255.0)
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	var id := String(d.id)
	if id.begins_with("sc_"):
		return {"title": "", "hue": _colors[0], "hue2": _colors[1], "theme": _hosp, "site": _pupils, "room": s.height}
	if id.begins_with("mb_"):
		return {"title": "", "hue": _colors[0], "hue2": _colors[1], "ink": _ink, "theme": _hosp, "site": _site, "room": s.height}
	if id.begins_with("pd_"):
		return {"title": "", "hue": _color, "theme": _hosp, "emblem": "PD_SEAL", "site": _site, "room": s.height}
	return super(d, own)


func _fixed(group: String) -> bool:
	return super(group) or group in ARMY_SET


func _stays(d: Dictionary) -> bool:
	return super(d) or ARMY_MUST.values().has(d.g[0]) or d.g[0] in ARMY_SET


## Rooms set out as those of a fire station have the army's things on the walls.
func _hang(group: String, count: int, over := true) -> void:
	super(NOT_FIRE.get(group, group), count, over)


func _fill(e: Dictionary) -> void:
	if not e.use in ["mb_hangar", "mb_boats"]:
		_blocked = _blocked + e.get("lanes", [])
	match String(e.use).trim_prefix("mb_"):
		"lobby": _army_lobby()
		"hall": _army_hall()
		"rest": _crew_restroom()
		"brief": _briefing()
		"supply": _supply()
		"arms": _arms_room()
		"class": _army_class()
		"locker": _army_lockers()
		"shower": _showers()
		"kitchen": _school_kitchen()
		"pantry": _pantry_room()
		"galley": _crew_kitchen()
		"day": _day_room()
		"ops": _operations()
		"radio": _radio_room()
		"gear": _field_gear()
		"shop": _army_shop()
		"bunk": _army_bunks()
		"laundry": _guest_laundry()
		"weights": _weight_room()
		"chaplain": _chaplain()
		"medwait": _wait_room()
		"medic": _exam()
		"pharm": _pharmacy()
		"guard": _guard_room()
		"lab": _test_lab()
		"store": _army_store()
		"drill": _drill_floor()
		"motor": _motor_bay()
		"hangar": _hangar(e.get("lanes", []))
		"boats": _boat_bay(e.get("lanes", []))
		"warehouse", "storage": _warehouse()
		"gym": _gymnasium()
		"messhall": _mess_hall()
		"chapel": _army_chapel()
		"exchange": _exchange()
		"ammo": _ammo_store()
		"openbay": _open_bay()
		"clubhall": _club()
		_: _army_office()
	var must: String = ARMY_MUST.get(e.use, "")
	if must == "mf_stall" and pieces.any(func(p): return "toilet" in p.d.g):
		return
	if must == "mb_bunk" and pieces.any(func(p): return p.d.k in ["mb_rack", "mb_cot"]):
		return
	if must != "" and not pieces.any(func(p): return must in p.d.g or p.d.k == must or (must == "breaktable" and p.d.k == "fs_table")):
		if _add(must, 1.0, "any", [], {}, 0.3) < 0 and _loose(must) < 0:
			_middle(must, 0.3)


## Pieces in rows over the whole floor with ways between them, each `chance` likely, from what `pick` gives.
func _stacks(pick: Callable, chance: float, way := 1.35, rim := 1.5, most := 60) -> int:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var n := 0
	var u := s.box.position[a] + rim
	while u < s.box.end[a] - rim - 0.6 and n < most:
		var v := s.box.position[1 - a] + rim
		var deep := 0.0
		while v < s.box.end[1 - a] - rim - 0.6 and n < most:
			var d := _choose(pick.call())
			var size := Cat.size(rng, d)
			var c := Vector2.ZERO
			c[a] = u + size.z * 0.5
			c[1 - a] = v + size.x * 0.5
			var sz := Vector2(size.z, size.x) if a == 0 else Vector2(size.x, size.z)
			var r := Rect2(c - sz * 0.5, sz)
			v += size.x + (0.12 if n % 3 != 2 else way)
			deep = maxf(deep, size.z)
			if rng.randf() < chance and s.holds(r) and _clear(r.grow(0.05)) and _way_past(r, d.has("lb")):
				_put(d, size, _look(d), r, 1 if a == 0 else 0)
				n += 1
		u += maxf(deep, 0.9) + way
	return n


func _signs(posters := 1) -> void:
	_hang("mb_slogan", posters, false)
	_hang("extinguisher", 1, false)
	_hang("wallclock", 1, false)


# ------------------------------------------------------------------ halls

## Where they fall in on the first weekend of a month. Kept free in the middle.
func _drill_floor() -> void:
	_add("mb_colors", 1.0, "middle", [], {}, 0.8)
	for _n in clampi(int(s.area / 130.0), 1, 4):
		_add("mb_crates", 0.8, "any", [], {}, 0.6)
	_add_all([["mb_tents", 0.8], ["mb_rucks", 0.7], ["sc_chairstack", 1.0], ["sc_chairstack", 0.7], ["bigbin", 1.0], ["mb_cans", 0.4], ["ocooler", 0.6], ["vending", 0.5], ["pd_front", 0.0], ["mb_uniform", 0.35]])
	if s.area > 110.0:
		_cots()
	if s.area > 300.0:
		_loose("mb_maptable")
		_loose("mb_sandtable")
	_hang("mb_emblem", 1, false)
	_hang("mb_name", 1, false)
	_hang("mb_command", 1, false)
	_signs(3)
	_hang("extinguisher", 1, false)


## Rows of cots for whoever sheltered here, at one end of the hall, with a footlocker at some. The other end stays free.
func _cots() -> void:
	var d := _choose("mb_cot")
	var size := Cat.size(rng, d)
	var a := 0 if s.box.size.x >= s.box.size.y else 1      # the hall is long this way, the cots lie across it
	var side := 0 if a == 0 else 1
	var most := clampi(int(s.area / 13.0), 6, 28)
	var step := Vector2(1.7, 2.9) if a == 0 else Vector2(2.9, 1.7)
	var sz := Vector2(size.x, size.z) if a == 0 else Vector2(size.z, size.x)
	var free := s.box.grow(-1.9)
	var ranks := clampi(int(free.size[1 - a] / 2.9), 1, 4)
	var from_far := rng.randf() < 0.5
	var edge := (s.box.size[1 - a] - ranks * 2.9 + 0.95) * 0.5
	var set_up := 0
	for i in int(free.size[a] * 0.62 / 1.7):
		for j in ranks:
			if set_up >= most:
				return
			var at := free.position
			at[a] += i * step[a] if not from_far else free.size[a] - sz[a] - i * step[a]
			at[1 - a] = s.box.position[1 - a] + edge + j * 2.9
			var r := Rect2(at, sz)
			if rng.randf() < 0.1 or not _clear(r.grow(0.1)) or not _way_past(r):
				continue
			var n := _put(d, size, _look(d), r, side)
			set_up += 1
			if rng.randf() < 0.3:
				_by(n, "mb_footlocker", 0.0, size.z * 0.5 + 0.26)


func _motor_bay() -> void:
	var big := s.area > 170.0
	_add("workbench", 1.0)
	_add_all([["toolchest", 1.0], ["vv_tirerack", 1.0], ["vv_oil", 0.9], ["mb_cans", 0.9], ["vv_compressor", 0.8], ["shelving", 0.9], ["workbench", 0.8], ["vv_reel", 0.7], ["toolchest", 0.6], ["mb_crates", 0.7], ["vv_shelf", 0.6],
		["bigbin", 1.0], ["vv_tirerack", 0.7 if big else 0.0], ["shelving", 0.8 if big else 0.0], ["workbench", 0.7 if big else 0.0], ["mb_cans", 0.6 if big else 0.0], ["fs_extinguishers", 0.5], ["fs_cones", 0.7], ["sc_mopsink", 0.4]])
	_hang("fs_toolboard", 2 if big else 1, false)
	_hang("mb_warning", 2, false)
	_hang("mb_emblem", 1 if rng.randf() < 0.5 else 0, false)
	_signs(2)
	_hang("extinguisher", 1, false)


## Something that flies, if it fits, with everything that keeps it flying round it.
func _hangar(lanes: Array) -> void:
	var had := []
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	for group: String in (["mb_rescue", "mb_rescue"] if _site.a == "c" else ["mb_warthog", "mb_hawk", "mb_hawk"] if _site.a == "f" else ["mb_hawk", "mb_hawk", "mb_hawk"]):
		if had.size() > 2 or had.size() > 0 and Firehouse.luck(_site, ["one", had.size()]) % 100 < 35:
			break
		if group == "mb_hawk" and _site.a == "f" and had.has("mb_warthog"):
			break
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var got := false
		for spot: float in [0.5, 0.25, 0.75, 0.33, 0.67, 0.15, 0.85]:
			for side: int in ([0, 3] if a == 1 else [3, 0]):
				var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
				var c := s.box.get_center()
				c[a] = s.box.position[a] + s.box.size[a] * spot
				var r := Rect2(c - sz * 0.5, sz)
				if s.holds(r) and not _blocked.any(func(b): return b.intersects(r)) and not _solids.any(func(b): return b.intersects(r.grow(0.9))) and _way_past(r):
					_put(d, size, _look(d), r, side)
					had.append(group)
					got = true
					break
			if got:
				break
	_blocked = _blocked + lanes
	if s.area > 150.0:
		_loose("mb_stand")
	if s.area > 200.0 and _site.a != "c":
		_loose("mb_jet")
		if _site.a == "f":
			_loose("mb_bombs")
	_add_all([["toolchest", 1.0], ["workbench", 1.0], ["toolchest", 0.9], ["shelving", 1.0], ["vv_compressor", 0.8], ["mb_crates", 0.8], ["fs_extinguishers", 1.0], ["vv_oil", 0.7], ["workbench", 0.8], ["shelving", 0.7], ["fs_cones", 0.8],
		["bigbin", 1.0], ["mb_helmets", 0.4], ["vv_reel", 0.6], ["toolchest", 0.7], ["mb_crates", 0.5]])
	_hang("fs_toolboard", 2, false)
	_hang("mb_warning", 3, false)
	_hang("mb_emblem", 1, false)
	_hang("mb_name", 1, false)
	_signs(2)
	_hang("extinguisher", 2, false)


func _boat_bay(lanes: Array) -> void:
	for _n in 2 if s.box.size.x > 11.0 and s.box.size.y > 11.0 else 1:
		if _middle("mb_boat", 0.6) < 0:
			break
	_blocked = _blocked + lanes
	for _n in clampi(int(s.area / 90.0), 0, 3):
		_loose("mb_buoy")
	_add_all([["mb_jackets", 1.0], ["workbench", 1.0], ["toolchest", 0.9], ["mb_jackets", 0.6], ["shelving", 0.9], ["mb_cans", 0.7], ["fs_rolls", 0.4], ["shelving", 0.6], ["vv_oil", 0.5], ["bigbin", 0.9], ["mb_crates", 0.5]])
	_hang("fs_toolboard", 1, false)
	_hang("mb_emblem", 1, false)
	_hang("mb_warning", 1, false)
	_signs(1)


func _warehouse() -> void:
	var kinds := ["mb_crates", "mb_pallet", "mb_crates", "shelving", "mb_tents", "mb_pallet", "mb_crates", "mb_cans"]
	if s.area > 34.0:
		_stacks(func(): return kinds[rng.randi() % kinds.size()], 0.72)
	for _n in clampi(int(s.area / 14.0), 2, 10):
		_add(["shelving", "mb_crates", "mb_tents", "mb_cans", "mb_ammobox", "mb_rucks"][rng.randi() % 6], 0.8, "any", [], {}, 0.6)
	_add_all([["bigbin", 0.6], ["toolchest", 0.3]])
	_hang("mb_warning", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1, false)


func _ammo_store() -> void:
	for _n in clampi(int(s.area / 9.0), 2, 9):
		_add("mb_ammobox", 1.0, "any", [], {}, 0.6)
	_stacks(func(): return "mb_crates" if rng.randf() < 0.75 or _site.a != "f" else "mb_bombs", 0.6, 1.4, 1.6, 24)
	_hang("mb_warning", 3, false)
	_hang("extinguisher", 2, false)


## Forty people in one room, as recruits remember it: bunks along both long walls, their heads to the wall, a footlocker at each foot.
func _open_bay() -> void:
	var d := _choose("mb_bunk")
	var size := Cat.size(rng, d)
	for w: Dictionary in s.walls:
		if float(w.t1) - float(w.t0) < 3.2:
			continue
		var t := float(w.t0) + 0.6
		while t + size.x < float(w.t1) - 0.5:
			var r := S.strip(w, t, t + size.x, 0.03, 0.03 + size.z)
			if s.holds(r) and _clear(r, r.grow(0.15)) and _way_past(r):
				var n := _put(d, size, _look(d), r, int(w.side))
				if rng.randf() < 0.9:
					_by(n, "mb_footlocker", 0.0, size.z * 0.5 + 0.26)
				if rng.randf() < 0.45 and _by(n, "mb_wallocker", size.x * 0.5 + 0.56, -size.z * 0.5 + 0.30) >= 0:
					t += 1.0
				t += size.x + 0.85
			else:
				t += 0.3
	_add_all([["bigbin", 1.0], ["mb_wallocker", 0.8], ["sideseat", 0.6], ["ocooler", 0.6], ["mb_rucks", 0.6]])
	_signs(2)
	_hang("mb_emblem", 1 if rng.randf() < 0.5 else 0, false)


func _mess_hall() -> void:
	_cafeteria()
	_hang("mb_emblem", 1, false)
	_hang("mb_slogan", 2, false)
	_add("mb_colors", 0.5)


func _army_chapel() -> void:
	_chapel()
	_add("mb_colors", 0.6, "corner")


## Everything a soldier needs, at the price of home.
func _exchange() -> void:
	_desk_before(["pd_front"], 1.0)
	_stacks(func(): return "am_shelf", 0.95, 1.5, 1.9, 24)
	for _n in clampi(int(s.area / 14.0), 1, 8):
		_add("am_shelf", 0.8)
	_add_all([["mb_uniform", 1.0], ["vending", 1.0], ["vending", 0.8], ["mb_uniform", 0.6], ["bigbin", 0.8]])
	_hang("mb_emblem", 1, false)
	_hang("mb_slogan", 1, false)
	_hang("wallclock", 1, false)


func _club() -> void:
	_bar_room()
	_piece(Cat.design("cl_foosball"))
	_add_all([["mb_uniform", 0.8], ["mb_colors", 0.7], ["pd_history", 0.7], ["trash", 0.8]])
	_hang("mb_emblem", 1, false)
	_hang("mb_name", 1, false)


# ------------------------------------------------------------------ rooms

func _army_lobby() -> void:
	_add("mb_colors", 0.8, "middle")
	_add("mb_uniform", 0.6, "corner")
	_add("pd_front" if s.area > 15.0 else "entry", 0.7, "any", [], {}, 0.8)
	_chair_row("guest", 3)
	_add_all([["pd_history", 0.6], ["ho_leaflets", 0.4], ["oplant", 0.4], ["ocooler", 0.3]])
	_hang("mb_name", 1, false)
	_hang("mb_emblem", 1, false)
	_hang("mb_command", 1, false)
	_signs(1)


func _army_hall() -> void:
	if minf(s.box.size.x, s.box.size.y) > 2.2:
		_add_all([["ocooler", 0.5], ["sideseat", 0.4], ["pd_history", 0.35], ["mb_uniform", 0.12]])
	_hang("mb_command", 1 if rng.randf() < 0.5 else 0, false)
	_hang("mb_slogan", clampi(int(s.area / 16.0), 1, 4), false)
	_hang("mb_emblem", 1 if rng.randf() < 0.45 else 0, false)
	_hang("extinguisher", 1, false)
	_hang("wallclock", 1 if rng.randf() < 0.4 else 0, false)


func _army_office() -> void:
	var n := _add("smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n)
	if s.area > 15.0:
		n = _add("smalldesk", 0.8)
		_seat_at(n, "taskchair")
		_things_on(n)
	_add_all([["vfile", 1.0], ["guest", 0.8], ["lateral", 0.6], ["obook", 0.5], ["osafe", 0.3], ["printstand", 0.3], ["mb_rucks", 0.12], ["otrash", 0.9]])
	_add("oplant", 0.2, "corner")
	_hang("mb_emblem", 1 if rng.randf() < 0.5 else 0, false)
	_hang("fs_district", 1 if rng.randf() < 0.3 else 0, false)
	_hang("mb_slogan", 1 if rng.randf() < 0.35 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)


func _briefing() -> void:
	_army_class()
	if s.area > 26.0:
		_loose("mb_sandtable")


## Chairs in rows before a screen.
func _army_class() -> void:
	var walls := s.walls.filter(func(w): return (w.windows as Array).is_empty())
	if walls.is_empty():
		walls = s.walls.duplicate()
	walls.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	for w: Dictionary in walls:
		if _rows(w, "stackchair", 2.3, 0.55, 0.9, 3 if s.area > 30.0 else 2, 0.8, 8, 0.7, 0.06) == 0:
			continue
		var m := (float(w.t0) + float(w.t1)) * 0.5
		_mount(w, m, "wallscreen", 1.15)
		_mount(w, m + 1.9, "mb_command" if rng.randf() < 0.4 else "fs_district", 1.1)
		break
	_add_all([["mb_uniform", 0.3], ["mb_helmets", 0.3], ["pd_dummy", 0.3], ["ocoffee", 0.6], ["obook", 0.5], ["pd_flag", 0.8], ["mb_crates", 0.3], ["otrash", 0.7]])
	_hang("mb_emblem", 1, false)
	_signs(1)


func _supply() -> void:
	for _n in clampi(int(s.area / 4.5), 2, 9):
		_add(["shelving", "mb_crates", "mb_rucks", "shelving", "mb_tents", "mb_helmets", "mb_cans"][rng.randi() % 7], 1.0, "any", [], {}, 0.55)
	if s.area > 45.0:
		_stacks(func(): return ["mb_crates", "mb_pallet", "shelving"][rng.randi() % 3], 0.6, 1.4, 1.6, 12)
	_add("smalldesk", 0.4)
	_hang("mb_warning", 1 if rng.randf() < 0.4 else 0, false)


## Behind a steel door. Most of the racks are empty: whoever could sign for a rifle did.
func _arms_room() -> void:
	for _n in clampi(int(s.area / 5.0), 1, 5):
		_add("mb_rifles", 1.0, "any", [], {}, 0.6)
	_add_all([["mb_ammobox", 1.0], ["workbench", 0.7], ["osafe", 0.6], ["mb_helmets", 0.7], ["mb_ammobox", 0.4], ["mb_crates", 0.5]])
	_hang("mb_warning", 2, false)
	_hang("mb_slogan", 1, false)


func _field_gear() -> void:
	var boats: bool = _site.a == "c"
	for _n in clampi(int(s.area / 6.0), 1, 5):
		_add(["mb_jackets", "mb_jackets", "mb_helmets"][rng.randi() % 3] if boats else ["mb_rucks", "mb_helmets", "mb_rucks"][_n % 3], 1.0, "any", [], {}, 0.55)
	_add_all([["mb_wallocker", 0.9], ["sideseat", 0.8], ["mb_crates", 0.6], ["mb_wallocker", 0.6], ["mb_tents", 0.0 if boats else 0.5], ["bigbin", 0.5]])
	_hang("mb_slogan", 1, false)


func _army_lockers() -> void:
	_wall_row("mb_wallocker", 0.8, [], 0.85)
	_add_all([["sideseat", 1.0], ["bigbin", 0.8], ["hp_hamper", 0.7], ["mb_rucks", 0.4], ["mb_footlocker", 0.5]])
	_hang("mf_mirror", 1, false)
	_hang("mb_slogan", 1, false)


func _army_bunks() -> void:
	var two := Firehouse.luck(_site, "bunks") % 100 < 60 and s.height > 2.5
	for _q in clampi(int(s.area / 5.4), 1, 8):
		if _add("mb_bunk" if two else "mb_rack", 1.0, "any", [], {}, 0.4) < 0:
			break
	for p: Dictionary in pieces.duplicate():
		if p.d.k in ["mb_bunk", "mb_rack"]:
			var n := pieces.find(p)
			if rng.randf() < 0.75 and _by(n, "mb_footlocker", 0.0, float(p.s.z) * 0.5 + 0.26) < 0:
				_next_to(n, "mb_footlocker", 0.05, 0.02)
	_add_all([["mb_wallocker", 1.0], ["mb_wallocker", 0.9], ["mb_wallocker", 0.6 if s.area > 16.0 else 0.0], ["smalldesk", 0.35], ["stackchair", 0.6], ["otrash", 0.5]])
	_hang("mb_slogan", 1 if rng.randf() < 0.4 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)


## Screens on one wall, desks that look at them, the map in the middle.
func _operations() -> void:
	if s.area > 22.0:
		_middle("mb_maptable", 0.75)
	for _n in clampi(int(s.area / 11.0), 1, 5):
		var n := _add("pd_console", 1.0, "any", [], {}, 0.8)
		if n < 0:
			break
		_seat_at(n, "taskchair")
	_add_all([["mb_radioset", 0.9], ["vfile", 0.8], ["osafe", 0.5], ["printstand", 0.7], ["ocoffee", 0.7], ["otrash", 1.0]])
	_hang("pd_wallscreens", 2 if s.area > 30.0 else 1, false)
	_hang("fs_district", 1, false)
	_hang("pd_radios", 1, false)
	_hang("wallclock", 3 if s.area > 24.0 else 1, false)
	_hang("mb_warning", 1, false)
	_hang("mb_emblem", 1, false)


func _radio_room() -> void:
	for _n in clampi(int(s.area / 9.0), 1, 3):
		var n := _add("mb_radioset", 1.0, "any", [], {}, 0.75)
		_seat_at(n, "taskchair")
	_add_all([["smalldesk", 0.7], ["vfile", 0.6], ["shelving", 0.5], ["osafe", 0.4], ["otrash", 0.6]])
	_hang("pd_radios", 1, false)
	_hang("fs_district", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wallclock", 2, false)


func _army_shop() -> void:
	_station_shop()
	_add("mb_crates", 0.5)
	_hang("mb_slogan", 1, false)


func _army_store() -> void:
	match rng.randi() % 3:
		0: _add_all([["janitor", 1.0], ["shelving", 1.0], ["mf_mop", 0.9], ["sc_mopsink", 0.7], ["supplyshelf", 0.6]])
		1: _add_all([["shelving", 1.0], ["mb_crates", 0.9], ["mb_tents", 0.6], ["shelving", 0.7]])
		_: _add_all([["supplyshelf", 1.0], ["vfile", 0.8], ["shelving", 0.8], ["mb_crates", 0.5]])


func _chaplain() -> void:
	_army_office()
	_sitting("osofasmall")
	_hang("picture", 1)


func _guard_room() -> void:
	var n := _add("pd_console" if s.area > 11.0 else "smalldesk", 1.0, "any", [], {}, 0.6)
	_seat_at(n, "taskchair")
	_add("smalldesk", 0.5)
	_add_all([["olocker", 0.7], ["mb_helmets", 0.4], ["mb_rifles", 0.4], ["guest", 0.6], ["ocoffee", 0.6], ["otrash", 0.8]])
	_hang("pd_wallscreens", 1, false)
	_hang("pd_radios", 1, false)
	_hang("mb_warning", 1, false)
	_hang("wallclock", 1, false)


## Where trucks are thought up: benches, machines, half of one on a stand.
func _test_lab() -> void:
	for _n in clampi(int(s.area / 14.0), 1, 5):
		_add("workbench", 1.0)
	_add_all([["toolchest", 1.0], ["vv_machine", 0.8], ["pd_console", 0.8], ["shelving", 1.0], ["vv_compressor", 0.6], ["smalldesk", 0.7], ["mb_radioset", 0.4], ["toolchest", 0.5], ["bigbin", 0.7]])
	if s.area > 40.0:
		_loose("mb_jet")
	_hang("fs_toolboard", 1, false)
	_hang("mb_warning", 2, false)
	_signs(1)
