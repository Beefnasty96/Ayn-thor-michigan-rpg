class_name SchoolExterior
extends HospitalExterior
## The outside of the schools on a tile: their real names on the walls, the way in (a portal of stone on the old ones, a
## canopy or a gable on the others), a number on every door, the team's animal on the gym, the flags, bicycles, yellow
## buses, and the sign by the road with a message board. Their playing fields are SchoolFields'.
## Drawn like HospitalExterior. Safe on worker threads.

const METAL := Color(0.30, 0.31, 0.33, K.STEEL / 255.0)
const LIMESTONE := Color(0.78, 0.74, 0.65, K.PEBBLED / 255.0)
const BUS := Color(0.95, 0.66, 0.08, K.ENAMEL / 255.0)
const TIRES := Color(0.07, 0.07, 0.07, K.PAINT / 255.0)
const PANE := Color(0.12, 0.15, 0.18, K.PAINT / 255.0)
const REACH := 500.0               ## the sign by the road can be this far from a school
## What the boards by the road still say.
const MESSAGES := [["SCHOOL CLOSED", "UNTIL FURTHER NOTICE"], ["NO SCHOOL MONDAY", "STAY HOME STAY SAFE"], ["PARENT PICKUP", "AT DOOR 4 ONLY"], ["CONFERENCES", "THURSDAY 5-8 PM"], ["SHELTER OPEN", "IN THE GYM"],
	["BOOK FAIR", "CANCELED"], ["WASH YOUR HANDS", "KEEP YOUR DISTANCE"], ["PICTURE DAY", "TUESDAY"], ["LAST DAY", "OF SCHOOL TODAY"], ["PTO MEETING", "WEDNESDAY 7 PM"], ["CLASS OF 2026", "WE LOVE YOU"], ["SPRING CONCERT", "FRIDAY 7 PM"],
	["ALL SPORTS", "CANCELED"], ["BE KIND", "TO EACH OTHER"], ["GOD HELP US", "ALL"]]
const SENIORS := [["PROM SATURDAY", "7 PM IN THE GYM"], ["HOMECOMING", "FRIDAY NIGHT"], ["SENIORS", "ORDER CAPS AND GOWNS"]]

var kit := SchoolFields.new()      ## draws into the same meshes
var _school: Dictionary
var _named := []                   ## where the name is on this school's walls: [point, the way out, height of its foot]


static func build(t: Dictionary, plans: Array, occ: Dictionary, ground: GroundDrape = null) -> Dictionary:
	var k := Vector2i(t.i, t.j)
	if t.get("open_water", false):
		return {}
	var around := Hospital.near(k, REACH, Schools.KIND)
	var fields := Schools.fields_on(k) if ground != null else []
	if around.is_empty() and fields.is_empty():
		return {}
	var roads := SchoolFields.roads_of(t)
	var near := SchoolExterior.new()
	var tall := SchoolExterior.new()
	for o: SchoolExterior in [near, tall]:
		o._land = t
		o._occ = occ
		o.kit.start(t, ground, occ, roads)
		o.kit.main = o.main
		o.kit.detail(false)
	var by_h := {}
	for id: String in t.get("hosp", {}):
		var bi: int = t.hosp[id]
		var key: String = t.vec.buildings[bi].hosp.h.key
		if not by_h.has(key):
			by_h[key] = []
		by_h[key].append(bi)
	var parts := []
	for h: Dictionary in around:
		for o: SchoolExterior in [near, tall]:
			o.rng.seed = hash([h.key, t.i, t.j])
			o._paint_ = Schools.colors(h)[0]
			o._school = h
			o._named = []
			o.kit.of_school(h)
			o.kit.rng.seed = hash([h.key, t.i])
		near.fine = Buf.new()
		near.kit.fine = near.fine
		near.detail(false)
		var wings: Array = by_h.get(h.key, [])
		tall._wall_names(h, wings, plans)
		for bi: int in wings:
			tall._roof(h, t.vec.buildings[bi])
			near._ways_in(h, t.vec.buildings[bi], plans[bi])
		near._team_wall(h, wings, plans, tall._named)
		near._yard(h)
		tall._road_sign(h)
		if not near.fine.idx.is_empty():
			parts.append([near.fine.mesh(), 90.0 + (h.box as Rect2).size.length() * 0.4])
	near.at = Transform3D.IDENTITY
	for e: Array in fields:
		near.kit.of_school(e[0])
		near.kit.field(e[1])
	parts.append_array(near.kit.parts)
	var solid_ := near.solid
	solid_.append_array(near.kit.solid)
	solid_.append_array(tall.solid)
	solid_.append_array(tall.kit.solid)
	near.labels.append_array(tall.labels)
	if near.main.v.is_empty() and tall.main.v.is_empty() and parts.is_empty():
		return {}
	var idx: PackedInt32Array = near.main.idx.duplicate()
	for q: int in tall.main.idx:
		idx.append(q + near.main.v.size())
	var out := {"near": near.main.mesh(), "tall": tall.main.mesh(), "labels": near.labels, "parts": parts, "runs": near.kit.runs,
		"tris": [near.main.v + tall.main.v, idx], "walls": solid_}               # for RoofAccess
	if not solid_.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid_)
		out["shape"] = shape
	return out


## Let the other one draw where this one is.
func _kit() -> SchoolFields:
	kit.at = at
	return kit


# ------------------------------------------------------------------ the name on the walls

func _name_walls() -> int:
	return 2


func _letter_height(wall: float) -> float:
	return clampf(wall * 0.09, 0.42, 1.0)


func _name_on_wall(h: Dictionary, f: Array, _shut: bool) -> void:
	_named.append([f[1], f[2], float(f[3]) - float(f[7]) * 0.5])
	var half: float = f[4] * LETTER * f[6] * 0.5 + f[4] * 0.6
	var ink := _paint_.darkened(0.15)
	if Schools.is_old(h):
		# Cut into a band of limestone.
		box(-half, half, -float(f[7]) * 0.5, float(f[7]) * 0.5, 0.02, 0.14, LIMESTONE)
		box(-half - 0.08, half + 0.08, float(f[7]) * 0.5, float(f[7]) * 0.5 + 0.09, 0.02, 0.22, LIMESTONE)
		ink = Color(0.22, 0.20, 0.17)
	else:
		# Letters of metal right on the wall: light ones where it is dark.
		var wall: Color = Schools.look({"hosp": {"h": h, "w": {"u": ["1:1"]}, "id": ""}})[0][1]
		if wall.get_luminance() < 0.55:
			ink = Color(0.95, 0.95, 0.92)
		elif ink.get_luminance() > 0.3:
			ink = Color(0.14, 0.14, 0.16)
	var n: int = f[5].size()
	for k in n:
		_letters(f[5][k], 0.0, (float(n - 1) * 0.5 - k) * f[4] * 1.55, 0.17 if Schools.is_old(h) else 0.06, f[4], ink, half * 2.0 - f[4] * 0.5)


## Not behind the porch.
func _free_part(a: Vector2, e: Vector2, seg: float, out: Vector2, y: float, bi: int) -> Array:
	var free := super(a, e, seg, out, y, bi)
	for use: String in ["main", "gym"]:
		if not _school[use] is Array:
			continue
		var p := Hospital._local(_land, _school, Vector2(_school[use][0], _school[use][1])) - a
		if absf(p.dot(out)) > 0.6 or y > float(_land.vec.buildings[bi].hosp.z) + (6.6 if use == "main" and _porch(_school) != "" else 3.7):
			continue
		var m := p.dot(e)
		if m > free[0] - 5.0 and m < free[1] + 5.0:
			free = [free[0], minf(free[1], m - 5.0)] if m - free[0] > free[1] - m else [maxf(free[0], m + 5.0), free[1]]
	return free


# ------------------------------------------------------------------ ways in

## What stands before the main entrance: "portal", "gable" or "" for a flat roof.
static func _porch(h: Dictionary) -> String:
	if Schools.is_old(h):
		return "portal"
	return "gable" if int(h.i) % 5 < 2 and h.l in ["new", "glass", "white", "metal", "tan", "band"] else ""


func _ways_in(h: Dictionary, b: Dictionary, plan: Dictionary) -> void:
	if plan.is_empty():
		return
	var by := {}
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") in ["main", "gym", "side"]:
			if not by.has(d.use):
				by[d.use] = []
			by[d.use].append(d)
	var ring := InteriorBuilder._ring(b)
	for use: String in by:
		var doors: Array = by[use]
		var c := Vector2.ZERO
		for d: Dictionary in doors:
			c += d.c / doors.size()
		var out: Vector2 = -(doors[0]["in"] as Vector2)
		_floor = b.hosp.z
		_face(c, _floor, out)
		var q: int = doors[0].q
		var a := ring[q]
		var e := ring[(q + 1) % ring.size()]
		var right := Vector2(out.y, -out.x)
		var left_ := maxf(-(a - c).dot(right), -(e - c).dot(right))
		var right_ := maxf((a - c).dot(right), (e - c).dot(right))
		var half := minf(left_, right_)
		# How far the doors reach to the sides.
		var span := 0.0
		for d: Dictionary in doors:
			span = maxf(span, absf((d.c - c).dot(right)) + float(d.get("w", InteriorBuilder.DOOR_W)) * 0.5)
		_court = doors[0].get("court", {})
		if not _court.is_empty():
			_build_court()
		var wall: float = float(b.t) - _floor
		var n := 1
		if use != "main":
			n = 2 + absi(hash(b.hosp.id)) % 24
		match use:
			"main":
				if half < span + 0.5:
					_slab_over(span, n)
				elif _porch(h) == "portal":
					_portal(h, span, half, wall)
				elif _porch(h) == "gable" and wall > 4.6:
					_gable_porch(h, c, out, right, span, half, wall)
				else:
					_canopy_school(h, c, out, right, minf(half, 5.2), "WELCOME" if h.k == "e" else "MAIN ENTRANCE")
			"gym":
				if half < span + 0.9 or wall < 4.0:
					_slab_over(span, n)
				else:
					_canopy_school(h, c, out, right, minf(half, 3.4), "GYMNASIUM")
			_:
				_slab_over(span, n)
				var what := String(b.hosp.name) if String(b.hosp.name) != String(h.n) else ""
				if Schools.hall_of(b) == "aud" and what == "":
					what = "AUDITORIUM"
				if what != "" and wall > 3.6:
					_name_plate(what, 3.12, minf(half, 4.0) * 2.0 - 0.3)


## A slab over a side door, its number beside it.
func _slab_over(span: float, n: int) -> void:
	detail(true)
	soft(-span - 0.22, span + 0.22, 2.46, 2.56, 0.0, 0.85, 0.02, _of(_paint_, K.STEEL))
	# (Rescuers find their way by these.)
	box(-0.26, 0.26, 2.62, 3.02, 0.0, 0.03, Color(0.93, 0.93, 0.91, K.PAINT / 255.0), ALL & ~BACK)
	_kit().detail(true)
	kit._word(str(n), 0.0, 2.68, 0.28, 0.034, _of(_paint_.darkened(0.2), K.PAINT), 0.44)
	kit.detail(false)
	detail(false)


## Two pillars and a beam of limestone with the name cut into it, a gable or steps on top.
func _portal(h: Dictionary, span: float, half: float, wall: float) -> void:
	var x := minf(span + 0.75, half)
	var i := span + 0.12
	var top := 3.05
	var gothic: bool = h.l == "gothic"
	for s: float in [-1.0, 1.0]:
		var x0 := minf(s * i, s * x)
		var x1 := maxf(s * i, s * x)
		box(x0 - 0.06, x1 + 0.06, -0.5, 0.45, 0.0, 0.50, LIMESTONE.darkened(0.08), ALL & ~(BACK | BOTTOM))
		box(x0, x1, 0.45, top, 0.0, 0.40, LIMESTONE, SIDES & ~BACK)
		box(x0 - 0.05, x1 + 0.05, top - 0.22, top, 0.0, 0.47, LIMESTONE, ALL & ~BACK)
		bump(x0, x1, 0.0, top, 0.0, 0.42)
		# A lamp on each.
		detail(true)
		var m := (x0 + x1) * 0.5
		turned(m, 0.62, [Vector2(0.05, 2.02), Vector2(0.11, 2.10), Vector2(0.11, 2.36), Vector2(0.04, 2.48)], 6, Color(0.93, 0.88, 0.74, K.PLASTIC / 255.0))
		rod(Vector3(m, 2.20, 0.40), Vector3(m, 2.06, 0.62), 0.02, METAL, 5)
		detail(false)
	var room := wall - top - 0.3
	var high := clampf(room, 0.5, 0.95)
	box(-x - 0.05, x + 0.05, top, top + high, 0.0, 0.45, LIMESTONE, ALL & ~BACK)
	box(-x - 0.16, x + 0.16, top + high, top + high + 0.14, 0.0, 0.60, LIMESTONE, ALL & ~BACK)
	bump(-x, x, top, top + high, 0.0, 0.45)
	var text := Schools.short_name(h).to_upper() + (" HIGH SCHOOL" if h.k == "h" else " SCHOOL")
	if String(h.n).length() < 28:
		text = String(h.n).to_upper()
	_letters(text, 0.0, top + high * 0.5, 0.47, minf(high * 0.42, (x * 2.0 - 0.3) / (LETTER * text.length())), Color(0.24, 0.21, 0.18), x * 2.0 - 0.25, 110.0)
	var y := top + high + 0.14
	if room < 2.6:
		return
	if gothic or int(h.i) % 2 == 0:
		# A gable with the team's emblem in it.
		var rise := minf(x * 0.62, wall - y - 0.4)
		if rise > 0.7:
			var p := [Vector3(-x - 0.05, y, 0.42), Vector3(x + 0.05, y, 0.42), Vector3(0, y + rise, 0.42)]
			quad(p[0], p[1], p[2], p[2], Vector3.BACK, LIMESTONE, Vector2(-x, 0), Vector2(x, 0), Vector2(0, rise), Vector2(0, rise))
			for s: float in [-1.0, 1.0]:
				var n := Vector3(s * rise, x, 0).normalized()
				var a := Vector3(s * (x + 0.18), y - 0.02, 0)
				var e := Vector3(0, y + rise + 0.10, 0)
				quad(a + Vector3(0, 0.12, 0), e + Vector3(0, 0.12, 0), e + Vector3(0, 0.12, 0.60), a + Vector3(0, 0.12, 0.60), n, LIMESTONE, Vector2.ZERO, Vector2(x, 0), Vector2(x, 0.6), Vector2(0, 0.6))
				quad(a + Vector3(0, 0, 0.60), a + Vector3(0, 0.12, 0.60), e + Vector3(0, 0.12, 0.60), e + Vector3(0, 0, 0.60), Vector3.BACK, LIMESTONE.darkened(0.06), Vector2.ZERO, Vector2(0, 0.12), Vector2(x, 0.12), Vector2(x, 0))
				quad(a + Vector3(0, 0, 0.42), e + Vector3(0, 0, 0.42), e + Vector3(0, 0, 0.60), a + Vector3(0, 0, 0.60), -n, LIMESTONE.darkened(0.15), Vector2.ZERO, Vector2(x, 0), Vector2(x, 0.2), Vector2(0, 0.2))
			_kit()._emblem(0.0, y + rise * 0.36, rise * 0.27, 0.44, K.PAINT)
	else:
		for s: float in [-1.0, 1.0]:
			turned(s * (x - 0.2), 0.32, [Vector2(0.20, y), Vector2(0.12, y + 0.10), Vector2(0.24, y + 0.34), Vector2(0.10, y + 0.56), Vector2(0.0, y + 0.60)], 10, LIMESTONE)
		box(-0.9, 0.9, y, y + 0.55, 0.05, 0.42, LIMESTONE, ALL & ~BACK)
		if int(h.y) > 1800:
			_letters(str(int(h.y)), 0.0, y + 0.28, 0.44, 0.30, Color(0.24, 0.21, 0.18), 1.6, 90.0)


## A flat roof on posts, as wide as the schools of the fifties and after have them.
func _canopy_school(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, half: float, text: String) -> void:
	var deep := _depth(c, out, right, half, 5.4 if text != "GYMNASIUM" else 2.8)
	var y := 2.95
	var top := y + 0.52
	var band := _of(_paint_, K.STEEL)
	box(-half, half, y, y + 0.08, 0.0, deep, CREAMY, BOTTOM)
	box(-half, half, y, top, 0.0, deep, band, SIDES & ~BACK | TOP)
	box(-half - 0.03, half + 0.03, y, y + 0.07, 0.0, deep + 0.03, CREAMY, SIDES & ~BACK)
	bump(-half, half, y, top, 0.0, deep)
	if deep > 2.4:
		var spots := [Vector2(-half + 0.35, deep - 0.4), Vector2(half - 0.35, deep - 0.4)]
		if deep > 4.4:
			spots.append_array([Vector2(-half + 0.35, deep * 0.42), Vector2(half - 0.35, deep * 0.42)])
		for s: Vector2 in spots:
			var p := c + right * s.x + out * s.y
			if kit.on_road(p, 0.25) or InteriorBuilder._inside_other(_occ, p, -1):
				continue
			var foot := _ground(p) - _floor - 0.25
			if int(h.i) % 3 == 0:
				box(s.x - 0.24, s.x + 0.24, foot, y, s.y - 0.24, s.y + 0.24, _stone(h), SIDES)
				bump(s.x - 0.24, s.x + 0.24, foot, y, s.y - 0.24, s.y + 0.24)
			else:
				rod(Vector3(s.x, foot, s.y), Vector3(s.x, y, s.y), 0.075, CREAMY, 8)
				bump(s.x - 0.08, s.x + 0.08, foot, y, s.y - 0.08, s.y + 0.08)
	var ink := _of(Schools.against(h, _paint_), K.PAINT)
	_kit()._word(text, 0.0, y + 0.13, 0.28, deep + 0.012, ink, half * 2.0 - 0.6)
	detail(true)
	for x: float in [-half * 0.5, half * 0.5]:
		box(x - 0.16, x + 0.16, y - 0.012, y, deep * 0.5 - 0.16, deep * 0.5 + 0.16, Color(0.88, 0.88, 0.84, K.PLASTIC / 255.0), BOTTOM)
	if text != "GYMNASIUM":
		_slab_number(1, half)
	detail(false)
	_beside_doors(c, out, right, half, deep)


func _slab_number(n: int, half: float) -> void:
	if half < 2.0:
		return
	box(-0.26, 0.26, 2.50, 2.88, 0.0, 0.03, Color(0.93, 0.93, 0.91, K.PAINT / 255.0), ALL & ~BACK)
	_kit().detail(true)
	kit._word(str(n), 0.0, 2.56, 0.26, 0.034, _of(_paint_.darkened(0.2), K.PAINT), 0.44)
	kit.detail(false)


## A gable on four thick piers, with the emblem in it.
func _gable_porch(h: Dictionary, c: Vector2, out: Vector2, right: Vector2, span: float, half: float, wall: float) -> void:
	var w := clampf(half, span + 0.6, 4.6)
	var deep := _depth(c, out, right, w, 4.6)
	var y := 3.35
	var band := _of(_paint_, K.STEEL)
	box(-w, w, y, y + 0.55, 0.0, deep, CREAMY, SIDES & ~BACK | BOTTOM)
	bump(-w, w, y, y + 0.55, 0.0, deep)
	var rise := w * 0.52
	var e := 0.35
	# Its roof goes back over the building when that is lower.
	var back := -2.5 if wall < y + 0.6 + rise * 0.5 else 0.0
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * (w + e), y + 0.55 - e * 0.52, 0)
		var m := Vector3(0, y + 0.55 + rise, 0)
		var n := Vector3(s * rise, w, 0).normalized()
		quad(a + Vector3(0, 0, back), m + Vector3(0, 0, back), m + Vector3(0, 0, deep + e), a + Vector3(0, 0, deep + e), n, _of(_paint_, K.RIBBED), Vector2(0, 0), Vector2(0, w), Vector2(deep, w), Vector2(deep, 0))
		quad(a + Vector3(0, -0.16, 0), m + Vector3(0, -0.16, 0), m + Vector3(0, -0.16, deep + e), a + Vector3(0, -0.16, deep + e), -n, CREAMY, Vector2.ZERO, Vector2(0, w), Vector2(deep, w), Vector2(deep, 0))
		quad(a + Vector3(0, -0.16, deep + e), a + Vector3(0, 0, deep + e), m + Vector3(0, 0, deep + e), m + Vector3(0, -0.16, deep + e), Vector3.BACK, band, Vector2.ZERO, Vector2(0, 0.16), Vector2(w, 0.16), Vector2(w, 0))
		quad(a + Vector3(0, -0.16, back), a + Vector3(0, 0, back), a + Vector3(0, 0, deep + e), a + Vector3(0, -0.16, deep + e), Vector3(s, 0, 0), band, Vector2.ZERO, Vector2(0, 0.16), Vector2(deep, 0.16), Vector2(deep, 0))
		for k: Vector3 in [a, m, m + Vector3(0, 0, deep + e), a, m + Vector3(0, 0, deep + e), a + Vector3(0, 0, deep + e)]:
			solid.append(at * k)
	quad(Vector3(-w, y + 0.55, deep), Vector3(w, y + 0.55, deep), Vector3(0, y + 0.55 + rise, deep), Vector3(0, y + 0.55 + rise, deep), Vector3.BACK, LIMESTONE, Vector2(-w, 0), Vector2(w, 0), Vector2(0, rise), Vector2(0, rise))
	if deep > 2.4:
		for s: float in [-1.0, 1.0]:
			var p := c + right * s * (w - 0.35) + out * (deep - 0.4)
			if kit.on_road(p, 0.25) or InteriorBuilder._inside_other(_occ, p, -1):
				continue
			var foot := _ground(p) - _floor - 0.25
			var x := s * (w - 0.35)
			box(x - 0.36, x + 0.36, foot, 1.05, deep - 0.76, deep - 0.04, _stone(h), SIDES)
			box(x - 0.40, x + 0.40, 1.05, 1.15, deep - 0.80, deep, CREAMY, ALL)
			box(x - 0.24, x + 0.24, 1.15, y, deep - 0.64, deep - 0.16, CREAMY, SIDES)
			bump(x - 0.36, x + 0.36, foot, y, deep - 0.76, deep - 0.04)
	_kit()._emblem(0.0, y + 0.55 + rise * 0.36, rise * 0.29, deep + 0.012, K.PAINT)
	kit._word("WELCOME" if h.k == "e" else "MAIN ENTRANCE", 0.0, y + 0.13, 0.28, deep + 0.012, _of(_paint_.darkened(0.2), K.PAINT), w * 2.0 - 0.6)
	detail(true)
	_slab_number(1, w)
	detail(false)
	_beside_doors(c, out, right, w, deep)


## A bench on one side of the doors, a bin on the other.
func _beside_doors(c: Vector2, out: Vector2, right: Vector2, half: float, deep: float) -> void:
	if half < 3.6 or deep < 2.0:
		return
	for e: float in [-1.0, 1.0]:
		var p := c + right * e * (half - 0.8) + out * 0.55
		var g := _ground(p)
		if absf(g - _floor) > 0.4:
			continue
		var keep := at
		at = at * Transform3D(Basis.IDENTITY, Vector3(e * (half - 0.9), g - _floor, 0.5))
		if e < 0.0:
			_kit()._park_bench()
		else:
			turned(0.0, 0.0, [Vector2(0.24, 0.0), Vector2(0.27, 0.86), Vector2(0.20, 0.98), Vector2(0.0, 0.98)], 10, _of(_paint_, K.MESH))
			bump(-0.25, 0.25, 0.0, 0.95, -0.25, 0.25)
		at = keep


# ------------------------------------------------------------------ the gym

## The team's animal and "HOME OF THE ..." on the best wall of the gym that has no windows.
func _team_wall(h: Dictionary, wings: Array, plans: Array, names: Array) -> void:
	if h.k == "e" and rng.randf() < 0.5:
		return
	var best := []
	for bi: int in wings:
		var b: Dictionary = _land.vec.buildings[bi]
		if Schools.hall_of(b) != "gym":
			continue
		var ring := InteriorBuilder._ring(b)
		var area := InteriorBuilder._signed_area(ring)
		var glass: Array = Schools.windows(b, plans[bi]) if not plans[bi].is_empty() else []
		var wall: float = float(b.t) - float(b.hosp.z)
		if wall < 4.6:
			continue
		for q in ring.size():
			var a := ring[q]
			var e := ring[(q + 1) % ring.size()] - a
			var seg := e.length()
			if seg < 7.0 or q < glass.size() and int(glass[q][0]) != Facade.NONE:
				continue
			e /= seg
			var out := Vector2(e.y, -e.x) if area > 0.0 else Vector2(-e.y, e.x)
			var r := clampf(wall * 0.22, 0.95, 2.1)
			var y := float(b.t) - 0.45 - r
			var under := names.filter(func(o): return absf((o[0] - a).dot(out)) < 0.3 and (o[1] as Vector2).dot(out) > 0.9 and (o[0] - a).dot(e) > 0.0 and (o[0] - a).dot(e) < seg)
			if not under.is_empty():
				y = minf(y, float(under[0][2]) - 0.35 - r)
				if y - r * 1.75 < float(b.hosp.z) + 3.4:
					continue
			# (Over the roofs that lean against it.)
			var free := _free_part(a, e, seg, out, y - r * 1.75, bi)
			if free[1] - free[0] < 5.5:
				continue
			var score := minf(free[1] - free[0], 26.0) + r * 3.0 + rng.randf() * 2.0
			if h.sign is Array:
				var to := Hospital._local(_land, h, Vector2(h.sign[0], h.sign[1])) - a
				score += 9.0 * to.normalized().dot(out)
			if best.is_empty() or score > float(best[0]):
				best = [score, a + e * (free[0] + free[1]) * 0.5, out, y, r, free[1] - free[0]]
	if best.is_empty():
		return
	_face(best[1], best[3], best[2])
	var r: float = best[4]
	var room: float = best[5]
	_kit()._emblem(0.0, 0.0, r, 0.03, K.PAINT)
	var wall_: Color = Schools.look({"hosp": {"h": h, "w": {"u": ["gym"]}, "id": ""}})[0][1]
	var ink := _of(Schools.against(h, wall_), K.PAINT)
	var team := String(h.t)
	if team != "" and team.length() < 18:
		kit._word("HOME OF THE", 0.0, -r - 0.42, 0.26, 0.03, ink, room - 1.0)
		kit._word(team, 0.0, -r - 1.12, 0.56, 0.03, ink, room - 1.0)
	elif room > 7.0:
		kit._word(Schools.short_name(h), 0.0, -r - 0.86, 0.46, 0.03, ink, room - 1.0)


# ------------------------------------------------------------------ around the entrance

func _yard(h: Dictionary) -> void:
	if not h.main is Array:
		return
	var c := Hospital._local(_land, h, Vector2(h.main[0], h.main[1]))
	if not Rect2(0, 0, McFatface.TILE, McFatface.TILE).has_point(c):
		return                           # (only once: not on the next tile too)
	var out := Hospital._way(h.main[2])
	var right := Vector2(out.y, -out.x)
	_court = {}
	var side_ := 1.0 if int(h.i) % 2 else -1.0
	# The flags.
	for spot: Vector2 in [Vector2(side_ * 7.5, 11.0), Vector2(-side_ * 7.5, 11.0), Vector2(side_ * 10.0, 7.0), Vector2(-side_ * 10.0, 7.0), Vector2(side_ * 6.5, 16.0), Vector2(side_ * 13.0, 5.0), Vector2(-side_ * 13.0, 5.0)]:
		var p := c + right * spot.x + out * spot.y
		if _is_clear(p, 1.3, 1.0):
			_flagpole(p, 7.0 if h.k == "e" else 9.0)
			break
	# Bicycles.
	for spot: Vector2 in [Vector2(-side_ * 8.0, 3.2), Vector2(side_ * 8.0, 3.2), Vector2(-side_ * 12.0, 3.0), Vector2(side_ * 12.0, 3.0), Vector2(-side_ * 7.0, 8.0)]:
		var p := c + right * spot.x + out * spot.y
		if _is_clear(p, 1.8, 0.6):
			_bike_rack(p, out)
			break
	if h.k in ["e", "m", "h", "c", "s"] and int(h.c) > 150 and rng.randf() < 0.55:
		_park_buses(c, right)


func _is_clear(p: Vector2, r: float, road: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if not Rect2(1, 1, McFatface.TILE - 2, McFatface.TILE - 2).has_point(p + o) or InteriorBuilder._inside_other(_occ, p + o, -1):
			return false
	return not kit.on_road(p, road)


## The stars and stripes, and Michigan's flag under it.
func _flagpole(p: Vector2, high: float) -> void:
	var wind := Vector2.from_angle(0.6)
	_face(p, _low(_land, p, 0.4), Vector2(-wind.y, wind.x))
	turned(0.0, 0.0, [Vector2(0.55, -0.3), Vector2(0.55, 0.10), Vector2(0.14, 0.14), Vector2(0.09, 0.30)], 12, CONCRETE)
	turned(0.0, 0.0, [Vector2(0.07, 0.2), Vector2(0.035, high)], 8, Color(0.80, 0.81, 0.82, K.STEEL / 255.0))
	turned(0.0, 0.0, [Vector2(0.0, high - 0.01), Vector2(0.09, high + 0.08), Vector2(0.0, high + 0.17)], 8, Color(0.86, 0.68, 0.26, K.ENAMEL / 255.0))
	bump(-0.09, 0.09, 0.0, high, -0.09, 0.09)
	var flags := [[high - 0.25, 1.05, 1.75, true], [high - 1.45, 0.80, 1.30, false]]
	var s := shift
	shift = Vector2.ZERO
	for f: Array in flags:
		const N := 5
		for q in N:
			var u0 := float(q) / N
			var u1 := float(q + 1) / N
			var z := func(u: float) -> float: return 0.13 * sin(u * 7.0) * u
			var x0: float = 0.05 + u0 * f[2]
			var x1: float = 0.05 + u1 * f[2]
			var d0 := -0.22 * u0 * u0
			var d1 := -0.22 * u1 * u1
			var a := [Vector3(x0, f[0] - f[1] + d0, z.call(u0)), Vector3(x1, f[0] - f[1] + d1, z.call(u1)), Vector3(x1, f[0] + d1, z.call(u1)), Vector3(x0, f[0] + d0, z.call(u0))]
			var n: Vector3 = ((a[1] - a[0]) as Vector3).cross(a[3] - a[0]).normalized()
			for way: float in [1.0, -1.0]:
				if f[3]:
					quad(a[0], a[1], a[2], a[3], n * way, print_of(K.SC_FLAG), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1))
				else:
					quad(a[0], a[1], a[2], a[3], n * way, Color(0.10, 0.19, 0.48, K.CLOTH / 255.0), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1))
	shift = s


func _bike_rack(p: Vector2, out: Vector2) -> void:
	_face(p, _low(_land, p, 1.4), out)
	var c := _of(_paint_, K.ENAMEL)
	for q in 5:
		var x := -1.6 + q * 0.8
		bar([Vector3(x, -0.3, -0.25), Vector3(x, 0.72, -0.25), Vector3(x, 0.84, -0.12), Vector3(x, 0.84, 0.12), Vector3(x, 0.72, 0.25), Vector3(x, -0.3, 0.25)], 0.025, c, 6)
		bump(x - 0.03, x + 0.03, 0.0, 0.84, -0.27, 0.27)
	for q in rng.randi_range(0, 3):
		var keep := at
		at = at * Transform3D(Basis(Vector3.RIGHT, 0.0).rotated(Vector3.BACK, 0.10), Vector3(-1.2 + (q * 2 + rng.randi() % 2) * 0.8, 0.0, 0.1))
		_bike(Color.from_hsv(rng.randf(), 0.7, 0.75, K.ENAMEL / 255.0))
		at = keep


## Its length along z.
func _bike(c: Color) -> void:
	var a := Vector3(0, 0.33, -0.50)
	var b := Vector3(0, 0.33, 0.52)
	for w: Vector3 in [a, b]:
		var rim := []
		for q in 15:
			rim.append(w + Vector3(0, cos(TAU * q / 14.0), sin(TAU * q / 14.0)) * 0.31)
		bar(rim, 0.018, TIRES, 5)
		detail(true)
		for q in 7:
			rod(w - Vector3(0, cos(PI * q / 7.0), sin(PI * q / 7.0)) * 0.30, w + Vector3(0, cos(PI * q / 7.0), sin(PI * q / 7.0)) * 0.30, 0.003, METAL, 3)
		detail(false)
	var seat := Vector3(0, 0.78, -0.22)
	var head := Vector3(0, 0.80, 0.34)
	var crank := Vector3(0, 0.29, -0.06)
	for r: Array in [[a, seat], [a, crank], [crank, seat], [crank, head], [seat - Vector3(0, 0.08, 0), head], [b, head + Vector3(0, 0.16, -0.06)]]:
		rod(r[0], r[1], 0.017, c, 5)
	soft(-0.07, 0.07, 0.84, 0.89, -0.36, -0.12, 0.02, TIRES)
	bar([Vector3(-0.26, 0.97, 0.18), Vector3(0, 0.98, 0.28), Vector3(0.26, 0.97, 0.18)], 0.013, METAL, 5)
	rod(Vector3(0, 0.29, -0.06) + Vector3(-0.10, -0.15, 0), Vector3(0, 0.29, -0.06) + Vector3(0.10, 0.15, 0), 0.012, METAL, 4)


# ------------------------------------------------------------------ the buses

## One to three of them, side by side on the asphalt near the entrance.
func _park_buses(c: Vector2, right: Vector2) -> void:
	var m: int = _land.m
	var cell := McFatface.TILE / m
	var lc: PackedByteArray = _land.lc
	var fits := func(p: Vector2, nose: Vector2) -> bool:
		var lo := INF
		var hi := -INF
		for a: float in [-5.4, -2.7, 0.0, 2.7, 5.4]:
			for s: float in [-1.3, 1.3]:
				var o := p + nose * a + Vector2(-nose.y, nose.x) * s
				if not Rect2(2, 2, McFatface.TILE - 4, McFatface.TILE - 4).has_point(o) or InteriorBuilder._inside_other(_occ, o, -1):
					return false
				var k := lc[int(o.y / cell) * m + int(o.x / cell)] & 127
				if k != GroundPaint.ASPHALT and k != GroundPaint.PAVING:
					return false
				var g := MapTileBuilder.height_at(_land, o.x, o.y)
				lo = minf(lo, g)
				hi = maxf(hi, g)
		return hi - lo < 0.7 and not kit.on_road(p, 1.0)
	for ring in range(3, 13):
		var first := rng.randi() % 20
		for q in 20:
			var p := c + Vector2.from_angle(TAU * (q + first) / 20.0) * ring * 5.0
			for nose: Vector2 in [right, right.orthogonal()]:
				if not fits.call(p, nose):
					continue
				var beside := nose.orthogonal()
				var most := rng.randi_range(1, 3)
				for k in most:
					var o := p + beside * k * 3.7
					if k > 0 and not fits.call(o, nose):
						break
					_bus_at(o + nose * rng.randf_range(-0.4, 0.4), nose)
				return


func _bus_at(p: Vector2, nose: Vector2) -> void:
	var f := MapTileBuilder.height_at(_land, p.x + nose.x * 3.4, p.y + nose.y * 3.4)
	var r := MapTileBuilder.height_at(_land, p.x - nose.x * 3.4, p.y - nose.y * 3.4)
	_face(p, (f + r) * 0.5, nose)
	at = at * Transform3D(Basis(Vector3.RIGHT, -atan2(f - r, 6.8)), Vector3.ZERO)
	_bus()


## A school bus, its nose at z = 5.3.
func _bus() -> void:
	var body := 3.9
	soft(-1.20, 1.20, 0.62, 2.95, -5.3, body, 0.16, BUS)
	soft(-1.02, 1.02, 0.55, 1.62, body - 0.1, 5.25, 0.16, BUS)
	box(-1.12, 1.12, 2.90, 3.00, -5.0, body - 0.3, Color(0.92, 0.92, 0.90, K.ENAMEL / 255.0), SIDES | TOP)
	# The windshield, the grille and its lamps.
	box(-1.02, 1.02, 1.68, 2.58, body, body + 0.012, PANE, FRONT)
	box(-0.03, 0.03, 1.68, 2.58, body, body + 0.02, BUS, FRONT)
	box(-0.62, 0.62, 0.78, 1.36, 5.25, 5.27, METAL, FRONT)
	for s: float in [-1.0, 1.0]:
		box(s * 0.82 - 0.13, s * 0.82 + 0.13, 0.86, 1.10, 5.25, 5.28, Color(0.90, 0.90, 0.84, K.PLASTIC / 255.0), ALL & ~BACK)
		for z: float in [body + 0.03, -5.33]:
			box(s * 0.92 - 0.13, s * 0.92 + 0.13, 2.66, 2.86, z - 0.03, z + 0.03, Color(0.70, 0.08, 0.06, K.PLASTIC / 255.0), ALL)
			box(s * 0.62 - 0.12, s * 0.62 + 0.12, 2.66, 2.86, z - 0.03, z + 0.03, Color(0.90, 0.55, 0.10, K.PLASTIC / 255.0), ALL)
		# Mirrors.
		bar([Vector3(s * 1.0, 1.60, 5.0), Vector3(s * 1.32, 1.75, 5.15), Vector3(s * 1.32, 2.05, 5.15)], 0.02, METAL, 5)
		soft(s * 1.32 - 0.10, s * 1.32 + 0.10, 1.95, 2.28, 5.12, 5.20, 0.03, METAL)
	box(-1.18, 1.18, 0.42, 0.66, 5.15, 5.42, TIRES, ALL)
	box(-1.20, 1.20, 0.42, 0.66, -5.50, -5.26, TIRES, ALL)
	# The sides.
	for s: float in [-1.0, 1.0]:
		for y: float in [0.86, 1.18, 1.62]:
			box(minf(s * 1.20, s * 1.225), maxf(s * 1.20, s * 1.225), y, y + 0.06, -5.2, body - 0.15, TIRES, ALL)
		for q in 11:
			var z := -4.98 + q * 0.78
			if s < 0.0 and q == 10:
				continue
			box(minf(s * 1.20, s * 1.212), maxf(s * 1.20, s * 1.212), 1.74, 2.42, z, z + 0.66, PANE, ALL)
		for z: float in [4.35, -3.1]:
			inside(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * s), Vector3(s * 0.92, 0.50, z)), func():
				turned(0.0, 0.0, [Vector2(0.0, 0.0), Vector2(0.30, 0.0), Vector2(0.50, 0.03), Vector2(0.50, 0.24), Vector2(0.30, 0.27), Vector2(0.0, 0.24)], 14, TIRES)
				turned(0.0, 0.0, [Vector2(0.24, 0.275), Vector2(0.0, 0.20)], 10, BUS.darkened(0.1)))
		inside(Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3(s * 1.205, 0, -0.6)), func():
			_kit().detail(true)
			kit._word(String(_school.o) if String(_school.o) != "" else Schools.short_name(_school), 0.0, 1.34, 0.20, 0.012, TIRES, 6.4)
			kit.detail(false))
	# The door is on its right side.
	box(-1.225, -1.20, 0.72, 2.44, 2.85, 3.70, PANE, ALL)
	box(-1.235, -1.225, 0.72, 2.44, 3.25, 3.30, BUS, ALL)
	# SCHOOL BUS over the windows, and the door in its back.
	_kit()._word("SCHOOL BUS", 0.0, 2.66, 0.20, body + 0.012, TIRES, 1.0)
	inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -5.3)), func():
		_kit()._word("SCHOOL BUS", 0.0, 2.66, 0.20, 0.012, TIRES, 1.0)
		box(-0.48, 0.48, 0.86, 2.50, 0.0, 0.015, BUS.darkened(0.08), ALL & ~BACK)
		box(-0.38, 0.38, 1.70, 2.36, 0.0, 0.025, PANE, ALL & ~BACK)
		for s: float in [-1.0, 1.0]:
			box(s * 0.82 - 0.22, s * 0.82 + 0.22, 1.70, 2.36, 0.0, 0.015, PANE, ALL & ~BACK))
	# The arm with the stop sign, on its left.
	inside(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.22, 1.45, 2.2)), func():
		_kit()._disc(0.0, 0.0, 0.24, 0.05, Color(0.74, 0.08, 0.07, K.PAINT / 255.0), 8)
		kit._word("STOP", 0.0, -0.07, 0.14, 0.055, Color(0.94, 0.94, 0.92, K.PAINT / 255.0), 0.40))
	bump(-1.20, 1.20, 0.35, 2.98, -5.4, body)
	bump(-1.05, 1.05, 0.35, 1.62, body, 5.4)


# ------------------------------------------------------------------ by the road

func _road_sign(h: Dictionary) -> void:
	if not h.sign is Array:
		return
	var p := Hospital._local(_land, h, Vector2(h.sign[0], h.sign[1]))
	if not Rect2(2, 2, McFatface.TILE - 4, McFatface.TILE - 4).has_point(p) or InteriorBuilder._inside_other(_occ, p, -1):
		return
	_face(p, _low(_land, p, 1.4), Hospital._way(h.sign[2]))
	var half := 1.95 if h.k != "h" else 2.35
	var stone := _stone(h)
	var ink := Schools.against(h, _paint_)
	var kind := int(h.i) % 3
	var y := 0.70
	if kind == 0:
		# On two posts.
		y = 1.0
		for s: float in [-1.0, 1.0]:
			box(s * (half + 0.12) - 0.12, s * (half + 0.12) + 0.12, -0.6, 3.05, -0.14, 0.14, METAL, ALL & ~BOTTOM)
			bump(s * (half + 0.12) - 0.12, s * (half + 0.12) + 0.12, 0.0, 3.05, -0.14, 0.14)
	else:
		box(-half - 0.22, half + 0.22, -0.6, y, -0.36, 0.36, stone, ALL & ~BOTTOM)
		box(-half - 0.28, half + 0.28, y, y + 0.09, -0.42, 0.42, CREAMY, ALL)
		bump(-half - 0.22, half + 0.22, -0.3, y + 0.09, -0.36, 0.36)
		y += 0.09
		if kind == 2:
			for s: float in [-1.0, 1.0]:
				box(s * (half + 0.02) - 0.22, s * (half + 0.02) + 0.22, y, y + 2.35, -0.30, 0.30, stone, ALL & ~BOTTOM)
				box(s * (half + 0.02) - 0.27, s * (half + 0.02) + 0.27, y + 2.35, y + 2.45, -0.35, 0.35, CREAMY, ALL)
				bump(s * (half + 0.02) - 0.22, s * (half + 0.02) + 0.22, y, y + 2.45, -0.30, 0.30)
	var board := 0.86
	var top := y + board + 1.12
	box(-half, half, y, y + board, -0.18, 0.18, METAL, ALL)
	box(-half, half, y + board, top, -0.20, 0.20, _of(_paint_, K.STEEL), ALL)
	if kind != 2:
		box(-half - 0.06, half + 0.06, top, top + 0.09, -0.26, 0.26, CREAMY, ALL)
	bump(-half, half, y, top + 0.09, -0.20, 0.20)
	var name := _lines(String(h.n)) if String(h.n).length() > 13 else [String(h.n)]
	var said: Array = MESSAGES + (SENIORS if h.k == "h" else [])
	var message: Array = said[absi(hash([h.key, "says"])) % said.size()]
	for turn in 2:
		var keep := at
		at = at * Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		_kit()._emblem(-half + 0.56, top - 0.56, 0.43, 0.206, K.PAINT)
		var room := half * 2.0 - 1.25
		var most := 0
		for l: String in name:
			most = maxi(most, l.length())
		var size := minf(0.30, room / (LETTER * most))
		for k in name.size():
			_letters(name[k], -half + 1.10 + room * 0.5, top - 0.56 + (float(name.size() - 1) * 0.5 - k) * 0.46, 0.215, size, ink, room, 200.0)
		box(-half + 0.08, half - 0.08, y + 0.06, y + board - 0.06, 0.18, 0.19, Color(0.90, 0.90, 0.85, K.PLASTIC / 255.0), ALL & ~BACK)
		for k in 2:
			_letters(message[k], 0.0, y + board * 0.5 + (0.5 - k) * 0.36, 0.20, 0.22, Color(0.10, 0.10, 0.12), half * 2.0 - 0.4, 120.0)
		at = keep
