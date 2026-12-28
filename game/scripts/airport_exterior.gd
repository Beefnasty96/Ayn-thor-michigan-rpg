class_name AirportExterior
extends JusticeExterior
## The outside of the buildings at the airports on a tile (Airports): the name on the terminal, the roof over its doors, numbers on the
## hangars, and at every gate a jet bridge one walks through: a round room on a column at the wall, a sloping tunnel with windows, and a cab
## that turns to the door of the plane, or stands pulled back where there is no plane. A stair goes down to the apron from every cab.

const SHELL := Color(0.84, 0.85, 0.84, K.STEEL / 255.0)
const SHELL_LOW := Color(0.66, 0.68, 0.69, K.STEEL / 255.0)
const LINING := Color(0.80, 0.80, 0.76, K.PAINT / 255.0)
const FLOORING := Color(0.26, 0.28, 0.32, K.CLOTH / 255.0)
const HOOD := Color(0.11, 0.11, 0.12, K.CLOTH / 255.0)
const STRIP_LIGHT := Color(1.0, 0.98, 0.92, K.AM_LAMP / 255.0)
const PANE := Color(0.22, 0.34, 0.46, K.STEEL / 255.0)
const ROOFING := Color(0.62, 0.62, 0.60, K.PAINT / 255.0)
const R := 1.75                    ## of the round rooms at both ends
const HALF := 0.85                 ## half as wide as the way through
const HIGH := 2.30
## The doors of the large planes (PlaneKit), nose to the front, the door on their left: [how far from the middle, height of the floor, how far to the front].
const DOORS := {"crj": [1.48, 1.62, 26.8 * 0.5 - 4.2 - 1.075], "ejet": [1.60, 2.35, 31.7 * 0.5 - 4.6 - 1.075], "narrow": [1.98, 2.80, 38.0 * 0.5 - 5.0 - 1.075], "wide": [2.88, 4.45, 62.0 * 0.5 - 7.5 - 1.075]}


static func build(t: Dictionary, plans: Array, occ: Dictionary) -> Dictionary:
	return _build_set(t, plans, occ, Hospital.near(Vector2i(t.i, t.j), 420.0, Airports.SET), AirportExterior.new(), AirportExterior.new())


func _is_shut(_h: Dictionary) -> bool:
	return false


func _paint_of(h: Dictionary) -> Color:
	return Airports.colors(h)[0]


## What to write on its walls, or "".
static func title(h: Dictionary) -> String:
	if String(h.n) != "":
		return String(h.n)
	if h.k == "t":
		return String(h.a)
	return ""


func _site_tall(h: Dictionary, wings: Array, plans: Array) -> void:
	_find_lanes(wings, plans)
	for b: Dictionary in (_land.get("drive_roofs", {}) as Dictionary).get(h.key, []):
		_drive_roof(b)
	if title(h) != "":
		var named := h.duplicate()
		named.n = title(h)
		_wall_names(named, wings, plans)
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if not b.has("g"):
			_roof(h, b)
		for l: Dictionary in (plans[bi] as Dictionary).get("links", []):
			if l.has("gate"):
				_jet_bridge(h, b, l)


func _site_near(h: Dictionary, wings: Array, plans: Array) -> void:
	_find_lanes(wings, plans)
	for bi: int in wings:
		_ways_in(h, _land.vec.buildings[bi], plans[bi])
	var from := Hospital._local(_land, h, Vector2(h.main[0], h.main[1])) + Hospital._way(h.main[2]) * 6.0 if h.main is Array else Vector2.ZERO
	if h.k in ["t", "m"] and h.main is Array and not Airports.roofed(_land).any(func(r): return Geometry2D.is_point_in_polygon(from, r)):
		_flags(h)


func _name_walls() -> int:
	return 2


func _letter_height(wall: float) -> float:
	return clampf(wall * 0.10, 0.34, 1.5)


func _over_door_text(h: Dictionary) -> String:
	return {"t": "TERMINAL", "g": "PILOTS WELCOME", "m": "MUSEUM", "x": "CARGO OFFICE"}.get(String(h.k), "")


## A long flat roof before the terminal, a small one elsewhere.
func _canopy_main(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float, deep: float, _shut: bool) -> void:
	var big: bool = h.k in ["t", "m"]
	half = minf(half, 4.6 if big else 2.4)
	deep = minf(deep, 4.4 if big else 1.8)
	var y := 3.0 if big else 2.7
	var top := y + (0.55 if big else 0.32)
	box(-half, half, y, y + 0.08, 0.0, deep, CREAMY, BOTTOM)
	box(-half, half, y, top, 0.0, deep, _of(_paint_, K.STEEL), SIDES & ~BACK | TOP)
	box(-half - 0.03, half + 0.03, y + 0.02, y + 0.09, 0.0, deep + 0.03, CREAMY, SIDES & ~BACK)
	bump(-half, half, y, top, 0.0, deep)
	if deep > 2.4:
		for x: float in [-half + 0.4, half - 0.4]:
			var p := c + right * x + out * (deep - 0.4)
			if _is_free(p, 0.25):
				rod(Vector3(x, _ground(p) - _floor - 0.4, deep - 0.4), Vector3(x, y, deep - 0.4), 0.12, CREAMY, 8)
				bump(x - 0.12, x + 0.12, _ground(p) - _floor - 0.4, y, deep - 0.52, deep - 0.28)
	var text := _over_door_text(h)
	if text != "":
		_letters(text, 0.0, (y + top) * 0.5 + 0.03, deep + 0.05, minf((top - y) * 0.62, (half * 2.0 - 0.5) / (LETTER * text.length())), Color(0.97, 0.97, 0.95), half * 2.0 - 0.3)
	detail(true)
	for x: float in [-half * 0.5, half * 0.5]:
		box(x - 0.16, x + 0.16, y - 0.012, y, deep * 0.5 - 0.16, deep * 0.5 + 0.16, STRIP_LIGHT, BOTTOM)
	detail(false)


## A hall that stands out over the roofs around it: light panels with a band of windows, and an edge of the roof over them.
func _machine_room(plant: PackedVector2Array, top: float, high: float, n: int) -> void:
	if high < 1.8 or plant.size() < 3:
		super(plant, top, high, n)
		return
	var area := InteriorBuilder._signed_area(plant)
	for q in plant.size():
		var a := plant[q]
		var c := plant[(q + 1) % plant.size()]
		var l := a.distance_to(c)
		if l < 0.05:
			continue
		var out := Vector2(c.y - a.y, a.x - c.x) / l * signf(area)
		_face((a + c) * 0.5, top, out)
		box(-l * 0.5, l * 0.5, -0.1, high, -0.02, 0.0, SHELL, FRONT)
		bump(-l * 0.5, l * 0.5, -0.1, high, -0.3, 0.0)
		box(-l * 0.5 - 0.3, l * 0.5 + 0.3, high - 0.12, high + 0.14, -0.4, 0.35, SHELL_LOW, ALL)
		if l < 3.0:
			continue
		var bays := maxi(1, roundi((l - 0.8) / 2.4))
		var wide := (l - 0.8) / bays
		for k in bays:
			var x := -l * 0.5 + 0.4 + wide * k
			box(x + 0.05, x + wide - 0.05, high * 0.38, high - 0.45, 0.0, 0.03, PANE, FRONT)
		detail(true)
		box(-l * 0.5 + 0.35, l * 0.5 - 0.35, high * 0.38 - 0.1, high * 0.38, 0.0, 0.09, SHELL_LOW, SIDES | TOP)
		detail(false)
	at = Transform3D.IDENTITY
	var tri := Geometry2D.triangulate_polygon(plant)
	for q in range(0, tri.size(), 3):
		var p: Array = [0, 1, 2].map(func(k): return Vector3(plant[tri[q + k]].x, top + high + 0.1, plant[tri[q + k]].y))
		quad(p[0], p[1], p[2], p[2], Vector3.UP, ROOFING, Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[2].x, p[2].z), Vector2(p[2].x, p[2].z))
		solid.append_array(PackedVector3Array(p))


## Under a roof over the drive: a light ceiling with lamps, and posts along its long sides, one step in from the edge.
func _drive_roof(b: Dictionary) -> void:
	var ring := InteriorBuilder._ring(b)
	var under := float(b.b)
	var area := InteriorBuilder._signed_area(ring)
	at = Transform3D.IDENTITY
	var tri := Geometry2D.triangulate_polygon(ring)
	for q in range(0, tri.size(), 3):
		var p: Array = [0, 1, 2].map(func(k): return Vector3(ring[tri[q + k]].x, under - 0.02, ring[tri[q + k]].y))
		quad(p[0], p[1], p[2], p[2], Vector3.DOWN, CREAMY, Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[2].x, p[2].z), Vector2(p[2].x, p[2].z))
	var longest := 0
	for q in ring.size():
		if ring[q].distance_to(ring[(q + 1) % ring.size()]) > ring[longest].distance_to(ring[(longest + 1) % ring.size()]):
			longest = q
	var run := (ring[(longest + 1) % ring.size()] - ring[longest]).normalized()
	var over := Vector2(-run.y, run.x) * signf(area)
	for row in 12:
		for k in int(ring[longest].distance_to(ring[(longest + 1) % ring.size()]) / 8.0) + 1:
			var p := ring[longest] + run * (4.0 + k * 8.0) + over * (3.5 + row * 7.0)
			if _inside_tile(p) and Geometry2D.is_point_in_polygon(p, ring):
				_face(p, under, over)
				box(-0.6, 0.6, -0.07, -0.02, -0.15, 0.15, STRIP_LIGHT, BOTTOM)
	for q in ring.size():
		var a := ring[q]
		var c := ring[(q + 1) % ring.size()]
		var long := a.distance_to(c)
		if long < 7.0:
			continue
		var along := (c - a) / long
		var inward := Vector2(-along.y, along.x) * signf(area)
		var n := maxi(1, roundi((long - 3.0) / 9.0))
		for k in n + 1:
			var p := a + along * lerpf(1.5, long - 1.5, float(k) / n) + inward * 0.9
			if not _inside_tile(p) or not Geometry2D.is_point_in_polygon(p, ring) or not _is_free(p, 0.4):
				continue
			var ground := _ground(p)
			if under - ground < 2.0:
				continue
			_face(p, ground, -inward)
			rod(Vector3(0.0, -0.3, 0.0), Vector3(0.0, under - ground, 0.0), 0.17, CREAMY, 8)
			box(-0.28, 0.28, -0.3, 0.55, -0.28, 0.28, SAFETY if k % 2 == 0 else CREAMY, SIDES | TOP)
			bump(-0.28, 0.28, -0.3, under - ground, -0.28, 0.28)


# ------------------------------------------------------------------ the big doors

func _is_paved(p: Vector2) -> bool:
	var m: int = _land.m
	var c := clampi(int(p.x / McFatface.TILE * m), 0, m - 1)
	var r := clampi(int(p.y / McFatface.TILE * m), 0, m - 1)
	return (int(_land.lc[r * m + c]) & 127) in [GroundPaint.ASPHALT, GroundPaint.PAVING]


## Over them the number of the hangar, beside those for freight posts, before them concrete where there is no apron.
func _big_doors(h: Dictionary, b: Dictionary, plan: Dictionary) -> void:
	var doors: Array = InteriorBuilder.all_doors(plan).filter(func(d): return d.get("bay", false) and d.get("use", "") in ["bays", "back"])
	var trim := _of(_paint_, K.STEEL)
	var wall: float = (Airports.look(b)[0][1] as Color).get_luminance()
	var ink := Color(0.95, 0.95, 0.93) if wall < 0.42 else _paint_ if _paint_.get_luminance() < 0.34 else Color(0.12, 0.13, 0.15)
	var bare := []
	for d: Dictionary in doors:
		var out: Vector2 = -(d["in"] as Vector2)
		_floor = b.hosp.z
		if not _inside_tile(d.c):
			continue
		_face(d.c, _floor, out)
		var half := float(d.w) * 0.5
		var high := float(d.h)
		if not _is_paved(d.c + out * 4.0) or not _is_paved(d.c + out * 1.5):
			bare.append(d)
		if h.k == "x":
			var ground := _ground(d.c + out * 0.5) - _floor
			for x: float in [-half - 0.24, half + 0.24]:
				if _is_free(d.c + Vector2(out.y, -out.x) * x + out * 0.5, 0.0):
					rod(Vector3(x, ground - 0.5, 0.42), Vector3(x, ground + 1.05, 0.42), 0.085, SAFETY, 7)
					bump(x - 0.09, x + 0.09, ground - 0.3, ground + 1.05, 0.33, 0.51)
		detail(true)
		for x: float in [-half - 0.10, half + 0.02]:
			box(x, x + 0.08, 0.0, high + 0.08, 0.0, 0.05, trim, ALL & ~BACK)
		box(-half - 0.10, half + 0.10, high, high + 0.08, 0.0, 0.05, trim, ALL & ~BACK)
		detail(false)
		var room := _wall_top(b) - _floor - high
		if room < 0.42:
			continue
		var one: bool = h.k == "n" or h.k == "x" or doors.size() > 1 and int(h.no) == 0
		if one:
			_letters(str(int(d.n) + 1 + (20 if d.use == "back" else 0)), 0.0, high + room * 0.5, 0.05, minf(room * 0.55, 0.42), ink, 0.0, 170.0)
		elif int(d.n) == 0 and d.use == "bays" and title(h) == "" and int(h.no) > 0:
			_letters("HANGAR %d" % int(h.no), 0.0, high + room * 0.5, 0.05, minf(room * 0.55, minf(0.9, half * 2.0 / 7.5)), ink, 0.0, 320.0)
	if not bare.is_empty():
		_aprons(bare, b)


# ------------------------------------------------------------------ jet bridges

## Four corners, seen from one side, or with a second color from both.
func _four(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, back := Color(0, 0, 0, 0), hard := true) -> void:
	_plain(a, b, c, d, n, col)
	if back.a > 0.0:
		var o := n * 0.02
		_plain(a - o, b - o, c - o, d - o, -n, back)
	if hard:
		for p: Vector3 in [a, b, c, a, c, d]:
			solid.append(at * p)


## The plane that stands at a gate as it stands on this tile, or null. (Airfields puts it there.)
static func _plane_at(t: Dictionary, p: Vector2) -> Campgrounds.Item:
	for it: Campgrounds.Item in t.get("airfield_plan", {}).get("items", []):
		if it.name.begins_with("air_") and Vector2(it.at.origin.x, it.at.origin.z).distance_to(p) < 1.5 and DOORS.has(it.name.get_slice("_", 1)):
			return it
	return null


static func _ground_at(t: Dictionary, p: Vector2) -> float:
	return MapTileBuilder.height_at(t, clampf(p.x, 0.5, McFatface.TILE - 0.5), clampf(p.y, 0.5, McFatface.TILE - 0.5))


## What stands around a gate without a plane: [[from, to, half as wide], ...]: planes at other gates and the bridges to them, and where
## the other bridges begin.
static func _others(t: Dictionary, occ: Dictionary, h: Dictionary, but: int, near: Vector2) -> Array:
	var out := []
	for n in h.gates.size():
		var g: Array = h.gates[n]
		var c := Hospital._local(t, h, Vector2(g[2], g[3]))
		if n == but or c.distance_to(near) > 60.0:
			continue
		var way := Hospital._way(g[4])
		out.append([c, c + way * 9.0, 2.5])
		if int(g[6]) < 0:
			continue
		var it := _plane_at(t, Hospital._local(t, h, Vector2(g[7], g[8])))
		if it == null:
			continue
		var e: Array = DOORS[it.name.get_slice("_", 1)]
		var nose := it.at * Vector3(0, 0, float(e[2]) + 5.5)
		var tail := it.at * Vector3(0, 0, -float(e[2]) - 5.5)
		var wing := it.at * Vector3(float(e[2]) * 1.6, 0, -2.0)
		var wing_ := it.at * Vector3(-float(e[2]) * 1.6, 0, -2.0)
		var door := it.at * Vector3(float(e[0]) + 2.0, 0, e[2])
		out.append([Vector2(nose.x, nose.z), Vector2(tail.x, tail.z), 2.0])
		out.append([Vector2(wing.x, wing.z), Vector2(wing_.x, wing_.z), 2.5])
		out.append([c, Vector2(door.x, door.z), 3.0])
	return out


## Where the bridge of an opening goes: {"from", "to": the middles of its round rooms, "y0", "y1": their floors, "door": the way to the plane,
## or zero, "stair": the way down to the apron}. Empty where there is no room for one. y0: the floor of the hall.
static func lay(t: Dictionary, occ: Dictionary, h: Dictionary, l: Dictionary, y0: float) -> Dictionary:
	var g: Array = h.gates[int(l.gate)]
	var out: Vector2 = -(l["in"] as Vector2)
	var from: Vector2 = l.c + out * (R + 0.55)
	var to := from
	var y1 := y0
	var door := Vector2.ZERO
	if int(g[6]) >= 0:
		var it := _plane_at(t, Hospital._local(t, h, Vector2(g[7], g[8])))
		if it != null:
			var e: Array = DOORS[it.name.get_slice("_", 1)]
			var p := it.at * Vector3(e[0], e[1], e[2])
			door = -Vector2(it.at.basis.x.x, it.at.basis.x.z).normalized()
			to = Vector2(p.x, p.z) - door * (R * 0.874 + 0.38)
			y1 = p.y
	if door == Vector2.ZERO:
		# Pulled back beside the wall, where most room is between the planes and the other bridges.
		var others := _others(t, occ, h, int(l.gate), from)
		var most := -INF
		for far: float in [12.0, 9.0]:
			for a: float in [0.55, -0.55, 0.9, -0.9, 0.2, -0.2, 1.2, -1.2]:
				var way := out.rotated(a)
				if [0.4, 0.7, 1.0, 1.2].any(func(f): return InteriorBuilder._inside_other(occ, from + way * far * f, -1)):
					continue
				var room := 9.0
				for s: Array in others:
					var near := Geometry2D.get_closest_points_between_segments(from + way * 3.0, from + way * (far + 3.0), s[0], s[1])
					room = minf(room, near[0].distance_to(near[1]) - float(s[2]))
				if room > most + 0.1:
					most = room
					to = from + way * far
		if to == from:
			to = from + out * 9.0
		y1 = maxf(y0 - 0.6, _ground_at(t, to) + 1.0)
	var d := to - from
	if d.length() < R * 2.0 + 1.0:
		return {}
	d = d.normalized()
	# The stair for the crew goes to where there is most room.
	var stair := Vector2.ZERO
	var best := -INF
	for q in 24:
		var w := Vector2.from_angle(TAU * q / 24.0)
		var least := absf(w.angle_to(-d))
		if door != Vector2.ZERO:
			least = minf(least, absf(w.angle_to(door)))
		var run := maxf(y1 - _ground_at(t, to), 0.3) * 1.5 + R + 0.8
		if InteriorBuilder._inside_other(occ, to + w * run, -1) or InteriorBuilder._inside_other(occ, to + w * run * 0.6, -1):
			least -= 2.0
		if least > best:
			best = least
			stair = w
	return {"from": from, "to": to, "y0": y0, "y1": y1, "door": door, "stair": stair}


## The way from the hall into the plane, then from the cab down to the ground, on the tile: for tests.
static func route(t: Dictionary, h: Dictionary, l: Dictionary, y0: float) -> Dictionary:
	var e := lay(t, InteriorBuilder.building_grid(t.vec.buildings), h, l, y0)
	if e.is_empty():
		return {}
	var v := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	var there := [v.call(l.c + (l["in"] as Vector2) * 1.6, y0), v.call(l.c, y0), v.call(e.from, y0), v.call(e.to, e.y1)]
	if e.door != Vector2.ZERO:
		there.append(v.call(e.to + e.door * (R + 1.3), e.y1))
	var low: Vector2 = e.to + e.stair * (R * 0.874 + 1.15 + (float(e.y1) - _ground_at(t, e.to)) * 1.40 + 1.5)
	return {"in": there, "down": [v.call(e.to, e.y1), v.call(e.to + e.stair * (R + 0.6), e.y1), v.call(low, _ground_at(t, low))]}


func _jet_bridge(h: Dictionary, b: Dictionary, l: Dictionary) -> void:
	var e := lay(_land, _occ, h, l, float(b.hosp.z) + int(l.k) * Hospital.storey(b))
	if e.is_empty():
		return
	var g: Array = h.gates[int(l.gate)]
	var out: Vector2 = -(l["in"] as Vector2)
	var from: Vector2 = e.from
	var to: Vector2 = e.to
	var y0: float = e.y0
	var y1: float = e.y1
	var door: Vector2 = e.door
	var stair: Vector2 = e.stair
	var d := (to - from).normalized()
	at = Transform3D.IDENTITY
	# From the wall.
	var right := Vector2(out.y, -out.x)
	_passage(l.c - out * 0.02, y0, l.c + out * (0.55 + R * 0.126), y0, right, 0.06, false)
	_round_room(from, y0, [-out, d], true)
	# Down to the cab, in two parts that slide into each other.
	var a := from + d * R * 0.874
	var c := to - d * R * 0.874
	var mid := a.lerp(c, 0.52)
	var ym := lerpf(y0, y1, 0.52)
	var side_ := Vector2(d.y, -d.x)
	_passage(a, y0, mid, ym, side_, 0.20, true)
	_passage(mid, ym, c, y1, side_, 0.07, true)
	var ways := [-d]
	if door != Vector2.ZERO:
		ways.append(door)
	ways.append(stair)
	_round_room(to, y1, ways, false)
	if door != Vector2.ZERO:
		_bellows(to, y1, door)
	_stairs_down(to + stair * R * 0.874, y1, stair)
	# What carries it.
	at = Transform3D.IDENTITY
	var foot := MapTileBuilder.height_at(_land, clampf(from.x, 0.0, McFatface.TILE), clampf(from.y, 0.0, McFatface.TILE))
	if y0 - foot > 0.9:
		turned_at(from, foot - 0.4, y0 - 0.22, 0.42, SHELL_LOW)
		turned_at(from, foot - 0.4, foot + 0.12, 0.8, CONCRETE)
	_bridge_legs(a.lerp(c, 0.80), lerpf(y0, y1, 0.80), d)
	# Its number, high on the round room, and at the cab.
	var ref := String(g[10])
	if ref != "":
		for w: Vector2 in [out.rotated(0.75), out.rotated(-0.75)]:
			if absf(w.angle_to(d)) < 0.55:
				continue
			_face(from + w * (R + 0.07), y0 + HIGH + 0.62, w)
			box(-0.55, 0.55, -0.42, 0.42, -0.25, 0.0, Color(0.95, 0.78, 0.14, K.PAINT / 255.0), ALL)
			_letters(ref, 0.0, 0.0, 0.02, 0.56 if ref.length() < 3 else 0.42, Color(0.08, 0.08, 0.09), 1.0, 380.0)
	at = Transform3D.IDENTITY


## A column.
func turned_at(p: Vector2, y_0: float, y_1: float, r: float, col: Color) -> void:
	turned(p.x, p.y, [Vector2(r, y_0), Vector2(r, y_1), Vector2(0.0, y_1)], 10, col)
	bump(p.x - r * 0.8, p.x + r * 0.8, y_0, y_1, p.y - r * 0.8, p.y + r * 0.8)


## A way with a floor, a ceiling and walls from a to c. right: to the right of it. thick: how much larger it is from outside.
func _passage(a: Vector2, y0: float, c: Vector2, y1: float, right: Vector2, thick: float, windows: bool) -> void:
	at = Transform3D.IDENTITY
	var v := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	var up := Vector3.UP
	var o := HALF + thick
	var l0 := a - right * HALF
	var r0 := a + right * HALF
	var l1 := c - right * HALF
	var r1 := c + right * HALF
	_four(v.call(l0, y0), v.call(r0, y0), v.call(r1, y1), v.call(l1, y1), up, FLOORING)
	_four(v.call(l0, y0 + HIGH), v.call(r0, y0 + HIGH), v.call(r1, y1 + HIGH), v.call(l1, y1 + HIGH), -up, LINING, Color(0, 0, 0, 0), false)
	_plain(v.call(a - right * o, y0 + HIGH + 0.12), v.call(a + right * o, y0 + HIGH + 0.12), v.call(c + right * o, y1 + HIGH + 0.12), v.call(c - right * o, y1 + HIGH + 0.12), up, SHELL)
	_plain(v.call(a - right * o, y0 - 0.22), v.call(a + right * o, y0 - 0.22), v.call(c + right * o, y1 - 0.22), v.call(c - right * o, y1 - 0.22), -up, SHELL_LOW)
	var long := a.distance_to(c)
	# The step where the wide part ends.
	if thick > 0.1:
		var d := v.call((c - a) / long, 0.0) as Vector3
		for s: float in [-1.0, 1.0]:
			_plain(v.call(c + right * s * HALF, y1 - 0.22), v.call(c + right * s * o, y1 - 0.22), v.call(c + right * s * o, y1 + HIGH + 0.12), v.call(c + right * s * HALF, y1 + HIGH + 0.12), d, SHELL_LOW)
		_plain(v.call(c - right * o, y1 + HIGH), v.call(c + right * o, y1 + HIGH), v.call(c + right * o, y1 + HIGH + 0.12), v.call(c - right * o, y1 + HIGH + 0.12), d, SHELL_LOW)
	var n := maxi(1, roundi(long / 1.5)) if windows else 1
	for s: float in [-1.0, 1.0]:
		var side_ := v.call(right * s, 0.0) as Vector3
		var pin0 := a + right * s * HALF
		var pin1 := c + right * s * HALF
		var out0 := a + right * s * o
		var out1 := c + right * s * o
		var bands := [[0.0, 0.95], [1.80, HIGH]] if windows else [[0.0, HIGH]]
		for k: Array in bands:
			_plain(v.call(pin0, y0 + k[0]), v.call(pin1, y1 + k[0]), v.call(pin1, y1 + k[1]), v.call(pin0, y0 + k[1]), -side_, LINING)
			var lo: float = -0.22 if k[0] == 0.0 else k[0]
			var hi: float = HIGH + 0.12 if k[1] == HIGH else k[1]
			_plain(v.call(out0, y0 + lo), v.call(out1, y1 + lo), v.call(out1, y1 + hi), v.call(out0, y0 + hi), side_, SHELL)
		for p: Vector3 in [v.call(pin0, y0), v.call(pin1, y1), v.call(pin1, y1 + HIGH), v.call(pin0, y0), v.call(pin1, y1 + HIGH), v.call(pin0, y0 + HIGH)]:
			solid.append(p)
		if not windows:
			continue
		# Sills, and posts between the panes.
		for y: float in [0.95, 1.80]:
			_plain(v.call(pin0, y0 + y), v.call(pin1, y1 + y), v.call(out1, y1 + y), v.call(out0, y0 + y), up if y < 1.0 else -up, SHELL_LOW)
		for q in n + 1:
			var f := float(q) / n
			var wide := 0.05 / long
			var f0 := clampf(f - wide, 0.0, 1.0)
			var f1 := clampf(f + wide, 0.0, 1.0)
			for e: Array in [[pin0, pin1, -side_, LINING], [out0, out1, side_, SHELL]]:
				var p0: Vector2 = (e[0] as Vector2).lerp(e[1], f0)
				var p1: Vector2 = (e[0] as Vector2).lerp(e[1], f1)
				_plain(v.call(p0, lerpf(y0, y1, f0) + 0.95), v.call(p1, lerpf(y0, y1, f1) + 0.95), v.call(p1, lerpf(y0, y1, f1) + 1.80), v.call(p0, lerpf(y0, y1, f0) + 1.80), e[2], e[3])
	if windows:
		for q in maxi(1, int(long / 4.0)):
			var f := (q + 0.5) / maxi(1, int(long / 4.0))
			var p := a.lerp(c, f)
			var y := lerpf(y0, y1, f) + HIGH - 0.02
			var dd := (c - a) / long * 0.6
			var slope := (y1 - y0) / long * 0.6
			_plain(v.call(p - dd - right * 0.08, y - slope), v.call(p - dd + right * 0.08, y - slope), v.call(p + dd + right * 0.08, y + slope), v.call(p + dd - right * 0.08, y + slope), -up, STRIP_LIGHT)


## A round room, open where `ways` go. tall: with a band under its roof.
func _round_room(c: Vector2, y: float, ways: Array, tall_: bool) -> void:
	at = Transform3D(Basis.IDENTITY, Vector3(c.x, y, c.y))
	var gap := asin(HALF / R)
	var angles := ways.map(func(w): return fposmod((w as Vector2).angle(), TAU))
	angles.sort()
	var ro := R + 0.07
	var p := func(a: float, r: float, h: float) -> Vector3: return Vector3(cos(a) * r, h, sin(a) * r)
	for k in angles.size():
		var a: float = angles[k] + gap
		var b: float = (angles[(k + 1) % angles.size()] + (TAU if k == angles.size() - 1 else 0.0)) - gap
		if b - a < 0.02:
			continue
		var n := maxi(1, ceili((b - a) / 0.40))
		for q in n:
			var s := lerpf(a, b, float(q) / n)
			var e := lerpf(a, b, float(q + 1) / n)
			var m := Vector3(cos((s + e) * 0.5), 0, sin((s + e) * 0.5))
			_four(p.call(s, R, 0.0), p.call(e, R, 0.0), p.call(e, R, HIGH), p.call(s, R, HIGH), -m, LINING)
			_plain(p.call(s, ro, -0.22), p.call(e, ro, -0.22), p.call(e, ro, HIGH + 0.12), p.call(s, ro, HIGH + 0.12), m, SHELL)
		# The ends of the wall, at the openings.
		for s: float in [a, b]:
			var t := Vector3(-sin(s), 0, cos(s)) * (-1.0 if s == a else 1.0)
			_plain(p.call(s, R, 0.0), p.call(s, ro + 0.06, 0.0), p.call(s, ro + 0.06, HIGH), p.call(s, R, HIGH), t, SHELL_LOW)
	const N := 16
	for q in N:
		var s := TAU * q / N
		var e := TAU * (q + 1) / N
		var z := Vector3.ZERO
		_plain(z, p.call(s, ro, 0.0), p.call(e, ro, 0.0), z, Vector3.UP, FLOORING)
		for f: Vector3 in [z, p.call(s, ro, 0.0), p.call(e, ro, 0.0)]:
			solid.append(at * f)
		_plain(Vector3(0, HIGH, 0), p.call(s, ro, HIGH), p.call(e, ro, HIGH), Vector3(0, HIGH, 0), Vector3.DOWN, LINING)
		_plain(Vector3(0, -0.22, 0), p.call(s, ro, -0.22), p.call(e, ro, -0.22), Vector3(0, -0.22, 0), Vector3.DOWN, SHELL_LOW)
		var top := HIGH + (0.34 if tall_ else 0.16)
		_plain(p.call(s, ro + 0.05, HIGH + 0.02), p.call(e, ro + 0.05, HIGH + 0.02), p.call(e, ro + 0.05, top), p.call(s, ro + 0.05, top), p.call((s + e) * 0.5, 1.0, 0.0), _of(_paint_, K.STEEL) if tall_ else SHELL_LOW)
		_plain(Vector3(0, top + 0.12, 0), p.call(s, ro + 0.05, top), p.call(e, ro + 0.05, top), Vector3(0, top + 0.12, 0), Vector3.UP, SHELL)
	box(-0.3, 0.3, HIGH - 0.03, HIGH - 0.01, -0.3, 0.3, STRIP_LIGHT, BOTTOM)
	at = Transform3D.IDENTITY


## The folded cloth between the cab and the plane, and the lip one steps over.
func _bellows(c: Vector2, y: float, way: Vector2) -> void:
	_face(c + way * R * 0.86, y, way)
	var far := 0.40
	box(-HALF, HALF, -0.16, 0.0, 0.0, far, DARK_STEEL, ALL)
	for p: Vector3 in [Vector3(-HALF, 0, 0), Vector3(HALF, 0, 0), Vector3(HALF, 0, far), Vector3(-HALF, 0, 0), Vector3(HALF, 0, far), Vector3(-HALF, 0, far)]:
		solid.append(at * p)
	for s: float in [-1.0, 1.0]:
		for q in 3:
			var r := 0.10 if q % 2 == 0 else 0.03
			box(minf(s * HALF, s * (HALF + 0.10 + r)), maxf(s * HALF, s * (HALF + 0.10 + r)), -0.10, HIGH + 0.18, far * q / 3.0, far * (q + 1) / 3.0, HOOD, ALL)
		bump(minf(s * HALF, s * (HALF + 0.12)), maxf(s * HALF, s * (HALF + 0.12)), 0.0, HIGH, 0.0, far)
	for q in 3:
		var r := 0.12 if q % 2 == 0 else 0.05
		box(-HALF - 0.12, HALF + 0.12, HIGH - 0.05, HIGH + 0.10 + r, far * q / 3.0, far * (q + 1) / 3.0, HOOD, ALL)
	at = Transform3D.IDENTITY


## Steel steps from a cab down to the apron.
func _stairs_down(p: Vector2, y: float, way: Vector2) -> void:
	_face(p, y, way)
	var land := 1.15
	box(-HALF, HALF, -0.12, 0.0, 0.0, land, SHELL_LOW, ALL)
	bump(-HALF, HALF, -0.12, 0.0, -0.05, land)
	var foot := p + way * (land + 0.3)
	var low := y - MapTileBuilder.height_at(_land, clampf(foot.x, 0.0, McFatface.TILE), clampf(foot.y, 0.0, McFatface.TILE))
	foot = p + way * (land + maxf(low, 0.0) * 1.35)
	low = y - MapTileBuilder.height_at(_land, clampf(foot.x, 0.0, McFatface.TILE), clampf(foot.y, 0.0, McFatface.TILE))
	var n := maxi(1, ceili(low / 0.19))
	var run := 0.26
	for q in n:
		var h := -low * (q + 1) / n
		if q < n - 1:
			box(-0.52, 0.52, h - 0.035, h, land + q * run, land + (q + 1) * run + 0.02, SHELL_LOW, ALL)
	# One walks on a slope.
	var end := land + n * run
	for f: Vector3 in [Vector3(-0.55, 0, land), Vector3(0.55, 0, land), Vector3(0.55, -low - 0.05, end), Vector3(-0.55, 0, land), Vector3(0.55, -low - 0.05, end), Vector3(-0.55, -low - 0.05, end)]:
		solid.append(at * f)
	for s: float in [-0.56, 0.56]:
		bar([Vector3(s, 0.0, land), Vector3(s, 1.0, land), Vector3(s, 1.0 - low, end - run), Vector3(s, -low, end - run)], 0.022, SAFETY, 5)
		rod(Vector3(s, 0.5, land), Vector3(s, 0.5 - low, end - run), 0.016, SAFETY, 5)
		rod(Vector3(s, -0.06, land), Vector3(s, -low, end - run), 0.05, SHELL_LOW, 5)
		for f: Vector3 in [Vector3(s, 0, land), Vector3(s, -low, end), Vector3(s, 1.0 - low, end), Vector3(s, 0, land), Vector3(s, 1.0 - low, end), Vector3(s, 1.0, land)]:
			solid.append(at * f)
	for s: float in [-HALF, HALF]:
		bar([Vector3(s, 0.0, 0.15), Vector3(s, 1.0, 0.15), Vector3(s, 1.0, land), Vector3(s, 0.0, land)], 0.022, SAFETY, 5)
		bump(s - 0.03, s + 0.03, 0.0, 1.0, 0.0, land)
	for s: Array in [[-HALF, -0.56], [0.56, HALF]]:
		bump(s[0], s[1], 0.0, 1.0, land - 0.03, land + 0.03)
		rod(Vector3(s[0], 1.0, land), Vector3(s[1], 1.0, land), 0.022, SAFETY, 5)
	at = Transform3D.IDENTITY


## Two legs on wheels under the tunnel.
func _bridge_legs(p: Vector2, y: float, d: Vector2) -> void:
	var ground := MapTileBuilder.height_at(_land, clampf(p.x, 0.0, McFatface.TILE), clampf(p.y, 0.0, McFatface.TILE))
	var high := y - ground
	if high < 0.8:
		return
	_face(p, ground, d)
	box(-1.32, 1.32, high - 0.46, high - 0.22, -0.16, 0.16, SHELL_LOW, ALL)
	for s: float in [-1.0, 1.0]:
		box(s * 1.18 - 0.14, s * 1.18 + 0.14, 0.52, high - 0.22, -0.14, 0.14, SHELL, SIDES)
		bump(s * 1.18 - 0.16, s * 1.18 + 0.16, 0.0, high - 0.2, -0.5, 0.5)
		box(s * 1.18 - 0.10, s * 1.18 + 0.10, 0.36, 0.54, -0.55, 0.55, SAFETY, ALL)
		for z: float in [-0.42, 0.42]:
			rod(Vector3(s * 1.18 - 0.13, 0.36, z), Vector3(s * 1.18 + 0.13, 0.36, z), 0.36, Color(0.08, 0.08, 0.085, K.PAINT / 255.0), 12)
			rod(Vector3(s * 1.18 - 0.135, 0.36, z), Vector3(s * 1.18 + 0.135, 0.36, z), 0.17, GREY_METAL, 8)
	at = Transform3D.IDENTITY
