class_name ClownFurnish
extends McFatFurnish
## Decides what stands where in a Clown Bitch: as in a McFatface, but with FurnitureClown's counters,
## booths and bins, a salad bar, a circus ring in the corner, and a dressing room for the crew.

## McFatface's groups and what stands there instead: [group, how often].
const OURS := {"mf_counter": ["cb_counter", 1.0], "mf_pickup": ["cb_pickup", 1.0], "mf_booth": ["cb_booth", 1.0], "mf_table": ["cb_table", 1.0], "mf_chair": ["cb_chair", 1.0],
	"mf_bin": ["cb_bin", 1.0], "mf_backbar": ["cb_backbar", 0.55], "mf_hot": ["cb_hot", 0.5], "mf_grill": ["cb_grill", 0.8], "mf_prep": ["cb_prep", 0.55],
	"mf_mascot": ["cb_look", 1.0], "mf_toys": ["cb_fun", 1.0], "mf_games": ["cb_fun", 1.0], "mf_coolshelf": ["cb_coolshelf", 0.5], "mf_shelf": ["cb_shelf", 0.4]}


func _taste(e: Dictionary) -> Dictionary:
	var h := super(e)
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(_store.seed), "circus"])
	for group: String in ["cb_booth", "cb_chair", "cb_table"]:
		h.same[group] = Cat.choose(r, group).id
	return h


func _fixed(group: String) -> bool:
	return super(group) or group in ["cb_counter", "cb_pickup", "cb_booth", "cb_stage", "cb_saladbar"]


func _choose(group: String, most_w := INF) -> Dictionary:
	if OURS.has(group) and rng.randf() < float(OURS[group][1]):
		var d := super(OURS[group][0], most_w)
		if not d.is_empty():
			return d
	return super(group, most_w)


# ------------------------------------------------------------------ the dining room

func _dining_room() -> void:
	var back := (int(_store.front) + 2) % 4
	var behind := _on_side(back)
	var counter := {}
	if not behind.is_empty():
		counter = _counter(behind[0])
	if not counter.is_empty():      # no balloons in the crew's way
		_zones.append(S.strip(counter.w, counter.t0, counter.t1, 0.0, CREW_GAP))
	var others := s.walls.filter(func(w): return int(w.side) != back).map(_inside)
	var near := others.filter(func(w): return int(w.side) != int(_store.front))
	if near.is_empty():
		near = others
	_need("mf_fountain", near)
	if s.area > 45.0:
		_kiosks(counter)
	_need("mf_bin", others)
	if s.area > 85.0:
		_corner("cb_stage")
	if s.area > 60.0:
		_salad_bar()
	if rng.randf() < 0.8:
		_need("mf_condiments", others)
	if s.area > 50.0:
		_add("cb_look", 0.8, "corner")
		_add("cb_fun", 0.8)
	var rows := others.duplicate()
	rows.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	for n in rows.size():
		if n == rows.size() - 1 and n > 0 and rng.randf() < 0.55:
			_window_bar(rows[n])
		_booths(rows[n], 0.9 if n == 0 else 0.7)
	_add("mf_bin", 0.9)
	for _n in clampi(int(s.area / 8.0), 1, 16):
		if _table(["mf_table"], "mf_chair", 0.46, "mf_trays", _anywhere()) < 0:
			break
	_add_all([["cb_fun", 0.9], ["mf_kids", 0.8], ["cb_fun", 0.5], ["mf_papers", 0.6], ["mf_bin", 0.4 if s.area > 90.0 else 0.0], ["mf_wetfloor", 0.35]])
	if s.area > 80.0 and rng.randf() < 0.5:
		_need("cb_rope", others)
	_hang("cb_mask", 1 if rng.randf() < 0.6 else 0, false)
	_hang("mf_name", 1 if rng.randf() < 0.5 else 0, false)
	_hang("mf_mural", 1 if rng.randf() < 0.7 else 0, false)
	_hang("cb_mirror", rng.randi_range(0, 2), false)
	_hang("mf_face", 1, false)
	_hang("mf_poster", rng.randi_range(2, 5))
	_hang("wallclock", 1 if rng.randf() < 0.5 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.7 else 0, false)


## In the open, with room to walk round.
func _salad_bar() -> void:
	var d := _choose("cb_saladbar")
	var size := Cat.size(rng, d)
	var c := s.box.get_center()
	var spots := _anywhere()
	spots.sort_custom(func(a, b): return a.distance_squared_to(c) < b.distance_squared_to(c))
	for p: Vector2 in spots.slice(0, 14):
		for side: int in _shuffle([0, 1]):
			var sz := Vector2(size.x, size.z) if side == 0 else Vector2(size.z, size.x)
			var r := Rect2(p - sz * 0.5, sz)
			if _clear(r.grow(1.0)) and _way_past(r, true):
				_put(d, size, _look(d), r, side)
				_zones.append(r.grow(0.85))
				return


# ------------------------------------------------------------------ behind the scenes

func _burger_kitchen() -> void:
	super()
	_add("cb_kettle", 0.8)
	_add("cb_spuds", 0.8)


func _walk_in() -> void:
	super()
	_add("cb_spuds", 0.4)


func _stock_room() -> void:
	super()
	_add("cb_noses", 0.7, "corner")
	_add("cb_props", 0.5)


## Where they put their faces on.
func _crew_room() -> void:
	_add("cb_vanity", 1.0)
	_add("cb_lockers", 1.0)
	_add("cb_costumes", 1.0)
	_add("cb_wigs", 0.9)
	_table(["breaktable"], "stackchair", 0.38, "tableset", _anywhere())
	_add_all([["cb_shoes", 1.0], ["cb_vanity", 0.7], ["cb_props", 1.0], ["cb_props", 0.6], ["cb_costumes", 0.4], ["cb_noses", 0.4], ["minifridge", 0.5], ["bigbin", 0.6]])
	_chair_row("stackchair", 1)
	_hang("timeclock", 1, false)
	_hang("cb_mirror", 1 if rng.randf() < 0.6 else 0, false)
	_hang("breakwall", 1 if rng.randf() < 0.6 else 0, false)
	_hang("mf_poster", 2)
