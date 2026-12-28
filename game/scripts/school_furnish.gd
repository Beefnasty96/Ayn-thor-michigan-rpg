class_name SchoolFurnish
extends HospitalFurnish
## Decides what stands where in a school, from the designs of FurnitureSchool: desks in rows before a board, lockers down the
## corridors, stacks in the library, a court with its hoops and bleachers. The rooms are SchoolRooms'; how a room is filled
## and checked is HomeFurnish's, the restrooms' stalls and the kitchen are McFatFurnish's.

const SCHOOL_SAME := ["sc_deskteen", "sc_lockers", "sc_stack", "breaktable", "stackchair", "guest", "taskchair", "mf_stall", "mf_washstand", "sc_lunch"]
const SCHOOL_MUST := {"sc_lobby": "sc_waitbench", "sc_office": "sc_counter", "sc_nurse": "sc_cot", "sc_boys": "mf_stall", "sc_girls": "mf_stall", "sc_cafe": "sc_lunch", "sc_kitchen": "mf_grill", "sc_library": "sc_bookwall",
	"sc_lockers": "sc_lockersbox", "sc_art": "sc_arttable", "sc_music": "sc_musicchair", "sc_band": "sc_musicchair", "sc_computer": "sc_pctable", "sc_science": "sc_labtable", "sc_shop": "sc_bench", "sc_homeec": "sc_kitchenette",
	"sc_weights": "sc_rack", "sc_auto": "sc_shopcar", "sc_salon": "ml_salonchair", "sc_nursing": "hp_bed", "sc_weld": "sc_weldbooth", "sc_kinder": "sc_kidtable", "sc_therapy": "hp_mattable", "sc_sensory": "sc_bubbles",
	"sc_store": "sc_supplies", "sc_janitor": "sc_janitorshelf", "sc_class1": "sc_teacherdesk", "sc_class2": "sc_teacherdesk", "sc_class3": "sc_teacherdesk", "sc_class4": "sc_teacherdesk"}
## Pieces that were set out with care: no use looking for another place.
const SET_OUT := ["sc_deskteen", "sc_deskkid", "sc_deskold", "sc_deskduo", "sc_pod", "sc_labtable", "sc_lunch", "sc_lunchround", "sc_seats", "sc_stage", "sc_court", "sc_hoop", "sc_pool", "sc_bleachers", "sc_bleachershut", "sc_volley",
	"sc_musicchair", "sc_podium", "sc_stack", "sc_stacklow", "sc_scoreboard", "sc_banner", "sc_mascot", "sc_name", "sc_circ", "sc_counter", "sc_strip", "sc_demobench"]

var _site := {}
var _colors: Array = []
var _low := false                 ## elementary school
var _old := false


func _taste(e: Dictionary) -> Dictionary:
	_site = e.hosp
	_hosp = int(_site.i)
	_colors = Schools.colors(_site)
	_color = _colors[0]
	_low = _site.k == "e" or (int(_site.g[1]) <= 6)
	_old = Schools.is_old(_site)
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	var out := company(hash([_hosp, "school"]), "school")
	var r := RandomNumberGenerator.new()
	r.seed = _hosp
	for group: String in SCHOOL_SAME:
		out.same[group] = Cat.choose(r, group).id
	out.cloth = Color(_color.darkened(0.1), K.TWEED / 255.0)
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	var id := String(d.id)
	if id.begins_with("hp_"):
		return {"title": "", "hue": _color, "theme": _hosp}
	if not id.begins_with("sc_"):
		return super(d, own)
	return {"title": "", "hue": _colors[0], "hue2": _colors[1], "theme": _hosp, "site": _site, "room": s.height}


func _fixed(group: String) -> bool:
	return super(group) or group in SET_OUT


func _stays(d: Dictionary) -> bool:
	return super(d) or SCHOOL_MUST.values().has(d.g[0]) or d.g[0] in ["sc_stage", "sc_bleachers", "sc_pool", "sc_seats"]


func _fill(e: Dictionary) -> void:
	match String(e.use).trim_prefix("sc_"):
		"lobby": _entrance()
		"hall": _school_corridor()
		"office": _school_office()
		"nurse": _nurse()
		"boys": _school_restroom(true)
		"girls": _school_restroom(false)
		"cafe": _cafeteria()
		"kitchen": _school_kitchen()
		"library": _library()
		"lockers": _locker_room()
		"art": _art_room()
		"music": _music_room(false)
		"band": _music_room(true)
		"computer": _computer_lab()
		"lounge": _teachers_lounge()
		"science": _science_room()
		"shop": _wood_shop()
		"homeec": _home_economics()
		"weights": _weight_room()
		"auto": _auto_shop()
		"salon": _salon()
		"nursing": _nursing_class()
		"weld": _weld_shop()
		"kinder": _kindergarten()
		"therapy": _school_therapy()
		"sensory": _quiet_room()
		"store": _school_store()
		"janitor": _janitor()
		"group": _group_room()
		"class1": _low_class(false)
		"class2": _low_class(true)
		"class3": _class(e, false)
		"class4": _class(e, true)
		"gym": _gymnasium()
		"aud": _auditorium()
		"pool": _swimming()
		"stage": _backstage()
		_: _cupboard("storage")
	var must: String = SCHOOL_MUST.get(e.use, "")
	if must != "" and not pieces.any(func(p): return must in p.d.g):
		if _add(must, 1.0, "any", [], {}, 0.3) < 0:
			_middle(must, 0.35)


# ------------------------------------------------------------------ helpers

## Puts down a list of [design, size, rect, side, turn]: all of them if one still gets everywhere, else as many as go.
func _set_out(list: Array) -> int:
	list = list.filter(func(q): return _clear(_turned(q[2], q[4])))
	if list.is_empty():
		return 0
	var rects := list.map(func(q): return _turned(q[2], q[4]))
	var search := []
	for q: Array in list:
		if q[0].has("lb"):
			search.append(_turned(q[2], q[4]))
	if s.reach.is_open(_solids + rects, _must + search, _open):
		for q: Array in list:
			_put(q[0], q[1], _look(q[0]), q[2], q[3], 0.0, -1, q[4])
		return list.size()
	if list.size() == 1:
		return 0
	return _set_out(list.slice(0, list.size() / 2)) + _set_out(list.slice(list.size() / 2))


## Rows of a piece before wall w, facing it: from `first` meters off, `gap` between rows, `aisle` between columns, `pair` of
## them side by side. Leaves `behind` at the back.
func _rows(w: Dictionary, group: String, first: float, gap: float, aisle: float, pair := 1, behind := 0.85, most := 99, edge := 0.80, spin := 0.0) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var deep: float = s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
	var wide := float(w.t1) - float(w.t0) - 2.0 * edge
	var one := size.x * pair + 0.02 * (pair - 1)
	var cols := int((wide + aisle) / (one + aisle))
	var rows := mini(int((deep - first - behind + gap) / (size.z + gap)), most)
	if cols < 1 or rows < 1:
		return 0
	var from := (float(w.t0) + float(w.t1) - cols * one - (cols - 1) * aisle) * 0.5
	var list := []
	for r in rows:
		for c in cols:
			for q in pair:
				var t := from + c * (one + aisle) + q * (size.x + 0.02)
				var z := first + r * (size.z + gap)
				list.append([d, size, S.strip(w, t, t + size.x, z, z + size.z), int(w.side), rng.randf_range(-spin, spin)])
	return _set_out(list)


## The best walls for a board: long, no windows, no doors, not the one with the way in.
func _boards() -> Array:
	var out := []
	for w: Dictionary in s.walls:
		var free := 0.0
		for x: Array in _spans(w, 0.1, 0.9, 2.15, 0.0):
			free = maxf(free, float(x[1]) - float(x[0]))
		var deep: float = s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
		out.append([minf(free, 6.0) * 2.0 - (w.windows as Array).size() * 0.8 + minf(deep, 9.0) * 0.4 + minf(_from_door(w), 4.0) * 0.5, w])
	out.sort_custom(func(a, b): return a[0] > b[0])
	return out.map(func(q): return q[1])


## A board on the front wall. Returns the wall.
func _front(group: String) -> Dictionary:
	for w: Dictionary in _boards():
		var n := _add(group, 1.0, "middle", [w])
		if n >= 0:
			pieces[n]["front"] = true
			return w
	return _boards()[0] if not s.walls.is_empty() else {}


## Where on wall w the middle of what `front` marked is.
func _board_at(w: Dictionary) -> float:
	for p: Dictionary in pieces:
		if p.get("front", false):
			return float(p.t) + float(p.s.x) * 0.5
	return (float(w.t0) + float(w.t1)) * 0.5


## The teacher sits beside the board and looks at the class.
func _teacher(w: Dictionary) -> int:
	var d := _choose("sc_teacherdesk")
	var size := Cat.size(rng, d)
	var ends := [float(w.t0) + 0.55, float(w.t1) - 0.55 - size.x]
	if rng.randf() < 0.5:
		ends.reverse()
	for t: float in ends:
		var r := S.strip(w, t, t + size.x, 1.0, 1.0 + size.z)
		if not _clear(r) or not _clear(S.strip(w, t, t + size.x, 0.12, 1.0)) or not _way_past(r, true):
			continue
		var n := _put(d, size, _look(d), r, int(w.side))
		var c := _choose("taskchair")
		var cs := Cat.size(rng, c)
		_seat(c, cs, _look(c), S.strip(w, t + size.x * 0.5 - cs.x * 0.5, t + size.x * 0.5 + cs.x * 0.5, 0.98 - cs.z, 0.98), int(w.side), rng.randf_range(-0.4, 0.4))
		return n
	var there := _add("sc_teacherdesk", 1.0, "corner")
	return there if there >= 0 else _loose("sc_teacherdesk")


## On wall w, its middle at t, y over the floor, if nothing is there. room: how much of the wall it may cover beside others.
func _mount(w: Dictionary, t: float, group: String, y: float, size := Vector3.ZERO) -> int:
	var d := _choose(group)
	if size == Vector3.ZERO:
		size = Cat.size(rng, d)
	t = clampf(t - size.x * 0.5, float(w.t0) + 0.01, float(w.t1) - size.x - 0.01)
	if t < float(w.t0) or y < 0.0 or y + size.y > s.height - 0.03 or (y < 2.1 and _doorway(w, t, t + size.x)):
		return -1
	if not _spans(w, size.z, maxf(y, 0.06), y + size.y, 0.0).any(func(x): return t >= float(x[0]) - 0.03 and t + size.x <= float(x[1]) + 0.03):
		return -1
	return _against(w, t, d, size, _look(d), y)


## Clock, loudspeaker, flag, fire drill rules: in every room with a class in it.
func _class_things(w: Dictionary) -> void:
	var m := _board_at(w)
	if not w.is_empty():
		var top := minf(2.16, s.height - 0.40)
		_mount(w, m + rng.randf_range(0.6, 1.0), "sc_clock", top)
		_mount(w, m - rng.randf_range(0.6, 1.0), "sc_speaker", top)
		if _over(w, m + 1.75, "sc_flag", 0.0) < 0 and _over(w, m - 1.75, "sc_flag", 0.0) < 0:
			_hang("sc_flag", 1, false)
	_hang("sc_signdrill", 1, false)
	_add("smalltrash", 0.9)


## Pieces shoulder to shoulder along the free parts of the walls. share: how much of them; back: gap to the wall.
func _wall_row(group: String, share: float, walls: Array = [], front := 0.8, gap := 0.004) -> int:
	var d := _choose(group)
	if d.is_empty():
		return 0
	var done := 0
	for w: Dictionary in (s.walls if walls.is_empty() else walls):
		var size := Cat.size(rng, d)
		if size.y > s.height - 0.06:
			return done
		for x: Array in _spans(w, size.z, 0.0, size.y, front):
			var long := float(x[1]) - float(x[0])
			var n := int((long + gap) / (size.x + gap))
			if n == 0:
				continue
			# Some stretches stay bare.
			var list := []
			var from := float(x[0]) + (long - n * (size.x + gap)) * 0.5
			for q in n:
				if rng.randf() < share:
					var t := from + q * (size.x + gap)
					list.append([d, size, S.strip(w, t, t + size.x, 0.005, size.z + 0.005), int(w.side), 0.0])
			var before := pieces.size()
			done += _set_out(list)
			for k in range(before, pieces.size()):
				var o := S.seen_from(w, pieces[k].at)
				pieces[k]["wall"] = w
				pieces[k]["t"] = float(o[0])
	return done


## Tables with chairs at them, as many as go in.
func _tables(group: String, chair: String, most: int, room := 0.5) -> int:
	var done := 0
	for _n in most:
		var before := pieces.size()
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var long_x := s.box.size.x >= s.box.size.y
		var sz := Vector2(size.x, size.z) if long_x else Vector2(size.z, size.x)
		for c: Vector2 in _anywhere().slice(0, 90):
			var r := Rect2(c - sz * 0.5, sz)
			if _clear(r.grow(room)) and _way_past(r):
				var n := _put(d, size, _look(d), r, 0 if long_x else 3)
				_chairs_at(n, chair)
				break
		if pieces.size() == before:
			break
		done += 1
	return done


func _long_walls() -> Array:
	var out := s.walls.duplicate()
	out.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	return out


# ------------------------------------------------------------------ coming in

func _entrance() -> void:
	_add("sc_trophies", 1.0 if not _low else 0.25, "middle")
	for _n in clampi(int(s.area / 14.0), 1, 4):
		_add("sc_waitbench", 1.0, "any", [], {}, 0.6)
	_add("sc_trophies", 0.6 if not _low and s.area > 24.0 else 0.0)
	_hang("sc_mascot", 1, false)
	if not pieces.any(func(p): return "sc_mascot" in p.d.g):
		_hang("sc_mascotsmall", 1, false)
	_hang("sc_name", 1, false)
	_hang("sc_flag", 1, false)
	_hang("hp_aed", 1, false)
	_hang("extinguisher", 1, false)
	_hang("sc_pinkids" if _low else "sc_pinteens", 1)
	_hang("sc_clock", 1, false)
	_add("oplant", 0.9, "corner")
	_add("oplant", 0.6, "corner")
	_hang("sc_posterkids" if _low else "sc_posterteens", 2)


func _school_corridor() -> void:
	var small: bool = _low or (_site.k in ["c", "s"] and s.level == 0)
	var narrow := minf(s.box.size.x, s.box.size.y) < 2.3
	if s.area < 12.0:
		_hang("sc_posterkids" if _low else "sc_posterteens", 1)
		_add("sc_lockersone", 0.0 if small or narrow else 0.8)
		_hang("extinguisher", 1, false)
		return
	_hang("sc_fountain", clampi(int(s.area / 90.0), 1, 3), false)
	_hang("sc_mascot" if rng.randf() < 0.5 else "sc_mascotsmall", clampi(int(s.area / 120.0), 1, 3), false)
	if s.level == 0 and not _low:
		_add("sc_trophies", 0.8, "any", [], {}, 0.8)
	if small:
		_hang("sc_pinkids", clampi(int(s.area / 28.0), 1, 6), false)
		if not narrow:
			_wall_row("sc_cubbies", 0.30)
			for _n in clampi(int(s.area / 60.0), 0, 3):
				_add("sc_waitbench", 0.8, "any", [], {}, 0.8)
	else:
		_hang("sc_pinteens", clampi(int(s.area / 60.0), 1, 4), false)
		if not narrow:
			_wall_row("sc_lockershalf" if _hosp % 5 == 0 else "sc_lockers", 0.78)
			_add("sc_lockersone", 1.0)
	_add("bigbin", 0.8)
	_add("sc_scrubber", 0.15)
	_hang("sc_posterkids" if small else "sc_posterteens", clampi(int(s.area / 26.0), 1, 8), false)
	_hang("sc_slogan", 1 if rng.randf() < 0.6 else 0, false)
	_hang("sc_signtornado", 1 if s.level == 0 else 0, false)
	_hang("sc_clock", clampi(int(s.area / 90.0), 1, 3), false)
	_hang("sc_speaker", 1, false)
	_hang("hp_aed", 1 if s.area > 60.0 else 0, false)
	_hang("extinguisher", clampi(int(s.area / 80.0), 1, 3), false)


func _school_office() -> void:
	var n := _desk_before(["sc_counter", "smalldesk"], rng.randf_range(1.15, 1.4))
	if n >= 0 and pieces[n].has("wall"):
		_hang_at(pieces[n].wall, "sc_mailboxes")
	if not pieces.any(func(p): return p.d.k == "sc_mailboxes"):
		_hang("sc_mailboxes", 1, false)
	_chair_row("guest", 3)
	_add("sc_waitbench", 0.7, "any", [], {}, 0.5)
	var m := _add("smalldesk", 1.0 if s.area > 20.0 else 0.4)
	_seat_at(m, "taskchair")
	_add_all([["copier", 1.0], ["lateral", 1.0], ["vfile", 0.8], ["supplycab", 0.6], ["osafe", 0.4], ["bookcase", 0.4], ["otrash", 1.0], ["ocooler", 0.5]])
	_add("oplant", 0.8, "corner")
	_hang("sc_mascotsmall", 1 if rng.randf() < 0.7 else 0, false)
	_hang("sc_clock", 1, false)
	_hang("sc_speaker", 1 if rng.randf() < 0.5 else 0, false)
	_hang("sc_pinkids" if _low else "sc_pinteens", 1)
	_hang("opicture", 1)


func _nurse() -> void:
	var walls := _long_walls()
	for q in clampi(int(s.area / 11.0), 1, 3):
		var n := _add("sc_cot", 1.0, "corner" if q == 0 else "any", [], {}, 0.6)
		if n >= 0 and pieces[n].has("wall") and q > 0:
			_curtain_at(pieces[n].wall, float(pieces[n].t) - 0.12)
	var desk := _add("smalldesk", 1.0, "any", walls)
	_seat_at(desk, "taskchair")
	_add_all([["hp_scale", 1.0], ["sc_sinkcab", 1.0], ["hp_medfridge", 0.8], ["supplycab", 1.0], ["guest", 0.9], ["guest", 0.6], ["hp_stool", 0.6], ["hp_wheelchair", 0.5], ["vfile", 0.6], ["otrash", 1.0], ["hp_skeleton", 0.15]])
	_hang("hp_eyechart", 1, false)
	_hang("hp_poster", 1)
	_hang("firstaid", 1, false)
	_hang("hp_aed", 1 if rng.randf() < 0.5 else 0, false)
	_hang("sc_clock", 1, false)


func _school_restroom(boys: bool) -> void:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return _from_door(a) > _from_door(b))
	var most := clampi(int(s.area / 5.0), 1, 8)
	var look := _look(_choose("mf_stall"))          # all of them alike
	var n := 0
	var first := -1
	for w: Dictionary in walls:
		var go := true
		while go and n < most:
			var k := _add("mf_stall", 1.0, "corner", [w], look)
			go = k >= 0
			n += 1 if go else 0
			if first < 0:
				first = k
		if n >= most:
			break
	if boys:
		for _q in clampi(int(s.area / 6.0), 1, 4):
			_add("mf_urinal", 1.0)
	for _q in clampi(int(s.area / 9.0), 1, 3):
		var k := _add("mf_washstand", 1.0)
		if k < 0:
			k = _add("mf_handsink", 1.0)
		if k >= 0 and pieces[k].has("wall"):
			_over(pieces[k].wall, float(pieces[k].t) + float(pieces[k].s.x) * 0.5, "mf_mirror", 0.0)
	_add("mf_restbin", 1.0)
	_hang("mf_towels", 1, false)
	_hang("mf_dryer", 1, false)
	_hang("sc_signboys" if boys else "sc_signgirls", 1, false)


# ------------------------------------------------------------------ classrooms

func _kindergarten() -> void:
	var w := _front("sc_boardkids")
	if w.is_empty():
		return
	var m := _board_at(w)
	_mount(w, m, "sc_strip", minf(2.10, s.height - 0.30))
	# The rug before the board, tables behind it.
	var d := _choose("sc_rug")
	var size := Cat.size(rng, d)
	size.x = minf(size.x, float(w.t1) - float(w.t0) - 1.2)
	size.z = minf(size.z, (s.box.size.y if int(w.side) in [0, 2] else s.box.size.x) * 0.36)
	var rug := S.strip(w, clampf(m - size.x * 0.5, float(w.t0) + 0.3, float(w.t1) - size.x - 0.3), clampf(m - size.x * 0.5, float(w.t0) + 0.3, float(w.t1) - size.x - 0.3) + size.x, 0.6, 0.6 + size.z)
	if s.holds(rug):
		_put(d, size, _look(d), rug, int(w.side))
		_zones.append(rug.grow(-0.2))
	_add("sc_cubbies", 1.0)
	_add("sc_cubbies", 0.9)
	_add("sc_sinkcab", 0.9)
	if _rows(w, "sc_kidtable", 0.9 + size.z, 0.75, 0.75, 1, 0.6, 3, 0.7) == 0:
		# Narrow or crooked: wherever one fits.
		for _n in clampi(int(s.area / 14.0), 1, 3):
			_loose("sc_kidtable")
	_teacher(w)
	_add("sc_playkitchen", 0.95, "corner")
	for _n in clampi(int(s.area / 18.0), 1, 4):
		_add("sc_lowshelf", 1.0)
	_add("sc_bookbin", 1.0)
	_add("sc_easel", 0.9)
	for _n in rng.randi_range(1, 2):
		_loose("sc_beanbag")
	_loose("sc_blocks")
	_add_all([["kidfloor", 0.8], ["kidfloor", 0.6], ["sc_terrarium", 0.25], ["sc_bookbin", 0.5]])
	_hang("sc_pinkids", rng.randi_range(1, 3), false)
	_hang("sc_posterkids", rng.randi_range(2, 4))
	_class_things(w)


## Something lying about where it is in nobody's way.
func _loose(group: String) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	for c: Vector2 in _anywhere().slice(0, 60):
		var r := Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
		if _clear(r):
			return _put(d, size, _look(d), r, rng.randi() % 4 if absf(size.x - size.z) < 0.02 else 0, 0.0, -1, 0.0)
	return -1


## First to fifth grade: the youngest in groups at pods, later in rows.
func _low_class(older: bool) -> void:
	var w := _front("sc_boardchalk" if _old and rng.randf() < 0.3 else ("sc_boardsmart" if rng.randf() < 0.3 else "sc_boardkids"))
	if w.is_empty():
		return
	_mount(w, _board_at(w), "sc_strip", minf(2.14, s.height - 0.30))
	var n := 0
	_add("sc_cubbies" if rng.randf() < 0.7 else "sc_sinkcab", 0.9)
	var teacher := _teacher(w)
	if rng.randf() < (0.35 if older else 0.75):
		n = _rows(w, "sc_pod", 2.0, 0.85, 0.85, 1, 0.8, 3, 0.8)
	if n == 0:
		n = _rows(w, "sc_deskold" if _old and rng.randf() < 0.35 else "sc_deskkid", 2.1, 0.30, 0.82, 1 if rng.randf() < 0.6 else 2, 0.9, 5)
	if teacher < 0:
		_add("sc_teacherdesk", 1.0)
	if s.area > 52.0:
		_add("sc_kidney", 0.9, "corner", [], {}, 0.4)
	if not older and s.area > 40.0:
		var d := _choose("sc_rug")
		for f: float in [1.0, 0.75]:
			var size := Cat.size(rng, d) * Vector3(f, 1.0, f)
			var spot := _anywhere().slice(0, 50).filter(func(c): return _clear(Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))))
			if not spot.is_empty():
				_put(d, size, _look(d), Rect2(spot[0] - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z)), 0)
				break
	_add("sc_bookbin", 0.9)
	_add_all([["sc_lowshelf", 0.9], ["bookcase", 0.8], ["sc_laptopcart", 0.5], ["sc_terrarium", 0.35], ["sc_lowshelf", 0.6], ["sc_beanbag", 0.6], ["sc_globe", 0.4], ["sc_supplies", 0.4]])
	_hang("sc_pinkids", rng.randi_range(1, 2), false)
	_hang("sc_posterkids", rng.randi_range(2, 4))
	_hang("sc_map", 1 if older and rng.randf() < 0.4 else 0, false)
	_class_things(w)


## Sixth to twelfth grade. Each room has its subject.
func _class(e: Dictionary, old_enough: bool) -> void:
	var what: String = ["math", "words", "history", "language", "math", "words", "history", "science"][absi(hash([_hosp, e.k, s.id, "subject"])) % 8]
	var board: String = {"math": "sc_boardmath", "words": "sc_boardwords", "history": "sc_boardwords", "language": "sc_boardwords", "science": "sc_boardchem" if old_enough else "sc_boardwords"}[what]
	var x := rng.randf()
	if _old and x < 0.45:
		board = "sc_boardchalk"
	elif x > 0.72:
		board = "sc_boardsmart"
	var w := _front(board)
	if w.is_empty():
		return
	_teacher(w)
	var n := 0
	var desks := "sc_deskold" if _old and _hosp % 3 == 0 and rng.randf() < 0.5 else ("sc_deskduo" if rng.randf() < 0.30 else "sc_deskteen")
	if desks == "sc_deskduo":
		n = _rows(w, desks, 2.1, 0.35, 0.82, 1, 0.8, 5, 0.75)
	else:
		n = _rows(w, desks, 2.1, 0.28, 0.80, 1 if rng.randf() < 0.75 else 2, 0.85, 6, 0.75)
	if n < 4:
		_rows(w, "sc_deskteen", 1.7, 0.25, 0.80, 1, 0.5, 6, 0.6)
	if not pieces.any(func(p): return "sc_teacherdesk" in p.d.g):
		_add("sc_teacherdesk", 1.0)
	_add_all([["bookcase", 1.0], ["vfile", 0.8], ["sc_laptopcart", 0.4], ["bookcase", 0.5], ["supplycab", 0.4], ["sc_lectern", 0.4], ["sc_globe", 0.8 if what == "history" else 0.0], ["sc_terrarium", 0.7 if what == "science" else 0.0],
		["hp_skeleton", 0.5 if what == "science" else 0.0], ["obook", 0.4], ["sc_beanbag", 0.15], ["sc_supplies", 0.3]])
	if what in ["history", "language"]:
		_hang("sc_map", 1, false)
	_hang("sc_postersci" if what == "science" else "sc_posterteens", rng.randi_range(2, 4))
	_hang("sc_pinteens", 1 if rng.randf() < 0.6 else 0, false)
	_hang("sc_slogan", 1 if rng.randf() < 0.35 else 0, false)
	_hang("sc_mascotsmall", 1 if rng.randf() < 0.2 else 0, false)
	_class_things(w)


func _group_room() -> void:
	_hang("whiteboard", 1, false)
	if _tables("sc_kidtable" if _low and s.area > 13.0 else "sc_libtable", "stackchair", 1, 0.5) == 0:
		var n := _add("smalldesk", 1.0)
		_seat_at(n, "taskchair")
		_chair_row("stackchair", 2)
	_add_all([["bookcase", 0.9], ["sc_lowshelf" if _low else "vfile", 0.8], ["otrash", 0.8], ["guest", 0.5], ["sc_laptopcart", 0.3]])
	_hang("sc_posterkids" if _low else "sc_posterteens", 2)
	_hang("sc_clock", 1, false)


# ------------------------------------------------------------------ special rooms

func _library() -> void:
	var n := _desk_before(["sc_circ"], 1.1)
	if n >= 0 and pieces[n].has("wall"):
		_hang_at(pieces[n].wall, "sc_mascotsmall")
	for _q in clampi(int(s.area / 11.0), 2, 16):
		if _add("sc_bookwall") < 0:
			break
	# Stacks in rows on the side away from the desk, tables on the other.
	var w := _long_walls()[0] as Dictionary
	if s.box.size.x > s.box.size.y:
		w = _side_wall(3)
	else:
		w = _side_wall(0)
	var far: bool = n >= 0 and S.seen_from(w, pieces[n].at)[2] < maxf(s.box.size.x, s.box.size.y) * 0.5
	if far:
		w = _side_wall((int(w.side) + 2) % 4)
	var long := maxf(s.box.size.x, s.box.size.y)
	_rows(w, "sc_stacklow" if _low else "sc_stack", 1.35, 1.05, 0.95, 1 if long < 14.0 else 2, long * 0.48, 9, 1.0)
	for _q in clampi(int(s.area / 26.0), 1, 7):
		if _tables("sc_libtable", "stackchair", 1, 0.55) == 0:
			break
	for _q in 2 if s.area > 70.0 else 1:
		var k := _add("sc_pctable", 0.9, "any", [], {}, 0.8)
		_two_chairs(k)
	if _low:
		_loose("sc_rug")
		for _q in 3:
			_loose("sc_beanbag")
		_add("sc_bookbin", 1.0)
		_add("sc_bookbin", 0.8)
	_add_all([["sc_spinner", 1.0], ["sc_globe", 1.0], ["osofasmall", 0.6], ["loungechair", 0.7], ["loungechair", 0.5], ["copier", 0.5], ["sc_spinner", 0.6], ["ocart", 0.6], ["otrash", 0.9]])
	_add("oplant", 0.8, "corner")
	_hang("sc_posterkids" if _low else "sc_posterteens", 3)
	_hang("sc_clock", 1, false)


## The whole wall on that side of the room, whatever is in it.
func _side_wall(side: int) -> Dictionary:
	var a := 0 if side in [0, 2] else 1
	return {"side": side, "at": s.box.position[1 - a] if side in [0, 3] else s.box.end[1 - a], "t0": s.box.position[a], "t1": s.box.end[a], "windows": []}


## Chairs at both places of a table for two that stands with its back to a wall.
func _two_chairs(n: int, group := "stackchair") -> void:
	if n < 0:
		return
	var p: Dictionary = pieces[n]
	var f := S.inward(p.side)
	var right := Vector2(f.y, -f.x)
	for e: float in [-0.24, 0.24]:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var side := (int(p.side) + 2) % 4
		var c: Vector2 = (p.at as Rect2).get_center() + right * e * float(p.s.x) + f * (float(p.s.z) * 0.5 + size.z * 0.5 - 0.14)
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		_seat(d, size, _look(d), Rect2(c - sz * 0.5, sz), side, rng.randf_range(-0.2, 0.2), p.at)


func _computer_lab() -> void:
	var w := _front("sc_boardsmart")
	if w.is_empty():
		return
	_teacher(w)
	var before := pieces.size()
	_rows(w, "sc_pctable", 2.2, 0.95, 0.80, 1, 1.0, 6, 0.75)
	for q in range(before, pieces.size()):
		if "sc_pctable" in pieces[q].d.g:
			_two_chairs(q)
	_add_all([["sc_laptopcart", 1.0], ["copier", 0.6], ["bookcase", 0.6], ["vfile", 0.5], ["sc_laptopcart", 0.4]])
	_hang("sc_posterteens", 3)
	_class_things(w)


func _science_room() -> void:
	var w := _front("sc_boardchem")
	if w.is_empty():
		return
	# The teacher's bench before the board.
	var d := _choose("sc_demobench")
	var size := Cat.size(rng, d)
	var m := _board_at(w)
	for t: float in [m, m + 0.7, m - 0.7]:
		var r := S.strip(w, t - size.x * 0.5, t + size.x * 0.5, 1.05, 1.05 + size.z)
		if _clear(r) and _way_past(r, true):
			_put(d, size, _look(d), r, int(w.side))
			break
	_add("sc_fumehood", 0.9, "corner")
	_add("sc_shower", 1.0)
	_add("sc_chemcab", 1.0)
	for _n in clampi(int(s.area / 28.0), 1, 3):
		_add("sc_labwall", 1.0)
	var before := pieces.size()
	_rows(w, "sc_labtable", 2.95, 1.25, 1.05, 1, 0.85, 4, 0.95)
	for q in range(before, pieces.size()):
		if "sc_labtable" in pieces[q].d.g:
			_stools(q, "sc_labstool")
	_add_all([["hp_skeleton", 0.8], ["sc_terrarium", 0.8], ["bookcase", 0.6], ["hp_aquarium", 0.3], ["supplycab", 0.7], ["sc_teacherdesk", 0.5]])
	_hang("sc_postersci", rng.randi_range(2, 4))
	_hang("extinguisher", 1, false)
	_hang("firstaid", 1, false)
	_class_things(w)


## Two stools on each long side of a table.
func _stools(n: int, group: String) -> void:
	var p: Dictionary = pieces[n]
	var f := S.inward(p.side)
	var right := Vector2(f.y, -f.x)
	var list := []
	for e: float in [-1.0, 1.0]:
		for q: float in [-0.24, 0.24]:
			if rng.randf() < 0.12:
				continue
			var d := _choose(group)
			var size := Cat.size(rng, d)
			var c: Vector2 = (p.at as Rect2).get_center() + right * q * float(p.s.x) + f * e * (float(p.s.z) * 0.5 + size.z * 0.5 + rng.randf_range(0.02, 0.10))
			list.append([d, size, Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z)), 0, 0.0])
	_set_out(list)


func _art_room() -> void:
	var w := _front("sc_boardkids" if _low else "sc_boardwords")
	if w.is_empty():
		return
	for _n in 2:
		_add("sc_sinkcab", 0.9)
	_add("sc_kiln", 0.85, "corner")
	var before := pieces.size()
	_rows(w, "sc_arttable", 1.8, 1.15, 1.0, 1, 0.85, 4, 0.9)
	for q in range(before, pieces.size()):
		if "sc_arttable" in pieces[q].d.g:
			_stools(q, "sc_labstool")
	_teacher(w)
	_add_all([["sc_dryrack", 1.0], ["sc_wheel", 0.9 if not _low else 0.2], ["sc_wheel", 0.5 if not _low else 0.0], ["sc_easel", 1.0], ["sc_supplies", 1.0], ["sc_easel", 0.7], ["supplycab", 0.8], ["sc_dryrack", 0.5], ["bigbin", 0.8]])
	_hang("sc_pinkids", 3, false)
	_class_things(w)


func _music_room(band: bool) -> void:
	var w := _front("sc_boardwords")
	if w.is_empty():
		return
	_add("sc_cases", 1.0)
	_add("sc_cases", 0.8 if band else 0.3)
	if band:
		_add("sc_timpani", 1.0, "corner")
		for g: String in ["sc_timpani", "sc_bassdrum", "sc_xylophone", "sc_tuba"]:
			_add(g, 1.0)
		var drums := Cat.design("ml_drums")
		_piece(drums)
	elif not _low or rng.randf() < 0.5:
		_add("sc_xylophone", 0.8)
	# The conductor before the board, the players in rows round them.
	var m := (float(w.t0) + float(w.t1)) * 0.5
	var d := _choose("sc_podium")
	var size := Cat.size(rng, d)
	var stand := S.strip(w, m - size.x * 0.5, m + size.x * 0.5, 0.9, 0.9 + size.z)
	if _clear(stand):
		# (It faces the players: its back to the board.)
		_put(d, size, _look(d), stand, int(w.side))
	if not band and s.area > 40.0:
		var riser := _add("sc_riser", 1.0, "any", [], {}, 0.4)
		if riser >= 0:
			_next_to(riser, "sc_riser", 0.02, 0.01)
	var chairs := _choose("sc_musicchair")
	var cs := Cat.size(rng, chairs)
	var deep: float = s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
	var into := S.inward(int(w.side))
	var c := stand.get_center()
	var list := []
	for ring in (4 if band else 2):
		var r := 2.25 + ring * 1.45
		if r > deep - 1.6:
			break
		var n := int(PI * 0.80 * r / 0.92)
		for q in n:
			var a := lerpf(-PI * 0.40, PI * 0.40, (q + 0.5) / n)
			var out := into.rotated(a)
			var p := c + out * r
			# Its back to the podium, as a desk's to the board.
			list.append([chairs, cs, Rect2(p - Vector2(cs.x, cs.z) * 0.5, Vector2(cs.x, cs.z)), 0, wrapf(PI * 0.5 - out.angle(), -PI, PI)])
	_set_out(list)
	var piano := _add("piano", 0.95)
	if piano >= 0:
		_seat_before(piano, "pianobench", 0.10)
	_teacher(w)
	_add_all([["bookcase", 0.8], ["vfile", 0.7], ["guest", 0.4]])
	_hang("sc_posterteens" if not _low else "sc_posterkids", 2)
	_class_things(w)


func _wood_shop() -> void:
	var w := _front("sc_boardchalk" if _old else "sc_boardwords")
	_add("sc_lumber", 1.0, "corner")
	_add("sc_dust", 1.0, "corner")
	_add("sc_bandsaw", 1.0)
	_add("sc_drillpress", 1.0)
	if s.area > 45.0:
		if _middle("sc_tablesaw", 0.85) < 0:
			_table_free("sc_tablesaw")
	for _n in clampi(int(s.area / 20.0), 1, 6):
		if _table_free("sc_bench") < 0:
			break
	_add("sc_lathe", 0.9)
	_add_all([["workbench", 1.0], ["toolchest", 1.0], ["sc_drillpress", 0.6], ["shelving", 1.0], ["sc_lathe", 0.5], ["garagecab", 0.8], ["sc_sinkcab", 0.8], ["sc_teacherdesk", 0.8], ["toolchest", 0.5], ["bigbin", 0.9], ["sc_lumber", 0.5]])
	_hang("firstaid", 1, false)
	_hang("extinguisher", 1, false)
	_class_things(w)


func _auto_shop() -> void:
	var cars := 0
	for _n in clampi(int(s.area / 55.0), 1, 4):
		cars += 1 if _table_free("sc_shopcar") >= 0 else 0
	if cars == 0:
		_add("sc_shopcar", 1.0, "any", [], {}, 0.4)
	_add("sc_engine", 1.0)
	_add("sc_engine", 0.8)
	for _n in clampi(int(s.area / 40.0), 1, 4):
		_add("workbench", 1.0)
		_add("toolchest", 1.0)
	_add_all([["shelving", 1.0], ["mf_gas", 0.6], ["garagecab", 1.0], ["sc_chemcab", 0.8], ["sc_drillpress", 0.6], ["shelving", 0.7], ["bigbin", 1.0], ["sc_teacherdesk", 0.7], ["olocker", 0.8]])
	_hang("extinguisher", 2, false)
	_hang("firstaid", 1, false)
	_hang("sc_clock", 1, false)
	_hang("sc_posterteens", 2)


func _weld_shop() -> void:
	_wall_row("sc_weldbooth", 1.0, _long_walls().slice(0, 1 if s.area < 60.0 else 2), 0.9, 0.05)
	for _n in clampi(int(s.area / 40.0), 1, 3):
		_table_free("sc_bench")
	_add_all([["mf_gas", 1.0], ["hp_oxygen", 1.0], ["toolchest", 1.0], ["workbench", 0.8], ["mf_gas", 0.7], ["shelving", 0.8], ["sc_teacherdesk", 0.6], ["bigbin", 0.9], ["olocker", 0.7]])
	_hang("extinguisher", 2, false)
	_hang("firstaid", 1, false)
	_hang("sc_clock", 1, false)


func _home_economics() -> void:
	for _n in clampi(int(s.area / 14.0), 1, 5):
		if _add("sc_kitchenette", 1.0) < 0:
			break
	for _n in 2:
		var k := _add("sc_sewing", 0.9)
		_seat_at(k, "stackchair")
	_tables("sc_libtable", "stackchair", clampi(int(s.area / 16.0), 1, 4), 0.55)
	_add_all([["sc_teacherdesk", 1.0], ["fridge", 0.9], ["washer", 0.6], ["bookcase", 0.6], ["supplycab", 0.7], ["bigbin", 0.8]])
	_hang("sc_menu", 1, false)
	_hang("whiteboard", 1, false)
	_hang("extinguisher", 1, false)
	_hang("sc_clock", 1, false)
	_hang("sc_posterteens", 2)


func _salon() -> void:
	for _n in clampi(int(s.area / 8.0), 1, 8):
		var k := _piece(Cat.design("ml_salonchair"))
		if k < 0:
			break
	_add_all([["hp_sink", 1.0], ["sc_sinkcab", 0.9], ["sc_supplies", 1.0], ["guest", 0.9], ["guest", 0.7], ["sc_teacherdesk", 0.8], ["otrash", 1.0], ["olocker", 0.6]])
	_hang("mf_mirror", clampi(int(s.area / 14.0), 1, 4), false)
	_hang("whiteboard", 1, false)
	_hang("sc_clock", 1, false)


func _nursing_class() -> void:
	for _n in clampi(int(s.area / 18.0), 1, 4):
		var k := _bed_with("hp_bed", 0.4)
		_next_to(k, "hp_ivpole", 0.06, 0.4, 0.8)
	var w := _front("sc_boardsmart")
	_tables("sc_libtable", "stackchair", 2 if s.area > 50.0 else 1, 0.5)
	_add_all([["hp_skeleton", 1.0], ["hp_scale", 0.8], ["hp_treatcart", 0.9], ["sc_sinkcab", 0.9], ["hp_wheelchair", 0.8], ["sc_teacherdesk", 0.8], ["hp_supplyshelf", 0.8], ["bookcase", 0.5]])
	_hang("hp_poster", 2)
	_class_things(w)


func _school_therapy() -> void:
	_add("hp_mattable", 1.0, "corner", [], {}, 0.4)
	_table_free("sc_swing")
	_add("hp_ballrack", 1.0)
	_add("hp_steps", 0.7, "corner")
	_add_all([["hp_wheelchair", 0.9], ["hp_walker", 0.8], ["hp_mattable", 0.6], ["sc_beanbag", 0.9], ["sc_beanbag", 0.7], ["sc_lowshelf", 1.0], ["sc_bubbles", 0.6], ["smalldesk", 0.8], ["supplycab", 0.7], ["sc_matstack", 0.6]])
	_hang("sc_posterkids", 2)
	_hang("mf_mirror", 1)
	_hang("sc_clock", 1, false)


func _quiet_room() -> void:
	_add("sc_bubbles", 1.0, "corner")
	if s.area > 14.0:
		_table_free("sc_swing")
	for _n in 3:
		_loose("sc_beanbag")
	_add_all([["sc_bubbles", 0.5], ["sc_lowshelf", 1.0], ["hp_aquarium", 0.6], ["armchair", 0.5], ["sc_bookbin", 0.6], ["hp_playtable", 0.4]])
	_hang("sc_posterkids", 1)


func _school_store() -> void:
	for _n in clampi(int(s.area / 4.0), 1, 7):
		if _add("sc_supplies", 1.0) < 0:
			break
	_add_all([["sc_chairstack", 1.0], ["archive", 0.8], ["sc_chairstack", 0.8], ["paperbox", 0.9], ["sc_laptopcart", 0.4], ["sc_matstack", 0.25], ["sc_globe", 0.3], ["paperbox", 0.6], ["sc_bassdrum", 0.12], ["hp_skeleton", 0.12], ["sc_easel", 0.3]])


func _janitor() -> void:
	_add("sc_mopsink", 1.0, "corner")
	for _n in clampi(int(s.area / 6.0), 1, 4):
		_add("sc_janitorshelf", 1.0)
	_add_all([["sc_scrubber", 0.8], ["mf_mop", 1.0], ["bigbin", 1.0], ["toolchest", 0.5], ["sc_chairstack", 0.5], ["workbench", 0.4 if s.area > 12.0 else 0.0], ["bigbin", 0.5], ["olocker", 0.4]])
	_hang("firstaid", 1 if rng.randf() < 0.5 else 0, false)


func _teachers_lounge() -> void:
	_break_room()
	if s.area > 20.0:
		_sitting("osofa")
	_add_all([["copier", 0.7], ["vending", 0.7], ["olocker", 0.7], ["sc_laptopcart", 0.2]])
	if not pieces.any(func(p): return p.d.k == "sc_mailboxes"):
		_hang("sc_mailboxes", 1 if rng.randf() < 0.5 else 0, false)
	_hang("sc_clock", 1, false)


# ------------------------------------------------------------------ eating

func _cafeteria() -> void:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return _from_door(a) > _from_door(b))
	var line: Array = walls.slice(0, 2)
	for _n in clampi(int(s.area / 60.0), 1, 4):
		_add("hp_serving", 1.0, "middle", line)
	_add("sc_milk", 1.0, "any", line)
	_add("hp_till", 1.0, "any", walls.slice(0, 3))
	_add("sc_traycart", 1.0, "any", line)
	if s.area > 90.0:
		_add("sc_milk", 0.8)
		_add("sc_traycart", 0.8)
	_add("bigbin", 1.0)
	_add("bigbin", 1.0)
	if not _low:
		_add("vending", 1.0)
		_add("vending", 0.8)
	# Tables in rows across the room.
	var long := _side_wall(3 if s.box.size.x > s.box.size.y else 0)
	var round := _hosp % 4 == 0
	if _rows(long, "sc_lunchround" if round else "sc_lunch", 1.5, 0.85, 1.0, 1 if s.area < 260.0 else 2, 1.5, 14, 1.35) == 0:
		for _n in clampi(int(s.area / 14.0), 1, 4):
			if _loose("sc_lunch") < 0:
				_loose("sc_lunchround")
	_add_all([["bigbin", 1.0], ["sc_chairstack", 0.8], ["oplant", 0.4], ["bigbin", 0.7], ["sc_scrubber", 0.3]])
	_hang("sc_menu", 2, false)
	_hang("sc_mascot", 1, false)
	_hang("sc_name", 1 if rng.randf() < 0.6 else 0, false)
	_hang("sc_flag", 1, false)
	_hang("sc_clock", 1, false)
	_hang("sc_posterkids" if _low else "sc_posterteens", rng.randi_range(2, 5), false)
	_hang("extinguisher", 1, false)
	_hang("sc_speaker", 1, false)


func _school_kitchen() -> void:
	_hood_over(_add("mf_grill", 1.0))
	_add("sc_oven", 1.0)
	_add("mf_sink3", 1.0)
	_add("mf_fridge", 1.0, "corner")
	_islands()
	_add_all([["sc_oven", 0.8 if s.area > 30.0 else 0.0], ["mf_freezer", 1.0], ["mf_steel", 1.0], ["mf_shelf", 1.0], ["sc_traycart", 1.0], ["mf_handsink", 0.9], ["sc_milk", 0.7], ["mf_shelf", 0.8], ["mf_kitchenbin", 1.0], ["mf_mop", 0.6], ["mf_fridge", 0.5], ["mf_shelf", 0.6]])
	_hang("mf_wallshelf", 2)
	_hang("sc_menu", 1, false)
	_hang("wallclock", 1, false)
	_hang("firstaid", 1, false)
	_hang("extinguisher", 1, false)


# ------------------------------------------------------------------ sports

func _locker_room() -> void:
	var team := _hosp % 2 == 0 and not _low
	_wall_row("sc_lockersteam" if team else "sc_lockersbox", 0.9, [], 0.9)
	# Benches down the middle.
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var d := _choose("sc_lockerbench")
	var size := Cat.size(rng, d)
	var list := []
	var n := int((s.box.size[a] - 1.8) / (size.x + 0.9))
	for q in n:
		var c := s.box.get_center()
		c[a] = s.box.position[a] + s.box.size[a] * (q + 0.5) / n
		var sz := Vector2(size.x, size.z) if a == 0 else Vector2(size.z, size.x)
		list.append([d, size, Rect2(c - sz * 0.5, sz), 0 if a == 0 else 3, 0.0])
	_set_out(list)
	_add_all([["bigbin", 1.0], ["hp_hamper", 0.9], ["sc_ballcart", 0.5], ["mf_handsink", 0.7]])
	_hang("sc_mascotsmall", 1, false)
	_hang("mf_mirror", 1)
	_hang("sc_clock", 1, false)
	_hang("sc_slogan", 1 if rng.randf() < 0.5 else 0, false)


func _weight_room() -> void:
	for _n in clampi(int(s.area / 26.0), 1, 5):
		_add("sc_rack", 1.0, "any", [], {}, 0.6)
	for _n in clampi(int(s.area / 26.0), 1, 5):
		_add("sc_benchpress", 1.0, "any", [], {}, 0.6)
	_add("sc_dumbbells", 1.0)
	_add("sc_dumbbells", 0.7)
	for _n in clampi(int(s.area / 30.0), 1, 3):
		_piece(Cat.design("cl_treadmill"))
	_add_all([["hp_ballrack", 0.8], ["sc_matstack", 0.8], ["ocooler", 0.7], ["bigbin", 0.8], ["olocker", 0.4]])
	_hang("mf_mirror", clampi(int(s.area / 16.0), 1, 5), false)
	_hang("sc_mascot", 1, false)
	_hang("sc_posterteens", 2)
	_hang("sc_slogan", 1, false)
	_hang("sc_clock", 1, false)


func _gymnasium() -> void:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var long := s.box.size[a]
	var wide := s.box.size[1 - a]
	# The walls at the ends of the court, and those along it.
	var ends := [_side_wall(3 if a == 0 else 0), _side_wall(1 if a == 0 else 2)]
	var sides := [_side_wall(0 if a == 0 else 3), _side_wall(2 if a == 0 else 1)]
	sides.sort_custom(func(m, n): return _from_door(m) > _from_door(n))
	var mid := s.box.get_center()
	# Bleachers on the side away from the doors, if the hall is wide enough. The court moves over for them.
	var stand := 0.0
	var big := _choose("sc_bleachers")
	if wide > 14.5 and long > 18.0 and not (_low and wide < 18.0):
		var size := Cat.size(rng, big)
		var room := long - 3.0
		var n := maxi(1, int(room / 6.0))
		size.x = room / n
		var w: Dictionary = sides[0]
		for q in n:
			var t := float(w.t0) + 1.5 + q * size.x
			var r := S.strip(w, t + 0.01, t + size.x - 0.01, 0.03, 0.03 + size.z)
			if _clear(r) and _way_past(r, true):
				_put(big, Vector3(size.x - 0.02, size.y, size.z), _look(big), r, int(w.side))
				stand = size.z
		if wide > 21.0:
			var f := _choose("sc_bleachershut")
			var fs := Cat.size(rng, f)
			var o: Dictionary = sides[1]
			var k := maxi(1, int(room / 5.4))
			fs.x = room / k
			var list := []
			for q in k:
				var t := float(o.t0) + 1.5 + q * fs.x
				list.append([f, Vector3(fs.x - 0.01, fs.y, fs.z), S.strip(o, t, t + fs.x - 0.01, 0.02, 0.02 + fs.z), int(o.side), 0.0])
			_set_out(list)
	var d := _choose("sc_court")
	var court := Vector3(clampf(long - 2.6, 9.0, 28.65), 0.006, clampf(wide - stand - 2.2, 6.0, 15.24))
	var c := mid
	c[1 - a] += (stand * 0.5) * (1.0 if int(sides[0].side) in [0, 3] else -1.0) if stand > 0.0 else 0.0
	var sz := Vector2(court.x, court.z) if a == 0 else Vector2(court.z, court.x)
	var r := Rect2(c - sz * 0.5, sz)
	_put(d, court, _look(d), r, 0 if a == 0 else 3)
	# Hoops at both ends, hung so that the boards are 1.2 m inside the lines.
	var rim := 3.05 if not _low or _hosp % 3 > 0 else 2.6
	var y := minf(rim - 0.30, s.height - 1.26)
	for w: Dictionary in ends:
		var out := (long - court.x) * 0.5 + 1.2 + 0.58
		if y > 1.7:
			_hoop(w, c[1 - a], y, minf(out, 4.6))
		_mats(w, c[1 - a], 4.8)
	# Baskets along the sides, to practice at.
	if wide > 17.0 and y > 1.9:
		for w: Dictionary in sides.slice(1):
			for t: float in [0.27, 0.73]:
				_hoop(w, lerpf(w.t0, w.t1, t), y, 2.05)
	var high := s.height - 1.9
	if high > 2.2:
		_mount(ends[0], c[1 - a] + 3.4, "sc_scoreboard", minf(high, 4.2))
		for w: Dictionary in [ends[1], sides[0]]:
			var n := rng.randi_range(2, 5)
			for q in n:
				_mount(w, (float(w.t0) + float(w.t1)) * 0.5 + (q - (n - 1) * 0.5) * 1.35 + (4.5 if w == ends[1] else 0.0) * (1.0 if q % 2 else -1.0), "sc_banner", minf(high + 0.3, 5.2))
	_mount(sides[1], (float(sides[1].t0) + float(sides[1].t1)) * 0.5, "sc_name", minf(3.0, s.height - 0.6), Vector3(minf(long * 0.5, 7.0), 0.62, 0.05))
	_mount(sides[1], lerpf(sides[1].t0, sides[1].t1, 0.12), "sc_mascot", minf(1.9, s.height - 2.05))
	if s.height > 4.0:
		_mount(ends[1], c[1 - a] - 3.6, "sc_mascot", minf(2.2, s.height - 2.05))
	if _hosp % 3 == 1 and court.z > 9.0:
		var v := _choose("sc_volley")
		var vs := Cat.size(rng, v)
		var vz := Vector2(vs.z, vs.x) if a == 0 else Vector2(vs.x, vs.z)
		_set_out([[v, vs, Rect2(c - vz * 0.5, vz), 3 if a == 0 else 0, 0.0]])
	_add("sc_scoretable", 0.8 if not _low else 0.3, "any", sides.slice(1))
	_add("sc_ballcart", 1.0)
	_add("sc_ballcart", 0.7)
	_add("sc_matstack", 1.0, "corner")
	_add("sc_cage", 0.8, "corner")
	_add_all([["sc_chairstack", 0.8], ["bigbin", 0.9], ["sc_scrubber", 0.3], ["sc_plank", 0.0], ["sc_waitbench", 0.5]] .filter(func(q): return float(q[1]) > 0.0))
	_mount(ends[0], c[1 - a] - 3.2, "sc_flag", minf(3.0, s.height - 0.9))
	_mount(ends[0], c[1 - a] - 4.4, "sc_clock", minf(3.0, s.height - 0.5))
	_hang("hp_aed", 1, false)
	_hang("extinguisher", 1, false)
	_hang("sc_fountain", 1, false)


func _hoop(w: Dictionary, t: float, y: float, out: float) -> void:
	var d := _choose("sc_hoop")
	var size := Vector3(1.8, 1.2, out)
	var r := S.strip(w, t - 0.9, t + 0.9, 0.0, out)
	if s.holds(r):
		_put(d, size, _look(d), r, int(w.side), y)


## Mats on the wall behind a hoop, up to the doors on either side.
func _mats(w: Dictionary, t: float, wide: float) -> void:
	var d := _choose("sc_wallmats")
	for x: Array in _spans(w, 0.06, 0.10, 1.94, 0.0):
		var a := maxf(float(x[0]), t - wide * 0.5)
		var b := minf(float(x[1]), t + wide * 0.5)
		if b - a > 0.55:
			_against(w, a, d, Vector3(snappedf(b - a - 0.02, 0.01), 1.84, 0.06), _look(d), 0.10)


func _swimming() -> void:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var long := s.box.size[a]
	var wide := s.box.size[1 - a]
	var d := _choose("sc_pool")
	for edge: float in [2.2, 1.7, 1.25]:
		var size := Vector3(clampf(long - 2.0 * edge - 0.4, 5.0, 26.0), 0.42, clampf(wide - 2.0 * edge, 3.4, 15.0))
		var sz := Vector2(size.x, size.z) if a == 0 else Vector2(size.z, size.x)
		if _set_out([[d, size, Rect2(s.box.get_center() - sz * 0.5, sz), 0 if a == 0 else 3, 0.0]]) > 0:
			break
	_add("sc_guard", 1.0, "any", [], {}, 0.4)
	_add("sc_kickboards", 1.0)
	_add_all([["sc_waitbench", 0.9], ["sc_waitbench", 0.8], ["hp_linencart", 0.6], ["sc_kickboards", 0.6], ["bigbin", 0.6]])
	_hang("sc_mascot", 1, false)
	_hang("sc_name", 1, false)
	_hang("sc_clock", 1, false)
	_hang("hp_aed", 1, false)
	_hang("firstaid", 1, false)
	var end := _side_wall(1 if a == 0 else 2)
	if s.height > 3.6:
		_mount(end, (float(end.t0) + float(end.t1)) * 0.5, "sc_scoreboard", minf(3.0, s.height - 1.8))
		for q in 3:
			_mount(end, (float(end.t0) + float(end.t1)) * 0.5 + (2.4 + q * 1.2), "sc_banner", minf(3.0, s.height - 1.5))


# ------------------------------------------------------------------ the auditorium

func _auditorium() -> void:
	# The stage across the end farthest from the doors.
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var ends := [_side_wall(3 if a == 0 else 0), _side_wall(1 if a == 0 else 2)]
	ends.sort_custom(func(m, n): return _from_door(m) > _from_door(n))
	var d := _choose("sc_stage")
	var front := {}
	var deep := 0.0
	for w: Dictionary in ends:
		for z: float in [minf(6.5, s.box.size[a] * 0.30), minf(4.5, s.box.size[a] * 0.25), 3.4]:
			for x: float in [0.02, 1.1, 1.8]:
				var size := Vector3(minf(float(w.t1) - float(w.t0) - 2.0 * x, 18.0), 0.96, z)
				var m := (float(w.t0) + float(w.t1)) * 0.5
				if size.x > 4.5 and _set_out([[d, size, S.strip(w, m - size.x * 0.5, m + size.x * 0.5, 0.02, 0.02 + z), int(w.side), 0.0]]) > 0:
					front = w
					deep = z
					break
			if not front.is_empty():
				break
		if not front.is_empty():
			break
	if front.is_empty():
		front = ends[0]
	# Seats in blocks with aisles between.
	var seats := _choose("sc_seats")
	var wide := float(front.t1) - float(front.t0)
	var blocks := 1 if wide < 9.0 else (2 if wide < 17.0 else 3)
	var one := (wide - 2.0 * 0.95 - (blocks - 1) * 1.1) / blocks
	one = snappedf(minf(one, 8.0), 0.01)
	var size := Vector3(one, 0.92, 0.72)
	var z := deep + 1.5
	var from := (float(front.t0) + float(front.t1) - blocks * one - (blocks - 1) * 1.1) * 0.5
	var row := 0
	while z + size.z < s.box.size[a] - 1.1 and row < 40:
		var list := []
		# An aisle across every ten rows.
		if row % 11 != 10:
			for q in blocks:
				var t := from + q * (one + 1.1)
				list.append([seats, size, S.strip(front, t, t + one, z, z + size.z), (int(front.side) + 2) % 4, 0.0])
			_set_out(list)
		z += 0.98
		row += 1
	_add("sc_lectern", 0.6)
	_add("piano", 0.7, "corner")
	_add_all([["sc_chairstack", 0.7], ["bigbin", 0.6]])
	_hang("extinguisher", 1, false)
	_hang("sc_mascot", 1, false)
	_hang("sc_clock", 1, false)
	_hang("sc_posterteens", 2, false)


## Behind an auditorium: costumes, scenery being built, everything that the last play left.
func _backstage() -> void:
	for id: String in ["ml_wallrack", "ml_wallrack", "ml_dummies", "ml_drums" if rng.randf() < 0.4 else "ml_wallrack"]:
		if s.area > 45.0 or rng.randf() < 0.5:
			_piece(Cat.design(id))
	if s.area > 110.0:
		_rows(_side_wall(rng.randi() % 4), "sc_bench", 2.6, 1.4, 1.6, 1, 2.0, 1, 1.6)
	for _n in clampi(int(s.area / 60.0), 1, 4):
		_add("sc_lumber", 0.8)
	_add_all([["sc_supplies", 1.0], ["piano", 0.6], ["olocker", 0.9], ["sc_chairstack", 1.0], ["toolchest", 0.8], ["sc_riser", 0.7 if s.area > 90.0 else 0.0], ["sc_lectern", 0.6], ["osofa", 0.6], ["sc_timpani", 0.3], ["paperbox", 0.8], ["bigbin", 1.0], ["sc_easel", 0.5], ["sc_chairstack", 0.7],
		["sc_janitorshelf", 0.6], ["paperbox", 0.6]])
	for _n in clampi(int(s.area / 40.0), 0, 4):
		_loose("paperbox")
	_hang("mf_mirror", clampi(int(s.area / 40.0), 1, 3), false)
	_hang("extinguisher", 1, false)
	_hang("sc_posterteens", 3, false)
	_hang("sc_clock", 1, false)
