class_name HospitalFurnish
extends McFatFurnish
## Decides what stands where in a hospital, from the designs of FurnitureHospital: beds with their heads to the wall and
## oxygen over them, bays with curtains between, an operating table under its lights, scanners with the desk they are run
## from, benches full of tubes. The rooms are HospitalRooms'; offices in between are OfficeFurnish's. How a room is
## filled and checked is HomeFurnish's.

## What a hospital's owner likes: chairs, stripes and doors come in this color.
const HUES := {"corewell": Color(0.16, 0.56, 0.66), "henryford": Color(0.20, 0.46, 0.78), "mclaren": Color(0.80, 0.26, 0.28), "trinity": Color(0.48, 0.38, 0.72), "mymichigan": Color(0.24, 0.62, 0.50),
	"umich": Color(0.22, 0.38, 0.70), "dmc": Color(0.26, 0.48, 0.72), "munson": Color(0.22, 0.60, 0.68), "va": Color(0.28, 0.42, 0.66), "sparrow": Color(0.30, 0.58, 0.42), "beacon": Color(0.92, 0.60, 0.24),
	"bronson": Color(0.24, 0.52, 0.72), "aspirus": Color(0.40, 0.62, 0.34), "uphs": Color(0.24, 0.50, 0.70)}
const OTHERS := [Color(0.28, 0.62, 0.60), Color(0.36, 0.56, 0.74), Color(0.52, 0.64, 0.44), Color(0.78, 0.52, 0.34), Color(0.58, 0.46, 0.68), Color(0.72, 0.36, 0.40)]
## One of each kind to a hospital.
const SAME := ["hp_recliner", "hp_bedside", "beam", "breaktable", "stackchair", "guest", "taskchair"]

## What a kind of room is there for: if nothing else fits, this does.
const MUST := {"hp_or": "hp_ortable", "hp_trauma": "hp_gurney", "hp_bay": "hp_gurney", "hp_recovery": "hp_gurney", "hp_ct": "hp_ct", "hp_mri": "hp_mri", "hp_linac": "hp_linac", "hp_xray": "hp_xray", "hp_icu": "hp_bedicu",
	"hp_ward": "hp_bed", "hp_kid": "hp_bedkid", "hp_delivery": "hp_bedbirth", "hp_nursery": "hp_bassinet", "hp_nicu": "hp_incubator", "hp_cell": "hp_bedpsych", "hp_nurse": "hp_station", "hp_lobby": "hp_reception", "hp_erwait": "hp_station",
	"hp_cath": "hp_carm", "hp_endo": "hp_endotower", "hp_exam": "hp_examtable", "hp_ultra": "hp_sono", "hp_scrub": "hp_scrubsink", "hp_pharmacy": "hp_pillshelf", "hp_lab": "hp_labbench", "hp_blood": "hp_bloodfridge", "hp_draw": "hp_drawchair",
	"hp_morgue": "hp_morgue", "hp_laundry": "hp_washer", "hp_gym": "hp_bars", "hp_ball": "hp_bars", "hp_pool": "hp_pool", "hp_tub": "hp_tub", "hp_hyper": "hp_hyper", "hp_eye": "hp_eyechair", "hp_dialysis": "hp_dialyzer", "hp_infusion": "hp_infusion",
	"hp_chapel": "hp_altar", "hp_cafe": "hp_serving", "hp_kitchen": "mf_grill", "hp_gift": "hp_till", "hp_play": "hp_playtable", "hp_restroom": "toilet", "hp_supply": "hp_supplyshelf", "hp_linen": "hp_linenshelf", "hp_eeg": "hp_ecg", "hp_stress": "hp_ecg"}

var _hosp := 0
var _color := Color(0.3, 0.6, 0.6)


static func hue(h: Dictionary) -> Color:
	return HUES[h.o] if HUES.has(h.o) else OTHERS[int(h.i) % OTHERS.size()]


func _taste(e: Dictionary) -> Dictionary:
	_hosp = int(e.get("hosp", 0))
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	_color = hue(Hospital.all()[_hosp])
	var out := company(hash([_hosp, "hospital"]), "hospital")
	var r := RandomNumberGenerator.new()
	r.seed = _hosp
	for group: String in SAME:
		out.same[group] = Cat.choose(r, group).id
	out.cloth = Color(_color.darkened(0.1), (K.LEATHER if r.randf() < 0.6 else K.TWEED) / 255.0)
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).begins_with("hp_"):
		return super(d, own)
	return {"title": "", "hue": _color, "theme": _hosp}


func _stays(d: Dictionary) -> bool:
	return super(d) or String(d.k) == "hp_bed" or MUST.values().has(d.g[0])


## (A bed can stand along a narrow room.)
func _spare() -> float:
	return 0.75 - maxf(0.0, maxf(s.box.size.x, s.box.size.y) - minf(s.box.size.x, s.box.size.y))


## No McFatface signs on the kitchen's refrigerators.
func _choose(group: String, most_w := INF) -> Dictionary:
	var d := super(group, most_w)
	for _try in 8:
		if not d.get("glass", false) or not group.begins_with("mf_"):
			break
		d = super(group, most_w)
	return d


func _fixed(group: String) -> bool:
	return super(group) or group in ["hp_reception", "hp_station", "hp_ortable", "hp_overbed", "hp_mayo", "hp_backtable", "hp_anesthesia", "hp_pew"]


func _fill(e: Dictionary) -> void:
	match String(e.use).trim_prefix("hp_"):
		"lobby": _lobby()
		"erwait": _emergency_wait()
		"hall": _corridor()
		"wait": _wait_room()
		"gift": _gift_shop()
		"security": _security()
		"restroom": _toilets()
		"supply": _supplies("hp_supplyshelf", [["hp_treatcart", 0.6], ["hp_isocart", 0.5], ["hp_oxygen", 0.7], ["hp_ivpole", 0.6], ["hp_ivpole", 0.4], ["hp_wheelchair", 0.4], ["hp_walker", 0.4], ["hp_commode", 0.3]])
		"linen": _supplies("hp_linenshelf", [["hp_linencart", 1.0], ["hp_hamper", 0.8], ["hp_warmcab", 0.4]])
		"trauma": _trauma()
		"bay": _bays("hp_gurney", 0.5)
		"recovery": _bays("hp_gurney", 0.8)
		"nurse": _nurses()
		"ct": _scanner("hp_ct")
		"mri": _scanner("hp_mri")
		"linac": _scanner("hp_linac")
		"xray": _xray_room()
		"ultra": _ultrasound_room()
		"or": _operating_room()
		"scrub": _scrub_room()
		"locker": _lockers()
		"icu": _patient("hp_bedicu", true)
		"ward": _patient("hp_bed", false)
		"kid": _patient("hp_bedkid", false, true)
		"lounge": _staff_lounge()
		"nursery": _babies("hp_bassinet", 10)
		"nicu": _babies("hp_incubator", 6)
		"delivery": _delivery()
		"play": _play_room()
		"day": _day_room()
		"cell": _cell()
		"group": _circle()
		"pharmacy": _pharmacy()
		"cafe": _cafe()
		"kitchen": _hospital_kitchen()
		"pantry": _pantry_room()
		"lab": _laboratory()
		"draw": _draw_room()
		"blood": _blood_bank()
		"gym": _therapy()
		"ball": _therapy(true)
		"pool": _pool_room()
		"exam": _exam()
		"chapel": _chapel()
		"records": _records()
		"infusion": _recliners("hp_infusion", "hp_ivpole")
		"dialysis": _recliners("hp_recliner", "hp_dialyzer")
		"cath": _cath_lab()
		"stress": _stress_room()
		"eeg": _patient("hp_bed", false, false, "hp_ecg")
		"tub": _tub_room()
		"cast": _cast_room()
		"endo": _endoscopy()
		"hyper": _hyperbaric()
		"eye": _eye_doctor()
		"morgue": _morgue()
		"laundry": _laundry_room()
		"shop": _workshop()
		_: _cupboard("storage")
	if MUST.has(e.use) and not pieces.any(func(p): return MUST[e.use] in p.d.g):
		if _add(MUST[e.use], 1.0, "any", [], {}, 0.3) < 0:
			_middle(MUST[e.use], 0.35)
	_everywhere(String(e.use))


# ------------------------------------------------------------------ helpers

## Beside, before or behind piece n: x to its right, z forward from its middle. turn: quarters it faces to the left of n's way.
func _by(n: int, group: String, x: float, z: float, turn := 0, spin := 0.0) -> int:
	if n < 0:
		return -1
	var p: Dictionary = pieces[n]
	var f := S.inward(p.side)
	var right := Vector2(f.y, -f.x)
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var side := (int(p.side) + turn) % 4
	var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
	var c: Vector2 = (p.at as Rect2).get_center() + right * x + f * z
	var r := Rect2(c - sz * 0.5, sz)
	if not s.holds(_turned(r, spin)) or _blocked.any(func(b): return b.intersects(r)) or _solids.any(func(b): return b.intersects(r)) or not _way_past(_turned(r, spin), d.has("lb")):
		return -1
	return _put(d, size, _look(d), r, side, 0.0, -1, spin)


## On either side of piece n, `gap` from it, its back `back` meters from n's back.
func _next_to(n: int, group: String, gap := 0.08, back := 0.02, chance := 1.0) -> int:
	if n < 0 or rng.randf() > chance:
		return -1
	var p: Dictionary = pieces[n]
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var f := S.inward(p.side)
	var right := Vector2(f.y, -f.x)
	for e: float in ([-1.0, 1.0] if rng.randf() < 0.5 else [1.0, -1.0]):
		var c: Vector2 = (p.at as Rect2).get_center() + right * e * (float(p.s.x) * 0.5 + size.x * 0.5 + gap) + f * (-float(p.s.z) * 0.5 + size.z * 0.5 + back)
		var sz := Vector2(size.x, size.z) if int(p.side) in [0, 2] else Vector2(size.z, size.x)
		var r := Rect2(c - sz * 0.5, sz)
		if s.holds(r) and not _blocked.any(func(b): return b.intersects(r)) and not _solids.any(func(b): return b.intersects(r)) and _way_past(r, d.has("lb")):
			return _put(d, size, _look(d), r, p.side)
	return -1


## In the middle of the room, or as near to it as it goes. side: which way it faces, or along the room.
func _middle(group: String, around := 0.7, side := -1) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var sides := [side]
	if side < 0:
		sides = [0, 3] if (s.box.size.x < s.box.size.y) else [3, 0]
		if rng.randf() < 0.5:
			sides = sides.map(func(q): return (int(q) + 2) % 4)
	for q: int in sides:
		var sz := Vector2(size.x, size.z) if q in [0, 2] else Vector2(size.z, size.x)
		for o: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3), Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5), Vector2(0.9, 0), Vector2(-0.9, 0),
				Vector2(0, 0.9), Vector2(0, -0.9)]:
			var r := Rect2(s.box.get_center() + o - sz * 0.5, sz)
			if _clear(r.grow(around)) and _way_past(r, d.has("lb")):
				return _put(d, size, _look(d), r, q)
	return -1


## From the ceiling over point c.
func _overhead(group: String, c: Vector2, side: int) -> void:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var y := s.height - size.y - (0.3 if group == "hp_screens" else 0.0)
	var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
	var r := Rect2(c - sz * 0.5, sz)
	if y > 1.72 and s.holds(r):
		_put(d, size, _look(d), r, side, y)


## With its long side to the wall: stretchers in a corridor.
func _along(group: String, chance := 1.0) -> int:
	if rng.randf() > chance:
		return -1
	var d := _choose(group)
	var size := Cat.size(rng, d)
	for w: Dictionary in _shuffle(s.walls.duplicate()):
		for x: Array in _shuffle(_spans(w, size.x, 0.0, maxf(size.y, d.get("tall", 0.0)), 0.8)):
			if float(x[1]) - float(x[0]) < size.z:
				continue
			var t := rng.randf_range(x[0], float(x[1]) - size.z)
			var r := S.strip(w, t, t + size.z, 0.03, size.x + 0.03)
			if s.holds(r) and _clear(r) and _way_past(r, d.has("lb")):
				var n := _put(d, size, _look(d), r, (int(w.side) + (1 if rng.randf() < 0.5 else 3)) % 4)
				return n
	return -1


## A counter `behind` meters before the wall farthest from the door, somebody's chair behind it.
func _desk_before(groups: Array, behind := 1.05) -> int:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return _from_door(a) + minf(float(a.t1) - float(a.t0), 5.0) * 0.4 > _from_door(b) + minf(float(b.t1) - float(b.t0), 5.0) * 0.4)
	for group: String in groups:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		for w: Dictionary in walls:
			for o: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]:
				var t := (float(w.t0) + float(w.t1) - size.x) * 0.5 + o
				if t < float(w.t0) + 0.02 or t + size.x > float(w.t1) - 0.02:
					continue
				var r := S.strip(w, t, t + size.x, behind, behind + size.z)
				var zone := S.strip(w, t + 0.02, t + size.x - 0.02, 0.02, behind)
				if not s.holds(S.strip(w, t, t + size.x, 0.02, behind + size.z + 0.8)) or not _clear(r) or not _clear(zone) or not _way_past(r, true):
					continue
				var n := _put(d, size, _look(d), r, int(w.side))
				_zones.append(S.strip(w, t, t + size.x, behind + size.z, behind + size.z + 0.8))
				for q in (2 if size.x > 2.0 else 1):
					var c := _choose("taskchair")
					var cs := Cat.size(rng, c)
					var m := t + size.x * (0.5 if size.x <= 2.0 else 0.3 + 0.4 * q)
					_seat(c, cs, _look(c), S.strip(w, m - cs.x * 0.5, m + cs.x * 0.5, behind - cs.z - 0.02, behind - 0.02), int(w.side), rng.randf_range(-0.4, 0.4))
				return n
	return _add(groups[-1])


## A bed, head to the wall, and what is in the wall over it. Returns its number.
func _bed_with(group: String, monitor := 1.0, walls: Array = [], where := "middle") -> int:
	var n := _add(group, 1.0, where, walls, {}, 0.6)
	if n < 0:
		n = _add(group, 1.0, "any", [], {}, 0.3)
	if n < 0 or not pieces[n].has("wall"):
		return n
	var p: Dictionary = pieces[n]
	var mid := float(p.t) + float(p.s.x) * 0.5
	_over(p.wall, mid, "hp_headwall", 0.0)
	if rng.randf() < monitor:
		_over(p.wall, mid + (0.55 if rng.randf() < 0.5 else -0.55), "hp_monitor", 0.0)
	return n


## On wall w with its middle at t, if it fits there.
func _over(w: Dictionary, t: float, group: String, up: float) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var y := float(d.hang) + up
	t = clampf(t - size.x * 0.5, float(w.t0) + 0.01, float(w.t1) - size.x - 0.01)
	if y + size.y > s.height - 0.05 or t < float(w.t0) or _doorway(w, t, t + size.x):
		return -1
	for win: Array in w.windows:
		if t < float(win[1]) and t + size.x > float(win[0]) and y < float(win[3]) and y + size.y > float(win[2]):
			return -1
	for p: Dictionary in pieces:
		if p.has("wall") and p.wall == w and float(p.y) > 0.3 and t < float(p.t) + float(p.s.x) and t + size.x > float(p.t) and y < float(p.y) + float(p.s.y) and y + size.y > float(p.y):
			return -1
	return _against(w, t, d, size, _look(d), y)


## A curtain that hangs out from the wall at t.
func _curtain_at(w: Dictionary, t: float) -> void:
	var d := _choose("hp_curtain")
	var size := Cat.size(rng, d)
	var r := S.strip(w, t - size.z * 0.5, t + size.z * 0.5, 0.05, 0.05 + size.x)
	if s.holds(r) and not _blocked.any(func(b): return b.intersects(r)) and not _solids.any(func(b): return b.intersects(r)):
		_put(d, size, _look(d), r, (int(w.side) + 1) % 4, float(d.hang))


## Things every room of a hospital has.
func _everywhere(use: String) -> void:
	if use in ["hp_hall", "hp_restroom", "hp_chapel", "hp_cell"]:
		return
	_hang("hp_sanitizer", 1, false)
	if use in ["hp_trauma", "hp_bay", "hp_recovery", "hp_or", "hp_icu", "hp_ward", "hp_kid", "hp_delivery", "hp_exam", "hp_lab", "hp_draw", "hp_dialysis", "hp_infusion", "hp_cath", "hp_endo", "hp_morgue", "hp_nicu", "hp_nursery", "hp_tub"]:
		_hang("hp_sharps", 1, false)
	if use in ["hp_exam", "hp_ward", "hp_nurse", "hp_wait", "hp_erwait", "hp_gym", "hp_cast", "hp_lounge", "hp_draw", "hp_recovery", "hp_stress", "hp_eeg", "hp_lab"]:
		_hang("hp_poster", 1 if rng.randf() < 0.75 else 0)


# ------------------------------------------------------------------ coming in

func _lobby() -> void:
	var n := _desk_before(["hp_reception", "hp_station"], rng.randf_range(1.05, 1.25))
	if n >= 0 and pieces[n].has("wall"):
		_over(pieces[n].wall, pieces[n].t, "hp_way", 0.0)
	_seats(0.55)
	if rng.randf() < 0.6:
		_add("hp_aquarium")
	_along("hp_wheelchair", 0.9)
	_add_all([["hp_wheelchair", 1.0], ["litrack", 0.8], ["oend", 0.6], ["vending", 0.6], ["otrash", 1.0], ["ocooler", 0.4], ["hp_flowers", 0.3]])
	for _n in clampi(int(s.area / 18.0), 2, 6):
		_add("oplant", 0.9, "corner")
	_hang("hp_way", 1, false)
	_hang("hp_poster", 2)
	_hang("opicture", rng.randi_range(1, 3))
	_hang("hp_aed", 1, false)
	_hang("extinguisher", 1, false)


## Rows of chairs, along the walls and back to back in the middle.
func _seats(share: float) -> void:
	for _n in clampi(int(s.area * share / 7.0), 1, 12):
		if _add("beam", 1.0, "any", [], {}, 0.7) < 0:
			break
	if s.area < 30.0:
		return
	var d := _choose("beam")
	var size := Cat.size(rng, d)
	var look := _look(d)
	for c: Vector2 in _anywhere().slice(0, 40):
		if s.area < 60.0 and pieces.filter(func(p): return p.d.id == d.id).size() > 8:
			break
		var both := Rect2(c - Vector2(size.x, size.z * 2.0 + 0.06) * 0.5, Vector2(size.x, size.z * 2.0 + 0.06))
		if _clear(both.grow(0.75)) and _way_past(both):
			_put(d, size, look, Rect2(both.position + Vector2(0, size.z + 0.06), Vector2(size.x, size.z)), 0)
			_put(d, size, look, Rect2(both.position, Vector2(size.x, size.z)), 2)


func _emergency_wait() -> void:
	_desk_before(["hp_station", "hp_station"], 1.0)
	_seats(0.8)
	_along("hp_gurney", 0.5)
	_add_all([["hp_wheelchair", 1.0], ["hp_wheelchair", 0.8], ["vending", 0.9], ["vending", 0.6], ["otrash", 1.0], ["hp_biobin", 0.4], ["litrack", 0.6], ["ocooler", 0.6], ["hp_isocart", 0.4], ["oend", 0.5]])
	_hang("hp_tv", 1, false)
	_hang("hp_way", 1, false)
	_hang("hp_aed", 1, false)
	_hang("hp_danger", 1 if rng.randf() < 0.4 else 0, false)
	_hang("extinguisher", 1, false)


func _wait_room() -> void:
	if s.area > 30.0 and rng.randf() < 0.6:
		_desk_before(["hp_station"], 1.0)
	if rng.randf() < 0.35:
		_sitting("osofa" if s.area > 20.0 else "osofasmall")
	_seats(0.7)
	_add_all([["litrack", 0.8], ["ocoffee", 0.4], ["oend", 0.7], ["vending", 0.4 if s.area > 14.0 else 0.0], ["hp_aquarium", 0.3], ["otrash", 0.9], ["hp_playtable", 0.3], ["hp_wheelchair", 0.4]])
	_add("oplant", 0.8, "corner")
	_hang("hp_tv", 1 if rng.randf() < 0.7 else 0, false)
	_hang("opicture", rng.randi_range(1, 2))


func _corridor() -> void:
	var n := clampi(int(s.area / 14.0), 1, 14)
	for q in n:
		match rng.randi() % 9:
			0, 1: _along("hp_gurney")
			2: _along("hp_bed")
			3: _add("hp_linencart")
			4: _along("hp_wheelchair")
			5: _add(["hp_isocart", "hp_crash", "hp_medcart"][rng.randi() % 3])
			6: _add(["hp_foodcart", "hp_hamper", "hp_chartrack"][rng.randi() % 3])
			7: _add("beam", 1.0, "any", [], {}, 0.7)
			_: _add("oplant")
	_hang("hp_sanitizer", clampi(n / 2, 1, 5), false)
	_hang("hp_plan", 1, false)
	_hang("hp_way", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1, false)
	_hang("hp_aed", 1 if n > 2 else 0, false)
	_hang("opicture", clampi(n / 2, 0, 4), false)
	_hang("hp_poster", clampi(n / 2, 0, 3), false)


func _gift_shop() -> void:
	_add("hp_till", 1.0)
	_add("hp_flowers", 1.0)
	for _n in clampi(int(s.area / 4.0), 2, 7):
		_add("hp_giftshelf")
	_add_all([["litrack", 1.0], ["hp_flowers", 0.6], ["minifridge", 0.6], ["hp_giftshelf", 0.8]])
	_hang("opicture", 1)


func _security() -> void:
	var n := _add("hp_console", 1.0)
	_seat_at(n, "taskchair")
	_add_all([["osafe", 0.9], ["olocker", 1.0], ["vfile", 0.8], ["ostore", 0.6], ["otrash", 1.0], ["guest", 0.7]])
	_hang("hp_plan", 1, false)
	_hang("wallclock", 1, false)


func _toilets() -> void:
	var n := _add("toilet", 1.0, "corner")
	if n < 0:
		n = _add("toilet")
	if n >= 0 and pieces[n].has("wall"):
		_over(pieces[n].wall, float(pieces[n].t) + 0.2, "hp_grabbar", 0.0)
	_add("hp_sink", 1.0)
	if s.area > 7.0:
		_add("toilet", 0.8)
	_add_all([["otrash", 1.0], ["hp_commode", 0.2]])
	_hang("mf_mirror", 1)
	_hang("hp_poster", 1 if rng.randf() < 0.4 else 0)
	_hang("hp_grabbar", 1, false)


# ------------------------------------------------------------------ emergency and nursing

func _trauma() -> void:
	var n := _middle("hp_gurney", 0.75)
	if n < 0:
		n = _bed_with("hp_gurney")
	if n >= 0:
		_overhead("hp_orlight", (pieces[n].at as Rect2).get_center(), pieces[n].side)
		_by(n, "hp_ivpole", 0.75, -0.8)
		_by(n, "hp_mayo", -0.95, 0.2)
		_by(n, "hp_stool", 0.85, 0.5)
	_add("hp_crash")
	_add("hp_vent", 0.9)
	_add_all([["hp_treatcart", 1.0], ["hp_supplyshelf", 1.0], ["hp_sono", 0.7], ["hp_sink", 1.0], ["hp_biobin", 1.0], ["hp_warmcab", 0.5], ["hp_treatcart", 0.6], ["hp_oxygen", 0.5], ["hp_bucket", 0.8], ["hp_hamper", 0.7]])
	_hang("hp_headwall", 1, false)
	_hang("hp_monitor", 2, false)
	_hang("hp_lightbox", 1, false)
	_hang("wallclock", 1, false)


## Beds side by side with curtains between them.
func _bays(group: String, monitor: float) -> void:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	var beds := 0
	for w: Dictionary in walls.slice(0, 2):
		var d := _choose(group)
		var size := Cat.size(rng, d)
		for x: Array in _spans(w, size.z, 0.0, 1.0, 0.6):
			var room := float(x[1]) - float(x[0])
			var many := int(room / 2.05)
			if many == 0 and room > size.x and beds == 0:
				many = 1
			for q in many:
				var t := float(x[0]) + room * (q + 0.5) / many - size.x * 0.5
				var r := S.strip(w, t, t + size.x, 0.02, size.z + 0.02)
				if not _clear(r) or not _way_past(r):
					continue
				var n := _against(w, t, d, size, _look(d), 0.0, 0.02)
				beds += 1
				_over(w, t + size.x * 0.5, "hp_headwall", 0.0)
				if rng.randf() < monitor:
					_over(w, t + size.x * 0.5 + 0.5, "hp_monitor", 0.0)
				_next_to(n, "hp_ivpole", 0.06, 0.05, 0.6)
				if q > 0:
					_curtain_at(w, float(x[0]) + room * q / many)
				_next_to(n, "hp_stool", 0.12, 1.1, 0.4)
				_next_to(n, "guest", 0.12, 0.05, 0.35)
		if s.area < 24.0:
			break
	if beds == 0:
		_bed_with(group)
	_add_all([["hp_sink", 1.0], ["hp_treatcart", 1.0], ["hp_supplyshelf", 0.5], ["hp_biobin", 0.8], ["hp_hamper", 0.6], ["hp_ecg", 0.5], ["hp_vent", 0.3], ["hp_warmcab", 0.25], ["hp_isocart", 0.25], ["otrash", 0.8]])
	_hang("wallclock", 1 if rng.randf() < 0.4 else 0, false)


func _nurses() -> void:
	_desk_before(["hp_station", "hp_station"], 1.0)
	_add("hp_dispenser", 0.95)
	_add_all([["hp_chartrack", 1.0], ["hp_medcart", 1.0], ["hp_crash", 0.7], ["hp_medfridge", 0.7], ["hp_sink", 0.8], ["hp_drugsafe", 0.5], ["copier", 0.3], ["lateral", 0.6], ["hp_wheelchair", 0.3], ["otrash", 1.0], ["hp_ecg", 0.3]])
	_hang("hp_tube", 1 if rng.randf() < 0.7 else 0, false)
	_hang("hp_monitor", rng.randi_range(1, 3), false)
	_hang("wallclock", 1, false)
	_hang("hp_plan", 1 if rng.randf() < 0.5 else 0, false)


func _patient(group: String, critical: bool, child := false, machine := "") -> void:
	var n := _bed_with(group, 1.0 if critical else 0.6)
	if n < 0:
		n = _bed_with("hp_gurney")
	_next_to(n, "hp_bedside", 0.10)
	if machine != "":
		_next_to(n, machine, 0.10, 0.1)
	if critical:
		_next_to(n, "hp_vent", 0.12, 0.05)
		_next_to(n, "hp_pumpstand", 0.08, 0.55)
	else:
		_next_to(n, "hp_ivpole", 0.06, 0.45, 0.75)
	if n >= 0:
		_by(n, "hp_overbed", (0.95 if rng.randf() < 0.5 else -0.95), 0.35, 0 if rng.randf() < 0.6 else 1)
	# A second bed in the big rooms, a curtain between.
	if s.area > 24.0 and not critical:
		var m := _bed_with(group, 0.6)
		_next_to(m, "hp_bedside", 0.10)
		_next_to(m, "hp_ivpole", 0.06, 0.45, 0.5)
		if n >= 0 and m >= 0 and pieces[n].get("wall") == pieces[m].get("wall") and pieces[n].has("wall"):
			_curtain_at(pieces[n].wall, (float(pieces[n].t) + float(pieces[m].t) + float(pieces[n].s.x)) * 0.5)
	_add("hp_recliner", 0.85, "corner")
	_add("hp_wardrobe", 0.9)
	_add("hp_sink", 0.9)
	_add_all([["guest", 0.7], ["hp_biobin", 0.5 if critical else 0.2], ["hp_commode", 0.3], ["hp_walker", 0.35], ["otrash", 1.0], ["hp_wheelchair", 0.2], ["hp_hamper", 0.4], ["hp_dialyzer", 0.25 if critical else 0.0]])
	if child:
		_add("hp_toybox", 0.8)
		_hang("hp_mural", 1, false)
	_hang("hp_careboard", 1, false)
	_hang("hp_tv", 1 if not critical or rng.randf() < 0.5 else 0, false)
	_hang("opicture", 1 if rng.randf() < 0.5 else 0, false)


func _delivery() -> void:
	var n := _bed_with("hp_bedbirth", 1.0)
	_next_to(n, "hp_ivpole", 0.06, 0.4)
	_next_to(n, "hp_ecg", 0.12, 0.1)
	if n >= 0:
		_by(n, "hp_stool", 0.0, float(pieces[n].s.z) * 0.5 + 0.35)
	_add("hp_babywarmer", 1.0)
	_add("hp_bassinet", 1.0)
	_add("hp_recliner", 0.9, "corner")
	_add_all([["hp_treatcart", 1.0], ["hp_sink", 1.0], ["hp_wardrobe", 0.7], ["hp_mayo", 0.8], ["hp_hamper", 0.8], ["hp_biobin", 0.6], ["otrash", 1.0]])
	_hang("hp_careboard", 1, false)
	_hang("opicture", 1)


func _babies(group: String, most: int) -> void:
	for q in most:
		var n := _add(group, 1.0, "any", [], {}, 0.7)
		if n < 0:
			break
		if group == "hp_incubator" and pieces[n].has("wall"):
			_over(pieces[n].wall, float(pieces[n].t) + 0.3, "hp_headwall", 0.0)
	_add("hp_babywarmer", 0.8)
	_add("armchair" if rng.randf() < 0.3 else "hp_recliner", 0.9)
	_add_all([["hp_sink", 1.0], ["hp_treatcart", 0.8], ["hp_linenshelf", 0.6], ["hp_scale", 0.4], ["hp_hamper", 0.7], ["hp_medfridge", 0.4]])
	_hang("hp_mural", 1, false)


func _supplies(group: String, more: Array) -> void:
	for _n in clampi(int(s.area / 2.6), 1, 9):
		if _add(group) < 0:
			break
	_add_all(more)
	_hang("hp_plan", 1 if rng.randf() < 0.2 else 0, false)


# ------------------------------------------------------------------ pictures, operations

func _scanner(group: String) -> void:
	var n := _add(group, 1.0, "middle", [], {}, 0.5)
	if n < 0:
		n = _middle(group, 0.45)
	if n < 0:
		_xray_room()
		return
	var desk := _add("hp_console", 1.0)
	_seat_at(desk, "taskchair")
	if desk >= 0:
		_by(desk, "hp_shield", 0.0, 1.5)
	_add_all([["hp_treatcart", 0.9], ["hp_ivpole", 0.9], ["hp_linenshelf", 0.5], ["hp_sink", 0.6], ["hp_aprons", 0.8 if group != "hp_mri" else 0.0], ["hp_supplyshelf", 0.6], ["guest", 0.5]])
	_hang("hp_danger", 1, false)
	_hang("opicture", 1, false)


func _xray_room() -> void:
	_add("hp_xray", 1.0, "middle", [], {}, 0.5)
	_add("hp_bucky", 1.0)
	var desk := _add("hp_console", 1.0)
	_seat_at(desk, "taskchair")
	if desk >= 0:
		_by(desk, "hp_shield", 0.0, 1.5)
	_add_all([["hp_aprons", 1.0], ["hp_treatcart", 0.5], ["hp_wheelchair", 0.4], ["hp_stool", 0.7], ["guest", 0.5]])
	_hang("hp_lightbox", 1, false)
	_hang("hp_danger", 1, false)


func _ultrasound_room() -> void:
	var n := _bed_with("hp_examtable", 0.0)
	if _next_to(n, "hp_sono", 0.12, 0.3) < 0:
		_add("hp_sono")
	_next_to(n, "hp_stool", 0.15, 1.2)
	_add_all([["guest", 1.0], ["hp_sink", 1.0], ["hp_treatcart", 0.7], ["hp_linenshelf", 0.5], ["hp_warmcab", 0.3], ["otrash", 1.0]])
	_hang("hp_tv", 1, false)
	_hang("opicture", 1)


func _operating_room() -> void:
	var n := _middle("hp_ortable", 0.85)
	if n < 0:
		n = _middle("hp_ortable", 0.55)
	if n < 0:
		n = _add("hp_ortable", 1.0, "middle", [], {}, 0.6)
	if n >= 0:
		var c := (pieces[n].at as Rect2).get_center()
		var f := S.inward(pieces[n].side)
		_overhead("hp_orlight", c, (int(pieces[n].side) + 1) % 4)
		_overhead("hp_screens", c - f * 1.7, pieces[n].side)
		var e := 1.0 if rng.randf() < 0.5 else -1.0
		_by(n, "hp_anesthesia", e * 0.95, -1.35)
		_by(n, "hp_stool", 0.0, -1.35)
		_by(n, "hp_mayo", -e * 0.75, 0.55)
		_by(n, "hp_backtable", -e * 1.55, 0.35, 1)
		_by(n, "hp_bucket", e * 0.75, 0.75)
		_by(n, "hp_ivpole", -e * 0.8, -1.1)
	if not pieces.any(func(p): return p.d.id == "hp_anesthesia"):
		_add("hp_anesthesia")
	_add("hp_backtable", 0.9)
	_add_all([["hp_supplyshelf", 1.0], ["hp_treatcart", 1.0], ["hp_carm", 0.4 if s.area > 30.0 else 0.0], ["hp_warmcab", 0.7], ["hp_crash", 0.6], ["hp_endotower", 0.6], ["hp_biobin", 1.0], ["hp_hamper", 0.9], ["hp_bucket", 0.6], ["hp_console", 0.5], ["hp_supplyshelf", 0.6]])
	_hang("wallclock", 1, false)
	_hang("hp_lightbox", 1, false)
	_hang("hp_monitor", 1, false)


func _cath_lab() -> void:
	var n := _middle("hp_ortable", 0.7)
	if n < 0:
		n = _add("hp_ortable", 1.0, "middle", [], {}, 0.6)
	if n >= 0:
		var f := S.inward(pieces[n].side)
		var c := (pieces[n].at as Rect2).get_center()
		_overhead("hp_screens", c + Vector2(f.y, -f.x) * 1.35, (int(pieces[n].side) + 1) % 4)
		_overhead("hp_orlight", c + f * 0.3, pieces[n].side)
		if _by(n, "hp_carm", 1.35, -0.25, 3) < 0:
			_by(n, "hp_carm", -1.35, -0.25, 1)
		_by(n, "hp_ivpole", -0.75, -0.9)
	_add("hp_carm", 1.0 if not pieces.any(func(p): return p.d.id == "hp_carm") else 0.0)
	var desk := _add("hp_console", 1.0)
	_seat_at(desk, "taskchair")
	_add_all([["hp_supplyshelf", 1.0], ["hp_crash", 1.0], ["hp_aprons", 1.0], ["hp_backtable", 0.8], ["hp_treatcart", 0.7], ["hp_biobin", 0.7]])
	_hang("hp_danger", 1, false)


func _scrub_room() -> void:
	_add("hp_scrubsink", 1.0, "middle")
	_add("hp_scrubsink", 0.5)
	_add_all([["hp_linenshelf", 1.0], ["hp_supplyshelf", 1.0], ["hp_hamper", 1.0], ["hp_warmcab", 0.7], ["hp_biobin", 0.6], ["hp_aprons", 0.5]])
	_hang("wallclock", 1, false)
	_hang("hp_poster", 1)


func _endoscopy() -> void:
	var n := _middle("hp_gurney", 0.6)
	if n < 0:
		n = _bed_with("hp_gurney")
	if n >= 0:
		if _by(n, "hp_endotower", 0.95, -0.6, 3) < 0:
			_add("hp_endotower")
		_by(n, "hp_stool", 0.75, 0.6)
		_by(n, "hp_ivpole", -0.75, -0.8)
	_add_all([["hp_treatcart", 1.0], ["hp_supplyshelf", 1.0], ["hp_sink", 1.0], ["hp_crash", 0.5], ["hp_biobin", 0.8], ["hp_hamper", 0.7]])
	_hang("hp_monitor", 1, false)


func _exam() -> void:
	var n := _bed_with("hp_examtable", 0.0)
	_next_to(n, "hp_lamp", 0.10, 0.9, 0.7)
	_next_to(n, "hp_stool", 0.15, 1.2)
	_add("hp_sink", 1.0)
	_chair_row("guest", 2)
	_add_all([["hp_scale", 0.6], ["hp_treatcart", 0.6], ["smalldesk", 0.5], ["hp_biobin", 0.4], ["hp_skeleton", 0.12], ["otrash", 1.0]])
	_hang("hp_eyechart", 1 if rng.randf() < 0.5 else 0, false)
	_hang("hp_poster", 1)


# ------------------------------------------------------------------ doctors of one thing

func _eye_doctor() -> void:
	_add("hp_eyechair", 1.0, "middle", [], {}, 0.6)
	_hang("hp_eyechart", 1, false)
	var n := _add("smalldesk", 0.9)
	_seat_at(n, "taskchair")
	_add_all([["guest", 1.0], ["hp_stool", 1.0], ["hp_sink", 0.8], ["hp_treatcart", 0.6], ["files", 0.4]])


func _cast_room() -> void:
	_exam()
	_add_all([["hp_supplyshelf", 1.0], ["hp_walker", 1.0], ["hp_walker", 0.6], ["hp_wheelchair", 0.8], ["hp_skeleton", 0.8]])
	_hang("hp_lightbox", 1, false)


func _stress_room() -> void:
	_add("hp_ecg", 1.0)
	var d := Cat.design("cl_treadmill")
	_piece(d)
	_bed_with("hp_examtable", 0.0)
	_add_all([["hp_crash", 1.0], ["hp_ecg", 0.6], ["guest", 0.7], ["hp_sink", 0.6], ["smalldesk", 0.6]])


## A design itself, against any wall.
func _piece(d: Dictionary) -> int:
	var size := Cat.size(rng, d)
	for w: Dictionary in _shuffle(s.walls.duplicate()):
		for x: Array in _spans(w, size.z, 0.0, maxf(size.y, 0.9), 0.5):
			if float(x[1]) - float(x[0]) < size.x:
				continue
			var t := rng.randf_range(x[0], float(x[1]) - size.x)
			if _room_for(S.strip(w, t, t + size.x, 0.01, size.z + 0.01), d.has("lb")):
				return _against(w, t, d, size, _look(d), 0.0, 0.01)
	return -1


func _hyperbaric() -> void:
	_add("hp_hyper", 1.0, "middle", [], {}, 0.5)
	if s.area > 24.0:
		_add("hp_hyper", 1.0, "any", [], {}, 0.5)
	var desk := _add("hp_console", 1.0)
	_seat_at(desk, "taskchair")
	_add_all([["hp_oxygen", 1.0], ["guest", 0.8], ["hp_linenshelf", 0.6], ["hp_treatcart", 0.6]])
	_hang("hp_danger", 1, false)
	_hang("hp_tv", 1, false)


func _tub_room() -> void:
	_add("hp_tub", 1.0, "middle", [], {}, 0.5)
	_add_all([["hp_gurney", 0.7], ["hp_linenshelf", 1.0], ["hp_hamper", 1.0], ["hp_supplyshelf", 0.8], ["hp_treatcart", 0.8], ["hp_stool", 0.8], ["hp_sink", 0.7]])


## Recliners along the walls, each with its machine.
func _recliners(chair: String, machine: String) -> void:
	for q in clampi(int(s.area / 5.5), 1, 8):
		var n := _add(chair, 1.0, "any", [], {}, 0.7)
		if n < 0:
			break
		_next_to(n, machine, 0.08, 0.05)
	_add_all([["hp_medcart", 1.0], ["hp_sink", 0.9], ["hp_stool", 0.8], ["hp_biobin", 0.7], ["guest", 0.6], ["guest", 0.4], ["hp_warmcab", 0.4]])
	if s.area > 26.0:
		_desk_before(["hp_station"], 1.0)
	_hang("hp_tv", 2 if s.area > 20.0 else 1, false)
	_hang("opicture", 1)


# ------------------------------------------------------------------ behind the scenes

func _pharmacy() -> void:
	_add("hp_pillcounter", 1.0, "middle")
	_add("hp_drugsafe", 1.0, "corner")
	_add("hp_medfridge", 1.0)
	for _n in clampi(int(s.area / 4.0), 2, 9):
		if _add("hp_pillshelf") < 0:
			break
	_add_all([["hp_dispenser", 0.7], ["hp_biohood", 0.5], ["hp_medcart", 0.7], ["hp_pillcounter", 0.6], ["hp_stool", 0.8], ["otrash", 1.0]])
	_hang("hp_tube", 1, false)
	_hang("wallclock", 1, false)


func _laboratory() -> void:
	for q in clampi(int(s.area / 8.0), 1, 6):
		var n := _add("hp_labbench", 1.0)
		if n < 0:
			break
		if n >= 0:
			_by(n, "hp_stool", rng.randf_range(-0.4, 0.4), float(pieces[n].s.z) * 0.5 + 0.30)
	_add("hp_analyzer", 0.9)
	_add("hp_labfridge", 1.0)
	_add_all([["hp_biohood", 0.8], ["hp_analyzer", 0.5], ["hp_sink", 0.8], ["hp_supplyshelf", 0.6], ["hp_biobin", 1.0], ["hp_bloodfridge", 0.3], ["files", 0.4]])
	_hang("hp_danger", 1, false)
	_hang("hp_tube", 1 if rng.randf() < 0.6 else 0, false)


func _blood_bank() -> void:
	for _n in clampi(int(s.area / 6.0), 1, 4):
		_add("hp_bloodfridge")
	var n := _add("hp_labbench", 0.9)
	if n >= 0:
		_by(n, "hp_stool", 0.0, float(pieces[n].s.z) * 0.5 + 0.30)
	_add_all([["hp_labfridge", 0.6], ["smalldesk", 0.7], ["hp_biobin", 0.8], ["hp_supplyshelf", 0.7]])
	_hang("hp_danger", 1, false)
	_hang("hp_tube", 1, false)


func _draw_room() -> void:
	for _n in clampi(int(s.area / 6.0), 1, 4):
		var n := _add("hp_drawchair", 1.0, "any", [], {}, 0.7)
		_next_to(n, "hp_treatcart", 0.10)
	_chair_row("guest", 3)
	_add_all([["hp_stool", 1.0], ["hp_sink", 1.0], ["hp_labfridge", 0.5], ["hp_biobin", 0.8], ["smalldesk", 0.5], ["otrash", 1.0]])


func _morgue() -> void:
	_add("hp_morgue", 1.0, "middle", [], {}, 0.9)
	if s.area > 20.0:
		_add("hp_morgue", 0.8, "any", [], {}, 0.9)
	var n := _middle("hp_autopsy", 0.6)
	if n >= 0:
		_overhead("hp_orlight", (pieces[n].at as Rect2).get_center(), pieces[n].side)
		_by(n, "hp_mayo", 0.95, 0.1)
	else:
		_add("hp_autopsy", 1.0, "any", [], {}, 0.5)
	_along("hp_gurney", 0.9)
	_add_all([["hp_scrubsink", 0.8], ["hp_scale", 0.5], ["hp_biobin", 1.0], ["hp_supplyshelf", 0.6], ["smalldesk", 0.5], ["hp_bucket", 0.8]])
	_hang("hp_danger", 1, false)
	_hang("hp_lightbox", 1 if rng.randf() < 0.5 else 0, false)


func _laundry_room() -> void:
	for _n in clampi(int(s.area / 7.0), 1, 4):
		_add("hp_washer")
	for _n in clampi(int(s.area / 7.0), 1, 4):
		_add("hp_laundrycart")
	_add_all([["hp_linenshelf", 1.0], ["hp_linencart", 1.0], ["hp_linenshelf", 0.7], ["mf_steel", 0.7], ["hp_hamper", 0.7]])


func _workshop() -> void:
	_add("workbench", 1.0, "middle")
	_add("toolchest", 1.0)
	_add_all([["shelving", 1.0], ["garagecab", 0.8], ["hp_wheelchair", 0.9], ["hp_ivpole", 0.7], ["toolchest", 0.5], ["shelving", 0.7], ["hp_oxygen", 0.6], ["mf_mop", 0.7], ["trash", 0.8]])
	_along("hp_bed", 0.5)
	_hang("wallclock", 1, false)


func _records() -> void:
	for _n in clampi(int(s.area / 3.0), 2, 10):
		if _add("filerow" if rng.randf() < 0.6 else "oshelf") < 0:
			break
	var n := _add("smalldesk", 0.8)
	_seat_at(n, "taskchair")
	_add_all([["hp_chartrack", 1.0], ["copier", 0.6], ["otrash", 0.8]])


func _lockers() -> void:
	for _n in clampi(int(s.area / 5.0), 1, 6):
		_add("olocker")
	_add_all([["sideseat", 0.8], ["hp_linenshelf", 0.9], ["hp_hamper", 1.0], ["hp_sink", 0.7], ["otrash", 1.0], ["stackchair", 0.7]])
	_hang("mf_mirror", 1)
	_hang("hp_poster", 1)


func _staff_lounge() -> void:
	_break_room()
	_add_all([["osofa", 0.7], ["olocker", 0.8], ["vending", 0.4]])


func _pantry_room() -> void:
	_add_all([["mf_shelf", 1.0], ["mf_coolshelf", 1.0], ["mf_fridge", 1.0], ["hp_foodcart", 1.0], ["mf_shelf", 0.8], ["mf_steel", 0.7], ["hp_foodcart", 0.6], ["mf_mop", 0.5]])


func _cafe() -> void:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return _from_door(a) > _from_door(b))
	for _n in clampi(int(s.area / 22.0), 1, 3):
		_add("hp_serving", 1.0, "any", walls.slice(0, 2))
	_add("hp_till", 1.0, "any", walls.slice(0, 3))
	_add("vending", 1.0)
	_add("bigbin", 1.0)
	for _n in clampi(int(s.area / 7.5), 1, 14):
		if _table(["breaktable"], "stackchair", 0.46, "tableset", _anywhere()) < 0:
			break
	_add_all([["vending", 0.8], ["ocooler", 0.6], ["otrash", 0.9], ["oplant", 0.8], ["oplant", 0.6], ["hp_foodcart", 0.5]])
	_hang("hp_tv", 1, false)
	_hang("opicture", 2)
	_hang("wallclock", 1, false)


func _hospital_kitchen() -> void:
	for group: String in ["mf_grill", "mf_fryer", "mf_grill"]:
		_hood_over(_add(group, 1.0 if s.area > 20.0 or group == "mf_grill" else 0.5))
	_add("mf_sink3", 1.0)
	_add("mf_fridge", 1.0, "corner")
	_islands()
	_add_all([["hp_foodcart", 1.0], ["hp_serving", 0.8], ["mf_steel", 1.0], ["mf_shelf", 0.8], ["mf_handsink", 0.9], ["mf_ice", 0.7], ["mf_kitchenbin", 1.0], ["hp_foodcart", 0.7], ["mf_mop", 0.4], ["mf_fridge", 0.5]])
	_hang("mf_wallshelf", 2)
	_hang("wallclock", 1, false)
	_hang("firstaid", 1, false)


# ------------------------------------------------------------------ getting better, and what is for everyone

func _therapy(big := false) -> void:
	if _middle("hp_bars", 0.6) < 0:
		_add("hp_bars", 1.0, "any", [], {}, 0.3)
	_add("hp_steps", 1.0, "corner")
	_add("hp_mattable", 1.0, "any", [], {}, 0.4)
	_piece(Cat.design("cl_treadmill"))
	_add("hp_ballrack", 1.0)
	if big:
		_piece(Cat.design("cl_treadmill"))
		_add("hp_mattable", 1.0, "any", [], {}, 0.4)
	_add_all([["hp_walker", 1.0], ["hp_walker", 0.7], ["hp_wheelchair", 0.9], ["hp_stool", 0.8], ["guest", 0.8], ["olocker", 0.5], ["hp_linenshelf", 0.5], ["ocooler", 0.5]])
	_hang("mf_mirror", 1)
	_hang("hp_poster", 1)


func _pool_room() -> void:
	if _middle("hp_pool", 0.6) < 0 and _middle("hp_pool", 0.35) < 0 and _add("hp_pool", 1.0, "corner", [], {}, 0.3) < 0:
		_add("hp_tub", 1.0, "middle", [], {}, 0.5)
	_add_all([["hp_tub", 0.6], ["hp_linenshelf", 1.0], ["hp_wheelchair", 0.9], ["hp_hamper", 0.9], ["sideseat", 0.8], ["hp_walker", 0.6]])


func _play_room() -> void:
	_middle("hp_playtable", 0.5)
	for _n in 2:
		_add("hp_toybox", 1.0)
	_add_all([["kidshelf", 1.0], ["kidfloor", 1.0], ["kidfloor", 0.9], ["hp_playtable", 0.6], ["kidfloor", 0.7], ["osofasmall", 0.7], ["hp_aquarium", 0.5], ["kidshelf", 0.6]])
	_hang("hp_mural", 2, false)
	_hang("hp_tv", 1, false)


func _day_room() -> void:
	_sitting("osofa")
	for _n in clampi(int(s.area / 14.0), 1, 4):
		_table(["breaktable"], "stackchair", 0.46, "tableset", _anywhere())
	_add_all([["obook", 0.9], ["osofa", 0.7], ["hp_recliner", 0.7], ["hp_recliner", 0.5], ["ocooler", 0.4]])
	_hang("hp_tv", 1, false)
	_hang("opicture", 2)
	_hang("wallclock", 1, false)


## Nothing in here that anybody could hurt themselves with.
func _cell() -> void:
	_add("hp_bedpsych", 1.0, "corner", [], {}, 0.5)
	_add_all([["hp_wardrobe", 0.8], ["guest", 0.5], ["smalldesk", 0.4]])


## Chairs in a ring.
func _circle() -> void:
	var c := s.box.get_center()
	var d := _choose("stackchair")
	var look := _look(d)
	var size := Cat.size(rng, d)
	var r := clampf(minf(s.box.size.x, s.box.size.y) * 0.5 - 0.95, 0.7, 1.7)
	var n := clampi(int(TAU * r / 0.85), 4, 10)
	for q in n:
		var a := TAU * q / n
		var p := c + Vector2(cos(a), sin(a)) * r
		# (side 0 looks along +y: turned until it looks at the middle.)
		var turn := atan2(-S.inward(0).x, -S.inward(0).y) - a - PI * 0.5
		var box := Rect2(p - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
		_seat(d, size, look, box, 0, wrapf(turn, -PI, PI))
	_add_all([["obook", 0.9], ["oplant", 0.9], ["ocooler", 0.5], ["easel", 0.6], ["otrash", 0.9]])
	_hang("whiteboard", 1, false)
	_hang("opicture", 1)


func _chapel() -> void:
	# The altar at the far end, pews in rows before it.
	var walls := s.walls.duplicate()
	walls.sort_custom(func(a, b): return _from_door(a) > _from_door(b))
	var n := _add("hp_altar", 1.0, "middle", walls.slice(0, 1), {}, 0.9)
	if n < 0:
		n = _add("hp_altar", 1.0, "middle", [], {}, 0.9)
	_hang("hp_window", clampi(int(s.area / 14.0), 1, 4), false)
	if n < 0 or not pieces[n].has("wall"):
		_seats(0.6)
		return
	var w: Dictionary = pieces[n].wall
	var mid := float(pieces[n].t) + float(pieces[n].s.x) * 0.5
	var d := _choose("hp_pew")
	var size := Cat.size(rng, d)
	size.x = clampf((float(w.t1) - float(w.t0) - 1.7) * 0.5, 1.2, 2.4)
	var z := 2.1
	while z < 14.0:
		var any := false
		for e: float in [-1.0, 1.0]:
			var t := mid + e * (size.x * 0.5 + 0.42) - size.x * 0.5
			var r := S.strip(w, t, t + size.x, z, z + size.z)
			if s.holds(r) and _clear(r) and _way_past(r, true):
				_put(d, size, _look(d), r, (int(w.side) + 2) % 4)
				any = true
		if not any and z > 6.0:
			break
		z += 0.98
	_add("oplant", 0.9, "corner")
	_add("oplant", 0.7, "corner")
