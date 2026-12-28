class_name AirportFurnish
extends FireFurnish
## Decides what stands where at an airport, from the designs of FurnitureAirport: counters in a row under the names of the airlines,
## lanes of scanners, rows of seats back to back with a way between them, a counter at every gate, carousels, freight, and in the
## hangars what a mechanic needs, along the walls and never where a plane stands or comes in. The rooms are AirportRooms'; how a room is
## filled and checked is HomeFurnish's.

const AIR_SAME := ["guest", "stackchair", "taskchair", "breaktable", "mf_stall", "mf_washstand", "toilet", "smalldesk", "loungechair", "osofa", "chair", "highchair"]
const AIR_MUST := {"ap_ticket": "ap_checkin", "ap_land": "ap_checkin", "ap_whole": "ap_checkin", "ap_claim": "ap_seats", "ap_security": "ap_arch", "ap_gates": "ap_seats", "ap_waiting": "ap_seats", "ap_court": "ho_table",
	"ap_bags": "ap_dolly", "ap_hangar": "workbench", "ap_tunit": "workbench", "ap_cargo": "ap_pallet", "ap_museum": "ap_case", "ap_shop": "ap_news", "ap_food": "ap_foodbar", "ap_bar": "ho_table", "ap_lounge": "loungechair",
	"ap_ops": "ap_console", "ap_fbo": "ap_fbo", "ap_pilots": "loungechair", "ap_plan": "ap_plantable", "ap_sim": "ap_sim", "ap_class": "stackchair", "ap_rest": "mf_stall", "ap_crew": "breaktable"}
const AIR_SET := ["ap_checkin", "ap_airline", "ap_kiosk", "ap_queue", "ap_xray", "ap_arch", "ap_scanner", "ap_bins", "ap_seats", "ap_seatslong", "ap_podium", "ap_gate", "ap_walkway", "ap_carousel", "ap_belt", "ap_sorter", "ap_dolly",
	"ap_tug", "ap_uld", "ap_pallet", "ap_rental", "ap_foodbar", "ap_turbofan", "ap_engine", "ap_wingstand", "ap_fbo", "ap_fbosmall", "ap_sim", "ap_case", "ap_touch", "ap_model", "ap_boardstand", "ap_board"]
const WAYS := {"ap_ticket": ["Gates", "Check-in", "Baggage claim", "Parking"], "ap_land": ["Gates", "Baggage claim", "Check-in"], "ap_whole": ["Gate", "Baggage", "Check-in"], "ap_claim": ["Rental cars", "Ground transport", "Taxi"],
	"ap_security": ["All gates", "Shoes off"], "ap_gates": ["Gates", "Baggage claim", "Restrooms", "Food"], "ap_waiting": ["Gates", "Restrooms", "Baggage claim"], "ap_court": ["Gates", "Restrooms"]}

var _lines: Array = [0]            ## the airlines that fly from here, numbers in PlaneKit.AIRLINES
var _firm := 0                     ## the next rental car company, or food counter


func _taste(e: Dictionary) -> Dictionary:
	_site = e.hosp
	_hosp = int(_site.i)
	_colors = Airports.colors(_site)
	_color = _colors[0]
	_ink = Color(0.94, 0.94, 0.92)
	_low = false
	_old = false
	_lines = Airports.airlines(_site)
	_firm = Airports.luck(_site, s.box.position) % 32
	_store = {"style": _hosp % 4, "seed": _hosp, "front": 0, "lane": Vector2.ZERO, "restrooms": []}
	var out := company(hash([_site.x, "airport"]), "office")
	var r := RandomNumberGenerator.new()
	r.seed = hash([_site.x, _site.y0])
	for group: String in AIR_SAME:
		out.same[group] = Cat.choose(r, group).id
	out.cloth = Color([Color(0.16, 0.20, 0.30), Color(0.17, 0.17, 0.18), Color(0.38, 0.24, 0.15), Color(0.30, 0.32, 0.33)][_hosp % 4], K.LEATHER / 255.0)
	return out


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).begins_with("ap_"):
		return super(d, own)
	var out := {"title": "", "hue": _color, "hue2": _colors[1], "theme": _hosp, "site": _site, "room": s.height, "airline": _lines[rng.randi() % _lines.size()]}
	match String(d.k):
		"ap_rental", "ap_foodbar":
			out["firm"] = _firm
			_firm += 1
		"ap_way":
			var list: Array = WAYS.get(s.role, ["Exit", "Restrooms", "Gates"])
			out["text"] = list[rng.randi() % list.size()]
	return out


func _fixed(group: String) -> bool:
	return super(group) or group in AIR_SET


func _stays(d: Dictionary) -> bool:
	return super(d) or AIR_MUST.values().has(d.g[0]) or d.g[0] in AIR_SET


func _fill(e: Dictionary) -> void:
	_blocked = _blocked + e.get("lanes", [])
	match String(e.use).trim_prefix("ap_"):
		"ticket": _ticket_hall()
		"land": _land_side()
		"whole": _whole_terminal(e)
		"claim": _claim_hall()
		"security": _checkpoint(clampi(int(s.area / 95.0), 1, 6))
		"gates", "waiting": _gate_hall(e)
		"court": _food_court()
		"bags": _bag_room()
		"hangar": _hangar()
		"tunit": _small_hangar()
		"cargo": _freight_hall()
		"museum": _air_museum()
		"shop": _news_stand()
		"food": _food_place()
		"bar": _bar_room()
		"lounge": _club_lounge()
		"ops": _flight_ops()
		"store": _air_store()
		"crew": _ground_crew()
		"class": _ground_school()
		"pilots": _pilots_lounge()
		"plan": _planning_room()
		"sim": _simulators()
		"meeting": _air_meeting()
		"hall": _air_hall()
		"fbo": _front_of_fbo()
		"rest": _crew_restroom()
		_: _air_office()
	var must: String = AIR_MUST.get(e.use, "")
	if must == "" or must == "mf_stall" and pieces.any(func(p): return "toilet" in p.d.g):
		return
	if not pieces.any(func(p): return p.d.g[0] == must or p.d.k == must or p.d.k == "ap_seats" and must == "ap_seats" or p.d.k in ["ap_uld", "ap_scanner"] and must in ["ap_pallet", "ap_arch"]):
		if _add(must, 1.0, "any", [], {}, 0.4) < 0 and _loose(must) < 0:
			_middle(must, 0.3)


# ------------------------------------------------------------------ helpers

## 0 when the hall is longer from west to east (in its own frame), else 1.
func _long_axis() -> int:
	return 0 if s.box.size.x >= s.box.size.y else 1


## The side whose wall lies behind something that looks this way.
static func _facing_side(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 3 if v.x > 0.0 else 1
	return 0 if v.y > 0.0 else 2


## A piece with its middle at c, unless something is there. solids: only these parts of it are in the way.
func _stand_at(group: String, c: Vector2, side: int, more := {}, around := 0.0) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
	var r := Rect2(c - sz * 0.5, sz)
	if not _clear(r.grow(around)) or not _way_past(r, d.has("lb")):
		return -1
	return _put(d, size, _look(d).merged(more, true), r, side)


## Two posts of a frame one walks through, with their middle at c.
func _frame_at(group: String, c: Vector2, side: int, thick: float) -> bool:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
	var r := Rect2(c - sz * 0.5, sz)
	if not _clear(r) or not _way_past(r):
		return false
	var n := _put(d, size, _look(d), r, side)
	var part := Vector2(thick, r.size.y) if side in [0, 2] else Vector2(r.size.x, thick)
	pieces[n].solid = true
	pieces[n]["solids"] = [Rect2(r.position, part), Rect2(r.end - part, part)]
	_solids.append_array(pieces[n].solids)
	var way := S.inward(side).abs()
	_zones.append(r.grow_individual(way.x * 0.8, way.y * 0.8, way.x * 0.8, way.y * 0.8))
	return true


## Counters side by side, `behind` meters before the longest wall without windows, room behind them for who works there. looks: one for
## each. Returns [wall, t0, t1, how many] or [].
func _counters(group: String, most: int, behind: float, before: float, looks: Callable) -> Array:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var best := []
	for w: Dictionary in s.walls:
		var deep: float = s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
		if deep < behind + size.z + before + 1.2:
			continue
		for x: Array in _spans(w, behind + size.z, 0.0, 2.1, before):
			var n := mini(int((float(x[1]) - float(x[0]) - 0.9) / size.x), most)
			if n < 1:
				continue
			var score := n - (w.windows as Array).size() * 0.4 + minf(_from_door(w), 8.0) * 0.12
			if best.is_empty() or score > best[3]:
				best = [w, float(x[0]), n, score, float(x[1])]
	if best.is_empty():
		return []
	var w: Dictionary = best[0]
	var n: int = best[2]
	# (On one side one gets behind them.)
	var t0: float = best[1] + (float(best[4]) - float(best[1]) - n * size.x) * 0.5
	var put := 0
	for q in n:
		var r := S.strip(w, t0 + q * size.x, t0 + (q + 1) * size.x, behind, behind + size.z)
		if _clear(r) and _way_past(r, true):
			_put(d, size, _look(d).merged(looks.call(q), true), r, int(w.side))
			put += 1
	if put == 0:
		return []
	_zones.append(S.strip(w, t0, t0 + n * size.x, 0.02, behind))
	_zones.append(S.strip(w, t0, t0 + n * size.x, behind + size.z, behind + size.z + minf(before, 1.4)))
	return [w, t0, t0 + n * size.x, n]


## Check-in: every airline has two or three counters with its name over them, a machine or two, and belts for the line.
func _check_in(most: int) -> void:
	var each := 2 if most < 6 else 3
	var line := func(q: int) -> Dictionary: return {"airline": _lines[(q / each) % _lines.size()]}
	var got := _counters("ap_checkin", most, 1.25, 2.6, line)
	if got.is_empty():
		got = _counters("ap_checkin", mini(most, 2), 1.05, 1.2, line)
	if got.is_empty():
		return
	var w: Dictionary = got[0]
	var one: float = (float(got[2]) - float(got[1])) / int(got[3])
	for q in range(0, int(got[3]), each):
		var m: float = float(got[1]) + (q + minf(each, int(got[3]) - q) * 0.5) * one
		var n := _mount(w, m, "ap_airline", minf(2.05, s.height - 0.70))
		if n >= 0:
			pieces[n].l = pieces[n].l.merged(line.call(q), true)
	# The line before them, folded once.
	var deep: float = s.box.size.y if int(w.side) in [0, 2] else s.box.size.x
	if deep > 8.0:
		var size := Cat.size(rng, _choose("ap_queue"))
		for row in (2 if deep > 10.0 else 1):
			var list := []
			for q in int((float(got[2]) - float(got[1])) / 2.2):
				var t: float = float(got[1]) + 0.4 + q * 2.1
				if q % 5 != 4 or row == 1:
					var d := _choose("ap_queue")
					list.append([d, size, S.strip(w, t, t + size.x, 3.75 + row * 1.25, 3.75 + row * 1.25 + size.z), int(w.side), 0.0])
			_set_out(list)
	for q in clampi(int(got[3]) / 2 + 1, 1, 8):
		var z := 7.1 if deep > 12.0 else 3.5
		var t := float(got[1]) + 0.8 + q * 1.15
		var c := S.strip(w, t, t + 0.01, z, z + 0.01).position
		_stand_at("ap_kiosk", c, int(w.side), line.call(q))


## Rows of seats back to back, in two fields left and right of a way down the middle of the hall. most: how many pieces at most.
func _seating(most: int, middle := 3.4) -> void:
	var a := _long_axis()
	var long := s.box.size[a]
	var cross := s.box.size[1 - a]
	var half := (cross - middle) * 0.5 - 1.1
	var u := Vector2(1, 0) if a == 0 else Vector2(0, 1)
	var v := Vector2(u.y, u.x)
	var groups := ["ap_seatslong", "ap_seats"]
	var list := []
	if half < 0.75:                  # too narrow: along the walls
		for _n in clampi(int(long / 5.0), 1, most):
			_add("ap_seatslong" if long > 9.0 else "ap_seats", 1.0, "any", [], {}, 0.9)
		return
	for f: float in [-1.0, 1.0]:
		if half >= 2.45:
			# Across: rows from the way to the windows.
			var group: String = groups[0] if half >= 3.65 else groups[1]
			var d := _choose(group)
			var size := Cat.size(rng, d)
			var n := maxi(1, int((half + 0.2) / (size.x + 0.15)))
			n = mini(n, 3)
			var step := maxf(3.3, long * n * 4.0 / maxf(most, 1.0))
			var many := int((long - 3.0) / step)
			for q in many:
				if rng.randf() < 0.14:
					continue
				for i in n:
					var c := s.box.get_center() + u * ((q - (many - 1) * 0.5) * step) + v * f * (middle * 0.5 + 0.15 + size.x * (i + 0.5) + i * 0.15)
					for back: float in [-1.0, 1.0]:
						var side := _facing_side(u * back)
						var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
						list.append([d, size, Rect2(c + u * back * (size.z * 0.5 + 0.02) - sz * 0.5, sz), side, 0.0])
		else:
			# Along the way.
			var d := _choose(groups[0])
			var size := Cat.size(rng, d)
			var step := maxf(size.x + 1.5, long * 2.0 / maxf(most, 1.0))
			var many := int((long - 2.0) / step)
			for q in many:
				var c := s.box.get_center() + u * ((q - (many - 1) * 0.5) * step) + v * f * (middle * 0.5 + 0.1 + size.z * 0.5)
				var side := _facing_side(v * -f)
				var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
				list.append([d, size, Rect2(c - sz * 0.5, sz), side, 0.0])
	for k in range(0, list.size(), 6):
		_set_out(list.slice(k, k + 6))


func _on_the_walls(posters: int) -> void:
	_hang("ap_way", clampi(int(s.area / 130.0), 1, 6), false)
	_hang("ap_poster", posters, false)
	_hang("extinguisher", clampi(int(s.area / 220.0), 1, 5), false)
	_hang("hp_aed", 1, false)
	_hang("wallclock", 1, false)
	_hang("wallscreen", clampi(int(s.area / 260.0), 0, 4), false)
	_hang("sc_speaker", 1, false)
	for _n in clampi(int(s.area / 120.0), 1, 7):
		_add("oplant", 0.7, "corner")
		_add("bigbin", 0.8, "any", [], {}, 0.4)


## The board stands in the hall, or hangs where the hall is low.
func _flights(n: int) -> void:
	for q in n:
		if s.height > 2.75 and s.area > 80.0 and q % 2 == 0:
			var done := false
			for c: Vector2 in _anywhere().slice(0, 40):
				if _stand_at("ap_boardstand", c, _facing_side(Vector2(0, 1) if _long_axis() == 1 else Vector2(1, 0)), {}, 1.0) >= 0:
					done = true
					break
			if done:
				continue
		_hang("ap_board", 1, false)


# ------------------------------------------------------------------ before the flight

func _ticket_hall() -> void:
	_check_in(clampi(int(s.area / 42.0), 2, 18))
	_flights(clampi(int(s.area / 260.0), 1, 4))
	if s.area > 700.0:
		_rental(2)
	_seating(clampi(int(s.area / 70.0), 1, 16))
	_add_all([["ap_sizer", 1.0], ["ap_trolleys", 1.0], ["ap_wheelchair", 0.9], ["ap_wheelchair", 0.6], ["ap_sizer", 0.6 if s.area > 300.0 else 0.0], ["wd_atm", 0.8], ["vending", 0.6], ["ho_leaflets", 0.8], ["ap_trolleys", 0.7 if s.area > 200.0 else 0.0]])
	_hang("ap_name", 1, false)
	_hang("ap_rules", 1, false)
	_on_the_walls(clampi(int(s.area / 60.0), 1, 10))


func _land_side() -> void:
	_check_in(clampi(int(s.area / 60.0), 2, 10))
	_carousels(1 if s.area < 900.0 else 2)
	_rental(clampi(int(s.area / 160.0), 1, 4))
	_flights(clampi(int(s.area / 350.0), 1, 3))
	_seating(clampi(int(s.area / 60.0), 1, 14))
	_add_all([["ap_sizer", 1.0], ["ap_trolleys", 1.0], ["ap_wheelchair", 0.9], ["wd_atm", 0.8], ["vending", 0.8], ["ho_leaflets", 0.9], ["ap_model", 0.5]])
	_hang("ap_name", 1, false)
	_hang("ap_rules", 1, false)
	_on_the_walls(clampi(int(s.area / 55.0), 1, 9))


## A small airport: all of it in one hall.
func _whole_terminal(e: Dictionary) -> void:
	_check_in(clampi(int(s.area / 70.0), 1, 5))
	if s.area > 160.0:
		_checkpoint(1)
	if s.area > 420.0:
		_carousels(1)
	elif s.area > 90.0:
		_add("ap_belt", 1.0, "any", [], {}, 0.9)
	_gates(e)
	if s.area > 200.0:
		_rental(1 if s.area < 420.0 else 2)
	_flights(1)
	_seating(clampi(int(s.area / 32.0), 1, 14), 2.6)
	_add_all([["ap_sizer", 0.9], ["ap_trolleys", 0.7], ["ap_wheelchair", 0.9], ["vending", 0.9], ["vending", 0.5], ["ho_leaflets", 1.0], ["ap_model", 0.6], ["ocoffee", 0.5]])
	_hang("ap_name", 1, false)
	_hang("ap_rules", 1, false)
	_hang("ap_photos", 1, false)
	_on_the_walls(clampi(int(s.area / 45.0), 1, 6))


func _rental(n: int) -> void:
	for _q in n:
		if _add("ap_rental", 1.0, "any", [], {}, 1.2) < 0:
			break


func _carousels(most: int) -> void:
	var a := _long_axis()
	var u := Vector2(1, 0) if a == 0 else Vector2(0, 1)
	var long := s.box.size[a]
	var had := 0
	var d := _choose("ap_carousel")
	var size := Cat.size(rng, d)
	# In a row down the hall, across it where it is wide enough.
	var across: bool = s.box.size[1 - a] > size.x + 5.0
	var side := _facing_side(u if across else Vector2(u.y, u.x))
	var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
	var step: float = sz[a] + 3.0
	var n := mini(most, int((long - 1.6) / step))
	for q in n:
		for off: Vector2 in [Vector2.ZERO, Vector2(u.y, u.x) * 1.6, Vector2(u.y, u.x) * -1.6, u * 1.4, u * -1.4, Vector2(u.y, u.x) * 3.2, Vector2(u.y, u.x) * -3.2]:
			var r := Rect2(s.box.get_center() + u * (q - (n - 1) * 0.5) * maxf(step, long / n * 0.8) + off - sz * 0.5, sz)
			if _clear(r.grow(0.9)) and _way_past(r, true):
				_put(d, size, _look(d).merged({"theme": q}, true), r, side)
				had += 1
				break
	if had == 0:
		for _q in 6:
			for c: Vector2 in _anywhere().slice(0, 60):
				if _clear(Rect2(c - sz * 0.5, sz).grow(0.8)) and _way_past(Rect2(c - sz * 0.5, sz), true):
					_put(d, size, _look(d), Rect2(c - sz * 0.5, sz), side)
					return
		_add("ap_belt", 1.0, "any", [], {}, 1.0)


func _claim_hall() -> void:
	_carousels(clampi(int(s.area / 130.0), 1, 8))
	_rental(clampi(int(s.area / 120.0), 1, 4))
	for _n in clampi(int(s.area / 60.0), 1, 10):
		_add("ap_seats", 1.0, "any", [], {}, 0.9)
	_add_all([["ap_trolleys", 1.0], ["ap_trolleys", 0.7], ["ap_wheelchair", 0.7], ["ho_leaflets", 1.0], ["vending", 0.8], ["wd_atm", 0.5]])
	_hang("ap_board", 1, false)
	_hang("ap_name", 1, false)
	_on_the_walls(clampi(int(s.area / 50.0), 1, 9))


## Lanes next to each other: the scanner for bags, beside it the frame for people.
func _checkpoint(lanes: int) -> void:
	var a := _long_axis()
	# People walk along the hall, or across where that is long enough and more lanes fit.
	if s.role == "ap_security" and s.box.size[1 - a] > 11.0 and lanes > 2:
		a = 1 - a
	var u := Vector2(1, 0) if a == 0 else Vector2(0, 1)
	var v := Vector2(u.y, u.x)
	var pitch := 3.7
	lanes = mini(lanes, maxi(1, int((s.box.size[1 - a] - 1.4) / pitch)))
	for q in lanes:
		var mid := s.box.get_center() + v * (q - (lanes - 1) * 0.5) * pitch
		var done := false
		for off: Vector2 in [Vector2.ZERO, u * 2.0, u * -2.0, u * 4.0, u * -4.0, v * 1.0, v * -1.0, u * 6.0, u * -6.0]:
			var c := mid + off
			if _stand_at("ap_xray", c - v * 0.95, _facing_side(v), {}, 0.1) < 0:
				continue
			_frame_at("ap_scanner" if (q + _hosp) % 3 == 2 and s.height > 2.6 else "ap_arch", c + v * 0.55, _facing_side(u), 0.14 if (q + _hosp) % 3 != 2 or s.height <= 2.6 else 0.10)
			_stand_at("ap_bins", c - v * 0.95 - u * 4.0, _facing_side(v), {})
			_stand_at("ap_queue", c + v * 0.55 - u * 3.0, _facing_side(v), {})
			done = true
			break
		if not done:
			break
	if s.role != "ap_security":
		return
	for _n in clampi(int(s.area / 70.0), 1, 5):
		_add("ap_seats", 1.0, "any", [], {}, 0.8)
	_add_all([["pd_console", 0.7], ["bigbin", 1.0], ["bigbin", 0.7], ["ap_bins", 0.8], ["wdeskwall", 0.5]])
	_hang("ap_rules", clampi(int(s.area / 60.0), 1, 4), false)
	_hang("ap_way", 2, false)
	_hang("pd_wallscreens", 1, false)
	_hang("pd_camera", 2, false)
	_hang("ap_poster", 2, false)
	_hang("extinguisher", 1, false)


# ------------------------------------------------------------------ at the gate

## Beside every door to a plane its number, before it the counter.
func _gates(e: Dictionary) -> void:
	for g: Dictionary in e.get("gates", []):
		var a: Vector2 = g.c
		var r := Vector2(-g["in"].y, g["in"].x) * 0.95
		_zones.append(Rect2(a - r, Vector2.ZERO).expand(a + r).expand(a - r + g["in"] * 2.6).expand(a + r + g["in"] * 2.6))
	for g: Dictionary in e.get("gates", []):
		var into: Vector2 = g["in"]
		var right := Vector2(-into.y, into.x)
		var side := _facing_side(into)
		var line := {"airline": _lines[absi(hash(g.ref)) % _lines.size()], "text": "Gate " + String(g.ref)}
		for f: float in ([1.0, -1.0] if rng.randf() < 0.5 else [-1.0, 1.0]):
			if _stand_at("ap_gate", g.c + right * f * 1.95 + into * 0.24, side, line) >= 0:
				break
		var done := false
		for f: float in [1.0, -1.0]:
			for o: float in [2.4, 3.0, 1.9]:
				if not done and _stand_at("ap_podium", g.c + right * f * 2.7 + into * o, side, line, 0.25) >= 0:
					done = true
					_zones.append(Rect2(g.c + right * f * 2.7 + into * (o - 0.9), Vector2.ZERO).grow(0.55))
					break


func _gate_hall(e: Dictionary) -> void:
	_gates(e)
	var a := _long_axis()
	var cross := s.box.size[1 - a]
	var long := s.box.size[a]
	var u := Vector2(1, 0) if a == 0 else Vector2(0, 1)
	var v := Vector2(u.y, u.x)
	var middle := 3.4
	if s.role == "ap_gates" and long > 55.0 and cross > 15.0:
		# Moving walkways, one each way.
		middle = 7.6
		var n := int((long - 16.0) / 24.0)
		for q in mini(n, 7):
			for f: float in [-1.0, 1.0]:
				var d := _choose("ap_walkway")
				var size := Cat.size(rng, d)
				var c := s.box.get_center() + u * (q - (n - 1) * 0.5) * 24.0 + v * f * 0.95
				var side := _facing_side(u * f)
				var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
				var r := Rect2(c - sz * 0.5, sz)
				if _clear(r):
					var k := _put(d, size, _look(d), r, side)
					var part := Vector2(0.2, r.size.y) if side in [0, 2] else Vector2(r.size.x, 0.2)
					pieces[k].solid = true
					pieces[k]["solids"] = [Rect2(r.position, part), Rect2(r.end - part, part)]
					_solids.append_array(pieces[k].solids)
					_zones.append(r.grow(0.3))
	_flights(clampi(int(s.area / 500.0), 1, 5))
	_seating(clampi(int(s.area / 14.0), 2, 84), middle)
	_add_all([["vending", 0.8], ["vending", 0.6], ["ap_wheelchair", 0.8], ["ap_neck", 0.3], ["sc_fountain", 0.9], ["wd_atm", 0.3], ["ap_sizer", 0.6], ["ap_model", 0.3], ["ap_wheelchair", 0.5]])
	_on_the_walls(clampi(int(s.area / 60.0), 1, 14))


func _food_court() -> void:
	for _n in clampi(int(s.area / 90.0), 1, 6):
		_add("ap_foodbar", 1.0, "any", [], {}, 1.2)
	_tables("ho_table", "stackchair", clampi(int(s.area / 9.0), 2, 30), 0.6)
	_add_all([["bigbin", 1.0], ["bigbin", 1.0], ["bigbin", 0.7], ["vending", 0.7], ["mf_fountain", 0.4]])
	_flights(1)
	_on_the_walls(clampi(int(s.area / 60.0), 1, 6))


# ------------------------------------------------------------------ shops

func _news_stand() -> void:
	_add("ho_countersmall", 1.0, "corner", [], {}, 0.8)
	for _n in clampi(int(s.area / 18.0), 1, 4):
		_add("ap_news", 1.0, "any", [], {}, 0.8)
	_add_all([["mf_fridge", 1.0], ["hp_giftshelf", 1.0], ["hp_giftshelf", 0.8], ["ap_neck", 1.0], ["hp_giftshelf", 0.7], ["ap_neck", 0.6], ["ap_model", 0.5], ["mf_fridge", 0.4]])
	for _n in clampi(int(s.area / 22.0), 0, 4):
		_loose("ap_neck" if rng.randf() < 0.6 else "ap_model")
	_hang("ap_poster", 2, false)
	_hang("wallclock", 1, false)


func _food_place() -> void:
	if _add("ap_foodbar", 1.0, "middle", [], {}, 1.2) < 0 and _add("ap_foodbar", 1.0, "any", [], {}, 0.75) < 0:
		# (Openings all around: a small counter, and what is sold in a fridge.)
		_add("ho_countersmall", 1.0, "any", [], {}, 0.7)
		_add("mf_fridge", 1.0, "any", [], {}, 0.6)
	elif s.area > 40.0:
		_add("ap_foodbar", 0.8, "any", [], {}, 1.1)
	_tables("ho_table", "stackchair", clampi(int(s.area / 8.0), 1, 7), 0.5)
	_add_all([["bigbin", 1.0], ["mf_fridge", 0.6], ["oplant", 0.6]])
	_hang("ap_poster", 2, false)
	_hang("wallscreen", 1, false)


## For those who paid to sit elsewhere.
func _club_lounge() -> void:
	_add("ho_buffet", 0.9, "any", [], {}, 0.9)
	if s.area > 45.0:
		_bar_at()
	_seat_groups(clampi(int(s.area / 16.0), 1, 5))
	for _n in clampi(int(s.area / 14.0), 1, 6):
		_add("loungechair", 1.0, "any", [], {}, 0.6)
	_add_all([["ho_leaflets", 0.5], ["obook", 0.7], ["entry", 0.6], ["oplant", 1.0], ["oplant", 0.7]])
	_hang("ap_board", 1, false)
	_hang("picture", 3)
	_hang("wallscreen", 1)


# ------------------------------------------------------------------ bags and freight

func _bag_room() -> void:
	var a := _long_axis()
	var u := Vector2(1, 0) if a == 0 else Vector2(0, 1)
	if s.area > 90.0:
		for q in clampi(int(s.area / 260.0), 1, 4):
			for c: Vector2 in ([s.box.get_center()] if q == 0 else []) + _anywhere().slice(0, 30):
				if _stand_at("ap_sorter", c, _facing_side(Vector2(u.y, u.x)), {}, 0.9) >= 0:
					break
	_add("ap_belt", 0.8, "any", [], {}, 0.9)
	for q in clampi(int(s.area / 45.0), 1, 14):
		var group: String = ["ap_dolly", "ap_dolly", "ap_tug", "ap_uld"][q % 4]
		for c: Vector2 in _anywhere().slice(0, 25):
			if _stand_at(group, c, _facing_side(u * (1.0 if q % 3 else -1.0)), {}, 0.45) >= 0:
				break
	_add_all([["ap_belt", 0.6], ["shelving", 1.0], ["ap_cylinder", 0.9], ["wdeskwall", 0.7], ["bigbin", 1.0], ["olocker", 0.7], ["fs_cones", 0.8], ["ap_wheelchair", 0.5], ["workbench", 0.5], ["shelving", 0.6]])
	_hang("ap_safety", 1, false)
	_hang("extinguisher", 2, false)
	_hang("wallclock", 1, false)
	_hang("ap_diagram", 1, false)


func _freight_hall() -> void:
	var a := _long_axis()
	var u := Vector2(1, 0) if a == 0 else Vector2(0, 1)
	var v := Vector2(u.y, u.x)
	# In rows, two deep, with ways for the fork lift.
	var list := []
	var step := maxf(2.9, sqrt(s.area / 44.0))
	var nx := int((s.box.size[a] - 3.0) / step)
	var ny := int((s.box.size[1 - a] - 3.0) / (step + 0.9))
	var group := "ap_uld" if _site.k == "x" and _hosp % 3 == 0 else "ap_pallet"
	for i in nx:
		for j in ny:
			if rng.randf() < 0.30:
				continue
			var d := _choose(group if rng.randf() < 0.7 else ("ap_uld" if group == "ap_pallet" and s.area > 350.0 else "ap_pallet"))
			var size := Cat.size(rng, d)
			var side := _facing_side(v * (1.0 if j % 2 else -1.0))
			var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
			var c := s.box.get_center() + u * (i - (nx - 1) * 0.5) * step + v * (j - (ny - 1) * 0.5) * (step + 0.9)
			list.append([d, size, Rect2(c - sz * 0.5, sz), side, 0.0])
	for k in range(0, list.size(), 5):
		_set_out(list.slice(k, k + 5))
	for _n in clampi(int(s.area / 120.0), 1, 6):
		_add("shelving", 1.0, "any", [], {}, 0.8)
	_add_all([["ap_dolly", 0.7], ["wdeskwall", 1.0], ["ap_cylinder", 0.8], ["mf_handtruck", 0.9], ["bigbin", 1.0], ["olocker", 0.6], ["fs_cones", 0.5]])
	_hang("extinguisher", 2, false)
	_hang("ap_safety", 1, false)
	_hang("wallclock", 1, false)


# ------------------------------------------------------------------ hangars

## Longest walls first: that is where a mechanic's things are.
func _by_length() -> Array:
	var walls := s.walls.duplicate()
	walls.sort_custom(func(p, q): return float(p.t1) - float(p.t0) > float(q.t1) - float(q.t0))
	return walls


func _hangar() -> void:
	var walls := _by_length()
	var jets: bool = s.area > 900.0 and s.height > 7.0
	for _n in clampi(int(s.area / 260.0), 1, 4):
		_add("workbench", 1.0, "any", walls, {}, 0.7)
	if jets:
		_add("ap_turbofan", 0.9, "corner", [], {}, 0.8)
		if rng.randf() < 0.4:
			_loose("ap_turbofan")
	_add_all([["toolchest", 1.0], ["ap_oil", 1.0], ["ap_engine", 0.9], ["ap_dragger", 1.0], ["ap_jacks", 0.8], ["ap_steps", 0.8], ["ap_cylinder", 0.9], ["ap_gpu", 0.7], ["vv_compressor", 0.7], ["shelving", 1.0], ["bigbin", 1.0],
		["ap_wingstand", 0.45], ["ap_propstand", 0.5], ["shelving", 0.8], ["toolchest", 0.6], ["ap_engine", 0.4], ["fridge", 0.5], ["osofa", 0.45], ["fs_cones", 0.5], ["ap_oil", 0.5], ["ap_steps", 0.5 if jets else 0.2],
		["shelving", 0.7 if s.area > 400.0 else 0.0], ["workbench", 0.7 if s.area > 400.0 else 0.0], ["ap_tug", 0.7 if jets else 0.0], ["vv_reel", 0.5], ["stackchair", 0.6], ["ap_plantable", 0.25], ["garagecab", 0.6]])
	_hang("ap_prop", 1 if rng.randf() < 0.7 else 0, false)
	_hang("ap_safety", 2, false)
	_hang("extinguisher", clampi(int(s.area / 250.0), 1, 5), false)
	_hang("ap_chart", 1 if rng.randf() < 0.6 else 0, false)
	_hang("garagehang", 1, false)
	_hang("wallclock", 1, false)
	_hang("ap_photos", 1 if rng.randf() < 0.5 else 0, false)


## One of a row: some are spotless, most are somebody's second garage.
func _small_hangar() -> void:
	var walls := _by_length()
	_add("workbench", 0.9, "any", walls, {}, 0.6)
	var full := rng.randf()
	_add_all([["toolchest", 0.7], ["ap_oil", 0.6], ["ap_dragger", 0.8], ["shelving", 0.8 * full + 0.2], ["garagecab", 0.6], ["fridge", 0.4 * full + 0.1], ["osofa", 0.35 * full], ["ap_steps", 0.15], ["ap_jacks", 0.25], ["ap_engine", 0.15 * full + 0.05],
		["bigbin", 0.6], ["stackchair", 0.6], ["ap_cylinder", 0.25], ["garagefloor", 0.6 * full], ["ap_wingstand", 0.12 * full], ["vv_compressor", 0.4], ["shelving", 0.5 * full]])
	_hang("extinguisher", 1, false)
	_hang("ap_prop", 1 if rng.randf() < 0.25 else 0, false)
	_hang("ap_safety", 1 if rng.randf() < 0.4 else 0, false)
	_hang("ap_chart", 1 if rng.randf() < 0.3 else 0, false)
	_hang("garagehang", 1 if rng.randf() < 0.5 else 0, false)
	_hang("ap_photos", 1 if rng.randf() < 0.3 else 0, false)


func _air_museum() -> void:
	_add("ho_countersmall", 1.0, "corner", [], {}, 0.8)
	for q in clampi(int(s.area / 60.0), 2, 22):
		_loose(["ap_case", "ap_touch", "ap_model", "ap_case", "ap_engine", "ap_touch"][q % 6])
	if s.area > 600.0:
		_loose("ap_turbofan")
		_loose("ap_sim")
	for _n in clampi(int(s.area / 140.0), 1, 8):
		_add("ap_case", 0.9, "any", [], {}, 0.9)
	_add_all([["ap_propstand", 0.8], ["ap_wingstand", 0.7], ["ap_engine", 1.0], ["pd_flag", 0.8], ["sideseat", 0.8], ["ho_leaflets", 1.0], ["bigbin", 0.7], ["ap_oil", 0.3]])
	_hang("ap_prop", clampi(int(s.area / 260.0), 1, 4), false)
	_hang("ap_photos", clampi(int(s.area / 90.0), 2, 9), false)
	_hang("ap_name", 1, false)
	_hang("ap_poster", clampi(int(s.area / 200.0), 1, 5), false)
	_hang("extinguisher", 2, false)
	_hang("ap_chart", 1, false)


# ------------------------------------------------------------------ pilots

func _front_of_fbo() -> void:
	if _desk_before(["ap_fbo", "ap_fbosmall"], 1.15) < 0:
		_add("ap_fbosmall", 1.0, "any", [], {}, 0.8)
	_seat_groups(clampi(int(s.area / 24.0), 1, 3))
	_chair_row("guest", 3)
	_add_all([["ocoffee", 1.0], ["ap_model", 0.8], ["ho_leaflets", 0.9], ["vending", 0.4], ["oplant", 0.8], ["ap_plantable", 0.3 if s.area > 35.0 else 0.0], ["otrash", 0.8]])
	_hang("ap_name", 1, false)
	_hang("ap_weather", 1, false)
	_hang("ap_keys", 1, false)
	_hang("ap_photos", 1, false)
	_hang("ap_prop", 1 if rng.randf() < 0.5 else 0, false)
	_hang("ap_diagram", 1, false)
	_hang("ap_chart", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wallclock", 2, false)
	_hang("extinguisher", 1, false)


## Where they wait for better weather, and eat the free cookies.
func _pilots_lounge() -> void:
	_seat_groups(1)
	for _n in clampi(int(s.area / 9.0), 1, 4):
		_add("fs_recliner" if rng.randf() < 0.35 else "loungechair", 1.0, "any", [], {}, 0.6)
	if s.area > 20.0:
		_tables("breaktable", "stackchair", 1, 0.5)
	_add_all([["ocoffee", 1.0], ["obook", 0.8], ["fridge", 0.4], ["vending", 0.3], ["ap_model", 0.4], ["oplant", 0.5], ["otrash", 0.7]])
	_hang("wallscreen", 1)
	_hang("ap_weather", 1, false)
	_hang("ap_photos", 1, false)
	_hang("ap_chart", 1, false)
	_hang("ap_poster", 1, false)
	_hang("wallclock", 1, false)


func _planning_room() -> void:
	_add("ap_plantable", 1.0, "any", [], {}, 0.7)
	var n := _add("smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n)
	_add_all([["ap_plantable", 0.5 if s.area > 16.0 else 0.0], ["obook", 0.7], ["vfile", 0.5], ["stackchair", 0.7], ["otrash", 0.7]])
	_hang("ap_weather", 1, false)
	_hang("ap_chart", 1, false)
	_hang("ap_diagram", 1, false)
	_hang("ap_headsets", 1, false)
	_hang("ap_radar", 1 if rng.randf() < 0.4 else 0, false)
	_hang("wallclock", 1, false)


func _simulators() -> void:
	for _n in clampi(int(s.area / 13.0), 1, 3):
		if _add("ap_sim", 1.0, "corner", [], {}, 0.6) < 0:
			_loose("ap_sim")
	_add_all([["smalldesk", 0.7], ["stackchair", 0.8], ["obook", 0.6]])
	_hang("ap_chart", 1, false)
	_hang("ap_diagram", 1, false)
	_hang("ap_headsets", 1, false)
	_hang("ap_photos", 1, false)


func _ground_school() -> void:
	var walls := s.walls.filter(func(w): return (w.windows as Array).is_empty())
	if walls.is_empty():
		walls = s.walls.duplicate()
	walls.sort_custom(func(p, q): return float(p.t1) - float(p.t0) > float(q.t1) - float(q.t0))
	for w: Dictionary in walls:
		if _rows(w, "tabletchair" if _hosp % 2 else "stackchair", 2.2, 0.6, 0.9, 2, 0.8, 5, 0.7, 0.06) == 0:
			continue
		var m := (float(w.t0) + float(w.t1)) * 0.5
		if _mount(w, m, "whiteboard", 0.95) < 0:
			_mount(w, m, "wallscreen", 1.15)
		_mount(w, m - 2.3, "ap_chart", 0.95)
		_mount(w, m + 2.3, "ap_diagram", 1.10)
		break
	_add_all([["ap_model", 0.9], ["ap_engine", 0.35], ["obook", 0.8], ["ap_plantable", 0.4], ["ocoffee", 0.4], ["otrash", 0.7]])
	_hang("ap_safety", 1, false)
	_hang("ap_chart", 1, false)
	_hang("ap_headsets", 1, false)
	_hang("ap_photos", 1, false)
	_hang("wallclock", 1, false)


## Those who say which plane goes where.
func _flight_ops() -> void:
	for _n in clampi(int(s.area / 12.0), 1, 3):
		var n := _add("ap_console", 1.0, "any", [], {}, 0.8)
		_seat_at(n, "taskchair")
	var n := _add("smalldesk", 0.9)
	_seat_at(n, "taskchair")
	_things_on(n)
	_add_all([["vfile", 0.8], ["ocoffee", 0.5], ["printstand", 0.5], ["otrash", 0.9]])
	_hang("pd_radios", 1, false)
	_hang("ap_radar", 1, false)
	_hang("ap_weather", 1, false)
	_hang("ap_diagram", 1, false)
	_hang("whiteboard", 1 if rng.randf() < 0.6 else 0, false)
	_hang("wallclock", 2, false)


func _air_office() -> void:
	var n := _add("smalldesk", 1.0)
	_seat_at(n, "taskchair")
	_things_on(n)
	if s.area > 16.0:
		n = _add("smalldesk", 0.7)
		_seat_at(n, "taskchair")
		_things_on(n)
	_add_all([["guest", 0.8], ["vfile", 0.9], ["obook", 0.7], ["lateral", 0.5], ["ap_model", 0.25], ["otrash", 0.9]])
	_add("oplant", 0.4, "corner")
	_hang("ap_chart", 1 if rng.randf() < 0.45 else 0, false)
	_hang("ap_photos", 1 if rng.randf() < 0.5 else 0, false)
	_hang("ap_diagram", 1 if rng.randf() < 0.3 else 0, false)
	_hang("pinboard", 1 if rng.randf() < 0.5 else 0, false)
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)


func _air_meeting() -> void:
	_meeting()
	_hang("ap_photos", 1, false)
	_hang("ap_chart", 1 if rng.randf() < 0.6 else 0, false)
	_add("pd_flag", 0.4, "corner")


func _air_hall() -> void:
	if minf(s.box.size.x, s.box.size.y) > 2.2:
		_add_all([["sideseat", 0.5], ["ap_model", 0.3], ["ocooler", 0.5], ["oplant", 0.4]])
	_hang("ap_photos", clampi(int(s.area / 18.0), 1, 4), false)
	_hang("ap_poster", clampi(int(s.area / 20.0), 1, 3), false)
	_hang("ap_safety", 1 if rng.randf() < 0.3 else 0, false)
	_hang("extinguisher", 1, false)


func _air_store() -> void:
	match rng.randi() % 3:
		0: _add_all([["shelving", 1.0], ["ap_oil", 1.0], ["shelving", 0.8], ["toolchest", 0.6]])
		1: _add_all([["janitor", 1.0], ["shelving", 1.0], ["mf_mop", 0.9], ["sc_mopsink", 0.7], ["supplyshelf", 0.6]])
		_: _add_all([["shelving", 1.0], ["supplyshelf", 1.0], ["vfile", 0.7], ["shelving", 0.8], ["ap_wheelchair", 0.4]])
	_add("shelving", 0.5)


func _ground_crew() -> void:
	for _n in clampi(int(s.area / 9.0), 1, 4):
		_add("olocker", 1.0)
	_tables("breaktable", "stackchair", clampi(int(s.area / 14.0), 1, 3), 0.5)
	_add_all([["fridge", 0.9], ["ocoffee", 0.8], ["vending", 0.6], ["osofa", 0.5], ["bigbin", 0.8], ["fs_cones", 0.2]])
	_hang("ap_safety", 1, false)
	_hang("ap_diagram", 1, false)
	_hang("timeclock", 1, false)
	_hang("wallscreen", 1 if rng.randf() < 0.5 else 0, false)
	_hang("wallclock", 1, false)
