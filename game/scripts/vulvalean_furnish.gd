class_name VulvaleanFurnish
extends McFatFurnish
## Decides what stands where in a Vulvalean or a Family Steal Mechanic, from the designs of
## FurnitureVulvalean: a hoist, a car or a machine for cars in every bay, toolboxes and benches along the
## walls, a counter and chairs in the lobby, the paint booth, shelves and tires in the store room.

const LANE := 1.18            ## kept clear behind the bay doors
const HEADROOM := 1.62        ## you can walk under a car raised at least this high

var _shop: Dictionary         ## see Vulvalean.brief()
var _steal := false           ## a Family Steal Mechanic
var _cars := 999              ## how many more cars may be on hoists


func _taste(e: Dictionary) -> Dictionary:
	_shop = e.vv
	_steal = int(_shop.brand) == 1
	_store = {"style": int(_shop.seed) % 4, "seed": _shop.seed, "front": _shop.front, "lane": Vector2.ZERO, "restrooms": [], "share": true}
	return company(e.home, "auto_service")


func _fixed(group: String) -> bool:
	return super(group) or group in ["vv_lift", "vv_align", "vv_frame", "vv_car", "vv_oldcar", "vv_wreck", "vv_masked", "vv_counter", "vv_counter2"]


func _look(d: Dictionary, own := false) -> Dictionary:
	if not String(d.id).begins_with("v_"):
		return super(d, own)
	var l := Cat.look(rng, d, home.style)
	l["shop"] = int(_shop.brand)
	return l


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"vv_bay": _bay_room()
		"vv_paint": _paint_booth()
		"vv_lobby": _lobby()
		"vv_store": _store_room()
		"vv_restroom":
			_restroom()
			_hang("vv_poster", 1)
		_: _office()


# ------------------------------------------------------------------ cars and hoists

## Part of a piece's place, in the frame. x: from its left, z: from its back.
static func _part(r: Rect2, side: int, x0: float, x1: float, z0: float, z1: float) -> Rect2:
	var into := S.inward(side)
	var right := Vector2(into.y, -into.x)
	var corner := Vector2(r.position.x if right.x + into.x > 0.0 else r.end.x, r.position.y if right.y + into.y > 0.0 else r.end.y)
	return Rect2(corner + right * x0 + into * z0, Vector2.ZERO).expand(corner + right * x1 + into * z1)


## What a hoist or a car takes of the floor. As VulvaleanMaker builds them.
func _footprint(d: Dictionary, size: Vector3, look: Dictionary, r: Rect2, side: int) -> Array:
	var w := size.x
	var m := size.z * 0.5
	var out := []
	var under: bool = float(look.get("up", 0.0)) > HEADROOM
	var part := func(x0: float, x1: float, z0: float, z1: float): out.append(_part(r, side, x0, x1, z0, z1))
	match String(d.k):
		"vv_twopost":
			w -= 0.20
			part.call(0.0, 0.36, m - 0.26, m + 0.26)
			part.call(w - 0.36, size.x, m - 0.26, m + 0.26)
			if not under and not look.empty:
				part.call(w * 0.5 - 0.95, w * 0.5 + 0.95, m - 2.35, m + 2.35)
		"vv_fourpost":
			w -= 0.18
			for z: float in [0.35, size.z - 0.35]:
				part.call(0.0, 0.24, z - 0.14, z + 0.14)
				part.call(w - 0.24, w, z - 0.14, z + 0.14)
			part.call(w - 0.04, size.x, size.z - 0.50, size.z - 0.20)
			if not under or d.get("low", false):
				part.call(w * 0.5 - 1.05, w * 0.5 + 1.05, 0.10, size.z - 0.05)
		"vv_inground":
			for z: float in [-0.95, 0.95]:
				part.call(w * 0.5 - 0.17, w * 0.5 + 0.17, m + z - 0.17, m + z + 0.17)
			if not under and not look.empty:
				part.call(w * 0.5 - 0.95, w * 0.5 + 0.95, m - 2.35, m + 2.35)
		"vv_scissor":
			part.call(w * 0.5 - 0.97, w * 0.5 + 0.97, m - 2.35, m + 2.35)
			part.call(w - 0.36, w, m - 1.62, m - 1.23)
		_:
			out.append(r)
	return out


## Something for a car, its middle `t` along the front wall and `from` meters behind it. Returns its number, or -1.
func _drive_in(group: String, bay: Array, off: float, from: float) -> int:
	var front: int = _shop.front
	var wall := {"side": front, "at": bay[2]}
	var t: float = bay[0] + off
	var wide: float = bay[1]
	for _try in 4:
		var d := _choose(group)
		var size := Cat.size(rng, d)
		var look := _look(d)
		var hoist: bool = "vv_lift" in d.g or "vv_align" in d.g
		if size.x > wide - 0.10 or (hoist and size.y > s.height - 0.08):
			continue
		if hoist:
			look["empty"] = rng.randf() < 0.12 or _cars <= 0
			look["car"] = String(St.pick(rng, ["sedan", "sedan", "suv", "suv", "pickup", "hatch", "van"]))
			var most := s.height - float(VulvaleanMaker.CARS[look.car].roof) - 0.15
			if most < 1.75:
				look.car = "sedan"
				most = s.height - 1.43 - 0.12
			look["up"] = minf(most, rng.randf_range(1.72, 1.86))
			if float(look.up) <= HEADROOM or rng.randf() < 0.16:
				look["up"] = minf(float(look.up), rng.randf_range(0.45, 0.80))
		var r := S.strip(wall, t - size.x * 0.5, t + size.x * 0.5, from, from + size.z)
		var side := (front + 2) % 4
		var parts := _footprint(d, size, look, r, side)
		if not s.holds(r.grow(-0.12)) or pieces.any(func(p): return p.on < 0 and (p.at as Rect2).grow(0.05).intersects(r)):
			continue
		if parts.any(func(o): return not s.holds(o) or _blocked.any(func(b): return b.intersects(o))):
			continue
		if not s.reach.is_open(_solids + parts, _must + [r] if d.has("lb") else _must, _open):
			continue
		var n := _put(d, size, look, r, side)
		if hoist and not look.empty:
			_cars -= 1
		_solids.pop_back()
		pieces[n]["solids"] = parts
		pieces[n].solid = true
		_solids.append_array(parts)
		return n
	return -1


## What to do in a bay, in order of what is tried.
func _jobs(k: int, row: int) -> Array:
	var type: int = _shop.type
	var roll := rng.randf()
	if row > 0:
		if _steal and roll < 0.30:
			return ["vv_oldcar", "vv_car"]
		if roll < 0.55:
			return ["vv_lift", "vv_car"]
		return ["vv_wreck", "vv_car"] if type == Vulvalean.BODY else (["vv_car"] if roll < 0.85 else [])
	if k == 0:
		return ["vv_lift", "vv_lowlift", "vv_car"]          # no mechanic without one
	match type:
		Vulvalean.BODY:
			if k == 1:
				return ["vv_frame", "vv_wreck"]
			return ["vv_wreck"] if roll < 0.4 else (["vv_masked"] if roll < 0.65 else ["vv_lift", "vv_wreck"])
		Vulvalean.TIRES:
			if k == 1:
				return ["vv_align", "vv_lift", "vv_car"]
	if roll < (0.80 if type != Vulvalean.LUBE else 0.90):
		return ["vv_lift", "vv_lowlift", "vv_car"]
	if roll < 0.95:
		return ["vv_oldcar" if _steal and rng.randf() < 0.5 else "vv_car"]
	return []


func _bay_room() -> void:
	var front: int = _shop.front
	var a := 0 if front in [0, 2] else 1
	# Rows of cars behind the doors, with room to walk between them. Where it's tight, right behind the doors.
	var k := 0
	for bay: Array in _shop.bays:
		if k == int(_shop.booth):
			break
		var line: float = bay[2]
		var far: float = (s.box.end[1 - a] - line) if front in [0, 3] else line - s.box.position[1 - a]
		var from := LANE if far > 6.75 else maxf(0.35, far - 5.55)
		var row := 0
		while row < 2 and from + 5.3 < far - 0.05:
			var n := -1
			for group: String in _jobs(k, row):
				for off: float in ([0.0, 0.2, -0.2, 0.45, -0.45, 0.8, -0.8] if row == 0 else [0.0, 0.3, -0.3]):
					n = _drive_in(group, bay, off, from)
					if n >= 0:
						break
				if n >= 0:
					break
			from += 6.2
			row += 1
		k += 1
	if _shop.small:
		_small_front()
	_along_the_walls()


## The wall across from the doors, then the others.
func _walls_from_back() -> Array:
	var back := (int(_shop.front) + 2) % 4
	return _on_side(back) + _on_side((back + 1) % 4) + _on_side((back + 3) % 4)


func _along_the_walls() -> void:
	var type: int = _shop.type
	var bays := maxi(1, _shop.bays.size())
	var body: bool = type == Vulvalean.BODY
	# Every mechanic has their own toolbox.
	_need("vv_toolbox", _walls_from_back())
	_need("vv_bench", s.walls)
	for _n in clampi(bays + int(s.area / 90.0), 1, 9):
		_add("vv_toolbox")
	if type == Vulvalean.TIRES or rng.randf() < 0.45:
		_add("vv_changer")
		_add("vv_balancer")
	_add("vv_compressor", 0.9, "corner")
	_add("vv_oil", 1.0)
	_add("vv_cart", 1.0)
	_add("vv_tires", 1.0)
	if type == Vulvalean.LUBE:
		for group: String in ["vv_oilshelf", "vv_oilshelf", "vv_oil", "vv_oil"]:
			_add(group)
	if type == Vulvalean.TIRES:
		for group: String in ["vv_tirerack", "vv_tirerack", "vv_tirestuff", "vv_tirerack", "vv_tires", "vv_tires"]:
			_add(group)
	if body:
		for group: String in ["vv_panels", "vv_bodytool", "vv_panels", "vv_mixing", "vv_paint", "vv_bodytool"]:
			_add(group)
	if _steal:
		_add("vv_loot", 0.8)
		_add("vv_loot", 0.5)
	for _n in clampi(int(s.area / 45.0), 1, 6):
		_add_all([["vv_bench", 0.7], ["vv_machine", 0.9], ["vv_cart", 0.7], ["vv_floor", 1.0], ["vv_shelf", 0.7], ["vv_tires", 0.5], ["vv_machine", 0.6], ["vv_floor", 0.7]])
	# Loose on the floor between the bays.
	for _n in clampi(int(s.area / 60.0), 1, 7):
		_loose(["vv_cart", "vv_floor", "vv_floor", "vv_machine"][rng.randi() % 4])
	_hang("vv_name", 1, false)
	_hang("vv_wall", clampi(1 + bays, 2, 7), true)
	_hang("vv_reel", clampi(bays, 1, 5), false)
	_hang("vv_wallcab", 1 + rng.randi() % 2)
	_hang("vv_heater", 1 if s.height > 3.4 else 0, false)
	if _steal:
		_hang("vv_trophies", 2, false)
	_hang("vv_decor", 1 + bays / 2, false)
	_hang("extinguisher", 1, false)
	_hang("wallclock", 1 if rng.randf() < 0.6 else 0, false)


## Something standing free, wherever people still get round it.
func _loose(group: String) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var tries := 0
	for c: Vector2 in _anywhere():
		tries += 1
		if tries > 40:
			break
		var side := rng.randi() % 4
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		var r := Rect2(c - sz * 0.5, sz)
		if _clear(r.grow(0.45)) and _way_past(r, d.has("lb")):
			return _put(d, size, _look(d), r, side, 0.0, -1, rng.randf_range(-0.3, 0.3) if not d.has("lb") else 0.0)
	return -1


# ------------------------------------------------------------------ customers

## The counter before a wall, whoever works there behind it. Returns the wall, or {}.
func _desk(walls: Array, groups: Array) -> Dictionary:
	for gap: float in [1.0, 0.78]:
		var out := _desk_before(walls, groups, gap)
		if not out.is_empty():
			return out
	return {}


## `gap`: room to stand between it and the wall.
func _desk_before(walls: Array, groups: Array, gap: float) -> Dictionary:
	for w: Dictionary in walls:
		var sizes := []
		var total := 0.0
		for group: String in groups:
			var d := _choose(group)
			var size := Cat.size(rng, d)
			sizes.append([d, size])
			total += size.x
		while not sizes.is_empty():
			for q in 13:
				var t := lerpf(float(w.t0), float(w.t1) - total, [0.5, 0.35, 0.65, 0.2, 0.8, 0.1, 0.9, 0.0, 1.0, 0.45, 0.55, 0.27, 0.73][q])
				if t < float(w.t0) - 0.01 or float(w.t1) - total < float(w.t0):
					continue
				var deep: float = sizes[0][1].z
				var r := S.strip(w, t, t + total, gap, gap + deep)
				var behind := S.strip(w, t, t + total, 0.02, gap)
				var before := S.strip(w, t, t + total, gap + deep, gap + deep + 0.7)
				if not _clear(r) or not s.holds(behind) or not s.holds(before) or _solids.any(func(b): return b.intersects(behind)) or not _way_past(r, true):
					continue
				for e: Array in sizes:
					var size: Vector3 = e[1]
					size.z = deep
					_put(e[0], size, _look(e[0]), S.strip(w, t, t + size.x, gap, gap + deep), int(w.side))
					t += size.x
				_zones.append(behind)
				_zones.append(before)
				var out := w.duplicate()
				out.t0 = t - total
				out.t1 = t
				return out
			total -= float(sizes.pop_back()[1].x)
	return {}


## The counter with its back to a wall, for want of room behind it.
func _counter_at_wall(walls: Array) -> bool:
	var n := pieces.size()
	_need("vv_counter", walls)
	return pieces.size() > n


func _behind_the_desk(w: Dictionary) -> void:
	if w.is_empty():
		return
	_hang_at(w, "vv_name")
	for group: String in ["vv_keys", "vv_prices", "vv_emblem"]:
		for wall: Dictionary in s.walls:
			if int(wall.side) == int(w.side) and _hang_at(wall, group) >= 0:
				break


func _lobby() -> void:
	var back := (int(_shop.front) + 2) % 4
	var walls := _on_side(back) + _on_side((back + 1) % 4) + _on_side((back + 3) % 4)
	var desk := _desk(walls, ["vv_counter", "vv_counter2"] if s.area > 15.0 else ["vv_counter"])
	if desk.is_empty() and not _counter_at_wall(walls):       # with its back to the wall, then
		_need("smalldesk", walls)
	_behind_the_desk(desk)
	# Somewhere to wait. And wait.
	var seats := _chair_row("waitchair", 3 if s.area < 16.0 else 5)
	if seats < 3 or s.area > 28.0:
		_chair_row("waitchair", 3)
	_need("vv_coffee", s.walls)
	if int(_shop.type) == Vulvalean.TIRES or rng.randf() < 0.5:
		_need("vv_tireshow", s.walls)
	if s.area > 14.0:
		_add("vv_tiretable", 0.7, "any")
	_add_all([["vv_lobby", 0.9], ["vending", 0.8 if s.area > 18.0 else 0.0], ["vv_oilshelf", 0.6], ["litrack", 0.6], ["vv_tires", 0.35], ["ocooler", 0.5], ["otrash", 0.9], ["vv_tireshow", 0.4 if s.area > 24.0 else 0.0]])
	_add("oplant", 0.5, "corner")
	if desk.is_empty():
		_hang("vv_prices", 1, false)
		_hang("vv_keys", 1, false)
	_say(0)
	_hang("wallscreen", 1 if rng.randf() < 0.5 else 0, false)
	_hang("vv_emblem", 1 if rng.randf() < 0.5 else 0, false)
	_hang("vv_decor", rng.randi_range(1, 3))
	_hang("wallclock", 1 if rng.randf() < 0.7 else 0, false)
	_hang("extinguisher", 1 if rng.randf() < 0.5 else 0, false)


## One of the small signs, wherever there is room for it: 0 no customers in the bay, 1 office, 2 restroom, 3 please wait.
func _say(row: int) -> void:
	var n := pieces.size()
	_hang("vv_sign", 1, false)
	if pieces.size() > n:
		pieces[n].l["row"] = row


## A shop without a lobby: customers come in through the bay.
func _small_front() -> void:
	var walls := _walls_from_back()
	var desk := {}
	if s.area > 45.0:
		# Out of the way of the cars: along a side wall near the door.
		desk = _desk(_on_side((int(_shop.front) + 1) % 4) + _on_side((int(_shop.front) + 3) % 4), ["vv_counter"])
	if desk.is_empty() and not _counter_at_wall(walls):
		_need("smalldesk", walls)
	_hang("vv_prices", 1, false)
	_hang("vv_keys", 1, false)
	_say(3)


func _office() -> void:
	_manager()
	_hang("vv_keys", 1 if rng.randf() < 0.6 else 0, false)
	_hang("vv_decor", 1 + rng.randi() % 2)
	if _steal:
		_add("vv_loot", 0.6)


# ------------------------------------------------------------------ behind the bays

func _paint_booth() -> void:
	var bay: Array = _shop.bays[_shop.booth]
	var back := _on_side((int(_shop.front) + 2) % 4)
	for group: String in ["vv_masked", "vv_wreck"]:
		if _drive_in(group, bay, 0.0, LANE + 0.15) >= 0:
			break
	for w: Dictionary in s.walls:
		var filters := w in back
		if int(w.side) == int(_shop.front):
			continue
		for _n in clampi(int((float(w.t1) - float(w.t0)) / (1.9 if filters else 1.7)), 1, 6):
			var d := _choose("vv_boothfilter" if filters else "vv_boothlight")
			var size := Cat.size(rng, d)
			var y: float = d.hang
			for x: Array in _spans(w, size.z, y, y + size.y, 0.0):
				if float(x[1]) - float(x[0]) >= size.x + 0.05 and not _doorway(w, float(x[0]) + 0.05, float(x[0]) + 0.05 + size.x):
					_against(w, float(x[0]) + 0.05, d, size, _look(d), y)
					break
	_add("vv_bodytool", 0.9)
	_add("vv_cart", 0.8)
	_add("vv_mixing", 0.8)
	_add("vv_paint", 0.6)


func _store_room() -> void:
	var tires: bool = int(_shop.type) == Vulvalean.TIRES
	if s.area > 45.0:
		_racks("vv_tirerack" if tires or rng.randf() < 0.3 else "vv_shelf", 26)
	if s.area > 90.0:
		for _n in clampi(int(s.area / 60.0), 1, 4):
			_parked_away("vv_oldcar" if _steal else "vv_car")
	for _n in clampi(int(s.area / 6.0), 1, 9):
		_add("vv_tirerack" if rng.randf() < (0.7 if tires else 0.2) else "vv_shelf")
	if int(_shop.type) == Vulvalean.BODY:
		for group: String in ["vv_panels", "vv_paint", "vv_mixing", "vv_panels"]:
			_add(group)
	if _steal:
		for _n in clampi(int(s.area / 14.0), 1, 4):
			_add("vv_loot")
	for _n in clampi(int(s.area / 30.0), 1, 3):
		_add_all([["vv_store", 0.9], ["vv_tires", 0.9], ["vv_engine", 0.7], ["vv_store", 0.7], ["vv_oil", 0.6], ["vv_bins", 0.7], ["vv_floor", 0.5], ["vv_toolbox", 0.35]])
	_hang("vv_wallcab", 1)
	_hang("vv_wall", 1 + rng.randi() % 2)
	if _steal:
		_hang("vv_trophies", 1, false)


## Double rows of shelves across a big store room, from one end until there are `most`. The rest of it is for cars.
func _racks(group: String, most: int) -> void:
	var a := 0 if s.box.size.x >= s.box.size.y else 1
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var c := s.box.position[a] + 1.0 + size.z + 1.3
	while c + size.z + 1.3 < s.box.end[a] and most > 0:
		for side: int in ([3, 1] if a == 0 else [0, 2]):
			var w := {"side": side, "at": c + (0.005 if side in [0, 3] else -0.005), "t0": s.box.position[1 - a] + 1.3, "t1": s.box.end[1 - a] - 1.3}
			var n := mini(int((float(w.t1) - float(w.t0)) / (size.x + 0.006)), 9)
			var t := (float(w.t0) + float(w.t1) - n * (size.x + 0.006)) * 0.5
			for _k in n:
				var r := S.strip(w, t, t + size.x, 0.0, size.z)
				if most > 0 and _clear(r) and _way_past(r, true):
					_put(d, size, _look(d), r, side)
					_zones.append(S.strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS))
					most -= 1
				t += size.x + 0.006
		c += size.z * 2.0 + 1.35


## A car nobody asks about, standing free in a big store room.
func _parked_away(group: String) -> int:
	var d := _choose(group)
	var size := Cat.size(rng, d)
	var tries := 0
	for c: Vector2 in _anywhere():
		tries += 1
		if tries > 60:
			break
		var side := rng.randi() % 4
		var sz := Vector2(size.x, size.z) if side in [0, 2] else Vector2(size.z, size.x)
		var r := Rect2(c - sz * 0.5, sz)
		if _clear(r.grow(0.7)) and _way_past(r, d.has("lb")):
			return _put(d, size, _look(d), r, side)
	return -1
