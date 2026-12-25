class_name QueenFurnish
extends McFatFurnish
## Decides what stands where in a Burger Queen: as in a McFatface, but with FurnitureQueen's counters,
## booths and bins, a red carpet to the tills, chandeliers, portraits of her on every wall, a stage or a
## piano, and a dressing room for the crew.

## McFatface's groups and what stands there instead: [group, how often].
const OURS := {"mf_counter": ["bq_counter", 1.0], "mf_pickup": ["bq_pickup", 1.0], "mf_booth": ["bq_booth", 1.0], "mf_table": ["bq_table", 1.0], "mf_chair": ["bq_chair", 1.0],
	"mf_bin": ["bq_bin", 1.0], "mf_backbar": ["bq_backbar", 0.8], "mf_hot": ["bq_hot", 0.75], "mf_grill": ["bq_grill", 1.0], "mf_prep": ["bq_prep", 0.85], "mf_fryer": ["bq_fryer", 0.6],
	"mf_mascot": ["bq_look", 1.0], "mf_toys": ["bq_fun", 1.0], "mf_games": ["bq_fun", 1.0], "mf_coolshelf": ["bq_cold", 0.65], "mf_shelf": ["bq_shelf", 0.7],
	"mf_pallet": ["bq_pallet", 1.0], "mf_boxes": ["bq_boxes", 0.6], "mf_condiments": ["bq_perfume", 1.0], "mf_papers": ["bq_papers", 1.0], "mf_stall": ["bq_stall", 1.0],
	"mf_washstand": ["bq_washstand", 1.0], "mf_mirror": ["bq_mirror", 1.0]}


func _taste(e: Dictionary) -> Dictionary:
	var h := super(e)
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(_store.seed), "crown"])
	for group: String in ["bq_booth", "bq_table", "bq_chair", "bq_stall", "bq_washstand"]:
		h.same[group] = Cat.choose(r, group).id
	return h


func _fixed(group: String) -> bool:
	return super(group) or group in ["bq_counter", "bq_pickup", "bq_booth", "bq_stall"]


func _choose(group: String, most_w := INF) -> Dictionary:
	if OURS.has(group) and rng.randf() < float(OURS[group][1]):
		var d := super(OURS[group][0], most_w)
		if not d.is_empty():
			return d
	return super(group, most_w)


## On a wall wherever there is room for it, over the windows or lower: _hang gives up sooner.
func _mount(group: String, count := 1) -> void:
	for _n in count:
		_mount_one(group)


func _mount_one(group: String) -> void:
	var d := _choose(group)
	# No picture twice, as long as there are others.
	for _try in 4:
		if pieces.any(func(p): return p.d.id == d.id):
			d = _choose(group)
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


## From the ceiling, as far apart as they can be.
func _chandeliers(count: int) -> void:
	var up := []
	for _n in count:
		var d := _choose("bq_chandelier")
		var size := Cat.size(rng, d)
		var y := s.height - size.y
		if y < 2.12:
			return
		var best := Rect2()
		var most := 1.7
		for c: Vector2 in _anywhere():
			var r := Rect2(c - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
			var far := minf(4.0, 3.0 * minf(minf(c.x - s.box.position.x, s.box.end.x - c.x), minf(c.y - s.box.position.y, s.box.end.y - c.y)))
			for o: Vector2 in up:
				far = minf(far, o.distance_to(c))
			if far > most and s.holds(r.grow(0.2)):
				most = far
				best = r
		if best.size == Vector2.ZERO:
			return
		up.append(best.get_center())
		_put(d, size, _look(d), best, 0, y)


## Up to the tills. Nothing stands on it.
func _red_carpet(counter: Dictionary) -> void:
	if counter.is_empty():
		return
	var d := _choose("bq_carpet")
	var size := Cat.size(rng, d)
	var t := lerpf(counter.t0, counter.t1, 0.5) - size.x * 0.5
	for long: float in [size.z, size.z * 0.75, size.z * 0.5]:
		var r := S.strip(counter.w, t, t + size.x, CREW_GAP + 0.66, CREW_GAP + 0.66 + long)
		if s.holds(r) and not _solids.any(func(b): return b.intersects(r)):
			_put(d, Vector3(size.x, size.y, long), _look(d), r, int(counter.w.side))
			_zones.append(r)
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
	_red_carpet(counter)
	_need("mf_fountain", near)
	if s.area > 45.0:
		if s.area > 75.0 and rng.randf() < 0.75:
			_corner("bq_show")
		if rng.randf() < 0.85:
			_corner("bq_look")
		_kiosks(counter)
	_need("mf_bin", others)
	_need("bq_perfume", others)
	if s.area > 50.0:
		_add("bq_fun", 0.75)
	var rows := others.duplicate()
	rows.sort_custom(func(a, b): return float(a.t1) - float(a.t0) > float(b.t1) - float(b.t0))
	for n in rows.size():
		if n == rows.size() - 1 and n > 0 and rng.randf() < 0.45:
			_window_bar(rows[n])
		_booths(rows[n], 0.9 if n == 0 else 0.7)
	_mount("bq_wall")
	_mount("bq_portrait", 3)
	_add("mf_bin", 0.9)
	for _n in clampi(int(s.area / 8.5), 1, 15):
		if _table(["mf_table"], "mf_chair", 0.46, "mf_trays", _anywhere()) < 0:
			break
	_add_all([["bq_candle", 0.8], ["bq_fun", 0.5], ["bq_papers", 0.6], ["bq_rope", 0.6], ["mf_bin", 0.4 if s.area > 90.0 else 0.0], ["bq_candle", 0.4]])
	_chandeliers(clampi(int(s.area / 22.0), 1, 5))
	_mount("bq_banner", rng.randi_range(0, 2))
	_mount("bq_mirror", rng.randi_range(0, 1))
	_mount("bq_rule", rng.randi_range(1, 2))
	_hang("mf_name", 1 if rng.randf() < 0.5 else 0, false)
	_hang("mf_mural", 1 if rng.randf() < 0.6 else 0, false)
	_hang("mf_face", 1 if rng.randf() < 0.6 else 0, false)
	_hang("mf_poster", rng.randi_range(1, 3))
	_hang("extinguisher", 1 if rng.randf() < 0.7 else 0, false)


# ------------------------------------------------------------------ behind the scenes

func _burger_kitchen() -> void:
	super()
	_mount("bq_month")
	_mount("bq_portrait", 1 if rng.randf() < 0.6 else 0)


func _stock_room() -> void:
	_add("bq_boxes", 1.0, "corner")
	super()
	_add_all([["bq_trunk", 0.7], ["bq_boxes", 0.6]])


## Nobody goes on before their hair is done.
func _crew_room() -> void:
	_add("bq_vanity", 1.0)
	_add("bq_lockers", 1.0)
	_add("bq_gowns", 1.0)
	_add("bq_wigs", 0.9)
	_table(["breaktable"], "bq_chair", 0.40, "tableset", _anywhere())
	_add_all([["bq_shoes", 1.0], ["bq_vanity", 0.7], ["bq_trunk", 0.6], ["bq_lockers", 0.4], ["bq_boxes", 0.6], ["minifridge", 0.5], ["bigbin", 0.6]])
	_hang("timeclock", 1, false)
	_mount("bq_month")
	_mount("bq_mirror", 1 if rng.randf() < 0.6 else 0)
	_mount("bq_rule", 1)
	_hang("mf_poster", 1)


func _restroom() -> void:
	super()
	_mount("bq_portrait", 1 if rng.randf() < 0.5 else 0)


## Next to the crown jewels.
func _manager() -> void:
	_add("bq_safe", 1.0, "corner")
	super()
	_mount("bq_portrait")
