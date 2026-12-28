class_name MilitaryExterior
extends FireExterior
## The outside of the bases, armories, reserve centers and Coast Guard stations on a tile (Military): names on walls and on the sign by the
## road, a number on every building of a base, flags, the glass cab of the control tower, earth over the ammunition bunkers, warnings at the
## gates, and what stands on the ground: aircraft, tanks on a plinth, an anchor. Vehicles are CarSpots', fences JusticeGrounds'.

const PLATE := Color(0.90, 0.88, 0.80, K.PAINT / 255.0)
const EARTH := Color(0.34, 0.42, 0.22, K.CLOTH / 255.0)
const PANE := Color(0.13, 0.19, 0.21, K.ENAMEL / 255.0)
## Buildings of a base whose name is on the wall. The others have their number.
const NAMED := ["hq", "gym", "mess", "exchange", "clinic", "chapel", "club", "hangar", "terminal", "tower", "armory", "reserve", "station", "lab"]
const WITH_FLAG := ["hq", "armory", "reserve", "station"]


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	return _build_set(t, plans, occ, Hospital.near(Vector2i(t.i, t.j), 420.0, Military.SET), MilitaryExterior.new(), MilitaryExterior.new())


func _paint_of(h: Dictionary) -> Color:
	return Military.colors(h)[0]


func _site_near(h: Dictionary, wings: Array, plans: Array) -> void:
	if h.k == "g":
		_gate_boards(h)
		return
	_find_lanes(wings, plans)
	for bi: int in wings:
		_ways_in(h, _land.vec.buildings[bi], plans[bi])
	if h.k in WITH_FLAG and not wings.is_empty():
		if h.main is Array:
			_flags(h)
		elif h.bays is Array:
			_flags_at(h)
	if String(h.num) != "":
		_plates(h, wings, plans)


func _site_tall(h: Dictionary, wings: Array, plans: Array) -> void:
	if h.k == "g":
		for q in h.get("things", []).size():
			_put_up(h, h.things[q])
		return
	_find_lanes(wings, plans)
	if h.k in NAMED:
		_wall_names(h, wings, plans)
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if h.k == "tower" and is_same(b, _highest(wings)):
			_cab(b)
		elif not b.has("g") and not h.k in ["shed", "ammo", "guard"]:
			_roof(h, b)
	if h.k == "ammo":
		_berm(h, wings, plans)
	_road_sign(h)


func _roof(h: Dictionary, b: Dictionary) -> void:
	# (Whips and dishes only where somebody listens.)
	if h.k in ["hq", "ops", "station", "armory", "terminal"]:
		var as_police := h.duplicate()
		as_police.k = "p"
		super(as_police, b)
	else:
		super(h, b)


func _highest(wings: Array) -> Dictionary:
	var best := {}
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if best.is_empty() or float(b.t) > float(best.t):
			best = b
	return best


func _name_walls() -> int:
	return 2


func _letter_height(wall: float) -> float:
	return clampf(wall * 0.09, 0.34, 0.85)


func _over_door_text(h: Dictionary) -> String:
	if String(h.num) != "":
		return "BUILDING " + String(h.num)
	return {"a": "WELCOME HOME", "f": "AIR NATIONAL GUARD", "c": "COAST GUARD", "n": "U.S. NAVY"}.get(String(h.a), "ENTRANCE")


## Its number, as on every building of every base: on two walls, high up, where nothing else is.
func _plates(h: Dictionary, wings: Array, plans: Array) -> void:
	var done := 0
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		var ring := InteriorBuilder._ring(b)
		var area := InteriorBuilder._signed_area(ring)
		var order := range(ring.size())
		order.sort_custom(func(p, q): return ring[p].distance_squared_to(ring[(p + 1) % ring.size()]) > ring[q].distance_squared_to(ring[(q + 1) % ring.size()]))
		for q: int in order.slice(0, 4):
			var a := ring[q]
			var e := ring[(q + 1) % ring.size()] - a
			var seg := e.length()
			if seg < 3.5 or done > 2:
				continue
			e /= seg
			var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			var taken := _taken_plain(plans[bi], q) if not plans[bi].is_empty() else []
			var floor_: float = b.hosp.z
			for x: float in [1.1, seg - 1.1, 2.6, seg - 2.6]:
				var y := minf(_wall_top(b) - floor_ - 0.55, 3.6)
				var place := Rect2((x if area > 0.0 else x) - 0.65, y - 0.35, 1.3, 0.7)
				if x < 0.8 or x > seg - 0.8 or taken.any(func(r): return r.intersects(place)) or InteriorBuilder._inside_other(_occ, a + e * x + out * 0.5, bi):
					continue
				_face(a + e * x, floor_, out)
				box(-0.62, 0.62, y - 0.32, y + 0.32, 0.0, 0.05, PLATE, ALL & ~BACK)
				_letters(String(h.num), 0.0, y, 0.065, 0.42, Color(0.12, 0.13, 0.12), 1.1, 160.0)
				done += 1
				break


func _sign_lines(h: Dictionary) -> Array:
	var dark := Color(0.14, 0.16, 0.20)
	return [[Military.branch(h).to_upper(), dark, CREAMY], [["ALL VISITORS REPORT TO THE GATE", "THIS WE WILL DEFEND, MOSTLY", "ENTRY CLOSED UNTIL MORALE IMPROVES", "SPEED LIMIT 15, TANKS 10", "QUARANTINE STATION CLOSED"][Firehouse.luck(h, "says") % 5], dark, CREAMY]]


func _sign_print(_h: Dictionary) -> int:
	return -1


func _road_sign(h: Dictionary) -> void:
	if h.sign is Array:
		_board_sign(h)


func _board_sign(h: Dictionary) -> void:
	var p := Hospital._local(_land, h, Vector2(h.sign[0], h.sign[1]))
	if not _inside_tile(p, 2.0) or InteriorBuilder._inside_other(_occ, p, -1):
		return
	_face(p, _low(_land, p, 1.6), Hospital._way(h.sign[2]))
	var stone := _stone(h)
	for x: float in [-2.1, 2.1]:
		box(x - 0.28, x + 0.28, -0.6, 2.15, -0.28, 0.28, stone, ALL & ~BOTTOM)
		box(x - 0.33, x + 0.33, 2.15, 2.27, -0.33, 0.33, CONCRETE, ALL)
		bump(x - 0.28, x + 0.28, -0.3, 2.2, -0.28, 0.28)
	box(-1.82, 1.82, 0.35, 2.05, -0.10, 0.10, _of(_paint_, K.PAINT), ALL)
	bump(-1.82, 1.82, 0.0, 2.05, -0.10, 0.10)
	var gold: Color = Military.colors(h)[1]
	var ink: Color = Military.colors(h)[2]
	var name := String(h.base) if String(h.base) != "" and h.k == "hq" else String(h.n)
	var lines := _lines(name) if name.length() > 20 else [name]
	for turn in 2:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		for y: float in [0.42, 1.95]:
			box(-1.75, 1.75, y, y + 0.03, 0.10, 0.112, _of(gold, K.PAINT), FRONT | TOP | BOTTOM)
		for k in lines.size():
			var l := String(lines[k]).to_upper()
			_letters(l, 0.0, (1.55 if lines.size() == 1 else 1.70 - 0.36 * k), 0.12, minf(0.30, 3.3 / (LETTER * l.length())), ink, 3.4, 240.0)
		var rows := _sign_lines(h)
		_letters(rows[0][0], 0.0, 0.98, 0.12, minf(0.16, 3.3 / (LETTER * String(rows[0][0]).length())), gold.lightened(0.15), 3.4, 140.0)
		_letters(rows[1][0], 0.0, 0.66, 0.12, minf(0.13, 3.3 / (LETTER * String(rows[1][0]).length())), ink, 3.4, 90.0)
		at = keep


# ------------------------------------------------------------------ the tower, the bunkers

## Glass all round that leans out, a roof with aerials. The floor below it can be reached, the cab only be seen.
func _cab(b: Dictionary) -> void:
	var box_ := Hospital._box(InteriorBuilder._ring(b))
	var half := clampf(minf(box_.size.x, box_.size.y) * 0.5, 1.8, 4.2)
	_face(box_.get_center(), b.t, b.hosp.dir)
	box(-half - 0.3, half + 0.3, 0.0, 0.30, -half - 0.3, half + 0.3, CONCRETE, ALL)
	box(-half, half, 0.30, 1.0, -half, half, CREAMY, SIDES)
	var top := half + 0.45
	for q in 4:
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5 * q), Vector3.ZERO), func():
			_plain(Vector3(-half, 1.0, half), Vector3(half, 1.0, half), Vector3(top, 2.7, top), Vector3(-top, 2.7, top), Vector3(0, -0.25, 1).normalized(), PANE)
			for x: float in [-1.0, -0.33, 0.33, 1.0]:
				rod(Vector3(x * half, 1.0, half + 0.02), Vector3(x * top, 2.7, top + 0.02), 0.05, DARK_STEEL, 5)
			for x: float in [-half - 0.25, 0.0, half + 0.25]:
				rod(Vector3(x, 0.3, half + 0.25), Vector3(x, 1.25, half + 0.25), 0.025, GREY_METAL, 5)
			rod(Vector3(-half - 0.25, 1.25, half + 0.25), Vector3(half + 0.25, 1.25, half + 0.25), 0.025, GREY_METAL, 5))
	box(-top - 0.25, top + 0.25, 2.7, 3.05, -top - 0.25, top + 0.25, _of(_paint_, K.STEEL), ALL)
	bump(-top, top, 0.0, 3.05, -top, top)
	for x: float in [-top + 0.4, 0.3, top - 0.5]:
		rod(Vector3(x, 3.05, x * 0.4), Vector3(x, 5.6 + x * 0.3, x * 0.4), 0.025, GREY_METAL, 5)
	turned(-0.6, 0.4, [Vector2(0.10, 3.05), Vector2(0.10, 3.5), Vector2(0.0, 3.55)], 8, SIGNAL)
	b.hosp["roof"] = b.hosp.get("roof", []) + [_footprint(half + 0.3, half + 0.3)]


## Grass up to the roof on every side that has no door.
func _berm(h: Dictionary, wings: Array, plans: Array) -> void:
	for bi: int in wings:
		if plans[bi].is_empty():
			continue
		var b: Dictionary = _land.vec.buildings[bi]
		var ring := InteriorBuilder._ring(b)
		var area := InteriorBuilder._signed_area(ring)
		var busy := {}
		for d: Dictionary in InteriorBuilder.all_doors(plans[bi]):
			busy[int(d.q)] = true
		at = Transform3D.IDENTITY
		var high := _wall_top(b) - 0.35
		for q in ring.size():
			var r := (q + 1) % ring.size()
			if busy.has(q) or ring[q].distance_to(ring[r]) < 1.5:
				continue
			var e := (ring[r] - ring[q]).normalized()
			var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			var deep := (high - float(b.hosp.z)) * 1.5
			var before := (q - 1 + ring.size()) % ring.size()
			var a1 := ring[q] + out * deep - (Vector2.ZERO if busy.has(before) else e * deep * 0.6)
			var b1 := ring[r] + out * deep + (Vector2.ZERO if busy.has(r) else e * deep * 0.6)
			var mid := (a1 + b1) * 0.5
			if [a1, b1, mid].any(func(p): return not _inside_tile(p, 1.0) or InteriorBuilder._inside_other(_occ, p, bi) or _on_road(_land, p, 0.5)):
				continue
			var top := [Vector3(ring[q].x, high, ring[q].y), Vector3(ring[r].x, high, ring[r].y)]
			var foot := [Vector3(a1.x, _ground(a1) - 0.15, a1.y), Vector3(b1.x, _ground(b1) - 0.15, b1.y)]
			_slope(foot[0], foot[1], top[1], top[0], Vector3(out.x, 0.8, out.y).normalized())
			for k in 2:
				var side: Vector2 = -e if k == 0 else e
				var base_ := Vector3(ring[[q, r][k]].x, _ground(ring[[q, r][k]]) - 0.15, ring[[q, r][k]].y)
				_slope(foot[k], base_, top[k], top[k], Vector3(side.x, 0.4, side.y).normalized())


func _slope(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) < 0.0:
		_plain(b, a, d, c, n, EARTH)
	else:
		_plain(a, b, c, d, n, EARTH)
	for p: Vector3 in [a, b, c, a, c, d]:
		solid.append(at * p)


# ------------------------------------------------------------------ on the ground

## Aircraft on the ramp, tanks and guns on a slab with a plaque, an anchor in the lawn.
func _put_up(h: Dictionary, thing: Array) -> void:
	var p := Hospital._local(_land, h, Vector2(thing[1], thing[2]))
	if not _inside_tile(p, 1.0):
		return
	var way := Hospital._way(thing[3])
	var kind := String(thing[0])
	var size: Array = MilitaryThings.ALL[kind]
	var wide: float = size[0]
	var long: float = size[2] if size.size() > 2 else size[1]
	var right := Vector2(way.y, -way.x)
	var lo := INF
	var hi := -INF
	for x: float in [-0.35, 0.0, 0.35]:
		for z: float in [-0.35, 0.0, 0.35]:
			var g := MapTileBuilder.height_at(_land, p.x + right.x * x * wide + way.x * z * long, p.y + right.y * x * wide + way.y * z * long)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	if hi - lo > 1.6:
		return
	if kind in ["tank", "howitzer", "anchor"]:
		# (Their slab comes with them. The plaque stands before it.)
		_face(p, hi + 0.02, way)
		var z: float = {"tank": 5.7, "howitzer": 3.9, "anchor": 1.1}[kind]
		box(-0.5, 0.5, -0.6, 0.85, z, z + 0.30, _stone(h), ALL & ~BOTTOM)
		bump(-0.5, 0.5, -0.3, 0.85, z, z + 0.30)
		box(-0.42, 0.42, 0.30, 0.75, z + 0.30, z + 0.32, _of(Color(0.62, 0.50, 0.26), K.STEEL), FRONT)
		_letters({"tank": "DO NOT CLIMB ON THE TANK", "howitzer": "NOT LOADED. PROBABLY.", "anchor": "LOST AND FOUND"}[kind], 0.0, 0.52, z + 0.33, 0.05, Color(0.15, 0.12, 0.08), 0.78, 30.0)
	else:
		_face(p, (lo + hi) * 0.5 + 0.02, way)
	MilitaryThings.draw(self, kind)


## Where a drive goes through the fence.
func _gate_boards(h: Dictionary) -> void:
	for g: Array in h.get("gates", []):
		var p := Hospital._local(_land, h, Vector2(g[0], g[1]))
		if float(g[3]) < 2.0 or not _inside_tile(p, 1.0):
			continue
		var e := Hospital._way(g[2])
		var out := e.orthogonal()
		# (The way out of a gate is where the road is wider: guess by the buildings of the base.)
		var inner := 0
		for q in range(6, 60, 9):
			inner += int(InteriorBuilder._inside_other(_occ, p + out * q, -1)) - int(InteriorBuilder._inside_other(_occ, p - out * q, -1))
		if inner > 0:
			out = -out
		p += Vector2(out.y, -out.x) * (float(g[3]) * 0.5 + 1.3) + out * 0.5
		if InteriorBuilder._inside_other(_occ, p, -1) or _on_road(_land, p, 0.2):
			continue
		_face(p, _low(_land, p, 0.5), out)
		for x: float in [-0.75, 0.75]:
			rod(Vector3(x, -0.4, 0.0), Vector3(x, 2.25, 0.0), 0.035, GREY_METAL, 5)
		box(-0.9, 0.9, 1.0, 2.2, 0.03, 0.07, Color(0.93, 0.93, 0.90, K.PAINT / 255.0))
		_letters("RESTRICTED AREA", 0.0, 1.99, 0.085, 0.16, Color(0.72, 0.10, 0.08), 1.65, 120.0)
		var lines := [{"f": "AIR FORCE", "c": "COAST GUARD", "n": "NAVY"}.get(String(h.a), "ARMY") + " INSTALLATION", "NO ENTRY WITHOUT ORDERS", "THE DEAD REPORT TO SICK CALL"]
		for k in lines.size():
			_letters(lines[k], 0.0, 1.70 - 0.22 * k, 0.085, 0.10, Color(0.12, 0.13, 0.15), 1.65, 60.0)
		bump(-0.9, 0.9, 0.0, 2.2, -0.03, 0.07)
