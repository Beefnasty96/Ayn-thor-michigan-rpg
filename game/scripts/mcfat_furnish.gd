class_name McFatFurnish
extends OfficeFurnish
## Decides what stands where in a McFatface, from the designs of FurnitureMcFatface: the counter with
## its tills and menu boards, booths along the windows, the kitchen line, shelves in the cooler and
## the stock room, stalls in the restrooms. How a room is filled and checked is HomeFurnish's. The
## crew room and the manager's office are like other offices.

const CREW_GAP := 1.42        ## from the wall behind the counter to the counter

var _store: Dictionary        ## {"style", "seed", "front": side of the dining end, "lane", "restrooms", "share"}
## What the counter is made of (WeedFurnish has other things).
var _line := {"till": "mf_counter", "other": "mf_pickup", "menu": "mf_menu", "kiosk": "mf_kiosk", "behind": ["mf_hot", "mf_backbar", "mf_backbar", "mf_backbar"]}


func _taste(e: Dictionary) -> Dictionary:
	_store = e.mcf
	var h := company(e.home, "restaurant")
	# One kind of booth and chair to a restaurant.
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(_store.seed), "taste"])
	for group: String in ["mf_booth", "mf_chair", "mf_counter", "mf_kiosk", "mf_bin", "mf_stall", "mf_washstand"]:
		h.same[group] = Cat.choose(r, group).id
	return h


func _fixed(group: String) -> bool:
	return super(group) or group in ["mf_counter", "mf_pickup", "mf_booth", "mf_stall", "mf_bar", "mf_play"]


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).left(2) in ["m_", "c_", "ts", "bq"]:
		return super(d, own)
	var l := Cat.look(rng, d, home.style)
	l["theme"] = int(_store.style)
	if int(_store.get("brand", 0)) != 0:      # (an All-Mart's back rooms have none)
		l["brand"] = int(_store.brand)
	return l


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"mf_dining": _dining_room()
		"mf_kitchen": _burger_kitchen()
		"mf_cooler": _walk_in()
		"mf_stock": _stock_room()
		"mf_crew": _crew_room()
		"mf_restroom": _restroom()
		_: _manager()


## Walls on one side of the room, the longest first.
func _on_side(side: int) -> Array:
	var out := s.walls.filter(func(w): return int(w.side) == side)
	out.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	return out


## The same wall as if it had no windows: for what may stand before them.
static func _bare(w: Dictionary) -> Dictionary:
	var out := w.duplicate()
	out.windows = []
	return out


## Many outlines are a little askew: the wall as far in as it takes for things to stand along it.
func _inside(w: Dictionary) -> Dictionary:
	if s.whole:
		return w
	var best := w
	var most := 0.0
	for n in 9:
		var o := w.duplicate()
		o["at"] = float(w.at) + n * 0.1 * (1.0 if int(w.side) in [0, 3] else -1.0)
		var fit := 0.0
		var t: float = w.t0
		while t < float(w.t1) - 0.3:
			fit += 1.0 if s.holds(S.strip(o, t, t + 0.3, 0.0, 0.3)) else 0.0
			t += 0.3
		if fit > most * 1.1 + 0.5:
			best = o
			most = fit
	return best


## Something no restaurant does without: before a window if there is no other place.
func _need(group: String, walls: Array) -> void:
	if _add(group, 1.0, "any", walls) < 0:
		_add(group, 1.0, "any", walls.map(_bare))


# ------------------------------------------------------------------ the dining room

func _dining_room() -> void:
	var back := (int(_store.front) + 2) % 4
	var behind := _on_side(back)
	var counter := {}
	if not behind.is_empty():
		counter = _counter(behind[0])
	var others := s.walls.filter(func(w): return int(w.side) != back).map(_inside)
	# What customers go to first, near the counter.
	var near := others.filter(func(w): return int(w.side) != int(_store.front))
	if near.is_empty():
		near = others
	_need("mf_fountain", near)
	if s.area > 45.0:
		_kiosks(counter)
	_need("mf_bin", others)
	if s.area > 110.0 and int(_store.seed) / 7 % 2 == 0:
		_corner("mf_play")
	elif s.area > 70.0 and int(_store.seed) / 7 % 3 == 0:
		_corner("mf_playsmall")
	if rng.randf() < 0.8:
		_need("mf_condiments", others)
	if s.area > 60.0:
		_add("mf_mascot", 0.75, "corner")
		_add("mf_toys", 0.7)
	# Booths along the windows, tables in the middle.
	var rows := others.duplicate()
	rows.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	for n in rows.size():
		if n == rows.size() - 1 and n > 0 and rng.randf() < 0.55:
			_window_bar(rows[n])
		_booths(rows[n], 0.92 if n == 0 else 0.75)
	_add("mf_bin", 0.9)
	for _n in clampi(int(s.area / 8.0), 1, 16):
		if _table(["mf_table"], "mf_chair", 0.46, "mf_trays", _anywhere()) < 0:
			break
	_add_all([["mf_kids", 0.9], ["mf_papers", 0.6], ["mf_kids", 0.4], ["mf_bin", 0.4 if s.area > 90.0 else 0.0], ["mf_wetfloor", 0.35]])
	if s.area > 80.0 and rng.randf() < 0.4:
		_need("mf_games", others)
	if rng.randf() < 0.5:
		_need("mf_planter", others)
	_hang("mf_name", 1 if rng.randf() < 0.5 else 0, false)
	_add("oplant", 0.5, "corner")
	_hang("mf_mural", 1 if rng.randf() < 0.7 else 0, false)
	_hang("mf_face", 1, false)
	_hang("mf_poster", rng.randi_range(2, 5))
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.7 else 0, false)


## Tills and display cases in a row before the kitchen wall, room for the crew behind them, menus
## over their heads. Returns {"w": the kitchen's wall, "t0", "t1"} or {}.
func _counter(w: Dictionary) -> Dictionary:
	var t0: float = w.t0
	var t1: float = w.t1
	var a := 0 if int(w.side) in [0, 2] else 1
	var gap_high: bool = Vector2(_store.lane)[a] <= 0.0         # the way in for the crew is far from the drive-through
	var toilets := false
	for r: Rect2 in _store.restrooms:
		if r.position[a] < t1 and r.end[a] > t0:
			# Its doors stay free.
			if r.get_center()[a] > (t0 + t1) * 0.5:
				t1 = minf(t1, r.position[a] - 0.25)
				gap_high = true
			else:
				t0 = maxf(t0, r.end[a] + 0.25)
				gap_high = false
			toilets = true
	var from := t0
	var to := t1
	if gap_high:
		to -= 0.95 if not toilets else 0.55
	else:
		from += 0.95 if not toilets else 0.55
	if to - from < 1.1:
		return {}
	var d0 := _choose(_line.till)
	var size := Cat.size(rng, d0)
	var n := maxi(1, int((to - from) / size.x))
	n = mini(n, 9)
	size.x = minf((to - from) / n, 1.30)
	# Up against the wall away from the gap.
	var start := from if gap_high else to - n * size.x
	var tills := clampi(n / 2, 1, 4)
	var placed := 0
	for q in n:
		# Tills in the middle, pickup and pies at the end by the drive-through.
		var k := q if gap_high else n - 1 - q
		var group: String = _line.till if k >= n - tills else _line.other
		var d := _choose(group)
		var t := start + q * size.x
		var r := S.strip(w, t, t + size.x, CREW_GAP, CREW_GAP + size.z)
		var in_way := _blocked.any(func(b): return b.grow(-0.04).intersects(r))
		if in_way or not s.holds(r) or not _way_past(r, true):
			continue
		var i := _put(d, size, _look(d), r, int(w.side))
		pieces[i]["counter"] = true
		_zones.append(S.strip(w, t, t + size.x, CREW_GAP + size.z, CREW_GAP + size.z + 1.0))
		placed += 1
	if placed == 0:
		return {}
	# Menus side by side.
	var menu := _choose(_line.menu)
	var msize := Cat.size(rng, menu)
	var boards := mini(int((t1 - t0) / msize.x), 6)
	var m0 := clampf(start + n * size.x * 0.5 - boards * msize.x * 0.5, t0, t1 - boards * msize.x)
	if float(menu.hang) + msize.y < s.height:
		for q in boards:
			if not s.holds(S.strip(w, m0 + q * msize.x, m0 + (q + 1) * msize.x, 0.05, msize.z)):
				continue
			var l := _look(menu)
			l["page"] = q
			_against(w, m0 + q * msize.x, menu, msize, l, float(menu.hang))
	# Machines against the wall behind the crew.
	var part := w.duplicate()
	part.t0 = maxf(t0, start)
	part.t1 = minf(t1, start + n * size.x)
	for group: String in _line.behind:
		_add_behind(part, group)
	return {"w": w, "t0": start, "t1": start + n * size.x}


## A machine behind the counter.
func _add_behind(w: Dictionary, group: String) -> void:
	for _try in 3:
		var d := _choose(group)
		if pieces.any(func(p): return p.d.id == d.id):
			continue
		var size := Cat.size(rng, d)
		for x: Array in _shuffle(_spans(w, size.z, 0.0, 1.7, 0.0)):
			if float(x[1]) - float(x[0]) < size.x:
				continue
			var t := rng.randf_range(x[0], float(x[1]) - size.x)
			var r := S.strip(w, t, t + size.x, 0.01, size.z + 0.01)
			if _blocked.any(func(b): return b.intersects(r)) or not _way_past(r, true):
				continue
			_against(w, t, d, size, _look(d), 0.0, 0.01)
			return


## Screens to order from, before the counter or along a wall.
func _kiosks(counter: Dictionary) -> void:
	var d := _choose(_line.kiosk)
	var size := Cat.size(rng, d)
	var look := _look(d)
	var many := 2 if s.area < 90.0 else rng.randi_range(2, 4)
	if not counter.is_empty() and rng.randf() < 0.6:
		var w: Dictionary = counter.w
		var room: float = minf(s.box.size.x, s.box.size.y)
		if room > 5.5:
			var at := CREW_GAP + 0.62 + 2.1
			var t := lerpf(counter.t0, counter.t1, 0.5) - many * (size.x + 0.25) * 0.5
			var done := 0
			for q in many:
				var r := S.strip(w, t, t + size.x, at, at + size.z)
				if _clear(r.grow(0.2)) and _way_past(r):
					_put(d, size, look, r, int(w.side))
					_zones.append(S.strip(w, t, t + size.x, at + size.z, at + size.z + 0.7))
					done += 1
				t += size.x + 0.25
			if done > 0:
				return
	for _q in many:
		_add(_line.kiosk, 1.0, "any", [], look)


## Something large in a corner of the room.
func _corner(group: String) -> bool:
	for _try in 2:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		if size.y > s.height - 0.05:
			continue
		for w: Dictionary in _shuffle(s.walls.filter(func(o): return int(o.side) != (int(_store.front) + 2) % 4)):
			for t: float in [float(w.t0), float(w.t1) - size.x]:
				var r := S.strip(w, t, t + size.x, 0.02, size.z + 0.02)
				if t > float(w.t0) - 0.01 and _clear(r) and _way_past(r, true):
					_against(w, t, d, size, _look(d), 0.0, 0.02)
					return true
	return false


func _booths(w: Dictionary, share: float) -> void:
	var d := _choose("mf_booth")
	var size := Cat.size(rng, d)
	var look := _look(d)
	for x: Array in _spans(_bare(w), size.z, 0.0, 1.2, 0.85):
		var n := int((float(x[1]) - float(x[0])) / (size.x + 0.03))
		if n == 0:
			continue
		var pad := (float(x[1]) - float(x[0]) - n * size.x) / n
		if n > 1:
			pad = minf(pad, 0.25)
		var t := float(x[0]) + (float(x[1]) - float(x[0]) - n * (size.x + pad)) * 0.5 + pad * 0.5
		for q in n:
			var r := S.strip(w, t, t + size.x, 0.02, size.z + 0.02)
			if rng.randf() < share and _clear(r) and _way_past(r):
				var i := _put(d, size, look, r, int(w.side))
				pieces[i]["wall"] = w
				pieces[i]["t"] = t
				_zones.append(S.strip(w, t, t + size.x, size.z, size.z + 0.7))
			t += size.x + pad


func _window_bar(w: Dictionary) -> void:
	var d := _choose("mf_bar")
	var size := Cat.size(rng, d)
	for x: Array in _spans(_bare(w), size.z, 0.0, 1.1, 0.6):
		if float(x[1]) - float(x[0]) < size.x:
			continue
		var t := rng.randf_range(x[0], float(x[1]) - size.x)
		var r := S.strip(w, t, t + size.x, 0.02, size.z + 0.02)
		if _clear(r) and _way_past(r):
			_against(w, t, d, size, _look(d), 0.0, 0.02)
			return


# ------------------------------------------------------------------ behind the scenes

## A kitchen: hot things under hoods along one wall, tables back to back in the middle.
func _burger_kitchen() -> void:
	# At the drive-through's windows.
	var lane: Vector2 = _store.lane
	if lane != Vector2.ZERO:
		var side := FloorPlanner.side_of(-lane)
		for w: Dictionary in _on_side(side).slice(0, 1):
			for _n in 2:
				_add("mf_drivetill", 1.0, "any", [w])
			_add("mf_bags", 0.8, "any", [w])
			_hang_at(w, "mf_screen")
	var inner := s.walls.filter(func(w): return lane == Vector2.ZERO or int(w.side) != FloorPlanner.side_of(-lane))
	for group: String in ["mf_fryer", "mf_grill", "mf_grill", "mf_fryer"]:
		var n := _add(group, 1.0 if s.area > 24.0 or group == "mf_grill" else 0.8, "any", inner)
		_hood_over(n)
	_add("mf_frystation", 1.0)
	_add("mf_sink3", 1.0, "any", inner)
	_add("mf_fridge", 1.0, "corner")
	_add("mf_freezer", 0.9)
	_islands()
	_add("mf_hot", 1.0)
	_add("mf_bunrack", 1.0)
	_add("mf_handsink", 0.9)
	_add("mf_ice", 0.7)
	_add("mf_kitchenbin", 1.0)
	_add_all([["mf_steel", 0.9], ["mf_bunrack", 0.7], ["mf_shelf", 0.7], ["mf_fridge", 0.4], ["mf_milk", 0.4], ["mf_kitchenbin", 0.6], ["mf_steel", 0.6], ["mf_mop", 0.3], ["mf_boxes", 0.5], ["mf_wetfloor", 0.2]])
	_hang("mf_wallshelf", rng.randi_range(1, 3))
	_hang("mf_screen", rng.randi_range(1, 2), false)
	_hang("firstaid", 1 if rng.randf() < 0.6 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.7 else 0, false)
	_hang("paperwall", 1 if rng.randf() < 0.6 else 0, false)


func _hood_over(n: int) -> void:
	if n < 0 or s.height < 2.65:
		return
	var d := _choose("mf_hood")
	var p: Dictionary = pieces[n]
	_on_top_at(n, d, Vector3(p.s.x, 0.55, minf(0.95, float(p.s.z) + 0.15)), _look(d), 0.0, 0.0, float(d.hang))


## Tables back to back down the middle, where people get past on all sides.
func _islands() -> void:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var cross := s.box.size[1 - a]
	var along := s.box.size[a]
	if cross < 4.3 or along < 4.0:
		var spot := _table_free("mf_prep")
		if spot < 0:
			_add("mf_prep", 1.0)
		return
	var c := s.box.get_center()[1 - a]
	for side: int in ([0, 2] if a == 0 else [3, 1]):
		var w := {"side": side, "at": c + (0.005 if side in [0, 3] else -0.005), "t0": s.box.position[a] + 1.0, "t1": s.box.end[a] - 1.0, "windows": []}
		var t: float = w.t0 + rng.randf_range(0.0, 0.2)
		while t < float(w.t1) - 1.2:
			var d := _choose("mf_prep")
			var size := Cat.size(rng, d)
			if t + size.x > float(w.t1):
				break
			var r := S.strip(w, t, t + size.x, 0.0, size.z)
			if _clear(r) and _way_past(r, true):
				_put(d, size, _look(d), r, side)
				_zones.append(S.strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS))
			t += size.x + 0.01


## A piece standing free anywhere. Returns its number, or -1.
func _table_free(group: String) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	for c: Vector2 in _anywhere():
		var side := rng.randi() % 4
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		var r := Rect2(c - sz * 0.5, sz)
		if _clear(r.grow(0.8)) and _way_past(r, true):
			return _put(d, size, _look(d), r, side)
	return -1


func _walk_in() -> void:
	for _n in clampi(int(s.area / 2.2), 2, 7):
		_add("mf_coolshelf", 1.0)
	_add_all([["mf_milk", 1.0], ["mf_boxes", 0.9], ["mf_milk", 0.6], ["mf_boxes", 0.5]])


func _stock_room() -> void:
	if s.area > 13.0:
		_add("mf_pallet", 0.8, "corner")
	for _n in clampi(int(s.area / 3.0), 1, 6):
		_add("mf_shelf", 1.0)
	_add("mf_syrup", 1.0)
	_add_all([["mf_gas", 0.8], ["mf_boxes", 1.0], ["mf_ice", 0.5], ["mf_crates", 0.9], ["mf_boxes", 0.8], ["mf_handtruck", 0.6], ["mf_mop", 0.8]])
	_hang("extinguisher", 1 if rng.randf() < 0.5 else 0, false)


func _crew_room() -> void:
	_add("olocker", 1.0)
	_add("olocker", 0.8)
	_add("ocoats", 0.6)
	_table(["breaktable"], "stackchair", 0.38, "tableset", _anywhere())
	_add_all([["minifridge", 0.8], ["bigbin", 0.7], ["ostore", 0.5], ["janitorsmall", 0.4], ["comfort", 0.3]])
	_chair_row("stackchair", 1)
	_hang("timeclock", 1, false)
	_hang("breakwall", 1 if rng.randf() < 0.8 else 0, false)
	_hang("mf_poster", 1)
	_hang("wallclock", 1 if rng.randf() < 0.6 else 0, false)


func _restroom() -> void:
	# The stall far from the door.
	var list := []
	for w: Dictionary in s.walls:
		list.append([_from_door(w) + rng.randf() * 0.2, w])
	list.sort_custom(func(a, b): return a[0] > b[0])
	var n := -1
	for e: Array in list:
		n = _add("mf_stall", 1.0, "corner", [e[1]])
		if n >= 0:
			break
	n = _add("mf_washstand", 1.0)
	if n < 0:
		n = _add("mf_handsink", 1.0)
	if n >= 0 and pieces[n].has("wall"):
		var d := _choose("mf_mirror")
		var size := Cat.size(rng, d)
		var p: Dictionary = pieces[n]
		size.x = minf(size.x, float(p.s.x))
		var t := float(p.t) + (float(p.s.x) - size.x) * 0.5
		if _spans(p.wall, size.z, float(d.hang), float(d.hang) + size.y, 0.0).any(func(x): return t >= float(x[0]) - 0.001 and t + size.x <= float(x[1]) + 0.001):
			_against(p.wall, t, d, size, _look(d), float(d.hang))
	if s.id % 2 == 0:
		_add("mf_urinal", 0.8)
	_add("mf_restbin", 0.9)
	_hang("mf_towels", 1, false)
	_hang("mf_dryer", 1 if rng.randf() < 0.6 else 0, false)
	_hang("mf_changing", 1 if rng.randf() < 0.5 else 0, false)
