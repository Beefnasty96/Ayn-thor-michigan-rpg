class_name HotelFurnish
extends SchoolFurnish
## Decides what stands where in a hotel, from the designs of FurnitureHotel: beds with a stand on each side and the television
## across from them, the front desk with the keys behind it, rows of slot machines, round tables in the ballroom, the pool.
## The rooms are HotelRooms'; how a room is filled and checked is HomeFurnish's.

const HOTEL_SAME := ["guest", "stackchair", "taskchair", "breaktable", "loungechair", "osofa", "mf_stall", "mf_washstand", "toilet", "tub", "chair"]
const HOTEL_MUST := {"ho_king": "ho_bed", "ho_queens": "ho_bed", "ho_suite": "ho_bed", "ho_innroom": "ho_bed", "ho_motel": "ho_bed", "ho_guest": "ho_bed", "ho_front": "ho_anycounter", "ho_bath": "toilet",
	"ho_lobby": "ho_anycounter", "ho_breakfast": "ho_table", "ho_restaurant": "ho_tablecloth", "ho_bar": "ho_table", "ho_kitchen": "mf_grill", "ho_ice": "ho_ice", "ho_linen": "hp_linenshelf",
	"ho_laundry": "hp_washer", "ho_gym": "sc_dumbbells", "ho_rest": "mf_stall", "ho_arcade": "mf_games", "ho_casino": "ho_slots", "ho_ballroom": "ho_round", "ho_dining": "ho_tablecloth"}
const HOTEL_SET := ["ho_pool", "ho_tub", "ho_slide", "ho_slots", "ho_cards", "ho_roulette", "ho_cage", "ho_round", "ho_dance", "ho_bar", "ho_table", "ho_tablecloth", "ho_counter", "ho_countersmall", "ho_king", "ho_queen",
	"ho_double", "ho_stand", "ho_rail", "ho_name", "ho_keys", "ho_fire", "ho_signcasino", "sc_stage", "sc_lectern"]

var _bedding := {}
var _ink := Color.WHITE
var _bath := {}                    ## how its bathrooms look


func _taste(e: Dictionary) -> Dictionary:
	_site = e.hosp
	_hosp = int(_site.i)
	_colors = Hotels.colors(_site)
	_color = _colors[0]
	_ink = _colors[1]
	_low = false
	_old = false
	_bedding = HotelMaker.taste(_site)
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	var out := company(hash([_site.x, "hotel"]), "office")
	var r := RandomNumberGenerator.new()
	r.seed = hash([_site.x, _site.y0])
	for group: String in HOTEL_SAME:
		out.same[group] = Cat.choose(r, group).id
	if _site.k != "i":
		out.same.tub = "tub_curtain"
	out.cloth = Color((_colors[2] as Color).darkened(0.1), [K.TWEED, K.VELVET, K.LEATHER][r.randi() % 3] / 255.0)
	_bath = Cat.look(r, Cat.design("vanity_1"), St.pick(r, ["contemporary", "midcentury", "modern", "budget", "colonial"]))
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	var id := String(d.id)
	if id.begins_with("ho_") or id.begins_with("sc_"):
		return {"title": "", "hue": _color, "hue2": _colors[2], "ink": _ink, "theme": _hosp, "site": _site, "room": s.height, "taste": _bedding}
	if id.begins_with("vanity") or id.begins_with("medicine"):
		return _bath
	return super(d, own)


func _fixed(group: String) -> bool:
	return super(group) or group in HOTEL_SET


func _stays(d: Dictionary) -> bool:
	return super(d) or HOTEL_MUST.values().has(d.g[0]) or d.g[0] in HOTEL_SET or d.g[0] in ["toilet", "tub", "vanity"]


func _fill(e: Dictionary) -> void:
	var use := String(e.use).trim_prefix("ho_")
	match use:
		"king": _guest_room("ho_king", 1)
		"queens": _guest_room("ho_queen", 2)
		"suite": _suite()
		"innroom": _inn_room()
		"motel": _guest_room("ho_king" if absi(hash([_site.x, s.box.position])) % 3 == 0 else "ho_double", 1 if absi(hash([_site.x, s.box.position])) % 3 == 0 else 2)
		"guest": _guest_room("ho_queen", 1)
		"front": _motel_office()
		"nook": _nook()
		"bath": _hotel_bath()
		"hall": _hotel_hall()
		"lobby": _hotel_lobby()
		"parlor": _parlor()
		"breakfast": _breakfast()
		"restaurant", "dining": _restaurant()
		"bar": _bar_room()
		"kitchen": _school_kitchen()
		"office", "security": _back_office(use == "security")
		"rest": _guests_restroom()
		"pool", "water": _pools(use == "water")
		"gym": _fitness()
		"laundry": _guest_laundry()
		"business": _business()
		"linen", "luggage": _linen(use == "luggage")
		"meeting": _hotel_meeting()
		"market": _market()
		"arcade": _arcade()
		"ice": _ice_room()
		"casino": _casino()
		"ballroom": _ballroom()
		_: _cupboard("storage")
	var must: String = HOTEL_MUST.get(e.use, "")
	if must == "" or pieces.any(func(p): return must in p.d.g):
		return
	if must == "ho_bed":
		if _one_bed("ho_twin", []) < 0 and _add("ho_twin", 1.0, "any", [], {}, 0.12) < 0:
			_loose("ho_twin")
	elif _add(must, 1.0, "any", [], {}, 0.3) < 0 and _loose(must) < 0:
		_middle(must, 0.3)


# ------------------------------------------------------------------ guest rooms

## A wall for `n` beds side by side: long enough, best without windows. Returns [wall, from, spare].
func _bed_wall(group: String, n: int) -> Array:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var wide := size.x * n + 0.62 * (n - 1)
	var best := []
	for w: Dictionary in s.walls:
		var deep: float = s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
		if deep < size.z + 0.55:
			continue
		for x: Array in _spans(w, size.z, 0.0, 1.3, 0.25):
			var spare := float(x[1]) - float(x[0]) - wide
			if spare < 0.0:
				continue
			var score := minf(spare, 1.8) - 0.8 * (w.windows as Array).size() - (0.0 if deep > size.z + 1.2 else 1.0) + rng.randf() * 0.2
			if best.is_empty() or score > best[3]:
				best = [w, float(x[0]), spare, score, size, d]
	return best


func _one_bed(group: String, look: Array) -> int:
	var n := _place_bed(group)
	if n < 0:
		n = _add(group, 1.0, "middle", look, {}, 0.3)
	return n


## Beds, stands, television and desk as every hotel has them.
func _guest_room(group: String, n: int) -> void:
	var beds := []
	for try: Array in [[group, n], ["ho_double", n], ["ho_queen", 1], ["ho_double", 1], ["ho_twin", 1]]:
		var f := _bed_wall(try[0], try[1])
		if f.is_empty():
			continue
		var size: Vector3 = f[4]
		var between := 0.62 if try[1] > 1 else 0.0
		var t: float = f[1] + minf(float(f[2]) * 0.5, 0.75 if try[1] > 1 else 9.0)
		for q: int in try[1]:
			var x := t + q * (size.x + between)
			var r := S.strip(f[0], x, x + size.x, 0.01, 0.01 + size.z)
			if s.holds(r) and _clear(r) and _way_past(r):
				beds.append(_against(f[0], x, f[5], size, _look(f[5]), 0.0, 0.01))
		if not beds.is_empty():
			break
	if beds.is_empty():
		var b := _one_bed("ho_double", [])
		if b < 0:
			b = _one_bed("ho_twin", [])
		if b >= 0 and pieces[b].has("wall"):
			beds.append(b)
	if not beds.is_empty():
		_stands(beds)
		_across(beds)
	_room_things(beds)


## A stand between two beds, or one on each side.
func _stands(beds: Array) -> void:
	var w: Dictionary = pieces[beds[0]].wall
	var d := _choose("ho_stand")
	var size := Cat.size(rng, d)
	var spots := []
	if beds.size() > 1:
		spots.append((float(pieces[beds[0]].t) + float(pieces[beds[0]].s.x) + float(pieces[beds[1]].t)) * 0.5 - size.x * 0.5)
	else:
		var b: Dictionary = pieces[beds[0]]
		spots = [float(b.t) - 0.14 - size.x, float(b.t) + float(b.s.x) + 0.14]
	for t: float in spots:
		var r := S.strip(w, t, t + size.x, 0.01, 0.01 + size.z)
		if s.holds(r) and _clear(r) and _fits_wall(w, t, size):
			_against(w, t, d, size, _look(d), 0.0, 0.01)
	# Pictures over the beds.
	for b: int in beds:
		var p: Dictionary = pieces[b]
		_mount(w, float(p.t) + float(p.s.x) * 0.5, "picture", 1.48)


## The dresser with the television on the wall the beds look at.
func _across(beds: Array) -> void:
	var b: Dictionary = pieces[beds[0]]
	var side_ := (int(b.wall.side) + 2) % 4
	var walls := s.walls.filter(func(w): return int(w.side) == side_)
	if not walls.is_empty() and _add("ho_dresser", 1.0, "middle", walls, {}, 0.5) >= 0:
		return
	_add("ho_dresser", 1.0, "any", [], {}, 0.5)


func _room_things(beds: Array) -> void:
	var glass := s.walls.filter(func(w): return not (w.windows as Array).is_empty())
	if not glass.is_empty() and _site.k != "i":
		_add("ho_ptac", 1.0, "any", glass, {}, 0.3)
	var desk := _add("ho_desk", 0.9, "any", [], {}, 0.6)
	_seat_at(desk, "taskchair")
	_add("ho_luggage", 0.85, "any", [], {}, 0.4)
	_hang("ho_rail", 1, false)
	if s.area > 17.0:
		_add("loungechair", 0.8, "corner")
	_add("floorlamp", 0.4, "corner")
	_add("smalltrash", 0.8)
	_hang("mirror", 1 if rng.randf() < 0.7 else 0)
	_hang("picture", 1 if beds.is_empty() or rng.randf() < 0.6 else 0)
	_hang("ho_signroom", 1, false)


## A bed, and a corner to sit and cook in.
func _suite() -> void:
	_guest_room("ho_king" if rng.randf() < 0.6 else "ho_queen", 1 if s.area < 34.0 or rng.randf() < 0.5 else 2)
	if s.area > 20.0:
		_add("sc_kitchenette", 0.0)
		var sofa := _add("osofa", 1.0, "any", [], {}, 0.6)
		if sofa >= 0:
			_seat_before(sofa, "coffee", 0.35)
		_add("fridge", 0.9, "corner")
		_add("base2", 0.8)
	if s.area > 27.0:
		_tables("ho_table", "chair", 1, 0.5)
	_add("plant", 0.6, "corner")


func _inn_room() -> void:
	_guest_room("ho_queen", 1)
	_add_all([["dresser", 0.5], ["armchair", 0.7], ["bookcase", 0.2]])
	_rug("rug", s.box.get_center(), s.box.size.x > s.box.size.y)
	_hang("picture", 2)


func _hotel_bath() -> void:
	var toilet := -1
	var v := -1
	for try in 8:
		var before := _mark()
		if try < 6 and s.area > 3.4:
			_add("tub", 1.0, "corner" if try % 2 == 0 else "any", [], {}, 0.0)
		toilet = _add("toilet", 1.0, "corner" if try % 3 == 0 else "any", [], {}, 0.40 if try < 4 else 0.2)
		v = _add("vanity", 1.0, "corner" if try % 3 else "any", [], _bath, 0.38 if try < 4 else 0.2)
		if toilet >= 0 and v >= 0 or try == 7:
			break
		_undo(before)
	if v >= 0:
		_hang_over(pieces[v], "mirror", _bath)
	if toilet >= 0:
		_hang_over(pieces[toilet], "ho_towels", _look(_choose("ho_towels")))
	_add("bathtrash", 0.8)


## What is left at the end of a motel: ice, brooms, or things that broke.
func _nook() -> void:
	if minf(s.box.size.x, s.box.size.y) > 1.5 and rng.randf() < 0.5:
		_ice_room()
		return
	_linen(false)


# ------------------------------------------------------------------ the lobby

func _motel_office() -> void:
	var n := _desk_before(["ho_countersmall"], rng.randf_range(1.05, 1.25))
	if n >= 0 and pieces[n].has("wall"):
		_hang_at(pieces[n].wall, "ho_keys")
	if not pieces.any(func(p): return p.d.k == "ho_keys"):
		_hang("ho_keys", 1, false)
	_add("ho_leaflets", 1.0)
	_chair_row("guest", 2)
	_add_all([["vending", 0.8], ["ocoffee", 0.7], ["endtable", 0.4], ["osafe", 0.4]])
	_add("oplant", 0.7, "corner")
	_hang("ho_signroom", 1, false)
	_hang("wallclock", 1, false)
	_hang("picture", 1)
	_hang("extinguisher", 1, false)


func _hotel_lobby() -> void:
	var n := _desk_before(["ho_counter", "ho_countersmall"], rng.randf_range(1.15, 1.35))
	if n >= 0:
		var w: Dictionary = _wall_behind(n)
		if not w.is_empty():
			var c: Vector2 = (pieces[n].at as Rect2).get_center()
			var o := S.seen_from(w, Rect2(c, Vector2.ZERO))
			_mount(w, float(o[0]), "ho_name", minf(2.12, s.height - 0.40))
			_mount(w, float(o[0]), "ho_keys" if _site.k in ["i", "h"] and rng.randf() < 0.7 else "picture", 1.25)
	if s.area > 26.0 and (_site.l in ["log", "stone", "alpine", "knotty", "tudor", "shingle"] or _site.k in ["r", "i"]) or s.area > 60.0 and rng.randf() < 0.35:
		_add("ho_fire", 1.0, "middle", [], {}, 0.8)
	_seat_groups(clampi(int(s.area / 22.0), 1, 5))
	_add("ho_leaflets", 1.0)
	_add_all([["ocoffee", 0.7], ["entry", 0.5], ["vending", 0.25], ["loungechair", 0.6]])
	for _n in clampi(int(s.area / 24.0), 1, 4):
		_add("oplant", 0.9, "corner")
	_hang("ho_name", 1 if not pieces.any(func(p): return p.d.k == "ho_name") else 0, false)
	_hang("ho_signway", 1, false)
	_hang("picture", clampi(int(s.area / 16.0), 1, 5))
	_hang("wallclock", 1, false)
	_hang("extinguisher", 1, false)
	_hang("hp_aed", 1 if rng.randf() < 0.6 else 0, false)


## The wall that piece n has its back to.
func _wall_behind(n: int) -> Dictionary:
	for w: Dictionary in s.walls:
		if int(w.side) != int(pieces[n].side):
			continue
		var o := S.seen_from(w, pieces[n].at)
		if float(o[0]) + float(pieces[n].s.x) > float(w.t0) and float(o[0]) < float(w.t1):
			return w
	return {}


## Sofas with a low table before them, chairs across.
func _seat_groups(n: int) -> void:
	for _q in n:
		var sofa := _add("osofa", 1.0, "any", [], {}, 1.2)
		if sofa < 0:
			break
		_seat_before(sofa, "coffee", 0.40)
		_next_to(sofa, "endtable", 0.06, 0.0, 0.7)
		_add("loungechair", 0.8, "any", [], {}, 0.5)


func _parlor() -> void:
	if rng.randf() < 0.75:
		_add("ho_fire" if s.height > 2.45 else "sideboard", 1.0, "middle", [], {}, 0.8)
	if _desk_before(["ho_countersmall"], 1.0) < 0:
		_add("sideboard", 1.0)
	_seat_groups(2)
	_add_all([["piano", 0.6], ["bookcase", 0.9], ["clock", 0.6], ["armchair", 0.9], ["armchair", 0.6], ["curio", 0.4], ["ho_leaflets", 0.7]])
	_add("plant", 0.8, "corner")
	_rug("rug", s.box.get_center(), s.box.size.x > s.box.size.y)
	_hang("picture", 4)


func _hotel_hall() -> void:
	var narrow := minf(s.box.size.x, s.box.size.y) < 1.75
	if not narrow:
		_add("entry", 0.5, "any", [], {}, 0.9)
		_along("ho_cart", 0.55 if s.area > 24.0 else 0.0)
		_add("oplant", 0.4, "corner", [], {}, 0.8)
	_hang("ho_signway", clampi(int(s.area / 60.0), 1, 3), false)
	_hang("picture", clampi(int(s.area / 14.0), 1, 9), false)
	_hang("extinguisher", clampi(int(s.area / 80.0), 1, 3), false)
	_add("otrash", 0.4)


# ------------------------------------------------------------------ to eat

func _breakfast() -> void:
	var b := _add("ho_buffet", 1.0, "middle", [], {}, 1.0)
	if s.area > 40.0:
		_add("ho_buffet", 0.8, "any", [], {}, 1.0)
	_hang("ho_signbreakfast", 1, false)
	_add_all([["mf_fountain", 0.4 if b >= 0 else 1.0], ["bigbin", 1.0], ["mf_highchair", 0.0]])
	_tables("ho_table", "chair" if _hosp % 2 else "stackchair", clampi(int(s.area / 5.5), 1, 14), 0.55)
	_hang("wallscreen" if rng.randf() < 0.6 else "picture", 1)
	_add("oplant", 0.8, "corner")
	_hang("picture", 2)
	_hang("wallclock", 1, false)


func _restaurant() -> void:
	if s.area > 70.0 and rng.randf() < 0.6:
		_bar_at()
	_add("lectern", 0.7)
	_add("sideboard", 1.0, "any", [], {}, 0.8)
	_tables("ho_tablecloth", "chair", clampi(int(s.area / 6.0), 2, 34), 0.55)
	if s.area > 120.0:
		_add("piano", 0.5, "corner")
	for _n in 3:
		_add("oplant", 0.8, "corner")
	_hang("picture", clampi(int(s.area / 18.0), 2, 7))
	_hang("extinguisher", 1, false)


## The bar along a wall, stools before it.
func _bar_at() -> int:
	var n := _add("ho_bar", 1.0, "middle", [], {}, 0.9)
	if n < 0:
		n = _add("ho_bar", 1.0, "any", [], {}, 0.5)
	if n < 0 or not pieces[n].has("wall"):
		return -1
	var p: Dictionary = pieces[n]
	var d := _choose("highchair")
	var size := Cat.size(rng, d)
	var many := int(float(p.s.x) / 0.72)
	for q in many:
		var t := float(p.t) + float(p.s.x) * (q + 0.5) / many
		var z := float(p.s.z) + 0.05
		var r := S.strip(p.wall, t - size.x * 0.5, t + size.x * 0.5, z, z + size.z)
		if s.holds(r) and _clear(r, r.grow(0.6)):
			_put(d, size, _look(d), r, (int(p.wall.side) + 2) % 4, 0.0, -1, rng.randf_range(-0.5, 0.5))
	return n


func _bar_room() -> void:
	_bar_at()
	_tables("ho_table", "chair", clampi(int(s.area / 8.0), 1, 8), 0.55)
	_add("mf_games", 0.5)
	_add("osofa", 0.4, "any", [], {}, 0.8)
	_add("oplant", 0.6, "corner")
	_hang("wallscreen", 1)
	_hang("picture", 3)


# ------------------------------------------------------------------ behind the scenes and for the guests

func _back_office(cameras: bool) -> void:
	var n := _add("smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n)
	if cameras:
		_add("pd_wallscreens", 1.0)
		_hang("pd_wallscreens", 1, false)
	_add_all([["osafe", 1.0], ["vfile", 1.0], ["lateral", 0.6], ["copier", 0.4], ["olocker", 0.4], ["otrash", 1.0]])
	_hang("ho_keys", 1, false)
	_hang("pinboard", 1, false)


func _guests_restroom() -> void:
	_school_restroom(rng.randf() < 0.5)


func _fitness() -> void:
	_piece(Cat.design("cl_treadmill"))
	for _n in clampi(int(s.area / 12.0), 1, 4):
		_piece(Cat.design("cl_treadmill"))
	_add("sc_dumbbells", 1.0)
	_add("sc_benchpress", 0.8 if s.area > 20.0 else 0.0, "any", [], {}, 0.5)
	_add_all([["hp_ballrack", 0.7], ["ocooler", 1.0], ["hp_linencart", 0.4], ["bigbin", 0.6]])
	_hang("mf_mirror", clampi(int(s.area / 10.0), 1, 4), false)
	_hang("wallscreen", 1)
	_hang("wallclock", 1, false)


func _guest_laundry() -> void:
	for _n in clampi(int(s.area / 6.0), 1, 4):
		_add("hp_washer")
	for _n in clampi(int(s.area / 7.0), 1, 3):
		_add("washer")
	_add_all([["hp_laundrycart", 1.0], ["hp_linenshelf", 0.8], ["ho_cart", 0.7], ["mf_steel", 0.6], ["guest", 0.7], ["vending", 0.3]])


func _business() -> void:
	for _n in clampi(int(s.area / 5.0), 1, 4):
		var n := _add("smalldesk", 1.0)
		_seat_at(n, "taskchair")
		_things_on(n)
	_add_all([["copier", 0.9], ["printstand", 0.6], ["otrash", 1.0]])
	_hang("picture", 2)


func _linen(luggage: bool) -> void:
	if luggage:
		for _n in clampi(int(s.area / 2.5), 2, 7):
			_piece(Cat.design("ho_suitcase"))
		_add_all([["shelving", 1.0], ["shelving", 0.6]])
		return
	for _n in clampi(int(s.area / 4.0), 1, 5):
		_add("hp_linenshelf", 1.0)
	_add_all([["ho_cart", 1.0], ["ho_cart", 0.5 if s.area > 12.0 else 0.0], ["hp_laundrycart", 0.6], ["janitor", 0.5], ["mf_mop", 0.6]])


func _hotel_meeting() -> void:
	_meeting()
	_hang("picture", 1)


func _market() -> void:
	_add_all([["mf_fridge", 1.0], ["am_cold", 0.0], ["vending", 1.0], ["vending", 0.7], ["ho_leaflets", 0.6], ["supplyshelf", 0.8], ["hp_giftshelf", 1.0], ["hp_giftshelf", 0.8]])
	_hang("ho_signice", 1, false)


func _ice_room() -> void:
	_add("ho_ice", 1.0, "any", [], {}, 0.5)
	_add_all([["vending", 1.0], ["vending", 0.6], ["otrash", 0.7]])
	_hang("ho_signice", 1, false)


func _arcade() -> void:
	for _n in clampi(int(s.area / 5.0), 2, 16):
		_add("mf_games", 1.0, "any", [], {}, 0.7)
	_add("cl_game", 1.0)
	_middle("ho_table", 0.6)
	_hang("ho_signcasino", 1 if s.area > 40.0 else 0, false)


# ------------------------------------------------------------------ the big halls

func _pools(water: bool) -> void:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var long := s.box.size[a]
	var wide := s.box.size[1 - a]
	if water and s.height > 4.6:
		for _n in clampi(int(s.area / 260.0), 1, 4):
			var d := _choose("ho_slide")
			var size := Cat.size(rng, d)
			size.y = clampf(s.height - 0.35, 3.6, 6.4)
			for w: Dictionary in _shuffled(s.walls):
				var put := false
				for x: Array in _spans(w, size.z, 0.0, 2.2, 0.8):
					if float(x[1]) - float(x[0]) < size.x + 0.4 or put:
						continue
					for t: float in [float(x[0]) + 0.15, float(x[1]) - size.x - 0.15]:
						if not put and _set_out([[d, size, S.strip(w, t, t + size.x, 0.12, 0.12 + size.z), int(w.side), 0.0]]) > 0:
							put = true
				if put:
					break
	var pool := _choose("ho_pool")
	var made := 0
	for edge: float in [2.1, 1.6, 1.2, 1.0]:
		if made > 0:
			break
		var size := Vector3(clampf(long - 2.0 * edge, 2.6, 13.0 if not water else 11.0), 0.35, clampf(wide - 2.0 * edge, 2.2, 7.0))
		if water:
			size = Vector3(minf(size.x, 8.0), 0.35, minf(size.z, 5.0))
		var sz := Vector2(size.x, size.z) if a == 0 else Vector2(size.z, size.x)
		# A water park has as many as there is room for, with ways between them.
		var many := Vector2i(clampi(int((long - 5.0) / (size.x + 3.6)), 1, 4), clampi(int((wide - 4.0) / (size.z + 4.4)), 1, 3)) if water else Vector2i.ONE
		for q in many.x * many.y:
			var c := Vector2(((q % many.x) + 0.5) / many.x - 0.5, (q / many.x + 0.5) / many.y - 0.5) * Vector2(long, wide)
			c = c if a == 0 else Vector2(c.y, c.x)
			made += _set_out([[pool, size, Rect2(s.box.get_center() + c - sz * 0.5, sz), 0 if a == 0 else 3, 0.0]])
	if s.area > 80.0 or made == 0:
		for _n in (2 if water else 1):
			_add("ho_tub", 1.0, "corner", [], {}, 0.5)
	if water and s.area > 300.0:
		for _n in clampi(int(s.area / 60.0), 4, 24):
			_loose("ho_lounger")
	for _n in clampi(int(s.area / 14.0), 2, 14):
		_add("ho_lounger", 1.0, "any", [], {}, 0.4)
	_add_all([["hp_linencart", 1.0], ["bigbin", 0.8], ["sc_guard", 0.9 if water else 0.2]])
	_hang("ho_signpool", 2 if s.area > 90.0 else 1, false)
	_hang("wallclock", 1, false)
	_hang("ho_name", 1 if water or rng.randf() < 0.4 else 0, false)
	for _n in 2:
		_add("oplant", 0.7, "corner")
	if water:
		_tables("ho_table", "stackchair", 5, 0.6)
		for _n in clampi(int(s.area / 250.0), 0, 6):
			_loose("oplant")


## Rows of machines along the walls and back to back in the middle, tables for cards, the cage.
func _casino() -> void:
	_add("ho_cage", 1.0, "middle", [], {}, 1.1)
	if s.area > 150.0:
		var n := _add("ho_bar", 1.0, "middle", [], {}, 1.0)
		if n >= 0:
			_hang("wallscreen", 2)
	_hang("ho_signcasino", clampi(int(s.area / 120.0), 1, 5), false)
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var cards := _choose("ho_cards")
	var wheel := _choose("ho_roulette")
	# The pit in the middle, islands of machines round it, farther from each other the larger the hall is.
	var pit := Rect2(s.box.get_center(), Vector2.ZERO).grow_individual(minf(s.box.size.x * 0.24, 13.0), minf(s.box.size.y * 0.24, 8.0), minf(s.box.size.x * 0.24, 13.0), minf(s.box.size.y * 0.24, 8.0))
	if s.area > 90.0:
		var y := pit.position.y
		var row := 0
		while y + 1.7 < pit.end.y:
			var x := pit.position.x
			while x + 2.9 < pit.end.x:
				var d := cards if (row + int(x)) % 3 else wheel
				var size := Cat.size(rng, d)
				_set_out([[d, size, Rect2(x, y, size.x, size.z), 0, 0.0]])
				x += size.x + (1.5 if s.area < 900.0 else 2.4)
			y += 3.0 if s.area < 900.0 else 4.0
			row += 1
	const MOST := 104
	var slots := _choose("ho_slots")
	var list := []
	var size := Cat.size(rng, slots)
	size.x = 2.96
	var back := size.z * 2.0 + 0.04
	var room := maxf(s.area - (pit.get_area() if s.area > 90.0 else 0.0), 1.0)
	var wide := sqrt(maxf(1.0, room / ((size.x + 0.9) * (back + 1.7) * MOST * 0.5)))
	var y0 := s.box.position.y + 2.4
	while y0 + back < s.box.end.y - 2.0:
		var x0 := s.box.position.x + 2.2
		var q0 := 0
		while x0 + size.x < s.box.end.x - 2.0:
			for q in 2:
				var r := Rect2(x0, y0 + (size.z + 0.04 if q == 0 else 0.0), size.x, size.z)
				if list.size() < MOST and (s.area < 90.0 or not r.grow(0.9).intersects(pit)):
					list.append([slots, size, r, 0 if q == 0 else 2, 0.0])
			q0 += 1
			x0 += size.x + (0.25 if q0 % 2 else 0.25 + (size.x + 0.9) * 2.0 * (wide - 1.0) + 1.3)
		y0 += (back + 1.7) * wide
	for k in range(0, list.size(), 8):
		_set_out(list.slice(k, k + 8))
	for _n in clampi(int(s.area / 40.0), 1, 14):
		_add("ho_slots", 1.0, "any", [], {}, 0.9)
	_add_all([["wd_atm", 1.0], ["wd_atm", 0.7], ["bigbin", 1.0], ["bigbin", 0.8]])
	for _n in 4:
		_add("oplant", 0.8, "corner")
	_hang("extinguisher", 3, false)
	_hang("picture", clampi(a + int(s.area / 60.0), 1, 6))


func _ballroom() -> void:
	# The stage at the end farthest from the doors, a floor to dance on before it.
	var walls := s.walls.duplicate()
	walls.sort_custom(func(m, n): return _from_door(m) > _from_door(n))
	var d := _choose("sc_stage")
	var w := {}
	for one: Dictionary in walls:
		var long := float(one.t1) - float(one.t0)
		var size := Vector3(clampf(long * 0.5, 3.6, 9.0), 0.60, 2.8 if s.area < 160.0 else 3.8)
		if long < 6.0:
			continue
		var m := (float(one.t0) + float(one.t1)) * 0.5
		if _set_out([[d, size, S.strip(one, m - size.x * 0.5, m + size.x * 0.5, 0.02, 0.02 + size.z), int(one.side), 0.0]]) > 0:
			w = one
			var f := _choose("ho_dance")
			var fs := Cat.size(rng, f)
			fs.x = minf(fs.x, long - 1.5)
			var r := S.strip(one, m - fs.x * 0.5, m + fs.x * 0.5, size.z + 0.5, size.z + 0.5 + fs.z)
			if s.holds(r) and s.area > 110.0:
				_put(f, fs, _look(f), r, int(one.side))
				_zones.append(r.grow(-0.1))
			break
	# Round tables on a grid.
	var t := _choose("ho_round")
	var size := Cat.size(rng, t)
	var step := maxf(size.x + 0.55, sqrt(s.area / 40.0))           # (forty tables at most, all over the hall)
	var list := []
	var nx := int((s.box.size.x - 0.8) / step)
	var ny := int((s.box.size.y - 0.8) / step)
	for q in nx:
		for r in ny:
			var c := s.box.get_center() + Vector2(q - (nx - 1) * 0.5, r - (ny - 1) * 0.5) * step
			list.append([t, size, Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z)), 0, 0.0])
	for k in range(0, list.size(), 6):
		_set_out(list.slice(k, k + 6))
	_add("ho_buffet", 0.8, "any", [], {}, 0.8)
	_add_all([["sc_chairstack", 1.0], ["sc_chairstack", 0.7], ["lectern", 0.6], ["bigbin", 0.7]])
	_hang("ho_name", 1, false)
	_hang("picture", clampi(int(s.area / 40.0), 1, 5))
	_hang("extinguisher", 2, false)
	for _n in 4:
		_add("oplant", 0.8, "corner")
	if w.is_empty():
		_add("lectern", 1.0)
