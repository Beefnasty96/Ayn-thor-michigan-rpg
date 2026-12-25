class_name CellarFurnish
extends HomeFurnish
## What stands in the bare rooms and family rooms of basements (Cellar). Bedrooms, bathrooms and offices
## down there are furnished like those upstairs.

const ROOMS := ["cl_main", "cl_rec", "cl_utility", "cl_storage", "cl_workshop", "cl_fruit", "cl_stock"]


func _fill(e: Dictionary) -> void:
	var laundry: bool = e.get("laundry", false)
	if e.get("utility", false):
		_machines(laundry, String(e.get("under", "house")))
	elif laundry:
		_laundry()
	match s.role:
		"cl_main": _big_room()
		"cl_rec": _family_room()
		"cl_utility": _add_all([["shelving", 0.7], ["laundry", 0.7 if laundry else 0.1], ["smalltrash", 0.4], ["box", 0.5], ["cl_box", 0.4], ["garagefloor", 0.4], ["cl_damp", 0.3]])
		"cl_storage": _storage()
		"cl_workshop": _workshop()
		"cl_fruit": _preserves()
		"cl_stock": _stock(String(e.get("under", "")))


## The furnace and what else keeps a house running, and the laundry next to it.
func _machines(laundry: bool, under: String) -> void:
	if under != "house" and s.area > 14.0 and rng.randf() < 0.75:
		_add("cl_boiler", 1.0, "middle")
	else:
		_add("cl_furnace")
	_add("boiler")
	if under != "house" and s.area > 25.0:
		_add("boiler", 0.6)
	if laundry:
		_laundry()
		_add("cl_sink", 0.85)
	else:
		_add("cl_sink", 0.3)
	_add("cl_softener", 0.55 if under == "house" else 0.15)
	_add("cl_sump", 0.45, "corner")
	_hang("cl_breakers", 1 if under == "house" else 2, false)


## One big unfinished room: a bit of everything.
func _big_room() -> void:
	var life := rng.randf()
	if life < 0.34 and s.area > 24.0:
		# Somebody watches the game down here.
		_add("sofa", 0.9, "middle", [], {}, 0.4)
		var tv := _add("tv", 0.85, "middle")
		if tv >= 0:
			_screen_on(tv)
		_add("armchair", 0.5, "corner")
		_add("minifridge", 0.4)
		_rug("rug", s.box.get_center(), s.box.size.x > s.box.size.y)
	elif life < 0.55 and s.area > 20.0:
		_add_all([["cl_gym", 1.0], ["cl_gym", 0.6]])
	elif life < 0.68 and s.area > 34.0:
		_in_the_middle("cl_big_game")
	_add_all([["shelving", 1.0], ["workbench", 0.45], ["garagefridge", 0.5], ["bigfreezer", 0.35], ["cl_canning", 0.35], ["shelving", 0.8], ["cl_box", 1.0], ["box", 0.9], ["tote", 0.8], ["cl_damp", 0.6], ["cl_box", 0.8]])
	_clutter(["cl_box", "cl_box", "box", "tote", "attic", "garagefloor", "shelving", "dresser", "bookcase", "cooler", "closetfloor", "toolchest"], int(s.area / 8.0))
	_hang("garagehang", rng.randi_range(0, 2), false)
	_bench_tools()


## A finished basement.
func _family_room() -> void:
	if s.area > 27.0 and rng.randf() < 0.62:
		_in_the_middle("cl_big_game")
	if s.area > 12.0:
		_tv_corner(true)
	_add_all([["bar", 0.75], ["cl_game", 0.4], ["minifridge", 0.5], ["media", 0.6], ["bookcase", 0.6], ["armchair", 0.5], ["cl_wine", 0.25], ["cl_gym", 0.22], ["cl_damp", 0.45], ["cl_box", 0.35], ["guns", 0.08]])
	if home.kids:
		_add_all([["kidfloor", 0.8], ["kidshelf", 0.5], ["kidfloor", 0.5]])
	_clutter(["bookcase", "armchair", "media", "slim", "cl_box", "curio", "endtable"], int(s.area / 22.0))
	_add("floorlamp", 0.5, "corner")
	_add("smalltrash", 0.4)
	_hang("cl_wall", 1 if rng.randf() < 0.55 else 0, false)
	_hang("picture", rng.randi_range(1, 4))
	_hang("wallclock", 1 if rng.randf() < 0.3 else 0)


func _storage() -> void:
	_add_all([["shelving", 1.0], ["cl_box", 1.0], ["shelving", 0.8], ["box", 0.9], ["tote", 0.9], ["cl_box", 0.9], ["attic", 0.8], ["box", 0.7], ["attic", 0.5], ["closetfloor", 0.6], ["safe", 0.15], ["dresser", 0.2], ["bigfreezer", 0.25]])
	_clutter(["cl_box", "box", "tote", "attic", "shelving", "bookcase"], int(s.area / 9.0))


func _workshop() -> void:
	_add("workbench", 1.0, "middle")
	_add_all([["toolchest", 0.9], ["shelving", 0.9], ["garagecab", 0.6], ["workbench", 0.35], ["garagefloor", 0.9], ["bigtrash", 0.5], ["garagefloor", 0.8], ["shelving", 0.4], ["box", 0.5], ["garagetrash", 0.4]])
	_hang("garagehang", rng.randi_range(1, 4), false)
	_bench_tools()


## Preserves and roots, cool and dark.
func _preserves() -> void:
	for chance: float in [1.0, 0.9, 0.7, 0.5]:
		_add("cl_canning", chance)
	_add_all([["cl_roots", 1.0], ["cl_roots", 0.9], ["cl_wine", 0.35], ["cl_roots", 0.6], ["bigfreezer", 0.15]])


## Below a shop, a church, a bar.
func _stock(under: String) -> void:
	if s.area > 70.0:
		_rows(clampi(int(s.area / 14.0), 4, 22))
	var own: Array = {"bar": ["cl_keg", "cl_keg", "cl_wine", "bigfreezer"], "restaurant": ["bigfreezer", "cl_roots", "cl_wine", "cl_canning"], "cafe": ["bigfreezer", "cl_roots", "cl_canning"],
		"bank": ["filing", "filing", "safe"], "office": ["filing", "filing", "officefloor"], "police": ["filing", "garagecab", "filing"], "church": ["bookcase", "cl_box", "wardrobe"],
		"library": ["bookcase", "bookcase", "cl_box"], "school": ["filing", "bookcase", "garagecab"]}.get(under, ["garagecab", "box"])
	for g: String in own:
		_add(g, 0.85)
	_add_all([["shelving", 1.0], ["shelving", 0.9], ["box", 0.9], ["shelving", 0.7], ["box", 0.8], ["tote", 0.6], ["garagecab", 0.5], ["cl_box", 0.6], ["cl_damp", 0.4], ["bigtrash", 0.4]])
	_clutter(own + ["box", "box", "shelving", "tote", "cl_box", "garagecab"], mini(int(s.area / 10.0), 20))


# ------------------------------------------------------------------ helpers

## More of it in bigger rooms.
func _clutter(groups: Array, count: int) -> void:
	for _n in mini(count, 20):
		_add(St.pick(rng, groups), 0.35 + 0.5 * float(home.full))


func _bench_tools() -> void:
	for n in pieces.size():
		if "workbench" in pieces[n].d.g and not pieces[n].d.has("up"):
			_on_top(n, "benchtop", 0.35, 0.6)


## A table to play at, with room to walk round it.
func _in_the_middle(group: String) -> bool:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var c := s.box.get_center()
	for long_x: bool in ([true, false] if s.box.size.x > s.box.size.y else [false, true]):
		var sz := Vector2(size.x, size.z) if long_x else Vector2(size.z, size.x)
		var spots := []
		var free := (s.box.size - sz) * 0.5 - Vector2(0.7, 0.7)
		if free.x < 0.0 or free.y < 0.0:
			continue
		var x := -free.x
		while x <= free.x + 0.01:
			var y := -free.y
			while y <= free.y + 0.01:
				spots.append([x * x + y * y + rng.randf() * 6.0, Vector2(x, y)])
				y += 0.5
			x += 0.5
		spots.sort_custom(func(a, b): return a[0] < b[0])
		for e: Array in spots:
			var r := Rect2(c + (e[1] as Vector2) - sz * 0.5, sz)
			if _clear(r.grow(0.65)) and _way_past(r.grow(0.1)):
				_put(d, size, _look(d), r, (0 if rng.randf() < 0.5 else 2) if long_x else (3 if rng.randf() < 0.5 else 1))
				_zones.append(r.grow(0.6))
				return true
	return false


## Rows of shelves back to back through the middle of a big room.
func _rows(most: int) -> void:
	var a := 0 if s.box.size.x > s.box.size.y else 1
	var d := _choose("shelving")
	var size := Cat.size(rng, d)
	var look := _look(d)
	var n := 0
	var across := s.box.position[1 - a] + 2.3
	while across + size.z * 2.0 < s.box.end[1 - a] - 2.2 and n < most:
		var along := s.box.position[a] + 1.6
		var run := 0
		while along + size.x < s.box.end[a] - 1.5 and n < most:
			for back in 2:
				var r := Rect2()
				r.position[a] = along
				r.position[1 - a] = across + size.z * back
				r.size[a] = size.x
				r.size[1 - a] = size.z
				if _room_for(r, true):
					var side: int = ([2, 0] if a == 0 else [1, 3])[back]
					_put(d, size, look, r, side)
					_zones.append(r.merge(Rect2(r.position + S.inward(side) * ACCESS, r.size)))
					n += 1
			run += 1
			along += size.x + (0.02 if run % 3 != 0 else 1.5)
		across += size.z * 2.0 + 1.7
