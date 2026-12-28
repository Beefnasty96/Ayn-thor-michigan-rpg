class_name BunkerFurnish
extends CellarFurnish
## What stands in the rooms of hidden bunkers (Bunkers).


func _fill(e: Dictionary) -> void:
	var army: bool = e.get("bunker", "") == "army"
	match s.role:
		"bk_main": _living_hole(army, String(e.get("bunker", "")))
		"bk_bunks": _bunks(army)
		"bk_stores": _stores(army)
		"bk_armory":
			for chance: float in [1.0, 0.9, 0.5 if not army else 0.9]:
				_add("bk_guns", chance, "middle")
			_add_all([["bk_ammo", 1.0], ["workbench", 0.6], ["bk_ammo", 0.9], ["safe", 0.5], ["bk_tall", 0.6], ["bk_ammo", 0.8], ["bk_ammo", 0.6]])
			_bench_tools()
		"bk_power": _power()


func _living_hole(army: bool, kind: String) -> void:
	_add("bk_radio", 1.0 if army else 0.55, "middle")
	if army:
		_add("bk_radio", 0.7)
		_add_all([["filing", 0.9], ["filing", 0.8], ["safe", 0.35]])
	else:
		_add("sofa", 0.75 if s.area > 22.0 else 0.0, "middle", [], {}, 0.4)
	if kind == "shelter":
		# One room for everything.
		_add("bk_bunk")
		_add("bk_bunk", 0.85)
		_add("bk_locker", 0.9)
		_add("bk_filter", 0.9)
	_table()
	_hang("bk_wall", 1 if rng.randf() < 0.8 else 0, false)
	if not army:
		_add_all([["cl_game" if s.area > 26.0 else "bookcase", 0.35], ["bookcase", 0.7], ["minifridge", 0.5], ["bk_tall", 0.6], ["cl_canning", 0.4], ["armchair", 0.4]])
	else:
		_add_all([["bk_tall", 0.9], ["bk_tall", 0.8], ["bk_table", 0.7], ["bookcase", 0.5], ["garagecab", 0.6]])
	_clutter(["bk_locker", "box", "tote", "cl_box", "bk_ammo"], int(s.area / 12.0))
	_hang("wallclock", 1 if rng.randf() < 0.6 else 0)
	_hang("cl_breakers", 1, false)


## A table with benches along it, out in the room.
func _table() -> void:
	if not _in_the_middle("bk_table"):
		_add("bk_table", 0.8)
		return
	var table: Dictionary = pieces[-1]
	var r: Rect2 = table.at
	var a := 0 if r.size.x > r.size.y else 1
	var d := _choose("bk_bench")
	var size := Cat.size(rng, d, r.size[a])
	var look := _look(d)
	_zones.pop_back()
	for far: bool in [false, true]:
		var b := Rect2()
		b.size[a] = size.x
		b.size[1 - a] = size.z
		b.position[a] = r.get_center()[a] - size.x * 0.5
		b.position[1 - a] = r.end[1 - a] + 0.06 if far else r.position[1 - a] - size.z - 0.06
		if _clear(b) and _way_past(b):
			_put(d, size, look, b, 0 if a == 0 else 3)


func _bunks(army: bool) -> void:
	for n in 4 if army else 2:
		_add("bk_bunk", 1.0 if n < 2 else 0.85)
	for n in 4 if army else 2:
		_add("bk_locker", 0.9)
	_add_all([["bk_tall", 0.7], ["bookcase", 0.3], ["dresser", 0.3 if not army else 0.0], ["box", 0.4]])


func _stores(army: bool) -> void:
	for chance: float in [1.0, 1.0, 0.8, 0.7 if army else 0.4]:
		_add("bk_rations", chance)
	_add_all([["bk_water", 1.0], ["cl_canning", 0.8 if not army else 0.2], ["bk_water", 0.8], ["bigfreezer", 0.3], ["shelving", 0.6], ["bk_water", 0.5], ["tote", 0.8], ["box", 0.8]])
	_add("bk_buckets", 0.9 if not army else 0.3)
	if s.area < 12.0:
		return
	_clutter(["bk_rations", "tote", "box", "bk_water", "shelving"], int(s.area / 9.0))


func _power() -> void:
	_add("bk_generator", 1.0, "middle")
	_add("bk_filter")
	_add_all([["bk_fuel", 1.0], ["bk_batteries", 0.9], ["bk_filter", 0.5], ["bk_fuel", 0.7], ["toolchest", 0.9], ["boiler", 0.7], ["workbench", 0.5], ["garagecab", 0.6]])
	_hang("cl_breakers", 2, false)
	_bench_tools()


## What the room is for stays.
func _stays(d: Dictionary) -> bool:
	return super(d) or String(d.id) in ["bk_bunk", "bk_generator"]
