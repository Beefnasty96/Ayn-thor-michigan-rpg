class_name TacoFurnish
extends McFatFurnish
## Decides what stands where in a Taco Shell: as in a McFatface, but with FurnitureTaco's counters,
## booths and bins, a sauce bar, buckets under the leaks, notes on what is broken, and a cot for the
## night shift.

## McFatface's groups and what stands there instead: [group, how often].
const OURS := {"mf_counter": ["ts_counter", 1.0], "mf_pickup": ["ts_pickup", 1.0], "mf_booth": ["ts_booth", 1.0], "mf_table": ["ts_table", 1.0], "mf_chair": ["ts_chair", 1.0],
	"mf_bin": ["ts_bin", 1.0], "mf_backbar": ["ts_backbar", 0.8], "mf_hot": ["ts_hot", 0.75], "mf_grill": ["ts_grill", 1.0], "mf_prep": ["ts_prep", 0.8],
	"mf_mascot": ["ts_look", 1.0], "mf_toys": ["ts_fun", 1.0], "mf_games": ["ts_fun", 1.0], "mf_coolshelf": ["ts_cold", 0.65], "mf_shelf": ["ts_shelf", 0.7],
	"mf_bunrack": ["ts_shellrack", 1.0], "mf_pallet": ["ts_pallet", 1.0], "mf_condiments": ["ts_saucebar", 1.0]}


func _taste(e: Dictionary) -> Dictionary:
	var h := super(e)
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(_store.seed), "shell"])
	h.same["ts_booth"] = Cat.choose(r, "ts_booth").id
	# The tables match. The chairs are whatever there was, at half of them.
	h.same["ts_table"] = Cat.choose(r, "ts_table").id
	if r.randf() < 0.5:
		h.same["ts_chair"] = Cat.choose(r, "ts_chair").id
	return h


func _fixed(group: String) -> bool:
	return super(group) or group in ["ts_counter", "ts_pickup", "ts_booth"]


func _choose(group: String, most_w := INF) -> Dictionary:
	if OURS.has(group) and rng.randf() < float(OURS[group][1]):
		var d := super(OURS[group][0], most_w)
		if not d.is_empty():
			return d
	return super(group, most_w)


## A bucket where it drips, well inside the room.
func _leaks(share: float) -> void:
	if rng.randf() >= share:
		return
	var d := _choose("ts_leak")
	var size := Cat.size(rng, d)
	for c: Vector2 in _anywhere():
		var r := Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
		if s.holds(r) and _clear(r.grow(0.7)) and _way_past(r, true):
			_put(d, size, _look(d), r, 0)
			return


## On a wall wherever there is room for it, over the windows or lower: _hang gives up sooner.
func _mount(group: String) -> void:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	for y: float in [float(d.hang), 1.60, 1.30]:
		if y + size.y > s.height - 0.08:
			continue
		for w: Dictionary in _shuffle(s.walls.duplicate()):
			for x: Array in _shuffle(_spans(w, size.z, y, y + size.y, 0.0)):
				if float(x[1]) - float(x[0]) < size.x:
					continue
				var t := rng.randf_range(x[0], float(x[1]) - size.x)
				if not _doorway(w, t, t + size.x) or y > 2.3:
					_against(w, t, d, size, _look(d), y)
					return


# ------------------------------------------------------------------ the dining room

func _dining_room() -> void:
	var back := (int(_store.front) + 2) % 4
	var behind := _on_side(back)
	var counter := {}
	if not behind.is_empty():
		counter = _counter(behind[0])
	if not counter.is_empty():
		_zones.append(S.strip(counter.w, counter.t0, counter.t1, 0.0, CREW_GAP))
	var others := s.walls.filter(func(w): return int(w.side) != back).map(_inside)
	var near := others.filter(func(w): return int(w.side) != int(_store.front))
	if near.is_empty():
		near = others
	_need("mf_fountain", near)
	if s.area > 45.0:
		if rng.randf() < 0.8:
			_corner("ts_look")
		_kiosks(counter)
	_need("mf_bin", others)
	_need("ts_saucebar", others)
	if s.area > 50.0:
		_add("ts_fun", 0.6)
	var rows := others.duplicate()
	rows.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	for n in rows.size():
		if n == rows.size() - 1 and n > 0 and rng.randf() < 0.45:
			_window_bar(rows[n])
		_booths(rows[n], 0.85 if n == 0 else 0.65)
	_mount("ts_grade")
	if rng.randf() < 0.85:
		_mount("ts_wall")
	_add("mf_bin", 0.9)
	for _n in 2 if s.area > 70.0 else 1:
		_leaks(0.75)
	for _n in clampi(int(s.area / 8.5), 1, 15):
		if _table(["mf_table"], "mf_chair", 0.46, "mf_trays", _anywhere()) < 0:
			break
	_add_all([["ts_heap", 0.5], ["ts_fan", 0.5], ["mf_wetfloor", 0.7], ["ts_fun", 0.35], ["mf_bin", 0.4 if s.area > 90.0 else 0.0], ["mf_papers", 0.3]])
	_hang("mf_name", 1 if rng.randf() < 0.5 else 0, false)
	_hang("mf_mural", 1 if rng.randf() < 0.7 else 0, false)
	_hang("mf_face", 1 if rng.randf() < 0.7 else 0, false)
	_hang("ts_note", rng.randi_range(1, 3))
	_hang("mf_poster", rng.randi_range(2, 5))
	_hang("extinguisher", 1 if rng.randf() < 0.4 else 0, false)


# ------------------------------------------------------------------ behind the scenes

func _burger_kitchen() -> void:
	super()
	_add("ts_microwaves", 0.9)
	_add("ts_kettle", 0.75)
	_add("ts_pails", 0.9)
	_leaks(0.4)
	_hang("ts_zapper", 1, false)
	_hang("ts_incident", 1 if rng.randf() < 0.6 else 0, false)
	_hang("ts_note", 1)


func _walk_in() -> void:
	super()
	_add("ts_pails", 0.8)


func _stock_room() -> void:
	_add("ts_drum", 0.8, "corner")
	super()
	_add_all([["ts_drum", 0.5], ["ts_heap", 0.5], ["ts_pails", 0.4]])


func _crew_room() -> void:
	_add("ts_lockers", 1.0)
	_add("ts_cot", 0.9)
	_table(["breaktable"], "ts_chair", 0.40, "tableset", _anywhere())
	_add_all([["ts_microwaves", 0.7], ["minifridge", 0.7], ["ts_lockers", 0.4], ["bigbin", 0.7], ["ts_heap", 0.4], ["ts_fan", 0.5], ["janitorsmall", 0.4]])
	_hang("timeclock", 1, false)
	_hang("ts_incident", 1, false)
	_hang("ts_note", 1)
	_hang("mf_poster", 1)


func _restroom() -> void:
	super()
	_hang("ts_note", 1, false)
	_leaks(0.3)
